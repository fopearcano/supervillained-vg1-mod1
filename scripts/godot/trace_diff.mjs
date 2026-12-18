/**
 * Compares two traces step by step: two runs of the Godot runner (npm run trace -- ... --against=<the earlier one>; during
 * the port, the TypeScript game's trace and the Godot game's: docs/godot-port/README.md, section 6, tier 2):
 *
 *   node scripts/godot/trace_diff.mjs build/traces/before-3.2.jsonl build/traces/story-3.2.jsonl
 *
 * Every field is compared by its encoding alone: a "d:<16 hex digits>" value (the continuous fields: positions,
 * times, nerve, thirst, hunger, health, progress) within 1e-6 absolute (any NaN equals any NaN, an infinity only the
 * same one); anything else exactly (step numbers, kinds, draws, meters, counts, flags, outcomes). Nested objects and
 * arrays are compared field by field; a field present on one side only is a difference, and so is a trace longer than
 * the other. Prints the first step and field that differ with both values, the largest continuous difference seen
 * before it, and how many steps matched; or "no difference, N steps". Exit 0 when they agree, 1 when they differ,
 * 2 on bad input (a file missing or unreadable, a line that is not a JSON object, a trace with no steps).
 */
import { readFileSync } from 'node:fs';

const TOLERANCE = 1e-6;
const [fileA, fileB] = process.argv.slice(2);
if (!fileA || !fileB) {
  console.error('usage: node scripts/godot/trace_diff.mjs <trace a> <trace b>');
  process.exit(2);
}

function read(path) {
  let text;
  try {
    text = readFileSync(path, 'utf8');
  } catch (err) {
    console.error(`trace_diff: ${path}: ${err instanceof Error ? err.message : err}`);
    process.exit(2);
  }
  const lines = [];
  text.split('\n').forEach((l, k) => {
    if (l.trim() === '') return;
    let v;
    try {
      v = JSON.parse(l);
    } catch {
      console.error(`trace_diff: ${path}, line ${k + 1}: not JSON`);
      process.exit(2);
    }
    if (!v || typeof v !== 'object' || Array.isArray(v)) {
      console.error(`trace_diff: ${path}, line ${k + 1}: not a JSON object`);
      process.exit(2);
    }
    lines.push(v);
  });
  if (!lines.length) {
    console.error(`trace_diff: ${path}: no steps`);
    process.exit(2);
  }
  return lines;
}

const view = new DataView(new ArrayBuffer(8));
// Either case, as JsNumber.from_bits reads them (both writers write lower case).
const isBits = (v) => typeof v === 'string' && /^d:[0-9a-f]{16}$/i.test(v);
function fromBits(s) {
  view.setUint32(0, parseInt(s.slice(2, 10), 16));
  view.setUint32(4, parseInt(s.slice(10, 18), 16));
  return view.getFloat64(0);
}

/** An empty array or object as a leaf: never equal to a string, whatever its text. */
const EMPTY_ARRAY = Symbol('[]');
const EMPTY_OBJECT = Symbol('{}');

/** A key as a path segment: `.name` for a plain name, `["a.b"]` for any other, so that no two paths can coincide. */
const segment = (k) => (/^[A-Za-z_$][\w$]*$/.test(k) ? `.${k}` : `[${JSON.stringify(k)}]`);

/**
 * Every leaf of a line: [path, value], arrays and objects walked (an empty one is a leaf of its own); `nodes` keeps
 * each array and object by its path, to show what stands where the other side has a leaf.
 */
function leaves(v, path = '', out = new Map(), nodes = new Map()) {
  if (Array.isArray(v)) {
    nodes.set(path, v);
    if (!v.length) out.set(path, EMPTY_ARRAY);
    v.forEach((x, i) => leaves(x, `${path}[${i}]`, out, nodes));
  } else if (v && typeof v === 'object') {
    nodes.set(path, v);
    const keys = Object.keys(v);
    if (!keys.length) out.set(path, EMPTY_OBJECT);
    for (const k of keys) leaves(v[k], path === '' && /^[A-Za-z_$][\w$]*$/.test(k) ? k : path + segment(k), out, nodes);
  } else {
    out.set(path, v);
  }
  return Object.assign(out, { nodes });
}

/** A value as the report prints it; an absent leaf shows the array or object that stands at its path, if any. */
const show = (v, nodes, path) =>
  isBits(v)
    ? `${fromBits(v)} (${v})`
    : v !== undefined
      ? typeof v === 'symbol'
        ? v.description
        : JSON.stringify(v)
      : nodes.has(path)
        ? JSON.stringify(nodes.get(path))
        : '(absent)';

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
    } else if (typeof va === 'symbol' || typeof vb === 'symbol') {
      if (va === vb) continue;
    } else if (va !== undefined && vb !== undefined && JSON.stringify(va) === JSON.stringify(vb)) {
      continue;
    }
    first = { line: k + 1, step: a[k].step ?? k + 1, field: f, a: show(va, la.nodes, f), b: show(vb, lb.nodes, f) };
    break;
  }
  if (!first) matched++;
}

const before = largest.step === null ? 'none' : `${largest.diff} (step ${largest.step}, ${largest.field})`;
if (first) {
  console.log(`difference at step ${first.step} (line ${first.line}), field ${first.field}:`);
  console.log(`  ${fileA}: ${first.a}`);
  console.log(`  ${fileB}: ${first.b}`);
  console.log(`steps matched before it: ${matched}; largest continuous difference before it: ${before}`);
  process.exit(1);
}
if (a.length !== b.length) {
  console.log(`difference in length: ${fileA} has ${a.length} steps, ${fileB} ${b.length}; the first ${matched} agree`);
  console.log(`largest continuous difference: ${before}`);
  process.exit(1);
}
console.log(`no difference, ${matched} steps (largest continuous difference: ${before})`);
