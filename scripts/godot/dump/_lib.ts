/**
 * The dumps' helpers (docs/godot-port/phases/01-foundations.md, "Outputs"). They run where the dump runs: in the
 * harness's Chromium for `<area>.dump.ts` (scripts/godot/dump/run.mjs imports the dump in the booted game's page), in
 * Node through Vite's ssrLoadModule for `<area>.node.dump.ts`. Nothing here touches src/.
 *
 * A dump module exports `dump(): (Fixture | DataFile)[] | Promise<...>`; run.mjs writes each fixture as
 * godot/tests/fixtures/<area>/<name>.json, `{ "source": ..., "cases": ... }`, one case to a line, and notes it in
 * godot/tests/fixtures/INDEX.json. Godot reads them with `Fixtures.load("<area>/<name>")` (godot/tests/fixtures.gd).
 * A data file (`dataFile`: the game's data exported from the TS, README section 7) goes to godot/data/<path>.json
 * instead, read by the game with `JsData.load` (godot/src/port/js_data.gd).
 */

/** One fixture file: what run.mjs writes. `cases` is plain JSON, its doubles already encoded with `d`. */
export interface Fixture {
  area: string;
  name: string;
  /** The TS file whose behaviour the cases record (repository-relative), or the tool that made them. */
  source: string;
  cases: unknown;
  /** A binary fixture's doubles (`binary`): the base64 of their little-endian float64 bytes, written as <name>.bin. */
  bin?: string;
}

export function fixture(area: string, name: string, source: string, cases: unknown): Fixture {
  return { area, name, source, cases };
}

const view = new DataView(new ArrayBuffer(8));

/**
 * A binary fixture (README, section 6: a fixture over 1 MB): `values` written as godot/tests/fixtures/<area>/<name>.bin,
 * little-endian float64s (every NaN as the canonical quiet NaN, as `bits` writes it), read in Godot with
 * `Fixtures.doubles("<area>/<name>.bin")`; `layout` (plain JSON: what the doubles are, in which order, how many) is the
 * cases of the small <name>.json beside it, which INDEX.json notes as usual.
 */
export function binary(area: string, name: string, source: string, layout: unknown, values: ArrayLike<number>): Fixture {
  const bytes = new Uint8Array(values.length * 8);
  const out = new DataView(bytes.buffer);
  for (let k = 0; k < values.length; k++) {
    const x = values[k]!;
    if (Number.isNaN(x)) out.setUint32(k * 8 + 4, 0x7ff80000, true);
    else out.setFloat64(k * 8, x, true);
  }
  let text = '';
  for (let k = 0; k < bytes.length; k += 0x8000) text += String.fromCharCode(...bytes.subarray(k, k + 0x8000));
  return { area, name, source, cases: layout, bin: btoa(text) };
}

/**
 * A double's IEEE-754 bits as "d:<16 hex digits>" (the form every fixture uses for a non-integer). Every NaN is written
 * as the canonical quiet NaN, d:7ff8000000000000: V8 does not keep a NaN's sign and payload the same from run to run
 * (a dump would differ between two runs), and the comparisons take any NaN for any NaN.
 */
export function bits(x: number): string {
  if (Number.isNaN(x)) return 'd:7ff8000000000000';
  view.setFloat64(0, x);
  return 'd:' + view.getUint32(0).toString(16).padStart(8, '0') + view.getUint32(4).toString(16).padStart(8, '0');
}

/**
 * A number as a fixture holds it: a safe integer as a JSON number (Godot's JSON reads those exactly), anything else
 * (fractions, -0, NaN, the infinities, integers past 2^53) as its bits, "d:<16 hex digits>": JSON.stringify would
 * write -0 as 0 and NaN as null, and Godot's decimal parser is not correctly rounded.
 */
export function d(x: number): number | string {
  return Number.isSafeInteger(x) && !Object.is(x, -0) ? x : bits(x);
}

/** Always the bits, even for a whole number (the traces' continuous fields: README, section 6, tier 2). */
export const dBits = bits;

/** A JSON-like value with every number encoded by `d` (arrays and plain objects walked, key order kept). */
export function enc(v: unknown): unknown {
  if (typeof v === 'number') return d(v);
  if (Array.isArray(v) || ArrayBuffer.isView(v)) return Array.from(v as ArrayLike<unknown>, enc);
  if (v && typeof v === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v)) out[k] = enc(x);
    return out;
  }
  return v;
}

/**
 * The harness's Math.random generator (scripts/harness.mjs, harnessInit: mulberry32 whose seed is `seed >>> 0`, so 0
 * stays 0), as a function. `SvRandom` (godot/src/port/sv_random.gd) is its port.
 */
export function harnessStream(seed: number): () => number {
  let a = seed >>> 0;
  return function random() {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/**
 * Runs `fn` with Math.random replaced by the harness's generator seeded with `seed` (a fresh stream, as `SvRandom.seed`
 * gives in Godot), and restores the page's own after: a dump that draws never moves the booted game's stream.
 */
export function seeded<T>(seed: number, fn: () => T): T {
  const saved = Math.random;
  Math.random = harnessStream(seed);
  try {
    return fn();
  } finally {
    Math.random = saved;
  }
}

/** A small deterministic stream for building a dump's inputs (not the game's: mulberry32 with its own seed). */
export function inputs(seed: number): () => number {
  return harnessStream(seed ^ 0x5bd1e995);
}

/** FNV-1a (32 bits) over bytes: the hash a fixture stores instead of a large output (Godot computes the same). */
export function fnv1a(bytes: ArrayLike<number>): number {
  let h = 0x811c9dc5;
  for (let k = 0; k < bytes.length; k++) {
    h ^= bytes[k]! & 255;
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

/**
 * A data file (docs/godot-port/README.md, section 7): what run.mjs writes as godot/data/<data>.json, not under
 * fixtures/ and not in INDEX.json, and checks fresh like a fixture (a file under godot/data/ that no dump made is stale,
 * godot/data/tools.json excepted: phase 16 writes it). Godot reads it with `JsData.load("res://data/<data>.json")`.
 */
export interface DataFile {
  /** The path under godot/data/, without .json ("maps/city", "manifest"). */
  data: string;
  /** The TS file(s) the data comes from (repository-relative, comma-separated). */
  source: string;
  /** The payload: its keys follow "source" in the file, in this order; every number already encoded (`encData`). */
  value: Record<string, unknown>;
}

/**
 * A data file of `value`'s keys, every number encoded as a fixture's are (`d`: safe integers plain, every other double
 * as its "d:" bits; `encData`). The file is one JSON object, `{"source": ..., ...value}`, one top-level key to a line,
 * and a big table (an array or object whose JSON is over 100 characters) one entry to a line (run.mjs, `serializeData`).
 */
export function dataFile(data: string, source: string, value: Record<string, unknown>): DataFile {
  if ('source' in value) throw new Error(`dataFile ${data}: "source" is the file's own key`);
  return { data, source, value: encData(value, data) as Record<string, unknown> };
}

/** A string JsData would read as a double ("d:" and 16 hex digits: godot/src/port/js_data.gd). */
const DATA_BITS = /^d:[0-9a-f]{16}$/;

/**
 * `enc` for data: arrays (and typed arrays) and plain objects walked, key order kept, every number through `d`; a key
 * whose value is undefined left out (JSON.stringify would drop it too), and anything JSON cannot hold faithfully
 * refused (a Set, a Map, a function, undefined in an array, a class instance, a DataView, a string of a double's form
 * that JsData would decode to a number): the export would lose it silently.
 */
export function encData(v: unknown, where: string): unknown {
  if (typeof v === 'number') return d(v);
  if (typeof v === 'string' && DATA_BITS.test(v)) throw new Error(`dataFile ${where}: the text ${v} would be read as a double`);
  if (typeof v === 'string' || typeof v === 'boolean' || v === null) return v;
  if (Array.isArray(v) || (ArrayBuffer.isView(v) && !(v instanceof DataView))) {
    return Array.from(v as ArrayLike<unknown>, (x, k) => {
      if (x === undefined) throw new Error(`dataFile ${where}: undefined at [${k}]`);
      return encData(x, `${where}[${k}]`);
    });
  }
  if (typeof v === 'object') {
    const proto = Object.getPrototypeOf(v);
    if (proto !== Object.prototype && proto !== null) throw new Error(`dataFile ${where}: not plain data (${proto?.constructor?.name ?? proto})`);
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v as Record<string, unknown>)) if (x !== undefined) out[k] = encData(x, `${where}.${k}`);
    return out;
  }
  throw new Error(`dataFile ${where}: a ${typeof v} is not data`);
}
