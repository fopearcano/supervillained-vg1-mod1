/**
 * The apron's fixtures (godot/src/systems/world/apron.gd; godot/tests/unit/test_apron.gd), computed in the harness's
 * Chromium with src/systems/world/apron.ts (and hash2, src/core/util/rng.ts) over three of the game's maps: LEVEL_1
 * (`loadLevel`), the story stages `city` and `venice` (`parseAsciiMap(rows, { base, requireExit: false })`, as
 * story/engine/stage.ts parses them). Integer maths and hash2 only: every result is compared exactly.
 * - `ring`: per map, each fill in turn: the stage's own (what World is given: the Green Zone's default forest; a story
 *   stage's `apronFill(def.apron ?? APRON_BY_THEME[def.theme])`, stage.ts: a solid ground of the legend, forest
 *   otherwise), then forest, wall and deep water (the own one not twice). Over the 12-tile ring round the map (j from
 *   -12 to height + 11, i from -12 to width + 11, the map's own tiles left out, row by row), with the GameMap as the
 *   ApronMap the renderer passes: `ground` apronGround(m, i, j, fill) as the character 'a' + ground; `decor` (forest on,
 *   the renderer's groundAt: the map's ground inside it, apronGround outside), `bare` (forest off, the same groundAt),
 *   `loose` (forest on, no groundAt): apronDecor over that ground with the map's isWalkable and hash2, as '.' for null
 *   or the key's letter (forestTree t, wallBlock w, galley g), shifted by the variant (t/u, w/x, g/h). For the stage's
 *   own fill the four strings themselves; for the others their FNV-1a (UTF-8) and the count of each character.
 * - `rect`: tilesInRect over 1,000 rectangles made by Rng(7501) (both sides make them; see test_apron.gd): x =
 *   -3000 + next() * 6000, y = -500 + next() * 4000, w = next() * 600, h = next() * 900, each floored when the next()
 *   drawn before it is under 0.5; then pad: k = floor(next() * 3), [0, 32][k] or, for k = 2, next() * 48; below
 *   likewise of [0, 64] and next() * 128. `inputs` the FNV-1a of every input as f64 (x, y, w, h, pad, below); `out`
 *   [i0, i1, j0, j1] per rectangle; `first` the first 10 inputs as bits.
 */
import { APRON_BY_THEME, STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { Rng, hash2 } from '../../../src/core/util/rng';
import { apronDecor, apronGround, tilesInRect, type ApronDecor } from '../../../src/systems/world/apron';
import { loadLevel, parseAsciiMap, type LevelData } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { Ground, LEGEND, isGroundWalkable } from '../../../src/systems/world/tiles';
import { d, fixture, fnv1a, type Fixture } from './_lib';

const AREA = 'apron';
const SOURCE = 'src/systems/world/apron.ts';
const RING = 12;

type Parsed = Omit<LevelData, 'def'>;

/** story/engine/stage.ts apronFill (module-private there): a solid ground of the legend, forest otherwise. */
function apronFill(symbol: string): Ground {
  const g = LEGEND[symbol]?.ground;
  return typeof g === 'number' && !isGroundWalkable(g) && g !== Ground.Void ? g : Ground.Forest;
}

function threeMaps(): Array<[string, Parsed, Ground]> {
  const story = (key: 'city' | 'venice'): [string, Parsed, Ground] => {
    const def: StoryMap = STORY_MAPS[key];
    return [key, parseAsciiMap(def.rows, { base: def.base, requireExit: false }), apronFill(def.apron ?? APRON_BY_THEME[def.theme])];
  };
  return [['greenzone', loadLevel(LEVEL_1), Ground.Forest], story('city'), story('venice')];
}

const LETTER: Record<ApronDecor['key'], number> = { forestTree: 116, wallBlock: 119, galley: 103 };

function decorChar(dec: ApronDecor | null): string {
  return dec ? String.fromCharCode(LETTER[dec.key] + dec.variant) : '.';
}

function counts(s: string): Record<string, number> {
  const out: Record<string, number> = {};
  for (const ch of [...new Set(s)].sort()) out[ch] = 0;
  for (const ch of s) out[ch]!++;
  return out;
}

function ring(): Fixture {
  const cases = threeMaps().map(([key, level, own]) => {
    const m = new GameMap(level);
    const walkable = (i: number, j: number) => m.isWalkable(i, j);
    const fills = [own, ...[Ground.Forest, Ground.Wall, Ground.Deep].filter((g) => g !== own)];
    const runs = fills.map((fill, k) => {
      const groundAt = (i: number, j: number): Ground => (m.inBounds(i, j) ? m.groundAt(i, j) : apronGround(m, i, j, fill));
      let ground = '';
      let decor = '';
      let bare = '';
      let loose = '';
      for (let j = -RING; j < m.height + RING; j++) {
        for (let i = -RING; i < m.width + RING; i++) {
          if (m.inBounds(i, j)) continue;
          const g = apronGround(m, i, j, fill);
          ground += String.fromCharCode(97 + g);
          decor += decorChar(apronDecor(g, i, j, walkable, hash2, true, groundAt));
          bare += decorChar(apronDecor(g, i, j, walkable, hash2, false, groundAt));
          loose += decorChar(apronDecor(g, i, j, walkable, hash2, true));
        }
      }
      const strings = { ground, decor, bare, loose };
      if (k === 0) return { fill, ...strings };
      const enc = new TextEncoder();
      return {
        fill,
        ...Object.fromEntries(Object.entries(strings).map(([name, s]) => [name, { hash: fnv1a(enc.encode(s)), counts: counts(s) }])),
      };
    });
    return { key, width: m.width, height: m.height, runs };
  });
  return fixture(AREA, 'ring', SOURCE, cases);
}

function rect(): Fixture {
  const rng = new Rng(7501);
  const bytes: number[] = [];
  const view = new DataView(new ArrayBuffer(8));
  const push = (x: number) => {
    view.setFloat64(0, x, true);
    for (let k = 0; k < 8; k++) bytes.push(view.getUint8(k));
  };
  const out: number[][] = [];
  const first: unknown[] = [];
  const coord = (base: number, span: number): number => {
    const whole = rng.next() < 0.5;
    const v = base + rng.next() * span;
    return whole ? Math.floor(v) : v;
  };
  const choice = (fixed: [number, number], span: number): number => {
    const k = Math.floor(rng.next() * 3);
    return k < 2 ? fixed[k]! : rng.next() * span;
  };
  for (let n = 0; n < 1000; n++) {
    const x = coord(-3000, 6000);
    const y = coord(-500, 4000);
    const w = coord(0, 600);
    const h = coord(0, 900);
    const pad = choice([0, 32], 48);
    const below = choice([0, 64], 128);
    for (const v of [x, y, w, h, pad, below]) push(v);
    const r = tilesInRect({ x, y, w, h }, pad, below);
    out.push([r.i0, r.i1, r.j0, r.j1]);
    if (first.length < 10) first.push([x, y, w, h, pad, below].map(d));
  }
  return fixture(AREA, 'rect', SOURCE, { seed: 7501, inputs: fnv1a(bytes), out, first });
}

export function dump(): Fixture[] {
  return [ring(), rect()];
}
