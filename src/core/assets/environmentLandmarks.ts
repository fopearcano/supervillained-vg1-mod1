import type { Palette, Swatch } from '../../systems/world/level';
import { mixHex, rgba } from '../util/color';
import { PixelBuffer } from './pixelBuffer';

/** Semantic walk-through thresholds. They are scenery only: never map props or collision. */
export const EXIT_LANDMARK_STYLES = ['park', 'ivy', 'gangplank', 'camp', 'courtyard', 'palace', 'breach', 'shattered', 'storehouse', 'brokenGate'] as const;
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
  return pal[key] ?? DEFAULTS[key];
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

/**
 * The frame a delivered drawing of a threshold piece has in a bank's `landmarks` supplement
 * (core/assets/environment.ts; the art brief's key: docs/art-brief/): `exit_<style>_<NE|NW>_<back|front>`.
 */
export function exitLandmarkFrameName(variant: number): string {
  const { style, orientation, part } = exitLandmarkVariantInfo(variant);
  return `exit_${style}_${orientation}_${part}`;
}

/** Every frame name a landmarks supplement may list, in variant order. */
export const EXIT_LANDMARK_FRAME_NAMES: readonly string[] = Array.from({ length: EXIT_LANDMARK_VARIANTS }, (_, v) => exitLandmarkFrameName(v));

/** A delivered piece: its drawing and the frame it was cut from. */
export interface DeliveredLandmark {
  readonly w: number;
  readonly h: number;
  readonly anchorX: number;
  readonly anchorY: number;
  readonly image: PixelBuffer;
}

/**
 * A threshold piece's picture: the bank's delivered drawing when its `landmarks` supplement lists
 * the piece at the threshold's exact frame (EXIT_LANDMARK_FRAME), else the drawing in code. Only
 * the picture changes: the piece stays scenery, never a map prop, so it blocks nothing.
 */
export function exitLandmarkArt(pal: Palette, variant: number, delivered: ReadonlyMap<string, DeliveredLandmark>): PixelBuffer {
  const frame = delivered.get(exitLandmarkFrameName(variant));
  const { w, h, anchorX, anchorY } = EXIT_LANDMARK_FRAME;
  if (frame && frame.w === w && frame.h === h && frame.anchorX === anchorX && frame.anchorY === anchorY && frame.image.w === w && frame.image.h === h) return frame.image;
  return drawExitLandmark(pal, variant);
}

function outline(pb: PixelBuffer, color: string): PixelBuffer {
  pb.outline(rgba(color), true);
  return pb;
}

interface Point { x: number; y: number }

const INK = '#211b2b';
const BRASS: Swatch = ['#d29a42', '#8e552b', '#ffe8a6'];
const IRON: Swatch = ['#57818c', '#2a4958', '#9bced1'];
const VERDIGRIS: Swatch = ['#318d8f', '#224a5e', '#81e2d0'];

/** Dark ink joints, staggered blocks and a warm-lit face at the native pixel grid. */
function pier(pb: PixelBuffer, { x, y }: Point, height: number, width: number, swatch: Swatch, capped = true): void {
  const [stone, shade, light] = swatch;
  const left = x - Math.floor(width / 2);
  const top = y - height;
  const edge = x + Math.floor(width / 5);
  pb.rect(left, top, width, height + 1, rgba(stone));
  pb.rect(edge, top, left + width - edge, height + 1, rgba(shade));
  pb.rect(left, top, 2, height, rgba(light));
  for (let row = top + 5, course = 0; row < y - 3; row += 6, course++) {
    pb.line(left, row, edge, row + 1, rgba(mixHex(shade, INK, 0.18)));
    pb.line(edge, row + 1, left + width - 1, row - 1, rgba(mixHex(shade, INK, 0.38)));
    pb.set(left + (course % 2 ? 2 : 4), row - 2, rgba(shade));
    pb.line(left + 1, row + 1, left + 3, row + 1, rgba(light));
  }
  pb.rect(left - 1, y - 3, width + 2, 3, rgba(shade));
  pb.line(left - 1, y - 4, edge, y - 4, rgba(light));
  if (capped) {
    pb.rect(left - 1, top - 1, width + 2, 3, rgba(shade));
    pb.line(left, top - 2, left + width, top - 2, rgba(light));
    pb.line(left, top - 1, edge, top - 1, rgba(light));
  }
}

function timber(pb: PixelBuffer, { x, y }: Point, height: number, width: number, swatch: Swatch): void {
  const [wood, shade, light] = swatch;
  const left = x - Math.floor(width / 2);
  const top = y - height;
  pb.rect(left, top, width, height + 1, rgba(wood));
  pb.line(left, top, left, y - 2, rgba(light));
  pb.line(left + width - 1, top + 1, left + width - 1, y, rgba(shade));
  for (let row = top + 5, n = 0; row < y - 2; row += 6, n++) {
    const grain = left + 1 + n % (width - 2);
    pb.line(grain, row, grain, row + 2, rgba(n % 2 ? shade : light));
  }
  pb.rect(left - 1, y - 3, width + 2, 2, rgba(shade));
  pb.line(left, top, left + width - 1, top, rgba(light));
}

function beam(pb: PixelBuffer, a: Point, b: Point, drop: number, height: number, [base, dark, light]: Swatch): void {
  for (let i = 0; i < height; i++) {
    const color = i === 0 ? light : i === height - 1 ? dark : base;
    pb.line(a.x, a.y - drop + i, b.x, b.y - drop + i, rgba(color));
  }
}

function sprig(pb: PixelBuffer, x: number, y: number, [dark, mid, light]: Swatch, radius = 3): void {
  pb.disc(x, y + 1, radius + 1, rgba(dark));
  pb.disc(x - radius / 2, y - 1, radius, rgba(mid));
  pb.disc(x + radius / 2, y - 1, Math.max(1, radius - 1), rgba(mid));
  pb.line(x - 2, y - 2, x - 1, y - 3, rgba(light));
  pb.set(x + 1, y - 1, rgba(light));
}

function lantern(pb: PixelBuffer, { x, y }: Point, height: number): void {
  const top = y - height;
  pb.rect(x - 2, top + 1, 5, 6, rgba(BRASS[1]));
  pb.rect(x - 1, top + 2, 3, 4, rgba('#f5bb54'));
  pb.rect(x - 1, top + 2, 2, 2, rgba(BRASS[2]));
  pb.line(x - 3, top + 1, x + 3, top + 1, rgba(IRON[1]));
  pb.disc(x + 0.5, top, 2, rgba(IRON[0]));
  pb.set(x, top - 2, rgba(BRASS[2]));
  pb.line(x - 2, top + 7, x + 2, top + 7, rgba(IRON[1]));
}

function plaque(pb: PixelBuffer, x: number, y: number, enamel: Swatch): void {
  pb.rect(x - 5, y - 2, 11, 5, rgba(BRASS[1]));
  pb.rect(x - 4, y - 3, 9, 7, rgba(BRASS[1]));
  pb.line(x - 4, y - 2, x + 3, y - 2, rgba(BRASS[2]));
  pb.rect(x - 4, y - 1, 9, 4, rgba(enamel[1]));
  pb.line(x - 2, y + 1, x + 2, y + 1, rgba(enamel[0]));
  pb.set(x - 2, y, rgba(enamel[2]));
  pb.set(x, y, rgba(enamel[2]));
  pb.set(x + 2, y, rgba(enamel[2]));
}

function ropeLashing(pb: PixelBuffer, x: number, y: number, side: number): void {
  for (let wrap = 0; wrap < 3; wrap++) {
    pb.line(x - 3, y + wrap * 2, x + 3, y + 1 + wrap * 2, rgba('#674b32'));
    pb.line(x - 2, y + wrap * 2, x + 1, y + wrap * 2, rgba('#d3aa70'));
  }
  pb.line(x + side * 2, y + 5, x + side * 5, y + 8, rgba('#aa805d'));
}

function pennant(pb: PixelBuffer, { x, y }: Point, height: number, direction: number, [base, dark, light]: Swatch): void {
  const top = y - height;
  for (let dx = 1; dx <= 9; dx++) {
    const column = x + direction * dx;
    const ripple = Math.floor(dx / 4);
    const length = 9 - Math.floor(dx / 2);
    pb.rect(column, top - ripple, 1, length + 1, rgba(dark));
    pb.rect(column, top + 1 - ripple, 1, length - 1, rgba(base));
    pb.set(column, top + 1 - ripple, rgba(light));
    if (dx === 3 || dx === 4) pb.set(column, top + 4, rgba(BRASS[2]));
  }
}

function colors(pal: Palette) {
  const stone = landmarkSwatch(pal, 'stone');
  const wall = landmarkSwatch(pal, 'wall');
  const wood = landmarkSwatch(pal, 'dock');
  const cloth = landmarkSwatch(pal, 'cloth');
  const carpet = landmarkSwatch(pal, 'carpet');
  const foliage = pal.foliage;
  const flower = pal.flowers[pal.flowers.length - 1] ?? cloth[2];
  return { stone, wall, wood, cloth, carpet, foliage, flower };
}

interface Points { back: Point; front: Point }

function posts(orientation: ExitLandmarkOrientation): Points {
  return orientation === 'NE'
    ? { back: { x: 18, y: 51 }, front: { x: 54, y: 65 } }
    : { back: { x: 54, y: 51 }, front: { x: 18, y: 65 } };
}

function archY({ back, front }: Points, x: number, height: number, rise: number): number {
  const t = (x - back.x) / (front.x - back.x);
  return Math.round(back.y - height + (front.y - back.y) * t - rise * Math.sin(Math.PI * t));
}

function arch(pb: PixelBuffer, p: Points, [base, shade, light]: Swatch, height: number, rise: number, width: number, broken = false): void {
  const min = Math.min(p.back.x, p.front.x);
  const max = Math.max(p.back.x, p.front.x);
  for (let x = min; x <= max; x++) {
    const step = x - min;
    if (broken && step > 11 && step < 29) continue;
    const y = archY(p, x, height, rise);
    pb.rect(x, y + 1, 1, width - 1, rgba(step % 5 === 0 ? shade : base));
    pb.set(x, y, rgba(light));
    pb.set(x, y + width, rgba(shade));
    if (step % 5 === 2 && width > 4) pb.set(x, y + 2, rgba(light));
  }
}

/** Native frames in the live Color Ink palette; foreground foot space remains open. */
export function drawExitLandmark(pal: Palette, variant: number): PixelBuffer {
  const { style, orientation, part } = exitLandmarkVariantInfo(variant);
  const pb = new PixelBuffer(EXIT_LANDMARK_FRAME.w, EXIT_LANDMARK_FRAME.h);
  const p = posts(orientation);
  const c = colors(pal);
  const front = part === 'front';
  const here = front ? p.front : p.back;
  const side = here.x < EXIT_LANDMARK_FRAME.anchorX ? -1 : 1;

  switch (style) {
    case 'park': {
      pier(pb, here, 30, 8, c.stone);
      if (front) {
        arch(pb, p, VERDIGRIS, 28, 8, 3);
        for (let t = 0.125; t < 1; t += 0.125) {
          const x = Math.round(p.back.x + (p.front.x - p.back.x) * t);
          const y = archY(p, x, 28, 8);
          pb.line(x, y + 1, x, y + 6, rgba(VERDIGRIS[1]));
          pb.set(x, y + 3, rgba(VERDIGRIS[2]));
          pb.set(x + (x < 36 ? -1 : 1), y + 6, rgba(VERDIGRIS[0]));
        }
        plaque(pb, 36, archY(p, 36, 28, 8) + 2, VERDIGRIS);
      }
      lantern(pb, here, 40);
      sprig(pb, here.x + side * 7, here.y - 7, c.foliage, 6);
      sprig(pb, here.x + side * 5, here.y - 3, c.foliage);
      pb.set(here.x + side * 8, here.y - 11, rgba(c.flower));
      pb.set(here.x + side * 4, here.y - 5, rgba(c.flower));
      break;
    }
    case 'ivy': {
      pier(pb, here, 32, 9, c.stone);
      for (let y = here.y - 26; y <= here.y - 3; y += 5) {
        const x = here.x + side * (y % 2 ? 3 : 5);
        sprig(pb, x, y, c.foliage, 2);
        if (y % 3 === 0) pb.set(x - 1, y - 1, rgba(c.flower));
      }
      if (front) {
        arch(pb, p, c.stone, 31, 11, 6);
        for (let x = 20; x < 53; x += 5) {
          const y = archY(p, x, 31, 11);
          sprig(pb, x, y - 1, c.foliage, 2);
          if (x % 2 === 0) pb.set(x - 1, y - 3, rgba(c.flower));
          if (x % 3 === 0) pb.line(x, y + 2, x - 1, y + 6, rgba(c.foliage[0]));
        }
        const crown = archY(p, 36, 31, 11);
        pb.line(34, crown + 3, 36, crown + 6, rgba(c.stone[1]));
        pb.line(37, crown + 3, 36, crown + 6, rgba(c.stone[2]));
      }
      break;
    }
    case 'gangplank': {
      timber(pb, here, 29, 7, c.wood);
      ropeLashing(pb, here.x, here.y - 13, side);
      pb.disc(here.x, here.y - 29, 4, rgba(c.wood[1]));
      pb.disc(here.x - 1, here.y - 30, 2, rgba(c.wood[2]));
      pennant(pb, here, 28, side, c.cloth);
      if (front) {
        arch(pb, p, ['#ab7445', '#684531', '#efd39a'], 26, -4, 2);
      } else {
        // Threshold boards sit on the back piece so feet can cover them.
        for (let k = 0; k < 4; k++) {
          const x = 23 + k * 7;
          const y = Math.round(56 + (orientation === 'NE' ? k : 3 - k) * 2.5);
          pb.line(x, y, x + 5, y + 2, rgba(c.wood[2]));
          pb.line(x, y + 1, x + 5, y + 3, rgba(c.wood[1]));
        }
      }
      break;
    }
    case 'camp': {
      timber(pb, here, 39, 3, c.wood);
      pb.line(here.x, here.y - 43, here.x, here.y - 38, rgba(IRON[1]));
      pb.line(here.x, here.y - 44, here.x + side, here.y - 41, rgba(IRON[2]));
      pennant(pb, here, 36, side, c.cloth);
      pb.disc(here.x, here.y, 3, rgba(c.wood[1]));
      lantern(pb, { x: here.x + side * 4, y: here.y }, 22);
      if (front) {
        arch(pb, p, c.wood, 31, -3, 2);
        const y = archY(p, 36, 31, -3) + 1;
        pb.rect(32, y, 9, 9, rgba(c.cloth[1]));
        pb.rect(33, y + 1, 7, 7, rgba(c.cloth[0]));
        pb.line(34, y + 2, 38, y + 6, rgba(BRASS[2]));
        pb.line(38, y + 2, 34, y + 6, rgba(BRASS[2]));
      }
      break;
    }
    case 'courtyard': {
      const soot: Swatch = [mixHex(c.wall[0], INK, 0.22), mixHex(c.wall[1], INK, 0.4), c.wall[2]];
      pier(pb, here, 33, 11, soot, false);
      pb.line(here.x - 2, here.y - 31, here.x + 2, here.y - 25, rgba(INK));
      pb.line(here.x + 2, here.y - 25, here.x, here.y - 20, rgba(INK));
      if (front) {
        arch(pb, p, soot, 32, 10, 5, true);
      } else {
        pb.disc(p.front.x - side * 7, p.front.y - 2, 4, rgba(soot[1]));
        pb.line(p.front.x - side * 8, p.front.y - 4, p.front.x - side * 5, p.front.y - 3, rgba(soot[2]));
      }
      const tileX = here.x + side * 2;
      pb.rect(tileX - 2, here.y - 17, 5, 6, rgba(IRON[1]));
      pb.rect(tileX - 1, here.y - 16, 3, 4, rgba(VERDIGRIS[0]));
      pb.set(tileX, here.y - 15, rgba(VERDIGRIS[2]));
      break;
    }
    case 'palace': {
      pier(pb, here, 38, 11, c.stone);
      pb.rect(here.x - 4, here.y - 31, 2, 21, rgba(BRASS[0]));
      pb.rect(here.x - 5, here.y - 38, 11, 2, rgba(BRASS[2]));
      pb.rect(here.x - 4, here.y - 9, 9, 2, rgba(BRASS[1]));
      pb.rect(here.x + side * 5 - 2, here.y - 29, 5, 14, rgba(c.carpet[0]));
      pb.line(here.x + side * 5 - 2, here.y - 16, here.x + side * 5 + 2, here.y - 16, rgba(BRASS[0]));
      lantern(pb, { x: here.x + side * 6, y: here.y }, 24);
      if (front) {
        arch(pb, p, c.stone, 37, 10, 8);
        arch(pb, p, BRASS, 37, 10, 2);
        for (let x = 22; x < 53; x += 4) {
          const y = archY(p, x, 37, 10) + 4;
          pb.set(x, y, rgba('#4c709e'));
          pb.set(x - 1, y + 1, rgba(IRON[1]));
        }
        const lion = archY(p, 36, 37, 10) + 4;
        pb.disc(36, lion, 5, rgba(BRASS[1]));
        pb.disc(36, lion - 1, 4, rgba(BRASS[0]));
        pb.rect(33, lion - 1, 2, 1, rgba(BRASS[2]));
        pb.rect(37, lion - 1, 2, 1, rgba(BRASS[2]));
        pb.rect(35, lion + 1, 3, 2, rgba(INK));
      }
      break;
    }
    case 'breach': {
      const height = front ? 30 : 23;
      pier(pb, here, height, 12, c.wall, false);
      pb.rect(here.x - 5, here.y - height - 4, 4, 5, rgba(c.wall[0]));
      pb.rect(here.x + 2, here.y - height - 2, 4, 3, rgba(c.wall[2]));
      pb.line(here.x - 2, here.y - height + 5, here.x + 3, here.y - height + 12, rgba(INK));
      for (let k = 1; k <= 3; k++) {
        const x = here.x + side * (3 + k * 3);
        const y = here.y - k % 2;
        pb.disc(x, y, 2 + k % 2, rgba(c.wall[1]));
        pb.line(x - 1, y - 1, x + 1, y - 1, rgba(c.wall[2]));
      }
      pb.line(here.x - side * 2, here.y - 15, here.x + side * 2, here.y - 17, rgba(c.stone[2]));
      if (front) pb.line(here.x + side * 4, here.y - 16, here.x + side * 8, here.y - 20, rgba(IRON[0]));
      break;
    }
    case 'shattered': {
      pier(pb, here, front ? 33 : 25, 9, c.stone, false);
      timber(pb, { x: here.x + side * 7, y: here.y - 1 }, 24, 4, c.wood);
      sprig(pb, here.x + side * 5, here.y - 12, c.foliage, 4);
      for (let k = 0; k < 6; k++) {
        const x = here.x - side * (2 + k * 2);
        const y = here.y - 30 - k * 2 + (k % 3) * 4;
        const color = [c.carpet[0], '#66bfc4', c.stone[2]][k % 3]!;
        pb.disc(x, y, 3 - k % 2, rgba(color));
        pb.set(x - 1, y - 1, rgba(k % 2 ? c.flower : c.stone[2]));
      }
      pb.line(here.x + side * 5, here.y - 12, here.x + side * 8, here.y - 15, rgba(c.wood[2]));
      pb.set(here.x + side * 8, here.y - 16, rgba(BRASS[2]));
      break;
    }
    case 'storehouse': {
      pier(pb, here, 28, 10, c.wall);
      timber(pb, { x: here.x + side * 4, y: here.y - 1 }, 29, 5, c.wood);
      lantern(pb, { x: here.x + side * 6, y: here.y }, 23);
      if (front) {
        beam(pb, p.back, p.front, 29, 8, c.wood);
        beam(pb, p.back, p.front, 33, 4, c.wall);
        for (let t = 0.125; t < 1; t += 0.125) {
          const x = Math.round(p.back.x + (p.front.x - p.back.x) * t);
          const y = Math.round(p.back.y + (p.front.y - p.back.y) * t - 27);
          pb.set(x, y, rgba(BRASS[0]));
        }
        plaque(pb, 36, 29, c.wood);
      }
      break;
    }
    case 'brokenGate': {
      pier(pb, here, 36, 11, c.wall, false);
      pb.line(here.x - 2, here.y - 34, here.x + 3, here.y - 26, rgba(INK));
      pb.line(here.x + 3, here.y - 26, here.x + 1, here.y - 21, rgba(INK));
      const lostLeaf = { x: here.x + 7 * side, y: here.y + (front ? -1 : 1) };
      for (let board = -2; board <= 2; board++) {
        const x = lostLeaf.x + board * 2;
        pb.line(x - side * 6, lostLeaf.y, x, lostLeaf.y - 23 + Math.abs(board * 2), rgba(board % 2 ? c.wood[2] : c.wood[0]));
      }
      pb.line(lostLeaf.x - 6, lostLeaf.y - 10, lostLeaf.x + 3, lostLeaf.y - 13, rgba(IRON[1]));
      pb.set(lostLeaf.x, lostLeaf.y - 12, rgba(IRON[2]));
      if (front) arch(pb, p, c.wall, 35, 10, 6, true);
      break;
    }
  }
  return outline(pb, INK);
}

/** A solid map gate, painted in the same materials as the adjacent city wall. */
export function drawCityGate(pal: Palette): PixelBuffer {
  const pb = new PixelBuffer(64, 66);
  const c = colors(pal);
  const [stone, shade, light] = c.wall;
  const [wood, woodShade, woodLight] = c.wood;
  const a = { x: 13, y: 58 };
  const b = { x: 51, y: 60 };
  pb.rect(13, 16, 39, 44, rgba(stone));
  for (let y = 19; y < 57; y += 6) {
    pb.line(14, y, 50, y + 2, rgba(shade));
    pb.line(14, y + 1, 50, y + 3, rgba(light));
  }
  for (let y = 27; y < 61; y++) {
    const offset = Math.max(0, 37 - y);
    const span = Math.floor(Math.sqrt(121 - offset * offset));
    for (let x = 32 - span; x <= 32 + span; x++) {
      const border = Math.abs(x - 32) >= span - 1 || y < 29;
      const board = x % 4 === 0 ? woodShade : wood;
      pb.set(x, y, rgba(border ? INK : board));
      if (y === 46 || y === 54) pb.set(x, y, rgba(border ? INK : IRON[1]));
      if (x % 8 === 5 && y > 32 && y % 5 === 0) pb.set(x, y, rgba(woodLight));
    }
  }
  pb.line(32, 37, 32, 59, rgba(INK));
  pb.rect(29, 48, 2, 2, rgba(BRASS[0]));
  pb.rect(34, 48, 2, 2, rgba(BRASS[2]));
  const portal = { back: { x: 19, y: 59 }, front: { x: 45, y: 59 } };
  arch(pb, portal, c.wall, 22, 12, 4);
  for (const [n, post] of [a, b].entries()) {
    pier(pb, post, 46, 14, c.wall);
    for (let x = post.x - 6; x <= post.x + 6; x += 5) {
      pb.rect(x, post.y - 53, 4, 7, rgba(stone));
      pb.line(x, post.y - 54, x + 3, post.y - 54, rgba(light));
    }
    pb.rect(post.x - 1, post.y - 39, 3, 10, rgba(INK));
    pb.line(post.x + 1, post.y - 30, post.x + 2, post.y - 30, rgba(light));
    pennant(pb, { x: post.x, y: post.y - 20 }, 8, n === 0 ? 1 : -1, c.cloth);
    lantern(pb, { x: post.x + (n === 0 ? 7 : -7), y: post.y }, 15);
  }
  plaque(pb, 32, 20, c.cloth);
  return outline(pb, INK);
}

/** The neighborhood wicket still shows the bars used by Santina's ball puzzle. */
export function drawGardenWicket(pal: Palette): PixelBuffer {
  const pb = new PixelBuffer(30, 24);
  const { stone, foliage } = colors(pal);
  const a = { x: 4, y: 20 };
  const b = { x: 25, y: 22 };
  beam(pb, a, b, 13, 2, VERDIGRIS);
  beam(pb, a, b, 4, 2, VERDIGRIS);
  for (const x of [8, 12, 17, 21]) {
    const y = Math.round(a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x));
    pb.line(x, y - 13, x, y - 3, rgba(VERDIGRIS[0]));
    pb.set(x, y - 13, rgba(VERDIGRIS[2]));
  }
  for (const post of [a, b]) {
    pier(pb, post, 16, 4, stone);
    pb.set(post.x, post.y - 18, rgba(BRASS[0]));
    pb.set(post.x, post.y - 19, rgba(BRASS[2]));
  }
  pb.set(17, 12, rgba(BRASS[2]));
  sprig(pb, 3, 17, foliage, 1);
  sprig(pb, 26, 19, foliage, 1);
  return outline(pb, INK);
}
