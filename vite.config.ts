import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import type { Plugin } from 'vite';
import { defineConfig } from 'vitest/config';
import { EDITION_BANKS, EDITION_FILES, EDITION_ZONES } from './src/greenZoneEdition.js';

const ROOT = dirname(fileURLToPath(import.meta.url));

/**
 * The Green Zone test edition (`--mode greenzone`: npm run build:greenzone, dev:greenzone,
 * smoke:greenzone, android:apk:greenzone, android:release:greenzone): index.html loads src/mainGreenZone.ts instead of src/main.ts, and the
 * public dir is a cut-down copy of public/ (EDITION_PUBLIC_DIR, brought up to date at every start) holding
 * only what the title and the walk use (src/greenZoneEdition.ts). The full game's build is untouched.
 */
const EDITION_MODE = 'greenzone';
const EDITION_PUBLIC_DIR = '.greenzone-public';

/**
 * index.html for the edition: its entry, its page title, and a marker of the edition
 * (`<meta name="sv-edition">`) that android/app/build.gradle checks against -PsvEdition, so an APK
 * never ships the other edition's web build.
 */
function greenZoneEntry(): Plugin {
  const full = '/src/main.ts';
  return {
    name: 'supervillained:greenzone-entry',
    transformIndexHtml: {
      order: 'pre',
      handler(html) {
        if (!html.includes(`src="${full}"`)) throw new Error(`greenzone edition: index.html no longer loads ${full}`);
        return html
          .replace('<head>', `<head>\n    <meta name="sv-edition" content="${EDITION_MODE}" />`)
          .replace(`src="${full}"`, 'src="/src/mainGreenZone.ts"')
          .replace(/<title>[^<]*<\/title>/, '<title>SUPERVILLAINED: GREEN ZONE TEST</title>');
      },
    },
  };
}

/**
 * Writes the edition's public dir: the files EDITION_FILES names, and each environment
 * bank cut down to EDITION_ZONES (their atlases, and a manifest that lists only them, so the game
 * never asks for another). A file the list names but public/ lacks stops the build.
 * The folder is brought up to date in place: only a file that differs is written and only one no
 * longer wanted is removed, so a server already serving it (dev:greenzone while build:greenzone
 * runs) never sees its files disappear.
 */
function greenZonePublicDir(): string {
  const from = join(ROOT, 'public');
  const out = join(ROOT, EDITION_PUBLIC_DIR);
  /** What the folder must hold: path → contents. */
  const want = new Map<string, Buffer>();
  const copy = (path: string) => {
    const src = join(from, path);
    if (!existsSync(src)) throw new Error(`greenzone edition: public/${path} is missing`);
    want.set(path, readFileSync(src));
  };
  for (const path of EDITION_FILES) copy(path);
  for (const bank of EDITION_BANKS) {
    const manifest = JSON.parse(readFileSync(join(from, bank, 'manifest.json'), 'utf8')) as {
      version: number;
      zones: Record<string, { image: string; terrain?: string }>;
      chapterThemes?: Record<string, Record<string, string>>;
      themeFallbacks?: Record<string, string>;
    };
    const zones = Object.fromEntries(
      EDITION_ZONES.map((id) => {
        const zone = manifest.zones[id];
        if (!zone) throw new Error(`greenzone edition: ${bank} has no zone ${id}`);
        return [id, zone];
      }),
    );
    // Theme lookups only to the zones kept; the floor designs are the story stages' (the walk draws none).
    const kept = (lookup: Record<string, string> = {}) => Object.fromEntries(Object.entries(lookup).filter(([, id]) => id in zones));
    const chapterThemes = Object.fromEntries(
      Object.entries(manifest.chapterThemes ?? {})
        .map(([chapter, lookup]) => [chapter, kept(lookup)] as const)
        .filter(([, lookup]) => Object.keys(lookup).length > 0),
    );
    want.set(
      `${bank}/manifest.json`,
      Buffer.from(JSON.stringify({ version: manifest.version, chapterThemes, themeFallbacks: kept(manifest.themeFallbacks), zones })),
    );
    for (const zone of Object.values(zones)) {
      copy(`${bank}/${zone.image}`);
      if (zone.terrain) copy(`${bank}/${zone.terrain}`);
    }
  }
  for (const [path, data] of want) {
    const dest = join(out, path);
    if (existsSync(dest) && readFileSync(dest).equals(data)) continue;
    mkdirSync(dirname(dest), { recursive: true });
    writeFileSync(dest, data);
  }
  for (const path of readdirSync(out, { recursive: true, encoding: 'utf8' })) {
    const file = join(out, path);
    if (statSync(file).isFile() && !want.has(path.replaceAll('\\', '/'))) rmSync(file);
  }
  return out;
}

export default defineConfig(({ mode }) => {
  const edition = mode === EDITION_MODE;
  return {
    // Relative base so the same build works from a web server and inside Capacitor.
    base: './',
    ...(edition ? { publicDir: greenZonePublicDir(), plugins: [greenZoneEntry()] } : {}),
    // Claude Code workflows put temporary git worktrees (full copies, index.html included) under
    // .claude/: changes there must not reload a running game or check. Nor does the Green Zone
    // edition's public dir, brought up to date by every `--mode greenzone` start.
    server: { host: true, watch: { ignored: ['**/.claude/**', `**/${EDITION_PUBLIC_DIR}/**`] } },
    preview: { host: true },
    build: {
      target: 'es2020',
      assetsInlineLimit: 0,
      chunkSizeWarningLimit: 1200,
    },
    test: {
      include: ['tests/**/*.test.ts'],
      environment: 'node',
    },
  };
});
