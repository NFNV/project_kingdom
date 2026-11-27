# Journey combat

Turn-based combat is the default in the main game. Run **Project / F5**, then
New Journey or Continue. The standalone turn-based arena remains available for
practice; the old action arena remains an isolated experiment.

## Starting and finishing battles

Approach a visible hostile in Briarwood Wilds, Moonlight Forest, Lower Passages,
the Undercroft or Root Chapel. Nearby enemies become a single encounter, up to
three at once. Briarwood uses the actual camp grouping; dungeon encounters use
nearby enemies with a clear path. The Root Chapel includes Blackthorn Captain
and its remaining escorts. Enemies already defeated do not join another fight.
At Ivykeep, accept Stoneback's challenge with F as before.

Each world encounter begins with a 2.45-second animated versus screen: close-ups
of the actual enemies above, the current party below, and a brass-and-parchment
VS emblem between them. The strips slide in, hold with a gentle push-in, then
part to reveal the battlefield. Enter / Cross / left click (or Esc / Circle)
skips after a short input guard. The intro uses existing character drawings,
palette choices, scenery and painted HUD assets. Commands and world input stay
locked until the reveal has finished; skipping never also confirms a command.

The shared battle screen uses the existing paintings and character animations.
Lower Passages, Undercroft, Root Chapel and Ivykeep use their local interiors;
Briarwood reuses the forest composition. The Undercroft is framed around a dry
side aisle so direct melee approaches do not cross the pool. Outdoor scenery,
characters and fireflies inherit the journey's time-of-day lighting.

Choose an action, then its target. It executes immediately, including the spell
or attack animation and impact. The next living ally chooses afterward. Once
all allies have acted, living enemies respond one by one. Defend halves damage
until that member's next action. Revival never grants an extra earlier turn.
Blackthorn and Stoneback announce their party-wide strikes a round in advance.

Select **Continue** after victory or defeat. Production battles have no replay,
encounter switch or scenery switch. The independent lab retains those controls.

| Input | In exploration | In battle |
|---|---|---|
| WASD / arrows, left stick | Walk | Arrows / D-pad navigate commands |
| Shift | Run | — |
| Right click | Navigate on foot | — |
| E / Cross | Interact | Cross confirms selection |
| Mouse | World UI | Click command, target name, character or ally card |
| Enter | — | Confirm |
| Esc / Circle | Close a menu / pause | Cancel an unconfirmed selection |
| I / J / M | Satchel / journal / map | Suspended |
| F5 / F9 | Save / load | Suspended |

The exploration skill dock, stamina and boss banner are hidden. Real-time sword,
spell, guard, parry and dodge inputs are disabled in the main game. Visible
hostiles still patrol and approach; contact starts a battle instead of dealing
field damage. Peaceful residents remain peaceful.

## Battle presentation

Living combatants use phase-offset waiting motions: a small weight shift and
weapon sway, with the soles re-registered to the ground. Their body scale stays
fixed. Defeated figures and hit pauses suspend this motion. The versus portraits
retain their separate close-up presentation.

Heroes carry swords and shields while waiting, approaching and returning. Gear
uses the existing frame-specific paw registration, shield views and sword drawing;
the leader's equipped slots control visibility. Original attack art takes over
at the strike, with the dog's separate blade attached to its registered grip.
Ready equipment stays out of exploration, followers and versus portraits.
Shields use a smaller forearm carry, grip-centered pivots and view-dependent
foreshortening. The dog’s hidden offhand in both rear three-quarter views stays
behind the body, with the shield edge outside the backpack silhouette.

The dog's battle approach uses its stable walking cels. Battle-only head-width
calibration matches every sword / casting cel to that view's idle reference,
preventing the sprint sheet's different proportions from enlarging the dog on an
attack. Root scale, original source images and field movement remain unchanged.

## Party, equipment and provisions


The full current party is visible during exploration. `TurnParty.roster` is the
shared identity / appearance source for encounters and followers. On foot,
companions retrace the leader's ground-space breadcrumbs, keeping a 64-unit
spacing and stopping at corners. They collide with scenery but are non-blocking
for the leader and are excluded from enemy AI and interaction lists. A separated
companion uses the existing navigation grid to rejoin. Travel, loading and waking
at an inn place the party safely around the new arrival. Followers share the
world's depth sorting, light grade and foreground foliage treatment.

On the linked overworld, the same companions travel on their own frog mounts,
4.8 map units apart. Rider positions, bridge elevation, perspective scale and
occlusion come from map coordinates and the normal scenery depth sort. Movement
pauses with menus, map screens, transitions, and battles. This does not add a
second inventory, health pool, save slot or independent encounter trigger.

The selected cat or dog leads the two-member party and retains the player's name
and appearance. Aster or Bramble fills the other slot. Base HP is 48 for the cat
and 58 for the dog, with 18 MP each. Armour and health charms scale the leader's
maximum HP from the existing heart capacity. Increasing capacity does not heal
existing injuries. The field heart display mirrors the leader's exact battle HP;
a fallen leader can still explore while a living companion commands battles.

Existing equipment affects the leader. A travel sword gives 14 cat / 12 dog
attack; the Embersteel upgrade adds 4 attack and 2 spell damage. No sword means
6 unarmed attack. Shields add 2 or 3 defence. Windfeather adds 3 spell damage;
Moonroot adds 1 spell damage and the existing health upgrade. Boots retain their
exploration movement benefit. Satchel comparisons show the actual battle stats.

HP and MP carry between fights and survive save/load. Beds at Windsong Mill and
Moonlight resting points restore both members, including fallen allies. Existing
field food restores a proportion of HP; Meadow tea also restores 8 MP.

The first encounter grants one starter batch: three Rosehip Draughts, two
Windmint Tonics and one Revival Leaf. This grant is saved and cannot be repeated
by leaving, resting or loading. Battle inventory reads the actual journey bag:
Rosehip restores 30 HP, Windmint restores 8 MP, and Revival Leaf revives with
20 HP. Iris sells all three. Items used in a lost battle remain spent. Satchel
provisions go to the first ally who needs them, starting with the protagonist;
battle items use the normal explicit ally targeting menu.

## World results and saves

Victory records only the participating world actors through the existing
`actor_yielded` hooks. Briarwood still drops badge pouches and Rook's tools for
collection; dungeon progress, supply chests and relic hand-in remain in their
existing quest systems. Blackthorn's victory unlocks the chapel chest. Stoneback
awards the Ivykeep Seal once when its quest is accepted, then returns to Rowan.
Repeating a completed challenge cannot duplicate its unique quest reward.

Victories return to the exact local position with a short contact grace period.
Defeats restore the party at the established Moonlight checkpoint, Briarwood
entrance, or outside Ivykeep. Defeats grant no kill credit or rewards. Lower
Passages and Undercroft keep their five-minute repopulation. Leaving Root Chapel
retains the existing boss reset policy; combat does not change the room layout.

Save format **10** adds validated exact party HP / MP and the starter-supply
flag. Versions 1–9 migrate through the existing schema upgrades without changing
quest rewards, equipment or inventory. Migration reads do not rewrite the old
save. Saving and loading are blocked during battle; Continue commits the result
once, restores world processing and schedules the normal safe autosave.

`tools/journey_battles.gd` owns the bridge; `tools/turn_party.gd` owns persistent
resources. `experiments/turn_based_lab_v01/` owns shared rules and presentation,
without importing the live quest or save systems into the pure battle rules.
This version is local single-player, with one player commanding both allies.

## Verification

`tools/test_turn_journey.gd` exercises the actual main scene, contact triggers,
explicit spell targeting and immediate resolution, every regional battlefield,
Continue, frozen world / save controls, exact return positions, inventory spending,
quest rewards, room cooldowns, defeat recovery, both protagonist species,
equipment and save migrations. It uses an isolated `/tmp` slot. Pass
`-- --capture-journey` in a native run for screenshots in `/tmp`.

The standalone rule, painted resource bar, complete Moonlight adventure and
dungeon respawn suites cover the shared rules and existing adventure behaviour.
Older action combat suites describe the retained isolated action experiment.

`experiments/turn_based_lab_v01/test_battle_entry.gd` checks natural playback,
keyboard / mouse / controller skipping, input isolation, custom appearances,
fallen allies, boss and patrol compositions, cancellation and unchanged resources.
Its `-- --capture-entry` native option writes versus screenshots under `/tmp`.

`tools/test_party_followers.gd` checks breadcrumb corners and loops, walking and
running, safe interiors / dungeon arrivals, navigation recovery, pause, save/load,
both protagonist species, roster matching, battle suspension and return, mounted
bridge crossings and projected depth sorting. It uses `/tmp` saves; native
`-- --capture-party` runs write screenshots there as well.

`experiments/turn_based_lab_v01/test_battle_readiness.gd` checks actual rendered
dog head size and silhouette bounds through all sword stages and eight facings,
paw / grip attachment, equipped-slot visibility, grounded waiting motion for
all enemy families, defeated stillness and hit pauses. Native `-- --capture-ready`
runs write formation and attack samples under `/tmp`.

`experiments/turn_based_lab_v01/test_shield_carry.gd` checks carry size, grip
attachment, side / rear projection and hidden-offhand layering in all eight views
of both heroes. Native `-- --capture-shields` writes review sheets to `/tmp`.
