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
 * SV_SHOTS_PORT: the dev server's port (5270 by default; the dump uses 5230, the bake 5240, the filter cards 5250, the
 * traces 5260).
 */
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { capture, launchBrowser, openStepped, startServer, step, stopServer } from '../harness.mjs';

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

const server = await startServer(PORT);
const browser = await launchBrowser();
const problems = [];
try {
  mkdirSync(OUT, { recursive: true });
  let castKey = null;
  for (const name of wanted) {
    const sc = SCENARIOS[name];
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
