/**
 * The input rules' fixtures (godot/src/core/input/: gestures.gd, pointer.gd, keyboard.gd; godot/tests/unit/
 * test_gestures.gd and test_input.gd), computed in the harness's Chromium with src/core/input/. Only + - * /, the
 * comparisons and Math.hypot (V8's rule, JsMath.hypot its exact port) make them: every result is exact (`check_bits`,
 * string equality).
 * - `joystick`: joystickVector and joystickPush over knob offsets from the base: a grid of steps of 1.5 from -30 to 30
 *   on each axis, a grid of halves from -8 to 8, random offsets of every size (fractions, a few past the radius),
 *   offsets whose length sits on the dead zone's edge and on the radius (and an ulp either side), the zero offset (and
 *   a -0), at several bases; an inactive joystick too. `move` starts at (7, -7) so an untouched one shows: [active,
 *   baseX, baseY, knobX, knobY, push, returned, move.x, move.y].
 * - `swipe`: classifySwipe over a grid of strokes (dx, dy from -40 to 40, seconds around SWIPE_MAX_TIME), strokes on
 *   the SWIPE_MIN edge and on the SWIPE_RATIO slope (an ulp either side), random strokes: [dx, dy, seconds, result or
 *   null].
 * - `double_tap`: isDoubleTap after a first tap at several places and times, second taps on a grid around it, on the
 *   DOUBLE_TAP_DIST circle and at DOUBLE_TAP_TIME (an ulp either side), before the first one, and with no first tap:
 *   [prev ([x, y, at] or null), x, y, at, result].
 * - `keyboard`: KeyboardDevice.vector for every set of the eight direction keys (arrows and WASD) with no Shift,
 *   ShiftLeft or ShiftRight held, `move` starting at (7, -7): [codes held, returned, move.x, move.y].
 */
import { INPUT } from '../../../src/config';
import { classifySwipe, isDoubleTap } from '../../../src/core/input/gestures';
import { KeyboardDevice } from '../../../src/core/input/keyboard';
import { joystickPush, joystickVector } from '../../../src/core/input/pointer';
import type { JoystickState } from '../../../src/core/input/types';
import { d, fixture, inputs, type Fixture } from './_lib';

const view = new DataView(new ArrayBuffer(8));

/** x moved by one ulp toward +Infinity (k = 1) or -Infinity (k = -1); x finite and not zero. */
function ulp(x: number, k: 1 | -1): number {
  view.setFloat64(0, x);
  const hi = view.getUint32(0);
  const lo = view.getUint32(4);
  const big = (BigInt(hi) << 32n) | BigInt(lo);
  const away = (x > 0) === (k > 0);
  const next = away ? big + 1n : big - 1n;
  view.setUint32(0, Number(next >> 32n));
  view.setUint32(4, Number(next & 0xffffffffn));
  return view.getFloat64(0);
}

function joystickTable(): unknown[] {
  const out: unknown[] = [];
  const R = INPUT.JOYSTICK_RADIUS;
  const row = (active: boolean, baseX: number, baseY: number, knobX: number, knobY: number) => {
    const j: JoystickState = { active, baseX, baseY, knobX, knobY };
    const move = { x: 7, y: -7 };
    const push = joystickPush(j);
    const returned = joystickVector(j, move);
    out.push([active, d(baseX), d(baseY), d(knobX), d(knobY), d(push), returned, d(move.x), d(move.y)]);
  };
  const bases: Array<[number, number]> = [[50, 300], [0, 0], [123.25, 611.5], [301.7, 88.3]];
  for (let ix = -20; ix <= 20; ix++) for (let iy = -20; iy <= 20; iy++) row(true, 50, 300, 50 + ix * 1.5, 300 + iy * 1.5);
  for (let ix = -16; ix <= 16; ix++) for (let iy = -16; iy <= 16; iy++) row(true, 0, 0, ix / 2, iy / 2);
  const r = inputs(4101);
  for (let k = 0; k < 800; k++) {
    const [bx, by] = bases[k % bases.length]!;
    const scale = [0.5, 2, R, 3 * R][k % 4]!;
    row(true, bx, by, bx + (r() * 2 - 1) * scale, by + (r() * 2 - 1) * scale);
  }
  // Lengths on the dead zone's edge and on the radius, along the axes and a 3-4-5 diagonal, and an ulp either side.
  for (const len of [INPUT.JOYSTICK_DEADZONE * R, R, 2 * R]) {
    for (const v of [len, ulp(len, 1), ulp(len, -1)]) {
      for (const [bx, by] of [[0, 0], [50, 300]] as Array<[number, number]>) {
        row(true, bx, by, bx + v, by);
        row(true, bx, by, bx, by - v);
        row(true, bx, by, bx - (v * 3) / 5, by + (v * 4) / 5);
      }
    }
  }
  row(true, 50, 300, 50, 300);
  row(true, 0, 0, -0, -0);
  row(true, 0, 0, -0, 5);
  row(true, -0, -0, 0, 0);
  row(false, 50, 300, 62, 290);
  row(false, 0, 0, R, 0);
  row(false, 0, 0, 0, 0);
  return out;
}

function swipeTable(): unknown[] {
  const out: unknown[] = [];
  const row = (dx: number, dy: number, seconds: number) => out.push([d(dx), d(dy), d(seconds), classifySwipe(dx, dy, seconds)]);
  const T = INPUT.SWIPE_MAX_TIME;
  const times = [0.1, T, ulp(T, 1), T + 0.05, -0.1];
  for (let dx = -40; dx <= 40; dx += 4) for (let dy = -40; dy <= 40; dy += 2) for (const s of times) row(dx, dy, s);
  // The SWIPE_MIN edge and the SWIPE_RATIO slope, an ulp either side.
  const M = INPUT.SWIPE_MIN;
  for (const dy of [M, ulp(M, 1), ulp(M, -1), -M, ulp(-M, 1), ulp(-M, -1)]) for (const dx of [0, -0, 3, -3]) row(dx, dy, 0.1);
  for (const dx of [10, 13.5, 20, -20, 25, 33.3]) {
    const edge = Math.abs(dx) * INPUT.SWIPE_RATIO;
    for (const dy of [edge, ulp(edge, 1), ulp(edge, -1), -edge, ulp(-edge, 1), ulp(-edge, -1)]) row(dx, dy, 0.2);
  }
  const r = inputs(4102);
  for (let k = 0; k < 1000; k++) row((r() * 2 - 1) * 60, (r() * 2 - 1) * 60, r() * 0.6);
  return out;
}

function doubleTapTable(): unknown[] {
  const out: unknown[] = [];
  const row = (prev: { x: number; y: number; at: number } | null, x: number, y: number, at: number) =>
    out.push([prev ? [d(prev.x), d(prev.y), d(prev.at)] : null, d(x), d(y), d(at), isDoubleTap(prev, x, y, at)]);
  const T = INPUT.DOUBLE_TAP_TIME;
  const D = INPUT.DOUBLE_TAP_DIST;
  const firsts = [{ x: 180, y: 200, at: 10 }, { x: 0, y: 0, at: 0 }, { x: 301.5, y: 77.25, at: 3.3 }];
  for (const p of firsts) {
    for (let ox = -24; ox <= 24; ox += 4) {
      for (let oy = -24; oy <= 24; oy += 4) for (const dt of [0, 0.1, T, T + 0.05, -0.05]) row(p, p.x + ox, p.y + oy, p.at + dt);
    }
    // On the circle (axes and a 3-4-5 diagonal) and an ulp either side; at the time limit and an ulp either side.
    for (const v of [D, ulp(D, 1), ulp(D, -1)]) {
      row(p, p.x + v, p.y, p.at);
      row(p, p.x, p.y - v, p.at);
      row(p, p.x - (v * 3) / 5, p.y + (v * 4) / 5, p.at);
    }
    for (const t of [p.at + T, ulp(p.at + T, 1), ulp(p.at + T, -1), p.at, ulp(Math.max(p.at, 1), -1)]) row(p, p.x + 1, p.y + 1, t);
  }
  const r = inputs(4103);
  for (let k = 0; k < 800; k++) {
    const p = { x: r() * 400, y: r() * 800, at: r() * 100 };
    row(p, p.x + (r() * 2 - 1) * 30, p.y + (r() * 2 - 1) * 30, p.at + r() * 0.6 - 0.1);
  }
  row(null, 180, 200, 10);
  row(null, 0, 0, 0);
  return out;
}

function keyboardTable(): unknown[] {
  const out: unknown[] = [];
  const DIRS = ['ArrowLeft', 'KeyA', 'ArrowRight', 'KeyD', 'ArrowUp', 'KeyW', 'ArrowDown', 'KeyS'];
  for (const shift of [null, 'ShiftLeft', 'ShiftRight']) {
    for (let mask = 0; mask < 1 << DIRS.length; mask++) {
      const kb = new KeyboardDevice({ trigger: () => {} });
      const codes: string[] = [];
      for (let k = 0; k < DIRS.length; k++) if (mask & (1 << k)) codes.push(DIRS[k]!);
      if (shift) codes.push(shift);
      for (const code of codes) kb.onKey({ code, repeat: false, preventDefault: () => {} } as unknown as KeyboardEvent, true);
      const move = { x: 7, y: -7 };
      const returned = kb.vector(move);
      out.push([codes, returned, d(move.x), d(move.y)]);
    }
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('input', 'joystick', 'src/core/input/pointer.ts', joystickTable()),
    fixture('input', 'swipe', 'src/core/input/gestures.ts', swipeTable()),
    fixture('input', 'double_tap', 'src/core/input/gestures.ts', doubleTapTable()),
    fixture('input', 'keyboard', 'src/core/input/keyboard.ts', keyboardTable()),
  ];
}
