/**
 * The generator of godot/src/config/config.gd (docs/godot-port/phases/01-foundations.md, step A): the live TS config
 * (src/config/), read in the harness's page like the dumps (scripts/godot/dump/run.mjs imports this module there and
 * calls `configText`), written as GDScript constants. Run by `npm run godot:dump`; `npm run godot:dump:check` fails when
 * config.gd is stale. Never edit config.gd by hand before the switch-over (godot/CLAUDE.md, rule 11).
 *
 * The shape: one inner class per exported object (`Config.STORY.MINI.OUTRO`); a nested object whose keys are all
 * UPPER_CASE is an inner class too, any other object a `const` Dictionary (`Config.DIFFICULTY.LEVELS["squire"]`), an
 * array a `const` Array (typed when its elements are all numbers, strings or booleans). Every number is a float literal
 * written as JS writes it (its shortest text), except the leaves named in scripts/godot/config_quotients.json: Godot's
 * float parser is not correctly rounded (`0.002735721180215478` comes out 18 ulps off), so those are written as an
 * exact quotient, `<odd integer mantissa> / <power of two>.0 [/ <power of two>.0 ...]`. The mantissa is an integer
 * literal (Godot reads integers exactly; a mantissa written `m.0` can come out 1 ulp off), each power of two is at most
 * 2^30, and IEEE division of exact values by powers of two is exact (subnormals included: 5e-324 is `1 / 2^30.0 / ...`).
 * A listed whole number (Godot reads `9007199254740991.0` as ...990) is the exact product `float(<safe integer>)
 * [* <power of two>.0 ...]`. The list is found by Godot itself (godot/tools/config_readback.gd), not guessed here.
 *
 * Classes and constants come in the order of the source: the domains in src/config/index.ts's order, the exports of
 * each in the order of its file, an object's keys in their own order.
 */
import * as audio from '../../src/config/audio';
import * as colors from '../../src/config/colors';
import * as combat from '../../src/config/combat';
import * as dev from '../../src/config/dev';
import * as difficulty from '../../src/config/difficulty';
import * as display from '../../src/config/display';
import * as fx from '../../src/config/fx';
import * as greenZone from '../../src/config/greenZone';
import * as input from '../../src/config/input';
import * as motion from '../../src/config/motion';
import * as story from '../../src/config/story';
import * as ui from '../../src/config/ui';
import * as all from '../../src/config/index';
import indexSrc from '../../src/config/index.ts?raw';
import audioSrc from '../../src/config/audio.ts?raw';
import colorsSrc from '../../src/config/colors.ts?raw';
import combatSrc from '../../src/config/combat.ts?raw';
import devSrc from '../../src/config/dev.ts?raw';
import difficultySrc from '../../src/config/difficulty.ts?raw';
import displaySrc from '../../src/config/display.ts?raw';
import fxSrc from '../../src/config/fx.ts?raw';
import greenZoneSrc from '../../src/config/greenZone.ts?raw';
import inputSrc from '../../src/config/input.ts?raw';
import motionSrc from '../../src/config/motion.ts?raw';
import storySrc from '../../src/config/story.ts?raw';
import uiSrc from '../../src/config/ui.ts?raw';

type Json = number | string | boolean | null | Json[] | { [k: string]: Json };

/** Each domain file: its module and its text (for the order of its exports). */
const DOMAINS: Record<string, { mod: Record<string, unknown>; src: string }> = {
  display: { mod: display, src: displaySrc },
  colors: { mod: colors, src: colorsSrc },
  input: { mod: input, src: inputSrc },
  ui: { mod: ui, src: uiSrc },
  fx: { mod: fx, src: fxSrc },
  audio: { mod: audio, src: audioSrc },
  motion: { mod: motion, src: motionSrc },
  greenZone: { mod: greenZone, src: greenZoneSrc },
  story: { mod: story, src: storySrc },
  combat: { mod: combat, src: combatSrc },
  difficulty: { mod: difficulty, src: difficultySrc },
  dev: { mod: dev, src: devSrc },
};

/** The exports of the config, each with its domain file, in source order (index.ts's domains, each file's exports). */
export function configExports(): Array<{ name: string; file: string; value: unknown }> {
  const order = [...indexSrc.matchAll(/export \* from '\.\/(\w+)'/g)].map((m) => m[1]!);
  const missing = Object.keys(DOMAINS).filter((k) => !order.includes(k));
  const extra = order.filter((k) => !(k in DOMAINS));
  if (missing.length || extra.length) throw new Error(`gen_config: src/config/index.ts's domains changed (${[...missing, ...extra].join(', ')}): update DOMAINS`);
  const out: Array<{ name: string; file: string; value: unknown }> = [];
  for (const dom of order) {
    const { mod, src } = DOMAINS[dom]!;
    const pos = (name: string) => {
      const m = new RegExp(`export const ${name}\\b`).exec(src);
      return m ? m.index : Number.MAX_SAFE_INTEGER;
    };
    const names = Object.keys(mod).sort((a, b) => pos(a) - pos(b) || (a < b ? -1 : 1));
    for (const name of names) out.push({ name, file: `src/config/${dom}.ts`, value: mod[name] });
  }
  const seen = new Set(out.map((e) => e.name));
  const lost = Object.keys(all).filter((k) => !seen.has(k));
  if (lost.length) throw new Error(`gen_config: exported by src/config but not by its domains: ${lost.join(', ')}`);
  return out;
}

const UPPER = /^[A-Z][A-Z0-9_]*$/;
const IDENT = /^[A-Za-z_][A-Za-z0-9_]*$/;

function isPlainObject(v: unknown): v is Record<string, unknown> {
  return typeof v === 'object' && v !== null && !Array.isArray(v);
}

/** An object that becomes an inner class: non-empty, every key UPPER_CASE. */
function isClassLike(v: unknown): v is Record<string, unknown> {
  return isPlainObject(v) && Object.keys(v).length > 0 && Object.keys(v).every((k) => UPPER.test(k));
}

/**
 * The exact form of a finite number: a non-integer as an odd integer mantissa over powers of two, a whole number as
 * `float(<safe integer>)` times powers of two (each power at most 2^30; every step is exact in IEEE arithmetic).
 */
export function quotient(x: number): string {
  if (!Number.isFinite(x)) throw new Error(`gen_config: ${x} has no quotient form`);
  if (Number.isInteger(x)) {
    let n = x;
    let p = 0;
    // A whole number past 2^53 is a multiple of a power of two: halving it is exact until it is a safe integer.
    while (!Number.isSafeInteger(n)) {
      n /= 2;
      p++;
    }
    const parts = [`float(${n})`];
    while (p > 0) {
      const k = Math.min(p, 30);
      parts.push(`${2 ** k}.0`);
      p -= k;
    }
    return parts.join(' * ');
  }
  let m = x;
  let e = 0;
  while (!Number.isInteger(m)) {
    m *= 2;
    e++;
  }
  if (!Number.isSafeInteger(m)) throw new Error(`gen_config: ${x} has no safe-integer mantissa`);
  const parts = [String(m)];
  while (e > 0) {
    const k = Math.min(e, 30);
    parts.push(`${2 ** k}.0`);
    e -= k;
  }
  return parts.join(' / ');
}

/** A number as a GDScript float literal (`quotient` when its path is listed). */
function num(x: number, path: string, quotients: ReadonlySet<string>): string {
  if (Number.isNaN(x)) return 'NAN';
  if (x === Infinity) return 'INF';
  if (x === -Infinity) return '-INF';
  if (Object.is(x, -0)) return '-0.0';
  if (quotients.has(path)) return quotient(x);
  if (Number.isInteger(x) && Math.abs(x) < 1e21) return `${x}.0`;
  // JS's shortest text (`1e-7`, `1.5e+21`: GDScript reads both; the `+` is dropped for the look of it).
  return String(x).replace('e+', 'e');
}

/** A GDScript expression for a leaf, array or dictionary (`indent`: the tabs of the line it starts on). */
function expr(v: unknown, path: string, quotients: ReadonlySet<string>, indent: string): string {
  if (typeof v === 'number') return num(v, path, quotients);
  if (typeof v === 'string') return JSON.stringify(v);
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (Array.isArray(v)) {
    const items = v.map((x, i) => expr(x, `${path}[${i}]`, quotients, indent + '\t'));
    const one = `[${items.join(', ')}]`;
    if (one.length <= 100 && !one.includes('\n')) return one;
    return `[\n${items.map((s) => `${indent}\t${s},`).join('\n')}\n${indent}]`;
  }
  if (isPlainObject(v)) {
    const items = Object.entries(v).map(([k, x]) => `${JSON.stringify(k)}: ${expr(x, `${path}.${k}`, quotients, indent + '\t')}`);
    const one = `{${items.join(', ')}}`;
    if (one.length <= 100 && !one.includes('\n')) return one;
    return `{\n${items.map((s) => `${indent}\t${s},`).join('\n')}\n${indent}}`;
  }
  throw new Error(`gen_config: ${path} is a ${typeof v}, which config.gd cannot hold`);
}

/** The declared type of a constant. */
function typeOf(v: unknown): string {
  if (typeof v === 'number') return 'float';
  if (typeof v === 'string') return 'String';
  if (typeof v === 'boolean') return 'bool';
  if (Array.isArray(v)) {
    if (v.length && v.every((x) => typeof x === 'number')) return 'Array[float]';
    if (v.length && v.every((x) => typeof x === 'string')) return 'Array[String]';
    if (v.length && v.every((x) => typeof x === 'boolean')) return 'Array[bool]';
    return 'Array';
  }
  return 'Dictionary';
}

/** The lines of one member (a constant or an inner class) at `indent` (exported for the generator's own checks). */
export function member(name: string, v: unknown, path: string, quotients: ReadonlySet<string>, indent: string): string[] {
  if (!IDENT.test(name)) throw new Error(`gen_config: ${path} is no GDScript name`);
  if (isClassLike(v)) {
    const lines = [`${indent}class ${name}:`];
    for (const [k, x] of Object.entries(v)) lines.push(...member(k, x, `${path}.${k}`, quotients, indent + '\t'));
    return lines;
  }
  return [`${indent}const ${name}: ${typeOf(v)} = ${expr(v, path, quotients, indent)}`];
}

/** The text of godot/src/config/config.gd for the live config and the leaves to write as quotients. */
export function configText(quotientList: readonly string[]): string {
  const quotients = new Set(quotientList);
  const lines = [
    '## Generated by scripts/godot/gen_config.ts from the TS config (src/config/) through `npm run godot:dump`:',
    '## never edit it by hand before the switch-over (godot/CLAUDE.md, rule 11). Leaves listed in',
    "## scripts/godot/config_quotients.json are exact quotients (Godot's float parser reads their shortest text to",
    '## other bits; godot/tools/config_readback.gd finds them). tests/unit/test_config_lock.gd proves every leaf.',
    'class_name Config',
    'extends RefCounted',
  ];
  let file = '';
  for (const e of configExports()) {
    if (e.file !== file) {
      file = e.file;
      lines.push('', `# ${file}`);
    }
    // A top-level export is always a class when it is an object (Config.C.yellow), whatever its keys.
    if (isPlainObject(e.value) && Object.keys(e.value).length) {
      lines.push(`class ${e.name}:`);
      for (const [k, x] of Object.entries(e.value)) lines.push(...member(k, x, `${e.name}.${k}`, quotients, '\t'));
    } else {
      lines.push(...member(e.name, e.value, e.name, quotients, ''));
    }
  }
  return lines.join('\n') + '\n';
}

/** Every leaf path of the live config (for pruning config_quotients.json of leaves that no longer exist). */
export function configPaths(): string[] {
  const out: string[] = [];
  const walk = (v: unknown, path: string) => {
    if (Array.isArray(v)) v.forEach((x, i) => walk(x, `${path}[${i}]`));
    else if (isPlainObject(v)) for (const [k, x] of Object.entries(v)) walk(x, `${path}.${k}`);
    else out.push(path);
  };
  for (const e of configExports()) walk(e.value, e.name);
  return out;
}

export type { Json };
