"""Measure character registration; source PNG pixels are never changed."""
from pathlib import Path
import hashlib
import json
import re
import colorsys
from PIL import Image

HERE = Path(__file__).resolve().parent
ASSETS = HERE / "assets/quickstep"
HUB = HERE.parent / "anime_hub_demo_v07/assets"


def measure(image, species):
    mask = image.getchannel("A").point(lambda a: 255 if a >= 190 else 0)
    left, top, right, bottom = mask.getbbox()
    head_bottom = round(top + (bottom - top) * .44)
    head = mask.crop((0, top, image.width, head_bottom)).getbbox()
    boots = mask.crop((0, round(bottom - (bottom - top) * .18), image.width, bottom)).getbbox()
    # Scarf tails move across the upper-body band. Measure connected head fur
    # instead, so moving cloth cannot shrink the character's face mid-dodge.
    fur = set()
    pixels = image.load()
    for y in range(top, head_bottom):
        for x in range(image.width):
            red, green, blue, alpha = pixels[x, y]
            hue, saturation, value = colorsys.rgb_to_hsv(red / 255, green / 255, blue / 255)
            if alpha >= 190 and .045 < hue < .15 and saturation > .25 and value > (.45 if species == "cat" else .3):
                fur.add((x, y))
    largest = []
    while fur:
        queue = [fur.pop()]
        component = queue.copy()
        while queue:
            x, y = queue.pop()
            for neighbor in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
                if neighbor in fur:
                    fur.remove(neighbor)
                    queue.append(neighbor)
                    component.append(neighbor)
        if len(component) > len(largest):
            largest = component
    head_width = max(x for x, y in largest) - min(x for x, y in largest) + 1
    return {"foot": [(boots[0] + boots[2]) / 2, bottom],
            "head_width": head_width,
            "head_box": [head[0], top + head[1], head[2] - head[0], head_bottom - top],
            "bounds": [left, top, right - left, bottom - top]}


def main():
    output = {"columns": 3, "rows": 2, "sheets": {}, "idle_head_ratio": {"cat": {}, "dog": {}}}
    for source in sorted(ASSETS.glob("*.png")):
        image = Image.open(source).convert("RGBA")
        width, height = image.width // 3, image.height // 2
        poses = []
        for i in range(6):
            x, y = i % 3 * width, i // 3 * height
            pose = measure(image.crop((x, y, x + width, y + height)), source.stem.split("_")[0])
            pose["region"] = [x, y, width, height]
            poses.append(pose)
        output["sheets"][source.stem] = {"file": source.name, "size": list(image.size),
            "sha256": hashlib.sha256(source.read_bytes()).hexdigest(), "poses": poses}
    # Measure idle art with the same rule, independently of the older combat
    # head-width convention. Ratios are in world units per display-height unit.
    frames = (HUB / "motion/cat_frames.tres").read_text()
    cats = json.loads((HUB / "motion/catalog.json").read_text())["cat"]
    dogs = json.loads((HUB / "avatar/spaniel_registration.json").read_text())["motion"]
    dog_image = Image.open(HUB / "avatar/spaniel_motion.png").convert("RGBA")
    for view in ["e", "se", "s", "sw", "w", "nw", "n", "ne"]:
        animation = re.search(r'\{"frames": \[(.*?)\], "loop": true, "name": &"idle_' + view + '"', frames)[1]
        sid = re.search(r'SubResource\("(.*?)"', animation)[1]
        block = re.search(r'\[sub_resource type="AtlasTexture" id="' + sid + r'"\](.*?)(?:\n\n)', frames, re.S)[1]
        x, y, w, h = map(float, re.search(r'region = Rect2\(([^)]+)', block)[1].split(","))
        image = Image.open(HUB / "motion" / cats[view]["source"]).convert("RGBA")
        measured = measure(image.crop((x, y, x + w, y + h)), "cat")
        scale = cats[view]["body_registration"]["idle"]["poses"][0]["scale"]
        output["idle_head_ratio"]["cat"][view] = measured["head_width"] * scale / cats[view]["height"]
        canonical = {"w": "e", "sw": "se", "nw": "ne"}.get(view, view)
        entry = dogs[canonical][0]
        x, y, w, h = entry["region"]
        measured = measure(dog_image.crop((x, y, x + w, y + h)), "dog")
        output["idle_head_ratio"]["dog"][view] = measured["head_width"] / entry["height"]
    (ASSETS / "registration.json").write_text(json.dumps(output, indent=2) + "\n")
    print("Measured 24 quickstep poses and 16 idle references; no image pixels changed")


if __name__ == "__main__":
    main()
