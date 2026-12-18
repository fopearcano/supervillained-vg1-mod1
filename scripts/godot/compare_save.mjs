/**
 * Compares two saved-data files (the harness's `--save` output: every localStorage item under its key, parsed, as
 * scripts/playtest.mjs and godot/src/automation/playtest.gd write them) at the level docs/godot-port/README.md, section
 * 6, tier 3, asks for the saves:
 *
 *   node scripts/godot/compare_save.mjs build/save-first.json docs/baselines/save-first.json
 *
 * Parsed, key order free: the same keys at every level of every object, arrays of the same length compared element by
 * element in order; strings, booleans and null exactly; a number exactly when both are integers (Number.isInteger),
 * otherwise within check_near's tolerance (godot/tests/test_case.gd: equal within 4 ulps, or |a - b| <= 1e-12 *
 * max(1, |a|)); NaN equals NaN (JSON has none). Prints every difference (path, the first file's value, the second's) and
 * "saves equal" when there is none. Exit 0 equal, 1 different, 2 bad input (a file missing or not JSON).
 */
import { readFileSync } from 'node:fs';

const files = process.argv.slice(2).filter((a) => !a.startsWith('--'));
if (files.length !== 2) {
  console.error('usage: node scripts/godot/compare_save.mjs <save.json> <baseline save.json>');
  process.exit(2);
}

function load(path) {
  try {
    return JSON.parse(readFileSync(path, 'utf8'));
  } catch (e) {
    console.error(`compare_save: ${path}: ${e.message}`);
    process.exit(2);
  }
}

const f64 = new Float64Array(1);
const u64 = new BigInt64Array(f64.buffer);
/** The distance in ulps between two finite doubles of the same sign (as test_case.gd's check_near measures it). */
function ulps(a, b) {
  f64[0] = a;
  const ia = u64[0];
  f64[0] = b;
  const ib = u64[0];
  const d = ia > ib ? ia - ib : ib - ia;
  return d;
}

function near(a, b) {
  if (Number.isNaN(a) && Number.isNaN(b)) return true;
  if (a === b) return true;
  if (!Number.isFinite(a) || !Number.isFinite(b)) return false;
  if (Math.abs(a - b) <= 1e-12 * Math.max(1, Math.abs(a))) return true;
  return Math.sign(a) === Math.sign(b) && ulps(a, b) <= 4n;
}

const diffs = [];
const show = (v) => (v === undefined ? '(absent)' : JSON.stringify(v));

function compare(a, b, path) {
  const ta = Array.isArray(a) ? 'array' : a === null ? 'null' : typeof a;
  const tb = Array.isArray(b) ? 'array' : b === null ? 'null' : typeof b;
  if (ta !== tb) {
    diffs.push([path, show(a), show(b)]);
    return;
  }
  if (ta === 'number') {
    const ok = Number.isInteger(a) && Number.isInteger(b) ? a === b : near(a, b);
    if (!ok) diffs.push([path, show(a), show(b)]);
    return;
  }
  if (ta === 'array') {
    if (a.length !== b.length) diffs.push([`${path}.length`, String(a.length), String(b.length)]);
    for (let k = 0; k < Math.min(a.length, b.length); k++) compare(a[k], b[k], `${path}[${k}]`);
    return;
  }
  if (ta === 'object') {
    const keys = new Set([...Object.keys(a), ...Object.keys(b)]);
    for (const k of keys) {
      if (!(k in a) || !(k in b)) diffs.push([`${path}.${k}`, show(a[k]), show(b[k])]);
      else compare(a[k], b[k], `${path}.${k}`);
    }
    return;
  }
  if (a !== b) diffs.push([path, show(a), show(b)]);
}

compare(load(files[0]), load(files[1]), '$');
if (diffs.length === 0) {
  console.log(`saves equal: ${files[0]} and ${files[1]} (parsed, key order free; numbers within check_near's tolerance)`);
  process.exit(0);
}
console.log(`${diffs.length} difference(s) between ${files[0]} and ${files[1]}:`);
for (const [p, x, y] of diffs) console.log(`  ${p}: ${x} | ${y}`);
process.exit(1);
