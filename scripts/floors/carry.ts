/**
 * Carries a floor design (the authored floor art of a map, `floorDesigns` in the art manifests)
 * over to a new version of its map: a map made bigger (rows added at the bottom, columns at the
 * right: every old tile keeps its place) or with some tiles changed. Pure (tests/floorCarry.test.ts).
 *
 * The delivered designs follow one rule (checked on all of them): each tile has a material, its
 * frame is `floorArt_<material>_<phase>_<edges>`, the phase is the tile's parity
 * (`i % 2 + 2 * (j % 2)`) and the edges are the sides where the neighbour has another material,
 * none, or is outside the map (1 = (i, j-1), 2 = (i+1, j), 4 = (i, j+1), 8 = (i-1, j)). So:
 * - a tile whose ground did not change keeps its material (or its lack of one): unchanged maps come
 *   out byte for byte;
 * - a tile whose ground changed, or a new one, on a ground that shows floor art, gets the material
 *   the design uses most on that ground (the game's default for it if the design has none);
 * - every tile then gets the frame its edges call for. The atlases hold only the frames the
 *   delivered designs needed: when that one is missing, the same edges in another phase, else the
 *   most edges of it the material has (fewer edge lines, never a line that is not there).
 */
import { Ground } from '../../src/systems/world/tiles';

/** The grounds that show floor art in the game (core/assets/environment.ts, `floorFrameForGround`). */
export const ART_GROUNDS: ReadonlySet<number> = new Set<number>([
  Ground.Grass,
  Ground.Path,
  Ground.Floor,
  Ground.Stone,
  Ground.Sand,
  Ground.Snow,
  Ground.Dock,
  Ground.Carpet,
]);

/** A ground's material where a design has none on it (the most used on it over all designs). */
export const DEFAULT_MATERIAL: Readonly<Partial<Record<number, string>>> = {
  [Ground.Grass]: 'meadow',
  [Ground.Path]: 'gravel',
  [Ground.Floor]: 'planks',
  [Ground.Stone]: 'cobble',
  [Ground.Sand]: 'sand',
  [Ground.Snow]: 'snow',
  [Ground.Dock]: 'planks',
  [Ground.Carpet]: 'rug',
};

export const FLOOR_NAME = /^floorArt_([a-z][A-Za-z0-9]*)_(\d+)_(\d+)$/;

export interface GroundGrid {
  readonly width: number;
  readonly height: number;
  /** Row-major, index = j * width + i. */
  readonly ground: ArrayLike<number>;
}

export interface CarryResult {
  /** The new design's tiles, by index in numeric order. */
  tiles: Record<string, string>;
  /** Tiles given a material they did not have (new or changed ground). */
  added: number;
  /** Old tiles whose material went (their ground changed). */
  dropped: number;
  /** Frames drawn with fewer edges than the rule asks (the atlas lacks that frame). */
  approximated: number;
}

const bits = (n: number): number => (n & 1) + ((n >> 1) & 1) + ((n >> 2) & 1) + ((n >> 3) & 1);

/** The frame for a material, phase and edges, among `frames` (see the module's comment). */
export function floorFrame(material: string, phase: number, edges: number, frames: ReadonlySet<string>): { name: string; exact: boolean } | null {
  const name = (p: number, e: number) => `floorArt_${material}_${p}_${e}`;
  if (frames.has(name(phase, edges))) return { name: name(phase, edges), exact: true };
  for (let p = 0; p < 4; p++) if (frames.has(name(p, edges))) return { name: name(p, edges), exact: true };
  // The most edges of the asked ones (a subset), the tile's own phase first.
  let best: string | null = null;
  let bestScore = -1;
  for (let e = 0; e < 16; e++) {
    if ((e & edges) !== e) continue;
    for (let p = 0; p < 4; p++) {
      if (!frames.has(name(p, e))) continue;
      const score = bits(e) * 10 + (p === phase ? 1 : 0);
      if (score > bestScore) [best, bestScore] = [name(p, e), score];
    }
  }
  return best ? { name: best, exact: false } : null;
}

/**
 * The design of `before`'s map carried over to `after` (the same map, bigger or changed; its old
 * tiles at the same i, j). `frames`: the names of the zone's frames.
 */
export function carryFloorDesign(before: GroundGrid, after: GroundGrid, tiles: Readonly<Record<string, string>>, frames: ReadonlySet<string>): CarryResult {
  const W = after.width;
  const H = after.height;
  const n = W * H;
  const material: (string | undefined)[] = new Array(n).fill(undefined);
  const oldFrame: (string | undefined)[] = new Array(n).fill(undefined);
  const needs: number[] = [];
  let dropped = 0;

  // What the design puts on each ground (where the ground is as it was).
  const counts = new Map<number, Map<string, number>>();
  for (const [index, frame] of Object.entries(tiles)) {
    const m = FLOOR_NAME.exec(frame);
    if (!m) continue;
    const g = before.ground[Number(index)]!;
    let c = counts.get(g);
    if (!c) counts.set(g, (c = new Map()));
    c.set(m[1]!, (c.get(m[1]!) ?? 0) + 1);
  }
  const usual = (g: number): string | undefined => {
    const c = counts.get(g);
    if (c?.size) return [...c.entries()].sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1))[0]![0];
    return DEFAULT_MATERIAL[g];
  };

  for (let j = 0; j < H; j++) {
    for (let i = 0; i < W; i++) {
      const k = j * W + i;
      const g = after.ground[k]!;
      if (i < before.width && j < before.height) {
        const ko = j * before.width + i;
        const frame = tiles[String(ko)];
        if (before.ground[ko] === g) {
          if (frame) {
            material[k] = FLOOR_NAME.exec(frame)?.[1];
            oldFrame[k] = frame;
          }
          continue;
        }
        if (frame) dropped++;
      }
      if (ART_GROUNDS.has(g)) needs.push(k);
    }
  }
  let added = 0;
  for (const k of needs) {
    const m = usual(after.ground[k]!);
    if (m && frames.has(`floorArt_${m}_0_0`)) {
      material[k] = m;
      added++;
    }
  }

  const matAt = (i: number, j: number) => (i < 0 || j < 0 || i >= W || j >= H ? undefined : material[j * W + i]);
  const out: Record<string, string> = {};
  let approximated = 0;
  for (let k = 0; k < n; k++) {
    const m = material[k];
    if (!m) continue;
    const i = k % W;
    const j = (k - i) / W;
    const edges = (matAt(i, j - 1) !== m ? 1 : 0) | (matAt(i + 1, j) !== m ? 2 : 0) | (matAt(i, j + 1) !== m ? 4 : 0) | (matAt(i - 1, j) !== m ? 8 : 0);
    const old = oldFrame[k];
    if (old && Number(FLOOR_NAME.exec(old)?.[3]) === edges) {
      out[String(k)] = old;
      continue;
    }
    const f = floorFrame(m, (i % 2) + 2 * (j % 2), edges, frames);
    if (!f) continue;
    if (!f.exact) approximated++;
    out[String(k)] = f.name;
  }
  return { tiles: out, added, dropped, approximated };
}
