import { describe, expect, it } from 'vitest';
import { BAND_SOUNDS, BAND_SOUND, bucketBark, firstWoof } from '../src/core/audio/bandSounds';
import { renderSound, soundDuration, type Sound } from '../src/core/audio/synth';
import { STORY } from '../src/config';
import { BAND_IDS } from '../src/systems/campaign/band';
import { FUNK_PATTERN, FunkLoop, LOOP_PARTS, STEPS_PER_BEAT } from '../src/systems/story/funkLoop';
import { nextFocus } from '../src/ui/story/band/focus';

describe('the funk loop', () => {
  const loop = () => FunkLoop.fromBpm(STORY.BAND.BPM, STORY.BAND.STEPS);

  it('uses all six instruments and the radiator, the radiator on every beat', () => {
    expect(new Set(FUNK_PATTERN.map((n) => n.part))).toEqual(new Set(LOOP_PARTS));
    expect(LOOP_PARTS).toEqual(['radiator', ...BAND_IDS]);
    for (let beat = 0; beat < STORY.BAND.STEPS; beat += STEPS_PER_BEAT) expect(FUNK_PATTERN.some((n) => n.part === 'radiator' && n.step === beat)).toBe(true);
    for (const n of FUNK_PATTERN) expect(n.step).toBeLessThan(STORY.BAND.STEPS);
  });

  it('gives each part room: no instrument shares a sixteenth with another instrument', () => {
    const byStep = new Map<number, string[]>();
    for (const n of FUNK_PATTERN) if (n.part !== 'radiator') byStep.set(n.step, [...(byStep.get(n.step) ?? []), n.part]);
    for (const [step, parts] of byStep) {
      // The bucket (the kick) may meet the pot? No: they alternate. Only one instrument per sixteenth.
      expect(parts.length, `step ${step}: ${parts.join(', ')}`).toBe(1);
    }
  });

  it('hands out every note once, in time order, across loops', () => {
    const l = loop();
    const seen = [...l.due(l.length * 0.37), ...l.due(l.length), ...l.due(l.length * 2)];
    expect(seen.length).toBe(FUNK_PATTERN.length * 2);
    for (let k = 1; k < seen.length; k++) expect(seen[k]!.time).toBeGreaterThanOrEqual(seen[k - 1]!.time);
    expect(l.due(l.length * 2)).toEqual([]);
    expect(seen[0]!.time).toBe(0);
  });

  it('drops a part out and brings it back on the next beat, not before', () => {
    const l = loop();
    const beat = l.stepSeconds * STEPS_PER_BEAT;
    l.due(beat * 0.5);
    l.toggle('campaign-pot');
    expect(l.isAsked('campaign-pot')).toBe(true);
    expect(l.isOn('campaign-pot')).toBe(true);
    // The pot plays on beat 2 (step 4) normally; dropped at beat 1, it is silent there.
    const next = l.due(beat * 2.5);
    expect(l.isOn('campaign-pot')).toBe(false);
    expect(l.isAsked('campaign-pot')).toBe(false);
    expect(next.some((n) => n.part === 'campaign-pot')).toBe(false);
    expect(next.some((n) => n.part === 'radiator')).toBe(true);
    // Back in: from the next beat on.
    l.toggle('campaign-pot');
    const after = l.due(l.length);
    expect(after.some((n) => n.part === 'campaign-pot')).toBe(true);
    expect(after.filter((n) => n.part === 'campaign-pot').every((n) => n.time >= beat * 3)).toBe(true);
  });

  it('asked twice before the beat, nothing changes', () => {
    const l = loop();
    l.toggle('mail-rings');
    l.toggle('mail-rings');
    l.due(l.length);
    expect(l.isOn('mail-rings')).toBe(true);
  });

  it('every band sound is short, bounded and audible; each part has its own sound', () => {
    for (const [name, def] of Object.entries(BAND_SOUNDS)) {
      const sound: Sound = 'from' in def && !Array.isArray(def) ? def.fallback : (def as Sound);
      const data = renderSound(sound, 22050);
      let peak = 0;
      for (const v of data) {
        expect(Number.isFinite(v), name).toBe(true);
        peak = Math.max(peak, Math.abs(v));
      }
      expect(peak, name).toBeGreaterThan(0.05);
      expect(soundDuration(sound), name).toBeLessThan(0.9);
    }
    expect(new Set(Object.values(BAND_SOUND)).size).toBe(LOOP_PARTS.length);
  });

  it('the bucket keeps the first woof only, lower, hollow and bounded', () => {
    const rate = 8000;
    const two = new Float32Array(rate);
    // Two woofs: 0.1-0.25 s and 0.5-0.65 s.
    for (let k = 0; k < two.length; k++) {
      const t = k / rate;
      if ((t > 0.1 && t < 0.25) || (t > 0.5 && t < 0.65)) two[k] = Math.sin(t * 2 * Math.PI * 300) * 0.8;
    }
    const woof = firstWoof(two, rate);
    expect(woof.length / rate).toBeGreaterThan(0.15);
    expect(woof.length / rate).toBeLessThan(0.3);
    const out = bucketBark(two, rate);
    expect(out.length / rate).toBeGreaterThan(woof.length / rate);
    expect(out.length / rate).toBeLessThan(0.7);
    let peak = 0;
    for (const v of out) {
      expect(Number.isFinite(v)).toBe(true);
      peak = Math.max(peak, Math.abs(v));
    }
    expect(peak).toBeCloseTo(0.9, 3);
    expect(firstWoof(new Float32Array(100), rate).length).toBe(0);
  });
});

describe('keyboard focus on the band page', () => {
  // Two columns of three pads, then a wide row of two buttons.
  const rects = [
    { x: 0, y: 0, w: 40, h: 30 },
    { x: 50, y: 0, w: 40, h: 30 },
    { x: 0, y: 40, w: 40, h: 30 },
    { x: 50, y: 40, w: 40, h: 30 },
    { x: 0, y: 80, w: 40, h: 30 },
    { x: 50, y: 80, w: 40, h: 30 },
    { x: 0, y: 120, w: 30, h: 14 },
    { x: 60, y: 120, w: 30, h: 14 },
  ];

  it('moves by direction and stays at the edges', () => {
    expect(nextFocus(rects, 0, 'right')).toBe(1);
    expect(nextFocus(rects, 1, 'down')).toBe(3);
    expect(nextFocus(rects, 3, 'left')).toBe(2);
    expect(nextFocus(rects, 5, 'down')).toBe(7);
    expect(nextFocus(rects, 4, 'down')).toBe(6);
    expect(nextFocus(rects, 6, 'up')).toBe(4);
    expect(nextFocus(rects, 0, 'up')).toBe(0);
    expect(nextFocus(rects, 1, 'right')).toBe(1);
  });

  it('every item can be reached from the first', () => {
    const seen = new Set([0]);
    const queue = [0];
    while (queue.length) {
      const i = queue.shift()!;
      for (const d of ['up', 'down', 'left', 'right'] as const) {
        const j = nextFocus(rects, i, d);
        if (!seen.has(j)) {
          seen.add(j);
          queue.push(j);
        }
      }
    }
    expect(seen.size).toBe(rects.length);
  });
});
