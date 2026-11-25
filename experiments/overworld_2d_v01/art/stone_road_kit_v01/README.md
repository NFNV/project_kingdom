# Painted stone roads

Four reusable original paintings generated with the built-in `image_gen.imagegen`
tool. Source PNGs are copied unchanged; import settings enable mipmaps for the
curved terrain renderer. Full prompts are in [PROMPTS.txt](PROMPTS.txt), and
dimensions, source locations and SHA-256 hashes are in [manifest.json](manifest.json).

| Asset | Use |
| --- | --- |
| `cobblestone_base.png` | Repeating pale limestone surface |
| `cobblestone_worn.png` | Matching stone layout with cracks, chips and slight moss |
| `curb_strip.png` | One row of curb blocks, repeated along a road's arc length |
| `weathering_decals.png` | Transparent 2 × 2 atlas: moss, cracks, chips, moss/leaves |

Open `greenshire_layout.tscn`, select a path under Roads and choose **Stone paving**
for Surface. Set Width, Wear and Width Variation, then save and run. Wear adjusts
the worn-surface blend and scattered decals. Curbs follow the curve automatically
and fade at junctions and plazas. Duplicated paths should use a unique Curve2D
resource before editing points independently. Other regions can reuse the same
four files and road baker; no separate turn or intersection drawings are required.

The six main Greenshire routes, Willowmere Road and Market Lane already use this
kit. Smaller shore paths remain gravel and the Moonlight approach remains dirt.
