import { DISPLAY } from '../../config';

export interface Viewport {
  /** Logical (game) resolution. */
  width: number;
  height: number;
  /** Integer upscale from logical px to device px. */
  scale: number;
  /** Canvas placement in CSS px. */
  cssLeft: number;
  cssTop: number;
  cssWidth: number;
  cssHeight: number;
}

/**
 * Picks a low logical resolution and an INTEGER device-pixel scale so nearest-neighbor
 * upscaling is exact (pixel-perfect). Wide windows are pillarboxed to a portrait aspect, unless
 * `landscape` (OPTIONS > LANDSCAPE on a touch screen): then a window wider than tall is laid out
 * sideways, the portrait rules turned a quarter (its short side sized like a portrait width, the
 * aspect within the inverse limits), so a phone turned sideways keeps its pixel size.
 */
export function computeViewport(cssW: number, cssH: number, dpr: number, landscape = false): Viewport {
  const devW = Math.max(1, Math.floor(cssW * dpr));
  const devH = Math.max(1, Math.floor(cssH * dpr));
  if (landscape && devW > devH) {
    const turned = computeViewport(cssH, cssW, dpr);
    return {
      width: turned.height,
      height: turned.width,
      scale: turned.scale,
      cssWidth: turned.cssHeight,
      cssHeight: turned.cssWidth,
      cssLeft: Math.floor((cssW - turned.cssHeight) / 2),
      cssTop: Math.floor((cssH - turned.cssWidth) / 2),
    };
  }
  // Usable device area, constrained to the allowed aspect range.
  let areaW = devW;
  let areaH = devH;
  if (areaW / areaH > DISPLAY.MAX_ASPECT) areaW = Math.floor(areaH * DISPLAY.MAX_ASPECT);
  if (areaW / areaH < DISPLAY.MIN_ASPECT) areaH = Math.floor(areaW / DISPLAY.MIN_ASPECT);

  let scale = Math.max(1, Math.round(areaW / DISPLAY.TARGET_WIDTH));
  while (scale > 1 && Math.floor(areaW / scale) < DISPLAY.MIN_WIDTH) scale--;
  while (Math.floor(areaW / scale) > DISPLAY.MAX_WIDTH) scale++;
  const width = Math.floor(areaW / scale);
  const height = Math.floor(areaH / scale);
  const cssWidth = (width * scale) / dpr;
  const cssHeight = (height * scale) / dpr;
  return {
    width,
    height,
    scale,
    cssWidth,
    cssHeight,
    cssLeft: Math.floor((cssW - cssWidth) / 2),
    cssTop: Math.floor((cssH - cssHeight) / 2),
  };
}

/** A touch screen (a phone or a tablet, which turn), not a desktop's mouse: LANDSCAPE applies only there. */
export function touchScreen(): boolean {
  return typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches;
}

/** The view is laid out sideways (wider than tall). */
export function isLandscape(w: number, h: number): boolean {
  return w > h;
}

export interface Insets {
  top: number;
  right: number;
  bottom: number;
  left: number;
}

let probe: HTMLDivElement | null = null;

/**
 * The screen's safe-area insets in CSS px (an iPhone's notch or Dynamic Island, rounded
 * corners, the home indicator; a camera cutout on Android), read from CSS `env()`; all 0 where
 * the browser has none. The game is laid out inside them, the black page fills the rest.
 */
export function safeAreaInsets(): Insets {
  if (typeof document === 'undefined') return { top: 0, right: 0, bottom: 0, left: 0 };
  if (!probe) {
    probe = document.createElement('div');
    probe.style.cssText =
      'position:fixed;left:0;top:0;width:0;height:0;visibility:hidden;pointer-events:none;' +
      'padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';
    document.body.appendChild(probe);
  }
  const cs = getComputedStyle(probe);
  const px = (v: string) => Math.max(0, parseFloat(v) || 0);
  return { top: px(cs.paddingTop), right: px(cs.paddingRight), bottom: px(cs.paddingBottom), left: px(cs.paddingLeft) };
}
