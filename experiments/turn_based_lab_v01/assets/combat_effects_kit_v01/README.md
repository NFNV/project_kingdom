# Painted combat effects kit

Twenty reusable four-cel animations: eight new original sheets, plus twelve
existing paintings referenced from the game's skill/spell libraries.

| Category | Effects |
| --- | --- |
| Slashes | Existing sword sweep |
| Impacts | New gold hit spark; existing stone strike and armour break |
| Elements | New ice, lightning, water and shadow; existing Moonfire, wind, moon dart and quake |
| Healing | Existing Mend and mana restoration |
| Buffs | Existing leaf ward, rally and granite guard |
| Status symbols | New poison droplet, orbiting stun stars and stylized bleed drops |

Open `showcase.tscn` and press F6. All twenty animations loop in the catalogue;
click a card to compare normal and larger target sizes below. Space pauses,
1/2/3 selects 0.5x/1x/2x speed, H adds a short impact hold, and R replays.
The target figures reuse the existing painted Moonlight Guard sprites.

The kit now supplies the shared live combat renderer in `../../effect_art.gd`.
Journey encounters and the arena both use it. Existing action effect names
map to the same catalogue Resources used by the showcase; casting and flying
projectiles now use painted cels, including Moonfire's arcing projectile.
Sword contacts layer the new impact spark with their slash or armour break,
with only one damage number and one rules resolution. Body effects follow the
hit actor and scale for bosses; ground waves stay on the ground plane.

`../../status_visuals.gd` shows state-driven loops for Burn, Rally, Armour
Break, Granite Guard and defending. Symbols follow moving figures, spread
horizontally when several are active, and clear on expiration, death, restart
or battle outcome. Their visual clock follows combat speed. They do not apply
statuses or tick damage themselves.

All twenty IDs can be assigned directly as a skill's `effect`. Ice, lightning,
water and shadow paintings are supported but have no new skill assignments in
this pass. The state adapter also recognizes poison, stun and bleed symbols;
these still require gameplay status definitions and abilities before players
can inflict them. Existing skills, elemental advantages and balance are intact.

[Catalogue and target preview](preview.png) · [Status placement](preview_status.png)

## Reuse

Drag a scene from `effects/` into a scene, or assign a resource from `resources/`
to a node using `effect_player.gd`. The node origin is the target's ground
position. **Anchor Offset** places the image at the body, ground or above the
head; **Follow Target** keeps that origin on a moving actor. **Extent Override**
supports larger boss-sized effects, while **Tint** and node rotation can adapt
the same art. Defaults preserve the original painted colors.

- `play()` restarts from the first cel; `stop()` hides and resets playback.
- **Paused** freezes the clock; **Playback Speed** scales it; `hold(seconds)`
  adds an impact pause. `seek(seconds)` scrubs without emitting contact or
  completion events and can show a static sampled pose.
- **Loop Mode** follows the asset by default. Transients finish once and remove
  themselves when **Auto Free** is enabled. Status symbols loop until their
  owner stops or frees them when the gameplay condition ends.
- `contact` and `finished` are presentation hooks. Damage, healing, resource
  costs and status durations remain on the combat controller's authoritative
  action clock. Do not grant extra damage on a looping visual callback.

`effect_asset.gd` stores atlas dimensions, per-frame durations, extent, pivot,
movement, fades and short crossfades. Its `sample()` and `draw()` methods also
support a caller-owned clock, so adapters can match the existing arena's impact
timing without changing combat resolution. Every cel keeps its full fixed grid
region; individual trimming cannot introduce frame-to-frame position jumps.

## Artwork and provenance

The eight new sheets were made with built-in `image_gen.imagegen` as transparent
2x2 chronological cel grids. The selected PNGs are copied unchanged into
`textures/`. Their full prompts and original generated locations are recorded
in `PROMPTS.json` and `manifest.json`, along with SHA-256 hashes and grid sizes.
The reused sheets are referenced directly; no existing source painting is
overwritten or duplicated. Their original prompt manifests remain in
`../skill_effects_v01/PROMPTS.json` and
`res://experiments/combat_lab_v01/assets/spells/PROMPTS.json`.

Validation: **416/416 catalogue checks passed**, with native catalogue and
status placement previews inspected. Live integration has a separate suite at
`../../test_live_effects.gd` for action coverage, impact timing, single damage
feedback, actor following, status lifecycle, boss sizing and restart cleanup.
Run it natively with `-- --capture` to save real battle previews under
`/tmp/kingdom_live_effects_*.png`.

Run `test_effects.gd` headlessly to check every source hash, frame region,
distinct cel, timeline, reusable scene, pause/speed/hold behavior, target
following, looping and one-shot cleanup. Run the showcase natively with
`-- --capture` to save catalogue and status-target screenshots under
`/tmp/kingdom_combat_*_preview.png`.
