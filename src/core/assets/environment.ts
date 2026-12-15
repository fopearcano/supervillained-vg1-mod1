import type { AtlasEntry } from '.';
import type { Palette } from '../../systems/world/level';
import { PixelBuffer } from './pixelBuffer';
import { Ground } from '../../systems/world/tiles';
import { terrainArtworkFrames } from './terrainArt';
import { EXIT_LANDMARK_FRAME, EXIT_LANDMARK_FRAME_NAMES } from './environmentLandmarks';

/** Visual-only tile choices; ground types, props and collision stay in LevelData. */
export interface FloorDesign {
  environment: string;
  width: number;
  height: number;
  /** Row-major tile index -> native 32x16 floorArt_ atlas entry. */
  tiles: Readonly<Record<string, string>>;
}

interface FrameDef {
  x: number;
  y: number;
  w: number;
  h: number;
  anchorX: number;
  anchorY: number;
}

interface ZoneDef {
  image: string;
  terrain?: string;
  /**
   * The zone's buildings bigger than a tile (systems/world/buildings.ts), on an atlas of their own:
   * frames named by building kind, (a + b) * 16 px wide, anchored at the footprint's front vertex
   * at the bottom (anchorX = 16a, anchorY = h). Until their drawings are delivered (the art brief,
   * scripts/art/import_brief.py), each shows as its labelled block (placeholders/buildingArt.ts).
   */
  buildings?: { image: string; frames: Record<string, FrameDef> };
  frames: Record<string, FrameDef>;
  palette?: Partial<Palette>;
  /**
   * The frames of this zone (and of its terrain atlas) that are delivered drawings, the same in
   * both banks (scripts/art/import_brief.py writes it): the vibrant recolour leaves them as they are
   * (scripts/recolor_environment_atlases.py). The game does not read it.
   */
  delivered?: string[];
}

/**
 * A bank's delivered drawings of the exit thresholds (environmentLandmarks.ts), on an atlas of
 * their own: frames named `exit_<style>_<NE|NW>_<back|front>`, each exactly EXIT_LANDMARK_FRAME.
 * A piece it does not list is drawn in code; the manifest lists it only once its PNG is delivered.
 */
export interface LandmarksDef {
  image: string;
  frames: Record<string, FrameDef>;
}

interface EnvironmentManifest {
  version: 1;
  zones: Record<string, ZoneDef>;
  chapterThemes?: Record<string, Record<string, string>>;
  themeFallbacks?: Record<string, string>;
  floorDesigns?: Record<string, FloorDesign>;
  landmarks?: LandmarksDef;
}

export interface DeliveredFrame extends FrameDef {
  image: PixelBuffer;
}

/**
 * The environment art banks. `current` is the Color Ink delivery the game ships with
 * (public/environment-ink/); `new` is its vibrant v2 recolour on trial
 * (public/environment-ink-vibrant/: same frames, anchors, floors and alpha, other colours),
 * chosen by OPTIONS > ART, a temporary testing option (or `?art=new`).
 */
export type ArtBank = 'current' | 'new';
const BANK_DIRS: Record<ArtBank, string> = { current: 'environment-ink/', new: 'environment-ink-vibrant/' };

/** Everything one bank's manifest and atlases give, decoded once. */
interface BankState {
  /** Which bank (also tags its warnings: each bank reports its own problems). */
  readonly name: ArtBank;
  readonly framesByZone: Map<string, Map<string, DeliveredFrame>>;
  readonly terrainByZone: Map<string, AtlasEntry[]>;
  readonly buildingsByZone: Map<string, ReadonlyMap<string, DeliveredFrame>>;
  /** The delivered exit-threshold pieces (the bank's `landmarks` supplement), by frame name. */
  landmarks: ReadonlyMap<string, DeliveredFrame>;
  readonly palettesByZone: Map<string, Partial<Palette>>;
  readonly floorDesigns: Map<string, FloorDesign>;
  chapterThemes: Record<string, Record<string, string>>;
  themeFallbacks: Record<string, string>;
  preload?: Promise<void>;
}

const banks = new Map<ArtBank, BankState>();
/** The bank new stages are built from (it changes only once the other bank is loaded)... */
let active: ArtBank = 'current';
/** ...and the one last asked for. */
let wanted: ArtBank = 'current';
const warned = new Set<string>();
const warnings: string[] = [];

function bankState(which: ArtBank): BankState {
  let b = banks.get(which);
  if (!b) {
    b = { name: which, framesByZone: new Map(), terrainByZone: new Map(), buildingsByZone: new Map(), landmarks: new Map(), palettesByZone: new Map(), floorDesigns: new Map(), chapterThemes: {}, themeFallbacks: {} };
    banks.set(which, b);
  }
  return b;
}

/** The bank in use: also part of the level texture cache key (core/assets/build.ts). */
export function environmentArtBank(): ArtBank {
  return active;
}

export function hasEnvironmentArt(id: string | undefined): id is string {
  return id !== undefined && bankState(active).framesByZone.has(id);
}

export function environmentTerrain(palette: Palette): AtlasEntry[] {
  return palette.environment ? bankState(active).terrainByZone.get(palette.environment) ?? [] : [];
}

const NO_BUILDINGS: ReadonlyMap<string, DeliveredFrame> = new Map();

/** The drawings of the zone's buildings bigger than a tile (by kind), in the bank in use. */
export function environmentBuildings(palette: Palette): ReadonlyMap<string, DeliveredFrame> {
  return (palette.environment && bankState(active).buildingsByZone.get(palette.environment)) || NO_BUILDINGS;
}

/** The delivered exit-threshold pieces of the bank in use, by frame name (`exit_<style>_<orientation>_<part>`). */
export function environmentLandmarks(): ReadonlyMap<string, DeliveredFrame> {
  return bankState(active).landmarks;
}

/** Reports once (per bank) that the zone's buildings atlas lacks a building or draws it out of shape. */
export function warnBuildingShape(kind: string, missing: boolean): void {
  const why = missing ? 'not in the buildings atlas' : 'size or anchor differ from its footprint';
  warnOnce(`${active}:building:${kind}`, `${active} art, building '${kind}': ${why}; using a stand-in`);
}

/**
 * The bank last asked for (at boot or by OPTIONS > ART): the one in use, or the one being decoded
 * to replace it. OPTIONS shows this one, so `?art=` and the row always agree.
 */
export function wantedArtBank(): ArtBank {
  return wanted;
}

/**
 * The bank a visit starts with: `?art=new|current` in the address (screenshots, a quick look; not
 * saved) wins over the saved OPTIONS > ART choice (`Settings.newArt`).
 */
export function chosenArtBank(newArt: boolean, search = ''): ArtBank {
  const asked = new URLSearchParams(search).get('art');
  if (asked === 'new' || asked === 'current') return asked;
  return newArt ? 'new' : 'current';
}

function warnOnce(key: string, message: string): void {
  if (warned.has(key)) return;
  warned.add(key);
  warnings.push(message);
  console.warn(`[environment-ink] ${message}`);
}

export function environmentDiagnostics(): { bank: ArtBank; loadedZones: string[]; warnings: string[] } {
  return { bank: active, loadedZones: [...bankState(active).framesByZone.keys()], warnings: [...warnings] };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

const SWATCHES = new Set(['grass', 'tallGrass', 'path', 'water', 'forest', 'foliage', 'pollution', 'floor', 'stone', 'sand', 'snow', 'deep', 'wall', 'roof', 'cloth', 'dock', 'carpet']);
const HEX = /^#[0-9a-fA-F]{6}$/;
const FLOOR_FRAME = /^floorArt_[a-z][A-Za-z0-9_]*$/;

/** Optional design data can fail independently of the chapter art banks. */
function readFloorDesigns(raw: unknown, manifest: EnvironmentManifest, bank: BankState): void {
  if (raw === undefined) return;
  if (!isRecord(raw)) { warnOnce('floor:metadata', 'bad floorDesigns; using native ground choices'); return; }
  for (const [key, candidate] of Object.entries(raw)) {
    try {
      if (!/^[1-9][0-9]*:[a-zA-Z][a-zA-Z0-9_]*$/.test(key) || !isRecord(candidate)) throw new Error('invalid chapter/map key');
      const { environment, width, height, tiles } = candidate;
      if (typeof environment !== 'string' || !manifest.zones[environment]) throw new Error('unknown environment');
      if (typeof width !== 'number' || !Number.isSafeInteger(width) || width < 1 || typeof height !== 'number' || !Number.isSafeInteger(height) || height < 1 || !Number.isSafeInteger(width * height)) throw new Error('invalid dimensions');
      if (!isRecord(tiles)) throw new Error('invalid tile choices');
      const chapter = key.slice(0, key.indexOf(':'));
      if (!Object.values(manifest.chapterThemes?.[chapter] ?? {}).includes(environment)) throw new Error('environment is not selected by this chapter');
      const choices: Record<string, string> = {};
      for (const [index, name] of Object.entries(tiles)) {
        if (!/^(0|[1-9][0-9]*)$/.test(index) || !Number.isSafeInteger(Number(index)) || Number(index) >= width * height) throw new Error(`invalid tile index '${index}'`);
        if (typeof name !== 'string' || !FLOOR_FRAME.test(name)) throw new Error(`invalid floor frame '${String(name)}'`);
        const frame = manifest.zones[environment]!.frames[name];
        if (!frame || frame.w !== 32 || frame.h !== 16 || frame.anchorX !== 16 || frame.anchorY !== 0) throw new Error(`missing or non-native frame '${name}'`);
        choices[index] = name;
      }
      bank.floorDesigns.set(key, Object.freeze({ environment, width, height, tiles: Object.freeze(choices) }));
    } catch (error) {
      warnOnce(`${bank.name}:floor:${key}`, `${bank.name} art, ${key}: ${String(error)}; using native ground choices`);
    }
  }
}

/** A design is only valid for the exact current map dimensions and chapter art. */
export function floorDesignForMap(chapter: number, mapKey: string, palette: Palette, level: { width: number; height: number }): FloorDesign | undefined {
  const key = `${chapter}:${mapKey}`;
  const bank = bankState(active);
  const design = bank.floorDesigns.get(key);
  if (!design) return undefined;
  if (design.environment !== palette.environment || design.width !== level.width || design.height !== level.height || !bank.framesByZone.has(design.environment)) {
    warnOnce(`${bank.name}:floor:selection:${key}`, `${bank.name} art, ${key}: floor layout does not match the current map/art bank; using native ground choices`);
    return undefined;
  }
  return design;
}

/**
 * Preserve wet, tall, blocked and void ground cues even if authoring data is wrong. The one wall a
 * design may floor is a building's footprint (`underBuilding`: StoryMap.buildings): the ground under
 * it, which shows where its drawing leaves the footprint open (posts, an awning, a round tent, a
 * pole); a bare wall keeps its masonry.
 */
export function floorFrameForGround(design: FloorDesign | undefined, index: number, ground: Ground, underBuilding = false): string | undefined {
  if (!design || !Number.isInteger(index) || index < 0 || index >= design.width * design.height) return undefined;
  switch (ground) {
    case Ground.Grass: case Ground.Path: case Ground.Floor: case Ground.Stone:
    case Ground.Sand: case Ground.Snow: case Ground.Dock: case Ground.Carpet:
      return design.tiles[String(index)];
    case Ground.Wall:
      return underBuilding ? design.tiles[String(index)] : undefined;
    default:
      return undefined;
  }
}

/** Validate colours as well as geometry so malformed metadata cannot break fallback art. */
function parseManifest(raw: unknown): EnvironmentManifest {
  if (!isRecord(raw) || raw.version !== 1 || !isRecord(raw.zones) || !Object.keys(raw.zones).length) throw new Error('unsupported or malformed manifest');
  for (const [id, zone] of Object.entries(raw.zones)) {
    if (!isRecord(zone) || typeof zone.image !== 'string' || !/^[a-zA-Z0-9][a-zA-Z0-9_.-]*\.png$/.test(zone.image) || !isRecord(zone.frames) || !Object.keys(zone.frames).length) throw new Error(`bad zone '${id}'`);
    for (const [name, frame] of Object.entries(zone.frames)) {
      if (!isRecord(frame)) throw new Error(`bad frame '${id}/${name}'`);
      for (const k of ['x', 'y', 'w', 'h', 'anchorX', 'anchorY'] as const) {
        const v = frame[k];
        if (typeof v !== 'number' || !Number.isInteger(v) || v < 0) throw new Error(`bad ${k} in '${id}/${name}'`);
      }
      if ((frame.w as number) < 1 || (frame.h as number) < 1 || (frame.anchorX as number) > (frame.w as number) || (frame.anchorY as number) > (frame.h as number)) throw new Error(`empty frame or invalid anchor '${id}/${name}'`);
    }
    if (zone.palette !== undefined) {
      if (!isRecord(zone.palette)) throw new Error(`bad palette '${id}'`);
      for (const [name, value] of Object.entries(zone.palette)) {
        if (name === 'background') {
          if (typeof value !== 'string' || !HEX.test(value)) throw new Error(`bad palette '${id}/${name}'`);
          continue;
        }
        if ((!SWATCHES.has(name) && name !== 'flowers') || !Array.isArray(value) || (name === 'flowers' ? !value.length : value.length !== 3) || value.some((c: unknown) => typeof c !== 'string' || !HEX.test(c))) throw new Error(`bad palette '${id}/${name}'`);
      }
    }
  }
  const validateLookup = (value: unknown, name: string): void => {
    if (value === undefined) return;
    if (!isRecord(value)) throw new Error(`bad ${name}`);
    for (const [theme, id] of Object.entries(value)) if (typeof id !== 'string' || !(id in (raw.zones as Record<string, unknown>))) throw new Error(`bad atlas in '${name}/${theme}'`);
  };
  validateLookup(raw.themeFallbacks, 'themeFallbacks');
  if (raw.chapterThemes !== undefined) {
    if (!isRecord(raw.chapterThemes)) throw new Error('bad chapterThemes');
    for (const [chapter, lookup] of Object.entries(raw.chapterThemes)) validateLookup(lookup, `chapterThemes/${chapter}`);
  }
  return raw as unknown as EnvironmentManifest;
}

function clonePalette(palette: Palette): Palette {
  return Object.fromEntries(Object.entries(palette).map(([name, value]) => [name, Array.isArray(value) ? [...value] : value])) as unknown as Palette;
}

/** Same map can have its own opening, dream and homecoming colour identity. */
export function paletteForChapter(chapter: number, theme: string, fallback: Palette): Palette {
  const bank = bankState(active);
  const id = bank.chapterThemes[String(chapter)]?.[theme] ?? bank.themeFallbacks[theme] ?? fallback.environment;
  if (!id) return clonePalette(fallback);
  return clonePalette({ ...fallback, ...(bank.palettesByZone.get(id) ?? {}), environment: id });
}

async function decodeFrames(file: string, frames: Iterable<[string, FrameDef]>, manifestUrl: URL): Promise<Map<string, DeliveredFrame>> {
  const image = new Image();
  image.decoding = 'async';
  image.src = new URL(file, manifestUrl).href;
  await image.decode();
  const canvas = document.createElement('canvas');
  canvas.width = image.naturalWidth;
  canvas.height = image.naturalHeight;
  try {
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    if (!ctx) throw new Error('canvas 2D context unavailable');
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(image, 0, 0);
    const decoded = new Map<string, DeliveredFrame>();
    for (const [name, frame] of frames) {
      if (frame.x + frame.w > canvas.width || frame.y + frame.h > canvas.height) throw new Error(`frame '${name}' exceeds ${file}`);
      const rgba = ctx.getImageData(frame.x, frame.y, frame.w, frame.h);
      const buffer = new PixelBuffer(frame.w, frame.h);
      new Uint8ClampedArray(buffer.data.buffer).set(rgba.data);
      decoded.set(name, { ...frame, image: buffer });
    }
    return decoded;
  } finally {
    canvas.width = 0;
    canvas.height = 0;
  }
}

async function decodeTerrain(id: string, file: string, manifestUrl: URL, bank: BankState): Promise<void> {
  try {
    if (typeof file !== 'string' || !/^[a-zA-Z0-9][a-zA-Z0-9_.-]*\.png$/.test(file)) throw new Error('invalid terrain image');
    const frames = await decodeFrames(file, Object.entries(terrainArtworkFrames), manifestUrl);
    bank.terrainByZone.set(id, [...frames].map(([name, { image, anchorX, anchorY }]) => ({ name, image, anchorX, anchorY })));
  } catch (error) {
    warnOnce(`${bank.name}:terrain:${id}`, `${bank.name} art, ${id}: ${String(error)}; using its base environment art`);
  }
}

const PNG_NAME = /^[a-zA-Z0-9][a-zA-Z0-9_.-]*\.png$/;

/** A frame's rectangle and anchor: non-negative integers (`what` names it in the error). */
function frameDef(frame: unknown, what: string): FrameDef {
  if (!isRecord(frame)) throw new Error(`bad ${what}`);
  for (const k of ['x', 'y', 'w', 'h', 'anchorX', 'anchorY'] as const) {
    const v = frame[k];
    if (typeof v !== 'number' || !Number.isInteger(v) || v < 0) throw new Error(`bad ${k} in ${what}`);
  }
  return frame as unknown as FrameDef;
}

/**
 * A bank's `landmarks` supplement, checked (pure: tests/landmarkArt.test.ts): its image, and the
 * frames it may use. A frame with an unknown name or out of the threshold's contract (the size and
 * anchor of EXIT_LANDMARK_FRAME) is left out and named in `problems`; its piece stays drawn in code.
 */
export function parseLandmarks(def: unknown): { image: string; frames: [string, FrameDef][]; problems: string[] } {
  if (!isRecord(def) || typeof def.image !== 'string' || !PNG_NAME.test(def.image) || !isRecord(def.frames)) throw new Error('invalid landmarks atlas');
  const frames: [string, FrameDef][] = [];
  const problems: string[] = [];
  for (const [name, raw] of Object.entries(def.frames)) {
    try {
      if (!EXIT_LANDMARK_FRAME_NAMES.includes(name)) throw new Error(`unknown landmark frame '${name}'`);
      const frame = frameDef(raw, `landmark '${name}'`);
      const { w, h, anchorX, anchorY } = EXIT_LANDMARK_FRAME;
      if (frame.w !== w || frame.h !== h || frame.anchorX !== anchorX || frame.anchorY !== anchorY) throw new Error(`landmark '${name}' is not ${w} x ${h} anchored at (${anchorX}, ${anchorY})`);
      frames.push([name, frame]);
    } catch (error) {
      problems.push(error instanceof Error ? error.message : String(error));
    }
  }
  return { image: def.image, frames, problems };
}

async function decodeLandmarks(def: unknown, manifestUrl: URL, bank: BankState): Promise<void> {
  try {
    const { image, frames, problems } = parseLandmarks(def);
    for (const problem of problems) warnOnce(`${bank.name}:landmarks:${problem}`, `${bank.name} art, landmarks: ${problem}; drawing that piece in code`);
    bank.landmarks = await decodeFrames(image, frames, manifestUrl);
  } catch (error) {
    warnOnce(`${bank.name}:landmarks`, `${bank.name} art, landmarks: ${String(error)}; drawing the thresholds in code`);
  }
}

/**
 * A zone's `buildings` supplement, checked (pure): its image and frames, or an error for the whole
 * supplement (its buildings then show as their blocks). Each drawing's shape is checked against its
 * footprint where the stage builds it (core/assets/build.ts, buildBuildingTextures).
 */
export function parseBuildings(def: unknown): { image: string; frames: [string, FrameDef][] } {
  if (!isRecord(def) || typeof def.image !== 'string' || !PNG_NAME.test(def.image) || !isRecord(def.frames)) throw new Error('invalid buildings atlas');
  const frames: [string, FrameDef][] = [];
  for (const [name, frame] of Object.entries(def.frames)) {
    if (!/^[a-zA-Z][a-zA-Z0-9]*$/.test(name) || !isRecord(frame)) throw new Error(`bad building frame '${name}'`);
    frames.push([name, frameDef(frame, `building '${name}'`)]);
  }
  return { image: def.image, frames };
}

async function decodeBuildings(id: string, def: unknown, manifestUrl: URL, bank: BankState): Promise<void> {
  try {
    const { image, frames } = parseBuildings(def);
    bank.buildingsByZone.set(id, await decodeFrames(image, frames, manifestUrl));
  } catch (error) {
    warnOnce(`${bank.name}:buildings:${id}`, `${bank.name} art, ${id}: ${String(error)}; using stand-ins for its buildings`);
  }
}

/**
 * Decode a bank once (at asynchronous boot, or when OPTIONS > ART changes) and make it the one new
 * stages are built from; World and level texture construction stay synchronous. Without an
 * argument: the bank in use. The switch happens only once the bank is decoded, so a stage built
 * meanwhile still has a complete bank.
 */
export async function preloadEnvironmentArt(which: ArtBank = wanted): Promise<void> {
  wanted = which;
  const bank = bankState(which);
  bank.preload ??= loadBank(which, bank);
  await bank.preload;
  // Switched back and forth quickly: the last bank asked for wins, whichever loads last.
  if (wanted === which) active = which;
}

async function loadBank(which: ArtBank, bank: BankState): Promise<void> {
  const url = new URL(`${BANK_DIRS[which]}manifest.json`, document.baseURI);
  try {
    const response = await fetch(url);
    if (!response.ok) throw new Error(`manifest HTTP ${response.status}`);
    const manifest = parseManifest(await response.json());
    bank.chapterThemes = manifest.chapterThemes ?? {};
    bank.themeFallbacks = manifest.themeFallbacks ?? {};
    readFloorDesigns(manifest.floorDesigns, manifest, bank);
    // Only a supplement the manifest lists is fetched: no request for a file not delivered.
    const landmarks = manifest.landmarks === undefined ? undefined : decodeLandmarks(manifest.landmarks, url, bank);
    for (const [id, zone] of Object.entries(manifest.zones)) bank.palettesByZone.set(id, zone.palette ?? {});
    await Promise.all(Object.entries(manifest.zones).map(async ([id, zone]) => {
      const terrain = zone.terrain === undefined ? undefined : decodeTerrain(id, zone.terrain, url, bank);
      const buildings = zone.buildings === undefined ? undefined : decodeBuildings(id, zone.buildings, url, bank);
      try { bank.framesByZone.set(id, await decodeFrames(zone.image, Object.entries(zone.frames), url)); }
      catch (error) { warnOnce(`${which}:load:${id}`, `${which} art, ${id}: ${String(error)}; using generated art for this zone`); }
      await terrain;
      await buildings;
    }));
    await landmarks;
    console.info(`[environment-ink] ${which} art: loaded ${bank.framesByZone.size}/${Object.keys(manifest.zones).length} delivered zones`);
  } catch (error) {
    warnOnce(`${which}:manifest`, `${which} art: ${String(error)}; using generated environment art`);
  }
}

/** Only replace existing native frames; geometry and gameplay footprints remain authoritative. */
export function withEnvironmentArt(palette: Palette, entries: AtlasEntry[]): AtlasEntry[] {
  const id = palette.environment;
  if (!id) return entries;
  const bank = bankState(active);
  const delivered = bank.framesByZone.get(id);
  if (!delivered) {
    warnOnce(`${bank.name}:missing:${id}`, `${bank.name} art: no delivered atlas for '${id}'; using generated art`);
    return entries;
  }
  const missing: string[] = [];
  const result = entries.map((entry): AtlasEntry => {
    const frame = delivered.get(entry.name);
    if (!frame) { missing.push(entry.name); return entry; }
    if (frame.w !== entry.image.w || frame.h !== entry.image.h || frame.anchorX !== entry.anchorX || frame.anchorY !== entry.anchorY) {
      warnOnce(`${bank.name}:shape:${id}:${entry.name}`, `${bank.name} art, ${id}/${entry.name}: dimensions or anchor differ from the game contract; using generated frame`);
      return entry;
    }
    return { ...entry, image: frame.image };
  });
  if (missing.length) warnOnce(`${bank.name}:partial:${id}`, `${bank.name} art, ${id}: atlas lacks ${missing.join(', ')}; using generated art for those frames`);
  // Extra authored floor frames have their own namespace and exactly the ground contract.
  const names = new Set(result.map((entry) => entry.name));
  for (const [name, frame] of delivered) {
    if (!FLOOR_FRAME.test(name) || names.has(name)) continue;
    if (frame.w !== 32 || frame.h !== 16 || frame.anchorX !== 16 || frame.anchorY !== 0) {
      warnOnce(`${bank.name}:floor:shape:${id}:${name}`, `${bank.name} art, ${id}/${name}: non-native floor frame; ignoring it`);
      continue;
    }
    result.push({ name, image: frame.image, anchorX: 16, anchorY: 0 });
  }
  return result;
}
