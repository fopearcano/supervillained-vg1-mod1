# Level 3 (Venice, 1201-1202): the art brief

Level 3 plays on three stages: `venice` (the Castello shore, the Arsenale's rio and San Marco),
`stMarks` (inside the Basilica) and `lido` (San Nicolo and the crusaders' camp on the Lido). The maps
are made; their art is asked here, one key at a time. **No art is drawn by code**: until a key is
delivered, a building shows as a plain labelled block of its exact size and everything else keeps
the frame it has today. A delivery replaces them without any change to the code.

| file | what it is |
|---|---|
| `catalogue.json` | every key: its file name, where it goes (`target`, `out`), its frame at 1:1 (`size`, `anchor`) and at x4 (`size_x4`, the size to deliver), a zone frame's `room` (the box its drawing is fitted into, `[x0, y0, x1, y1]`: below), its certainty, what it `depicts` and what to `avoid`, its `priority`, its page; on top the palette, the scale and the changes made to the design's catalogue (`changes`) |
| `pages/` | one page per key (`<key>.png`), one sheet per floor material (`floor_<material>.png`) and terrain kind (`terrain_<kind>.png`): the frame at x4 with its guides, the scale strip, the palette; a zone frame's page draws its room (the green box, its size; its DELIVER size is the room's x4). Made by `scripts/art/brief_pages.py` from `catalogue.json` alone |
| `overview/` | each stage seen as in the game, twice its size (`venice.png`, `stMarks.png`, `lido.png`): every building a plain block at its footprint and height, labelled with its key, the ground by kind, the props, the scenes' markers, the compass. Where each drawing stands and what stands in front of it. `stages.json`: the stages drawn. Made by `scripts/art/brief_overview.py` |
| `delivery/` | where the delivered PNGs go, for an import (or give the importer a zip); git ignores the PNGs there: keep the delivery as delivered, the zip, in the repository's `zips/` |
| `IMPORT.md` | the importer's last report |

506 keys: 72 buildings, 25 zone frames, 321 floor frames, 65 terrain cells, 4 exit-threshold
pieces, 2 kit pieces, 10 band frames; 7 more are listed only (`target: "other"`: the hound, the
tear / mask / halo props and their HUD icons belong to other briefs).

## The common rules

1. **Geometry.** Pixel art at 1:1 for an isometric tile of 32 x 16 px (a grid point (gx, gy) is on
   screen at `sx = (gx - gy) * 16`, `sy = (gx + gy) * 8`: i runs down-right, j down-left).
   - A **building** stands on a footprint of a x b tiles (a along i, b along j). Its frame is
     `w = 16(a + b)` wide and `h = 8(a + b) + height` tall, its anchor `(16a, h)`: the footprint's
     front corner, on the frame's bottom row. The footprint's diamond is the ground under it: the
     walls rise from its two lower edges and **nothing is drawn below them** (that ground is the
     stage's). `height` = `wall + roof`, the building's highest point above the diamond, reaches the
     frame's top. The diamond is at **2:1**: each lower edge rises 1 px for 2 px across (26.57
     degrees; true isometric's 30 degrees rises 0.58 and misses the tiles, 3.7 px at a 3 x 3's
     corners). A door step, steps, a plinth, an outside stair, a porch stand **inside** the diamond:
     what stands out below its lower edges is cut, and a plinth wider than the footprint makes the
     building come in too small (its corners are read on it).
   - **Kinds that are not a box** (the catalogue's `shape`, or `onWater`; each page draws its own
     guide): a **ship or boat** (`onWater`) is the hull alone, its stern and bow reaching the
     frame's two sides (the spur included), its long axis as the footprint's (`...I` along i,
     `...J` along j), its keel on the two lower edges: no sea, ripples or reflection under it (the
     stage draws the water). A **pole** (`shape: "pole"`, the banners) has its foot on the
     footprint's centre and rises `height` px to the frame's top band; a base under it, if any, is
     narrower than 3/4 of the tile, and there is no ground plate. A **round tent** (`shape:
     "round"`) stands on the circle inscribed in its footprint, its wall as wide as that circle;
     its ropes and pegs stay inside the diamond.
   - A **floor frame** and a **terrain cell** are 32 x 16, anchored at (16, 0), the tile's top corner.
   - Everything else has the frame and the anchor its page shows (the anchor is where it touches
     the ground).
2. **Light from the left.** The **+j face** (the lower-left one) is **lit**, the **+i face** (the
   lower-right one) **shaded**. On `venice` and `stMarks` +j looks west and +i south; on `lido` (its
   map turned 28 degrees along the island) WNW and SSW. Each building's page names its two faces.
3. **Inks.** Outlines in the three inks `#0a5a5b`, `#063f43`, `#211b2b`; never black.
4. **1-bit alpha.** A pixel is opaque or transparent: no soft edges, no drop shadows on the ground,
   no glow. Openings the eye sees through (a belfry's arches, a gate's arch, the gap between a sail
   and its mast) are **transparent**, not white or grey. The one exception is `terrainBackdrop`,
   opaque all over.
5. **The time is 1201-1202.** Brick, timber and curved tiles; little marble outside San Marco; the
   Doge's palace is Ziani's, not the Gothic one; San Marco's domes are low and brick. Every key's
   `avoid` lists what came later (the bronze horses arrive after 1204, the clock tower in 1499, the
   Procuratie of 1512...). Not drawn in level 3 at all: the clock tower, the Library, the Procuratie
   Nuove, the Bridge of Sighs, the bronze horses, the Molo's columns.
6. **Palette (D9).** Draw with the `ch03_venice` **VIBRANT** ramps (`palette.vibrant` in
   `catalogue.json`; every page shows them) and the inks. The same drawing goes into **both** art
   banks unchanged (`public/environment-ink/` and `public/environment-ink-vibrant/`): the current
   bank's teal ramps, also on every page, are for reference only. One accent, **gold**
   (`palette.accents.gold`: #d2b06d, shaded #8e5b3b, lit #e3cc98, colours of those ramps), is for
   what a key's words call gold (San Marco's mosaics, the Pala d'Oro); the kit names it in those
   keys' image prompts.
7. **Scale (D11).** A storey is 18 px, a roof about 12 px. The cast is out of scale on purpose and
   stays so: Zampano is 30 px tall, a man 93 px (about five storeys, about ten times the buildings'
   scale). Every page draws that strip at its x4.
8. **Certainty (D12).** Every key says how much is known: **KNOWN** (a source says so), **LIKELY**
   (inferred from sources or what survives), **CONJECTURE** (a reasoned guess), **ADAPTATION**
   (invented for the game); a `depicts` that mixes them says which part is which. Draw a conjecture
   plainly: no invented coats of arms, no inscriptions.
9. **Attribution (D14).** The maps' shapes (shores, canals, squares) were traced from OpenStreetMap:
   Map data © OpenStreetMap contributors (ODbL).

## How to deliver

- **One PNG per key, named `<key>.png`**: `sanMarco.png`, `fountain_0.png`,
  `floorArt_pitch_2_5.png`, `terrainEdge_quay_9.png`, `exit_gangplank_NW_front.png`,
  `bandPulley_1.png`, `terrainBackdrop.png`. The case does not matter; `_x4`, `-x4` and `@4x` at
  the end of the name are forgiven, and so are a download's additions (`sanMarco (1).png`,
  `sanMarco copy.png`, `sanMarco.png.png`). A floor or terrain cell may also be named short, as the
  first sheets printed it: `pitch_2_5.png` is `floorArt_pitch_2_5`, `quay_9.png` is
  `terrainEdge_quay_9`. In `floorArt_<material>_<phase>_<edges>` the **first** number is the phase
  (the tile's parity: vary the pattern between phases), the **second** the edge mask (the sides
  where another material meets it: bits 1 up-right, 2 down-right, 4 down-left, 8 up-left).
- **Drawn at x4**: a 192 x 184 frame is delivered 768 x 736 (`size_x4`), each pixel of the 1:1
  frame a 4 x 4 block of one colour, the anchor where the page's red cross is.
- **On a transparent background** (an RGBA PNG), the drawing alone: none of the page's guides.
  A drawing on a flat canvas instead (white, a painted grey checkerboard, a JPEG) has its
  background cleared from the border inwards (reported: `background removed: N px (#ffffff)`); a
  drawing on a busy ground is refused (`no transparent background`): deliver it on transparency.
- A sheet (floors, terrain) shows a group's cells together, but **each cell comes back as its own
  PNG**. A band strip comes back either as one PNG per frame (`bandPulley_0` ... `bandPulley_3`;
  the importer puts the strip together once all its frames are there) or whole, its frames side by
  side in one PNG named after the strip (`bandPulley.png`, 384 x 144 at x4).
- **Partial deliveries are welcome.** Whatever is delivered goes in; the rest keeps its block or its
  current frame. Deliver in this order (`priority` in `catalogue.json`):
  1. **first** (159 keys): the landmarks, the church's pieces and the ships the stages place (San
     Marco, its campanile, the Doge's palace, the Procuratia, San Zaccaria, the Bragora, San
     Geminiano, the Orseolo hospice, the Arsenale's gate and slips, the squero's hull, San Nicolo, its
     campanile and monastery, the eleven `sm...` pieces inside the Basilica, the seven ships placed
     in level 3); the houses placed six times or more (`vh2x4a`, `vh4x2b`, `vl1x1a`, `vl1x1b`,
     `vl1x2a`, `vl1x2b`, `vl2x1a`, `vl2x1b`, `vl3x3a`); the **108 essential floor frames** (the most
     used phase of each material and edge set: with them every tile has its exact edges); the lagoon
     water and the dark masonry (`deep_0`, `deep_1`, `wallBase_0`); `terrainBackdrop`; the gangplank
     exit 3.4 uses (`exit_gangplank_NW_back`, `_front`); the two kit pieces (`kitSurcoat`,
     `kitLance`).
  2. **next** (87): the other houses, boats and camp pieces placed in level 3, the other 22 zone
     frames (wellhead, mooring post, stall, tents, trees, vine, thicket, precinct wall, dune grass),
     the shore and quay edges, the band's frames, the NE gangplank.
  3. **later** (253): the other phases of the floors (they only vary the pattern), the masonry and
     verge edges, the four accents, and the six `...Dressed` ships (for level 4.1).

### A prompt to start from

Paste it to the image model with the key's numbers (its page and `catalogue.json` give them), then
its `depicts` and `avoid`:

```text
Pixel art at 1:1, enlarged 4x (each art pixel a 4 x 4 block), on a transparent background (PNG with alpha), canvas exactly {size_x4} px.
Isometric at 2:1 (every ground edge rises 1 px for 2 px across: 26.57 degrees, NOT 30-degree isometric).
One {kind} on a {a} x {b} tile diamond as wide as the canvas, its lower corner on the canvas's bottom row at the page's x4 anchor.
Walls rise straight up from the diamond's corners; nothing below its two lower edges: no ground, no shadow, no plinth, steps or stair outside it.
Light from the left: the lower-left face lit, the lower-right face shaded. Outlines in #0a5a5b, #063f43, #211b2b, never black; no soft edges, no glow.
Openings seen through (arches, windows, gaps in the rigging) transparent. Colours: the page's VIBRANT ramps. The time is 1201-1202.
```

For a ship, replace the third and fourth lines with: *the hull alone, stern to bow across the
canvas's width, its keel on the diamond's two lower edges, no sea*; for a banner: *a pole whose
foot is at the diamond's centre, no ground plate*; for a round tent: *a round tent on the circle
inscribed in the diamond*.

### What the importer does with a delivery

It **forgives** (and reports each fix, with its size, and each frame's palette: its colours, the
share near the brief's ramps and inks, any black):

- a JPEG, WebP, GIF, BMP or TIFF (converted);
- a flat background, white or a painted grey checkerboard (cleared from the border inwards; where
  the drawing encloses it, a checkerboard is cleared too, but a white one is kept, as it cannot be
  told from a white drawn on purpose, with a warning: deliver openings transparent);
- another size (a big square canvas, soft edges, a gradient): cropped to the drawing and scaled to
  the frame by its kind's shape: a box so that its footprint's corners land on the frame's diamond
  (an awning or a ciborium, open below, by its posts' feet; a step or an outside stair standing out
  of a wall is passed over); a hull across the frame, set down on the lower edges; a pole by its
  height, its foot on the footprint's centre; a round tent by its wall. A zone frame goes into its
  room, standing on its bottom row (the catalogue's `room`: the box its drawing filled before any
  delivery, recorded once by `--rooms`, below; without one, the box its current drawing fills, which
  a delivery drawn with a margin would shrink for the next); a floor or terrain cell in the middle of its frame; the backdrop
  covers its frame, its middle kept (a 1536 x 1024 canvas loses its sides: the engine tiles the
  backdrop, so a transparent band would show as a stripe); anything else with its base on its
  anchor's row. A canvas exactly 4 (or k) times the frame is taken as drawn (reduced by area) only
  when the drawing fills its frame there: its foot within 2 px of the frame's foot at 1:k and its
  footprint's diamond (its posts' feet when it is open below, else its width) within 2 % of the
  frame's width, at least 1 px (a front corner's lowest row is half a pixel uncertain); a side
  corner cut by the canvas's edge (a drawing shifted on its canvas) is put by the other side, the
  width then within half a pixel times one more than that corner's lever `(a + b) / side` (1.5 px
  for a 1 x 1, 3 for a 4 x 1), so a 1 x 1 or a 1 x 2 at x4 shifted a few pixels is still taken as
  drawn. Those allowances are a drawing's at x4: on a canvas x8 or more (`MODEL_K`) the width is
  read to 2 % alone, and a corner is cut only on the canvas's edge column. An image model's canvases
  (1024 x 1024, 1536 x 1024, 1024 x 1536) are exactly x8, x16 or x32 of five frames
  (`arsenaleGate`, `smCutS`, `smCutW`, `smPierCut`, `smCiborium`): a drawing filling half of one up
  to all it fits (96 %, the ciborium 98 %), in its middle or pushed 2 px from a side, or small in
  it, is fitted like any other size, exactly as on a canvas that is no multiple;
- the art kit zipped back with the drawings: files under `pages/`, `style/`, `overview/` or
  `attach/` are ignored (listed in IMPORT.md), so a spec sheet named after its key never stands in
  for the drawing; a drawing beside them (`Venice_Art_Kit/<key>.png`) is read;
- an anchor more than 1 px off (moved onto it); a little cut above the frame or below the
  footprint's lower edges (clipped); alpha cut at 50 %, colours reduced to 64; a building lower
  than its frame stands on its anchor with empty rows over it;
- a drawing an image model's precision off: corners up to 4 px off the diamond at 1:1, a 2 x 2
  drawn at 30 degrees (2.5 px off: in, with a warning naming 30 degrees), a building 5 to 15 %
  short of its height (a warning).

It **holds** a building for a redraw, without importing it, and IMPORT.md says what to draw (each
reason hides the next: nothing is read from corners that are not the footprint's):

| held | why | what IMPORT.md asks |
|---|---|---|
| **wrong footprint**: a ground plate or a shadow | no wall rises from a side corner of the diamond found on its lowest pixels (half its walls' height within 3 px of the corner) | the footprint's diamond at 1:1 and x4, nothing below its lower edges |
| **wrong footprint**: another angle | both side corners off 2:1 the same way by 3 px or more on average at 1:1 (a 3 x 3 or bigger at 30 degrees; true isometric is named) | the diamond at 2:1, 26.57 degrees |
| **wrong footprint**: another footprint | a corner more than 4 px off the frame's diamond at 1:1, whatever the edge's length (fitted by its width: its front corner more than 4 px off the anchor), or more than 5 % of it cut at the sides or under the lower edges; the footprint as drawn is named | the footprint to draw |
| **wrong footprint**: a ship | drawn on water (a sea or a patch of water under the hull) or turned (its long axis along the other one: its mirror kind is named, deliver it under that name) | the hull alone, stern to bow across the frame |
| **wrong footprint**: a pole, a round tent | on a ground plate (a pole's base 3/4 of the tile or wider; a tent's lowest pixels a diamond's straight edges) | the pole's foot, the tent's circle |
| **too tall** | more than 3 % would be cut above the frame (also given with a wrong footprint) | the height to aim for, at 1:1 and x4 |
| **too low** | a box more than 15 % short of its kind's height over its footprint's middle: drawn on a bigger footprint (a 4 x 4 house for a 2 x 2 comes in at half its height) or on a plinth wider than its footprint | the frame to fill, everything it stands on inside the diamond |

It **refuses** only: a file that is not an image (a PSD or an SVG: export it as PNG), a name that is
not a key (with the nearest keys it could be), a key of another brief (`target: "other"`), a key
delivered twice (its files are read first under the latest `_redoN` folder, then nearest the
delivery's root, in the fewest folders, then by name; the first that comes in is used and another one
refused as delivered twice: an original and its redo unzipped together, the redo comes in; one held or
refused lets the next try: a redo held as too tall beside its original, the original comes in, and
IMPORT.md names the file held and the one that came in), a drawing with nothing opaque, a drawing on a busy
ground, and an exit threshold that would close the passage his feet walk through (the game's rule
for every threshold, `tests/landmarkArt.test.ts`). It never repaints: the pixels are the artist's.

New floor frames (a name the atlas did not have) are used once a floor design names them: after
importing any, the importer makes level 3's floor designs again (`scripts/venice/plan.py`, then
`scripts/venice/write.py --floors-only`, into both banks' manifests) and says so in IMPORT.md
("Floor designs"). The Lido's pitches are drawn as sand until every essential `floorArt_pitch_*`
frame is delivered, then as pitch.

## A kit for ChatGPT

`scripts/art/chatgpt_kit.py` packs the part of this brief an image model draws well into a job for
ChatGPT, a batch a chat:

```bash
python3 -I scripts/art/chatgpt_kit.py          # chatgpt/ (the four texts) + kit/Venice_Art_Kit.zip
python3 -I scripts/art/chatgpt_kit.py --check  # fails if chatgpt/ is stale
```

- `chatgpt/` (committed, so an import knows what ChatGPT was asked): `START-HERE.md`, the owner's
  steps (a new chat a batch; the zip, split in `_a` / `_b` over 24 MB; the upload to `zips/` on the
  working branch, by its URL; the import; a held drawing's sentence pasted into its batch's chat, the
  redraws zipped as `Venice_Art_NN_redo1.zip`); `PROMPT.txt`, pasted into each chat; `RULES.md`;
  `WORKLIST.md`, 83 drawings in 12 batches of at most 9 (a zip under GitHub's 25 MB in a browser),
  the first priority in batches 1-7, each with its file name, its page and an image prompt.
- `kit/Venice_Art_Kit.zip` (rebuilt, ignored by git): the four texts, the batches' pages, the
  overviews, five screenshots of the game without its HUD (`style/`: the Godot game's captures,
  `docs/screens-godot/environments/new/` (`npm run godot:screens -- environments --art=new`,
  committed), cut below the HUD's band as the kit is built, its top 70 px of the game's view, and
  enlarged x4 to 800 px wide, `below_hud()`; the texts say so) and the two images attached to
  every chat (`attach/`: the St Mark's interior cut the same way, the shot with the most real art
  under the band, and the props an earlier ChatGPT pack drew, enlarged; the prompt names what not to
  copy from them). The zip is the same, byte for byte, built twice.
- The branch: `START-HERE.md` sends the owner's zips to `zips/` on `BRANCH` (in
  `chatgpt_kit.py`). When the working branch changes, change `BRANCH` and make the kit again (and
  commit the texts); a build on another branch says so. It is not read from git: the committed texts
  would be stale on every other checkout.
- It asks for what the importer does, read from it as a module: a building at its frame (the eaves
  never beyond the diamond's side corners; a kind open below on posts at the diamond's corners; a
  pole's top its height over its foot; a round tent's wall and peak from `round_radii()`); a prop and
  a kit piece at the room `fit_room()` fits it into: a prop's is its recorded `room`, not its page's
  frame (`pole_0` 10 x 18 of its 12 x 52), so it stays as it is when props are delivered (a prop of
  the kit without one fails the kit); the backdrop on 1024 x 1024, reduced by the script to its
  128 x 128. `check_texts()` holds every stated size to that room, no canvas of ChatGPT's an exact
  multiple of such a frame, and the image prompts free of the map's axes (the catalogue's `+j face`,
  `along i` are put in screen words: the lower-left face, running down to the right) and of the
  catalogue's keys (an image model knows none: an entry that says "as procuratia" has that
  description put in, in its own footprint and axis, `PROMPT_WORDS`; an avoid "as vBargeI" is that
  key's, `avoid_of()`; the other briefs' keys are words, `hound`, `tear`, and not checked). The prompts carry the VIBRANT ramps each drawing needs, and ask for
  transparency (an opaque background only plain white, the outlines closed, nothing lighter than
  `#e6d7ab`, openings drawn dark: white the drawing encloses stays white) and a clear margin of empty
  canvas round every drawing (RULES 7, PROMPT's checks, each image prompt but the backdrop's): a
  drawing opaque to its canvas's edges in one colour there would lose that border as background.
- Left out, for later kits: the ground tiles, floors and terrain cells, and the precinct wall's blocks
  (`wallBlock_0/1`: the game draws one on every wall tile, so they join like tiles), the band's frames
  (an animation exact to the pixel), the gangplank exits (the feet's passage is exact to the pixel) and
  the `later` keys.

## A prop's room

A zone frame (a prop: the well, the post, the trees, the far ships...) is fitted into its room, the
catalogue's `room`, `[x0, y0, x1, y1]` in its frame: the box its drawing filled in the game before any
delivery, not its whole frame (`pole_0` 10 x 18 at (1, 33) of its 12 x 52). It is recorded once, before
the first delivery of a zone frame, and then kept, so a delivery drawn with a margin does not shrink
the next one's room:

```bash
python3 -I scripts/art/import_brief.py --rooms   # records the room of every zone frame without one
```

It reads the first bank's atlas, skips a frame already delivered (record its room by hand, from the
atlas before) and writes only what it adds; a second run records nothing. `tests/artBrief.test.ts`
checks every room against the atlas while its frame is undelivered.

## How to import

```bash
python3 -I scripts/art/import_brief.py docs/art-brief/level3/delivery --dry-run  # the report only (IMPORT.md)
python3 -I scripts/art/import_brief.py docs/art-brief/level3/delivery            # into the game
python3 -I scripts/art/import_brief.py delivery.zip --root /tmp/copy               # into a copy (its public/ and godot/data/)
python3 -I scripts/art/import_brief.py --self-test                                 # its own checks, on made-up deliveries
python3 -I scripts/art/brief_pages.py                                              # the pages again, from catalogue.json
python3 -I scripts/art/brief_overview.py                                           # the overviews again, from the game's stages
```

The art goes into `public/`, which both games read until the art moves into the Godot project
(phase 18 of the port: docs/godot-port/README.md): the TS game still shows a delivery's atlases,
though it gets no other change. The list of the delivered sprite strips (the kit and the band) is the
Godot game's data, `godot/data/brief_art.json` (`BRIEF_STRIPS`, sprite key -> its strip under
`public/`), which the Godot game applies to its sprites as it loads (`Manifest.apply_brief`,
`godot/src/core/assets/manifest.gd`); until phase 16 it was the TS's `src/core/assets/briefArt.ts`,
frozen since, so a strip delivered after phase 16 shows in the Godot game only.
The stages the overviews draw are the Godot game's too (`godot/data/maps/<key>.json`, the legend of
`godot/data/tools.json`, the catalogue `godot/data/buildings.json`). The self-test imports its made-up
deliveries into a copy of the banks (which hold the real deliveries so far: its checks take what the
copy held plus what it brings, each of its own drawings found in the banks), then runs the Godot
game's own loader headless over the copy (`godot/tools/check_import.gd`, under `build/godot.lock`;
skipped when `godot` is not on the PATH): every building at the frame the game's build accepts, the
landmarks, the delivered floor, native and terrain frames served, no warning, the same pixels in both
banks, every listed strip at its sprite's size; and over a copy of the result broken on purpose,
which it must refuse.

Where a delivered key goes, identically in both banks:

| target | file | how |
|---|---|---|
| `buildings` | `public/environment-ink*/ch03_venice-buildings.png` | packed with the zone's other delivered buildings; `zones.ch03_venice.buildings` in each bank's `manifest.json` lists its frame |
| `zone` | `public/environment-ink*/ch03_venice.png` | drawn into the frame's own rectangle (nothing else moves) |
| `floor` | `public/environment-ink*/ch03_venice.png` | a redraw into its own rectangle; a new name appended below the atlas's frames and listed in the zone's frames |
| `terrain` | `public/environment-ink*/ch03_venice-terrain.png` | into its cell of the fixed 406 x 146 layout (`cell`) |
| `landmarks` | `public/environment-ink*/landmarks.png` | packed; the manifest's `landmarks` lists its frame |
| `world-props` | `public/sprites/world-props/<key>.png` | one file for both banks; `godot/data/brief_art.json` lists it |
| `band` | `public/sprites/band/<strip>.png` | the strip's frames in a row, once all are delivered; `godot/data/brief_art.json` lists it |

A zone with delivered frames lists them in each bank's manifest (`zones.<zone>.delivered`): the
vibrant bank's recolour (`scripts/recolor_environment_atlases.py`) leaves them as they are, the
terrain painter (`scripts/paint_terrain_art.py`) keeps them, and the vibrancy report marks the zone
`delivered` (`docs/art-direction/vibrant-palette-report.json`). After an import: `npm test`, `npm run
godot:tools-data` (the Green Zone edition's cut bank manifests follow the banks'), `python3 -I
scripts/godot/edition_filter.py`, `npm run godot:prepare`, `npm run godot:verify`
(`docs/godot-port/PROMPTS.md`, "Art delivery"), `npm run build`, then look at the stages (`npm run
godot:screens -- environments --art=new`, `npm run godot:smoke -- 3.1 3.2 3.3 3.4`; the TS game's
`npm run screens`, `npm run smoke -- 3.1 3.2 3.3 3.4` until the switch-over).
