# Journey combat

The testing arena's tuned combat now runs in the regular game: Briarwood,
Moonlight Forest, Lower Passages, the Undercroft, Root Chapel, and Stoneback's
Ivykeep duel. Start normally with **F5 / Run Project**, then Continue or New
Journey. The arena remains available separately for isolated practice.

## Controls

| Input | Action |
|---|---|
| WASD / arrows; Shift | Move; run |
| Space / left click | Three-hit sword combo; queue one follow-up during contact |
| Hold right click, release | Charged heavy in combat areas; early release gives a light cut |
| F | Hold frontal shield guard; holding guard does not parry |
| G | Deliberate parry swipe; attack after success for a counter |
| V / Ctrl | Whole-body quickstep; no movement input means a backward evade |
| Tab / middle mouse | Toggle target lock and strafe |
| Mouse wheel / Shift+Tab | Cycle targets |
| Q / X | Frontal Wind burst |
| Z | Moon dart projectile |
| C | Delayed Moonfire flask |
| E | Interact, collect loot, open doors, use exits |

Right click still follows a navigation route in peaceful areas. The skill
paintings at bottom left are clickable. Wind retains equipment-dependent
damage and recharge; Dart has a 2.5-second recharge. Moonfire has three throws
per expedition, resupplied on entering a peaceful area. Dungeon-to-dungeon
travel does not refill it. The independent Stoneback rematch resupplies its duel.

Combat controller bindings use the standard DualSense layout: left stick move,
R1 sword, R2 hold/release heavy, L2 guard, L1 parry, Circle quickstep, R3 lock,
right-stick flick switch target, Square Wind, Triangle Moonfire. Cross interacts
when an interaction is available and otherwise casts Dart. D-pad up/right/down
also cast Dart/Wind/Moonfire; left uses bread. Options pauses/closes an open
modal; touchpad toggles the map and Create toggles the journal in journey rooms.
Arena encounter-reset/debug bindings are not exposed in the journey.
In Stoneback's defeat screen, Cross retries; Circle leaves after defeat or victory.

## Combat rules

Normal sword cuts cost no stamina, but delay recovery. Heavy attacks cost 27;
quicksteps cost 28. Blocking costs 24 stamina per damage divided by the equipped
shield's guard multiplier. Holding guard prevents recovery. Empty stamina
shortens dodge protection and makes incoming hits cost one extra half-heart;
recovering to 25 stamina clears exhaustion. The original three-heart system
and equipment health upgrades remain.

The original journey weapon stat is the opening/return cut damage. The finisher
adds 1, charged heavy adds 3, and parry counter adds 4. Sword upgrades therefore
continue to matter. Both cat and dog keep the original idle/walk/run resources
and journey size. Arena attack, spell, quickstep and separate equipment drawings
are reused; this does not introduce a replacement full-character animation rig.

Ivory tracks below enemy health show stagger pressure. Light combo pressure is
14 / 20 / 38; heavy is 80, counter 90, Dart 12, Wind 80 and Moonfire 90. Normal
enemies stagger at 70 for 1.15 seconds. Captains/bosses use 140 and a shorter
0.9-second pressure opening. Pressure drains at 30/second after a 1.4-second
pause in accepted hits. Full openings turn gold; follow-up hits do not renew
the opening. A successful parry keeps its 1.25-second opening.

Ashen Vanguard soldiers have an independent gold shield guard track. Frontal
hits drain guard while flanking builds stagger. A charged heavy breaks the
shield, deals one damage and exposes a two-second opening. Stoneback retains
its existing guarded/vulnerable phases and chest reward. Its stagger track and
parry use the duel's existing recovery phase.

Existing patrols, line-of-sight checks, navigation, boss patterns, defeat IDs,
quests, loot and five-minute room respawns remain in their area systems. Group
attack starts permit at most one melee commitment and two total commitments.

## Saves and travel

Save format 7 accepts optional validated `player.combat` data for Dart recharge,
Moonfire recharge and remaining throws. Old saves remain readable. Loading
restores Wind recharge through the existing field. Saving is refused during
active combat actions. Travel, menus and controller disconnect clear held
inputs safely; room changes discard effects, charging, buffered attacks and
target locks. Boss re-entry resets its stagger along with the existing encounter.

## Verification

`tools/test_journey_combat.gd` exercises the shipped hub and Stoneback duel,
real combo contacts, equipment damage/guard, enemy shield breaks, stagger,
parry, quickstep, skills, clickable HUD, controller input, saves and room resets.
It uses an isolated `/tmp` save. `tools/capture_journey_combat.gd` produces
native 2560×1440 captures for both characters and the chapel encounter.

The existing arena, complete journey, dungeon encounter and dungeon respawn
suites also cover the integration. The older `test_defence.gd` describes the
retired instant shield-raise parry and rolling controller; use the current
journey combat suite for the new rules.

Validated on 2026-11-24 with Godot 4.7.2:

- Main-game integration: **58 checks passed**.
- Arena regression: **685 checks passed**.
- Complete journey, quest hand-in, equipment and saving: **99 checks passed**.
- Dungeon encounters, boss rewards and return travel: **67 checks passed**.
- Dungeon respawn and save compatibility: **44 checks passed**.
- Native Metal captures inspected at **2560×1440**: chapel contact, skill
  casting, cat quickstep, dog idle/quickstep, and Stoneback with its skill HUD.
- Standard controller events were simulated; no physical controller was connected.

All checks use temporary save slots. The final runs contain no script errors.
The engine's existing shutdown resource warnings and headless macOS certificate
warning remain. `git diff --check` passes.
