# Painted parchment HUD kit

Generated with the built-in **imagegen** tool on 2026-11-26, using the approved
parchment HUD sketch as a style reference. These are the actual interface
paintings used by `hud_theme.gd`, rather than a screenshot over the battlefield.
All labels, statistics, resource bars, input and selection states remain live.

The eleven PNGs retain their generated detail and alpha. Packaging only crops
the generated pieces into separate files; no creative repainting, background
replacement, resampling or text baking was done during packaging. `regions.json`
records each crop and its generated source filename. There is no runtime dependency
on the original generation directory or the concept screenshot.

| Files | Use |
| --- | --- |
| `book.png` | Command journal, painted paper, leather spine and brass clasps. |
| `card.png` | Party and general panels with illustrated rims and leaf drawings. |
| `button.png`, `button_selected.png` | Paper and forest-green leather controls. |
| `banner.png` | Location, turn and battle-announcement banners. |
| `attack.png`, `magic.png`, `items.png`, `defend.png` | Painted command icons. |
| `medallion.png` | Brass and green portrait ring with a transparent centre. |
| `pointer.png` | Raised brass selection arrow. |

The book and party cards preserve their compositions at their intended aspect
ratios. Other controls use separate source and destination patch margins, so
painted corner detail stays crisp without inflating the corners to source size.
The runtime uses the original high-resolution images, not resized preview files.

## Generation prompt set

The later resource-bar additions are `resource_track.png`, `resource_frame.png`,
`resource_hp.png`, `resource_mp.png` and `resource_enemy.png`. They provide the
empty leather trough, transparent brass overlay and green/blue/red fill strips.
These were generated with built-in imagegen using `book.png` as the style
reference. The exact prompt is in `RESOURCE_BARS_PROMPT.txt`, and lossless crop
coordinates are in `resource_regions.json`. All alpha channels remain intact.
The live `resource_bar.gd` reveals the painted fill within a fixed frame and
keeps rounded caps without squeezing the entire texture. Empty tracks remain
visible at zero; numeric resource values update immediately while the artwork
eases over 0.22 seconds at normal arena speed.

All four requests used the same style-reference image (the approved parchment
concept) and `transparent_background: true`.

Shared prefix, verbatim:

> Use case: UI asset production. The reference is a STYLE REFERENCE ONLY, specifically its parchment HUD, NOT an edit of the full screenshot. Create reusable high-fidelity HAND-PAINTED game UI sprites in exactly that illustrated storybook style: warm honey-ivory parchment with clearly visible fibres and softly mottled watercolour shading, darker ochre edges, uneven fine ink contours, dimensional brushed brass, walnut leather, botanical ink flourishes. The previous implementation looked like flat white web widgets: avoid that completely. Gentle illustrated bevels and material depth, crisp detail, readable quiet text-safe interiors. Orthographic straight-on sprites, no perspective, no scene, no characters, no words, no letters, no numerals, no labels, no watermark. Truly transparent background outside the assets. Do not paint a checkerboard.

Each request appended its corresponding prompt below.

### Command journal

> ONE isolated large blank command-menu BOOK PAGE FRAME, approximately 2:1 width-to-height ratio, using most of a wide high-resolution canvas. Rounded portrait-journal paper corners; a narrow dark brown leather binding down the LEFT with visible stitching and TWO convincingly painted brass hinges/clasps at 26% and 82% of its height. Layered paper edges and softly worn gold-brown border, delicate small green botanical ink flourishes in upper corners and lower corners, natural thickness and light catching the brass. Wide central area blank for live game text and four buttons that will be overlaid separately. A very fine ink divider at 22% height and another at 86% height. Centre stays warm creamy parchment, not white and not dirty or busy. Leave at least 4% clear transparent margin around the complete frame and its small shadow. No buttons, no symbols in the centre, no text. This is the actual illustrated frame asset, not a mockup.

### Party card

> ONE isolated blank PARTY STATUS CARD / general panel frame, about 2.55:1 width-to-height ratio, filling a wide high-resolution canvas with 4% transparent margins. Match the parchment party cards at the right of the reference: softly irregular rounded corners, thin layered walnut and antique-brass rim, painted shadow on bottom and right, rich visibly textured warm parchment, tiny fine green botanical ink drawings only in upper-left and lower-right corners. No portrait, no portrait hole, no circular frame, no bars, no lettering; all content will be live game elements. The interior must be a broad quiet blank paper field. Strong enough illustrated material depth to look drawn at actual game scale. No green outer active-state frame: this asset is the neutral card.

### Button and banner atlas

> A neatly aligned SPRITE ATLAS of EXACTLY THREE long horizontal rectangular blank UI components, one per row, same width and centred. Three equal-height rows in a wide 3:2 canvas, with generous transparent gaps. TOP ROW: warm parchment command button with curved corners, ink outline, softly shaded bevel, visible paper grain and a fine brass rim. MIDDLE ROW: matching SELECTED button, forest-green painted leather inset, subtle leather grain, olive-gold edging with brushed brass highlights; blank centre for cream text. BOTTOM ROW: slim parchment location/name banner, about 5:1 aspect ratio, quietly curled or hand-shaped rounded ends, delicate green botanical ink sprigs confined to left and right ends, layered ochre paper edge and brass outline. Keep all three components fully separate and contained in their own thirds of the canvas, no touching, no cast shadow extending into another row. Each shape should fill about 90% of canvas width, about 65% of its row height. No text, no icons, no extra components.

### Icon and ornament atlas

> A reusable illustrated ICON AND ORNAMENT ATLAS: exactly SIX separate assets in a precise TWO COLUMNS by THREE ROWS grid, each centred in its own equal square cell, generous transparent padding. 2:3 portrait canvas. TOP LEFT: small diagonal steel sword with a simple brass guard and brown wrapped grip, pointed upper-right. TOP RIGHT: crescent moon of warm antique gold, with two tiny star accents, strong clear silhouette. MIDDLE LEFT: little walnut leather satchel, stitched seams, rounded flap and brass buckle. MIDDLE RIGHT: small medieval shield with deep green painted face, fine gold rim and subtle leaf crest. BOTTOM LEFT: perfectly circular slim portrait-medallion RING made of illustrated layered brass with a fine dark-green inner rim; its entire centre hole MUST be transparent to overlay a portrait. BOTTOM RIGHT: a handsome little right-pointing selection arrow, thick antique-gold pointed wedge with an ink edge and a softly painted raised highlight. These are actual painted icon assets with material depth, not flat monochrome vector symbols. No text or additional icons. Keep each asset inside the central 75% of its own cell, no overlaps.
