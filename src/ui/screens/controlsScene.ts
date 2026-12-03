import { isLandscape } from '../../core/app/display';
import type { Game } from '../../core/app/game';
import { pixelFont } from '../../core/render/text/pixelFont';
import { PixelText } from '../../core/render/text/pixelText';
import {
  type ControlSettings,
  DEFAULT_CONTROLS,
  type GestureBinding,
  nextBinding,
  nextRunMode,
  nextWalkBinding,
  type RunMode,
  walkBinding,
} from '../../core/state/settings';
import { Menu, type MenuItem } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C } from '../widgets/retro';

const BINDING_LABEL: Record<GestureBinding, string> = {
  off: 'OFF',
  action: 'ACTION BUTTON',
  bark: 'BARK',
  sword: 'SWORD',
  shield: 'SHIELD',
  switch: 'SWITCH',
  run: 'RUN ON/OFF',
};

/** CONTROLS > RUN: a full push of the joystick runs, the RUN button held, or RUN tapped on and off. */
const RUN_LABEL: Record<RunMode, string> = {
  stick: 'PUSH STICK',
  hold: 'HOLD',
  toggle: 'TAP ON/OFF',
};

/**
 * Which controls the screen shows: 'story', all of them (the full game, the knight's SWORD and
 * SHIELD and the action button's switcher included); 'walk', only what the Green Zone walk uses
 * (the test edition, which has no knight and no switcher).
 */
export type ControlsScope = 'story' | 'walk';

/** The help under (sideways: beside) the rows: what the gestures are, then the keys, two a line. */
const GESTURES_HELP: Record<ControlsScope, string> = {
  story: 'GESTURES: ON THE BUTTON SIDE, ABOVE THE BUTTONS. SWORD AND SHIELD ONCE HE IS A KNIGHT.',
  walk: 'GESTURES: ON THE BUTTON SIDE, ABOVE THE BUTTONS.',
};
const KEY_LINES: Record<ControlsScope, ReadonlyArray<readonly string[]>> = {
  story: [
    ['J ACTION', 'B BARK'],
    ['U SWORD', 'I SHIELD (HOLD)'],
    ['Q SWITCH', 'K RUN'],
  ],
  walk: [
    ['J ACTION', 'B BARK'],
    ['SPACE PEE', 'K RUN'],
  ],
};

/**
 * The help's text, `maxChars` glyphs a line (0: no limit): the keys two a line, as upright; when a
 * line of two does not fit (the narrow column of a 4:3 tablet held sideways), one key a line under
 * KEYS:, so a key never ends a line apart from what it does. Pure (tests/pauseMenus.test.ts).
 */
export function controlsHelp(scope: ControlsScope, maxChars = 0): string {
  const lines = KEY_LINES[scope];
  // The text wraps with single spaces between its words (PixelText).
  const fits = lines.every((pair, k) => `${k === 0 ? 'KEYS: ' : ''}${pair.join(' ')}`.length <= maxChars);
  const keys = maxChars <= 0 || fits ? `KEYS: ${lines.map((pair) => pair.join('   ')).join('\n')}` : `KEYS:\n${lines.flat().join('\n')}`;
  return `${GESTURES_HELP[scope]}\n\n${keys}`;
}

/**
 * OPTIONS > CONTROLS (also in both pause menus, the story's and the Green Zone walk's): what the
 * right-hand gestures do, how he runs (a full push of the joystick, RUN held, or RUN switched), the
 * action button's switcher, and the buttons for the right or the left hand. In the scope 'walk'
 * (the test edition) the gestures offer only what the walk does (WALK_GESTURE_BINDINGS: a SWORD or
 * SHIELD binding reads OFF there) and there is no switcher row.
 * Changes apply at once (Game.updateSettings → Input.applyControls) and are saved.
 */
export class ControlsScene extends Overlay {
  private readonly heading = big('CONTROLS', C.yellow, 2);
  private readonly help: PixelText;
  private readonly menu: Menu;

  constructor(
    game: Game,
    private readonly onBack: () => void,
    private readonly scope: ControlsScope = 'story',
  ) {
    // Opaque: it opens over OPTIONS or the pause menu.
    super(game, 1);
    const c = () => game.settings.controls;
    /** Changes the controls (saved and applied at once), with a click. */
    const change = (fn: (controls: ControlSettings) => void) => {
      game.updateSettings((s) => fn(s.controls));
      game.audio.play('click');
      this.menu.refreshLabels();
    };
    const walk = scope === 'walk';
    /** What a binding reads as, and the next one, in this scope. */
    const shown = walk ? walkBinding : (b: GestureBinding) => b;
    const next = walk ? nextWalkBinding : nextBinding;
    type Gesture = 'swipeUp' | 'swipeDown' | 'doubleTap';
    const cycle = (key: Gesture) => () => change((k) => (k[key] = next(k[key])));
    const gesture = (key: Gesture, name: string): MenuItem => ({
      label: () => `${name}: ${BINDING_LABEL[shown(c()[key])]}`,
      action: cycle(key),
      color: C.cyan,
    });
    const switcher: MenuItem = {
      label: () => (c().switcher ? 'SWITCHER: ON' : 'SWITCHER: OFF'),
      action: () => change((k) => (k.switcher = !k.switcher)),
      color: C.yellow,
    };
    this.menu = new Menu(
      [
        gesture('swipeUp', 'SWIPE UP'),
        gesture('swipeDown', 'SWIPE DOWN'),
        gesture('doubleTap', 'DOUBLE TAP'),
        {
          label: () => `RUN: ${RUN_LABEL[c().run]}`,
          action: () => change((k) => (k.run = nextRunMode(k.run))),
          color: C.green,
        },
        ...(walk ? [] : [switcher]),
        {
          label: () => (c().hand === 'left' ? 'BUTTONS: LEFT HAND' : 'BUTTONS: RIGHT HAND'),
          action: () => change((k) => (k.hand = k.hand === 'left' ? 'right' : 'left')),
          color: C.yellow,
        },
        {
          label: 'DEFAULTS',
          action: () => change((k) => Object.assign(k, DEFAULT_CONTROLS)),
          color: C.pink,
        },
        { label: 'BACK', action: () => this.onBack(), color: C.white },
      ],
      176,
      16,
      4,
    );
    this.help = new PixelText(controlsHelp(scope), { color: '#9aa4c0', shadow: '#000000', align: 'center', maxWidth: 196, lineGap: 3 }).setOrigin(0.5, 0);
    this.root.addChild(this.heading, this.menu.root, this.help);
  }

  protected layout(): void {
    const { w, h } = this;
    if (isLandscape(w, h)) {
      // Sideways: the rows in one column on the left (their gaps close up if they must), the help
      // beside them on the right.
      const top = 30;
      const room = h - top - 6;
      const menuW = this.menu.widthWithin(room);
      const helpLeft = 8 + menuW + 12;
      const helpW = Math.min(196, w - helpLeft - 8);
      this.heading.position.set(Math.round(w / 2), 14);
      this.menu.layout(8 + menuW / 2, top, room);
      this.help.setText(controlsHelp(this.scope, Math.floor(helpW / pixelFont().advance)));
      this.help.setStyle({ maxWidth: helpW });
      this.help.position.set(Math.round(helpLeft + (w - 8 - helpLeft) / 2), Math.round(top + Math.max(0, (this.menu.heightWithin(room) - this.help.textHeight) / 2)));
      return;
    }
    // Back from sideways: the help's own text and width again.
    this.help.setText(controlsHelp(this.scope));
    if (this.help.style.maxWidth !== 196) this.help.setStyle({ maxWidth: 196 });
    const top = Math.round(Math.max(64, h * 0.2));
    this.heading.position.set(Math.round(w / 2), top - 22);
    this.menu.layout(w / 2, top);
    this.help.position.set(Math.round(w / 2), top + this.menu.contentHeight + 10);
  }

  /** Android Back: BACK. */
  back(): void {
    this.onBack();
  }

  override update(dt: number): void {
    super.update(dt);
    const input = this.game.input;
    if (input.consume('menu') || input.consume('back')) {
      this.onBack();
      return;
    }
    if (this.time > 0.25) this.menu.update(dt, input);
  }
}
