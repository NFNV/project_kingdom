PAINTED LEAF SHIELD

leaf_shield_views.png contains four views of the same painted oak-and-brass
shield, in a 2 x 2 grid: front, angled front, edge, and leather-strapped back.
The original generated RGBA pixels are preserved. registration.json contains
the opaque source regions, grip locations, dimensions and source PNG hash.
PROMPT.txt records the exact built-in image_gen prompt.

painted_shield.gd attaches the selected view to the existing animated hand.
Every angle is registered to the same height (40% of character display height)
and pivots at its grip. Left facings mirror the right-facing drawing. Front,
profile and rear views retain their correct body-layer order. A muzzle limit
prevents the rim from entering the character's face.

Holding F / L2 opens the shield into guard over .12s; releasing it settles
the carry pose over .18s. G / L1 performs the existing parry: a short wrist
preparation, a sharper sweep during the actual active window, then recovery.
Blocks, perfect parries and guard breaks call react() for separate spring
reactions. Impact sparks use contact_point() on the shield face. The hit label
keeps its original position. All visual clocks follow actor physics, pause
and hit pause.

The two existing shield items share this painting; ironleaf uses a slightly
cooler tint. Their item IDs and combat statistics are unchanged. The arena
player installs this renderer in place of its inherited flat shield. Main
campaign scripts and SVG inventory art are not replaced by this experiment.

The renderer expects the arena actor's guard/parry fields and equipment-pose
interface; another controller can provide the same interface when reusing it.
The PNG/AtlasTexture views can be reused independently in other scenes or UI.
capture_shield.gd records the actual cat and dog guard / block / parry poses.
