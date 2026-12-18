# Phase 16 design note: the tools on Godot data

The shared decisions of phase 16 (docs/godot-port/phases/16-tools.md), fixed before the tools are retargeted, so the
packages (the city and Venice writers; Tiled and floors; the art importer, its self-test, the overviews and the kit)
agree. Read with the phase file, `scripts/shared/godotData.ts` and `scripts/shared/tables.ts`.

## 1. The data files are the source

From this phase the files under `godot/data/` are the source of what they hold; no tool reads or writes the TS game's
sources (`src/`), and the TS game receives no map or code change (it still shows new art: the importer keeps writing
the art and the banks' manifests into `public/`, which both games read until phase 18 moves the art).

| File | Written by (from phase 16) |
|---|---|
| `godot/data/maps/<key>.json` | `scripts/city/write.py` (city), `scripts/venice/write.py` (venice, stMarks, lido), `npm run tiled:import` (any other map, the Green Zone included), by hand |
| `godot/data/plans/city.json`, `plans/venice.json` | the two plan writers |
| `godot/data/levels/level1.json` | `npm run tiled:import` (the Green Zone's rows), by hand |
| `godot/data/buildings.json` | by hand (the building catalogue; moved out of `buildings.gd` in this phase) |
| `godot/data/brief_art.json` | `scripts/art/import_brief.py` |
| `godot/data/tools.json`, `godot/data/edition/<bank>.json` | the Godot game: `npm run godot:tools-data` (`godot/tools/export_tools_data.gd`) |
| `godot/data/themes.json`, `manifest.json`, `green_zone_edition.json` | by hand |

The `data` area of `npm run godot:dump` is retired (scripts/godot/dump/data.dump.ts removed, run.mjs neither writes
nor polices `godot/data/`): `godot:dump:check` checks the fixtures only. The fixtures stay as the TS recorded them.

## 2. The format (unchanged)

A data file is what the export wrote (run.mjs's `serializeData`, _lib.ts's `dataFile`): one JSON object
`{"source": ..., ...value}`, one top-level key to a line, a table whose JSON is longer than 100 characters one entry to
a line; a safe integer as a JSON number, every other double (a fraction, -0, NaN, an infinity, an integer past 2^53) as
`"d:<16 hex digits>"`, its IEEE-754 bits (NaN canonical); strings as `JSON.stringify` writes them; an object's keys in
JavaScript's order. The codecs: `scripts/shared/godotData.ts` (TS: `readData`, `readDataText`, `encData`,
`serializeData`, `dataText`, `writeData`, `mapFileValue`, `rowsChecksum`, `REPO_ROOT`) and `scripts/shared/godot_data.py`
(Python: `read`, `encode`, `serialize`, `text_of`, `write(name, source, value, root, check)`, `map_value`,
`rows_checksum`). Both round-trip all 44 committed data files byte for byte (checked when they were written).

- **`source`**: where the data came from (the TS file it was exported from) or the tool that writes it; a tool that
  rewrites a file keeps the `source` it has (`dataText` / `text_of` do this), a new file gets the writer's own path.
  So a writer run on unchanged input changes no byte, and the "no difference" checks are byte comparisons.
- **A map file** (`maps/<key>.json`): the StoryMap's own fields in the TS literal's order (`theme`, `base`, `apron` if
  any, `rows`, `buildings` if any; the Green Zone: `level`, `theme`, `base`, `rows`), then `width` (the longest row),
  `height` (the rows) and `checksum` (FNV-1a, 32 bits, of the UTF-8 rows joined with "\n"): `mapFileValue` /
  `map_value` add the last three. Rows are the final rows (the TS's `structureStoryRows` already applied). The order of
  the stages is `themes.json`'s `STORY_MAP_KEYS`.
- **A number a plan writer computes** goes in as the TS literal the old writer printed would have read: Venice's places
  rounded to 3 decimals (`round(v, 3)`), an integer-valued float as an int (the old `num()` printed `12`, not `12.0`).

## 3. The tables the tools read

`scripts/shared/tables.ts` exports the names the tools imported from `src/`, read once from Godot data:
`Ground`, `LEGEND`, `PROP_INFO`, `PROP_SPRITE`, `isGroundWalkable`, `TILE_VARIANTS`, `BAND_STRIP_KEYS`,
`EXIT_LANDMARK_FRAME`, `EXIT_LANDMARK_FRAME_NAMES`, `terrainArtworkFrames` (tools.json); `CITY_KINDS`, `VENICE_KINDS`,
`BUILDINGS` (buildings.json); `SPRITES` (manifest.json); `STORY_MAPS` and `LEVEL_1`, and `storyMaps(root, readFile)`,
`level1(root, readFile)` for another root (a copy, a `--root`) or another revision (`readFile(rel)` gives the text of
`<rel>` at that revision: `git show <rev>:<rel>`). Its types: `StoryMap`, `MapKey` (a string), `PropKind`,
`LegendEntry`, `PropInfo`, `BuildingDef`, `BuildingPlacement`, `BuildingKind` (a string), `SpriteDef`, `TerrainFrame`,
`GreenZoneLevel`.

The copies, each with a header naming its origin and checked by `tests/sharedTables.test.ts` against the fixtures the
TS recorded (`godot/tests/fixtures/`): `scripts/shared/rng.ts` (`hash2`), `scripts/shared/buildings.ts`
(`buildingFrame`, `blockFrame`, `isBuildingKind`, `footprintTiles`, `buildingProblems`; it re-exports the catalogue and
its types), `scripts/shared/level.ts` (`parseAsciiMap`, `LevelFormatError`, `groundAt`, `LevelData`, `ParseOptions`,
`PropPlacement`). Python reads the JSON directly (`godot_data.read('tools')`, `read('buildings')`, `read('maps/<key>')`).

`godot/data/tools.json` (written by `godot/tools/export_tools_data.gd` from the Godot game's own tables, one source;
`npm run godot:tools-data`, `-- --check` in verify.sh): `Ground` (the TS names), `LEGEND` (`{ground, prop?, marker?}`,
`ground` a number or "base"), `PROP_INFO`, `PROP_SPRITE`, `WALKABLE_GROUNDS` (ascending), `TILE_VARIANTS`,
`BAND_STRIP_KEYS`, `EXIT_LANDMARK_FRAME` (`{w, h, anchorX, anchorY}`), `EXIT_LANDMARK_FRAME_NAMES`,
`TERRAIN_ARTWORK_FRAMES` (the TS's `terrainArtworkFrames`: one table, the same for every zone). The same tool writes
the Green Zone edition's cut bank manifests (`godot/data/edition/<bank>.json`, which the export wrote until now: they
follow the banks' manifests an art delivery changes) with `GreenZoneEdition.edition_bank` over the repository's
`public/<bank>/manifest.json`. After an art delivery: `npm run godot:tools-data`, then `npm run godot:prepare`.

## 4. The building catalogue

`godot/data/buildings.json`: `CITY_KINDS` and `VENICE_KINDS`, each kind `{a, b, height, landmark?, zone, water?}` in
the TS's key order and the TS's kind order (`landmark` and `water` left out when absent, as the TS's objects). The
TS's BuildingDef has no `shape`: how a kind that is not a box stands (`pole`, `round`) is the brief's
(`docs/art-brief/level3/catalogue.json`, the importer's), not the game's. `buildings.gd` builds `CITY_KINDS`,
`VENICE_KINDS` and `BUILDINGS` from it at load (the same BuildingDefs, the same order; `CITY_ZONE` and `VENICE_ZONE` stay
constants). `scripts/city/plan.py` reads `CITY_KINDS` from it (the regex on buildings.ts is gone: it no longer matched
since `BUILDINGS` became `{ ...CITY_KINDS, ...VENICE_KINDS }`, so the planner stopped at its first check),
`scripts/venice/catalogue.py`'s `check_names()` the city's keys, `tests/artBrief.test.ts` the zone's kinds.

## 5. The brief's strips

`scripts/art/import_brief.py` writes `godot/data/brief_art.json` (`{"source": ..., "BRIEF_STRIPS": {key: file}}`, keys
in the order the importer keeps today) where it wrote `src/core/assets/briefArt.ts`; the atlases, the strips' PNGs
and the banks' manifests still go into `public/`. The Godot game applies the strips at load, as the TS's `brief()`
did when the module loaded (`Manifest.SPRITES[key].file = BRIEF_STRIPS[key]` for the keys the TS wraps in `brief()`,
`Manifest.BRIEF_KEYS`): a strip delivered after phase 16 reaches the Godot game with no export (today's files give the
same SPRITES: the two strips listed already have their `file` in manifest.json).

## 6. What each tool keeps

- Its command line, flags, reports and messages, but for the paths it names (`godot/data/...` for the sources).
- Its checks (a tool that refused a broken map still refuses it; the Tiled import still refuses an edit of a stage a
  planner writes: `GENERATED_STAGES`).
- The TS tool tests (`npm test`): their checks unchanged, their imports from `scripts/shared/` and their reads of the
  map JSON; a check that read a TS source now reads the data file that took its place.
- The chapters a report names (the Tiled import's "which scenes stage this map", each level's last sub-level): read
  from the Godot chapters (`godot/src/content/campaign/chapters/chN.gd`: `S.stage("key")`, `set_stage("key")`,
  `"stage": "key"`, the sub-level ids of `CampaignTypes.SubLevelDef.new("N.M", ...)`), not from `src/`.

## 7. Checks

`grep -rnE "from '(\.\./)+src/|runnerImport\(['\"]/src/" scripts --include=*.ts --include=*.mts --include=*.mjs | grep -v
'^scripts/godot/'` and the same over `tests/{artBrief,floorCarry,tiledImport,tiledPng,tiledRead,tiledZip}.test.ts`
give nothing; Python tools read no `src/` path either (`grep -n "src/" scripts/city scripts/venice scripts/art` shows
only comments naming history). Every tool's no-op run is a byte-identical no-op (the phase file's acceptance checks).
