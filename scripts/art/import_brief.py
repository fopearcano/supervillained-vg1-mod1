"""The art brief's importer (development only: python3 + Pillow): a delivery into the game.

    python3 -I scripts/art/import_brief.py [DELIVERY] [--dry-run] [--root DIR] [--catalogue FILE] [--report FILE]
    python3 -I scripts/art/import_brief.py --self-test [--work DIR]

DELIVERY is a folder or a zip of PNGs named `<key>.png` after docs/art-brief/level3/catalogue.json
(default: docs/art-brief/level3/delivery). Each drawing is brought to its frame at 1:1 and put
where the catalogue's `target` says, identically into both art banks (README.md there):

1. Name: matched without case (a trailing `_x4`, `-x4` or `@4x`, a download's " (1)" or " copy" and
   a doubled extension forgiven; the sheets' short names `quay_0_4` / `shore_3` taken for
   floorArt_quay_0_4 / terrainEdge_shore_3 when they name one key); a band strip's own name
   (`bandPulley.png`) is the whole strip, its frames side by side; an unknown name is refused with
   the nearest keys; a key of another brief is refused. JPEG, WebP, GIF, BMP, TIFF are converted.
2. Background: a drawing with no transparent ground (no pixel under 50 % alpha, or its border 90 %
   opaque) has it cleared from the border inwards when the border is mostly one flat colour or the
   two greys of a checkerboard (within 24 a channel), reported; any other ground is refused.
3. Crop to the drawing (alpha 50 % and up).
4. Scale: a canvas exactly k times the frame (x4 asked) is reduced by area k:1, the rule of
   src/core/util/resample.ts (`areaDownscale`, ported exactly), its placement kept. Any other size:
   a building is scaled so its footprint's corners (left, bottom, right, found on its lowest
   opaque pixels, its lower edges followed at their own slope) land on the frame's diamond, its
   bottom corner on the anchor; when they are not found (posts, a pole), by its width. It is held
   for a redraw, "too tall", when more than 3 % of it would be cut above the frame, and "wrong
   footprint" when no wall rises from a side corner (a ground plate or a shadow under it: WALL_RISE),
   its diamond is off 2:1 (SLOPE_OFF), a corner lies more than 4 px off the diamond (fitted by its
   width: its front corner off the anchor) or more than 5 % of it would be cut at the sides, below or
   under the footprint's lower edges (FOOTPRINT_OFF, FOOTPRINT_CUT; less is a warning); both
   reasons when it is both. A canvas k times a building's frame whose diamond is not the frame's
   width at 1:k is a big canvas filled at will: fitted too (CANVAS_OFF). Anything else is the drawing
   alone fitted where the frame wants it: a zone frame into its current drawing's box, a floor,
   terrain cell or the backdrop in the middle, the rest with its base on the anchor's row.
5. Anchor: a building's bottom corner within 1 px of the anchor is accepted, further it is moved
   onto it; a floor or ground tile is centred on its diamond.
6. Clip what lies outside the frame or more than 1 px below a building's lower edges, and a front
   threshold piece's feet box; pad the top (a drawing shorter than its frame).
7. Alpha to 1 bit at 50 %, the colours to 64 at most (median cut, no dithering).
8. Pack into both banks (`public/environment-ink*/`): the zone's buildings supplement, its native
   frames, floors (a new name appended below the atlas's frames), terrain cells, the landmarks
   supplement; the kit and band strips into `public/sprites/` and `src/core/assets/briefArt.ts`.
   The zone lists its delivered frames (`delivered`); the vibrancy report marks it. New floor names:
   level 3's floor designs made again (scripts/venice/plan.py + write.py --floors-only).
9. Report: docs/art-brief/level3/IMPORT.md (imported as is, with fixes, too tall, wrong footprint, refused, waiting,
   each frame's palette, the floor designs, still missing by priority). `--dry-run` writes only
   the report.

It never repaints: every pixel kept is the artist's (moved, scaled, cut or reduced only; a flat
background cleared). `--root DIR` reads and writes DIR/public, DIR/src and DIR/docs instead of the
repository's (a copy). `--self-test` builds made-up deliveries (exact x4 drawings, a 1024 x 1024
soft-edged building with a gradient, a shifted anchor, drawings on white, on a painted checkerboard,
a JPEG, one on a busy ground, short and download names, a 2:3 canvas filled at will, a building too
tall, one a little off its diamond, one drawn on another footprint, a tall wall a tile off with a
shadow on white, a house on a ground plate, one at 30 degrees, one on another footprint and too tall,
an awning on posts on its own footprint and on another, a 1024 square for a 128 px frame, a whole strip, an unknown name, an empty PNG, a file that is not a PNG, then the essential
pitch frames), imports them into a copy of the banks, checks the result, checks it with the game's
own loader (scripts/art/check_import.mts, when npx is there) and that a second import changes
nothing.
"""

from __future__ import annotations

import argparse
import difflib
import hashlib
import importlib.util
import io
import json
import math
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from array import array
from dataclasses import dataclass, field
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
BRIEF = Path("docs/art-brief/level3")
BANKS = ("environment-ink", "environment-ink-vibrant")
REPORT_JSON = Path("docs/art-direction/vibrant-palette-report.json")
BRIEF_ART = Path("src/core/assets/briefArt.ts")
ALPHA_CUT = 128
MAX_COLORS = 64
GAP = 2
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
IMAGE_SUFFIXES = {".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".tif", ".tiff", ".psd", ".svg"}
UNREADABLE = {".psd", ".svg"}  # images Pillow does not flatten as drawn: export them as PNG
SKIPPED = re.compile(r"^(\.|__macosx|readme|thumbs\.db|desktop\.ini)", re.I)
X4_SUFFIX = re.compile(r"([_-]x4|@4x)$", re.I)
# A browser's or a file manager's additions to a downloaded name: "sanMarco (1)", "sanMarco copy 2".
COPY_SUFFIX = re.compile(r"(\s*\(\d+\)|\s*[-_ ]copy(\s*\d+)?)$", re.I)
SHORT_FLOOR = re.compile(r"^([a-z]+)_(\d+)_(\d+)$")   # quay_0_4 -> floorArt_quay_0_4
SHORT_TERRAIN = re.compile(r"^([a-z]+)_(\d+)$")        # shore_3 -> terrainEdge_shore_3
# A delivery with no transparent background (no pixel under 50 % alpha, or its border BG_SHARE
# opaque: a white or a painted checkerboard canvas, a JPEG): when its border is mostly (BG_MIN; a
# drawing may touch its frame's sides) one flat colour, or the two greys of a checkerboard (each
# colour within BG_TOLERANCE on every channel), the background is cleared from the border inwards;
# anything else is refused.
BG_TOLERANCE = 24
BG_SHARE = 0.9
BG_MIN = 0.6
BG_SECOND = 0.15  # a checkerboard's second grey covers this much of the border at least
TOO_TALL = 0.03  # a building whose fit loses more than this share of its pixels above the frame: redraw it
# A building drawn on another footprint than its kind's is held for a redraw ("Redraw: wrong
# footprint"), not imported squeezed or cut: when a corner of its footprint (found on its lowest
# opaque pixels, scaled to 1:1) lies more than FOOTPRINT_OFF px from the frame's diamond (a tile is
# 32 x 16: a footprint one tile longer on one side and shorter on the other puts it 18 px off), or
# when more than FOOTPRINT_CUT of its pixels would be cut at the frame's sides, below it or under
# the footprint's lower edges (a ground plate, a wing on another footprint). Below them the fix is
# reported as a warning: an image model's drawing is rarely exact to the pixel.
FOOTPRINT_OFF = 4.0
FOOTPRINT_CUT = 0.05
# The footprint read on a drawing's lowest pixels (judge_corners) is trusted only when it is one:
# a wall rises from each side corner, WALL_RISE of its kind's walls at least (WALL_RISE_MIN px at
# 1:1), within CORNER_IN px of it (a ground plate's or a shadow's corners have nothing over them: a
# blurred shadow's far corner stands about 11 px); and its two lower edges rise at 2:1, with their
# side corners no more than FOOTPRINT_OFF px off 2:1 at 1:1 and, on an edge SLOPE_SIDE px long at
# least at 1:1 (two tiles: on a shorter one a pixel is a slope of 0.06), within SLOPE_OFF (true
# isometric, 30 degrees, rises 0.58: a diamond at another angle tells neither the drawing's size
# nor its footprint; an image model's 0.53 comes in, with a warning). An edge is measured over
# SLOPE_SPAN columns at least (fewer are a staircase too short to read), followed at slopes within
# SLOPE_RANGE; two long edges that rise differently by more than SLOPE_OFF are not one projection:
# something is drawn under one side. Otherwise the drawing is held ("Redraw: wrong footprint"), and
# no height or footprint is worked out from those corners. A drawing whose corners are not found at
# all is fitted by its width, and held when its front corner (its lowest point) then lands more
# than FOOTPRINT_OFF off the anchor. A canvas exactly k times a building's frame whose footprint's
# diamond, read at 1:k, is more than CANVAS_OFF px narrower or wider than the frame is a big canvas
# filled at will (a 1024 square for a 128 x 128 frame), not a drawing at xk: it is fitted.
WALL_RISE = 0.5
WALL_RISE_MIN = 3
CORNER_IN = 3
SLOPE_OFF = 0.06
SLOPE_SIDE = 32
SLOPE_SPAN = 24
SLOPE_RANGE = (0.3, 0.8)
CANVAS_OFF = 8
BLACK = 16  # a "black" pixel: every channel at most this (the brief: outlines in the inks, never black)
# The exit thresholds' feet (tests/landmarkArt.test.ts): the passage under 45 % opaque in both
# pieces together, nothing in the front piece's feet box.
PASSAGE = (-4, -9, 4, 2)
FEET = (-3, -4, 3, 2)


# ---------------------------------------------------------------------------------------------
# Reduction by area: src/core/util/resample.ts `areaDownscale`, the same numbers.


def _spans(s: int, d: int) -> list[list[tuple[int, float]]]:
    out = []
    for k in range(d):
        if d >= s:
            out.append([(min(s - 1, math.floor(((k + 0.5) * s) / d)), 1.0)])
            continue
        a = (k * s) / d
        b = ((k + 1) * s) / d
        end = min(s, math.ceil(b))
        cell = []
        for i in range(math.floor(a), end):
            v = ((min(b, i + 1) - max(a, i)) * d) / s
            if v > 1e-9:
                cell.append((i, v))
        out.append(cell)
    return out


def _clamp8(v: float) -> int:
    """Uint8ClampedArray's conversion: clamped, rounded half to even."""
    if v != v or v <= 0:
        return 0
    if v >= 255:
        return 255
    return round(v)


def area_downscale(src: bytes, sw: int, sh: int, dw: int, dh: int) -> bytes:
    """An RGBA image reduced from sw x sh to dw x dh by area (enlarged: nearest), as resample.ts does."""
    H = _spans(sw, dw)
    V = _spans(sh, dh)
    across: list[array] = []
    for y in range(sh):
        row = y * sw * 4
        vals = []
        for cell in H:
            r = g = b = a = 0.0
            for i, w in cell:
                p = row + i * 4
                wa = w * src[p + 3]
                r += wa * src[p]
                g += wa * src[p + 1]
                b += wa * src[p + 2]
                a += wa
            vals += (r, g, b, a)
        across.append(array("f", vals))  # a Float32Array, as in the original
    out = bytearray(dw * dh * 4)
    for y, cell in enumerate(V):
        for x in range(dw):
            r = g = b = a = 0.0
            p = x * 4
            for j, w in cell:
                row = across[j]
                r += w * row[p]
                g += w * row[p + 1]
                b += w * row[p + 2]
                a += w * row[p + 3]
            o = (y * dw + x) * 4
            if a > 0:
                out[o] = _clamp8(r / a)
                out[o + 1] = _clamp8(g / a)
                out[o + 2] = _clamp8(b / a)
            out[o + 3] = _clamp8(a)
    return bytes(out)


def scale(image: Image.Image, w: int, h: int) -> Image.Image:
    if image.size == (w, h):
        return image.copy()
    return Image.frombytes("RGBA", (w, h), area_downscale(image.tobytes(), image.width, image.height, w, h))


# ---------------------------------------------------------------------------------------------
# A drawing's pixels.


def mask(image: Image.Image) -> Image.Image:
    return image.getchannel("A").point(lambda a: 255 if a >= ALPHA_CUT else 0)


def opaque_box(image: Image.Image):
    return mask(image).getbbox()


def opaque_count(image: Image.Image) -> int:
    return mask(image).histogram()[255]


def ring(image: Image.Image) -> list[tuple[int, int, int, int]]:
    """The pixels of the image's outermost row and column on each side."""
    w, h = image.size
    px = image.load()
    spots = {(x, y) for x in range(w) for y in (0, h - 1)} | {(x, y) for x in (0, w - 1) for y in range(h)}
    return [px[x, y] for x, y in sorted(spots)]


def near(a, b, tol: int = BG_TOLERANCE) -> bool:
    return abs(a[0] - b[0]) <= tol and abs(a[1] - b[1]) <= tol and abs(a[2] - b[2]) <= tol


def hexcolour(c) -> str:
    return "#%02x%02x%02x" % tuple(c[:3])


def grey(c) -> bool:
    return max(c[:3]) - min(c[:3]) <= BG_TOLERANCE


def background_colours(border: list) -> tuple[list, float]:
    """The border's main colour (and, when it is a grey that does not cover the border alone, the
    checkerboard's other grey), and the share of the border near them."""
    if not border:
        return [], 0.0
    counts: dict[tuple, int] = {}
    for p in border:
        counts[p[:3]] = counts.get(p[:3], 0) + 1
    ranked = sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))
    share = lambda picks: sum(n for c, n in counts.items() if any(near(c, b) for b in picks)) / len(border)
    picks = [ranked[0][0]]
    if share(picks) < BG_SHARE and grey(picks[0]):
        for c, _ in ranked:
            if not near(c, picks[0]) and grey(c) and share([c]) >= BG_SECOND:
                picks.append(c)
                break
    return picks, share(picks)


def clear_background(image: Image.Image, item: dict) -> tuple[Image.Image | None, str | None, str | None]:
    """A drawing delivered on a canvas instead of transparency: its background cleared from the border
    (flood fill over the border's one or two colours), or a reason to refuse it. Untouched when the
    drawing already stands on transparency, and for the terrain backdrop (it fills its square)."""
    if item["key"] == "terrainBackdrop":
        return image, None, None
    border = ring(image)
    alpha = image.getchannel("A")
    clear = sum(alpha.histogram()[:ALPHA_CUT])
    opaque_border = [p for p in border if p[3] >= ALPHA_CUT]
    if clear and len(opaque_border) < BG_SHARE * len(border):
        return image, None, None
    picks, share = background_colours(opaque_border)
    if share < BG_MIN:
        return None, None, ("no transparent background: deliver the drawing on transparency "
                            f"(its border is not one or two flat colours: {share:.0%} near {', '.join(hexcolour(c) for c in picks)})")
    # The pixels of a background colour, as a mask; those joined to the border (4-connected) go.
    w, h = image.size
    rgb = image.convert("RGB")
    is_bg = Image.new("L", (w, h), 0)
    for c in picks:
        bands = [band.point(lambda v, c=c[k]: 255 if abs(v - c) <= BG_TOLERANCE else 0) for k, band in enumerate(rgb.split())]
        both = ImageChops.multiply(ImageChops.multiply(bands[0], bands[1]), bands[2])
        is_bg = ImageChops.lighter(is_bg, both)
    is_bg = ImageChops.lighter(is_bg, alpha.point(lambda a: 255 if a < ALPHA_CUT else 0))  # clear pixels join it too
    framed = Image.new("L", (w + 2, h + 2), 255)
    framed.paste(is_bg, (1, 1))
    ImageDraw.floodfill(framed, (0, 0), 128, thresh=0)
    gone = framed.crop((1, 1, w + 1, h + 1)).point(lambda v: 255 if v == 128 else 0)
    removed = ImageChops.multiply(gone, alpha.point(lambda a: 255 if a >= ALPHA_CUT else 0)).histogram()[255]
    out = image.copy()
    out.putalpha(ImageChops.subtract(alpha, gone))
    return out, f"background removed: {removed} px ({', '.join(hexcolour(c) for c in picks)})", None


def cut_alpha(image: Image.Image) -> int:
    """Alpha to 0 / 255 at 50 % (transparent pixels' colour zeroed); returns how many were soft."""
    px = image.load()
    soft = 0
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = px[x, y]
            if a in (0, 255):
                if a == 0 and (r or g or b):
                    px[x, y] = (0, 0, 0, 0)
                continue
            soft += 1
            px[x, y] = (r, g, b, 255) if a >= ALPHA_CUT else (0, 0, 0, 0)
    return soft


def quantise(image: Image.Image) -> int:
    """At most MAX_COLORS opaque colours (median cut, no dithering); returns how many there were."""
    px = image.load()
    spots = [(x, y) for y in range(image.height) for x in range(image.width) if px[x, y][3]]
    colours = {px[x, y][:3] for x, y in spots}
    if len(colours) <= MAX_COLORS:
        return len(colours)
    strip = Image.new("RGB", (len(spots), 1))
    strip.putdata([px[x, y][:3] for x, y in spots])
    reduced = strip.quantize(MAX_COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").tobytes()
    for n, (x, y) in enumerate(spots):
        px[x, y] = (reduced[3 * n], reduced[3 * n + 1], reduced[3 * n + 2], 255)
    return len(colours)


def place(drawing: Image.Image, w: int, h: int, x: int, y: int) -> tuple[Image.Image, dict[str, int]]:
    """The drawing pasted at (x, y) on a transparent w x h frame; the opaque pixels lost on each side."""
    frame = Image.new("RGBA", (w, h))
    sx, sy = max(0, -x), max(0, -y)
    ex, ey = min(drawing.width, w - x), min(drawing.height, h - y)
    if ex > sx and ey > sy:
        frame.paste(drawing.crop((sx, sy, ex, ey)), (x + sx, y + sy))  # the pixels as they are
    lost = {"above": 0, "below": 0, "left": 0, "right": 0}
    m = mask(drawing).load()
    for j in range(drawing.height):
        for i in range(drawing.width):
            if not m[i, j]:
                continue
            fx, fy = x + i, y + j
            if fy < 0:
                lost["above"] += 1
            elif fy >= h:
                lost["below"] += 1
            elif fx < 0:
                lost["left"] += 1
            elif fx >= w:
                lost["right"] += 1
    return frame, lost


def clear_box(image: Image.Image, box) -> int:
    x0, y0, x1, y1 = box
    px = image.load()
    n = 0
    for y in range(max(0, y0), min(image.height, y1 + 1)):
        for x in range(max(0, x0), min(image.width, x1 + 1)):
            if px[x, y][3]:
                n += 1
                px[x, y] = (0, 0, 0, 0)
    return n


# ---------------------------------------------------------------------------------------------
# Buildings: the footprint's corners on a drawing.


def column_bottoms(m: Image.Image) -> list[int | None]:
    """For each column, the row under its lowest opaque pixel (None: an empty column)."""
    out = []
    for x in range(m.width):
        box = m.crop((x, 0, x + 1, m.height)).getbbox()
        out.append(box[3] if box else None)
    return out


@dataclass
class Corners:
    """A drawing's footprint as found on its lowest opaque pixels (continuous coordinates): its left,
    bottom (front) and right corners, each side corner on a 2:1 line from the bottom one (so their
    distance from the frame's diamond is the footprint's proportion alone), the slopes its two lower
    edges were measured at (rise per px across: 0.5 is 2:1), how many columns each was measured
    over, and its opaque box."""
    left: tuple[float, float]
    bottom: tuple[float, float]
    right: tuple[float, float]
    slopes: tuple[float, float]
    spans: tuple[int, int]
    box: tuple[int, int, int, int]


def footprint_corners(image: Image.Image) -> Corners | None:
    """The drawing's footprint corners, or None. From the lowest row's middle (the front corner) each
    lower edge is followed outward column by column while a column's lowest opaque pixel stays on the
    line fitted so far (2:1 at first, then the edge's own slope within SLOPE_RANGE: a diamond drawn
    at another angle is followed to its corners and its angle measured, not mistaken for another
    footprint); an edge ends where columns stop following it (the wall's vertical edge rises there)."""
    m = mask(image)
    box = m.getbbox()
    if not box:
        return None
    x0, y0, x1, y1 = box
    row = m.crop((0, y1 - 1, m.width, y1)).getbbox()
    xb, yb = (row[0] + row[2]) / 2, y1
    bottoms = column_bottoms(m)
    unit = max(1.0, (x1 - x0) / 64)
    tol = max(2.5, 1.5 * unit)
    patience = max(3, int(2 * unit))

    def walk(step):
        last, misses, x = None, 0, int(math.floor(xb)) if step < 0 else int(math.ceil(xb)) - 1
        slope, sxy, sxx, seen = 0.5, 0.0, 0.0, []
        while 0 <= x < m.width:
            bottom = bottoms[x]
            d = abs((x + 0.5) - xb)
            if bottom is not None and abs(bottom - (yb - slope * d)) <= tol:
                last, misses = x, 0
                seen.append((d, yb - bottom))
                sxy, sxx = sxy + d * (yb - bottom), sxx + d * d
                if d >= 4 * unit:  # the edge's own slope, once there is enough of it to read
                    slope = min(SLOPE_RANGE[1], max(SLOPE_RANGE[0], sxy / sxx))
            else:
                misses += 1
                if misses > patience:
                    break
            x += step
        return last, edge_slope(seen), len(seen)

    (left, sl, nl), (right, sr, nr) = walk(-1), walk(1)
    if left is None or right is None:
        return None
    xl, xr = left, right + 1
    return Corners((xl, yb - (xb - xl) / 2), (xb, yb), (xr, yb - (xr - xb) / 2), (sl, sr), (nl, nr), box)


def edge_slope(seen: list[tuple[float, float]]) -> float:
    """A lower edge's slope: least squares (with an intercept, so a blunt front corner does not bend
    it) over its outer four fifths."""
    if not seen:
        return 0.5
    far = max(d for d, _ in seen)
    pts = [(d, r) for d, r in seen if d >= 0.2 * far] or seen
    n = len(pts)
    md, mr = sum(d for d, _ in pts) / n, sum(r for _, r in pts) / n
    var = sum((d - md) ** 2 for d, _ in pts)
    return sum((d - md) * (r - mr) for d, r in pts) / var if var else 0.5


def wall_rise(m: Image.Image, x_from: int, x_to: int) -> int:
    """The tallest opaque run up from the lowest opaque pixel of the columns x_from..x_to - 1."""
    px = m.load()
    best = 0
    for x in range(max(0, x_from), min(m.width, x_to)):
        y = next((y for y in range(m.height - 1, -1, -1) if px[x, y]), None)
        run = 0
        while y is not None and y >= 0 and px[x, y]:
            run, y = run + 1, y - 1
        best = max(best, run)
    return best


@dataclass
class Fit:
    """How a building's drawing met its frame (wrong_footprint() judges it): its footprint corners'
    distance from the diamond (px at 1:1, by corner; fitted by its width: its front corner's from the
    anchor), the shape it was drawn on (a x b, when found), its lower edges' slopes when off 2:1
    (`angle`; `lopsided` when its two long edges rise differently: something under one side), the
    corners with no wall rising from them (`bare`: px at 1:1, a ground plate or a shadow), the
    opaque pixels it had at 1:1 and those cut at the frame's sides or below it."""
    total: int = 0
    off: dict[str, float] = field(default_factory=dict)
    drawn: tuple[int, int] | None = None
    cut: dict[str, int] = field(default_factory=dict)
    corners: bool = True
    angle: tuple[float, float] | None = None
    lopsided: bool = False
    bare: dict[str, float] = field(default_factory=dict)


def judge_corners(image: Image.Image, found: Corners, item: dict, s: float, fit: Fit, fixes: list[str]) -> None:
    """What the corners found on a drawing (at s px of the frame a px of it) say: whether a wall rises
    from each side corner (WALL_RISE: a ground plate's or a shadow's corners have none), whether its
    lower edges are at 2:1 (an edge read over SLOPE_SPAN columns at least: its side corner within
    FOOTPRINT_OFF of 2:1 at 1:1 and, SLOPE_SIDE px long or more, its slope within SLOPE_OFF), and how
    far each side corner is from the frame's diamond at 1:1 (the footprint's proportion: the bottom
    corner's place between them)."""
    a, b = item["footprint"]
    (xl, _), (xb, _), (xr, _) = found.left, found.bottom, found.right
    m = mask(image)
    inside = max(1, round(CORNER_IN / s))
    need = max(WALL_RISE_MIN, WALL_RISE * item["wall"])
    for name, cols in (("left corner", (int(xl), int(xl) + inside)), ("right corner", (int(xr) - inside, int(xr)))):
        rise = wall_rise(m, *cols) * s
        if rise < need:
            fit.bare[name] = rise
    sl, sr = found.slopes
    sides = (s * (xb - xl), s * (xr - xb))  # each lower edge's length across, at 1:1
    read = [(abs(v - 0.5), side) for v, n, side in zip(found.slopes, found.spans, sides) if n >= SLOPE_SPAN]
    miss = max((t * side for t, side in read), default=0.0)  # a side corner's distance from 2:1, at 1:1
    tilt = max((t for t, side in read if side >= SLOPE_SIDE), default=0.0)
    if tilt > SLOPE_OFF or miss > FOOTPRINT_OFF:
        fit.angle = (sl, sr)
        fit.lopsided = all(n >= SLOPE_SPAN and side >= SLOPE_SIDE for n, side in zip(found.spans, sides)) and abs(sl - sr) > SLOPE_OFF
    elif miss > 1.5:  # a pixel is not reported
        fixes.append(f"its lower edges rise {sl:.2f} and {sr:.2f} px per px across (2:1 is 0.50): its side corners up to {miss:.1f} px off 2:1")
    el, er = 16 * a - sides[0], 16 * b - sides[1]
    for name, e in (("left corner", el), ("right corner", er)):
        off = math.hypot(e, e / 2)
        fit.off[name] = off
        if off > 1:
            fixes.append(f"its {name} is {off:.1f} px off the diamond (the drawing's footprint is not {a} x {b} as drawn)")
    drawn_a = min(a + b - 1, max(1, round((xb - xl) / (xr - xl) * (a + b))))
    fit.drawn = (drawn_a, a + b - drawn_a)


def fit_building(image: Image.Image, item: dict, fixes: list[str], fit: Fit) -> tuple[Image.Image, str | None]:
    """A delivery of another size: scaled so its footprint's corners land on the frame's diamond (or,
    when they are not found, by its width: its front corner, its lowest point, then judged against
    the anchor). With it, a reason to hold it for a redraw when that cuts more than TOO_TALL of it
    above the frame (a roof clipped is not a fix: the drawing's proportions are not the frame's);
    bring() gives it with wrong_footprint()'s, when there is one. `fit` gets what wrong_footprint()
    judges."""
    w, h = item["size"]
    a, b = item["footprint"]
    found = footprint_corners(image)
    box = opaque_box(image)
    x0, y0, x1, y1 = box
    if found and (found.right[0] - found.left[0]) >= 0.6 * (x1 - x0):
        xl, xr = found.left[0], found.right[0]
        xb, yb = found.bottom
        s = w / (xr - xl)
        dx, dy = 16 * a - xb * s, h - yb * s
        how = "by its footprint's corners"
        judge_corners(image, found, item, s, fit, fixes)
    else:
        s = w / (x1 - x0)
        dx, dy = -x0 * s, h - y1 * s
        how = "by its width (its footprint's corners not found: check the drawing against the page)"
        fit.corners = False
        row = mask(image).crop((0, y1 - 1, image.width, y1)).getbbox()
        front = ((row[0] + row[2]) / 2 - x0) * s  # its lowest point, the front corner, where the width puts it
        fit.off["front corner"] = abs(front - 16 * a)
        if fit.off["front corner"] > 1:
            fixes.append(f"its front corner (its lowest point) is {fit.off['front corner']:.1f} px off the anchor (fitted by its width)")
    crop = image.crop(box)
    sw, sh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
    scaled = scale(crop, sw, sh)
    fixes.append(f"scaled from {image.width} x {image.height} {how}, x{s:.3f}")
    frame, lost = place(scaled, w, h, round(x0 * s + dx), round(y0 * s + dy))
    total = opaque_count(scaled)
    fit.total = total
    fit.cut.update({k: v for k, v in lost.items() if k != "above" and v})
    if lost["above"] > TOO_TALL * total:
        top = h - round(y0 * s + dy)  # how tall it stands over the frame's foot, at 1:1
        return frame, (f"too tall for its footprint: fitted by {how.split(' (')[0].removeprefix('by ')}, it stands {top} px over the frame's foot where "
                       f"the frame has {h} px, and {lost['above']} px ({lost['above'] / total:.0%}) of it would be cut above the frame. Redraw it at most "
                       f"{h} px tall over its {w} px width at 1:1 ({4 * w} x {4 * h} at x4: height / width {h / w:.2f}, this drawing {top / w:.2f}): "
                       f"walls {item['wall']} px and roof {item['roof']} px over the footprint's diamond (its page)")
    report_lost(lost, fixes)
    box = opaque_box(frame)
    if box and box[1] > 0:
        fixes.append(f"padded: {box[1]} empty rows over it (the drawing is lower than its frame's {item['height']} px)")
    return frame, None


def anchor_building(frame: Image.Image, item: dict, fixes: list[str], fit: Fit) -> Image.Image:
    """A drawing at the frame's size: its bottom corner within 1 px of the anchor, or moved onto it."""
    w, h = item["size"]
    a = item["footprint"][0]
    m = mask(frame)
    box = m.getbbox()
    row = m.crop((0, box[3] - 1, w, box[3])).getbbox()
    xb, yb = (row[0] + row[2]) / 2, box[3]
    dx, dy = round(16 * a - xb), h - yb
    if abs(16 * a - xb) <= 1 and dy <= 1:
        return frame
    moved, lost = place(frame, w, h, dx, dy)
    fixes.append(f"anchor: its bottom corner was at ({xb:g}, {yb}), moved by ({dx}, {dy}) onto ({16 * a}, {h})")
    report_lost(lost, fixes)
    fit.cut.update({k: v for k, v in lost.items() if v})
    return moved


def wrong_footprint(item: dict, fit: Fit) -> str | None:
    """Why a building's drawing is held for a redraw on its own footprint, with the footprint to draw;
    None when it is not. In order, each one hiding the next (what follows it cannot be read from it):
    a side corner with no wall rising from it (a ground plate or a shadow under the drawing:
    WALL_RISE), its diamond drawn off 2:1 (SLOPE_OFF), then a corner more than FOOTPRINT_OFF off the
    frame's diamond (fitted by its width: its front corner off the anchor) and more than
    FOOTPRINT_CUT of it cut where the footprint ends."""
    w, h = item["size"]
    a, b = item["footprint"]
    if fit.bare:
        need = max(WALL_RISE_MIN, WALL_RISE * item["wall"])
        what = (" and ".join(f"its {k} ({v:.0f} px)" for k, v in fit.bare.items()))
        head = (f"drawn on a ground plate or with a shadow under it: no wall rises from {what} at 1:1, where its walls rise {item['wall']} px "
                f"(at least {need:g} asked), so the corners found on its lowest pixels are not its walls'")
    elif fit.angle and fit.lopsided:
        head = (f"its two lower edges rise {fit.angle[0]:.2f} and {fit.angle[1]:.2f} px per px across, where a 2:1 diamond's both rise 0.50: "
                "they are not one projection, so one of them is not its footprint's (a shadow or a ground plate drawn under that side?), and "
                "its size and footprint cannot be read from them")
    elif fit.angle:
        head = (f"its footprint's diamond is drawn off the game's 2:1 angle: its lower edges rise {fit.angle[0]:.2f} and {fit.angle[1]:.2f} px per px "
                f"across, where the game's rise 0.50 (more than {SLOPE_OFF:g} off, or a side corner more than {FOOTPRINT_OFF:g} px off 2:1 at "
                "1:1), so its size and footprint cannot be read from it. Draw the diamond at 2:1, each lower edge rising 1 px for 2 px across")
    else:
        why = []
        off = {k: v for k, v in fit.off.items() if v > FOOTPRINT_OFF}
        if off and not fit.corners:
            why.append(f"its footprint's corners were not found on its lowest pixels (a shadow or a ground plate under it, or posts?), and fitted by "
                       f"its width its front corner (its lowest point) lands {off['front corner']:.1f} px off the anchor (more than {FOOTPRINT_OFF:g})")
        elif off:
            drawn = f", as drawn about {fit.drawn[0]} x {fit.drawn[1]}" if fit.drawn and fit.drawn != (a, b) else ""
            why.append(" and ".join(f"its {k} {v:.1f} px" for k, v in off.items()) + f" off the frame's diamond (more than {FOOTPRINT_OFF:g}{drawn})")
        cut = sum(fit.cut.values())
        if fit.total and cut > FOOTPRINT_CUT * fit.total:
            where = ", ".join(f"{v} px {k}" for k, v in fit.cut.items() if v)
            why.append(f"{cut} px of its {fit.total} ({cut / fit.total:.0%}, more than {FOOTPRINT_CUT:.0%}) cut where the footprint ends: {where}"
                       + ("; its footprint's corners not found, fitted by its width" if not fit.corners and not off else ""))
        if not why:
            return None
        head = f"drawn on another footprint than its {a} x {b}: " + "; ".join(why)
    return (head + f". Redraw it on a {a} x {b} footprint: at 1:1 the footprint's diamond is {w} px wide on the frame's foot, its bottom corner "
            f"{16 * a} px from the left, its left corner {8 * a} px and its right corner {8 * b} px above the bottom ({4 * w} x {4 * h} at x4, the "
            "diamond as on its page), walls rising from its corners, nothing drawn below its two lower edges (no ground plate, no shadow)")


def clip_below_footprint(frame: Image.Image, item: dict) -> int:
    """Clears what lies more than 1 px below the footprint's two lower edges."""
    w, h = item["size"]
    a = item["footprint"][0]
    px = frame.load()
    n = 0
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and y >= h - abs(x + 0.5 - 16 * a) / 2 + 1:
                px[x, y] = (0, 0, 0, 0)
                n += 1
    return n


def report_lost(lost: dict[str, int], fixes: list[str]) -> None:
    sides = {k: v for k, v in lost.items() if v}
    if sides:
        fixes.append("clipped outside the frame: " + ", ".join(f"{v} px {k}" for k, v in sides.items()))


# ---------------------------------------------------------------------------------------------
# A delivery brought to its frame.


@dataclass
class Imported:
    key: str
    item: dict
    image: Image.Image
    fixes: list[str] = field(default_factory=list)
    source: str = ""


def exact_factor(image: Image.Image, w: int, h: int) -> int | None:
    if image.width % w == 0 and image.height % h == 0 and image.width // w == image.height // h:
        return image.width // w
    return None


def ground_tile(item: dict) -> bool:
    w, h = item["size"]
    return item["group"] in ("floor", "zone frame") and [w, *item["anchor"]] == [32, 16, h - 16]


class TooTall(str):
    """bring()'s answer for a building drawn too tall for its frame: held for a redraw (IMPORT.md)."""


class WrongFootprint(str):
    """bring()'s answer for a building drawn on another footprint than its kind's: held for a redraw (IMPORT.md)."""


def fit_thing(image: Image.Image, item: dict, fixes: list[str], current: Image.Image | None) -> Image.Image:
    """A delivery of another size that is not a building: the drawing alone (its canvas dropped, so
    a square or 2:3 canvas filled at will does not move it) scaled to fit where the frame wants it:
    a floor, terrain cell or the backdrop in the middle of its frame; a zone frame into the box its
    current drawing fills (the game's placement of it); a ground frame on the frame's foot; anything
    else on its anchor's row, centred on the anchor (a frame anchored at its top-left: in its middle)."""
    w, h = item["size"]
    ax, ay = item["anchor"]
    box = opaque_box(image)
    crop = image.crop(box)
    middle = False
    if item["key"] == "terrainBackdrop" or item["group"] in ("floor", "terrain"):
        room, middle, where = (0, 0, w, h), True, "in the middle of its frame"
    elif current is not None and opaque_box(current):
        room = opaque_box(current)
        where = f"in the box its current drawing fills ({room[2] - room[0]} x {room[3] - room[1]} at ({room[0]}, {room[1]}))"
    elif ground_tile(item):
        room, where = (0, 0, w, h), "on the frame's foot"
    elif ay > 0:
        room, where = (0, 0, w, min(h, ay + 1)), f"its base on the anchor's row ({min(h, ay + 1) - 1})"
    else:
        room, middle, where = (0, 0, w, h), True, "in the middle of its frame"
    rw, rh = room[2] - room[0], room[3] - room[1]
    s = min(rw / crop.width, rh / crop.height)
    sw, sh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
    fitted = scale(crop, sw, sh)
    boxed = current is not None and opaque_box(current) is not None and not middle
    if middle or boxed:
        x = room[0] + (rw - sw) // 2
    else:
        x = min(max(0, ax - sw // 2), w - sw)
    y = room[1] + (rh - sh) // 2 if middle else room[3] - sh
    frame, _ = place(fitted, w, h, x, y)
    fixes.append(f"fitted from {image.width} x {image.height} (not x4): its drawing ({crop.width} x {crop.height}) scaled x{s:.3f} to {sw} x {sh} "
                 f"at ({x}, {y}), {where}; check it against its page")
    return frame


def bring(image: Image.Image, item: dict, current: Image.Image | None = None) -> tuple[Image.Image | None, list[str], str | None]:
    """The delivery at its 1:1 frame, the fixes made; or a reason to refuse it (a `TooTall` or a
    `WrongFootprint`: to hold it for a redraw). `current`: the frame the zone atlas has now (a zone
    frame's), for a fit."""
    w, h = item["size"]
    fixes: list[str] = []
    image = image.convert("RGBA")
    image, cleared, why = clear_background(image, item)
    if why:
        return None, fixes, why
    if cleared:
        fixes.append(cleared)
    if not opaque_box(image):
        return None, fixes, "nothing opaque (alpha under 50 % everywhere)" + (" once its background was removed" if cleared else "")
    k = exact_factor(image, w, h)
    fit = Fit()
    tall = None
    if k and item["group"] == "building":
        found = footprint_corners(image)
        if found and (found.right[0] - found.left[0]) >= 0.6 * (found.box[2] - found.box[0]) and abs((found.right[0] - found.left[0]) / k - w) > CANVAS_OFF:
            fixes.append(f"a canvas x{k} ({image.width} x {image.height}), but its footprint's diamond is {(found.right[0] - found.left[0]) / k:.0f} px wide "
                         f"at 1:{k}, not {w}: a canvas filled at will, fitted")
            k = None
    if k:
        frame = scale(image, w, h)
        fit.total = opaque_count(frame)
        if k != 4:
            fixes.append(f"drawn at x{k} ({image.width} x {image.height}), reduced to {w} x {h} (x4 asked)")
        if item["group"] == "building":
            found = footprint_corners(image)
            if found and (found.right[0] - found.left[0]) >= 0.6 * (found.box[2] - found.box[0]):
                judge_corners(image, found, item, 1 / k, fit, fixes)
    elif item["group"] == "building":
        frame, tall = fit_building(image, item, fixes, fit)
    else:
        frame = fit_thing(image, item, fixes, current)
    if fit.bare or fit.angle:  # the corners found are not the footprint's: nothing more is read from them
        return None, fixes, WrongFootprint(wrong_footprint(item, fit))
    soft = cut_alpha(frame)
    if soft:
        fixes.append(f"soft edges cut at 50 % alpha: {soft} px")
    if item["group"] == "building":
        if k:
            frame = anchor_building(frame, item, fixes, fit)
        n = clip_below_footprint(frame, item)
        if n:
            fixes.append(f"clipped {n} px below the footprint's lower edges (the stage's ground)")
            fit.cut["under the footprint's lower edges"] = n
        wrong = wrong_footprint(item, fit)
        if wrong:
            return None, fixes, WrongFootprint(wrong + (f". It is also {tall}" if tall else ""))
        if tall:
            return None, fixes, TooTall(tall)
    elif ground_tile(item) and k:
        box = opaque_box(frame)
        if box and box[2] - box[0] >= w - 2 and box[3] - box[1] >= 14:
            ax, ay = item["anchor"]
            dx = round(ax - (box[0] + box[2]) / 2)
            dy = round(ay + 8 - (box[1] + box[3]) / 2)
            if abs(dx) > 1 or abs(dy) > 1:
                frame, lost = place(frame, w, h, dx, dy)
                fixes.append(f"anchor: the tile moved by ({dx}, {dy}) onto its diamond")
                report_lost(lost, fixes)
    if item["group"] == "landmark" and item["key"].endswith("_front"):
        ax, ay = item["anchor"]
        n = clear_box(frame, (ax + FEET[0], ay + FEET[1], ax + FEET[2], ay + FEET[3]))
        if n:
            fixes.append(f"the feet's box cleared: {n} px (the front piece leaves his feet visible)")
    if not opaque_box(frame):
        return None, fixes, "nothing left in the frame once placed"
    colours = quantise(frame)
    if colours > MAX_COLORS:
        fixes.append(f"colours reduced from {colours} to {MAX_COLORS}")
    return frame, fixes, None


def passage(back: Image.Image | None, front: Image.Image | None, item: dict) -> tuple[int, int]:
    ax, ay = item["anchor"]
    opaque = samples = 0
    for y in range(ay + PASSAGE[1], ay + PASSAGE[3] + 1):
        for x in range(ax + PASSAGE[0], ax + PASSAGE[2] + 1):
            samples += 1
            if any(im is not None and im.getpixel((x, y))[3] for im in (back, front)):
                opaque += 1
    return opaque, samples


# ---------------------------------------------------------------------------------------------
# The delivery's files.


@dataclass
class Delivered:
    name: str
    data: bytes


def open_image(f: "Delivered") -> tuple[Image.Image | None, str | None, str | None]:
    """A delivered file as RGBA, a note when it was not a PNG (converted), or why it cannot be read."""
    suffix = Path(f.name).suffix.lower()
    is_png = f.data.startswith(PNG_SIGNATURE)
    if not is_png and suffix in UNREADABLE:
        return None, None, f"not a PNG (a {suffix} file): export the drawing as PNG"
    try:
        with Image.open(io.BytesIO(f.data)) as im:
            im.load()
            kind = im.format or "?"
            image = im.convert("RGBA")
    except Exception as error:  # a damaged file, or not an image
        what = "not a PNG that can be read" if suffix == ".png" else f"not an image that can be read (a {suffix} file)"
        return None, None, f"{what} ({error})"
    return image, None if is_png else f"converted from {kind} to PNG (a PNG on transparency is asked)", None


def palette_line(frame: Image.Image, palette: list[tuple[int, int, int]]) -> str:
    """What a frame is drawn with: its colours, the share near the brief's vibrant ramps and inks, black pixels."""
    raw = frame.tobytes()
    opaque = [raw[i:i + 3] for i in range(0, len(raw), 4) if raw[i + 3]]
    if not opaque:
        return "empty"
    colours = set(opaque)
    near_brief = sum(1 for c in opaque if any(near(c, q) for q in palette))
    black = sum(1 for c in opaque if max(c) <= BLACK)
    counts: dict[bytes, int] = {}
    for c in opaque:
        if not any(near(c, q) for q in palette):
            counts[c] = counts.get(c, 0) + 1
    off = sorted(counts, key=lambda c: (-counts[c], c))[:3]
    line = f"{len(colours)} colour{'s' if len(colours) != 1 else ''}; {near_brief / len(opaque):.0%} near the brief's palette"
    line += f"; {black} black px (outlines in the inks, never black)" if black else "; no black"
    if off:
        line += "; most used off the palette: " + ", ".join(hexcolour(c) for c in off)
    return line


def brief_palette(catalogue: dict) -> list[tuple[int, int, int]]:
    p = catalogue.get("palette", {})
    out = []
    for cols in list(p.get("vibrant", {}).values()) + [p.get("inks", [])]:
        for c in [cols] if isinstance(cols, str) else cols:
            c = c.lstrip("#")
            out.append(tuple(int(c[k:k + 2], 16) for k in (0, 2, 4)))
    return out


def split_strip(image: Image.Image, items: list[dict]) -> tuple[list[tuple[dict, Image.Image]], str | None]:
    """A whole band strip delivered as one PNG: its frames side by side, cut into one image a frame."""
    w, h = items[0]["size"]
    n = len(items)
    W, H = image.size
    if abs(W / H - n * w / h) > 0.03 * n * w / h:
        return [], (f"a whole strip is its {n} frames side by side, {n * w * 4} x {h * 4} at x4 ({w * 4} x {h * 4} a frame); "
                    f"this is {W} x {H}: deliver the frames as {items[0]['strip']}_0.png ... or the strip at that size")
    return [(e, image.crop((round(i * W / n), 0, round((i + 1) * W / n), H))) for i, e in enumerate(items)], None


def read_delivery(path: Path) -> tuple[list[Delivered], list[str]]:
    files: list[Delivered] = []
    ignored: list[str] = []
    if path.is_file() and zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as z:
            for info in sorted(z.infolist(), key=lambda i: i.filename):
                name = Path(info.filename).name
                if info.is_dir() or "__MACOSX" in info.filename or SKIPPED.match(name):
                    continue
                files.append(Delivered(info.filename, z.read(info)))
    elif path.is_dir():
        for file in sorted(path.rglob("*")):
            if file.is_file() and not SKIPPED.match(file.name) and not any(SKIPPED.match(p) for p in file.relative_to(path).parts[:-1]):
                files.append(Delivered(str(file.relative_to(path)), file.read_bytes()))
    else:
        raise SystemExit(f"no delivery at {path} (a folder or a zip of PNGs)")
    kept = []
    for f in files:
        suffix = Path(f.name).suffix.lower()
        if suffix == ".png" or suffix in IMAGE_SUFFIXES:
            kept.append(f)
        else:
            ignored.append(f.name)
    return kept, ignored


def stem_of(name: str) -> str:
    """The file's name as the artist meant it: no folder, no image extension (doubled ones too:
    "sanMarco.png.png"), no download copy mark ("sanMarco (1)", "sanMarco copy"), no "_x4"."""
    stem = Path(name).name.strip()
    while Path(stem).suffix.lower() in IMAGE_SUFFIXES | {".png"}:
        stem = stem[: -len(Path(stem).suffix)].strip()
    for _ in range(2):
        stem = X4_SUFFIX.sub("", COPY_SUFFIX.sub("", stem).strip()).strip()
    return stem


def match(name: str, index: dict[str, dict], strips: dict[str, list[dict]] | None = None) -> str:
    """The catalogue key (or a band strip's name) a file stands for, matched without case: its exact
    key; a short name the brief's sheets once printed (`quay_0_4`: floorArt_quay_0_4, `shore_3`:
    terrainEdge_shore_3) when it names one key only; else the stem as it is (refused, unknown)."""
    stem = stem_of(name).lower()
    if stem in index:
        return index[stem]["key"]
    if strips and stem in strips:
        return strips[stem][0]["strip"]
    found = []
    if SHORT_FLOOR.match(stem):
        found.append("floorart_" + stem)
    if SHORT_TERRAIN.match(stem):
        found.append("terrainedge_" + stem)
    found = [f for f in found if f in index]
    return index[found[0]]["key"] if len(found) == 1 else stem


# ---------------------------------------------------------------------------------------------
# The banks, the strips, the report.


def load_manifest(path: Path):
    raw = path.read_bytes().decode("utf-8")
    newline = "\r\n" if "\r\n" in raw else "\n"
    data = json.loads(raw)
    return data, newline, dump_manifest(data, newline) == raw


def dump_manifest(data: dict, newline: str) -> str:
    return (json.dumps(data, indent=2, ensure_ascii=False) + "\n").replace("\n", newline)


def shelf_pack(sizes: list[tuple[str, int, int]], width: int) -> tuple[dict[str, tuple[int, int]], int, int]:
    """Rows of frames, the tallest first: name -> (x, y); the atlas's width and height."""
    order = sorted(sizes, key=lambda s: (-s[2], s[0]))
    pos: dict[str, tuple[int, int]] = {}
    x = y = row_h = 0
    used_w = 0
    for name, w, h in order:
        if x and x + w > width:
            x, y, row_h = 0, y + row_h + GAP, 0
        pos[name] = (x, y)
        x += w + GAP
        row_h = max(row_h, h)
        used_w = max(used_w, x - GAP)
    return pos, max(1, used_w), max(1, y + row_h)


def frames_of(atlas: Path, frames: dict) -> dict[str, Image.Image]:
    if not atlas.is_file() or not frames:
        return {}
    with Image.open(atlas) as im:
        im = im.convert("RGBA")
        return {name: im.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])) for name, f in frames.items()}


def save_png(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.convert("RGBA").save(path, optimize=True)


def read_brief_strips(path: Path) -> dict[str, str]:
    if not path.is_file():
        return {}
    return dict(re.findall(r"^ {2}([a-zA-Z][a-zA-Z0-9]*): '([^'\n]+)',$", path.read_text(encoding="utf-8"), re.M))


BRIEF_ART_HEAD = """/**
 * The sprite strips the art brief has delivered (docs/art-brief/: a drawing per key, imported by
 * scripts/art/import_brief.py, which writes this list; never edit it by hand): sprite key -> its
 * strip in public/ (each variant w x h, side by side, as the manifest's `file`). A sprite listed
 * here loads its strip (core/assets/manifest.ts, `brief`); one not listed keeps its drawing in
 * code, and the game never asks for a file the delivery has not brought.
 */
"""


def write_brief_strips(path: Path, strips: dict[str, str]) -> None:
    text = path.read_text(encoding="utf-8") if path.is_file() else BRIEF_ART_HEAD
    head = text[: text.index("export const BRIEF_STRIPS")] if "export const BRIEF_STRIPS" in text else BRIEF_ART_HEAD
    lines = ["  // import_brief.py: the delivered strips, one per line" + ("." if strips else " (none yet).")]
    lines += [f"  {key}: '{file}'," for key, file in sorted(strips.items())]
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(head + "export const BRIEF_STRIPS: Readonly<Record<string, string>> = {\n" + "\n".join(lines) + "\n};\n", encoding="utf-8", newline="\n")


def recolor_module():
    spec = importlib.util.spec_from_file_location("recolor_environment_atlases", ROOT / "scripts" / "recolor_environment_atlases.py")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module  # its dataclasses look themselves up there
    spec.loader.exec_module(module)
    return module


@dataclass
class Run:
    imported: list[Imported] = field(default_factory=list)
    refused: list[tuple[str, str]] = field(default_factory=list)
    ignored: list[str] = field(default_factory=list)
    waiting: list[tuple[str, str]] = field(default_factory=list)
    written: list[str] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)
    missing: dict[str, list[str]] = field(default_factory=dict)
    too_tall: list[tuple[str, str, str]] = field(default_factory=list)
    wrong_footprint: list[tuple[str, str, str]] = field(default_factory=list)
    palette: dict[str, str] = field(default_factory=dict)
    new_floors: list[str] = field(default_factory=list)
    floors: str = ""


def import_delivery(delivery: Path, root: Path, catalogue_path: Path, report: Path, dry_run: bool) -> Run:
    catalogue = json.loads(catalogue_path.read_text(encoding="utf-8"))
    items = catalogue["items"]
    index = {e["key"].lower(): e for e in items}
    run = Run()
    files, run.ignored = read_delivery(delivery)

    strips: dict[str, list[dict]] = {}
    for e in items:
        if e.get("strip"):
            strips.setdefault(e["strip"].lower(), []).append(e)
    for frames in strips.values():
        frames.sort(key=lambda e: e["frame"])
    palette = brief_palette(catalogue)
    zone_id = catalogue["zone"]
    paths = {bank: root / "public" / bank for bank in BANKS}
    first = json.loads((paths[BANKS[0]] / "manifest.json").read_text(encoding="utf-8"))["zones"][zone_id]
    current = frames_of(paths[BANKS[0]] / first["image"], first["frames"])

    # 1-6: every file to its frame (or refused, or held for a redraw).
    seen: dict[str, str] = {}
    for f in files:
        key = match(f.name, index, strips)
        if key.lower() in strips:  # a whole band strip in one PNG
            image, converted, why = open_image(f)
            pieces, why = split_strip(image, strips[key.lower()]) if image is not None else ([], why)
            if why:
                run.refused.append((f.name, why))
                continue
            sources = [(e, piece, f"{f.name} (frame {e['frame']})", converted) for e, piece in pieces]
        else:
            item = index.get(key.lower())
            if item is None:
                close = difflib.get_close_matches(key.lower(), list(index), n=3, cutoff=0.6)
                hint = f" (nearest: {', '.join(index[c]['key'] for c in close)})" if close else ""
                run.refused.append((f.name, f"unknown name: not a key of the catalogue{hint}"))
                continue
            if item["target"] == "other":
                run.refused.append((f.name, f"'{key}' belongs to another brief: {item['depicts']}"))
                continue
            image, converted, why = open_image(f)
            if why:
                run.refused.append((f.name, why))
                continue
            sources = [(item, image, f.name, converted)]
        for item, image, source, converted in sources:
            key = item["key"]
            if key in seen:
                run.refused.append((source, f"'{key}' delivered twice: {seen[key]} is used"))
                continue
            frame, fixes, why = bring(image, item, current.get(key) if item["target"] == "zone" else None)
            if converted:
                fixes.insert(0, converted)
            if isinstance(why, TooTall):
                run.too_tall.append((source, key, str(why)))
                continue
            if isinstance(why, WrongFootprint):
                run.wrong_footprint.append((source, key, str(why)))
                continue
            if why:
                run.refused.append((source, why))
                continue
            seen[key] = source
            run.imported.append(Imported(key, item, frame, fixes, source))
            run.palette[key] = palette_line(frame, palette)

    manifests = {}
    for bank in BANKS:
        path = paths[bank] / "manifest.json"
        data, newline, exact = load_manifest(path)
        if not exact:
            run.notes.append(f"{bank}/manifest.json does not round-trip exactly: its formatting changes on write")
        manifests[bank] = (data, newline)
    zones = [manifests[b][0]["zones"][zone_id] for b in BANKS]
    if zones[0]["frames"] != zones[1]["frames"] or zones[0].get("delivered") != zones[1].get("delivered"):
        raise SystemExit(f"the banks' {zone_id} frames differ: import refused (they must be identical)")
    zone = zones[0]
    by_target: dict[str, list[Imported]] = {}
    for imp in run.imported:
        by_target.setdefault(imp.item["target"], []).append(imp)

    # Exit thresholds: the passage stays open, with the pair's other piece (delivered or in the atlas).
    old_landmarks = manifests[BANKS[0]][0].get("landmarks")
    landmark_art = frames_of(paths[BANKS[0]] / old_landmarks["image"], old_landmarks["frames"]) if old_landmarks else {}
    pieces = {imp.key: imp for imp in by_target.get("landmarks", [])}
    for imp in list(pieces.values()):
        stem = imp.key.rsplit("_", 1)[0]
        back = pieces[stem + "_back"].image if stem + "_back" in pieces else landmark_art.get(stem + "_back")
        front = pieces[stem + "_front"].image if stem + "_front" in pieces else landmark_art.get(stem + "_front")
        opaque, samples = passage(back, front, imp.item)
        if opaque >= samples * 0.45:
            run.imported.remove(imp)
            by_target["landmarks"].remove(imp)
            del pieces[imp.key]
            run.refused.append((imp.source, f"the threshold's passage would be closed: {opaque} of {samples} px opaque round the anchor (under 45 % with both pieces)"))

    # Band strips: whole strips only.
    sprites = root / "public" / "sprites"
    strips_listed = read_brief_strips(root / BRIEF_ART)
    band: dict[str, dict[int, Imported]] = {}
    for imp in by_target.get("band", []):
        band.setdefault(imp.item["strip"], {})[imp.item["frame"]] = imp
    band_strips: dict[str, Image.Image] = {}
    for strip, frames in sorted(band.items()):
        item = next(iter(frames.values())).item
        w, h = item["size"]
        n = item["frames"]
        old = sprites / "band" / f"{strip}.png"
        have: dict[int, Image.Image] = {}
        if strip in strips_listed and old.is_file():
            with Image.open(old) as im:
                if im.size == (w * n, h):
                    have = {i: im.convert("RGBA").crop((i * w, 0, (i + 1) * w, h)) for i in range(n)}
        have.update({i: imp.image for i, imp in frames.items()})
        lacking = [f"{strip}_{i}" for i in range(n) if i not in have]
        if lacking:
            for imp in frames.values():
                run.imported.remove(imp)
                run.waiting.append((imp.key, "its strip waits for " + ", ".join(lacking) + " (keep this file in the delivery until they come)"))
            continue
        sheet = Image.new("RGBA", (w * n, h))
        for i in range(n):
            sheet.paste(have[i], (i * w, 0))
        band_strips[strip] = sheet

    # What was delivered before (kept), and what still is missing.
    delivered_before = set(zone.get("delivered", [])) | set(zone.get("buildings", {}).get("frames", {})) | set((old_landmarks or {}).get("frames", {}))
    for key, file in strips_listed.items():
        delivered_before.add(key)
        for e in items:
            if e.get("strip") == key:
                delivered_before.add(e["key"])
    now = {imp.key for imp in run.imported}
    for e in items:
        if e["target"] != "other" and e["key"] not in now and e["key"] not in delivered_before and e["key"] not in {k for k, _ in run.waiting}:
            run.missing.setdefault(e.get("priority", "later"), []).append(e["key"])

    if not dry_run and run.imported:
        write_banks(run, root, paths, manifests, zone_id, by_target)
        if run.new_floors:
            regenerate_floors(run, root)
        if by_target.get("world-props") or band_strips:
            for imp in by_target.get("world-props", []):
                file = f"sprites/world-props/{imp.key}.png"
                save_png(imp.image, root / "public" / file)
                strips_listed[imp.key] = file
                run.written.append(f"public/{file}")
            for strip, sheet in band_strips.items():
                file = f"sprites/band/{strip}.png"
                save_png(sheet, root / "public" / file)
                strips_listed[strip] = file
                run.written.append(f"public/{file}")
            write_brief_strips(root / BRIEF_ART, strips_listed)
            run.written.append(str(BRIEF_ART))
    write_report(run, delivery, root, report, dry_run, catalogue)
    return run


def write_banks(run: Run, root: Path, paths: dict, manifests: dict, zone_id: str, by_target: dict) -> None:
    zone_frames = manifests[BANKS[0]][0]["zones"][zone_id]["frames"]
    redraw = [imp for imp in by_target.get("zone", []) + by_target.get("floor", []) if imp.key in zone_frames]
    new_floors = sorted((imp for imp in by_target.get("floor", []) if imp.key not in zone_frames), key=lambda i: i.key)
    run.new_floors = [imp.key for imp in new_floors]
    terrain = by_target.get("terrain", [])
    buildings = by_target.get("buildings", [])
    landmarks = by_target.get("landmarks", [])
    # New floors: below the atlas's frames, a row of 32 x 16 cells 34 px apart (the same in both banks).
    bottom = max(f["y"] + f["h"] for f in zone_frames.values())
    placed: dict[str, tuple[int, int]] = {}
    for bank in BANKS:
        data, newline = manifests[bank]
        zone = data["zones"][zone_id]
        folder = paths[bank]
        delivered = set(zone.get("delivered", []))
        touched_zone = touched_terrain = False
        if redraw or new_floors:
            atlas_path = folder / zone["image"]
            with Image.open(atlas_path) as im:
                atlas = im.convert("RGBA")
            per_row = (atlas.width - 1) // 34
            for n, imp in enumerate(new_floors):
                placed[imp.key] = (1 + (n % per_row) * 34, bottom + GAP + (n // per_row) * 18)
            need = max([y + 16 for _, y in placed.values()] + [atlas.height])
            if need > atlas.height:
                grown = Image.new("RGBA", (atlas.width, need))
                grown.paste(atlas, (0, 0))
                atlas = grown
            for imp in redraw:
                f = zone["frames"][imp.key]
                atlas.paste(Image.new("RGBA", (f["w"], f["h"])), (f["x"], f["y"]))
                atlas.paste(imp.image, (f["x"], f["y"]))
            for imp in new_floors:
                x, y = placed[imp.key]
                atlas.paste(imp.image, (x, y))
                zone["frames"][imp.key] = {"x": x, "y": y, "w": 32, "h": 16, "anchorX": 16, "anchorY": 0}
            save_png(atlas, atlas_path)
            touched_zone = True
        if terrain:
            path = folder / zone["terrain"]
            with Image.open(path) as im:
                atlas = im.convert("RGBA")
            for imp in terrain:
                x, y = imp.item["cell"]
                w, h = imp.item["size"]
                atlas.paste(Image.new("RGBA", (w, h)), (x, y))
                atlas.paste(imp.image, (x, y))
            save_png(atlas, path)
            touched_terrain = True
        if buildings:
            old = zone.get("buildings")
            art = frames_of(folder / old["image"], old["frames"]) if old else {}
            anchors = {name: (f["anchorX"], f["anchorY"]) for name, f in (old or {}).get("frames", {}).items()}
            for imp in buildings:
                art[imp.key] = imp.image
                anchors[imp.key] = tuple(imp.item["anchor"])
            widest = max(im.width for im in art.values())
            pos, w, h = shelf_pack([(k, im.width, im.height) for k, im in art.items()], max(1024, widest))
            sheet = Image.new("RGBA", (w, h))
            frames = {}
            for name in sorted(art):
                x, y = pos[name]
                sheet.paste(art[name], (x, y))
                frames[name] = {"x": x, "y": y, "w": art[name].width, "h": art[name].height, "anchorX": anchors[name][0], "anchorY": anchors[name][1]}
            image = f"{zone_id}-buildings.png"
            save_png(sheet, folder / image)
            zone["buildings"] = {"image": image, "frames": frames}
            run.written.append(f"public/{bank}/{image}")
        if landmarks:
            old = data.get("landmarks")
            art = frames_of(folder / old["image"], old["frames"]) if old else {}
            for imp in landmarks:
                art[imp.key] = imp.image
            pos, w, h = shelf_pack([(k, im.width, im.height) for k, im in art.items()], 8 * (72 + GAP))
            sheet = Image.new("RGBA", (w, h))
            frames = {}
            for name in sorted(art):
                x, y = pos[name]
                sheet.paste(art[name], (x, y))
                frames[name] = {"x": x, "y": y, "w": 72, "h": 68, "anchorX": 36, "anchorY": 60}
            save_png(sheet, folder / "landmarks.png")
            data["landmarks"] = {"image": "landmarks.png", "frames": frames}
            run.written.append(f"public/{bank}/landmarks.png")
        delivered |= {imp.key for imp in redraw + new_floors + terrain}
        if delivered:
            zone["delivered"] = sorted(delivered)
        if touched_zone:
            run.written.append(f"public/{bank}/{zone['image']}")
        if touched_terrain:
            run.written.append(f"public/{bank}/{zone['terrain']}")
        (folder / "manifest.json").write_bytes(dump_manifest(data, newline).encode("utf-8"))
        run.written.append(f"public/{bank}/manifest.json")
    # The vibrancy report: the zone's entry from the two banks as they are now.
    report = root / REPORT_JSON
    if redraw or new_floors or terrain:
        if report.is_file():
            recolor = recolor_module()
            data = json.loads(report.read_text(encoding="utf-8"))
            zone = manifests[BANKS[0]][0]["zones"][zone_id]
            data["zones"][zone_id] = recolor.zone_report(paths[BANKS[0]] / zone["image"], paths[BANKS[1]] / zone["image"], zone)
            report.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8", newline="\n")
            run.written.append(str(REPORT_JSON))
        else:
            run.notes.append(f"no {REPORT_JSON} under the root: the vibrancy report was not updated")


FLOOR_PLAN = (Path("scripts/venice/plan.py"), Path("scripts/venice/write.py"))


def regenerate_floors(run: Run, root: Path) -> None:
    """New floor frames are used only once a floor design names them: level 3's designs made again
    from its plan (scripts/venice/plan.py, which draws the Lido's pitches as pitch once their
    essential frames are there) and written into both banks' manifests (write.py --floors-only)."""
    with tempfile.TemporaryDirectory(prefix="floors-") as out:
        plan = subprocess.run([sys.executable, "-I", str(ROOT / FLOOR_PLAN[0]), out, "--root", str(root)], capture_output=True, text=True)
        if plan.returncode:
            run.floors = f"NOT updated: {FLOOR_PLAN[0]} failed ({plan.stderr.strip().splitlines()[-1:]}); run it and write.py by hand (README.md)"
            return
        pitch = re.search(r"drawn as (\w+)", plan.stdout)
        write = subprocess.run([sys.executable, "-I", str(ROOT / FLOOR_PLAN[1]), out, "--floors-only", "--root", str(root)], capture_output=True, text=True)
    if write.returncode:
        run.floors = f"NOT updated: {FLOOR_PLAN[1]} failed ({(write.stderr or write.stdout).strip().splitlines()[-1:]})"
        return
    changed = write.stdout.strip().removeprefix("written: ")
    as_pitch = f"; the Lido's pitches drawn as {pitch.group(1)}" + (" (their essential frames are all delivered)" if pitch.group(1) == "pitch" else
                                                                     " until every essential floorArt_pitch_* frame is delivered") if pitch else ""
    if changed == "nothing":
        run.floors = "floor designs unchanged: no design asks the new frames yet" + as_pitch
    else:
        run.floors = "floor designs updated: " + changed + as_pitch
        run.written += [p.strip() for p in changed.split(",")]


def shown(path: Path, root: Path) -> str:
    try:
        return str(path.resolve().relative_to(root.resolve()))
    except ValueError:
        try:
            return str(path.resolve().relative_to(ROOT))
        except ValueError:
            return str(path)


def write_report(run: Run, delivery: Path, root: Path, report: Path, dry_run: bool, catalogue: dict) -> None:
    as_is = [i for i in run.imported if not i.fixes]
    fixed = [i for i in run.imported if i.fixes]
    total = sum(1 for e in catalogue["items"] if e["target"] != "other")
    missing = sum(len(v) for v in run.missing.values())
    out = ["# Level 3 art: the last import", ""]
    into = "nothing (a dry run)" if dry_run else "the repository" if root.resolve() == ROOT else f"`{root}` (a copy)"
    out.append(f"Delivery `{shown(delivery, root)}`; written into {into}. "
               "Made by `scripts/art/import_brief.py` (docs/art-brief/level3/README.md: what it forgives, what it refuses).")
    out += ["", "| imported as is | imported with fixes | redraw: too tall | redraw: wrong footprint | refused | waiting | ignored | still missing |",
            "|---|---|---|---|---|---|---|---|",
            f"| {len(as_is)} | {len(fixed)} | {len(run.too_tall)} | {len(run.wrong_footprint)} | {len(run.refused)} | {len(run.waiting)} | {len(run.ignored)} "
            f"| {missing} of {total} |", ""]
    for note in run.notes:
        out.append(f"- note: {note}")
    if run.notes:
        out.append("")
    out += ["## Imported as is", ""]
    out += [f"- `{i.key}` ({i.item['target']}) from `{i.source}`" for i in sorted(as_is, key=lambda i: i.key)] or ["(none)"]
    out += ["", "## Imported with fixes", ""]
    if fixed:
        out += ["| key | target | from | fixes |", "|---|---|---|---|"]
        out += [f"| `{i.key}` | {i.item['target']} | `{i.source}` | {'; '.join(i.fixes)} |" for i in sorted(fixed, key=lambda i: i.key)]
    else:
        out.append("(none)")
    out += ["", "## Redraw: too tall (held, not imported)", ""]
    if run.too_tall:
        out += ["| file | key | why, and the proportion to aim for |", "|---|---|---|"]
        out += [f"| `{name}` | `{key}` | {why} |" for name, key, why in run.too_tall]
    else:
        out.append("(none)")
    out += ["", "## Redraw: wrong footprint (held, not imported)", ""]
    if run.wrong_footprint:
        out += ["| file | key | why, and the footprint to draw |", "|---|---|---|"]
        out += [f"| `{name}` | `{key}` | {why} |" for name, key, why in run.wrong_footprint]
    else:
        out.append("(none)")
    out += ["", "## Refused", ""]
    if run.refused:
        out += ["| file | why |", "|---|---|"] + [f"| `{name}` | {why} |" for name, why in run.refused]
    else:
        out.append("(none)")
    out += ["", "## Waiting (a band strip goes in whole)", ""]
    out += [f"- `{key}`: {why}" for key, why in run.waiting] or ["(none)"]
    if run.ignored:
        out += ["", "## Ignored (not images)", ""] + [f"- `{name}`" for name in run.ignored]
    out += ["", "## Palette (each imported frame: README.md, the palette)", ""]
    out += [f"- `{key}`: {run.palette[key]}" for key in sorted(run.palette)] or ["(none)"]
    if run.floors or run.new_floors:
        out += ["", "## Floor designs", "", f"New floor frames: {', '.join(f'`{k}`' for k in run.new_floors)}. " + (run.floors[:1].upper() + run.floors[1:] + "." if run.floors else "Not written (a dry run).")]
    out += ["", "## Written", ""]
    out += [f"- `{p}`" for p in dict.fromkeys(run.written)] or ["(nothing)"]
    out += ["", "## Still missing (by priority: README.md, how to deliver)", ""]
    for tier in ("first", "next", "later"):
        keys = run.missing.get(tier, [])
        out += [f"### {tier} ({len(keys)})", "", ", ".join(f"`{k}`" for k in keys) if keys else "(none)", ""]
    report.parent.mkdir(parents=True, exist_ok=True)
    report.write_text("\n".join(out).rstrip() + "\n", encoding="utf-8", newline="\n")


# ---------------------------------------------------------------------------------------------
# The self-test: made-up deliveries into a copy of the banks.


def made_up_building(item: dict, k: int, lit=(196, 120, 72), shade=(120, 70, 48), roof=(214, 88, 70), ink=(33, 27, 43)) -> Image.Image:
    """A test fixture (not art): the footprint's prism in flat colours at 1:1, enlarged k times (nearest)."""
    w, h = item["size"]
    a, b = item["footprint"]
    wall = item["wall"]
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    left, bottom, right, top = (0, h - 8 * a), (16 * a - 0.5, h - 1), (w - 1, h - 8 * b), (16 * b, h - 8 * (a + b))
    up = lambda p, z: (p[0], p[1] - z)
    d.polygon([left, bottom, up(bottom, wall), up(left, wall)], fill=lit + (255,))
    d.polygon([bottom, right, up(right, wall), up(bottom, wall)], fill=shade + (255,))
    d.polygon([up(left, wall), up(bottom, wall), up(right, wall), up(top, wall)], fill=roof + (255,))
    d.line([left, bottom, right], fill=ink + (255,))
    return img.resize((w * k, h * k), Image.Resampling.NEAREST)


def made_up_prism(a: int, b: int, wall: int, k: int, slope: float = 0.5, plate: int = 0, shadow: bool = False,
                  lit=(196, 120, 72), shade=(120, 70, 48), roof=(214, 88, 70)) -> Image.Image:
    """A test fixture (not art): the prism of an a x b footprint in flat colours, its walls `wall` px,
    its diamond's lower edges rising `slope` px per px across (0.5: 2:1), drawn k times and cropped;
    with a ground plate `plate` px wider round it, or a soft shadow cast to its right (half
    transparent: it shows on a canvas flattened to white)."""
    m = 24
    width, height = 16 * (a + b) + 2 * m, wall + slope * 16 * (a + b) + 2 * m
    img = Image.new("RGBA", (round(width * k), round(height * k)))
    fx, fy = m + 16 * a, m + wall + slope * 16 * (a + b)
    at = lambda p, z=0.0: ((fx + p[0]) * k, (fy - p[1] - z) * k)  # p: across from the front corner, up from the foot
    left, bottom, right = (-16 * a, slope * 16 * a), (0, 0), (16 * b, slope * 16 * b)
    top = (16 * b - 16 * a, slope * 16 * (a + b))
    if shadow:
        layer = Image.new("RGBA", img.size)
        ImageDraw.Draw(layer).polygon([at(bottom), at((right[0] + 14, right[1] - 4)), at((top[0] + 14, top[1] + 6)), at(top)], fill=(40, 40, 50, 120))
        img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(3 * k)))
    d = ImageDraw.Draw(img)
    if plate:
        d.polygon([at((left[0] - 2 * plate, left[1])), at((0, -plate)), at((right[0] + 2 * plate, right[1])), at((top[0], top[1] + plate))],
                  fill=(110, 150, 80, 255))
    d.polygon([at(left), at(bottom), at(bottom, wall), at(left, wall)], fill=lit + (255,))
    d.polygon([at(bottom), at(right), at(right, wall), at(bottom, wall)], fill=shade + (255,))
    d.polygon([at(left, wall), at(bottom, wall), at(right, wall), at(top, wall)], fill=roof + (255,))
    return img.crop(img.getbbox())


def made_up_posts(a: int, b: int, post: int, k: int, wood=(120, 80, 50), cloth=(200, 60, 50)) -> Image.Image:
    """A test fixture (not art): a flat awning on posts at the left, front and right corners of an
    a x b footprint, drawn k times and cropped: open below, so no diamond shows on its lowest pixels."""
    m = 8
    width, height = 16 * (a + b) + 2 * m, post + 4 + 8 * (a + b) + 2 * m
    img = Image.new("RGBA", (round(width * k), round(height * k)))
    fx, fy = m + 16 * a, m + post + 4 + 8 * (a + b)
    at = lambda x, y: ((fx + x) * k, (fy - y) * k)
    d = ImageDraw.Draw(img)
    for x, foot in ((-16 * a, 8 * a), (-1, 0), (16 * b - 2, 8 * b)):
        d.rectangle([*at(x, foot + post), at(x + 2, foot)[0] - 1, at(x + 2, foot)[1] - 1], fill=wood + (255,))
    slab = [(-16 * a, 8 * a + post), (0, post), (16 * b, 8 * b + post), (16 * b - 16 * a, 8 * (a + b) + post)]
    d.polygon([at(x, y + 4) for x, y in slab], fill=cloth + (255,))
    d.polygon([at(*slab[0]), at(*slab[1]), at(slab[1][0], slab[1][1] + 4), at(slab[0][0], slab[0][1] + 4)], fill=wood + (255,))
    d.polygon([at(*slab[1]), at(*slab[2]), at(slab[2][0], slab[2][1] + 4), at(slab[1][0], slab[1][1] + 4)], fill=wood + (255,))
    return img.crop(img.getbbox())


def made_up_tile(k: int, colour=(176, 150, 96)) -> Image.Image:
    img = Image.new("RGBA", (32, 16))
    ImageDraw.Draw(img).polygon([(15.5, 0), (31, 7.5), (15.5, 15), (0, 7.5)], fill=colour + (255,))
    return img.resize((32 * k, 16 * k), Image.Resampling.NEAREST)


def made_up_thing(w: int, h: int, k: int, box, colour=(140, 100, 60)) -> Image.Image:
    img = Image.new("RGBA", (w * k, h * k))
    x0, y0, x1, y1 = box
    ImageDraw.Draw(img).rectangle([x0 * k, y0 * k, (x1 + 1) * k - 1, (y1 + 1) * k - 1], fill=colour + (255,))
    return img


def on_canvas(drawing: Image.Image, canvas: str) -> Image.Image:
    """A test fixture: the drawing flattened onto an opaque canvas, as an image model saves it
    ("white", or "checker": the grey squares of an editor's transparency, painted in)."""
    w, h = drawing.size
    ground = Image.new("RGBA", (w, h), (255, 255, 255, 255))
    if canvas == "checker":
        d = ImageDraw.Draw(ground)
        for y in range(0, h, 8):
            for x in range(0, w, 8):
                if (x // 8 + y // 8) % 2:
                    d.rectangle([x, y, x + 7, y + 7], fill=(204, 204, 204, 255))
    ground.alpha_composite(drawing)
    return ground


def self_test(work: Path) -> int:
    catalogue_path = ROOT / BRIEF / "catalogue.json"
    catalogue = json.loads(catalogue_path.read_text(encoding="utf-8"))
    item = {e["key"]: e for e in catalogue["items"]}
    if work.exists():
        shutil.rmtree(work)
    root, delivery = work / "root", work / "delivery"
    for bank in BANKS:
        shutil.copytree(ROOT / "public" / bank, root / "public" / bank)
    for rel in (BRIEF_ART, REPORT_JSON):
        (root / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / rel, root / rel)
    delivery.mkdir(parents=True)
    save = lambda im, name: im.save(delivery / name)
    # Exact x4 deliveries, one per target.
    save(made_up_building(item["vl2x2a"], 4), "vl2x2a.png")
    save(made_up_building(item["sanZaccaria"], 4), "SanZaccaria_x4.png")
    save(made_up_tile(4), "floorArt_brick_0_0.png")                       # a redraw
    save(made_up_tile(4, (150, 150, 160)), "floorArt_pitch_1_9.png")      # a new name: appended
    save(made_up_thing(18, 26, 4, (4, 6, 13, 22)), "fountain_0.png")
    save(made_up_thing(32, 16, 4, (20, 2, 30, 8), (60, 120, 140)), "terrainEdge_quay_9.png")
    save(made_up_thing(128, 128, 4, (0, 0, 127, 127), (16, 112, 135)), "terrainBackdrop.png")
    save(made_up_thing(72, 68, 4, (50, 20, 57, 51), (120, 80, 50)), "exit_gangplank_NW_back.png")
    save(made_up_thing(72, 68, 4, (14, 30, 21, 65), (130, 90, 60)), "exit_gangplank_NW_front.png")
    save(made_up_thing(14, 11, 4, (1, 2, 12, 9), (240, 240, 230)), "kitSurcoat.png")
    save(made_up_thing(20, 8, 4, (0, 3, 19, 5), (160, 120, 70)), "Kitlance@4x.png")
    for i in range(2):
        save(made_up_thing(10, 11, 4, (3, 1 + i, 6, 9), (255, 79, 168)), f"bandNote_{i}.png")
    save(made_up_thing(24, 36, 4, (15, 4, 18, 35)), "bandPulley_0.png")      # a strip of four: waits
    # A whole strip in one PNG: the book's pulley, four frames of 34 x 36 side by side at x4.
    strip = Image.new("RGBA", (4 * 34 * 4, 36 * 4))
    for i in range(4):
        strip.paste(made_up_thing(34, 36, 4, (8 + i, 4, 25, 30), (90, 60, 40)), (i * 34 * 4, 0))
    save(strip, "bookPulley.png")
    # No transparency: an RGB drawing on white, one on a painted checkerboard (a download's name),
    # a JPEG on white, and one on a busy ground (refused).
    save(on_canvas(made_up_building(item["vh4x2a"], 4), "white").convert("RGB"), "vh4x2a.png")
    save(on_canvas(made_up_thing(20, 20, 4, (5, 6, 14, 16), (150, 90, 50)), "checker"), "crate_0 (1).png")
    on_canvas(made_up_thing(40, 40, 4, (8, 10, 31, 34), (170, 60, 50)), "white").convert("RGB").save(delivery / "tent_0.jpg", quality=92)
    busy = Image.effect_noise((4 * 96, 4 * 96), 90).convert("RGBA")
    busy.alpha_composite(made_up_building(item["vh4x2b"], 4))
    save(busy, "vh4x2b.png")
    # Short names (the brief's sheets printed them once) and a doubled extension.
    save(made_up_thing(32, 16, 4, (2, 6, 12, 10), (200, 190, 150)), "shore_3.png")
    save(made_up_tile(4, (90, 90, 100)), "Pitch_0_0.png")
    save(made_up_thing(26, 24, 4, (6, 4, 19, 20), (60, 130, 60)), "vine_0.png.png")
    # A square-ish canvas filled at will (2:3, not x4): the tree drawn small and high on it.
    tall_canvas = Image.new("RGBA", (1024, 1536))
    ImageDraw.Draw(tall_canvas).rectangle([400, 200, 640, 700], fill=(40, 110, 50, 255))
    save(tall_canvas, "tree_0.png")
    # A building drawn far too tall for its footprint (not x4): held for a redraw.
    lanky = made_up_building(item["vh2x4b"], 1)
    stretched = lanky.resize((lanky.width * 6, lanky.height * 12), Image.Resampling.NEAREST)
    save(stretched, "vh2x4b.png")
    # Footprints. A drawing slightly off its diamond, as an image model draws one: its bottom corner
    # 2 px right at 1:1 (the left face 66 px wide, the right one 30), soft, on a 1024 canvas: in, with
    # a warning. A 4 x 2 house delivered for a 2 x 3 kind: held for a redraw on its footprint.
    near = made_up_building(item["vh4x2c"], 1)
    lean = Image.new("RGBA", near.size)
    lean.paste(near.crop((0, 0, 64, near.height)).resize((66, near.height), Image.Resampling.NEAREST), (0, 0))
    lean.paste(near.crop((64, 0, near.width, near.height)).resize((near.width - 66, near.height), Image.Resampling.NEAREST), (66, 0))
    lean = lean.resize((lean.width * 8, lean.height * 8), Image.Resampling.NEAREST).filter(ImageFilter.GaussianBlur(2))
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(lean, (90, 140))
    save(canvas, "vh4x2c.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_building(item["vh4x2c"], 8), (120, 160))
    save(canvas, "vh2x3b.png")
    # What the corners of a footprint found on a drawing's lowest pixels cannot be trusted for, each
    # held for a redraw ("wrong footprint"), none fitted or cut into its frame: a tall wall kind
    # (smWallE, 4 x 2) drawn a tile off (3 x 3) with a shadow, flattened to white, as an image model
    # saves one; a house on a ground plate (procuratia); a house at true isometric's 30 degrees on its
    # own footprint (vh2x2b: held for its angle, not called too tall); a wall drawn on another
    # footprint and too tall (smWallN: both reasons). An awning on posts shows no diamond below: fitted
    # by its width, it comes in on its own footprint (vMarketBooth) and is held on another one
    # (vLandingShed, 3 x 2, drawn on 2 x 3: its front post off the anchor).
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(3, 3, item["smWallE"]["wall"], 6, shadow=True), (150, 40))
    save(on_canvas(canvas, "white").convert("RGB"), "smWallE.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(4, 4, item["procuratia"]["wall"], 6, plate=4), (60, 160))
    save(canvas, "procuratia.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(2, 2, 30, 9, slope=0.577), (120, 120))
    save(canvas, "vh2x2b.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(4, 2, 150, 4), (150, 100))
    save(canvas, "smWallN.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_posts(3, 2, item["vMarketBooth"]["wall"], 9), (90, 200))
    save(canvas, "vMarketBooth.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_posts(2, 3, item["vLandingShed"]["wall"], 9), (90, 200))
    save(canvas, "vLandingShed.png")
    # A 1024 square for a 128 x 128 frame (x8 exactly), the drawing at 80 % in its middle, as an image
    # model saves one: not a drawing at x8 (its diamond is 100 px wide at 1:8), fitted by its corners.
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_building(item["arsenaleGate"], 1).resize((800, 800), Image.Resampling.NEAREST), (112, 112))
    save(canvas, "arsenaleGate.png")
    # A shifted anchor: drawn 3 px right and 2 px up at 1:1.
    shifted = made_up_building(item["vl3x3a"], 4)
    moved = Image.new("RGBA", shifted.size)
    moved.paste(shifted.crop((0, 8, shifted.width - 12, shifted.height)), (12, 0))
    save(moved, "vl3x3a.png")
    # A 1024 x 1024 soft-edged building with a gradient, drawn about 9x and off-centre.
    vh = item["vh2x4a"]
    big = made_up_building(vh, 9)
    px = big.load()
    for y in range(big.height):
        for x in range(big.width):
            r, g, b, a = px[x, y]
            if a:
                t = y / big.height
                px[x, y] = (min(255, int(r * (0.7 + 0.5 * t))), min(255, int(g * (0.7 + 0.5 * t)) + x % 7), b, a)
    big = big.filter(ImageFilter.GaussianBlur(2.5))
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(big, (60, 90))
    save(canvas, "vh2x4a.png")
    # Refusals: an unknown name, an empty PNG, a file that is not a PNG, another brief's key, a closed passage.
    save(made_up_tile(4), "sanMarcoo.png")
    save(Image.new("RGBA", (256, 256)), "vh3x3a.png")
    (delivery / "vh3x3b.png").write_bytes(b"this is not an image")
    save(made_up_thing(40, 40, 4, (5, 5, 30, 35)), "hound.png")
    save(made_up_thing(72, 68, 4, (20, 10, 52, 66)), "exit_gangplank_NE_back.png")
    (delivery / "notes.txt").write_text("a note from the artist")

    zone_tree = json.loads((ROOT / "public" / BANKS[0] / "manifest.json").read_text(encoding="utf-8"))["zones"]["ch03_venice"]["frames"]["tree_0"]
    failures: list[str] = []

    def check(ok: bool, what: str) -> None:
        print(("ok    " if ok else "FAIL  ") + what)
        if not ok:
            failures.append(what)

    def snapshot() -> dict[str, str]:
        return {str(p.relative_to(root)): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(root.rglob("*")) if p.is_file()}

    report = root / BRIEF / "IMPORT.md"
    before = snapshot()
    import_delivery(delivery, root, catalogue_path, report, dry_run=True)
    after = snapshot()
    check({k: v for k, v in after.items() if k != str(BRIEF / "IMPORT.md")} == before, "--dry-run writes nothing but the report")
    run = import_delivery(delivery, root, catalogue_path, report, dry_run=False)
    text = report.read_text(encoding="utf-8")
    refused = dict(run.refused)
    imported = {i.key: i for i in run.imported}
    check(set(imported) == {"vl2x2a", "sanZaccaria", "floorArt_brick_0_0", "floorArt_pitch_1_9", "fountain_0", "terrainEdge_quay_9", "terrainBackdrop",
                            "exit_gangplank_NW_back", "exit_gangplank_NW_front", "kitSurcoat", "kitLance", "bandNote_0", "bandNote_1", "vl3x3a", "vh2x4a",
                            "bookPulley_0", "bookPulley_1", "bookPulley_2", "bookPulley_3", "vh4x2a", "crate_0", "tent_0",
                            "terrainEdge_shore_3", "floorArt_pitch_0_0", "vine_0", "tree_0", "vh4x2c", "vMarketBooth", "arsenaleGate"},
          "imports every good delivery: " + ", ".join(sorted(imported)))
    # No transparency.
    white = imported["vh4x2a"]
    flat = made_up_building(item["vh4x2a"], 1)
    check(any(f.startswith("background removed") and "#ffffff" in f for f in white.fixes) and white.image.tobytes() == flat.tobytes(),
          "clears an RGB drawing's white canvas, and the drawing is as drawn: " + "; ".join(white.fixes))
    crate = imported["crate_0"]
    check(any(f.startswith("background removed") and "#cccccc" in f and "#ffffff" in f for f in crate.fixes)
          and crate.image.tobytes() == made_up_thing(20, 20, 1, (5, 6, 14, 16), (150, 90, 50)).tobytes(),
          "clears a painted checkerboard ('crate_0 (1).png', a download's name): " + "; ".join(crate.fixes))
    tent = imported["tent_0"]
    box = opaque_box(tent.image)
    check(any(f.startswith("converted from JPEG") for f in tent.fixes) and any(f.startswith("background removed") for f in tent.fixes)
          and box is not None and max(abs(a - b) for a, b in zip(box, (8, 10, 32, 35))) <= 1,
          f"converts a JPEG and clears its white ground: {box}; " + "; ".join(tent.fixes))
    check("no transparent background" in refused.get("vh4x2b.png", ""), "refuses a drawing on a busy ground: " + refused.get("vh4x2b.png", "-"))
    check(imported["terrainEdge_shore_3"].source == "shore_3.png" and imported["floorArt_pitch_0_0"].source == "Pitch_0_0.png"
          and imported["vine_0"].source == "vine_0.png.png", "takes the sheets' short names and a doubled extension")
    # A 2:3 canvas filled at will: the drawing alone, into the box the current tree fills.
    tree_now = frames_of(ROOT / "public" / BANKS[0] / "ch03_venice.png", {"tree_0": zone_tree})["tree_0"]
    want_box, got_box = opaque_box(tree_now), opaque_box(imported["tree_0"].image)
    check(got_box is not None and got_box[3] == want_box[3] and abs((got_box[0] + got_box[2]) - (want_box[0] + want_box[2])) <= 2
          and got_box[1] >= want_box[1], f"fits a 2:3 canvas's drawing into the current tree's box {want_box}: {got_box}")
    tall = {key: why for _, key, why in run.too_tall}
    check(set(tall) == {"vh2x4b"} and "Redraw it at most 96 px tall over its 96 px width" in tall["vh2x4b"] and "vh2x4b" not in imported
          and "## Redraw: too tall" in text and "vh2x4b.png" in text, "holds a building drawn too tall, with the proportion to aim for: " + tall.get("vh2x4b", "-"))
    lean_fixes = "; ".join(imported["vh4x2c"].fixes)
    check("footprint's corners" in lean_fixes and re.search(r"off the diamond", lean_fixes) is not None and not any("vh4x2c" == k for _, k, _ in run.wrong_footprint),
          "takes a drawing a little off its diamond (2 px at 1:1), with a warning: " + lean_fixes)
    wrong = {key: why for _, key, why in run.wrong_footprint}
    check(set(wrong) == {"vh2x3b", "smWallE", "procuratia", "vh2x2b", "smWallN", "vLandingShed"} and not set(wrong) & set(imported) and not set(wrong) & set(tall)
          and all(f"Redraw it on a {item[k]['footprint'][0]} x {item[k]['footprint'][1]} footprint" in why for k, why in wrong.items())
          and "## Redraw: wrong footprint" in text, "holds every building drawn on another footprint, with the footprint to draw: " + ", ".join(sorted(wrong)))
    check(wrong.get("vh2x3b", "").startswith("drawn on another footprint than its 2 x 3: its left corner"),
          "a 4 x 2 house for a 2 x 3 kind: its corners off the diamond: " + wrong.get("vh2x3b", "-"))
    check(re.match(r"drawn on a ground plate or with a shadow under it|its two lower edges rise .* not one projection", wrong.get("smWallE", "")) is not None,
          "a tall wall drawn a tile off with a shadow on white: the shadow named, nothing fitted: " + wrong.get("smWallE", "-"))
    check(wrong.get("procuratia", "").startswith("drawn on a ground plate or with a shadow under it: no wall rises from its left corner"),
          "a house on a ground plate: no wall at the plate's corners: " + wrong.get("procuratia", "-"))
    check(wrong.get("vh2x2b", "").startswith("its footprint's diamond is drawn off the game's 2:1 angle: its lower edges rise 0.58 and 0.58")
          and "too tall" not in wrong.get("vh2x2b", "x"), "a house at 30 degrees: held for its angle, not called too tall: " + wrong.get("vh2x2b", "-"))
    check(wrong.get("smWallN", "").startswith("drawn on another footprint than its 2 x 4: its left corner") and "It is also too tall for its footprint" in wrong.get("smWallN", ""),
          "a wall on another footprint and too tall: both reasons: " + wrong.get("smWallN", "-"))
    check(wrong.get("vLandingShed", "").startswith("drawn on another footprint than its 3 x 2: its footprint's corners were not found")
          and "front corner (its lowest point) lands 16" in wrong.get("vLandingShed", ""),
          "an awning on posts on another footprint, fitted by its width: its front post off the anchor: " + wrong.get("vLandingShed", "-"))
    booth = imported["vMarketBooth"]
    row = mask(booth.image).crop((0, booth.image.height - 1, booth.image.width, booth.image.height)).getbbox()
    check("by its width" in "; ".join(booth.fixes) and row is not None and abs((row[0] + row[2]) / 2 - 48) <= 1,
          "an awning on posts on its own footprint: fitted by its width, its front post on the anchor (48, 66): " + "; ".join(booth.fixes))
    gate = imported["arsenaleGate"]
    row = mask(gate.image).crop((0, 127, 128, 128)).getbbox()
    check("a canvas filled at will, fitted" in "; ".join(gate.fixes) and "by its footprint's corners" in "; ".join(gate.fixes)
          and opaque_box(gate.image)[0::2] == (0, 128) and row is not None and abs((row[0] + row[2]) / 2 - 64) <= 1,
          "a 1024 square for a 128 x 128 frame, drawn at 80 %: fitted by its corners, not taken as x8: " + "; ".join(gate.fixes))
    check("## Palette" in text and "`vh2x4a`:" in text and "near the brief's palette" in run.palette["vh2x4a"], "reports each frame's palette: " + run.palette["vh2x4a"])
    check(run.new_floors == ["floorArt_pitch_0_0", "floorArt_pitch_1_9"] and run.floors.startswith("floor designs unchanged") and "drawn as sand" in run.floors,
          "makes the floor designs again after new floor frames (the pitches still sand): " + run.floors)
    check("nearest: sanMarco" in refused.get("sanMarcoo.png", ""), "refuses an unknown name and names the nearest key")
    check("nothing opaque" in refused.get("vh3x3a.png", ""), "refuses an empty PNG")
    check("not a PNG" in refused.get("vh3x3b.png", ""), "refuses a file that is not a PNG")
    check("another brief" in refused.get("hound.png", ""), "refuses another brief's key")
    check("passage would be closed" in refused.get("exit_gangplank_NE_back.png", ""), "refuses a threshold that closes the passage")
    check(run.ignored == ["notes.txt"], "ignores what is not an image")
    check([k for k, _ in run.waiting] == ["bandPulley_0"], "keeps a partial band strip waiting")
    check(all(imported[f"bookPulley_{i}"].source == f"bookPulley.png (frame {i})" for i in range(4)), "takes a whole band strip in one PNG")
    check(not imported["vl2x2a"].fixes and not imported["fountain_0"].fixes and not imported["kitSurcoat"].fixes, "takes an exact x4 drawing as it is")
    shifted_img = imported["vl3x3a"].image
    row = mask(shifted_img).crop((0, shifted_img.height - 1, shifted_img.width, shifted_img.height)).getbbox()
    check(any(re.search(r"moved by \(-[23], 2\)", f) for f in imported["vl3x3a"].fixes) and row is not None and abs((row[0] + row[2]) / 2 - 48) <= 1,
          "moves a shifted anchor (3 px right, 2 up) back onto (48, 70): " + "; ".join(imported["vl3x3a"].fixes))
    fixes = "; ".join(imported["vh2x4a"].fixes)
    check("footprint's corners" in fixes and "soft edges cut" in fixes and "colours reduced" in fixes and "off the diamond" not in fixes,
          "fits the 1024 x 1024 soft building by its corners, cuts its alpha, reduces its colours: " + fixes)
    vh_img = imported["vh2x4a"].image
    m = mask(vh_img)
    row = m.crop((0, vh_img.height - 1, vh_img.width, vh_img.height)).getbbox()
    check(row is not None and abs((row[0] + row[2]) / 2 - 32) <= 1, "its bottom corner on the anchor (32, 96)")
    raw = vh_img.tobytes()
    opaque_rgb = {raw[i:i + 3] for i in range(0, len(raw), 4) if raw[i + 3]}
    check(len(opaque_rgb) <= MAX_COLORS and set(raw[3::4]) <= {0, 255}, "64 colours at most, 1-bit alpha")

    manifests = [json.loads((root / "public" / b / "manifest.json").read_text(encoding="utf-8")) for b in BANKS]
    zones = [m["zones"]["ch03_venice"] for m in manifests]
    check(zones[0]["buildings"] == zones[1]["buildings"] and sorted(zones[0]["buildings"]["frames"]) == ["arsenaleGate", "sanZaccaria", "vMarketBooth", "vh2x4a", "vh4x2a", "vh4x2c", "vl2x2a", "vl3x3a"],
          "both banks list the same buildings")
    for name, f in zones[0]["buildings"]["frames"].items():
        a, b = item[name]["footprint"]
        check(f["w"] == 16 * (a + b) and f["anchorX"] == 16 * a and f["anchorY"] == f["h"] == item[name]["size"][1], f"{name}: the frame build.ts accepts")
    same = lambda rel: (root / "public" / BANKS[0] / rel).read_bytes() == (root / "public" / BANKS[1] / rel).read_bytes()
    check(same("ch03_venice-buildings.png") and same("landmarks.png"), "the buildings and landmarks atlases are byte-identical in both banks")
    check(manifests[0]["landmarks"] == manifests[1]["landmarks"] and sorted(manifests[0]["landmarks"]["frames"]) == ["exit_gangplank_NW_back", "exit_gangplank_NW_front"],
          "both banks list the same landmarks")
    check(zones[0]["frames"] == zones[1]["frames"] and "floorArt_pitch_1_9" in zones[0]["frames"] and "floorArt_pitch_0_0" in zones[0]["frames"],
          "the new floors are listed in both banks")
    want = sorted(["fountain_0", "floorArt_brick_0_0", "floorArt_pitch_1_9", "terrainBackdrop", "terrainEdge_quay_9",
                   "crate_0", "tent_0", "tree_0", "vine_0", "terrainEdge_shore_3", "floorArt_pitch_0_0"])
    check(zones[0]["delivered"] == zones[1]["delivered"] == sorted(want), "the zone lists its delivered frames: " + ", ".join(zones[0].get("delivered", [])))
    atlases = [Image.open(root / "public" / b / "ch03_venice.png").convert("RGBA") for b in BANKS]
    terrains = [Image.open(root / "public" / b / "ch03_venice-terrain.png").convert("RGBA") for b in BANKS]
    for name in want:
        if name in zones[0]["frames"]:
            f = zones[0]["frames"][name]
            box = (f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])
            pair = [a.crop(box) for a in atlases]
        else:
            x, y = item[name]["cell"]
            w, h = item[name]["size"]
            pair = [t.crop((x, y, x + w, y + h)) for t in terrains]
        check(pair[0].tobytes() == pair[1].tobytes() == imported[name].image.tobytes(), f"{name}: the same pixels in both banks, the delivery's")
    report_json = json.loads((root / REPORT_JSON).read_text(encoding="utf-8"))["zones"]["ch03_venice"]
    check(report_json.get("delivered") is True and report_json.get("deliveredFrames") == sorted(want), "the vibrancy report marks the zone delivered")
    strips = read_brief_strips(root / BRIEF_ART)
    check(strips == {"bandNote": "sprites/band/bandNote.png", "bookPulley": "sprites/band/bookPulley.png",
                     "kitLance": "sprites/world-props/kitLance.png", "kitSurcoat": "sprites/world-props/kitSurcoat.png"},
          "briefArt.ts lists the kit and the whole band strip only: " + json.dumps(strips))
    with Image.open(root / "public" / "sprites" / "band" / "bandNote.png") as im:
        check(im.size == (20, 11) and im.mode == "RGBA", "the note's strip is 2 frames of 10 x 11")
    check("## Refused" in text and "sanMarcoo.png" in text and "### first" in text, "IMPORT.md reports the refusals and what is still missing")

    # Again: nothing changes.
    first = snapshot()
    import_delivery(delivery, root, catalogue_path, report, dry_run=False)
    again = snapshot()
    the_report = str(BRIEF / "IMPORT.md")  # it tells the last import: no floor frame is new the second time
    check({k: v for k, v in again.items() if k != the_report} == {k: v for k, v in first.items() if k != the_report},
          "a second import of the same delivery changes nothing but its report" + "".join(f"; {k} changed" for k in sorted(again) if again[k] != first.get(k) and k != the_report))

    # The rest of the essential pitch frames (short names): the Lido's pitches turn to pitch.
    more = work / "delivery-pitch"
    more.mkdir()
    essential = [e["key"] for e in catalogue["items"] if e.get("material") == "pitch" and e.get("essential")]
    for key in essential:
        if key not in imported:
            made_up_tile(4, (80, 84, 96)).save(more / (key.removeprefix("floorArt_") + ".png"))
    run2 = import_delivery(more, root, catalogue_path, report, dry_run=False)
    designs = [json.loads((root / "public" / b / "manifest.json").read_text(encoding="utf-8"))["floorDesigns"]["3:lido"] for b in BANKS]
    pitched = sorted({f for f in designs[0]["tiles"].values() if "_pitch_" in f})
    check(designs[0] == designs[1] and pitched and set(pitched) <= set(essential)
          and run2.floors.startswith("floor designs updated") and "drawn as pitch" in run2.floors,
          f"once the essential pitch frames are in, the Lido's design draws its pitches with them ({len(pitched)} frames): " + run2.floors)
    imported.update({i.key: i for i in run2.imported})

    # The game's own loader on the result.
    probe = ROOT / "scripts" / "art" / "check_import.mts"
    npx = shutil.which("npx")
    if npx and (ROOT / "node_modules").exists():
        keys = ",".join(sorted(imported))
        done = subprocess.run([npx, "tsx", str(probe), str(root), "--keys", keys], cwd=ROOT, capture_output=True, text=True)
        print(done.stdout.rstrip())
        if done.returncode:
            print(done.stderr.rstrip())
        check(done.returncode == 0, "the game's loader takes the result (scripts/art/check_import.mts)")
    else:
        print("skip  the game's loader (no npx or node_modules)")
    print(f"\n{'FAILED: ' + str(len(failures)) if failures else 'all passed'} ({work})")
    return 1 if failures else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("delivery", nargs="?", type=Path, default=ROOT / BRIEF / "delivery")
    parser.add_argument("--dry-run", action="store_true", help="write only the report")
    parser.add_argument("--root", type=Path, default=ROOT, help="read and write DIR/public, DIR/src, DIR/docs (a copy)")
    parser.add_argument("--catalogue", type=Path, default=ROOT / BRIEF / "catalogue.json")
    parser.add_argument("--report", type=Path, help="default: <root>/docs/art-brief/level3/IMPORT.md")
    parser.add_argument("--self-test", action="store_true", help="import made-up deliveries into a copy and check the result")
    parser.add_argument("--work", type=Path, help="the self-test's folder (default: a temporary one)")
    args = parser.parse_args()
    if args.self_test:
        work = args.work or Path(tempfile.mkdtemp(prefix="import-brief-"))
        return self_test(work.resolve())
    root = args.root.resolve()
    report = args.report or root / BRIEF / "IMPORT.md"
    run = import_delivery(args.delivery, root, args.catalogue, report, args.dry_run)
    print(f"imported {len(run.imported)} ({sum(1 for i in run.imported if i.fixes)} with fixes), refused {len(run.refused)}, waiting {len(run.waiting)}; report: {report}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
