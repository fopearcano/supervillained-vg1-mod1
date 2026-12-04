import { describe, expect, it, vi } from 'vitest';

vi.mock('pixi.js', () => ({ Container: class {} }));
vi.mock('../src/ui/widgets/menuButton', () => ({ MenuButton: class {} }));
const { rowsPerColumn } = await import('../src/ui/widgets/menu');
const { optionsPlace } = await import('../src/ui/screens/optionsLayout');

describe('a menu on a short screen (a phone held sideways) goes in columns', () => {
  it('keeps one column while the rows fit, even closed up', () => {
    // OPTIONS on the shortest portrait phone: 12 rows of 18 px (the full game's, since DIFFICULTY) fit in 330 px.
    expect(rowsPerColumn(12, 18, 330)).toBe(12);
    // 12 x 18 + 11 x 2 = 238: just fits.
    expect(rowsPerColumn(12, 18, 238)).toBe(12);
    expect(rowsPerColumn(12, 18, 237)).toBe(6);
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

describe('OPTIONS in a short view', () => {
  // The full game's OPTIONS: 12 buttons, 160 x 18, gaps of 6 closing to 2, then columns 8 apart.
  const n = 12;
  const per = (room: number): number => rowsPerColumn(n, 18, room);
  const width = (room: number): number => Math.ceil(n / per(room)) * 160 + (Math.ceil(n / per(room)) - 1) * 8;
  const height = (room: number): number => {
    const k = per(room);
    const gap = room >= k * 18 + (k - 1) * 6 ? 6 : Math.max(2, Math.min(6, Math.floor((room - k * 18) / (k - 1))));
    return k * 18 + (k - 1) * gap;
  };

  it('a tall upright view: the heading, then one column a third of the way down (as before)', () => {
    const p = optionsPlace(216, 465, width, height);
    expect(p.headingY).not.toBeNull();
    expect(p.room).toBe(465 - 40);
    expect(width(p.room)).toBe(160);
  });

  it('an upright view 258 to 277 px tall: the heading makes way, one column that fits across', () => {
    for (const h of [258, 265, 277]) {
      const p = optionsPlace(164, h, width, height);
      expect(p.headingY).toBeNull();
      expect(p.top).toBe(8);
      expect(width(p.room)).toBeLessThanOrEqual(164);
      expect(p.top + height(p.room)).toBeLessThanOrEqual(h - 8);
    }
  });

  it('sideways (wide enough for the columns): the heading stays and the rows go in columns', () => {
    const p = optionsPlace(470, 212, width, height);
    expect(p.headingY).not.toBeNull();
    expect(width(p.room)).toBe(328);
  });
});
