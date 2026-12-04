# Issue #89 landmark source and placement proposal

Both wrappers use metre units, a ground-level centre origin, and local **+Z** toward the entrance. Set the wrapper transform at unit scale. Its `Collision` body and `Markers` stay active when the visual LOD switches. Issue #92 owns placement, adjoining grade, street lights and verification of routes on the actual block. [Issue #89](https://github.com/KingMM5546/Nowaste/issues/89) · [Issue #92](https://github.com/KingMM5546/Nowaste/issues/92)

| Asset | Maximum width × depth × height | Local X | Local Z | Entrance |
|---|---|---|---|---|
| `eli_operations_hub.tscn` | 14.40 × 11.49 × 6.52 m | −7.20 to 7.20 | −5.19 to 6.30 | `Markers/Entrance` at (3.25, 0.054, 4.97), open; 2.08 m between collision jambs, 2.78 m clear header |
| `notrash_headquarters.tscn` | 21.60 × 15.86 × 39.50 m | −10.80 to 10.80 | −7.78 to 8.08 | `Markers/Entrance` at (0, 0.05, 7.70), facing a closed 5.32 m portal; no HQ interior in Issue #89 |

## Eli’s Operations Hub

The paired sawtooth roof, painted shop board and amber crew canopy identify Eli’s hub from street level. Oxidized teal cladding and masonry repairs wrap a collection of repurposed shop fittings. Use the named markers as interaction targets and keep the floor positions free for the player. The central floor connects all four stations without requiring passage between the furnishings.

| Marker | Marker position (X, Y, Z) | Tested standing position (X, Z) |
|---|---|---|
| `Markers/UpgradeBench` | (−4.98, 1.04, −3.25) | (−4.98, −2.61) |
| `Markers/SkillsNotebook` | (−0.89, 1.07, −3.44) | (−0.89, −2.57) |
| `Markers/ToolStorage` | (5.57, 1.10, −2.48) | (4.87, −2.48) |
| `Markers/RestArea` | (4.60, 0.65, 1.24) | (3.95, 1.24) |

**Placement candidate for #92.** Re-author the existing west-south lot around `WestFactory_3` with the hub pivot at **(−16.10, 0, +28.00), yaw +90°**. The wrapper envelope is approximately world X [−21.29, −9.80] and Z [+20.80, +35.20]. The entrance faces east at about (−11.13, 0.054, +24.75). From the spawn sidewalk at X≈−6.20, follow the sidewalk north to Z≈+24.75 and take a straight west approach. Reserve a clear 2.1 m crossing through the furniture/apron zone and blend the 54 mm interior slab into the ground-level approach. Keep the narrow rear gap against the yard boundary sealed. Replace that lot’s old shell and collider together when #92 takes ownership, and recheck the route from the hub to the recycler. Use the warm crew canopy as the first-person arrival cue at daytime and night.

## NoTrash Headquarters

The asymmetrical stepped wings, rigid titanium ribs and overhanging illuminated executive crown give Voss a silhouette at skyline scale. Use the lit logo and upper spine as the long-range cues. The low podium is the pedestrian-scale address. The exterior colliders enclose the podium, entrance, setbacks, wings and crown. Keep the closed portal collidable while the approach stays accessible.

**Placement candidate for #92.** Reserve a **30 × 28 m** corporate plot beyond the current north gate, with a pivot at **(+29.00, 0, −65.00), yaw −25°**. The oriented visual envelope fits approximately X [+15.80, +42.08], Z [−76.62, −53.12]. The portal faces south-southwest and its marker lands at about (+25.75, 0.05, −58.02). The future approach should run along a dedicated plaza spur from the block extension. Reserve a clear 3 m plaza walk and grade it flush to the podium. Keep the current gate and sidewalk bounds closed until that route has adjoining ground and its own perimeter.

Check the crown at 1.68 m from spawn (−6.2, +36), the centre crossing (0, 0), and the recycler approach (−6.2, −29). The first two views should carry the crown and enough of the wings to read the stepped silhouette. Framing may conceal the lower podium behind street buildings. Check storefront and lamp occlusion as well as visual competition with the recycler. These coordinates are candidates against the Dev street at `f382486`; the standalone review verifies a crown sightline at its own staging position.

## Source and runtime details

Original NoWaste models, procedural material palette and Blender Bfont lettering. Both `.blend` masters contain named editable components and a separate authored distance collection. Runtime exports batch by material. Close lettering, frame bevels and station furnishing details are preserved in the masters. The distance geometry keeps the hub’s roof, entrance and basic furniture and the HQ’s silhouette, podium and light blades. Hub transitions at 40/46 m and HQ at 70/82 m, measured from local centre heights of 2.5 m and 12 m respectively. The 3/6 m hysteresis on either side prevents repeated switching around the midpoint. See the [standalone review](../ASSET_REVIEWS/ISSUE_89_LANDMARKS/README.md) for native measurement and captures.
