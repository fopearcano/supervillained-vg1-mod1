"""Rasterize the Color Ink terrain supplements into the runtime's fixed 406 × 146 atlas.

A cell the zone lists as `delivered` (a drawing from the art brief, imported by
scripts/art/import_brief.py) is kept as it is in the atlas: never repainted.
"""

import json
import math
import random
from pathlib import Path

from PIL import Image, ImageColor, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
BANKS = ("environment-ink", "environment-ink-vibrant")
TILE_W, TILE_H = 32, 16
ATLAS_W, ATLAS_H = 406, 146
BACKDROP_SIZE = 128
EDGES = ("shore", "quay", "masonry", "verge")

# Backdrop, surface accent and the palette families each is painted against.
ZONES = {
    "ch01_greenzone": ("canopy", "petals", "grass"),
    "ch01_study": ("boards", "woodgrain", "floor"),
    "ch02_darkwood": ("canopy", "fern", "grass"),
    "ch02_jerusalem": ("mist", "dust", "sand"),
    "ch02_road": ("mist", "gravel", "path"),
    "ch03_venice": ("lagoon", "brick", "stone"),
    "ch04_sea": ("ocean", "woodgrain", "floor"),
    "ch05_zara": ("mist", "gravel", "stone"),
    "ch06_island": ("ocean", "shell", "sand"),
    "ch06_winter": ("mist", "drift", "snow"),
    "ch07_constantinople": ("mist", "brick", "stone"),
    "ch07_palace": ("mosaic", "inlay", "stone"),
    "ch08_shattered": ("shards", "fracture", "path"),
    "ch08_study": ("boards", "woodgrain", "floor"),
    "ch08_greenzone": ("canopy", "leaves", "grass"),
}


def rgb(color):
    return ImageColor.getrgb(color) if isinstance(color, str) else color


def mix(first, second, strength):
    return tuple(round(a + (b - a) * strength) for a, b in zip(rgb(first), rgb(second)))


def ink(color, alpha=255):
    return (*rgb(color), alpha)


def tile_position(index):
    return (2 + index % 8 * (TILE_W + 2), 2 + index // 8 * (TILE_H + 2))


def inside_tile(x, y):
    return abs((x + 0.5 - 16) / 16) + abs((y + 0.5 - 8) / 8) <= 1


def edge_palette(palette, kind):
    water = palette.get("deep", palette["water"])
    wall = palette.get("wall", ("#c5b584", "#8e7c56", "#e3d4a9"))
    forest = palette["forest"]
    if kind == "shore":
        return ink(water[1], 205), ink(water[2], 172), ink(mix(water[2], "#f4fff0", 0.49), 217)
    if kind == "quay":
        return ink(mix(water[1], palette["path"][1], 0.48), 222), ink(water[2], 164), ink(mix(water[2], "#e3efe1", 0.32), 199)
    if kind == "masonry":
        return ink(mix(wall[1], "#191023", 0.40), 184), ink(wall[1], 124), ink(wall[2], 174)
    return ink(forest[1], 162), ink(forest[0], 92), ink(forest[2], 134)


def edge_ink(kind, depth, grain, colors):
    shadow, wash, gleam = colors
    if kind == "shore":
        if depth < 0.11:
            return shadow
        if depth < 0.24 + grain * 0.06:
            return gleam if grain > 0.45 else wash
        if depth < 0.37 and grain > 0.91:
            return wash
    elif kind == "quay":
        if depth < 0.16:
            return shadow
        if depth < 0.27:
            return gleam if grain > 0.50 else wash
    elif kind == "masonry":
        if depth < 0.11:
            return shadow
        if depth < 0.21:
            return gleam if grain > 0.58 else wash
        if depth < 0.29 and grain > 0.84:
            return shadow
    else:
        if depth < 0.16 + grain * 0.12:
            return shadow if grain > 0.67 else wash
        if depth < 0.39 and grain > 0.89:
            return gleam
    return (0, 0, 0, 0)


def paint_edges(atlas, palette):
    rng = random.Random(775)
    grain = [[rng.random() for _ in range(TILE_W // 2)] for _ in range(TILE_H)]
    for kind_index, kind in enumerate(EDGES):
        colors = edge_palette(palette, kind)
        for mask in range(1, 16):
            ax, ay = tile_position(kind_index * 15 + mask - 1)
            for y in range(TILE_H):
                for x in range(TILE_W):
                    if not inside_tile(x, y):
                        continue
                    u, v = (x + 0.5 - 16) / 16, (y + 0.5 - 8) / 8
                    distances = (1 - u + v, 1 - u - v, 1 + u - v, 1 + u + v)
                    depth = min(d for i, d in enumerate(distances) if mask & (1 << i))
                    atlas.putpixel((ax + x, ay + y), edge_ink(kind, depth, grain[y][x // 2], colors))


def paint_accent(palette, accent, material, variant):
    tile = Image.new("RGBA", (TILE_W, TILE_H))
    art = ImageDraw.Draw(tile)
    base, dark, light = palette.get(material, palette["path"])
    deep = ink(mix(dark, "#222032", 0.22), 128)
    gleam = ink(mix(light, base, 0.25), 205)
    shade = ink(mix(dark, base, 0.40), 170)
    rng = random.Random(808 + variant)
    anchors = ((8, 8), (14, 5), (17, 10), (23, 8))
    for i, (x, y) in enumerate(rng.sample(anchors, 3)):
        if accent == "petals":
            petal = ink(palette["flowers"][(i + variant) % len(palette["flowers"])], 215)
            art.line((x, y + 1, x + 1, y + 3), shade)
            art.line((x - 1, y, x + 1, y), petal)
            art.point((x, y - 1), petal)
            art.point((x, y), ink("#f4cd70", 255))
        elif accent in ("fern", "leaves"):
            warm_leaf = ink(mix(light, "#e29c3e", 0.58), 208) if accent == "leaves" else gleam
            art.line((x - 1, y + 2, x + 2, y - 2), deep)
            art.line((x, y + 1, x + 2, y + 1), warm_leaf)
            art.line((x - 1, y - 1, x + 1, y - 1), warm_leaf)
        elif accent == "woodgrain":
            art.line((x - 3, y - 1, x - 1, y, x + 2, y, x + 4, y + 1), shade)
            art.line((x - 1, y + 1, x + 2, y + 1), gleam)
            art.point((x + 2, y), deep)
        elif accent == "brick":
            art.line((x - 3, y - 1, x + 1, y + 1, x + 5, y - 1), shade)
            art.line((x, y + 2, x + 3, y + 1), gleam)
        elif accent == "inlay":
            x, y = 16, 8
            carpet = palette.get("carpet", palette["path"])
            gold = ink(mix(carpet[2], ("#e3b862", "#d290ad", "#90c1b4", "#eec995")[variant], 0.45), 205)
            art.polygon([(x, y - 3), (x + 6, y), (x, y + 3), (x - 6, y)], fill=shade)
            art.polygon([(x, y - 2), (x + 4, y), (x, y + 2), (x - 4, y)], fill=gold)
            art.polygon([(x, y - 1), (x + 2, y), (x, y + 1), (x - 2, y)], fill=deep)
            art.line((x - variant, y, x + variant, y), gleam)
            break
        elif accent == "fracture":
            art.line((x - 2, y - 2, x, y, x - 1, y + 2, x + 2, y + 3), deep)
            art.line((x + 1, y - 1, x + 4, y - 2), gleam)
        elif accent == "shell":
            art.line((x - 1, y + 2, x + 3, y + 2), shade)
            art.polygon([(x, y + 1), (x + 1, y - 1), (x + 3, y), (x + 3, y + 1)], fill=gleam)
            art.point((x + 1, y), ink("#f8dec8", 232))
        elif accent in ("drift", "dust"):
            art.line((x - 3, y, x - 1, y - 1, x + 3, y - 1), gleam)
            art.line((x, y + 1, x + 4, y + 1), shade)
        else:
            art.line((x - 2, y + 1, x + 2, y + 1), deep)
            art.line((x - 1, y, x + 1, y), gleam)
    for y in range(TILE_H):
        for x in range(TILE_W):
            if not inside_tile(x, y):
                tile.putpixel((x, y), (0, 0, 0, 0))
    return tile


def paint_backdrop(palette, motif, seed):
    size = BACKDROP_SIZE
    bg = palette["background"]
    swatch = palette.get("deep", palette["water"]) if motif in ("lagoon", "ocean") else palette["forest"]
    if motif in ("boards", "mosaic", "shards"):
        swatch = palette.get("floor", palette["path"])
    rng = random.Random(seed)
    backdrop = Image.new("RGB", (size, size))
    # Soft, periodic blocks of ink give the repeating field depth without a hard seam.
    for y in range(size):
        for x in range(size):
            wave = math.sin((x * 2 + y) * math.tau / size) + math.cos((y * 2 - x) * math.tau / size)
            veil = max(0, round((wave + 2) * 2)) / 65
            backdrop.putpixel((x, y), mix(bg, swatch[0], veil))
    art = ImageDraw.Draw(backdrop)
    faint = mix(bg, swatch[1], 0.28)
    middle = mix(bg, swatch[0], 0.21)
    light = mix(bg, swatch[2], 0.21)
    if motif in ("lagoon", "ocean"):
        for _ in range(37):
            x, y, length = rng.randrange(3, 106), rng.randrange(4, 125), rng.randrange(4, 19)
            art.line((x - 2, y + 1, x + length + 2, y + 1), middle)
            art.line((x, y, x + length, y), light if rng.randrange(4) == 0 else faint)
            if length > 14:
                art.line((x + 4, y - 1, x + 8, y - 1), light)
    elif motif == "boards":
        for y in range(8, 128, 16):
            art.line((0, y, size - 1, y), faint)
            art.line((0, y + 1, size - 1, y + 1), middle)
            x = rng.randrange(16, 111)
            art.line((x, y + 1, x, y + 15), faint)
        for _ in range(35):
            x, y = rng.randrange(3, 106), rng.randrange(3, 124)
            art.line((x, y, x + rng.randrange(4, 18), y), light)
    elif motif == "mosaic":
        for y in range(16, 128, 32):
            for x in range(16, 128, 32):
                art.polygon([(x, y - 8), (x + 13, y), (x, y + 8), (x - 13, y)], outline=middle)
                art.polygon([(x, y - 2), (x + 4, y), (x, y + 2), (x - 4, y)], fill=light)
    else:
        for _ in range(33):
            x, y = rng.randrange(5, 116), rng.randrange(5, 119)
            length = rng.randrange(3, 11)
            if motif == "canopy":
                art.polygon([(x - 3, y + 2), (x + 1, y - 2), (x + length, y - 2), (x + length - 2, y + 2)], fill=middle)
                art.line((x + 1, y, x + min(length, 5), y - 1), light)
            elif motif == "shards":
                art.polygon([(x, y - 3), (x + length, y + 1), (x - 1, y + 2)], fill=middle, outline=faint)
                art.point((x, y - 3), light)
            else:
                art.line((x, y, x + length, y), middle)
                art.line((x - 2, y + 1, x + 2, y + 1), faint)
    return backdrop.convert("RGBA")


def terrain_cells():
    """The atlas's cells by frame name (src/core/assets/terrainArt.ts, terrainArtworkFrames)."""
    names = [f"terrainEdge_{kind}_{mask}" for kind in EDGES for mask in range(1, 16)]
    names += [f"terrainAccent_{variant}" for variant in range(4)]
    cells = {name: (*tile_position(i), TILE_W, TILE_H) for i, name in enumerate(names)}
    cells["terrainBackdrop"] = (276, 2, BACKDROP_SIZE, BACKDROP_SIZE)
    return cells


def keep_delivered(atlas, zone, path):
    """Put the zone's delivered cells back from the atlas on disk (one drawing, never repainted)."""
    cells = terrain_cells()
    delivered = [name for name in zone.get("delivered", []) if name in cells]
    if not delivered or not path.is_file():
        return
    with Image.open(path) as old:
        old = old.convert("RGBA")
        for name in delivered:
            x, y, w, h = cells[name]
            atlas.paste(old.crop((x, y, x + w, y + h)), (x, y))


def main():
    for bank in BANKS:
        directory = ROOT / "public" / bank
        manifest_path = directory / "manifest.json"
        raw = manifest_path.read_bytes().decode("utf-8")
        newline = "\r\n" if "\r\n" in raw else "\n"
        manifest = json.loads(raw)
        for index, (zone_id, zone) in enumerate(manifest["zones"].items()):
            backdrop, accent, material = ZONES[zone_id]
            atlas = Image.new("RGBA", (ATLAS_W, ATLAS_H))
            paint_edges(atlas, zone["palette"])
            for variant in range(4):
                atlas.paste(paint_accent(zone["palette"], accent, material, variant), tile_position(60 + variant))
            atlas.paste(paint_backdrop(zone["palette"], backdrop, 335 + index * 34), (276, 2))
            zone["terrain"] = name = f"{zone_id}-terrain.png"
            keep_delivered(atlas, zone, directory / name)
            atlas.save(directory / name, optimize=True)
        manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline=newline)


if __name__ == "__main__":
    main()
