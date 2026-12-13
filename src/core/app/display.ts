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
 *
 * Two floors keep the view to the sizes the layouts are made for: upright it is never narrower
 * than DISPLAY.MIN_WIDTH where the usable area is at least that wide in device px, and sideways
 * never shorter than DISPLAY.SIDEWAYS_MIN_HEIGHT where the screen's short side is. Where no integer
 * scale lands the width between the floor and DISPLAY.MAX_WIDTH (upright, a usable width of
 * 271-383 or 542-575 device px), the view is one scale smaller and MAX_WIDTH wide, the rest in
 * black bars. A smaller window still gets a smaller view: nothing is made to fit there.
 */
export function computeViewport(cssW: number, cssH: number, dpr: number, landscape = false): Viewport {
  const devW = Math.max(1, Math.floor(cssW * dpr));
  const devH = Math.max(1, Math.floor(cssH * dpr));
  if (landscape && devW > devH) {
    // The portrait rules on the turned screen: its width is the sideways view's height.
    const t = portraitView(devH, devW, DISPLAY.SIDEWAYS_MIN_HEIGHT);
    const cssWidth = (t.height * t.scale) / dpr;
    const cssHeight = (t.width * t.scale) / dpr;
    return {
      width: t.height,
      height: t.width,
      scale: t.scale,
      cssWidth,
      cssHeight,
      cssLeft: Math.floor((cssW - cssWidth) / 2),
      cssTop: Math.floor((cssH - cssHeight) / 2),
    };
  }
  const v = portraitView(devW, devH, DISPLAY.MIN_WIDTH);
  const cssWidth = (v.width * v.scale) / dpr;
  const cssHeight = (v.height * v.scale) / dpr;
  return {
    ...v,
    cssWidth,
    cssHeight,
    cssLeft: Math.floor((cssW - cssWidth) / 2),
    cssTop: Math.floor((cssH - cssHeight) / 2),
  };
}

/**
 * The portrait view of a devW x devH device-px area: its logical size and integer scale, never
 * narrower than `minWidth` where the area is that wide.
 */
function portraitView(devW: number, devH: number, minWidth: number): { width: number; height: number; scale: number } {
  // Usable device area, constrained to the allowed aspect range.
  let areaW = devW;
  let areaH = devH;
  if (areaW / areaH > DISPLAY.MAX_ASPECT) areaW = Math.floor(areaH * DISPLAY.MAX_ASPECT);
  if (areaW / areaH < DISPLAY.MIN_ASPECT) areaH = Math.floor(areaW / DISPLAY.MIN_ASPECT);

  let scale = Math.max(1, Math.round(areaW / DISPLAY.TARGET_WIDTH));
  while (scale > 1 && Math.floor(areaW / scale) < minWidth) scale--;
  while (Math.floor(areaW / scale) > DISPLAY.MAX_WIDTH) scale++;
  // No integer scale lands the width in [minWidth, MAX_WIDTH] (upright: a usable width of 271-383
  // or 542-575 device px): one scale less, the view MAX_WIDTH wide, the rest pillarboxed.
  if (scale > 1 && Math.floor(areaW / scale) < minWidth) {
    scale--;
    areaW = DISPLAY.MAX_WIDTH * scale;
    if (areaW / areaH < DISPLAY.MIN_ASPECT) areaH = Math.floor(areaW / DISPLAY.MIN_ASPECT);
  }
  return { width: Math.floor(areaW / scale), height: Math.floor(areaH / scale), scale };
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
