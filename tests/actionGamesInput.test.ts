import { describe, expect, it, vi } from 'vitest';
import { SIDEWAYS_HUD } from '../src/ui/story/storyHudLayout';
import { DIFFICULTIES, STORY, type Difficulty } from '../src/config';
import { Input } from '../src/core/input';
import type { StoryScene } from '../src/story/engine/storyScene';
import { Autopilot } from '../src/story/pilot/autopilot';
import { dreamCostume } from '../src/systems/campaign/costumes';
import { BoatGame, LaddersGame, TugGame, type BoatOptions } from '../src/story/minigames/action';
import type { MiniGame } from '../src/story/minigames/miniGame';
import type { BoatFrame } from '../src/ui/minigames/boatView';
import type { LaddersFrame } from '../src/ui/minigames/laddersView';
import { LADDER_ROOM, LADDER_SIDE, LADDER_STEP, laddersSideways } from '../src/ui/minigames/sideways';

/**
 * The action games read a finger where it goes down (Input.consumePresses) and the keys, and draw
 * through their views: the views are stood in for here (what they are made with and the frames they
 * are given), so only the glue between the input, the rules and the board is played.
 */
const seen = vi.hoisted(() => ({
  made: [] as Array<{ view: string; args: unknown[] }>,
  ladders: [] as unknown[],
  tug: [] as unknown[][],
  boat: [] as unknown[],
}));
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    readonly position = { set: () => {} };
    addChild(): void {}
    destroy(): void {}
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
vi.mock('../src/ui/minigames/laddersView', () => ({
  LaddersView: class {
    constructor(...args: unknown[]) {
      seen.made.push({ view: 'ladders', args });
    }
    draw(f: unknown): void {
      seen.ladders.push(f);
    }
  },
}));
vi.mock('../src/ui/minigames/tugView', () => ({
  TugView: class {
    constructor(...args: unknown[]) {
      seen.made.push({ view: 'tug', args });
    }
    draw(...args: unknown[]): void {
      seen.tug.push(args);
    }
  },
}));
vi.mock('../src/ui/minigames/boatView', () => ({
  BoatView: class {
    constructor(...args: unknown[]) {
      seen.made.push({ view: 'boat', args });
    }
    draw(f: unknown): void {
      seen.boat.push(f);
    }
  },
}));

const DT = 1 / 60;

/** The little of a StoryScene the action games use; `played`: the dog played (`?as=`). */
function scene(played = 'zampanoKnight', difficulty: Difficulty = 'knight') {
  const input = new Input();
  const notices: string[] = [];
  const sounds: string[] = [];
  const ctx = {
    game: { input, audio: { play: (s: string) => sounds.push(s) }, difficulty },
    hud: { bottom: 40 },
    world: null,
    chapter: { number: 4 },
    playAs: 'zampano',
    costume: (key: string) => (key === 'zampanoKnight' ? played : key),
    dress: (who: string) => dreamCostume(who, 4, 'zampano'),
    notice: (t: string) => notices.push(t),
    shake: () => {},
  } as unknown as StoryScene;
  return { ctx, input, notices, sounds };
}

function play<G extends MiniGame>(game: G, w: number, h: number, ctx: StoryScene): G {
  game.layout(w, h);
  game.seed(1);
  game.start(ctx);
  game.redraw();
  return game;
}

/** One step, as MiniGameStep runs it. */
function step(game: MiniGame, ctx: StoryScene, input: Input): void {
  input.update(DT);
  game.time += DT;
  game.update(DT, ctx);
}

type Peek = { s: { lane: number; rung: number; pos: number; progress: number; water: number } };
const peek = (g: MiniGame) => (g as unknown as Peek).s;
const last = <T>(list: unknown[]) => list[list.length - 1] as T;

const LADDERS = { rungs: 99, objective: 'CLIMB THE LADDER, AVOID THE STONES', won: 'UP AND OVER!' };
const TUG = { objective: 'HOLD HIM', label: { touch: 'MASH!', keys: 'SPACE!' }, lost: 'HE WRIGGLES FREE', friend: 'confusioneKnight' as const };
const BOAT: BoatOptions = { objective: 'EASE THE SKIFF ALONGSIDE', won: 'ALONGSIDE!', mate: 'watson' };

describe('the ladders by touch and by keys', () => {
  for (const [w, h] of [
    [216, 400],
    [430, 200],
    [341, 211],
    [320, 198],
  ] as const) {
    it(`a press in the middle climbs, on either side it changes ladder, at ${w} x ${h}`, () => {
      const { ctx, input } = scene();
      const g = play(new LaddersGame(LADDERS), w, h, ctx);
      input.pushPress(w / 2, h - 20);
      step(g, ctx, input);
      expect(peek(g).rung).toBe(1);
      expect(peek(g).lane).toBe(1);
      input.pushPress(w * LADDER_SIDE - 4, h - 20);
      step(g, ctx, input);
      expect(peek(g).lane).toBe(0);
      // An automation tap is a press too (the autopilot, the scripts).
      input.pushTap(w * (1 - LADDER_SIDE) + 4, h - 20);
      step(g, ctx, input);
      expect(peek(g).lane).toBe(1);
      input.pushPress(w - 2, 10);
      step(g, ctx, input);
      expect(peek(g).lane).toBe(2);
      expect(peek(g).rung).toBe(1);
      if (w > h) {
        // Sideways the bar's zones are where the presses land: the middle one climbs.
        const [, mid] = laddersSideways(w, h).zones;
        for (let k = 0; k < 10; k++) step(g, ctx, input);
        input.pushPress(mid.x + 2, mid.y + 2);
        step(g, ctx, input);
        expect(peek(g).rung).toBe(2);
      }
    });
  }

  it('Space and UP pressed in the same step climb one rung, and nothing is left queued', () => {
    const { ctx, input } = scene();
    const g = play(new LaddersGame(LADDERS), 216, 400, ctx);
    input.trigger('confirm');
    input.trigger('pee');
    input.trigger('up');
    step(g, ctx, input);
    expect(peek(g).rung).toBe(1);
    for (const left of ['confirm', 'pee', 'up', 'action'] as const) expect(input.consume(left), left).toBe(false);
    for (let k = 0; k < Math.ceil(STORY.LADDERS.CLIMB_GAP / DT) + 4; k++) step(g, ctx, input);
    expect(peek(g).rung).toBe(1);
    input.trigger('left');
    step(g, ctx, input);
    expect(peek(g).lane).toBe(0);
    input.trigger('right');
    input.trigger('right');
    step(g, ctx, input);
    expect(peek(g).lane).toBe(1);
  });

  it('draws its first frame at once, from its state alone, worded for the input in use, the band under the HUD upright', () => {
    seen.ladders.length = 0;
    const { ctx, input } = scene();
    const g = play(new LaddersGame(LADDERS), 216, 400, ctx);
    expect(seen.ladders).toHaveLength(1);
    const first = last<LaddersFrame>(seen.ladders);
    expect(first.touch).toBe(false);
    // The HUD ends at 40 here, above the meters' column on the right: the band clears the meters.
    const under = Math.max(40, SIDEWAYS_HUD.METERS_BOTTOM);
    expect(first.layout.cover).toBe(under + 8);
    expect(first.layout.warnY).toBe(under + 2);
    // He stands at most LADDER_ROOM rungs under the band (256 here, not h - 70).
    expect(first.layout.base).toBe(Math.min(400 - 70, under + 8 + LADDER_ROOM * LADDER_STEP));
    expect(first.layout.base).toBe(256);
    g.touch = true;
    g.redraw();
    g.redraw();
    expect(last<LaddersFrame>(seen.ladders).touch).toBe(true);
    expect({ ...last<LaddersFrame>(seen.ladders), touch: false }).toEqual(first);
    step(g, ctx, input);
    expect(seen.ladders).toHaveLength(4);
  });
});

describe('the tug and the boat by touch and by keys', () => {
  it('the tug: a press anywhere pulls back, and so does Space or UP (once a step)', () => {
    const { ctx, input } = scene();
    const pulled = play(new TugGame(TUG), 216, 400, ctx);
    const idle = play(new TugGame(TUG), 216, 400, scene().ctx);
    const quiet = scene();
    input.pushPress(30, 300);
    input.pushPress(180, 40);
    step(pulled, ctx, input);
    step(idle, quiet.ctx, quiet.input);
    expect(peek(idle).pos - peek(pulled).pos).toBeCloseTo(2 * STORY.TUG.PULL, 9);
    input.trigger('up');
    input.trigger('confirm');
    step(pulled, ctx, input);
    step(idle, quiet.ctx, quiet.input);
    expect(peek(idle).pos - peek(pulled).pos).toBeCloseTo(3 * STORY.TUG.PULL, 9);
    // The caption is worded for the input in use.
    expect(last<unknown[]>(seen.tug)[5]).toBe(false);
    pulled.touch = true;
    pulled.redraw();
    expect(last<unknown[]>(seen.tug)[5]).toBe(true);
  });

  it('the boat: a press anywhere is a stroke, a second one too soon puts water in, UP strokes too', () => {
    const { ctx, input, notices } = scene();
    const g = play(new BoatGame(BOAT), 430, 200, ctx);
    input.pushPress(100, 100);
    step(g, ctx, input);
    expect(peek(g).progress).toBeCloseTo(STORY.BOAT.STROKE, 9);
    input.pushTap(300, 150);
    step(g, ctx, input);
    expect(peek(g).water).toBeGreaterThan(0);
    expect(notices).toContain('TOO FAST: WATER IN THE BOAT');
    for (let k = 0; k < Math.ceil(STORY.BOAT.MIN_GAP / DT) + 1; k++) step(g, ctx, input);
    expect(last<BoatFrame>(seen.boat).ready).toBe(true);
    input.trigger('up');
    step(g, ctx, input);
    expect(peek(g).progress).toBeCloseTo(2 * STORY.BOAT.STROKE, 9);
    expect(last<BoatFrame>(seen.boat).ready).toBe(false);
  });

  it('every board is dressed as the dog played, and the boat takes its mate as the stage dresses him', () => {
    seen.made.length = 0;
    const { ctx } = scene('sbrimbrulonKnight');
    play(new LaddersGame(LADDERS), 216, 400, ctx);
    play(new TugGame(TUG), 216, 400, ctx);
    play(new BoatGame(BOAT), 216, 400, ctx);
    expect(seen.made.map((m) => [m.view, m.args[0]])).toEqual([
      ['ladders', 'sbrimbrulonKnight'],
      ['tug', 'sbrimbrulonKnight'],
      ['boat', 'sbrimbrulonKnight'],
    ]);
    expect(seen.made[2]!.args[1]).toBe('watsonKnight');
  });
});

describe('the autopilot plays them as the playtest needs', () => {
  /** Plays `game` with the autopilot (as StoryScene: the pilot presses, then the step runs): the result and the seconds it took. */
  function autoplay(game: MiniGame, w: number, h: number, skill: number, difficulty: Difficulty): [string, number] {
    const { ctx, input } = scene('zampanoKnight', difficulty);
    play(game, w, h, ctx);
    const p = new Autopilot({ choice: 'first', skill, ending: 'knight', seed: 3 });
    for (let k = 1; k < 60 * 90; k++) {
      p.beginStep(DT, ctx);
      game.pilot!(DT, ctx, p);
      input.update(DT);
      game.time += DT;
      const r = game.update(DT, ctx);
      if (r !== 'running') return [r, k * DT];
    }
    return ['running', 90];
  }

  it('wins the ladders and the boat and loses the tug, upright and sideways, at every difficulty and skill', () => {
    for (const d of DIFFICULTIES) {
      for (const skill of [0, 1]) {
        for (const [w, h] of [
          [200, 430],
          [430, 200],
        ] as const) {
          const at = `${d} ${skill} ${w} x ${h}`;
          const ladders = autoplay(new LaddersGame(LADDERS), w, h, skill, d);
          expect(ladders[0], at).toBe('won');
          expect(ladders[1], at).toBeLessThan(60);
          expect(autoplay(new BoatGame(BOAT), w, h, skill, d)[0], at).toBe('won');
          const tug = autoplay(new TugGame(TUG), w, h, skill, d);
          expect(tug[0], at).toBe('lost');
          expect(tug[1], at).toBeLessThan(20);
        }
      }
    }
  });

  it('5.2 is a real climb: 99 rungs at five a second at the most, about 20 to 35 s', () => {
    for (const skill of [0.4, 0.7, 1]) {
      const [result, seconds] = autoplay(new LaddersGame(LADDERS), 200, 430, skill, 'knight');
      expect(result, `${skill}`).toBe('won');
      // Never under 98 gaps of CLIMB_GAP (whole steps) and the first press.
      expect(seconds, `${skill}`).toBeGreaterThanOrEqual((98 * Math.ceil(STORY.LADDERS.CLIMB_GAP / DT - 1e-9) + 1) * DT - 1e-9);
      expect(seconds, `${skill}`).toBeGreaterThan(15);
      expect(seconds, `${skill}`).toBeLessThan(35);
    }
  });
});
