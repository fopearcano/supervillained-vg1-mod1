/**
 * The TS twin of the Godot port's stage walk (godot/src/automation/stage_walk_scene.gd, StageWalkScene: DEBUG > STAGES,
 * `--runner=walk`, the smoke group `stages`, the screenshots `stage-*`; `gz-walk-curved` until phase 05): Zampano walked on any
 * stage, no rules, no foes. The TS game has no such scene (a development aid of the port's debug exports); this one is
 * written with the TS game's own modules, statement for statement as the Godot scene, so that the screenshots of
 * scripts/godot/ts_shots.mjs show the same thing as the Godot ones (npm run godot:compare). Imported in the booted
 * game's page (the harness) and mounted as its only scene (`mountStageWalk`, through window.__sv's game); it changes
 * nothing in src/.
 *
 * - A story stage is built as src/story/engine/stage.ts setStage builds it (its rows parsed with its base and no exit
 *   required, the plain "zampano" skin made sure of, the palette of the stage's chapter for its theme, its floor
 *   design, the forest, the curve of OPTIONS > WORLD, the apron `apronFill(def.apron ?? APRON_BY_THEME[def.theme])`,
 *   its buildings, the story's top reach), with the touch controls a walk sets (StoryControls.setControls(true,
 *   'BARK', true, {})) in the story's layout;
 * - "greenzone" as src/core/flow/greenZone/greenZoneScene.ts builds its World (LEVEL_1, the palette of its number for
 *   'greenzone', the curve option only), the controls as that scene leaves them, in the Green Zone's layout.
 * A step: World.beginStep, the intent from the input, his movement, World.endStep; a frame: World.render, the controls'
 * update and energy. The stage's key is written at the top left. Escape (the action `back`) closes it.
 */
import { Container } from 'pixi.js';
import { CAMERA } from '../../src/config';
import { ensureCharacters } from '../../src/core/assets/build';
import { floorDesignForMap, paletteForChapter } from '../../src/core/assets/environment';
import type { Game } from '../../src/core/app/game';
import { PixelText } from '../../src/core/render/text/pixelText';
import type { Scene } from '../../src/core/scene/scene';
import { World } from '../../src/core/stage/world';
import { LEVEL_1 } from '../../src/content/levels/level1';
import { APRON_BY_THEME, STORY_MAPS, THEMES, type MapKey, type StoryMap } from '../../src/content/maps/storyMaps';
import { loadLevel, parseAsciiMap } from '../../src/systems/world/level';
import { Ground, LEGEND, isGroundWalkable } from '../../src/systems/world/tiles';
import { TouchControls } from '../../src/ui/touch/touchControls';
import { greenZoneTouchLayout, storyTouchLayout } from '../../src/ui/touch/touchLayout';

/** The Green Zone's key, beside the story's stages. */
export const GREEN_ZONE = 'greenzone';

/**
 * The chapter of each story stage: the first level whose script stages it (StageWalkScene.CHAPTERS). No script stages
 * lawn, darkwood, desert or interior (src/content/campaign/chapters): their level is the table's choice, by theme.
 */
export const CHAPTERS: Record<string, number> = {
  jerusalem: 2, study: 1, lawn: 1, darkwood: 2, fair: 2, venice: 3, stMarks: 3, ship: 4, interior: 7, island: 6, zara: 5,
  winter: 6, road: 2, palace: 7, desert: 2, city: 7, breach: 7, shattered: 8, neighborhood: 1, field: 7, plain: 7,
  tourney: 2, farms: 2, lido: 3, sailingQuays: 4, deckToDeck: 4, zarawalls: 5, zarastreets: 5, wintercamp: 6, corfu: 6,
  burnedQuarter: 7, dreamScraps: 8, longWayRound: 8,
};

const LABEL_X = 4;
const LABEL_Y = 4;

/** src/story/engine/stage.ts apronFill (module-private there). */
function apronFill(symbol: string): Ground {
  const g = LEGEND[symbol]?.ground;
  return typeof g === 'number' && !isGroundWalkable(g) && g !== Ground.Void ? g : Ground.Forest;
}

/** The World of the stage `key`, Zampano at its start facing N. */
export function buildWorld(game: Game, key: string): World {
  if (key === GREEN_ZONE) {
    const level = loadLevel(LEVEL_1);
    const palette = paletteForChapter(LEVEL_1.number, 'greenzone', LEVEL_1.palette);
    return new World(level, palette, { curve: () => game.worldCurve() });
  }
  const def: StoryMap = STORY_MAPS[key as MapKey];
  if (!def) throw new Error(`[stages] no stage '${key}'`);
  const chapter = CHAPTERS[key]!;
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const skin = 'zampano';
  void ensureCharacters([skin]);
  const palette = paletteForChapter(chapter, def.theme, THEMES[def.theme]);
  return new World(level, palette, {
    playerSkin: skin,
    forest: true,
    floorDesign: floorDesignForMap(chapter, key as MapKey, palette, level),
    curve: () => game.worldCurve(),
    apron: apronFill(def.apron ?? APRON_BY_THEME[def.theme]),
    buildings: def.buildings,
    topReach: { upright: CAMERA.STORY_TOP_REACH, sideways: CAMERA.LANDSCAPE_STORY_TOP_REACH },
  });
}

export class StageWalkScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = false;
  readonly world: World;
  readonly controls: TouchControls;
  readonly uiLayer = new Container();
  readonly label: PixelText;

  constructor(
    readonly game: Game,
    readonly key: string,
  ) {
    this.world = buildWorld(game, key);
    this.root.addChild(this.world.root, this.uiLayer);
    this.controls = new TouchControls(game.input);
    if (!this.isGreenZone()) {
      this.controls.configure({ pee: false, action: 'BARK' });
      this.controls.configure({ pee: false, action: 'BARK', run: true, story: true, knight: false });
      this.controls.setActionMode('bark', 'BARK', 0, 1);
    }
    this.label = new PixelText(this.isGreenZone() ? 'GREEN ZONE' : key.toUpperCase(), { color: '#ffffff', shadow: '#000000' }).setOrigin(0, 0);
    this.label.position.set(LABEL_X, LABEL_Y);
    this.uiLayer.addChild(this.controls.root, this.label);
  }

  isGreenZone(): boolean {
    return this.key === GREEN_ZONE;
  }

  enter(): void {
    this.world.snapCamera();
    this.controls.setEnabled(true);
  }

  exit(): void {
    this.controls.setEnabled(false);
    this.world.destroy();
  }

  resize(w: number, h: number): void {
    this.world.camera.setView(w, h);
    const touch = this.isGreenZone() ? greenZoneTouchLayout(w, h) : storyTouchLayout(w, h);
    this.controls.setLayout(touch.buttons, touch.view);
  }

  back(): void {
    this.game.scenes.remove(this);
  }

  update(dt: number): void {
    const input = this.game.input;
    if (input.consume('back')) {
      this.back();
      return;
    }
    this.world.beginStep();
    const player = this.world.player;
    player.setIntent(input.move.x, input.move.y, input.runHeld, input.moveAnalog);
    player.updateMovement(dt, this.world.map);
    this.world.endStep(dt);
  }

  render(alpha: number, frameDt: number): void {
    this.world.render(alpha, frameDt);
    this.controls.update(frameDt);
    this.controls.setEnergy(this.world.player.energy.fraction, this.world.player.canRun);
  }
}

/** The stage walk of `key` as the game's only scene (Game.start without the loop, which the harness holds stopped). */
export function mountStageWalk(game: Game, key: string): StageWalkScene {
  const scene = new StageWalkScene(game, key);
  game.scenes.replaceAll(scene);
  return scene;
}

/**
 * The walk runner's fixed input (godot/src/automation/walk.gd, WalkRunner.WALK_INPUT): [x, y, steps], the joystick's
 * knob at (x, y) times INPUT.JOYSTICK_RADIUS from its base for `steps` steps; (0, 0) lets go.
 */
export const WALK_INPUT: readonly (readonly [number, number, number])[] = [
  [0.0, -0.6, 90],
  [0.7, -0.7, 90],
  [0.5, 0.0, 60],
  [0.0, 1.0, 90],
  [0.0, 0.0, 30],
  [-0.7, 0.0, 90],
  [-0.7, -0.7, 60],
  [0.45, 0.45, 90],
];
