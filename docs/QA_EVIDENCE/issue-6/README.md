[QA] First-street Windows renderer evidence

**Gate 1 result: FAIL. QA visual assessment: 6/10.** The road, sidewalks and crossing read clearly at player height, and the day/night views have distinct lighting. Repeated factory shells and flat placeholder materials limit the Industrial Satire identity. The recycler sign and bright control panel read up close, while the intake is hard to distinguish at night and the station is hard to identify from spawn. The boundary gaps are a blocking collision failure. Creative-director approval is pending. [Perimeter defect #13](https://github.com/KingMM5546/Nowaste/issues/13)

## Revision and environment

- Tested PR #4 Studio head `669ff2f2bb3d3d61f5f784f3dedd8cc79dbbab63` in a separate Git worktree. Verified tree `b5d03b5a95a9ec12ab6c002a8ea302f8f35cd68b`. PR #3 merged into `dev` at `9ee469d13cb0e3def9c4a7d1d18aa1b7bd569b71`.
- Studio subsequently advanced to `37eaab39dd7368546c1434d8074538266727b5db` for the `dev` merge and governance updates. Compared Git blob IDs for the project settings, scenes, scripts, tests, assets, icon and validator. All 10 matched the tested revision. [Studio comparison](https://github.com/KingMM5546/Nowaste/compare/669ff2f2bb3d3d61f5f784f3dedd8cc79dbbab63...37eaab39dd7368546c1434d8074538266727b5db) · [Updated Studio CI](https://github.com/KingMM5546/Nowaste/actions/runs/47183577578)
- Godot **4.7.2 Standard** (`4.7.2.stable.official.ed1daf0bf`), Windows 23H2 build 22631.6199, Intel Core i5-1235U, Intel Iris Xe Graphics, Forward+ on D3D12 12_0, Jolt Physics.
- This PR contains evidence from Studio. It is based on `dev` and carries no Studio integration changes. Review the F12 acceptance with PR #4 on the tested revision. [Studio validation CI](https://github.com/KingMM5546/Nowaste/actions/runs/47178362395)

## Captures

| Shot | View |
| --- | --- |
| [D1](D1-spawn-day.png) | Default west-side spawn, facing down the street |
| [D2](D2-crossing-day.png) | Center crossing, looking across the east pavement seam |
| [D3](D3-recycler-day.png) | Cabinet front from about 2.7 m, with the intake and panel in frame |
| [D4](D4-east-furniture-day.png) | Bench, tree, lamp and storefronts along the east walking lane |
| [N1](N1-spawn-night.png) | Same spawn view at night |
| [N2](N2-recycler-night.png) | Same recycler inspection angle at night |

The standalone game received a native Windows F12 keypress. Godot printed `NOWASTE_CAPTURE_SAVED` and the absolute `user://qa` PNG path. The D1 file is that native capture. The other views use F12 events sent through the live Godot input path. All PNGs are 1920 × 1080 and match the bytes Godot wrote. Only filenames changed. [Native F12 output](native-f12.log) · [Route and screenshot output](route-and-fps.log) · [Recycler output](recycler.log)

[Navigation clip](navigation.mp4) is one continuous spawn → west sidewalk → crossing → east sidewalk take. Godot Movie Maker captured 450 frames at 30 FPS and 1152 × 648. Both the original AVI and the MP4 playback copy were verified at 15.000 seconds with 450 frames. The MP4 changes encoding only. The original AVI is included in the local output. Movie Maker uses fixed simulation timing, so FPS comes from the separate live session. [Movie Maker log](movie.log)

## Collision walkthrough

Visible Collision Shapes ran through the equivalent `--debug-collisions` runtime switch. The QA driver used the actual player controller and the normal movement keys. It positioned the camera for framing and started individual impact checks near their targets. The main route and navigation clip begin at spawn and travel continuously.

- **PASS** West and east sidewalks, both curb seams at the crossing and the approach to the recycler. The player remained grounded and registered no lateral contacts in the walking lanes. The night west-side route remained navigable. [Route trace](route-and-fps.log)
- **PASS** East bench, east tree planter, lamp, east storefront, recycler cabinet, and both road gate rails stopped the player. The rail stops were around z=±43.10 m. [Bench](C1-bench-collider.png) · [Tree and planter](C2-tree-collider.png) · [Recycler](C3-recycler-collider.png) · [South gate](C4-south-gate-collider.png) · [Collision trace](collision.log)
- **FAIL** Both sidewalk ends bypass the road rails. The east gap between storefronts also reaches the platform edge. Releasing movement left the player falling at y≈−38 m north, −38 m south and −31 m east. R recovered the player in the north repro. [Platform edge](C5-north-platform-edge.png) · [Reproduction trace](perimeter.log) · [Perimeter defect #13](https://github.com/KingMM5546/Nowaste/issues/13)

## FPS and errors

In the 1920 × 1080 live day/night traversal with VSync enabled and collision overlays off, Godot `--print-fps` measured **60 FPS median**, 59.65 mean, 55–61 range, across 51 samples. These figures describe this Windows system and test route. [FPS trace](route-and-fps.log)

`tools/validate.ps1` passed the fresh import, main-scene smoke and blockout route checks in the desktop account. The completed desktop validation and runtime logs contain zero Godot script errors, engine errors, warnings or F12 failure markers. The restricted-account attempt stopped on Windows root certificate-store access and was repeated successfully under the desktop account. The editor UI check was interrupted after the native F12 check. Runtime errors were checked using Godot’s local stdout debugger. [Validator output](validation.log)

## Reproduce

From a fresh checkout of the tested Studio revision, point `$GodotConsole` to the Windows Godot 4.7.2 Standard console executable and run:

```powershell
.\tools\validate.ps1 -GodotExe $GodotConsole
& $GodotConsole --path . --resolution 1920x1080 --debug --print-fps
& $GodotConsole --path . --resolution 1920x1080 --debug --debug-collisions
```

In the game, press F12 at spawn and verify the printed path contains a newly saved PNG. Walk down the west sidewalk, cross in both directions at z≈0, walk the east furniture corridor, and inspect the recycler near z=−29. Press N for night and R to reset the player. Repeat the boundary steps in #13 with visible collision shapes enabled.

The [QA driver source](drive-qa.gd.txt) is supplied as text for reproduction. Save it as `drive_qa.gd` outside the project and set `$Driver` to its path. Run Godot with `--script $Driver -- shots`, `--script $Driver -- recycler`, `--script $Driver -- collision`, or `--script $Driver -- perimeter`. Enable `--debug-collisions` for the collision and perimeter profiles. The movie run used `--resolution 1280x720 --fixed-fps 30 --write-movie <absolute-avi-path> --quit-after 450 --script $Driver -- movie`. The engine logged its recording canvas as 1152 × 648. Machine paths in the shared logs are redacted. The local evidence includes the raw validator output.

## Evidence checksums

| Evidence file | Original F12 filename | SHA-256 |
| --- | --- | --- |
| [D1-spawn-day.png](D1-spawn-day.png) | nowaste_day_12842.png | `48e69493081ca5068e65cd1bb35debc113fccea81cb6ede1e83205a1bbfbe9ad` |
| [D2-crossing-day.png](D2-crossing-day.png) | nowaste_day_13913.png | `b8e3819530b3f9f6eca6c61ae36bdd2f52ddabfdf926a325e138556e4c62215d` |
| [D3-recycler-day.png](D3-recycler-day.png) | nowaste_day_5786.png | `73c7474ec70c9851a412fb4801fcc75083fff8219f0015dcf6887744950fd3e6` |
| [D4-east-furniture-day.png](D4-east-furniture-day.png) | nowaste_day_30371.png | `f4c677655d26ba2022be42e115068267b4c2bcd35d4b40b6ac222444f907e5b9` |
| [N1-spawn-night.png](N1-spawn-night.png) | nowaste_night_49258.png | `9a78c8b1f283b12ec1faa6d2536d97801f7693f7570ae3920d9444012d29dac5` |
| [N2-recycler-night.png](N2-recycler-night.png) | nowaste_night_8558.png | `75fc95b07191ea07485da0588bc67a5c24b1611d6cbfddd09604ac5367b75a12` |
| [C1-bench-collider.png](C1-bench-collider.png) | nowaste_day_6388.png | `04acd69df8376b7614423f6f2a040273a742958f31454a51c41a116d3e48ab2e` |
| [C2-tree-collider.png](C2-tree-collider.png) | nowaste_day_9209.png | `e6cd749c5bc31db1f284236e0a7daf4ba9f7666deabe9cf79670c5dd56baff5a` |
| [C3-recycler-collider.png](C3-recycler-collider.png) | nowaste_day_15843.png | `86a7f4a1c767aa8ece1c926e87fd9920c174ee8a15b40a0bbd8b42158920c688` |
| [C4-south-gate-collider.png](C4-south-gate-collider.png) | nowaste_day_20638.png | `c549d4c816700e9ccadaf60e379187a967a4db6d49166bc49ba01b1f23035227` |
| [C5-north-platform-edge.png](C5-north-platform-edge.png) | nowaste_day_15989.png | `294e7ac5f1028ab9f1d1e49ab8894388bd6ce3380a1e0335d2f5825765e1b7bc` |
| [navigation.mp4](navigation.mp4) | — | `9f7a81a0cb983995c14c9b662499dbd602fe3932ee8412bbeb271827c84a6697` |
| Movie Maker master (local) | — | `5b8137062d2342b0f6e44039ec0e084f176cb09d1e9a0618caf2bb0c3bc4250d` |
