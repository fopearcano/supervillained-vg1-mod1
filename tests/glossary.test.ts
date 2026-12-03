import { describe, expect, it } from 'vitest';
import { GLOSSARY } from '../src/config';
import { computeViewport } from '../src/core/app/display';
import {
  GLOSSARY_PAGES,
  balancedWrap,
  ringPoints,
  RING_CLEAR,
  ringBelow,
  GLOSSARY_SECTIONS,
  cardHeight,
  cardHeightSideways,
  fitCard,
  fitCardSideways,
  GLYPH,
  layoutPage,
  layoutPageSideways,
  sidewaysColumns,
  ringExponent,
  sectionStart,
  tallestPage,
  wrapText,
} from '../src/ui/screens/glossaryEntries';

/** The card's text widths: the usual phone (216 wide), and the narrowest screens (192, 182). */
const INNERS = [180, 166, 156];

describe('glossary pages', () => {
  it('opens on "supervillain", then the crusade, then the 37 entries about bullying', () => {
    expect(GLOSSARY_PAGES[0]!.entry.id).toBe('supervillain');
    expect(GLOSSARY_SECTIONS[1]!.entries.map((e) => e.id)).toEqual(['crusader', 'knight', 'journey']);
    const bullying = GLOSSARY_SECTIONS.filter((s) => s.title.startsWith('BULLYING'));
    expect(bullying.map((s) => s.entries.length)).toEqual([10, 4, 6, 5, 12]);
    expect(GLOSSARY_PAGES).toHaveLength(41);
    expect(new Set(GLOSSARY_PAGES.map((p) => p.entry.id)).size).toBe(41);
  });

  it('every page circles exactly one sense; the crusade words circle the values they carry', () => {
    for (const { entry } of GLOSSARY_PAGES) expect(entry.senses.filter((s) => s.ring)).toHaveLength(1);
    for (const e of GLOSSARY_SECTIONS[1]!.entries) expect(e.senses.find((s) => s.ring)!.label).toBe('VALUES,');
  });

  it('every page names its source but the game\'s own word', () => {
    for (const { entry, section } of GLOSSARY_PAGES) {
      if (entry.id === 'supervillain') continue;
      expect(section.source, entry.id).toMatch(/BARBERO|PELLAI/);
    }
  });

  it('uses only characters the pixel font has, in upper case', () => {
    const allowed = /^[\x20-\x7e\nˈːə]*$/;
    for (const { entry, section } of GLOSSARY_PAGES) {
      // The pronunciation (/.../) is the one lower-case line.
      const sub = entry.sub && !entry.sub.startsWith('/') ? entry.sub : '';
      const all = [section.title, section.source ?? '', entry.head, sub, entry.note ?? '', ...entry.senses.flatMap((s) => [s.label, s.text])];
      for (const t of all) {
        expect(t, entry.id).toMatch(allowed);
        expect(t, entry.id).toBe(t.toUpperCase());
      }
      expect(entry.sub ?? '', entry.id).toMatch(allowed);
    }
  });

  it('every line stays inside the card, and the ring inside its margins', () => {
    for (const inner of INNERS) {
      GLOSSARY_PAGES.forEach((p, k) => {
        for (const item of layoutPage(k, inner).items) {
          if (item.kind === 'text') {
            expect(item.x, p.entry.id).toBeGreaterThanOrEqual(0);
            expect(item.x + item.w, `${p.entry.id} at ${inner}`).toBeLessThanOrEqual(inner);
          } else if (item.kind === 'ring') {
            // The hand-drawn wobble grows the ring by up to 8.5% (scenes/glossaryScene.ts).
            expect(item.cx - item.rx * 1.085, p.entry.id).toBeGreaterThanOrEqual(-10);
            expect(item.cx + item.rx * 1.085, p.entry.id).toBeLessThanOrEqual(inner + 10);
          }
        }
      });
    }
  });

  it('the card, sized for the tallest page, fits a phone in its normal layout', () => {
    for (const inner of INNERS) expect(cardHeight(tallestPage(inner), false)).toBeLessThanOrEqual(400 - 16);
    // A phone (about 216 x 470) and a 400-px view.
    for (const h of [400, 470]) expect(fitCard(216, h)).toMatchObject({ compact: false, clipped: false, inner: 180 });
  });

  it('a short desktop window gets the compact card, whole, with its buttons on the screen', () => {
    // Browser windows (CSS px, dpr 1): the view is at most 0.62 as wide as it is tall.
    const windows = [[1920, 940], [1366, 650], [1280, 720], [1440, 800], [1536, 730], [1280, 600], [1024, 600]] as const;
    for (const [cw, ch] of windows) {
      const v = computeViewport(cw, ch, 1);
      const fit = fitCard(v.width, v.height);
      expect(fit.cardH, `${cw}x${ch} -> ${v.width}x${v.height}`).toBeLessThanOrEqual(v.height - 8);
      expect(fit.cw).toBeLessThanOrEqual(v.width - 8);
      if (v.height >= 300) expect(fit.clipped, `${cw}x${ch} -> ${v.width}x${v.height}`).toBe(false);
    }
  });

  it('a tiny view cuts the text, never the buttons', () => {
    const fit = fitCard(186, 220);
    expect(fit.clipped).toBe(true);
    expect(fit.cardH).toBeLessThanOrEqual(220 - 8);
  });

  it('compact pages lay out inside the card too', () => {
    for (const inner of [...INNERS, 166])
      GLOSSARY_PAGES.forEach((p, k) => {
        for (const item of layoutPage(k, inner, true).items) if (item.kind === 'text') expect(item.x + item.w, p.entry.id).toBeLessThanOrEqual(inner);
      });
  });

  it('keeps the first page as it was: the verb in a plain ellipse', () => {
    const ring = layoutPage(0, 180).items.find((i) => i.kind === 'ring');
    expect(ring && ring.kind === 'ring' && ring.n).toBe(2);
  });

  it('a block of lines gets a squarer ring that still holds its line ends', () => {
    const lines = wrapText('IT WORKS WHEN MANY SHARE IT: IF THE GROUP STEPS IN, THE BULLY IS LEFT ALONE.', 20);
    const w = Math.max(...lines.map((l) => l.length)) * GLYPH;
    const h = lines.length * GLYPH + (lines.length - 1) * 3;
    expect(ringExponent(lines, w / 2 + GLOSSARY.RING_PAD_X, h / 2 + GLOSSARY.RING_PAD_Y)).toBeGreaterThan(2);
  });
});

/** Phones and tablets held sideways (logical px, computeViewport with LANDSCAPE). */
const SIDEWAYS_VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
  [337, 209],
  [320, 198],
] as const;

describe('glossary held sideways', () => {
  it('two columns: the word on the left, the circled sense, the note and the source on the right', () => {
    for (const [w, h] of SIDEWAYS_VIEWS) {
      const fit = fitCardSideways(w, h);
      const { leftW, rightX, rightW } = sidewaysColumns(fit.inner);
      expect(rightX + rightW).toBe(fit.inner);
      GLOSSARY_PAGES.forEach((p, k) => {
        const page = layoutPageSideways(k, fit.inner, fit.compact, fit.heading);
        for (const item of page.items) {
          const where = `${p.entry.id} at ${w}x${h}`;
          if (item.kind === 'text' && item.style === 'heading') {
            // GLOSSARY across the card's top, over both columns.
            expect(item.x, where).toBeGreaterThanOrEqual(0);
            expect(item.x + item.w, where).toBeLessThanOrEqual(fit.inner);
            expect(item.y + item.h, where).toBeLessThanOrEqual(page.columnsTop!);
          } else if (item.kind === 'text') {
            expect(item.y, where).toBeGreaterThanOrEqual(page.columnsTop ?? 0);
            // Every text inside one column.
            const left = item.x < rightX;
            expect(item.x, where).toBeGreaterThanOrEqual(left ? 0 : rightX);
            expect(item.x + item.w, where).toBeLessThanOrEqual(left ? leftW : fit.inner);
            if (item.style === 'ringed' || item.style === 'small') expect(left, where).toBe(false);
            if (item.style === 'head' || item.style === 'section') expect(left, where).toBe(true);
            expect(item.y + item.h, where).toBeLessThanOrEqual(page.height);
          } else if (item.kind === 'rule') {
            expect(item.x + item.w, where).toBeLessThanOrEqual(leftW);
          } else {
            // The ring, wobble and all, in the right column's margins and above the buttons (as
            // drawn: its line, its stroke and shadow, inside the page's height).
            expect(item.cx - item.rx * 1.085, where).toBeGreaterThanOrEqual(rightX - 10);
            expect(item.cx + item.rx * 1.085, where).toBeLessThanOrEqual(fit.inner + 10);
            expect(Math.max(...ringPoints(item).map(([, y]) => y)) + 1.5, where).toBeLessThanOrEqual(page.height);
            // The text under it (the note) keeps RING_CLEAR under its line.
            const next = page.items[page.items.indexOf(item) + 1];
            if (next?.kind === 'text') expect(next.y, where).toBeGreaterThanOrEqual(Math.max(...ringPoints(item).map(([, y]) => y)) + RING_CLEAR);
          }
        }
      });
    }
  });

  it('fits phones in its normal spacing and tablets compact, never cut, buttons on the screen', () => {
    for (const [w, h] of SIDEWAYS_VIEWS) {
      const fit = fitCardSideways(w, h);
      const where = `${w}x${h}`;
      expect(fit.clipped, where).toBe(false);
      expect(fit.cardH, where).toBeLessThanOrEqual(h - 8);
      expect(fit.cw, where).toBeLessThanOrEqual(w - 8);
      expect(fit.cardH).toBe(cardHeightSideways(fit.textH, fit.compact));
    }
    for (const [w, h] of SIDEWAYS_VIEWS.slice(0, 4)) expect(fitCardSideways(w, h).compact, `${w}x${h}`).toBe(false);
  });

  it('the hand-drawn ring, as drawn, clears every circled glyph and its label, and keeps off the card frame', () => {
    /** Ray casting over the ring's first loop (its overshoot left out). */
    const inside = (pts: Array<[number, number]>, x: number, y: number): boolean => {
      let n = false;
      const loop = pts.slice(0, 65);
      for (let i = 0, j = loop.length - 1; i < loop.length; j = i++) {
        const [xi, yi] = loop[i]!;
        const [xj, yj] = loop[j]!;
        if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) n = !n;
      }
      return n;
    };
    for (const [w, h] of SIDEWAYS_VIEWS) {
      const fit = fitCardSideways(w, h);
      GLOSSARY_PAGES.forEach((p, k) => {
        const page = layoutPageSideways(k, fit.inner, fit.compact, fit.heading);
        page.items.forEach((ring, at) => {
          if (ring.kind !== 'ring') return;
          const where = `${p.entry.id} at ${w}x${h}`;
          const text = page.items[at - 1]!;
          expect(text.kind === 'text' && text.style, where).toBe('ringed');
          if (text.kind !== 'text') return;
          const pts = ringPoints(ring);
          text.lines.forEach((line, n) => {
            const x0 = text.x + Math.round((text.w - line.length * GLYPH) / 2);
            const y0 = text.y + n * (GLYPH + text.gap);
            for (const [x, y] of [
              [x0 - 1, y0 - 1],
              [x0 + line.length * GLYPH, y0 - 1],
              [x0 - 1, y0 + GLYPH],
              [x0 + line.length * GLYPH, y0 + GLYPH],
            ] as const)
              expect(inside(pts, x, y), `${where}: "${line}"`).toBe(true);
          });
          // Inside the card's inner frame (3 px in from its edge), its stroke included.
          expect(Math.max(...pts.map(([x]) => x)) + 1.5, where).toBeLessThanOrEqual(fit.inner + fit.pad - 3);
          // Under the sense's label (KEY IDEA, VALUES.) by RING_CLEAR, its tails included: every
          // stretch of its line that reaches over the label (and RING_CLEAR either side of it).
          const label = page.items[at - 2]!;
          expect(label.kind === 'text' && label.style.startsWith('label'), where).toBe(true);
          if (label.kind !== 'text') return;
          let over = 0;
          for (let k = 1; k < pts.length; k++) {
            const [ax, ay] = pts[k - 1]!;
            const [bx, by] = pts[k]!;
            if (Math.max(ax, bx) < label.x - RING_CLEAR || Math.min(ax, bx) > label.x + label.w + RING_CLEAR) continue;
            over++;
            expect(Math.min(ay, by), `${where}: under "${label.lines[0]}"`).toBeGreaterThanOrEqual(label.y + label.h + RING_CLEAR);
          }
          expect(over, where).toBeGreaterThan(0);
        });
      });
    }
  });

  it('the GLOSSARY heading over the columns where the view has room, and section titles in even lines', () => {
    for (const [w, h] of [
      [480, 216],
      [523, 235],
      [341, 211],
    ] as const) {
      const fit = fitCardSideways(w, h);
      expect(fit.heading, `${w}x${h}`).toBe(true);
      expect(layoutPageSideways(0, fit.inner, fit.compact, true).items[0]).toMatchObject({ kind: 'text', style: 'heading', lines: ['GLOSSARY'] });
    }
    // The tablet's left column (17 characters): "BULLYING: WHAT TO" over "DO" no more.
    expect(wrapText('BULLYING: WHAT TO DO', 17)).toEqual(['BULLYING: WHAT TO', 'DO']);
    expect(balancedWrap('BULLYING: WHAT TO DO', 17)).toEqual(['BULLYING:', 'WHAT TO DO']);
    expect(balancedWrap('THE CRUSADE', 17)).toEqual(['THE CRUSADE']);
  });

  it('is about twice as wide as the upright card, and much shorter', () => {
    const upright = fitCard(216, 470);
    const sideways = fitCardSideways(480, 216);
    expect(sideways.cw).toBeGreaterThanOrEqual(upright.cw * 2);
    expect(sideways.cardH).toBeLessThan(upright.cardH * 0.6);
  });

  it('the views held sideways come from computeViewport with LANDSCAPE', () => {
    // A 412 x 915 phone (dpr 2.625) turned: the logical view the tests above use.
    const v = computeViewport(915, 412, 2.625, true);
    expect(v.width).toBeGreaterThan(v.height);
    const fit = fitCardSideways(v.width, v.height);
    expect(fit.clipped).toBe(false);
    expect(fit.cardH).toBeLessThanOrEqual(v.height - 8);
  });
});

describe('the ring under a label (ringBelow)', () => {
  const ring = { cx: 100, cy: 50, rx: 60, ry: 20, n: 4 };
  const top = Math.min(...ringPoints(ring).map(([, y]) => y));

  it('goes down as far as its highest point over the label must, to keep RING_CLEAR under it', () => {
    // A label whose lower edge is at the ring's top: down by RING_CLEAR (whole px).
    expect(ringBelow(ring, 40, 100, top)).toBe(Math.ceil(RING_CLEAR));
    // Already far enough under it: it stays.
    expect(ringBelow(ring, 40, 100, top - 10)).toBe(0);
    // Over the ring's top by 3 px: 3 more.
    expect(ringBelow(ring, 40, 100, top + 3)).toBe(Math.ceil(3 + RING_CLEAR));
  });

  it('counts only what reaches over the label: far to the side of the ring, nothing', () => {
    expect(ringBelow(ring, 400, 450, top + 5)).toBe(0);
    // The start's tail and the end's overshoot (top left) count: they are the highest points.
    const pts = ringPoints(ring);
    const loopTop = Math.min(...pts.slice(0, 65).map(([, y]) => y));
    expect(top).toBeLessThan(loopTop);
    const [tx] = pts.find(([, y]) => y === top)!;
    expect(tx).toBeLessThan(ring.cx);
    expect(ringBelow(ring, tx - 4, tx + 4, top)).toBe(Math.ceil(RING_CLEAR));
  });
});

describe('turning pages', () => {
  it('up and down jump between sections, going round', () => {
    const starts = GLOSSARY_SECTIONS.map((s) => GLOSSARY_PAGES.findIndex((p) => p.section === s));
    expect(sectionStart(0, 1)).toBe(starts[1]);
    expect(sectionStart(starts[1]! + 2, 1)).toBe(starts[2]);
    expect(sectionStart(0, -1)).toBe(starts.at(-1));
    expect(sectionStart(GLOSSARY_PAGES.length - 1, 1)).toBe(0);
  });
});

describe('wrapText', () => {
  it('wraps on spaces, keeps line breaks, cuts words longer than a line', () => {
    expect(wrapText('A BB CCC DDDD', 6)).toEqual(['A BB', 'CCC', 'DDDD']);
    expect(wrapText('ONE\nTWO THREE', 20)).toEqual(['ONE', 'TWO THREE']);
    expect(wrapText('ABCDEFGHIJ', 4)).toEqual(['ABCD', 'EFGH', 'IJ']);
  });
});
