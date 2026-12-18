#!/usr/bin/env python3
"""
Packs a delivered native 120 px character pack (the `*_game_native` folder of a
zips/<Name>_Native_120px_Animations*.zip, both parts extracted into one directory)
into the one atlas the game loads: godot/art/sprites/cast/<key>.png + <key>.json (then npm run prepare imports it:
commit its .import files too).

Only the five clips the game plays are packed (idle, walk, run, talk as `bark`, hurt),
each frame trimmed to its opaque pixels, identical frames stored once, a 1 px gap
between frames; the 40 x 40 dialogue face (the pack's portrait crop of the front idle
frame) goes in too. The game places every trimmed frame by its offset in the 120 x 120
cell, so it stands exactly where the delivered sheet put it (ASSETS.md, "The human cast").

Usage (read-only on the pack; run with python3 -I):
  python3 -I scripts/pack_cast_atlas.py --pack <dir>/<x>_game_native --key knight [--out godot/art/sprites/cast] [--crop 40,18,40,40]
"""
import argparse
import hashlib
import json
import os
import sys

from PIL import Image

DIRS = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW']
# The game's clip name for each delivered action, in the order they are packed.
CLIPS = [('idle', 'idle'), ('walk', 'walk'), ('run', 'run'), ('talk', 'bark'), ('hurt', 'hurt')]
GAP = 1


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--pack', required=True)
    ap.add_argument('--key', required=True)
    ap.add_argument('--out', default='godot/art/sprites/cast')
    ap.add_argument('--crop', help='the face crop x,y,w,h when animations.json gives none')
    a = ap.parse_args()

    meta = json.load(open(os.path.join(a.pack, 'animations.json'), encoding='utf-8'))
    native = meta['formats']['native']
    size = int(native['size'])
    anchor = [int(native['anchor'][0]), int(native['anchor'][1])]
    crop = (meta.get('portrait') or {}).get('crop')
    if a.crop:
        x, y, w, h = (int(v) for v in a.crop.split(','))
        crop = {'x': x, 'y': y, 'w': w, 'h': h}

    cells = []  # (clip, dir index, frame, image)
    frames_of = {}
    for action, clip in CLIPS:
        anim = meta['animations'][action]
        n = int(anim['frames'])
        frames_of[clip] = n
        sheet = Image.open(os.path.join(a.pack, 'native', 'sheets', f'{action}.png')).convert('RGBA')
        if sheet.width < n * size or sheet.height < len(DIRS) * size:
            print(f'{action}.png is {sheet.size}, expected {n * size} x {len(DIRS) * size}', file=sys.stderr)
            return 1
        for d in range(len(DIRS)):
            for f in range(n):
                cells.append((clip, d, f, sheet.crop((f * size, d * size, f * size + size, d * size + size))))

    # Trim and deduplicate.
    uniques = []  # (image, ox, oy)
    index_of = {}
    placed = {}  # (clip, d, f) -> unique index
    for clip, d, f, cell in cells:
        bbox = cell.getchannel('A').getbbox() or (0, 0, 1, 1)
        piece = cell.crop(bbox)
        h = hashlib.sha1(piece.tobytes() + bytes(f'{piece.size}{bbox[:2]}', 'ascii')).hexdigest()
        if h not in index_of:
            index_of[h] = len(uniques)
            uniques.append((piece, bbox[0], bbox[1]))
        placed[(clip, d, f)] = index_of[h]
    if crop:
        front = next(c for c in cells if c[0] == 'idle' and c[1] == DIRS.index('S') and c[2] == 0)[3]
        face = front.crop((crop['x'], crop['y'], crop['x'] + crop['w'], crop['y'] + crop['h']))
        uniques.append((face, 0, 0))
        face_index = len(uniques) - 1
    else:
        face_index = None

    # Shelf packing, tallest first, into the narrowest width that keeps the atlas within 2048 px.
    def pack(width):
        order = sorted(range(len(uniques)), key=lambda i: (-uniques[i][0].height, -uniques[i][0].width))
        pos = {}
        x = y = shelf = 0
        for i in order:
            w, h = uniques[i][0].size
            if x + w > width:
                x, y, shelf = 0, y + shelf + GAP, 0
            pos[i] = (x, y)
            x += w + GAP
            shelf = max(shelf, h)
        return pos, y + shelf

    for width in (1024, 2048):
        pos, height = pack(width)
        if height <= 2048:
            break
    else:
        print('does not fit in 2048 x 2048', file=sys.stderr)
        return 1

    atlas = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    for i, (piece, _, _) in enumerate(uniques):
        atlas.paste(piece, pos[i])

    def rect(i):
        piece, ox, oy = uniques[i]
        return [pos[i][0], pos[i][1], piece.width, piece.height, ox, oy]

    out = {
        'key': a.key,
        'image': f'{a.key}.png',
        'cell': [size, size],
        'anchor': anchor,
        'clips': {clip: frames_of[clip] for _, clip in CLIPS},
        # frames[clip][dir][frame] = [x, y, w, h, ox, oy]: the trimmed piece in the atlas and
        # where it sat in the delivered cell. Directions in the order N NE E SE S SW W NW.
        'frames': {
            clip: [[rect(placed[(clip, d, f)]) for f in range(frames_of[clip])] for d in range(len(DIRS))]
            for _, clip in CLIPS
        },
    }
    if face_index is not None:
        out['portrait'] = rect(face_index)[:4]

    os.makedirs(a.out, exist_ok=True)
    atlas.save(os.path.join(a.out, f'{a.key}.png'), optimize=True)
    with open(os.path.join(a.out, f'{a.key}.json'), 'w', encoding='utf-8') as fh:
        json.dump(out, fh, separators=(',', ':'))
        fh.write('\n')
    print(f'{a.key}: {len(cells)} frames, {len(uniques)} pieces, atlas {width} x {height}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
