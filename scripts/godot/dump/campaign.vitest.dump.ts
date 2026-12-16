/**
 * The chapters' skeleton and text (docs/godot-port/phases/07-story-engine.md, step F; the format is also written down in
 * docs/godot-port/reference/skeleton-format.md, which says the same as this header). It runs under Vitest, not in the
 * page nor as a Node dump, because it needs `vi.mock`: scripts/godot/dump/run.mjs runs it as
 * `vitest run --config scripts/godot/vitest.dump.config.ts scripts/godot/dump/campaign.vitest.dump.ts` with SV_DUMP_OUT
 * naming a JSON file, into which it writes `{ "fixtures": [...], "log": [...] }`; run.mjs writes the fixtures as every
 * area's (INDEX.json, stale files, the 1 MB rule) and prints the log. Nothing here changes src/.
 *
 * WHAT IS RECORDED. Every sub-level with a script (all but 1.0, the Green Zone walk: `greenZone` set, `script: () => []`,
 * played by the walk's scene, not by a script; it has a line in chapters.json and no skeleton or text) is built once,
 * `sub.script()`, with the step factories mocked: each factory call is recorded, in evaluation order, with its
 * arguments, and returns a TOKEN in place of a Step. GDScript evaluates call arguments left to right before the call,
 * as JS does, so `S` (godot/src/story/steps/s.gd) in its recording mode gives the same sequence.
 *
 * The FACTORY MODULES (mocked; the step builders of src/story/: exported functions whose return type is `Step` and that
 * build it from their arguments alone, the script vocabulary; the test checks the list against the sources):
 *   src/story/steps/dialogue.ts   say, prof, ask
 *   src/story/steps/control.ts    call, fx, wait, branch, objective
 *   src/story/steps/card.ts       card
 *   src/story/steps/stage.ts      stage, actor, behave, remove, move, moveAsync, face, skin, emote
 *   src/story/steps/effects.ts    sound, shake, flash
 *   src/story/steps/carry.ts      carry, dropCarried
 *   src/story/walk/walkStep.ts    walk
 *   src/story/minigames/miniGame.ts  mini (re-exported by src/story/minigames/index.ts)
 * Their other exports (tapped, optionView, carrying, setCarried, lineOfSight, the MiniGame classes, parade, rowing...)
 * are the real ones. src/story/steps/headGear.ts builds no Step (putOnHeadGear and takeOffHeadGear act on a scene, at
 * run time). src/story/band.ts's `bandWalk` returns a Step but builds it by calling `walk`, and `bandSpot` returns walk
 * hooks that scripts spread into a walk's options (`...squeak`): band.ts is a HELPER module, like the chapters' own.
 *
 * HELPER MODULES (not mocked: the chapters' content, ported with them; what they call is recorded):
 *   src/content/campaign/chapters/helpers.ts, src/content/campaign/chapters/errand.ts, src/story/band.ts
 * A call of one of their exported functions made while a script is built (followLeader, lullWalk, errand, blockGap,
 * sounder, bandSpot, bandWalk...) is also recorded, as a NOTE, before what it calls: what errand() and lullWalk() are
 * given lives in closures, and the notes keep it (the errand's things and foes, the preacher's noise). A port records a
 * note with one line at the top of the ported helper (S's recording mode); a comparison that leaves notes out drops
 * the "h" records and nothing else moves (notes take no token number).
 *
 * A SKELETON FIXTURE, campaign/skeleton/<id> (source: the chapter's file): `cases` is a list, one record to a line:
 *   {"t": <token>, "f": "<factory's TS name>", "a": [<arguments>]}   a factory call; t counts the factory calls of
 *                                                                    this build from 0 (the token it returned)
 *   {"h": "<helper's TS name>", "a": [<arguments>]}                 a helper's note (no token)
 *   {"script": <the value script() returned>}                       the last line: the script, a list of "<ref:t>"
 * The ARGUMENTS are the factory's parameters in their TS order, one entry each, whatever the call passed: a parameter
 * with a default that got undefined (not passed, or undefined) is recorded with its default's value (`card('X')` is
 * ["X", "", {}]), as a GDScript factory with the same defaults has them; an optional parameter without a default that
 * got nothing is "<undefined>"; more arguments than parameters stop the dump. The parameters and defaults are read from
 * the TS sources (oxc), so they cannot drift (a default the reader cannot evaluate stops the dump when it is needed).
 * Each argument is encoded when the call is made:
 *   - a string as it is; true, false, null as they are;
 *   - a number: a safe integer (not -0) as a JSON number, any other double as "d:<16 hex digits>", its IEEE-754 bits
 *     (_lib.ts `d`; NaN canonical). A GDScript float with an integral value within 2^53 is written as the integer too;
 *   - undefined: "<undefined>" (a key whose value is undefined is kept, with this marker: `{ action: o.action }` with
 *     no `o.action`). GDScript has no undefined: its port passes null there (Dictionary.get), so a comparison takes
 *     "<undefined>" in the fixture for null in the port's record (the dump's log counts where it appears);
 *   - a token (a factory's return value): "<ref:t>";
 *   - a function: "<fn:<key>>" when it is the value of an object's key (`onUpdate`, `pilot`, `doneWhen`...), "<fn>"
 *     anywhere else (an argument itself, an array's element);
 *   - an array: its elements in order; a plain object (prototype Object or null): its own enumerable keys in their
 *     order (a getter, a symbol key, or an integer-like key, which JS lists first whatever the source's order, stops the
 *     dump: none occurs);
 *   - an instance of a class: {"<obj>": "<constructor name>", ...its own enumerable fields encoded}; a Map, a Set, a
 *     typed array, a bigint or a symbol stops the dump (none occurs).
 *   A real string that looks like a marker ("<fn", "<ref:", "<obj", "<undefined>", or "d:" and 16 hex digits) stops
 *   the dump.
 * Tokens are opaque: a script that reads, writes or spreads a token while it is built stops the dump.
 * Math.random is the harness's stream seeded with 1 while each script is built (lullWalk draws its first phase then);
 * the log names the sub-levels that draw. A factory or helper called outside a script's build (at a module's load)
 * stops the dump.
 *
 * A TEXT FIXTURE, campaign/text/<id> (source: the chapter's file): every player-facing string of the skeleton, one
 * entry to a line, each an array [kind, ...strings]. It is derived from the skeleton alone (a port whose skeleton
 * matches has the same text). Order: the script's tree, depth first: the script's tokens in order; at a token, first
 * the text of the notes recorded just before it (the notes between the previous factory call and it, in their order),
 * then its own entries, its arguments read in order, a "<ref:t>" met in them visited there (an ask option's `then`
 * after its label, a branch's arms); then the tokens no tree reaches, in record order, then the notes after the last
 * factory call. Markers ("<undefined>", "<fn...>") are never text. The entries:
 *   say                  ["say", speaker, text]; prof: ["say", "professor", text]; opts.fx: the effects' entries
 *   ask                  ["ask", speaker, prompt], then per option, by its keys: label ["option", label],
 *                        locked ["locked", text], saysInstead ["saysInstead", text], effects (entries), then (visited)
 *   card                 ["card", big, small] or ["card", big, small, above] (opts.above)
 *   objective            ["objective", text];  carry: ["carry", text];  fx: the effects' entries
 *   mini                 the effects' entries of opts.won, opts.rough, opts.lost (in opts' key order)
 *   walk (by its keys)   objective ["objective", text], action ["action", label], counter ["counter", text],
 *                        goal.label ["goal", label], each pickup ["pickup", label(, text)] and its effects,
 *                        caughtText ["caught", text], pace.broken ["broken", title, text], thirst.mirage
 *                        ["mirage", text], fight (below)
 *   fight (by its keys)  routLines ["rout", ...lines], knockedText ["knocked", text], swordCostText ["swordCost",
 *                        text], swordCost (effects), cutOffLines ["cutOff", ...lines], trickLines ["trick", ...values
 *                        in key order], tollLines ["toll", ...values in key order]
 *   effects (by keys)    marvel ["marvel", name] (each, for a list), item ["item", s], value ["value", s],
 *                        remembered ["remembered", s], shard ["shard", s]; numbers, flags and unlock are not text
 *   note errand(def)     objective, counter as a walk's; each thing ["thing", label] and its effects; fight; walk (as
 *                        a walk's options)
 *   note lullWalk(o)     noise ["noise", ...lines], noiseLabel ["noiseLabel", s], drowned ["drowned", s], actText
 *                        ["actText", s] (its objective and action are its walk's)
 *   note bandSpot(def)   hint ["hint", s];  note sounder(text, ...): ["heard", text];  other notes: none
 *   Any other key or factory: only the tokens met in it are visited.
 *
 * THE CHAPTERS, campaign/chapters (source: src/content/campaign/chapters/index.ts): one line per chapter, its ChapterDef
 * encoded as the arguments are, keys in order, with `subLevels` as the list of its sub-levels' ids; then one line per
 * sub-level, every chapter in order: its SubLevelDef's keys in order (id, title, happens, source, greenZone where set),
 * `script` left out.
 *
 * The literals (campaign/literals/chN) are scripts/godot/chapter_strings.mjs's.
 *
 * FOR THE GDSCRIPT SIDE (the document's section 5 has the details): records hold the TS names, so `S.call_fn` (`call` is
 * a method of every Godot Object) records "call", and the snake_case factories and helpers (move_async, drop_carried,
 * follow_leader, lull_walk, block_gap, band_spot, band_walk) record moveAsync, dropCarried, followLeader...; the
 * factories and helpers take the TS defaults and record every parameter; dictionaries keep the TS literal's key order,
 * JS's `{...a, ...b}` being GDScript's `a.merged(b, true)` (3.1's `...squeak`, lullWalk's conditional `forage`, the
 * spread lines and errands of ch4 and ch7); the "<undefined>" values (56, every one a walk option a helper passes on:
 * followLeader's action, onAction, pickups, caught, caughtText, caughtBack, noRun; bandWalk's noRun, speed, forage,
 * onAction) are null in the port; `mini(parade)`, `mini(rowing)` and `mini(() => new XGame({...}))` all record "<fn>"
 * for the game: its options are seen by the literals only.
 */
import { readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { it, vi } from 'vitest';
import { parseSync } from 'vite';
import { d, fixture, harnessStream, type Fixture } from './_lib';

/** The recorder: made before the mocks (vi.mock factories may only reach hoisted values). */
const R = vi.hoisted(() => {
  /** The step factories, per module (repository-relative): the names that are mocked. */
  const FACTORIES: Record<string, string[]> = {
    'src/story/steps/dialogue.ts': ['say', 'prof', 'ask'],
    'src/story/steps/control.ts': ['call', 'fx', 'wait', 'branch', 'objective'],
    'src/story/steps/card.ts': ['card'],
    'src/story/steps/stage.ts': ['stage', 'actor', 'behave', 'remove', 'move', 'moveAsync', 'face', 'skin', 'emote'],
    'src/story/steps/effects.ts': ['sound', 'shake', 'flash'],
    'src/story/steps/carry.ts': ['carry', 'dropCarried'],
    'src/story/walk/walkStep.ts': ['walk'],
    'src/story/minigames/miniGame.ts': ['mini'],
  };
  /** The helper modules: every exported function is noted when called while a script is built. */
  const HELPERS = ['src/content/campaign/chapters/helpers.ts', 'src/content/campaign/chapters/errand.ts', 'src/story/band.ts'];

  type Fn = (...args: unknown[]) => unknown;
  type Record_ = { t: number; f: string; a: unknown[] } | { h: string; a: unknown[] };
  const state = {
    /** The records of the build under way, or null between builds. */
    recs: null as Record_[] | null,
    count: 0,
    tokens: new WeakMap<object, number>(),
    /** Calls made outside a build (at a module's load): the dump stops if any. */
    outside: [] as string[],
    /** Set by the test before any build: the arguments with defaults filled, and the encoder. */
    params: null as null | ((file: string, name: string, args: unknown[]) => unknown[]),
    enc: null as null | ((v: unknown, path: string) => unknown),
  };

  /** A token: opaque, any use of it but passing it on stops the dump. */
  function token(t: number, f: string): object {
    const fail = (what: string) => (): never => {
      throw new Error(`campaign dump: the token of ${f} (#${t}) was ${what} while the script was built: the skeleton cannot record that`);
    };
    const target = Object.freeze(Object.create(null) as object);
    const p = new Proxy(target, {
      get: fail('read'),
      set: fail('written'),
      has: fail('tested with in'),
      ownKeys: fail('spread or enumerated'),
      getOwnPropertyDescriptor: fail('inspected'),
      defineProperty: fail('written'),
      deleteProperty: fail('written'),
      getPrototypeOf: fail('inspected'),
      setPrototypeOf: fail('written'),
      apply: fail('called'),
    });
    state.tokens.set(p, t);
    return p;
  }

  function factory(file: string, name: string, real: Fn): Fn {
    return (...args: unknown[]) => {
      if (!state.recs) {
        state.outside.push(`${name} (${file})`);
        return real(...args);
      }
      const a = state.params!(file, name, args).map((v, k) => state.enc!(v, `${name}(${k})`));
      const t = state.count++;
      state.recs.push({ t, f: name, a });
      return token(t, name);
    };
  }

  function helper(file: string, name: string, real: Fn): Fn {
    return (...args: unknown[]) => {
      if (!state.recs) state.outside.push(`${name} (${file})`);
      else state.recs.push({ h: name, a: state.params!(file, name, args).map((v, k) => state.enc!(v, `note ${name}(${k})`)) });
      return real(...args);
    };
  }

  return {
    FACTORIES,
    HELPERS,
    state,
    /** A factory module's exports with its step factories replaced by recorders. */
    mockFactories(file: string, mod: Record<string, unknown>): Record<string, unknown> {
      const out: Record<string, unknown> = { ...mod };
      for (const name of FACTORIES[file]!) {
        if (typeof mod[name] !== 'function') throw new Error(`campaign dump: ${file} exports no function ${name}`);
        out[name] = factory(file, name, mod[name] as Fn);
      }
      return out;
    },
    /** A helper module's exports with every function noted (and still run). */
    spyHelpers(file: string, mod: Record<string, unknown>): Record<string, unknown> {
      const out: Record<string, unknown> = { ...mod };
      for (const [name, v] of Object.entries(mod)) if (typeof v === 'function' && !/^[A-Z]/.test(name)) out[name] = helper(file, name, v as Fn);
      return out;
    },
    begin(): void {
      state.recs = [];
      state.count = 0;
    },
    end(): Record_[] {
      const r = state.recs!;
      state.recs = null;
      return r;
    },
    tokenOf(v: object): number | undefined {
      return state.tokens.get(v);
    },
  };
});

vi.mock('../../../src/story/steps/dialogue', async (orig) => R.mockFactories('src/story/steps/dialogue.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/steps/control', async (orig) => R.mockFactories('src/story/steps/control.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/steps/card', async (orig) => R.mockFactories('src/story/steps/card.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/steps/stage', async (orig) => R.mockFactories('src/story/steps/stage.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/steps/effects', async (orig) => R.mockFactories('src/story/steps/effects.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/steps/carry', async (orig) => R.mockFactories('src/story/steps/carry.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/walk/walkStep', async (orig) => R.mockFactories('src/story/walk/walkStep.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/minigames/miniGame', async (orig) => R.mockFactories('src/story/minigames/miniGame.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/content/campaign/chapters/helpers', async (orig) => R.spyHelpers('src/content/campaign/chapters/helpers.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/content/campaign/chapters/errand', async (orig) => R.spyHelpers('src/content/campaign/chapters/errand.ts', await orig<Record<string, unknown>>()));
vi.mock('../../../src/story/band', async (orig) => R.spyHelpers('src/story/band.ts', await orig<Record<string, unknown>>()));

// ------------------------------------------------------------------ the TS sources: parameters and step builders

/** An ESTree node as oxc gives it. */
interface Node {
  type: string;
  start: number;
  end: number;
  [field: string]: unknown;
}

const isNode = (v: unknown): v is Node => typeof v === 'object' && v !== null && typeof (v as Node).type === 'string';

function parse(file: string, text: string): Node {
  const r = parseSync(file, text, { lang: 'ts', astType: 'ts' }) as unknown as { program: Node; errors: { message: string }[] };
  if (r.errors.length) throw new Error(`${file}: ${r.errors.map((e) => e.message).join('; ')}`);
  return r.program;
}

/** A parameter: its name, its default's expression (null: none), whether it is a rest parameter. */
interface Param {
  name: string;
  dflt: Node | null;
  rest: boolean;
}

/** An exported function declaration: its parameters and whether its declared return type is `Step`. */
interface Exported {
  params: Param[];
  step: boolean;
}

function paramOf(p: Node): Param {
  if (p.type === 'AssignmentPattern') return { name: (p.left as Node).name as string, dflt: p.right as Node, rest: false };
  if (p.type === 'RestElement') return { name: (p.argument as Node).name as string, dflt: null, rest: true };
  if (p.type === 'Identifier') return { name: p.name as string, dflt: null, rest: false };
  return { name: `<${p.type}>`, dflt: null, rest: false };
}

/** The exported function declarations of a module (`export function name(...)`). */
function exportedFunctions(file: string, text: string): Map<string, Exported> {
  const out = new Map<string, Exported>();
  for (const s of parse(file, text).body as Node[]) {
    if (s.type !== 'ExportNamedDeclaration' || !isNode(s.declaration) || s.declaration.type !== 'FunctionDeclaration') continue;
    const fn = s.declaration;
    const rt = fn.returnType as Node | null;
    const ref = rt && isNode(rt.typeAnnotation) ? rt.typeAnnotation : null;
    const step = !!ref && ref.type === 'TSTypeReference' && isNode(ref.typeName) && ref.typeName.name === 'Step';
    out.set((fn.id as Node).name as string, { params: (fn.params as Node[]).map(paramOf), step });
  }
  return out;
}

/** A default's value: literals, -<number>, {} and [], and names reached from `scope` (C.cyan, STORY.HEAR_EVERY). */
function evalDefault(e: Node, scope: Record<string, unknown>, where: string): unknown {
  switch (e.type) {
    case 'Literal':
      return e.value;
    case 'UnaryExpression':
      if (e.operator === '-' && isNode(e.argument) && e.argument.type === 'Literal' && typeof e.argument.value === 'number') return -e.argument.value;
      break;
    case 'ObjectExpression':
      if ((e.properties as unknown[]).length === 0) return {};
      break;
    case 'ArrayExpression':
      if ((e.elements as unknown[]).length === 0) return [];
      break;
    case 'Identifier':
      if ((e.name as string) in scope) return scope[e.name as string];
      break;
    case 'MemberExpression':
      if (!e.computed && isNode(e.property)) {
        const o = evalDefault(e.object as Node, scope, where) as Record<string, unknown>;
        return o[e.property.name as string];
      }
      break;
  }
  throw new Error(`campaign dump: ${where}: cannot evaluate the default (${e.type} at ${e.start})`);
}

// ------------------------------------------------------------------ encoding

const MARKER = /^(<fn|<ref:|<obj|<undefined>)|^d:[0-9a-f]{16}$/;

/** Where undefined, null and class instances were met (the log): the place (array indices dropped) -> how often, where. */
type Seen = Map<string, { n: number; subs: Set<string> }>;
const seen = { undefined: new Map() as Seen, nulls: new Map() as Seen, instances: new Map() as Seen };
/** The sub-level (or chapter) being encoded, for the log and the errors. */
let where = '';
function bump(m: Seen, path: string): void {
  const place = path.replace(/\[\d+\]/g, '[]');
  const e = m.get(place) ?? { n: 0, subs: new Set<string>() };
  e.n++;
  e.subs.add(where);
  m.set(place, e);
}

/** The objects being encoded (a cycle stops the dump). */
const open = new Set<object>();

function enc(v: unknown, key: string | null, path: string): unknown {
  if (v === undefined) {
    bump(seen.undefined, path);
    return '<undefined>';
  }
  if (v === null) {
    bump(seen.nulls, path);
    return null;
  }
  if (typeof v === 'boolean') return v;
  if (typeof v === 'number') return d(v);
  if (typeof v === 'string') {
    if (MARKER.test(v)) throw new Error(`campaign dump: ${where} ${path}: the text "${v}" looks like a marker`);
    return v;
  }
  if (typeof v === 'function') return key === null ? '<fn>' : `<fn:${key}>`;
  if (typeof v !== 'object') throw new Error(`campaign dump: ${where} ${path}: a ${typeof v} cannot be recorded`);
  const t = R.tokenOf(v);
  if (t !== undefined) return `<ref:${t}>`;
  if (open.has(v)) throw new Error(`campaign dump: ${where} ${path}: a cycle`);
  open.add(v);
  try {
    if (Array.isArray(v)) return v.map((x, k) => enc(x, null, `${path}[${k}]`));
    if (ArrayBuffer.isView(v) || v instanceof Map || v instanceof Set) throw new Error(`campaign dump: ${where} ${path}: a ${v.constructor.name} cannot be recorded`);
    const proto = Object.getPrototypeOf(v) as object | null;
    const out: Record<string, unknown> = {};
    if (proto !== Object.prototype && proto !== null) {
      const name = (proto as { constructor?: { name?: string } }).constructor?.name ?? '?';
      bump(seen.instances, `${path}: ${name}`);
      out['<obj>'] = name;
    }
    if (Object.getOwnPropertySymbols(v).length) throw new Error(`campaign dump: ${where} ${path}: an object with symbol keys`);
    for (const [k, desc] of Object.entries(Object.getOwnPropertyDescriptors(v))) {
      if (!desc.enumerable) continue;
      if (desc.get || desc.set) throw new Error(`campaign dump: ${where} ${path}.${k}: a getter or setter cannot be recorded`);
      if (/^(0|[1-9][0-9]*)$/.test(k)) throw new Error(`campaign dump: ${where} ${path}: the integer-like key ${k} (JS lists those first)`);
      out[k] = enc(desc.value, k, `${path}.${k}`);
    }
    return out;
  } finally {
    open.delete(v);
  }
}

// ------------------------------------------------------------------ the text, from the skeleton

type Rec = { t: number; f: string; a: unknown[] } | { h: string; a: unknown[] };
type Entry = string[];
type Obj = Record<string, unknown>;

const isText = (v: unknown): v is string => typeof v === 'string' && !MARKER.test(v);
const isObj = (v: unknown): v is Obj => typeof v === 'object' && v !== null && !Array.isArray(v);
const REF = /^<ref:(\d+)>$/;

/** The text of a skeleton (`cases` without the script line, and the script), in the order the header says. */
function textOf(recs: Rec[], script: unknown): Entry[] {
  const out: Entry[] = [];
  const byT = new Map<number, { t: number; f: string; a: unknown[] }>();
  const notesBefore = new Map<number, Array<{ h: string; a: unknown[] }>>();
  let pending: Array<{ h: string; a: unknown[] }> = [];
  for (const r of recs) {
    if ('h' in r) pending.push(r);
    else {
      byT.set(r.t, r);
      notesBefore.set(r.t, pending);
      pending = [];
    }
  }
  const visited = new Set<number>();
  const push = (e: Entry) => out.push(e);
  /** Visits the tokens met in a value, in order; nothing else. */
  const refs = (v: unknown): void => {
    if (typeof v === 'string') {
      const m = REF.exec(v);
      if (m) visit(Number(m[1]));
    } else if (Array.isArray(v)) v.forEach(refs);
    else if (isObj(v)) Object.values(v).forEach(refs);
  };
  const effects = (e: unknown): void => {
    if (!isObj(e)) return refs(e);
    for (const [k, v] of Object.entries(e)) {
      if (k === 'marvel') (Array.isArray(v) ? v : [v]).filter(isText).forEach((m) => push(['marvel', m]));
      else if (['item', 'value', 'remembered', 'shard'].includes(k) && isText(v)) push([k, v]);
      else refs(v);
    }
  };
  const lines = (kind: string, v: unknown): void => {
    if (Array.isArray(v)) push([kind, ...v.filter(isText)]);
    else if (isObj(v)) push([kind, ...Object.values(v).filter(isText)]);
    else refs(v);
  };
  const fight = (f: unknown): void => {
    if (!isObj(f)) return refs(f);
    for (const [k, v] of Object.entries(f)) {
      if (k === 'routLines') lines('rout', v);
      else if (k === 'knockedText' && isText(v)) push(['knocked', v]);
      else if (k === 'swordCostText' && isText(v)) push(['swordCost', v]);
      else if (k === 'swordCost') effects(v);
      else if (k === 'cutOffLines') lines('cutOff', v);
      else if (k === 'trickLines') lines('trick', v);
      else if (k === 'tollLines') lines('toll', v);
      else refs(v);
    }
  };
  const walkDef = (def: unknown): void => {
    if (!isObj(def)) return refs(def);
    for (const [k, v] of Object.entries(def)) {
      if ((k === 'objective' || k === 'action' || k === 'counter') && isText(v)) push([k, v]);
      else if (k === 'goal' && isObj(v)) {
        if (isText(v.label)) push(['goal', v.label]);
        refs(v);
      } else if (k === 'pickups' && Array.isArray(v)) {
        for (const p of v) {
          if (!isObj(p)) {
            refs(p);
            continue;
          }
          if (isText(p.label) || isText(p.text)) push(['pickup', ...[p.label, p.text].filter(isText)]);
          if (p.effects !== undefined) effects(p.effects);
        }
      } else if (k === 'caughtText' && isText(v)) push(['caught', v]);
      else if (k === 'pace' && isObj(v) && isObj(v.broken)) {
        push(['broken', ...[v.broken.title, v.broken.text].filter(isText)]);
        refs(v);
      } else if (k === 'thirst' && isObj(v) && isText(v.mirage)) push(['mirage', v.mirage]);
      else if (k === 'fight') fight(v);
      else refs(v);
    }
  };
  const note = (n: { h: string; a: unknown[] }): void => {
    const [a0] = n.a;
    if (n.h === 'errand' && isObj(a0)) {
      for (const [k, v] of Object.entries(a0)) {
        if ((k === 'objective' || k === 'counter') && isText(v)) push([k, v]);
        else if (k === 'things' && Array.isArray(v)) {
          for (const t of v) {
            if (!isObj(t)) continue;
            if (isText(t.label)) push(['thing', t.label]);
            if (t.effects !== undefined) effects(t.effects);
          }
        } else if (k === 'fight') fight(v);
        else if (k === 'walk') walkDef(v);
        else refs(v);
      }
    } else if (n.h === 'lullWalk' && isObj(a0)) {
      if (Array.isArray(a0.noise)) push(['noise', ...a0.noise.filter(isText)]);
      for (const k of ['noiseLabel', 'drowned', 'actText']) if (isText(a0[k])) push([k, a0[k]]);
    } else if (n.h === 'bandSpot' && isObj(a0)) {
      if (isText(a0.hint)) push(['hint', a0.hint]);
    } else if (n.h === 'sounder' && isText(a0)) push(['heard', a0]);
  };
  const own = (r: { f: string; a: unknown[] }): void => {
    const a = r.a;
    switch (r.f) {
      case 'say':
        push(['say', a[0] as string, a[1] as string]);
        if (isObj(a[2]) && a[2].fx !== undefined) effects(a[2].fx);
        return;
      case 'prof':
        push(['say', 'professor', a[0] as string]);
        return;
      case 'ask':
        push(['ask', a[0] as string, a[1] as string]);
        for (const o of Array.isArray(a[2]) ? a[2] : []) {
          if (!isObj(o)) {
            refs(o);
            continue;
          }
          for (const [k, v] of Object.entries(o)) {
            if (k === 'label' && isText(v)) push(['option', v]);
            else if ((k === 'locked' || k === 'saysInstead') && isText(v)) push([k, v]);
            else if (k === 'effects') effects(v);
            else refs(v);
          }
        }
        return;
      case 'card': {
        const opts = isObj(a[2]) ? a[2] : {};
        push(isText(opts.above) ? ['card', a[0] as string, a[1] as string, opts.above] : ['card', a[0] as string, a[1] as string]);
        return;
      }
      case 'objective':
      case 'carry':
        push([r.f, a[0] as string]);
        return;
      case 'fx':
        effects(a[0]);
        return;
      case 'mini':
        if (isObj(a[1])) Object.values(a[1]).forEach(effects);
        return;
      case 'walk':
        walkDef(a[0]);
        return;
      default:
        a.forEach(refs);
    }
  };
  function visit(t: number): void {
    const r = byT.get(t);
    if (!r) throw new Error(`campaign dump: a reference to token ${t}, which no call made`);
    visited.add(t);
    for (const n of notesBefore.get(t) ?? []) note(n);
    own(r);
  }
  refs(script);
  for (const [t] of byT) if (!visited.has(t)) visit(t);
  pending.forEach(note);
  return out;
}

// ------------------------------------------------------------------ the dump

it('dumps the chapters: skeleton, text and metadata', async () => {
  const { STORY, COMBAT } = await import('../../../src/config');
  const { C } = await import('../../../src/ui/widgets/retro');
  const scope: Record<string, unknown> = { STORY, COMBAT, C };

  // The parameters of every factory and helper, from the sources.
  const sigs = new Map<string, Map<string, Exported>>();
  for (const file of [...Object.keys(R.FACTORIES), ...R.HELPERS]) sigs.set(file, exportedFunctions(file, readFileSync(file, 'utf8')));
  for (const [file, names] of Object.entries(R.FACTORIES)) {
    const ex = sigs.get(file)!;
    for (const name of names) {
      if (!ex.get(name)?.step) throw new Error(`campaign dump: ${file}: ${name} is not an exported function returning Step`);
    }
    for (const [name, e] of ex) if (e.step && !names.includes(name)) throw new Error(`campaign dump: ${file}: ${name} returns a Step and is not in the factory list`);
  }
  // Every other step builder under src/story/ is a helper's (band.ts) or nobody's: a new one needs a decision here.
  const tsUnder = (dir: string): string[] =>
    readdirSync(dir)
      .sort()
      .flatMap((f) => (statSync(`${dir}/${f}`).isDirectory() ? tsUnder(`${dir}/${f}`) : f.endsWith('.ts') ? [`${dir}/${f}`] : []));
  const helperSteps = new Set(['src/story/band.ts:bandWalk']);
  for (const file of tsUnder('src/story')) {
    if (file in R.FACTORIES) continue;
    for (const [name, e] of exportedFunctions(file, readFileSync(file, 'utf8'))) {
      if (e.step && !helperSteps.has(`${file}:${name}`)) throw new Error(`campaign dump: ${file}: ${name} builds a Step and is neither a factory nor a known helper`);
    }
  }

  R.state.params = (file, name, args) => {
    const sig = sigs.get(file)?.get(name);
    if (!sig) throw new Error(`campaign dump: ${file}: no exported function declaration ${name} (a helper called while a script is built must be one)`);
    if (sig.params.some((p) => p.rest)) throw new Error(`campaign dump: ${file}: ${name} has a rest parameter`);
    if (args.length > sig.params.length) throw new Error(`campaign dump: ${name} called with ${args.length} arguments, it has ${sig.params.length}`);
    return sig.params.map((p, k) => (args[k] === undefined && p.dflt ? evalDefault(p.dflt, scope, `${file} ${name}(${p.name})`) : args[k]));
  };
  R.state.enc = (v, path) => enc(v, null, path);
  if (R.state.outside.length) throw new Error(`campaign dump: called outside a script's build: ${R.state.outside.join(', ')}`);

  const { CHAPTERS } = await import('../../../src/content/campaign/chapters');
  if (R.state.outside.length) throw new Error(`campaign dump: called while the modules loaded: ${R.state.outside.join(', ')}`);

  const fixtures: Fixture[] = [];
  const log: string[] = [];
  const chapterLines: unknown[] = [];
  const subLines: unknown[] = [];
  const drew: string[] = [];
  let calls = 0;
  let notes = 0;
  for (const chapter of CHAPTERS) {
    const source = `src/content/campaign/chapters/ch${chapter.number}.ts`;
    where = `chapter ${chapter.number}`;
    chapterLines.push(enc({ ...chapter, subLevels: chapter.subLevels.map((s) => s.id) }, null, 'chapter'));
    for (const sub of chapter.subLevels) {
      where = sub.id;
      subLines.push(enc(Object.fromEntries(Object.entries(sub).filter(([k]) => k !== 'script')), null, 'subLevel'));
      if (sub.greenZone !== undefined) continue;
      // Build it: recorded, Math.random the harness's stream seeded with 1 (and counted).
      const stream = harnessStream(1);
      let draws = 0;
      const saved = Math.random;
      Math.random = () => {
        draws++;
        return stream();
      };
      R.begin();
      let built: unknown;
      try {
        built = sub.script();
      } finally {
        Math.random = saved;
      }
      const script = enc(built, null, 'script');
      const recs = R.end() as Rec[];
      if (R.state.outside.length) throw new Error(`campaign dump: ${sub.id}: called outside the build: ${R.state.outside.join(', ')}`);
      if (draws) drew.push(`${sub.id} (${draws})`);
      calls += recs.filter((r) => 'f' in r).length;
      notes += recs.filter((r) => 'h' in r).length;
      fixtures.push(fixture('campaign', `skeleton/${sub.id}`, source, [...recs, { script }]));
      fixtures.push(fixture('campaign', `text/${sub.id}`, source, textOf(recs, script)));
    }
  }
  fixtures.push(fixture('campaign', 'chapters', 'src/content/campaign/chapters/index.ts', [...chapterLines, ...subLines]));

  const scripted = fixtures.filter((f) => f.name.startsWith('skeleton/')).length;
  log.push(`campaign: ${scripted} scripted sub-levels, ${calls} factory calls, ${notes} helper notes`);
  log.push(`campaign: Math.random drawn while building: ${drew.length ? drew.join(', ') : 'none'}`);
  const places = (label: string, m: Seen) => {
    log.push(`campaign: ${label}: ${[...m.values()].reduce((a, e) => a + e.n, 0)} times, at ${m.size} places`);
    for (const [place, e] of m) log.push(`  ${place}: ${e.n} (${[...e.subs].join(' ')})`);
  };
  places('"<undefined>" recorded', seen.undefined);
  places('null recorded', seen.nulls);
  places('class instances recorded', seen.instances);

  const out = process.env.SV_DUMP_OUT;
  if (!out) throw new Error('campaign dump: SV_DUMP_OUT names no file (run it with npm run godot:dump)');
  writeFileSync(out, JSON.stringify({ fixtures, log }));
});
