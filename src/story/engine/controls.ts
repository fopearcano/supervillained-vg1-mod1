import type { ActionMode } from '../../ui/touch/touchControls';
import type { StoryScene } from './storyScene';

/**
 * What the joystick and the buttons do in the story: on or off, the action button's label and
 * modes (the switcher cycles them), and what a step wanted, kept through the pause menu
 * (StoryScene delegates to it; the touch buttons themselves are the scene's `controls`).
 */
export class StoryControls {
  /** What the last setControls asked for: on or off (read by scripts/playtest.mjs every frame). */
  controlsWanted = false;
  private controlsAction = 'BARK';
  private controlsRun = true;
  private controlsOpts: { own?: boolean; fight?: boolean } = {};
  /** What the action button can do in this walk, and what it does now (the switcher cycles). */
  actionModes: ActionMode[] = ['bark'];
  actionMode: ActionMode = 'bark';

  constructor(private readonly scene: StoryScene) {}

  /**
   * Lets the joystick / action button (and RUN, unless walking pace only) drive Zampanò.
   * `own`: the scene has its own action (LOOK, VOW...), first among the action button's modes;
   * an own action labelled BARK (1.1's bucket, 2.1's helm) is the only bark: no second BARK mode.
   * `fight`: start on the SWORD (knights) or BARK.
   */
  setControls(on: boolean, action: string, run: boolean, opts: { own?: boolean; fight?: boolean; keepMode?: boolean }): void {
    this.controlsWanted = on;
    this.controlsAction = action;
    this.controlsRun = run;
    this.controlsOpts = opts;
    const knighted = this.scene.knighted;
    this.scene.controls.configure({ pee: false, action, run, story: true, knight: knighted });
    const ownBark = !!opts.own && action === 'BARK';
    const modes: ActionMode[] = [];
    if (opts.own || action !== 'BARK') modes.push('scene');
    if (!ownBark) modes.push('bark');
    if (knighted) modes.push('sword', 'shield');
    this.actionModes = modes;
    const keep = opts.keepMode && modes.includes(this.actionMode);
    this.setActionMode(keep ? this.actionMode : opts.fight ? (knighted ? 'sword' : ownBark ? 'scene' : 'bark') : modes[0]!);
    this.scene.controls.setEnabled(on);
    if (!on) {
      this.scene.game.input.joystick.active = false;
      this.scene.world?.player.setIntent(0, 0);
    }
  }

  setActionMode(mode: ActionMode): void {
    if (!this.actionModes.includes(mode)) return;
    this.actionMode = mode;
    const label = mode === 'scene' ? this.controlsAction : mode === 'bark' ? 'BARK' : mode === 'sword' ? 'SWORD' : 'SHIELD';
    this.scene.controls.setActionMode(mode, label, this.actionModes.indexOf(mode), this.actionModes.length);
  }

  /** The switcher (button, Q / Tab, or a gesture): the action button's next mode. */
  cycleActionMode(): void {
    const m = this.actionModes;
    if (m.length < 2) return;
    this.setActionMode(m[(m.indexOf(this.actionMode) + 1) % m.length]!);
    this.scene.game.audio.play('click');
    // Without the touch buttons on screen, say it.
    if (!this.scene.game.input.usingTouch) {
      const label = this.actionMode === 'scene' ? this.controlsAction : this.actionMode.toUpperCase();
      this.scene.notice(`J: ${label}`, '#9ad8ff');
    }
  }

  /** Pause menu opened: freeze input without forgetting what the step wanted. */
  suspendControls(): void {
    this.scene.controls.setEnabled(false);
    this.scene.game.input.joystick.active = false;
    this.scene.world?.player.setIntent(0, 0);
    this.scene.hud.setMenuEnabled(false);
  }

  resumeAfterPause(): void {
    this.scene.game.input.clearPending();
    this.scene.hud.setMenuEnabled(true);
    if (this.controlsWanted) this.setControls(true, this.controlsAction, this.controlsRun, { ...this.controlsOpts, keepMode: true });
  }
}
