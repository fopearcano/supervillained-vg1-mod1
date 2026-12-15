/**
 * Emitter's fixtures (godot/src/core/util/emitter.gd; godot/tests/unit/test_emitter.gd), computed in the harness's
 * Chromium with src/core/util/emitter.ts: scripted sequences of on / off / emit / clear run on the TS Emitter, and the
 * log they leave. test_emitter.gd runs the same scripts on the GDScript Emitter with the same small interpreter and
 * compares the logs line for line.
 *
 * A script is { name, handlers, ops }. A handler is { name, arity, times, do }: one function per name (so `on` with
 * the same name twice adds the same function twice), taking the payload (arity 1) or nothing (arity 0); each call
 * logs "<name>:<payload>" (arity 1) or "<name>" (arity 0), and its first `times` calls run the ops of `do` (from inside
 * the emit). An op is ["on", type, handler] (its unsubscribe function joins `subs`, in the order of the calls),
 * ["off", k] (calls subs[k % subs.length], nothing when there is none), ["emit", type, payload] (logs "deep" instead
 * when 3 emits are already running) or ["clear"]. After each top-level op the log gets "#" and the Emitter's lists,
 * "<type>=<length>" in the Map's order, comma-separated (the TS's private `handlers`, read at run time).
 *
 * - `sequences`: the tricky cases, each named: a handler that unsubscribes itself or another during an emit (the old
 *   list is still walked: every handler of it is called), a handler added during an emit (pushed into the walked
 *   list: called in that emit; after an unsubscribe in the same emit it goes into the new list: not called), emits
 *   with no handler, unsubscribing twice, one function added twice, clear (before, during an emit, and an old
 *   unsubscribe after it), nested emits.
 * - `random`: 200 scripts drawn from a seeded stream (inputs(), not the game's), stored whole.
 */
import { Emitter } from '../../../src/core/util/emitter';
import { fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/core/util/emitter.ts';
const MAX_DEPTH = 3;

type Op = ['on', string, string] | ['off', number] | ['emit', string, string] | ['clear'];
interface HandlerSpec {
  name: string;
  arity: 0 | 1;
  times: number;
  do: Op[];
}
interface Script {
  name: string;
  handlers: HandlerSpec[];
  ops: Op[];
}

type AnyEmitter = Emitter<Record<string, unknown>>;

/** The Emitter's lists, "<type>=<length>" in the Map's order (its private `handlers`, read at run time). */
function state(em: AnyEmitter): string {
  const handlers = (em as unknown as { handlers: Map<string, unknown[]> }).handlers;
  return [...handlers].map(([k, l]) => `${k}=${l.length}`).join(',');
}

function run(script: Script): string[] {
  const em: AnyEmitter = new Emitter<Record<string, unknown>>();
  const log: string[] = [];
  const subs: Array<() => void> = [];
  const calls = new Map<string, number>();
  const fns = new Map<string, (p: unknown) => void>();
  let depth = 0;
  const exec = (op: Op): void => {
    switch (op[0]) {
      case 'on':
        subs.push(em.on(op[1], fns.get(op[2])!));
        break;
      case 'off':
        if (subs.length) subs[op[1] % subs.length]!();
        break;
      case 'emit':
        if (depth >= MAX_DEPTH) {
          log.push('deep');
          break;
        }
        depth++;
        em.emit(op[1], op[2]);
        depth--;
        break;
      case 'clear':
        em.clear();
        break;
    }
  };
  const called = (spec: HandlerSpec, p: unknown): void => {
    log.push(spec.arity ? `${spec.name}:${String(p)}` : spec.name);
    const k = calls.get(spec.name) ?? 0;
    calls.set(spec.name, k + 1);
    if (k < spec.times) for (const op of spec.do) exec(op);
  };
  for (const spec of script.handlers) {
    fns.set(spec.name, spec.arity ? (p: unknown) => called(spec, p) : () => called(spec, undefined));
  }
  for (const op of script.ops) {
    exec(op);
    log.push('#' + state(em));
  }
  return log;
}

const h = (name: string, does: Op[] = [], times = 1, arity: 0 | 1 = 1): HandlerSpec => ({ name, arity, times, do: does });
const on = (type: string, name: string): Op => ['on', type, name];
const off = (k: number): Op => ['off', k];
const emit = (type: string, payload: string): Op => ['emit', type, payload];
const clear: Op = ['clear'];

/** The named cases. Subscriptions are numbered from 0 in the order of the `on` calls. */
function sequences(): Script[] {
  return [
    { name: 'basic', handlers: [h('A'), h('B')], ops: [on('x', 'A'), on('x', 'B'), emit('x', 'p1'), emit('y', 'p2'), on('y', 'B'), emit('y', 'p3'), emit('x', 'p4')] },
    { name: 'emit with no handlers', handlers: [h('A')], ops: [emit('x', 'p1'), on('y', 'A'), emit('x', 'p2'), off(0), emit('y', 'p3')] },
    { name: 'unsubscribes itself during emit', handlers: [h('A', [off(0)]), h('B'), h('C')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'unsubscribes a later one during emit', handlers: [h('A', [off(2)]), h('B'), h('C')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'unsubscribes an earlier one during emit', handlers: [h('A'), h('B'), h('C', [off(0)])], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'unsubscribes every handler during emit', handlers: [h('A', [off(0), off(1), off(2)]), h('B'), h('C')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'adds a handler during emit', handlers: [h('A', [on('x', 'D')]), h('B'), h('D')], ops: [on('x', 'A'), on('x', 'B'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'adds a chain during emit', handlers: [h('A', [on('x', 'D')]), h('B'), h('D', [on('x', 'E')]), h('E', [on('x', 'A')])], ops: [on('x', 'A'), on('x', 'B'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'adds itself during emit, twice', handlers: [h('A', [on('x', 'A')], 2)], ops: [on('x', 'A'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'adds after an unsubscribe in the same emit', handlers: [h('A', [off(1), on('x', 'D')]), h('B'), h('C'), h('D')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'adds before an unsubscribe in the same emit', handlers: [h('A', [on('x', 'D'), off(1)]), h('B'), h('C'), h('D')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'unsubscribes itself and adds itself back', handlers: [h('A', [off(0), on('x', 'A')]), h('B'), h('C')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'adds to another type during emit', handlers: [h('A', [on('y', 'D')]), h('D')], ops: [on('x', 'A'), emit('x', 'p1'), emit('y', 'p2'), emit('x', 'p3'), emit('y', 'p4')] },
    { name: 'unsubscribe twice', handlers: [h('A'), h('B')], ops: [on('x', 'A'), on('x', 'B'), off(0), off(0), emit('x', 'p1'), off(1), off(1), emit('x', 'p2')] },
    { name: 'same function added twice', handlers: [h('A'), h('B')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'A'), emit('x', 'p1'), off(2), emit('x', 'p2'), on('x', 'A'), emit('x', 'p3')] },
    { name: 'same function under two types', handlers: [h('A')], ops: [on('x', 'A'), on('y', 'A'), emit('x', 'p1'), emit('y', 'p2'), off(0), emit('x', 'p3'), emit('y', 'p4')] },
    { name: 'clear', handlers: [h('A'), h('B')], ops: [on('x', 'A'), on('y', 'B'), clear, emit('x', 'p1'), emit('y', 'p2'), off(0), on('x', 'B'), emit('x', 'p3')] },
    { name: 'old unsubscribe after clear', handlers: [h('A'), h('B')], ops: [on('x', 'A'), clear, on('x', 'A'), on('x', 'B'), emit('x', 'p1'), off(0), emit('x', 'p2')] },
    { name: 'clear during emit', handlers: [h('A', [clear]), h('B'), h('C')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'clear and add during emit', handlers: [h('A', [clear, on('x', 'D')]), h('B'), h('D')], ops: [on('x', 'A'), on('x', 'B'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'nested emit', handlers: [h('A', [emit('y', 'q')]), h('B'), h('C')], ops: [on('x', 'A'), on('x', 'B'), on('y', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'nested emit of the same type', handlers: [h('A', [emit('x', 'again')], 5), h('B')], ops: [on('x', 'A'), on('x', 'B'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'nested emit after unsubscribing', handlers: [h('A', [off(1), emit('x', 'inner')]), h('B'), h('C')], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
    { name: 'handlers without a parameter', handlers: [h('A', [], 1, 0), h('B'), h('C', [on('x', 'A')], 1, 0)], ops: [on('x', 'A'), on('x', 'B'), on('x', 'C'), emit('x', 'p1'), emit('x', 'p2')] },
  ];
}

/** A script drawn from a seeded stream: 5 handlers with up to 2 reactions each, 10 to 39 top-level ops, 3 types. */
function randomScript(seed: number): Script {
  const r = inputs(seed);
  const pick = <T>(a: readonly T[]): T => a[Math.floor(r() * a.length)]!;
  const types = ['x', 'y', 'z'];
  const names = ['A', 'B', 'C', 'D', 'E'];
  const randOp = (inHandler: boolean): Op => {
    const u = r();
    if (u < 0.35) return on(pick(types), pick(names));
    if (u < 0.6) return off(Math.floor(r() * 8));
    if (u < (inHandler ? 0.92 : 0.96)) return emit(pick(types), 'p' + Math.floor(r() * 100));
    return clear;
  };
  const handlers = names.map((name) => {
    const arity: 0 | 1 = r() < 0.2 ? 0 : 1;
    const times = 1 + Math.floor(r() * 2);
    const does = Array.from({ length: Math.floor(r() * 3) }, () => randOp(true));
    return h(name, does, times, arity);
  });
  const ops = Array.from({ length: 10 + Math.floor(r() * 30) }, () => randOp(false));
  return { name: `random ${seed}`, handlers, ops };
}

export function dump(): Fixture[] {
  const withLog = (s: Script) => ({ ...s, log: run(s) });
  return [
    fixture('emitter', 'sequences', SRC, sequences().map(withLog)),
    fixture('emitter', 'random', SRC, Array.from({ length: 200 }, (_, k) => withLog(randomScript(1000 + k)))),
  ];
}
