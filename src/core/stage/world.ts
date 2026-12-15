import { Container, TilingSprite } from 'pixi.js';
import { buildBuildingTextures, buildLevelTextures } from '../assets/build';
import type { PlayableCharacterKey, SpriteKey } from '../assets/manifest';
import { OCCLUSION, STORY } from '../../config';
import { hash2 } from '../util/rng';
import type { Entity } from '../../entities/entity';
import { PropEntity } from '../../entities/prop';
import { BuildingColumn, buildingColumns, type BuildingGroup } from '../../entities/building';
import { BUILDINGS, buildingProblems, footprintTiles, type BuildingKind, type BuildingPlacement } from '../../systems/world/buildings';
import { Zampano } from '../../entities/zampano';
import { Camera, NO_TOP_REACH, type TopReach } from './camera';
import { compareDepth, occludes, overlapWidth, rectsOverlap, type Rect } from '../math/depth';
import { gridToScreen, gridVecToScreen } from '../math/projection';
import type { LevelData, Palette } from '../../systems/world/level';
import { GameMap } from '../../systems/world/map';
import { MapRenderer } from './mapRenderer';
import { Ground, PROP_SPRITE, type PropKind } from '../../systems/world/tiles';
import { textures } from '../assets';
import { environmentTerrain, hasEnvironmentArt, type FloorDesign } from '../assets/environment';
import { TERRAIN_BACKDROP } from '../assets/terrainArt';
import type { CurveShape, Standing } from '../math/curve';
import { WorldCurve } from './worldCurve';
import { apronDecor } from '../../systems/world/apron';

export interface WorldOptions {
  /** Optional visual floor composition; never changes runtime ground or collision. */
  floorDesign?: FloorDesign;
  /** Decorative trees on forest border tiles. */
  forest?: boolean;
  /** Player-ready dog skin; the campaign currently selects Zampanò's costumes. */
  playerSkin?: PlayableCharacterKey;
  /**
   * OPTIONS > WORLD: the dome the stage is drawn on (read at every frame), null for flat
   * (`Game.worldCurve`). Without it the stage is flat.
   */
  curve?: () => CurveShape | null;
  /**
   * The apron's ground where the map's edge is open (systems/world/apron.ts; forest by default):
   * what is drawn outside the map, so the view never shows the empty space beyond it.
   */
  apron?: Ground;
  /**
   * Buildings bigger than a tile, each on a rectangle of '%' tiles of the map (StoryMap.buildings,
   * systems/world/buildings.ts): drawn in depth-sorted columns, with no wall blocks under them.
   */
  buildings?: readonly BuildingPlacement[];
  /**
   * How far the camera may go past the top of its bounds (Camera.topReach): a story stage's is its
   * HUD's band and a margin (CAMERA.STORY_TOP_REACH); none by default (the Green Zone walk).
   */
  topReach?: TopReach;
}

/**
 * A playable isometric world: map + ground renderer + depth-sorted entities + camera.
 * Shared by the arcade level (GameScene) and every story sub-level (StoryScene).
 */
export class World {
  readonly root = new Container();
  private readonly backdrop: TilingSprite | null;
  /** The ground: the map's tiles and the decal layer (what the curved world bends). */
  readonly groundLayer = new Container();
  readonly decalLayer = new Container();
  /**
   * Upright things of the ground's layers (`Standing`), held here, unbent, while the world is
   * curved; empty while it is flat.
   */
  readonly standLayer = new Container();
  readonly objectLayer = new Container();
  readonly fxLayer = new Container();
  readonly map: GameMap;
  readonly mapRenderer: MapRenderer;
  readonly camera = new Camera();
  /** The curved world (OPTIONS > WORLD): what the effects ask (`dropAt`); flat unless chosen. */
  readonly curve: WorldCurve;
  readonly entities: Entity[] = [];
  /** The `Standing` things and where each was in the ground (its home) before the curve took it. */
  private readonly standing = new Map<Container & Standing, { parent: Container | null; index: number }>();
  readonly player: Zampano;
  /** Entity the camera follows (default: Zampanò). */
  cameraTarget: Entity | null = null;
  /** Extra vertical camera offset (px). */
  cameraLift = 10;
  /** Forest trees on the forest (the map's border and the apron's). */
  private readonly forest: boolean;
  /** The map's buildings bigger than a tile (each a group of columns that fade together). */
  readonly buildings: BuildingGroup[] = [];
  /** The tiles under a building ("i,j"): no wall block is drawn there. */
  private readonly footprints = new Set<string>();

  constructor(
    readonly level: LevelData,
    readonly palette: Palette,
    opts: WorldOptions = {},
  ) {
    buildLevelTextures(palette);
    this.map = new GameMap(level);
    const terrain = environmentTerrain(palette).length > 0;
    const environment = hasEnvironmentArt(palette.environment) ? palette.environment : undefined;
    // The tiles under a building: the floor design may floor them (the ground an open drawing shows).
    const underBuilding = new Set((opts.buildings ?? []).flatMap((p) => (p.kind in BUILDINGS ? footprintTiles(p) : []).map((t) => this.map.index(t.i, t.j))));
    this.mapRenderer = new MapRenderer(this.map, opts.floorDesign, opts.apron ?? Ground.Forest, environment, terrain, underBuilding);
    this.forest = opts.forest !== false;
    // The zone's backdrop, behind everything: it shows only where neither the map nor its apron
    // draws ground (the holes of the shattered dream).
    this.backdrop = terrain ? new TilingSprite({ texture: textures.get(TERRAIN_BACKDROP) }) : null;
    if (this.backdrop) this.root.addChild(this.backdrop);
    this.objectLayer.sortableChildren = true;
    this.curve = new WorldCurve(opts.curve ?? (() => null));
    this.groundLayer.addChild(this.mapRenderer.root, this.decalLayer);
    this.root.addChild(this.groundLayer, this.standLayer, this.objectLayer, this.fxLayer);

    for (const p of this.map.props) {
      const sprite = PROP_SPRITE[p.kind];
      const v = Math.floor(hash2(p.i, p.j, 3) * sprite.variants);
      const e = new PropEntity(sprite.key as SpriteKey, v, p.x, p.y, p, p.info.tall);
      if (p.kind === 'bush' || p.kind === 'vine') e.depthBias = 0.1;
      this.addEntity(e);
    }
    if (opts.buildings?.length) this.spawnBuildings(opts.buildings);
    this.spawnWallBlocks();
    if (this.forest) this.spawnForest();

    this.player = new Zampano(this.map.start.x, this.map.start.y, opts.playerSkin ?? 'zampano');
    this.player.face('N');
    this.addEntity(this.player);
    this.camera.bounds = this.walkableBounds(4);
    this.camera.topReach = opts.topReach ?? NO_TOP_REACH;
  }

  /**
   * True when something tall drawn after a figure standing at (gx, gy) with this screen `box` (px
   * from its feet) covers STORY.SPOT_HIDDEN of it or more: a house, a gate, a tree, a wall block,
   * one of the men. Those fade for the player only, so whoever else stands there is hidden.
   * `ignore`: things not to count (people who will have moved on by the time anyone stands there).
   */
  hidesSpot(gx: number, gy: number, box: Rect, ignore: readonly Entity[] = []): boolean {
    const s = gridToScreen(gx, gy);
    const rect = { x: s.x + box.x, y: s.y + box.y, w: box.w, h: box.h };
    const subject = { gx, gy, depthBias: 0, id: Number.MAX_SAFE_INTEGER };
    return this.entities.some((e) => {
      if (!e.fadeable || !e.alive || e === this.player || ignore.includes(e)) return false;
      const r = e.screenRect();
      if (!occludes(e, r, subject, rect)) return false;
      const w = Math.min(r.x + r.w, rect.x + rect.w) - Math.max(r.x, rect.x);
      const h = Math.min(r.y + r.h, rect.y + rect.h) - Math.max(r.y, rect.y);
      return w * h >= STORY.SPOT_HIDDEN * rect.w * rect.h;
    });
  }

  addEntity(e: Entity): void {
    this.entities.push(e);
    this.objectLayer.addChild(e);
  }

  removeEntity(e: Entity): void {
    const i = this.entities.indexOf(e);
    if (i >= 0) this.entities.splice(i, 1);
    e.destroy();
  }

  /**
   * `s` (in the ground's layers) stands upright when the world is curved: moved out of the bent
   * ground into `standLayer` and placed by `s.stand` at every frame; back home when flat.
   */
  addStanding(s: Container & Standing): void {
    if (!this.standing.has(s)) this.standing.set(s, { parent: null, index: 0 });
  }

  /** Stops standing `s` up, putting it back home first (its owner destroys it with its home). */
  removeStanding(s: Container & Standing): void {
    if (this.standing.has(s) && s.parent === this.standLayer && !s.destroyed) this.sendHome(s);
    this.standing.delete(s);
  }

  private sendHome(s: Container & Standing): void {
    const home = this.standing.get(s);
    if (home?.parent && !home.parent.destroyed) home.parent.addChildAt(s, Math.min(home.index, home.parent.children.length));
    else this.standLayer.removeChild(s);
    s.stand(null);
  }

  /** Screen-space bounds of the walkable area, grown by `marginTiles`. */
  walkableBounds(marginTiles: number): Rect {
    let x0 = Infinity;
    let y0 = Infinity;
    let x1 = -Infinity;
    let y1 = -Infinity;
    const m = this.map;
    for (let j = 0; j < m.height; j++) {
      for (let i = 0; i < m.width; i++) {
        if (!m.isWalkable(i, j)) continue;
        const c = gridToScreen(i + 0.5, j + 0.5);
        x0 = Math.min(x0, c.x);
        x1 = Math.max(x1, c.x);
        y0 = Math.min(y0, c.y);
        y1 = Math.max(y1, c.y);
      }
    }
    const mx = marginTiles * 16;
    const my = marginTiles * 8;
    const b = this.mapRenderer.bounds;
    const x = Math.max(b.x, x0 - mx);
    const y = Math.max(b.y, y0 - my - 40);
    return { x, y, w: Math.min(b.x + b.w, x1 + mx) - x, h: Math.min(b.y + b.h, y1 + my + 40) - y };
  }

  /** Decorative trees on forest tiles near the playable area (and a few deeper ones). */
  private spawnForest(): void {
    const m = this.map;
    for (let j = 0; j < m.height; j++) {
      for (let i = 0; i < m.width; i++) {
        if (m.groundAt(i, j) !== Ground.Forest) continue;
        let near = false;
        for (let b = -2; b <= 2 && !near; b++) for (let a = -2; a <= 2 && !near; a++) if (m.isWalkable(i + a, j + b)) near = true;
        const h = hash2(i, j, 21);
        if ((near && h < 0.42) || (!near && h < 0.05)) {
          this.addEntity(new PropEntity('forestTree', hash2(i, j, 22) < 0.5 ? 0 : 1, i + 0.5, j + 0.5, null, true));
        }
      }
    }
  }

  /**
   * Draws the apron the view shows (the ground outside the map: systems/world/apron.ts) and stands
   * its decoration up, as the map's own border has it: trees, wall blocks, a galley out at sea.
   */
  private coverApron(view: Rect): void {
    const m = this.map;
    const walkable = (i: number, j: number) => m.isWalkable(i, j);
    for (const t of this.mapRenderer.cover(view)) {
      const d = apronDecor(t.ground, t.i, t.j, walkable, hash2, this.forest, this.mapRenderer.groundAround);
      if (d) this.addEntity(new PropEntity(d.key, d.variant, t.i + 0.5, t.j + 0.5, null, true));
    }
  }

  /**
   * The map's buildings, column by column (their footprints are '%' tiles, a ship's or a boat's
   * open water, '~': checked here).
   */
  private spawnBuildings(placements: readonly BuildingPlacement[]): void {
    const rows: string[] = [];
    for (let j = 0; j < this.map.height; j++) {
      let row = '';
      for (let i = 0; i < this.map.width; i++) {
        const g = this.map.groundAt(i, j);
        row += g === Ground.Wall ? '%' : g === Ground.Deep && !this.map.propAt(i, j) ? '~' : '.';
      }
      rows.push(row);
    }
    const problems = buildingProblems(rows, placements);
    if (problems.length) throw new Error(`buildings: ${problems.join('; ')}`);
    buildBuildingTextures(this.palette, placements.map((p) => p.kind));
    for (const p of placements) {
      for (const t of footprintTiles(p)) this.footprints.add(`${t.i},${t.j}`);
      this.placeBuilding(p);
    }
  }

  private placeBuilding(p: BuildingPlacement): BuildingGroup {
    const columns = buildingColumns(p);
    for (const c of columns) this.addEntity(c);
    const group = columns[0]!.group;
    this.buildings.push(group);
    return group;
  }

  /**
   * Draws every building of kind `from` as `to` (same footprint): the Hercules gone from his
   * pedestal (7.9). Drawing only; the footprint stays a wall.
   */
  replaceBuilding(from: BuildingKind, to: BuildingKind): void {
    const a = BUILDINGS[from];
    const b = BUILDINGS[to];
    if (a.a !== b.a || a.b !== b.b) throw new Error(`replaceBuilding: ${from} and ${to} differ in footprint`);
    const old = this.buildings.filter((g) => g.kind === from);
    if (!old.length) return;
    buildBuildingTextures(this.palette, [...this.buildings.map((g) => g.kind).filter((k) => k !== from), to]);
    for (const g of old) {
      this.buildings.splice(this.buildings.indexOf(g), 1);
      for (const c of g.pieces) this.removeEntity(c);
      this.placeBuilding({ ...g.placement, kind: to });
    }
  }

  /** Wall tiles are drawn as depth-sorted blocks (only those next to walkable ground, none under a building). */
  private spawnWallBlocks(): void {
    const m = this.map;
    for (let j = 0; j < m.height; j++) {
      for (let i = 0; i < m.width; i++) {
        if (m.groundAt(i, j) !== Ground.Wall || this.footprints.has(`${i},${j}`)) continue;
        let near = false;
        for (let b = -2; b <= 2 && !near; b++) for (let a = -2; a <= 2 && !near; a++) if (m.isWalkable(i + a, j + b)) near = true;
        if (!near) continue;
        const e = new PropEntity('wallBlock', Math.floor(hash2(i, j, 5) * 2), i + 0.5, j + 0.5, null, true);
        this.addEntity(e);
      }
    }
  }

  snapCamera(): void {
    const t = this.cameraTarget ?? this.player;
    const s = gridToScreen(t.gx, t.gy);
    this.camera.snapTo(s.x, s.y - this.cameraLift);
  }

  /** Call at the start of every logic step. */
  beginStep(): void {
    for (const e of this.entities) e.savePrev();
  }

  /** Updates non-player entities, the pollution field and the camera. */
  endStep(dt: number): void {
    for (const e of this.entities) if (e !== this.player) e.update(dt);
    this.map.update(dt);
    const t = this.cameraTarget ?? this.player;
    const ps = gridToScreen(t.gx, t.gy);
    // The look-ahead follows where he goes (not into a wall he pushes against).
    const ahead = t === this.player ? this.player.ahead : null;
    const vs = ahead ? gridVecToScreen(ahead.x, ahead.y) : { x: 0, y: 0 };
    this.camera.update(dt, ps.x, ps.y - this.cameraLift, vs.x, vs.y);
  }

  /**
   * Positions the world, culls, depth-sorts and fades occluders; with the curved world on, also
   * moves the entities down onto the dome and bends the ground. Returns the view rect.
   */
  render(alpha: number, frameDt: number): Rect {
    const target = this.cameraTarget ?? this.player;
    const anchor = target.screenPoint(alpha);
    // Rounded relative to the followed character, so he does not jitter on screen while he walks.
    const origin = this.camera.viewOrigin(alpha, anchor);
    this.root.position.set(-origin.x, -origin.y);
    const view: Rect = { x: origin.x, y: origin.y, w: this.camera.viewW, h: this.camera.viewH };
    if (this.backdrop) {
      this.backdrop.position.set(view.x, view.y);
      this.backdrop.width = view.w;
      this.backdrop.height = view.h;
      this.backdrop.tilePosition.set(-Math.round(view.x / 5), -Math.round(view.y / 5));
    }
    // The curved world pulls the ground into view from `reach` px above it (0 while flat). Held
    // at his feet as `sync` will place them, so he stays put.
    const reach = this.curve.begin(view, { x: Math.round(anchor.x), y: Math.round(anchor.y) + target.z });
    const ground = reach ? { x: view.x, y: view.y - reach, w: view.w, h: view.h + reach } : view;
    this.coverApron(ground);
    this.mapRenderer.update(frameDt, ground);
    const cullView: Rect = { x: view.x - 24, y: view.y - 24 - reach, w: view.w + 48, h: view.h + 72 + reach };
    const visible: Entity[] = [];
    const playerRect = this.player.screenRect();
    for (const g of this.buildings) g.hides = false;
    for (const e of this.entities) {
      const r = e.screenRect();
      e.visible = !e.offStage && rectsOverlap(r, cullView);
      if (!e.visible) continue;
      visible.push(e);
      if (e.fadeable) {
        // Nothing fades for a player kept off the stage (a mini-game's board draws him).
        const hides = !this.player.offStage && occludes(e, r, this.player, playerRect);
        if (e instanceof BuildingColumn) {
          // A column never fades alone (no clear stripe through a building): its building fades
          // whole when a column covers a good part of him, not a sliver at his edge.
          e.fadeTarget = 1;
          if (hides && overlapWidth(r, playerRect) >= OCCLUSION.BUILDING_MIN_COVER) e.group.hides = true;
        } else e.fadeTarget = hides ? OCCLUSION.FADED_ALPHA : 1;
      }
    }
    for (const e of visible) {
      if (e.fadeable) {
        // A building fades whole when any of its columns hides him (no clear stripe through it).
        if (e instanceof BuildingColumn && e.group.hides) e.fadeTarget = OCCLUSION.FADED_ALPHA;
        e.fade += (e.fadeTarget - e.fade) * Math.min(1, frameDt * OCCLUSION.FADE_RATE);
      }
      e.sync(alpha);
    }
    visible.sort(compareDepth);
    for (let k = 0; k < visible.length; k++) {
      const v = visible[k]!;
      if (v.zIndex !== k) v.zIndex = k;
    }
    if (this.curve.on) {
      // Upright and crisp: each one moved down by the dome's drop at its feet (its anchor, below z);
      // a building's columns all by the drop at its footprint's middle, so it moves down whole (a
      // drop per column would cut its drawing into steps).
      const drops = new Map<BuildingGroup, number>();
      for (const e of visible) {
        if (e instanceof BuildingColumn) {
          let drop = drops.get(e.group);
          if (drop === undefined) drops.set(e.group, (drop = Math.round(this.curve.dropAt(e.group.centre.x, e.group.centre.y))));
          e.position.y += drop;
        } else e.position.y += Math.round(this.curve.dropAt(e.position.x, e.position.y + e.z));
      }
      this.curve.bend(this.groundLayer, view, reach, this.root.toGlobal({ x: view.x + view.w / 2, y: view.y + view.h / 2 }));
    } else this.curve.bend(this.groundLayer, view, 0, view);
    this.standUp();
    return view;
  }

  /** The `Standing` things: out of the bent ground and placed while curved, home while flat. */
  private standUp(): void {
    for (const [s, home] of this.standing) {
      if (s.destroyed) {
        this.standing.delete(s);
        continue;
      }
      if (this.curve.on) {
        if (s.parent !== this.standLayer) {
          home.parent = s.parent;
          home.index = s.parent ? s.parent.getChildIndex(s) : 0;
          this.standLayer.addChild(s);
        }
        s.stand(this.curve);
      } else if (s.parent === this.standLayer) this.sendHome(s);
    }
  }

  teleport(gx: number, gy: number): void {
    this.player.setPosition(gx, gy);
    this.snapCamera();
  }

  /** Prop sprite key of a prop kind (re-exported for convenience). */
  static spriteOf(kind: PropKind): string {
    return PROP_SPRITE[kind].key;
  }

  destroy(): void {
    for (const e of this.entities) e.alive = false;
    this.root.destroy({ children: true });
    this.curve.destroy();
  }
}
