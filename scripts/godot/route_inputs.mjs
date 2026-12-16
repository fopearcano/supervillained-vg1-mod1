/**
 * Makes an input file for the traces (scripts/godot/ts_trace.mjs --inputs, its Godot twin --runner=trace): the Green
 * Zone walk played by a simple pilot in the TS game, run in the harness exactly as ts_trace runs it (?skip=game, seed 1,
 * batches of 600 steps with settle at each batch's end), its decisions written down as the input events it applied, at
 * the steps it applied them. Replayed by ts_trace with the same file, the TS game takes the same path step for step (the
 * run is deterministic and the events are the same); the Godot port must too.
 *
 *   node scripts/godot/route_inputs.mjs --out=scripts/godot/inputs/greenzone-ambush.json [--steps=N]
 *
 * The pilot (every DECIDE steps): down the map's exit distance (the BFS the progress reads), aiming at the tile LOOK
 * tiles ahead on the gradient, the joystick pushed at PUSH (walking); to a treat within TREAT_REACH first; towards
 * Bagnaskiz while his attack is on, barking when he is near (only input events: the stick turns him); barking back at
 * the band while they frighten him; peeing on dirt with a charge left. It stops at the step the level ends (or
 * --steps). Every override is rounded to 3 decimals before it is applied, so the file's numbers are the ones the game
 * read. A trace of the file must end before the Level End's hook (1.1 s after the end: the TS flow shows the Level End,
 * the port's has none before phase 06): scripts/godot/trace.sh runs it to its last event's step plus 50 when no
 * --steps is given. A development tool of the port (docs/godot-port/phases/05-green-zone-play.md, step E): not part of
 * either game.
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { launchBrowser, openStepped, settle, startServer, stopServer } from '../harness.mjs';

const argv = Object.fromEntries(
  process.argv.slice(2).map((a) => {
    const m = /^--([^=]+)(?:=(.*))?$/.exec(a);
    if (!m) throw new Error(`route_inputs: unknown argument ${a}`);
    return [m[1], m[2] ?? 'true'];
  }),
);
const OUT = argv.out ?? 'scripts/godot/inputs/greenzone-ambush.json';
const MAX = Number(argv.steps ?? 30000);
const PORT = Number(process.env.SV_PORT ?? 5262);
const BATCH = 600;

/** Installed in the page: the pilot. A function serialised into the page: it uses nothing from this module. */
function install() {
  const DECIDE = 6;
  const LOOK = 3;
  const PUSH = 0.7;
  const TREAT_REACH = 3.5;
  const BARK_EVERY = 40;
  const PEE_EVERY = 90;
  const r3 = (x) => Number(x.toFixed(3));
  let lastOverride = 'none';
  let lastBark = -1e9;
  let lastPee = -1e9;
  window.__route = {
    decide(step) {
      const s = window.__sv.top();
      if (s.constructor.name !== 'GameScene') return [];
      const out = [];
      const setOverride = (o) => {
        const text = JSON.stringify(o);
        if (text === lastOverride) return;
        lastOverride = text;
        out.push({ step, override: o });
      };
      if (s.rules.state !== 'playing') {
        setOverride(null);
        return out;
      }
      if (step % DECIDE !== 0) return out;
      const p = s.player;
      const m = s.map;
      const dist = (i, j) => (m.isWalkable(i, j) ? m.exitDistance[m.index(i, j)] : Infinity);
      const toward = (x, y) => {
        // Grid to screen (core/math/projection.ts gridVecToScreen), normalised, rounded.
        const dx = (x - p.gx - (y - p.gy)) * 16;
        const dy = (x - p.gx + (y - p.gy)) * 8;
        const len = Math.hypot(dx, dy);
        return len < 1e-9 ? null : { x: r3((dx / len) * PUSH), y: r3((dy / len) * PUSH) };
      };
      const pug = s.threats.pug;
      const ambush = s.ambush ? s.ambush.director.phase : null;
      // The band frightens him: bark back at once and again as the bark comes back.
      if (ambush === 'scare' || ambush === 'jump') {
        setOverride(null);
        if (step - lastBark >= BARK_EVERY) {
          lastBark = step;
          out.push({ step, trigger: 'bark' });
        }
        return out;
      }
      // Bagnaskiz attacking: go to him, face him and bark.
      if (pug && pug.active && Math.hypot(pug.gx - p.gx, pug.gy - p.gy) < 12) {
        const near = Math.hypot(pug.gx - p.gx, pug.gy - p.gy);
        setOverride(toward(pug.gx, pug.gy));
        if (near < 4 && step - lastBark >= BARK_EVERY) {
          lastBark = step;
          out.push({ step, trigger: 'bark' });
        }
        return out;
      }
      // Pee on dirt.
      const ti = Math.floor(p.gx);
      const tj = Math.floor(p.gy);
      if (m.dirtAt(ti, tj) > 0 && s.rules.bladder.charges > 0 && step - lastPee >= PEE_EVERY) {
        lastPee = step;
        out.push({ step, trigger: 'pee' });
      }
      // A treat close by: eat it (the digestion, the poop and its warning come of it).
      let treat = null;
      for (const t of s.rules.treats) {
        const d = Math.hypot(t.gx - p.gx, t.gy - p.gy);
        if (d < TREAT_REACH && (!treat || d < treat.d)) treat = { t, d };
      }
      if (treat) {
        setOverride(toward(treat.t.gx, treat.t.gy));
        return out;
      }
      // Down the exit distance, LOOK tiles ahead (diagonals only between two open sides).
      let ci = ti;
      let cj = tj;
      for (let k = 0; k < LOOK; k++) {
        let best = null;
        for (let dj = -1; dj <= 1; dj++)
          for (let di = -1; di <= 1; di++) {
            if (!di && !dj) continue;
            if (di && dj && (dist(ci + di, cj) === Infinity || dist(ci, cj + dj) === Infinity)) continue;
            const d = dist(ci + di, cj + dj);
            if (d === Infinity) continue;
            if (!best || d < best.d) best = { i: ci + di, j: cj + dj, d };
          }
        if (!best || best.d >= dist(ci, cj)) break;
        ci = best.i;
        cj = best.j;
      }
      if (ci === ti && cj === tj) setOverride(toward(m.exit.x, m.exit.y));
      else setOverride(toward(ci + 0.5, cj + 0.5));
      return out;
    },
    apply(e) {
      const input = window.__sv.game.input;
      if ('override' in e) input.override = e.override;
      if ('trigger' in e) input.trigger(e.trigger);
    },
  };
}

const server = await startServer(PORT);
const browser = await launchBrowser();
let code = 0;
try {
  const errors = [];
  const page = await openStepped(browser, { port: PORT, query: '?skip=game', seed: 1, onError: (e) => errors.push(e) });
  await page.evaluate(install);
  const events = [];
  let ended = null;
  for (let done = 0; done < MAX && ended === null; done += BATCH) {
    const n = Math.min(BATCH, MAX - done);
    const got = await page.evaluate(
      ({ from, n }) => {
        const sv = window.__sv;
        const evs = [];
        let end = null;
        for (let k = 1; k <= n; k++) {
          const step = from + k;
          for (const e of window.__route.decide(step)) {
            window.__route.apply(e);
            evs.push(e);
          }
          sv.step(1);
          const s = sv.top();
          if (s.constructor.name !== 'GameScene' || s.rules.state !== 'playing') {
            end = { step, scene: s.constructor.name, state: s.rules ? s.rules.state : null };
            break;
          }
        }
        const s = sv.top();
        const d = s.debugState ? s.debugState() : null;
        return { evs, end, d };
      },
      { from: done, n },
    );
    events.push(...got.evs);
    if (got.end) ended = got.end;
    console.log(`route_inputs: step ${Math.min(done + n, ended ? ended.step : done + n)}: ${JSON.stringify(got.d)}`);
    await settle(page);
  }
  if (errors.length) throw new Error(`route_inputs: page errors:\n${[...new Set(errors)].slice(0, 20).join('\n')}`);
  mkdirSync(dirname(OUT), { recursive: true });
  writeFileSync(OUT, '[\n' + events.map((e) => '  ' + JSON.stringify(e)).join(',\n') + '\n]\n');
  console.log(`route_inputs: ${events.length} events -> ${OUT}${ended ? ` (the walk ended at step ${ended.step}: ${ended.scene} ${ended.state})` : ' (no end)'}`);
} catch (err) {
  console.error(err instanceof Error ? err.message : err);
  code = 1;
} finally {
  await browser.close();
  stopServer(server);
}
process.exit(code);
