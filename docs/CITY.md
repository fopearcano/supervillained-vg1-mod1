# The big Constantinople: how the city stage is made

The `city` stage (7.1, 7.4, 7.5, 7.8, 7.9) is a 96 x 72 map with 660 buildings bigger than a tile
(DECISIONS.md, "The big Constantinople"). It is laid out by a seeded script rather than by hand,
and its buildings are drawn by another. All of it is development only: nothing here ships or runs
in the game.

| Tool | What it makes |
| --- | --- |
| `scripts/city/plan.py` | the plan: the rows, the buildings, the places the scenes use and the floor paint, into a folder of your choice (`city.json`, `rows.txt`, `paint.txt`, `report.txt`) |
| `scripts/city/write.py` | the plan written into the sources: the `city` entry of `src/content/maps/storyMaps.ts` and `src/content/maps/cityPlan.ts` |
| `scripts/city/floor.mjs` | the floor design (`floorDesigns["7:city"]`) from the paint, in both art manifests |
| `scripts/city_art.py` | the drawings of every building kind, in both art banks (`public/environment-ink*/ch07_constantinople-buildings.png` and the zone's `buildings` entry in each manifest) |

## Changing the plan

From the repository root (`OUT` is any scratch folder):

```bash
python3 -I scripts/city/plan.py OUT
```

```bash
python3 -I scripts/city/write.py OUT/city.json
```

```bash
node scripts/city/floor.mjs OUT/paint.txt --write
```

Then `npm test` (`tests/cityPlan.test.ts` checks the buildings against the rows, the markers and
the scenes' places, the 7.8 tableau and the atlas of both banks), `npm run smoke -- 7.1 7.4 7.5 7.8
7.9` and `npm run playtest -- --from 7.1 --to 7.9`.

- The plan is deterministic (`random.Random(1204)`): the same script gives the same city. Its
  report (printed, written to `OUT/report.txt` and kept in `city.json`'s `report`) counts the
  walkable tiles (`walkable`, 3,662: `open`, 3,557, and the 105 under `props`), what the start
  cannot reach (it must be nothing), the props of each place and `dressProblems` (must be none),
  the floor paint, the buildings (660) and how many of each kind, `houseClasses` (each size of
  house and how often each kind of it is drawn: `maxOverMean`, the most drawn kind against the
  class's mean, at most 1.5; 1.25 at most now, the twelve 2 x 3 houses with 2 or 3 of each kind),
  `heightFallback` (the house kinds whose height is not read from the atlas: none),
  `sameKindTouching` (houses beside their own kind, side or corner: none) and `aboveEaves` (houses
  taller than a landmark's eaves within 3 tiles of it, the low pieces aside: none but the eight
  hand-placed houses of the palace's west range beside the palace halls, whose eaves, 40 px, leave
  no house of their sizes under them), the `forecourts`, the tiles of lanes narrower than 3
  (`narrow`, 53: the harbour of Sophia's quay and the Horn's quay behind the stores and the mosque,
  two deep by the water; Niketas's gate; the gap between the spina's end and the Hercules; the
  strip between Hagia Eirene and the Acropolis wall; never a street) and each marker's distance
  from the start.
- The houses' heights (`HEIGHT`: the packer's tall and low rules, the landmarks' eaves, the
  report's `aboveEaves`) are read from the vibrant bank's city atlas: a frame's height less its
  footprint's diamond, h - 8 (a + b), the drawn top z + 2. So the plan cannot drift from the
  drawings; `HEIGHT_TABLE` is only for a kind the bank does not draw at its footprint's width (the
  game shows a placeholder then, the catalogue's height in `systems/world/buildings.ts`).
- Markers ('S', '0' to '9') and the scenes' places (`spots` in the plan, `CITY_SPOTS` in
  `cityPlan.ts`) are what the scripts in `content/campaign/chapters/ch7.ts` name: move one and the
  scenes move with it. Niketas's gate ('9') must stay in a wall that runs along j, the courtyard at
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
  house over the Marmara street's edge, the lane's tall house and the yard by 7.9's lamp), and the
  house in front of 7.9's lamp is a low one, so the lamp and its ring show from the scene's start
  (no test measures that one: look at 7.9's start after changing it). Change one and run
  `tests/clearNear.test.ts`, `tests/followTrail.test.ts` and `tests/cityPlan.test.ts`. The packer
  itself (`fill_blocks`, a seeded search) draws each size's kinds about equally often, keeps the
  same kind apart, puts shops on the market streets and low houses and yards where the street is
  behind them, and within 3 tiles of a landmark only kinds under its eaves (`kinds_for`: such a
  footprint touches fewer of its class than it has kinds under the eaves, so each can differ from
  its neighbours).
- `dress()`: the props of each open place, placed by hand where they frame a way (a colonnade
  along the processional way, statues at a forecourt's corners, stalls down the Embolos); every
  one is checked against the scenes' places and the scripted characters' lines (`dress_problems`).
- `ground()`: the floor paint by place (the herringbone 'h' down the Mese and the processional
  way, the squares' marble ruled by quay bands, the medallions and rings, the forecourts).
- Buildings are not edited in Tiled: the Tiled export shows their footprints as wall, and an
  import keeps `cityPlan.ts` as it is (a footprint changed in Tiled must be changed in the plan too;
  `tests/cityPlan.test.ts` fails on a building that no longer stands on its own '%' tiles).

## Changing the drawings

```bash
python3 -I scripts/city_art.py
```

It draws each kind in `BUILDINGS` (`src/systems/world/buildings.ts`) at the size the catalogue
gives (the frame `(a + b) * 16` wide, anchored at the footprint's front vertex at its bottom) in
both banks' colours, checks what it drew, and writes the atlas and the `buildings` entry of each
manifest only when every check passes (every other byte of the manifests is kept). Its checks: the
names and footprints against `BUILDINGS`, nothing below the front edges, every footprint's ground
covered and something rising at least 4 px at every edge of it (no flat margin that looks walkable
and blocks), the colours of each bank only. The joined pieces (the Hippodrome's tiers and curved
end, the curtains, the aqueduct) meet their neighbours by construction, not by a check: each is
drawn in a scene beside a copy of itself (the piece before it along its row), whose pixels are then
dropped. Other modes:

```bash
python3 -I scripts/city_art.py --check
```

builds twice and compares with the repository (writes nothing; exits 1 on a difference: run it
after a change to prove the committed art is what the script draws);

```bash
python3 -I scripts/city_art.py --preview OUT
```

also writes contact sheets and street composites of both banks to `OUT`; `--dry-run` builds and
reports, writing nothing. A kind the bank does not draw, or draws at another size, is drawn in the
game as a placeholder box (with a warning). `tests/cityPlan.test.ts` checks both banks draw every
kind at the catalogue's size and that every building covers its footprint's ground.
