#!/usr/bin/env python3
"""A level's art brief packed for ChatGPT: the kit the owner gives it, and the prompt for the job.

    python3 -I scripts/art/chatgpt_kit.py            # docs/art-brief/level3/chatgpt/ + kit/Venice_Art_Kit.zip
    python3 -I scripts/art/chatgpt_kit.py --check    # fails if the committed texts in chatgpt/ are stale

The brief (catalogue.json, pages/, overview/) is written for any artist; this script turns the part an
image model can draw well into a job for ChatGPT: the drawings in numbered batches, each with the file
name to save it under and a ready-made image prompt (WORKLIST.md), the rules (RULES.md), the prompt
the owner pastes (PROMPT.txt) and the owner's steps (START-HERE.md). Those four texts are committed in
the brief's chatgpt/ folder, so an import knows what ChatGPT was asked. The zip adds the spec sheets
of the drawings in the kit, the overviews and the style references (the game as it looks now, and the
props an earlier ChatGPT pack drew for the game, enlarged); it is rebuilt, never committed (kit/ is
ignored). Nothing here draws: the images are copied, the atlas's props only cut out and enlarged.

Left out of the kit, each for a later one (KIT_LEAVES_OUT): the ground tiles (floors, terrain cells,
the tile-like zone frames), the One-Dog Band's frames (an animation exact to the pixel, and a whole
strip is taken only at its exact proportions), the gangplank exits (a gap exact to the pixel where the
feet pass) and the dressed ships of 4.1. Every other key of priority first or next is in exactly one
batch (checked).
"""
from __future__ import annotations

import argparse
import io
import json
import sys
import zipfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
BRIEF = ROOT / "docs/art-brief/level3"
TEXTS = BRIEF / "chatgpt"
KIT_DIR = BRIEF / "kit"
KIT_NAME = "Venice_Art_Kit"
BRANCH = "claude/gifted-lovelace-ftvgq0"

# The batches, in the order to draw them: what the player sees most first (the catalogue's `first`),
# a family to a batch so a chat keeps one look, at most 9 drawings so a batch's zip stays under the
# 25 MB GitHub takes in a browser.
BATCHES: list[tuple[str, list[str]]] = [
    ("the style test: a shed, a house, the basilica", ["vl1x2b", "vh2x4a", "sanMarco"]),
    ("the Piazza San Marco", ["sanMarcoCampanile", "palazzoDucale", "procuratia", "procuratiaEnd",
                              "sanGeminiano", "ospizioOrseolo", "sanMarcoCanonica"]),
    ("Castello, the Arsenale and the Lido's abbey", ["sanZaccaria", "bragora", "arsenaleGate", "arsenaleShed",
                                                     "vHullOnStocks", "sanNicolo", "sanNicoloCampanile",
                                                     "sanNicoloMonastery"]),
    ("the low buildings placed most, a tall house, the knight's kit", ["vl1x1a", "vl1x1b", "vl1x2a", "vl2x1a",
                                                                       "vl2x1b", "vl3x3a", "vh4x2b",
                                                                       "kitSurcoat", "kitLance"]),
    ("the ships", ["vGalleyI", "vGalleyJ", "vDogeGalleyJ", "vTransportI", "vTransportJ",
                   "vRoundShipI", "vRoundShipJ"]),
    ("inside San Marco: walls and piers", ["smWallN", "smWallE", "smCutS", "smCutW", "smCutW3",
                                           "smPier", "smPierCut"]),
    ("inside San Marco: the furnishings, and the lagoon backdrop", ["smScreen", "smAmbo", "smApse",
                                                                    "smCiborium", "terrainBackdrop"]),
    ("the Venetian houses", ["vh2x2b", "vh2x3b", "vh2x4b", "vh2x4c", "vh3x3a", "vh3x3b", "vh4x2a", "vh4x2c"]),
    ("the other low buildings and the barges", ["vl2x2a", "vl2x2b", "vl2x3a", "vl3x2a", "vl3x2b",
                                                "vBargeI", "vBargeJ"]),
    ("the crusaders' camp on the Lido", ["vBannerBlue", "vBannerGreen", "vBannerRed", "vCouncilAwning",
                                         "vLandingShed", "vMarketBooth", "vPavilionA", "vPavilionB"]),
    ("props: the well, the post, the stall, the tents, the far ships", ["fountain_0", "pole_0", "stall_0", "crate_0",
                                                                        "tent_0", "tent_1", "galley_0", "galley_1"]),
    ("props: the trees, the vine, the scrub, the precinct wall", ["tree_0", "tree_1", "tree_2", "vine_0",
                                                                  "forestTree_0", "forestTree_1",
                                                                  "wallBlock_0", "wallBlock_1"]),
]
FIRST_BATCHES = 7  # batches 1-7 hold every `first` key of the kit

TILE_FRAMES = {"deep_0", "deep_1", "wallBase_0", "forest_0", "forest_1", "forest_2",
               "tallGrass_0", "tallGrass_1", "tallGrass_2"}


def kit_leaves_out(item: dict) -> str | None:
    """Why a key is not in this kit (None: it is)."""
    key, group = item["key"], item["group"]
    if item.get("target") == "other":
        return "another brief's"
    if item.get("priority") == "later":
        return "later (the other floor phases, the edges, the accents, the dressed ships of 4.1)"
    if group == "floor" or (group == "terrain" and key != "terrainBackdrop") or key in TILE_FRAMES:
        return "a ground tile (a later kit: tiles that must join exactly)"
    if group == "band":
        return "the One-Dog Band (a later kit: an animation exact to the pixel)"
    if key.startswith("exit_"):
        return "a gangplank exit (a later kit: the gap where the feet pass is exact to the pixel)"
    return None


# --- the per-drawing text -------------------------------------------------------------------------

STYLE_LINE = ("Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: "
              "no anti-aliasing, glow or drop shadow. Openings you see through are transparent. "
              "No text, letters or signature. Venice, 1201-1202.")


def ratio_words(w: int, h: int) -> str:
    r = w / h
    if abs(r - 1) <= 0.1:
        return "about as tall as it is wide"
    if r > 1:
        return f"{r:.1f} times as wide as it is tall"
    return f"{1 / r:.1f} times as tall as it is wide"


def canvas_words(w: int, h: int) -> str:
    r = w / h
    if r > 1.25:
        return "a landscape canvas"
    if r < 0.8:
        return "a portrait canvas"
    return "a square canvas"


def storeys(wall: int) -> str:
    if wall < 18:
        return "lower than one storey"
    s = round(wall / 18 * 2) / 2
    return f"about {s:g} storey{'s' if s > 1 else ''}"


def faces(item: dict) -> tuple[str, str]:
    """(lower-left, lower-right) as "WEST, lit" from the catalogue's "+j face: WEST, LIT"."""
    lit = shaded = ""
    for f in item.get("faces", []):
        side, where = f.split(":", 1)
        compass, light = [p.strip() for p in where.split(",")]
        words = f"{compass}, {light.lower()}"
        if side.strip() == "+j face":
            lit = words
        else:
            shaded = words
    return lit, shaded


def where_words(item: dict) -> str:
    uses = item.get("uses") or {}
    if not uses:
        return ""
    return ", ".join(f"{stage} x{n}" if n > 1 else stage for stage, n in uses.items())


def building_prompt(item: dict) -> list[str]:
    a, b = item["footprint"]
    w, h = item["size"]
    w4, h4 = item["size_x4"]
    dw, dh = 16 * (a + b), 8 * (a + b)
    lit, shaded = faces(item)
    height, wall, roof = item["height"], item["wall"], item["roof"]
    whole = (f"The whole drawing at 1:1 is {w} x {h} px, {ratio_words(w, h)}: keep exactly that outline; "
             f"drawn 4x it is {w4} x {h4}.")
    tile = "tile" if a * b == 1 else "tiles"
    lines = [f"Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), "
             f"one object alone on a transparent background, {canvas_words(w, h)}.",
             f"What: {item['depicts']}"]
    if item.get("onWater"):
        along = ("from the upper left down to the lower right, its broadside the lower-left face" if a > b else
                 "from the upper right down to the lower left, its broadside the lower-right face")
        lines.append(f"Footprint: {a} x {b} {tile}, a diamond {dw} x {dh} px at 1:1. The hull alone, its length running "
                     f"{along}, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the "
                     f"diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.")
        lines.append(f"Faces: the lower-left ({lit}), the lower-right ({shaded}).")
        lines.append(f"Height: the hull and its masts reach {height} px above the diamond. {whole}")
    elif item.get("shape") == "pole":
        lines.append(f"Footprint: one tile, a diamond {dw} x {dh} px at 1:1. A pole whose foot stands at the diamond's "
                     f"centre, rising {height} px to the top of the frame; no ground plate, at most a small base "
                     f"narrower than 3/4 of the tile.")
        lines.append(f"Height: {height} px. {whole}")
    elif item.get("shape") == "round":
        lines.append(f"Footprint: {a} x {b} {tile}, a diamond {dw} x {dh} px at 1:1. A ROUND tent standing on the circle "
                     f"inscribed in the diamond, its wall as wide as that circle; ropes and pegs inside the diamond, "
                     f"nothing below its two lower edges.")
        lines.append(f"Height: {height} px above the ground at its peak. {whole}")
    else:
        lines.append(f"Footprint: {a} x {b} {tile}, a diamond {dw} x {dh} px at 1:1. The lower-left face ({lit}) runs "
                     f"along {a} {'tile' if a == 1 else 'tiles'}, the lower-right face ({shaded}) along {b} "
                     f"{'tile' if b == 1 else 'tiles'}. The walls rise straight up from the diamond's edges; nothing "
                     f"below its two lower edges (no ground, shadow, plinth, steps or stair outside it).")
        lines.append(f"Height: walls {wall} px ({storeys(wall)}) + roof {roof} px = {height} px above the diamond. {whole}")
    lines.append(STYLE_LINE)
    if item.get("avoid"):
        lines.append(f"Avoid: {item['avoid']}.")
    return lines


def object_prompt(item: dict) -> list[str]:
    w, h = item["size"]
    w4, h4 = item["size_x4"]
    on_ground = "lying on the ground" if item["group"] == "kit" else "standing on the ground"
    lines = [f"Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a "
             f"transparent background, {canvas_words(w, h)}.",
             f"What: {item['depicts']}",
             f"Size: {w} x {h} px at 1:1, {ratio_words(w, h)}, {on_ground} at the bottom of the drawing; drawn 4x it is "
             f"{w4} x {h4}. No ground patch and no shadow under it.",
             STYLE_LINE]
    if item.get("avoid"):
        lines.append(f"Avoid: {item['avoid']}.")
    return lines


def backdrop_prompt(item: dict) -> list[str]:
    w, h = item["size"]
    w4, h4 = item["size_x4"]
    return ["A seamless tileable pixel-art texture, OPAQUE edge to edge (no transparency), a square canvas: "
            "it repeats left-right and top-bottom with no visible seam.",
            f"What: {item['depicts']}",
            "Deep green-grey lagoon water in the deep-water ramp #107087, #0c566c, #168fa8, small ripple strokes "
            "lying flat as on the game's isometric water; hard pixel edges, no gradient.",
            f"Size: {w} x {h} px at 1:1; drawn 4x it is {w4} x {h4}.",
            f"Avoid: {item['avoid']}; tropical blue."]


def entry(item: dict, number: str) -> str:
    key = item["key"]
    if key == "terrainBackdrop":
        kind, prompt = "the backdrop (opaque, seamless)", backdrop_prompt(item)
    elif item["group"] == "building":
        a, b = item["footprint"]
        kind, prompt = f"{item['kind']}, {a} x {b} tiles", building_prompt(item)
    else:
        kind, prompt = {"zone frame": "prop", "kit": "a piece of the knight's kit"}.get(item["group"], item["group"]), object_prompt(item)
    facts = [f"Save as: **{key}.png**", f"spec sheet: pages/{key}.png", f"certainty: {item['certainty']}"]
    where = where_words(item)
    if where:
        facts.insert(2, f"stands in: {where} (the overview's block labelled {key})")
    out = [f"### {number}  {key}  ({kind})", "", " · ".join(facts), "", "```text", *prompt, "```", ""]
    return "\n".join(out)


# --- the texts ------------------------------------------------------------------------------------

def batch_zip(n: int) -> str:
    return f"Venice_Art_{n:02d}.zip"


def worklist(index: dict[str, dict]) -> str:
    total = sum(len(keys) for _, keys in BATCHES)
    out = ["# The worklist: level 3, Venice 1201-1202", "",
           f"{total} drawings in {len(BATCHES)} batches. Batches 1-{FIRST_BATCHES} are the first priority (what the player sees "
           f"most), {FIRST_BATCHES + 1}-{len(BATCHES)} the next. Each entry gives the file name to save the drawing under "
           f"(`<name>.png`), its spec sheet, where it stands, and the image prompt to use. RULES.md holds for every one.",
           "", "Not in this kit (later kits): the ground tiles (floors, shores, quays, the lagoon and masonry tiles, the "
           "dune grass), the One-Dog Band's animation frames, the gangplank exits and the six dressed ships of level 4.1. "
           "Until a drawing is delivered the game shows a plain block labelled with its name, so any drawing can be skipped.",
           "", "| batch | what | drawings | deliver as |", "|---|---|---|---|"]
    for n, (title, keys) in enumerate(BATCHES, 1):
        out.append(f"| {n} | {title} | {len(keys)} | {batch_zip(n)} |")
    out.append("")
    for n, (title, keys) in enumerate(BATCHES, 1):
        priority = "first priority" if n <= FIRST_BATCHES else "next priority"
        out += [f"## Batch {n}: {title}", "",
                f"{len(keys)} drawings, {priority}. Deliver as **{batch_zip(n)}**: the PNGs below, each named as given, "
                f"at the zip's root.", ""]
        for m, key in enumerate(keys, 1):
            out.append(entry(index[key], f"{n}.{m}"))
    return "\n".join(out).rstrip() + "\n"


RULES = """# The rules for every drawing (level 3, Venice 1201-1202)

1. **Pixel art, isometric at 2:1.** A tile is a diamond 32 px wide and 16 px tall at the game's size
   (1:1): its edges rise 1 px for every 2 px across (26.57 degrees). Not true isometric (30 degrees):
   at 30 degrees a drawing does not sit on its tiles.
2. **A building stands on a footprint** of a x b tiles: a diamond 16(a+b) px wide and 8(a+b) px tall at
   1:1. Its walls rise straight up from the diamond; you see two faces, the lower-left one and the
   lower-right one. **Nothing is drawn below the diamond's two lower edges**: no ground, no shadow, no
   plinth, steps or stair outside it (a door step or an outside stair stands inside the diamond).
   A **ship** is the hull alone, from one side of the frame to the other, its keel on the two lower
   edges, with no water under it (the game draws the water). A **banner** is a pole whose foot stands at
   the tile's centre. A **round tent** stands on the circle inscribed in its diamond.
3. **The height** above the diamond is given for each drawing (walls + roof). A storey is about 18 px, a
   roof about 12 px. **Never taller**: the whole drawing keeps the outline the worklist gives (its width
   and height at 1:1).
4. **Light from the left**: the lower-left face is lit, the lower-right face shaded. The worklist names
   each face's compass direction (the Lido's map is turned, so there they are WNW and SSW). Some
   descriptions use the map's axes: the **+j face** is the lower-left (lit) one, the **+i face** the
   lower-right (shaded) one; **along i** runs down to the right on screen, **along j** down to the left.
5. **Outlines** in the three inks #0a5a5b, #063f43, #211b2b, never black.
6. **Hard pixel edges**: every pixel opaque or transparent. No anti-aliasing, soft edges, drop shadows,
   glow or gradients.
7. **A transparent background** (a PNG with alpha). Openings you see through (arches, belfries, the gap
   between a sail and its mast, a gate's arch) are transparent too, not white. The one exception is the
   lagoon backdrop, opaque all over.
8. **Colours**: the VIBRANT ramps below (every spec sheet shows them; ignore the sheets' "current bank"
   teal ramps, they are for reference only).
   - roof #f06456 #975554 #f0ac8e
   - wall and stone #d8c99b #89947f #e6d7ab
   - floor and dock (timber) #8e5b3b #5b5044 #c7a983
   - cloth and carpet #d86843 #895849 #e6ae86
   - sand and path #d2b06d #858463 #e3cc98
   - water #168fa8 #107087 #94bfb1; deep water #107087 #0c566c #168fa8
   - grass #5c9c63 #3c785d #b2c494; foliage #205a57 #5c9c63 #b2c494; flowers #f06456 #9cb7b4 #f0e1b7
9. **The time is 1201-1202**: brick, timber, curved roof tiles (coppi); little marble outside San Marco;
   the Doge's palace is Ziani's, not the Gothic one; San Marco's domes are low and of brick. Never: the
   clock tower, the Library, the Procuratie Nuove, the Bridge of Sighs, the bronze horses (they arrive
   after 1204), the Molo's two columns, Gothic tracery, anything Renaissance. Each drawing's "Avoid"
   lists more.
10. **Certainty**: each drawing says how much is known (KNOWN: a source says so; LIKELY: inferred;
    CONJECTURE: a reasoned guess; ADAPTATION: made for the game). Draw a conjecture plainly: no invented
    coats of arms, inscriptions or text of any kind.
11. **Scale**: the characters are drawn about ten times the buildings' scale on purpose (the dog is
    30 px tall, a man 93 px, a storey 18 px). Draw each building at its own scale: do not make doors or
    storeys big enough for the characters.
12. **Big, simple shapes.** In the game the drawings are small (a shed is 48 px wide, San Marco 192 px).
    Draw at 4x (each art pixel a 4 x 4 block) or larger: the import script reduces it.

## What the import script does with a drawing

- **It fixes, so you need not**: the canvas size and the cropping; the exact pixel grid and the number
  of colours; a plain white or painted checkerboard background (real transparency is better); a corner
  up to 4 px off at 1:1; a building up to 15 % lower than asked.
- **It holds back, for a redraw**: another angle (30 degrees); a ground plate or a shadow under a
  building; another footprint; more than 3 % too tall; more than 15 % too low; a ship drawn on water or
  turned the other way.
- **It refuses**: a file that is not an image, a name that is not in the worklist, a drawing on a busy
  background (a scene, a floor, a sky).
"""


def prompt_text() -> str:
    return f"""You are the environment artist of SUPERVILLAINED, a 2D isometric pixel-art game for phones and browsers. The job: the buildings, ships and props of level 3, Venice in 1201-1202, drawn to an exact brief, because a script fits each drawing into the game by its geometry.

The zip I attach ({KIT_NAME}.zip) holds:
- RULES.md: the rules every drawing follows.
- WORKLIST.md: every drawing, in numbered batches; for each, the file name to save it under and a ready-made image prompt.
- pages/<name>.png: a spec sheet per drawing (its footprint with the lit and shaded faces, its height, the scale, the palette). For reading only: never copy or edit a sheet.
- overview/: the three stages as they are now, each building a plain block labelled with its name, standing where your drawing will stand.
- style/: the game as it looks now.
The two images attached next to the zip show the game as it is now and props drawn for it before. Match their pixel style (pixel size, outlines, shading, colours), not their viewpoint or subjects: several of those props are drawn front-on, while yours follow the 2:1 isometric rules exactly. The plain beige blocks with names in the game are placeholders that your drawings replace: never draw blocks or labels.

How to work:
1. Unzip the kit with your Python tool. Read RULES.md, then the batch of WORKLIST.md named at the end of this message. Draw only that batch.
2. For each entry of the batch, in order, generate ONE image from its image prompt. You may add detail from its "What"; never change its footprint, faces, height or outline proportions.
3. Look at each image before going on, and redraw it if it fails any of these (the import script holds such a drawing back):
   - the angle: the footprint's edges rise 1 px for every 2 px across (26.57 degrees), flatter than the usual 30-degree isometric;
   - the height: no taller than the outline the prompt gives (more than 3 % too tall is held);
   - nothing below the footprint's two lower edges: no ground patch, shadow, plinth, steps or water;
   - the background: transparent (plain flat white is accepted); never a scene, a floor, a sky or a gradient.
4. Under each image write: Save as: <name>.png
5. When the batch is done, put its images in one zip, named as WORKLIST.md says (Venice_Art_<two-digit batch number>.zip): the PNGs only, at the zip's root, each named exactly <name>.png, each exactly as you generated it (do not resize, crop, recolour or clean it: the script does all that). If the zip would be over 24 MB, split it in two (..._a.zip, ..._b.zip). If your Python tool cannot reach the images you generated, tell me at once: I will save them myself under the names you gave.

If I attach drawings I approved earlier, match them exactly: outline colours, pixel size, light, level of detail.
If I paste a line from the import report (for example "too tall: aim for 48 px above the diamond" or "drawn at 30 degrees"), redraw that drawing with that correction and give it back under the same name.

Batch to draw now: 1
"""


def start_here() -> str:
    return f"""# Venice art with ChatGPT: start here

The game's level 3 (Venice, 1201-1202) shows its buildings as plain labelled blocks until their drawings
arrive. This kit asks ChatGPT for {sum(len(k) for _, k in BATCHES)} drawings in {len(BATCHES)} batches; each batch comes back as a zip
you put on GitHub, and Claude Code brings it into the game.

## Once

1. Unzip this kit on your PC.

## Each batch

2. In ChatGPT, start a **new chat**. Attach `{KIT_NAME}.zip` and the two images in `attach/`
   (`style-game.png`, `style-props.png`). From batch 2 on, also attach the drawings you approved, as
   the style to match. Paste `PROMPT.txt`, with its last line set to the batch's number. Send.
3. ChatGPT draws the batch and gives back `Venice_Art_NN.zip`. If it stops after an image, write
   `next`. If it cannot make the zip, it gives you each image's name: save each image under that name
   (for example `vl1x2b.png`), select them all, and make the zip yourself (right click, Send to,
   Compressed (zipped) folder), named as WORKLIST.md says. If it cannot open the kit's zip at all,
   attach `RULES.md` and `WORKLIST.md` instead of it.
4. On GitHub, open the repository on the branch `{BRANCH}`, go into the `zips/` folder,
   **Add file > Upload files**, drop the zip, choose **Commit directly to the `{BRANCH}`
   branch** and **Commit changes**. The browser takes files up to 25 MB.
5. In Claude Code, write: `Import zips/Venice_Art_NN.zip`. Claude runs the importer's dry run, imports
   what passes, and tells you which drawings were held back, with the sentence to paste to ChatGPT for
   each, and shows you the game with the new art.

Batch 1 is a test of three drawings (a shed, a house and San Marco): see them in the game before
going on. Batches 1-{FIRST_BATCHES} are the first priority, {FIRST_BATCHES + 1}-{len(BATCHES)} the next. Any drawing can be skipped:
what is not delivered keeps its block.

## What is in the kit

- `PROMPT.txt`: the job, to paste into ChatGPT.
- `RULES.md`: the rules every drawing follows.
- `WORKLIST.md`: the batches, each drawing's file name and its image prompt.
- `pages/`: one spec sheet per drawing.
- `overview/`: the three stages as they are now, every building a block labelled with its name.
- `style/`: the game today; `attach/`: the two style images to attach to every chat.
"""


TEXT_FILES = {"START-HERE.md": start_here, "PROMPT.txt": prompt_text, "RULES.md": lambda: RULES}


def texts(index: dict[str, dict]) -> dict[str, str]:
    out = {name: make() for name, make in TEXT_FILES.items()}
    out["WORKLIST.md"] = worklist(index)
    return out


# --- checks and the zip ---------------------------------------------------------------------------

def check_batches(items: list[dict]) -> list[str]:
    index = {i["key"]: i for i in items}
    problems = []
    seen: dict[str, int] = {}
    for n, (_, keys) in enumerate(BATCHES, 1):
        for key in keys:
            if key not in index:
                problems.append(f"batch {n}: {key} is not in the catalogue")
            elif kit_leaves_out(index[key]):
                problems.append(f"batch {n}: {key} is {kit_leaves_out(index[key])}")
            if key in seen:
                problems.append(f"{key} is in batch {seen[key]} and batch {n}")
            seen.setdefault(key, n)
        if len(keys) > 9:
            problems.append(f"batch {n} has {len(keys)} drawings (at most 9: its zip must stay under 25 MB)")
    for item in items:
        if item.get("priority") in ("first", "next") and not kit_leaves_out(item) and item["key"] not in seen:
            problems.append(f"{item['key']} ({item['priority']}) is in no batch")
        if item.get("priority") == "first" and item["key"] in seen and seen[item["key"]] > FIRST_BATCHES:
            problems.append(f"{item['key']} is first priority but in batch {seen[item['key']]}")
    return problems


def png_bytes(image: Image.Image) -> bytes:
    buf = io.BytesIO()
    image.save(buf, "PNG", optimize=True)
    return buf.getvalue()


def style_props() -> bytes:
    """The props an earlier ChatGPT pack drew for the zone (the vibrant atlas's top two rows), x3."""
    atlas = Image.open(ROOT / "public/environment-ink-vibrant/ch03_venice.png").convert("RGBA")
    band = atlas.crop((0, 0, atlas.width, 124))
    return png_bytes(band.resize((band.width * 3, band.height * 3), Image.NEAREST))


STYLE_SHOTS = ["ch03-venice-piazza", "ch03-venice-arsenale", "ch03-venice-molo", "ch03-lido-camp", "ch03-stMarks"]


def build_zip(index: dict[str, dict], body: dict[str, str], out: Path) -> tuple[int, int]:
    shots = ROOT / "docs/screens/environments/new"
    files: list[tuple[str, bytes]] = [(name, text.encode()) for name, text in body.items()]
    files.append(("attach/style-game.png", (shots / f"{STYLE_SHOTS[0]}.png").read_bytes()))
    files.append(("attach/style-props.png", style_props()))
    for shot in STYLE_SHOTS:
        files.append((f"style/{shot}.png", (shots / f"{shot}.png").read_bytes()))
    for stage in ("venice", "stMarks", "lido"):
        files.append((f"overview/{stage}.png", (BRIEF / "overview" / f"{stage}.png").read_bytes()))
    for _, keys in BATCHES:
        for key in keys:
            files.append((f"pages/{key}.png", (BRIEF / index[key]["page"]).read_bytes()))
    out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in files:
            info = zipfile.ZipInfo(f"{KIT_NAME}/{name}", date_time=(2026, 12, 15, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            z.writestr(info, data)
    return len(files), out.stat().st_size


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--check", action="store_true", help="fail if the committed texts in chatgpt/ are stale")
    args = parser.parse_args()
    catalogue = json.loads((BRIEF / "catalogue.json").read_text())
    items = catalogue["items"]
    index = {i["key"]: i for i in items}
    problems = check_batches(items)
    if problems:
        print("\n".join(f"error  {p}" for p in problems))
        return 1
    body = texts(index)
    if args.check:
        stale = [name for name, text in body.items()
                 if not (TEXTS / name).exists() or (TEXTS / name).read_text() != text]
        for name in stale:
            print(f"stale  {TEXTS.relative_to(ROOT) / name}: run python3 -I scripts/art/chatgpt_kit.py")
        return 1 if stale else 0
    TEXTS.mkdir(parents=True, exist_ok=True)
    for name, text in body.items():
        (TEXTS / name).write_text(text, newline="\n")
    count, size = build_zip(index, body, KIT_DIR / f"{KIT_NAME}.zip")
    left = sorted({kit_leaves_out(i) for i in items if kit_leaves_out(i)})
    print(f"ok     {sum(len(k) for _, k in BATCHES)} drawings in {len(BATCHES)} batches")
    print(f"ok     {TEXTS.relative_to(ROOT)}/: {', '.join(body)}")
    print(f"ok     {(KIT_DIR / (KIT_NAME + '.zip')).relative_to(ROOT)}: {count} files, {size / 1e6:.1f} MB")
    for why in left:
        print(f"left   {sum(1 for i in items if kit_leaves_out(i) == why)} keys: {why}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
