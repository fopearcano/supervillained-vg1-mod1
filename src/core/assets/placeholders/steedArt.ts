import { PixelBuffer } from '../pixelBuffer';
import { mixHex, rgba } from '../../util/color';

/**
 * The war horses of 7.3 (entities/steed.ts), seen from the side, facing right (mirrored for the
 * left): "nor was there a horse that was not covered with emblazoned trappings or with silken cloth
 * over all its other housings" (Clari 47). A housing to the knees, a saddle with a high cantle for
 * the rider, a head, a tail and four legs that canter. Variant = scheme * STEED_FRAMES + frame:
 * frame 0 stands, frames 1..4 are the stride.
 */
export const STEED_FRAMES = 5;

/** Who rides it (the housing's colours: cloth, border, charge) and the coat. */
export const STEED_SCHEMES = [
  // Zampanò: white, a red cross, on a grey.
  { cloth: '#f0eee6', border: '#c02828', charge: '#c02828', coat: '#b8b8c0', mane: '#e8e8ec', cross: true },
  // Pierre (Sbrimbrulòn): green and gold, on Pierre's tall chestnut (the horse of 4.2).
  { cloth: '#2a7a4a', border: '#e8c040', charge: '#e8c040', coat: '#a0582c', mane: '#5a2a10', cross: false },
  // Saint-Pol: red and gold, on a bay.
  { cloth: '#b02828', border: '#e8c040', charge: '#e8c040', coat: '#8a4a24', mane: '#1a1410', cross: false },
  // Flanders: gold and black, on a black horse.
  { cloth: '#e8c040', border: '#1a1410', charge: '#1a1410', coat: '#2a2420', mane: '#0e0c0a', cross: false },
  // The emperor's men: purple and gold, on a white horse.
  { cloth: '#6e1a8a', border: '#e8c040', charge: '#e8c040', coat: '#e8e4dc', mane: '#c8c4bc', cross: false },
] as const;

export type SteedScheme = 'zampano' | 'pierre' | 'stpol' | 'flanders' | 'greek';
export const STEED_SCHEME_INDEX: Record<SteedScheme, number> = { zampano: 0, pierre: 1, stpol: 2, flanders: 3, greek: 4 };

export const STEED_W = 48;
export const STEED_H = 40;
/** The feet's middle: the sprite's anchor. */
export const STEED_ANCHOR = { x: 24, y: 38 } as const;
/** Where the rider's feet go, from the anchor (px; up is negative): on the saddle. */
export const STEED_SADDLE = { x: -1, y: -21 } as const;

/**
 * Where each foot is, per frame, as (swing px, lift px) for the near hind, far hind, near fore and
 * far fore legs: a canter in four beats. Frame 0 stands square.
 */
const STRIDE: readonly (readonly number[])[] = [
  [0, 0, 0, 0, 0, 0, 0, 0],
  [-4, 0, -2, 1, 4, 2, 2, 0],
  [-1, 2, -4, 0, 1, 0, 4, 2],
  [3, 2, 1, 0, -3, 0, -1, 1],
  [1, 0, 3, 2, -1, 2, -3, 0],
];

export function drawSteed(variant: number): PixelBuffer {
  const scheme = STEED_SCHEMES[Math.floor(variant / STEED_FRAMES) % STEED_SCHEMES.length]!;
  const frame = variant % STEED_FRAMES;
  const s = STRIDE[frame]!;
  // The body rises a pixel on the stride's two pushes.
  const bob = frame === 1 || frame === 3 ? -1 : 0;
  const pb = new PixelBuffer(STEED_W, STEED_H);
  const coat = rgba(scheme.coat);
  const coatDark = rgba(mixHex(scheme.coat, '#000000', 0.35));
  const mane = rgba(scheme.mane);
  const hoof = rgba('#2a2a2a');
  const cloth = rgba(scheme.cloth);
  const clothDark = rgba(mixHex(scheme.cloth, '#000000', 0.25));
  const border = rgba(scheme.border);
  const charge = rgba(scheme.charge);
  const leather = rgba('#5a3418');

  /** A leg from the housing's hem to the ground: 2 px wide, the foot `dx` off the knee, lifted `lift`. */
  const leg = (x0: number, dx: number, lift: number, far: boolean) => {
    const top = 28 + bob;
    const bottom = 37 - lift;
    const c = far ? coatDark : coat;
    for (let y = top; y <= bottom; y++) {
      const t = (y - top) / Math.max(1, bottom - top);
      pb.rect(x0 + Math.round(t * dx), y, 2, 1, c);
    }
    pb.rect(x0 + dx, bottom, 2, 1, hoof);
  };

  // The far legs, behind everything.
  leg(15, s[2]!, s[3]!, true);
  leg(34, s[6]!, s[7]!, true);
  // The tail, flowing back (further at the canter).
  for (let k = 0; k < 9; k++) pb.rect(8 - Math.round(k * 0.5) - (frame ? 1 : 0), 17 + bob + k, 2, 1, mane);
  // Neck (thick, leaning forward) and head (long, the muzzle down and forward), the mane on the neck.
  for (let k = 0; k < 8; k++) pb.rect(33 + k, 19 + bob - Math.round(k * 1.2), 6, 3, coat);
  for (let k = 0; k < 7; k++) pb.rect(39 + k, 8 + bob + Math.round(k * 0.6), 3, 4, coat);
  pb.rect(45, 11 + bob, 2, 3, coat);
  pb.rect(46, 13 + bob, 1, 1, coatDark);
  for (let k = 0; k < 8; k++) pb.set(33 + k, 18 + bob - Math.round(k * 1.2), mane);
  pb.set(40, 6 + bob, coat);
  pb.set(41, 6 + bob, coat);
  pb.set(41, 9 + bob, rgba('#111111'));
  // Bridle and rein.
  pb.rect(43, 10 + bob, 1, 3, rgba('#3a2010'));
  pb.line(43, 12 + bob, 30, 16 + bob, rgba('#3a2010'));
  // The housing: cloth over the body to the knees, a scalloped hem, a border, a charge on the side.
  pb.ellipse(24, 21 + bob, 15, 7, cloth);
  pb.rect(10, 20 + bob, 28, 9, cloth);
  for (let x = 10; x < 38; x++) {
    const hem = 29 + bob + ((x >> 1) & 1);
    pb.set(x, hem, border);
    if (x % 6 === 0) pb.set(x, hem - 1, clothDark);
  }
  pb.rect(10, 20 + bob, 1, 9, border);
  pb.rect(37, 20 + bob, 1, 9, border);
  if (scheme.cross) {
    pb.rect(22, 19 + bob, 3, 9, charge);
    pb.rect(19, 22 + bob, 9, 3, charge);
  } else {
    // A plain charge: a lozenge.
    for (let y = -3; y <= 3; y++) for (let x = -(3 - Math.abs(y)); x <= 3 - Math.abs(y); x++) pb.set(24 + x, 23 + bob + y, charge);
  }
  // The near legs, in front of the hem.
  leg(12, s[0]!, s[1]!, false);
  leg(31, s[4]!, s[5]!, false);
  // Saddle: the cantle behind, the pommel in front; the rider sits between (STEED_SADDLE).
  pb.rect(17, 14 + bob, 2, 4, leather);
  pb.rect(27, 15 + bob, 2, 3, leather);
  pb.rect(18, 17 + bob, 10, 2, rgba('#7a4a24'));
  pb.outline(rgba('#1a1410'));
  return pb;
}
