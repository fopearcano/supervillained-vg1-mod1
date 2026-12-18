#!/usr/bin/env python3
"""The title page's animated portrait of Zampano made into the frames the game plays (godot/art/title/frames/NNN.png and
godot/art/title/frames.json, read by godot/src/core/assets/title_anim.gd and checked by godot/tests/unit/test_title_anim.gd).

    python3 -I scripts/art/title_frames.py [<webp>]           make the frames again (from <webp>, by default the archived
                                                              art-archive/title/Zampano-Samemala-4.webp)
    python3 -I scripts/art/title_frames.py [<webp>] --check   report whether they are up to date; exit 1 if not

Godot cannot decode the animated WebP. Until the switch-over (port phase 18) scripts/godot/sync_art.py exploded it on
every clone; since then the frames are committed art and this is the tool for a new portrait (a delivery's WebP: put
it in art-archive/title/, run this, then npm run prepare and commit the frames with their .import files). Each frame is
cropped as the TypeScript game's titleAnim.ts cropped it (cropBox: the first frame's dog, alpha at least ALPHA_CUT on a
PROBE_WIDTH-wide probe, plus TITLE.DOG_CROP_MARGIN) and resized to twice the largest width the title asks
(round(DISPLAY.MAX_WIDTH * TITLE.DOG_WIDTH) = 124), with the frames' durations. frames.json's "key" records the WebP,
the parameters and the Pillow that made them: another Pillow version reads as not up to date (it may resample a pixel
otherwise), which is why the check is not in npm run verify. Needs Pillow (npm run setup installs it).
"""
from __future__ import annotations

import hashlib
import json
import math
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "godot" / "art"
TITLE_WEBP = "art-archive/title/Zampano-Samemala-4.webp"
TITLE_DIR = Path("title")
TITLE_FRAMES_DIR = TITLE_DIR / "frames"
TITLE_JSON = TITLE_DIR / "frames.json"
# The numbers are the TS's: ALPHA_CUT and PROBE_WIDTH (titleAnim.ts), TITLE.DOG_CROP_MARGIN and TITLE.DOG_WIDTH
# (Config.TITLE), DISPLAY.MAX_WIDTH (Config.DISPLAY: the widest logical view upright); test_title_anim.gd checks them.
TITLE_ALPHA_CUT = 110
TITLE_PROBE_WIDTH = 256
TITLE_DOG_CROP_MARGIN = (0.05, 0.03)
TITLE_DOG_WIDTH = 0.46
TITLE_MAX_VIEW_WIDTH = 270
# Raised when the way the frames are made changes.
TITLE_FRAMES_VERSION = 1


def inside_art(path: Path) -> Path:
    resolved = path.resolve()
    if ART.resolve() not in resolved.parents:
        raise SystemExit(f"title_frames: refusing to touch {path} (outside godot/art/)")
    return path


def js_round(x: float) -> int:
    """JavaScript's Math.round of a finite double: the nearest integer, a half up (Python's round() halves to even)."""
    f = math.floor(x)
    return int(f) + 1 if x - f >= 0.5 else int(f)


def bits(x: float) -> str:
    """A double as JsData reads it exactly: "d:" and its 16 hex digits (godot/src/port/js_data.gd)."""
    return "d:" + struct.pack(">d", x).hex()


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def title_key(src: Path) -> dict:
    """What the frames are made from: the WebP's bytes, the parameters and the Pillow that decodes and resizes them
    (frames.json's "key")."""
    return {
        "sha256": sha256(src),
        "bytes": src.stat().st_size,
        "version": TITLE_FRAMES_VERSION,
        "pillow": pillow_version(),
        "probeWidth": TITLE_PROBE_WIDTH,
        "alphaCut": TITLE_ALPHA_CUT,
        "cropMargin": [bits(TITLE_DOG_CROP_MARGIN[0]), bits(TITLE_DOG_CROP_MARGIN[1])],
        "dogWidth": bits(TITLE_DOG_WIDTH),
        "maxViewWidth": TITLE_MAX_VIEW_WIDTH,
    }


def title_frame_name(i: int) -> Path:
    return TITLE_FRAMES_DIR / f"{i:03d}.png"


def title_frame_count(src: Path) -> int:
    """The WebP's frame count (read from its header: nothing decoded)."""
    image = pillow().open(src)
    try:
        return int(getattr(image, "n_frames", 1))
    finally:
        image.close()


def pillow():
    try:
        from PIL import Image  # noqa: PLC0415 (only the title's frames need it)
    except ImportError as err:
        raise SystemExit("title_frames: the frames need Pillow (python3 -m pip install Pillow)") from err
    return Image


def pillow_version() -> str:
    """The Pillow in use (its resampling makes the frames: another version may draw them differently)."""
    pillow()
    import PIL  # noqa: PLC0415

    return str(PIL.__version__)


def smooth_draw(image, box: tuple[int, int, int, int], w: int, h: int):
    """The part `box` (x0, y0, x1, y1) of an RGBA frame drawn at w x h with smoothing, as Chromium's createImageBitmap
    (resizeQuality 'high') and drawImage (imageSmoothingQuality 'high') did it for the title in the harness's Chromium:
    each output pixel's centre sampled bilinearly (Pillow's transform premultiplies the alpha, as the canvas does).
    Measured against the TS's frames (test_title_anim.gd): at the largest width, no pixel on the other side of the
    alpha cut and the colour within a mean of 0.1 levels."""
    Image = pillow()
    return image.transform((w, h), Image.Transform.EXTENT, box, Image.Resampling.BILINEAR)


def crop_box(image, sw: int, sh: int) -> dict:
    """titleAnim.ts's cropBox: the box (source px) of the dog in `image` plus TITLE.DOG_CROP_MARGIN, clamped to the
    frame. The same doubles as the TS's (Python's floats are IEEE doubles; floor and ceil as Math's)."""
    pw = TITLE_PROBE_WIDTH
    ph = js_round((sh * pw) / sw)
    probe = smooth_draw(image, (0, 0, sw, sh), max(1, pw), max(1, ph))
    a = probe.getchannel("A").tobytes()
    x0, y0, x1, y1 = pw, ph, -1, -1
    for y in range(ph):
        row = a[y * pw : (y + 1) * pw]
        for x in range(pw):
            if row[x] < TITLE_ALPHA_CUT:
                continue
            if x < x0:
                x0 = x
            if x > x1:
                x1 = x
            if y < y0:
                y0 = y
            if y > y1:
                y1 = y
    if x1 < 0:
        return {"x": 0, "y": 0, "w": sw, "h": sh}
    k = sw / pw
    mx, my = TITLE_DOG_CROP_MARGIN
    bw = (x1 - x0 + 1) * k
    bh = (y1 - y0 + 1) * k
    x = max(0, math.floor(x0 * k - bw * mx))
    y = max(0, math.floor(y0 * k - bh * my))
    xe = min(sw, math.ceil((x1 + 1) * k + bw * mx))
    ye = min(sh, math.ceil((y1 + 1) * k + bh * my))
    return {"x": x, "y": y, "w": xe - x, "h": ye - y}


def title_fresh(src: Path) -> bool:
    """frames.json was made from this WebP with these parameters, and every frame file it lists is as it was written."""
    path = ART / TITLE_JSON
    if not path.is_file():
        return False
    try:
        meta = json.loads(path.read_text())
    except (OSError, ValueError):
        return False
    if not isinstance(meta, dict) or meta.get("key") != title_key(src):
        return False
    frames = meta.get("frames")
    if not isinstance(frames, list) or len(frames) != meta.get("count"):
        return False
    for i, entry in enumerate(frames):
        if not isinstance(entry, dict) or entry.get("file") != title_frame_name(i).relative_to(TITLE_DIR).as_posix():
            return False
        f = ART / TITLE_DIR / entry["file"]
        if not f.is_file() or sha256(f) != entry.get("sha256"):
            return False
    return True


def make_title_frames(src: Path) -> int:
    """Decodes the WebP and writes every frame's PNG and frames.json (titleAnim.ts's decodeInto, at the largest title
    width: the frame size it would ask, cropBox of the first frame, every frame's duration as WebCodecs gives it, in
    microseconds). Returns the frame count."""
    Image = pillow()
    largest = js_round(TITLE_MAX_VIEW_WIDTH * TITLE_DOG_WIDTH)
    image = Image.open(src)
    try:
        count = int(getattr(image, "n_frames", 1))
        sw, sh = image.size
        box = None
        fw = fh = 0
        durations: list[int | None] = []
        frames: list[dict] = []
        out_dir = inside_art(ART / TITLE_FRAMES_DIR)
        out_dir.mkdir(parents=True, exist_ok=True)
        for i in range(count):
            image.seek(i)
            image.load()
            frame = image.convert("RGBA")
            if box is None:
                box = crop_box(frame, sw, sh)
                fw = largest
                fh = max(1, js_round((box["h"] * largest) / box["w"]))
            # makeFrame's createImageBitmap(img, box, {resizeWidth: fw * 2, resizeHeight: fh * 2}).
            scaled = smooth_draw(frame, (box["x"], box["y"], box["x"] + box["w"], box["y"] + box["h"]), fw * 2, fh * 2)
            dest = ART / title_frame_name(i)
            scaled.save(inside_art(dest), format="PNG")
            frames.append({"file": title_frame_name(i).relative_to(TITLE_DIR).as_posix(), "sha256": sha256(dest)})
            # ImageDecoder's `duration` (microseconds; null where the file gives none: the TS then takes 100 ms).
            ms = image.info.get("duration")
            durations.append(None if ms is None else int(ms) * 1000)
    finally:
        image.close()
    meta = {
        "source": src.relative_to(ROOT).as_posix() if ROOT in src.parents else src.name,
        "key": title_key(src),
        "sourceWidth": sw,
        "sourceHeight": sh,
        "box": box,
        "largestWidth": largest,
        "width": fw * 2,
        "height": fh * 2,
        "count": count,
        "durations": durations,
        "frames": frames,
    }
    lines = [f"{json.dumps(k)}:{json.dumps(v)}" for k, v in meta.items() if k not in ("durations", "frames")]
    lines.append(f'"durations":{json.dumps(durations)}')
    lines.append('"frames":[\n' + ",\n".join(json.dumps(f) for f in frames) + "\n]")
    inside_art(ART / TITLE_JSON).write_text("{\n" + ",\n".join(lines) + "\n}\n")
    return count


def main(argv: list[str]) -> int:
    check = "--check" in argv
    rest = [a for a in argv if a != "--check"]
    if len(rest) > 1 or any(a.startswith("-") for a in rest):
        print(__doc__)
        return 2
    src = Path(rest[0]).resolve() if rest else ROOT / TITLE_WEBP
    if not src.is_file():
        raise SystemExit(f"title_frames: no {src}")
    if title_fresh(src):
        print(f"title_frames: the {title_frame_count(src)} frames are up to date")
        return 0
    if check:
        print("title_frames: the frames are not those of this WebP, these numbers and this Pillow: run it without --check")
        return 1
    count = make_title_frames(src)
    # Frames past the new count go, with the .import Godot wrote beside them.
    for path in sorted((ART / TITLE_FRAMES_DIR).glob("*.png")):
        if path.stem.isdigit() and int(path.stem) >= count:
            inside_art(path).unlink()
            imp = path.with_name(path.name + ".import")
            if imp.is_file():
                inside_art(imp).unlink()
    print(f"title_frames: {count} frames made in godot/art/{TITLE_FRAMES_DIR} (then npm run prepare, and commit them)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
