import { textures } from '../../../core/assets';
import { spriteName, type SpriteKey } from '../../../core/assets/manifest';
import { PixelBuffer } from '../../../core/assets/pixelBuffer';
import { rgba } from '../../../core/util/color';
import { Texture } from 'pixi.js';

/**
 * The One-Dog Band's instruments as they stand on the stage, at the dogs' scale (the Book's
 * close-ups are bandArt.ts): the pulley's hoist on the pier, the trumpet in a trumpeter's hands
 * (raised, then its bell lowered), the chalk stub and Zara's account board, the cook's pot and
 * pestle, the Professor's radiator, and the pink note that hangs over one not yet played. Drawn in code on
 * first use, like the Book's: only story scenes place them, so the Green Zone test edition never
 * builds them. Each drawing's feet are at the bottom middle (`WORLD_ANCHOR`). The art brief asks
 * for the pulley and the note (docs/art-brief/level3/): once delivered, their strips (SPRITES
 * `bandPulley`, `bandNote`, the same frame sizes) are drawn instead.
 */

const INK = '#1a1410';

function outlined(pb: PixelBuffer, color = INK): PixelBuffer {
  pb.outline(rgba(color));
  return pb;
}

/** A hoist on the pier: a post, an arm out over the water, the pulley on it; `frame` 0-3 turns it. */
export function drawWorldPulley(frame: number): PixelBuffer {
  const pb = new PixelBuffer(24, 36);
  const wood = rgba('#a8763e');
  const dark = rgba('#6e4a24');
  const light = rgba('#c8945a');
  const iron = rgba('#4a4a52');
  const rope = rgba('#e0c890');
  // The post, its foot, and the arm with its brace.
  pb.rect(16, 4, 3, 31, wood);
  pb.rect(18, 4, 1, 31, dark);
  pb.rect(14, 32, 7, 3, dark);
  pb.rect(4, 3, 15, 3, wood);
  pb.rect(4, 5, 15, 1, dark);
  pb.line(10, 6, 16, 12, dark);
  // The block hanging from the arm, and the wheel in it, turning.
  pb.rect(6, 6, 1, 2, iron);
  const cx = 6;
  const cy = 12;
  pb.disc(cx, cy, 4.4, dark);
  pb.disc(cx, cy, 3.4, light);
  const a0 = (frame % 4) * (Math.PI / 8);
  for (let k = 0; k < 2; k++) {
    const a = a0 + (k * Math.PI) / 2;
    pb.line(Math.round(cx - Math.cos(a) * 3), Math.round(cy - Math.sin(a) * 3), Math.round(cx + Math.cos(a) * 3), Math.round(cy + Math.sin(a) * 3), dark);
  }
  pb.set(cx, cy, iron);
  // The rope down both sides; one end rises as the other falls, a hook on one, a bale on the other.
  const lift = frame % 4;
  const left = 26 - lift;
  const right = 22 + lift;
  for (let y = cy; y <= left; y++) pb.set(2, y, rope);
  for (let y = cy; y <= right; y++) pb.set(10, y, rope);
  pb.rect(1, left, 3, 2, iron);
  pb.rect(8, right, 5, 4, rgba('#c8b07a'));
  pb.rect(8, right + 3, 5, 1, rgba('#8a7448'));
  return outlined(pb);
}

/**
 * The silver trumpet in the trumpeter's hands, its mouthpiece at the left; `frame` 0 raised (the
 * bell up and away), 1 lowered (the bell level, at whoever barked).
 */
export function drawWorldTrumpet(frame: number): PixelBuffer {
  const pb = new PixelBuffer(24, 14);
  const silver = rgba('#d8dce4');
  const shine = rgba('#ffffff');
  const dark = rgba('#8a909a');
  const gold = rgba('#f0c040');
  // The tube from the mouthpiece (1, y0) to the bell (x1, y1).
  const [y0, x1, y1] = frame === 0 ? [11, 18, 3] : [7, 19, 7];
  pb.line(1, y0, x1, y1, silver);
  pb.line(1, y0 + 1, x1, y1 + 1, dark);
  pb.set(1, y0, gold);
  pb.set(Math.round((1 + x1) / 2), Math.round((y0 + y1) / 2), gold);
  // The bell, a flare at the end.
  if (frame === 0) {
    pb.disc(x1 + 1.5, y1 - 0.5, 2.8, silver);
    pb.set(x1 + 2, y1 - 2, shine);
  } else {
    pb.rect(x1, y1 - 2, 2, 6, silver);
    pb.rect(x1 + 2, y1 - 3, 2, 8, silver);
    pb.set(x1 + 2, y1 - 2, shine);
    pb.rect(x1 + 3, y1 - 1, 1, 4, dark);
  }
  // The banner hanging from the tube.
  const bx = frame === 0 ? 8 : 7;
  const by = frame === 0 ? 9 : 9;
  pb.rect(bx, by, 5, 3, rgba('#e2323c'));
  pb.set(bx + 2, by + 1, rgba('#ffd23a'));
  return outlined(pb);
}

/** The last stub of chalk on the ground at the board, a smear of dust; `frame` 1: just scraped. */
export function drawWorldStub(frame: number): PixelBuffer {
  const pb = new PixelBuffer(14, 8);
  const white = rgba('#f4f0e6');
  const grey = rgba('#c8c4b8');
  const dust = rgba('#e8e4da');
  const dx = frame === 1 ? 2 : 0;
  pb.rect(3 + dx, 2, 5, 3, white);
  pb.rect(3 + dx, 4, 5, 1, grey);
  pb.set(2 + dx, 3, white);
  pb.set(8 + dx, 2, grey);
  // The dust it leaves: a streak where it was dragged.
  if (frame === 1) for (let x = 1; x <= 5; x++) pb.set(x, 6, dust);
  else {
    pb.set(10, 6, dust);
    pb.set(12, 5, dust);
  }
  return outlined(pb, '#3a3a32');
}

/** The cook's campaign pot set down, the crescent dent in its belly; `frame` 1: the pestle on the dent. */
export function drawWorldPot(frame: number): PixelBuffer {
  const pb = new PixelBuffer(24, 20);
  const iron = rgba('#3a3a42');
  const light = rgba('#6a6a78');
  const wood = rgba('#c8945a');
  const woodDark = rgba('#8a6034');
  const cx = 11;
  pb.rect(6, 16, 2, 3, iron);
  pb.rect(14, 16, 2, 3, iron);
  pb.ellipse(cx, 12, 8.5, 6, iron);
  pb.ellipse(cx - 3, 10, 2.5, 2.5, light);
  pb.ellipse(cx, 6.5, 8, 2, rgba('#50505a'));
  pb.ellipse(cx, 6.5, 6.4, 1.2, rgba('#141418'));
  // The crescent dent.
  pb.disc(15, 13, 2.2, rgba('#9a9aa8'));
  pb.disc(14.4, 12.4, 1.9, rgba('#202026'));
  // The pestle: leaning on the rim, or down on the dent.
  if (frame === 0) {
    pb.line(16, 6, 21, 1, wood);
    pb.line(17, 6, 22, 1, woodDark);
    pb.disc(21.5, 1.5, 1.6, wood);
  } else {
    pb.line(22, 6, 18, 11, wood);
    pb.line(23, 6, 19, 11, woodDark);
    pb.disc(17.5, 11.5, 1.6, wood);
  }
  return outlined(pb);
}

/** The Professor's radiator against the study's back wall: columns, the pipe, the red valve. */
export function drawWorldRadiator(): PixelBuffer {
  const pb = new PixelBuffer(26, 24);
  const paint = rgba('#c8c0b0');
  const light = rgba('#e8e2d4');
  const dark = rgba('#8a8270');
  for (let k = 0; k < 5; k++) {
    const x = 5 + k * 4;
    pb.rect(x, 3, 3, 16, paint);
    pb.rect(x, 3, 1, 16, light);
    pb.rect(x + 2, 3, 1, 16, dark);
  }
  pb.rect(5, 9, 19, 1, dark);
  pb.rect(5, 15, 19, 1, dark);
  pb.rect(6, 19, 2, 4, dark);
  pb.rect(21, 19, 2, 4, dark);
  pb.rect(0, 16, 5, 2, rgba('#8a5a3a'));
  pb.disc(2, 13, 1.8, rgba('#c02a2a'));
  return outlined(pb);
}

/** Zara's account board on its trestle (5.5), the balance chalked on it: the chalk stub's place. */
export function drawWorldBoard(): PixelBuffer {
  const pb = new PixelBuffer(26, 30);
  const wood = rgba('#8a5a30');
  const dark = rgba('#5a3a1c');
  const slate = rgba('#2a3a34');
  const chalk = rgba('#e8e4da');
  // The legs, splayed, and the ledge for the chalk.
  pb.line(5, 16, 2, 29, wood);
  pb.line(20, 16, 23, 29, wood);
  pb.line(13, 18, 13, 28, dark);
  pb.rect(3, 17, 20, 2, wood);
  pb.rect(3, 18, 20, 1, dark);
  // The board, its frame, and what is written on it: tallies, a line, the balance.
  pb.rect(2, 1, 22, 16, wood);
  pb.rect(3, 2, 20, 14, slate);
  for (let k = 0; k < 4; k++) pb.rect(5 + k * 2, 4, 1, 4, chalk);
  pb.line(4, 8, 12, 4, chalk);
  for (let k = 0; k < 3; k++) pb.rect(15 + k * 2, 4, 1, 4, chalk);
  pb.rect(5, 10, 15, 1, rgba('#b8b4aa'));
  pb.rect(6, 12, 3, 2, chalk);
  pb.rect(11, 12, 2, 2, chalk);
  pb.rect(15, 12, 4, 2, chalk);
  return outlined(pb);
}

/** The note over an instrument not played yet; `frame` 1: a beamed pair (it bobs between them). */
export function drawNote(frame: number): PixelBuffer {
  const pb = new PixelBuffer(10, 11);
  const pink = rgba('#ff4fa8');
  const pale = rgba('#ffd6f0');
  if (frame === 0) {
    pb.rect(5, 1, 1, 7, pink);
    pb.ellipse(3.5, 8, 2, 1.5, pink);
    pb.rect(6, 1, 2, 1, pink);
    pb.set(7, 2, pink);
    pb.set(3, 7, pale);
  } else {
    pb.rect(3, 1, 1, 7, pink);
    pb.rect(8, 0, 1, 7, pink);
    pb.line(3, 1, 8, 0, pink);
    pb.line(3, 2, 8, 1, pink);
    pb.ellipse(1.8, 8, 1.8, 1.4, pink);
    pb.ellipse(6.8, 7, 1.8, 1.4, pink);
    pb.set(1, 7, pale);
  }
  return outlined(pb);
}

export type WorldThing = 'pulley' | 'trumpet' | 'stub' | 'pot' | 'radiator' | 'board';

const DRAW: Record<WorldThing | 'note', (frame: number) => PixelBuffer> = {
  pulley: drawWorldPulley,
  trumpet: drawWorldTrumpet,
  stub: drawWorldStub,
  pot: drawWorldPot,
  radiator: () => drawWorldRadiator(),
  board: () => drawWorldBoard(),
  note: drawNote,
};

/** How many frames each drawing has. */
export const WORLD_FRAMES: Readonly<Record<WorldThing | 'note', number>> = { pulley: 4, trumpet: 2, stub: 2, pot: 2, radiator: 1, board: 1, note: 2 };

const cache = new Map<string, Texture>();

/** The drawings the art brief asks for, and their delivered strips (SPRITES). */
const DELIVERED: Partial<Record<WorldThing | 'note', SpriteKey>> = { pulley: 'bandPulley', note: 'bandNote' };

/** The delivered frame of a drawing (its strip loaded at boot: core/assets/build.ts), or null: drawn in code. */
export function deliveredWorldArt(kind: WorldThing | 'note', frame: number): Texture | null {
  const key = DELIVERED[kind];
  const name = key ? spriteName(key, frame) : '';
  return key && textures.has(name) ? textures.get(name) : null;
}

/** A drawing's frame as a texture (made once), or its delivered frame. */
export function worldArt(kind: WorldThing | 'note', frame = 0): Texture {
  const f = ((frame % WORLD_FRAMES[kind]) + WORLD_FRAMES[kind]) % WORLD_FRAMES[kind];
  const delivered = deliveredWorldArt(kind, f);
  if (delivered) return delivered;
  const key = `${kind}${f}`;
  let t = cache.get(key);
  if (!t) {
    t = Texture.from(DRAW[kind](f).toCanvas());
    cache.set(key, t);
  }
  return t;
}

/** Where each drawing stands: its feet at the bottom middle, or the trumpet held by the mouthpiece. */
export const WORLD_ANCHOR: Readonly<Record<WorldThing, { x: number; y: number }>> = {
  pulley: { x: 0.7, y: 0.97 },
  trumpet: { x: 0.04, y: 0.6 },
  stub: { x: 0.5, y: 0.8 },
  pot: { x: 0.45, y: 0.95 },
  radiator: { x: 0.5, y: 0.96 },
  board: { x: 0.5, y: 0.97 },
};
