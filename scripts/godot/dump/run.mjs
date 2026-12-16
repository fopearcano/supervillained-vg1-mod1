/**
 * npm run godot:dump [-- --only=<area,...>] [-- --no-readback]   fixtures and config.gd from the TS
 * npm run godot:dump:check [-- --only=<area,...>]                 the same compared with what is committed (exit 1)
 *
 * docs/godot-port/phases/01-foundations.md ("Outputs") and README.md, section 6, tier 1. The TS game runs in the
 * deterministic harness (scripts/harness.mjs: the Vite dev server, Playwright Chromium, Math.random seeded with 1, the
 * fixed clock, the game's loop stopped once it has booted). Each scripts/godot/dump/<area>.dump.ts asked for (all by
 * default) is imported in that page (`await import('/scripts/godot/dump/<area>.dump.ts')`, no change to src/) and its
 * `dump()` returns fixtures (`_lib.ts`), written as godot/tests/fixtures/<area>/<name>.json. A pure dump may run in
 * Node instead: `<area>.node.dump.ts`, imported through Vite's ssrLoadModule (a Vite server in middleware mode, so its
 * imports resolve as in the page; it must not touch the page or PIXI). A dump that needs `vi.mock` runs under Vitest:
 * `<area>.vitest.dump.ts`, run as `vitest run --config scripts/godot/vitest.dump.config.ts <file>` with SV_DUMP_OUT
 * naming a JSON file, into which its one test writes `{ "fixtures": [...], "log": [...] }` (the log is printed here).
 * An area may also have script producers (SCRIPT_DUMPS: a Node module whose `dump()` gives fixtures, run with the area):
 * `campaign` has scripts/godot/chapter_strings.mjs (the chapters' string literals) beside its Vitest dump. An area may
 * have a dump of each kind; they always run together, and a fixture made twice is refused.
 * A fixture's name may hold folders (`skeleton/1.1`: godot/tests/fixtures/campaign/skeleton/1.1.json, INDEX key
 * "campaign/skeleton/1.1", `Fixtures.load("campaign/skeleton/1.1")`); an area's files are walked recursively.
 *
 * The area `config` also writes godot/src/config/config.gd (scripts/godot/gen_config.ts, run in the page on the live
 * config) and then asks Godot which leaves it reads back to other bits (godot/tools/config_readback.gd, after an
 * import): those join scripts/godot/config_quotients.json and config.gd is written again with them as exact
 * quotients. `--check` needs no Godot: the TS values and the committed list give the text.
 *
 * A dump may also make data files (`_lib.ts`, `dataFile`: the game's data exported from the TS, README section 7), written
 * as godot/data/<path>.json: one JSON object, "source" then the payload's keys, one top-level key to a line and a big
 * table one entry to a line (`serializeData`); not in INDEX.json, over 1 MB refused like a fixture. A file under
 * godot/data/ that no dump made is stale (godot/data/tools.json excepted: phase 16 writes it), checked in a run of every
 * area and in any run whose areas made a data file (only the area `data` makes them now: a second area making data
 * files would have to be run with it).
 *
 * godot/tests/fixtures/INDEX.json notes each fixture's area, name, source and the commit it was dumped at (kept while
 * the fixture does not change); `--check` ignores the commits. A fixture holds no commit id. A fixture over 1 MB is
 * refused (README, section 6: binary, or regenerated from a seed on both sides); a binary one (`_lib.ts`, `binary`) is
 * its small .json (the layout) and <name>.bin (little-endian float64s, `Fixtures.doubles("<area>/<name>.bin")`).
 *
 * What is stale: a fixture that differs or is missing, a file in an area's folder that no dump made, an INDEX entry
 * that differs, is missing or names a fixture no dump makes, config.gd, config_quotients.json naming leaves the config
 * no longer has (or not sorted and unique). A run of every area (no --only) also covers what lies outside the dumps'
 * areas: a folder of an area with no dump, a file at the fixtures' root other than INDEX.json, their INDEX entries.
 * `godot:dump` removes what is stale; `--check` lists it and exits 1.
 *
 * SV_DUMP_PORT: the dev server's port (5230 by default; the playtest uses 5196, the locks 5400 on).
 */
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { launchBrowser, openStepped, startServer, stopServer } from '../../harness.mjs';

const DUMP_DIR = 'scripts/godot/dump';
const FIXTURES = 'godot/tests/fixtures';
const INDEX = join(FIXTURES, 'INDEX.json');
const DATA = 'godot/data';
/** Files under godot/data/ that no dump makes and that are not stale: written by the Godot game (phase 16). */
const DATA_KEPT = new Set([join(DATA, 'tools.json')]);
/** A data table whose JSON is longer than this is written one entry to a line. */
const DATA_SPLIT = 100;
const CONFIG_GD = 'godot/src/config/config.gd';
const QUOTIENTS = 'scripts/godot/config_quotients.json';
const MAX_BYTES = 1024 * 1024;
/** The Vitest configuration of the `*.vitest.dump.ts` dumps. */
const VITEST_CONFIG = 'scripts/godot/vitest.dump.config.ts';
/** Script producers: an area's extra fixtures, made by a Node module's `dump()` whenever the area runs. */
const SCRIPT_DUMPS = [{ area: 'campaign', file: 'scripts/godot/chapter_strings.mjs' }];
const PORT = Number(process.env.SV_DUMP_PORT ?? 5230);

const argv = process.argv.slice(2);
const CHECK = argv.includes('--check');
const READBACK = !argv.includes('--no-readback');
const onlyArg = argv.find((a) => a.startsWith('--only='));
const ONLY = onlyArg ? new Set(onlyArg.slice('--only='.length).split(',').filter(Boolean)) : null;

if (!existsSync('package.json') || !existsSync(DUMP_DIR)) {
  console.error('dump: run from the repository root (npm run godot:dump)');
  process.exit(2);
}

/**
 * The dumps on disk: { area, file, kind: 'page' | 'node' | 'vitest' } (`<area>.dump.ts`, `<area>.node.dump.ts`,
 * `<area>.vitest.dump.ts`), then the script producers ({ ..., kind: 'script' }).
 */
function listDumps() {
  const out = [];
  for (const f of readdirSync(DUMP_DIR).sort()) {
    if (f.startsWith('_')) continue;
    const kind = f.endsWith('.node.dump.ts') ? 'node' : f.endsWith('.vitest.dump.ts') ? 'vitest' : f.endsWith('.dump.ts') ? 'page' : null;
    if (!kind) continue;
    const area = f.slice(0, -(kind === 'page' ? '.dump.ts' : `.${kind}.dump.ts`).length);
    if (!/^[a-z0-9_]+$/.test(area)) throw new Error(`dump: ${f}: an area is lower_snake_case`);
    out.push({ area, file: f, kind });
  }
  // An area may have a dump of each kind (a page dump beside a Vitest dump) and script producers: they always run
  // together (--only names areas), and a fixture two of them make is refused (`take`).
  const areas = out.map((d) => d.area);
  for (const s of SCRIPT_DUMPS) {
    if (!areas.includes(s.area)) throw new Error(`dump: ${s.file} makes fixtures of ${s.area}, an area with no dump`);
    out.push({ ...s, kind: 'script' });
  }
  return out;
}

/** A fixture as its file holds it: the source, then the cases, one to a line (an array's items, an object's keys). */
function serialize(f) {
  const head = `{"source":${JSON.stringify(f.source)},"cases":`;
  const c = f.cases;
  if (Array.isArray(c)) return c.length ? `${head}[\n${c.map((x) => JSON.stringify(x)).join(',\n')}\n]}\n` : `${head}[]}\n`;
  if (c && typeof c === 'object') {
    const keys = Object.keys(c);
    return keys.length ? `${head}{\n${keys.map((k) => `${JSON.stringify(k)}:${JSON.stringify(c[k])}`).join(',\n')}\n}}\n` : `${head}{}}\n`;
  }
  return `${head}${JSON.stringify(c)}}\n`;
}

/**
 * A data file as its file holds it: `{"source": ..., ...value}`, one top-level key to a line; a top-level array or
 * object whose JSON is over DATA_SPLIT characters one entry to a line (a map's rows, the manifest's characters).
 */
function serializeData(f) {
  const lines = [`{"source":${JSON.stringify(f.source)}`];
  for (const [k, v] of Object.entries(f.value)) {
    const flat = JSON.stringify(v);
    const key = JSON.stringify(k);
    if (flat.length > DATA_SPLIT && Array.isArray(v) && v.length) {
      lines.push(`${key}:[\n${v.map((x) => JSON.stringify(x)).join(',\n')}\n]`);
    } else if (flat.length > DATA_SPLIT && v && typeof v === 'object' && !Array.isArray(v) && Object.keys(v).length) {
      lines.push(`${key}:{\n${Object.entries(v).map(([kk, x]) => `${JSON.stringify(kk)}:${JSON.stringify(x)}`).join(',\n')}\n}`);
    } else {
      lines.push(`${key}:${flat}`);
    }
  }
  return `${lines.join(',\n')}\n}\n`;
}

/** Every file under a folder (recursively), as paths joined to it. */
function filesUnder(dir) {
  if (!existsSync(dir)) return [];
  const out = [];
  for (const f of readdirSync(dir).sort()) {
    const p = join(dir, f);
    if (statSync(p).isDirectory()) out.push(...filesUnder(p));
    else out.push(p);
  }
  return out;
}

/** Removes the empty folders under a folder (not the folder itself). */
function pruneEmpty(dir) {
  if (!existsSync(dir)) return;
  for (const f of readdirSync(dir)) {
    const p = join(dir, f);
    if (!statSync(p).isDirectory()) continue;
    pruneEmpty(p);
    if (readdirSync(p).length === 0) rmSync(p, { recursive: true });
  }
}

function git(...args) {
  const r = spawnSync('git', args, { encoding: 'utf8' });
  return r.status === 0 ? r.stdout.trim() : '';
}

function readJson(path, fallback) {
  return existsSync(path) ? JSON.parse(readFileSync(path, 'utf8')) : fallback;
}

/** A file's bytes as made (text or a binary fixture's Buffer) equal what is on disk. */
function same(path, data) {
  return existsSync(path) && statSync(path).isFile() && readFileSync(path).equals(Buffer.isBuffer(data) ? data : Buffer.from(data, 'utf8'));
}

/** Runs Godot (headless, under timeout); returns its output; throws on a non-zero exit. */
function godot(args, what) {
  const r = spawnSync('timeout', ['900', 'godot', '--headless', '--path', 'godot', ...args], { encoding: 'utf8', maxBuffer: 64 << 20 });
  if (r.status !== 0) throw new Error(`dump: ${what} failed (exit ${r.status}):\n${(r.stdout + r.stderr).split('\n').slice(-30).join('\n')}`);
  return r.stdout + r.stderr;
}

/** Godot's read-back of config.gd: the leaves whose value differs from the config fixture's bits. */
function readback() {
  godot(['--import'], 'the Godot import');
  const out = godot(['-s', 'res://tools/config_readback.gd'], 'config_readback.gd');
  const m = /READBACK_BEGIN\n([\s\S]*?)\nREADBACK_END/.exec(out);
  if (!m) throw new Error(`dump: config_readback.gd printed no result:\n${out.split('\n').slice(-30).join('\n')}`);
  const r = JSON.parse(m[1]);
  if (r.errors.length) throw new Error(`dump: config.gd does not hold the config fixture:\n${r.errors.slice(0, 20).join('\n')}`);
  return r.differ;
}

const dumps = listDumps().filter((d) => !ONLY || ONLY.has(d.area));
if (ONLY) {
  const unknown = [...ONLY].filter((a) => !dumps.some((d) => d.area === a));
  if (unknown.length) {
    console.error(`dump: no dump for ${unknown.join(', ')}`);
    process.exit(2);
  }
}
const withConfig = dumps.some((d) => d.area === 'config');

/** Everything made: path -> text (a binary fixture's .bin: a Buffer). */
const made = new Map();
/** INDEX entries made: "<area>/<name>" -> { area, name, source }. */
const entries = new Map();
const errors = [];
let quotients = readJson(QUOTIENTS, []);
const quotients0 = JSON.stringify(quotients);
let server = null;
let browser = null;
let page = null;
let code = 0;

/** Data files made: path -> { area, data }. */
const dataMade = new Map();

function take(area, list, file) {
  if (!Array.isArray(list)) throw new Error(`dump: ${file}: dump() must return an array of fixtures`);
  for (const f of list) {
    if (f && typeof f === 'object' && 'data' in f) {
      if (typeof f.data !== 'string' || !/^[A-Za-z0-9_]+(\/[A-Za-z0-9_]+)*$/.test(f.data)) throw new Error(`dump: ${file}: bad data file path ${f.data}`);
      if (!f.value || typeof f.value !== 'object' || Array.isArray(f.value)) throw new Error(`dump: ${file}: data file ${f.data}: its value is an object`);
      const path = join(DATA, `${f.data}.json`);
      if (DATA_KEPT.has(path)) throw new Error(`dump: ${file}: ${path} is written by the Godot game, not by a dump`);
      if (made.has(path)) throw new Error(`dump: data file ${f.data} made twice`);
      const text = serializeData(f);
      if (Buffer.byteLength(text) > MAX_BYTES) throw new Error(`dump: data file ${f.data} is ${Buffer.byteLength(text)} bytes: over 1 MB, split it`);
      made.set(path, text);
      dataMade.set(path, { area, data: f.data });
      continue;
    }
    if (f.area !== area) throw new Error(`dump: ${file} made a fixture of area ${f.area}`);
    if (!/^[a-z0-9_.-]+(\/[a-z0-9_.-]+)*$/.test(f.name) || f.name.split('/').some((p) => /^\.+$/.test(p))) throw new Error(`dump: ${file}: bad fixture name ${f.name}`);
    const key = `${f.area}/${f.name}`;
    if (entries.has(key)) throw new Error(`dump: ${key} made twice`);
    const text = serialize(f);
    if (Buffer.byteLength(text) > MAX_BYTES) throw new Error(`dump: ${key} is ${Buffer.byteLength(text)} bytes: over 1 MB, make it binary or seeded (README, section 6)`);
    made.set(join(FIXTURES, f.area, `${f.name}.json`), text);
    if (f.bin !== undefined) {
      if (typeof f.bin !== 'string') throw new Error(`dump: ${key}: bin is the base64 of its float64s (_lib.ts, binary)`);
      made.set(join(FIXTURES, f.area, `${f.name}.bin`), Buffer.from(f.bin, 'base64'));
    }
    entries.set(key, { area: f.area, name: f.name, source: f.source });
  }
}

try {
  const pageDumps = dumps.filter((d) => d.kind === 'page');
  if (pageDumps.length || withConfig) {
    server = await startServer(PORT);
    browser = await launchBrowser();
    page = await openStepped(browser, { port: PORT, seed: 1, onError: (e) => errors.push(e) });
  }
  const configText = async (list) => page.evaluate(async (q) => (await import('/scripts/godot/gen_config.ts')).configText(q), list);
  if (withConfig) {
    const paths = new Set(await page.evaluate(async () => (await import('/scripts/godot/gen_config.ts')).configPaths()));
    // Leaves that no longer exist leave the list, which is kept sorted and unique (a check fails otherwise: stale).
    quotients = [...new Set(quotients.filter((p) => paths.has(p)))].sort();
    made.set(CONFIG_GD, await configText(quotients));
  }
  for (const d of pageDumps) {
    process.stdout.write(`dump: ${d.area} (page)\n`);
    const list = await page.evaluate(async (url) => (await import(url)).dump(), `/${DUMP_DIR}/${d.file}`);
    take(d.area, list, d.file);
  }
  for (const d of dumps.filter((x) => x.kind === 'vitest')) {
    process.stdout.write(`dump: ${d.area} (vitest)\n`);
    const dir = mkdtempSync(join(tmpdir(), 'sv-dump-'));
    try {
      const out = join(dir, 'out.json');
      const r = spawnSync(process.execPath, ['node_modules/vitest/vitest.mjs', 'run', '--config', VITEST_CONFIG, `${DUMP_DIR}/${d.file}`], {
        encoding: 'utf8',
        env: { ...process.env, SV_DUMP_OUT: resolve(out) },
        maxBuffer: 64 << 20,
      });
      if (r.status !== 0 || !existsSync(out)) throw new Error(`dump: ${d.file} failed (exit ${r.status}):\n${(r.stdout + r.stderr).split('\n').slice(-40).join('\n')}`);
      const { fixtures, log } = JSON.parse(readFileSync(out, 'utf8'));
      for (const line of log ?? []) process.stdout.write(`  ${line}\n`);
      take(d.area, fixtures, d.file);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  }
  for (const d of dumps.filter((x) => x.kind === 'script')) {
    process.stdout.write(`dump: ${d.area} (${d.file})\n`);
    const mod = await import(pathToFileURL(resolve(d.file)).href);
    take(d.area, await mod.dump(), d.file);
  }
  const nodeDumps = dumps.filter((d) => d.kind === 'node');
  if (nodeDumps.length) {
    const { createServer } = await import('vite');
    const vite = await createServer({ server: { middlewareMode: true, hmr: false, watch: null }, appType: 'custom', logLevel: 'error' });
    try {
      for (const d of nodeDumps) {
        process.stdout.write(`dump: ${d.area} (node)\n`);
        const mod = await vite.ssrLoadModule(`/${DUMP_DIR}/${d.file}`);
        take(d.area, await mod.dump(), d.file);
      }
    } finally {
      await vite.close();
    }
  }
  if (errors.length) throw new Error(`dump: page errors:\n${[...new Set(errors)].slice(0, 20).join('\n')}`);

  // The fixtures of the areas run that no dump made any more; in a run of every area, also what lies outside them.
  const areas = new Set(dumps.map((d) => d.area));
  /** An area this run answers for: the areas run, or every area when no --only narrows it (a dump deleted, say). */
  const inScope = (area) => !ONLY || areas.has(area);
  const stale = [];
  for (const area of areas) {
    for (const p of filesUnder(join(FIXTURES, area))) if (!made.has(p)) stale.push(p);
  }
  if (!ONLY && existsSync(FIXTURES)) {
    for (const f of readdirSync(FIXTURES)) {
      const p = join(FIXTURES, f);
      if (p === INDEX || areas.has(f)) continue;
      stale.push(p);
    }
  }

  // The data files no dump made: in a run of every area, or when the areas run made data files.
  if (!ONLY || dataMade.size) {
    for (const p of filesUnder(DATA)) if (!made.has(p) && !DATA_KEPT.has(p)) stale.push(p);
  }

  const index = readJson(INDEX, { fixtures: {} });
  const nextIndex = { fixtures: {} };
  for (const [key, e] of Object.entries(index.fixtures)) if (!inScope(e.area)) nextIndex.fixtures[key] = e;
  const head = git('rev-parse', 'HEAD');
  /** INDEX.json as a dump writes it: the entries out of this run's scope as they are, the made ones with `commit(key)`. */
  const indexText = (commit) => {
    const fixtures = { ...nextIndex.fixtures };
    for (const [key, e] of entries) fixtures[key] = { ...e, commit: commit(key) };
    return JSON.stringify({ fixtures: Object.fromEntries(Object.entries(fixtures).sort(([a], [b]) => (a < b ? -1 : 1))) }, null, 1) + '\n';
  };

  if (CHECK) {
    const differ = [];
    for (const [path, data] of made) if (!same(path, data)) differ.push(path);
    if (withConfig && JSON.stringify(quotients) !== quotients0) differ.push(`${QUOTIENTS} (names leaves the config no longer has, or is not sorted and unique)`);
    for (const [key, e] of entries) {
      const old = index.fixtures[key];
      if (!old || old.area !== e.area || old.name !== e.name || old.source !== e.source) differ.push(`${INDEX} (${key})`);
    }
    for (const [key, e] of Object.entries(index.fixtures)) if (inScope(e.area) && !entries.has(key)) differ.push(`${INDEX} (${key}: no dump makes it)`);
    // The rest of INDEX.json as a dump would write it (sorted, every entry with a commit: a merge can leave it otherwise).
    if (!differ.some((p) => p.startsWith(INDEX)) && !same(INDEX, indexText((key) => index.fixtures[key]?.commit ?? '(none)'))) {
      differ.push(`${INDEX} (not as a dump writes it: its order, its form or an entry without a commit)`);
    }
    differ.push(...stale.map((p) => `${p} (no dump makes it)`));
    if (differ.length) {
      console.error(`dump:check: stale (run npm run godot:dump):\n  ${differ.join('\n  ')}`);
      code = 1;
    } else {
      console.log(`dump:check: ${entries.size} fixtures${dataMade.size ? `, ${dataMade.size} data files` : ''}${withConfig ? ' and config.gd' : ''} up to date`);
    }
  } else {
    /** The files this run changed (a fixture that did not change keeps the commit it was dumped at). */
    const changed = new Set();
    for (const [path, data] of made) {
      if (same(path, data)) continue;
      mkdirSync(dirname(path), { recursive: true });
      writeFileSync(path, data);
      changed.add(path);
    }
    const written = changed.size;
    for (const p of stale) rmSync(p, { recursive: true });
    if (stale.some((p) => p.startsWith(DATA + '/'))) pruneEmpty(DATA);
    for (const area of areas) pruneEmpty(join(FIXTURES, area));
    const text = indexText((key) => {
      const e = entries.get(key);
      const old = index.fixtures[key];
      const base = join(FIXTURES, e.area, e.name);
      const kept = old && old.source === e.source && old.commit && !changed.has(`${base}.json`) && !changed.has(`${base}.bin`);
      return kept ? old.commit : head;
    });
    if (!same(INDEX, text)) writeFileSync(INDEX, text);
    console.log(`dump: ${entries.size} fixtures${dataMade.size ? `, ${dataMade.size} data files` : ''} (${written} written${stale.length ? `, ${stale.length} stale removed` : ''})`);

    if (withConfig && READBACK) {
      let differ = readback();
      const grew = differ.filter((p) => !quotients.includes(p));
      if (grew.length) {
        quotients = [...new Set([...quotients, ...grew])].sort();
        writeFileSync(CONFIG_GD, await configText(quotients));
        differ = readback();
        if (differ.length) throw new Error(`dump: Godot still reads these config leaves to other bits, quotients and all: ${differ.join(', ')}`);
      } else if (differ.length) {
        throw new Error(`dump: Godot reads these quotient leaves to other bits: ${differ.join(', ')}`);
      }
      console.log(`dump: config.gd read back by Godot: every leaf exact; ${quotients.length} written as quotients${grew.length ? ` (${grew.length} new: ${grew.join(', ')})` : ''}`);
    }
    if (JSON.stringify(quotients) !== quotients0) writeFileSync(QUOTIENTS, JSON.stringify(quotients, null, 1) + '\n');
  }

} catch (err) {
  console.error(err instanceof Error ? err.message : err);
  code = 1;
} finally {
  if (browser) await browser.close();
  if (server) stopServer(server);
}
process.exit(code);
