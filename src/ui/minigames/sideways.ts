/**
 * The mini-games laid out sideways (OPTIONS > LANDSCAPE: a view wider than tall, about 430 x 200,
 * 341 x 211 on a 4:3 tablet, up to about 523 x 235): pure geometry, read by the views in
 * ui/minigames and the games in story/minigames (tests/minigamesSideways.test.ts). The upright
 * layouts are not here: they stay in the views as they were.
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
 * The beat games sideways: one box under the HUD; the cues slide along a track to the hit frame
 * (from the right in single mode; in a choice, each gesture from its own side, so the left thumb
 * answers what comes from the left and the right thumb what comes from the right).
 */
export interface RhythmSideways {
  box: Rect;
  titleY: number;
  scoreY: number;
  /** The track's middle line and the hit frame's centre. */
  laneY: number;
  hitX: number;
  /** In a choice, each word stops this far from the hit frame's centre, either side of it. */
  gap: number;
  /** The cues show inside these x. */
  minX: number;
  maxX: number;
  statusY: number;
  /** The two gesture labels (a choice), or the single hint at the middle. */
  labelY: number;
  leftX: number;
  rightX: number;
  /** A tap below this line is a press (left / right half of the screen in a choice). */
  tapTop: number;
  /** Where the tears (or banners) start: a band at the top of the box. */
  tearTop: number;
  tearBand: number;
}

export function rhythmSideways(w: number, h: number, mode: 'choice' | 'single'): RhythmSideways {
  const top = SIDEWAYS_TOP;
  const box = { x: 6, y: top, w: w - 12, h: h - top - 6 };
  const laneY = Math.round(top + (h - top) * 0.45);
  return {
    box,
    titleY: top + 6,
    scoreY: top + 18,
    laneY,
    // A choice meets in the middle; single cues come from the right to a frame on the left third,
    // so they show about as early as they do upright.
    hitX: Math.round(mode === 'choice' ? w / 2 : w * 0.3),
    gap: 16,
    minX: box.x + 8,
    maxX: box.x + box.w - 8,
    statusY: laneY + 26,
    labelY: h - 18,
    leftX: Math.round(w * 0.25),
    rightX: Math.round(w * 0.75),
    tapTop: top,
    tearTop: top + 4,
    tearBand: 40,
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
  /** The wooden storey's top: Mourtzouphlos's hillock shows over it (BRIDGE_HILL_TOP). */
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

/**
 * How far over the storey's top (BridgeLayout.storeyTop) Mourtzouphlos's hillock reaches
 * (bridgeView.ts draws it): his tents' finials, and his head (he stands 3 px over it at half the
 * men's 40-px size, anchored 36 px under the frame's top: 18 px tall). The storey's battlements
 * stand 5 px over it, the axe-man in an opening as high. Nothing else of the board goes higher
 * (his shout aside, which keeps under the HUD and the notices: bridgeView.ts bridgeShoutY).
 */
export const BRIDGE_HILL_TOP = { TENTS: 16, EMPEROR: 21 } as const;
/** The wooden storey: from its top down to the openings' row (their arches 11 px over it). */
export const BRIDGE_STOREY = 22;

export function bridgeSideways(w: number, h: number): BridgeLayout {
  // Mourtzouphlos and his tents stand under the HUD's band, where the notices and the meters are.
  const storeyTop = SIDEWAYS_TOP + BRIDGE_HILL_TOP.EMPEROR;
  const openY = storeyTop + BRIDGE_STOREY;
  const faceX0 = Math.round(w * 0.22);
  // The hull (16 px under the deck) ends over the bar.
  const deckY = h - 44;
  const mastTopY = deckY - 30;
  return {
    openY,
    storeyTop,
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
