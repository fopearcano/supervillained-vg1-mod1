import type { BootArt } from './core/assets/build';

/**
 * The Green Zone test edition (`npm run build:greenzone`, entry src/mainGreenZone.ts): what its
 * boot builds and the public/ files it ships. vite.config.ts (mode greenzone) copies only these
 * files into the build, with the environment manifests cut down to EDITION_ZONES; the boot asks
 * for nothing else, so the edition never requests a file it does not ship.
 *
 * Plain data (and the pure editionBank) with no imports, so vite.config.ts can read it without
 * depending on the game's modules; tests/greenZoneEdition.test.ts checks it against the level
 * data (LEVEL_1) and the sprite manifest, and that every file is in public/.
 */

/**
 * The test edition's line under the title, longest first: the title shows the first that fits the
 * screen (TitleScene: with its letter spacing, else without; the shorter text on a window under
 * 192 px wide: the narrowest the display gives elsewhere is DISPLAY.MIN_WIDTH).
 */
export const EDITION_TAGS: readonly string[] = ['TEST: THE GREEN ZONE', 'TEST: GREEN ZONE'];

/** The walk's cast: Zampanò, the cats, Bagnaskiz, and his band in the ambush (Jack, Watson). */
export const WALK_CHARACTERS: readonly string[] = ['zampano', 'cat', 'bagnaskiz', 'jack', 'watson'];

/** The edition's boot: the walk's cast only, and the story items drawn in code (their strips are not shipped). */
export const EDITION_BOOT: BootArt = { characters: WALK_CHARACTERS, storyStrips: false };

/** The environment art banks (OPTIONS > ART switches between them), as folders of public/. */
export const EDITION_BANKS: readonly string[] = ['environment-ink', 'environment-ink-vibrant'];

/** The environment zones of the walk and of the title's backdrop (the same park), in both banks. */
export const EDITION_ZONES: readonly string[] = ['ch01_greenzone'];

/** What the edition reads of an environment bank's manifest.json (the game's own reader is core/assets/environment.ts). */
export interface BankManifest {
  version: number;
  zones: Record<string, { image: string; terrain?: string; buildings?: { image: string } }>;
  chapterThemes?: Record<string, Record<string, string>>;
  themeFallbacks?: Record<string, string>;
  /** The exit thresholds' delivered drawings (the walk's park gate is one): listed once delivered. */
  landmarks?: { image: string };
}

/**
 * A bank cut down for the edition (vite.config.ts writes it): a manifest listing only
 * EDITION_ZONES, their theme lookups, and the bank's exit-threshold drawings when it has them; the
 * floor designs are the story stages' (the walk draws none). `files`: the bank's files that
 * manifest names, relative to the bank's folder, so the edition ships every one it asks for.
 */
export function editionBank(manifest: BankManifest): { manifest: object; files: string[] } {
  const zones: BankManifest['zones'] = {};
  const files: string[] = [];
  for (const id of EDITION_ZONES) {
    const zone = manifest.zones[id];
    if (!zone) throw new Error(`greenzone edition: no zone ${id}`);
    zones[id] = zone;
    files.push(zone.image);
    if (zone.terrain) files.push(zone.terrain);
    if (zone.buildings) files.push(zone.buildings.image);
  }
  const kept = (lookup: Record<string, string> = {}) => Object.fromEntries(Object.entries(lookup).filter(([, id]) => id in zones));
  const chapterThemes = Object.fromEntries(
    Object.entries(manifest.chapterThemes ?? {})
      .map(([chapter, lookup]) => [chapter, kept(lookup)] as const)
      .filter(([, lookup]) => Object.keys(lookup).length > 0),
  );
  const cut: Record<string, unknown> = { version: manifest.version, chapterThemes, themeFallbacks: kept(manifest.themeFallbacks), zones };
  if (manifest.landmarks) {
    cut.landmarks = manifest.landmarks;
    files.push(manifest.landmarks.image);
  }
  return { manifest: cut, files };
}

/**
 * The other public/ files the edition ships: the page's icons (index.html), the RUN button's
 * icon, and the walk cast's delivered sheets.
 */
export const EDITION_FILES: readonly string[] = [
  'favicon-32.png',
  'favicon-64.png',
  'icon-192.png',
  'apple-touch-icon.png',
  'sprites/runIcon.png',
  'sprites/world-props/treat.png',
  'sprites/world-props/ball.png',
  'sprites/world-props/poop.png',
  'sprites/world-props/coin.png',
  'sprites/zampano.png',
  'sprites/zampano-tired.png',
  'sprites/bagnaskiz.png',
  'sprites/bagnaskiz-tired.png',
  'sprites/jack.png',
  'sprites/jack-tired.png',
  'sprites/watson.png',
  'sprites/watson-tired.png',
  'sprites/supporting-cast/cat.png',
];
