# Painted combat numbers

`combat_numbers_v01.png` contains damage glyphs in red and recovery glyphs in
green: 0–9, plus and minus. Original transparent output from the built-in
`image_gen` tool, generated on 2026-11-27. No existing artwork was overwritten.
`regions.json` records exact source regions and the unchanged PNG's SHA-256.

`painted_numbers.gd` composes arbitrary live amounts from the original texture,
normalizes cap heights, centers the group and animates each glyph. Mana recovery
uses the green numbers with a small MP label. Combat values resolve at the same
impact as before. The number animation respects speed, impact pause and restart.

Generation prompt:

Create a production sprite atlas of hand-painted fantasy RPG floating combat
numbers, transparent background. Exactly 24 isolated glyphs arranged in a strict
regular grid of SIX COLUMNS and FOUR ROWS, with generous transparent gutters.
Each cell identical dimensions, centered glyph with consistent baseline,
comparable cap height. NO labels, cell borders, decorations, backdrop or extra
text. Exact contents in reading order: row 1 crimson red: 0 1 2 3 4 5. Row 2
crimson red: 6 7 8 9 + −. Row 3 leafy emerald green: 0 1 2 3 4 5. Row 4 leafy
emerald green: 6 7 8 9 + −. Style: individually hand-lettered, broad expressive
brush strokes, subtly irregular storybook fantasy numerals, beautifully painted
with visible fine gouache pigment texture. Bold compact slightly forward-leaning
numerals that read instantly at 35-50 pixels tall. Red digits for DAMAGE, green
digits for HEALING. Each glyph has a narrow warm ivory painted rim and a thin
very dark brown outer ink contour, with subtle warm highlight and darker lower
pigment, giving readability on forests and stone floors. Keep the numerals
elegant and organic, not a standard computer font, not pixel art, not glossy
plastic, not neon. Number 1 should have a small flag and foot, 7 a short crossbar,
0 a clear oval hole. Plus and minus signs the same medium as the numbers. Aspect
ratio 3:2, ideally 1536x1024, preserve a real transparent alpha channel. Every
glyph completely separate, uncropped, and fully contained in its one cell.
Consistency across red and green versions; green set same shapes as red set.
This is an actual reusable game UI texture, not a mockup or screenshot.
