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
and closes the two doors. The catalogue preview is separate from the live
placements described below.

[Kit and assembled examples](preview.png) · [Open doorways](preview_open.png)

## Initial live placements

Twelve props are placed in three editable scenes under `placements/`:

- `passage_landing.tscn`: wall-side limestone column, moon banner, candle tray
  and masonry by the western stair landing and archive approach.
- `undercroft_niche.tscn`: sarcophagus, grave ledger, candle offering and a small
  rubble pile along the western dry aisle.
- `chapel_entrance.tscn`: two candle stands framing the entrance, climbing roots
  on the existing broken pier and low roots along its edge.

Native player-camera views: [landing](placements/landing_preview.jpg),
[burial niche](placements/burial_preview.jpg),
[chapel entrance](placements/chapel_preview.jpg).

Edit these scenes directly, or open `../moonlight/layout.tscn` and choose the
room with **Preview Zone**. The editor and live game instantiate the same
placement scenes. `../../tools/dungeon_dressing.gd` registers each solid prop's
actual ground rectangles with the hub's click-to-move grid; the props supply
matching physical collision. Tall props bind their fade target to the live
player after room creation. Existing painted arches and the winch-controlled
chapel door remain in use.

`../../tools/test_dungeon_placement.gd` checks the live collision, navigation,
arrival/exit access, interaction access and quest-state preservation. The full
`../../tools/test_moonlight_adventure.gd` also walks the route physically and
completes the quest across saving, loading, death and return travel. The live
pass completed **61/61 placement checks** and **107/107 adventure checks**.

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
