import { describe, expect, it, vi } from 'vitest';
import { CAMERA, INPUT, STORY } from '../src/config';
import { Camera } from '../src/core/stage/camera';
import { ghostJoystickAt, gestureHintsAt, greenZoneTouchLayout, HINT_W, HINTS_H, HINTS_SIDEWAYS_BOTTOM, storyTouchLayout, thumbZones } from '../src/ui/touch/touchLayout';
import type { ButtonLayout } from '../src/ui/touch/touchControls';
import { BANNER_LANDSCAPE, greenZoneHudLandscape, levelOnTop, STAR_STEP, ZONE_TEXT_W } from '../src/ui/hud/greenZoneHudLayout';
import { NOTICE_LANDSCAPE, NoticeStack, type Notice } from '../src/ui/hud/noticeStack';
import { SIDEWAYS_TOP } from '../src/ui/minigames/sideways';

// The notices need no canvas: their text is a stand-in that keeps its style and place (8 px a
// glyph, wrapped at its width), their plates a Graphics that draws nothing.
const texts: Array<{ style: { maxWidth: number }; x: number; y: number; textWidth: number; textHeight: number; visible: boolean }> = [];
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    alpha = 1;
    y = 0;
    readonly position = {
      x: 0,
      y: 0,
      set(x: number, y: number): void {
        this.x = x;
        this.y = y;
      },
    };
    addChild(..._children: unknown[]): void {}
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
    visible = true;
    alpha = 1;
    x = 0;
    y = 0;
    textWidth = 0;
    textHeight = 8;
    readonly position = {
      set: (x: number, y: number): void => {
        this.x = x;
        this.y = y;
      },
    };
    constructor(
      private text: string,
      readonly style: { maxWidth: number },
    ) {
      this.measure();
      texts.push(this);
    }
    setText(text: string): this {
      this.text = text;
      this.measure();
      return this;
    }
    private measure(): void {
      const perLine = Math.max(1, Math.floor(this.style.maxWidth / 8));
      const lines = Math.ceil(this.text.length / perLine);
      this.textWidth = Math.min(this.text.length, perLine) * 8;
      this.textHeight = lines * 8 + (lines - 1) * 2;
    }
    setStyle(s: { maxWidth: number }): this {
      Object.assign(this.style, s);
      this.measure();
      return this;
    }
    setOrigin(): this {
      return this;
    }
  },
}));

/** Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet. */
const VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
] as const;
const HANDS = [false, true] as const;

interface Rect {
  name: string;
  x: number;
  y: number;
  w: number;
  h: number;
}
interface Circle {
  name: string;
  x: number;
  y: number;
  r: number;
}
const apart = (a: Rect, b: Rect, gap = 0): boolean => a.x + a.w + gap <= b.x || b.x + b.w + gap <= a.x || a.y + a.h + gap <= b.y || b.y + b.h + gap <= a.y;
/** Distance from a circle's centre to the nearest point of a rectangle. */
const reach = (r: Rect, c: Circle): number => Math.hypot(Math.max(r.x - c.x, 0, c.x - (r.x + r.w)), Math.max(r.y - c.y, 0, c.y - (r.y + r.h)));
const inside = (r: Rect, w: number, h: number, m = 0): boolean => r.x >= m && r.y >= m && r.x + r.w <= w - m && r.y + r.h <= h - m;
/** A text of `n` letters of the pixel font (8 px each, times `scale`), by its anchor. */
const text = (name: string, n: number, x: number, y: number, ox: number, oy: number, scale = 1): Rect => ({ name, x: x - n * 8 * scale * ox, y: y - 8 * scale * oy, w: n * 8 * scale, h: 8 * scale });
/** Where Zampanò stands on screen: the camera keeps his feet BIAS_Y below the middle; his head is about 30 px above them. */
const feetY = (h: number): number => h / 2 - CAMERA.BIAS_Y;

/** The round buttons a walk shows, mirrored for the left hand: [circle as drawn with its outer ring, hit radius]. */
function shownButtons(l: ButtonLayout, w: number, left: boolean, story: boolean): Array<{ c: Circle; hit: number }> {
  const mx = (x: number) => (left ? w - x : x);
  const out = [
    { c: { name: 'action', x: mx(l.barkX), y: l.barkY, r: l.barkR + 1 }, hit: l.barkR + 4 },
    { c: { name: 'RUN', x: mx(l.runX), y: l.runY, r: l.runR + 3 }, hit: l.runR + 4 },
  ];
  if (story) out.push({ c: { name: 'switch', x: mx(l.switchX!), y: l.switchY!, r: l.switchR! + 1 }, hit: l.switchR! + 3 });
  else out.push({ c: { name: 'PEE', x: mx(l.peeX), y: l.peeY, r: l.peeR + 3 }, hit: l.peeR + 4 });
  return out;
}

describe('the walks held upright keep their touch layout', () => {
  it('the Green Zone and the story: the same buttons, zones, resting joystick and hints as always', () => {
    for (const [w, h] of [
      [192, 400],
      [216, 400],
      [270, 480],
    ] as const) {
      expect(greenZoneTouchLayout(w, h)).toEqual({
        buttons: { peeX: w - 60, peeY: h - 50, peeR: 15, barkX: w - 23, barkY: h - 60, barkR: 17, runX: w - 42, runY: h - 98, runR: 15 },
        view: { w, h, top: 60 },
      });
      const story = storyTouchLayout(w, h);
      expect(story).toEqual({
        buttons: { peeX: w - 60, peeY: h - 50, peeR: 15, barkX: w - 26, barkY: h - 40, barkR: 19, runX: w - 45, runY: h - 80, runR: 15, switchX: w - 66, switchY: h - 30, switchR: 10 },
        view: { w, h, top: 70 },
      });
      const thumbW = Math.round(w * INPUT.JOYSTICK_ZONE);
      expect(thumbZones(story.view, false)).toEqual({ joystick: { x: 0, y: 70, w: thumbW, h: h - 70 }, gesture: { x: thumbW, y: 70, w: w - thumbW, h: h - 70 } });
      expect(thumbZones(story.view, true)).toEqual({ joystick: { x: w - thumbW, y: 70, w: thumbW, h: h - 70 }, gesture: { x: 0, y: 70, w: w - thumbW, h: h - 70 } });
      expect(ghostJoystickAt(w, h, false)).toEqual({ x: INPUT.GHOST_JOYSTICK.INSET_X, y: h - INPUT.GHOST_JOYSTICK.INSET_Y });
      expect(ghostJoystickAt(w, h, true)).toEqual({ x: w - INPUT.GHOST_JOYSTICK.INSET_X, y: h - INPUT.GHOST_JOYSTICK.INSET_Y });
      const zone = thumbZones(story.view, false).gesture;
      expect(gestureHintsAt(story.buttons, zone, story.view, false)).toEqual({ x: Math.round(zone.x + 6), y: h - 80 - 15 - 40 });
    }
  });
});

describe('the walks held sideways: thumbs at the outer parts, the middle his', () => {
  for (const [w, h] of VIEWS) {
    for (const left of HANDS) {
      for (const story of [false, true]) {
        const where = `${w} x ${h}, ${story ? 'a story walk' : 'the Green Zone'}, ${left ? 'left' : 'right'} hand`;
        it(where, () => {
          const { buttons: l, view } = story ? storyTouchLayout(w, h) : greenZoneTouchLayout(w, h);
          const zones = thumbZones(view, left);
          const btns = shownButtons(l, w, left, story);
          for (const { c } of btns) {
            // In from the screen's edges (a thumb, a phone's rounded corners), below the HUD's band.
            expect(c.x - c.r, `${where}: ${c.name} near the side`).toBeGreaterThanOrEqual(12);
            expect(c.x + c.r, `${where}: ${c.name} near the side`).toBeLessThanOrEqual(w - 12);
            expect(c.y + c.r, `${where}: ${c.name} near the bottom`).toBeLessThanOrEqual(h - 12);
            expect(c.y - c.r, `${where}: ${c.name} under the HUD`).toBeGreaterThanOrEqual(view.top + 4);
            // On the buttons' side, where the gestures are read.
            const g = zones.gesture;
            expect(c.x >= g.x && c.x <= g.x + g.w, `${where}: ${c.name} on the buttons' side`).toBe(true);
          }
          btns.forEach((a, k) =>
            btns.forEach((b, j) => {
              if (j > k) expect(Math.hypot(a.c.x - b.c.x, a.c.y - b.c.y), `${where}: ${a.c.name} and ${b.c.name} too close`).toBeGreaterThan(a.hit + b.hit);
            }),
          );
          // The zones: apart, the outer parts, and he (in the middle) in neither.
          const jz = { name: 'joystick', ...zones.joystick };
          const gz = { name: 'gestures', ...zones.gesture };
          expect(apart(jz, gz, 16), where).toBe(true);
          expect(left ? jz.x + jz.w : jz.x, where).toBe(left ? w : 0);
          expect(left ? gz.x : gz.x + gz.w, where).toBe(left ? 0 : w);
          const him: Rect = { name: 'Zampano', x: w / 2 - 10, y: feetY(h) - 30, w: 20, h: 30 };
          expect(apart(him, jz) && apart(him, gz), `${where}: a zone under him`).toBe(true);
          // The resting joystick: in its zone, on the screen, clear of the buttons.
          const ghost = ghostJoystickAt(w, h, left);
          const R = INPUT.JOYSTICK_RADIUS + 1;
          expect(ghost.x - R >= jz.x && ghost.x + R <= jz.x + jz.w && ghost.y - R >= jz.y && ghost.y + R <= h, `${where}: the resting joystick`).toBe(true);
          // The gesture hints (up to three rows): along the bottom, under his feet (not beside the
          // fight), on the screen, clear of every button and of the joystick's zone; in the gesture
          // zone on a phone, moved in toward the middle where a tablet's PEE or switcher is nearer.
          // As TouchControls places them: the buttons on the screen, mirrored for the left hand.
          const placed = left
            ? { ...l, peeX: w - l.peeX, barkX: w - l.barkX, runX: w - l.runX, switchX: l.switchX === undefined ? undefined : w - l.switchX }
            : l;
          const at = gestureHintsAt(placed, zones.gesture, view, left);
          const hints: Rect = { name: 'hints', x: at.x, y: at.y - 5, w: HINT_W, h: HINTS_H };
          expect(hints.x >= 0 && hints.x + hints.w <= w && hints.y + hints.h <= h, `${where}: hints off the screen`).toBe(true);
          expect(apart(hints, jz, 8), `${where}: hints in the joystick's zone`).toBe(true);
          if (w >= 430) expect(hints.x >= gz.x && hints.x + hints.w <= gz.x + gz.w && hints.y >= gz.y, `${where}: hints out of the gesture zone`).toBe(true);
          for (const { c } of btns) expect(reach(hints, c), `${where}: hints on ${c.name}`).toBeGreaterThan(c.r + 2);
          expect(hints.y, `${where}: hints beside the fight`).toBeGreaterThanOrEqual(feetY(h) + 30);
          // Below every notice of the story's (they end over the bottom band, under the HUD; above the board's line beside it).
          expect(hints.y, `${where}: hints where the notices go`).toBeGreaterThanOrEqual(h - NOTICE_LANDSCAPE.FLOOR_UP);
          expect(hints.y + hints.h).toBe(h - HINTS_SIDEWAYS_BOTTOM);
        });
      }
    }
  }
});

describe('the Green Zone HUD held sideways: everything along the top, nothing on the thumbs', () => {
  const R = 17;
  /** Every piece of the HUD as a rectangle. */
  function pieces(w: number, h: number, left: boolean): Rect[] {
    const p = greenZoneHudLandscape(w, h, left, R);
    return [
      { name: 'stats', ...p.stats },
      { name: 'stars', x: p.stars.x, y: p.stars.y, w: 4 * STAR_STEP + 11, h: 11 },
      { name: 'lives', ...p.lives },
      { name: 'face', x: p.face.x, y: p.face.y, w: 17, h: 14 },
      text('HUNGER', 6, p.hungerLabel.x, p.hungerLabel.y, 1, 0),
      { name: 'hunger bar', ...p.hunger },
      { name: 'menu icon', x: p.menuIcon.x, y: p.menuIcon.y, w: 14, h: 7 },
      text('MENU', 4, p.menuLabel.x, p.menuLabel.y, 1, 0),
      { name: 'time', ...p.time },
      text('SCORE: 0000', 11, p.score.x, p.score.y, 0, 0),
      { name: 'level', ...p.level },
      { name: 'zone', x: p.zone.x - ZONE_TEXT_W, y: p.zone.y, w: ZONE_TEXT_W, h: 8 },
      { name: 'radar', x: p.radar.x - R, y: p.radar.y - R, w: 2 * R, h: 2 * R },
    ];
  }

  for (const [w, h] of VIEWS) {
    for (const left of HANDS) {
      const where = `${w} x ${h}, ${left ? 'left' : 'right'} hand`;
      it(where, () => {
        const all = pieces(w, h, left);
        for (const r of all) expect(inside(r, w, h, 2), `${where}: ${r.name} off the screen`).toBe(true);
        all.forEach((a, k) =>
          all.forEach((b, j) => {
            if (j > k) expect(apart(a, b, 2), `${where}: ${a.name} on ${b.name}`).toBe(true);
          }),
        );
        // The buttons (RUN shown), PEE's droplets and the resting joystick keep clear of the HUD.
        const { buttons: l } = greenZoneTouchLayout(w, h);
        const btns = shownButtons(l, w, left, false).map((b) => b.c);
        const pee = btns.find((c) => c.name === 'PEE')!;
        const drops: Circle = { name: 'droplets', x: pee.x + (left ? 14 : -14), y: pee.y - 14, r: 18 };
        const ghost = ghostJoystickAt(w, h, left);
        for (const c of [...btns, drops, { name: 'joystick', ...ghost, r: INPUT.JOYSTICK_RADIUS + 1 }]) {
          for (const r of all) expect(reach(r, c), `${where}: ${c.name} on ${r.name}`).toBeGreaterThan(c.r + 1);
        }
        // His way ahead, up the middle of the screen, stays clear below the top band.
        const middle: Rect = { name: 'middle', x: w / 2 - 16, y: 32, w: 32, h: h - 72 };
        for (const r of all) expect(apart(middle, r), `${where}: ${r.name} in the middle`).toBe(true);
      });
    }
    it(`${w} x ${h}: the attack banner between the HUD and his head`, () => {
      const b = BANNER_LANDSCAPE;
      const cx = Math.round(w / 2);
      const lines = [
        text('GREEN ZONE', 10, cx, b.LINE1, 0.5, 0.5, 2),
        text('UNDER ATTACK', 12, cx, b.LINE2, 0.5, 0.5, 2),
        text('UNDER ATTACK!', 13, cx, b.SMALL, 0.5, 0),
        // The longest hint line: PEE (SPACE) TO CLEAN IT!
        text('hint', 24, cx, b.HINT, 0.5, 0),
        text('ZONE SAVED!', 11, cx, b.SAVED, 0.5, 0.5, 2),
      ];
      for (const left of HANDS) {
        for (const line of lines) {
          for (const r of pieces(w, h, left)) expect(apart(line, r, 1), `${line.name} on ${r.name}`).toBe(true);
          expect(line.y + line.h, `${line.name} on his head`).toBeLessThanOrEqual(feetY(h) - 30);
        }
      }
    });
  }

  it('the Level box goes along the top where it fits, at the bottom middle on a 4:3 tablet', () => {
    expect(levelOnTop(430)).toBe(true);
    expect(levelOnTop(457)).toBe(true);
    expect(levelOnTop(341)).toBe(false);
    const p = greenZoneHudLandscape(341, 211, false, R);
    expect(p.level.y + p.level.h).toBe(211 - 3);
    expect(Math.abs(p.level.x + p.level.w / 2 - 341 / 2)).toBeLessThanOrEqual(1);
  });
});

describe('the camera held sideways', () => {
  /** Where the camera settles relative to a still target, moving one way, on a w x h view (sway averaged out). */
  const lead = (w: number, h: number, vx: number, vy: number): { x: number; y: number } => {
    const c = new Camera();
    c.setView(w, h);
    c.snapTo(0, 0);
    let sx = 0;
    let sy = 0;
    for (let k = 0; k < 1200; k++) {
      c.update(1 / 60, 0, 0, vx, vy);
      if (k >= 600) {
        sx += c.x;
        sy += c.y - CAMERA.BIAS_Y;
      }
    }
    return { x: sx / 600, y: sy / 600 };
  };

  it('leads further, sideways and up and down, than upright', () => {
    expect(CAMERA.LANDSCAPE_LOOK_AHEAD_X).toBeGreaterThan(CAMERA.LOOK_AHEAD_X);
    expect(CAMERA.LANDSCAPE_LOOK_AHEAD_Y).toBeGreaterThan(CAMERA.LOOK_AHEAD_Y);
    expect(lead(430, 200, 1, 0).x).toBeCloseTo(CAMERA.LANDSCAPE_LOOK_AHEAD_X, 0);
    expect(lead(430, 200, 0, 1).y).toBeCloseTo(CAMERA.LANDSCAPE_LOOK_AHEAD_Y, 0);
    expect(lead(216, 400, 1, 0).x).toBeCloseTo(CAMERA.LOOK_AHEAD_X, 0);
    expect(lead(216, 400, 0, 1).y).toBeCloseTo(CAMERA.LOOK_AHEAD_Y, 0);
  });

  it('keeps him clear of the thumbs at the bottom and of the HUD at the top, walking up or down', () => {
    for (const [w, h] of VIEWS) {
      // Walking up the camera leads up: his feet drop below the middle; walking down, they rise.
      const up = h / 2 - lead(w, h, 0, -1).y - CAMERA.BIAS_Y;
      const down = h / 2 - lead(w, h, 0, 1).y - CAMERA.BIAS_Y;
      expect(h - up, `${w} x ${h}: his feet near the bottom`).toBeGreaterThanOrEqual(50);
      expect(down - 30, `${w} x ${h}: his head under the top band`).toBeGreaterThanOrEqual(60);
    }
  });
});

describe('the story notices held sideways', () => {
  it('start just under the HUD and wrap between its side columns; upright as always', () => {
    const layer = { addChild(): void {} } as never;
    // A title and a one-line objective: their plates end at 29, the meters' column at 52.
    const sideways = new NoticeStack(layer, { bottom: 50, textBandBottom: 29 });
    sideways.layout(430, 200);
    sideways.push('A NOTICE', '#fff', 430, 0);
    sideways.update(0.01);
    const a = texts.at(-1)!;
    // Beside the meters: centred in the room left of them, right under the text's plates.
    expect(a.style.maxWidth).toBe(430 - 78);
    expect(a.x).toBe(181);
    expect(Math.round(a.y)).toBe(29 + NOTICE_LANDSCAPE.PAD_Y);
    const upright = new NoticeStack(layer, { bottom: 26, textBandBottom: 26 });
    upright.layout(216, 400);
    upright.push('A NOTICE', '#fff', 216, 0);
    upright.update(0.01);
    const b = texts.at(-1)!;
    expect(b.style.maxWidth).toBe(216 - 16);
    expect(Math.round(b.y)).toBe(84);
    expect(upright.clearBelow).toBe(0);
  });

  it('go under the whole HUD, as wide as upright, when a mode meter takes the room beside the meters', () => {
    const layer = { addChild(): void {} } as never;
    // The tablet (341 x 211) in a fight: the mode meter's plate ends at 57, under the meters' column.
    const hud = { bottom: 55, textBandBottom: 57 };
    const stack = new NoticeStack(layer, hud);
    stack.layout(341, 211);
    stack.push('HE PARRIES: BLOCK HIS BLOW, OR CATCH HIM MID-SWING, THEN STRIKE', '#9ad8ff', 341, 0);
    stack.push('FLANDERS COMES ROUND AND REJOINS THEM', '#fff', 341, 0);
    stack.update(0.01);
    const [tip, next] = texts.slice(-2);
    expect(tip!.style.maxWidth).toBe(341 - NOTICE_LANDSCAPE.EDGE * 2);
    expect(tip!.x).toBe(171);
    expect(tip!.y).toBe(57 + NOTICE_LANDSCAPE.PAD_Y);
    // Two lines on the tablet (three when it kept clear of the meters' column the whole way down).
    expect(tip!.textHeight).toBe(18);
    // The next notice's plate starts where the tip's ends.
    expect(next!.y - NOTICE_LANDSCAPE.PAD_Y).toBe(tip!.y + tip!.textHeight + NOTICE_LANDSCAPE.PAD_Y);
    // Speech keeps under them, and comes back up gently once they are gone.
    const low = next!.y + next!.textHeight + NOTICE_LANDSCAPE.PAD_Y;
    expect(stack.clearBelow).toBe(low);
    // Both end over the gesture hints (the tip covered SWORD and SHIELD there on the tablet).
    expect(low).toBeLessThanOrEqual(211 - NOTICE_LANDSCAPE.FLOOR_UP);
    stack.update(1.5);
    expect(stack.clearBelow).toBe(low);
    stack.update(0.5);
    expect(stack.clearBelow).toBe(Math.round(low - STORY.SAY_INSET.LANDSCAPE_CLEAR_RETURN * 0.5));
  });

  /** A layer that keeps what is added to it, and a stack over a HUD whose lines can change. */
  function stackOn(hud: { bottom: number; textBandBottom: number }) {
    const added: Notice[] = [];
    const layer = { addChild: (n: Notice) => added.push(n) } as never;
    return new NoticeStack(layer, hud);
  }
  /** The text of the notice made last. */
  const lastText = () => texts.at(-1)!;

  it('turn with the phone: a sideways notice turned upright loses its plate and is centred as upright, and back', () => {
    // A title and a one-line objective sideways (430 x 200), then upright (216 x 400).
    const hud = { bottom: 50, textBandBottom: 29 };
    const stack = stackOn(hud);
    stack.layout(430, 200);
    stack.push('+1 SENTIMENT', '#5aff5a', 430, 0);
    stack.update(0.01);
    const n = stack.items[0]!;
    const t = lastText();
    expect(n.plated).toBe(true);
    expect([t.x, t.style.maxWidth, t.y]).toEqual([181, 352, 29 + NOTICE_LANDSCAPE.PAD_Y]);
    expect(stack.clearBelow).toBe(29 + 8 + NOTICE_LANDSCAPE.PAD_Y * 2);
    // Turned upright while it shows: no plate, back to x w / 2 and w - 16 as one pushed upright, rising under the HUD.
    Object.assign(hud, { bottom: 26, textBandBottom: 26 });
    stack.layout(216, 400);
    stack.update(0.01);
    expect(n.plated).toBe(false);
    expect(t.visible).toBe(true);
    expect([t.x, t.style.maxWidth]).toEqual([108, 200]);
    expect(t.y).toBe(Math.round(84 - (2 - n.life) * 3));
    expect(n.lowerEdge).toBe(0);
    expect(stack.clearBelow).toBe(0);

    // The other way: pushed upright, then turned sideways: on its plate, beside the meters, still.
    const up = stackOn(hud);
    up.layout(216, 400);
    up.push('-2 SENTIMENT', '#ff3030', 216, 0);
    up.update(0.01);
    const m = up.items[0]!;
    const u = lastText();
    expect(m.plated).toBe(false);
    expect([u.x, u.style.maxWidth]).toEqual([108, 200]);
    Object.assign(hud, { bottom: 50, textBandBottom: 29 });
    up.layout(430, 200);
    up.update(0.5);
    expect(m.plated).toBe(true);
    expect([u.x, u.style.maxWidth, u.y]).toEqual([181, 352, 29 + NOTICE_LANDSCAPE.PAD_Y]);
    expect(m.lowerEdge).toBe(29 + 8 + NOTICE_LANDSCAPE.PAD_Y * 2);
    expect(up.clearBelow).toBe(m.lowerEdge);
  });

  it('over a mini-game board, wait beside the meters for room (their life not running) rather than cover the board', () => {
    // 3.3 on the tablet: a two-line objective (its plate ends at 39) over the beat game's board.
    const stack = stackOn({ bottom: 50, textBandBottom: 39 });
    stack.layout(341, 211);
    stack.board = true;
    stack.push('-2 SENTIMENT: THE FEELING FADES', '#9aa4c0', 341, 0);
    stack.push('+1 SENTIMENT', '#5aff5a', 341, 0);
    stack.update(0.01);
    const [fades, hit] = stack.items;
    expect(fades!.plated).toBe(true);
    // One line on its plate ends by the board's top border; the next has no room and waits.
    expect(fades!.lowerEdge).toBeLessThanOrEqual(SIDEWAYS_TOP);
    expect(hit!.held).toBe(true);
    expect(hit!.plated).toBe(false);
    const life = hit!.life;
    stack.update(1);
    expect(hit!.life).toBe(life);
    // Two more hits while it waits join it: no pile of notices after the game.
    stack.push('+1 SENTIMENT', '#5aff5a', 341, 0);
    stack.push('+1 SENTIMENT', '#5aff5a', 341, 0);
    expect(stack.items.length).toBe(2);
    expect(hit!.words).toBe('+3 SENTIMENT');
    // Another colour or other words wait apart, after it.
    stack.push('GARBLED: THAT CAME LATER', '#ff3030', 341, 0);
    expect(stack.items.length).toBe(3);
    // Once the first is gone, the next shows in its place, with its 2 s whole.
    stack.update(1);
    expect(stack.items[0]).toBe(hit);
    expect(hit!.held).toBe(false);
    expect(hit!.plated).toBe(true);
    expect(hit!.lowerEdge).toBeLessThanOrEqual(SIDEWAYS_TOP);
    expect(hit!.life).toBe(life);
    expect(stack.items[1]!.held).toBe(true);
  });

  it('over a mini-game board, even the first notice waits when it would wrap past the board\'s line', () => {
    // The tablet, a two-line objective (its plate ends at 39): one line beside the meters ends by the board's top.
    const stack = stackOn({ bottom: 50, textBandBottom: 39 });
    stack.layout(341, 211);
    stack.board = true;
    stack.push('THE DOGE HEARS THEM OUT AND SAYS NOTHING AT ALL', '#ffffff', 341, 0);
    stack.update(0.01);
    const [long] = stack.items;
    expect(long!.held).toBe(true);
    expect(long!.plated).toBe(false);
    const life = long!.life;
    stack.update(1);
    expect(long!.life).toBe(life);
    // The board gone: it shows, with its 2 s whole.
    stack.board = false;
    stack.update(0.01);
    expect(long!.held).toBe(false);
    expect(long!.plated).toBe(true);
    expect(long!.life).toBe(life);
  });

  it('in a walk, go on under the whole HUD when there is no more room beside the meters', () => {
    const stack = stackOn({ bottom: 50, textBandBottom: 29 });
    stack.layout(430, 200);
    stack.push('-2 SENTIMENT: THE FEELING FADES', '#9aa4c0', 430, 0);
    stack.update(1);
    stack.push('THE CONTROLS SCRAMBLE', '#b070ff', 430, 0);
    stack.update(0.01);
    const [a, b] = stack.items;
    const [ta, tb] = texts.slice(-2);
    expect(a!.plated && b!.plated).toBe(true);
    expect(b!.held).toBe(false);
    expect(ta!.x).toBe(181);
    // Under the meters' column (it ends at 52), centred and as wide as upright.
    expect([tb!.x, tb!.style.maxWidth, tb!.y]).toEqual([215, 414, 52 + NOTICE_LANDSCAPE.PAD_Y]);
    // It stays there while it shows, even once the room beside the meters is free again.
    stack.update(1);
    expect(stack.items).toEqual([b]);
    expect(b!.plated).toBe(true);
    expect([tb!.x, tb!.y]).toEqual([215, 52 + NOTICE_LANDSCAPE.PAD_Y]);
    // Upright, notices never wait or join.
    const up = stackOn({ bottom: 26, textBandBottom: 26 });
    up.layout(216, 400);
    up.push('+1 SENTIMENT', '#5aff5a', 216, 0);
    up.update(0.01);
    up.push('+1 SENTIMENT', '#5aff5a', 216, 0);
    up.update(0.01);
    expect(up.items.length).toBe(2);
    expect(up.items.every((n) => !n.held && n.words === '+1 SENTIMENT')).toBe(true);
  });
});
