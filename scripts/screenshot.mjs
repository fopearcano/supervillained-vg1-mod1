/**
 * Verification screenshots with Playwright.
 *
 *   npm run screens -- <scenario...>        (default: all scenarios)
 *
 * Starts a Vite dev server, opens the game in a phone-sized viewport, drives it through the
 * debug hook `window.__sv`, and writes PNGs to docs/screens/.
 *
 *   SV_ART=new npm run screens -- m1          the same scenarios in OPTIONS > ART: NEW (TEST)
 *                                             (the vibrant environment art), in docs/screens/art-new/
 *   SV_LANDSCAPE=1 npm run screens -- m1      the same on a phone held sideways (OPTIONS > LANDSCAPE),
 *                                             in docs/screens/landscape/ (860 x 400; taps and drags are
 *                                             placed in proportion to the window)
 *   SV_LANDSCAPE=1 SV_VIEWPORT=915x412 ...     another window (CSS px; device scale 2), in its own
 *                                             folder: docs/screens/landscape/915x412/ (a window wider
 *                                             than tall goes under landscape/ with or without SV_LANDSCAPE)
 */
import { spawn } from 'node:child_process';
import { mkdirSync } from 'node:fs';
import { chromium, devices } from 'playwright';

const PORT = Number(process.env.SV_PORT ?? 5199); // SV_PORT: run two checks side by side
// SV_ART=new: the vibrant environment bank (OPTIONS > ART, a test option), kept apart.
const ART = process.env.SV_ART === 'new' ? 'new' : null;
// SV_LANDSCAPE=1: a phone held sideways (OPTIONS > LANDSCAPE, on by default), kept apart.
const LANDSCAPE = process.env.SV_LANDSCAPE === '1';
// SV_VIEWPORT=915x412: another window size (CSS px), e.g. a real phone held sideways.
const SIZE = /^(\d+)x(\d+)$/.exec(process.env.SV_VIEWPORT ?? '');
// Every setting has its own folder, so no run writes over the committed upright set: a window
// wider than tall under landscape/, another window size in a folder of its own, the vibrant art in art-new/.
const OUT = [
  'docs/screens',
  LANDSCAPE || (SIZE && Number(SIZE[1]) > Number(SIZE[2])) ? 'landscape' : null,
  SIZE ? SIZE[0] : null,
  ART ? 'art-new' : null,
]
  .filter(Boolean)
  .join('/');
/** The address with the chosen art bank, if one was asked for. */
const withArt = (query) => (ART ? `${query}${query.includes('?') ? '&' : '?'}art=${ART}` : query);
const VIEWPORT = SIZE
  ? { width: Number(SIZE[1]), height: Number(SIZE[2]) }
  : LANDSCAPE
    ? { width: 860, height: 400 }
    : { width: 400, height: 860 };

const wait = (ms) => new Promise((r) => setTimeout(r, ms));

async function startServer() {
  const proc = spawn(process.execPath, ['node_modules/vite/bin/vite.js', '--port', String(PORT), '--strictPort', '--host', '127.0.0.1'], {
    stdio: ['ignore', 'pipe', 'pipe'],
    detached: true,
  });
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('vite did not start')), 30000);
    proc.stdout.on('data', (d) => {
      if (String(d).includes('Local')) {
        clearTimeout(timer);
        resolve();
      }
    });
    proc.on('exit', (code) => reject(new Error(`vite exited ${code}`)));
  });
  return proc;
}

async function openGame(browser, query = '') {
  const page = await browser.newPage({ viewport: VIEWPORT, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
  page.on('console', (m) => {
    if (m.type() === 'error' || m.type() === 'warning') console.log(`[page ${m.type()}] ${m.text()}`);
  });
  page.on('pageerror', (e) => console.log(`[page error] ${e.message}`));
  await page.goto(`http://127.0.0.1:${PORT}/${withArt(query)}`);
  await page.waitForFunction(() => window.__sv && window.__sv.scene(), null, { timeout: 30000 });
  await wait(300);
  return page;
}

/** A little below the middle of the window: (200, 500) upright, as always; sideways, the same place in proportion. */
function middleAt(page) {
  const v = page.viewportSize();
  return v.width > v.height ? [Math.round(v.width / 2), Math.round((v.height * 500) / 860)] : [200, 500];
}

/** A tap a little below the middle of the window (middleAt). */
async function tapMiddle(page) {
  const [x, y] = middleAt(page);
  await page.touchscreen.tap(x, y);
}

/** Where the left thumb goes down on the joystick's side: (110, 640) upright, as always; in proportion sideways. */
function thumbAt(page) {
  const v = page.viewportSize();
  return v.width > v.height ? [Math.round((v.width * 110) / 400), Math.round((v.height * 640) / 860)] : [110, 640];
}

async function holdKeys(page, keys, ms) {
  for (const k of keys) await page.keyboard.down(k);
  await wait(ms);
  for (const k of keys) await page.keyboard.up(k);
}

/** Advances dialogue/cards by pressing Space `n` times. */
async function advance(page, n = 1, gap = 350) {
  for (let k = 0; k < n; k++) {
    await page.keyboard.press('Space');
    await wait(gap);
  }
}

async function storyState(page) {
  return page.evaluate(() => window.__sv.top().debugState?.() ?? window.__sv.top().constructor.name);
}


/** Skips story steps (StoryScene.debugSkip) until the current step is `kind`. */
async function skipTo(page, kind, nth = 1) {
  let seen = 0;
  for (let k = 0; k < 60; k++) {
    const st = await page.evaluate(() => window.__sv.top().debugState?.() ?? null);
    if (!st) return null;
    if (st.step === kind && ++seen >= nth) return st;
    await page.evaluate(() => window.__sv.top().debugSkip());
    await wait(140);
  }
  return null;
}

/** Steers the touch joystick toward a grid point at walking pace for `ms`. */
async function joystickWalk(page, marker, ms, near = 0) {
  // A marker of the stage, or a point {x, y} on it (a waypoint round something in the way); with
  // `near`, the walk stops as soon as he is that close to it.
  const goal = typeof marker === 'string' ? await page.evaluate((m) => window.__sv.top().marker(m), marker) : marker;
  // The joystick's side: (110, 640) upright, the same place in proportion sideways.
  const [cx, cy] = thumbAt(page);
  await page.mouse.move(cx, cy);
  await page.mouse.down();
  for (let t = 0; t < ms; t += 400) {
    const p = await page.evaluate(() => window.__sv.top().debugState().player);
    const dx = goal.x - p.gx;
    const dy = goal.y - p.gy;
    if (near && Math.hypot(dx, dy) < near) break;
    const sx = dx - dy;
    const sy = (dx + dy) / 2;
    const l = Math.hypot(sx, sy) || 1;
    await page.mouse.move(cx + (sx / l) * 25, cy + (sy / l) * 25, { steps: 2 });
    await wait(400);
  }
  await page.mouse.up();
}

const SCENARIOS = {
  /**
   * C2: 7.3 the charge, ridden by the autopilot (Flanders's battalion turning back past the line,
   * Flanders level again at the gallop, the halt on the hillock) and 8.3 "YOU HAVE BEEN SUPERVILLAINED".
   */
  async story7(browser) {
    const page = await openGame(browser, '?story=7.3&auto=1');
    await page.evaluate(() => localStorage.clear());
    // Waits through the cards for the ride, then until it has lasted `seconds` (or is over).
    const rideUntil = async (seconds) => {
      let rode = false;
      for (let k = 0; k < 900; k++) {
        const st = await page.evaluate(() => window.__sv.top().debugState());
        if (st.sub !== '7.3') return;
        if (st.step === 'WalkStep') {
          rode = true;
          if (st.metrics.walkTime >= seconds) return;
        } else if (rode) return;
        await wait(100);
      }
    };
    await rideUntil(6);
    await page.screenshot({ path: `${OUT}/c7-vanguard.png` });
    await rideUntil(26);
    await page.screenshot({ path: `${OUT}/c7-gallop.png` });
    await rideUntil(999);
    await wait(900);
    await page.screenshot({ path: `${OUT}/c7-usurper-turns.png` });
    await page.evaluate(() => window.__sv.flow.story.debugPlay('8.3'));
    await wait(400);
    await skipTo(page, 'WalkStep');
    await page.evaluate(() => {
      const s = window.__sv.top();
      const m = s.marker('4');
      s.player.setPosition(m.x + 1, m.y + 1);
    });
    await wait(600);
    // Skip to the title card (the last card before the final line).
    for (let k = 0; k < 30; k++) {
      const st = await page.evaluate(() => window.__sv.top().debugState());
      if (st.step === 'CardStep' && st.queue === 1) break;
      await page.evaluate(() => window.__sv.top().debugSkip());
      await wait(200);
    }
    await wait(1300);
    await page.screenshot({ path: `${OUT}/c8-supervillained.png` });
    await page.close();
  },

  /**
   * 7.9, the sacks in the burned quarter, played by the autopilot: a looter running for the ships
   * with a sack over his head (c7-sack-runner), then Zampanò carrying one to a post, slowed, the
   * label "[A SACK]" over him (c7-sack-carried).
   */
  async sacks(browser) {
    const page = await openGame(browser, '?story=7.9&auto=1');
    await page.evaluate(() => localStorage.clear());
    const look = () =>
      page.evaluate(() => {
        const s = window.__sv.top();
        const st = s.debugState?.();
        const runners = s.actors ? [...s.actors.keys()].filter((n) => n.startsWith('sackRunner')).length : 0;
        return { sub: st?.sub, runners, carrying: !!s.player && s.player.speedMul < 1 };
      });
    const until = async (ok) => {
      for (let k = 0; k < 900; k++) {
        const l = await look();
        if (l.sub !== '7.9') return null;
        if (ok(l)) return l;
        await wait(100);
      }
      return null;
    };
    if (await until((l) => l.runners > 0)) {
      await wait(700);
      await page.screenshot({ path: `${OUT}/c7-sack-runner.png` });
    }
    if (await until((l) => l.carrying)) {
      await wait(400);
      await page.screenshot({ path: `${OUT}/c7-sack-carried.png` });
    }
    await page.close();
  },

  /** C3: the choice wheel (8.2, the drawings he can leave: locked when he never saw it) and the story menu. */
  async storymenu(browser) {
    const page = await openGame(browser, '?story=8.2');
    await page.evaluate(() => localStorage.clear());
    await skipTo(page, 'AskStep');
    await wait(1500);
    await page.screenshot({ path: `${OUT}/c8-drawing.png` });
    await page.evaluate(() => window.__sv.flow.story.openMenu());
    await wait(900);
    await page.screenshot({ path: `${OUT}/c-story-menu.png` });
    await page.close();
  },

  /** P: a campaign in progress: sub-level picker, the book with icons, a costly choice, the pause menu. */
  async progress(browser) {
    const state = {
      version: 3,
      completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '3.1', '3.2', '3.3', '3.4', '4.1', '4.2', '4.3'],
      meters: { sentiment: 6, supervillained: 30, grace: 75, standing: 50 },
      flags: {},
      book: {
        marvels: ['THE HORSE TRANSPORTS', 'THE GALLEYS', 'THE GREAT SHIPS', 'THE FLEET LEAVING VENICE'],
        items: ['THE WONDERS BOOK'],
        values: [],
        remembered: ['THERE WAS A SHIP, AND IT WAS SINGING.'],
        shards: ['COURAGE: GO ON, EVEN TREMBLING', 'WISDOM: ASK IF IT IS PRUDENT'],
      },
      abilities: ['knight', 'sermon'],
      coins: 0,
      playTime: 0,
      savedAt: null,
      notice: null,
      // The knight's kit found in the errands so far (one missed, 3.2's surcoat) and the treats.
      kit: { found: ['pennon', 'spurs', 'lance', 'saddle', 'coif'] },
      belly: { treats: 212, poops: 7, shooed: 3, digestion: 40 },
    };
    const page = await openGame(browser, '');
    await page.evaluate((st) => localStorage.setItem('supervillained:story', JSON.stringify(st)), state);
    // The title with a saved story: CONTINUE shows where it goes; then OPTIONS.
    await page.evaluate(() => window.__sv.flow.toTitle());
    await wait(1600);
    await page.screenshot({ path: `${OUT}/p-title.png` });
    // CONTINUE is selected; OPTIONS is two rows down (COUCH between them).
    for (let k = 0; k < 2; k++) {
      await page.keyboard.press('ArrowDown');
      await wait(80);
    }
    await page.keyboard.press('Enter');
    await wait(700);
    await page.screenshot({ path: `${OUT}/p-options.png` });
    await page.evaluate(() => window.__sv.flow.story.openMenu());
    await wait(700);
    await page.screenshot({ path: `${OUT}/p-story-menu.png` });
    // Story menu → level 5 (CONTINUE, 1, 2, 3, 4, 5): the sub-level picker.
    for (let k = 0; k < 5; k++) {
      await page.keyboard.press('ArrowDown');
      await wait(80);
    }
    await page.keyboard.press('Enter');
    await wait(1400);
    await page.screenshot({ path: `${OUT}/p-chapter.png` });
    // 5.1 with little Sentiment: speaking up is locked.
    await page.evaluate(() => window.__sv.flow.story.debugPlay('5.1'));
    await wait(300);
    await skipTo(page, 'AskStep');
    await wait(1500);
    await page.screenshot({ path: `${OUT}/p-costly-choice.png` });
    await page.keyboard.press('Escape');
    await wait(500);
    await page.screenshot({ path: `${OUT}/p-pause.png` });
    // Pause: RESUME, RESTART, SKIP, BOOK.
    for (let k = 0; k < 3; k++) {
      await page.keyboard.press('ArrowDown');
      await wait(80);
    }
    await page.keyboard.press('Enter');
    await wait(600);
    await page.screenshot({ path: `${OUT}/p-book.png` });
    await page.keyboard.press('Enter');
    await wait(400);
    await page.screenshot({ path: `${OUT}/p-book-2.png` });
    // The ending card with the Grace and Standing lines.
    await page.evaluate(() => window.__sv.flow.story.showEnding());
    await wait(800);
    await page.screenshot({ path: `${OUT}/p-ending.png` });
    await page.close();
  },

  /**
   * BAND: Zampano's One-Dog Band. The 8.2 study with the radiator (its pink note), the Wonders
   * Book's band page from the pause menu (three found, locked pads naming their level), then a
   * campaign with every instrument and the radiator: the funk loop playing.
   */
  async band(browser) {
    const save = (band) => ({
      version: 3,
      completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '3.1', '3.2', '3.3', '3.4', '4.1', '4.2', '4.3', '5.1', '5.2', '5.3', '5.4', '5.5'],
      meters: { sentiment: 40, supervillained: 50, grace: 70, standing: 55 },
      flags: {},
      book: { marvels: ['THE GALLEYS', 'THE GREAT SHIPS'], items: ['THE WONDERS BOOK'], values: [], remembered: [], shards: [] },
      band,
      abilities: ['knight', 'sermon'],
      coins: 0,
      playTime: 0,
      savedAt: null,
      notice: null,
    });
    const page = await openGame(browser, '');
    const load = async (band) => {
      await page.evaluate((st) => localStorage.setItem('supervillained:story', JSON.stringify(st)), save(band));
      await page.reload();
      await page.waitForFunction(() => window.__sv && window.__sv.scene(), null, { timeout: 30000 });
      await wait(300);
    };
    await load({ found: ['echo-bucket', 'last-chalk', 'mail-rings'], radiator: false });
    await page.evaluate(() => {
      window.__sv.flow.story.openMenu();
      window.__sv.flow.story.debugPlay('8.2');
    });
    await wait(600);
    await skipTo(page, 'WalkStep');
    await wait(1500);
    await page.screenshot({ path: `${OUT}/band-radiator.png` });
    // Pause: RESUME, RESTART, SKIP, BOOK; then the band's page (the last spread).
    await page.keyboard.press('Escape');
    await wait(500);
    for (let k = 0; k < 3; k++) {
      await page.keyboard.press('ArrowDown');
      await wait(80);
    }
    await page.keyboard.press('Enter');
    await wait(600);
    await page.evaluate(() => {
      const b = window.__sv.top();
      b.turn(b.spreads - 1);
    });
    await wait(500);
    await page.screenshot({ path: `${OUT}/band-book.png` });
    // Every instrument and the radiator: PLAY.
    await load({ found: ['echo-bucket', 'squeak-pulley', 'silver-trumpet', 'last-chalk', 'campaign-pot', 'mail-rings'], radiator: true });
    await page.evaluate(() => {
      window.__sv.flow.story.openBook();
      const b = window.__sv.top();
      b.turn(b.spreads - 1);
    });
    await wait(500);
    await page.evaluate(() => {
      const p = window.__sv.top().band;
      p.press(p.play);
    });
    await wait(1300);
    await page.screenshot({ path: `${OUT}/band-finale.png` });
    await page.evaluate(() => {
      const p = window.__sv.top().band;
      p.press(p.play);
    });
    await page.close();
  },

  /** C1: Level 1 of the story (1.1 the bucket on his head → the walk to the ivy gate → the slap → under the gate). */
  async story1(browser) {
    const page = await openGame(browser, '?story=1.1');
    await page.evaluate(() => localStorage.clear());
    await wait(2600);
    await page.screenshot({ path: `${OUT}/c1-bucket.png` });
    await skipTo(page, 'WalkStep');
    // Part of the way: the ivy gate ahead, its name over it.
    // From the park by the sandpit: through the gap in the hedge, up the lawn's path, to the gate.
    await joystickWalk(page, { x: 15.5, y: 12.5 }, 800);
    await page.screenshot({ path: `${OUT}/c1-walk.png` });
    await joystickWalk(page, { x: 15.5, y: 12.5 }, 12000, 0.6);
    await joystickWalk(page, { x: 12.5, y: 10.5 }, 6000, 0.6);
    await joystickWalk(page, '6', 12000);
    console.log('after walk', JSON.stringify(await storyState(page)));
    // After the slap: Confusione's lines.
    await wait(1200);
    await page.screenshot({ path: `${OUT}/c1-slap.png` });
    await advance(page, 2);
    await wait(900);
    await page.screenshot({ path: `${OUT}/c1-lawn.png` });
    // "GO HOME": he goes through the ivy gate, under its arch (shot as he passes).
    for (let k = 0; k < 40; k++) {
      const st = await storyState(page);
      if (st.sub !== '1.1' || (st.player && st.player.gy < 6.85)) break;
      if (st.step === 'SayStep' || st.step === 'CardStep') await advance(page, 1, 250);
      else await wait(60);
    }
    await page.screenshot({ path: `${OUT}/c1-gate.png` });
    console.log('end', JSON.stringify(await storyState(page)));
    await page.close();
  },

  /** The title's COUCH card: a saved story half way through, and a fresh one. */
  async couch(browser) {
    const ids = ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '3.1', '3.2', '3.3', '3.4', '4.1', '4.2', '4.3'];
    const story = {
      version: 3,
      completed: ids,
      meters: { sentiment: 45, supervillained: 64, grace: 59, standing: 55 },
      flags: {},
      book: { marvels: ['a', 'b', 'c', 'd', 'e'], items: ['x', 'y'], values: ['v1', 'v2', 'v3'], remembered: [], shards: ['s'] },
      abilities: ['knight'],
      coins: 120,
      playTime: 3905,
      savedAt: Date.now() - 3600e3,
      notice: null,
    };
    for (const [name, save] of [['p-couch', story], ['p-couch-new', null]]) {
      const page = await openGame(browser, '');
      await page.evaluate((s) => {
        if (s) {
          localStorage.setItem('supervillained:story', JSON.stringify(s));
          localStorage.setItem('supervillained:records', JSON.stringify({ level1: { score: 4280, stars: 5, time: 41 } }));
        } else localStorage.clear();
        window.__sv.flow.toTitle();
      }, save);
      await wait(1200);
      await page.evaluate(() => window.__sv.top().actions.couch());
      await wait(500);
      await page.screenshot({ path: `${OUT}/${name}.png` });
      await page.close();
    }
  },

  /** A save from before the Fourth Crusade rewrite: CONTINUE shows the one-time notice, then the story resumes. */
  async migration(browser) {
    const v1 = {
      version: 1,
      completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '2.4', '2.5', '3.1'],
      meters: { commozione: 45, supervillain: 60, grace: 50, standing: 55 },
      flags: { pawOffered: true },
      book: { marvels: ['THE DROMONS'], items: ['A RELIC'], values: ['Forms matter'], remembered: [], shards: ['A FLEET BOUGHT ON CREDIT'] },
      abilities: ['cross', 'knight', 'sermon'],
      coins: 40,
      playTime: 2400,
      savedAt: Date.now() - 86400e3,
    };
    const page = await openGame(browser, '');
    await page.evaluate((s) => {
      localStorage.clear();
      localStorage.setItem('supervillained:story', JSON.stringify(s));
      window.__sv.flow.toTitle();
    }, v1);
    await wait(1400);
    await page.screenshot({ path: `${OUT}/p-migrated-title.png` });
    await page.evaluate(() => window.__sv.flow.story.continueGame());
    await wait(1400);
    await page.screenshot({ path: `${OUT}/p-migrated-notice.png` });
    const saved = await page.evaluate(() => ({
      story: JSON.parse(localStorage.getItem('supervillained:story')),
      backup: JSON.parse(localStorage.getItem('supervillained:story-v1-backup')),
    }));
    console.log('migrated:', JSON.stringify({ version: saved.story.version, completed: saved.story.completed, notice: saved.story.notice, abilities: saved.story.abilities, backupVersion: saved.backup?.version }));
    await page.keyboard.press('Enter');
    await wait(1600);
    console.log('after notice:', await page.evaluate(() => window.__sv.top().constructor.name));
    await page.screenshot({ path: `${OUT}/p-migrated-continue.png` });
    await page.close();
  },

  /** A save from before Level 1 was rewritten (version 2): the one-time notice, then 1.2 to replay. */
  async migration2(browser) {
    const v2 = {
      version: 2,
      completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '2.4', '3.1'],
      meters: { commozione: 33, supervillain: 41, grace: 64, standing: 47 },
      flags: { pawOffered: true, santinaBall: 'performed' },
      book: { marvels: ['THE GALLEYS'], items: ['MERAVIGLIA, THE BOOK OF MARVELS'], values: [], remembered: ['AND A DOG DREAMS LECTURES.'], shards: ['A FLEET BOUGHT ON CREDIT'] },
      abilities: ['cross', 'knight'],
      coins: 21,
      playTime: 5400,
      savedAt: Date.now() - 86400e3,
      notice: null,
    };
    const page = await openGame(browser, '');
    await page.evaluate((s) => {
      localStorage.clear();
      localStorage.setItem('supervillained:story', JSON.stringify(s));
      window.__sv.flow.toTitle();
    }, v2);
    await wait(1400);
    await page.evaluate(() => window.__sv.flow.story.continueGame());
    await wait(1400);
    await page.screenshot({ path: `${OUT}/p-migrated2-notice.png` });
    const saved = await page.evaluate(() => JSON.parse(localStorage.getItem('supervillained:story')));
    console.log('migrated v2:', JSON.stringify({ version: saved.version, completed: saved.completed, meters: saved.meters, abilities: saved.abilities, items: saved.book.items }));
    await page.close();
  },

  /** The period words coloured in the dialogue box (7.1: Niketas on those of the West). */
  async words(browser) {
    const page = await openGame(browser, '?story=7.1');
    await page.evaluate(() => localStorage.clear());
    for (let k = 0; k < 80; k++) {
      const line = await page.evaluate(() => window.__sv.top().dialogue?.full ?? '');
      if (line.includes('THOSE OF THE WEST')) break;
      await page.evaluate(() => window.__sv.top().debugSkip());
      await wait(150);
    }
    await wait(4500);
    await page.screenshot({ path: `${OUT}/c7-period-words.png` });
    await page.close();
  },

  /**
   * Fighting with the touch controls (2.3, the sparring): a swipe up over the buttons (SWORD), a
   * swipe down (SHIELD), a squire's swing coming (the ring), the switcher, and the left-hand layout.
   */
  async fight(browser) {
    const page = await openGame(browser, '?story=2.3');
    await page.evaluate(() => {
      localStorage.clear();
      window.__sv.game.input.usingTouch = true;
    });
    const st = await skipTo(page, 'WalkStep', 4);
    console.log('sparring:', JSON.stringify(st && st.player));
    // (The skipped walks left him at the start: put him where the charge ends, among the squires.)
    await page.evaluate(() => {
      const s = window.__sv.top();
      s.player.setPosition(8.5, 10.5);
      s.world.snapCamera();
    });
    await wait(500);
    // Logical px → page px.
    const box = await page.evaluate(() => {
      const r = window.__sv.game.canvas.getBoundingClientRect();
      return { x: r.left, y: r.top, k: r.width / window.__sv.game.width };
    });
    const at = (x, y) => [box.x + x * box.k, box.y + y * box.k];
    const zone = await page.evaluate(() => window.__sv.game.input.gestureZone);
    const swipe = async (dir) => {
      const [x, y] = at(zone.x + zone.w / 2, zone.y + zone.h * 0.45);
      await page.mouse.move(x, y);
      await page.mouse.down();
      await page.mouse.move(x, y + dir * 70, { steps: 4 });
      await page.mouse.up();
    };
    await swipe(-1);
    await wait(60);
    await page.screenshot({ path: `${OUT}/f-swipe-sword.png` });
    console.log('gesture:', JSON.stringify(await page.evaluate(() => window.__sv.game.input.lastGesture)));
    await wait(700);
    await swipe(1);
    await wait(150);
    await page.screenshot({ path: `${OUT}/f-swipe-shield.png` });
    // Wait for a squire's swing to come (the red ring filling under him).
    for (let k = 0; k < 40; k++) {
      const winding = await page.evaluate(() => window.__sv.top().current?.combat?.foes.some((a) => a.foe && a.foe.windup > 0 && a.foe.windup < 0.3));
      if (winding) break;
      await wait(60);
    }
    await page.screenshot({ path: `${OUT}/f-ring.png` });
    // The switcher: SWORD → SHIELD.
    const sw = await page.evaluate(() => {
      const b = window.__sv.game.input.buttons.get('switch');
      return { x: b.x, y: b.y, enabled: b.enabled };
    });
    await page.touchscreen.tap(...at(sw.x, sw.y));
    await wait(250);
    console.log('switcher', JSON.stringify(sw), 'mode now', await page.evaluate(() => window.__sv.top().actionMode));
    await page.screenshot({ path: `${OUT}/f-switcher.png` });
    // Left hand: the buttons and the gestures move to the left, the joystick to the right.
    await page.evaluate(() => window.__sv.game.updateSettings((s) => (s.controls.hand = 'left')));
    await wait(400);
    await page.screenshot({ path: `${OUT}/f-left-hand.png` });
    console.log('fight state', JSON.stringify(await page.evaluate(() => {
      const c = window.__sv.top().current?.combat;
      return c ? { health: c.health, routed: c.routed, foes: c.foes.map((a) => a.foe && +a.foe.hp.toFixed(1)) } : null;
    })));
    await page.close();
  },

  /**
   * Jack's cut-off (systems/combat/cutOff.ts) in the 4.1 errand, flat and in the curved world:
   * the red lane filling in his run-up, the dash down it, and Jack winded after a miss (Zampanò
   * put out of the lane in the run-up).
   */
  async cutoff(browser) {
    for (const world of ['flat', 'curved']) {
      const page = await openGame(browser, `?story=4.1&world=${world}`);
      await page.evaluate(() => localStorage.clear());
      await skipTo(page, 'WalkStep');
      const jack = () =>
        page.evaluate(() => {
          const a = window.__sv.top().current?.combat?.foes.find((x) => x.foe?.rush);
          return a ? { x: a.gx, y: a.gy, phase: a.foe.rush.phase, t: a.foe.rush.t, lane: a.foe.rush.lane } : null;
        });
      // Stand 3.3 tiles from Jack on open ground, somewhere he can cut across.
      const place = () => page.evaluate(() => {
        const s = window.__sv.top();
        const a = s.current.combat.foes.find((x) => x.foe?.rush);
        const map = s.world.map;
        for (let k = 0; k < 16; k++) {
          const ang = (k / 16) * Math.PI * 2;
          const x = a.gx + Math.cos(ang) * 3.3;
          const y = a.gy + Math.sin(ang) * 3.3;
          if (map.isWalkable(Math.floor(x), Math.floor(y)) && !map.circleBlocked(x, y, 0.4)) {
            s.player.setPosition(x, y);
            s.world.snapCamera();
            return { x, y };
          }
        }
        return null;
      });
      console.log(`cutoff ${world}: Zampanò at`, JSON.stringify(await place()));
      const until = async (ok, tries = 120) => {
        for (let k = 0; k < tries; k++) {
          const j = await jack();
          if (j && ok(j)) return j;
          await wait(40);
        }
        return null;
      };
      const half = await until((j) => j.phase === 'windup' && j.t < 0.5);
      console.log(`cutoff ${world}: run-up`, JSON.stringify(half && { phase: half.phase, lane: half.lane }));
      await page.screenshot({ path: `${OUT}/cutoff-${world}-lane.png` });
      // Step out of the lane while it fills: he dashes past into nothing.
      if (half) {
        await page.evaluate((l) => {
          const s = window.__sv.top();
          const p = s.player;
          const dx = l.to.x - l.from.x;
          const dy = l.to.y - l.from.y;
          const len = Math.hypot(dx, dy) || 1;
          const map = s.world.map;
          for (const k of [1, -1]) {
            const x = p.gx - (dy / len) * 1.6 * k;
            const y = p.gy + (dx / len) * 1.6 * k;
            if (map.isWalkable(Math.floor(x), Math.floor(y)) && !map.circleBlocked(x, y, 0.4)) {
              p.setPosition(x, y);
              return;
            }
          }
        }, half.lane);
      }
      const dash = await until((j) => j.phase === 'run');
      console.log(`cutoff ${world}: run`, JSON.stringify(dash && { x: +dash.x.toFixed(2), y: +dash.y.toFixed(2) }));
      await wait(150);
      await page.screenshot({ path: `${OUT}/cutoff-${world}-run.png` });
      const winded = await until((j) => j.phase === 'winded', 200);
      console.log(`cutoff ${world}: winded`, !!winded);
      await wait(300);
      await page.screenshot({ path: `${OUT}/cutoff-${world}-winded.png` });
      console.log(`cutoff ${world}: fight`, JSON.stringify(await page.evaluate(() => {
        const c = window.__sv.top().current?.combat;
        return c ? { health: c.health, routed: c.routed } : null;
      })));
      await page.close();
    }
  },

  /**
   * Watson's dirty trick (systems/combat/dirtyTrick.ts) in the 4.3 errand, flat, curved and on the
   * globe: the orange ring at the spot as he sets off (go), filling as he squats, the pile left
   * alone with its ring, Zampanò stepping in it (YUCK!), and a bark in the squat (stopped).
   * Played by steps with the loop stopped.
   */
  async trick(browser) {
    const S = `(() => {
      const s = window.__sv.top();
      let c = s.current;
      while (c && c.constructor.name === 'ResumeStep') c = c.inner;
      const cb = c && c.combat;
      const w = cb && cb.foes.find((a) => a.foe && a.foe.trick);
      return { s, cb, w, p: s.player };
    })()`;
    for (const world of ['flat', 'curved', 'globe']) {
      const page = await openGame(browser, `?story=4.3&world=${world}`);
      const ev = (fn, arg) => page.evaluate(fn, arg);
      const steps = (n) => ev((n) => window.__sv.step(n), n);
      const watson = () =>
        ev((S) => {
          const { cb, w } = eval(S);
          return w ? { x: w.gx, y: w.gy, phase: w.foe.trick.phase, t: w.foe.trick.t, spot: w.foe.trick.spot, target: w.foe.trick.target, piles: cb.pileSpots } : null;
        }, S);
      const until = async (ok, n = 300) => {
        for (let k = 0; k < n; k++) {
          const j = await watson();
          if (j && ok(j)) return j;
          await steps(1);
        }
        return null;
      };
      await ev(() => {
        localStorage.clear();
        window.__sv.game.loop.stop();
      });
      await steps(30);
      for (let k = 0; k < 120 && !(await watson()); k++) {
        await ev(() => window.__sv.top().debugSkip?.());
        await steps(6);
      }
      /** Zampanò 3.6 tiles off Watson, at the first bearing that sets him off. */
      const setOff = async () => {
        for (let k = 0; k < 16; k++) {
          const ok = await ev(
            ([S, k]) => {
              const { s, w, p } = eval(S);
              const map = s.world.map;
              const a = (k / 16) * Math.PI * 2;
              const x = w.gx + Math.cos(a) * 3.6;
              const y = w.gy + Math.sin(a) * 3.6;
              if (!map.isWalkable(Math.floor(x), Math.floor(y)) || map.circleBlocked(x, y, 0.4)) return false;
              p.setPosition(x, y);
              s.world.snapCamera();
              return true;
            },
            [S, k],
          );
          if (ok && (await until((j) => j.phase === 'go', 36))) return true;
        }
        return false;
      };
      console.log(`trick ${world}: sets off`, await setOff());
      await steps(18);
      await page.screenshot({ path: `${OUT}/trick-${world}-go.png` });
      const sq = await until((j) => j.phase === 'squat' && j.t < 0.8);
      console.log(`trick ${world}: squat`, JSON.stringify(sq && sq.spot));
      await page.screenshot({ path: `${OUT}/trick-${world}-squat.png` });
      const dropped = await until((j) => j.piles.length > 0);
      await steps(20);
      await page.screenshot({ path: `${OUT}/trick-${world}-pile.png` });
      if (dropped) {
        // Into the pile from a tile off (no more swings from him meanwhile).
        const pile = dropped.piles[0];
        const put = (dx, dy) =>
          ev(
            ([S, x, y]) => {
              const { s, w, p } = eval(S);
              w.foe.cooldown = 1e9;
              p.setPosition(x, y);
              s.world.snapCamera();
            },
            [S, pile.x + dx, pile.y + dy],
          );
        // A tile off until his "OOPS, MAN." has gone (TRICK.LINE_GAP), then in.
        await put(1, 0);
        await steps(60);
        await put(0.3, 0);
        await steps(6);
        await page.screenshot({ path: `${OUT}/trick-${world}-yuck.png` });
        // A bark in the next squat.
        await ev((S) => {
          const { s, w, p } = eval(S);
          const at = s.marker('S');
          p.setPosition(at.x, at.y);
          w.foe.trick.t = 0;
          w.foe.cooldown = 0;
        }, S);
        await steps(4);
        await setOff();
        const again = await until((j) => j.phase === 'squat');
        if (again) {
          await ev((S) => {
            const { w, p } = eval(S);
            const k = w.foe.trick;
            const dx = w.gx - k.target.x;
            const dy = w.gy - k.target.y;
            const l = Math.hypot(dx, dy) || 1;
            p.setPosition(w.gx + (dx / l) * 1.2, w.gy + (dy / l) * 1.2);
            window.__sv.game.input.trigger('bark');
          }, S);
          await steps(8);
        }
        console.log(`trick ${world}: stopped`, JSON.stringify(await watson()));
        await page.screenshot({ path: `${OUT}/trick-${world}-stopped.png` });
      }
      await page.close();
    }
  },

  /**
   * Bagnaskiz's toll (systems/combat/toll.ts) in the dream errands, flat, curved and on the globe:
   * 6.1 mid-take (the violet ring half full, his paw over the store), 2.2 on his way (the ring and
   * the tether from his feet), 7.9 crowned mid-take. Played by steps with the loop stopped.
   */
  async toll(browser) {
    const S = `(() => {
      const s = window.__sv.top();
      let c = s.current;
      while (c && c.constructor.name === 'ResumeStep') c = c.inner;
      const cb = c && c.combat;
      const w = cb && cb.foes.find((a) => a.foe && a.foe.toll);
      return { s, cb, w, p: s.player };
    })()`;
    const SHOTS = [
      ['6.1', 'take', (b) => b.phase === 'take' && b.t < 0.75],
      ['2.2', 'go', (b) => b.phase === 'go'],
      ['7.9', 'crowned', (b) => b.phase === 'take' && b.t < 0.75],
    ];
    for (const world of ['flat', 'curved', 'globe']) {
      for (const [id, shot, ready] of SHOTS) {
        const page = await openGame(browser, `?story=${id}&world=${world}`);
        const ev = (fn, arg) => page.evaluate(fn, arg);
        const steps = (n) => ev((n) => window.__sv.step(n), n);
        const bag = () =>
          ev((S) => {
            const { w } = eval(S);
            return w ? { x: w.gx, y: w.gy, phase: w.foe.toll.phase, t: w.foe.toll.t, target: w.foe.toll.target } : null;
          }, S);
        const until = async (ok, n = 300) => {
          for (let k = 0; k < n; k++) {
            const b = await bag();
            if (b && ok(b)) return b;
            await steps(1);
          }
          return null;
        };
        await ev(() => {
          localStorage.clear();
          window.__sv.game.loop.stop();
        });
        await steps(30);
        for (let k = 0; k < 120 && !(await bag()); k++) {
          await ev(() => window.__sv.top().debugSkip?.());
          await steps(6);
        }
        // Zampanò 3 tiles off Bagnaskiz, at the first bearing that sets him off (his clock run down).
        let off = false;
        for (let k = 0; k < 16 && !off; k++) {
          const placed = await ev(
            ([S, k]) => {
              const { s, w, p } = eval(S);
              const map = s.world.map;
              const a = (k / 16) * Math.PI * 2;
              const x = w.gx + Math.cos(a) * 3;
              const y = w.gy + Math.sin(a) * 3;
              if (!map.isWalkable(Math.floor(x), Math.floor(y)) || map.circleBlocked(x, y, 0.4)) return false;
              w.foe.toll.t = 0;
              p.setPosition(x, y);
              s.world.snapCamera();
              return true;
            },
            [S, k],
          );
          off = placed && !!(await until((b) => b.phase === 'go', 36));
        }
        if (shot === 'go') await steps(12);
        const b = shot === 'go' ? await bag() : await until(ready);
        console.log(`toll ${id} ${world}: ${shot}`, off, JSON.stringify(b && { phase: b.phase, t: +b.t.toFixed(2) }));
        await page.screenshot({ path: `${OUT}/toll-${id}-${shot}${world === 'flat' ? '' : `-${world}`}.png` });
        await page.close();
      }
    }
  },

  /**
   * The pixel cast and Bagnaskiz's eight directions: the sprite viewer for a few keys, and story
   * scenes with the new faces (2.2 Fulk and the pilgrims, 7.3 the emperor and the axe-men,
   * 7.8 Niketas's doorway), plus 2.3 played as Sbrimbrulòn (?as=).
   */
  async cast(browser) {
    const delivered = ['jack', 'jackKnight', 'watson', 'watsonKnight', 'santina', 'santinaKnight', 'confusione', 'confusioneKnight'];
    for (const key of ['bagnaskiz', 'bagnaskizEmperor', 'bagnaskizMarshal', 'niketas', ...delivered]) {
      const page = await openGame(browser, `?debug=sprites&char=${key}`);
      await wait(900);
      await page.screenshot({ path: `${OUT}/s-${key}.png` });
      await page.close();
    }
    const scenes = [
      ['2.2', 'SayStep', 1, 'c2-fulk'],
      ['7.3', 'SayStep', 2, 'c7-emperor'],
      ['7.8', 'WalkStep', 2, 'c7-doorway'],
      // Aleaume and Jack in arms at the breach.
      ['7.7', 'SayStep', 2, 'c7-breach'],
    ];
    for (const [id, kind, nth, name] of scenes) {
      const page = await openGame(browser, `?story=${id}`);
      await page.evaluate(() => localStorage.clear());
      await skipTo(page, kind, nth);
      await wait(1600);
      await page.screenshot({ path: `${OUT}/${name}.png` });
      await page.close();
    }
    const page = await openGame(browser, '?story=2.3&as=sbrimbrulon');
    await skipTo(page, 'WalkStep', 4);
    await page.evaluate(() => {
      const s = window.__sv.top();
      s.player.setPosition(8.5, 10.5);
      s.world.snapCamera();
    });
    await wait(1500);
    await page.keyboard.press('KeyU');
    await wait(80);
    await page.screenshot({ path: `${OUT}/c2-as-sbrimbrulon.png` });
    console.log('as sbrimbrulon:', await page.evaluate(() => ({ skin: window.__sv.top().player.animator.key, knighted: window.__sv.top().knighted })));
    await page.close();
  },

  /** OPTIONS > CONTROLS. */
  async controls(browser) {
    const page = await openGame(browser, '');
    await page.evaluate(() => localStorage.clear());
    await wait(1200);
    await page.evaluate(() => window.__sv.top().actions.options());
    await wait(500);
    await page.screenshot({ path: `${OUT}/p-options.png` });
    await page.evaluate(() => window.__sv.top().menu.rows.find((r) => r.text.text === 'CONTROLS' || String(r.item.label) === 'CONTROLS').item.action());
    await wait(600);
    await page.screenshot({ path: `${OUT}/p-controls.png` });
    console.log('top:', await page.evaluate(() => window.__sv.top().constructor.name));
    await page.close();
  },

  /** The title's GLOSSARY card (the ring around the verb drawn), and the publisher link. */
  async glossary(browser) {
    const page = await openGame(browser, '');
    await page.evaluate(() => {
      window.__opened = [];
      window.open = (u) => (window.__opened.push(u), null);
    });
    await wait(1500);
    await page.evaluate(() => window.__sv.top().actions.glossary());
    await wait(1400);
    await page.screenshot({ path: `${OUT}/p-glossary.png` });
    // The crusade's three words (after Barbero), then the first and the last words about bullying.
    for (const [key, name] of [['ArrowRight', 'crusader'], ['ArrowRight', 'knight'], ['ArrowRight', 'journey'], ['ArrowRight', 'courage'], ['ArrowLeft', null], ['ArrowLeft', null], ['ArrowLeft', null], ['ArrowLeft', null], ['ArrowLeft', 'seeing']]) {
      await page.keyboard.press(key);
      await wait(name ? 1100 : 120);
      if (name) await page.screenshot({ path: `${OUT}/p-glossary-${name}.png` });
    }
    await page.keyboard.press('Enter'); // closes it
    await wait(400);
    // The footer, wherever the canvas sits in the window (letterboxed on a 4:3 window held sideways).
    const f = await page.evaluate(() => {
      const r = window.__sv.game.canvas.getBoundingClientRect();
      const k = r.width / window.__sv.game.width;
      const t = window.__sv.top().footer;
      return { x: r.left + t.x * k, y: r.top + (t.y - 3) * k };
    });
    await page.touchscreen.tap(f.x, f.y);
    await wait(300);
    console.log('top:', await page.evaluate(() => window.__sv.top().constructor.name), 'opened:', await page.evaluate(() => JSON.stringify(window.__opened)));
    await page.close();
  },

  /** The end of a story level: the logo snaps in over the last scene, then the Professor. */
  async levelend(browser) {
    const page = await openGame(browser, '?story=1.5');
    for (let guard = 0; guard < 200; guard++) {
      const name = await page.evaluate(() => window.__sv.top().constructor.name);
      if (name === 'SupervillainedScene') break;
      await page.evaluate(() => window.__sv.top().debugSkip?.());
      await wait(120);
    }
    await wait(700);
    await page.screenshot({ path: `${OUT}/c1-supervillained.png` });
    await page.waitForFunction(() => window.__sv.top().constructor.name === 'StoryCardScene', null, { timeout: 15000 });
    await wait(1200);
    await page.screenshot({ path: `${OUT}/c1-professor.png` });
    await page.close();
  },

  /** Sprite sheets of every character with delivered art (debug viewer). */
  async sprites(browser) {
    for (const c of ['zampano', 'zampanoCross', 'zampanoKnight', 'bagnaskiz', 'sbrimbrulon', 'jack', 'watson', 'confusione', 'cat']) {
      const page = await openGame(browser, `?debug=sprites&char=${c}`);
      await page.screenshot({ path: `${OUT}/sprites-${c}.png` });
      await page.close();
    }
  },
  /**
   * OPTIONS > WORLD (a trial): the Green Zone walk and two story stages drawn FLAT, CURVED and
   * GLOBE (?world=), side by side in the same spot: world-<where>-<look>.png.
   */
  async world(browser) {
    const spots = [
      ['walk', '?skip=game', null],
      ['3.4', '?story=3.4', 'WalkStep'],
      ['7.1', '?story=7.1', 'WalkStep'],
    ];
    for (const [name, query, step] of spots) {
      for (const look of ['flat', 'curved', 'globe']) {
        const page = await openGame(browser, `${query}&world=${look}`);
        // The story's cards and lines skipped to the walk, so every look is shot at the same step.
        if (step) await skipTo(page, step);
        await wait(1500);
        const seen = await page.evaluate(() => window.__sv.world());
        if (seen.look !== look || seen.curved !== (look !== 'flat')) console.log(`[world] ${name} ${look}: ${JSON.stringify(seen)}`);
        await page.screenshot({ path: `${OUT}/world-${name}-${look}.png` });
        await page.close();
      }
    }
  },

  /** M1: walking up the path, then standing behind a tree (occlusion fade). */
  async m1(browser) {
    const page = await openGame(browser, '?skip=game');
    await holdKeys(page, ['KeyW'], 1500);
    await holdKeys(page, ['KeyD'], 400);
    await wait(400);
    await page.screenshot({ path: `${OUT}/m1-walk.png` });
    // Behind a tree near the start.
    await page.evaluate(() => {
      const s = window.__sv.scene();
      const p = s.player;
      const tree = s.map.props
        .filter((t) => t.kind === 'tree')
        .sort((a, b) => Math.hypot(a.x - p.gx, a.y - p.gy) - Math.hypot(b.x - p.gx, b.y - p.gy))[0];
      s.teleport(tree.x - 0.62, tree.y - 0.62);
      s.player.face('NW');
    });
    await wait(700);
    await page.screenshot({ path: `${OUT}/m1-behind-tree.png` });
    console.log(JSON.stringify(await page.evaluate(() => window.__sv.scene().debugState())));
    await page.close();
  },

  /** M2: HUD, treats, digestion warning, poop on the path, pee cleaning. */
  async m2(browser) {
    const page = await openGame(browser, '?skip=game');
    await holdKeys(page, ['KeyW'], 900);
    await wait(300);
    await page.screenshot({ path: `${OUT}/m2-hud.png` });
    // Eat the nearest treats until the digestion warning starts (a poop every ~29 treats).
    for (let k = 0; k < 60; k++) {
      const warned = await page.evaluate(() => {
        const s = window.__sv.scene();
        if (s.rules.digestion.warning) return true;
        const p = s.player;
        const t = [...s.rules.treats].sort((a, b) => Math.hypot(a.gx - p.gx, a.gy - p.gy) - Math.hypot(b.gx - p.gx, b.gy - p.gy))[0];
        s.teleport(t.gx + 0.05, t.gy + 0.05);
        return false;
      });
      if (warned) break;
      await wait(k < 4 ? 450 : 150);
    }
    await wait(300);
    // Stand on the path while the warning runs out → heavy poop.
    await page.evaluate(() => {
      const s = window.__sv.scene();
      const m = s.map;
      const p = s.player;
      let best = null;
      for (let j = 0; j < m.height; j++)
        for (let i = 0; i < m.width; i++)
          if (m.groundAt(i, j) === 2) {
            const d = Math.hypot(i + 0.5 - p.gx, j + 0.5 - p.gy);
            if (!best || d < best.d) best = { i, j, d };
          }
      s.teleport(best.i + 0.5, best.j + 0.5);
    });
    await wait(1200);
    await page.screenshot({ path: `${OUT}/m2-warning.png` });
    await wait(2300);
    await page.screenshot({ path: `${OUT}/m2-poop.png` });
    console.log('after poop', JSON.stringify(await page.evaluate(() => window.__sv.scene().debugState())));
    await wait(1200);
    await page.keyboard.press('Space');
    await wait(450);
    await page.screenshot({ path: `${OUT}/m2-pee.png` });
    await wait(900);
    console.log('after pee', JSON.stringify(await page.evaluate(() => window.__sv.scene().debugState())));
    await page.close();
  },

  /** M3: title → NEW GAME → the Green Zone card → briefing → walk → pause → level end; then game over. */
  async m3(browser) {
    const page = await openGame(browser, '');
    await page.evaluate(() => localStorage.removeItem('supervillained:story'));
    await page.evaluate(() => window.__sv.flow.toTitle());
    await wait(1500);
    await page.screenshot({ path: `${OUT}/m3-title.png` });
    await page.keyboard.press('Enter'); // NEW GAME
    await wait(150);
    await page.screenshot({ path: `${OUT}/m3-glitch-transition.png` });
    await wait(1650);
    await page.screenshot({ path: `${OUT}/m3-walk-card.png` }); // the one Green Zone card (level 1)
    // A finger, as on the phone: the Briefing words its hints for touch (Input.usingTouch).
    await tapMiddle(page);
    await wait(1400);
    await page.screenshot({ path: `${OUT}/m3-briefing.png` });
    await tapMiddle(page);
    await wait(500);
    await holdKeys(page, ['KeyW'], 500);
    await page.keyboard.press('Escape');
    await wait(400);
    await page.screenshot({ path: `${OUT}/m3-pause.png` });
    await page.keyboard.press('Escape');
    await wait(300);
    // Jump to the exit.
    await page.evaluate(() => {
      const s = window.__sv.scene();
      s.rules.stats.coins = 10;
      s.teleport(s.map.exit.x + 1.2, s.map.exit.y + 1.2);
    });
    await holdKeys(page, ['KeyW'], 700);
    // "You've been supervillained" snaps in before the score.
    await page.waitForFunction(() => window.__sv.top().constructor.name === 'SupervillainedScene', null, { timeout: 15000 });
    await wait(60);
    await page.screenshot({ path: `${OUT}/m3-supervillained-snap.png` });
    await wait(700);
    await page.screenshot({ path: `${OUT}/m3-supervillained.png` });
    await page.waitForFunction(() => window.__sv.top().constructor.name === 'LevelEndScene', null, { timeout: 15000 });
    await wait(4200);
    await page.screenshot({ path: `${OUT}/m3-level-end.png` });
    console.log('top after exit:', await page.evaluate(() => window.__sv.top().constructor.name));
    // RETRY asks first (NO selected); Escape says no and shows the Level End again.
    const rows = await page.evaluate(() => window.__sv.top().menu.rows.map((r) => r.text.content.map((x) => x.text).join('')));
    for (let k = 0; k < rows.indexOf('RETRY'); k++) await page.keyboard.press('ArrowDown');
    await page.keyboard.press('Enter');
    await wait(500);
    await page.screenshot({ path: `${OUT}/m3-retry-ask.png` });
    console.log('RETRY asks:', await page.evaluate(() => window.__sv.top().constructor.name));
    await page.keyboard.press('Escape');
    await wait(300);
    console.log('after Escape:', await page.evaluate(() => window.__sv.top().constructor.name));
    // Retry, then starve twice → game over.
    await page.keyboard.press('ArrowDown');
    await page.keyboard.press('ArrowUp');
    await page.evaluate(() => window.__sv.flow.restart());
    await wait(900);
    for (let k = 0; k < 2; k++) {
      await page.evaluate(() => {
        const s = window.__sv.scene();
        s.player.invulnerable = 0;
        s.rules.hunger.value = 0.01;
      });
      await wait(900);
    }
    await wait(1800);
    await page.screenshot({ path: `${OUT}/m3-game-over.png` });
    console.log('top after starving:', await page.evaluate(() => window.__sv.top().constructor.name));
    console.log('records:', await page.evaluate(() => localStorage.getItem('supervillained:records')), 'coins:', await page.evaluate(() => localStorage.getItem('supervillained:coins')));
    await page.close();
  },

  /** M4: scripted "under attack" with Bagnaskiz, barking him away, a cat and a magnet ball. */
  async m4(browser) {
    const page = await openGame(browser, '?skip=game');
    // Jump past 70% of the walk → scripted attack. (The band's ambush at the middle is its own
    // scenario, `ambush`: here it is skipped, as when he has already passed it.)
    await page.evaluate(() => {
      const s = window.__sv.scene();
      s.ambush?.skip();
      const m = s.map;
      const d0 = m.exitDistance[m.index(m.startTile.i, m.startTile.j)];
      let best = null;
      for (let j = 0; j < m.height; j++)
        for (let i = 0; i < m.width; i++) {
          if (m.groundAt(i, j) !== 2) continue;
          const d = m.exitDistance[m.index(i, j)];
          const err = Math.abs(d - d0 * 0.28);
          if (!best || err < best.err) best = { i, j, err };
        }
      s.teleport(best.i + 0.5, best.j + 0.5);
    });
    await wait(900);
    await page.screenshot({ path: `${OUT}/m4-attack-title.png` });
    await wait(3500);
    await page.screenshot({ path: `${OUT}/m4-attack.png` });
    console.log('attack', JSON.stringify(await page.evaluate(() => window.__sv.scene().debugState())));
    // Bark three times at Bagnaskiz from close range.
    for (let k = 0; k < 3; k++) {
      await page.evaluate(() => {
        const s = window.__sv.scene();
        const pug = s.threats.pug;
        if (!pug) return;
        const m = s.map;
        for (const [dx, dy] of [[1.4, 0], [-1.4, 0], [0, 1.4], [0, -1.4], [1, 1], [-1, -1]]) {
          if (m.isWalkable(Math.floor(pug.gx + dx), Math.floor(pug.gy + dy))) {
            s.teleport(pug.gx + dx, pug.gy + dy);
            break;
          }
        }
        window.__sv.faceToward(pug.gx, pug.gy);
      });
      await page.keyboard.press('KeyJ');
      await wait(k === 2 ? 120 : 700);
      if (k === 2) await page.screenshot({ path: `${OUT}/m4-bark.png` });
    }
    await wait(800);
    console.log('after barks', JSON.stringify(await page.evaluate(() => window.__sv.scene().debugState().pug)));
    // Heal the zone so the attack can end, then a cat and a ball.
    await page.evaluate(() => {
      const s = window.__sv.scene();
      for (let k = 0; k < s.map.dirt.length; k++) if (s.map.dirt[k] > 0) s.map.clean((k % s.map.width) + 0.5, Math.floor(k / s.map.width) + 0.5, 0.1);
    });
    await wait(2500);
    console.log('healed', JSON.stringify(await page.evaluate(() => window.__sv.scene().debugState().attack)));
    await page.evaluate(() => {
      const s = window.__sv.scene();
      s.threats.catTimer = 0;
      s.threats.ballTimer = 0;
    });
    await wait(1200);
    await page.screenshot({ path: `${OUT}/m4-cat-ball.png` });
    console.log('spawned', JSON.stringify(await page.evaluate(() => { const d = window.__sv.scene().debugState(); return { cats: d.cats, balls: d.balls }; })));
    // Walk into the ball's magnet.
    await page.evaluate(() => {
      const s = window.__sv.scene();
      const b = s.threats.balls[0];
      if (b) s.teleport(b.gx + 2.2, b.gy + 0.2);
    });
    await wait(1500);
    console.log('ball', JSON.stringify(await page.evaluate(() => { const d = window.__sv.scene().debugState(); return { state: d.player.state, time: d.stats.time, balls: d.balls }; })));
    await page.screenshot({ path: `${OUT}/m4-fetch.png` });
    await page.close();
  },

  /** M5: juice — treat popup + geometric particles, marking a tree, running dust, audio on. */
  /** The Green Zone: Bagnaskiz's band waiting half way, their voices, NOW!, the fright, the mess. */
  async ambush(browser) {
    const page = await openGame(browser, '?skip=game');
    await wait(1200);
    const phase = () => page.evaluate(() => window.__sv.scene().debugState().ambush);
    // On the road at about 38 % of the walk: voices from off-screen, at the sides of the view.
    await page.evaluate(() => window.__sv.scene().teleport(58.9, 57.5));
    for (let k = 0; k < 16; k++) {
      await wait(250);
      const voice = await page.evaluate(() => window.__sv.scene().fx.voices.root.children.some((c) => c.visible && c.content?.some?.((t) => /COMING|READY/.test(t.text))));
      if (voice) break;
    }
    await page.screenshot({ path: `${OUT}/g-ambush-voices.png` });
    // 47 %: nobody in sight on the road ahead; only their voices.
    await page.evaluate(() => window.__sv.scene().teleport(51.1, 48.6));
    await wait(2400);
    await page.screenshot({ path: `${OUT}/g-ambush-waiting.png` });
    // Up the road to the middle: the big NOW!, and the band rushing in from the sides.
    await page.keyboard.down('KeyW');
    for (let k = 0; k < 40 && (await phase()) === 'voices'; k++) await wait(50);
    await page.keyboard.up('KeyW');
    await wait(200);
    await page.screenshot({ path: `${OUT}/g-ambush-now.png` });
    await wait(250);
    await page.screenshot({ path: `${OUT}/g-ambush-rush.png` });
    for (let k = 0; k < 40 && (await phase()) !== 'scare'; k++) await wait(50);
    await wait(1300);
    await page.screenshot({ path: `${OUT}/g-ambush-scare.png` });
    for (let k = 0; k < 120 && (await phase()) !== 'done'; k++) await wait(50);
    await wait(400);
    await page.screenshot({ path: `${OUT}/g-ambush-after.png` });
    console.log('ambush', JSON.stringify(await page.evaluate(() => {
      const s = window.__sv.scene();
      return { ...s.debugState(), bandPoops: s.rules.poops.length, ownPoops: s.rules.stats.poops };
    })));
    // He barks back (the owner): a new walk to the fright, and a bark at once: WOOF!, his colour
    // back, the one it reached pushed off with a YIP!. Played by steps with the loop stopped.
    await page.evaluate(() => window.__sv.flow.play(1));
    await wait(900);
    console.log('barkback', JSON.stringify(await page.evaluate(() => {
      const sv = window.__sv;
      const s = sv.scene();
      const input = sv.game.input;
      sv.game.loop.stop();
      s.teleport(51.1, 48.6);
      input.override = { x: 0, y: -0.7 };
      for (let k = 0; k < 600 && s.ambush.director.phase !== 'jump'; k++) sv.step(1);
      input.override = null;
      for (let k = 0; k < 300 && s.ambush.director.phase !== 'scare'; k++) sv.step(1);
      sv.step(20);
      input.trigger('bark');
      sv.step(10);
      return { player: s.player.state, cut: s.ambush.director.cutBy };
    })));
    await page.screenshot({ path: `${OUT}/g-ambush-barkback.png` });
    await page.evaluate(() => window.__sv.game.loop.start());
    await page.close();
  },

  async m5(browser) {
    const page = await openGame(browser, '');
    await page.evaluate(() => localStorage.removeItem('supervillained:story'));
    await page.evaluate(() => window.__sv.flow.toTitle());
    await wait(1300);
    await page.keyboard.press('Enter'); // NEW GAME (also unlocks audio)
    await wait(1400);
    // A click a little below the middle: (200, 500) upright, in proportion sideways (in the window).
    await page.mouse.click(...middleAt(page)); // the Green Zone card
    await wait(1400);
    await page.mouse.click(...middleAt(page)); // briefing → play
    await wait(400);
    await page.keyboard.down('ShiftLeft');
    await holdKeys(page, ['KeyW'], 900);
    await page.keyboard.up('ShiftLeft');
    await page.evaluate(() => {
      const s = window.__sv.scene();
      const p = s.player;
      const t = [...s.rules.treats].sort((a, b) => Math.hypot(a.gx - p.gx, a.gy - p.gy) - Math.hypot(b.gx - p.gx, b.gy - p.gy))[0];
      s.teleport(t.gx + 0.05, t.gy + 0.05);
    });
    await wait(160);
    await page.screenshot({ path: `${OUT}/m5-treat.png` });
    await wait(900);
    await page.evaluate(() => {
      const s = window.__sv.scene();
      const p = s.player;
      const tree = s.map.props
        .filter((t) => t.kind === 'tree')
        .sort((a, b) => Math.hypot(a.x - p.gx, a.y - p.gy) - Math.hypot(b.x - p.gx, b.y - p.gy))[0];
      s.teleport(tree.x + 0.7, tree.y + 0.3);
    });
    await wait(200);
    await page.keyboard.press('Space');
    await wait(380);
    await page.screenshot({ path: `${OUT}/m5-marking.png` });
    console.log('m5', JSON.stringify(await page.evaluate(() => { const d = window.__sv.scene().debugState(); return { score: d.stats.score, marks: d.stats.marks, audio: window.__sv.game.audio.ready }; })));
    await page.close();
  },

  /** M6: the app on a phone-sized screen (Pixel 7 emulation): title and gameplay. */
  async m6(browser) {
    const ctx = await browser.newContext({ ...devices[LANDSCAPE ? 'Pixel 7 landscape' : 'Pixel 7'] });
    const page = await ctx.newPage();
    page.on('pageerror', (e) => console.log(`[page error] ${e.message}`));
    await page.goto(`http://127.0.0.1:${PORT}/${withArt('')}`);
    await page.waitForFunction(() => window.__sv && window.__sv.scene(), null, { timeout: 30000 });
    await wait(1300);
    await page.screenshot({ path: `${OUT}/m6-phone-title.png` });
    // NEW GAME, the Green Zone card, the briefing: then the phone's back button pauses the walk.
    await page.evaluate(() => window.__sv.flow.story.newGame());
    for (const ms of [1000, 1400]) {
      await wait(ms);
      await tapMiddle(page);
    }
    await wait(700);
    await page.evaluate(() => window.__sv.flow.back());
    await wait(400);
    await page.screenshot({ path: `${OUT}/m6-phone-back-pause.png` });
    console.log('top after back:', await page.evaluate(() => window.__sv.top().constructor.name), 'view', await page.evaluate(() => [window.__sv.game.width, window.__sv.game.height, window.__sv.game.view.scale]));
    await ctx.close();
  },

  /** M1: the floating touch joystick (mouse-driven pointer events). */
  async joystick(browser) {
    const page = await openGame(browser, '?skip=game');
    const before = await page.evaluate(() => window.__sv.scene().debugState());
    const [jx, jy] = thumbAt(page);
    await page.mouse.move(jx, jy);
    await page.mouse.down();
    await page.mouse.move(jx + 40, jy - 50, { steps: 5 });
    await wait(1200);
    await page.screenshot({ path: `${OUT}/m1-joystick.png` });
    await page.mouse.up();
    const after = await page.evaluate(() => window.__sv.scene().debugState());
    console.log('joystick moved from', JSON.stringify(before.player), 'to', JSON.stringify(after.player));
    await page.close();
  },

  /**
   * The mini-games, each reached by skipping its scene's steps: 4.1 the parade (and lost: TRY AGAIN
   * and GO ON under its banner, parade-retry), 4.2 the boat (and a rough crossing's end, boat-rough),
   * 4.3 the rowing, 5.2 the ladders, 5.4 the letter (and the answer from Rome), 6.2 the rumour (and
   * its whole offer after one slip, rumour-won; after two, rumour-rough), 7.1 and 7.7 the tug, 7.7 the flying bridge (swinging, bitten, then held while
   * the men go over). mg-<name>.png. The beat games are caught on their fourth beat, the first three
   * struck from the keyboard on the game's own clock (its `time`, from beat 0).
   */
  async minigames(browser) {
    /** Taps a point of the game's screen (logical px), wherever the canvas sits in the window. */
    const tapGame = async (page, x, y) => {
      const p = await page.evaluate(([gx, gy]) => {
        const r = window.__sv.game.canvas.getBoundingClientRect();
        const k = r.width / window.__sv.game.width;
        return { x: r.left + gx * k, y: r.top + gy * k };
      }, [x, y]);
      await page.touchscreen.tap(Math.round(p.x), Math.round(p.y));
    };
    /** The running mini-game's buttons (the word games), as logical rects. */
    const buttons = (page) => page.evaluate(() => window.__sv.top().current.game.buttons.map((b) => ({ id: b.id, x: b.x, y: b.y, w: b.w, h: b.h })));
    /** Opens sub-level `id` at its `nth` mini-game. */
    const openMini = async (id, nth = 1) => {
      const page = await openGame(browser, `?story=${id}`);
      await page.evaluate(() => localStorage.clear());
      const st = await skipTo(page, 'MiniGameStep', nth);
      if (!st) console.log(`[minigames] ${id}: no mini-game reached`);
      return page;
    };
    const shot = (page, name) => page.screenshot({ path: `${OUT}/mg-${name}.png` });

    // The beat games (STORY.PARADE.BPM 72, STORY.ROWING.BPM 64): beats 0 to 2 struck with Space a
    // hair before each beat, then the shot as the fourth comes down (a banner, 3/12, the cues).
    for (const [id, name, bpm] of [['4.1', 'parade', 72], ['4.3', 'rowing', 64]]) {
      const page = await openMini(id);
      try {
        for (let k = 0; k < 3; k++) {
          await page.waitForFunction((at) => (window.__sv.top().current?.game?.time ?? -99) >= at, (k * 60) / bpm - 0.02, { timeout: 15000 });
          await page.keyboard.press('Space');
        }
      } catch {
        console.log(`[minigames] ${id}: the beat game's clock never came round`);
      }
      await wait(150);
      await shot(page, name);
      await page.close();
    }
    // 4.1 lost (nothing pressed): its banner, then TRY AGAIN and GO ON under it, the highlight shown.
    {
      const page = await openMini('4.1');
      try {
        await page.waitForFunction(() => window.__sv.top().current?.choice?.live, null, { timeout: 25000 });
        await page.keyboard.press('ArrowDown');
      } catch {
        console.log('[minigames] 4.1: the parade never offered TRY AGAIN');
      }
      await wait(150);
      await shot(page, 'parade-retry');
      await page.close();
    }
    // 4.2 mashed until the skiff swamps, then rowed alongside: the rough end's yellow banner.
    {
      const page = await openMini('4.2');
      for (let k = 0; k < 12; k++) {
        await page.keyboard.press('Space');
        await wait(100);
      }
      await wait(1300);
      const rough = () => page.evaluate(() => window.__sv.top().debugState?.().metrics.minis.includes('BoatGame:won(rough)') ?? false);
      for (let k = 0; k < 25 && !(await rough()); k++) {
        await page.keyboard.press('Space');
        await wait(520);
      }
      if (!(await rough())) console.log('[minigames] 4.2: no rough crossing');
      await wait(300);
      await shot(page, 'boat-rough');
      await page.close();
    }
    {
      const page = await openMini('4.2');
      for (let k = 0; k < 5; k++) {
        await page.keyboard.press('Space');
        await wait(520);
      }
      await page.keyboard.press('Space');
      await wait(60);
      await page.keyboard.press('Space');
      await wait(200);
      await shot(page, 'boat');
      await page.close();
    }
    {
      const page = await openMini('5.2');
      for (let k = 0; k < 9; k++) {
        await page.keyboard.press('ArrowUp');
        await wait(160);
      }
      await wait(900);
      await shot(page, 'ladders');
      await page.close();
    }
    {
      const page = await openMini('5.4');
      await wait(500);
      // A word changed with a tap, then the highlight shown with the keys.
      const word = (await buttons(page)).find((b) => b.id === 'slot1');
      if (word) await tapGame(page, word.x + word.w / 2, word.y + word.h / 2);
      await wait(200);
      await page.keyboard.press('ArrowDown');
      await wait(300);
      await shot(page, 'letter');
      const send = (await buttons(page)).find((b) => b.id === 'send');
      if (send) await tapGame(page, send.x + send.w / 2, send.y + send.h / 2);
      await wait(600);
      await shot(page, 'letter-answer');
      await page.close();
    }
    {
      const page = await openMini('6.2');
      await wait(7800);
      // The first two pieces placed with taps, then a wrong one (it blinks red, a red line in the heading's place).
      for (const id of ['0', '1', '3']) {
        const b = (await buttons(page)).find((q) => q.id === id);
        if (b) await tapGame(page, b.x + b.w / 2, b.y + b.h / 2);
        await wait(250);
      }
      await page.keyboard.press('ArrowDown');
      await wait(300);
      await shot(page, 'rumour');
      console.log('rumour', JSON.stringify(await page.evaluate(() => window.__sv.top().current.game.placed)));
      // The rest in order: the whole offer held on the board (STORY.MINI.OUTRO s), its line over the
      // heading's place: one slip, still clean (THE WHOLE OFFER, a green plate).
      for (const id of ['2', '3', '4', '5']) {
        const b = (await buttons(page)).find((q) => q.id === id);
        if (b) await tapGame(page, b.x + b.w / 2, b.y + b.h / 2);
        await wait(250);
      }
      await shot(page, 'rumour-won');
      await page.close();
    }
    {
      // Two slips (two pieces out of turn), then all six in order: a rough end, IN ORDER, AT LAST on
      // a yellow plate in the same place.
      const page = await openMini('6.2');
      await wait(7800);
      for (const id of ['4', '5', '0', '1', '2', '3', '4', '5']) {
        const b = (await buttons(page)).find((q) => q.id === id);
        if (b) await tapGame(page, b.x + b.w / 2, b.y + b.h / 2);
        await wait(250);
      }
      await shot(page, 'rumour-rough');
      await page.close();
    }
    // 7.7's tug comes after the flying bridge, its second mini-game.
    for (const [id, name, nth] of [['7.1', 'tug-row', 1], ['7.7', 'tug', 2]]) {
      const page = await openMini(id, nth);
      for (let k = 0; k < 8; k++) {
        await page.keyboard.press('Space');
        await wait(140);
      }
      await shot(page, name);
      await page.close();
    }
    // 7.7 the flying bridge: the ship swinging under the tower (no input yet: the keys' wording);
    // then a finger down in the middle when a drop bites (as story-smoke.mjs's keys check aims it),
    // the bridge bitten; then held with fingers on the sides while the men go over.
    {
      /** The bridge's state, and whether a drop now bites (a little early: the tap lands a step or two later). */
      const bridge = (page) =>
        page.evaluate(() => {
          const g = window.__sv.top().current?.game;
          if (!g || g.constructor.name !== 'BridgeGame') return null;
          const { s: b, cfg } = g;
          const x = Math.sin(cfg.SWING_RATE * b.t) * cfg.SWING;
          const lift = (1 + Math.sin(cfg.SWELL_RATE * b.t - Math.PI / 2)) / 2;
          const near = cfg.OPENINGS.map((o, k) => ({ o, k })).sort((p, q) => Math.abs(p.o - x) - Math.abs(q.o - x))[0];
          const good = lift >= cfg.CREST + 0.02 && near.k !== b.axe && Math.abs(x - near.o) < cfg.BITE_X * 0.5;
          return { phase: b.phase, lock: b.lock, needle: b.needle, crossed: b.crossed, crossing: b.crossT / cfg.CROSS_EACH, good };
        });
      const page = await openMini('7.7');
      const [w, h] = await page.evaluate(() => [window.__sv.game.width, window.__sv.game.height]);
      await wait(1500);
      await shot(page, 'bridge');
      let b = await bridge(page);
      for (let k = 0; k < 800 && b?.phase === 'drop'; k++) {
        if (b.good && b.lock <= 0) await tapGame(page, w / 2, h - 19);
        await wait(20);
        b = await bridge(page);
      }
      await wait(250);
      await shot(page, 'bridge-drop');
      // Held: a finger on the side the needle must go to, until a man is halfway over (the second).
      b = await bridge(page);
      for (let k = 0; k < 400 && b?.phase === 'hold' && !(b.crossed >= 1 && b.crossing >= 0.45); k++) {
        if (Math.abs(b.needle) > 0.12) await tapGame(page, b.needle > 0 ? 16 : w - 16, h - 19);
        await wait(20);
        b = await bridge(page);
      }
      console.log('bridge', JSON.stringify(b));
      await shot(page, 'bridge-hold');
      await page.close();
    }
  },
};

const wanted = process.argv.slice(2);
const names = wanted.length ? wanted : Object.keys(SCENARIOS);
mkdirSync(OUT, { recursive: true });
const server = await startServer();
const browser = await chromium.launch();
try {
  for (const n of names) {
    if (!SCENARIOS[n]) throw new Error(`unknown scenario ${n}`);
    console.log(`scenario ${n}`);
    await SCENARIOS[n](browser);
  }
} catch (err) {
  console.error(err);
  process.exitCode = 1;
} finally {
  await browser.close();
  try {
    process.kill(-server.pid, 'SIGTERM');
  } catch {
    server.kill();
  }
}
process.exit();
