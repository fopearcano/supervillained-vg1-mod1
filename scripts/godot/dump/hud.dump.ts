/**
 * The Green Zone HUD's fixtures (godot/src/ui/hud/green_zone_hud_layout.gd, radar.gd, hunger_bar.gd, attack_banner.gd,
 * green_zone_hud.gd, godot/src/ui/effects/shout.gd; godot/tests/unit/test_green_zone_hud.gd), computed in the harness's
 * Chromium with src/ui/hud/ and src/ui/effects/shout.ts on the booted game (its textures, its pixel font: real PIXI, no
 * mocks).
 * - `consts`: the layout module's exported constants (STAR_STEP, ZONE_TEXT_W, BAND_BOTTOM, COVER_INSET, BANNER_LANDSCAPE,
 *   BANNER_JITTER) and RADAR_R.
 * - `layouts`: over a grid of views upright (180..240 x 360..520) and sideways (341..523 x 200..240) and the TS tests'
 *   five sideways views: { views: [[w, h], ...], cases: one row a view, [hungerWidth(w), levelOnTop(w), hands] } where
 *   `hands` is, right hand then left: [landscape, keepOut, keepOutRun, landscape0] (greenZoneHudLandscape(w, h, left,
 *   RADAR_R) as 43 numbers: stats x y w h, stars x y, lives x y w h, face x y, hungerLabel x y, hunger x y w h,
 *   menuIcon x y, menuLabel x y, menuButton x y r, time x y w h, score x y, level x y w h, zone x y, radar x y;
 *   landscapeKeepOut with the corners' LANDSCAPE_CORNER_H and LANDSCAPE_CORNER_RUN_H as [x, y, w, h] rows; and the
 *   landscape with a radar radius of 0 (the TS test's Level-box case)). Every number exact (+ - * /, Math.round,
 *   Math.floor, Math.min, Math.max).
 * - `level`: [w, hungerWidth(w), levelOnTop(w)] for w from 0 to 700 by 1 (and fractions, a negative).
 * - `title`: bannerTitleBoxes(w, line1, line2) for the banner's real lines over w 300..640, then random sizes and
 *   halves (the rounding's ties): [w, [l1w, l1h], [l2w, l2h], [[x, y, w, h], [x, y, w, h]]].
 * - `banner`: scripted AttackBanner runs: { runs: [{ seed, ops, states, next }] }, Math.random seeded with the harness's
 *   generator (`seeded`), `next` the draw after the run (the count of draws). ops: ["layout", w, h], ["start"],
 *   ["end"], ["tip", text], ["update", dt, hint | null]; states[k] after ops[k]: [root visible, line1, line2, small,
 *   hint, saved, titleBoxes ([x, y, w, h] rows or null)], a text [content, visible, x, y, textWidth, textHeight].
 * - `shout`: scripted Shout runs: { ops, states, raw }: ops ["new"], ["layout", w, h], ["show", word], ["update", dt];
 *   states[k]: [root visible, active, wordScale, group x, y, scale x, scale y, alpha, text content, textWidth,
 *   textHeight, text scale]; raw[k] (updates only, else null): the jitter's unrounded values [sin(k 12.9898) J,
 *   sin(k 78.233) J] (Math.sin: within the tolerance in Godot, a rounding within it of a .5 listed).
 * - `hunger`: scripted HungerBar runs: { ops, states, gfx }: ops ["new"], ["layout", x, y, w], ["draw", f, clock];
 *   states[k]: [g x, g y, gfx index] (`gfx`: the distinct Graphics contents as scripts/godot/dump/touch.dump.ts writes
 *   them).
 * - `hud`: a scripted Hud run: { ops, states, gfx }: ops ["new"] (a new Input and Hud), ["hand", left]
 *   (input.leftHanded), ["layout", w, h], ["menu", on] (setMenuEnabled), ["press", on] (the menu button's pressed),
 *   ["update", state, dt] with state [pees, poops, treats, stars, lives, hunger, score, time, zoneName, level, radar
 *   [[dx, dy, color, size | null, blink | null]], exit [dx, dy]]; states[k]: { texts: per text (pees, poops, treats,
 *   lives, hungerLabel, menuLabel, score, zone, time, level) [spans [[text, color | null]], visible, x, y], stars
 *   [[x, y, visible, variant]], face [x, y, visible], menuAlpha, bar [x, y] (the hunger bar's Graphics), gfx { boxes,
 *   menu, hunger, radar } (indexes into `gfx`), button [id, action, x, y, r, enabled, pressed] or null }. The radar's
 *   sweep line went through Math.cos / Math.sin (its points compared within the tolerance in Godot).
 */
import type { Container, Graphics, Sprite } from 'pixi.js';
import { AMBUSH } from '../../../src/config';
import { textures } from '../../../src/core/assets';
import { spriteName } from '../../../src/core/assets/manifest';
import { Input } from '../../../src/core/input';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import { Shout } from '../../../src/ui/effects/shout';
import { AttackBanner } from '../../../src/ui/hud/attackBanner';
import { Hud, type HudState, type RadarDot } from '../../../src/ui/hud/greenZoneHud';
import {
  BAND_BOTTOM,
  BANNER_JITTER,
  BANNER_LANDSCAPE,
  bannerTitleBoxes,
  COVER_INSET,
  greenZoneHudLandscape,
  hungerWidth,
  landscapeKeepOut,
  levelOnTop,
  STAR_STEP,
  ZONE_TEXT_W,
  type Box,
} from '../../../src/ui/hud/greenZoneHudLayout';
import { HungerBar } from '../../../src/ui/hud/hungerBar';
import { RADAR_R } from '../../../src/ui/hud/radar';
import { d, enc, fixture, inputs, seeded, type Fixture } from './_lib';

const AREA = 'hud';
const SRC_LAYOUT = 'src/ui/hud/greenZoneHudLayout.ts';
const K = AMBUSH.VOICE_INSET;
const DT = 1 / 60;

const rect = (b: Box): unknown[] => [d(b.x), d(b.y), d(b.w), d(b.h)];

function consts(): Fixture {
  return fixture(AREA, 'consts', SRC_LAYOUT + ', src/ui/hud/radar.ts', {
    STAR_STEP: d(STAR_STEP),
    ZONE_TEXT_W: d(ZONE_TEXT_W),
    BAND_BOTTOM: d(BAND_BOTTOM),
    COVER_INSET: d(COVER_INSET),
    BANNER_LANDSCAPE: enc({ ...BANNER_LANDSCAPE }),
    BANNER_JITTER: d(BANNER_JITTER),
    RADAR_R: d(RADAR_R),
  });
}

// --- The layout functions -----------------------------------------------------------------------------------------

function views(): [number, number][] {
  const out: [number, number][] = [];
  for (const v of [[430, 200], [457, 206], [480, 216], [523, 235], [341, 211], [216, 400], [192, 400]] as const) out.push([v[0], v[1]]);
  for (let w = 180; w <= 240; w += 5) for (let h = 360; h <= 520; h += 20) out.push([w, h]);
  for (let w = 341; w <= 523; w += 7) for (let h = 200; h <= 240; h += 5) out.push([w, h]);
  // Odd widths (the Level box's Math.round of a half) and the edge of levelOnTop (387: w - hungerWidth(w) reaches 299).
  for (const v of [[343, 211], [345, 207], [389, 200], [391, 200], [392, 200], [393, 200], [522, 235], [227, 403]] as const) out.push([v[0], v[1]]);
  for (const v of [[385, 200], [386, 200], [387, 200], [388, 200], [386.5, 201], [387.5, 203]] as const) out.push([v[0], v[1]]);
  return out;
}

function landscapeOf(w: number, h: number, left: boolean, r: number): unknown[] {
  const p = greenZoneHudLandscape(w, h, left, r);
  const xy = (q: { x: number; y: number }) => [q.x, q.y];
  return [
    ...rect(p.stats),
    ...xy(p.stars),
    ...rect(p.lives),
    ...xy(p.face),
    ...xy(p.hungerLabel),
    ...rect(p.hunger),
    ...xy(p.menuIcon),
    ...xy(p.menuLabel),
    p.menuButton.x,
    p.menuButton.y,
    p.menuButton.r,
    ...rect(p.time),
    ...xy(p.score),
    ...rect(p.level),
    ...xy(p.zone),
    ...xy(p.radar),
  ].map((x) => (typeof x === 'number' ? d(x) : x));
}

function layouts(): Fixture {
  const all = views();
  const cases = all.map(([w, h]) => [
    d(hungerWidth(w)),
    levelOnTop(w),
    [false, true].map((left) => [
      landscapeOf(w, h, left, RADAR_R),
      landscapeKeepOut(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_H, left, RADAR_R).map(rect),
      landscapeKeepOut(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_RUN_H, left, RADAR_R).map(rect),
      landscapeOf(w, h, left, 0),
    ]),
  ]);
  return fixture(AREA, 'layouts', SRC_LAYOUT, { views: all, cases });
}

function level(): Fixture {
  const ws: number[] = [];
  for (let w = 0; w <= 700; w++) ws.push(w);
  ws.push(-10, 0.5, 209.5, 392.25, 392.75, 640.1);
  return fixture(AREA, 'level', SRC_LAYOUT, ws.map((w) => [d(w), d(hungerWidth(w)), levelOnTop(w)]));
}

function title(): Fixture {
  const banner = new AttackBanner();
  const t = banner as unknown as { line1: PixelText; line2: PixelText };
  const l1 = { w: t.line1.textWidth, h: t.line1.textHeight };
  const l2 = { w: t.line2.textWidth, h: t.line2.textHeight };
  banner.destroy({ children: true });
  const out: unknown[] = [];
  const row = (w: number, a: { w: number; h: number }, b: { w: number; h: number }) =>
    out.push([d(w), [d(a.w), d(a.h)], [d(b.w), d(b.h)], bannerTitleBoxes(w, a, b).map(rect)]);
  for (let w = 300; w <= 640; w++) row(w, l1, l2);
  const r = inputs(505);
  for (let k = 0; k < 400; k++) {
    const half = (x: number) => Math.floor(x * 2) / 2;
    row(half(200 + r() * 500), { w: half(r() * 300), h: half(r() * 40) }, { w: Math.floor(r() * 300) + 0.25, h: half(r() * 40) });
  }
  return fixture(AREA, 'title', SRC_LAYOUT, out);
}

// --- AttackBanner --------------------------------------------------------------------------------------------------

type Op = [string, ...unknown[]];

function bannerScript(): Op[] {
  const ops: Op[] = [];
  const steps = (n: number, hint: string | null, dt = DT) => {
    for (let k = 0; k < n; k++) ops.push(['update', dt, hint]);
  };
  ops.push(['layout', 216, 400]);
  steps(3, null);
  // Two tips: each for TIP_TIME, a gap between them.
  ops.push(['tip', 'PEE TO CLEAN IT!'], ['tip', 'POOP IN A BUSH!']);
  steps(200, null);
  // The attack starts while the second tip shows: held, then the title, then the hint.
  ops.push(['start']);
  steps(170, null);
  steps(40, 'PEE TO HEAL THE ZONE!');
  // An empty hint is a hint (not null): the line shows, empty.
  steps(6, '');
  ops.push(['tip', 'EAT TREATS!']);
  steps(20, 'BARK AT BAGNASKIZ!');
  // Turned sideways mid-attack (the title boxes), then upright on another phone.
  ops.push(['layout', 430, 200], ['start']);
  steps(90, 'BARK (J) AT BAGNASKIZ!');
  ops.push(['layout', 341, 211]);
  steps(80, 'BARK AT BAGNASKIZ!');
  ops.push(['end']);
  steps(60, null);
  ops.push(['layout', 192, 400]);
  steps(80, null);
  steps(200, null, 0.05);
  // A new attack right after the saved line, on a wide phone; ended during its title.
  ops.push(['layout', 523, 235], ['start']);
  steps(60, null);
  ops.push(['end'], ['start']);
  steps(30, 'PEE TO HEAL THE ZONE!', 0.1);
  ops.push(['layout', 240, 520], ['end'], ['tip', 'BARK AT THE CATS!']);
  steps(150, null, 0.04);
  return ops;
}

function bannerRun(seed: number): unknown {
  const ops = bannerScript();
  return seeded(seed, () => {
    const banner = new AttackBanner();
    const b = banner as unknown as { line1: PixelText; line2: PixelText; small: PixelText; hint: PixelText; saved: PixelText };
    const text = (t: PixelText) => {
      const content = (t as unknown as { content: { text: string }[] }).content;
      return [content.map((s) => s.text).join(''), t.visible, d(t.position.x), d(t.position.y), d(t.textWidth), d(t.textHeight)];
    };
    const states: unknown[] = [];
    for (const op of ops) {
      const a = op.slice(1) as never[];
      switch (op[0]) {
        case 'layout':
          banner.layout(a[0], a[1]);
          break;
        case 'start':
          banner.start();
          break;
        case 'end':
          banner.end();
          break;
        case 'tip':
          banner.tip(a[0]);
          break;
        case 'update':
          banner.update(a[0], a[1]);
          break;
        default:
          throw new Error(`hud dump: banner op ${op[0]}`);
      }
      const boxes = banner.titleBoxes();
      states.push([banner.visible, text(b.line1), text(b.line2), text(b.small), text(b.hint), text(b.saved), boxes ? boxes.map(rect) : null]);
    }
    const next = d(Math.random());
    banner.destroy({ children: true });
    return { seed, ops: enc(ops), states, next };
  });
}

function banner(): Fixture {
  return fixture(AREA, 'banner', 'src/ui/hud/attackBanner.ts', { runs: [bannerRun(1), bannerRun(90210)] });
}

// --- Shout ---------------------------------------------------------------------------------------------------------

function shout(): Fixture {
  const ops: Op[] = [];
  const steps = (n: number, dt = DT) => {
    for (let k = 0; k < n; k++) ops.push(['update', dt]);
  };
  ops.push(['new'], ['update', DT], ['layout', 216, 400], ['show', 'NOW!']);
  steps(80);
  ops.push(['layout', 430, 200], ['show', 'NOW!']);
  steps(30);
  // A new word mid-shout, then turned upright on a narrow phone while it shows.
  ops.push(['show', 'GRRR!']);
  steps(10);
  ops.push(['layout', 192, 400]);
  steps(60, 0.025);
  ops.push(['layout', 341, 211], ['show', 'SUPERVILLAINED!']);
  steps(40, 0.04);
  ops.push(['new'], ['show', 'NOW!']);
  steps(5);
  ops.push(['layout', 523, 235]);
  steps(80);
  ops.push(['new'], ['layout', 240, 520], ['show', '']);
  steps(3);
  ops.push(['show', 'A']);
  steps(75);
  // Steps off the 1/60 grid: every phase sampled inside (the settle's end at SHOUT_IN + 0.08 falls between two).
  ops.push(['new'], ['layout', 216, 400], ['show', 'NOW!']);
  steps(100, 0.013);
  ops.push(['layout', 457, 206], ['show', 'GRRR!']);
  steps(60, 0.0237);
  const states: unknown[] = [];
  const raw: unknown[] = [];
  let s: Shout | null = null;
  const made: Shout[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    let r: unknown = null;
    switch (op[0]) {
      case 'new':
        s = new Shout();
        made.push(s);
        break;
      case 'layout':
        s!.layout(a[0], a[1]);
        break;
      case 'show':
        s!.show(a[0]);
        break;
      case 'update': {
        s!.update(a[0]);
        const t = (s as unknown as { t: number }).t;
        if (t >= 0) {
          const k = Math.floor(t / 0.05);
          r = [d(Math.sin(k * 12.9898) * AMBUSH.SHOUT_JITTER), d(Math.sin(k * 78.233) * AMBUSH.SHOUT_JITTER)];
        }
        break;
      }
      default:
        throw new Error(`hud dump: shout op ${op[0]}`);
    }
    const S = s as unknown as { group: Container; text: PixelText; wordScale: number };
    const content = (S.text as unknown as { content: { text: string }[] }).content;
    states.push([
      s!.visible,
      s!.active,
      d(S.wordScale),
      d(S.group.position.x),
      d(S.group.position.y),
      d(S.group.scale.x),
      d(S.group.scale.y),
      d(S.group.alpha),
      content.map((c) => c.text).join(''),
      d(S.text.textWidth),
      d(S.text.textHeight),
      d(S.text.style.scale),
    ]);
    raw.push(r);
  }
  for (const m of made) m.destroy({ children: true });
  return fixture(AREA, 'shout', 'src/ui/effects/shout.ts', { ops: enc(ops), states, raw });
}

// --- Graphics contents (as scripts/godot/dump/touch.dump.ts writes them) -----------------------------------------------

type Instr = {
  action: string;
  data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } } };
};

function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number; radius: number; points: number[]; closePath?: boolean };
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'circle') return ['circle', d(s.x), d(s.y), d(s.radius)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`hud dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), ins.action === 'stroke' ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

/** A table of distinct Graphics contents: `index(g)` its place in `gfx`. */
function gfxTable(): { gfx: unknown[]; index: (g: Graphics) => number } {
  const keys: string[] = [];
  const gfx: unknown[] = [];
  return {
    gfx,
    index(g: Graphics): number {
      const v = gfxOf(g);
      const key = JSON.stringify(v);
      let k = keys.indexOf(key);
      if (k < 0) {
        k = keys.length;
        keys.push(key);
        gfx.push(v);
      }
      return k;
    },
  };
}

// --- HungerBar -----------------------------------------------------------------------------------------------------

function hunger(): Fixture {
  const ops: Op[] = [];
  ops.push(['new'], ['draw', 1, 0], ['layout', 125, 31, 88]);
  // The fractions: full, empty, out of range, around the low warning (blinking at 4 Hz), NaN.
  const fs = [1, 0.999, 0.75, 0.62, 0.5, 0.499, 0.3, 0.25, 0.1, 0.012, 0.005, 0, -0.2, 1.3, NaN];
  let clock = 0;
  for (const f of fs) {
    for (let k = 0; k < 4; k++) {
      ops.push(['draw', f, clock]);
      clock += 0.13;
    }
  }
  ops.push(['draw', 0.5, clock], ['draw', 0.5, clock]);
  for (const w of [80, 63, 7, 2]) {
    ops.push(['layout', 10, 20.5, w]);
    for (const f of [1, 0.6, 0.4, 0.01]) {
      ops.push(['draw', f, clock], ['draw', f, clock + 0.25]);
      clock += 0.1;
    }
  }
  ops.push(['new'], ['layout', 0, 0, 88], ['draw', 0.8, 1.7]);
  for (let k = 0; k < 120; k++) ops.push(['draw', 0.8 - k * 0.006, 1.7 + k * DT]);
  const table = gfxTable();
  const states: unknown[] = [];
  let bar: HungerBar | null = null;
  const made: HungerBar[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'new':
        bar = new HungerBar();
        made.push(bar);
        break;
      case 'layout':
        bar!.layout(a[0], a[1], a[2]);
        break;
      case 'draw':
        bar!.draw(a[0], a[1]);
        break;
      default:
        throw new Error(`hud dump: hunger op ${op[0]}`);
    }
    const g = (bar as unknown as { g: Graphics }).g;
    states.push([d(g.position.x), d(g.position.y), table.index(g)]);
  }
  for (const m of made) m.destroy({ children: true });
  return fixture(AREA, 'hunger', 'src/ui/hud/hungerBar.ts', { ops: enc(ops), states, gfx: table.gfx });
}

// --- Hud -----------------------------------------------------------------------------------------------------------

/** The scripted HudStates: a walk's numbers as they change (the scene's colours and sizes for the radar's dots). */
function hudScript(): Op[] {
  const ops: Op[] = [];
  const r = inputs(4242);
  const st = { pees: 0, poops: 0, treats: 0, stars: 5, lives: 3, hunger: 1, score: 0, time: 0, zone: 'Green Zone', level: 1 };
  const exit = { dx: 600, dy: -420 };
  const dots = (): unknown[] => {
    const out: unknown[] = [];
    const n = Math.floor(r() * 9);
    const kinds: [number, number | null, boolean | null][] = [
      [0xff3b6b, null, null],
      [0x8a5422, null, null],
      [0x3ff0ff, 3, null],
      [0xffe23a, 2, null],
      [0xff7a1f, 4, true],
      [0xff7a1f, 3, true],
    ];
    for (let k = 0; k < n; k++) {
      const [color, size, blink] = kinds[Math.floor(r() * kinds.length)]!;
      out.push([Math.round((r() * 2 - 1) * 280 * 4) / 4, Math.round((r() * 2 - 1) * 280 * 8) / 8, color, size, blink]);
    }
    return out;
  };
  const update = (dt: number) => {
    st.time += dt;
    ops.push(['update', [st.pees, st.poops, st.treats, st.stars, st.lives, st.hunger, st.score, st.time, st.zone, st.level, dots(), [exit.dx, exit.dy]], dt]);
  };
  const walk = (n: number, dt = DT) => {
    for (let k = 0; k < n; k++) {
      const u = r();
      if (u < 0.04) st.pees++;
      else if (u < 0.07) st.poops++;
      else if (u < 0.12) {
        st.treats++;
        st.score += 50;
      } else if (u < 0.14) st.stars = Math.max(0, st.stars - 0.5);
      else if (u < 0.15) st.lives--;
      else if (u < 0.16) st.stars = Math.min(5, st.stars + 0.5);
      st.hunger = Math.max(0, st.hunger - dt * 0.03);
      exit.dx -= 3.5;
      exit.dy += 2.25;
      update(dt);
    }
  };
  ops.push(['new'], ['layout', 216, 400]);
  walk(60);
  // Hungry (the bar's blink), the stars and lives blinking, the exit coming into range.
  st.hunger = 0.52;
  walk(40, 0.05);
  ops.push(['press', true]);
  walk(10);
  ops.push(['press', false], ['menu', false]);
  walk(5);
  ops.push(['menu', true], ['layout', 192, 400]);
  walk(30);
  // The hand changes mid-walk (CONTROLS): re-laid out at the next update.
  ops.push(['hand', true]);
  walk(20);
  ops.push(['layout', 430, 200]);
  walk(30);
  ops.push(['hand', false]);
  walk(20);
  ops.push(['layout', 341, 211]);
  st.zone = 'Green Zone';
  st.level = 2;
  walk(30, 0.03);
  ops.push(['hand', true], ['layout', 523, 235]);
  walk(30);
  ops.push(['menu', false], ['layout', 240, 520]);
  st.score = 123456.7;
  st.time = 3599.5;
  walk(20, 0.02);
  // A new HUD on the same Input (the menu button's state kept), sideways, left hand.
  ops.push(['new'], ['update', [0, 0, 0, 2.5, 1, 0.2, 0, 0, 'Park', 1, [], [0, 0]], DT], ['layout', 457, 206]);
  walk(20);
  return ops;
}

function hud(): Fixture {
  const ops = hudScript();
  const table = gfxTable();
  const states: unknown[] = [];
  const stars = [0, 1, 2].map((v) => textures.get(spriteName('star', v)));
  const input = new Input();
  let h: Hud | null = null;
  const made: Hud[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'new':
        // On the same Input: its menu button is shared by every HUD.
        h = new Hud(input);
        made.push(h);
        break;
      case 'hand':
        input.leftHanded = a[0];
        break;
      case 'layout':
        h!.layout(a[0], a[1]);
        break;
      case 'menu':
        h!.setMenuEnabled(a[0]);
        break;
      case 'press':
        input.buttons.get('menu')!.pressed = a[0];
        break;
      case 'update': {
        const v = a[0] as unknown[];
        const radar = (v[10] as unknown[][]).map((r) => {
          const dot: RadarDot = { dx: r[0] as number, dy: r[1] as number, color: r[2] as number };
          if (r[3] !== null) dot.size = r[3] as number;
          if (r[4] !== null) dot.blink = r[4] as boolean;
          return dot;
        });
        const e = v[11] as number[];
        const s: HudState = {
          pees: v[0] as number,
          poops: v[1] as number,
          treats: v[2] as number,
          stars: v[3] as number,
          lives: v[4] as number,
          hunger: v[5] as number,
          score: v[6] as number,
          time: v[7] as number,
          zoneName: v[8] as string,
          level: v[9] as number,
          radar,
          exit: { dx: e[0]!, dy: e[1]! },
        };
        h!.update(s, a[1]);
        break;
      }
      default:
        throw new Error(`hud dump: hud op ${op[0]}`);
    }
    const H = h as unknown as Record<string, unknown>;
    const text = (t: PixelText) => {
      const content = (t as unknown as { content: { text: string; color?: string }[] }).content;
      return [content.map((c) => [c.text, c.color ?? null]), t.visible, d(t.position.x), d(t.position.y)];
    };
    const texts = ['pees', 'poops', 'treats', 'lives', 'hungerLabel', 'menuLabel', 'score', 'zone', 'time', 'level'].map((k) => text(H[k] as PixelText));
    const face = H.face as Sprite;
    const bar = (H.hungerBar as unknown as { g: Graphics }).g;
    const btn = input.buttons.get('menu');
    states.push({
      texts,
      stars: (H.stars as Sprite[]).map((sp) => [d(sp.position.x), d(sp.position.y), sp.visible, stars.indexOf(sp.texture)]),
      face: [d(face.position.x), d(face.position.y), face.visible],
      menuAlpha: d((H.menu as Graphics).alpha),
      bar: [d(bar.position.x), d(bar.position.y)],
      gfx: {
        boxes: table.index(H.boxes as Graphics),
        menu: table.index(H.menu as Graphics),
        hunger: table.index(bar),
        radar: table.index((H.radar as unknown as { g: Graphics }).g),
      },
      button: btn ? [btn.id, btn.action, d(btn.x), d(btn.y), d(btn.r), btn.enabled, btn.pressed] : null,
    });
  }
  for (const m of made) m.destroy({ children: true });
  return fixture(AREA, 'hud', 'src/ui/hud/greenZoneHud.ts, src/ui/hud/radar.ts, src/ui/hud/hungerBar.ts', { ops: enc(ops), states, gfx: table.gfx });
}

export function dump(): Fixture[] {
  return [consts(), layouts(), level(), title(), banner(), shout(), hunger(), hud()];
}
