import { describe, expect, it } from 'vitest';
import { AMBUSH, INPUT } from '../src/config';
import type { Rect } from '../src/core/math/depth';
import { KEPT_GAP, keptPlace } from '../src/core/math/keptPlace';
import { BANNER_JITTER, BANNER_LANDSCAPE, bannerTitleBoxes, greenZoneHudLandscape, landscapeKeepOut, levelOnTop } from '../src/ui/hud/greenZoneHudLayout';
import { ghostJoystickAt, greenZoneTouchLayout } from '../src/ui/touch/touchLayout';
import { RADAR_R } from '../src/ui/hud/radar';

/** Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet. */
const VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
] as const;
const K = AMBUSH.VOICE_INSET;

/** The Green Zone's kept area on a `w` x `h` view (greenZoneScene: under the band, inside the sides). */
const areaOf = (w: number, h: number): Rect => ({ x: K.SIDE, y: K.LANDSCAPE_TOP, w: w - K.SIDE * 2, h: h - K.LANDSCAPE_TOP });
const keepOut = (w: number, h: number, left = false) => landscapeKeepOut(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_H, left, RADAR_R);
/** The box of a popup placed at (x, y) (bottom-centre). */
const box = (p: { x: number; y: number }, w: number, h: number): Rect => ({ x: p.x - w / 2, y: p.y - h, w, h });
const apart = (a: Rect, b: Rect, gap = KEPT_GAP) =>
  a.x >= b.x + b.w + gap || b.x >= a.x + a.w + gap || a.y >= b.y + b.h + gap || b.y >= a.y + a.h + gap;
const inside = (a: Rect, r: Rect) => a.x >= r.x - 1e-9 && a.x + a.w <= r.x + r.w + 1e-9 && a.y >= r.y - 1e-9 && a.y + a.h <= r.y + r.h + 1e-9;

describe('a popup kept in view held sideways (core/math/keptPlace.ts)', () => {
  const area = areaOf(430, 200);
  const corners = keepOut(430, 200);

  it('stays where it is when that place is free: only inside the sides and under the top', () => {
    expect(keptPlace(200, 120, 80, 8, area, corners, [])).toEqual({ x: 200, y: 120 });
    // Above the band in the middle: pulled under it, as the upright clamp does.
    expect(keptPlace(200, 10, 80, 8, area, corners, [])).toEqual({ x: 200, y: K.LANDSCAPE_TOP + 8 });
    // Past the right side: pulled in, and clear of MENU's label (the band's lowest line).
    const menu = corners[3]!;
    expect(menu.y + menu.h).toBe(K.LANDSCAPE_TOP);
    expect(keptPlace(500, 10, 80, 8, area, corners, [])).toEqual({ x: 430 - K.SIDE - 40, y: K.LANDSCAPE_TOP + KEPT_GAP + 8 });
    // At the top left the radar hangs under the band: just under it, still at the left.
    const radar = corners[2]!;
    expect(keptPlace(-50, 10, 80, 8, area, corners, [])).toEqual({ x: K.SIDE + 40, y: radar.y + radar.h + KEPT_GAP + 8 });
    // Wider than the area: in its middle.
    expect(keptPlace(30, 120, 500, 8, area, [], []).x).toBe(215);
  });

  it('does not print over one already placed: two clamped to the same line go one under the other (POLLUTION SURGE!)', () => {
    const w = 128;
    const h = 8;
    const first = keptPlace(200, 40, w, h, area, corners, []);
    const second = keptPlace(220, 30, w, h, area, corners, [box(first, w, h)]);
    expect(first).toEqual({ x: 200, y: K.LANDSCAPE_TOP + h });
    expect(apart(box(first, w, h), box(second, w, h))).toBe(true);
    expect(second).toEqual({ x: 220, y: first.y + h + KEPT_GAP });
    const third = keptPlace(210, 20, w, h, area, corners, [box(first, w, h), box(second, w, h)]);
    expect(third).toEqual({ x: 210, y: second.y + h + KEPT_GAP });
  });

  it('keeps out of the thumbs\' corners: a voice from the bottom right goes up over them, on its side', () => {
    // GET READY! (80 x 8) at the bottom right, under PEE and BARK.
    const p = keptPlace(380, 190, 80, 8, area, corners, []);
    const b = box(p, 80, 8);
    for (const c of corners) expect(apart(b, c)).toBe(true);
    expect(p.x).toBe(380);
    expect(p.y).toBe(200 - K.LANDSCAPE_CORNER_H - KEPT_GAP);
  });

  it('moves sideways instead when that is much the shorter way (an icon just inside a corner)', () => {
    const right = corners[1]!;
    const p = keptPlace(right.x + 4, 180, 30, 30, area, corners, []);
    expect(p.y).toBe(180);
    expect(p.x).toBe(right.x - KEPT_GAP - 15);
  });

  it('stays where the area puts it when there is no free place', () => {
    const all: Rect = { x: 0, y: 0, w: 430, h: 200 };
    expect(keptPlace(200, 120, 80, 8, area, [all], [])).toEqual({ x: 200, y: 120 });
  });

  it('finds a free place at every size, wherever it starts, for voices, the surge and the fetch', () => {
    for (const [w, h] of VIEWS) {
      const a = areaOf(w, h);
      const out = keepOut(w, h);
      for (const [bw, bh] of [
        [80, 8],
        [128, 8],
        [150, 17],
        [30, 30],
      ] as const) {
        for (let x = -40; x <= w + 40; x += 23) {
          for (let y = 0; y <= h + 20; y += 17) {
            const b = box(keptPlace(x, y, bw, bh, a, out, []), bw, bh);
            expect(inside(b, a), `${w}x${h} ${bw}x${bh} at ${x},${y}`).toBe(true);
            for (const r of out) expect(apart(b, r), `${w}x${h} ${bw}x${bh} at ${x},${y}`).toBe(true);
          }
        }
      }
    }
  });
});

describe('the attack banner\'s big lines held sideways (bannerTitleBoxes)', () => {
  /** GREEN ZONE and UNDER ATTACK at double size: 8-px glyphs, 16 px a letter. */
  const LINE1 = { w: 10 * 16, h: 16 };
  const LINE2 = { w: 12 * 16, h: 16 };

  it('cover each line where it shows, centred at its row, as far as its jitter moves it', () => {
    for (const [w] of VIEWS) {
      const [one, two] = bannerTitleBoxes(w, LINE1, LINE2);
      const cx = Math.round(w / 2);
      for (const [b, t, y] of [
        [one!, LINE1, BANNER_LANDSCAPE.LINE1],
        [two!, LINE2, BANNER_LANDSCAPE.LINE2],
      ] as const) {
        for (const j of [-BANNER_JITTER, 0, BANNER_JITTER]) {
          // The text body as PixelText draws it with its origin in the middle, moved j px.
          expect(inside({ x: cx + j - t.w / 2, y: y - t.h / 2, w: t.w, h: t.h }, b), `${w}`).toBe(true);
        }
        expect(b.h).toBe(t.h);
      }
    }
  });

  it('while they show, two surges clamped to the top go under UNDER ATTACK, off each other, at every size', () => {
    const w0 = 16 * 8;
    const h0 = 8;
    for (const [w, h] of VIEWS) {
      const a = areaOf(w, h);
      const title = bannerTitleBoxes(w, LINE1, LINE2);
      const out = [...keepOut(w, h), ...title];
      const where = `${w}x${h}`;
      // Both spawned above the band, about the middle (the polluted tiles), as at the attack's start.
      const first = keptPlace(w / 2 - 20, 20, w0, h0, a, out, []);
      const second = keptPlace(w / 2 + 10, 10, w0, h0, a, out, [box(first, w0, h0)]);
      for (const p of [first, second]) {
        const b = box(p, w0, h0);
        expect(inside(b, a), where).toBe(true);
        for (const r of out) expect(apart(b, r), `${where}: ${JSON.stringify(r)}`).toBe(true);
        // Under the banner, not beside it: the view has no room for a surge beside UNDER ATTACK.
        expect(b.y, where).toBeGreaterThanOrEqual(title[1]!.y + title[1]!.h + KEPT_GAP);
      }
      expect(apart(box(first, w0, h0), box(second, w0, h0)), where).toBe(true);
    }
  });
});

describe('what the kept popups keep out of held sideways (landscapeKeepOut)', () => {
  it('the two bottom corners, the thumbs\', at every size', () => {
    for (const [w, h] of VIEWS) {
      for (const ch of [K.LANDSCAPE_CORNER_H, K.LANDSCAPE_CORNER_RUN_H]) {
        const [left, right] = landscapeKeepOut(w, h, K.LANDSCAPE_CORNER_W, ch, false, RADAR_R);
        expect(left).toEqual({ x: 0, y: h - ch, w: K.LANDSCAPE_CORNER_W, h: ch });
        expect(right).toEqual({ x: w - K.LANDSCAPE_CORNER_W, y: h - ch, w: K.LANDSCAPE_CORNER_W, h: ch });
      }
    }
  });

  it('the corners hold the Green Zone\'s buttons and the resting joystick, either hand (RUN in the taller ones)', () => {
    const circle = (x: number, y: number, r: number): Rect => ({ x: x - r, y: y - r, w: r * 2, h: r * 2 });
    for (const [w, h] of VIEWS) {
      const b = greenZoneTouchLayout(w, h).buttons;
      const ghost = ghostJoystickAt(w, h, false);
      // PEE with its droplets above-left (to 114 px in), BARK with its ring, RUN; the joystick's ring.
      const right = [circle(b.peeX, b.peeY, b.peeR), { x: w - 114, y: b.peeY - 26, w: 30, h: 26 }, circle(b.barkX, b.barkY, b.barkR + 2)];
      const run = circle(b.runX, b.runY, b.runR + 2);
      const joy = circle(ghost.x, ghost.y, INPUT.JOYSTICK_RADIUS);
      const [l, r] = keepOut(w, h);
      for (const c of right) expect(inside(c, r), `${w}x${h}`).toBe(true);
      expect(inside(joy, l), `${w}x${h}`).toBe(true);
      expect(inside(run, r)).toBe(false);
      expect(inside(run, landscapeKeepOut(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_RUN_H, false, RADAR_R)[1]!)).toBe(true);
      // The left hand mirrors all of it: the corners are the same width and height.
      expect(l.w).toBe(r.w);
      expect(l.h).toBe(r.h);
    }
  });

  it('the radar under the band, on the joystick\'s side for either hand', () => {
    for (const [w, h] of VIEWS) {
      for (const left of [false, true]) {
        const c = greenZoneHudLandscape(w, h, left, RADAR_R).radar;
        const r = keepOut(w, h, left)[2]!;
        expect(inside({ x: c.x - RADAR_R, y: c.y - RADAR_R, w: RADAR_R * 2, h: RADAR_R * 2 }, r)).toBe(true);
        expect(r.x < w / 2).toBe(!left);
      }
    }
  });

  it('MENU\'s icon and label at the right of the band, either hand', () => {
    for (const [w, h] of VIEWS) {
      for (const left of [false, true]) {
        const hud = greenZoneHudLandscape(w, h, left, RADAR_R);
        const r = keepOut(w, h, left)[3]!;
        // The label: right-aligned at menuLabel.x, its top at menuLabel.y, "MENU" 32 x 8; the icon 14 x 8 over it.
        expect(inside({ x: hud.menuLabel.x - 32, y: hud.menuLabel.y, w: 32, h: 8 }, r)).toBe(true);
        expect(inside({ x: hud.menuIcon.x, y: hud.menuIcon.y, w: 14, h: 8 }, r)).toBe(true);
        expect(r.x + r.w).toBeLessThanOrEqual(w);
      }
    }
  });

  it('and the Level box with the zone\'s name where they are at the bottom middle (a tablet)', () => {
    for (const [w, h] of VIEWS) {
      const out = keepOut(w, h);
      if (levelOnTop(w)) {
        expect(out).toHaveLength(4);
        continue;
      }
      expect(out).toHaveLength(5);
      const hud = greenZoneHudLandscape(w, h, false, 0);
      const r = out[4]!;
      expect(inside(hud.level, r)).toBe(true);
      // The zone's name: right-aligned at zone.x, 8 px tall, as wide as "Green Zone".
      expect(inside({ x: hud.zone.x - 80, y: hud.zone.y, w: 80, h: 8 }, r)).toBe(true);
    }
    expect(levelOnTop(341)).toBe(false);
  });
});
