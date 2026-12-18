"""The art brief's importer (development only: python3 + Pillow): a delivery into the game.

    python3 -I scripts/art/import_brief.py [DELIVERY] [--dry-run] [--root DIR] [--catalogue FILE] [--report FILE]
    python3 -I scripts/art/import_brief.py --self-test [--work DIR]
    python3 -I scripts/art/import_brief.py --rooms [--catalogue FILE] [--root DIR]

`--rooms` records each zone frame's room in the catalogue once, before the first delivery
(record_rooms: `room`, the box its drawing fills in the first bank's atlas; a recorded room is kept):
a prop that is not delivered at an exact multiple of its frame is fitted into it (step 4).

DELIVERY is a folder or a zip of PNGs named `<key>.png` after docs/art-brief/level3/catalogue.json
(default: docs/art-brief/level3/delivery). Each drawing is brought to its frame at 1:1 and put
where the catalogue's `target` says, identically into both art banks (README.md there):

1. Name: matched without case (a trailing `_x4`, `-x4` or `@4x`, a download's " (1)" or " copy" and
   a doubled extension forgiven; the sheets' short names `quay_0_4` / `shore_3` taken for
   floorArt_quay_0_4 / terrainEdge_shore_3 when they name one key); a band strip's own name
   (`bandPulley.png`) is the whole strip, its frames side by side; an unknown name is refused with
   the nearest keys; a key of another brief is refused. JPEG, WebP, GIF, BMP, TIFF are converted.
   Files under the art kit's image folders (pages/, style/, overview/, attach/: KIT_FOLDER, the kit
   zipped back with the drawings) are ignored and reported; drawings saved anywhere else in it (its
   own Venice_Art_Kit/ folder) are taken. A key delivered twice comes in from the first of its files
   read (the latest _redo folder, then nearest the delivery's root, then by name) not held or refused:
   one held lets the next try (a redo held beside its good original), the report naming both; another
   good file is refused as delivered twice (an original beside its good redo: the redo comes in).
2. Background: a drawing with no transparent ground (no pixel under 50 % alpha, or its border 90 %
   opaque) has it cleared from the border inwards when the border is mostly one flat colour or the
   two greys of a checkerboard (within 24 a channel), reported; any other ground is refused. Where
   the drawing encloses the canvas (a belfry's arches, the gap between a sail and its mast) a
   checkerboard is cleared too when the region follows the board's squares (CHECKER_FIT); a flat
   colour cannot be told from a white drawn on purpose, so it is kept and reported (ENCLOSED_MIN).
3. Crop to the drawing (alpha 50 % and up).
4. Scale: a canvas exactly k times the frame (x4 asked) is reduced by area k:1, the rule of
   src/core/util/resample.ts (`areaDownscale`, ported exactly), its placement kept, when the
   drawing fills its frame there (a building: its foot within CANVAS_OFF px at 1:k, the diamond,
   its posts' feet or its width within EXACT_SCALE of the frame's); otherwise it is a canvas filled
   at will (an image model's 1024 x 1024, 1536 x 1024 or 1024 x 1536, exactly x8, x16 or x32 of
   five frames, the drawing filling up to all it fits, 96 to 98 %, in the middle or against a side:
   on such a canvas, MODEL_K and more, the width is read to 2 % alone) and fitted. Any
   other size: a building by its kind's shape (the catalogue's `shape`, SHAPES): a box so its
   footprint's corners (found on its lowest opaque pixels, each lower edge followed with a line of
   its own, a step or an outside stair passed over) land on the frame's diamond, by its posts' feet
   when it is open below (an awning), by its width when neither shows; a hull across the frame, set
   down onto the footprint's lower edges; a pole by its height, its foot on the footprint's centre;
   a round tent by its wall, on the circle inscribed in its footprint. Held for a redraw, with what
   to draw: "too tall" (more than 3 % cut above the frame), "too low" (a box short of its kind's
   height by more than 15 %: drawn on a bigger footprint, or on a plinth wider than its footprint)
   and "wrong footprint": no wall rising from a side corner (a ground plate or a shadow:
   WALL_RISE), both side corners off 2:1 the same way by 3 px on average at 1:1 (drawn at another
   angle: ANGLE_PX; true isometric's 30 degrees is named), a corner more than 4 px off the diamond
   whatever the edge's length (FOOTPRINT_OFF; fitted by its width: its front corner off the anchor),
   more than 5 % cut at the sides, below or under the lower edges (FOOTPRINT_CUT); a hull drawn on
   water or turned (its mirror kind named); a pole's base or a round tent's foot on a ground plate.
   Less is a warning: corners 1.5 px off, a scale by width that its lower edges disagree with by 5 %,
   a box 5 % short. Anything else is the drawing alone fitted into the room fit_room() gives it: a
   zone frame into its room (the catalogue's `room`, recorded once by --rooms: the box its drawing
   filled before any delivery), a floor or terrain cell in the middle, the backdrop
   covering its frame (its middle kept: the engine tiles it), the rest with its base on the
   anchor's row.
5. Anchor: a building's foot (a box's or a hull's bottom corner, a pole's foot, a round tent's
   front point) within 1 px of where its shape stands is accepted, further it is moved onto it; a
   floor or ground tile is centred on its diamond.
6. Clip what lies outside the frame or more than 1 px below a building's lower edges, and a front
   threshold piece's feet box; pad the top (a drawing shorter than its frame).
7. Alpha to 1 bit at 50 %, the colours to 64 at most (median cut, no dithering).
8. Pack into both banks (`godot/art/environment-ink*/`): the zone's buildings supplement, its native
   frames, floors (a new name appended below the atlas's frames), terrain cells, the landmarks
   supplement; the kit and band strips into `godot/art/sprites/` (`public/` until the switch-over,
   port phase 18) and their list into `godot/data/brief_art.json` (BRIEF_STRIPS, sprite key ->
   strip; the Godot game applies it at load: godot/src/core/assets/manifest.gd, Manifest.apply_brief).
   The zone lists its delivered frames (`delivered`); the vibrancy report marks it. New floor names:
   level 3's floor designs made again (scripts/venice/plan.py + write.py --floors-only).
9. Report: docs/art-brief/level3/IMPORT.md (imported as is, with fixes, too tall, too low, wrong
   footprint, refused, waiting, each frame's palette, the floor designs, still missing by
   priority). `--dry-run` writes only the report.

It never repaints: every pixel kept is the artist's (moved, scaled, cut or reduced only; a flat
background cleared). `--root DIR` reads and writes DIR/godot/art, DIR/godot/data and DIR/docs instead of
the repository's (a copy). `--self-test` builds made-up deliveries (generated, none committed: exact x4
drawings, a 1024 x 1024 soft-edged building with a gradient, a shifted anchor, drawings on white, on
a painted checkerboard, a JPEG, one on a busy ground, short and download names, a 2:3 canvas filled
at will, a building too tall, one a little off its diamond, one drawn on another footprint, a tall
wall a tile off with a shadow on white, a house on a ground plate, a 2 x 2 at 30 degrees (in, named)
and a 3 x 3 (held), one stretched too tall at another angle, one on another footprint and too tall,
an awning on posts on its own footprint and on another, a 1024 square for a 128 px frame, a ciborium
small on a canvas x16 of its frame and one filling 75 % of it (fitted, as on a canvas no multiple),
drawings exactly x8 and x32 on a 1024 square (taken as drawn), drawings filling 96 to 98 % of such
canvases, in the middle or 2 px from a side (fitted to the whole frame), a 1536 x 1024 backdrop
(covering its frame), the art kit zipped back with a drawing, a key delivered twice (the file nearer
the root taken; an original beside its good redos: the latest redo taken; a redo held as too tall
beside its good original: the original taken), a galley on a
checkerboard with the gap under its sail, the same galley under its mirror's name, a transport on water, banners on a base, on none,
exactly x4 and on a plate, a round tent and one on a plate, belfry openings on a checkerboard and on
white, an outside stair hiding a corner, a door step on a JPEG, a tower drawn on 3 x 3 for a 2 x 2
(too low), a whole strip, an unknown name, an empty PNG, a file that is not a PNG, then the
essential pitch frames), imports them into a copy of the banks, checks the result against what the
copy held before plus what it delivers, checks it with the Godot game's own loader
(godot/tools/check_import.gd, headless, when godot is on the PATH; the loader must also refuse a copy
of the result broken on purpose) and that a second import changes nothing.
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
from dataclasses import dataclass, field, replace
from pathlib import Path
from typing import NamedTuple

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "shared"))  # python3 -I ignores PYTHONPATH
import godot_data  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
BRIEF = Path("docs/art-brief/level3")
BANKS = ("environment-ink", "environment-ink-vibrant")
# Where a root holds the art: the Godot project's art folder (public/ until the switch-over, port phase 18).
ART = Path("godot/art")
REPORT_JSON = Path("docs/art-direction/vibrant-palette-report.json")
# The delivered strips' list (sprite key -> its strip under godot/art/), a Godot data file
# (scripts/shared/godot_data.py: its format, its `source` line kept): the importer writes it, the
# Godot game applies it to its sprites at load (Manifest.apply_brief). Until phase 16 it was the TS's
# src/core/assets/briefArt.ts.
BRIEF_ART = Path("godot/data/brief_art.json")
BRIEF_ART_DATA = "brief_art"
ALPHA_CUT = 128
MAX_COLORS = 64
GAP = 2
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
IMAGE_SUFFIXES = {".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".tif", ".tiff", ".psd", ".svg"}
UNREADABLE = {".psd", ".svg"}  # images Pillow does not flatten as drawn: export them as PNG
SKIPPED = re.compile(r"^(\.|__macosx|readme|thumbs\.db|desktop\.ini)", re.I)
# The art kit's own image folders (scripts/art/chatgpt_kit.py's Venice_Art_Kit/: pages/<key>.png, a
# spec sheet named after its key, style/, overview/, attach/): an image model that zips its whole
# sandbox brings them back with the drawings, and a sheet sorts before the drawing of the same key.
# Files under them are ignored (reported), never taken for drawings; the kit's texts are not images
# (ignored anyway). Anything else under the kit's own folder is a drawing: ChatGPT may save its
# drawings into Venice_Art_Kit/ and zip that. A key delivered twice comes in from the first of its
# files read (the latest _redo folder, then nearest the root: the fewest folders, then by name) not
# held or refused; another good one is refused as delivered twice (import_delivery).
KIT_FOLDER = re.compile(r"^(pages|style|overview|attach)$", re.I)
KIT_FOLDER_WORDS = {"pages": "a spec sheet", "style": "a style reference", "overview": "an overview", "attach": "an image attached to the chat"}
X4_SUFFIX = re.compile(r"([_-]x4|@4x)$", re.I)
# A browser's or a file manager's additions to a downloaded name: "sanMarco (1)", "sanMarco copy 2".
# A redraw's folder (START-HERE: the redraws zipped as Venice_Art_NN_redo1.zip, then _redo2...): of a
# key delivered twice, the file under the latest redo is tried first (depth).
REDO_FOLDER = re.compile(r"_redo(\d+)$", re.I)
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
# A drawing on a canvas also shows the canvas where the drawing encloses it (an arch's opening, the
# gap between a sail and its mast): the flood from the border cannot reach it. On a checkerboard
# such a region is the canvas beyond doubt when its pixels follow the board's squares (CHECKER_FIT
# of them the grey the board has there, the board read on the border): cleared, and reported. On a
# flat colour (white) it cannot be told from a white drawn on purpose (a cross, a highlight), so it
# is kept and reported when it is ENCLOSED_MIN px at 1:1 or more (a smaller one is a highlight).
CHECKER_FIT = 0.85
ENCLOSED_MIN = 6
TOO_TALL = 0.03  # a building whose fit loses more than this share of its pixels above the frame: redraw it
# A building whose fit rises over its footprint's middle (where a hipped roof's top, a spire, a
# pole's top stand; a gable's or a flat roof's back corner stands higher) less than its kind's
# height (walls and roof) by more than TOO_LOW of it is held, "too low": drawn on a bigger footprint
# than its kind's (a 4 x 4 house for a 2 x 2 one comes in at half its height) or on a plinth or a
# base wider than its footprint (its corners found on them). Short by LOW_NOTE or more: a warning
# (an image model's drawing comes in a few per cent off; a plinth 0.08 tile wider all round costs
# 8 to 10 %).
TOO_LOW = 0.15
LOW_NOTE = 0.05
# A building drawn on another footprint than its kind's is held for a redraw ("Redraw: wrong
# footprint"), not imported squeezed or cut: when a corner of its footprint (found on its lowest
# opaque pixels, scaled to 1:1) lies more than FOOTPRINT_OFF px from the frame's diamond, along the
# edge (a tile is 32 x 16: a footprint one tile longer on one side and shorter on the other puts it
# 18 px off) or across it (its lower edge rising at another slope), whatever the edge's length, or
# when more than FOOTPRINT_CUT of its pixels would be cut at the frame's sides, below it or under
# the footprint's lower edges (a ground plate, a wing on another footprint). Below them the fix is
# reported as a warning (from TILT_NOTE px across): an image model's drawing is rarely exact to the
# pixel (its corners 2 or 3 px off are common).
FOOTPRINT_OFF = 4.0
FOOTPRINT_CUT = 0.05
TILT_NOTE = 1.5
# The footprint read on a drawing's lowest pixels (judge_corners) is trusted only when it is one:
# a wall rises from each side corner, WALL_RISE of its kind's walls at least (WALL_RISE_MIN px at
# 1:1), within CORNER_IN px of it (a ground plate's or a shadow's corners have nothing over them: a
# blurred shadow's far corner stands about 11 px). Its two lower edges are each measured (over
# SLOPE_SPAN columns at least: fewer are a staircase too short to read; followed at slopes within
# SLOPE_RANGE) with a line of their own, so a door step or a blunt front corner does not bend them,
# and the front corner is where the two lines meet. Both side corners on the same side of 2:1 by
# ANGLE_PX px on average at 1:1 (each by half of it at least) is a diamond drawn at another angle:
# held, nothing read from it. Why 3: at true isometric's 30 degrees (each edge rising 0.58) a 2 x 2
# misses 2:1 by 2.5 px at each corner, as much as an image model's 2:1 drawing with a corner a pixel
# or two off (taken, with a warning that names 30 degrees when both edges rise within ISO_BAND); a 3 x 3 misses by
# 3.7, a 4 x 2 by 4.9 and 2.5, a 6 x 6 by 7.4: held. Columns lower than an edge (a door step, an
# outside stair standing out of a wall) are passed over, PROTRUDE of the drawing's width at most,
# the edge followed on beyond them; an edge is trusted when ONLINE_MIN of the columns it spans
# follow it (a round tent's foot follows neither). A drawing whose corners are not found is fitted
# by its posts' feet (posts at the footprint's corners: an awning, a booth), and when it has none by
# its width: its front corner (its lowest point) then held more than FOOTPRINT_OFF off the anchor,
# and its scale compared with what a lower edge it shows says (WIDTH_SCALE_OFF: a warning).
WALL_RISE = 0.5
WALL_RISE_MIN = 3
CORNER_IN = 3
ANGLE_PX = 3.0
ISO_BAND = (0.55, 0.62)
SLOPE_SPAN = 24
SLOPE_RANGE = (0.3, 0.8)
PROTRUDE = 0.5
ONLINE_MIN = 0.3
WIDTH_SCALE_OFF = 0.05
# A canvas exactly k times a building's frame is a drawing at xk only when the drawing fills its
# frame there: its foot within CANVAS_OFF px of the frame's foot at 1:k (a pole's foot of the
# footprint's centre, a round tent's wall and foot of its circle's), and the width that sets its
# scale within EXACT_SCALE of the frame's width: a box's footprint's diamond read on its lowest
# pixels (a side corner on the canvas's edge, the drawing cut there, put by the other side at the
# footprint's proportion), its posts' feet when it is open below, else its width; a hull's length.
# Otherwise it is a canvas filled at will, fitted as any other size. An image model draws on fixed
# canvases (1024 x 1024, 1536 x 1024, 1024 x 1536) that are exactly x8, x16 or x32 of five frames
# (arsenaleGate, smCutS, smCutW, smPierCut, smCiborium), its drawing filling 75 to 96 % of them:
# there the diamond is 8 to 32 px short at 1:k at 75 %, still 1.6 (the 32 px pier) to 6 px at 95 %,
# and the posts' feet 3 to 16 px. Taken at xk, such a drawing came in that much smaller, or was held
# as another footprint (its corners more than FOOTPRINT_OFF off). A drawing really at xk (an artist's,
# on the page's diamond; one shifted a few px, cut at the canvas's side) is within a pixel of it:
# 2 % is 1.9 px of a 96 px frame, 2.6 of a 128 px one, and never under EXACT_PX (a pixel at 1:1: a
# 32 px frame's 2 % is 0.64). Through a side corner cut by the canvas's edge (within a pixel of the
# drawing of it) the width is read from the other side, its half-diamond times (a + b) / that side:
# its front corner is placed to CORNER_PX (a pixel-art corner's lowest row is 1 to 3 px wide, its
# middle half a pixel off), and its side corner to CORNER_PX, so the tolerance is CORNER_PX times
# (factor + 1) when that is more than 2 %: 1.5 px for a 1 x 1, 2 for a 1 x 2 cut on its long side,
# 3 for a 4 x 1 (a true x4 drawing shifted 1 to 4 px reads 1, 1.5 and 2.5 px off). Those allowances
# are an x4 drawing's (an artist's, at the x4 asked): on a canvas MODEL_K times its frame or more (an
# image model's: x8, x16, x32) a side corner is cut only on the canvas's own edge column, and the
# width is read to 2 % alone, so a drawing filling 96 to 98 % of such a canvas, pushed against one
# side (2 px from it) or in its middle, is fitted to the whole frame, not taken as drawn a pixel
# narrow (a pixel of a drawing at x32 is 32 px: the pier 2 px from the side was read as cut).
CANVAS_OFF = 2
EXACT_SCALE = 0.02
EXACT_PX = 1.0
CORNER_PX = 0.5
MODEL_K = 8
# The kinds that are not a box on their footprint (the catalogue's `shape`; a kind on water is a
# hull): each is fitted by what it has instead of a box's corners (fit_building).
#   hull: a ship or a boat. Its hull spans the frame's width (stern to bow, the spur included) and
#     is set down until its lowest pixels meet the footprint's two lower edges (its waterline on
#     them; the water is the stage's). A hull is pointed or round, and nothing rises from its
#     corners, so no corner is looked for. Held when the lowest WATER_DEPTH px (at 1:1) of its
#     columns are more than WATER_SHARE water-coloured (drawn on a sea or a water patch: its rim of
#     water shows there, under a 1 px outline; a hull shows its planks), or when its lowest point
#     lies on the wrong side, TURNED of the width past the middle (drawn along the other axis: its
#     mirror kind's drawing).
#   pole: a pole (a banner) at the footprint's centre: scaled so it rises its kind's height over its
#     foot, its foot on the diamond's centre (a base under it measured on its lowest pixels, its
#     diamond's centre the foot); held when that base is wider than POLE_BASE of the tile (a ground
#     plate).
#   round: a round tent on the circle inscribed in its footprint: scaled so its wall is the circle's
#     width (2 RX, measured over ROUND_BAND of its wall's height, under the eaves), its lowest pixel
#     on the circle's front point; held when its lowest pixels are a diamond's straight edges (a
#     ground plate).
SHAPES = ("box", "hull", "pole", "round")
WATER_DEPTH = 4
WATER_SHARE = 0.5
TURNED = 0.125
POLE_BASE = 0.75
ROUND_BAND = (0.1, 0.5)
BLACK = 16  # a "black" pixel: every channel at most this (the brief: outlines in the inks, never black)
# The exit thresholds' feet (tests/landmarkArt.test.ts): the passage under 45 % opaque in both
# pieces together, nothing in the front piece's feet box.
PASSAGE = (-4, -9, 4, 2)
FEET = (-3, -4, 3, 2)


# ---------------------------------------------------------------------------------------------
# Reduction by area: src/core/util/resample.ts `areaDownscale` (the Godot game's resample.gd, `area_downscale`), the same numbers.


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
    near_pick = []
    for c in picks:
        bands = [band.point(lambda v, c=c[k]: 255 if abs(v - c) <= BG_TOLERANCE else 0) for k, band in enumerate(rgb.split())]
        near_pick.append(ImageChops.multiply(ImageChops.multiply(bands[0], bands[1]), bands[2]))
    coloured = near_pick[0] if len(near_pick) == 1 else ImageChops.lighter(near_pick[0], near_pick[1])
    opaque = alpha.point(lambda a: 255 if a >= ALPHA_CUT else 0)
    is_bg = ImageChops.lighter(coloured, ImageChops.invert(opaque))  # clear pixels join it too
    framed = Image.new("L", (w + 2, h + 2), 255)
    framed.paste(is_bg, (1, 1))
    ImageDraw.floodfill(framed, (0, 0), 128, thresh=0)
    gone = framed.crop((1, 1, w + 1, h + 1)).point(lambda v: 255 if v == 128 else 0)
    removed = ImageChops.multiply(gone, opaque).histogram()[255]
    note = f"background removed: {removed} px ({', '.join(hexcolour(c) for c in picks)})"
    # What the flood could not reach: the canvas's colours enclosed by the drawing.
    inside = ImageChops.multiply(ImageChops.multiply(coloured, opaque), ImageChops.invert(gone))
    if inside.getbbox():
        rest = ImageChops.multiply(opaque, ImageChops.invert(gone)).getbbox()
        px1 = max(1.0, (rest[2] - rest[0]) / item["size"][0]) if rest else 1.0  # canvas px per px of the frame, by the drawing's width
        board = checker_board(rgb, picks, gone) if len(picks) == 2 else None
        cleared, kept = enclosed_regions(inside, near_pick, board)
        if cleared:
            n = sum(size for size, _, _ in cleared)
            gone = ImageChops.lighter(gone, enclosed_mask(inside.size, cleared))
            note += f"; and inside the drawing where the checkerboard shows through: {n} px in {len(cleared)} place{'s' if len(cleared) > 1 else ''} (its openings)"
        big = [(size, box) for size, box in kept if size >= ENCLOSED_MIN * px1 * px1]
        if big:
            size, (x0, y0, x1, y1) = max(big, key=lambda r: r[0])
            note += (f"; the canvas's colour kept where the drawing encloses it: {sum(s for s, _ in big)} px in {len(big)} place{'s' if len(big) > 1 else ''} "
                     f"(the largest about {(x1 - x0) / px1:.0f} x {(y1 - y0) / px1:.0f} px at 1:1, at ({x0}, {y0}) on the canvas): if those are openings "
                     "(an arch, the gap under a sail), they stay that colour in the game: deliver the drawing on transparency, its openings transparent")
    out = image.copy()
    out.putalpha(ImageChops.subtract(alpha, gone))
    return out, note, None


def checker_board(rgb: Image.Image, picks: list, gone: Image.Image):
    """The checkerboard a canvas is painted with, read on its border: (square, x phase, y phase, the
    pick at the board's even squares), or None when its squares cannot be read. On each border line,
    where the two greys change (on the canvas's pixels only) gives the square's size and phase."""
    w, h = rgb.size
    px, gn = rgb.load(), gone.load()

    def which(x, y):
        if not gn[x, y]:
            return None
        c = px[x, y]
        d = [max(abs(c[k] - p[k]) for k in range(3)) for p in picks]
        return 0 if d[0] <= d[1] else 1

    def changes(points):
        seen, out = None, []
        for t, (x, y) in enumerate(points):
            v = which(x, y)
            if v is None:
                seen = None
                continue
            if seen is not None and v != seen[1] and t == seen[0] + 1:
                out.append(t)
            seen = (t, v)
        return out

    found = {}
    for axis, lines in (("x", [[(x, 0) for x in range(w)], [(x, h - 1) for x in range(w)]]), ("y", [[(0, y) for y in range(h)], [(w - 1, y) for y in range(h)]])):
        best = max((changes(line) for line in lines), key=len)
        gaps = sorted(b - a for a, b in zip(best, best[1:]))
        if len(gaps) < 2:
            return None
        found[axis] = (gaps[len(gaps) // 2], best[0])
    (sx, phx), (sy, phy) = found["x"], found["y"]
    if abs(sx - sy) > 1 or sx < 2:
        return None
    square = (sx + sy) / 2
    ox, oy = phx % square, phy % square
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (0, h // 2)):
        v = which(x, y)
        if v is not None:
            parity = (math.floor((x - ox) / square) + math.floor((y - oy) / square)) % 2
            return square, ox, oy, v if parity == 0 else 1 - v
    return None


def enclosed_regions(inside: Image.Image, near_pick: list, board) -> tuple[list, list]:
    """The regions (4-connected) of the canvas's colours the drawing encloses: those that follow the
    checkerboard's squares (CHECKER_FIT of their pixels the board's grey there) to clear, as (size,
    box, pixels), and the others kept, as (size, box)."""
    w, h = inside.size
    todo = bytearray(inside.tobytes())
    near0 = near_pick[0].tobytes()
    near1 = near_pick[1].tobytes() if len(near_pick) > 1 else None
    cleared, kept = [], []
    start = todo.find(255)
    while start >= 0:
        todo[start] = 0
        stack, pixels = [start], []
        while stack:
            p = stack.pop()
            pixels.append(p)
            x, y = p % w, p // w
            for q, ok in ((p - 1, x > 0), (p + 1, x < w - 1), (p - w, y > 0), (p + w, y < h - 1)):
                if ok and todo[q]:
                    todo[q] = 0
                    stack.append(q)
        xs = [p % w for p in pixels]
        ys = [p // w for p in pixels]
        box = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
        if board is not None and near1 is not None:
            square, ox, oy, even = board
            fit = 0
            for p, x, y in zip(pixels, xs, ys):
                want = even if (math.floor((x - ox) / square) + math.floor((y - oy) / square)) % 2 == 0 else 1 - even
                fit += bool((near0 if want == 0 else near1)[p])
            if fit >= CHECKER_FIT * len(pixels):
                cleared.append((len(pixels), box, pixels))
                start = todo.find(255, start)
                continue
        kept.append((len(pixels), box))
        start = todo.find(255, start)
    return cleared, kept


def enclosed_mask(size: tuple[int, int], regions: list) -> Image.Image:
    """The regions' pixels as a mask (255)."""
    out = bytearray(size[0] * size[1])
    for _, _, pixels in regions:
        for p in pixels:
            out[p] = 255
    return Image.frombytes("L", size, bytes(out))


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


def shape_of(item: dict) -> str:
    """How a building's kind stands on its footprint (SHAPES): the catalogue's `shape`; a kind on
    water is a hull; any other is a box (walls rising from its footprint's corners). A shape the
    importer does not know is the catalogue's mistake: it stops (tests/artBrief.test.ts checks them)."""
    shape = item.get("shape") or ("hull" if item.get("onWater") else "box")
    if shape not in SHAPES:
        raise ValueError(f"{item['key']}: shape {shape!r} is none of {', '.join(SHAPES)} (catalogue.json)")
    return shape


def column_bottoms(m: Image.Image) -> list[int | None]:
    """For each column, the row under its lowest opaque pixel (None: an empty column)."""
    out = []
    for x in range(m.width):
        box = m.crop((x, 0, x + 1, m.height)).getbbox()
        out.append(box[3] if box else None)
    return out


def lowest_middle(m: Image.Image) -> tuple[float, int]:
    """The middle of a mask's lowest opaque row, and the row under it."""
    box = m.getbbox()
    row = m.crop((0, box[3] - 1, m.width, box[3])).getbbox()
    return (row[0] + row[2]) / 2, box[3]


@dataclass
class Corners:
    """A drawing's footprint as found on its lowest opaque pixels (continuous coordinates): its left,
    bottom (front) and right corners, each side corner on a 2:1 line from the front one (so their
    distance from the frame's diamond along its edges is the footprint's proportion alone), the
    slopes its two lower edges were measured at (rise per px across: 0.5 is 2:1), how many columns
    each was measured over, its opaque box, the share of the columns each edge spans that follow it,
    and whether they are posts' feet."""
    left: tuple[float, float]
    bottom: tuple[float, float]
    right: tuple[float, float]
    slopes: tuple[float, float]
    spans: tuple[int, int]
    box: tuple[int, int, int, int]
    online: tuple[float, float] = (1.0, 1.0)
    posts: bool = False
    hidden: tuple[list[int], list[int]] = ([], [])
    guessed: str = ""

    def usable(self) -> bool:
        """Corners to fit a drawing by: 0.6 of its width apart at least, each lower edge followed over
        ONLINE_MIN of the columns it spans (a side guessed from the other: that one only)."""
        online = [v for v, side in zip(self.online, ("left", "right")) if side != self.guessed]
        return self.right[0] - self.left[0] >= 0.6 * (self.box[2] - self.box[0]) and min(online) >= ONLINE_MIN


def footprint_corners(image: Image.Image) -> Corners | None:
    """The drawing's footprint corners, or None. From the lowest row's middle each lower edge is
    followed outward column by column while a column's lowest opaque pixel stays on the line fitted
    so far (2:1 at first, then the edge's own slope within SLOPE_RANGE: a diamond drawn at another
    angle is followed to its corners and its angle measured, not mistaken for another footprint);
    columns lower than the line (a door step, an outside stair standing out of the wall) are passed
    over, PROTRUDE of the drawing's width at most; an edge ends where columns stop following it (the
    wall's vertical edge rises there). Each edge is then measured with a line of its own (edge_line);
    the front corner is the lowest row's middle, or where the two lines meet when that is more than
    half the tolerance above it (a step under the corner does not lower it; on a drawn corner the
    lowest row is the surer: two lines read on staircases meet a pixel off)."""
    m = mask(image)
    box = m.getbbox()
    if not box:
        return None
    x0, y0, x1, y1 = box
    xb, yb = lowest_middle(m)
    bottoms = column_bottoms(m)
    unit = max(1.0, (x1 - x0) / 64)
    tol = max(2.5, 1.5 * unit)
    patience = max(3, int(2 * unit))
    reach = PROTRUDE * (x1 - x0)

    def walk(step):
        last, misses, under, x = None, 0, [], int(math.floor(xb)) if step < 0 else int(math.ceil(xb)) - 1
        slope, lift, sums, seen = 0.5, 0.0, [0.0] * 5, []
        while 0 <= x < m.width:
            bottom = bottoms[x]
            d = abs((x + 0.5) - xb)
            line = yb - lift - slope * d
            if bottom is not None and abs(bottom - line) <= tol:
                last, misses, under = x, 0, []
                if bottom - line <= tol / 2:  # read on the edge (a protrusion's sloping start is not)
                    r = yb - bottom
                    seen.append((d, r))
                    sums = [v + u for v, u in zip(sums, (1, d, r, d * d, d * r))]
                    n, sd, sr, sdd, sdr = sums
                    if d >= 4 * unit and n * sdd - sd * sd > 0:  # the edge's own line (a staircase's steps do not tilt it), once there is enough of it
                        fitted = (n * sdr - sd * sr) / (n * sdd - sd * sd)
                        slope = min(SLOPE_RANGE[1], max(SLOPE_RANGE[0], fitted))
                        lift = (sr - slope * sd) / n
            elif bottom is not None and bottom > line + tol and len(under) < reach:
                under.append(x)  # lower than the edge: something standing out of the wall, passed over
            else:
                misses += 1
                if misses > patience:
                    break
            x += step
        return last, seen, under  # under: the columns passed over after the last on the edge

    (left, seen_l, under_l), (right, seen_r, under_r) = walk(-1), walk(1)
    if left is None or right is None:
        return None
    xl, xr = left, right + 1
    (cl, ml), (cr, mr) = edge_line(seen_l, tol), edge_line(seen_r, tol)
    xf, yf = xb, yb
    if len(seen_l) >= SLOPE_SPAN and len(seen_r) >= SLOPE_SPAN and ml + mr > 0:
        t = (cl - cr) / (ml + mr)  # where the two edges' lines meet, across from the lowest row's middle
        y = yb - cl + ml * t
        if abs(t) <= 2 * tol and yb - 2 * tol <= y < yb - tol / 2:  # they meet above the lowest row: something under the corner
            xf, yf = xb + t, y
    online = (len(seen_l) / max(1.0, xf - xl), len(seen_r) / max(1.0, xr - xf))
    return Corners((xl, yf - (xf - xl) / 2), (xf, yf), (xr, yf - (xr - xf) / 2), (ml, mr), (len(seen_l), len(seen_r)), box, online,
                   hidden=(under_l, under_r))


def guess_hidden(found: Corners, image: Image.Image, item: dict) -> Corners:
    """A side whose lower edge ends in something standing out of its wall (an outside stair, steps, a
    shadow: columns under the edge with the wall standing over them, to the edge's end) hides its
    corner: put where the other side, read whole, says by the footprint's proportion when the wall
    ends there (its last column rising WALL_RISE of the kind's walls within FOOTPRINT_OFF px at 1:1
    of it), else where the wall ends (a drawing on another footprint: judge_corners measures that
    corner's distance from the diamond), and marked guessed (its slope and its wall not judged)."""
    a, b = item["footprint"]
    m = mask(image)
    x0, _, x1, _ = found.box
    unit = max(1.0, (x1 - x0) / 64)
    need = max(WALL_RISE_MIN, WALL_RISE * item["wall"]) * (x1 - x0) / item["size"][0]

    def walled(cols):
        if len(cols) < 4 * unit:
            return False
        rises = sorted(wall_rise(m, x, x + 1) for x in cols)
        return rises[len(rises) // 2] >= need

    def wall_end(xs) -> int | None:
        return next((x for x in xs if wall_rise(m, x, x + 1) >= need), None)

    (xl, _), (xf, yf), (xr, _) = found.left, found.bottom, found.right
    left, right = walled(found.hidden[0]), walled(found.hidden[1])
    if left and not right and found.spans[1] >= SLOPE_SPAN:
        px1 = (xr - xf) / (16 * b)
        guess, end = xf - (xr - xf) * a / b, wall_end(range(x0, int(xf)))
        if end is not None and abs(end - guess) > FOOTPRINT_OFF * px1:
            guess = end
        return replace(found, left=(guess, yf - (xf - guess) / 2), guessed="left")
    if right and not left and found.spans[0] >= SLOPE_SPAN:
        px1 = (xf - xl) / (16 * a)
        guess, end = xf + (xf - xl) * b / a, wall_end(range(x1 - 1, int(xf), -1))
        if end is not None and abs(end + 1 - guess) > FOOTPRINT_OFF * px1:
            guess = end + 1
        return replace(found, right=(guess, yf - (guess - xf) / 2), guessed="right")
    return found


def edge_line(seen: list[tuple[float, float]], tol: float) -> tuple[float, float]:
    """A lower edge's line, r = c + m d (r: px up from the lowest row, d: px across from its middle):
    least squares over its outer four fifths (a blunt front corner does not bend it), fitted again
    without the columns more than half the tolerance under it (a step's or a stair's foot)."""
    if not seen:
        return 0.0, 0.5
    far = max(d for d, _ in seen)
    pts = [(d, r) for d, r in seen if d >= 0.2 * far] or seen
    c, m = 0.0, 0.5
    for _ in range(2):
        n = len(pts)
        md, mr = sum(d for d, _ in pts) / n, sum(r for _, r in pts) / n
        var = sum((d - md) ** 2 for d, _ in pts)
        if not var:
            return 0.0, 0.5
        m = sum((d - md) * (r - mr) for d, r in pts) / var
        c = mr - m * md
        keep = [(d, r) for d, r in pts if r >= c + m * d - tol / 2]
        if len(keep) == len(pts) or len(keep) < 2:
            break
        pts = keep
    return c, m


def post_corners(image: Image.Image, item: dict) -> Corners | None:
    """Posts' feet as the footprint's corners (an awning, a booth: open below, no lower edge drawn):
    on each side the outermost column whose lowest pixel lies within FOOTPRINT_OFF px (at 1:1, by
    the drawing's width) of a 2:1 line from the lowest point (the front post's foot), with a post
    rising from it (WALL_RISE of its kind's walls); its lower edges' slopes are the feet's. None when
    a side has none."""
    m = mask(image)
    box = m.getbbox()
    if not box:
        return None
    x0, y0, x1, y1 = box
    xb, yb = lowest_middle(m)
    px1 = (x1 - x0) / item["size"][0]
    tol = max(2.5, FOOTPRINT_OFF * px1)
    need = max(WALL_RISE_MIN, WALL_RISE * item["wall"]) * px1
    bottoms = column_bottoms(m)
    feet = {}
    for side, xs in (("left", range(x0, int(xb))), ("right", range(x1 - 1, int(math.ceil(xb)) - 1, -1))):
        for x in xs:  # from the outside in: the outermost foot
            bottom = bottoms[x]
            if bottom is not None and abs(bottom - (yb - abs(x + 0.5 - xb) / 2)) <= tol and wall_rise(m, x, x + 1) >= need:
                feet[side] = (x, bottom)
                break
    if len(feet) < 2:
        return None
    (xl, bl), (xr, br) = feet["left"], feet["right"]
    xr += 1
    slopes = ((yb - bl) / max(1.0, xb - xl), (yb - br) / max(1.0, xr - xb))
    return Corners((xl, yb - (xb - xl) / 2), (xb, yb), (xr, yb - (xr - xb) / 2), slopes, (SLOPE_SPAN, SLOPE_SPAN), box, posts=True)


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


def round_radii(item: dict) -> tuple[float, float]:
    """The circle inscribed in a footprint, as it shows at 1:1: its ellipse's half-width and half-height."""
    r = min(item["footprint"]) / 2
    return 16 * math.sqrt(2) * r, 8 * math.sqrt(2) * r


def round_fit(image: Image.Image, item: dict) -> tuple[float, float]:
    """A round tent's scale (frame px a px of the drawing) and its wall's middle across the drawing:
    its wall is as wide as the circle inscribed in its footprint, measured where nothing else is as
    wide (ROUND_BAND of its height over the circle's front point: under the eaves, over the circle's
    front), its narrowest row there."""
    RX, RY = round_radii(item)
    wall = item["wall"]
    m = mask(image)
    x0, y0, x1, y1 = m.getbbox()
    s = (RY + item["height"]) / max(1, y1 - y0)  # a first guess: from its foot to its top
    xm = (x0 + x1) / 2
    for _ in range(4):
        lo, hi = y1 - (RY + ROUND_BAND[1] * wall) / s, y1 - (RY + ROUND_BAND[0] * wall) / s
        rows = []
        for y in range(max(y0, math.floor(lo)), min(y1, math.ceil(hi) + 1)):
            row = m.crop((0, y, m.width, y + 1)).getbbox()
            if row:
                rows.append((row[2] - row[0], (row[0] + row[2]) / 2))
        if not rows:
            break
        width = min(r[0] for r in rows)
        middles = sorted(r[1] for r in rows if r[0] <= width * 1.02)
        xm = middles[len(middles) // 2]
        s = 2 * RX / width
    return s, xm


def pole_foot(image: Image.Image) -> tuple[float, float, float]:
    """A pole's foot on a drawing: under its lowest pixels, raised to the centre of the base it stands
    in (the base's diamond read on its lowest pixels; a pole with none, its own foot), and that
    base's width (px across on the drawing)."""
    m = mask(image)
    found = footprint_corners(image)
    if found is None:
        xb, yb = lowest_middle(m)
        return xb, yb, 0.0
    (xl, _), (xf, yf), (xr, _) = found.left, found.bottom, found.right
    return (xl + xr) / 2, yf - (xr - xl) / 4, xr - xl


def set_down(drawing: Image.Image, item: dict, x: int) -> int:
    """The row a hull's drawing goes at, x px from the frame's left: as low as it goes with nothing
    below the footprint's two lower edges (its lowest pixels on them)."""
    h = item["size"][1]
    a = item["footprint"][0]
    room = [h - abs(x + i + 0.5 - 16 * a) / 2 + 1 - bottom for i, bottom in enumerate(column_bottoms(mask(drawing)))
            if bottom is not None and 0 <= x + i < item["size"][0]]
    return math.floor(min(room)) if room else h - drawing.height


def watery(r: int, g: int, b: int) -> bool:
    """A water colour: blue-green and not dark (an ink is dark)."""
    return b >= r + 40 and g >= r + 20 and max(g, b) >= 110


@dataclass
class Fit:
    """How a building's drawing met its frame (wrong_footprint() judges it): its shape (SHAPES); its
    footprint corners' distance from the diamond (px at 1:1, by corner; fitted by its width: its
    front corner's from the anchor) and the part of it along the edge (`along`: the footprint's
    proportion); the shape it was drawn on (a x b, when found); its lower edges' slopes and their
    side corners' distance from 2:1 at 1:1 by them (`tilts`, + above); `angle` when that is a
    diamond drawn at another angle (ANGLE_PX); the corners with no wall rising from them (`bare`:
    px at 1:1, a ground plate or a shadow); a corner hidden by something standing out of its wall
    below its lower edge (`hidden`: how far across that goes at 1:1, guess_hidden); a ground plate
    under a pole or a round tent (`plate`, its width at 1:1); a hull drawn on water (`water`, its
    share) or turned (`turned`: the axis it lies along); the opaque pixels it had at 1:1 and those
    cut at the frame's sides or below it."""
    shape: str = "box"
    total: int = 0
    off: dict[str, float] = field(default_factory=dict)
    along: dict[str, float] = field(default_factory=dict)
    drawn: tuple[int, int] | None = None
    cut: dict[str, int] = field(default_factory=dict)
    corners: bool = True
    slopes: tuple[float, float] | None = None
    tilts: tuple[float, float] | None = None
    angle: tuple[float, float] | None = None
    bare: dict[str, float] = field(default_factory=dict)
    hidden: dict[str, float] = field(default_factory=dict)
    plate: float = 0.0
    water: float = 0.0
    turned: str = ""
    how: str = ""


def angled(tilts: tuple[float, float]) -> bool:
    """Two side corners off 2:1 on the same side, ANGLE_PX px on average at 1:1 and each half of it at
    least: a diamond drawn at another angle."""
    tl, tr = tilts
    return tl * tr > 0 and (abs(tl) + abs(tr)) / 2 >= ANGLE_PX and min(abs(tl), abs(tr)) >= ANGLE_PX / 2


def thirty(slopes) -> bool:
    """Both lower edges rising as true isometric's 30 degrees does (0.58), within ISO_BAND."""
    return all(ISO_BAND[0] <= v <= ISO_BAND[1] for v in slopes)


def iso_note(slopes) -> str:
    return " (true isometric's 30 degrees rises 0.58: draw at 2:1, 26.57 degrees, for an exact fit)" if thirty(slopes) else ""


def judge_corners(image: Image.Image, found: Corners, item: dict, s: float, fit: Fit, fixes: list[str]) -> None:
    """What the corners found on a drawing (at s px of the frame a px of it) say: whether a wall rises
    from each side corner (WALL_RISE: a ground plate's or a shadow's corners have none), whether its
    lower edges are at 2:1 (each read over SLOPE_SPAN columns at least: its side corner's distance
    from 2:1 at 1:1, and the two together drawn at another angle: ANGLE_PX), and how far each side
    corner is from the frame's diamond at 1:1, along the edge (the footprint's proportion: the front
    corner's place between them) and across it (its edge's slope)."""
    a, b = item["footprint"]
    (xl, _), (xf, _), (xr, _) = found.left, found.bottom, found.right
    m = mask(image)
    inside = max(1, round(CORNER_IN / s))
    need = max(WALL_RISE_MIN, WALL_RISE * item["wall"])
    for name, cols in (("left corner", (int(xl), int(xl) + inside)), ("right corner", (int(xr) - inside, int(xr)))):
        rise = wall_rise(m, *cols) * s
        if rise < need and not name.startswith(found.guessed or "-"):
            fit.bare[name] = rise
    sides = (s * (xf - xl), s * (xr - xf))  # each lower edge's length across, at 1:1
    read = [n >= SLOPE_SPAN and side != found.guessed for n, side in zip(found.spans, ("left", "right"))]
    if found.guessed:
        hidden = found.hidden[0 if found.guessed == "left" else 1]
        fit.hidden[f"{found.guessed} corner"] = len(hidden) * s
        fixes.append(f"its {found.guessed} corner hidden by something standing out of its wall below the footprint's lower edge ({len(hidden) * s:.0f} px "
                     f"across at 1:1: an outside stair, steps, a shadow?): taken by its {'right' if found.guessed == 'left' else 'left'} edge and where its wall "
                     "ends; what stands out below the lower edges is cut (draw it inside the diamond)")
    slopes = tuple(v if r else 0.5 for v, r in zip(found.slopes, read))
    tilts = tuple((v - 0.5) * side for v, side in zip(slopes, sides))
    fit.slopes, fit.tilts = slopes, tilts
    if all(read) and angled(tilts):
        fit.angle = slopes
    elif max(abs(t) for t in tilts) > TILT_NOTE:
        fixes.append(f"its lower edges rise {slopes[0]:.2f} and {slopes[1]:.2f} px per px across (2:1 is 0.50): its side corners "
                     f"{abs(tilts[0]):.1f} and {abs(tilts[1]):.1f} px off 2:1 at 1:1" + iso_note(slopes))
    for name, side, slope, want in (("left corner", sides[0], slopes[0], 16 * a), ("right corner", sides[1], slopes[1], 16 * b)):
        along, across = want - side, want / 2 - slope * side
        off = math.hypot(along, across)
        fit.off[name], fit.along[name] = off, along
        if off > 1:
            fixes.append(f"its {name} is {off:.1f} px off the diamond" + (f" (the drawing's footprint is not {a} x {b} as drawn)" if abs(along) >= abs(across)
                                                                         else " (its lower edge is not at 2:1)"))
    # The footprint as drawn, by where the front corner lies between the side corners; none named when
    # a side corner is more than FOOTPRINT_OFF px off 2:1 across its edge: that edge is not a wall's
    # foot but something flatter (a soft shadow cast beside the wall, 0.2 to 0.3 px per px), its end
    # not the wall's corner (a 4 x 2 with a shadow read 5 x 1). A sloppy 2:1 edge or 30 degrees
    # (2 to 3 px: past TILT_NOTE's warning) still names it.
    if max(abs(t) for t in tilts) <= FOOTPRINT_OFF:
        drawn_a = min(a + b - 1, max(1, round((xf - xl) / (xr - xl) * (a + b))))
        fit.drawn = (drawn_a, a + b - drawn_a)


def width_checks(image: Image.Image, found: Corners | None, item: dict, s: float, fit: Fit, fixes: list[str]) -> None:
    """A box fitted by its width: what its lower edges, where they show, say against that. Both read
    and drawn at another angle (ANGLE_PX over its footprint's own edges): held; an edge reaching a
    wall that says another scale than the width's by more than WIDTH_SCALE_OFF: a warning (something
    wider than its footprint set the width)."""
    if found is None:
        return
    a, b = item["footprint"]
    if min(found.spans) >= SLOPE_SPAN:
        tilts = tuple((v - 0.5) * side for v, side in zip(found.slopes, (16 * a, 16 * b)))
        fit.slopes, fit.tilts = found.slopes, tilts
        if angled(tilts):
            fit.angle = found.slopes
    m = mask(image)
    inside = max(1, round(CORNER_IN / s))
    need = max(WALL_RISE_MIN, WALL_RISE * item["wall"])
    (xl, _), (xf, _), (xr, _) = found.left, found.bottom, found.right
    for name, length, want, cols, n in (("left", xf - xl, 16 * a, (int(xl), int(xl) + inside), found.spans[0]),
                                        ("right", xr - xf, 16 * b, (int(xr) - inside, int(xr)), found.spans[1])):
        if n >= SLOPE_SPAN and length > 0 and wall_rise(m, *cols) * s >= need:
            ratio = want / (length * s)
            if abs(ratio - 1) > WIDTH_SCALE_OFF:
                fixes.append(f"fitted by its width it comes in {abs(ratio - 1):.0%} {'smaller' if ratio > 1 else 'larger'} than its {name} lower edge says "
                             f"(that edge {length * s:.0f} px across at 1:1, its footprint's {want}): something wider than its footprint set its width "
                             "(eaves, an awning, steps, a quay?): check it against its page")


def fit_building(image: Image.Image, item: dict, fixes: list[str], fit: Fit) -> tuple[Image.Image, str | None]:
    """A delivery of another size, scaled and placed by its shape (SHAPES): a box so its footprint's
    corners land on the frame's diamond (or its posts' feet; when neither is found, by its width: its
    front corner, its lowest point, then judged against the anchor); a hull across the frame, set
    down onto the footprint's lower edges; a pole by its height, its foot on the footprint's centre;
    a round tent by its wall, its foot on its circle's front point. With it, a reason to hold it for
    a redraw when that cuts more than TOO_TALL of it above the frame (a roof clipped is not a fix:
    the drawing's proportions are not the frame's); bring() gives it with wrong_footprint()'s, when
    there is one. `fit` gets what wrong_footprint() judges."""
    w, h = item["size"]
    a, b = item["footprint"]
    box = opaque_box(image)
    x0, y0, x1, y1 = box
    cy = h - 4 * (a + b)  # the footprint's centre's row, at 1:1
    ref = None  # a point of the drawing and where it goes in the frame
    if fit.shape == "hull":
        s = w / (x1 - x0)
        how = "by its hull's length (stern to bow across the frame), set down onto the footprint's lower edges"
    elif fit.shape == "pole":
        xf, yf, base = pole_foot(image)
        s = item["height"] / max(1.0, yf - y0)
        how = "by its height over its foot, its foot on the footprint's centre"
        ref = (xf, yf, w / 2, cy)
        fit.plate = base * s if base * s > POLE_BASE * w else 0.0
    elif fit.shape == "round":
        s, xm = round_fit(image, item)
        how = "by its wall's width (the circle inscribed in its footprint), its foot on the circle's front point"
        ref = (xm, y1, w / 2, cy + round_radii(item)[1])
        found = footprint_corners(image)
        if found and found.usable() and min(found.spans) >= SLOPE_SPAN and all(0.4 <= v <= 0.65 for v in found.slopes):
            fit.plate = (found.right[0] - found.left[0]) * s
    else:
        found = footprint_corners(image)
        if found is not None:
            found = guess_hidden(found, image, item)
        if found is None or not found.usable():
            posts = post_corners(image, item)
            if posts is not None and posts.usable():
                found = posts
        if found is not None and found.usable():
            s = w / (found.right[0] - found.left[0])
            how = "by its posts' feet" if found.posts else "by its footprint's corners"
            ref = (*found.bottom, 16 * a, h)
            judge_corners(image, found, item, s, fit, fixes)
        else:
            s = w / (x1 - x0)
            how = "by its width (its footprint's corners not found: check the drawing against the page)"
            ref = (x0, y1, 0, h)
            fit.corners = False
            front = (lowest_middle(mask(image))[0] - x0) * s  # its lowest point, the front corner, where the width puts it
            fit.off["front corner"] = abs(front - 16 * a)
            if fit.off["front corner"] > 1:
                fixes.append(f"its front corner (its lowest point) is {fit.off['front corner']:.1f} px off the anchor (fitted by its width)")
            width_checks(image, found, item, s, fit, fixes)
    fit.how = how.split(" (")[0].split(",")[0]
    crop = image.crop(box)
    sw, sh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
    scaled = scale(crop, sw, sh)
    fixes.append(f"scaled from {image.width} x {image.height} {how}, x{s:.3f}")
    if ref is None:
        x = (w - sw) // 2
        y = set_down(scaled, item, x)
    else:
        ix, iy, fx, fy = ref
        x, y = round(fx - (ix - x0) * s), round(fy - (iy - y0) * s)
    frame, lost = place(scaled, w, h, x, y)
    total = opaque_count(scaled)
    fit.total = total
    fit.cut.update({k: v for k, v in lost.items() if k != "above" and v})
    if lost["above"] > TOO_TALL * total:
        top = h - y  # how tall it stands over the frame's foot, at 1:1
        return frame, (f"too tall for its footprint: fitted {fit.how}, it stands {top} px over the frame's foot where "
                       f"the frame has {h} px, and {lost['above']} px ({lost['above'] / total:.0%}) of it would be cut above the frame. Redraw it at most "
                       f"{h} px tall over its {w} px width at 1:1 ({4 * w} x {4 * h} at x4: height / width {h / w:.2f}, this drawing {top / w:.2f}): "
                       f"walls {item['wall']} px and roof {item['roof']} px over the footprint's diamond (its page)")
    report_lost(lost, fixes)
    box = opaque_box(frame)
    if fit.shape == "box" and box and box[1] > 0:
        fixes.append(f"padded: {box[1]} empty rows over it (the drawing is lower than its frame's {item['height']} px)")
    return frame, None


def anchor_building(frame: Image.Image, item: dict, fixes: list[str], fit: Fit) -> Image.Image:
    """A drawing at the frame's size put where its shape stands, or left within 1 px of it: a box's
    bottom corner on the anchor; a hull set down onto the footprint's lower edges; a pole's foot on
    the footprint's centre; a round tent's foot on its circle's front point, its wall in the middle."""
    w, h = item["size"]
    a, b = item["footprint"]
    m = mask(frame)
    if fit.shape == "hull":
        dx, dy = 0, set_down(frame, item, 0)
        what = "its hull set down onto the footprint's lower edges"
    elif fit.shape == "pole":
        xf, yf, _ = pole_foot(frame)
        dx, dy = round(w / 2 - xf), round(h - 4 * (a + b) - yf)
        what = f"its foot was at ({xf:g}, {yf:g}), put on the footprint's centre ({w / 2:g}, {h - 4 * (a + b)})"
    elif fit.shape == "round":
        _, xm = round_fit(frame, item)
        y1 = m.getbbox()[3]
        foot = h - 4 * (a + b) + round_radii(item)[1]
        dx, dy = round(w / 2 - xm), round(foot - y1)
        what = f"its foot was at ({xm:g}, {y1}), put on its circle's front point ({w / 2:g}, {foot:.0f})"
    else:
        xb, yb = lowest_middle(m)
        dx, dy = round(16 * a - xb), h - yb
        if abs(16 * a - xb) <= 1 and dy <= 1:
            return frame
        what = f"its bottom corner was at ({xb:g}, {yb}), put on ({16 * a}, {h})"
    if abs(dx) <= 1 and abs(dy) <= 1:
        return frame
    moved, lost = place(frame, w, h, dx, dy)
    fixes.append(f"anchor: {what}, moved by ({dx}, {dy})")
    report_lost(lost, fixes)
    fit.cut.update({k: v for k, v in lost.items() if v})
    return moved


def judge_hull(frame: Image.Image, item: dict, fit: Fit) -> None:
    """A hull at 1:1: drawn on water (the lowest WATER_DEPTH px of its columns more than WATER_SHARE
    water-coloured), or turned (its lowest point, the end nearest the viewer, TURNED of the width on
    the wrong side)."""
    w, h = item["size"]
    a, b = item["footprint"]
    m = mask(frame)
    box = m.getbbox()
    if not box:
        return
    px = frame.load()
    seen = wet = 0
    for x, bottom in enumerate(column_bottoms(m)):
        for y in range(max(0, (bottom or 0) - WATER_DEPTH), bottom or 0):
            r, g, bl, al = px[x, y]
            if al >= ALPHA_CUT:
                seen += 1
                wet += watery(r, g, bl)
    if seen and wet > WATER_SHARE * seen:
        fit.water = wet / seen
    if a != b and (lowest_middle(m)[0] - w / 2) * (1 if a > b else -1) < -TURNED * w:
        fit.turned = "j" if a > b else "i"


def too_low(frame: Image.Image, item: dict, fit: Fit, fixes: list[str], fitted: bool, how: str) -> str | None:
    """How high the drawing rises over its footprint's centre at 1:1 against its kind's height: a
    fitted box short by more than TOO_LOW is held (the reason), any drawing but a pole short by
    LOW_NOTE or more is reported."""
    w, h = item["size"]
    a, b = item["footprint"]
    box = opaque_box(frame)
    if not box or fit.shape == "pole":
        return None
    rise = h - 4 * (a + b) - box[1]
    height = item["height"]
    short = 1 - rise / height
    if fitted and fit.shape == "box" and short > TOO_LOW:
        return (f"too low for its footprint: fitted {how}, it rises {rise} px over its footprint's middle where its kind rises {height} "
                f"(walls {item['wall']} and roof {item['roof']} over the diamond): {rise / height:.0%} of its height, its frame's top {box[1]} rows empty. "
                f"Drawn on a bigger footprint than its {a} x {b}, or on a plinth, a base or steps wider than its footprint (its corners found on them)? "
                f"Redraw it on a {a} x {b} footprint filling its frame, {w} x {h} px at 1:1 ({4 * w} x {4 * h} at x4: height / width {h / w:.2f}), "
                "everything it stands on inside the diamond")
    if short >= LOW_NOTE:
        fixes.append(f"LOW: it rises {rise} px over its footprint's middle where its kind rises {height} ({rise / height:.0%}): "
                     "drawn on a bigger footprint, or something under it wider than its footprint (a plinth, a base)? Check it against its page")
    return None


def wrong_footprint(item: dict, fit: Fit, mirror: str | None = None) -> str | None:
    """Why a building's drawing is held for a redraw on its own footprint, with what to draw; None
    when it is not. A box, in order, each one hiding the next (what follows it cannot be read from
    it): a side corner with no wall rising from it (a ground plate or a shadow under the drawing:
    WALL_RISE), its diamond drawn at another angle (ANGLE_PX), then a corner more than FOOTPRINT_OFF
    off the frame's diamond (fitted by its width: its front corner off the anchor) and more than
    FOOTPRINT_CUT of it cut where the footprint ends. A hull: drawn on water, turned, cut; a pole and
    a round tent: on a ground plate, cut."""
    w, h = item["size"]
    a, b = item["footprint"]
    cut = sum(fit.cut.values())
    cut_why = None
    if fit.total and cut > FOOTPRINT_CUT * fit.total:
        where = ", ".join(f"{v} px {k}" for k, v in fit.cut.items() if v)
        cut_why = f"{cut} px of its {fit.total} ({cut / fit.total:.0%}, more than {FOOTPRINT_CUT:.0%}) cut where its frame or its footprint ends: {where}"
    if fit.shape == "hull":
        why = []
        if fit.water:
            why.append(f"drawn on water: its lowest pixels are {fit.water:.0%} the colour of water (a sea, ripples or a patch of water round the hull), so "
                       "its size and its waterline cannot be read from it; the stage draws the water")
        if fit.turned:
            why.append(f"drawn turned: its lowest point (the end nearest the viewer) is on the {'left' if a > b else 'right'} where a {a} x {b} hull's is on "
                       f"the {'right' if a > b else 'left'}: its long axis is drawn along {fit.turned}, its kind's along {'i' if a > b else 'j'}"
                       + (f" (drawn so, it is {mirror}: deliver it under that name)" if mirror else ""))
        if cut_why:
            why.append(cut_why)
        if not why:
            return None
        return ("; ".join(why) + f". Redraw it as the hull alone on transparency, its long axis along {'i' if a > b else 'j'} as on its page: at 1:1 it spans the "
                f"frame's {w} px from stern to bow (the spur included), its waterline on the footprint's two lower edges (its bottom corner {16 * a} px from the "
                f"left, on the frame's foot), oars and yards above them, nothing of the sea ({4 * w} x {4 * h} at x4)")
    if fit.shape in ("pole", "round"):
        why = []
        if fit.plate and fit.shape == "pole":
            why.append(f"drawn on a ground plate: the base under its pole is {fit.plate:.0f} px wide at 1:1, where a pole's base is at most {POLE_BASE * w:.0f} "
                       f"(its tile {w})")
        elif fit.plate:
            why.append(f"drawn on a ground plate: its lowest pixels are a diamond's two straight edges ({fit.plate:.0f} px across at 1:1), not a round "
                       "tent's foot, so its size cannot be read from it")
        if cut_why:
            why.append(cut_why)
        if not why:
            return None
        if fit.shape == "pole":
            return ("; ".join(why) + f". Redraw it as a pole at its footprint's centre: at 1:1 its foot at ({w // 2}, {h - 4 * (a + b)}), rising "
                    f"{item['height']} px to the frame's row {4 * (a + b)}, its pennant within the frame's {w} px, a base (if any) narrower than "
                    f"{POLE_BASE * w:.0f} px, no ground plate, no shadow ({4 * w} x {4 * h} at x4)")
        RX, RY = round_radii(item)
        return ("; ".join(why) + f". Redraw it as a round tent on the circle inscribed in its {a} x {b} footprint: at 1:1 its wall {2 * RX:.0f} px wide, "
                f"its foot's front point at ({w // 2}, {h - 4 * (a + b) + RY:.0f}), its wall rising {item['wall']} and its roof {item['roof']} px, nothing "
                f"drawn below the footprint's lower edges (no ground plate, no ropes or pegs outside them) ({4 * w} x {4 * h} at x4)")
    if fit.bare:
        need = max(WALL_RISE_MIN, WALL_RISE * item["wall"])
        what = (" and ".join(f"its {k} ({v:.0f} px)" for k, v in fit.bare.items()))
        head = (f"drawn on a ground plate or with a shadow under it: no wall rises from {what} at 1:1, where its walls rise {item['wall']} px "
                f"(at least {need:g} asked), so the corners found on its lowest pixels are not its walls'")
    elif fit.angle:
        tl, tr = fit.tilts
        named = ("true isometric's 30 degrees, each edge rising 0.58" if thirty(fit.angle)
                 else "steeper than 2:1" if tl > 0 else "flatter than 2:1")
        head = (f"its footprint's diamond is drawn off the game's 2:1 angle: its lower edges rise {fit.angle[0]:.2f} and {fit.angle[1]:.2f} px per px "
                f"across ({named}) where the game's rise 0.50, its side corners {abs(tl):.1f} and {abs(tr):.1f} px {'above' if tl > 0 else 'below'} a 2:1 "
                f"diamond's at 1:1 (both the same way, {ANGLE_PX:g} px or more on average: another angle, not a slip), so its size and footprint cannot be read from it. Draw the diamond "
                "at 2:1 (26.57 degrees, not 30), each lower edge rising 1 px for 2 px across")
    else:
        why = []
        off = {k: v for k, v in fit.off.items() if v > FOOTPRINT_OFF}
        if off and not fit.corners:
            why.append(f"its footprint's corners were not found on its lowest pixels (no lower edge and no posts' feet show: a shadow, a ground plate or "
                       f"something drawn below its lower edges?), and fitted by its width its front corner (its lowest point) lands "
                       f"{off['front corner']:.1f} px off the anchor (more than {FOOTPRINT_OFF:g})")
        elif off:
            worst = max(off, key=off.get)
            if abs(fit.along.get(worst, 0.0)) * 2 >= off[worst]:
                drawn = f", as drawn about {fit.drawn[0]} x {fit.drawn[1]}" if fit.drawn and fit.drawn != (a, b) else ""
                why.append(" and ".join(f"its {k} {v:.1f} px" for k, v in off.items()) + f" off the frame's diamond (more than {FOOTPRINT_OFF:g}{drawn})")
            else:
                why.append(" and ".join(f"its {k} {v:.1f} px" for k, v in off.items()) + f" off the frame's diamond (more than {FOOTPRINT_OFF:g}): its lower "
                           f"edges rise {fit.slopes[0]:.2f} and {fit.slopes[1]:.2f} px per px across where 2:1 rises 0.50, so its corners are not where "
                           f"a {a} x {b} diamond has them")
        if cut_why and not fit.corners and not off:
            # All of it cut under its lower edges: what hid its corners is likely what was cut there (a ground slab, a shadow).
            under = {k for k, v in fit.cut.items() if v} <= {"below", "under the footprint's lower edges"}
            cut_why += ("; its footprint's corners not found" + (" on its lowest pixels (a shadow, a ground plate or something drawn below its "
                                                                 "lower edges?)" if under else "") + ", fitted by its width")
        if cut_why:
            why.append(cut_why)
        if not why:
            return None
        if fit.hidden and fit.corners and not off and cut_why:
            # Its corners are its footprint's, one of them hidden by something standing out of its wall below its lower edge (guess_hidden):
            # what is cut is that, not another footprint. A soft shadow cast beside a wall reads so (its columns under the edge, the wall over them).
            corner, across = next(iter(fit.hidden.items()))
            head = (f"drawn on a ground plate or with a shadow under it, or with steps or an outside stair standing out of its walls: its walls stand on "
                    f"its {a} x {b} footprint (its corners within {FOOTPRINT_OFF:g} px of the diamond), but what lies below its lower edges hides its "
                    f"{corner} ({across:.0f} px across at 1:1); {cut_why}")
        else:
            head = f"drawn on another footprint than its {a} x {b}: " + "; ".join(why)
    return (head + f". Redraw it on a {a} x {b} footprint: at 1:1 the footprint's diamond is {w} px wide on the frame's foot, its bottom corner "
            f"{16 * a} px from the left, its left corner {8 * a} px and its right corner {8 * b} px above the bottom ({4 * w} x {4 * h} at x4, the "
            "diamond as on its page), walls rising from its corners, nothing drawn below its two lower edges (no ground plate, no shadow, the "
            "steps and an outside stair inside the diamond)")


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
    over: list[str] = field(default_factory=list)  # the key's files read before it, held or refused ("`a.png` held: too tall")

    @property
    def came_from(self) -> str:
        """The report's "from": its file, and those of its key held or refused before it came in."""
        return f"`{self.source}`" + (f" ({'; '.join(self.over)})" if self.over else "")


def exact_factor(image: Image.Image, w: int, h: int) -> int | None:
    if image.width % w == 0 and image.height % h == 0 and image.width // w == image.height // h:
        return image.width // w
    return None


def diamond_width(found: Corners, width: int, a: int, b: int, edge: int = 1) -> tuple[float, float]:
    """The width of a footprint's diamond found on a canvas `width` px wide (its side corners', or its
    posts' feet's, distance across), and the factor its reading error is multiplied by: a side corner
    within `edge` px of the canvas's edge (the drawing cut there: one shifted on its canvas; `edge`, a
    pixel of the drawing at x4, the canvas's edge column alone at MODEL_K and more) put by the other
    side at the footprint's proportion a : b, the half read times (a + b) / that side (the factor);
    both on it, the canvas's width (1)."""
    (xl, _), (xf, _), (xr, _) = found.left, found.bottom, found.right
    cut_left, cut_right = xl < edge, xr > width - edge
    if cut_left and not cut_right:
        return (xr - xf) * (a + b) / b, (a + b) / b
    if cut_right and not cut_left:
        return (xf - xl) * (a + b) / a, (a + b) / a
    return xr - xl, 1.0


def exact_misfit(image: Image.Image, item: dict, k: int) -> str | None:
    """Why a canvas exactly k times a building's frame is not a drawing at xk but a canvas filled at
    will (CANVAS_OFF, EXACT_SCALE, EXACT_PX, CORNER_PX: the drawing does not fill its frame there), or
    None. EXACT_PX and CORNER_PX, and a corner cut within a pixel of the drawing of the canvas's edge,
    are a drawing's at x4 (under MODEL_K); on an image model's canvas the width is read to 2 %, a
    corner cut only on the canvas's edge column."""
    w, h = item["size"]
    a, b = item["footprint"]
    shape = shape_of(item)
    x0, y0, x1, y1 = (v / k for v in opaque_box(image))
    centre = h - 4 * (a + b)
    if shape == "pole":
        xf, yf, _ = pole_foot(image)
        off = math.hypot(xf / k - w / 2, yf / k - centre)
        return f"its pole's foot is {off:.1f} px from its footprint's centre at 1:{k}" if off > CANVAS_OFF else None
    if shape == "round":
        RX, RY = round_radii(item)
        s, xm = round_fit(image, item)
        wide = 2 * RX / (s * k)
        if max(abs(wide - 2 * RX), abs(xm / k - w / 2), abs(y1 - (centre + RY))) > CANVAS_OFF:
            return (f"its tent's wall is {wide:.1f} px wide at 1:{k} (the circle's {2 * RX:.0f}), its foot at ({xm / k:.1f}, {y1:.1f}) "
                    f"(the circle's front point ({w / 2:g}, {centre + RY:.0f}))")
        return None
    if h - y1 > CANVAS_OFF:
        return f"its foot is {h - y1:.1f} px over the frame's foot at 1:{k} (its drawing {x1 - x0:.0f} x {y1 - y0:.0f} px in its {w} x {h} frame)"
    wide, what, factor = x1 - x0, "its hull is" if shape == "hull" else "its drawing is", 1.0
    art = k < MODEL_K  # an artist's drawing at x4 (a pixel of it k px), not an image model's canvas
    if shape == "box":
        found = footprint_corners(image)
        posts = None if found and found.usable() else post_corners(image, item)
        if found and found.usable():
            wide, factor = diamond_width(found, image.width, a, b, k if art else 1)
            wide, what = wide / k, "its footprint's diamond is"
        elif posts:
            wide, factor = diamond_width(posts, image.width, a, b, k if art else 1)
            wide, what = wide / k, "its posts' feet are"
    if not art:
        tol = EXACT_SCALE * w
    elif factor == 1:
        tol = max(EXACT_SCALE * w, EXACT_PX)
    else:
        tol = max(EXACT_SCALE * w, CORNER_PX * (factor + 1))
    if abs(wide - w) > tol:
        cut = "" if factor == 1 else f", read through its side corner cut by the canvas's edge (x{factor:.2f})"
        return f"{what} {wide:.1f} px wide at 1:{k}, not {w} (within {tol:.1f}{cut})"
    return None


def ground_tile(item: dict) -> bool:
    w, h = item["size"]
    return item["group"] in ("floor", "zone frame") and [w, *item["anchor"]] == [32, 16, h - 16]


class TooTall(str):
    """bring()'s answer for a building drawn too tall for its frame: held for a redraw (IMPORT.md)."""


class TooLow(str):
    """bring()'s answer for a building drawn too low for its footprint (TOO_LOW): held for a redraw (IMPORT.md)."""


class WrongFootprint(str):
    """bring()'s answer for a building drawn on another footprint than its kind's: held for a redraw (IMPORT.md)."""


class Room(NamedTuple):
    """Where fit_thing() puts a drawing that is not a building (fit_room): the box x0, y0, x1, y1
    (x1, y1 excluded) of its frame at 1:1 the drawing is scaled into, its proportions kept (the
    smaller of the two ratios, so it fits inside); `words`, the report's for it; `centred`: in the
    box's middle both ways, else standing on its bottom row (y1 - 1); `on_anchor`: across, its
    middle on the anchor's column (kept inside the frame), else on the box's middle; `cover`: cut to
    the box's proportions about its middle and scaled to fill the whole box instead (the backdrop,
    which the engine tiles: a transparent band would show as a stripe)."""
    x0: int
    y0: int
    x1: int
    y1: int
    words: str
    centred: bool
    on_anchor: bool
    cover: bool = False

    @property
    def size(self) -> tuple[int, int]:
        return self.x1 - self.x0, self.y1 - self.y0


def fit_room(item: dict, current: Image.Image | None) -> Room:
    """The room a delivery that is not a building fills, when it is not taken as drawn (pure: the
    catalogue's item and the drawing `current_of()` gives for it): the backdrop, its whole frame,
    covered (its middle kept); a floor or terrain cell, its whole frame, in its middle; a zone
    frame, its `room` in the catalogue (record_rooms: the box its drawing filled before any
    delivery, the game's placement of it), standing on that box's bottom row, or without one the
    box its current drawing fills (alpha 50 % and up: a delivery in other proportions would shrink
    it for good, so the catalogue records it once); a ground frame, its whole frame on the frame's
    foot; anything else with an anchor below its top (a kit piece), the frame down to the anchor's
    row, standing on it, centred on the anchor; a frame anchored at its top-left, its whole frame, in
    its middle."""
    w, h = item["size"]
    ax, ay = item["anchor"]
    if item["key"] == "terrainBackdrop":
        return Room(0, 0, w, h, "covering its frame (the engine tiles it: no transparent band)", True, False, True)
    if item["group"] in ("floor", "terrain"):
        return Room(0, 0, w, h, "in the middle of its frame", True, False)
    if item.get("room"):
        x0, y0, x1, y1 = item["room"]
        return Room(x0, y0, x1, y1, f"in its room ({x1 - x0} x {y1 - y0} at ({x0}, {y0}), the catalogue's `room`)", False, False)
    box = opaque_box(current) if current is not None else None
    if box:
        x0, y0, x1, y1 = box
        return Room(x0, y0, x1, y1, f"in the box its current drawing fills ({x1 - x0} x {y1 - y0} at ({x0}, {y0}))", False, False)
    if ground_tile(item):
        return Room(0, 0, w, h, "on the frame's foot", False, True)
    if ay > 0:
        return Room(0, 0, w, min(h, ay + 1), f"its base on the anchor's row ({min(h, ay + 1) - 1})", False, True)
    return Room(0, 0, w, h, "in the middle of its frame", True, False)


def current_drawings(zone_id: str, root: Path = ROOT) -> dict[str, Image.Image]:
    """The zone's frames as the first bank (BANKS[0]) draws them now, by name: what a zone frame's
    delivery is fitted to (fit_room, through current_of)."""
    bank = root / ART / BANKS[0]
    zone = json.loads((bank / "manifest.json").read_text(encoding="utf-8"))["zones"][zone_id]
    return frames_of(bank / zone["image"], zone["frames"])


def current_of(item: dict, drawings: dict[str, Image.Image]) -> Image.Image | None:
    """The current drawing bring() and fit_room() take for an item: a zone frame's (target `zone`), from
    current_drawings(); None for any other target."""
    return drawings.get(item["key"]) if item["target"] == "zone" else None


CATALOGUE_ITEM = re.compile(r'^  \{"key": ')


def record_rooms(catalogue_path: Path, root: Path = ROOT) -> tuple[dict[str, list[int]], list[str]]:
    """Each zone frame's room, recorded once in the catalogue (`room`: [x0, y0, x1, y1], x1 and y1
    excluded, written after its `anchor`): the box fit_room() gives it now, from the first bank's
    atlas (the box its drawing fills). A frame that has a room keeps it, and one already delivered
    (the zone's `delivered`) gets none: its drawing is a delivery's, whose proportions may not be the
    room's (record it from the atlas as it was before, by hand). Only those items' lines change (one
    item a line, as the catalogue is written); returns the rooms recorded and the frames skipped,
    each with why. A level's brief records its rooms before its first delivery."""
    text = catalogue_path.read_text(encoding="utf-8")
    catalogue = json.loads(text)
    zone_id = catalogue["zone"]
    bank = root / ART / BANKS[0]
    delivered = set(json.loads((bank / "manifest.json").read_text(encoding="utf-8"))["zones"][zone_id].get("delivered", []))
    drawings = current_drawings(zone_id, root)
    recorded: dict[str, list[int]] = {}
    skipped: list[str] = []
    lines = text.split("\n")
    for n, line in enumerate(lines):
        if not CATALOGUE_ITEM.match(line):
            continue
        body = line.strip().rstrip(",")
        item = json.loads(body)
        if item["group"] != "zone frame":
            continue
        if item.get("room"):
            skipped.append(f"{item['key']}: has its room {item['room']}, kept")
            continue
        if item["key"] in delivered:
            skipped.append(f"{item['key']}: delivered already (its drawing a delivery's): record its room by hand, from the atlas before")
            continue
        room = fit_room(item, current_of(item, drawings))
        box = [room.x0, room.y0, room.x1, room.y1]
        out = {}
        for name, value in item.items():
            out[name] = value
            if name == "anchor":
                out["room"] = box
        out.setdefault("room", box)
        plain = json.dumps(item) == body  # written with its non-ASCII escaped, or not: kept so
        lines[n] = line[: len(line) - len(line.lstrip())] + json.dumps(out, ensure_ascii=plain) + ("," if line.rstrip().endswith(",") else "")
        recorded[item["key"]] = box
    if recorded:
        catalogue_path.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    return recorded, skipped


def fit_thing(image: Image.Image, item: dict, fixes: list[str], current: Image.Image | None) -> Image.Image:
    """A delivery of another size that is not a building: the drawing alone (its canvas dropped, so
    a square or 2:3 canvas filled at will does not move it) scaled to fit the room fit_room() gives
    it: a floor or terrain cell in the middle of its frame; the backdrop covering its frame, its
    middle kept (cut to the frame's proportions first: a 1536 x 1024 canvas loses its sides); a zone
    frame into its room (the catalogue's `room`: the box its drawing filled before any delivery, the
    game's placement of it); a ground frame on the frame's foot; anything else on its anchor's row,
    centred on the anchor (a frame anchored at its top-left: in its middle)."""
    w, h = item["size"]
    ax, _ = item["anchor"]
    crop = image.crop(opaque_box(image))
    room = fit_room(item, current)
    rw, rh = room.size
    if room.cover:
        cw, ch = crop.size
        kw, kh = (round(ch * rw / rh), ch) if cw * rh > ch * rw else (cw, round(cw * rh / rw))
        middle = crop.crop(((cw - kw) // 2, (ch - kh) // 2, (cw - kw) // 2 + kw, (ch - kh) // 2 + kh))
        frame, _ = place(scale(middle, rw, rh), w, h, room.x0, room.y0)
        cut = f" cut to its middle {kw} x {kh} and" if (kw, kh) != (cw, ch) else ""
        fixes.append(f"fitted from {image.width} x {image.height} (no multiple of its {w} x {h} frame): its drawing ({cw} x {ch}){cut} scaled x{rw / kw:.3f} to {rw} x {rh}, "
                     f"{room.words}; check it against its page")
        return frame
    s = min(rw / crop.width, rh / crop.height)
    sw, sh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
    fitted = scale(crop, sw, sh)
    x = min(max(0, ax - sw // 2), w - sw) if room.on_anchor else room.x0 + (rw - sw) // 2
    y = room.y0 + (rh - sh) // 2 if room.centred else room.y1 - sh
    frame, _ = place(fitted, w, h, x, y)
    fixes.append(f"fitted from {image.width} x {image.height} (no multiple of its {w} x {h} frame): its drawing ({crop.width} x {crop.height}) scaled x{s:.3f} to {sw} x {sh} "
                 f"at ({x}, {y}), {room.words}; check it against its page")
    return frame


def bring(image: Image.Image, item: dict, current: Image.Image | None = None, mirror: str | None = None) -> tuple[Image.Image | None, list[str], str | None]:
    """The delivery at its 1:1 frame, the fixes made; or a reason to refuse it (a `TooTall`, a
    `TooLow` or a `WrongFootprint`: to hold it for a redraw). `current`: the frame the zone atlas
    has now (a zone frame's), for a fit; `mirror`: a hull kind's mirror key (its other axis), named
    when the drawing lies along that one."""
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
    building = item["group"] == "building"
    fit = Fit(shape=shape_of(item) if building else "box")
    tall = None
    if k and building:
        misfit = exact_misfit(image, item, k)
        if misfit:
            fixes.append(f"a canvas x{k} ({image.width} x {image.height}), but {misfit}: a canvas filled at will, fitted")
            k = None
    if k:
        frame = scale(image, w, h)
        fit.total = opaque_count(frame)
        if k != 4:
            fixes.append(f"drawn at x{k} ({image.width} x {image.height}), reduced to {w} x {h} (x4 asked)")
        if building and fit.shape == "box":
            found = footprint_corners(image)
            if found and found.usable():
                judge_corners(image, found, item, 1 / k, fit, fixes)
    elif building:
        frame, tall = fit_building(image, item, fixes, fit)
    else:
        frame = fit_thing(image, item, fixes, current)
    if fit.bare or fit.angle:  # the corners found are not the footprint's: nothing more is read from them
        why = wrong_footprint(item, fit)
        if tall and not fit.corners:  # fitted by its width: its height was read without them
            why += f". It is also {tall}"
        return None, fixes, WrongFootprint(why)
    soft = cut_alpha(frame)
    if soft:
        fixes.append(f"soft edges cut at 50 % alpha: {soft} px")
    if building:
        if k:
            frame = anchor_building(frame, item, fixes, fit)
        n = clip_below_footprint(frame, item)
        if n:
            fixes.append(f"clipped {n} px below the footprint's lower edges (the stage's ground)")
            fit.cut["under the footprint's lower edges"] = n
        if fit.shape == "hull":
            judge_hull(frame, item, fit)
        low = too_low(frame, item, fit, fixes, not k, fit.how)
        wrong = wrong_footprint(item, fit, mirror)
        if wrong:
            return None, fixes, WrongFootprint(wrong + (f". It is also {tall}" if tall else f". It is also {low}" if low else ""))
        if tall:
            return None, fixes, TooTall(tall)
        if low:
            return None, fixes, TooLow(low)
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
        said = re.sub(r"\s*<[^<>]* object at 0x[0-9a-fA-F]+>", "", str(error)).strip()  # no address: the report the same each run
        return None, None, f"{what} ({said})" if said else what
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


def kit_folder(name: str) -> str | None:
    """The art kit's image folder a delivered file lies under (KIT_FOLDER: pages/, style/, overview/,
    attach/), or None."""
    return next((part for part in Path(name).parts[:-1] if KIT_FOLDER.search(part)), None)


def redo_of(name: str) -> int:
    """The redraw a delivered file belongs to: N of the latest `_redoN` folder it lies under, 0 for none."""
    return max((int(m.group(1)) for part in Path(name).parts[:-1] if (m := REDO_FOLDER.search(part))), default=0)


def depth(name: str) -> tuple[int, int, str]:
    """A delivered file's order: the latest redraw first (redo_of: of an original and its redraw
    delivered together, the redraw is tried first), then the fewest folders (of a key delivered twice,
    the file nearest the delivery's root), then by name."""
    return -redo_of(name), len(Path(name).parts), name


def read_delivery(path: Path) -> tuple[list[Delivered], list[str]]:
    """The delivery's files that may be drawings (images, by name; in the order depth gives: the latest
    _redo folder, then nearest the delivery's root), and the names of those ignored: not images, or under the art kit's image folders
    (kit_folder)."""
    files: list[Delivered] = []
    ignored: list[str] = []
    if path.is_file() and zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as z:
            for info in sorted(z.infolist(), key=lambda i: i.filename):
                name = Path(info.filename).name
                if info.is_dir() or "__MACOSX" in info.filename or SKIPPED.match(name):
                    continue
                if kit_folder(info.filename):
                    ignored.append(info.filename)
                    continue
                files.append(Delivered(info.filename, z.read(info)))
    elif path.is_dir():
        for file in sorted(path.rglob("*")):
            if file.is_file() and not SKIPPED.match(file.name) and not any(SKIPPED.match(p) for p in file.relative_to(path).parts[:-1]):
                if kit_folder(str(file.relative_to(path))):
                    ignored.append(str(file.relative_to(path)))
                    continue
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
    return sorted(kept, key=lambda f: depth(f.name)), ignored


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


def read_brief_strips(root: Path) -> dict[str, str]:
    """The strips <root>/godot/data/brief_art.json lists (BRIEF_STRIPS: sprite key -> its strip under
    godot/art/), in the file's order; none when there is no file."""
    got = godot_data.read(BRIEF_ART_DATA, root)
    strips = got[1].get("BRIEF_STRIPS") if got else None
    return {k: v for k, v in strips.items() if isinstance(v, str)} if isinstance(strips, dict) else {}


def write_brief_strips(root: Path, strips: dict[str, str]) -> None:
    """<root>/godot/data/brief_art.json with these strips, by key (the order the list always had); the
    file's `source` line kept (a new file names this script: godot_data.write)."""
    godot_data.write(BRIEF_ART_DATA, "scripts/art/import_brief.py", {"BRIEF_STRIPS": dict(sorted(strips.items()))}, root)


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
    too_low: list[tuple[str, str, str]] = field(default_factory=list)
    wrong_footprint: list[tuple[str, str, str]] = field(default_factory=list)
    palette: dict[str, str] = field(default_factory=dict)
    new_floors: list[str] = field(default_factory=list)
    floors: str = ""


def mirror_of(item: dict, index: dict[str, dict]) -> str | None:
    """A hull kind's mirror: the same kind with its long axis along the other side (vGalleyI and
    vGalleyJ, vRoundShipIDressed and vRoundShipJDressed), when the catalogue has it."""
    found = re.match(r"^(.*[a-z])([IJ])(Dressed)?$", item["key"])
    if not found or shape_of(item) != "hull":
        return None
    other = index.get((found.group(1) + {"I": "J", "J": "I"}[found.group(2)] + (found.group(3) or "")).lower())
    return other["key"] if other and other["footprint"] == item["footprint"][::-1] else None


def twice(key: str, first: str) -> str:
    """The refusal of a file whose key came in from another file of the delivery (import_delivery)."""
    return f"'{key}' delivered twice: `{first}` came in (read first: the latest _redo folder, then nearest the delivery's root, then by name)"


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
    paths = {bank: root / ART / bank for bank in BANKS}
    current = current_drawings(zone_id, root)

    # 1-6: every file to its frame (or refused, or held for a redraw). The files come under the latest
    # _redo folder first, then nearest the delivery's root, then by name (read_delivery, depth); a key is claimed by the first of its files
    # that comes in: one held or refused lets the next try (an original held as too tall beside its
    # redo), and is reported with the file that came in instead (Imported.over); a file of a key that
    # came in is refused as delivered twice, not judged.
    came_in: dict[str, str] = {}
    passed: dict[str, list[tuple[list, int, str]]] = {}  # a key's files held or refused: (list, row, as what)

    def held(rows: list, row: tuple, key: str, what: str) -> None:
        passed.setdefault(key, []).append((rows, len(rows), what))
        rows.append(row)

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
                held(run.refused, (f.name, why), item["key"], "refused")
                continue
            sources = [(item, image, f.name, converted)]
        for item, image, source, converted in sources:
            key = item["key"]
            if key in came_in:
                run.refused.append((source, twice(key, came_in[key])))
                continue
            frame, fixes, why = bring(image, item, current_of(item, current), mirror_of(item, index))
            if converted:
                fixes.insert(0, converted)
            if isinstance(why, TooTall):
                held(run.too_tall, (source, key, str(why)), key, "held: too tall")
                continue
            if isinstance(why, TooLow):
                held(run.too_low, (source, key, str(why)), key, "held: too low")
                continue
            if isinstance(why, WrongFootprint):
                held(run.wrong_footprint, (source, key, str(why)), key, "held: wrong footprint")
                continue
            if why:
                held(run.refused, (source, why), key, "refused")
                continue
            came_in[key] = source
            over = []
            for rows, at, what in passed.pop(key, []):
                row = rows[at]
                rows[at] = (*row[:-1], f"{row[-1]} (`{source}` came in instead)")
                over.append(f"`{row[0]}` {what}")
            run.imported.append(Imported(key, item, frame, fixes, source, over))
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
    sprites = root / ART / "sprites"
    strips_listed = read_brief_strips(root)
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
                save_png(imp.image, root / ART / file)
                strips_listed[imp.key] = file
                run.written.append(f"godot/art/{file}")
            for strip, sheet in band_strips.items():
                file = f"sprites/band/{strip}.png"
                save_png(sheet, root / ART / file)
                strips_listed[strip] = file
                run.written.append(f"godot/art/{file}")
            write_brief_strips(root, strips_listed)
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
            run.written.append(f"godot/art/{bank}/{image}")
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
            run.written.append(f"godot/art/{bank}/landmarks.png")
        delivered |= {imp.key for imp in redraw + new_floors + terrain}
        if delivered:
            zone["delivered"] = sorted(delivered)
        if touched_zone:
            run.written.append(f"godot/art/{bank}/{zone['image']}")
        if touched_terrain:
            run.written.append(f"godot/art/{bank}/{zone['terrain']}")
        (folder / "manifest.json").write_bytes(dump_manifest(data, newline).encode("utf-8"))
        run.written.append(f"godot/art/{bank}/manifest.json")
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
    out += ["", "| imported as is | imported with fixes | redraw: too tall | redraw: too low | redraw: wrong footprint | refused | waiting | ignored | still missing |",
            "|---|---|---|---|---|---|---|---|---|",
            f"| {len(as_is)} | {len(fixed)} | {len(run.too_tall)} | {len(run.too_low)} | {len(run.wrong_footprint)} | {len(run.refused)} | {len(run.waiting)} "
            f"| {len(run.ignored)} | {missing} of {total} |", ""]
    for note in run.notes:
        out.append(f"- note: {note}")
    if run.notes:
        out.append("")
    out += ["## Imported as is", ""]
    out += [f"- `{i.key}` ({i.item['target']}) from {i.came_from}" for i in sorted(as_is, key=lambda i: i.key)] or ["(none)"]
    out += ["", "## Imported with fixes", ""]
    if fixed:
        out += ["| key | target | from | fixes |", "|---|---|---|---|"]
        out += [f"| `{i.key}` | {i.item['target']} | {i.came_from} | {'; '.join(i.fixes)} |" for i in sorted(fixed, key=lambda i: i.key)]
    else:
        out.append("(none)")
    out += ["", "## Redraw: too tall (held, not imported)", ""]
    if run.too_tall:
        out += ["| file | key | why, and the proportion to aim for |", "|---|---|---|"]
        out += [f"| `{name}` | `{key}` | {why} |" for name, key, why in run.too_tall]
    else:
        out.append("(none)")
    out += ["", "## Redraw: too low (held, not imported)", ""]
    if run.too_low:
        out += ["| file | key | why, and the proportion to aim for |", "|---|---|---|"]
        out += [f"| `{name}` | `{key}` | {why} |" for name, key, why in run.too_low]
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
        out += ["", "## Ignored (not images, or under the art kit's pages/, style/, overview/ or attach/)", ""]
        out += [f"- `{name}`" + (f" (under `{kit_folder(name)}/`: the kit's own, {KIT_FOLDER_WORDS[kit_folder(name).lower()]}, not a drawing)"
                                 if kit_folder(name) else "") for name in run.ignored]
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


def made_up_prism(a: int, b: int, wall: int, k: int, slope: float = 0.5, plate: int = 0, shadow: str = "",
                  lit=(196, 120, 72), shade=(120, 70, 48), roof=(214, 88, 70)) -> Image.Image:
    """A test fixture (not art): the prism of an a x b footprint in flat colours, its walls `wall` px,
    its diamond's lower edges rising `slope` px per px across (0.5: 2:1), drawn k times and cropped;
    with a ground plate `plate` px wider round it, or a soft shadow (half transparent: it shows on a
    canvas flattened to white): "right", cast to its right, blurred 3 px at 1:1; "under", under it
    from its left corner to past its right one, blurred 4 px (the verifiers' deliveries)."""
    m = 24
    width, height = 16 * (a + b) + 2 * m, wall + slope * 16 * (a + b) + 2 * m
    img = Image.new("RGBA", (round(width * k), round(height * k)))
    fx, fy = m + 16 * a, m + wall + slope * 16 * (a + b)
    at = lambda p, z=0.0: ((fx + p[0]) * k, (fy - p[1] - z) * k)  # p: across from the front corner, up from the foot
    left, bottom, right = (-16 * a, slope * 16 * a), (0, 0), (16 * b, slope * 16 * b)
    top = (16 * b - 16 * a, slope * 16 * (a + b))
    if shadow:
        layer = Image.new("RGBA", img.size)
        far = [at(bottom), at((right[0] + 14, right[1] - 4)), at((top[0] + 14, top[1] + 6))]
        under = shadow == "under"
        ImageDraw.Draw(layer).polygon(far + [at((left[0] + 10, left[1] - 6)) if under else at(top)], fill=(30, 30, 40, 110) if under else (40, 40, 50, 120))
        img.alpha_composite(layer.filter(ImageFilter.GaussianBlur((4 if under else 3) * k)))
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


def made_up_hull(item: dict, k: int, water: bool = False, wood=(120, 80, 50), deck=(170, 130, 80), cloth=(200, 60, 50)) -> Image.Image:
    """A test fixture (not art): a hull at 1:1 on its frame, its keel on the footprint's two lower
    edges, its sides its kind's wall deep, a mast at the footprint's centre and a sail beside it hung
    from a yard and a boom, the gap between the sail and the mast enclosed (the canvas shows through
    it); on a patch of water round its foot when `water`; enlarged k times (nearest), cropped."""
    w, h = item["size"]
    a, b = item["footprint"]
    wall, m = item["wall"], 12
    img = Image.new("RGBA", (w + 2 * m, h + 2 * m))
    d = ImageDraw.Draw(img)
    at = lambda x, y: (x + m, y + m)
    left, bottom, right, top = (0, h - 8 * a), (16 * a - 0.5, h - 1), (w - 1, h - 8 * b), (16 * b, h - 8 * (a + b))
    up = lambda p: at(p[0], p[1] - wall)
    if water:
        d.ellipse([at(-8, h - 8 * max(a, b) - 4), at(w + 8, h + 10)], fill=(40, 96, 170, 255))
    d.polygon([at(*left), at(*bottom), up(bottom), up(left)], fill=wood + (255,))
    d.polygon([at(*bottom), at(*right), up(right), up(bottom)], fill=(90, 60, 40, 255))
    d.polygon([up(left), up(bottom), up(right), up(top)], fill=deck + (255,))
    cx, cy = w // 2, h - 4 * (a + b) - wall  # the mast's foot on the deck
    d.rectangle([at(cx - 1, 2), at(cx, cy)], fill=wood + (255,))
    d.rectangle([at(cx + 1, 2), at(cx + 24, 3)], fill=wood + (255,))           # the yard
    d.rectangle([at(cx + 1, cy - 9), at(cx + 24, cy - 8)], fill=wood + (255,))  # the boom
    d.rectangle([at(cx + 5, 4), at(cx + 24, cy - 10)], fill=cloth + (255,))     # the sail, 4 px from the mast
    img = img.resize((img.width * k, img.height * k), Image.Resampling.NEAREST)
    return img.crop(img.getbbox())


def made_up_pole(item: dict, k: int, base: int = 0, wood=(110, 80, 50), flag=(60, 90, 170)) -> Image.Image:
    """A test fixture (not art): a banner drawn k times on its frame: its pole's foot on the
    footprint's centre, rising its kind's height, its flag to the right; on a stone base `base` px
    wide at 1:1 (a diamond centred on the foot)."""
    w, h = item["size"]
    a, b = item["footprint"]
    fx, fy, top = w // 2, h - 4 * (a + b), 4 * (a + b)
    img = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(img)
    box = lambda x0, y0, x1, y1: [x0 * k, y0 * k, (x1 + 1) * k - 1, (y1 + 1) * k - 1]  # the 1:1 pixels x0..x1, y0..y1
    if base:
        d.polygon([(k * (fx - base / 2), k * fy), (k * fx, k * (fy - base / 4)), (k * (fx + base / 2), k * fy), (k * fx, k * (fy + base / 4))],
                  fill=(150, 150, 150, 255))
    d.rectangle(box(fx - 1, top, fx, fy - 1), fill=wood + (255,))
    d.rectangle(box(fx + 1, top + 2, w - 3, top + 16), fill=flag + (255,))
    return img


def made_up_round(item: dict, k: int, plate: bool = False, cloth=(220, 200, 160), roof=(200, 60, 50)) -> Image.Image:
    """A test fixture (not art): a round tent drawn k times on its frame, its wall on the circle
    inscribed in its footprint, its roof a cone to its kind's height; on a ground plate (the frame's
    diamond, grass) when `plate`."""
    w, h = item["size"]
    a, b = item["footprint"]
    rx, ry = round_radii(item)
    cx, cy = w / 2, h - 4 * (a + b)
    img = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(img)
    at = lambda x, y: (x * k, y * k)
    if plate:
        d.polygon([at(0, h - 8 * a), at(16 * a, h), at(w, h - 8 * b), at(16 * b, h - 8 * (a + b))], fill=(110, 150, 80, 255))
    eave = cy - item["wall"]
    d.rectangle([at(cx - rx, eave), at(cx + rx, cy)], fill=cloth + (255,))
    d.ellipse([at(cx - rx, cy - ry), at(cx + rx, cy + ry)], fill=cloth + (255,))
    d.polygon([at(cx - rx - 2, eave), at(cx + rx + 2, eave), at(cx, cy - item["height"])], fill=roof + (255,))
    return img


def made_up_openings(item: dict, k: int) -> Image.Image:
    """A test fixture (not art): a tower's prism (made_up_building) with an opening through each face
    under its roof (a belfry's arches: transparent, so a flattened canvas shows through them), k
    times (nearest)."""
    w, h = item["size"]
    a, b = item["footprint"]
    img = made_up_building(item, 1)
    d = ImageDraw.Draw(img)
    wall = item["wall"]
    y_left = lambda x: h - 8 * a + x / 2 - wall    # the top of the lit face's wall at x
    y_right = lambda x: h - (x - 16 * a) / 2 - wall
    for x0, x1, y in ((4 + 0, 16 * a - 6, y_left), (16 * a + 6, w - 4, y_right)):
        d.polygon([(x0, y(x0) + 8), (x1, y(x1) + 8), (x1, y(x1) + 26), (x0, y(x0) + 26)], fill=(0, 0, 0, 0))
    return img.resize((w * k, h * k), Image.Resampling.NEAREST)


def made_up_standout(item: dict, k: int, x0: float, x1: float, below: int, rise: int, stone=(150, 150, 140)) -> Image.Image:
    """A test fixture (not art): a box (made_up_building) with something standing out of its lit
    face between x0 and x1 at 1:1 (a door step, an outside stair): its foot `below` px under the
    face's lower edge, rising `rise` px at x0 and 5 at x1; k times (nearest)."""
    w, h = item["size"]
    a, _ = item["footprint"]
    img = made_up_building(item, 1)
    edge = lambda x: h - 8 * a + x / 2
    ImageDraw.Draw(img).polygon([(x0, edge(x0) + below), (x1, edge(x1) + below), (x1, edge(x1) - 5), (x0, edge(x0) - rise)], fill=stone + (255,))
    return img.resize((w * k, h * k), Image.Resampling.NEAREST)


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


# The Godot game's own loader on an import (godot/tools/check_import.gd, headless: its header says what
# it checks), run by the self-test: under build/godot.lock (one Godot command at a time in the tree,
# godot/CLAUDE.md) and a timeout; it takes the result only when it exits 0 and says so (a script error
# must not pass as a success).
LOADER_CHECK = "godot/tools/check_import.gd"
LOADER_TIMEOUT = 600


class LoaderRun(NamedTuple):
    passed: bool       # exit 0, its last line "check_import: all passed", no FAIL line, no script error
    code: int | None   # its exit code (None: it did not end)
    lines: list[str]   # its "ok   ...", "FAIL ..." and "check_import: ..." lines
    tail: str          # what it printed last, when it did not pass


def run_loader(root: Path, keys: list[str]) -> LoaderRun:
    command = [shutil.which("godot"), "--headless", "--path", str(ROOT / "godot"), "-s", "res://tools/check_import.gd", "--",
               str(root), "--keys", ",".join(keys)]
    if shutil.which("timeout"):
        command = [shutil.which("timeout"), str(LOADER_TIMEOUT)] + command
    if shutil.which("flock"):
        (ROOT / "build").mkdir(exist_ok=True)
        command = [shutil.which("flock"), str(ROOT / "build" / "godot.lock")] + command
    try:
        done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, timeout=LOADER_TIMEOUT + 900)
    except subprocess.TimeoutExpired:
        return LoaderRun(False, None, [], f"FAIL  {LOADER_CHECK} did not end in {LOADER_TIMEOUT + 900} s")
    lines = [line for line in done.stdout.splitlines() if line.startswith(("ok   ", "FAIL ", "check_import:"))]
    passed = done.returncode == 0 and lines[-1:] == ["check_import: all passed"] and not any(line.startswith("FAIL ") for line in lines) \
        and "SCRIPT ERROR" not in done.stderr
    tail = "" if passed else f"{LOADER_CHECK} exited {done.returncode}:\n" + "\n".join((done.stdout + done.stderr).strip().splitlines()[-40:])
    return LoaderRun(passed, done.returncode, lines, tail)


def game_loader(root: Path, keys: list[str]) -> bool:
    got = run_loader(root, keys)
    if got.lines:
        print("\n".join(got.lines))
    if got.tail:
        print(got.tail)
    return got.passed


# A copy broken on purpose, which the game's loader must refuse (its checks check something): the
# defects, and the FAIL lines of check_import.gd they must bring (the start of each line, and a text
# it holds).
def break_copy(bad: Path) -> list[tuple[str, str]]:
    def manifest(bank: str, change) -> None:
        path = bad / ART / bank / "manifest.json"
        data = json.loads(path.read_text(encoding="utf-8"))
        change(data)
        path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    # A building out of the frame the game's build accepts (16 px too narrow), in one bank.
    manifest(BANKS[0], lambda m: m["zones"]["ch03_venice"]["buildings"]["frames"]["vl2x2a"].update(w=48))
    # A strip of the wrong size (21 x 11 for 2 frames of 10 x 11).
    Image.new("RGBA", (21, 11), (200, 40, 120, 255)).save(bad / ART / "sprites" / "band" / "bandNote.png")
    # A delivered frame missing from one bank.
    manifest(BANKS[1], lambda m: m["zones"]["ch03_venice"]["frames"].pop("crate_0"))
    # One pixel of a building differing between the banks.
    zone = json.loads((bad / ART / BANKS[1] / "manifest.json").read_text(encoding="utf-8"))["zones"]["ch03_venice"]["buildings"]
    f = zone["frames"]["vl3x3a"]
    atlas = bad / ART / BANKS[1] / zone["image"]
    with Image.open(atlas) as im:
        art = im.convert("RGBA")
    x, y = f["x"] + f["w"] // 2, f["y"] + f["h"] - 8
    r, g, b, a = art.getpixel((x, y))
    art.putpixel((x, y), ((r + 1) % 256, g, b, a) if a else (r, g, b, 255))
    art.save(atlas)
    # A kit piece the import brought, not listed.
    got = godot_data.read(BRIEF_ART_DATA, bad)
    strips = {k: v for k, v in got[1]["BRIEF_STRIPS"].items() if k != "kitLance"}
    godot_data.write(BRIEF_ART_DATA, got[0], {"BRIEF_STRIPS": strips}, bad)
    return [("FAIL  current: building 'vl2x2a' at the frame build.gd accepts (48 x ", ""),
            ("FAIL  strip 'bandNote': sprites/band/bandNote.png is 21 x 11 (2 x 10 x 11)", ""),
            ("FAIL  new: the loader serves 'crate_0' (zone)", ""),
            ("FAIL  new: the delivered 'crate_0' is served", ""),
            ("FAIL  new: no warning about the zone, its buildings or the landmarks: ", "atlas lacks crate_0"),
            ("FAIL  the delivered art is the same in both banks: ", "building:vl3x3a"),
            ("FAIL  brief_art.json lists 'kitLance'", "")]


def self_test(work: Path) -> int:
    catalogue_path = ROOT / BRIEF / "catalogue.json"
    catalogue = json.loads(catalogue_path.read_text(encoding="utf-8"))
    item = {e["key"]: e for e in catalogue["items"]}
    if work.exists():
        shutil.rmtree(work)
    root, delivery = work / "root", work / "delivery"
    for bank in BANKS:
        # Without Godot's .import files (committed beside the art since the switch-over): a copied one would send the
        # loader (godot/tools/check_import.gd) to the project's own imported texture instead of the copy's file.
        shutil.copytree(ROOT / ART / bank, root / ART / bank, ignore=shutil.ignore_patterns("*.import"))
    for rel in (BRIEF_ART, REPORT_JSON):
        (root / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / rel, root / rel)
    # What the copy holds before the made-up deliveries: since the first real delivery
    # (zips/Venice_Art_Complete.zip) the repository's banks hold delivered buildings and frames, which
    # an import keeps. The checks below take the result as that plus what the self-test delivers.
    held_zone = json.loads((root / ART / BANKS[0] / "manifest.json").read_text(encoding="utf-8"))["zones"]["ch03_venice"]
    held_buildings = set(held_zone.get("buildings", {}).get("frames", {}))
    held_delivered = set(held_zone.get("delivered", []))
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
    # A building drawn far too tall for its footprint (on its diamond, its walls 120 px for 36; not
    # x4): held for a redraw.
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(2, 4, 120, 4), (200, 60))
    save(canvas, "vh2x4b.png")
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
    canvas.paste(made_up_prism(3, 3, item["smWallE"]["wall"], 6, shadow="right"), (150, 40))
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
    # The kinds that are not a box (the catalogue's `shape`; a kind on water is a hull), and what an
    # image model draws round a building. A galley on a 1536 x 1024 canvas painted with a
    # checkerboard, the gap between its sail and its mast enclosed: fitted by its hull, set down, the
    # gap cleared. The same galley named vGalleyJ (drawn along i, its mirror's axis): held, turned,
    # its mirror named. A transport on a patch of water: held. Banners: on a small base on a 1024
    # canvas, with none on white, exactly x4 (its foot left where it is drawn). A round tent. A
    # belfry's openings on a checkerboard: cleared. A house whose outside stair hides its left corner;
    # a church with a door step, on white as a JPEG. A ciborium on posts drawn small on a 1024 x 1536
    # canvas (its frame x16 exactly: not a drawing at x16). A tower drawn on 3 x 3 for the
    # campanile's 2 x 2: held, too low.
    canvas = Image.new("RGBA", (1536, 1024))
    canvas.paste(made_up_hull(item["vGalleyI"], 6), (200, 150))
    save(on_canvas(canvas, "checker"), "vGalleyI.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_hull(item["vGalleyI"], 7), (60, 120))
    save(canvas, "vGalleyJ.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_hull(item["vTransportI"], 7, water=True), (80, 20))
    save(canvas, "vTransportI.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_pole(item["vBannerBlue"], 11, base=10), (380, 70))
    save(canvas, "vBannerBlue.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_pole(item["vBannerGreen"], 9), (420, 160))
    save(on_canvas(canvas, "white").convert("RGB"), "vBannerGreen.png")
    save(made_up_pole(item["vBannerRed"], 4), "vBannerRed.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_round(item["vPavilionA"], 9), (200, 180))
    save(canvas, "vPavilionA.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_openings(item["sanNicoloCampanile"], 5), (352, 130))
    save(on_canvas(canvas, "checker"), "sanNicoloCampanile.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_standout(item["vh2x4c"], 8, 0, 20, 3, 24), (120, 140))
    save(canvas, "vh2x4c.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_standout(item["sanGeminiano"], 7, 36, 48, 3, 8), (130, 200))
    on_canvas(canvas, "white").convert("RGB").save(delivery / "sanGeminiano.jpg", quality=88)
    canvas = Image.new("RGBA", (1024, 1536))
    canvas.paste(made_up_posts(2, 2, item["smCiborium"]["wall"], 6), (290, 500))
    save(canvas, "smCiborium.png")
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(3, 3, item["sanMarcoCampanile"]["wall"], 3), (300, 60))
    save(canvas, "sanMarcoCampanile.png")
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

    zone_tree = json.loads((ROOT / ART / BANKS[0] / "manifest.json").read_text(encoding="utf-8"))["zones"]["ch03_venice"]["frames"]["tree_0"]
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
                            "terrainEdge_shore_3", "floorArt_pitch_0_0", "vine_0", "tree_0", "vh4x2c", "vMarketBooth", "arsenaleGate", "vh2x2b",
                            "vGalleyI", "vBannerBlue", "vBannerGreen", "vBannerRed", "vPavilionA", "sanNicoloCampanile", "vh2x4c", "sanGeminiano",
                            "smCiborium"},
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
    tree_now = frames_of(ROOT / ART / BANKS[0] / "ch03_venice.png", {"tree_0": zone_tree})["tree_0"]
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
    check(set(wrong) == {"vh2x3b", "smWallE", "procuratia", "smWallN", "vLandingShed", "vGalleyJ", "vTransportI"} and not set(wrong) & set(imported)
          and not set(wrong) & set(tall)
          and all(f"Redraw it on a {item[k]['footprint'][0]} x {item[k]['footprint'][1]} footprint" in why or "Redraw it as the hull alone" in why
                  for k, why in wrong.items())
          and "## Redraw: wrong footprint" in text, "holds every building drawn on another footprint, with the footprint to draw: " + ", ".join(sorted(wrong)))
    check(wrong.get("vh2x3b", "").startswith("drawn on another footprint than its 2 x 3: its left corner"),
          "a 4 x 2 house for a 2 x 3 kind: its corners off the diamond: " + wrong.get("vh2x3b", "-"))
    check(wrong.get("smWallE", "").startswith("drawn on another footprint than its 4 x 2: its left corner") and "as drawn about 3 x 3" in wrong.get("smWallE", ""),
          "a tall wall drawn a tile off (3 x 3) with a shadow on white: its corner under the shadow taken where its wall ends, the footprint as drawn named: "
          + wrong.get("smWallE", "-"))
    check(wrong.get("procuratia", "").startswith("drawn on a ground plate or with a shadow under it: no wall rises from its left corner"),
          "a house on a ground plate: no wall at the plate's corners: " + wrong.get("procuratia", "-"))
    thirty = "; ".join(imported["vh2x2b"].fixes)
    row = mask(imported["vh2x2b"].image).crop((0, 79, 64, 80)).getbbox()
    check("true isometric's 30 degrees" in thirty and "draw at 2:1" in thirty and row is not None and abs((row[0] + row[2]) / 2 - 32) <= 1,
          "a 2 x 2 house at 30 degrees (its corners 2.5 px off 2:1, as near as an image model's 2:1): in, its front corner on the anchor, "
          "with a warning naming 30 degrees: " + thirty)
    check(wrong.get("smWallN", "").startswith("drawn on another footprint than its 2 x 4: its left corner") and "It is also too tall for its footprint" in wrong.get("smWallN", ""),
          "a wall on another footprint and too tall: both reasons: " + wrong.get("smWallN", "-"))
    check(wrong.get("vLandingShed", "").startswith("drawn on another footprint than its 3 x 2: its left corner") and "as drawn about 2 x 3" in wrong.get("vLandingShed", ""),
          "an awning on posts on another footprint, fitted by its posts' feet: its corners off the diamond: " + wrong.get("vLandingShed", "-"))
    booth = imported["vMarketBooth"]
    row = mask(booth.image).crop((0, booth.image.height - 1, booth.image.width, booth.image.height)).getbbox()
    check("by its posts' feet" in "; ".join(booth.fixes) and row is not None and abs((row[0] + row[2]) / 2 - 48) <= 1,
          "an awning on posts on its own footprint: fitted by its posts' feet, its front post on the anchor (48, 66): " + "; ".join(booth.fixes))
    gate = imported["arsenaleGate"]
    row = mask(gate.image).crop((0, 127, 128, 128)).getbbox()
    check("a canvas filled at will, fitted" in "; ".join(gate.fixes) and "by its footprint's corners" in "; ".join(gate.fixes)
          and opaque_box(gate.image)[0::2] == (0, 128) and row is not None and abs((row[0] + row[2]) / 2 - 64) <= 1,
          "a 1024 square for a 128 x 128 frame, drawn at 80 %: fitted by its corners, not taken as x8: " + "; ".join(gate.fixes))
    # The kinds that are not a box.
    galley = imported["vGalleyI"]
    row = mask(galley.image).crop((0, 111, 112, 112)).getbbox()
    check("by its hull's length" in "; ".join(galley.fixes) and "where the checkerboard shows through" in "; ".join(galley.fixes)
          and opaque_box(galley.image)[0::2] == (0, 112) and row is not None and abs((row[0] + row[2]) / 2 - 96) <= 1 and galley.image.getpixel((58, 40))[3] == 0,
          "a galley on a checkerboard: across the frame, set down, its keel's lowest point on the anchor (96, 112), the gap between its sail and its "
          "mast cleared: " + "; ".join(galley.fixes))
    check(wrong.get("vGalleyJ", "").startswith("drawn turned") and "it is vGalleyI: deliver it under that name" in wrong.get("vGalleyJ", ""),
          "a galley drawn along i, named vGalleyJ: held, turned, its mirror named: " + wrong.get("vGalleyJ", "-"))
    check(wrong.get("vTransportI", "").startswith("drawn on water:") and "nothing of the sea" in wrong.get("vTransportI", ""),
          "a transport on a patch of water: held, the hull alone asked: " + wrong.get("vTransportI", "-"))
    for key, bottom in (("vBannerBlue", 75), ("vBannerGreen", 72)):
        pole = imported[key].image
        box, row = opaque_box(pole), mask(pole).crop((0, 40, 32, 41)).getbbox()
        check(box is not None and abs(box[3] - bottom) <= 1 and abs(box[1] - 8) <= 1 and row is not None and abs((row[0] + row[2]) / 2 - 16) <= 1
              and "by its height over its foot" in "; ".join(imported[key].fixes),
              f"{key}: fitted by its height, its pole's foot on the footprint's centre (16, 72), its top on row 8: {box}; " + "; ".join(imported[key].fixes))
    check(not imported["vBannerRed"].fixes and imported["vBannerRed"].image.tobytes() == made_up_pole(item["vBannerRed"], 1).tobytes(),
          "a banner exactly x4, its pole's foot on the footprint's centre: taken as drawn, not moved")
    tent_now = imported["vPavilionA"]
    box, row = opaque_box(tent_now.image), mask(tent_now.image).crop((0, 54, 64, 55)).getbbox()
    check(box is not None and abs(box[3] - 72) <= 1 and row is not None and abs((row[0] + row[2]) / 2 - 32) <= 1 and abs(row[2] - row[0] - 45) <= 2
          and "by its wall's width" in "; ".join(tent_now.fixes),
          f"a round tent: its wall the inscribed circle's width (45 px), its foot's front point at (32, 71): {box}, {row}; " + "; ".join(tent_now.fixes))
    bell = imported["sanNicoloCampanile"]
    check("where the checkerboard shows through" in "; ".join(bell.fixes) and bell.image.getpixel((15, 64))[3] == 0 and bell.image.getpixel((15, 90))[3] == 255,
          "a belfry on a checkerboard: its openings cleared, its wall kept: " + "; ".join(bell.fixes))
    stair = imported["vh2x4c"]
    row = mask(stair.image).crop((0, 95, 96, 96)).getbbox()
    check("its left corner hidden by something standing out of its wall" in "; ".join(stair.fixes) and row is not None and abs((row[0] + row[2]) / 2 - 32) <= 1
          and opaque_box(stair.image)[0] <= 1, "a house whose outside stair hides its left corner: in, the corner taken by its right edge: " + "; ".join(stair.fixes))
    church = imported["sanGeminiano"]
    row = mask(church.image).crop((0, 95, 112, 96)).getbbox()
    check(any(f.startswith("converted from JPEG") for f in church.fixes) and "by its footprint's corners" in "; ".join(church.fixes)
          and row is not None and abs((row[0] + row[2]) / 2 - 64) <= 1, "a church with a door step, on white as a JPEG: in, on the anchor (64, 96): " + "; ".join(church.fixes))
    cib = "; ".join(imported["smCiborium"].fixes)
    row = mask(imported["smCiborium"].image).crop((0, 95, 64, 96)).getbbox()
    check("a canvas x16 (1024 x 1536)" in cib and "a canvas filled at will, fitted" in cib and "by its posts' feet" in cib and row is not None
          and abs((row[0] + row[2]) / 2 - 32) <= 1, "a ciborium on posts small on its frame x16: fitted by its posts' feet, not taken as x16: " + cib)
    low = {key: why for _, key, why in run.too_low}
    check(set(low) == {"sanMarcoCampanile"} and low["sanMarcoCampanile"].startswith("too low for its footprint: fitted by its footprint's corners")
          and "## Redraw: too low" in text, "holds a tower drawn on 3 x 3 for a 2 x 2 campanile, too low: " + low.get("sanMarcoCampanile", "-"))
    # bring() alone, on the same kinds drawn otherwise.
    index = {e["key"].lower(): e for e in catalogue["items"]}

    def held(image: Image.Image, key: str) -> tuple[str, list[str]]:
        _, fixes, why = bring(image, item[key], None, mirror_of(item[key], index))
        return why or "", fixes

    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_openings(item["sanMarcoCampanile"], 4), (380, 40))
    why, fixes = held(on_canvas(canvas, "white").convert("RGB"), "sanMarcoCampanile")
    check(not why and any("the canvas's colour kept where the drawing encloses it" in f and "its openings transparent" in f for f in fixes),
          "a belfry on white: in, its openings kept white with a warning: " + "; ".join(fixes))
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(3, 3, item["vl3x3a"]["wall"], 6, slope=0.577), (60, 200))
    why, _ = held(canvas, "vl3x3a")
    check(isinstance(why, WrongFootprint) and why.startswith("its footprint's diamond is drawn off the game's 2:1 angle") and "true isometric's 30 degrees" in why
          and "too tall" not in why, "a 3 x 3 at 30 degrees (its corners 3.7 px off 2:1): held for its angle: " + why)
    lanky = made_up_building(item["vh2x4b"], 1)
    why, _ = held(lanky.resize((lanky.width * 6, lanky.height * 12), Image.Resampling.NEAREST), "vh2x4b")
    check(why.startswith("its footprint's diamond is drawn off the game's 2:1 angle") and "steeper than 2:1" in why and "It is also too tall" in why,
          "a house stretched twice as tall (its diamond rising 1 px a px): held for its angle, too tall too: " + why)
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_round(item["vPavilionA"], 9, plate=True), (200, 180))
    why, _ = held(canvas, "vPavilionA")
    check(why.startswith("drawn on a ground plate: its lowest pixels are a diamond's two straight edges"), "a round tent on a ground plate: held: " + why)
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_pole(item["vBannerBlue"], 11, base=30), (380, 70))
    why, _ = held(canvas, "vBannerBlue")
    check(why.startswith("drawn on a ground plate: the base under its pole"), "a banner on a base as wide as its tile: held: " + why)
    # Shadows and plates as the verifiers drew them. A 2 x 4 and a 3 x 3 on their own footprints with a soft shadow under them, on
    # white: the shadow beside the right wall hides that corner (taken as an outside stair would be) and is cut, more than
    # FOOTPRINT_CUT: held, the shadow named, not another footprint. A 4 x 2 with the same shadow for a 2 x 4 kind: another
    # footprint, and no size as drawn (its right edge is the shadow's, 0.2 px per px). A 2 x 4 on a ground slab drawn down to the
    # canvas's foot (the slab's front cut off by it): its corners not found, fitted by its width, the slab named with the cut.
    for key, (a, b) in (("vh2x4a", (2, 4)), ("vh3x3b", (3, 3))):
        canvas = Image.new("RGBA", (1024, 1024))
        canvas.paste(made_up_prism(a, b, item[key]["wall"], 6, shadow="under"), (60, 120))
        why, _ = held(on_canvas(canvas, "white").convert("RGB"), key)
        check(isinstance(why, WrongFootprint) and why.startswith("drawn on a ground plate or with a shadow under it") and "hides its right corner" in why
              and "another footprint" not in why, f"a {a} x {b} on its own footprint with a soft shadow under it, on white: held, the shadow named: " + why)
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(made_up_prism(4, 2, item["vh2x4a"]["wall"], 6, shadow="under"), (60, 120))
    why, _ = held(on_canvas(canvas, "white").convert("RGB"), "vh2x4a")
    check(why.startswith("drawn on another footprint than its 2 x 4: its left corner") and "as drawn about" not in why,
          "a 4 x 2 with a soft shadow for a 2 x 4: another footprint, no size read off the shadow's edge: " + why)
    slab = made_up_prism(2, 4, item["vh2x4b"]["wall"], 6, plate=6)
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(slab, (120, 1024 - slab.height + 6 * 6))
    why, _ = held(canvas, "vh2x4b")
    check(why.startswith("drawn on another footprint than its 2 x 4:") and "its footprint's corners not found on its lowest pixels (a shadow, a ground plate" in why
          and "fitted by its width" in why, "a 2 x 4 on a ground slab drawn down to the canvas's foot: its corners not found, the slab named: " + why)
    check("## Palette" in text and "`vh2x4a`:" in text and "near the brief's palette" in run.palette["vh2x4a"], "reports each frame's palette: " + run.palette["vh2x4a"])
    # ChatGPT's fixed canvases (1024 x 1024, 1536 x 1024, 1024 x 1536) are exactly x8, x16 or x32 of
    # five frames. A 2 x 2 ciborium on posts filling 75 % of a 1024 x 1536 canvas (its frame x16): not
    # taken as x16, fitted by its posts' feet, the same frame as the same drawing on a canvas that is
    # no multiple (1008 x 1520). Drawings really at x8 and x32 on a 1024 square (the Arsenale's gate,
    # a pier filling their frames): taken as drawn, reduced by area, every pixel the drawing's.
    posts = made_up_posts(2, 2, item["smCiborium"]["wall"], 12)
    on = {}
    for size in ((1024, 1536), (1008, 1520)):
        canvas = Image.new("RGBA", size)
        canvas.alpha_composite(posts, ((size[0] - posts.width) // 2, size[1] - posts.height - 30))
        on[size] = bring(canvas, item["smCiborium"])
    (frame, fixes, why), (other, _, why2) = on[(1024, 1536)], on[(1008, 1520)]
    cib = "; ".join(fixes)
    row = mask(frame).crop((0, 95, 64, 96)).getbbox() if frame else None
    check(not why and not why2 and "a canvas x16 (1024 x 1536), but its posts' feet are 48.0 px wide at 1:16" in cib and "by its posts' feet" in cib
          and opaque_box(frame)[0::2] == (0, 64) and row is not None and abs((row[0] + row[2]) / 2 - 32) <= 1 and frame.tobytes() == other.tobytes(),
          "a ciborium filling 75 % of a 1024 x 1536 canvas (its frame x16): fitted by its posts' feet, not taken as x16, as on a 1008 x 1520 one: " + cib)
    for key, k in (("arsenaleGate", 8), ("smPierCut", 32)):
        frame, fixes, why = bring(made_up_building(item[key], k), item[key])
        check(not why and fixes == [f"drawn at x{k} (1024 x 1024), reduced to {item[key]['size'][0]} x {item[key]['size'][1]} (x4 asked)"]
              and frame.tobytes() == made_up_building(item[key], 1).tobytes(),
              f"{key} drawn exactly x{k} on a 1024 square: taken as drawn, every pixel the drawing's: " + "; ".join(fixes))
    # ChatGPT's canvases filled at will, as the reviewers drew them (the diamond spanning that share of
    # the canvas's width, in its middle, its foot 2 % over the canvas's foot): fitted to the whole
    # frame, not taken as drawn at xk.
    for key, size, fill in (("smPierCut", (1024, 1024), 0.75), ("smPierCut", (1024, 1024), 0.85), ("smCutS", (1536, 1024), 0.93),
                            ("smCutW", (1536, 1024), 0.93), ("arsenaleGate", (1024, 1024), 0.95)):
        a, b = item[key]["footprint"]
        drawn = made_up_prism(a, b, item[key]["height"], fill * size[0] / (16 * (a + b)))
        canvas = Image.new("RGBA", size)
        canvas.alpha_composite(drawn, ((size[0] - drawn.width) // 2, size[1] - drawn.height - round(0.02 * size[1])))
        frame, fixes, why = bring(canvas, item[key])
        check(not why and "a canvas filled at will, fitted" in "; ".join(fixes) and opaque_box(frame)[0::2] == (0, item[key]["size"][0]),
              f"{key} filling {fill:.0%} of a {size[0]} x {size[1]} canvas (an exact multiple of its frame): fitted to its whole width: " + "; ".join(fixes))
    # The same filling nearly all of it, pushed against one side (2 px from it) or in its middle: on an
    # image model's canvas (MODEL_K and more) a side corner 2 px from the side is not cut, and the
    # width is read to 2 % alone: fitted to the whole frame, not taken as drawn a pixel narrow.
    for key, size, fill, side in (("smPierCut", (1024, 1024), 0.96, "left"), ("smPierCut", (1024, 1024), 0.97, "right"),
                                  ("smPierCut", (1024, 1024), 0.97, "middle"), ("smCiborium", (1024, 1536), 0.98, "left"),
                                  ("smCiborium", (1024, 1536), 0.98, "right")):
        a, b = item[key]["footprint"]
        k = fill * size[0] / (16 * (a + b))
        drawn = made_up_posts(a, b, item[key]["height"] - 4, k) if key == "smCiborium" else made_up_prism(a, b, item[key]["height"], k)
        canvas = Image.new("RGBA", size)
        canvas.alpha_composite(drawn, ({"left": 2, "right": size[0] - drawn.width - 2}.get(side, (size[0] - drawn.width) // 2), size[1] - drawn.height - 4))
        frame, fixes, why = bring(canvas, item[key])
        check(not why and "a canvas filled at will, fitted" in "; ".join(fixes) and opaque_box(frame) == (0, 0, *item[key]["size"]),
              f"{key} filling {fill:.0%} of a {size[0]} x {size[1]} canvas, " + (f"2 px from its {side} side" if side != "middle" else "in its middle")
              + ": fitted to its whole frame: " + "; ".join(fixes))
    # A true x4 drawing of a small frame shifted on its canvas, cut at its side: its width is read
    # from the other side, the front corner's half pixel times (a + b) / that side (CORNER_PX): taken
    # as drawn, not refitted (resampled by another factor). Shifted 1 px right at 1:1, the frame is
    # the 1:1 drawing 1 px right, every pixel the drawing's; a quarter of a pixel (1 px at x4) too.
    for key in ("vl1x1a", "vl1x2a"):
        w, h = item[key]["size"]
        whole = made_up_building(item[key], 4)
        for dx in (4, 1):
            moved = Image.new("RGBA", whole.size)
            moved.paste(whole.crop((0, 0, whole.width - dx, whole.height)), (dx, 0))
            frame, fixes, why = bring(moved, item[key])
            one = Image.new("RGBA", (w, h))
            one.paste(made_up_building(item[key], 1).crop((0, 0, w - 1, h)), (1, 0))
            check(not why and not any("canvas filled at will" in f or "scaled" in f for f in fixes) and (dx != 4 or frame.tobytes() == one.tobytes()),
                  f"{key} drawn x4, shifted {dx} px right at x4 (its right corner cut): taken as drawn" + (", the 1:1 drawing 1 px right" if dx == 4 else "")
                  + ": " + ("; ".join(fixes) or "no fixes") + (f" ({why})" if why else ""))
    # The backdrop on a 1536 x 1024 canvas: cut to its middle and scaled to cover its frame (the
    # engine tiles it: a transparent band would be a stripe); its sides (other colours) are gone.
    sea = Image.new("RGBA", (1536, 1024), (40, 150, 60, 255))
    ImageDraw.Draw(sea).rectangle([256, 0, 1279, 1023], fill=(16, 112, 135, 255))
    frame, fixes, why = bring(sea, item["terrainBackdrop"])
    check(not why and frame.getcolors() == [(128 * 128, (16, 112, 135, 255))] and "cut to its middle 1024 x 1024" in "; ".join(fixes)
          and "covering its frame" in "; ".join(fixes), "a 1536 x 1024 backdrop: its middle covers its frame, no transparent band: " + "; ".join(fixes))
    check(run.new_floors == ["floorArt_pitch_0_0", "floorArt_pitch_1_9"] and run.floors.startswith("floor designs unchanged") and "drawn as sand" in run.floors,
          "makes the floor designs again after new floor frames (the pitches still sand): " + run.floors)
    check("nearest: sanMarco" in refused.get("sanMarcoo.png", ""), "refuses an unknown name and names the nearest key")
    check("nothing opaque" in refused.get("vh3x3a.png", ""), "refuses an empty PNG")
    check("not a PNG" in refused.get("vh3x3b.png", ""), "refuses a file that is not a PNG")
    check("another brief" in refused.get("hound.png", ""), "refuses another brief's key")
    check("passage would be closed" in refused.get("exit_gangplank_NE_back.png", ""), "refuses a threshold that closes the passage")
    check(run.ignored == ["notes.txt"], "ignores what is not an image")
    # The art kit zipped back with a drawing (an image model zipping its sandbox): the kit's spec
    # sheet pages/fountain_0.png sorts before fountain_0.png and is named after the same key: ignored,
    # the drawing at the zip's root taken.
    kit_zip = work / "Venice_Art_99.zip"
    with zipfile.ZipFile(kit_zip, "w") as z:
        for name, image in (("Venice_Art_Kit/pages/fountain_0.png", on_canvas(made_up_thing(18, 26, 16, (0, 0, 17, 25), (90, 90, 90)), "white")),
                            ("Venice_Art_Kit/style/venice.png", made_up_tile(4)), ("fountain_0.png", made_up_thing(18, 26, 4, (4, 6, 13, 22)))):
            data = io.BytesIO()
            image.save(data, "PNG")
            z.writestr(name, data.getvalue())
        z.writestr("Venice_Art_Kit/RULES.md", "the rules")
    kit_report = work / "kit-IMPORT.md"
    kit_run = import_delivery(kit_zip, root, catalogue_path, kit_report, dry_run=True)
    kit_text = kit_report.read_text(encoding="utf-8")
    check([(i.key, i.source) for i in kit_run.imported] == [("fountain_0", "fountain_0.png")] and not kit_run.refused
          and sorted(kit_run.ignored) == ["Venice_Art_Kit/RULES.md", "Venice_Art_Kit/pages/fountain_0.png", "Venice_Art_Kit/style/venice.png"]
          and "under `pages/`: the kit's own, a spec sheet, not a drawing" in kit_text and "`Venice_Art_Kit/RULES.md`\n" in kit_text,
          "a zip with the kit's pages/fountain_0.png beside fountain_0.png: the kit's files ignored, the drawing taken: "
          + ", ".join(f"{i.key} from {i.source}" for i in kit_run.imported) + "; ignored " + ", ".join(kit_run.ignored))
    # ChatGPT saving its drawings into the kit's own folder and zipping that: the drawing beside the
    # kit's sheet of the same key is taken, the sheet under pages/ ignored. A key delivered twice
    # comes in from the first of its files read that is not held or refused (nearest the zip's root,
    # then by name: sub/ sorts before vine_0.png by name), the other good one refused as delivered
    # twice; a file held lets the next try: a root file held as too tall beside a good one in the
    # kit's folder (Venice_Art_96), a redo held as too tall beside its good original (Venice_Art_95: the
    # redo read first, held, the original lets in);
    # an original and its redo both good (Venice_Art_94): the redo comes in (the latest _redo folder is
    # read first), the original refused as delivered twice.
    house, too_tall = made_up_building(item["vl1x2b"], 4), made_up_prism(1, 2, item["vl1x2b"]["wall"] + 30, 4)
    for name, files in (("Venice_Art_98.zip", (("Venice_Art_Kit/fountain_0.png", made_up_thing(18, 26, 4, (4, 6, 13, 22))),
                                               ("Venice_Art_Kit/pages/fountain_0.png", on_canvas(made_up_thing(18, 26, 16, (0, 0, 17, 25), (90, 90, 90)), "white")))),
                        ("Venice_Art_97.zip", (("sub/vine_0.png", made_up_thing(26, 24, 4, (2, 2, 23, 21), (90, 60, 40))),
                                               ("vine_0.png", made_up_thing(26, 24, 4, (6, 4, 19, 20), (60, 130, 60))))),
                        ("Venice_Art_96.zip", (("vl1x2b.png", too_tall), ("Venice_Art_Kit/vl1x2b.png", house))),
                        ("Venice_Art_95.zip", (("Venice_Art_01/vl1x2b.png", house), ("Venice_Art_01_redo1/vl1x2b.png", too_tall))),
                        ("Venice_Art_94.zip", (("Venice_Art_12/vine_0.png", made_up_thing(26, 24, 4, (2, 2, 23, 21), (90, 60, 40))),
                                               ("Venice_Art_12_redo2/vine_0.png", made_up_thing(26, 24, 4, (4, 3, 21, 20), (40, 90, 60))),
                                               ("Venice_Art_12_redo1/vine_0.png", made_up_thing(26, 24, 4, (6, 4, 19, 20), (60, 130, 60)))))):
        with zipfile.ZipFile(work / name, "w") as z:
            for inside, image in files:
                data = io.BytesIO()
                image.save(data, "PNG")
                z.writestr(inside, data.getvalue())
    nested = import_delivery(work / "Venice_Art_98.zip", root, catalogue_path, work / "nested-IMPORT.md", dry_run=True)
    check([(i.key, i.source) for i in nested.imported] == [("fountain_0", "Venice_Art_Kit/fountain_0.png")] and not nested.refused
          and nested.ignored == ["Venice_Art_Kit/pages/fountain_0.png"],
          "a drawing saved in the kit's own folder (Venice_Art_Kit/fountain_0.png) beside its sheet (Venice_Art_Kit/pages/fountain_0.png): the "
          "drawing taken, the sheet ignored: " + ", ".join(f"{i.key} from {i.source}" for i in nested.imported) + "; ignored " + ", ".join(nested.ignored))
    twice = import_delivery(work / "Venice_Art_97.zip", root, catalogue_path, work / "twice-IMPORT.md", dry_run=True)
    check([(i.key, i.source) for i in twice.imported] == [("vine_0", "vine_0.png")]
          and twice.imported[0].image.tobytes() == made_up_thing(26, 24, 1, (6, 4, 19, 20), (60, 130, 60)).tobytes()
          and twice.refused == [("sub/vine_0.png", "'vine_0' delivered twice: `vine_0.png` came in (read first: the latest _redo folder, then nearest the delivery's root, then by name)")],
          "a key delivered twice, at the zip's root and in sub/: the root's taken, the other refused as delivered twice: "
          + ", ".join(f"{i.key} from {i.source}" for i in twice.imported) + "; " + "; ".join(f"{n}: {w}" for n, w in twice.refused))
    redone = import_delivery(work / "Venice_Art_94.zip", root, catalogue_path, work / "redone-IMPORT.md", dry_run=True)
    check([(i.key, i.source) for i in redone.imported] == [("vine_0", "Venice_Art_12_redo2/vine_0.png")]
          and redone.imported[0].image.tobytes() == made_up_thing(26, 24, 1, (4, 3, 21, 20), (40, 90, 60)).tobytes()
          and redone.refused == [(n, "'vine_0' delivered twice: `Venice_Art_12_redo2/vine_0.png` came in (read first: the latest _redo "
                                     "folder, then nearest the delivery's root, then by name)")
                                 for n in ("Venice_Art_12_redo1/vine_0.png", "Venice_Art_12/vine_0.png")],
          "an original and two redos of it, all good, in one delivery: the latest redo comes in, the others refused as delivered twice: "
          + ", ".join(f"{i.key} from {i.source}" for i in redone.imported) + "; " + "; ".join(f"{n}: {w}" for n, w in redone.refused))
    for name, first, then in (("Venice_Art_96", "vl1x2b.png", "Venice_Art_Kit/vl1x2b.png"),
                              ("Venice_Art_95", "Venice_Art_01_redo1/vl1x2b.png", "Venice_Art_01/vl1x2b.png")):
        again = import_delivery(work / f"{name}.zip", root, catalogue_path, work / f"{name}-IMPORT.md", dry_run=True)
        again_text = (work / f"{name}-IMPORT.md").read_text(encoding="utf-8")
        check([(i.key, i.source, i.over) for i in again.imported] == [("vl1x2b", then, [f"`{first}` held: too tall"])] and not again.refused
              and [(n, k) for n, k, _ in again.too_tall] == [(first, "vl1x2b")] and again.too_tall[0][2].endswith(f"(`{then}` came in instead)")
              and f"- `vl1x2b` (buildings) from `{then}` (`{first}` held: too tall)" in again_text,
              f"{first} held as too tall, {then} good: {then} comes in, the report naming both: "
              + ", ".join(f"{i.key} from {i.came_from}" for i in again.imported) + "; held " + ", ".join(n for n, _, _ in again.too_tall)
              + "; refused " + "; ".join(f"{n}: {w}" for n, w in again.refused))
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

    manifests = [json.loads((root / ART / b / "manifest.json").read_text(encoding="utf-8")) for b in BANKS]
    zones = [m["zones"]["ch03_venice"] for m in manifests]
    buildings = sorted(["arsenaleGate", "sanZaccaria", "vMarketBooth", "vh2x4a", "vh4x2a", "vh4x2c", "vl2x2a", "vl3x3a", "vh2x2b", "vGalleyI", "vBannerBlue",
                        "vBannerGreen", "vBannerRed", "vPavilionA", "sanNicoloCampanile", "vh2x4c", "sanGeminiano", "smCiborium"])
    # A drawing of the self-test came in when its frame in both banks holds the delivery's pixels: a
    # key the copy already held is listed whether or not its drawing came in this time, so each list
    # below is checked with the pixels of the self-test's own drawings too.
    building_art = [frames_of(root / ART / b / "ch03_venice-buildings.png", z.get("buildings", {}).get("frames", {})) for b, z in zip(BANKS, zones)]
    not_in = [k for k in buildings if k not in imported or not all(k in art and art[k].tobytes() == imported[k].image.tobytes() for art in building_art)]
    check(zones[0]["buildings"] == zones[1]["buildings"] and sorted(zones[0]["buildings"]["frames"]) == sorted(held_buildings | set(buildings)) and not not_in,
          f"both banks list the same buildings: the {len(held_buildings)} the copy held and the self-test's {len(buildings)} "
          f"({len(held_buildings & set(buildings))} of them redrawn), each of these with the delivery's pixels: "
          + ", ".join(sorted(zones[0]["buildings"]["frames"])) + (f"; not come in: {', '.join(not_in)}" if not_in else ""))
    for name, f in zones[0]["buildings"]["frames"].items():
        a, b = item[name]["footprint"]
        check(f["w"] == 16 * (a + b) and f["anchorX"] == 16 * a and f["anchorY"] == f["h"] == item[name]["size"][1], f"{name}: the frame build.gd accepts")
    same = lambda rel: (root / ART / BANKS[0] / rel).read_bytes() == (root / ART / BANKS[1] / rel).read_bytes()
    check(same("ch03_venice-buildings.png") and same("landmarks.png"), "the buildings and landmarks atlases are byte-identical in both banks")
    check(manifests[0]["landmarks"] == manifests[1]["landmarks"] and sorted(manifests[0]["landmarks"]["frames"]) == ["exit_gangplank_NW_back", "exit_gangplank_NW_front"],
          "both banks list the same landmarks")
    check(zones[0]["frames"] == zones[1]["frames"] and "floorArt_pitch_1_9" in zones[0]["frames"] and "floorArt_pitch_0_0" in zones[0]["frames"],
          "the new floors are listed in both banks")
    want = sorted(["fountain_0", "floorArt_brick_0_0", "floorArt_pitch_1_9", "terrainBackdrop", "terrainEdge_quay_9",
                   "crate_0", "tent_0", "tree_0", "vine_0", "terrainEdge_shore_3", "floorArt_pitch_0_0"])
    atlases = [Image.open(root / ART / b / "ch03_venice.png").convert("RGBA") for b in BANKS]
    terrains = [Image.open(root / ART / b / "ch03_venice-terrain.png").convert("RGBA") for b in BANKS]
    landed: dict[str, bool] = {}  # each of `want`: the same pixels in both banks, the delivery's
    for name in want:
        if name in zones[0]["frames"]:
            f = zones[0]["frames"][name]
            box = (f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])
            pair = [a.crop(box) for a in atlases]
        else:
            x, y = item[name]["cell"]
            w, h = item[name]["size"]
            pair = [t.crop((x, y, x + w, y + h)) for t in terrains]
        landed[name] = name in imported and pair[0].tobytes() == pair[1].tobytes() == imported[name].image.tobytes()
    not_in = [k for k in want if not landed[k]]
    listed = sorted(held_delivered | set(want))
    check(zones[0].get("delivered") == zones[1].get("delivered") == listed and not not_in,
          f"the zone lists its delivered frames: the {len(held_delivered)} the copy held and the self-test's {len(want)} "
          f"({len(held_delivered & set(want))} of them redrawn), each of these with the delivery's pixels: " + ", ".join(zones[0].get("delivered", []))
          + (f"; not come in: {', '.join(not_in)}" if not_in else ""))
    for name in want:
        check(landed[name], f"{name}: the same pixels in both banks, the delivery's")
    report_json = json.loads((root / REPORT_JSON).read_text(encoding="utf-8"))["zones"]["ch03_venice"]
    check(report_json.get("delivered") is True and report_json.get("deliveredFrames") == listed and not not_in,
          "the vibrancy report marks the zone delivered: its delivered frames the copy's and the self-test's"
          + (f"; not come in: {', '.join(not_in)}" if not_in else ""))
    strips = read_brief_strips(root)
    check(strips == {"bandNote": "sprites/band/bandNote.png", "bookPulley": "sprites/band/bookPulley.png",
                     "kitLance": "sprites/world-props/kitLance.png", "kitSurcoat": "sprites/world-props/kitSurcoat.png"},
          "brief_art.json lists the kit and the whole band strip only: " + json.dumps(strips))
    # Its text is the data file's (scripts/shared/godot_data.py): the strips by key, the source line the
    # copy had (the repository's) kept.
    held_source = godot_data.read(BRIEF_ART_DATA, ROOT)[0]
    listed_text = godot_data.serialize(held_source, godot_data.encode({"BRIEF_STRIPS": {
        "bandNote": "sprites/band/bandNote.png", "bookPulley": "sprites/band/bookPulley.png",
        "kitLance": "sprites/world-props/kitLance.png", "kitSurcoat": "sprites/world-props/kitSurcoat.png"}}))
    check((root / BRIEF_ART).read_text(encoding="utf-8") == listed_text,
          f"brief_art.json is the data file's text: the strips by key, its source line kept ({json.dumps(held_source)})")
    with Image.open(root / ART / "sprites" / "band" / "bandNote.png") as im:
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
    designs = [json.loads((root / ART / b / "manifest.json").read_text(encoding="utf-8"))["floorDesigns"]["3:lido"] for b in BANKS]
    pitched = sorted({f for f in designs[0]["tiles"].values() if "_pitch_" in f})
    check(designs[0] == designs[1] and pitched and set(pitched) <= set(essential)
          and run2.floors.startswith("floor designs updated") and "drawn as pitch" in run2.floors,
          f"once the essential pitch frames are in, the Lido's design draws its pitches with them ({len(pitched)} frames): " + run2.floors)
    imported.update({i.key: i for i in run2.imported})

    # A prop's room is recorded once (the catalogue's `room`): tree_0 came in above from a 2:3 canvas
    # in other proportions, so its atlas drawing now fills a narrower box; a redraw at its room's x4
    # still fills the whole recorded room, not that box (the room never shrinks).
    tree = item["tree_0"]
    x0, y0, x1, y1 = tree["room"]
    narrower = opaque_box(imported["tree_0"].image)
    shrunk = fit_room({k: v for k, v in tree.items() if k != "room"}, current_drawings("ch03_venice", root)["tree_0"])
    more = work / "delivery-room"
    more.mkdir()
    crown = Image.new("RGBA", (x1 - x0, y1 - y0))  # a diamond touching the four sides (the canvas's border transparent)
    ImageDraw.Draw(crown).polygon([((x1 - x0) // 2, 0), (x1 - x0 - 1, (y1 - y0) // 2), ((x1 - x0) // 2, y1 - y0 - 1), (0, (y1 - y0) // 2)], fill=(40, 110, 50, 255))
    crown.resize((crown.width * 4, crown.height * 4), Image.Resampling.NEAREST).save(more / "tree_0.png")
    run3 = import_delivery(more, root, catalogue_path, work / "room-IMPORT.md", dry_run=False)
    again = {i.key: i for i in run3.imported}.get("tree_0")
    frames = json.loads((root / ART / BANKS[1] / "manifest.json").read_text(encoding="utf-8"))["zones"]["ch03_venice"]["frames"]["tree_0"]
    vibrant = frames_of(root / ART / BANKS[1] / "ch03_venice.png", {"tree_0": frames})["tree_0"]
    check(again is not None and narrower != (x0, y0, x1, y1) and opaque_box(again.image) == (x0, y0, x1, y1) == opaque_box(vibrant)
          and (shrunk.x0, shrunk.y0, shrunk.x1, shrunk.y1) == narrower,
          f"a prop redrawn at its room's x4 after one in other proportions (its atlas box {narrower}): it fills its recorded room {tuple(tree['room'])} "
          f"({'; '.join(again.fixes) if again else '-'}), where the current box alone would have shrunk it")
    imported["tree_0"] = again or imported["tree_0"]
    # --rooms on the catalogue without its rooms gives them back, from the repository's atlas: every
    # zone frame not delivered there, and only those lines changed.
    bare = work / "catalogue-bare.json"
    bare.write_text("\n".join(re.sub(r', "room": \[[^\]]*\]', "", line) if '"group": "zone frame"' in line else line
                              for line in catalogue_path.read_text(encoding="utf-8").split("\n")), encoding="utf-8", newline="\n")
    recorded, skipped = record_rooms(bare, ROOT)
    delivered_now = set(json.loads((ROOT / ART / BANKS[0] / "manifest.json").read_text(encoding="utf-8"))["zones"]["ch03_venice"].get("delivered", []))
    frames_all = [e for e in catalogue["items"] if e["group"] == "zone frame"]
    check(len(frames_all) == len(recorded) + len(skipped) and all(recorded[e["key"]] == e["room"] for e in frames_all if e["key"] not in delivered_now)
          and (delivered_now or bare.read_text(encoding="utf-8") == catalogue_path.read_text(encoding="utf-8"))
          and record_rooms(bare, ROOT)[0] == {},
          f"--rooms records each zone frame's room from the atlas, the catalogue's own ({len(recorded)} recorded, {len(skipped)} skipped), once")

    # The Godot game's own loader on the result...
    if shutil.which("godot"):
        done = game_loader(root, sorted(imported))
        check(done, f"the game's loader takes the result ({LOADER_CHECK})")
        # ...and on a copy of it broken on purpose, which it must refuse with each defect's FAIL line,
        # exit 1 and its count of FAIL lines last.
        bad = work / "root-broken"
        shutil.copytree(root, bad)
        wanted = break_copy(bad)
        got = run_loader(bad, sorted(imported))
        fails = [line for line in got.lines if line.startswith("FAIL ")]
        lacking = [(start, holds) for start, holds in wanted if not any(line.startswith(start) and holds in line for line in fails)]
        check(not got.passed and got.code == 1 and got.lines[-1:] == [f"check_import: {len(fails)} FAILED"] and not lacking,
              f"the game's loader refuses a copy with a building out of its frame, a strip of the wrong size, a delivered frame "
              f"missing from one bank, a pixel differing between the banks and a kit piece unlisted (exit {got.code}, "
              f"{len(fails)} FAIL lines)" + "".join(f"; no line {start!r}{f' holding {holds!r}' if holds else ''}" for start, holds in lacking)
              + (f"\n{got.tail}" if got.code not in (0, 1) else ""))
    else:
        print("skip  the game's loader (no godot)")
    print(f"\n{'FAILED: ' + str(len(failures)) if failures else 'all passed'} ({work})")
    return 1 if failures else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("delivery", nargs="?", type=Path, default=ROOT / BRIEF / "delivery")
    parser.add_argument("--dry-run", action="store_true", help="write only the report")
    parser.add_argument("--root", type=Path, default=ROOT, help="read and write DIR/godot/art, DIR/godot/data, DIR/docs (a copy)")
    parser.add_argument("--catalogue", type=Path, default=ROOT / BRIEF / "catalogue.json")
    parser.add_argument("--report", type=Path, help="default: <root>/docs/art-brief/level3/IMPORT.md")
    parser.add_argument("--self-test", action="store_true", help="import made-up deliveries into a copy and check the result")
    parser.add_argument("--work", type=Path, help="the self-test's folder (default: a temporary one)")
    parser.add_argument("--rooms", action="store_true", help="record each zone frame's room in the catalogue (before the first delivery)")
    args = parser.parse_args()
    if args.self_test:
        work = args.work or Path(tempfile.mkdtemp(prefix="import-brief-"))
        return self_test(work.resolve())
    root = args.root.resolve()
    if args.rooms:
        recorded, skipped = record_rooms(args.catalogue, root)
        for key, box in recorded.items():
            print(f"room   {key}: {box[2] - box[0]} x {box[3] - box[1]} at ({box[0]}, {box[1]})")
        for why in skipped:
            print(f"kept   {why}")
        print(f"{len(recorded)} rooms recorded in {args.catalogue}" if recorded else f"nothing recorded: {args.catalogue} unchanged")
        return 0
    report = args.report or root / BRIEF / "IMPORT.md"
    run = import_delivery(args.delivery, root, args.catalogue, report, args.dry_run)
    print(f"imported {len(run.imported)} ({sum(1 for i in run.imported if i.fixes)} with fixes), refused {len(run.refused)}, waiting {len(run.waiting)}; report: {report}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
