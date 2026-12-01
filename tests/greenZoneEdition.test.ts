import { existsSync, readFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { describe, expect, it } from 'vitest';
import { LEVEL_1 } from '../src/content/levels/level1';
import { CHARACTERS, RUN_ICON, type CharacterDef } from '../src/core/assets/manifest';
import { EDITION_BANKS, EDITION_FILES, EDITION_ZONES, WALK_CHARACTERS } from '../src/greenZoneEdition';

/**
 * The Green Zone test edition (src/mainGreenZone.ts, `npm run build:greenzone`) keeps the story
 * out: its entry never reaches a story module or a story track, and its data (src/greenZoneEdition.ts,
 * plain data read by vite.config.ts) agrees with the walk's level data and the sprite manifest.
 */

/** Every module and asset the entry imports, transitively (type-only imports left out: they are erased). */
function reachable(entry: string): { modules: string[]; assets: string[] } {
  const modules = new Set<string>();
  const assets = new Set<string>();
  const IMPORT = /(?:^|\n)\s*(?:import|export)\s+(?!type\b)(?:[^'";]*?\s+from\s+)?['"]([^'"]+)['"]/g;
  const visit = (file: string) => {
    if (modules.has(file)) return;
    modules.add(file);
    for (const [, spec] of readFileSync(file, 'utf8').matchAll(IMPORT)) {
      if (!spec!.startsWith('.')) continue;
      const path = resolve(dirname(file), spec!.replace(/\?.*$/, ''));
      if (!/\.\w+$/.test(path) || path.endsWith('.ts')) {
        const ts = [path, `${path}.ts`, join(path, 'index.ts')].find((p) => p.endsWith('.ts') && existsSync(p));
        if (!ts) throw new Error(`${file}: cannot resolve ${spec}`);
        visit(ts);
      } else assets.add(relative('.', path).replaceAll('\\', '/'));
    }
  };
  visit(resolve(entry));
  return { modules: [...modules].map((m) => relative('.', m).replaceAll('\\', '/')), assets: [...assets] };
}

describe('the Green Zone test edition', () => {
  const { modules, assets } = reachable('src/mainGreenZone.ts');

  it('reaches the walk and none of the story', () => {
    expect(modules).toContain('src/core/flow/greenZoneFlow.ts');
    expect(modules).toContain('src/core/flow/greenZone/greenZoneScene.ts');
    const STORY = [
      /^src\/story\//,
      /^src\/content\/campaign\//,
      /^src\/content\/maps\//,
      /^src\/systems\/campaign\//,
      /^src\/ui\/story\//,
      /^src\/ui\/minigames\//,
      /^src\/ui\/screens\/story\//,
      /^src\/core\/flow\/(flow|storyFlow)\.ts$/,
      /^src\/core\/state\/campaignSave\.ts$/,
      /^src\/core\/audio\/storyMusic\.ts$/,
      /^src\/ui\/screens\/(glossaryScene|glossaryEntries|couchScene)\.ts$/,
      /^src\/main\.ts$/,
    ];
    expect(modules.filter((m) => STORY.some((re) => re.test(m)))).toEqual([]);
    // The same walk from the full game's entry does find the story (the check can see it).
    const full = reachable('src/main.ts');
    expect(full.modules.filter((m) => STORY.some((re) => re.test(m))).length).toBeGreaterThan(50);
    expect(full.assets).toContain('assets/music/Level-2_SLY-Disco-Weapon.mp3');
  });

  it('imports only the title and walk music, never a story track', () => {
    const music = assets.filter((a) => a.startsWith('assets/music/')).sort();
    expect(music).toEqual(['assets/music/greenzone-music.mp3', 'assets/music/intro-music.mp3']);
  });

  it("builds the walk's cast at boot: Zampanò, the cats, Bagnaskiz and his band", () => {
    const band = LEVEL_1.events.ambush?.band ?? [];
    expect(new Set(WALK_CHARACTERS)).toEqual(new Set(['zampano', 'cat', 'bagnaskiz', ...band]));
  });

  it("ships exactly the walk cast's sheets and the RUN icon among the sprites, and every file exists", () => {
    const sheets = WALK_CHARACTERS.flatMap((key) => {
      const def = (CHARACTERS as Record<string, CharacterDef>)[key]!;
      expect(def, key).toBeDefined();
      return [def.sheet, ...Object.values(def.animSheets ?? {})].filter((p): p is string => !!p);
    });
    const sprites = EDITION_FILES.filter((f) => f.startsWith('sprites/'));
    expect(new Set(sprites)).toEqual(new Set([RUN_ICON, ...sheets]));
    for (const file of EDITION_FILES) expect(existsSync(`public/${file}`), file).toBe(true);
  });

  it("draws the walk (and the title's backdrop) from the zones it ships, in both art banks", () => {
    expect(EDITION_ZONES).toEqual([LEVEL_1.palette.environment]);
    for (const bank of EDITION_BANKS) {
      const manifest = JSON.parse(readFileSync(`public/${bank}/manifest.json`, 'utf8')) as { zones: Record<string, { image: string }> };
      for (const id of EDITION_ZONES) {
        expect(manifest.zones[id], `${bank}/${id}`).toBeDefined();
        expect(existsSync(`public/${bank}/${manifest.zones[id]!.image}`), `${bank}/${id}`).toBe(true);
      }
    }
  });
});
