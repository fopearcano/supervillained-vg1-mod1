"""The art brief's pages, from its catalogue.json alone (development only: python3 + Pillow).

    python3 -I scripts/art/brief_pages.py [docs/art-brief/level3]

Writes <brief>/pages/ again (its old PNGs removed):
- <key>.png for every key whose `page` is its own (buildings, zone frames, exit thresholds, kit,
  band, the terrain backdrop): the frame at x4, the size to deliver, on a checkerboard (keep it
  transparent), with its guides: the anchor (red cross); for a building the footprint's diamond, its
  lit (+j) and shaded (+i) lower edges named with their compass side, the walls' prism up to the
  wall top with a tick a storey (18 px), the roof's room above to the frame's top (a pole: the pole
  from the footprint's centre; a round tent: the circle inscribed in the footprint; the catalogue's
  `shape`), and a line of the rules for its kind (a box, a hull, a pole, a round tent); for an exit
  threshold its posts and the passage the feet need; for a ground tile its diamond; for a prop the
  tile it stands on; for a zone frame its room (the catalogue's `room`, the green box: the importer
  fits a drawing on any canvas but the frame's exact x4 into it, so the size to deliver is the
  room's x4). Beside it the scale strip at the same x4 (Zampano 30 px, a man 93 px, a storey
  18 px), a close-up of a small frame, and below the numbers, the certainty, what it depicts and
  avoids, and both banks' swatches with the outline inks.
- floor_<material>.png and terrain_<kind>.png: a template sheet, every cell of the group at x4,
  named, its edge sides marked in red (each cell still comes back as its own PNG, `<key>.png`).

The guides are the page's, never the delivery's: a delivery is the drawing alone. Pages are saved
in palette mode (text unsmoothed), optimised. Draws no art: only frames, guides, text and swatches.
"""

from __future__ import annotations

import argparse
import json
import math
import textwrap
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
S = 4  # the delivery's scale
BG = (250, 250, 246)
INK = (20, 20, 24)
GREY = (110, 110, 110)
LIGHT = (175, 175, 175)
CHECK = ((236, 236, 236), (250, 250, 250))
DIAMOND = (206, 228, 245)
DIAMOND_LINE = (0, 110, 190)
LIT = (230, 160, 20)
SHADED = (140, 80, 30)
RED = (215, 0, 0)
GREEN = (0, 140, 60)
VIOLET = (120, 60, 170)
EDGE_SIDES = ((1, "top", "right"), (2, "right", "bottom"), (4, "bottom", "left"), (8, "left", "top"))


def fonts():
    for folder in ("/usr/share/fonts/truetype/dejavu/", "/usr/share/fonts/dejavu/", "/Library/Fonts/", ""):
        try:
            return (ImageFont.truetype(folder + "DejaVuSans.ttf", 14), ImageFont.truetype(folder + "DejaVuSans-Bold.ttf", 18),
                    ImageFont.truetype(folder + "DejaVuSans.ttf", 12))
        except OSError:
            continue
    return ImageFont.load_default(14), ImageFont.load_default(18), ImageFont.load_default(12)


F, FB, FS = fonts()


def rgb(color: str) -> tuple[int, int, int]:
    color = color.lstrip("#")
    return tuple(int(color[k:k + 2], 16) for k in (0, 2, 4))


def draw_on(image: Image.Image) -> ImageDraw.ImageDraw:
    d = ImageDraw.Draw(image)
    d.fontmode = "1"  # unsmoothed text: few colours, a small palette PNG
    return d


def save(image: Image.Image, path: Path) -> None:
    """Palette mode with the page's own colours (exact when there are 256 or fewer), optimised."""
    colors = image.getcolors(256)
    if colors is None:
        paletted = image.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    else:
        flat = [c for _, rgb_ in colors for c in rgb_]
        palette = Image.new("P", (1, 1))
        palette.putpalette(flat + [0] * (768 - len(flat)))
        paletted = image.quantize(palette=palette, dither=Image.Dither.NONE)
    paletted.save(path, optimize=True)


def checker(d, ox, oy, w, h, cell=16):
    for y in range(0, h, cell):
        for x in range(0, w, cell):
            d.rectangle([ox + x, oy + y, ox + min(x + cell, w) - 1, oy + min(y + cell, h) - 1], fill=CHECK[(x // cell + y // cell) % 2])
    d.rectangle([ox - 1, oy - 1, ox + w, oy + h], outline=INK)


def dashed(d, p, q, fill, dash=6, width=1):
    (x0, y0), (x1, y1) = p, q
    length = max(1.0, ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5)
    n = int(length // dash)
    for k in range(0, n, 2):
        a, b = k / n, min(1, (k + 1) / n)
        d.line([(x0 + (x1 - x0) * a, y0 + (y1 - y0) * a), (x0 + (x1 - x0) * b, y0 + (y1 - y0) * b)], fill=fill, width=width)


def cross(d, x, y, size=12, fill=RED):
    d.line([x - size, y, x + size, y], fill=fill, width=3)
    d.line([x, y - size, x, y + size], fill=fill, width=3)


def scale_strip(d, x0, floor_y):
    """Zampano (30 px), a man of the cast (93 px) and one storey (18 px), at x4, standing on floor_y."""
    x = x0
    for name, w, h, col in (("ZAMPANO 30", 22, 30, (240, 240, 240)), ("A MAN 93", 30, 93, (200, 170, 140)), ("1 STOREY 18", 24, 18, (216, 201, 155))):
        d.rectangle([x, floor_y - h * S, x + w * S, floor_y], fill=col, outline=GREY)
        d.text((x, floor_y + 4), name, font=FS, fill=INK)
        x += w * S + 14
    d.text((x0, floor_y - 93 * S - 34), "SCALE at x4 (D11): the cast is drawn", font=FS, fill=INK)
    d.text((x0, floor_y - 93 * S - 18), "about 10x the buildings' scale", font=FS, fill=INK)
    return x


STRIP_W = (22 + 30 + 24) * S + 3 * 14
STRIP_H = 93 * S + 40


def swatches(d, x0, y0, palette, width):
    """Both banks' ramps, one boxed cell a ramp: its name over its colours, each with its hex."""
    y = y0
    d.text((x0, y), "PALETTE (D9): draw with " + palette["draw_with"], font=FS, fill=INK)
    y += 20
    cell_w, cell_h, size = 252, 44, 14
    per_row = max(1, (width + 8) // (cell_w + 8))
    for bank in ("vibrant", "current"):
        label = "VIBRANT (draw with these)" if bank == "vibrant" else "current bank (for reference only)"
        d.text((x0, y), label, font=FS, fill=INK)
        y += 18
        ramps = list(palette[bank].items())
        for n, (ramp, cols) in enumerate(ramps):
            cols = [cols] if isinstance(cols, str) else cols
            cx, cy = x0 + (n % per_row) * (cell_w + 8), y + (n // per_row) * (cell_h + 6)
            d.rectangle([cx, cy, cx + cell_w, cy + cell_h], outline=LIGHT)
            d.text((cx + 6, cy + 4), ramp, font=FS, fill=INK)
            sx = cx + 6
            for col in cols:
                d.rectangle([sx, cy + 23, sx + size, cy + 23 + size], fill=rgb(col), outline=INK)
                d.text((sx + size + 4, cy + 24), col.lower(), font=FS, fill=GREY)
                sx += size + 4 + 62
        y += ((len(ramps) + per_row - 1) // per_row) * (cell_h + 6) + 10
    x = x0
    d.text((x, y + 2), "INKS (outlines, never black)", font=FS, fill=INK)
    x += 200
    for col in palette["inks"]:
        d.rectangle([x, y, x + 16, y + 16], fill=rgb(col), outline=INK)
        d.text((x + 22, y + 2), col.lower(), font=FS, fill=INK)
        x += 100
    return y + 26


def paragraph(d, x0, y, text, width_chars, font=F, fill=INK, step=18):
    for line in textwrap.wrap(text, width_chars):
        d.text((x0, y), line, font=font, fill=fill)
        y += step
    return y


def text_height(text, width_chars, step=18):
    return step * len(textwrap.wrap(text, width_chars))


def notes(e):
    lines = [f"certainty (D12): {e['certainty']}     priority: {e.get('priority', '-')}     target: {e['target']} -> {e.get('out') or '-'}",
             f"banks (D9): {e['banks']}"]
    if e.get("faces"):
        lines.append("faces: " + "; ".join(e["faces"]) + " (light from the left)")
    texts = ["depicts: " + e["depicts"]]
    if e.get("avoid"):
        texts.append("avoid (later than 1202 or wrong): " + e["avoid"])
    if e.get("uses"):
        texts.append("placed: " + (", ".join(f"{stage} x{n}" for stage, n in e["uses"].items()) or "not in level 3 (" + str(e.get("level", "")) + ")"))
    return lines, texts


def building_guides(d, e, P, k):
    """The footprint, its lit and shaded lower edges, then by the kind's shape (the importer's
    `shape`): the walls' prism and a tick a storey; a pole from the footprint's centre to the frame's
    top band; a round tent's wall on the circle inscribed in the footprint (k: the view's scale)."""
    w, h = e["size"]
    a, b = e["footprint"]
    base = h - 8 * (a + b)
    bottom, left, right, top = (16 * a, h), (0, h - 8 * a), (w, h - 8 * b), (16 * b, base)
    d.polygon([P(*top), P(*right), P(*bottom), P(*left)], outline=DIAMOND_LINE, fill=DIAMOND)
    d.line([P(*bottom), P(*left)], fill=LIT, width=5)
    d.line([P(*right), P(*bottom)], fill=SHADED, width=5)
    wall = e["wall"]
    cx, cy = w / 2, h - 4 * (a + b)  # the footprint's centre
    if e.get("shape") == "pole":
        d.line([P(cx, cy), P(cx, cy - e["height"])], fill=VIOLET, width=3)
        cross(d, *P(cx, cy), min(2 * k, 10), VIOLET)
        return
    if e.get("shape") == "round":
        rx, ry = 16 * math.sqrt(2) * min(a, b) / 2, 8 * math.sqrt(2) * min(a, b) / 2
        for y, colour in ((cy, VIOLET), (cy - wall, GREEN)):
            d.ellipse([P(cx - rx, y - ry), P(cx + rx, y + ry)], outline=colour, width=2)
        for x in (cx - rx, cx + rx):
            d.line([P(x, cy), P(x, cy - wall)], fill=GREY, width=2)
        cross(d, *P(cx, cy + ry), min(2 * k, 10), VIOLET)
        return
    for x, y in (left, bottom, right):
        d.line([P(x, y), P(x, y - wall)], fill=GREY, width=2)
    d.line([P(left[0], left[1] - wall), P(bottom[0], bottom[1] - wall), P(right[0], right[1] - wall)], fill=GREEN, width=2)
    dashed(d, P(left[0], left[1] - wall), P(top[0], top[1] - wall), GREEN, width=2)
    dashed(d, P(top[0], top[1] - wall), P(right[0], right[1] - wall), GREEN, width=2)
    for n in range(1, 40):
        if 18 * n > wall:
            break
        x, y = P(bottom[0], bottom[1] - 18 * n)
        d.line([x - 2 * k, y, x + 2 * k, y], fill=INK, width=2)


def building_labels(d, e, P, ox, oy, W):
    """The main view's words: the faces under the frame, the storeys, the wall top, the frame's top."""
    w, h = e["size"]
    a, b = e["footprint"]
    lit, shaded = e["faces"]
    floor = oy + h * S
    d.text((ox, floor + 6), "<- " + lit + " (amber)", font=F, fill=(150, 100, 0))
    label = shaded + " (brown) ->"
    d.text((max(ox, ox + W - d.textlength(label, font=F)), floor + 24), label, font=F, fill=SHADED)
    wall = e["wall"]
    if e.get("shape") == "pole":  # no walls: the pole's guide says it all
        d.text((ox, oy - 18), f"the pole's top: {e['height']} px over its foot", font=FS, fill=VIOLET)
        return
    for n in range(1, 40):
        if 18 * n > wall or e.get("shape") == "round":
            break
        x, y = P(16 * a, h - 18 * n)
        d.text((x + 10, y - 8), f"{n}", font=FS, fill=INK)
    tx, ty = P(w, h - 8 * b - wall)
    d.text((min(ox + W + 6, tx + 6), ty - 8), f"wall top {wall} px", font=FS, fill=GREEN)
    d.text((ox, oy - 18), f"the frame's top: the roof's highest point, {e['height']} px above the diamond", font=FS, fill=VIOLET)


def landmark_guides(d, e, P, k):
    """The posts (violet), the passage the feet walk through (amber), the front piece's empty feet box (red)."""
    ax, ay = e["anchor"]
    back, front = ((54, 51), (18, 65)) if "_NW_" in e["key"] else ((18, 51), (54, 65))
    for x, y in (back, front):
        cx, cy = P(x + 0.5, y + 0.5)
        d.ellipse([cx - 2 * k, cy - 2 * k, cx + 2 * k, cy + 2 * k], outline=VIOLET, width=3)
    d.rectangle([*P(ax - 4, ay - 9), *P(ax + 5, ay + 3)], outline=LIT, width=3)
    if e["key"].endswith("_front"):
        d.rectangle([*P(ax - 3, ay - 4), *P(ax + 4, ay + 3)], outline=RED, width=3)


def ground_tile(e):
    """True for a ground frame (32 wide, its anchor the tile's top corner, the tile at its foot)."""
    w, h = e["size"]
    return [w, *e["anchor"]] == [32, 16, h - 16]


def tile_guide(d, e, P, k):
    """The ground tile: a 32 x 16 ground frame's own diamond, or the tile a prop stands on."""
    ax, ay = e["anchor"]
    if ground_tile(e):
        pts = [(16, ay), (32, ay + 8), (16, ay + 16), (0, ay + 8)]
    else:
        pts = [(ax, ay - 8), (ax + 16, ay), (ax, ay + 8), (ax - 16, ay)]
    d.polygon([P(*p) for p in pts], outline=DIAMOND_LINE, width=2)


def room_guide(d, e, P, k):
    """A zone frame's room (the catalogue's `room`, x1 and y1 excluded): the box the importer fits a
    drawing into (scripts/art/import_brief.py, fit_room)."""
    x0, y0, x1, y1 = e["room"]
    (ax, ay), (bx, by) = P(x0, y0), P(x1, y1)
    d.rectangle([ax, ay, bx - 1, by - 1], outline=GREEN, width=2 if k < 8 else 3)


def guides(d, e, P, k):
    group = e["group"]
    if e.get("room"):
        room_guide(d, e, P, k)
    if group == "building":
        building_guides(d, e, P, k)
    elif group == "landmark":
        landmark_guides(d, e, P, k)
    elif e["key"] != "terrainBackdrop" and not e["key"].startswith("bookPulley") and e["size"][0] >= 32:
        tile_guide(d, e, P, k)
    cross(d, *P(*e["anchor"]), min(3 * k, 14))


def legend(e):
    """The page's second and third lines: the numbers, and what the guides' colours mean."""
    group = e["group"]
    if group == "building":
        a, b = e["footprint"]
        numbers = f"footprint {a} tiles along i x {b} along j; height above the diamond {e['wall']} (walls) + {e['roof']} (roof) = {e['height']} px; w = 16(a+b), h = 8(a+b) + height, anchor (16a, h)."
        if e.get("onWater"):
            return (numbers, "ON WATER: the waterline sits on the two lower edges (the water is the stage's, not the drawing's); green: the hull's top; amber / brown: the lit / shaded sides.",
                    "THE HULL ALONE: stern to bow across the frame's width (the spur included); no sea, ripples or reflection; gaps in the rigging transparent.")
        if e.get("shape") == "pole":
            return (numbers, "blue: the footprint; violet: the pole, its foot on the footprint's centre (the violet cross), its top at the frame's top band.",
                    "A POLE: the flag within the frame; a base, if any, under 3/4 of the tile's width; no ground plate, no shadow (the red cross is the tile's front corner).")
        if e.get("shape") == "round":
            return (numbers, "blue: the footprint; violet: the circle inscribed in it, where the tent's wall stands (its front point the violet cross); green: the wall's top.",
                    "A ROUND TENT: its wall as wide as that circle; ropes and pegs inside the diamond; no ground plate, no shadow.")
        return (numbers, "blue: the footprint (the ground under it); amber: the lit +j lower edge; brown: the shaded +i lower edge; green: the wall top, a tick a storey; nothing below the two lower edges.",
                "A door step, steps, a plinth, an outside stair: inside the diamond, not below its edges. Openings (arches, windows seen through): transparent, not white.")
    if group == "landmark":
        return ("A non-solid threshold in two pieces: the back piece is drawn behind him, the front piece over him.",
                "violet: the posts; amber: the passage his feet walk through (under 45% opaque, both pieces together); red: the feet's box, EMPTY in the front piece.")
    if e["key"] == "terrainBackdrop":
        return ("The stage's backdrop: the engine repeats it in both directions (a tiling sprite).",
                "Water only, no horizon, no islands; seamless left to right and top to bottom.")
    if e["key"].startswith("bookPulley"):
        return ("The Wonders Book's close-up (a page, not the world): drawn from its top-left corner.", "The guides are the page's: deliver the drawing alone.")
    if ground_tile(e):
        return ("A ground frame: the tile's diamond under it, its top corner the anchor.", "blue: the tile (32 x 16). The guides are the page's: deliver the drawing alone.")
    if e["size"][0] < 32:
        return ("A small thing in the world: the red cross is where it touches the ground (a tile is 32 x 16, wider than the frame).",
                "The guides are the page's: deliver the drawing alone.")
    return ("A thing standing in the world: the red cross is where it touches the ground.",
            "blue: the tile it stands on (32 x 16), centred on the anchor, for scale. The guides are the page's: deliver the drawing alone.")


def page(e, palette, path):
    w, h = e["size"]
    ax, ay = e["anchor"]
    W, H = w * S, h * S
    zoom = next((z for z in (12, 8) if w * z <= 576 and h * z <= 576), 0) if w <= 40 or e["group"] == "landmark" else 0
    M, T = 40, 162 if e["group"] == "building" else 144  # a building's page has a third line of rules
    body_h = max(H, STRIP_H, h * zoom + 40)
    text_w = 1240 - 2 * M
    chars = 150
    lines, texts = notes(e)
    notes_h = 18 * len(lines) + sum(text_height(t, chars) + 4 for t in texts)
    img_w = max(M + W + 70 + (w * zoom + 50 if zoom else 0) + STRIP_W + M, 1240)
    img_h = T + body_h + 46 + notes_h + 800
    image = Image.new("RGB", (img_w, img_h), BG)
    d = draw_on(image)
    ox, oy = M, T + body_h - H
    checker(d, ox, oy, W, H)
    P = lambda x, y: (ox + x * S, oy + y * S)
    guides(d, e, P, S)
    group = e["group"]
    if group == "building":
        building_labels(d, e, P, ox, oy, W)
    x = ox + W + 50
    if zoom:
        zx, zy = x, T + body_h - h * zoom
        checker(d, zx, zy, w * zoom, h * zoom, cell=zoom * 2)
        for k in range(0, w + 1):
            d.line([zx + k * zoom, zy, zx + k * zoom, zy + h * zoom - 1], fill=(226, 226, 226))
        for k in range(0, h + 1):
            d.line([zx, zy + k * zoom, zx + w * zoom - 1, zy + k * zoom], fill=(226, 226, 226))
        guides(d, e, lambda px, py: (zx + px * zoom, zy + py * zoom), zoom)
        d.text((zx, zy - 34), f"close-up x{zoom}: one square is", font=FS, fill=INK)
        d.text((zx, zy - 18), "a pixel of the 1:1 frame", font=FS, fill=INK)
        x = zx + w * zoom + 50
    scale_strip(d, x, T + body_h)
    title = f"{e['key']}   ({group}{', ' + e['kind'] if e.get('kind') else ''}{', on water' if e.get('onWater') else ''})"
    d.text((ox, 10), title, font=FB, fill=INK)
    ground = "every pixel opaque (it fills its square)" if e["key"] == "terrainBackdrop" else "transparent around the drawing, 1-bit alpha"
    numbers, colours, *rule = legend(e)
    if e.get("room"):  # the importer fits it into its room: the size to deliver is the room's x4
        x0, y0, x1, y1 = e["room"]
        rw, rh = x1 - x0, y1 - y0
        d.text((ox, 38), f"DELIVER {e['file']}: {rw * S} x {rh * S} px (its room at x4), {ground}.", font=F, fill=INK)
        d.text((ox, 58), f"The frame at 1:1: {w} x {h} px, anchor ({ax}, {ay}): ({ax * S}, {ay * S}) at x4, the red cross. "
                         f"Its room: {rw} x {rh} px at ({x0}, {y0}), the green box.", font=F, fill=INK)
        colours = "green: its room (the catalogue's `room`, where the game draws it); " + colours[:1].lower() + colours[1:]
        rule = [f"The drawing is fitted into its room, its proportions kept, standing on the room's bottom row; only a canvas exactly x4 "
                f"of the whole frame ({W} x {H} px) is taken as drawn, where it is drawn."]
    else:
        d.text((ox, 38), f"DELIVER {e['file']}: {W} x {H} px (x4), {ground}.", font=F, fill=INK)
        d.text((ox, 58), f"The frame at 1:1: {w} x {h} px, anchor ({ax}, {ay}): ({ax * S}, {ay * S}) at x4, the red cross.", font=F, fill=INK)
    d.text((ox, 78), numbers, font=F, fill=INK)
    d.text((ox, 98), colours, font=FS, fill=GREY)
    if rule:
        d.text((ox, 116), rule[0], font=FS, fill=VIOLET)
    y = T + body_h + (50 if group == "building" else 30)
    for line in lines:
        d.text((ox, y), line, font=F, fill=INK)
        y += 18
    for t in texts:
        y = paragraph(d, ox, y, t, chars) + 4
    bottom = swatches(d, ox, y + 8, palette, text_w)
    save(image.crop((0, 0, img_w, bottom + 12)), path)


def sheet(items, palette, title, path):
    """A template sheet: every cell of the group at x4 in a grid, named, its edge sides in red."""
    cols = 6
    cw, ch = 32 * S + 46, 16 * S + 58
    rows = (len(items) + cols - 1) // cols
    first = items[0]
    depicts = first["depicts"].split(". Phase")[0].split("; an edge line")[0]
    if first["group"] == "terrain":
        depicts = first["depicts"].split(", on the side(s)")[0].split("; transparent")[0]
    head = 126
    notes_h = text_height("depicts: " + depicts, 150) + 60
    image = Image.new("RGB", (max(cols * cw + 80, 1240), head + rows * ch + notes_h + 800), BG)
    d = draw_on(image)
    d.text((40, 10), title, font=FB, fill=INK)
    d.text((40, 38), "Each cell comes back as its own PNG at x4 (128 x 64), named exactly as written under it (" + first["file"] + "), on a transparent ground.", font=F, fill=INK)
    if first["group"] == "floor":
        how = ("A floor tile fills its diamond; anchor (16, 0) is the top corner. floorArt_<material>_<phase>_<edges>: the FIRST number is the phase, "
               "the tile's parity (vary the pattern between phases so the floor does not repeat); the SECOND is the edge mask, the sides where the "
               "neighbour is another material, drawn in red (bits 1 up-right, 2 down-right, 4 down-left, 8 up-left; 9 = up-right + up-left): draw its border there. "
               "E: essential (draw first).")
    elif first["key"].startswith("terrainEdge"):
        lies = {"shore": "on a WATER tile, along the side(s) where it meets sand, earth or grass", "quay": "on a WATER tile, along the side(s) where it meets paving, a pier, a floor or a wall",
                "masonry": "on the ground, along the side(s) where it meets a wall", "verge": "on a path or grass, along the side(s) where it meets the thicket"}[first["key"].split("_")[1]]
        how = (f"An overlay drawn {lies} (src/core/assets/terrainArt.ts, terrainEdgeFrames): transparent but along its red side(s) "
               "(terrainEdge_<kind>_<edges>: the number is the edge mask, bits 1 up-right, 2 down-right, 4 down-left, 8 up-left). Anchor (16, 0) is the top corner.")
    else:
        how = "A detail laid on paving, inside the tile's diamond; anchor (16, 0) is the top corner."
    paragraph(d, 40, 58, how, 160, font=FS, step=16)
    for n, e in enumerate(items):
        x0, y0 = 40 + (n % cols) * cw, head + (n // cols) * ch
        checker(d, x0, y0, 32 * S, 16 * S)
        P = lambda x, y, x0=x0, y0=y0: (x0 + x * S, y0 + y * S)
        corner = {"top": (16, 0), "right": (32, 8), "bottom": (16, 16), "left": (0, 8)}
        d.polygon([P(*corner[c]) for c in ("top", "right", "bottom", "left")], outline=DIAMOND_LINE)
        for bit, p, q in EDGE_SIDES:
            if e.get("edges", 0) & bit:
                d.line([P(*corner[p]), P(*corner[q])], fill=RED, width=5)
        cross(d, *P(16, 0), 6)
        d.text((x0, y0 + 16 * S + 4), e["key"], font=FS, fill=INK)  # the file's name, whole
        tags = []
        if "exists_now" in e:
            tags.append(("redraw" if e["exists_now"] else "NEW", GREEN if e["exists_now"] else RED))
        if e.get("essential"):
            tags.append(("E", VIOLET))
        tags.append((e.get("priority", ""), GREY))
        tx = x0
        for text, color in tags:
            d.text((tx, y0 + 16 * S + 20), text, font=FS, fill=color)
            tx += d.textlength(text, font=FS) + 8
    y = head + rows * ch + 6
    y = paragraph(d, 40, y, "depicts: " + depicts, 150)
    y = paragraph(d, 40, y, f"certainty (D12): {first['certainty']}   target: {first['target']} -> {first['out']}   banks (D9): {first['banks']}", 150)
    bottom = swatches(d, 40, y + 12, palette, max(cols * cw, 1160))
    save(image.crop((0, 0, image.width, bottom + 12)), path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("brief", nargs="?", type=Path, default=ROOT / "docs" / "art-brief" / "level3")
    args = parser.parse_args()
    catalogue = json.loads((args.brief / "catalogue.json").read_text(encoding="utf-8"))
    out = args.brief / "pages"
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.png"):
        old.unlink()
    palette, items = catalogue["palette"], catalogue["items"]
    sheets: dict[str, list] = {}
    pages = 0
    for e in items:
        if not e.get("page"):
            continue
        if e["page"] == f"pages/{e['key']}.png":
            page(e, palette, out / f"{e['key']}.png")
            pages += 1
        else:
            sheets.setdefault(e["page"], []).append(e)
    for name, group in sheets.items():
        stem = Path(name).stem
        sheet(group, palette, f"{stem}: {len(group)} cells ({group[0]['group']})", out / Path(name).name)
        pages += 1
    size = sum(p.stat().st_size for p in out.glob("*.png"))
    print(f"{pages} pages, {size // 1024} KB -> {out}")


if __name__ == "__main__":
    main()
