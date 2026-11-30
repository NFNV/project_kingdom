# Woodland variety

Three reusable tree cutouts generated with the built-in image_gen tool:

- `silver_birch.png`: a tall white twin trunk and an airy yellow-green crown.
- `copper_beech.png`: a broad rounded burgundy/copper summer canopy.
- `rowan.png`: an open green crown with small coral-red berry clusters.

The selected RGBA PNGs are copied unchanged from the generated outputs. Source
prompts and the birch cutout correction are in `PROMPTS.json`; original-file
hashes, source dimensions and trunk-contact pixels are in `manifest.json`.
The shared `art/ground_contacts.json` registers those same contact points for
runtime cropping, editor previews and grounding shadows. Textures have mipmaps
and use the existing projected-scenery cache and lighting.

Select the new kinds on any `palestone_prop.gd` marker to reuse them. The region
mixes them into 113 existing broadleaf placements and into `mixed_groves.tscn`,
which contains 204 additional trees in 28 movable, editable grove groups.
Heights vary within each grove; roads, water, buildings, fortifications and
landmark entrances retain clearance. Birches favour riverbanks and woodland
edges, rowans favour village approaches, and beeches provide sparse colour
accents near the western and northern routes.

`test_woodland_variety.gd` validates all added placements against the actual
region, road widths, water, collisions and calibrated root pixels. Run with
`-- --capture-trees` under native Godot to save six daytime route views and
a midnight view in `/tmp`. The general overworld suite also checks road travel,
the physical bridge, regional boundaries and the collision spatial grid.
