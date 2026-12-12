import { describe, expect, it, vi } from 'vitest';
import { STORY } from '../src/config';
import { Input } from '../src/core/input';
import type { StoryScene } from '../src/story/engine/storyScene';
import { MiniGame, mini, objectiveFor, type MiniResult } from '../src/story/minigames/miniGame';
import { bannerHeight, bannerRect, bannerTextWidth } from '../src/ui/minigames/resultBanner';
import { SIDEWAYS_TOP } from '../src/ui/minigames/sideways';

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
    textWidth = 80;
    textHeight = 8;
    readonly position = { set: () => {} };
    setOrigin(): this {
      return this;
    }
    setText(): this {
      return this;
    }
    setStyle(): this {
      return this;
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
  constructor() {
    super();
    this.objective = 'TAP TO ROW';
    this.keyObjective = 'SPACE TO ROW';
    this.ending.won = 'ALONGSIDE!';
    this.ending.lost = 'SWAMPED';
  }
  start(): void {
    this.starts++;
  }
  update(): MiniResult {
    this.updates++;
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
function scene() {
  const input = new Input();
  const objectives: string[] = [];
  const applied: unknown[] = [];
  const sounds: string[] = [];
  let hushes = 0;
  let controlsOff = 0;
  const stageLayer = { visible: true };
  const ctx = {
    w: 216,
    h: 400,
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
  return { ctx, input, objectives, applied, sounds, stageLayer, hushes: () => hushes, controlsOff: () => controlsOff };
}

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

  it('applies the result at once, then holds the board for the outro before the scene goes on', () => {
    const s = scene();
    const g = new Probe();
    const step = mini(() => g, { won: { sentiment: 4 }, lost: { sentiment: 1 } });
    step.start(s.ctx);
    g.result = 'won';
    expect(step.update(DT, s.ctx)).toBe('running');
    expect(s.applied).toEqual([{ sentiment: 4 }]);
    expect((s.ctx.metrics as { minis: string[] }).minis).toEqual(['Probe:won']);
    expect(s.sounds).toContain('star');
    const updates = g.updates;
    let frames = 1;
    while (step.update(DT, s.ctx) === 'running') frames++;
    // Held OUTRO s, the game not updated meanwhile, the effects applied once.
    expect(frames * DT).toBeCloseTo(STORY.MINI.OUTRO, 1);
    expect(g.updates).toBe(updates);
    expect(s.applied.length).toBe(1);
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

  it('a lost game applies its lost effects', () => {
    const s = scene();
    const g = new Probe();
    const step = mini(() => g, { won: { sentiment: 4 }, lost: { sentiment: 1 } });
    step.start(s.ctx);
    g.result = 'lost';
    step.update(DT, s.ctx);
    expect(s.applied).toEqual([{ sentiment: 1 }]);
    expect(s.sounds).toContain('empty');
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
