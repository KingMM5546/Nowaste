# [Art] First Street visual overhaul

The playable boundary, road, crossing, recycler, and Operations Hub interactions retain their integrated layout. This pass makes the street read as a working borough. Repeated brick piers, cast stone belts, steel factory sash and foundry enamel connect five old shells. The buildings differentiate by material, light, service entrances, and the stories on their signs. The Second Shift and NoTrash shopfronts remain at grade, beneath new upper stories.

Shift Zero Recovery adds a cantilevered receiving canopy, a numbered bay and staged bales. The Operations Hub gains a materials rack, parts bins, compressed-air runs, work lights, wall finishes and a floor keep-clear line. Practical amber light distinguishes the receiving yard from the cooler street and cloud cover. New cast lamps, slatted benches and autumn trees occupy the existing furnishing zones.

Mara the shift fitter, Soren the borough clerk, and Iman the courier have editable Blender masters and distinct portraits, clothing and silhouettes. They have in-place Idle and Walk on 15-bone skeletons and are staged in a separate Godot scene. Space toggles locomotion there. Each resident's reference speed is defined in the review scene.

## Source and validation

All models, lettering and textures are original under NoWaste project terms. Bfont is the Blender built-in face. Material networks and packed procedural color/normal maps are retained in the .blend masters. LFS holds those masters and their packed .glb exports. See [measured GLB dimensions, triangles, materials and clips](meshes.json). The static exports group geometry by finish and facade zone. Runtime collision uses simple primitives and existing blockers. Godot import LOD is on for static assets. The skinned review exports keep their source silhouettes.

~~~powershell
& $Blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_shift_zero.py -- $PWD.Path
& $Blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_shift_zero_residents.py -- $PWD.Path
python tools/asset_audit.py
pwsh -NoProfile -File tools/validate.ps1 -GodotExe $Godot
& $Godot --headless --path . --script res://tests/first_street_daylight.gd
& $Godot --headless --path . --script res://tests/city_landmark_routes.gd
$render = @('--path', '.', '--rendering-method', 'forward_plus', '--rendering-driver', 'd3d12', '--resolution', '1920x1080', '--position', '0,0')
& $Godot @render --script res://tests/prototype_jump.gd
& $Godot @render --script res://tools/godot/city_integration_review.gd -- after $CityOutput city $ExactSha
& $Godot @render --script res://tools/godot/city_shadow_review.gd -- after $MatchedOutput $ExactSha
& $Godot @render --script res://tools/godot/shift_zero_overhaul_review.gd -- after $StreetOutput $ExactSha
& $Godot @render --script res://tools/godot/shift_zero_resident_capture.gd -- $ResidentOutput
~~~

For the baseline repeat the native capture commands with the baseline project as the render path, before in place of after, and Dev SHA d23ec6cd6046358e56586b00ecd577efd7cace14. Use an absolute path to the overhaul-specific capture driver from the Art branch. The High preset and live game HUD are visible in the direct Windows viewport captures.
