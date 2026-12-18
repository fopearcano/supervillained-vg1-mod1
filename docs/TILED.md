# Editing the maps in Tiled

Every map of the game can be edited in [Tiled](https://www.mapeditor.org/) (1.8 or later) and
brought back: `npm run tiled:export` makes the package, someone edits it in Tiled, and
`npm run tiled:import` writes the edits into the game's data: the maps of the Godot game
(`godot/data/maps/<key>.json`, the Green Zone's in `godot/data/levels/level1.json` and
`godot/data/maps/greenzone.json`) and the floor designs of both art banks' manifests. The tools are in
`scripts/tiled/` (development only, nothing ships in the game).

The floor designs go into the two art banks' manifests, `godot/art/environment-ink/manifest.json` and
`godot/art/environment-ink-vibrant/manifest.json`. The tables the tools need (the legend, the props, the walkable
grounds, the tile variants, the building catalogue) come from the game's data (`godot/data/tools.json`, written by
the game with `npm run tools-data`, and `godot/data/buildings.json`) through `scripts/shared/`
(`docs/godot-port/reference/phase16-design-note.md`).

## The package (`npm run tiled:export`)

```bash
npm run tiled:export                       # -> tiled-export/supervillained-maps/ and tiled-export/supervillained-maps.zip
npm run tiled:export -- --dir <folder> --zip <file>
```

- `maps/level-N/<map>.tmj`: each map by the first level that stages it (`maps/unused/` for the
  four maps no scene stages; the Green Zone is `maps/level-1/greenZone.tmj`). Isometric, 32 x 16
  tiles: the game's own projection (`sx = (gx - gy) * 16`, `sy = (gx + gy) * 8`; Tiled's column
  is gx, its row gy).
- Layers: `ground`, one `floor art (level N)` per level that stages the map (the floor designs of
  the art manifests; only the first visible), `props` (the map's props, and the wall blocks and
  forest trees the world adds by itself, marked `auto` and ignored on import), `markers` (S, E,
  0-9). A map a later level draws with other art (`study` and `neighborhood`, paler in level 8) also
  has a hidden group `level N art (preview)`: the ground and props again in that level's art, locked
  and never imported (`preview` property), around that level's own floor-art layer.
- `tilesets/<zone>/{ground,props,floor}.tsj` and `.png`: the delivered environment atlases
  (`godot/art/environment-ink/`) laid out one frame per cell, each frame's anchor at the same point of
  its cell and the tileset's offset putting it where the game draws it (a tile's top corner for
  ground and floor art, its centre for props). The columns are picked so the frames fill whole rows
  where they can (`sheetColumns`); Tiled makes a tile of every cell, so the cells left after the last
  frame are drawn crossed out and declared (`padding`), and the importer names one painted by mistake. `tilesets-vibrant/`: the same for the vibrant bank
  (`godot/art/environment-ink-vibrant/`), same tiles in the same order. `tilesets/markers.tsj`: the
  markers, drawn by the exporter.
- What the tiles mean is in their properties (`ground`, `prop`, `marker`, `auto`, `frame`), not in
  their order or layer: the importer reads tiles by property.
- The buildings bigger than a tile (`StoryMap.buildings`: the big city's, and level 3's on `venice`,
  `stMarks` and `lido`) are not in the package: their footprints show as wall (a ship's as water),
  with the wall blocks marked `auto` on them. An import keeps the buildings list as it is and
  refuses a map whose footprints no longer match it, naming the building.
- **Four stages are written by a script, not edited here**: `city` (`scripts/city/`, docs/CITY.md)
  and level 3's `venice`, `stMarks` and `lido` (`scripts/venice/`, docs/VENICE.md). Their rows,
  buildings, places and both banks' floor designs come from a plan on the real place, and the
  script's next run writes them again. The import refuses an edit of their rows (`GENERATED_STAGES`
  in `scripts/tiled/maps.ts`): change the plan instead. Their floor art painted here is not refused,
  but it lasts only until the script writes the floor designs again (level 3's after every art
  delivery with new floor frames, by the art importer).
- The ground shows the frame the renderer picks (variant by `hash2`, a path's edges from its
  neighbours, the first frame of tall grass, water and deep water's loops), so the export looks
  like the game (checked with Tiled's `tmxrasterizer`).
- `supervillained-export.json`: what was exported (each map's rows, where its rows live (`source`: the
  data file and the keys down to its rows, `{ "file": "godot/data/maps/study.json", "path": ["rows"] }`;
  the Green Zone's with its `copies`), levels, scenes, floor designs; each tileset's cells and a hash of
  each tile's pixels). The importer compares with it. Each map's `source` property in Tiled names the same
  data file. A map's `kind` is `errand` for the stages the TypeScript game kept in its errands' files (their
  data file's own `source` names `src/content/maps/errands/levelN.ts`, the file it was exported from, and a tool
  that rewrites a data file keeps it), `story` for the others, `greenzone` for the Green Zone.
- The levels and scenes that stage each map (the package's folders, the map properties, the README's
  table, the report's checks) are read from the game's chapter scripts
  (`godot/src/content/campaign/chapters/chN.gd`: `S.stage("key")`, `ctx.set_stage("key")`, `"stage":
  "key"`, each in the script of the sub-level `CampaignTypes.SubLevelDef.new("N.M", ..., ChN.script_N_M)`
  names; `scripts/tiled/chapters.ts`).
- `README.md`: the guide for the person editing (generated with the maps table).

The data files hold every map's final rows (the TypeScript game's generated ones, `structureStoryRows` and the
Green Zone's `buildGreenZoneRows`, were written out when the maps were exported to Godot): what is
exported is what the game plays. A package made before phase 16 of the port (its `source` naming the TypeScript
game's files) still imports: the rows go into the data files, and the report says where they are now.

## Bringing the edits back (`npm run tiled:import`)

```bash
npm run tiled:import -- <edited zip or folder> --dry-run   # the report only
npm run tiled:import -- <edited zip or folder>             # writes the changes
```

It reads every map of the package (`.tmj`, or `.tmx` saved under the same name) by its tiles'
properties, on whatever tile layer they are. A hidden layer counts only when no layer that is shown
holds that kind of tile (a hidden backup copy cannot undo the copy being edited; a layer hidden by
mistake keeps its props), floor-art layers aside (the export hides them). Tile objects (Insert Tile)
are refused; other objects, image layers, layer offsets and `auto` tiles off a wall or forest are
reported. Then:

- **rows**: a changed map's cells become ASCII rows (`scripts/tiled/maps.ts`, the legend of
  `godot/data/tools.json`) written whole into its data file, `godot/data/maps/<key>.json` (the story's
  and the errands' stages alike): its `rows`, and its `width`, `height` and `checksum` following them
  (`mapFileValue` of `scripts/shared/godotData.ts`); the rest of the file (`source`, `theme`, `base`,
  `apron`, `buildings`) and every other map's file stay byte for byte as they were (the data format:
  `docs/godot-port/reference/phase16-design-note.md`), and the file is read back to check. **The Green
  Zone** (1.0) is played from `LEVEL_1.source.rows` of `godot/data/levels/level1.json` (Godot's
  `Levels.LEVEL_1`, `Level.load_level`); the same file's `buildGreenZoneRows` (what the TypeScript game's generator made,
  read by the topology test) and `godot/data/maps/greenzone.json`'s rows (DEBUG > STAGES' Green Zone, with
  its width, height and checksum) hold the same rows, and `test_level.gd` checks the three are one: an
  edit is written into all three (`GREEN_ZONE_SOURCE` in `scripts/tiled/export.ts`), and the export
  refuses a repository where they differ. Where a map's rows live comes from the repository (the
  exporter's `inventory`), never from the package's manifest, and only the maps' data files and the two
  art manifests are ever written. A prop or a marker stands on its own ground (the rows have one symbol
  per tile): what differs is reported; after a resize the changes are counted at the shift Tiled's Resize
  Map applied (`resizeShift`);
- **checks**: one start; an exit where the map had one, still reachable from the start (the Green
  Zone's walk and 8.x's `reach: 'E'` end there); every marker it had (the scripts read them); no new
  duplicate marker; known tiles only; numbered markers the start could reach still reachable (a
  warning); a size change (a warning: scripts give some positions in tiles);
- **floor designs**: a deleted floor-art layer leaves its design as it was (erasing its tiles
  removes it); each `floor art (level N)` layer that changed becomes the `N:<map>` design in
  both manifests, spliced into the text (the rest of each file as it was, CRLF kept), floor art on
  grounds that show none left out, edges fixed by the delivered designs' rule (an edge where the
  neighbour has another material or none) when the zone has that frame. Art of another zone than
  the level's is refused (the game would drop the whole design);
- **conflicts**: an edit (rows or floor art) over a map or design that changed in the repository
  since the export is refused, and so is a resize over a design made after the export (`--force`
  overwrites, or removes that design); a map the game no longer has is skipped, or refused if edited;
- **art**: tiles repainted in a tileset PNG are found by their hash, cut back to their frame's size
  at its anchor and staged in `tiled-import/art/<bank>/<zone>/<frame>.png` for delivery by hand
  (ASSETS.md); each tileset is found by its own `bank`, `environment` and `kind` properties, so a
  package sent back with `tilesets` and `tilesets-vibrant` still swapped (the README's vibrant
  preview) reads each bank as its own; a tileset whose image changed size is not read;
- **new maps**: a `.tmj`/`.tmx` the export did not make is read and written to
  `tiled-import/new-maps.json` (staging it needs a scene: by hand).

With any error nothing is written. Each run first clears what an earlier one staged in its output
folder. The report (`tiled-import/REPORT.md`) lists each changed map, each map with a warning
(cells, props, moved markers, the new rows), each floor design, the art, and the checks to run: `npm test` and
`npm run test:tools`, `npm run smoke -- <the map's scenes>`, `npm run playtest -- --from N.1 --to N.K` for the
levels touched (action time), the Green Zone's own checks if it changed (`npm run smoke -- walk`, `npm run smoke --
--edition=greenzone`), `npm run screens -- <the scenes' scenarios>` and a look at the maps. Saves hold no map
coordinates: a map edit needs no save migration.

An edited Green Zone (1.0) is the owner's change (CLAUDE.md: it is not changed otherwise); its
balance tests walk `GREEN_ZONE_ROAD` (`godot/data/levels/level1.json`), which may need updating with it.

## The floor designs of a bigger map (`npm run floors`)

`npm run floors -- [--base <git rev>] [--write]` (`scripts/floors/`) carries both banks' floor designs
from the maps as they were at `--base` (default `HEAD`: the text of `godot/data/themes.json`,
`maps/<key>.json` and `levels/level1.json` at that revision, `git show <rev>:<file>`) to the maps of the
working tree's `godot/data/`; a design whose map did not change comes out byte for byte ("every design
matches its map"). Run it after resizing or repainting a map's data file by hand, before committing it.

## Tests

`npm run test:tools` runs them: `tests/tiledImport.test.ts` (export, a round trip that changes nothing, edits of each kind written into
the data files, the maps read from and written into a root of its own, the refusals, the chapters' stages
in every form the Godot scripts write them), `tests/tiledPng.test.ts`, `tests/tiledZip.test.ts`,
`tests/tiledRead.test.ts` (the PNG, ZIP and Tiled readers, with fixtures saved by Tiled in
`tests/fixtures/tiled/`), `tests/floorCarry.test.ts` (the floor designs carried over, every delivered
design against its map's data, `npm run floors` in a repository of its own with a map made bigger at a
later commit).
