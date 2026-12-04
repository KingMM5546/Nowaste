# [Art] Shift Zero city layout

Issue #92 puts Eli Mercer's crew lot inside the playable first street and stages the corporate, rail, and municipal blocks beyond the existing gates. Positions are in metres. North is negative Z, east is positive X, and the working crossing is at Z=0.

[Dimensioned layout drawing](ART_EVIDENCE/issue-92/layout-plan.png) · [Windows evidence and measurements](ART_EVIDENCE/issue-92/README.md)

## Playable Shift Zero

| Element | Extents or position | Access |
| --- | --- | --- |
| Existing spine | Road X −4.50 to +4.50, Z −44 to +44 | Existing 9 m road and crossing |
| Existing sidewalks | X −9.10 to −4.50 and +4.50 to +9.10 | 2.04 m swept lanes centered at X≈±6.13 |
| Eli's crew apron | X −21.90 to −9.10, Z +19.50 to +36.95 | Meets the west sidewalk at grade |
| Eli's Operations Hub | Pivot (−16.10, 0, +28.00), yaw +90°, unit scale | Door (−11.13, +0.054, +24.75) faces east |
| Crew entry ramp | X −10.79 to −9.52, Z +23.64 to +25.86 | 42 mm rise over 1.27 m, followed by a 12 mm lip |
| Crew bollards | X −9.53 to −9.32, with Z +23.03 to +23.24 and +26.35 to +26.56 | Guard the apron beyond the sidewalk |
| RECLAIM-01 | Cabinet center (−8.35, +1.35, −29.00) | Existing west sidewalk and rear curb loop |
| North/South gate lines | Z ±43.60 across the road and sidewalk wings | Closed |
| West/East yard boundaries | X ±21.68 | Closed, with short returns sealing the gap behind Eli's workshop |

The crew lot replaces the former WestFactory_3 placeholder. Second Shift and NoTrash Intake Annex keep their existing lots. The South Gate transit plaque moves to the workshop's south wall. From spawn, follow the west sidewalk to Z=+24.75 and turn straight into the amber canopy. The opening measures 2.08 m between collision jambs.

| Original marker | World target (X, Y, Z) | Standing pad (X, Z) |
| --- | --- | --- |
| UpgradeBench | (−19.35, 1.04, +32.98) | (−18.71, +32.98) |
| SkillsNotebook | (−19.54, 1.07, +28.89) | (−18.67, +28.89) |
| ToolStorage | (−18.58, 1.10, +22.43) | (−18.58, +23.13) |
| RestArea | (−14.86, 0.65, +23.40) | (−14.86, +24.05) |

## Closed city edges

The staged ground extends to X −52/+66 and Z −118/+63. Outer retaining walls cap the staged ground. Road and sidewalk surfaces join at grade behind the existing perimeter.

| Connection or district | Authored extent and character | Boundary |
| --- | --- | --- |
| North spine and walks | Road X −4.50 to +4.50, Z −90 to −44. Walks reach X±9.10. | North gate |
| Civic arterial | X −50 to +64, Z −99 to −90. Connects the north spine, western rail lots and east collector. | North gate |
| Corporate connector | X +4.50 to +45.50, Z −51.20 to −47. A 3.20 m walk connects the plot. | North gate |
| Corporate ward | Paved HQ plot X +10.50 to +41.00, Z −79 to −51.20. Pale stone and recessed blue glazing mark the office district. | North gate and closed lobby |
| NoTrash Headquarters | Pivot (+25.00, 0, −65.00), yaw −25°, unit scale. Oriented envelope approximately X +11.80 to +38.08, Z −76.62 to −53.12. | Solid podium and portal |
| West rail works | Rail service road X −31 to −25, Z −90 to +33, off the arterial. Freight exchange, press hall, repairs and depot use rust masonry, petroleum steel and raised roof plant. | North gate and west yard |
| East service row | Collector X +45.50 to +52.50, Z −90 to +39. Service spur from X +22.00 to +45.50 at Z +9.75 to +17.25. | East yard wall |
| South return | The service stub carries the existing 9 m spine to Z +59. Two low supply buildings and a street stop frame the end. | South gate |

The first HQ candidate at X=+29 put the crown behind the east factory roof from the crossing. Moving its pivot 4 m west opened that line of sight. The tower remains 39.5 m high and the portal faces south-southwest. Street views can partially conceal the podium.

The skyline uses Godot-native batched massing. Terrain, roads, walls, and building volumes have simple physics. The window bands, paint, roof flashing, and lenses are decorative. The crew stations reserve room for later interactions. The corporate lobby and future districts stay closed until their navigation and gameplay are ready.
