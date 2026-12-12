/**
 * The mini-games laid out sideways (OPTIONS > LANDSCAPE: a view wider than tall, about 430 x 200,
 * 341 x 211 on a 4:3 tablet, up to about 523 x 235): pure geometry, read by the views in
 * ui/minigames and the games in story/minigames (tests/minigamesSideways.test.ts). Most upright
 * layouts stay in their views; the ladders' and the boat's are here beside their sideways ones,
 * whose parts they share.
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

/** The ladders' rungs this many px apart, upright and sideways (the rules count in rungs: systems/story/ladders.ts). */
export const LADDER_STEP = 22;

/** The ladders' warning of what is about to fall: a bar this high (laddersView.ts). */
export const LADDER_WARN_H = 3;
/**
 * The ladders' band reaches this far below the HUD (SIDEWAYS_TOP sideways, the HUD's lowest line
 * upright): a strip for the warnings (2 px under it, LADDER_WARN_H high), then the band's 2-px light
 * edge, then the wall.
 */
const LADDER_WARN_STRIP = 8;
/** Upright, rungs climbed before the wall starts to scroll at most (on a shorter screen fewer, so he stays in its lower half). */
const LADDER_KEEP = 6;

/** Screen x of ladder `lane` (0..2, left to right). */
export function ladderX(w: number, lane: number): number {
  return Math.round(w * (0.25 + lane * 0.25));
}

/**
 * The siege ladders (5.2), upright or sideways: where rung 0 is before the wall scrolls, the rungs'
 * spacing, how many rungs he climbs before it scrolls, the band the wall comes down from under (the
 * parapet and the stones show under the HUD only, never behind the title, the objective or the
 * meters), the strip in its foot where the warnings of what is about to fall blink, and the bar at
 * the bottom.
 */
export interface LaddersLayout {
  /** Screen y of rung 0 before any scroll. */
  base: number;
  step: number;
  /** Rungs climbed before the wall starts to scroll. */
  keep: number;
  /** The band's foot: above it the HUD and the warnings' strip over a plain band, no wall. */
  cover: number;
  /** Where the warning of something about to fall shows (LADDER_WARN_H high): in the band's foot, under the HUD and the notices, above the wall. */
  warnY: number;
  /** The bar at the bottom (upright: the count and the hint; sideways: the three tap zones). */
  bar: Rect;
}

/**
 * Upright: Zampanò climbs from near the bottom and the wall scrolls once he is LADDER_KEEP rungs up
 * (fewer on a short screen), so he climbs in the lower half; the band comes down to just under the
 * HUD's lowest line (`hudBottom`: StoryHud.bottom), which the game passes.
 */
export function laddersUpright(w: number, h: number, hudBottom: number): LaddersLayout {
  return {
    base: h - 70,
    step: LADDER_STEP,
    keep: Math.min(LADDER_KEEP, Math.max(0, Math.round((h / 2 - 70) / LADDER_STEP))),
    cover: Math.round(hudBottom) + LADDER_WARN_STRIP,
    warnY: Math.round(hudBottom) + 2,
    bar: { x: 4, y: h - 32, w: w - 8, h: 22 },
  };
}

/**
 * The siege ladders sideways: the rungs keep their spacing, but Zampano climbs low on the screen
 * (the wall scrolls from the first rung) so what falls on him shows as early as it can; the bar at
 * the bottom is cut into the three tap zones it names (ladder left, climb, ladder right). The band's
 * foot, under SIDEWAYS_TOP, is the warnings' strip (the story's notices keep above SIDEWAYS_TOP over
 * a game: ui/story/storyHudLayout.ts).
 */
export interface LaddersSideways extends LaddersLayout {
  /** The three zones of the bar: left (ladder left), middle (climb), right (ladder right). */
  zones: [Rect, Rect, Rect];
}

export function laddersSideways(w: number, h: number): LaddersSideways {
  const bar = { x: 4, y: h - 30, w: w - 8, h: 22 };
  const a = Math.round(w * LADDER_SIDE);
  const b = Math.round(w * (1 - LADDER_SIDE));
  return {
    base: h - 46,
    step: LADDER_STEP,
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

/** How far the wall has scrolled (px) while he is at height `height` (rungs). */
export function laddersScroll(L: LaddersLayout, height: number): number {
  return Math.max(0, height - L.keep) * L.step;
}

/** Screen y of height `r` (rungs: a rung, a stone), while he is at height `height`. */
export function laddersRungY(L: LaddersLayout, height: number, r: number): number {
  return L.base - r * L.step + laddersScroll(L, height);
}

/** The highest height (rungs) the board shows while he is at `height`: the band's foot. */
export function laddersViewTop(L: LaddersLayout, height: number): number {
  return (L.base + laddersScroll(L, height) - L.cover) / L.step;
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

/** The skiff's length (px): public/minigame-art/golden-horn-skiff.png, or the one drawn in its place. */
export const SKIFF_W = 104;

/**
 * The boat's scene (4.2), upright or sideways: the sea's top line; the horse transport's hull from
 * `hullX` to the right edge, its rail at `hullTop`; the skiff's bow at `fromX` when it starts and at
 * `toX` alongside (ui/minigames/boatView.ts).
 */
export interface BoatScene {
  seaY: number;
  hullX: number;
  hullTop: number;
  fromX: number;
  toX: number;
}

function boatScene(w: number, seaY: number, hullTop: number, hullGap: number): BoatScene {
  const hullX = w - hullGap;
  // He rows in the stern, 22 px from its end: at the start the stern is just off the left edge.
  return { seaY, hullX, hullTop, fromX: SKIFF_W - 8, toX: hullX - 2 };
}

/**
 * The boat upright: the scene across the middle (the HUD over its sky), then under the sea's top
 * line the caption and the two bars, each named over it (the distance, the water in the boat).
 */
export interface BoatUpright {
  scene: BoatScene;
  captionY: number;
  /** Each bar's name sits this far over it. */
  labelUp: number;
  bars: [Rect, Rect];
}

export function boatUpright(w: number, h: number): BoatUpright {
  const seaY = Math.round(h * 0.5);
  return {
    scene: boatScene(w, seaY, seaY - 64, 30),
    captionY: seaY + 30,
    labelUp: 11,
    bars: [
      { x: 30, y: seaY + 56, w: w - 60, h: 8 },
      { x: 30, y: seaY + 82, w: w - 60, h: 8 },
    ],
  };
}

/**
 * The boat sideways: the scene between the HUD and a box at the bottom, which holds the caption and
 * the two bars side by side (distance on the left, water on the right, each named over it).
 */
export interface BoatSideways {
  scene: BoatScene;
  panel: Rect;
  captionY: number;
  labelY: number;
  bars: [Rect, Rect];
}

export function boatSideways(w: number, h: number): BoatSideways {
  const panel = { x: 6, y: h - 52, w: w - 12, h: 46 };
  const bw = Math.floor((w - 28 - 12) / 2);
  const by = panel.y + 32;
  const seaY = Math.round(SIDEWAYS_TOP + (panel.y - SIDEWAYS_TOP) * 0.62);
  return {
    scene: boatScene(w, seaY, Math.max(SIDEWAYS_TOP + 8, seaY - 64), 64),
    panel,
    captionY: panel.y + 9,
    labelY: panel.y + 18,
    bars: [
      { x: 14, y: by, w: bw, h: 8 },
      { x: w - 14 - bw, y: by, w: bw, h: 8 },
    ],
  };
}

/**
 * The tug's painted layers (public/minigame-art/breach.png, golden-horn.png: 360 x 120, painted at
 * twice the logical resolution) drawn at half size, TUG_ART_W x TUG_ART_H, from TUG_ART_TOP over
 * the board's middle line: the breach's battlements at cy - 40, the golden horn's waterline (36 px
 * down it) at cy + 8, where the skiff and the rowing seat are laid out (ui/minigames/tugView.ts).
 */
export const TUG_ART_W = 180;
export const TUG_ART_H = 60;
export const TUG_ART_TOP = { breach: -40, 'golden-horn': -28 } as const;

/** The tug of war sideways: its board in the middle of the room under the HUD, the caption over its painted layer. */
export interface TugSideways {
  /** The board's middle line (the portrait board's h / 2). */
  cy: number;
  captionY: number;
}

export function tugSideways(_w: number, h: number): TugSideways {
  const cy = Math.round((SIDEWAYS_TOP + h) / 2);
  return { cy, captionY: cy - 48 };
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
