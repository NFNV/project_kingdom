# Forest floor and water shores

28 original painted cutouts created with the built-in `image_gen.imagegen` tool.
Every asset is a separate transparent PNG. The selected generated files are
copied byte for byte into `textures/`; no backgrounds, shadows or color
corrections were baked into them afterward. Godot import settings generate
mipmaps and fix transparent border colors without altering the source PNGs.

## Preview and reuse

Open **showcase.tscn** and use **Run Current Scene** for a gallery of all 28 pieces.
[Forest sheet](preview_forest.jpg) and [shore sheet](preview_shore.jpg) are labeled
review sheets; use the transparent originals for the game.
[World placement preview](world_placement_preview.jpg) shows the integrated pond,
woodland, crossing and beach views captured from Godot.

Drag a scene from **props/** into a 2D scene. Each scene shares a matching
**resources/*.tres** asset definition and uses `nature_prop.gd` to render it.
The node origin is its calibrated ground or water contact, including the offset
between hanging foliage and the actual base. **Display Height** controls the
visible art height in pixels. **Show Shadow** adds a separate, optional ground
shadow; floating assets omit it. Node modulation supplies scene lighting.

The resource exposes the original texture, a non-destructive source rectangle,
contact pixel, suggested map height, footprint, collision radius, placement mode
and permitted surfaces. Edit a resource for shared changes, or make it unique
for a local variation. `nature_catalog.gd` provides `find(asset_id)` and `all()`.

Standalone prop scenes carry placement guidance and do not automatically add
collision or navigation. The overworld adapter in `../../nature_dressing.gd`
uses the same resources for 458 saved placements in `../../nature_details.tscn`,
plus a footbridge and stepping-stone crossing in `../../nature_crossings.tres`.
It enforces habitats and road clearance, gives larger logs, stumps, rocks and
bushes collision, and keeps ground cover nonblocking. The crossing resource
shares actual walkable paths with water boundaries and the map. Reusing a
crossing elsewhere requires aligning its artwork, path and dry-bank endpoints.

In the overworld editor, open **NatureDetails**, select a marker and choose its
**Kind** from the complete kit. Move its group to move a whole arrangement.
Floating leaf clusters and stepping stones use projected ground cards; upright
plants and deadwood use grounded billboards. The runtime cache uses the original
crop and contact data. The kit's gallery and standalone scenes remain reusable
independently of the overworld adapter.

## Forest floor — 14 pieces

| IDs | Contents |
| --- | --- |
| `fern_broad`, `fern_upright`, `fern_unfurling` | Three different fern silhouettes |
| `bush_white_blossom`, `bush_blue_blossom`, `bush_rose_blossom` | Three flowering shrubs |
| `mushrooms_ochre`, `mushrooms_red` | Two mushroom clusters |
| `log_mossy`, `log_hollow` | Two fallen logs |
| `stump_old`, `stump_mossy` | Broken and cut stumps |
| `branch_pile`, `exposed_roots` | Low forest dressing |

Forest habitats use `forest` and `grass`, excluding sand and water.

## Water and shores — 14 pieces

| IDs | Contents |
| --- | --- |
| `reeds_tall`, `reeds_short`, `cattails` | Banks and shallow water plants |
| `lily_pads_green`, `lily_pads_flower` | Two floating clusters |
| `shore_stones_small`, `shore_stones_layered`, `shore_stones_mossy` | Three rock arrangements |
| `driftwood_branch`, `driftwood_root` | Two bleached wood shapes |
| `bank_grass_soft`, `bank_grass_rush` | Two bank grass clumps |
| `wooden_footbridge`, `stepping_stones` | Two crossing illustrations |

Shore resources distinguish `bank`, `shallow_water`, `water`, `sand`, `grass`
and `crossing` uses. Keep forest shrubs and ferns inland; favor driftwood and
stones on the beach, reeds at water edges, and lily pads on calm pools.

## Sources and validation

[PROMPTS.json](PROMPTS.json) records the complete individual prompts and built-in
generation mode. [manifest.json](manifest.json) records original generated
locations, SHA-256 hashes, image dimensions, alpha ranges, crop rectangles,
contacts and the matching resource and scene paths. The PNGs in this directory
are the durable project copies; the original generator paths are provenance.

Run `validate.gd` headlessly to verify the entire catalog, separate art sources,
mipmaps, transparent padding, crops, anchors, habitat guidance and instantiation
of all 28 scenes. Under native Godot, append `-- --capture` to save a rendered
gallery to `/tmp/kingdom_nature_kit_godot.png`.
