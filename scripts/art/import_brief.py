"""The art brief's importer (development only: python3 + Pillow): a delivery into the game.

    python3 -I scripts/art/import_brief.py [DELIVERY] [--dry-run] [--root DIR] [--catalogue FILE] [--report FILE]
    python3 -I scripts/art/import_brief.py --self-test [--work DIR]

DELIVERY is a folder or a zip of PNGs named `<key>.png` after docs/art-brief/level3/catalogue.json
(default: docs/art-brief/level3/delivery). Each drawing is brought to its frame at 1:1 and put
where the catalogue's `target` says, identically into both art banks (README.md there):

1. Name: matched without case (a trailing `_x4`, `-x4` or `@4x` forgiven); an unknown name is
   refused with the nearest keys; a key of another brief is refused.
2. Crop to the drawing (alpha 50 % and up).
3. Scale: a canvas exactly k times the frame (x4 asked) is reduced by area k:1, the rule of
   src/core/util/resample.ts (`areaDownscale`, ported exactly), its placement kept. Any other size:
   a building is scaled so its footprint's corners (left, bottom, right, found on its lowest
   opaque pixels) land on the frame's diamond, its bottom corner on the anchor; a canvas with the
   frame's proportions is scaled whole; anything else is fitted into the frame.
4. Anchor: a building's bottom corner within 1 px of the anchor is accepted, further it is moved
   onto it; a floor or ground tile is centred on its diamond.
5. Clip what lies outside the frame or more than 1 px below a building's lower edges, and a front
   threshold piece's feet box; pad the top (a drawing shorter than its frame).
6. Alpha to 1 bit at 50 %, the colours to 64 at most (median cut, no dithering).
7. Pack into both banks (`public/environment-ink*/`): the zone's buildings supplement, its native
   frames, floors (a new name appended below the atlas's frames), terrain cells, the landmarks
   supplement; the kit and band strips into `public/sprites/` and `src/core/assets/briefArt.ts`.
   The zone lists its delivered frames (`delivered`); the vibrancy report marks it.
8. Report: docs/art-brief/level3/IMPORT.md (imported as is, with fixes, refused, waiting, still
   missing by priority). `--dry-run` writes only the report.

It never repaints: every pixel kept is the artist's (moved, scaled, cut or reduced only).
`--root DIR` reads and writes DIR/public, DIR/src and DIR/docs instead of the repository's (a
copy). `--self-test` builds made-up deliveries (exact x4 drawings, a 1024 x 1024 soft-edged
building with a gradient, a shifted anchor, an unknown name, an empty PNG, a file that is not a
PNG), imports them into a copy of the banks, checks the result, checks it with the game's own
loader (scripts/art/check_import.mts, when npx is there) and that a second import changes nothing.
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

from PIL import Image, ImageDraw, ImageFilter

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
SKIPPED = re.compile(r"^(\.|__macosx|readme|thumbs\.db|desktop\.ini)", re.I)
X4_SUFFIX = re.compile(r"([_-]x4|@4x)$", re.I)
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


def footprint_corners(image: Image.Image):
    """The drawing's footprint corners (continuous coordinates): left, bottom, right; or None."""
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
        while 0 <= x < m.width:
            bottom = bottoms[x]
            want = yb - abs((x + 0.5) - xb) / 2
            if bottom is not None and abs(bottom - want) <= tol:
                last, misses = x, 0
            else:
                misses += 1
                if misses > patience:
                    break
            x += step
        return last

    left, right = walk(-1), walk(1)
    if left is None or right is None:
        return None
    xl, xr = left, right + 1
    return (xl, yb - (xb - xl) / 2), (xb, yb), (xr, yb - (xr - xb) / 2), box


def fit_building(image: Image.Image, item: dict, fixes: list[str]) -> Image.Image:
    """A delivery of another size: scaled so its footprint's corners land on the frame's diamond."""
    w, h = item["size"]
    a, b = item["footprint"]
    found = footprint_corners(image)
    box = opaque_box(image)
    x0, y0, x1, y1 = box
    if found and (found[2][0] - found[0][0]) >= 0.6 * (x1 - x0):
        (xl, yl), (xb, yb), (xr, yr), _ = found
        s = w / (xr - xl)
        dx, dy = 16 * a - xb * s, h - yb * s
        how = "by its footprint's corners"
        errors = {"left corner": (xl * s + dx, yl * s + dy, 0, h - 8 * a), "right corner": (xr * s + dx, yr * s + dy, w, h - 8 * b)}
    else:
        s = w / (x1 - x0)
        dx, dy = -x0 * s, h - y1 * s
        how = "by its width (its footprint's corners not found: check the drawing against the page)"
        errors = {}
    crop = image.crop(box)
    sw, sh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
    scaled = scale(crop, sw, sh)
    fixes.append(f"scaled from {image.width} x {image.height} {how}, x{s:.3f}")
    for name, (x, y, ex, ey) in errors.items():
        off = math.hypot(x - ex, y - ey)
        if off > 1:
            fixes.append(f"its {name} is {off:.1f} px off the diamond (the drawing's footprint is not {a} x {b} as drawn)")
    frame, lost = place(scaled, w, h, round(x0 * s + dx), round(y0 * s + dy))
    report_lost(lost, fixes)
    box = opaque_box(frame)
    if box and box[1] > 0:
        fixes.append(f"padded: {box[1]} empty rows over it (the drawing is lower than its frame's {item['height']} px)")
    return frame


def anchor_building(frame: Image.Image, item: dict, fixes: list[str]) -> Image.Image:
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
    return moved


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


def bring(image: Image.Image, item: dict) -> tuple[Image.Image | None, list[str], str | None]:
    """The delivery at its 1:1 frame, the fixes made; or a reason to refuse it."""
    w, h = item["size"]
    fixes: list[str] = []
    image = image.convert("RGBA")
    if not opaque_box(image):
        return None, fixes, "nothing opaque (alpha under 50 % everywhere)"
    k = exact_factor(image, w, h)
    if k:
        frame = scale(image, w, h)
        if k != 4:
            fixes.append(f"drawn at x{k} ({image.width} x {image.height}), reduced to {w} x {h} (x4 asked)")
    elif item["group"] == "building":
        frame = fit_building(image, item, fixes)
    elif abs(image.width / image.height - w / h) <= 0.02 * (w / h):
        frame = scale(image, w, h)
        fixes.append(f"scaled from {image.width} x {image.height} (not x4), the drawing kept where it was drawn on its canvas")
    else:
        box = opaque_box(image)
        crop = image.crop(box)
        s = min(w / crop.width, h / crop.height)
        sw, sh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
        fitted = scale(crop, sw, sh)
        if item["key"] == "terrainBackdrop" or item["group"] in ("floor", "terrain"):
            x, y = (w - sw) // 2, (h - sh) // 2
        else:
            ax = item["anchor"][0]
            x, y = min(max(0, ax - sw // 2), w - sw), h - sh
        frame, _ = place(fitted, w, h, x, y)
        fixes.append(f"fitted from {image.width} x {image.height}: its drawing ({crop.width} x {crop.height}) scaled x{s:.3f} to {sw} x {sh} at ({x}, {y}); check it against its page")
    soft = cut_alpha(frame)
    if soft:
        fixes.append(f"soft edges cut at 50 % alpha: {soft} px")
    if item["group"] == "building":
        if k:
            frame = anchor_building(frame, item, fixes)
        n = clip_below_footprint(frame, item)
        if n:
            fixes.append(f"clipped {n} px below the footprint's lower edges (the stage's ground)")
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


def match(name: str, index: dict[str, dict]) -> str:
    stem = X4_SUFFIX.sub("", Path(name).stem.strip()).lower()
    return index[stem]["key"] if stem in index else stem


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


def import_delivery(delivery: Path, root: Path, catalogue_path: Path, report: Path, dry_run: bool) -> Run:
    catalogue = json.loads(catalogue_path.read_text(encoding="utf-8"))
    items = catalogue["items"]
    index = {e["key"].lower(): e for e in items}
    run = Run()
    files, run.ignored = read_delivery(delivery)

    # 1-6: every file to its frame (or refused).
    seen: dict[str, str] = {}
    for f in files:
        key = match(f.name, index)
        item = index.get(key.lower())
        if item is None:
            close = difflib.get_close_matches(key.lower(), list(index), n=3, cutoff=0.6)
            hint = f" (nearest: {', '.join(index[c]['key'] for c in close)})" if close else ""
            run.refused.append((f.name, f"unknown name: not a key of the catalogue{hint}"))
            continue
        if item["target"] == "other":
            run.refused.append((f.name, f"'{key}' belongs to another brief: {item['depicts']}"))
            continue
        if key in seen:
            run.refused.append((f.name, f"'{key}' delivered twice: {seen[key]} is used"))
            continue
        if not f.data.startswith(PNG_SIGNATURE):
            run.refused.append((f.name, "not a PNG" + (f" (a {Path(f.name).suffix} file)" if Path(f.name).suffix.lower() != ".png" else "")))
            continue
        try:
            with Image.open(io.BytesIO(f.data)) as im:
                im.load()
                image = im.convert("RGBA")
        except Exception as error:  # a damaged file
            run.refused.append((f.name, f"not a PNG that can be read ({error})"))
            continue
        frame, fixes, why = bring(image, item)
        if why:
            run.refused.append((f.name, why))
            continue
        seen[key] = f.name
        run.imported.append(Imported(key, item, frame, fixes, f.name))

    zone_id = catalogue["zone"]
    paths = {bank: root / "public" / bank for bank in BANKS}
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
    out += ["", "| imported as is | imported with fixes | refused | waiting | ignored | still missing |", "|---|---|---|---|---|---|",
            f"| {len(as_is)} | {len(fixed)} | {len(run.refused)} | {len(run.waiting)} | {len(run.ignored)} | {missing} of {total} |", ""]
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
    out += ["", "## Refused", ""]
    if run.refused:
        out += ["| file | why |", "|---|---|"] + [f"| `{name}` | {why} |" for name, why in run.refused]
    else:
        out.append("(none)")
    out += ["", "## Waiting (a band strip goes in whole)", ""]
    out += [f"- `{key}`: {why}" for key, why in run.waiting] or ["(none)"]
    if run.ignored:
        out += ["", "## Ignored (not images)", ""] + [f"- `{name}`" for name in run.ignored]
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


def made_up_tile(k: int, colour=(176, 150, 96)) -> Image.Image:
    img = Image.new("RGBA", (32, 16))
    ImageDraw.Draw(img).polygon([(15.5, 0), (31, 7.5), (15.5, 15), (0, 7.5)], fill=colour + (255,))
    return img.resize((32 * k, 16 * k), Image.Resampling.NEAREST)


def made_up_thing(w: int, h: int, k: int, box, colour=(140, 100, 60)) -> Image.Image:
    img = Image.new("RGBA", (w * k, h * k))
    x0, y0, x1, y1 = box
    ImageDraw.Draw(img).rectangle([x0 * k, y0 * k, (x1 + 1) * k - 1, (y1 + 1) * k - 1], fill=colour + (255,))
    return img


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
                            "exit_gangplank_NW_back", "exit_gangplank_NW_front", "kitSurcoat", "kitLance", "bandNote_0", "bandNote_1", "vl3x3a", "vh2x4a"},
          "imports every good delivery: " + ", ".join(sorted(imported)))
    check("nearest: sanMarco" in refused.get("sanMarcoo.png", ""), "refuses an unknown name and names the nearest key")
    check("nothing opaque" in refused.get("vh3x3a.png", ""), "refuses an empty PNG")
    check("not a PNG" in refused.get("vh3x3b.png", ""), "refuses a file that is not a PNG")
    check("another brief" in refused.get("hound.png", ""), "refuses another brief's key")
    check("passage would be closed" in refused.get("exit_gangplank_NE_back.png", ""), "refuses a threshold that closes the passage")
    check(run.ignored == ["notes.txt"], "ignores what is not an image")
    check([k for k, _ in run.waiting] == ["bandPulley_0"], "keeps a partial band strip waiting")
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
    check(zones[0]["buildings"] == zones[1]["buildings"] and sorted(zones[0]["buildings"]["frames"]) == ["sanZaccaria", "vh2x4a", "vl2x2a", "vl3x3a"],
          "both banks list the same buildings")
    for name, f in zones[0]["buildings"]["frames"].items():
        a, b = item[name]["footprint"]
        check(f["w"] == 16 * (a + b) and f["anchorX"] == 16 * a and f["anchorY"] == f["h"] == item[name]["size"][1], f"{name}: the frame build.ts accepts")
    same = lambda rel: (root / "public" / BANKS[0] / rel).read_bytes() == (root / "public" / BANKS[1] / rel).read_bytes()
    check(same("ch03_venice-buildings.png") and same("landmarks.png"), "the buildings and landmarks atlases are byte-identical in both banks")
    check(manifests[0]["landmarks"] == manifests[1]["landmarks"] and sorted(manifests[0]["landmarks"]["frames"]) == ["exit_gangplank_NW_back", "exit_gangplank_NW_front"],
          "both banks list the same landmarks")
    check(zones[0]["frames"] == zones[1]["frames"] and "floorArt_pitch_1_9" in zones[0]["frames"], "the new floor is listed in both banks")
    want = ["fountain_0", "floorArt_brick_0_0", "floorArt_pitch_1_9", "terrainBackdrop", "terrainEdge_quay_9"]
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
    check(strips == {"bandNote": "sprites/band/bandNote.png", "kitLance": "sprites/world-props/kitLance.png", "kitSurcoat": "sprites/world-props/kitSurcoat.png"},
          "briefArt.ts lists the kit and the whole band strip only: " + json.dumps(strips))
    with Image.open(root / "public" / "sprites" / "band" / "bandNote.png") as im:
        check(im.size == (20, 11) and im.mode == "RGBA", "the note's strip is 2 frames of 10 x 11")
    check("## Refused" in text and "sanMarcoo.png" in text and "### first" in text, "IMPORT.md reports the refusals and what is still missing")

    # Again: nothing changes.
    first = snapshot()
    import_delivery(delivery, root, catalogue_path, report, dry_run=False)
    check(snapshot() == first, "a second import of the same delivery changes nothing")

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
