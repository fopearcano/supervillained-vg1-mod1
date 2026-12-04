/**
 * Where each map lives in the game's source, read with Vite's TypeScript parser (oxc, the parser the
 * build already uses): the object that holds a map's `rows`, so the importer can replace exactly that
 * array; and which levels and scenes put a map on stage (the chapter scripts' stage('key') and
 * ctx.setStage('key') calls).
 */
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { parseSync } from 'vite';

/** Where a map's rows are written: a property `rows` reached from a top-level const by a path of keys. */
export interface RowsLocator {
  /** Repository-relative file. */
  file: string;
  /** The exported const (STORY_MAPS, LEVEL2_ERRAND_MAPS, LEVEL_1). */
  container: string;
  /** Property keys from the const's object down to the object that holds `rows`. */
  path: string[];
}

/** An ESTree node as oxc gives it: a type, UTF-16 offsets into the text, and its fields. */
interface Node {
  type: string;
  start: number;
  end: number;
  [field: string]: unknown;
}

const isNode = (v: unknown): v is Node => typeof v === 'object' && v !== null && typeof (v as Node).type === 'string';

function parse(file: string, text: string): Node {
  const r = parseSync(file, text, { lang: 'ts', astType: 'ts' }) as unknown as { program: Node; errors: { message: string }[] };
  if (r.errors.length) throw new Error(`${file}: ${r.errors.map((e) => e.message).join('; ')}`);
  return r.program;
}

/** Every node under (and including) a node, depth first, with its parent chain. */
function walk(node: Node, visit: (n: Node, parents: readonly Node[]) => void, parents: Node[] = []): void {
  visit(node, parents);
  parents.push(node);
  for (const [k, v] of Object.entries(node)) {
    if (k === 'type' || k === 'start' || k === 'end') continue;
    if (Array.isArray(v)) {
      for (const c of v) if (isNode(c)) walk(c, visit, parents);
    } else if (isNode(v)) walk(v, visit, parents);
  }
  parents.pop();
}

/** An expression without `as`, `satisfies`, `!` and parentheses around it. */
function unwrap(e: Node): Node {
  while (['TSAsExpression', 'TSSatisfiesExpression', 'TSNonNullExpression', 'ParenthesizedExpression', 'TSTypeAssertion'].includes(e.type)) e = e.expression as Node;
  return e;
}

/** A property's plain key (an identifier, a string or a number), or undefined (computed, spread). */
function keyOf(p: Node): string | undefined {
  if (p.type !== 'Property' || p.computed) return undefined;
  const k = p.key as Node;
  if (k.type === 'Identifier') return k.name as string;
  if (k.type === 'Literal' && (typeof k.value === 'string' || typeof k.value === 'number')) return String(k.value);
  return undefined;
}

/** The object literal a top-level const is initialised with. */
function constObject(program: Node, name: string): Node | undefined {
  let found: Node | undefined;
  walk(program, (n) => {
    if (found || n.type !== 'VariableDeclarator') return;
    const id = n.id as Node;
    if (id.type !== 'Identifier' || id.name !== name || !isNode(n.init)) return;
    const e = unwrap(n.init);
    if (e.type === 'ObjectExpression') found = e;
  });
  return found;
}

function child(obj: Node, key: string): Node | undefined {
  for (const p of obj.properties as Node[]) if (keyOf(p) === key) return p.value as Node;
  return undefined;
}

/** The node of a map's `rows` value in a source text, or an error. */
export function findRows(file: string, text: string, loc: Omit<RowsLocator, 'file'>): Node {
  let obj = constObject(parse(file, text), loc.container);
  if (!obj) throw new Error(`${file}: no const ${loc.container} with an object literal`);
  for (const key of loc.path) {
    const next = child(obj, key);
    const inner = next && unwrap(next);
    if (!inner || inner.type !== 'ObjectExpression') throw new Error(`${file}: ${loc.container}.${loc.path.join('.')} is not an object literal`);
    obj = inner;
  }
  const rows = child(obj, 'rows');
  if (!rows) throw new Error(`${file}: ${loc.container}.${loc.path.join('.')} has no rows`);
  return rows;
}

/** Each own key of a const object literal (spreads and computed keys skipped). */
export function objectKeys(file: string, text: string, container: string): string[] {
  const obj = constObject(parse(file, text), container);
  if (!obj) return [];
  return (obj.properties as Node[]).map(keyOf).filter((k): k is string => k !== undefined);
}

/** The strings of an array literal of string literals, or undefined if the node is anything else. */
export function literalRows(node: Node): string[] | undefined {
  const e = unwrap(node);
  if (e.type !== 'ArrayExpression') return undefined;
  const out: string[] = [];
  for (const el of e.elements as (Node | null)[]) {
    if (!el || el.type !== 'Literal' || typeof el.value !== 'string') return undefined;
    out.push(el.value);
  }
  return out;
}

/** How a map's rows are written in the source: a literal array, or an expression (a generator). */
export function rowsForm(file: string, text: string, loc: Omit<RowsLocator, 'file'>): 'literal' | 'expression' {
  return literalRows(findRows(file, text, loc)) ? 'literal' : 'expression';
}

/**
 * The source text with a map's rows replaced by a literal array, one row per line, indented one step
 * deeper than the line that holds `rows`. Whatever wrote the rows before (a literal, a generator
 * call) is replaced whole; the result is read back and checked.
 */
export function replaceRows(file: string, text: string, loc: Omit<RowsLocator, 'file'>, rows: readonly string[]): string {
  const node = findRows(file, text, loc);
  for (const r of rows) if (/[^ -~]|['\\]/.test(r)) throw new Error(`a row holds a character the source cannot write: ${JSON.stringify(r)}`);
  const lineStart = text.lastIndexOf('\n', node.start - 1) + 1;
  const indent = /^[ \t]*/.exec(text.slice(lineStart))![0];
  const inner = `${indent}  `;
  const literal = `[\n${rows.map((r) => `${inner}'${r}',`).join('\n')}\n${indent}]`;
  const out = text.slice(0, node.start) + literal + text.slice(node.end);
  const back = literalRows(findRows(file, out, loc));
  if (!back || back.length !== rows.length || back.some((r, k) => r !== rows[k])) throw new Error(`${file}: the rows written for ${loc.path.join('.')} do not read back the same`);
  return out;
}

// ---------------------------------------------------------------- which scenes stage which map

export interface Usage {
  chapters: Set<number>;
  scenes: Set<string>;
}

/**
 * Reads src/content/campaign/chapters/chN.ts (level N): every stage('key') or ctx.setStage('key') call
 * and every `stage: 'key'` property naming a map, with the sub-level ('N.M') whose object holds it.
 */
export function mapUsage(root: string, mapKeys: ReadonlySet<string>): Map<string, Usage> {
  const out = new Map<string, Usage>();
  const dir = join(root, 'src/content/campaign/chapters');
  for (const name of readdirSync(dir).sort()) {
    const m = /^ch(\d+)\.ts$/.exec(name);
    if (!m) continue;
    const chapter = Number(m[1]);
    const file = join(dir, name);
    const record = (key: unknown, parents: readonly Node[]) => {
      if (typeof key !== 'string' || !mapKeys.has(key)) return;
      const u = out.get(key) ?? { chapters: new Set<number>(), scenes: new Set<string>() };
      u.chapters.add(chapter);
      for (let k = parents.length - 1; k >= 0; k--) {
        const p = parents[k]!;
        if (p.type !== 'ObjectExpression') continue;
        const id = child(p, 'id');
        if (id && id.type === 'Literal' && typeof id.value === 'string' && /^\d+\.\d+$/.test(id.value)) {
          u.scenes.add(id.value);
          break;
        }
      }
      out.set(key, u);
    };
    walk(parse(file, readFileSync(file, 'utf8')), (n, parents) => {
      if (n.type === 'CallExpression') {
        const callee = n.callee as Node;
        const fn = callee.type === 'Identifier' ? callee.name : callee.type === 'MemberExpression' && !callee.computed ? (callee.property as Node).name : '';
        const a = (n.arguments as Node[])[0];
        if ((fn === 'stage' || fn === 'setStage') && a?.type === 'Literal') record(a.value, parents);
      }
      if (n.type === 'Property' && keyOf(n) === 'stage' && (n.value as Node).type === 'Literal') record((n.value as Node).value, parents);
    });
  }
  return out;
}

/** Sorts sub-level ids as numbers (7.10 after 7.9). */
export function sceneCompare(a: string, b: string): number {
  const [a1, a2] = a.split('.').map(Number);
  const [b1, b2] = b.split('.').map(Number);
  return a1! - b1! || a2! - b2!;
}

/** Each level's last sub-level ('N.M' with the highest M in chN.ts), for the playtest's --to. */
export function lastScenes(root: string): Map<number, string> {
  const out = new Map<number, string>();
  const dir = join(root, 'src/content/campaign/chapters');
  for (const name of readdirSync(dir).sort()) {
    const m = /^ch(\d+)\.ts$/.exec(name);
    if (!m) continue;
    const chapter = Number(m[1]);
    walk(parse(name, readFileSync(join(dir, name), 'utf8')), (n) => {
      if (n.type !== 'Property' || keyOf(n) !== 'id') return;
      const v = n.value as Node;
      if (v.type !== 'Literal' || typeof v.value !== 'string' || !v.value.startsWith(`${chapter}.`) || !/^\d+\.\d+$/.test(v.value)) return;
      const best = out.get(chapter);
      if (!best || sceneCompare(v.value, best) > 0) out.set(chapter, v.value);
    });
  }
  return out;
}
