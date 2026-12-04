"""Bounded rootless Podman transport for an offline Codex CLI worker."""

import json
import os
import selectors
import subprocess
import sys
import time
from dataclasses import dataclass

from .studio_pilot_ledger import PilotRejected

PODMAN = ("/usr/bin/podman", "--remote=false", "--hooks-dir=/etc/nowaste-studio/empty-hooks",
          "--default-mounts-file=/dev/null")
# The reviewed local image supplies Python, Codex, Ollama and the model files.
# Ollama and Codex share only the loopback device of the isolated container.
ENTRYPOINT = r"""
import json, os, socket, subprocess, sys, time, urllib.request
from pathlib import Path

job = json.load(sys.stdin)
limits = job['limits']
cgroup = Path('/sys/fs/cgroup')
expected = {'cpu.max': f"{limits['cpu_millis'] * 100} 100000",
            'memory.max': str(limits['memory_mib'] * 1024**2), 'memory.swap.max': '0', 'pids.max': '128'}
status = dict(line.split(':', 1) for line in Path('/proc/self/status').read_text().splitlines() if ':' in line)
if ({name for _, name in socket.if_nameindex()} != {'lo'}
        or any((cgroup / name).read_text().strip() != value for name, value in expected.items())
        or int(status['CapEff'].strip(), 16) != 0 or status['NoNewPrivs'].strip() != '1'):
    raise SystemExit('Effective network or resource isolation is unavailable')
os.chdir('/tmp')
Path('/tmp/codex-home').mkdir(mode=0o700)
env = {'PATH': '/usr/local/bin:/usr/bin:/bin', 'HOME': '/tmp', 'CODEX_HOME': '/tmp/codex-home',
       'OLLAMA_HOST': '127.0.0.1:11434', 'OLLAMA_MODELS': '/opt/nowaste-models',
       'OLLAMA_NO_CLOUD': '1', 'OLLAMA_CONTEXT_LENGTH': '16384', 'OLLAMA_NUM_PARALLEL': '1',
       'OLLAMA_MAX_LOADED_MODELS': '1'}
schema = {'type': 'object', 'additionalProperties': False, 'required': ['path', 'content'],
          'properties': {'path': {'type': 'string', 'enum': [job['path']]}, 'content': {'type': 'string'}}}
Path('/tmp/result.json').write_text(json.dumps(schema), encoding='utf-8')
server = subprocess.Popen(['/usr/local/bin/ollama', 'serve'], env=env,
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
try:
    for _ in range(30):
        try:
            with urllib.request.urlopen('http://127.0.0.1:11434/api/tags', timeout=1) as response:
                models = json.load(response)['models']
        except OSError:
            if server.poll() is not None:
                raise SystemExit('Local model server exited')
            time.sleep(0.2)
            continue
        if not any(model.get('name') == job['model'] for model in models):
            raise SystemExit('Approved model is missing from this offline image')
        break
    else:
        raise SystemExit('Local model server did not become ready')
    command = ['/usr/local/bin/codex', '--ask-for-approval', 'never', 'exec', '--oss',
               '--local-provider', 'ollama', '--model', job['model'], '--sandbox', 'read-only',
               '--skip-git-repo-check', '--ignore-user-config', '--ephemeral', '--disable', 'multi_agent',
               '-c', 'model_context_window=16384',
               '--json', '--output-schema', '/tmp/result.json', '-']
    result = subprocess.run(command, env=env, input=job['prompt'].encode(), check=False)
    raise SystemExit(result.returncode)
finally:
    server.terminate()
"""


class TerminationUnverified(PilotRejected):
    pass


@dataclass(frozen=True)
class Capture:
    stdout: bytes
    stderr: bytes
    returncode: int
    reason: str | None = None


class OfflineRuntime:
    def __init__(self, invoke=subprocess.run, spawn=subprocess.Popen):
        self.invoke, self.spawn = invoke, spawn

    def environment(self):
        import pwd

        return {"PATH": "/usr/bin:/bin", "HOME": pwd.getpwuid(os.getuid()).pw_dir,
                "XDG_RUNTIME_DIR": f"/run/user/{os.getuid()}",
                "CONTAINERS_CONF": "/etc/nowaste-studio/containers.conf"}

    def podman(self, *args):
        return self.invoke(PODMAN + args, env=self.environment(), capture_output=True, timeout=8,
                           check=False)

    def preflight(self, image):
        if sys.platform != "linux" or os.getuid() == 0:
            raise PilotRejected("dedicated_rootless_linux_required")
        result = self.podman("info", "--format", "json")
        if result.returncode:
            raise PilotRejected("podman_preflight_failed")
        host = json.loads(result.stdout)["host"]
        if (host.get("security", {}).get("rootless") is not True or host.get("cgroupVersion") != "v2"
                or not {"cpu", "memory", "pids"} <= set(host.get("cgroupControllers", []))):
            raise PilotRejected("rootless_resource_enforcement_unavailable")
        result = self.podman("image", "inspect", "--format", "{{.Id}}", image)
        if result.returncode or result.stdout.decode().strip() != image:
            raise PilotRejected("reviewed_local_image_missing")

    def command(self, permit, name):
        return PODMAN + (
            "create", "--interactive", "--name", name, "--pull=never", "--network=none",
            "--http-proxy=false", "--read-only", "--read-only-tmpfs=false", "--cap-drop=all", "--no-healthcheck",
            "--user=65532:65532", "--security-opt=no-new-privileges", "--pids-limit=128",
            "--ipc=private", "--pid=private", "--cgroupns=private", "--image-volume=ignore", "--restart=no",
            "--tmpfs=/tmp:rw,nodev,nosuid,size=128m,mode=1777", "--unsetenv-all",
            "--cpu-period=100000", f"--cpu-quota={permit['cpu_millis'] * 100}", f"--memory={permit['memory_mib']}m",
            f"--memory-swap={permit['memory_mib']}m", f"--timeout={permit['seconds']}",
            "--entrypoint=/usr/bin/python3", permit["image"], "-c", ENTRYPOINT,
        )

    def inspect(self, name, permit):
        result = self.podman("container", "inspect", name)
        if result.returncode:
            raise PilotRejected("container_configuration_unavailable")
        container, = json.loads(result.stdout)
        host, config = container["HostConfig"], container["Config"]
        memory = permit["memory_mib"] * 1024**2
        required = {"NetworkMode": "none", "ReadonlyRootfs": True, "Privileged": False, "PidsLimit": 128,
                    "CpuPeriod": 100000, "CpuQuota": permit["cpu_millis"] * 100,
                    "Memory": memory, "MemorySwap": memory}
        if (any(host.get(key) != value for key, value in required.items())
                or config["User"] != "65532:65532" or config.get("Env")
                or container.get("EffectiveCaps") or container.get("BoundingCaps") or host.get("Devices")
                or any((mount.get("Type"), mount.get("Destination")) != ("tmpfs", "/tmp")
                       for mount in container.get("Mounts") or [])):
            raise PilotRejected("container_isolation_or_limits_mismatch")

    def remove(self, name):
        try:
            removed = self.podman("rm", "--force", "--ignore", name)
            exists = self.podman("container", "exists", name)
        except (OSError, subprocess.TimeoutExpired) as exc:
            raise TerminationUnverified("container_exit_unverified") from exc
        if removed.returncode != 0 or exists.returncode != 1:
            raise TerminationUnverified("container_exit_unverified")

    def run(self, permit, name, job, poll, acknowledge):
        deadline = time.monotonic() + permit["seconds"]
        payload = json.dumps({**job, "limits": {key: permit[key] for key in ("cpu_millis", "memory_mib")}}).encode()
        if len(payload) > 4096:
            raise PilotRejected("worker_input_too_large")
        process = None
        stdout, stderr = bytearray(), bytearray()
        reason = None
        try:
            poll()
            created = self.invoke(self.command(permit, name), env=self.environment(), capture_output=True,
                                  timeout=min(8, permit["seconds"]), check=False)
            stderr.extend(created.stderr[:permit["log_bytes"]])
            if created.returncode or len(created.stderr) > permit["log_bytes"]:
                raise PilotRejected("sandbox_create_failed")
            self.inspect(name, permit)
            poll()
            if time.monotonic() >= deadline:
                raise PilotRejected("wall_deadline")
            process = self.spawn(PODMAN + ("start", "--attach", "--interactive", name), env=self.environment(),
                                 stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            acknowledge()
            with selectors.DefaultSelector() as pipes:
                pipes.register(process.stdin, selectors.EVENT_WRITE, payload)
                pipes.register(process.stdout, selectors.EVENT_READ, stdout)
                pipes.register(process.stderr, selectors.EVENT_READ, stderr)
                while pipes.get_map() or process.poll() is None:
                    poll()
                    remaining = deadline - time.monotonic()
                    if remaining <= 0:
                        raise PilotRejected("wall_deadline")
                    for key, mask in pipes.select(min(0.2, remaining)):
                        if mask == selectors.EVENT_WRITE:
                            try:
                                written = os.write(key.fd, key.data)
                            except BrokenPipeError:
                                written = len(key.data)
                            if written == len(key.data):
                                pipes.unregister(key.fileobj)
                                key.fileobj.close()
                            else:
                                pipes.modify(key.fileobj, selectors.EVENT_WRITE, key.data[written:])
                            continue
                        data = os.read(key.fd, 8192)
                        if not data:
                            pipes.unregister(key.fileobj)
                            continue
                        if len(stdout) + len(stderr) + len(data) > permit["log_bytes"]:
                            raise PilotRejected("worker_log_limit")
                        key.data.extend(data)
        except PilotRejected as exc:
            reason = str(exc)
        finally:
            # Stop the container as well as the client. A lost acknowledgement is not a completed run.
            try:
                if process is not None:
                    if process.poll() is None:
                        process.kill()
                    try:
                        process.wait(timeout=5)
                    finally:
                        for pipe in (process.stdin, process.stdout, process.stderr):
                            pipe.close()
            finally:
                self.remove(name)
        return Capture(bytes(stdout), bytes(stderr), process.returncode if process is not None else -1, reason)
