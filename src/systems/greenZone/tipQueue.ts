/** Seconds below which a countdown is over (sixtieths of a second do not add up to 3 exactly). */
const DONE = 1e-6;

/**
 * The Green Zone walk's one-time tips (PEE TO CLEAN IT!, POOP IN A BUSH!...) on the attack
 * banner's hint line (ui/hud/attackBanner.ts): one at a time, in the order they came, each for
 * `show` seconds, with `gap` seconds of empty line between two (so a new tip reads as new).
 *
 * While `held` (the banner has the line for the attack: its title, its hint, ZONE SAVED!) no tip
 * shows and none counts down; a tip the hold cut short shows again, whole, once it is over.
 * So a tip is never replaced by the next one, nor spent out of sight.
 */
export class TipQueue {
  private readonly waiting: string[] = [];
  private current: string | null = null;
  private left = 0;
  private gapLeft = 0;

  constructor(
    private readonly show: number,
    private readonly gap: number,
  ) {}

  /** Tips waiting for the line, the one on it included. */
  get pending(): number {
    return this.waiting.length + (this.current === null ? 0 : 1);
  }

  push(text: string): void {
    this.waiting.push(text);
  }

  /**
   * Takes `text` out of the queue if it is still waiting (a tip that stopped being true while an
   * attack held the line); one already on the line runs its time.
   */
  drop(text: string): void {
    const k = this.waiting.indexOf(text);
    if (k >= 0) this.waiting.splice(k, 1);
  }

  /** Advances the queue by `dt`; returns the tip to show now (null: none). */
  update(dt: number, held: boolean): string | null {
    if (held) {
      if (this.current !== null) this.left = this.show;
      return null;
    }
    if (this.current === null) {
      if (this.gapLeft > DONE) {
        this.gapLeft -= dt;
        return null;
      }
      const next = this.waiting.shift();
      if (next === undefined) return null;
      this.current = next;
      this.left = this.show;
    }
    const text = this.current;
    this.left -= dt;
    if (this.left <= DONE) {
      this.current = null;
      this.gapLeft = this.gap;
    }
    return text;
  }
}
