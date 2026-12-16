/**
 * The title's disco lights' fixtures (godot/src/ui/effects/disco_lights.gd; godot/tests/unit/test_disco_lights.gd),
 * computed in the harness's Chromium with the real src/ui/effects/discoLights.ts (real PIXI Graphics, no mocks).
 * - `follow`: followBeat over a grid: [current, target (null: none), dt, bpm (null: the default), result].
 * - `beat_at`: [seconds, beatAt(seconds)].
 * - `levels`: lightLevels over beat positions (negative, whole, halves, a 0.37 grid, random) and tempos (null: the
 *   default): [beatPos, bpm, beat, inBar, beam, wash, strobe, color].
 * - `beams`: beamAt over lamps (fx), indexes, beat positions and views: [fx, i, beatPos, w, h, x0, y0, angle].
 * - `draw`: scripted DiscoLights runs: { dots: [[x, y, size, phase]] (the seeded scatter), blend: the four Graphics'
 *   blend modes in child order, runs: [{ name, ops, states }] } with ops ["resize", w, h] or ["update", dt, music
 *   seconds | null] and states[k] after ops[k]: [time, beatPos, gfx] where gfx is null (not recorded) or
 *   { veil, beams, specks, flash }, each Graphics' instructions [action, color, alpha, width or null, shapes] (a
 *   shape ["rect", x, y, w, h] or ["poly", closed, [points]]), read from PIXI's GraphicsContext.
 */
import type { Graphics } from 'pixi.js';
import { beamAt, beatAt, DiscoLights, followBeat, lightLevels } from '../../../src/ui/effects/discoLights';
import { TITLE } from '../../../src/config';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'disco';
const SRC = 'src/ui/effects/discoLights.ts';
const DT = 1 / 60;
const D = TITLE.DISCO;

type Instr = {
  action: string;
  data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } } };
};

/** A Graphics' contents as the fixture writes them (see the header). */
function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number; points: number[]; closePath?: boolean };
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`disco dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), ins.action === 'stroke' ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

function follow(): unknown[] {
  const out: unknown[] = [];
  const currents = [0, 5, 10, 130, -3.5, 0.2, 7.95];
  const targets = [null, 0, 0.2, 5.1, 8.3, 10.3, 129.8, -1];
  const dts = [0, DT, 1 / 30, 0.25, 1];
  const bpms = [null, 120, 60];
  for (const c of currents)
    for (const t of targets)
      for (const dt of dts)
        for (const bpm of bpms) {
          const r = bpm === null ? followBeat(c, t, dt) : followBeat(c, t, dt, bpm);
          out.push([d(c), t === null ? null : d(t), d(dt), bpm === null ? null : d(bpm), d(r)]);
        }
  return out;
}

function beats(): unknown[] {
  const next = inputs(41);
  const seconds = [-1, 0, D.FIRST_BEAT, 0.5, 1, 30, D.FIRST_BEAT + 60 / D.BPM, 123.456, 600];
  for (let k = 0; k < 40; k++) seconds.push(next() * 200 - 10);
  return seconds.map((s) => [d(s), d(beatAt(s))]);
}

function levels(): unknown[] {
  const next = inputs(42);
  const positions: number[] = [];
  for (let b = -9; b <= 9; b++) positions.push(b, b + 0.5);
  for (let k = 0; k <= 160; k++) positions.push(k * 0.37 - 20);
  for (let k = 0; k < 60; k++) positions.push(next() * 400 - 100);
  positions.push(8, 8.9, 9, 1e-9, -1e-9);
  const out: unknown[] = [];
  for (const bpm of [null, 100, D.BPM * 2])
    for (const p of positions) {
      const lv = bpm === null ? lightLevels(p) : lightLevels(p, bpm);
      out.push([d(p), bpm === null ? null : d(bpm), d(lv.beat), d(lv.inBar), d(lv.beam), d(lv.wash), d(lv.strobe), d(lv.color)]);
    }
  return out;
}

function beams(): unknown[] {
  const out: unknown[] = [];
  const views = [[216, 400], [216, 480], [430, 200], [0, 0]];
  const positions = [0, 0.37, 1, 2.5, 4, 7.99, 8, 13.3, 23.31, -3, 100.7, 1e6];
  for (const [w, h] of views)
    for (const fx of [0, 0.25, 0.5, 0.75, 1])
      for (let i = 0; i < 4; i++)
        for (const b of positions) {
          const beam = beamAt(fx, i, b, w!, h!);
          out.push([d(fx), i, d(b), w, h, d(beam.x0), d(beam.y0), d(beam.angle)]);
        }
  return out;
}

type Inside = { veil: Graphics; beams: Graphics; specks: Graphics; flash: Graphics; dots: { x: number; y: number; size: number; phase: number }[]; time: number; beatPos: number };
type Op = ['resize', number, number] | ['update', number, number | null];

/** A run: the ops in order; the Graphics recorded after the ops whose index `keep` accepts. */
function run(name: string, ops: Op[], keep: (k: number) => boolean): unknown {
  const lights = new DiscoLights();
  const inside = lights as unknown as Inside;
  const states: unknown[] = [];
  ops.forEach((op, k) => {
    if (op[0] === 'resize') lights.resize(op[1], op[2]);
    else lights.update(op[1], op[2]);
    const gfx = keep(k)
      ? { veil: gfxOf(inside.veil), beams: gfxOf(inside.beams), specks: gfxOf(inside.specks), flash: gfxOf(inside.flash) }
      : null;
    states.push([d(inside.time), d(inside.beatPos), gfx]);
  });
  lights.destroy({ children: true });
  return { name, ops: ops.map((op) => op.map((v) => (typeof v === 'number' ? d(v) : v))), states };
}

function draw(): unknown {
  const probe = new DiscoLights();
  const inside = probe as unknown as Inside;
  const dots = inside.dots.map((s) => [d(s.x), d(s.y), d(s.size), d(s.phase)]);
  const blend = [inside.veil, inside.beams, inside.specks, inside.flash].map((g) => g.blendMode);
  probe.destroy({ children: true });
  const runs: unknown[] = [];
  // No music: the steady clock, the fade-in, the first bars (a strobe, washes) on a phone.
  {
    const ops: Op[] = [['resize', 216, 400]];
    for (let k = 0; k < 150; k++) ops.push(['update', DT, null]);
    runs.push(run('no-music', ops, (k) => k % 5 === 1 || (k >= 1 && k <= 4)));
  }
  // The title track from its start (snap), its coarse clock (eased), a loop back to the start (snap), stopped.
  {
    const ops: Op[] = [['resize', 216, 480]];
    let seconds = 0;
    for (let k = 0; k < 160; k++) {
      if (k < 20) ops.push(['update', DT, null]);
      else if (k < 120) {
        // The element's clock moves in steps of about 0.05 s.
        if (k % 3 === 0) seconds += 0.05;
        ops.push(['update', DT, seconds]);
      } else if (k < 140) ops.push(['update', DT, k === 120 ? 0.01 : 0.01 + (k - 120) * DT]);
      else ops.push(['update', DT, null]);
    }
    runs.push(run('music', ops, (k) => k % 4 === 0));
  }
  // Sideways, resized mid-run, uneven steps, a track far ahead.
  {
    const ops: Op[] = [['resize', 430, 200], ['update', DT, null], ['update', 1 / 30, null], ['update', 0.25, 12.5]];
    for (let k = 0; k < 30; k++) ops.push(['update', DT, 12.5 + k * DT]);
    ops.push(['resize', 470, 212]);
    for (let k = 0; k < 30; k++) ops.push(['update', k % 2 ? DT : 1 / 30, null]);
    ops.push(['update', 0, null]);
    runs.push(run('sideways', ops, (k) => k % 3 === 0));
  }
  return { dots, blend, runs };
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'follow', SRC, follow()),
    fixture(AREA, 'beat_at', SRC, beats()),
    fixture(AREA, 'levels', SRC, levels()),
    fixture(AREA, 'beams', SRC, beams()),
    fixture(AREA, 'draw', SRC, draw()),
  ];
}
