import { describe, expect, it, vi } from 'vitest';
import { BLADDER } from '../src/config';
import { Input } from '../src/core/input';
import { SPRITES } from '../src/core/assets/manifest';
import { TouchControls } from '../src/ui/touch/touchControls';
import { greenZoneTouchLayout } from '../src/ui/touch/touchLayout';
import { touchHint } from '../src/ui/screens/briefingScene';

// Drawing needs WebGL and a canvas; which streak is shown does not.
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    alpha = 1;
    y = 0;
    readonly position = {
      x: 0,
      y: 0,
      set(x: number, y: number): void {
        this.x = x;
        this.y = y;
      },
    };
    addChild(..._children: unknown[]): void {}
    addChildAt(_child: unknown, _index: number): void {}
  }
  class Graphics extends Container {
    clear(): this {
      return this;
    }
    circle(): this {
      return this;
    }
    rect(): this {
      return this;
    }
    arc(): this {
      return this;
    }
    poly(): this {
      return this;
    }
    moveTo(): this {
      return this;
    }
    lineTo(): this {
      return this;
    }
    fill(): this {
      return this;
    }
    stroke(): this {
      return this;
    }
  }
  class Sprite extends Container {
    constructor(public texture: unknown) {
      super();
    }
  }
  return { Container, Graphics, Sprite };
});
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    visible = true;
    alpha = 1;
    y = 0;
    text = '';
    readonly position = { set(): void {} };
    constructor(text: string) {
      this.text = text;
    }
    setOrigin(): this {
      return this;
    }
    setText(text: string): this {
      this.text = text;
      return this;
    }
    setStyle(): this {
      return this;
    }
  },
}));
vi.mock('../src/core/assets', () => ({ textures: { get: (name: string) => name } }));
vi.mock('../src/core/assets/build', () => ({ runIconTexture: () => null }));

/** Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet. */
const LANDSCAPE_VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
] as const;

/** A gesture made on the touch screen, through Input's own path (bound action + streak). */
function gesture(input: Input, kind: 'swipeUp' | 'swipeDown' | 'doubleTap', x = 180, y = 300): void {
  (input as unknown as { fireGesture(kind: string, x: number, y: number): void }).fireGesture(kind, x, y);
}
function swipeUp(input: Input, x = 180, y = 300): void {
  gesture(input, 'swipeUp', x, y);
}

/** Whether the controls show a gesture's streak and its word now. */
function streakShown(controls: TouchControls): boolean {
  return (controls as unknown as { streakText: { visible: boolean } }).streakText.visible;
}

/** A story walk's controls on a phone: touch seen, the controls on, as StoryControls.setControls leaves them. */
function storyControls(opts: { knight?: boolean; run?: boolean; modes?: number } = {}): { input: Input; controls: TouchControls } {
  const input = new Input();
  input.usingTouch = true;
  const controls = new TouchControls(input);
  controls.setLayout({ peeX: 140, peeY: 380, peeR: 15, barkX: 174, barkY: 390, barkR: 19, runX: 155, runY: 350, runR: 15 }, { w: 200, h: 430, top: 70 });
  controls.configure({ pee: false, action: 'BARK', run: opts.run ?? true, story: true, knight: opts.knight });
  controls.setActionMode('bark', 'BARK', 0, opts.modes ?? 1);
  controls.setEnabled(true);
  return { input, controls };
}

/** Gestures bound to the switcher (swipe up), RUN (swipe down) and BARK (double tap). */
const SWITCH_RUN_BARK = { swipeUp: 'switch', swipeDown: 'run', doubleTap: 'bark', run: 'hold', switcher: true, hand: 'right' } as const;

describe('the streak of a gesture', () => {
  it('is drawn where a gesture is made', () => {
    const { input, controls } = storyControls({ knight: true });
    controls.update();
    expect(streakShown(controls)).toBe(false);
    swipeUp(input);
    controls.update();
    expect(streakShown(controls)).toBe(true);
  });

  it("is not drawn again by the next scene's controls", () => {
    const { input, controls: before } = storyControls({ knight: true });
    swipeUp(input);
    before.update();
    expect(streakShown(before)).toBe(true);
    // The scene changes: its controls are made anew over the same Input.
    const after = new TouchControls(input);
    after.configure({ pee: false, action: 'BARK', story: true, knight: true });
    after.update();
    expect(streakShown(after)).toBe(false);
    // A gesture made in the new scene still shows.
    swipeUp(input, 170, 320);
    after.update();
    expect(streakShown(after)).toBe(true);
  });
});

describe('phone controls offer only what works', () => {
  it('before the armour: no SWORD or SHIELD hint, and a swipe up leaves no streak', () => {
    const { input, controls } = storyControls();
    controls.update();
    expect(controls.hintWords).toEqual(['BARK']);
    swipeUp(input);
    controls.update();
    expect(streakShown(controls)).toBe(false);
    // The action still fires: the walk decides what it does (in Level 2 it says where the sword is).
    expect(input.consume('strike')).toBe(true);
    // The double tap barks, and shows it.
    gesture(input, 'doubleTap');
    controls.update();
    expect(streakShown(controls)).toBe(true);
  });

  it('a knight: SWORD, SHIELD and BARK, and the swipe up shows', () => {
    const { input, controls } = storyControls({ knight: true });
    controls.update();
    expect(controls.hintWords).toEqual(['SWORD', 'SHIELD', 'BARK']);
    swipeUp(input);
    controls.update();
    expect(streakShown(controls)).toBe(true);
  });

  it('the hints follow the armour: configured again as a knight, the rows come back', () => {
    const { controls } = storyControls();
    controls.update();
    expect(controls.hintWords).toEqual(['BARK']);
    controls.configure({ pee: false, action: 'BARK', story: true, knight: true });
    controls.setActionMode('bark', 'BARK', 0, 3);
    controls.update();
    expect(controls.hintWords).toEqual(['SWORD', 'SHIELD', 'BARK']);
  });

  it('SWITCH only with a switcher on screen, RUN only where RUN is shown', () => {
    const one = storyControls({ knight: true, modes: 1 });
    one.input.applyControls(SWITCH_RUN_BARK);
    one.controls.update();
    expect(one.controls.hintWords).toEqual(['RUN', 'BARK']);
    const many = storyControls({ knight: true, modes: 3, run: false });
    many.input.applyControls(SWITCH_RUN_BARK);
    many.controls.update();
    expect(many.controls.hintWords).toEqual(['SWITCH', 'BARK']);
    // The switcher switched off in CONTROLS: no SWITCH either.
    many.input.applyControls({ ...SWITCH_RUN_BARK, switcher: false });
    many.controls.update();
    expect(many.controls.hintWords).toEqual(['BARK']);
  });

  it('the Green Zone: no hints; a swipe up (SWORD) leaves no streak, the double tap (BARK) does', () => {
    const input = new Input();
    input.usingTouch = true;
    const controls = new TouchControls(input);
    controls.setEnabled(true);
    controls.update();
    expect(controls.hintWords).toEqual([]);
    swipeUp(input);
    controls.update();
    expect(streakShown(controls)).toBe(false);
    gesture(input, 'doubleTap');
    controls.update();
    expect(streakShown(controls)).toBe(true);
  });
});

describe('RUN: PUSH STICK (the default) has no RUN button', () => {
  /** The RUN button: drawn, and live under a finger. */
  function runButton(input: Input, controls: TouchControls): { shown: boolean; live: boolean } {
    const btn = (controls as unknown as { runBtn: { visible: boolean } }).runBtn;
    return { shown: btn.visible, live: !!input.buttons.get('run')?.enabled };
  }

  it('a walk where he may run: no RUN button, no RUN gesture hint or streak', () => {
    const { input, controls } = storyControls({ knight: true, modes: 1 });
    input.applyControls({ ...SWITCH_RUN_BARK, run: 'stick' });
    controls.update();
    expect(runButton(input, controls)).toEqual({ shown: false, live: false });
    expect(controls.hintWords).toEqual(['BARK']);
    gesture(input, 'swipeDown');
    controls.update();
    expect(streakShown(controls)).toBe(false);
    expect(input.runOn).toBe(false);
  });

  it('CONTROLS changed mid-walk (the pause menu): HOLD brings the button back, PUSH STICK takes it away', () => {
    const { input, controls } = storyControls({ knight: true, modes: 1 });
    controls.update();
    expect(runButton(input, controls)).toEqual({ shown: false, live: false });
    input.applyControls(SWITCH_RUN_BARK);
    controls.update();
    expect(runButton(input, controls)).toEqual({ shown: true, live: true });
    expect(controls.hintWords).toEqual(['RUN', 'BARK']);
    input.applyControls({ ...SWITCH_RUN_BARK, run: 'stick' });
    controls.update();
    expect(runButton(input, controls)).toEqual({ shown: false, live: false });
    expect(controls.hintWords).toEqual(['BARK']);
  });

  it('a walking-pace walk keeps RUN hidden in every mode; the controls off take it away too', () => {
    for (const run of ['stick', 'hold', 'toggle'] as const) {
      const { input, controls } = storyControls({ run: false });
      input.applyControls({ ...SWITCH_RUN_BARK, run });
      controls.update();
      expect(runButton(input, controls), run).toEqual({ shown: false, live: false });
    }
    const { input, controls } = storyControls();
    input.applyControls(SWITCH_RUN_BARK);
    controls.update();
    controls.setEnabled(false);
    expect(runButton(input, controls).live).toBe(false);
    controls.setEnabled(true);
    expect(runButton(input, controls).live).toBe(true);
    input.applyControls({ ...SWITCH_RUN_BARK, run: 'stick' });
    controls.update();
    controls.setEnabled(false);
    controls.setEnabled(true);
    expect(runButton(input, controls).live).toBe(false);
  });

  it("the briefing's touch hint says how RUN works now, in lines that fit the narrowest screen", () => {
    expect(touchHint(false, 'stick')).toBe('LEFT: DRAG TO MOVE\nDRAG FAR TO RUN\nBUTTONS: PEE, BARK');
    expect(touchHint(true, 'stick')).toBe('RIGHT: DRAG TO MOVE\nDRAG FAR TO RUN\nBUTTONS: PEE, BARK');
    expect(touchHint(false, 'hold')).toBe('LEFT: DRAG TO MOVE\nBUTTONS: PEE, BARK, RUN\nHOLD RUN TO RUN');
    expect(touchHint(false, 'toggle')).toBe('LEFT: DRAG TO MOVE\nBUTTONS: PEE, BARK, RUN\nTAP RUN: ON / OFF');
    for (const hand of [false, true]) for (const run of ['stick', 'hold', 'toggle'] as const) for (const line of touchHint(hand, run).split('\n')) expect(line.length, line).toBeLessThanOrEqual(23);
  });
});

describe("the PEE button's droplets", () => {
  type At = { position: { x: number; y: number } };
  type Box = { x0: number; y0: number; x1: number; y1: number };
  const DROP = SPRITES.drop;
  /** A droplet's box on screen (its sprite, by its anchor), the PEE button being at (x, y). */
  const box = (d: At, x: number, y: number): Box => {
    const x0 = x + d.position.x - DROP.anchorX;
    const y0 = y + d.position.y - DROP.anchorY;
    return { x0, y0, x1: x0 + DROP.w, y1: y0 + DROP.h };
  };
  /** Distance from a circle's centre to the nearest point of a box. */
  const reach = (b: Box, cx: number, cy: number) => Math.hypot(Math.max(b.x0 - cx, 0, cx - b.x1), Math.max(b.y0 - cy, 0, cy - b.y1));

  /**
   * The droplets of the Green Zone's layout on a `w` x `h` view (RUN shown: the hold mode, with its
   * energy ring): one for each pee he holds, clear of each other, of every button and of the edge.
   */
  function checkDrops(w: number, h: number, hand: 'right' | 'left'): void {
    const input = new Input();
    input.applyControls({ ...SWITCH_RUN_BARK, run: 'hold', switcher: false, hand });
    const controls = new TouchControls(input);
    // The Green Zone's layout (GameScene.resize): upright as always, sideways in from the edges.
    const touch = greenZoneTouchLayout(w, h);
    controls.setLayout(touch.buttons, touch.view);
    controls.configure({ pee: true, action: 'BARK', story: false });
    controls.setPeeCharges(BLADDER.MAX_CHARGES, BLADDER.MAX_CHARGES, 0);
    const c = controls as unknown as { peeBtn: At & { drops: At[] }; barkBtn: At; runBtn: At };
    const pee = c.peeBtn.position;
    const drops = c.peeBtn.drops.map((d) => box(d, pee.x, pee.y));
    const where = `${w} x ${h} px, ${hand} hand`;
    expect(drops.length, where).toBe(5);
    // On the joystick's side of the button.
    for (const d of drops) expect(hand === 'right' ? d.x0 < pee.x : d.x1 > pee.x, where).toBe(true);
    drops.forEach((a, k) =>
      drops.forEach((b, j) => {
        if (j > k) expect(a.x1 <= b.x0 || b.x1 <= a.x0 || a.y1 <= b.y0 || b.y1 <= a.y0, `${where}: droplets ${k} and ${j} overlap`).toBe(true);
      }),
    );
    // Clear of each ring: PEE's regen arc (r + 2.5), BARK's ring (r + 0.5), RUN's energy ring (r + 3).
    const rings = [
      { name: 'PEE', x: pee.x, y: pee.y, r: 15 + 2.5 },
      { name: 'BARK', x: c.barkBtn.position.x, y: c.barkBtn.position.y, r: 17 + 0.5 },
      { name: 'RUN', x: c.runBtn.position.x, y: c.runBtn.position.y, r: 15 + 3 },
    ];
    for (const d of drops) {
      for (const r of rings) expect(reach(d, r.x, r.y), `${where}: a droplet touches ${r.name}`).toBeGreaterThan(r.r);
      expect(d.x0 >= 1 && d.x1 <= w - 1 && d.y1 <= h - 1, `${where}: a droplet off the screen`).toBe(true);
    }
  }

  it('one for each pee he holds, clear of each other, of every button and of the screen edge, right and left handed', () => {
    for (const w of [192, 216, 270]) for (const hand of ['right', 'left'] as const) checkDrops(w, 400, hand);
  });

  it('the same on a phone or a tablet held sideways (OPTIONS > LANDSCAPE)', () => {
    for (const [w, h] of LANDSCAPE_VIEWS) for (const hand of ['right', 'left'] as const) checkDrops(w, h, hand);
  });
});
