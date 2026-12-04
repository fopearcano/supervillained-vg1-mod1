import { describe, expect, it } from 'vitest';
import {
  HUD_COLUMN,
  mergeNoticeText,
  NOTICE_LANDSCAPE,
  SIDEWAYS_HUD,
  SIDEWAYS_PAUSE,
  sidewaysColumnPlates,
  sidewaysNoticeBands,
  sidewaysPauseTop,
  textPlate,
  type Rect,
} from '../src/ui/story/storyHudLayout';
import { SIDEWAYS_DIALOGUE, sidewaysBoxHeight } from '../src/ui/story/storyLayout';
import { SIDEWAYS_TOP } from '../src/ui/minigames/sideways';
import { BRIDGE_NOTICES } from '../src/story/minigames/bridge';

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
      // Round what StoryHud draws there (HUD_COLUMN): the icons (centred, 9 px wide) and the bars.
      const C = HUD_COLUMN;
      expect(meters!.x).toBeLessThanOrEqual(w - C.ICON_X - C.ICON_HALF - SIDEWAYS_HUD.PAD);
      expect(meters!.x + meters!.w).toBeGreaterThanOrEqual(w - C.BAR_X + C.BAR_W + SIDEWAYS_HUD.PAD);
      expect(meters!.y).toBeLessThanOrEqual(C.ICON_Y - C.ICON_HALF);
      expect(meters!.y + meters!.h).toBeGreaterThanOrEqual(C.BAR_Y + 2 * C.ROW + C.BAR_H + SIDEWAYS_HUD.PAD);
      // MENU's plate: round the hamburger and the label (its shadow too) up to the meters' plate.
      expect(menu!.x).toBeLessThanOrEqual(w - C.LABEL_RIGHT - C.LABEL_W - SIDEWAYS_HUD.PAD);
      expect(menu!.x).toBeLessThanOrEqual(w - C.MENU_ICON_X - SIDEWAYS_HUD.PAD);
      expect(menu!.y).toBeLessThanOrEqual(C.MENU_ICON_Y - SIDEWAYS_HUD.PAD);
      expect(menu!.y + menu!.h).toBeGreaterThanOrEqual(C.LABEL_Y + 8 + 1);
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
  const N = NOTICE_LANDSCAPE;
  /** A notice's plate of `lines` lines at its widest, its text's top at `y`, in `band`. */
  const platesAt = (band: { cx: number; maxWidth: number }, y: number, lines: number): Rect => {
    const tw = fit(band.maxWidth);
    return { x: band.cx - tw / 2 - N.PAD, y: y - N.PAD_Y, w: tw + N.PAD * 2, h: lines * 8 + (lines - 1) * 2 + N.PAD_Y * 2 };
  };

  it('start right under a short HUD, beside the meters, their plates ending above a mini-game board', () => {
    for (const [w, h] of VIEWS) {
      // A title and an objective of one or two lines (the tablet's beat games): their plates end at 29 or 39.
      for (const lines of [1, 2]) {
        const textBottom = lines === 1 ? 29 : 39;
        const band = sidewaysNoticeBands(w, h, textBottom).beside!;
        expect(band, `${w} x ${h}, ${lines} line(s)`).not.toBeNull();
        expect(band.top).toBe(textBottom + N.PAD_Y);
        // A notice of one line, on its plate, ends by the board's top border (SIDEWAYS_TOP).
        expect(band.bottom).toBe(SIDEWAYS_TOP);
        const plate = platesAt(band, band.top, 1);
        expect(plate.y).toBe(textBottom);
        expect(plate.y + plate.h, `${w} x ${h}, ${lines} line(s)`).toBeLessThanOrEqual(SIDEWAYS_TOP);
        // Its plate, at its widest, keeps out of the meters' column and the HUD's text.
        expect(plate.x).toBeGreaterThanOrEqual(0);
        for (const c of sidewaysColumnPlates(w, true)) expect(overlap(plate, c), `${w} x ${h}`).toBe(false);
        for (const t of textPlates(w, lines)) expect(overlap(plate, t), `${w} x ${h}`).toBe(false);
      }
      // With the title alone, three notices of one line fit there; under one line of objective, one.
      const alone = sidewaysNoticeBands(w, h, 15).beside!;
      expect(alone.top + 3 * (8 + 2 * N.PAD_Y) - N.PAD_Y).toBeLessThanOrEqual(SIDEWAYS_TOP);
      const one = sidewaysNoticeBands(w, h, 29).beside!;
      expect(one.top + 2 * (8 + 2 * N.PAD_Y) - N.PAD_Y).toBeGreaterThan(SIDEWAYS_TOP);
      // A long notice keeps to one line on every phone (about 44 letters), 32 on the tablet.
      expect(fit(sidewaysNoticeBands(w, h, 29).beside!.maxWidth) / 8).toBeGreaterThanOrEqual(w < 400 ? 32 : 43);
    }
  });

  it("keep the flying bridge's notices (7.7) to one line there, under its objective of two lines", () => {
    // Over a board a notice that wraps is held, and every one behind it (NoticeStack.placeSideways).
    const texts: string[] = Object.values(BRIDGE_NOTICES).flat();
    for (const [w, h] of VIEWS) {
      const band = sidewaysNoticeBands(w, h, 39).beside!;
      for (const t of texts) expect(t.length * 8, `${t} at ${w} x ${h}`).toBeLessThanOrEqual(fit(band.maxWidth));
    }
  });

  it('have no room beside the meters when a notice of one line would cross the board, and go under the whole HUD', () => {
    for (const [w, h] of VIEWS) {
      // A mode meter under a one-line objective (its plate ends at 49), or under two lines (57); a
      // text ending at 41 leaves a line of notice ending 1 px over the board.
      for (const textBottom of [41, 49, 57]) {
        const { beside, under } = sidewaysNoticeBands(w, h, textBottom);
        expect(beside, `${w} x ${h}`).toBeNull();
        expect(under.cx).toBe(Math.round(w / 2));
        expect(under.maxWidth).toBe(w - 16);
        expect(under.top - N.PAD_Y).toBe(Math.max(SIDEWAYS_HUD.METERS_BOTTOM + SIDEWAYS_HUD.PAD, textBottom));
      }
      // Under the HUD, they reach no lower than the floor over the walks' gesture hints
      // (tests/landscapeWalkHud.test.ts), with room for four lines at least.
      const under = sidewaysNoticeBands(w, h, 57).under;
      expect(under.bottom).toBe(h - N.FLOOR_UP);
      expect(under.top + 4 * (8 + 2 * N.PAD_Y) - N.PAD_Y).toBeLessThanOrEqual(under.bottom);
    }
  });

  it('join a notice of the same words, or of the same meter counted, while it waits', () => {
    expect(mergeNoticeText('+1 SENTIMENT', '+1 SENTIMENT')).toBe('+2 SENTIMENT');
    expect(mergeNoticeText('+2 SENTIMENT', '+1 SENTIMENT')).toBe('+3 SENTIMENT');
    expect(mergeNoticeText('-2 SENTIMENT', '-10 SENTIMENT')).toBe('-12 SENTIMENT');
    expect(mergeNoticeText('STONE!', 'STONE!')).toBe('STONE!');
    expect(mergeNoticeText('-2 SENTIMENT: THE FEELING FADES', '-2 SENTIMENT: THE FEELING FADES')).toBe('-4 SENTIMENT: THE FEELING FADES');
    // Apart: other words, another meter, the other way.
    expect(mergeNoticeText('STONE!', 'PITCH!')).toBeNull();
    expect(mergeNoticeText('+1 SENTIMENT', '+1 GRACE')).toBeNull();
    expect(mergeNoticeText('+1 SENTIMENT', '-1 SENTIMENT')).toBeNull();
    expect(mergeNoticeText('-2 SENTIMENT', '-2 SENTIMENT: THE FEELING FADES')).toBeNull();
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
