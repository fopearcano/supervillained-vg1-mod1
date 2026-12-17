"""Level 3's stages side by side, TS and Godot (phase 10): the sheets the owner is sent.

    python3 -I scripts/godot/env_sheets.py

Reads the TS twins (docs/screens-godot/ts/env-<bank>-<label>.png, scripts/godot/ts_shots.mjs, 400 x 860 or 860 x 400)
and the Godot shots (docs/screens-godot/env-<bank>-<label>.png, npm run godot:screens, 200 x 430 or 430 x 200) and
writes docs/screens-godot/compare/venice-sheet-new.png and -current.png (nine places of Venice, St Mark's and the
Lido upright, each pair TS left and Godot right, the TS halved with nearest sampling) and venice-sheet-landscape.png
(the three stages sideways, in the vibrant bank). The pixel comparison itself is npm run godot:compare -- env-...
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / 'docs' / 'screens-godot'
OUT = SHOTS / 'compare'
UPRIGHT = ['ch03-venice', 'ch03-venice-piazza', 'ch03-venice-molo', 'ch03-venice-arsenale', 'ch03-stMarks',
           'ch03-stMarks-apse', 'ch03-lido', 'ch03-lido-camp', 'ch03-lido-sanNicolo']
SIDEWAYS = ['ch03-venice', 'ch03-stMarks', 'ch03-lido']
BACK = (24, 24, 28)
INK = (220, 220, 220)
GAP = 8
LABEL = 16
MARGIN = 16


def pair(name: str, w: int, h: int) -> tuple[Image.Image, Image.Image]:
    ts = Image.open(SHOTS / 'ts' / f'{name}.png').convert('RGB').resize((w, h), Image.NEAREST)
    gd = Image.open(SHOTS / f'{name}.png').convert('RGB')
    if gd.size != (w, h):
        raise SystemExit(f'env_sheets: {name}.png is {gd.size[0]}x{gd.size[1]}, not {w}x{h}')
    return ts, gd


def upright(bank: str) -> Path:
    w, h, cols = 200, 430, 3
    cell = 2 * w + GAP
    rows = (len(UPRIGHT) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cell + (cols + 1) * MARGIN, rows * (h + LABEL) + (rows + 1) * MARGIN), BACK)
    d = ImageDraw.Draw(sheet)
    for k, label in enumerate(UPRIGHT):
        ts, gd = pair(f'env-{bank}-{label}', w, h)
        x = MARGIN + (k % cols) * (cell + MARGIN)
        y = MARGIN + (k // cols) * (h + LABEL + MARGIN)
        d.text((x, y), f'{label[5:]}: TS (left), Godot (right)', fill=INK)
        sheet.paste(ts, (x, y + LABEL))
        sheet.paste(gd, (x + w + GAP, y + LABEL))
    out = OUT / f'venice-sheet-{bank}.png'
    sheet.save(out)
    return out


def sideways() -> Path:
    w, h = 430, 200
    sheet = Image.new('RGB', (2 * w + GAP + 2 * MARGIN, len(SIDEWAYS) * (h + LABEL + MARGIN) + MARGIN), BACK)
    d = ImageDraw.Draw(sheet)
    for k, label in enumerate(SIDEWAYS):
        ts, gd = pair(f'env-new-{label}-landscape', w, h)
        x, y = MARGIN, MARGIN + k * (h + LABEL + MARGIN)
        d.text((x, y), f'{label[5:]} sideways: TS (left), Godot (right)', fill=INK)
        sheet.paste(ts, (x, y + LABEL))
        sheet.paste(gd, (x + w + GAP, y + LABEL))
    out = OUT / 'venice-sheet-landscape.png'
    sheet.save(out)
    return out


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    for path in (upright('new'), upright('current'), sideways()):
        print(f'env_sheets: {path.relative_to(ROOT)}')
