/**
 * tests/clearNear.test.ts's describe '7.5: the Doge beside Zampanò, wherever the last chest left him (inSightNear)', for
 * godot/tests/unit/test_clear_near.gd (docs/godot-port/phases/13-level-7.md, step C). A Vitest dump (run by
 * scripts/godot/dump/run.mjs as `vitest run --config scripts/godot/vitest.dump.config.ts`, SV_DUMP_OUT naming its
 * output) because it runs where the TS test runs: in Node, on the city's map and the city's tall things as the test
 * builds them (its `cityTallThings`, copied below as the errand dump copies sceneOn), World.prototype.hidesSpot called
 * on that stand-in. The TS test checks properties only (the Doge fits, in sight, near); the Godot test also compares
 * the places themselves, so a change to ch7's DOGE_BESIDE (its order, a value) that keeps the properties shows.
 * Fixtures (area `clear_near`):
 *
 * - `clear_near/doge_beside`: `offsets` (ch7.ts's DOGE_BESIDE, in order); `ends`: every place the test's `ends` holds
 *   (each chest of CITY_SPOTS.chests, every 5 degrees, at 0.45, 0.55, 0.65, 0.75 and 0.9; the ones where Zampanò's body
 *   fits, PLAYER.RADIUS), in its order: `[chest, deg, dist, x, y, px, py, k]`, (x, y) the end, (px, py) where
 *   inSightNear puts the Doge from it, k the index of the offset it took (-1: none fitted, the nearest tile or
 *   clearNear); `quay`: the Marmara quay street's case (Zampanò at (62.5, 5.5)): the place up and to his left, whether
 *   it is blocked and hidden, and inSightNear's place; `last`: the last chest's case from the west (z, inSightNear's
 *   place); `sweep` (Godot-only, past the TS test: every end above takes the first offset, and the quay none, so the
 *   order of the others would go unseen): the city's walkable tile centres, row by row, where the first offset does not
 *   fit, the first SWEEP_EACH of them for each offset taken (1 to 5, and -1 for none): `[x, y, px, py, k]`.
 *
 * Every number through `d` (`_lib.ts`).
 */
import { readFileSync, writeFileSync } from 'node:fs';
import { it } from 'vitest';
import { d, fixture, type Fixture } from './_lib';

it('dumps the Doge beside Zampanò (7.5)', async () => {
  const { PLAYER } = await import('../../../src/config');
  const { DOGE_BESIDE } = await import('../../../src/content/campaign/chapters/ch7');
  const { inSightNear } = await import('../../../src/content/campaign/chapters/helpers');
  const { CITY_BUILDINGS, CITY_SPOTS } = await import('../../../src/content/maps/cityPlan');
  const { STORY_MAPS } = await import('../../../src/content/maps/storyMaps');
  const { SPRITES } = await import('../../../src/core/assets/manifest');
  const { World } = await import('../../../src/core/stage/world');
  const { CAST_BOX, CAST_RADIUS } = await import('../../../src/entities/actor');
  const { gridToScreen } = await import('../../../src/core/math/projection');
  const { parseAsciiMap } = await import('../../../src/systems/world/level');
  const { GameMap } = await import('../../../src/systems/world/map');
  const { Ground, PROP_SPRITE } = await import('../../../src/systems/world/tiles');
  const { BUILDINGS, blockFrame, buildingPieces, footprintTiles } = await import('../../../src/systems/world/buildings');
  type SpriteKey = keyof typeof SPRITES;
  type BuildingKind = keyof typeof BUILDINGS;
  type Pt = { x: number; y: number };

  const def = STORY_MAPS.city;
  const map = new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
  const cityFrames: Record<string, { w: number; h: number }> =
    JSON.parse(readFileSync(new URL('../../../public/environment-ink-vibrant/manifest.json', import.meta.url), 'utf8')).zones.ch07_constantinople.buildings?.frames ?? {};
  const drawing = (kind: BuildingKind) => cityFrames[kind] ?? blockFrame(BUILDINGS[kind]);

  // tests/clearNear.test.ts's cityTallThings, as it is.
  function cityTallThings() {
    const things: Array<{ gx: number; gy: number; depthBias: number; id: number; fadeable: boolean; alive: boolean; screenRect(): { x: number; y: number; w: number; h: number } }> = [];
    const add = (key: SpriteKey, gx: number, gy: number) => {
      const s = SPRITES[key];
      const at = gridToScreen(gx, gy);
      things.push({ gx, gy, depthBias: 0, id: things.length, fadeable: true, alive: true, screenRect: () => ({ x: at.x - s.anchorX, y: at.y - s.anchorY, w: s.w, h: s.h }) });
    };
    for (const p of map.props) if (p.info.tall) add(PROP_SPRITE[p.kind].key as SpriteKey, p.x, p.y);
    const footprints = new Set(CITY_BUILDINGS.flatMap((b) => footprintTiles(b).map((t) => `${t.i},${t.j}`)));
    for (const b of CITY_BUILDINGS) {
      const { w, h } = drawing(b.kind);
      for (const piece of buildingPieces(b.i, b.j, BUILDINGS[b.kind], w, h)) {
        const at = gridToScreen(piece.gx, piece.gy);
        const rect = { x: at.x - piece.anchorX, y: at.y - piece.anchorY, w: piece.x1 - piece.x0, h };
        things.push({ gx: piece.gx, gy: piece.gy, depthBias: 0, id: things.length, fadeable: true, alive: true, screenRect: () => rect });
      }
    }
    for (let j = 0; j < map.height; j++)
      for (let i = 0; i < map.width; i++) {
        if (map.groundAt(i, j) !== Ground.Wall || footprints.has(`${i},${j}`)) continue;
        let near = false;
        for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) if (map.isWalkable(i + a, j + b)) near = true;
        if (near) add('wallBlock', i + 0.5, j + 0.5);
      }
    return things;
  }
  const fakeWorld = { map, entities: cityTallThings(), player: null };
  const hidesSpot = (x: number, y: number) => World.prototype.hidesSpot.call(fakeWorld as unknown as InstanceType<typeof World>, x, y, CAST_BOX);
  const ctx = (gx: number, gy: number) => ({ world: { map, hidesSpot }, player: { gx, gy } }) as unknown as Parameters<typeof inSightNear>[0];
  /** The offset inSightNear took from `z` to give `p` (-1: none, the nearest tile or clearNear's place). */
  const took = (z: Pt, p: Pt) => DOGE_BESIDE.findIndex((o) => Object.is(z.x + o.x, p.x) && Object.is(z.y + o.y, p.y));

  // The test's ends, in its order.
  const ends: unknown[] = [];
  for (const [ci, c] of CITY_SPOTS.chests.entries())
    for (const deg of Array.from({ length: 72 }, (_, k) => k * 5))
      for (const dist of [0.45, 0.55, 0.65, 0.75, 0.9]) {
        const z = { x: c.x + Math.cos((deg * Math.PI) / 180) * dist, y: c.y + Math.sin((deg * Math.PI) / 180) * dist };
        if (map.circleBlocked(z.x, z.y, PLAYER.RADIUS)) continue;
        const p = inSightNear(ctx(z.x, z.y), z, DOGE_BESIDE);
        ends.push([ci, deg, d(dist), d(z.x), d(z.y), d(p.x), d(p.y), took(z, p)]);
      }
  if (ends.length <= 500) throw new Error(`clear_near dump: ${ends.length} ends, more than 500 expected (the TS test)`);

  const qz = { x: 62.5, y: 5.5 };
  const up = { x: 62.5 - 1.2, y: 5.5 - 0.8 };
  const qp = inSightNear(ctx(qz.x, qz.y), qz, DOGE_BESIDE);
  const quay = {
    z: { x: d(qz.x), y: d(qz.y) },
    up: { x: d(up.x), y: d(up.y), blocked: map.circleBlocked(up.x, up.y, CAST_RADIUS), hidden: hidesSpot(up.x, up.y) },
    p: { x: d(qp.x), y: d(qp.y), k: took(qz, qp), blocked: map.circleBlocked(qp.x, qp.y, CAST_RADIUS), hidden: hidesSpot(qp.x, qp.y) },
  };
  const lastChest = CITY_SPOTS.chests[2]!;
  const lz = { x: lastChest.x - 0.65, y: lastChest.y };
  const lp = inSightNear(ctx(lz.x, lz.y), lz, DOGE_BESIDE);
  const last = { z: { x: d(lz.x), y: d(lz.y) }, p: { x: d(lp.x), y: d(lp.y), k: took(lz, lp) } };

  // The sweep: walkable tile centres where the Doge cannot stand at the first offset, the first few for each offset
  // taken instead.
  const SWEEP_EACH = 8;
  const sweep: unknown[] = [];
  const kept = new Map<number, number>();
  const first = DOGE_BESIDE[0]!;
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++) {
      if (!map.isWalkable(i, j)) continue;
      const z = { x: i + 0.5, y: j + 0.5 };
      const f = { x: z.x + first.x, y: z.y + first.y };
      if (!map.circleBlocked(f.x, f.y, CAST_RADIUS) && !hidesSpot(f.x, f.y)) continue;
      const p = inSightNear(ctx(z.x, z.y), z, DOGE_BESIDE);
      const k = took(z, p);
      if ((kept.get(k) ?? 0) >= SWEEP_EACH) continue;
      kept.set(k, (kept.get(k) ?? 0) + 1);
      sweep.push([d(z.x), d(z.y), d(p.x), d(p.y), k]);
    }

  const fixtures: Fixture[] = [
    fixture('clear_near', 'doge_beside', 'src/content/campaign/chapters/helpers.ts', {
      offsets: DOGE_BESIDE.map((o) => ({ x: d(o.x), y: d(o.y) })),
      tallThings: fakeWorld.entities.length,
      ends,
      quay,
      last,
      sweep,
    }),
  ];
  const out = process.env.SV_DUMP_OUT;
  if (!out) throw new Error('clear_near dump: SV_DUMP_OUT names no file (run it with npm run godot:dump)');
  const taken = new Map<number, number>();
  for (const e of ends as Array<unknown[]>) taken.set(e[7] as number, (taken.get(e[7] as number) ?? 0) + 1);
  writeFileSync(out, JSON.stringify({
    fixtures,
    log: [
      `clear_near: ${ends.length} ends, ${fakeWorld.entities.length} tall things, offsets taken ${[...taken.entries()].sort((a, b) => a[0] - b[0]).map(([k, n]) => `${k}:${n}`).join(' ')}`,
      `clear_near: sweep ${sweep.length} places, offsets taken ${[...kept.entries()].sort((a, b) => a[0] - b[0]).map(([k, n]) => `${k}:${n}`).join(' ')}`,
    ],
  }));
});
