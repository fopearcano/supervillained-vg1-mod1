import { BlurFilter } from 'pixi.js';
import type { Game } from '../app/game';
import type { Scene } from '../scene/scene';
import { nextLevel, nextTextSpeed } from '../state/settings';
import { saveRecord } from '../state/records';
import { LEVELS, levelByNumber } from '../../content/levels';
import { finalHealth, starBonus, starsFromHealth, timeBonus } from '../../systems/greenZone/scoring';
import type { LevelDef } from '../../systems/world/level';
import { bindGameAudio } from './greenZone/greenZoneAudio';
import { GameScene } from './greenZone/greenZoneScene';
import { SupervillainedScene } from '../../ui/screens/supervillainedScene';
import { BriefingScene } from '../../ui/screens/briefingScene';
import { ConfirmScene } from '../../ui/screens/confirmScene';
import { GameOverScene } from '../../ui/screens/gameOverScene';
import { GoodbyeScene } from '../../ui/screens/goodbyeScene';
import { LevelEndScene, type LevelResult } from '../../ui/screens/levelEndScene';
import { OptionsScene } from '../../ui/screens/optionsScene';
import { ControlsScene } from '../../ui/screens/controlsScene';
import { PauseScene } from '../../ui/screens/pauseScene';
import { TitleScene } from '../../ui/screens/title/titleScene';
import { StoryFlow } from './storyFlow';
import { BookScene } from '../../ui/screens/story/bookScene';
import { AUDIO, DEV, TITLE } from '../../config';
import { TitleGlitchFilter } from '../render/filters/titleGlitchFilter';
import { openUrl, quitApp } from '../app/native';
import { GlossaryScene } from '../../ui/screens/glossaryScene';
import { CouchScene } from '../../ui/screens/couchScene';
import { preloadEnvironmentArt, wantedArtBank, type ArtBank } from '../assets/environment';
import { confirmOver, type Question } from './confirmOver';

/** The walk's pause, its Level End and its Game Over ask before these (confirmOver). */
const RESTART_WALK: Question = { title: 'RESTART?', text: 'THE WALK STARTS OVER. WHAT YOU SCORED IN THIS RUN IS LOST.' };
const SKIP_WALK: Question = { title: 'SKIP SCENE?', text: 'THE WALK ENDS HERE, WITHOUT A SCORE, AND THE STORY GOES ON.' };
const QUIT_WALK: Question = { title: 'QUIT TO TITLE?', text: 'THE WALK STOPS HERE. WHAT YOU SCORED IN THIS RUN IS LOST.' };
const RETRY_DONE: Question = { title: 'RETRY?', text: 'THE WALK STARTS OVER. THIS SCORE STAYS IN THE RECORDS; ITS COINS ARE NOT KEPT.' };
const QUIT_DONE: Question = { title: 'QUIT TO TITLE?', text: 'THIS SCORE STAYS IN THE RECORDS; ITS COINS ARE NOT KEPT.' };
const RETRY_OVER: Question = { title: 'RETRY?', text: 'THE WALK STARTS OVER FROM THE BEGINNING.' };
const QUIT_OVER: Question = { title: 'QUIT TO TITLE?', text: 'THE WALK STARTS OVER NEXT TIME.' };

/**
 * One game. Title (NEW GAME / CONTINUE / OPTIONS / QUIT) → the story, whose first scene (1.0) is
 * the Green Zone walk: Briefing → Game ⇄ Pause → Level End (CONTINUE into 1.1) / Game Over; or
 * the pause's SKIP SCENE (a development aid, DEV.SKIP_SCENE) straight into 1.1.
 * The walk's game scene stays at the bottom of the stack; the others are overlays on top of it.
 */
export class Flow {
  private gameScene: GameScene | null = null;
  private level: LevelDef = LEVELS[0]!;
  private readonly blur = new BlurFilter({ strength: 3, quality: 2, resolution: 1 });
  readonly story: StoryFlow;
  /** While the walk is played as the story's 1.0: called when he reaches the exit. */
  private storyDone: (() => void) | null = null;

  constructor(private readonly game: Game) {
    this.story = new StoryFlow(
      game,
      () => this.glitch(() => this.toTitle()),
      (level, done) => this.playGreenZone(level, done),
    );
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) this.autoPause();
    });
    window.addEventListener('blur', () => this.autoPause());
  }

  get current(): GameScene | null {
    return this.gameScene;
  }

  /** Title card over the (blurred, frozen) Green Zone. */
  toTitle(): void {
    this.storyDone = null;
    this.level = LEVELS[0]!;
    const scene = this.newGameScene();
    scene.active = false;
    const glitch = new TitleGlitchFilter();
    scene.worldRoot.filters = [this.blur, glitch];
    scene.hud.root.visible = false;
    this.game.scenes.replaceAll(scene);
    scene.setControlsEnabled(false);
    scene.controls.root.visible = false;
    // Intro music on the title screen (in a browser it starts with the first tap: autoplay rules).
    this.game.audio.playTrack('intro');
    this.game.scenes.push(
      new TitleScene(this.game, {
        newGame: () => this.newGame(),
        // No saved story yet: CONTINUE starts it from the beginning.
        cont: () => this.glitch(() => (this.story.hasProgress() ? this.story.continueGame() : this.story.newGame())),
        options: () => this.openOptions(),
        couch: () => {
          this.game.audio.play('click');
          this.game.scenes.push(new CouchScene(this.game, () => this.game.scenes.pop()));
        },
        glossary: () => {
          this.game.audio.play('click');
          this.game.scenes.push(new GlossaryScene(this.game, () => this.game.scenes.pop()));
        },
        quit: () => this.quit(),
        publisher: () => {
          this.game.audio.play('click');
          openUrl(TITLE.PUBLISHER_URL);
        },
        continueLabel: this.story.hasProgress() ? (this.story.nextLabel() ?? 'THE STORY IS FINISHED: REPLAY ANY LEVEL') : null,
        glitch,
      }),
    );
    this.glitch(null, 0.7, 1);
  }

  /** Opens a menu over the title, hiding the title's own buttons underneath. */
  private overTitle(scene: Scene): void {
    const title = this.game.scenes.top;
    if (title instanceof TitleScene) title.root.visible = false;
    this.game.scenes.push(scene);
  }

  /** Closes the menu opened over the title. */
  private closeOverTitle(): void {
    this.game.scenes.pop();
    const top = this.game.scenes.top;
    if (top instanceof TitleScene) top.root.visible = true;
  }

  /** NEW GAME: over a saved story, ask first. */
  private newGame(): void {
    const start = () => this.glitch(() => this.story.newGame());
    if (!this.story.hasProgress()) return start();
    this.overTitle(
      new ConfirmScene(this.game, 'NEW GAME?', 'THE SAVED STORY WILL BE LOST.', {
        yes: start,
        no: () => this.closeOverTitle(),
      }),
    );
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
      cycleTextSpeed: () => this.game.updateSettings((st) => (st.textSpeed = nextTextSpeed(st.textSpeed))),
      textSpeed: () => s.textSpeed.toUpperCase(),
      controls: () => this.game.scenes.push(new ControlsScene(this.game, () => this.game.scenes.pop())),
      levels: () => this.glitch(() => this.story.openMenu()),
      book: () => this.game.scenes.push(new BookScene(this.game, this.story.state, () => this.game.scenes.pop())),
      newArt: () => wantedArtBank() === 'new',
      toggleArt: () => {
        if (!leaving) this.toggleArt();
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

  /** QUIT: closes the app on Android; a browser tab or an iOS app cannot close itself, so it says goodbye. */
  private quit(): void {
    this.game.audio.play('click');
    if (quitApp()) return;
    this.overTitle(new GoodbyeScene(this.game, () => this.closeOverTitle()));
  }

  /** The story's 1.0: the Green Zone walk, then `done` (into 1.1). */
  playGreenZone(levelNumber: number, done: () => void): void {
    this.level = levelByNumber(levelNumber) ?? LEVELS[0]!;
    const scene = this.newGameScene();
    this.storyDone = done;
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
    const done = this.storyDone;
    const scene = this.newGameScene();
    this.storyDone = done;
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
    const pause: PauseScene = new PauseScene(this.game, {
      resume: () => this.resume(),
      restart: () => confirmOver(this.game, pause, RESTART_WALK, () => this.restart()),
      // SKIP SCENE only when the walk is the story's 1.0 (not `?skip=game`). A development aid
      // the owner removes for the final release: DEV.SKIP_SCENE (config/dev.ts).
      skip: DEV.SKIP_SCENE && this.storyDone ? () => confirmOver(this.game, pause, SKIP_WALK, () => this.skipWalk()) : undefined,
      // The CONTROLS screen of OPTIONS and the story's pause; BACK comes back to this pause.
      controls: () => this.game.scenes.push(new ControlsScene(this.game, () => this.game.scenes.pop())),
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

  /**
   * SKIP SCENE (a development aid, DEV.SKIP_SCENE): the walk ends as the story's 1.0 the way
   * reaching the exit does (its coins and time go to the story, 1.0 is complete, on into 1.1),
   * without the level end's score and without a record.
   */
  private skipWalk(): void {
    const scene = this.gameScene;
    const done = this.storyDone;
    if (!scene || !done) return;
    this.storyDone = null;
    this.game.audio.stopAllLoops();
    this.story.addWalk(scene.rules.stats.coins, scene.rules.stats.time);
    this.game.audio.play('click');
    this.glitch(() => done());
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
    const s = this.story.active;
    if (s) {
      s.requestMenu();
      return;
    }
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
    const done = this.storyDone;
    const result: LevelResult = {
      stats: st,
      health,
      stars,
      timeBonus: tb,
      starBonus: sb,
      total,
      newBest,
      coinsTotal: this.story.state.coins + st.coins,
      hasNext: !!done,
      nextLabel: 'CONTINUE',
    };
    scene.setControlsEnabled(false);
    // Reading the score: intro music.
    this.game.audio.playTrack('intro');
    // RETRY and TITLE ask first (NO selected): the run's coins go to the story only by CONTINUE.
    const end: LevelEndScene = new LevelEndScene(this.game, this.level, result, {
      next: () => {
        this.storyDone = null;
        this.story.addWalk(st.coins, st.time);
        this.glitch(() => done?.());
      },
      retry: () => confirmOver(this.game, end, RETRY_DONE, () => this.restart()),
      quit: () => confirmOver(this.game, end, QUIT_DONE, () => this.quitToTitle()),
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
