# Turn-based arena

The shared Dragon Quest inspired battle scene using Project Kingdom's existing
painted heroes, enemies, region-specific scenery, spell sheets and sound effects.
Running this scene directly remains an isolated practice arena: it does not read
or write journey saves. The main game now instantiates it with a `journey_request`;
`tools/journey_battles.gd` owns encounters, persistent party resources, rewards and
returning to the world. This is local single-player; one person commands both
heroes. Network co-op is not implemented.

## Launch

Double-click **Play Turn-based Arena.command** in Finder. Alternatively, open
`arena.tscn` in Godot and choose **Run Current Scene** (the clapperboard button,
or Fn-F6 on a Mac whose function keys control system features). F5 still starts
the normal game.

Mouse controls work throughout. Arrow keys or D-pad navigate commands; Enter or
the mapped controller confirm button (DualSense Cross) selects; Esc/Circle goes
back before confirmation. A performed action cannot be revised from the next
hero's menu.
**R** or **New battle** restarts. The encounter selector offers **Castle patrol**
and **Blackthorn Captain**. **Speed ×1/×2** adjusts presentation speed. Sound can
be toggled without changing the game's saved audio settings.

The upper-right **≡** button opens **Arena options** for scenery, encounter,
speed, restart and sound. Esc/Circle closes options before changing a battle
menu. Opening options preserves the current unconfirmed target selection.

## Battle environments

Use the first dropdown in the arena header to select **Moonlight Forest**,
**Castle Corridor** or **Root Chapel**. The second dropdown independently selects
the patrol or Blackthorn encounter. Switching scenery preserves HP, MP, supplies,
completed actions and pending target selection, including during an animated
round.
Restart and Next encounter keep the chosen environment. The arena opens in the
forest by default. In the main journey, scenery is selected by the encounter and
replay / encounter selectors are hidden; Continue returns to the world.

Each composition has a reusable scene in `environments/`:

| Scene | Existing source | Composition |
| --- | --- | --- |
| `forest.tscn` | `forest_crossing.png` + nine `panels/` drawings | Upper clearing, above the creek, with existing painted fireflies and a cool actor grade. |
| `corridor.tscn` | `castle_passage_v02.png` + nine `passage_panels_v02/` drawings | Lower floor between the two stair flights, with warm lantern light. |
| `chapel.tscn` | `chapel.png` + nine `chapel_panels/` drawings | Root-framed chapel floor, retaining the original arena's composition. |

All environment originals remain untouched; the scenery uses existing paintings.
`environment.gd` clips the painted panels to the full 1920 × 1080 battlefield,
continuing the scenery behind the floating HUD. At native QHD, the greatest texture
magnification is approximately **1.063× forest, 0.991× corridor, 0.574× chapel**.
The background crops use the detailed panels rather than enlarged screenshots.

Open an environment scene in Godot to preview it. **Crop Override** adjusts its
source rectangle in the original 3072 × 1728 map coordinates. The shared
**Formation** markers remain in `arena.tscn`; every party/enemy foot position is
checked against the source map's floor. The reusable environment does not own
battle rules, encounter rewards or journey state. The world bridge
chooses a scene with `arena.set_environment("forest")`, `"corridor"` or
`"chapel"`.

## Battle flow

Choose a command and target for Aster. The attack, spell, item or guard action
plays immediately, then Bramble gets a command menu using the updated battle
state. After the last available ally acts, surviving enemies take their turns
one by one in formation order. The next round then returns to Aster (or the
first standing ally). Agility does not reorder this sequence.

Input stays locked during each action's animation and throughout the enemy
sequence. Back cancels an unconfirmed command or target; completed actions
cannot be undone. Fallen members are skipped. A revived ally can act if their
slot has not passed; otherwise they return next round. Victory or defeat ends
the sequence immediately. Defend halves incoming damage until the defender's
next action, so an enemy guard remains effective during the following party
turn. There is no positioning damage, movement input or attack timing.

The enemy formation faces the camera and the allies stand nearer it, facing
into the encounter. Portrait cards stack along the right side, displaying live
HP, MP, level and action status. The parchment HUD uses warm paper, walnut ink,
brass clasps, botanical pen details and circular portraits. The lower-left command
panel resembles a bound journal page, with drawn command icons, dark green
selection and a gold pointer. Mouse hover and keyboard/
controller focus share the same arrow and help text. Active heroes and selected
allies have distinct card highlights.

HP, MP and enemy HP now use painted brass/leather tracks and textured colored
fills through `resource_bar.gd`, which extends Godot's ProgressBar. Actual Range
values and numbers update at impact; the visible fill eases to them over 0.22
seconds, respecting arena playback speed. New battles reset the fill immediately.
The frame stays fixed at partial and empty values. Painted cap pieces preserve
the rounded tips without squeezing the whole texture as the amount falls.

`hud_theme.gd` owns this arena-local treatment. The illustrated skin is in
`assets/hud/parchment_painted_v01/`: actual painted paper, leather bindings,
brass frames, medallions and command icons. The original character portraits
remain in use. Labels, bars, target buttons and state transitions are native
controls; the concept screenshot is not used as a flat interface texture.
Painted textures retain native detail, with independent source/destination
patch margins on banners and buttons. The kit README records the generation
prompts, and `regions.json` records lossless atlas packaging. The wide testing toolbar is replaced by compact
location and turn panels plus the options menu. Enemy plates retain their
combat intent text.

- **Aster:** Attack, Wind arc (4 MP, all enemies), Moon dart (3 MP, one enemy).
- **Bramble:** Attack, Moonfire (5 MP, one enemy), Mend (4 MP, restore 28 HP).
- **Both:** Defend, and shared supplies: three Rosehip draughts (30 HP), two
  Windmint tonics (8 MP), and one Revival leaf (20 HP to a fallen ally).

Select a target from the menu or click its figure or enemy nameplate. Healing
spells and items offer allies; their portrait cards are also clickable targets.
Wind arc opens an explicit **All enemies** confirmation before casting.
Battlefield hover and menu focus share one target cursor, so keyboard/controller
confirmation follows the highlighted target. Cards show the action currently
being performed or already completed. Defend targets its user directly.
Attacks cost no MP; spells and items spend resources at impact, before the next
hero chooses. The next hero sees the remaining supplies and surviving targets.
If a target becomes invalid before impact, the action retargets a legal target.
A defeated actor is skipped without spending resources. Healing and MP
restoration respect their maximums.

The Ashen guard raises its shield on odd rounds. Blackthorn's three-round cycle
is gathering strength, a party-wide sweep, then a normal attack. His intent is
shown under his health bar. Defend together against the sweep, manage supplies,
and clear his sentries. Victory/defeat screens permit another encounter or a
fresh attempt. Arena HP, MP and supplies reset together on every new battle.

## Iterate the battlefield

Open `arena.tscn` and move the markers beneath **Formation**: **EnemyLeft**,
**EnemyCenter**, **EnemyRight**, **BossCenter**, **PartyLeft** and **PartyRight**.
Positions use the existing 1920 × 1080 UI coordinate system. The native renderer
is 2560 × 1440 with viewport scaling. Normal enemies, the boss and allies have
separate presentation heights in `arena.gd`. The painted detail panels render
at less than their source pixel density; no new bitmap assets were needed.

`battle.gd` owns the sequential turn rules and action history without scene
dependencies.
`arena.gd` connects that model to animation and menu input. `figure.gd` adapts
existing sprite/attack art; `effect.gd` draws the existing spell sheets and hit
feedback; `hud.gd` owns portraits, commands, target buttons and HP/MP bars.
Keeping commands explicit leaves a useful foundation for a later co-op trial,
but networking, world encounters, progression and journey saves remain future
integration work.

## Action presentation

`presentation.gd` supplies a shared clock for approach, anticipation, release,
projectile travel, impact, recovery and return. The controller resolves damage
and resource costs at visual contact. The turn remains locked through recovery.

Both heroes' sword attacks approach the selected enemy using the existing run
cycle, play the painted sword poses, then return to their original formation
slot. Enemy nameplates briefly clear the close attack. Casting adapts the
existing charged poses, with skill paintings gathering near the hand. Aster's
Moon Dart travels along its committed target direction using the original dart
sheet. Bramble throws the painted Moonfire bottle along an arc before the
original explosion sheet plays. Wind and healing share the casting timing.

Small contact sparks, grounded recoil, a brief local impact pause, matching
sound cues and live HP/MP updates reinforce the hit. Body scale stays fixed;
foot registration also applies during movement and casting. Enemy attacks use
their existing walk, anticipation, strike and recovery drawings. This pass
reuses existing art; it does not introduce a new character rig or sprite sheet.

## Verify

Run the scripts with Godot's `--headless --fixed-fps 60 --script` options:

- `test_arena.gd`: immediate first-hero damage and MP costs; second-hero handoff;
  enemy order; no duplicate turns; skipped casualties; revival timing; guard
  lifetime on both sides; area magic; shared supplies and resource caps;
  victory/defeat; twelve complete seeded encounters; real menu, keyboard/pad
  navigation; HUD state; restart during hero and enemy animations.
- `test_targeting.gd`: real viewport mouse hit-testing, all enemy choices,
  figure/nameplate clicks, portrait-based healing and revival, keyboard focus,
  area confirmation/cancellation, stale targets and immediate damage.
- `test_environments.gd`: all three scenes, formations on solid floor, native
  texture density, atmosphere, independent selectors and battle-state
  preservation during scenery changes.
- `test_grounding.gd`: foot registration through idle, attacks, guard, casting
  and hit reactions across all backgrounds.
- `test_resource_bars.gd`: actual numeric values versus animated fill; full,
  partial, low and empty states; healing, rapid changes, maximum changes,
  clamping, zero ranges, restart, playback speed and real spell/item actions.
- `test_presentation.gd`: real attacks and spells by both heroes, ground contact,
  approach distance, projectile aim, no damage before impact, synchronized MP,
  recoil and resource bars, clean return and restart during projectile flight.
  A native run also captures the poses under `/tmp/kingdom_turn_polish_*.png`.

Run `capture.gd` in native Godot for QHD previews under
`/tmp/kingdom_turn_arena_*.png`, including the immediate spell, next ally's menu
and enemy sequence. `capture_environments.gd` creates patrol and captain previews
for every environment. None of these tools touches journey saves.

## Planted feet and shadows

`grounding.gd` registers the arena's current boots from the original opaque
sprite pixels and caches each pose. Hero leather pixels distinguish the boots
from opaque grey cast shadows baked into their sheets. This correction is a
translation only: shared frames, textures, sprite sizes and attack animations
stay intact. The arena no longer applies its whole-body vertical idle bob.
A soft ground shadow and smaller contact shadows sit beneath the visible soles;
the target ring shares the resulting foot center. These rules also apply during
attacks, guarding and hit reactions, including Blackthorn's larger sprites.
The same figures work on the forest, corridor and chapel floors.

`test_grounding.gd` exercises both encounters through idle/blink phases, attack,
guard, casting and hurt poses, plus all three backgrounds. It checks sole contact,
valid shadow footprints, unchanged scale and small registration corrections.
Native foot close-ups and attack previews are used for visual verification.

Validation of sequential combat on 2026-11-26: **287 combat-flow checks** pass
headlessly and in native Metal. **55 targeting checks** also pass both ways;
**118 environment checks** pass headlessly. These cover actual menu input and animated turn handoffs,
not just rule-model calls. Physical DualSense hardware was not available.

The action-presentation pass adds **65 checks**, passing headlessly and natively
with QHD screenshots of both heroes' anticipation, projectile travel and impact.
The updated grounding suite passes **820 pose checks**, with no body scaling
and a largest measured sole correction of about 2.2% of character height.
The **287 combat**, **55 targeting** and **118 environment** regressions also
pass with the longer animation sequences.

Parchment HUD validation: **287 combat checks** and **63 targeting/options checks**
pass headlessly. The 63 checks also run in native Metal and cover actual portrait
clicks, command navigation, opening options, speed/sound controls, Escape, focus
restoration and preserving a target choice. Native QHD previews cover all three
backgrounds, attack/magic menus, ally and enemy targeting, and animated actions.

Painted HUD correction: the flat colour fills and procedural ornaments have
been replaced by eleven reusable painted PNG components. **287 combat checks**
and **63 targeting/options checks** pass headlessly. Native previews verify
paper texture, leather and brass depth, command icons, portrait frames, target
highlights and unblocked text; the 63 interaction checks also run natively.

The painted resource-bar pass adds **27 checks**, passing headlessly and in
native Metal with screenshots of full, partial, critical, empty and healed
states. The **287 combat** and **63 targeting/options** regressions also pass.

## Journey integration

The main game additionally selects dry Undercroft aisles, Briarwood woodland,
and the existing Ivykeep courtyard. Outdoor encounters inherit the current
world lighting and night firefly strength. Briarwood reuses the forest scenery;
it does not introduce new concept artwork. `journey_enemy_art.gd` adapts existing
bandit meshes and the Stoneback atlas to the shared choreography and grounding.

Production mode hides encounter switching and replay. The actual journey bag
provides supplies, and only a terminal Continue commits the result once. Main
world processing, movement input and saves remain suspended during combat.
The journey calls `arena.play_entry()` before commands become available. The
reusable `battle_entry.gd` animates the actual enemies and allies in upper / lower
close-up strips around a VS emblem, using existing character and HUD art. It
finishes automatically or accepts Enter / Cross / left click to skip. The practice
arena opens directly at commands; its rules and reset loop remain independent.
See the main game's `COMBAT.md` for persistence, rest, rewards and migration.
