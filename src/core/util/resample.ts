/**
 * Reducing a painting to the size it is drawn at (pure: tests/resample.test.ts). The canvas glue
 * that reads a texture back and makes the result a texture is core/assets/downscale.ts; the
 * flying bridge's dawn sky (ui/minigames/bridgeView.ts) and the tug's painted layers
 * (ui/minigames/tugView.ts) are its users.
 */

/** A part of an image: its top-left corner and size (px). */
export interface PixelWindow {
  x: number;
  y: number;
  w: number;
  h: number;
}

/** For each output pixel along one axis, the source pixels under it and their weights (start[k] .. start[k + 1]). */
interface Spans {
  idx: Int32Array;
  w: Float64Array;
  start: Int32Array;
}

/**
 * The source pixels under each of `d` output pixels taken from `s`: reducing, every source pixel
 * the output pixel covers, weighted by how much of it it covers (the weights add up to 1);
 * keeping or enlarging, the one under its middle (nearest).
 */
function spans(s: number, d: number): Spans {
  const idx: number[] = [];
  const w: number[] = [];
  const start = new Int32Array(d + 1);
  for (let k = 0; k < d; k++) {
    start[k] = idx.length;
    if (d >= s) {
      idx.push(Math.min(s - 1, Math.floor(((k + 0.5) * s) / d)));
      w.push(1);
      continue;
    }
    const a = (k * s) / d;
    const b = ((k + 1) * s) / d;
    const end = Math.min(s, Math.ceil(b));
    for (let i = Math.floor(a); i < end; i++) {
      const v = ((Math.min(b, i + 1) - Math.max(a, i)) * d) / s;
      if (v > 1e-9) {
        idx.push(i);
        w.push(v);
      }
    }
  }
  start[d] = idx.length;
  return { idx: Int32Array.from(idx), w: Float64Array.from(w), start };
}

/**
 * The `win` part (default all) of an RGBA image reduced from sw x sh to dw x dh by area: each
 * output pixel is the exact coverage-weighted mean of the source pixels under it (separable box
 * filter, alpha-weighted, so transparent colour never bleeds). Upscaling degrades to nearest.
 * Only the source rows the window needs are read. Returns win.w x win.h RGBA pixels.
 */
export function areaDownscale(
  src: Uint8ClampedArray,
  sw: number,
  sh: number,
  dw: number,
  dh: number,
  win: PixelWindow = { x: 0, y: 0, w: dw, h: dh },
): Uint8ClampedArray {
  if (src.length < sw * sh * 4) throw new RangeError(`areaDownscale: ${src.length} bytes for ${sw} x ${sh}`);
  if (!(dw >= 1 && dh >= 1 && win.w >= 1 && win.h >= 1 && win.x >= 0 && win.y >= 0 && win.x + win.w <= dw && win.y + win.h <= dh)) {
    throw new RangeError(`areaDownscale: window ${win.x},${win.y} ${win.w} x ${win.h} outside ${dw} x ${dh}`);
  }
  const H = spans(sw, dw);
  const V = spans(sh, dh);
  // The source rows under the window's rows.
  const y0 = V.idx[V.start[win.y]!]!;
  const y1 = V.idx[V.start[win.y + win.h]! - 1]! + 1;
  const rows = y1 - y0;
  // Across: each needed source row reduced to the window's columns (colour premultiplied by alpha, and the alpha).
  const across = new Float32Array(win.w * rows * 4);
  for (let y = y0; y < y1; y++) {
    const srow = y * sw * 4;
    const orow = (y - y0) * win.w * 4;
    for (let x = 0; x < win.w; x++) {
      const k = win.x + x;
      let r = 0;
      let g = 0;
      let b = 0;
      let a = 0;
      for (let j = H.start[k]!; j < H.start[k + 1]!; j++) {
        const p = srow + H.idx[j]! * 4;
        const wa = H.w[j]! * src[p + 3]!;
        r += wa * src[p]!;
        g += wa * src[p + 1]!;
        b += wa * src[p + 2]!;
        a += wa;
      }
      const o = orow + x * 4;
      across[o] = r;
      across[o + 1] = g;
      across[o + 2] = b;
      across[o + 3] = a;
    }
  }
  // Down: the window's rows from those, the colour divided by the alpha again.
  const out = new Uint8ClampedArray(win.w * win.h * 4);
  for (let y = 0; y < win.h; y++) {
    const k = win.y + y;
    for (let x = 0; x < win.w; x++) {
      let r = 0;
      let g = 0;
      let b = 0;
      let a = 0;
      for (let j = V.start[k]!; j < V.start[k + 1]!; j++) {
        const p = ((V.idx[j]! - y0) * win.w + x) * 4;
        const wv = V.w[j]!;
        r += wv * across[p]!;
        g += wv * across[p + 1]!;
        b += wv * across[p + 2]!;
        a += wv * across[p + 3]!;
      }
      const o = (y * win.w + x) * 4;
      if (a > 0) {
        out[o] = r / a;
        out[o + 1] = g / a;
        out[o + 2] = b / a;
      }
      out[o + 3] = a;
    }
  }
  return out;
}

/** The `win` part of an RGBA image `sw` px wide, as its own win.w x win.h RGBA pixels. */
export function cropRGBA(src: Uint8ClampedArray, sw: number, win: PixelWindow): Uint8ClampedArray {
  const sh = Math.floor(src.length / (sw * 4));
  if (!(win.w >= 1 && win.h >= 1 && win.x >= 0 && win.y >= 0 && win.x + win.w <= sw && win.y + win.h <= sh)) {
    throw new RangeError(`cropRGBA: window ${win.x},${win.y} ${win.w} x ${win.h} outside ${sw} x ${sh}`);
  }
  const out = new Uint8ClampedArray(win.w * win.h * 4);
  for (let y = 0; y < win.h; y++) {
    const from = ((win.y + y) * sw + win.x) * 4;
    out.set(src.subarray(from, from + win.w * 4), y * win.w * 4);
  }
  return out;
}
