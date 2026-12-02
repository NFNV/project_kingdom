# Painted equipment families

Four complete families, each with a matching sword, staff and wearable charm:

| Family | Materials and motif |
| --- | --- |
| Greenwood | Honey oak, brass, moss leather and oak leaves |
| Hearthsteel | Blue-grey steel, copper, oxblood leather and hammered diamonds |
| Moonroot | Ivory roots, pale silver, teal bindings and moonstone crescents |
| Tideglass | Driftwood, bronze, navy leather and turquoise sea glass |

Open `showcase.tscn` and press F6. Click any of the twelve cards or use the
arrow keys to compare the selected painting at inventory size and mounted to
both real party sprites. Selecting a charm compares sword and staff together;
selecting a weapon compares that weapon on both heroes. Space pauses the idle
preview. The preview uses the existing cat/dog animation and measured paw
anchors, with the matching pendant at the chest.

The twelve original transparent PNGs are in `textures/`, ready Resources are
in `resources/`, and drop-in mounted scenes are in `equipped/`. All twelve now
have real item definitions and can be obtained in the journey.

## Where to obtain them

Emberforge in Northgate sells three complete families through separate shop
tabs. The Workshop tab retains Tomas's original stock and stolen-tools quest.

| Shop family | Sword | Staff | Charm |
| --- | ---: | ---: | ---: |
| Greenwood | 18 coins | 20 coins | 14 coins |
| Hearthsteel | 36 coins | 34 coins | 28 coins |
| Tideglass | 42 coins | 38 coins | 30 coins |

The Moonroot family rewards exploration along the dungeon route:

- Lower Passages archive supply chest: **Moonroot Sword**.
- Undercroft cistern supply chest: **Moonroot Staff**.
- Root Chapel Sealed Vault: **Moonroot Charm**.

These equipment grants are independent of the existing coins, provisions and
Mallow quest reward. A returning explorer can reopen an already-claimed cache
to collect its new equipment once, without repeating the original supplies.
The existing quest charm `moonroot_charm` remains a separate item.

Open the satchel with **I**, select the item and use **Equip** (or drag to its
slot). The current lead character uses the weapon and charm in battle; this
works with either species as leader. Equipped slots show the matching item
paintings; equipping gear preserves the existing character illustration.
Drag previews fit an icon-sized box even for tall sword and staff textures.
Backpack page controls keep all owned item types accessible.
Family charms also show on the field character when facing the camera.

Swords favor Attack, staffs keep the starter's basic melee strength and favor
Magic, and charms offer health, defence, movement or magic tradeoffs. Item
comparisons show the actual turn-based stat changes. Staffs are held in idle,
melee and spell poses, using painted impact art for their basic attack.
Equipment does not change body scale or HP/MP action timing.

Saves use version 12. Historical inventories receive zero-count definitions
for the twelve new IDs; exact existing HP, MP, items, currency and quest states
are preserved. Unique dungeon grants have separately validated claim flags.

[Catalogue and equipped swords](preview.png) · [Equipped staves](preview_staff.png)

## One painting in both views

Each Resource's `icon()` returns a cached AtlasTexture of the original image.
The inventory provider `tools/equipment_art.gd` returns that **same object**
for the new `family_...` IDs. The equipped node draws the same texture using
its authored grip/neck transform. It never generates a second simplified
weapon, stretches the blade independently or changes the original PNG.

All new IDs are prefixed `family_`, such as `family_moonroot_charm`. The
existing quest item `moonroot_charm` keeps its original art and identity.
An item definition may also use `"icon": "family_greenwood_sword"` to select
one of these paintings through the existing inventory provider.

- Put an `equipped/*.tscn` origin at the current paw or neck point and parent it
  to the relevant pose rig. The parent owns facing and foreground ordering.
- Weapons point up from their registered grip; charms hang down from the top
  of their cord. **Length Override** scales the whole drawing uniformly while
  keeping that point fixed. It does not alter the actor's body scale.
- `mount_pixel` and `axis_pixel` are authored in original PNG coordinates.
  `source_rect` crops transparent margins, with registration adjusted by the
  Resource automatically. The same crop is used by both views.
- The existing turn-based `painted_sword.gd` accepts all new sword and staff
  IDs, preserving the canonical grip `(0,-2)` and sword tip `(0,-42)`. No current
  sword is replaced. The same adapter now handles equipped staff drawings.

## Sources and verification

Created with built-in `image_gen.imagegen` and genuine transparent output.
`PROMPTS.json` contains all twelve complete prompts; `sources.json` and
`source_records/` record the selected generated originals. `manifest.json`
records source paths, dimensions, alpha ranges, SHA-256 hashes, crops and
attachment pixels. Project PNG copies preserve the originals byte-for-byte.
`build_metadata.py` rebuilds Resources and scenes from the authored grip
coordinates and alpha bounds without resizing or rewriting the paintings.

Validation: **294/294 asset checks passed**, including both real party previews.
**176/176 live integration checks passed**; native shop, paper-doll, battle
and casting previews were inspected.
`tools/test_equipment_families_live.gd` exercises real shop buttons, prices,
one-time cache interactions, older-cache pickups, equipped stats, cat/dog
staff poses, actual pointer drags with bounded previews, stable portrait
presentation, pagination, saving, historical migration and a live world battle.
The full dungeon route and original equipped sword suites are also verified.
All twelve project PNGs match their selected generated originals byte-for-byte.

Run `test_equipment_families.gd` headlessly to check all resources and scenes,
source hashes/transparency, shared texture identity, exact attachment points
at several scales, inventory aliases, compatibility with the existing sword
rig and both real party previews. Run the showcase natively with `-- --capture`
to write family comparison images to `/tmp/kingdom_equipment_*.png`.

[Live shop](live_shop.png) · [Live satchel](live_inventory.png) · [Bounded drag preview](live_drag.png) · [Live battle](live_battle.png) · [Staff casting](live_casting.png)
