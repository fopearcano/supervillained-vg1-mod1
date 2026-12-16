#!/usr/bin/env python3
"""npm run godot:compare -- <name>...: a TS capture and the Godot port's capture of the same screen side by side.

For each name: the TS capture (docs/baselines/<name>.png, the pixel lock's; for a name ending in -landscape,
docs/screens/landscape/p-<base>.png, the sideways screenshot of scripts/screenshot.mjs; for a name the locks do not
capture, docs/screens-godot/ts/<name>.png, taken in the same harness by scripts/godot/ts_shots.mjs) brought down to the Godot
capture's size (docs/screens-godot/<name>.png, the logical view: npm run godot:screens), then both next to each other
with a difference map, into docs/screens-godot/compare/<name>.png. Prints the share of pixels that are identical and of
those within 8 in every channel.

The TS capture is the canvas (or the whole page) at the device's pixels: the logical view drawn at resolution 1 and
upscaled by an integer factor with nearest-neighbour sampling (the canvas's CSS box at `scale` device px per logical
px). Every factor x factor block is then one logical pixel, all of one colour, so the block's top-left pixel IS that
logical pixel, exactly; the script takes it, and counts the blocks that are not of one colour (there should be none: a
non-zero count means the TS image was not a plain integer upscale, and the comparison is not to be trusted). A page
larger than factor x the Godot size (black bars around a canvas) is cropped to the centred box first, as the TS centres
its canvas.

`--own`: the TS capture is the port's own (docs/screens-godot/ts/<name>.png) even where the locks have a baseline (the
stage walk's gz-walk-curved, whose baseline is the Green Zone with its HUD and rules), into compare/<name>-own.png.
A sideways name the screenshot script does not shoot (docs/screens/landscape/p-<base>.png missing) takes the port's own
TS capture too.

Exit 0 when every pair was compared, 1 when a capture is missing or the two cannot be brought to one size. Run as
python3 -I (no module is read from the working folder).
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
GODOT_DIR = os.path.join(ROOT, 'docs', 'screens-godot')
OUT_DIR = os.path.join(GODOT_DIR, 'compare')
LANDSCAPE = '-landscape'
NEAR = 8  # "within 8 per channel"
LABEL_H = 14
GAP = 6


def rel(path):
    return os.path.relpath(path, ROOT)


def share(part, total):
    """A percentage rounded down to two decimals: 100.00% only when every pixel counts."""
    return '%d.%02d%%' % divmod(part * 10000 // total, 100)


def ts_path(name, prefer_own=False):
    own = os.path.join(GODOT_DIR, 'ts', '%s.png' % name)
    if prefer_own:
        return own
    if name.endswith(LANDSCAPE):
        base = name[: -len(LANDSCAPE)]
        sideways = os.path.join(ROOT, 'docs', 'screens', 'landscape', 'p-%s.png' % base)
        # A sideways screen scripts/screenshot.mjs does not shoot (the stage walks): the port's own TS capture.
        return own if not os.path.isfile(sideways) and os.path.isfile(own) else sideways
    baseline = os.path.join(ROOT, 'docs', 'baselines', '%s.png' % name)
    # A screen the pixel locks do not capture: the port's own TS capture (scripts/godot/ts_shots.mjs).
    return own if not os.path.isfile(baseline) and os.path.isfile(own) else baseline


def reduce(ts, size):
    """The TS image at `size` (w, h): its integer factor, the centred box when it is larger, each block's top-left
    pixel. Returns (image, factor, cropped, non_uniform_blocks) or raises ValueError."""
    gw, gh = size
    tw, th = ts.size
    factor = min(tw // gw, th // gh)
    if factor < 1:
        raise ValueError('the TS capture (%dx%d) is smaller than the Godot capture (%dx%d)' % (tw, th, gw, gh))
    left = (tw - gw * factor) // 2
    top = (th - gh * factor) // 2
    cropped = (left, top) != (0, 0) or (tw, th) != (gw * factor, gh * factor)
    box = ts.crop((left, top, left + gw * factor, top + gh * factor))
    src = box.load()
    out = Image.new('RGB', (gw, gh))
    dst = out.load()
    mixed = 0
    for y in range(gh):
        for x in range(gw):
            px = src[x * factor, y * factor]
            dst[x, y] = px
            if factor > 1:
                same = all(src[x * factor + i, y * factor + j] == px for j in range(factor) for i in range(factor))
                if not same:
                    mixed += 1
    return out, factor, cropped, mixed


def difference(a, b):
    """The difference map (black: identical; blue: within NEAR in every channel; red, brighter for more: the rest)
    and the counts (identical, within NEAR)."""
    w, h = a.size
    pa, pb = a.load(), b.load()
    out = Image.new('RGB', (w, h))
    po = out.load()
    same = near = 0
    for y in range(h):
        for x in range(w):
            ca, cb = pa[x, y], pb[x, y]
            d = max(abs(ca[0] - cb[0]), abs(ca[1] - cb[1]), abs(ca[2] - cb[2]))
            if d == 0:
                same += 1
                near += 1
                po[x, y] = (0, 0, 0)
            elif d <= NEAR:
                near += 1
                po[x, y] = (0, 0, 140)
            else:
                po[x, y] = (min(255, 96 + d), 0, 0)
    return out, same, near


def sheet(name, panels, sideways):
    """The panels (label, image) magnified by a whole factor, side by side (upright captures) or one above the other
    (sideways ones), each under its label."""
    w, h = panels[0][1].size
    zoom = max(1, 860 // max(w, h))
    pw, ph = w * zoom, h * zoom
    font = ImageFont.load_default()
    n = len(panels)
    if sideways:
        size = (pw + 2 * GAP, n * (ph + LABEL_H) + (n + 1) * GAP)
    else:
        size = (n * pw + (n + 1) * GAP, ph + LABEL_H + 2 * GAP)
    out = Image.new('RGB', size, (40, 40, 48))
    draw = ImageDraw.Draw(out)
    for k, (label, img) in enumerate(panels):
        if sideways:
            x, y = GAP, GAP + k * (ph + LABEL_H + GAP)
        else:
            x, y = GAP + k * (pw + GAP), GAP
        draw.text((x, y), label, fill=(255, 255, 255), font=font)
        out.paste(img.resize((pw, ph), Image.NEAREST), (x, y + LABEL_H))
    return out, zoom


def compare(name, prefer_own=False):
    """Compares one name; returns True when it could, False (with the reason printed) otherwise. `prefer_own`: with the
    port's own TS capture even where the locks have a baseline (written as compare/<name>-own.png)."""
    ts_file = ts_path(name, prefer_own)
    godot_file = os.path.join(GODOT_DIR, '%s.png' % name)
    missing = [p for p in (ts_file, godot_file) if not os.path.isfile(p)]
    if missing:
        for p in missing:
            what = 'TS capture' if p == ts_file else 'Godot capture (npm run godot:screens -- %s)' % name
            print('%s: the %s is missing: %s' % (name, what, rel(p)))
        return False
    ts = Image.open(ts_file).convert('RGB')
    godot = Image.open(godot_file).convert('RGB')
    try:
        small, factor, cropped, mixed = reduce(ts, godot.size)
    except ValueError as e:
        print('%s: %s' % (name, e))
        return False
    diff, same, near = difference(small, godot)
    total = godot.size[0] * godot.size[1]
    sideways = godot.size[0] > godot.size[1]
    panels = [
        ('TS (1/%d):  %s' % (factor, rel(ts_file)), small),
        ('GODOT:  %s' % rel(godot_file), godot),
        ('DIFFERENCE:  black same,  blue within %d,  red more' % NEAR, diff),
    ]
    img, zoom = sheet(name, panels, sideways)
    os.makedirs(OUT_DIR, exist_ok=True)
    out_file = os.path.join(OUT_DIR, '%s%s.png' % (name, '-own' if prefer_own else ''))
    img.save(out_file)
    notes = []
    if cropped:
        notes.append('centred %dx%d box of the %dx%d page' % (godot.size[0] * factor, godot.size[1] * factor, ts.size[0], ts.size[1]))
    if mixed:
        notes.append('%d TS blocks not of one colour: not a plain integer upscale' % mixed)
    print('%s: %dx%d, TS %dx%d / %d (top-left pixel of each block%s): identical %s (%d of %d), within %d %s (%d differ by more) -> %s'
          % (name, godot.size[0], godot.size[1], ts.size[0], ts.size[1], factor, '; ' + '; '.join(notes) if notes else '',
             share(same, total), same, total, NEAR, share(near, total), total - near, rel(out_file)))
    return True


def main(argv):
    names = [a for a in argv if not a.startswith('-')]
    flags = [a for a in argv if a.startswith('-')]
    if not names or any(f != '--own' for f in flags):
        print('usage: npm run godot:compare -- [--own] <name>...  (e.g. options controls options-landscape; --own: with the'
              ' port\'s TS capture, docs/screens-godot/ts/<name>.png, even where docs/baselines/ has one)')
        return 1
    ok = True
    for name in names:
        ok = compare(name, '--own' in flags) and ok
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
