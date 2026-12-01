# Village life

16 original painted props generated with the built-in `image_gen.imagegen` tool,
matching Project Kingdom's cottages, stalls and nature cutouts. All selected
transparent PNGs are copied unchanged into **textures/**. Godot builds mipmaps
and fixes transparent border colors during import; the original files retain
their generated pixels and alpha.

| Family | Asset IDs |
| --- | --- |
| Barrels | `barrel_closed`, `barrel_apples` |
| Crates | `crate_closed`, `crate_vegetables` |
| Baskets | `basket_bread`, `basket_apples` |
| Sacks | `sacks_flour`, `sacks_grain` |
| Carts | `handcart_empty`, `handcart_produce` |
| Washing lines | `washing_line_linen`, `washing_line_clothes` |
| Signs | `sign_bakery`, `sign_inn` |
| Firewood | `firewood_stack`, `firewood_basket` |

## Reuse and preview

[Preview sheet](preview.jpg) shows every drawing. Open **showcase.tscn** and use
**Run Current Scene** for the Godot gallery. Every **props/*.tscn** can be dragged
into another 2D scene. These scenes share the reusable `nature_prop.gd` renderer
and `nature_asset.gd` resource model from the forest-and-shore kit. The node
origin is the calibrated ground contact. **Display Height** sets its visible
height; **Show Shadow** adds a separate optional shadow. The paintings can be
tinted by scene lighting.

[World placement preview](world_placement_preview.jpg) shows the actual mill
garden, Windsong, Palestone and night views captured from Godot.
[Mill garden detail](mill_garden_preview.jpg) shows the revised courtyard and
work yard without the scattered storage or laundry.
[Cleared windmill frontage](windmill_cleared_preview.jpg) shows the separate
Windsong windmill after removing its added loose props.

Each **resources/*.tres** contains its texture, source crop, contact pixel,
suggested map height, collision radius, footprint and suitable surfaces.
`village_catalog.gd` exposes `find(asset_id)` and `all()` and keeps shared
resources cached. Source PNGs remain separate from scene scale, lighting and
collision. Standalone prop scenes carry collision guidance; their destination
scene or game adapter supplies actual physics.

## Overworld placement

The live region uses **60 props in 25 editable groups**, saved in
`../../village_details.tscn`. Select **VillageDetails** in the region scene,
or open that file to move groups and individual markers. The existing **Kind**
dropdown includes all 16 types. Carts and washing lines show their automatic
rectangular footprints in the editor; a marker's explicit **Footprint** and
**Footprint Offset** can override the shared default.

Goods are grouped beside shops, working mills and cottages across Greenshire,
Windsong, the mill garden and Palestone. Bakery signs and bread baskets mark
bakery displays; produce baskets, barrels and carts belong near grocers and
stalls. Laundry and firewood sit at cottage sides, with room around the posts.
The mill uses wall-side household logs, flour sacks and a receiving barrel
inside its existing fenced work yard. Laundry remains in roomier cottage
yards in the other settlements.
Its original delivery cart, grain stock and firewood are retained; duplicate
carts and loose storage are removed. The fountain court and connecting apron
stay clear. The signs are scenery and do not add new interactions.
The windmill frontage, nearby produce stall and two adjacent cottages retain
their original scenery, with the added carts, sacks, barrels, inn sign,
crates, laundry and wood piles removed.

`../../village_dressing.gd` checks dry settled ground, proximity to buildings,
full painted width beside roads, crop plots, walls, fences, door/gate approaches
and wildlife shelters. Shop squares can hold displays; the mill fountain
court, connecting apron and through-roads remain clear. Smaller goods use circular collision; carts and washing lines use their
wide footprints. Runtime rendering uses the same cropped pixels and contacts,
day/night lighting, shadows, depth sorting and detail fading as the rest of the
overworld.

## Generation and verification

[PROMPTS.json](PROMPTS.json) records each complete prompt and built-in generation
mode. [manifest.json](manifest.json) records original generated locations,
dimensions, alpha ranges, SHA-256 hashes, contacts, source crops, suggested roles,
resources and scenes. Project copies are authoritative; original generator paths
are retained as provenance.

Run `../../test_village_life.gd` to validate source hashes, imports, reusable
scenes, actual placements, collision, approaches and existing
habitats. Native Godot with `-- --capture` saves shops, mill yards, cottages,
Windsong, Palestone and nighttime views under `/tmp/kingdom_village_*.png`.
