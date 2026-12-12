import { STORY } from '../../config';

/**
 * The mini-games laid out sideways (OPTIONS > LANDSCAPE: a view wider than tall, about 430 x 200,
 * 341 x 211 on a 4:3 tablet, up to about 523 x 235): pure geometry, read by the views in
 * ui/minigames and the games in story/minigames (tests/minigamesSideways.test.ts). The upright
 * layouts are not here: they stay in the views as they were (but the beat games', rhythmUpright).
 */

/**
 * Sideways, the story HUD keeps the top of the screen: the scene's title, an objective of up to
 * two lines, the meters and MENU end above this line, so a game starts under it.
 */
export const SIDEWAYS_TOP = 52;

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

/**
 * The beat games (4.1, 4.3: ui/minigames/rhythmView.ts), upright and sideways alike: a box holding
 * the hit frame, the status, the score and the hint; the cues come down a track to the hit frame
 * (upright from above, down the middle of the screen; sideways from the right, along the box); the
 * banners of the beats struck show beside the track, never on it.
 */
export interface RhythmLayout {
  box: Rect;
  /** The game's title (its top; centred, as every text of the board). */
  titleY: number;
  /** The hit frame's centre. */
  hitX: number;
  hitY: number;
  /** The way the track runs from the hit frame to where the cues come from (a unit step), and its length (px). */
  dx: number;
  dy: number;
  track: number;
  /** The status (its middle) and the widest it runs on one line; the score (its top); the hint (its middle). */
  statusY: number;
  statusW: number;
  scoreY: number;
  hintY: number;
  /** Where a banner may start: its left x in one of the zones (x to x + w), its top from tearTop to tearTop + tearBand. */
  tearZones: [{ x: number; w: number }, { x: number; w: number }];
  tearTop: number;
  tearBand: number;
  /** The line a banner's foot never goes below, above the box upright and above the track sideways. */
  tearFloor: number;
}

/** Half the widest cue word (RAISE: 5 letters of the 8-px font), and half the hit frame with its pulse. */
export const RHYTHM_CUE_HALF = 20;
export const RHYTHM_FRAME_HALF = 15;
/** Upright, the rails either side of the track, this far from its middle (the banners keep outside them). */
export const RHYTHM_RAIL = 24;
/** The banner a beat struck raises (the `banner` sprite: core/assets/manifest.ts). */
export const RHYTHM_BANNER = { W: 12, H: 26 } as const;
/** Sideways, the banners keep this far either side of the middle, clear of the title and the score (16 letters). */
const RHYTHM_TEXT_HALF = 68;

/**
 * Upright (the upright twin of rhythmSideways, below; the other games' upright layouts stay in
 * their views): at the bottom the box, with the hit frame, then the status, the score and the hint
 * under it, so nothing written sits on the track; the track down the middle of the screen to the
 * frame, the title over its far end (never higher than under the HUD: there a short screen
 * shortens the track) and the banners beside it.
 */
export function rhythmUpright(w: number, h: number): RhythmLayout {
  const hitY = h - 80;
  const box = { x: 6, y: hitY - 19, w: w - 12, h: 79 };
  const hitX = Math.round(w / 2);
  // A cue at the track's far end (8 px high) keeps 4 px under the title.
  const titleY = Math.max(74, hitY - STORY.RHYTHM.TRACK - 16);
  const top = titleY + 8 + 4 + 4;
  const B = RHYTHM_BANNER;
  return {
    box,
    titleY,
    hitX,
    hitY,
    dx: 0,
    dy: -1,
    track: Math.max(0, Math.min(STORY.RHYTHM.TRACK, hitY - top)),
    statusY: hitY + 26,
    statusW: box.w - 8,
    scoreY: hitY + 34,
    hintY: hitY + 50,
    tearZones: [
      { x: box.x + 4, w: hitX - RHYTHM_RAIL - 4 - B.W - (box.x + 4) },
      { x: hitX + RHYTHM_RAIL + 4, w: box.x + box.w - 4 - B.W - (hitX + RHYTHM_RAIL + 4) },
    ],
    tearTop: top,
    tearBand: Math.max(0, box.y - 2 - B.H - top),
    tearFloor: box.y - 2,
  };
}

/**
 * Sideways: one box under the HUD, the title and the score at its top, the track across it with
 * the hit frame on its left (track and frame centred in the box), the status under the track and
 * the hint at the bottom.
 */
export function rhythmSideways(w: number, h: number): RhythmLayout {
  const top = SIDEWAYS_TOP;
  const box = { x: 6, y: top, w: w - 12, h: h - top - 6 };
  const hitY = Math.round(top + (h - top) * 0.45);
  const inner = box.w - 16;
  const track = Math.max(0, Math.min(STORY.RHYTHM.TRACK, inner - RHYTHM_FRAME_HALF - RHYTHM_CUE_HALF));
  const hitX = Math.round(box.x + 8 + RHYTHM_FRAME_HALF + (inner - (RHYTHM_FRAME_HALF + track + RHYTHM_CUE_HALF)) / 2);
  const cx = Math.round(w / 2);
  const B = RHYTHM_BANNER;
  // Above the hit frame's bar (18 px over the track).
  const floor = hitY - 20;
  return {
    box,
    titleY: top + 6,
    hitX,
    hitY,
    dx: 1,
    dy: 0,
    track,
    statusY: hitY + 26,
    statusW: w - 24,
    scoreY: top + 18,
    hintY: h - 18,
    tearZones: [
      { x: box.x + 8, w: cx - RHYTHM_TEXT_HALF - B.W - (box.x + 8) },
      { x: cx + RHYTHM_TEXT_HALF, w: box.x + box.w - 8 - B.W - (cx + RHYTHM_TEXT_HALF) },
    ],
    tearTop: top + 4,
    tearBand: Math.max(0, floor - B.H - (top + 4)),
    tearFloor: floor,
  };
}

/** Fraction of the width that changes ladder on either side (LaddersGame reads taps this way). */
export const LADDER_SIDE = 0.3;

/** The ladders' warning of what is about to fall: a bar this high (laddersView.ts). */
export const LADDER_WARN_H = 3;
/**
 * Sideways, the ladders' band reaches this far below SIDEWAYS_TOP: a strip for the warnings (2 px
 * under SIDEWAYS_TOP, LADDER_WARN_H high), then the band's 2-px light edge, then the wall.
 */
const LADDER_WARN_STRIP = 8;

/**
 * The siege ladders sideways: the rungs keep their spacing, but Zampano climbs low on the screen
 * (the wall scrolls from the first rung) so what falls on him shows as early as it can; the bar at
 * the bottom is cut into the three tap zones it names (ladder left, climb, ladder right). The wall
 * shows under the HUD only: the parapet and its axe-men come down from under a band behind it,
 * whose foot, under SIDEWAYS_TOP, is a strip of its own for the warnings of what is about to fall
 * (the story's notices keep above SIDEWAYS_TOP over a game: ui/story/storyHudLayout.ts).
 */
export interface LaddersSideways {
  /** Screen y of rung 0 before any scroll. */
  base: number;
  step: number;
  /** Rungs climbed before the wall starts to scroll. */
  keep: number;
  /** The band's foot: above it, the HUD (title, objective, meters, notices) and the warnings' strip over a plain band, no wall. */
  cover: number;
  /** Where the warning of something about to fall shows (LADDER_WARN_H high): in the band's foot, under the notices, above the wall. */
  warnY: number;
  bar: Rect;
  /** The three zones of the bar: left (ladder left), middle (climb), right (ladder right). */
  zones: [Rect, Rect, Rect];
}

export function laddersSideways(w: number, h: number): LaddersSideways {
  const bar = { x: 4, y: h - 30, w: w - 8, h: 22 };
  const a = Math.round(w * LADDER_SIDE);
  const b = Math.round(w * (1 - LADDER_SIDE));
  return {
    base: h - 46,
    step: 22,
    keep: 0,
    cover: SIDEWAYS_TOP + LADDER_WARN_STRIP,
    warnY: SIDEWAYS_TOP + 2,
    bar,
    zones: [
      { x: bar.x, y: bar.y, w: a - 2 - bar.x, h: bar.h },
      { x: a + 2, y: bar.y, w: b - a - 4, h: bar.h },
      { x: b + 2, y: bar.y, w: bar.x + bar.w - b - 2, h: bar.h },
    ],
  };
}

/** How far the wall has scrolled sideways (px) once he is on rung `rung`. */
export function laddersScroll(L: LaddersSideways, rung: number): number {
  return Math.max(0, rung - L.keep) * L.step;
}

/** Screen y of rung `r` sideways, while he is on rung `rung`. */
export function laddersRungY(L: LaddersSideways, rung: number, r: number): number {
  return L.base - r * L.step + laddersScroll(L, rung);
}

/**
 * The flying bridge (7.7): the tower's wooden storey and its openings, the masonry down to the sea,
 * the ship's deck and mast, and a bar cut into three tap zones (haul left, drop / the count, haul
 * right). The same parts upright (ui/minigames/bridgeView.ts, bridgeUpright) and sideways
 * (bridgeSideways): sideways the tower is narrower and everything sits under the HUD.
 */
export interface BridgeLayout {
  /** The openings' row (their middle). */
  openY: number;
  /** The wooden storey's top: the tents on the hillock show over it. */
  storeyTop: number;
  /** The tower's face, left and right. */
  faceX0: number;
  faceX1: number;
  seaY: number;
  /** The ship: its middle, its deck and the top of its mast (where the bridge is hinged). */
  cx: number;
  deckY: number;
  mastTopY: number;
  /** Where the bridge's end is in the trough (lift 0); on the crest it is at the openings. */
  lowY: number;
  bar: Rect;
  zones: [Rect, Rect, Rect];
}

/** The bar and its three tap zones, as the ladders' (LADDER_SIDE of the width either side). */
export function bridgeBar(w: number, h: number): { bar: Rect; zones: [Rect, Rect, Rect] } {
  const bar = { x: 4, y: h - 30, w: w - 8, h: 22 };
  const a = Math.round(w * LADDER_SIDE);
  const b = Math.round(w * (1 - LADDER_SIDE));
  return {
    bar,
    zones: [
      { x: bar.x, y: bar.y, w: a - 2 - bar.x, h: bar.h },
      { x: a + 2, y: bar.y, w: b - a - 4, h: bar.h },
      { x: b + 2, y: bar.y, w: bar.x + bar.w - b - 2, h: bar.h },
    ],
  };
}

export function bridgeSideways(w: number, h: number): BridgeLayout {
  const openY = SIDEWAYS_TOP + 30;
  const faceX0 = Math.round(w * 0.22);
  // The hull (16 px under the deck) ends over the bar.
  const deckY = h - 44;
  const mastTopY = deckY - 30;
  return {
    openY,
    storeyTop: openY - 22,
    faceX0,
    faceX1: w - faceX0,
    seaY: openY + 34,
    cx: Math.round(w / 2),
    deckY,
    mastTopY,
    lowY: mastTopY - 8,
    ...bridgeBar(w, h),
  };
}

/**
 * The boat sideways: the caption and the two bars side by side at the bottom (distance on the
 * left, water on the right, each named over it), in a box, under the stage and the notices.
 */
export interface BoatSideways {
  panel: Rect;
  captionY: number;
  labelY: number;
  bars: [Rect, Rect];
}

export function boatSideways(w: number, h: number): BoatSideways {
  const panel = { x: 6, y: h - 52, w: w - 12, h: 46 };
  const bw = Math.floor((w - 28 - 12) / 2);
  const by = panel.y + 32;
  return {
    panel,
    captionY: panel.y + 9,
    labelY: panel.y + 18,
    bars: [
      { x: 14, y: by, w: bw, h: 8 },
      { x: w - 14 - bw, y: by, w: bw, h: 8 },
    ],
  };
}

/** The tug of war sideways: its board in the middle of the room under the HUD, the caption inside it. */
export interface TugSideways {
  /** The board's middle line (the portrait board's h / 2). */
  cy: number;
  captionY: number;
}

export function tugSideways(_w: number, h: number): TugSideways {
  const cy = Math.round((SIDEWAYS_TOP + h) / 2);
  return { cy, captionY: cy - 30 };
}

/**
 * The barons' letter sideways: the paper on the left; on the right, the word buttons and the
 * send button (writing), or the answer from Rome over its two buttons.
 */
export interface LetterSideways {
  paper: Rect;
  /** The letter's text inside the paper. */
  textX: number;
  textY: number;
  textW: number;
  /** The right-hand column. */
  col: Rect;
}

export function letterSideways(w: number, h: number): LetterSideways {
  const top = SIDEWAYS_TOP;
  const split = Math.round(w * 0.42);
  const paper = { x: 8, y: top, w: split - 12, h: h - top - 8 };
  return {
    paper,
    textX: paper.x + 8,
    textY: paper.y + 8,
    textW: paper.w - 16,
    col: { x: split + 4, y: top, w: w - 8 - (split + 4), h: h - top - 8 },
  };
}

/**
 * The rumour sideways: the heading, the paper across the screen (as tall as the pieces placed on
 * it) and, under it, the pieces still to place in two columns.
 */
export interface RumourSideways {
  headY: number;
  paperTop: number;
  /** The paper's margin around its text. */
  pad: number;
  /** The gap between the paper and the pieces, and between the pieces. */
  gap: number;
  cols: Array<{ x: number; w: number }>;
}

export function rumourSideways(w: number, _h: number): RumourSideways {
  return { headY: SIDEWAYS_TOP, paperTop: SIDEWAYS_TOP + 12, pad: 8, gap: 4, cols: columns(8, w - 16, 2, 6) };
}

/** `n` columns side by side across `width` from `x`, `gap` apart (whole pixels; the last takes the rest). */
export function columns(x: number, width: number, n: number, gap: number): Array<{ x: number; w: number }> {
  const cw = Math.floor((width - gap * (n - 1)) / n);
  return Array.from({ length: n }, (_, k) => {
    const cx = x + k * (cw + gap);
    return { x: cx, w: k === n - 1 ? x + width - cx : cw };
  });
}

/**
 * Buttons of the given heights in rows of `cols`, in reading order, from `y` down, `gap` apart:
 * each button's y and height (a row is as tall as its tallest button).
 */
export function gridRows(heights: readonly number[], cols: number, y: number, gap: number): Array<{ y: number; h: number }> {
  const out: Array<{ y: number; h: number }> = [];
  for (let k = 0; k < heights.length; k += cols) {
    const row = heights.slice(k, k + cols);
    const rh = Math.max(...row);
    for (let c = 0; c < row.length; c++) out.push({ y, h: rh });
    y += rh + gap;
  }
  return out;
}
