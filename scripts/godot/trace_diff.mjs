/**
 * Compares two traces (scripts/godot/ts_trace.mjs, and the Godot runner's from phase 05) step by step
 * (docs/godot-port/README.md, section 6, tier 2):
 *
 *   node scripts/godot/trace_diff.mjs build/traces/ts-3.2.jsonl build/traces/godot-3.2.jsonl
 *
 * Every field is compared by its encoding alone: a "d:<16 hex digits>" value (the continuous fields: positions,
 * times, nerve, thirst, hunger, health, progress) within 1e-6 absolute (any NaN equals any NaN, an infinity only the
 * same one); anything else exactly (step numbers, kinds, draws, meters, counts, flags, outcomes). Nested objects and
 * arrays are compared field by field; a field present on one side only is a difference, and so is a trace longer than
 * the other. Prints the first step and field that differ with both values, the largest continuous difference seen
 * before it, and how many steps matched; or "no difference, N steps". Exit 0 when they agree, 1 when they differ,
 * 2 on bad input.
 */
import { readFileSync } from 'node:fs';

const TOLERANCE = 1e-6;
const [fileA, fileB] = process.argv.slice(2);
if (!fileA || !fileB) {
  console.error('usage: node scripts/godot/trace_diff.mjs <trace a> <trace b>');
  process.exit(2);
}

function read(path) {
  const text = readFileSync(path, 'utf8');
  return text.split('\n').filter((l) => l.trim() !== '').map((l, k) => {
    try {
      return JSON.parse(l);
    } catch {
      console.error(`trace_diff: ${path}, line ${k + 1}: not JSON`);
      process.exit(2);
    }
  });
}

const view = new DataView(new ArrayBuffer(8));
const isBits = (v) => typeof v === 'string' && /^d:[0-9a-f]{16}$/.test(v);
function fromBits(s) {
  view.setUint32(0, parseInt(s.slice(2, 10), 16));
  view.setUint32(4, parseInt(s.slice(10, 18), 16));
  return view.getFloat64(0);
}

/** Every leaf of a line: [path, value], arrays and objects walked (an empty one is a leaf of its own). */
function leaves(v, path = '', out = new Map()) {
  if (Array.isArray(v)) {
    if (!v.length) out.set(path, '[]');
    v.forEach((x, i) => leaves(x, `${path}[${i}]`, out));
  } else if (v && typeof v === 'object') {
    const keys = Object.keys(v);
    if (!keys.length) out.set(path, '{}');
    for (const k of keys) leaves(v[k], path ? `${path}.${k}` : k, out);
  } else {
    out.set(path, v);
  }
  return out;
}

const show = (v) => (isBits(v) ? `${fromBits(v)} (${v})` : v === undefined ? '(absent)' : JSON.stringify(v));

const a = read(fileA);
const b = read(fileB);
let largest = { diff: 0, step: null, field: null };
let matched = 0;
let first = null;
for (let k = 0; k < Math.min(a.length, b.length) && !first; k++) {
  const la = leaves(a[k]);
  const lb = leaves(b[k]);
  const fields = [...new Set([...la.keys(), ...lb.keys()])];
  for (const f of fields) {
    const va = la.get(f);
    const vb = lb.get(f);
    if (isBits(va) && isBits(vb)) {
      const x = fromBits(va);
      const y = fromBits(vb);
      if (Number.isNaN(x) && Number.isNaN(y)) continue;
      if (!Number.isFinite(x) || !Number.isFinite(y)) {
        if (x === y) continue;
      } else {
        const diff = Math.abs(x - y);
        if (diff <= TOLERANCE) {
          if (diff > largest.diff) largest = { diff, step: a[k].step ?? k + 1, field: f };
          continue;
        }
      }
    } else if (JSON.stringify(va) === JSON.stringify(vb)) {
      continue;
    }
    first = { line: k + 1, step: a[k].step ?? k + 1, field: f, a: va, b: vb };
    break;
  }
  if (!first) matched++;
}

const before = largest.step === null ? 'none' : `${largest.diff} (step ${largest.step}, ${largest.field})`;
if (first) {
  console.log(`difference at step ${first.step} (line ${first.line}), field ${first.field}:`);
  console.log(`  ${fileA}: ${show(first.a)}`);
  console.log(`  ${fileB}: ${show(first.b)}`);
  console.log(`steps matched before it: ${matched}; largest continuous difference before it: ${before}`);
  process.exit(1);
}
if (a.length !== b.length) {
  console.log(`difference in length: ${fileA} has ${a.length} steps, ${fileB} ${b.length}; the first ${matched} agree`);
  console.log(`largest continuous difference: ${before}`);
  process.exit(1);
}
console.log(`no difference, ${matched} steps (largest continuous difference: ${before})`);
