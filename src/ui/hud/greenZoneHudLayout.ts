/**
 * The Green Zone HUD held sideways (OPTIONS > LANDSCAPE: a view wider than tall), pure (tested in
 * tests/landscapeWalkHud.test.ts); greenZoneHud.ts lays it out from this. Upright the HUD keeps its
 * own layout (the video's: stats top-left, lives / HUNGER / MENU top-right, radar, SCORE, TIME and
 * Level along the bottom).
 *
 * Sideways the screen is short and its bottom corners are the thumbs' (joystick, buttons), so the
 * whole HUD goes along the top, side by side: the stats box and its stars top-left as upright,
 * the TIME box with SCORE under it beside them, the Level box with the zone's name under it beside
 * the top-right block (lives, HUNGER, MENU, as upright). The radar goes under the stars, or under
 * MENU when the buttons are on the left (CONTROLS > HAND: LEFT), clear of the RUN button. On a view
 * too narrow for the Level box up there (a 4:3 tablet) it goes to the bottom middle, between the
 * thumbs. The middle of the top band stays clear: he walks that way.
 */

export interface Box {
  x: number;
  y: number;
  w: number;
  h: number;
}

/** Where things go: boxes, and the top-left (or the anchor named) of the texts. */
export interface GreenZoneHudLandscape {
  stats: Box;
  /** The first star's top-left; the five go STAR_STEP px apart. */
  stars: { x: number; y: number };
  /** The lives box, beside the dog's face (at `face`). */
  lives: Box;
  face: { x: number; y: number };
  /** The HUNGER label's top-right, and the bar. */
  hungerLabel: { x: number; y: number };
  hunger: Box;
  /** MENU's three lines (top-left) and its label's top-right; the button's centre and radius. */
  menuIcon: { x: number; y: number };
  menuLabel: { x: number; y: number };
  menuButton: { x: number; y: number; r: number };
  time: Box;
  /** SCORE's top-left. */
  score: { x: number; y: number };
  level: Box;
  /** The zone's name: its top-right (the text is right-aligned, over the Level box's right side). */
  zone: { x: number; y: number };
  /** The radar's centre. */
  radar: { x: number; y: number };
}

/** The HUD's margin, as upright. */
const M = 3;
export const STAR_STEP = 13;
const STATS_W = 92;
const TIME_W = 98;
const LEVEL_W = 70;
const BOX_H = 15;
/** Room kept for the zone's name ("Green Zone": 10 letters of 8 px). */
export const ZONE_TEXT_W = 80;
/** Room between two things side by side along the top. */
const GAP = 8;

/** The HUNGER bar's width, as upright. */
export function hungerWidth(w: number): number {
  return Math.min(88, Math.floor(w * 0.42));
}

/** Whether the Level box and the zone's name fit along the top between the TIME box and the top-right block. */
export function levelOnTop(w: number): boolean {
  const timeRight = M + STATS_W + 6 + TIME_W;
  const levelX = w - M - hungerWidth(w) - GAP - LEVEL_W;
  return levelX + LEVEL_W - 1 - ZONE_TEXT_W >= timeRight + GAP;
}

/**
 * The HUD's places on a `w` x `h` view held sideways; `leftHanded`: the buttons are on the left
 * (CONTROLS > HAND), so the radar goes to the right, under MENU. `radarR` is the radar's radius.
 */
export function greenZoneHudLandscape(w: number, h: number, leftHanded: boolean, radarR: number): GreenZoneHudLandscape {
  const hungerW = hungerWidth(w);
  const faceX = w - M - 17;
  const my = M + 39;
  const time: Box = { x: M + STATS_W + 6, y: M, w: TIME_W, h: BOX_H };
  const level: Box = levelOnTop(w)
    ? { x: w - M - hungerW - GAP - LEVEL_W, y: M, w: LEVEL_W, h: BOX_H }
    : { x: Math.round(w / 2 - LEVEL_W / 2), y: h - M - BOX_H, w: LEVEL_W, h: BOX_H };
  // The zone's name under the Level box along the top; over it at the bottom.
  const zoneY = level.y === M ? M + BOX_H + 3 : level.y - 12;
  const starsBottom = M + 37 + 11;
  const menuBottom = my + 10 + 8;
  return {
    stats: { x: M, y: M, w: STATS_W, h: 33 },
    stars: { x: M + 2, y: M + 37 },
    lives: { x: faceX - 28, y: M + 1, w: 26, h: 13 },
    face: { x: faceX, y: M },
    hungerLabel: { x: w - M, y: M + 18 },
    hunger: { x: w - M - hungerW, y: M + 28, w: hungerW, h: 7 },
    menuIcon: { x: w - M - 14, y: my },
    menuLabel: { x: w - M, y: my + 10 },
    menuButton: { x: w - M - 16, y: my + 8, r: 16 },
    time,
    score: { x: time.x + 2, y: time.y + BOX_H + 3 },
    level,
    zone: { x: level.x + LEVEL_W - 1, y: zoneY },
    radar: leftHanded ? { x: w - M - radarR - 2, y: menuBottom + 4 + radarR } : { x: M + radarR + 2, y: starsBottom + 5 + radarR },
  };
}

/**
 * The attack banner's lines held sideways (centred; y of the centre for the big ones, of the top
 * for the small ones): under the top band's middle, above Zampanò (his feet are about 18 px below
 * the middle of the view, his head 30 px above them).
 */
export const BANNER_LANDSCAPE = { LINE1: 50, LINE2: 70, SMALL: 34, HINT: 46, SAVED: 56 } as const;
