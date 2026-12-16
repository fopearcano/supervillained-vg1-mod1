/**
 * npm run godot:bake           art baked from the TS code into godot/art-baked/
 * npm run godot:bake:check     the same made in memory and compared with what is committed (exit 1 if stale)
 *
 * docs/godot-port/phases/02-runtime-core.md ("Outputs") and README.md (art baked once). The TS game runs in the
 * deterministic harness (scripts/harness.mjs: the Vite dev server, Playwright Chromium, Math.random seeded with 1, the
 * fixed clock, the game's loop stopped once it has booted), as scripts/godot/dump/run.mjs opens it; the bakes import
 * TS modules in that page (`await import('/src/...')`: no change to src/) and read what the booted game built.
 *
 * Phase 02 bakes the pixel font (src/core/render/text/pixelFont.ts): the glyph atlas the booted game built from Press
 * Start 2P (`pixelFont().atlas`, one 1-bit cell per glyph, white on transparent) as godot/art-baked/font/pixel_font.png,
 * and its metrics as godot/art-baked/font/pixel_font.json: advance, cellH, loaded, first and last (the ASCII cells),
 * the atlas size, the borrowed characters (the stress and length marks drawn with ' and :) and the extra glyphs (the
 * schwa) with their atlas x. The two tables are private to pixelFont.ts: they are read from what `glyphX` answers for
 * every character of the Basic Multilingual Plane (surrogates aside), so godot/src/core/render/text/pixel_font.gd needs
 * no table of its own and follows the TS if the tables grow. The PixelText reference renders are fixtures, written by
 * scripts/godot/dump/text.dump.ts (`npm run godot:dump -- --only=text`), which godot:dump:check polices.
 *
 * The PNG is written here, deterministically (RGBA, 8 bits, filter 0 on every row, zlib level 9: the same pixels give
 * the same bytes with a given zlib). `--check` compares the committed PNG's decoded pixels (any filter, any zlib) and
 * size with the ones made, and the JSON's text with the one made; Godot's .import beside the PNG is Godot's and is
 * left alone (godot:prepare makes it; it is committed with the PNG).
 *
 * Phase 03 bakes the code-drawn placeholders (docs/godot-port/phases/03-assets-audio.md, step C): every drawing the TS
 * registers (buildGlobalTextures for both banks and the Green Zone edition's boot, ensureCharacters for every character,
 * buildLevelTextures for every palette the game uses in each bank, the exit landmarks among them) and the One-Dog
 * Band's (made on first use, never registered), told apart from delivered art by scripts/godot/bake/placeholders.ts,
 * which runs in the page. Each unique drawing (by size and RGBA) is shelf-packed in first-use order into
 * godot/art-baked/placeholders/page_NN.png (1024 wide, at most 1024 high, the next power of two of what is used), and
 * godot/art-baked/placeholders/index.json says where: `images` ([page, x, y, w, h] each), `common` (name: image) and
 * `palettes` (palette key: its canonical JSON and its names). The labelled building block is not baked (the port
 * draws it). The registry fixtures of the same run are written by `npm run godot:dump -- --only=assets`. A page is
 * written with whichever of two row filters (0 on every row, or each row's smallest by the sum of absolute
 * differences) compresses smaller; `--check` compares the decoded pixels, the JSON's text, and lists any other file
 * in the folder but a made page's .import (Godot's, committed with it) as stale.
 *
 * SV_BAKE_PORT: the dev server's port (5240 by default; the dump uses 5230, the playtest 5196, the locks 5400 on).
 */
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { crc32, deflateSync, inflateSync } from 'node:zlib';
import { launchBrowser, openStepped, startServer, stopServer } from '../harness.mjs';

const PORT = Number(process.env.SV_BAKE_PORT ?? 5240);
const CHECK = process.argv.slice(2).includes('--check');
const FONT_PNG = 'godot/art-baked/font/pixel_font.png';
const FONT_JSON = 'godot/art-baked/font/pixel_font.json';
const PLACEHOLDERS = 'godot/art-baked/placeholders';

if (!existsSync('package.json') || !existsSync('godot/project.godot')) {
  console.error('bake: run from the repository root (npm run godot:bake)');
  process.exit(2);
}

// ---- PNG (RGBA 8-bit) ---------------------------------------------------------------------------------------------

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'latin1'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(td) >>> 0);
  return Buffer.concat([len, td, crc]);
}

/** The PNG filters' predictor of byte x of a row (a: left, b: up, c: up-left), PNG spec 9.2. */
function paeth(a, b, c) {
  const pa = Math.abs(b - c);
  const pb = Math.abs(a - c);
  const pc = Math.abs(a + b - 2 * c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}

/** Row `y` of `rgba` filtered with `f` (0-4) into `out` at `at` (the filter byte, then the stride). */
function filterRow(rgba, width, y, f, out, at) {
  const stride = width * 4;
  const row = y * stride;
  const up = row - stride;
  out[at] = f;
  for (let x = 0; x < stride; x++) {
    const v = rgba[row + x];
    const a = x >= 4 ? rgba[row + x - 4] : 0;
    const b = y > 0 ? rgba[up + x] : 0;
    const c = x >= 4 && y > 0 ? rgba[up + x - 4] : 0;
    const p = f === 0 ? 0 : f === 1 ? a : f === 2 ? b : f === 3 ? (a + b) >> 1 : paeth(a, b, c);
    out[at + 1 + x] = (v - p) & 255;
  }
}

/**
 * A PNG of `rgba` (width * height * 4 bytes, not premultiplied): colour type 6, 8 bits, zlib level 9; filter 0 on
 * every row, or with `adaptive` the smaller of that and each row's filter of the smallest sum of absolute differences
 * (the PNG spec's heuristic). The same pixels give the same bytes with a given zlib.
 */
function encodePng(width, height, rgba, adaptive = false) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;
  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (stride + 1)] = 0;
    Buffer.from(rgba.buffer, rgba.byteOffset + y * stride, stride).copy(raw, y * (stride + 1) + 1);
  }
  let idat = deflateSync(raw, { level: 9 });
  if (adaptive) {
    const best = Buffer.alloc((stride + 1) * height);
    const trial = Buffer.alloc(stride + 1);
    for (let y = 0; y < height; y++) {
      let bestSum = Infinity;
      for (let f = 0; f < 5; f++) {
        filterRow(rgba, width, y, f, trial, 0);
        let sum = 0;
        for (let x = 1; x <= stride; x++) sum += trial[x] < 128 ? trial[x] : 256 - trial[x];
        if (sum < bestSum) {
          bestSum = sum;
          trial.copy(best, y * (stride + 1));
        }
      }
    }
    const other = deflateSync(best, { level: 9 });
    if (other.length < idat.length) idat = other;
  }
  const sig = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  return Buffer.concat([sig, chunk('IHDR', ihdr), chunk('IDAT', idat), chunk('IEND', Buffer.alloc(0))]);
}

/** A PNG's size and RGBA pixels (8-bit RGBA or RGB, not interlaced); null if it is not one of those. */
function decodePng(buf) {
  if (buf.length < 8 || buf.readUInt32BE(0) !== 0x89504e47) return null;
  let p = 8;
  let width = 0;
  let height = 0;
  let type = -1;
  const idat = [];
  while (p + 8 <= buf.length) {
    const len = buf.readUInt32BE(p);
    const t = buf.toString('latin1', p + 4, p + 8);
    const data = buf.subarray(p + 8, p + 8 + len);
    if (t === 'IHDR') {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      if (data[8] !== 8 || (data[9] !== 6 && data[9] !== 2) || data[12] !== 0) return null;
      type = data[9];
    } else if (t === 'IDAT') idat.push(data);
    else if (t === 'IEND') break;
    p += 12 + len;
  }
  if (type < 0) return null;
  const bpp = type === 6 ? 4 : 3;
  const stride = width * bpp;
  const raw = inflateSync(Buffer.concat(idat));
  const out = new Uint8Array(width * height * 4);
  const prev = new Uint8Array(stride);
  const cur = new Uint8Array(stride);
  for (let y = 0; y < height; y++) {
    const f = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const v = raw[y * (stride + 1) + 1 + x];
      const a = x >= bpp ? cur[x - bpp] : 0;
      const b = prev[x];
      const c = x >= bpp ? prev[x - bpp] : 0;
      let pred = 0;
      if (f === 1) pred = a;
      else if (f === 2) pred = b;
      else if (f === 3) pred = (a + b) >> 1;
      else if (f === 4) pred = paeth(a, b, c);
      cur[x] = (v + pred) & 255;
    }
    for (let x = 0; x < width; x++) {
      out[(y * width + x) * 4] = cur[x * bpp];
      out[(y * width + x) * 4 + 1] = cur[x * bpp + 1];
      out[(y * width + x) * 4 + 2] = cur[x * bpp + 2];
      out[(y * width + x) * 4 + 3] = bpp === 4 ? cur[x * bpp + 3] : 255;
    }
    prev.set(cur);
  }
  return { width, height, rgba: out };
}

// ---- the bakes ----------------------------------------------------------------------------------------------------

/** The pixel font's atlas and metrics, read in the booted game's page. */
async function bakeFont(page) {
  const r = await page.evaluate(async () => {
    const { pixelFont } = await import('/src/core/render/text/pixelFont.ts');
    const f = pixelFont();
    const w = f.atlas.width;
    const h = f.atlas.height;
    const px = Array.from(f.atlas.getContext('2d').getImageData(0, 0, w, h).data);
    const adv = f.advance;
    const unknown = f.glyphX('?');
    // The ASCII cells: the codes below 128 that answer a cell of their own ('?' is one), contiguous.
    const inRange = (c) => c === 63 || f.glyphX(String.fromCharCode(c)) !== unknown;
    let first = 0;
    while (first < 128 && !inRange(first)) first++;
    let last = first;
    while (last + 1 < 128 && inRange(last + 1)) last++;
    const asciiCells = last - first + 1;
    const asciiOk = [...Array(128).keys()].every((c) => {
      const x = f.glyphX(String.fromCharCode(c));
      return c >= first && c <= last ? x === (c - first) * adv : x === unknown;
    });
    // Past ASCII: a borrowed character answers an ASCII cell (other than '?'), an extra glyph a cell past them.
    const borrowed = {};
    const extra = [];
    for (let c = 128; c < 0x10000; c++) {
      if (c >= 0xd800 && c <= 0xdfff) continue;
      const ch = String.fromCharCode(c);
      const x = f.glyphX(ch);
      if (x === unknown) continue;
      if (x < asciiCells * adv) borrowed[ch] = String.fromCharCode(first + x / adv);
      else extra.push({ ch, x });
    }
    extra.sort((a, b) => a.x - b.x);
    return { w, h, px, advance: adv, cellH: f.cellH, loaded: f.loaded, first, last, borrowed, extra, asciiOk };
  });
  if (!r.loaded) throw new Error('bake: the page fell back to monospace (Press Start 2P did not load): nothing baked');
  if (!r.asciiOk) throw new Error('bake: glyphX does not map the ASCII cells as expected');
  if (r.first !== 32 || r.last !== 126) throw new Error(`bake: unexpected ASCII cells ${r.first}..${r.last}`);
  for (let k = 0; k < r.px.length; k += 4) {
    const a = r.px[k + 3];
    if (!(a === 0 && r.px[k] === 0 && r.px[k + 1] === 0 && r.px[k + 2] === 0) && !(a === 255 && r.px[k] === 255 && r.px[k + 1] === 255 && r.px[k + 2] === 255)) {
      throw new Error('bake: the atlas is not 1-bit white on transparent');
    }
  }
  const metrics = {
    source: 'src/core/render/text/pixelFont.ts',
    advance: r.advance,
    cellH: r.cellH,
    loaded: r.loaded,
    first: r.first,
    last: r.last,
    width: r.w,
    height: r.h,
    borrowed: r.borrowed,
    extra: r.extra,
  };
  return [
    { path: FONT_PNG, png: { width: r.w, height: r.h, rgba: Uint8Array.from(r.px) } },
    { path: FONT_JSON, text: JSON.stringify(metrics, null, 1) + '\n' },
  ];
}

/**
 * The code-drawn placeholders (scripts/godot/bake/placeholders.ts, run in the booted game's page): the pages and
 * index.json, and what else lies in their folder (stale: a page no longer made, a file no bake makes).
 */
async function bakePlaceholders(page) {
  const r = await page.evaluate(async () => {
    const { bakePlaceholders } = await import('/scripts/godot/bake/placeholders.ts');
    const out = await bakePlaceholders({ pixels: true });
    return { pages: out.pages, index: out.index, stats: out.stats };
  });
  const made = r.pages.map((p) => ({
    path: join(PLACEHOLDERS, p.name),
    png: { width: p.width, height: p.height, rgba: new Uint8Array(Buffer.from(p.rgba, 'base64')) },
    adaptive: true,
  }));
  made.push({ path: join(PLACEHOLDERS, 'index.json'), text: r.index });
  const s = r.stats;
  console.log(
    `bake: placeholders: ${s.images} drawings (${s.pixels} px), ${s.common} common names, palettes ${JSON.stringify(s.palettes)}, ` +
      `pages ${s.pages.join(', ')}; delivered frames known: ${s.delivered_current} + ${s.delivered_new}`,
  );
  const keep = new Set(made.map((f) => f.path));
  for (const f of r.pages) keep.add(join(PLACEHOLDERS, `${f.name}.import`));
  const extra = existsSync(PLACEHOLDERS) ? readdirSync(PLACEHOLDERS).map((f) => join(PLACEHOLDERS, f)).filter((p) => !keep.has(p)) : [];
  return { made, extra };
}

// ---- run ----------------------------------------------------------------------------------------------------------

const errors = [];
let server = null;
let browser = null;
let code = 0;
try {
  server = await startServer(PORT);
  browser = await launchBrowser();
  const page = await openStepped(browser, { port: PORT, seed: 1, onError: (e) => errors.push(e) });
  const placeholders = await bakePlaceholders(page);
  const made = [...(await bakeFont(page)), ...placeholders.made];
  if (errors.length) throw new Error(`bake: page errors:\n${[...new Set(errors)].slice(0, 20).join('\n')}`);
  const stale = [];
  for (const p of placeholders.extra) {
    stale.push(`${p} (no bake makes it)`);
    if (!CHECK) rmSync(p, { recursive: true });
  }
  for (const f of made) {
    if (f.png) {
      const old = existsSync(f.path) ? decodePng(readFileSync(f.path)) : null;
      const same = old && old.width === f.png.width && old.height === f.png.height && Buffer.from(old.rgba).equals(Buffer.from(f.png.rgba));
      if (same) continue;
      stale.push(f.path);
      if (!CHECK) {
        mkdirSync(dirname(f.path), { recursive: true });
        writeFileSync(f.path, encodePng(f.png.width, f.png.height, f.png.rgba, f.adaptive === true));
      }
    } else {
      if (existsSync(f.path) && readFileSync(f.path, 'utf8') === f.text) continue;
      stale.push(f.path);
      if (!CHECK) {
        mkdirSync(dirname(f.path), { recursive: true });
        writeFileSync(f.path, f.text);
      }
    }
  }
  if (CHECK) {
    if (stale.length) {
      console.error(`bake:check: stale (run npm run godot:bake):\n  ${stale.join('\n  ')}`);
      code = 1;
    } else console.log(`bake:check: ${made.length} files up to date`);
  } else console.log(`bake: ${made.length} files (${stale.length} written)`);
} catch (err) {
  console.error(err instanceof Error ? err.message : err);
  code = 1;
} finally {
  if (browser) await browser.close();
  if (server) stopServer(server);
}
process.exit(code);
