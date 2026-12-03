# [Dev] First-street perimeter repair evidence

The three reported escapes stop on physical boundaries and the player stays grounded. The wing panels attach to the existing road gate piers and run past both sidewalks. The marked rear-yard walls join those wings behind the storefronts, including behind the east service alley. The road, sidewalks, central crossing, storefront positions and recycler approach retain their approved geometry. The Gate 1 repair criteria passed in this Dev run. Independent QA and creative-director approval are pending.

- Baseline `origin/dev` at checkout: `92f49c10af045735a3b94ba019565cc3e54c8994`
- Scene, route tests and spec: `a2a7f3ca01249c9d171544351428baf2354decfa`
- Godot 4.7.2 Standard (`4.7.2.stable.official.ed1daf0bf`) on Windows 23H2 build 22631, D3D12 12_0 Forward+, Intel Iris Xe Graphics, Jolt. Live viewport 1920 × 1080.
- Changed source: `scenes/blocks/industrial_street.tscn`, `tests/blockout_routes.gd`, and `docs/INDUSTRIAL_STREET_SPEC.md`. This directory contains evidence and is excluded from resource import with `.gdignore`.

## Results

The same test code ran before and after the scene change. Each probe holds a normal movement key on the project’s player capsule for 300 physics ticks. It checks a lateral contact, a stop near the intended boundary and grounded footing.

| Reproduction route | Original scene, final Y | Repaired scene, stop | Live Windows stop and contact |
| --- | ---: | --- | --- |
| North, west sidewalk at x≈−6.2 | −125.15 m, no wall contact | z=−43.05 m, grounded | z=−43.05 m, `NorthWestGateWing`, grounded |
| South, east sidewalk at x≈6.2 | −132.25 m, no wall contact | z=+43.05 m, grounded | z=+43.05 m, `SouthEastGateWing`, grounded |
| East service alley at z≈13.5 | −39.57 m, no wall contact | x=+21.13 m, grounded | x=+21.13 m, `EastYardWall`, grounded |

- **Baseline** Fresh import and smoke passed. The new route tests reported all three escapes and exited 1. [Expected failing output](baseline.log)
- **Repair** Fresh import, main-scene smoke, existing ground, furniture, clear-route and night checks, and all three escape regressions passed. [Validation output](validation.log)
- **Windows** All three routes started at spawn, hit the expected collider, and remained grounded. The night traversal stayed clear along the west sidewalk, the full crossing, the east sidewalk and the west-side recycler approach. The two live runs reported zero Godot errors or warnings. [Movement with collision overlays](windows-collision.log) · [Day and night capture output](windows-appearance.log)

## Reproduce

Point `$GodotConsole` at the installed Windows Godot 4.7.2 Standard console executable. From the worktree root run:

```powershell
.\tools\validate.ps1 -GodotExe $GodotConsole
& $GodotConsole --path . --resolution 1920x1080 --debug --debug-collisions
```

In the game, press R before each route and keep the initial facing to use the following controls:

1. Hold Shift+W along the west sidewalk toward the north gate for about 14 seconds.
2. Hold D for about 2.5 seconds to reach the east sidewalk at z≈36, then hold S toward the south gate.
3. Hold W for about 4.5 seconds to reach z≈13.5, then hold D through the east storefront gap toward the yard wall.

Continue holding the key at the boundary. The player should remain grounded at the contact. Press N for night, then walk both sidewalks, the central crossing at z≈0, and the west-side recycler approach near z≈−29.

For the automated Windows walkthrough, copy [the driver](windows-driver.gd.txt) outside the project as a `.gd` file and set `$Driver` to its absolute path.

```powershell
& $GodotConsole --path . --resolution 1920x1080 --position 0,0 --debug --debug-collisions --script $Driver -- walk
& $GodotConsole --path . --resolution 1920x1080 --position 0,0 --debug --script $Driver -- appearance
```

The driver injects keyboard events into the regular controller in the visible Windows game. It sets camera angles for screenshots and uses fixed viewpoints in the appearance pass. The collision flag enables the same overlay as **Debug → Visible Collision Shapes**. The captures are unedited F12 PNGs. Renderer checks cover the current walking controller on this Windows system and are separate from release-export and Gate 1 visual signoff. Shared logs redact local machine paths.

## Capture manifest

| Attached PNG | F12 output name | SHA-256 |
| --- | --- | --- |
| [north-collision.png](north-collision.png) | `nowaste_day_22981.png` | `d51461a9f4699ac52b327a9fb2f7ceb3ab9bd15c84a9df7ccf85501381741558` |
| [south-collision.png](south-collision.png) | `nowaste_day_32193.png` | `60f732f1c9eb40babbfe26072ef12489c6bc8c61a91c2475a08ebe05362ece8d` |
| [east-alley-collision.png](east-alley-collision.png) | `nowaste_day_47516.png` | `52c05e2b484614dfb8da90586567523330b26cfd057a93b4ddf4b1d5228c1885` |
| [north-day.png](north-day.png) | `nowaste_day_2999.png` | `6f0a806ed816f79a34a7e141d3fe335b6fdf07af618a3becde148c825f4952d5` |
| [east-alley-day.png](east-alley-day.png) | `nowaste_day_4282.png` | `52371e028492f74252c6774e714dfe59d64cb828372f9c3ffbf5b80e1eb75fe2` |
| [east-alley-night.png](east-alley-night.png) | `nowaste_night_5814.png` | `1b476106c39f08adcd9a32bf276f364e0d434a14e778ff3465f98ab7647e09d8` |
| [south-night.png](south-night.png) | `nowaste_night_7095.png` | `5bcac6be3c51becc8548aa5b5ca365349f7f50de73d1eb4a43593172510c0d7a` |
