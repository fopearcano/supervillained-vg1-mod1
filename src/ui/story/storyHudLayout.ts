/**
 * The story HUD, its notices and the pause panel over them held sideways (a view wider than tall:
 * OPTIONS > LANDSCAPE). Pure rules, tested in tests/storyHudSideways.test.ts. Upright the HUD
 * (storyHud.ts), the notices (ui/hud/noticeStack.ts) and the pause menu (storyPauseScene.ts) keep
 * the layout they always had, with no plates.
 *
 * Sideways the HUD has no dark margin to sit on: the stage runs up to the top edge (7.1's bright
 * sand, a city wall, a passing soldier). Each block of it (the title, the objective, the mode
 * meter, MENU, the three meters) sits on a dark translucent plate just bigger than the block, and
 * so does each notice.
 */

import { SIDEWAYS_DIALOGUE, sidewaysBoxHeight } from './storyLayout';

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

/** The HUD sideways (px). */
export const SIDEWAYS_HUD = {
  /** Plates: px round each block (beyond the text's drop shadow), their colour and opacity. */
  PAD: 2,
  PLATE: 0x000000,
  PLATE_ALPHA: 0.65,
  /**
   * The right-hand column, MENU over the three meters: its plates' width from the right edge (the
   * meters' icons are centred at w - 62, 9 px wide; MENU's label ends at w - 3) and their rows (the
   * hamburger from y 4, the label at 13; the icons from 23, the third bar ending at 50).
   */
  COLUMN_W: 68,
  MENU_W: 37,
  MENU_TOP: 2,
  METERS_TOP: 22,
  /** The meters' lower edge (the third bar: y 28 + 2 x 9, 4 px high). */
  METERS_BOTTOM: 50,
  /** Room kept between the column's plates and a notice beside them. */
  GAP: 2,
} as const;

/** The column's plates on a view `w` wide: MENU's (while it shows) and the meters'. */
export function sidewaysColumnPlates(w: number, menu: boolean): Rect[] {
  const H = SIDEWAYS_HUD;
  const right = w - 1;
  const meters = { x: w - H.COLUMN_W, y: H.METERS_TOP, w: right - (w - H.COLUMN_W), h: H.METERS_BOTTOM + H.PAD - H.METERS_TOP };
  if (!menu) return [meters];
  return [{ x: w - H.MENU_W, y: H.MENU_TOP, w: right - (w - H.MENU_W), h: H.METERS_TOP - H.MENU_TOP }, meters];
}

/** The plate round a text block at (x, y), `tw` x `th` px with its 1-px drop shadow. */
export function textPlate(x: number, y: number, tw: number, th: number): Rect {
  const p = SIDEWAYS_HUD.PAD;
  return { x: x - p, y: y - p, w: tw + 1 + p * 2, h: th + 1 + p * 2 };
}

/** The notices sideways (px). */
export const NOTICE_LANDSCAPE = {
  /** Plate round a notice's text (its 1-px outline inside); two notices' plates touch. */
  PAD: 3,
  /** One row of the pixel font. */
  LINE: 8,
  /** Off each side when they go under the whole HUD (upright too: w - 16). */
  EDGE: 8,
  /**
   * Speech kept under the notices (StoryScene: the popups' top) comes back up this fast (px/s)
   * once they are gone, rather than jumping.
   */
  CLEAR_RETURN: 30,
} as const;

/** Where the notices go: the first one's top, the stack's centre and where their text wraps. */
export interface NoticeBand {
  top: number;
  cx: number;
  maxWidth: number;
  /** Beside the HUD's right-hand column (false: under the whole HUD, across the view). */
  beside: boolean;
}

/**
 * The notices on a view `w` wide whose HUD's text (title, objective, mode meter) ends at
 * `textBottom` (its plates' lower edge). When a line fits there, they start right under the text,
 * centred in the room left of MENU and the meters, so they keep high, clear of what happens on the
 * stage and of a mini-game's board (from y 52, ui/minigames/sideways.ts); otherwise they go under
 * the whole HUD, as wide as upright.
 */
export function sidewaysNoticeBand(w: number, textBottom: number): NoticeBand {
  const H = SIDEWAYS_HUD;
  const N = NOTICE_LANDSCAPE;
  const columnBottom = H.METERS_BOTTOM + H.PAD;
  const beside = Math.round(textBottom + N.PAD);
  if (beside + N.LINE <= columnBottom) {
    const left = H.PAD;
    const right = w - H.COLUMN_W - H.GAP;
    return { top: beside, cx: Math.round((left + right) / 2), maxWidth: right - left - N.PAD * 2, beside: true };
  }
  return { top: Math.round(Math.max(columnBottom, textBottom) + N.PAD), cx: Math.round(w / 2), maxWidth: w - N.EDGE * 2, beside: false };
}

/**
 * The story's pause panel sideways: opaque (the notices, just under the short HUD, would show
 * through behind PAUSED), and above the dialogue box (its speaker's name) while a line of up to
 * CLEAR_ROWS rows shows (8-px rows, 3 px apart: dialogueBox.ts), GAP px over it.
 */
export const SIDEWAYS_PAUSE = { ALPHA: 1, CLEAR_ROWS: 3, GAP: 4, MARGIN: 4 } as const;

/** The pause panel's top on a view `h` high, for a panel `panelH` high: centred, unless that would cross the dialogue box. */
export function sidewaysPauseTop(h: number, panelH: number): number {
  const P = SIDEWAYS_PAUSE;
  const rows = P.CLEAR_ROWS * 8 + (P.CLEAR_ROWS - 1) * 3;
  const boxTop = h - SIDEWAYS_DIALOGUE.BOTTOM - sidewaysBoxHeight(rows);
  return Math.max(P.MARGIN, Math.min(Math.round(h / 2 - panelH / 2), boxTop - P.GAP - panelH));
}
