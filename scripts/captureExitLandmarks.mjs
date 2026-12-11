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
const EDITION = process.env.SV_EDITION === 'greenzone';
const DIST = process.env.SV_DIST;
const OUT = process.env.SV_OUT ?? `docs/screens/${LANDSCAPE ? 'landscape/' : ''}${ART === 'new' ? 'exits-new' : 'exits'}`;
const VIEWPORT = LANDSCAPE ? { width: 860, height: 400 } : { width: 400, height: 860 };
const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const scenes = [
  ['1.1', 'ivy', '6'],
  ['1.4', 'garden-wicket', '8', 'wicket'],
  ['2.1', 'jerusalem-gate', '1', 'gate'],
  ['3.4', 'gangplank', '3'],
  ['5.5', 'storehouse', '3'],
  ['5.5', 'winter-camp', '4'],
  ['7.2', 'camp', '2'],
  ['7.5', 'courtyard', '9'],
  ['7.6', 'palace', 'S'],
  ['7.7', 'breach', '2'],
  ['7.7', 'broken-gate', '1'],
  ['8.1', 'shattered', 'E'],
];

async function startServer() {
  const command = DIST ? ['preview', '--outDir', DIST] : EDITION ? ['--mode', 'greenzone'] : [];
  const proc = spawn(process.execPath, ['node_modules/vite/bin/vite.js', ...command, '--port', String(PORT), '--strictPort', '--host', '127.0.0.1'], {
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
  await page.evaluate((edition) => {
    if (edition) window.__sv.flow.play(window.__sv.scene().levelDef.number);
    const scene = window.__sv.scene();
    const leaf = scene.world.entities.filter((entity) => entity.kind === 'exitLandmark');
    if (leaf.length !== 2 || leaf.some(({ gx, gy }) => gx !== scene.map.exit.x || gy !== scene.map.exit.y)) {
      throw new Error('Park exit gate pieces do not share the exit anchor');
    }
    scene.teleport(scene.map.exit.x + 1.4, scene.map.exit.y + 1.4);
    scene.player.face('N');
    // Past the opening banner (GREEN ZONE UNDER ATTACK), in fixed steps.
    window.__sv.step(300);
  }, EDITION);
  await wait(500);
  await page.screenshot({ path: `${OUT}/1.0-park.png` });
  if (errors.length) throw new Error(`1.0: ${errors.join('; ')}`);
  await page.close();
  console.log('1.0 park: ok');
}

async function captureStory(browser, id, style, marker, kind = 'exitLandmark') {
  const page = await browser.newPage({ viewport: VIEWPORT, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
  const errors = watch(page);
  await page.goto(`http://127.0.0.1:${PORT}/?story=${id}&art=${ART}`);
  await page.waitForFunction(() => window.__sv?.top(), null, { timeout: 30000 });
  let found = false;
  for (let k = 0; k < 120; k++) {
    found = await page.evaluate(({ marker, kind }) => {
      const scene = window.__sv.top();
      const markers = scene.world?.level?.markers;
      if (!markers || (marker !== 'S' && marker !== 'E' && !markers[marker])) return false;
      const at = scene.marker(marker);
      const radius = kind === 'exitLandmark' ? 0.1 : 5;
      const matches = scene.world.entities.filter((entity) => entity.kind === kind && Math.hypot(entity.gx - at.x, entity.gy - at.y) < radius);
      return matches.length >= (kind === 'exitLandmark' ? 2 : 1);
    }, { marker, kind });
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
  await page.evaluate(({ marker, kind }) => {
    const scene = window.__sv.top();
    const at = scene.marker(marker);
    const distance = ({ gx, gy }) => Math.hypot(gx - at.x, gy - at.y);
    const landmark = scene.world.entities.filter((entity) => entity.kind === kind).sort((a, b) => distance(a) - distance(b))[0];
    scene.player.setPosition(landmark.gx + 1.2, landmark.gy + 1.2);
    scene.world.snapCamera();
    // Not drawn, whatever they show next (showing a line or a card sets `visible`, not this):
    // 7.5's FIRE! card opens once the walk has run 0.6 s.
    scene.dialogue.renderable = false;
    scene.cards.renderable = false;
  }, { marker, kind });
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
  if (!EDITION) for (const scene of scenes) await captureStory(browser, ...scene);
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
