import { VENICE_ZONE, blockFrame, type BuildingDef } from '../../../systems/world/buildings';
import { rgba } from '../../util/color';
import { PixelBuffer } from '../pixelBuffer';

/**
 * A building the art bank does not draw (systems/world/buildings.ts), as a plain labelled block: a
 * block-out until its drawing is delivered (DECISIONS.md, "Art from ChatGPT, maps by Claude"). The
 * footprint's diamond extruded to the catalogue's height, in the buildings' frame contract
 * ((a + b) * 16 px wide, h = height + 8 (a + b), anchored at the footprint's front vertex at the
 * bottom: anchorX = 16a, anchorY = h), so it hides, fades and leaves in sight what a drawing of that
 * height would. Flat faces only (a light top, a mid left (+j) face, a darker right (+i) face, a 1 px
 * dark outline round it and along the top's front edges), landmarks in a warm tint, houses in a
 * cool one and ships and boats in an ochre one, and the kind's name written on its front in the
 * game's pixel font (`blockLabel`): no texture, no windows, no detail. Every column stands on the footprint's front edge (the ground tiles' own
 * rows), so no ground shows where he cannot walk.
 */

/**
 * The glyphs the label is written in: a monospace 1-bit font, the game's own (`PixelFont`,
 * core/render/text/pixelFont.ts). `inked` says whether pixel (x, y) of a character's cell is set.
 */
export interface LabelFont {
  /** Px per glyph (the cell's width, its last column the spacing). */
  readonly advance: number;
  /** The cell's height. */
  readonly cellH: number;
  inked(ch: string, x: number, y: number): boolean;
}

/**
 * The blocks' flat colours, the same in every zone and bank: a landmark warm, a house cool, a ship
 * or a boat on the water (`BuildingDef.water`) a muted ochre, so the fleet on the Molo does not
 * stand out as the Basilica does.
 */
export const BLOCK_TINTS = {
  landmark: { top: '#eadbc0', left: '#c9a982', right: '#9a7a58', ink: '#2a1d14' },
  house: { top: '#d5dde5', left: '#a3b1bf', right: '#738393', ink: '#1a222b' },
  ship: { top: '#d6cd94', left: '#aa9f5e', right: '#7b723f', ink: '#24200f' },
} as const;

/** The tint of a kind's block. */
export function blockTint(def: BuildingDef): (typeof BLOCK_TINTS)[keyof typeof BLOCK_TINTS] {
  return def.water ? BLOCK_TINTS.ship : def.landmark ? BLOCK_TINTS.landmark : BLOCK_TINTS.house;
}

/** One column of a block: its first row, the last row of its top face, its last row (the footprint's front edge). */
export interface BlockColumn {
  readonly top: number;
  readonly eaves: number;
  readonly foot: number;
}

/**
 * Column x of a block, in frame rows. The footprint's edges are drawn as the ground tiles draw
 * theirs (two px per row, the 32 x 16 diamond's own steps), the top face the same diamond `height`
 * px higher.
 */
export function blockColumn(def: BuildingDef, x: number): BlockColumn {
  const { a, b, height } = def;
  const h = blockFrame(def).h;
  const foot = x < 16 * a ? h - 1 - Math.floor((16 * a - 1 - x) / 2) : h - 1 - Math.floor((x - 16 * a) / 2);
  const back = h - 8 * (a + b) + (x < 16 * b ? Math.floor((16 * b - 1 - x) / 2) : Math.floor((x - 16 * b) / 2));
  return { top: back - height, eaves: foot - height, foot };
}

/** A kind's name as its label reads: its words (a capital starts one), in capitals. */
export function labelWords(kind: string): string[] {
  return kind
    .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
    .toUpperCase()
    .split(' ');
}

/**
 * Venetian kinds whose name would not read on its block: said in words that fit it (a campanile's
 * seven glyphs a line, a tent's), or none on a block too thin or too low for a word (a banner's
 * pole, a pier, Saint Mark's cut-down walls, a barge).
 */
const VENICE_LABELS: Readonly<Record<string, readonly string[]>> = {
  sanMarcoCampanile: ['SAN', 'MARCO', 'BELL', 'TOWER'],
  sanNicoloCampanile: ['SAN', 'NICOLO', 'BELL', 'TOWER'],
  ospizioOrseolo: ['OSPIZIO'],
  vCouncilAwning: ['COUNCIL'],
  vLandingShed: ['LANDING'],
  vMarketBooth: ['MARKET'],
  vPavilionA: ['TENT'],
  vPavilionB: ['TENT'],
  smCiborium: ['ALTAR'],
  vBannerBlue: [],
  vBannerGreen: [],
  vBannerRed: [],
  vBargeI: [],
  vBargeJ: [],
  smPier: [],
  smPierCut: [],
  smCutS: [],
  smCutW: [],
  smCutW3: [],
  smScreen: [],
};

/**
 * The words on a kind's block. The big city's: its name's (`labelWords`). Level 3's (VENICE_ZONE)
 * read as names, not codes: the zone's prefix (`v`, `sm`) and the variant and orientation letters
 * (A, B, C; I, J; N, E, S, W) left off, a two-storey house HOUSE, a low one (a yard wall, a shed, a
 * boat-house) none, a few in words of their own (VENICE_LABELS); written in whole words
 * (`wrapLabel`, `whole`).
 */
export function blockLabel(kind: string, def: BuildingDef): { words: string[]; whole: boolean } {
  if (def.zone !== VENICE_ZONE) return { words: labelWords(kind), whole: false };
  if (/^vh\d/.test(kind)) return { words: ['HOUSE'], whole: true };
  if (/^vl\d/.test(kind)) return { words: [], whole: true };
  const named = VENICE_LABELS[kind];
  if (named) return { words: [...named], whole: true };
  const words = kind
    .replace(/^(v|sm)(?=[A-Z])/, '')
    .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
    .replace(/([A-Z])([A-Z][a-z])/g, '$1 $2')
    .toUpperCase()
    .split(' ')
    .filter((w) => !/^[A-Z]\d*$/.test(w));
  return { words, whole: true };
}

/** A line of the label: its first row, the columns it may use (x0 to x1, inclusive) and how many glyphs fit. */
export interface LabelLine {
  readonly y: number;
  readonly x0: number;
  readonly x1: number;
  readonly fits: number;
}

/**
 * The label's lines on a block's front: the walls below the top face, a blank px inside the
 * outline all round, a blank row between lines. Each line keeps to the columns whose walls hold its
 * whole height (round the front corner, where the walls stand lowest), as many as there are rows.
 */
export function labelLines(def: BuildingDef, font: Pick<LabelFont, 'advance' | 'cellH'>): LabelLine[] {
  const { w, h } = blockFrame(def);
  const lines: LabelLine[] = [];
  for (let y = h - def.height + 1; y + font.cellH - 1 <= h - 3; y += font.cellH + 1) {
    const last = y + font.cellH - 1;
    let x0 = -1;
    let x1 = -1;
    for (let x = 2; x < w - 2; x++) {
      const c = blockColumn(def, x);
      if (c.eaves > y - 2 || c.foot < last + 2) continue;
      if (x0 < 0) x0 = x;
      x1 = x;
    }
    if (x0 < 0) break;
    lines.push({ y, x0, x1, fits: Math.floor((x1 - x0 + 2) / font.advance) });
  }
  return lines;
}

/**
 * The words laid on lines that hold `fits[k]` glyphs each: as many words as fit on a line, a word
 * longer than a line broken across lines (the rest of it on a line of its own); what does not fit
 * is left off (a small block shows the start of its name). `whole`: a word is never broken; one
 * longer than its line is cut short with a dot ("MONAST."), or, on a line of under six glyphs, left
 * for the next line.
 */
export function wrapLabel(words: readonly string[], fits: readonly number[], whole = false): string[] {
  const queue = [...words];
  const out: string[] = [];
  /** queue[0] is the rest of a word broken at the end of the line before. */
  let rest = false;
  for (const cap of fits) {
    if (!queue.length) break;
    let line = '';
    while (queue.length) {
      const word = queue[0]!;
      if ((line ? line.length + 1 : 0) + word.length <= cap) {
        line = line ? `${line} ${word}` : word;
        queue.shift();
        if (rest) {
          rest = false;
          break;
        }
      } else {
        if (whole) {
          if (!line && cap >= 6) {
            line = `${word.slice(0, cap - 1)}.`;
            queue.shift();
          }
          break;
        }
        if (!line && cap > 0) {
          line = word.slice(0, cap);
          queue[0] = word.slice(cap);
          rest = true;
        }
        break;
      }
    }
    out.push(line);
  }
  while (out.length && !out[out.length - 1]) out.pop();
  return out;
}

/** The labelled block of a building kind the bank does not draw (its label left off without a font). */
export function drawBuildingPlaceholder(kind: string, def: BuildingDef, font?: LabelFont): PixelBuffer {
  const { w, h } = blockFrame(def);
  const pb = new PixelBuffer(w, h);
  const tint = blockTint(def);
  const top = rgba(tint.top);
  const left = rgba(tint.left);
  const right = rgba(tint.right);
  const ink = rgba(tint.ink);
  for (let x = 0; x < w; x++) {
    const c = blockColumn(def, x);
    const wall = x < 16 * def.a ? left : right;
    for (let y = c.top; y <= c.foot; y++) {
      const edge = x === 0 || x === w - 1 || y === c.top || y === c.eaves || y === c.foot;
      pb.set(x, y, edge ? ink : y < c.eaves ? top : wall);
    }
  }
  if (!font) return pb;
  const lines = labelLines(def, font);
  const label = blockLabel(kind, def);
  const text = wrapLabel(
    label.words,
    lines.map((l) => l.fits),
    label.whole,
  );
  text.forEach((s, k) => {
    const line = lines[k]!;
    const x = line.x0 + Math.floor((line.x1 - line.x0 + 2 - s.length * font.advance) / 2);
    for (let n = 0; n < s.length; n++)
      for (let gy = 0; gy < font.cellH; gy++)
        for (let gx = 0; gx < font.advance; gx++) {
          const px = x + n * font.advance + gx;
          if (px >= line.x0 && px <= line.x1 && font.inked(s[n]!, gx, gy)) pb.set(px, line.y + gy, ink);
        }
  });
  return pb;
}
