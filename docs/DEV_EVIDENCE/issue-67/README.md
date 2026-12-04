# Issue 67 Windows preview evidence

The native captures below came from the executable extracted from the locally generated ZIP for `0aca3d639112033a139130e8669bfa6243c7392c`. Godot 4.7.2 Standard identified itself as `4.7.2.stable.official.ed1daf0bf`.

- [Day viewport, F12](packaged-day.png)
- [Night viewport, F12](packaged-night.png)

The Intel Iris Xe test machine used D3D12 12_0, Forward+, and V-Sync at 1920×1080. The debug runtime reported 16–39 FPS (26.5 mean across 55 samples). The session included the day/night switch, both captures, and opening the Graphics menu at the High preset. These samples describe that session on one machine.

```text
Git LFS fsck OK
Source: 0aca3d639112033a139130e8669bfa6243c7392c with 8 verified LFS assets.
NOWASTE_SMOKE_OK: main scene loaded and entered the tree
NOWASTE_RECLAIM_OK: 123 visible meshes fit the street envelope; intake faces +X; approach hits at (-7.675, 1.25, -29.0)
NOWASTE_PERIMETER north sidewalk: PASS
NOWASTE_PERIMETER south sidewalk: PASS
NOWASTE_PERIMETER east service alley: PASS
NOWASTE_BLOCKOUT_OK: routes clear; ground and furniture collidable; lighting toggles; three escape routes contained
NOWASTE_GRAPHICS_OK: presets, config recovery, Custom, missing LOD, and menu
PASS: Fresh import, main-scene smoke test, blockout routes and graphics settings.
NoWaste.exe 103176704 bytes
NoWaste.pck 10870716 bytes
PASS: Launched NoWaste.exe from the extracted ZIP for 60 headless frames.
DEV_PREVIEW_SHA256=fe9ec284b99e117c3d8ed92076fe569dcd387016b7031edf86a2f56d2f8d9768
```

The visible session reported no engine or script errors. The local ZIP was 46,274,077 bytes and contained the executable, PCK and build metadata. The hosted Windows export and artifact upload require a manual run on dev after Creative Director review and merge.
