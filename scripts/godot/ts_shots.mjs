/**
 * TS captures of the screens the Godot port shoots that have no pixel-lock baseline (docs/baselines/), for
 * npm run godot:compare (scripts/godot/side_by_side.py reads docs/screens-godot/ts/<name>.png when docs/baselines/ has
 * no <name>.png):
 *
 *   node scripts/godot/ts_shots.mjs [<name>...]     # every scenario below without names
 *
 * Each scenario opens the TS game at its query in the deterministic harness (scripts/harness.mjs, as the pixel lock's
 * captures do: the Vite dev server, Playwright Chromium with SwiftShader, the phone's 400 x 860 page at device scale 1,
 * Math.random seeded with 1, the game's loop stopped), runs the same steps as the Godot scenario
 * (godot/src/automation/screens.gd) and takes the canvas (harness.mjs `capture`: a render without a step) into
 * docs/screens-godot/ts/<name>.png. A page error or a missing texture fails the run.
 *
 * The scenarios (phase 03): the sprite viewer, `?debug=sprites&char=<key>` (main.ts opens it at boot, as
 * scripts/screenshot.mjs's `sprites` and `cast` shoot it), 30 steps (ScreensRunner.SPRITES_STEPS) then the shot:
 * sprites-zampano, sprites-cast (the first of the human cast, nativeCast.ts HUMAN_CAST_KEYS: the 120 px men),
 * sprites-doge (the blind Doge's 40 px sheets) and sprites-bagnaskiz.
 *
 * The scenarios (phase 04): the stage walks (godot/src/automation/screens.gd, STAGE_SHOTS), played by the TS twin of the
 * port's walk scene (scripts/godot/stage_walk.ts, imported in the page and mounted as the game's only scene over the
 * sprite viewer the page boots on) at `?art=<bank>&world=<look>`: stage-greenzone, stage-venice, stage-city,
 * stage-stmarks, stage-lido (bank "new"), the same with "-current", each the
 * lock's `gz-world-curved` recipe (scripts/lockCaptures.mjs: 18 steps, the stick held at (0, -0.7) for 90 steps, 24
 * steps, the shot), and their "-landscape" twins: the page turned to 860 x 400 (a phone held sideways, as
 * scripts/screenshot.mjs's SV_LANDSCAPE; the harness's page has touch, so OPTIONS > LANDSCAPE lays the view out
 * sideways) before the walk is mounted. Phase 05: gz-walk-curved and gz-walk-curved-landscape are the Green Zone walk
 * itself (`?skip=game&world=curved`, the same recipe), as screens.gd's twins now are.
 *
 * SV_SHOTS_PORT: the dev server's port (5270 by default; the dump uses 5230, the bake 5240, the filter cards 5250, the
 * traces 5260).
 */
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { capture, launchBrowser, openStepped, settle, startServer, step, stopServer } from '../harness.mjs';

const PORT = Number(process.env.SV_SHOTS_PORT ?? 5270);
const OUT = 'docs/screens-godot/ts';

/** The sprite viewer's steps before the shot (godot/src/automation/screens.gd, SPRITES_STEPS). */
const SPRITES_STEPS = 30;

/** name -> { query, steps } (the character of `sprites-cast` is asked of the page: the first human cast key). */
const SCENARIOS = {
  'sprites-zampano': { char: 'zampano', steps: SPRITES_STEPS },
  'sprites-cast': { char: null, steps: SPRITES_STEPS },
  'sprites-doge': { char: 'doge', steps: SPRITES_STEPS },
  'sprites-bagnaskiz': { char: 'bagnaskiz', steps: SPRITES_STEPS },
};

/** The stage walks (godot/src/automation/screens.gd STAGE_SHOTS): name -> [stage, art bank, WORLD look]. */
const STAGE_SHOTS = {
  'stage-greenzone': ['greenzone', 'new', 'flat'],
  'stage-venice': ['venice', 'new', 'flat'],
  'stage-city': ['city', 'new', 'flat'],
  'stage-stmarks': ['stMarks', 'new', 'flat'],
  'stage-lido': ['lido', 'new', 'flat'],
  'stage-greenzone-current': ['greenzone', 'current', 'flat'],
  'stage-venice-current': ['venice', 'current', 'flat'],
  'stage-city-current': ['city', 'current', 'flat'],
  'stage-stmarks-current': ['stMarks', 'current', 'flat'],
  'stage-lido-current': ['lido', 'current', 'flat'],
};
/** The stage walks' recipe (screens.gd STAGE_SETTLE, STAGE_HOLD, STAGE_HOLD_STEPS, STAGE_AFTER). */
const STAGE_SETTLE = 18;
const STAGE_HOLD = [0, -0.7];
const STAGE_HOLD_STEPS = 90;
const STAGE_AFTER = 24;
/** A phone held sideways (scripts/screenshot.mjs's SV_LANDSCAPE window, CSS px). */
const LANDSCAPE_VIEWPORT = { width: 860, height: 400 };
for (const [name, spec] of Object.entries(STAGE_SHOTS)) {
  SCENARIOS[name] = { stage: spec };
  SCENARIOS[`${name}-landscape`] = { stage: spec, landscape: true };
}
/** The Green Zone walk itself (phase 05: screens.gd's gz-walk-curved): ?skip=game&world=curved, the same recipe. */
SCENARIOS['gz-walk-curved'] = { walk: 'curved' };
SCENARIOS['gz-walk-curved-landscape'] = { walk: 'curved', landscape: true };

if (!existsSync('package.json') || !existsSync('godot/project.godot')) {
  console.error('ts_shots: run from the repository root');
  process.exit(2);
}
const names = process.argv.slice(2);
for (const n of names) {
  if (!SCENARIOS[n]) {
    console.error(`ts_shots: no scenario "${n}" (${Object.keys(SCENARIOS).join(', ')})`);
    process.exit(2);
  }
}
const wanted = names.length ? names : Object.keys(SCENARIOS);

/** A stage walk's shot (see the header): the walk mounted in the page, the lock's recipe, the canvas. */
async function stageShot(name, sc) {
  const [stage, bank, look] = sc.stage;
  const errors = [];
  const query = `?debug=sprites&char=zampano&art=${bank}&world=${look}`;
  const page = await openStepped(browser, { port: PORT, query, seed: 1, onError: (e) => errors.push(e) });
  if (sc.landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
  }
  const info = await page.evaluate(async (key) => {
    const m = await import('/scripts/godot/stage_walk.ts');
    m.mountStageWalk(window.__sv.game, key);
    const g = window.__sv.game;
    return { top: window.__sv.top().constructor.name, w: g.width, h: g.height, art: window.__sv.art().bank, look: g.worldLook };
  }, stage);
  await settle(page);
  if (info.top !== 'StageWalkScene') errors.push(`the top scene is ${info.top}, not the stage walk`);
  if (info.art !== bank) errors.push(`the art bank is ${info.art}, not ${bank}`);
  if (info.look !== look) errors.push(`the WORLD look is ${info.look}, not ${look}`);
  if (!!sc.landscape !== info.w > info.h) errors.push(`the view is ${info.w}x${info.h}`);
  await step(page, STAGE_SETTLE);
  await page.evaluate(([x, y]) => (window.__sv.game.input.override = { x, y }), STAGE_HOLD);
  await step(page, STAGE_HOLD_STEPS);
  await page.evaluate(() => (window.__sv.game.input.override = null));
  await step(page, STAGE_AFTER);
  const curved = await page.evaluate(() => window.__sv.world().curved);
  if (curved !== (look !== 'flat')) errors.push(`drawn ${curved ? 'curved' : 'flat'} in the look ${look}`);
  const { png } = await capture(page);
  writeFileSync(`${OUT}/${name}.png`, png);
  await page.context().close();
  console.log(`ts_shots: ${name} (${stage}, ${query}${sc.landscape ? ', sideways' : ''}, view ${info.w}x${info.h}) -> ${OUT}/${name}.png`);
  for (const e of errors) problems.push(`${name}: ${e}`);
}

/** The real walk's shot (phase 05): ?skip=game&world=<look> (no ?art=: the bank of a fresh game), the same recipe. */
async function walkShot(name, sc) {
  const errors = [];
  const query = `?skip=game&world=${sc.walk}`;
  const page = await openStepped(browser, { port: PORT, query, seed: 1, onError: (e) => errors.push(e) });
  if (sc.landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
  }
  const info = await page.evaluate(() => {
    const g = window.__sv.game;
    return { top: window.__sv.top().constructor.name, w: g.width, h: g.height, look: g.worldLook };
  });
  if (info.top !== 'GameScene') errors.push(`the top scene is ${info.top}, not the walk`);
  if (info.look !== sc.walk) errors.push(`the WORLD look is ${info.look}, not ${sc.walk}`);
  if (!!sc.landscape !== info.w > info.h) errors.push(`the view is ${info.w}x${info.h}`);
  await step(page, STAGE_SETTLE);
  await page.evaluate(([x, y]) => (window.__sv.game.input.override = { x, y }), STAGE_HOLD);
  await step(page, STAGE_HOLD_STEPS);
  await page.evaluate(() => (window.__sv.game.input.override = null));
  await step(page, STAGE_AFTER);
  const { png } = await capture(page);
  writeFileSync(`${OUT}/${name}.png`, png);
  await page.context().close();
  console.log(`ts_shots: ${name} (${query}${sc.landscape ? ', sideways' : ''}, view ${info.w}x${info.h}) -> ${OUT}/${name}.png`);
  for (const e of errors) problems.push(`${name}: ${e}`);
}

const server = await startServer(PORT);
const browser = await launchBrowser();
const problems = [];
try {
  mkdirSync(OUT, { recursive: true });
  let castKey = null;
  for (const name of wanted) {
    const sc = SCENARIOS[name];
    if (sc.stage) {
      await stageShot(name, sc);
      continue;
    }
    if (sc.walk) {
      await walkShot(name, sc);
      continue;
    }
    if (sc.char === null && castKey === null) {
      // The first of the human cast, as the TS module has it (the Godot scenario takes NativeCast.HUMAN_CAST_KEYS[0]).
      const page = await openStepped(browser, { port: PORT, seed: 1 });
      castKey = await page.evaluate(async () => (await import('/src/core/assets/nativeCast.ts')).HUMAN_CAST_KEYS[0] ?? 'knight');
      await page.context().close();
    }
    const key = sc.char ?? castKey;
    const errors = [];
    const page = await openStepped(browser, { port: PORT, query: `?debug=sprites&char=${key}`, seed: 1, onError: (e) => errors.push(e) });
    const top = await page.evaluate(() => window.__sv.top().constructor.name);
    if (top !== 'SpriteViewerScene') errors.push(`the top scene is ${top}, not the sprite viewer`);
    await step(page, sc.steps);
    const { png } = await capture(page);
    writeFileSync(`${OUT}/${name}.png`, png);
    await page.context().close();
    console.log(`ts_shots: ${name} (?debug=sprites&char=${key}, ${sc.steps} steps) -> ${OUT}/${name}.png`);
    for (const e of errors) problems.push(`${name}: ${e}`);
  }
} finally {
  await browser.close();
  stopServer(server);
}
if (problems.length) {
  console.error(`ts_shots: errors in the page:\n${problems.join('\n')}`);
  process.exit(1);
}
