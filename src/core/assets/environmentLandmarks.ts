import type { Palette, Swatch } from '../../systems/world/level';
import { mixHex, rgba } from '../util/color';
import { PixelBuffer } from './pixelBuffer';

/** Semantic walk-through thresholds. They are scenery only: never map props or collision. */
export const EXIT_LANDMARK_STYLES = ['park', 'ivy', 'gangplank', 'camp', 'courtyard', 'palace', 'breach', 'shattered'] as const;
export type ExitLandmarkStyle = (typeof EXIT_LANDMARK_STYLES)[number];
export type ExitLandmarkOrientation = 'NE' | 'NW';
export type ExitLandmarkPart = 'back' | 'front';

/** One common frame contract lets every style/orientation share a single SpriteDef. */
export const EXIT_LANDMARK_FRAME = { w: 72, h: 68, anchorX: 36, anchorY: 60 } as const;
export const EXIT_LANDMARK_TOP = EXIT_LANDMARK_FRAME.anchorY;
/** Equal and opposite biases put the player between the separately sorted threshold pieces. */
export const EXIT_LANDMARK_DEPTH_BIAS = 0.6;
export const EXIT_LANDMARK_VARIANTS = EXIT_LANDMARK_STYLES.length * 2 * 2;

const ORIENTATIONS: readonly ExitLandmarkOrientation[] = ['NE', 'NW'];
const PARTS: readonly ExitLandmarkPart[] = ['back', 'front'];

const DEFAULTS = {
  stone: ['#c8c0b0', '#a29a8a', '#e4ded2'],
  wall: ['#d8c8a8', '#a89878', '#f0e4c8'],
  dock: ['#8a6440', '#5e4228', '#a88058'],
  cloth: ['#d03030', '#9a2020', '#f06060'],
  carpet: ['#a01c2c', '#6e1220', '#e0b040'],
} satisfies Record<string, Swatch>;

function landmarkSwatch(pal: Palette, key: keyof typeof DEFAULTS): Swatch {
  return (pal as unknown as Record<string, Swatch | undefined>)[key] ?? DEFAULTS[key];
}

/** Stable atlas variant: style-major, then orientation, then back/front. */
export function exitLandmarkVariant(style: ExitLandmarkStyle, orientation: ExitLandmarkOrientation, part: ExitLandmarkPart): number {
  return ((EXIT_LANDMARK_STYLES.indexOf(style) * ORIENTATIONS.length + ORIENTATIONS.indexOf(orientation)) * PARTS.length) + PARTS.indexOf(part);
}

export function exitLandmarkVariantInfo(variant: number): { style: ExitLandmarkStyle; orientation: ExitLandmarkOrientation; part: ExitLandmarkPart } {
  if (!Number.isInteger(variant) || variant < 0 || variant >= EXIT_LANDMARK_VARIANTS) throw new RangeError(`bad exit-landmark variant ${variant}`);
  const part = PARTS[variant % 2]!;
  const pair = Math.floor(variant / 2);
  const orientation = ORIENTATIONS[pair % 2]!;
  const style = EXIT_LANDMARK_STYLES[Math.floor(pair / 2)]!;
  return { style, orientation, part };
}

function outline(pb: PixelBuffer, color: string): PixelBuffer {
  pb.outline(rgba(color), true);
  return pb;
}

function isoPost(pb: PixelBuffer, x: number, footY: number, height: number, width: number, light: string, mid: string, dark: string): void {
  const left = Math.max(1, Math.floor(width / 2));
  pb.rect(x - left, footY - height, width, height, rgba(mid));
  pb.rect(x - left, footY - height, Math.max(1, Math.floor(width / 3)), height, rgba(light));
  pb.line(x + left - 1, footY - height + 1, x + left - 1, footY - 1, rgba(dark));
  pb.rect(x - left - 1, footY - height - 2, width + 2, 3, rgba(light));
  pb.line(x - left, footY, x + left, footY, rgba(dark));
}

function thickLine(pb: PixelBuffer, x0: number, y0: number, x1: number, y1: number, color: string, width = 2): void {
  for (let k = 0; k < width; k++) pb.line(x0, y0 + k, x1, y1 + k, rgba(color));
}

function leaves(pb: PixelBuffer, x: number, y: number, dark: string, mid: string, light: string, radius = 4): void {
  pb.disc(x, y + 1, radius, rgba(dark));
  pb.disc(x - 1, y, Math.max(1, radius - 1), rgba(mid));
  pb.set(x - 2, y - 2, rgba(light));
}

function triangle(pb: PixelBuffer, x: number, y: number, side: 1 | -1, color: string): void {
  for (let row = 0; row < 7; row++) pb.rect(side > 0 ? x : x - row - 1, y + row, row + 1, 1, rgba(color));
}

function colors(pal: Palette) {
  const stone = landmarkSwatch(pal, 'stone');
  const wall = landmarkSwatch(pal, 'wall');
  const wood = landmarkSwatch(pal, 'dock');
  const cloth = landmarkSwatch(pal, 'cloth');
  const carpet = landmarkSwatch(pal, 'carpet');
  const foliage = pal.foliage;
  const flower = pal.flowers[pal.flowers.length - 1] ?? cloth[2];
  const metal: Swatch = ['#8295a3', '#3d4c58', '#dce7ec'];
  return { stone, wall, wood, cloth, carpet, foliage, flower, metal };
}

interface Points {
  back: { x: number; y: number };
  front: { x: number; y: number };
}

function posts(orientation: ExitLandmarkOrientation): Points {
  return orientation === 'NE'
    ? { back: { x: 21, y: 51 }, front: { x: 51, y: 65 } }
    : { back: { x: 51, y: 51 }, front: { x: 21, y: 65 } };
}

function archY(back: Points['back'], front: Points['front'], x: number, rise = 12): number {
  const min = Math.min(back.x, front.x);
  const max = Math.max(back.x, front.x);
  const t = Math.max(0, Math.min(1, (x - min) / (max - min)));
  const b = back.x < front.x ? back : front;
  const f = back.x < front.x ? front : back;
  return b.y - 34 + (f.y - b.y) * t - rise * Math.sin(Math.PI * t);
}

function stoneArch(pb: PixelBuffer, p: Points, palette: Swatch, broken = false): void {
  const [mid, dark, light] = palette;
  const min = Math.min(p.back.x, p.front.x);
  const max = Math.max(p.back.x, p.front.x);
  for (let x = min; x <= max; x++) {
    if (broken && x > min + 11 && x < min + 17) continue;
    const y = Math.round(archY(p.back, p.front, x, broken ? 9 : 12));
    pb.rect(x, y, 1, broken && x % 4 === 0 ? 2 : 3, rgba(x % 5 === 0 ? dark : light));
    if (x % 6 === 2) pb.set(x, y + 2, rgba(mid));
  }
}

/**
 * Final code-authored exit art. Back and front are separately depth sorted around the same open
 * centre; nothing is drawn at foot height in the passage itself.
 */
export function drawExitLandmark(pal: Palette, variant: number): PixelBuffer {
  const { style, orientation, part } = exitLandmarkVariantInfo(variant);
  const pb = new PixelBuffer(EXIT_LANDMARK_FRAME.w, EXIT_LANDMARK_FRAME.h);
  const p = posts(orientation);
  const c = colors(pal);
  const here = part === 'back' ? p.back : p.front;
  const ink = mixHex(c.wall[1], '#000000', 0.62);

  if (style === 'park') {
    isoPost(pb, here.x, here.y, 31, 7, '#fff3d4', '#d8c99a', '#8d815f');
    leaves(pb, here.x + (orientation === 'NE' ? (part === 'back' ? -7 : 7) : (part === 'back' ? 7 : -7)), here.y - 10, c.foliage[0], c.foliage[1], c.foliage[2], 6);
    // Painted iron over the open passage, a warm lamp on the front post.
    if (part === 'front') {
      const blue = '#4f87b8';
      thickLine(pb, p.back.x, p.back.y - 28, p.front.x, p.front.y - 28, blue, 2);
      for (let k = 1; k < 5; k++) {
        const t = k / 5;
        const x = Math.round(p.back.x + (p.front.x - p.back.x) * t);
        const y = Math.round(p.back.y - 28 + (p.front.y - p.back.y) * t);
        pb.line(x, y, x, y + 8, rgba(blue));
      }
      pb.disc(here.x, here.y - 37, 3, rgba('#ffd85a'));
      pb.set(here.x - 1, here.y - 38, rgba('#fff4b0'));
    }
    return outline(pb, '#24343a');
  }

  if (style === 'ivy') {
    isoPost(pb, here.x, here.y, 32, 7, c.stone[2], c.stone[0], c.stone[1]);
    for (let y = 0; y < 25; y += 4) leaves(pb, here.x + (y % 8 ? 3 : -3), here.y - y - 2, c.foliage[0], c.foliage[1], c.foliage[2], 2);
    if (part === 'front') {
      stoneArch(pb, p, c.stone);
      const min = Math.min(p.back.x, p.front.x);
      const max = Math.max(p.back.x, p.front.x);
      for (let x = min; x <= max; x += 4) {
        const y = Math.round(archY(p.back, p.front, x)) - 1;
        leaves(pb, x, y, c.foliage[0], c.foliage[1], c.foliage[2], 2);
        if (x % 8 === 0) pb.set(x, y - 2, rgba(c.flower));
      }
    }
    return outline(pb, mixHex(c.foliage[0], '#000000', 0.55));
  }

  if (style === 'gangplank') {
    isoPost(pb, here.x, here.y, 27, 6, c.wood[2], c.wood[0], c.wood[1]);
    pb.disc(here.x, here.y - 28, 4, rgba(c.wood[1]));
    pb.disc(here.x - 1, here.y - 29, 2, rgba(c.wood[2]));
    if (part === 'front') {
      thickLine(pb, p.back.x, p.back.y - 25, p.front.x, p.front.y - 25, c.wood[1], 1);
      thickLine(pb, p.back.x, p.back.y - 22, p.front.x, p.front.y - 22, c.wood[2], 1);
      triangle(pb, here.x + (orientation === 'NE' ? -2 : 2), here.y - 35, orientation === 'NE' ? 1 : -1, '#d85a42');
    } else {
      // Short planks on the ground through the passage: on the back piece, so they are drawn under
      // whoever stands in it, never over his feet.
      for (let k = 0; k < 4; k++) pb.line(27 + k * 5, 58 + Math.abs(1 - k), 30 + k * 5, 60 + Math.abs(1 - k), rgba(c.wood[k % 2 ? 0 : 2]));
    }
    return outline(pb, mixHex(c.wood[1], '#000000', 0.55));
  }

  if (style === 'camp') {
    // Spears and standards: deliberately no masonry at the landward camp.
    pb.line(here.x, here.y, here.x, here.y - 40, rgba('#55351f'));
    pb.set(here.x, here.y - 43, rgba(c.metal[2]));
    pb.line(here.x - 1, here.y - 42, here.x, here.y - 45, rgba(c.metal[1]));
    triangle(pb, here.x + (orientation === 'NE' ? 1 : -1), here.y - 38, orientation === 'NE' ? 1 : -1, part === 'front' ? c.cloth[0] : c.cloth[2]);
    pb.disc(here.x, here.y, 3, rgba(c.wood[1]));
    if (part === 'front') thickLine(pb, p.back.x, p.back.y - 18, p.front.x, p.front.y - 18, c.wood[2], 1);
    return outline(pb, '#2b2118');
  }

  if (style === 'courtyard') {
    isoPost(pb, here.x, here.y, 33, 8, c.wall[2], c.wall[0], c.wall[1]);
    for (let y = here.y - 27; y < here.y - 4; y += 7) pb.line(here.x - 3, y, here.x + 3, y + 2, rgba(mixHex(c.wall[1], '#17100d', 0.65)));
    if (part === 'front') {
      stoneArch(pb, p, c.wall, true);
      thickLine(pb, Math.min(p.back.x, p.front.x) + 6, 26, Math.max(p.back.x, p.front.x) - 4, 33, '#34201a', 2);
    } else {
      // A fallen block beside the front post, on the ground: drawn under whoever passes.
      pb.disc(p.front.x + (orientation === 'NE' ? -8 : 8), p.front.y - 2, 3, rgba(c.wall[1]));
    }
    return outline(pb, '#2d1b18');
  }

  if (style === 'palace') {
    isoPost(pb, here.x, here.y, 35, 9, '#fff4da', c.stone[0], c.stone[1]);
    pb.rect(here.x - 5, here.y - 37, 10, 3, rgba('#e5b847'));
    pb.rect(here.x - 4, here.y - 30, 2, 24, rgba('#d7b85c'));
    if (part === 'front') {
      stoneArch(pb, p, ['#f1dba3', '#956423', '#fff4d8']);
      const min = Math.min(p.back.x, p.front.x);
      const max = Math.max(p.back.x, p.front.x);
      thickLine(pb, min + 1, 25, max - 1, 39, '#315db0', 2);
      // Curtains stay at the sides: the centre is visibly open.
      pb.rect(min + 3, 30, 5, 15, rgba(c.carpet[0]));
      pb.rect(max - 7, 42, 5, 13, rgba(c.carpet[1]));
    }
    return outline(pb, '#3a2948');
  }

  if (style === 'breach') {
    const h = part === 'back' ? 23 : 29;
    isoPost(pb, here.x, here.y, h, 10, c.wall[2], c.wall[0], c.wall[1]);
    // Broken crown and rubble are kept to either side of the open centre.
    pb.rect(here.x - 5, here.y - h - 4, 4, 5, rgba(c.wall[0]));
    pb.rect(here.x + 1, here.y - h - 1, 5, 3, rgba(c.wall[2]));
    for (let k = 0; k < 4; k++) pb.disc(here.x + (k - 2) * 3, here.y + (k % 2), 2 + (k % 2), rgba(k % 2 ? c.wall[1] : c.wall[0]));
    if (part === 'front') {
      const min = Math.min(p.back.x, p.front.x);
      thickLine(pb, min + 3, 30, min + 13, 35, '#2c1b15', 2);
      thickLine(pb, min + 19, 38, min + 28, 43, '#2c1b15', 2);
    }
    return outline(pb, '#281812');
  }

  // Shattered: pieces of the dream's stone, hedge, cloth and the study's chair leg.
  isoPost(pb, here.x, here.y, part === 'back' ? 25 : 34, 7, c.stone[2], c.stone[0], c.stone[1]);
  pb.rect(here.x + (orientation === 'NE' ? -8 : 5), here.y - 23, 4, 16, rgba(c.wood[0]));
  leaves(pb, here.x + (orientation === 'NE' ? 6 : -6), here.y - 14, c.foliage[0], c.foliage[1], c.foliage[2], 4);
  if (part === 'front') {
    const min = Math.min(p.back.x, p.front.x);
    thickLine(pb, min + 2, 29, min + 13, 22, c.carpet[0], 2);
    thickLine(pb, min + 19, 20, min + 29, 33, '#58c0c0', 2);
    for (let k = 0; k < 7; k++) pb.set(min + 4 + k * 4, 17 + (k % 3) * 5, rgba(k % 2 ? c.flower : '#7b54c0'));
  }
  return outline(pb, ink);
}
