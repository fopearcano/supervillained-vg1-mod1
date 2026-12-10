import { ColorMatrixFilter } from 'pixi.js';
import { applyEffects } from '../../systems/campaign/rules';
import type { Effects } from '../../systems/campaign/model';
import type { Point } from '../../entities/actor';
import { gridToScreen } from '../../core/math/projection';
import { isLandscape } from '../../core/app/display';
import { C } from '../../ui/widgets/retro';
import type { VisorStyle } from '../../systems/story/visorSlit';
import type { StoryScene } from './storyScene';

/** A popup's widest line sideways (px; upright 150): about 27 letters. */
const SAY_SIDEWAYS_W = 220;

/** How high the cast's heads are over their feet (px): a world popup's default. */
export const SAY_TOP = 32;

/**
 * The scene's effects and feedback for scripts: campaign effects handed to the notices, popups,
 * the screen flash, the visor, the fog, the bleach and the camera shake (StoryScene delegates to
 * it). The screen effects are kept by the scene's screen overlay, the bleach on the world's layers.
 */
export class StoryEffects {
  private readonly bleachFilter = new ColorMatrixFilter();

  constructor(private readonly scene: StoryScene) {}

  /**
   * Applies campaign effects to this attempt and shows what changed. They are saved with the
   * campaign when the scene is finished (core/flow/storyFlow.ts), never half way through.
   */
  apply(fx: Effects): void {
    const changes = applyEffects(this.scene.state, fx);
    changes.forEach((c, k) => this.scene.notice(c.label, c.positive ? C.green : C.red, k * 0.25));
  }

  /**
   * A text popup above a world position (grid). `top`: how far above the ground point the
   * speaker's head is (px); the cast's is 32. Sideways (a view wider than tall) it is wider, so it
   * takes fewer lines of the short view (SAY_SIDEWAYS_W).
   */
  say(text: string, at: Point, color: string, top = SAY_TOP): void {
    const s = gridToScreen(at.x, at.y);
    const widest = isLandscape(this.scene.w, this.scene.h) ? SAY_SIDEWAYS_W : 150;
    this.scene.popups.text(text, s.x, s.y - Math.max(40, top + 8), { color, glow: 'self', glowAlpha: 0.3, align: 'center', maxWidth: Math.min(widest, this.scene.w - 24) }, 1.2, -16, true, s.y);
  }

  flash(color: number, alpha: number): void {
    this.scene.screenOverlay.flash(color, alpha);
  }

  /**
   * 1.1's bucket, 2.1's great helm slipping over his eyes (0 = up, STORY.VISOR.MAX = down to a
   * slit round him). `visorStyle`: what the bands look like (entities/headGear.ts sets it). Kept
   * by the screen overlay, which draws them.
   */
  get visor(): number {
    return this.scene.screenOverlay.visor;
  }
  set visor(v: number) {
    this.scene.screenOverlay.visor = v;
  }
  get visorStyle(): VisorStyle {
    return this.scene.screenOverlay.visorStyle;
  }
  set visorStyle(v: VisorStyle) {
    this.scene.screenOverlay.visorStyle = v;
  }
  /** 7.4: smoke (0 = clear, 1 = only a small circle around Zampanò is visible). */
  get fog(): number {
    return this.scene.screenOverlay.fog;
  }
  set fog(v: number) {
    this.scene.screenOverlay.fog = v;
  }
  /**
   * 6.4: the desert bleaching the drawing (0 = normal colour, 1 = grey; negative = more saturated,
   * 7.1's city). The fx layer keeps its colour.
   */
  set bleach(v: number) {
    if (!this.scene.world) return;
    if (Math.abs(v) <= 0.001) {
      for (const l of [this.scene.world.mapRenderer.root, this.scene.world.decalLayer, this.scene.world.standLayer, this.scene.world.objectLayer]) l.filters = [];
      return;
    }
    this.bleachFilter.reset();
    this.bleachFilter.saturate(-Math.max(-1, Math.min(1, v)), false);
    // In the curved world the ground is pulled into view from above the screen: inside the
    // curve's filter the bleach must keep that strip (PIXI clips a filter to the screen).
    this.bleachFilter.clipToViewport = !this.scene.world.curve.wanted;
    for (const l of [this.scene.world.mapRenderer.root, this.scene.world.decalLayer, this.scene.world.standLayer, this.scene.world.objectLayer]) if (l.filters?.[0] !== this.bleachFilter) l.filters = [this.bleachFilter];
  }

  shake(amount: number): void {
    this.scene.world?.camera.shake(amount);
  }

  /**
   * The scene is torn down, its stage first (StoryScene.exit): the bleach filter goes too (PIXI
   * leaves a container's filters alone when it is destroyed). Every stage of the scene shares it.
   */
  destroy(): void {
    this.bleachFilter.destroy();
  }
}
