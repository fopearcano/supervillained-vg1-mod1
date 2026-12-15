# Phase 16: Tools on Godot data

**Goal.** The project's tools write what Godot reads and stop depending on the TypeScript game: the city and Venice
planners and writers, the Tiled export and import, the floor-design carrier, the art importer and its self-test, the
brief's overviews and the ChatGPT kit. From the end of this phase `godot/data/` is the source of the maps, plans,
catalogue and the brief's strips, and no tool or tool test imports `src/` (phase 18 deletes it). The TS game then
receives no map or code change; it still shows new art, because the importer keeps writing the art into `public/` until
the art moves in phase 18. The owner's art workflow does not change.

**Needs:** 15. **Size:** tooling (Python and Node), plus one data move in Godot (the building catalogue to JSON) and one
Godot tool (the tables the tools read).

## Inputs

- `scripts/city/{plan,write}.py`, `scripts/city/floor.mjs`, `scripts/venice/{plan,vplan,catalogue,write,lido_trace}.py`,
  `scripts/tiled.mjs` and `scripts/tiled/*`, `scripts/floors.mjs` and `scripts/floors/*`, `scripts/art/*`
  (`import_brief.py`, `check_import.mts`, `stages_json.mts`, `brief_overview.py`, `brief_pages.py`, `chatgpt_kit.py`);
  `docs/CITY.md`, `docs/VENICE.md`, `docs/TILED.md`, `docs/art-brief/level3/README.md` and `IMPORT.md`; the root
  `CLAUDE.md` sections "The big city", "Level 3's stages", "Art from the brief", "Maps edited in Tiled", "A bigger story map";
  the tool tests `tests/{artBrief,floorCarry,tiledImport,tiledPng,tiledRead,tiledZip}.test.ts`, `tests/pngPixels.ts`,
  `tests/fixtures/tiled/`.
- What the tools import from the TS game today (`grep -rnE "from '(\.\./)+src/|runnerImport\(['\"]/src/" scripts tests`):
  `scripts/tiled/maps.ts` (`LEGEND`, `PROP_INFO`, `PROP_SPRITE`, `isGroundWalkable`, `hash2`, `TILE_VARIANTS`,
  `buildingProblems`), `scripts/tiled/import.ts` (`Ground`, `STORY_MAPS`), `scripts/tiled/export.ts` (`STORY_MAPS`,
  `LEVEL_1`, `PROP_SPRITE`), `scripts/floors/carry.ts` (`Ground`), `scripts/floors/main.ts` and `scripts/city/floor.mjs`
  (`runnerImport` of `storyMaps.ts`, `level1.ts`, `level.ts`), `scripts/art/stages_json.mts` (`STORY_MAPS`, `BUILDINGS`,
  `LEGEND`), `tests/artBrief.test.ts` (`EXIT_LANDMARK_FRAME`, `EXIT_LANDMARK_FRAME_NAMES`, `BAND_STRIP_KEYS`, `SPRITES`,
  `terrainArtworkFrames`, `STORY_MAPS`, `BUILDINGS`, `blockFrame`), `tests/floorCarry.test.ts` (`STORY_MAPS`,
  `parseAsciiMap`), `tests/tiledImport.test.ts` (`STORY_MAPS`, `LEVEL_1`). `scripts/tiled.mjs` and `scripts/floors.mjs` load
  their TS through vite's `runnerImport`; `scripts/tiled/source.ts` uses vite's `parseSync`.

## Outputs

| Path | What |
|---|---|
| `godot/data/buildings.json` | the building catalogue (`CITY_KINDS`, `VENICE_KINDS`: footprint, height, zone, water, shape) moved out of `buildings.gd`, which now loads it; one source for the game, `scripts/city/plan.py`, `scripts/venice/catalogue.py` and `docs/art-brief/level3/catalogue.json`'s check (behaviour unchanged: the building tests stay green) |
| `godot/tools/export_tools_data.gd` + `godot/data/tools.json` | the tables the tools read, written by the Godot game itself (one source): the tile legend, `PROP_INFO`, `PROP_SPRITE`, the walkable grounds, `TILE_VARIANTS`, `BAND_STRIP_KEYS`, the exit landmarks' frame names, the terrain artwork frames per zone; `npm run godot:tools-data` writes it, `--check` (in `verify.sh`) fails when it is stale |
| `scripts/shared/` | the pure TS the tools need once `src/` is gone: `tables.ts` (reads `godot/data/tools.json`, `buildings.json` and `maps/*.json` and exports the same names the tools import today), and copies of the few functions they call (`hash2`, `buildingProblems`, `blockFrame`, `parseAsciiMap`) taken from `src/` with a header naming their origin, each checked by a test against the Godot port's fixtures (`godot/tests/fixtures/`) so the copies cannot drift |
| `scripts/city/plan.py`, `write.py`, `floor.mjs` | the catalogue from `godot/data/buildings.json`; `write.py` writes `godot/data/maps/city.json` and `godot/data/plans/city.json` (rows as the exporter wrote them); the floor designs into both banks' manifests as before; `floor.mjs` without `runnerImport` of `src/` |
| `scripts/venice/catalogue.py`, `write.py` | the same for venice, stMarks and lido (`godot/data/maps/{venice,stMarks,lido}.json`, `godot/data/plans/venice.json`, the floor designs); `vplan.py`'s copy of the legend checked against `godot/data/tools.json` |
| `scripts/tiled/*` | `maps.ts`, `export.ts` and `import.ts` read and write `godot/data/maps/*.json` and import their tables from `scripts/shared/`; `source.ts` (TS source surgery) removed; the pure modules unchanged; `scripts/tiled.mjs` keeps vite's `runnerImport` for its own TS |
| `scripts/floors/*`, `scripts/floors.mjs` | the maps at a revision read from `godot/data/maps/*.json` (`git show <rev>:godot/data/maps/<key>.json`); `carry.ts` takes `Ground` from `scripts/shared/` |
| `scripts/art/import_brief.py` | writes `godot/data/brief_art.json` (no more `src/core/assets/briefArt.ts`); atlases and manifests as today (still into `public/` until phase 18); `--self-test` runs `godot/tools/check_import.gd` |
| `godot/tools/check_import.gd` | the game's loader (`build.gd`, `environment.gd`, the registry) run headless on a copy made by the importer's self-test, reporting what the TS `check_import.mts` reported |
| `scripts/art/brief_overview.py` | stages read from `godot/data/maps/` (`stages_json.mts` removed) |
| `scripts/art/chatgpt_kit.py` | the `style/` shots taken from Godot (`npm run godot:shot`), `below_hud()` measured on the Godot HUD; `--check` |
| `tests/artBrief.test.ts`, `floorCarry.test.ts`, `tiledImport.test.ts` | their imports from `scripts/shared/` (no `src/`); their checks unchanged |
| `scripts/godot/dump/` | the data exports of maps, plans, catalogue and brief strips retired (their files are the source now); the fixtures stay; `godot:dump:check` checks only fixtures |
| docs | `docs/CITY.md`, `VENICE.md`, `TILED.md`, the art brief's README and `IMPORT.md`, the root `CLAUDE.md` "Common changes" entries for maps and art: the tools write Godot data; the TS game gets no map or code change (new art still reaches `public/` until phase 18) |

## Steps

**A. The catalogue and the tables as data** (`godot/data/buildings.json`, `buildings.gd` loading it; `export_tools_data.gd`
and `tools.json`; `scripts/shared/` with its tests).

**B. Planners and writers.** City, then Venice. Each: run the planner into a scratch folder and the writer in check mode:
the Godot data it would write equals what is committed (a no-op on today's plans).

**C. Tiled and floors.** Repoint the imports, then export, then import the export unchanged: no difference in
`godot/data/maps/` or the banks' floor designs; the tool tests pass.

**D. The art importer.** `--self-test` with the Godot loader; a dry run of the last real delivery (`zips/`) reports what
it reported before; the kit and its `--check`; the overviews and `artBrief.test.ts` (repointed).

**E. Freeze.** Write in `STATUS.md` and the root `CLAUDE.md`: the TS game no longer receives map or code changes (new art
still lands in `public/`, which both games read until phase 18); `STATUS.md`, "TS changes", is closed for code.

**F. End.** `COMMON.md`, "End" (the TS tool tests with `npm test`; `npm run build` still passes on the frozen TS).

## Tests of this phase

These are tests of the tools, not of the game: they stay TypeScript (Vitest, `npm test`) and follow the tools to
the Godot data. `ownerRules` checks the frozen TS game and goes with it in phase 18.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/artBrief.test.ts` | 292 | `tests/artBrief.test.ts (retargeted)` | stays a TS/Python data test, retargeted to Godot data |
| `tests/floorCarry.test.ts` | 93 | `-` | tool test, stays TS (retargeted) |
| `tests/ownerRules.test.ts` | 71 | `- (see test_conventions.gd)` | checks the TS game's PIXI rules: kept while the TS game exists, removed in 18; its Godot counterpart is test_conventions.gd (01) |
| `tests/tiledImport.test.ts` | 682 | `-` | tool test, stays TS (retargeted to map JSON) |
| `tests/tiledPng.test.ts` | 611 | `-` | tool test, stays TS |
| `tests/tiledRead.test.ts` | 510 | `-` | tool test, stays TS |
| `tests/tiledZip.test.ts` | 569 | `-` | tool test, stays TS |

## Acceptance checks

| Command | Must give |
|---|---|
| `python3 -I scripts/city/plan.py build/city && python3 -I scripts/city/write.py build/city --check` | no difference |
| `python3 -I scripts/venice/plan.py build/venice && python3 -I scripts/venice/write.py build/venice --check` | no difference |
| `npm run tiled:export` then `npm run tiled:import -- tiled-export --dry-run` | "no change" |
| `npm run floors` | no change |
| `python3 -I scripts/art/import_brief.py --self-test` | passes with the Godot loader |
| `python3 -I scripts/art/import_brief.py zips/<the last delivery>.zip --root build/import-copy --dry-run` | the same report as before the change |
| `python3 -I scripts/art/chatgpt_kit.py --check`, `python3 -I scripts/art/brief_overview.py` + `npm test` | pass |
| `grep -rnE "from '(\.\./)+src/\|runnerImport\(['\"]/src/" scripts --include=*.ts --include=*.mts --include=*.mjs \| grep -v '^scripts/godot/'` and the same over `tests/{artBrief,floorCarry,tiledImport,tiledPng,tiledRead,tiledZip}.test.ts` | nothing (the `scripts/godot/` dump, bake and trace tools read the TS on purpose and go in phase 18) |
| `npm run godot:tools-data -- --check`, `npm run godot:verify`, `npm run godot:smoke -- 3.1 3.2 3.3 3.4 7.1 7.4 7.5 7.8 7.9` | pass |

## Send the owner

- No APK. A short report: the art workflow is the same for him (upload the zips to `godot-port`, ask a session to import
  them); what changed under the hood; that the old TS game is now frozen except for the art it shares until the
  switch-over.
- The next prompt: phase 17.
