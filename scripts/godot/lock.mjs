/**
 * The Godot port's locks (docs/godot-port/phases/15-locks-screens.md, step D): scripts/lock.mjs for the Godot game. Proof
 * that a change meant to change nothing (a speed-up, a tidy-up) changed nothing the game does or shows: every lock runs
 * in Godot's own deterministic harness (the runners of godot/src/automation/: Math.random seeded with 1, the clock fixed,
 * time stepped by the runner only, audio locked, a 400 x 860 window), so the same code gives the same output byte for
 * byte, and is compared with docs/baselines-godot/ (docs/baselines-godot/README.md has the rules).
 *
 * - playtest: `npm run godot:playtest` with the TS lock's options (skill 0.7, ending knight, seed 1; choices "first"
 *   and "random") gives the same report.
 * - save: the saved data (campaign, settings, records) at the end of those two runs is the same.
 * - pixels: every capture of the lock list (godot/src/automation/captures.gd, scripts/lockCaptures.mjs recipe for
 *   recipe), taken under Xvfb with OpenGL 3 (llvmpipe), hashes the same (SHA-256 of the PNG), with the same number of
 *   Math.random draws up to each shot.
 *
 *   npm run godot:lock -- record [playtest|save|pixels]   write the baselines into docs/baselines-godot/
 *   npm run godot:lock -- check  [playtest|save|pixels]   compare with the baselines (exit 1 on a change)
 *   npm run godot:lock -- prove  [playtest|save|pixels]   run twice and compare the two runs (the harness check; the
 *                                                         baselines are not touched)
 *   npm run godot:lock -- check pixels --only title,glossary   some captures only (a shot's name or a capture's id)
 *
 * `save` comes with `playtest` (the same runs). SV_LOCK_JOBS (default 2): how many captures run at once (each Godot run
 * has its own XDG_DATA_HOME, so their user:// storages never meet; the images do not depend on it). The renderer each
 * run drew with (the engine's "OpenGL API ... Using Device ..." line) is written into renderer.txt: a check on another
 * renderer says so (the images are that renderer's: record again on this machine, README). Run npm run godot:prepare
 * first on a fresh clone; never edit godot/ while a lock runs.
 */
import { spawn, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
process.chdir(ROOT);
const BASE = join(ROOT, 'docs', 'baselines-godot');
const JOBS = Math.max(1, Number(process.env.SV_LOCK_JOBS ?? 2) || 2);
const argv = process.argv.slice(2);
const mode = argv[0];
if (!['record', 'check', 'prove'].includes(mode)) {
  console.error('usage: npm run godot:lock -- record|check|prove [playtest] [save] [pixels] [--only a,b]');
  process.exit(2);
}
const onlyAt = argv.indexOf('--only');
const ONLY = onlyAt >= 0 ? new Set((argv[onlyAt + 1] ?? '').split(',').filter(Boolean)) : null;
const named = argv.slice(1).filter((a, k, all) => !a.startsWith('--') && all[k - 1] !== '--only');
for (const n of named) {
  if (!['playtest', 'save', 'pixels'].includes(n)) {
    console.error(`godot:lock: no lock "${n}" (playtest, save, pixels)`);
    process.exit(2);
  }
}
const LOCKS = named.length ? named : ['playtest', 'save', 'pixels'];
// The TS lock's two playtests (scripts/lock.mjs PLAYTESTS), the flags written as playtest.sh takes them.
const PLAYTESTS = [
  { id: 'first', args: ['--skill=0.7', '--ending=knight', '--choice=first', '--seed=1'] },
  { id: 'random', args: ['--skill=0.7', '--ending=knight', '--choice=random', '--seed=1'] },
];
// The harness's window (scripts/harness.mjs: a 400 x 860 phone held upright), as shot.sh gives it.
const WINDOW = '400x860';
// A capture's run gives up after this long (shot.sh's 180 s, with room for a long recipe on a busy machine).
const CAPTURE_TIMEOUT_S = 300;

/** A folder of its own under the system's temporary folder. */
const scratch = (prefix) => mkdtempSync(join(tmpdir(), prefix));

/** Runs a command; resolves { code, out } (stdout and stderr together). */
function run(cmd, args, env = {}) {
  return new Promise((done) => {
    const proc = spawn(cmd, args, { env: { ...process.env, ...env }, stdio: ['ignore', 'pipe', 'pipe'] });
    let out = '';
    proc.stdout.on('data', (d) => (out += d));
    proc.stderr.on('data', (d) => (out += d));
    proc.on('exit', (code, signal) => done({ code: code ?? (signal ? 128 : 1), out }));
    proc.on('error', (e) => done({ code: 127, out: String(e) }));
  });
}

/** The lock list as the Godot game has it: [{ id, shots }] in scripts/lockCaptures.mjs's order. */
function listCaptures() {
  const r = spawnSync(
    'timeout',
    ['120', 'godot', '--headless', '--path', 'godot', '--audio-driver', 'Dummy', '--fixed-fps', '60', '--', '--runner=screens', '--list-captures'],
    { encoding: 'utf8' },
  );
  const list = [];
  for (const line of `${r.stdout}`.split('\n')) {
    const m = /^capture (\S+)((?: \S+)+)$/.exec(line.trim());
    if (m) list.push({ id: m[1], shots: m[2].trim().split(' ') });
  }
  if (!list.length) {
    console.error(`godot:lock: the screens runner listed no capture (npm run godot:prepare first?)\n${r.stdout}${r.stderr}`);
    process.exit(2);
  }
  return list;
}

/** Runs the two playtests side by side (each with a user:// of its own) into `dir`: playtest-<id>.md, save-<id>.json. */
async function runPlaytests(dir) {
  return Promise.all(
    PLAYTESTS.map(async (p) => {
      const report = join(dir, `playtest-${p.id}.md`);
      const save = join(dir, `save-${p.id}.json`);
      const xdg = scratch('sv-godot-lock-xdg-');
      const r = await run('bash', ['scripts/godot/playtest.sh', ...p.args, `--out=${report}`, `--save=${save}`], { XDG_DATA_HOME: xdg });
      rmSync(xdg, { recursive: true, force: true });
      return { id: p.id, ...r };
    }),
  );
}

/** One capture of the lock list under Xvfb into a folder of its own; resolves { shots: {name: draws}, renderer, code, out }. */
async function runCapture(c, into) {
  const xdg = scratch('sv-godot-lock-xdg-');
  const log = join(into, 'godot.log');
  const r = await run(
    'timeout',
    [
      String(CAPTURE_TIMEOUT_S),
      'xvfb-run', '-a', '-s', '-screen 0 1280x1024x24',
      'godot', '--path', 'godot', '--rendering-driver', 'opengl3', '--audio-driver', 'Dummy', '--fixed-fps', '60',
      '--resolution', WINDOW, '--log-file', log,
      '--', '--runner=screens', `--capture=${c.id}`, `--size=${WINDOW}`, `--out=${into}`,
    ],
    { XDG_DATA_HOME: xdg },
  );
  rmSync(xdg, { recursive: true, force: true });
  const shots = {};
  for (const m of r.out.matchAll(/^shot (\S+) \d+x\d+ -> .*\(draws (\d+)/gm)) shots[m[1]] = Number(m[2]);
  const renderer = /^OpenGL API .*$/m.exec(r.out)?.[0]?.trim() ?? '';
  return { ...r, shots, renderer };
}

/** Makes every capture of the lock list (or those --only names) into `dir`: the PNGs, captures.json, renderer.txt. */
async function runCaptures(dir) {
  const list = listCaptures();
  const hashes = {};
  const errors = [];
  let renderer = '';
  const work = list
    .map((c) => ({ ...c, wanted: c.shots.filter((s) => !ONLY || ONLY.has(s) || ONLY.has(c.id)) }))
    .filter((c) => c.wanted.length);
  const queue = [...work];
  const worker = async () => {
    while (queue.length) {
      const c = queue.shift();
      const into = scratch(`sv-godot-lock-${c.id}-`);
      const r = await runCapture(c, into);
      renderer ||= r.renderer;
      if (r.code !== 0) {
        const tail = r.out.split('\n').filter((l) => /^(FAIL |error logged: |screens: |runner )/.test(l)).slice(-8).join(' / ');
        errors.push(`${c.id}: exit ${r.code}${tail ? `: ${tail}` : ''}`);
        console.log(`  ${c.id} FAILED (exit ${r.code}; log ${join(into, 'godot.log')})`);
        continue;
      }
      for (const name of c.wanted) {
        const png = join(into, `${name}.png`);
        if (!existsSync(png) || !(name in r.shots)) {
          errors.push(`${c.id}: no shot ${name}`);
          continue;
        }
        const bytes = readFileSync(png);
        const hash = createHash('sha256').update(bytes).digest('hex');
        copyFileSync(png, join(dir, `${name}.png`));
        hashes[name] = `${hash} draws ${r.shots[name]}`;
        console.log(`  ${name} ${hash.slice(0, 12)} (${r.shots[name]} draws)`);
      }
      rmSync(into, { recursive: true, force: true });
    }
  };
  await Promise.all(Array.from({ length: Math.min(JOBS, work.length) }, worker));
  // Some captures only (--only): the others keep their recorded hashes.
  const file = join(dir, 'captures.json');
  const all = ONLY && existsSync(file) ? { ...JSON.parse(readFileSync(file, 'utf8')), ...hashes } : hashes;
  const order = list.flatMap((c) => c.shots).filter((n) => n in all);
  writeFileSync(file, JSON.stringify(Object.fromEntries(order.map((n) => [n, all[n]])), null, 2) + '\n');
  if (renderer) writeFileSync(join(dir, 'renderer.txt'), renderer + '\n');
  return errors;
}

/** Compares two directories of lock output; returns the differences. */
function compare(a, b) {
  const diffs = [];
  const same = (f) => existsSync(join(a, f)) && existsSync(join(b, f)) && readFileSync(join(a, f)).equals(readFileSync(join(b, f)));
  if (LOCKS.includes('playtest'))
    for (const p of PLAYTESTS)
      if (!same(`playtest-${p.id}.md`)) diffs.push(`playtest report "${p.id}" differs (${join(a, `playtest-${p.id}.md`)} vs ${join(b, `playtest-${p.id}.md`)})`);
  if (LOCKS.includes('save'))
    for (const p of PLAYTESTS)
      if (!same(`save-${p.id}.json`)) diffs.push(`saved data after "${p.id}" differs (${join(a, `save-${p.id}.json`)} vs ${join(b, `save-${p.id}.json`)})`);
  if (LOCKS.includes('pixels')) {
    const read = (d) => (existsSync(join(d, 'captures.json')) ? JSON.parse(readFileSync(join(d, 'captures.json'), 'utf8')) : {});
    const ha = read(a);
    const hb = read(b);
    // `b` is this run's folder: with --only it holds only the shots asked for.
    for (const name of Object.keys(hb)) {
      if (!(name in ha)) diffs.push(`capture ${name}: no baseline`);
      else if (ha[name] !== hb[name]) {
        const [pa, , da] = ha[name].split(' ');
        const [pb, , db] = hb[name].split(' ');
        const what = [pa !== pb && 'pixels', da !== db && `Math.random draws ${da} -> ${db}`].filter(Boolean).join(', ');
        diffs.push(`capture ${name}: ${what} differ (${join(a, name + '.png')} vs ${join(b, name + '.png')})`);
      }
    }
    if (!ONLY) for (const name of Object.keys(ha)) if (!(name in hb)) diffs.push(`capture ${name}: not made this time`);
    const ra = existsSync(join(a, 'renderer.txt')) ? readFileSync(join(a, 'renderer.txt'), 'utf8').trim() : '';
    const rb = existsSync(join(b, 'renderer.txt')) ? readFileSync(join(b, 'renderer.txt'), 'utf8').trim() : '';
    if (ra && rb && ra !== rb) console.log(`NOTE the renderers differ ("${ra}" vs "${rb}"): images are the renderer's (docs/baselines-godot/README.md)`);
  }
  return diffs;
}

/** One full run of the chosen locks into `dir`; returns the problems (failed runs). */
async function runAll(dir) {
  mkdirSync(dir, { recursive: true });
  const problems = [];
  const jobs = [];
  if (LOCKS.includes('playtest') || LOCKS.includes('save')) {
    jobs.push(
      runPlaytests(dir).then((rs) => {
        for (const r of rs) {
          const tail = r.out.split('\n').filter((l) => /Page errors|not finished|Ending reached|Error|error logged/.test(l)).join(' / ');
          console.log(`playtest "${r.id}": exit ${r.code}. ${tail}`);
          if (r.code !== 0) problems.push(`playtest "${r.id}" failed (exit ${r.code}): ${r.out.slice(-800)}`);
        }
      }),
    );
  }
  if (LOCKS.includes('pixels')) {
    jobs.push(
      runCaptures(dir).then((errors) => {
        console.log(`pixels: ${errors.length ? `${errors.length} problem(s)` : 'every capture made'}`);
        problems.push(...errors);
      }),
    );
  }
  await Promise.all(jobs);
  return problems;
}

const t0 = Date.now();
let code = 0;
if (mode === 'record') {
  const problems = await runAll(BASE);
  if (problems.length) {
    console.log('PROBLEMS (the baselines were written, but fix these first):\n' + problems.join('\n'));
    code = 1;
  } else console.log(`baselines recorded in ${BASE}/`);
} else if (mode === 'check') {
  const dir = scratch('sv-godot-lock-');
  const problems = await runAll(dir);
  const diffs = compare(BASE, dir);
  for (const d of [...problems, ...diffs]) console.log(`FAIL ${d}`);
  code = problems.length || diffs.length ? 1 : 0;
  console.log(code ? `the locks FAIL (this run: ${dir})` : 'the locks hold: identical to the baselines');
} else {
  const a = scratch('sv-godot-prove-a-');
  const b = scratch('sv-godot-prove-b-');
  // One after the other: the second run never shares the machine with the first.
  const pa = await runAll(a);
  const pb = await runAll(b);
  const diffs = compare(a, b);
  for (const d of [...pa, ...pb, ...diffs]) console.log(`FAIL ${d}`);
  code = pa.length || pb.length || diffs.length ? 1 : 0;
  console.log(code ? `NOT reproducible (runs in ${a} and ${b})` : `reproducible: the two runs are byte-identical (${a}, ${b})`);
}
console.log(`${((Date.now() - t0) / 60000).toFixed(1)} min`);
process.exit(code);
