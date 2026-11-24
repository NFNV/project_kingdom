PAINTED SPELL EFFECTS

moon_dart_sheet.png — four-frame flying crescent and fluttering blue tail.
wind_burst_sheet.png — emerging gust, open wave, splitting ribbons, dispersal.
moonfire_sheet.png — ignition, fire bloom, widening flame whorl, dying embers.

Each RGBA PNG is an unmodified image_gen result. Each has four cells in a
2 x 2 grid, read left to right and top to bottom. Cell dimensions are half the
sheet dimensions; Moon Dart's cells are rectangular. Do not assume square
cells or round a half-pixel division. AtlasTexture.filter_clip and transparent
gutters prevent neighboring frames from leaking into the animation.

spell_vfx.gd is a presentation-only Node2D reusable in other scenes. Set kind
to dart, wind or blast before adding it to the tree, then call present(time,
heading) with elapsed seconds and a normalized ground-plane direction.
The caller owns pause, lifetime, collision, damage and deletion. The dart
loops at 14 frames per second; wind and fire play four frames across .5s.

In the arena, projectile.gd drives the dart clock and direction. field_effect.gd
drives the wind and bomb clock. Moonfire reuses the skill's painted flask for
the throw, retains its fuse / ground warning, then reveals the blast exactly
on detonation. Damage rules, ranges, collision and reflection are unchanged.

The native capture_spells.gd script records actual casts for visual review.
Source prompts and revisions are in PROMPTS.json; dimensions and hashes are
in manifest.json. The final wind and fire sheets use a second image_gen pass
to tighten glow and separate frames. The original HUD illustrations remain
available under ../skills.
