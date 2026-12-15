/**
 * JsNumber's fixtures (godot/src/port/js_number.gd; godot/tests/unit/test_js_number.gd), computed in the harness's
 * Chromium: String(x) (and the 17-digit texts that read back to x, which always identify it) for the values the TS shows as text
 * (counts, scores, times: integers; the debug states' `+x.toFixed(n)`), a few thousand random doubles from 1e-6 to 1e21,
 * short decimals, powers of two, float noise such as 2186.4000000002284, -0, NaN and the infinities; Number(text) for
 * plain decimals of up to 15 significant digits; and random bit patterns over every exponent for the d: helpers.
 */
import { d, fixture, inputs, type Fixture } from './_lib';

const uni = (r: () => number, a: number, b: number) => a + (b - a) * r();

function toStrCases(): unknown[] {
  const r = inputs(401);
  const xs: number[] = [0, -0, Number.NaN, Infinity, -Infinity, 1, -1, 42, 9999, 1e15, 2 ** 53 - 1, 2 ** 53, 2 ** 53 + 2, 2 ** 60, -(2 ** 60), 1e20, 123456789012345680000, 999999999999999900000];
  xs.push(0.5, 1.25, 33.33, 0.1, 0.2, 0.1 + 0.2, 1 / 3, 2 / 3, 2186.4000000002284, 123.456, 1e-6, 1.5e-6, 0.000123, 99.99, 0.07, 1.005, 4.35, 1e20 + 0.5, 1234567.8901234);
  for (let e = -19; e <= 69; e++) xs.push(2 ** e, -(2 ** e), 2 ** e * 3, 2 ** e * 1.5);
  for (let k = 0; k < 600; k++) {
    // Values as the game shows or records them: hundredths, thousandths, tenths, times.
    xs.push(Math.round(uni(r, -1e5, 1e5)) / 100, Math.round(uni(r, -1e6, 1e6)) / 1000, Math.round(uni(r, 0, 1e4)) / 10);
    xs.push(+uni(r, 0, 4000).toFixed(2), +uni(r, -50, 50).toFixed(3), +uni(r, 0, 1).toFixed(4));
  }
  for (let k = 0; k < 2000; k++) xs.push((r() < 0.5 ? -1 : 1) * 10 ** uni(r, -6, 21));
  for (let k = 0; k < 300; k++) xs.push(uni(r, 0, 1), uni(r, 0, 1000) * (1 + Number.EPSILON));
  // Integers past 2^53 whose shortest text has 16 digits, the first 16 above 2^53 (JS writes 91527435060772860).
  xs.push(91527435060772860, 9024540621137773000, -928102892152852800000, 9007199254740994e3, 9999999999999998e4);
  for (let k = 0; k < 300; k++) xs.push(Math.round(uni(r, 9.007199254740993, 10) * 10 ** Math.floor(uni(r, 16, 21))));
  return xs.filter((x) => !(Math.abs(x) >= 1e21) || !Number.isFinite(x)).map((x) => [d(x), String(x), Number.isFinite(x) ? readsBack17(x) : []]);
}

/**
 * The 17-significant-digit texts that read back to x (Number() is correctly rounded): x.toPrecision(17) and its two
 * neighbours in the last digit, those of them that do, trailing zeros after the point dropped. toPrecision breaks an
 * exact tie upward and printf to even: either identifies x.
 */
function readsBack17(x: number): string[] {
  const p = plain(x.toPrecision(17));
  const neg = p.startsWith('-');
  const t = neg ? p.slice(1) : p;
  const dot = t.indexOf('.');
  const decimals = dot < 0 ? 0 : t.length - dot - 1;
  const digits = BigInt(t.replace('.', ''));
  const out: string[] = [];
  for (const delta of [-1n, 0n, 1n]) {
    const s = (digits + delta).toString().padStart(decimals + 1, '0');
    let text = (neg ? '-' : '') + (decimals ? `${s.slice(0, s.length - decimals)}.${s.slice(s.length - decimals)}` : s);
    if (decimals) text = text.replace(/0+$/, '').replace(/\.$/, '');
    if (Number(text) === x && !out.includes(text)) out.push(text);
  }
  return out;
}

/**
 * toPrecision's text without its exponent (from 1e17 up it writes "1.2345678901234568e+20", below 1e-6
 * "9.9999999999999995e-7"): the digits shifted.
 */
function plain(t: string): string {
  const m = /^(-?)(\d)\.(\d+)e([+-])(\d+)$/.exec(t);
  if (!m) return t;
  const digits = m[2]! + m[3]!;
  const exp = Number(m[5]) * (m[4] === '-' ? -1 : 1);
  if (exp < 0) return `${m[1]!}0.${'0'.repeat(-exp - 1)}${digits}`;
  const whole = exp + 1;
  return m[1]! + (digits.length <= whole ? digits + '0'.repeat(whole - digits.length) : `${digits.slice(0, whole)}.${digits.slice(whole)}`);
}

function parseCases(): unknown[] {
  const r = inputs(402);
  const texts = ['0', '-0', '1', '-1', '0.5', '-0.5', '0.1', '0.000123', '123456789012345', '1234567.8901234', '99.99', '0.07', '1.005', '000.25', '7.000'];
  // toFixed's padding zeros (`+x.toFixed(n)` of a large or whole x), zeros only, 16 digits up to 2^53, 22 decimals.
  texts.push('123456789012.0000', '100000000000000000000.00', '-0.000', '0.00', '9007199254740992', '900719925474099.2', '0.0000000000000000000001', '-1234567890123.45000');
  for (let k = 0; k < 1500; k++) {
    texts.push(uni(r, -4000, 4000).toFixed(Math.floor(uni(r, 0, 5))), uni(r, 0, 1).toFixed(Math.floor(uni(r, 1, 15))));
    texts.push((10 ** uni(r, 0, 14)).toFixed(0), String(Math.round(uni(r, -1e7, 1e7)) / 1000));
  }
  return texts.map((t) => [t, d(Number(t))]);
}

function bitCases(): unknown[] {
  const r = inputs(403);
  const view = new DataView(new ArrayBuffer(8));
  const out: unknown[] = [];
  for (let e = 0; e < 2048; e++) {
    for (let k = 0; k < 2; k++) {
      const hi = ((r() < 0.5 ? 0x80000000 : 0) | (e << 20) | Math.floor(r() * 0x100000)) >>> 0;
      const lo = Math.floor(r() * 4294967296) >>> 0;
      view.setUint32(0, hi);
      view.setUint32(4, lo);
      const x = view.getFloat64(0);
      // The 16 hex digits bare (a "d:" string would be decoded by Fixtures.load), NaN patterns included.
      out.push([hi, lo, hi.toString(16).padStart(8, '0') + lo.toString(16).padStart(8, '0'), Number.isNaN(x)]);
    }
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('jsnumber', 'to_str', 'String(x), x.toPrecision(17)', toStrCases()),
    fixture('jsnumber', 'parse', 'Number(text)', parseCases()),
    fixture('jsnumber', 'bits', 'IEEE-754 bit patterns', bitCases()),
  ];
}
