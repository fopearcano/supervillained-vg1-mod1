import { CAMERA, STORY } from '../../config';
import { ensureCharacters } from '../../core/assets/build';
import { floorDesignForMap, paletteForChapter } from '../../core/assets/environment';
import {
  EXIT_LANDMARK_DEPTH_BIAS,
  EXIT_LANDMARK_TOP,
  exitLandmarkVariant,
  type ExitLandmarkOrientation,
  type ExitLandmarkStyle,
} from '../../core/assets/environmentLandmarks';
import { ARMOURED_SKINS, costumeFor, type CharacterKey, type PlayAs, type PlayableCharacterKey } from '../../core/assets/manifest';
import { isDreamChapter } from '../../systems/campaign/rules';
import { dreamCostume, dreamSkin } from '../../systems/campaign/costumes';
import { Actor, type Behavior, type Point, type Who } from '../../entities/actor';
import { PropEntity } from '../../entities/prop';
import type { Dir8 } from '../../core/math/projection';
import { parseAsciiMap } from '../../systems/world/level';
import { Ground, LEGEND, isGroundWalkable } from '../../systems/world/tiles';
import { World } from '../../core/stage/world';
import { APRON_BY_THEME, STORY_MAPS, THEMES, type MapKey, type StoryMap } from '../../content/maps/storyMaps';
import type { StageOptions } from './context';
import type { StoryScene } from './storyScene';

const SPECIALS = new Set(['fortune', 'falcon', 'stag']);

/**
 * The scene's isometric stage: the World built from a story map, its markers, and the script's
 * characters on it (StoryScene delegates to it).
 */
export class StoryStage {
  world: World | null = null;
  mapKey: MapKey | null = null;
  readonly actors = new Map<string, Actor>();
  /** Scene-specific walk-through thresholds, retained until the stage changes. */
  private readonly exitLandmarks = new Map<string, readonly [PropEntity, PropEntity]>();
  /** Spots already reported on this stage by `checkSpot` (one line each). */
  private readonly badSpots = new Set<string>();
  /** Who the player controls (`?as=`): Zampanò by default. */
  playAs: PlayAs = 'zampano';

  constructor(private readonly scene: StoryScene) {}

  /** Builds the isometric stage from a story map. Zampanò wears his dream costume by default. */
  setStage(key: MapKey, opts: StageOptions): World {
    // The FX layers belong to the scene: take them out before the old world is destroyed.
    this.scene.worldFx.removeFromParent();
    this.scene.bleach = 0;
    this.scene.visor = 0;
    this.scene.visorStyle = 'helmet';
    this.scene.fog = 0;
    this.world?.destroy();
    this.actors.clear();
    this.exitLandmarks.clear();
    this.badSpots.clear();
    const def: StoryMap = STORY_MAPS[key];
    const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
    const skin = this.costume(opts.skinKey ?? (opts.skin === 'plain' ? 'zampano' : dreamSkin()));
    ensureCharactersNow([skin]);
    const palette = paletteForChapter(this.scene.chapter.number, def.theme, THEMES[def.theme]);
    const world = new World(level, palette, {
      playerSkin: skin,
      forest: true,
      floorDesign: floorDesignForMap(this.scene.chapter.number, key, palette, level),
      curve: () => this.scene.game.worldCurve(),
      apron: apronFill(def.apron ?? APRON_BY_THEME[def.theme]),
      buildings: def.buildings,
      // The camera goes past the stage's top by the HUD's band and a margin: what stands there shows below it.
      topReach: { upright: CAMERA.STORY_TOP_REACH, sideways: CAMERA.LANDSCAPE_STORY_TOP_REACH },
    });
    this.world = world;
    this.mapKey = key;
    world.fxLayer.addChild(this.scene.worldFx);
    this.scene.worldFx.removeChildren();
    this.scene.worldFx.addChild(this.scene.particles.root, this.scene.popups.root);
    // Sparks and speech go where the curved world shows their point (no change while flat).
    this.scene.particles.ground = world.curve;
    this.scene.popups.ground = world.curve;
    this.scene.stageLayer.removeChildren();
    this.scene.stageLayer.addChild(world.root);
    world.camera.setView(this.scene.w, this.scene.h);
    if (opts.at) {
      const p = this.marker(opts.at);
      this.checkSpot(p, 'the stage start', STORY.SPOT_ROOM);
      world.player.setPosition(p.x, p.y);
    }
    if (opts.face) world.player.face(opts.face);
    world.snapCamera();
    return world;
  }

  /** Grid center of a marker digit, 'S', 'E', or an explicit [x, y]. */
  marker(m: string | Point): Point {
    if (typeof m !== 'string') return m;
    const lvl = this.world?.level;
    if (!lvl) return { x: 0, y: 0 };
    if (m === 'S') return { x: lvl.start.i + 0.5, y: lvl.start.j + 0.5 };
    if (m === 'E') return { x: lvl.exit.i + 0.5, y: lvl.exit.j + 0.5 };
    const p = lvl.markers[m];
    if (!p) throw new Error(`marker ${m} missing on map ${this.mapKey}`);
    return { x: p.i + 0.5, y: p.j + 0.5 };
  }

  /**
   * Ensures one non-solid, two-piece visual threshold at an existing story goal. It never enters
   * GameMap props, so collision, reach distance and autopilot navigation stay exactly as scripted.
   */
  ensureExitLandmark(
    def: { style: ExitLandmarkStyle; orientation?: ExitLandmarkOrientation },
    at: Point,
  ): number {
    const world = this.world;
    if (!world) throw new Error('exit landmark without a stage');
    const orientation = def.orientation ?? 'NE';
    const key = `${def.style}|${orientation}|${at.x.toFixed(3)},${at.y.toFixed(3)}`;
    if (this.exitLandmarks.has(key)) return EXIT_LANDMARK_TOP;

    const back = new PropEntity(
      'exitLandmark',
      exitLandmarkVariant(def.style, orientation, 'back'),
      at.x,
      at.y,
      null,
      false,
    );
    const front = new PropEntity(
      'exitLandmark',
      exitLandmarkVariant(def.style, orientation, 'front'),
      at.x,
      at.y,
      null,
      true,
    );
    back.depthBias = -EXIT_LANDMARK_DEPTH_BIAS;
    front.depthBias = EXIT_LANDMARK_DEPTH_BIAS;
    world.addEntity(back);
    world.addEntity(front);
    this.exitLandmarks.set(key, [back, front]);
    return EXIT_LANDMARK_TOP;
  }

  /**
   * Places a character. In the dream the cast wear their armour (`dress`), whatever the script
   * names: `addActor('jack', 'jack', ...)` in 2.3 is Jack in arms.
   */
  addActor(name: string, who: Who, at: string | Point, behavior?: Behavior, face?: Dir8): Actor {
    if (!this.world) throw new Error('addActor without a stage');
    const key = this.dress(who);
    if (!SPECIALS.has(key)) ensureCharactersNow([key as CharacterKey]);
    const p = this.marker(at);
    this.checkSpot(p, `${name}'s place`, STORY.SPOT_ROOM);
    this.removeActor(name);
    const a = new Actor(name, key, p.x, p.y);
    if (behavior) a.setBehavior(behavior);
    if (face) a.face(face);
    this.actors.set(name, a);
    this.world.addEntity(a);
    return a;
  }

  /**
   * Reports a spot a script places a character on or sends one to when it lies inside a wall or
   * a solid prop, with less than `room` of free ground around it: the character stands in the
   * thing, or never arrives and the step waits out its time limit (6.1's table, 2026-12). Only a
   * console error, so the smoke and the playtest fail on it while a player's game goes on. The
   * room is the player's measure (his radius less a move's arrival distance), not a wider body's:
   * the 120 px men (0.45) slide off solid props, and no scripted spot comes nearer a wall square
   * than their radius.
   */
  checkSpot(p: Point, what: string, room: number): void {
    const map = this.world?.map;
    if (!map || !map.circleBlocked(p.x, p.y, room)) return;
    const key = `${what}|${p.x},${p.y}`;
    if (this.badSpots.has(key)) return;
    this.badSpots.add(key);
    console.error(`[story] ${this.scene.sub.id}: ${what} (${p.x}, ${p.y}) is inside a wall or a solid prop on map ${this.mapKey}`);
  }

  actor(name: string): Actor {
    const a = this.actors.get(name);
    if (!a) throw new Error(`no actor ${name}`);
    return a;
  }

  removeActor(name: string): void {
    const a = this.actors.get(name);
    if (!a) return;
    this.actors.delete(name);
    this.world?.removeEntity(a);
  }

  get player() {
    return this.world!.player;
  }

  /**
   * He wears armour (Zampanò's, or the armour of the dog played instead) and has been armed
   * (the `knight` ability, 2.3): the SWORD and the SHIELD are his.
   */
  get knighted(): boolean {
    const key = this.world?.player.animator.key;
    return !!key && ARMOURED_SKINS.has(key) && this.scene.state.abilities.includes('knight');
  }

  /** The skin for one of Zampanò's costumes, for whoever is played. */
  costume(key: PlayableCharacterKey): PlayableCharacterKey {
    return costumeFor(this.playAs, key);
  }

  /** What a script's character wears in this scene: the cast's armour in the dream (levels 2-7). */
  dress<K extends Who>(who: K): K | CharacterKey {
    return dreamCostume(who, this.scene.chapter.number, this.playAs);
  }

  /**
   * The sprite a speaker's portrait shows: in the dream, Zampanò's is the skin he wears on the stage
   * and the cast's is their armour, as their figures are; elsewhere the plain one (Zampanò's own is
   * the skin he wears even there, when a stage dresses him in the dream's armour). Unlike `dress`,
   * the played dog is not left out: Pierre is the armoured Sbrimbrulòn even when Sbrimbrulòn is
   * played (his scripts place `sbrimbrulonKnight`).
   */
  portraitOf(key: CharacterKey): CharacterKey {
    if (!isDreamChapter(this.scene.chapter.number)) {
      // Out of the dream he is plain, unless a stage still dresses him in its armour (8.1, the dream's last scraps).
      const worn = key === 'zampano' ? this.world?.player.animator.key : undefined;
      return worn && worn !== this.costume('zampano') ? worn : key;
    }
    if (key === 'zampano') return this.world?.player.animator.key ?? this.costume(dreamSkin());
    return dreamCostume(key, this.scene.chapter.number);
  }

  /** The scene is torn down: the world goes (the scene's FX layers were taken out first). */
  destroy(): void {
    this.world?.destroy();
    this.world = null;
    this.exitLandmarks.clear();
  }
}

/** Generates placeholder sprites for characters right away (sheets load asynchronously). */
function ensureCharactersNow(keys: CharacterKey[]): void {
  void ensureCharacters(keys);
}

/** The ground of an apron symbol: a solid ground of the legend ('#', '%', '~'), forest otherwise. */
function apronFill(symbol: string): Ground {
  const g = LEGEND[symbol]?.ground;
  return typeof g === 'number' && !isGroundWalkable(g) && g !== Ground.Void ? g : Ground.Forest;
}
