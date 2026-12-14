import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { describe, expect, it } from 'vitest';
import { LEVEL_1 } from '../src/content/levels/level1';
import { computeViewport } from '../src/core/app/display';
import { BAND_STRIP_KEYS, CHARACTERS, RUN_ICON, SPRITES, STORY_ITEM_KEYS, type CharacterDef, type SpriteDef } from '../src/core/assets/manifest';
import { EDITION_BANKS, EDITION_BOOT, EDITION_FILES, EDITION_TAGS, EDITION_ZONES, WALK_CHARACTERS, editionBank, type BankManifest } from '../src/greenZoneEdition';
import { fitLine } from '../src/ui/text/format';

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
      /^src\/core\/audio\/(storyMusic|bandSounds|beatSounds)\.ts$/,
      /^src\/systems\/story\/(funkLoop|beatScore)\.ts$/,
      /^src\/ui\/screens\/(glossaryScene|glossaryEntries|couchScene)\.ts$/,
      /^src\/main\.ts$/,
    ];
    expect(modules.filter((m) => STORY.some((re) => re.test(m)))).toEqual([]);
    // The same walk from the full game's entry does find the story (the check can see it).
    const full = reachable('src/main.ts');
    expect(full.modules.filter((m) => STORY.some((re) => re.test(m))).length).toBeGreaterThan(50);
    // Every level track in assets/music (levels 2 to 8) is the full game's.
    const levelTracks = readdirSync('assets/music').filter((f) => f.startsWith('Level-'));
    expect(levelTracks).toHaveLength(7);
    for (const f of levelTracks) expect(full.assets).toContain(`assets/music/${f}`);
  });

  it('imports only the title and walk music, never a story track', () => {
    const music = assets.filter((a) => a.startsWith('assets/music/')).sort();
    expect(music).toEqual(['assets/music/greenzone-music.mp3', 'assets/music/intro-music.mp3']);
  });

  it("builds the walk's cast at boot: Zampanò, the cats, Bagnaskiz and his band", () => {
    const band = LEVEL_1.events.ambush?.band ?? [];
    expect(new Set(WALK_CHARACTERS)).toEqual(new Set(['zampano', 'cat', 'bagnaskiz', ...band]));
  });

  it("ships exactly the walk cast, pickups and RUN icon among the sprites, and every file exists", () => {
    const sheets = WALK_CHARACTERS.flatMap((key) => {
      const def = (CHARACTERS as Record<string, CharacterDef>)[key]!;
      expect(def, key).toBeDefined();
      return [def.sheet, ...Object.values(def.animSheets ?? {})].filter((p): p is string => !!p);
    });
    const sprites = EDITION_FILES.filter((f) => f.startsWith('sprites/'));
    const pickups = [SPRITES.treat.file, SPRITES.ball.file, SPRITES.poop.file, SPRITES.coin.file];
    expect(new Set(sprites)).toEqual(new Set([RUN_ICON, ...sheets, ...pickups]));
    for (const file of EDITION_FILES) expect(existsSync(`public/${file}`), file).toBe(true);
  });

  it('requests no sprite strip it does not ship: each one with a file is a story item (drawn in code there) or shipped', () => {
    // The boot loads a delivered strip for every sprite with a `file` (core/assets/build.ts) but
    // the story items' in the edition (BootArt.storyStrips false); a missing file would fall back
    // to the procedural art without a word, so it must be in EDITION_FILES. The band's delivered
    // strips are the story's too (BAND_STRIP_KEYS: not loaded without storyStrips).
    expect(EDITION_BOOT.storyStrips).toBe(false);
    const story = new Set<string>([...STORY_ITEM_KEYS, ...BAND_STRIP_KEYS]);
    const withFile = (Object.values(SPRITES) as SpriteDef[]).filter((d) => d.file);
    expect(withFile.length).toBeGreaterThan(0);
    const unshipped = withFile.filter((d) => !story.has(d.key) && !EDITION_FILES.includes(d.file!)).map((d) => `${d.key}: ${d.file}`);
    expect(unshipped).toEqual([]);
    // And the edition's boot builds only the walk's cast (no other character sheet is asked for).
    expect(EDITION_BOOT.characters).toBe(WALK_CHARACTERS);
  });

  it('fits its tag under the title on every screen width the display gives (2 px to spare each side)', () => {
    // Press Start 2P at 8 px (core/render/text/pixelFont.ts), the tag's letter spacing 1 (TitleScene).
    // Every window 271 px wide and up (portrait, or landscape 360 px high and up): windows 271 px
    // and up now give DISPLAY.MIN_WIDTH at the least (core/app/display.ts); a window under 192 px
    // still gives less, down to the 135 px the short tag is checked at below.
    const widths = new Set<number>();
    for (let css = 271; css <= 1400; css++) {
      for (const dpr of [1, 1.5, 2, 2.625, 3]) for (const h of [css * 2, 360, 640]) widths.add(computeViewport(css, h, dpr).width);
    }
    const narrowest = Math.min(...widths);
    expect(narrowest).toBe(192);
    for (const w of widths) {
      const fit = fitLine(EDITION_TAGS, w - 4, 8, 1);
      expect(fit.text.length * (8 + fit.letterSpacing) - fit.letterSpacing, `width ${w}: ${fit.text}`).toBeLessThanOrEqual(w - 4);
    }
    // The whole tag, with its spacing, on the usual phones (216 px and up); the short one under 170 px.
    expect(fitLine(EDITION_TAGS, 216 - 4, 8, 1)).toEqual({ text: 'TEST: THE GREEN ZONE', letterSpacing: 1 });
    expect(fitLine(EDITION_TAGS, 170 - 4, 8, 1)).toEqual({ text: 'TEST: THE GREEN ZONE', letterSpacing: 0 });
    expect(fitLine(EDITION_TAGS, 160 - 4, 8, 1)).toEqual({ text: 'TEST: GREEN ZONE', letterSpacing: 1 });
    expect(fitLine(EDITION_TAGS, 135 - 4, 8, 1)).toEqual({ text: 'TEST: GREEN ZONE', letterSpacing: 0 });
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

  it('cuts each bank down to its zones and ships every file that cut manifest names (the thresholds\' drawings too)', () => {
    for (const bank of EDITION_BANKS) {
      const full = JSON.parse(readFileSync(`public/${bank}/manifest.json`, 'utf8')) as BankManifest & { floorDesigns?: unknown };
      const { manifest, files } = editionBank(full);
      const cut = manifest as BankManifest & { floorDesigns?: unknown };
      expect(Object.keys(cut.zones), bank).toEqual([...EDITION_ZONES]);
      expect(cut.floorDesigns, bank).toBeUndefined();
      for (const lookup of Object.values(cut.chapterThemes ?? {})) for (const id of Object.values(lookup)) expect(EDITION_ZONES, bank).toContain(id);
      // The park gate of the walk is an exit threshold: its delivered drawing, once the bank has one, goes with it.
      expect(cut.landmarks, bank).toEqual(full.landmarks);
      if (full.landmarks) expect(files, bank).toContain(full.landmarks.image);
      for (const file of files) expect(existsSync(`public/${bank}/${file}`), `${bank}/${file}`).toBe(true);
    }
    // A bank with delivered thresholds: the edition lists them and ships their atlas.
    const zone = { image: 'z.png', terrain: 'z-terrain.png' };
    const withLandmarks = editionBank({ version: 1, zones: { ch01_greenzone: zone, other: { image: 'o.png' } }, landmarks: { image: 'landmarks.png' } });
    expect(withLandmarks.files).toEqual(['z.png', 'z-terrain.png', 'landmarks.png']);
    expect(Object.keys(withLandmarks.manifest)).toEqual(['version', 'chapterThemes', 'themeFallbacks', 'zones', 'landmarks']);
  });
});
