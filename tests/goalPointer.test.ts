import { describe, expect, it } from 'vitest';
import { STORY } from '../src/config';
import { captionCentre, goalPointer } from '../src/systems/story/goalPointer';
import { INPUT } from '../src/config';
import { ghostJoystickAt, storyTouchLayout } from '../src/ui/touch/touchLayout';

const P = STORY.GOAL_POINTER;
/** The harness's phone view (400 x 860 at scale 2) and a shorter one. */
const VIEWS = [
  [200, 430],
  [216, 390],
] as const;

describe('the goal pointer (STORY.GOAL_POINTER)', () => {
  it('a target in view is seen: no arrow', () => {
    for (const [w, h] of VIEWS) {
      expect(goalPointer(w / 2, h / 2, w, h, null).seen).toBe(true);
      expect(goalPointer(1, P.VISIBLE_TOP, w, h, null).seen).toBe(true);
      expect(goalPointer(w, h - P.VISIBLE_BOTTOM, w, h, null).seen).toBe(true);
    }
  });

  it('a target off the view (or under the HUD, or at the very bottom) gets an arrow', () => {
    const [w, h] = VIEWS[0];
    expect(goalPointer(-1, h / 2, w, h, null).seen).toBe(false);
    expect(goalPointer(w + 1, h / 2, w, h, null).seen).toBe(false);
    expect(goalPointer(w / 2, P.VISIBLE_TOP - 1, w, h, null).seen).toBe(false);
    expect(goalPointer(w / 2, h - P.VISIBLE_BOTTOM + 1, w, h, null).seen).toBe(false);
  });

  it('the arrow points at the target from the edge (right, up)', () => {
    const [w, h] = VIEWS[0];
    const right = goalPointer(w + 200, h / 2, w, h, null);
    expect(right).toMatchObject({ seen: false, x: w - P.EDGE, y: Math.round(h / 2) });
    expect(right.angle).toBeCloseTo(0, 6);
    const up = goalPointer(w / 2, -300, w, h, null);
    expect(up).toMatchObject({ x: w / 2, y: P.TOP });
    expect(up.angle).toBeCloseTo(-Math.PI / 2, 6);
  });

  it('the arrow never goes under the HUD, nor down among the thumb buttons (RUN at h - 80)', () => {
    for (const [w, h] of VIEWS) {
      for (let k = 0; k < 72; k++) {
        const a = (k / 72) * Math.PI * 2;
        for (const r of [h * 0.6, h, h * 3]) {
          const p = goalPointer(w / 2 + Math.cos(a) * r, h / 2 + Math.sin(a) * r, w, h, null);
          if (p.seen) continue;
          expect(p.y).toBeGreaterThanOrEqual(P.TOP);
          expect(p.y).toBeLessThanOrEqual(h - P.BOTTOM_CLEAR);
          expect(p.x).toBeGreaterThanOrEqual(P.EDGE);
          expect(p.x).toBeLessThanOrEqual(w - P.EDGE);
          // Clear of RUN (radius 15) and of the gesture hint rows.
          expect(p.y + P.SIZE).toBeLessThan(h - 80 - 15);
        }
      }
    }
  });

  it('under the visor, a target on the screen but behind a band gets an arrow at the slit edge (2.1)', () => {
    const [w, h] = VIEWS[0];
    const slit = { top: 257, bottom: 363 };
    // In the play area, above the top band.
    const p = goalPointer(99, 159, w, h, slit);
    expect(p.seen).toBe(false);
    expect(p.y).toBe(slit.top + P.SIZE);
    expect(p.angle).toBeLessThan(0);
    // Inside the slit: seen.
    expect(goalPointer(99, 300, w, h, slit).seen).toBe(true);
  });

  it('under the visor the arrow stays inside the slit (and above the thumb buttons)', () => {
    const [w, h] = VIEWS[0];
    const slit = { top: 112, bottom: 207 };
    for (let k = 0; k < 72; k++) {
      const a = (k / 72) * Math.PI * 2;
      const p = goalPointer(w / 2 + Math.cos(a) * h, h / 2 + Math.sin(a) * h, w, h, slit);
      expect(p.seen).toBe(false);
      expect(p.y).toBeGreaterThanOrEqual(slit.top + P.SIZE);
      expect(p.y).toBeLessThanOrEqual(slit.bottom - P.SIZE);
    }
    // A slit reaching low on the screen: not down among the buttons.
    const low = { top: 200, bottom: 420 };
    expect(goalPointer(w + 50, 400, w, h, low).y).toBe(h - P.BOTTOM_CLEAR);
    // A slit wholly below that line (he stands among the buttons): at its top edge, in sight.
    const lower = { top: 300, bottom: 420 };
    expect(goalPointer(w + 50, 400, w, h, lower).y).toBe(lower.top + P.SIZE);
    // A slit too thin for the arrow: at its top edge.
    const thin = { top: 100, bottom: 110 };
    expect(goalPointer(w + 50, 105, w, h, thin).y).toBe(thin.top + P.SIZE);
  });

  it("the name sits above a target in view, not under the HUD, and inside the view", () => {
    const [w, h] = VIEWS[0];
    const seen = goalPointer(100, 300, w, h, null);
    expect(captionCentre(seen, 72, 18, w, h)).toEqual({ x: 100, y: 300 - P.CAPTION_LIFT });
    expect(captionCentre(goalPointer(100, 75, w, h, null), 72, 18, w, h).y).toBe(P.TOP);
    expect(captionCentre(goalPointer(w - 2, 300, w, h, null), 72, 18, w, h).x).toBe(w - 4 - 36);
  });

  it('the name of a tall goal (1.1\'s ivy gate) sits one text height over its top, not across it', () => {
    const [w, h] = VIEWS[0];
    const seen = goalPointer(100, 300, w, h, null);
    // 50 px tall: the name's box (18 px high) ends 9 px over the top.
    expect(captionCentre(seen, 72, 18, w, h, 50)).toEqual({ x: 100, y: 300 - 50 - 18 });
    // A goal too low for that keeps the usual place; under the HUD it still stops at TOP.
    expect(captionCentre(seen, 72, 8, w, h, 4).y).toBe(300 - P.CAPTION_LIFT);
    expect(captionCentre(goalPointer(100, 120, w, h, null), 72, 18, w, h, 50).y).toBe(P.TOP);
    // Off the view the name stays beside the arrow, however tall the goal.
    const off = goalPointer(w + 200, 214, w, h, null);
    expect(captionCentre(off, 72, 18, w, h, 50)).toEqual(captionCentre(off, 72, 18, w, h));
  });

  it('the name sits beside the arrow, toward the middle of the screen, without covering it', () => {
    const [w, h] = VIEWS[0];
    const tw = 72;
    const th = 18;
    const right = goalPointer(w + 200, 214, w, h, null);
    const c = captionCentre(right, tw, th, w, h);
    expect(c.x + tw / 2).toBeLessThanOrEqual(right.x - P.SIZE);
    expect(c.y).toBe(right.y);
    const up = goalPointer(w / 2, -300, w, h, null);
    const cu = captionCentre(up, tw, th, w, h);
    expect(cu.y - th / 2).toBeGreaterThanOrEqual(up.y + P.SIZE);
    for (let k = 0; k < 72; k++) {
      const a = (k / 72) * Math.PI * 2;
      const p = goalPointer(w / 2 + Math.cos(a) * h, h / 2 + Math.sin(a) * h, w, h, null);
      const cc = captionCentre(p, tw, th, w, h);
      expect(cc.x - tw / 2).toBeGreaterThanOrEqual(4);
      expect(cc.x + tw / 2).toBeLessThanOrEqual(w - 4);
      expect(cc.y - th / 2).toBeGreaterThanOrEqual(4);
      expect(cc.y + th / 2).toBeLessThanOrEqual(h - 4);
    }
  });

  it("a name as wide as CAPTION_MAX_W (THE IVY GATE, SANTINA'S GATE, THE CHAIR LEG on one line) stays in view, off the arrow", () => {
    // The pixel font is 8 px a character (monospace): a line holds CAPTION_MAX_W / 8 of them.
    for (const name of ['THE IVY GATE', "SANTINA'S GATE", 'THE CHAIR LEG']) expect(name.length).toBeLessThanOrEqual(Math.floor(P.CAPTION_MAX_W / 8));
    const tw = P.CAPTION_MAX_W;
    const th = 8;
    for (const [w, h] of VIEWS) {
      for (let k = 0; k < 72; k++) {
        const a = (k / 72) * Math.PI * 2;
        const p = goalPointer(w / 2 + Math.cos(a) * h, h / 2 + Math.sin(a) * h, w, h, null);
        const c = captionCentre(p, tw, th, w, h);
        expect(c.x - tw / 2).toBeGreaterThanOrEqual(4);
        expect(c.x + tw / 2).toBeLessThanOrEqual(w - 4);
        // The arrow (SIZE px round its point) and the name's box do not meet.
        const dx = Math.max(0, Math.abs(p.x - c.x) - tw / 2);
        const dy = Math.max(0, Math.abs(p.y - c.y) - th / 2);
        expect(Math.hypot(dx, dy)).toBeGreaterThan(P.SIZE);
      }
    }
  });
});

describe('the goal pointer held sideways (OPTIONS > LANDSCAPE)', () => {
  const P = STORY.GOAL_POINTER;
  const [w, h] = [430, 200];

  it('keeps the arrow between the short HUD band and the bottom, at the edges', () => {
    for (const [vx, vy] of [
      [-200, -300],
      [900, -50],
      [900, 400],
      [-100, 500],
      [215, -400],
      [215, 900],
    ] as const) {
      const p = goalPointer(vx, vy, w, h, null);
      expect(p.seen).toBe(false);
      expect(p.y).toBeGreaterThanOrEqual(P.LANDSCAPE_TOP);
      expect(p.y).toBeLessThanOrEqual(h - P.LANDSCAPE_BOTTOM_CLEAR);
      expect(p.x).toBeGreaterThanOrEqual(P.EDGE);
      expect(p.x).toBeLessThanOrEqual(w - P.EDGE);
    }
  });

  it('sees a target just under the HUD band, which upright would still be under the HUD', () => {
    expect(goalPointer(215, 60, w, h, null).seen).toBe(true);
    expect(goalPointer(108, 60, 216, 400, null).seen).toBe(false);
  });

  it('lifts the name of a target in sight no higher than the band', () => {
    const p = goalPointer(215, 62, w, h, null);
    expect(captionCentre(p, 60, 8, w, h).y).toBeGreaterThanOrEqual(P.LANDSCAPE_TOP);
  });

  it('stays inside the visor slit', () => {
    const p = goalPointer(900, -100, w, h, { top: 60, bottom: 150 });
    expect(p.y).toBeGreaterThanOrEqual(60 + P.SIZE);
    expect(p.y).toBeLessThanOrEqual(150 - P.SIZE);
  });

  it('keeps the name off the thumb buttons and the resting joystick, at every sideways size, either hand', () => {
    const circleHitsBox = (cx: number, cy: number, r: number, x: number, y: number, bw: number, bh: number) => {
      const nx = Math.max(x, Math.min(cx, x + bw));
      const ny = Math.max(y, Math.min(cy, y + bh));
      return Math.hypot(cx - nx, cy - ny) < r;
    };
    for (const [vw, vh] of [
      [430, 200],
      [457, 206],
      [480, 216],
      [523, 235],
      [341, 211],
    ] as const) {
      const b = storyTouchLayout(vw, vh).buttons;
      for (const mirrored of [false, true]) {
        const mx = (x: number) => (mirrored ? vw - x : x);
        const ghost = ghostJoystickAt(vw, vh, mirrored);
        const round = [
          { x: mx(b.barkX), y: b.barkY, r: b.barkR },
          { x: mx(b.runX!), y: b.runY!, r: b.runR! },
          { x: mx(b.switchX!), y: b.switchY!, r: b.switchR! },
          { x: ghost.x, y: ghost.y, r: INPUT.JOYSTICK_RADIUS },
        ];
        const targets: Array<[number, number]> = [];
        for (let a = 0; a < 360; a += 5) {
          const r = (a * Math.PI) / 180;
          targets.push([vw / 2 + Math.cos(r) * vw, vh / 2 + Math.sin(r) * vh]);
        }
        // In sight near the bottom corners.
        for (const tx of [20, 60, 100, vw - 100, vw - 60, vw - 20]) targets.push([tx, vh - 24]);
        for (const tw of [24, 64, P.CAPTION_MAX_W]) {
          for (const [tx, ty] of targets) {
            const p = goalPointer(tx, ty, vw, vh, null, 50);
            const c = captionCentre(p, tw, 8, vw, vh, 0, 50);
            for (const k of round) {
              expect(circleHitsBox(k.x, k.y, k.r, c.x - tw / 2, c.y - 4, tw, 8), `${vw}x${vh} ${mirrored ? 'left' : 'right'} hand, name ${tw} px for (${Math.round(tx)}, ${Math.round(ty)}) at (${c.x}, ${c.y})`).toBe(false);
            }
          }
        }
      }
    }
  });

  it('keeps under the HUD band when a long objective and a mode bar take it lower', () => {
    const [tw, th] = [341, 211];
    // 1.2's courage walk on a 4:3 tablet: the objective wraps to three lines, the NERVE bar under it.
    const band = 65;
    const up = goalPointer(170, -300, tw, th, null, band);
    expect(up.seen).toBe(false);
    expect(up.y - P.SIZE).toBeGreaterThanOrEqual(band);
    expect(goalPointer(170, 58, tw, th, null, band).seen).toBe(false);
    const seen = goalPointer(170, band + 8, tw, th, null, band);
    expect(seen.seen).toBe(true);
    expect(captionCentre(seen, 60, 8, tw, th, 0, band).y - 4).toBeGreaterThanOrEqual(band);
    // A short band changes nothing.
    expect(goalPointer(170, -300, tw, th, null, 50)).toEqual(goalPointer(170, -300, tw, th, null));
  });

  it('upright, ignores the HUD band: every place as it always was', () => {
    for (const [vx, vy] of [
      [-200, -300],
      [900, 400],
      [100, 75],
    ] as const) {
      expect(goalPointer(vx, vy, 216, 430, null, 120)).toEqual(goalPointer(vx, vy, 216, 430, null));
      const p = goalPointer(vx, vy, 216, 430, null);
      expect(captionCentre(p, 64, 8, 216, 430, 0, 120)).toEqual(captionCentre(p, 64, 8, 216, 430));
    }
  });
});
