/**
 * The title art's fixtures (godot/src/core/assets/title_anim.gd, title_art.gd; godot/tests/unit/test_title_anim.gd),
 * computed in the harness's Chromium with the real src/core/assets/titleAnim.ts (WebCodecs' ImageDecoder over the
 * title's animated WebP) and titleArt.ts (the logo scaled on a 2D canvas).
 * - `frames`: for each width the title can ask (`WIDTHS`: the harness page's title, 92 = round(200 * DOG_WIDTH), which
 *   boot already decoded; the largest upright title, 124 = round(DISPLAY.MAX_WIDTH * DOG_WIDTH); the least, 24), what
 *   titleFrames(width) holds once decoded: `count`, `done`, the frame size (`frameWidth`, `frameHeight`: the crop box's
 *   shape) and every frame's `durations` (seconds, as doubles).
 * - `pixels`: images to compare by tolerance (Chromium's high-quality resampling is not reproducible bit for bit: the
 *   Godot test measures how close the port comes): the first frame at the largest upright width, 124 (the width the
 *   port stores, sync_art.py), and at 92, which the port draws from that one (`frame_<i>_<width>`), and
 *   the logo at the widths the "You've been supervillained" snap asks in the harness page (168 = round(200 * 0.84):
 *   one halving) and at 100 (two halvings), each `{ w, h, rgba }` with the RGBA bytes of getImageData in base64.
 */
import type { Texture } from 'pixi.js';
import { loadTitleArt, titleTexture } from '../../../src/core/assets/titleArt';
import { titleFrames, type TitleFrames } from '../../../src/core/assets/titleAnim';
import { d, fixture, type Fixture } from './_lib';

const ANIM = 'src/core/assets/titleAnim.ts';
const ART = 'src/core/assets/titleArt.ts';
const WIDTHS = [92, 124, 24];
const FRAME_PIXELS: [index: number, width: number][] = [
  [0, 124],
  [0, 92],
];
const LOGO_WIDTHS = [168, 100];

/** Waits (on the page's real timers: the harness stops only requestAnimationFrame) until the frames are decoded. */
async function decoded(f: TitleFrames): Promise<void> {
  const t0 = performance.now();
  while (!f.done) {
    if (performance.now() - t0 > 120_000) throw new Error('title dump: the title frames did not decode in 120 s');
    await new Promise((r) => setTimeout(r, 25));
  }
}

/** A texture made from a canvas (Texture.from(canvas)): its RGBA bytes, as getImageData gives them. */
function rgba(tex: Texture): { w: number; h: number; rgba: string } {
  const c = tex.source.resource as HTMLCanvasElement;
  const data = c.getContext('2d')!.getImageData(0, 0, c.width, c.height).data;
  let text = '';
  for (let k = 0; k < data.length; k += 0x8000) text += String.fromCharCode(...data.subarray(k, k + 0x8000));
  return { w: c.width, h: c.height, rgba: btoa(text) };
}

export async function dump(): Promise<Fixture[]> {
  const frames: unknown[] = [];
  const byWidth = new Map<number, TitleFrames>();
  for (const width of WIDTHS) {
    const f = titleFrames(width);
    await decoded(f);
    byWidth.set(width, f);
    frames.push({ width, count: f.count, done: f.done, frameWidth: d(f.width), frameHeight: d(f.height), frames: f.frames.length, durations: f.durations.map(d) });
  }
  const pixels: Record<string, unknown> = {};
  for (const [index, width] of FRAME_PIXELS) pixels[`frame_${index}_${width}`] = rgba(byWidth.get(width)!.frames[index]!);
  const art = await loadTitleArt();
  if (!art) throw new Error('title dump: the logo did not load');
  pixels.logo_natural = { w: art.logo.naturalWidth, h: art.logo.naturalHeight };
  for (const width of LOGO_WIDTHS) pixels[`logo_${width}`] = rgba(titleTexture(art.logo, width));
  return [fixture('title', 'frames', ANIM, frames), fixture('title', 'pixels', `${ANIM}, ${ART}`, pixels)];
}
