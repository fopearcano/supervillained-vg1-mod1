/**
 * The placeholder bake and the texture registry's record (docs/godot-port/phases/03-assets-audio.md, step C; the
 * session's design, "The placeholder bake"). Runs in the booted TS game's page (Playwright Chromium, the harness),
 * imported by scripts/godot/bake_art.mjs (the PNG pages and index.json under godot/art-baked/placeholders/) and by
 * scripts/godot/dump/assets.dump.ts (the registry fixtures under godot/tests/fixtures/assets/). Nothing in src/ changes:
 * the real TS builds run with a few methods patched for the run and put back after.
 *
 * What runs, in this order (the order is the bake's: each unique drawing gets the next image index when first met):
 * - `buildGlobalTextures` for the full game in bank `current`, then in bank `new` (asserted to register the same), then
 *   the Green Zone edition's boot (`EDITION_BOOT`: the walk's cast, the story items drawn; in both banks, asserted the
 *   same), each on an emptied registry as a fresh boot sees it (the RUN icon is loaded only when the registry lacks it);
 * - the One-Dog Band's drawings, made on first use and never registered (`BAND_ART` of bandArt.ts, `worldArt` of
 *   bandWorldArt.ts over `WORLD_FRAMES`): `bandArt:<key>_<frame>`, `bandWorld:<thing>_<frame>`, those not delivered;
 * - `ensureCharacters([key])` for every CHARACTERS key (the boot's characters are the boot's: already built);
 * - for each bank (`current`, `new`) and each palette the game uses (the Green Zone's `paletteForChapter(1, 'greenzone',
 *   LEVEL_1.palette)`, then `paletteForChapter(ch, theme, THEMES[theme])` for ch 1..8 and every THEMES key), once per
 *   distinct palette: `buildLevelTextures(pal)` (the level page and the landmarks page);
 * - then, for each of those palettes again, every drawing `buildLevelTextures` makes in it, delivered or not (the port
 *   makes each entry from its drawing before `withEnvironmentArt` puts the delivered frames in their place, as the TS
 *   does): `buildLevelTextures` of the palette without its `environment` key (no drawing reads it; with no zone,
 *   `withEnvironmentArt` keeps every drawing and `environmentTerrain` adds nothing), recorded under the real palette's
 *   key (a name the real build also drew must be the same drawing: asserted). These come after every real build, so the
 *   drawings met before keep their image index and place (the registry fixtures record only the real builds);
 * - for each bank and each zone whose buildings a map places, `buildBuildingTextures` of every kind of that zone (with
 *   LEVEL_1's palette: what it registers depends on the zone and the bank only); the labelled blocks are not baked
 *   (the port draws them: godot/src/core/assets/placeholders/building_art.gd), the fixtures say "block".
 *
 * How a registered texture is told apart: `textures.set` records each name and its texture; `Assets.load` records each
 * loaded url's TextureSource (a frame of a loaded file: url, frame, trim, orig); `PixelBuffer.prototype.toCanvas`
 * records each canvas's PixelBuffer (an atlas page) and `.blit` what was blitted where; a piece of a packed page is a
 * delivered frame when its source PixelBuffer is one the environment module hands out (`withEnvironmentArt`,
 * `environmentTerrain`, `environmentLandmarks`, `environmentBuildings`, by object identity: its file and rectangle from
 * the bank's manifest.json and terrainArt's `terrainArtworkFrames`), else a drawing, baked: its pixels are the page's
 * (what the TS texture holds: the drawing with its fully transparent pixels cleared), deduplicated by size and RGBA.
 *
 * The drawings are shelf-packed, in first-use order, with a 1 px gap (as `packAtlas` leaves, from (1, 1)), into pages
 * 1024 px wide and at most 1024 high, each as high as the next power of two of what it uses.
 *
 * The page's state is put back after the run: the registry's names as they were (names it lacked keep what the run
 * gave them), the art bank in use; sources the run did not make are never destroyed (`buildLevelTextures` destroys
 * the atlases of the palettes before the last two: the booted title's are kept).
 */
import { Assets, TextureSource, type Texture } from 'pixi.js';
import { textures, TextureRegistry } from '../../../src/core/assets/index';
import { PixelBuffer } from '../../../src/core/assets/pixelBuffer';
import { buildBuildingTextures, buildGlobalTextures, buildLevelTextures, ensureCharacters } from '../../../src/core/assets/build';
import {
  environmentArtBank,
  environmentBuildings,
  environmentLandmarks,
  environmentTerrain,
  paletteForChapter,
  preloadEnvironmentArt,
  withEnvironmentArt,
  type ArtBank,
} from '../../../src/core/assets/environment';
import { terrainArtworkFrames } from '../../../src/core/assets/terrainArt';
import { CHARACTERS, textureName, type AnimName, type CharacterDef } from '../../../src/core/assets/manifest';
import { DIRS8 } from '../../../src/core/math/projection';
import { THEMES, STORY_MAPS } from '../../../src/content/maps/storyMaps';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { EDITION_BOOT } from '../../../src/greenZoneEdition';
import { BAND_ART } from '../../../src/ui/story/band/bandArt';
import { WORLD_FRAMES, worldArt, type WorldThing } from '../../../src/ui/story/band/bandWorldArt';
import { BUILDINGS, type BuildingKind } from '../../../src/systems/world/buildings';
import type { Palette } from '../../../src/systems/world/level';
// FNV-1a, 32 bits, over bytes: the palette keys and the drawings' buckets (Godot computes the same).
import { fnv1a } from '../dump/_lib';

/** The art banks' folders under public/ (environment.ts, BANK_DIRS), copied to res://art/ by sync_art.py. */
const BANK_DIRS: Record<ArtBank, string> = { current: 'environment-ink/', new: 'environment-ink-vibrant/' };
const BANKS: readonly ArtBank[] = ['current', 'new'];
export const PAGE_DIR = 'godot/art-baked/placeholders';
const PAGE_RES = 'res://art-baked/placeholders';
const PAGE_W = 1024;
const PAGE_MAX_H = 1024;
const GAP = 1;
const SOURCE = 'scripts/godot/bake/placeholders.ts (src/core/assets/build.ts, placeholders/*, environmentLandmarks.ts, ui/story/band/bandArt.ts, bandWorldArt.ts)';

/**
 * A registered texture, as the registry fixtures hold it: [file, x, y, w, h, anchorX, anchorY] (+ [ox, oy, cellW,
 * cellH] for a trimmed frame); file a res:// path. A drawing's place is known once every drawing is packed: until then
 * its file is the image index (a number).
 */
type Entry = [file: string | number, x: number, y: number, w: number, h: number, ax: number, ay: number, ...trim: number[]];

export interface BakePage {
  name: string;
  width: number;
  height: number;
  /** The page's RGBA (straight alpha), base64; only when asked for (`pixels`). */
  rgba?: string;
}

export interface BakeResult {
  pages: BakePage[];
  /** godot/art-baked/placeholders/index.json, as written. */
  index: string;
  /** The registry fixtures' cases (godot/tests/fixtures/assets/). */
  registry: {
    boot: Record<string, Entry>;
    bootGreenzone: Record<string, Entry>;
    casts: Record<string, Record<string, Entry>>;
    levels: { bank: ArtBank; key: string; entries: Record<string, Entry> }[];
    buildings: { bank: ArtBank; zone: string; entries: Record<string, Entry | 'block'> }[];
    palettes: { key: string; palette: string; uses: string[] }[];
  };
  stats: Record<string, unknown>;
}

// ---- small helpers ------------------------------------------------------------------------------------------------

/** By code point (the keys are ASCII: the same as UTF-16 order). */
const byCodePoint = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);

/**
 * A value's canonical JSON: object keys sorted by code point at every level, arrays in order, no spaces, the string
 * escapes of JSON.stringify (keys holding undefined left out, as JSON.stringify does).
 */
export function canonicalJson(v: unknown): string {
  if (Array.isArray(v)) return `[${v.map((x) => canonicalJson(x === undefined ? null : x)).join(',')}]`;
  if (v && typeof v === 'object') {
    const o = v as Record<string, unknown>;
    const keys = Object.keys(o).filter((k) => o[k] !== undefined).sort(byCodePoint);
    return `{${keys.map((k) => `${JSON.stringify(k)}:${canonicalJson(o[k])}`).join(',')}}`;
  }
  return JSON.stringify(v);
}

/** A palette's key: 8 lower-case hex digits of FNV-1a over the UTF-8 bytes of its canonical JSON. */
export function paletteKey(canonical: string): string {
  return fnv1a(new TextEncoder().encode(canonical)).toString(16).padStart(8, '0');
}

/** A default anchor (a fraction of the cell) back in pixels; it must come out whole. */
function anchorPx(fraction: number, size: number, what: string): number {
  const v = fraction * size;
  const r = Math.round(v);
  if (Math.abs(v - r) > 1e-9) throw new Error(`bake: ${what}: anchor ${fraction} x ${size} = ${v} is not a whole pixel`);
  return r;
}

/** A public-relative url (as the TS loads it) as its res:// path (sync_art.py copies public/ into res://art/). */
function artPath(url: string): string {
  const u = url.replace(/^\.?\//, '');
  if (!u || u.includes('..') || u.includes(':') || u.includes('?')) throw new Error(`bake: unexpected art url '${url}'`);
  return `res://art/${u}`;
}

function toBase64(bytes: Uint8Array): string {
  let text = '';
  for (let k = 0; k < bytes.length; k += 0x8000) text += String.fromCharCode(...bytes.subarray(k, k + 0x8000));
  return btoa(text);
}

function nextPow2(v: number): number {
  let p = 1;
  while (p < v) p <<= 1;
  return p;
}

// ---- the drawings, deduplicated -----------------------------------------------------------------------------------

interface Image {
  w: number;
  h: number;
  rgba: Uint8Array;
  /** Who met it first (the contact sheet, the report). */
  first: string;
}

class Drawings {
  readonly images: Image[] = [];
  private readonly buckets = new Map<string, number[]>();

  /** The image index of these pixels (a new one if no image of this size has them). */
  add(w: number, h: number, rgba: Uint8Array, first: string): number {
    const key = `${w}x${h}:${fnv1a(rgba)}`;
    const bucket = this.buckets.get(key) ?? [];
    for (const k of bucket) {
      const im = this.images[k]!;
      if (im.rgba.length === rgba.length && im.rgba.every((b, i) => b === rgba[i])) return k;
    }
    bucket.push(this.images.length);
    this.buckets.set(key, bucket);
    this.images.push({ w, h, rgba, first });
    return this.images.length - 1;
  }
}

// ---- the run's records (the patches) ------------------------------------------------------------------------------

interface Blit {
  src: PixelBuffer;
  x: number;
  y: number;
  flipX: boolean;
}

interface DeliveredPlace {
  file: string;
  x: number;
  y: number;
  w: number;
  h: number;
}

class Recorder {
  /** What was blitted into each buffer (an atlas page's entries). */
  readonly blits = new WeakMap<PixelBuffer, Blit[]>();
  /** Each canvas made by `toCanvas` during the run, and the buffer it shows. */
  readonly canvases = new WeakMap<object, PixelBuffer>();
  /** Each TextureSource `Assets.load` answered during the run, and its url. */
  readonly loaded = new Map<object, string>();
  /** The delivered frames the environment module hands out (both banks), by identity. */
  readonly delivered = new Map<PixelBuffer, DeliveredPlace>();
  /** The `textures.set` calls of the current recording (null: not recording). */
  sets: Array<[string, Texture]> | null = null;
  private readonly undo: Array<() => void> = [];

  install(): void {
    const rec = this;
    const proto = PixelBuffer.prototype;
    const blit = proto.blit;
    const toCanvas = proto.toCanvas;
    proto.blit = function (this: PixelBuffer, src: PixelBuffer, dx: number, dy: number, flipX = false): void {
      let list = rec.blits.get(this);
      if (!list) rec.blits.set(this, (list = []));
      list.push({ src, x: dx, y: dy, flipX });
      blit.call(this, src, dx, dy, flipX);
    };
    proto.toCanvas = function (this: PixelBuffer): HTMLCanvasElement {
      const canvas = toCanvas.call(this);
      rec.canvases.set(canvas, this);
      return canvas;
    };
    this.undo.push(() => {
      proto.blit = blit;
      proto.toCanvas = toCanvas;
    });

    // The registry instance's `set` (an own property over the class's method, deleted after).
    const reg = textures as unknown as Record<string, unknown>;
    if (Object.prototype.hasOwnProperty.call(reg, 'set')) throw new Error('bake: textures.set is already patched');
    reg.set = function (this: TextureRegistry, name: string, tex: Texture): void {
      rec.sets?.push([name, tex]);
      TextureRegistry.prototype.set.call(this, name, tex);
    };
    this.undo.push(() => delete reg.set);

    // Assets.load: each loaded url's TextureSource (the Assets cache answers the boot's loads with the same source).
    const assets = Assets as unknown as Record<string, unknown>;
    const ownLoad = Object.prototype.hasOwnProperty.call(assets, 'load');
    const load = Assets.load.bind(Assets) as (urls: unknown, onProgress?: unknown) => Promise<unknown>;
    const before = assets.load;
    assets.load = async function (urls: unknown, onProgress?: unknown): Promise<unknown> {
      const r = await load(urls, onProgress);
      if (typeof urls === 'string' && r && typeof r === 'object' && 'source' in r) rec.loaded.set((r as Texture).source, urls);
      return r;
    };
    this.undo.push(() => {
      if (ownLoad) assets.load = before;
      else delete assets.load;
    });

    // Sources the run did not make are never destroyed (buildLevelTextures drops the atlases of older palettes).
    const destroy = TextureSource.prototype.destroy;
    TextureSource.prototype.destroy = function (this: TextureSource): void {
      if (this.resource && rec.canvases.has(this.resource as object)) destroy.call(this);
    };
    this.undo.push(() => {
      TextureSource.prototype.destroy = destroy;
    });
  }

  uninstall(): void {
    while (this.undo.length) this.undo.pop()!();
  }

  /** Runs `fn`, recording every `textures.set`: the names in first-set order, each with its last texture. */
  async record(fn: () => unknown): Promise<Map<string, Texture>> {
    this.sets = [];
    try {
      await fn();
      const out = new Map<string, Texture>();
      for (const [name, tex] of this.sets) out.set(name, tex);
      return out;
    } finally {
      this.sets = null;
    }
  }
}

// ---- the run --------------------------------------------------------------------------------------------------------

/** The texture registry's private map (TS `private` is not private at run time). */
function registryMap(): Map<string, Texture> {
  return (textures as unknown as { map: Map<string, Texture> }).map;
}

/** Every texture name a character can register: each anim x direction x frame, and its dialogue face. */
function characterNames(def: CharacterDef): Set<string> {
  const names = new Set<string>();
  for (const [anim, ad] of Object.entries(def.anims) as Array<[AnimName, { frames: number }]>) {
    for (const dir of DIRS8) for (let f = 0; f < ad.frames; f++) names.add(textureName(def.key, anim, dir, f));
  }
  names.add(`${def.key}_portrait`);
  return names;
}

interface EnvManifest {
  zones: Record<string, { image: string; terrain?: string; buildings?: { image: string; frames: Record<string, { x: number; y: number; w: number; h: number }> }; frames: Record<string, { x: number; y: number; w: number; h: number; anchorX: number; anchorY: number }> }>;
  landmarks?: { image: string; frames: Record<string, unknown> };
}

async function fetchManifest(bank: ArtBank): Promise<EnvManifest> {
  const res = await fetch(new URL(`${BANK_DIRS[bank]}manifest.json`, document.baseURI));
  if (!res.ok) throw new Error(`bake: ${BANK_DIRS[bank]}manifest.json: HTTP ${res.status}`);
  return (await res.json()) as EnvManifest;
}

/** The bank's delivered frames as the environment module hands them out (the bank must be the one in use). */
function noteDelivered(rec: Recorder, bank: ArtBank, manifest: EnvManifest): number {
  const dir = BANK_DIRS[bank];
  let n = 0;
  const note = (image: PixelBuffer, place: DeliveredPlace): void => {
    const had = rec.delivered.get(image);
    if (had && canonicalJson(had) !== canonicalJson(place)) throw new Error(`bake: one delivered frame at two places (${had.file}, ${place.file})`);
    if (!had) n++;
    rec.delivered.set(image, place);
  };
  for (const [id, zone] of Object.entries(manifest.zones)) {
    const pal = { environment: id } as Palette;
    // A probe entry of each frame at its own size and anchor: withEnvironmentArt hands back the delivered drawing.
    const probe = Object.entries(zone.frames).map(([name, f]) => ({ name, image: { w: f.w, h: f.h } as PixelBuffer, anchorX: f.anchorX, anchorY: f.anchorY }));
    const got = withEnvironmentArt(pal, probe);
    got.forEach((e, k) => {
      if (k < probe.length && e.image !== probe[k]!.image) {
        const f = zone.frames[e.name]!;
        note(e.image, { file: artPath(dir + zone.image), x: f.x, y: f.y, w: f.w, h: f.h });
      }
    });
    for (const e of environmentTerrain(pal)) {
      const f = terrainArtworkFrames[e.name];
      if (!f || !zone.terrain) throw new Error(`bake: ${bank} ${id}: terrain frame '${e.name}' unknown`);
      note(e.image, { file: artPath(dir + zone.terrain), x: f.x, y: f.y, w: f.w, h: f.h });
    }
    for (const [kind, f] of environmentBuildings(pal)) {
      if (!zone.buildings) throw new Error(`bake: ${bank} ${id}: building '${kind}' without a buildings atlas`);
      note(f.image, { file: artPath(dir + zone.buildings.image), x: f.x, y: f.y, w: f.w, h: f.h });
    }
  }
  for (const [, f] of environmentLandmarks()) {
    if (!manifest.landmarks) throw new Error(`bake: ${bank}: landmark frames without a landmarks atlas`);
    note(f.image, { file: artPath(dir + manifest.landmarks.image), x: f.x, y: f.y, w: f.w, h: f.h });
  }
  return n;
}

/** Whether this page has run the bake (once per page: see `bakePlaceholders`). */
let baked = false;

/**
 * The bake: runs the builds in the booted page and returns the pages (their pixels when `pixels`), index.json's text
 * and the registry fixtures' cases. Once per page: the band's drawings, cached by their modules on first use, are told
 * apart by the canvases this run makes, and build.ts keeps the characters it built (a second run would find neither).
 */
export async function bakePlaceholders({ pixels = false }: { pixels?: boolean } = {}): Promise<BakeResult> {
  if (baked) throw new Error('bake: bakePlaceholders runs once per page (open a fresh page for another run)');
  baked = true;
  const rec = new Recorder();
  const drawings = new Drawings();
  const map = registryMap();
  const snapshot = new Map(map);
  const bank0 = environmentArtBank();
  const stats: Record<string, unknown> = {};

  /** A registered texture as an Entry (a drawing: its image index in place of the file). */
  const resolve = (name: string, tex: Texture, bake = true): Entry | 'drawing' => {
    const f = tex.frame;
    const orig = tex.orig;
    const trim = tex.trim;
    const ax = anchorPx(tex.defaultAnchor?.x ?? 0, orig.width, name);
    const ay = anchorPx(tex.defaultAnchor?.y ?? 0, orig.height, name);
    const url = rec.loaded.get(tex.source);
    if (url !== undefined) {
      const e: Entry = [artPath(url), f.x, f.y, f.width, f.height, ax, ay];
      if (trim) e.push(trim.x, trim.y, orig.width, orig.height);
      else if (orig.width !== f.width || orig.height !== f.height) throw new Error(`bake: '${name}': untrimmed but its cell is not its frame`);
      return e;
    }
    if (trim) throw new Error(`bake: '${name}': a trimmed texture on a packed page`);
    const page = rec.canvases.get(tex.source.resource as object);
    if (!page) throw new Error(`bake: '${name}': its texture is neither a loaded file nor a page packed during the run`);
    const blit = (rec.blits.get(page) ?? []).find((b) => !b.flipX && b.x === f.x && b.y === f.y && b.src.w === f.width && b.src.h === f.height);
    if (!blit) throw new Error(`bake: '${name}': no entry blitted at (${f.x}, ${f.y}) ${f.width} x ${f.height} of its page`);
    const place = rec.delivered.get(blit.src);
    if (place) return [place.file, place.x, place.y, place.w, place.h, ax, ay];
    if (!bake) return 'drawing';
    // A drawing: the page's pixels (the entry blitted over a cleared page: fully transparent pixels are 0).
    const bytes = new Uint8Array(page.data.buffer, page.data.byteOffset, page.data.byteLength);
    const rgba = new Uint8Array(f.width * f.height * 4);
    for (let y = 0; y < f.height; y++) rgba.set(bytes.subarray(((f.y + y) * page.w + f.x) * 4, ((f.y + y) * page.w + f.x + f.width) * 4), y * f.width * 4);
    return [drawings.add(f.width, f.height, rgba, name), 0, 0, f.width, f.height, ax, ay];
  };
  const resolveAll = (got: Map<string, Texture>, what: string): Record<string, Entry> => {
    if (!got.size) throw new Error(`bake: ${what} registered nothing (a cache kept it from building?)`);
    const out: Record<string, Entry> = {};
    for (const [name, tex] of got) out[name] = resolve(name, tex) as Entry;
    return out;
  };
  /** A fresh boot: the registry emptied first (the RUN icon is loaded only when it lacks it). */
  const boot = async (what: string, fn: () => Promise<void>): Promise<Record<string, Entry>> => {
    map.clear();
    return resolveAll(await rec.record(fn), what);
  };

  rec.install();
  try {
    // The banks' delivered frames, by identity (each bank's while it is the one in use).
    for (const bank of BANKS) {
      await preloadEnvironmentArt(bank);
      stats[`delivered_${bank}`] = noteDelivered(rec, bank, await fetchManifest(bank));
    }

    // The boots.
    const bootCurrent = await boot('the boot (current)', () => buildGlobalTextures('current'));
    const afterBoot = new Map(map);
    const bootNew = await boot('the boot (new)', () => buildGlobalTextures('new'));
    // The same names and sources (the order of the loaded sheets' names follows their loads: compared by name).
    if (canonicalJson(bootNew) !== canonicalJson(bootCurrent)) {
      const differ = [...new Set([...Object.keys(bootCurrent), ...Object.keys(bootNew)])].filter((n) => canonicalJson(bootCurrent[n]) !== canonicalJson(bootNew[n]));
      throw new Error(`bake: the boot registers other textures in bank new: ${differ.slice(0, 20).join(', ')}`);
    }
    const bootEdition = await boot('the Green Zone edition boot', () => buildGlobalTextures('current', EDITION_BOOT));
    const bootEditionNew = await boot('the Green Zone edition boot (new)', () => buildGlobalTextures('new', EDITION_BOOT));
    if (canonicalJson(bootEditionNew) !== canonicalJson(bootEdition)) throw new Error('bake: the edition boot registers other textures in bank new');
    // The registry as the full game's boot leaves it, for what follows (the band's delivered strips among it).
    map.clear();
    for (const [k, v] of afterBoot) map.set(k, v);
    const band = bakeBand(rec, drawings);

    // The characters: each one's names (the boot's characters were built by the boot).
    const defs = Object.values(CHARACTERS as Record<string, CharacterDef>);
    const allCharacterNames = new Set<string>();
    const casts: Record<string, Record<string, Entry>> = {};
    for (const def of defs) {
      const names = characterNames(def);
      for (const n of names) allCharacterNames.add(n);
      let got: Record<string, Entry>;
      const fromBoot = Object.entries(bootCurrent).filter(([n]) => names.has(n));
      if (fromBoot.length) {
        got = Object.fromEntries(fromBoot);
      } else {
        got = resolveAll(await rec.record(() => ensureCharacters([def.key])), `ensureCharacters(['${def.key}'])`);
        const stray = Object.keys(got).filter((n) => !names.has(n));
        if (stray.length) throw new Error(`bake: ensureCharacters(['${def.key}']) registered other names: ${stray.slice(0, 10).join(', ')}`);
      }
      const lacking = [...names].filter((n) => !n.endsWith('_portrait') && !(n in got));
      if (lacking.length) throw new Error(`bake: ${def.key} lacks ${lacking.slice(0, 10).join(', ')}`);
      casts[def.key] = got;
    }
    const withoutCharacters = (r: Record<string, Entry>): Record<string, Entry> =>
      Object.fromEntries(Object.entries(r).filter(([n]) => !allCharacterNames.has(n)));
    // The edition's characters are the full game's (the same delivered sheets).
    for (const [n, e] of Object.entries(bootEdition)) {
      if (allCharacterNames.has(n) && canonicalJson(e) !== canonicalJson(bootCurrent[n])) throw new Error(`bake: the edition's '${n}' differs from the full game's`);
    }

    // The palettes: each bank's, once per distinct palette.
    const palettes = new Map<string, { key: string; palette: string; uses: string[] }>();
    const levels: BakeResult['registry']['levels'] = [];
    const levelNames = new Map<string, Record<string, number>>();
    /** Each palette built, for its every-drawing build (after the real ones). */
    const everyDrawing: Array<{ bank: ArtBank; key: string; pal: Palette }> = [];
    let nonce = 0;
    for (const bank of BANKS) {
      await preloadEnvironmentArt(bank);
      const list: Array<{ pal: Palette; use: string }> = [{ pal: paletteForChapter(1, 'greenzone', LEVEL_1.palette), use: `${bank} 1:greenzone (LEVEL_1)` }];
      for (let ch = 1; ch <= 8; ch++) {
        for (const theme of Object.keys(THEMES) as Array<keyof typeof THEMES>) list.push({ pal: paletteForChapter(ch, theme, THEMES[theme]), use: `${bank} ${ch}:${theme}` });
      }
      const built = new Set<string>();
      for (const { pal, use } of list) {
        const canonical = canonicalJson(pal);
        const key = paletteKey(canonical);
        const known = palettes.get(key);
        if (known && known.palette !== canonical) throw new Error(`bake: two palettes share the key ${key}`);
        if (!known) palettes.set(key, { key, palette: canonical, uses: [use] });
        else known.uses.push(use);
        if (built.has(key)) continue;
        built.add(key);
        let got = await rec.record(() => buildLevelTextures(pal));
        if (!got.size) {
          // The palette was the last one built (the booted title's): build another first, then this one again.
          buildLevelTextures({ ...pal, bakeNonce: ++nonce } as unknown as Palette);
          got = await rec.record(() => buildLevelTextures(pal));
        }
        const entries = resolveAll(got, `buildLevelTextures (${bank} ${key})`);
        levels.push({ bank, key, entries });
        everyDrawing.push({ bank, key, pal });
        const names = levelNames.get(key) ?? {};
        for (const [name, e] of Object.entries(entries)) {
          if (typeof e[0] !== 'number') continue;
          if (name in names && names[name] !== e[0]) throw new Error(`bake: palette ${key}: '${name}' is another drawing in bank ${bank}`);
          names[name] = e[0];
        }
        levelNames.set(key, names);
      }
    }

    // Every drawing of each palette (the port's build makes each entry from its drawing first): the palette without
    // its zone, so withEnvironmentArt keeps every drawing and environmentTerrain adds none; recorded under the real
    // palette's key. Not a registry fixture (the fixtures record the real builds).
    for (const { bank, key, pal } of everyDrawing) {
      await preloadEnvironmentArt(bank);
      const { environment: _zone, ...bare } = pal as Palette & { environment?: string };
      let got = await rec.record(() => buildLevelTextures(bare as Palette));
      if (!got.size) {
        // Two zones with the same colours give the same palette without its zone (the last one built): another first.
        buildLevelTextures({ ...bare, bakeNonce: ++nonce } as unknown as Palette);
        got = await rec.record(() => buildLevelTextures(bare as Palette));
      }
      const entries = resolveAll(got, `buildLevelTextures (${bank} ${key}, every drawing)`);
      const names = levelNames.get(key) ?? {};
      for (const [name, e] of Object.entries(entries)) {
        if (typeof e[0] !== 'number') continue;
        if (name in names && names[name] !== e[0]) throw new Error(`bake: palette ${key}: '${name}' is another drawing without the palette's zone (bank ${bank})`);
        names[name] = e[0];
      }
      levelNames.set(key, names);
    }

    // The buildings: each bank, each zone a map places buildings of, every kind of that zone.
    const zones: string[] = [];
    for (const m of Object.values(STORY_MAPS) as unknown as Array<{ buildings?: readonly { kind: BuildingKind }[] }>) {
      for (const p of m.buildings ?? []) {
        const zone = BUILDINGS[p.kind].zone;
        if (!zones.includes(zone)) zones.push(zone);
      }
    }
    const buildings: BakeResult['registry']['buildings'] = [];
    for (const bank of BANKS) {
      await preloadEnvironmentArt(bank);
      for (const zone of zones) {
        const kinds = (Object.keys(BUILDINGS) as BuildingKind[]).filter((k) => BUILDINGS[k].zone === zone);
        let got = await rec.record(() => buildBuildingTextures(LEVEL_1.palette, kinds));
        if (!got.size) {
          buildBuildingTextures({ ...LEVEL_1.palette, bakeNonce: ++nonce } as unknown as Palette, kinds);
          got = await rec.record(() => buildBuildingTextures(LEVEL_1.palette, kinds));
        }
        const entries: Record<string, Entry | 'block'> = {};
        // The labelled block (placeholders/buildingArt.ts) is drawn at run time by the port: not baked.
        for (const [name, tex] of got) entries[name] = resolve(name, tex, false) === 'drawing' ? 'block' : (resolve(name, tex) as Entry);
        if (Object.keys(entries).length !== kinds.length) throw new Error(`bake: buildings of ${zone} (${bank}): ${Object.keys(entries).length} names for ${kinds.length} kinds`);
        buildings.push({ bank, zone, entries });
      }
    }

    // The index: the common drawings by name (the boots, the characters, the band), then each palette's.
    const common: Record<string, number> = {};
    const addCommon = (name: string, img: number): void => {
      if (name in common && common[name] !== img) throw new Error(`bake: '${name}' is two different drawings`);
      common[name] = img;
    };
    for (const r of [bootCurrent, bootEdition, ...Object.values(casts)]) {
      for (const [name, e] of Object.entries(r)) if (typeof e[0] === 'number') addCommon(name, e[0]);
    }
    for (const [name, img] of band) addCommon(name, img);

    // Pack every drawing, in first-use order (the image indices).
    const placed: Array<{ page: number; x: number; y: number }> = [];
    const pageHeights: number[] = [0];
    let page = 0;
    let x = GAP;
    let y = GAP;
    let shelfH = 0;
    for (const im of drawings.images) {
      if (im.w + 2 * GAP > PAGE_W || im.h + 2 * GAP > PAGE_MAX_H) throw new Error(`bake: ${im.first} (${im.w} x ${im.h}) does not fit a page`);
      if (x + im.w + GAP > PAGE_W) {
        x = GAP;
        y += shelfH + GAP;
        shelfH = 0;
      }
      if (y + im.h + GAP > PAGE_MAX_H) {
        page++;
        pageHeights.push(0);
        x = GAP;
        y = GAP;
        shelfH = 0;
      }
      placed.push({ page, x, y });
      x += im.w + GAP;
      shelfH = Math.max(shelfH, im.h);
      pageHeights[page] = Math.max(pageHeights[page]!, y + im.h + GAP);
    }
    const pageName = (p: number): string => `page_${String(p).padStart(2, '0')}.png`;
    const pages: BakePage[] = pageHeights.map((h, p) => ({ name: pageName(p), width: PAGE_W, height: nextPow2(h) }));
    if (!drawings.images.length) pages.length = 0;
    if (pixels) {
      const bufs = pages.map((p) => new Uint8Array(p.width * p.height * 4));
      drawings.images.forEach((im, k) => {
        const at = placed[k]!;
        const buf = bufs[at.page]!;
        for (let r = 0; r < im.h; r++) buf.set(im.rgba.subarray(r * im.w * 4, (r + 1) * im.w * 4), ((at.y + r) * PAGE_W + at.x) * 4);
      });
      pages.forEach((p, k) => (p.rgba = toBase64(bufs[k]!)));
    }

    // The entries with their place: a drawing's file is its page.
    const final = (e: Entry): Entry => {
      if (typeof e[0] !== 'number') return e;
      const at = placed[e[0]]!;
      return [`${PAGE_RES}/${pageName(at.page)}`, at.x, at.y, e[3], e[4], e[5], e[6]];
    };
    /** A fixture's cases: by name (the order of a boot's loaded sheets follows their loads), each with its place. */
    const finalAll = (r: Record<string, Entry>): Record<string, Entry> =>
      Object.fromEntries(Object.entries(r).sort(([a], [b]) => byCodePoint(a, b)).map(([n, e]) => [n, final(e)]));

    const paletteList = [...palettes.values()];
    const index = [
      `{"source":${JSON.stringify(SOURCE)},`,
      `"pages":${JSON.stringify(pages.map((p) => p.name))},`,
      `"images":[`,
      drawings.images.map((im, k) => JSON.stringify([placed[k]!.page, placed[k]!.x, placed[k]!.y, im.w, im.h])).join(',\n'),
      `],`,
      `"common":{`,
      Object.entries(common).map(([n, k]) => `${JSON.stringify(n)}:${k}`).join(',\n'),
      `},`,
      `"palettes":{`,
      paletteList
        .map((p) => {
          const names = levelNames.get(p.key) ?? {};
          const body = Object.entries(names).map(([n, k]) => `${JSON.stringify(n)}:${k}`).join(',\n');
          return `${JSON.stringify(p.key)}:{"palette":${JSON.stringify(p.palette)},"names":{${body ? `\n${body}\n` : ''}}}`;
        })
        .join(',\n'),
      `}}`,
    ].join('\n') + '\n';
    JSON.parse(index);

    stats.images = drawings.images.length;
    stats.pages = pages.map((p) => `${p.name} ${p.width}x${p.height}`);
    stats.pixels = drawings.images.reduce((s, im) => s + im.w * im.h, 0);
    stats.common = Object.keys(common).length;
    stats.palettes = Object.fromEntries(BANKS.map((b) => [b, levels.filter((l) => l.bank === b).length]));
    stats.paletteNames = Object.fromEntries(paletteList.map((p) => [p.key, Object.keys(levelNames.get(p.key) ?? {}).length]));

    return {
      pages,
      index,
      registry: {
        boot: finalAll(withoutCharacters(bootCurrent)),
        bootGreenzone: finalAll(withoutCharacters(bootEdition)),
        casts: Object.fromEntries(Object.entries(casts).map(([k, r]) => [k, finalAll(r)])),
        levels: levels.map((l) => ({ ...l, entries: finalAll(l.entries) })),
        buildings: buildings.map((b) => ({ ...b, entries: Object.fromEntries(Object.entries(b.entries).sort(([a], [c]) => byCodePoint(a, c))) })),
        palettes: paletteList,
      },
      stats,
    };
  } finally {
    rec.uninstall();
    // The page as it was: the registry's names (new ones keep what the run gave them), the bank in use.
    for (const [k, v] of snapshot) map.set(k, v);
    await preloadEnvironmentArt(bank0);
  }
}

/**
 * The One-Dog Band's drawings the TS makes (on first use: never registered), named `bandArt:<BAND_ART key>_<frame>` and
 * `bandWorld:<thing>_<frame>`; a delivered frame (a strip loaded at boot) is not a drawing and is left out. A key
 * taking a frame is asked for frames 0, 1, ... until it answers frame 0's texture again (its cycle).
 */
function bakeBand(rec: Recorder, drawings: Drawings): Array<[string, number]> {
  const out: Array<[string, number]> = [];
  const take = (name: string, tex: Texture): void => {
    if (rec.loaded.has(tex.source)) return; // delivered
    const buf = rec.canvases.get(tex.source.resource as object);
    if (!buf) throw new Error(`bake: ${name}: made before the bake's patches (or not drawn by a PixelBuffer)`);
    // The drawing as its canvas shows it: fully transparent pixels cleared.
    const rgba = new Uint8Array(buf.data.buffer.slice(buf.data.byteOffset, buf.data.byteOffset + buf.data.byteLength));
    for (let k = 0; k < rgba.length; k += 4) if (rgba[k + 3] === 0) rgba[k] = rgba[k + 1] = rgba[k + 2] = 0;
    out.push([name, drawings.add(buf.w, buf.h, rgba, name)]);
  };
  for (const [key, fn] of Object.entries(BAND_ART) as Array<[string, (frame: number) => Texture]>) {
    if (fn.length === 0) {
      take(`bandArt:${key}_0`, fn(0));
      continue;
    }
    const first = fn(0);
    take(`bandArt:${key}_0`, first);
    for (let f = 1; f < 64; f++) {
      const t = fn(f);
      if (t === first) break;
      take(`bandArt:${key}_${f}`, t);
      if (f === 63) throw new Error(`bake: bandArt ${key}: no cycle in 64 frames`);
    }
  }
  for (const [thing, frames] of Object.entries(WORLD_FRAMES) as Array<[WorldThing | 'note', number]>) {
    for (let f = 0; f < frames; f++) take(`bandWorld:${thing}_${f}`, worldArt(thing, f));
  }
  return out;
}
