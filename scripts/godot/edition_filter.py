#!/usr/bin/env python3
"""The Green Zone test edition's export filters (docs/godot-port/phases/06-green-zone-edition.md, step C).

The TS edition (Vite's mode `greenzone`, vite.config.ts) ships only what its entry reaches: the walk's cast, pickups and
RUN icon among the sprites (src/greenZoneEdition.ts, EDITION_FILES), each environment bank cut down to the edition's
zones (editionBank: the cut manifest and the files it names), the title's and the walk's music only (core/audio/files.ts:
intro and greenzone; the level tracks are the story's, core/audio/storyMusic.ts), none of the story's sounds (the
One-Dog Band's and the beat games', added by StoryFlow) and no story stage. Godot's presets "Web Green Zone", "Android
Green Zone" and (phase 17) "Android Green Zone Release" export every resource (`export_filter="all_resources"`, JSON
data and LICENSES.txt by `include_filter`) minus the `exclude_filter` this script writes from the edition data
(godot/data/green_zone_edition.json and godot/data/edition/<bank>.json, exported from the TS game at the port and
edited as data since) and the art in godot/art/ (the files there, not Godot's .import files beside them):

    python3 -I scripts/godot/edition_filter.py           write the edition presets' filters into godot/export_presets.cfg
    python3 -I scripts/godot/edition_filter.py --check   exit 1 when they differ from what the data gives (verify.sh)
    python3 -I scripts/godot/edition_filter.py --list    print the excluded paths, one a line

Excluded (paths relative to res://, as Godot's filters read them): the presets' own `tests/*, tools/*, branding/*`; every sprite of
godot/art/sprites/ that EDITION_FILES does not name; every file of each bank's folder that its cut manifest does not name
(the bank's own manifest.json included: the edition reads the cut one from godot/data/edition/); godot/art/minigame-art/;
every music file but WALK_MUSIC; the story's baked sounds (STORY_SOUND_GLOBS); the story's stages and plans
(godot/data/maps/, godot/data/plans/, godot/data/themes.json: StoryMaps, which the edition's entry never reaches:
godot/tests/unit/test_green_zone_edition.gd). The sounds and the title's art ship whole. The text is deterministic
(sorted paths): a new delivery to godot/art/ changes it, and `--check` fails until the script is run again.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PRESETS = ROOT / "godot" / "export_presets.cfg"
DATA = ROOT / "godot" / "data"
EDITION_PRESETS = ["Web Green Zone", "Android Green Zone", "Android Green Zone Release"]
# What every preset leaves out (the full game's presets have the same): the tests, the tools, and the icons and the
# boot splash (phase 17: the exporters read them from the project; the boot splash and the project icon are packed raw).
BASE_EXCLUDES = ["tests/*", "tools/*", "branding/*"]
# The title's and the walk's music (src/core/audio/files.ts imports these two; tests/greenZoneEdition.test.ts checks it).
WALK_MUSIC = {"music/intro-music.mp3", "music/greenzone-music.mp3"}
# The story's synthesized sounds, baked (godot/art-baked/audio/): the One-Dog Band's (bandSounds.ts: band*) and the beat
# games' (beatSounds.ts: beat*), which StoryFlow adds; the edition never asks for them.
STORY_SOUND_GLOBS = ["art-baked/audio/band*", "art-baked/audio/beat*"]
# The story's stages and their plans and themes (StoryMaps).
STORY_DATA_GLOBS = ["data/maps/*", "data/plans/*", "data/themes.json"]


ART = ROOT / "godot" / "art"
# Files that are never art: the OS's litter, placeholders of empty folders (scripts/godot/sync_art.py left them out of
# godot/art/ until the switch-over), and the import settings Godot writes beside each asset.
IGNORED_NAMES = {".DS_Store", "Thumbs.db", ".gitkeep"}


def art_files() -> list[str]:
    """Every art file of godot/art/, relative to it, sorted (no .import file, no litter)."""
    if not ART.is_dir():
        raise SystemExit("edition_filter: no godot/art folder")
    return sorted(
        p.relative_to(ART).as_posix()
        for p in ART.rglob("*")
        if p.is_file() and p.name not in IGNORED_NAMES and not p.name.endswith(".import")
    )


def excluded() -> list[str]:
    """Every path the edition's presets leave out (globs and files), sorted after the base ones."""
    edition = json.loads((DATA / "green_zone_edition.json").read_text())
    files = set(edition["EDITION_FILES"])
    banks = edition["EDITION_BANKS"]
    keep_bank: dict[str, set[str]] = {}
    for bank in banks:
        cut = json.loads((DATA / "edition" / f"{bank.replace('-', '_')}.json").read_text())
        keep_bank[bank] = set(cut["files"])
    art = art_files()
    out: set[str] = set()
    for rel in art:
        top, _, rest = rel.partition("/")
        if top == "sprites":
            if rel not in files:
                out.add(f"art/{rel}")
        elif top in keep_bank:
            if rest not in keep_bank[top]:
                out.add(f"art/{rel}")
        elif top == "minigame-art":
            out.add(f"art/{rel}")
        elif top == "music":
            if rel not in WALK_MUSIC:
                out.add(f"art/{rel}")
    for bank in banks:
        if bank not in {p.split("/")[0] for p in art}:
            raise SystemExit(f"edition_filter: no bank folder {bank} in godot/art")
    missing = sorted(f for f in files if f.startswith("sprites/") and f not in art)
    if missing:
        raise SystemExit(f"edition_filter: EDITION_FILES names sprites godot/art does not hold: {', '.join(missing)}")
    return BASE_EXCLUDES + sorted(out) + STORY_SOUND_GLOBS + STORY_DATA_GLOBS


def filter_line() -> str:
    paths = excluded()
    for p in paths:
        if "," in p or '"' in p:
            raise SystemExit(f"edition_filter: a path Godot's filter cannot hold: {p}")
    return 'exclude_filter="' + ", ".join(paths) + '"'


def rewrite(text: str, line: str) -> tuple[str, list[str]]:
    """The presets' text with each edition preset's exclude_filter set to `line`; the presets not found."""
    blocks = re.split(r"(?m)^(?=\[preset\.\d+\]$)", text)
    found: list[str] = []
    out = []
    for b in blocks:
        m = re.search(r'(?m)^name="([^"]*)"$', b)
        if m and m.group(1) in EDITION_PRESETS and re.match(r"\[preset\.\d+\]\n", b):
            found.append(m.group(1))
            if not re.search(r"(?m)^exclude_filter=.*$", b):
                raise SystemExit(f"edition_filter: the preset \"{m.group(1)}\" has no exclude_filter line")
            b = re.sub(r"(?m)^exclude_filter=.*$", lambda _: line, b, count=1)
        out.append(b)
    return "".join(out), [p for p in EDITION_PRESETS if p not in found]


def main(argv: list[str]) -> int:
    if "--list" in argv:
        print("\n".join(excluded()))
        return 0
    line = filter_line()
    text = PRESETS.read_text()
    new, missing = rewrite(text, line)
    if missing:
        print(f"edition_filter: no preset {', '.join(missing)} in godot/export_presets.cfg")
        return 1
    if "--check" in argv:
        if new != text:
            print("edition_filter: the Green Zone presets' filters are stale: python3 -I scripts/godot/edition_filter.py")
            return 1
        print(f"edition_filter: the Green Zone presets' filters are up to date ({len(excluded())} paths)")
        return 0
    if new != text:
        PRESETS.write_text(new)
        print(f"edition_filter: wrote the filters of {', '.join(EDITION_PRESETS)} ({len(excluded())} paths)")
    else:
        print("edition_filter: up to date")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
