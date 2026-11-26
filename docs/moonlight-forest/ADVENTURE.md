# Beneath the Moonlit Roots

A quest across the existing four maps: Moonlight Forest → Castle Lower Passages
→ Undercroft → Root Chapel, followed by a return to Garden Square.

## Play the adventure

Visit Garden Square's quest board, select **Beneath the Moonlit Roots**, and accept
the notice. The journal scrolls to accommodate all six stories. Only the notice
objective is checked on acceptance. Earlier visits, opened doors and boss kills
do not complete the new quest. Follow the quest pin to Moonlight Forest, or use
the region's **9** destination shortcut while testing.

Read the moonlit waystone beside the castle approach. Cross the forest by its
bridge or stepping stones, descend the castle stairs and explore the Lower
Passages. A small archive alcove offers the keeper's ledger and a supply chest,
guarded by the crossbowman. The corridor retains its swordsman and spear guard.

Climb the eastern staircase into the Undercroft. Rest at the existing Entry Hall
checkpoint. Follow the dry aisles to the eastern winch to open Root Chapel.
An optional supply chest waits on the southeastern aisle. If the chapel doors
were already opened on an earlier journey, using the winch or passing through
them now records that objective for the accepted quest.

Clear the chapel sentries, defeat Blackthorn Captain, and search the vault chest
for the relic. Return by the original Undercroft and Lower Passage stairs,
cross the forest, leave for the Greenshire, and speak to **Elder Mallow** in Garden
Square. The service stairs and both castle wicket endpoints have been removed,
including their art, markers, collisions, exit triggers and interactions.

The quest reward is **30 coins and the Moonroot charm**: one maximum heart and
half a second less Wind recharge while equipped. Existing vault loot remains
100 coins and three draughts, awarded once. Each optional supply chest awards
eight coins and two draughts once. After an earlier vault clear, a new boss fight
and chest interaction can recover the quest relic without paying the old loot
again.

## Progress and saved journeys

The quest records its own objectives after acceptance: castle discovery, passage
exploration, chapel access, captain defeat and relic recovery. These facts are
separate from persistent dungeon doors, loot and enemy history. Blackthorn still
resets on leaving Root Chapel. Lower Passage and Undercroft soldiers retain their
five-minute re-entry respawns. Earned quest objectives and collected supplies
survive these resets, death and save/load.

Version nine saves introduce explicit quest objectives. Earlier version-eight
records inferred checkmarks from historical exploration; those uncompleted
checklists reset once on migration, retaining acceptance, supplies, world state
and loot claims. Already rewarded quests remain complete and retain their unique
charm. Earlier versions start with an unchecked quest. Retired shortcut flags
remain readable but have no gameplay effect.

## Edit placements and artwork

Open `experiments/anime_hub_demo_v07/assets/moonlight/layout.tscn` and choose the
root's **Preview Zone**. **Inscription** controls the waystone. **ArchiveBook**,
**ArchiveCache** and **passage_3** place the optional archive interactions and
crossbow encounter. **SupplyCache** places the Undercroft chest. The archive
remains within the original 3072 × 1728 footprint; its walking recess and solid
bookcase, lectern and pillar faces are defined in `moonlight_forest.gd`.

The built-in image_gen tool created the archive insert and charm/gate atlas.
Original PNGs, exact prompts and hashes remain under
`experiments/anime_hub_demo_v07/assets/moonlight/adventure_v01/` for reuse. The
removed gate/stair artwork is kept in that asset pack but is not placed in any
room. Both images have mipmapped imports.

## Verification

`test_moonlight_adventure.gd` covers acceptance after an earlier dungeon clear,
initial unchecked objectives, physical travel through all four maps and back
without the removed shortcuts, absence of retired interactions/markers/exits,
optional rewards, relic recovery without duplicate old loot, boss rematches,
save/load, death recovery, version-seven and version-eight migration, and final
reward deduplication. It uses an isolated temporary save, never the player's
journey. Pass `-- --capture-adventure` to native Godot for QHD previews under
`/tmp/kingdom_adventure_*.png`.

The correction passes 107 adventure checks, 138 dungeon journey checks, 67
encounter checks, 44 respawn checks and 284 hub checks. Native QHD previews
confirm empty objectives before acceptance, only the notice checked afterward,
and no shortcut artwork in the forest, passages or Undercroft. Godot retains its
existing headless certificate and exit cleanup warnings.
