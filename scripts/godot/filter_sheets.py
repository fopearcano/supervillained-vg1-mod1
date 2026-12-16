"""The side-by-side sheets of the filter cards (phase 02, step C): python3 -I scripts/godot/filter_sheets.py

Run from the repository root after scripts/godot/filter_cards.mjs (TS) and godot/tools/filter_cards.gd (Godot), which
leave build/shots/filters/{card,ts-<name>,godot-<name>}.png and cards.json. For every card: a sheet
docs/screens-godot/compare/filter-<name>.png (the card, the TS filter, the Godot shader, and where they differ: red
where a channel differs by more than 8, orange by 3 to 8, yellow by 1 or 2, over the TS output dimmed), each panel
twice the size, the premultiplied outputs shown over a grey checker; and a line with the share of identical pixels
(RGBA exactly), of pixels within 2/255 on every channel, and the largest difference. Then the glitch drawn the
transition's way (three times the size on a TextureRect) against the 1:1 Godot glitch scaled up three times.
"""
import json
import os
import sys

from PIL import Image, ImageDraw

SRC = "build/shots/filters"
OUT = "docs/screens-godot/compare"
SCALE = 2


def checker(w, h):
    bg = Image.new("RGBA", (w, h))
    px = bg.load()
    for y in range(h):
        for x in range(w):
            v = 96 if (x // 8 + y // 8) % 2 else 64
            px[x, y] = (v, v, v, 255)
    return bg


def over(im, premultiplied):
    """`im` over a grey checker: premultiplied colours add, straight ones blend."""
    w, h = im.size
    bg = checker(w, h)
    out = Image.new("RGBA", (w, h))
    a_px, b_px, o_px = im.load(), bg.load(), out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = a_px[x, y]
            br, bgc, bb, _ = b_px[x, y]
            k = (255 - a) / 255
            if premultiplied:
                o_px[x, y] = (min(255, round(r + br * k)), min(255, round(g + bgc * k)), min(255, round(b + bb * k)), 255)
            else:
                f = a / 255
                o_px[x, y] = (round(r * f + br * k), round(g * f + bgc * k), round(b * f + bb * k), 255)
    return out


def compare(a, b):
    """(identical share, within-2 share, largest difference, diff map) of two RGBA images of one size."""
    w, h = a.size
    pa, pb = a.load(), b.load()
    same = near = 0
    worst = 0
    diff = Image.new("RGBA", (w, h))
    pd = diff.load()
    for y in range(h):
        for x in range(w):
            ca, cb = pa[x, y], pb[x, y]
            d = max(abs(ca[i] - cb[i]) for i in range(4))
            worst = max(worst, d)
            if d == 0:
                same += 1
            if d <= 2:
                near += 1
            r, g, bl, _ = ca
            dim = (r // 3, g // 3, bl // 3, 255)
            pd[x, y] = dim if d == 0 else (255, 230, 0, 255) if d <= 2 else (255, 140, 0, 255) if d <= 8 else (255, 0, 0, 255)
    return same / (w * h), near / (w * h), worst, diff


def label(img, text):
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, len(text) * 6 + 6, 12], fill=(0, 0, 0, 255))
    d.text((3, 1), text, fill=(255, 255, 255, 255))


def main():
    if not os.path.exists(f"{SRC}/cards.json"):
        print("filter_sheets: run scripts/godot/filter_cards.mjs and godot/tools/filter_cards.gd first", file=sys.stderr)
        return 2
    spec = json.load(open(f"{SRC}/cards.json"))
    os.makedirs(OUT, exist_ok=True)
    card = Image.open(f"{SRC}/card.png").convert("RGBA")
    w, h = card.size
    lines = []
    for c in spec["cards"]:
        name = c["name"]
        ts = Image.open(f"{SRC}/ts-{name}.png").convert("RGBA")
        gd = Image.open(f"{SRC}/godot-{name}.png").convert("RGBA")
        same, near, worst, diff = compare(ts, gd)
        panels = [("CARD", over(card, False)), ("TS (PIXI, CHROMIUM SWIFTSHADER)", over(ts, True)),
                  ("GODOT (OPENGL3, LLVMPIPE)", over(gd, True)), ("DIFFERENCES (YELLOW <=2, ORANGE <=8, RED >8)", diff)]
        sheet = Image.new("RGBA", (w * SCALE * 2 + 8, h * SCALE * 2 + 8 + 16), (24, 24, 24, 255))
        for k, (title, im) in enumerate(panels):
            p = im.resize((w * SCALE, h * SCALE), Image.NEAREST)
            label(p, title)
            sheet.paste(p, ((k % 2) * (w * SCALE + 8), (k // 2) * (h * SCALE + 8)))
        uni = ", ".join(f"{k} {v}" for k, v in c["uniforms"].items())
        text = f"{name}: {uni}  |  identical {same * 100:.2f}%, within 2/255 {near * 100:.2f}%, largest difference {worst}"
        ImageDraw.Draw(sheet).text((4, h * SCALE * 2 + 12), text, fill=(255, 255, 255, 255))
        sheet.convert("RGB").save(f"{OUT}/filter-{name}.png")
        lines.append(text)
    x3 = f"{SRC}/godot-glitch-x3.png"
    if os.path.exists(x3):
        big = Image.open(x3).convert("RGBA")
        small = Image.open(f"{SRC}/godot-glitch.png").convert("RGBA").resize(big.size, Image.NEAREST)
        same, near, worst, _ = compare(big, small)
        lines.append(f"glitch drawn x3 (the transition's TextureRect) vs the 1:1 glitch scaled up: identical {same * 100:.2f}%, "
                     f"within 2/255 {near * 100:.2f}%, largest difference {worst}")
    for line in lines:
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
