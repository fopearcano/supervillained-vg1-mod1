import { isLandscape } from '../../core/app/display';
import { Container } from 'pixi.js';
import { type CharacterKey, type PlayAs, type PlayableCharacterKey } from '../../core/assets/manifest';
import type { ExitLandmarkOrientation, ExitLandmarkStyle } from '../../core/assets/environmentLandmarks';
import { fadeSentiment } from '../../systems/campaign/rules';
import { type CampaignState, type Effects } from '../../systems/campaign/model';
import type { ChapterDef, SubLevelDef } from '../../content/campaign/types';
import type { Game } from '../../core/app/game';
import type { Scene } from '../../core/scene/scene';
import type { Actor, Behavior, Point, Who } from '../../entities/actor';
import { Particles } from '../../entities/effects/particles';
import { Popups } from '../../entities/effects/popups';
import { gridToScreen, type Dir8 } from '../../core/math/projection';
import { C } from '../../ui/widgets/retro';
import { TouchControls, type ActionMode } from '../../ui/touch/touchControls';
import { storyTouchLayout } from '../../ui/touch/touchLayout';
import { ScreenOverlay } from '../../ui/effects/screenOverlay';
import { NoticeStack } from '../../ui/hud/noticeStack';
import type { World } from '../../core/stage/world';
import type { MapKey } from '../../content/maps/storyMaps';
import { STORY } from '../../config';
import type { Autopilot } from '../pilot/autopilot';
import { Forage } from '../walk/forage';
import type { Step } from './step';
import { CardLayer } from '../../ui/story/cardLayer';
import { Showcase } from '../../ui/story/showcase';
import { DialogueBox } from '../../ui/story/dialogueBox';
import { StoryHud } from '../../ui/story/storyHud';
import type { VisorStyle } from '../../systems/story/visorSlit';
import type { StageOptions, StoryHooks } from './context';
import { StoryRunner } from './runner';
import { StoryStage } from './stage';
import { StoryControls } from './controls';
import { SAY_TOP, StoryEffects } from './effects';

export type { StageOptions, StoryHooks } from './context';

/**
 * Runs one sub-level's script over an isometric stage (or a mini-game). It is the Scene the flows
 * push and the `ctx` every step and script gets: it owns the layers, the HUD, the dialogue box,
 * the cards and the touch controls, and delegates the step queue (engine/runner), the stage
 * (engine/stage), the controls a step wants (engine/controls) and the effects (engine/effects).
 */
export class StoryScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  readonly stageLayer = new Container();
  readonly gameLayer = new Container();
  readonly uiLayer = new Container();
  readonly worldFx = new Container();
  readonly hud: StoryHud;
  readonly dialogue = new DialogueBox();
  readonly cards = new CardLayer();
  /** A thing seen close up over the walk (the plunder of 7.9). */
  readonly showcase: Showcase;
  readonly controls: TouchControls;
  readonly particles = new Particles();
  readonly popups = new Popups();
  /** The visor's bands (1.1's bucket, 2.1's helm), then the fog and flash: first in uiLayer. */
  readonly screenOverlay = new ScreenOverlay();
  /** The World built from a story map, its markers and the script's characters. */
  private readonly stage = new StoryStage(this);
  /** Screen-space change notices (+5 SENTIMENT...). */
  private readonly notices: NoticeStack;
  /** The step queue: the running step, the ones to come, the ones cutting in. */
  private readonly runner: StoryRunner;
  w = 216;
  h = 400;
  time = 0;
  /** Seconds the scene has been paused by a modal (used by steps for timers). */
  locked = false;
  /**
   * True when the scene was restarted from the pause menu: the feeling fades again on the fresh
   * copy of the campaign (core/state/campaignSave.ts beginAttempt), without its notice a second time.
   */
  restarted = false;
  /** Automated playtest driver (null in normal play). */
  pilot: Autopilot | null = null;
  /** Seconds left of hushMusic. */
  private hushT = 0;
  /** Calls waiting on the scene's clock (`later`), in no order; gone with the scene. */
  private timers: Array<{ at: number; run: () => void }> = [];
  /**
   * Playtest counters: how often the player had to start a walk or mini-game again, and the
   * seconds spent playing (in walks, in mini-games: the action time, lines and cards apart).
   */
  readonly metrics = { restarts: 0, caught: 0, nerveBroken: 0, ran: 0, minis: [] as string[], choices: [] as string[], walkTime: 0, miniTime: 0 };
  /** What the joystick and the buttons do now, and what the step wanted (kept through a pause). */
  private readonly controlModes = new StoryControls(this);
  /** Flash, visor, fog, bleach, shake: built last, so its bleach filter is made when it was. */
  private readonly effects = new StoryEffects(this);

  constructor(
    readonly game: Game,
    /** This attempt's copy of the campaign (StoryFlow commits it when the scene is finished). */
    readonly state: CampaignState,
    readonly chapter: ChapterDef,
    readonly sub: SubLevelDef,
    private readonly hooks: StoryHooks,
  ) {
    this.runner = new StoryRunner(this, hooks);
    this.hud = new StoryHud(game.input);
    this.showcase = new Showcase({
      leftHanded: () => game.input.leftHanded,
      playerX: () => {
        const p = this.world?.player;
        return p && this.world ? gridToScreen(p.gx, p.gy).x - (this.world.camera.x - this.w / 2) : null;
      },
      dialogueTop: () => this.dialogue.openTop,
      hudBottom: () => this.hud.bottom,
      noticesBottom: () => this.notices.uprightBottom,
    });
    this.controls = new TouchControls(game.input);
    this.notices = new NoticeStack(this.uiLayer, this.hud);
    this.root.addChild(this.stageLayer, this.gameLayer, this.uiLayer);
    this.uiLayer.addChild(this.screenOverlay, this.showcase, this.controls.root, this.hud.root, this.dialogue.root, this.cards.root);
    this.hud.setTitle(sub.id, sub.title);
    // A speaker's portrait wears what his figure on the stage wears (armour in the dream).
    this.dialogue.portraitFor = (key) => this.portraitOf(key);
    this.controls.setEnabled(false);
    this.controls.configure({ pee: false, action: 'BARK' });
  }

  // ------------------------------------------------------------------ lifecycle

  enter(): void {
    this.runner.queue = this.sub.script();
    // The feeling fades between dream scenes: wonder and weeping have to keep filling it.
    const lost = fadeSentiment(this.state, this.chapter.number);
    if (lost && !this.restarted) this.notice(`-${lost} SENTIMENT: THE FEELING FADES`, '#9aa4c0', 2.5);
    this.next();
  }

  exit(): void {
    this.runner.stop();
    if (this.hushT > 0) this.game.audio.setDuck(1);
    // The MENU button belongs to Input (shared): off until the next HUD turns it on.
    this.hud.setMenuEnabled(false);
    // The FX layers are the scene's, not the world's: freed here (world.destroy skips them).
    this.worldFx.removeFromParent();
    this.popups.destroy();
    this.worldFx.destroy({ children: true });
    if (this.pilot) this.game.input.override = null;
    this.stage.destroy();
    // After the stage: the world that carried the bleach is gone (`set bleach` returns early now).
    this.effects.destroy();
  }

  resize(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.hud.layout(w, h);
    this.dialogue.layout(w, h);
    this.cards.layout(w, h);
    this.showcase.layout(w, h);
    this.world?.camera.setView(w, h);
    // Upright as always; sideways (OPTIONS > LANDSCAPE) in from the edges (ui/touch/touchLayout.ts).
    const touch = storyTouchLayout(w, h);
    this.controls.setLayout(touch.buttons, touch.view);
    this.notices.layout(w, h);
    // A running mini-game's board, laid out again at once (it is not updated under the pause).
    this.current?.resize?.(w, h, this);
  }

  // ------------------------------------------------------------------ steps (engine/runner)

  /** The running step (null between steps). The scripts read it on the scene (playtest.mjs...). */
  private get current(): Step | null {
    return this.runner.current;
  }

  private next(): void {
    this.runner.next();
  }

  /** Runs `steps` now, then resumes the current step. */
  interrupt(steps: Step[]): void {
    this.runner.interrupt(steps);
  }

  /** Inserts steps to run right after the current one. */
  insert(steps: Step[]): void {
    this.runner.insert(steps);
  }

  // ------------------------------------------------------------------ stage (engine/stage)

  get world(): World | null {
    return this.stage.world;
  }

  get mapKey(): MapKey | null {
    return this.stage.mapKey;
  }

  get actors(): Map<string, Actor> {
    return this.stage.actors;
  }

  /** Builds the isometric stage from a story map. Zampanò wears his dream costume by default. */
  setStage(key: MapKey, opts: StageOptions = {}): World {
    return this.stage.setStage(key, opts);
  }

  /** Grid center of a marker digit, 'S', 'E', or an explicit [x, y]. */
  marker(m: string | Point): Point {
    return this.stage.marker(m);
  }

  /**
   * Reports (console error) a spot a script places a character on or sends one to that lies inside
   * a wall or a solid prop, with less than `room` of free ground around it (`StoryStage.checkSpot`).
   */
  checkSpot(p: Point, what: string, room: number = STORY.SPOT_ROOM): void {
    this.stage.checkSpot(p, what, room);
  }

  /** Adds or reuses a visual threshold at a walk's existing goal; gameplay stays marker-driven. */
  ensureExitLandmark(
    def: { style: ExitLandmarkStyle; orientation?: ExitLandmarkOrientation },
    at: Point,
  ): number {
    return this.stage.ensureExitLandmark(def, at);
  }

  /**
   * Places a character. In the dream the cast wear their armour (`dress`), whatever the script
   * names: `addActor('jack', 'jack', ...)` in 2.3 is Jack in arms.
   */
  addActor(name: string, who: Who, at: string | Point, behavior?: Behavior, face?: Dir8): Actor {
    return this.stage.addActor(name, who, at, behavior, face);
  }

  actor(name: string): Actor {
    return this.stage.actor(name);
  }

  removeActor(name: string): void {
    this.stage.removeActor(name);
  }

  get player() {
    return this.stage.player;
  }

  /**
   * He wears armour (Zampanò's, or the armour of the dog played instead) and has been armed
   * (the `knight` ability, 2.3): the SWORD and the SHIELD are his.
   */
  get knighted(): boolean {
    return this.stage.knighted;
  }

  /** Who the player controls (`?as=`): Zampanò by default. */
  get playAs(): PlayAs {
    return this.stage.playAs;
  }
  set playAs(v: PlayAs) {
    this.stage.playAs = v;
  }

  /** The skin for one of Zampanò's costumes, for whoever is played. */
  costume(key: PlayableCharacterKey): PlayableCharacterKey {
    return this.stage.costume(key);
  }

  /** What a script's character wears in this scene: the cast's armour in the dream (levels 2-7). */
  dress<K extends Who>(who: K): K | CharacterKey {
    return this.stage.dress(who);
  }

  /**
   * The sprite a speaker's portrait shows: in the dream, Zampanò's is the skin he wears on the
   * stage and the cast's is their armour, as their figures are; elsewhere the plain one.
   */
  portraitOf(key: CharacterKey): CharacterKey {
    return this.stage.portraitOf(key);
  }

  // ------------------------------------------------------------------ controls (engine/controls)

  /**
   * Lets the joystick / action button (and RUN, unless walking pace only) drive Zampanò.
   * `own`: the scene has its own action (LOOK, VOW...), first among the action button's modes;
   * `fight`: start on the SWORD (knights) or BARK.
   */
  setControls(on: boolean, action = 'BARK', run = true, opts: { own?: boolean; fight?: boolean; keepMode?: boolean } = {}): void {
    this.controlModes.setControls(on, action, run, opts);
  }

  /** What the last setControls asked for (scripts/playtest.mjs checks it on every frame of a walk). */
  get controlsWanted(): boolean {
    return this.controlModes.controlsWanted;
  }

  /** What the action button can do in this walk, and what it does now (the switcher cycles). */
  get actionModes(): ActionMode[] {
    return this.controlModes.actionModes;
  }
  get actionMode(): ActionMode {
    return this.controlModes.actionMode;
  }

  setActionMode(mode: ActionMode): void {
    this.controlModes.setActionMode(mode);
  }

  /** The switcher (button, Q / Tab, or a gesture): the action button's next mode. */
  cycleActionMode(): void {
    this.controlModes.cycleActionMode();
  }

  /** Pause menu opened: freeze input without forgetting what the step wanted. */
  suspendControls(): void {
    this.controlModes.suspendControls();
  }

  resumeAfterPause(): void {
    this.controlModes.resumeAfterPause();
  }

  requestMenu(): void {
    this.hooks.onMenu(this);
  }

  // ------------------------------------------------------------------ effects & feedback (engine/effects)

  /**
   * Applies campaign effects to this attempt and shows what changed. They are saved with the
   * campaign when the scene is finished (core/flow/storyFlow.ts), never half way through.
   */
  apply(fx: Effects): void {
    this.effects.apply(fx);
  }

  /** The music lowered a moment so one sound is heard cleanly (the One-Dog Band's first BWOOF). */
  hushMusic(seconds: number = STORY.BAND.HUSH_SECONDS): void {
    this.hushT = seconds;
    this.game.audio.setDuck(STORY.BAND.HUSH);
  }

  /**
   * Runs `run` `seconds` from now on the scene's clock, whatever step is playing then (a walk that
   * ends, a card that cuts in): the time the notices keep. Stopped with the scene (the pause, the
   * Book); a restart is a new scene, so nothing carries over.
   */
  later(seconds: number, run: () => void): void {
    this.timers.push({ at: this.time + seconds, run });
  }

  notice(text: string, color: string = C.yellow, delay = 0): void {
    this.notices.push(text, color, this.w, delay);
  }

  /**
   * Upright, below the notices showing (where the next would go; 0 with none, or sideways): what a
   * mini-game's board writes near the top keeps under it (the flying bridge's shout).
   */
  get noticesBottom(): number {
    return this.notices.uprightBottom;
  }

  /** A text popup above a world position (grid). */
  say(text: string, at: Point, color: string = C.white): void {
    this.effects.say(text, at, color, this.headAt(at));
  }

  /**
   * How high the head of whoever stands at `at` is (px over the ground point): an actor there
   * (within half a tile) gives his own (a 120 px man, a rider: his box), anyone else the cast's.
   */
  private headAt(at: Point): number {
    let top = SAY_TOP;
    let best = 0.25;
    for (const a of this.actors.values()) {
      const d2 = (a.gx - at.x) ** 2 + (a.gy - at.y) ** 2;
      if (d2 < best) {
        best = d2;
        top = Math.max(SAY_TOP, -a.cullBox.y);
      }
    }
    return top;
  }

  /** A text popup over a character's head, however tall it is (the Professor): its cull box's top. */
  sayOver(a: Actor, text: string, color: string = C.white): void {
    this.effects.say(text, { x: a.gx, y: a.gy }, color, -a.cullBox.y);
  }

  flash(color = 0xffffff, alpha = 0.9): void {
    this.effects.flash(color, alpha);
  }

  /**
   * 1.1's bucket, 2.1's great helm slipping over his eyes (0 = up, STORY.VISOR.MAX = down to a
   * slit round him). `visorStyle`: what the bands look like (entities/headGear.ts sets it). Kept
   * by the screen overlay, which draws them.
   */
  get visor(): number {
    return this.effects.visor;
  }
  set visor(v: number) {
    this.effects.visor = v;
  }
  get visorStyle(): VisorStyle {
    return this.effects.visorStyle;
  }
  set visorStyle(v: VisorStyle) {
    this.effects.visorStyle = v;
  }
  /** 7.4: smoke (0 = clear, 1 = only a small circle around Zampanò is visible). */
  get fog(): number {
    return this.effects.fog;
  }
  set fog(v: number) {
    this.effects.fog = v;
  }
  /**
   * 6.4: the desert bleaching the drawing (0 = normal colour, 1 = grey; negative = more saturated,
   * 7.1's city). The fx layer keeps its colour.
   */
  set bleach(v: number) {
    this.effects.bleach = v;
  }

  shake(amount: number): void {
    this.effects.shake(amount);
  }

  // ------------------------------------------------------------------ loop

  /** Android Back: the story's pause menu. */
  back(): void {
    this.requestMenu();
  }

  update(dt: number): void {
    this.time += dt;
    // Play time (saved with the campaign at the end of the scene, or kept when it is abandoned).
    this.state.playTime += dt;
    if (this.hushT > 0) {
      this.hushT -= dt;
      if (this.hushT <= 0) this.game.audio.setDuck(1);
    }
    if (this.timers.length) {
      const due = this.timers.filter((t) => t.at <= this.time);
      if (due.length) {
        this.timers = this.timers.filter((t) => t.at > this.time);
        for (const t of due.sort((a, b) => a.at - b.at)) t.run();
      }
    }
    const input = this.game.input;
    if (input.consume('menu') || input.consume('back')) {
      this.hooks.onMenu(this);
      return;
    }
    this.dialogue.cps = STORY.TEXT_CPS[this.game.settings.textSpeed];
    this.world?.beginStep();
    if (this.pilot) {
      this.pilot.beginStep(dt, this);
      this.current?.pilot?.(dt, this, this.pilot);
    }
    const play = this.current?.play;
    if (play === 'walk') this.metrics.walkTime += dt;
    else if (play === 'mini') this.metrics.miniTime += dt;
    if (this.current && this.current.update(dt, this) === 'done') this.next();
    if (this.world) {
      this.world.player.updateMovement(dt, this.world.map);
      for (const a of this.actors.values()) a.step(dt, this.world.map, this.world.player);
      this.world.endStep(dt);
    }
    this.particles.update(dt);
    if (this.world) {
      // Speech stays readable: inside the view's sides and below the HUD (held sideways the
      // HUD's band is short: just under it, or the lines would crowd the middle; and under the
      // notices while they show, or the two would print over each other).
      const v = this.world.camera.viewRect();
      const k = STORY.SAY_INSET;
      const top = isLandscape(this.w, this.h)
        ? Math.max(Math.min(k.TOP, Math.round(this.hud.bottom + 4)), this.notices.clearBelow + k.LANDSCAPE_NOTICE_GAP)
        : k.TOP;
      this.popups.keepIn = { x: v.x + k.SIDE, y: v.y + top, w: v.w - k.SIDE * 2, h: v.h - top };
    } else this.popups.keepIn = null;
    this.popups.update(dt);
    this.dialogue.update(dt);
    this.cards.update(dt);
    this.showcase.update(dt);
    // Sideways, over a mini-game's board the notices keep beside the meters (and wait for room).
    this.notices.board = this.current?.play === 'mini';
    this.notices.update(dt);
    this.screenOverlay.update(dt);
  }

  render(alpha: number, frameDt: number): void {
    this.world?.render(alpha, frameDt);
    this.controls.update(frameDt);
    if (this.world) this.controls.setEnergy(this.player.energy.fraction, this.player.canRun);
    this.hud.update(frameDt, this.state);
    // The visor's bands, the fog and the flash (each redrawn only when it changes or shows).
    this.screenOverlay.draw(this.w, this.h, this.world ? this.player : null);
  }

  /**
   * SKIP SCENE (and the playtest's give-up): the attempt is about to be committed as it stands, so
   * what the running step holds back is applied to it first (a mini-game's result, held while its
   * end shows on the board). The step is stopped later, with the scene.
   */
  settle(): void {
    this.current?.settle?.(this);
  }

  /** Automation (story smoke test): ends the current step at once and starts the next. */
  debugSkip(): void {
    this.runner.debugSkip();
  }

  /** Debug summary for automation. */
  debugState(): Record<string, unknown> {
    const p = this.world?.player;
    return {
      sub: this.sub.id,
      finished: this.runner.finished,
      time: +this.time.toFixed(2),
      metrics: this.metrics,
      step: this.current?.constructor.name ?? null,
      queue: this.runner.queue.length,
      player: p ? { gx: +p.gx.toFixed(2), gy: +p.gy.toFixed(2) } : null,
      meters: { ...this.state.meters },
      band: { found: [...this.state.band.found], radiator: this.state.band.radiator },
      belly: { ...this.state.belly },
      kit: [...this.state.kit.found],
      forage: Forage.peek(this)?.debugState() ?? null,
    };
  }
}
