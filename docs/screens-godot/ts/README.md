# TS captures for the Godot port's comparisons

The TS game's own captures of screens the pixel locks (`docs/baselines/`) do not shoot, for `npm run godot:compare`
(`scripts/godot/side_by_side.py` takes `docs/screens-godot/ts/<name>.png` when `docs/baselines/` has no `<name>.png`).

Made by `node scripts/godot/ts_shots.mjs [<name>...]` (from the repository root; every scenario without names): the TS
game at the scenario's query in the deterministic harness (`scripts/harness.mjs`, as the pixel locks: the Vite dev
server, Playwright Chromium with SwiftShader, the 400 x 860 page at device scale 1, `Math.random` seeded with 1, the
loop stopped), the same steps as the Godot scenario (`godot/src/automation/screens.gd`), then the canvas.

| File | Query | Steps |
|---|---|---|
| `sprites-zampano.png` | `?debug=sprites&char=zampano` | 30 |
| `sprites-cast.png` | `?debug=sprites&char=bishop` (the first of `HUMAN_CAST_KEYS`: a 120 px man) | 30 |
| `sprites-doge.png` | `?debug=sprites&char=doge` (the blind Doge's 40 px sheets) | 30 |
| `sprites-bagnaskiz.png` | `?debug=sprites&char=bagnaskiz` | 30 |
| `stage-<key>.png` (greenzone, venice, city, stmarks, lido) | `?debug=sprites&char=zampano&art=new&world=flat`, then the stage walk's TS twin (`scripts/godot/stage_walk.ts`) mounted on the stage | 18, the stick held at (0, -0.7) for 90, then 24 |
| `stage-<key>-current.png` | the same at `art=current` | the same |
| `gz-walk-curved.png` | the Green Zone's walk at `art=new&world=curved` | the same |
| `<any of these>-landscape.png` | the same in a 860 x 400 page (a phone held sideways), the game resized | the same |

Then: `npm run godot:screens -- sprites-zampano sprites-cast sprites-doge sprites-bagnaskiz` and
`npm run godot:compare -- sprites-zampano sprites-cast sprites-doge sprites-bagnaskiz` (sheets in `../compare/`).
For the stage walks (phase 04): `npm run godot:screens -- stage-greenzone stage-venice stage-city stage-stmarks
stage-lido gz-walk-curved` (the `-current` and `-landscape` names too), then `npm run godot:compare` with the same names;
`gz-walk-curved` is also in `docs/baselines/` (the Green Zone with its HUD and treats), so its sheet against the twin is
`npm run godot:compare -- --own gz-walk-curved` (`compare/gz-walk-curved-own.png`). Take them again when the art or the
viewer changes. (`docs/screens/sprites-*.png`, from `scripts/screenshot.mjs`, are
taken on the wall clock at device scale 2: their frames depend on timing, so they are not used here.)
