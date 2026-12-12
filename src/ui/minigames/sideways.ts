import { STORY } from '../../config';

/**
 * The mini-games laid out sideways (OPTIONS > LANDSCAPE: a view wider than tall, about 430 x 200,
 * 341 x 211 on a 4:3 tablet, up to about 523 x 235): pure geometry, read by the views in
 * ui/minigames and the games in story/minigames (tests/minigamesSideways.test.ts). Most upright
 * layouts stay in their views; the beat games' (rhythmUpright), the ladders' and the boat's are
 * here beside their sideways ones, whose parts they share, and the word games' are in
 * wordsLayout.ts.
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
    // The swell lifts the end at least 16 px from the trough to the openings, on the shortest
    // screen too (a 16:10 tablet, 198 px: there the end starts a pixel lower than the mast top less 8).
    lowY: Math.max(mastTopY - 8, openY + 6 + 16),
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
    // The transport's hull 64 px in from the right, 60 on a 16:10 tablet (320 px): the skiff still
    // crosses more than half the screen to it.
    scene: boatScene(w, seaY, Math.max(SIDEWAYS_TOP + 8, seaY - 64), Math.min(64, w - 260)),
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
 * send button (writing), or the answer from Rome, on a paper of its own, over its two buttons.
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

/** The letter's longest word in glyphs, with its stop ('MISUNDERSTANDING.'), and the least split that holds it. */
const LETTER_WORD_MAX = 17;
const LETTER_SPLIT_MIN = 152;

export function letterSideways(w: number, h: number): LetterSideways {
  const top = SIDEWAYS_TOP;
  // The paper holds the longest word of the letter (17 glyphs, 136 px: 'MISUNDERSTANDING.')
  // on a line of its own: the split 152 px at least (the paper 140), its margins narrowed under
  // 8 px when it is that narrow (a 4:3 tablet, 341 px; a 16:10 one, 320).
  const split = Math.max(Math.round(w * 0.42), LETTER_SPLIT_MIN);
  const paper = { x: 8, y: top, w: split - 12, h: h - top - 8 };
  const m = Math.min(8, Math.floor((paper.w - LETTER_WORD_MAX * 8) / 2));
  return {
    paper,
    textX: paper.x + m,
    textY: paper.y + 8,
    textW: paper.w - 2 * m,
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
