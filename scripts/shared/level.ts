/**
 * Copied from src/systems/world/level.ts (`parseAsciiMap`, `LevelFormatError`, `groundAt` and the types they use, as
 * they are at the phase 16 freeze) for the tools (phase 16: no tool imports src/); the legend is godot/data/tools.json
 * (scripts/shared/tables.ts). tests/sharedTables.test.ts checks it against the Godot port's fixtures
 * (godot/tests/fixtures/map/), which record the TS's own parses of every map, so the copy cannot drift.
 */
import { Ground, LEGEND, type PropKind } from './tables';

export interface PropPlacement {
  kind: PropKind;
  i: number;
  j: number;
}

/** A parsed map (level.ts's LevelData without its `def`). */
export interface LevelData {
  width: number;
  height: number;
  /** Row-major ground types, index = j * width + i (j = gy row, i = gx column). */
  ground: Uint8Array;
  props: PropPlacement[];
  start: { i: number; j: number };
  exit: { i: number; j: number };
  /** Story-map markers: digit -> tile (last occurrence wins). */
  markers: Record<string, { i: number; j: number }>;
}

export interface ParseOptions {
  /** Ground symbol used under props, markers, S and E (default '.'). */
  base?: string;
  /** Require an exit 'E' (default true). Without it, the exit is the start. */
  requireExit?: boolean;
}

export class LevelFormatError extends Error {}

/**
 * Parses an ASCII map. Rows are gy (top to bottom), columns are gx (left to right).
 * Shorter rows are padded with void.
 */
export function parseAsciiMap(rows: readonly string[], opts: ParseOptions = {}): LevelData {
  const baseEntry = LEGEND[opts.base ?? '.'];
  if (!baseEntry || baseEntry.ground === 'base') throw new LevelFormatError(`Bad base ground '${opts.base}'`);
  const baseGround = baseEntry.ground;
  const markers: Record<string, { i: number; j: number }> = {};
  const height = rows.length;
  if (height === 0) throw new LevelFormatError('Empty map');
  const width = Math.max(...rows.map((r) => r.length));
  const ground = new Uint8Array(width * height);
  const props: PropPlacement[] = [];
  let start: { i: number; j: number } | null = null;
  let exit: { i: number; j: number } | null = null;

  for (let j = 0; j < height; j++) {
    const row = rows[j]!;
    for (let i = 0; i < width; i++) {
      const ch = i < row.length ? row[i]! : ' ';
      if (ch >= '0' && ch <= '9') {
        ground[j * width + i] = baseGround;
        markers[ch] = { i, j };
        continue;
      }
      const entry = LEGEND[ch];
      if (!entry) throw new LevelFormatError(`Unknown map symbol '${ch}' at row ${j}, column ${i}`);
      ground[j * width + i] = entry.ground === 'base' ? baseGround : entry.ground;
      if (entry.prop) props.push({ kind: entry.prop, i, j });
      if (entry.marker === 'start') {
        if (start) throw new LevelFormatError(`Duplicate start 'S' at row ${j}, column ${i}`);
        start = { i, j };
      } else if (entry.marker === 'exit') {
        if (exit) throw new LevelFormatError(`Duplicate exit 'E' at row ${j}, column ${i}`);
        exit = { i, j };
      }
    }
  }
  if (!start) throw new LevelFormatError("Map has no start 'S'");
  if (!exit && opts.requireExit !== false) throw new LevelFormatError("Map has no exit 'E'");
  return { width, height, ground, props, start, exit: exit ?? { ...start }, markers };
}

export function groundAt(level: Pick<LevelData, 'width' | 'height' | 'ground'>, i: number, j: number): Ground {
  if (i < 0 || j < 0 || i >= level.width || j >= level.height) return Ground.Void;
  return level.ground[j * level.width + i] as Ground;
}
