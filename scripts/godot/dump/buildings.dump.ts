/**
 * The buildings' fixtures (godot/src/systems/world/buildings.gd, godot/src/core/assets/pixel_buffer.gd,
 * godot/src/core/assets/placeholders/building_art.gd; godot/tests/unit/test_buildings.gd), computed in the harness's
 * Chromium (the booted game's page, so `pixelFont()` is the font the game built, the one godot/art-baked/font/ bakes)
 * with src/systems/world/buildings.ts, src/core/assets/pixelBuffer.ts and src/core/assets/placeholders/buildingArt.ts.
 * - `catalogue`: [CITY_ZONE, VENICE_ZONE], then every kind of BUILDINGS in its order, [kind, a, b, height, landmark,
 *   zone, water, group, texture] (landmark and water false when absent; group "city" or "venice": the table it comes
 *   from; texture: buildingTexture(kind)).
 * - `pieces`: buildingPieces for every kind at a few placements and drawing sizes (the block's frame, the TS test's
 *   frame, a wider and taller drawing, a drawing as wide as the footprint), and the throw of a narrower one:
 *   [kind, i0, j0, w, h, pieces | "throw: <message>"], a piece [x0, x1, gx, gy, anchorX, anchorY].
 * - `problems_<stage>` (city, venice, st_marks: stMarks, lido): the stage's rows (STORY_MAPS, final) and placements, its zone,
 *   and buildingProblems over variants: as placed, given its zone, no zone and the other zone; every placement moved
 *   by (di, dj); and the placements with odd ones added (an unknown kind, outside the map, fractional). A case
 *   { label, zone, di, dj, extra, count, hash, first }: `hash` the FNV-1a of the problems joined with "\n" (UTF-8),
 *   `first` the first 40 of them.
 * - `labels`: { font: { advance, cellH } (the pixel font's), <kind>: { words, whole, at, labelWords, lines, text } }:
 *   every kind's blockLabel (`at` { on, cols, stack } or null), labelWords, and layoutLabel in the pixel font (lines
 *   [[y, x0, x1, fits]], text).
 * - `blocks`: every kind of CITY_KINDS and VENICE_KINDS drawn by drawBuildingPlaceholder(kind, def, pixelFont()) and
 *   without a font: [kind, w, h, hash labelled, hash bare], the hash the FNV-1a of the RGBA bytes (the Uint32Array's
 *   little-endian words). The block does not depend on the art bank (a bank only decides which kinds it delivers:
 *   the registry fixtures, area `assets`).
 * - `block_pixels`: 15 of them whole (WHOLE): { kind, w, h, pixels } (`rle`: { palette: ["rrggbbaa", ...] in order of first
 *   use, runs: [index, count, ...] } over the RGBA bytes, row by row).
 * - `wrap`: wrapLabel over generated words and line widths, whole and not: [words, fits, whole, out].
 * - `pixel_buffer`: PixelBuffer's other drawing calls (the block uses set only) as programs of calls on a w x h buffer:
 *   { w, h, ops, probes, out }, an op ["set", x, y, c], ["setIfOpaque", x, y, c], ["rect", x, y, w, h, c],
 *   ["disc", cx, cy, r, c], ["ellipse", cx, cy, rx, ry, c], ["line", x0, y0, x1, y1, c], ["outline", c, diagonal],
 *   ["blit", program, dx, dy, flipX] (an earlier program's buffer), ["flippedX"], ["silhouette", c] (the last two
 *   replace the buffer); `probes` [x, y, get(x, y)] after the program; `out` { w, h, hash, pixels }.
 */
import { STORY_MAPS } from '../../../src/content/maps/storyMaps';
import { PixelBuffer } from '../../../src/core/assets/pixelBuffer';
import { blockLabel, drawBuildingPlaceholder, labelWords, layoutLabel, wrapLabel } from '../../../src/core/assets/placeholders/buildingArt';
import { pixelFont } from '../../../src/core/render/text/pixelFont';
import { rgba } from '../../../src/core/util/color';
import {
  BUILDINGS,
  CITY_KINDS,
  CITY_ZONE,
  VENICE_KINDS,
  VENICE_ZONE,
  blockFrame,
  buildingFrame,
  buildingPieces,
  buildingProblems,
  buildingTexture,
  type BuildingDef,
  type BuildingKind,
  type BuildingPlacement,
} from '../../../src/systems/world/buildings';
import { d, enc, fixture, fnv1a, inputs, type Fixture } from './_lib';

const SRC = 'src/systems/world/buildings.ts';
const ART = 'src/core/assets/placeholders/buildingArt.ts';
const PB = 'src/core/assets/pixelBuffer.ts';

/** The kinds drawn whole in `block_pixels`. */
const WHOLE: BuildingKind[] = [
  'hagiaSophia',
  'h11a',
  'curtainI',
  'standArcade',
  'justinianColumn',
  'low11e',
  'sanMarco',
  'sanMarcoCampanile',
  'sanNicoloMonastery',
  'arsenaleShed',
  'vBannerRed',
  'vh2x4a',
  'vGalleyIDressed',
  'smApse',
  'vBargeI',
];

function bytesOf(pb: PixelBuffer): Uint8Array {
  return new Uint8Array(pb.data.buffer, pb.data.byteOffset, pb.data.byteLength);
}

function rle(bytes: Uint8Array): { palette: string[]; runs: number[] } {
  const palette: string[] = [];
  const index = new Map<string, number>();
  const runs: number[] = [];
  for (let k = 0; k < bytes.length; k += 4) {
    const key = [bytes[k]!, bytes[k + 1]!, bytes[k + 2]!, bytes[k + 3]!].map((v) => v.toString(16).padStart(2, '0')).join('');
    let i = index.get(key);
    if (i === undefined) {
      i = palette.length;
      palette.push(key);
      index.set(key, i);
    }
    if (runs.length && runs[runs.length - 2] === i) runs[runs.length - 1]!++;
    else runs.push(i, 1);
  }
  return { palette, runs };
}

const utf8 = new TextEncoder();

function catalogue(): Fixture {
  const city = new Set(Object.keys(CITY_KINDS));
  const venice = new Set(Object.keys(VENICE_KINDS));
  const kinds = (Object.keys(BUILDINGS) as BuildingKind[]).map((k) => {
    const def: BuildingDef = BUILDINGS[k];
    const group = [city.has(k) ? 'city' : '', venice.has(k) ? 'venice' : ''].filter(Boolean).join('+');
    return [k, d(def.a), d(def.b), d(def.height), def.landmark === true, def.zone, def.water === true, group, buildingTexture(k)];
  });
  return fixture('buildings', 'catalogue', SRC, [[CITY_ZONE, VENICE_ZONE], ...kinds]);
}

function pieces(): Fixture {
  const cases: unknown[] = [];
  const one = (kind: BuildingKind, i0: number, j0: number, w: number, h: number) => {
    const def = BUILDINGS[kind];
    let out: unknown;
    try {
      out = buildingPieces(i0, j0, def, w, h).map((p) => [p.x0, p.x1, p.gx, p.gy, p.anchorX, p.anchorY].map(d));
    } catch (err) {
      out = `throw: ${(err as Error).message}`;
    }
    cases.push([kind, d(i0), d(j0), d(w), d(h), out]);
  };
  for (const kind of Object.keys(BUILDINGS) as BuildingKind[]) {
    const def = BUILDINGS[kind];
    const block = blockFrame(def);
    one(kind, 10, 20, block.w, block.h);
    const f = buildingFrame(def, def.height + 40);
    one(kind, 10, 20, f.w, f.h);
    one(kind, 0, 0, block.w + 13, block.h + 7);
    one(kind, 37, 5, 16 * (def.a + def.b), 64);
  }
  one('h11a', 3, 4, 31, 40);
  one('hagiaSophia', 3, 4, 0, 40);
  return fixture('buildings', 'pieces', SRC, cases);
}

function problems(): Fixture[] {
  const out: Fixture[] = [];
  const stages = [
    ['city', CITY_ZONE, VENICE_ZONE],
    ['venice', VENICE_ZONE, CITY_ZONE],
    ['stMarks', VENICE_ZONE, CITY_ZONE],
    ['lido', VENICE_ZONE, CITY_ZONE],
  ] as const;
  for (const [stage, zone, other] of stages) {
    const def = STORY_MAPS[stage];
    const rows = def.rows;
    const placements = def.buildings ?? [];
    const w = Math.max(...rows.map((r) => r.length));
    const extra: BuildingPlacement[] = [
      { kind: 'nope' as BuildingKind, i: 0, j: 0 },
      { kind: placements[0]!.kind, i: -1, j: -1 },
      { kind: 'h11a', i: 0.5, j: 2 },
      { kind: 'vBargeI', i: w - 1, j: rows.length - 1 },
      { kind: 'vl2x1a', i: 1, j: 1 },
      { kind: 'h22a', i: placements[0]!.i, j: placements[0]!.j },
    ];
    const cases: unknown[] = [];
    const run = (label: string, z: string | undefined, di: number, dj: number, withExtra: boolean) => {
      const moved = placements.map((p) => ({ kind: p.kind, i: p.i + di, j: p.j + dj }));
      const list = withExtra ? [...moved, ...extra] : moved;
      const found = buildingProblems(rows, list, z);
      cases.push({ label, zone: z ?? null, di: d(di), dj: d(dj), extra: withExtra, count: found.length, hash: fnv1a(utf8.encode(found.join('\n'))), first: found.slice(0, 40) });
    };
    run('as placed, its zone', zone, 0, 0, false);
    run('as placed, no zone', undefined, 0, 0, false);
    run('as placed, the other zone', other, 0, 0, false);
    run('moved +i', zone, 1, 0, false);
    run('moved -j', zone, 0, -1, false);
    run('moved (-3, 2), no zone', undefined, -3, 2, false);
    run('moved half a tile', zone, 0.5, 0, false);
    run('odd ones added', zone, 0, 0, true);
    run('odd ones added, no zone', undefined, 0, 0, true);
    out.push(
      fixture('buildings', `problems_${stage === 'stMarks' ? 'st_marks' : stage}`, SRC, {
        stage,
        zone,
        rows,
        placements: placements.map((p) => [p.kind, d(p.i), d(p.j)]),
        extra: extra.map((p) => [p.kind, d(p.i), d(p.j)]),
        cases,
      }),
    );
  }
  return out;
}

function labels(): Fixture {
  const font = pixelFont();
  const cases: Record<string, unknown> = { font: { advance: d(font.advance), cellH: d(font.cellH) } };
  for (const kind of Object.keys(BUILDINGS) as BuildingKind[]) {
    const def = BUILDINGS[kind];
    const label = blockLabel(kind, def);
    const at = label.at ? { on: label.at.on, cols: label.at.cols ? [...label.at.cols] : null, stack: label.at.stack === true } : null;
    const lay = layoutLabel(kind, def, font);
    cases[kind] = {
      words: label.words,
      whole: label.whole,
      at: enc(at),
      labelWords: labelWords(kind),
      lines: lay.lines.map((l) => [l.y, l.x0, l.x1, l.fits].map(d)),
      text: lay.text,
    };
  }
  return fixture('buildings', 'labels', ART, cases);
}

function blocks(): Fixture[] {
  const font = pixelFont();
  const cases: unknown[] = [];
  const whole: unknown[] = [];
  for (const kind of [...Object.keys(CITY_KINDS), ...Object.keys(VENICE_KINDS)] as BuildingKind[]) {
    const def = BUILDINGS[kind];
    const pb = drawBuildingPlaceholder(kind, def, font);
    const bare = drawBuildingPlaceholder(kind, def);
    cases.push([kind, pb.w, pb.h, fnv1a(bytesOf(pb)), fnv1a(bytesOf(bare))]);
    if (WHOLE.includes(kind)) whole.push({ kind, w: pb.w, h: pb.h, pixels: rle(bytesOf(pb)) });
  }
  return [fixture('buildings', 'blocks', ART, cases), fixture('buildings', 'block_pixels', ART, whole)];
}

function wrap(): Fixture {
  const next = inputs(4242);
  const pick = (n: number) => Math.floor(next() * n);
  const pool = ['A', 'B', 'SAN', 'MARCO', 'CAMPANILE', 'HAGIA', 'SOPHIA', 'H11A', 'LOW11E', 'OSPIZIO', 'ORSEOLO', 'CHURCH2', 'I', 'STAND', 'ARCADE', 'JUSTINIAN', 'COLUMN', 'X', ''];
  const cases: unknown[] = [];
  for (let k = 0; k < 600; k++) {
    const words = Array.from({ length: pick(5) }, () => pool[pick(pool.length)]!);
    const fits = Array.from({ length: pick(5) }, () => pick(14));
    const whole = next() < 0.5;
    cases.push([words, fits, whole, wrapLabel(words, fits, whole)]);
  }
  return fixture('buildings', 'wrap', ART, cases);
}

type Op =
  | ['set' | 'setIfOpaque', number, number, number]
  | ['rect', number, number, number, number, number]
  | ['disc', number, number, number, number]
  | ['ellipse', number, number, number, number, number]
  | ['line', number, number, number, number, number]
  | ['outline', number, boolean]
  | ['blit', number, number, number, boolean]
  | ['flippedX']
  | ['silhouette', number];

function pixelBuffer(): Fixture {
  const red = rgba('#d04030');
  const blue = rgba('#3050e0', 200);
  const ink = rgba('#101010');
  const green = rgba('#40c060', 1);
  const programs: Array<{ w: number; h: number; ops: Op[]; probes: Array<[number, number]> }> = [
    {
      w: 9,
      h: 7,
      ops: [
        ['set', 0, 0, red],
        ['set', 2.7, 1.2, blue],
        ['set', -0.5, 3, ink],
        ['set', -1.2, 4, ink],
        ['set', 8.99, 6.99, green],
        ['set', 9, 0, red],
        ['set', 1e10, 2, red],
        ['set', NaN, 5, blue],
        ['set', 4, 4, -1],
        ['set', 5, 4, 2 ** 32 + 5],
        ['set', 6, 4, 1.5],
        ['set', 7, 4, NaN],
        ['set', 3, 5, -7.9],
      ],
      probes: [[0, 0], [2, 1], [2.7, 1], [0, 3], [8, 6], [4, 4], [5, 4], [6, 4], [7, 4], [3, 5], [-1, 0], [9, 0], [0.5, 0.5], [NaN, 0], [0, 7]],
    },
    {
      w: 24,
      h: 20,
      ops: [
        ['rect', 2, 3, 5, 4, red],
        ['rect', 20.5, 17.5, 6, 6, blue],
        ['rect', -2, -2, 3, 2.5, ink],
        ['disc', 12, 10, 4, blue],
        ['disc', 5.5, 14.25, 2.6, green],
        ['ellipse', 18.3, 5.7, 4.2, 2.1, ink],
        ['setIfOpaque', 12, 10, red],
        ['setIfOpaque', 0.5, 19.5, red],
        ['setIfOpaque', 3.9, 4.2, ink],
      ],
      probes: [[12, 10], [3, 4], [0, 0], [23, 19]],
    },
    {
      w: 32,
      h: 24,
      ops: [
        ['line', 1, 1, 30, 5, red],
        ['line', 30, 22, 2, 20, blue],
        ['line', 5, 22, 7, 2, ink],
        ['line', 25.9, 1.9, 20.1, 21.5, green],
        ['line', -5, -5, 40, 30, ink],
        ['line', 16, 12, 16, 12, red],
      ],
      probes: [[1, 1], [30, 5], [16, 12]],
    },
    {
      w: 20,
      h: 16,
      ops: [
        ['disc', 6, 6, 3, red],
        ['rect', 12, 9, 4, 4, blue],
        ['set', 18, 2, green],
        ['outline', ink, false],
        ['outline', rgba('#ffee00', 128), true],
      ],
      probes: [[6, 6], [2, 6], [19, 1]],
    },
    {
      w: 20,
      h: 16,
      ops: [
        ['blit', 1, 0, 0, false],
        ['blit', 3, -3, 2, true],
        ['blit', 0, 14, 11, false],
      ],
      probes: [[2, 3], [14, 11]],
    },
    { w: 20, h: 16, ops: [['blit', 3, 0, 0, false], ['flippedX']], probes: [[13, 6]] },
    { w: 20, h: 16, ops: [['blit', 3, 0, 0, false], ['silhouette', rgba('#ffffff', 90)]], probes: [[6, 6], [0, 0]] },
  ];
  const made: PixelBuffer[] = [];
  const cases = programs.map((p) => {
    let pb = new PixelBuffer(p.w, p.h);
    for (const op of p.ops) {
      switch (op[0]) {
        case 'set':
          pb.set(op[1], op[2], op[3]);
          break;
        case 'setIfOpaque':
          pb.setIfOpaque(op[1], op[2], op[3]);
          break;
        case 'rect':
          pb.rect(op[1], op[2], op[3], op[4], op[5]);
          break;
        case 'disc':
          pb.disc(op[1], op[2], op[3], op[4]);
          break;
        case 'ellipse':
          pb.ellipse(op[1], op[2], op[3], op[4], op[5]);
          break;
        case 'line':
          pb.line(op[1], op[2], op[3], op[4], op[5]);
          break;
        case 'outline':
          pb.outline(op[1], op[2]);
          break;
        case 'blit':
          pb.blit(made[op[1]]!, op[2], op[3], op[4]);
          break;
        case 'flippedX':
          pb = pb.flippedX();
          break;
        case 'silhouette':
          pb = pb.silhouette(op[1]);
          break;
      }
    }
    made.push(pb);
    const bytes = bytesOf(pb);
    return {
      w: p.w,
      h: p.h,
      ops: enc(p.ops),
      // get() gives undefined for a fractional index: written as null.
      probes: p.probes.map(([x, y]) => [d(x), d(y), pb.get(x, y) ?? null]),
      out: { w: pb.w, h: pb.h, hash: fnv1a(bytes), pixels: rle(bytes) },
    };
  });
  return fixture('buildings', 'pixel_buffer', PB, cases);
}

export function dump(): Fixture[] {
  return [catalogue(), pieces(), ...problems(), labels(), ...blocks(), wrap(), pixelBuffer()];
}
