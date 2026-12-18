/**
 * The environment art as Tiled tilesets: the delivered atlas frames (godot/art/environment-ink and environment-ink-vibrant) laid
 * out in grids, one cell per frame, each frame placed so that its anchor falls on the same point of
 * every cell; the tileset's offset then puts that point where the game puts the anchor (the tile's
 * top corner for ground and floor art, its centre for props). Also the markers' tiles, drawn here.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { blank, blit, crop, decodePng, imageHash, type Rgba } from './png';

export interface Frame {
  x: number;
  y: number;
  w: number;
  h: number;
  anchorX: number;
  anchorY: number;
}

export interface FloorDesignJson {
  environment: string;
  width: number;
  height: number;
  tiles: Record<string, string>;
}

export interface EnvManifest {
  version: number;
  chapterThemes: Record<string, Record<string, string>>;
  themeFallbacks: Record<string, string>;
  floorDesigns: Record<string, FloorDesignJson>;
  zones: Record<string, { image: string; frames: Record<string, Frame> }>;
}

export type Bank = 'current' | 'vibrant';
export const BANK_DIRS: Record<Bank, string> = { current: 'godot/art/environment-ink', vibrant: 'godot/art/environment-ink-vibrant' };

export function readManifest(root: string, bank: Bank): EnvManifest {
  return JSON.parse(readFileSync(join(root, BANK_DIRS[bank], 'manifest.json'), 'utf8')) as EnvManifest;
}

/** The art zone a chapter draws a theme with (src/core/assets/environment.ts, paletteForChapter). */
export function zoneFor(m: EnvManifest, chapter: number | undefined, theme: string): string | undefined {
  return (chapter !== undefined ? m.chapterThemes[String(chapter)]?.[theme] : undefined) ?? m.themeFallbacks[theme];
}

export type Props = Record<string, string | number | boolean>;

export interface SheetTile {
  id: number;
  frame: string;
  properties: Props;
  /** The cell's pixels (to tell, on import, whether the art was repainted). */
  hash: string;
}

/** Where a frame's anchor goes on a tile: its top corner (ground, floor art) or its centre (props). */
export type Target = 'top' | 'centre';

export interface Sheet {
  image: Rgba;
  cellW: number;
  cellH: number;
  columns: number;
  spacing: number;
  /** The anchor's point in every cell. */
  anchorX: number;
  anchorY: number;
  /** Tiled's tileoffset for the tileset. */
  offsetX: number;
  offsetY: number;
  tiles: SheetTile[];
  /** Rows of cells; rows * columns - tiles.length cells after the tiles are padding (crossed out). */
  rows: number;
}

export const SPACING = 1;

/**
 * Lays frames out in a grid. Tiled draws a tile's image with its bottom-left corner at the bottom-left
 * corner of the tile's diamond box, plus the tileset's offset; so a cell's anchor (AX, AY) lands at
 * (top.x - 16 + AX + ox, top.y + 16 - cellH + AY + oy), which must be the top corner (ox = 16 - AX,
 * oy = cellH - AY - 16) or the centre (oy = cellH - AY - 8).
 */
export function buildSheet(atlas: Rgba, frames: readonly { frame: string; f: Frame; properties: Props }[], target: Target, columns: number): Sheet {
  let left = 16;
  let right = 16;
  let up = target === 'top' ? 0 : 8;
  let down = target === 'top' ? 16 : 8;
  for (const { f } of frames) {
    left = Math.max(left, f.anchorX);
    right = Math.max(right, f.w - f.anchorX);
    up = Math.max(up, f.anchorY);
    down = Math.max(down, f.h - f.anchorY);
  }
  const cellW = left + right;
  const cellH = up + down;
  const cols = sheetColumns(frames.length, columns);
  const rows = Math.max(1, Math.ceil(frames.length / cols));
  const image = blank(cols * cellW + (cols - 1) * SPACING, rows * cellH + (rows - 1) * SPACING);
  const tiles: SheetTile[] = frames.map(({ frame, f, properties }, id) => {
    const cx = (id % cols) * (cellW + SPACING);
    const cy = Math.floor(id / cols) * (cellH + SPACING);
    blit(image, atlas, f.x, f.y, f.w, f.h, cx + left - f.anchorX, cy + up - f.anchorY);
    return { id, frame, properties: { ...properties, frame }, hash: imageHash(crop(image, cx, cy, cellW, cellH)) };
  });
  // Tiled makes a tile of every cell of the image: the cells after the last frame are crossed out, so
  // painting with one shows a mistake instead of looking like void (the importer names them).
  for (let id = frames.length; id < rows * cols; id++) {
    const cx = (id % cols) * (cellW + SPACING) + left - 16;
    const cy = Math.floor(id / cols) * (cellH + SPACING) + up - (target === 'top' ? 0 : 8);
    for (let t = 0; t < 16; t++) {
      put(image, cx + 8 + t, cy + Math.floor(t / 2) + 4, PADDING_INK);
      put(image, cx + 23 - t, cy + Math.floor(t / 2) + 4, PADDING_INK);
    }
  }
  return {
    image,
    cellW,
    cellH,
    columns: cols,
    spacing: SPACING,
    anchorX: left,
    anchorY: up,
    offsetX: 16 - left,
    offsetY: cellH - up - (target === 'top' ? 16 : 8),
    tiles,
    rows,
  };
}

const PADDING_INK = [200, 40, 40, 255] as const;

/**
 * The columns of a sheet: near the wanted number, the count that leaves the fewest empty cells in its
 * last row (65 ground frames: 5 columns, 13 full rows), the nearest to the wanted one on a tie.
 */
export function sheetColumns(count: number, wanted: number): number {
  if (count <= wanted) return Math.max(1, count);
  let best = wanted;
  let bestPad = Math.ceil(count / wanted) * wanted - count;
  for (let c = Math.ceil(wanted * 0.6); c <= Math.floor(wanted * 1.75); c++) {
    const pad = Math.ceil(count / c) * c - count;
    if (pad < bestPad || (pad === bestPad && Math.abs(c - wanted) < Math.abs(best - wanted))) {
      best = c;
      bestPad = pad;
    }
  }
  return best;
}

/** A cell of a sheet image (its tile id), as laid out by buildSheet. */
export function sheetCell(image: Rgba, sheet: Pick<Sheet, 'cellW' | 'cellH' | 'columns' | 'spacing'>, id: number): Rgba {
  const cx = (id % sheet.columns) * (sheet.cellW + sheet.spacing);
  const cy = Math.floor(id / sheet.columns) * (sheet.cellH + sheet.spacing);
  return crop(image, cx, cy, sheet.cellW, sheet.cellH);
}

const atlasCache = new Map<string, Rgba>();

export function zoneAtlas(root: string, bank: Bank, m: EnvManifest, zone: string): Rgba {
  const file = join(root, BANK_DIRS[bank], m.zones[zone]!.image);
  let img = atlasCache.get(file);
  if (!img) {
    img = decodePng(readFileSync(file), file);
    atlasCache.set(file, img);
  }
  return img;
}

/** Sorts frame names with their numbers in numeric order (floorArt_cobble_2_11 after _2_5). */
export function naturalCompare(a: string, b: string): number {
  return a.localeCompare(b, 'en', { numeric: true });
}

// ---------------------------------------------------------------- the markers' tiles

/** 3 x 5 glyphs for the markers' labels. */
const GLYPHS: Record<string, readonly string[]> = {
  // Rounded, so it does not read as a 5.
  S: ['011', '100', '010', '001', '110'],
  E: ['111', '100', '110', '100', '111'],
  '0': ['111', '101', '101', '101', '111'],
  '1': ['010', '110', '010', '010', '111'],
  '2': ['111', '001', '111', '100', '111'],
  '3': ['111', '001', '011', '001', '111'],
  '4': ['101', '101', '111', '001', '001'],
  '5': ['111', '100', '111', '001', '111'],
  '6': ['111', '100', '111', '101', '111'],
  '7': ['111', '001', '010', '010', '010'],
  '8': ['111', '101', '111', '101', '111'],
  '9': ['111', '101', '111', '001', '111'],
};

function put(img: Rgba, x: number, y: number, rgba: readonly [number, number, number, number]): void {
  if (x < 0 || y < 0 || x >= img.width || y >= img.height) return;
  img.data.set(rgba, (y * img.width + x) * 4);
}

/** A marker's tile: its diamond in its colour, the label in the middle (32 x 16, anchor top corner). */
export function drawMarker(symbol: string): Rgba {
  const img = blank(32, 16);
  const colour: [number, number, number] = symbol === 'S' ? [40, 200, 90] : symbol === 'E' ? [230, 60, 60] : [250, 200, 40];
  for (let y = 0; y < 16; y++) {
    const half = y < 8 ? (y + 1) * 2 : (16 - y) * 2;
    for (let x = 16 - half; x < 16 + half; x++) {
      const edge = x === 16 - half || x === 16 + half - 1 || x === 16 - half + 1 || x === 16 + half - 2;
      put(img, x, y, edge ? [colour[0], colour[1], colour[2], 255] : [colour[0], colour[1], colour[2], 110]);
    }
  }
  const g = GLYPHS[symbol]!;
  // Doubled: 6 x 10, centred on the diamond, with a dark outline.
  const ox = 13;
  const oy = 3;
  const on = (gx: number, gy: number) => gx >= 0 && gy >= 0 && gx < 3 && gy < 5 && g[gy]![gx] === '1';
  for (let y = -1; y < 11; y++) {
    for (let x = -1; x < 7; x++) {
      const gx = Math.floor(x / 2);
      const gy = Math.floor(y / 2);
      if (on(gx, gy)) put(img, ox + x, oy + y, [255, 255, 255, 255]);
      else {
        let near = false;
        for (let b = -1; b <= 1 && !near; b++) for (let a = -1; a <= 1 && !near; a++) if (on(Math.floor((x + a) / 2), Math.floor((y + b) / 2))) near = true;
        if (near) put(img, ox + x, oy + y, [20, 20, 30, 255]);
      }
    }
  }
  return img;
}

export function markerSheet(symbols: readonly string[]): Sheet {
  const frames = symbols.map((s) => ({ s, img: drawMarker(s) }));
  const atlas = blank(32 * frames.length, 16);
  frames.forEach(({ img }, k) => blit(atlas, img, 0, 0, 32, 16, k * 32, 0));
  return buildSheet(
    atlas,
    frames.map(({ s }, k) => ({ frame: `marker_${s}`, f: { x: k * 32, y: 0, w: 32, h: 16, anchorX: 16, anchorY: 0 }, properties: { marker: s } })),
    'top',
    frames.length,
  );
}
