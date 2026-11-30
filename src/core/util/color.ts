/** Colour helpers: '#rrggbb' strings, Pixi tints, and the software rasteriser's packed ABGR (core/assets/pixelBuffer.ts). */

export type Color = number;

const parseCache = new Map<string, number>();

/** Packs '#rrggbb' (+ alpha 0..255) into the ImageData's native ABGR uint32. */
export function rgba(hex: string, a = 255): Color {
  const key = hex + a;
  const hit = parseCache.get(key);
  if (hit !== undefined) return hit;
  const h = hex.replace('#', '');
  const r = parseInt(h.slice(0, 2), 16);
  const g = parseInt(h.slice(2, 4), 16);
  const b = parseInt(h.slice(4, 6), 16);
  const c = ((a & 255) << 24) | (b << 16) | (g << 8) | r;
  const out = c >>> 0;
  parseCache.set(key, out);
  return out;
}

export const CLEAR: Color = 0;

/** Mixes two '#rrggbb' colors (t = 0 -> a, 1 -> b). */
export function mixHex(a: string, b: string, t: number): string {
  const pa = parseInt(a.slice(1), 16);
  const pb = parseInt(b.slice(1), 16);
  const ch = (shift: number) => {
    const x = (pa >> shift) & 255;
    const y = (pb >> shift) & 255;
    return Math.round(x + (y - x) * t);
  };
  const v = (ch(16) << 16) | (ch(8) << 8) | ch(0);
  return '#' + v.toString(16).padStart(6, '0');
}

export function alphaOf(c: Color): number {
  return (c >>> 24) & 255;
}

/** '#rrggbb' as a Pixi colour number. */
export function hex(c: string): number {
  return parseInt(c.slice(1), 16);
}

/** Blends two 0xrrggbb tints (t = 0 -> a, 1 -> b). */
export function lerpColor(a: number, b: number, t: number): number {
  const ar = (a >> 16) & 255;
  const ag = (a >> 8) & 255;
  const ab = a & 255;
  const br = (b >> 16) & 255;
  const bg = (b >> 8) & 255;
  const bb = b & 255;
  return (
    (Math.round(ar + (br - ar) * t) << 16) | (Math.round(ag + (bg - ag) * t) << 8) | Math.round(ab + (bb - ab) * t)
  );
}
