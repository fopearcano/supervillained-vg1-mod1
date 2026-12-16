#!/usr/bin/env python3
"""Copy the art the game ships into godot/art/ (the Godot port: docs/godot-port/README.md, D4).

Until the switch-over (phase 18) the delivered art stays where the TypeScript game, the art importer and
ChatGPT's deliveries put it (public/, assets/); this script copies the shipped files into godot/art/, which git
ignores. Godot imports the copies (project.godot's [importer_defaults]), so a fresh clone imports the same way.

    python3 -I scripts/godot/sync_art.py           copy what changed, remove what is gone from the sources
    python3 -I scripts/godot/sync_art.py --check   report what would change; exit 1 if anything would

A file is unchanged when its size and modification time match its source's, or else when its bytes do (the
copy's time is then brought in line). Files in godot/art/ that no source gives any more are removed, with the
`.import` file Godot wrote beside them; every other `.import` file is left to Godot, except for the files Godot
cannot import (SKIP_IMPORT), whose `.import` this script writes as Godot's "Skip" (not imported, not exported).
Nothing is written outside godot/art/.

The title's animated portrait (assets/starting-page-images/app/Zampano-Samemala-4.webp, 110 frames), which Godot
cannot decode, is also exploded with Pillow into godot/art/title/frames/NNN.png and godot/art/title/frames.json
(`title_frames`): each frame cropped as src/core/assets/titleAnim.ts crops it (cropBox: the first frame's dog, alpha at
least ALPHA_CUT on a PROBE_WIDTH-wide probe, plus TITLE.DOG_CROP_MARGIN) and resized to twice the largest width the
title asks (round(DISPLAY.MAX_WIDTH * TITLE.DOG_WIDTH) = 124: the TS's `fw * 2` intermediate of makeFrame), with the
frames' durations; godot/src/core/assets/title_anim.gd makes each width's frames from them. They are made again when the
WebP, the parameters, Pillow's version or a frame file change (frames.json's "key" and each frame's sha256); --check
reports it.
"""
from __future__ import annotations

import filecmp
import hashlib
import json
import math
import os
import shutil
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "godot" / "art"

# (source folder, glob relative to it, folder in godot/art/). '**' globs keep the relative paths below the source.
TABLE: list[tuple[str, str, str]] = [
    ("public/sprites", "**/*", "sprites"),
    ("public/environment-ink", "**/*", "environment-ink"),
    ("public/environment-ink-vibrant", "**/*", "environment-ink-vibrant"),
    ("public/minigame-art", "**/*", "minigame-art"),
    ("assets/music", "*.mp3", "music"),  # not originals/ (the reference recordings)
    ("assets/sounds", "*", "sounds"),
    ("assets/starting-page-images", "Youve_Been_Supervillained_Logo.png", "title"),
    ("assets/starting-page-images/app", "*.webp", "title"),
]

# Copied, but marked "Skip" for Godot's importer (an `.import` file with importer="skip"): the title's animated
# WebP, which Godot's WebP decoder cannot read ("Failed decoding WebP image"). Phase 03 adds its frames, decoded
# with Pillow, beside it; the WebP itself is then neither imported nor exported.
SKIP_IMPORT_GLOBS = ["title/*.webp"]
SKIP_IMPORT_TEXT = '[remap]\n\nimporter="skip"\n'

# Source files the sync never copies (the OS's litter, placeholders of empty folders); in godot/art/ they go.
IGNORED_NAMES = {".DS_Store", "Thumbs.db", ".gitkeep"}

# The title's frames (phase 03): the animated WebP exploded into PNGs at twice the largest title width, cropped as
# src/core/assets/titleAnim.ts crops (godot/src/core/assets/title_anim.gd reads frames.json; its test,
# godot/tests/unit/test_title_anim.gd, checks the parameters below against the TS's and the result against the TS's
# frames). The numbers are the TS's: ALPHA_CUT and PROBE_WIDTH (titleAnim.ts), TITLE.DOG_CROP_MARGIN and
# TITLE.DOG_WIDTH (src/config/ui.ts), DISPLAY.MAX_WIDTH (src/config/display.ts: the widest logical view upright).
TITLE_WEBP = "assets/starting-page-images/app/Zampano-Samemala-4.webp"
TITLE_DIR = Path("title")
TITLE_FRAMES_DIR = TITLE_DIR / "frames"
TITLE_JSON = TITLE_DIR / "frames.json"
TITLE_ALPHA_CUT = 110
TITLE_PROBE_WIDTH = 256
TITLE_DOG_CROP_MARGIN = (0.05, 0.03)
TITLE_DOG_WIDTH = 0.46
TITLE_MAX_VIEW_WIDTH = 270
# Raised when the way the frames are made changes (the frames are then made again on every clone).
TITLE_FRAMES_VERSION = 1


def wanted() -> dict[Path, Path]:
    """Every file godot/art/ should hold: its path relative to godot/art/ -> its source."""
    out: dict[Path, Path] = {}
    for src_dir, pattern, dest in TABLE:
        base = ROOT / src_dir
        if not base.is_dir():
            raise SystemExit(f"sync_art: missing source folder {src_dir}")
        for src in sorted(base.glob(pattern)):
            if not src.is_file() or src.name in IGNORED_NAMES or src.name.endswith(".import"):
                continue
            rel = Path(dest) / src.relative_to(base)
            if rel in out and out[rel] != src:
                raise SystemExit(f"sync_art: {rel} comes from both {out[rel]} and {src}")
            out[rel] = src
    return out


def same(src: Path, dst: Path) -> tuple[bool, bool]:
    """(the copy has the source's bytes, its size and time already match)."""
    s, d = src.stat(), dst.stat()
    if s.st_size != d.st_size:
        return False, False
    if int(s.st_mtime) == int(d.st_mtime):
        return True, True
    return filecmp.cmp(src, dst, shallow=False), False


def inside_art(path: Path) -> Path:
    resolved = path.resolve()
    if ART.resolve() not in resolved.parents:
        raise SystemExit(f"sync_art: refusing to touch {path} (outside godot/art/)")
    return path


def skips_import(rel: Path) -> bool:
    """The file is marked "Skip" for Godot's importer: a SKIP_IMPORT_GLOBS pattern matches its whole path."""
    return any(len(rel.parts) == len(Path(glob).parts) and rel.match(glob) for glob in SKIP_IMPORT_GLOBS)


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
        raise SystemExit("sync_art: the title's frames need Pillow (python3 -m pip install Pillow)") from err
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
        "source": TITLE_WEBP,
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


def title_outputs(src: Path) -> set[Path]:
    """The files the title's frames step owns in godot/art/ (step 1 leaves them, and their .import, alone)."""
    out = {TITLE_JSON}
    for i in range(title_frame_count(src)):
        out.add(title_frame_name(i))
    return out


def main(argv: list[str]) -> int:
    check = "--check" in argv
    unknown = [a for a in argv if a != "--check"]
    if unknown:
        print(__doc__)
        return 2
    files = wanted()
    title_src = ROOT / TITLE_WEBP
    if not title_src.is_file():
        raise SystemExit(f"sync_art: missing {TITLE_WEBP}")
    made = title_outputs(title_src)
    keep = set(files) | made
    copied: list[str] = []
    retimed: list[str] = []
    removed: list[str] = []
    skipped: list[str] = []

    # 1. What no source gives any more goes first, with the .import Godot wrote beside it: a file that became a
    #    folder (or the other way round) is then copied below into a clear place.
    if ART.is_dir():
        for path in sorted(ART.rglob("*")):
            if path.is_dir() and not path.is_symlink():
                continue
            rel = path.relative_to(ART)
            if path.name.endswith(".import") and rel.with_name(path.name[: -len(".import")]) in keep:
                continue  # Godot's import settings: kept while their asset is there
            if rel in keep and path.is_file():
                continue
            removed.append(str(rel))
            if not check:
                inside_art(path).unlink()
        if not check:
            for d in sorted((p for p in ART.rglob("*") if p.is_dir()), key=lambda p: len(p.parts), reverse=True):
                if not any(d.iterdir()):
                    inside_art(d).rmdir()

    # 2. What changed is copied.
    for rel, src in files.items():
        dst = ART / rel
        if dst.is_file():
            equal, timed = same(src, dst)
            if equal:
                if not timed:
                    retimed.append(str(rel))
                    if not check:
                        shutil.copystat(src, inside_art(dst))
                continue
        copied.append(str(rel))
        if not check:
            inside_art(dst).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)

    # 3. What Godot cannot import gets its "Skip".
    for rel in files:
        if not skips_import(rel):
            continue
        marker = ART / rel.with_name(rel.name + ".import")
        if marker.is_file() and marker.read_text() == SKIP_IMPORT_TEXT:
            continue
        skipped.append(str(rel))
        if not check:
            inside_art(marker).parent.mkdir(parents=True, exist_ok=True)
            marker.write_text(SKIP_IMPORT_TEXT)

    # 4. The title's frames, made again when the WebP, the parameters, Pillow's version or a frame file changed.
    title: list[str] = []
    if not title_fresh(title_src):
        title.append(f"{TITLE_JSON} and {len(made) - 1} frames in {TITLE_FRAMES_DIR}")
        if not check:
            make_title_frames(title_src)

    verb = "would" if check else ""
    for label, items in (("remove", removed), ("copy", copied), ("mark skip for the importer", skipped), ("make", title)):
        for item in items:
            print(f"{(verb + ' ' + label).strip()}: {item}")
    print(
        f"sync_art: {len(files)} files; {len(copied)} {'to copy' if check else 'copied'}, "
        f"{len(removed)} {'to remove' if check else 'removed'}, {len(retimed)} unchanged but retimed, "
        f"{len(skipped)} {'to mark' if check else 'marked'} skip; the title's {len(made) - 1} frames "
        f"{('to make' if check else 'made') if title else 'up to date'}"
    )
    if check and (copied or removed or skipped or title):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
