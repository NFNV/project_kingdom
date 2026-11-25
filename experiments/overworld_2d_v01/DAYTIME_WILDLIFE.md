# Daytime wildlife

Six persistent habitats add six cream-and-honey rabbits and nine woodland finches
to the playable overworld. The mill has two rabbits beside the vegetable garden
and three finches on the clear southern verge of the wheat field. Other small
groups live in the starting meadow, near Briarwood and beside Willowmere.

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
4. Duplicate a marker for another population, giving it a new seed. For a separate
   region, instance `wildlife_habitats.tscn` and keep the same world adapter.
5. Save and run the overworld. A blocked shelter reports a warning instead of
   spawning an animal through an obstacle. These are saved editor placements;
   they do not depend on the camera.

The reusable species scenes are `wildlife_bunny.tscn` and `wildlife_bird.tscn`.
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

Run `test_daytime_wildlife.gd` headlessly for habitat placement, a minute of real
ground collision sampling, escape behavior, clock transitions, camera anchoring,
pause behavior and depth sorting. `preview_daytime_wildlife.gd` captures resting,
hopping, feeding, flight, meadow and midnight views using the native renderer.
Its PNGs go to `/tmp/kingdom_wildlife_*.png`.
