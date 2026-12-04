# Phase B2 live Codex pilot

This proposal advances [#85](https://github.com/KingMM5546/Nowaste/issues/85) after the Phase B1 merge. The adapter is implemented and tested with fixtures and inert processes. An actual launch requires an approved runtime, an independently signed Creative Director permit and current GitHub evidence.

## Selected execution path

Use the supported `codex exec --oss --local-provider ollama` interface and its JSON Lines event stream. Codex and a preloaded local Ollama model run together inside one rootless Linux Podman container. An SDK could manage threads on a supervised host and a managed Agents API could supply hosted sessions. Both leave a metered-account limit to be solved if they use a hosted model. The offline CLI path can enforce zero API spend by construction. An open Codex conversation has no role in this dispatch protocol. [Codex CLI](https://learn.chatgpt.com/docs/cli/reference) · [Codex SDK](https://learn.chatgpt.com/docs/codex-sdk) · [Managed Agents API](https://developers.openai.com/api/docs/guides/agents-api/overview)

The host controller reads the Phase A snapshot and a separate signed permit. It verifies the exact current protected Dev head, strict required rules, open Issue #85, presence of the approved governance merge, successful push `validate` and the absence of the proposed file on that SHA. These are public read-only GitHub requests from the controller. Signature verification, plan identity and independent GitHub checks each have to pass. A `*` comment remains the Creative Director's personal record and cannot substitute for the permit.

The controller reserves one attempt and its path using a separate local SQLite ledger in live mode. It persists launch intent, creates and inspects the container before starting it, and records transport acknowledgement. The only input to the worker is the scoped prompt and a result schema. No repository checkout or host credential is mounted. The worker returns a path and proposed content. The controller parses the event stream, checks the file, content and reported usage, refreshes GitHub evidence and checks the permit again before it prepares a local add-only patch. A human independently reviews the exact patch and verifies authorization and freshness before manually opening any `dev` PR. GitHub's required checks and human-controlled merge remain in force. Staging and Production remain exclusively under the Creative Director's promotion process.

## Setup and credentials

| Required setup | Minimum authority |
| --- | --- |
| Dedicated non-root Linux operator account on an approved host, with rootless Podman, delegated cgroup v2 CPU/memory/PID controls, and OpenSSH client | Run the controller from the reviewed Dev code. Use a dedicated account with no GitHub, OpenAI or deployment credentials. The host needs outbound HTTPS to `api.github.com` for public reads. The worker container needs loopback only. |
| Locally inspected, pinned OCI image | Build and review separately. Package `/usr/bin/python3`, `/usr/local/bin/codex`, `/usr/local/bin/ollama` and the offline model store at `/opt/nowaste-models`. Record actual executable and model versions plus image ID. The tool uses an already loaded image by `sha256` ID and forbids pulls. Verify the model and sandbox on the actual host before owner sign-off. |
| Root-owned `/etc/nowaste-studio/` | Supply `policy.json`, `allowed_signers`, `revoked.json`, a reviewed `containers.conf` and an empty `empty-hooks/` directory. The policy pins the exact local image and model, reviewed integration PR number and resource ceilings. All must be root-owned, with no group/other write permission. Pin the Creative Director's public SSH signing key to the `creative-director` principal using a separately verified fingerprint and `nowaste-live-dispatch` namespace. The owner retains the private key. |
| Private `/var/lib/nowaste-studio/` on the dedicated controller account | Mode 0700, one live database for the pilot. Keep an independent custody copy of ledger events or a checkpoint before handoff. The local hash chain detects edits against that checkpoint. A host administrator or database replacement is outside the ledger's trust boundary. |

No cloud key, service credential, GitHub App or worker login is required for this design. Actual Linux compute availability, image supply-chain review, offline inference compatibility, key enrollment and an operating protected ledger have yet to be verified. Nothing is provisioned by the PR.

`policy.json` has exactly `image`, `model`, `integration_pr`, `seconds`, `cpu_millis`, `memory_mib`, `log_bytes` and `compute_units`. Use a local image ID such as `sha256:<64 lowercase hex characters>` and a pinned local model tag. `revoked.json` is an array of revoked permit nonces. The shipped implementation contains no real policy, signer or signed permit.

## Enforced limits and recovery

The proposed pilot limits are one worker and one turn, one permanently consumed reservation per live ledger, zero automatic retries, 300 seconds wall time, four CPUs of CFS bandwidth, 24 GiB RAM with no swap, 128 processes, 64 KiB combined worker logs, and **USD $0 incremental API or cloud spend**. These values are ceilings for the proposed first run. A shorter owner-signed time or lower host limits take precedence. CPU allocation is fixed by CFS quota, memory and PIDs are bounded by cgroups, and the ledger reserves `ceil(cpu_millis × seconds / 1000)` compute units. The unit calculation is a reservation measure. Ollama's token counters must be present for handoff and are telemetry rather than a per-token throttle. The offline compute path still requires sufficient already authorized local hardware. [Podman runtime limits](https://docs.podman.io/en/latest/markdown/podman-create.1.html) · [Ollama local settings](https://docs.ollama.com/faq)

The host constrains the container to no network, no bind mounts, no host tokens or proxy, no privileged mode, no added devices, no injection hooks, a read-only root and bounded private scratch. It checks the container configuration before start. The entrypoint checks effective loopback-only networking, CPU quota, memory, swap, PID limit, dropped capabilities and no-new-privileges before starting the model. The controller's monotonic deadline and runner quota are backed by Podman's independent container timeout. Missing or mismatched controls refuse launch or return no reviewable result.

`python -B -m tools.studio_live stop` latches a stop on the dedicated live ledger. The controller polls the latch, permit expiry and revocation during the run, and confirms container removal before finalizing. If runtime termination is uncertain, preserve the reservation. After the operator confirms the original controller stopped, use `recover <run-id> --confirm-controller-stopped` only with the stop latch set. Recovery verifies removal and records interruption. It never makes that pilot slot reusable. Replayed permits cannot launch again. Prior handoffs remain audit records and require a fresh publication-time scope and authorization check by the human reviewer.

## Verification and approval request

Run `python -B -m unittest discover -s tests -p test_studio_live.py -v`. The suite uses ephemeral OpenSSH test keys, synthetic GitHub evidence, a fixture worker and a Linux-only inert subprocess test. A model is never invoked by these tests. On the approved Linux host, `python -B -m tools.studio_live preflight` checks rootless runtime capabilities and the reviewed image identity without starting a container. Independently exercise the exact host profile with an inert image/entrypoint to prove isolation and termination before approving use of the model image. Treat unsupported cgroups, unresolved runtime cleanup, unknown usage or a changed Dev head as blockers.

The first work order is **Issue #85, [Dev], Dev only**. Propose an unapplied addition at `docs/studio-pilot-example.md`, at most 30 lines of Markdown, summarizing a review handoff checklist. Include the pinned Dev SHA, the allowlisted diff, validation evidence and the reviewer disposition. Return only a structured path and content. The permit pins this scope and complete Phase A plan hashes, exact CI-green Dev commit, approved local model and image ID, single-use nonce, expiry, local resource limits, `offline-read-only-proposal` permissions and a USD $0 cost ceiling.

After the governance PR is reviewed and merged, pin the resulting CI-green Dev SHA and independently verify the destination path. The Creative Director may then record their personal `*` decision and separately sign the exact permit JSON (SSH namespace `nowaste-live-dispatch`) for **one** offline Codex CLI/Ollama run with the limits above. Use the reviewed `dispatch` command only after those steps. It returns a hashed patch for human review and has no publisher. GitHub write access, provider credentials, further attempts, paid spend and any environment promotion require separate authority.

The permit takes exactly the following fields. Calculate `scope_sha256` and `plan_id` by running the Phase A planner on the final inspected snapshot. A new scope, Dev SHA or image requires a new owner signature. Keep the signed bytes and detached signature together.

| Fields | Required first-pilot values |
| --- | --- |
| `schema_version`, `repository`, `issue`, `base_ref`, `path` | `1`, `KingMM5546/Nowaste`, `85`, `dev`, `docs/studio-pilot-example.md` |
| `backend`, `permissions`, `max_cost_usd` | `codex-oss-ollama`, `offline-read-only-proposal`, `0` |
| `model`, `image`, `base_sha`, `scope_sha256`, `plan_id` | Exact reviewed local model tag and image ID, fresh Dev SHA, and the hashes from the final planner output |
| `nonce`, `expires_at` | Fresh 32-character lowercase hexadecimal nonce and UTC Unix expiry within 15 minutes, allowing the full proposed runtime |
| `seconds`, `cpu_millis`, `memory_mib`, `log_bytes` | At most `300`, `4000`, `24576`, `65536` for the proposed run, subject to the reviewed host ceilings |

The owner signs locally with their enrolled key. The production controller can verify with the allowed public key and never receives the private key.

```text
ssh-keygen -Y sign -n nowaste-live-dispatch -f <owner-local-key> permit.json
python -B -m tools.studio_live dispatch permit.json permit.json.sig snapshot.json
```
