#!/usr/bin/env python3
"""npm run godot:contact: contact sheets of the side-by-side sheets, for the owner (phase 15).

Reads docs/screens-godot/compare/INDEX.md (written by `npm run godot:compare -- --all`: each sheet with its shares of
identical pixels and of pixels within 8) and lays the sheets out a page at a time, each as a small TS | GODOT pair
(the sheet's difference panel left out) under its name and its two shares, grouped as INDEX.md lists them, into
build/contact/<group>-NN.png (gitignored: made again at will
from the committed sheets). The groups: the pixel lock's captures (`locks`: the names of
docs/baselines/captures.json), the scripts/screenshot.mjs scenarios upright (`screens`), sideways (`landscape`), in
the other art bank (`art-new`), the environments (`environments`), the exit thresholds (`exits`), and the port's own
sheets (`port`: the stage walks, the boards, the STORY UI moments, the sideways twins). Each pair keeps the TS and
Godot captures at the size of the Godot capture (200 x 430 upright, 430 x 200 sideways) scaled by SCALE.

Exit 0, or 1 when INDEX.md is missing. Run as python3 -I.
"""

import json
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
COMPARE = os.path.join(ROOT, 'docs', 'screens-godot', 'compare')
# Regenerated at will from the sheets: kept out of git, in build/ (gitignored).
OUT = os.path.join(ROOT, 'build', 'contact')
SCALE = 1
PER_PAGE = 12
LABEL_H = 24
GAP = 8
BG = (40, 40, 48)


def groups(rows):
    """The INDEX.md rows by group, in its order."""
    locks = set()
    captures = os.path.join(ROOT, 'docs', 'baselines', 'captures.json')
    if os.path.isfile(captures):
        locks = set(json.load(open(captures)))
    out = {}
    for row in rows:
        name = row[0]
        if name in locks:
            g = 'locks'
        elif name.startswith('environments/'):
            g = 'environments'
        elif name.startswith('exits') or '/exits' in name:
            g = 'exits'
        elif name.startswith('art-new/'):
            g = 'art-new'
        elif name.startswith('landscape/'):
            g = 'landscape'
        elif row[1].startswith('docs/screens/'):
            g = 'screens'
        else:
            g = 'port'
        out.setdefault(g, []).append(row)
    return out


def pair(sheet_path):
    """The TS and Godot panels of a sheet (the first two of three, as side_by_side.py lays them out)."""
    img = Image.open(sheet_path).convert('RGB')
    w, h = img.size
    # side_by_side.py: three panels side by side (upright) or one above the other (sideways), GAP 6, LABEL_H 14.
    gap, label = 6, 14
    if w >= h:
        pw = (w - 4 * gap) // 3
        ph = h - label - 2 * gap
        panels = [img.crop((gap + k * (pw + gap), gap + label, gap + k * (pw + gap) + pw, gap + label + ph)) for k in range(2)]
        return panels, False
    pw = w - 2 * gap
    ph = (h - 4 * gap) // 3 - label
    panels = [img.crop((gap, gap + k * (ph + label + gap) + label, gap + pw, gap + k * (ph + label + gap) + label + ph)) for k in range(2)]
    return panels, True


def page(rows, out_file):
    font = ImageFont.load_default()
    cells = []
    for name, _ts, same, near, sheet in rows:
        path = os.path.join(COMPARE, sheet)
        if not os.path.isfile(path):
            continue
        (ts, godot), sideways = pair(path)
        tw = 430 if sideways else 200
        th = 200 if sideways else 430
        ts = ts.resize((tw * SCALE, th * SCALE), Image.NEAREST)
        godot = godot.resize((tw * SCALE, th * SCALE), Image.NEAREST)
        cells.append((name, same, near, ts, godot, sideways))
    if not cells:
        return False
    cw = max((c[3].size[0] * (1 if c[5] else 2) + GAP) for c in cells) + GAP
    ch = max((c[3].size[1] * (2 if c[5] else 1) + GAP) for c in cells) + LABEL_H + GAP
    cols = 4 if cw < 500 else 2
    nrows = (len(cells) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cw + GAP, nrows * ch + GAP), BG)
    draw = ImageDraw.Draw(sheet)
    for k, (name, same, near, ts, godot, sideways) in enumerate(cells):
        x = GAP + (k % cols) * cw
        y = GAP + (k // cols) * ch
        draw.text((x, y), name, fill=(255, 255, 255), font=font)
        draw.text((x, y + 11), 'TS | GODOT  identical %s, within 8 %s' % (same, near), fill=(190, 190, 200), font=font)
        sheet.paste(ts, (x, y + LABEL_H))
        if sideways:
            sheet.paste(godot, (x, y + LABEL_H + ts.size[1] + 2))
        else:
            sheet.paste(godot, (x + ts.size[0] + 2, y + LABEL_H))
    os.makedirs(os.path.dirname(out_file), exist_ok=True)
    sheet.save(out_file)
    return True


def main():
    index = os.path.join(COMPARE, 'INDEX.md')
    if not os.path.isfile(index):
        print('contact: no %s (npm run godot:compare -- --all first)' % os.path.relpath(index, ROOT))
        return 1
    rows = []
    for line in open(index):
        m = re.match(r'^\| `([^`]+)` \| `([^`]+)` \| ([^|]+) \| ([^|]+) \| \[sheet\]\(([^)]+)\) \|$', line.strip())
        if m:
            rows.append((m.group(1), m.group(2), m.group(3).strip(), m.group(4).strip(), m.group(5)))
    if os.path.isdir(OUT):
        for f in os.listdir(OUT):
            if f.endswith('.png'):
                os.remove(os.path.join(OUT, f))
    made = 0
    for g, items in groups(rows).items():
        # Upright and sideways captures on pages of their own (a sideways sheet is taller than wide).
        for kind in ('', '-sideways'):
            some = [r for r in items if os.path.isfile(os.path.join(COMPARE, r[4]))
                    and (Image.open(os.path.join(COMPARE, r[4])).size[0] < Image.open(os.path.join(COMPARE, r[4])).size[1]) == (kind != '')]
            for n, start in enumerate(range(0, len(some), PER_PAGE)):
                out_file = os.path.join(OUT, '%s%s-%02d.png' % (g, kind, n + 1))
                if page(some[start:start + PER_PAGE], out_file):
                    made += 1
                    print('contact: %s (%d sheets)' % (os.path.relpath(out_file, ROOT), len(some[start:start + PER_PAGE])))
    print('contact: %d pages from %d sheets' % (made, len(rows)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
