/**
 * Compares two playtest reports (scripts/playtest.mjs's format: the TS's, and the Godot runner's from phase 09,
 * godot/src/automation/playtest.gd) at the level of outcomes (docs/godot-port/README.md, section 6, tier 3):
 *
 *   npm run godot:compare-playtest -- build/PLAYTEST-1.md docs/baselines/playtest-first.md [--only=1.1-1.5] [--noise=<ids>]
 *
 * Per sub-level (a row of the report's sub-level table), equal: finished (no "FAIL: not finished"), restarts, caught,
 * nerve, the mini-game results, the meters (each number compared as a number: a whole one exactly, any other within
 * 1e-6), the forage and the notes; the seconds (s, walk, mini) within 1 s. Per level played whole in both (a row of the
 * level table whose sub-levels are all compared): scenes exactly, the seconds within 1 s, the notes. The ending
 * ("Ending reached: ...") when the comparison covers the whole report (no --only). The rules hold in the first report
 * (the candidate): every compared level's action time at or over the minimum (no "SHORT"), every sub-level finished, no
 * flagged sub-level, no page errors.
 *
 * --only=<from>-<to> (or a comma list of ids and ranges): only those sub-levels (the ported levels: the baseline holds
 *   the whole campaign); the header's totals are then not compared.
 * --noise=<ids> (comma list): sub-levels held to tier 3 by the traces (float noise at a boundary shifted the random
 *   stream, docs/godot-port/STATUS.md); one stream runs through a playtest, so every sub-level from the first of them on
 *   is compared the same way: only finished, the mini-game results and the meters (and the ending) must be equal there,
 *   and the other differences are listed for the owner instead of failing.
 *
 * Prints a table of the differences (sub-level, field, the report's value, the baseline's, FAIL or noise) and the rules'
 * failures. Exit 0 when nothing fails, 1 when something does, 2 on bad input (a file missing, no sub-level table).
 */
import { readFileSync } from 'node:fs';

const argv = process.argv.slice(2);
const files = argv.filter((a) => !a.startsWith('--'));
const opt = Object.fromEntries(argv.filter((a) => a.startsWith('--')).map((a) => {
  const [k, ...v] = a.slice(2).split('=');
  return [k, v.join('=')];
}));
if (files.length !== 2) {
  console.error('usage: npm run godot:compare-playtest -- <report> <baseline> [--only=1.1-1.5] [--noise=<ids>]');
  process.exit(2);
}
const TOLERANCE = 1e-6;

/** A sub-level id as a sortable pair ("7.10" after "7.9"). */
function key(id) {
  const [a, b] = id.split('.').map(Number);
  return [a, b ?? 0];
}
function before(a, b) {
  const [x, y] = key(a);
  const [u, v] = key(b);
  return x < u || (x === u && y < v);
}

/** The ids --only names: "1.1-1.5", "1.1,1.3", "2.1-2.3,3.1". Null: every id. */
function onlyFilter(spec) {
  if (!spec) return null;
  const parts = spec.split(',').map((p) => p.trim()).filter(Boolean);
  return (id) => parts.some((p) => {
    const [from, to] = p.split('-');
    if (to === undefined) return id === from;
    return !before(id, from) && !before(to, id);
  });
}

function read(path) {
  let text;
  try {
    text = readFileSync(path, 'utf8');
  } catch (err) {
    console.error(`compare_playtest: ${path}: ${err instanceof Error ? err.message : err}`);
    process.exit(2);
  }
  const cells = (line) => line.split('|').slice(1, -1).map((c) => c.trim());
  const lines = text.split('\n');
  const subs = new Map();
  const levels = new Map();
  let table = '';
  for (const line of lines) {
    if (line.startsWith('| Sub |')) table = 'sub';
    else if (line.startsWith('| Level |')) table = 'level';
    else if (!line.startsWith('|')) table = '';
    else if (/^\|[-| ]+\|$/.test(line)) continue;
    else if (table === 'sub') {
      const [id, s, walk, mini, restarts, caught, nerve, minis, meters, forage, notes] = cells(line);
      subs.set(id, { id, s, walk, mini, restarts, caught, nerve, minis, meters, forage, notes });
    } else if (table === 'level') {
      const [level, scenes, s, walk, mini, action, notes] = cells(line);
      levels.set(level, { level, scenes, s, walk, mini, action, notes });
    }
  }
  if (!subs.size) {
    console.error(`compare_playtest: ${path}: no sub-level table`);
    process.exit(2);
  }
  const head = (re) => (text.match(re) ?? [])[1] ?? null;
  return {
    path,
    subs,
    levels,
    ending: head(/Ending reached: ([^.\n]*)\./),
    fails: head(/Sub-levels not finished: (\d+)\./),
    flagged: head(/Flagged: (\d+)\./),
    pageErrors: head(/Page errors: (\d+)\./),
    draws: head(/Math\.random draws: (\d+)\./),
    gameTime: head(/Game time ([\d.]+) min/),
    foraging: head(/Foraging: ([^\n]*)/),
  };
}

const report = read(files[0]);
const base = read(files[1]);
const only = onlyFilter(opt.only);
const noiseIds = (opt.noise ?? '').split(',').map((s) => s.trim()).filter(Boolean);
// The first sub-level held to tier 3: it and every one after it in the run are compared on outcomes only.
const firstNoise = noiseIds.length ? noiseIds.reduce((a, b) => (before(b, a) ? b : a)) : null;
const isNoise = (id) => firstNoise !== null && !before(id, firstNoise);

const diffs = [];
const add = (sub, field, got, want, hard) => diffs.push({ sub, field, got, want, kind: hard ? 'FAIL' : 'noise' });

/** Two numbers as printed: a whole one exactly, any other within TOLERANCE. */
function sameNumber(a, b) {
  const x = Number(a);
  const y = Number(b);
  if (Number.isNaN(x) || Number.isNaN(y)) return a === b;
  if (Number.isInteger(x) && Number.isInteger(y)) return x === y;
  return Math.abs(x - y) <= TOLERANCE;
}
const within = (a, b, tol) => (a === '-' || b === '-' ? a === b : Math.abs(Number(a) - Number(b)) <= tol);
const finished = (r) => !/FAIL: not finished/.test(r.notes);

const ids = [...new Set([...report.subs.keys(), ...base.subs.keys()])].filter((id) => !only || only(id)).sort((a, b) => (before(a, b) ? -1 : before(b, a) ? 1 : 0));
for (const id of ids) {
  const r = report.subs.get(id);
  const b = base.subs.get(id);
  if (!r || !b) {
    add(id, 'row', r ? 'present' : 'missing', b ? 'present' : 'missing', true);
    continue;
  }
  const noise = isNoise(id);
  // Outcomes: equal everywhere.
  if (finished(r) !== finished(b)) add(id, 'finished', finished(r), finished(b), true);
  if (r.minis !== b.minis) add(id, 'mini-games', r.minis, b.minis, true);
  const rm = r.meters.split('/');
  const bm = b.meters.split('/');
  if (rm.length !== bm.length || rm.some((v, k) => !sameNumber(v, bm[k]))) add(id, 'meters', r.meters, b.meters, true);
  // The rest: equal, or listed as noise where the stream may have shifted.
  for (const f of ['restarts', 'caught', 'nerve', 'forage', 'notes']) if (r[f] !== b[f]) add(id, f, r[f], b[f], !noise);
  for (const f of ['s', 'walk', 'mini']) if (!within(r[f], b[f], 1)) add(id, `${f} (s)`, r[f], b[f], !noise);
}

// The levels whose every sub-level is compared (and present in both).
const compared = new Set(ids);
for (const [lv, r] of report.levels) {
  const b = base.levels.get(lv);
  const subsOf = (rep) => [...rep.subs.keys()].filter((id) => id.split('.')[0] === lv);
  const whole = [...subsOf(report), ...subsOf(base)].every((id) => compared.has(id));
  if (!whole) continue;
  if (!b) {
    add(`level ${lv}`, 'row', 'present', 'missing', true);
    continue;
  }
  const noise = subsOf(base).some(isNoise);
  if (r.scenes !== b.scenes) add(`level ${lv}`, 'scenes', r.scenes, b.scenes, true);
  for (const f of ['s', 'walk', 'mini', 'action']) if (!within(r[f], b[f], 1)) add(`level ${lv}`, `${f} (s)`, r[f], b[f], !noise);
  if (r.notes !== b.notes) add(`level ${lv}`, 'notes', r.notes, b.notes, !noise);
}

if (!only) {
  if (report.ending !== base.ending) add('ending', 'ending', report.ending, base.ending, true);
  const noisy = firstNoise !== null;
  if (report.foraging !== base.foraging) add('header', 'foraging', report.foraging, base.foraging, !noisy);
  if (!within(report.gameTime ?? '-', base.gameTime ?? '-', 0.1)) add('header', 'game time (min)', report.gameTime, base.gameTime, !noisy);
}

// The rules, in the candidate report.
const rules = [];
for (const id of ids) {
  const r = report.subs.get(id);
  if (!r) continue;
  if (!finished(r)) rules.push(`${id}: not finished`);
  else if (r.notes !== 'ok' && !/Green Zone walk/.test(r.notes)) rules.push(`${id}: flagged (${r.notes})`);
}
for (const [lv, r] of report.levels) {
  if (only && ![...report.subs.keys()].filter((id) => id.split('.')[0] === lv).every((id) => compared.has(id))) continue;
  if (/SHORT/.test(r.notes)) rules.push(`level ${lv}: ${r.notes}`);
}
if (report.pageErrors !== '0') rules.push(`page errors: ${report.pageErrors}`);

const fails = diffs.filter((d) => d.kind === 'FAIL').length + rules.length;
console.log(`compare_playtest: ${report.path} against ${base.path}${opt.only ? ` (only ${opt.only})` : ''}${firstNoise ? ` (noise from ${firstNoise})` : ''}`);
console.log(`  ${ids.length} sub-levels compared; Math.random draws ${report.draws ?? '-'} against ${base.draws ?? '-'} (the whole run: not compared)`);
if (diffs.length) {
  console.log('');
  console.log('| Sub | Field | Report | Baseline | Kind |');
  console.log('|-----|-------|--------|----------|------|');
  for (const d of diffs) console.log(`| ${d.sub} | ${d.field} | ${d.got} | ${d.want} | ${d.kind} |`);
}
if (rules.length) {
  console.log('');
  console.log('Rules broken in the report:');
  for (const r of rules) console.log(`  ${r}`);
}
console.log('');
console.log(fails ? `compare_playtest: ${fails} failing difference(s)` : diffs.length ? `compare_playtest: no failing difference (${diffs.length} listed as noise)` : 'compare_playtest: no difference');
process.exit(fails ? 1 : 0);
