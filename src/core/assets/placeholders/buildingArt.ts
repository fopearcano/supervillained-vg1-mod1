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
 * cool one, ships and boats in an ochre one (level 3's banners each in its own: `BLOCK_TINTS`), and
 * the kind's name written on its front in the game's pixel font (`blockLabel`; some of level 3's on
 * the face or the roof a block in front leaves in sight: `LabelPlace`): no texture, no windows, no
 * detail. Every column stands on the footprint's front edge (the ground tiles' own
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
 * stand out as the Basilica does; the Lido camp's three banners (a pole and a pennant, 1 x 1 and
 * as tall as a house) each in its pennant's colour, so they do not read as stone pillars.
 */
export const BLOCK_TINTS = {
  landmark: { top: '#eadbc0', left: '#c9a982', right: '#9a7a58', ink: '#2a1d14' },
  house: { top: '#d5dde5', left: '#a3b1bf', right: '#738393', ink: '#1a222b' },
  ship: { top: '#d6cd94', left: '#aa9f5e', right: '#7b723f', ink: '#24200f' },
  bannerRed: { top: '#eab3aa', left: '#c96a5e', right: '#91433a', ink: '#2b1210' },
  bannerBlue: { top: '#b9c6ec', left: '#7088c9', right: '#4a5c96', ink: '#11172b' },
  bannerGreen: { top: '#b7dcb0', left: '#6fa866', right: '#4a7743', ink: '#122410' },
} as const;

/** Level 3's kinds in a tint of their own (BLOCK_TINTS). */
const VENICE_TINTS: Readonly<Record<string, keyof typeof BLOCK_TINTS>> = {
  vBannerRed: 'bannerRed',
  vBannerBlue: 'bannerBlue',
  vBannerGreen: 'bannerGreen',
};

/** The tint of a kind's block. */
export function blockTint(def: BuildingDef, kind = ''): (typeof BLOCK_TINTS)[keyof typeof BLOCK_TINTS] {
  const own = def.zone === VENICE_ZONE ? VENICE_TINTS[kind] : undefined;
  if (own) return BLOCK_TINTS[own];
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
 * seven glyphs a line, a tent's; San Nicolo's church ABBEY on the five glyphs of its front its bell
 * tower leaves, its monastery CLOISTER and San Geminiano CHURCH on the part of their roofs that
 * shows, the Arsenale's shed SHED; a banner's word down its pole), or none on a block too thin or
 * too low for a word (a pier, Saint Mark's cut-down walls, a barge).
 */
const VENICE_LABELS: Readonly<Record<string, readonly string[]>> = {
  sanMarcoCampanile: ['SAN', 'MARCO', 'BELL', 'TOWER'],
  sanNicoloCampanile: ['SAN', 'NICOLO', 'BELL', 'TOWER'],
  sanNicolo: ['ABBEY'],
  sanNicoloMonastery: ['CLOISTER'],
  sanGeminiano: ['CHURCH'],
  arsenaleShed: ['SHED'],
  ospizioOrseolo: ['OSPIZIO'],
  vCouncilAwning: ['COUNCIL'],
  vLandingShed: ['LANDING'],
  vMarketBooth: ['MARKET'],
  vPavilionA: ['TENT'],
  vPavilionB: ['TENT'],
  smCiborium: ['ALTAR'],
  vBannerBlue: ['FLAG'],
  vBannerGreen: ['FLAG'],
  vBannerRed: ['FLAG'],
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
 * Level 3's blocks whose label would not show where it is written by default (round the front
 * corner): because a block stands in front of it there, or because it stands at the top of what
 * the camera reaches, where the HUD's band covers its walls' top (STORY_MAPS;
 * tests/venicePlan.test.ts holds every label whole or wholly out of sight where it stands): written
 * on the face, the roof or the lowest rows that show (LabelPlace). Every house's HOUSE is on its
 * roof (`houseAt`).
 */
const VENICE_LABEL_AT: Readonly<Record<string, LabelPlace>> = {
  // The Basilica's front on the Piazza, left of its bell tower (which stands before its corner).
  sanMarco: { on: 'wall', cols: [0, 4] },
  // San Nicolo's front (+j), left of its bell tower, whose corner is the church's.
  sanNicolo: { on: 'wall', cols: [0, 3] },
  // Behind the church: the part of its roof left of the church's.
  sanNicoloMonastery: { on: 'roof', cols: [0, 5] },
  // Between the Arsenale's gate and the houses before it: the middle of its roof.
  arsenaleShed: { on: 'roof', cols: [1, 5] },
  // At the top of the camera's reach, its walls' top under the HUD's band: their lowest rows.
  smApse: { on: 'wall', low: true },
  // Their walls behind houses, the next arcade, the yards' walls: their roofs.
  sanGeminiano: { on: 'roof' },
  bragora: { on: 'roof' },
  ospizioOrseolo: { on: 'roof' },
  procuratia: { on: 'roof' },
  procuratiaEnd: { on: 'roof' },
  vPavilionA: { on: 'roof' },
  vPavilionB: { on: 'roof' },
  // A 1 x 1 pole: its word down it.
  vBannerBlue: { on: 'wall', stack: true },
  vBannerGreen: { on: 'wall', stack: true },
  vBannerRed: { on: 'wall', stack: true },
};

/** A house's label: on its roof, which the next house in the row leaves in sight more often than its front. */
const houseAt: LabelPlace = { on: 'roof' };

/**
 * The words on a kind's block. The big city's: its name's (`labelWords`). Level 3's (VENICE_ZONE)
 * read as names, not codes: the zone's prefix (`v`, `sm`) and the variant and orientation letters
 * (A, B, C; I, J; N, E, S, W) left off, a two-storey house HOUSE, a low one (a yard wall, a shed, a
 * boat-house) none, a few in words of their own (VENICE_LABELS); written in whole words
 * (`wrapLabel`, `whole`), and, where a block in front would hide them, where they show (`at`,
 * VENICE_LABEL_AT).
 */
export function blockLabel(kind: string, def: BuildingDef): { words: string[]; whole: boolean; at?: LabelPlace } {
  if (def.zone !== VENICE_ZONE) return { words: labelWords(kind), whole: false };
  const at = VENICE_LABEL_AT[kind] ?? (/^vh\d/.test(kind) ? houseAt : undefined);
  const label = (words: readonly string[]) => (at ? { words: [...words], whole: true, at } : { words: [...words], whole: true });
  if (/^vh\d/.test(kind)) return label(['HOUSE']);
  if (/^vl\d/.test(kind)) return label([]);
  const named = VENICE_LABELS[kind];
  if (named) return label(named);
  const words = kind
    .replace(/^(v|sm)(?=[A-Z])/, '')
    .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
    .replace(/([A-Z])([A-Z][a-z])/g, '$1 $2')
    .toUpperCase()
    .split(' ')
    .filter((w) => !/^[A-Z]\d*$/.test(w));
  return label(words);
}

/** A line of the label: its first row, the columns it may use (x0 to x1, inclusive) and how many glyphs fit. */
export interface LabelLine {
  readonly y: number;
  readonly x0: number;
  readonly x1: number;
  readonly fits: number;
}

/**
 * Where a block's label is written: on its walls (`wall`: from the front corner's eaves down, the
 * default) or on its roof (`roof`: the top face, the lines round its middle row), and within which of
 * its 16 px columns (`cols`: [from, to), the columns the engine cuts the block into and sorts each
 * at its own front edge, `buildingPieces`; 0 at the left vertex, the +j face's 0 to a, the +i
 * face's a to a + b). A label kept to some columns keeps a blank px inside them too, so the outline
 * of a block standing in front of the others does not touch it.
 */
export interface LabelPlace {
  readonly on: 'wall' | 'roof';
  readonly cols?: readonly [number, number];
  /** One glyph a line, down a block too thin for its word across it (a banner's pole). */
  readonly stack?: boolean;
  /** On the walls, the lowest rows that hold it (`lowLines`): for a block whose top rows only the HUD's band would show. */
  readonly low?: boolean;
}

/** The px columns a label may use: a blank px inside the outline (and inside its `cols`). */
function labelSpan(def: BuildingDef, at?: LabelPlace): { lo: number; hi: number } {
  const { w } = blockFrame(def);
  const [c0, c1] = at?.cols ?? [0, def.a + def.b];
  return { lo: Math.max(2, 16 * c0 + 1), hi: Math.min(w - 3, 16 * c1 - 2) };
}

/** The line at row y: the run of columns from lo to hi whose face holds rows y to last with a blank px round them. */
function lineAt(def: BuildingDef, font: Pick<LabelFont, 'advance' | 'cellH'>, y: number, lo: number, hi: number, roof: boolean): LabelLine | null {
  const last = y + font.cellH - 1;
  let x0 = -1;
  let x1 = -1;
  for (let x = lo; x <= hi; x++) {
    const c = blockColumn(def, x);
    const ok = roof ? c.top <= y - 2 && c.eaves >= last + 2 : c.eaves <= y - 2 && c.foot >= last + 2;
    if (!ok) {
      // On the roof the face is convex: a run once begun ends at the first column out of it.
      if (roof && x0 >= 0) break;
      continue;
    }
    if (x0 < 0) x0 = x;
    x1 = x;
  }
  return x0 < 0 ? null : { y, x0, x1, fits: Math.floor((x1 - x0 + 2) / font.advance) };
}

/**
 * The label's lines on a block's front: the walls below the top face, a blank px inside the
 * outline all round, a blank row between lines. Each line keeps to the columns whose walls hold its
 * whole height (round the front corner, where the walls stand lowest), as many as there are rows.
 * `at` keeps them to some of its columns (LabelPlace; on the walls: `roofLines` for a roof).
 */
export function labelLines(def: BuildingDef, font: Pick<LabelFont, 'advance' | 'cellH'>, at?: LabelPlace): LabelLine[] {
  const { h } = blockFrame(def);
  const { lo, hi } = labelSpan(def, at);
  const lines: LabelLine[] = [];
  for (let y = h - def.height + 1; y + font.cellH - 1 <= h - 3; y += font.cellH + 1) {
    const line = lineAt(def, font, y, lo, hi, false);
    if (!line) break;
    lines.push(line);
  }
  return lines;
}

/**
 * `n` lines of a label on a block's roof (the top face), a blank row between them, the block round
 * their middle row the top face's own; each line the run of columns (within `at.cols`) where the face
 * holds its whole height with a blank px round it. Empty when n lines do not fit.
 */
export function roofLines(def: BuildingDef, font: Pick<LabelFont, 'advance' | 'cellH'>, n: number, at?: LabelPlace): LabelLine[] {
  const { lo, hi } = labelSpan(def, at);
  const tall = n * font.cellH + (n - 1);
  const y0 = 4 * (def.a + def.b) - Math.floor(tall / 2);
  const lines: LabelLine[] = [];
  for (let k = 0; k < n; k++) {
    const line = lineAt(def, font, y0 + k * (font.cellH + 1), lo, hi, true);
    if (!line) return [];
    lines.push(line);
  }
  return lines;
}

/**
 * A label on a block's walls laid from the bottom up (`LabelPlace.low`): its last line on the lowest
 * row where the words above it fit too, a blank row between lines (as `labelLines`); none when no
 * rows hold all its words.
 */
function lowLines(def: BuildingDef, font: Pick<LabelFont, 'advance' | 'cellH'>, words: readonly string[], at: LabelPlace): { lines: LabelLine[]; text: string[] } | null {
  const { h } = blockFrame(def);
  const { lo, hi } = labelSpan(def, at);
  const top = h - def.height + 1;
  for (let y = h - 2 - font.cellH; y >= top; y--) {
    const lines: LabelLine[] = [];
    for (let row = y; row >= top; row -= font.cellH + 1) {
      const line = lineAt(def, font, row, lo, hi, false);
      if (!line) break;
      lines.unshift(line);
      const text = wrapLabel(words, lines.map((l) => l.fits), true);
      if (text.length === lines.length && wordsWritten(text) === words.length) return { lines: [...lines], text };
    }
  }
  return null;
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

/** How many of the words a label's text writes whole (a word cut short with a dot is not). */
function wordsWritten(text: readonly string[]): number {
  return text
    .join(' ')
    .split(' ')
    .filter((t) => t && !t.endsWith('.')).length;
}

/**
 * A kind's label laid out on its block: the lines (`labelLines`, on a roof `roofLines`, as few as
 * hold all its words, or the walls' lowest rows `lowLines`) and the text on each (`wrapLabel`).
 */
export function layoutLabel(kind: string, def: BuildingDef, font: Pick<LabelFont, 'advance' | 'cellH'>): { lines: LabelLine[]; text: string[] } {
  const label = blockLabel(kind, def);
  if (label.at?.stack) {
    // One glyph a line: the whole word, or none.
    const lines = labelLines(def, font, label.at);
    const glyphs = [...label.words.join(' ')];
    return glyphs.length <= lines.length && lines.slice(0, glyphs.length).every((l) => l.fits >= 1) ? { lines, text: glyphs } : { lines, text: [] };
  }
  if (label.at?.low) {
    const low = lowLines(def, font, label.words, label.at);
    if (low) return low;
  }
  if (label.at?.on !== 'roof') {
    const lines = labelLines(def, font, label.at);
    return { lines, text: wrapLabel(label.words, lines.map((l) => l.fits), label.whole) };
  }
  let best: { lines: LabelLine[]; text: string[] } = { lines: [], text: [] };
  for (let n = 1; n <= 3; n++) {
    const lines = roofLines(def, font, n, label.at);
    if (!lines.length) break;
    const text = wrapLabel(label.words, lines.map((l) => l.fits), label.whole);
    if (wordsWritten(text) > wordsWritten(best.text)) best = { lines, text };
    if (wordsWritten(text) === label.words.length) break;
  }
  return best;
}

/** The labelled block of a building kind the bank does not draw (its label left off without a font). */
export function drawBuildingPlaceholder(kind: string, def: BuildingDef, font?: LabelFont): PixelBuffer {
  const { w, h } = blockFrame(def);
  const pb = new PixelBuffer(w, h);
  const tint = blockTint(def, kind);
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
  const { lines, text } = layoutLabel(kind, def, font);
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
