import type { Game } from '../app/game';
import { nextDifficulty, nextTextSpeed } from '../state/settings';
import type { LevelStats } from '../../systems/greenZone/scoring';
import { ConfirmScene } from '../../ui/screens/confirmScene';
import type { MoreOptions } from '../../ui/screens/optionsScene';
import type { ControlsScope } from '../../ui/screens/controlsScene';
import { StoryFlow } from './storyFlow';
import { BookScene } from '../../ui/screens/story/bookScene';
import { storyOptions } from '../../ui/screens/story/storyOptions';
import { DEV } from '../../config';
import { GlossaryScene } from '../../ui/screens/glossaryScene';
import { CouchScene } from '../../ui/screens/couchScene';
import type { Question } from './confirmOver';
import { WalkFlow, type AskedRow } from './walkFlow';

/** The walk's pause asks before this (confirmOver). */
const SKIP_WALK: Question = { title: 'SKIP SCENE?', text: 'THE WALK ENDS HERE, WITHOUT A SCORE, AND THE STORY GOES ON.' };

/**
 * One game. Title (NEW GAME / CONTINUE / COUCH / OPTIONS / GLOSSARY / QUIT) → the story, whose
 * first scene (1.0) is the Green Zone walk: Briefing → Game ⇄ Pause → Level End (CONTINUE into
 * 1.1) / Game Over; or the pause's SKIP SCENE (a development aid, DEV.SKIP_SCENE) straight into
 * 1.1. The walk and its screens are WalkFlow's (shared with the Green Zone test edition,
 * GreenZoneFlow); this adds the story to them.
 */
export class Flow extends WalkFlow {
  readonly story: StoryFlow;
  /** While the walk is played as the story's 1.0: called when he reaches the exit. */
  private storyDone: (() => void) | null = null;

  constructor(game: Game) {
    super(game);
    this.story = new StoryFlow(
      game,
      () => this.glitch(() => this.toTitle()),
      (level, done) => this.playGreenZone(level, done),
    );
  }

  /** Title card over the (blurred, frozen) Green Zone. */
  toTitle(): void {
    this.storyDone = null;
    this.showTitle(() => ({
      newGame: () => this.newGame(),
      // No saved story yet: CONTINUE starts it from the beginning.
      cont: () => this.toStory(() => (this.story.hasProgress() ? this.story.continueGame() : this.story.newGame())),
      couch: () => {
        this.game.audio.play('click');
        this.game.scenes.push(new CouchScene(this.game, () => this.game.scenes.pop()));
      },
      glossary: () => {
        this.game.audio.play('click');
        this.game.scenes.push(new GlossaryScene(this.game, () => this.game.scenes.pop()));
      },
      continueLabel: this.story.hasProgress() ? (this.story.nextLabel() ?? 'THE STORY IS FINISHED: REPLAY ANY LEVEL') : null,
    }));
  }

  /**
   * Into the story (from the title, or from the walk played as its 1.0) at the glitch's midpoint.
   * The story replaces the whole stack there or at a glitch of its own, the walk's scene with it:
   * the flow lets go of that scene first (releaseWalk).
   */
  private toStory(run: () => void): void {
    this.glitch(() => {
      this.releaseWalk();
      run();
    });
  }

  /** NEW GAME: over a saved story, ask first. */
  private newGame(): void {
    const start = () => this.toStory(() => this.story.newGame());
    if (!this.story.hasProgress()) return start();
    this.overTitle(
      new ConfirmScene(this.game, 'NEW GAME?', 'THE SAVED STORY WILL BE LOST.', {
        yes: start,
        no: () => this.closeOverTitle(),
      }),
    );
  }

  /** OPTIONS adds the story's DIFFICULTY, TEXT speed, LEVELS (REPLAY) and the WONDERS BOOK. */
  protected override moreOptions(): MoreOptions {
    return storyOptions({
      cycleDifficulty: () => this.game.setDifficulty(nextDifficulty(this.game.difficulty)),
      difficulty: () => this.game.difficulty,
      cycleTextSpeed: () => this.game.updateSettings((st) => (st.textSpeed = nextTextSpeed(st.textSpeed))),
      textSpeed: () => this.game.settings.textSpeed.toUpperCase(),
      levels: () => this.toStory(() => this.story.openMenu()),
      book: () => this.game.scenes.push(new BookScene(this.game, this.story.state, () => this.game.scenes.pop())),
    });
  }

  /** The story's 1.0: the Green Zone walk, then `done` (into 1.1). */
  playGreenZone(levelNumber: number, done: () => void): void {
    this.storyDone = done;
    this.playWithBriefing(levelNumber);
  }

  /**
   * SKIP SCENE only when the walk is the story's 1.0 (not `?skip=game`). A development aid the
   * owner removes for the final release: DEV.SKIP_SCENE (config/dev.ts).
   */
  protected override skipScene(): AskedRow | null {
    return DEV.SKIP_SCENE && this.storyDone ? { question: SKIP_WALK, run: () => this.skipWalk() } : null;
  }

  /**
   * SKIP SCENE (a development aid, DEV.SKIP_SCENE): the walk ends as the story's 1.0 the way
   * reaching the exit does (its coins and time go to the story, 1.0 is complete, on into 1.1),
   * without the level end's score and without a record.
   */
  private skipWalk(): void {
    const scene = this.current;
    const done = this.storyDone;
    if (!scene || !done) return;
    this.storyDone = null;
    this.game.audio.stopAllLoops();
    this.story.addWalk(scene.rules.stats.coins, scene.rules.stats.time);
    this.game.audio.play('click');
    this.toStory(done);
  }

  /** At the exit of the story's 1.0, Level End's CONTINUE: the run's coins and time go to the story, on into 1.1. */
  protected override walkSequel(): ((stats: LevelStats) => void) | null {
    const done = this.storyDone;
    if (!done) return null;
    return (st) => {
      this.storyDone = null;
      this.story.addWalk(st.coins, st.time);
      this.toStory(done);
    };
  }

  /** Level End shows the story's coins beside the run's. */
  protected override savedCoins(): number | null {
    return this.story.state.coins;
  }

  /** CONTROLS shows every control: the knight's SWORD and SHIELD and the switcher come with the story. */
  protected override controlsScope(): ControlsScope {
    return 'story';
  }

  /** Called when the app goes to the background: the story's menu, or the walk's pause. */
  override autoPause(): void {
    const s = this.story.active;
    if (s) {
      s.requestMenu();
      return;
    }
    super.autoPause();
  }
}
