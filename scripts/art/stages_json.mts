/**
 * The game's stages as JSON (development only; scripts/art/brief_overview.py runs it):
 * `npx tsx scripts/art/stages_json.mts venice stMarks lido` prints the legend (src/systems/world/
 * tiles.ts), the building catalogue (footprints and heights, src/systems/world/buildings.ts) and
 * each named stage of STORY_MAPS as the game has it: rows, base, theme and buildings.
 */
import { STORY_MAPS } from '../../src/content/maps/storyMaps';
import { BUILDINGS } from '../../src/systems/world/buildings';
import { LEGEND } from '../../src/systems/world/tiles';

const maps = STORY_MAPS as Readonly<Record<string, unknown>>;
const keys = process.argv.slice(2);
const missing = keys.filter((k) => !(k in maps));
if (missing.length) {
  console.error(`stages_json: no stage ${missing.join(', ')} in STORY_MAPS`);
  process.exit(1);
}
console.log(JSON.stringify({ legend: LEGEND, buildings: BUILDINGS, maps: Object.fromEntries(keys.map((k) => [k, maps[k]])) }));
