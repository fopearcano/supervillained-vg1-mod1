import { describe, expect, it, vi } from 'vitest';

// The story menu draws with Pixi; how its meters read needs no WebGL.
vi.mock('pixi.js', () => {
  class Container {
    readonly position = { set: () => {} };
    addChild(): void {}
  }
  class Graphics extends Container {}
  return { Container, Graphics, Sprite: class extends Container {}, Texture: { EMPTY: {} } };
});
vi.mock('../src/core/render/text/pixelText', () => ({ PixelText: class {} }));

import { sidewaysMeters } from '../src/ui/screens/story/storyMenuScene';
import { balancedChars } from '../src/ui/text/format';
import { C } from '../src/ui/widgets/retro';

/** Greedy word wrap at `max` characters, as the pixel font does. */
function wrap(text: string, max: number): string[] {
  const out: string[] = [];
  let line = '';
  for (const word of text.split(' ')) {
    const next = line ? `${line} ${word}` : word;
    if (next.length > max && line) {
      out.push(line);
      line = word;
    } else line = next;
  }
  return [...out, line];
}

describe('balanced lines (format.ts balancedChars)', () => {
  it('a label that takes two lines comes out even, no word alone under the rest', () => {
    // The letter's send button in the tablet's column (21 characters).
    const send = 'READ IT ALOUD AND SEND IT';
    expect(wrap(send, 21)).toEqual(['READ IT ALOUD AND', 'SEND IT']);
    expect(wrap(send, balancedChars(send, 21))).toEqual(['READ IT ALOUD', 'AND SEND IT']);
    expect(wrap('< OUR DEBT TO VENICE >', balancedChars('< OUR DEBT TO VENICE >', 21))).toEqual(['< OUR DEBT', 'TO VENICE >']);
  });

  it('never more lines than at the full width, and never narrower than the longest word', () => {
    for (const text of ['READ IT ALOUD AND SEND IT', '< AVAILABLE FOR PENANCE >', 'HEAR THE ANSWER OUT', 'WRITE IT AGAIN', 'A']) {
      for (let max = 10; max <= 30; max++) {
        const c = balancedChars(text, max);
        expect(c).toBeLessThanOrEqual(max);
        expect(wrap(text, c).length, `${text} at ${max}`).toBeLessThanOrEqual(wrap(text, max).length);
        expect(c).toBeGreaterThanOrEqual(Math.min(max, Math.max(...text.split(' ').map((w) => w.length))));
      }
    }
    // One line where it fits: as wide as the text.
    expect(balancedChars('WRITE IT AGAIN', 27)).toBe('WRITE IT AGAIN'.length);
  });
});

describe('the story menu held sideways (storyMenuScene.ts sidewaysMeters)', () => {
  const rows = [
    ['SENTIMENT', 40],
    ['GRACE', 75],
    ['SUPERVILLAINED', 30],
    ['COINS', 12],
  ] as const;

  it('one meter a line where every line fits the column', () => {
    expect(sidewaysMeters(rows, 17)).toBe('SENTIMENT 40\nGRACE 75\nSUPERVILLAINED 30\nCOINS 12');
  });

  it('a name over its number (in yellow) where one would not fit: never a number alone under the wrong name', () => {
    // The tablet's column: 14 characters, "SUPERVILLAINED 30" is 17.
    const spans = sidewaysMeters(rows, 14);
    expect(Array.isArray(spans)).toBe(true);
    if (!Array.isArray(spans)) return;
    expect(spans.map((s) => s.text).join('')).toBe('SENTIMENT\n40\nGRACE\n75\nSUPERVILLAINED\n30\nCOINS\n12');
    expect(spans.filter((s) => s.color === C.yellow).map((s) => s.text)).toEqual(['40', '75', '30', '12']);
    for (const line of spans.map((s) => s.text).join('').split('\n')) expect(line.length).toBeLessThanOrEqual(14);
  });
});
