import { beforeEach, describe, expect, it } from 'vitest';
import { CHAPTERS } from '../src/content/campaign/chapters';
import { loadCampaign, saveCampaign } from '../src/core/state/campaignSave';
import { markComplete, newCampaign } from '../src/systems/campaign/rules';
import { formatPlayTime, formatSavedAt } from '../src/ui/text/format';
import { nextUnfinished, progressSummary } from '../src/systems/campaign/progression';

class MemoryStorage {
  private m = new Map<string, string>();
  getItem(k: string) {
    return this.m.has(k) ? this.m.get(k)! : null;
  }
  setItem(k: string, v: string) {
    this.m.set(k, v);
  }
  removeItem(k: string) {
    this.m.delete(k);
  }
}

const ALL = CHAPTERS.flatMap((c) => c.subLevels.map((s) => s.id));

describe('the scene after a finished one', () => {
  const after = (completed: string[], id: string) => {
    const s = newCampaign();
    for (const c of completed) markComplete(s, c);
    markComplete(s, id);
    return nextUnfinished(s, CHAPTERS, id)?.sub.id ?? null;
  };

  it('is the next scene of the story', () => {
    expect(after([], '1.0')).toBe('1.1');
    expect(after(['1.0', '1.1', '1.2', '1.3', '1.4'], '1.5')).toBe('2.1');
    expect(after(ALL.filter((id) => id !== '8.4'), '8.4')).toBeNull();
  });

  it('skips the scenes already done (a migrated save replays only its rewritten scenes)', () => {
    const kept = ['1.0', '1.1', '1.3', '2.1', '2.2', '2.3', '2.4', '3.1', '3.2', '3.3', '3.4', '4.1'];
    expect(after(kept, '1.2')).toBe('1.4');
    expect(after([...kept, '1.2'], '1.4')).toBe('1.5');
    const next = (() => {
      const s = newCampaign();
      for (const c of [...kept, '1.2', '1.4', '1.5']) markComplete(s, c);
      return nextUnfinished(s, CHAPTERS, '1.5');
    })();
    expect(next?.chapter.number).toBe(4);
    expect(next?.sub.id).toBe('4.2');
    // A finished story whose Level 1 was rewritten: after the last replayed scene, nothing is left.
    expect(after(ALL.filter((id) => id !== '1.5'), '1.5')).toBeNull();
  });

  it('does not look back: a playtest started in the middle goes on from there', () => {
    expect(after([], '5.1')).toBe('5.2');
    expect(after([], '4.3')).toBe('5.1');
  });
});

describe('COUCH: progress summary', () => {
  it('a new story: nothing done, next is the Green Zone walk', () => {
    const s = progressSummary(newCampaign(), CHAPTERS);
    expect(s.started).toBe(false);
    expect(s.done).toBe(0);
    expect(s.total).toBe(37);
    expect(s.levels).toHaveLength(8);
    expect(s.next).toEqual({ level: 1, id: '1.0', title: CHAPTERS[0]!.subLevels[0]!.title });
    expect(s.ending).toBeNull();
    expect(s.costume).toBeNull();
    expect(s.savedAt).toBeNull();
  });

  it('half way: counts per level and the next unfinished scene', () => {
    const st = newCampaign();
    for (const id of ALL.slice(0, 7)) markComplete(st, id);
    const s = progressSummary(st, CHAPTERS);
    expect(s.started).toBe(true);
    expect(s.done).toBe(7);
    expect(s.levels[0]).toEqual({ number: 1, done: CHAPTERS[0]!.subLevels.length, total: CHAPTERS[0]!.subLevels.length });
    expect(s.levels[1]!.done).toBe(7 - CHAPTERS[0]!.subLevels.length);
    expect(s.next?.id).toBe(ALL[7]);
    // Into the dream: he wears the mail (the arms come with `knight`, 2.3).
    expect(s.costume).toBe('mail');
  });

  it('finished: no next scene, the ending is named', () => {
    const st = newCampaign();
    for (const id of ALL) markComplete(st, id);
    st.flags.oath = 'enforced';
    const s = progressSummary(st, CHAPTERS);
    expect(s.next).toBeNull();
    expect(s.ending).toBe('knight');
  });
});

describe('COUCH: play time and save date', () => {
  beforeEach(() => {
    (globalThis as { localStorage?: unknown }).localStorage = new MemoryStorage();
  });

  it('saving stamps the date; play time survives a reload; old saves get defaults', () => {
    const st = newCampaign();
    st.playTime = 125.5;
    saveCampaign(st, 1_700_000_000_000);
    const back = loadCampaign();
    expect(back.savedAt).toBe(1_700_000_000_000);
    expect(back.playTime).toBe(125.5);
    localStorage.setItem('supervillained:story', JSON.stringify({ version: 1, completed: ['1.0'] }));
    const old = loadCampaign();
    expect(old.playTime).toBe(0);
    expect(old.savedAt).toBeNull();
  });

  it('formats play time and the date', () => {
    expect(formatPlayTime(45)).toBe('45S');
    expect(formatPlayTime(12 * 60 + 5)).toBe('12M');
    expect(formatPlayTime(3600 + 5 * 60)).toBe('1H 05M');
    expect(formatSavedAt(null)).toBe('NEVER');
    const now = new Date(2026, 10, 20).getTime();
    expect(formatSavedAt(new Date(2026, 10, 17, 18, 52).getTime(), now)).toBe('17 NOV 18:52');
    expect(formatSavedAt(new Date(2025, 0, 3, 9, 5).getTime(), now)).toBe('3 JAN 2025');
  });
});

describe('names in the card texts', () => {
  it('colors whole-word names (and their possessive), not other words', async () => {
    const { withNames } = await import('../src/story/names');
    const spans = withNames("AND BARK AWAY BAGNASKIZ. ZAMPANO'S JACKET, PIERRE D'AMIENS.", '#fff', '#ff0');
    const yellow = spans.filter((s) => s.color === '#ff0').map((s) => s.text);
    expect(yellow).toEqual(['BAGNASKIZ', "ZAMPANO'S", 'PIERRE', "D'AMIENS"]);
    expect(spans.map((s) => s.text).join('')).toBe("AND BARK AWAY BAGNASKIZ. ZAMPANO'S JACKET, PIERRE D'AMIENS.");
  });
});
