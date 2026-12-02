# Painted atlas interiors

The minimaps and full atlases now use watercolor-style illustrations for the
geography itself. Five original painted sheets cover the Greenshire and all
17 walking areas: towns, gardens, coast, forests, the dungeon route and rooms.
The previous flat floor polygons and repeating tree glyphs are not drawn over
these paintings.

`region.png` is the continuous regional painting. `areas_1.png` through
`areas_4.png` contain the local pages; `pages.json` defines each crop and its
world-coordinate bounds. `painted_cartography.gd` caches the textures and
projects the live party, quest and passage markers over the same page in both
the minimap and the full atlas. AtlasTexture crop clipping prevents neighbouring
pages from bleeding into the small view. The overworld retains its local
scrolling view and objective edge pointers.

The live party marker is now `player_arrow_round.png`: a broad red painted
arrowhead with curved shoulders, a shallow base notch and an ivory inked edge.
`player_arrow_round.tres` crops the untouched source. It rotates with travel
direction in both map sizes and their legends. The earlier narrow painting is
retained as an unused source version.

`minimap_round_frame.png` supplies the rounded painted parchment card and its
inner border. The live map renders through `rounded_window.gdshader`, so terrain
and every moving marker follow the window's curved corners. Transparent outer
corners do not intercept clicks; objective pins are constrained to the rounded
window and the enlarged player marker stays inset from its edges. Rounded UI
source prompts are recorded in [ROUNDED_UI_PROMPTS.json](ROUNDED_UI_PROMPTS.json).

Artwork was generated using the built-in `image_gen.imagegen` tool, with
actual game-layout drawings as the geographic guides. Full generation prompts,
the woodland correction prompt and source output paths are in
[PROMPTS.json](PROMPTS.json). Original image dimensions and hashes are in
[manifest.json](manifest.json). Paintings were copied unchanged into the project;
cropping and placement are runtime metadata. These are illustrated navigation
maps; collision and world layout remain owned by the gameplay scenes.

To update a layout, run `tools/export_map_guides.gd` headlessly, copy its
`/tmp/kingdom_map_geometry.json` output to `geometry.json`, then run
`build_guides.py` to create fresh source-layout drawings. Repaint the affected
page with its guide and update its bounds/crop metadata together. Guide labels
and NPC dots are reference annotations only and must not appear in final art.

`tools/test_minimap.gd` checks every painted page and live entrance, local
tracking at region edges, map orientation, scrolling, titles, clipping and
actual mouse/keyboard controls: **66/66 passed in the native renderer**.
[Live minimaps](live_preview.png) · [Town atlas](town_atlas.png) ·
[Regional atlas](regional_atlas.png). Add `-- --capture-minimap` in a graphical run
to capture area, dungeon, coast and full-atlas views under `/tmp`.
