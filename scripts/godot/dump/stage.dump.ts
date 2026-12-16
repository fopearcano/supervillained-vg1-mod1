/**
 * The stage's fixtures (godot/src/core/stage/map_renderer.gd, world.gd, world_curve.gd; godot/tests/unit/
 * test_map_renderer.gd, test_world.gd), computed in the harness's Chromium with src/core/stage/mapRenderer.ts and
 * world.ts on the booted game (its textures registered, the environment art loaded).
 *
 * The stages are built as the game builds them: a story stage as story/engine/stage.ts does (`parseAsciiMap(rows, {
 * base, requireExit: false })`, `paletteForChapter(chapter, theme, THEMES[theme])`, `floorDesignForMap(chapter, key,
 * palette, level)`, the apron `apronFill(def.apron ?? APRON_BY_THEME[theme])`, its buildings), `chapter` the first
 * level whose script stages the map (CHAPTERS; no script stages lawn, darkwood, desert or interior: their level is the
 * table's choice, by theme); the Green Zone as greenZoneScene.ts does (`loadLevel(LEVEL_1)`,
 * `paletteForChapter(1, 'greenzone', LEVEL_1.palette)`, no floor design, the forest apron). A sprite's texture is
 * written as its registry name (the name `textures` holds it under; "<white>" for Texture.WHITE). Numbers in hashed
 * text are written as `d` writes them (a safe integer plain, anything else as its "d:" bits).
 *
 * - `renderer`: per bank (the page's, "new", then "current", the page put back to "new" after) and map (STORY_MAPS's
 *   order, then the Green Zone): a MapRenderer made as World makes it (its map, design, apron fill, zone, terrain and
 *   the tiles under buildings), then `draws` as built (before any update moves the animated tiles to the clock's frame):
 *   [FNV-1a of "name,x,y;" over every map chunk's sprites in order (the
 *   root's children after the apron layer, each chunk's sprites before its overlays container), how many]; `chunks`:
 *   how many map chunks; `bounds` (x, y, w, h); `covers`: for the views COVERS (the first 200 x 430 round the start,
 *   then beyond the bounds' top-left and bottom-right corners, then the first again), [FNV-1a of "i,j,g;" over what
 *   `cover` returned, how many, FNV-1a of "name,x,y;" over the apron chunks it added, how many], and after them
 *   `visible`: the chunks culled by `update(0, view)` for the first view, a string of 0/1 over every chunk (map's and
 *   apron's) in order. `sample` (first bank only): the first 6 draws of the first map chunk, [name, x, y, anchor x,
 *   anchor y].
 * - `pollution`: LEVEL_1's renderer (bank "new") through POLLUTION_OPS calls made by Rng(4701) round a focus, as
 *   map.dump.ts's `dirt` makes them (stampDirt, clean, map.update), each followed by renderer.update(frameDt, the map's
 *   bounds) with frameDt = next() < 0.5 ? 1/60 : 0.3: per call [op, the changed tiles in order as [k, base tint, dirt
 *   overlay alpha or null, fresh overlay alpha or null] after the update, FNV-1a of "name,x,y;" over the overlays of the
 *   chunks those tiles are in (each chunk once, in the order first met)].
 * - `animated`: LEVEL_1's and venice's renderers (bank "new") through ANIM_FRAMES updates, dt = ANIM_DTS[floor(next() *
 *   n)] from Rng(4702): per frame the FNV-1a of "name;" over the tall grass, water and deep tiles' sprites (in that
 *   order, each list in the renderer's order), and the three lists' sizes.
 * - `world_<key>` (greenzone, venice, city; bank "new"): the World (Zampanò's skin 'zampano'; a story stage's top reach),
 *   camera view 200 x 430, snapCamera(): `entities`: [FNV-1a of "kind,variant,gx,gy,fadeable,depthBias,cx,cy,cw,ch;"
 *   (kind: a prop's sprite key, "building:<kind>:<column>", "player"; variant: the prop's, else -1), how many], `kinds`
 *   (how many of each kind, in order first met), `first` and `last` (the first 8 and last 3 as plain rows),
 *   `walkable` (walkableBounds(4)), `camera` (camera.bounds), `hides` (hidesSpot over HIDE_SPOTS spots drawn by
 *   Rng(4703): a walkable tile picked as walkable[floor(next() * n)], at (i + next(), j + next()), box HIDE_BOX, ignoring
 *   nothing: a string of 0/1); then the walk, WALK_STEPS steps of an input drawn by Rng(seed): with chance 0.04 a new
 *   intent (dir = DIRS[floor(next() * n)], magnitude next() < 0.3 ? 0.5 : 1, run next() < 0.3, analog next() < 0.5);
 *   each step beginStep(), setIntent(mx * mag, my * mag, run, analog), updateMovement(1/60, map), endStep(1/60),
 *   render(1, 1/60). The .bin `walk_<key>` holds per step gx, gy, camera x, camera y; `steps` per step [facing, the
 *   view's x, y, how many drawn, FNV-1a of "kind,x,y,fade;" over the drawn entities in draw order (zIndex; x, y their
 *   position; fade written for a fadeable one, "-" otherwise), how many faded (fade < 1)], `samples`: every 100 steps
 *   the first 25 drawn as [kind, x, y, fade]; `entities_after` the entity count after the walk; then `curved` and
 *   `globe`: the same walk in that WORLD look, per step [reach (WorldCurve.begin's result), how many drawn, the same
 *   FNV-1a (the positions are where the drop moved them)].
 * - `world_extras`: what the walks above leave out. `standing` (the Green Zone, its WORLD look switched frame by frame
 *   through STAND_FRAMES): four Standing things (a, b in the decal layer at 1 and 3 between two empty containers, c at
 *   the end of the map renderer's root, e in no container; each records its stand() calls, the drop at its point or
 *   "null"), added (a twice); before a frame's render(1, 1/60) its event: `drop-filler` (the decal layer's first child
 *   removed), `remove-b` (removeStanding(b)), `destroy-c` (c.destroy()); Zampanò lifted to z = STAND_Z through them
 *   (back to 0 after); per frame [look, event, how many the World holds, per thing [its container ("decal", "stand",
 *   "map", "none"), its index there (-1), the calls since the last frame], Zampanò's position (x, y), how many drawn,
 *   their FNV-1a as in the walks]. `target`: then flat, the camera on the entity at `index` (the first fountain) through TARGET_STEPS steps
 *   (Zampanò's intent (0.6, 0.8) for the first half, then (-1, 0), running from step 30, not analog; beginStep,
 *   setIntent, updateMovement(1/60), endStep(1/60)) and render(0.5, 1/60): per step camera x, y and the view's x, y,
 *   Zampanò's gx, gy; then cameraTarget = null,
 *   teleport(start + (4.25, -3.5)): Zampanò's gx, gy, the camera's x, y, prevX, prevY, clampedX, clampedY, and after a
 *   render the view and the backdrop. `backdrop`: per world (greenzone, venice, city) after snapCamera and a render,
 *   then after teleports TELEPORTS (venice), the TilingSprite's [x, y, width, height, tilePosition x, y] (null: none).
 *   `replace` (city): replaceBuilding('hercules', <the first kind of another footprint>) (the TS throws: its message,
 *   and the entities unchanged), then ('hercules', 'pedestal') (the buildings' kinds, the entities [FNV-1a, count], the
 *   last 4 as rows), then again (nothing left to replace: the entities), then teleport beside it and a render (the
 *   view, how many drawn, their FNV-1a), and hidesSpot over HIDE_SPOTS spots of Rng(4705) ignoring every column.
 */
import { CAMERA, WORLD_CURVE } from '../../../src/config';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { APRON_BY_THEME, STORY_MAPS, THEMES, type StoryMap } from '../../../src/content/maps/storyMaps';
import { textures } from '../../../src/core/assets';
import { buildLevelTextures } from '../../../src/core/assets/build';
import {
  environmentArtBank,
  environmentTerrain,
  floorDesignForMap,
  hasEnvironmentArt,
  paletteForChapter,
  preloadEnvironmentArt,
  type FloorDesign,
} from '../../../src/core/assets/environment';
import { SPRITES, spriteName, type SpriteKey } from '../../../src/core/assets/manifest';
import type { Rect } from '../../../src/core/math/depth';
import type { CurvedGround, CurveShape, Standing } from '../../../src/core/math/curve';
import { MapRenderer } from '../../../src/core/stage/mapRenderer';
import { World, type WorldOptions } from '../../../src/core/stage/world';
import { Rng } from '../../../src/core/util/rng';
import { BuildingColumn } from '../../../src/entities/building';
import type { Entity } from '../../../src/entities/entity';
import { PropEntity } from '../../../src/entities/prop';
import { Zampano } from '../../../src/entities/zampano';
import { BUILDINGS, footprintTiles, type BuildingKind } from '../../../src/systems/world/buildings';
import { loadLevel, parseAsciiMap, type LevelData, type Palette } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { Ground, LEGEND, isGroundWalkable } from '../../../src/systems/world/tiles';
import { binary, d, enc, fixture, fnv1a, type Fixture } from './_lib';
import { Container, Texture, type Sprite, type TilingSprite } from 'pixi.js';

const AREA = 'stage';
const SRC_RENDERER = 'src/core/stage/mapRenderer.ts';
const SRC_WORLD = 'src/core/stage/world.ts, src/core/stage/worldCurve.ts, src/core/stage/camera.ts';

/**
 * The first level whose script stages each map (the palette and floor design a story stage gets there). No script
 * stages lawn, darkwood, desert or interior (src/content/campaign/chapters): their level is the table's choice, by theme.
 */
const CHAPTERS: Record<string, number> = {
  jerusalem: 2, study: 1, lawn: 1, darkwood: 2, fair: 2, venice: 3, stMarks: 3, ship: 4, interior: 7, island: 6, zara: 5,
  winter: 6, road: 2, palace: 7, desert: 2, city: 7, breach: 7, shattered: 8, neighborhood: 1, field: 7, plain: 7,
  tourney: 2, farms: 2, lido: 3, sailingQuays: 4, deckToDeck: 4, zarawalls: 5, zarastreets: 5, wintercamp: 6, corfu: 6,
  burnedQuarter: 7, dreamScraps: 8, longWayRound: 8,
};

const VIEW_W = 200;
const VIEW_H = 430;
const POLLUTION_OPS = 70;
const ANIM_FRAMES = 150;
const ANIM_DTS = [1 / 60, 1 / 30, 0.1, 0.24, 0.3, 0.55, 0.72, 0];
const HIDE_SPOTS = 150;
const HIDE_BOX: Rect = { x: -10, y: -30, w: 20, h: 30 };
const WALK_STEPS = 600;
const WALKS: Array<[string, number]> = [
  ['greenzone', 4711],
  ['venice', 4712],
  ['city', 4713],
];
const DIRS: Array<[number, number]> = [
  [1, 0], [-1, 0], [0, 1], [0, -1], [0.6, 0.8], [-0.6, 0.8], [0.8, -0.6], [-0.8, -0.6], [0, 0],
];
const LOOKS: Array<[string, CurveShape]> = [
  ['curved', WORLD_CURVE.CURVED],
  ['globe', WORLD_CURVE.GLOBE],
];

/** story/engine/stage.ts apronFill (module-private there): a solid ground of the legend, forest otherwise. */
function apronFill(symbol: string): Ground {
  const g = LEGEND[symbol]?.ground;
  return typeof g === 'number' && !isGroundWalkable(g) && g !== Ground.Void ? g : Ground.Forest;
}

/** A stage as the game builds it. */
interface Stage {
  key: string;
  chapter: number;
  level: LevelData;
  palette: Palette;
  design: FloorDesign | undefined;
  apron: Ground;
  def: StoryMap | null;
}

function stages(): Stage[] {
  const out: Stage[] = [];
  for (const [key, def] of Object.entries(STORY_MAPS as Record<string, StoryMap>)) {
    const chapter = CHAPTERS[key];
    if (chapter === undefined) throw new Error(`stage dump: no chapter for ${key}`);
    const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
    const palette = paletteForChapter(chapter, def.theme, THEMES[def.theme]);
    const design = floorDesignForMap(chapter, key, palette, level);
    out.push({ key, chapter, level, palette, design, apron: apronFill(def.apron ?? APRON_BY_THEME[def.theme]), def });
  }
  const level = loadLevel(LEVEL_1);
  out.push({ key: 'greenzone', chapter: 1, level, palette: paletteForChapter(1, 'greenzone', LEVEL_1.palette), design: undefined, apron: Ground.Forest, def: null });
  return out;
}

/** The registry's names by texture (rebuilt after every build). */
let byTexture = new Map<Texture, string[]>();
function reindex(): void {
  byTexture = new Map();
  const map = (textures as unknown as { map: Map<string, Texture> }).map;
  for (const [name, t] of map) {
    const list = byTexture.get(t);
    if (list) list.push(name);
    else byTexture.set(t, [name]);
  }
}
function nameOf(t: Texture): string {
  if (t === Texture.WHITE) return '<white>';
  const names = byTexture.get(t);
  if (!names) throw new Error('stage dump: a texture the registry does not hold');
  if (names.length > 1) throw new Error(`stage dump: a texture under several names: ${names.join(', ')}`);
  return names[0]!;
}

const text = new TextEncoder();
function hashText(s: string): number {
  return fnv1a(text.encode(s));
}
/** A number as hashed text writes it. */
function n(x: number): string {
  return String(d(x));
}

interface RendererPrivates {
  chunks: Array<{ container: Container; overlays: Container; bounds: Rect }>;
  apronLayer: Container;
  base: Array<Sprite | null>;
  overlays: Map<number, { dirt: Sprite | null; fresh: Sprite | null }>;
  chunkOf: Int32Array;
  tallGrass: Array<{ sprite: Sprite }>;
  water: Array<{ sprite: Sprite }>;
  deep: Array<{ sprite: Sprite }>;
}

/** The MapRenderer World would make for a stage (textures built first). */
function rendererFor(s: Stage): { r: MapRenderer; map: GameMap } {
  buildLevelTextures(s.palette);
  reindex();
  const map = new GameMap(s.level);
  const terrain = environmentTerrain(s.palette).length > 0;
  const environment = hasEnvironmentArt(s.palette.environment) ? s.palette.environment : undefined;
  const buildings = s.def?.buildings ?? [];
  const underBuilding = new Set(buildings.flatMap((p) => (p.kind in BUILDINGS ? footprintTiles(p) : []).map((t) => map.index(t.i, t.j))));
  return { r: new MapRenderer(map, s.design, s.apron, environment, terrain, underBuilding), map };
}

/** The sprites a chunk draws, in order: its container's sprites, then its overlays'. */
function chunkSprites(c: { container: Container; overlays: Container }): Sprite[] {
  const out: Sprite[] = [];
  for (const ch of c.container.children) if (ch !== c.overlays) out.push(ch as Sprite);
  if (c.overlays !== c.container) for (const ch of c.overlays.children) out.push(ch as Sprite);
  return out;
}

function drawText(sprites: Sprite[]): string {
  return sprites.map((s) => `${nameOf(s.texture)},${n(s.position.x)},${n(s.position.y)};`).join('');
}

function startView(map: GameMap): Rect {
  const sx = (map.start.x - map.start.y) * 16;
  const sy = (map.start.x + map.start.y) * 8;
  return { x: Math.round(sx - VIEW_W / 2), y: Math.round(sy - VIEW_H / 2), w: VIEW_W, h: VIEW_H };
}

function rendererCases(bank: string, all: Stage[], sample: boolean): unknown[] {
  const out: unknown[] = [];
  for (const s of all) {
    const { r, map } = rendererFor(s);
    const p = r as unknown as RendererPrivates;
    const mapChunks = p.chunks.slice();
    const sprites = mapChunks.flatMap((c) => chunkSprites(c));
    // As built (before any update moves the animated tiles to their frame of the clock).
    const draws = [hashText(drawText(sprites)), sprites.length];
    const b = r.bounds;
    const first = startView(map);
    const views: Rect[] = [
      first,
      { x: b.x - 150, y: b.y - 300, w: VIEW_W, h: VIEW_H },
      { x: b.x + b.w - 50, y: b.y + b.h - 130, w: VIEW_W, h: VIEW_H },
      first,
    ];
    const covers: unknown[] = [];
    for (const v of views) {
      const before = p.chunks.length;
      const tiles = r.cover(v);
      const added = p.chunks.slice(before).flatMap(chunkSprites);
      covers.push([hashText(tiles.map((t) => `${t.i},${t.j},${t.ground};`).join('')), tiles.length, hashText(drawText(added)), added.length]);
    }
    r.update(0, first);
    const visible = p.chunks.map((c) => (c.container.visible ? '1' : '0')).join('');
    const row: Record<string, unknown> = {
      bank,
      key: s.key,
      draws,
      chunks: mapChunks.length,
      bounds: [d(b.x), d(b.y), d(b.w), d(b.h)],
      covers,
      visible,
    };
    if (sample) {
      row.sample = chunkSprites(mapChunks[0]!).slice(0, 6).map((sp) => [nameOf(sp.texture), d(sp.position.x), d(sp.position.y), d(sp.anchor.x), d(sp.anchor.y)]);
    }
    out.push(row);
    r.root.destroy({ children: true });
  }
  return out;
}

function pollutionCases(gz: Stage): unknown[] {
  const { r, map } = rendererFor(gz);
  const p = r as unknown as RendererPrivates;
  const view = r.bounds;
  const rng = new Rng(4701);
  const walkable: number[] = [];
  for (let j = 0; j < map.height; j++) for (let i = 0; i < map.width; i++) if (map.isWalkable(i, j)) walkable.push(map.index(i, j));
  const pickFocus = () => walkable[Math.floor(rng.next() * walkable.length)]!;
  let focus = pickFocus();
  const out: unknown[] = [];
  for (let k = 0; k < POLLUTION_OPS; k++) {
    const fi = focus % map.width;
    const fj = (focus - fi) / map.width;
    const c = rng.next();
    let op: string;
    if (c < 0.45) {
      op = 'stamp';
      map.stampDirt(fi + 0.5 + (rng.next() * 2 - 1) * 4, fj + 0.5 + (rng.next() * 2 - 1) * 4, 0.5 + rng.next() * 3, rng.next() * 1.1);
    } else if (c < 0.75) {
      op = 'clean';
      map.clean(fi + 0.5 + (rng.next() * 2 - 1) * 4, fj + 0.5 + (rng.next() * 2 - 1) * 4, 0.5 + rng.next() * 3);
    } else {
      op = 'update';
      map.update(rng.next() < 0.6 ? 1 / 60 : rng.next() * 0.8);
    }
    if (rng.next() < 0.2) focus = pickFocus();
    const changed = [...map.changed];
    r.update(rng.next() < 0.5 ? 1 / 60 : 0.3, view);
    const tiles = changed.map((t) => {
      const ov = p.overlays.get(t);
      return [t, p.base[t]?.tint ?? null, ov?.dirt ? d(ov.dirt.alpha) : null, ov?.fresh ? d(ov.fresh.alpha) : null];
    });
    const seen = new Set<number>();
    let order = '';
    for (const t of changed) {
      const ci = p.chunkOf[t]!;
      if (ci < 0 || seen.has(ci)) continue;
      seen.add(ci);
      order += drawText(p.chunks[ci]!.overlays.children as Sprite[]);
    }
    out.push([op, tiles, hashText(order)]);
  }
  r.root.destroy({ children: true });
  return out;
}

function animatedCases(all: Stage[]): unknown[] {
  const out: unknown[] = [];
  for (const key of ['greenzone', 'venice']) {
    const s = all.find((x) => x.key === key)!;
    const { r } = rendererFor(s);
    const p = r as unknown as RendererPrivates;
    const rng = new Rng(4702);
    const frames: number[] = [];
    for (let f = 0; f < ANIM_FRAMES; f++) {
      r.update(ANIM_DTS[Math.floor(rng.next() * ANIM_DTS.length)]!, r.bounds);
      const names = [...p.tallGrass, ...p.water, ...p.deep].map((t) => `${nameOf(t.sprite.texture)};`).join('');
      frames.push(hashText(names));
    }
    out.push({ key, sizes: [p.tallGrass.length, p.water.length, p.deep.length], frames });
    r.root.destroy({ children: true });
  }
  return out;
}

function worldFor(s: Stage, curve: CurveShape | null): World {
  const opts: WorldOptions = s.def
    ? {
        playerSkin: 'zampano',
        forest: true,
        floorDesign: s.design,
        curve: () => curve,
        apron: s.apron,
        buildings: s.def.buildings,
        topReach: { upright: CAMERA.STORY_TOP_REACH, sideways: CAMERA.LANDSCAPE_STORY_TOP_REACH },
      }
    : { curve: () => curve };
  const w = new World(s.level, s.palette, opts);
  reindex();
  w.camera.setView(VIEW_W, VIEW_H);
  w.snapCamera();
  return w;
}

function kindOf(e: Entity): string {
  if (e instanceof Zampano) return 'player';
  if (e instanceof BuildingColumn) return `building:${e.group.kind}:${e.column}`;
  if (e instanceof PropEntity) return e.kind;
  throw new Error(`stage dump: an entity of an unknown kind (${e.constructor.name})`);
}

function variantOf(e: Entity): number {
  if (!(e instanceof PropEntity)) return -1;
  const def = SPRITES[e.kind as SpriteKey];
  for (let v = 0; v < def.variants; v++) if (e.sprite.texture === textures.get(spriteName(e.kind as SpriteKey, v))) return v;
  throw new Error(`stage dump: ${e.kind}'s variant not found`);
}

function entityRow(e: Entity): unknown[] {
  const c = e.cullBox;
  return [kindOf(e), variantOf(e), d(e.gx), d(e.gy), e.fadeable, d(e.depthBias), d(c.x), d(c.y), d(c.w), d(c.h)];
}

function entityText(e: Entity): string {
  const c = e.cullBox;
  return `${kindOf(e)},${variantOf(e)},${n(e.gx)},${n(e.gy)},${e.fadeable},${n(e.depthBias)},${n(c.x)},${n(c.y)},${n(c.w)},${n(c.h)};`;
}

/** The drawn entities in draw order (visible, by zIndex). */
function drawn(w: World): Entity[] {
  return w.entities.filter((e) => e.visible).sort((a, b) => a.zIndex - b.zIndex);
}

function drawnText(list: Entity[]): string {
  return list.map((e) => `${kindOf(e)},${n(e.position.x)},${n(e.position.y)},${e.fadeable ? n(e.fade) : '-'};`).join('');
}

/** The walk's input (see the header). */
class Walker {
  private readonly rng: Rng;
  private mx = 0;
  private my = 0;
  private run = false;
  private analog = false;
  constructor(seed: number) {
    this.rng = new Rng(seed);
  }
  step(w: World): void {
    const rng = this.rng;
    if (rng.next() < 0.04) {
      const dir = DIRS[Math.floor(rng.next() * DIRS.length)]!;
      const mag = rng.next() < 0.3 ? 0.5 : 1;
      this.mx = dir[0] * mag;
      this.my = dir[1] * mag;
      this.run = rng.next() < 0.3;
      this.analog = rng.next() < 0.5;
    }
    w.beginStep();
    w.player.setIntent(this.mx, this.my, this.run, this.analog);
    w.player.updateMovement(1 / 60, w.map);
    w.endStep(1 / 60);
  }
}

const STAND_FRAMES: Array<[string | null, string]> = [
  [null, ''],
  ['curved', ''],
  ['curved', 'drop-filler'],
  ['globe', ''],
  [null, ''],
  [null, ''],
  ['curved', ''],
  ['curved', 'remove-b'],
  ['curved', 'destroy-c'],
  [null, ''],
  ['curved', 'remove-b'],
  [null, ''],
];
const STAND_Z = 9.5;
const TARGET_STEPS = 40;
const TELEPORTS: Array<[number, number]> = [
  [-6.5, 3.25],
  [2.75, -9.5],
];

/** A Standing thing (the walk's fire, in the game): its stand() calls, the drop at its point or "null". */
class Stand extends Container implements Standing {
  calls: unknown[] = [];
  constructor(
    readonly px: number,
    readonly py: number,
  ) {
    super();
  }
  stand(ground: CurvedGround | null): void {
    this.calls.push(ground === null ? 'null' : d(ground.dropAt(this.px, this.py)));
  }
}

function backdropRow(w: World): unknown {
  const b = (w as unknown as { backdrop: TilingSprite | null }).backdrop;
  return b ? [d(b.position.x), d(b.position.y), d(b.width), d(b.height), d(b.tilePosition.x), d(b.tilePosition.y)] : null;
}

function extraCases(all: Stage[]): Fixture {
  const gz = all.find((x) => x.key === 'greenzone')!;
  let look: CurveShape | null = null;
  const w = new World(gz.level, gz.palette, { curve: () => look });
  reindex();
  w.camera.setView(VIEW_W, VIEW_H);
  w.snapCamera();
  // Standing things.
  const p = { x: (w.map.start.x - w.map.start.y) * 16, y: (w.map.start.x + w.map.start.y) * 8 };
  const a = new Stand(p.x, p.y);
  const b = new Stand(p.x + 40, p.y - 20);
  const c = new Stand(p.x - 30, p.y + 60);
  const e = new Stand(p.x, p.y + 100);
  w.decalLayer.addChild(new Container(), a, new Container(), b);
  w.mapRenderer.root.addChild(c);
  for (const s of [a, b, c, e]) w.addStanding(s);
  w.addStanding(a);
  const names = new Map<Container, string>([
    [w.decalLayer, 'decal'],
    [w.standLayer, 'stand'],
    [w.mapRenderer.root, 'map'],
  ]);
  const where = (s: Stand): unknown[] => {
    const parent = s.parent;
    const row = [parent ? (names.get(parent) ?? 'other') : 'none', parent ? parent.getChildIndex(s) : -1, s.calls];
    s.calls = [];
    return row;
  };
  const standing: unknown[] = [];
  // Zampanò lifted (z: the curve holds his feet, below z, and drops him by the drop there).
  w.player.z = STAND_Z;
  for (const [lookName, event] of STAND_FRAMES) {
    look = lookName === 'curved' ? WORLD_CURVE.CURVED : lookName === 'globe' ? WORLD_CURVE.GLOBE : null;
    if (event === 'drop-filler') w.decalLayer.removeChildAt(0);
    else if (event === 'remove-b') w.removeStanding(b);
    else if (event === 'destroy-c') c.destroy();
    w.render(1, 1 / 60);
    const held = (w as unknown as { standing: Map<unknown, unknown> }).standing.size;
    const list = drawn(w);
    standing.push([lookName, event, held, [a, b, c, e].map(where), [d(w.player.position.x), d(w.player.position.y)], list.length, hashText(drawnText(list))]);
  }
  w.player.z = 0;
  look = null;
  // The camera on another entity, then a teleport.
  const target = w.entities.find((x) => x instanceof PropEntity && x.kind === 'fountain') ?? w.entities[0]!;
  const index = w.entities.indexOf(target);
  w.cameraTarget = target;
  const follow: unknown[] = [];
  for (let k = 0; k < TARGET_STEPS; k++) {
    // Zampanò walks on (the look-ahead is his, never the target's): down-right, then left, running at the end.
    const [mx, my] = k < TARGET_STEPS / 2 ? [0.6, 0.8] : [-1, 0];
    w.beginStep();
    w.player.setIntent(mx, my, k >= 30, false);
    w.player.updateMovement(1 / 60, w.map);
    w.endStep(1 / 60);
    const v = w.render(0.5, 1 / 60);
    follow.push([d(w.camera.x), d(w.camera.y), d(v.x), d(v.y), d(w.player.gx), d(w.player.gy)]);
  }
  w.cameraTarget = null;
  w.teleport(w.map.start.x + 4.25, w.map.start.y - 3.5);
  const cam = w.camera;
  const teleported = [d(w.player.gx), d(w.player.gy), d(cam.x), d(cam.y), d(cam.prevX), d(cam.prevY), cam.clampedX, cam.clampedY];
  const tv = w.render(1, 1 / 60);
  const target_ = { index, follow, teleported, view: [d(tv.x), d(tv.y)], backdrop: backdropRow(w) };
  w.destroy();
  // The backdrop in each world.
  const backdrop: Record<string, unknown[]> = {};
  for (const [key] of WALKS) {
    const s = all.find((x) => x.key === key)!;
    const bw = worldFor(s, null);
    bw.render(1, 1 / 60);
    const rows = [backdropRow(bw)];
    if (key === 'venice') {
      for (const [dx, dy] of TELEPORTS) {
        bw.teleport(bw.map.start.x + dx, bw.map.start.y + dy);
        bw.render(1, 1 / 60);
        rows.push(backdropRow(bw));
      }
    }
    backdrop[key] = rows;
    bw.destroy();
  }
  // replaceBuilding on the city.
  const city = all.find((x) => x.key === 'city')!;
  const cw = worldFor(city, null);
  const herc = BUILDINGS.hercules;
  const other = (Object.keys(BUILDINGS) as BuildingKind[]).find((k) => BUILDINGS[k].a !== herc.a || BUILDINGS[k].b !== herc.b)!;
  const entityHash = (): unknown[] => [hashText(cw.entities.map(entityText).join('')), cw.entities.length];
  const hercules = cw.buildings.find((g) => g.kind === 'hercules')!;
  let error = '';
  try {
    cw.replaceBuilding('hercules', other);
  } catch (err) {
    error = (err as Error).message;
  }
  const afterError = entityHash();
  cw.replaceBuilding('hercules', 'pedestal');
  reindex();
  const kinds = cw.buildings.map((g) => g.kind);
  const entities = entityHash();
  const last = cw.entities.slice(-4).map(entityRow);
  cw.replaceBuilding('hercules', 'pedestal');
  const again = entityHash();
  cw.teleport(hercules.placement.i + 3.5, hercules.placement.j + 3.5);
  const rv = cw.render(1, 1 / 60);
  const list = drawn(cw);
  const ignore = cw.entities.filter((x) => x instanceof BuildingColumn);
  const walkable: Array<[number, number]> = [];
  for (let j = 0; j < cw.map.height; j++) for (let i = 0; i < cw.map.width; i++) if (cw.map.isWalkable(i, j)) walkable.push([i, j]);
  const hidesRng = new Rng(4705);
  let hides = '';
  for (let k = 0; k < HIDE_SPOTS; k++) {
    const [i, j] = walkable[Math.floor(hidesRng.next() * walkable.length)]!;
    hides += cw.hidesSpot(i + hidesRng.next(), j + hidesRng.next(), HIDE_BOX, ignore) ? '1' : '0';
  }
  const replace = {
    other,
    error,
    afterError,
    kinds,
    entities,
    last,
    again,
    drawn: [d(rv.x), d(rv.y), list.length, hashText(drawnText(list))],
    hides,
  };
  cw.destroy();
  return fixture(AREA, 'world_extras', SRC_WORLD, {
    frames: STAND_FRAMES,
    teleports: enc(TELEPORTS),
    standing,
    target: target_,
    backdrop,
    replace,
  });
}

function worldCases(all: Stage[]): Fixture[] {
  const out: Fixture[] = [];
  for (const [key, seed] of WALKS) {
    const s = all.find((x) => x.key === key)!;
    const w = worldFor(s, null);
    const kinds: Record<string, number> = {};
    for (const e of w.entities) kinds[kindOf(e)] = (kinds[kindOf(e)] ?? 0) + 1;
    const hidesRng = new Rng(4703);
    const walkable: Array<[number, number]> = [];
    for (let j = 0; j < w.map.height; j++) for (let i = 0; i < w.map.width; i++) if (w.map.isWalkable(i, j)) walkable.push([i, j]);
    let hides = '';
    for (let k = 0; k < HIDE_SPOTS; k++) {
      const [i, j] = walkable[Math.floor(hidesRng.next() * walkable.length)]!;
      hides += w.hidesSpot(i + hidesRng.next(), j + hidesRng.next(), HIDE_BOX) ? '1' : '0';
    }
    const cases: Record<string, unknown> = {
      seed,
      entities: [hashText(w.entities.map(entityText).join('')), w.entities.length],
      kinds,
      first: w.entities.slice(0, 8).map(entityRow),
      last: w.entities.slice(-3).map(entityRow),
      walkable: enc(w.walkableBounds(4)),
      camera: enc(w.camera.bounds),
      hides,
    };
    // The walk, flat.
    const values: number[] = [];
    const steps: unknown[] = [];
    const samples: unknown[] = [];
    const walker = new Walker(seed);
    for (let k = 0; k < WALK_STEPS; k++) {
      walker.step(w);
      const view = w.render(1, 1 / 60);
      const list = drawn(w);
      values.push(w.player.gx, w.player.gy, w.camera.x, w.camera.y);
      steps.push([w.player.facing, d(view.x), d(view.y), list.length, hashText(drawnText(list)), list.filter((e) => e.fade < 1).length]);
      if (k % 100 === 99) samples.push([k, list.slice(0, 25).map((e) => [kindOf(e), d(e.position.x), d(e.position.y), e.fadeable ? d(e.fade) : '-'])]);
    }
    cases.steps = steps;
    cases.samples = samples;
    cases.entities_after = w.entities.length;
    w.destroy();
    // The same walk in each curved look.
    for (const [look, shape] of LOOKS) {
      const cw = worldFor(s, shape);
      let reach = 0;
      const begin = cw.curve.begin.bind(cw.curve);
      cw.curve.begin = (v, a) => (reach = begin(v, a));
      const lw = new Walker(seed);
      const rows: unknown[] = [];
      for (let k = 0; k < WALK_STEPS; k++) {
        lw.step(cw);
        cw.render(1, 1 / 60);
        const list = drawn(cw);
        rows.push([d(reach), list.length, hashText(drawnText(list))]);
      }
      cases[look] = rows;
      cw.destroy();
    }
    out.push(fixture(AREA, `world_${key}`, SRC_WORLD, cases));
    out.push(binary(AREA, `walk_${key}`, SRC_WORLD, { fields: ['gx', 'gy', 'cameraX', 'cameraY'], steps: WALK_STEPS }, values));
  }
  return out;
}

export async function dump(): Promise<Fixture[]> {
  const pageBank = environmentArtBank();
  if (pageBank !== 'new') throw new Error(`stage dump: the page's art bank is ${pageBank}, not "new"`);
  const all = stages();
  const renderer: unknown[] = rendererCases('new', all, true);
  const gz = all.find((s) => s.key === 'greenzone')!;
  const pollution = pollutionCases(gz);
  const animated = animatedCases(all);
  const worlds = worldCases(all);
  const extras = extraCases(all);
  // The other bank, then the page's back.
  await preloadEnvironmentArt('current');
  try {
    const other = stages();
    renderer.push(...rendererCases('current', other, false));
  } finally {
    await preloadEnvironmentArt('new');
  }
  return [
    fixture(AREA, 'renderer', SRC_RENDERER, { chapters: CHAPTERS, covers: 'start, beyond top-left, beyond bottom-right, start', maps: renderer }),
    fixture(AREA, 'pollution', SRC_RENDERER, pollution),
    fixture(AREA, 'animated', SRC_RENDERER, enc({ dts: ANIM_DTS, maps: animated })),
    ...worlds,
    extras,
  ];
}
