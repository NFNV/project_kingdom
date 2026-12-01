# Modular boundary kit

Twelve original transparent paintings for Project Kingdom: timber rails, joining
post, closed gate, open gate, broken rails; clipped hedge, rounded hedge end,
hedge opening; low limestone wall, joining pillar, ruined opening and wall end.

Open `showcase.tscn` and run the current scene with F6. The top cards show each
painting; the playground below assembles all three materials. Move the gold
marker with WASD and toggle the gate with Space or G. Its collision follows
the open state. Broken centers are real passages, with collision on each side.

[Kit and assembled examples](preview.png) · [Open gate](preview_open.png)

## Reuse

- Drag a scene from `pieces/` into a 2D scene. Its origin is the left ground
  contact. Set **End Point** to adjust its span; **Start** and **End** markers
  show the connection points. A 16-pixel editor grid works with the standard
  192-pixel panels. Keep shared posts as separate pieces.
- For longer boundaries, drag a scene from `assemblies/`. Edit **Points** and
  **Panel Length**; the run repeats panels and places one support per junction.
  Timber and stone include joining posts/pillars. Hedges join without supports.
- Add `pieces/timber_gate_closed.tscn` between runs. Set **Gate Open** in the
  Inspector or code. It switches to the separate open painting and removes
  collision from the opening while keeping the hinge side occupied.
- Endcaps close exposed wall and hedge ends. Broken pieces include transparent
  walk-through gaps, calibrated against the original paintings.

These are front-facing painted components. Sloping ground spans shear the art
while keeping uprights vertical. Purely vertical screen spans are viewed edge
on; use diagonal ground runs for readable depth. Panel sprites are compressed
to their authored span; avoid extreme lengths and let `boundary_run.gd` repeat
them instead. This kit has its own screen-space collision and is demonstrated
in an isolated preview; it has not replaced boundaries in the overworld.

`boundary_asset.gd` stores each source crop, painted height, ground lift, nominal
span and solid intervals. `boundary_piece.gd` renders the same original pixels
and builds collision at the ground line. Shared resources allow future world
projection adapters without copying or repainting the source art.

## Source and validation

Artwork was generated with the built-in imagegen tool and a transparent
background. `PROMPTS.json` records the complete prompt set. `manifest.json`
records the source paths, alpha range, SHA-256 hashes and calibration. The PNGs
in `textures/` are unmodified copies of the selected generated originals.
Mipmapped imports preserve transparency; cropping happens in the resources.

Run `test_boundaries.gd` headlessly to check original hashes, reusable scenes,
gate state/collision, broken openings and shared-support assembly. Run
`showcase.tscn -- --capture` natively for closed/open screenshots in
`/tmp/kingdom_boundaries_*.png`.
