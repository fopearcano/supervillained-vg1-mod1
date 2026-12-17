/**
 * BandThing's fixture (godot/src/story/band_thing.gd; godot/tests/unit/test_band_steps.gd), computed in the harness's
 * Chromium with src/story/bandThing.ts on the booted game (its PIXI, src/ui/story/band/bandWorldArt.ts's drawings: no
 * strip of the band is delivered, `deliveredWorldArt` gives null for every frame, checked here). Numbers as `d` writes
 * them.
 * - `runs`: for every WorldThing, three runs of a thing made at a place (fractional, negative, a screen x of -0.5 that
 *   Math.round takes to -0, a lift `z`), each { kind, gx, gy, z, init, ops, states }:
 *   init { cull: the cullBox [x, y, w, h], pos: [x, y] after the constructor's sync(1) (its `position`), frames: each
 *   frame's drawing [width, height] (worldArt(kind, f) for f < WORLD_FRAMES[kind]), note: the note's two [width,
 *   height], anchor: WORLD_ANCHOR[kind] [x, y] }; ops, applied in order: ["update", dt], ["strike"], ["set", member
 *   ("lowered", "mirrored", "cue"), value]; states[0] after the constructor, states[k + 1] after ops[k]: [body texture
 *   ("<kind><frame>", the worldArt frame it is, or "?" for another), body x, body scale x, note visible (0/1), note
 *   texture ("note<frame>" or "?"), note x, note y, time, struck] (`time` and `struck` the private clocks).
 *   Run "steps": 160 steps of 1/60 s with strikes, and lowered / mirrored / cue switched, at random (`inputs(9101 +
 *   kind)`). Run "edges": strikes followed by the exact dts that leave `struck` at 0.275 (k = 0.55 exactly: the pot's
 *   pestle up, its shake on), the double above it, 0.3 (k = 0.6: the trumpet's kick off) and the double above, exactly
 *   0 (k = 0), the smallest left over (k > 0), past 0 (Math.max's 0), a dt of 0; the clock past 1, 2 and 20 s (the
 *   pulley's frame past its four, the note's bob round its cycle). Run "big": a lifted thing far from the origin,
 *   mirrored and lowered from the start, struck again and again while it moves.
 * - `art`: the drawings by frame (godot/src/ui/story/band/band_art.gd, band_world_art.gd: which baked drawing a key
 *   and a frame give): { band: BAND_ART's keys in order, frames 0 to 7: [key, frame, width, height, the first frame
 *   giving the same texture, the texture's number (the same number, the same texture: over every key)]; closeUps:
 *   closeUpArt of every PAD_ART id: [id, width, height, the BAND_ART key and frame giving the same texture]; world:
 *   worldArt of every thing and the note, frames -3 to 7: [kind, frame, width, height, the first frame giving the same
 *   texture, the texture's number (over every thing)] } (no strip delivered: deliveredPulley null for every frame).
 */
import { STORY } from '../../../src/config';
import { BandThing } from '../../../src/story/bandThing';
import { BAND_ART, PAD_ART, closeUpArt, deliveredPulley } from '../../../src/ui/story/band/bandArt';
import { WORLD_ANCHOR, WORLD_FRAMES, deliveredWorldArt, worldArt, type WorldThing } from '../../../src/ui/story/band/bandWorldArt';
import type { Sprite, Texture } from 'pixi.js';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'band_thing';
const KINDS: readonly WorldThing[] = ['pulley', 'trumpet', 'stub', 'pot', 'radiator', 'board'];
const DT = 1 / 60;
const STEPS = 160;
const ANIM = STORY.BAND.THING_ANIM;

type Op = [string, ...unknown[]];

/** The double just above x (x finite and positive). */
function nextUp(x: number): number {
  const v = new DataView(new ArrayBuffer(8));
  v.setFloat64(0, x);
  v.setBigUint64(0, v.getBigUint64(0) + 1n);
  return v.getFloat64(0);
}

/** The dt that leaves `struck` (ANIM after a strike) at `s` exactly: checked, or the dump fails. */
function dtTo(s: number): number {
  const dt = ANIM - s;
  if (Math.max(0, ANIM - dt) !== s) throw new Error(`band_thing: no exact dt to ${s}`);
  return dt;
}

/** Which of `kind`'s frames `t` is ("<kind><f>"), or "?". */
function texName(kind: WorldThing | 'note', t: Texture): string {
  for (let f = 0; f < WORLD_FRAMES[kind]; f++) if (worldArt(kind, f) === t) return `${kind}${f}`;
  return '?';
}

function size(t: Texture): number[] {
  return [d(t.width) as number, d(t.height) as number];
}

function state(thing: BandThing): unknown[] {
  const p = thing as unknown as { body: Sprite; note: Sprite; time: number; struck: number };
  return [
    texName(thing.kind, p.body.texture),
    d(p.body.x),
    d(p.body.scale.x),
    p.note.visible ? 1 : 0,
    texName('note', p.note.texture),
    d(p.note.x),
    d(p.note.y),
    d(p.time),
    d(p.struck),
  ];
}

function apply(thing: BandThing, op: Op): void {
  switch (op[0]) {
    case 'update':
      thing.update(op[1] as number);
      break;
    case 'strike':
      thing.strike();
      break;
    case 'set':
      (thing as unknown as Record<string, boolean>)[op[1] as string] = op[2] as boolean;
      break;
    default:
      throw new Error(`band_thing: unknown op ${String(op[0])}`);
  }
}

function encOp(op: Op): unknown[] {
  return op[0] === 'update' ? ['update', d(op[1] as number)] : [...op];
}

function run(kind: WorldThing, gx: number, gy: number, z: number, ops: Op[]): unknown {
  const thing = new BandThing(kind, gx, gy, z);
  const frames: number[][] = [];
  for (let f = 0; f < WORLD_FRAMES[kind]; f++) frames.push(size(worldArt(kind, f)));
  const init = {
    cull: [d(thing.cullBox.x), d(thing.cullBox.y), d(thing.cullBox.w), d(thing.cullBox.h)],
    pos: [d(thing.position.x), d(thing.position.y)],
    frames,
    note: [size(worldArt('note', 0)), size(worldArt('note', 1))],
    anchor: [d(WORLD_ANCHOR[kind].x), d(WORLD_ANCHOR[kind].y)],
  };
  const states: unknown[] = [state(thing)];
  for (const op of ops) {
    apply(thing, op);
    states.push(state(thing));
  }
  thing.destroy();
  return { kind, gx: d(gx), gy: d(gy), z: d(z), init, ops: ops.map(encOp), states };
}

/** 160 steps at 1/60 s with strikes and switches at random. */
function steps(k: number): Op[] {
  const next = inputs(9101 + k);
  const ops: Op[] = [];
  for (let s = 0; s < STEPS; s++) {
    const c = next();
    if (c < 0.05) ops.push(['strike']);
    else if (c < 0.07) ops.push(['set', 'lowered', next() < 0.5]);
    else if (c < 0.09) ops.push(['set', 'mirrored', next() < 0.5]);
    else if (c < 0.1) ops.push(['set', 'cue', next() < 0.5]);
    ops.push(['update', DT]);
  }
  return ops;
}

/** The strike's edges and the clocks' turns. */
function edges(): Op[] {
  const ops: Op[] = [];
  const hit = (...dts: number[]) => {
    ops.push(['strike']);
    for (const dt of dts) ops.push(['update', dt]);
  };
  hit(dtTo(0.275), DT); // k = 0.55 exactly: the pot's frame 0 and its shake
  hit(dtTo(nextUp(0.275)), 0); // k a hair over 0.55: the pot's frame 1, no shake; a dt of 0
  hit(dtTo(0.3), DT); // k = 0.6 exactly: the trumpet not kicked
  hit(dtTo(nextUp(0.3))); // a hair over 0.6: kicked
  hit(ANIM); // exactly 0 left: k = 0
  hit(dtTo(2 ** -54)); // the smallest left over (0.5's ulp below it): k > 0
  hit(ANIM + 0.1); // past 0: Math.max's 0
  ops.push(['set', 'lowered', true], ['update', DT], ['set', 'mirrored', true], ['update', DT], ['set', 'cue', false], ['update', DT]);
  ops.push(['update', 1], ['update', 0.5], ['update', 0.25]);
  hit(DT, DT, DT);
  ops.push(['set', 'cue', true], ['update', 17.3]);
  for (let s = 0; s < 40; s++) ops.push(['update', DT]);
  return ops;
}

/** Mirrored and lowered from the start, struck again and again. */
function big(k: number): Op[] {
  const next = inputs(9201 + k);
  const ops: Op[] = [['set', 'mirrored', true], ['set', 'lowered', true]];
  for (let s = 0; s < 90; s++) {
    if (s % 11 === 0) ops.push(['strike']);
    ops.push(['update', next() < 0.8 ? DT : next() * 0.2]);
  }
  return ops;
}

/** The drawings by frame: which texture a key (or a thing) and a frame give, and its size. */
function art(): unknown {
  /** A texture's number: the same texture, the same number. */
  const numbered = (all: Texture[], t: Texture): number => {
    if (!all.includes(t)) all.push(t);
    return all.indexOf(t);
  };
  const band: unknown[] = [];
  const bandAll: Texture[] = [];
  for (const [key, fn] of Object.entries(BAND_ART) as Array<[string, (frame: number) => Texture]>) {
    const seen: Texture[] = [];
    for (let f = 0; f < 8; f++) {
      const t = fn(f);
      const same = seen.indexOf(t);
      seen.push(t);
      band.push([key, f, d(t.width), d(t.height), same === -1 ? f : same, numbered(bandAll, t)]);
    }
  }
  const closeUps: unknown[] = [];
  for (const id of Object.keys(PAD_ART) as Array<keyof typeof PAD_ART>) {
    const t = closeUpArt(id);
    let from: unknown[] = [];
    for (const [key, fn] of Object.entries(BAND_ART) as Array<[string, (frame: number) => Texture]>)
      for (let f = 0; f < 4 && from.length === 0; f++) if (fn(f) === t) from = [key, f];
    closeUps.push([id, d(t.width), d(t.height), ...from]);
  }
  const world: unknown[] = [];
  const worldAll: Texture[] = [];
  const frames = [-3, -2, -1, 0, 1, 2, 3, 4, 5, 6, 7];
  for (const kind of [...KINDS, 'note'] as const) {
    const seen: Texture[] = [];
    for (const f of frames) {
      const t = worldArt(kind, f);
      const same = seen.indexOf(t);
      seen.push(t);
      world.push([kind, f, d(t.width), d(t.height), same === -1 ? f : frames[same], numbered(worldAll, t)]);
    }
  }
  return { band, closeUps, world };
}

export function dump(): Fixture[] {
  if (0.275 / ANIM !== 0.55 || 0.3 / ANIM !== 0.6) throw new Error('band_thing: the edges assume THING_ANIM = 0.5');
  for (const kind of [...KINDS, 'note'] as const)
    for (let f = 0; f < WORLD_FRAMES[kind]; f++)
      if (deliveredWorldArt(kind, f) !== null) throw new Error(`band_thing: ${kind} ${f} is delivered: the fixture assumes drawings`);
  for (let f = 0; f < 4; f++) if (deliveredPulley(f) !== null) throw new Error(`band_thing: bookPulley ${f} is delivered`);
  const runs: unknown[] = [];
  KINDS.forEach((kind, k) => {
    runs.push(run(kind, 3.25, 7.5, 0, steps(k)));
    runs.push(run(kind, -0.03125, 0, 0, edges()));
    runs.push(run(kind, 41.7, -12.35, 3, big(k)));
  });
  return [
    fixture(AREA, 'runs', 'src/story/bandThing.ts', runs),
    fixture(AREA, 'art', 'src/ui/story/band/bandArt.ts, src/ui/story/band/bandWorldArt.ts', art()),
  ];
}
