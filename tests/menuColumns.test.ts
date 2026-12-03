import { describe, expect, it, vi } from 'vitest';

vi.mock('pixi.js', () => ({ Container: class {} }));
vi.mock('../src/ui/widgets/menuButton', () => ({ MenuButton: class {} }));
const { rowsPerColumn } = await import('../src/ui/widgets/menu');

describe('a menu on a short screen (a phone held sideways) goes in columns', () => {
  it('keeps one column while the rows fit, even closed up', () => {
    // OPTIONS on the shortest portrait phone: 11 rows of 18 px fit in 330 px.
    expect(rowsPerColumn(11, 18, 330)).toBe(11);
    // 11 x 18 + 10 x 2 = 218: just fits.
    expect(rowsPerColumn(11, 18, 218)).toBe(11);
    expect(rowsPerColumn(1, 18, 5)).toBe(1);
  });

  it('takes the fewest columns that fit, shared out evenly', () => {
    // Sideways (about 200 px high, 160 for the rows): two columns of six.
    expect(rowsPerColumn(11, 18, 160)).toBe(6);
    expect(rowsPerColumn(12, 18, 120)).toBe(6);
    expect(rowsPerColumn(12, 18, 110)).toBe(4);
    // Very short: three columns.
    expect(rowsPerColumn(9, 18, 60)).toBe(3);
  });
});
