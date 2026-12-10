import type { BlurFilter } from 'pixi.js';

/**
 * Destroys a BlurFilter and its two passes. PIXI 8's BlurFilter draws through a horizontal and a
 * vertical BlurFilterPass, each a filter of its own, and its destroy() frees only itself.
 */
export function destroyBlur(blur: BlurFilter): void {
  blur.blurXFilter.destroy();
  blur.blurYFilter.destroy();
  blur.destroy();
}
