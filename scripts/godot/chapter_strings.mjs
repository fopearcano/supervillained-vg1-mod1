/**
 * The chapters' string literals (docs/godot-port/phases/07-story-engine.md, step F; the format is also written down in
 * docs/godot-port/reference/skeleton-format.md): every string literal and template part of
 * src/content/campaign/chapters/chN.ts, in source order, read with Vite's TypeScript parser (oxc's `parseSync`, as
 * scripts/tiled/source.ts read the maps until phase 16), kept when it holds an uppercase letter and no lowercase one (game text is
 * uppercase), written as the fixture campaign/literals/chN (godot/tests/fixtures/campaign/literals/chN.json, source the
 * chapter's file). It catches the text a script builds inside closures at run time (ch3.ts's cook, the errands'
 * lines...), which the skeleton and text dumps never see: a GDScript tokenizer in the Godot test reads chN.gd's string
 * literals and checks that this list is in them, in the same order.
 *
 * Run by scripts/godot/dump/run.mjs with the area `campaign` (`npm run godot:dump`, `godot:dump:check`, also with
 * `--only=campaign`): `dump()` gives its fixtures. Alone: `node scripts/godot/chapter_strings.mjs [chN ...]` prints the
 * lists (all chapters by default) without writing anything.
 *
 * An entry: [line, kind, text], one to a line in the fixture.
 *   - line: the 1-based line of the source where the literal (or the template part) starts;
 *   - kind: "s" for a string literal ('...' or "..."), "t" for a part of a template literal: the text between its
 *     backtick and a `${`, between two substitutions, or after the last one (a template with no substitution is one
 *     part); a part is a fragment of the text the game shows (`${lost} SACKS WENT...` gives " SACKS WENT..."), which the
 *     port may build otherwise ("%d SACKS WENT..." % lost), so the Godot side looks for it inside a literal;
 *   - text: the value, escapes resolved (oxc's `value`, a template part's `cooked`): \' is ', \n a newline, \\ a
 *     backslash, \u{...} the character; JSON escapes it again in the file.
 * Kept: text matching /\p{Lu}/u and not /\p{Ll}/u (Unicode's uppercase and lowercase letters; PCRE2, Godot's RegEx,
 * has the same classes). Left out: the string literals inside TypeScript types (annotations, type arguments, type
 * aliases and interfaces: the GDScript port has no such text), and everything in comments.
 */
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { parseSync } from 'vite';

/** The chapters, in order. */
export const CHAPTER_FILES = [1, 2, 3, 4, 5, 6, 7, 8].map((n) => `src/content/campaign/chapters/ch${n}.ts`);

const UPPER = /\p{Lu}/u;
const LOWER = /\p{Ll}/u;

/** Keys of a node that hold TypeScript types (never game text). */
const TYPE_KEYS = new Set(['typeAnnotation', 'returnType', 'typeArguments', 'typeParameters', 'superTypeArguments', 'implements']);
/** Declarations that are types only. */
const TYPE_NODES = new Set(['TSTypeAliasDeclaration', 'TSInterfaceDeclaration', 'TSDeclareFunction', 'TSModuleDeclaration', 'TSEnumDeclaration']);

const isNode = (v) => typeof v === 'object' && v !== null && typeof v.type === 'string';

/** The kept literals of one source text: [line, kind, text] in source order. */
export function literalsOf(file, text) {
  const r = parseSync(file, text, { lang: 'ts', astType: 'ts' });
  if (r.errors.length) throw new Error(`${file}: ${r.errors.map((e) => e.message).join('; ')}`);
  /** [start, kind, text] */
  const found = [];
  const visit = (node) => {
    if (TYPE_NODES.has(node.type)) return;
    if (node.type === 'Literal' && typeof node.value === 'string') found.push([node.start, 's', node.value]);
    else if (node.type === 'TemplateElement') {
      if (node.value.cooked === null || node.value.cooked === undefined) throw new Error(`${file}: a template part with no cooked value at ${node.start}`);
      found.push([node.start, 't', node.value.cooked]);
    }
    for (const [k, v] of Object.entries(node)) {
      if (k === 'type' || k === 'start' || k === 'end' || TYPE_KEYS.has(k)) continue;
      if (node.type === 'TSAsExpression' || node.type === 'TSSatisfiesExpression' || node.type === 'TSTypeAssertion') {
        if (k !== 'expression') continue;
      }
      if (Array.isArray(v)) {
        for (const c of v) if (isNode(c)) visit(c);
      } else if (isNode(v)) visit(v);
    }
  };
  visit(r.program);
  // Source order (a template's parts and the literals inside its substitutions interleave by their offsets).
  found.sort((a, b) => a[0] - b[0]);
  /** Line starts: oxc's offsets are UTF-16 code units, as a JS string's indices. */
  const lineStarts = [0];
  for (let k = 0; k < text.length; k++) if (text[k] === '\n') lineStarts.push(k + 1);
  const lineOf = (offset) => {
    let lo = 0;
    let hi = lineStarts.length - 1;
    while (lo < hi) {
      const mid = (lo + hi + 1) >> 1;
      if (lineStarts[mid] <= offset) lo = mid;
      else hi = mid - 1;
    }
    return lo + 1;
  };
  return found.filter(([, , s]) => UPPER.test(s) && !LOWER.test(s)).map(([start, kind, s]) => [lineOf(start), kind, s]);
}

/** The fixtures (scripts/godot/dump/run.mjs, area `campaign`): campaign/literals/chN. */
export function dump() {
  return CHAPTER_FILES.map((file, k) => ({
    area: 'campaign',
    name: `literals/ch${k + 1}`,
    source: file,
    cases: literalsOf(file, readFileSync(file, 'utf8')),
  }));
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const want = process.argv.slice(2);
  for (const f of dump()) {
    const ch = f.name.slice('literals/'.length);
    if (want.length && !want.includes(ch)) continue;
    console.log(`${f.source}: ${f.cases.length} literals`);
    for (const [line, kind, s] of f.cases) console.log(`  ${line} ${kind} ${JSON.stringify(s)}`);
  }
}
