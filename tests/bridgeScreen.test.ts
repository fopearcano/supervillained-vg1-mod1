import { describe, expect, it } from 'vitest';
import { C, STORY } from '../src/config';
import { CHARACTERS, costumeFor, PLAY_AS } from '../src/core/assets/manifest';
import { dreamSkin } from '../src/systems/campaign/costumes';
import { UPRIGHT_NOTICE_TOP } from '../src/ui/hud/noticeStack';
import {
  barRoom,
  BRIDGE_EMPEROR,
  BRIDGE_WAIT,
  bridgeBarLabels,
  bridgeEmperor,
  bridgeHillX,
  bridgeLayout,
  bridgeShoutX,
  bridgeShoutY,
  bridgeSky,
  bridgeUpright,
  bridgeWaitLabel,
} from '../src/ui/minigames/bridgeView';
import { BRIDGE_HILL_TOP, bridgeSideways, LADDER_SIDE, SIDEWAYS_TOP, type Rect } from '../src/ui/minigames/sideways';

/**
 * The flying bridge's screen (ui/minigames/bridgeView.ts): upright, from the narrowest and
 * shortest view (192 x 310, DISPLAY.MIN_WIDTH at MAX_ASPECT) to the tallest (270 x 643), with the
 * default capture (216 x 464) between; held sideways it is tests/minigamesSideways.test.ts.
 */
const UPRIGHT: Array<[number, number]> = [
  [192, 310],
  [216, 348],
  [216, 464],
  [270, 435],
  [270, 437],
  [270, 643],
];
const SIDEWAYS: Array<[number, number]> = [
  [430, 200],
  [480, 216],
  [523, 235],
  [341, 211],
  [320, 198],
  [642, 270],
];
/** The first notice under the HUD upright, two lines long, and the 4 px under it (NoticeStack). */
const FIRST_NOTICE_BOTTOM = UPRIGHT_NOTICE_TOP + 2 * 8 + 2 + 4;
/** The shout's text: one line of the 8-px font. */
const SHOUT_H = 8;
const inside = (r: Rect, w: number, h: number) => r.x >= 0 && r.y >= 0 && r.x + r.w <= w && r.y + r.h <= h;

describe('the flying bridge upright', () => {
  for (const [w, h] of UPRIGHT) {
    it(`keeps Mourtzouphlos under the first notice, the tower over the sea and the ship over the bar at ${w} x ${h}`, () => {
      const L = bridgeUpright(w, h);
      expect(bridgeLayout(w, h)).toEqual(L);
      // His tents and his head stand under a first notice of two lines.
      expect(L.storeyTop - BRIDGE_HILL_TOP.TENTS).toBeGreaterThanOrEqual(FIRST_NOTICE_BOTTOM);
      expect(L.storeyTop - BRIDGE_HILL_TOP.EMPEROR).toBeGreaterThanOrEqual(FIRST_NOTICE_BOTTOM);
      // The openings (their arches 11 px over the row) in the storey, masonry (16 px at least) to the sea.
      expect(L.openY - 11).toBeGreaterThan(L.storeyTop);
      expect(L.seaY - (L.openY + 12)).toBeGreaterThanOrEqual(16);
      // The bridge's end in the trough: under the openings, over the mast top, above his head.
      expect(L.lowY).toBeGreaterThan(L.openY + 6);
      expect(L.lowY).toBeLessThan(L.mastTopY);
      expect(L.lowY).toBeLessThan(L.deckY + 2 - 36);
      // The hull (16 px under the deck) over the bar; the bar's zones inside the view, on what they name.
      expect(L.deckY + 16).toBeLessThanOrEqual(L.bar.y + 4);
      for (const z of L.zones) expect(inside(z, w, h)).toBe(true);
      expect(L.zones[0].x + L.zones[0].w).toBeLessThan(w * LADDER_SIDE);
      expect(L.zones[2].x).toBeGreaterThan(w * (1 - LADDER_SIDE));
      expect(L.faceX0).toBeGreaterThan(0);
      expect(L.faceX1).toBeLessThan(w);
    });
  }

  it('lays a tall view out as it was (a third down), and lowers the tower only where the notices would cover the hillock', () => {
    expect(bridgeUpright(216, 464).openY).toBe(Math.round(464 * 0.33));
    expect(bridgeUpright(270, 643).openY).toBe(Math.round(643 * 0.33));
    expect(bridgeUpright(216, 348).openY).toBeGreaterThan(Math.round(348 * 0.33));
  });
});

describe("Mourtzouphlos's shout", () => {
  it('upright, stands over his hillock with no notice showing, and under the notices when they reach it', () => {
    for (const [w, h] of UPRIGHT) {
      const L = bridgeUpright(w, h);
      expect(bridgeShoutY(L, w, h, 0, SHOUT_H)).toBe(L.storeyTop - 18);
      for (const clearTop of [UPRIGHT_NOTICE_TOP + 12, FIRST_NOTICE_BOTTOM, FIRST_NOTICE_BOTTOM + 22, FIRST_NOTICE_BOTTOM + 44]) {
        const y = bridgeShoutY(L, w, h, clearTop, SHOUT_H);
        // Its text (over its lower edge) starts under the notices, and never higher than over the hillock.
        expect(y - SHOUT_H, `${w} x ${h} under notices to ${clearTop}`).toBeGreaterThanOrEqual(clearTop);
        expect(y).toBeGreaterThanOrEqual(L.storeyTop - 18);
      }
    }
  });

  it('held sideways, stays under the HUD band whatever the notices do (they keep beside the meters)', () => {
    for (const [w, h] of SIDEWAYS) {
      const L = bridgeSideways(w, h);
      for (const clearTop of [0, 120]) expect(bridgeShoutY(L, w, h, clearTop, SHOUT_H) - SHOUT_H).toBeGreaterThanOrEqual(SIDEWAYS_TOP);
    }
  });

  it('over his hillock while there is room; pushed down onto him, beside it on the left, never over his face or his tents', () => {
    // 'COME HITHER!' (12 letters), the longer of his two shouts.
    const textW = 12 * 8;
    for (const [w, h] of [...UPRIGHT, ...SIDEWAYS]) {
      const L = bridgeLayout(w, h);
      const hillX = bridgeHillX(L);
      for (const clearTop of [0, FIRST_NOTICE_BOTTOM, FIRST_NOTICE_BOTTOM + 22]) {
        const y = bridgeShoutY(L, w, h, clearTop, SHOUT_H);
        const x = bridgeShoutX(L, w, y, textW);
        const where = `${w} x ${h} under notices to ${clearTop}`;
        // Inside the view.
        expect(x - textW / 2, where).toBeGreaterThanOrEqual(0);
        expect(x + textW / 2, where).toBeLessThanOrEqual(w);
        if (y <= L.storeyTop - 18) {
          expect(x, where).toBe(Math.max(textW / 2 + 2, Math.min(w - textW / 2 - 2, hillX)));
          continue;
        }
        // Its text reaches down past his head's top: it stands clear of the left tent's skirt (21 px left of the hill's middle).
        expect(y - SHOUT_H, where).toBeLessThan(L.storeyTop + 16);
        expect(x + textW / 2, where).toBeLessThan(hillX - 21);
      }
    }
    // Held sideways it is always beside him: under the HUD's band it cannot stand over his head.
    for (const [w, h] of SIDEWAYS) {
      const L = bridgeSideways(w, h);
      expect(bridgeShoutY(L, w, h, 0, SHOUT_H)).toBeGreaterThan(L.storeyTop - BRIDGE_HILL_TOP.EMPEROR);
      expect(bridgeShoutX(L, w, bridgeShoutY(L, w, h, 0, SHOUT_H), textW) + textW / 2).toBeLessThan(bridgeHillX(L) - 21);
    }
  });
});

describe("the flying bridge's bar", () => {
  it('says where to tap, or names the keys, and every label fits its zone, the smallest views included', () => {
    // 192 x 310 is the narrowest upright phone view (DISPLAY.MIN_WIDTH), 320 x 198 the smallest sideways (a 16:10 tablet).
    for (const [w, h] of [...UPRIGHT, ...SIDEWAYS]) {
      const L = bridgeLayout(w, h);
      for (const hold of [false, true]) {
        for (const touch of [false, true]) {
          for (const crossed of [0, STORY.BRIDGE.CROSSERS]) {
            const labels = bridgeBarLabels(L, hold, touch, crossed, STORY.BRIDGE.CROSSERS);
            labels.forEach((text, k) => expect(text.length * 8, `${text} at ${w} x ${h}`).toBeLessThanOrEqual(barRoom(L.zones[k as 0 | 1 | 2])));
          }
        }
      }
    }
  });

  it('before the drop: DROP on every zone by touch; by keys SPACE in the middle and nothing on the sides', () => {
    const L = bridgeLayout(216, 464);
    expect(bridgeBarLabels(L, false, true, 2, 6)).toEqual(['DROP', 'DROP 2/6', 'DROP']);
    expect(bridgeBarLabels(L, false, false, 2, 6)).toEqual(['', 'SPACE 2/6', '']);
    // Too narrow for the count: the key alone.
    expect(bridgeBarLabels(bridgeLayout(192, 310), false, false, 0, 6)).toEqual(['', 'SPACE', '']);
  });

  it('held: the sides haul (their arrows read as the keys too), the middle counts the men over', () => {
    for (const touch of [false, true]) expect(bridgeBarLabels(bridgeLayout(192, 310), true, touch, 3, 6)).toEqual(['< HAUL', 'OVER 3/6', 'HAUL >']);
  });

  it("a missed drop's wait: every word fits the middle zone, the sides say nothing, the colour says whose fault", () => {
    // 180 x 291 and 187 x 302: narrower and shorter than any screen gives (DISPLAY.MIN_WIDTH), the narrowest known to fit.
    for (const [w, h] of [...UPRIGHT, ...SIDEWAYS, [180, 291], [187, 302]] as Array<[number, number]>) {
      const room = barRoom(bridgeLayout(w, h).zones[1]);
      for (const word of Object.values(BRIDGE_WAIT)) expect(word.length * 8, `${word} at ${w} x ${h}`).toBeLessThanOrEqual(room);
    }
    const L = bridgeLayout(216, 464);
    for (const touch of [false, true]) expect(bridgeBarLabels(L, false, touch, 0, 6, 'STEADY!')).toEqual(['', 'STEADY!', '']);
    // Held, the wait has no say (a tear's wait begins back at the drop).
    expect(bridgeBarLabels(L, true, true, 2, 6, 'TORN!')).toEqual(['< HAUL', 'OVER 2/6', 'HAUL >']);
    expect(bridgeWaitLabel('', 0)).toBeNull();
    expect(bridgeWaitLabel('air', 1)).toEqual({ text: 'TOO LOW', color: C.orange });
    expect(bridgeWaitLabel('stone', 1)).toEqual({ text: 'ON STONE', color: C.orange });
    expect(bridgeWaitLabel('axe', 1)).toEqual({ text: 'AXES!', color: C.red });
    expect(bridgeWaitLabel('tore', 0)).toEqual({ text: 'TORN!', color: C.red });
    for (const cause of ['air', 'stone', 'axe'] as const) expect(bridgeWaitLabel(cause, 2)).toEqual({ text: 'STEADY!', color: C.red });
    expect(bridgeWaitLabel('tore', 3)).toEqual({ text: 'TORN!', color: C.red });
  });
});

describe('Mourtzouphlos on his hillock', () => {
  it('is never the dog at the ropes: the crowned Bagnaskiz, or the crowned king when Bagnaskiz is played', () => {
    for (const as of PLAY_AS) {
      const skin = costumeFor(as, dreamSkin());
      const face = bridgeEmperor(skin);
      expect(face, as).not.toBe(skin);
      expect(face, as).toBe(as === 'bagnaskiz' ? 'king' : BRIDGE_EMPEROR);
      // The same cell and anchor: his head as high over the hillock (BRIDGE_HILL_TOP.EMPEROR).
      const def = CHARACTERS[face];
      const emperor = CHARACTERS[BRIDGE_EMPEROR];
      expect([def.frameW, def.frameH, def.anchorY], as).toEqual([emperor.frameW, emperor.frameH, emperor.anchorY]);
      expect(def.anims.idle, as).toBeDefined();
    }
  });
});

describe('the dawn sky', () => {
  it('reduced to the size it is drawn at: it covers the view down to the sea, centred as before', () => {
    const [artW, artH] = [2172, 724];
    for (const [w, h] of [...UPRIGHT, ...SIDEWAYS, [180, 291]] as Array<[number, number]>) {
      const { seaY } = bridgeLayout(w, h);
      const { dw, dh, win } = bridgeSky(w, seaY, artW, artH);
      const at = `${w} x ${h}`;
      expect([win.w, win.h], at).toEqual([w, seaY]);
      expect(win.x, at).toBeGreaterThanOrEqual(0);
      expect(win.x, at).toBeLessThanOrEqual(dw - w);
      expect(win.y, at).toBe(dh - seaY);
      expect(win.y, at).toBeGreaterThanOrEqual(0);
      // As the scaled sprite stood before: x = round(spare / 2), its bottom at the sea.
      expect(win.x, at).toBe(-Math.round((w - dw) / 2) || 0);
      // The painting's proportions kept (to a pixel).
      expect(Math.abs(dw / artW - dh / artH), at).toBeLessThan(1 / artH);
    }
    // As measured: the sizes it is reduced to.
    expect(bridgeSky(216, bridgeLayout(216, 464).seaY, artW, artH)).toMatchObject({ dw: 807, dh: 269, win: { x: 295 } });
    expect(bridgeSky(430, bridgeLayout(430, 200).seaY, artW, artH)).toMatchObject({ dw: 430, dh: 143, win: { x: 0, y: 14 } });
  });
});
