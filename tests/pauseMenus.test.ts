import { describe, expect, it, vi } from 'vitest';
import type { Game } from '../src/core/app/game';
import { PauseScene } from '../src/ui/screens/pauseScene';
import { StoryPauseScene } from '../src/ui/screens/story/storyPauseScene';
import type { MenuItem } from '../src/ui/widgets/menu';

// The menus draw with Pixi; which rows they hold and what each does need no WebGL.
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    readonly position = { set: () => {} };
    addChild(..._children: unknown[]): void {}
  }
  /** Any drawing call returns the Graphics itself (chained calls). */
  class Graphics extends Container {
    constructor() {
      super();
      return new Proxy(this, { get: (t, k, r) => (k in t ? Reflect.get(t, k, r) : () => r) });
    }
  }
  return { Container, Graphics };
});
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    readonly position = { set: () => {} };
    textHeight = 8;
    setOrigin(): this {
      return this;
    }
    setText(): this {
      return this;
    }
  },
}));

const game = {} as Game;
/** A menu scene's rows (its private Menu), as the player reads them. */
function rows(scene: object): { label: string; action: () => void }[] {
  const menu = (scene as unknown as { menu: { rows: { item: MenuItem }[] } }).menu;
  return menu.rows.map(({ item }) => ({ label: typeof item.label === 'function' ? item.label() : item.label, action: item.action }));
}
const labels = (scene: object) => rows(scene).map((r) => r.label);

const sound = { toggleSound: () => {}, muted: () => false, music: () => 0.7, cycleMusic: () => {}, sounds: () => 0.7, cycleSounds: () => {} };
const walkPause = (skip?: () => void, controls: () => void = () => {}) => new PauseScene(game, { ...sound, resume: () => {}, restart: () => {}, quit: () => {}, controls, skip });
const storyPause = (skip?: () => void) =>
  new StoryPauseScene(game, {
    resume: () => {},
    restart: () => {},
    book: () => {},
    sound: () => {},
    muted: () => false,
    textSpeed: () => {},
    textSpeedLabel: () => 'NORMAL',
    controls: () => {},
    menu: () => {},
    skip,
  });

describe("the Green Zone walk's pause", () => {
  it('outside the story (no SKIP SCENE given): RESUME, RESTART, the sound rows, CONTROLS, QUIT TO TITLE', () => {
    expect(labels(walkPause())).toEqual(['RESUME', 'RESTART', 'SOUND: ON', 'MUSIC: 70%', 'SOUNDS: 70%', 'CONTROLS', 'QUIT TO TITLE']);
  });

  it("as the story's 1.0: SKIP SCENE after RESTART, and it runs the skip it was given", () => {
    const skip = vi.fn();
    const r = rows(walkPause(skip));
    expect(r.map((x) => x.label)).toEqual(['RESUME', 'RESTART', 'SKIP SCENE', 'SOUND: ON', 'MUSIC: 70%', 'SOUNDS: 70%', 'CONTROLS', 'QUIT TO TITLE']);
    r[2]!.action();
    expect(skip).toHaveBeenCalledTimes(1);
  });

  it('CONTROLS runs the controls action it was given (the flow opens the CONTROLS screen)', () => {
    const controls = vi.fn();
    const r = rows(walkPause(undefined, controls));
    r.find((x) => x.label === 'CONTROLS')!.action();
    expect(controls).toHaveBeenCalledTimes(1);
  });
});

describe('the story pause', () => {
  it('with SKIP SCENE (DEV.SKIP_SCENE on): the order the scripts rely on', () => {
    expect(labels(storyPause(() => {}))).toEqual(['RESUME', 'RESTART SCENE', 'SKIP SCENE', 'MERAVIGLIA BOOK', 'SOUND: ON', 'TEXT: NORMAL', 'CONTROLS', 'QUIT TO TITLE']);
  });

  it('without it (the final release): no SKIP SCENE row', () => {
    expect(labels(storyPause())).toEqual(['RESUME', 'RESTART SCENE', 'MERAVIGLIA BOOK', 'SOUND: ON', 'TEXT: NORMAL', 'CONTROLS', 'QUIT TO TITLE']);
  });
});
