/**
 * The page side of scripts/godot/filter_cards.mjs: imported in the booted TS game's page (the harness), it draws the
 * test card and renders it through each TS filter (src/core/render/filters/: GlitchFilter, TextGlitchFilter,
 * TitleGlitchFilter; PIXI's BlurFilter as src/core/flow/walkFlow.ts makes it) with the game's own renderer, at the
 * uniform values `CARDS` lists (the Godot tool godot/tools/filter_cards.gd reads the same list from cards.json).
 *
 * The card (CARD_W x CARD_H, a power of two each way, so that PIXI's pooled filter texture is the card's size and its
 * uInputSize is (CARD_W, CARD_H), as Godot's driver sets it): colour bars, a checker and two ramps, white and yellow
 * pixel letters on black, and the same letters on a transparent band with a half-transparent orange strip (for the
 * text glitch, whose maths are premultiplied). Each filter is put on a container holding the card as a sprite, with
 * the card's rectangle as its filterArea (the transition's stage.filterArea is the view), rendered into a render
 * texture cleared to transparent, read back raw (renderer.extract.pixels: premultiplied, as the GPU holds it).
 */
import { BlurFilter, Container, Rectangle, RenderTexture, Sprite, Texture, TextureStyle, type Filter, type Renderer } from 'pixi.js';
import { GlitchFilter } from '../../src/core/render/filters/glitchFilter';
import { TextGlitchFilter } from '../../src/core/render/filters/textGlitchFilter';
import { TitleGlitchFilter } from '../../src/core/render/filters/titleGlitchFilter';
import { TITLE } from '../../src/config';

export const CARD_W = 256;
export const CARD_H = 128;

/** A card: the filter and its uniforms (the setters' names), the same on both sides. */
export interface CardSpec {
  name: string;
  filter: 'glitch' | 'text-glitch' | 'title-glitch' | 'blur';
  uniforms: Record<string, number>;
  /** The title glitch's film (TITLE.FILM when absent). */
  film?: { GRAIN: number; FPS: number; FLICKER: number; SEPIA: number; VIGNETTE: number; SCRATCHES: number; DUST: number; WEAVE: number };
}

export const CARDS: CardSpec[] = [
  // Every term of the transition's glitch at once: slices, a 3 px split, sepia, scanlines, a little flash.
  { name: 'glitch', filter: 'glitch', uniforms: { time: 0.3, glitch: 0.8, rgb: 3.4, sepia: 0.5, scanlines: 0.48, flash: 0.2 } },
  // The transition at its midpoint (TRANSITION_TIME 0.45, flash 0.6): peak 1.
  { name: 'glitch-peak', filter: 'glitch', uniforms: { time: 0.225, glitch: 1, rgb: 4, sepia: 0, scanlines: 0.6, flash: 0.6 } },
  { name: 'text-glitch', filter: 'text-glitch', uniforms: { time: 0.35, burst: 0.8, idle: 1 } },
  // The title's film (TITLE.FILM) in a burst.
  { name: 'title-glitch', filter: 'title-glitch', uniforms: { time: 1.7, burst: 0.7, idle: 1 } },
  // The title's backdrop (WalkFlow's blur).
  { name: 'blur', filter: 'blur', uniforms: { strength: 3, quality: 2 } },
  // The same filters where no noise decides (the GPUs' sin of large arguments differs): the split, the sepia, the
  // scanlines and the flash of the glitch; the text glitch's 1 px split; the title's 2 px vertical split, sweep,
  // vertical scanlines, faded colours and vignette (its static and the weave's jump stay noise).
  { name: 'glitch-quiet', filter: 'glitch', uniforms: { time: 0.3, glitch: 0, rgb: 3.4, sepia: 0.5, scanlines: 0.48, flash: 0.2 } },
  { name: 'text-glitch-quiet', filter: 'text-glitch', uniforms: { time: 0.35, burst: 0, idle: 1 } },
  {
    name: 'title-glitch-quiet',
    filter: 'title-glitch',
    uniforms: { time: 1.7, burst: 0, idle: 1 },
    film: { GRAIN: 0, FPS: 18, FLICKER: 0, SEPIA: 0.22, VIGNETTE: 0.5, SCRATCHES: 0, DUST: 0, WEAVE: 0 },
  },
];

/** 5 x 7 letters (the card's "text"): '#' inked. */
const GLYPHS: Record<string, string[]> = {
  S: ['.####', '#....', '#....', '.###.', '....#', '....#', '####.'],
  U: ['#...#', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
  P: ['####.', '#...#', '#...#', '####.', '#....', '#....', '#....'],
  E: ['#####', '#....', '#....', '####.', '#....', '#....', '#####'],
  R: ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#'],
  V: ['#...#', '#...#', '#...#', '#...#', '#...#', '.#.#.', '..#..'],
  I: ['.###.', '..#..', '..#..', '..#..', '..#..', '..#..', '.###.'],
  L: ['#....', '#....', '#....', '#....', '#....', '#....', '#####'],
  A: ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  N: ['#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#'],
  D: ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.'],
  G: ['.###.', '#...#', '#....', '#.###', '#...#', '#...#', '.###.'],
  T: ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'],
  C: ['.###.', '#...#', '#....', '#....', '#....', '#...#', '.###.'],
  H: ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  X: ['#...#', '#...#', '.#.#.', '..#..', '.#.#.', '#...#', '#...#'],
};

/** The card's pixels: RGBA, 8 bits, not premultiplied (as a PNG holds them). */
export function cardPixels(): number[] {
  const px = new Array<number>(CARD_W * CARD_H * 4).fill(0);
  const put = (x: number, y: number, r: number, g: number, b: number, a = 255): void => {
    if (x < 0 || y < 0 || x >= CARD_W || y >= CARD_H) return;
    const k = (y * CARD_W + x) * 4;
    px[k] = r;
    px[k + 1] = g;
    px[k + 2] = b;
    px[k + 3] = a;
  };
  const text = (s: string, x0: number, y0: number, scale: number, rgb: [number, number, number]): void => {
    let x = x0;
    for (const ch of s) {
      const g = GLYPHS[ch];
      if (g) {
        for (let gy = 0; gy < 7; gy++)
          for (let gx = 0; gx < 5; gx++)
            if (g[gy]![gx] === '#')
              for (let sy = 0; sy < scale; sy++) for (let sx = 0; sx < scale; sx++) put(x + gx * scale + sx, y0 + gy * scale + sy, ...rgb);
      }
      x += 6 * scale;
    }
  };
  // Colour bars.
  const bars: Array<[number, number, number]> = [
    [255, 255, 255], [255, 226, 58], [0, 255, 255], [0, 255, 0], [255, 0, 255], [255, 0, 0], [0, 0, 255], [12, 58, 16],
  ];
  for (let y = 0; y < 32; y++) for (let x = 0; x < CARD_W; x++) put(x, y, ...bars[Math.floor(x / 32)]!);
  // A 4 px checker, a grey ramp and a red-to-blue ramp.
  for (let y = 32; y < 64; y++)
    for (let x = 0; x < CARD_W; x++) {
      if (x < 128) {
        const v = (Math.floor(x / 4) + Math.floor(y / 4)) % 2 ? 255 : 0;
        put(x, y, v, v, v);
      } else if (y < 48) {
        const v = (x - 128) * 2;
        put(x, y, v, v, v);
      } else {
        const v = (x - 128) * 2;
        put(x, y, 255 - v, 40, v);
      }
    }
  // Letters on black.
  for (let y = 64; y < 96; y++) for (let x = 0; x < CARD_W; x++) put(x, y, 0, 0, 0);
  text('SUPERVILLAINED', 8, 67, 1, [255, 255, 255]);
  text('GLITCH', 8, 78, 2, [255, 226, 58]);
  text('CRUSADER', 100, 78, 2, [255, 255, 255]);
  // Letters on transparent (the rows stay 0, 0, 0, 0), a half-transparent orange strip, letters over it.
  for (let y = 102; y < 122; y++) for (let x = 168; x < 248; x++) put(x, y, 255, 128, 0, 128);
  text('CRUSADER', 8, 104, 2, [255, 255, 255]);
  text('TEXT', 174, 106, 2, [255, 226, 58]);
  return px;
}

function filterFor(spec: CardSpec): Filter {
  const u = spec.uniforms;
  if (spec.filter === 'glitch') {
    const f = new GlitchFilter();
    f.time = u.time!;
    f.glitch = u.glitch!;
    f.rgb = u.rgb!;
    f.sepia = u.sepia!;
    f.scanlines = u.scanlines!;
    f.flash = u.flash!;
    return f;
  }
  if (spec.filter === 'text-glitch') {
    const f = new TextGlitchFilter();
    f.time = u.time!;
    f.burst = u.burst!;
    f.idle = u.idle!;
    return f;
  }
  if (spec.filter === 'title-glitch') {
    const f = new TitleGlitchFilter();
    f.time = u.time!;
    f.burst = u.burst!;
    f.idle = u.idle!;
    f.film = spec.film ?? TITLE.FILM;
    return f;
  }
  return new BlurFilter({ strength: u.strength!, quality: u.quality!, resolution: 1 });
}

/** Renders every card; returns the card and each filter's raw pixels (premultiplied RGBA, rows top down). */
export function renderCards(): { card: number[]; out: Record<string, number[]>; scaleMode: string } {
  const renderer = (window as unknown as { __sv: { game: { app: { renderer: Renderer } } } }).__sv.game.app.renderer;
  const card = cardPixels();
  const canvas = document.createElement('canvas');
  canvas.width = CARD_W;
  canvas.height = CARD_H;
  canvas.getContext('2d')!.putImageData(new ImageData(new Uint8ClampedArray(card), CARD_W, CARD_H), 0, 0);
  const texture = Texture.from(canvas);
  const out: Record<string, number[]> = {};
  for (const spec of CARDS) {
    const holder = new Container();
    holder.addChild(new Sprite(texture));
    const filter = filterFor(spec);
    holder.filters = [filter];
    holder.filterArea = new Rectangle(0, 0, CARD_W, CARD_H);
    const target = RenderTexture.create({ width: CARD_W, height: CARD_H });
    renderer.render({ container: holder, target, clear: true, clearColor: [0, 0, 0, 0] });
    out[spec.name] = Array.from(renderer.extract.pixels(target).pixels);
    target.destroy(true);
    holder.destroy({ children: true });
    filter.destroy();
  }
  texture.destroy(true);
  return { card, out, scaleMode: TextureStyle.defaultOptions.scaleMode ?? '' };
}
