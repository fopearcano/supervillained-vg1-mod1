# The big Constantinople: how the city stage is made

The `city` stage (7.1, 7.4, 7.5, 7.8, 7.9) is a 96 x 72 map with 660 buildings bigger than a tile
(DECISIONS.md, "The big Constantinople"). It is laid out by a seeded script rather than by hand.
Its buildings are not drawn yet: each shows as a plain block labelled with its kind, as tall as the
catalogue says, until ChatGPT's drawings are delivered (DECISIONS.md, "Art from ChatGPT, maps by
Claude"). The scripts are development only: nothing here ships or runs in the game.

| Tool | What it makes |
| --- | --- |
| `scripts/city/plan.py` | the plan: the rows, the buildings, the places the scenes use and the floor paint, into a folder of your choice (`city.json`, `rows.txt`, `paint.txt`, `report.txt`) |
| `scripts/city/write.py` | the plan written into the game's data: the stage `godot/data/maps/city.json` (its theme, base, rows and buildings, then its width, height and checksum) and the plan `godot/data/plans/city.json` (`CITY_BUILDINGS`, the buildings bigger than a tile, and `CITY_SPOTS`, the places its scenes use besides its markers); `--check` only says what would change |
| `scripts/city/floor.mjs` | the floor design (`floorDesigns["7:city"]`) from the paint and the stage's rows (`godot/data/maps/city.json`), in both art manifests (`public/environment-ink*/manifest.json`); `--check` only says whether it would change |

Since phase 16 of the Godot port the files under `godot/data/` are the source of the stage and its
plan (docs/godot-port/reference/phase16-design-note.md): the writers write nothing into the TS game,
whose `city` stage (`src/content/maps/storyMaps.ts`, `cityPlan.ts`) stays as it was (the TS game is
frozen: it receives no map or code change, only the art it shares with the port until phase 18).

## Changing the plan

From the repository root (`OUT` is any scratch folder):

```bash
python3 -I scripts/city/plan.py OUT
```

```bash
python3 -I scripts/city/write.py OUT
```

```bash
node scripts/city/floor.mjs OUT/paint.txt --write
```

`write.py OUT` reads `OUT/city.json` (`write.py OUT/city.json`, the old form, is read the same) and
prints the files it wrote (`written: ...` or `written: nothing`); `write.py OUT --check` writes
nothing and prints `would change: ...` (exit 1) or `would change: nothing`; `--root DIR` reads and
writes DIR instead of the repository (a copy). `floor.mjs OUT/paint.txt` prints each manifest's line
(its size, tiles, the approximated ones, the materials; `--verbose` each approximated tile) and
writes only with `--write`; `--check` writes nothing and exits 1 if either manifest's design would
change (`would change: ...`); `--root DIR` reads the stage and the manifests from DIR. Run from the
repository root.

Then the Godot tests, which read the data the writers wrote: `npm run godot:test -- city_plan`
(`test_city_plan.gd`, the port of `tests/cityPlan.test.ts`: the buildings against the rows, the
markers and the scenes' places, the 7.8 tableau and a delivered atlas's frames against the
catalogue), `-- clear_near` (`test_clear_near.gd`: what the buildings drawn in front of the 7.5 Doge,
7.9's Aleaume and the lamp cover), `-- follow_trail`, `-- wander_actor`, then
`npm run godot:smoke -- 7.1 7.4 7.5 7.8 7.9` and `npm run godot:playtest -- --from=7.1 --to=7.9`.
`npm test`'s `tests/planWriters.test.ts` checks the writers themselves (the plan made again writes
nothing new, a copy written with `--root` is byte for byte the committed files, a moved building is
named by `--check`, the planner stops on a catalogue that disagrees); its `tests/cityPlan.test.ts`
and `clearNear.test.ts` check the frozen TS game's stage, not the data. A stage changed after phase
16 also leaves behind the fixtures the TS recorded from its maps (godot/CLAUDE.md, "Tools on Godot
data"): the Godot tests that compare with them fail until they are recorded again.

- The plan is deterministic (`random.Random(1204)`): the same script gives the same city, and
  `write.py OUT --check` and `floor.mjs OUT/paint.txt --check` on its output say nothing would
  change. Its
  report (printed, written to `OUT/report.txt` and kept in `city.json`'s `report`) counts the
  walkable tiles (`walkable`, 3,662: `open`, 3,557, and the 105 under `props`), what the start
  cannot reach (it must be nothing), the props of each place and `dressProblems` (must be none),
  the floor paint, the buildings (660) and how many of each kind, `houseClasses` (each size of
  house and how often each kind of it is drawn: `maxOverMean`, the most drawn kind against the
  class's mean, at most 1.5; 1.25 at most now, the twelve 2 x 3 houses with 2 or 3 of each kind),
  `sameKindTouching` (houses beside their own kind, side or corner: none) and `aboveEaves` (houses
  taller than a landmark's eaves within 3 tiles of it, the low pieces aside: none but the eight
  hand-placed houses of the palace's west range beside the palace halls, whose eaves, 40 px, leave
  no house of their sizes under them), the `forecourts`, the tiles of lanes narrower than 3
  (`narrow`, 53: the harbour of Sophia's quay and the Horn's quay behind the stores and the mosque,
  two deep by the water; Niketas's gate; the gap between the spina's end and the Hercules; the
  strip between Hagia Eirene and the Acropolis wall; never a street) and each marker's distance
  from the start.
- The houses' heights (`HEIGHT`: the packer's tall and low rules, the landmarks' eaves, the
  report's `aboveEaves`) are read from the game's building catalogue, `CITY_KINDS` in
  `godot/data/buildings.json` (each kind's `height`; the plan also checks every kind's footprint
  there, `a` and `b`, against its own `FOOT`, and its `landmark` against its houses).
  They are the heights of the drawings the code-drawn atlas had (a frame's height less its
  footprint's diamond, h - 8 (a + b), the drawn top z + 2), recorded when it was removed: the
  labelled blocks are drawn to them, and a delivered drawing should stand as tall (the scenes were
  staged with them). So the plan cannot drift from what the game draws.
- Markers ('S', '0' to '9') and the scenes' places (`spots` in the plan, `CITY_SPOTS` in
  `godot/data/plans/city.json`) are what the scripts in `content/campaign/chapters/ch7.ts` name
  (`godot/src/content/campaign/chapters/ch7.gd` in the port, which reads them from that file): move
  one and the scenes move with it. Niketas's gate ('9') must stay in a wall that runs along j, the courtyard at
  -i and the street at +i (the 7.5 courtyard landmark's posts).
- A landmark is placed by name (`bld('hagiaSophia', 4, 32)`); the houses fill every block left
  (`fill_blocks`). A footprint is a rectangle of '%' tiles with (i, j) its back corner; the drawing
  shows its +i face (right, in shade) and its +j face (left, lit).
- `FORECOURTS`: the open ground kept before the face a landmark shows the street (its tiles and
  floor); a house is never packed there. `KEPT`: the houses round the places the scenes and the
  tests use (the Doge's places by the Boukoleon harbour and on the Marmara quay street, the 7.8
  tableau, Niketas's courtyard and the followers' trails), placed by hand before the packer fills
  the rest: their footprints as staged, their kinds chosen by hand so that each class stays
  balanced with the packer's houses, none touches its own kind and, beside a landmark, one is under
  its eaves where the class has a kind that fits (the house Jack drags the girl to, beside St
  Theodore, is the low 3 x 2); the houses a test measures keep the kind they were staged with (the
  house over the Marmara street's edge, the lane's tall house and the yard on 7.9's street); 7.9's
  lamp lies at the mouth of Niketas's gate and Aleaume stands up the street from it, where no
  building in front of them reaches (`tests/clearNear.test.ts` measures both on the blocks' pixels:
  the blocks, flat roofs at the drawings' full height, hid their first places). Change one and run
  their Godot ports on the data: `npm run godot:test -- clear_near`, `-- follow_trail` and
  `-- city_plan` (`tests/clearNear.test.ts`, `followTrail.test.ts` and `cityPlan.test.ts` check
  the frozen TS stage). The packer itself (`fill_blocks`, a seeded search) draws each size's kinds about equally often, keeps the
  same kind apart, puts shops on the market streets and low houses and yards where the street is
  behind them, and within 3 tiles of a landmark only kinds under its eaves (`kinds_for`: such a
  footprint touches fewer of its class than it has kinds under the eaves, so each can differ from
  its neighbours).
- `dress()`: the props of each open place, placed by hand where they frame a way (a colonnade
  along the processional way, statues at a forecourt's corners, stalls down the Embolos); every
  one is checked against the scenes' places and the scripted characters' lines (`dress_problems`).
- `ground()`: the floor paint by place (the herringbone 'h' down the Mese and the processional
  way, the squares' marble ruled by quay bands, the medallions and rings, the forecourts).
- Buildings are not edited in Tiled, nor is the stage: the Tiled export shows their footprints as
  wall, and an import refuses an edit of the city's rows (`GENERATED_STAGES` in
  `scripts/tiled/maps.ts`: the plan's next run would undo it) and keeps its plan as it is: change
  the plan (`test_city_plan.gd` fails on a building that no longer stands on its own '%' tiles).

## The drawings

None is drawn yet. Every kind of `BUILDINGS` shows in the game as its labelled block
(`core/assets/placeholders/buildingArt.ts`, `building_art.gd` in the port): the footprint's diamond extruded to the catalogue's
height, flat faces (a light top, a mid left face, a darker right face, a dark outline), landmarks in
a warm tint and houses in a cool one, the kind's name on its front in the pixel font, wrapped, as
much as fits. The frame is the drawings' contract (`(a + b) * 16` px wide, `h` = height + 8 (a + b),
anchored at the footprint's front vertex at its bottom), so the columns, the fades and the sight of
the scenes are those of a drawing as tall; every column stands on the footprint's front edge
(`tests/buildings.test.ts`).

The drawings come from ChatGPT, drawn from the art brief and brought in by the importer, never from a
script (the code-drawn atlas, `scripts/city_art.py`, was removed on 2026-12-14). A delivery goes in
each bank as the zone `ch07_constantinople`'s `buildings` entry (an atlas, one frame per kind, in
the contract above; ASSETS.md); a kind it lacks stays its block. When it comes, measure 7.9's
Aleaume and the lamp on its pixels (`npm run godot:test -- clear_near`, the port of
`tests/clearNear.test.ts`) and look at the city's scenes again.
