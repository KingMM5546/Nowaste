# [Dev] RECLAIM-01 street integration evidence

The delivered RECLAIM-01 scene now sits at the original cabinet center **x=−8.35 m, z=−29 m**. Its +Z intake rotates toward street +X. The street instance scales the visual child to **0.96 × 1.00 × 0.72** in its local axes, preserving height and fitting the full visual assembly into the **1.35 × 2.70 × 2.45 m** street collider. The standalone chassis collider is disabled on the street instance. The exact original cabinet box and station light still serve the street. The GLB, Blender source, materials, and standalone wrapper keep their delivered settings.

- **Baseline** `d96d53c29dc95c08b29b77ca7147e5a26348007d` (dev).
- **Integration source** `8b42f12d33012fb73d37a72aa1c73d2636882a80`. Captures and measurements use the two corresponding runtime trees.
- **Engine and system** Godot 4.7.2 Standard (`4.7.2.stable.official.ed1daf0bf`), Windows 23H2 build 22631, Intel Core i5-1235U, Intel Iris Xe, Forward+ D3D12, Jolt, 1920 × 1080 output.
- **Scope** The integration checks below passed. Independent visual and production LOD review remains with [#28](https://github.com/KingMM5546/Nowaste/issues/28) and [Gate 1 #29](https://github.com/KingMM5546/Nowaste/issues/29).

## Render captures

These are original F12 PNGs from the actual street at the High preset, with matched camera positions before and after. The distances are measured horizontally from the shared cabinet front x=−7.675 m. The overlay runs enable Godot’s **Visible Collision Shapes** through `--debug-collisions`.

| View | Baseline | Integrated |
| --- | --- | --- |
| Spawn, day | [Before](before-day-spawn.png) | [After](after-day-spawn.png) |
| Spawn, night | [Before](before-night-spawn.png) | [After](after-night-spawn.png) |
| Crossing, day | [Before](before-day-crossing.png) | [After](after-day-crossing.png) |
| Crossing, night | [Before](before-night-crossing.png) | [After](after-night-crossing.png) |
| 6 m intake, day | [Before](before-day-intake-6m.png) | [After](after-day-intake-6m.png) |
| 6 m intake, night | [Before](before-night-intake-6m.png) | [After](after-night-intake-6m.png) |
| 2 m intake, day | [Before](before-day-intake-2m.png) | [After](after-day-intake-2m.png) |
| 2 m intake, night | [Before](before-night-intake-2m.png) | [After](after-night-intake-2m.png) |
| Collider overlay, day | [Before](before-day-intake-collision.png) | [After](after-day-intake-collision.png) |
| Collider overlay, night | [Before](before-night-intake-collision.png) | [After](after-night-intake-collision.png) |

At 2 m, the intake rollers, feed sign and READY panel read in both lighting states. The warm station light makes the intake clearer at night. The asset is in storefront shade by day, and smaller labels lose legibility from farther along the street.

## Movement and automated checks

- Fresh import, main scene smoke, day/night route and graphics settings checks passed on both trees. All three perimeter regressions still stopped at **z≈−43.05, z≈+43.05, and x≈+21.13 m**, with floor contact. [Baseline validator](before-validate.log) · [Integration validator](after-validate.log)
- The integration test verifies all **123 visible meshes** lie within the original street box, the intake faces +X, and an approach ray hits the original cabinet at **x=−7.675 m**. The existing lane from **x≈−6.2 m** remains clear. [Integration validator](after-validate.log)
- The Windows controller walked past the station at x=−6.2 m, approached from both sidewalk ends, traversed the rear gap at x≈−9.45 m, and bypassed the station at night. Pushing into the intake stopped the player at **x≈−7.355 m** in both revisions. The existing **0.10 m** rear apron step blocks direct re-entry onto the sidewalk from the lower surface in both revisions. The in-sidewalk approaches remain clear. [Baseline movement](before-walk-verified.log) · [Integration movement](after-walk-final.log)

## Observed rendering cost

Each reading is a roughly 2.5-second stationary window after warm-up, at 1920 × 1080 output with VSync disabled. High renders at 100% and Performance at 67% 3D scale. FPS is the delta in drawn frames divided by wall-clock time. Frame time is derived from that throughput. Draw calls and primitives come from Godot’s whole-frame counters and can include passes beyond the visible mesh. The delivered source reports **10,181 art triangles**. Rendered primitives and source triangles measure different things.

| Preset | Light | Distance | FPS before → after | ms/frame before → after | Draw calls before → after | Primitives before → after |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| High | day | 6 m | 81.2 → 39.2 | 12.3 → 25.5 | 87 → 321 | 5196 → 25398 |
| High | day | 2 m | 70.2 → 38.6 | 14.3 → 25.9 | 54 → 290 | 824 → 21066 |
| High | night | 6 m | 59.0 → 37.0 | 16.9 → 27.0 | 87 → 321 | 5196 → 25398 |
| High | night | 2 m | 53.8 → 36.1 | 18.6 → 27.7 | 54 → 290 | 824 → 21066 |
| Performance | day | 6 m | 169.3 → 47.6 | 5.9 → 21.0 | 87 → 321 | 5196 → 23682 |
| Performance | day | 2 m | 171.7 → 49.2 | 5.8 → 20.3 | 54 → 290 | 824 → 19814 |
| Performance | night | 6 m | 136.9 → 47.6 | 7.3 → 21.0 | 87 → 321 | 5196 → 23682 |
| Performance | night | 2 m | 133.1 → 52.5 | 7.5 → 19.0 | 54 → 290 | 824 → 19814 |

The integrated station measured **36.1–39.2 FPS on High** and **47.6–52.5 FPS on Performance** in these views. Both fall below the 60 FPS profiling goal on this system. Performance drew fewer frame primitives at the same views and retained the same draw-call count. These are short, local samples for the integrated scene. GPU timer instrumentation stalled in the first baseline process after its screenshot sequence, so the timing pass was repeated with Godot’s frame counters for both builds. Separate CPU/GPU timings, isolated mesh LOD transitions, and wider hardware coverage remain open in [#28](https://github.com/KingMM5546/Nowaste/issues/28). Both renderer builds emitted the pre-existing GraphicsSettings parameter-shadowing warning. The successful render runs had no engine or script errors. [Baseline metrics](before-metrics.log) · [Integration metrics](after-capture.log)

## Reproduce

Use the Windows Godot 4.7.2 Standard console executable for `$GodotConsole` and run from each project root. Save the [evidence driver](windows-driver.gd.txt) as a `.gd` file outside the project and set `$Driver` to that path.

```powershell
.\tools\validate.ps1 -GodotExe $GodotConsole
& $GodotConsole --path . --resolution 1920x1080 --position 0,0 --debug --disable-vsync --script $Driver -- before capture
& $GodotConsole --path . --resolution 1920x1080 --position 0,0 --debug --debug-collisions --script $Driver -- before walk
```

Substitute `after` on the integration checkout. Use mode `metrics` instead of `capture` to run only the render samples. The driver sends keyboard events through the production controller, sets fixed camera viewpoints for matched screenshots, and changes presets through the real settings service without saving the profile. Paths in the shared traces are redacted.

To repeat manually, start the street, press R, walk along the west sidewalk to z≈−29, and approach the orange intake from the east. Hold movement into the intake to confirm the box stops the player. Step back into the x≈−6.2 lane, walk past both ends, press N, and repeat the approach. Use **Debug → Visible Collision Shapes** to inspect the single cabinet box.

## Capture integrity

| Attached file | Original F12 filename | SHA-256 |
| --- | --- | --- |
| before-day-spawn.png | `nowaste_day_12917.png` | `4b33cbca631312c3efb55b16215fa3d02379c438d0a5f94510f9a02de729a11c` |
| before-day-crossing.png | `nowaste_day_14033.png` | `4f889ca6c7742d689362b016eae28786e54c07088666f0327c5c969862f3789f` |
| before-day-intake-6m.png | `nowaste_day_15122.png` | `71dbc22539754f41a233dad8435a0c3c1a5d99b6ab7258a917ff1d42cdefebb5` |
| before-day-intake-2m.png | `nowaste_day_16182.png` | `668474c9d2188928cd9eef6500965f9a03a985b362674134e1251723cc18f21b` |
| before-night-spawn.png | `nowaste_night_17601.png` | `c666046adb04471303464a450ea2e7947ee6df51c0fd69b00702bd16a8f1bbe9` |
| before-night-crossing.png | `nowaste_night_18719.png` | `7bc5b5fd38c8dab6e928c678260b2cbbedbf922276cbffa9855dda6488ece32a` |
| before-night-intake-6m.png | `nowaste_night_19897.png` | `501347405b23b0bca467a53ddd3b6a08be000b2cf59d62d04c939d49cce8aa24` |
| before-night-intake-2m.png | `nowaste_night_21170.png` | `bf7c2dac6d8e8e9bf55fb916bb2709909c76593987d229032faffb533d7ce503` |
| before-day-intake-collision.png | `nowaste_day_37559.png` | `dede227844946dd1ed71d264e620a8342a6b6cd3c97aa14a24a73e5ff5d7d417` |
| before-night-intake-collision.png | `nowaste_night_38800.png` | `ee8d149b2d63d593504a6ab648a1209fa1a3e709405a52d94ed53ad00ac88e59` |
| after-day-spawn.png | `nowaste_day_18680.png` | `c59cf3b5bb6d06bf12c6c35c3b8ba7fc320672c43edee25b7bfbbbbc174b9f16` |
| after-day-crossing.png | `nowaste_day_19786.png` | `67145bbe5b40ca14ccad31d050ca18fd93083d46d88402927e4da19845f6a7ac` |
| after-day-intake-6m.png | `nowaste_day_20913.png` | `71ce17b0ebc6f004acd6d77a091c041af3c7ace3146672db4d7ff8e3c588776d` |
| after-day-intake-2m.png | `nowaste_day_21972.png` | `1050a8a508b5679b7229cb8915183e4140da8e017197c684b3113600bdb57019` |
| after-night-spawn.png | `nowaste_night_23358.png` | `121035069ec1dc54c0f2f99bbc0935fa44dfbceb9a7f4da401b59bd58fd7aaed` |
| after-night-crossing.png | `nowaste_night_24500.png` | `ccad27c7f2a1f48845d4481136452b552ec7724c5705991dcdd8ba49ee45b869` |
| after-night-intake-6m.png | `nowaste_night_25737.png` | `5205d052290d6adcf32e4f1e41a5419bc6a4734555237ebbe05ed1257eed9a72` |
| after-night-intake-2m.png | `nowaste_night_27053.png` | `a3217511bdeede952f9a6ebd00e82e5568821b26125e64317c4d33519a6ddc38` |
| after-day-intake-collision.png | `nowaste_day_36785.png` | `e1f972178d0263fa300a6d78c700559b78a28dd38095ea9a09b33c93fa96fcf4` |
| after-night-intake-collision.png | `nowaste_night_38013.png` | `7d39a36de5c19898719788ad4d7561662df5455ff1a333a97affe6c243b4bfe2` |
