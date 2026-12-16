/**
 * The story's dialogue box, cards and close-up against the TS (godot/src/ui/story/dialogue_box.gd, card_layer.gd,
 * showcase.gd; godot/tests/unit/test_story_ui.gd), computed in the harness's Chromium with src/ui/story/dialogueBox.ts,
 * cardLayer.ts and showcase.ts on the booted game (its textures, its pixel font: real PIXI, no mocks). Every portrait
 * the speakers name is made first (`ensureCharacters`, awaited), so a line's portrait is there when it is shown (Godot
 * makes them at once). Numbers as `d` writes them (safe integers plain, anything else "d:" bits); every one comes from
 * + - * /, Math.round, Math.floor, Math.ceil, Math.min and Math.max: exact. A text's state is [content, x, y, textWidth,
 * textHeight, visible] where `content` is its spans as [[text, color | null], ...]; a Graphics' contents are an index
 * into the fixture's `gfx` (as scripts/godot/dump/hud.dump.ts writes them: [action, color, alpha, width | null, shapes],
 * with a sixth item, a stroke's `alignment`, null for a fill).
 * - `wrap`: { views, texts: [[speaker, text], ...] (every say line, prompt and option label of the scripts, each once:
 *   scripts/godot/dump/_story_texts.ts), cases: per text, per view [boxH, text maxWidth, textWidth, textHeight, [line
 *   lengths]] } after show(speaker, text) and finish(); the lines are layoutLines' over the text's glyphs at its
 *   maxWidth (what the dialogue's text wraps to).
 * - `box`: { views (a grid upright and sideways and the TS tests' views), lines: [[speaker, text], ...], cases: per
 *   view, per line [openTop, boxX, boxW, boxH, portrait [x, y], speakerText state, text state, more state, bg gfx] }
 *   after layout(w, h), show(speaker, line), finish(); then `hidden`: per view openTop after hide() (null).
 * - `speakers`: { views, cases: [[speaker, mapped, view index, speakerText state, its colour, portrait [name, x, y,
 *   scale]]] }:
 *   show(speaker, 'A LINE.') for every speaker of SPEAKERS and unknown ones (then the Professor again, after a
 *   sparkle), upright and sideways, with portraitFor
 *   the identity and (mapped) bagnaskiz to bagnaskizMarshal, jack to jackKnight, santina to nobodyAtAll (a key with
 *   no art: the empty texture); the portrait's name is the first of [<who>_portrait, <who>_idle_S_0, professorFace_0, sparkle_0] the
 *   registry gives for its texture, or EMPTY, WHITE.
 * - `choices`: { cases: [[view, line, options, state]] }: layout, show(speaker, line), setChoices(options): state is
 *   { selected, keyboard, cols, dirs, buttons: [[boxX, boxY, boxW, boxH, locked, text state, box gfx]] }.
 * - `run`: a scripted dialogue: { ops, states, gfx }: ops ["layout", w, h], ["cps", cps], ["show", speaker, line],
 *   ["finish"], ["hide"], ["choices", options], ["keys", [actions], go], ["tap", x, y], ["update", dt]; states[k]
 *   after ops[k]: [pick (keys and tap: updateChoices' result, else null), visible, typing, shown, text content, more
 *   visible, hasChoices, selected, keyboard, openTop, button gfx indexes].
 * - `typing`: { lines: [[speaker, text]], runs: [[line index, cps, dt, finishAt | null, [[content, typing, more
 *   visible], ...]]] }: show then update(dt) steps (finish() before step `finishAt` when set) to the end and 20 more.
 * - `cards`: { views, cards: [[big, small, color, dim, above]], cases: per card, per view (all the views for the
 *   sample's first cards, three views for every card of the scripts: `which`) [big state, big scale, big color, small
 *   state, above state, tap [x, y], dim gfx] } after layout(w, h), show(...).
 * - `card_run`: { ops, states, gfx }: ops ["layout", w, h], ["show", big, small, color, dim, above], ["showTap", on],
 *   ["hide"], ["update", dt]; states[k]: [visible, tap visible, big state, small state, above state, tap [x, y], dim gfx].
 * - `showcase`: { ops, states, gfx, textures }: ops ["view", leftHanded, playerX | null, dialogueTop | null, hudBottom,
 *   noticesBottom] (what the host answers from then on), ["layout", w, h], ["show", texture index, caption, hold |
 *   null], ["hide"], ["update", dt]; `textures` the textures' [w, h]; states[k]: [visible, alpha, t, hold, atLeft,
 *   placed cx, placed top, noticeFloor, texture index | null, picture [x, y, scale], caption state, frame gfx, next
 *   texture index | null].
 */
import { Texture, TextureSource, type Graphics, type Sprite } from 'pixi.js';
import { STORY } from '../../../src/config';
import { textures } from '../../../src/core/assets';
import { ensureCharacters } from '../../../src/core/assets/build';
import { CHARACTERS, spriteName, textureName } from '../../../src/core/assets/manifest';
import { Input } from '../../../src/core/input';
import { pixelFont } from '../../../src/core/render/text/pixelFont';
import { layoutLines, type PixelText } from '../../../src/core/render/text/pixelText';
import { CardLayer } from '../../../src/ui/story/cardLayer';
import { DialogueBox, type ChoiceView } from '../../../src/ui/story/dialogueBox';
import { Showcase } from '../../../src/ui/story/showcase';
import { SPEAKERS, speakerOf } from '../../../src/ui/story/speakers';
import { C } from '../../../src/ui/widgets/retro';
import { d, enc, fixture, type Fixture } from './_lib';
import { storyTexts } from './_story_texts';

const AREA = 'story_ui';
const SRC_BOX = 'src/ui/story/dialogueBox.ts';
const SRC_CARD = 'src/ui/story/cardLayer.ts';
const SRC_SHOW = 'src/ui/story/showcase.ts';
const DT = 1 / 60;

// --- Shared readers --------------------------------------------------------------------------------------------------

function contentOf(t: PixelText): unknown[] {
  const spans = (t as unknown as { content: { text: string; color?: string }[] }).content;
  return spans.map((s) => [s.text, s.color ?? null]);
}

function textState(t: PixelText): unknown[] {
  return [contentOf(t), d(t.position.x), d(t.position.y), d(t.textWidth), d(t.textHeight), t.visible];
}

type Instr = {
  action: string;
  data: {
    style: { color: number; alpha: number; width: number; alignment?: number };
    path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } };
  };
};

/** A Graphics' contents (hud.dump.ts's, with a stroke's alignment). */
function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number; radius: number; points: number[]; closePath?: boolean };
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'circle') return ['circle', d(s.x), d(s.y), d(s.radius)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`story_ui dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    const stroke = ins.action === 'stroke';
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), stroke ? d(ins.data.style.width) : null, shapes, stroke ? d(ins.data.style.alignment ?? 0.5) : null]);
  }
  return out;
}

/** A table of distinct Graphics contents: `index(g)` its place in `gfx`. */
function gfxTable(): { gfx: unknown[]; index: (g: Graphics) => number } {
  const keys: string[] = [];
  const gfx: unknown[] = [];
  return {
    gfx,
    index(g: Graphics): number {
      const v = gfxOf(g);
      const key = JSON.stringify(v);
      let k = keys.indexOf(key);
      if (k < 0) {
        k = keys.length;
        keys.push(key);
        gfx.push(v);
      }
      return k;
    },
  };
}

/** The dialogue box's private parts. */
type BoxParts = {
  bg: Graphics;
  portrait: Sprite;
  speakerText: PixelText;
  text: PixelText;
  more: PixelText;
  boxH: number;
  boxX: number;
  boxW: number;
  shown: number;
  choiceList: { buttons: unknown[]; selected: number; keyboard: boolean };
  choiceCols: number;
  choiceNav: { dirs: readonly string[] };
};
const parts = (b: DialogueBox) => b as unknown as BoxParts;

/** A choice button's private parts. */
type ButtonParts = { box: Graphics; text: PixelText; boxX: number; boxY: number; boxW: number; boxH: number; locked: boolean };

// --- Views -------------------------------------------------------------------------------------------------------------

/** The TS tests' views and a grid upright (192..270 x 310..600) and sideways (320..642 x 198..270). */
function gridViews(): [number, number][] {
  const out: [number, number][] = [
    [216, 400],
    [192, 310],
    [480, 216],
    [341, 211],
    [430, 200],
    [523, 235],
  ];
  for (let w = 192; w <= 270; w += 26) for (let h = 310; h <= 600; h += 58) out.push([w, h]);
  for (let w = 320; w <= 642; w += 46) for (let h = 198; h <= 270; h += 24) out.push([w, h]);
  return out;
}

/** The widths the dialogue wraps at: 192, 216, 270 upright; sideways the box's three text widths (320, 341, and 400 wide). */
const WRAP_VIEWS: [number, number][] = [
  [192, 400],
  [216, 400],
  [270, 400],
  [320, 198],
  [341, 211],
  [480, 216],
];

function dialogueTexts(): [string, string][] {
  const seen = new Set<string>();
  const out: [string, string][] = [];
  for (const t of storyTexts()) {
    if (t.kind !== 'say' && t.kind !== 'ask' && t.kind !== 'option') continue;
    const key = `${t.speaker}|${t.text}`;
    if (seen.has(key)) continue;
    seen.add(key);
    out.push([t.speaker ?? 'zampano', t.text]);
  }
  return out;
}

/** portraitFor's mapping in the `speakers` cases: two dream costumes and a key with no art (the empty texture). */
const MAPPED: Record<string, string> = { bagnaskiz: 'bagnaskizMarshal', jack: 'jackKnight', santina: 'nobodyAtAll' };

/** Every portrait a speaker can show, made (the TS makes a missing one later, Godot at once). */
async function makePortraits(): Promise<void> {
  const keys = new Set<string>();
  for (const sp of Object.values(SPEAKERS)) if (sp.portrait && sp.portrait !== 'professor' && sp.portrait in CHARACTERS) keys.add(sp.portrait);
  for (const k of Object.values(MAPPED)) keys.add(k);
  await ensureCharacters(keys);
}

// --- wrap ----------------------------------------------------------------------------------------------------------------

function wrap(): Fixture {
  const texts = dialogueTexts();
  const adv = pixelFont().advance;
  const cases = texts.map(() => [] as unknown[]);
  for (const [w, h] of WRAP_VIEWS) {
    const box = new DialogueBox();
    box.layout(w, h);
    const p = parts(box);
    texts.forEach(([speaker, text], k) => {
      box.show(speaker, text);
      box.finish();
      const maxWidth = p.text.style.maxWidth;
      const maxChars = Math.max(1, Math.floor(maxWidth / adv));
      const lines = layoutLines(
        [...text].map((ch) => ({ ch, color: '#fff' })),
        maxChars,
      ).map((l) => l.line.length);
      cases[k]!.push([d(p.boxH), d(maxWidth), d(p.text.textWidth), d(p.text.textHeight), lines]);
    });
    box.destroy({ children: true });
  }
  return fixture(AREA, 'wrap', SRC_BOX, { views: WRAP_VIEWS, texts, cases });
}

// --- box -----------------------------------------------------------------------------------------------------------------

const BOX_LINES: [string, string][] = [
  ['santina', 'HELLO.'],
  ['marshal', 'MESSIRE, THE PILGRIMS OWE THE VENETIANS A WEIGHT OF SILVER, AND THE DOGE WAITS FOR IT ON THE LIDO.'],
  [
    'niketas',
    'THOSE OF THE WEST CAME AS PILGRIMS AND STAYED AS MASTERS. I SAW THE CITY BURN THREE TIMES IN ONE YEAR, AND EACH TIME THE LATINS SAID IT WAS THE LAST. IN GOD\'S NAME, WHAT WERE THEY LOOKING FOR, IF NOT THIS?',
  ],
  ['professor', 'AND THAT, MY FRIENDS, IS WHERE THE CHRONICLE STOPS.'],
];

function box(): Fixture {
  const views = gridViews();
  const table = gfxTable();
  const cases: unknown[] = [];
  const hidden: unknown[] = [];
  for (const [w, h] of views) {
    const b = new DialogueBox();
    b.layout(w, h);
    const p = parts(b);
    const row: unknown[] = [];
    for (const [speaker, line] of BOX_LINES) {
      b.show(speaker, line);
      b.finish();
      row.push([
        d(b.openTop!),
        d(p.boxX),
        d(p.boxW),
        d(p.boxH),
        [d(p.portrait.position.x), d(p.portrait.position.y)],
        textState(p.speakerText),
        textState(p.text),
        textState(p.more),
        table.index(p.bg),
      ]);
    }
    cases.push(row);
    b.hide();
    hidden.push(b.openTop);
    b.destroy({ children: true });
  }
  return fixture(AREA, 'box', SRC_BOX, { views, lines: BOX_LINES, cases, hidden, gfx: table.gfx });
}

// --- speakers ------------------------------------------------------------------------------------------------------------

function portraitName(t: Texture, who: string | null): string {
  if (t === Texture.EMPTY) return 'EMPTY';
  const candidates = who ? [`${who}_portrait`, textureName(who as never, 'idle', 'S', 0)] : [];
  candidates.push(spriteName('professorFace'), spriteName('sparkle'));
  for (const c of candidates) if (textures.has(c) && textures.get(c) === t) return c;
  if (t === Texture.WHITE) return 'WHITE';
  return '?';
}

function speakers(): Fixture {
  const keys = [...Object.keys(SPEAKERS), 'nobody', 'the doge', '', 'professor'];
  const views: [number, number][] = [
    [216, 400],
    [480, 216],
  ];
  const cases: unknown[] = [];
  views.forEach(([w, h], v) => {
    for (const mapped of [false, true]) {
      const b = new DialogueBox();
      if (mapped) b.portraitFor = (k) => (MAPPED[k] ?? k) as never;
      b.layout(w, h);
      const p = parts(b);
      for (const key of keys) {
        b.show(key, 'A LINE.');
        const sp = speakerOf(key);
        const who = sp.portrait && sp.portrait !== 'professor' && sp.portrait in CHARACTERS ? (mapped ? (MAPPED[sp.portrait] ?? sp.portrait) : sp.portrait) : null;
        cases.push([key, mapped, v, textState(p.speakerText), p.speakerText.style.color, [portraitName(p.portrait.texture, who), d(p.portrait.position.x), d(p.portrait.position.y), d(p.portrait.scale.x)]]);
      }
      b.destroy({ children: true });
    }
  });
  return fixture(AREA, 'speakers', SRC_BOX, { views, cases });
}

// --- choices -------------------------------------------------------------------------------------------------------------

const OPTION_SETS: ChoiceView[][] = [
  [{ label: 'YES' }, { label: 'NO' }],
  [{ label: 'TAKE THE CROSS' }, { label: 'STAY HOME' }, { label: 'ASK THE PROFESSOR' }],
  [{ label: 'ONE' }, { label: 'TWO' }, { label: 'THREE' }, { label: 'FOUR' }],
  [{ label: 'ONE' }, { label: 'TWO', locked: 'TOO UNMOVED' }, { label: 'THREE' }, { label: 'FOUR' }, { label: 'FIVE' }],
  [{ label: 'A VERY LONG ANSWER THAT WRAPS ON TWO LINES AT LEAST, EVEN ON A WIDE VIEW' }, { label: 'SHORT', locked: 'TOO UNMOVED' }, { label: 'THIRD' }],
  [{ label: 'X', locked: 'NO' }, { label: 'GO' }, { label: 'WAIT' }],
  [{ label: 'ALL LOCKED', locked: 'NOT YET' }, { label: 'THIS TOO', locked: 'NOT YET EITHER, AND FOR A LONG WHILE' }],
  [{ label: 'ALONE' }],
  [],
];

const CHOICE_VIEWS: [number, number][] = [
  [216, 400],
  [192, 310],
  [270, 600],
  [480, 216],
  [341, 211],
  [320, 198],
  [642, 270],
];

function buttonsOf(b: DialogueBox, index: (g: Graphics) => number): unknown[] {
  return parts(b).choiceList.buttons.map((x) => {
    const c = x as ButtonParts;
    return [d(c.boxX), d(c.boxY), d(c.boxW), d(c.boxH), c.locked, textState(c.text), index(c.box)];
  });
}

function choices(): Fixture {
  const table = gfxTable();
  const cases: unknown[] = [];
  CHOICE_VIEWS.forEach(([w, h], v) => {
    OPTION_SETS.forEach((options, k) => {
      const b = new DialogueBox();
      b.layout(w, h);
      const line = BOX_LINES[k % 3]!;
      b.show(line[0], line[1]);
      b.finish();
      b.setChoices(options);
      const p = parts(b);
      cases.push([
        v,
        k % 3,
        k,
        { selected: d(p.choiceList.selected), keyboard: p.choiceList.keyboard, cols: d(p.choiceCols), dirs: [...p.choiceNav.dirs], buttons: buttonsOf(b, table.index) },
      ]);
      b.destroy({ children: true });
    });
  });
  return fixture(AREA, 'choices', SRC_BOX, { views: CHOICE_VIEWS, lines: BOX_LINES.slice(0, 3), options: OPTION_SETS, cases, gfx: table.gfx });
}

// --- run -----------------------------------------------------------------------------------------------------------------

type Op = [string, ...unknown[]];

function runScript(): Op[] {
  const ops: Op[] = [];
  const steps = (n: number, dt = DT) => {
    for (let k = 0; k < n; k++) ops.push(['update', dt]);
  };
  ops.push(['update', DT], ['layout', 216, 400], ['show', 'zampano', 'WHERE IS THE BALL? THE PILGRIMS HAVE IT, OUTREMER.']);
  steps(80);
  ops.push(['show', 'marshal', 'MESSIRE, YOU WILL COME?'], ['update', DT], ['finish']);
  steps(5);
  ops.push(['choices', OPTION_SETS[1]]);
  steps(30);
  ops.push(['keys', ['down'], false]);
  steps(10);
  ops.push(['keys', ['down'], false], ['keys', ['left', 'right'], false], ['keys', [], true]);
  // Turned sideways with the choices up: the selection and the marker kept, the grid's arrows.
  ops.push(['layout', 480, 216]);
  steps(20);
  ops.push(['keys', ['right'], false], ['keys', ['down'], false], ['keys', ['up', 'left'], false], ['keys', [], true]);
  ops.push(['choices', OPTION_SETS[3]], ['keys', ['right'], false], ['keys', ['right'], true]);
  ops.push(['tap', 0, 0], ['tap', 200, 150], ['tap', 300, 160]);
  steps(15, 0.05);
  // Back upright on a short phone; taps round the boxes.
  ops.push(['layout', 192, 310], ['tap', 10, 200], ['tap', 100, 230], ['tap', 100, 255]);
  ops.push(['choices', OPTION_SETS[5]], ['keys', ['up'], false], ['keys', [], true], ['hide']);
  steps(10);
  ops.push(['cps', STORY.TEXT_CPS.fast], ['layout', 523, 235], ['show', 'nobody', 'A SHORT LINE FROM NOWHERE.']);
  steps(30);
  ops.push(['cps', STORY.TEXT_CPS.instant], ['show', 'voice', 'AT ONCE.'], ['update', DT], ['update', DT]);
  ops.push(['layout', 216, 400], ['choices', OPTION_SETS[8]], ['keys', [], true], ['choices', OPTION_SETS[7]], ['keys', ['down'], true]);
  steps(20, 0.1);
  // A line shown while the choices are up takes them away.
  ops.push(['choices', OPTION_SETS[2]], ['show', 'santina', 'HELLO.']);
  steps(5);
  return ops;
}

function frame(keys: string[], go: boolean, taps: { x: number; y: number }[]): Input {
  const input = new Input();
  for (const k of keys) input.trigger(k as never);
  if (go) input.trigger('confirm');
  for (const t of taps) input.pushTap(t.x, t.y);
  return input;
}

function run(): Fixture {
  const ops = runScript();
  const table = gfxTable();
  const states: unknown[] = [];
  const b = new DialogueBox();
  const p = parts(b);
  for (const op of ops) {
    const a = op.slice(1) as never[];
    let pick: number | null = null;
    switch (op[0]) {
      case 'layout':
        b.layout(a[0], a[1]);
        break;
      case 'cps':
        b.cps = a[0];
        break;
      case 'show':
        b.show(a[0], a[1]);
        break;
      case 'finish':
        b.finish();
        break;
      case 'hide':
        b.hide();
        break;
      case 'choices':
        b.setChoices(a[0]);
        break;
      case 'keys':
        pick = b.updateChoices(frame(a[0], a[1], []));
        break;
      case 'tap':
        pick = b.updateChoices(frame([], false, [{ x: a[0], y: a[1] }]));
        break;
      case 'update':
        b.update(a[0]);
        break;
      default:
        throw new Error(`story_ui dump: run op ${op[0]}`);
    }
    states.push([
      pick === null ? null : d(pick),
      b.visible,
      b.typing,
      d(p.shown),
      contentOf(p.text),
      p.more.visible,
      b.hasChoices,
      d(p.choiceList.selected),
      p.choiceList.keyboard,
      b.openTop === null ? null : d(b.openTop),
      p.choiceList.buttons.map((x) => table.index((x as ButtonParts).box)),
    ]);
  }
  b.destroy({ children: true });
  return fixture(AREA, 'run', SRC_BOX, { ops: enc(ops), states, gfx: table.gfx });
}

// --- typing --------------------------------------------------------------------------------------------------------------

function typing(): Fixture {
  // Lines with period words (coloured as they are typed) and a plain one.
  const texts = dialogueTexts();
  const lines: [string, string][] = [];
  for (const word of ['PILGRIMS', 'MESSIRE', 'OUTREMER']) {
    const t = texts.find(([, text]) => text.includes(word));
    if (t && !lines.includes(t)) lines.push(t);
  }
  lines.push(['santina', 'ZAMPANO! COME HERE, GOOD BOY.']);
  lines.push(['voice', '']);
  const runs: unknown[] = [];
  const speeds = [STORY.TEXT_CPS.slow, STORY.TEXT_CPS.normal, STORY.TEXT_CPS.fast, STORY.TEXT_CPS.instant];
  lines.forEach(([speaker, text], li) => {
    const plans: [number, number, number | null][] = speeds.map((cps) => [cps, DT, null]);
    plans.push([STORY.TEXT_CPS.normal, DT, 12], [STORY.TEXT_CPS.slow, 0.037, null], [STORY.TEXT_CPS.fast, 0.1, 3]);
    for (const [cps, dt, finishAt] of plans) {
      const b = new DialogueBox();
      b.layout(216, 400);
      b.cps = cps;
      b.show(speaker, text);
      const p = parts(b);
      const steps: unknown[] = [];
      let after = -1;
      for (let k = 0; k < 2000 && after < 20; k++) {
        if (k === finishAt) b.finish();
        b.update(dt);
        steps.push([contentOf(p.text), b.typing, p.more.visible]);
        if (!b.typing) after++;
      }
      runs.push([li, d(cps), d(dt), finishAt, steps]);
      b.destroy({ children: true });
    }
  });
  return fixture(AREA, 'typing', SRC_BOX, { lines, runs });
}

// --- cards ---------------------------------------------------------------------------------------------------------------

type CardRow = [string, string, string, number, string];

function cardRows(): CardRow[] {
  const sample: CardRow[] = [
    ['LEVEL 3', 'VENICE', C.yellow, 0.55, ''],
    ['SUPERVILLAINED', 'THE SCENE IS LOST. TRY AGAIN.', C.red, 0.8, 'YOU HAVE BEEN'],
    ['SLAP!', '', C.yellow, 0.55, ''],
    ['THE END\nOF THE DREAM', 'A LONG SMALL TEXT THAT RUNS ON AND ON SO THAT IT WRAPS SEVERAL TIMES, EVEN ON THE WIDEST VIEW A PHONE HELD SIDEWAYS GIVES.', '#ffffff', 0, ''],
    ['', '', C.yellow, 0.55, 'ONLY ABOVE'],
    ['A VERY LONG BIG TEXT THAT CANNOT DOUBLE', 'SMALL', C.cyan, 1, ''],
  ];
  const seen = new Set<string>();
  for (const t of storyTexts()) {
    if (t.kind !== 'card') continue;
    const row: CardRow = [t.text, t.small ?? '', C.yellow, 0.55, t.above ?? ''];
    const key = JSON.stringify(row);
    if (seen.has(key)) continue;
    seen.add(key);
    sample.push(row);
  }
  return sample;
}

const SAMPLE_CARDS = 6;
const CARD_VIEWS_FEW = 3;

function cardState(c: CardLayer, index: (g: Graphics) => number): unknown[] {
  const dim = (c as unknown as { dim: Graphics }).dim;
  return [textState(c.big), d(c.big.style.scale), c.big.style.color, textState(c.small), textState(c.above), [d(c.tap.position.x), d(c.tap.position.y)], index(dim)];
}

function cards(): Fixture {
  const views = gridViews();
  const rows = cardRows();
  const table = gfxTable();
  const cases: unknown[] = [];
  rows.forEach((row, k) => {
    const which = k < SAMPLE_CARDS ? views : views.slice(0, CARD_VIEWS_FEW);
    const out: unknown[] = [];
    for (const [w, h] of which) {
      const c = new CardLayer();
      c.layout(w, h);
      c.show(row[0], row[1], row[2], row[3], row[4]);
      out.push(cardState(c, table.index));
      c.destroy({ children: true });
    }
    cases.push(out);
  });
  return fixture(AREA, 'cards', SRC_CARD, { views, cards: enc(rows), sample: SAMPLE_CARDS, few: CARD_VIEWS_FEW, cases, gfx: table.gfx });
}

function cardRun(): Fixture {
  const ops: Op[] = [];
  const steps = (n: number, dt = DT) => {
    for (let k = 0; k < n; k++) ops.push(['update', dt]);
  };
  ops.push(['update', DT], ['layout', 216, 400], ['show', 'LEVEL 2', 'CHAMPAGNE', C.yellow, 0.55, ''], ['showTap', true]);
  steps(120);
  // Turned sideways while it shows: laid out again; then upright on another phone.
  ops.push(['layout', 480, 216]);
  steps(30);
  ops.push(['layout', 192, 310], ['showTap', false]);
  steps(20);
  ops.push(['show', 'SUPERVILLAINED', 'TRY AGAIN.', C.red, 0.8, 'YOU HAVE BEEN'], ['showTap', true]);
  steps(60, 0.05);
  ops.push(['hide'], ['layout', 430, 200]);
  steps(5);
  ops.push(['show', 'SLAP!', '', C.yellow, 0.55, '']);
  steps(50, 0.1);
  const table = gfxTable();
  const states: unknown[] = [];
  const c = new CardLayer();
  for (const op of ops) {
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'layout':
        c.layout(a[0], a[1]);
        break;
      case 'show':
        c.show(a[0], a[1], a[2], a[3], a[4]);
        break;
      case 'showTap':
        c.showTap = a[0];
        break;
      case 'hide':
        c.hide();
        break;
      case 'update':
        c.update(a[0]);
        break;
      default:
        throw new Error(`story_ui dump: card op ${op[0]}`);
    }
    states.push([c.visible, c.tap.visible, ...cardState(c, table.index).filter((_, k) => k !== 1 && k !== 2)]);
  }
  c.destroy({ children: true });
  return fixture(AREA, 'card_run', SRC_CARD, { ops: enc(ops), states, gfx: table.gfx });
}

// --- showcase ------------------------------------------------------------------------------------------------------------

const SHOW_TEXTURES: [number, number][] = [
  [14, 14],
  [96, 96],
  [96, 64],
  [15, 9],
  [48, 48],
  [49, 20],
  [1, 1],
  [200, 30],
  [61, 40],
];

function showcaseScript(): Op[] {
  const ops: Op[] = [];
  const steps = (n: number, dt = DT) => {
    for (let k = 0; k < n; k++) ops.push(['update', dt]);
  };
  // Let go before it ever showed: nothing changes.
  ops.push(['update', DT], ['hide'], ['view', false, 108, null, 95, 0], ['layout', 216, 468], ['show', 0, "THE KNIGHT'S KIT: A SURCOAT (1/12)", null]);
  steps(20);
  // The next pickup's waits; the latest one waiting comes after.
  ops.push(['show', 1, 'A PATEN', null], ['show', 2, 'AN ENAMEL', null]);
  steps(160);
  // A line shows: it keeps above the dialogue box.
  ops.push(['view', false, 108, 300, 95, 120]);
  steps(20);
  ops.push(['show', 1, 'THE HORSES OF THE HIPPODROME', true]);
  steps(200);
  ops.push(['hide']);
  steps(20);
  // Sideways: at the side away from Zampano, or from the action button with him in the middle.
  ops.push(['view', false, 400, null, 40, 0], ['layout', 480, 216], ['show', 3, 'A SPUR', null]);
  steps(40);
  ops.push(['view', false, 100, null, 40, 0]);
  steps(10);
  ops.push(['layout', 430, 200]);
  steps(120);
  ops.push(['view', true, 240, 150, 40, 0], ['show', 4, 'A HELM', null]);
  steps(30, 0.05);
  ops.push(['view', false, null, 170, 40, 0], ['show', 5, 'A RELIQUARY OF THE TRUE CROSS, GILT', true], ['layout', 523, 235]);
  steps(20, 0.05);
  ops.push(['view', false, null, 20, 40, 0]);
  steps(5, 0.05);
  ops.push(['hide'], ['hide']);
  steps(20, 0.05);
  // The middle's edges (523 wide): exactly MIDDLE px off the centre he is no longer in the middle, so it stands away
  // from him whichever hand the buttons are on.
  ops.push(['view', true, 523 / 2 + STORY.SHOWCASE.MIDDLE, null, 40, 0], ['show', 8, 'AN EDGE', true]);
  steps(5);
  ops.push(['view', false, 523 / 2 - STORY.SHOWCASE.MIDDLE, null, 40, 0], ['show', 3, 'THE OTHER EDGE', true]);
  steps(5);
  ops.push(['hide']);
  steps(20, 0.05);
  // Upright on a short phone: a tall drawing stays at TOP; a tiny one is drawn big.
  ops.push(['view', false, 30, null, 120, 140], ['layout', 192, 310], ['show', 1, 'A SILVER PATEN', null]);
  steps(170);
  ops.push(['show', 6, 'A DOT', null], ['layout', 270, 600]);
  steps(40, 0.1);
  ops.push(['view', false, 135, null, 95.4, 60.75], ['show', 7, 'A WIDE BANNER', false]);
  steps(20, 0.05);
  // The HUD's lowest line is read as it moves, and rounded (a half up).
  ops.push(['view', false, 135, null, 95.5, 0]);
  steps(40, 0.05);
  // Under notices that end part way down a pixel; an odd width (its half rounded up).
  ops.push(['view', false, 135, null, 40, 99.6], ['show', 8, 'A CUP', null]);
  steps(48, 0.05);
  // Let go while it fades out: it goes on fading, never back.
  ops.push(['hide']);
  steps(12, 0.05);
  // An odd height (its middle rounded, a half up) where his head is what holds it up.
  ops.push(['view', false, 108, null, 95, 140], ['layout', 216, 425], ['show', 0, 'A SURCOAT', null]);
  steps(10);
  return ops;
}

function showcase(): Fixture {
  const ops = showcaseScript();
  const texs = SHOW_TEXTURES.map(([w, h]) => new Texture({ source: new TextureSource({ width: w, height: h }) }));
  const host = { left: false, x: null as number | null, top: null as number | null, hud: 0, notices: 0 };
  const s = new Showcase({
    leftHanded: () => host.left,
    playerX: () => host.x,
    dialogueTop: () => host.top,
    hudBottom: () => host.hud,
    noticesBottom: () => host.notices,
  });
  type Parts = {
    frame: Graphics;
    picture: Sprite;
    caption: PixelText;
    t: number;
    hold: boolean;
    atLeft: boolean;
    placed: { cx: number; top: number };
    noticeFloor: number;
    next: { texture: Texture } | null;
  };
  const q = s as unknown as Parts;
  const texIndex = (t: Texture | undefined | null): number | null => {
    if (!t) return null;
    const k = texs.indexOf(t);
    return k < 0 ? null : k;
  };
  const table = gfxTable();
  const states: unknown[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'view':
        [host.left, host.x, host.top, host.hud, host.notices] = [a[0], a[1], a[2], a[3], a[4]];
        break;
      case 'layout':
        s.layout(a[0], a[1]);
        break;
      case 'show':
        s.showTexture(texs[a[0]]!, a[1], a[2] === null ? {} : { hold: a[2] });
        break;
      case 'hide':
        s.hide();
        break;
      case 'update':
        s.update(a[0]);
        break;
      default:
        throw new Error(`story_ui dump: showcase op ${op[0]}`);
    }
    states.push([
      s.visible,
      d(s.alpha),
      d(q.t),
      q.hold,
      q.atLeft,
      d(q.placed.cx),
      d(q.placed.top),
      d(q.noticeFloor),
      texIndex(q.picture.texture),
      [d(q.picture.position.x), d(q.picture.position.y), d(q.picture.scale.x)],
      textState(q.caption),
      table.index(q.frame),
      q.next ? texIndex(q.next.texture) : null,
    ]);
  }
  s.destroy({ children: true });
  for (const t of texs) t.destroy(true);
  return fixture(AREA, 'showcase', SRC_SHOW, { ops: enc(ops), textures: SHOW_TEXTURES, states, gfx: table.gfx });
}

export async function dump(): Promise<Fixture[]> {
  await makePortraits();
  return [wrap(), box(), speakers(), choices(), run(), typing(), cards(), cardRun(), showcase()];
}
