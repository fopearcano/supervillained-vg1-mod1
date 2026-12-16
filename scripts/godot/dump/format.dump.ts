/**
 * format.ts's fixtures (godot/src/ui/text/format.gd; godot/tests/unit/test_format.gd), computed in the harness's
 * Chromium with src/ui/text/format.ts. Every result is text or an integer: compared exactly.
 * - `level_label`: [level, levelLabel(level)] over the steps, values around 0.005 and the halves of Math.round, random
 *   levels in and out of 0..1, -0, NaN and the infinities.
 * - `play_time`: [seconds, formatPlayTime(seconds)] over the unit edges, fractions, negatives, large times, NaN and the
 *   infinities.
 * - `saved_at`: [ms or null, now, formatSavedAt(ms, now)]. The harness's page runs in UTC (scripts/harness.mjs,
 *   timezoneId): Godot's test sets its time-zone bias to 0 to read the same local time. Times this year and before,
 *   midnight and the year's edges, before 1970, fractional and negative ms, the Date limits (8.64e15) and past them.
 * - `fit_line`: [lines, maxWidth, advance, spacing, text, letterSpacing].
 * - `balanced_chars`: [text, maxChars, balancedChars(text, maxChars)].
 */
import { balancedChars, fitLine, formatPlayTime, formatSavedAt, levelLabel } from '../../../src/ui/text/format';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/ui/text/format.ts';

function levelLabels(): unknown[] {
  const r = inputs(11);
  const xs = [0, 0.25, 0.5, 0.7, 1, 0.004, 0.005, 0.0049999, 0.00500001, 0.01, 0.015, 0.025, 0.125, 0.335, 0.345, 0.555, 0.995, 0.999,
    1.005, 2, 10, -0.5, -1, -0, NaN, Infinity, -Infinity, 0.3 + 0.4, 0.1 + 0.2, 1 / 3, 2 / 3, 0.70000001, 123.456, 1e6, 5e-324];
  for (let k = 0; k < 200; k++) xs.push(r() * 1.2 - 0.1);
  for (let k = 0; k < 40; k++) xs.push(Math.floor(r() * 201) / 200);
  return xs.map((x) => [d(x), levelLabel(x)]);
}

function playTimes(): unknown[] {
  const r = inputs(12);
  const xs = [0, 0.4, 0.99, 1, 1.5, 9, 10, 45, 59, 59.999, 60, 61, 119, 120, 599, 600, 3599, 3599.9, 3600, 3601, 3660, 3665, 7199,
    7200, 36000, 86399, 86400, 359999, 360000, 1e7, 1e9, 1e12, 1e15, 9007199254740991, 1e18, 3.5e24, -0, -1, -0.5, -3600,
    NaN, Infinity, -Infinity];
  for (let k = 0; k < 200; k++) xs.push(r() * 20000);
  for (let k = 0; k < 40; k++) xs.push(Math.floor(r() * 3) * 3600 + Math.floor(r() * 60) * 60 + Math.floor(r() * 60));
  return xs.map((x) => [d(x), formatPlayTime(x)]);
}

function savedAt(): unknown[] {
  const r = inputs(13);
  const now = Date.UTC(2026, 0, 1, 12, 0, 0);
  const nows = [now, Date.UTC(2025, 11, 31, 23, 59, 59, 999), Date.UTC(2024, 1, 29, 8, 5), Date.UTC(1969, 6, 20, 20, 17), 0];
  const ms: (number | null)[] = [
    null, now, now - 1, now + 1, Date.UTC(2026, 0, 1), Date.UTC(2026, 0, 1) - 1, Date.UTC(2025, 10, 17, 18, 52), Date.UTC(2026, 10, 17, 18, 52),
    Date.UTC(2026, 11, 31, 23, 59, 59, 999), Date.UTC(2027, 0, 1), Date.UTC(2024, 1, 29, 23, 59), Date.UTC(2000, 1, 29), Date.UTC(1900, 1, 28),
    Date.UTC(1970, 0, 1), 0, -0, -1, 1, 0.5, -0.5, 1.9, -1.9, 999.999, -86400000, -86400001, Date.UTC(1969, 11, 31, 23, 59), Date.UTC(1600, 1, 29, 7, 7),
    Date.UTC(-1, 0, 1), Date.UTC(275760, 8, 13), 8.64e15, -8.64e15, 8.64e15 + 1, -8.64e15 - 1, 8.64e15 - 0.5, NaN, Infinity, -Infinity, 1e20,
  ];
  for (let k = 0; k < 120; k++) ms.push(Math.floor((r() * 2 - 1) * 4e12));
  for (let k = 0; k < 60; k++) ms.push(now + Math.floor((r() * 2 - 1) * 4e10));
  const out: unknown[] = [];
  for (const n of nows) for (const m of ms) out.push([m === null ? null : d(m), d(n), formatSavedAt(m, n)]);
  return out;
}

function fitLines(): unknown[] {
  const tags = [
    ['THE GREEN ZONE TEST EDITION', 'GREEN ZONE TEST EDITION', 'TEST EDITION'],
    ['A', 'AB'],
    ['ONE LINE'],
    [],
    [''],
    ['', 'X'],
    ['LONG LINE THAT WILL NOT FIT ANYWHERE AT ALL', 'STILL TOO LONG FOR IT', 'NOPE NOT THIS'],
  ];
  const out: unknown[] = [];
  for (const lines of tags) {
    for (const maxWidth of [0, 7, 8, 9, 16, 60, 96, 100, 150, 176, 190, 196, 200, 215, 216, 260, 400, NaN, Infinity, -5]) {
      for (const advance of [8, 6, 16, 0]) {
        for (const spacing of [0, 1, 2, 3, -1, 0.5, NaN]) {
          const f = fitLine(lines, maxWidth, advance, spacing);
          out.push([lines, d(maxWidth), d(advance), d(spacing), f.text, d(f.letterSpacing)]);
        }
      }
    }
  }
  return out;
}

function balanced(): unknown[] {
  const texts = [
    'READ IT ALOUD AND SEND IT',
    'A B C D E F G H I J K L M N O P',
    'SUPERCALIFRAGILISTIC IS A WORD',
    'ONE\nTWO THREE FOUR\nFIVE',
    '',
    ' ',
    '   LEADING  AND   DOUBLE  SPACES  ',
    'TAB\tSEPARATED WORDS\tHERE',
    'NO-BREAK SPACE INSIDE',
    'A',
    'THE BISHOP OF SOISSONS AND HIS SHIP, THE PILGRIM, AT THE TOWER',
    '\n\n',
    'WORD\n\nWORD',
  ];
  const out: unknown[] = [];
  for (const text of texts) {
    for (const maxChars of [0, 1, 2, 3, 5, 8, 10, 12, 13, 14, 16, 20, 24, 30, 40, 100, 7.5, -1, NaN]) {
      out.push([text, d(maxChars), d(balancedChars(text, maxChars))]);
    }
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('format', 'level_label', SRC, levelLabels()),
    fixture('format', 'play_time', SRC, playTimes()),
    fixture('format', 'saved_at', SRC, savedAt()),
    fixture('format', 'fit_line', SRC, fitLines()),
    fixture('format', 'balanced_chars', SRC, balanced()),
  ];
}
