/**
 * The story's pure layout rules over grids of views (godot/src/ui/story/story_layout.gd, story_hud_layout.gd,
 * godot/src/ui/minigames/sideways.gd, godot/src/systems/story/visor_slit.gd, head_gear_pose.gd; the tests
 * test_story_landscape.gd, test_story_hud_sideways.gd, test_minigames_sideways.gd, test_visor_slit.gd,
 * test_head_gear.gd), computed in the harness's Chromium with src/ui/story/storyLayout.ts, storyHudLayout.ts,
 * src/ui/minigames/sideways.ts, src/systems/story/visorSlit.ts and headGearPose.ts. Only + - * /, Math.round,
 * Math.floor, Math.ceil, Math.min and Math.max make these numbers: every one is exact. Numbers as `d` writes them (safe
 * integers plain, anything else "d:" bits).
 * - `views`: [[w, h], ...]: upright widths 192..270 by 3 x heights 310..600 by 10, sideways widths 320..642 by 7 x
 *   heights 198..270 by 3, then the TS tests' views, fractional, square, degenerate and negative ones (negative halves
 *   tell Math.round from a round half away from zero). Every per-view fixture
 *   below has one row per view, in this order.
 * - `consts`: every exported constant of the three layout modules (RHYTHM_PAST computed from the config), and
 *   headGearPose's TIP.
 * - `story_layout`: [sidewaysBox(w).x, .w, cardBigScale(longest, w, h) for longest 0..40 as a string of digits].
 * - `story_hud_layout`: [sidewaysColumnPlates(w, true) (8 numbers), (w, false) (4), then for each textBottom of
 *   `TEXT_BOTTOMS` sidewaysNoticeBands(w, h, textBottom): beside (top, cx, maxWidth, bottom, or a single null) and
 *   under (4), then sidewaysPauseTop(h, panelH) for each of `PANELS`].
 * - `rhythm`: rhythmUpright(w, h) and rhythmSideways(w, h) flat (24 numbers each: box x y w h, titleY, hitX, hitY, dx,
 *   dy, track, statusY, statusW, scoreY, hintY, tearZones[0] x w, tearZones[1] x w, tearTop, tearBand, tearFloor,
 *   figureX, figureY, lineX0), then rhythmTitleClear(upright, nb) for each of NOTICES_BOTTOM (nb = the title's top
 *   plus k) as a string of 0/1.
 * - `ladders`: laddersUpright(w, h, hb) for each of HUD_BOTTOMS (base, step, cover, warnY, bar x y w h), laddersSideways
 *   (the same and zones 3 x 4), then for the upright at HUD_BOTTOMS[1] and the sideways: laddersScroll(L, height),
 *   laddersViewTop(L, height) and laddersRungY(L, height, r) for heights and rungs of HEIGHTS, then ladderX(w, lane)
 *   for each of LANES.
 * - `bridge_boat`: bridgeSideways (openY, storeyTop, faceX0, faceX1, seaY, cx, deckY, mastTopY, lowY, bar 4, zones
 *   3 x 4: bridgeBar's), boatUpright (scene seaY hullX hullTop fromX toX, captionY, labelUp, bars 2 x 4), boatSideways
 *   (scene 5, panel 4, captionY, labelY, bars 2 x 4).
 * - `small`: tugSideways (cy, captionY), letterSideways (paper 4, textX, textY, textW, col 4), rumourSideways (headY,
 *   paperTop, pad, gap, cols 2 x 2), retryLayout(w, h, banner) for each banner of `banners(w, h)` (2 x 4).
 * - `fns`: the functions of other arguments: sidewaysBoxHeight, choiceCells, gridStep, textPlate, mergeNoticeText,
 *   columns, gridRows over grids and samples: { box_height: [[t, out]], choice_cells: [[n, cols, x, w, gap, [x, w,
 *   row, ...]]], grid_step: [[k, n, cols, dir, out]], text_plate: [[x, y, tw, th, [x, y, w, h]]], merge: [[waiting,
 *   pushed, out | null]], columns: [[x, width, n, gap, [x, w, ...]]], grid_rows: [[heights, cols, y, gap, [y, h,
 *   ...]]] }.
 * - `visor_slit`: { heights, ys (per height: the player's positions, from -100 to h + 100 by floor(h / 23), then the
 *   protected strip's edges), shapes: [[cover, focus, above, below]], visors, cases: [[height index, shape index,
 *   visor, [top, bottom, ...] (one pair per y)]] }: visorSlit with the config's shape, the sideways shapes visorOverlay's
 *   visorCover gives, and a made-up one.
 * - `worn_pose`: [[skin, dir, sniffing, rest, down, scaleX, scaleY, offsetX, rattle, x, y, rotation]]: wornPose with
 *   headFit(skin) over the TS tests' cases and a seeded sample of the rest.
 */
import { STORY } from '../../../src/config';
import { GEAR_FIT, SHEET_DIRS, headFit, type CharacterKey } from '../../../src/core/assets/manifest';
import { visorSlit, type SlitShape } from '../../../src/systems/story/visorSlit';
import { TIP, wornPose } from '../../../src/systems/story/headGearPose';
import { visorCover } from '../../../src/ui/effects/visorOverlay';
import * as SL from '../../../src/ui/story/storyLayout';
import * as HL from '../../../src/ui/story/storyHudLayout';
import * as SW from '../../../src/ui/minigames/sideways';
import { d, fixture, inputs, type Fixture } from './_lib';

type Rect = { x: number; y: number; w: number; h: number };

const SRC_SL = 'src/ui/story/storyLayout.ts';
const SRC_HL = 'src/ui/story/storyHudLayout.ts';
const SRC_SW = 'src/ui/minigames/sideways.ts';

function views(): Array<[number, number]> {
  const out: Array<[number, number]> = [];
  for (let w = 192; w <= 270; w += 3) for (let h = 310; h <= 600; h += 10) out.push([w, h]);
  for (let w = 320; w <= 642; w += 7) for (let h = 198; h <= 270; h += 3) out.push([w, h]);
  out.push(
    [430, 200], [457, 206], [480, 216], [523, 235], [341, 211], [337, 209], [320, 198], [480, 270], [642, 270],
    [216, 400], [200, 430], [192, 420], [270, 480], [430.5, 200.25], [215.5, 399.5], [341.5, 211.5], [0, 0], [6, 6],
    [12, 100], [100, 12], [300, 300], [1, 0.5], [7, 3],
    // Negative ones: halves below zero, where Math.round (up) and a round half away from zero part.
    [-1, -57], [-3, 5],
  );
  return out;
}

const rect = (r: Rect) => [r.x, r.y, r.w, r.h];
const nums = (a: number[]) => a.map(d);

const TEXT_BOTTOMS = [0, 15, 29, 39, 41, 49, 57, 29.5, -4.5];
const PANELS = [0, 60, 120, 151.5, 300];
const NOTICES_BOTTOM = [-1, 0, 1.5, 2, 2.5, 10];
const HUD_BOTTOMS = [0, 66.5, 90, -2.5];
const HEIGHTS = [0, 5, 16];
const LANES = [0, 1, 2, 0.5, -3];

function rhythmFlat(L: SW.RhythmLayout): number[] {
  return [
    ...rect(L.box), L.titleY, L.hitX, L.hitY, L.dx, L.dy, L.track, L.statusY, L.statusW, L.scoreY, L.hintY,
    L.tearZones[0].x, L.tearZones[0].w, L.tearZones[1].x, L.tearZones[1].w, L.tearTop, L.tearBand, L.tearFloor,
    L.figureX, L.figureY, L.lineX0,
  ];
}

function laddersFlat(L: SW.LaddersLayout): number[] {
  return [L.base, L.step, L.cover, L.warnY, ...rect(L.bar)];
}

function laddersRuns(L: SW.LaddersLayout): number[] {
  const out: number[] = [];
  for (const height of HEIGHTS) {
    out.push(SW.laddersScroll(L, height), SW.laddersViewTop(L, height));
    for (const r of HEIGHTS) out.push(SW.laddersRungY(L, height, r));
  }
  return out;
}

function banners(w: number, h: number): Rect[] {
  return [
    { x: (w - 160) / 2, y: 60, w: 160, h: 20 },
    { x: 20, y: h - 40, w: 160, h: 20 },
    { x: 20, y: h - 10, w: 160, h: 20 },
    { x: 10.5, y: 100.25, w: 80, h: 21 },
    { x: 0, y: 20, w: 50, h: 12 },
  ];
}

function consts(): unknown {
  return {
    SIDEWAYS_DIALOGUE: SL.SIDEWAYS_DIALOGUE,
    SIDEWAYS_CARD: { SMALL_MAX_W: d(SL.SIDEWAYS_CARD.SMALL_MAX_W), CENTRE: d(SL.SIDEWAYS_CARD.CENTRE), TAP: d(SL.SIDEWAYS_CARD.TAP) },
    HUD_COLUMN: HL.HUD_COLUMN,
    SIDEWAYS_HUD: { ...HL.SIDEWAYS_HUD, PLATE_ALPHA: d(HL.SIDEWAYS_HUD.PLATE_ALPHA) },
    NOTICE_LANDSCAPE: HL.NOTICE_LANDSCAPE,
    SIDEWAYS_PAUSE: HL.SIDEWAYS_PAUSE,
    SIDEWAYS_TOP: SW.SIDEWAYS_TOP,
    RHYTHM_CUE_HALF: SW.RHYTHM_CUE_HALF,
    RHYTHM_FRAME_HALF: SW.RHYTHM_FRAME_HALF,
    RHYTHM_RAIL: SW.RHYTHM_RAIL,
    RHYTHM_BANNER: SW.RHYTHM_BANNER,
    RHYTHM_FIGURE: SW.RHYTHM_FIGURE,
    RHYTHM_PAST: d(SW.RHYTHM_PAST),
    LADDER_SIDE: d(SW.LADDER_SIDE),
    LADDER_STEP: SW.LADDER_STEP,
    LADDER_WARN_H: SW.LADDER_WARN_H,
    LADDER_ROOM: d(SW.LADDER_ROOM),
    BRIDGE_HILL_TOP: SW.BRIDGE_HILL_TOP,
    BRIDGE_STOREY: SW.BRIDGE_STOREY,
    SKIFF_W: SW.SKIFF_W,
    BOAT_DOOR: SW.BOAT_DOOR,
    BOAT_ROPE_X: SW.BOAT_ROPE_X,
    TUG_ART_W: SW.TUG_ART_W,
    TUG_ART_H: SW.TUG_ART_H,
    TUG_ART_TOP: SW.TUG_ART_TOP,
    RETRY: SW.RETRY,
  };
}

function fns(): unknown {
  const boxHeight: unknown[] = [];
  for (let t = -10; t <= 130; t++) boxHeight.push([t, SL.sidewaysBoxHeight(t)].map(d));
  for (const t of [19.5, 20.25, -0.5, NaN, Infinity, -Infinity]) boxHeight.push([t, SL.sidewaysBoxHeight(t)].map(d));

  const choiceCells: unknown[] = [];
  for (let n = 0; n <= 6; n++) {
    for (const cols of [0, 1, 2, 3, 2.5]) {
      for (const [x, w] of [[15, 400], [3, 335], [62, 399], [0, 100], [10.5, 401.5], [0, 0]] as const) {
        for (const gap of [0, 4, 5]) {
          const cells = SL.choiceCells(n, cols, x, w, gap);
          choiceCells.push([n, cols, x, w, gap, cells.flatMap((c) => [c.x, c.w, c.row])].map((v) => (Array.isArray(v) ? nums(v) : d(v as number))));
        }
      }
    }
  }

  const gridStep: unknown[] = [];
  for (let n = 0; n <= 6; n++) {
    for (let k = -1; k <= n; k++) {
      for (const cols of [0, 1, 2, 3]) {
        for (const dir of ['up', 'down', 'left', 'right'] as const) gridStep.push([d(k), d(n), d(cols), dir, d(SL.gridStep(k, n, cols, dir))]);
      }
    }
  }

  const rnd = inputs(7);
  const textPlate: unknown[] = [];
  for (const [x, y, tw, th] of [[4, 4, 360, 8], [4, 18, 352, 18], [0, 0, 0, 0], [-3, 2.5, 10.25, 7]]) {
    textPlate.push([...nums([x!, y!, tw!, th!]), nums(rect(HL.textPlate(x!, y!, tw!, th!)))]);
  }
  for (let k = 0; k < 40; k++) {
    const v = [Math.floor(rnd() * 400) - 20, Math.floor(rnd() * 200) - 10, Math.floor(rnd() * 300), Math.floor(rnd() * 40)];
    if (k % 4 === 0) v[0] += 0.5;
    textPlate.push([...nums(v), nums(rect(HL.textPlate(v[0]!, v[1]!, v[2]!, v[3]!)))]);
  }

  const merge: unknown[] = [];
  const texts = [
    '+1 SENTIMENT', '+2 SENTIMENT', '-2 SENTIMENT', '-10 SENTIMENT', '+1 GRACE', '-1 SENTIMENT', 'STONE!', 'PITCH!',
    '-2 SENTIMENT: THE FEELING FADES', '+007 SENTIMENT', '+0 SENTIMENT', '1 SENTIMENT', '+1  SENTIMENT', '+1 ', '+ SENTIMENT',
    '+12345678901234 GRACE', '+1 SENTIMENT\n', '+1 SENTIMENT\nX', '', '+99 A B C',
    // JS's `.` takes no line terminator (\r, U+2028, U+2029 either): these stay apart.
    '+1 SENTIMENT\r', '+1 SENT\rIMENT', '+1 SENT\u2028IMENT', '+1 SENTIMENT\u2029',
  ];
  for (const a of texts) for (const b of texts) merge.push([a, b, HL.mergeNoticeText(a, b)]);

  const columns: unknown[] = [];
  for (const [x, width] of [[8, 414], [8, 325], [0, 100], [8, 300.5], [3.5, 199]] as const) {
    for (const n of [1, 2, 3, 4, 2.5, 0]) {
      for (const gap of [0, 4, 6]) {
        if (n === 0 && gap !== 0) continue;
        columns.push([...nums([x, width, n, gap]), nums(SW.columns(x, width, n, gap).flatMap((c) => [c.x, c.w]))]);
      }
    }
  }

  const gridRows: unknown[] = [];
  const heightSets = [[16, 26, 16, 16, 26], [16], [16, 16], [26, 16, 18, 30, 16, 16, 20], [8.5, 9, 10.25], []];
  for (const hs of heightSets) {
    for (const cols of [1, 2, 3, 1.5]) {
      for (const [y, gap] of [[100, 4], [52, 0], [0.5, 3]] as const) {
        gridRows.push([nums(hs), ...nums([cols, y, gap]), nums(SW.gridRows(hs, cols, y, gap).flatMap((r) => [r.y, r.h]))]);
      }
    }
  }

  return { box_height: boxHeight, choice_cells: choiceCells, grid_step: gridStep, text_plate: textPlate, merge, columns, grid_rows: gridRows };
}

function visorCases(): unknown {
  const V = STORY.VISOR_SLIT;
  const MAX = STORY.VISOR.MAX;
  const heights = [0, -5, 1, 100, 200, 211, 216, 235, 300, 390, 470, 520, 844, 915, 470.5];
  const shapes: SlitShape[] = [{ cover: V.COVER, focus: V.FOCUS, above: V.ABOVE, below: V.BELOW }];
  for (const [w, h] of [[430, 200], [480, 216], [523, 235], [341, 211]] as const) {
    shapes.push({ cover: visorCover(V.COVER, MAX, w, h), focus: V.FOCUS, above: V.ABOVE, below: V.BELOW });
  }
  shapes.push({ cover: 0.5, focus: 10.5, above: 30, below: 0 });
  const visors = [-0.3, 0, 0.05, 0.2, 0.43, 0.5, MAX, 1, 1.5, 3, NaN];
  const ys: number[][] = [];
  const cases: unknown[] = [];
  heights.forEach((h, hi) => {
    const set = new Set<number>();
    const step = Math.max(1, Math.floor(h / 23));
    for (let y = -100; y <= h + 100; y += step) set.add(y);
    for (const y of [V.ABOVE, h - V.BELOW, h / 2 + V.FOCUS, Math.round(h * 0.55), 0, h]) set.add(y);
    const list = [...set].sort((a, b) => a - b);
    ys.push(list);
    shapes.forEach((shape, si) => {
      for (const v of visors) {
        cases.push([hi, si, d(v), nums(list.flatMap((y) => {
          const s = visorSlit(h, y, v, MAX, shape);
          return [s.top, s.bottom];
        }))]);
      }
    });
  });
  return { heights: heights.map(d), ys: ys.map(nums), shapes: shapes.map((s) => nums([s.cover, s.focus, s.above, s.below])), visors: visors.map(d), cases };
}

function wornCases(): unknown[] {
  const out: unknown[] = [];
  const skins: CharacterKey[] = ['zampano', 'zampanoKnight', 'zampanoCross', 'sbrimbrulon', 'bagnaskiz'];
  const row = (skin: CharacterKey, dir: (typeof SHEET_DIRS)[number], sniffing: boolean, rest: number, down: number, scaleX: number, scaleY: number, offsetX: number, rattle: number) => {
    const p = wornPose({ fit: headFit(skin), dir, sniffing, rest, down, scaleX, scaleY, offsetX, rattle });
    out.push([skin, dir, sniffing, ...nums([rest, down, scaleX, scaleY, offsetX, rattle, p.x, p.y, p.rotation])]);
  };
  // The TS tests' poses: every gear's rest, every direction, pushed up and slid down, sniffing or not; the tilt's steps.
  for (const skin of skins) {
    for (const dir of SHEET_DIRS) {
      for (const rest of [GEAR_FIT.sandBucket.rest, GEAR_FIT.bigHelm.rest, -9, -12.5]) {
        for (const down of [0, 0.5, 1]) for (const sniffing of [false, true]) row(skin, dir, sniffing, rest, down, 1, 1, 0, 0);
      }
    }
  }
  for (let k = 0; k <= 1; k += 0.1) row('zampanoKnight', 'NE', false, -9, k, 1, 1, 0, 0);
  row('zampano', 'E', false, -10, 0.5, 0.9, 1.2, 1, 0);
  // A seeded sample of the rest: squash and stretch, tremble, rattle, a visor past its ends.
  const rnd = inputs(11);
  for (let k = 0; k < 1500; k++) {
    const skin = skins[Math.floor(rnd() * skins.length)]!;
    const dir = SHEET_DIRS[Math.floor(rnd() * 8)]!;
    const down = [-0.2, 0, 1, 1.3][Math.floor(rnd() * 4)]! * (k % 3 === 0 ? 1 : 0) + (k % 3 === 0 ? 0 : rnd());
    row(skin, dir, rnd() < 0.5, -8 - Math.floor(rnd() * 5) - (k % 5 === 0 ? 0.5 : 0), down, 0.8 + rnd() * 0.4, 0.8 + rnd() * 0.4, Math.floor(rnd() * 5) - 2 + (k % 7 === 0 ? 0.5 : 0), (rnd() - 0.5) * 0.2);
  }
  return out;
}

export function dump(): Fixture[] {
  const vs = views();
  const tip = Object.fromEntries(Object.entries(TIP).map(([k, v]) => [k, d(v)]));
  return [
    fixture('story_layout', 'views', SRC_SW, vs.map((v) => nums(v))),
    fixture('story_layout', 'consts', `${SRC_SL}, ${SRC_HL}, ${SRC_SW}`, { ...(consts() as object), TIP: tip }),
    fixture('story_layout', 'story_layout', SRC_SL, vs.map(([w, h]) => {
      const b = SL.sidewaysBox(w);
      let scales = '';
      for (let longest = 0; longest <= 40; longest++) scales += String(SL.cardBigScale(longest, w, h));
      return [d(b.x), d(b.w), scales];
    })),
    fixture('story_layout', 'story_hud_layout', SRC_HL, vs.map(([w, h]) => {
      const row: unknown[] = [...HL.sidewaysColumnPlates(w, true).flatMap(rect), ...HL.sidewaysColumnPlates(w, false).flatMap(rect)].map(d);
      for (const tb of TEXT_BOTTOMS) {
        const { beside, under } = HL.sidewaysNoticeBands(w, h, tb);
        if (beside) row.push(...nums([beside.top, beside.cx, beside.maxWidth, beside.bottom]));
        else row.push(null);
        row.push(...nums([under.top, under.cx, under.maxWidth, under.bottom]));
      }
      for (const p of PANELS) row.push(d(HL.sidewaysPauseTop(h, p)));
      return row;
    })),
    fixture('story_layout', 'rhythm', SRC_SW, vs.map(([w, h]) => {
      const up = SW.rhythmUpright(w, h);
      const clear = NOTICES_BOTTOM.map((k) => (SW.rhythmTitleClear(up, k <= 0 ? k : up.titleY + k) ? '1' : '0')).join('');
      return [...nums(rhythmFlat(up)), ...nums(rhythmFlat(SW.rhythmSideways(w, h))), clear];
    })),
    fixture('story_layout', 'ladders', SRC_SW, vs.map(([w, h]) => {
      const row: number[] = [];
      for (const hb of HUD_BOTTOMS) row.push(...laddersFlat(SW.laddersUpright(w, h, hb)));
      const side = SW.laddersSideways(w, h);
      row.push(...laddersFlat(side), ...side.zones.flatMap(rect));
      row.push(...laddersRuns(SW.laddersUpright(w, h, HUD_BOTTOMS[1]!)), ...laddersRuns(side));
      for (const lane of LANES) row.push(SW.ladderX(w, lane));
      return nums(row);
    })),
    fixture('story_layout', 'bridge_boat', SRC_SW, vs.map(([w, h]) => {
      const b = SW.bridgeSideways(w, h);
      const bu = SW.boatUpright(w, h);
      const bs = SW.boatSideways(w, h);
      const scene = (s: SW.BoatScene) => [s.seaY, s.hullX, s.hullTop, s.fromX, s.toX];
      return nums([
        b.openY, b.storeyTop, b.faceX0, b.faceX1, b.seaY, b.cx, b.deckY, b.mastTopY, b.lowY, ...rect(b.bar), ...b.zones.flatMap(rect),
        ...scene(bu.scene), bu.captionY, bu.labelUp, ...bu.bars.flatMap(rect),
        ...scene(bs.scene), ...rect(bs.panel), bs.captionY, bs.labelY, ...bs.bars.flatMap(rect),
      ]);
    })),
    fixture('story_layout', 'small', SRC_SW, vs.map(([w, h]) => {
      const t = SW.tugSideways(w, h);
      const l = SW.letterSideways(w, h);
      const r = SW.rumourSideways(w, h);
      const row = [t.cy, t.captionY, ...rect(l.paper), l.textX, l.textY, l.textW, ...rect(l.col), r.headY, r.paperTop, r.pad, r.gap, ...r.cols.flatMap((c) => [c.x, c.w])];
      for (const banner of banners(w, h)) row.push(...SW.retryLayout(w, h, banner).flatMap(rect));
      return nums(row);
    })),
    fixture('story_layout', 'fns', `${SRC_SL}, ${SRC_HL}, ${SRC_SW}`, fns()),
    fixture('story_layout', 'visor_slit', 'src/systems/story/visorSlit.ts', visorCases()),
    fixture('story_layout', 'worn_pose', 'src/systems/story/headGearPose.ts', wornCases()),
  ];
}
