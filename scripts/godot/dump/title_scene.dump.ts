/**
 * The title's fixtures (godot/src/ui/screens/title/*.gd; godot/tests/unit/test_title_scene.gd), computed in the
 * harness's Chromium with the real src/ui/screens/title/ on the booted game (its textures, its pixel font, the title's
 * frames decoded by WebCodecs: real PIXI, no mocks). The game is the page's with its settings' lives fixed, its audio
 * silent (no music position, `play` does nothing) and no scene on top (the title takes no input).
 * - `scale_for`: [w, max, TitleLogo.scaleFor(w, max)] over widths 0 to 700 and max 1 to 4.
 * - `logo_clips`: a TitleLogo alone, fitted, placed (some of it off the screen) and drawn on small screens, CRUSADER
 *   shown or hidden: [view w, view h, fit w, max, cx, title y, edition y, edition visible, frame F] (see `layouts`).
 * - `layouts`: for each title (`game`: NEW GAME, CONTINUE (its label set: selected), COUCH, OPTIONS, GLOSSARY, QUIT;
 *   `fresh`: the same with no saved story; `edition`: PLAY, OPTIONS, QUIT and EDITION_TAGS), built once and resized
 *   through `SIZES` in order (each size laid out, the portrait's frames for its width decoded, laid out again: the
 *   Godot frames are there at once), { name, lives, labels, selected, frames: [{ w, h, logoCx, title [x, y, texture w,
 *   texture h], edition T, tag T or null, dog [x, y, frame w, frame h, visible], best T, speed T, footer T, glow T,
 *   lives [box x, y, w, h], livesText T, icon [x, y], rows [[x, y, w, h], ...], columns, lights [w, h], filters F }] }
 *   with T a PixelText [text, x, y, visible, pivot x, pivot y, canvas w, canvas h, letterSpacing] and F the frames
 *   PIXI's FilterSystem gives the title's two filters when the scene's root is drawn on a w x h screen (a RenderTexture
 *   of that size: the screen it clips to), { logo: the lettering's TextGlitchFilter, glow: the footer's BlurFilter },
 *   each [minX, minY, maxX, maxY] of the filter's bounds once computed (FilterSystem.push: fitted to the screen, ceiled,
 *   padded), or null when PIXI skips the filter.
 * - `updates`: scripted runs of TitleScene.update (Math.random seeded per run and counted; the backdrop's glitch a real
 *   TitleGlitchFilter for `game`, none for `edition`): { name, w, h, seed, steps: [[draws, title x, edition x, edition
 *   visible, tag visible or null, dog visible, frame index, menu visible, best visible, speed visible, counter visible,
 *   footer alpha, glow alpha, logo glitch [time, burst, idle], backdrop glitch [time, burst, idle] or null, shine
 *   button, shine gfx, mask gfx, beat, logo frame]] } (a gfx: [action, color, alpha, width or null, shapes], a shape
 *   ["rect", x, y, w, h] or ["poly", closed, [points]]; the logo frame: F's `logo` after the step, the scene drawn as
 *   for `layouts`, which draws no random number: checked).
 */
import { RenderTexture, type Container, type Graphics, type Sprite, type Texture } from 'pixi.js';
import type { Game } from '../../../src/core/app/game';
import { titleFrames, type TitleFrames } from '../../../src/core/assets/titleAnim';
import { TitleGlitchFilter } from '../../../src/core/render/filters/titleGlitchFilter';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import { EDITION_TAGS } from '../../../src/greenZoneEdition';
import { TitleLogo } from '../../../src/ui/screens/title/titleLogo';
import { TitleScene, type TitleActions } from '../../../src/ui/screens/title/titleScene';
import type { Menu } from '../../../src/ui/widgets/menu';
import { d, fixture, seeded, type Fixture } from './_lib';

const AREA = 'title_scene';
const SRC = 'src/ui/screens/title/titleScene.ts';
const DT = 1 / 60;
const noop = (): void => {};

/** The views, in this order: upright, short upright, sideways (a 4:3 tablet's banner), a big one. */
const SIZES: [number, number][] = [
  [216, 400], [200, 430], [192, 420], [270, 480], [164, 258], [430, 200], [470, 212], [523, 235], [341, 211],
  [320, 198], [642, 270], [216, 400],
];

type LogoInside = { title: Sprite; edition: PixelText; titleGlitch: { u: { uniforms: { uTime: number; uBurst: number; uIdle: number } } } };
type PortraitInside = { dog: Sprite; frames: TitleFrames | null; animWidth: number };
type LivesInside = { livesText: PixelText; livesIcon: Sprite; livesRect: { x: number; y: number; w: number; h: number } };
type ShineInside = { shine: Graphics; shineMask: Graphics; shineButton: number };
type SceneInside = {
  logo: TitleLogo; portrait: PortraitInside; best: PixelText; livesCounter: LivesInside; speedText: PixelText;
  menu: Menu; tag: PixelText | null; footer: PixelText; footerGlow: PixelText; logoCx: number; menuShine: ShineInside;
  lights: { w: number; h: number; beatPos: number }; time: number;
};

/** Waits (on the page's real timers) until the frames are decoded (as title.dump.ts). */
async function decoded(f: TitleFrames): Promise<void> {
  const t0 = performance.now();
  while (!f.done) {
    if (performance.now() - t0 > 120_000) throw new Error('title_scene dump: the title frames did not decode in 120 s');
    await new Promise((r) => setTimeout(r, 25));
  }
}

function textOf(t: PixelText): unknown[] {
  const inside = t as unknown as { content: { text: string }[]; canvas: HTMLCanvasElement };
  return [
    inside.content.map((s) => s.text).join(''), d(t.position.x), d(t.position.y), t.visible, d(t.pivot.x), d(t.pivot.y),
    inside.canvas.width, inside.canvas.height, d(t.style.letterSpacing),
  ];
}

type Instr = {
  action: string;
  data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } } };
};

function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number; points: number[]; closePath?: boolean };
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`title_scene dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), ins.action === 'stroke' ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

type FilterData = { skip: boolean; bounds: { minX: number; minY: number; maxX: number; maxY: number } };
type FilterSystemInside = {
  push(instruction: { filterEffect: { filters: unknown[] } }): void;
  _filterStack: FilterData[];
  _filterStackIndex: number;
};

/**
 * The frames PIXI's FilterSystem gives the filters under `container` when it is drawn on a w x h screen: its push
 * wrapped for one render into a RenderTexture of that size, each filter's bounds read once push has computed them
 * ([minX, minY, maxX, maxY], or null: skipped), by the filter (the first of its list).
 */
function pixiFrames(container: Container, w: number, h: number): Map<unknown, unknown> {
  const renderer = (window as unknown as { __sv: { game: Game } }).__sv.game.app.renderer;
  const system = renderer.filter as unknown as FilterSystemInside;
  const push = system.push;
  const seen = new Map<unknown, unknown>();
  system.push = function (this: FilterSystemInside, instruction) {
    push.call(this, instruction);
    const fd = this._filterStack[this._filterStackIndex - 1]!;
    const b = fd.bounds;
    seen.set(instruction.filterEffect.filters[0], fd.skip ? null : [d(b.minX), d(b.minY), d(b.maxX), d(b.maxY)]);
  };
  const target = RenderTexture.create({ width: w, height: h, resolution: 1 });
  try {
    renderer.render({ container, target, clear: true });
  } finally {
    system.push = push;
    target.destroy(true);
  }
  return seen;
}

/** The frames of the title's two filters (the lettering's glitch, the footer's blur), the scene drawn on w x h. */
function filterFrames(scene: TitleScene, w: number, h: number): { logo: unknown; glow: unknown } {
  const seen = pixiFrames(scene.root, w, h);
  const inside = scene as unknown as { logo: LogoInside; footerBlur: unknown };
  if (!seen.has(inside.logo.titleGlitch) || !seen.has(inside.footerBlur)) throw new Error('title_scene dump: a filter not drawn');
  return { logo: seen.get(inside.logo.titleGlitch), glow: seen.get(inside.footerBlur) };
}

/** The page's game with `lives` set, silent, with nothing on top of its stack. */
function gameWith(lives: number): Game {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  return Object.create(live, {
    settings: { value: { ...live.settings, lives } },
    audio: { value: { musicPosition: () => null, play: noop } },
    scenes: { value: { top: null } },
  }) as Game;
}

function actionsOf(name: string, glitch?: TitleGlitchFilter): TitleActions {
  const base = { options: noop, quit: noop, publisher: noop, ...(glitch ? { glitch } : {}) };
  if (name === 'edition') return { ...base, play: noop, tag: EDITION_TAGS };
  return {
    ...base,
    newGame: noop,
    cont: noop,
    couch: noop,
    glossary: noop,
    continueLabel: name === 'game' ? 'LEVEL 3: 3.2 THE CROSSING' : null,
  };
}

function frameOf(titleScene: TitleScene, w: number, h: number): unknown {
  const scene = titleScene as unknown as SceneInside;
  const logo = scene.logo as unknown as LogoInside;
  const dog = scene.portrait.dog;
  const frames = scene.portrait.frames;
  const lives = scene.livesCounter;
  const menu = scene.menu;
  const rows: unknown[] = [];
  for (let k = 0; k < menu.count; k++) {
    const r = menu.rowRect(k);
    rows.push([d(r.x), d(r.y), d(r.w), d(r.h)]);
  }
  return {
    w, h, logoCx: d(scene.logoCx),
    title: [d(logo.title.position.x), d(logo.title.position.y), logo.title.texture.width, logo.title.texture.height],
    edition: textOf(logo.edition),
    tag: scene.tag ? textOf(scene.tag) : null,
    dog: [d(dog.position.x), d(dog.position.y), d(frames?.width ?? 0), d(frames?.height ?? 0), dog.visible],
    best: textOf(scene.best),
    speed: textOf(scene.speedText),
    footer: textOf(scene.footer),
    glow: textOf(scene.footerGlow),
    lives: [d(lives.livesRect.x), d(lives.livesRect.y), d(lives.livesRect.w), d(lives.livesRect.h)],
    livesText: textOf(lives.livesText),
    icon: [d(lives.livesIcon.position.x), d(lives.livesIcon.position.y)],
    rows,
    columns: menu.columns,
    lights: [d(scene.lights.w), d(scene.lights.h)],
    filters: filterFrames(titleScene, w, h),
  };
}

/** Lays the scene out at w x h, the portrait's frames for its width decoded, and again (the frames' real size). */
async function layOut(scene: TitleScene, w: number, h: number): Promise<void> {
  scene.resize(w, h);
  const inside = scene as unknown as SceneInside;
  await decoded(titleFrames(inside.portrait.animWidth));
  scene.resize(w, h);
}

async function layouts(): Promise<unknown[]> {
  const out: unknown[] = [];
  for (const [name, lives] of [['game', 2], ['fresh', 9], ['edition', 4]] as const) {
    const scene = new TitleScene(gameWith(lives), actionsOf(name));
    const inside = scene as unknown as SceneInside;
    const labels = (inside.menu as unknown as { rows: unknown[] }).rows.map((r) => (r as unknown as { text: PixelText }).text).map((t) => (t as unknown as { content: { text: string }[] }).content.map((s) => s.text).join(''));
    const frames: unknown[] = [];
    for (const [w, h] of SIZES) {
      await layOut(scene, w, h);
      frames.push(frameOf(scene, w, h));
    }
    out.push({ name, lives, labels, selected: inside.menu.selected, frames });
    scene.exit();
    scene.root.destroy({ children: true });
  }
  return out;
}

/** Runs `fn` with Math.random seeded and counted: `draws()` is the number of draws so far. */
function counted<T>(seed: number, fn: (draws: () => number) => T): T {
  return seeded(seed, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    try {
      return fn(() => n);
    } finally {
      Math.random = inner;
    }
  });
}

async function updates(): Promise<unknown[]> {
  const out: unknown[] = [];
  for (const [name, w, h, seed, n] of [['game', 216, 400, 7, 420], ['edition', 430, 200, 11, 300]] as const) {
    const glitch = name === 'game' ? new TitleGlitchFilter() : undefined;
    const scene = new TitleScene(gameWith(3), actionsOf(name, glitch));
    const inside = scene as unknown as SceneInside;
    await layOut(scene, w, h);
    const logo = inside.logo as unknown as LogoInside;
    const frames = inside.portrait.frames!.frames;
    const steps = counted(seed, (draws) => {
      // The lettering's filter frame after a step (the scene drawn on its w x h screen: no random draw).
      const logoFrame = (): unknown => {
        const before = draws();
        const frame = filterFrames(scene, w, h).logo;
        if (draws() !== before) throw new Error('title_scene dump: drawing the title drew a random number');
        return frame;
      };
      const rows: unknown[] = [];
      for (let k = 0; k < n; k++) {
        scene.update(DT);
        const lg = logo.titleGlitch.u.uniforms;
        const bg = glitch ? (glitch as unknown as { u: { uniforms: { uTime: number; uBurst: number; uIdle: number } } }).u.uniforms : null;
        rows.push([
          draws(), d(logo.title.position.x), d(logo.edition.position.x), logo.edition.visible, inside.tag ? inside.tag.visible : null,
          inside.portrait.dog.visible, frames.indexOf(inside.portrait.dog.texture as Texture), inside.menu.root.visible,
          inside.best.visible, inside.speedText.visible, (inside.livesCounter as unknown as { livesText: PixelText }).livesText.visible,
          d(inside.footer.alpha), d(inside.footerGlow.alpha), [d(lg.uTime), d(lg.uBurst), d(lg.uIdle)],
          bg ? [d(bg.uTime), d(bg.uBurst), d(bg.uIdle)] : null, inside.menuShine.shineButton,
          gfxOf(inside.menuShine.shine), gfxOf(inside.menuShine.shineMask), d(inside.lights.beatPos),
          logoFrame(),
        ]);
      }
      return rows;
    });
    out.push({ name, w, h, seed, steps });
    scene.exit();
    scene.root.destroy({ children: true });
    glitch?.destroy();
  }
  return out;
}

/**
 * The lettering alone (a TitleLogo, at (0, 0) as in the title) fitted, placed and drawn on screens it overflows: the
 * frames PIXI gives its glitch, clipped to the screen ([view w, view h, fit w, max, cx, title y, edition y, edition
 * visible, [minX, minY, maxX, maxY] or null]).
 */
function logoClips(): unknown[] {
  const out: unknown[] = [];
  for (const [vw, vh] of [[150, 400], [216, 400], [100, 60]] as const)
    for (const [fw, max] of [[400, 4], [216, 4], [400, 2]] as const)
      for (const [cx, titleY] of [[-30, 11], [0.5, 39], [75, 39], [100.5, 20.5], [140, 395], [200, -5], [50, 30]] as const)
        for (const shown of [true, false]) {
          const logo = new TitleLogo();
          const edition = (logo as unknown as LogoInside).edition;
          logo.fitWidth(fw, max);
          logo.place(cx, titleY, titleY + 21);
          edition.visible = shown;
          const frame = pixiFrames(logo, vw, vh).get((logo as unknown as LogoInside).titleGlitch);
          out.push([vw, vh, fw, max, d(cx), d(titleY), d(titleY + 21), shown, frame ?? null]);
          logo.destroy({ children: true });
        }
  return out;
}

export async function dump(): Promise<Fixture[]> {
  const scale: unknown[] = [];
  for (let w = 0; w <= 700; w += 7) for (const max of [1, 2, 3, 4]) scale.push([w, max, TitleLogo.scaleFor(w, max)]);
  for (const w of [100, 101, 102, 193, 194, 195, 287, 288, 382, 383]) scale.push([w, 4, TitleLogo.scaleFor(w)]);
  return [
    fixture(AREA, 'scale_for', 'src/ui/screens/title/titleLogo.ts', scale),
    fixture(AREA, 'logo_clips', 'src/ui/screens/title/titleLogo.ts', logoClips()),
    fixture(AREA, 'layouts', SRC, await layouts()),
    fixture(AREA, 'updates', SRC, await updates()),
  ];
}
