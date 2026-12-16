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
 * The scenarios (phase 06): the title (title-landscape: the boot's title, 120 steps, sideways); the edition's title
 * (edition-title, -landscape: a GreenZoneFlow mounted over the TS page's boot, its title built: `new GreenZoneFlow(game)
 * .toTitle()`, 120 steps; sideways, the full game's title is built again after the page turned too, as the Godot run
 * builds both in the turned view at boot); the walk's screens as screens.gd's recipe_gz_flow reaches them in the full game (gz-briefing,
 * gz-pause, gz-snap, gz-supervillained, gz-level-end: a tap on the title's corner, `flow.glitch(() =>
 * flow.playWithBriefing(1))`, the lock's gz-flow steps from the briefing on; the baselines of those names came through
 * the story's card and keep its SKIP SCENE and CONTINUE: `godot:compare -- --own` compares with these) and gz-game-over
 * (starving twice), each with its -landscape twin where screens.gd has one.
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
/** The flow's screens (phase 06): the shots a recipe takes, by name (screens.gd's recipe_title, recipe_edition_title,
 * recipe_gz_flow, recipe_gz_game_over). */
const FLOW_SHOTS = {
  title: 'title',
  'edition-title': 'edition',
  'gz-briefing': 'flow',
  'gz-pause': 'flow',
  'gz-snap': 'flow',
  'gz-supervillained': 'flow',
  'gz-level-end': 'flow',
  'gz-game-over': 'over',
};
for (const [name, recipe] of Object.entries(FLOW_SHOTS)) {
  SCENARIOS[name] = { flow: recipe };
  if (['title', 'edition-title', 'gz-briefing', 'gz-pause', 'gz-level-end', 'gz-game-over'].includes(name)) {
    SCENARIOS[`${name}-landscape`] = { flow: recipe, landscape: true };
  }
}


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

/** One flow recipe in the TS page (see the header), taking the shot `name` (and the others of its recipe on the way). */
async function flowShot(name, sc) {
  const errors = [];
  const page = await openStepped(browser, { port: PORT, query: '', seed: 1, onError: (e) => errors.push(e) });
  if (sc.landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
  }
  const top = () => page.evaluate(() => window.__sv.top().constructor.name);
  const shoot = async (shot) => {
    if (shot !== name.replace(/-landscape$/, '')) return;
    const { png } = await capture(page);
    writeFileSync(`${OUT}/${name}.png`, png);
    console.log(`ts_shots: ${name} (the flow's ${sc.flow}${sc.landscape ? ', sideways' : ''}) -> ${OUT}/${name}.png`);
  };
  const until = async (kind, max = 900, batch = 10) => {
    for (let done = 0; ; done += batch) {
      if ((await top()) === kind) return true;
      if (done >= max) {
        errors.push(`${kind}: not reached in ${max} steps`);
        return false;
      }
      await step(page, batch, batch);
    }
  };
  /** screens.gd's _open_briefing in the full game. */
  const openBriefing = async () => {
    await page.evaluate(() => window.__sv.game.input.pushTap(4, 4));
    await step(page, 1);
    await page.evaluate(() => {
      const f = window.__sv.flow;
      f.glitch(() => f.playWithBriefing(1));
    });
    await step(page, 24);
    if ((await top()) !== 'BriefingScene') await step(page, 30);
    if ((await top()) !== 'BriefingScene') errors.push(`the briefing did not open (${await top()})`);
  };
  if (sc.flow === 'title') {
    // Sideways: the title built again in the turned view, as the Godot run builds it at boot (--size=860x400).
    if (sc.landscape) {
      await page.evaluate(() => window.__sv.flow.toTitle());
      await settle(page);
    }
    await step(page, 120);
    await shoot('title');
  } else if (sc.flow === 'edition') {
    await page.evaluate(async () => {
      const m = await import('/src/core/flow/greenZoneFlow.ts');
      window.__gzflow = new m.GreenZoneFlow(window.__sv.game);
      window.__gzflow.toTitle();
    });
    await settle(page);
    await step(page, 120);
    await shoot('edition-title');
  } else if (sc.flow === 'flow') {
    await step(page, 90);
    await openBriefing();
    await step(page, 84);
    await shoot('gz-briefing');
    await page.evaluate(() => window.__sv.game.input.pushTap(108, 250));
    await step(page, 30);
    await page.evaluate(() => (window.__sv.game.input.override = { x: 0, y: -0.7 }));
    await step(page, 30);
    await page.evaluate(() => (window.__sv.game.input.override = null));
    await page.evaluate(() => window.__sv.game.input.trigger('menu'));
    await step(page, 24);
    if ((await top()) !== 'PauseScene') errors.push(`the pause menu did not open (${await top()})`);
    await shoot('gz-pause');
    await page.evaluate(() => window.__sv.game.input.trigger('back'));
    await step(page, 18);
    await page.evaluate(() => {
      const s = window.__sv.scene();
      s.rules.stats.coins = 10;
      s.teleport(s.map.exit.x + 1.2, s.map.exit.y + 1.2);
      window.__sv.game.input.override = { x: 0, y: -0.7 };
    });
    await until('SupervillainedScene', 900, 2);
    await page.evaluate(() => (window.__sv.game.input.override = null));
    await step(page, 4);
    await shoot('gz-snap');
    await step(page, 42);
    await shoot('gz-supervillained');
    await until('LevelEndScene');
    await step(page, 252);
    await shoot('gz-level-end');
  } else if (sc.flow === 'over') {
    await step(page, 90);
    await openBriefing();
    await step(page, 84);
    await page.evaluate(() => window.__sv.game.input.pushTap(108, 250));
    await step(page, 30);
    for (let k = 0; k < 2; k++) {
      await page.evaluate(() => {
        const s = window.__sv.scene();
        s.player.invulnerable = 0;
        s.rules.hunger.value = 0.01;
      });
      await step(page, 54);
    }
    await until('GameOverScene');
    await step(page, 90);
    await shoot('gz-game-over');
  }
  await page.context().close();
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
    if (sc.flow) {
      await flowShot(name, sc);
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
