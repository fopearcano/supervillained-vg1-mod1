# The big Constantinople: how the city stage is made

The `city` stage (7.1, 7.4, 7.5, 7.8, 7.9) is a 96 x 72 map with 671 buildings bigger than a tile
(DECISIONS.md, "The big Constantinople"). It is laid out by a seeded script rather than by hand,
and its buildings are drawn by another. All of it is development only: nothing here ships or runs
in the game.

| Tool | What it makes |
| --- | --- |
| `scripts/city/plan.py` | the plan: the rows, the buildings, the places the scenes use and the floor paint, into a folder of your choice (`city.json`, `rows.txt`, `paint.txt`) |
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
  report (printed, and `report.txt`) counts the walkable tiles, what the start cannot reach (it
  must be nothing), the props of each place and `dressProblems` (must be none), the floor paint,
  the buildings of each kind, `houseClasses` (each size of house and how often each kind of it is
  drawn: `maxOverMean` near 1), `sameKindTouching` and `aboveEaves` (houses beside their own kind,
  and tall houses within 3 tiles of a landmark: none, or only among the kept houses), the
  `forecourts`, the tiles of lanes narrower than 3 (`narrow`: the piers, the quay's edge by
  the water, Niketas's gate, the gaps beside a spina column, a garden walk; never a street) and each marker's distance from the start.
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
  the rest: change one and run `tests/clearNear.test.ts`, `tests/followTrail.test.ts` and
  `tests/cityPlan.test.ts`. The packer itself (`fill_blocks`, a seeded search) draws each size's
  kinds about equally often, keeps the same kind apart, puts shops on the market streets and low
  houses and yards where the street is behind them.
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
and blocks), the colours of each bank only, the joined pieces (tiers, curtains, aqueduct) meeting
their neighbours. Other modes:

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
