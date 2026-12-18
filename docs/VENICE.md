# Venice and the Lido: how level 3's stages are made

Level 3 (Venice, 1201-1202) plays on three stages laid out on the real places, by a script rather
than by hand, like the big Constantinople (docs/CITY.md): `venice` (3.1, 40 x 78: the Castello
shore and San Marco), `stMarks` (3.3 and the end of 3.4, 22 x 26: inside the Basilica) and `lido`
(3.2 and 3.4, 72 x 44: the north end of the Lido, the island of Saint Nicholas, also the stage of
both errands). Their buildings are bigger than a tile (`StoryMap.buildings`), the ships and boats
are buildings standing on open water. Every kind they place is drawn (the first delivery,
DECISIONS.md, "Level 3's first delivery (2026-12-15)"); a kind with no drawing would show as a
plain block as tall as the catalogue says, labelled with its name in words (SAN MARCO, PALAZZO
DUCALE, HOUSE, GALLEY...: `blockLabel` and `VENICE_LABELS` in
`core/assets/placeholders/buildingArt.ts`; the low ones, `vl...`, the barges and the Basilica's
inner pieces but its altar carry none) (DECISIONS.md, "Level 3 on the real Venice: three stages,
its scenes re-staged"). The scripts are development only: nothing here ships or runs in the game.

Map data © OpenStreetMap contributors (ODbL).

| Tool | What it makes |
| --- | --- |
| `scripts/venice/plan.py` | the three stages: rows, buildings, markers, the places the scenes use, the spots, lines and spoken lines the tests check, the floor designs and a report, into a folder of your choice (`<key>.json`, `<key>.txt`, `floor_<key>.json`, `report.json`; `--render` adds plan and isometric PNGs, with PIL) |
| `scripts/venice/catalogue.py` | the building kinds (footprint, wall and roof heights, the 1202 brief, certainty); `check_names()` keeps the keys apart from the city's (`CITY_KINDS` in `godot/data/buildings.json`) |
| `scripts/venice/vplan.py` | the stage model and the checks (it mirrors `systems/world/tiles.ts`, `map.ts` `circleBlocked` / `lineClear`, `buildings.ts` `buildingPieces`, `World.hidesSpot` and the floor-frame rule of `scripts/floors/carry.ts`); its copy of the legend (the grounds, the blocked ones, the props' kinds, grounds, solidity, radius and height) is checked against the game's, `godot/data/tools.json` (`LEGEND`, `Ground`, `WALKABLE_GROUNDS`, `PROP_INFO`), whenever it loads: a symbol that differs stops the planner, named |
| `scripts/venice/write.py` | the plan written into the game's data: the stages `godot/data/maps/venice.json`, `stMarks.json` and `lido.json` (each its theme, base, apron when it has one, rows and buildings, then its width, height and checksum), the plan `godot/data/plans/venice.json` (`VENICE_BUILDINGS`, `ST_MARKS_BUILDINGS`, `LIDO_BUILDINGS`, `VENICE_PLACES`, `ST_MARKS_PLACES`, `LIDO_PLACES`, `LEVEL3_SPOTS`, `LEVEL3_LINES`, `LEVEL3_SAYS`; a place rounded to 3 decimals), and the floor designs `3:venice`, `3:stMarks`, `3:lido` in both art manifests (every other design left as it is; `--check` only says what would change, `--floors-only` writes the designs alone) |
| `scripts/venice/lido_trace.py` | the Lido's OpenStreetMap outline (`scripts/venice/osm/lido.json`) traced into the `lido` stage's frame |

Since phase 16 of the Godot port the files under `godot/data/` are the source of the stages and
their plan (docs/godot-port/reference/phase16-design-note.md): the writer writes nothing into the
TS game, whose stages (`src/content/maps/storyMaps.ts`, `errands/level3.ts`, `venicePlan.ts`) stay
as they were (the TS game is frozen: it receives no map or code change, only the art it shares with
the port until phase 18). The floor designs still go into `public/`, which both games read until
phase 18.

## Changing the plan

From the repository root (`OUT` is any scratch folder):

```bash
python3 -I scripts/venice/plan.py OUT
```

```bash
python3 -I scripts/venice/write.py OUT
```

`write.py OUT` prints the files it wrote (`written: ...` or `written: nothing`); `write.py OUT
--check` writes nothing and prints `would change: ...` (exit 1) or `would change: nothing`;
`--floors-only` writes the floor designs alone; `--root DIR` reads and writes DIR instead of the
repository (a copy: the art importer runs `plan.py OUT --root <copy>`, then `write.py OUT
--floors-only --root <copy>`).

Then the Godot tests, which read the data the writer wrote: `npm run godot:test -- venice_plan`
(`test_venice_plan.gd`, the port of `tests/venicePlan.test.ts`: the buildings against the rows and
the zone, the bare masonry, the kinds' sizes, the floor designs in both banks, every marker and
place, the room and sight of everyone the scenes stand there, the lines scripted characters walk
and who speaks where), `-- forage` (the kit pieces of 3.2 and 3.4), `-- errand` (3.2's toll), then
`npm run godot:smoke -- 3.1 3.2 3.3 3.4` and `npm run godot:playtest -- --from=3.1 --to=3.4`.
`npm test`'s `tests/planWriters.test.ts` checks the writer itself (the plan made again writes
nothing new, a copy written with `--root` is byte for byte the committed files, a moved building is
named by `--check`, `--floors-only` writes the designs alone, the numbers as the old TS literal read
them, `vplan.py`'s legend and `catalogue.py`'s names against the game's data); its
`tests/venicePlan.test.ts` checks the frozen TS game's stages, not the data. A stage changed after
phase 16 also leaves behind the fixtures the TS recorded from its maps (godot/CLAUDE.md, "Tools on
Godot data"): the Godot tests that compare with them fail until they are recorded again.

- The plan is deterministic: the same script gives the same stages, and `write.py --check` on its
  output says nothing would change.
- Markers ('S', '0' to '9') and the named places (`VENICE_PLACES`, `ST_MARKS_PLACES`,
  `LIDO_PLACES` in `godot/data/plans/venice.json`) are what `content/campaign/chapters/ch3.ts` names
  (`godot/src/content/campaign/chapters/ch3.gd` in the port, which reads them from that file): move
  one and the scenes move with it. The spots (`LEVEL3_SPOTS`: who stands there, a dog, a man, a
  thing picked up or a threshold, and the room he needs), the lines (`LEVEL3_LINES`) and the lines
  spoken (`LEVEL3_SAYS`, the tableau rule below) are written by the plan beside them; the test also
  reads the chapter (`ch3.gd`) and fails on a line said by somebody on the stage that the plan does
  not list.
- Buildings are not edited in Tiled, nor are the three stages: the Tiled export shows their
  footprints as wall (and a ship's as water), and an import refuses an edit of their rows
  (`GENERATED_STAGES`) and a map whose footprints no longer match its buildings (`checkGrid`,
  `scripts/tiled/maps.ts`). Change the plan instead.

## The rules every stage meets

- **Room**: between two solid things along a row or a column, none or at least 3 open tiles; no
  dead end. The one exception is the `lido`'s gangplank stub '7' (42, 37): one tile out from the
  main jetty, between it and the Doge's galley, water on both sides.
- **Reach**: every marker and place on walkable ground the start reaches.
- **Spots**: at least 1.0 tile of room where a dog, Pierre, the marshal or the Doge stands, 1.2 where
  a man stands and turns, 0.5 for a thing picked up, 0.45 for a threshold; nobody who stands there
  is hidden (`World.hidesSpot`: something tall drawn after him covering a quarter of his box).
- **Lines** scripted characters walk are clear at 0.45 (men) or 0.25 (dogs).
- **The tableau rule**: every line said by a character other than Zampano is said where Zampano
  sees him: at most 5 tiles across (gx - gy, 80 px) and 192 px up or down of where the script has
  Zampano. Lines said during a `followLeader` meet it by construction (the leader waits beyond 3.2
  tiles), and so do Pierre's in 3.1 once he follows Zampano.
- **Heights**: a kind's height (px above its footprint's diamond) is its wall plus its roof, its
  frame `16 (a + b)` wide and `8 (a + b) + height` tall, anchored at `(16 a, h)`; `a + b` at most
  12 and the height at least 12. Tall buildings stand up-screen of the ground they front; one
  down-screen of a walk is low (yard walls, sheds, boat-houses) or is accepted as a fade.
- **No bare masonry**: every '%' is under a building or drawn as a wall block beside walkable ground.
- **Floors**: the designs name only frames the zone `ch03_venice` has; the Lido's battalion
  pitches are drawn as sand (`pitch` in the terrain atlas is sand) until every essential
  `floorArt_pitch_*` frame is delivered (`pitch_ready` in plan.py), then as pitch. The art importer
  (scripts/art/import_brief.py) makes the designs again after a delivery with new floor frames
  (plan.py `--root`, then write.py `--floors-only --root`). Every building on land has its footprint
  floored too, with the floor most of the ground round it has (the ground an open drawing shows
  under its roof: a pavilion, an awning, the Basilica's screens; `floor_design` in vplan.py,
  `floorFrameForGround(..., underBuilding)` in the game), and no masonry edge is drawn against it.
- **Ships apart**: two ships' footprints keep at least 2 tiles between them, and a ship at anchor
  (the prop 'G') 3 from any ship or another 'G' (`ships_touching` in vplan.py,
  `tests/venicePlan.test.ts`): a drawn hull is wider than its tile, and closer ones are drawn into
  each other.

## The scale

A storey is 18 px and a roof 12 px. The cast is out of scale and stays so: a man is about 93 px
tall, about five storeys (about ten times the buildings), Zampano about 30 px. Raising the buildings
tenfold would fill the view with one wall. The places keep their order and their sides, not one
scale: San Marco and the Piazza at 10-15 m a tile, the Castello shore at 12-14, the Arsenale's end
compressed to 17-24; the Lido at 15 m a tile across and 20 m along in the camp, the stretch north of
San Nicolo compressed about 4 : 1.

## `venice` (3.1): the Castello shore and San Marco

Theme `venice`, base stone, the lagoon beyond the edges. North is -i (up-left), east -j (up-right),
so the faces a drawing shows are the south (+i, shaded) and the west (+j, lit); church fronts face
+j, as the real fronts face west. Real anchors (metres from the Basilica's centre, E east, N north;
OpenStreetMap):

| Place | Real | On the stage | m a tile |
| --- | --- | --- | --- |
| The Basilica | E -45..47, N -35..37 | `sanMarco` i 7-12, j 47-52, its west front on the Piazza | 15, 12 |
| The Doge's palace | E -6..86 | `palazzoDucale` i 13-18, j 44-49, on the Piazzetta and the Molo | 13 |
| The campanile | E -61, N -57 | `sanMarcoCampanile` i 14-15, j 54-55 | 12 |
| The Piazza (narrower in 1202) | about 70 m wide, 175 m to San Geminiano | i 7-13, j 53-70 | 10 |
| Rio di Palazzo, Ponte della Canonica | E about 58 | the rio j 42-43 | 8 |
| Campo San Provolo | E +215, N +64 | i 1-7, j 31-34, east of the Rio del Vin | 12 |
| Rio del Vin | E +199 | j 35-36 | 14 |
| Campo San Zaccaria, the church | E +250, N +5; E +293, N +18 | i 5-12, j 27-30; `sanZaccaria` i 6-8, j 23-26 | 12 |
| Rio dei Greci, Rio de la Pieta | E +359, E +453 | j 21-22, j 15-16 | 13 |
| Campo Bragora, San Giovanni in Bragora | E +534, N +5; E +560, N -23 | i 5-13, j 8-14; `bragora` i 9-11, j 8-10 | 14 |
| Rio dell'Arsenale | E +770 (its mouth) | j 5-6 | 17 |
| The Arsenale (the modern yard's middle, OpenStreetMap; where the 1202 yard's gate stood is not known) | E +1056, N +98 | `arsenaleGate`, at the head of its rio, i 4-7, j 4-7 | 24 |
| The Molo's edge | N -140 | i 24 | 10 |

**Districts and routes.** The spine is the riva and the Molo (i 19-23, 5 wide), over five rii on
flat timber bridges (the Arsenale's, the Pieta, the Greci, the Vin, the Palazzo). Inland, east to
west: the Arsenale's gate and slips, the squero (a hull on the stocks) by S, Campo Bragora, the
calle over two bridges to Campo San Zaccaria, Campo San Provolo, the calle over the Vin and
Canonica bridges to the canons' yard behind the Basilica, the Piazza (the Procuratie on its north
side, the hospice row on its south, San Geminiano at its west end), the Piazzetta and the Bocca di
Piazza down to the Molo. The fleet: seven timber piers (i 24-27), three empty at the Castello shore
(the berths '4', '5', '6'), four at the Molo ('1' the horse transport, '2' two galleys rafted, '3'
the great ship, '8' the squeaking pulley), more ships at anchor in the Bacino.

**3.1's loop**: out inland behind Pierre, from S through the squero, the campi and over the
bridges, the canons' yard, across the Piazza and the Piazzetta to the Molo ('7'), about 70 tiles
(`VENICE_PLACES.LEAD`); then the ships at the Molo's piers, and back east along the whole riva,
free and foraging, to the empty berths.

## `stMarks` (3.3, the end of 3.4): inside the Basilica

Theme `venice`, base stone, solid masonry beyond the walls (apron '%'), so the church floats in
shadow. Seen as a doll's house: the north wall (i 0-1) and the east wall with the apse (j 0-2) are
tall; the south (i 20-21) and west (j 24-25) walls are cut down so nothing hides the nave, the west
door the gap i 10-12. The crossing's north piers are full, its south piers cut down (ADAPTATION).
Two low chancel screens (j 7) leave the opening to the presbytery; the ciborium over the high altar
under the apse; the ambo on the south side before the chancel, against the south wall past the
screens' end, so it hides neither (its side and form are CONJECTURE).
S the crossing, '2' THE FRONT before the presbytery (where he kneels in 3.3 and stands in 3.4), '7'
the marshal at the head of the envoys, off the way from S to '2', '0' the Doge at the ambo's foot.
The men of 3.3 (each three times a dog's height, faded for Zampano only) stand where none covers a
dog or another man: the dogs keep a lane down the crossing (h = i - j from 0 to 2); the envoys
(`ENVOY1` (11.5, 7), `ENVOY2` (9, 9.5)) behind the marshal; the cantor '4' (17, 11) by the ambo; five
Venetians round the crossing at places of their own (`CROWD`: (10.5, 14.5) in the nave toward the
west door, (3.5, 7.5) by the north transept, (6, 4) by the presbytery's north screen, (18.5, 18) and
(18, 22) in the south aisle), spread so far apart in depth or across the screen that none covers a
quarter of another (two men at the same depth need about 78 px, five h-units, between them).
`tests/venicePlan.test.ts` checks that no man stands in front of a dog who speaks in his scene, and
none in front of another man of his scene (the cantor included). The same five Venetians stand in
the church when 3.4 ends there. Every walk there lays no treats (`forage: false`).

## `lido` (3.2, 3.4): San Nicolo and the camp

Theme `venice`, base sand, the sea and the lagoon beyond. Turned 28 degrees so the shores run along
the grid: -i the island's axis to the NNE (San Nicolo and the port at the up-left end), -j the
Adriatic (up-right), +j the lagoon (down-left, lit), +i SSW (shaded). Across the island 15 m a tile
(j 4-33 hold about 450 m: the island of 1202; the land on the sea side today came after the jetties
of 1872-1910); along it 20 m a tile in the camp (i 23-68, about 900 m); north of the church
compressed about 4 : 1. San Nicolo is placed where `lido_trace.py` puts it, on the lagoon side.
The island narrows toward its north tip (CONJECTURE, after the traced shore of OpenStreetMap): the
Adriatic's beach comes in from row 4 in the camp to row 9 at the tip, and the tip itself is rounded
(rows 12-13 keep their width, so no run there is narrower than the walks need).

**Districts.** The Adriatic, the beach, the dunes and the dune road (j 0-12); San Nicolo's precinct
(i 9-22): the monastery, the church, its campanile, gardens, pines and vines, the well and the
monks' jetty, behind a brick wall with three gates. The camp: the main road (j 27-29) the length of
the island and four cross lanes, all 3 wide; the lords' quarter (i 27-36: five pavilions, the
council awning, a banner); two battalions (i 40-49 and 53-62, tents in three rows, some pitches
empty); the empty pitches and the thicket at the SSW end. On the lagoon shore: the poorest
pilgrims' tents, the landing (`MARSHAL` where the marshal and the Doge stand, S in front of him
where Zampano hands over the bowl, '0' Pierre; the main jetty with the Doge's galley moored along it
and the gangplank stub '7'), the Venetian market ('9' the bread seller, `MARKET`) and the boats'
jetty, the lords' jetty; ships at anchor beyond. '1' to '6' are before six battalion tents (3.2's
first round), `LORD` before the five pavilions (its second), `NICOLO` before San Nicolo's front
(where 3.2's errand starts), '8' before the council awning, `SEL` the seller's way (onto the road,
west along it, up the first battalion's lane; `SELLER_AWAY` where he goes after, east along the
road, out of the council's way), `GUARD_A` and `GUARD_B` the guard's short beat just
south of the road: his cone covers the road only while he stands at `GUARD_A` facing north, so
Zampano waits and crosses when he turns to the shore.

**The errands.** 3.2's fares from `NICOLO` (the pilgrims' coins in the camp, the squires' in the
second battalion where Bagnaskiz takes his toll, the last deniers anywhere); 3.4's food from
`MARKET` (biscuit along the shore and its jetties, bread at the market, water from the monks' well).
The surcoat hides at the tip of the market's jetty (59.5, 38.5), the lance where the camp's road
ends at the island's NNE tip (6.5, 29.5; on the beach at (6.5, 4.5) before the narrowing above): 54
tiles apart (`kitHideout`, `tests/forage.test.ts`; `npm run smoke -- kit` finds both).

## The drawings

None is drawn by code. The first delivery (`zips/Venice_Art_Complete.zip`, 2026-12-15) drew every
kind the stages place; a level-3 kind of `BUILDINGS` (`VENICE_KINDS` in the game's catalogue,
`godot/data/buildings.json`, zone `ch03_venice`; ships and boats `water`) with no drawing shows as its
labelled block. The drawings to redraw are listed in docs/BACKLOG.md, section 6. A delivery goes into each bank,
identically, as the zone `ch03_venice`'s `buildings` entry (an image and one frame per kind,
`{ x, y, w, h, anchorX, anchorY }`, in the frame contract above); `buildBuildingTextures` packs each
zone's delivered drawings on its own page, and a kind a bank lacks stays its block. The props keep
their letters and frames (redrawn for the zone at the same size); the floors use the zone's
existing frame names until new ones are delivered. When drawings come, look at the scenes again:
`npm run godot:test -- venice_plan` (`test_venice_plan.gd`, the port of `tests/venicePlan.test.ts`)
measures what hides a spot with the delivered frame's size.
