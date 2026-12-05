import { describe, expect, it } from 'vitest';
import { loadCampaign, saveCampaign, beginAttempt } from '../src/core/state/campaignSave';
import { STORY } from '../src/config';
import { BAND_IDS, INSTRUMENTS, bandComplete, cleanBand, finaleUnlocked, findInstrument, isBandId, mergeBand, newBand, radiatorKnock, strikeRadiator } from '../src/systems/campaign/band';
import { applyEffects, newCampaign } from '../src/systems/campaign/rules';

/** A localStorage stand-in (storage.ts reads globalThis.localStorage). */
function memoryStorage(): Map<string, string> {
  const mem = new Map<string, string>();
  (globalThis as { localStorage?: unknown }).localStorage = {
    getItem: (k: string) => (mem.has(k) ? mem.get(k)! : null),
    setItem: (k: string, v: string) => void mem.set(k, v),
    removeItem: (k: string) => void mem.delete(k),
  };
  return mem;
}

describe('the One-Dog Band', () => {
  it('has six instruments with stable ids, in the order the story meets them', () => {
    expect(BAND_IDS).toEqual(['echo-bucket', 'squeak-pulley', 'silver-trumpet', 'last-chalk', 'campaign-pot', 'mail-rings']);
    expect(INSTRUMENTS.map((i) => i.id)).toEqual([...BAND_IDS]);
    expect(INSTRUMENTS.map((i) => i.scene)).toEqual(['1.1', '3.1', '4.1', '5.5', '7.3', '7.7']);
    expect(isBandId('echo-bucket')).toBe(true);
    expect(isBandId('ECHO BUCKET')).toBe(false);
    expect(isBandId(3)).toBe(false);
  });

  it('a new campaign starts with an empty band', () => {
    expect(newCampaign().band).toEqual({ found: [], radiator: false });
  });

  it('finding twice is harmless; the found list keeps the book order', () => {
    const s = newCampaign();
    expect(findInstrument(s, 'mail-rings')).toBe(true);
    expect(findInstrument(s, 'echo-bucket')).toBe(true);
    expect(findInstrument(s, 'echo-bucket')).toBe(false);
    expect(s.band.found).toEqual(['echo-bucket', 'mail-rings']);
    expect(strikeRadiator(s)).toBe(true);
    expect(strikeRadiator(s)).toBe(false);
  });

  it('touches nothing of the story: meters, flags, book, coins, completion', () => {
    const s = newCampaign();
    applyEffects(s, { sentiment: 5, flags: { santinaBall: 'kept' }, marvel: 'THE GALLEYS' });
    const before = structuredClone(s);
    for (const id of BAND_IDS) findInstrument(s, id);
    strikeRadiator(s);
    expect({ ...s, band: before.band }).toEqual(before);
  });

  it('unlocks the funk loop with all six and the radiator, in either order', () => {
    const radiatorFirst = newCampaign();
    strikeRadiator(radiatorFirst);
    expect(finaleUnlocked(radiatorFirst.band)).toBe(false);
    for (const id of BAND_IDS.slice(0, 5)) findInstrument(radiatorFirst, id);
    expect(finaleUnlocked(radiatorFirst.band)).toBe(false);
    findInstrument(radiatorFirst, 'mail-rings');
    expect(bandComplete(radiatorFirst.band)).toBe(true);
    expect(finaleUnlocked(radiatorFirst.band)).toBe(true);

    const bandFirst = newCampaign();
    for (const id of [...BAND_IDS].reverse()) findInstrument(bandFirst, id);
    expect(bandComplete(bandFirst.band)).toBe(true);
    expect(finaleUnlocked(bandFirst.band)).toBe(false);
    strikeRadiator(bandFirst);
    expect(finaleUnlocked(bandFirst.band)).toBe(true);
  });

  it('a replay merges only the band: new instruments and the radiator, never the story', () => {
    const saved = newCampaign();
    saved.completed = ['1.0', '1.1', '2.1', '3.1', '8.2'];
    saved.flags = { santinaBall: 'kept', drawing: 'bowl' };
    saved.coins = 12;
    findInstrument(saved, 'echo-bucket');
    const replay = beginAttempt(saved);
    // The replay's own choices, meters, coins and book differ...
    applyEffects(replay, { sentiment: 30, coins: 9, flags: { santinaBall: 'given', drawing: 'ship' }, marvel: 'THE GALLEYS' });
    // ...and it found the pulley (and the bucket again) and struck the radiator.
    findInstrument(replay, 'squeak-pulley');
    findInstrument(replay, 'echo-bucket');
    strikeRadiator(replay);
    const before = structuredClone(saved);
    expect(mergeBand(saved, replay.band)).toEqual(['squeak-pulley']);
    expect(saved.band).toEqual({ found: ['echo-bucket', 'squeak-pulley'], radiator: true });
    expect({ ...saved, band: before.band }).toEqual(before);
    // Merging again adds nothing; a replay that found nothing takes nothing away.
    expect(mergeBand(saved, replay.band)).toEqual([]);
    expect(mergeBand(saved, newBand())).toEqual([]);
    expect(saved.band).toEqual({ found: ['echo-bucket', 'squeak-pulley'], radiator: true });
  });

  it('the radiator struck first, the last instrument found on a replay: the loop opens at once', () => {
    const saved = newCampaign();
    for (const id of BAND_IDS.filter((b) => b !== 'campaign-pot')) findInstrument(saved, id);
    strikeRadiator(saved);
    expect(finaleUnlocked(saved.band)).toBe(false);
    const replay = beginAttempt(saved);
    findInstrument(replay, 'campaign-pot');
    mergeBand(saved, replay.band);
    expect(finaleUnlocked(saved.band)).toBe(true);
  });

  it('cleans a damaged band: unknown ids dropped, duplicates once, a radiator only if true', () => {
    expect(cleanBand(undefined)).toEqual({ found: [], radiator: false });
    expect(cleanBand('x')).toEqual({ found: [], radiator: false });
    expect(cleanBand({ found: 'echo-bucket', radiator: 'yes' })).toEqual({ found: [], radiator: false });
    expect(cleanBand({ found: ['mail-rings', 'kazoo', 'echo-bucket', 'mail-rings', 7], radiator: true })).toEqual({ found: ['echo-bucket', 'mail-rings'], radiator: true });
  });

  it("knocks the radiator a little unevenly: a strike per rate, the gaps in turn", () => {
    expect(radiatorKnock([1, 0.9, 1.1, 1], [0.2, 0.3])).toEqual([
      { at: 0, rate: 1 },
      { at: 0.2, rate: 0.9 },
      { at: 0.5, rate: 1.1 },
      { at: 0.7, rate: 1 },
    ].map((k) => ({ ...k, at: expect.closeTo(k.at, 9) })));
    expect(radiatorKnock([1], [])).toEqual([{ at: 0, rate: 1 }]);
    // The knock as tuned: three strikes, never evenly spaced, quick enough to read as one knock.
    const k = radiatorKnock(STORY.BAND.KNOCK_RATES, STORY.BAND.KNOCK_GAPS);
    expect(k.length).toBeGreaterThanOrEqual(3);
    const gaps = k.slice(1).map((s, i) => s.at - k[i]!.at);
    expect(new Set(gaps.map((g) => g.toFixed(3))).size).toBeGreaterThan(1);
    expect(k[k.length - 1]!.at).toBeLessThan(STORY.BAND.THING_ANIM + 0.2);
  });
});

describe('the band in saves', () => {
  it('a version-3 save from before the band opens with an empty band and keeps its progress', () => {
    const mem = memoryStorage();
    const old = newCampaign() as unknown as Record<string, unknown>;
    delete old.band;
    Object.assign(old, { completed: ['1.0', '1.1', '1.2', '2.1'], coins: 7, flags: { santinaBall: 'kept' }, savedAt: 1_700_000_000_000 });
    mem.set('supervillained:story', JSON.stringify(old));
    const s = loadCampaign();
    expect(s.band).toEqual({ found: [], radiator: false });
    expect(s.completed).toEqual(['1.0', '1.1', '1.2', '2.1']);
    expect(s.coins).toBe(7);
    expect(s.flags.santinaBall).toBe('kept');
  });

  it('round-trips the band; a damaged band in storage loads clean', () => {
    const mem = memoryStorage();
    const s = newCampaign();
    findInstrument(s, 'last-chalk');
    strikeRadiator(s);
    saveCampaign(s);
    expect(loadCampaign().band).toEqual({ found: ['last-chalk'], radiator: true });
    const raw = JSON.parse(mem.get('supervillained:story')!);
    raw.band = { found: ['last-chalk', 'last-chalk', 'theremin'], radiator: 1 };
    mem.set('supervillained:story', JSON.stringify(raw));
    expect(loadCampaign().band).toEqual({ found: ['last-chalk'], radiator: false });
  });
});
