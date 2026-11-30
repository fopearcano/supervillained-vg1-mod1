import type { Game } from '../../core/app/game';
import { PixelText } from '../../core/render/text/pixelText';
import { type ControlSettings, DEFAULT_CONTROLS, type GestureBinding, nextBinding, nextRunMode, type RunMode } from '../../core/state/settings';
import { Menu } from '../widgets/menu';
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
 * OPTIONS > CONTROLS (also in both pause menus, the story's and the Green Zone walk's): what the
 * right-hand gestures do, how he runs (a full push of the joystick, RUN held, or RUN switched), the
 * action button's switcher, and the buttons for the right or the left hand.
 * Changes apply at once (Game.updateSettings → Input.applyControls) and are saved.
 */
export class ControlsScene extends Overlay {
  private readonly heading = big('CONTROLS', C.yellow, 2);
  private readonly help: PixelText;
  private readonly menu: Menu;

  constructor(
    game: Game,
    private readonly onBack: () => void,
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
    const cycle = (key: 'swipeUp' | 'swipeDown' | 'doubleTap') => () => change((k) => (k[key] = nextBinding(k[key])));
    this.menu = new Menu(
      [
        { label: () => `SWIPE UP: ${BINDING_LABEL[c().swipeUp]}`, action: cycle('swipeUp'), color: C.cyan },
        { label: () => `SWIPE DOWN: ${BINDING_LABEL[c().swipeDown]}`, action: cycle('swipeDown'), color: C.cyan },
        { label: () => `DOUBLE TAP: ${BINDING_LABEL[c().doubleTap]}`, action: cycle('doubleTap'), color: C.cyan },
        {
          label: () => `RUN: ${RUN_LABEL[c().run]}`,
          action: () => change((k) => (k.run = nextRunMode(k.run))),
          color: C.green,
        },
        {
          label: () => (c().switcher ? 'SWITCHER: ON' : 'SWITCHER: OFF'),
          action: () => change((k) => (k.switcher = !k.switcher)),
          color: C.yellow,
        },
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
    this.help = new PixelText(
      'GESTURES: ON THE BUTTON SIDE, ABOVE THE BUTTONS. SWORD AND SHIELD ONCE HE IS A KNIGHT.\n\nKEYS: J ACTION   B BARK\nU SWORD   I SHIELD (HOLD)\nQ SWITCH   K RUN',
      { color: '#9aa4c0', shadow: '#000000', align: 'center', maxWidth: 196, lineGap: 3 },
    ).setOrigin(0.5, 0);
    this.root.addChild(this.heading, this.menu.root, this.help);
  }

  protected layout(): void {
    const { w, h } = this;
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
