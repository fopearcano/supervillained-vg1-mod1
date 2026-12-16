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

Then: `npm run godot:screens -- sprites-zampano sprites-cast sprites-doge sprites-bagnaskiz` and
`npm run godot:compare -- sprites-zampano sprites-cast sprites-doge sprites-bagnaskiz` (sheets in `../compare/`).
Take them again when the art or the viewer changes. (`docs/screens/sprites-*.png`, from `scripts/screenshot.mjs`, are
taken on the wall clock at device scale 2: their frames depend on timing, so they are not used here.)
