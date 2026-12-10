import type { Container } from 'pixi.js';
import { describe, expect, it, vi } from 'vitest';
import type { Game } from '../src/core/app/game';
import { DEV } from '../src/config';
import { Flow } from '../src/core/flow/flow';
import { GameScene } from '../src/core/flow/greenZone/greenZoneScene';
import { SceneManager, type Scene } from '../src/core/scene/scene';
import { BriefingScene } from '../src/ui/screens/briefingScene';
import { ConfirmScene } from '../src/ui/screens/confirmScene';
import { LevelEndScene } from '../src/ui/screens/levelEndScene';
import { OptionsScene } from '../src/ui/screens/optionsScene';
import { PauseScene } from '../src/ui/screens/pauseScene';
import { SupervillainedScene } from '../src/ui/screens/supervillainedScene';
import { TitleScene, type TitleActions } from '../src/ui/screens/title/titleScene';

// The flow's bookkeeping (which walk scene it holds, which filters go with it) needs no WebGL:
// the screens are stand-ins that keep what the flow gave them, on the real scene stack.
const h = vi.hoisted(() => {
  const made: object[] = [];
  /** A screen as the stack and the flow see it: a root to destroy, and the arguments it was given. */
  class StubScene {
    readonly pausesBelow = true;
    readonly args: unknown[];
    exited = false;
    readonly root = { visible: true, destroy: () => this.destroyed() };
    constructor(...args: unknown[]) {
      this.args = args;
      made.push(this);
    }
    update(): void {}
    exit(): void {
      this.exited = true;
    }
    protected destroyed(): void {}
  }
  /** A filter: whether it was destroyed. */
  class StubFilter {
    gone = false;
    destroy(): void {
      this.gone = true;
    }
  }
  /** The walk's scene: what WalkFlow reads and sets on it. */
  class StubWalk extends StubScene {
    active = true;
    hooks: { onComplete?: (s: StubWalk) => void } = {};
    readonly hud = { root: { visible: true } };
    readonly controls = { root: { visible: true } };
    readonly rules = { state: 'playing', stats: { coins: 3, time: 12, score: 0, pees: 0, poops: 0 } };
    readonly map = { health: () => 1 };
    readonly threats = { director: { state: 'calm' } };
    /** Like PIXI's: destroyed with the scene's root, it tells its 'destroyed' listeners. */
    readonly worldRoot = {
      filters: [] as StubFilter[],
      gone: [] as Array<() => void>,
      once(event: string, fn: () => void): void {
        if (event === 'destroyed') this.gone.push(fn);
      },
    };
    setControlsEnabled(): void {}
    protected override destroyed(): void {
      for (const fn of this.worldRoot.gone) fn();
    }
  }
  /** The story: `takeOver` (set by each test) is what it does when the flow hands over to it. */
  const story = { takeOver: (_what: string): void => {} };
  return { made, StubScene, StubFilter, StubWalk, story };
});

vi.mock('pixi.js', () => ({ BlurFilter: h.StubFilter }));
vi.mock('../src/core/render/filters/titleGlitchFilter', () => ({ TitleGlitchFilter: h.StubFilter }));
vi.mock('../src/core/flow/greenZone/greenZoneScene', () => ({ GameScene: h.StubWalk }));
vi.mock('../src/core/flow/greenZone/greenZoneAudio', () => ({ bindGameAudio: () => {} }));
vi.mock('../src/core/flow/storyFlow', () => ({
  StoryFlow: class {
    readonly state = { coins: 0 };
    readonly active = null;
    hasProgress = () => false;
    nextLabel = () => null;
    addWalk(): void {}
    newGame(): void {
      h.story.takeOver('newGame');
    }
    continueGame(): void {
      h.story.takeOver('continueGame');
    }
    openMenu(): void {
      h.story.takeOver('openMenu');
    }
  },
}));
vi.mock('../src/core/app/native', () => ({ openUrl: () => {}, quitApp: () => false }));
vi.mock('../src/core/assets/environment', () => ({ preloadEnvironmentArt: async () => {}, wantedArtBank: () => 'current' }));
vi.mock('../src/ui/screens/story/storyOptions', () => ({ storyOptions: (rows: object) => rows }));
vi.mock('../src/ui/screens/title/titleScene', () => ({ TitleScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/optionsScene', () => ({ OptionsScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/controlsScene', () => ({ ControlsScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/goodbyeScene', () => ({ GoodbyeScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/briefingScene', () => ({ BriefingScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/pauseScene', () => ({ PauseScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/confirmScene', () => ({ ConfirmScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/supervillainedScene', () => ({ SupervillainedScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/levelEndScene', () => ({ LevelEndScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/gameOverScene', () => ({ GameOverScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/couchScene', () => ({ CouchScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/glossaryScene', () => ({ GlossaryScene: class extends h.StubScene {} }));
vi.mock('../src/ui/screens/story/bookScene', () => ({ BookScene: class extends h.StubScene {} }));

// WalkFlow listens for the app going to the background.
vi.stubGlobal('document', { hidden: false, addEventListener: () => {} });
vi.stubGlobal('window', { addEventListener: () => {} });

type Walk = InstanceType<typeof h.StubWalk>;

/** The last screen of a kind the flow made, and the arguments it was given. */
function last(kind: abstract new (...args: never[]) => unknown): { args: unknown[] } {
  const s = [...h.made].reverse().find((x) => x instanceof kind);
  if (!s) throw new Error(`no ${kind.name}`);
  return s as { args: unknown[] };
}

/**
 * The full game's flow on a real scene stack. The glitch's midpoint runs at once (the transition's
 * timing has its own tests). `takeOver`: the story replaces the whole stack, as StoryFlow does,
 * after noting which walk scene the flow still held when it got there.
 */
function setup() {
  const scenes = new SceneManager({ addChild: () => {}, removeChild: () => {} } as unknown as Container, { width: 216, height: 400 });
  const audio = { play: () => {}, playTrack: () => {}, stopAllLoops: () => {}, setDuck: () => {}, stopLoop: () => {}, loop: () => {} };
  const game = {
    scenes,
    audio,
    input: { joystick: { active: true } },
    settings: { muted: false, music: 0.7, sounds: 0.7 },
    transition: { play: (mid: (() => void) | null) => mid?.(), swapping: false },
  } as unknown as Game;
  const flow = new Flow(game);
  /** What the story found when it took over: how, and the walk scene the flow held then. */
  const seen: Array<[string, unknown]> = [];
  const takeOver = (what: string) => {
    seen.push([what, flow.current]);
    scenes.replaceAll(new h.StubScene() as unknown as Scene);
  };
  h.story.takeOver = takeOver;
  return { scenes, flow, seen, takeOver };
}

/** The 1.0 walk played for the story, past its briefing; `done` goes on into 1.1. */
function storyWalk(flow: Flow, done: () => void): Walk {
  flow.playGreenZone(1, done);
  const walk = flow.current as unknown as Walk;
  (last(BriefingScene).args[1] as () => void)();
  return walk;
}

describe('the flow lets go of the Green Zone scene when the story takes over (DECISIONS.md, the open bugs fixed)', () => {
  it.each([
    ['NEW GAME', (a: TitleActions) => a.newGame!(), 'newGame'],
    // No saved story yet: CONTINUE starts it.
    ['CONTINUE', (a: TitleActions) => a.cont!(), 'newGame'],
  ])('%s on the title: the title\'s park is let go of before the story replaces it', (_row, pick, how) => {
    const { flow, seen } = setup();
    flow.toTitle();
    const park = flow.current as unknown as Walk;
    expect(park).toBeInstanceOf(GameScene);
    pick(last(TitleScene).args[1] as TitleActions);
    expect(seen).toEqual([[how, null]]);
    expect(flow.current).toBeNull();
    expect(park.exited).toBe(true);
  });

  it('OPTIONS > LEVELS on the title: the same, into the story menu', () => {
    const { flow, seen } = setup();
    flow.toTitle();
    (last(TitleScene).args[1] as TitleActions).options();
    (last(OptionsScene).args[1] as { levels: () => void }).levels();
    expect(seen).toEqual([['openMenu', null]]);
    expect(flow.current).toBeNull();
  });

  it("the walk as the story's 1.0: Level End's CONTINUE lets go of the walk, then goes on into 1.1", () => {
    const { flow, seen, takeOver } = setup();
    const walk = storyWalk(flow, () => takeOver('1.1'));
    expect(flow.current).toBe(walk);
    walk.hooks.onComplete!(walk);
    (last(SupervillainedScene).args[1] as () => void)();
    (last(LevelEndScene).args[3] as { next: () => void }).next();
    expect(seen).toEqual([['1.1', null]]);
    expect(flow.current).toBeNull();
    expect(walk.exited).toBe(true);
  });

  it.skipIf(!DEV.SKIP_SCENE)("the walk's SKIP SCENE (YES) lets go of the walk, then goes on into 1.1", () => {
    const { flow, seen, takeOver } = setup();
    const walk = storyWalk(flow, () => takeOver('1.1'));
    flow.pause();
    (last(PauseScene).args[1] as { skip: () => void }).skip();
    (last(ConfirmScene).args[3] as { yes: () => void }).yes();
    expect(seen).toEqual([['1.1', null]]);
    expect(flow.current).toBeNull();
    expect(walk.exited).toBe(true);
  });

  it("the walk's own ways out still hold the next walk scene: RESTART, then QUIT TO TITLE", () => {
    const { flow } = setup();
    const walk = storyWalk(flow, () => {});
    flow.restart();
    const again = flow.current as unknown as Walk;
    expect(again).toBeInstanceOf(GameScene);
    expect(again).not.toBe(walk);
    expect(walk.exited).toBe(true);
    flow.quitToTitle();
    expect(flow.current).toBeInstanceOf(GameScene);
    expect(flow.current).not.toBe(again);
    expect(again.exited).toBe(true);
  });
});

describe("the title's filters (DECISIONS.md, the open bugs fixed)", () => {
  it("the backdrop's glitch is destroyed with the park; the blur every title shares stays", () => {
    const { flow } = setup();
    flow.toTitle();
    const park = flow.current as unknown as Walk;
    const [blur, glitch] = park.worldRoot.filters;
    expect(glitch!.gone).toBe(false);
    (last(TitleScene).args[1] as TitleActions).newGame!();
    expect(glitch!.gone).toBe(true);
    expect(blur!.gone).toBe(false);
    // The next title: the same blur, a new glitch.
    flow.toTitle();
    const next = (flow.current as unknown as Walk).worldRoot.filters;
    expect(next[0]).toBe(blur);
    expect(next[1]).not.toBe(glitch);
    expect(next[1]!.gone).toBe(false);
  });
});
