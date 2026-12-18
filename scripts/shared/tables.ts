/**
 * The game's tables the tools read, from the Godot game's data (phase 16: no tool imports the TypeScript game, src/,
 * which phase 18 removes). The same names the tools imported from src/ before, read from:
 * - godot/data/tools.json, written by the Godot game itself (godot/tools/export_tools_data.gd, `npm run
 *   godot:tools-data`): Ground, LEGEND, PROP_INFO, PROP_SPRITE, the walkable grounds, TILE_VARIANTS, BAND_STRIP_KEYS,
 *   EXIT_LANDMARK_FRAME, EXIT_LANDMARK_FRAME_NAMES, terrainArtworkFrames;
 * - godot/data/buildings.json: the building catalogue (CITY_KINDS, VENICE_KINDS, BUILDINGS);
 * - godot/data/maps/<key>.json and themes.json's STORY_MAP_KEYS: STORY_MAPS (each map's own fields, without the file's
 *   width, height and checksum), and the Green Zone's LEVEL_1 (godot/data/levels/level1.json);
 * - godot/data/manifest.json: SPRITES.
 * Every table is read once, when this module loads, from the repository the module is in (`REPO_ROOT`); `storyMaps`
 * and `level1` read another root (a copy, a tool's `--root`) or another revision (`readFile`). Pure but for those reads.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { DATA_DIR, REPO_ROOT, readDataText } from './godotData';

// ------------------------------------------------------------------------------------------------ the types

/** Ground types (one per tile): tiles.ts's `Ground` (its names and numbers). */
export type Ground = 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13;

export type PropKind =
  | 'tree'
  | 'bush'
  | 'pole'
  | 'fountain'
  | 'forestTree'
  | 'column'
  | 'desk'
  | 'shelf'
  | 'house'
  | 'tent'
  | 'galley'
  | 'rock'
  | 'statue'
  | 'crate'
  | 'palm'
  | 'altar'
  | 'stall'
  | 'throne'
  | 'vine'
  | 'gate'
  | 'bones'
  | 'table'
  | 'wicket';

export interface PropInfo {
  /** Blocks movement (as a circle at the tile center). */
  solid: boolean;
  /** Collision radius in tiles (if solid). */
  radius: number;
  /** Tall enough to hide Zampano; fades when it does. */
  tall: boolean;
  /** Counts as a vertical object for marking (leg-lift pee). */
  vertical: boolean;
}

export interface LegendEntry {
  /** 'base' = the map's base ground (story maps choose it). */
  ground: Ground | 'base';
  prop?: PropKind;
  marker?: 'start' | 'exit';
}

/** A building's catalogue entry (buildings.ts's BuildingDef). */
export interface BuildingDef {
  /** Footprint along gx (columns) and gy (rows). */
  readonly a: number;
  readonly b: number;
  /** How tall it stands above its footprint (px). */
  readonly height: number;
  /** A landmark (its block in the landmarks' warm tint), not a house. */
  readonly landmark?: boolean;
  /** The environment zone whose buildings supplement draws it. */
  readonly zone: string;
  /** A ship or a boat: its footprint is water ('~'), not wall ('%'). */
  readonly water?: boolean;
}

export type BuildingKind = string;

/** Where a map puts a building: (i, j) is the footprint's back (top) corner tile. */
export interface BuildingPlacement {
  readonly kind: BuildingKind;
  readonly i: number;
  readonly j: number;
}

/** A story stage (mapRows.ts's StoryMap): its rows as the game has them, its theme, base ground, apron, buildings. */
export interface StoryMap {
  readonly theme: string;
  readonly base: string;
  readonly apron?: string;
  readonly rows: readonly string[];
  readonly buildings?: readonly BuildingPlacement[];
}

export type MapKey = string;

/** A sprite of the manifest (manifest.ts's SpriteDef). */
export interface SpriteDef {
  key: string;
  w: number;
  h: number;
  anchorX: number;
  anchorY: number;
  variants: number;
  file?: string;
}

export interface TerrainFrame {
  x: number;
  y: number;
  w: number;
  h: number;
  anchorX: number;
  anchorY: number;
}

/** The Green Zone's level (level1.ts's LEVEL_1): its id and its ASCII rows. */
export interface GreenZoneLevel {
  readonly id: number;
  readonly source: { readonly format: 'ascii'; readonly rows: readonly string[] };
  readonly [field: string]: unknown;
}

// ------------------------------------------------------------------------------------------------ the reads

/** A data file of the repository (`name` without .json), its value. */
function data(name: string, root = REPO_ROOT, readFile?: (path: string) => string): Record<string, unknown> {
  const rel = `${DATA_DIR}/${name}.json`;
  const text = readFile ? readFile(rel) : readFileSync(join(root, rel), 'utf8');
  return readDataText(text).value;
}

const tools = data('tools');

export const Ground = tools.Ground as {
  readonly Void: 0;
  readonly Grass: 1;
  readonly Path: 2;
  readonly TallGrass: 3;
  readonly Water: 4;
  readonly Forest: 5;
  readonly Floor: 6;
  readonly Stone: 7;
  readonly Sand: 8;
  readonly Snow: 9;
  readonly Deep: 10;
  readonly Wall: 11;
  readonly Dock: 12;
  readonly Carpet: 13;
};

/** The ASCII legend (tiles.ts's LEGEND). */
export const LEGEND = tools.LEGEND as Readonly<Record<string, LegendEntry>>;
export const PROP_INFO = tools.PROP_INFO as Record<PropKind, PropInfo>;
/** Sprite (manifest key) and variant count drawn for each prop kind. */
export const PROP_SPRITE = tools.PROP_SPRITE as Record<PropKind, { key: string; variants: number }>;
const WALKABLE: ReadonlySet<number> = new Set(tools.WALKABLE_GROUNDS as number[]);

/** Whether a character may stand on a ground (tiles.ts's isGroundWalkable). */
export function isGroundWalkable(g: Ground): boolean {
  return WALKABLE.has(g);
}

export const TILE_VARIANTS = tools.TILE_VARIANTS as Readonly<Record<string, number>>;
export const BAND_STRIP_KEYS = tools.BAND_STRIP_KEYS as readonly string[];
export const EXIT_LANDMARK_FRAME = tools.EXIT_LANDMARK_FRAME as { readonly w: number; readonly h: number; readonly anchorX: number; readonly anchorY: number };
export const EXIT_LANDMARK_FRAME_NAMES = tools.EXIT_LANDMARK_FRAME_NAMES as readonly string[];
/** Every frame of a zone's terrain atlas (terrainArt.ts's terrainArtworkFrames). */
export const terrainArtworkFrames = tools.TERRAIN_ARTWORK_FRAMES as Readonly<Record<string, TerrainFrame>>;

const catalogue = data('buildings');
export const CITY_KINDS = catalogue.CITY_KINDS as Readonly<Record<string, BuildingDef>>;
export const VENICE_KINDS = catalogue.VENICE_KINDS as Readonly<Record<string, BuildingDef>>;
/** Every building a map can place, every zone's (the city's first: buildings.ts's `{ ...CITY_KINDS, ...VENICE_KINDS }`). */
export const BUILDINGS: Readonly<Record<string, BuildingDef>> = { ...CITY_KINDS, ...VENICE_KINDS };

export const SPRITES = data('manifest').SPRITES as Readonly<Record<string, SpriteDef>>;

/** A map file's value as the StoryMap it holds: its own fields, the file's width, height and checksum left out. */
export function storyMapOf(value: Record<string, unknown>): StoryMap {
  const own: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(value)) if (k !== 'width' && k !== 'height' && k !== 'checksum') own[k] = v;
  return own as unknown as StoryMap;
}

/**
 * Every story stage (storyMaps.ts's STORY_MAPS) in its order (themes.json's STORY_MAP_KEYS): read from `root`, or with
 * `readFile` (a path relative to the root, such as godot/data/maps/city.json, to its text: another revision).
 */
export function storyMaps(root = REPO_ROOT, readFile?: (path: string) => string): Record<MapKey, StoryMap> {
  const keys = data('themes', root, readFile).STORY_MAP_KEYS as string[];
  const out: Record<string, StoryMap> = {};
  for (const key of keys) out[key] = storyMapOf(data(`maps/${key}`, root, readFile));
  return out;
}

/** The Green Zone's level (level1.ts's LEVEL_1, godot/data/levels/level1.json), from `root` or `readFile`. */
export function level1(root = REPO_ROOT, readFile?: (path: string) => string): GreenZoneLevel {
  return data('levels/level1', root, readFile).LEVEL_1 as GreenZoneLevel;
}

export const STORY_MAPS: Readonly<Record<MapKey, StoryMap>> = storyMaps();
export const LEVEL_1: GreenZoneLevel = level1();
