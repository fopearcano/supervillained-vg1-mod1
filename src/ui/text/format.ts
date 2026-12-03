/** How numbers and times read on screen (pure). */
/** How a level reads in the menus: OFF, 25%, 50%, 70%, 100%. Pure (tested). */
export function levelLabel(level: number): string {
  return level < 0.005 ? 'OFF' : `${Math.round(level * 100)}%`;
}

/** "1H 05M", "12M", "45S". */
export function formatPlayTime(seconds: number): string {
  const s = Math.max(0, Math.floor(seconds));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  if (h > 0) return `${h}H ${String(m).padStart(2, '0')}M`;
  if (m > 0) return `${m}M`;
  return `${s}S`;
}

const MONTHS = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

/** "17 NOV 18:52" this year, "17 NOV 2025" before (local time), or "NEVER". Fits the card. */
export function formatSavedAt(ms: number | null, now = Date.now()): string {
  if (ms === null) return 'NEVER';
  const d = new Date(ms);
  const day = `${d.getDate()} ${MONTHS[d.getMonth()]}`;
  if (d.getFullYear() !== new Date(now).getFullYear()) return `${day} ${d.getFullYear()}`;
  return `${day} ${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
}

/**
 * A line that must fit one row (the test edition's tag under the title): the first of `lines`
 * (longest first) that fits `maxWidth` px in a monospace font `advance` px wide, with `spacing`
 * px between its letters or else none; when none fits, the last one without spacing. Pure (tested).
 */
export function fitLine(lines: readonly string[], maxWidth: number, advance: number, spacing: number): { text: string; letterSpacing: number } {
  const width = (text: string, gap: number) => text.length * (advance + gap) - (text.length > 0 ? gap : 0);
  for (const text of lines) {
    for (const gap of spacing > 0 ? [spacing, 0] : [0]) if (width(text, gap) <= maxWidth) return { text, letterSpacing: gap };
  }
  return { text: lines[lines.length - 1] ?? '', letterSpacing: 0 };
}

/**
 * The narrowest line, in characters, that word-wraps `text` (greedy, as PixelText: single spaces,
 * '\n' kept, words never cut) into no more lines than `maxChars` does: wrapped there, its lines
 * come out even ("READ IT ALOUD" over "AND SEND IT", not "IT" alone under the rest). Pure (tested).
 */
export function balancedChars(text: string, maxChars: number): number {
  const count = (max: number): number =>
    text.split('\n').reduce((n, para) => {
      let lines = 1;
      let len = 0;
      for (const word of para.split(' ').filter((w) => w.length > 0)) {
        if (len > 0 && len + 1 + word.length > max) {
          lines++;
          len = word.length;
        } else len += (len > 0 ? 1 : 0) + word.length;
      }
      return n + lines;
    }, 0);
  const target = count(maxChars);
  const longest = Math.max(0, ...text.split(/\s+/).map((w) => w.length));
  for (let c = Math.max(1, longest); c < maxChars; c++) if (count(c) <= target) return c;
  return maxChars;
}
