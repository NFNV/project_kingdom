# The Greenshire region

The overworld now treats Mosswood as a compact whole-city destination. Building
positions and footprints use 38% of the previous horizontal scale, with a readable
clock-hall skyline, market awnings, fountain, gardens, enclosing walls and a south
gate. The approach shows the whole town with countryside around it. A single
hand-painted city illustration now replaces the geometric drawing. Its gateway
is anchored at the existing town entrance; collision and travel remain in place.
The redundant terrain plaza circle is removed. A soft foundation shadow and small
grass tufts blend the painting into the road verge without covering the gateway.

The navigable region is 480 × 560 map units, 3.64 times the previous area. Its
scenery includes painted elms, waterside willows, fir groves, limestone
outcrops, a windmill and an ivy-covered ruin. The north road crosses Riverbend's
bridge and branches into a loop through Windsong Ridge and Ivykeep, or east to
Willowmere Lake and Palestone Coast. Trees are kept off road corridors. Lake,
river and sea boundaries block walking; the bridge remains a physical crossing.
Scenery collision uses a 16-unit spatial grid, checked against a full object scan.

The woodland variety pass adds silver birch, copper beech and berry-bearing
rowan paintings. Twenty-eight editable mixed groves add 204 trees along meadow
edges, riverbanks, village approaches, woodland margins and the northern routes.
Another 113 existing broadleaf placements use the new species at their original
positions. Clusters retain varied heights and clear space beside road shoulders;
water, buildings, fields, walls and landmark entrances stay accessible.
`Woodland/MixedGroves` instances `mixed_groves.tscn`; open that scene to move
whole groves or individual tree markers. The three new **Kind** choices work
on any scenery marker. Asset prompts and grounding metadata are documented in
`art/woodland_variety_v01/README.md`.

The wider woodland pass also replaces 278 pine placements with elm, birch,
rowan and copper beech, plus three beech accents in the southern broadleaf woods.
Each large woodland group now contains at least four tree kinds, including the
previously repetitive groves near the western rampart. Existing paintings and
varied heights keep the new mix consistent with the region's art.

Eight small pools and springs break up the meadows and northern woods. Four
curving streams connect the spring pools, with Meadow Brook joining the existing
Riverbend river. Irregular shores, soil banks, animated ripples and night shading
use the ground renderer. Thirty-one existing woodland props were moved onto dry
ground, and `water_banks.tscn` adds 25 waterside trees and rocks. Road widths,
door approaches and quest destinations remain clear.

The sandy coastal strip stays free of trees. Thirty-four former beach trees
were moved inland, with room for roots beyond the sand-to-grass transition.
Runtime placement applies the same coastal grass check to all tree species,
including decorative coastal pines, while leaving the beach walkable.

The forest-and-shore kit is now placed throughout the live region. There are
458 editable details in 34 groups under **NatureDetails**, plus a wooden
footbridge over Meadow Brook and stepping stones at Fernbrook. All 28 painted
asset types are used. Forest groups cluster ferns, flowering shrubs, mushrooms,
logs, stumps, branches and roots near existing trees. Reeds, cattails, grasses
and stones frame water; lily pads occupy calm pools. Beach details use sparse
driftwood and stones, keeping forest vegetation inland.

Open `nature_details.tscn` to move whole groups or individual markers. The existing
**Kind** dropdown now includes the full kit. Anchors, crops and habitat guidance
come from its shared resources in `art/nature_shore_kit_v01`. Placement checks
leave the full painted width clear of roads and exclude unsafe habitats and
wildlife shelter points. Ground cover is nonblocking; larger rocks, shrubs,
logs and stumps have foot collision. A spatial road index keeps startup checks
local. Details fade beyond 60–100 units; source PNGs remain unchanged.

Floating leaves and stepping stones project onto the curved ground plane, with
normal world lighting and depth. `nature_crossings.tres` shares the crossing
art sites, footprints and walkable paths with terrain collision and both maps.
Only those narrow paths permit walking over the streams. Rider and party use
the footbridge's deck height. When moving a crossing, adjust its art centre,
footprint and path together, then check both ends against dry banks.

`test_nature_placement.gd` verifies actual placements, all 28 asset kinds, habitats,
ground anchors, nonblocking cover, solid props, road clearance, crossing movement
and wildlife shelters. Native `-- --capture` saves meadow, ponds, woods, coast,
crossings and night views to `/tmp/kingdom_nature_world_*.png`.

The modular boundary library lives in `art/boundary_kit_v01/`. Its 12 original
paintings include timber rails/posts, a working open/closed gate, hedges,
endcaps, low limestone walls/pillars and three broken passage pieces. Reusable
piece scenes provide connection markers and ground collision; run scenes repeat
panels with shared supports along editable points. `showcase.tscn` is an
isolated assembly playground (WASD marker, Space/G gate), with 61 automated
checks for resources, open passages and joins in `test_boundaries.gd`. The
library does not replace existing live overworld boundaries.

The village-life kit adds 16 reusable paintings and 60 placed props in 25 groups:
barrels, crates, baskets, sacks, carts, washing lines, pictogram signs and
firewood. **VillageDetails** instances `village_details.tscn`, with groups named
for their district and nearby building. Shop displays, cottage household goods
and mill deliveries keep doors, gates and roads clear. Carts and washing lines
use wide rectangular collision; other goods use small foot colliders.
`village_dressing.gd` permits square paving while protecting road lanes, crop
plots, property boundaries, destination approaches and animal shelters. The
mill fountain court and connecting apron stay free of household/storage props;
flour and receiving goods belong inside its work yard. The windmill frontage
and adjacent cottages have their added loose props removed. The kit remains
available for reuse; selected kinds appear across Greenshire,
Windsong, the mill garden and Palestone.
The shared resource/prop system supplies crops, ground anchors, scaling and
lighting. See `art/village_life_kit_v01/README.md` for reusable scenes, prompts,
source metadata and previews. `test_village_life.gd` checks the kit and live
placements; native `-- --capture` saves day and night village views in `/tmp`.

Press **M** for a larger north-up region map with roads, water, vegetation areas,
landmark artwork and place names. Movement and animation pause while the map is
open. **Esc** or **M** returns to roaming. **1–8** preview the eight destinations;
these are development shortcuts, not unlocked fast travel.

## Editing the whole region in Godot

1. Open [greenshire_layout.tscn](greenshire_layout.tscn) in the **2D** workspace.
   Select **FrameEntireMap** in the Scene tree, move the pointer over the
   viewport, and press **Shift+F** to fit the whole region.
2. Select a **Roads** path to edit its points. The Inspector controls road
   **Width** and **Surface**: packed earth, shell gravel, stone paving or forest
   dirt. **Wear** controls stone weathering or earth wheel-track strength;
   narrow earth footpaths omit cart tracks automatically. **Width Variation** adds gentle organic variation
   (0 gives a uniform width). Use a unique curve resource when duplicating a path.
3. Move houses, lamps, and props under **Scenery**. Duplicate a marker and
   change its **Kind**, **Height**, and **Radius** to add a prop. **Woodland**
   groups the original trees and rocks by area. Its eye icon hides the group
   while editing. Delete a marker to remove it from the game.
4. Add a **Polygon2D** under **Squares** for limestone paving or under
   **Clearings** to suppress woodland in that area. The **Palestone** branch
   contains the existing coast layout. **LandmarkArt** marks fixed destinations
   used by travel and quests.
5. Drag **Crossings → RiverbendBridge** along the river. Its footprint and
   approach shortcut follow it. Adjust the road points to meet the new
   bridge ends.
6. Edit the rampart lines and gatehouses under **Fortifications**. The lines
   set the wall positions and thickness. Move the adjoining wall endpoints
   with a gatehouse so the stonework meets its towers. Reuse
   [gatehouse.tscn](gatehouse.tscn) or the separate paintings under
   [art/fortifications](art/fortifications).
7. Select **Waterways** and expand its shared **Waterways** resource, or open
   [regional_water.tres](regional_water.tres). Pond entries use `(east, north,
   east radius, north radius)`; streams contain map-space control points with a
   matching entry in **Stream Widths**. The editor preview shows the shorelines.
   Stream curves pass through the control points and smooth the bends
   automatically. Save and restart the scene to rebuild the terrain mask.
   **Woodland/WaterBanks** contains the editable shoreline props.

`waterways.gd` supplies the same shapes to terrain, walking boundaries, editor
preview and both maps. Terrain samples one floating-point distance field baked
at four samples per map unit. Walking retains a 0.75-unit margin from the water.
When moving water, check nearby scenery and road shoulders too; terrain editing
does not automatically relocate them. Run `test_waterland.gd` to check the
live water mask, shoreline collision, dry roads, props and regional tree variety.
Use `-- --capture-waterland` with native Godot for day, night and map screenshots
in `/tmp/kingdom_waterland_*.png`.

Save the layout and run the project normally. For a quick overworld-only
preview, open [world.tscn](world.tscn) and use **Run Current Scene**. The game
loads the saved placement scene and bakes the road and plaza surfaces from it.
Road texture, curved stone borders, weathering, earth shoulders, wheel wear and
junction blends are generated from these curves. Move a branch or change its width, save and
run again; no individual road drawings or intersection assets are needed.
The curved terrain renderer keeps material detail fixed in world coordinates.

The six main Greenshire routes, Willowmere Road and the lighthouse approach use the original
painted stone kit in [art/stone_road_kit_v01](art/stone_road_kit_v01). Two matching
cobblestone paintings blend weathering without changing their stone layout. A
curb strip repeats by distance along each curve and a transparent four-cell
atlas adds sparse moss, cracks and chips. The same kit covers plazas.

Coverage is baked at four pixels per map unit, with a separate wear field and a
two-channel floating-point field for signed lateral position and continuous
distance along the nearest route. This keeps curb blocks aligned around bends.
Overlapping roads fade borders and wheel marks at junctions. Gravel and
forest-dirt paths retain distinct appearances, and packed earth remains an
available preset. All four source
PNGs are preserved unchanged, with mipmaps enabled in their Godot imports.
See the kit's [prompts](art/stone_road_kit_v01/PROMPTS.txt) and
[manifest](art/stone_road_kit_v01/manifest.json) for generation records.

Palestone has one stone arrival lane feeding its village square and a stone
approach to the lighthouse steps. A separate narrow shell-gravel promenade
branches from the square to the coastal lookout. The former parallel Market
Lane and Square-to-Lighthouse shortcut were removed to avoid thin grass wedges
between overlapping surfaces. Cottage, bakehouse and stall aprons join the square;
the two benches and their planters sit on the square and lookout landing.
Edit these under **Palestone / Roads**, **Squares**, **Grounds** and **Scenery**.
**AccessPoints** marks the clear door approaches and seating spaces. The existing
coast return point and destination shortcut lie on the promenade. Run
`preview_palestone.gd` for native arrival, square, lighthouse, lookout and night
captures in `/tmp/kingdom_palestone_after_*.png`.

Validation (2026-11-25): 22 generated-road checks, 130 overworld checks and 64
atmosphere checks passed. Native 2560×1440 before/after captures cover meadow,
junction, bend, forest, coast and night. `preview_roads.gd` writes those captures
to `/tmp`; use `-- --stone` for the stone-road captures. The focused
`test_roads.gd` checks edits, widths, material presets, wheel lanes, continuous
profiles, junctions, deterministic baking, plaza transitions and curb direction/
distance continuity across bends and curve subdivision changes.

## Artwork

The initial four original transparent cutouts were generated with the built-in imagegen tool:

- `art/region/windmill.png`
- `art/region/ruins.png`
- `art/region/pine_grove.png`
- `art/region/coastal_rocks.png`

[Generation manifest](art/region/generation.json) preserves prompts, original output
paths, sizes, SHA-256 hashes and alpha inspection results. Original PNGs are
preserved byte for byte. The game crops transparent margins, reduces textures to
at most 768 pixels high and creates mipmaps in its startup cache; it never rewrites
the source artwork. Elm and willow art is reused from the existing
`anime_hub_assets_v06/scenery` collection. Small bushes remain native drawings.
The painted day and night panoramas
replace the old sky drawing. Two new landmark cutouts add a watermill and
lighthouse, and reused stalls, flowers, benches and lamps provide village dressing.
New source paths and prompts are in `art/region/expansion_generation.json`.
The city and three matching, smaller house illustrations are recorded in
[architecture generation manifest](art/architecture/generation.json). Their source
PNGs are preserved; the runtime limits house and city screen sizes.

Painted scenery and the city each have one authored view. The camera now stays
north-facing and tracks the player; camera rotation is disabled. Feet follow the
curved ground, and size and draw order follow the tracking camera.
Seventeen painted sources now use individual trunk/foundation contact pixels;
see [ground contacts](art/ground_contacts.json). Original PNGs are unchanged.
Wide footprints are hidden before their rear corners extend over the dome's
horizon, with a short fade near the conservative cutoff.

## Review

[Painted city](previews/fixed_city_day.png),
[city at night](previews/fixed_city_night.png),
[matching houses](previews/illustrated_hamlet.png),
[windmill](previews/windsong_ridge.png),
[lake](previews/willowmere_lake.png),
[ruins](previews/ivykeep_ruins.png),
[coast](previews/palestone_coast.png),
[regional map](previews/greenshire_map.png).

`test_results.json` records 130 checks. New checks sample every branch road at
half-unit spacing (1,477 clear samples outside the two landmark footprints), walk
an actual journey from the bridge's north bank to Windsong Ridge, compare the
collision grid with brute force over 600 positions, check water barriers, verify
whole-city framing and exercise real map/shortcut keyboard input.

Garden Square is connected through its southwest exit. Windsong Ridge also opens
the mill garden and enterable hearthroom with F near its windmill. Return through miniature
Mosswood’s south gate. The live journey is retained, and autosaves/F5 store a safe
town or mill-garden checkpoint using the existing save format. Other detailed locations,
encounters and world-map quests are not connected yet. See README.md for travel
controls and checkpoint behavior.
