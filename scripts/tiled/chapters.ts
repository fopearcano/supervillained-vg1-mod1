/**
 * Which levels and scenes put a map on stage, read from the Godot game's chapter scripts
 * (godot/src/content/campaign/chapters/chN.gd, level N): every `S.stage("key")` or `ctx.set_stage("key")` call and
 * every `"stage": "key"` entry naming a map, with the sub-level ('N.M') whose script holds it; and each level's last
 * sub-level. Since phase 16 the tools read the Godot chapters, not the TypeScript ones (src/, frozen): this gives what
 * scripts/tiled/source.ts read from src/content/campaign/chapters/chN.ts with oxc (the same calls, the same sub-levels).
 *
 * A sub-level is `CampaignTypes.SubLevelDef.new("N.M", title, happens, source, ChN.script_N_M, ...)`: its script is
 * the function its fifth argument names, and a call inside that function's body (its lambdas included) is the
 * sub-level's; a call anywhere else in the file (a helper function, a static var's errand) counts for the level only,
 * as a call outside the sub-level's object did in the TS. Comments are skipped, and so are calls written inside a
 * string. Pure but for reading the files.
 */
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

/** The chapter scripts, relative to the root. */
export const CHAPTERS_DIR = 'godot/src/content/campaign/chapters';

export interface Usage {
  chapters: Set<number>;
  scenes: Set<string>;
}

/** A GDScript text with its comments blanked (offsets and line breaks kept) and, for each offset, whether it is code. */
interface Scanned {
  text: string;
  code: Uint8Array;
}

/**
 * Blanks GDScript comments (`#` to the end of the line, outside strings) and marks which characters are code (not
 * inside a string literal: "...", '...', """...""", '''...''', with the r, & and ^ prefixes).
 */
function scan(src: string): Scanned {
  const out = src.split('');
  const code = new Uint8Array(src.length);
  let k = 0;
  while (k < src.length) {
    const ch = src[k]!;
    if (ch === '#') {
      while (k < src.length && src[k] !== '\n') out[k++] = ' ';
      continue;
    }
    if (ch === '"' || ch === "'") {
      const raw = k > 0 && src[k - 1] === 'r' && !/\w/.test(src[k - 2] ?? '');
      const triple = src.startsWith(ch.repeat(3), k);
      const close = triple ? ch.repeat(3) : ch;
      k += close.length;
      while (k < src.length && !src.startsWith(close, k)) {
        if (src[k] === '\\' && !raw) k++;
        k++;
      }
      k += close.length;
      continue;
    }
    code[k] = 1;
    k++;
  }
  return { text: out.join(''), code };
}

/** The string literal starting at `at` ('"' or "'"), its value (simple escapes), or undefined. */
function stringAt(text: string, at: number): { value: string; end: number } | undefined {
  const q = text[at];
  if (q !== '"' && q !== "'") return undefined;
  let value = '';
  let k = at + 1;
  while (k < text.length && text[k] !== q) {
    if (text[k] === '\n') return undefined;
    if (text[k] === '\\') k++;
    value += text[k] ?? '';
    k++;
  }
  return k < text.length ? { value, end: k + 1 } : undefined;
}

/** A call's top-level arguments (the text between its parentheses split at the commas outside brackets and strings). */
function callArgs(s: Scanned, open: number): string[] {
  const args: string[] = [];
  let depth = 0;
  let from = open + 1;
  for (let k = open; k < s.text.length; k++) {
    if (!s.code[k]) continue;
    const ch = s.text[k]!;
    if (ch === '(' || ch === '[' || ch === '{') depth++;
    else if (ch === ')' || ch === ']' || ch === '}') {
      depth--;
      if (depth === 0) {
        args.push(s.text.slice(from, k).trim());
        return args;
      }
    } else if (ch === ',' && depth === 1) {
      args.push(s.text.slice(from, k).trim());
      from = k + 1;
    }
  }
  return args;
}

/** One chapter file read: its sub-levels (id -> script function), and each top-level function's extent. */
interface Chapter {
  number: number;
  scanned: Scanned;
  /** Script function name -> sub-level id. */
  scripts: Map<string, string>;
  /** Every sub-level id, in the file's order. */
  ids: string[];
  /** Top-level functions: name and the offsets of their text (the `func` line to the next top-level line). */
  functions: { name: string; start: number; end: number }[];
}

function readChapter(file: string, number: number): Chapter {
  const s = scan(readFileSync(file, 'utf8'));
  const scripts = new Map<string, string>();
  const ids: string[] = [];
  for (const m of s.text.matchAll(/\bSubLevelDef\.new\(/g)) {
    const open = m.index + m[0].length - 1;
    if (!s.code[m.index]) continue;
    const args = callArgs(s, open);
    const id = stringAt(args[0] ?? '', 0);
    if (!id || !/^\d+\.\d+$/.test(id.value)) continue;
    ids.push(id.value);
    const fn = /^(?:[A-Za-z_]\w*\.)*([A-Za-z_]\w*)$/.exec(args[4] ?? '');
    if (fn) scripts.set(fn[1]!, id.value);
  }
  // Top-level lines: a code character at the start of a line (not inside a string), not blank.
  const functions: Chapter['functions'] = [];
  const lineStarts: number[] = [];
  for (let k = 0; k < s.text.length; k = s.text.indexOf('\n', k) + 1 || s.text.length) {
    const end = s.text.indexOf('\n', k);
    const line = s.text.slice(k, end < 0 ? undefined : end);
    if (s.code[k] && line.trim() && !/^\s/.test(line)) lineStarts.push(k);
    if (end < 0) break;
  }
  lineStarts.forEach((start, n) => {
    const m = /^(?:static\s+)?func\s+([A-Za-z_]\w*)/.exec(s.text.slice(start, start + 200));
    if (m) functions.push({ name: m[1]!, start, end: lineStarts[n + 1] ?? s.text.length });
  });
  return { number, scanned: s, scripts, ids, functions };
}

function chapters(root: string): Chapter[] {
  const dir = join(root, CHAPTERS_DIR);
  const out: Chapter[] = [];
  for (const name of readdirSync(dir).sort()) {
    const m = /^ch(\d+)\.gd$/.exec(name);
    if (m) out.push(readChapter(join(dir, name), Number(m[1])));
  }
  return out;
}

/**
 * Reads godot/src/content/campaign/chapters/chN.gd (level N): every stage("key") or set_stage("key") call and every
 * `"stage": "key"` entry naming a map, with the sub-level ('N.M') whose script holds it.
 */
export function mapUsage(root: string, mapKeys: ReadonlySet<string>): Map<string, Usage> {
  const out = new Map<string, Usage>();
  for (const ch of chapters(root)) {
    const { text, code } = ch.scanned;
    const record = (key: string, at: number) => {
      if (!mapKeys.has(key)) return;
      const u = out.get(key) ?? { chapters: new Set<number>(), scenes: new Set<string>() };
      u.chapters.add(ch.number);
      const fn = ch.functions.find((f) => at >= f.start && at < f.end);
      const scene = fn && ch.scripts.get(fn.name);
      if (scene) u.scenes.add(scene);
      out.set(key, u);
    };
    for (const m of text.matchAll(/(?<![\w])(?:stage|set_stage)\(\s*/g)) {
      if (!code[m.index]) continue;
      const lit = stringAt(text, m.index + m[0].length);
      if (lit) record(lit.value, m.index);
    }
    for (const m of text.matchAll(/(["'])stage\1\s*:\s*/g)) {
      // The key's opening quote starts a string (what comes before it is code), not text inside another string.
      if (m.index > 0 && !code[m.index - 1]) continue;
      const lit = stringAt(text, m.index + m[0].length);
      if (lit) record(lit.value, m.index);
    }
  }
  return out;
}

/** Sorts sub-level ids as numbers (7.10 after 7.9). */
export function sceneCompare(a: string, b: string): number {
  const [a1, a2] = a.split('.').map(Number);
  const [b1, b2] = b.split('.').map(Number);
  return a1! - b1! || a2! - b2!;
}

/** Each level's last sub-level ('N.M' with the highest M in chN.gd), for the playtest's --to. */
export function lastScenes(root: string): Map<number, string> {
  const out = new Map<number, string>();
  for (const ch of chapters(root)) {
    for (const id of ch.ids) {
      if (!id.startsWith(`${ch.number}.`)) continue;
      const best = out.get(ch.number);
      if (!best || sceneCompare(id, best) > 0) out.set(ch.number, id);
    }
  }
  return out;
}
