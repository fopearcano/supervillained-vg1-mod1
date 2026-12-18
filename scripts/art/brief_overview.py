#!/usr/bin/env python3
"""
The level 3 brief's overview plans (development only: python3 + Pillow).

Each stage whose buildings the brief asks for, seen as the game shows it (isometric, 32 x 16 px a
tile, light from the left): every building a plain massing block at its footprint and height,
labelled with its catalogue key; the ground by kind; the props and the scripts' markers; ticks
every 5 tiles and the compass. They show the artist where each drawing stands, what stands in
front of it and which face looks where. They are diagrams for the brief: the game never loads them.

  python3 -I scripts/art/brief_overview.py               # from the game's stages (godot/data/maps/)
  python3 -I scripts/art/brief_overview.py --maps DIR    # from stage files DIR/<key>.json
                                                          # (rows, base, buildings: the plan's)

Writes docs/art-brief/level3/overview/<key>.png and overview/stages.json (the stages drawn, which
tests/artBrief.test.ts compares with the game's: run this again after a stage changes). The game's
stages, its legend and its building catalogue are the Godot game's data (scripts/shared/godot_data.py):
godot/data/maps/<key>.json, the LEGEND of godot/data/tools.json (written by the Godot game) and
godot/data/buildings.json; until phase 16 they came from the TS game (scripts/art/stages_json.mts).
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts/shared"))  # python3 -I ignores PYTHONPATH
import godot_data  # noqa: E402

BRIEF = ROOT / "docs/art-brief/level3"
STAGES = ("venice", "stMarks", "lido")
# How each stage is turned from the compass (README rule 2): +i looks 180 + turn degrees, +j 270 + turn.
TURN = {"venice": 0, "stMarks": 0, "lido": 28}

BG = (250, 250, 246)
INK = (20, 20, 24)
GREY = (110, 110, 110)
RED = (215, 0, 0)
GROUND = {  # tiles.ts Ground -> (name, colour)
    0: ("void", BG),
    1: ("grass", (196, 220, 166)),
    2: ("path", (226, 214, 178)),
    3: ("tall grass", (170, 205, 140)),
    4: ("water", (176, 210, 232)),
    5: ("forest", (112, 152, 104)),
    6: ("wood floor", (214, 190, 152)),
    7: ("stone", (214, 211, 200)),
    8: ("sand", (238, 224, 178)),
    9: ("snow", (240, 244, 248)),
    10: ("deep water", (150, 186, 214)),
    11: ("wall block ('%' with no building)", (150, 148, 144)),
    12: ("dock planks", (196, 164, 120)),
    13: ("carpet", (196, 120, 120)),
}
BLOCK = {  # catalogue kind -> (lit +j face, shaded +i face, top)
    "landmark": ((240, 214, 160), (200, 160, 104), (250, 234, 204)),
    "house": ((222, 226, 236), (168, 178, 196), (238, 242, 250)),
    "interior": ((232, 222, 242), (182, 166, 204), (244, 238, 250)),
    "camp": ((236, 230, 196), (196, 184, 132), (246, 242, 220)),
    "ship": ((228, 202, 168), (180, 142, 100), (238, 222, 196)),
    "boat": ((228, 202, 168), (180, 142, 100), (238, 222, 196)),
}
TICK = 5


def fonts():
    for folder in ("/usr/share/fonts/truetype/dejavu/", "/usr/share/fonts/dejavu/", "/Library/Fonts/", ""):
        try:
            return (ImageFont.truetype(folder + "DejaVuSans.ttf", 12), ImageFont.truetype(folder + "DejaVuSans.ttf", 14),
                    ImageFont.truetype(folder + "DejaVuSans-Bold.ttf", 16))
        except OSError:
            continue
    return ImageFont.load_default(12), ImageFont.load_default(14), ImageFont.load_default(16)


FS, F, FB = fonts()


def game_data(name: str) -> dict:
    """A data file of the Godot game (godot/data/<name>.json), its value."""
    got = godot_data.read(name, ROOT)
    if got is None:
        sys.exit(f"brief_overview: no {(godot_data.DATA_DIR / name).as_posix()}.json")
    return got[1]


def game_stages(keys: list[str]) -> dict:
    """The legend (tools.json's LEGEND), the building catalogue (buildings.json: every zone's kinds, the
    city's first, as the game's BUILDINGS) and the named stages (maps/<key>.json: rows, base, theme and
    buildings), as the game has them."""
    stories = game_data("themes")["STORY_MAP_KEYS"]
    missing = [k for k in keys if k not in stories or godot_data.read(f"maps/{k}", ROOT) is None]
    if missing:
        sys.exit(f"brief_overview: no stage {', '.join(missing)} in godot/data/maps/")
    catalogue = game_data("buildings")
    return {"legend": game_data("tools")["LEGEND"], "buildings": {**catalogue["CITY_KINDS"], **catalogue["VENICE_KINDS"]},
            "maps": {k: game_data(f"maps/{k}") for k in keys}}


def blocks_of(catalogue: dict, game_buildings: dict) -> dict[str, dict]:
    """Every building key -> footprint, wall, height, kind: the brief's, else the game's catalogue."""
    out = {}
    for key, d in game_buildings.items():
        out[key] = {"a": d["a"], "b": d["b"], "wall": d["height"], "height": d["height"],
                    "kind": "landmark" if d.get("landmark") else "house"}
    for e in catalogue["items"]:
        if e["group"] == "building":
            a, b = e["footprint"]
            out[e["key"]] = {"a": a, "b": b, "wall": e["wall"], "height": e["height"], "kind": e["kind"]}
    return out


S = 2  # 2 px of the overview a pixel of the game: the labels fit a one-tile house
PAD = 40


class Plan:
    def __init__(self, key: str, stage: dict, legend: dict, blocks: dict[str, dict]):
        self.key, self.stage, self.legend, self.blocks = key, stage, legend, blocks
        self.rows = stage["rows"]
        self.h = len(self.rows)
        self.w = max(len(r) for r in self.rows)
        self.buildings = stage.get("buildings") or []
        unknown = sorted({p["kind"] for p in self.buildings} - set(blocks))
        if unknown:
            sys.exit(f"brief_overview: {key}: buildings not in the catalogue: {', '.join(unknown)}")
        tallest = max([blocks[p["kind"]]["height"] for p in self.buildings] + [0])
        self.ox = PAD + self.h * 16 * S
        self.oy = PAD + tallest * S
        self.size = ((self.w + self.h) * 16 * S + 2 * PAD, (self.w + self.h) * 8 * S + tallest * S + 2 * PAD)

    def at(self, gx: float, gy: float, up: float = 0) -> tuple[float, float]:
        return self.ox + (gx - gy) * 16 * S, self.oy + (gx + gy) * 8 * S - up * S

    def ground(self, glyph: str) -> int:
        entry = self.legend.get(glyph)
        if glyph.isdigit() or entry is None or entry["ground"] == "base":
            return self.legend[self.stage["base"]]["ground"]
        return entry["ground"]


def dashed(d, p, q, fill, dash=4):
    (x0, y0), (x1, y1) = p, q
    n = max(1, int(math.hypot(x1 - x0, y1 - y0) // dash))
    for k in range(0, n, 2):
        d.line([(x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n), (x0 + (x1 - x0) * (k + 1) / n, y0 + (y1 - y0) * (k + 1) / n)], fill=fill)


def overlaps(box, boxes) -> bool:
    return any(box[0] < b[2] and b[0] < box[2] and box[1] < b[3] and b[1] < box[3] for b in boxes)


def draw_map(plan: Plan) -> tuple[Image.Image, set, dict, set, set]:
    """The stage alone, cropped to what is drawn: ground, props, markers, blocks, labels, ticks."""
    image = Image.new("RGB", plan.size, BG)
    d = ImageDraw.Draw(image)
    grounds, props, marks, kinds = set(), {}, set(), set()
    for j, row in enumerate(plan.rows):
        for i, glyph in enumerate(row):
            g = plan.ground(glyph)
            grounds.add(g)
            d.polygon([plan.at(i, j), plan.at(i + 1, j), plan.at(i + 1, j + 1), plan.at(i, j + 1)],
                      fill=GROUND.get(g, ("?", (255, 0, 255)))[1])
    footprints = {(p["i"] + x, p["j"] + y) for p in plan.buildings
                  for x in range(plan.blocks[p["kind"]]["a"]) for y in range(plan.blocks[p["kind"]]["b"])}
    for j, row in enumerate(plan.rows):
        for i, glyph in enumerate(row):
            if (i, j) in footprints:
                continue
            x, y = plan.at(i + 0.5, j + 0.5)
            entry = plan.legend.get(glyph) or {}
            if glyph.isdigit() or entry.get("marker"):
                marks.add(glyph)
                d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=BG, outline=RED, width=2)
                d.text((x, y), glyph, font=F, fill=RED, anchor="mm")
            elif entry.get("prop"):
                props[glyph] = entry["prop"]
                d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=(255, 255, 255), outline=INK)
                d.text((x, y), glyph, font=FS, fill=INK, anchor="mm")

    # The buildings, back to front (by their front corner), as blocks; the eaves dashed.
    order = sorted(plan.buildings, key=lambda p: (p["i"] + plan.blocks[p["kind"]]["a"] + p["j"] + plan.blocks[p["kind"]]["b"], p["i"]))
    for p in order:
        blk = plan.blocks[p["kind"]]
        kinds.add(blk["kind"])
        lit, shaded, top = BLOCK.get(blk["kind"], BLOCK["house"])
        i, j, a, b, hh = p["i"], p["j"], blk["a"], blk["b"], blk["height"]
        L, F_, R, B = (i, j + b), (i + a, j + b), (i + a, j), (i, j)
        d.polygon([plan.at(*L), plan.at(*F_), plan.at(*F_, hh), plan.at(*L, hh)], fill=lit, outline=INK)
        d.polygon([plan.at(*F_), plan.at(*R), plan.at(*R, hh), plan.at(*F_, hh)], fill=shaded, outline=INK)
        d.polygon([plan.at(*B, hh), plan.at(*R, hh), plan.at(*F_, hh), plan.at(*L, hh)], fill=top, outline=INK)
        if blk["wall"] < hh:
            dashed(d, plan.at(*L, blk["wall"]), plan.at(*F_, blk["wall"]), GREY)
            dashed(d, plan.at(*F_, blk["wall"]), plan.at(*R, blk["wall"]), GREY)
    placed: list[tuple] = []
    for p in reversed(order):  # the front blocks' labels first: they hide the ones behind
        blk = plan.blocks[p["kind"]]
        x, y = plan.at(p["i"] + blk["a"] / 2, p["j"] + blk["b"] / 2, blk["height"])
        for dy in (0, -14, 14, -28, 28, 0):
            box = d.textbbox((x, y + dy), p["kind"], font=FS, anchor="mm", stroke_width=2)
            if not overlaps(box, placed):
                break
        placed.append(box)
        d.text((x, y + dy), p["kind"], font=FS, fill=INK, anchor="mm", stroke_width=2, stroke_fill=(255, 255, 255))

    # Ticks every 5 tiles on the two front edges: i along the lower left one, j along the lower right.
    for i in range(0, plan.w + 1, TICK):
        x, y = plan.at(i, plan.h)
        d.line([(x, y), (x - 10, y + 5)], fill=GREY)
        d.text((x - 12, y + 6), f"i {i}" if i == 0 else str(i), font=FS, fill=GREY, anchor="rt")
    for j in range(0, plan.h + 1, TICK):
        x, y = plan.at(plan.w, j)
        d.line([(x, y), (x + 10, y + 5)], fill=GREY)
        d.text((x + 12, y + 6), f"j {j}" if j == 0 else str(j), font=FS, fill=GREY, anchor="lt")
    box = ImageChops.difference(image, Image.new("RGB", image.size, BG)).getbbox()
    image = image.crop((max(0, box[0] - 20), max(0, box[1] - 20), min(image.width, box[2] + 20), min(image.height, box[3] + 20)))
    return image, grounds, props, marks, kinds


def compass(d, key: str, cx: float, cy: float) -> None:
    """N, E, S and W as they lie on the screen (each stage's turn, README rule 2)."""
    bi, bj = math.radians(180 + TURN[key]), math.radians(270 + TURN[key])
    for name, bearing in (("N", 0), ("E", 90), ("S", 180), ("W", 270)):
        beta = math.radians(bearing)
        di, dj = math.cos(beta - bi), math.cos(beta - bj)
        sx, sy = (di - dj) * 16, (di + dj) * 8
        n = math.hypot(sx, sy) or 1
        d.line([(cx, cy), (cx + sx / n * 34, cy + sy / n * 34)], fill=INK if name == "N" else GREY, width=2 if name == "N" else 1)
        d.text((cx + sx / n * 46, cy + sy / n * 46), name, font=F if name == "N" else FS, fill=INK if name == "N" else GREY, anchor="mm")


def draw_plan(plan: Plan, source: str, out: Path) -> None:
    stage, grounds, props, marks, kinds = draw_map(plan)
    lines = [
        "Each block is a building at its footprint and height (wall + roof; the dashed line is the eaves): the room its drawing",
        "has, not its look. Its label is the key of its drawing (pages/<key>.png); stages.json lists where each one stands.",
        "Light from the left: the lit +j face is the lower left one, the shaded +i face the lower right one (README rule 2).",
        f"Ticks every {TICK} tiles: i along the lower left edge, j along the lower right one.",
    ]
    width = max(stage.width, 1100)
    image = Image.new("RGB", (width, 64 + stage.height + 20 + 18 * len(lines) + 120), BG)
    image.paste(stage, (0, 64))
    d = ImageDraw.Draw(image)
    d.text((PAD, 14), f"{plan.key}: {plan.w} x {plan.h} tiles, {len(plan.buildings)} buildings "
           f"({len({p['kind'] for p in plan.buildings})} drawings)", font=FB, fill=INK)
    d.text((PAD, 38), f"Seen as in the game, twice its size: 2 px a pixel of the game ({source}).", font=F, fill=GREY)
    y = 64 + stage.height + 20
    for line in lines:
        d.text((PAD, y), line, font=F, fill=INK)
        y += 18
    y += 8
    x = PAD
    for g in sorted(grounds):
        name, colour = GROUND.get(g, ("?", (255, 0, 255)))
        d.polygon([(x, y + 8), (x + 16, y), (x + 32, y + 8), (x + 16, y + 16)], fill=colour, outline=GREY)
        d.text((x + 38, y + 8), name, font=FS, fill=INK, anchor="lm")
        x += 52 + int(d.textlength(name, font=FS))
    x, y2 = PAD, y + 32
    for kind in sorted(kinds):
        lit, shaded, top = BLOCK.get(kind, BLOCK["house"])
        d.polygon([(x, y2 + 6), (x + 10, y2 + 11), (x + 10, y2 + 21), (x, y2 + 16)], fill=lit, outline=INK)
        d.polygon([(x + 10, y2 + 11), (x + 20, y2 + 6), (x + 20, y2 + 16), (x + 10, y2 + 21)], fill=shaded, outline=INK)
        d.polygon([(x, y2 + 6), (x + 10, y2 + 1), (x + 20, y2 + 6), (x + 10, y2 + 11)], fill=top, outline=INK)
        d.text((x + 26, y2 + 11), kind, font=FS, fill=INK, anchor="lm")
        x += 40 + int(d.textlength(kind, font=FS))
    for glyph, prop in sorted(props.items()):
        d.ellipse([x, y2 + 3, x + 16, y2 + 19], fill=(255, 255, 255), outline=INK)
        d.text((x + 8, y2 + 11), glyph, font=FS, fill=INK, anchor="mm")
        d.text((x + 22, y2 + 11), prop, font=FS, fill=INK, anchor="lm")
        x += 36 + int(d.textlength(prop, font=FS))
    if marks:
        d.ellipse([x, y2 + 2, x + 18, y2 + 20], fill=BG, outline=RED, width=2)
        d.text((x + 24, y2 + 11), "a scene's marker (S: where it starts)", font=FS, fill=INK, anchor="lm")
        x += 30 + int(d.textlength("a scene's marker (S: where it starts)", font=FS))
    if plan.key in TURN:
        compass(d, plan.key, max(x + 90, width - 90), y - 10)
    image = image.crop((0, 0, image.width, y2 + 70))
    out.parent.mkdir(parents=True, exist_ok=True)
    image.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(out, optimize=True)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--maps", type=Path, help="stage files DIR/<key>.json (rows, base, buildings) instead of the game's")
    ap.add_argument("--out", type=Path, default=BRIEF / "overview")
    ap.add_argument("stages", nargs="*", default=list(STAGES))
    args = ap.parse_args()
    catalogue = json.loads((BRIEF / "catalogue.json").read_text())
    game = game_stages([] if args.maps else args.stages)
    blocks = blocks_of(catalogue, game["buildings"])
    drawn = {}
    for key in args.stages:
        if args.maps:
            stage = json.loads((args.maps / f"{key}.json").read_text())
            source = "from the plan's stage files"
        else:
            stage = game["maps"][key]
            source = "from the game's stages, scripts/art/brief_overview.py"
        plan = Plan(key, stage, game["legend"], blocks)
        draw_plan(plan, source, args.out / f"{key}.png")
        drawn[key] = {"base": stage["base"], "rows": list(stage["rows"]),
                      "buildings": [{"kind": p["kind"], "i": p["i"], "j": p["j"]} for p in plan.buildings]}
        print(f"{key}: {plan.w} x {plan.h}, {len(plan.buildings)} buildings -> {(args.out / f'{key}.png').relative_to(ROOT) if (args.out / f'{key}.png').is_relative_to(ROOT) else args.out / f'{key}.png'}")
    text = "{\n" + ",\n".join(
        f'  "{k}": {{\n    "base": {json.dumps(v["base"])},\n    "rows": [\n'
        + ",\n".join(f"      {json.dumps(r)}" for r in v["rows"])
        + '\n    ],\n    "buildings": [\n'
        + ",\n".join(f"      {json.dumps(p)}" for p in v["buildings"])
        + "\n    ]\n  }" for k, v in drawn.items()) + "\n}\n"
    (args.out / "stages.json").write_text(text)


if __name__ == "__main__":
    main()
