import { CHAPTERS } from '../../content/campaign/chapters';
import { applyEffects, ending, isComplete, markComplete } from '../../systems/campaign/rules';
import { beginAttempt, keepAttemptTime, loadCampaign, resetCampaign, saveCampaign } from '../state/campaignSave';
import { endingNotes } from '../../content/campaign/endings';
import { type CampaignState } from '../../systems/campaign/model';
import { nextUnfinished } from '../../systems/campaign/progression';
import { mergeBand } from '../../systems/campaign/band';
import { BAND_SOUNDS } from '../audio/bandSounds';
import type { ChapterDef, SubLevelDef } from '../../content/campaign/types';
import type { PlayAs } from '../assets/manifest';
import type { Game } from '../app/game';
import { nextTextSpeed } from '../state/settings';
import { C } from '../../ui/widgets/retro';
import { BookScene } from '../../ui/screens/story/bookScene';
import { StoryCardScene } from '../../ui/screens/story/storyCardScene';
import { StoryChapterScene } from '../../ui/screens/story/storyChapterScene';
import { StoryMenuScene } from '../../ui/screens/story/storyMenuScene';
import { StoryPauseScene } from '../../ui/screens/story/storyPauseScene';
import { Autopilot, type PilotPolicy } from '../../story/pilot/autopilot';
import { StoryScene } from '../../story/engine/storyScene';
import { withNames } from '../../story/names';
import { SupervillainedScene } from '../../ui/screens/supervillainedScene';
import { ControlsScene } from '../../ui/screens/controlsScene';
import { DEV } from '../../config';
import { STORY_MUSIC_FILES } from '../audio/storyMusic';
import { confirmOver, type Question } from './confirmOver';

/** The story's pause asks before these (confirmOver). */
const RESTART_SCENE: Question = { title: 'RESTART SCENE?', text: 'THE SCENE STARTS OVER. WHAT YOU DID IN IT IS LOST.' };
const SKIP_SCENE: Question = { title: 'SKIP SCENE?', text: 'THE SCENE COUNTS AS PLAYED, WITH WHAT YOU DID IN IT SO FAR.' };
const QUIT_SCENE: Question = { title: 'QUIT TO TITLE?', text: 'WHAT YOU DID IN THIS SCENE IS LOST. THE STORY BEFORE IT IS SAVED.' };

/**
 * Story flow: menu → level card → sub-level card → sub-level → … → the Professor's aside →
 * next level → … → the ending. Progress is saved after every sub-level.
 *
 * Every attempt at a sub-level plays on a copy of the campaign (`beginAttempt`): the copy becomes
 * the campaign when the scene is finished or skipped; RESTART SCENE and QUIT TO TITLE drop it
 * (only the time played is kept), so a scene's choices and meters never count twice. Replays of
 * finished scenes are attempts that are never committed.
 */
export interface PlaytestEntry {
  id: string;
  time: number;
  metrics: StoryScene['metrics'] | null;
  meters: CampaignState['meters'];
  skipped?: boolean;
  ending?: string;
  /** The Green Zone walk: not played by the autopilot (the screenshot scenarios cover it). */
  greenZone?: boolean;
}

export class StoryFlow {
  state: CampaignState = loadCampaign();
  /** Automated playtest: when set, every sub-level is played by an Autopilot and they chain without cards. */
  autopilot: PilotPolicy | null = null;
  /** Who the player controls in the story scenes (`?as=sbrimbrulon|bagnaskiz`; Zampanò otherwise). */
  playAs: PlayAs = 'zampano';
  /** One entry per finished sub-level while the autopilot is on. */
  readonly log: PlaytestEntry[] = [];
  /** Replaying a finished sub-level: it plays on a copy of the campaign and nothing is saved. */
  private replaying = false;

  constructor(
    private readonly game: Game,
    private readonly backToTitle: () => void,
    /** Plays the Green Zone walk (1.0) and calls `done` when he reaches the exit. */
    private readonly playGreenZone: (level: number, done: () => void) => void,
  ) {
    // The story's own music (levels 2 to 8): only a build with the story ships these files.
    game.audio.addMusic(STORY_MUSIC_FILES);
    // The One-Dog Band's sounds (the story's alone, like its music).
    game.audio.addSounds(BAND_SOUNDS);
  }

  /** A saved story to continue (at least one sub-level finished). */
  hasProgress(): boolean {
    return loadCampaign().completed.length > 0;
  }

  /** Where Continue goes ("LEVEL 3: 3.2 THE PRICE OF PASSAGE"), or null when all is done. */
  nextLabel(): string | null {
    const st = loadCampaign();
    for (const ch of CHAPTERS) for (const sub of ch.subLevels) if (!isComplete(st, sub.id)) return `LEVEL ${ch.number}: ${sub.id} ${sub.title.toUpperCase()}`;
    return null;
  }

  /** New game: a fresh campaign from the Green Zone walk. */
  newGame(): void {
    this.replaying = false;
    this.state = resetCampaign();
    const ch = CHAPTERS[0]!;
    this.showSub(ch, ch.subLevels[0]!, true);
  }

  /** Continue: the next unfinished sub-level (the level select once everything is done). */
  continueGame(): void {
    this.replaying = false;
    this.state = loadCampaign();
    if (this.showNotice(() => this.continueGame())) return;
    if (this.nextLabel() === null) return this.openMenu();
    this.continueStory();
  }

  /**
   * A save from before a rewrite (core/state/campaignSave.ts: migrateV1, the Fourth Crusade dream;
   * migrateV2, Level 1): one card says what was kept, then the notice is cleared for good and `next`
   * runs. False when there is none.
   */
  private showNotice(next: () => void): boolean {
    const notice = this.state.notice;
    if (!notice) return false;
    this.state.notice = null;
    saveCampaign(this.state);
    this.game.audio.playTrack('intro');
    const text =
      notice === 'dream-rewritten'
        ? {
            title: 'THE DREAM HAS BEEN REWRITTEN',
            body: 'ZAMPANO NOW DREAMS ONE STORY: THE FOURTH CRUSADE, FROM VENICE TO CONSTANTINOPLE, AS A SMALL KNIGHT SEES IT. YOUR WALK IN THE GREEN ZONE AND THE BOWL (1.3) ARE KEPT, WITH YOUR COINS AND PLAY TIME; THE REST OF LEVEL 1 IS NEW. THE STORY STARTS AGAIN FROM 1.1, WITH FRESH METERS, BOOK AND COSTUMES.',
          }
        : {
            title: 'LEVEL 1 HAS BEEN REWRITTEN',
            body: "THREE SCENES OF LEVEL 1 ARE NEW: THE KNIGHT'S LESSONS UNDER THE DESK (1.2), SANTINA'S BALL (1.4) AND HIS OWN BED (1.5). PLAY THEM FIRST; EVERYTHING ELSE YOU PLAYED IS KEPT. COMMOZIONE IS NOW SENTIMENT, SUPERVILLAIN IS SUPERVILLAINED, AND THE MERAVIGLIA BOOK IS THE WONDERS BOOK.",
          };
    this.game.scenes.replaceAll(
      new StoryCardScene(
        this.game,
        0x0a0a14,
        [
          { text: text.title, color: C.yellow, scale: 1, gap: 14 },
          { text: text.body, color: C.white, align: 'justify', gap: 12 },
          { text: 'YOUR OLD SAVE IS KEPT ASIDE, UNTOUCHED.', color: '#9aa4c0' },
        ],
        () => this.glitch(next),
      ),
    );
    return true;
  }

  /** The Green Zone walk (1.0) is over: its coins go to the story's purse, its time to the play time. */
  addWalk(coins: number, seconds: number): void {
    if (this.replaying) return;
    if (coins) applyEffects(this.state, { coins });
    this.state.playTime += Math.max(0, seconds);
    saveCampaign(this.state);
  }

  get active(): StoryScene | null {
    const top = this.game.scenes.top;
    return top instanceof StoryScene ? top : null;
  }

  private glitch(mid: () => void): void {
    this.game.audio.play('glitch');
    this.game.transition.play(mid, 0.5, 0.6);
  }

  openMenu(): void {
    this.replaying = false;
    this.state = loadCampaign();
    if (this.showNotice(() => this.openMenu())) return;
    this.game.audio.playTrack('intro');
    this.game.scenes.replaceAll(
      new StoryMenuScene(this.game, this.state, CHAPTERS, {
        play: (ch) => this.glitch(() => this.openChapter(ch)),
        cont: () => this.glitch(() => this.continueStory()),
        book: () => this.openBook(),
        back: () => this.backToTitle(),
        unlocked: (ch) => this.unlocked(ch),
      }),
    );
  }

  /** Level 1 is always open; a later level opens when the previous one is complete. */
  unlocked(ch: ChapterDef): boolean {
    if (ch.number === 1) return true;
    const prev = CHAPTERS.find((c) => c.number === ch.number - 1);
    return !!prev && prev.subLevels.every((s) => isComplete(this.state, s.id));
  }

  private continueStory(): void {
    for (const ch of CHAPTERS) {
      for (const sub of ch.subLevels) {
        if (!isComplete(this.state, sub.id)) return this.showSub(ch, sub, ch.subLevels[0] === sub);
      }
    }
    this.showEnding();
  }

  /** The level's sub-level list (replays and the next scene). */
  private openChapter(ch: ChapterDef): void {
    this.replaying = false;
    // The menu's music, not ducked (coming back from a replay: its level's music, maybe paused).
    this.game.audio.playTrack('intro');
    this.game.scenes.replaceAll(
      new StoryChapterScene(this.game, this.state, ch, {
        play: (sub) =>
          this.glitch(() => {
            this.replaying = isComplete(this.state, sub.id);
            this.showSub(ch, sub, !this.replaying && ch.subLevels[0] === sub);
          }),
        back: () => this.glitch(() => this.openMenu()),
      }),
    );
  }

  private showSub(ch: ChapterDef, sub: SubLevelDef, withChapterCard: boolean): void {
    if (this.autopilot) return this.startSub(ch, sub);
    // Intro music while the player reads the cards; the level's own music plays in the scene.
    this.game.audio.playTrack('intro');
    const start = () => this.glitch(() => this.startSub(ch, sub));
    const replayNote = this.replaying ? [{ text: 'REPLAY: THE CAMPAIGN WILL NOT CHANGE', color: C.cyan }] : [];
    // The Green Zone walk (1.0): one page, the level and what the walk is.
    if (sub.greenZone) {
      this.game.scenes.replaceAll(
        new StoryCardScene(
          this.game,
          0x140a24,
          [
            { text: `LEVEL ${ch.number}`, color: C.hotPink, scale: 3, gap: 6 },
            { text: ch.title, color: C.green, scale: 2, gap: 16 },
            { text: withNames(sub.happens, C.white), color: C.white, gap: 12 },
            ...replayNote,
          ],
          start,
        ),
      );
      return;
    }
    const subCard = () =>
      this.game.scenes.replaceAll(
        new StoryCardScene(
          this.game,
          0x0a0a14,
          [
            { text: `LEVEL ${ch.number}`, color: '#9aa4c0' },
            { text: `${sub.id} ${sub.title.toUpperCase()}`, color: C.yellow, scale: 1, gap: 14 },
            { text: withNames(sub.happens, C.white), color: C.white, gap: 14 },
            ...replayNote,
          ],
          start,
        ),
      );
    if (!withChapterCard) return subCard();
    // The level card (the cast list and the scenes' sources in the chapter data are design
    // information, not shown).
    this.game.scenes.replaceAll(
      new StoryCardScene(
        this.game,
        0x140a24,
        [
          { text: `LEVEL ${ch.number}`, color: C.hotPink, scale: 3, gap: 6 },
          { text: ch.title, color: C.green, scale: 2, gap: 16 },
          { text: withNames(ch.intro, C.white), color: C.white },
        ],
        () => this.glitch(subCard),
      ),
    );
  }

  private startSub(ch: ChapterDef, sub: SubLevelDef, restart = false): void {
    if (sub.greenZone) {
      // The Green Zone walk is played by the walk's own scenes; the autopilot does not play it.
      if (this.autopilot) {
        this.log.push({ id: sub.id, time: 0, metrics: null, meters: { ...this.state.meters }, greenZone: true });
        return this.finishSub(ch, sub, { logged: true });
      }
      return this.playGreenZone(sub.greenZone, () => this.finishSub(ch, sub));
    }
    this.game.audio.playTrack(ch.music);
    const scene = new StoryScene(this.game, beginAttempt(this.state), ch, sub, {
      onFinished: (s) => this.finishSub(ch, sub, { attempt: s.state }),
      onMenu: () => this.pause(ch, sub),
    });
    scene.restarted = restart;
    scene.playAs = this.playAs;
    if (this.autopilot) scene.pilot = new Autopilot({ ...this.autopilot, seed: (this.autopilot.seed ?? 1) + this.log.length });
    this.game.scenes.replaceAll(scene);
  }

  /**
   * A sub-level is over: its attempt (if it was a story scene) becomes the campaign, it is marked
   * complete and saved, and the story moves on. A replay changes nothing, except the One-Dog
   * Band: the instruments it newly found (and the radiator) are added to the saved campaign.
   */
  private finishSub(ch: ChapterDef, sub: SubLevelDef, opts: { attempt?: CampaignState; skipped?: boolean; logged?: boolean } = {}): void {
    if (this.replaying) {
      this.replaying = false;
      if (opts.attempt) {
        const radiator = !this.state.band.radiator && opts.attempt.band.radiator;
        if (mergeBand(this.state, opts.attempt.band).length || radiator) saveCampaign(this.state);
      }
      return this.glitch(() => this.openChapter(ch));
    }
    if (opts.attempt) this.state = opts.attempt;
    if (this.autopilot && !opts.logged) {
      const s = this.active;
      this.log.push({ id: sub.id, time: s?.time ?? 0, metrics: s ? structuredClone(s.metrics) : null, meters: { ...this.state.meters }, skipped: opts.skipped ?? false });
    }
    markComplete(this.state, sub.id);
    saveCampaign(this.state);
    // On to the next unfinished scene: a migrated save's finished scenes are not played again.
    const next = nextUnfinished(this.state, CHAPTERS, sub.id);
    if (next && next.chapter === ch) return this.glitch(() => this.showSub(ch, next.sub, false));
    const goOn = (): void => (next ? this.showSub(next.chapter, next.sub, true) : this.showEnding());
    if (this.autopilot) return this.glitch(goOn);
    // End of the level: "You've been supervillained" snaps in, then the Professor's aside.
    this.game.audio.playTrack('intro');
    this.supervillained(() =>
      this.game.scenes.replaceAll(
        new StoryCardScene(
          this.game,
          0x1a1206,
          [
            { text: '', portrait: true, gap: 10 },
            { text: ch.professor.after ? `PROFESSOR BEARDER (AFTER ${ch.professor.after})` : 'PROFESSOR BEARDER', color: '#f0d8a0', gap: 12 },
            { text: withNames(ch.professor.text, C.white), color: C.white, align: 'justify' },
          ],
          () => this.glitch(goOn),
        ),
      ),
    );
  }

  /**
   * The end of a level: the "You've been supervillained" logo over the frozen last scene (menus
   * opened over it are closed first), then a glitch into `next`.
   */
  private supervillained(next: () => void): void {
    const scenes = this.game.scenes;
    while (scenes.all.length > 1 && !(scenes.top instanceof StoryScene)) scenes.pop();
    scenes.push(new SupervillainedScene(this.game, () => this.glitch(next)));
  }

  private showEnding(): void {
    this.game.audio.playTrack('intro');
    const e = ending(this.state);
    if (this.autopilot) this.log.push({ id: 'ending', time: 0, metrics: null, meters: { ...this.state.meters }, ending: e });
    const lines =
      e === 'knight'
        ? 'IN A LULL IN THE LOOTING HE CALLED THE PILGRIMS TO THEIR OATH, IN HIS OWN WORDS, AND UNDER THE DESK HE TOLD IT THAT WAY. ON THE LAWN BAGNASKIZ STEPPED ASIDE AND THE LANE STAYED OPEN. ZAMPANO DID NOT BECOME A HERO. HE WAS A SMALL KNIGHT WHO SAID ONE TRUE THING AT THE RIGHT MOMENT, AND HE IS A SMALL DOG WHO CAN SAY IT AGAIN TOMORROW.'
        : 'HE STOOD SILENT WHILE NIKETAS CALLED THE PILGRIMS TO THEIR OATH, AND UNDER THE DESK HE GAVE THE LINE BACK TO ITS OWNER. ON THE LAWN BAGNASKIZ STEPPED ASIDE ANYWAY, AND THE LANE STAYED OPEN. THE GIRL IS WITH HER FAMILY EITHER WAY; WHAT DIFFERS IS THE STORY HE CAN HONESTLY TELL. HE TOLD THAT ONE.';
    this.game.scenes.replaceAll(
      new StoryCardScene(
        this.game,
        0x000000,
        [
          { text: e === 'knight' ? 'THE KNIGHT' : 'THE WITNESS', color: e === 'knight' ? C.cyan : '#c8a0ff', scale: 2, gap: 14 },
          { text: withNames(lines, C.white), color: C.white, align: 'justify', gap: 10 },
          { text: withNames(endingNotes(this.state).join(' '), '#c8c0e0'), color: '#c8c0e0', align: 'justify', gap: 14 },
          { text: `VALUES: ${this.state.book.values.length}  MARVELS: ${this.state.book.marvels.length}`, color: C.yellow, gap: 6 },
          { text: `SUPERVILLAINED ${this.state.meters.supervillained}  GRACE ${this.state.meters.grace}`, color: C.pink, gap: 16 },
          { text: 'THE END', color: C.green, scale: 2 },
        ],
        () => this.glitch(() => this.openMenu()),
      ),
    );
  }

  private pause(ch: ChapterDef, sub: SubLevelDef): void {
    const scene = this.active;
    if (!scene) return;
    scene.suspendControls();
    this.game.audio.play('click');
    this.game.audio.setDuck(0.4);
    // The time played so far is saved now (the app may be closed while paused); the scene's
    // other changes wait for its end.
    this.keepTime(scene);
    const resume = () => {
      while (this.game.scenes.top !== scene && this.game.scenes.top) this.game.scenes.pop();
      this.game.audio.setDuck(1);
      scene.resumeAfterPause();
    };
    // RESTART SCENE, SKIP SCENE and QUIT TO TITLE ask first (NO selected); Back and Escape say no.
    const pause: StoryPauseScene = new StoryPauseScene(this.game, {
      resume,
      restart: () =>
        confirmOver(this.game, pause, RESTART_SCENE, () =>
          this.glitch(() => {
            this.keepTime(scene);
            this.startSub(ch, sub, true);
          }),
        ),
      // SKIP SCENE keeps what was done in it so far. A development aid the owner removes for the
      // final release: DEV.SKIP_SCENE (config/dev.ts) false takes it out of every pause menu.
      skip: DEV.SKIP_SCENE
        ? () => confirmOver(this.game, pause, SKIP_SCENE, () => this.glitch(() => this.finishSub(ch, sub, { attempt: scene.state })))
        : undefined,
      // The book as this attempt has it (what he found in this scene included).
      book: () => this.game.scenes.push(new BookScene(this.game, scene.state, () => this.game.scenes.pop())),
      sound: () => this.game.updateSettings((s) => (s.muted = !s.muted)),
      muted: () => this.game.settings.muted,
      textSpeed: () => this.game.updateSettings((s) => (s.textSpeed = nextTextSpeed(s.textSpeed))),
      textSpeedLabel: () => this.game.settings.textSpeed.toUpperCase(),
      controls: () => this.game.scenes.push(new ControlsScene(this.game, () => this.game.scenes.pop())),
      menu: () =>
        confirmOver(this.game, pause, QUIT_SCENE, () => {
          this.keepTime(scene);
          this.backToTitle();
        }),
    });
    this.game.scenes.push(pause);
  }

  /** An attempt that may be abandoned: the campaign keeps its play time (saved; not for replays). */
  private keepTime(scene: StoryScene): void {
    if (this.replaying) return;
    keepAttemptTime(this.state, scene.state);
    saveCampaign(this.state);
  }

  private openBook(): void {
    this.game.scenes.push(new BookScene(this.game, this.state, () => this.game.scenes.pop()));
  }

  /** Automation: give up on the running sub-level (counted as skipped) and move on. */
  debugSkipCurrent(): void {
    const s = this.active;
    if (s) this.finishSub(s.chapter, s.sub, { attempt: s.state, skipped: true });
  }

  /** Automation: a fresh campaign. */
  debugReset(): void {
    this.state = resetCampaign();
    this.log.length = 0;
  }

  /** Debug / automation: `?story=3.2` jumps straight into a sub-level. */
  debugPlay(id: string): void {
    for (const ch of CHAPTERS) {
      const sub = ch.subLevels.find((s) => s.id === id);
      if (!sub) continue;
      this.game.audio.setTrack(ch.music);
      this.game.audio.startMusic();
      return this.startSub(ch, sub);
    }
    this.openMenu();
  }
}
