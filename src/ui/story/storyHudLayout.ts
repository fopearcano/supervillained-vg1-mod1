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

import { SIDEWAYS_TOP } from '../minigames/sideways';
import { HINTS_H, HINTS_SIDEWAYS_BOTTOM } from '../touch/touchLayout';
import { SIDEWAYS_DIALOGUE, sidewaysBoxHeight } from './storyLayout';

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

/**
 * The HUD's right-hand column, MENU over the three meters, upright and sideways alike: x in px
 * left of the view's right edge, y from its top. StoryHud places the icons, the bars, the
 * hamburger and MENU from these, and the sideways plates (SIDEWAYS_HUD) are cut round them.
 */
export const HUD_COLUMN = {
  /** The meters' icons (9 px wide, centred): ICON_X left of the right edge, at ICON_Y + k * ROW. */
  ICON_X: 62,
  ICON_Y: 26,
  /** Half an icon's width, rounded down. */
  ICON_HALF: 4,
  /** The meters' bars: from BAR_X left of the right edge, at BAR_Y + k * ROW, BAR_W x BAR_H. */
  BAR_X: 51,
  BAR_Y: 28,
  BAR_W: 46,
  BAR_H: 4,
  /** From one meter to the next. */
  ROW: 9,
  /** The hamburger: three lines MENU_ICON_W wide from MENU_ICON_X left of the right edge, from MENU_ICON_Y, 3 px apart. */
  MENU_ICON_X: 17,
  MENU_ICON_Y: 4,
  MENU_ICON_W: 13,
  /** MENU's label (four letters of the 8-px font, LABEL_W): its right edge LABEL_RIGHT in from the right edge, its top at LABEL_Y. */
  LABEL_RIGHT: 3,
  LABEL_Y: 13,
  LABEL_W: 32,
} as const;

/** Plates: px round each block of the HUD sideways (beyond the text's drop shadow). */
const PLATE_PAD = 2;

/** The HUD sideways (px). */
export const SIDEWAYS_HUD = {
  PAD: PLATE_PAD,
  /** The plates' colour and opacity. */
  PLATE: 0x000000,
  PLATE_ALPHA: 0.65,
  /**
   * The right-hand column's plates, cut round HUD_COLUMN: their width from the right edge (the
   * meters' icons; MENU's label) and their rows (the hamburger's top; MENU's label with its
   * shadow, where the meters' plate starts; the third bar's lower edge).
   */
  COLUMN_W: HUD_COLUMN.ICON_X + HUD_COLUMN.ICON_HALF + PLATE_PAD,
  MENU_W: HUD_COLUMN.LABEL_RIGHT + HUD_COLUMN.LABEL_W + PLATE_PAD,
  MENU_TOP: HUD_COLUMN.MENU_ICON_Y - PLATE_PAD,
  METERS_TOP: HUD_COLUMN.LABEL_Y + 8 + 1,
  /** The meters' lower edge (the third bar's). */
  METERS_BOTTOM: HUD_COLUMN.BAR_Y + 2 * HUD_COLUMN.ROW + HUD_COLUMN.BAR_H,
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
  /** Plate round a notice's text, at its sides (its 1-px outline inside). */
  PAD: 3,
  /**
   * Above and below its text (its outline inside): two notices' plates touch, and a notice of one
   * line fits beside the meters under an objective of two lines (the tablet's beat games).
   */
  PAD_Y: 2,
  /** One row of the pixel font. */
  LINE: 8,
  /** Off each side when they go under the whole HUD (upright too: w - 16). */
  EDGE: 8,
  /**
   * Under the whole HUD their plates end at least this far above the view's bottom: over the
   * walks' gesture hints, which sit beside the buttons' arc (ui/touch/touchLayout.ts).
   */
  FLOOR_UP: HINTS_SIDEWAYS_BOTTOM + HINTS_H + 2,
} as const;

/** Where notices go: the first one's text top, their centre, where their text wraps and the line their plates end by. */
export interface NoticeBand {
  top: number;
  cx: number;
  maxWidth: number;
  bottom: number;
}

/**
 * The notices on a view `w` x `h` whose HUD's text (title, objective, mode meter) ends at
 * `textBottom` (its plates' lower edge). `beside`: when a notice of one line fits on its plate
 * between that text and a mini-game's board (SIDEWAYS_TOP, where the meters' column ends too),
 * they start right under the text, centred in the room left of MENU and the meters, so they keep
 * high, clear of what happens on the stage and of the board (null when it does not fit). `under`:
 * under the whole HUD, as wide as upright, down to the gesture hints. NoticeStack (ui/hud) puts
 * there what does not fit beside, unless a board is up.
 */
export function sidewaysNoticeBands(w: number, h: number, textBottom: number): { beside: NoticeBand | null; under: NoticeBand } {
  const H = SIDEWAYS_HUD;
  const N = NOTICE_LANDSCAPE;
  const columnBottom = H.METERS_BOTTOM + H.PAD;
  const under = { top: Math.round(Math.max(columnBottom, textBottom) + N.PAD_Y), cx: Math.round(w / 2), maxWidth: w - N.EDGE * 2, bottom: h - N.FLOOR_UP };
  const top = Math.round(textBottom + N.PAD_Y);
  if (top + N.LINE + N.PAD_Y > SIDEWAYS_TOP) return { beside: null, under };
  const left = H.PAD;
  const right = w - H.COLUMN_W - H.GAP;
  return { beside: { top, cx: Math.round((left + right) / 2), maxWidth: right - left - N.PAD * 2, bottom: SIDEWAYS_TOP }, under };
}

/** A notice that counts a change: its sign, its number and what changed (+1 SENTIMENT). */
const COUNTED = /^([+-])(\d+) (.+)$/;

/**
 * A notice pushed while another of the same colour waits for room (sideways, NoticeStack): the
 * text the two make together, or null when they stay apart. The same words wait once, and two
 * counted changes of one meter add up (+1 SENTIMENT and +1 SENTIMENT: +2 SENTIMENT), so a beat
 * game's hits never pile up behind the HUD.
 */
export function mergeNoticeText(waiting: string, pushed: string): string | null {
  const a = COUNTED.exec(waiting);
  const b = COUNTED.exec(pushed);
  if (a && b && a[1] === b[1] && a[3] === b[3]) return `${a[1]}${Number(a[2]) + Number(b[2])} ${a[3]}`;
  return waiting === pushed ? waiting : null;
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
