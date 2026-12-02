"""Rebuild Resources and scenes from original PNGs and authored grip pixels.

Reads alpha bounds and copies no pixels. Never resizes or rewrites paintings.
"""
import hashlib
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent
RES = 'res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/'
REGISTRATION = {
    'greenwood_sword': ([624, 966], [624, 51]),
    'greenwood_staff': ([606, 836], [606, 32]),
    'greenwood_charm': ([617, 99], [617, 1124]),
    'hearthsteel_sword': ([626, 980], [626, 83]),
    'hearthsteel_staff': ([627, 850], [627, 48]),
    'hearthsteel_charm': ([626, 122], [626, 1180]),
    'moonroot_sword': ([626, 1020], [626, 30]),
    'moonroot_staff': ([627, 825], [627, 45]),
    'moonroot_charm': ([626, 78], [626, 1158]),
    'tideglass_sword': ([625, 936], [625, 70]),
    'tideglass_staff': ([618, 850], [618, 48]),
    'tideglass_charm': ([627, 120], [627, 1160]),
}


def vector(values):
    return f'Vector2({values[0]}, {values[1]})'


def main():
    prompts = json.loads((ROOT / 'PROMPTS.json').read_text())
    sources = json.loads((ROOT / 'sources.json').read_text())
    for record in sorted((ROOT / 'source_records').glob('*.json')):
        data = json.loads(record.read_text())
        sources[data['id']] = data['source']
    manifest = {'tool': 'built-in image_gen.imagegen', 'assets': {}}
    for entry in prompts['entries']:
        slug = entry['id']
        path = ROOT / 'textures' / f'{slug}.png'
        if not path.exists():
            print('Pending', slug)
            continue
        asset_id = 'family_' + slug
        image = Image.open(path)
        bounds = image.getchannel('A').point(lambda alpha: 255 if alpha > 16 else 0).getbbox()
        if not bounds:
            raise ValueError(f'Empty painting: {slug}')
        left, top, right, bottom = bounds
        x, y = max(0, left-8), max(0, top-8)
        right, bottom = min(image.width, right+8), min(image.height, bottom+8)
        bounds = (x, y, right, bottom)
        mount, axis = REGISTRATION[slug]
        length = {'sword': 126, 'staff': 182, 'charm': 30}[entry['type']]
        (ROOT / 'resources' / f'{asset_id}.tres').write_text(f'''[gd_resource type="Resource" load_steps=3 format=3]

[ext_resource type="Script" path="{RES}equipment_asset.gd" id="1"]
[ext_resource type="Texture2D" path="{RES}textures/{slug}.png" id="2"]

[resource]
script = ExtResource("1")
asset_id = "{asset_id}"
display_name = "{entry['name']}"
family_id = "{entry['family']}"
category = "{entry['type']}"
texture = ExtResource("2")
source_rect = Rect2i({x}, {y}, {right-x}, {bottom-y})
mount_pixel = {vector(mount)}
axis_pixel = {vector(axis)}
display_length = {length}.0
''')
        (ROOT / 'equipped' / f'{asset_id}.tscn').write_text(f'''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="{RES}equipment_piece.gd" id="1"]
[ext_resource type="Resource" path="{RES}resources/{asset_id}.tres" id="2"]

[node name="{entry['name'].replace(' ', '')}" type="Node2D"]
script = ExtResource("1")
asset = ExtResource("2")
''')
        manifest['assets'][asset_id] = {
            'file': f'textures/{slug}.png', 'family': entry['family'],
            'category': entry['type'], 'source': sources[slug],
            'dimensions': list(image.size), 'alpha_range': list(image.getchannel('A').getextrema()),
            'source_bounds': list(bounds), 'mount_pixel': mount, 'axis_pixel': axis,
            'sha256': hashlib.sha256(path.read_bytes()).hexdigest(),
        }
    (ROOT / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
    print('Built', len(manifest['assets']), 'equipment resources and scenes')


if __name__ == '__main__':
    main()
