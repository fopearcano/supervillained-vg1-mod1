import type { Graphics } from 'pixi.js';
import { C } from '../../config';
import { hex } from '../../core/util/color';

/** Retro HUD colors (saturated neon, as in the video): they live in config/colors.ts. */
export { C };


/**
 * A button's box (a menu row, a dialogue choice): a dark fill, purple on the keyboard's selection
 * (`sel`), with its alpha (`selAlpha` when selected, if given); a red frame and a yellow one just
 * inside it, white on the selection's `blink`; both frames grey when `locked`. Clears `g` first.
 */
export function paintButton(
  g: Graphics,
  x: number,
  y: number,
  w: number,
  h: number,
  sel: boolean,
  blink: boolean,
  look: { alpha: number; selAlpha?: number; locked?: boolean },
): void {
  g.clear();
  g.rect(x, y, w, h).fill({ color: sel ? 0x3a1050 : 0x000000, alpha: sel ? (look.selAlpha ?? look.alpha) : look.alpha });
  frameRect(g, x, y, w, h, hex(look.locked ? '#4a4a5a' : C.red));
  frameRect(g, x + 1, y + 1, w - 1, h - 1, hex(look.locked ? '#5a5a6a' : sel && blink ? C.white : C.yellow), 0.9);
}

/** 1px rectangle outline drawn with filled rects (always crisp). */
export function frameRect(g: Graphics, x: number, y: number, w: number, h: number, color: number, alpha = 1): void {
  g.rect(x, y, w, 1).fill({ color, alpha });
  g.rect(x, y + h - 1, w, 1).fill({ color, alpha });
  g.rect(x, y + 1, 1, h - 2).fill({ color, alpha });
  g.rect(x + w - 1, y + 1, 1, h - 2).fill({ color, alpha });
}

/**
 * The HUD box look from the video: dark translucent fill, an outer colored border and a second
 * border in another color just inside it (a "misregistered" double line).
 */
export function retroBox(
  g: Graphics,
  x: number,
  y: number,
  w: number,
  h: number,
  outer: string = C.red,
  inner: string = C.yellow,
  fillAlpha = 0.28,
): void {
  g.rect(x, y, w, h).fill({ color: 0x000000, alpha: fillAlpha });
  frameRect(g, x, y, w, h, hex(outer));
  frameRect(g, x + 1, y + 1, w - 1, h - 1, hex(inner), 0.9);
}

/** Hunger gradient: cyan → yellow → orange → red. */
export function hungerColor(t: number): number {
  const stops: Array<[number, number, number, number]> = [
    [0, 0x3f, 0xf0, 0xff],
    [0.45, 0xff, 0xe2, 0x3a],
    [0.75, 0xff, 0x8a, 0x1f],
    [1, 0xff, 0x2a, 0x3a],
  ];
  for (let k = 1; k < stops.length; k++) {
    const a = stops[k - 1]!;
    const b = stops[k]!;
    if (t <= b[0]) {
      const u = (t - a[0]) / (b[0] - a[0]);
      return (
        (Math.round(a[1] + (b[1] - a[1]) * u) << 16) | (Math.round(a[2] + (b[2] - a[2]) * u) << 8) | Math.round(a[3] + (b[3] - a[3]) * u)
      );
    }
  }
  return 0xff2a3a;
}
