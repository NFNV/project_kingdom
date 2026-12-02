# Exploration reward kit

Twelve transparent paintings and reusable Godot props for optional paths,
quest rooms and small discoveries:

| Category | Paintings |
| --- | --- |
| Herbs | Moonleaf patch, redbloom patch |
| Ore | Iron deposit, moonstone deposit |
| Loot | Leather pouch, canvas supply bundle |
| Relics | Crescent reliquary, rootstone relic |
| Switches | Resting and activated states of one moon lever |
| Locked containers | Locked and opened/empty states of one moon coffer |

Open `showcase.tscn` and press F6. The top cards show all twelve paintings; the
playground has one interactive example from each category. Click a playground
prop, or walk the gold marker with WASD and press E. Use U nearby to unlock
the coffer, then interact to open it. R resets the preview.

The library is now placed in the connected journey. The showcase remains an
isolated interaction preview and does not modify the player's journey.

## Live placements

| Painting | Placement and reward |
| --- | --- |
| Redbloom | Two Mosswood Trail patches and one Riverbend Glade patch; each gives one Rosehip Draught. |
| Moonleaf | Two patches beside Moonlight Forest's creek approach; each gives one Windmint Tonic. |
| Iron | Two deposits on clear, inland ground near Ivykeep; each gives 6 coins. |
| Moonstone | Two optional dry-aisle discoveries in the Undercroft; each gives 12 coins. |
| Rootstone relic | Optional Ivykeep discovery worth 18 coins. |
| Leather pouch | Existing Briarwood bandit badge/tool drops use the painted pouch. |
| Canvas bundle | Lower Passages archive and Undercroft supply caches use the bundle; original coins, provisions and Moonroot gear stay intact. |
| Moon lever | Replaces the Undercroft winch drawing. Activating it permanently opens the chapel route and restores the active painting on reentry. |
| Locked/open coffer | Root Chapel vault. The boss seal blocks its first opening; defeat Blackthorn to unlock the existing treasure. |
| Crescent relic | Appears beside the unlocked coffer and uses the existing vault/relic interaction. |

Live discoveries use compact widths: herbs 44–46 px, ore and supply bundles
54 px, lever 50 px, coffer 76 px, and crescent relic 33 px. Bandit pouches
are 23 px wide with a matching small pickup ring. Collision footprints scale
with the smaller artwork; pickup ranges remain generous.

Use **E** in walking areas and **F** for the projected Ivykeep discoveries.
Collected discoveries disappear, clear their ground collision and remain
collected on reentry and reload. Full supply stacks leave the discovery in
place. The vault also checks room for all three draughts before opening.

These are ten one-time discoveries plus existing quest/cache/loot presentations;
there is no additional crafting loop. Herbs grant existing usable provisions,
and deposits currently grant small coin rewards. The mill garden and town
routes have no new reward clutter.

Save version 12 records only whitelisted discovery IDs. Previous saves gain
an empty claim list while retaining their items, exact party resources, quest
progress and mechanism states. Lever and coffer appearances follow the existing
winch and vault flags; they cannot replay grants through visual callbacks.
Opened coffers retain their open painting on later visits, including rematches.

[Kit and ready props](preview.png) · [Collected, activated and opened states](preview_used.png)

## Reuse

Drag a scene from `props/` into a 2D scene. Its origin is the calibrated ground
contact; **Width Override** adjusts art and its physical base together. Herbs
remain passable. Ore, bags, relics, switches and containers have small ground
footprints. Claimed resources disappear and clear their collision; an opened
container retains its empty painting and physical base.

`reward_asset.gd` stores the original texture, crop, contact, reference width,
category, action label, footprint and optional alternate state. State-pair art
uses a calibrated base span so moving a handle or raising a lid does not resize
the prop's base. The ready-made alternate-state scenes use the same canonical
asset with **Activated** or **Opened** enabled.

`reward_prop.gd` provides these controller hooks:

- `interact()` gathers/takes an ordinary resource once, toggles a lever, or opens
  an unlocked container once. Repeated collection/opening returns `spent`.
- `unlock()` clears a lock once. A locked interaction emits `locked_attempted`
  and cannot produce a collection or opening event.
- `collected(asset_id)`, `activated_changed(is_active)`, `opened_container`,
  `unlocked` and `state_changed` let the owning world/quest controller react.
- `snapshot_state()` returns four boolean state fields; `restore_state()`
  validates them and restores appearance without replaying reward events.

Give each placed instance a unique **Placement Id**. The integrating controller
should save its snapshot under that id and restore it on room entry before
allowing interactions. That controller owns inventory grants, tool/key
requirements, reward amounts, respawn rules and quest changes. The asset id
identifies the painting/type; it is not a unique world-placement save key.
Any click-to-move adapter should register the prop's ground rectangle with the
world's navigation grid and update it when the object is claimed.

## Sources and validation

Artwork uses built-in `image_gen.imagegen` with transparent output. The active
lever and open coffer were edited from their resting/locked originals to keep
their design consistent. `PROMPTS.json` records the complete generation/edit
prompts and edit sources. `manifest.json` records selected image paths, hashes,
source dimensions, crops and base calibration. Project PNG copies are unchanged
from the selected generated originals; crop/scale adjustments are metadata.

Validation: **104/104 reusable kit checks passed**. **88/88 live checks passed** headlessly and natively. The live suite
`tools/test_live_discoveries.gd` covers placement clearance, reachable
interactions, actual rewards, collision removal, stack limits, save migration,
one-time grants, regional projection, lever restoration and both coffer states.
Native walking-area and projected-region previews were inspected. The complete
Moonlight adventure walkthrough (107 checks) and journey suite (109 checks)
also passed.

`test_dungeon_encounters.gd` is an older action-combat suite: its bolt/field-damage
checks do not apply while the main scene uses turn-based encounters. Current
journey and full-route suites cover the production combat flow.

Run `test_rewards.gd` headlessly to check imports, original hashes, all scenes,
one-time collection/opening, locks, lever states, physical collision and silent
state restoration. Run the showcase natively with `-- --capture` to save ready
and used-state screenshots under `/tmp/kingdom_rewards_*.png`.

[Live herbs](live_herbs.png) · [Chapel lever](live_lever.png) · [Vault](live_vault.png) · [Ivykeep discovery](live_ivykeep.png)
