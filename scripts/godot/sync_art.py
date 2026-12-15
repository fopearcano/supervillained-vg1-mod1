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
"""
from __future__ import annotations

import filecmp
import os
import shutil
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


def main(argv: list[str]) -> int:
    check = "--check" in argv
    unknown = [a for a in argv if a != "--check"]
    if unknown:
        print(__doc__)
        return 2
    files = wanted()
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
            if path.name.endswith(".import") and rel.with_name(path.name[: -len(".import")]) in files:
                continue  # Godot's import settings: kept while their asset is there
            if rel in files and path.is_file():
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

    verb = "would" if check else ""
    for label, items in (("remove", removed), ("copy", copied), ("mark skip for the importer", skipped)):
        for item in items:
            print(f"{(verb + ' ' + label).strip()}: {item}")
    print(
        f"sync_art: {len(files)} files; {len(copied)} {'to copy' if check else 'copied'}, "
        f"{len(removed)} {'to remove' if check else 'removed'}, {len(retimed)} unchanged but retimed, "
        f"{len(skipped)} {'to mark' if check else 'marked'} skip"
    )
    if check and (copied or removed or skipped):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
