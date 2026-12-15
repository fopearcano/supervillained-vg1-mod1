/**
 * The TS side of the traces (docs/godot-port/README.md, section 6, tier 2; phases/01-foundations.md, step F): one JSON
 * line per fixed step of the TS game, run in the deterministic harness exactly as scripts/playtest.mjs runs a
 * sub-level, so that the Godot port's runner (phase 05 on) can be compared with it step by step
 * (scripts/godot/trace_diff.mjs).
 *
 *   node scripts/godot/ts_trace.mjs --story=1.1 --steps=3600 --out=build/traces/ts-1.1.jsonl
 *   node scripts/godot/ts_trace.mjs --greenzone --inputs=scripts/godot/inputs/greenzone-walk.json --steps=1200
 *   npm run godot:trace -- --story=3.2        (phase 05 adds the Godot side to this command)
 *
 * Options: --story=X.Y (with ?auto=1 and the playtest's flags --skill 0.7, --ending knight, --choice first,
 * --difficulty knight, --seed 1, --max 420) or --greenzone (?skip=game, as scripts/lockCaptures.mjs opens the walk);
 * --steps=N (3600 by default); --out=<path> (build/traces/ts-<id>.jsonl by default); --inputs=<json>: input events at
 * step numbers, applied just before that step runs: [{"step": 1, "override": {"x": 0, "y": -0.7}}, {"step": 91,
 * "override": null}, {"step": 120, "trigger": "bark"}, {"step": 200, "pushTap": [108, 250]}] (checked first: a whole step
 * of 1 or more, only these fields, a trigger among src/core/input/types.ts's `Action`s; events past --steps never come).
 *
 * The run: the dev server, Chromium with Math.random seeded and the clock fixed (scripts/harness.mjs, openStepped);
 * for a story sub-level, as the playtest: localStorage cleared, the loop stopped, debugReset, debugPlay(id), settle;
 * then batches of 600 steps (sv.step(1) each, the lines collected inside the page), and at each batch's end the time
 * cap (debugSkipCurrent past --max game seconds, story only) and settle, where the TS's asynchronous loads land.
 *
 * Each line: step (1, 2, ...), scene (the top scene's class name), kind (the running story step's class name, as
 * debugState's `step`: "ResumeStep" for a step resumed after a cut-in, "Object" for the steps made as plain objects
 * (call, fx, wait, branch, stage...), null in the Green Zone and when no step runs), draws (Math.random draws so far:
 * __harness.draws), gx, gy (the player, unrounded), time (the scene's time; the Green Zone's stats time). A story scene
 * adds sub (its sub-level's id: a run goes on into the next sub-level, as the playtest's does, and the scene's class
 * stays the same), meters (the campaign's four, of this attempt), flags, metrics (restarts, caught, nerveBroken, ran,
 * walkTime, miniTime), minis (the mini-game results as the report writes them: "Boat:won", "Ladders:won(rough)"),
 * finished, and while a walk runs (the WalkStep itself or resumed, not while a card or a line cuts in), walk
 * (collected, time, nerve, thirst). Any other top scene writes only step, scene, kind (null), draws, and gx, gy, time
 * as null. The Green Zone adds its debugState() fields unrounded, flattened (facing, playerState, health, stars,
 * hunger, charges, progress, state, stats, treatsLeft, attack, pug, ambush, cats, balls). The continuous fields
 * (positions, every time, nerve, thirst, hunger, health, progress) are always written as "d:<16 hex digits>" bits, even
 * when whole; everything else as plain JSON: trace_diff.mjs tells them apart by that.
 */
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { launchBrowser, openStepped, settle, startServer, stopServer } from '../harness.mjs';

const argv = Object.fromEntries(
  process.argv.slice(2).map((a) => {
    const m = /^--([^=]+)(?:=(.*))?$/.exec(a);
    if (!m) throw new Error(`ts_trace: unknown argument ${a}`);
    return [m[1], m[2] ?? 'true'];
  }),
);
const STORY = argv.story ?? null;
const GREENZONE = argv.greenzone === 'true';
if (!STORY === !GREENZONE) {
  console.error('ts_trace: give --story=X.Y or --greenzone');
  process.exit(2);
}
const ID = STORY ?? 'greenzone';
const STEPS = Number(argv.steps ?? 3600);
if (!Number.isInteger(STEPS) || STEPS < 1) {
  console.error(`ts_trace: --steps must be a whole number of steps, 1 or more (${argv.steps})`);
  process.exit(2);
}
const OUT = argv.out ?? `build/traces/ts-${ID}.jsonl`;
const SKILL = Number(argv.skill ?? 0.7);
const ENDING = argv.ending === 'alpha' ? 'alpha' : 'knight';
const CHOICE = ['first', 'last', 'random'].includes(argv.choice) ? argv.choice : 'first';
const DIFFICULTY = ['squire', 'knight', 'crusader'].includes(argv.difficulty) ? argv.difficulty : 'knight';
const SEED = argv.seed === 'off' ? null : Number(argv.seed ?? 1) >>> 0;
const MAX_SUB_SECONDS = Number(argv.max ?? 420);
const PORT = Number(process.env.SV_PORT ?? 5260);
const BATCH = 600; // as the playtest: 10 s of game time per call
const INPUTS = argv.inputs ? JSON.parse(readFileSync(argv.inputs, 'utf8')) : [];
if (!Array.isArray(INPUTS)) {
  console.error('ts_trace: --inputs must hold a JSON array of events');
  process.exit(2);
}
/** The game's actions (the `Action` union of src/core/input/types.ts, read from the source so the list cannot go stale). */
const ACTIONS = (() => {
  const m = /export type Action =([^;]*);/.exec(readFileSync('src/core/input/types.ts', 'utf8'));
  if (!m) throw new Error('ts_trace: no `export type Action` in src/core/input/types.ts');
  return new Set([...m[1].matchAll(/'([^']+)'/g)].map((x) => x[1]));
})();
// Every event checked here: one the page would skip or misread (a fractional step, a misspelt field or trigger) is an
// error. A step past --steps is not: it never comes, so a shorter run traces the same first steps with the same file.
const isNum = (x) => typeof x === 'number' && Number.isFinite(x);
INPUTS.forEach((e, k) => {
  const bad = (why) => {
    console.error(`ts_trace: --inputs, event ${k + 1} (${JSON.stringify(e)}): ${why}`);
    process.exit(2);
  };
  if (!e || typeof e !== 'object' || Array.isArray(e)) bad('not an object');
  const extra = Object.keys(e).filter((key) => !['step', 'override', 'trigger', 'pushTap'].includes(key));
  if (extra.length) bad(`unknown field ${extra.join(', ')}`);
  if (!Number.isInteger(e.step) || e.step < 1) bad('step must be a whole number, 1 or more');
  if (!('override' in e) && !('trigger' in e) && !('pushTap' in e)) bad('nothing to apply (override, trigger or pushTap)');
  if ('override' in e && e.override !== null) {
    const o = e.override;
    if (!o || typeof o !== 'object' || !isNum(o.x) || !isNum(o.y)) bad('override must be null or {x, y[, run, guard]}');
    if (Object.keys(o).some((key) => !['x', 'y', 'run', 'guard'].includes(key))) bad('override takes only x, y, run, guard');
  }
  if ('trigger' in e && !ACTIONS.has(e.trigger)) bad(`trigger must be one of ${[...ACTIONS].join(', ')}`);
  if ('pushTap' in e && !(Array.isArray(e.pushTap) && e.pushTap.length === 2 && e.pushTap.every(isNum))) bad('pushTap must be [x, y]');
});

/**
 * Installed in the page: the trace line of the current step, and the input events. A function serialised into the
 * page: it uses nothing from this module.
 */
function install() {
  const view = new DataView(new ArrayBuffer(8));
  const bits = (x) => {
    // Every NaN as the canonical one (V8 does not keep a NaN's sign and payload the same from run to run).
    if (Number.isNaN(x)) return 'd:7ff8000000000000';
    view.setFloat64(0, x);
    return 'd:' + view.getUint32(0).toString(16).padStart(8, '0') + view.getUint32(4).toString(16).padStart(8, '0');
  };
  const story = (s, base) => {
    const p = s.world?.player;
    const m = s.metrics;
    let inner = s.current;
    while (inner && inner.constructor.name === 'ResumeStep') inner = inner.inner;
    const line = {
      ...base,
      kind: s.current ? s.current.constructor.name : null,
      sub: s.sub.id,
      gx: p ? bits(p.gx) : null,
      gy: p ? bits(p.gy) : null,
      time: bits(s.time),
      meters: { ...s.state.meters },
      flags: { ...s.state.flags },
      metrics: { restarts: m.restarts, caught: m.caught, nerveBroken: m.nerveBroken, ran: m.ran, walkTime: bits(m.walkTime), miniTime: bits(m.miniTime) },
      minis: m.minis.map((x) => x.replace('Game', '')), // as the playtest report writes them
      finished: s.runner.finished,
    };
    if (inner && inner.constructor.name === 'WalkStep' && inner.w) {
      const w = inner.w;
      line.walk = { collected: w.collected, time: bits(w.time), nerve: bits(w.nerve), thirst: bits(w.thirst) };
    }
    return line;
  };
  const greenZone = (s, base) => {
    const st = s.rules.stats;
    const stats = {};
    for (const [k, v] of Object.entries(st)) stats[k] = k === 'time' ? bits(v) : v;
    return {
      ...base,
      kind: null,
      gx: bits(s.player.gx),
      gy: bits(s.player.gy),
      time: bits(st.time),
      facing: s.player.facing,
      playerState: s.player.state,
      health: bits(s.map.health()),
      stars: s.rules.stars,
      hunger: bits(s.rules.hunger.value),
      charges: s.rules.bladder.charges,
      progress: bits(s.map.progressAt(s.player.gx, s.player.gy)),
      state: s.rules.state,
      stats,
      treatsLeft: s.rules.treats.length,
      attack: s.threats.director.state,
      pug: s.threats.pug ? { state: s.threats.pug.state, hits: s.threats.pug.hits } : null,
      ambush: s.ambush ? s.ambush.director.phase : null,
      cats: s.threats.cats.length,
      balls: s.threats.balls.length,
    };
  };
  window.__trace = {
    line(step) {
      const s = window.__sv.top();
      const base = { step, scene: s.constructor.name, draws: window.__harness.draws };
      if (s.constructor.name === 'StoryScene') return story(s, base);
      if (s.constructor.name === 'GameScene') return greenZone(s, base);
      return { ...base, kind: null, gx: null, gy: null, time: null };
    },
    apply(e) {
      const input = window.__sv.game.input;
      if ('override' in e) input.override = e.override;
      if ('trigger' in e) input.trigger(e.trigger);
      if ('pushTap' in e) input.pushTap(e.pushTap[0], e.pushTap[1]);
    },
  };
}

const server = await startServer(PORT);
const browser = await launchBrowser();
let code = 0;
try {
  const errors = [];
  const query = STORY
    ? `?auto=1&skill=${SKILL}&ending=${ENDING}&choice=${CHOICE}${DIFFICULTY === 'knight' ? '' : `&difficulty=${DIFFICULTY}`}`
    : '?skip=game';
  const page = await openStepped(browser, { port: PORT, query, seed: SEED, onError: (e) => errors.push(e) });
  if (STORY) {
    const ids = await page.evaluate(() => window.__sv.storyIds());
    if (!ids.includes(STORY)) throw new Error(`ts_trace: no sub-level ${STORY} (${ids.join(' ')})`);
    await page.evaluate((id) => {
      localStorage.clear();
      window.__sv.game.loop.stop();
      window.__sv.flow.story.debugReset();
      window.__sv.flow.story.debugPlay(id);
    }, STORY);
    await settle(page);
  }
  await page.evaluate(install);
  const lines = [];
  for (let done = 0; done < STEPS; done += BATCH) {
    const n = Math.min(BATCH, STEPS - done);
    const events = INPUTS.filter((e) => e.step > done && e.step <= done + n);
    const out = await page.evaluate(
      ({ from, n, events, max, story }) => {
        const sv = window.__sv;
        const got = [];
        for (let k = 1; k <= n; k++) {
          const step = from + k;
          for (const e of events) if (e.step === step) window.__trace.apply(e);
          sv.step(1);
          got.push(JSON.stringify(window.__trace.line(step)));
        }
        // The playtest's time cap, at the batch's end.
        if (story) {
          const top = sv.top();
          const d = top.debugState ? top.debugState() : null;
          if (d && d.time > max && !d.finished) sv.flow.story.debugSkipCurrent();
        }
        return got;
      },
      { from: done, n, events, max: MAX_SUB_SECONDS, story: Boolean(STORY) },
    );
    lines.push(...out);
    // Loads started by these steps finish now, before the next batch (always at the same step).
    await settle(page);
  }
  if (errors.length) throw new Error(`ts_trace: page errors:\n${[...new Set(errors)].slice(0, 20).join('\n')}`);
  mkdirSync(dirname(OUT), { recursive: true });
  writeFileSync(OUT, lines.join('\n') + '\n');
  const last = JSON.parse(lines[lines.length - 1]);
  console.log(`ts_trace: ${ID}, ${lines.length} steps -> ${OUT} (last: ${last.scene}${last.kind ? ` ${last.kind}` : ''}, ${last.draws} draws)`);
} catch (err) {
  console.error(err instanceof Error ? err.message : err);
  code = 1;
} finally {
  await browser.close();
  stopServer(server);
}
process.exit(code);
