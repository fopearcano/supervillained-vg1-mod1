import { Container } from 'pixi.js';
import { Emitter } from '../../util/emitter';
import { type GameEvents } from '../../../systems/greenZone/events';
import type { Game } from '../../app/game';
import { isLandscape } from '../../app/display';
import type { Scene } from '../../scene/scene';
import { AMBUSH, DIGESTION, HUNGER } from '../../../config';
import { ExitMarker } from '../../../entities/effects/exitMarker';
import { MagnetRings } from '../../../entities/effects/magnetRings';
import type { Zampano } from '../../../entities/zampano';
import type { Entity } from '../../../entities/entity';
import { GameFx } from './greenZoneFx';
import type { Camera } from '../../stage/camera';
import { gridVecToScreen } from '../../math/projection';
import { clampLives, livesSpeed } from '../../../systems/greenZone/lives';
import { Ambush } from '../../../systems/greenZone/ambush';
import { nearestHideSpot } from '../../../systems/greenZone/hideSpot';
import { Rules } from '../../../systems/greenZone/rules';
import { Threats } from '../../../systems/greenZone/threats';
import { GlitchFilter } from '../../render/filters/glitchFilter';
import { AttackBanner } from '../../../ui/hud/attackBanner';
import { Shout } from '../../../ui/effects/shout';
import { Hud, type RadarDot } from '../../../ui/hud/greenZoneHud';
import { RADAR_R } from '../../../ui/hud/radar';
import { landscapeKeepOut, type Box } from '../../../ui/hud/greenZoneHudLayout';
import { TouchControls } from '../../../ui/touch/touchControls';
import { greenZoneTouchLayout } from '../../../ui/touch/touchLayout';
import { loadLevel, type LevelDef } from '../../../systems/world/level';
import type { GameMap } from '../../../systems/world/map';
import { Ground } from '../../../systems/world/tiles';
import { World } from '../../stage/world';
import { paletteForChapter } from '../../assets/environment';

/** Callbacks the scene flow (title → briefing → game → end) plugs in. */
export interface GameSceneHooks {
  onComplete?(scene: GameScene): void;
  onGameOver?(scene: GameScene): void;
  onMenu?(scene: GameScene): void;
}

/** The gameplay scene: world, entities, rules, camera, HUD, effects. */
export class GameScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  readonly world: World;
  readonly uiLayer = new Container();
  readonly events = new Emitter<GameEvents>();
  readonly rules: Rules;
  readonly threats: Threats;
  /** Bagnaskiz's band, rushing in from off-screen half way (level data `events.ambush`), or null. */
  readonly ambush: Ambush | null;
  readonly hud: Hud;
  readonly banner = new AttackBanner();
  /** The band's big NOW! (over the world, under the buttons). */
  readonly shout = new Shout();
  private readonly attackFilter = new GlitchFilter();
  /** Smoothed visual intensity of the "under attack" effects. */
  private attackFx = 0;
  private burst = 0;
  readonly fx: GameFx;
  readonly controls: TouchControls;
  hooks: GameSceneHooks = {};
  /** When false, gameplay is frozen (title/briefing shown over the level). */
  active = true;
  /** The exit's flag, ring and label. */
  private readonly exitMarker: ExitMarker;
  private readonly magnetRings = new MagnetRings();
  private time = 0;
  private endNotified = false;
  /**
   * The one-time tips already given in this walk: queued on the banner, which shows each in turn
   * once no attack has its line. One that comes during an attack lasting to the exit is not seen
   * in this walk; every walk is a new scene, so it is given again the next time its moment comes
   * in a later walk (tests/tipQueue.test.ts).
   */
  private readonly tipsGiven = new Set<string>();
  /** Held sideways: what the kept popups keep out of (view px: the thumbs' corners...), and for which view, RUN and hand. */
  private keepOut: { w: number; h: number; run: boolean; left: boolean; boxes: Box[] } | null = null;

  constructor(
    readonly game: Game,
    readonly levelDef: LevelDef,
  ) {
    const level = loadLevel(levelDef);
    const palette = paletteForChapter(levelDef.number, 'greenzone', levelDef.palette);
    // The redesigned park uses its own ground layout, with Color Ink materials selected per tile.
    this.world = new World(level, palette, { curve: () => game.worldCurve() });
    this.root.addChild(this.world.root, this.uiLayer);

    // Exit: flag + glowing ring + label.
    this.exitMarker = new ExitMarker(this);

    // Lives from the title's counter; each extra life costs speed (systems/greenZone/lives.ts).
    const lives = clampLives(game.settings.lives);
    this.rules = new Rules(this, levelDef, lives);
    this.player.speedMul = livesSpeed(lives);
    this.threats = new Threats(this, this.rules, levelDef);
    const ambush = levelDef.events.ambush;
    this.ambush = ambush ? new Ambush(this, this.rules, ambush, levelDef.seed, () => ({ w: this.game.width, h: this.game.height })) : null;
    // While his band lies in wait (and a little after they leave), Bagnaskiz does not also roam.
    this.threats.attackHeld = () => this.ambush?.holdsAttack ?? false;
    // Frightened by them, he can bark back: his bark reaches the band too.
    this.threats.band = this.ambush;
    this.fx = new GameFx(this.events, this.player, this.camera, () => this.rules.poopWarning);
    this.world.decalLayer.addChild(this.fx.below, this.magnetRings);
    this.fx.terrainAt = (x, y) => {
      const i = Math.floor(x);
      const j = Math.floor(y);
      if (this.map.isWaterAt(x, y)) return 'water';
      if (this.map.propAt(i, j)?.kind === 'bush') return 'bush';
      return this.map.groundAt(i, j) === Ground.TallGrass ? 'tall' : 'ground';
    };
    this.world.fxLayer.addChild(this.fx.above);
    // The effects go where the curved world shows their point (no change while flat).
    this.fx.ground = this.world.curve;

    this.hud = new Hud(game.input);
    this.controls = new TouchControls(game.input);
    this.uiLayer.addChild(this.shout.root, this.controls.root, this.hud.root, this.banner.root);
    this.events.on('ambushNow', (e) => this.shout.show(e.text));
    // The walk's loop, taught once each when it first matters: brown ground is cleaned with pee,
    // a poop is hidden in a bush, water refills pee (hunger: in update).
    const clean = () => this.tip('clean', this.game.input.usingTouch ? 'PEE TO CLEAN IT!' : 'PEE (SPACE) TO CLEAN IT!');
    this.events.on('pollutionSurge', clean);
    this.events.on('ambushLeave', clean);
    this.events.on('poop', () => {
      this.fx.hideSpot = null;
      clean();
    });
    this.events.on('digestWarning', () => {
      this.fx.hideSpot = nearestHideSpot(this.map, this.player.gx, this.player.gy, DIGESTION.HIDE_SEARCH);
      this.tip('hide', 'POOP IN A BUSH!');
    });
    this.events.on('peeEmpty', () => this.tip('drink', 'DRINK TO REFILL PEE!'));

    this.events.on('levelComplete', () => {
      this.controls.setEnabled(false);
    });
    this.events.on('attackStart', () => {
      this.banner.start();
      this.burst = 0.6;
    });
    this.events.on('attackEnd', () => this.banner.end());
    this.events.on('barkHit', () => (this.burst = Math.max(this.burst, 0.15)));
  }

  /** Queues a tip for the banner's hint line, once per walk for each `id`. */
  private tip(id: string, text: string): void {
    if (this.tipsGiven.has(id)) return;
    this.tipsGiven.add(id);
    this.banner.tip(text);
  }

  // Delegates kept for the rules, threats and automation scripts.
  get worldRoot(): Container {
    return this.world.root;
  }
  get map(): GameMap {
    return this.world.map;
  }
  get player(): Zampano {
    return this.world.player;
  }
  get camera(): Camera {
    return this.world.camera;
  }
  get entities(): Entity[] {
    return this.world.entities;
  }

  addEntity(e: Entity): void {
    this.world.addEntity(e);
  }

  removeEntity(e: Entity): void {
    this.world.removeEntity(e);
  }

  enter(): void {
    this.world.snapCamera();
    this.setControlsEnabled(this.active);
  }

  setControlsEnabled(on: boolean): void {
    this.controls.setEnabled(on);
    this.hud.setMenuEnabled(on);
  }

  resize(w: number, h: number): void {
    this.camera.setView(w, h);
    // Upright as always; sideways (OPTIONS > LANDSCAPE) in from the edges (ui/touch/touchLayout.ts).
    const touch = greenZoneTouchLayout(w, h);
    this.controls.setLayout(touch.buttons, touch.view);
    this.hud.layout(w, h);
    this.banner.layout(w, h);
    this.shout.layout(w, h);
  }

  /** Android Back during the walk: the pause menu (Flow.pause decides whether it may open). */
  back(): void {
    this.hooks.onMenu?.(this);
  }

  update(dt: number): void {
    this.time += dt;
    this.world.beginStep();
    const input = this.game.input;
    if (this.active) {
      if (input.consume('menu') && this.rules.state === 'playing') this.hooks.onMenu?.(this);
      this.rules.update(dt, input);
      if (this.rules.state === 'playing') {
        this.threats.update(dt, input);
        this.ambush?.update(dt);
        if (this.rules.hunger.value <= HUNGER.LOW_WARNING) this.tip('eat', 'EAT TREATS!');
      }
    } else {
      this.player.setIntent(0, 0);
    }
    this.world.endStep(dt);
    // Voices from off screen stay readable: kept inside the view, below the HUD.
    const v = this.camera.viewRect();
    const k = AMBUSH.VOICE_INSET;
    const top = isLandscape(v.w, v.h) ? k.LANDSCAPE_TOP : k.TOP;
    this.fx.voices.keepIn = { x: v.x + k.SIDE, y: v.y + top, w: v.w - k.SIDE * 2, h: v.h - top };
    // The popups made with `keep` (POLLUTION SURGE!) too.
    this.fx.popups.keepIn = this.fx.voices.keepIn;
    // Held sideways they also keep off the thumbs' corners and off each other, off the banner's
    // GREEN ZONE / UNDER ATTACK while those show (a surge comes with them), and the popups off the
    // voices (GameFx places those first).
    const title = isLandscape(v.w, v.h) ? this.banner.titleBoxes() : null;
    const out = isLandscape(v.w, v.h) ? [...this.keepOutFor(v.w, v.h), ...(title ?? [])] : null;
    const clear = out ? out.map((b) => ({ x: v.x + b.x, y: v.y + b.y, w: b.w, h: b.h })) : null;
    this.fx.voices.keepClear = clear;
    this.fx.popups.keepClear = clear;
    this.fx.update(dt);
    this.updateAttackFx(dt);

    if (!this.endNotified && this.rules.state !== 'playing' && this.rules.endedFor > 1.1) {
      this.endNotified = true;
      if (this.rules.state === 'complete') this.hooks.onComplete?.(this);
      else this.hooks.onGameOver?.(this);
    }
  }

  /**
   * What the kept popups keep out of on a `w` x `h` view held sideways (view px): the thumbs'
   * corners, taller with the RUN button, the radar on the joystick's side (CONTROLS can change
   * both mid-walk), MENU's label, and the Level box at the bottom of a tablet.
   */
  private keepOutFor(w: number, h: number): Box[] {
    const input = this.game.input;
    const run = input.runMode !== 'stick';
    const left = input.leftHanded;
    const o = this.keepOut;
    if (o && o.w === w && o.h === h && o.run === run && o.left === left) return o.boxes;
    const k = AMBUSH.VOICE_INSET;
    const boxes = landscapeKeepOut(w, h, k.LANDSCAPE_CORNER_W, run ? k.LANDSCAPE_CORNER_RUN_H : k.LANDSCAPE_CORNER_H, left, RADAR_R);
    this.keepOut = { w, h, run, left, boxes };
    return boxes;
  }

  /** Sepia palette shift + glitch bursts on the world while the zone is under attack. */
  private updateAttackFx(dt: number): void {
    const target = this.threats.director.intensity(this.map.health());
    const rate = target > this.attackFx ? 2.5 : 0.8;
    this.attackFx += (target - this.attackFx) * Math.min(1, rate * dt);
    if (this.attackFx < 0.005 && target === 0) this.attackFx = 0;
    if (this.burst > 0) this.burst -= dt;
    else if (this.attackFx > 0 && Math.random() < 0.006 + 0.02 * this.attackFx) this.burst = 0.08 + Math.random() * 0.15;
    const f = this.attackFilter;
    f.time = this.time;
    f.sepia = Math.min(0.9, this.attackFx * 0.95);
    f.scanlines = this.attackFx * 0.35;
    f.glitch = this.burst > 0 ? 0.35 + this.attackFx * 0.5 : 0;
    f.rgb = this.burst > 0 ? 2 + this.attackFx * 2 : this.attackFx > 0.5 ? 1 : 0;
    f.flash = 0;
    if (!this.active) return;
    const want = this.attackFx > 0;
    const has = this.worldRoot.filters?.length === 1 && this.worldRoot.filters[0] === f;
    if (want && !has) this.worldRoot.filters = [f];
    else if (!want && has) this.worldRoot.filters = [];
    const pug = this.threats.pug;
    const hint =
      pug && pug.active
        ? this.game.input.usingTouch
          ? 'BARK AT BAGNASKIZ!'
          : 'BARK (J) AT BAGNASKIZ!'
        : this.map.health() < this.threats.director.threshold
          ? 'PEE TO HEAL THE ZONE!'
          : null;
    this.banner.update(dt, hint);
    this.shout.update(dt);
  }

  render(alpha: number, frameDt: number): void {
    this.world.render(alpha, frameDt);
    this.exitMarker.render(this.time);
    this.drawMagnetFields();
    this.controls.update(frameDt);
    this.controls.setPeeCharges(this.rules.bladder.charges, this.rules.bladder.max, this.rules.bladder.regenFraction);
    this.controls.setBarkReady(this.threats.barkReadiness);
    this.controls.setEnergy(this.player.energy.fraction, this.player.canRun);
    this.hud.update(this.hudState(), frameDt);
  }

  /** Pulsing rings converging on nearby balls: shows the magnet pull area. */
  private drawMagnetFields(): void {
    this.magnetRings.draw(this.threats.balls, this.player, this.time);
  }

  private hudState() {
    const st = this.rules.stats;
    const p = this.player;
    const radar: RadarDot[] = [];
    const rel = (x: number, y: number) => gridVecToScreen(x - p.gx, y - p.gy);
    for (const t of this.rules.treats) {
      const d = rel(t.gx, t.gy);
      if (Math.abs(d.x) < 260 && Math.abs(d.y) < 260) radar.push({ dx: d.x, dy: d.y, color: 0xff3b6b });
    }
    for (const poop of this.rules.poops) {
      const d = rel(poop.gx, poop.gy);
      if (!poop.cleaned) radar.push({ dx: d.x, dy: d.y, color: 0x8a5422 });
    }
    for (const c of this.threats.cats) {
      const d = rel(c.gx, c.gy);
      radar.push({ dx: d.x, dy: d.y, color: 0x3ff0ff, size: 3 });
    }
    for (const b of this.threats.balls) {
      const d = rel(b.gx, b.gy);
      radar.push({ dx: d.x, dy: d.y, color: 0xffe23a, size: 2 });
    }
    const pug = this.threats.pug;
    if (pug) {
      const d = rel(pug.gx, pug.gy);
      radar.push({ dx: d.x, dy: d.y, color: 0xff7a1f, size: 4, blink: true });
    }
    if (this.ambush?.revealed) {
      for (const m of this.ambush.band) {
        const d = rel(m.actor.gx, m.actor.gy);
        radar.push({ dx: d.x, dy: d.y, color: 0xff7a1f, size: 3, blink: true });
      }
    }
    const exit = rel(this.map.exit.x, this.map.exit.y);
    return {
      pees: st.pees,
      poops: st.poops,
      treats: st.treats,
      stars: this.rules.stars,
      lives: st.lives,
      hunger: this.rules.hunger.fraction,
      score: st.score,
      time: st.time,
      zoneName: this.levelDef.zoneName,
      level: this.levelDef.number,
      radar,
      exit: { dx: exit.x, dy: exit.y },
    };
  }

  exit(): void {
    for (const e of this.entities) e.alive = false;
    this.events.clear();
    // The MENU button belongs to Input (shared): off until the next HUD turns it on.
    this.hud.setMenuEnabled(false);
    // Pooled popup texts are out of the display tree: root.destroy does not reach them.
    this.fx.popups.destroy();
    this.fx.voices.destroy();
    // PIXI leaves a container's filters alone when it is destroyed: the world frees its curved
    // ground's filter (World.destroy, as a story stage's world does), the scene its attack glitch.
    this.world.destroy();
    this.attackFilter.destroy();
  }

  /** Debug/test summary. */
  debugState(): Record<string, unknown> {
    const st = this.rules.stats;
    return {
      player: { gx: +this.player.gx.toFixed(2), gy: +this.player.gy.toFixed(2), facing: this.player.facing, state: this.player.state },
      health: +this.map.health().toFixed(4),
      stars: this.rules.stars,
      hunger: +this.rules.hunger.value.toFixed(1),
      charges: this.rules.bladder.charges,
      progress: +this.map.progressAt(this.player.gx, this.player.gy).toFixed(3),
      state: this.rules.state,
      stats: { ...st, time: +st.time.toFixed(1) },
      treatsLeft: this.rules.treats.length,
      attack: this.threats.director.state,
      pug: this.threats.pug ? { state: this.threats.pug.state, hits: this.threats.pug.hits } : null,
      ambush: this.ambush ? this.ambush.director.phase : null,
      cats: this.threats.cats.length,
      balls: this.threats.balls.length,
    };
  }

  /** Debug/test helper: teleport Zampanò. */
  teleport(gx: number, gy: number): void {
    this.world.teleport(gx, gy);
  }
}
