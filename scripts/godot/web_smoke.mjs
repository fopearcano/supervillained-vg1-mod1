/**
 * The Green Zone test edition's web build, checked in a browser (docs/godot-port/phases/06-green-zone-edition.md,
 * step E; the Godot twin of scripts/greenzone-smoke.mjs):
 *
 *   npm run godot:websmoke                          export "Web Green Zone" (scripts/godot/export.sh web-greenzone), then check it
 *   npm run godot:websmoke -- --dist build/web-greenzone   check an export already made
 *   SV_WEB_PORT=5197                                the static server's port
 *
 * The export is served by a plain static server that answers 404 for a missing file (Vite's dev and preview servers
 * answer index.html with a 200 instead; Python's http.server and this one do not), loaded in Playwright's Chromium
 * (SwiftShader's WebGL 2, as the harness), on a 400 x 860 page with a keyboard, and played through the keys a player
 * presses: the title (it boots on it: no DEBUG menu in the edition), OPTIONS (down, confirm) and back (Escape), PLAY
 * (up, confirm), the briefing, the walk (Space, then the arrow held), the pause (Escape). A screenshot of each goes to
 * build/shots/web/ (title.png is the one the phase sends). It fails on a page error, a console error, a failed request,
 * a response of 400 or more, HTML answered for a file, a screen that did not change where a key should have changed it,
 * or a title that is blank. The Godot web build has no automation hook (no Sv in the page), so the waits are wall-clock
 * time, generous for SwiftShader.
 */
import { execFileSync } from 'node:child_process';
import { createReadStream, existsSync, mkdirSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { dirname, extname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateSync } from 'node:zlib';
import { chromium } from 'playwright';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const PORT = Number(process.env.SV_WEB_PORT ?? 5197);
const OUT = join(ROOT, 'build/shots/web');
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

let failures = 0;
const check = (ok, what) => {
  if (!ok) failures++;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`);
  return ok;
};

const distArg = process.argv.indexOf('--dist');
const dist = resolve(ROOT, distArg >= 0 ? process.argv[distArg + 1] ?? 'build/web-greenzone' : 'build/web-greenzone');
if (distArg < 0) {
  console.log('websmoke: exporting "Web Green Zone"');
  execFileSync('bash', ['scripts/godot/export.sh', 'web-greenzone'], { cwd: ROOT, stdio: 'inherit' });
}
for (const f of ['index.html', 'index.js', 'index.wasm', 'index.pck']) {
  if (!existsSync(join(dist, f))) {
    console.error(`websmoke: ${dist} has no ${f} (npm run godot:web:greenzone)`);
    process.exit(1);
  }
}

const TYPES = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.json': 'application/json',
};
/** A plain static server for the export: a missing file is a 404 (no index.html fallback). */
const server = createServer((req, res) => {
  const path = decodeURIComponent(new URL(req.url ?? '/', 'http://localhost').pathname);
  const file = join(dist, path.endsWith('/') ? `${path}index.html` : path);
  if (relative(dist, file).startsWith('..') || !existsSync(file) || !statSync(file).isFile()) {
    res.writeHead(404, { 'content-type': 'text/plain' });
    res.end('not found');
    return;
  }
  res.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream' });
  createReadStream(file).pipe(res);
});
await new Promise((ok, ko) => server.once('error', ko).listen(PORT, '127.0.0.1', ok));

/** The decoded RGBA pixels of a PNG screenshot (8-bit RGB or RGBA, no interlace: what Chromium writes). */
function decodePng(buf) {
  let pos = 8;
  let w = 0;
  let h = 0;
  let type = 0;
  const idat = [];
  while (pos < buf.length) {
    const len = buf.readUInt32BE(pos);
    const kind = buf.toString('latin1', pos + 4, pos + 8);
    const data = buf.subarray(pos + 8, pos + 8 + len);
    if (kind === 'IHDR') {
      w = data.readUInt32BE(0);
      h = data.readUInt32BE(4);
      type = data[9];
    } else if (kind === 'IDAT') idat.push(data);
    pos += 12 + len;
  }
  const bpp = type === 6 ? 4 : 3;
  const raw = inflateSync(Buffer.concat(idat));
  const out = Buffer.alloc(w * h * 4);
  const stride = w * bpp;
  let prev = Buffer.alloc(stride);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)];
    const line = Buffer.from(raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1)));
    for (let x = 0; x < stride; x++) {
      const a = x >= bpp ? line[x - bpp] : 0;
      const b = prev[x];
      const c = x >= bpp ? prev[x - bpp] : 0;
      let v = line[x];
      if (f === 1) v += a;
      else if (f === 2) v += b;
      else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) {
        const p = a + b - c;
        const pa = Math.abs(p - a);
        const pb = Math.abs(p - b);
        const pc = Math.abs(p - c);
        v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      }
      line[x] = v & 255;
    }
    for (let x = 0; x < w; x++) {
      out[(y * w + x) * 4] = line[x * bpp];
      out[(y * w + x) * 4 + 1] = line[x * bpp + 1];
      out[(y * w + x) * 4 + 2] = line[x * bpp + 2];
      out[(y * w + x) * 4 + 3] = bpp === 4 ? line[x * bpp + 3] : 255;
    }
    prev = line;
  }
  return { w, h, px: out };
}

/** How many distinct colours a screenshot has, and the share of its pixels that differ from another's. */
const colours = (s) => {
  const seen = new Set();
  for (let i = 0; i < s.px.length; i += 4) seen.add((s.px[i] << 16) | (s.px[i + 1] << 8) | s.px[i + 2]);
  return seen.size;
};
/** The share of the screenshot's pixels the commonest colour covers (a backdrop not drawn leaves one flat colour). */
const dominant = (s) => {
  const count = new Map();
  let top = 0;
  for (let i = 0; i < s.px.length; i += 4) {
    const c = (s.px[i] << 16) | (s.px[i + 1] << 8) | s.px[i + 2];
    const n = (count.get(c) ?? 0) + 1;
    count.set(c, n);
    if (n > top) top = n;
  }
  return top / (s.w * s.h);
};
const changed = (a, b) => {
  if (a.w !== b.w || a.h !== b.h) return 1;
  let n = 0;
  for (let i = 0; i < a.px.length; i += 4) {
    if (a.px[i] !== b.px[i] || a.px[i + 1] !== b.px[i + 1] || a.px[i + 2] !== b.px[i + 2]) n++;
  }
  return n / (a.w * a.h);
};

const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const errors = [];
const failed = [];
const bad = [];
try {
  mkdirSync(OUT, { recursive: true });
  const page = await browser.newPage({ viewport: { width: 400, height: 860 }, deviceScaleFactor: 1 });
  page.on('pageerror', (e) => errors.push(`pageerror: ${e.message}`));
  page.on('console', (m) => {
    if (m.type() === 'error') errors.push(`console: ${m.text()}`);
  });
  page.on('requestfailed', (r) => failed.push(`${r.url()} ${r.failure()?.errorText}`));
  page.on('response', (r) => {
    if (r.status() >= 400) bad.push(`${r.status()} ${r.url()}`);
    const type = r.headers()['content-type'] ?? '';
    if (r.request().resourceType() !== 'document' && type.includes('text/html')) bad.push(`HTML for a file ${r.url()}`);
  });
  const t0 = Date.now();
  await page.goto(`http://127.0.0.1:${PORT}/`, { waitUntil: 'load' });
  // Godot's shell hides its status overlay once the engine has started.
  await page.waitForFunction(() => {
    const s = document.getElementById('status');
    return !!document.querySelector('canvas') && (!s || getComputedStyle(s).display === 'none' || s.style.visibility === 'hidden');
  }, null, { timeout: 120000 });
  console.log(`websmoke: the engine started in ${Date.now() - t0} ms`);
  const shot = async (name, ms) => {
    await wait(ms);
    const buf = await page.screenshot();
    writeFileSync(join(OUT, `${name}.png`), buf);
    return decodePng(buf);
  };
  const press = async (key) => {
    await page.keyboard.press(key);
    await wait(250);
  };
  await page.focus('canvas').catch(() => {});
  // The title: its glitch in (0.7 s), its rows after half a second; SwiftShader is slow.
  const title = await shot('title', 5000);
  check(colours(title) > 200, `the title is drawn (${colours(title)} colours)`);
  // The blurred, filmed park behind it: no flat colour over a fifth of the screen (the backdrop missing leaves the
  // game's background colour under the beams: phase 06's FilterStack bug).
  check(dominant(title) < 0.2, `the backdrop is drawn behind the title (the commonest colour covers ${(dominant(title) * 100).toFixed(1)} %)`);
  // OPTIONS: down to it, confirm; Escape back to the title.
  await press('ArrowDown');
  await press('Enter');
  const options = await shot('options', 2000);
  check(changed(title, options) > 0.05, `OPTIONS opens over the title (${(changed(title, options) * 100).toFixed(1)} % changed)`);
  await press('Escape');
  const back = await shot('title-again', 2000);
  check(changed(options, back) > 0.05, `Escape closes OPTIONS (${(changed(options, back) * 100).toFixed(1)} % changed)`);
  // PLAY: up to it, confirm: the briefing (under a glitch).
  await press('ArrowUp');
  await press('Enter');
  const briefing = await shot('briefing', 3500);
  check(changed(back, briefing) > 0.05, `PLAY opens the briefing (${(changed(back, briefing) * 100).toFixed(1)} % changed)`);
  // The walk: Space, then the stick held up a while.
  await press('Space');
  await wait(1500);
  await page.keyboard.down('ArrowUp');
  await wait(1500);
  await page.keyboard.up('ArrowUp');
  const walk = await shot('walk', 500);
  check(changed(briefing, walk) > 0.05, `Space starts the walk (${(changed(briefing, walk) * 100).toFixed(1)} % changed)`);
  // The pause: Escape.
  await press('Escape');
  const pause = await shot('pause', 1500);
  check(changed(walk, pause) > 0.02, `Escape pauses the walk (${(changed(walk, pause) * 100).toFixed(1)} % changed)`);
  check(errors.length === 0, `no page or console error${errors.length ? `:\n  ${errors.slice(0, 12).join('\n  ')}` : ''}`);
  check(failed.length === 0, `no failed request${failed.length ? `:\n  ${failed.join('\n  ')}` : ''}`);
  check(bad.length === 0, `no 404 nor HTML for a file${bad.length ? `:\n  ${bad.join('\n  ')}` : ''}`);
  console.log(`websmoke: screenshots in ${relative(ROOT, OUT)}/ (${Date.now() - t0} ms)`);
} finally {
  await browser.close();
  server.close();
}
if (failures) {
  console.error(`websmoke: ${failures} check(s) failed`);
  process.exit(1);
}
console.log('websmoke: ok');
