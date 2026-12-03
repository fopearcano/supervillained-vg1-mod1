import { describe, expect, it, vi } from 'vitest';

// Popups draws with Pixi; where it puts its kept texts needs no WebGL.
vi.mock('pixi.js', () => {
  class Container {
    readonly position = { x: 0, y: 0, set(x: number, y: number) { this.x = x; this.y = y; } };
    readonly scale = { set: () => {} };
    visible = true;
    alpha = 1;
    width = 0;
    height = 0;
    addChild(): void {}
    removeChild(): void {}
    destroy(): void {}
  }
  return { Container, Sprite: class extends Container {}, Texture: { EMPTY: {} } };
});
vi.mock('../src/core/render/text/pixelText', async () => {
  const { Container } = await import('pixi.js');
  class PixelText extends Container {
    readonly textWidth: number;
    readonly textHeight = 8;
    constructor(text: string) {
      super();
      this.textWidth = text.length * 8;
    }
    setOrigin(): this {
      return this;
    }
  }
  return { PixelText };
});
vi.mock('../src/core/assets', () => ({ textures: { get: () => ({}) } }));
vi.mock('../src/core/assets/manifest', () => ({ spriteName: (k: string) => k }));

import type { Rect } from '../src/core/math/depth';
import { KEPT_GAP } from '../src/core/math/keptPlace';
import { Popups } from '../src/entities/effects/popups';

const AREA: Rect = { x: 6, y: 60, w: 418, h: 140 };
/** The box of a kept text `n` letters long, as placed (bottom-centre origin). */
const placedBox = (p: Popups, n: number): Rect => {
  const t = p.children[p.children.length - 1] as unknown as { position: { x: number; y: number } };
  return { x: t.position.x - (n * 8) / 2, y: t.position.y - 8, w: n * 8, h: 8 };
};
const apart = (a: Rect, b: Rect) => a.x >= b.x + b.w + KEPT_GAP || b.x >= a.x + a.w + KEPT_GAP || a.y >= b.y + b.h + KEPT_GAP || b.y >= a.y + a.h + KEPT_GAP;

/** Two Popups as the Green Zone has them (GameFx): the band's voices, and the popups kept clear of them. */
function pair(): { voices: Popups; popups: Popups; kids: { v: unknown[]; p: unknown[] } } {
  const voices = new Popups();
  const popups = new Popups();
  const kids = { v: [] as unknown[], p: [] as unknown[] };
  // The mock Container keeps no children: record what each adds.
  (voices as unknown as { addChild: (c: unknown) => void }).addChild = (c) => void kids.v.push(c);
  (popups as unknown as { addChild: (c: unknown) => void }).addChild = (c) => void kids.p.push(c);
  Object.defineProperty(voices, 'children', { get: () => kids.v });
  Object.defineProperty(popups, 'children', { get: () => kids.p });
  for (const p of [voices, popups]) {
    p.keepIn = AREA;
    p.keepClear = [];
  }
  popups.keepClearOf = voices;
  return { voices, popups, kids };
}

describe('held sideways, the popups kept in view keep clear of the band\'s voices (Popups.keepClearOf)', () => {
  it('a POLLUTION SURGE! born where a voice is goes off it, the voice stays where it was', () => {
    const { voices, popups } = pair();
    voices.text("HE'S COMING!", 200, 120, { color: '#fff' }, 1.6, 0, true);
    popups.text('POLLUTION SURGE!', 210, 122, { color: '#f80' }, 1.2, 0, true);
    for (let k = 0; k < 10; k++) {
      voices.update(1 / 60);
      popups.update(1 / 60);
      const v = placedBox(voices, 12);
      const s = placedBox(popups, 16);
      expect(v.x + v.w / 2).toBe(200);
      expect(apart(v, s), `step ${k}: ${JSON.stringify([v, s])}`).toBe(true);
    }
  });

  it('without a voice it stays where it is; upright (no keepClear) nothing is placed', () => {
    const { voices, popups } = pair();
    popups.text('POLLUTION SURGE!', 210, 122, { color: '#f80' }, 1.2, 0, true);
    voices.update(1 / 60);
    popups.update(1 / 60);
    expect(placedBox(popups, 16)).toEqual({ x: 210 - 64, y: 114, w: 128, h: 8 });
    // Upright: the voices place nothing for the popups to keep clear of.
    const up = pair();
    up.voices.keepClear = null;
    up.popups.keepClear = null;
    up.voices.text("HE'S COMING!", 200, 120, { color: '#fff' }, 1.6, 0, true);
    up.popups.text('POLLUTION SURGE!', 210, 122, { color: '#f80' }, 1.2, 0, true);
    up.voices.update(1 / 60);
    up.popups.update(1 / 60);
    expect(placedBox(up.popups, 16).y).toBe(114);
  });
});
