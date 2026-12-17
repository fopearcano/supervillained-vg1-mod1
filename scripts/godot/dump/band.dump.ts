/**
 * The One-Dog Band's page against the TS (godot/src/systems/story/funk_loop.gd, godot/src/ui/story/band/focus.gd,
 * loop_player.gd, band_pad.gd, band_page.gd; godot/tests/unit/test_funk_loop.gd and test_band_page.gd), computed in the
 * harness's Chromium with src/systems/story/funkLoop.ts and src/ui/story/band/*.ts on the booted game (its pixel font and
 * the band's drawings: real PIXI, no mocks). Numbers as `d` writes them (safe integers plain, anything else "d:" bits).
 * - `funk/pattern`: { parts: LOOP_PARTS, stepsPerBeat, pattern: FUNK_PATTERN as [part, step, rate | null, volume | null] }.
 * - `funk/loops`: [{ name, bpm, steps, pattern (null: FUNK_PATTERN, else notes as above), stepSeconds, length, ops, out }]:
 *   a FunkLoop made by `fromBpm(bpm, steps, pattern)` played through ops ["due", until] | ["toggle", part] | ["beat", t];
 *   out[k] after ops[k]: [notes (a due's: [part, step, rate | null, volume | null, time, index]; a beat's: beatAt(t); a
 *   toggle's: null), on (a "0"/"1" per part of PARTS: isOn), asked (the same: isAsked)], PARTS being LOOP_PARTS and a part
 *   no loop knows ("drum"). Four bars of the real loop by chunks and by frames (toggles before, on and after beats, twice,
 *   the radiator itself), then made-up patterns and steps (a step past the loop, steps no beat divides, handed out one
 *   sixteenth at a time with toggles between them, an unknown part, no notes, BPM 0).
 * - `focus`: { tests: the TS test's rects and nextFocus over them, pages: [{ w, h, wide, finale, rects, moves }] }: a
 *   BandPage laid out at w x h (wide upright and sideways for every view), its focusables' [x, y, w, h], and `moves`
 *   [dir, from -1 .. n] -> nextFocus(rects, from, dir) for every item (and the one before and after them).
 * - `page/<band>`: { band, frames: [{ w, h, wide, tree }] }: a BandPage over that band laid out through the views in
 *   order, its drawing after each layout: `tree` the page's display tree flattened depth first, one record per node:
 *   ["c", x, y, scale x, scale y, rotation, alpha, visible, children count] (a container: the page, a pad, a pad's art, a
 *   button), ["g", x, y, alpha, visible, fills] (a Graphics: its fills, each [color, alpha, [[x, y, w, h], ...]]), ["s",
 *   art, x, y, scale x, scale y, rotation, alpha, visible, anchor x, anchor y] (a Sprite: `art` the BAND_ART drawing it
 *   shows, "bucket", "pulley0".."pulley3", "mail0", "mail1", ...), ["t", text, color, scale, maxWidth, lineGap, x, y,
 *   pivot x, pivot y, textWidth, textHeight, alpha, visible] (a PixelText).
 * - `focus.sets`: made-up rects (centres within a pixel, the cone's edge, ties, negative sizes, odd sizes
 *   whose half-pixel centres decide the cone's edge) and their moves.
 * - `pads`: each part's pad alone (padsAlone below).
 * - `runs/<name>`: { band, view [w, h, wide], clock (null: the audio has no clock; a number: its start), voices (the
 *   audio's play gives voices), ops, out }: a BandPage over a game with its own Input and an audio that logs: ops
 *   ["layout", w, h, wide], ["tap", x, y] (input.pushTap), ["key", action] (input.trigger), ["update"] (the clock moved
 *   by 1/60 when there is one, input.update(1/60), then page.update(1/60, input)), ["jump", s] (the clock moved by s: frames
 *   stalled), ["suspend"] / ["resume"] (the clock null, then back: the audio stopped under the loop), ["hidden", bool] (the
 *   app to the background and back: the clock null and back, and the loop player's visibility listener's body run while
 *   it is registered: the harness pins document.hidden to false), ["stop"] (page.stop()), ["clock", v] (the clock set),
 *   ["tick"] (input.update(1/60) and page.update(1/60, input), the clock left where it is: `edges`, at exact values). out[k] after ops[k]: [action (an update's, else null), log (since the op
 *   before: ["play", sound, delay, always, rate, volume] (the options, null when absent), ["stop", voice id]), state
 *   [focus, caption, status, PLAY's word, playing, beat n, beat phase, wasPlaying, t, origin, voices, ahead], pads (each of
 *   the six and the drummer [anim, loop: null | [on, asked], pulse, focused, drawn key], or 0 when unchanged since the op
 *   before), tree (the flattened drawing's records that changed since the op before, [[index, record], ...])]. The taps'
 *   places are computed when the op comes (a pad's or a button's centre), written as taps.
 */
import type { Container } from 'pixi.js';
import { Graphics, Sprite, type Texture } from 'pixi.js';
import { isLandscape } from '../../../src/core/app/display';
import type { Game } from '../../../src/core/app/game';
import { Input } from '../../../src/core/input';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { STORY } from '../../../src/config';
import { BAND_IDS, INSTRUMENTS, RADIATOR, levelOf, type Band, type BandId } from '../../../src/systems/campaign/band';
import { FUNK_PATTERN, FunkLoop, LOOP_PARTS, STEPS_PER_BEAT, type LoopNote, type LoopPart } from '../../../src/systems/story/funkLoop';
import { BAND_ART } from '../../../src/ui/story/band/bandArt';
import { BandPage, PaperButton } from '../../../src/ui/story/band/bandPage';
import { BandPad as BandPadClass } from '../../../src/ui/story/band/bandPad';
type BandPad = BandPadClass;
import { nextFocus, type FocusDir, type FocusRect } from '../../../src/ui/story/band/focus';
import { SIZES } from './layout.dump';
import { d, fixture, type Fixture } from './_lib';

const AREA = 'band';
const SRC_LOOP = 'src/systems/story/funkLoop.ts';
const SRC_FOCUS = 'src/ui/story/band/focus.ts';
const SRC_PAGE = 'src/ui/story/band/bandPage.ts';
const DT = 1 / 60;
const DIRS: FocusDir[] = ['up', 'down', 'left', 'right'];

/** layout.dump.ts's views, then odd ones (a half rounded) and negative ones (a negative half rounded). */
const VIEWS: [number, number][] = [
  ...SIZES,
  [431, 201], [201, 431], [345, 213], [217, 401], [99, 151], [800, 360], [-201, -431], [-431, -201], [-203, -437],
];
/** The views of the bands not laid out through them all. */
const SHORT: [number, number][] = [[216, 400], [523, 235], [431, 201], [-201, -431], [164, 258], [192, 420]];

// --- The funk loop -----------------------------------------------------------------------------------------------------

const noteOf = (n: LoopNote): unknown[] => [n.part, n.step, n.rate === undefined ? null : d(n.rate), n.volume === undefined ? null : d(n.volume)];

/** The parts a loop is asked about: LOOP_PARTS and one no loop knows. */
const PARTS: string[] = [...LOOP_PARTS, 'drum'];

type Op = [string, ...(string | number | boolean | null)[]];

function playLoop(name: string, bpm: number, steps: number, pattern: LoopNote[] | null, ops: Op[]): unknown {
  const l = pattern ? FunkLoop.fromBpm(bpm, steps, pattern) : FunkLoop.fromBpm(bpm, steps);
  const out: unknown[] = [];
  for (const op of ops) {
    let got: unknown = null;
    if (op[0] === 'due') got = l.due(op[1] as number).map((n) => [...noteOf(n), d(n.time), n.index]);
    else if (op[0] === 'toggle') l.toggle(op[1] as LoopPart);
    else if (op[0] === 'beat') got = d(l.beatAt(op[1] as number));
    else throw new Error(`band dump: loop op ${op[0]}`);
    const on = PARTS.map((p) => (l.isOn(p as LoopPart) ? '1' : '0')).join('');
    const asked = PARTS.map((p) => (l.isAsked(p as LoopPart) ? '1' : '0')).join('');
    out.push([got, on, asked]);
  }
  return {
    name, bpm: d(bpm), steps, pattern: pattern ? pattern.map(noteOf) : null, stepSeconds: d(l.stepSeconds), length: d(l.length),
    ops: ops.map((op) => op.map((x) => (typeof x === 'number' ? d(x) : x))), out,
  };
}

function loops(): unknown[] {
  const real = FunkLoop.fromBpm(STORY.BAND.BPM, STORY.BAND.STEPS);
  const s = real.stepSeconds;
  const beat = s * STEPS_PER_BEAT;
  const L = real.length;
  // Four bars by chunks: toggles half a beat before a beat, exactly on one (a due ending at a beat's time hands it out
  // only in the next call), twice before it (nothing), the radiator itself, several parts at once, and back in.
  const chunks: Op[] = [
    ['due', 0], ['due', -1], ['due', Number.NaN], ['beat', 0], ['beat', -0.001], ['beat', beat], ['beat', beat - 1e-12],
    ['due', beat * 0.5], ['toggle', 'campaign-pot'], ['due', beat * 2.5], ['toggle', 'campaign-pot'], ['due', beat * 3],
    ['due', beat * 3 + 1e-9], ['toggle', 'mail-rings'], ['toggle', 'mail-rings'], ['due', beat * 5], ['toggle', 'radiator'],
    ['toggle', 'echo-bucket'], ['toggle', 'silver-trumpet'], ['due', s * 21], ['due', s * 24], ['toggle', 'radiator'],
    ['due', L * 0.37 + L], ['toggle', 'last-chalk'], ['toggle', 'squeak-pulley'], ['toggle', 'drum'], ['due', L * 1.5],
    ['toggle', 'echo-bucket'], ['toggle', 'silver-trumpet'], ['due', L * 2], ['due', L * 2], ['beat', L * 2], ['beat', L * 2 - 1e-9],
  ];
  // Four bars by frames (the page's lookahead past the frame's time), toggles at chosen frames.
  const frames: Op[] = [];
  const toggles = new Map<number, LoopPart[]>([
    [7, ['campaign-pot']], [30, ['campaign-pot']], [31, ['mail-rings', 'radiator']], [74, ['mail-rings']], [75, ['mail-rings']],
    [150, ['echo-bucket', 'last-chalk', 'squeak-pulley', 'silver-trumpet', 'campaign-pot', 'mail-rings']], [301, ['radiator']],
    [337, ['echo-bucket', 'last-chalk']], [450, ['radiator', 'campaign-pot']],
  ]);
  let t = -STORY.BAND.LEAD;
  for (let f = 0; f < 610; f++) {
    t += DT;
    for (const p of toggles.get(f) ?? []) frames.push(['toggle', p]);
    frames.push(['due', t + STORY.BAND.LOOKAHEAD]);
  }
  const custom: LoopNote[] = [
    { part: 'radiator', step: 0 }, { part: 'echo-bucket', step: 13, rate: 0.5 }, { part: 'drum' as LoopPart, step: 3, volume: 0.25 },
    { part: 'mail-rings', step: 4, rate: 2, volume: 0 }, { part: 'radiator', step: 0, rate: 1.5 }, { part: 'last-chalk', step: 11 },
  ];
  const odd: Op[] = [['due', 0.3], ['toggle', 'drum'], ['due', 1.1], ['toggle', 'radiator'], ['due', 2.05], ['beat', 1], ['beat', 2.4]];
  // Seven sixteenths a loop (no beat divides it), handed out one at a time with parts asked between them: a toggle
  // applies at the loop's step 0 or 4 (the sixteenths 0, 4, 7, 11, 14, 18...), not at every fourth sixteenth counted
  // from the start.
  const s7 = FunkLoop.fromBpm(97.3, 7).stepSeconds;
  const bySixteenth: Op[] = [];
  for (let k = 0; k < 32; k++) {
    if (k % 3 === 1) bySixteenth.push(['toggle', 'radiator']);
    if (k % 5 === 2) bySixteenth.push(['toggle', 'mail-rings']);
    bySixteenth.push(['due', (k + 0.5) * s7]);
  }
  return [
    playLoop('real-chunks', STORY.BAND.BPM, STORY.BAND.STEPS, null, chunks),
    playLoop('real-frames', STORY.BAND.BPM, STORY.BAND.STEPS, null, frames),
    playLoop('twelve', 120, 12, custom, odd),
    playLoop('seven', 97.3, 7, custom, odd),
    playLoop('seven-by-sixteenth', 97.3, 7, custom, bySixteenth),
    playLoop('empty', 60, 8, [], [['due', 3], ['toggle', 'radiator'], ['due', 5], ['beat', 4.99]]),
    playLoop('bpm-zero', 0, 32, null, [['due', 10], ['beat', 3], ['beat', -3]]),
  ];
}

function funkPattern(): unknown {
  return { parts: [...LOOP_PARTS], stepsPerBeat: STEPS_PER_BEAT, pattern: FUNK_PATTERN.map(noteOf), bandIds: [...BAND_IDS] };
}

// --- The page's insides ------------------------------------------------------------------------------------------------

type PlayerInside = { loop: FunkLoop | null; t: number; origin: number | null; voices: unknown[]; ahead: unknown[]; playing: boolean; beat: { n: number; phase: number }; stop(): void };
type PadInside = Pick<BandPad, keyof BandPad> & { anim: number; drawn: string; pulse: number; focused: boolean; loop: { on: boolean; asked: boolean } | null };
type PageInside = Container & {
  heading: PixelText;
  pads: PadInside[];
  drummer: PadInside;
  play: PaperButton;
  prevButton: PaperButton;
  closeButton: PaperButton;
  status: PixelText;
  caption: PixelText;
  player: PlayerInside;
  focus: number;
  wasPlaying: boolean;
  focusables: (BandPad | PaperButton)[];
  layout(w: number, h: number, wide: boolean): void;
  update(dt: number, input: Input): 'prev' | 'close' | null;
  stop(): void;
};

const inside = (p: BandPage): PageInside => p as unknown as PageInside;

type TextInside = { content: { text: string; color?: string }[] };
const textOf = (t: PixelText): string => (t as unknown as TextInside).content.map((s) => s.text).join('');

type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };

/** A Graphics' fills, [color, alpha, rects] each (an empty path's fill left out). */
function fillsOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`band dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length !== ins.data.path.instructions.filter((p) => p.action !== 'moveTo').length) throw new Error('band dump: a path with more than rects');
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

/** Every drawing a pad can show, by name. */
const ART: [string, () => Texture][] = [
  ['bucket', () => BAND_ART.bucket()], ['pulley0', () => BAND_ART.pulley(0)], ['pulley1', () => BAND_ART.pulley(1)],
  ['pulley2', () => BAND_ART.pulley(2)], ['pulley3', () => BAND_ART.pulley(3)], ['trumpet', () => BAND_ART.trumpet()],
  ['board', () => BAND_ART.board()], ['stub', () => BAND_ART.stub()], ['pot', () => BAND_ART.pot()], ['pestle', () => BAND_ART.pestle()],
  ['mail0', () => BAND_ART.mail(0)], ['mail1', () => BAND_ART.mail(1)], ['radiator', () => BAND_ART.radiator()],
];

function artName(t: Texture): string {
  const hits = ART.filter(([, f]) => f() === t);
  if (hits.length !== 1) throw new Error(`band dump: a sprite's texture matches ${hits.length} drawings`);
  return hits[0]![0];
}

/** The display tree under `c` (itself first), depth first, a record a node. */
function flat(c: Container, out: unknown[] = []): unknown[] {
  if (c instanceof PixelText) {
    const st = c.style;
    out.push(['t', textOf(c), st.color, d(st.scale), d(st.maxWidth), d(st.lineGap), d(c.x), d(c.y), d(c.pivot.x), d(c.pivot.y), d(c.textWidth), d(c.textHeight), d(c.alpha), c.visible]);
    return out;
  }
  if (c instanceof Graphics) {
    out.push(['g', d(c.x), d(c.y), d(c.alpha), c.visible, fillsOf(c)]);
    return out;
  }
  if (c instanceof Sprite) {
    out.push(['s', artName(c.texture), d(c.x), d(c.y), d(c.scale.x), d(c.scale.y), d(c.rotation), d(c.alpha), c.visible, d(c.anchor.x), d(c.anchor.y)]);
    return out;
  }
  out.push(['c', d(c.x), d(c.y), d(c.scale.x), d(c.scale.y), d(c.rotation), d(c.alpha), c.visible, c.children.length]);
  for (const k of c.children) flat(k as Container, out);
  return out;
}

const json = (v: unknown): string => JSON.stringify(v);

// --- A game for the page: its own Input, an audio that logs ------------------------------------------------------------

interface FakeAudio {
  clock: number | null;
  play(name: string, opts?: { delay?: number; always?: boolean; rate?: number; volume?: number }): { stop(): void } | null;
}

function fakeAudio(log: unknown[], voices: boolean): FakeAudio {
  let id = 0;
  return {
    clock: null,
    play(name, opts = {}) {
      const o = opts as Record<string, unknown>;
      const num = (k: string): unknown => (o[k] === undefined ? null : typeof o[k] === 'number' ? d(o[k] as number) : o[k]);
      log.push(['play', name, num('delay'), num('always'), num('rate'), num('volume')]);
      if (!voices) return null;
      const n = id++;
      return { stop: () => void log.push(['stop', n]) };
    },
  };
}

function fakeGame(audio: FakeAudio): Game {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  return Object.create(live, { input: { value: new Input() }, audio: { value: audio } }) as Game;
}

/** The bands the page is drawn for. */
const BANDS: { name: string; band: Band }[] = [
  { name: 'none', band: { found: [], radiator: false } },
  { name: 'some', band: { found: ['echo-bucket', 'squeak-pulley', 'last-chalk', 'campaign-pot'], radiator: false } },
  { name: 'six', band: { found: [...BAND_IDS], radiator: false } },
  { name: 'finale', band: { found: [...BAND_IDS], radiator: true } },
  // The radiator struck, three found (the drummer plays alone; no PLAY).
  { name: 'drummer', band: { found: ['silver-trumpet', 'mail-rings', 'echo-bucket'] as BandId[], radiator: true } },
];

const bandOf = (name: string): Band => {
  const b = BANDS.find((x) => x.name === name)!.band;
  return { found: [...b.found], radiator: b.radiator };
};

// --- The page through the views -------------------------------------------------------------------------------------------

function pages(): Fixture[] {
  const out: Fixture[] = [];
  for (const { name } of BANDS) {
    const band = bandOf(name);
    const page = new BandPage(fakeGame(fakeAudio([], false)), band);
    const views = name === 'none' || name === 'finale' ? VIEWS : SHORT;
    const frames = views.map(([w, h]) => {
      const wide = isLandscape(w, h);
      page.layout(w, h, wide);
      return { w, h, wide, tree: flat(page) };
    });
    page.stop();
    page.destroy({ children: true });
    out.push(fixture(AREA, `page/${name}`, SRC_PAGE, { band, frames }));
  }
  return out;
}

// --- Focus ----------------------------------------------------------------------------------------------------------------

function focus(): unknown {
  const testRects: FocusRect[] = [
    { x: 0, y: 0, w: 40, h: 30 }, { x: 50, y: 0, w: 40, h: 30 }, { x: 0, y: 40, w: 40, h: 30 }, { x: 50, y: 40, w: 40, h: 30 },
    { x: 0, y: 80, w: 40, h: 30 }, { x: 50, y: 80, w: 40, h: 30 }, { x: 0, y: 120, w: 30, h: 14 }, { x: 60, y: 120, w: 30, h: 14 },
  ];
  const movesOf = (rects: FocusRect[]): unknown[] => DIRS.map((dir) => {
    const row: number[] = [];
    for (let from = -1; from <= rects.length; from++) row.push(nextFocus(rects, from, dir));
    return [dir, row];
  });
  const list: unknown[] = [];
  for (const name of ['some', 'finale']) {
    const page = inside(new BandPage(fakeGame(fakeAudio([], false)), bandOf(name)));
    for (const [w, h] of VIEWS) {
      for (const wide of [false, true]) {
        page.layout(w, h, wide);
        const rects = page.focusables.map((f) => ({ x: f.x, y: f.y, w: f.w, h: f.h }));
        list.push({ w, h, wide, finale: name === 'finale', rects: rects.map((r) => [d(r.x), d(r.y), d(r.w), d(r.h)]), moves: movesOf(rects) });
      }
    }
    page.stop();
    page.destroy({ children: true });
  }
  // Made-up rects: centres half a pixel, one and one and a half along (one pixel is not "that way"), the cone's edge
  // (across exactly twice along), two at the same cost (the first wins), negative and odd sizes.
  const sets: number[][][] = [
    [[0, 0, 10, 10], [0.5, 0, 10, 10], [1, 0, 10, 10], [1.5, 0, 10, 10], [0, 1, 10, 10], [0, 0.5, 10, 10], [0, 1.5, 10, 10], [-1, 0, 10, 10], [0, -1.5, 10, 10]],
    [[0, 0, 10, 10], [10, 20, 10, 10], [20, 10, 10, 10], [-20, 10, 10, 10], [10, -20.5, 10, 10], [-30, -15, 10, 10]],
    [[0, 0, 10, 10], [20, 10, 10, 10], [20, -10, 10, 10], [-20, 10, 10, 10], [-20, -10, 10, 10], [10, 20, 10, 10], [-10, 20, 10, 10]],
    [[5, 5, -10, -10], [20, 0, 3, 7], [0, 20, 0, 0], [-7.5, 3.25, 1, 1]],
    // Odd sizes whose half-pixel centres decide the cone's edge: from the first, the second lies just outside it to the
    // right (across 4.5 against along 2) and the third just inside it to the left (across 8.5 against along 4.5); a
    // floored centre would flip both.
    [[0, 0, 3, 11], [2.5, 9, 2, 2], [-3.5, 13.5, 1, 1], [5.5, -4, 2, 1]],
  ];
  const synthetic = sets.map((set) => {
    const rects = set.map(([x, y, w, h]) => ({ x: x!, y: y!, w: w!, h: h! }));
    return { rects: rects.map((r) => [d(r.x), d(r.y), d(r.w), d(r.h)]), moves: movesOf(rects) };
  });
  return { tests: { rects: testRects.map((r) => [r.x, r.y, r.w, r.h]), moves: movesOf(testRects) }, sets: synthetic, pages: list };
}

// --- Scripted runs --------------------------------------------------------------------------------------------------------

type RunOp = Op | ((p: PageInside) => Op);

const centre = (f: { x: number; y: number; w: number; h: number }): Op => ['tap', f.x + f.w / 2, f.y + f.h / 2];
const padTap = (i: number) => (p: PageInside): Op => centre(p.pads[i]!);
const drummerTap = (p: PageInside): Op => centre(p.drummer);
const playTap = (p: PageInside): Op => centre(p.play);
const prevTap = (p: PageInside): Op => centre(p.prevButton);
const closeTap = (p: PageInside): Op => centre(p.closeButton);
const updates = (n: number): Op[] => Array.from({ length: n }, (): Op => ['update']);
const key = (action: string): Op => ['key', action];

function padsOf(p: PageInside): unknown[] {
  return [...p.pads, p.drummer].map((pad) => [d(pad.anim), pad.loop ? [pad.loop.on, pad.loop.asked] : null, d(pad.pulse), pad.focused, pad.drawn]);
}

function stateOf(p: PageInside): unknown[] {
  const pl = p.player;
  const beat = pl.beat;
  return [
    p.focus, textOf(p.caption), textOf(p.status), textOf((p.play as unknown as { word: PixelText }).word), pl.playing, d(beat.n),
    d(beat.phase), p.wasPlaying, d(pl.t), pl.origin === null ? null : d(pl.origin), pl.voices.length, pl.ahead.length,
  ];
}

function run(name: string, bandName: string, view: [number, number, boolean], clock: number | null, voices: boolean, script: RunOp[]): Fixture {
  const log: unknown[] = [];
  const audio = fakeAudio(log, voices);
  audio.clock = clock;
  const game = fakeGame(audio);
  const band = bandOf(bandName);
  const page = inside(new BandPage(game, band));
  page.layout(view[0], view[1], view[2]);
  let saved: number | null = null;
  const ops: unknown[] = [];
  const out: unknown[] = [];
  let lastPads: string[] = [];
  let lastTree: string[] = [];
  for (const entry of script) {
    const op = typeof entry === 'function' ? entry(page) : entry;
    log.length = 0;
    let action: unknown = null;
    switch (op[0]) {
      case 'layout':
        page.layout(op[1] as number, op[2] as number, op[3] as boolean);
        break;
      case 'tap':
        game.input.pushTap(op[1] as number, op[2] as number);
        break;
      case 'key':
        game.input.trigger(op[1] as never);
        break;
      case 'update':
        if (audio.clock !== null) audio.clock += DT;
        game.input.update(DT);
        action = page.update(DT, game.input);
        break;
      case 'jump':
        if (audio.clock !== null) audio.clock += op[1] as number;
        break;
      case 'clock':
        audio.clock = op[1] as number;
        break;
      case 'tick':
        game.input.update(DT);
        action = page.update(DT, game.input);
        break;
      case 'suspend':
        saved = audio.clock;
        audio.clock = null;
        break;
      case 'resume':
        audio.clock = saved;
        break;
      case 'hidden': {
        const hidden = op[1] as boolean;
        if (hidden) {
          saved = audio.clock;
          audio.clock = null;
        } else audio.clock = saved;
        // The loop player's listener (registered while it plays), `if (document.hidden) this.stop()`: the harness pins
        // document.hidden to false (scripts/harness.mjs), so its body is run here as the event would run it.
        if (page.player.loop && hidden) page.player.stop();
        break;
      }
      case 'stop':
        page.stop();
        break;
      default:
        throw new Error(`band dump: op ${op[0]}`);
    }
    ops.push(op.map((x) => (typeof x === 'number' ? d(x) : x)));
    const pads = padsOf(page).map(json);
    const tree = flat(page).map(json);
    const padDiff = pads.map((s, k) => (s === lastPads[k] ? 0 : JSON.parse(s)));
    const treeDiff: unknown[] = [];
    tree.forEach((s, k) => {
      if (s !== lastTree[k]) treeDiff.push([k, JSON.parse(s)]);
    });
    if (lastTree.length && tree.length !== lastTree.length) throw new Error('band dump: the tree changed shape');
    lastPads = pads;
    lastTree = tree;
    out.push([action, [...log], stateOf(page), padDiff, treeDiff]);
  }
  page.stop();
  page.destroy({ children: true });
  return fixture(AREA, `runs/${name}`, SRC_PAGE, { band, view, clock: clock === null ? null : d(clock), voices, ops, out });
}

function runs(): Fixture[] {
  return [
    // Some found, upright: taps and keys strike the found pads (each part's movement played through), a locked pad, the
    // drummer locked, a tap on nothing, the arrows from several places, < BACK and CLOSE by keys and taps, two taps in a
    // frame, sideways, a turn back.
    run('struck', 'some', [216, 400, false], null, false, [
      ...updates(2),
      padTap(0), ...updates(30),
      key('right'), ['update'], key('confirm'), ...updates(30),
      key('down'), ['update'], key('confirm'), ...updates(30),
      key('left'), ['update'], key('confirm'), ['update'], key('down'), ['update'], key('confirm'), ...updates(30),
      key('up'), ['update'], key('up'), ['update'], key('up'), ['update'], key('right'), ['update'], key('left'), ['update'],
      padTap(5), ['update'], key('confirm'), ['update'],
      drummerTap, ['update'], key('confirm'), ['update'],
      ['tap', 107, 60], ['update'], ['tap', 5, 5], ['update'],
      key('down'), ['update'], key('right'), ['update'], key('confirm'), ['update'], key('left'), ['update'],
      key('confirm'), ['update'], key('up'), ['update'], key('up'), ['update'], key('down'), ['update'], key('down'), ['update'],
      padTap(0), closeTap, ['update'], ...updates(3),
      closeTap, padTap(3), ['update'], ...updates(29),
      prevTap, ['update'],
      ['layout', 430, 200, true], ['update'],
      padTap(2), ['update'], key('up'), ['update'], key('right'), ['update'], key('right'), ['update'], key('down'), ['update'],
      key('down'), ['update'], key('left'), ['update'], key('confirm'), ...updates(10),
      padTap(4), padTap(4), ['update'], ...updates(30),
      ['layout', 216, 400, false], ['update'],
      ['stop'], ['update'],
    ]),
    // The finale with no clock (the frame's time): the drummer struck, PLAY by keys, the pads hit on the beat, parts
    // toggled (out and back in on the beat, twice in a frame: nothing, the radiator itself, by keys), sideways while it
    // plays, STOP, PLAY again, the app to the background and back, PLAY, the Book left (stop()).
    run('finale', 'finale', [216, 400, false], null, false, [
      ['update'],
      drummerTap, ...updates(12),
      padTap(2), ...updates(28), padTap(5), ...updates(28),
      padTap(0), ['update'], key('right'), ['update'], key('confirm'), ...updates(8),
      key('down'), ['update'], key('down'), ['update'], key('down'), ['update'], key('right'), ['update'],
      key('confirm'), ...updates(20),
      padTap(4), ...updates(30),
      padTap(4), ...updates(5), padTap(4), ...updates(26),
      padTap(5), padTap(5), ...updates(30),
      drummerTap, ...updates(31),
      key('left'), ['update'], key('confirm'), ...updates(40),
      ['layout', 523, 235, true], ...updates(24),
      padTap(0), padTap(1), ...updates(30),
      playTap, ...updates(3),
      playTap, ...updates(40),
      ['hidden', true], ...updates(2), ['hidden', false], ...updates(2),
      playTap, ...updates(10),
      ['layout', 216, 400, false], ...updates(4),
      ['stop'], ...updates(2),
    ]),
    // The finale on the audio clock (from 3.25 s), voices given: notes handed ahead with their delay, rate and volume;
    // a part toggled; the frames stalled (notes behind let go); the audio stopped under the loop (it stops); PLAY again;
    // the app to the background (stops, voices silenced) and back; PLAY; STOP (voices silenced).
    run('clock', 'finale', [430, 200, true], 3.25, true, [
      ['update'],
      playTap, ...updates(50),
      padTap(0), ...updates(40),
      ['jump', 0.5], ...updates(30),
      ['suspend'], ...updates(2), ['resume'], ...updates(2),
      playTap, ...updates(45),
      ['hidden', true], ...updates(2), ['hidden', false], ['update'],
      playTap, ...updates(35),
      playTap, ...updates(3),
    ]),
  ];
}

// --- Exact boundaries ------------------------------------------------------------------------------------------------------

const f64 = new Float64Array(1);
const u64 = new BigUint64Array(f64.buffer);

/** `x` moved by k units in the last place (a positive x). */
function nudge(x: number, k: number): number {
  f64[0] = x;
  u64[0] = BigInt.asUintN(64, u64[0]! + BigInt(k));
  return f64[0]!;
}

/** A value near `guess` (within 64 ulps) for which f gives exactly `target`. */
function solve(guess: number, f: (v: number) => number, target: number): number {
  for (let r = 0; r <= 64; r++) {
    for (const k of r ? [r, -r] : [0]) {
      const v = nudge(guess, k);
      if (f(v) === target) return v;
    }
  }
  throw new Error(`band dump: no value near ${guess} gives ${target}`);
}

/** The audio clock at which the loop's time (clock - origin) is exactly `t`. */
function clockFor(p: PageInside, t: number): number {
  const origin = p.player.origin!;
  return solve(origin + t, (c) => c - origin, t);
}

/**
 * The loop's edges on the audio clock: a note reached exactly at its time (`n.time <= t`), the voices of the first
 * beat's notes exactly a second behind (`v.time > t - 1`: let go), and a note handed late exactly LOOKAHEAD behind
 * (`n.time < t - LOOKAHEAD`: still played, at once).
 */
function edges(): Fixture {
  const s = FunkLoop.fromBpm(STORY.BAND.BPM, STORY.BAND.STEPS).stepSeconds;
  const late = solve(8 * s + STORY.BAND.LOOKAHEAD, (v) => v - STORY.BAND.LOOKAHEAD, 8 * s);
  return run('edges', 'finale', [216, 400, false], 2.5, true, [
    ['update'], playTap, ['update'],
    (p) => ['clock', clockFor(p, 0)], ['tick'], ['update'], ['update'],
    (p) => ['clock', clockFor(p, 1)], ['tick'],
    (p) => ['clock', clockFor(p, late)], ['tick'], ...updates(3),
    playTap, ['update'],
  ]);
}

// --- A pad alone ------------------------------------------------------------------------------------------------------------

type PadAlone = Pick<BandPad, keyof BandPad> & { nameText: PixelText; anim: number; time: number; pulse: number; focused: boolean; loop: { on: boolean; asked: boolean } | null };

/**
 * `pads`: [{ kind, unlocked, short, label, sizes: [[w, h, tree]], ops, out, anims }]: each part's pad alone, found and
 * not, laid out at sizes the page never gives (its drawing's 2x clamp, tiny, halves, negative, its name exactly as wide as
 * the pad allows and a pixel wider; the bucket's and the drummer's also NaN and the infinities), then (found) struck and
 * stepped with a fine dt through its whole movement, its loop states, focus and pulse set (locked, struck too: it never
 * moves): ops ["layout", w, h] | ["hit"] | ["update", dt] | ["loop", null | on, asked] | ["focus", bool] | ["pulse", v],
 * out[k] the pad's flattened drawing's records that changed after ops[k] ([[index, record]]), anims[k] its `anim` then.
 */
function padsAlone(): Fixture {
  const parts: { kind: LoopPart; short: string; label: string }[] = [
    ...INSTRUMENTS.map((i) => ({ kind: i.id as LoopPart, short: i.short, label: `LEVEL ${levelOf(i.scene)}` })),
    { kind: 'radiator', short: RADIATOR.short, label: 'DRUMMER?' },
  ];
  const out: unknown[] = [];
  for (const part of parts) {
    for (const unlocked of [true, false]) {
      const pad = new BandPadClass(part.kind, unlocked, part.short, part.label) as unknown as PadAlone;
      const name = pad.nameText.textWidth;
      const sizes: [number, number][] = [[60, 60], [300, 300], [300, 40], [20, 20], [98.5, 74.5], [-98.5, -74.5], [-30, 40], [name + 4, 60], [name + 5, 60], [name + 3.5, 60]];
      // NaN and the infinities (the bucket's pads and the drummer's: the frame's redraw key writes each by name).
      if (part.kind === 'echo-bucket' || part.kind === 'radiator') sizes.push([Number.NaN, 60], [Infinity, 60], [-Infinity, 60], [60, Number.NaN], [60, Infinity]);
      const sized = sizes.map(([w, h]) => {
        pad.layout(w, h);
        return [d(w), d(h), flat(pad as unknown as Container)];
      });
      const ops: Op[] = [['layout', 98, 74]];
      if (unlocked) {
        ops.push(['pulse', 0.37], ['hit']);
        for (let k = 0; k < 110; k++) ops.push(['update', 0.0045]);
        ops.push(['hit'], ['update', 0.2], ['hit'], ['update', 0.5], ['update', 0.01]);
        ops.push(['loop', false, true]);
        for (let k = 0; k < 12; k++) ops.push(['update', 0.05]);
        ops.push(['loop', true, true], ['update', 0.01], ['loop', true, false], ['focus', true], ['update', 0.01], ['loop', null], ['update', 0.01], ['focus', false], ['update', 0.01]);
      } else ops.push(['hit'], ['update', 0.1], ['loop', true, true], ['update', 0.1], ['focus', true], ['update', 0.1]);
      let last: string[] = [];
      const anims: unknown[] = [];
      const steps = ops.map((op) => {
        switch (op[0]) {
          case 'layout':
            pad.layout(op[1] as number, op[2] as number);
            break;
          case 'hit':
            pad.hit();
            break;
          case 'update':
            pad.update(op[1] as number);
            break;
          case 'loop':
            pad.loop = op[1] === null ? null : { on: op[1] as boolean, asked: op[2] as boolean };
            break;
          case 'focus':
            pad.focused = op[1] as boolean;
            break;
          case 'pulse':
            pad.pulse = op[1] as number;
            break;
          default:
            throw new Error(`band dump: pad op ${op[0]}`);
        }
        const tree = flat(pad as unknown as Container).map(json);
        const changed: unknown[] = [];
        tree.forEach((t, k) => {
          if (t !== last[k]) changed.push([k, JSON.parse(t)]);
        });
        last = tree;
        anims.push(d(pad.anim));
        return changed;
      });
      pad.destroy({ children: true });
      out.push({ kind: part.kind, unlocked, short: part.short, label: part.label, sizes: sized, ops: ops.map((op) => op.map((x) => (typeof x === 'number' ? d(x) : x))), out: steps, anims });
    }
  }
  return fixture(AREA, 'pads', 'src/ui/story/band/bandPad.ts', out);
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'funk/pattern', SRC_LOOP, funkPattern()),
    fixture(AREA, 'funk/loops', SRC_LOOP, loops()),
    fixture(AREA, 'focus', `${SRC_FOCUS}, ${SRC_PAGE}`, focus()),
    ...pages(),
    ...runs(),
    edges(),
    padsAlone(),
  ];
}
