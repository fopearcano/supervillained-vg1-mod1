/**
 * Copied from src/systems/world/buildings.ts (`buildingFrame`, `blockFrame`, `isBuildingKind`, `footprintTiles`,
 * `buildingProblems`, as they are at the phase 16 freeze) for the tools (phase 16: no tool imports src/); the catalogue
 * is godot/data/buildings.json (scripts/shared/tables.ts). tests/sharedTables.test.ts checks them against the Godot
 * port's fixtures (godot/tests/fixtures/buildings/), which record the TS's own results, so the copy cannot drift.
 */
import { BUILDINGS, type BuildingDef, type BuildingKind, type BuildingPlacement } from './tables';

export type { BuildingDef, BuildingKind, BuildingPlacement } from './tables';
export { BUILDINGS, CITY_KINDS, VENICE_KINDS } from './tables';

export function isBuildingKind(kind: string): kind is BuildingKind {
  return Object.prototype.hasOwnProperty.call(BUILDINGS, kind);
}

/** The drawing's size and anchor for a footprint and a height (the art contract). */
export function buildingFrame(def: BuildingDef, h: number): { w: number; h: number; anchorX: number; anchorY: number } {
  return { w: (def.a + def.b) * 16, h, anchorX: def.a * 16, anchorY: h };
}

/** The frame of a building as tall as the catalogue says (its labelled block's). */
export function blockFrame(def: BuildingDef): { w: number; h: number; anchorX: number; anchorY: number } {
  return buildingFrame(def, def.height + 8 * (def.a + def.b));
}

/** Every tile a placement covers, row-major. */
export function footprintTiles(p: BuildingPlacement): { i: number; j: number }[] {
  const d = BUILDINGS[p.kind]!;
  const out: { i: number; j: number }[] = [];
  for (let j = p.j; j < p.j + d.b; j++) for (let i = p.i; i < p.i + d.a; i++) out.push({ i, j });
  return out;
}

/**
 * What is wrong with a map's buildings (empty when nothing): each one inside the map, on '%' tiles
 * only (rows[j][i]), a ship or a boat (`water`) on '~' tiles only, no two on the same tile, and,
 * given the stage's environment zone, every kind of that zone (a zone's bank draws only its own).
 */
export function buildingProblems(rows: readonly string[], placements: readonly BuildingPlacement[], zone?: string): string[] {
  const problems: string[] = [];
  const taken = new Map<string, number>();
  placements.forEach((p, n) => {
    if (!isBuildingKind(p.kind)) {
      problems.push(`#${n}: unknown building '${String(p.kind)}'`);
      return;
    }
    const d: BuildingDef = BUILDINGS[p.kind]!;
    if (zone !== undefined && d.zone !== zone) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): a ${d.zone} building on a ${zone} stage`);
    const ground = d.water ? '~' : '%';
    for (const t of footprintTiles(p)) {
      const ch = rows[t.j]?.[t.i];
      if (ch === undefined) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): tile (${t.i}, ${t.j}) is outside the map`);
      else if (ch !== ground) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): tile (${t.i}, ${t.j}) is '${ch}', not '${ground}'`);
      const key = `${t.i},${t.j}`;
      const other = taken.get(key);
      if (other !== undefined) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}) overlaps #${other} on (${t.i}, ${t.j})`);
      else taken.set(key, n);
    }
  });
  return problems;
}
