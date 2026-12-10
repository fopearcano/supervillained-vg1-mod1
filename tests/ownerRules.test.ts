import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

/**
 * The owner's rules for the code (BLUEPRINT.md, "The owner's three rules"), checked on every
 * `npm test` so new code keeps them:
 * 1. PixiJS v8 syntax only.
 * 3. Game objects extend PIXI.Container and own their sprites, instead of raw sprites being passed
 *    between functions.
 * (Rule 2, no change of behaviour during a restructure, is what `npm run lock -- check` proves.)
 */

function sources(dir: string): string[] {
  return readdirSync(dir).flatMap((f) => {
    const p = join(dir, f);
    return statSync(p).isDirectory() ? sources(p) : p.endsWith('.ts') ? [p] : [];
  });
}

const FILES = sources('src').map((path) => ({ path, text: readFileSync(path, 'utf8') }));
/** The code without comments (a comment may name an old API to say it is not used). */
const code = (t: string) => t.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/[^\n]*/g, '');

describe('rule 1: PixiJS v8 syntax only', () => {
  const V7 = [
    /\bbeginFill\(/, /\bendFill\(/, /\bdrawRect\(/, /\bdrawCircle\(/, /\bdrawEllipse\(/, /\bdrawRoundedRect\(/,
    /\bdrawPolygon\(/, /\blineStyle\(/, /\bcacheAsBitmap\b/, /\bbuttonMode\b/, /\bBaseTexture\b/, /\bDisplayObject\b/,
    /\bupdateTransform\(/, /\bapp\.view\b/, /\bPIXI\./, /\.interactive\s*=/,
  ];
  it('no v7 call or name', () => {
    const hits = FILES.flatMap(({ path, text }) => V7.filter((re) => re.test(code(text))).map((re) => `${path}: ${re}`));
    expect(hits).toEqual([]);
  });
  it('pixi.js is imported by name only (no PIXI namespace, no @pixi/* packages, no deep imports)', () => {
    const bad = FILES.filter(({ text }) => /import\s+\*\s+as\s+\w+\s+from\s+'pixi\.js'|from\s+'@pixi\/|from\s+'pixi\.js\/lib/.test(text)).map((f) => f.path);
    expect(bad).toEqual([]);
  });
});

describe('rule 3: game objects extend Container', () => {
  /** Stateless paint helpers that draw into the caller's own Graphics (rule 3, point 2). */
  const PAINT_HELPERS = new Set(['frameRect', 'retroBox', 'drawPaperCard', 'drawHighlight', 'drawSword', 'drawShield', 'drawButton', 'paintButton']);

  it('no exported function takes or returns a raw Sprite, Graphics or PixelText (but the paint helpers)', () => {
    const bad: string[] = [];
    for (const { path, text } of FILES) {
      for (const m of code(text).matchAll(/export\s+(?:async\s+)?function\s+(\w+)\s*(?:<[^>]*>)?\s*\(([^)]*)\)\s*(?::\s*([^{]+))?\{/g)) {
        const [, name, params, ret] = m;
        if (PAINT_HELPERS.has(name!)) continue;
        if (/\b(Sprite|Graphics|PixelText)\b/.test(`${params} ${ret ?? ''}`)) bad.push(`${path}: ${name}`);
      }
    }
    expect(bad).toEqual([]);
  });

  it('only scenes and stage hosts hold a root Container instead of being one (rule 3, point 4)', () => {
    // Scenes (SceneManager adds their root), World and MapRenderer (the stage), MiniGame (a
    // controller whose view is the Container) and the overlay scene base.
    const HOSTS = /(Scene|scene)\.ts$|core\/stage\/(world|mapRenderer)\.ts$|story\/minigames\/miniGame\.ts$|ui\/widgets\/overlay\.ts$/;
    const holders = FILES.filter(({ text }) => /readonly root = new Container\(\)/.test(text)).map((f) => f.path);
    expect(holders.filter((p) => !HOSTS.test(p.replaceAll('\\', '/')))).toEqual([]);
  });

  it('no field silences a clash with a Container member (rename it instead)', () => {
    const MEMBERS = 'x|y|position|scale|rotation|angle|pivot|skew|width|height|alpha|tint|visible|renderable|mask|filters|label|name|children|parent|zIndex|uid|cursor|eventMode|hitArea|bounds|anchor|texture';
    const re = new RegExp(`\\b(?:override|declare)\\s+(?:readonly\\s+|public\\s+|protected\\s+|private\\s+)*(?:${MEMBERS})\\s*[?!]?\\s*[:=]`);
    const bad = FILES.filter(({ text }) => re.test(code(text))).map((f) => f.path);
    expect(bad).toEqual([]);
  });
});
