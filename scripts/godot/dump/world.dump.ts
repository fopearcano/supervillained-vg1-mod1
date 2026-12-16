/**
 * The world's fixtures (godot/src/systems/world/tiles.gd, level.gd, map.gd; godot/tests/unit/test_level.gd), computed
 * in the harness's Chromium with src/systems/world/level.ts and map.ts over the booted game's maps.
 * - `parsed_maps`: every map godot/data/maps/ holds (`data.dump.ts`: each stage of STORY_MAPS, then `greenzone`), parsed
 *   as the TS parses it (a story stage: `parseAsciiMap(rows, { base, requireExit: false })`, story/engine/stage.ts; the
 *   Green Zone: `loadLevel(LEVEL_1)`, the parser's defaults), one case to a map: { key, base, requireExit, width,
 *   height, ground: the FNV-1a of the ground bytes, counts: how many tiles of each Ground (0..13), props: [[kind, i, j]],
 *   markers: [[digit, i, j]] in the object's order, start: [i, j], exit: [i, j] }, and the GameMap made of it:
 *   { playableCount, cleanCount, exitDistance: the FNV-1a of its Int32Array's bytes (little-endian), startDistance:
 *   exitDistance at the start tile, reachable: the tiles with a distance }.
 * - `parse_cases`: parseAsciiMap over small maps, good and bad: { rows, opts, error: the LevelFormatError's message or
 *   null, out: the parsed map as above (ground as its bytes, no hash) or null }.
 */
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { LevelFormatError, loadLevel, parseAsciiMap, type LevelData, type ParseOptions } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { fixture, fnv1a, type Fixture } from './_lib';

const AREA = 'world';
const SOURCE = 'src/systems/world/level.ts, src/systems/world/map.ts';

type Parsed = Omit<LevelData, 'def'>;

function shape(level: Parsed, groundBytes: boolean): Record<string, unknown> {
  const counts = new Array<number>(14).fill(0);
  for (const g of level.ground) counts[g]!++;
  return {
    width: level.width,
    height: level.height,
    ground: groundBytes ? Array.from(level.ground) : fnv1a(level.ground),
    counts,
    props: level.props.map((p) => [p.kind, p.i, p.j]),
    markers: Object.entries(level.markers).map(([k, m]) => [k, m.i, m.j]),
    start: [level.start.i, level.start.j],
    exit: [level.exit.i, level.exit.j],
  };
}

function mapShape(level: Parsed): Record<string, unknown> {
  const map = new GameMap(level);
  const d = map.exitDistance;
  return {
    playableCount: map.playableCount,
    cleanCount: map.cleanCount,
    exitDistance: fnv1a(new Uint8Array(d.buffer, d.byteOffset, d.byteLength)),
    startDistance: d[map.index(level.start.i, level.start.j)]!,
    reachable: d.filter((x) => x >= 0).length,
  };
}

function parsedMaps(): Fixture {
  const cases: unknown[] = [];
  for (const [key, def] of Object.entries(STORY_MAPS as Record<string, StoryMap>)) {
    const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
    cases.push({ key, base: def.base, requireExit: false, ...shape(level, false), map: mapShape(level) });
  }
  const level = loadLevel(LEVEL_1);
  cases.push({ key: 'greenzone', base: '.', requireExit: true, ...shape(level, false), map: mapShape(level) });
  return fixture(AREA, 'parsed_maps', SOURCE, cases);
}

const TINY = ['#####', '#S.T#', '#=B,#', '#W.E#', '#####'];

const PARSE_CASES: ReadonlyArray<[readonly string[], ParseOptions | undefined]> = [
  // tests/level.test.ts's own.
  [TINY, undefined],
  [['S?E'], undefined],
  [['...E'], undefined],
  [['S..'], { requireExit: false }],
  [['S..'], undefined],
  [['SSE'], undefined],
  [['S.E', '.'], undefined],
  // Every error, and the first one met in row order.
  [['SEE'], undefined],
  [[], undefined],
  [[], { base: 'S' }],
  [['S.E'], { base: 'S' }],
  [['S.E'], { base: 'P' }],
  [['S.E'], { base: '?' }],
  [['S.E'], { base: '' }],
  [['S.E'], { base: '..' }],
  [['S.E', 'a..'], undefined],
  [['SS?', 'E..'], undefined],
  [['S?S', 'E..'], undefined],
  [['..', '..'], { requireExit: false }],
  [['E..', '...'], { requireExit: false }],
  [['S.E\t'], undefined],
  [['S.é'], undefined],
  // Bases, markers (the later digit wins; the object lists them in ascending order), props on the base, padding.
  [['S1F2', '3-%E'], { base: '-' }],
  [['9S5', '1E0', '5..'], undefined],
  [['G~~~', ':S:E', 'CDKHNRUXYAMOVQJZLP'], { base: ':' }],
  [['', 'SE', '   ', '_:-*~%^+.=,TBWF#'], { base: '_' }],
  [['S', '..........E'], { base: '+', requireExit: true }],
  [['S.E', '0123456789'], { base: '*' }],
  [['SE'], { base: '#' }],
  [['SE'], { base: ' ' }],
];

function parseCases(): Fixture {
  const cases = PARSE_CASES.map(([rows, opts]) => {
    let error: string | null = null;
    let out: Record<string, unknown> | null = null;
    try {
      out = shape(parseAsciiMap(rows, opts), true);
    } catch (e) {
      if (!(e instanceof LevelFormatError)) throw e;
      error = e.message;
    }
    return { rows, opts: opts ?? null, error, out };
  });
  return fixture(AREA, 'parse_cases', 'src/systems/world/level.ts', cases);
}

export function dump(): Fixture[] {
  return [parsedMaps(), parseCases()];
}
