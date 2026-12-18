#!/usr/bin/env python3
"""A level's art brief packed for ChatGPT: the kit the owner gives it, and the prompt for the job.

    python3 -I scripts/art/chatgpt_kit.py            # docs/art-brief/level3/chatgpt/ + kit/Venice_Art_Kit.zip
    python3 -I scripts/art/chatgpt_kit.py --check    # fails if the committed texts in chatgpt/ are stale

The brief (catalogue.json, pages/, overview/) is written for any artist; this script turns the part an
image model can draw well into a job for ChatGPT: the drawings in numbered batches, each with the file
name to save it under and a ready-made image prompt (WORKLIST.md), the rules (RULES.md), the prompt
the owner pastes (PROMPT.txt) and the owner's steps (START-HERE.md). Those four texts are committed in
the brief's chatgpt/ folder, so an import knows what ChatGPT was asked. The zip adds the spec sheets
of the drawings in the kit, the overviews and the style references (the game as it looks now, without
its HUD: the Godot game's shots cut below the HUD's band and enlarged, and the props an earlier ChatGPT
pack drew for the game, enlarged); it is rebuilt, never committed (kit/ is ignored). Nothing here draws:
the images are copied, the shots only cut and enlarged, the atlas's props only cut out and enlarged.

The kit asks for what the importer (scripts/art/import_brief.py, loaded as a module) does: a building
at its frame, by its shape (a box by its footprint's corners, open below by its posts' feet, a hull, a
pole, a round tent: round_radii()); anything else at the room fit_room() fits it into, which for a
prop (a zone frame) is its room, recorded once in the catalogue (`room`: the box its drawing filled in
the game before any delivery, import_brief.py --rooms), not its sheet's frame, and for a kit piece its
frame down to the anchor's row. check_texts() holds the stated sizes to those rooms, and the image
prompts free of the map's axes (+i, +j: screen words instead) and of the catalogue's keys (an entry
that says "as <key>" has that entry's description put in, in its own footprint and axis: PROMPT_WORDS,
avoid_of()).

The kit names the branch the owner uploads the batches to (BRANCH): when the working branch changes,
change BRANCH and make the kit again (a build on another branch says so).

Left out of the kit, each for a later one (kit_leaves_out): the ground tiles (floors, terrain cells,
the tile-like zone frames, and the precinct wall's blocks wallBlock_0/1: the game draws one on every
wall tile, so they must join like tiles), the One-Dog Band's frames (an animation exact to the pixel,
and a whole strip is taken only at its exact proportions), the gangplank exits (a gap exact to the
pixel where the feet pass) and the dressed ships of 4.1. Every other key of priority first or next is
in exactly one batch (checked).
"""
from __future__ import annotations

import argparse
import importlib.util
import io
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path
from types import SimpleNamespace

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
BRIEF = ROOT / "docs/art-brief/level3"
TEXTS = BRIEF / "chatgpt"
KIT_DIR = BRIEF / "kit"
KIT_NAME = "Venice_Art_Kit"
REPO_URL = "https://github.com/fopearcano/supervillained-vg1-mod1"
BRANCH = "godot-port"  # where the owner uploads the batches during the Godot port (a build on another branch says so)
DEFAULT_BRANCH = "claude/relaxed-wright-e0mdk7"  # what GitHub opens on: not the Venice work's branch
ZIP_LIMIT_MB = 24  # GitHub takes 25 MB a file in a browser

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
    ("props: the trees, the vine, the scrub", ["tree_0", "tree_1", "tree_2", "vine_0",
                                               "forestTree_0", "forestTree_1"]),
]
FIRST_BATCHES = 7  # batches 1-7 hold every `first` key of the kit

# The zone frames that are ground, left for a kit of tiles: the importer's ground tiles (a 32 px
# tile's diamond, ground_tile()) and the precinct wall's blocks, which the game draws on every wall
# tile next to walkable ground (World.spawnWallBlocks, the apron beyond the map): they join their
# neighbours as tiles do.
TILE_FRAMES = {"deep_0", "deep_1", "wallBase_0", "forest_0", "forest_1", "forest_2",
               "tallGrass_0", "tallGrass_1", "tallGrass_2", "wallBlock_0", "wallBlock_1"}

# The canvases ChatGPT's image tool draws on: a frame one of them is an exact multiple of would have
# a drawing filling it taken as drawn by the importer, not fitted (check_texts).
CANVASES = [(1024, 1024), (1536, 1024), (1024, 1536)]

# The style shots (style/) and the one attached to every chat (attach/style-game.png): the Godot game's
# captures of level 3's stages in the vibrant bank, docs/screens-godot/environments/new/<name>.png (made by
# `npm run godot:screens -- environments --art=new`, committed: the game's view, 200 px wide, at 1:1,
# SHOT_WIDTH), all cut below the story HUD's band (below_hud: an image model copies what it sees, text and
# bars included): the title, the objective and the meters, the top 70 px of the game's view (HUD_BAND:
# STORY.GOAL_POINTER.VISIBLE_TOP, godot/src/config/config.gd; measured on the Godot shots, whose HUD's text and
# bars end on their row 48), then brought to the kit's KIT_WIDTH, 800 px, by an exact nearest x4 (every
# pixel the game's, as the kit's shots always were: until phase 16 they were the TS's, 800 px wide, from
# scripts/capture_environment_screens.mjs, and cut 280 px down). The shot attached, with the most real art below the band: St Mark's
# interior, its characters, mosaic floor and marble, two small placeholder blocks (flat 3 x 3 art-pixel
# areas below the band: stMarks 25 %, the Lido's landing 23 % but five blocks over its water and sand,
# the camp 34 %, the Piazza, the Arsenale, the Molo and the apse 51 to 56 %: measured on the TS's shots,
# which the Godot ones match below the band but for 1 to 4 % of their pixels, characters and particles).
GAME_SHOT = "ch03-stMarks"
HUD_BAND, SHOT_WIDTH, KIT_WIDTH = 70, 200, 800
SHOTS = ROOT / "docs/screens-godot/environments/new"
GAME_CONFIG = Path("godot/src/config/config.gd")  # HUD_BAND is its STORY.GOAL_POINTER.VISIBLE_TOP (below_hud checks it)
STYLE_SHOTS = ["ch03-stMarks", "ch03-lido-camp", "ch03-venice-piazza", "ch03-venice-arsenale", "ch03-venice-molo"]


def kit_leaves_out(item: dict) -> str | None:
    """Why a key is not in this kit (None: it is)."""
    key, group = item["key"], item["group"]
    if item.get("target") == "other":
        return "another brief's"
    if item.get("priority") == "later":
        return "later (the other floor phases, the edges, the accents, the dressed ships of 4.1)"
    if key.startswith("wallBlock_") and key in TILE_FRAMES:
        return "a wall block (a later kit, with the tiles: the game draws one on every wall tile, so they must join)"
    if group == "floor" or (group == "terrain" and key != "terrainBackdrop") or key in TILE_FRAMES:
        return "a ground tile (a later kit: tiles that must join exactly)"
    if group == "band":
        return "the One-Dog Band (a later kit: an animation exact to the pixel)"
    if key.startswith("exit_"):
        return "a gangplank exit (a later kit: the gap where the feet pass is exact to the pixel)"
    return None


def load_importer():
    """scripts/art/import_brief.py as a module (registered before it runs: its dataclasses look their
    module up), for the rooms it fits a drawing into and its round tents' circle."""
    sys.dont_write_bytecode = True  # no __pycache__ left in scripts/art/
    spec = importlib.util.spec_from_file_location("import_brief", Path(__file__).with_name("import_brief.py"))
    ib = importlib.util.module_from_spec(spec)
    sys.modules["import_brief"] = ib
    spec.loader.exec_module(ib)
    return ib


# --- the per-drawing text -------------------------------------------------------------------------

STYLE_LINE = ("Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: "
              "no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. "
              "No text, letters or signature. Venice, 1201-1202.")

# The VIBRANT ramps an image prompt names (catalogue.json palette.vibrant): a building's four, a prop's
# by what it is (its key, or its key's stem before "_"); and the gold accent (palette.accents, colours
# of the same palette) for what its depicts calls gold (San Marco's mosaics and the Pala d'Oro).
RAMPS = {"roof": "roof", "walls and stone": "wall", "timber": "floor", "cloth": "cloth",
         "foliage": "foliage", "deep water": "deep", "gold": "gold"}
GOLD = re.compile(r"\bgold", re.IGNORECASE)
BUILDING_RAMPS = ("roof", "walls and stone", "timber", "cloth")
OBJECT_RAMPS = {
    "fountain": ("walls and stone",), "pole": ("timber",), "stall": ("timber", "cloth"),
    "crate": ("timber", "cloth"), "tent": ("cloth", "timber"), "galley": ("timber", "cloth"),
    "tree": ("foliage", "timber"), "forestTree": ("foliage", "timber"), "vine": ("foliage", "timber"),
    "kitSurcoat": ("walls and stone", "cloth"), "kitLance": ("timber", "walls and stone"),
    "terrainBackdrop": ("deep water",),
}

# The catalogue's words an image model would draw wrong, put in screen words (check_texts: none of
# the map's axes is left in an image prompt). The faces: +j the lower-left (lit), +i the lower-right
# (shaded), -i the upper-left and -j the upper-right (hidden); along i runs down to the right on
# screen, along j down to the left. A LOW house's note on what stands behind it is the artist's, not
# the image's (a model draws the street).
SCREEN_WORDS = [
    (re.compile(r"(LOW \(\d+ px above the ground): [^)]*\)"), r"\1)"),
    (re.compile(r"LOW \([^)]*on screen\)"), "LOW"),
    (re.compile(r"\+j \((\w+)\) face"), r"lower-left (\1) face"),
    (re.compile(r"\+i \((\w+)\) face"), r"lower-right (\1) face"),
    (re.compile(r"\+j face"), "lower-left face"),
    (re.compile(r"\+i face"), "lower-right face"),
    (re.compile(r"-i face"), "upper-left face"),
    (re.compile(r"-j face"), "upper-right face"),
    (re.compile(r"\(\+j(?=[,)])"), "(lower-left"),
    (re.compile(r"\(\+i(?=[,)])"), "(lower-right"),
    (re.compile(r"\balong i\b"), "running down to the right"),
    (re.compile(r"\balong j\b"), "running down to the left"),
]
JARGON = re.compile(r"(?<![\w#])[+-][ij]\b|\balong [ij]\b|\bon screen\b|in front of a street")

# A key's own words changed for the image model (each `old` must be in its depicts: checked). An image
# prompt never names another entry by its key (check_texts: the model knows no keys): an entry that says
# "as <key>" has that entry's description put in, in this entry's own footprint and axis, and one that
# names a key for what it means has the thing named in words. An avoid that is "as <key>" is that key's
# (avoid_of()).
SM_CUT_W = ("the west (narthex) wall cut away{} (a doll's-house cut, ADAPTATION): a marble base course and the "
            "bases of the wall arcading, 16 px high, inside the footprint. The +j face (outside, lit) plain brick and "
            "stone footing; the -j face cannot be seen; the top is the cut, drawn as the wall's section (brick core, "
            "marble skin both sides).")
PROMPT_WORDS = {
    "kitSurcoat": [("a folded white surcoat", "a folded off-white (#e6d7ab, never pure white) surcoat")],
    "procuratiaEnd": [("the west end of the same range: as procuratia, its +j (west) face a finished gable with a "
                       "corner pier and one arched door.",
                       "the west end of Ziani's long building on the north side of the Piazza (the later Procuratie "
                       "Vecchie's ancestor): two storeys, a continuous ground-floor arcade of Veneto-Byzantine stilted "
                       "round arches with shops, dwellings above with paired arched windows, tiled roof. The arcade is "
                       "on the SOUTH face (+i, shaded) toward the square; the +j (west) face is a finished gable with a "
                       "corner pier and one arched door.")],
    "smCutW": [("the west (narthex) wall cut away, as smCutS: the +j face (outside, lit) brick footing; the top drawn "
                "as the wall's section.", SM_CUT_W.format(""))],
    "smCutW3": [("as smCutW, 3 tiles long (beside the west door).", SM_CUT_W.format(" beside the west door, 3 tiles long"))],
    "smApse": [("the altar under it is drawn by smCiborium, so the apse shows no Pala d'Oro.",
                "the altar under it is another drawing (the ciborium over the high altar), so the apse shows no altar "
                "and no Pala d'Oro.")],
    "vBargeJ": [("the barge of vBargeI with its long axis along j.",
                 "a flat lagoon barge loaded with sacks of biscuit, casks of water and bread baskets, a pole and an "
                 "oar; long axis along j.")],
}

# The kinds the importer fits by their posts' feet when no footprint shows under them (post_corners:
# an awning, a canopy on columns, a shed on posts, a roof on piers): their posts stand on the
# diamond's corners.
OPEN_BELOW = re.compile(r"\bon (four |small |timber |brick )?(poles|posts|columns|piers)\b|\btimber posts\b|\ban awning\b")


def ratio_words(w: int, h: int) -> str:
    r = w / h
    if abs(r - 1) <= 0.1:
        return "about as tall as it is wide"
    if r > 1:
        return f"{r:.1f} times as wide as it is tall"
    return f"{1 / r:.1f} times as tall as it is wide"


def canvas_words(w: float, h: float) -> str:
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


def depicts(item: dict) -> str:
    """The catalogue's depicts as the image prompt says it: in screen words, with the key's own changes."""
    text = item["depicts"]
    for old, new in PROMPT_WORDS.get(item["key"], []):
        text = text.replace(old, new)
    for pattern, words in SCREEN_WORDS:
        text = pattern.sub(words, text)
    return text


def avoid_of(item: dict, index: dict[str, dict]) -> str:
    """The catalogue's avoid as an image prompt says it: "as <key>" is that key's avoid."""
    text = item.get("avoid") or ""
    same = re.fullmatch(r"as (\w+)", text)
    return avoid_of(index[same.group(1)], index) if same and same.group(1) in index else text


def ramps_of(item: dict) -> tuple[str, ...] | None:
    if item["group"] == "building":
        ramps = BUILDING_RAMPS
    else:
        ramps = OBJECT_RAMPS.get(item["key"]) or OBJECT_RAMPS.get(item["key"].split("_")[0])
    return ramps + ("gold",) if ramps and GOLD.search(item["depicts"]) else ramps


def colour_line(item: dict, palette: dict, inks: bool = True) -> str:
    names = ramps_of(item) or ()
    ramps = "; ".join(f"{name} {' '.join(palette[RAMPS[name]])}" for name in names)
    return f"Colours (each ramp base, shade, light): {ramps}" + ("; outlines in the inks." if inks else ".")


def open_below(item: dict) -> bool:
    return bool(OPEN_BELOW.search(item["depicts"]))


def building_prompt(item: dict, palette: dict, ib) -> list[str]:
    a, b = item["footprint"]
    w, h = item["size"]
    w4, h4 = item["size_x4"]
    dw, dh = 16 * (a + b), 8 * (a + b)
    band = 4 * (a + b)  # the frame's rows over a pole's top or a round tent's peak
    lit, shaded = faces(item)
    height, wall, roof = item["height"], item["wall"], item["roof"]
    whole = (f"The whole drawing at 1:1 is {w} x {h} px, {ratio_words(w, h)}: keep exactly that outline; "
             f"drawn 4x it is {w4} x {h4}.")
    sides = ("The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an "
             "awning never stand out beyond them (what does is cut), and the height is measured over the "
             f"{'posts' if open_below(item) else 'walls'}' diamond.")
    tile = "tile" if a * b == 1 else "tiles"
    lines = [f"Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), "
             f"one object alone on a transparent background, {canvas_words(w, h)}, a clear margin of empty canvas "
             f"on every side (nothing touches the canvas's edges).",
             f"What: {depicts(item)}"]
    shape = ib.shape_of(item)
    if shape == "hull":
        along = ("from the upper left down to the lower right, its broadside the lower-left face" if a > b else
                 "from the upper right down to the lower left, its broadside the lower-right face")
        lines.append(f"Footprint: {a} x {b} {tile}, a diamond {dw} x {dh} px at 1:1. The hull alone, its length running "
                     f"{along}, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the "
                     f"diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.")
        lines.append(f"Faces: the lower-left ({lit}), the lower-right ({shaded}).")
        lines.append(f"Height: the hull and its masts reach {height} px above the diamond. {whole}")
    elif shape == "pole":
        lines.append(f"Footprint: one tile, a diamond {dw} x {dh} px at 1:1. A pole whose foot stands at the diamond's "
                     f"centre, its top {height} px above its foot (the frame's top {band} px stay empty); no ground plate, "
                     f"at most a small base narrower than 3/4 of the tile ({round(0.75 * w)} px). The import script scales "
                     f"it by that height.")
        lines.append(f"Height: {height} px from its foot to its top, the pennant included; at most {w} px wide at 1:1. "
                     f"Drawn 4x: {4 * height} px from its foot to its top, at most {w4} px wide.")
    elif shape == "round":
        rx, ry = ib.round_radii(item)
        lines.append(f"Footprint: {a} x {b} {tile}, a diamond {dw} x {dh} px at 1:1. A ROUND tent standing on the circle "
                     f"inscribed in the diamond: its wall {2 * rx:.0f} px wide at 1:1 (the circle's width), its peak {height} px "
                     f"above the footprint's centre (the frame's top {band} px stay empty). Its lowest pixel is the wall's front "
                     f"foot: ropes and pegs, if any, inside the diamond and no lower than that foot. The import script scales it "
                     f"by its wall's width.")
        lines.append(f"Height: {height} px from the footprint's centre to the peak, {ry + height:.0f} px from the wall's front "
                     f"foot. Drawn 4x: the wall {8 * rx:.0f} px wide, {4 * (ry + height):.0f} px from its front foot to the peak.")
    elif open_below(item):
        lines.append(f"Footprint: {a} x {b} {tile}, a diamond {dw} x {dh} px at 1:1, the lower-left side ({lit}) along "
                     f"{a} {'tile' if a == 1 else 'tiles'}, the lower-right side ({shaded}) along {b} {'tile' if b == 1 else 'tiles'}. "
                     f"Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and "
                     f"back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).")
        lines.append(sides)
        lines.append(f"Height: posts {wall} px + roof {roof} px = {height} px above the diamond. {whole}")
    else:
        lines.append(f"Footprint: {a} x {b} {tile}, a diamond {dw} x {dh} px at 1:1. The lower-left face ({lit}) runs "
                     f"along {a} {'tile' if a == 1 else 'tiles'}, the lower-right face ({shaded}) along {b} "
                     f"{'tile' if b == 1 else 'tiles'}. The walls rise straight up from the diamond's edges; nothing "
                     f"below its two lower edges (no ground, shadow, plinth, steps or stair outside it).")
        lines.append(sides)
        lines.append(f"Height: walls {wall} px ({storeys(wall)}) + roof {roof} px = {height} px above the diamond. {whole}")
    lines += [STYLE_LINE, colour_line(item, palette)]
    if item.get("avoid"):
        lines.append(f"Avoid: {item['avoid']}.")
    return lines


def object_prompt(item: dict, palette: dict, room) -> list[str]:
    """A prop or a kit piece, at the room the importer fits it into (fit_room): its proportions kept,
    scaled to fit inside, standing on the room's bottom row."""
    rw, rh = room.size
    galley = item["key"].startswith("galley_")
    on_ground = ("lying on the ground at its bottom" if item["group"] == "kit" else
                 "floating, its waterline at its bottom" if galley else "standing on the ground at its bottom")
    lines = [f"Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a "
             f"transparent background, {canvas_words(rw, rh)}, a clear margin of empty canvas on every side (nothing "
             f"touches the canvas's edges).",
             f"What: {depicts(item)}",
             f"Size: {rw} x {rh} px at 1:1, {ratio_words(rw, rh)}; drawn 4x it is {4 * rw} x {4 * rh}. The import script "
             f"scales the whole drawing to fit that box, {on_ground}: drawn in other proportions it comes in smaller."]
    if galley:
        lines.append("The ship alone, floating: no sea, water, ripples or reflection under or around it (the game "
                     "draws the water).")
    else:
        lines.append("No ground patch and no shadow under it.")
    lines += [STYLE_LINE, colour_line(item, palette)]
    if item.get("avoid"):
        lines.append(f"Avoid: {item['avoid']}.")
    return lines


def backdrop_prompt(item: dict, palette: dict, room) -> list[str]:
    rw, rh = room.size
    return ["A seamless tileable pixel-art texture, OPAQUE edge to edge (no transparency), on a square canvas of "
            "1024 x 1024 px: it repeats left-right and top-bottom with no visible seam.",
            f"What: {depicts(item)}",
            "Deep green-grey lagoon water, small ripple strokes lying flat as on the game's isometric water; hard pixel "
            "edges, no gradient.",
            colour_line(item, palette, inks=False),
            f"Size: {rw} x {rh} px in the game; the import script reduces the 1024 x 1024 canvas to it.",
            f"Avoid: {item['avoid']}; tropical blue."]


def entry(item: dict, number: str, palette: dict, rooms: dict, ib) -> str:
    key = item["key"]
    facts = [f"Save as: **{key}.png**", f"spec sheet: pages/{key}.png", f"certainty: {item['certainty']}"]
    if key == "terrainBackdrop":
        kind, prompt = "the backdrop (opaque, seamless)", backdrop_prompt(item, palette, rooms[key])
    elif item["group"] == "building":
        a, b = item["footprint"]
        kind, prompt = f"{item['kind']}, {a} x {b} tiles", building_prompt(item, palette, ib)
    else:
        room = rooms[key]
        w, h = item["size"]
        kind = {"zone frame": "prop", "kit": "a piece of the knight's kit"}.get(item["group"], item["group"])
        prompt = object_prompt(item, palette, room)
        which = ("its room: the catalogue's `room`, the green box on its sheet" if item["target"] == "zone" else
                 "its base on the anchor row")
        facts.insert(2, f"fitted into {room.size[0]} x {room.size[1]} at ({room.x0}, {room.y0}) of its {w} x {h} frame "
                        f"({which})")
    where = where_words(item)
    if where:
        facts.insert(2, f"stands in: {where} (the overview's block labelled {key})")
    out = [f"### {number}  {key}  ({kind})", "", " · ".join(facts), "", "```text", *prompt, "```", ""]
    return "\n".join(out)


# --- the texts ------------------------------------------------------------------------------------

def batch_zip(n: int) -> str:
    return f"Venice_Art_{n:02d}.zip"


def total() -> int:
    return sum(len(keys) for _, keys in BATCHES)


def worklist(index: dict[str, dict], palette: dict, rooms: dict, ib) -> str:
    out = ["# The worklist: level 3, Venice 1201-1202", "",
           f"{total()} drawings in {len(BATCHES)} batches. Batches 1-{FIRST_BATCHES} are the first priority (what the player sees "
           f"most), {FIRST_BATCHES + 1}-{len(BATCHES)} the next. Each entry gives the file name to save the drawing under "
           f"(`<name>.png`), its spec sheet, where it stands, and the image prompt to use. RULES.md holds for every one.",
           "", "A building's size is its sheet's frame. A prop's and a kit piece's Size is the box the import script fits it "
           "into, not its sheet's frame: draw it in that box's proportions. For a prop it is its room (the box its drawing "
           "filled in the game before any drawing was delivered, kept in the catalogue), the green box on its sheet.",
           "", "Not in this kit (later kits): the ground tiles (floors, shores, quays, the lagoon and masonry tiles, the "
           "dune grass), the precinct wall's blocks (wallBlock_0 and wallBlock_1: the game draws one on every wall tile, "
           "so they must join like tiles), the One-Dog Band's animation frames, the gangplank exits and the six dressed "
           "ships of level 4.1. Until a drawing is delivered the game shows a plain block labelled with its name, so any "
           "drawing can be skipped.",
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
            out.append(entry({**index[key], "avoid": avoid_of(index[key], index)}, f"{n}.{m}", palette, rooms, ib))
    return "\n".join(out).rstrip() + "\n"


def rules_text(palette: dict) -> str:
    ramp = lambda name: " ".join(palette[name])
    return f"""# The rules for every drawing (level 3, Venice 1201-1202)

1. **Pixel art, isometric at 2:1.** A tile is a diamond 32 px wide and 16 px tall at the game's size
   (1:1): its edges rise 1 px for every 2 px across (26.57 degrees). Not true isometric (30 degrees):
   at 30 degrees a drawing does not sit on its tiles.
2. **A building stands on a footprint** of a x b tiles: a diamond 16(a+b) px wide and 8(a+b) px tall at
   1:1. Its walls rise straight up from the diamond; you see two faces, the lower-left one and the
   lower-right one. **Nothing is drawn below the diamond's two lower edges**: no ground, no shadow, no
   plinth, steps or stair outside it (a door step or an outside stair stands inside the diamond).
   **The diamond's left and right corners are the drawing's left and right edges**: eaves, a roof or
   an awning never stand out beyond them (what does is cut), and the height is measured over the
   walls' diamond. A building **open below** (an awning, a canopy, a booth or a shed on posts,
   columns or piers) stands its posts on the diamond's four corners, its roof no wider than the diamond.
   A **ship** is the hull alone, from one side of the frame to the other, its keel on the two lower
   edges, with no water under it (the game draws the water). A **banner** is a pole whose foot stands at
   the tile's centre, its top its height above that foot (the frame's top band stays empty). A **round
   tent** stands on the circle inscribed in its diamond, its wall as wide as that circle; its lowest
   pixel is the wall's front foot (no peg lower).
3. **The height** above the diamond is given for each drawing (walls + roof). A storey is about 18 px, a
   roof about 12 px. **Never taller**: the whole drawing keeps the outline the worklist gives (its width
   and height at 1:1); more than 3 % of the drawing above the frame is held back, less is cut off.
4. **Light from the left**: the lower-left face is lit, the lower-right face shaded. The worklist names
   each face's compass direction (the Lido's map is turned, so there they are WNW and SSW). The spec
   sheets use the map's axes: the **+j face** is the lower-left (lit) one, the **+i face** the
   lower-right (shaded) one; **along i** runs down to the right on screen, **along j** down to the left.
5. **Outlines** in the three inks #0a5a5b, #063f43, #211b2b, never black.
6. **Hard pixel edges**: every pixel opaque or transparent. No anti-aliasing, soft edges, drop shadows,
   glow or gradients.
7. **A transparent background** (a PNG with alpha). Openings you see through (arches, belfries, the gap
   between a sail and its mast, a gate's arch) are transparent too, not white. If your image tool can
   only give an opaque background: plain flat white, every outline closed in the inks, nothing in the
   drawing lighter than #e6d7ab, and no see-through openings (draw them as dark interior): white the
   drawing encloses stays white in the game, and a white part of the drawing that a gap in its outline
   joins to the background is erased with it. **Leave a clear margin round the drawing**: empty
   canvas on every side, nothing touching the canvas's edges (what an edge cuts is lost, and on an
   opaque background an outline running along the edge is cleared with the background). The one
   exception is the lagoon backdrop: opaque all over, square (1024 x 1024), seamless.
8. **Colours**: the VIBRANT ramps below (each: base, shade, light; every spec sheet shows them; ignore
   the sheets' "current bank" teal ramps, they are for reference only). Each image prompt names the
   ramps its drawing needs.
   - roof {ramp('roof')}
   - wall and stone {ramp('wall')}
   - floor and dock (timber) {ramp('floor')}
   - cloth and carpet {ramp('cloth')}
   - sand and path {ramp('sand')}
   - water {ramp('water')}; deep water {ramp('deep')}
   - grass {ramp('grass')}; foliage {ramp('foliage')}; flowers {ramp('flowers')}
9. **The time is 1201-1202**: brick, timber, curved roof tiles (coppi); little marble outside San Marco; the
   Doge's palace is Ziani's, not the Gothic one; San Marco's domes are low and of brick. Never: the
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
13. **A prop or a piece of the knight's kit** is fitted into the box its worklist entry gives (its
    Size): its proportions kept, scaled to fit inside, standing at the box's bottom. Drawn in other
    proportions it comes in smaller. A prop's spec sheet shows that box in green inside its whole frame
    (its room); a kit piece's shows its whole frame: the worklist's Size wins.

## What the import script does with a drawing

- **It fixes, so you need not**: the canvas size and the cropping; the exact pixel grid and the number
  of colours; a plain white or painted checkerboard background around the drawing, cleared from the
  outside in (not where the drawing encloses it: white there stays white in the game; real
  transparency is better); a corner up to 4 px off at 1:1; a building up to 15 % lower than asked.
- **It holds back a building or a ship, for a redraw**: another angle (true isometric's 30 degrees on
  a footprint bigger than 2 x 2: a 2 x 3, a 4 x 1 and up; a smaller one comes in with a warning); a
  ground plate or a shadow under it; another footprint; more than 5 % of it cut at the sides or below
  (eaves, an awning or steps beyond the diamond); more than 3 % of it above the frame (less is cut off);
  more than 15 % too low; a ship drawn on water or turned the other way.
- **It holds nothing back for a prop or a kit piece**: those go into the game as they are drawn,
  fitted into their box (a ground patch, water or two objects on one canvas come in with them).
- **It refuses**: a file that is not an image, a name that is not one of the brief's keys (every name
  in the worklist is one), a drawing on a busy background (a scene, a floor, a sky).
"""


def prompt_text() -> str:
    return f"""You are the environment artist of SUPERVILLAINED, a 2D isometric pixel-art game for phones and browsers. The job: the buildings, ships and props of level 3, Venice in 1201-1202, drawn to an exact brief, because a script fits each drawing into the game by its geometry.

The zip I attach ({KIT_NAME}.zip) holds:
- RULES.md: the rules every drawing follows.
- WORKLIST.md: every drawing, in numbered batches; for each, the file name to save it under and a ready-made image prompt.
- pages/<name>.png: a spec sheet per drawing (its footprint with the lit and shaded faces, its height, the scale, the palette). For reading only: never copy or edit a sheet. Ignore a sheet's DELIVER size: it is for an artist drawing by hand (your images keep their canvas: the script resizes them). For a prop, the worklist's Size is the green box on its sheet; for a piece of the knight's kit, the worklist's Size wins over the frame its sheet shows.
- overview/: the three stages as they are now, each building a plain block labelled with its name, standing where your drawing will stand.
- style/: the game as it looks now, without its HUD (the screen's top band of text and bars is cut off).
The two images attached next to the zip show the game as it is now (its characters drawn about ten times the buildings' scale on purpose) and props drawn for it before. Match their pixel style (pixel size, outlines, shading, colours), not their viewpoint or subjects: several of those props are drawn front-on, while yours follow the 2:1 isometric rules exactly. Copy none of their subjects: no crenellations, no set sails and no crosses on sails, no square sails, no chequered flag, no HUD text or bars, and no plain blocks with names (those blocks are placeholders your drawings replace).

How to work:
1. Unzip the kit with your Python tool. Read RULES.md, then the batch of WORKLIST.md named at the end of this message. Draw only that batch.
2. For each entry of the batch, in order, generate ONE image from its image prompt, as written (its colours included). You may add detail from its "What"; never change its footprint, faces, height or outline proportions.
3. Look at each image before going on, and redraw it if it fails any of these. The import script holds back a building or a ship that fails them; a prop or a piece of the knight's kit it never holds back (it goes into the game as drawn), so check those yourself:
   - the angle: the footprint's edges rise 1 px for every 2 px across (26.57 degrees), flatter than the usual 30-degree isometric;
   - the outline: no taller than the prompt gives (more than 3 % of the drawing above the frame is held back, less is cut off), and nothing (eaves, a roof, an awning) beyond the diamond's left and right corners; a prop or a kit piece in its box's proportions;
   - nothing below the footprint's two lower edges: no ground patch, shadow, plinth, steps or water (under a prop or a kit piece: nothing at all);
   - the margin: empty canvas on every side of the drawing, nothing touching the canvas's edges (the lagoon backdrop aside);
   - the background: transparent. If your image tool can only give an opaque background: plain flat white, every outline closed in the inks, nothing in the drawing lighter than #e6d7ab, and no see-through openings (draw them as dark interior). Never a scene, a floor, a sky, a checkerboard or a gradient. The lagoon backdrop is the exception: opaque edge to edge, square (1024 x 1024), seamless.
4. Under each image write, in the chat: Save as: <name>.png (the name in the chat, never inside the image).
5. When the batch is done, put its images in one zip, named as WORKLIST.md says (Venice_Art_<two-digit batch number>.zip): the PNGs only, at the zip's root, each named exactly <name>.png, each exactly as you generated it (do not resize, crop, recolour or clean it: the script resizes it, reduces its colours and clears a flat background from the outside in, but white, or an uneven checkerboard, showing through an opening is not cleared: it stays in the game). If the zip would be over {ZIP_LIMIT_MB} MB, split it in two (..._a.zip, ..._b.zip). If your Python tool cannot reach the images you generated, tell me at once: I will save them myself under the names you gave.

If I attach drawings I approved earlier, match them exactly: outline colours, pixel size, light, level of detail.
If I paste a line from the import report (for example "too tall: aim for 48 px above the diamond" or "drawn at 30 degrees"), redraw that drawing with that correction, under the same name, and put the redrawn images in a zip named Venice_Art_<two-digit batch number>_redo1.zip (redo2 the next time, and so on).

Batch to draw now: 1
"""


def start_here() -> str:
    upload = f"{REPO_URL}/tree/{BRANCH}/zips"
    return f"""# Venice art with ChatGPT: start here

The game's level 3 (Venice, 1201-1202) shows its buildings as plain labelled blocks until their drawings
arrive. This kit asks ChatGPT for {total()} drawings in {len(BATCHES)} batches; each batch comes back as a zip
you put on GitHub, and Claude Code brings it into the game.

## Once

1. Unzip this kit on your PC.

## Each batch

2. In ChatGPT, start a **new chat**. Attach `{KIT_NAME}.zip` and the two images in `attach/`
   (`style-game.png`, `style-props.png`). From batch 2 on, also attach two or three of the drawings
   you approved, the closest in kind to this batch (houses for houses, ships for ships), as the style
   to match. Paste `PROMPT.txt`, with its last line set to the batch's number. Send.
3. ChatGPT draws the batch and gives back `Venice_Art_NN.zip` (or two halves, `Venice_Art_NN_a.zip`
   and `Venice_Art_NN_b.zip`). If it stops after an image, write `next`. If it cannot make the zip, it
   gives you each image's name: save each image under that name (for example `vl1x2b.png`), select
   them all, and make the zip yourself (Windows 11: right click, **Compress to ZIP file**), named as
   WORKLIST.md says. Check its size (right click, Properties): over {ZIP_LIMIT_MB} MB, make two zips instead,
   `Venice_Art_NN_a.zip` and `Venice_Art_NN_b.zip`, each with about half the images. If ChatGPT
   cannot open the kit's zip at all, attach `RULES.md` and `WORKLIST.md` instead of it.
4. On GitHub, open {upload}
   (or open the repository, click the branch button at the top left, which shows the default branch
   `{DEFAULT_BRANCH}`, pick `{BRANCH}`, then open the `zips/` folder). There,
   **Add file > Upload files** and drop the zip (both halves, if it was split). Before **Commit
   changes**, check that the box reads **Commit directly to the `{BRANCH}` branch**, then
   **Commit changes**. The browser takes files up to 25 MB.
5. In Claude Code, write: `Import zips/Venice_Art_NN.zip from the branch {BRANCH}` (a split batch:
   `Import zips/Venice_Art_NN_a.zip and zips/Venice_Art_NN_b.zip from the branch {BRANCH}`).
   Claude runs the importer's dry run, imports what passes, tells you which drawings were held back,
   with the sentence to paste to ChatGPT for each, and shows you the game with the new art.
6. For a drawing held back: paste its sentence into **that batch's chat**. ChatGPT redraws it under the
   same name and zips the redraws as `Venice_Art_NN_redo1.zip` (the next time `_redo2`, and so on; if it
   cannot, make that zip yourself as in step 3). Upload it as in step 4 and import it as in step 5
   (`Import zips/Venice_Art_NN_redo1.zip from the branch {BRANCH}`). The zips already uploaded stay as
   they were delivered: never upload a redraw under a batch's first name.

Batch 1 is a test of three drawings (a shed, a house and San Marco): see them in the game before
going on. Batches 1-{FIRST_BATCHES} are the first priority, {FIRST_BATCHES + 1}-{len(BATCHES)} the next. Any drawing can be skipped:
what is not delivered keeps its block. Props and the knight's kit are never held back by the import
script: look at them in the game.

## What is in the kit

- `PROMPT.txt`: the job, to paste into ChatGPT.
- `RULES.md`: the rules every drawing follows.
- `WORKLIST.md`: the batches, each drawing's file name and its image prompt.
- `pages/`: one spec sheet per drawing.
- `overview/`: the three stages as they are now, every building a block labelled with its name.
- `style/`: the game today, without its HUD (the top band of text and bars cut off); `attach/`: the
  two style images to attach to every chat.
"""


TEXT_FILES = {"START-HERE.md": start_here, "PROMPT.txt": prompt_text}


def texts(index: dict[str, dict], palette: dict, rooms: dict, ib) -> dict[str, str]:
    out = {name: make() for name, make in TEXT_FILES.items()}
    out["RULES.md"] = rules_text(palette)
    out["WORKLIST.md"] = worklist(index, palette, rooms, ib)
    return out


# --- checks and the zip ---------------------------------------------------------------------------

def kit_keys() -> list[str]:
    return [key for _, keys in BATCHES for key in keys]


def rooms_of(index: dict[str, dict], catalogue: dict, ib) -> dict:
    """The importer's room (fit_room) for every key of the kit that is not a building."""
    drawings = ib.current_drawings(catalogue["zone"])
    return {key: ib.fit_room(index[key], ib.current_of(index[key], drawings))
            for key in kit_keys() if key in index and index[key]["group"] != "building"}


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
        if item["key"] in seen and item["group"] != "building" and not ramps_of(item):
            problems.append(f"{item['key']}: no colour ramps for its image prompt (OBJECT_RAMPS)")
        if item["key"] in seen and item["target"] == "zone" and not item.get("room"):
            problems.append(f"{item['key']}: a prop with no `room` in the catalogue (the importer would fit it into the box "
                            f"its current drawing fills): python3 -I scripts/art/import_brief.py --rooms")
        for old, _ in PROMPT_WORDS.get(item["key"], []):
            if old not in item["depicts"]:
                problems.append(f"{item['key']}: PROMPT_WORDS's {old!r} is no longer in its depicts")
    return problems


def check_texts(index: dict[str, dict], rooms: dict, body: dict[str, str], ib) -> list[str]:
    """What the texts state against what the importer does: every prop's and kit piece's Size (at 1:1
    and x4) is the room fit_room() fits it into, the backdrop's its frame, reduced from 1024 x 1024; none
    of ChatGPT's canvases, nor that x4 size, is an exact multiple of its frame where the room is not the
    whole frame (the importer would take such a canvas as drawn, not fit it); no image prompt names the
    map's axes, nor any key of the catalogue but those of the other briefs (`other`: hound, tear, mask
    and halo are words too); an entry's own key is its Save-as name, outside its prompt."""
    problems = []
    entries = dict(re.findall(r"^### \S+  (\S+)  .*?\n(.*?)(?=^### |^## |\Z)", body["WORKLIST.md"], re.M | re.S))
    for key, room in rooms.items():
        item, text = index[key], entries.get(key, "")
        rw, rh = room.size
        if key == "terrainBackdrop":
            k = ib.exact_factor(SimpleNamespace(width=1024, height=1024), *item["size"])
            if (f"Size: {rw} x {rh} px in the game; the import script reduces the 1024 x 1024 canvas to it" not in text
                    or "drawn 4x" in text or not k):
                problems.append(f"{key}: its prompt must ask for 1024 x 1024 alone, reduced to its {rw} x {rh} by the "
                                f"import script (x{k or '?'} of its frame)")
            continue
        size = re.search(r"Size: (\d+) x (\d+) px at 1:1.*?drawn 4x it is (\d+) x (\d+)", text)
        stated = tuple(int(v) for v in size.groups()) if size else None
        if stated != (rw, rh, 4 * rw, 4 * rh):
            problems.append(f"{key}: the worklist states {stated}, the importer fits it into {rw} x {rh} "
                            f"({room.words}): ({rw}, {rh}, {4 * rw}, {4 * rh}) expected")
        w, h = item["size"]
        if (room.x0, room.y0, rw, rh) != (0, 0, w, h):
            for cw, ch in [*CANVASES, (4 * rw, 4 * rh)]:
                k = ib.exact_factor(SimpleNamespace(width=cw, height=ch), w, h)
                if k:
                    problems.append(f"{key}: a {cw} x {ch} canvas is x{k} of its {w} x {h} frame: the importer would "
                                    f"take it as drawn, not fit it into its {rw} x {rh} box")
    keys = re.compile(r"(?<![\w])(" + "|".join(sorted((re.escape(k) for k, i in index.items() if i.get("target") != "other"),
                                                       key=len, reverse=True)) + r")(?![\w])")
    for key, text in entries.items():
        for block in re.findall(r"```text\n(.*?)```", text, re.S):
            for line in block.splitlines():
                if JARGON.search(line):
                    problems.append(f"{key}: the map's axes or an artist's note in its image prompt ({JARGON.search(line).group(0)!r}): SCREEN_WORDS")
            named = sorted({m for m in keys.findall(block) if m != key})
            if named:
                problems.append(f"{key}: its image prompt names {', '.join(named)} by key (the model knows no keys): "
                                f"the thing in words (PROMPT_WORDS, avoid_of)")
    return problems


def png_bytes(image: Image.Image) -> bytes:
    buf = io.BytesIO()
    image.save(buf, "PNG", optimize=True)
    return buf.getvalue()


def game_hud_band() -> float | None:
    """The Godot game's story HUD band, STORY.GOAL_POINTER.VISIBLE_TOP of its config (GAME_CONFIG); None when
    it is not found there."""
    text = (ROOT / GAME_CONFIG).read_text(encoding="utf-8")
    at = text.find("\n\tclass GOAL_POINTER:\n")
    m = re.compile(r"\n\t\tconst VISIBLE_TOP: float = ([0-9]+(?:\.[0-9]+)?)\n").search(text, at) if at >= 0 else None
    return float(m.group(1)) if m else None


def below_hud(name: str) -> bytes:
    """A level 3 shot of the vibrant bank without the story HUD's band (HUD_BAND), KIT_WIDTH wide (an
    exact nearest enlargement): the game without its HUD."""
    shot = Image.open(SHOTS / f"{name}.png")
    if shot.width != SHOT_WIDTH or KIT_WIDTH % SHOT_WIDTH:
        raise SystemExit(f"{name}.png is {shot.width} px wide, not {SHOT_WIDTH}: HUD_BAND is measured on the Godot "
                         f"game's shots ({SHOTS.relative_to(ROOT)}/, npm run godot:screens -- environments --art=new)")
    band = game_hud_band()
    if band != HUD_BAND:
        raise SystemExit(f"HUD_BAND is {HUD_BAND}, the Godot game's HUD band is {band} (STORY.GOAL_POINTER.VISIBLE_TOP, "
                         f"{GAME_CONFIG}): measure the band again on the shots ({SHOTS.relative_to(ROOT)}/) and change HUD_BAND")
    k = KIT_WIDTH // SHOT_WIDTH
    cut = shot.crop((0, HUD_BAND, shot.width, shot.height))
    big = cut.resize((cut.width * k, cut.height * k), Image.NEAREST)
    # Every pixel the game's: no colour the shot does not have (an enlargement that blends would make some).
    if {c for _, c in big.getcolors(big.width * big.height)} - {c for _, c in cut.getcolors(cut.width * cut.height)}:
        raise SystemExit(f"{name}.png: the kit's shot holds colours the game's has not (not an exact enlargement)")
    return png_bytes(big)


def style_game() -> bytes:
    """The game shot attached to every chat, below the story HUD's band (GAME_SHOT)."""
    return below_hud(GAME_SHOT)


def style_props() -> bytes:
    """The props an earlier ChatGPT pack drew for the zone (the vibrant atlas's top two rows), x3."""
    atlas = Image.open(ROOT / "public/environment-ink-vibrant/ch03_venice.png").convert("RGBA")
    band = atlas.crop((0, 0, atlas.width, 124))
    return png_bytes(band.resize((band.width * 3, band.height * 3), Image.NEAREST))


def build_zip(index: dict[str, dict], body: dict[str, str], out: Path) -> tuple[int, int]:
    files: list[tuple[str, bytes]] = [(name, text.encode()) for name, text in body.items()]
    files.append(("attach/style-game.png", style_game()))
    files.append(("attach/style-props.png", style_props()))
    for shot in STYLE_SHOTS:
        files.append((f"style/{shot}.png", below_hud(shot)))
    for stage in ("venice", "stMarks", "lido"):
        files.append((f"overview/{stage}.png", (BRIEF / "overview" / f"{stage}.png").read_bytes()))
    for key in kit_keys():
        files.append((f"pages/{key}.png", (BRIEF / index[key]["page"]).read_bytes()))
    out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in files:
            info = zipfile.ZipInfo(f"{KIT_NAME}/{name}", date_time=(2026, 12, 15, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            z.writestr(info, data)
    return len(files), out.stat().st_size


def git_branch() -> str | None:
    """The branch this checkout is on (None: no git, or no branch)."""
    try:
        out = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--abbrev-ref", "HEAD"],
                             capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return None
    return out if out and out != "HEAD" else None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--check", action="store_true", help="fail if the committed texts in chatgpt/ are stale")
    args = parser.parse_args()
    catalogue = json.loads((BRIEF / "catalogue.json").read_text())
    items = catalogue["items"]
    index = {i["key"]: i for i in items}
    palette = {**catalogue["palette"]["vibrant"], **catalogue["palette"].get("accents", {})}
    problems = check_batches(items)
    if problems:
        print("\n".join(f"error  {p}" for p in problems))
        return 1
    ib = load_importer()
    rooms = rooms_of(index, catalogue, ib)
    body = texts(index, palette, rooms, ib)
    problems = check_texts(index, rooms, body, ib)
    if problems:
        print("\n".join(f"error  {p}" for p in problems))
        return 1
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
    print(f"ok     {total()} drawings in {len(BATCHES)} batches; {len(rooms)} at the importer's room (props, kit, backdrop)")
    print(f"ok     {TEXTS.relative_to(ROOT)}/: {', '.join(body)}")
    print(f"ok     {(KIT_DIR / (KIT_NAME + '.zip')).relative_to(ROOT)}: {count} files, {size / 1e6:.1f} MB")
    for why in left:
        print(f"left   {sum(1 for i in items if kit_leaves_out(i) == why)} keys: {why}")
    branch = git_branch()
    if branch and branch != BRANCH:
        print(f"note   the kit sends the owner's zips to {BRANCH}, this checkout is on {branch}: if the batches "
              f"go to {branch} now, change BRANCH in {Path(__file__).relative_to(ROOT)} and make the kit again")
    return 0


if __name__ == "__main__":
    sys.exit(main())
