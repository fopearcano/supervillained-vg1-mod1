/**
 * The Godot game's data files, read and written by the tools (docs/godot-port/README.md, section 7; phase 16).
 *
 * From phase 16 the files under godot/data/ are the source of the maps (`maps/<key>.json`), the city's and Venice's
 * plans (`plans/*.json`), the building catalogue (`buildings.json`), the brief's strips (`brief_art.json`) and the rest
 * the TS exported in phases 03 to 15; `tools.json` is written by the Godot game itself (godot/tools/
 * export_tools_data.gd, `npm run godot:tools-data`). The tools keep the format the export wrote
 * (scripts/godot/dump/run.mjs, `serializeData`, and _lib.ts, `dataFile`, `encData`, `d`), so a file a tool writes
 * unchanged is byte-identical:
 * - one JSON object, `{"source": ..., ...value}`: one top-level key to a line, and a big table (an array or object
 *   whose JSON is longer than 100 characters) one entry to a line;
 * - a safe integer as a JSON number; every other double (a fraction, -0, NaN, an infinity, an integer past 2^53) as the
 *   string "d:<16 hex digits>", its IEEE-754 bits (Godot's decimal parser is not correctly rounded: JsData decodes the
 *   bits, godot/src/port/js_data.gd); every NaN as the canonical d:7ff8000000000000;
 * - `source`: where the data came from (the TS file it was exported from, or the tool that writes it); a tool that
 *   rewrites a file keeps the source it has.
 * scripts/shared/godot_data.py is the same for the Python tools. Pure: no file is touched but the ones named.
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

/** The repository's root (this file is scripts/shared/godotData.ts). */
export const REPO_ROOT: string = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
/** The Godot game's data folder, relative to a root. */
export const DATA_DIR = 'godot/data';
/** A table whose JSON is longer than this is written one entry to a line (run.mjs, DATA_SPLIT). */
const SPLIT = 100;

const view = new DataView(new ArrayBuffer(8));
const BITS = /^d:[0-9a-f]{16}$/;

/** A double's bits as "d:<16 hex digits>" (every NaN the canonical quiet NaN). */
export function bits(x: number): string {
  if (Number.isNaN(x)) return 'd:7ff8000000000000';
  view.setFloat64(0, x);
  return 'd:' + view.getUint32(0).toString(16).padStart(8, '0') + view.getUint32(4).toString(16).padStart(8, '0');
}

/** The double a "d:<16 hex digits>" string holds. */
export function fromBits(s: string): number {
  view.setUint32(0, parseInt(s.slice(2, 10), 16));
  view.setUint32(4, parseInt(s.slice(10, 18), 16));
  return view.getFloat64(0);
}

/** A number as a data file holds it: a safe integer plain (not -0), anything else as its bits. */
export function encNumber(x: number): number | string {
  return Number.isSafeInteger(x) && !Object.is(x, -0) ? x : bits(x);
}

/**
 * A value as a data file holds it (_lib.ts, `encData`): arrays and plain objects walked, key order kept, every number
 * through `encNumber`; a key whose value is undefined left out; anything JSON cannot hold faithfully refused.
 */
export function encData(v: unknown, where = 'data'): unknown {
  if (typeof v === 'number') return encNumber(v);
  if (typeof v === 'string' && BITS.test(v)) throw new Error(`${where}: the text ${v} would be read as a double`);
  if (typeof v === 'string' || typeof v === 'boolean' || v === null) return v;
  if (Array.isArray(v)) {
    return v.map((x, k) => {
      if (x === undefined) throw new Error(`${where}: undefined at [${k}]`);
      return encData(x, `${where}[${k}]`);
    });
  }
  if (typeof v === 'object') {
    const proto = Object.getPrototypeOf(v);
    if (proto !== Object.prototype && proto !== null) throw new Error(`${where}: not plain data`);
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v as Record<string, unknown>)) if (x !== undefined) out[k] = encData(x, `${where}.${k}`);
    return out;
  }
  throw new Error(`${where}: a ${typeof v} is not data`);
}

/** A data value with every "d:<16 hex digits>" string read back to its double (JsData.decode). */
export function decodeData(v: unknown): unknown {
  if (typeof v === 'string') return BITS.test(v) ? fromBits(v) : v;
  if (Array.isArray(v)) return v.map(decodeData);
  if (v && typeof v === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v as Record<string, unknown>)) out[k] = decodeData(x);
    return out;
  }
  return v;
}

/** The text of a data file (run.mjs, `serializeData`): `value` is already encoded (`encData`). */
export function serializeData(source: string, value: Record<string, unknown>): string {
  if ('source' in value) throw new Error('data file: "source" is the file\'s own key');
  const lines = [`{"source":${JSON.stringify(source)}`];
  for (const [k, v] of Object.entries(value)) {
    const flat = JSON.stringify(v);
    const key = JSON.stringify(k);
    if (flat.length > SPLIT && Array.isArray(v) && v.length) {
      lines.push(`${key}:[\n${v.map((x) => JSON.stringify(x)).join(',\n')}\n]`);
    } else if (flat.length > SPLIT && v && typeof v === 'object' && !Array.isArray(v) && Object.keys(v).length) {
      lines.push(`${key}:{\n${Object.entries(v).map(([kk, x]) => `${JSON.stringify(kk)}:${JSON.stringify(x)}`).join(',\n')}\n}`);
    } else {
      lines.push(`${key}:${flat}`);
    }
  }
  return `${lines.join(',\n')}\n}\n`;
}

/** A data file's path under a root: `dataPath(root, 'maps/city')` is <root>/godot/data/maps/city.json. */
export function dataPath(root: string, name: string): string {
  return join(root, DATA_DIR, `${name}.json`);
}

/** A data file read: its source and its value (every double decoded), or undefined when there is none. */
export function readDataText(text: string): { source: string; value: Record<string, unknown> } {
  const raw = JSON.parse(text) as Record<string, unknown>;
  const { source, ...rest } = raw;
  if (typeof source !== 'string') throw new Error('data file: no "source"');
  return { source, value: decodeData(rest) as Record<string, unknown> };
}

/** A data file under a root (`readData(root, 'maps/city')`), or undefined when it does not exist. */
export function readData(root: string, name: string): { source: string; value: Record<string, unknown> } | undefined {
  const path = dataPath(root, name);
  if (!existsSync(path)) return undefined;
  return readDataText(readFileSync(path, 'utf8'));
}

/**
 * The text a data file would have with `value` (plain, not yet encoded): the source it has now kept (a new file gets
 * `source`), every number encoded.
 */
export function dataText(root: string, name: string, source: string, value: Record<string, unknown>): string {
  const old = readData(root, name);
  return serializeData(old?.source ?? source, encData(value, name) as Record<string, unknown>);
}

/** Writes a data file (`dataText`); returns whether its text changed. */
export function writeData(root: string, name: string, source: string, value: Record<string, unknown>): boolean {
  const text = dataText(root, name, source, value);
  const path = dataPath(root, name);
  if (existsSync(path) && readFileSync(path, 'utf8') === text) return false;
  writeFileSync(path, text);
  return true;
}

/** FNV-1a, 32 bits, over the UTF-8 bytes of a map's rows joined with "\n" (a map file's `checksum`; Godot checks it). */
export function rowsChecksum(rows: readonly string[]): number {
  const bytes = new TextEncoder().encode(rows.join('\n'));
  let h = 0x811c9dc5;
  for (let k = 0; k < bytes.length; k++) {
    h ^= bytes[k]! & 255;
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

/**
 * A map file's value (godot/data/maps/<key>.json): the map's own fields in its order, then `width` and `height` (as
 * parseAsciiMap counts them: the longest row, the rows) and `checksum`, as the export wrote them.
 */
export function mapFileValue(def: Record<string, unknown>): Record<string, unknown> {
  const rows = def.rows as readonly string[];
  if (!Array.isArray(rows) || rows.some((r) => typeof r !== 'string')) throw new Error('a map has no rows');
  const own: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(def)) if (k !== 'width' && k !== 'height' && k !== 'checksum') own[k] = v;
  return { ...own, width: Math.max(...rows.map((r) => r.length)), height: rows.length, checksum: rowsChecksum(rows) };
}
