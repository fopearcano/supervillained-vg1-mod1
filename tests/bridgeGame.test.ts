import { describe, expect, it, vi } from 'vitest';
import { DIFFICULTIES, STORY, type Difficulty } from '../src/config';
import { Input } from '../src/core/input';
import { BridgeGame, bridgeRoughLine } from '../src/story/minigames/bridge';
import { Autopilot } from '../src/story/pilot/autopilot';
import type { StoryScene } from '../src/story/engine/storyScene';
import { bridgeMistakes, tipAt, type BridgeConfig, type BridgeState } from '../src/systems/story/flyingBridge';
import { miniGrade } from '../src/systems/story/miniGrade';
import type { BridgeFrame } from '../src/ui/minigames/bridgeView';

// The board draws with Pixi and bakes its labels on a canvas; the glue needs neither: the view
// keeps the frames it is given and who it was dressed as.
vi.mock('../src/ui/minigames/bridgeView', async () => {
  const { Container } = await import('pixi.js');
  class BridgeView extends Container {
    readonly frames: BridgeFrame[] = [];
    readonly worn: string[] = [];
    wear(skin: string): void {
      this.worn.push(skin);
    }
    draw(f: BridgeFrame): void {
      this.frames.push(f);
    }
  }
  return { BridgeView };
});

const DT = 1 / 60;
const W = 216;
const H = 464;

/** The little of a StoryScene the bridge uses: input, sounds, notices, the costume, the notices' bottom. */
function scene(difficulty: Difficulty = 'knight', costume = (k: string) => k) {
  const input = new Input();
  const sounds: Array<{ name: string; volume?: number }> = [];
  const notices: string[] = [];
  const at = { noticesBottom: 0 };
  const ctx = {
    game: { input, difficulty, audio: { play: (name: string, o?: { volume?: number }) => sounds.push({ name, volume: o?.volume }) } },
    world: null,
    costume,
    notice: (text: string) => notices.push(text),
    get noticesBottom() {
      return at.noticesBottom;
    },
  } as unknown as StoryScene;
  return { ctx, input, sounds, notices, at };
}

/** What the tests read inside the game (its private fields, read the way the smoke test does). */
type Peek = { s: BridgeState; cfg: BridgeConfig; view: { frames: BridgeFrame[]; worn: string[] } };
const peek = (g: BridgeGame) => g as unknown as Peek;
const lastFrame = (g: BridgeGame) => peek(g).view.frames.at(-1)!;

function begin(ctx: StoryScene, seed = 7): BridgeGame {
  const g = new BridgeGame();
  g.seed(seed);
  g.layout(W, H);
  g.start(ctx);
  g.redraw();
  return g;
}

function step(g: BridgeGame, ctx: StoryScene) {
  g.time += DT;
  return g.update(DT, ctx);
}

/** Puts the sea one step before a moment a drop bites the left opening (the axe-man at the right one). */
function beforeBite(g: BridgeGame): void {
  const { s, cfg } = peek(g);
  s.axe = 2;
  s.axeT = 99;
  for (let t = 0; t < 60; t += DT) {
    const tip = tipAt(t + DT, cfg);
    if (tip.atTower && Math.abs(tip.x - cfg.OPENINGS[0]!) < cfg.BITE_X * 0.5) {
      s.t = t;
      return;
    }
  }
  throw new Error('no bite in a minute');
}

/** Held at the middle opening, no gust for a while. */
function held(g: BridgeGame): BridgeState {
  const { s } = peek(g);
  Object.assign(s, { phase: 'hold', bit: 1, needle: 0, gustT: 99 });
  return s;
}

describe('the flying bridge played (BridgeGame)', () => {
  it('drops where the finger goes down, judged at that step; a finger lifting drops nothing', () => {
    const a = scene();
    const g = begin(a.ctx);
    beforeBite(g);
    a.input.pushPress(W / 2, 300);
    step(g, a.ctx);
    expect(peek(g).s.phase).toBe('hold');
    expect(a.notices).toContain('THE BRIDGE BITES! HOLD HER THERE');

    const b = scene();
    const h = begin(b.ctx);
    beforeBite(h);
    b.input.pushRelease(W / 2, 300);
    step(h, b.ctx);
    expect(peek(h).s.phase).toBe('drop');
    expect(peek(h).s.lock).toBe(0);
  });

  it('drops on SPACE, ENTER, J, X, ACTION or UP, all at once counted once', () => {
    for (const action of ['confirm', 'action', 'pee', 'up'] as const) {
      const a = scene();
      const g = begin(a.ctx);
      beforeBite(g);
      a.input.trigger(action);
      step(g, a.ctx);
      expect(peek(g).s.phase, action).toBe('hold');
    }
    // Space (pee + confirm) and UP in one step: one drop, nothing left over for the next (past
    // the opening guard, in the trough: a miss).
    const a = scene();
    const g = begin(a.ctx);
    peek(g).s.t = 0.5;
    a.input.trigger('pee');
    a.input.trigger('confirm');
    a.input.trigger('up');
    step(g, a.ctx);
    expect(peek(g).s.lock).toBe(STORY.BRIDGE.RECOIL);
    expect(peek(g).s.misses).toBe(1);
    for (const k of ['confirm', 'pee', 'up', 'action'] as const) expect(a.input.consume(k)).toBe(false);
  });

  it('presses in its first CHOICE_GUARD s (meant for the card before it) drop nothing, and are not kept', () => {
    const a = scene();
    const g = begin(a.ctx);
    a.input.pushPress(W / 2, 300);
    a.input.trigger('action');
    step(g, a.ctx);
    expect([peek(g).s.lock, peek(g).s.misses]).toEqual([0, 0]);
    expect(a.input.consume('action')).toBe(false);
    expect(a.input.consumePresses()).toEqual([]);
    // To the end of the guard, a press drops nothing; past it, the same press is a drop.
    while (peek(g).s.t + DT < STORY.CHOICE_GUARD) {
      a.input.trigger('action');
      step(g, a.ctx);
    }
    expect(peek(g).s.misses).toBe(0);
    for (let k = 0; k < 2; k++) {
      a.input.trigger('action');
      step(g, a.ctx);
    }
    expect(peek(g).s.misses).toBe(1);
  });

  it('a miss shows on the board (why, and its wait), not as a notice; a miss in a row says STEADY! with a dull sound', () => {
    const a = scene();
    const g = begin(a.ctx);
    peek(g).s.t = 0.5;
    a.input.trigger('action');
    step(g, a.ctx);
    expect(a.notices).toEqual([]);
    expect(lastFrame(g)).toMatchObject({ cause: 'air', streak: 1 });
    expect(lastFrame(g).lockMax).toBeCloseTo(STORY.BRIDGE.AXE_RECOIL + STORY.BRIDGE.MASH_MAX, 9);
    expect(lastFrame(g).lock).toBe(STORY.BRIDGE.RECOIL);
    expect(a.sounds.map((x) => x.name)).not.toContain('empty');
    while (peek(g).s.lock > 0) step(g, a.ctx);
    a.input.trigger('action');
    step(g, a.ctx);
    expect(peek(g).s.streak).toBe(2);
    expect(lastFrame(g)).toMatchObject({ cause: 'air', streak: 2 });
    expect(peek(g).s.lock).toBeCloseTo(STORY.BRIDGE.RECOIL + STORY.BRIDGE.MASH_STEP, 9);
    expect(a.sounds.map((x) => x.name)).toContain('empty');
    expect(a.notices).toEqual([]);
  });

  it('a tear makes no notice either: the bar says TORN! (its cause), with the hurt sound', () => {
    const a = scene();
    const g = begin(a.ctx);
    const s = held(g);
    let k = 0;
    for (; k < 200 && s.phase === 'hold'; k++) {
      s.needle = STORY.BRIDGE.TEAR + 0.1;
      step(g, a.ctx);
    }
    expect(s.phase).toBe('drop');
    expect(a.notices).toEqual([]);
    expect(a.sounds.map((x) => x.name)).toContain('hurt');
    expect(lastFrame(g)).toMatchObject({ cause: 'tore', lock: STORY.BRIDGE.RECOIL });
    expect(bridgeMistakes(s)).toBe(1);
  });

  it('its measure: the misses and the tears; more than STORY.BRIDGE.CLEAN of them is rough', () => {
    const g = begin(scene().ctx);
    const s = peek(g).s;
    expect(g.tally()).toEqual({ mistakes: 0, clean: STORY.BRIDGE.CLEAN, line: bridgeRoughLine(0) });
    expect(STORY.BRIDGE.CLEAN).toBe(1);
    s.misses = 1;
    expect(miniGrade(g.tally())).toBe('clean');
    s.tears = 1;
    expect(g.tally()).toMatchObject({ mistakes: 2, line: 'MISSED TWICE' });
    expect(miniGrade(g.tally())).toBe('rough');
    s.misses = 5;
    expect(g.tally().line).toBe('MISSED 6 TIMES');
    // One line of the end's banner at the narrowest view (MiniTally.line).
    for (let n = STORY.BRIDGE.CLEAN + 1; n <= 99; n++) expect(bridgeRoughLine(n).length, String(n)).toBeLessThanOrEqual(18);
  });

  it('before the drop the ropes have nothing to haul: the arrows and the sides make no sound and move nothing', () => {
    const a = scene();
    const g = begin(a.ctx);
    a.input.trigger('left');
    a.input.trigger('right');
    step(g, a.ctx);
    expect(a.sounds.filter((s) => s.name === 'click')).toEqual([]);
    expect(lastFrame(g).lean).toBe(0);
    // Not kept for later either: held next step, nothing hauls.
    held(g);
    step(g, a.ctx);
    expect(a.sounds.filter((s) => s.name === 'click')).toEqual([]);
  });

  it('held, a finger down on a side third or an arrow hauls that rope, with a click and a turn toward it', () => {
    const a = scene();
    const g = begin(a.ctx);
    const s = held(g);
    s.t = 0;
    a.input.pushPress(10, 400);
    step(g, a.ctx);
    const roll = STORY.BRIDGE.ROLL * Math.sin(STORY.BRIDGE.ROLL_RATE * DT) * DT;
    expect(s.needle).toBeCloseTo(-STORY.BRIDGE.NUDGE + roll, 6);
    expect(a.sounds.some((x) => x.name === 'click')).toBe(true);
    expect(lastFrame(g).lean).toBe(-1);
    // The middle third hauls nothing.
    const before = s.needle;
    a.input.pushPress(W / 2, 400);
    step(g, a.ctx);
    expect(Math.abs(s.needle - before)).toBeLessThan(0.02);
    // He turns back once HAUL_LEAN is over.
    for (let k = 0; k < Math.ceil(STORY.BRIDGE.HAUL_LEAN / DT) + 1; k++) step(g, a.ctx);
    expect(lastFrame(g).lean).toBe(0);
    a.input.trigger('right');
    step(g, a.ctx);
    expect(lastFrame(g).lean).toBe(1);
  });

  it("dresses the one at the ropes in Zampano's dream costume, for whoever is played", () => {
    const a = scene('knight', (k) => (k === 'zampanoKnight' ? 'sbrimbrulonKnight' : k));
    const g = begin(a.ctx);
    expect(peek(g).view.worn).toEqual(['sbrimbrulonKnight']);
    expect(lastFrame(g).skin).toBe('sbrimbrulonKnight');
    expect(lastFrame(begin(scene().ctx)).skin).toBe('zampanoKnight');
  });

  it('draws a first frame on start, and redraw draws the same state again without reading input or changing it', () => {
    const a = scene();
    const g = begin(a.ctx);
    expect(peek(g).view.frames).toHaveLength(1);
    a.at.noticesBottom = 130;
    g.touch = true;
    step(g, a.ctx);
    const f = lastFrame(g);
    expect(f.clearTop).toBe(130);
    expect(f.touch).toBe(true);
    expect(f.needleMax).toBe(STORY.BRIDGE.NEEDLE_MAX);
    const s = { ...peek(g).s };
    a.input.trigger('action');
    a.input.pushPress(W / 2, 300);
    g.redraw();
    expect(lastFrame(g)).toEqual(f);
    expect(peek(g).s).toEqual(s);
    expect(a.input.consume('action')).toBe(true);
    expect(a.input.consumePresses()).toHaveLength(1);
  });

  it('cannot be lost; once everyone is over it is won, with the line its banner shows', () => {
    const g = new BridgeGame();
    expect(g.ending).toEqual({ won: 'THE BRIDGE HOLDS', lost: '' });
    expect(g.ending.won.length).toBeLessThanOrEqual(24);
    expect(g.keyObjective).toBe('');
    const a = scene();
    const h = begin(a.ctx);
    const s = held(h);
    s.crossed = STORY.BRIDGE.CROSSERS - 1;
    s.crossT = STORY.BRIDGE.CROSS_EACH - DT / 2;
    a.sounds.length = 0;
    expect(step(h, a.ctx)).toBe('won');
    expect(a.notices.at(-1)).toBe('THEY LASH THE SHIP TO THE TOWER');
    // The last man over plays no coin: the end's star (MiniGameStep, the same step) is his sound.
    expect(a.sounds.map((x) => x.name)).not.toContain('coin');
  });

  for (const difficulty of DIFFICULTIES) {
    for (const skill of [0.4, 1]) {
      it(`the autopilot gets everyone over at ${difficulty}, skill ${skill}`, () => {
        const a = scene(difficulty);
        const g = begin(a.ctx, 11);
        const p = new Autopilot({ choice: 'first', skill, ending: 'knight', seed: 3 });
        let r = 'running';
        let k = 0;
        for (; k < 60 * 180 && r === 'running'; k++) {
          p.beginStep(DT, a.ctx);
          g.pilot(DT, a.ctx, p);
          r = step(g, a.ctx);
        }
        expect(r).toBe('won');
        expect(peek(g).s.crossed).toBe(STORY.BRIDGE.CROSSERS);
      });
    }
  }

  it('the autopilot never mashes the drop and plays a clean bridge (the playtest keeps its rewards)', () => {
    let games = 0;
    let clean = 0;
    let maxStreak = 0;
    for (const difficulty of DIFFICULTIES) {
      for (const skill of [0.4, 0.7, 1]) {
        for (let seed = 1; seed <= 20; seed++) {
          const a = scene(difficulty);
          const g = begin(a.ctx, 100 + seed);
          const p = new Autopilot({ choice: 'first', skill, ending: 'knight', seed });
          let r = 'running';
          for (let k = 0; k < 60 * 180 && r === 'running'; k++) {
            p.beginStep(DT, a.ctx);
            g.pilot(DT, a.ctx, p);
            r = step(g, a.ctx);
            maxStreak = Math.max(maxStreak, peek(g).s.streak);
          }
          expect(r, `${difficulty} ${skill} ${seed}`).toBe('won');
          games++;
          if (bridgeMistakes(peek(g).s) <= STORY.BRIDGE.CLEAN) clean++;
        }
      }
    }
    expect(maxStreak).toBeLessThanOrEqual(1);
    expect(clean / games).toBeGreaterThanOrEqual(0.95);
  });
});
