# Editing the maps in Tiled

Every map of the game can be edited in [Tiled](https://www.mapeditor.org/) (1.8 or later) and
brought back: `npm run tiled:export` makes the package, someone edits it in Tiled, and
`npm run tiled:import` writes the edits into the game's sources. The tools are in `scripts/tiled/`
(development only, nothing ships in the game).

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
  (`public/environment-ink/`) laid out one frame per cell, each frame's anchor at the same point of
  its cell and the tileset's offset putting it where the game draws it (a tile's top corner for
  ground and floor art, its centre for props). The columns are picked so the frames fill whole rows
  where they can (`sheetColumns`); Tiled makes a tile of every cell, so the cells left after the last
  frame are drawn crossed out and declared (`padding`), and the importer names one painted by mistake. `tilesets-vibrant/`: the same for the vibrant bank
  (`public/environment-ink-vibrant/`), same tiles in the same order. `tilesets/markers.tsj`: the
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
- `supervillained-export.json`: what was exported (each map's rows, source, levels, scenes, floor
  designs; each tileset's cells and a hash of each tile's pixels). The importer compares with it.
- `README.md`: the guide for the person editing (generated with the maps table).

Maps whose rows are generated (`structureStoryRows`, the Green Zone's `buildGreenZoneRows`) are
exported as the game sees them.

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
  `src/systems/world/tiles.ts`) written into its source (`STORY_MAPS` in
  `src/content/maps/storyMaps.ts`, `LEVELn_ERRAND_MAPS` in `src/content/maps/errands/levelN.ts`,
  `LEVEL_1.source` in `src/content/levels/level1.ts`), replacing the `rows` value whole (a generated
  map becomes a literal), found with Vite's TypeScript parser and read back to check. Where a map's
  rows live comes from the repository (the exporter's `inventory`), never from the package's
  manifest, and only the map sources and the two art manifests are ever written. A prop or a
  marker stands on its own ground (the rows have one symbol per tile): what differs is reported;
  after a resize the changes are counted at the shift Tiled's Resize Map applied (`resizeShift`);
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
(cells, props, moved markers, the new rows), each floor design, the art, and the checks to run:
`npm run build`, `npm test`, `npm run smoke -- <the map's scenes>`, `npm run playtest` for the
levels touched (action time), the Green Zone's own checks if it changed. Saves hold no map
coordinates: a map edit needs no save migration.

An edited Green Zone (1.0) is the owner's change (CLAUDE.md: it is not changed otherwise); its
balance tests walk `GREEN_ZONE_ROAD` (level1.ts), which may need updating with it.

## Tests

`tests/tiledImport.test.ts` (export, a round trip that changes nothing, edits of each kind, the
refusals), `tests/tiledPng.test.ts`, `tests/tiledZip.test.ts`, `tests/tiledRead.test.ts` (the
PNG, ZIP and Tiled readers, with fixtures saved by Tiled in `tests/fixtures/tiled/`).
