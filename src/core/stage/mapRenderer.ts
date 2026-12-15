import { Container, Sprite } from 'pixi.js';
import { textures } from '../assets';
import { hash2 } from '../util/rng';
import { POLLUTION } from '../../config';
import { TILE_VARIANTS } from '../assets/manifest';
import { TH, TW, gridToScreen } from '../math/projection';
import type { Rect } from '../math/depth';
import type { GameMap } from '../../systems/world/map';
import { Ground } from '../../systems/world/tiles';
import { floorFrameForGround, type FloorDesign } from '../assets/environment';
import { materialFloorFrame, terrainEdgeFrames, terrainSurfaceFrame } from '../assets/terrainArt';
import { lerpColor } from '../util/color';
import { apronGround, tilesInRect } from '../../systems/world/apron';

const CHUNK = 8;

interface Chunk {
  container: Container;
  overlays: Container;
  bounds: Rect;
}

interface TileOverlay {
  dirt: Sprite | null;
  fresh: Sprite | null;
}

interface AnimatedTile {
  sprite: Sprite;
  /** Deterministic local offset: neighboring tiles do not flash in lockstep. */
  phase: number;
}

const GRASS_WIND = [0, 1, 2, 1] as const;

/** A tile of the apron just drawn (World stands its decoration on it). */
export interface ApronTile {
  i: number;
  j: number;
  ground: Ground;
}

/**
 * Draws the ground: chunked tile sprites (culled per chunk), pollution overlays and the
 * "re-greened" highlight. Reads `map.changed` every frame to update only what changed. Around the
 * map, the apron (systems/world/apron.ts): the border's ground drawn outside the map, chunk by
 * chunk as the view first needs it (`cover`), behind the map's own tiles.
 */
export class MapRenderer {
  readonly root = new Container();
  /** The apron's chunks, under the map's. */
  private readonly apronLayer = new Container();
  /** Apron chunks already built (or found to hold no tile outside the map), by `cx,cy`. */
  private readonly apronBuilt = new Set<string>();
  /** The screen rect (world px) the apron already covers. */
  private covered: Rect | null = null;
  private readonly chunks: Chunk[] = [];
  private readonly chunkOf: Int32Array;
  private readonly base: (Sprite | null)[];
  private readonly overlays = new Map<number, TileOverlay>();
  private readonly tallGrass: AnimatedTile[] = [];
  private readonly water: AnimatedTile[] = [];
  private readonly deep: AnimatedTile[] = [];
  private waterTime = 0;
  private windTick = -1;
  private waterTick = -1;
  private deepTick = -1;
  /** Map bounds in screen space. */
  readonly bounds: Rect;

  constructor(
    private readonly map: GameMap,
    private readonly floorDesign?: FloorDesign,
    /** The apron's ground where the map's edge is open (systems/world/apron.ts). */
    private readonly apronFill: Ground = Ground.Forest,
    /** The Color Ink zone whose floor materials and terrain details it draws (core/assets/terrainArt.ts). */
    private readonly environment?: string,
    /** The zone's terrain atlas is loaded: shore, quay, masonry and woodland edges, local details. */
    private readonly terrain = false,
    /** The map's tiles (indexes) under a building bigger than a tile: the design may floor them. */
    private readonly underBuilding: ReadonlySet<number> = new Set(),
  ) {
    this.root.addChild(this.apronLayer);
    const n = map.width * map.height;
    this.chunkOf = new Int32Array(n).fill(-1);
    this.base = new Array(n).fill(null);
    const cw = Math.ceil(map.width / CHUNK);
    const ch = Math.ceil(map.height / CHUNK);
    // Chunks in back-to-front order (by cx + cy).
    const order: Array<[number, number]> = [];
    for (let cy = 0; cy < ch; cy++) for (let cx = 0; cx < cw; cx++) order.push([cx, cy]);
    order.sort((a, b) => a[0] + a[1] - (b[0] + b[1]) || a[0] - b[0]);
    let minX = Infinity;
    let minY = Infinity;
    let maxX = -Infinity;
    let maxY = -Infinity;
    for (const [cx, cy] of order) {
      const container = new Container();
      const overlays = new Container();
      const tiles: Array<[number, number]> = [];
      for (let j = cy * CHUNK; j < Math.min(map.height, (cy + 1) * CHUNK); j++) {
        for (let i = cx * CHUNK; i < Math.min(map.width, (cx + 1) * CHUNK); i++) tiles.push([i, j]);
      }
      tiles.sort((a, b) => a[0] + a[1] - (b[0] + b[1]));
      let bx0 = Infinity;
      let by0 = Infinity;
      let bx1 = -Infinity;
      let by1 = -Infinity;
      for (const [i, j] of tiles) {
        const sprite = this.makeTile(i, j);
        if (!sprite) continue;
        container.addChild(sprite);
        this.addTerrain(container, sprite, i, j);
        const k = map.index(i, j);
        this.base[k] = sprite;
        this.chunkOf[k] = this.chunks.length;
        const top = gridToScreen(i, j);
        bx0 = Math.min(bx0, top.x - TW / 2);
        bx1 = Math.max(bx1, top.x + TW / 2);
        by0 = Math.min(by0, top.y - 6);
        by1 = Math.max(by1, top.y + TH);
      }
      container.addChild(overlays);
      if (container.children.length > 1) {
        this.root.addChild(container);
        const bounds = { x: bx0, y: by0, w: bx1 - bx0, h: by1 - by0 };
        this.chunks.push({ container, overlays, bounds });
        minX = Math.min(minX, bx0);
        minY = Math.min(minY, by0);
        maxX = Math.max(maxX, bx1);
        maxY = Math.max(maxY, by1);
      } else {
        container.destroy();
      }
    }
    this.bounds = { x: minX, y: minY, w: maxX - minX, h: maxY - minY };
  }

  /** The ground drawn at (i, j): the map's, or the apron's beyond its edge. */
  readonly groundAround = (i: number, j: number): Ground =>
    this.map.inBounds(i, j) ? this.map.groundAt(i, j) : apronGround(this.map, i, j, this.apronFill);

  /** The floor design's frame on the map's tile (i, j) of ground `g` (a building's footprint included). */
  private designed(i: number, j: number, g: Ground): string | undefined {
    if (!this.map.inBounds(i, j)) return undefined;
    const k = this.map.index(i, j);
    return floorFrameForGround(this.floorDesign, k, g, this.underBuilding.has(k));
  }

  /**
   * The ground the terrain's edges read: a building's footprint the design floors (with a frame the
   * atlas has) reads as paving, so no masonry rims the floor showing under an open building.
   */
  private readonly edgeGround = (i: number, j: number): Ground => {
    const g = this.groundAround(i, j);
    if (g !== Ground.Wall) return g;
    const f = this.designed(i, j, g);
    return f && textures.has(f) ? Ground.Stone : g;
  };

  /**
   * The zone's terrain details over a tile (core/assets/terrainArt.ts): its shore, quay, masonry
   * and woodland edges and a local detail, read from the ground drawn around it, the apron's
   * included, so they carry on past the map's edge.
   */
  private addTerrain(container: Container, sprite: Sprite, i: number, j: number): void {
    if (!this.terrain) return;
    const names = terrainEdgeFrames(this.map, i, j, this.edgeGround);
    // The floor design's frame drawn here (as tileSprite draws it): a detail only on its own kind of floor.
    const designed = this.designed(i, j, this.map.inBounds(i, j) ? this.map.groundAt(i, j) : Ground.Void);
    const surface = terrainSurfaceFrame(this.map, i, j, this.environment, this.groundAround, designed && textures.has(designed) ? designed : undefined);
    if (surface) names.push(surface);
    for (const name of names) {
      const detail = new Sprite(textures.get(name));
      detail.position.copyFrom(sprite.position);
      container.addChild(detail);
    }
  }

  private makeTile(i: number, j: number): Sprite | null {
    return this.tileSprite(i, j, this.map.groundAt(i, j), true);
  }

  /** The sprite of ground `g` at (i, j); `inMap`: the map's own tile (floor design, path edges). */
  private tileSprite(i: number, j: number, g: Ground, inMap: boolean): Sprite | null {
    const h = hash2(i, j, 1);
    let name: string;
    switch (g) {
      case Ground.Void:
        return null;
      case Ground.Grass:
        name = `grass_${h < 0.1 ? 3 : Math.floor(hash2(j, i, 2) * 3)}`;
        break;
      case Ground.TallGrass:
        name = `tallGrass_${Math.floor(h * TILE_VARIANTS.tallGrass)}`;
        break;
      case Ground.Path: {
        const notPath = (a: number, b: number) => this.map.groundAt(a, b) !== Ground.Path;
        const mask = (notPath(i, j - 1) ? 1 : 0) | (notPath(i + 1, j) ? 2 : 0) | (notPath(i, j + 1) ? 4 : 0) | (notPath(i - 1, j) ? 8 : 0);
        name = `path_${mask}_${Math.floor(h * TILE_VARIANTS.path)}`;
        break;
      }
      case Ground.Water:
        name = 'water_0';
        break;
      case Ground.Forest:
        name = `forest_${Math.floor(h * TILE_VARIANTS.forest)}`;
        break;
      case Ground.Floor:
        name = `floor_${Math.floor(h * 3)}`;
        break;
      case Ground.Stone:
        name = `stone_${Math.floor(h * 3)}`;
        break;
      case Ground.Sand:
        name = `sand_${Math.floor(h * 3)}`;
        break;
      case Ground.Snow:
        name = `snow_${Math.floor(h * 3)}`;
        break;
      case Ground.Deep:
        name = 'deep_0';
        break;
      case Ground.Dock:
        name = `dock_${Math.floor(h * 3)}`;
        break;
      case Ground.Carpet:
        name = `carpet_${Math.floor(h * 3)}`;
        break;
      case Ground.Wall:
        name = 'wallBase_0';
        break;
      default:
        return null;
    }
    // The floor design's frame (the map's own tiles), else the zone's material for the ground.
    const authored = (inMap ? this.designed(i, j, g) : undefined) ?? materialFloorFrame(this.map, i, j, this.environment, this.groundAround);
    if (authored && textures.has(authored)) name = authored;
    const s = new Sprite(textures.get(name));
    const p = gridToScreen(i, j);
    s.position.set(p.x, p.y);
    if (g === Ground.TallGrass) this.tallGrass.push({ sprite: s, phase: Math.floor(hash2(i, j, 72) * GRASS_WIND.length) });
    if (g === Ground.Water) this.water.push({ sprite: s, phase: Math.floor(hash2(i, j, 73) * TILE_VARIANTS.water) });
    if (g === Ground.Deep) this.deep.push({ sprite: s, phase: Math.floor(hash2(i, j, 74) * 2) });
    return s;
  }

  /**
   * Draws the apron's chunks that `view` (world px) shows and are not drawn yet; returns their
   * tiles (none once the view stays inside what is already covered). A chunk is drawn whole, so a
   * view that moves a little needs nothing new.
   */
  cover(view: Rect): ApronTile[] {
    const c = this.covered;
    if (c && view.x >= c.x && view.y >= c.y && view.x + view.w <= c.x + c.w && view.y + view.h <= c.y + c.h) return [];
    // A tile row more on each side, and the tall things (trees, galleys) standing below the view.
    const r = tilesInRect(view, TW, 64);
    const added: ApronTile[] = [];
    const m = this.map;
    for (let cy = Math.floor(r.j0 / CHUNK); cy <= Math.floor(r.j1 / CHUNK); cy++) {
      for (let cx = Math.floor(r.i0 / CHUNK); cx <= Math.floor(r.i1 / CHUNK); cx++) {
        const key = `${cx},${cy}`;
        if (this.apronBuilt.has(key)) continue;
        this.apronBuilt.add(key);
        const container = new Container();
        let bx0 = Infinity;
        let by0 = Infinity;
        let bx1 = -Infinity;
        let by1 = -Infinity;
        for (let j = cy * CHUNK; j < (cy + 1) * CHUNK; j++) {
          for (let i = cx * CHUNK; i < (cx + 1) * CHUNK; i++) {
            if (m.inBounds(i, j)) continue;
            const g = apronGround(m, i, j, this.apronFill);
            const sprite = this.tileSprite(i, j, g, false);
            if (!sprite) continue;
            container.addChild(sprite);
            this.addTerrain(container, sprite, i, j);
            added.push({ i, j, ground: g });
            const top = gridToScreen(i, j);
            bx0 = Math.min(bx0, top.x - TW / 2);
            bx1 = Math.max(bx1, top.x + TW / 2);
            by0 = Math.min(by0, top.y - 6);
            by1 = Math.max(by1, top.y + TH);
          }
        }
        if (!container.children.length) {
          container.destroy();
          continue;
        }
        this.apronLayer.addChild(container);
        this.chunks.push({ container, overlays: container, bounds: { x: bx0, y: by0, w: bx1 - bx0, h: by1 - by0 } });
      }
    }
    // Covered for sure: the view and the tile's width around it (chunks are drawn whole).
    this.covered = { x: view.x - TW, y: view.y - TW, w: view.w + TW * 2, h: view.h + TW * 2 };
    return added;
  }

  /** Culls chunks outside the view and applies pollution changes. */
  update(dt: number, view: Rect): void {
    for (const c of this.chunks) {
      const b = c.bounds;
      c.container.visible = b.x < view.x + view.w && b.x + b.w > view.x && b.y < view.y + view.h && b.y + b.h > view.y;
    }
    this.waterTime += dt;
    const windTick = Math.floor(this.waterTime / 0.24);
    if (windTick !== this.windTick) {
      this.windTick = windTick;
      for (const tile of this.tallGrass) {
        const texture = textures.get(`tallGrass_${GRASS_WIND[(windTick + tile.phase) % GRASS_WIND.length]}`);
        if (tile.sprite.texture !== texture) tile.sprite.texture = texture;
      }
    }
    const waterTick = Math.floor(this.waterTime / 0.55);
    if (waterTick !== this.waterTick) {
      this.waterTick = waterTick;
      for (const tile of this.water) {
        const texture = textures.get(`water_${(waterTick + tile.phase) % TILE_VARIANTS.water}`);
        if (tile.sprite.texture !== texture) tile.sprite.texture = texture;
      }
    }
    const deepTick = Math.floor(this.waterTime / 0.72);
    if (deepTick !== this.deepTick) {
      this.deepTick = deepTick;
      for (const tile of this.deep) {
        const texture = textures.get(`deep_${(deepTick + tile.phase) % 2}`);
        if (tile.sprite.texture !== texture) tile.sprite.texture = texture;
      }
    }

    if (this.map.changed.size) {
      for (const k of this.map.changed) this.refreshTile(k);
      this.map.changed.clear();
    }
  }

  private refreshTile(k: number): void {
    const chunkIdx = this.chunkOf[k]!;
    const baseSprite = this.base[k];
    if (chunkIdx < 0 || !baseSprite) return;
    const chunk = this.chunks[chunkIdx]!;
    const dirt = this.map.dirt[k]!;
    const freshT = this.map.fresh.get(k) ?? 0;
    let ov = this.overlays.get(k);
    if (!ov) {
      ov = { dirt: null, fresh: null };
      this.overlays.set(k, ov);
    }
    // Dead-grass tint on the base tile + blotchy brown overlay.
    const t = Math.min(1, dirt * 1.3);
    baseSprite.tint = lerpColor(0xffffff, 0xb0784a, t);
    if (dirt > POLLUTION.VISIBLE) {
      if (!ov.dirt) {
        const i = k % this.map.width;
        const j = (k - i) / this.map.width;
        ov.dirt = new Sprite(textures.get(`dirt_${Math.floor(hash2(i, j, 9) * TILE_VARIANTS.dirt)}`));
        ov.dirt.position.copyFrom(baseSprite.position);
        chunk.overlays.addChild(ov.dirt);
      }
      ov.dirt.alpha = POLLUTION.OVERLAY_MIN_ALPHA + (POLLUTION.OVERLAY_MAX_ALPHA - POLLUTION.OVERLAY_MIN_ALPHA) * dirt;
    } else if (ov.dirt) {
      ov.dirt.destroy();
      ov.dirt = null;
    }
    if (freshT > 0) {
      if (!ov.fresh) {
        ov.fresh = new Sprite(textures.get('fresh_0'));
        ov.fresh.position.copyFrom(baseSprite.position);
        chunk.overlays.addChild(ov.fresh);
      }
      ov.fresh.alpha = 0.85 * Math.min(1, freshT / POLLUTION.FRESH_TIME) ** 1.5;
    } else if (ov.fresh) {
      ov.fresh.destroy();
      ov.fresh = null;
    }
    if (!ov.dirt && !ov.fresh) this.overlays.delete(k);
  }
}
