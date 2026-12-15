/**
 * ColorUtil's fixtures (godot/src/core/util/color.gd; godot/tests/unit/test_color.gd), computed in the harness's
 * Chromium with src/core/util/color.ts. Only integer arithmetic, `+ - *` and Math.round make these results, so every
 * one is exact (`check_bits`, string equality):
 * - `mix_hex`: [a, b, t, mixHex(a, b, t)] over the palette (config C) with the t the game uses and t outside [0, 1]
 *   (-0.5, 1.5, 2, -1: channels below 0 or past 255, so `v` can be negative and its text "-..."), random '#rrggbb'
 *   with t in [0, 1] and in [-3, 4], extreme t (NaN, the infinities, 1e10: shifts that overflow), and malformed strings
 *   (no '#', 3 digits, no digit, a sign, a "0x", white space, 16 and more digits: parseInt rounds them).
 * - `lerp_color`: [a, b, t, lerpColor(a, b, t)] over random tints with t in and out of [0, 1], and odd tints
 *   (negative, past 2^32, fractional, NaN).
 * - `rgba`: [hex, a or null (the default), rgba(hex, a)] in call order (rgba caches by `hex + a`: the order shows the
 *   cache, two calls whose texts join to the same key share an entry). The malformed strings carry a 'g' or a 'z' that
 *   no game colour has, so the booted game has cached none of their keys before.
 * - `hex`: [s, hex(s)]; `alpha_of`: [c, alphaOf(c)].
 */
import { C } from '../../../src/config';
import { alphaOf, CLEAR, hex, lerpColor, mixHex, rgba } from '../../../src/core/util/color';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/core/util/color.ts';
const PALETTE: string[] = Object.values(C);
/** The t the game's mixHex calls use (placeholders, landmarks), then t outside [0, 1]. */
const GAME_T = [0, 0.18, 0.2, 0.22, 0.25, 0.28, 0.3, 0.35, 0.38, 0.4, 0.42, 0.5, 0.55, 1, -0.5, 1.5, 2, -1];
const EXTREME_T = [-0, 5e-324, 100, -100, 1000, 40000, -40000, 1e10, -1e10, 2 ** 31, NaN, Infinity, -Infinity];
const MALFORMED = [
  '', '#', 'ffffff', '#fff', '#f', '#zzzzzz', '#12345g', '#g12345', ' #ffffff', '#  ff', '#\tff00', '# ff',
  '# ff', '#﻿80', '#　ff', '#-ff0000', '#+ff0000', '#-0', '#0x00ff00', '#0X0f0f0f', '#0x', '#-0x10',
  '#--ff', '#+-ff', '#ABCDEF', '#AbCdEf', '#ff ff ff', '#ffffffffffffffff', '#123456789abcdef01', '#fffffffffffff8',
  '#ffffffffffffff8', '#20000000000001', '#20000000000003', '#200000000000010', '#200000000000011', '#20000000000008',
  '#2000000000000080000001', '#1' + '0'.repeat(300), '#ffffffff', '#100000000', '#80000000', '#7fffffff',
];

/** '#rrggbb' from a stream. */
function randomHex(r: () => number): string {
  return '#' + Math.floor(r() * 0x1000000).toString(16).padStart(6, '0');
}

function mixTable(): unknown[] {
  const r = inputs(901);
  const out: unknown[] = [];
  const row = (a: string, b: string, t: number) => out.push([a, b, d(t), mixHex(a, b, t)]);
  for (const a of PALETTE) for (const b of PALETTE) for (const t of GAME_T) row(a, b, t);
  for (const a of PALETTE) for (const t of EXTREME_T) row(a, PALETTE[(PALETTE.indexOf(a) + 5) % PALETTE.length]!, t);
  for (let k = 0; k < 1200; k++) row(randomHex(r), randomHex(r), r());
  for (let k = 0; k < 600; k++) row(randomHex(r), randomHex(r), -3 + 7 * r());
  // Exact halves: t = 0.5 with odd differences, and t = k / 2^n.
  for (let k = 0; k < 300; k++) row(randomHex(r), randomHex(r), Math.floor(r() * 33) / 16 - 0.5);
  // Short texts: a negative v of few digits ("0000-5").
  row('#000005', '#000000', 2);
  row('#000000', '#0000ff', -0.02);
  row('#000000', '#000010', -0.5);
  row('#ffffff', '#000000', 1.5);
  row('#000000', '#ffffff', -0.5);
  row('#7f0000', '#000000', 2);
  row('#000000', '#800000', 1);
  for (const a of MALFORMED) {
    row(a, '#808080', 0.5);
    row('#808080', a, 0.25);
    row(a, a, 1.5);
  }
  return out;
}

function lerpTable(): unknown[] {
  const r = inputs(902);
  const out: unknown[] = [];
  const row = (a: number, b: number, t: number) => out.push([d(a), d(b), d(t), d(lerpColor(a, b, t))]);
  const tint = () => Math.floor(r() * 0x1000000);
  for (let k = 0; k < 1500; k++) row(tint(), tint(), r());
  for (let k = 0; k < 500; k++) row(tint(), tint(), -2 + 5 * r());
  for (let k = 0; k < 200; k++) row(tint(), tint(), Math.floor(r() * 9) / 8);
  const pal = PALETTE.map(hex);
  for (const a of pal) for (const b of pal) row(a, b, 0.5);
  const odd = [0, -1, -0, 0xffffffff, 0x100000000, 2 ** 31, -(2 ** 31), 0x123456 + 0.75, -0x123456, 1e20, NaN, Infinity, -Infinity, 0.5];
  for (const a of odd) for (const b of odd) row(a, b, 0.3);
  for (const t of EXTREME_T) row(0xff8000, 0x0080ff, t);
  for (const t of [-0.5, 1.5, 2, -1, 3]) row(0xffffff, 0, t);
  return out;
}

function rgbaTable(): unknown[] {
  const r = inputs(903);
  const out: unknown[] = [];
  const row = (h: string, a?: number) => out.push([h, a === undefined ? null : d(a), d(a === undefined ? rgba(h) : rgba(h, a))]);
  const alphas = [0, 1, 64, 128, 200, 255, 256, -1, 300, 127.5, 0.5, -0.5, 1000, NaN, Infinity, -Infinity, -0, 2 ** 32 + 7];
  for (const h of PALETTE) {
    row(h);
    for (const a of alphas) row(h, a);
  }
  for (let k = 0; k < 1000; k++) row(randomHex(r), Math.floor(r() * 256));
  for (let k = 0; k < 200; k++) row(randomHex(r));
  for (const h of MALFORMED) {
    if (!/[gz]/.test(h)) continue;
    row(h);
    row(h, 7);
  }
  for (const h of [' #ffz', '##zfff', '#-1-1-1z', '#0x0x0xz', '#+f+f+fz', '#zz', 'z#ff00ff', '#ff#00z']) row(h, 9);
  // Every malformed string (signs, "0x", white space, short and empty texts) with an alpha no game call uses, so the
  // key "<text>3.25" is new to the booted page's cache whatever the text.
  for (const h of MALFORMED) row(h, 3.25);
  // The cache's key is hex + a: these pairs join to the same text, so the second returns the first's value.
  row('#12345g', 1255);
  row('#12345g1', 255);
  row('#2468gh1', 0);
  row('#2468gh', 10);
  row('#ab12gz2', 55);
  row('#ab12gz', 255);
  row('#ab12gz25', 5);
  row('#zz8000', 1.5);
  row('#zz8000', 1.5);
  row('#zz8000', 2);
  return out;
}

function hexTable(): unknown[] {
  const r = inputs(904);
  const out: unknown[] = [];
  for (const s of [...PALETTE, ...MALFORMED]) out.push([s, d(hex(s))]);
  for (let k = 0; k < 300; k++) {
    const s = r() < 0.3 ? randomHex(r).toUpperCase() : randomHex(r);
    out.push([s, d(hex(s))]);
  }
  for (let k = 0; k < 300; k++) {
    // Long strings: 14 to 40 digits, so the rounding to a double shows.
    const n = 14 + Math.floor(r() * 27);
    let s = '#';
    for (let i = 0; i < n; i++) s += Math.floor(r() * 16).toString(16);
    if (r() < 0.5) s = s.slice(0, 15) + '8' + '0'.repeat(Math.floor(r() * 6)) + (r() < 0.5 ? '1' : '0');
    out.push([s, d(hex(s))]);
  }
  return out;
}

function alphaTable(): unknown[] {
  const r = inputs(905);
  const out: unknown[] = [];
  const cs = [0, -0, 1, -1, 0xffffffff, 0x80000000, 0x7fffffff, 0x100000000, 0x1ff000000, -0x10000000, 0xab000000 + 0.5, NaN, Infinity, -Infinity, 1e20, CLEAR];
  for (const h of PALETTE) for (const a of [0, 1, 128, 255]) cs.push(rgba(h, a));
  for (let k = 0; k < 400; k++) cs.push(Math.floor(r() * 2 ** 32), Math.floor((r() - 0.5) * 2 ** 34), (r() - 0.5) * 1e10);
  for (const c of cs) out.push([d(c), alphaOf(c)]);
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('color', 'mix_hex', SRC, mixTable()),
    fixture('color', 'lerp_color', SRC, lerpTable()),
    fixture('color', 'rgba', SRC, rgbaTable()),
    fixture('color', 'hex', SRC, hexTable()),
    fixture('color', 'alpha_of', SRC, alphaTable()),
  ];
}
