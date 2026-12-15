/**
 * Level 3's stages (Venice and the Lido, 1201-1202; docs/VENICE.md): their buildings bigger than a
 * tile (systems/world/buildings.ts: each on '%' tiles of the stage's rows, a ship's on '~', (i, j) its
 * back corner), the places their scenes name besides the markers (content/campaign/chapters/ch3.ts),
 * and what tests/venicePlan.test.ts checks: who stands at each spot (the room he needs), the straight
 * lines scripted characters walk, and every line said by somebody standing on a stage with Zampano
 * where the script has him (the tableau rule: the speaker on the screen). Written by
 * scripts/venice/write.py from scripts/venice/plan.py with the stages' rows: change the plan, not
 * this file. Map data (the real places the plan follows) (c) OpenStreetMap contributors (ODbL).
 */
import type { BuildingPlacement } from '../../systems/world/buildings';

export const VENICE_BUILDINGS: readonly BuildingPlacement[] = [
  { kind: 'arsenaleGate', i: 4, j: 4 },
  { kind: 'arsenaleShed', i: 0, j: 4 },
  { kind: 'vHullOnStocks', i: 14, j: 7 },
  { kind: 'bragora', i: 9, j: 8 },
  { kind: 'sanZaccaria', i: 6, j: 23 },
  { kind: 'sanMarcoCanonica', i: 7, j: 44 },
  { kind: 'sanMarco', i: 7, j: 47 },
  { kind: 'palazzoDucale', i: 13, j: 44 },
  { kind: 'sanMarcoCampanile', i: 14, j: 54 },
  { kind: 'procuratia', i: 3, j: 56 },
  { kind: 'procuratia', i: 3, j: 60 },
  { kind: 'procuratia', i: 3, j: 64 },
  { kind: 'procuratiaEnd', i: 3, j: 68 },
  { kind: 'sanGeminiano', i: 7, j: 71 },
  { kind: 'ospizioOrseolo', i: 14, j: 56 },
  { kind: 'ospizioOrseolo', i: 14, j: 61 },
  { kind: 'vTransportI', i: 24, j: 45 },
  { kind: 'vGalleyI', i: 24, j: 52 },
  { kind: 'vGalleyI', i: 24, j: 55 },
  { kind: 'vRoundShipI', i: 24, j: 62 },
  { kind: 'vRoundShipI', i: 31, j: 50 },
  { kind: 'vTransportI', i: 31, j: 38 },
  { kind: 'vGalleyI', i: 30, j: 68 },
  { kind: 'vTransportI', i: 32, j: 26 },
  { kind: 'vGalleyI', i: 31, j: 18 },
  { kind: 'vBargeI', i: 24, j: 6 },
  { kind: 'vh3x3b', i: 0, j: 0 },
  { kind: 'vh4x2b', i: 3, j: 0 },
  { kind: 'vh2x4c', i: 7, j: 0 },
  { kind: 'vh2x4a', i: 9, j: 0 },
  { kind: 'vh3x3b', i: 11, j: 0 },
  { kind: 'vh4x2a', i: 14, j: 0 },
  { kind: 'vl1x2a', i: 18, j: 0 },
  { kind: 'vh4x2a', i: 3, j: 2 },
  { kind: 'vh3x3a', i: 14, j: 2 },
  { kind: 'vh2x3b', i: 17, j: 2 },
  { kind: 'vl2x1a', i: 0, j: 3 },
  { kind: 'vl1x1a', i: 2, j: 3 },
  { kind: 'vh2x2b', i: 11, j: 3 },
  { kind: 'vl1x2b', i: 13, j: 3 },
  { kind: 'vl2x1b', i: 8, j: 4 },
  { kind: 'vl1x1a', i: 10, j: 4 },
  { kind: 'vl2x1a', i: 8, j: 7 },
  { kind: 'vl2x1a', i: 10, j: 7 },
  { kind: 'vh2x4a', i: 12, j: 7 },
  { kind: 'vh4x2b', i: 0, j: 8 },
  { kind: 'vl1x2a', i: 4, j: 8 },
  { kind: 'vh2x4a', i: 0, j: 10 },
  { kind: 'vh2x4c', i: 2, j: 10 },
  { kind: 'vl1x2a', i: 4, j: 10 },
  { kind: 'vl1x2b', i: 4, j: 12 },
  { kind: 'vl2x1b', i: 0, j: 14 },
  { kind: 'vl2x1a', i: 2, j: 14 },
  { kind: 'vl1x1b', i: 4, j: 14 },
  { kind: 'vl2x1a', i: 14, j: 14 },
  { kind: 'vl2x1a', i: 16, j: 14 },
  { kind: 'vl1x1a', i: 18, j: 14 },
  { kind: 'vh4x2c', i: 0, j: 17 },
  { kind: 'vh3x3a', i: 4, j: 17 },
  { kind: 'vl2x3a', i: 7, j: 17 },
  { kind: 'vl3x3a', i: 12, j: 17 },
  { kind: 'vl3x3a', i: 15, j: 17 },
  { kind: 'vl1x2b', i: 18, j: 17 },
  { kind: 'vh4x2c', i: 0, j: 19 },
  { kind: 'vl1x2b', i: 18, j: 19 },
  { kind: 'vl2x1a', i: 4, j: 20 },
  { kind: 'vl2x1b', i: 6, j: 20 },
  { kind: 'vl1x1b', i: 8, j: 20 },
  { kind: 'vl2x1a', i: 12, j: 20 },
  { kind: 'vl2x1a', i: 14, j: 20 },
  { kind: 'vl2x1b', i: 16, j: 20 },
  { kind: 'vh4x2c', i: 0, j: 23 },
  { kind: 'vh2x4a', i: 4, j: 23 },
  { kind: 'vl3x3a', i: 12, j: 23 },
  { kind: 'vl3x3a', i: 15, j: 23 },
  { kind: 'vl1x2b', i: 18, j: 23 },
  { kind: 'vh4x2b', i: 0, j: 25 },
  { kind: 'vl1x2b', i: 18, j: 25 },
  { kind: 'vl2x1a', i: 12, j: 26 },
  { kind: 'vl3x2a', i: 14, j: 26 },
  { kind: 'vl1x2a', i: 17, j: 26 },
  { kind: 'vh3x3a', i: 0, j: 27 },
  { kind: 'vh2x4b', i: 3, j: 27 },
  { kind: 'vl1x1a', i: 13, j: 27 },
  { kind: 'vl1x1b', i: 18, j: 27 },
  { kind: 'vl2x1b', i: 0, j: 30 },
  { kind: 'vl1x1b', i: 2, j: 30 },
  { kind: 'vl1x2b', i: 0, j: 31 },
  { kind: 'vl3x3a', i: 8, j: 31 },
  { kind: 'vl3x3a', i: 11, j: 31 },
  { kind: 'vl3x3a', i: 14, j: 31 },
  { kind: 'vl2x3a', i: 17, j: 31 },
  { kind: 'vl1x2a', i: 0, j: 33 },
  { kind: 'vl2x1a', i: 8, j: 34 },
  { kind: 'vl2x1b', i: 10, j: 34 },
  { kind: 'vl2x1a', i: 12, j: 34 },
  { kind: 'vl2x1b', i: 14, j: 34 },
  { kind: 'vl2x1b', i: 16, j: 34 },
  { kind: 'vl1x1a', i: 18, j: 34 },
  { kind: 'vh2x4a', i: 0, j: 37 },
  { kind: 'vl3x3a', i: 5, j: 37 },
  { kind: 'vl3x3a', i: 8, j: 37 },
  { kind: 'vh4x2b', i: 11, j: 37 },
  { kind: 'vh4x2b', i: 15, j: 37 },
  { kind: 'vh4x2a', i: 11, j: 39 },
  { kind: 'vh3x3a', i: 15, j: 39 },
  { kind: 'vl1x2b', i: 18, j: 39 },
  { kind: 'vl3x2a', i: 5, j: 40 },
  { kind: 'vl3x2b', i: 8, j: 40 },
  { kind: 'vl2x1b', i: 0, j: 41 },
  { kind: 'vl2x1b', i: 11, j: 41 },
  { kind: 'vl2x1b', i: 13, j: 41 },
  { kind: 'vl1x1b', i: 18, j: 41 },
  { kind: 'vl1x2b', i: 0, j: 44 },
  { kind: 'vl1x2a', i: 0, j: 46 },
  { kind: 'vl1x2a', i: 0, j: 48 },
  { kind: 'vl1x2a', i: 0, j: 50 },
  { kind: 'vl1x2b', i: 0, j: 52 },
  { kind: 'vl1x2b', i: 0, j: 54 },
  { kind: 'vl3x2a', i: 16, j: 54 },
  { kind: 'vl3x3a', i: 0, j: 56 },
  { kind: 'vh3x3b', i: 0, j: 59 },
  { kind: 'vl3x2a', i: 14, j: 59 },
  { kind: 'vl2x2b', i: 17, j: 59 },
  { kind: 'vh2x4b', i: 0, j: 62 },
  { kind: 'vl1x2b', i: 2, j: 62 },
  { kind: 'vl1x2a', i: 13, j: 63 },
  { kind: 'vl1x2b', i: 2, j: 64 },
  { kind: 'vl3x2a', i: 14, j: 64 },
  { kind: 'vl2x2a', i: 17, j: 64 },
  { kind: 'vl1x1a', i: 13, j: 65 },
  { kind: 'vh3x3b', i: 0, j: 66 },
  { kind: 'vh2x4c', i: 0, j: 69 },
  { kind: 'vl1x2a', i: 2, j: 69 },
  { kind: 'vl3x3a', i: 13, j: 69 },
  { kind: 'vl3x3a', i: 16, j: 69 },
  { kind: 'vl1x2a', i: 2, j: 71 },
  { kind: 'vl2x3a', i: 11, j: 71 },
  { kind: 'vh2x4b', i: 3, j: 72 },
  { kind: 'vh2x4c', i: 5, j: 72 },
  { kind: 'vl3x3a', i: 13, j: 72 },
  { kind: 'vl3x3a', i: 16, j: 72 },
  { kind: 'vh2x4a', i: 0, j: 73 },
  { kind: 'vl1x2b', i: 2, j: 73 },
  { kind: 'vh2x4a', i: 7, j: 74 },
  { kind: 'vl3x3a', i: 9, j: 74 },
  { kind: 'vl1x2a', i: 12, j: 74 },
  { kind: 'vl1x2b', i: 2, j: 75 },
  { kind: 'vl1x2b', i: 13, j: 75 },
  { kind: 'vh4x2b', i: 3, j: 76 },
  { kind: 'vl1x2b', i: 12, j: 76 },
  { kind: 'vl2x1a', i: 0, j: 77 },
  { kind: 'vl1x1b', i: 2, j: 77 },
  { kind: 'vl2x1a', i: 9, j: 77 },
  { kind: 'vl1x1a', i: 11, j: 77 },
  { kind: 'vl1x1a', i: 13, j: 77 },
];

export const ST_MARKS_BUILDINGS: readonly BuildingPlacement[] = [
  { kind: 'smWallE', i: 0, j: 0 },
  { kind: 'smWallE', i: 4, j: 0 },
  { kind: 'smWallE', i: 14, j: 0 },
  { kind: 'smWallE', i: 18, j: 0 },
  { kind: 'smApse', i: 8, j: 0 },
  { kind: 'smWallN', i: 0, j: 2 },
  { kind: 'smCutS', i: 20, j: 2 },
  { kind: 'smWallN', i: 0, j: 6 },
  { kind: 'smCutS', i: 20, j: 6 },
  { kind: 'smWallN', i: 0, j: 10 },
  { kind: 'smCutS', i: 20, j: 10 },
  { kind: 'smWallN', i: 0, j: 14 },
  { kind: 'smCutS', i: 20, j: 14 },
  { kind: 'smWallN', i: 0, j: 18 },
  { kind: 'smCutS', i: 20, j: 18 },
  { kind: 'smWallN', i: 0, j: 22 },
  { kind: 'smCutS', i: 20, j: 22 },
  { kind: 'smCutW', i: 2, j: 24 },
  { kind: 'smCutW', i: 6, j: 24 },
  { kind: 'smCutW', i: 13, j: 24 },
  { kind: 'smCutW3', i: 17, j: 24 },
  { kind: 'smCiborium', i: 10, j: 3 },
  { kind: 'smScreen', i: 5, j: 7 },
  { kind: 'smScreen', i: 13, j: 7 },
  { kind: 'smPier', i: 6, j: 13 },
  { kind: 'smPier', i: 6, j: 19 },
  { kind: 'smPierCut', i: 15, j: 13 },
  { kind: 'smPierCut', i: 15, j: 19 },
  { kind: 'smAmbo', i: 18, j: 8 },
];

export const LIDO_BUILDINGS: readonly BuildingPlacement[] = [
  { kind: 'sanNicoloMonastery', i: 9, j: 19 },
  { kind: 'sanNicolo', i: 13, j: 20 },
  { kind: 'sanNicoloCampanile', i: 16, j: 23 },
  { kind: 'vPavilionA', i: 28, j: 14 },
  { kind: 'vPavilionB', i: 33, j: 14 },
  { kind: 'vPavilionB', i: 28, j: 19 },
  { kind: 'vCouncilAwning', i: 33, j: 19 },
  { kind: 'vPavilionA', i: 28, j: 24 },
  { kind: 'vPavilionA', i: 30, j: 25 },
  { kind: 'vBannerRed', i: 31, j: 13 },
  { kind: 'vBannerBlue', i: 44, j: 26 },
  { kind: 'vBannerGreen', i: 59, j: 26 },
  { kind: 'vLandingShed', i: 47, j: 32 },
  { kind: 'vMarketBooth', i: 53, j: 32 },
  { kind: 'vDogeGalleyJ', i: 41, j: 35 },
  { kind: 'vBargeJ', i: 56, j: 35 },
  { kind: 'vBargeJ', i: 29, j: 35 },
  { kind: 'vTransportJ', i: 49, j: 38 },
  { kind: 'vRoundShipJ', i: 63, j: 37 },
  { kind: 'vGalleyJ', i: 36, j: 37 },
];

/** 3.1's places on `venice` besides its markers: Pierre at the start and his way through the city (LEAD). */
export const VENICE_PLACES = {
  PIERRE: { x: 20.7, y: 8.9 },
  LEAD: [{ x: 17.5, y: 11 }, { x: 12, y: 12.5 }, { x: 10.5, y: 15.5 }, { x: 10.5, y: 25.5 }, { x: 10, y: 28.5 }, { x: 4.5, y: 32.5 }, { x: 3.5, y: 47.5 }, { x: 5.5, y: 54 }, { x: 10.5, y: 54.5 }, { x: 13.5, y: 53.5 }, { x: 17.5, y: 51.5 }],
} as const;

/** 3.3's places in `stMarks` besides its markers: the two envoys behind the marshal. */
export const ST_MARKS_PLACES = {
  CROWD: [{ x: 10.5, y: 14.5 }, { x: 3.5, y: 7.5 }, { x: 6, y: 4 }, { x: 18.5, y: 18 }, { x: 18, y: 22 }],
  ENVOY1: { x: 11.5, y: 7 },
  ENVOY2: { x: 9, y: 9.5 },
} as const;

/**
 * 3.2's and 3.4's places on `lido` besides its markers: the marshal (and the Doge) by the landing,
 * also where the bowl is handed over; the five lords' pavilions (LORD); where each errand starts
 * (NICOLO, MARKET) with Pierre beside him; the bread seller's way to the council awning (SEL) and
 * where he goes after it; the two at the awning; the guard's beat (GUARD_A, GUARD_B).
 */
export const LIDO_PLACES = {
  MARSHAL: { x: 42.5, y: 30.8 },
  LORD: [{ x: 30.5, y: 16.8 }, { x: 35.5, y: 16.8 }, { x: 30.8, y: 21.8 }, { x: 28.5, y: 26.6 }, { x: 32.7, y: 26.3 }],
  NICOLO: { x: 14.5, y: 26.5 },
  PIERRE_NICOLO: { x: 16, y: 27.2 },
  MARKET: { x: 60.5, y: 31.5 },
  PIERRE_MARKET: { x: 61.8, y: 30.4 },
  SEL: [{ x: 57.5, y: 28.5 }, { x: 38.5, y: 28.5 }, { x: 38.5, y: 22.5 }],
  COUNCIL_DOGE: { x: 34, y: 22.3 },
  COUNCIL_MARSHAL: { x: 32.6, y: 22.8 },
  GUARD_A: { x: 51.5, y: 30.5 },
  GUARD_B: { x: 51.5, y: 32.5 },
  SELLER_AWAY: { x: 45.5, y: 28.5 },
} as const;

/** Who stands at a spot: a dog (the cast's dogs, the Doge: CAST_BOX), a man (a 120 px man), a thing picked up or a threshold. */
export type SpotWho = 'dog' | 'man' | 'pickup' | 'threshold';

/** A stage's marker or place (LEAD3: the fourth of LEAD), or a grid point. */
export type PlaceRef = string | { readonly x: number; readonly y: number };

/** A spot of a stage, who stands there and the free ground (tiles) he needs round it. */
export interface Level3Spot {
  readonly name: string;
  readonly who: SpotWho;
  readonly clear: number;
  /** A man: the scenes he stands there in (none: a point he only passes on a line). */
  readonly scenes?: readonly string[];
}

/** A straight line (point to point) a scripted character walks, and his body (a man 0.45, a dog 0.25). */
export interface Level3Line {
  readonly name: string;
  readonly who: 'dog' | 'man';
  readonly points: readonly PlaceRef[];
}

/** A line said by somebody standing on the stage (`at`), with Zampano where the script has him (`player`). */
export interface Level3Say {
  readonly scene: string;
  readonly speaker: string;
  readonly at: PlaceRef;
  readonly player: PlaceRef;
  readonly text: string;
}

export const LEVEL3_SPOTS: Readonly<Record<'venice' | 'stMarks' | 'lido', readonly Level3Spot[]>> = {
  venice: [
    { name: 'S', who: 'dog', clear: 1 },
    { name: '1', who: 'pickup', clear: 0.5 },
    { name: '2', who: 'pickup', clear: 0.5 },
    { name: '3', who: 'pickup', clear: 0.5 },
    { name: '4', who: 'pickup', clear: 0.5 },
    { name: '5', who: 'pickup', clear: 0.5 },
    { name: '6', who: 'pickup', clear: 0.5 },
    { name: '7', who: 'dog', clear: 1 },
    { name: '8', who: 'pickup', clear: 0.5 },
    { name: 'PIERRE', who: 'dog', clear: 1 },
  ],
  stMarks: [
    { name: 'S', who: 'dog', clear: 1 },
    { name: '7', who: 'dog', clear: 1 },
    { name: '2', who: 'dog', clear: 1 },
    { name: '4', who: 'man', clear: 1.2, scenes: ['3.3'] },
    { name: '0', who: 'dog', clear: 1 },
    { name: 'CROWD0', who: 'man', clear: 1.2, scenes: ['3.3', '3.4'] },
    { name: 'CROWD1', who: 'man', clear: 1.2, scenes: ['3.3', '3.4'] },
    { name: 'CROWD2', who: 'man', clear: 1.2, scenes: ['3.3', '3.4'] },
    { name: 'CROWD3', who: 'man', clear: 1.2, scenes: ['3.3', '3.4'] },
    { name: 'CROWD4', who: 'man', clear: 1.2, scenes: ['3.3', '3.4'] },
    { name: 'ENVOY1', who: 'man', clear: 1.2, scenes: ['3.3'] },
    { name: 'ENVOY2', who: 'man', clear: 1.2, scenes: ['3.3'] },
  ],
  lido: [
    { name: 'S', who: 'dog', clear: 1 },
    { name: '0', who: 'dog', clear: 1 },
    { name: '1', who: 'pickup', clear: 0.5 },
    { name: '2', who: 'pickup', clear: 0.5 },
    { name: '3', who: 'pickup', clear: 0.5 },
    { name: '4', who: 'pickup', clear: 0.5 },
    { name: '5', who: 'pickup', clear: 0.5 },
    { name: '6', who: 'pickup', clear: 0.5 },
    { name: '7', who: 'threshold', clear: 0.45 },
    { name: '8', who: 'dog', clear: 1 },
    { name: '9', who: 'man', clear: 1.2, scenes: ['3.4'] },
    { name: 'MARSHAL', who: 'dog', clear: 1 },
    { name: 'COUNCIL_DOGE', who: 'dog', clear: 1 },
    { name: 'COUNCIL_MARSHAL', who: 'dog', clear: 1 },
    { name: 'GUARD_A', who: 'man', clear: 1.2, scenes: ['3.4'] },
    { name: 'GUARD_B', who: 'man', clear: 1.2, scenes: ['3.4'] },
    { name: 'SEL0', who: 'man', clear: 1.2 },
    { name: 'SEL1', who: 'man', clear: 1.2 },
    { name: 'SEL2', who: 'man', clear: 1.2 },
    { name: 'SELLER_AWAY', who: 'man', clear: 1.2, scenes: ['3.4'] },
    { name: 'NICOLO', who: 'dog', clear: 1 },
    { name: 'PIERRE_NICOLO', who: 'dog', clear: 1 },
    { name: 'MARKET', who: 'dog', clear: 1 },
    { name: 'PIERRE_MARKET', who: 'dog', clear: 1 },
    { name: 'LORD0', who: 'pickup', clear: 0.5 },
    { name: 'LORD1', who: 'pickup', clear: 0.5 },
    { name: 'LORD2', who: 'pickup', clear: 0.5 },
    { name: 'LORD3', who: 'pickup', clear: 0.5 },
    { name: 'LORD4', who: 'pickup', clear: 0.5 },
  ],
};

export const LEVEL3_LINES: Readonly<Record<'venice' | 'stMarks' | 'lido', readonly Level3Line[]>> = {
  venice: [
    { name: "3.1 Pierre leads (followLeader)", who: 'man', points: ['PIERRE', 'LEAD0', 'LEAD1', 'LEAD2', 'LEAD3', 'LEAD4', 'LEAD5', 'LEAD6', 'LEAD7', 'LEAD8', 'LEAD9', 'LEAD10', '7'] },
    { name: "3.1 Pierre leads (dog radius)", who: 'dog', points: ['PIERRE', 'LEAD0', 'LEAD1', 'LEAD2', 'LEAD3', 'LEAD4', 'LEAD5', 'LEAD6', 'LEAD7', 'LEAD8', 'LEAD9', 'LEAD10', '7'] },
  ],
  stMarks: [
  ],
  lido: [
    { name: "3.4 the seller (followLeader)", who: 'man', points: ['9', 'SEL0', 'SEL1', 'SEL2', '8'] },
    { name: "3.4 the seller leaves (goto)", who: 'man', points: ['8', 'SELLER_AWAY'] },
    { name: "3.4 the guard (patrol)", who: 'man', points: ['GUARD_A', 'GUARD_B'] },
  ],
};

export const LEVEL3_SAYS: Readonly<Record<'venice' | 'stMarks' | 'lido', readonly Level3Say[]>> = {
  venice: [
    { scene: '3.1', speaker: "sbrimbrulon", at: 'PIERRE', player: 'S', text: "STAY BEHIND ME, LITTLE ONE..." },
  ],
  stMarks: [
    { scene: '3.3', speaker: "marshal", at: '7', player: 'S', text: "I WAS AT THE FRONT... TAKE MY PLACE." },
    { scene: '3.3', speaker: "marshal", at: '7', player: '2', text: "THAT IS HOW IT WAS..." },
    { scene: '3.3', speaker: "crowd 0 (SOB! YES!)", at: 'CROWD0', player: '2', text: "" },
    { scene: '3.3', speaker: "crowd 1 (SOB! YES!)", at: 'CROWD1', player: '2', text: "" },
    { scene: '3.3', speaker: "crowd 2 (SOB! YES!)", at: 'CROWD2', player: '2', text: "" },
    { scene: '3.3', speaker: "crowd 3 (SOB! YES!)", at: 'CROWD3', player: '2', text: "" },
    { scene: '3.3', speaker: "crowd 4 (SOB! YES!)", at: 'CROWD4', player: '2', text: "" },
    { scene: '3.3', speaker: "cantor (the noise)", at: '4', player: '2', text: "" },
    { scene: '3.4', speaker: "doge", at: '0', player: '2', text: "I AM OLD AND I CANNOT SEE..." },
  ],
  lido: [
    { scene: '3.2', speaker: "marshal", at: 'MARSHAL', player: 'S', text: "I SIGNED IT MYSELF..." },
    { scene: '3.2', speaker: "marshal", at: 'MARSHAL', player: 'S', text: "A MARK IS NOT A COIN..." },
    { scene: '3.2', speaker: "marshal", at: 'MARSHAL', player: 'S', text: "THE WHOLE ARMY DID NOT COME..." },
    { scene: '3.2', speaker: "marshal", at: 'MARSHAL', player: 'S', text: "SIX TENTS... (after SHOW THE MARSHAL THE BOWL)" },
    { scene: '3.2', speaker: "sbrimbrulon", at: 'PIERRE_NICOLO', player: 'NICOLO', text: "THE DOGE HAS MEN ON THE ISLAND..." },
    { scene: '3.2', speaker: "sbrimbrulon", at: '0', player: 'S', text: "A FULL BOWL... (after the card, Pierre beside him)" },
    { scene: '3.2', speaker: "marshal", at: 'MARSHAL', player: 'S', text: "AGAIN. THIS TIME THE GREAT LORDS..." },
    { scene: '3.2', speaker: "marshal", at: 'MARSHAL', player: 'S', text: "THIRTY-FOUR THOUSAND... (after the hand-over)" },
    { scene: '3.2', speaker: "marshal", at: 'MARSHAL', player: 'S', text: "THEN ONE OF US IS WRONG... (after the hand-over)" },
    { scene: '3.4', speaker: "doge", at: 'MARSHAL', player: 'S', text: "YOU ORDERED SHIPS..." },
    { scene: '3.4', speaker: "doge", at: 'MARSHAL', player: 'S', text: "AND UNTIL YOU PAY..." },
    { scene: '3.4', speaker: "sbrimbrulon", at: 'PIERRE_MARKET', player: 'MARKET', text: "THE DOGE SAYS NO BREAD..." },
    { scene: '3.4', speaker: "sbrimbrulon", at: 'PIERRE_MARKET', player: 'MARKET', text: "HALF A LOAF TODAY... (after the errand, set back at MARKET)" },
    { scene: '3.4', speaker: "council (overheard at 8)", at: '8', player: { x: 36.5, y: 23.5 }, text: "...ZARA..." },
    { scene: '3.4', speaker: "council (the Doge under the awning)", at: 'COUNCIL_DOGE', player: { x: 36.5, y: 23.5 }, text: "" },
    { scene: '3.4', speaker: "council (the marshal under the awning)", at: 'COUNCIL_MARSHAL', player: { x: 36.5, y: 23.5 }, text: "" },
  ],
};
