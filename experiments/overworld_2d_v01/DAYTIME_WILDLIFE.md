# Daytime wildlife

Eleven persistent habitats add six cream-and-honey rabbits, nine woodland finches,
four coastal gulls and five shore crabs to the playable overworld.
The mill has two rabbits beside the vegetable garden
and three finches on the clear southern verge of the wheat field. Other small
groups live in the starting meadow, near Briarwood and beside Willowmere.

Palestone's gulls rest on two placed coastal rocks or feed on the beach. They
take flight when approached, land on safe ground, and occasionally return to
their elevated rock perches. Small shore crabs rest and scuttle sideways along
the dry sand, fleeing from nearby players. Their habitat follows the actual
curved coastline, with a margin above the waterline; they avoid village paving,
inland grass, trees and rocks. Both species retire at dusk with the other daytime
animals. They are ambient wildlife with no combat or player-blocking colliders.

Rabbits rest, listen, graze and hop. They flee from the rider along a clear ground
path. Finches stand, peck, step and take flight when approached, then land on safe
ground. They are ambient animals, with no combat targets, loot or player-blocking
colliders. Rabbit movement checks the same water, fences and building footprints
as player movement; bird landing spots must also be clear. Birds may fly across
low fences. Wings and hops use painted animation poses, without resizing each
frame to its visible bounds.

Animals emerge around dawn and return to their local shelter before sunset.
They sleep invisibly at night while the existing fireflies remain active. Clock
changes from the main journey also apply. Pause, map, area transitions and combat
arena entry stop the wildlife simulation. Camera motion only changes projection;
it never changes animal positions, seeds or populations. The animals share the
scenery's curved projection, depth order, atmospheric tint and horizon fade.

## Place another group in Godot

1. Open `greenshire_layout.tscn` in the 2D editor and expand **Wildlife**.
2. Select a habitat marker and move it to an open grassy area. Its circle shows
   the feeding territory; the small offset dot is its shelter / evening destination.
   The map uses east = X and north = negative Y.
3. Set **Species**, **Amount**, **Radius**, **Pattern Seed** and **Shelter Offset**
   in the Inspector. Keep the shelter within the territory and clear of scenery.
   Choose **gull** or **crab** for coastal habitats. A gull's **Perch Height**
   places its feet above a rock at the shelter dot; use zero for a beach group.
   Place the corresponding rock under **Palestone / Scenery** and move both
   markers together. Keep one gull per perch. Crabs need a shelter on unpaved sand,
   between 1.8 and 12 map units inland from the shoreline.
4. Duplicate a marker for another population, giving it a new seed. For a separate
   region, instance `wildlife_habitats.tscn` and keep the same world adapter.
5. Save and run the overworld. A blocked shelter reports a warning instead of
   spawning an animal through an obstacle. These are saved editor placements;
   they do not depend on the camera.

The reusable species scenes are `wildlife_bunny.tscn`, `wildlife_bird.tscn`,
`wildlife_gull.tscn` and `wildlife_crab.tscn`.
`daytime_wildlife.gd` creates their populations from the markers, and the overworld
draws them in its existing scenery pass. To use these scenes in another renderer,
provide the same world adapter or replace `draw_projected()` with that renderer's
sprite placement. No `CharacterBody2D` or combat code is required.

## Artwork and verification

`art/daytime_wildlife_v01/bunny_sheet.png` and `finch_sheet.png` are original RGBA
1536 × 1024 images generated with the built-in image_gen tool. Each has six fixed
512 × 512 cells. The source PNG bytes are preserved; AtlasTexture regions select
the gameplay poses. Mipmaps keep distant animals from shimmering. Exact prompts,
source paths and hashes are beside them in `PROMPTS.txt` and `manifest.json`.
The matching seagull and crab sheets are in `art/coastal_wildlife_v01/`, with their
own prompts and manifest. These also preserve their original 1536 × 1024 RGBA
PNG bytes and use six fixed atlas cells with mipmapped imports.

Run `test_daytime_wildlife.gd` headlessly for habitat placement, a minute of real
ground collision sampling, escape behavior, clock transitions, camera anchoring,
pause behavior and depth sorting. `preview_daytime_wildlife.gd` captures resting,
hopping, feeding, flight, meadow and midnight views using the native renderer.
Its PNGs go to `/tmp/kingdom_wildlife_*.png`.
`preview_coastal_wildlife.gd` captures the beach population, rock perches,
takeoff, scuttling and the north shore, plus their midnight disappearance.
These images go to `/tmp/kingdom_coastal_wildlife_*.png`. To see them in normal
play, press **8** in the overworld, then head east past the lookout to the beach
during daylight. The expanded wildlife test covers all four species, including
the perch landing height and the crabs' shore and surface restrictions.
