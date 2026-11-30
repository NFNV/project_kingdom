# Painted skill animations

Nine original RGBA sheets generated with the built-in image_gen tool. Each PNG
contains four chronological cels in an exact 2 × 2 grid, read left to right then
top to bottom. The project copies the selected generated PNGs without editing
their pixels or alpha. `PROMPTS.json` contains the generation and correction
prompts; `manifest.json` records dimensions, frame layout and SHA-256 hashes.

| Sheet | Reused for |
| --- | --- |
| `mend_sheet.png` | Mend, recovery draughts, larger golden-tinted Revival Leaf |
| `rally_sheet.png` | Rally and gathering strength |
| `armour_break_sheet.png` | Armour Break's cracked-metal impact |
| `ward_sheet.png` | Defend's temporary magical leaf ward |
| `mana_sheet.png` | Windmint tonic / MP recovery |
| `slash_sheet.png` | Sword contact, Blackthorn cleave, Ruin Sweep, cool-tinted dart contact |
| `stone_quake_sheet.png` | Ivykeep Quake and its ground anticipation |
| `granite_guard_sheet.png` | Granite Guard and Stoneback's charge |
| `stone_hit_sheet.png` | Shield Bash, rock impact, lighter recovery/stagger dust |

`painted_skill_effects.gd` supplies the atlas drawing, cels, short transitions,
sizes and gather/impact presentation. `effect.gd` supplies the shared clock,
pause, speed, cleanup and independent painted damage/healing numbers. The
arena warms the textures before the first command. Damage, MP, status and item
updates remain on the original impact clock. Original Wind Arc, Moon Dart and
Moonfire sheets continue to come from `combat_lab_v01/assets/spells`.

`test_painted_skills.gd` checks every action's art coverage, source transparency,
distinct cels, clock controls and actual casts/items. Under native Godot,
`-- --capture-painted-skills` saves live skill previews in `/tmp`.
