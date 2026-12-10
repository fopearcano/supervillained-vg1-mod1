import { BlurFilter } from 'pixi.js';
import type { Game } from '../app/game';
import type { Scene } from '../scene/scene';
import { nextLevel, nextWorldLook } from '../state/settings';
import { saveRecord } from '../state/records';
import { LEVELS, levelByNumber } from '../../content/levels';
import { finalHealth, starBonus, starsFromHealth, timeBonus, type LevelStats } from '../../systems/greenZone/scoring';
import type { LevelDef } from '../../systems/world/level';
import { bindGameAudio } from './greenZone/greenZoneAudio';
import { GameScene } from './greenZone/greenZoneScene';
import { SupervillainedScene } from '../../ui/screens/supervillainedScene';
import { BriefingScene } from '../../ui/screens/briefingScene';
import { GameOverScene } from '../../ui/screens/gameOverScene';
import { GoodbyeScene } from '../../ui/screens/goodbyeScene';
import { LevelEndScene, type LevelResult } from '../../ui/screens/levelEndScene';
import { OptionsScene, type MoreOptions } from '../../ui/screens/optionsScene';
import { ControlsScene, type ControlsScope } from '../../ui/screens/controlsScene';
import { PauseScene } from '../../ui/screens/pauseScene';
import { TitleScene, type TitleRows } from '../../ui/screens/title/titleScene';
import { AUDIO, TITLE } from '../../config';
import { TitleGlitchFilter } from '../render/filters/titleGlitchFilter';
import { openUrl, quitApp } from '../app/native';
import { preloadEnvironmentArt, wantedArtBank, type ArtBank } from '../assets/environment';
import { confirmOver, type Question } from './confirmOver';

/** The walk's pause, its Level End and its Game Over ask before these (confirmOver). */
const RESTART_WALK: Question = { title: 'RESTART?', text: 'THE WALK STARTS OVER. WHAT YOU SCORED IN THIS RUN IS LOST.' };
const QUIT_WALK: Question = { title: 'QUIT TO TITLE?', text: 'THE WALK STOPS HERE. WHAT YOU SCORED IN THIS RUN IS LOST.' };
const RETRY_DONE: Question = { title: 'RETRY?', text: 'THE WALK STARTS OVER. THIS SCORE STAYS IN THE RECORDS; ITS COINS ARE NOT KEPT.' };
const QUIT_DONE: Question = { title: 'QUIT TO TITLE?', text: 'THIS SCORE STAYS IN THE RECORDS; ITS COINS ARE NOT KEPT.' };
/** The same without a story, where no coins are kept anywhere (the test edition). */
const RETRY_DONE_ALONE: Question = { title: 'RETRY?', text: 'THE WALK STARTS OVER. THIS SCORE STAYS IN THE RECORDS.' };
const QUIT_DONE_ALONE: Question = { title: 'QUIT TO TITLE?', text: 'THIS SCORE STAYS IN THE RECORDS.' };
const RETRY_OVER: Question = { title: 'RETRY?', text: 'THE WALK STARTS OVER FROM THE BEGINNING.' };
const QUIT_OVER: Question = { title: 'QUIT TO TITLE?', text: 'THE WALK STARTS OVER NEXT TIME.' };

/** A pause menu row that asks first (SKIP SCENE): what it asks, and what YES does. */
export interface AskedRow {
  question: Question;
  run: () => void;
}

/**
 * The Green Zone walk and the screens around it, shared by the full game (Flow, which adds the
 * story) and the Green Zone test edition (GreenZoneFlow, the walk alone): the title over the
 * frozen park, OPTIONS, QUIT, Briefing → Game ⇄ Pause → Level End / Game Over, the glitch
 * transitions, Android Back and the pause when the app goes to the background.
 * The walk's game scene stays at the bottom of the stack; the others are overlays on top of it.
 * What the story adds comes through the protected hooks below (none of them does anything here).
 */
export abstract class WalkFlow {
  /**
   * The walk's scene (the title's frozen park too); null once the story has taken over through the
   * flow's own menus (releaseWalk). Automation that opens the story straight from the title
   * (`__sv.flow.story.newGame()` and the like) leaves the destroyed park named, as before: every
   * use is guarded.
   */
  private gameScene: GameScene | null = null;
  private level: LevelDef = LEVELS[0]!;
  /** The title's blur: one for every title's backdrop, kept as long as the flow (never destroyed). */
  private readonly blur = new BlurFilter({ strength: 3, quality: 2, resolution: 1 });

  constructor(protected readonly game: Game) {
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) this.autoPause();
    });
    window.addEventListener('blur', () => this.autoPause());
  }

  get current(): GameScene | null {
    return this.gameScene;
  }

  /**
   * The story takes over (Flow, at a glitch's midpoint): it replaces the whole stack, the walk's
   * scene with it, so the flow lets go of that scene first (the walk's uses of it are guarded).
   */
  protected releaseWalk(): void {
    this.gameScene = null;
  }

  /** The title card over the (blurred, frozen) Green Zone. */
  abstract toTitle(): void;

  /**
   * Hook: where the walk goes on from its Level End (the story's CONTINUE into 1.1), given the
   * run's stats; null: Level End offers RETRY and TITLE only.
   */
  protected walkSequel(): ((stats: LevelStats) => void) | null {
    return null;
  }

  /**
   * Hook: the coins saved before this run (the story's), shown at Level End beside the run's;
   * null: nothing keeps coins (no total at Level End, and its questions do not mention them).
   */
  protected savedCoins(): number | null {
    return null;
  }

  /** Hook: SKIP SCENE in the walk's pause (the story's 1.0 only); null: no row. */
  protected skipScene(): AskedRow | null {
    return null;
  }

  /** Hook: the rows OPTIONS adds for the story (TEXT, LEVELS, WONDERS BOOK); none here. */
  protected moreOptions(): MoreOptions {
    return {};
  }

  /** Hook: which controls CONTROLS shows: the walk's alone here (no knight, no switcher); the story's all. */
  protected controlsScope(): ControlsScope {
    return 'walk';
  }

  /** CONTROLS (from OPTIONS or the walk's pause); BACK comes back to the screen it opened over. */
  private openControls(): void {
    this.game.scenes.push(new ControlsScene(this.game, () => this.game.scenes.pop(), this.controlsScope()));
  }

  /**
   * The title over the frozen, blurred, glitching park: the rows `rows` gives (called once the
   * backdrop is built), with OPTIONS, QUIT and the publisher's link that every title has.
   */
  protected showTitle(rows: () => TitleRows): void {
    this.level = LEVELS[0]!;
    const scene = this.newGameScene();
    scene.active = false;
    const glitch = new TitleGlitchFilter();
    scene.worldRoot.filters = [this.blur, glitch];
    // The glitch is this backdrop's alone: destroyed with the park (PIXI leaves a container's
    // filters alone), whoever replaces the stack, after the TitleScene that animates it. The blur stays.
    scene.worldRoot.once('destroyed', () => glitch.destroy());
    scene.hud.root.visible = false;
    this.game.scenes.replaceAll(scene);
    scene.setControlsEnabled(false);
    scene.controls.root.visible = false;
    // Intro music on the title screen (in a browser it starts with the first tap: autoplay rules).
    this.game.audio.playTrack('intro');
    this.game.scenes.push(
      new TitleScene(this.game, {
        ...rows(),
        options: () => this.openOptions(),
        quit: () => this.quit(),
        publisher: () => {
          this.game.audio.play('click');
          openUrl(TITLE.PUBLISHER_URL);
        },
        glitch,
      }),
    );
    this.glitch(null, 0.7, 1);
  }

  /** Opens a menu over the title, hiding the title's own buttons underneath. */
  protected overTitle(scene: Scene): void {
    const title = this.game.scenes.top;
    if (title instanceof TitleScene) title.root.visible = false;
    this.game.scenes.push(scene);
  }

  /** Closes the menu opened over the title. */
  protected closeOverTitle(): void {
    this.game.scenes.pop();
    const top = this.game.scenes.top;
    if (top instanceof TitleScene) top.root.visible = true;
  }

  private openOptions(): void {
    const s = this.game.settings;
    // The title's Green Zone backdrop is drawn in the art bank of its time: when ART changes, the
    // title is built again on the way out, once the other bank is decoded.
    const artAtOpen = wantedArtBank();
    let leaving = false;
    const options: OptionsScene = new OptionsScene(this.game, {
      toggleSound: () => this.toggleSound(),
      muted: () => s.muted,
      cycleMusic: () => this.cycleMusic(),
      music: () => s.music,
      cycleSounds: () => this.cycleSounds(),
      sounds: () => s.sounds,
      ...this.moreOptions(),
      controls: () => this.openControls(),
      newArt: () => wantedArtBank() === 'new',
      toggleArt: () => {
        if (!leaving) this.toggleArt();
      },
      worldLook: () => this.game.worldLook,
      cycleWorld: () => this.cycleWorld(),
      landscape: () => s.landscape,
      toggleLandscape: () => {
        this.game.updateSettings((st) => (st.landscape = !st.landscape));
        this.game.audio.play('click');
      },
      back: () => {
        if (wantedArtBank() === artAtOpen) return this.closeOverTitle();
        if (leaving) return;
        leaving = true;
        void preloadEnvironmentArt(wantedArtBank()).then(() => {
          if (this.game.scenes.top === options) this.glitch(() => this.toTitle());
        });
      },
    });
    this.overTitle(options);
  }

  /**
   * OPTIONS > ART (a temporary testing option): the other environment art bank than the one shown
   * (`?art=` included), saved, and decoded now; every stage built from then on is drawn in it.
   */
  private toggleArt(): void {
    const next: ArtBank = wantedArtBank() === 'new' ? 'current' : 'new';
    this.game.updateSettings((st) => (st.newArt = next === 'new'));
    void preloadEnvironmentArt(next);
    this.game.audio.play('click');
  }

  /**
   * OPTIONS > WORLD (a trial): the next look (FLAT, CURVED, GLOBE), saved. The stages read it at
   * every frame (the title's park behind OPTIONS too), so nothing is built again.
   */
  private cycleWorld(): void {
    this.game.setWorldLook(nextWorldLook(this.game.worldLook));
    this.game.audio.play('click');
  }

  /** QUIT: closes the app on Android; a browser tab or an iOS app cannot close itself, so it says goodbye. */
  private quit(): void {
    this.game.audio.play('click');
    if (quitApp()) return;
    this.overTitle(new GoodbyeScene(this.game, () => this.closeOverTitle()));
  }

  /** The walk with its briefing first (the rules, over the frozen park, on the intro music). */
  protected playWithBriefing(levelNumber: number): void {
    this.level = levelByNumber(levelNumber) ?? LEVELS[0]!;
    const scene = this.newGameScene();
    scene.active = false;
    this.game.scenes.replaceAll(scene);
    scene.setControlsEnabled(false);
    // Reading the rules: intro music. The Green Zone music starts with the walk (startPlaying).
    this.game.audio.playTrack('intro');
    this.game.scenes.push(new BriefingScene(this.game, () => this.startPlaying()));
  }

  startPlaying(): void {
    const scene = this.gameScene;
    if (!scene) return;
    this.popOverlays();
    scene.worldRoot.filters = [];
    scene.hud.root.visible = true;
    scene.active = true;
    scene.controls.root.visible = true;
    scene.setControlsEnabled(true);
    this.game.audio.playTrack('greenzone');
  }

  /** Glitch transition with its sound. */
  glitch(mid: (() => void) | null, duration?: number, flash?: number): void {
    this.game.audio.play('glitch');
    this.game.transition.play(mid, duration, flash);
  }

  /** Straight into the walk (Retry / Restart; `?skip=game` for tests, outside the story). */
  play(levelNumber = this.level.number): void {
    this.level = levelByNumber(levelNumber) ?? LEVELS[0]!;
    const scene = this.newGameScene();
    this.game.scenes.replaceAll(scene);
    this.startPlaying();
  }

  restart(): void {
    this.game.audio.play('click');
    this.glitch(() => this.play(this.level.number));
  }

  quitToTitle(): void {
    this.game.audio.play('click');
    this.glitch(() => this.toTitle());
  }

  pause(): void {
    const scene = this.gameScene;
    if (!scene || this.game.scenes.top !== scene || !scene.active || scene.rules.state !== 'playing') return;
    scene.setControlsEnabled(false);
    this.game.input.joystick.active = false;
    this.game.audio.play('click');
    this.game.audio.setDuck(0.4);
    this.game.audio.stopLoop('siren');
    // RESTART, SKIP SCENE and QUIT TO TITLE ask first (NO selected); Back and Escape say no.
    const skip = this.skipScene();
    const pause: PauseScene = new PauseScene(this.game, {
      resume: () => this.resume(),
      restart: () => confirmOver(this.game, pause, RESTART_WALK, () => this.restart()),
      skip: skip ? () => confirmOver(this.game, pause, skip.question, skip.run) : undefined,
      // The CONTROLS screen of OPTIONS and the story's pause; BACK comes back to this pause.
      controls: () => this.openControls(),
      quit: () => confirmOver(this.game, pause, QUIT_WALK, () => this.quitToTitle()),
      toggleSound: () => this.toggleSound(),
      muted: () => this.game.settings.muted,
      music: () => this.game.settings.music,
      cycleMusic: () => this.cycleMusic(),
      sounds: () => this.game.settings.sounds,
      cycleSounds: () => this.cycleSounds(),
    });
    this.game.scenes.push(pause);
  }

  /** SOUND: ON / OFF (OPTIONS and the walk's pause menu). */
  private toggleSound(): void {
    this.game.updateSettings((s) => (s.muted = !s.muted));
  }

  /** MUSIC: the next level. No click: the music itself is heard at the new level. */
  private cycleMusic(): void {
    this.game.updateSettings((s) => (s.music = nextLevel(s.music)));
  }

  /** SOUNDS: the next level, with a click at the new level to hear it. */
  private cycleSounds(): void {
    this.game.updateSettings((s) => (s.sounds = nextLevel(s.sounds)));
    this.game.audio.play('click', { delay: AUDIO.LEVEL_CLICK_DELAY });
  }

  resume(): void {
    const scene = this.gameScene;
    if (!scene) return;
    this.popOverlays();
    scene.setControlsEnabled(true);
    this.game.audio.play('click');
    const attack = scene.threats.director.state === 'attack';
    this.game.audio.setDuck(attack ? 0.45 : 1);
    if (attack) this.game.audio.loop('siren', { volume: AUDIO.SIREN_VOLUME });
  }

  /**
   * Android Back button: the scene on top decides (`Scene.back`: pause or resume the walk and the
   * story, close menus and cards, QUIT on the title); scenes without it ignore Back. Ignored
   * while a transition is changing the scene.
   */
  back(): void {
    if (this.game.transition.swapping) return;
    this.game.scenes.top?.back?.();
  }

  /** Called when the app goes to the background. */
  autoPause(): void {
    this.pause();
  }

  private levelComplete(scene: GameScene): void {
    const st = scene.rules.stats;
    const health = finalHealth(scene.map.health(), st.pees, st.poops);
    const stars = starsFromHealth(health);
    const tb = timeBonus(st.time, this.level.parTime);
    const sb = starBonus(stars);
    const total = st.score + tb + sb;
    const newBest = saveRecord(this.level.id, { score: total, stars, time: st.time });
    const next = this.walkSequel();
    const saved = this.savedCoins();
    const result: LevelResult = {
      stats: st,
      health,
      stars,
      timeBonus: tb,
      starBonus: sb,
      total,
      newBest,
      coinsTotal: saved === null ? null : saved + st.coins,
      hasNext: !!next,
      nextLabel: 'CONTINUE',
    };
    scene.setControlsEnabled(false);
    // Reading the score: intro music.
    this.game.audio.playTrack('intro');
    // RETRY and TITLE ask first (NO selected): the run's coins go to the story only by CONTINUE.
    const [retryAsk, quitAsk] = saved === null ? [RETRY_DONE_ALONE, QUIT_DONE_ALONE] : [RETRY_DONE, QUIT_DONE];
    const end: LevelEndScene = new LevelEndScene(this.game, this.level, result, {
      next: () => next?.(st),
      retry: () => confirmOver(this.game, end, retryAsk, () => this.restart()),
      quit: () => confirmOver(this.game, end, quitAsk, () => this.quitToTitle()),
    });
    end.onStar = (k) => this.game.audio.play('star', { rate: 1 + k * 0.12 });
    // "You've been supervillained" snaps in first, then the score.
    const sv = new SupervillainedScene(this.game, () => {
      this.game.scenes.remove(sv);
      this.game.scenes.push(end);
    });
    this.game.scenes.push(sv);
  }

  private gameOver(scene: GameScene): void {
    scene.setControlsEnabled(false);
    // RETRY and QUIT TO TITLE ask first (NO selected); Back and Escape say no.
    const over: GameOverScene = new GameOverScene(this.game, scene.rules.stats, {
      retry: () => confirmOver(this.game, over, RETRY_OVER, () => this.restart()),
      quit: () => confirmOver(this.game, over, QUIT_OVER, () => this.quitToTitle()),
    });
    this.game.scenes.push(over);
  }

  private newGameScene(): GameScene {
    // A new run (title, retry, restart) never inherits the previous run's siren.
    this.game.audio.stopAllLoops();
    const scene = new GameScene(this.game, this.level);
    bindGameAudio(scene.events, this.game.audio);
    scene.hooks = {
      onMenu: () => this.pause(),
      onComplete: (s) => this.levelComplete(s),
      onGameOver: (s) => this.gameOver(s),
    };
    this.gameScene = scene;
    return scene;
  }

  private popOverlays(): void {
    while (this.game.scenes.top && this.game.scenes.top !== this.gameScene) this.game.scenes.pop();
  }
}
