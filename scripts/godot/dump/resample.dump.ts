/**
 * Resample's fixtures (godot/src/core/util/resample.gd; godot/tests/unit/test_resample.gd), computed in the harness's
 * Chromium with src/core/util/resample.ts. Every input image is built from a simple integer formula that the Godot test
 * repeats (never from a random stream), so a case holds only the sizes, the window and the output: its length and the
 * FNV-1a hash of its bytes (`fnv1a`), and the bytes themselves as hex when the output is small (at most 512 bytes).
 * - `test_inputs`: the images of tests/resample.test.ts (the flat sky, the checker, the ramp, the 97 x 31 grid, the two
 *   alpha pixels, the 2 x 2 enlarged, the 9 x 5 crop), reduced and cropped as the test does.
 * - `area`: areaDownscale over formula images (`formula` below: alpha opaque, 0..255, transparent pixels, transparent
 *   blocks, mostly transparent): reduced by integer and non-integer ratios, kept, enlarged, one axis each way, down to
 *   1 x 1, whole and through windows; a fixed list, then sizes and windows drawn from `inputs(seed)`.
 * - `sky`: a 2172 x 724 formula image (the dawn sky's size) through the windows the flying bridge asks for
 *   (bridgeSky, ui/minigames/bridgeView.ts, for upright and sideways views).
 * - `crop`: cropRGBA over formula images, among them sources with stray bytes past the last whole row.
 * - `errors`: the RangeErrors (too few bytes, windows outside, empty sizes) and their messages, beside control cases
 *   at the edges that return (`message: null`, and their output). `srcLen` is the source's length (a prefix of the image).
 * An image is `{ name, w, h, seed, alpha, extra }` (`extra`: bytes appended after the rows, (k * 7 + seed) % 256); a
 * window `[x, y, w, h]` or null (areaDownscale's default, the whole).
 */
import { areaDownscale, cropRGBA, type PixelWindow } from '../../../src/core/util/resample';
import { bridgeSky } from '../../../src/ui/minigames/bridgeView';
import { fixture, fnv1a, inputs, type Fixture } from './_lib';

const SRC = 'src/core/util/resample.ts';
const HEX_MAX = 512;

type Rgba = [number, number, number, number];

interface Img {
  name: string;
  w: number;
  h: number;
  seed: number;
  alpha: number;
  extra: number;
}

/** A w x h RGBA image from a pixel function (tests/resample.test.ts's `image`). */
function image(w: number, h: number, px: (x: number, y: number) => Rgba): Uint8ClampedArray {
  const d = new Uint8ClampedArray(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) d.set(px(x, y), (y * w + x) * 4);
  return d;
}

/**
 * The formula images (test_resample.gd's `formula` repeats it): colour from x, y and the seed; alpha by mode:
 * 0 opaque, 1 every value 0..255, 2 scattered transparent pixels, 3 transparent 8 x 4 blocks, 4 mostly transparent.
 */
function formula(x: number, y: number, seed: number, alpha: number): Rgba {
  const r = (x * 29 + y * 3 + seed) % 256;
  const g = (x * y + seed * 7) % 256;
  const b = (x * 5 + y * 11 + seed * 13) % 256;
  let a = 255;
  if (alpha === 1) a = (x * 17 + y * 31 + seed * 3) % 256;
  else if (alpha === 2) a = (x + 2 * y + seed) % 5 === 0 ? 0 : 255;
  else if (alpha === 3) a = ((x >> 3) + (y >> 2) + seed) % 3 === 0 ? 0 : 200;
  else if (alpha === 4) a = (x * 7 + y * 13 + seed) % 9 < 6 ? 0 : (x * 3 + y + seed) % 256;
  return [r, g, b, a];
}

/** The TS test's own images, by name. */
const NAMED: Record<string, (x: number, y: number) => Rgba> = {
  flat: () => [93, 120, 171, 255],
  checker: (x, y) => ((x + y) & 1 ? [255, 255, 255, 255] : [0, 0, 0, 255]),
  ramp: (x, y) => [(x * 13 + y * 41) % 256, (x * 7) % 256, (y * 50) % 256, 255],
  grid97: (x, y) => [(x * 29 + y * 3) % 256, (x * y) % 256, (x + 5 * y) % 256, 255],
  alpha2: (x) => (x === 0 ? [255, 0, 0, 255] : [0, 255, 0, 0]),
  nearest2: (x, y) => [x * 200, y * 200, 50, 255],
  crop9: (x, y) => [x * 20, y * 40, x + y, 255],
};

function build(img: Img): Uint8ClampedArray {
  const named = NAMED[img.name];
  const px = named ?? ((x: number, y: number) => formula(x, y, img.seed, img.alpha));
  const body = image(img.w, img.h, px);
  if (!img.extra) return body;
  const out = new Uint8ClampedArray(body.length + img.extra);
  out.set(body);
  for (let k = 0; k < img.extra; k++) out[body.length + k] = (k * 7 + img.seed) % 256;
  return out;
}

const named = (name: string, w: number, h: number): Img => ({ name, w, h, seed: 0, alpha: 0, extra: 0 });
const fimg = (w: number, h: number, seed: number, alpha: number, extra = 0): Img => ({ name: 'formula', w, h, seed, alpha, extra });
const winOf = (win: PixelWindow | null) => (win ? [win.x, win.y, win.w, win.h] : null);
const hex = (b: Uint8ClampedArray) => Array.from(b, (v) => v.toString(16).padStart(2, '0')).join('');

/** One output as a case holds it. */
function result(out: Uint8ClampedArray): Record<string, unknown> {
  const r: Record<string, unknown> = { len: out.length, hash: fnv1a(out) };
  if (out.length <= HEX_MAX) r.hex = hex(out);
  return r;
}

/** Images built once per dump (the sky's is 6 MB). */
const cache = new Map<string, Uint8ClampedArray>();
function source(img: Img): Uint8ClampedArray {
  const key = JSON.stringify(img);
  let s = cache.get(key);
  if (!s) cache.set(key, (s = build(img)));
  return s;
}

function areaCase(img: Img, dw: number, dh: number, win: PixelWindow | null): unknown {
  const src = source(img);
  const out = win ? areaDownscale(src, img.w, img.h, dw, dh, win) : areaDownscale(src, img.w, img.h, dw, dh);
  return { op: 'area', img, dw, dh, win: winOf(win), ...result(out) };
}

function cropCase(img: Img, win: PixelWindow): unknown {
  return { op: 'crop', img, win: winOf(win), ...result(cropRGBA(source(img), img.w, win)) };
}

const W = (x: number, y: number, w: number, h: number): PixelWindow => ({ x, y, w, h });

function testInputs(): unknown[] {
  return [
    areaCase(named('flat', 2172, 724), 807, 269, null),
    areaCase(named('flat', 2172, 724), 387, 129, null),
    areaCase(named('checker', 8, 6), 4, 3, null),
    areaCase(named('ramp', 17, 5), 7, 3, null),
    areaCase(named('grid97', 97, 31), 40, 13, null),
    areaCase(named('grid97', 97, 31), 40, 13, W(11, 4, 17, 7)),
    areaCase(named('alpha2', 2, 1), 1, 1, null),
    areaCase(named('nearest2', 2, 2), 4, 4, null),
    cropCase(named('crop9', 9, 5), W(3, 1, 4, 3)),
    cropCase(named('crop9', 9, 5), W(0, 0, 9, 5)),
  ];
}

/** A random window inside dw x dh (every size and corner reachable). */
function randomWindow(r: () => number, dw: number, dh: number): PixelWindow {
  const x = Math.floor(r() * dw);
  const y = Math.floor(r() * dh);
  return W(x, y, 1 + Math.floor(r() * (dw - x)), 1 + Math.floor(r() * (dh - y)));
}

function area(): unknown[] {
  const out: unknown[] = [];
  // A fixed list: integer ratios, non-integer ratios, kept, enlarged, one axis each way, 1 x 1, windows.
  const fixed: [number, number, number, number, PixelWindow | null][] = [
    [64, 48, 32, 24, null],
    [64, 48, 16, 12, null],
    [64, 48, 8, 6, W(2, 1, 5, 4)],
    [90, 30, 30, 10, null],
    [100, 100, 25, 25, W(0, 0, 25, 25)],
    [97, 31, 40, 13, W(39, 12, 1, 1)],
    [113, 71, 50, 29, null],
    [113, 71, 50, 29, W(7, 3, 30, 20)],
    [37, 23, 11, 7, null],
    [200, 150, 123, 77, W(60, 30, 63, 47)],
    [13, 9, 5, 4, null],
    [7, 7, 7, 7, null],
    [5, 3, 17, 11, null],
    [5, 3, 17, 11, W(4, 2, 9, 6)],
    [3, 8, 9, 5, null],
    [8, 3, 5, 9, null],
    [1, 1, 3, 2, null],
    [10, 1, 4, 1, null],
    [1, 10, 1, 4, null],
    [31, 17, 1, 1, null],
    [641, 199, 387, 129, W(33, 0, 320, 129)],
    [255, 3, 254, 2, null],
    [257, 5, 256, 4, null],
    [300, 7, 7, 3, null],
  ];
  fixed.forEach(([sw, sh, dw, dh, win], k) => {
    for (const alpha of [0, 1, 2, 3, 4]) out.push(areaCase(fimg(sw, sh, k * 5 + alpha, alpha), dw, dh, win));
  });
  // Sizes and windows drawn from a seeded stream (the images still from the formula).
  const r = inputs(1101);
  for (let k = 0; k < 160; k++) {
    let sw: number;
    let sh: number;
    let dw: number;
    let dh: number;
    const mode = k % 4;
    if (mode === 3) {
      // Integer ratios.
      dw = 1 + Math.floor(r() * 30);
      dh = 1 + Math.floor(r() * 20);
      sw = dw * (1 + Math.floor(r() * 4));
      sh = dh * (1 + Math.floor(r() * 4));
    } else {
      sw = 1 + Math.floor(r() * 90);
      sh = 1 + Math.floor(r() * 60);
      // 0 reduced both ways, 1 enlarged both ways, 2 each axis either way.
      const down = (s: number) => 1 + Math.floor(r() * s);
      const up = (s: number) => s + Math.floor(r() * (s + 3));
      dw = mode === 0 ? down(sw) : mode === 1 ? up(sw) : r() < 0.5 ? down(sw) : up(sw);
      dh = mode === 0 ? down(sh) : mode === 1 ? up(sh) : r() < 0.5 ? down(sh) : up(sh);
    }
    const win = r() < 0.4 ? null : randomWindow(r, dw, dh);
    out.push(areaCase(fimg(sw, sh, 1000 + k, k % 5), dw, dh, win));
  }
  return out;
}

function sky(): unknown[] {
  const out: unknown[] = [];
  // Upright and sideways views: (width, sea's y, the image's alpha mode). The sky is opaque; two views also over
  // every alpha and over mostly transparent pixels (the large reductions' float32 sums).
  for (const [w, seaY, alpha] of [
    [216, 269, 0],
    [320, 129, 0],
    [430, 160, 0],
    [216, 373, 0],
    [216, 269, 1],
    [320, 129, 4],
  ] as const) {
    const s = bridgeSky(w, seaY, 2172, 724);
    out.push({ view: [w, seaY], ...(areaCase(fimg(2172, 724, 77 + alpha, alpha), s.dw, s.dh, s.win) as object) });
  }
  return out;
}

function crop(): unknown[] {
  const out: unknown[] = [];
  const fixed: [number, number, number, PixelWindow][] = [
    [9, 5, 0, W(0, 0, 9, 5)],
    [9, 5, 3, W(0, 0, 9, 5)],
    [9, 5, 35, W(8, 4, 1, 1)],
    [40, 30, 0, W(10, 0, 20, 30)],
    [40, 30, 159, W(0, 29, 40, 1)],
    [1, 1, 0, W(0, 0, 1, 1)],
    [300, 40, 0, W(33, 0, 216, 40)],
  ];
  fixed.forEach(([sw, sh, extra, win], k) => out.push(cropCase(fimg(sw, sh, 2000 + k, k % 5, extra), win)));
  const r = inputs(1102);
  for (let k = 0; k < 80; k++) {
    const sw = 1 + Math.floor(r() * 70);
    const sh = 1 + Math.floor(r() * 40);
    const extra = r() < 0.25 ? Math.floor(r() * sw * 4) : 0;
    out.push(cropCase(fimg(sw, sh, 3000 + k, k % 5, extra), randomWindow(r, sw, sh)));
  }
  return out;
}

/** The RangeError's message (`message`), or, when the call returned, its output (`message: null` and `result`). */
function thrown(fn: () => Uint8ClampedArray): Record<string, unknown> {
  try {
    return { message: null, ...result(fn()) };
  } catch (e) {
    if (!(e instanceof RangeError)) throw e;
    return { message: e.message };
  }
}

function errors(): unknown[] {
  const out: unknown[] = [];
  const areaErr = (img: Img, sw: number, sh: number, dw: number, dh: number, win: PixelWindow | null, len?: number) => {
    let src = source(img);
    if (len !== undefined) src = src.subarray(0, len);
    const got = thrown(() => (win ? areaDownscale(src, sw, sh, dw, dh, win) : areaDownscale(src, sw, sh, dw, dh)));
    out.push({ op: 'area', img, srcLen: src.length, sw, sh, dw, dh, win: winOf(win), ...got });
  };
  const cropErr = (img: Img, sw: number, win: PixelWindow, len?: number) => {
    let src = source(img);
    if (len !== undefined) src = src.subarray(0, len);
    out.push({ op: 'crop', img, srcLen: src.length, sw, win: winOf(win), ...thrown(() => cropRGBA(src, sw, win)) });
  };
  const g = fimg(97, 31, 5, 1);
  // tests/resample.test.ts: a window past the right edge.
  areaErr(g, 97, 31, 40, 13, W(30, 0, 11, 13));
  // Too few bytes: one short, half, none.
  areaErr(g, 97, 31, 40, 13, null, 97 * 31 * 4 - 1);
  areaErr(g, 97, 31, 40, 13, null, 97 * 31 * 2);
  areaErr(g, 97, 31, 40, 13, null, 0);
  // Windows outside, and empty sizes.
  areaErr(g, 97, 31, 40, 13, W(0, 7, 40, 7));
  areaErr(g, 97, 31, 40, 13, W(0, 0, 0, 13));
  areaErr(g, 97, 31, 40, 13, W(0, 0, 40, 0));
  areaErr(g, 97, 31, 40, 13, W(-1, 0, 5, 5));
  areaErr(g, 97, 31, 40, 13, W(0, -1, 5, 5));
  areaErr(g, 97, 31, 0, 13, null);
  areaErr(g, 97, 31, 40, 0, null);
  areaErr(g, 97, 31, 0, 0, W(0, 0, 1, 1));
  // The window's edge exactly at the image's: no error (the error list's control cases).
  areaErr(g, 97, 31, 40, 13, W(30, 0, 10, 13));
  areaErr(g, 97, 31, 40, 13, W(39, 12, 1, 1));
  // Degenerate source sizes that pass both checks: the source indices fall outside the array (a typed array reads
  // undefined there, NaN in the sums, a 0 in every byte) or, with two negative sizes, back inside it.
  areaErr(g, 0, 31, 40, 13, null);
  areaErr(g, 0, 31, 40, 13, W(5, 3, 7, 4));
  areaErr(g, 97, 0, 40, 13, null);
  areaErr(g, 0, 0, 3, 2, null, 0);
  areaErr(g, 97, 0, 5, 2, null, 0);
  areaErr(g, -1, 5, 4, 3, null);
  areaErr(g, 5, -1, 4, 3, null);
  areaErr(g, -2, -3, 4, 3, null);
  areaErr(g, -3, -2, 2, 5, null, 40);
  const c = fimg(9, 5, 6, 2);
  // tests/resample.test.ts: past the right edge, past the bottom.
  cropErr(c, 9, W(6, 0, 4, 1));
  cropErr(c, 9, W(0, 3, 1, 3));
  cropErr(c, 9, W(0, 0, 0, 1));
  cropErr(c, 9, W(0, 0, 1, 0));
  cropErr(c, 9, W(-1, 0, 1, 1));
  cropErr(c, 9, W(0, -1, 1, 1));
  // A source one byte short of its last row: that row is not there.
  cropErr(c, 9, W(0, 4, 1, 1), 9 * 5 * 4 - 1);
  cropErr(c, 9, W(0, 3, 1, 1), 9 * 5 * 4 - 1);
  // sw = 0: the height is Infinity (NaN with no bytes); the window is refused all the same.
  cropErr(c, 0, W(0, 0, 1, 1));
  cropErr(c, 0, W(0, 0, 1, 1), 0);
  // A wider sw than the rows: fewer whole rows.
  cropErr(c, 12, W(0, 3, 12, 1));
  cropErr(c, 12, W(0, 2, 12, 1));
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('resample', 'test_inputs', SRC, testInputs()),
    fixture('resample', 'area', SRC, area()),
    fixture('resample', 'sky', SRC, sky()),
    fixture('resample', 'crop', SRC, crop()),
    fixture('resample', 'errors', SRC, errors()),
  ];
}
