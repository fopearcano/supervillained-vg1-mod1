/**
 * The sprite viewer's fixtures (godot/src/ui/screens/sprite_viewer_scene.gd; godot/tests/unit/test_sprite_viewer_layout.gd),
 * computed in the harness's Chromium with the real src/ui/screens/spriteViewerScene.ts on the booted game (its
 * characters' sheets and atlases loaded, as `?debug=sprites&char=<key>` has them after `ensureCharacters`).
 * - `layout_grid`: spriteViewerLayout(width, height, rows, frameW, frameH) over a grid: { margin, labelWidth, top,
 *   widths, heights, cases: [[rows, frameW, frameH, [[columnWidth, rowHeight, scale] for each width, then each height
 *   (width first)]], ...] } (margin, labelWidth and top are the same for every call; the dump checks it).
 * - `scenes`: for each key of KEYS a SpriteViewerScene built once and resized through SIZES in order: { key, anims,
 *   frameW, frameH, anchorX, anchorY, anchors: [[anchorX, anchorY] of each cell's sprite in pixels (PIXI's anchor times
 *   its texture's size), row by row, the eight facings of each], frames: [{ w, h, layout: [margin, labelWidth, top,
 *   columnWidth, rowHeight, scale], background: [[color, alpha, [[x, y, w, h]]]], title: [x, y, scaleX, scaleY,
 *   frameWidth], headings: [[x, y, scale, frameWidth], ...], labels: [[x, y, frameHeight], ...], cells: [[x, y, scale],
 *   ...] }], steps: [[n, [frame shown by each cell]], ...] after n more updates of 1/60 s each, counted from the
 *   last (cumulative: STEPS' n add up), texts: { title, headings: [...], labels: [...] }, each text [what it says,
 *   color, outline] }. A frame shown is the index f whose texture `textureName(key, anim, dir, f)` the cell's sprite
 *   holds (-1: none of them).
 */
import type { Graphics, Sprite } from 'pixi.js';
import type { Game } from '../../../src/core/app/game';
import { textures } from '../../../src/core/assets';
import { CHARACTERS, textureName, type AnimName, type CharacterKey } from '../../../src/core/assets/manifest';
import { HUMAN_CAST_KEYS } from '../../../src/core/assets/nativeCast';
import type { Dir8 } from '../../../src/core/math/projection';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import { SpriteViewerScene, spriteViewerLayout } from '../../../src/ui/screens/spriteViewerScene';
import { d, fixture, type Fixture } from './_lib';

const SRC = 'src/ui/screens/spriteViewerScene.ts';

/** The characters the scenes fixture shows: the screenshots' four (Zampanò, a 120 px man, the blind Doge, Bagnaskiz), the cat and the Professor (a big body). */
const KEYS: CharacterKey[] = ['zampano', HUMAN_CAST_KEYS[0] as CharacterKey, 'doge', 'bagnaskiz', 'cat', 'professor'];

/**
 * The views the scenes are laid out in, in this order (the TS test's three, upright phones, then sideways ones; then two
 * views of a fractional width, where a diagonal heading's |scale| times its width lands on a half pixel only with the
 * scale as set: read back as a float32, as a Godot node keeps it, it rounds the other way).
 */
const SIZES: [number, number][] = [
  [192, 312], [216, 400], [270, 600], [200, 430], [164, 258], [430, 200], [523, 235], [341, 211], [200.8, 430.5],
  [574 / 3, 400], [216, 400],
];

/** The update counts of `steps` (each counted from the last). */
const STEPS = [1, 29, 31, 100, 377];

type Cell = { sprite: Sprite; anim: AnimName; dir: Dir8; row: number; col: number };
type Inside = {
  background: Graphics;
  title: PixelText;
  labels: PixelText[];
  headings: PixelText[];
  cells: Cell[];
  root: { destroy(o: { children: boolean }): void };
  resize(w: number, h: number): void;
  update(dt: number): void;
};

function layoutGrid(): unknown {
  const widths = [0, 47, 48, 52, 100, 164, 192, 200, 216, 270, 341, 430, 523, 1000];
  const heights = [0, 29, 30, 31, 100, 200, 211, 235, 312, 400, 430, 600, 2000];
  const cases: unknown[] = [];
  const first = spriteViewerLayout(0, 0, 0, 40, 40);
  for (const rows of [0, 1, 5, 12])
    for (const [frameW, frameH] of [[40, 40], [120, 120], [28, 28]] as const) {
      const out: unknown[] = [];
      for (const w of widths)
        for (const h of heights) {
          const l = spriteViewerLayout(w, h, rows, frameW, frameH);
          if (l.margin !== first.margin || l.labelWidth !== first.labelWidth || l.top !== first.top) throw new Error('viewer dump: the layout constants changed');
          out.push([d(l.columnWidth), d(l.rowHeight), d(l.scale)]);
        }
      cases.push([rows, frameW, frameH, out]);
    }
  return { margin: d(first.margin), labelWidth: d(first.labelWidth), top: d(first.top), widths, heights, cases };
}

/** What a Graphics holds: its fills in order, each [color, alpha, [[x, y, w, h], ...]] (as layout.dump.ts's fillsOf). */
function fillsOf(g: Graphics): unknown[] {
  type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`viewer dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

/** What a PixelText says, in what colour and outline (the viewer writes each text as one span of one colour). */
function textOf(p: PixelText): unknown[] {
  const spans = (p as unknown as { content: { text: string; color?: string }[] }).content;
  if (spans.length !== 1 || spans[0]!.color !== undefined) throw new Error('viewer dump: a text of several spans or colours');
  return [spans[0]!.text, p.style.color, p.style.outline];
}

/** The frame index each cell shows: the f whose registered texture its sprite holds (-1: none). */
function shown(key: CharacterKey, cells: Cell[]): number[] {
  const anims = CHARACTERS[key].anims;
  return cells.map((c) => {
    for (let f = 0; f < anims[c.anim]!.frames; f++) if (c.sprite.texture === textures.get(textureName(key, c.anim, c.dir, f))) return f;
    return -1;
  });
}

function scenes(): unknown[] {
  const game = (window as unknown as { __sv: { game: Game } }).__sv.game;
  const out: unknown[] = [];
  for (const key of KEYS) {
    const def = CHARACTERS[key];
    for (const anim of Object.keys(def.anims) as AnimName[])
      for (let f = 0; f < def.anims[anim]!.frames; f++)
        if (!textures.has(textureName(key, anim, 'N', f))) throw new Error(`viewer dump: ${key} is not built (${textureName(key, anim, 'N', f)})`);
    const scene = new SpriteViewerScene(game, key) as unknown as Inside;
    const anchors = scene.cells.map((c) => [d(c.sprite.anchor.x * c.sprite.texture.orig.width), d(c.sprite.anchor.y * c.sprite.texture.orig.height)]);
    const frames = SIZES.map(([w, h]) => {
      scene.resize(w, h);
      const l = spriteViewerLayout(w, h, scene.labels.length, def.frameW, def.frameH);
      const t = scene.title;
      return {
        w: d(w),
        h: d(h),
        layout: [d(l.margin), d(l.labelWidth), d(l.top), d(l.columnWidth), d(l.rowHeight), d(l.scale)],
        background: fillsOf(scene.background),
        title: [d(t.x), d(t.y), d(t.scale.x), d(t.scale.y), d(t.texture.frame.width)],
        headings: scene.headings.map((p) => {
          if (p.scale.x !== p.scale.y) throw new Error('viewer dump: a heading scaled unevenly');
          return [d(p.x), d(p.y), d(p.scale.x), d(p.texture.frame.width)];
        }),
        labels: scene.labels.map((p) => [d(p.x), d(p.y), d(p.texture.frame.height)]),
        cells: scene.cells.map((c) => {
          if (c.sprite.scale.x !== c.sprite.scale.y) throw new Error('viewer dump: a cell scaled unevenly');
          return [d(c.sprite.x), d(c.sprite.y), d(c.sprite.scale.x)];
        }),
      };
    });
    const steps: unknown[] = [];
    for (const n of STEPS) {
      for (let k = 0; k < n; k++) scene.update(1 / 60);
      steps.push([n, shown(key, scene.cells)]);
    }
    out.push({
      key,
      anims: Object.keys(def.anims),
      frameW: def.frameW,
      frameH: def.frameH,
      anchorX: d(def.anchorX),
      anchorY: d(def.anchorY),
      anchors,
      frames,
      steps,
      texts: { title: textOf(scene.title), headings: scene.headings.map(textOf), labels: scene.labels.map(textOf) },
    });
    scene.root.destroy({ children: true });
  }
  return out;
}

export function dump(): Fixture[] {
  return [fixture('viewer', 'layout_grid', SRC, layoutGrid()), fixture('viewer', 'scenes', SRC, scenes())];
}
