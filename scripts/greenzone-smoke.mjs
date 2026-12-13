/**
 * The Green Zone test edition, checked from its production build (npm run smoke:greenzone): builds
 * it (`vite build --mode greenzone`) into a temporary folder, looks at what the build holds (no
 * story text, only the title and walk music), serves it with a plain static server that answers
 * 404 for a missing file (Vite's own dev and preview servers answer index.html with a 200 instead,
 * so a missing file would pass unseen there), and plays it in a browser through the real menus and
 * keys: the title (PLAY / OPTIONS / QUIT, the lives counter, the test tag fitted to a narrow
 * screen), the full game's debug URLs ignored, OPTIONS and both ARTs, CONTROLS (the walk's alone),
 * the briefing, the walk, the pause and its questions, Back, the background pause, the band's
 * ambush, the exit, Level End (RETRY / TITLE), Game Over, QUIT. It fails on any page error, failed
 * request, response of 400 or more, HTML answered for a file, or missing-texture / art warning.
 *
 *   npm run smoke:greenzone                   build the edition, then check it
 *   npm run smoke:greenzone -- --dist dist    check a build already made (npm run build:greenzone)
 *   SMOKE_SHOTS=dir npm run smoke:greenzone   screenshots (title, OPTIONS, CONTROLS, walk, pause, Level End...)
 *   SV_PORT=5196                              the static server's port (two checks side by side)
 *
 * The production build minifies class names: the scene on top is told by what it holds (property
 * names survive), and where a class name survives it must agree.
 */
import { createReadStream, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { dirname, extname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright';
import { build } from 'vite';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const PORT = Number(process.env.SV_PORT ?? 5196);
const SHOTS = process.env.SMOKE_SHOTS ?? '';
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

/** Text only the story has: none of it may be in the edition's build. */
const STORY_TEXT = ['THE GATE IS RIGHT HERE', 'VILLEHARDOUIN', 'CONSTANTINOPLE', 'WONDERS BOOK', 'NIKETAS', 'FULK'];
/** The only music the edition ships (the title's and the walk's). */
const MUSIC = ['greenzone-music', 'intro-music'];

let failures = 0;
const check = (ok, what) => {
  if (!ok) failures++;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`);
};

// The build: made here into a temporary folder, or the one given (--dist).
const distArg = process.argv.indexOf('--dist');
let dist;
let temporary = null;
if (distArg >= 0) dist = resolve(process.argv[distArg + 1] ?? 'dist');
else {
  temporary = mkdtempSync(join(tmpdir(), 'sv-greenzone-'));
  dist = temporary;
  await build({ root: ROOT, mode: 'greenzone', logLevel: 'warn', build: { outDir: dist, emptyOutDir: true } });
}
const html = existsSync(join(dist, 'index.html')) ? readFileSync(join(dist, 'index.html'), 'utf8') : '';
if (!html.includes('<meta name="sv-edition" content="greenzone"')) {
  console.error(`${dist} does not hold the Green Zone test edition (npm run build:greenzone, or no --dist)`);
  process.exit(1);
}

/** Every file of the build, relative to it. */
const files = (readdirSync(dist, { recursive: true, encoding: 'utf8' }))
  .filter((f) => statSync(join(dist, f)).isFile())
  .map((f) => f.split(sep).join('/'));
const scripts = files.filter((f) => f.endsWith('.js')).map((f) => readFileSync(join(dist, f), 'utf8')).join('\n');
const hits = STORY_TEXT.filter((t) => scripts.includes(t));
check(hits.length === 0, `no story text in the build (${hits.join(', ') || STORY_TEXT.length + ' phrases looked for'})`);
const music = files.filter((f) => /\.(mp3|ogg|wav)$/.test(f) && /music|Level-/i.test(f)).map((f) => f.replace(/^assets\//, '').replace(/-[\w-]{8}\.\w+$/, ''));
check(JSON.stringify(music.sort()) === JSON.stringify(MUSIC), `only the title's and the walk's music (${music.join(', ')})`);

const TYPES = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.json': 'application/json',
  '.png': 'image/png',
  '.webp': 'image/webp',
  '.gif': 'image/gif',
  '.svg': 'image/svg+xml',
  '.mp3': 'audio/mpeg',
  '.wav': 'audio/wav',
  '.ogg': 'audio/ogg',
  '.woff2': 'font/woff2',
};
/** A plain static server for the build: a missing file is a 404 (no index.html fallback). */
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
const url = `http://127.0.0.1:${PORT}/`;

const browser = await chromium.launch();
try {
  if (SHOTS) mkdirSync(SHOTS, { recursive: true });
  const page = await browser.newPage({ viewport: { width: 400, height: 860 }, deviceScaleFactor: 1, hasTouch: true, isMobile: true });
  const errors = [];
  const failed = [];
  const bad = [];
  const warnings = [];
  const watch = (p) => {
    p.on('pageerror', (e) => errors.push(String(e)));
    p.on('console', (m) => {
      if (m.type() === 'error') errors.push(`console: ${m.text()}`);
      if (/missing texture|could not load|\[assets\]|\[environment\]|GL_INVALID/.test(m.text())) warnings.push(`${m.type()}: ${m.text()}`);
    });
    p.on('requestfailed', (r) => failed.push(`${r.url()} ${r.failure()?.errorText}`));
    p.on('response', (r) => {
      if (r.status() >= 400) bad.push(`${r.status()} ${r.url()}`);
      const type = r.headers()['content-type'] ?? '';
      if (r.request().resourceType() !== 'document' && type.includes('text/html')) bad.push(`HTML for a file ${r.url()}`);
    });
  };
  watch(page);

  /** The scene on top, by what it holds (class names are minified). */
  const top = (p = page) =>
    p.evaluate(() => {
      const sv = window.__sv;
      const t = sv?.top();
      if (!t) return 'none';
      const rows = t.menu?.rows?.map((r) => r.text.content.map((x) => x.text).join('')) ?? [];
      let kind = '?';
      if (t === sv.flow.current) kind = 'GameScene';
      else if (t.livesCounter) kind = 'TitleScene';
      else if (t.onGo && t.prompt) kind = 'BriefingScene';
      else if (t.sparks) kind = 'SupervillainedScene';
      else if (t.stars && t.bonus) kind = 'LevelEndScene';
      else if (t.msg && t.score && t.menu) kind = 'GameOverScene';
      else if (t.help && t.menu) kind = 'ControlsScene';
      else if (rows[0] === 'RESUME') kind = 'PauseScene';
      else if (rows.includes('YES') && rows.includes('NO')) kind = 'ConfirmScene';
      else if (rows.includes('CONTROLS') && rows.includes('BACK')) kind = 'OptionsScene';
      else if (t.heading && t.text && t.onBack && !t.menu) kind = 'GoodbyeScene';
      const name = t.constructor.name;
      return /Scene$/.test(name) && name !== kind ? `MISMATCH ${name} vs ${kind}` : kind;
    });
  const until = async (kind, timeout = 15000, extra = null) => {
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      if ((await top()) === kind && (!extra || (await page.evaluate(extra)))) return true;
      await wait(50);
    }
    return false;
  };
  const rows = () => page.evaluate(() => window.__sv.top().menu.rows.map((r) => r.text.content.map((x) => x.text).join('')));
  /** A text of the scene on top (a PixelText member), as it reads. */
  const text = (member, k = null) =>
    page.evaluate(
      ([m, i]) => {
        const t = window.__sv.top()[m];
        const one = i === null ? t : t[i];
        return one.content.map((x) => x.text).join('');
      },
      [member, k],
    );
  const press = async (key, times = 1) => {
    for (let k = 0; k < times; k++) {
      await page.keyboard.press(key);
      await wait(120);
    }
  };
  const shot = async (name) => {
    if (SHOTS) await page.screenshot({ path: join(SHOTS, `${name}.png`) });
  };
  const svback = () => page.evaluate(() => window.dispatchEvent(new Event('svback')));
  const WALK_CONTROLS = ['SWIPE UP: OFF', 'SWIPE DOWN: OFF', 'DOUBLE TAP: BARK', 'RUN: PUSH STICK', 'BUTTONS: RIGHT HAND', 'DEFAULTS', 'BACK'];
  const checkControls = async (from) => {
    check((await top()) === 'ControlsScene', `CONTROLS opens from ${from}`);
    const r = await rows();
    check(JSON.stringify(r) === JSON.stringify(WALK_CONTROLS), `CONTROLS (${from}): the walk's alone: ${r.join(' / ')}`);
    const help = await text('help');
    check(!/SWORD|SHIELD|SWITCH|KNIGHT/.test(help), `CONTROLS (${from}): no knight in the help (${help.replace(/\n+/g, ' | ')})`);
  };

  // The title.
  await page.goto(url);
  check(await until('TitleScene', 30000), 'boots to the title');
  await wait(2500);
  const hook = await page.evaluate(() => Object.keys(window.__sv).sort());
  check(JSON.stringify(hook) === JSON.stringify(['art', 'flow', 'game', 'scene', 'step', 'top', 'world']), `__sv hook: ${hook.join(', ')}`);
  const titleRows = await rows();
  check(JSON.stringify(titleRows) === JSON.stringify(['PLAY', 'OPTIONS', 'QUIT']), `title rows: ${titleRows.join(' / ')}`);
  const tagOn = (p) =>
    p.evaluate(() => {
      const t = window.__sv.top();
      return { tag: t.tag?.content?.map((x) => x.text).join(''), visible: t.tag?.visible, width: t.tag?.textWidth, w: t.w, lives: t.livesCounter?.visible };
    });
  const tag = await tagOn(page);
  check(tag.tag === 'TEST: THE GREEN ZONE' && tag.visible && tag.lives && tag.width <= tag.w - 4, `the test tag and the lives counter: ${JSON.stringify(tag)}`);
  await shot('title');
  // A window 160 px wide (under DISPLAY.MIN_WIDTH, so the view is 160 px wide): the shorter tag, inside the screen.
  {
    const narrow = await browser.newPage({ viewport: { width: 160, height: 568 }, deviceScaleFactor: 1, hasTouch: true, isMobile: true });
    watch(narrow);
    await narrow.goto(url);
    await narrow.waitForFunction(() => window.__sv?.top()?.livesCounter, null, { timeout: 30000 });
    await wait(1500);
    const t = await tagOn(narrow);
    check(t.w === 160 && t.tag === 'TEST: GREEN ZONE' && t.width <= t.w - 4, `a 160 px screen: the tag fits (${JSON.stringify(t)})`);
    if (SHOTS) await narrow.screenshot({ path: join(SHOTS, 'title-narrow.png') });
    await narrow.close();
  }

  // The full game's debug URL parameters do nothing.
  for (const q of ['?story=7.3', '?skip=game', '?auto=1', '?debug=sprites&char=jack', '?as=bagnaskiz&level=2']) {
    await page.goto(`${url}${q}`);
    const ok = await until('TitleScene', 30000);
    await wait(800);
    const t = await top();
    check(ok && t === 'TitleScene', `${q} ignored: the title (${t})`);
  }
  await page.goto(url);
  await until('TitleScene', 30000);
  await wait(1500);

  // OPTIONS: the walk's rows only; CONTROLS the walk's; ART switches the bank (both ship the Green Zone).
  await page.evaluate(() => window.__sv.top().actions.options());
  await wait(600);
  check((await top()) === 'OptionsScene', 'OPTIONS opens');
  const optionRows = await rows();
  check(
    JSON.stringify(optionRows) === JSON.stringify(['SOUND: ON', 'MUSIC: 70%', 'SOUNDS: 70%', 'CONTROLS', 'ART: NEW (TEST)', 'WORLD: FLAT', 'LANDSCAPE: ON', 'BACK']),
    `OPTIONS rows: ${optionRows.join(' / ')}`,
  );
  await shot('options');
  await press('ArrowDown', 3);
  await press('Enter');
  await wait(500);
  await checkControls('OPTIONS');
  await shot('controls');
  await svback();
  await wait(400);
  check((await top()) === 'OptionsScene', 'Back closes CONTROLS');
  await press('ArrowDown');
  await press('Enter');
  await wait(300);
  check((await rows()).includes('ART: CURRENT'), 'ART toggles to CURRENT');
  await press('Escape');
  check(await until('TitleScene', 15000, () => window.__sv.art().bank === 'current'), 'leaving OPTIONS: the title in the classic art');
  await wait(1500);
  const artCurrent = await page.evaluate(() => window.__sv.art());
  check(artCurrent.loadedZones.join(',') === 'ch01_greenzone' && artCurrent.warnings.length === 0, `current bank: the Green Zone zone alone (${JSON.stringify(artCurrent)})`);
  await shot('title-art-current');
  await page.evaluate(() => window.__sv.top().actions.options());
  await wait(500);
  await press('ArrowDown', 4);
  await press('Enter');
  await wait(200);
  await press('Escape');
  check(await until('TitleScene', 15000, () => window.__sv.art().bank === 'new'), 'ART back to vibrant, the title again');
  await wait(1500);
  const artNew = await page.evaluate(() => window.__sv.art());
  check(artNew.loadedZones.join(',') === 'ch01_greenzone' && artNew.warnings.length === 0, `vibrant bank: the Green Zone zone alone (${JSON.stringify(artNew)})`);
  await shot('title-art-new');

  // PLAY (selected first) → the briefing → the walk.
  await press('Enter');
  check(await until('BriefingScene'), 'PLAY opens the briefing');
  await wait(1500);
  await shot('briefing');
  await page.touchscreen.tap(200, 500);
  await wait(400);
  await page.touchscreen.tap(200, 500);
  check(await until('GameScene', 15000, () => window.__sv.scene().active), 'the walk starts');
  await page.keyboard.down('KeyW');
  await wait(1200);
  await page.keyboard.up('KeyW');
  await wait(300);
  await shot('walk');

  // The pause: its rows, CONTROLS, RESTART and QUIT TO TITLE ask first; Escape resumes.
  await press('Escape');
  await wait(400);
  check((await top()) === 'PauseScene', 'Escape pauses the walk');
  const pauseRows = await rows();
  check(
    JSON.stringify(pauseRows) === JSON.stringify(['RESUME', 'RESTART', 'SOUND: ON', 'MUSIC: 70%', 'SOUNDS: 70%', 'CONTROLS', 'QUIT TO TITLE']),
    `pause rows: ${pauseRows.join(' / ')}`,
  );
  await shot('pause');
  await press('ArrowDown', 5);
  await press('Enter');
  await wait(500);
  await checkControls('the pause');
  await svback();
  await wait(400);
  check((await top()) === 'PauseScene', 'Back: CONTROLS back to the pause');
  await press('ArrowUp', 4);
  await press('Enter');
  await wait(400);
  check((await top()) === 'ConfirmScene', 'RESTART asks first');
  await press('Escape');
  await wait(300);
  check((await top()) === 'PauseScene', 'NO (Escape): back to the pause');
  await press('ArrowDown', 5);
  await press('Enter');
  await wait(400);
  check((await top()) === 'ConfirmScene', 'QUIT TO TITLE asks first');
  await press('Escape');
  await wait(300);
  await press('Escape');
  await wait(400);
  check((await top()) === 'GameScene', 'Escape resumes');

  // Android Back pauses, then resumes; the app sent to the background (blur) pauses.
  await svback();
  await wait(400);
  const backPause = await top();
  await svback();
  await wait(400);
  const backResume = await top();
  check(backPause === 'PauseScene' && backResume === 'GameScene', `Back pauses (${backPause}) and resumes (${backResume})`);
  await page.evaluate(() => window.dispatchEvent(new Event('blur')));
  await wait(400);
  const blurTop = await top();
  check(blurTop === 'PauseScene', `the app to the background (blur) pauses (${blurTop})`);
  await press('Escape');
  await wait(400);

  // The band's ambush (Jack and Watson): voices, NOW!, the rush, to the end.
  const phase = () => page.evaluate(() => window.__sv.scene().debugState().ambush);
  await page.evaluate(() => window.__sv.scene().teleport(58.9, 57.5));
  await wait(1500);
  await page.evaluate(() => window.__sv.scene().teleport(51.1, 48.6));
  await wait(2000);
  await page.keyboard.down('KeyW');
  for (let k = 0; k < 60 && (await phase()) === 'voices'; k++) await wait(50);
  await page.keyboard.up('KeyW');
  await wait(450);
  await shot('ambush-rush');
  for (let k = 0; k < 200 && (await phase()) !== 'done'; k++) await wait(50);
  check((await phase()) === 'done', `the ambush plays to the end (${await phase()})`);

  // The exit: the supervillained snap, then Level End: RETRY and TITLE, the run's coins alone.
  await page.evaluate(() => {
    const s = window.__sv.scene();
    s.player.invulnerable = 99;
    s.rules.stats.coins = 10;
    s.teleport(s.map.exit.x + 1.2, s.map.exit.y + 1.2);
  });
  await page.keyboard.down('KeyW');
  await wait(700);
  await page.keyboard.up('KeyW');
  check(await until('SupervillainedScene'), 'the exit: the supervillained snap');
  check(await until('LevelEndScene'), 'then Level End');
  await wait(4200);
  const endRows = await rows();
  check(JSON.stringify(endRows) === JSON.stringify(['RETRY', 'TITLE']), `Level End rows: ${endRows.join(' / ')}`);
  const coins = await text('lines', 3);
  check(/^COINS\s+10$/.test(coins), `Level End: the run's coins, no total (${coins})`);
  await shot('level-end');
  await press('Enter');
  await wait(400);
  check((await top()) === 'ConfirmScene', 'RETRY asks first');
  const retryAsk = await text('text');
  check(!/COIN/.test(retryAsk), `RETRY's question does not mention coins (${retryAsk})`);
  await press('Escape');
  await wait(300);
  await press('ArrowDown');
  await press('Enter');
  await wait(400);
  check((await top()) === 'ConfirmScene', 'TITLE asks first');
  await press('Escape');
  await wait(300);
  check((await top()) === 'LevelEndScene', 'NO: back to Level End');

  // RETRY (YES), then starving twice: Game Over.
  await press('ArrowUp');
  await press('Enter');
  await wait(300);
  await press('ArrowUp');
  await press('Enter');
  check(await until('GameScene', 15000, () => window.__sv.scene().active && window.__sv.scene().rules.stats.time < 2), 'RETRY, YES: the walk again');
  await wait(500);
  for (let k = 0; k < 2; k++) {
    await page.evaluate(() => {
      const s = window.__sv.scene();
      s.player.invulnerable = 0;
      s.rules.hunger.value = 0.01;
    });
    await wait(900);
  }
  check(await until('GameOverScene'), `starving twice: Game Over (${await top()})`);
  await wait(1500);
  const overRows = await rows();
  check(JSON.stringify(overRows) === JSON.stringify(['RETRY', 'QUIT TO TITLE']), `Game Over rows: ${overRows.join(' / ')}`);
  await shot('game-over');

  // QUIT TO TITLE (YES); Back on the title is QUIT (a goodbye in a browser).
  await press('ArrowDown');
  await press('Enter');
  await wait(300);
  await press('ArrowUp');
  await press('Enter');
  check(await until('TitleScene'), 'QUIT TO TITLE, YES: the title');
  await wait(1200);
  await svback();
  await wait(500);
  const quitTop = await top();
  check(quitTop === 'GoodbyeScene', `Back on the title: QUIT (${quitTop})`);
  await wait(1000);

  check(errors.length === 0, `no page errors${errors.length ? `: ${errors.join(' | ')}` : ''}`);
  check(failed.length === 0, `no failed request${failed.length ? `: ${failed.join(' | ')}` : ''}`);
  check(bad.length === 0, `no response of 400 or more, no HTML for a file${bad.length ? `: ${bad.join(' | ')}` : ''}`);
  check(warnings.length === 0, `no missing texture or art warning${warnings.length ? `: ${warnings.join(' | ')}` : ''}`);
  await page.close();
} catch (err) {
  console.error(err);
  failures++;
} finally {
  await browser.close();
  server.close();
  if (temporary) rmSync(temporary, { recursive: true, force: true });
}
console.log(failures ? `${failures} failure(s)` : 'all ok');
process.exit(failures ? 1 : 0);
