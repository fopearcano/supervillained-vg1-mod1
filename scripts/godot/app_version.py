#!/usr/bin/env python3
"""The apps' version, from one place (docs/godot-port/phases/17-platforms-release.md, step B).

scripts/godot/version.json holds it: {"code": <Android versionCode>, "name": <versionName>}. This script writes it into
every preset of godot/export_presets.cfg that carries a version, so the four Android apps (debug and release, the game
and the Green Zone edition) and the iOS app never disagree:

  - the Android presets: version/code (the code) and version/name (the name);
  - the iOS preset: application/version (CFBundleVersion: the code, digits only) and application/short_version
    (CFBundleShortVersionString: digits and dots only, so the name "port-NN" is "0.NN"; a name already made of up to
    three dot-separated numbers is kept).

    python3 -I scripts/godot/app_version.py                 write them
    python3 -I scripts/godot/app_version.py --check         exit 1 when a preset differs (verify.sh, export.sh)
    python3 -I scripts/godot/app_version.py --set 180 port-18   change version.json, then write

A preset of those platforms without the option's line is an error (the line is kept where Godot wrote it). The web
presets carry no version.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PRESETS = ROOT / "godot" / "export_presets.cfg"
VERSION = ROOT / "scripts" / "godot" / "version.json"


def short_version(name: str) -> str:
    """iOS's user-visible version for the name: "port-17" is "0.17"; "1.2" or "1.2.3" stays."""
    m = re.fullmatch(r"port-(\d+)", name)
    if m:
        return f"0.{int(m.group(1))}"
    if re.fullmatch(r"\d+(\.\d+){0,2}", name):
        return name
    raise SystemExit(f'app_version: the name "{name}" has no iOS form (port-NN, or up to three numbers with dots)')


def wanted(version: dict) -> dict[str, dict[str, str]]:
    """The options' lines each platform's presets must hold, as Godot writes them."""
    code = version.get("code")
    name = version.get("name")
    if not isinstance(code, int) or isinstance(code, bool) or code < 1:
        raise SystemExit(f"app_version: version.json's code must be a whole number above 0 (it is {code!r})")
    if not isinstance(name, str) or not name or '"' in name or "\\" in name:
        raise SystemExit(f"app_version: version.json's name must be a plain text (it is {name!r})")
    return {
        "Android": {"version/code": str(code), "version/name": f'"{name}"'},
        "iOS": {"application/version": f'"{code}"', "application/short_version": f'"{short_version(name)}"'},
    }


def rewrite(text: str, lines: dict[str, dict[str, str]]) -> tuple[str, list[str]]:
    """The presets' text with each versioned preset's options set; the names of the presets it set."""
    blocks = re.split(r"(?m)^(?=\[preset\.\d+(?:\.options)?\]$)", text)
    platform_of: dict[str, tuple[str, str]] = {}
    for b in blocks:
        m = re.match(r"\[preset\.(\d+)\]\n", b)
        if m:
            name = re.search(r'(?m)^name="([^"]*)"$', b)
            platform = re.search(r'(?m)^platform="([^"]*)"$', b)
            platform_of[m.group(1)] = (name.group(1) if name else "?", platform.group(1) if platform else "?")
    done: list[str] = []
    out = []
    for b in blocks:
        m = re.match(r"\[preset\.(\d+)\.options\]\n", b)
        if m and m.group(1) in platform_of and platform_of[m.group(1)][1] in lines:
            preset, platform = platform_of[m.group(1)]
            for key, value in lines[platform].items():
                pattern = rf"(?m)^{re.escape(key)}=.*$"
                if not re.search(pattern, b):
                    raise SystemExit(f'app_version: the preset "{preset}" has no {key} line')
                b = re.sub(pattern, lambda _: f"{key}={value}", b, count=1)
            done.append(preset)
        out.append(b)
    return "".join(out), done


def main(argv: list[str]) -> int:
    version = json.loads(VERSION.read_text())
    if "--set" in argv:
        i = argv.index("--set")
        if len(argv) < i + 3 or not argv[i + 1].isdigit():
            print("usage: app_version.py --set <code> <name>")
            return 2
        version = {"code": int(argv[i + 1]), "name": argv[i + 2]}
        wanted(version)
        VERSION.write_text(json.dumps(version) + "\n")
    lines = wanted(version)
    text = PRESETS.read_text()
    new, done = rewrite(text, lines)
    if not done:
        print("app_version: no Android or iOS preset in godot/export_presets.cfg")
        return 1
    label = f"code {version['code']}, name {version['name']}"
    if "--check" in argv:
        if new != text:
            print(f"app_version: the presets' versions differ from scripts/godot/version.json ({label}): "
                  "python3 -I scripts/godot/app_version.py")
            return 1
        print(f"app_version: every preset at {label} ({len(done)} presets)")
        return 0
    if new != text:
        PRESETS.write_text(new)
        print(f"app_version: wrote {label} into {', '.join(done)}")
    else:
        print(f"app_version: up to date ({label})")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
