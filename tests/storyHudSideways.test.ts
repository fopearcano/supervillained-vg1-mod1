import { describe, expect, it } from 'vitest';
import {
  NOTICE_LANDSCAPE,
  SIDEWAYS_HUD,
  SIDEWAYS_PAUSE,
  sidewaysColumnPlates,
  sidewaysNoticeBand,
  sidewaysPauseTop,
  textPlate,
  type Rect,
} from '../src/ui/story/storyHudLayout';
import { SIDEWAYS_DIALOGUE, sidewaysBoxHeight } from '../src/ui/story/storyLayout';
import { SIDEWAYS_TOP } from '../src/ui/minigames/sideways';

/** Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet. */
const VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
] as const;

const overlap = (a: Rect, b: Rect) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
/** The widest a line of the 8-px font can be within `maxWidth`. */
const fit = (maxWidth: number) => Math.floor(maxWidth / 8) * 8;

/** The HUD's text plates at their widest (storyHud.ts: the title at (4, 4) wraps at w - 70, the objective at w - 78). */
function textPlates(w: number, objectiveLines: number): Rect[] {
  const title = textPlate(4, 4, fit(w - 70), 8);
  const objH = objectiveLines * 8 + (objectiveLines - 1) * 2;
  const obj = textPlate(4, 18, fit(w - 78), objH);
  title.h = obj.y - title.y;
  return [title, obj];
}

describe('the story HUD held sideways', () => {
  it('puts MENU and the meters on two plates that touch, inside the view, clear of the text plates', () => {
    for (const [w, h] of VIEWS) {
      const [menu, meters] = sidewaysColumnPlates(w, true);
      expect(menu!.y + menu!.h, `${w} x ${h}`).toBe(meters!.y);
      expect(menu!.x + menu!.w).toBe(meters!.x + meters!.w);
      expect(meters!.x + meters!.w).toBeLessThanOrEqual(w);
      expect(meters!.y + meters!.h).toBe(SIDEWAYS_HUD.METERS_BOTTOM + SIDEWAYS_HUD.PAD);
      // The meters' icons are centred at w - 62 (9 px wide), the bars end at w - 5.
      expect(meters!.x).toBeLessThanOrEqual(w - 62 - 4 - SIDEWAYS_HUD.PAD);
      expect(meters!.x + meters!.w).toBeGreaterThanOrEqual(w - 5 + SIDEWAYS_HUD.PAD);
      for (const t of textPlates(w, 2)) {
        expect(overlap(t, menu!), `${w} x ${h}: text and MENU`).toBe(false);
        expect(overlap(t, meters!), `${w} x ${h}: text and meters`).toBe(false);
      }
      // Without MENU (under the pause menu) only the meters keep a plate.
      expect(sidewaysColumnPlates(w, false)).toEqual([meters]);
    }
  });

  it('steps the title and objective plates without a gap or an overlap', () => {
    const [title, obj] = textPlates(430, 1);
    expect(title!.y + title!.h).toBe(obj!.y);
    expect(obj!.y + obj!.h).toBe(18 + 8 + 1 + SIDEWAYS_HUD.PAD);
  });
});

describe('the story notices held sideways', () => {
  it('start right under a short HUD, beside the meters and clear of a mini-game board', () => {
    for (const [w, h] of VIEWS) {
      // A title and an objective of one or two lines: their plates end at 29 or 39.
      for (const lines of [1, 2]) {
        const textBottom = lines === 1 ? 29 : 39;
        const band = sidewaysNoticeBand(w, textBottom);
        expect(band.beside, `${w} x ${h}, ${lines} line(s)`).toBe(true);
        expect(band.top).toBe(textBottom + NOTICE_LANDSCAPE.PAD);
        // One line of text ends by the board's top (its heading is lower still).
        expect(band.top + NOTICE_LANDSCAPE.LINE).toBeLessThanOrEqual(SIDEWAYS_TOP);
        // Its plate, at its widest, keeps out of the meters' column.
        const tw = fit(band.maxWidth);
        const plate = { x: band.cx - tw / 2 - NOTICE_LANDSCAPE.PAD, y: band.top - NOTICE_LANDSCAPE.PAD, w: tw + NOTICE_LANDSCAPE.PAD * 2, h: 8 + NOTICE_LANDSCAPE.PAD * 2 };
        expect(plate.x).toBeGreaterThanOrEqual(0);
        for (const c of sidewaysColumnPlates(w, true)) expect(overlap(plate, c), `${w} x ${h}`).toBe(false);
        for (const t of textPlates(w, lines)) expect(overlap(plate, t), `${w} x ${h}`).toBe(false);
      }
      // A long notice keeps to one line on every phone (about 44 letters), 32 on the tablet.
      expect(fit(sidewaysNoticeBand(w, 29).maxWidth) / 8).toBeGreaterThanOrEqual(w < 400 ? 32 : 43);
    }
  });

  it('go under the whole HUD, as wide as upright, when its text and mode meter come down to the meters', () => {
    for (const [w, h] of VIEWS) {
      // A mode meter under a one-line objective (its plate ends at 49), or under two lines (57).
      for (const textBottom of [49, 57]) {
        const band = sidewaysNoticeBand(w, textBottom);
        expect(band.beside, `${w} x ${h}`).toBe(false);
        expect(band.cx).toBe(Math.round(w / 2));
        expect(band.maxWidth).toBe(w - 16);
        expect(band.top - NOTICE_LANDSCAPE.PAD).toBe(Math.max(SIDEWAYS_HUD.METERS_BOTTOM + SIDEWAYS_HUD.PAD, textBottom));
      }
    }
  });
});

describe('the story pause panel held sideways', () => {
  it('keeps above the dialogue box and its speaker for a line of up to three rows', () => {
    // Two columns of four rows (storyPauseScene.ts): 32 + 4 x 16 + 3 x 4 + 12.
    const panelH = 120;
    for (const [w, h] of VIEWS) {
      const top = sidewaysPauseTop(h, panelH);
      expect(top, `${w} x ${h}`).toBeGreaterThanOrEqual(SIDEWAYS_PAUSE.MARGIN);
      const boxTop = h - SIDEWAYS_DIALOGUE.BOTTOM - sidewaysBoxHeight(3 * 8 + 2 * 3);
      expect(top + panelH, `${w} x ${h}`).toBeLessThanOrEqual(boxTop - SIDEWAYS_PAUSE.GAP);
      // No higher than it has to be: centred when there is room.
      expect(top).toBeLessThanOrEqual(Math.round(h / 2 - panelH / 2));
    }
    // A tall view (or a short panel) keeps it centred.
    expect(sidewaysPauseTop(400, 120)).toBe(140);
  });
});
