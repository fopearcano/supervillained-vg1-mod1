import { describe, expect, it } from 'vitest';
import { DIFFICULTIES } from '../src/config';
import { DIFFICULTY_LABELS, storyOptions } from '../src/ui/screens/story/storyOptions';

describe("the story's OPTIONS rows", () => {
  it('DIFFICULTY names every level and fits an OPTIONS button (18 letters: CRUSADER after "DIFFICULTY: " did not)', () => {
    const labels = DIFFICULTIES.map((d) => DIFFICULTY_LABELS[d]);
    expect(labels).toEqual(['SQUIRE (EASY)', 'KNIGHT (MEDIUM)', 'CRUSADER (HARD)']);
    for (const l of labels) expect(l.length).toBeLessThanOrEqual(18);
  });

  it('the DIFFICULTY row reads the level in use and cycles it, above TEXT', () => {
    let d: (typeof DIFFICULTIES)[number] = 'knight';
    const more = storyOptions({
      difficulty: () => d,
      cycleDifficulty: () => (d = 'crusader'),
      textSpeed: () => 'NORMAL',
      cycleTextSpeed: () => {},
      levels: () => {},
      book: () => {},
    });
    const [row, text] = more.settings!;
    const label = () => (typeof row!.label === 'function' ? row!.label() : row!.label);
    expect(label()).toBe('KNIGHT (MEDIUM)');
    row!.action();
    expect(label()).toBe('CRUSADER (HARD)');
    expect(typeof text!.label === 'function' ? text!.label() : text!.label).toBe('TEXT: NORMAL');
  });
});
