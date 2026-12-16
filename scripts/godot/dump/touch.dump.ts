/**
 * The touch controls' fixtures (godot/src/ui/touch/touch_layout.gd, touch_buttons.gd, gesture_hints.gd,
 * touch_controls.gd, godot/src/port/sv_graphics.gd; godot/tests/unit/test_touch_controls.gd), computed in the harness's
 * Chromium with src/ui/touch/ on the booted game (its textures, its pixel font: real PIXI, no mocks).
 * - `layouts`: over a grid of views upright and sideways (the TS tests' LANDSCAPE_VIEWS among them, squares, phones and
 *   tablets): { views: [[w, h], ...], cases: one row a view, [gz, story, ghostRight, ghostLeft, placed, raw] } where
 *   `gz` and `story` are greenZoneTouchLayout's and storyTouchLayout's buttons ([peeX, peeY, peeR, barkX, barkY, barkR,
 *   runX, runY, runR] and the story's [switchX, switchY, switchR]; their views' top: 60 and 70, checked in Godot),
 *   `ghostRight`/`ghostLeft` ghostJoystickAt(w, h, false / true) as [x, y]; `placed` for gz then story, right hand then
 *   left: [joystick zone x, y, w, h, gesture zone x, y, w, h, hints x, y] (thumbZones of the layout's view, and
 *   gestureHintsAt of the buttons as TouchControls places them, read from a real TouchControls after setLayout); `raw`
 *   gestureHintsAt of the Green Zone's buttons as given (no switcher: the undefined branch) with the right hand's zone,
 *   right then left: [x, y, x, y]. Every number exact (+ - * /, Math.round, Math.hypot, comparisons).
 * - `drops`: TouchButton('pee').placeDrops(r, mirrored) over radii 5 to 30 by quarters (and the layouts' 15, 17):
 *   [r, right [x0, y0, ... x4, y4], left [...], raw [cos(a) (r + 8), sin(a) (r + 8) for each droplet]] (the positions
 *   are Math.round of the raw values, which went through Math.cos / Math.sin: compared within the tolerance in Godot,
 *   and a position whose raw value sits within it of a .5 boundary listed).
 * - `run`: a scripted TouchControls run: { touchDevice, ops, states, gfx }. `ops` (the script, replayed by Godot): ["touch",
 *   flag] (the next controls see a coarse pointer, or not: matchMedia stubbed), ["new", usingTouch] (a new Input),
 *   ["controls"] (new TouchControls over it), ["layout", "gz" | "story", w, h], ["layoutRaw", buttons, view],
 *   ["configure", pee, action, run, story, knight] (null: left out), ["mode", mode, label, index, count],
 *   ["enabled", on], ["pee", charges, max, regenFrac], ["energy", frac, canRun], ["barkReady", frac],
 *   ["settings", swipeUp, swipeDown, doubleTap, run, switcher, hand] (applyControls), ["gesture", kind, x, y]
 *   (fireGesture), ["update", dt | null] (null: the default), ["joystick", active, baseX, baseY, knobX, knobY],
 *   ["inputUpdate", dt], ["press", id, pressed], ["pressRun"], ["usingTouch", flag], ["consume", action];
 *   `states[k]` what shows after ops[k] (null while no controls are made since the last "touch" or "new"): the
 *   controls' visible, its buttons [x, y, visible, alpha], the captions and the hint rows [text, color, visible, alpha,
 *   x, y], the icons [visible, x, y], the droplets [x, y, visible, texture: 0 full, 1 empty], the Input's button table
 *   [id, action, x, y, r, enabled, pressed] in its order, its zones, flags and RUN mode, what a "consume" returned, the
 *   hints [visible, alpha, rows], hintWords, the streak's word, and each Graphics' contents as an index into `gfx`
 *   (-1: none; the RUN icon's only when it is the drawn chevrons); `gfx` the distinct Graphics contents the states name by index
 *   (each an instruction list [action, color, alpha, width (strokes) or null, shapes], a shape ["rect", x, y, w, h],
 *   ["circle", x, y, r] or ["poly", closed, [x0, y0, ...]], read from PIXI's GraphicsContext: its instructions, each
 *   path's ShapePath primitives; an instruction whose path has no shape left out, as SvGraphics records none).
 * - `chevrons`: the RUN button with no RUN icon (its drawn chevrons): { icon: [x, y], gfx } (see chevrons()).
 * - `sprites`: the buttons' sprites (icons, droplets): place, drawn offset and size (see sprites()).
 */
import type { Container, Graphics, Sprite } from 'pixi.js';
import { textures } from '../../../src/core/assets';
import { spriteName } from '../../../src/core/assets/manifest';
import { Input } from '../../../src/core/input';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import type { ControlSettings } from '../../../src/core/state/settings';
import { TouchButton } from '../../../src/ui/touch/touchButtons';
import { TouchControls, type ButtonLayout } from '../../../src/ui/touch/touchControls';
import { ghostJoystickAt, gestureHintsAt, greenZoneTouchLayout, storyTouchLayout, thumbZones, type TouchView } from '../../../src/ui/touch/touchLayout';
import { d, enc, fixture, type Fixture } from './_lib';

const AREA = 'touch';
const SRC_LAYOUT = 'src/ui/touch/touchLayout.ts';
const SRC_BUTTONS = 'src/ui/touch/touchButtons.ts';
const SRC_CONTROLS = 'src/ui/touch/touchControls.ts, src/ui/touch/touchButtons.ts, src/ui/touch/gestureHints.ts';

type Zone = { x: number; y: number; w: number; h: number };

/** The views of `layouts`. */
function views(): [number, number][] {
  const out: [number, number][] = [];
  // The TS tests' (keptPlace, touchControls: held sideways) and their upright twins.
  for (const v of [[430, 200], [457, 206], [480, 216], [523, 235], [341, 211], [192, 400], [216, 400], [270, 400], [200, 430]] as const) out.push([v[0], v[1]]);
  for (let w = 150; w <= 300; w += 5) for (const h of [258, 300, 400, 430, 480, 600]) out.push([w, h]);
  for (let w = 300; w <= 640; w += 8) for (const h of [180, 198, 200, 206, 211, 216, 235, 270]) out.push([w, h]);
  // Squares (upright: not wider than tall) and a pixel either side.
  for (const v of [[200, 200], [300, 300], [301, 300], [300, 301], [164, 258], [320, 198], [642, 270]] as const) out.push([v[0], v[1]]);
  return out;
}

const btns = (b: ButtonLayout): number[] => {
  const out = [b.peeX, b.peeY, b.peeR, b.barkX, b.barkY, b.barkR, b.runX, b.runY, b.runR];
  if (b.switchX !== undefined) out.push(b.switchX, b.switchY!, b.switchR!);
  return out.map((x) => d(x) as number);
};
const zone = (z: Zone): unknown[] => [d(z.x), d(z.y), d(z.w), d(z.h)];

/** A ControlSettings for a hand and a RUN mode (the rest the defaults). */
function settings(hand: 'right' | 'left', run: 'stick' | 'hold' | 'toggle' = 'stick'): ControlSettings {
  return { swipeUp: 'sword', swipeDown: 'shield', doubleTap: 'bark', run, switcher: true, hand } as ControlSettings;
}

function layouts(): Fixture {
  const all = views();
  const cases: unknown[] = [];
  const hands = [false, true].map((left) => {
    const input = new Input();
    input.applyControls(settings(left ? 'left' : 'right'));
    return { input, controls: new TouchControls(input) };
  });
  for (const [w, h] of all) {
    const gz = greenZoneTouchLayout(w, h);
    const story = storyTouchLayout(w, h);
    if (gz.view.top !== 60 || story.view.top !== 70 || gz.view.w !== w || gz.view.h !== h) throw new Error('touch dump: a view changed');
    const placed: unknown[] = [];
    for (const t of [gz, story]) {
      for (const [k, { input, controls }] of hands.entries()) {
        controls.setLayout(t.buttons, t.view);
        const l = (controls as unknown as { layout: ButtonLayout }).layout;
        const zones = thumbZones(t.view, k === 1);
        if (JSON.stringify(zones.joystick) !== JSON.stringify(input.joystickZone)) throw new Error('touch dump: zones');
        const at = gestureHintsAt(l, input.gestureZone, t.view, k === 1);
        placed.push([...zone(input.joystickZone), ...zone(input.gestureZone), d(at.x), d(at.y)]);
      }
    }
    const zr = thumbZones(gz.view, false).gesture;
    const zl = thumbZones(gz.view, true).gesture;
    const r0 = gestureHintsAt(gz.buttons, zr, gz.view, false);
    const r1 = gestureHintsAt(gz.buttons, zl, gz.view, true);
    const gr = ghostJoystickAt(w, h, false);
    const gl = ghostJoystickAt(w, h, true);
    cases.push([btns(gz.buttons), btns(story.buttons), [d(gr.x), d(gr.y)], [d(gl.x), d(gl.y)], placed, [d(r0.x), d(r0.y), d(r1.x), d(r1.y)]]);
  }
  for (const { controls } of hands) controls.destroy({ children: true });
  return fixture(AREA, 'layouts', SRC_LAYOUT, { views: all, cases });
}

function drops(): Fixture {
  const cases: unknown[] = [];
  const radii: number[] = [];
  for (let k = 20; k <= 120; k++) radii.push(k / 4);
  radii.push(15, 17);
  const b = new TouchButton('pee');
  const list = (b as unknown as { drops: Sprite[] }).drops;
  const DROP_GAP = 8;
  const DROP_ARC = 0.52;
  for (const r of radii) {
    const pos = (mirrored: boolean): unknown[] => {
      b.placeDrops(r, mirrored);
      return list.flatMap((s) => [d(s.position.x), d(s.position.y)]);
    };
    const right = pos(false);
    const left = pos(true);
    // The values placeDrops rounds (its own expression, re-evaluated here).
    const steps = Math.max(1, list.length - 1);
    const raw = list.flatMap((_s, k) => {
      const a = Math.PI * (1 + (DROP_ARC * k) / steps);
      return [d(Math.cos(a) * (r + DROP_GAP)), d(Math.sin(a) * (r + DROP_GAP))];
    });
    cases.push([d(r), right, left, raw]);
  }
  b.destroy({ children: true });
  return fixture(AREA, 'drops', SRC_BUTTONS, cases);
}

// --- The scripted run ------------------------------------------------------------------------------------------------

type Op = [string, ...unknown[]];
const DT = 1 / 60;

/** The script: the TS test's flows (the story's phone, a knight, the switcher and RUN gestures, PUSH STICK, the Green
 * Zone's droplets), and more (both hands, sideways views, a tablet, the joystick and its run cue, pressed buttons, the
 * no-op thresholds, the streak's fade, controls made anew over one Input, controls with no layout). */
function script(): Op[] {
  const ops: Op[] = [];
  const fade = (n: number) => {
    for (let k = 0; k < n; k++) ops.push(['update', DT]);
  };
  // A story walk on a phone, as the TS test's storyControls leaves it (a 200 x 430 view of its own layout).
  ops.push(['touch', true], ['new', true], ['controls']);
  ops.push(['layoutRaw', [140, 380, 15, 174, 390, 19, 155, 350, 15], [200, 430, 70]]);
  ops.push(['configure', false, 'BARK', true, true, null], ['mode', 'bark', 'BARK', 0, 1], ['enabled', true]);
  ops.push(['update', null], ['gesture', 'swipeUp', 180, 300], ['update', null], ['consume', 'strike']);
  ops.push(['gesture', 'doubleTap', 150, 320], ['update', null]);
  fade(4);
  // A knight: SWORD, SHIELD and BARK; the modes and the switcher.
  ops.push(['configure', false, 'BARK', null, true, true], ['mode', 'sword', 'SWORD', 0, 3], ['update', null]);
  ops.push(['mode', 'shield', 'SHIELD', 1, 3], ['update', null], ['mode', 'scene', 'LOOK', 2, 3], ['update', null]);
  ops.push(['gesture', 'swipeUp', 175.5, 333.25], ['update', DT], ['gesture', 'swipeDown', 120, 290], ['update', DT]);
  fade(30);
  ops.push(['update', DT]);
  // The switcher and RUN gestures; HOLD, then TOGGLE.
  ops.push(['settings', 'switch', 'run', 'bark', 'hold', true, 'right'], ['update', null]);
  ops.push(['gesture', 'swipeDown', 160, 300], ['update', null], ['gesture', 'swipeUp', 160, 300], ['update', null]);
  ops.push(['press', 'run', true], ['update', null], ['press', 'run', false], ['update', null]);
  ops.push(['press', 'switch', true], ['update', null], ['press', 'switch', false], ['press', 'bark', true], ['update', null]);
  ops.push(['press', 'bark', false], ['settings', 'switch', 'run', 'bark', 'toggle', true, 'right'], ['update', null]);
  ops.push(['pressRun'], ['update', null], ['pressRun'], ['update', null]);
  // The left hand (re-laid out by update), then PUSH STICK with the joystick and its run cue.
  ops.push(['settings', 'sword', 'shield', 'bark', 'hold', true, 'left'], ['update', null]);
  ops.push(['settings', 'sword', 'shield', 'bark', 'stick', true, 'left'], ['update', null]);
  ops.push(['joystick', true, 140, 350, 152, 341], ['inputUpdate', DT], ['energy', 0.5, true], ['update', null]);
  ops.push(['joystick', true, 140.4, 350.6, 170, 351], ['inputUpdate', DT], ['update', null]);
  ops.push(['energy', 0.495, true], ['energy', 0.3, false], ['update', null], ['energy', 0.004, false], ['update', null]);
  ops.push(['energy', 1.2, true], ['update', null]);
  ops.push(['joystick', false, 140, 350, 170, 351], ['inputUpdate', DT], ['update', null]);
  ops.push(['enabled', false], ['update', null], ['enabled', true], ['update', null]);
  ops.push(['settings', 'sword', 'shield', 'bark', 'stick', false, 'right'], ['update', null]);
  ops.push(['configure', false, 'TALK', false, true, true], ['mode', 'scene', 'TALK', 0, 2], ['update', null]);
  ops.push(['usingTouch', false], ['update', null], ['usingTouch', true], ['update', null]);
  // The story's layout upright and sideways, both hands, on the same controls.
  ops.push(['layout', 'story', 216, 400], ['update', null], ['layout', 'story', 480, 216], ['update', null]);
  ops.push(['settings', 'sword', 'shield', 'bark', 'hold', true, 'left'], ['update', null]);
  ops.push(['layout', 'story', 341, 211], ['update', null], ['layout', 'story', 523, 235], ['update', null]);
  // New controls over the same Input: the last gesture is not drawn again; a new one is.
  ops.push(['controls'], ['configure', false, 'BARK', null, true, true], ['update', null]);
  ops.push(['gesture', 'swipeUp', 170, 320], ['update', null]);
  fade(3);
  // The Green Zone on a phone, its droplets and rings, then sideways, either hand.
  ops.push(['touch', false], ['new', false], ['settings', 'switch', 'run', 'bark', 'hold', false, 'right'], ['controls']);
  ops.push(['layout', 'gz', 216, 400], ['configure', true, 'BARK', null, false, null], ['enabled', true], ['update', null]);
  ops.push(['pee', 5, 5, 0], ['update', null], ['pee', 4, 5, 0.3], ['pee', 4, 5, 0.31], ['pee', 3, 5, 0.5], ['update', null]);
  ops.push(['pee', 0, 5, 0.9], ['update', null], ['pee', 2, 3, 0.1], ['update', null]);
  ops.push(['barkReady', 0.5], ['barkReady', 0.52], ['barkReady', 0.2], ['energy', 1, true], ['energy', 0.995, true]);
  ops.push(['update', null], ['press', 'pee', true], ['update', null], ['press', 'bark', true], ['press', 'pee', false], ['update', null]);
  ops.push(['press', 'bark', false], ['update', null], ['usingTouch', true], ['update', null]);
  ops.push(['gesture', 'doubleTap', 150, 330], ['update', null], ['gesture', 'swipeUp', 150, 330], ['update', null]);
  ops.push(['joystick', true, 60, 330, 60, 300], ['inputUpdate', DT], ['update', null]);
  ops.push(['layout', 'gz', 430, 200], ['update', null], ['settings', 'switch', 'run', 'bark', 'hold', false, 'left'], ['update', null]);
  ops.push(['layout', 'gz', 523, 235], ['update', null], ['enabled', false], ['update', null]);
  // Controls with no layout (the TS test's Green Zone case) and a touch device's ghost joystick.
  ops.push(['touch', true], ['new', true], ['controls'], ['enabled', true], ['update', null]);
  ops.push(['gesture', 'swipeUp', 100, 200], ['update', null], ['gesture', 'doubleTap', 100, 200], ['update', null]);
  ops.push(['touch', false], ['new', false], ['controls'], ['enabled', true], ['update', null], ['usingTouch', true], ['update', null]);
  // A story walk at walking pace (RUN hidden in every mode).
  ops.push(['touch', true], ['new', true], ['settings', 'switch', 'run', 'bark', 'toggle', true, 'right'], ['controls']);
  ops.push(['layout', 'story', 200, 430], ['configure', false, 'VOW', false, true, false], ['mode', 'bark', 'BARK', 1, 2]);
  ops.push(['enabled', true], ['update', null], ['gesture', 'swipeDown', 150, 300], ['update', null]);
  ops.push(['configure', false, 'VOW', true, true, false], ['update', null], ['gesture', 'swipeDown', 150, 300], ['update', null]);
  ops.push(['update', 0.25], ['update', 0.25], ['update', 0.25]);
  return ops;
}

type Instr = {
  action: string;
  data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } } };
};

/** A Graphics' contents as the fixture writes them (see the header). */
function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number; radius: number; points: number[]; closePath?: boolean };
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'circle') return ['circle', d(s.x), d(s.y), d(s.radius)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`touch dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), ins.action === 'stroke' ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

type Btn = Container & { ring: Graphics; icon: Container | null; modeIcon: Graphics | null; caption: PixelText | null; regen: Graphics | null; energyRing: Graphics | null; drops: Sprite[] };
type Inside = {
  joy: Container & { joy: Graphics };
  peeBtn: Btn;
  barkBtn: Btn;
  runBtn: Btn;
  switchBtn: Btn;
  hints: Container & { hintG: Graphics; hintTexts: PixelText[] };
  streak: Container & { streak: Graphics; word: PixelText };
};

function run(): Fixture {
  const ops = script();
  const states: unknown[] = [];
  const table: string[] = [];
  const gfx: unknown[] = [];
  const index = (g: Graphics | null): number => {
    if (!g) return -1;
    const v = gfxOf(g);
    const key = JSON.stringify(v);
    let k = table.indexOf(key);
    if (k < 0) {
      k = table.length;
      table.push(key);
      gfx.push(v);
    }
    return k;
  };
  const drop0 = textures.get(spriteName('drop', 0));
  const drop1 = textures.get(spriteName('drop', 1));
  const text = (t: PixelText) => {
    const content = (t as unknown as { content: { text: string }[] }).content;
    return [content.map((s) => s.text).join(''), t.style.color, t.visible, d(t.alpha), d(t.position.x), d(t.position.y)];
  };
  const realMatch = window.matchMedia;
  const touchDevice = realMatch('(pointer: coarse)').matches;
  let device = touchDevice;
  let input = new Input();
  let controls: TouchControls | null = null;
  const made: TouchControls[] = [];
  for (const op of ops) {
    let consumed: boolean | null = null;
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'touch':
        device = a[0];
        controls = null;
        break;
      case 'new':
        input = new Input();
        input.usingTouch = a[0];
        controls = null;
        break;
      case 'controls':
        window.matchMedia = ((q: string) => (q === '(pointer: coarse)' ? { matches: device } : realMatch(q))) as typeof window.matchMedia;
        try {
          controls = new TouchControls(input);
        } finally {
          window.matchMedia = realMatch;
        }
        made.push(controls);
        break;
      case 'layout': {
        const t = a[0] === 'gz' ? greenZoneTouchLayout(a[1], a[2]) : storyTouchLayout(a[1], a[2]);
        controls!.setLayout(t.buttons, t.view);
        break;
      }
      case 'layoutRaw': {
        const b = a[0] as number[];
        const v = a[1] as number[];
        const l: ButtonLayout = { peeX: b[0]!, peeY: b[1]!, peeR: b[2]!, barkX: b[3]!, barkY: b[4]!, barkR: b[5]!, runX: b[6]!, runY: b[7]!, runR: b[8]! };
        if (b.length > 9) Object.assign(l, { switchX: b[9], switchY: b[10], switchR: b[11] });
        controls!.setLayout(l, { w: v[0]!, h: v[1]!, top: v[2]! } as TouchView);
        break;
      }
      case 'configure': {
        const o: { pee: boolean; action: string; run?: boolean; story?: boolean; knight?: boolean } = { pee: a[0], action: a[1] };
        if (a[2] !== null) o.run = a[2];
        if (a[3] !== null) o.story = a[3];
        if (a[4] !== null) o.knight = a[4];
        controls!.configure(o);
        break;
      }
      case 'mode':
        controls!.setActionMode(a[0], a[1], a[2], a[3]);
        break;
      case 'enabled':
        controls!.setEnabled(a[0]);
        break;
      case 'pee':
        controls!.setPeeCharges(a[0], a[1], a[2]);
        break;
      case 'energy':
        controls!.setEnergy(a[0], a[1]);
        break;
      case 'barkReady':
        controls!.setBarkReady(a[0]);
        break;
      case 'settings':
        input.applyControls({ swipeUp: a[0], swipeDown: a[1], doubleTap: a[2], run: a[3], switcher: a[4], hand: a[5] } as ControlSettings);
        break;
      case 'gesture':
        (input as unknown as { fireGesture(kind: string, x: number, y: number): void }).fireGesture(a[0], a[1], a[2]);
        break;
      case 'update':
        if (a[0] === null) controls!.update();
        else controls!.update(a[0]);
        break;
      case 'joystick':
        Object.assign(input.joystick, { active: a[0], baseX: a[1], baseY: a[2], knobX: a[3], knobY: a[4] });
        break;
      case 'inputUpdate':
        input.update(a[0]);
        break;
      case 'press':
        input.buttons.get(a[0])!.pressed = a[1];
        break;
      case 'pressRun':
        input.pressRunButton();
        break;
      case 'usingTouch':
        input.usingTouch = a[0];
        break;
      case 'consume':
        consumed = input.consume(a[0]);
        break;
      default:
        throw new Error(`touch dump: op ${op[0]}`);
    }
    if (!controls) {
      states.push(null);
      continue;
    }
    const c = controls;
    const C = c as unknown as Inside;
    const btn = (b: Btn) => [d(b.position.x), d(b.position.y), b.visible, d(b.alpha)];
    states.push({
      visible: c.visible,
      buttons: [C.peeBtn, C.barkBtn, C.runBtn, C.switchBtn].map(btn),
      captions: [C.peeBtn, C.barkBtn, C.runBtn].map((b) => text(b.caption!)),
      icons: [C.peeBtn, C.barkBtn, C.runBtn].map((b) => [b.icon!.visible, d(b.icon!.position.x), d(b.icon!.position.y)]),
      drops: C.peeBtn.drops.map((s) => [d(s.position.x), d(s.position.y), s.visible, s.texture === drop0 ? 0 : s.texture === drop1 ? 1 : -1]),
      input: {
        buttons: [...input.buttons.values()].map((b) => [b.id, b.action, d(b.x), d(b.y), d(b.r), b.enabled, b.pressed]),
        joystickZone: zone(input.joystickZone),
        gestureZone: zone(input.gestureZone),
        joystickEnabled: input.joystickEnabled,
        gesturesEnabled: input.gesturesEnabled,
        runOn: input.runOn,
        stickRun: input.stickRun,
        runMode: input.runMode,
      },
      consumed,
      hints: [C.hints.visible, d(C.hints.alpha), C.hints.hintTexts.map(text)],
      hintWords: [...c.hintWords],
      streak: text(C.streak.word),
      gfx: {
        joy: index(C.joy.joy),
        peeRing: index(C.peeBtn.ring),
        regen: index(C.peeBtn.regen),
        barkRing: index(C.barkBtn.ring),
        modeIcon: index(C.barkBtn.modeIcon),
        runRing: index(C.runBtn.ring),
        runIcon: C.runBtn.icon && 'context' in C.runBtn.icon ? index(C.runBtn.icon as Graphics) : -1,
        energy: index(C.runBtn.energyRing),
        switchRing: index(C.switchBtn.ring),
        hints: index(C.hints.hintG),
        streak: index(C.streak.streak),
      },
    });
  }
  for (const c of made) c.destroy({ children: true });
  return fixture(AREA, 'run', SRC_CONTROLS, { touchDevice, ops: enc(ops), states, gfx });
}

/**
 * `chevrons`: the RUN button when no RUN icon was delivered (runIconTexture null: the old chevrons drawn, a branch the
 * booted game never reaches with its art): { icon: [x, y], gfx: its Graphics' contents as `run` writes them }. The
 * registry's 'runIcon_0' is taken out while the button is made, then the registry is rebuilt in its own order.
 */
function chevrons(): Fixture {
  const map = (textures as unknown as { map: Map<string, unknown> }).map;
  const entries = [...map];
  map.delete('runIcon_0');
  try {
    const b = new TouchButton('run');
    const icon = (b as unknown as Btn).icon;
    if (!icon || !('context' in icon)) throw new Error('touch dump: the RUN icon is not drawn');
    const out = { icon: [d(icon.position.x), d(icon.position.y)], gfx: gfxOf(icon as Graphics) };
    b.destroy({ children: true });
    return fixture(AREA, 'chevrons', SRC_BUTTONS, out);
  } finally {
    map.clear();
    for (const [k, v] of entries) map.set(k, v);
  }
}

/**
 * `sprites`: the round buttons' sprites as PIXI draws them, for TouchButton('pee'), ('action') and ('run'): each Sprite
 * child in order but the caption (a PixelText), [x, y, offset x, offset y, width, height] (the offset -anchor x orig:
 * where its top-left is drawn; the size its texture's orig), then the PEE button's again after placeDrops(15, false) and
 * setDrops(2, 5) (a new texture keeps the sprite's anchor as a fraction): { pee, action, run, peeAfter }.
 */
function sprites(): Fixture {
  const rows = (b: TouchButton): unknown[] =>
    (b.children as Container[])
      .filter((c): c is Sprite => 'anchor' in c && 'texture' in c && c !== (b as unknown as Btn).caption)
      // + 0: a zero offset written as 0 (its sign means nothing where a sprite is drawn).
      .map((s) => [d(s.position.x), d(s.position.y), d(-s.anchor.x * s.texture.orig.width + 0), d(-s.anchor.y * s.texture.orig.height + 0), d(s.texture.orig.width), d(s.texture.orig.height)]);
  const pee = new TouchButton('pee');
  const action = new TouchButton('action');
  const run = new TouchButton('run');
  const out: Record<string, unknown[]> = { pee: rows(pee), action: rows(action), run: rows(run) };
  pee.placeDrops(15, false);
  pee.setDrops(2, 5);
  out.peeAfter = rows(pee);
  for (const b of [pee, action, run]) b.destroy({ children: true });
  return fixture(AREA, 'sprites', SRC_BUTTONS, out);
}

export function dump(): Fixture[] {
  return [layouts(), drops(), run(), chevrons(), sprites()];
}
