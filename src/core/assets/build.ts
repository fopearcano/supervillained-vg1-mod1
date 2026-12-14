import { packAtlas, subTexture, textures, trimmedSubTexture, tryLoadTexture, type AtlasEntry } from '.';
import { DIRS8, TW } from '../math/projection';
import type { Palette } from '../../systems/world/level';
import type { Texture, TextureSource } from 'pixi.js';
import { drawCritter, drawShadow, poseFor } from './placeholders/critters';
import { CAST_SPECS } from './placeholders/cast';
import { drawSpecial, drawStoryProp, drawStoryTile } from './placeholders/storyArt';
import { exitLandmarkArt } from './environmentLandmarks';
import * as items from './placeholders/items';
import * as props from './placeholders/props';
import * as tiles from './placeholders/tiles';
import type { PixelBuffer } from './pixelBuffer';
import { environmentArtBank, environmentBuildings, environmentLandmarks, environmentTerrain, preloadEnvironmentArt, warnBuildingShape, withEnvironmentArt, type ArtBank } from './environment';
import { drawBuildingPlaceholder } from './placeholders/buildingArt';
import { pixelFont } from '../render/text/pixelFont';
import { BUILDINGS, buildingTexture, type BuildingKind } from '../../systems/world/buildings';
import {
  CHARACTERS,
  SHEET_DIRS,
  SPRITES,
  TILE_VARIANTS,
  spriteName,
  textureName,
  RUN_ICON,
  BAND_STRIP_KEYS,
  STORY_ITEM_KEYS,
  type AnimName,
  type CharacterDef,
  type SpriteDef,
  type SpriteKey,
} from './manifest';

/**
 * Builds every texture: loads optional final art listed in the manifest, and generates
 * placeholders for everything else.
 */

/**
 * Characters built at boot: the Green Zone's, plus every character with a sheet (loading a PNG
 * is asynchronous, so they must be ready before a scene spawns them). The rest of the story cast
 * is generated on demand, synchronously (ensureCharacters).
 */
const BOOT_CHARACTERS = [
  ...new Set(['zampano', 'bagnaskiz', 'cat', ...Object.values(CHARACTERS as Record<string, CharacterDef>).filter((d) => d.sheet || d.atlas).map((d) => d.key)]),
];
const builtCharacters = new Set<string>();

/**
 * What the boot builds besides the environment art bank. The full game takes the defaults; the
 * Green Zone test edition (src/greenZoneEdition.ts) builds only the walk's cast and requests no
 * file it does not ship.
 */
export interface BootArt {
  /** Characters built at boot (their delivered sheets loaded); by default the Green Zone's plus every one with a sheet. */
  characters?: readonly string[];
  /** Load the story items' delivered strips (default true); false: they are drawn in code and their files never requested. */
  storyStrips?: boolean;
}

/** Anims the procedural art never had (it shows idle frames for them). */
const NEW_ONLY_ANIMS: ReadonlySet<AnimName> = new Set(['tired', 'sit']);

function characterEntries(def: CharacterDef): AtlasEntry[] {
  const spec = CAST_SPECS[def.key]!;
  // A drawing in a frame other than the delivered one (the Professor's fallback: a 40 x 40 figure
  // for his 120 x 120 frames) stands on its own ground point, not the delivery's anchor.
  const own = spec.frameW === def.frameW && spec.frameH === def.frameH;
  const anchorX = own ? def.anchorX : Math.floor(spec.frameW / 2);
  const anchorY = own ? def.anchorY : spec.groundY;
  const entries: AtlasEntry[] = [];
  for (const [anim, ad] of Object.entries(def.anims) as Array<[AnimName, { frames: number }]>) {
    for (const dir of DIRS8) {
      for (let f = 0; f < ad.frames; f++) {
        const pose = NEW_ONLY_ANIMS.has(anim) ? poseFor('idle', f % 2) : poseFor(anim, f);
        entries.push({
          name: textureName(def.key, anim, dir, f),
          image: drawCritter(spec, dir, pose),
          anchorX,
          anchorY,
        });
      }
    }
  }
  return entries;
}

/** Makes sure the given characters have textures (loads their sheet or generates placeholders). */
export async function ensureCharacters(keys: Iterable<string>): Promise<void> {
  const entries: AtlasEntry[] = [];
  for (const key of keys) {
    if (builtCharacters.has(key)) continue;
    const def = (CHARACTERS as Record<string, CharacterDef>)[key];
    if (!def) continue;
    builtCharacters.add(key);
    if ((def.sheet || def.atlas) && (await loadCharacterSheet(def))) continue;
    entries.push(...characterEntries(def));
  }
  if (entries.length) packAtlas(entries, textures, 'cast');
}

/** The RUN button icon, or null (missing: the chevrons drawn in code). */
export function runIconTexture(): Texture | null {
  return textures.has('runIcon_0') ? textures.get('runIcon_0') : null;
}

async function loadRunIcon(): Promise<void> {
  if (textures.has('runIcon_0')) return;
  const icon = await tryLoadTexture(RUN_ICON);
  if (icon) textures.set('runIcon_0', subTexture(icon, 0, 0, icon.frame.width, icon.frame.height, 0, 0));
}

function sprite(def: SpriteDef, variant: number, image: PixelBuffer): AtlasEntry {
  return { name: spriteName(def.key as SpriteKey, variant), image, anchorX: def.anchorX, anchorY: def.anchorY };
}

/** Palette-independent textures: characters, items, FX, HUD icons; and the environment art bank. */
export async function buildGlobalTextures(art: ArtBank = 'current', boot: BootArt = {}): Promise<void> {
  await preloadEnvironmentArt(art);
  const entries: AtlasEntry[] = [];
  const defs = (boot.characters ?? BOOT_CHARACTERS).map((key) => (CHARACTERS as Record<string, CharacterDef>)[key]!);
  for (const def of defs) builtCharacters.add(def.key);
  // The delivered sheets and atlases load side by side (the twelve 120 px men alone are 36 MB of
  // PNG); the ones that fail are drawn in code, in the boot list's order as before.
  const loaded = await Promise.all(defs.map((def) => (def.sheet || def.atlas ? loadCharacterSheet(def) : Promise.resolve(false))));
  defs.forEach((def, i) => {
    if (!loaded[i]) entries.push(...characterEntries(def));
  });
  await loadRunIcon();
  const S = SPRITES;
  const gen: Array<[SpriteDef, (v: number) => PixelBuffer]> = [
    [S.treat, () => items.drawTreat()],
    [S.ball, () => items.drawBall()],
    [S.poop, () => items.drawPoop()],
    [S.coin, () => items.drawCoin()],
    [S.shadow, () => drawShadow(20, 7, 70)],
    [S.shadowSmall, () => drawShadow(10, 4, 70)],
    [S.shadowBig, () => drawShadow(24, 8, 60)],
    [S.rainbow, () => items.drawRainbow()],
    [S.thought, () => items.drawThought()],
    [S.wave, (v) => items.drawWave(DIRS8[v]!)],
    [S.sparkle, () => items.drawSparkle()],
    [S.tri, () => items.drawTri()],
    [S.cross, () => items.drawCross()],
    [S.ring, () => items.drawRing()],
    [S.pixel, () => items.drawPixel()],
    [S.star, (v) => items.drawStar(v)],
    [S.dogFace, () => items.drawDogFace()],
    [S.peeIcon, () => items.drawPeeIcon()],
    [S.barkIcon, () => items.drawBarkIcon()],
    [S.drop, (v) => items.drawDrop(v)],
    ...STORY_ITEM_KEYS.map((k) => [S[k], (v: number) => drawSpecial(k, v)] as [SpriteDef, (v: number) => PixelBuffer]),
    [S.hudTear, () => drawSpecial('tear', 0)],
    [S.hudMask, () => drawSpecial('mask', 0)],
    [S.hudHalo, () => drawSpecial('halo', 0)],
    [S.pole, () => props.drawPole()],
    [S.fountain, () => props.drawFountain()],
    [S.exitFlag, () => props.drawExitFlag()],
  ];
  const skipStrips = boot.storyStrips === false ? new Set<SpriteDef>(STORY_ITEM_KEYS.map((k) => S[k])) : null;
  // The band's delivered strips with the story's (nothing drawn for them here: the band draws its own).
  const band = boot.storyStrips === false ? [] : BAND_STRIP_KEYS.map((k): SpriteDef => S[k]).filter((def) => def.file);
  const [strips] = await Promise.all([
    Promise.all(gen.map(([def]) => def.file && !skipStrips?.has(def) ? loadSpriteStrip(def) : false)),
    Promise.all(band.map((def) => loadSpriteStrip(def))),
  ]);
  for (const [i, [def, draw]] of gen.entries()) {
    if (strips[i]) continue;
    for (let v = 0; v < def.variants; v++) entries.push(sprite(def, v, draw(v)));
  }
  packAtlas(entries, textures, 'global');
}

let builtPalette = '';
/** Atlases of the last two palettes: older ones are destroyed (their scenes are gone). */
const paletteAtlases: TextureSource[][] = [];

const STORY_TILES = ['floor', 'stone', 'sand', 'snow', 'deep', 'dock', 'carpet', 'wallBase'] as const;
const STORY_PROPS = [
  'column',
  'desk',
  'shelf',
  'house',
  'tent',
  'galley',
  'rock',
  'statue',
  'crate',
  'palm',
  'altar',
  'stall',
  'throne',
  'vine',
  'gate',
  'wicket',
  'bones',
  'table',
  'wallBlock',
] as const;

/** Zone-specific textures: ground tiles and props, colored by the level palette. */
export function buildLevelTextures(pal: Palette): void {
  // The art bank too (OPTIONS > ART): the same palette in the other bank is other art.
  const key = `${environmentArtBank()}|${JSON.stringify(pal)}`;
  if (key === builtPalette) return;
  builtPalette = key;
  const entries: AtlasEntry[] = [];
  const tile = (name: string, image: PixelBuffer, anchorY = 0) => entries.push({ name, image, anchorX: TW / 2, anchorY });
  for (let v = 0; v < TILE_VARIANTS.grass; v++) tile(`grass_${v}`, tiles.drawGrass(pal, v));
  for (let v = 0; v < TILE_VARIANTS.tallGrass; v++) tile(`tallGrass_${v}`, tiles.drawTallGrass(pal, v), tiles.TALL_GRASS_OFFSET);
  for (let v = 0; v < TILE_VARIANTS.water; v++) tile(`water_${v}`, tiles.drawWater(pal, v));
  for (let v = 0; v < TILE_VARIANTS.forest; v++) tile(`forest_${v}`, tiles.drawForest(pal, v));
  for (let m = 0; m < 16; m++) for (let v = 0; v < TILE_VARIANTS.path; v++) tile(`path_${m}_${v}`, tiles.drawPath(pal, m, v));
  for (let v = 0; v < TILE_VARIANTS.dirt; v++) tile(`dirt_${v}`, tiles.drawDirt(pal, v));
  tile('fresh_0', tiles.drawFresh());
  tile('exitRing_0', tiles.drawExitRing());
  const S = SPRITES;
  for (let v = 0; v < S.tree.variants; v++) entries.push(sprite(S.tree, v, props.drawTree(pal, v)));
  for (let v = 0; v < S.forestTree.variants; v++) entries.push(sprite(S.forestTree, v, props.drawForestTree(pal, v)));
  for (let v = 0; v < S.bush.variants; v++) entries.push(sprite(S.bush, v, props.drawBush(pal, v)));
  for (const kind of STORY_TILES) {
    const variants = kind === 'deep' ? 2 : kind === 'wallBase' ? 1 : 3;
    for (let v = 0; v < variants; v++) tile(`${kind}_${v}`, drawStoryTile(pal, kind, v));
  }
  for (const kind of STORY_PROPS) {
    const def = S[kind];
    for (let v = 0; v < def.variants; v++) entries.push(sprite(def, v, drawStoryProp(pal, kind, v)));
  }
  // These also exist at boot; include them here so their final art follows the active chapter.
  entries.push(sprite(S.pole, 0, props.drawPole()));
  entries.push(sprite(S.fountain, 0, props.drawFountain()));
  entries.push(sprite(S.exitFlag, 0, props.drawExitFlag()));
  const level = packAtlas([...withEnvironmentArt(pal, entries), ...environmentTerrain(pal)], textures, 'level');
  // The threshold landmarks live on a page of their own: the bank's delivered drawings (its
  // `landmarks` supplement), or, for a piece it does not list, the drawing in code in the active
  // palette (the zone atlases never report them as missing frames).
  const extra: AtlasEntry[] = [];
  const delivered = environmentLandmarks();
  for (let v = 0; v < S.exitLandmark.variants; v++) extra.push(sprite(S.exitLandmark, v, exitLandmarkArt(pal, v, delivered)));
  paletteAtlases.push([...level, ...packAtlas(extra, textures, 'level-landmarks')]);
  while (paletteAtlases.length > 2) for (const src of paletteAtlases.shift()!) src.destroy();
}

let builtBuildings = '';
/** The building pages of the last two stages that had buildings (older ones are destroyed). */
const buildingAtlases: TextureSource[][] = [];

/**
 * The drawings of the buildings a stage places (`building_<kind>`, systems/world/buildings.ts):
 * the art bank's (the kind's zone's delivered buildings atlas, the manifest's `buildings` of that
 * zone), or, for a kind it does not draw at its footprint's width, a plain block labelled with the
 * kind's name (placeholders/buildingArt.ts), each zone's on a page of its own. Built only for the
 * stages that have buildings (the Green Zone edition never builds them).
 */
export function buildBuildingTextures(pal: Palette, kinds: Iterable<BuildingKind>): void {
  const wanted = [...new Set(kinds)].sort();
  const key = `${environmentArtBank()}|${JSON.stringify(pal)}|${wanted.join(',')}`;
  if (key === builtBuildings) return;
  builtBuildings = key;
  const byZone = new Map<string, BuildingKind[]>();
  for (const kind of wanted) {
    const zone = BUILDINGS[kind].zone;
    byZone.set(zone, [...(byZone.get(zone) ?? []), kind]);
  }
  const pages: TextureSource[] = [];
  for (const [zone, zoneKinds] of byZone) {
    const delivered = environmentBuildings({ ...pal, environment: zone });
    const entries: AtlasEntry[] = zoneKinds.map((kind) => {
      const def = BUILDINGS[kind];
      const frame = delivered.get(kind);
      if (frame && frame.w === (def.a + def.b) * 16 && frame.anchorX === def.a * 16 && frame.anchorY === frame.h) {
        return { name: buildingTexture(kind), image: frame.image, anchorX: frame.anchorX, anchorY: frame.anchorY };
      }
      if (frame || delivered.size > 0) warnBuildingShape(kind, !frame);
      const image = drawBuildingPlaceholder(kind, def, pixelFont());
      return { name: buildingTexture(kind), image, anchorX: def.a * 16, anchorY: image.h };
    });
    pages.push(...packAtlas(entries, textures, `level-buildings-${zone}`));
  }
  buildingAtlases.push(pages);
  while (buildingAtlases.length > 2) for (const src of buildingAtlases.shift()!) src.destroy();
}

/** A packed atlas (scripts/pack_cast_atlas.py): what its .json says. */
interface CastAtlas {
  image: string;
  cell: [number, number];
  anchor: [number, number];
  /** frames[anim][dir][frame] = [x, y, w, h, ox, oy]: the trimmed piece, and where it sat in the cell. */
  frames: Partial<Record<AnimName, number[][][]>>;
  /** The 40 x 40 dialogue face: [x, y, w, h]. */
  portrait?: number[];
}

/** A character packed in one atlas: every frame placed as it stood in its cell; false if missing. */
async function loadCharacterAtlas(def: CharacterDef): Promise<boolean> {
  const path = def.atlas!;
  let data: CastAtlas;
  try {
    const res = await fetch(path);
    if (!res.ok) throw new Error(String(res.status));
    data = (await res.json()) as CastAtlas;
  } catch {
    console.warn(`[assets] could not load ${path}, using placeholder for ${def.key}`);
    return false;
  }
  const dir = path.slice(0, path.lastIndexOf('/') + 1);
  const sheet = await tryLoadTexture(dir + data.image);
  if (!sheet) {
    console.warn(`[assets] could not load ${dir + data.image}, using placeholder for ${def.key}`);
    return false;
  }
  for (const [anim, ad] of Object.entries(def.anims) as Array<[AnimName, { frames: number }]>) {
    const rows = data.frames[anim];
    SHEET_DIRS.forEach((dir8, d) => {
      for (let f = 0; f < ad.frames; f++) {
        // An anim the atlas lacks shows the idle frames.
        const r = rows?.[d]?.[f] ?? data.frames.idle![d]![f % data.frames.idle![d]!.length]!;
        const [x, y, w, h, ox, oy] = r as [number, number, number, number, number, number];
        textures.set(
          textureName(def.key, anim, dir8, f),
          trimmedSubTexture(sheet, { x, y, w, h, ox, oy }, def.frameW, def.frameH, def.anchorX, def.anchorY),
        );
      }
    });
  }
  if (data.portrait) {
    const [x, y, w, h] = data.portrait as [number, number, number, number];
    textures.set(`${def.key}_portrait`, subTexture(sheet, x, y, w, h, 0, 0));
  }
  return true;
}

async function loadCharacterSheet(def: CharacterDef): Promise<boolean> {
  if (def.atlas) return loadCharacterAtlas(def);
  const path = def.sheet!;
  const sheet = await tryLoadTexture(path);
  if (!sheet) {
    console.warn(`[assets] could not load ${path}, using placeholder for ${def.key}`);
    return false;
  }
  const own = def.animSheets ?? {};
  const rows = Math.floor(sheet.frame.height / def.frameH);
  const cut = (src: Texture, anim: AnimName, dir: (typeof SHEET_DIRS)[number], f: number, row: number, col: number) =>
    textures.set(
      textureName(def.key, anim, dir, f),
      subTexture(src, col * def.frameW, row * def.frameH, def.frameW, def.frameH, def.anchorX, def.anchorY),
    );
  let row = 0;
  for (const [anim, ad] of Object.entries(def.anims) as Array<[AnimName, { frames: number }]>) {
    const ownPath = own[anim];
    const ownSheet = ownPath ? await tryLoadTexture(ownPath) : null;
    if (ownPath && !ownSheet) console.warn(`[assets] could not load ${ownPath}, ${def.key} ${anim} shows idle`);
    SHEET_DIRS.forEach((dir, d) => {
      for (let f = 0; f < ad.frames; f++) {
        if (ownSheet) cut(ownSheet, anim, dir, f, d, f);
        else if (!ownPath && row < rows) cut(sheet, anim, dir, f, row, f);
        // An anim this sheet predates: the idle frames (idle is always the first anim).
        else cut(sheet, anim, dir, f, d, f % 2);
      }
      if (!ownPath) row++;
    });
  }
  return true;
}

async function loadSpriteStrip(def: SpriteDef): Promise<boolean> {
  const strip = await tryLoadTexture(def.file!);
  if (!strip) return false;
  for (let v = 0; v < def.variants; v++) {
    textures.set(spriteName(def.key as SpriteKey, v), subTexture(strip, v * def.w, 0, def.w, def.h, def.anchorX, def.anchorY));
  }
  return true;
}
