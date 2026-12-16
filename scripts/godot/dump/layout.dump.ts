/**
 * The menus' and the first screens' layout fixtures (godot/src/ui/widgets/menu.gd, pick_list.gd,
 * godot/src/ui/screens/options_layout.gd, options_scene.gd, controls_scene.gd, confirm_scene.gd, goodbye_scene.gd;
 * godot/tests/unit/test_screens_layout.gd), computed in the harness's Chromium with src/ui/widgets/menu.ts,
 * pickList.ts, src/ui/screens/optionsLayout.ts and the real screens built on the booted game.
 * - `rows_per_column`: { rooms, cases: [[n, itemH, [rowsPerColumn(n, itemH, room) for each room]], ...] } over n 0 to
 *   14, itemH 14, 16, 18, 20 and rooms from -20 to 420 (whole px, some halves, and Infinity).
 * - `steps`: [k, n, per, dir, menuStep, columnStep] for n 0 to 13, k from -1 to n, per 1 to n and Infinity, every
 *   arrow (NaN where the TS gives NaN: n 0, per Infinity sideways).
 * - `tap_grid`: tapHit (default margin) over layouts of buttons, each with taps on a half-px grid over the buttons and
 *   12 px round them: { boxes: [[x, y, w, h], ...], x0, x1, y0, y1, step, hits } with `hits` one character per tap,
 *   rows of y then x, `String.fromCharCode(48 + hit + 1)` ('0' for -1).
 * - `tap_random`: [layout index, marginX, marginY, x, y, hit] for random taps (fractional) over the same layouts and
 *   four margins.
 * - `menu_within`: for menus as the screens build them (OPTIONS' 12 and 8 rows, CONTROLS' 8 and 7, the confirm's 2):
 *   { n, itemWidth, itemH, gap, rooms: [[room, widthWithin, heightWithin], ...] }, and a layout at a few rooms:
 *   `layouts: [[cx, top, room, columns, [[boxX, boxY, textX, textY], ...]], ...]`.
 * - `options_place`: for the full game's OPTIONS (12 rows, 160 x 18, gap 6) and the edition's (8 rows):
 *   { n, widths, heights, places: [[top, room, headingY], ...] } for every width of `widths` and height of `heights`
 *   (width first, then height), on the real Menu's widthWithin and heightWithin.
 * - `screens`: OPTIONS (the full game's 12 rows: the story's DIFFICULTY and TEXT under the sound rows, LEVELS (REPLAY)
 *   and WONDERS BOOK under CONTROLS, storyOptions.ts; the actions answer muted false, music 0.7, sounds 0.7,
 *   difficulty knight, text NORMAL, new art true, world flat, landscape true), CONTROLS ('story' and 'walk', the
 *   default controls), the confirm (QUIT TO TITLE?) and the goodbye card, each built once and resized through `sizes`
 *   in order: { name, frames: [{ w, h, rows: [[boxX, boxY, boxW, boxH, text, color, textX, textY], ...], heading:
 *   [x, y, visible], text: [x, y, text, textWidth, textHeight] or null }] }.
 * - `paint`: what retro.ts and paperCard.ts leave in a PIXI Graphics (its context's fill instructions: colour, alpha,
 *   rects): `cases` [call, args (as the Godot call takes them), fills] for paintButton (looks, selection, blink, locked;
 *   on a Graphics holding an earlier fill, which it clears), frameRect, retroBox, drawPaperCard; `buttons` CardButton
 *   [text, x, y, captionWidth, w, h, captionX, captionY, fills]; `hunger` [t, hungerColor(t)] over -0.5 to 1.5 and
 *   special values.
 */
import { Graphics } from 'pixi.js';
import { DEFAULT_CONTROLS } from '../../../src/core/state/settings';
import type { Game } from '../../../src/core/app/game';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import { menuStep, Menu, rowsPerColumn, type MenuItem } from '../../../src/ui/widgets/menu';
import { columnStep, tapHit, type ArrowDir, type ButtonBox } from '../../../src/ui/widgets/pickList';
import { optionsPlace } from '../../../src/ui/screens/optionsLayout';
import { OptionsScene, type OptionsActions } from '../../../src/ui/screens/optionsScene';
import { ControlsScene } from '../../../src/ui/screens/controlsScene';
import { ConfirmScene } from '../../../src/ui/screens/confirmScene';
import { GoodbyeScene } from '../../../src/ui/screens/goodbyeScene';
import { storyOptions } from '../../../src/ui/screens/story/storyOptions';
import { C, frameRect, hungerColor, paintButton, retroBox } from '../../../src/ui/widgets/retro';
import { CardButton, drawPaperCard } from '../../../src/ui/widgets/paperCard';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC_MENU = 'src/ui/widgets/menu.ts';
const SRC_PICK = 'src/ui/widgets/pickList.ts';
const SRC_PLACE = 'src/ui/screens/optionsLayout.ts';
const DIRS: ArrowDir[] = ['up', 'down', 'left', 'right'];

/** The views the screens are laid out in, in this order (upright, sideways, then the short upright ones). */
export const SIZES: [number, number][] = [
  [200, 430], [216, 400], [192, 420], [270, 480], [430, 200], [470, 212], [523, 235], [341, 211], [320, 198],
  [642, 270], [164, 258], [164, 265], [164, 277], [200, 430],
];

function rooms(): number[] {
  const out: number[] = [];
  for (let r = -20; r <= 420; r++) out.push(r);
  for (let r = 0.5; r <= 300; r += 7) out.push(r);
  out.push(Infinity);
  return out;
}

function rowsGrid(): unknown {
  const all = rooms();
  const cases: unknown[] = [];
  for (let n = 0; n <= 14; n++) for (const itemH of [14, 16, 18, 20]) cases.push([n, itemH, all.map((room) => d(rowsPerColumn(n, itemH, room)))]);
  return { rooms: all.map(d), cases };
}

function steps(): unknown[] {
  const out: unknown[] = [];
  for (let n = 0; n <= 13; n++) {
    const pers = [];
    for (let per = 1; per <= n; per++) pers.push(per);
    pers.push(Infinity);
    for (let k = -1; k <= n; k++) for (const per of pers) for (const dir of DIRS) out.push([k, n, d(per), dir, d(menuStep(k, n, per, dir)), d(columnStep(k, n, dir))]);
  }
  return out;
}

const box = (x: number, y: number, w: number, h: number): ButtonBox => ({ boxX: x, boxY: y, boxW: w, boxH: h });
const column = (n: number, x: number, y: number, w: number, h: number, gap: number): ButtonBox[] => Array.from({ length: n }, (_, k) => box(x, y + k * (h + gap), w, h));

function layouts(): ButtonBox[][] {
  return [
    column(3, 10, 10, 40, 16, 6),
    column(3, 10, 10, 40, 16, 2),
    column(4, 10, 10, 40, 12, 0),
    column(3, 10, 10, 40, 16, 4),
    [box(10, 10, 40, 16), box(54, 10, 40, 16)],
    [...column(3, 10, 10, 40, 14, 3), ...column(3, 58, 10, 40, 14, 3)],
    [box(10, 10, 60, 40), box(20, 20, 20, 10), box(15, 45, 30, 10)],
    [box(10.5, 3.25, 39.75, 15.5), box(10.5, 20.75, 39.75, 15.5), box(52.125, 3.25, 20, 33)],
    [],
  ];
}

function tapGrid(): unknown[] {
  const out: unknown[] = [];
  for (const boxes of layouts()) {
    let x0 = 0;
    let x1 = 20;
    let y0 = 0;
    let y1 = 20;
    if (boxes.length) {
      x0 = Math.min(...boxes.map((b) => b.boxX)) - 12;
      x1 = Math.max(...boxes.map((b) => b.boxX + b.boxW)) + 12;
      y0 = Math.min(...boxes.map((b) => b.boxY)) - 12;
      y1 = Math.max(...boxes.map((b) => b.boxY + b.boxH)) + 12;
    }
    x0 = Math.floor(x0);
    y0 = Math.floor(y0);
    let hits = '';
    for (let y = y0; y <= y1; y += 0.5) for (let x = x0; x <= x1; x += 0.5) hits += String.fromCharCode(48 + tapHit(boxes, { x, y }) + 1);
    out.push({ boxes: boxes.map((b) => [d(b.boxX), d(b.boxY), d(b.boxW), d(b.boxH)]), x0: d(x0), x1: d(x1), y0: d(y0), y1: d(y1), step: d(0.5), hits });
  }
  return out;
}

function tapRandom(): unknown[] {
  const out: unknown[] = [];
  const r = inputs(7);
  const all = layouts();
  const margins = [{ X: 4, Y: 3 }, { X: 0, Y: 0 }, { X: 10, Y: 10 }, { X: 2.5, Y: 1.5 }];
  all.forEach((boxes, li) => {
    for (const m of margins) {
      for (let k = 0; k < 60; k++) {
        const x = -10 + r() * 130;
        const y = -10 + r() * 80;
        out.push([li, d(m.X), d(m.Y), d(x), d(y), tapHit(boxes, { x, y }, m)]);
      }
    }
  });
  return out;
}

const noop = (): void => {};
const items = (n: number): MenuItem[] => Array.from({ length: n }, (_, k) => ({ label: `ROW ${k}`, action: noop }));

/** A menu's rows as laid out: [boxX, boxY, textX, textY]. */
function rowsOf(menu: Menu): unknown[] {
  const rows = (menu as unknown as { rows: { boxX: number; boxY: number; text: PixelText }[] }).rows;
  return rows.map((r) => [d(r.boxX), d(r.boxY), d(r.text.x), d(r.text.y)]);
}

function menuWithin(): unknown[] {
  const out: unknown[] = [];
  for (const [n, itemWidth, itemH, gap] of [
    [12, 160, 18, 6],
    [8, 160, 18, 6],
    [8, 176, 16, 4],
    [7, 176, 16, 4],
    [2, 140, 18, 6],
    [1, 120, 18, 6],
  ] as const) {
    const menu = new Menu(items(n), itemWidth, itemH, gap);
    const within = rooms().map((room) => [d(room), d(menu.widthWithin(room)), d(menu.heightWithin(room))]);
    const laid: unknown[] = [];
    for (const [cx, top, room] of [
      [100, 50, Infinity],
      [108, 128, 360],
      [235, 64, 160],
      [99.5, 30.25, 120],
      [82, 8, 249],
      [200, 40, 100],
      [150, 20, 60],
      [150, 20, 10],
    ] as const) {
      menu.layout(cx, top, room);
      laid.push([d(cx), d(top), d(room), menu.columns, rowsOf(menu)]);
    }
    menu.destroy({ children: true });
    out.push({ n, itemWidth, itemH, gap, rooms: within, layouts: laid });
  }
  return out;
}

function optionsPlaces(): unknown[] {
  const widths = [160, 163, 164, 165, 200, 216, 270, 327, 328, 329, 400, 470, 495, 496, 497, 523, 600, 663, 664, 665, 700];
  const heights: number[] = [];
  for (let h = 180; h <= 500; h++) heights.push(h);
  for (let h = 505; h <= 900; h += 5) heights.push(h);
  const out: unknown[] = [];
  for (const n of [12, 8]) {
    const menu = new Menu(items(n), 160, 18, 6);
    const places: unknown[] = [];
    for (const w of widths)
      for (const h of heights) {
        const p = optionsPlace(w, h, (room) => menu.widthWithin(room), (room) => menu.heightWithin(room));
        places.push([d(p.top), d(p.room), p.headingY === null ? null : d(p.headingY)]);
      }
    menu.destroy({ children: true });
    out.push({ n, widths, heights, places });
  }
  return out;
}

/** What a screen shows, laid out: its rows, its heading, its text (the help, the question, the goodbye's lines). */
interface Shown {
  menu?: Menu;
  heading: PixelText;
  text?: PixelText;
}

function textOf(t: PixelText): string {
  return (t as unknown as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

function frame(scene: { resize(w: number, h: number): void }, shown: Shown, w: number, h: number): unknown {
  scene.resize(w, h);
  const rows = shown.menu
    ? (shown.menu as unknown as { rows: { boxX: number; boxY: number; boxW: number; boxH: number; text: PixelText }[] }).rows.map((r) => [
        d(r.boxX),
        d(r.boxY),
        d(r.boxW),
        d(r.boxH),
        textOf(r.text),
        r.text.style.color,
        d(r.text.x),
        d(r.text.y),
      ])
    : [];
  const t = shown.text;
  return {
    w,
    h,
    rows,
    heading: [d(shown.heading.x), d(shown.heading.y), shown.heading.visible],
    text: t ? [d(t.x), d(t.y), textOf(t), d(t.textWidth), d(t.textHeight)] : null,
  };
}

function screens(): unknown[] {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  // The default controls whatever an earlier dump did to the page's settings (the scenes read game.settings.controls).
  const game = Object.create(live, { settings: { value: { ...live.settings, controls: { ...DEFAULT_CONTROLS } } } }) as Game;
  const actions: OptionsActions = {
    toggleSound: noop,
    muted: () => false,
    music: () => 0.7,
    cycleMusic: noop,
    sounds: () => 0.7,
    cycleSounds: noop,
    controls: noop,
    newArt: () => true,
    toggleArt: noop,
    worldLook: () => 'flat',
    cycleWorld: noop,
    landscape: () => true,
    toggleLandscape: noop,
    back: noop,
    ...storyOptions({ difficulty: () => 'knight', cycleDifficulty: noop, textSpeed: () => 'NORMAL', cycleTextSpeed: noop, levels: noop, book: noop }),
  };
  type Inside = { menu?: Menu; heading: PixelText; help?: PixelText; text?: PixelText; root: { destroy(o: { children: boolean }): void } };
  const built: [string, Inside & { resize(w: number, h: number): void }, 'help' | 'text' | null][] = [
    ['options', new OptionsScene(game, actions) as unknown as Inside & { resize(w: number, h: number): void }, null],
    ['controls-story', new ControlsScene(game, noop, 'story') as unknown as Inside & { resize(w: number, h: number): void }, 'help'],
    ['controls-walk', new ControlsScene(game, noop, 'walk') as unknown as Inside & { resize(w: number, h: number): void }, 'help'],
    [
      'confirm',
      new ConfirmScene(game, 'QUIT TO TITLE?', 'YOUR PROGRESS IN THIS SCENE IS LOST.', { yes: noop, no: noop }) as unknown as Inside & { resize(w: number, h: number): void },
      'text',
    ],
    ['goodbye', new GoodbyeScene(game, noop) as unknown as Inside & { resize(w: number, h: number): void }, 'text'],
  ];
  const out: unknown[] = [];
  for (const [name, scene, textKey] of built) {
    const shown: Shown = { menu: scene.menu, heading: scene.heading, text: textKey ? scene[textKey] : undefined };
    out.push({ name, frames: SIZES.map(([w, h]) => frame(scene, shown, w, h)) });
    scene.root.destroy({ children: true });
  }
  return out;
}

/**
 * What a Graphics holds after the calls: its fills in order, each [color, alpha, [[x, y, w, h], ...]] (the fill's
 * style and the rects of its path; a fill of an empty path, which PIXI records and draws nothing for, left out).
 */
function fillsOf(g: Graphics): unknown[] {
  type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`layout dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length !== ins.data.path.instructions.filter((p) => p.action !== 'moveTo').length) throw new Error('layout dump: a path with more than rects');
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

function paint(): unknown {
  const cases: unknown[] = [];
  const add = (call: string, args: unknown[], draw: (g: Graphics) => void) => {
    const g = new Graphics();
    draw(g);
    cases.push([call, args, fillsOf(g)]);
    g.destroy();
  };
  const looks = [{ alpha: 0.55, selAlpha: 0.75 }, { alpha: 0.55 }, { alpha: 0.4, locked: true }, { alpha: 0.9, selAlpha: 0.2, locked: false }];
  for (const [x, y, w, h] of [
    [20, 138, 160, 18],
    [8.5, 30.25, 176, 16],
    [0, 0, 1, 1],
  ] as const)
    for (const look of looks)
      for (const sel of [false, true])
        for (const blink of [false, true]) {
          // The Godot look's keys: sel_alpha for selAlpha.
          const gdLook: Record<string, unknown> = { alpha: d(look.alpha) };
          if ('selAlpha' in look) gdLook.sel_alpha = d(look.selAlpha!);
          if ('locked' in look) gdLook.locked = look.locked;
          add('paint_button', [d(x), d(y), d(w), d(h), sel, blink, gdLook], (g) => {
            g.rect(1, 1, 1, 1).fill({ color: 0x123456 }); // cleared first
            paintButton(g, x, y, w, h, sel, blink, look);
          });
        }
  add('frame_rect', [10, 20, 30, 40, d(0xff2a3a), 1], (g) => frameRect(g, 10, 20, 30, 40, 0xff2a3a));
  add('frame_rect', [d(0.5), d(1.5), 3, 2, d(0x3ff0ff), d(0.6)], (g) => frameRect(g, 0.5, 1.5, 3, 2, 0x3ff0ff, 0.6));
  add('retro_box', [4, 6, 100, 30], (g) => retroBox(g, 4, 6, 100, 30));
  add('retro_box', [4, 6, 100, 30, C.cyan, C.pink, d(0.5)], (g) => retroBox(g, 4, 6, 100, 30, C.cyan, C.pink, 0.5));
  add('draw_paper_card', [6, 8, 180, 120, C.orange, '#8a3a00'], (g) => drawPaperCard(g, 6, 8, 180, 120, C.orange, '#8a3a00'));
  const buttons: unknown[] = [];
  for (const [text, x, y] of [
    ['CLOSE', 12, 200],
    ['<', 40.5, 7],
    ['>', 0, 0],
  ] as const) {
    const b = new CardButton(text, '#1c1626');
    const size = b.place(x, y, C.orange, '#8a3a00');
    const box = b.children[0] as Graphics;
    const caption = b.children[1] as PixelText;
    buttons.push([text, d(x), d(y), d(b.captionWidth), d(size.w), d(size.h), d(caption.x), d(caption.y), fillsOf(box)]);
    b.destroy({ children: true });
  }
  const hunger: unknown[] = [];
  for (let k = -50; k <= 150; k++) hunger.push([d(k / 100), d(hungerColor(k / 100))]);
  for (const t of [NaN, Infinity, -Infinity, -0, 0.45, 0.75, 1, -1e6, 0.4499999999999999, 0.7500000000000001]) hunger.push([d(t), d(hungerColor(t))]);
  return { cases, buttons, hunger };
}

export function dump(): Fixture[] {
  return [
    fixture('layout', 'rows_per_column', SRC_MENU, rowsGrid()),
    fixture('layout', 'steps', SRC_MENU, steps()),
    fixture('layout', 'tap_grid', SRC_PICK, tapGrid()),
    fixture('layout', 'tap_random', SRC_PICK, tapRandom()),
    fixture('layout', 'menu_within', SRC_MENU, menuWithin()),
    fixture('layout', 'options_place', SRC_PLACE, optionsPlaces()),
    fixture('layout', 'screens', 'src/ui/screens/optionsScene.ts, controlsScene.ts, confirmScene.ts, goodbyeScene.ts', screens()),
    fixture('layout', 'paint', 'src/ui/widgets/retro.ts, paperCard.ts', paint()),
  ];
}
