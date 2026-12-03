# [Dev] Graphics settings verification

Measured December 3, 2026 on Windows with Godot 4.7.2 Standard (`ed1daf0bf`), D3D12 Forward+, Intel Core i5-1235U, and Intel Iris Xe. The output was 1920×1080 with V-Sync and the engine FPS limiter disabled. The street and assets came from `origin/dev` at `a317024`.

## Render and input checks

| Check | Observed result |
| --- | --- |
| Mesh detail alone | 101,390 → 4,334 visible primitives with the same preview camera and all other values held fixed. The fixed-detail box and floor stayed at 14. |
| Near/far sweep | The preview rotor stepped through 4,608 → 1,152 → 288 → 96 visible triangles, excluding the floor. All transitions repeated at the same sampled positions on the return sweep. Counts stayed stable across successive frames at each sampled distance. The near-field rotor retained its detailed silhouette on Ultra. Performance made distant silhouettes visibly coarser. |
| 3D scale alone | The Forward+ compositor reported a 1920×1080 internal buffer at 100% and 1286×723 at 67%. The 1920×1080 output was constant and the 2D overlay stayed sharp. |
| Sun shadows alone | A 4096 → 1024 directional atlas change altered rendered pixels at the same camera and other settings. The low setting produced wider, less defined shadow edges. |
| 3D MSAA alone | 2× → Off altered rendered pixels at the same camera, scale, mesh detail, and shadow setting. |
| Native menu input | F10 opened Graphics, paused the street and put focus on Preset. Tab moved to Mesh detail. Escape restored gameplay and captured input. A mouse click opened Settings in visible-pointer mode and Escape returned focus to the launcher. |
| Preferences | Separate native launches saved and loaded Custom, verified the restored High defaults, and recovered a deliberately malformed ConfigFile. Godot logged the expected parse diagnostic for the malformed fixture and the game applied High. |
| Integrated blockout | The automated route and collision checks passed. Day/night captures showed readable route markings, street lighting and the blockout recycler sign and panel at Performance. |

## Measurements

Each preset was warmed for 12 rendered frames before its capture and sampled for two seconds afterward. The preview used a fixed camera. The street used the current player camera on the same 10 m west-sidewalk pass per preset with scripted motion to match position by elapsed time. These are single-run measurements. The Custom sample used High mesh detail, 75% scale, Medium sun shadows and 2× MSAA.

CPU and GPU times are root-viewport rendering times. Wall time includes the rest of the frame. Visible and shadow primitives are the renderer's per-pass counts, which can count geometry in multiple passes. Memory values are Godot static allocation and rendering video-memory counters in MiB. GPU memory on this integrated adapter uses shared system memory.

| View | Preset | FPS | Wall ms | CPU ms | GPU ms | Visible prim. | Shadow prim. | Visible draws | Static MiB | Video MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Preview | Ultra | 48.66 | 20.55 | 0.75 | 19.01 | 101390 | 133664 | 3 | 94.36 | 351.30 |
| Preview | High | 84.22 | 11.87 | 0.46 | 10.10 | 32270 | 47264 | 4 | 94.36 | 178.92 |
| Preview | Balanced | 156.10 | 6.41 | 0.50 | 4.72 | 15854 | 27392 | 5 | 94.35 | 79.05 |
| Preview | Performance | 225.82 | 4.43 | 0.38 | 2.74 | 4334 | 7232 | 5 | 94.35 | 58.42 |
| Preview | Custom | 120.46 | 8.30 | 0.74 | 6.23 | 32270 | 47264 | 4 | 94.36 | 105.30 |
| Street day | Ultra | 33.05 | 30.26 | 2.50 | 28.55 | 48927 | 117895 | 112 | 101.24 | 465.38 |
| Street day | High | 58.62 | 17.06 | 1.37 | 15.32 | 48953 | 118371 | 112 | 101.24 | 293.01 |
| Street day | Balanced | 97.45 | 10.26 | 1.27 | 8.52 | 48964 | 118666 | 113 | 101.23 | 193.13 |
| Street day | Performance | 123.05 | 8.13 | 1.75 | 6.01 | 48990 | 119556 | 113 | 101.23 | 172.51 |
| Street day | Custom | 82.11 | 12.18 | 2.41 | 10.10 | 48923 | 117867 | 112 | 101.24 | 219.38 |
| Street night | Ultra | 32.81 | 30.48 | 1.64 | 29.12 | 48942 | 118023 | 112 | 101.93 | 465.38 |
| Street night | High | 56.22 | 17.79 | 1.16 | 16.21 | 48945 | 118032 | 112 | 101.93 | 293.01 |
| Street night | Balanced | 93.09 | 10.74 | 1.10 | 9.09 | 48953 | 118500 | 112 | 101.93 | 193.13 |
| Street night | Performance | 125.26 | 7.98 | 1.04 | 6.25 | 48955 | 118482 | 112 | 101.93 | 172.51 |
| Street night | Custom | 92.20 | 10.85 | 1.10 | 9.16 | 48950 | 118311 | 112 | 101.93 | 219.38 |

Street frame rates varied from about 33 FPS on Ultra to 123–125 FPS on Performance on this machine. The blockout uses fixed-detail meshes, which accounts for similar visible primitive counts across street presets. The preview measures the geometry savings available with LOD data.

## Unedited engine captures

[Street Graphics menu](street-graphics-menu.png) · [Isolated baseline](control-baseline.png) · [Low shadow atlas](control-shadows-low.png) · [MSAA off](control-msaa-off.png)

| Preset | Preview | Street day | Street night |
| --- | --- | --- | --- |
| Ultra | [PNG](preview-ultra.png) | [PNG](street_day-ultra.png) | [PNG](street_night-ultra.png) |
| High | [PNG](preview-high.png) | [PNG](street_day-high.png) | [PNG](street_night-high.png) |
| Balanced | [PNG](preview-balanced.png) | [PNG](street_day-balanced.png) | [PNG](street_night-balanced.png) |
| Performance | [PNG](preview-performance.png) | [PNG](street_day-performance.png) | [PNG](street_night-performance.png) |
| Custom | [PNG](preview-custom.png) | [PNG](street_day-custom.png) | [PNG](street_night-custom.png) |

Recycler approaches: [Day Ultra](recycler-day-ultra.png) · [Day Performance](recycler-day-performance.png) · [Night Ultra](recycler-night-ultra.png) · [Night Performance](recycler-night-performance.png)

## Reproduce

From the repository root with Godot 4.7.2 Standard:

```powershell
& ./tools/validate.ps1 -GodotExe $godot
& $godot --path . --resolution 1920x1080 --script res://tests/graphics_render_probe.gd
```

The native probe writes unedited PNGs to `user://qa/graphics` or to the directory in `NOWASTE_GRAPHICS_CAPTURE_DIR`. It reports `NOWASTE_GRAPHICS_RENDER_OK` on success. The project test script reports `NOWASTE_SMOKE_OK`, `NOWASTE_BLOCKOUT_OK`, and `NOWASTE_GRAPHICS_OK`.

For persistence, use a temporary `APPDATA` directory and run `& $godot --path . --script res://tests/graphics_settings.gd -- <step>` in separate processes for `restart-seed`, `restart-verify`, and `restart-defaults`, in that order. For corrupt-file recovery, write an incomplete `[graphics` section header to the isolated `user://graphics.cfg` and run `restart-corrupt`.

## Independent QA and gate status

- [ ] Independently repeat the preview and street checks. Use only the keyboard to open the menu, choose a preset, edit an option and restore defaults. Repeat with the mouse. Confirm focus and movement return to the expected state on close.
- [ ] Exercise the UI at a smaller window size and with a screen reader. Built-in accessible names, descriptions, live status and visible focus are present. A screen-reader session remains pending.
- [ ] Run the eventual production recycler and animated character meshes on the integrated street. Dev currently contains the fixed-detail blockout and placeholder recycler. Production asset LOD, character deformation and visible transitions need their own QA when those assets land.
- [ ] Repeat on other hardware tiers. This pass used one Windows GPU and a short scripted route. The 1080p/60 FPS target remains a goal.
- [ ] Obtain independent QA and creative-owner signoff. These checks cover the feature on the available blockout. Gate 1 approval and its perimeter work remain open.
