import { CanvasSource, Texture } from 'pixi.js';
import { areaDownscale, type PixelWindow } from '../util/resample';

/**
 * A painting drawn smaller than it was delivered, reduced on the CPU to exactly the size it is
 * drawn at and drawn 1:1 (the GPU's nearest sampling, with no mipmaps, would pick one pixel of
 * every few and speckle it). The pure reduction is core/util/resample.ts; the flying bridge's dawn
 * sky (ui/minigames/bridgeView.ts) is its user.
 */

/** An image's RGBA pixels, row by row. */
export interface Pixels {
  data: Uint8ClampedArray;
  width: number;
  height: number;
}

/** A loaded texture's whole image read back once on a 2D canvas (willReadFrequently); null where no 2D context. */
export function readPixels(tex: Texture): Pixels | null {
  const source = tex.source;
  const image = source.resource as CanvasImageSource | null | undefined;
  if (!image || typeof document === 'undefined') return null;
  const width = source.pixelWidth;
  const height = source.pixelHeight;
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  try {
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    if (!ctx) return null;
    ctx.drawImage(image, 0, 0);
    return { data: ctx.getImageData(0, 0, width, height).data, width, height };
  } catch {
    return null;
  } finally {
    canvas.width = 0;
    canvas.height = 0;
  }
}

/**
 * areaDownscale's window (the image reduced to dw x dh, the part `win` of it) as a nearest-sampled
 * texture to draw 1:1: its own CanvasSource, not in Pixi's Cache (Texture.from would keep every
 * canvas there), so destroy(true) frees it. null where no 2D context.
 */
export function reducedTexture(p: Pixels, dw: number, dh: number, win: PixelWindow): Texture | null {
  const canvas = document.createElement('canvas');
  canvas.width = win.w;
  canvas.height = win.h;
  const ctx = canvas.getContext('2d');
  if (!ctx) return null;
  const img = ctx.createImageData(win.w, win.h);
  img.data.set(areaDownscale(p.data, p.width, p.height, dw, dh, win));
  ctx.putImageData(img, 0, 0);
  return new Texture({ source: new CanvasSource({ resource: canvas, scaleMode: 'nearest' }) });
}
