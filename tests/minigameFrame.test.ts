import { describe, expect, it, vi } from 'vitest';
import { STORY } from '../src/config';
import { Input } from '../src/core/input';
import type { Step } from '../src/story/engine/step';
import type { StoryScene } from '../src/story/engine/storyScene';
import { MiniGame, mini, objectiveFor, ROUGH_NOTE, type MiniResult } from '../src/story/minigames/miniGame';
import { RETRY_LABELS, type RetryChoice } from '../src/story/minigames/retryChoice';
import { Autopilot, DEFAULT_POLICY } from '../src/story/pilot/autopilot';
import { miniGrade, miniReward, retryPick, type MiniTally } from '../src/systems/story/miniGrade';
import { bannerBlock, bannerHeight, bannerRect, bannerTextWidth, type ResultBanner } from '../src/ui/minigames/resultBanner';
import { RETRY, retryLayout, SIDEWAYS_TOP, type Rect } from '../src/ui/minigames/sideways';

// The frame draws with Pixi and bakes its banner text on a canvas; what it does needs neither.
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    destroyed = false;
    readonly position = { set: () => {} };
    addChild(): void {}
    destroy(): void {
      this.destroyed = true;
    }
  }
  class Graphics extends Container {
    clear(): this {
      return this;
    }
    rect(): this {
      return this;
    }
    fill(): this {
      return this;
    }
  }
  return { Container, Graphics };
});
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    text: string;
    textWidth = 80;
    textHeight = 8;
    visible = true;
    destroyed = false;
    readonly position = { set: () => {} };
    constructor(text = '') {
      this.text = text;
    }
    setOrigin(): this {
      return this;
    }
    setText(text: string): this {
      this.text = text;
      return this;
    }
    setStyle(): this {
      return this;
    }
    destroy(): void {
      this.destroyed = true;
    }
  },
}));

const DT = 1 / 60;

/** A game that does what the test says: its result, what it saw, and the hooks the frame calls. */
class Probe extends MiniGame {
  result: MiniResult = 'running';
  updates = 0;
  redraws = 0;
  ended = 0;
  drawn: number[] = [];
  starts = 0;
  /** What tally() answers (null: it measures nothing). */
  measure: MiniTally | null = null;
  tallies = 0;
  /** The notices' bottom it saw at each update. */
  seen: number[] = [];
  constructor() {
    super();
    this.objective = 'TAP TO ROW';
    this.keyObjective = 'SPACE TO ROW';
    this.ending.won = 'ALONGSIDE!';
    this.ending.lost = 'SWAMPED';
  }
  override tally(): MiniTally | null {
    this.tallies++;
    return this.measure;
  }
  start(): void {
    this.starts++;
  }
  update(): MiniResult {
    this.updates++;
    this.seen.push(this.noticesBottom);
    return this.result;
  }
  override redraw(): void {
    this.redraws++;
  }
  override end(): void {
    this.ended++;
  }
  draw(n: number): number[] {
    return Array.from({ length: n }, () => this.rng());
  }
  size(): [number, number] {
    return [this.w, this.h];
  }
}

/** The little of a StoryScene the frame uses. */
function scene(w = 216, h = 400) {
  const input = new Input();
  const objectives: string[] = [];
  const applied: unknown[] = [];
  const sounds: string[] = [];
  let hushes = 0;
  let controlsOff = 0;
  const stageLayer = { visible: true };
  /** The stage's Zampanò (a game with hidesPlayer keeps him off its drawing). */
  const player = { offStage: false };
  const ctx = {
    w,
    h,
    /** The bottom of the story's notices over the board (0: none). */
    noticesBottom: 0,
    world: { player },
    game: { input, audio: { play: (s: string) => sounds.push(s) } },
    gameLayer: { addChild: () => {} },
    stageLayer,
    hud: { setObjective: (t: string) => objectives.push(t) },
    metrics: { minis: [] as string[] },
    setControls: (on: boolean) => {
      if (!on) controlsOff++;
    },
    apply: (fx: unknown) => applied.push(fx),
    hushMusic: () => hushes++,
  } as unknown as StoryScene;
  const minis = () => (ctx.metrics as { minis: string[] }).minis;
  /** The notices over the board change (StoryScene.noticesBottom). */
  const notices = (bottom: number) => {
    (ctx as unknown as { noticesBottom: number }).noticesBottom = bottom;
  };
  return { ctx, input, objectives, applied, sounds, stageLayer, player, notices, minis, hushes: () => hushes, controlsOff: () => controlsOff };
}

/** What the step holds that the tests read (private in the frame; the scripts read `game` and `choice` the same way). */
function inside(step: Step): { game: Probe | null; banner: ResultBanner | null; choice: RetryChoice | null } {
  return step as unknown as { game: Probe | null; banner: ResultBanner | null; choice: RetryChoice | null };
}

/** The middle of a button (where a finger taps it). */
const middle = (b: Rect) => [b.x + b.w / 2, b.y + b.h / 2] as const;

describe('MiniGameStep: what every mini-game gets from mini()', () => {
  it('turns the walk controls off, words the objective for the input in use, draws a first frame', () => {
    const s = scene();
    const g = new Probe();
    const step = mini(() => g);
    step.start(s.ctx);
    expect(s.controlsOff()).toBe(1);
    expect(s.objectives).toEqual(['SPACE TO ROW']);
    expect(g.starts).toBe(1);
    expect(g.redraws).toBe(1);
    // A keyboard player touches the screen: the objective speaks to touch from then on.
    s.input.usingTouch = true;
    step.update(DT, s.ctx);
    expect(s.objectives).toEqual(['SPACE TO ROW', 'TAP TO ROW']);
    expect(g.touch).toBe(true);
    step.update(DT, s.ctx);
    expect(s.objectives.length).toBe(2);
  });

  it('an objective that names no input is the same for both', () => {
    expect(objectiveFor({ objective: 'PUT THE NEWS IN ORDER', keyObjective: '' }, false)).toBe('PUT THE NEWS IN ORDER');
    expect(objectiveFor({ objective: 'TAP', keyObjective: 'SPACE' }, true)).toBe('TAP');
  });

  it('holds the board for the outro, then applies what the result earned as the scene goes on (no notice over the board)', () => {
    const s = scene();
    const g = new Probe();
    const step = mini(() => g, { won: { sentiment: 4 }, lost: { sentiment: 1 } });
    step.start(s.ctx);
    g.result = 'won';
    expect(step.update(DT, s.ctx)).toBe('running');
    expect(s.applied).toEqual([]);
    expect(s.minis()).toEqual(['Probe:won']);
    expect(s.sounds).toContain('star');
    const updates = g.updates;
    let frames = 1;
    while (step.update(DT, s.ctx) === 'running') {
      frames++;
      expect(s.applied).toEqual([]);
    }
    // Held OUTRO s, the game not updated meanwhile, the effects applied once, as the hold ends.
    expect(frames * DT).toBeCloseTo(STORY.MINI.OUTRO, 1);
    expect(g.updates).toBe(updates);
    expect(s.applied).toEqual([{ sentiment: 4 }]);
    // The runner stops the step: nothing applied a second time.
    step.stop!(s.ctx);
    expect(s.applied).toEqual([{ sentiment: 4 }]);
  });

  it('a game with no outro ends at once', () => {
    const s = scene();
    const g = new Probe();
    g.outro = 0;
    const step = mini(() => g, { won: { grace: 4 } });
    step.start(s.ctx);
    g.result = 'won';
    expect(step.update(DT, s.ctx)).toBe('done');
    expect(s.applied).toEqual([{ grace: 4 }]);
  });

  it('a lost game with no retry (the tugs) ends lost: its lost effects as the hold ends', () => {
    const s = scene();
    const g = new Probe();
    const step = mini(() => g, { won: { sentiment: 4 }, lost: { sentiment: 1 } });
    step.start(s.ctx);
    g.result = 'lost';
    expect(step.update(DT, s.ctx)).toBe('running');
    expect(s.sounds).toContain('empty');
    expect(inside(step).choice).toBeNull();
    expect(inside(step).banner!.tone).toBe('lost');
    expect(s.applied).toEqual([]);
    while (step.update(DT, s.ctx) === 'running');
    expect(s.applied).toEqual([{ sentiment: 1 }]);
    expect(s.minis()).toEqual(['Probe:lost']);
  });

  it('stopped during the hold (SKIP SCENE, RESTART, QUIT), the step applies what was held back first, once', () => {
    for (const how of ['stop', 'settle'] as const) {
      const s = scene();
      const g = new Probe();
      const step = mini(() => g, { won: { sentiment: 4 } });
      step.start(s.ctx);
      g.result = 'won';
      step.update(DT, s.ctx);
      step.update(DT, s.ctx);
      expect(s.applied).toEqual([]);
      // SKIP SCENE settles the scene before it is committed (StoryScene.settle); the scene's end stops the step.
      if (how === 'settle') {
        step.settle!(s.ctx);
        expect(s.applied, how).toEqual([{ sentiment: 4 }]);
      }
      step.stop!(s.ctx);
      expect(s.applied, how).toEqual([{ sentiment: 4 }]);
      expect(g.ended, how).toBe(1);
    }
  });

  it('the autopilot is idle during the outro', () => {
    const s = scene();
    const g = new Probe();
    let piloted = 0;
    g.pilot = () => void piloted++;
    const step = mini(() => g);
    step.start(s.ctx);
    step.pilot!(DT, s.ctx, {} as never);
    expect(piloted).toBe(1);
    g.result = 'won';
    step.update(DT, s.ctx);
    step.pilot!(DT, s.ctx, {} as never);
    expect(piloted).toBe(1);
  });

  it('a resize lays the board out again and redraws it, even when it is not updated (the pause)', () => {
    const s = scene();
    const g = new Probe();
    const step = mini(() => g);
    step.start(s.ctx);
    const redraws = g.redraws;
    step.resize!(430, 200, s.ctx);
    expect(g.size()).toEqual([430, 200]);
    expect(g.redraws).toBe(redraws + 1);
  });

  it('stop puts the stage back and lets the game undo what it changed', () => {
    const s = scene();
    const g = new Probe();
    g.hidesStage = true;
    const step = mini(() => g);
    step.start(s.ctx);
    expect(s.stageLayer.visible).toBe(false);
    step.stop!(s.ctx);
    expect(s.stageLayer.visible).toBe(true);
    expect(g.ended).toBe(1);
    expect(g.root.destroyed).toBe(true);
  });

  it("clears the game's objective from the HUD when it ends; the next step's own replaces it (W11)", () => {
    const s = scene();
    const step = mini(() => new Probe());
    step.start(s.ctx);
    expect(s.objectives).toEqual(['SPACE TO ROW']);
    step.stop!(s.ctx);
    expect(s.objectives.at(-1)).toBe('');
    // A mini-game after it words its own again.
    const next = mini(() => new Probe());
    next.start(s.ctx);
    expect(s.objectives).toEqual(['SPACE TO ROW', '', 'SPACE TO ROW']);
  });

  it('a beat game holds the music down while it runs', () => {
    const s = scene();
    const g = new Probe();
    g.hushMusic = true;
    const step = mini(() => g);
    step.start(s.ctx);
    step.update(DT, s.ctx);
    step.update(DT, s.ctx);
    expect(s.hushes()).toBe(2);
  });

  it('tells the game where the notices over its board end before every step; during the hold it draws the board again only when they change', () => {
    const s = scene();
    const g = new Probe();
    const step = mini(() => g);
    s.notices(90);
    step.start(s.ctx);
    expect(g.noticesBottom).toBe(90);
    s.notices(100);
    step.update(DT, s.ctx);
    s.notices(0);
    step.update(DT, s.ctx);
    expect(g.seen).toEqual([100, 0]);
    g.result = 'won';
    step.update(DT, s.ctx);
    // The hold: nothing updated, the board drawn again once a change, never otherwise.
    const redraws = g.redraws;
    step.update(DT, s.ctx);
    expect(g.redraws).toBe(redraws);
    s.notices(96);
    step.update(DT, s.ctx);
    expect(g.noticesBottom).toBe(96);
    expect(g.redraws).toBe(redraws + 1);
    step.update(DT, s.ctx);
    expect(g.redraws).toBe(redraws + 1);
    s.notices(0);
    step.update(DT, s.ctx);
    expect(g.redraws).toBe(redraws + 2);
    expect(g.seen).toEqual([100, 0, 0]);
  });

  it("keeps the stage's player off its drawing while a game with hidesPlayer runs, and puts him back however the step stops", () => {
    // To its end.
    {
      const s = scene();
      const g = new Probe();
      g.hidesPlayer = true;
      const step = mini(() => g);
      step.start(s.ctx);
      expect(s.player.offStage).toBe(true);
      g.result = 'won';
      while (step.update(DT, s.ctx) === 'running') expect(s.player.offStage).toBe(true);
      step.stop!(s.ctx);
      expect(s.player.offStage).toBe(false);
    }
    // Stopped mid-game (the pause's RESTART, SKIP, QUIT).
    {
      const s = scene();
      const g = new Probe();
      g.hidesPlayer = true;
      const step = mini(() => g);
      step.start(s.ctx);
      step.update(DT, s.ctx);
      step.stop!(s.ctx);
      expect(s.player.offStage).toBe(false);
    }
    // A game without it leaves him be; a stage with no world (a card) takes no harm.
    {
      const s = scene();
      const step = mini(() => new Probe());
      step.start(s.ctx);
      expect(s.player.offStage).toBe(false);
      step.stop!(s.ctx);
      expect(s.player.offStage).toBe(false);
      const bare = scene();
      (bare.ctx as unknown as { world: null }).world = null;
      const g = new Probe();
      g.hidesPlayer = true;
      const lone = mini(() => g);
      expect(() => lone.start(bare.ctx)).not.toThrow();
      expect(() => lone.stop!(bare.ctx)).not.toThrow();
    }
  });

  it('seeds the game once from Math.random: the scene takes one draw whatever the game draws', () => {
    const s = scene();
    const spy = vi.spyOn(Math, 'random').mockReturnValue(0.25);
    const g = new Probe();
    mini(() => g).start(s.ctx);
    const calls = spy.mock.calls.length;
    const drawn = g.draw(5);
    expect(spy.mock.calls.length).toBe(calls);
    expect(calls).toBe(1);
    spy.mockRestore();
    const again = new Probe();
    again.seed(Math.floor(0.25 * 0x100000000));
    expect(again.draw(5)).toEqual(drawn);
  });
});

describe('the end banner', () => {
  it('sits across the middle of the board, inside its sides, under the HUD band sideways', () => {
    for (const [w, h] of [
      [192, 310],
      [216, 400],
      [430, 200],
      [341, 211],
      [320, 198],
      [523, 235],
    ] as const) {
      const r = bannerRect(w, h, bannerTextWidth(w), 20);
      expect(r.x).toBeGreaterThanOrEqual(0);
      expect(r.x + r.w).toBeLessThanOrEqual(w);
      expect(r.y + r.h).toBeLessThanOrEqual(h);
      expect(r.y).toBeGreaterThanOrEqual(w > h ? SIDEWAYS_TOP : 60);
    }
  });

  it('stands where the game asks, kept on the screen (and under the HUD band sideways)', () => {
    const textH = 8;
    const bh = bannerHeight(textH);
    expect(bannerRect(216, 400, 100, textH, 300).y).toBe(300);
    expect(bannerRect(216, 400, 100, textH, 398).y).toBe(400 - bh);
    expect(bannerRect(216, 400, 100, textH, -5).y).toBe(0);
    expect(bannerRect(430, 200, 100, textH, 10).y).toBe(SIDEWAYS_TOP);
    expect(bannerRect(216, 400, 100, textH, null)).toEqual(bannerRect(216, 400, 100, textH));
  });

  it("asks the game where its end stands, with the banner's height, when it shows and when the screen turns", () => {
    const s = scene();
    const asked: number[] = [];
    class Placed extends Probe {
      override bannerTop(bannerH: number): number | null {
        asked.push(bannerH);
        return 250;
      }
    }
    const g = new Placed();
    const step = mini(() => g);
    step.start(s.ctx);
    step.update(DT, s.ctx);
    expect(asked).toEqual([]);
    g.result = 'won';
    step.update(DT, s.ctx);
    // PixelText is mocked 8 px tall: the banner is that plus its padding.
    expect(asked).toEqual([bannerHeight(8)]);
    step.resize!(430, 200, s.ctx);
    expect(asked).toEqual([bannerHeight(8), bannerHeight(8)]);
    expect(new Probe().bannerTop(20)).toBeNull();
  });
});

describe('the rough grade: a game that cannot be lost pays according to how it was played', () => {
  it('grades, pays and answers the retry by pure rules (systems/story/miniGrade.ts)', () => {
    expect(miniGrade(null)).toBe('clean');
    expect(miniGrade({ mistakes: 1, clean: 1, line: '' })).toBe('clean');
    expect(miniGrade({ mistakes: 0, clean: 0, line: '' })).toBe('clean');
    expect(miniGrade({ mistakes: 2, clean: 1, line: '' })).toBe('rough');
    expect(miniGrade({ mistakes: 1, clean: 0, line: '' })).toBe('rough');
    const o = { won: 'W', rough: 'R', lost: 'L' };
    expect(miniReward(o, 'won', 'clean')).toBe('W');
    expect(miniReward(o, 'won', 'rough')).toBe('R');
    expect(miniReward({ won: 'W' }, 'won', 'rough')).toBe('W');
    expect(miniReward(o, 'lost', 'clean')).toBe('L');
    expect(miniReward({ won: 'W' }, 'lost', 'clean')).toBeUndefined();
    expect(retryPick(1, 1)).toBe('retry');
    expect(retryPick(2, 1)).toBe('on');
    expect(retryPick(1, 0)).toBe('on');
  });

  it('a rough win earns `rough` and the report says so; a clean one (or no `rough`) earns `won`', () => {
    const play = (mistakes: number, opts: Parameters<typeof mini>[1]) => {
      const s = scene();
      const g = new Probe();
      g.measure = { mistakes, clean: 1, line: 'TWO SLIPS' };
      const step = mini(() => g, opts);
      step.start(s.ctx);
      g.result = 'won';
      while (step.update(DT, s.ctx) === 'running');
      expect(g.tallies).toBe(1);
      return { applied: s.applied, minis: s.minis() };
    };
    const opts = { won: { sentiment: 4 }, rough: { sentiment: 2 } };
    expect(play(2, opts)).toEqual({ applied: [{ sentiment: 2 }], minis: ['Probe:won(rough)'] });
    expect(play(1, opts)).toEqual({ applied: [{ sentiment: 4 }], minis: ['Probe:won'] });
    expect(play(2, { won: { sentiment: 4 } })).toEqual({ applied: [{ sentiment: 4 }], minis: ['Probe:won(rough)'] });
    // A lost game is never asked its tally.
    const s = scene();
    const g = new Probe();
    const step = mini(() => g, opts);
    step.start(s.ctx);
    g.result = 'lost';
    step.update(DT, s.ctx);
    expect(g.tallies).toBe(0);
  });

  it("a rough end's banner: a yellow frame, what went wrong and A SMALLER REWARD under the line, unless the game words it itself", () => {
    const end = (measure: MiniTally | null, result: MiniResult, own?: string) => {
      const s = scene();
      const asked: number[] = [];
      class Placed extends Probe {
        override bannerTop(bannerH: number): number | null {
          asked.push(bannerH);
          return null;
        }
      }
      const g = new Placed();
      g.measure = measure;
      if (own) g.ending.rough = own;
      const step = mini(() => g, { won: { sentiment: 4 }, rough: { sentiment: 2 } });
      step.start(s.ctx);
      g.result = result;
      step.update(DT, s.ctx);
      const b = inside(step).banner!;
      return { tone: b.tone, sub: b.subText, text: (b as unknown as { line: { text: string } }).line.text, asked };
    };
    const slips = { mistakes: 2, clean: 1, line: 'TWO SLIPS' };
    const rough = end(slips, 'won');
    expect(rough.tone).toBe('rough');
    expect(rough.text).toBe('ALONGSIDE!');
    expect(rough.sub).toBe(`TWO SLIPS\n${ROUGH_NOTE}`);
    expect(ROUGH_NOTE).toBe('A SMALLER REWARD');
    // PixelText is mocked 8 px tall whatever it holds: the line, the gap and the sub-lines.
    expect(rough.asked).toEqual([bannerHeight(8 + 3 + 8)]);
    expect(end(null, 'won')).toMatchObject({ tone: 'won', sub: '', text: 'ALONGSIDE!', asked: [bannerHeight(8)] });
    expect(end({ ...slips, mistakes: 1 }, 'won')).toMatchObject({ tone: 'won', sub: '' });
    expect(end(slips, 'lost')).toMatchObject({ tone: 'lost', sub: '', text: 'SWAMPED' });
    // The game's own rough line, alone on the yellow plate.
    expect(end(slips, 'won', 'IN ORDER, AT LAST')).toMatchObject({ tone: 'rough', sub: '', text: 'IN ORDER, AT LAST', asked: [bannerHeight(8)] });
    expect(end(null, 'won', 'IN ORDER, AT LAST')).toMatchObject({ tone: 'won', text: 'ALONGSIDE!' });
  });

  it('a sub-line adds its gap and height to the block, which is as wide as the wider of the two', () => {
    expect(bannerBlock({ w: 80, h: 8 }, null)).toEqual({ w: 80, h: 8 });
    expect(bannerBlock({ w: 80, h: 8 }, { w: 128, h: 18 })).toEqual({ w: 128, h: 8 + 3 + 18 });
    expect(bannerBlock({ w: 160, h: 18 }, { w: 128, h: 18 })).toEqual({ w: 160, h: 18 + 3 + 18 });
  });
});

describe('TRY AGAIN / GO ON: a lost game with a retry (the beat games)', () => {
  /** A step whose game (a new Probe from the factory each time) is lost at its first update. */
  function losing(opts: Parameters<typeof mini>[1] = { won: { sentiment: 4 }, lost: { sentiment: 1 } }, w = 216, h = 400) {
    const s = scene(w, h);
    const made: Probe[] = [];
    const step = mini(() => {
      const g = new Probe();
      g.retry = true;
      g.result = 'lost';
      made.push(g);
      return g;
    }, opts);
    step.start(s.ctx);
    return { s, step, made, choice: () => inside(step).choice };
  }
  /** Steps until the buttons take a pick (RETRY_DELAY s after the loss). */
  const toLive = (t: ReturnType<typeof losing>) => {
    while (!t.choice()!.live) expect(t.step.update(DT, t.s.ctx)).toBe('running');
  };

  it('lost, it applies nothing and waits: the banner alone, every key and tap dropped for RETRY_DELAY s', () => {
    const t = losing();
    expect(t.step.update(DT, t.s.ctx)).toBe('running');
    expect(t.s.applied).toEqual([]);
    expect(t.s.minis()).toEqual(['Probe:lost']);
    expect(t.s.sounds).toContain('empty');
    expect(inside(t.step).banner!.tone).toBe('lost');
    const c = t.choice()!;
    expect(c).not.toBeNull();
    expect(c.buttons.map((b) => b.id)).toEqual(['retry', 'on']);
    expect(c.buttons.map((b) => (b.t as unknown as { text: string }).text)).toEqual([RETRY_LABELS.retry, RETRY_LABELS.on]);
    expect(RETRY_LABELS).toEqual({ retry: 'TRY AGAIN', on: 'GO ON' });
    const [x, y] = middle(c.buttons[0]!);
    const [ox, oy] = middle(c.buttons[1]!);
    for (let k = 1; k * DT < STORY.MINI.RETRY_DELAY - 1e-9; k++) {
      t.s.input.trigger('confirm');
      t.s.input.pushTap(k % 2 ? x : ox, k % 2 ? y : oy);
      expect(t.step.update(DT, t.s.ctx)).toBe('running');
      expect(c.view.visible).toBe(false);
      expect(c.picker.cursor.current(2)).toBe(-1);
    }
    expect(t.made.length).toBe(1);
    expect(t.s.applied).toEqual([]);
    // Once the buttons show, nothing pressed during the wait is left over.
    expect(t.step.update(DT, t.s.ctx)).toBe('running');
    expect(c.live).toBe(true);
    expect(c.view.visible).toBe(true);
    expect(c.picker.cursor.current(2)).toBe(-1);
  });

  it('TRY AGAIN by the keys: the first confirm only lights it, the second plays a fresh game from its factory', () => {
    const t = losing();
    t.step.update(DT, t.s.ctx);
    toLive(t);
    t.s.input.trigger('confirm');
    expect(t.step.update(DT, t.s.ctx)).toBe('running');
    expect(t.choice()!.picker.cursor.current(2)).toBe(0);
    expect(t.made.length).toBe(1);
    const old = t.made[0]!;
    old.result = 'running';
    const spy = vi.spyOn(Math, 'random');
    t.s.input.trigger('confirm');
    expect(t.step.update(DT, t.s.ctx)).toBe('running');
    // One more draw: the fresh game's seed.
    expect(spy.mock.calls.length).toBe(1);
    spy.mockRestore();
    expect(t.made.length).toBe(2);
    const fresh = t.made[1]!;
    expect(old.root.destroyed).toBe(true);
    expect(old.ended).toBe(1);
    expect(fresh.starts).toBe(1);
    expect(fresh.redraws).toBe(1);
    expect(inside(t.step).choice).toBeNull();
    expect(inside(t.step).banner).toBeNull();
    expect(inside(t.step).game).toBe(fresh);
    expect(t.s.objectives).toEqual(['SPACE TO ROW', 'SPACE TO ROW']);
    expect(t.s.sounds).toContain('click');
    expect(t.s.applied).toEqual([]);
    fresh.result = 'running';
    t.step.update(DT, t.s.ctx);
    expect(fresh.updates).toBe(1);
    expect(old.updates).toBe(1);
  });

  it("keeps the stage's player off through the choice and the fresh game, and puts him back once the step stops", () => {
    const s = scene();
    const made: Probe[] = [];
    const step = mini(() => {
      const g = new Probe();
      g.retry = true;
      g.result = 'lost';
      g.hidesPlayer = true;
      made.push(g);
      return g;
    });
    step.start(s.ctx);
    step.update(DT, s.ctx);
    const c = () => inside(step).choice!;
    while (!c().live) step.update(DT, s.ctx);
    expect(s.player.offStage).toBe(true);
    // TRY AGAIN.
    s.input.trigger('confirm');
    step.update(DT, s.ctx);
    s.input.trigger('confirm');
    step.update(DT, s.ctx);
    expect(made.length).toBe(2);
    expect(s.player.offStage).toBe(true);
    // Lost again, GO ON.
    step.update(DT, s.ctx);
    while (!c().live) step.update(DT, s.ctx);
    const [x, y] = middle(c().buttons[1]!);
    s.input.pushTap(x, y);
    expect(step.update(DT, s.ctx)).toBe('done');
    step.stop!(s.ctx);
    expect(s.player.offStage).toBe(false);
  });

  it('GO ON by a tap: the lost effects, once, and the scene goes on', () => {
    const t = losing();
    t.step.update(DT, t.s.ctx);
    toLive(t);
    const [x, y] = middle(t.choice()!.buttons[1]!);
    t.s.input.pushTap(x, y);
    expect(t.step.update(DT, t.s.ctx)).toBe('done');
    expect(t.s.applied).toEqual([{ sentiment: 1 }]);
    expect(t.s.sounds).toContain('click');
    t.step.stop!(t.s.ctx);
    expect(t.s.applied).toEqual([{ sentiment: 1 }]);
    expect(t.made.length).toBe(1);
  });

  it('GO ON by the keys: an arrow shows the highlight on TRY AGAIN, the next moves it, a confirm picks', () => {
    const t = losing();
    t.step.update(DT, t.s.ctx);
    toLive(t);
    const c = t.choice()!;
    t.s.input.trigger('right');
    t.step.update(DT, t.s.ctx);
    expect(c.picker.cursor.current(2)).toBe(0);
    t.s.input.trigger('right');
    t.step.update(DT, t.s.ctx);
    expect(c.picker.cursor.current(2)).toBe(1);
    t.s.input.trigger('up');
    t.step.update(DT, t.s.ctx);
    expect(c.picker.cursor.current(2)).toBe(0);
    t.s.input.trigger('down');
    t.step.update(DT, t.s.ctx);
    expect(c.picker.cursor.current(2)).toBe(1);
    t.s.input.trigger('action');
    expect(t.step.update(DT, t.s.ctx)).toBe('done');
    expect(t.s.applied).toEqual([{ sentiment: 1 }]);
  });

  it('a finger put down before the buttons show picks nothing when it lifts; one put down after does', () => {
    const t = losing();
    t.step.update(DT, t.s.ctx);
    const c = t.choice()!;
    const [x, y] = middle(c.buttons[1]!);
    // Down during the wait (dropped with the rest), lifted once the buttons show.
    t.s.input.pushPress(x, y);
    t.step.update(DT, t.s.ctx);
    toLive(t);
    t.s.input.pushRelease(x, y);
    expect(t.step.update(DT, t.s.ctx)).toBe('running');
    t.s.input.pushRelease(x, y);
    expect(t.step.update(DT, t.s.ctx)).toBe('running');
    // Down after they showed, lifted steps later: it picks.
    t.s.input.pushPress(x, y);
    expect(t.step.update(DT, t.s.ctx)).toBe('running');
    t.step.update(DT, t.s.ctx);
    t.s.input.pushRelease(x, y);
    expect(t.step.update(DT, t.s.ctx)).toBe('done');
    expect(t.s.applied).toEqual([{ sentiment: 1 }]);
  });

  it('as many tries as the player likes, both buttons every time; never anything applied on TRY AGAIN', () => {
    const t = losing();
    for (let k = 0; k < 3; k++) {
      t.step.update(DT, t.s.ctx);
      toLive(t);
      expect(t.choice()!.buttons.map((b) => b.id)).toEqual(['retry', 'on']);
      const [x, y] = middle(t.choice()!.buttons[0]!);
      t.s.input.pushTap(x, y);
      expect(t.step.update(DT, t.s.ctx)).toBe('running');
    }
    expect(t.made.length).toBe(4);
    expect(t.s.minis()).toEqual(['Probe:lost', 'Probe:lost', 'Probe:lost']);
    expect(t.s.applied).toEqual([]);
  });

  it('stopped while it waits (RESTART, QUIT: the attempt is dropped; SKIP SCENE: settled first), the loss stands as GO ON, once', () => {
    const t = losing();
    t.step.update(DT, t.s.ctx);
    t.step.settle!(t.s.ctx);
    expect(t.s.applied).toEqual([{ sentiment: 1 }]);
    t.step.stop!(t.s.ctx);
    expect(t.s.applied).toEqual([{ sentiment: 1 }]);
    expect(t.made[0]!.ended).toBe(1);
  });

  it('the music stays down on every step of the choice', () => {
    const s = scene();
    const step = mini(() => {
      const g = new Probe();
      g.retry = true;
      g.hushMusic = true;
      g.result = 'lost';
      return g;
    });
    step.start(s.ctx);
    step.update(DT, s.ctx);
    const before = s.hushes();
    for (let k = 0; k < 120; k++) step.update(DT, s.ctx);
    expect(s.hushes()).toBe(before + 120);
  });

  it('the screen turned during the choice: the buttons under the banner, on the screen, under the HUD band', () => {
    const t = losing();
    t.step.update(DT, t.s.ctx);
    t.step.resize!(430, 200, t.s.ctx);
    const plate = inside(t.step).banner!.rect;
    const [a, b] = t.choice()!.buttons;
    for (const r of [a!, b!]) {
      expect(r.y).toBeGreaterThanOrEqual(plate.y + plate.h);
      expect(r.y).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(r.x).toBeGreaterThanOrEqual(0);
      expect(r.x + r.w).toBeLessThanOrEqual(430);
      expect(r.y + r.h).toBeLessThanOrEqual(200);
    }
    // Side by side sideways.
    expect(a!.y).toBe(b!.y);
    expect(a!.x + a!.w).toBeLessThan(b!.x);
  });

  it('the autopilot tries again after its first loss and goes on after the next, a while after the buttons show', () => {
    const t = losing();
    const p = new Autopilot(DEFAULT_POLICY);
    const twin = new Autopilot(DEFAULT_POLICY);
    const run = () => {
      p.beginStep(DT, t.s.ctx);
      t.step.pilot!(DT, t.s.ctx, p);
      return t.step.update(DT, t.s.ctx);
    };
    // First loss.
    run();
    let steps = 0;
    while (t.made.length === 1) {
      steps++;
      expect(run()).toBe('running');
      expect(steps).toBeLessThan(500);
    }
    const at = steps * DT;
    expect(at).toBeGreaterThanOrEqual(STORY.MINI.RETRY_DELAY + STORY.PILOT.RETRY_READ - 1e-9);
    expect(at).toBeLessThanOrEqual(STORY.MINI.RETRY_DELAY + STORY.PILOT.RETRY_READ + 2 * DT + 1e-9);
    // Second loss: GO ON.
    run();
    let status = 'running';
    for (steps = 0; status === 'running' && steps < 500; steps++) status = run();
    expect(status).toBe('done');
    expect(t.made.length).toBe(2);
    expect(t.s.minis()).toEqual(['Probe:lost', 'Probe:lost']);
    expect(t.s.applied).toEqual([{ sentiment: 1 }]);
    // It drew nothing from its random numbers for the choice.
    expect(p.random()).toBe(twin.random());
  });
});

describe('TRY AGAIN / GO ON laid out (ui/minigames/sideways.ts retryLayout)', () => {
  const SIZES: Array<[number, number]> = [
    [430, 200],
    [480, 216],
    [523, 235],
    [341, 211],
    [320, 198],
    [480, 270],
    [642, 270],
    [192, 310],
    [200, 430],
    [216, 400],
    [270, 437],
    [270, 643],
    // Narrower than any screen gives (DISPLAY.MIN_WIDTH): the narrowest known to fit.
    [180, 291],
    [187, 302],
  ];
  const overlap = (a: Rect, b: Rect) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;

  it('stand under the end banner (one, two or three lines), on the screen, apart, 16 px tall, TRY AGAIN on one line', () => {
    for (const [w, h] of SIZES) {
      const top = w > h ? SIDEWAYS_TOP : 0;
      for (const textH of [8, 18, 28]) {
        const banner = bannerRect(w, h, Math.min(232, bannerTextWidth(w)), textH);
        const [a, b] = retryLayout(w, h, banner);
        for (const r of [a, b]) {
          const at = `${w} x ${h}, ${textH}`;
          expect(r.x, at).toBeGreaterThanOrEqual(0);
          expect(r.x + r.w, at).toBeLessThanOrEqual(w);
          expect(r.y, at).toBeGreaterThanOrEqual(top);
          expect(r.y + r.h, at).toBeLessThanOrEqual(h - RETRY.EDGE);
          expect(r.h, at).toBe(16);
          expect(overlap(r, banner), at).toBe(false);
          // ButtonList.add wraps a label at w - 8: TRY AGAIN, 9 letters of 8 px.
          expect(r.w - 8, at).toBeGreaterThanOrEqual(8 * 'TRY AGAIN'.length);
          // Under the plate (the room above it is never needed at these sizes).
          expect(r.y, at).toBeGreaterThanOrEqual(banner.y + banner.h + RETRY.GAP);
        }
        expect(overlap(a, b), `${w} x ${h}`).toBe(false);
      }
    }
  });

  it('above the banner where the screen has no room under it', () => {
    const up = retryLayout(216, 400, { x: 20, y: 340, w: 176, h: 40 });
    expect(up[1].y + up[1].h + RETRY.GAP).toBe(340);
    const side = retryLayout(430, 200, { x: 20, y: 160, w: 390, h: 30 });
    expect(side[0].y + side[0].h + RETRY.GAP).toBe(160);
    expect(side[0].y).toBe(side[1].y);
  });
});
