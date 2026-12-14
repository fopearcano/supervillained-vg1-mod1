import { describe, expect, it } from 'vitest';
import { compareDepth, overlapWidth, rectsOverlap, type Rect } from '../src/core/math/depth';
import { OCCLUSION, PLAYER } from '../src/config';
import { gridToScreen } from '../src/core/math/projection';
import { BUILDINGS, CITY_KINDS, CITY_ZONE, VENICE_KINDS, VENICE_ZONE, blockFrame, buildingFrame, buildingPieces, buildingProblems, footprintTiles, type BuildingDef, type BuildingKind } from '../src/systems/world/buildings';
import { BLOCK_TINTS, blockColumn, blockLabel, blockTint, drawBuildingPlaceholder, labelLines, labelWords, layoutLabel, roofLines, wrapLabel, type LabelFont } from '../src/core/assets/placeholders/buildingArt';
import { alphaOf, rgba } from '../src/core/util/color';

/** Zampanò's screen box (entities/zampano.ts) and his body (PLAYER.RADIUS). */
const DOG: Rect = { x: -15, y: -32, w: 30, h: 35 };
const RADIUS = 0.26;

describe('buildings bigger than a tile', () => {
  it('cuts a drawing into a + b columns that tile it, each sorted on a whole screen pixel', () => {
    for (const def of Object.values(BUILDINGS) as BuildingDef[]) {
      const f = buildingFrame(def, def.height + 40);
      const pieces = buildingPieces(10, 20, def, f.w, f.h);
      expect(pieces).toHaveLength(def.a + def.b);
      expect(pieces[0]!.x0).toBe(0);
      expect(pieces[pieces.length - 1]!.x1).toBe(f.w);
      for (let k = 1; k < pieces.length; k++) expect(pieces[k]!.x0).toBe(pieces[k - 1]!.x1);
      const front = gridToScreen(10 + def.a, 20 + def.b);
      for (const p of pieces) {
        const s = gridToScreen(p.gx, p.gy);
        expect(Number.isInteger(s.x - front.x)).toBe(true);
        expect(Number.isInteger(s.y - front.y)).toBe(true);
        // The piece's anchor puts its pixels where the whole drawing would be.
        expect(s.x - p.anchorX + 0).toBe(front.x - f.anchorX + p.x0);
        expect(s.y - p.anchorY).toBe(front.y - f.anchorY);
      }
    }
  });

  it('draws the dog in front of a building or behind it rightly wherever that is clear', () => {
    const shapes: [number, number][] = [[1, 1], [2, 1], [1, 2], [2, 2], [3, 2], [2, 4], [4, 2], [6, 6], [7, 3]];
    for (const [a, b] of shapes) {
      const def: BuildingDef = { a, b, height: 120, zone: 'test' };
      const i0 = 20;
      const j0 = 20;
      const f = buildingFrame(def, 180);
      const pieces = buildingPieces(i0, j0, def, f.w, f.h);
      const front = gridToScreen(i0 + a, j0 + b);
      let spots = 0;
      let wrong = 0;
      for (let gy = j0 - 3; gy <= j0 + b + 3; gy += 0.125) {
        for (let gx = i0 - 3; gx <= i0 + a + 3; gx += 0.125) {
          // Outside the footprint, with room for his body.
          if (gx > i0 - RADIUS && gx < i0 + a + RADIUS && gy > j0 - RADIUS && gy < j0 + b + RADIUS) continue;
          const s = gridToScreen(gx, gy);
          const dogRect = { x: s.x + DOG.x, y: s.y + DOG.y, w: DOG.w, h: DOG.h };
          const dog = { gx, gy, depthBias: 0, id: 1 };
          let bad = 0;
          let touching = false;
          for (const p of pieces) {
            const rect = { x: front.x - f.anchorX + p.x0, y: front.y - f.anchorY, w: p.x1 - p.x0, h: f.h };
            if (!rectsOverlap(rect, dogRect)) continue;
            // Truth, where it is clear: he is behind every part of the column's footprint (the
            // column must be drawn over him), or in front of every part (drawn under him).
            const dx0 = Math.max(-16 * a, p.x0 - 16 * a);
            const dx1 = Math.min(16 * b, p.x1 - 16 * a);
            const frontDepth = (dx: number) => i0 + a + j0 + b - Math.abs(dx) / 16;
            const backDepth = (dx: number) => {
              const t = (dx + 16 * a) / 16;
              return t < b ? i0 + j0 + b - t : i0 + j0 + t - b;
            };
            const minBack = Math.min(backDepth(dx0), backDepth(dx1), dx0 < 16 * (b - a) && dx1 > 16 * (b - a) ? i0 + j0 : Infinity);
            const maxFront = Math.max(frontDepth(dx0), frontDepth(dx1), dx0 < 0 && dx1 > 0 ? i0 + a + j0 + b : -Infinity);
            const depth = gx + gy;
            if (depth >= minBack && depth <= maxFront) continue;
            touching = true;
            const drawnOver = compareDepth({ gx: p.gx, gy: p.gy, depthBias: 0, id: 2 }, dog) > 0;
            if (drawnOver !== depth < minBack) bad += Math.min(rect.x + rect.w, dogRect.x + dogRect.w) - Math.max(rect.x, dogRect.x);
          }
          if (!touching) continue;
          spots++;
          if (bad > 0) wrong++;
        }
      }
      expect(spots, `${a}x${b}`).toBeGreaterThan(100);
      expect(wrong, `${a}x${b}: ${wrong} of ${spots} spots wrong`).toBe(0);
          }
  });

  it('does not fade a building he walks along, pressed against its faces (OCCLUSION.BUILDING_MIN_COVER)', () => {
    // World.render: a building fades whole when a column drawn after him covers enough of his width.
    const fades = (pieces: ReturnType<typeof buildingPieces>, f: { anchorX: number; anchorY: number; h: number }, front: { x: number; y: number }, gx: number, gy: number) => {
      const s = gridToScreen(gx, gy);
      const dogRect = { x: s.x + DOG.x, y: s.y + DOG.y, w: DOG.w, h: DOG.h };
      const dog = { gx, gy, depthBias: 0, id: 1 };
      return pieces.some((p) => {
        const rect = { x: front.x - f.anchorX + p.x0, y: front.y - f.anchorY, w: p.x1 - p.x0, h: f.h };
        return compareDepth({ gx: p.gx, gy: p.gy, depthBias: 0, id: 2 }, dog) > 0 && overlapWidth(rect, dogRect) >= OCCLUSION.BUILDING_MIN_COVER;
      });
    };
    for (const [a, b] of [[6, 6], [3, 2], [2, 3], [7, 3], [2, 2]] as const) {
      const def: BuildingDef = { a, b, height: 120, zone: 'test' };
      const f = buildingFrame(def, 200);
      const pieces = buildingPieces(20, 20, def, f.w, f.h);
      const front = gridToScreen(20 + a, 20 + b);
      const r = PLAYER.RADIUS + 1e-4;
      // Along the lit (+j) face and the shaded (+i) face, as close as his body lets him.
      for (let t = -r; t <= a + r; t += 0.01) expect(fades(pieces, f, front, 20 + t, 20 + b + r), `${a}x${b} +j at ${t.toFixed(2)}`).toBe(false);
      for (let t = -r; t <= b + r; t += 0.01) expect(fades(pieces, f, front, 20 + a + r, 20 + t), `${a}x${b} +i at ${t.toFixed(2)}`).toBe(false);
      // Behind it, he is hidden: it fades.
      expect(fades(pieces, f, front, 20 + a / 2, 20 - r), `${a}x${b} behind`).toBe(true);
      expect(fades(pieces, f, front, 20 - r, 20 + b / 2), `${a}x${b} behind, the other side`).toBe(true);
    }
  });

  it('finds buildings off their walls, outside the map, unknown or overlapping', () => {
    const rows = ['%%%:', '%%%:', '::::'];
    expect(buildingProblems(rows, [{ kind: 'h21a', i: 0, j: 0 }, { kind: 'h11a', i: 2, j: 1 }])).toEqual([]);
    expect(buildingProblems(rows, [{ kind: 'h22a', i: 2, j: 0 }]).join()).toMatch(/is ':'/);
    expect(buildingProblems(rows, [{ kind: 'h22a', i: 0, j: 2 }]).join()).toMatch(/outside|is ':'/);
    expect(buildingProblems(rows, [{ kind: 'h21a', i: 0, j: 0 }, { kind: 'h11a', i: 1, j: 0 }]).join()).toMatch(/overlaps/);
    expect(buildingProblems(rows, [{ kind: 'nope' as never, i: 0, j: 0 }]).join()).toMatch(/unknown/);
    expect(footprintTiles({ kind: 'h23a', i: 4, j: 5 })).toHaveLength(6);
  });

  it("stands a ship or a boat on open water only, and a stage's buildings in its own zone only", () => {
    // vBargeI: a water kind 3 x 1 (Venice); vl2x1a: a low Venetian house 2 x 1.
    const rows = ['~~~%%', ':::%%'];
    expect(BUILDINGS.vBargeI.water).toBe(true);
    expect(buildingProblems(rows, [{ kind: 'vBargeI', i: 0, j: 0 }, { kind: 'vl2x1a', i: 3, j: 0 }])).toEqual([]);
    // A ship on walkable ground or on a wall, a house on the water: refused.
    expect(buildingProblems(rows, [{ kind: 'vBargeI', i: 0, j: 1 }]).join()).toMatch(/is ':', not '~'/);
    expect(buildingProblems(rows, [{ kind: 'vBargeI', i: 2, j: 0 }]).join()).toMatch(/is '%', not '~'/);
    expect(buildingProblems(rows, [{ kind: 'vl2x1a', i: 0, j: 0 }]).join()).toMatch(/is '~', not '%'/);
    // The zone: each kind belongs to one, and a stage of another zone refuses it.
    expect(buildingProblems(rows, [{ kind: 'vl2x1a', i: 3, j: 0 }], 'ch03_venice')).toEqual([]);
    expect(buildingProblems(rows, [{ kind: 'vl2x1a', i: 3, j: 0 }], 'ch07_constantinople').join()).toMatch(/a ch03_venice building on a ch07_constantinople stage/);
    expect(buildingProblems(rows, [{ kind: 'h21a', i: 3, j: 0 }], 'ch03_venice').join()).toMatch(/a ch07_constantinople building/);
  });

  it('keeps every kind in one zone, its key unique across the zones', () => {
    const city = Object.keys(CITY_KINDS);
    const venice = Object.keys(VENICE_KINDS);
    expect(city.filter((k) => venice.includes(k))).toEqual([]);
    expect(Object.keys(BUILDINGS).sort()).toEqual([...city, ...venice].sort());
    for (const k of city) expect(BUILDINGS[k as BuildingKind].zone, k).toBe(CITY_ZONE);
    for (const k of venice) expect(BUILDINGS[k as BuildingKind].zone, k).toBe(VENICE_ZONE);
    // Only ships and boats float.
    expect(city.filter((k) => (BUILDINGS[k as BuildingKind] as BuildingDef).water)).toEqual([]);
  });
});

/**
 * A stand-in for the game's pixel font (core/render/text/pixelFont.ts: 8 px a glyph, cells 8 high in
 * Press Start 2P): every glyph a 7 x 7 square with its spacing column and row, the space blank.
 */
const SQUARES: LabelFont = { advance: 8, cellH: 8, inked: (ch, x, y) => ch !== ' ' && x < 7 && y < 7 };

describe('a building not yet drawn: its labelled block', () => {
  const kinds = Object.keys(BUILDINGS) as BuildingKind[];

  it('fills the frame contract at the catalogue height: (a + b) * 16 wide, the footprint diamond under it', () => {
    for (const kind of kinds) {
      const def = BUILDINGS[kind];
      const f = blockFrame(def);
      expect(f, kind).toEqual(buildingFrame(def, def.height + 8 * (def.a + def.b)));
      const pb = drawBuildingPlaceholder(kind, def, SQUARES);
      expect([pb.w, pb.h], kind).toEqual([f.w, f.h]);
      // Its top reaches the frame's top (the back vertex `height` px up), nothing above the frame.
      expect(Math.min(...Array.from({ length: f.w }, (_, x) => blockColumn(def, x).top)), kind).toBe(0);
    }
  });

  it('rises from the footprint at every column: opaque from its top to the front edge, none below, no gap', () => {
    for (const kind of kinds) {
      const def = BUILDINGS[kind];
      const { a, b } = def;
      const pb = drawBuildingPlaceholder(kind, def, SQUARES);
      const h = pb.h;
      for (let x = 0; x < pb.w; x++) {
        const c = x + 0.5;
        // The footprint's front edge under the column's middle (the front vertex at (16a, h)).
        const edge = c <= 16 * a ? h - 8 * a + c / 2 : h - (c - 16 * a) / 2;
        const rows = Array.from({ length: h }, (_, y) => alphaOf(pb.get(x, y)) > 0);
        const first = rows.indexOf(true);
        const last = rows.lastIndexOf(true);
        expect(Math.abs(last + 0.5 - edge), `${kind} column ${x}: its foot ${last}, the edge at ${edge}`).toBeLessThanOrEqual(0.25);
        expect(rows.slice(first, last + 1).every(Boolean), `${kind} column ${x}: a gap`).toBe(true);
        expect(last - first + 1, `${kind} column ${x}`).toBeGreaterThan(def.height);
      }
      // The whole footprint diamond is under it.
      const P: Array<[number, number]> = [[16 * b, h - 8 * (a + b)], [16 * (a + b), h - 8 * b], [16 * a, h], [0, h - 8 * a]];
      const inside = (x: number, y: number) =>
        P.every(([x1, y1], n) => {
          const [x2, y2] = P[(n + 1) % 4]!;
          return (x2 - x1) * (y - y1) - (y2 - y1) * (x - x1) >= 0;
        });
      for (let y = h - 8 * (a + b); y < h; y++)
        for (let x = 0; x < pb.w; x++) if (inside(x + 0.5, y + 0.5)) expect(alphaOf(pb.get(x, y)), `${kind} (${x}, ${y})`).toBeGreaterThan(0);
    }
  });

  it('is flat: a light top, a mid left face, a darker right face, an outline; a landmark warm, a house cool, a ship ochre', () => {
    for (const kind of ['hagiaSophia', 'h22a', 'vGalleyI', 'vRoundShipJ'] as const) {
      const def: BuildingDef = BUILDINGS[kind];
      const tint = def.water ? BLOCK_TINTS.ship : def.landmark ? BLOCK_TINTS.landmark : BLOCK_TINTS.house;
      expect(blockTint(def), kind).toBe(tint);
      const pb = drawBuildingPlaceholder(kind, def);
      const used = new Set<number>();
      for (let y = 0; y < pb.h; y++) for (let x = 0; x < pb.w; x++) if (alphaOf(pb.get(x, y)) > 0) used.add(pb.get(x, y));
      expect([...used].sort(), kind).toEqual([tint.top, tint.left, tint.right, tint.ink].map((c) => rgba(c)).sort());
      // The left face at its middle, the right face at its middle, the top at the back corner.
      const mid = (x: number) => {
        const c = blockColumn(def, x);
        return pb.get(x, Math.round((c.eaves + c.foot) / 2));
      };
      expect(mid(8 * def.a)).toBe(rgba(tint.left));
      expect(mid(16 * def.a + 8 * def.b)).toBe(rgba(tint.right));
      expect(pb.get(16 * def.b, 2)).toBe(rgba(tint.top));
      expect(pb.get(0, blockColumn(def, 0).foot)).toBe(rgba(tint.ink));
    }
    const lum = (hex: string) => [1, 3, 5].reduce((s, i) => s + parseInt(hex.slice(i, i + 2), 16), 0);
    for (const t of Object.values(BLOCK_TINTS)) expect(lum(t.top) > lum(t.left) && lum(t.left) > lum(t.right) && lum(t.right) > lum(t.ink)).toBe(true);
    const warmth = (hex: string) => parseInt(hex.slice(1, 3), 16) - parseInt(hex.slice(5, 7), 16);
    expect(warmth(BLOCK_TINTS.landmark.left)).toBeGreaterThan(0);
    expect(warmth(BLOCK_TINTS.house.left)).toBeLessThan(0);
    // Every ship and boat in the ochre, nothing else in it.
    for (const [kind, def] of Object.entries(BUILDINGS) as Array<[string, BuildingDef]>) expect(blockTint(def, kind) === BLOCK_TINTS.ship, kind).toBe(def.water === true);
    // No two tints share a face's colour.
    const tints = Object.values(BLOCK_TINTS);
    for (const k of ['top', 'left', 'right'] as const) expect(new Set(tints.map((t) => t[k])).size).toBe(tints.length);
  });

  it("draws the Lido camp's banners each in its pennant's colour, every other kind in its class's", () => {
    const own = { vBannerRed: BLOCK_TINTS.bannerRed, vBannerBlue: BLOCK_TINTS.bannerBlue, vBannerGreen: BLOCK_TINTS.bannerGreen } as const;
    for (const [kind, tint] of Object.entries(own) as Array<[BuildingKind, (typeof own)[keyof typeof own]]>) {
      expect(blockTint(BUILDINGS[kind], kind), kind).toBe(tint);
      const pb = drawBuildingPlaceholder(kind, BUILDINGS[kind]);
      expect(pb.get(8, blockColumn(BUILDINGS[kind], 8).foot - 4), kind).toBe(rgba(tint.left));
    }
    // The hue of each: red, blue, green the strongest channel of its faces.
    const strongest = (hex: string) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)).reduce((m, v, i, a) => (v > a[m]! ? i : m), 0);
    expect([BLOCK_TINTS.bannerRed, BLOCK_TINTS.bannerBlue, BLOCK_TINTS.bannerGreen].map((t) => strongest(t.left))).toEqual([0, 2, 1]);
    // The city keeps its classes' tints, whatever its kinds are called.
    for (const [kind, def] of Object.entries(BUILDINGS) as Array<[BuildingKind, BuildingDef]>)
      if (!(kind in own)) expect(blockTint(def, kind), kind).toBe(blockTint(def));
  });

  it("labels level 3's blocks by name, not code, in whole words", () => {
    const words = (kind: BuildingKind) => blockLabel(kind, BUILDINGS[kind]);
    expect(words('vGalleyI')).toEqual({ words: ['GALLEY'], whole: true });
    expect(words('vGalleyIDressed').words).toEqual(['GALLEY', 'DRESSED']);
    expect(words('vDogeGalleyJ').words).toEqual(['DOGE', 'GALLEY']);
    expect(words('vPavilionA').words).toEqual(['TENT']);
    expect(words('vBannerGreen')).toEqual({ words: ['FLAG'], whole: true, at: { on: 'wall', stack: true } });
    expect(words('sanNicolo').words).toEqual(['ABBEY']);
    expect(words('sanMarco')).toEqual({ words: ['SAN', 'MARCO'], whole: true, at: { on: 'wall', cols: [0, 4] } });
    expect(words('vh2x4a').at).toEqual({ on: 'roof' });
    expect(words('vGalleyI').at).toBeUndefined();
    // A place's lines: on the Basilica's front left of its bell tower (columns 0 to 4), on a house's roof.
    for (const l of labelLines(BUILDINGS.sanMarco, SQUARES, { on: 'wall', cols: [0, 4] })) expect([l.x0 >= 2, l.x1 <= 62], `${l.y}`).toEqual([true, true]);
    expect(roofLines(BUILDINGS.vh2x4a, SQUARES, 1)[0]!.fits).toBeGreaterThanOrEqual('HOUSE'.length);
    expect(roofLines(BUILDINGS.vl1x1a, SQUARES, 2)).toEqual([]);
    expect(words('arsenaleGate').words).toEqual(['ARSENALE', 'GATE']);
    expect(words('smApse')).toEqual({ words: ['APSE'], whole: true, at: { on: 'wall', low: true } });
    // Low (the apse, at the top of what the camera reaches): on the lowest wall rows that hold it,
    // between the default's two last lines (the last one too narrow for its four glyphs).
    const apse = layoutLabel('smApse', BUILDINGS.smApse, SQUARES);
    const lines = labelLines(BUILDINGS.smApse, SQUARES);
    expect(apse.text).toEqual(['APSE']);
    expect(apse.lines.map((l) => [l.y, l.fits >= 4])).toEqual([[159, true]]);
    expect(lines.at(-1)!).toMatchObject({ y: 163, fits: 2 });
    expect(words('vHullOnStocks').words).toEqual(['HULL', 'ON', 'STOCKS']);
    expect(words('sanMarcoCanonica').words).toEqual(['SAN', 'MARCO', 'CANONICA']);
    expect(words('smWallN').words).toEqual(['WALL']);
    expect(words('smCutW3').words).toEqual([]);
    expect(words('sanMarcoCampanile').words).toEqual(['SAN', 'MARCO', 'BELL', 'TOWER']);
    expect(words('vPavilionB').words).toEqual(['TENT']);
    expect(words('vh3x3b')).toEqual({ words: ['HOUSE'], whole: true, at: { on: 'roof' } });
    expect(words('vl1x2a').words).toEqual([]);
    // The big city's keep their names as they were.
    expect(words('hagiaSophia')).toEqual({ words: ['HAGIA', 'SOPHIA'], whole: false });
    expect(words('h11a')).toEqual({ words: ['H11A'], whole: false });
    expect(wrapLabel(['SAN', 'MARCO', 'CAMPANILE'], [9, 9], true)).toEqual(['SAN MARCO', 'CAMPANILE']);
    expect(wrapLabel(['SAN', 'MARCO', 'CAMPANILE'], [6, 6], true)).toEqual(['SAN', 'MARCO']);
    expect(wrapLabel(['CAMPANILE'], [6], true)).toEqual(['CAMPA.']);
    expect(wrapLabel(['BANNER'], [3, 3, 3], true)).toEqual([]);
    expect(wrapLabel(['OSPIZIO', 'ORSEOLO'], [2, 8, 8], true)).toEqual(['', 'OSPIZIO', 'ORSEOLO']);
    // No Venetian block shows a zone prefix, a variant letter or a word broken in two (a banner's
    // word down its pole one glyph a line, whole).
    for (const [kind, def] of Object.entries(BUILDINGS) as Array<[BuildingKind, BuildingDef]>) {
      if (def.zone !== VENICE_ZONE) continue;
      const label = blockLabel(kind, def);
      const { text } = layoutLabel(kind, def, SQUARES);
      if (label.at?.stack) {
        expect(text.every((t) => t.length === 1), kind).toBe(true);
        expect(text.join(''), kind).toBe(label.words.join(' '));
        continue;
      }
      const tokens = text.join(' ').split(' ').filter(Boolean);
      tokens.forEach((t, n) => {
        const word = label.words[n]!;
        expect(t.endsWith('.') ? word.startsWith(t.slice(0, -1)) && t.length >= 6 : t === word, `${kind}: ${text.join('/')}`).toBe(true);
      });
      for (const w of label.words) expect(/^(V|SM)[A-Z]|^[A-Z]\d*$/.test(w), `${kind}: ${w}`).toBe(false);
    }
  });

  it("writes the kind's name on its front, in words, as much as fits", () => {
    expect(labelWords('hagiaSophia')).toEqual(['HAGIA', 'SOPHIA']);
    expect(labelWords('curtainI')).toEqual(['CURTAIN', 'I']);
    expect(labelWords('h11a')).toEqual(['H11A']);
    expect(labelWords('church2')).toEqual(['CHURCH2']);
    expect(wrapLabel(['HAGIA', 'SOPHIA'], [23])).toEqual(['HAGIA SOPHIA']);
    expect(wrapLabel(['JUSTINIAN', 'COLUMN'], [11, 11, 11])).toEqual(['JUSTINIAN', 'COLUMN']);
    expect(wrapLabel(['H11A'], [3, 3, 3])).toEqual(['H11', 'A']);
    expect(wrapLabel(['CURTAIN', 'I'], [5, 5, 5])).toEqual(['CURTA', 'IN', 'I']);
    expect(wrapLabel(['STAND', 'ARCADE'], [4, 4, 4, 4])).toEqual(['STAN', 'D', 'ARCA', 'DE']);
    expect(wrapLabel(['LOW11E'], [3])).toEqual(['LOW']);
    expect(wrapLabel(['A', 'B'], [0, 3])).toEqual(['', 'A B']);
    // In the game's 8 px glyphs: the Great Church's whole name on one line, a 1 x 1 house's in two.
    expect(wrapLabel(labelWords('hagiaSophia'), labelLines(BUILDINGS.hagiaSophia, SQUARES).map((l) => l.fits))).toEqual(['HAGIA SOPHIA']);
    expect(wrapLabel(labelWords('h11a'), labelLines(BUILDINGS.h11a, SQUARES).map((l) => l.fits))).toEqual(['H11', 'A']);
    for (const kind of kinds) {
      const def = BUILDINGS[kind];
      const label = blockLabel(kind, def);
      const roof = label.at?.on === 'roof';
      const { lines, text: laid } = layoutLabel(kind, def, SQUARES);
      if (!roof) expect(lines.length, kind).toBeGreaterThan(0);
      // Every glyph's pixels on the walls (on the roof for a label written there), clear of the
      // outline and the other faces by a blank px, and inside the columns its place keeps to.
      const [c0, c1] = label.at?.cols ?? [0, def.a + def.b];
      const bare = drawBuildingPlaceholder(kind, def);
      const pb = drawBuildingPlaceholder(kind, def, SQUARES);
      let written = 0;
      for (let y = 0; y < pb.h; y++)
        for (let x = 0; x < pb.w; x++) {
          if (pb.get(x, y) === bare.get(x, y)) continue;
          written++;
          const c = blockColumn(def, x);
          const onFace = roof ? y >= c.top + 2 && y <= c.eaves - 2 : y >= c.eaves + 2 && y <= c.foot - 2;
          expect(x >= 2 && x <= pb.w - 3 && x >= 16 * c0 + 1 && x <= 16 * c1 - 2 && onFace, `${kind}: a glyph at (${x}, ${y})`).toBe(true);
        }
      // At least the start of the name (a glyph is 49 px of ink here, its own colour on a face);
      // nothing on a Venetian block whose label is none (a yard wall, a shed) or too small to hold
      // three glyphs of a whole word (a barge).
      const text = laid.join('').replace(/[ .]/g, '');
      if (!label.whole) expect(text.length, kind).toBeGreaterThan(0);
      if (!text) {
        expect(written, kind).toBe(0);
        continue;
      }
      expect(written, kind).toBeGreaterThanOrEqual(49);
      if (!label.whole) expect(label.words.join('').startsWith(text), kind).toBe(true);
    }
  });
});
