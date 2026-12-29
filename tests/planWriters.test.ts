/**
 * The city and Venice planners and writers on the Godot game's data (phase 16 of the Godot port; docs/CITY.md,
 * docs/VENICE.md): scripts/city/{plan,write}.py and floor.mjs, scripts/venice/{plan,write}.py, vplan.py's legend and
 * catalogue.py's names. The plan made again from today's scripts writes nothing new (`write.py OUT --check`,
 * `floor.mjs OUT/paint.txt --check`); into a copy (`--root`) the writers write exactly the committed files; a moved
 * building is named by `--check`, which writes nothing; `--floors-only` (the art importer's call) writes the floor
 * designs alone; the numbers go in as the TS literal the old writers printed would have read; the planners stop,
 * naming what differs, on a catalogue or a legend that disagrees with the game's. Every run writes into a folder of
 * the system's temporary area, never into the repository.
 */
import { spawnSync } from 'node:child_process';
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { readData } from '../scripts/shared/godotData';

const REPO = join(dirname(fileURLToPath(import.meta.url)), '..');
const TMP = mkdtempSync(join(tmpdir(), 'sv-plan-writers-'));
const SLOW = 120_000;

const CITY_DATA = ['godot/data/maps/city.json', 'godot/data/plans/city.json'];
const VENICE_DATA = ['godot/data/maps/venice.json', 'godot/data/maps/stMarks.json', 'godot/data/maps/lido.json', 'godot/data/plans/venice.json'];
const MANIFESTS = ['godot/art/environment-ink/manifest.json', 'godot/art/environment-ink-vibrant/manifest.json'];
const FILES = [...CITY_DATA, ...VENICE_DATA, ...MANIFESTS];

interface Run { code: number | null; out: string; err: string }

function run(cmd: string, args: string[]): Run {
  const r = spawnSync(cmd, args, { cwd: REPO, encoding: 'utf8', maxBuffer: 64 << 20 });
  if (r.error) throw r.error;
  // Compare CLI output independent of host newlines. File comparisons below stay byte-exact.
  return { code: r.status, out: r.stdout.replaceAll('\r\n', '\n'), err: r.stderr.replaceAll('\r\n', '\n') };
}
const py = (...args: string[]): Run => run(process.platform === 'win32' ? 'python' : 'python3', ['-I', '-X', 'utf8', ...args]);
const node = (...args: string[]): Run => run(process.execPath, args);
const last = (s: string): string => s.trimEnd().split('\n').at(-1) ?? '';
const bytes = (root: string, rel: string): Buffer => readFileSync(join(root, rel));

/** A copy root holding the committed files (FILES), changed by `edit` (rel path -> new text) where given. */
function copyRoot(name: string, edit: Record<string, string> = {}): string {
  const root = join(TMP, name);
  for (const rel of FILES) {
    mkdirSync(dirname(join(root, rel)), { recursive: true });
    if (rel in edit) writeFileSync(join(root, rel), edit[rel]);
    else cpSync(join(REPO, rel), join(root, rel));
  }
  return root;
}

/** A data file reduced to its source (a writer keeps it) and a stub value. */
const stub = (rel: string): string => `${JSON.stringify({ source: JSON.parse(readFileSync(join(REPO, rel), 'utf8')).source, stub: 1 })}\n`;

/** A bank's manifest with the given floor designs emptied (their places kept), in the file's own line ends. */
function emptied(rel: string, keys: readonly string[]): string {
  const text = readFileSync(join(REPO, rel), 'utf8');
  const m = JSON.parse(text) as { floorDesigns: Record<string, { tiles: Record<string, string> }> };
  for (const k of keys) m.floorDesigns[k].tiles = {};
  const out = `${JSON.stringify(m, null, 2)}\n`;
  return text.includes('\r\n') ? out.replace(/\n/g, '\r\n') : out;
}

const CITY = join(TMP, 'city');
const VENICE = join(TMP, 'venice');

beforeAll(() => {
  const city = py('scripts/city/plan.py', CITY);
  if (city.code !== 0) throw new Error(`scripts/city/plan.py failed: ${city.err || city.out}`);
  const venice = py('scripts/venice/plan.py', VENICE);
  if (venice.code !== 0) throw new Error(`scripts/venice/plan.py failed: ${venice.err || venice.out}`);
}, SLOW);
afterAll(() => rmSync(TMP, { recursive: true, force: true }));

describe('the plans made again write nothing new', () => {
  it('the city: write.py --check, floor.mjs --check', () => {
    const w = py('scripts/city/write.py', CITY, '--check');
    expect(w.out, w.err).toBe('city: 72 rows, 660 buildings\nwould change: nothing\n');
    expect(w.code).toBe(0);
    const f = node('scripts/city/floor.mjs', join(CITY, 'paint.txt'), '--check');
    expect(f.code, f.err).toBe(0);
    expect(last(f.out)).toBe('would change: nothing');
    // the old form, OUT/city.json, is read the same
    expect(py('scripts/city/write.py', join(CITY, 'city.json'), '--check').code).toBe(0);
  }, SLOW);

  it('Venice: write.py --check', () => {
    const w = py('scripts/venice/write.py', VENICE, '--check');
    expect(w.out, w.err).toBe('would change: nothing\n');
    expect(w.code).toBe(0);
  }, SLOW);
});

describe('the writers into a copy (--root)', () => {
  it('write exactly the committed files over stubs, then find nothing to change', () => {
    const designs = ['7:city', '3:venice', '3:stMarks', '3:lido'];
    const edit: Record<string, string> = {};
    for (const rel of [...CITY_DATA, ...VENICE_DATA]) edit[rel] = stub(rel);
    for (const rel of MANIFESTS) edit[rel] = emptied(rel, designs);
    const root = copyRoot('stubs', edit);
    const c = py('scripts/city/write.py', CITY, '--check', '--root', root);
    expect([c.code, last(c.out)]).toEqual([1, `would change: ${CITY_DATA.join(', ')}`]);
    const v = py('scripts/venice/write.py', VENICE, '--check', '--root', root);
    expect([v.code, last(v.out)]).toEqual([1, `would change: ${[...VENICE_DATA, ...MANIFESTS].join(', ')}`]);
    for (const rel of FILES) expect(bytes(root, rel).equals(Buffer.from(edit[rel])), `${rel}: a --check wrote`).toBe(true);

    expect(last(py('scripts/city/write.py', CITY, '--root', root).out)).toBe(`written: ${CITY_DATA.join(', ')}`);
    expect(last(py('scripts/venice/write.py', VENICE, '--root', root).out)).toBe(`written: ${[...VENICE_DATA, ...MANIFESTS].join(', ')}`);
    expect(bytes(root, MANIFESTS[0]).equals(bytes(REPO, MANIFESTS[0]))).toBe(false); // the city's design still empty
    const f = node('scripts/city/floor.mjs', join(CITY, 'paint.txt'), '--check', '--root', root);
    expect([f.code, last(f.out)]).toEqual([1, `would change: ${MANIFESTS.join(', ')}`]);
    expect(node('scripts/city/floor.mjs', join(CITY, 'paint.txt'), '--write', '--root', root).code).toBe(0);
    for (const rel of FILES) expect(bytes(root, rel).equals(bytes(REPO, rel)), `${rel} differs from the committed file`).toBe(true);

    expect(last(py('scripts/city/write.py', CITY, '--check', '--root', root).out)).toBe('would change: nothing');
    expect(last(py('scripts/venice/write.py', VENICE, '--check', '--root', root).out)).toBe('would change: nothing');
    expect(last(node('scripts/city/floor.mjs', join(CITY, 'paint.txt'), '--check', '--root', root).out)).toBe('would change: nothing');
  }, SLOW);

  it('a building moved in the plan: --check names the stage and the plan (exit 1) and writes nothing', () => {
    const root = copyRoot('moved');
    const cityM = join(TMP, 'cityM');
    const veniceM = join(TMP, 'veniceM');
    cpSync(CITY, cityM, { recursive: true });
    cpSync(VENICE, veniceM, { recursive: true });
    const c = JSON.parse(readFileSync(join(cityM, 'city.json'), 'utf8'));
    c.buildings[0].i += 1;
    writeFileSync(join(cityM, 'city.json'), JSON.stringify(c));
    const v = JSON.parse(readFileSync(join(veniceM, 'venice.json'), 'utf8'));
    v.buildings[3].j += 1;
    writeFileSync(join(veniceM, 'venice.json'), JSON.stringify(v));
    const cw = py('scripts/city/write.py', cityM, '--check', '--root', root);
    expect([cw.code, last(cw.out)]).toEqual([1, 'would change: godot/data/maps/city.json, godot/data/plans/city.json']);
    const vw = py('scripts/venice/write.py', veniceM, '--check', '--root', root);
    expect([vw.code, last(vw.out)]).toEqual([1, 'would change: godot/data/maps/venice.json, godot/data/plans/venice.json']);
    for (const rel of FILES) expect(bytes(root, rel).equals(bytes(REPO, rel)), `${rel}: a --check wrote`).toBe(true);
  }, SLOW);

  it("--floors-only (the art importer's call: plan.py OUT --root, write.py OUT --floors-only --root) writes the designs alone", () => {
    const edit: Record<string, string> = {};
    for (const rel of VENICE_DATA) edit[rel] = stub(rel);
    for (const rel of MANIFESTS) edit[rel] = emptied(rel, ['3:venice', '3:stMarks', '3:lido']);
    const root = copyRoot('floors-only', edit);
    const out = join(TMP, 'venice-floors');
    expect(py('scripts/venice/plan.py', out, '--root', root).code).toBe(0);
    const w = py('scripts/venice/write.py', out, '--floors-only', '--root', root);
    expect([w.code, w.out]).toEqual([0, `written: ${MANIFESTS.join(', ')}\n`]);
    for (const rel of MANIFESTS) expect(bytes(root, rel).equals(bytes(REPO, rel)), rel).toBe(true);
    for (const rel of VENICE_DATA) expect(readFileSync(join(root, rel), 'utf8'), `${rel}: --floors-only wrote it`).toBe(edit[rel]);
  }, SLOW);

  it("floor.mjs reads the stage's rows from --root", () => {
    const rel = 'godot/data/maps/city.json';
    const text = readFileSync(join(REPO, rel), 'utf8');
    const at = text.indexOf(':', text.indexOf('"rows":[') + '"rows":['.length);
    const root = copyRoot('walled', { [rel]: `${text.slice(0, at)}%${text.slice(at + 1)}` }); // a stone tile walled
    const f = node('scripts/city/floor.mjs', join(CITY, 'paint.txt'), '--check', '--root', root);
    expect([f.code, last(f.out)]).toEqual([1, `would change: ${MANIFESTS.join(', ')}`]);
  }, SLOW);
});

describe('the numbers go in as the TS literal read them', () => {
  it("Venice's places rounded to 3 decimals, NAME0.. grouped only without a gap, a spot's scenes only when it has some", () => {
    const out = join(TMP, 'venice-numbers');
    cpSync(VENICE, out, { recursive: true });
    const lido = JSON.parse(readFileSync(join(out, 'lido.json'), 'utf8'));
    Object.assign(lido.places, { ZZTEST: [1.23456, 7.0], NEGZERO: [-0.0001, 0.0004], RUN0: [1, 2], RUN1: [3, 4], GAP0: [1, 2], GAP2: [3.5, 4] });
    lido.spots.push({ name: 'ZZ', who: 'man', clear: 2.0004, scenes: [] }, { name: 'ZY', who: 'man', clear: 1.5, scenes: ['3.2'] });
    lido.lines.push({ name: 'zz', who: 'dog', points: ['S', [2.5, 3.0], [1.00049, 2]] });
    writeFileSync(join(out, 'lido.json'), JSON.stringify(lido));
    const root = copyRoot('numbers');
    expect(py('scripts/venice/write.py', out, '--root', root).code).toBe(0);
    const plan = readData(root, 'plans/venice')!.value as Record<string, any>;
    const p = plan.LIDO_PLACES;
    expect(p.ZZTEST).toEqual({ x: 1.235, y: 7 });
    expect(Object.is(p.NEGZERO.x, -0) && Object.is(p.NEGZERO.y, 0)).toBe(true);
    expect(p.RUN).toEqual([{ x: 1, y: 2 }, { x: 3, y: 4 }]);
    expect([p.GAP, p.GAP0, p.GAP2]).toEqual([undefined, { x: 1, y: 2 }, { x: 3.5, y: 4 }]);
    expect(plan.LEVEL3_SPOTS.lido.slice(-2)).toEqual([{ name: 'ZZ', who: 'man', clear: 2 }, { name: 'ZY', who: 'man', clear: 1.5, scenes: ['3.2'] }]);
    expect(plan.LEVEL3_LINES.lido.at(-1).points).toEqual(['S', { x: 2.5, y: 3 }, { x: 1, y: 2 }]);
    // an integer-valued number is a plain JSON integer, a fraction its bits
    const raw = readFileSync(join(root, 'godot/data/plans/venice.json'), 'utf8');
    expect(raw).toContain('"ZZTEST":{"x":"d:3ff3c28f5c28f5c3","y":7}');
    expect(raw).toContain('"NEGZERO":{"x":"d:8000000000000000","y":0}');
  }, SLOW);
});

/** Python run with scripts/shared and scripts/venice on its path (python3 -I ignores PYTHONPATH). */
const pyCode = (code: string): Run => py('-c', `import sys\nsys.path.insert(0, 'scripts/shared')\nsys.path.insert(0, 'scripts/venice')\n${code}`);

/** godot_data.read made to give `name`'s value changed by `change` (Python statements on `v`). */
const fakeRead = (name: string, change: string): string => `import godot_data
real = godot_data.read
def fake(n, root=godot_data.ROOT):
    s, v = real(n, root)
    if n == ${JSON.stringify(name)}:
${change.split('\n').map((l) => `        ${l}`).join('\n')}
    return s, v
godot_data.read = fake
`;

describe("the planners' checks against the game's data", () => {
  it("vplan.py's copy of the legend agrees with godot/data/tools.json", () => {
    const r = pyCode('import vplan\nprint(vplan.legend_problems())');
    expect([r.code, r.out, r.err]).toEqual([0, '[]\n', '']);
  });

  it("a legend that differs stops the planner when vplan.py loads, naming each symbol", () => {
    const r = pyCode(fakeRead('tools', [
      "v['LEGEND']['.'] = {'ground': 8}",
      "v['PROP_INFO']['tree']['radius'] = 0.5",
      "v['LEGEND']['&'] = {'ground': 1}",
      "del v['LEGEND']['L']",
      "v['LEGEND']['B'] = {'ground': 1, 'prop': 'vine'}",
      "v['WALKABLE_GROUNDS'] = [g for g in v['WALKABLE_GROUNDS'] if g != 12]",
      "v['LEGEND']['S'] = {'ground': 7, 'marker': 'start'}",
    ].join('\n')) + 'import vplan\n');
    expect(r.code).toBe(1);
    expect(r.err).toContain("scripts/venice/vplan.py: its copy of the legend differs from the game's (godot/data/tools.json):");
    for (const line of [
      "'.': the ground grass here, sand in the game",
      "'T': tree solid True, radius 0.32, tall True here; solid True, radius 0.5, tall True in the game",
      "'&': the ground grass in the game, not a ground here",
      "'L': in the legend here, not in the game's",
      "'B': the prop bush on grass here, vine on grass in the game",
      "the blocked grounds: ['deep', 'forest', 'void', 'wall'] here, ['deep', 'dock', 'forest', 'void', 'wall'] in the game",
      "'S': the start marker in the game on stone; here 'S' on the base ground",
    ]) expect(r.err).toContain(line);
  });

  it("vplan.py's own copy changed is named too", () => {
    const r = pyCode([
      'import vplan',
      "vplan.GROUND['%'] = 'stone'",
      "del vplan.PROPS['L']",
      "vplan.PROPS['N'] = ('tent', '.',) + vplan.PROPS['N'][2:]",
      "print('\\n'.join(vplan.legend_problems()))",
    ].join('\n'));
    expect(r.code).toBe(0);
    for (const line of [
      "'%': the ground stone here, wall in the game",
      "'L': the prop table on base in the game, not a prop here",
      "'N': the prop tent on grass here, tent on base in the game",
    ]) expect(r.out).toContain(line);
  });

  it("catalogue.py's kinds stay apart from the city's (CITY_KINDS in godot/data/buildings.json), case aside", () => {
    const r = pyCode([
      'import catalogue, vplan',
      'print(catalogue.check_names())',
      "vplan.CAT['HagiaSophia'] = next(iter(vplan.CAT.values()))",
      'print(catalogue.check_names())',
    ].join('\n'));
    expect([r.code, r.out, r.err]).toEqual([0, "[]\n['HagiaSophia']\n", '']);
  });

  it("the city's planner stops on a catalogue that disagrees with its footprints, landmarks or kinds", () => {
    const plan = (change: string): Run => pyCode(`${fakeRead('buildings', change)}import runpy
sys.argv = ['plan.py', ${JSON.stringify(join(TMP, 'city-refused'))}]
runpy.run_path('scripts/city/plan.py', run_name='__main__')
`);
    const where = join(REPO, 'godot/data/buildings.json');
    const swapped = plan("k = v['CITY_KINDS']['hagiaEirene']\nk['a'], k['b'] = k['b'], k['a']");
    expect([swapped.code, last(swapped.err)]).toEqual([1, `hagiaEirene: footprint (4, 3) here, (3, 4) in ${where}`]);
    const house = plan("del v['CITY_KINDS']['pharos']['landmark']");
    expect([house.code, last(house.err)]).toEqual([1, `pharos: a landmark here and a house in ${where}, or the other way round`]);
    const extra = plan("v['CITY_KINDS']['zzShed'] = {'a': 1, 'b': 1, 'height': 20, 'zone': 'ch07_constantinople'}");
    expect([extra.code, last(extra.err)]).toEqual([1, `kinds in ${where} the plan does not know: ['zzShed']`]);
    const missing = plan("del v['CITY_KINDS']['h11a']");
    expect([missing.code, last(missing.err)]).toEqual([1, `h11a: footprint (1, 1) here, ('none',) in ${where}`]);
    const broken = plan("v['CITY_KINDS']['h11b']['height'] = 63.5");
    expect([broken.code, last(broken.err)]).toEqual([1, `${where}: cannot read the kind 'h11b': {'a': 1, 'b': 1, 'height': 63.5, 'zone': 'ch07_constantinople'}`]);
  }, SLOW);
});
