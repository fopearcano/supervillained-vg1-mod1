import { afterEach, describe, expect, it, vi } from 'vitest';
import { INPUT } from '../src/config';
import { Input, joystickPush } from '../src/core/input';
import { PointerDevice, type PointerHost } from '../src/core/input/pointer';
import type { VirtualButton } from '../src/core/input/types';
import { Menu } from '../src/ui/widgets/menu';

// The menu draws with Pixi; what it does with a key press does not need WebGL.
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    addChild(..._children: unknown[]): void {}
  }
  class Graphics {
    clear(): this {
      return this;
    }
    rect(): this {
      return this;
    }
    fill(): this {
      return this;
    }
  }
  return { Container, Graphics };
});
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    readonly position = { set: () => {} };
    setOrigin(): this {
      return this;
    }
    setText(): this {
      return this;
    }
  },
}));

/** An Input attached to stand-ins for the page, and a way to press a key on it. */
function keyboard(): { input: Input; press: (code: string) => void } {
  const on = new Map<string, (e: unknown) => void>();
  const target = { addEventListener: (type: string, fn: (e: unknown) => void) => on.set(type, fn) };
  vi.stubGlobal('window', target);
  vi.stubGlobal('document', { addEventListener: () => {} });
  const input = new Input();
  input.attach({ addEventListener: () => {} } as unknown as HTMLElement, (x, y) => ({ x, y }));
  const press = (code: string) => {
    const e = { code, repeat: false, preventDefault: () => {} };
    on.get('keydown')!(e);
    on.get('keyup')!(e);
  };
  return { input, press };
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('continue / confirm / pick (Input.consumeContinue)', () => {
  it('Space, Enter, J and X all continue, once per press', () => {
    for (const code of ['Space', 'Enter', 'NumpadEnter', 'KeyJ', 'KeyX']) {
      const { input, press } = keyboard();
      press(code);
      expect(input.consumeContinue(), code).toBe(true);
      expect(input.consumeContinue(), `${code} again`).toBe(false);
    }
  });

  it('one Space counts once (it queues both PEE and confirm)', () => {
    const { input, press } = keyboard();
    press('Space');
    expect(input.consumeContinue()).toBe(true);
    expect(input.consume('pee')).toBe(false);
    expect(input.consume('confirm')).toBe(false);
  });

  it('the PEE and the action buttons continue too', () => {
    const { input } = keyboard();
    input.trigger('pee');
    expect(input.consumeContinue()).toBe(true);
    input.trigger('action');
    expect(input.consumeContinue()).toBe(true);
  });

  it('other keys do not continue, and Escape keeps its back for the screen', () => {
    const { input, press } = keyboard();
    for (const code of ['Escape', 'KeyP', 'KeyB', 'KeyU', 'KeyI', 'KeyQ', 'Tab', 'ArrowDown', 'KeyW']) press(code);
    expect(input.consumeContinue()).toBe(false);
    expect(input.consume('back')).toBe(true);
  });

  it('a press too old is forgotten', () => {
    const { input, press } = keyboard();
    press('KeyJ');
    input.update(INPUT.ACTION_TTL + 0.05);
    expect(input.consumeContinue()).toBe(false);
  });
});

describe('menus take the continue keys', () => {
  it('J picks the selected item, as Enter does', () => {
    for (const code of ['KeyJ', 'KeyX', 'Enter']) {
      const { input, press } = keyboard();
      const picked: string[] = [];
      const menu = new Menu([
        { label: 'RESUME', action: () => picked.push('resume') },
        { label: 'QUIT', action: () => picked.push('quit') },
      ]);
      menu.layout(100, 100);
      press('ArrowDown');
      press(code);
      menu.update(1 / 60, input);
      expect(picked, code).toEqual(['quit']);
    }
  });
});

describe('which hints a player gets (Input.usingTouch)', () => {
  /** An Input on stand-ins, and a pointer press of the given kind on its canvas. */
  function pointer(): { input: Input; down: (pointerType: string) => void } {
    const el = new Map<string, (e: unknown) => void>();
    vi.stubGlobal('window', { addEventListener: () => {} });
    vi.stubGlobal('document', { addEventListener: () => {} });
    const input = new Input();
    input.attach({ addEventListener: (type: string, fn: (e: unknown) => void) => el.set(type, fn) } as unknown as HTMLElement, (x, y) => ({ x, y }));
    let id = 0;
    const down = (pointerType: string) => {
      const e = { pointerType, pointerId: ++id, clientX: 100, clientY: 100, timeStamp: id * 1000, preventDefault: () => {}, target: { setPointerCapture: () => {} } };
      el.get('pointerdown')!(e);
      el.get('pointerup')!(e);
    };
    return { input, down };
  }

  it('a finger or a stylus means touch hints; a mouse does not', () => {
    for (const [kind, touch] of [
      ['touch', true],
      ['pen', true],
      ['mouse', false],
    ] as const) {
      const { input, down } = pointer();
      expect(input.usingTouch).toBe(false);
      down(kind);
      expect(input.usingTouch, kind).toBe(touch);
    }
  });
});

describe('a thumb held through a cut-in drives him again (PointerDevice.resumeHeld)', () => {
  /** A PointerDevice over a stub host: the joystick zone is the left half of a 200 x 400 screen. */
  function device(): { host: PointerHost & { joystickEnabled: boolean }; pointer: PointerDevice; ev: (type: 'down' | 'move' | 'up', x: number, y: number) => void } {
    const host = {
      usingTouch: false,
      buttons: new Map<string, VirtualButton>(),
      joystick: { active: false, baseX: 0, baseY: 0, knobX: 0, knobY: 0 },
      joystickZone: { x: 0, y: 0, w: 100, h: 400 },
      joystickEnabled: true,
      gestureZone: { x: 100, y: 0, w: 100, h: 400 },
      gesturesEnabled: false,
      trigger: () => {},
      pressRunButton: () => {},
      fireGesture: () => {},
      pushPress: () => {},
      pushRelease: () => {},
    };
    const pointer = new PointerDevice(host);
    let t = 1000;
    const ev = (type: 'down' | 'move' | 'up', x: number, y: number) => {
      t += 16;
      const e = { pointerId: 7, pointerType: 'touch', clientX: x, clientY: y, timeStamp: t, preventDefault: () => {}, target: { setPointerCapture: () => {} } } as unknown as PointerEvent;
      if (type === 'down') pointer.onPointerDown(e);
      else if (type === 'move') pointer.onPointerMove(e);
      else pointer.onPointerUp(e, false);
    };
    return { host, pointer, ev };
  }

  it('a thumb pushing on the joystick, switched off by a card, pushes again at once', () => {
    const { host, pointer, ev } = device();
    ev('down', 50, 300);
    ev('move', 50, 285);
    expect(host.joystick.active).toBe(true);
    // A cut-in (a card, a line) switches the joystick off; the thumb stays down.
    host.joystick.active = false;
    pointer.resumeHeld();
    expect(host.joystick.active).toBe(true);
    expect(host.joystick.knobY - host.joystick.baseY).toBe(-15);
    expect(host.joystick.knobX - host.joystick.baseX).toBe(0);
  });

  it('the knob follows the thumb while the joystick is off, so the push carries on where the thumb is', () => {
    const { host, pointer, ev } = device();
    ev('down', 50, 300);
    ev('move', 50, 285);
    host.joystick.active = false;
    ev('move', 62, 288);
    pointer.resumeHeld();
    expect(host.joystick.active).toBe(true);
    expect([host.joystick.knobX - host.joystick.baseX, host.joystick.knobY - host.joystick.baseY]).toEqual([12, -12]);
  });

  it('a thumb lifted is not held: nothing comes back', () => {
    const { host, pointer, ev } = device();
    ev('down', 50, 300);
    ev('move', 50, 285);
    host.joystick.active = false;
    ev('up', 50, 285);
    pointer.resumeHeld();
    expect(host.joystick.active).toBe(false);
  });

  it('while the controls are off (a card, the pause menu) the joystick stays off', () => {
    const { host, pointer, ev } = device();
    ev('down', 50, 300);
    ev('move', 50, 285);
    host.joystick.active = false;
    host.joystickEnabled = false;
    pointer.resumeHeld();
    expect(host.joystick.active).toBe(false);
  });

  it('the window losing the focus lets go of the thumb', () => {
    const { host, pointer, ev } = device();
    ev('down', 50, 300);
    ev('move', 50, 285);
    pointer.release();
    pointer.resumeHeld();
    expect(host.joystick.active).toBe(false);
  });

  it('Input: the held thumb moves him again on the first step after the controls come back', () => {
    const el = new Map<string, (e: unknown) => void>();
    vi.stubGlobal('window', { addEventListener: () => {} });
    vi.stubGlobal('document', { addEventListener: () => {} });
    const input = new Input();
    input.attach({ addEventListener: (type: string, fn: (e: unknown) => void) => el.set(type, fn) } as unknown as HTMLElement, (x, y) => ({ x, y }));
    input.joystickZone = { x: 0, y: 0, w: 100, h: 400 };
    input.joystickEnabled = true;
    const e = (y: number, t: number) => ({ pointerId: 3, pointerType: 'touch', clientX: 50, clientY: y, timeStamp: t, preventDefault: () => {}, target: { setPointerCapture: () => {} } });
    el.get('pointerdown')!(e(300, 1000));
    el.get('pointermove')!(e(278, 1016));
    input.update(1 / 60);
    expect(input.move.y).toBeLessThan(-0.9);
    // The card: controls off, joystick off (StoryControls.setControls(false)).
    input.joystickEnabled = false;
    input.joystick.active = false;
    input.update(1 / 60);
    expect(input.move.y).toBe(0);
    // The walk hands the controls back: the thumb, still down, drives him.
    input.joystickEnabled = true;
    input.update(1 / 60);
    expect(input.joystick.active).toBe(true);
    expect(input.move.y).toBeLessThan(-0.9);
    // The autopilot's override still wins and never wakes the joystick.
    input.joystick.active = false;
    input.override = { x: 0, y: 0 };
    input.update(1 / 60);
    expect(input.joystick.active).toBe(false);
  });
});

describe('where the movement came from (Input.moveAnalog)', () => {
  it('the joystick is analog; the keys and the autopilot are not', () => {
    const { input } = keyboard();
    Object.assign(input.joystick, { active: true, baseX: 50, baseY: 300, knobX: 62, knobY: 290 });
    input.update(1 / 60);
    expect(input.moveAnalog).toBe(true);
    input.override = { x: 0.5, y: -0.5 };
    input.update(1 / 60);
    expect(input.moveAnalog).toBe(false);
    input.override = null;
    input.joystick.active = false;
    input.update(1 / 60);
    expect(input.moveAnalog).toBe(false);
  });

  it('a key held while the thumb is down wins, and is not analog', () => {
    const on = new Map<string, (e: unknown) => void>();
    vi.stubGlobal('window', { addEventListener: (type: string, fn: (e: unknown) => void) => on.set(type, fn) });
    vi.stubGlobal('document', { addEventListener: () => {} });
    const input = new Input();
    input.attach({ addEventListener: () => {} } as unknown as HTMLElement, (x, y) => ({ x, y }));
    Object.assign(input.joystick, { active: true, baseX: 50, baseY: 300, knobX: 62, knobY: 290 });
    on.get('keydown')!({ code: 'ArrowUp', repeat: false, preventDefault: () => {} });
    input.update(1 / 60);
    expect(input.move.y).toBeLessThan(0);
    expect(input.moveAnalog).toBe(false);
  });
});

describe('RUN by the stick (CONTROLS > RUN: PUSH STICK, the default)', () => {
  const R = INPUT.JOYSTICK_RADIUS;
  /** The thumb `frac` of the joystick's radius from its base, up on screen; one update. */
  const push = (input: Input, frac: number) => {
    Object.assign(input.joystick, { active: true, baseX: 50, baseY: 300, knobX: 50, knobY: 300 - frac * R });
    input.update(1 / 60);
  };
  /** The default gestures, and this RUN mode. */
  const withRun = (input: Input, run: 'stick' | 'hold' | 'toggle') =>
    input.applyControls({ swipeUp: 'sword', swipeDown: 'run', doubleTap: 'bark', run, switcher: true, hand: 'right' });

  it('how far the thumb pushes: a fraction of the radius, 1 at the rim and beyond, 0 when off', () => {
    expect(joystickPush({ active: true, baseX: 0, baseY: 0, knobX: R / 2, knobY: 0 })).toBeCloseTo(0.5);
    expect(joystickPush({ active: true, baseX: 0, baseY: 0, knobX: 3 * R, knobY: 4 * R })).toBe(1);
    expect(joystickPush({ active: false, baseX: 0, baseY: 0, knobX: R, knobY: 0 })).toBe(0);
  });

  it('a new Input runs by the stick, as the default controls say', () => {
    expect(new Input().runMode).toBe('stick');
  });

  it('a light push walks, a full push runs, with no RUN button', () => {
    const { input } = keyboard();
    withRun(input, 'stick');
    push(input, 0.5);
    expect(input.runHeld).toBe(false);
    // Full walking speed (from about 0.63 of the radius) is still a walk.
    push(input, INPUT.STICK_RUN_AT - 0.05);
    expect(Math.hypot(input.move.x, input.move.y)).toBeGreaterThan(0.55);
    expect(input.runHeld).toBe(false);
    push(input, INPUT.STICK_RUN_AT);
    expect(input.runHeld).toBe(true);
    push(input, 1);
    expect(input.runHeld).toBe(true);
    // The thumb lifted: no running.
    input.joystick.active = false;
    input.update(1 / 60);
    expect(input.runHeld).toBe(false);
  });

  it('only in that mode: with HOLD or TAP ON/OFF a full push walks', () => {
    for (const run of ['hold', 'toggle'] as const) {
      const { input } = keyboard();
      withRun(input, run);
      push(input, 1);
      expect(input.runHeld, run).toBe(false);
    }
  });

  it('a key held while the thumb pushes wins: the stick does not run him', () => {
    const on = new Map<string, (e: unknown) => void>();
    vi.stubGlobal('window', { addEventListener: (type: string, fn: (e: unknown) => void) => on.set(type, fn) });
    vi.stubGlobal('document', { addEventListener: () => {} });
    const input = new Input();
    input.attach({ addEventListener: () => {} } as unknown as HTMLElement, (x, y) => ({ x, y }));
    withRun(input, 'stick');
    on.get('keydown')!({ code: 'ArrowUp', repeat: false, preventDefault: () => {} });
    push(input, 1);
    expect(input.runHeld).toBe(false);
  });

  it('Shift and K run in every mode; the autopilot (override) decides alone', () => {
    for (const run of ['stick', 'hold', 'toggle'] as const) {
      const on = new Map<string, (e: unknown) => void>();
      vi.stubGlobal('window', { addEventListener: (type: string, fn: (e: unknown) => void) => on.set(type, fn) });
      vi.stubGlobal('document', { addEventListener: () => {} });
      const input = new Input();
      input.attach({ addEventListener: () => {} } as unknown as HTMLElement, (x, y) => ({ x, y }));
      withRun(input, run);
      for (const code of ['ShiftLeft', 'KeyK']) {
        on.get('keydown')!({ code, repeat: false, preventDefault: () => {} });
        input.update(1 / 60);
        expect(input.runHeld, `${run} ${code}`).toBe(true);
        on.get('keyup')!({ code, repeat: false, preventDefault: () => {} });
        input.update(1 / 60);
        expect(input.runHeld, `${run} ${code} up`).toBe(false);
      }
    }
    const { input } = keyboard();
    withRun(input, 'stick');
    push(input, 1);
    input.override = { x: 0, y: -1 };
    input.update(1 / 60);
    expect(input.runHeld).toBe(false);
    input.override = { x: 0, y: -1, run: true };
    expect(input.runHeld).toBe(true);
  });

  it('a gesture bound to RUN does nothing with the stick; switching to the stick drops a RUN switched on', () => {
    const { input } = keyboard();
    withRun(input, 'stick');
    input.fireGesture('swipeDown', 150, 300);
    expect(input.runOn).toBe(false);
    expect(input.runHeld).toBe(false);
    withRun(input, 'toggle');
    input.fireGesture('swipeDown', 150, 300);
    expect(input.runOn).toBe(true);
    withRun(input, 'stick');
    expect(input.runOn).toBe(false);
    expect(input.runHeld).toBe(false);
  });
});

describe('presses: a finger is read where it goes down, a tap where it lifts (Input.consumePresses)', () => {
  /** A PointerDevice over a stub host with nothing on screen: every finger is a plain tap pointer. */
  function device(): { presses: Array<[number, number]>; releases: Array<[number, number]>; ev: (type: 'down' | 'move' | 'up', x: number, y: number) => void } {
    const presses: Array<[number, number]> = [];
    const releases: Array<[number, number]> = [];
    const host = {
      usingTouch: false,
      buttons: new Map<string, VirtualButton>(),
      joystick: { active: false, baseX: 0, baseY: 0, knobX: 0, knobY: 0 },
      joystickZone: { x: 0, y: 0, w: 0, h: 0 },
      joystickEnabled: false,
      gestureZone: { x: 0, y: 0, w: 0, h: 0 },
      gesturesEnabled: false,
      trigger: () => {},
      pressRunButton: () => {},
      fireGesture: () => {},
      pushPress: (x: number, y: number) => void presses.push([x, y]),
      pushRelease: (x: number, y: number) => void releases.push([x, y]),
    };
    const pointer = new PointerDevice(host);
    let t = 1000;
    const ev = (type: 'down' | 'move' | 'up', x: number, y: number) => {
      t += 16;
      const e = { pointerId: 3, pointerType: 'touch', clientX: x, clientY: y, timeStamp: t, preventDefault: () => {}, target: { setPointerCapture: () => {} } } as unknown as PointerEvent;
      if (type === 'down') pointer.onPointerDown(e);
      else if (type === 'move') pointer.onPointerMove(e);
      else pointer.onPointerUp(e, false);
    };
    return { presses, releases, ev };
  }

  it('a finger is a press when it goes down, and a tap only when it lifts', () => {
    const { presses, releases, ev } = device();
    ev('down', 40, 60);
    expect(presses).toEqual([[40, 60]]);
    expect(releases).toEqual([]);
    ev('up', 40, 60);
    expect(releases).toEqual([[40, 60]]);
  });

  it('a finger that slides away is still a press, but no tap', () => {
    const { presses, releases, ev } = device();
    ev('down', 40, 60);
    ev('move', 90, 60);
    ev('up', 90, 60);
    expect(presses).toEqual([[40, 60]]);
    expect(releases).toEqual([]);
  });

  it('Input: automation taps are a press and a tap; reading the presses drops the taps of the same fingers', () => {
    const input = new Input();
    input.pushTap(10, 20);
    expect(input.peekTaps()).toEqual([{ x: 10, y: 20 }]);
    expect(input.consumePresses()).toEqual([{ x: 10, y: 20 }]);
    expect(input.consumeTaps()).toEqual([]);
    expect(input.consumePresses()).toEqual([]);
    input.pushPress(5, 6);
    input.clearPending();
    expect(input.consumePresses()).toEqual([]);
  });
});
