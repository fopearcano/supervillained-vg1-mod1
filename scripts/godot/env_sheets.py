"""The stages side by side, TS and Godot: the sheets the owner is sent (phase 10: Venice; phase 13: the city).

    python3 -I scripts/godot/env_sheets.py [venice] [city]     # venice alone without a name

Reads the TS twins (docs/screens-godot/ts/<name>.png, scripts/godot/ts_shots.mjs, 400 x 860 or 860 x 400; for a shot
the pixel lock takes, its baseline docs/baselines/<name>.png) and the Godot shots (docs/screens-godot/<name>.png,
npm run godot:screens, 200 x 430 or 430 x 200), each pair TS left and Godot right (side by side upright, one above the
other sideways), the TS halved with nearest sampling, and writes into docs/screens-godot/compare/:

- venice: venice-sheet-new.png and -current.png (nine places of Venice, St Mark's and the Lido upright, the
  env-<bank>-ch03-* shots) and venice-sheet-landscape.png (the three stages sideways, in the vibrant bank);
- city (level 7): city-sheet-new.png (the city of 7.1, the field of 7.2, the palace of 7.6 and the breach of 7.7, the
  env-new-ch07-* shots, then the lock's story-7.1, story-7.5 and story-7.5-fog against their baselines: the lock's page
  is in the vibrant bank, the default), city-sheet-current.png (the four stages in the current bank) and
  city-sheet-landscape.png (the city sideways in the vibrant bank, then story-7.1 and story-7.5 sideways against their
  TS twins).

The pixel comparison itself is npm run godot:compare -- <name>.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / 'docs' / 'screens-godot'
BASELINES = ROOT / 'docs' / 'baselines'
OUT = SHOTS / 'compare'
BACK = (24, 24, 28)
INK = (220, 220, 220)
GAP = 8
LABEL = 16
MARGIN = 16

# A cell: (the shot's name, its caption, whether the TS side is the lock's baseline).
VENICE_UPRIGHT = ['ch03-venice', 'ch03-venice-piazza', 'ch03-venice-molo', 'ch03-venice-arsenale', 'ch03-stMarks',
                  'ch03-stMarks-apse', 'ch03-lido', 'ch03-lido-camp', 'ch03-lido-sanNicolo']
VENICE_SIDEWAYS = ['ch03-venice', 'ch03-stMarks', 'ch03-lido']
CITY_UPRIGHT = ['ch07-city', 'ch07-field', 'ch07-palace', 'ch07-breach']
CITY_LOCK = ['story-7.1', 'story-7.5', 'story-7.5-fog']
CITY_SIDEWAYS_LOCK = ['story-7.1-landscape', 'story-7.5-landscape']


def env_cells(bank: str, labels: list[str], suffix: str = '') -> list[tuple[str, str, bool]]:
    return [(f'env-{bank}-{label}{suffix}', label[5:] + (' sideways' if suffix else ''), False) for label in labels]


def pair(name: str, lock: bool, w: int, h: int) -> tuple[Image.Image, Image.Image]:
    source = BASELINES / f'{name}.png' if lock else SHOTS / 'ts' / f'{name}.png'
    ts = Image.open(source).convert('RGB').resize((w, h), Image.NEAREST)
    gd = Image.open(SHOTS / f'{name}.png').convert('RGB')
    if gd.size != (w, h):
        raise SystemExit(f'env_sheets: {name}.png is {gd.size[0]}x{gd.size[1]}, not {w}x{h}')
    return ts, gd


def upright(cells: list[tuple[str, str, bool]], cols: int, out_name: str) -> Path:
    w, h = 200, 430
    cell = 2 * w + GAP
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cell + (cols + 1) * MARGIN, rows * (h + LABEL) + (rows + 1) * MARGIN), BACK)
    d = ImageDraw.Draw(sheet)
    for k, (name, caption, lock) in enumerate(cells):
        ts, gd = pair(name, lock, w, h)
        x = MARGIN + (k % cols) * (cell + MARGIN)
        y = MARGIN + (k // cols) * (h + LABEL + MARGIN)
        d.text((x, y), f'{caption}: {"lock" if lock else "TS"} (left), Godot (right)', fill=INK)
        sheet.paste(ts, (x, y + LABEL))
        sheet.paste(gd, (x + w + GAP, y + LABEL))
    out = OUT / out_name
    sheet.save(out)
    return out


def sideways(cells: list[tuple[str, str, bool]], out_name: str) -> Path:
    w, h = 430, 200
    sheet = Image.new('RGB', (2 * w + GAP + 2 * MARGIN, len(cells) * (h + LABEL + MARGIN) + MARGIN), BACK)
    d = ImageDraw.Draw(sheet)
    for k, (name, caption, lock) in enumerate(cells):
        ts, gd = pair(name, lock, w, h)
        x, y = MARGIN, MARGIN + k * (h + LABEL + MARGIN)
        d.text((x, y), f'{caption}: {"lock" if lock else "TS"} (left), Godot (right)', fill=INK)
        sheet.paste(ts, (x, y + LABEL))
        sheet.paste(gd, (x + w + GAP, y + LABEL))
    out = OUT / out_name
    sheet.save(out)
    return out


def venice() -> list[Path]:
    return [upright(env_cells('new', VENICE_UPRIGHT), 3, 'venice-sheet-new.png'),
            upright(env_cells('current', VENICE_UPRIGHT), 3, 'venice-sheet-current.png'),
            sideways(env_cells('new', VENICE_SIDEWAYS, '-landscape'), 'venice-sheet-landscape.png')]


def city() -> list[Path]:
    lock = [(name, name, True) for name in CITY_LOCK]
    sideways_lock = [(name, name.replace('-landscape', ' sideways'), False) for name in CITY_SIDEWAYS_LOCK]
    return [upright(env_cells('new', CITY_UPRIGHT) + lock, 4, 'city-sheet-new.png'),
            upright(env_cells('current', CITY_UPRIGHT), 4, 'city-sheet-current.png'),
            sideways(env_cells('new', ['ch07-city'], '-landscape') + sideways_lock, 'city-sheet-landscape.png')]


SHEETS = {'venice': venice, 'city': city}

if __name__ == '__main__':
    asked = sys.argv[1:] or ['venice']
    for a in asked:
        if a not in SHEETS:
            raise SystemExit(f'env_sheets: no sheets "{a}" ({", ".join(SHEETS)})')
    OUT.mkdir(parents=True, exist_ok=True)
    for a in asked:
        for path in SHEETS[a]():
            print(f'env_sheets: {path.relative_to(ROOT)}')
