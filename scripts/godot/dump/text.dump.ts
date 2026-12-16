/**
 * PixelText's and the logo's fixtures (godot/src/core/render/text/pixel_text.gd, godot/src/ui/widgets/logo.gd,
 * godot/src/port/canvas2d.gd; godot/tests/unit/test_pixel_text.gd, test_logo.gd), made in the harness's Chromium with
 * src/core/render/text/pixelText.ts and src/ui/widgets/logo.ts over the pixel font the booted game built (the atlas
 * scripts/godot/bake_art.mjs bakes into godot/art-baked/font/). The phase file has the bake tool write these
 * references; they are fixtures, so they are a dump area (godot:dump:check polices godot/tests/fixtures/).
 * - `layout_<k>`: layoutLines over a corpus: every string literal of src/ (src/content/maps aside: map rows) that is
 *   uppercase ASCII (printable ASCII and line breaks, a capital, no small letter), read with Vite's ?raw, deduplicated
 *   and sorted, then hand cases (spaces, empty paragraphs, long words, characters past ASCII), each laid out at
 *   maxChars 0, 1, 5, 10, 18, 24, 30, 40 (hand cases also at -1 and 2): [text, [[maxChars, lines, lasts], ...]], the
 *   lines as text, `lasts` one '1' or '0' per line. Split in parts under 1 MB, numbered from 1.
 * - `renders`: PixelText built for style combinations (colour, scale, outline 1 and 2, glow in a colour and "self"
 *   with glowAlpha 0.3, 0.35 and 1, shadow, the four aligns with and without justifyLast, wrap, lineGap,
 *   letterSpacing, spans, '\n', the IPA glyphs, unknown characters, empty text, setOrigin, the game's own styles) and
 *   sequences of calls (setText growing and shrinking the canvas, the same text again, setStyle, setOrigin):
 *   { name, steps: [[call, args...], ...], after: [state after each step] }, a call being ["new", content, style],
 *   ["text", content], ["style", style] or ["origin", ox, oy?]; a state { pad, textWidth, textHeight, cw, ch, px, py,
 *   pixels } (cw x ch: the canvas; px, py: the pivot; pixels: `rle` of getImageData of the canvas).
 * - `logo`: logoWidth of strings ([text, width]) and logoTexture for the title's style (src/ui/screens/title/
 *   titleLogo.ts, LOGO_STYLE) at scales 1 to 4 and other texts and styles: { text, scale, style, w, h, pixels }.
 * `rle`: { palette: ["rrggbbaa", ...] in order of first use, runs: [index, count, index, count, ...] } over the
 * canvas's RGBA pixels row by row (getImageData: not premultiplied).
 */
import { layoutLines, PixelText, type PixelTextStyle, type Span } from '../../../src/core/render/text/pixelText';
import { logoTexture, logoWidth, type LogoStyle } from '../../../src/ui/widgets/logo';
import { C } from '../../../src/config';
import { d, fixture, type Fixture } from './_lib';

const SRC = 'src/core/render/text/pixelText.ts';
const LOGO_SRC = 'src/ui/widgets/logo.ts';
const MAX_CHARS = [0, 1, 5, 10, 18, 24, 30, 40];
const PART_BYTES = 700 * 1024;

// ---- layoutLines ------------------------------------------------------------------------------------------------

/** The sources' text, read by Vite (`?raw`): every .ts file of src/. */
const SOURCES = import.meta.glob('/src/**/*.ts', { query: '?raw', import: 'default' }) as Record<string, () => Promise<string>>;

function unescape(s: string): string {
  return s.replace(/\\(.)/g, (_, c: string) => (c === 'n' ? '\n' : c === 't' ? '\t' : c));
}

async function corpus(): Promise<string[]> {
  const found = new Set<string>();
  const literal = /'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)"/g;
  for (const path of Object.keys(SOURCES).sort()) {
    if (path.startsWith('/src/content/maps/')) continue;
    const text = await SOURCES[path]!();
    for (const m of text.matchAll(literal)) {
      const s = unescape(m[1] ?? m[2] ?? '');
      if (s.length >= 2 && /^[\x20-\x7e\n]+$/.test(s) && /[A-Z]/.test(s) && !/[a-z]/.test(s)) found.add(s);
    }
  }
  return [...found].sort();
}

const HAND = [
  '',
  ' ',
  '   ',
  '\n',
  '\n\n',
  'A',
  ' A',
  'A ',
  '  A  B  ',
  'A  B   C',
  'A\nB',
  'A\n\nB',
  '\nA\n',
  'ONE TWO\nTHREE FOUR FIVE\n\nSIX',
  'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789',
  'A ABCDEFGHIJKLMNOPQRSTUVWXYZ B',
  'THE KNIGHT RIDES TO ZARA WITH THE MARSHAL AND THE DOGE OF VENICE',
  '/ˈSUːPəRVILəN/',
  'Ü€ É\tX',
  '😀 A 😀😀 B',
  'A B C D E F G H I J K L M N O P',
];

function layoutCase(text: string, maxChars: number[]): unknown {
  const glyphs = [...text].map((ch) => ({ ch, color: '#ffffff' }));
  return [text, maxChars.map((m) => {
    const lines = layoutLines(glyphs, m);
    return [m, lines.map((l) => l.line.map((g) => g.ch).join('')), lines.map((l) => (l.last ? '1' : '0')).join('')];
  })];
}

async function layoutFixtures(): Promise<Fixture[]> {
  const cases = (await corpus()).map((t) => layoutCase(t, MAX_CHARS));
  for (const t of HAND) cases.push(layoutCase(t, [-1, 2, ...MAX_CHARS]));
  const out: Fixture[] = [];
  let part: unknown[] = [];
  let bytes = 0;
  for (const c of cases) {
    const n = JSON.stringify(c).length + 2;
    if (part.length && bytes + n > PART_BYTES) {
      out.push(fixture('text', `layout_${out.length + 1}`, SRC, part));
      part = [];
      bytes = 0;
    }
    part.push(c);
    bytes += n;
  }
  if (part.length) out.push(fixture('text', `layout_${out.length + 1}`, SRC, part));
  return out;
}

// ---- pixels -----------------------------------------------------------------------------------------------------

function rle(canvas: HTMLCanvasElement): unknown {
  const data = canvas.getContext('2d')!.getImageData(0, 0, canvas.width, canvas.height).data;
  const palette: string[] = [];
  const index = new Map<string, number>();
  const runs: number[] = [];
  for (let k = 0; k < data.length; k += 4) {
    const key = [data[k]!, data[k + 1]!, data[k + 2]!, data[k + 3]!].map((v) => v.toString(16).padStart(2, '0')).join('');
    let i = index.get(key);
    if (i === undefined) {
      i = palette.length;
      palette.push(key);
      index.set(key, i);
    }
    if (runs.length && runs[runs.length - 2] === i) runs[runs.length - 1]!++;
    else runs.push(i, 1);
  }
  return { palette, runs };
}

// ---- renders ----------------------------------------------------------------------------------------------------

type Content = string | Span[];
type Call = ['new', Content, Partial<PixelTextStyle>] | ['text', Content] | ['style', Partial<PixelTextStyle>] | ['origin', number, number?];

/** What a PixelText's private fields hold (read for the fixture only). */
interface Inside {
  pad: number;
  canvas: HTMLCanvasElement;
}

function state(t: PixelText): unknown {
  const inside = t as unknown as Inside;
  return {
    pad: d(inside.pad),
    textWidth: d(t.textWidth),
    textHeight: d(t.textHeight),
    cw: inside.canvas.width,
    ch: inside.canvas.height,
    px: d(t.pivot.x),
    py: d(t.pivot.y),
    pixels: rle(inside.canvas),
  };
}

const encStyle = (s: Partial<PixelTextStyle>) => Object.fromEntries(Object.entries(s).map(([k, v]) => [k, typeof v === 'number' ? d(v) : v]));
const encCall = (c: Call): unknown => {
  if (c[0] === 'new') return ['new', c[1], encStyle(c[2])];
  if (c[0] === 'style') return ['style', encStyle(c[1])];
  if (c[0] === 'origin') return c.length > 2 && c[2] !== undefined ? ['origin', d(c[1]), d(c[2])] : ['origin', d(c[1])];
  return c;
};

function play(name: string, calls: Call[]): unknown {
  let t: PixelText | null = null;
  const after: unknown[] = [];
  for (const c of calls) {
    if (c[0] === 'new') t = new PixelText(c[1], c[2]);
    else if (c[0] === 'text') t!.setText(c[1]);
    else if (c[0] === 'style') t!.setStyle(c[1]);
    else if (c.length > 2 && c[2] !== undefined) t!.setOrigin(c[1], c[2]);
    else t!.setOrigin(c[1]);
    after.push(state(t!));
  }
  t!.destroy();
  return { name, steps: calls.map(encCall), after };
}

const WORDS = 'THE KNIGHT RIDES TO ZARA WITH THE MARSHAL AND THE DOGE';
const PARA = 'ROBERT DE CLARI TELLS IT AS HE SAW IT:\nTHE SHIPS, THE WALLS, THE FIRE.\n\nTHE END.';
const IPA = '/ˈSUːPəRVILəN/';
const SPANS: Span[] = [
  { text: 'GOLD ', color: C.yellow },
  { text: 'AND ' },
  { text: 'RED', color: C.red },
  { text: ' AND PINK WORDS', color: C.pink },
];

function renderCases(): unknown[] {
  const one = (name: string, content: Content, style: Partial<PixelTextStyle>, ...more: Call[]) => play(name, [['new', content, style], ...more]);
  const out: unknown[] = [];
  out.push(one('default', 'HELLO', {}));
  out.push(one('empty', '', {}));
  out.push(one('empty-outline-glow', '', { outline: '#000000', glow: C.cyan }));
  out.push(one('space', ' ', { outline: '#000000' }));
  out.push(one('color', 'PRESS START', { color: C.yellow }));
  for (const scale of [2, 3, 2.6, 0, -1]) out.push(one(`scale-${scale}`, 'SCALE ME', { scale, color: C.cyan }));
  out.push(one('outline1', 'OUTLINE', { outline: '#120818' }));
  out.push(one('outline2', 'OUTLINE', { outline: '#120818', outlineWidth: 2, color: C.orange }));
  out.push(one('outline2-scale2', 'OUTLINE', { outline: '#000000', outlineWidth: 2, scale: 2, color: C.green }));
  out.push(one('outline0', 'OUTLINE', { outline: '#000000', outlineWidth: 0 }));
  for (const glowAlpha of [0.3, 0.35, 1, 0.25, 0.4, 0.5]) out.push(one(`glow-${glowAlpha}`, 'GLOW', { glow: C.magenta, glowAlpha, color: C.white }));
  for (const glowAlpha of [0.3, 0.35, 1]) out.push(one(`glow-self-${glowAlpha}`, SPANS, { glow: 'self', glowAlpha }));
  out.push(one('glow-scale2', 'BIG GLOW', { glow: C.cyan, scale: 2, color: C.white }));
  out.push(one('glow-self-scale3', 'WIN', { glow: 'self', glowAlpha: 0.3, scale: 3, color: C.green }));
  out.push(one('shadow', 'SHADOW', { shadow: '#120818', color: C.yellow }));
  out.push(one('shadow-scale2', 'SHADOW', { shadow: '#000000', scale: 2 }));
  out.push(one('all-effects', 'ALL OF THEM', { outline: '#120818', glow: 'self', glowAlpha: 0.3, shadow: '#000000', color: C.pink }));
  out.push(one('all-effects-ow2', 'ALL OF THEM', { outline: '#120818', outlineWidth: 2, glow: C.yellow, glowAlpha: 1, shadow: '#2a4a08', color: C.cyan, scale: 2 }));
  out.push(one('glow-shadow', 'GLOW AND SHADOW', { glow: C.violet, shadow: '#000000' }));
  for (const align of ['left', 'center', 'right', 'justify'] as const) {
    out.push(one(`align-${align}`, PARA, { align, maxWidth: 150 }));
    out.push(one(`align-${align}-nowrap`, 'SHORT\nA LONGER LINE\nMID LINE', { align }));
  }
  out.push(one('justify-last', PARA, { align: 'justify', maxWidth: 150, justifyLast: true }));
  out.push(one('justify-last-wide', WORDS, { align: 'justify', maxWidth: 200, justifyLast: true }));
  out.push(one('justify-nowrap', WORDS, { align: 'justify', justifyLast: true }));
  out.push(one('justify-frac', WORDS, { align: 'justify', maxWidth: 99.5, justifyLast: true }));
  out.push(one('wrap-tiny', 'WRAP EVERY WORD', { maxWidth: 3 }));
  out.push(one('wrap-scale2', WORDS, { maxWidth: 120, scale: 2, outline: '#000000' }));
  for (const lineGap of [0, 4, 5]) out.push(one(`linegap-${lineGap}`, 'ONE\nTWO\nTHREE', { lineGap }));
  for (const letterSpacing of [1, 6, -1, 2]) out.push(one(`spacing-${letterSpacing}`, 'SPACED OUT', { letterSpacing, outline: '#000000' }));
  out.push(one('spacing-wrap', WORDS, { letterSpacing: 2, maxWidth: 100, align: 'center' }));
  out.push(one('spans', SPANS, { color: C.white }));
  out.push(one('spans-wrap', SPANS, { maxWidth: 60, align: 'right', shadow: '#000000' }));
  out.push(one('newlines', 'A\n\nB\n', { outline: '#000000' }));
  out.push(one('ipa', IPA, { color: C.paleRose, outline: '#120818' }));
  out.push(one('unknown', 'Ü€ É\tX 😀', {}));
  out.push(one('ascii', ' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~', {}));
  // setOrigin: the pivot only.
  for (const o of [[0.5, 0.5], [1, 0], [0.5], [0.3, 0.7], [1, 1], [-0.5, 2]] as const) {
    out.push(one(`origin-${o.join('-')}`, 'ORIGIN', { outline: '#000000', glow: 'self' }, o.length > 1 ? ['origin', o[0], o[1]] : ['origin', o[0]]));
  }
  // The game's own styles.
  out.push(one('big', 'OPTIONS', { color: C.yellow, scale: 2, outline: '#120818', glow: 'self', glowAlpha: 0.3 }, ['origin', 0.5, 0.5]));
  out.push(one('crusader', 'CRUSADER', { color: C.hotPink, scale: 1, outline: '#120818', glow: C.hotPink, glowAlpha: 0.5, letterSpacing: 6 }, ['origin', 0.5, 0.5]));
  out.push(one('menu-button', 'TEXT SPEED: NORMAL', { color: C.yellow, shadow: '#120818' }, ['origin', 0.5, 0.5]));
  out.push(one('confirm', 'QUIT TO THE TITLE?\nTHE SCENE STARTS OVER NEXT TIME.', { color: C.white, shadow: '#000000', align: 'center', maxWidth: 180, lineGap: 3 }, ['origin', 0.5, 0]));
  out.push(one('briefing', PARA, { align: 'justify', justifyLast: true, outline: '#120818', glow: 'self', glowAlpha: 0.25, lineGap: 3, maxWidth: 180 }));
  // Sequences: the canvas grows first, then shrinks once it is more than twice the text; the same text again draws
  // nothing; setStyle redraws.
  out.push(play('seq-grow-shrink', [
    ['new', 'A', { outline: '#000000' }],
    ['text', 'A MUCH LONGER LINE OF TEXT'],
    ['text', 'A MUCH LONGER LINE OF TEXT'],
    ['text', 'TALLER\nAND\nTALLER\nSTILL'],
    ['text', 'B'],
    ['text', 'WIDE BUT ONE LINE ONLY HERE'],
    ['text', 'NARROW\nBUT\nTALL\nTEXT\nHERE'],
    ['style', { scale: 2 }],
    ['origin', 0.5, 1],
    ['text', 'AB'],
    ['style', { scale: 1, glow: C.cyan }],
    ['text', [{ text: 'AB', color: C.red }]],
    ['text', [{ text: 'AB', color: C.red }]],
    ['text', [{ text: 'A' }, { text: 'B' }]],
    ['text', 'AB'],
  ]));
  out.push(play('seq-typewriter', [
    ['new', '', { color: C.white, maxWidth: 120, lineGap: 3, outline: '#120818' }],
    ...[...'THE MARSHAL SPEAKS SLOWLY TO THE BARONS.'].map((_, k, a): Call => ['text', a.slice(0, k + 1).join('')]),
  ]));
  out.push(play('seq-shrink-one-side', [
    ['new', 'A\nB\nC\nD\nE\nF', {}],
    ['text', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'],
    ['text', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ\nA'],
    ['text', 'A'],
  ]));
  return out;
}

// ---- logo -------------------------------------------------------------------------------------------------------

const LOGO_STYLE: LogoStyle = { colors: ['#f2ffb0', '#d4ff3a', '#9ccc1a'], outline: '#120818', shadow: '#2a4a08', glow: '#d4ff3a' };
const OTHER_STYLE: LogoStyle = { colors: [C.yellow, C.orange, C.red], outline: '#000000', shadow: '#202020', glow: C.cyan };

function logoCases(): unknown[] {
  const out: unknown[] = [];
  for (const text of ['SUPERVILLAINED', '', ' ', 'S', 'SUPER VILLAIN', 'XYZ', 'supervillained', 'IDA', 'NURSE', 'ADVENTURE'])
    out.push(['width', text, logoWidth(text)]);
  const tex = (text: string, scale: number, style: LogoStyle) => {
    const t = logoTexture(text, scale, style);
    const canvas = t.source.resource as HTMLCanvasElement;
    out.push({ text, scale, style, w: canvas.width, h: canvas.height, pixels: rle(canvas) });
  };
  for (const scale of [1, 2, 3, 4]) tex('SUPERVILLAINED', scale, LOGO_STYLE);
  tex('SUPERVILLAINED', 2, OTHER_STYLE);
  tex('SUPER VILLAIN', 1, LOGO_STYLE);
  tex('XYZ AND', 2, LOGO_STYLE);
  tex('', 1, LOGO_STYLE);
  return out;
}

export async function dump(): Promise<Fixture[]> {
  return [
    ...(await layoutFixtures()),
    fixture('text', 'renders', SRC, renderCases()),
    fixture('text', 'logo', LOGO_SRC, logoCases()),
  ];
}
