PAINTED QUICKSTEP EVASION

Four original RGBA sprite sheets, each with six whole-body painted poses:
cat_front.png, cat_back.png, dog_front.png, dog_back.png.
Layout: 3 columns x 2 rows, 512 x 512 cells. Left-facing views mirror the
corresponding right-facing drawing. The viewing angle is held during a dodge;
the movement direction is independent when locked onto an enemy.

The character lowers its weight, pushes off, takes a low evasive step, catches
its balance, and recovers. Every frame stays upright. The renderer replaces
the whole figure with a painted pose; it does not spin the idle sprite or use
the discarded skeletal experiment.

V / Ctrl / Circle with movement held: quickstep in that direction.
No movement held: backstep while retaining the current facing.
Travel: 132 ground units, concentrated between .035s and .30s.
Recovery finishes at .46s. Stamina cost is 28; cooldown is .64s.
Normal protection remains .06s to .30s; exhausted protection ends at .13s.
Both Current and Tuned use this evasive movement; F2 compares sword tuning.

quickstep_art.gd can be reused in other scenes. It selects a whole painted
pose, uses one size reference for the shared south/east/west drawing, mirrors
the needed view and places
the registered boots at the ground origin. Its travel() function supplies the
cumulative movement curve. The caller owns collision, input, stamina, damage
protection and lifetime.

registration.json contains pixel measurements and PNG hashes. Rebuild it with
python3 experiments/combat_lab_v01/register_quickstep.py (requires Pillow).
The registration script only measures images; it never modifies their pixels.
Head registration measures connected warm fur, excluding the moving scarf.
Front views share the SE reference so a wider south idle or narrower profile
idle cannot resize the dodge. North / rear reference sizes are preserved.
Boot positions register the lower part of the stance. Mipmaps and atlas
clipping keep the illustrations stable at gameplay size.

All four sheets were generated with the built-in image_gen tool using native
renders of the existing characters as references. Exact prompts are recorded
in PROMPTS.json. The native capture_quickstep.gd script records real movement
for both species, side evasion, backsteps and rear views.
