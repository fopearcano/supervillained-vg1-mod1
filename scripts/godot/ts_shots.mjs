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
 * builds both in the turned view at boot); the walk's screens as screens.gd's recipe_gz_flow_walk reaches them in the full game (gz-briefing,
 * gz-pause, gz-snap, gz-supervillained, gz-level-end: a tap on the title's corner, `flow.glitch(() =>
 * flow.playWithBriefing(1))`, the lock's gz-flow steps from the briefing on; the baselines of those names came through
 * the story's card and keep its SKIP SCENE and CONTINUE: `godot:compare -- --own` compares with these; since phase 09
 * screens.gd's upright gz-flow recipe goes through the story as the lock does and is compared with the baselines, only
 * its -landscape names keep this path) and gz-game-over
 * (starving twice), each with its -landscape twin where screens.gd has one.
 *
 * The scenarios (phase 07): DEBUG > STORY UI, the story's UI in turn (godot/src/automation/story_ui_scene.gd; its TS twin
 * scripts/godot/story_ui.ts, imported in the page and mounted as the game's only scene over the sprite viewer the page
 * boots on, `?debug=sprites&char=zampano`): story-ui-<moment> and story-ui-<moment>-landscape for each moment of its
 * STORY_UI_MOMENTS (line, line-old-word, prof, choice, choice-picked, card, notice, showcase, visor, fog). One run per
 * orientation plays the whole schedule (the module's STORY_UI_INPUTS and STORY_UI_MOMENTS, in step order, harness.mjs's
 * `step` from event to event: batches of at most 60 steps, one render each), checks every moment's state (the line
 * fully typed, the three options, the card's TAP, the two notices, the showcase at full alpha, the visor down, the fog)
 * and that the script ends at STORY_UI_FINISHED, and takes the shots asked for on the way. Sideways, the page is turned
 * to 860 x 400 before the mount.
 *
 * The scenarios (phase 10): the stages of levels 2 and 3 as scripts/capture_environment_screens.mjs shows them
 * (`npm run screens:environments`: one shot per story stage, a few with Zampano put at a place, level 3's landmarks), but
 * stepped and seeded in the harness so that the Godot twin (screens.gd's recipe_env) shoots the same moment:
 * env-<bank>-<label> (bank "new" or "current"; ENV_SHOTS) and, for level 3's three stages in the vibrant bank, their
 * -landscape twins: the page at `?story=<id>&art=<bank>`, 30 steps, then the scene skipped on (debugSkip, 6 steps) until
 * its stage is the one named (at most 100 times), the dialogue box and the cards hidden (the environment script meant
 * to: it read a `root` the two containers lack), Zampano put at the place given (the camera snapped on him), ENV_AFTER
 * steps, the shot.
 *
 * The scenarios (phase 11): the mini-games' boards as scripts/screenshot.mjs's `minigames` scenario shoots them, but
 * stepped and seeded in the harness so that the Godot twin (screens.gd's recipe_mg, MG_SHOTS: the same list) shoots the
 * same moment: mg-parade, mg-rowing, mg-parade-retry, mg-boat-rough, mg-boat through the real 4.1, 4.2 and 4.3
 * (`?story=<id>`), mg-ladders, mg-tug-row, mg-tug through the TS twin of the port's DEBUG > GAMES
 * (scripts/godot/debug_games.ts, imported in the page and mounted as the game's only scene over the sprite viewer the
 * page boots on), each with its -landscape twin (the page turned to 860 x 400 first). The scenario's wall-clock waits
 * are steps at 60 a second (the fraction of a step carried to the next wait), its waitForFunctions are asked before each
 * step, its keys are KeyboardEvents dispatched on the window (a key down and a key up): the page, 300 ms, skipped on to
 * the mini-game (140 ms between skips), the shot's presses, the shot (its draws printed, as the Godot shot prints its).
 *
 * The scenarios (phase 12): the lock's story stages held sideways, story-5.4-landscape (the letter) and
 * story-6.2-landscape (the walk after the talk): the page at `?story=<id>` turned to 860 x 400, then the lock's
 * `stage(id)` recipe (scripts/lockCaptures.mjs: 30 steps, skipped on (debugSkip, 6 steps) to a WalkStep, MiniGameStep or
 * AskStep, 54 steps, the shot), as screens.gd's recipe_story_5_4 and recipe_story_6_2 play it in a window held
 * sideways; and the flying bridge's board through the TS twin of DEBUG > GAMES's BRIDGE (7.7), mg-bridge and
 * mg-bridge-landscape: the board's state read before each step (`look`), Space when a drop now bites with room to spare,
 * held, the rope against the needle (ArrowLeft / ArrowRight), until a man is over and the next MG_BRIDGE_CROSSING of his
 * way across (screens.gd's bridge_held, the same rule; both print the state at the shot). The word boards through their
 * sub-levels as scripts/screenshot.mjs's `minigames` shoots them (its `letter`, `letter-answer` and `rumour`), stepped:
 * mg-letter, mg-letter-answer (`?story=5.4`) and mg-rumour (`?story=6.2`), each with its -landscape twin; a tap on a
 * button (`tapGame`) is `input.pushTap` at its middle.
 *
 * The scenarios (phase 13): level 7's lock stages held sideways, story-7.1-landscape (the look from the camp, the city
 * in saturated colour) and story-7.5-landscape (the chests carried out of the palace), the phase 12 recipe; and level 7's
 * stages of scripts/capture_environment_screens.mjs as phase 10's envShot shoots them: env-<bank>-ch07-city (7.1),
 * -ch07-field (7.2), -ch07-palace (7.6), -ch07-breach (7.7) in both banks, and env-new-ch07-city-landscape.
 *
 * The scenarios (phase 14): level 8's lock stage held sideways, story-8.1-landscape (the errand's walk: the scraps of the
 * dream's places floating in the dark), the phase 12 recipe; level 8's stages of scripts/capture_environment_screens.mjs
 * as phase 10's envShot shoots them: env-<bank>-ch08-shattered (8.1), -ch08-study (8.2), -ch08-neighborhood (8.3) in
 * both banks, and env-new-ch08-study-landscape (envShot's sideways pages now snap the camera of the stage they booted
 * on again after the turn, as a page opened sideways has it: the study's camera, held back by the upright view, would
 * glide from the upright snap); and the ending's card, ending-knight and ending-witness (each with its
 * -landscape twin): the page at the title (no query; turned to 860 x 400 first for -landscape), the story's campaign
 * replaced by a new one (systems/campaign/rules.ts newCampaign) with ENDING_SHOTS' flags and meters set over its own and
 * the book's values and marvels pushed (`__sv.flow.story.state`), then StoryFlow's private `showEnding()` (what the flow
 * does after the last scene: the ending's card, endingCard of that campaign, over black, replacing the stack),
 * ENDING_AFTER steps, the shot (screens.gd's recipe_ending, step for step).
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
 * recipe_gz_flow_walk, recipe_gz_game_over). */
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
/** DEBUG > STORY UI (phase 07): its moments, in step order (scripts/godot/story_ui.ts STORY_UI_MOMENTS: checked). */
const STORY_UI_MOMENTS = ['line', 'line-old-word', 'prof', 'choice', 'choice-picked', 'card', 'notice', 'showcase', 'visor', 'fog'];
for (const m of STORY_UI_MOMENTS) {
  SCENARIOS[`story-ui-${m}`] = { storyUi: m };
  SCENARIOS[`story-ui-${m}-landscape`] = { storyUi: m, landscape: true };
}
/**
 * The stages of levels 2 and 3 (phase 10), of level 7 (phase 13) and of level 8 (phase 14; godot/src/automation/screens.gd
 * ENV_SHOTS, the same list): label ->
 * [sub-level, the stage it shows, where Zampano stands (grid gx, gy) or null]. scripts/capture_environment_screens.mjs's.
 */
const ENV_SHOTS = {
  'ch02-jerusalem': ['2.1', 'jerusalem', null],
  'ch02-fair': ['2.2', 'fair', null],
  'ch02-road': ['2.3', 'road', null],
  'ch03-venice': ['3.1', 'venice', null],
  'ch03-lido': ['3.2', 'lido', null],
  'ch03-stMarks': ['3.3', 'stMarks', null],
  'ch03-venice-piazza': ['3.1', 'venice', [11.5, 55.5]],
  'ch03-venice-molo': ['3.1', 'venice', [20.5, 50.5]],
  'ch03-lido-sanNicolo': ['3.2', 'lido', [18.5, 26.5]],
  'ch03-lido-camp': ['3.2', 'lido', [46.5, 27.5]],
  'ch03-stMarks-apse': ['3.3', 'stMarks', [13.5, 4.5]],
  'ch03-venice-arsenale': ['3.1', 'venice', [6.5, 9.5]],
  'ch07-city': ['7.1', 'city', null],
  'ch07-field': ['7.2', 'field', null],
  'ch07-palace': ['7.6', 'palace', null],
  'ch07-breach': ['7.7', 'breach', null],
  'ch08-shattered': ['8.1', 'shattered', null],
  'ch08-study': ['8.2', 'study', null],
  'ch08-neighborhood': ['8.3', 'neighborhood', null],
};
/** Steps after the stage is set and Zampano placed (scripts/capture_environment_screens.mjs waits 350 ms). */
const ENV_AFTER = 21;
for (const bank of ['new', 'current']) {
  for (const [label, spec] of Object.entries(ENV_SHOTS)) {
    SCENARIOS[`env-${bank}-${label}`] = { env: [bank, ...spec] };
    if (bank === 'new' && ['ch03-venice', 'ch03-lido', 'ch03-stMarks', 'ch07-city', 'ch08-study'].includes(label)) SCENARIOS[`env-${bank}-${label}-landscape`] = { env: [bank, ...spec], landscape: true };
  }
}

/**
 * The mini-games' boards (phase 11; godot/src/automation/screens.gd MG_SHOTS, the same list): name -> [how the page
 * opens ('story': `?story=<id>`; 'games': the TS twin of DEBUG > GAMES's game, mounted), the sub-level or the game's
 * key, which mini-game of the scene]. scripts/screenshot.mjs's `minigames`, stepped.
 */
const MG_SHOTS = {
  'mg-parade': ['story', '4.1', 1],
  'mg-rowing': ['story', '4.3', 1],
  'mg-parade-retry': ['story', '4.1', 1],
  'mg-boat-rough': ['story', '4.2', 1],
  'mg-boat': ['story', '4.2', 1],
  'mg-ladders': ['games', 'ladders', 1],
  'mg-tug-row': ['games', 'tug-row', 1],
  'mg-tug': ['games', 'tug', 1],
  'mg-bridge': ['games', 'bridge', 1],
  'mg-letter': ['story', '5.4', 1],
  'mg-letter-answer': ['story', '5.4', 1],
  'mg-rumour': ['story', '6.2', 1],
};
/** The beat games' tempo as the scenario writes it (STORY.PARADE.BPM 72, STORY.ROWING.BPM 64). */
const MG_BPM = { 'mg-parade': 72, 'mg-rowing': 64 };
for (const [name, spec] of Object.entries(MG_SHOTS)) {
  SCENARIOS[name] = { mg: spec };
  SCENARIOS[`${name}-landscape`] = { mg: spec, landscape: true };
}
/** mg-bridge (screens.gd MG_BRIDGE_CROSSING, MG_BRIDGE_LEAN, MG_BRIDGE_MAX): the shot when the second man over is this
 * share of his way, the first over; held, a rope hauled whenever the needle leans more than this; at most this many steps. */
const MG_BRIDGE_CROSSING = 0.45;
const MG_BRIDGE_LEAN = 0.12;
const MG_BRIDGE_MAX = 1800;

/** The lock's story stages held sideways (phase 12; screens.gd recipe_story_5_4, recipe_story_6_2; phase 13:
 * recipe_story_7_1, recipe_story_7_5; phase 14: recipe_story_8_1): name -> sub-level. */
const STORY_STAGE_SHOTS = {
  'story-5.4-landscape': '5.4',
  'story-6.2-landscape': '6.2',
  'story-7.1-landscape': '7.1',
  'story-7.5-landscape': '7.5',
  'story-8.1-landscape': '8.1',
};
/** scripts/lockCaptures.mjs's `stage(id)`: steps before the skips, steps after. */
const STAGE_BEFORE = 30;
const STAGE_AFTER_SKIP = 54;
for (const [name, id] of Object.entries(STORY_STAGE_SHOTS)) SCENARIOS[name] = { story: id, landscape: name.endsWith('-landscape') };

/**
 * The ending cards (phase 14; godot/src/automation/screens.gd ENDING_SHOTS, the same list): shot -> what the campaign
 * that ends holds over a new one: its flags (the oath of 7.8 decides the ending: 'enforced' THE KNIGHT, anything else
 * THE WITNESS), its meters (Grace and Standing pick the endings' two notes: the knight's high Grace and low Standing,
 * the witness's low Grace and fond Standing, the longest notes), the book's values and marvels (their counts on the
 * card; the knight's are the "first" playtest's at its end, docs/baselines/save-first.json) and the ending the card must
 * name (rules.ts `ending`).
 */
const ENDING_SHOTS = {
  'ending-knight': {
    flags: { oath: 'enforced', lamp: 'declared' },
    meters: { sentiment: 44, supervillained: 100, grace: 99, standing: 31 },
    values: ['Comradeship', 'Physical courage', 'Kept oaths', 'An honest share', 'Resistance'],
    marvels: ['THE HORSE TRANSPORTS', 'THE GALLEYS', 'THE GREAT SHIPS', 'THE FLEET LEAVING VENICE', 'THE GREAT WALLS',
      'THE GOLDEN DOMES', 'THE CITY OF ROOFS', 'THE CARVED COLUMN', 'A LAMP IN A COURTYARD', 'THE BRONZE HERCULES',
      "THE PALACE OF THE LION'S MOUTH", 'THE HIPPODROME', 'THE GREAT CHURCH', 'AN EMPTY PEDESTAL'],
    ending: 'knight',
  },
  'ending-witness': {
    flags: { oath: 'silent' },
    meters: { sentiment: 59, supervillained: 93, grace: 34, standing: 64 },
    values: ['Comradeship', 'Physical courage', 'Resistance'],
    marvels: ['THE HORSE TRANSPORTS', 'THE GALLEYS', 'THE GREAT SHIPS', 'THE FLEET LEAVING VENICE', 'THE GREAT WALLS',
      'THE GOLDEN DOMES', 'THE CITY OF ROOFS', 'THE CARVED COLUMN', 'A LAMP IN A COURTYARD'],
    ending: 'alpha',
  },
};
/** Steps of the ending card before its shot (screens.gd ENDING_AFTER: one second, TAP TO CONTINUE lit from 0.8 to 1.2 s). */
const ENDING_AFTER = 60;
for (const name of Object.keys(ENDING_SHOTS)) {
  SCENARIOS[name] = { ending: name };
  SCENARIOS[`${name}-landscape`] = { ending: name, landscape: true };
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

/** A stage of levels 2 and 3 (phase 10, see the header): the story page, skipped on to the stage, the shot. */
async function envShot(name, sc) {
  const [bank, story, map, at] = sc.env;
  const errors = [];
  const query = `?story=${story}&art=${bank}`;
  const page = await openStepped(browser, { port: PORT, query, seed: 1, onError: (e) => errors.push(e) });
  if (sc.landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
    // Phase 14: the stage the page booted on has its camera snapped again in the turned view, as a page opened
    // sideways has it (and the Godot run, which builds the scene sideways from the start). The harness's page boots
    // upright: a camera the upright view held back (8.2's study, clamped at y 114) would otherwise glide for seconds
    // from that snap after the turn (1 px off at the shot). A camera nothing held back (Venice, the Lido, the city)
    // snaps where it was: those shots do not change.
    await page.evaluate(() => {
      const s = window.__sv.top();
      if (s.mapKey && s.world) s.world.snapCamera();
    });
  }
  await step(page, 30);
  let actual = null;
  for (let k = 0; k < 100; k++) {
    actual = await page.evaluate(() => window.__sv.top().mapKey ?? null);
    if (actual === map) break;
    const skipped = await page.evaluate(() => {
      const s = window.__sv.top();
      if (!s.debugSkip) return false;
      s.debugSkip();
      return true;
    });
    if (!skipped) break;
    await step(page, 6);
  }
  if (actual !== map) errors.push(`expected the stage ${map}, got ${actual}`);
  const info = await page.evaluate((at) => {
    const s = window.__sv.top();
    s.dialogue.visible = false;
    s.cards.visible = false;
    let placed = true;
    if (at) {
      if (!s.world.map.isWalkable(Math.floor(at[0]), Math.floor(at[1]))) placed = false;
      else {
        s.player.setPosition(at[0], at[1]);
        s.world.snapCamera();
      }
    }
    const g = window.__sv.game;
    return { placed, art: window.__sv.art().bank, w: g.width, h: g.height };
  }, at);
  if (!info.placed) errors.push(`(${at}) is not walkable on ${map}`);
  if (info.art !== bank) errors.push(`the art bank is ${info.art}, not ${bank}`);
  if (!!sc.landscape !== info.w > info.h) errors.push(`the view is ${info.w}x${info.h}`);
  await step(page, ENV_AFTER);
  const { png, draws } = await capture(page);
  writeFileSync(`${OUT}/${name}.png`, png);
  await page.context().close();
  console.log(`ts_shots: ${name} (${query}, ${map}${at ? ` at ${at.join(', ')}` : ''}${sc.landscape ? ', sideways' : ''}) -> ${OUT}/${name}.png (draws ${draws})`);
  for (const e of errors) problems.push(`${name}: ${e}`);
}

/** A lock story stage held sideways (phase 12, see the header): the page turned, the lock's `stage(id)` recipe, the shot. */
async function storyShot(name, sc) {
  const errors = [];
  const query = `?story=${sc.story}`;
  const page = await openStepped(browser, { port: PORT, query, seed: 1, onError: (e) => errors.push(e) });
  if (sc.landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
  }
  const info = await page.evaluate(() => {
    const g = window.__sv.game;
    return { top: window.__sv.top().constructor.name, w: g.width, h: g.height };
  });
  if (info.top !== 'StoryScene') errors.push(`the top scene is ${info.top}, not a story scene`);
  if (!!sc.landscape !== info.w > info.h) errors.push(`the view is ${info.w}x${info.h}`);
  await step(page, STAGE_BEFORE);
  // lockCaptures.mjs's skipTo(h, ['WalkStep', 'MiniGameStep', 'AskStep']).
  const kinds = ['WalkStep', 'MiniGameStep', 'AskStep'];
  let reached = null;
  for (let k = 0; k < 80; k++) {
    const st = await page.evaluate(() => window.__sv.top().debugState?.() ?? null);
    if (!st) break;
    if (kinds.includes(st.step)) {
      reached = st.step;
      break;
    }
    await page.evaluate(() => window.__sv.top().debugSkip());
    await step(page, 6);
  }
  if (!reached) errors.push(`no ${kinds.join('/')} reached`);
  else await step(page, STAGE_AFTER_SKIP);
  const { png, draws } = await capture(page);
  writeFileSync(`${OUT}/${name}.png`, png);
  await page.context().close();
  console.log(`ts_shots: ${name} (${query}, ${reached ?? 'nothing'} + ${STAGE_AFTER_SKIP} steps${sc.landscape ? ', sideways' : ''}, view ${info.w}x${info.h}) -> ${OUT}/${name}.png (draws ${draws})`);
  for (const e of errors) problems.push(`${name}: ${e}`);
}

/** The ending's card (phase 14, see the header): the title's page, the campaign replaced, showEnding, the shot. */
async function endingShot(name, sc) {
  const errors = [];
  const page = await openStepped(browser, { port: PORT, query: '', seed: 1, onError: (e) => errors.push(e) });
  if (sc.landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
  }
  const info = await page.evaluate(async (spec) => {
    const { newCampaign, ending } = await import('/src/systems/campaign/rules.ts');
    const st = newCampaign();
    Object.assign(st.flags, spec.flags);
    Object.assign(st.meters, spec.meters);
    st.book.values.push(...spec.values);
    st.book.marvels.push(...spec.marvels);
    const story = window.__sv.flow.story;
    story.state = st;
    story.showEnding();
    const g = window.__sv.game;
    return { ending: ending(st), top: window.__sv.top().constructor.name, w: g.width, h: g.height };
  }, ENDING_SHOTS[sc.ending]);
  await settle(page);
  if (info.ending !== ENDING_SHOTS[sc.ending].ending) errors.push(`the campaign ends ${info.ending}, not ${ENDING_SHOTS[sc.ending].ending}`);
  if (info.top !== 'StoryCardScene') errors.push(`the top scene is ${info.top}, not the ending's card`);
  if (!!sc.landscape !== info.w > info.h) errors.push(`the view is ${info.w}x${info.h}`);
  await step(page, ENDING_AFTER);
  const after = await page.evaluate(() => window.__sv.top().constructor.name);
  if (after !== 'StoryCardScene') errors.push(`the ending's card closed (${after})`);
  const { png, draws } = await capture(page);
  writeFileSync(`${OUT}/${name}.png`, png);
  await page.context().close();
  console.log(`ts_shots: ${name} (the ending ${info.ending}, ${ENDING_AFTER} steps${sc.landscape ? ', sideways' : ''}, view ${info.w}x${info.h}) -> ${OUT}/${name}.png (draws ${draws})`);
  for (const e of errors) problems.push(`${name}: ${e}`);
}

/** A mini-game's board (phase 11, see the header): screenshot.mjs's `minigames` recipe for it, stepped; the shot. */
async function mgShot(name, sc) {
  const [how, what, nth] = sc.mg;
  const shotName = name.replace(/-landscape$/, '');
  const errors = [];
  const query = how === 'story' ? `?story=${what}` : '?debug=sprites&char=zampano';
  const page = await openStepped(browser, { port: PORT, query, seed: 1, onError: (e) => errors.push(e) });
  if (sc.landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
  }
  if (how === 'games') {
    await page.evaluate(async (key) => {
      const m = await import('/scripts/godot/debug_games.ts');
      m.mountDebugGame(window.__sv.game, key);
    }, what);
    await settle(page);
  }
  const info = await page.evaluate(() => {
    const g = window.__sv.game;
    return { top: window.__sv.top().constructor.name, w: g.width, h: g.height };
  });
  if (info.top !== 'StoryScene') errors.push(`the top scene is ${info.top}, not a story scene`);
  if (!!sc.landscape !== info.w > info.h) errors.push(`the view is ${info.w}x${info.h}`);
  // The scenario's waits, in steps at 60 a second (screens.gd's wait_ms).
  let units = 0;
  const waitMs = async (ms) => {
    units += ms * 60;
    const n = Math.floor(units / 1000);
    units -= n * 1000;
    if (n > 0) await step(page, n);
  };
  const key = (code) =>
    page.evaluate((c) => {
      window.dispatchEvent(new KeyboardEvent('keydown', { code: c, key: c }));
      window.dispatchEvent(new KeyboardEvent('keyup', { code: c, key: c }));
    }, code);
  /** waitForFunction stepped (screens.gd's until_step): `pred` (run in the page) before each step, at most `max` steps. */
  const until = async (pred, arg, what, max) => {
    for (let k = 0; k <= max; k++) {
      if (await page.evaluate(pred, arg)) return true;
      if (k < max) await step(page, 1);
    }
    errors.push(`${what}: not reached in ${max} steps`);
    return false;
  };
  await waitMs(300);
  // skipTo(page, 'MiniGameStep', nth), 140 ms between skips.
  let seen = 0;
  let reached = false;
  for (let k = 0; k < 60; k++) {
    const st = await page.evaluate(() => window.__sv.top().debugState?.() ?? null);
    if (!st) break;
    if (st.step === 'MiniGameStep' && ++seen >= nth) {
      reached = true;
      break;
    }
    await page.evaluate(() => window.__sv.top().debugSkip());
    await waitMs(140);
  }
  let ok = reached;
  if (!reached) errors.push(`${what}: no mini-game reached`);
  if (ok && (shotName === 'mg-parade' || shotName === 'mg-rowing')) {
    const bpm = MG_BPM[shotName];
    for (let k = 0; k < 3 && ok; k++) {
      ok = await until((at) => (window.__sv.top().current?.game?.time ?? -99) >= at, (k * 60) / bpm - 0.02, `the beat game's clock at beat ${k}`, 900);
      if (ok) await key('Space');
    }
    await waitMs(150);
  } else if (ok && shotName === 'mg-parade-retry') {
    ok = await until(() => !!window.__sv.top().current?.choice?.live, null, "the parade's TRY AGAIN", 1500);
    if (ok) await key('ArrowDown');
    await waitMs(150);
  } else if (ok && shotName === 'mg-boat-rough') {
    for (let k = 0; k < 12; k++) {
      await key('Space');
      await waitMs(100);
    }
    await waitMs(1300);
    const rough = () => page.evaluate(() => window.__sv.top().debugState?.().metrics.minis.includes('BoatGame:won(rough)') ?? false);
    for (let k = 0; k < 25 && !(await rough()); k++) {
      await key('Space');
      await waitMs(520);
    }
    if (!(await rough())) errors.push('4.2: no rough crossing');
    await waitMs(300);
  } else if (ok && shotName === 'mg-boat') {
    for (let k = 0; k < 5; k++) {
      await key('Space');
      await waitMs(520);
    }
    await key('Space');
    await waitMs(60);
    await key('Space');
    await waitMs(200);
  } else if (ok && shotName === 'mg-ladders') {
    for (let k = 0; k < 9; k++) {
      await key('ArrowUp');
      await waitMs(160);
    }
    await waitMs(900);
  } else if (ok && (shotName === 'mg-tug-row' || shotName === 'mg-tug')) {
    for (let k = 0; k < 8; k++) {
      await key('Space');
      await waitMs(140);
    }
  } else if (ok && (shotName === 'mg-letter' || shotName === 'mg-letter-answer' || shotName === 'mg-rumour')) {
    /** screens.gd's tap_button: a tap at the middle of the running word game's button `id`. */
    const tapButton = async (id) => {
      const done = await page.evaluate((id) => {
        const b = window.__sv.top().current?.game?.buttons?.find((q) => q.id === id);
        if (!b) return false;
        window.__sv.game.input.pushTap(b.x + b.w / 2, b.y + b.h / 2);
        return true;
      }, id);
      if (!done) errors.push(`the word game has no button ${id}`);
      return done;
    };
    if (shotName === 'mg-rumour') {
      await waitMs(7800);
      // The first two pieces placed with taps, then a wrong one (it blinks red, a red line in the heading's place).
      for (const id of ['0', '1', '3']) {
        if (!(await tapButton(id))) break;
        await waitMs(250);
      }
      await key('ArrowDown');
      await waitMs(300);
    } else {
      await waitMs(500);
      // A word changed with a tap, then the highlight shown with the keys.
      if (await tapButton('slot1')) {
        await waitMs(200);
        await key('ArrowDown');
        await waitMs(300);
        if (shotName === 'mg-letter-answer' && (await tapButton('send'))) await waitMs(600);
      }
    }
  } else if (ok && shotName === 'mg-bridge') {
    // screens.gd's bridge_held, step for step: before each step the board's state (its bridge_look, the rule in
    // bridge_state, which test_screens_recipes.gd checks at its bounds: keep the two in step); on the drop, Space
    // when a drop now bites with room to spare; held, the rope against the needle; until a man is over and the next is
    // MG_BRIDGE_CROSSING of his way.
    const guard = await page.evaluate(async () => (await import('/src/config/index.ts')).STORY.CHOICE_GUARD);
    const look = () =>
      page.evaluate((guard) => {
        const g = window.__sv.top().current?.game;
        if (!g || g.constructor.name !== 'BridgeGame') return null;
        const { s, cfg } = g;
        // tipAt and nearestOpening (systems/story/flyingBridge.ts), written out.
        const x = Math.sin(cfg.SWING_RATE * s.t) * cfg.SWING;
        const lift = (1 + Math.sin(cfg.SWELL_RATE * s.t - Math.PI / 2)) / 2;
        let k = 0;
        for (let j = 1; j < cfg.OPENINGS.length; j++) if (Math.abs(cfg.OPENINGS[j] - x) < Math.abs(cfg.OPENINGS[k] - x)) k = j;
        const good =
          s.lock <= 0 && s.t >= guard && s.axeT > 0.05 && lift >= cfg.CREST + 0.02 && k !== s.axe && Math.abs(x - cfg.OPENINGS[k]) < cfg.BITE_X * 0.5;
        return { phase: s.phase, t: s.t, lock: s.lock, needle: s.needle, crossed: s.crossed, crossing: s.crossT / cfg.CROSS_EACH, misses: s.misses, tears: s.tears, good };
      }, guard);
    /** screens.gd's bridge_line. */
    const line = (b) => (b ? `${b.phase}, ${['t', 'lock', 'needle', 'crossed', 'crossing', 'misses', 'tears'].map((f) => `${f} ${b[f].toFixed(6)}`).join(', ')}` : 'no bridge');
    let held = false;
    let b = null;
    for (let k = 0; k <= MG_BRIDGE_MAX; k++) {
      b = await look();
      if (!b) break;
      if (b.phase === 'hold' && b.crossed >= 1 && b.crossing >= MG_BRIDGE_CROSSING) {
        console.log(`ts_shots: mg-bridge at step ${k}: ${line(b)}`);
        held = true;
        break;
      }
      if (k === MG_BRIDGE_MAX) break;
      if (b.phase === 'drop') {
        if (b.good) await key('Space');
      } else if (Math.abs(b.needle) > MG_BRIDGE_LEAN) await key(b.needle > 0 ? 'ArrowLeft' : 'ArrowRight');
      await step(page, 1);
    }
    if (!held) errors.push(`the flying bridge: no man halfway over in ${MG_BRIDGE_MAX} steps (${line(b)})`);
  }
  const { png, draws } = await capture(page);
  writeFileSync(`${OUT}/${name}.png`, png);
  await page.context().close();
  console.log(`ts_shots: ${name} (${how === 'story' ? `?story=${what}` : `DEBUG > GAMES ${what}`}${sc.landscape ? ', sideways' : ''}, view ${info.w}x${info.h}) -> ${OUT}/${name}.png (draws ${draws})`);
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

/**
 * Runs in the page at a moment of DEBUG > STORY UI (window.__storyUi, the StoryScene): what is wrong with the state the
 * moment must show, or null.
 */
function storyUiMomentProblem(m) {
  const s = window.__storyUi;
  const d = s.dialogue;
  let cur = s.runner.current;
  while (cur && cur.constructor.name === 'ResumeStep') cur = cur.inner;
  const kind = cur?.constructor.name ?? null;
  const shown = () => (d.visible ? `${d.typing ? 'typing ' : ''}${JSON.stringify(d.full)}` : 'nothing');
  /** A line said by `speaker`, fully typed (the step's own text). */
  const line = (speaker) => {
    if (kind !== 'SayStep' || cur.speaker !== speaker) return `the step is ${kind} (${cur?.speaker ?? '-'}), not ${speaker}'s line`;
    if (!d.visible || d.typing || d.full !== cur.text) return `the dialogue shows ${shown()}, not the whole line`;
    return null;
  };
  const SENTIMENT_LEFT = 10;
  switch (m) {
    case 'line':
      return line('watson');
    case 'line-old-word':
      return line('confusione');
    case 'prof':
      return line('professor');
    case 'choice': {
      if (kind !== 'AskStep') return `the step is ${kind}, not the choice`;
      const v = cur.views;
      if (d.choiceList.buttons.length !== 3 || v.length !== 3) return `${d.choiceList.buttons.length} options shown`;
      if (!v[0].label.endsWith('(-10 SENTIMENT)') || v[0].locked) return `the first option is ${JSON.stringify(v[0])}`;
      if (v[1].locked) return `the second option is locked (${v[1].locked})`;
      if (v[2].locked !== 'HE NEVER LOOKED AT THE SHIPS' || !d.choiceList.buttons[2].locked) return `the third option is ${JSON.stringify(v[2])}`;
      return null;
    }
    case 'choice-picked': {
      const p = line('zampano');
      if (p) return p;
      if (d.full !== 'WE TOOK THE CROSS TO GO TO JERUSALEM.') return `Zampano says ${JSON.stringify(d.full)}`;
      if (s.state.meters.sentiment !== SENTIMENT_LEFT) return `Sentiment is ${s.state.meters.sentiment}, not ${SENTIMENT_LEFT}`;
      return null;
    }
    case 'card':
      if (kind !== 'CardStep' || !s.cards.visible || s.cards.shown?.big !== 'JERUSALEM') return `the step is ${kind}, the card ${JSON.stringify(s.cards.shown)}`;
      return s.cards.tap.visible ? null : 'the card shows no TAP';
    case 'notice': {
      const ns = s.notices.notices;
      const words = ns.map((n) => n.words);
      if (JSON.stringify(words) !== JSON.stringify(['+3 SUPERVILLAINED', '-2 STANDING'])) return `the notices are ${JSON.stringify(words)}`;
      if (!ns.every((n) => n.text.visible && n.text.alpha === 1)) return 'a notice is not showing in full';
      if (!s.hud.objectiveShown) return 'no objective in the HUD';
      if (!s.world.entities.some((e) => e.constructor.name === 'CarriedLabel')) return 'no carried label';
      return null;
    }
    case 'showcase':
      return s.showcase.visible && s.showcase.alpha === 1 ? null : `the showcase is ${s.showcase.visible ? `at alpha ${s.showcase.alpha}` : 'hidden'}`;
    case 'visor': {
      const gear = s.world.entities.find((e) => e.constructor.name === 'HeadGear');
      if (!gear?.worn || gear.kind !== 'bucket') return 'no bucket on his head';
      return s.visor === 0.86 && s.visorStyle === 'bucket' ? null : `the visor is at ${s.visor} (${s.visorStyle})`;
    }
    case 'fog':
      return s.fog === 0.82 ? null : `the fog is at ${s.fog}`;
  }
  return `no moment ${m}`;
}

/** DEBUG > STORY UI in one orientation (see the header): the whole schedule, the shots `names` taken on the way. */
async function storyUiShots(landscape, names) {
  const errors = [];
  const label = landscape ? 'story-ui, sideways' : 'story-ui';
  const page = await openStepped(browser, { port: PORT, query: '?debug=sprites&char=zampano', seed: 1, onError: (e) => errors.push(e) });
  if (landscape) {
    await page.setViewportSize(LANDSCAPE_VIEWPORT);
    await page.evaluate(() => window.__sv.game.resize());
    await settle(page);
  }
  const plan = await page.evaluate(async () => {
    const m = await import('/scripts/godot/story_ui.ts');
    window.__storyUi = m.mountStoryUi(window.__sv.game);
    const g = window.__sv.game;
    return { moments: m.STORY_UI_MOMENTS, inputs: m.STORY_UI_INPUTS, finished: m.STORY_UI_FINISHED, top: window.__sv.top().constructor.name, w: g.width, h: g.height };
  });
  await settle(page);
  if (plan.top !== 'StoryScene') errors.push(`the top scene is ${plan.top}, not the story scene`);
  if (landscape !== plan.w > plan.h) errors.push(`the view is ${plan.w}x${plan.h}`);
  if (JSON.stringify(Object.keys(plan.moments)) !== JSON.stringify(STORY_UI_MOMENTS)) errors.push(`the module's moments are ${Object.keys(plan.moments).join(', ')}`);
  const events = [
    ...plan.inputs.map((input) => ({ step: input.step, input })),
    ...Object.entries(plan.moments).map(([moment, at]) => ({ step: at, moment })),
  ].sort((a, b) => a.step - b.step);
  for (let k = 1; k < events.length; k++) if (events[k].step === events[k - 1].step) errors.push(`two events at step ${events[k].step}`);
  if (events[events.length - 1].step >= plan.finished) errors.push(`an event at or after the end (${plan.finished})`);
  const finished = () => page.evaluate(() => window.__storyUi.runner.finished);
  let at = 0;
  for (const e of events) {
    await step(page, e.step - at);
    at = e.step;
    if (e.moment) {
      const problem = await page.evaluate(storyUiMomentProblem, e.moment);
      if (problem) errors.push(`${e.moment} (step ${e.step}): ${problem}`);
      const name = `story-ui-${e.moment}${landscape ? '-landscape' : ''}`;
      if (!names.includes(name)) continue;
      const { png } = await capture(page);
      writeFileSync(`${OUT}/${name}.png`, png);
      console.log(`ts_shots: ${name} (${label}, step ${e.step}, view ${plan.w}x${plan.h}) -> ${OUT}/${name}.png`);
    } else if (e.input.key) {
      await page.evaluate((code) => {
        window.dispatchEvent(new KeyboardEvent('keydown', { code, key: code }));
        window.dispatchEvent(new KeyboardEvent('keyup', { code, key: code }));
      }, e.input.key);
    } else {
      await page.evaluate(([x, y]) => window.__sv.game.input.pushTap(x, y), landscape ? e.input.sideways : e.input.tap);
    }
  }
  // The end: the script is over at STORY_UI_FINISHED, not a step before.
  await step(page, plan.finished - 1 - at);
  if (await finished()) errors.push(`the script ended before step ${plan.finished}`);
  await step(page, 1);
  if (!(await finished())) errors.push(`the script has not ended at step ${plan.finished}`);
  await page.context().close();
  for (const e of errors) problems.push(`${label}: ${e}`);
}

const server = await startServer(PORT);
const browser = await launchBrowser();
const problems = [];
try {
  mkdirSync(OUT, { recursive: true });
  let castKey = null;
  /** The orientations of DEBUG > STORY UI already run (one run takes every shot of its orientation). */
  const storyUiRun = new Set();
  for (const name of wanted) {
    const sc = SCENARIOS[name];
    if (sc.storyUi) {
      const sideways = !!sc.landscape;
      if (!storyUiRun.has(sideways)) {
        storyUiRun.add(sideways);
        await storyUiShots(sideways, wanted.filter((n) => SCENARIOS[n].storyUi && !!SCENARIOS[n].landscape === sideways));
      }
      continue;
    }
    if (sc.stage) {
      await stageShot(name, sc);
      continue;
    }
    if (sc.walk) {
      await walkShot(name, sc);
      continue;
    }
    if (sc.env) {
      await envShot(name, sc);
      continue;
    }
    if (sc.flow) {
      await flowShot(name, sc);
      continue;
    }
    if (sc.mg) {
      await mgShot(name, sc);
      continue;
    }
    if (sc.story) {
      await storyShot(name, sc);
      continue;
    }
    if (sc.ending) {
      await endingShot(name, sc);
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
