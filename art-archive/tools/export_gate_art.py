"""Export the runtime gate art and refresh its two static cells in every environment atlas."""

import argparse
import base64
from collections import defaultdict
import json
from pathlib import Path
import subprocess

from PIL import Image, ImageChops, ImageDraw


def sprite(frame):
    return Image.frombytes('RGBA', (frame['w'], frame['h']), base64.b64decode(frame['rgba']))


root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('out', type=Path, help='Destination for loose PNGs, frame metadata and preview')
parser.add_argument('--write-atlases', action='store_true', help='Refresh gate and wicket cells in public/')
args = parser.parse_args()
frames = json.loads(subprocess.check_output(['node', str(root / 'scripts/renderGateArt.mjs')]))
atlas_frames = defaultdict(list)
landmark_frames = {}
metadata = []

for frame in frames:
    image = sprite(frame)
    bank = frame['bank']
    zone = frame['zone']
    if 'atlas' in frame:
        atlas_frames[bank, frame['atlas']].append((frame, image))
        path = Path(bank, 'map-props', zone, f"{frame['name']}.png")
    else:
        style, orientation, part = frame['style'], frame['orientation'], frame['part']
        landmark_frames[bank, zone, style, orientation, part] = image
        path = Path(bank, 'walk-through', zone, style, f'{orientation}-{part}.png')
    if image.getbbox() is None:
        raise ValueError(f'Empty sprite: {path}')
    dest = args.out / path
    dest.parent.mkdir(parents=True, exist_ok=True)
    image.save(dest, optimize=True)
    metadata.append({key: value for key, value in frame.items() if key != 'rgba'} | {'image': path.as_posix()})

if args.write_atlases:
    for (bank, name), crops in atlas_frames.items():
        path = root / 'public' / bank / name
        with Image.open(path) as old:
            original = old.convert('RGBA')
        actual = original.copy()
        area = Image.new('1', original.size)
        allowed = ImageDraw.Draw(area)
        for frame, image in crops:
            x, y = frame['x'], frame['y']
            if x + image.width > actual.width or y + image.height > actual.height:
                raise ValueError(f'Frame exceeds atlas: {path}')
            actual.paste(image, (x, y))
            allowed.rectangle((x, y, x + image.width - 1, y + image.height - 1), fill=1)
        if not ImageChops.difference(original, actual).getbbox(alpha_only=False):
            continue
        actual.save(path, optimize=True)
        with Image.open(path) as written:
            if ImageChops.difference(actual, written.convert('RGBA')).getbbox(alpha_only=False):
                raise ValueError(f'PNG changed during write: {path}')
            outside_crops = Image.composite(original, actual, area)
            if ImageChops.difference(original, outside_crops).getbbox(alpha_only=False):
                raise ValueError(f'Unexpected changes outside the gate crops: {path}')

(args.out / 'gates.json').write_text(json.dumps({
    'layerOrder': ['back', 'character', 'front'],
    'frames': metadata,
}, indent=2) + '\n', encoding='utf-8')

gallery = [item for item in landmark_frames if item[0].endswith('-vibrant') and item[3:] == ('NE', 'back')]
cols = 4
preview = Image.new('RGBA', (cols * 168, ((len(gallery) + 2 + cols - 1) // cols) * 167), '#253643')
labels = ImageDraw.Draw(preview)
gallery_entries = []
for bank, zone, style, orientation, part in gallery:
    composite = landmark_frames[bank, zone, style, orientation, part].copy()
    composite.alpha_composite(landmark_frames[bank, zone, style, orientation, 'front'])
    label = 'Zara camp' if style == 'camp' and zone == 'ch05_zara' else style
    gallery_entries.append((composite, label))
for zone, name, label in [('ch02_jerusalem', 'gate_0', 'Jerusalem gate'), ('ch01_greenzone', 'wicket_0', 'Garden wicket')]:
    frame = next(frame for frame in frames if frame['bank'].endswith('-vibrant') and frame['zone'] == zone and frame.get('name') == name)
    gallery_entries.append((sprite(frame), label))
for index, (image, label) in enumerate(gallery_entries):
    x, y = index % cols * 168, index // cols * 167
    enlarged = image.resize((image.width * 2, image.height * 2), Image.Resampling.NEAREST)
    preview.alpha_composite(enlarged, (x + (168 - enlarged.width) // 2, y + 142 - enlarged.height))
    labels.text((x + 84, y + 155), label, fill='#fff4dc', anchor='mm')
preview.save(args.out / 'gate-preview.png')
print(f'Exported {len(frames)} gate frames, including {sum(map(len, atlas_frames.values()))} map-prop cells.')
