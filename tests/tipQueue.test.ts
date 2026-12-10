import { describe, expect, it } from 'vitest';
import { FX } from '../src/config';
import { TipQueue } from '../src/systems/greenZone/tipQueue';

const DT = 1 / 60;

/** Runs the queue for `seconds` (held while `held(t)`), returning the spans each tip was shown. */
function run(q: TipQueue, seconds: number, held: (t: number) => boolean = () => false, t0 = 0): Array<{ text: string; from: number; to: number }> {
  const spans: Array<{ text: string; from: number; to: number }> = [];
  let last: string | null = null;
  const n = Math.round(seconds / DT);
  for (let k = 0; k < n; k++) {
    const t = t0 + k * DT;
    const shown = q.update(DT, held(t));
    if (shown !== null && shown === last) spans[spans.length - 1]!.to = t + DT;
    else if (shown !== null) spans.push({ text: shown, from: t, to: t + DT });
    last = shown;
  }
  return spans;
}

const secs = (s: { from: number; to: number }) => +(s.to - s.from).toFixed(3);

describe('the Green Zone tips queue (one at a time, in order, never during the attack)', () => {
  it('shows one tip for its time, then nothing', () => {
    const q = new TipQueue(3, 0.25);
    q.push('POOP IN A BUSH!');
    const spans = run(q, 6);
    expect(spans.map((s) => s.text)).toEqual(['POOP IN A BUSH!']);
    expect(secs(spans[0]!)).toBeCloseTo(3, 1);
    expect(q.pending).toBe(0);
  });

  it('keeps a tip that comes while another shows for after it, a gap apart (it no longer replaces it)', () => {
    const q = new TipQueue(3, 0.25);
    q.push('POOP IN A BUSH!');
    const first = run(q, 1);
    q.push('PEE (SPACE) TO CLEAN IT!');
    const rest = run(q, 8, () => false, 1);
    const spans = [...first, ...rest];
    // The first span continues across the two runs.
    expect(spans[0]!.text).toBe('POOP IN A BUSH!');
    expect(rest[0]!.text).toBe('POOP IN A BUSH!');
    expect(rest[0]!.to).toBeCloseTo(3, 1);
    expect(rest[1]!.text).toBe('PEE (SPACE) TO CLEAN IT!');
    expect(secs(rest[1]!)).toBeCloseTo(3, 1);
    expect(rest[1]!.from - rest[0]!.to).toBeCloseTo(0.25, 1);
  });

  it('shows four tips that come together in the order they came, each for its whole time', () => {
    const q = new TipQueue(FX.TIP_TIME, FX.TIP_GAP);
    const tips = ['PEE TO CLEAN IT!', 'POOP IN A BUSH!', 'DRINK TO REFILL PEE!', 'EAT TREATS!'];
    for (const t of tips) q.push(t);
    const spans = run(q, 4 * (FX.TIP_TIME + FX.TIP_GAP) + 1);
    expect(spans.map((s) => s.text)).toEqual(tips);
    for (const s of spans) expect(secs(s)).toBeCloseTo(FX.TIP_TIME, 1);
  });

  it('holds a tip that comes during the attack until the attack (and ZONE SAVED!) is over', () => {
    const q = new TipQueue(3, 0.25);
    const held = (t: number) => t < 5;
    run(q, 1, held);
    q.push('DRINK TO REFILL PEE!');
    const spans = run(q, 9, held, 1);
    expect(spans).toHaveLength(1);
    expect(spans[0]!.from).toBeGreaterThanOrEqual(5 - 1e-9);
    expect(secs(spans[0]!)).toBeCloseTo(3, 1);
  });

  it('shows a tip the attack cut short again, whole, after it', () => {
    const q = new TipQueue(3, 0.25);
    q.push('PEE TO CLEAN IT!');
    const held = (t: number) => t >= 1 && t < 4;
    const spans = run(q, 9, held);
    expect(spans.map((s) => s.text)).toEqual(['PEE TO CLEAN IT!', 'PEE TO CLEAN IT!']);
    expect(secs(spans[0]!)).toBeCloseTo(1, 1);
    expect(spans[1]!.from).toBeCloseTo(4, 1);
    expect(secs(spans[1]!)).toBeCloseTo(3, 1);
  });

  it('shows nothing and spends nothing while held', () => {
    const q = new TipQueue(3, 0.25);
    q.push('EAT TREATS!');
    expect(run(q, 30, () => true)).toEqual([]);
    expect(q.pending).toBe(1);
  });

  // Once BACKLOG 1b.1 (DECISIONS.md, the open bugs fixed). The scene (core/flow/greenZone/greenZoneScene.ts `tip`) counts a one-time tip
  // as given when it queues it, and remembers that only for the walk: its set and the banner's
  // queue belong to the GameScene, and every walk (the title's park, PLAY, RETRY, RESTART) is a
  // new GameScene (walkFlow.ts `newGameScene`); nothing is saved. Reaching the exit stops the
  // threats, so an attack on at the exit never sends attackEnd: the banner holds its line to the
  // end of the walk.
  it('never shows a tip queued during an attack that lasts to the exit, and never spends it either', () => {
    const q = new TipQueue(FX.TIP_TIME, FX.TIP_GAP);
    const walkEnds = 20;
    // The attack from 2 s to the end of the walk; the tip comes at 5 s.
    const held = (t: number) => t >= 2;
    run(q, 5, held);
    q.push('PEE TO CLEAN IT!');
    expect(run(q, walkEnds - 5, held, 5)).toEqual([]);
    expect(q.pending).toBe(1);
    // The next walk is a new scene, with a new queue and none of its tips given yet: the tip is
    // queued again when its moment comes, and shows whole.
    const next = new TipQueue(FX.TIP_TIME, FX.TIP_GAP);
    next.push('PEE TO CLEAN IT!');
    const spans = run(next, FX.TIP_TIME + 1);
    expect(spans.map((s) => s.text)).toEqual(['PEE TO CLEAN IT!']);
    expect(secs(spans[0]!)).toBeCloseTo(FX.TIP_TIME, 1);
  });
});
