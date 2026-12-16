/**
 * The texture registry's fixtures (godot/src/core/assets/textures.gd, build.gd, environment.gd; the registry tests and
 * the smoke group `textures`): what the TS registers, name by name, computed in the harness's Chromium by
 * scripts/godot/bake/placeholders.ts, which runs the real builds of src/core/assets/build.ts (the same run as
 * `npm run godot:bake`, whose PNG pages and index.json the drawings' places point into).
 *
 * Each case: `name: [file, x, y, w, h, anchorX, anchorY]`, plus `ox, oy, cellW, cellH` for a trimmed frame (a packed
 * cast atlas): the file as its Godot path (`res://art/<public-relative url>` for delivered art,
 * `res://art-baked/placeholders/page_NN.png` for a drawing), the rectangle in it, the default anchor in pixels from the
 * cell's top-left. Cases are sorted by name.
 * - `registry_boot`: what `buildGlobalTextures` registers for the full game (bank current; bank new registers the
 *   same: asserted), minus the characters; `registry_boot_greenzone`: the Green Zone edition's boot (EDITION_BOOT).
 * - `registry_cast_<key in snake_case>`: each CHARACTERS key's names (`ensureCharacters([key])`, or the boot's).
 * - `registry_<bank>_<palette key>`: what `buildLevelTextures(pal)` registers (the level and landmarks pages) for each
 *   distinct palette of the bank (`paletteForChapter` over ch 1..8 and every THEMES key, and the Green Zone's).
 * - `registry_<bank>_buildings_<zone>`: `buildBuildingTextures` of every kind of each zone a map places buildings of:
 *   a delivered frame, or "block" (the labelled block, drawn at run time by the port: placeholders/buildingArt.ts).
 * - `registry_index`: the fixtures' names: `casts` (key: fixture), `palettes` (key: canonical JSON, the banks and
 *   the chapter:theme pairs that give it), `levels` and `buildings` (bank: palette keys, zones).
 */
import { bakePlaceholders } from '../bake/placeholders';
import { fixture, type Fixture } from './_lib';

const SOURCE = 'src/core/assets/build.ts';

/** A camelCase key as a fixture name's part (`zampanoKnight` -> `zampano_knight`). */
function snake(key: string): string {
  return key.replace(/([A-Z])/g, '_$1').toLowerCase();
}

export async function dump(): Promise<Fixture[]> {
  const r = (await bakePlaceholders()).registry;
  const out: Fixture[] = [];
  out.push(fixture('assets', 'registry_boot', SOURCE, r.boot));
  out.push(fixture('assets', 'registry_boot_greenzone', SOURCE, r.bootGreenzone));
  const casts: Record<string, string> = {};
  for (const [key, cases] of Object.entries(r.casts)) {
    const name = `registry_cast_${snake(key)}`;
    if (Object.values(casts).includes(name)) throw new Error(`assets: two characters make ${name}`);
    casts[key] = name;
    out.push(fixture('assets', name, SOURCE, cases));
  }
  const levels: Record<string, string[]> = {};
  for (const l of r.levels) {
    (levels[l.bank] ??= []).push(l.key);
    out.push(fixture('assets', `registry_${l.bank}_${l.key}`, SOURCE, l.entries));
  }
  const buildings: Record<string, string[]> = {};
  for (const b of r.buildings) {
    (buildings[b.bank] ??= []).push(b.zone);
    out.push(fixture('assets', `registry_${b.bank}_buildings_${b.zone}`, SOURCE, b.entries));
  }
  const palettes = Object.fromEntries(
    r.palettes.map((p) => [p.key, { palette: p.palette, banks: [...new Set(p.uses.map((u) => u.split(' ')[0]!))], uses: p.uses }]),
  );
  out.push(fixture('assets', 'registry_index', SOURCE, { casts, palettes, levels, buildings }));
  return out;
}
