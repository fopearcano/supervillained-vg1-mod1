/**
 * JsMath's fixtures (godot/src/port/js_math.gd; godot/tests/unit/test_js_math.gd), computed in the harness's
 * Chromium: exact tables for JS's own rules (round, trunc, sign, max, min, the 32-bit casts and shifts, %, hypot,
 * toFixed), checked bit for bit and as text; and a few thousand samples of each function JsMath wraps (sin, cos, tan,
 * asin, acos, atan, atan2, exp, log, pow, sqrt, tanh) over the game's ranges, checked within 4 ulps (README, D8).
 */
import configJson from '../../../tests/fixtures/config.json?raw';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'JavaScript Math (V8, the harness Chromium)';
const NAN = Number.NaN;
const SPECIAL = [0, -0, NAN, Infinity, -Infinity, 5e-324, -5e-324, 2.2250738585072014e-308, 1.7976931348623157e308, -1.7976931348623157e308, 1e-300, -1e-300, 1e300];
const P52 = 2 ** 52;
const P53 = 2 ** 53;

/** Every number leaf of the config (the rates the decays use, among them). */
function configNumbers(): number[] {
  const out: number[] = [];
  const walk = (v: unknown) => {
    if (typeof v === 'number') out.push(v);
    else if (Array.isArray(v)) v.forEach(walk);
    else if (v && typeof v === 'object') Object.values(v).forEach(walk);
  };
  walk(JSON.parse(configJson));
  return [...new Set(out)];
}

/** Uniform in [a, b) from a stream. */
const uni = (r: () => number, a: number, b: number) => a + (b - a) * r();
/** Log-uniform magnitude in [10^lo, 10^hi), random sign when `signed`. */
const logu = (r: () => number, lo: number, hi: number, signed = true) => (signed && r() < 0.5 ? -1 : 1) * 10 ** uni(r, lo, hi);

function roundTable(): unknown[] {
  const r = inputs(101);
  const xs = [...SPECIAL, 0.49999999999999994, -0.49999999999999994, 0.5, -0.5, 1.5, -1.5, 2.5, -2.5, 0.3, -0.3, 0.7, -0.7, -0.5000000000000001, 0.5000000000000001];
  for (let k = -20; k <= 20; k++) xs.push(k + 0.5, k - 0.5, k + 0.49999999999999994);
  for (const b of [P52, P53, -P52, -P53]) for (const e of [-2, -1.5, -1, -0.5, 0, 0.5, 1, 1.5, 2]) xs.push(b + e);
  for (let k = 0; k < 600; k++) xs.push(uni(r, -1e4, 1e4), Math.floor(uni(r, -1e4, 1e4)) + 0.5, uni(r, -3, 3), logu(r, -8, 18));
  return xs.map((x) => [d(x), d(Math.round(x)), d(Math.trunc(x)), d(Math.sign(x)), d(Math.floor(x)), d(Math.ceil(x)), d(Math.abs(x))]);
}

function maxMinTable(): unknown[] {
  const r = inputs(102);
  const vs = [0, -0, NAN, 1, -1, Infinity, -Infinity, 0.5, -0.5];
  const out: unknown[] = [];
  for (const a of vs) for (const b of vs) out.push([d(a), d(b), d(Math.max(a, b)), d(Math.min(a, b))]);
  for (let k = 0; k < 200; k++) {
    const a = uni(r, -100, 100);
    const b = r() < 0.2 ? a : uni(r, -100, 100);
    out.push([d(a), d(b), d(Math.max(a, b)), d(Math.min(a, b))]);
  }
  return out;
}

function int32Table(): unknown[] {
  const r = inputs(103);
  const xs = [0, -0, 1, -1, 2, 7, 0x7fffffff, 0x80000000, -0x80000000, -0x80000001, 0xffffffff, 0x100000000, 0x100000005, -0x100000005, 1.5, -1.5, 2.9e9, -2.9e9, 1e20, -1e20, P53, P53 + 2, NAN, Infinity, -Infinity, 0.9, -0.9, 374761393, 668265263, 2246822519, 1274126177, 0x6d2b79f5, 0x9e3779b9, 2 ** 63, -(2 ** 63), 2 ** 64 + 4096, 1e300, -1e300, P53 + 1e3, -(P53 + 1e3), 2 ** 31 + 0.5, -(2 ** 31) - 0.5, 5e-324];
  for (let k = 0; k < 150; k++) xs.push(Math.floor(uni(r, -(2 ** 33), 2 ** 33)), Math.floor(uni(r, 0, 2 ** 32)), uni(r, -1e6, 1e6));
  const shifts = [0, 1, 5, 13, 15, 16, 31, 32, 33, -1, 1.5, 64, NAN];
  const out: unknown[] = [];
  for (let k = 0; k < xs.length; k++) {
    const a = xs[k]!;
    const b = xs[(k * 7 + 3) % xs.length]!;
    const s = shifts[k % shifts.length]!;
    out.push([d(a), d(b), d(s), Math.imul(a, b), a | 0, a >>> 0, a << s, a >> s, a >>> s]);
  }
  return out;
}

function remTable(): unknown[] {
  const r = inputs(104);
  const vs = [0, -0, 1, -1, 5.5, -5.5, 2, -2, 0.1, Infinity, -Infinity, NAN, 1e300, 3];
  const out: unknown[] = [];
  for (const a of vs) for (const b of vs) out.push([d(a), d(b), d(a % b)]);
  for (let k = 0; k < 300; k++) {
    const a = uni(r, -1000, 1000);
    const b = r() < 0.5 ? Math.floor(uni(r, 1, 40)) * (r() < 0.5 ? -1 : 1) : uni(r, -10, 10);
    out.push([d(a), d(b), d(a % b)]);
  }
  return out;
}

function hypotTable(): unknown[] {
  const r = inputs(105);
  const out: unknown[] = [];
  const two = (a: number, b: number) => out.push([[d(a), d(b)], d(Math.hypot(a, b))]);
  const three = (a: number, b: number, c: number) => out.push([[d(a), d(b), d(c)], d(Math.hypot(a, b, c))]);
  const vs = [0, -0, 1, -1, 3, 4, Infinity, -Infinity, NAN, 1e308, 1e300, 1e-310, 5e-324, 1e-300];
  for (const a of vs) for (const b of vs) two(a, b);
  three(NAN, Infinity, 1);
  three(1, NAN, -Infinity);
  three(0, -0, 0);
  three(1e308, 1e308, 1e308);
  three(1, 2, 2);
  out.push([[], d(Math.hypot())]);
  out.push([[d(-3)], d(Math.hypot(-3))]);
  for (let k = 0; k < 1500; k++) two(uni(r, -80, 80), uni(r, -80, 80));
  for (let k = 0; k < 300; k++) two(uni(r, -1, 1), uni(r, -1, 1));
  for (let k = 0; k < 300; k++) two(logu(r, -10, 10), logu(r, -10, 10));
  for (let k = 0; k < 300; k++) three(uni(r, -50, 50), uni(r, -50, 50), uni(r, -50, 50));
  return out;
}

function toFixedTable(): unknown[] {
  const r = inputs(106);
  const xs = [0, -0, NAN, Infinity, -Infinity, 0.125, 2.5, -2.5, 0.5, -0.5, 1.5, 0.375, 1.0625, -1.0625, 0.0625, 1.005, 1.045, 0.615, -0.4, 0.05, 0.15, 0.25, 0.35, 9.995, 999.995, 99.5, 9.5, 0.95, 0.995, 1e21, 1.5e21, -1e21, 123456789.987654321, 2186.4000000002284, 1e20, 4.35, 8.345, 1.255, 7.0, 1 / 3, 2 / 3];
  for (let k = -40; k <= 40; k++) xs.push(k / 8, k / 16, k + 0.5);
  for (let k = 0; k < 500; k++) xs.push(uni(r, -500, 500), uni(r, 0, 1), Math.round(uni(r, -1e5, 1e5)) / 1000, uni(r, 0, 4e5), logu(r, -7, 20));
  const out: unknown[] = [];
  for (const x of xs) for (let n = 0; n <= 4; n++) out.push([d(x), n, x.toFixed(n)]);
  return out;
}

function toFixedFarTable(): unknown[] {
  const r = inputs(108);
  const out: unknown[] = [];
  // Up to the 100 digits JS allows: String.num writes at most 32 decimals (the port works out the rest from the bits);
  // exact ties at 31 and 32 decimals and past them (3 * 2^-32, 2^-33, 2^-62 and odd multiples), subnormals, values near 1e21.
  const far = [0, -0, 0.1, -0.1, 1 / 3, 2.5, 0.125, 1e-7, 3 * 2 ** -32, 2 ** -33, 2 ** -40, 3 * 2 ** -41, 2 ** -62, -(2 ** -62), 7 * 2 ** -70, 2 ** -100, 5e-324, 2.2250738585072014e-308, 9.999999999999999e20, 123456789.987654321, 2186.4000000002284, 0.9999999999999999, 1e-20, 2 ** 52 + 0.5, 2 ** 53];
  for (let k = 0; k < 40; k++) far.push(uni(r, -500, 500), logu(r, -30, 20), (Math.floor(uni(r, 1, 2 ** 20)) | 1) * 2 ** -Math.floor(uni(r, 20, 90)));
  for (const x of far) for (const n of [5, 8, 12, 16, 17, 20, 25, 30, 31, 32, 33, 40, 50, 61, 62, 63, 64, 80, 99, 100]) out.push([d(x), n, x.toFixed(n)]);
  return out;
}

function typedTable(): unknown[] {
  const r = inputs(107);
  const xs = [-1, -0, 0, 0.5, 1.5, 2.5, 3.5, 126.5, 127.5, 128.5, 254.5, 255.5, 256, 1e9, -1e9, NAN, Infinity, -Infinity, 0.49999999999999994, 254.50000000000003, 3.4028235677973366e38, 3.4028235677973366e38 * 1.0000001, 1e-45, 1.401298464324817e-45, 7e-46, 1e-40, 16777217, 16777219];
  for (let k = 0; k < 400; k++) xs.push(uni(r, -10, 270), Math.floor(uni(r, 0, 256)) + 0.5, uni(r, -1e6, 1e6), logu(r, -50, 39));
  const u8 = new Uint8ClampedArray(1);
  const f32 = new Float32Array(1);
  return xs.map((x) => {
    u8[0] = x;
    f32[0] = x;
    return [d(x), u8[0], d(f32[0]!), d(Math.fround(x))];
  });
}

/** Samples of a one-argument function. */
function unary(name: string, f: (x: number) => number, xs: number[]): Fixture {
  return fixture('jsmath', name, SRC, xs.map((x) => [d(x), d(f(x))]));
}

/** Angles: up to plus or minus 10,000, near multiples of pi/2, and small ones. */
function angles(seed: number, n: number): number[] {
  const r = inputs(seed);
  const xs = [...SPECIAL];
  for (let k = -64; k <= 64; k++) {
    const a = (k * Math.PI) / 2;
    xs.push(a, a + 1e-9, a - 1e-9, a * (1 + Number.EPSILON), (k * Math.PI) / 4, (k * Math.PI) / 8);
  }
  while (xs.length < n) xs.push(uni(r, -10000, 10000), uni(r, -2 * Math.PI, 2 * Math.PI), uni(r, -100, 100), logu(r, -12, 0));
  return xs;
}

export function dump(): Fixture[] {
  const N = 3000;
  const rates = configNumbers();
  const dt = 1 / 60;
  // exp: every config number as a decay rate at dt = 1/60 (both ways the TS writes it), and ranges.
  const expXs = [...SPECIAL, 0.5, 1, -1, 709, 710, -745, -746, -708];
  for (const v of rates) expXs.push(-v * dt, -dt * v, -v);
  const re = inputs(201);
  while (expXs.length < N) expXs.push(uni(re, -50, 1), uni(re, -1, 0), uni(re, -700, 700));
  const unitXs = (seed: number) => {
    const r = inputs(seed);
    const xs = [...SPECIAL, 1, -1, 0.5, -0.5, 1.0000000000000002, -1.0000000000000002, 0.9999999999999999];
    while (xs.length < N) xs.push(uni(r, -1, 1), uni(r, -1e-3, 1e-3), uni(r, 0.99, 1));
    return xs;
  };
  const rl = inputs(202);
  const logXs = [...SPECIAL, 1, 2, 10, Math.E, -1];
  while (logXs.length < N) logXs.push(logu(rl, -300, 300, false), uni(rl, 0, 1), uni(rl, 0.5, 2));
  const rs = inputs(203);
  const sqrtXs = [...SPECIAL, 1, 2, 4, -1, 0.25];
  while (sqrtXs.length < N) sqrtXs.push(logu(rs, -300, 300, false), uni(rs, 0, 100), uni(rs, 0, 1));
  const rt = inputs(204);
  const tanhXs = [...SPECIAL, 1, -1, 20, -20, 0.5];
  while (tanhXs.length < N) tanhXs.push(uni(rt, -20, 20), uni(rt, -3, 3), uni(rt, -1e-4, 1e-4));
  const ra = inputs(205);
  const atanXs = [...SPECIAL, 1, -1];
  while (atanXs.length < N) atanXs.push(uni(ra, -10, 10), logu(ra, -10, 10));
  // atan2: grid and screen vectors, the axes, the signed zeros and the infinities.
  const r2 = inputs(206);
  const pairs: number[][] = [];
  const edge = [0, -0, 1, -1, Infinity, -Infinity, NAN, 1e-300, -1e-300];
  for (const y of edge) for (const x of edge) pairs.push([y, x]);
  for (let i = -8; i <= 8; i++) for (let j = -8; j <= 8; j++) pairs.push([j, i], [(i - j) * 16, (i + j) * 8], [j * 2, i]);
  while (pairs.length < N) pairs.push([uni(r2, -100, 100), uni(r2, -100, 100)], [uni(r2, -1, 1), uni(r2, -1, 1)]);
  // pow: the TS's own (2 ** (n / 12), f1 / f0 to t / total, t ** 0.6, x ** 2, 3, 1.5, the glossary's ** e), JS's rules.
  const rp = inputs(207);
  const pows: number[][] = [];
  const pedge = [0, -0, 1, -1, 2, -2, 0.5, -0.5, Infinity, -Infinity, NAN, 3, 1.5, 0.6];
  for (const x of pedge) for (const y of pedge) pows.push([x, y]);
  for (let n = -48; n <= 48; n++) pows.push([2, n / 12]);
  while (pows.length < N) {
    pows.push([uni(rp, 0, 1), 0.6], [uni(rp, -100, 100), 2], [uni(rp, 0, 1), 3], [uni(rp, 0, 1), 1.5], [uni(rp, 0, 1), uni(rp, 0.3, 4)]);
    pows.push([uni(rp, 0.1, 10), uni(rp, 0, 1)], [uni(rp, -2, 2), Math.floor(uni(rp, -4, 5))]);
  }
  return [
    fixture('jsmath', 'round', 'Math.round, trunc, sign, floor, ceil, abs', roundTable()),
    fixture('jsmath', 'max_min', 'Math.max, Math.min', maxMinTable()),
    fixture('jsmath', 'int32', 'Math.imul, | 0, >>> 0, <<, >>, >>>', int32Table()),
    fixture('jsmath', 'rem', 'the % operator', remTable()),
    fixture('jsmath', 'hypot', 'Math.hypot', hypotTable()),
    fixture('jsmath', 'to_fixed', 'Number.prototype.toFixed', toFixedTable()),
    fixture('jsmath', 'to_fixed_far', 'Number.prototype.toFixed, 5 to 100 digits', toFixedFarTable()),
    fixture('jsmath', 'typed', 'Uint8ClampedArray and Float32Array stores, Math.fround', typedTable()),
    fixture('jsmath', 'consts', SRC, { PI: d(Math.PI), SQRT2: d(Math.SQRT2) }),
    unary('sin', Math.sin, angles(301, N)),
    unary('cos', Math.cos, angles(302, N)),
    unary('tan', Math.tan, angles(303, N)),
    unary('asin', Math.asin, unitXs(304)),
    unary('acos', Math.acos, unitXs(305)),
    unary('atan', Math.atan, atanXs),
    fixture('jsmath', 'atan2', SRC, pairs.map(([y, x]) => [d(y!), d(x!), d(Math.atan2(y!, x!))])),
    unary('exp', Math.exp, expXs),
    unary('log', Math.log, logXs),
    fixture('jsmath', 'pow', SRC, pows.map(([x, y]) => [d(x!), d(y!), d(Math.pow(x!, y!)), d(x! ** y!)])),
    unary('sqrt', Math.sqrt, sqrtXs),
    unary('tanh', Math.tanh, tanhXs),
  ];
}
