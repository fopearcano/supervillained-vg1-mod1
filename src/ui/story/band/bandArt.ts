import { textures } from '../../../core/assets';
import { spriteName } from '../../../core/assets/manifest';
import { PixelBuffer } from '../../../core/assets/pixelBuffer';
import { rgba } from '../../../core/util/color';
import type { BandId } from '../../../systems/campaign/band';
import { Texture } from 'pixi.js';

/**
 * The One-Dog Band's close-ups for the Wonders Book (drawn in code like the placeholders, with the
 * same tiny rasterizer, in the game's palette): the six instruments and the Professor's radiator,
 * each a still drawing plus the moving parts its pad animates (the pulley's wheel turning, the
 * pestle, the chalk stub, the rings' two shakes). Made on first use and kept: only the story's
 * Book draws them, so the Green Zone test edition never builds them. The art brief asks for the
 * pulley's close-up (docs/art-brief/level3/): once delivered, its strip (SPRITES `bookPulley`,
 * 34 x 36 a frame) is drawn instead (`deliveredPulley`).
 */

const INK = '#1a1410';

function outlined(pb: PixelBuffer, color = INK): PixelBuffer {
  pb.outline(rgba(color));
  return pb;
}

/** A shaded column: light on the left, the body, dark on the right (u in -1..1 across it). */
function shade(u: number, light: number, body: number, dark: number): number {
  return u < -0.45 ? light : u > 0.5 ? dark : body;
}

/** The red sand bucket of 1.1, standing on its base, rim up, the star sticker in front. */
export function drawBucket(): PixelBuffer {
  const pb = new PixelBuffer(28, 26);
  const light = rgba('#ff7a6a');
  const red = rgba('#e2323c');
  const dark = rgba('#8c1822');
  const cx = 14;
  // The body: wide at the rim (top), narrower at the base.
  for (let y = 7; y <= 23; y++) {
    const hw = 9 - ((y - 7) * 2.6) / 16;
    for (let x = 0; x < 28; x++) {
      const u = (x + 0.5 - cx) / hw;
      if (Math.abs(u) <= 1) pb.set(x, y, shade(u, light, red, dark));
    }
  }
  // The rolled rim and the dark inside, seen a little from above.
  pb.ellipse(cx, 6.5, 10, 2.8, rgba('#ff9a8a'));
  pb.ellipse(cx, 6.3, 8.4, 1.8, rgba('#5a0e14'));
  for (let x = 6; x <= 21; x++) pb.set(x, 9, dark);
  // The star sticker.
  const star = rgba('#ffd23a');
  pb.rect(13, 12, 2, 6, star);
  pb.rect(11, 14, 6, 2, star);
  pb.set(13, 13, rgba('#fff6c0'));
  // The base.
  for (let x = 9; x <= 18; x++) pb.set(x, 23, dark);
  // The yellow handle, over the top from lug to lug.
  const handle = rgba('#ffcc22');
  pb.set(3, 7, handle);
  pb.set(24, 7, handle);
  for (let x = 4; x <= 23; x++) {
    const t = (x - 13.5) / 10;
    pb.set(x, Math.round(5.6 * t * t + 0.5), handle);
  }
  return outlined(pb);
}

/** The grooved pulley of 3.1 in its block, the rope over it; `frame` 0-3: the wheel a quarter-turn on. */
export function drawPulley(frame: number): PixelBuffer {
  const pb = new PixelBuffer(34, 36);
  const iron = rgba('#4a4a52');
  const wood = rgba('#a8763e');
  const woodDark = rgba('#6e4a24');
  const woodLight = rgba('#c8945a');
  const rope = rgba('#e0c890');
  const ropeDark = rgba('#a8905a');
  // The hook and the block's cheeks.
  pb.rect(16, 0, 2, 3, iron);
  pb.rect(9, 3, 16, 3, woodDark);
  pb.rect(9, 3, 16, 1, wood);
  pb.rect(7, 4, 2, 18, woodDark);
  pb.rect(25, 4, 2, 18, woodDark);
  // The wheel: its rim, the groove, its face and the spokes, turning.
  const cx = 17;
  const cy = 14;
  pb.disc(cx, cy, 8, wood);
  pb.disc(cx, cy, 7, woodDark);
  pb.disc(cx, cy, 6, woodLight);
  const a0 = (frame % 4) * (Math.PI / 8);
  for (let k = 0; k < 4; k++) {
    const a = a0 + (k * Math.PI) / 2;
    pb.line(cx, cy, Math.round(cx + Math.cos(a) * 5.5), Math.round(cy + Math.sin(a) * 5.5), woodDark);
  }
  pb.disc(cx, cy, 1.6, iron);
  // The rope in the groove over the top, and down both sides; one end rises as the other falls.
  for (let k = 0; k <= 16; k++) {
    const a = Math.PI + (k / 16) * Math.PI;
    pb.set(Math.round(cx + Math.cos(a) * 7), Math.round(cy + Math.sin(a) * 7), rope);
  }
  const lift = frame % 4;
  const leftEnd = 33 - lift;
  const rightEnd = 29 + lift;
  for (let y = cy; y <= leftEnd; y++) pb.set(10, y, y % 3 === 0 ? ropeDark : rope);
  for (let y = cy; y <= rightEnd; y++) pb.set(24, y, y % 3 === 0 ? ropeDark : rope);
  pb.rect(9, leftEnd - 1, 3, 2, ropeDark);
  pb.rect(23, rightEnd - 1, 3, 2, iron);
  return outlined(pb);
}

/** The silver trumpet of 4.1: a long straight tube, gold bands, the bell, a red banner under it. */
export function drawTrumpet(): PixelBuffer {
  const pb = new PixelBuffer(42, 24);
  const silver = rgba('#e8eef4');
  const mid = rgba('#b8c4d0');
  const dark = rgba('#7a8898');
  const gold = rgba('#e0b040');
  // The banner first (behind): red, a swallowtail, a gold cross.
  const red = rgba('#c02a2a');
  for (let y = 11; y <= 20; y++) for (let x = 11; x <= 24; x++) if (!(y > 17 && x > 15 && x < 20 && y - 17 > Math.min(x - 15, 20 - x) - 1)) pb.set(x, y, red);
  pb.rect(17, 12, 2, 6, gold);
  pb.rect(15, 14, 6, 2, gold);
  // The mouthpiece and the tube.
  pb.rect(1, 8, 2, 5, mid);
  pb.rect(3, 9, 26, 1, silver);
  pb.rect(3, 10, 26, 1, mid);
  pb.rect(3, 11, 26, 1, dark);
  pb.rect(10, 8, 2, 5, gold);
  pb.rect(21, 8, 2, 5, gold);
  // The bell, flaring.
  for (let x = 28; x <= 40; x++) {
    const hh = 1.5 + ((x - 28) / 12) ** 2 * 7;
    for (let y = Math.round(10 - hh); y <= Math.round(10 + hh); y++) pb.set(x, y, y < 10 - hh / 3 ? silver : y > 10 + hh / 2 ? dark : mid);
  }
  for (let y = 2; y <= 18; y++) pb.set(40, y, silver);
  return outlined(pb);
}

/** The account board of 5.5: a slate in its frame, tallies chalked on it (the stub is apart). */
export function drawBoard(): PixelBuffer {
  const pb = new PixelBuffer(44, 26);
  const slate = rgba('#2e3a36');
  pb.rect(0, 3, 44, 23, slate);
  pb.rect(0, 0, 44, 3, rgba('#8a6440'));
  pb.rect(0, 2, 44, 1, rgba('#5e4228'));
  const chalk = rgba('#e8e4d8');
  const faint = rgba('#8a9690');
  // Two gates of five, and the start of a third.
  for (const gx of [4, 15]) {
    for (let k = 0; k < 4; k++) pb.line(gx + k * 2, 7, gx + k * 2, 14, chalk);
    pb.line(gx - 1, 13, gx + 7, 8, chalk);
  }
  for (let k = 0; k < 2; k++) pb.line(26 + k * 2, 7, 26 + k * 2, 14, chalk);
  // An old sum, half wiped.
  pb.line(4, 19, 30, 19, faint);
  pb.line(4, 21, 20, 21, faint);
  return pb;
}

/** The worn stub of chalk itself, rounded at one end. */
export function drawChalkStub(): PixelBuffer {
  const pb = new PixelBuffer(8, 5);
  const white = rgba('#f4f0e6');
  const grey = rgba('#c8c4b8');
  pb.rect(1, 0, 6, 4, white);
  pb.rect(1, 3, 6, 1, grey);
  pb.set(0, 1, white);
  pb.set(0, 2, grey);
  pb.set(7, 1, grey);
  return outlined(pb, '#3a3a32');
}

/** The cook's campaign pot of 7.3: round, iron, on three legs, a crescent dent in its belly. */
export function drawPot(): PixelBuffer {
  const pb = new PixelBuffer(34, 30);
  const iron = rgba('#3a3a42');
  const light = rgba('#6a6a78');
  const cx = 16;
  pb.rect(8, 25, 2, 4, iron);
  pb.rect(15, 26, 2, 4, iron);
  pb.rect(22, 25, 2, 4, iron);
  pb.ellipse(cx, 17, 13, 9.5, iron);
  pb.ellipse(cx - 5, 14, 4, 4, light);
  pb.ellipse(cx - 6, 13, 2, 2, rgba('#8a8a98'));
  // The lugs and the rim, the inside dark.
  pb.rect(1, 10, 3, 3, iron);
  pb.rect(28, 10, 3, 3, iron);
  pb.ellipse(cx, 9, 12, 3, rgba('#50505a'));
  pb.ellipse(cx, 9, 10, 1.8, rgba('#141418'));
  // The dent, a crescent where the pestle hits.
  pb.disc(22, 19, 3.2, rgba('#9a9aa8'));
  pb.disc(21, 18.2, 2.8, rgba('#202026'));
  return outlined(pb);
}

/** The pestle, lying across (the pot's pad swings it onto the dent). */
export function drawPestle(): PixelBuffer {
  const pb = new PixelBuffer(16, 8);
  const wood = rgba('#c8945a');
  const dark = rgba('#8a6034');
  pb.line(1, 6, 10, 2, wood);
  pb.line(1, 7, 10, 3, dark);
  pb.ellipse(12.5, 2.5, 2.8, 2.2, wood);
  pb.set(13, 3, dark);
  return outlined(pb);
}

/** Aleaume's cuff in 7.7: the sleeve, and the loose mail at it; `frame` 0-1: the rings shaken. */
export function drawMail(frame: number): PixelBuffer {
  const pb = new PixelBuffer(38, 30);
  const cloth = rgba('#b8a07a');
  const clothDark = rgba('#8a7454');
  pb.rect(4, 0, 30, 8, cloth);
  for (let x = 4; x < 34; x += 4) pb.rect(x, 0, 1, 8, clothDark);
  const light = rgba('#d8dce4');
  const dark = rgba('#7a8088');
  // Rows of linked rings, each row offset from the last; shaken, the rows slip the other way.
  for (let row = 0; row < 4; row++) {
    const shift = (row % 2) * 2 + (frame === 1 ? (row % 2 ? -1 : 1) : 0);
    for (let k = 0; k < 7; k++) {
      const x = 4 + shift + k * 4.4;
      const y = 10 + row * 4.6 + (frame === 1 && k % 2 ? 1 : 0);
      for (let a = 0; a < 12; a++) {
        const t = (a / 12) * Math.PI * 2;
        pb.set(Math.round(x + Math.cos(t) * 2.4), Math.round(y + Math.sin(t) * 2.2), a < 6 ? dark : light);
      }
    }
  }
  // Grit falling out of the sleeve.
  const grit = rgba('#a89878');
  if (frame === 1) for (const [gx, gy] of [[9, 28], [18, 29], [27, 27]] as const) pb.set(gx, gy, grit);
  else for (const [gx, gy] of [[12, 27], [24, 28]] as const) pb.set(gx, gy, grit);
  return pb;
}

/** The Professor's study radiator (8.2): cast-iron columns, the pipe out at the foot, the valve. */
export function drawRadiator(): PixelBuffer {
  const pb = new PixelBuffer(38, 34);
  const paint = rgba('#c8c0b0');
  const light = rgba('#e8e2d4');
  const dark = rgba('#8a8270');
  for (let k = 0; k < 6; k++) {
    const x = 7 + k * 5;
    pb.rect(x, 4, 4, 24, paint);
    pb.rect(x, 4, 1, 24, light);
    pb.rect(x + 3, 4, 1, 24, dark);
    pb.ellipse(x + 2, 4, 2, 1.5, light);
  }
  pb.rect(7, 12, 29, 1, dark);
  pb.rect(7, 22, 29, 1, dark);
  pb.rect(8, 28, 2, 4, dark);
  pb.rect(32, 28, 2, 4, dark);
  // The pipe, out to the wall, and its valve wheel.
  const pipe = rgba('#8a5a3a');
  pb.rect(0, 24, 8, 3, pipe);
  pb.rect(0, 24, 8, 1, rgba('#b07a52'));
  pb.disc(3, 21, 2.4, rgba('#c02a2a'));
  pb.set(3, 21, rgba('#401010'));
  return outlined(pb);
}

/**
 * Where the pad's moving part rests on its drawing (centre to centre, px; ui/story/band/bandPad.ts
 * starts its animations there): the chalk stub on the board, the pestle over the pot.
 */
export const PART_REST = {
  'last-chalk': { x: 4, y: 5 },
  'campaign-pot': { x: 10, y: -14 },
} as const;

/** A drawing with its part laid on it at `at` (centre to centre), in one buffer big enough for both. */
function withPart(main: PixelBuffer, part: PixelBuffer, at: { x: number; y: number }): PixelBuffer {
  const left = Math.min(-main.w / 2, at.x - part.w / 2);
  const top = Math.min(-main.h / 2, at.y - part.h / 2);
  const right = Math.max(main.w / 2, at.x + part.w / 2);
  const bottom = Math.max(main.h / 2, at.y + part.h / 2);
  const out = new PixelBuffer(Math.ceil(right - left), Math.ceil(bottom - top));
  out.blit(main, Math.round(-main.w / 2 - left), Math.round(-main.h / 2 - top));
  out.blit(part, Math.round(at.x - part.w / 2 - left), Math.round(at.y - part.h / 2 - top));
  return out;
}

const cache = new Map<string, Texture>();

function texture(key: string, draw: () => PixelBuffer): Texture {
  let t = cache.get(key);
  if (!t) {
    t = Texture.from(draw().toCanvas());
    cache.set(key, t);
  }
  return t;
}

/** The pulley close-up's delivered frame `frame` (0-3; its strip loaded at boot), or null: drawn in code. */
export function deliveredPulley(frame: number): Texture | null {
  const name = spriteName('bookPulley', ((frame % 4) + 4) % 4);
  return textures.has(name) ? textures.get(name) : null;
}

/** The band's textures, made once (the pulley's delivered frames when there are). */
export const BAND_ART = {
  bucket: () => texture('bucket', drawBucket),
  pulley: (frame: number) => deliveredPulley(frame) ?? texture(`pulley${frame % 4}`, () => drawPulley(frame)),
  trumpet: () => texture('trumpet', drawTrumpet),
  board: () => texture('board', drawBoard),
  stub: () => texture('stub', drawChalkStub),
  pot: () => texture('pot', drawPot),
  pestle: () => texture('pestle', drawPestle),
  mail: (frame: number) => texture(`mail${frame % 2}`, () => drawMail(frame)),
  radiator: () => texture('radiator', drawRadiator),
  /** The close-ups of the two drawings with a part apart: the stub on the board, the pestle by the pot. */
  boardWithStub: () => texture('boardWithStub', () => withPart(drawBoard(), drawChalkStub(), PART_REST['last-chalk'])),
  potWithPestle: () => texture('potWithPestle', () => withPart(drawPot(), drawPestle(), PART_REST['campaign-pot'])),
} as const;

/** What each pad's drawing is called in the art (for the tests). */
export const PAD_ART: Readonly<Record<BandId | 'radiator', keyof typeof BAND_ART>> = {
  'echo-bucket': 'bucket',
  'squeak-pulley': 'pulley',
  'silver-trumpet': 'trumpet',
  'last-chalk': 'board',
  'campaign-pot': 'pot',
  'mail-rings': 'mail',
  radiator: 'radiator',
};

/**
 * The close-up shown over the walk when it is played (story/band.ts): the pad's drawing at rest,
 * its moving part included (the chalk stub, the pestle).
 */
export function closeUpArt(id: BandId | 'radiator'): Texture {
  if (id === 'last-chalk') return BAND_ART.boardWithStub();
  if (id === 'campaign-pot') return BAND_ART.potWithPestle();
  return (BAND_ART[PAD_ART[id]] as (frame: number) => Texture)(0);
}
