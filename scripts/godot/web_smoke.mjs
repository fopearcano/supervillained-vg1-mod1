/**
 * The Green Zone test edition's web build, checked in a browser (docs/godot-port/phases/06-green-zone-edition.md,
 * step E; the Godot twin of scripts/greenzone-smoke.mjs):
 *
 *   npm run websmoke                          export "Web Green Zone" (scripts/godot/export.sh web-greenzone), then check it
 *   npm run websmoke -- --dist build/web-greenzone   check an export already made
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
 *
 *   npm run websmoke -- --band               (phase 10) the full game's web build as a debug export
 *                                                 (scripts/godot/export.sh web-debug, build/web-debug/), then its band:
 *
 * the title, F2 (the DEBUG menu of a debug build), down to BAND and confirm (the Wonders Book on the One-Dog Band's
 * page, every instrument found and the radiator struck), Enter on the first pad (the echo bucket struck: its sound
 * once), the arrows to PLAY and Enter (the funk loop), then up to a pad and Enter (its part drops out on the next
 * beat), PLAY again (STOP). Screenshots band-*.png; it fails as the edition's run does. The web's Sample playback is
 * Godot's default there; headless Chromium plays to no device, so the owner's ear on the web build is the real check.
 *
 *   npm run websmoke -- --parade             (phase 11) the same debug export, then the parade of 4.1 from
 *                                                 DEBUG > GAMES (automation/debug_games.gd):
 *
 * the title, F2, down to GAMES and Enter (the list), Enter on PARADE (4.1) (the deck, the board, the count-in), Space on
 * the first three beats (a beat every 60 / 72 s after the board's 2.6 s start: too few to win), the loss held with its
 * banner and TRY AGAIN / GO ON under it; Enter (lights TRY AGAIN), Enter (TRY AGAIN: a fresh count-in), nothing pressed
 * (lost again), two arrows down (GO ON lit) and Enter (GO ON): the scene's end, back to the GAMES list. Screenshots
 * parade-*.png; it fails as the edition's run does, and when a screen did not change where a key or the game's clock
 * should have changed it, or the list did not come back. The waits are wall-clock time (no hook in the page): the loss
 * is shot PARADE_LOST ms after the board opens, past the beats, the end's hold and STORY.MINI.RETRY_DELAY.
 *
 * In the edition's run too (2026-12-28): what the page tells the game that Godot's web layer does not (Game._hear_page):
 * the walk pauses when the canvas loses the focus (another window in front) and when the page is hidden (another tab,
 * another app), and a touch the browser cancels on OPTIONS (a page of its own, with a touch screen) opens nothing, where
 * a tap there does. A pause is told by the screen's light: its menu lies over the dimmed park.
 *
 * Phase 17 (docs/godot-port/phases/17-platforms-release.md, step D), in the edition's run and in the full game's:
 *  - the PWA: the export has index.manifest.json, index.service.worker.js and index.offline.html, the page links the
 *    manifest and registers the service worker; loaded once more, it holds the files, and the page then starts with the
 *    network cut off (offline);
 *  - the save import (Storage.import_legacy_once, README D11): a fresh page of the same origin is given the TS game's
 *    localStorage items as the TS wrote them (JSON.stringify's texts under "supervillained:<key>": the settings, the
 *    Green Zone's records and coins, and for the full game a campaign: docs/baselines/save-first.json's, version 3, the
 *    whole campaign played) and one item of another game; the Godot build is loaded, and its files under user:// (the
 *    IndexedDB that Godot's web build keeps them in: "/userfs", store FILE_DATA) must hold each TS item's text byte for
 *    byte, and the mark web-import.mark must list them; then a TS item changed and the page loaded again: the file is
 *    not brought in again, and localStorage is left as it was.
 *
 *   npm run websmoke -- --full               the full game's web build (preset "Web", release:
 *                                                 scripts/godot/export.sh web, build/web/): the title, then the PWA and
 *                                                 the save import with the campaign
 */
import { execFileSync } from 'node:child_process';
import { createReadStream, existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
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

const BAND = process.argv.includes('--band');
const PARADE = process.argv.includes('--parade');
/** The full game's release web build (phase 17): the PWA and the save import with a campaign. */
const FULL = process.argv.includes('--full');
/** The full game's debug export (the DEBUG menu): the band's and the parade's runs. */
const DEBUG_BUILD = BAND || PARADE;
/** The parade (4.1): its first beat after the board opens (STORY.RHYTHM.START_DELAY), a beat (60 / STORY.PARADE.BPM),
 * and when its loss is shot after the board opens (12 beats, the end's hold, STORY.MINI.RETRY_DELAY, and a margin). */
const PARADE_FIRST_BEAT = 2600;
const PARADE_BEAT = 60000 / 72;
const PARADE_LOST = 19000;
/** The middle of the edition's OPTIONS row on a 400 x 860 page (the title's 200 x 430 layout: 285 + 9, twice its size). */
const OPTIONS_ROW_Y = 588;
const DEFAULT_DIST = DEBUG_BUILD ? 'build/web-debug' : FULL ? 'build/web' : 'build/web-greenzone';
const distArg = process.argv.indexOf('--dist');
const dist = resolve(ROOT, distArg >= 0 ? process.argv[distArg + 1] ?? DEFAULT_DIST : DEFAULT_DIST);
if (distArg < 0) {
  console.log(DEBUG_BUILD ? 'websmoke: exporting "Web" as a debug build' : FULL ? 'websmoke: exporting "Web"' : 'websmoke: exporting "Web Green Zone"');
  execFileSync('bash', ['scripts/godot/export.sh', DEBUG_BUILD ? 'web-debug' : FULL ? 'web' : 'web-greenzone'], { cwd: ROOT, stdio: 'inherit' });
}
for (const f of ['index.html', 'index.js', 'index.wasm', 'index.pck']) {
  if (!existsSync(join(dist, f))) {
    console.error(`websmoke: ${dist} has no ${f} (npm run build:greenzone)`);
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
/** The PWA's files (phase 17: the presets' progressive_web_app/enabled). */
const PWA_FILES = ['index.manifest.json', 'index.service.worker.js', 'index.offline.html'];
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

/** The mean light of a screenshot (0 to 255), and whether `s` is lit like `a` rather than like `b`. */
const light = (s) => {
  let sum = 0;
  for (let i = 0; i < s.px.length; i += 4) sum += s.px[i] + s.px[i + 1] + s.px[i + 2];
  return sum / (s.w * s.h * 3);
};
const litLike = (s, a, b) => Math.abs(light(s) - light(a)) < Math.abs(light(s) - light(b));

/** Godot's shell hides its status overlay once the engine has started (or removes it). */
const engineStarted = (page, timeout = 120000) =>
  page.waitForFunction(() => {
    const s = document.getElementById('status');
    return !!document.querySelector('canvas') && (!s || getComputedStyle(s).display === 'none' || s.style.visibility === 'hidden');
  }, null, { timeout });

/** The files Godot's web build keeps under user:// (Emscripten's IDBFS: the database "/userfs", store FILE_DATA, each
 * record a path and its bytes; user:// is "/userfs/godot/app_userdata/<the project's name>/"), as {path below user://:
 * text}. Read only: a database not made yet reads as {}. */
const userFiles = (page) =>
  page.evaluate(async () => {
    const names = (await indexedDB.databases()).map((d) => d.name);
    if (!names.includes('/userfs')) return {};
    const db = await new Promise((ok, ko) => {
      const r = indexedDB.open('/userfs');
      r.onsuccess = () => ok(r.result);
      r.onerror = () => ko(r.error);
    });
    if (!db.objectStoreNames.contains('FILE_DATA')) return {};
    const out = {};
    await new Promise((ok, ko) => {
      const req = db.transaction('FILE_DATA', 'readonly').objectStore('FILE_DATA').openCursor();
      req.onerror = () => ko(req.error);
      req.onsuccess = () => {
        const c = req.result;
        if (!c) return ok();
        const v = c.value;
        if (v && v.contents) out[String(c.key).replace(/^\/userfs\/godot\/app_userdata\/[^/]*\//, '')] = new TextDecoder().decode(v.contents);
        c.continue();
      };
    });
    db.close();
    return out;
  });

/** The TS game's localStorage as the TS wrote it (JSON.stringify of its objects: storage.ts), keys without the prefix. */
function tsItems(withCampaign) {
  const items = {
    settings: JSON.stringify({
      muted: true,
      music: 0.4,
      sounds: 0.9,
      textSpeed: 'fast',
      difficulty: 'squire',
      lives: 5,
      controls: { swipeUp: 'sword', swipeDown: 'shield', doubleTap: 'bark', run: 'stick', switcher: true, hand: 'left' },
      newArt: false,
      world: 'curved',
      landscape: false,
      runDefaultV2: true,
    }),
    records: JSON.stringify({ 1: { score: 1234, stars: 3, time: 87.5 } }),
    coins: JSON.stringify(17),
  };
  if (withCampaign) {
    const save = JSON.parse(readFileSync(join(ROOT, 'docs/baselines/save-first.json'), 'utf8'));
    items.story = JSON.stringify(save['supervillained:story']);
  }
  return items;
}

/**
 * The PWA and the one-time import of the TS game's saves, on a fresh page of the export's origin (phase 17).
 * `withCampaign`: the full game, whose campaign comes in too.
 */
async function pwaAndImport(browser, withCampaign) {
  for (const f of PWA_FILES) check(existsSync(join(dist, f)), `the export has ${f} (the PWA)`);
  const context = await browser.newContext({ viewport: { width: 400, height: 860 }, deviceScaleFactor: 1 });
  const errs = [];
  try {
    const page = await context.newPage();
    // The origin's localStorage, given before the game's first load (a 404 page of the same origin runs the script;
    // its 404 is the only one, before the listeners).
    const items = tsItems(withCampaign);
    await page.goto(`http://127.0.0.1:${PORT}/__seed`);
    await page.evaluate((all) => {
      localStorage.clear();
      for (const [k, v] of Object.entries(all)) localStorage.setItem(`supervillained:${k}`, v);
      localStorage.setItem('another-game:save', '{"level":9}');
    }, items);
    let cutOff = false;
    let onSeed = false;
    const offlineMisses = [];
    page.on('pageerror', (e) => errs.push(`pageerror: ${e.message}`));
    page.on('console', (m) => {
      // Offline, the browser's own requests outside the service worker's cache fail (listed below, not errors).
      // The seed page's own 404 is expected (it is no file: only its origin is wanted).
      if (onSeed) return;
      if (m.type() === 'error' && !(cutOff && m.text().includes('ERR_INTERNET_DISCONNECTED'))) errs.push(`console: ${m.text()}`);
    });
    page.on('requestfailed', (r) => {
      if (cutOff) offlineMisses.push(r.url().replace(`http://127.0.0.1:${PORT}/`, ''));
      else errs.push(`requestfailed: ${r.url()} ${r.failure()?.errorText}`);
    });
    const t0 = Date.now();
    await page.goto(`http://127.0.0.1:${PORT}/`, { waitUntil: 'load' });
    await engineStarted(page);
    console.log(`websmoke: import: the engine started in ${Date.now() - t0} ms`);
    check(await page.evaluate(() => !!document.querySelector('link[rel="manifest"]')), 'the page links the PWA manifest');
    // The files reach IndexedDB at Godot's next sync after they are written.
    let files = {};
    for (let k = 0; k < 40 && files['storage/web-import.mark'] === undefined; k++) {
      await wait(500);
      files = await userFiles(page);
    }
    const keys = Object.keys(items);
    check(files['storage/web-import.mark'] !== undefined, `the import's mark is written (user files: ${Object.keys(files).join(', ') || 'none'})`);
    let mark = [];
    try {
      mark = JSON.parse(files['storage/web-import.mark'] ?? '[]');
    } catch {
      mark = ['(no JSON)'];
    }
    check(JSON.stringify([...mark].sort()) === JSON.stringify([...keys].sort()), `the mark lists what came in (${mark.join(', ')})`);
    for (const k of keys) {
      check(files[`storage/${k}.json`] === items[k], `${k}: brought in with the TS's text byte for byte (${items[k].length} characters)`);
    }
    check(!Object.keys(files).some((f) => f.includes('another-game')), "another game's item is left out");
    // The service worker: registered by the shell once the engine has started.
    const registered = await page.evaluate(async () => {
      for (let k = 0; k < 40; k++) {
        const r = await navigator.serviceWorker.getRegistration();
        if (r && r.active) return r.active.scriptURL;
        await new Promise((ok) => setTimeout(ok, 250));
      }
      return null;
    });
    check(!!registered && registered.endsWith('index.service.worker.js'), `the service worker is registered and active (${registered})`);
    // Never again. With the game closed (the seed page again): a TS item changed, one added, and one brought-in file
    // removed from user:// (as a save the game removes, or one reset). Then the page loaded again, as the installed app
    // opens it (the manifest's start_url, index.html: Godot's service worker caches the files by name, so it serves the
    // page offline only there), the service worker now in charge: it keeps the engine's files as they come.
    const markText = files['storage/web-import.mark'];
    onSeed = true;
    await page.goto(`http://127.0.0.1:${PORT}/__seed`);
    await page.evaluate(async () => {
      localStorage.setItem('supervillained:coins', '99');
      localStorage.setItem('supervillained:later', '{"added":"after the import"}');
      const db = await new Promise((ok, ko) => {
        const r = indexedDB.open('/userfs');
        r.onsuccess = () => ok(r.result);
        r.onerror = () => ko(r.error);
      });
      const store = db.transaction('FILE_DATA', 'readwrite').objectStore('FILE_DATA');
      const keysOf = await new Promise((ok) => {
        const r = store.getAllKeys();
        r.onsuccess = () => ok(r.result);
      });
      for (const k of keysOf) if (String(k).endsWith('/storage/records.json')) store.delete(k);
      await new Promise((ok) => {
        store.transaction.oncomplete = ok;
      });
      db.close();
    });
    check((await userFiles(page))['storage/records.json'] === undefined, 'a brought-in file removed while the game is closed');
    onSeed = false;
    await page.goto(`http://127.0.0.1:${PORT}/index.html`, { waitUntil: 'load' });
    await engineStarted(page);
    await wait(3000);
    files = await userFiles(page);
    check(files['storage/coins.json'] === items.coins, `a file there is not replaced on the next visit (coins: ${files['storage/coins.json']})`);
    check(files['storage/records.json'] === undefined, 'a removed save is not brought back on the next visit');
    check(files['storage/later.json'] === undefined, 'an item added to localStorage later is not brought in');
    check(files['storage/web-import.mark'] === markText, 'the mark is as the first visit left it');
    check(
      (await page.evaluate(() => [localStorage.getItem('supervillained:settings'), localStorage.length])).join('|') ===
        `${items.settings}|${keys.length + 2}`,
      'localStorage is left as it was (only read)',
    );
    // Offline: the network cut off, the page loaded from the service worker's cache.
    await context.setOffline(true);
    cutOff = true;
    const t1 = Date.now();
    let offline = true;
    try {
      await page.reload({ waitUntil: 'load' });
      await engineStarted(page, 60000);
    } catch {
      offline = false;
    }
    check(offline, `the page starts offline from the service worker's cache (${Date.now() - t1} ms)`);
    const engineMissed = offlineMisses.filter((u) => /^index\.(html|js|wasm|pck)$/.test(u));
    check(engineMissed.length === 0, `offline, the engine's files came from the cache (outside it: ${offlineMisses.join(', ') || 'nothing'})`);
    await context.setOffline(false);
    cutOff = false;
    writeFileSync(join(OUT, `${withCampaign ? 'full' : 'edition'}-offline.png`), await page.screenshot());
  } finally {
    await context.close();
  }
  check(errs.length === 0, `no page or console error in the import's pages${errs.length ? `:\n  ${errs.slice(0, 12).join('\n  ')}` : ''}`);
}

/** A touch the browser takes away (a system gesture, an alert) on the title's OPTIONS: nothing opens; a tap there does. */
async function cancelledTouch(browser) {
  // OPTIONS, the edition's middle row, on a 400 x 860 page (a 200 x 430 view at twice its size).
  const at = { x: 200, y: OPTIONS_ROW_Y };
  const context = await browser.newContext({ viewport: { width: 400, height: 860 }, deviceScaleFactor: 1, hasTouch: true });
  try {
    const page = await context.newPage();
    await page.goto(`http://127.0.0.1:${PORT}/`, { waitUntil: 'load' });
    await engineStarted(page);
    const cdp = await context.newCDPSession(page);
    const touch = async (end) => {
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [at] });
      await wait(200);
      await cdp.send('Input.dispatchTouchEvent', { type: end, touchPoints: [] });
    };
    const shot = async (name, ms) => {
      await wait(ms);
      const buf = await page.screenshot();
      writeFileSync(join(OUT, `${name}.png`), buf);
      return decodePng(buf);
    };
    const title = await shot('touch-title', 5000);
    await touch('touchCancel');
    const cancelled = await shot('touch-cancelled', 2000);
    await touch('touchEnd');
    const options = await shot('touch-options', 2000);
    const lights = `light ${light(title).toFixed(1)}, then ${light(cancelled).toFixed(1)}; OPTIONS ${light(options).toFixed(1)}`;
    check(light(title) - light(options) > 10, `a tap on OPTIONS opens it (${lights})`);
    check(litLike(cancelled, title, options), `a touch the browser cancels there opens nothing (${lights})`);
  } finally {
    await context.close();
  }
}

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
  if (FULL) {
    // The full game's title (NEW GAME, CONTINUE, ...), then the PWA and the import with the campaign.
    check(errors.length === 0, `no page or console error${errors.length ? `:\n  ${errors.slice(0, 12).join('\n  ')}` : ''}`);
    check(failed.length === 0, `no failed request${failed.length ? `:\n  ${failed.join('\n  ')}` : ''}`);
    check(bad.length === 0, `no 404 nor HTML for a file${bad.length ? `:\n  ${bad.join('\n  ')}` : ''}`);
    await pwaAndImport(browser, true);
    console.log(`websmoke: screenshots in ${relative(ROOT, OUT)}/ (${Date.now() - t0} ms)`);
  } else if (BAND) {
    // F2: the DEBUG menu (a debug build); BAND is its tenth row (GREEN ZONE, OPTIONS, CONTROLS, CONFIRM, SPRITES,
    // SOUNDS, STAGES, PLAY SCENE, STORY UI, BAND).
    await press('F2');
    const debug = await shot('band-debug-menu', 1500);
    check(changed(title, debug) > 0.05, `F2 opens the DEBUG menu (${(changed(title, debug) * 100).toFixed(1)} % changed)`);
    for (let k = 0; k < 9; k++) await press('ArrowDown');
    await press('Enter');
    const bandPage = await shot('band-page', 2500);
    check(changed(debug, bandPage) > 0.05, `BAND opens the Book on the band's page (${(changed(debug, bandPage) * 100).toFixed(1)} % changed)`);
    // The first pad (the echo bucket) has the focus: Enter strikes it (its drawing jumps for PAD_ANIM, 0.45 s, and its
    // sound plays once): the first of a few shots that differs from the page.
    await page.keyboard.press('Enter');
    let moved = 0;
    for (let k = 0; k < 8 && moved <= 0.0005; k++) moved = changed(bandPage, await shot('band-struck', 60));
    check(moved > 0.0005, `Enter strikes the first pad (${(moved * 100).toFixed(2)} % changed)`);
    // Down three times (the pads two by three, then the drummer), right: PLAY; Enter: the funk loop.
    await wait(800);
    for (const k of ['ArrowDown', 'ArrowDown', 'ArrowDown', 'ArrowRight']) await press(k);
    const focused = await shot('band-play-focused', 400);
    await press('Enter');
    const playing = await shot('band-playing', 3000);
    check(changed(focused, playing) > 0.005, `PLAY starts the loop: STOP shows, the pads move (${(changed(focused, playing) * 100).toFixed(2)} % changed)`);
    // Up: a pad above PLAY; Enter: its part drops out on the next beat (OUT on it, its drawing faded).
    await press('ArrowUp');
    await press('Enter');
    const out = await shot('band-part-out', 2500);
    check(changed(playing, out) > 0.005, `a part toggled out on the beat (${(changed(playing, out) * 100).toFixed(2)} % changed)`);
    // Back to PLAY (down) and Enter: STOP.
    await press('ArrowDown');
    await press('Enter');
    const stopped = await shot('band-stopped', 1500);
    check(changed(out, stopped) > 0.002, `STOP (${(changed(out, stopped) * 100).toFixed(2)} % changed)`);
    check(errors.length === 0, `no page or console error${errors.length ? `:\n  ${errors.slice(0, 12).join('\n  ')}` : ''}`);
    check(failed.length === 0, `no failed request${failed.length ? `:\n  ${failed.join('\n  ')}` : ''}`);
    check(bad.length === 0, `no 404 nor HTML for a file${bad.length ? `:\n  ${bad.join('\n  ')}` : ''}`);
    console.log(`websmoke: screenshots in ${relative(ROOT, OUT)}/ (${Date.now() - t0} ms)`);
  } else if (PARADE) {
    // F2: the DEBUG menu; GAMES is its eleventh row (GREEN ZONE, OPTIONS, CONTROLS, CONFIRM, SPRITES, SOUNDS, STAGES,
    // PLAY SCENE, STORY UI, BAND, GAMES).
    await press('F2');
    const debug = await shot('parade-debug-menu', 1500);
    check(changed(title, debug) > 0.05, `F2 opens the DEBUG menu (${(changed(title, debug) * 100).toFixed(1)} % changed)`);
    for (let k = 0; k < 10; k++) await press('ArrowDown');
    await press('Enter');
    const list = await shot('parade-games', 1500);
    check(changed(debug, list) > 0.05, `GAMES opens its list (${(changed(debug, list) * 100).toFixed(1)} % changed)`);
    // PARADE (4.1), the list's first row: the deck, then the board and its count-in.
    await page.keyboard.press('Enter');
    const t0 = Date.now();
    const countIn = await shot('parade-count-in', 1500);
    check(changed(list, countIn) > 0.05, `PARADE opens the board (${(changed(list, countIn) * 100).toFixed(1)} % changed)`);
    // Space on the first three beats.
    for (let k = 0; k < 3; k++) {
      await wait(Math.max(0, t0 + PARADE_FIRST_BEAT + k * PARADE_BEAT - Date.now()));
      await page.keyboard.press('Space');
    }
    const playing = await shot('parade-playing', 400);
    check(changed(countIn, playing) > 0.005, `the beats come down and are struck (${(changed(countIn, playing) * 100).toFixed(2)} % changed)`);
    // Lost (three beats of the eight it needs): its banner, TRY AGAIN and GO ON under it.
    const lost = await shot('parade-lost', Math.max(0, t0 + PARADE_LOST - Date.now()));
    check(changed(playing, lost) > 0.01, `lost: its banner and TRY AGAIN / GO ON (${(changed(playing, lost) * 100).toFixed(2)} % changed)`);
    // Enter lights TRY AGAIN; Enter again picks it: the board again, its count-in.
    await press('Enter');
    const lit = await shot('parade-try-again-lit', 300);
    check(changed(lost, lit) > 0.0005, `Enter lights TRY AGAIN (${(changed(lost, lit) * 100).toFixed(2)} % changed)`);
    await page.keyboard.press('Enter');
    const t1 = Date.now();
    const again = await shot('parade-try-again', 1500);
    check(changed(lit, again) > 0.01, `TRY AGAIN plays it again from the count-in (${(changed(lit, again) * 100).toFixed(2)} % changed)`);
    // Nothing pressed: lost again. Two arrows down (the highlight shown, then on GO ON), Enter: GO ON.
    const lostAgain = await shot('parade-lost-again', Math.max(0, t1 + PARADE_LOST - Date.now()));
    check(changed(again, lostAgain) > 0.01, `lost again (${(changed(again, lostAgain) * 100).toFixed(2)} % changed)`);
    await press('ArrowDown');
    await press('ArrowDown');
    const goOn = await shot('parade-go-on-lit', 300);
    check(changed(lostAgain, goOn) > 0.0005, `the arrows light GO ON (${(changed(lostAgain, goOn) * 100).toFixed(2)} % changed)`);
    await page.keyboard.press('Enter');
    // The scene's end, under a glitch: the GAMES list again.
    const back = await shot('parade-back', 3000);
    check(changed(goOn, back) > 0.05, `GO ON ends the scene (${(changed(goOn, back) * 100).toFixed(1)} % changed)`);
    check(changed(list, back) < 0.02, `back on the GAMES list (${(changed(list, back) * 100).toFixed(2)} % differs from it)`);
    check(errors.length === 0, `no page or console error${errors.length ? `:\n  ${errors.slice(0, 12).join('\n  ')}` : ''}`);
    check(failed.length === 0, `no failed request${failed.length ? `:\n  ${failed.join('\n  ')}` : ''}`);
    check(bad.length === 0, `no 404 nor HTML for a file${bad.length ? `:\n  ${bad.join('\n  ')}` : ''}`);
    console.log(`websmoke: screenshots in ${relative(ROOT, OUT)}/ (${Date.now() - t0} ms)`);
  } else {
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
    // What the page tells the game: the focus lost, then the page hidden, each over the walk going on again (Escape, unless
    // the case before failed to pause it).
    let last = pause;
    for (const [name, what, away, home] of [
      ['blurred', 'the focus lost', () => document.activeElement.blur(), () => document.querySelector('canvas').focus()],
      ['hidden', 'the page hidden', () => {
        Object.defineProperty(document, 'hidden', { value: true, configurable: true });
        document.dispatchEvent(new Event('visibilitychange'));
      }, () => {
        delete document.hidden;
        document.dispatchEvent(new Event('visibilitychange'));
      }],
    ]) {
      if (litLike(last, pause, walk)) await press('Escape');
      const going = await shot(`${name}-walk`, 1500);
      check(litLike(going, walk, pause), `Escape goes on with the walk (light ${light(going).toFixed(1)})`);
      await page.evaluate(away);
      const gone = await shot(name, 1500);
      check(litLike(gone, pause, walk), `${what} pauses the walk (light ${light(gone).toFixed(1)}: paused ${light(pause).toFixed(1)}, walking ${light(walk).toFixed(1)})`);
      await page.evaluate(home);
      const back = await shot(`${name}-back`, 800);
      check(litLike(back, pause, walk), `and it is still paused when he comes back (light ${light(back).toFixed(1)})`);
      last = back;
    }
    check(errors.length === 0, `no page or console error${errors.length ? `:\n  ${errors.slice(0, 12).join('\n  ')}` : ''}`);
    check(failed.length === 0, `no failed request${failed.length ? `:\n  ${failed.join('\n  ')}` : ''}`);
    check(bad.length === 0, `no 404 nor HTML for a file${bad.length ? `:\n  ${bad.join('\n  ')}` : ''}`);
    await cancelledTouch(browser);
    // Phase 17: the PWA and the import of the TS edition's saves (its settings, records and coins).
    await pwaAndImport(browser, false);
    console.log(`websmoke: screenshots in ${relative(ROOT, OUT)}/ (${Date.now() - t0} ms)`);
  }
} finally {
  await browser.close();
  server.close();
}
if (failures) {
  console.error(`websmoke: ${failures} check(s) failed`);
  process.exit(1);
}
console.log('websmoke: ok');
