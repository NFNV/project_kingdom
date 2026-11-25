# Watermill neighborhood

The first neighborhood adapts the concept sketch to the existing southern
riverbank west of Mosswood. The watermill stays at its original world position
(-88, 70), and the existing regional bridge stays in place. The main lane joins
a compact courtyard loop; separate paths reach each cottage, the mill door,
gardens, orchard and working yard. A stone-lined millrace connects the wheel to
the river, with a matching water barrier and a gap in the yard's northern fence.
No new interior portals or NPC routines are
introduced by this scenery pass.

The courtyard centerpiece is the existing painted fountain with source-registered
flowing water and ripples, centered on the paved area. The bench sits on the
northeastern paving with its illustrated seat facing southwest toward the basin,
framed by paired flowerbeds. The cottage planters flank their entrances with
clear front approaches. The well sits beside the western cottage, reached by
its own short lane. Orchard and vegetable boundaries use timber fences.

## Editing

Open [mill_neighborhood.tscn](mill_neighborhood.tscn) in Godot's 2D workspace.
Select **FrameNeighborhood**, hover the viewport and press **Shift+F** to fit it.
You can also expand **MillNeighborhood** in
[greenshire_layout.tscn](greenshire_layout.tscn); editable children are enabled.

- **Scenery** contains individually placed cottages, props and crops.
- **Roads** contains the door paths and loop. Make a duplicated Curve2D unique
  before editing it independently.
- **Squares** defines the stone courtyard. **Grounds** defines earth in the
  working yard, vegetable garden and wheat field; `metadata/surface` selects
  the existing road material channel.
- **Boundaries** contains timber fences, stone walls and the two open garden
  gate leaves. Edit their Line2D points; both rendering and collision follow
  those points. Keep actual gaps between separate runs for entrances.
- **AccessPoints** marks the arrival, door approaches, gates and well approach.
  The navigation test checks that these remain reachable from the main lane.
- **Clearings** reserves the block against the old scattered woodland.
- **Watercourses / WaterwheelRace** defines the narrow water channel. Its two
  endpoints feed the ground shader and the same collision run. Keep the northern
  endpoint inside the river when moving it.

Positions are ordinary editor coordinates. Runtime north is negative editor Y.
Prop Height is the painted sprite's world height. Radius is the original round
collider; optional Footprint is a full rectangular ground size, with its offset
expressed as (east, north). Building footprints sit behind their front steps,
allowing the door approach to remain clear. Props keep individual depth sorting.

## Reusable kit

[props](props) contains standalone scenes for the well, cart, sacks, firewood,
vegetable bed, wheat patch, apple tree, garden fountain, timber fence and garden wall. Duplicate
or instance them inside a district's **Scenery** or **Boundaries** folder.
The existing cottages, lamps, flower planters, bench and fountain painting are
reused. `courtyard_fountain.gd` maps moving water to the fountain's original
source pixels through the same crop, foot anchor and transform as its sprite.

Original new PNGs live in [art/mill_neighborhood_v01](art/mill_neighborhood_v01).
They were generated with the built-in `image_gen.imagegen` tool using the
existing watermill as a style reference. The six small props share one atlas,
the four boundary pieces share a second atlas, and the apple tree is separate.
Runtime/editor crops leave the original PNG bytes unchanged. Atlas crops are
in `region_dressing.gd` and `mill_neighborhood.gd`; imports use mipmaps.
See [prompts](art/mill_neighborhood_v01/PROMPTS.txt) and
[manifest](art/mill_neighborhood_v01/manifest.json).

## Verification

`test_mill_neighborhood.gd` checks actual road clearance, flood-fill reachability
to every entrance, planted scenery, independent atlas crops, property collisions
and removal of random woodland from the authored clearing.
`preview_mill_neighborhood.gd` captures the real game at arrival, courtyard,
yard, garden and night viewpoints into `/tmp/kingdom_mill_*.png`, plus a placement
plan rendered from the same saved scene nodes. Verification on 2026-11-25:
47 neighborhood and 130 overworld checks cover the furnished courtyard and its
approaches. The preceding road and atmosphere checks passed 22 and 64 checks.
