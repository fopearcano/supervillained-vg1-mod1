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
