// The semantic exit landmarks (core/assets/environmentLandmarks.ts): the Green Zone's park gate
// and every story walk whose goal is a physical threshold, Zampanò just short of it.
//
//   npm run screens:exits                    # docs/screens/exits/
//   SV_ART=new npm run screens:exits         # the vibrant bank → docs/screens/exits-new/
//   SV_LANDSCAPE=1 npm run screens:exits     # held sideways → docs/screens/landscape/exits(-new)/
//
// Uses the Vite dev server: do not edit src/ while it runs.
import { spawn } from 'node:child_process';
import { mkdirSync } from 'node:fs';
import { chromium } from 'playwright';

const PORT = Number(process.env.SV_PORT ?? 5207); // SV_PORT: run two checks side by side
const ART = process.env.SV_ART === 'new' ? 'new' : 'current';
const LANDSCAPE = process.env.SV_LANDSCAPE === '1';
const OUT = `docs/screens/${LANDSCAPE ? 'landscape/' : ''}${ART === 'new' ? 'exits-new' : 'exits'}`;
const VIEWPORT = LANDSCAPE ? { width: 860, height: 400 } : { width: 400, height: 860 };
const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const scenes = [
  ['1.1', 'ivy'],
  ['3.4', 'gangplank'],
  ['7.2', 'camp'],
  ['7.5', 'courtyard'],
  ['7.6', 'palace'],
  ['7.7', 'breach'],
  ['8.1', 'shattered'],
];

async function startServer() {
  const proc = spawn(process.execPath, ['node_modules/vite/bin/vite.js', '--port', String(PORT), '--strictPort', '--host', '127.0.0.1'], {
    stdio: ['ignore', 'pipe', 'pipe'],
    detached: true,
  });
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('vite did not start')), 30000);
    proc.stdout.on('data', (data) => {
      if (String(data).includes('Local')) {
        clearTimeout(timer);
        resolve();
      }
    });
    proc.on('exit', (code) => reject(new Error(`vite exited ${code}`)));
  });
  return proc;
}

function watch(page) {
  const errors = [];
  page.on('pageerror', (error) => errors.push(error.message));
  page.on('console', (message) => {
    if (message.type() === 'error') errors.push(message.text());
  });
  return errors;
}

async function capturePark(browser) {
  const page = await browser.newPage({ viewport: VIEWPORT, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
  const errors = watch(page);
  await page.goto(`http://127.0.0.1:${PORT}/?skip=game&art=${ART}`);
  await page.waitForFunction(() => window.__sv?.scene()?.map, null, { timeout: 30000 });
  await page.evaluate(() => {
    const scene = window.__sv.scene();
    scene.teleport(scene.map.exit.x + 1.4, scene.map.exit.y + 1.4);
    window.__sv.faceToward(scene.map.exit.x, scene.map.exit.y);
    // Past the opening banner (GREEN ZONE UNDER ATTACK), in fixed steps.
    window.__sv.step(300);
  });
  await wait(500);
  await page.screenshot({ path: `${OUT}/1.0-park.png` });
  if (errors.length) throw new Error(`1.0: ${errors.join('; ')}`);
  await page.close();
  console.log('1.0 park: ok');
}

async function captureStory(browser, id, style) {
  const page = await browser.newPage({ viewport: VIEWPORT, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
  const errors = watch(page);
  await page.goto(`http://127.0.0.1:${PORT}/?story=${id}&art=${ART}`);
  await page.waitForFunction(() => window.__sv?.top(), null, { timeout: 30000 });
  let found = false;
  for (let k = 0; k < 120; k++) {
    found = await page.evaluate(() => window.__sv.top().world?.entities?.some((entity) => entity.kind === 'exitLandmark') ?? false);
    if (found) break;
    const skipped = await page.evaluate(() => {
      const scene = window.__sv.top();
      if (!scene.debugSkip) return false;
      scene.debugSkip();
      return true;
    });
    if (!skipped) break;
    await wait(90);
  }
  if (!found) throw new Error(`${id}: ${style} landmark did not appear`);
  await page.evaluate(() => {
    const scene = window.__sv.top();
    const landmark = scene.world.entities.find((entity) => entity.kind === 'exitLandmark');
    scene.player.setPosition(landmark.gx + 1.2, landmark.gy + 1.2);
    scene.world.snapCamera();
    // Not drawn, whatever they show next (showing a line or a card sets `visible`, not this):
    // 7.5's FIRE! card opens once the walk has run 0.6 s.
    scene.dialogue.renderable = false;
    scene.cards.renderable = false;
  });
  await wait(450);
  await page.screenshot({ path: `${OUT}/${id}-${style}.png` });
  if (errors.length) throw new Error(`${id}: ${errors.join('; ')}`);
  await page.close();
  console.log(`${id} ${style}: ok`);
}

mkdirSync(OUT, { recursive: true });
const server = await startServer();
const browser = await chromium.launch();
try {
  await capturePark(browser);
  for (const [id, style] of scenes) await captureStory(browser, id, style);
} catch (error) {
  console.error(error);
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
