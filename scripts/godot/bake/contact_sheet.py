#!/usr/bin/env python3
"""Contact sheets of the baked placeholders (docs/godot-port/phases/03-assets-audio.md, step C and "Send the owner").

Reads godot/art-baked/placeholders/index.json and its pages (npm run godot:bake) and writes, under build/bake-contact/
(not committed): common.png (the palette-independent drawings), palette_<zone>_<key>.png for each palette (its
drawings), each drawing at 2x with its name and image index under it, on a grey checkerboard so transparency shows;
and page_NN.png, each page at 1x on the checkerboard. Prints the files written.

Usage, from the repository root: python3 -I scripts/godot/bake/contact_sheet.py [repo root]
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = sys.argv[1] if len(sys.argv) > 1 else '.'
BASE = os.path.join(ROOT, 'godot/art-baked/placeholders')
OUT = os.path.join(ROOT, 'build/bake-contact')
SCALE = 2
WIDTH = 1400


def checker(w, h, a=(150, 150, 160, 255), b=(120, 120, 130, 255), s=8):
    im = Image.new('RGBA', (w, h), a)
    d = ImageDraw.Draw(im)
    for yy in range(0, h, s):
        for xx in range(0, w, s):
            if (xx // s + yy // s) % 2:
                d.rectangle((xx, yy, xx + s - 1, yy + s - 1), fill=b)
    return im


def main():
    if not os.path.exists(os.path.join(BASE, 'index.json')):
        print(f'contact_sheet: no {BASE}/index.json (run npm run godot:bake from the repository root)', file=sys.stderr)
        return 2
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(BASE, 'index.json'), encoding='utf-8') as f:
        idx = json.load(f)
    pages = [Image.open(os.path.join(BASE, p)).convert('RGBA') for p in idx['pages']]
    font = ImageFont.load_default()

    def crop(i):
        p, x, y, w, h = idx['images'][i]
        return pages[p].crop((x, y, x + w, y + h)).resize((w * SCALE, h * SCALE), Image.NEAREST)

    def sheet(title, names, path):
        cells = []
        for n, i in names:
            im = crop(i)
            label = f'{n} #{i}'
            tw = int(font.getlength(label)) + 4
            cells.append((im, label, max(im.width, tw) + 8, im.height + 22))
        x, y, rowh, placed = 6, 28, 0, []
        for im, label, cw, ch in cells:
            if x + cw > WIDTH:
                x, y, rowh = 6, y + rowh + 6, 0
            placed.append((im, label, x, y))
            x += cw + 6
            rowh = max(rowh, ch)
        canvas = Image.new('RGBA', (WIDTH, y + rowh + 8), (40, 40, 48, 255))
        d = ImageDraw.Draw(canvas)
        d.text((6, 6), title, fill=(255, 255, 255, 255), font=font)
        for im, label, x, y in placed:
            canvas.alpha_composite(checker(im.width, im.height), (x, y))
            canvas.alpha_composite(im, (x, y))
            d.text((x, y + im.height + 4), label, fill=(230, 230, 230, 255), font=font)
        canvas.convert('RGB').save(path)
        return path

    written = [sheet(f"common: {len(idx['common'])} names", list(idx['common'].items()), os.path.join(OUT, 'common.png'))]
    for key, p in idx['palettes'].items():
        zone = json.loads(p['palette']).get('environment')
        title = f"palette {key} ({zone}): {len(p['names'])} names"
        written.append(sheet(title, list(p['names'].items()), os.path.join(OUT, f'palette_{zone}_{key}.png')))
    for k, pg in enumerate(pages):
        c = checker(pg.width, pg.height)
        c.alpha_composite(pg)
        path = os.path.join(OUT, f'page_{k:02d}.png')
        c.convert('RGB').save(path)
        written.append(path)
    print('\n'.join(written))
    return 0


if __name__ == '__main__':
    sys.exit(main())
