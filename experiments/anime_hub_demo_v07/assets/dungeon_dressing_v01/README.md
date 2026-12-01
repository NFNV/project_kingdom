# Dungeon dressing kit

Sixteen reusable transparent paintings for the Moonlight Forest dungeon route.

| Category | Pieces | Suggested use |
| --- | --- | --- |
| Columns | Intact limestone, broken stump | Passage supports, ruined aisles |
| Archways | Round stone, pointed root-wrapped | Lower Passages, Root Chapel |
| Doors | Oak leaf, iron-bound crypt leaf | Entrances and locked side rooms |
| Rubble | Small scatter, collapsed masonry | Corridor edges, damaged chambers |
| Roots | Climbing wall roots, low floor roots | Chapel walls and floor edges |
| Candles | Offering tray, bronze stand | Altars, niches, tomb offerings |
| Banners | Indigo moon banner, torn root banner | Castle passages, old chapel |
| Tombs | Sealed sarcophagus, flat grave ledger | Undercroft and burial niches |

Open `showcase.tscn` and press F6. Sixteen individual cards sit above three
assembled examples. WASD moves a gold marker through the examples; Space opens
and closes the two doors. This is a separate preview, with no dressing placed
into the live dungeon scenes yet.

[Kit and assembled examples](preview.png) · [Open doorways](preview_open.png)

## Reuse in Godot

Drag a scene from `props/` into a 2D scene. Its origin is the painted ground
contact; **Height Override** changes drawing and collision together. Reuse the
shared resource under **Asset** for crop, contact, scale and footprint changes.
Wall roots and banners have no ground obstruction. Low floor roots and small
candle trays are passable; rubble, columns, tombs and candle stands have ground
footprints. Arches block only their piers and retain an open center.

`assemblies/` contains reusable doorway and dressing arrangements. The frame
and leaf remain independent: set the **Door** child's **Door Open** property in
the Inspector or code. The leaf clears visually and removes its collision;
the surrounding arch remains. `door_changed` reports the new open state.
Quest locks, room changes and saved unlocks remain the responsibility of the
room/quest controller that eventually uses the doorway.

Candles use a separate, subtle animated light pool. Disable **Candlelight** to
keep the original painting without the effect. For tall foreground objects,
assign the player node to **Occlusion Target**: the painting fades while that
player is behind its silhouette, then restores opacity. Use a parent with
`y_sort_enabled` for ordinary foreground ordering.

These are painted 2D cutouts for the existing dungeon camera, with no rotation
set or 3D meshes. Wall pieces should be placed on existing wall art; they do not
create walls or navigation on their own. Ground collision is separate from
the tall painted silhouettes.

## Sources and validation

Generated with built-in `image_gen.imagegen`, using transparent backgrounds.
`PROMPTS.json` stores all complete prompts. `manifest.json` stores selected
source paths, SHA-256 hashes, source dimensions, crops and placement metadata.
PNG files in `textures/` are unchanged copies of generated originals; cropping
and alignment are non-destructive resource settings. Imports include mipmaps.

Validation: **87/87 checks passed**; native closed/open previews were inspected.

Run `test_dungeon_kit.gd` headlessly to validate the sources, reusable scenes,
door collision, open arches, passable dressing, candle toggles and foreground
fading. Run the showcase natively with `-- --capture` to save open/closed
screenshots under `/tmp/kingdom_dungeon_dressing_*.png`.
