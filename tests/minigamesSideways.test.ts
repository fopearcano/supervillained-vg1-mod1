import { describe, expect, it, vi } from 'vitest';
import { Input } from '../src/core/input';
import { DIFFICULTY, STORY } from '../src/config';
import {
  boatSideways,
  BRIDGE_HILL_TOP,
  bridgeSideways,
  columns,
  gridRows,
  LADDER_ROOM,
  LADDER_SIDE,
  LADDER_WARN_H,
  laddersRungY,
  laddersSideways,
  letterSideways,
  RHYTHM_BANNER,
  RHYTHM_CUE_HALF,
  RHYTHM_FIGURE,
  RHYTHM_FRAME_HALF,
  rhythmSideways,
  rhythmTitleClear,
  laddersViewTop,
  rumourSideways,
  SIDEWAYS_TOP,
  SKIFF_W,
  TUG_ART_TOP,
  tugSideways,
  type Rect,
} from '../src/ui/minigames/sideways';
import { LetterGame, RumourGame } from '../src/story/minigames/words';
import { mini, type MiniGame } from '../src/story/minigames/miniGame';
import type { StepStatus } from '../src/story/engine/step';
import type { StoryScene } from '../src/story/engine/storyScene';
import { bannerHeight, bannerTextWidth, type ResultBanner } from '../src/ui/minigames/resultBanner';
import { UPRIGHT_NOTICE_TOP } from '../src/ui/hud/noticeStack';
import { SIDEWAYS_HUD } from '../src/ui/story/storyHudLayout';

// The word games draw with Pixi and bake their labels on a canvas; the layout needs neither, only
// how tall a wrapped label stands (8 px glyphs, as the pixel font's).
vi.mock('pixi.js', () => {
  class Graphics {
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
  class Container {
    addChild(): void {}
    destroy(): void {}
  }
  return { Graphics, Container };
});
// The pixel font's glyphs: 8 px a letter and a line (Press Start 2P at 8 px).
vi.mock('../src/core/render/text/pixelFont', () => ({ pixelFont: () => ({ advance: 8, cellH: 8 }) }));
vi.mock('../src/core/render/text/pixelText', () => {
  /** Word wrap at `max` characters a line (0: no wrap), as the pixel font does. */
  const wrap = (text: string, max: number): string[] => {
    const out: string[] = [];
    for (const para of text.split('\n')) {
      let line = '';
      for (const word of para.split(' ')) {
        const next = line ? `${line} ${word}` : word;
        if (max > 0 && next.length > max && line) {
          out.push(line);
          line = word;
        } else line = next;
      }
      out.push(line);
    }
    return out;
  };
  return {
    PixelText: class {
      textHeight = 8;
      textWidth = 0;
      visible = true;
      readonly position = { set: () => {} };
      private text: string;
      private st: { maxWidth: number; lineGap: number };
      constructor(text = '', style: { maxWidth?: number; lineGap?: number } = {}) {
        this.text = text;
        this.st = { maxWidth: style.maxWidth ?? 0, lineGap: style.lineGap ?? 2 };
        this.measure();
      }
      private measure(): void {
        const lines = wrap(this.text, this.st.maxWidth > 0 ? Math.floor(this.st.maxWidth / 8) : 0);
        this.textHeight = lines.length * 8 + (lines.length - 1) * this.st.lineGap;
        this.textWidth = Math.max(...lines.map((l) => l.length * 8));
      }
      setOrigin(): this {
        return this;
      }
      setText(text: string): this {
        this.text = text;
        this.measure();
        return this;
      }
      setStyle(style: { maxWidth?: number; lineGap?: number }): this {
        this.st = { ...this.st, ...style };
        this.measure();
        return this;
      }
      destroy(): void {}
    },
  };
});

/**
 * The sideways views: the default capture, a Pixel 7, the widest phone, a 4:3 tablet, a 16:10 one
 * (the smallest tablet), then the tallest (270: an old 384-px Android at 1.5, 480 x 270, and the
 * widest a turned screen gives at that height, 642 x 270; core/app/display.ts).
 */
const SIZES: Array<[number, number]> = [
  [430, 200],
  [480, 216],
  [523, 235],
  [341, 211],
  [320, 198],
  [480, 270],
  [642, 270],
];

/** The farthest a beat game's cue goes past the hit frame unjudged: its widest window (SQUIRE) at CUE_SPEED. */
const MAX_PAST = STORY.RHYTHM.WINDOW * Math.max(...Object.values(DIFFICULTY.LEVELS).map((l) => l.RHYTHM_WINDOW)) * STORY.RHYTHM.CUE_SPEED;

const inside = (r: Rect, w: number, h: number, top = SIDEWAYS_TOP) => r.x >= 0 && r.y >= top && r.x + r.w <= w && r.y + r.h <= h;
const overlap = (a: Rect, b: Rect) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;

describe('mini-games sideways: geometry', () => {
  it('lays columns side by side across the width, and grid rows as tall as their tallest button', () => {
    expect(columns(8, 414, 2, 6)).toEqual([
      { x: 8, w: 204 },
      { x: 218, w: 204 },
    ]);
    const odd = columns(8, 325, 2, 6);
    expect(odd[1]!.x + odd[1]!.w).toBe(333);
    expect(gridRows([16, 26, 16, 16, 26], 2, 100, 4)).toEqual([
      { y: 100, h: 26 },
      { y: 100, h: 26 },
      { y: 130, h: 16 },
      { y: 130, h: 16 },
      { y: 150, h: 26 },
    ]);
  });

  for (const [w, h] of SIZES) {
    it(`fits every board under the HUD at ${w} x ${h}`, () => {
      {
        const r = rhythmSideways(w, h);
        const box = r.box;
        expect(inside(box, w, h)).toBe(true);
        expect([r.dx, r.dy]).toEqual([1, 0]);
        // The track as long as the longest one (the first cue enters at its far end whichever way
        // the phone is held: STORY.RHYTHM.START_DELAY), hit frame (24 px, 3 more when it pulses)
        // and cues inside the box; a cue missed goes past the frame no farther than its widest window.
        expect(r.track).toBe(STORY.RHYTHM.TRACK);
        expect(r.hitX - RHYTHM_FRAME_HALF).toBeGreaterThanOrEqual(box.x + 8);
        expect(r.hitX + r.track + RHYTHM_CUE_HALF).toBeLessThanOrEqual(box.x + box.w - 8);
        expect(r.hitX - MAX_PAST - RHYTHM_CUE_HALF).toBeGreaterThanOrEqual(box.x + 2);
        // Title, score, the frame's bar (18 px over the track), the status and the hint, top to bottom inside the box.
        expect(r.titleY).toBeGreaterThanOrEqual(box.y + 2);
        expect(r.scoreY).toBeGreaterThanOrEqual(r.titleY + 10);
        expect(r.hitY - 18).toBeGreaterThan(r.scoreY + 8);
        expect(r.statusY - 4).toBeGreaterThan(r.hitY + 18);
        expect(r.hintY - 4).toBeGreaterThan(r.statusY + 4);
        expect(r.hintY + 4).toBeLessThan(box.y + box.h - 2);
        expect(r.statusW).toBeLessThanOrEqual(box.w - 8);
        // The banners: beside the title and the score, above the frame's bar, inside the box.
        expect(r.tearBand).toBeGreaterThanOrEqual(0);
        expect(r.tearTop).toBeGreaterThanOrEqual(box.y + 2);
        expect(r.tearTop + RHYTHM_BANNER.H).toBeLessThanOrEqual(r.tearFloor);
        expect(r.tearFloor).toBeLessThan(r.hitY - 18);
        const [left, right] = r.tearZones;
        expect(left.w).toBeGreaterThanOrEqual(0);
        expect(right.w).toBeGreaterThanOrEqual(0);
        expect(left.x).toBeGreaterThanOrEqual(box.x + 2);
        expect(left.x + left.w + RHYTHM_BANNER.W).toBeLessThanOrEqual(w / 2 - 64);
        expect(right.x).toBeGreaterThanOrEqual(w / 2 + 64);
        expect(right.x + right.w + RHYTHM_BANNER.W).toBeLessThanOrEqual(box.x + box.w - 2);
        // Zampanò at the box's left: inside it, under the banners, over the status, and never
        // reached by a cue gone past the frame unjudged; the track as long as ever after it.
        const F = RHYTHM_FIGURE;
        expect(r.figureX - F.LEFT).toBeGreaterThanOrEqual(box.x + 2);
        expect(r.figureY - F.UP).toBeGreaterThanOrEqual(box.y + 2);
        expect(r.figureY - F.UP).toBeGreaterThanOrEqual(r.tearFloor);
        expect(r.figureY + F.DIP).toBeLessThanOrEqual(r.statusY - 4);
        expect(r.figureX + F.REACH + 2 + MAX_PAST + RHYTHM_CUE_HALF).toBeLessThanOrEqual(r.hitX);
        expect(r.hitX + r.track + RHYTHM_CUE_HALF).toBeLessThanOrEqual(box.x + box.w - 8);
        expect(r.track).toBe(STORY.RHYTHM.TRACK);
        // Sideways the notices keep beside the meters: the title always shows.
        expect(rhythmTitleClear(r, 0)).toBe(true);
      }
      // The tug: the caption (one line) between the HUD and the painted layer, the layer and the bar under the HUD.
      const t = tugSideways(w, h);
      expect(t.captionY - 4).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(t.captionY + 4).toBeLessThanOrEqual(t.cy + Math.min(TUG_ART_TOP.breach, TUG_ART_TOP['golden-horn']));
      expect(t.cy + Math.min(TUG_ART_TOP.breach, TUG_ART_TOP['golden-horn'])).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(t.cy + 46).toBeLessThanOrEqual(h);

      const b = boatSideways(w, h);
      expect(inside(b.panel, w, h)).toBe(true);
      for (const bar of b.bars) expect(inside(bar, b.panel.x + b.panel.w, b.panel.y + b.panel.h, b.panel.y)).toBe(true);
      expect(overlap(b.bars[0], b.bars[1])).toBe(false);
      expect(b.captionY + 4).toBeLessThan(b.labelY);
      expect(b.labelY + 8).toBeLessThanOrEqual(b.bars[0].y);
      // The scene between the HUD and the box: the transport's rail (and its posts, 7 px over it)
      // under the HUD, the two aboard the skiff (sitting 12 px down its 24-px art, about 32 px tall
      // with their heads) under it too, the sea's line in front (6 px) above the box; the skiff
      // closes from the left edge to the hull.
      const sc = b.scene;
      expect(sc.hullTop - 7).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(sc.seaY - 19 + 12 - 32).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(sc.seaY + 6).toBeLessThanOrEqual(b.panel.y);
      expect(sc.fromX - SKIFF_W).toBeLessThanOrEqual(0);
      expect(sc.toX).toBeLessThanOrEqual(sc.hullX);
      expect(sc.toX - sc.fromX).toBeGreaterThan(w / 2);

      const l = letterSideways(w, h);
      expect(inside(l.paper, w, h)).toBe(true);
      expect(inside(l.col, w, h)).toBe(true);
      expect(overlap(l.paper, l.col)).toBe(false);

      const m = rumourSideways(w, h);
      expect(m.cols[0]!.x).toBeGreaterThanOrEqual(8);
      expect(m.cols[0]!.x + m.cols[0]!.w).toBeLessThan(m.cols[1]!.x);
      expect(m.cols[1]!.x + m.cols[1]!.w).toBeLessThanOrEqual(w - 8);
    });

    it(`keeps the ladders' tap zones on what they name at ${w} x ${h}`, () => {
      const L = laddersSideways(w, h);
      const [left, mid, right] = L.zones;
      // LaddersGame: a tap left of LADDER_SIDE x w changes ladder left, right of (1 - LADDER_SIDE) x w right, else climbs.
      expect(left.x + left.w).toBeLessThan(w * LADDER_SIDE);
      expect(mid.x).toBeGreaterThanOrEqual(w * LADDER_SIDE);
      expect(mid.x + mid.w).toBeLessThanOrEqual(w * (1 - LADDER_SIDE));
      expect(right.x).toBeGreaterThan(w * (1 - LADDER_SIDE));
      for (const z of L.zones) expect(inside(z, w, h, 0)).toBe(true);
      // He climbs above the bar and stays there while the wall scrolls; the parapet comes down to him.
      for (let rung = 0; rung <= 16; rung++) {
        const y = laddersRungY(L, rung, rung);
        expect(y).toBe(L.base);
        expect(y + 4).toBeLessThan(L.bar.y);
      }
      expect(laddersRungY(L, 16, 16)).toBe(L.base);
      expect(laddersRungY(L, 0, 16)).toBeLessThan(0);
      // The wall shows under the HUD only: the band hides the parapet until it comes down. Two
      // rungs from the top (14 of 16) its battlements, 40 px over the top rung, stand whole under it.
      expect(L.cover).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(laddersRungY(L, 14, 16) - 40).toBeGreaterThanOrEqual(L.cover);
      // The highest height the board shows is at the band's foot, never more than LADDER_ROOM over
      // him (a stone starts FALL_FROM over him, at least CLEAR over the band's foot).
      expect(laddersRungY(L, 5, laddersViewTop(L, 5))).toBeCloseTo(L.cover, 6);
      expect(laddersViewTop(L, 50) - 50).toBeLessThanOrEqual(LADDER_ROOM + 1e-9);
      // The warning of a stone shows in the band's foot: under SIDEWAYS_TOP, where no notice goes
      // over a game (the notices beside the meters end above it: tests/storyHudSideways.test.ts),
      // above the band's light edge and the wall, and well above him.
      expect(L.warnY).toBeGreaterThan(SIDEWAYS_TOP);
      expect(L.warnY + LADDER_WARN_H).toBeLessThan(L.cover - 2);
      expect(L.warnY + LADDER_WARN_H).toBeLessThan(L.base - 30);
      // What falls (in rungs: the same whatever the layout) meets him no sooner than a second after its warning starts.
      const Lc = STORY.LADDERS;
      expect(Lc.WARN + (Lc.FALL_FROM - Lc.HIT_ABOVE - Lc.HIT_REACH) / Lc.STONE_SPEED).toBeGreaterThan(1.2);
    });
    it(`keeps the flying bridge under the HUD, the sea under the tower and its tap zones on what they name at ${w} x ${h}`, () => {
      const L = bridgeSideways(w, h);
      const [left, mid, right] = L.zones;
      // BridgeGame: held, a tap left of LADDER_SIDE x w hauls left, right of (1 - LADDER_SIDE) x w right.
      expect(left.x + left.w).toBeLessThan(w * LADDER_SIDE);
      expect(mid.x).toBeGreaterThanOrEqual(w * LADDER_SIDE);
      expect(mid.x + mid.w).toBeLessThanOrEqual(w * (1 - LADDER_SIDE));
      expect(right.x).toBeGreaterThan(w * (1 - LADDER_SIDE));
      for (const z of L.zones) expect(inside(z, w, h, 0)).toBe(true);
      // Mourtzouphlos's hillock over the storey shows under the HUD, where the notices and the
      // meters are: his tents' finials, his head; the battlements and the axe-man (5 px over it) too.
      expect(L.storeyTop - BRIDGE_HILL_TOP.TENTS).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(L.storeyTop - BRIDGE_HILL_TOP.EMPEROR).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      expect(L.storeyTop - 5).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
      // Openings (18 px high) in the storey, the masonry to the sea, the deck over the bar.
      expect(L.openY - 10).toBeGreaterThan(L.storeyTop);
      expect(L.seaY).toBeGreaterThan(L.openY + 12);
      expect(L.deckY + 16).toBeLessThanOrEqual(L.bar.y + 4);
      // The bridge rises from the mast top: its end in the trough is under the openings (the swell
      // lifts it 16 px at least), above Zampano's head at the ropes (36 px of his 40-px frame over
      // his feet, 2 px under the deck).
      expect(L.lowY).toBeGreaterThan(L.openY + 6);
      expect(L.lowY - (L.openY + 6)).toBeGreaterThanOrEqual(16);
      expect(L.lowY).toBeLessThan(L.deckY + 2 - 36);
      expect(L.faceX0).toBeGreaterThan(0);
      expect(L.faceX1).toBeLessThan(w);
    });
  }
});

const DT = 1 / 60;

function scene() {
  const input = new Input();
  const ctx = {
    game: { input, audio: { play: () => {} } },
    apply: () => {},
    notice: () => {},
  } as unknown as StoryScene;
  return { ctx, input };
}

type Peek = {
  buttons: Array<{ id: string; x: number; y: number; w: number; h: number }>;
  guardT: number;
  view: { paper: Rect; papers: Rect[]; text: { textWidth: number; textHeight: number; visible: boolean }; answer: { textHeight: number; visible: boolean } };
};
const peek = (game: MiniGame) => game as unknown as Peek;

function step(game: MiniGame, ctx: StoryScene): void {
  game.time += DT;
  game.update(DT, ctx);
}

/** Lays the game out at w x h, starts it and waits out the guard after its start (STORY.CHOICE_GUARD). */
function begin<G extends MiniGame>(game: G, ctx: StoryScene, w: number, h: number): G {
  game.layout(w, h);
  game.start(ctx);
  settle(game, ctx);
  return game;
}

/** Steps until taps count again (the guard after a start or a change of phase). */
function settle(game: MiniGame, ctx: StoryScene): void {
  for (let k = 0; k < 60 && peek(game).guardT > 0; k++) step(game, ctx);
}

function tap(game: MiniGame, ctx: StoryScene, input: Input, id: string): void {
  const b = peek(game).buttons.find((q) => q.id === id)!;
  input.pushTap(b.x + b.w / 2, b.y + b.h / 2);
  step(game, ctx);
  settle(game, ctx);
}

/** Every button on the screen under `top` (the HUD sideways, the paper upright) and 4 px above the bottom, none on another. */
function expectFit(game: MiniGame, w: number, h: number, what: string, top = SIDEWAYS_TOP): void {
  const bs = peek(game).buttons;
  for (const b of bs) expect(inside(b, w, h - 4, top), `${what}: ${b.id} at ${b.y}+${b.h}`).toBe(true);
  for (let i = 0; i < bs.length; i++) for (let j = i + 1; j < bs.length; j++) expect(overlap(bs[i]!, bs[j]!), `${what}: ${bs[i]!.id} / ${bs[j]!.id}`).toBe(false);
}

/** Every word in every slot together (4 x 4 x 4 letters), by taps: `each` sees each one. */
function everyLetter(game: MiniGame, ctx: StoryScene, input: Input, each: (what: string) => void): void {
  for (let a = 0; a < 4; a++) {
    for (let b = 0; b < 4; b++) {
      for (let c = 0; c < 4; c++) {
        each(`words ${a}${b}${c}`);
        tap(game, ctx, input, 'slot2');
      }
      tap(game, ctx, input, 'slot1');
    }
    tap(game, ctx, input, 'slot0');
  }
}

describe('mini-games sideways: the word games fit the short screen', () => {
  for (const [w, h] of SIZES) {
    it(`the letter at ${w} x ${h}: every wording, then the answer from Rome on its paper`, () => {
      const { ctx, input } = scene();
      const game = begin(new LetterGame(), ctx, w, h);
      const col = letterSideways(w, h).col;
      everyLetter(game, ctx, input, (what) => {
        for (const b of peek(game).buttons) expect(b.x).toBeGreaterThanOrEqual(col.x);
        expectFit(game, w, h, what);
        // No word runs out of the paper (a word longer than the line is not broken).
        expect(peek(game).view.text.textWidth, what).toBeLessThanOrEqual(letterSideways(w, h).textW);
      });
      tap(game, ctx, input, 'send');
      expect(peek(game).buttons.map((b) => b.id)).toEqual(['again', 'accept']);
      expectFit(game, w, h, 'answer');
      // The answer on a paper of its own in the column, over its buttons, the letter staying on the
      // left; on the smallest tablet, where they would run off the screen, across the table in the
      // letter's place (its text hidden), as upright. The game decides which.
      const papers = peek(game).view.papers;
      const across = papers.length === 1;
      if (w === 320) expect(across).toBe(true);
      expect(papers).toHaveLength(across ? 1 : 2);
      const answer = papers[papers.length - 1]!;
      expect(inside(answer, w, h)).toBe(true);
      expect(answer.h).toBe(peek(game).view.answer.textHeight + 8);
      for (const b of peek(game).buttons) expect(b.y).toBeGreaterThan(answer.y + answer.h);
      if (across) {
        expect([answer.x, answer.w]).toEqual([8, w - 16]);
        expect(peek(game).view.text.visible).toBe(false);
      } else {
        expect(papers[0]).toEqual(letterSideways(w, h).paper);
        expect(answer.x).toBe(col.x);
        expect(peek(game).view.text.visible).toBe(true);
      }
      // WRITE IT AGAIN: the letter back on its paper, the buttons in the column.
      tap(game, ctx, input, 'again');
      expect(peek(game).view.papers).toEqual([letterSideways(w, h).paper]);
      expect(peek(game).view.text.visible).toBe(true);
      for (const b of peek(game).buttons) expect(b.x).toBeGreaterThanOrEqual(col.x);
    });

    for (const touch of [false, true]) {
      it(`the rumour at ${w} x ${h} (${touch ? 'touch' : 'keys'}): all the pieces, then placed one by one`, () => {
        const { ctx, input } = scene();
        const game = new RumourGame();
        game.touch = touch;
        begin(game, ctx, w, h);
        for (let k = 0; k < Math.ceil((6 * STORY.RUMOUR.ARRIVE_EVERY) / DT) + 5; k++) step(game, ctx);
        expect(peek(game).buttons).toHaveLength(6);
        expectFit(game, w, h, 'all arrived');
        for (let k = 0; k < 6; k++) {
          tap(game, ctx, input, String(k));
          const bs = peek(game).buttons;
          expect(bs).toHaveLength(5 - k);
          expectFit(game, w, h, `${k + 1} placed`);
          // The paper (as tall as the notes) ends above the pieces still to place, and on the screen.
          const paper = peek(game).view.paper;
          expect(paper.y + paper.h).toBeLessThanOrEqual(h - 4);
          for (const b of bs) expect(b.y).toBeGreaterThan(paper.y + paper.h);
        }
      });
    }

    // Seeded: the pieces' order of arrival is the game's own (its rng), the same at every run. 55433
    // is an order that once broke the test's own bookkeeping (a piece tapped before it was counted).
    it.each([1, 2, 3, 55433])(`the rumour at ${w} x ${h}, seed %i: a piece waiting alone keeps its place when the next arrives (the player keeping up)`, (seed) => {
      const { ctx, input } = scene();
      const game = new RumourGame();
      game.touch = true;
      game.layout(w, h);
      game.seed(seed);
      game.start(ctx);
      settle(game, ctx);
      const col = rumourSideways(w, h).cols[0]!;
      // Every piece seen: those already waiting too (one may be tapped before the loop records it).
      const arrived = new Set<string>(peek(game).buttons.map((b) => b.id));
      let placed = 0;
      let lone = 0;
      const rects = () => new Map(peek(game).buttons.map((b) => [b.id, { x: b.x, y: b.y, w: b.w, h: b.h }]));
      for (let k = 0; k < Math.ceil((12 * STORY.RUMOUR.ARRIVE_EVERY) / DT) && placed < 6; k++) {
        const next = peek(game).buttons.find((b) => b.id === String(placed));
        if (next) {
          tap(game, ctx, input, next.id);
          placed++;
        } else {
          const before = rects();
          step(game, ctx);
          const after = rects();
          // An arrival moves none of the pieces already waiting: each keeps its place and width (its
          // row may grow to a taller newcomer), so a tap on it as it was drawn still finds it.
          if (after.size > before.size) {
            for (const [id, r] of before) {
              const now = after.get(id)!;
              expect([now.x, now.y, now.w], `${id} as ${after.size} wait`).toEqual([r.x, r.y, r.w]);
              expect(now.h).toBeGreaterThanOrEqual(r.h);
            }
          }
        }
        const bs = peek(game).buttons;
        for (const b of bs) arrived.add(b.id);
        expectFit(game, w, h, `${placed} placed, ${bs.length} waiting`);
        // Alone with more to come: in its column, where the next will find it.
        if (bs.length === 1 && arrived.size < 6) {
          lone++;
          expect([bs[0]!.x, bs[0]!.w]).toEqual([col.x, col.w]);
        }
      }
      expect(placed).toBe(6);
      expect(lone).toBeGreaterThan(0);
    });
  }

  it('a turned screen lays the buttons out again, and back as they were upright', () => {
    const { ctx, input } = scene();
    const game = begin(new LetterGame(), ctx, 216, 400);
    const upright = peek(game).buttons.map(({ id, x, y, w, h }) => ({ id, x, y, w, h }));
    game.fit(430, 200);
    expectFit(game, 430, 200, 'turned');
    tap(game, ctx, input, 'slot0');
    game.fit(216, 400);
    tap(game, ctx, input, 'slot0');
    tap(game, ctx, input, 'slot0');
    tap(game, ctx, input, 'slot0');
    expect(peek(game).buttons.map(({ id, x, y, w, h }) => ({ id, x, y, w, h }))).toEqual(upright);
  });
});

/**
 * The upright views a short screen gives (core/app/display.ts computeViewport): 183 x 300 (a
 * 550 x 900 window gave it before the floor; it now gives 270 x 450, and no screen gives 183 any
 * more: kept as the narrowest the boards are known to fit), the narrowest at DISPLAY.MIN_WIDTH, a
 * 1080 x 1752 phone, a 1200 x 1920 tablet, a desktop browser's window (about 200 x 323), an upright
 * iPad, two more phones, and the widest (270: a window under the 2x gap, core/app/display.ts).
 */
const UPRIGHT: Array<[number, number]> = [
  [183, 300],
  [192, 310],
  [194, 313],
  [198, 320],
  [200, 323],
  [211, 341],
  [216, 348],
  [223, 360],
  [270, 437],
];

/** Upright the paper starts under the HUD at y 76; the buttons under it. */
const PAPER_TOP = 76;

describe('mini-games upright: the word games fit a short screen', () => {
  for (const [w, h] of UPRIGHT) {
    it(`the letter at ${w} x ${h}: every wording on the paper over its buttons, then the answer in its place`, () => {
      const { ctx, input } = scene();
      const game = begin(new LetterGame(), ctx, w, h);
      const v = () => peek(game).view;
      everyLetter(game, ctx, input, (what) => {
        expectFit(game, w, h, what, PAPER_TOP);
        const [paper] = v().papers;
        // The letter inside its paper (8 px of margin), the paper above the buttons.
        expect(paper!.y).toBe(PAPER_TOP);
        expect(PAPER_TOP + 8 + v().text.textHeight, what).toBeLessThanOrEqual(paper!.y + paper!.h - 8);
        expect(paper!.y + paper!.h, what).toBeLessThan(peek(game).buttons[0]!.y);
      });
      tap(game, ctx, input, 'send');
      expect(peek(game).buttons.map((b) => b.id)).toEqual(['again', 'accept']);
      expectFit(game, w, h, 'answer', PAPER_TOP);
      // The answer from Rome on the paper, in place of the letter; its buttons right under it.
      expect(v().answer.visible).toBe(true);
      expect(v().text.visible).toBe(false);
      const [paper] = v().papers;
      expect(paper!.h).toBeGreaterThanOrEqual(v().answer.textHeight + 16);
      expect(peek(game).buttons[0]!.y).toBe(paper!.y + paper!.h + 8);
      tap(game, ctx, input, 'again');
      expect(v().text.visible).toBe(true);
      expect(v().answer.visible).toBe(false);
    });

    for (const touch of [false, true]) {
      it(`the rumour at ${w} x ${h} (${touch ? 'touch' : 'keys'}): all six pieces under the paper, then placed one by one, then the whole offer`, () => {
        const { ctx, input } = scene();
        const game = new RumourGame();
        game.touch = touch;
        begin(game, ctx, w, h);
        for (let k = 0; k < Math.ceil((6 * STORY.RUMOUR.ARRIVE_EVERY) / DT) + 5; k++) step(game, ctx);
        expect(peek(game).buttons).toHaveLength(6);
        for (let k = 0; k <= 6; k++) {
          if (k > 0) tap(game, ctx, input, String(k - 1));
          const bs = peek(game).buttons;
          expect(bs).toHaveLength(6 - k);
          expectFit(game, w, h, `${k} placed`, PAPER_TOP);
          const paper = peek(game).view.paper;
          expect(paper.y).toBe(PAPER_TOP);
          expect(paper.y + paper.h, `${k} placed`).toBeLessThanOrEqual(h - 4);
          for (const b of bs) expect(b.y, `${k} placed: ${b.id}`).toBeGreaterThan(paper.y + paper.h);
        }
      });
    }
  }

  it("keeps the letter where it always was on a tall screen (the pixel lock story-5.4: the harness's 200 x 430)", () => {
    const { ctx } = scene();
    const game = begin(new LetterGame(), ctx, 200, 430);
    expect(peek(game).view.papers).toEqual([{ x: 8, y: 76, w: 184, h: 116 }]);
    expect(peek(game).buttons.map(({ id, x, y, w, h }) => ({ id, x, y, w, h }))).toEqual([
      { id: 'slot0', x: 16, y: 200, w: 168, h: 16 },
      { id: 'slot1', x: 16, y: 220, w: 168, h: 16 },
      { id: 'slot2', x: 16, y: 240, w: 168, h: 16 },
      { id: 'send', x: 16, y: 266, w: 168, h: 26 },
    ]);
  });
});

/** The little of a StoryScene the frame (mini(), MiniGameStep) uses, at w x h; `applied`: the effects it applied. */
function frameScene(w: number, h: number) {
  const input = new Input();
  const applied: unknown[] = [];
  const ctx = {
    w,
    h,
    noticesBottom: 0,
    world: null,
    game: { input, audio: { play: () => {} } },
    gameLayer: { addChild: () => {} },
    stageLayer: { visible: true },
    hud: { setObjective: () => {} },
    metrics: { minis: [] as string[] },
    setControls: () => {},
    apply: (fx: unknown) => applied.push(fx),
    notice: () => {},
    hushMusic: () => {},
  } as unknown as StoryScene;
  return { ctx, input, applied };
}

/** How many lines `text` takes wrapped at `maxW` px, 8 px a letter (the pixel font's word wrap). */
function linesAt(text: string, maxW: number): number {
  const max = Math.floor(maxW / 8);
  let n = 1;
  let line = '';
  for (const word of text.split(' ')) {
    const next = line ? `${line} ${word}` : word;
    if (next.length > max && line) {
      n++;
      line = word;
    } else line = next;
  }
  return n;
}

/**
 * Upright, the foot of 6.2's HUD as StoryHud lays it out: its title at y 4, wrapped at w - 70; the
 * objective 4 px under it (from y 6 + the title), wrapped at w - 78; 8-px lines 2 px apart.
 */
function rumourHudFoot(w: number): number {
  const block = (n: number) => n * 8 + (n - 1) * 2;
  return 6 + block(linesAt('6.2 A PRINCE ON CREDIT', w - 70)) + 4 + block(linesAt(new RumourGame().objective, w - 78));
}

describe("6.2's end: the banner in the heading's place, above the paper, never over the offer", () => {
  /** What 6.2 pays (ch6.ts): +3 clean, +2 rough. */
  const OPTS = { won: { supervillained: 3 }, rough: { supervillained: 2 } };
  type Running = { game: RumourGame | null; banner: ResultBanner | null };
  type View = { notesTop: number; paper: Rect; head: { visible: boolean }; wrongLine: { visible: boolean } };
  const view = (g: RumourGame) => (g as unknown as { view: View }).view;

  /**
   * The rumour played in the frame at w x h: every piece waited for, `slips` pieces tapped out of
   * turn, then all six in order. Returns the step at the start of its end's hold.
   */
  function playToTheEnd(w: number, h: number, slips: number) {
    const { ctx, input, applied } = frameScene(w, h);
    const st = mini(() => new RumourGame(), OPTS);
    const run = st as unknown as Running;
    st.start(ctx);
    let status: StepStatus = 'running';
    const buttons = () => peek(run.game!).buttons;
    for (let k = 0; k < 60 * 12 && buttons().length < 6; k++) status = st.update(DT, ctx);
    expect(buttons()).toHaveLength(6);
    const tapOn = (id: string) => {
      // A placement holds taps for CHOICE_GUARD while the list reflows: wait it out.
      for (let k = 0; k < 60 && (run.game as unknown as { guardT: number }).guardT > 0; k++) status = st.update(DT, ctx);
      const b = buttons().find((q) => q.id === id)!;
      input.pushTap(b.x + b.w / 2, b.y + b.h / 2);
      status = st.update(DT, ctx);
    };
    // 0 is next: any other piece is out of turn.
    for (let k = 1; k <= slips; k++) tapOn(String(k));
    for (let k = 0; k < 6; k++) tapOn(String(k));
    expect(status).toBe('running');
    expect(run.banner).not.toBeNull();
    return { st, run, ctx, applied, status: () => status };
  }

  const sizes: Array<[number, number]> = [...SIZES, ...UPRIGHT, [180, 291], [187, 302], [200, 430], [216, 400], [270, 643]];
  for (const [w, h] of sizes) {
    for (const slips of [0, 2]) {
      it(`at ${w} x ${h}, ${slips} slips: ${slips ? 'IN ORDER, AT LAST' : 'THE WHOLE OFFER'} on one line over the heading's place; paid when the hold is over`, () => {
        const { st, run, ctx, applied } = playToTheEnd(w, h, slips);
        const game = run.game!;
        const b = run.banner!;
        // Its own line alone, on one line: no sub-lines, a 20-px plate (bannerHeight of one 8-px line).
        const line = slips ? game.ending.rough! : game.ending.won;
        expect(line).toBe(slips ? 'IN ORDER, AT LAST' : 'THE WHOLE OFFER');
        expect(line.length * 8).toBeLessThanOrEqual(bannerTextWidth(w));
        expect(b.tone).toBe(slips ? 'rough' : 'won');
        expect(b.subText).toBe('');
        const r = b.rect;
        expect(r.h).toBe(bannerHeight(8));
        expect(r.x).toBeGreaterThanOrEqual(0);
        expect(r.x + r.w).toBeLessThanOrEqual(w);
        // Above the notes, never over them.
        const v = view(game);
        expect(v.notesTop).toBe(v.paper.y + 8);
        expect(r.y + r.h).toBeLessThanOrEqual(v.notesTop - 2);
        if (h > w) {
          // Clear of a story notice rising from the notes' first line, and under the HUD's title,
          // objective (its shadow) and meters.
          expect(r.y + r.h).toBeLessThanOrEqual(UPRIGHT_NOTICE_TOP - 6);
          expect(r.y).toBeGreaterThan(rumourHudFoot(w));
          expect(r.y).toBeGreaterThan(SIDEWAYS_HUD.METERS_BOTTOM);
        } else expect(r.y).toBe(SIDEWAYS_TOP);
        // The heading (and the red line) gone: nothing shows through the plate.
        expect(v.head.visible).toBe(false);
        expect(v.wrongLine.visible).toBe(false);
        // Nothing applied during the hold (no meter notice over the paper), then the reward once.
        expect(applied).toEqual([]);
        let status: StepStatus = 'running';
        for (let k = 0; k < Math.ceil(STORY.MINI.OUTRO / DT) + 2 && status === 'running'; k++) status = st.update(DT, ctx);
        expect(status).toBe('done');
        expect(applied).toEqual([slips ? OPTS.rough : OPTS.won]);
        st.stop?.(ctx);
        expect(applied).toHaveLength(1);
      });
    }
  }

  it('turned during the hold, the banner follows the paper: upright 58 to 78, sideways 52 to 72', () => {
    const { st, run, ctx } = playToTheEnd(216, 400, 0);
    expect([run.banner!.rect.y, run.banner!.rect.h]).toEqual([58, 20]);
    st.resize?.(430, 200, ctx);
    expect([run.banner!.rect.y, run.banner!.rect.h]).toEqual([SIDEWAYS_TOP, 20]);
    expect(view(run.game!).notesTop).toBe(SIDEWAYS_TOP + 22);
    expect(view(run.game!).head.visible).toBe(false);
    st.resize?.(216, 400, ctx);
    expect(run.banner!.rect.y).toBe(58);
  });
});
