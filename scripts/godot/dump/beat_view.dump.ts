/**
 * The beat games' board against the TS (godot/src/ui/minigames/rhythm_view.gd and beat_figure.gd;
 * godot/tests/unit/test_beat_view.gd), computed in the harness's Chromium with src/ui/minigames/rhythmView.ts and
 * beatFigure.ts on the booted game (its pixel font, the delivered sheets and the banner strip: real PIXI, no mocks).
 * Numbers as `d` writes them (safe integers plain, anything else "d:" bits).
 * A drawing is the view's display tree flattened depth first, one record per node (band.dump.ts's format, with strokes):
 * ["c", x, y, scale x, scale y, rotation, alpha, visible, children count] (a container: the view, the figure),
 * ["g", x, y, alpha, visible, instructions] (a Graphics: each instruction [action ("fill" | "stroke"), color, alpha,
 * width (a stroke's, else null), shapes (["rect", x, y, w, h] | ["poly", closed, [x, y, ...]])]), ["s", texture, x, y,
 * anchor x, anchor y, alpha, visible] (a Sprite: `texture` the registry's name of what it shows, "<white>" for
 * PIXI's white), ["t", text, color, scale, outline, glow, glowAlpha, shadow, align, maxWidth, lineGap, x, y, pivot x,
 * pivot y, textWidth, textHeight, alpha, visible] (a PixelText). "Tree changes" are [the tree's length, [[index,
 * record]]: the records that changed since the op before (all of them when the length changed)].
 * - `tables`: { oarStrokeConst, hint: RHYTHM_HINT, pose: [[t, poseClock(t)]], oar: [[t, oarStroke(t)]], march: [{ name,
 *   frames, fps, holds (null: none), since: [s], hits: [n], out: [[marchFrame(anim, since, hits) (null: none) for
 *   each since] for each hits] }], score: [[hits, beats, need, rhythmScore(...)]] }.
 * - `views/<game>` and `runs/<name>`: { title, beats, cue, start (the tree as made), ops, out }: a RhythmView made for
 *   the game's options (PARADE_RHYTHM, ROWING_RHYTHM: title, beats, cue ?? 'RAISE') driven by ops ["layout", w, h] |
 *   ["figure", skin, pose] (setFigure) | ["paint", time, interval, countIn, need, hits, marks ("h" hit, "m" miss, "."
 *   null, one a beat), hitAt [...], status, touch, noticesBottom] (draw with that frame); out[k] the tree changes after
 *   ops[k]. `views/parade` and `views/rowing` lay the view out through layout.dump.ts's SIZES and odd and negative
 *   views, a frame painted after each; `views/fresh` paints a view as made (no layout, no figure, its first frame a
 *   win); `runs/*` play a scripted game: the frames the game would draw (systems/story/rhythm.ts stepped at 1/60 with
 *   a press schedule, the status as RhythmGame's feedback), every sixth step and the steps around each event painted,
 *   touch and keys, notices over the title; `runs/edges` hand-made frames at the boundaries (the pulse's window, the
 *   count-in's first beat and the last, a cue entering the track and fully faded in, a banner's life, the pool of
 *   four, halves rounded on a negative view).
 */
import { Container, Graphics, Sprite, Texture } from 'pixi.js';
import { DIFFICULTY, STORY } from '../../../src/config';
import { textures } from '../../../src/core/assets';
import { ensureCharacters } from '../../../src/core/assets/build';
import { CHARACTERS, type AnimDef, type CharacterKey } from '../../../src/core/assets/manifest';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { dreamSkin } from '../../../src/systems/campaign/costumes';
import { beatInterval, newRhythm, rhythmConfig, stepRhythm, type RhythmConfig } from '../../../src/systems/story/rhythm';
import { PARADE_RHYTHM, RHYTHM_EARLY, RHYTHM_EXTRA, RHYTHM_LATE, ROWING_RHYTHM, type RhythmOptions } from '../../../src/story/minigames/rhythm';
import { marchFrame, OAR_STROKE, oarStroke, poseClock, type BeatPose } from '../../../src/ui/minigames/beatFigure';
import { RHYTHM_HINT, rhythmScore, RhythmView, type RhythmFrame } from '../../../src/ui/minigames/rhythmView';
import type { RhythmLayout } from '../../../src/ui/minigames/sideways';
import { SIZES } from './layout.dump';
import { d, fixture, type Fixture } from './_lib';

const AREA = 'beat_view';
const SRC_VIEW = 'src/ui/minigames/rhythmView.ts';
const SRC_FIGURE = 'src/ui/minigames/beatFigure.ts';
const DT = 1 / 60;

/** layout.dump.ts's views, then odd ones (a half rounded), a square one (upright) and negative ones (a negative half rounded). */
const VIEWS: [number, number][] = [...SIZES, [431, 201], [201, 431], [345, 213], [217, 401], [99, 151], [300, 300], [-201, -431], [-431, -201], [-203, -437]];

const json = (v: unknown): string => JSON.stringify(v);

// --- The drawing as records ----------------------------------------------------------------------------------------------

type TextInside = { content: { text: string; color?: string }[] };
const textOf = (t: PixelText): string => (t as unknown as TextInside).content.map((s) => s.text).join('');

type Shape = { type: string; x: number; y: number; width: number; height: number; points: number[]; closePath?: boolean };
type Instr = { action: string; data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Shape }[] } } } };

/** A Graphics' instructions with a shape (fight.dump.ts's gfxOf). */
function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const prims = ins.data.path.shapePath.shapePrimitives;
    if (!prims.length) continue;
    const shapes = prims.map(({ shape: s }) => {
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      throw new Error(`beat_view dump: a ${s.type} shape`);
    });
    const stroke = ins.action === 'stroke';
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), stroke ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

/** The registry's names by texture (rebuilt once the sheets are in). */
let byTexture = new Map<Texture, string[]>();
function reindex(): void {
  byTexture = new Map();
  const map = (textures as unknown as { map: Map<string, Texture> }).map;
  for (const [name, t] of map) {
    const list = byTexture.get(t);
    if (list) list.push(name);
    else byTexture.set(t, [name]);
  }
}
function nameOf(t: Texture): string {
  if (t === Texture.WHITE) return '<white>';
  const names = byTexture.get(t);
  if (!names) throw new Error('beat_view dump: a texture the registry does not hold');
  if (names.length > 1) throw new Error(`beat_view dump: a texture under several names: ${names.join(', ')}`);
  return names[0]!;
}

/** The display tree under `c` (itself first), depth first, a record a node. */
function flat(c: Container, out: unknown[] = []): unknown[] {
  if (c instanceof PixelText) {
    const st = c.style;
    out.push([
      't', textOf(c), st.color, d(st.scale), st.outline, st.glow, d(st.glowAlpha), st.shadow, st.align, d(st.maxWidth), d(st.lineGap),
      d(c.x), d(c.y), d(c.pivot.x), d(c.pivot.y), d(c.textWidth), d(c.textHeight), d(c.alpha), c.visible,
    ]);
    return out;
  }
  if (c instanceof Graphics) {
    out.push(['g', d(c.x), d(c.y), d(c.alpha), c.visible, gfxOf(c)]);
    return out;
  }
  if (c instanceof Sprite) {
    out.push(['s', nameOf(c.texture), d(c.x), d(c.y), d(c.anchor.x), d(c.anchor.y), d(c.alpha), c.visible]);
    return out;
  }
  out.push(['c', d(c.x), d(c.y), d(c.scale.x), d(c.scale.y), d(c.rotation), d(c.alpha), c.visible, c.children.length]);
  for (const k of c.children) flat(k as Container, out);
  return out;
}

/** [the tree's length, the records of `tree` that differ from `last` ([[index, record]]): all when its length changed]. */
function changes(tree: string[], last: string[]): unknown[] {
  const out: unknown[] = [];
  tree.forEach((s, k) => {
    if (tree.length !== last.length || s !== last[k]) out.push([k, JSON.parse(s)]);
  });
  return [tree.length, out];
}

// --- The pure functions ----------------------------------------------------------------------------------------------------

function tables(): Fixture {
  const SD = STORY.RHYTHM.START_DELAY;
  const poseTimes = [-3, -SD, -SD + 1e-9, -SD - 1e-9, -1.3, -0.5, 0, -0, 0.5, 1 / 3, 13.7, 1e9, Number.NaN, Infinity, -Infinity];
  const pose = poseTimes.map((t) => [d(t), d(poseClock(t))]);
  const oarTimes: number[] = [];
  for (let k = -10; k <= 100; k++) oarTimes.push(k * 0.005);
  oarTimes.push(0, -0, OAR_STROKE, OAR_STROKE / 2, OAR_STROKE - 1e-12, OAR_STROKE + 1e-12, 1e-300, -1e-300, 0.17, 0.33999999999999997, Number.NaN, Infinity, -Infinity);
  const oar = oarTimes.map((t) => [d(t), d(oarStroke(t))]);
  // Each skin's walk, then sheets with no holds (even and odd frames), too few frames for a step, and holds short of
  // the frames (the TS reads past them).
  const anims: { name: string; a: AnimDef }[] = [
    { name: 'zampano', a: CHARACTERS.zampano.anims.walk! },
    { name: 'zampanoKnight', a: CHARACTERS.zampanoKnight.anims.walk! },
    { name: 'plain4', a: { frames: 4, fps: 9, loop: true } },
    { name: 'plain7', a: { frames: 7, fps: 10, loop: true } },
    { name: 'one', a: { frames: 1, fps: 8, loop: true } },
    { name: 'two', a: { frames: 2, fps: 6, loop: true, frameDurationsMs: [50, 70] } },
    { name: 'short', a: { frames: 8, fps: 10, loop: true, frameDurationsMs: [100, 60] } },
    { name: 'six', a: { frames: 6, fps: 12, loop: false, frameDurationsMs: [40, 45, 50, 55, 60, 65] } },
  ];
  const since = [
    -1, -0.01, -1e-12, -0, 0, 0.05, 0.09, 0.09 - 1e-12, 0.0899999999999, 0.1, 0.17, 0.17 + 1e-12, 0.18, 0.26, 0.3, 0.35, 0.37, 0.369, 0.3699999,
    1 / 9, 2 / 9, 2 / 9 - 1e-12, 0.12, 0.2, 0.25, 0.3, 0.5, 60 / STORY.PARADE.BPM - 0.01, 1, Number.NaN, Infinity,
  ];
  const hitsList = [0, 0.5, 1, 2, 3, 4, 5, 11, 12, -1, -2, 100, 101];
  const march = anims.map(({ name, a }) => ({
    name,
    frames: a.frames,
    fps: d(a.fps),
    holds: a.frameDurationsMs ? a.frameDurationsMs.map(d) : null,
    since: since.map(d),
    hits: hitsList.filter((h) => Number.isInteger(h) || h < 1).map(d),
    out: hitsList.filter((h) => Number.isInteger(h) || h < 1).map((h) => since.map((s) => {
      const f = marchFrame(a, s, h);
      return f === null ? null : d(f);
    })),
  }));
  const score: unknown[] = [];
  for (const [hits, beats, need] of [[0, 12, 8], [7, 12, 8], [8, 12, 8], [12, 12, 8], [3, 10, 6], [0, 0, 0], [1.5, 12, 8], [-1, 12, 8], [12345, 99999, 1e6]]) {
    score.push([d(hits!), d(beats!), d(need!), rhythmScore(hits!, beats!, need!)]);
  }
  return fixture(AREA, 'tables', `${SRC_FIGURE}, ${SRC_VIEW}`, { oarStrokeConst: d(OAR_STROKE), hint: { ...RHYTHM_HINT }, pose, oar, march, score });
}

// --- A view driven by ops --------------------------------------------------------------------------------------------------

type Frame = [number, number, number, number, number, string, number[], string, boolean, number];
type Op = ['layout', number, number] | ['figure', CharacterKey, BeatPose] | ['paint', ...Frame];

type ViewInside = Container & { L: RhythmLayout; setFigure(skin: CharacterKey, pose: BeatPose): void; layout(w: number, h: number): void; draw(f: RhythmFrame): void };

const markOf = (c: string): 'hit' | 'miss' | null => (c === 'h' ? 'hit' : c === 'm' ? 'miss' : null);

function frameOf(op: Frame): RhythmFrame {
  const [time, interval, countIn, need, hits, marks, hitAt, status, touch, noticesBottom] = op;
  return { time, interval, countIn, need, hits, marks: [...marks].map(markOf), hitAt, status, touch, noticesBottom };
}

const encOp = (op: Op): unknown[] => op.map((x) => (typeof x === 'number' ? d(x) : Array.isArray(x) ? x.map(d) : x));

/** A view for `o` played through `ops` (some made from the view as it stands: a function of it). */
function drive(name: string, o: RhythmOptions, ops: (Op | ((v: ViewInside) => Op[]))[]): Fixture {
  const view = new RhythmView(o.title, o.beats, o.cue ?? 'RAISE') as unknown as ViewInside;
  const start = flat(view);
  let last = start.map(json);
  const done: Op[] = [];
  const out: unknown[] = [];
  const apply = (op: Op): void => {
    if (op[0] === 'layout') view.layout(op[1], op[2]);
    else if (op[0] === 'figure') view.setFigure(op[1], op[2]);
    else view.draw(frameOf(op.slice(1) as unknown as Frame));
    const tree = flat(view).map(json);
    out.push(changes(tree, last));
    last = tree;
    done.push(op);
  };
  for (const entry of ops) {
    if (typeof entry === 'function') for (const op of entry(view)) apply(op);
    else apply(entry);
  }
  view.destroy({ children: true });
  return fixture(AREA, name, SRC_VIEW, { title: o.title, beats: o.beats, cue: o.cue ?? 'RAISE', start, ops: done.map(encOp), out });
}

// --- The views ---------------------------------------------------------------------------------------------------------------

function views(key: string, o: RhythmOptions, pose: BeatPose): Fixture {
  const interval = 60 / o.bpm;
  const ops: Op[] = [['figure', dreamSkin(), pose]];
  VIEWS.forEach(([w, h], i) => {
    ops.push(['layout', w, h]);
    // A frame of a game under way: two beats judged, one struck, the second beat's cue at the frame (or off it).
    const t = interval * (1 + (i % 3) * 0.05) + (i % 2 ? 0.02 : 0);
    ops.push(['paint', t, interval, STORY.RHYTHM.COUNT_IN, o.need, 1, 'hm' + '.'.repeat(o.beats - 2), [interval * 0.02], i % 2 ? (o.hit ?? 'ON THE BEAT!') : '', i % 4 < 2, 0]);
  });
  ops.push(['figure', 'zampano', pose], ['layout', 216, 400], ['paint', interval * 0.1, interval, STORY.RHYTHM.COUNT_IN, o.need, 1, 'h' + '.'.repeat(o.beats - 1), [interval * 0.05], '', true, 0]);
  return drive(`views/${key}`, o, ops);
}

/**
 * A view painted as made: before any layout (its default one) and before any figure (none drawn; the cues and the
 * banners all the same), its very first frame a win (the score's colour from its first draw), then a frame short of the
 * need (back to yellow) and a win again; then the figure set, a frame, an odd sideways view, a frame; then a view half
 * a pixel tall (no screen gives one: it tells the rounding after the floor's clamp from one before it).
 */
function fresh(): Fixture {
  const o = PARADE_RHYTHM;
  const I = 60 / o.bpm;
  const C = STORY.RHYTHM.COUNT_IN;
  const n = o.beats;
  // Eight struck, the last three within a banner's life of the frames (hand-made: closer than the beats).
  const hitAt = [0.01, I, 2 * I, 3 * I, 4 * I, 5 * I + 0.4, 5 * I + 0.6, 5 * I + 0.8];
  const t = 5 * I + 0.9;
  const won = 'hhhhhhhh' + '.'.repeat(n - 8);
  const ops: Op[] = [
    ['paint', t, I, C, o.need, 8, won, hitAt, o.hit ?? 'ON THE BEAT!', true, 0],
    ['paint', t + 0.05, I, C, o.need, 7, 'hhhhhhh' + '.'.repeat(n - 7), hitAt.slice(0, 7), '', false, 0],
    ['paint', t + 0.1, I, C, o.need, 8, won, hitAt, '', false, 0],
    ['figure', dreamSkin(), 'march'],
    ['paint', t + 0.15, I, C, o.need, 8, won, hitAt, '', true, 0],
    ['layout', 431, 201],
    ['paint', t + 0.2, I, C, o.need, 8, won, hitAt, o.miss ?? 'OFF BEAT', false, 0],
    // A view of half a pixel (upright: its floor at a half): the third banner (i = 2, low in its band) held at the
    // floor, rounded after the clamp; cues on the track at halves.
    ['layout', 216, 400.5],
    ['paint', 10, I, C, o.need, 3, 'hhh' + '.'.repeat(n - 3), [1, 2, 9.1], '', false, 0],
    ['paint', 9.95, I, C, o.need, 3, 'hhh' + '.'.repeat(n - 3), [1, 2, 9.1], '', false, 0],
  ];
  return drive('views/fresh', o, ops);
}

// --- Scripted games ----------------------------------------------------------------------------------------------------------

interface Script {
  /** The press times (s on the game clock) a beat k gets: offsets from its beat, none for a beat let go. */
  presses: (number[] | null)[];
  /** OPTIONS > DIFFICULTY. */
  difficulty: keyof typeof DIFFICULTY.LEVELS;
  view: [number, number];
  /** Fingers from this time to that (else keys). */
  touch: [number, number][];
  /** The notices' bottom over these times (else 0). */
  notices: [number, number, number][];
  /** Skins and poses set at these times (the first before the first frame). */
  figures: [number, CharacterKey, BeatPose][];
  /** Stop after this many seconds of game clock (Infinity: to the game's end). */
  until: number;
  /** Paint every n-th step (and the steps at and after each event). */
  stride: number;
}

function game(name: string, o: RhythmOptions, sc: Script): Fixture {
  const D = DIFFICULTY.LEVELS[sc.difficulty];
  const cfg: RhythmConfig = rhythmConfig(o, STORY.RHYTHM, D.RHYTHM_WINDOW, D.RHYTHM_TEMPO);
  const s = newRhythm(cfg);
  const interval = beatInterval(cfg);
  const pressAt: number[] = [];
  sc.presses.forEach((offs, k) => {
    for (const off of offs ?? []) pressAt.push(k * interval + off);
  });
  pressAt.sort((a, b) => a - b);
  const ops: Op[] = [['layout', sc.view[0], sc.view[1]]];
  const figures = [...sc.figures];
  let next = 0;
  let feedbackText = '';
  let feedbackUntil = -Infinity;
  let hot = 0;
  let step = 0;
  const R = STORY.RHYTHM;
  while (!s.ended && s.time < -cfg.startDelay + sc.until) {
    while (figures.length && figures[0]![0] <= s.time) {
      const [, skin, pose] = figures.shift()!;
      ops.push(['figure', skin, pose]);
    }
    let pressed = false;
    if (next < pressAt.length && s.time + DT >= pressAt[next]!) {
      pressed = true;
      while (next < pressAt.length && s.time + DT >= pressAt[next]!) next++;
    }
    const events = stepRhythm(s, cfg, pressed, DT);
    step++;
    for (const e of events) {
      if (e.kind === 'hit') [feedbackText, feedbackUntil] = [o.hit ?? 'ON THE BEAT!', s.time + R.FEEDBACK];
      else if (e.kind === 'miss') [feedbackText, feedbackUntil] = [o.miss ?? 'OFF BEAT', s.time + R.FEEDBACK];
      else if (e.kind === 'early') [feedbackText, feedbackUntil] = [RHYTHM_EARLY, s.time + R.FEEDBACK];
      else if (e.kind === 'extra') [feedbackText, feedbackUntil] = [RHYTHM_EXTRA, s.time + R.FEEDBACK];
      else if (e.kind === 'late') [feedbackText, feedbackUntil] = [RHYTHM_LATE, s.time + R.FEEDBACK_SHORT];
    }
    if (events.some((e) => e.kind !== 'click')) hot = 3;
    if (step % sc.stride !== 0 && hot <= 0) continue;
    hot--;
    const t = s.time;
    const touch = sc.touch.some(([a, b]) => t >= a && t < b);
    const notice = sc.notices.find(([a, b]) => t >= a && t < b);
    const marks = s.marks.map((m) => (m === 'hit' ? 'h' : m === 'miss' ? 'm' : '.')).join('');
    ops.push(['paint', t, interval, cfg.countIn, cfg.need, s.hits, marks, [...s.hitAt], t < feedbackUntil ? feedbackText : '', touch, notice ? notice[2] : 0]);
  }
  return drive(`runs/${name}`, o, ops);
}

// --- Exact boundaries ------------------------------------------------------------------------------------------------------

const f64 = new Float64Array(1);
const u64 = new BigUint64Array(f64.buffer);

/** `x` moved by k units in the last place (x positive, or k moving it away from zero: the bits as an integer). */
function nudge(x: number, k: number): number {
  f64[0] = x;
  u64[0] = BigInt.asUintN(64, u64[0]! + BigInt(k));
  return f64[0]!;
}

/** A value near `guess` (within `reach` ulps) for which f gives exactly `target`. */
function solve(guess: number, f: (v: number) => number, target: number, reach = 4096): number {
  for (let r = 0; r <= reach; r++) {
    for (const k of r ? [r, -r] : [0]) {
      const v = nudge(guess, k);
      if (f(v) === target) return v;
    }
  }
  throw new Error(`beat_view dump: no value near ${guess} gives ${target}`);
}

/**
 * The two doubles around `guess` (within `reach` ulps) where `pred` flips: [the last before the flip, the first after
 * it], walking up from below.
 */
function flip(guess: number, pred: (v: number) => boolean, reach = 4096): [number, number] {
  let v = guess;
  for (let k = 0; k < reach; k++) v = down(v);
  let was = pred(v);
  for (let k = 0; k < 2 * reach; k++) {
    const next = up(v);
    const now = pred(next);
    if (now !== was) return [v, next];
    v = next;
    was = now;
  }
  throw new Error(`beat_view dump: nothing flips near ${guess}`);
}

/** The double next to `x` towards +Infinity (x finite). */
function up(x: number): number {
  if (x === 0) return Number.MIN_VALUE;
  return x > 0 ? nudge(x, 1) : nudge(x, -1);
}
/** The double next to `x` towards -Infinity (x finite). */
function down(x: number): number {
  if (x === 0) return -Number.MIN_VALUE;
  return x > 0 ? nudge(x, -1) : nudge(x, 1);
}

function edges(): Fixture {
  const o = PARADE_RHYTHM;
  const I = 60 / o.bpm;
  const C = STORY.RHYTHM.COUNT_IN;
  const PULSE = 0.08;
  const n = o.beats;
  const none = '.'.repeat(n);
  const at = (time: number, marks = none, hitAt: number[] = [], extra: Partial<{ status: string; touch: boolean; notices: number; hits: number }> = {}): Op => [
    'paint', time, I, C, o.need, extra.hits ?? hitAt.length, marks, hitAt, extra.status ?? '', extra.touch ?? false, extra.notices ?? 0,
  ];
  const offBeat = (t: number): number => t - Math.round(t / I) * I;
  const pulseOps = (): Op[] => {
    const ops: Op[] = [];
    const onBeat = (t: number): boolean => Math.abs(offBeat(t)) < PULSE;
    for (const k of [-3, -2, -1, 0, 3, n - 1, n]) {
      // The window's two edges: the last instant inside and the first outside, each side of the beat.
      const [lateIn, lateOut] = flip(k * I + PULSE, onBeat);
      const [earlyOut, earlyIn] = flip(k * I - PULSE, onBeat);
      ops.push(at(k * I), at(lateIn), at(lateOut), at(earlyOut), at(earlyIn));
    }
    return ops;
  };
  const cueOps = (v: ViewInside): Op[] => {
    const L = v.L;
    const speed = STORY.RHYTHM.CUE_SPEED;
    const dOf = (k: number) => (t: number): number => (k * I - t) * speed;
    const ops: Op[] = [];
    for (const k of [0, 5, n - 1]) {
      // The cue enters the track (the first instant d <= track: shown, faded out; the one before: not shown), then
      // fully faded in, half, at the frame and past it.
      const [outside, inside] = flip(k * I - L.track / speed, (t) => dOf(k)(t) <= L.track);
      ops.push(at(outside), at(inside), at(up(inside)));
      // Exactly at the track's far end, when a double gives it (shown: d <= track; alpha 0).
      try {
        ops.push(at(solve(k * I - L.track / speed, dOf(k), L.track)));
      } catch {
        // None: the flip's two stand for it.
      }
      for (const dd of [L.track - 12, L.track - 6, L.track - 11.5, 0, -0.5, -7.5]) {
        try {
          ops.push(at(solve(k * I - dd / speed, dOf(k), dd)));
        } catch {
          // No double gives that distance exactly: the nearest stands in.
          ops.push(at(k * I - dd / speed));
        }
      }
    }
    // A judged cue is not drawn, nor one with no mark entry (fewer marks than cues).
    ops.push(at(0.1, 'hm' + '.'.repeat(n - 2), [0.02]), at(0.1, '...'));
    return ops;
  };
  const bannerOps = (): Op[] => {
    const LIFE = STORY.RHYTHM.BANNER.LIFE;
    const ops: Op[] = [];
    const hits = [0.01, I + 0.02, 2 * I - 0.03, 3 * I, 4 * I + 0.01, 5 * I - 0.02];
    // Six struck: the pool shows the last four; ages at the edges of a banner's life.
    const t0 = 5 * I + 0.4;
    ops.push(at(t0, 'hhhhhh' + '.'.repeat(n - 6), hits, { status: 'STROKE!' }));
    ops.push(at(hits[3]! + LIFE, 'hhhhhh' + '.'.repeat(n - 6), hits));
    ops.push(at(down(hits[3]! + LIFE), 'hhhhhh' + '.'.repeat(n - 6), hits));
    ops.push(at(hits[5]!, 'hhhhhh' + '.'.repeat(n - 6), hits));
    ops.push(at(down(hits[5]!), 'hhhhhh' + '.'.repeat(n - 6), hits));
    ops.push(at(hits[2]! + 0.5, 'hhh' + '.'.repeat(n - 3), hits.slice(0, 3)));
    // Six struck within a banner's life, the last two still to come (a hand-made frame): the pool takes the last four
    // only, so the first two never show in the slots the two to come leave empty.
    const near = [t0 - 0.1, t0 - 0.2, t0 - 0.3, t0 - 0.4, t0 + 0.5, t0 + 0.6];
    ops.push(at(t0, 'hhhhhh' + '.'.repeat(n - 6), near));
    // A banner fallen to the floor (a long life asked of an old hit: the floor holds it) and one at a half.
    ops.push(at(0.9, 'h' + '.'.repeat(n - 1), [0.0]), at(0.525, 'h' + '.'.repeat(n - 1), [0.0]));
    // The score turns green at the need and back.
    ops.push(at(9 * I, 'hhhhhhhh' + '.'.repeat(n - 8), hits.concat([6 * I, 7 * I])), at(9 * I + 0.01, 'hhhhhhhm' + '.'.repeat(n - 8), hits.concat([6 * I]), { hits: 7 }));
    return ops;
  };
  const noticeOps = (v: ViewInside): Op[] => {
    const ty = v.L.titleY;
    return [at(0, none, [], { notices: ty + 2 }), at(0, none, [], { notices: up(ty + 2) }), at(0, none, [], { notices: 100, touch: true }), at(0, none, [], { notices: -5 })];
  };
  const ops: (Op | ((v: ViewInside) => Op[]))[] = [
    ['layout', 216, 400], ['figure', dreamSkin(), 'march'],
    pulseOps, cueOps, bannerOps, noticeOps,
    ['layout', 430, 200],
    pulseOps, cueOps, bannerOps, noticeOps,
    // A negative view (upright: its width over its height): its halves rounded as JS rounds them.
    ['layout', -431, -201], ['figure', 'zampano', 'row'],
    cueOps, bannerOps,
    ['layout', -201, -431],
    cueOps,
    ['layout', 523, 235], ['figure', dreamSkin(), 'row'],
    () => [at(-C * I), at(0.05, 'h' + '.'.repeat(n - 1), [0.0]), at(0.17, 'h' + '.'.repeat(n - 1), [0.0]), at(OAR_STROKE, 'h' + '.'.repeat(n - 1), [0.0]), at(down(OAR_STROKE), 'h' + '.'.repeat(n - 1), [0.0])],
    // A stroke swept every 5 ms (the blade out and back, the splash while it swings past a fifth).
    () => Array.from({ length: 81 }, (_, k) => at(1 + k * 0.005, 'h' + '.'.repeat(n - 1), [1])),
    // A step swept every 10 ms after one beat struck and after two (the left step, the right step, then he stands).
    ['figure', 'zampano', 'march'],
    () => Array.from({ length: 51 }, (_, k) => at(1 + k * 0.01, 'h' + '.'.repeat(n - 1), [1])),
    () => Array.from({ length: 51 }, (_, k) => at(2 + k * 0.01, 'hh' + '.'.repeat(n - 2), [1, 2])),
  ];
  return drive('runs/edges', o, ops);
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(['zampano', dreamSkin()]);
  reindex();
  const S = STORY.RHYTHM.START_DELAY;
  return [
    tables(),
    views('parade', PARADE_RHYTHM, 'march'),
    views('rowing', ROWING_RHYTHM, 'row'),
    fresh(),
    // The parade upright on KNIGHT: struck, let go, early, an extra press, late; fingers for a while; a notice over
    // the title; the costume changed half way (the figure made again).
    game('parade-upright', PARADE_RHYTHM, {
      presses: [[0.01], [-0.04], null, [0.12], [-0.35], [0, 0.3], [0.05], null, [0.2, 0.25], [-0.02], [0.0], [0.03]],
      difficulty: 'knight', view: [216, 400], touch: [[1, 4.5]], notices: [[-1.5, -0.5, 95], [5, 6, 30]],
      figures: [[-S, dreamSkin(), 'march'], [6.1, 'zampano', 'march']], until: Infinity, stride: 6,
    }),
    // The rowing sideways on CRUSADER (a narrower window), lost: most beats let go or out of time.
    game('rowing-sideways', ROWING_RHYTHM, {
      presses: [[0.0], [0.1], [-0.2], null, null, [0.02, 0.05], [0.13], [-0.13], [0.01], null, [0.06], [0.0]],
      difficulty: 'crusader', view: [430, 200], touch: [[-3, 2], [6, 99]], notices: [[3, 4, 120]],
      figures: [[-S, 'zampano', 'row']], until: Infinity, stride: 6,
    }),
    // The parade sideways and the rowing upright on SQUIRE (a slower tempo), their first seconds.
    game('parade-sideways', PARADE_RHYTHM, {
      presses: [[0.0], [0.0], [0.15], [-0.15]], difficulty: 'squire', view: [523, 235], touch: [[0, 99]], notices: [],
      figures: [[-S, dreamSkin(), 'march']], until: 7.5, stride: 5,
    }),
    game('rowing-upright', ROWING_RHYTHM, {
      presses: [[0.0], [-0.1], [0.0, 0.05], [0.2]], difficulty: 'squire', view: [192, 420], touch: [], notices: [[-2, -1, 90]],
      figures: [[-S, dreamSkin(), 'row']], until: 7.5, stride: 5,
    }),
    edges(),
  ];
}
