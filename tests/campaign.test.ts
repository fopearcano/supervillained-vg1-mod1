import { readFileSync, readdirSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { CHAPTERS, findSubLevel } from '../src/content/campaign/chapters';
import { homeObject, KNOWN_MARVELS } from '../src/content/campaign/home';
import { applyEffects, canLeaveDream, canSpend, dreamShortfall, ending, fadeSentiment, graceTier, markComplete, METER_MAX, METER_START, newCampaign, spend, supervillainedCap, unshakeable } from '../src/systems/campaign/rules';
import { beginAttempt, keepAttemptTime, loadCampaign, migrateV1, migrateV2, saveCampaign, UNKNOWN_BACKUP_KEY, V1_BACKUP_KEY, V2_BACKUP_KEY } from '../src/core/state/campaignSave';
import { dreamSkin } from '../src/systems/campaign/costumes';
import { endingNotes } from '../src/content/campaign/endings';
import { STORY_VERSION } from '../src/systems/campaign/model';
import { STORY } from '../src/config';
import { optionView } from '../src/story/steps/dialogue';
import { miniOptionsOf } from '../src/story/minigames/miniGame';
import { CHAPTER_TITLES } from '../src/content/campaign/titles';
import { STORY_MAPS, THEMES } from '../src/content/maps/storyMaps';
import { parseAsciiMap } from '../src/systems/world/level';
import { endingCard, levelCard, noticeCard, professorCard, subLevelCard } from '../src/core/flow/storyCards';
import { sidewaysBlocks, uprightBlocks, type CardLine } from '../src/ui/screens/story/storyCardScene';
import { planSidewaysCard, planUprightCard, SIDEWAYS_CARD, UPRIGHT_CARD } from '../src/ui/screens/story/storyCardLayout';
import { SPRITES } from '../src/core/assets/manifest';

describe('campaign state rules', () => {
  it('clamps meters and reports real changes only', () => {
    const s = newCampaign();
    const changes = applyEffects(s, { sentiment: 500, grace: -500 });
    expect(s.meters.sentiment).toBe(METER_MAX);
    expect(s.meters.grace).toBe(0);
    expect(changes.map((c) => c.label)).toEqual(['+80 SENTIMENT', '-70 GRACE']);
    expect(applyEffects(s, { sentiment: 10 })).toEqual([]);
  });

  it('keeps the book unique and labels in uppercase', () => {
    const s = newCampaign();
    const first = applyEffects(s, { marvel: ['THE GALLEYS', 'THE GALLEYS'], value: 'Kept oaths', item: 'A rag cross' });
    expect(s.book.marvels).toEqual(['THE GALLEYS']);
    expect(first.map((c) => c.label)).toEqual(['MARVEL: THE GALLEYS', 'GOT: A RAG CROSS', 'VALUE: KEPT OATHS']);
    expect(applyEffects(s, { value: 'Kept oaths' })).toEqual([]);
  });

  it('spends sentiment only when he is moved enough', () => {
    const s = newCampaign();
    expect(canSpend(s, 'sentiment', 21)).toBe(false);
    expect(spend(s, 'sentiment', 21)).toBe(false);
    expect(spend(s, 'sentiment', 20)).toBe(true);
    expect(s.meters.sentiment).toBe(0);
  });

  it('decides the ending at 7.8 and the costume from unlocks', () => {
    const s = newCampaign();
    expect(ending(s)).toBe('alpha');
    applyEffects(s, { flags: { oath: 'enforced' } });
    expect(ending(s)).toBe('knight');
    // The dream dresses him in mail from its first scene; the arms come at 2.3.
    expect(dreamSkin()).toBe('zampanoKnight');
    expect(unshakeable(s)).toBe(false);
    applyEffects(s, { supervillained: 200 });
    expect(unshakeable(s)).toBe(true);
  });
});

describe('Supervillained: full only after the dream, 90 to leave it', () => {
  it('stops at 99 until the dream is over (7.9 done), then can be full', () => {
    const s = newCampaign();
    expect(supervillainedCap(s)).toBe(STORY.SUPERVILLAINED.DREAM_CAP);
    expect(applyEffects(s, { supervillained: 500 }).map((c) => c.label)).toEqual([`+${STORY.SUPERVILLAINED.DREAM_CAP - METER_START.supervillained} SUPERVILLAINED`]);
    expect(s.meters.supervillained).toBe(99);
    expect(applyEffects(s, { supervillained: 5 })).toEqual([]);
    markComplete(s, '7.9');
    expect(supervillainedCap(s)).toBe(METER_MAX);
    applyEffects(s, { supervillained: 25 });
    expect(s.meters.supervillained).toBe(100);
  });

  it('never takes away what he has, and losses still count', () => {
    const s = newCampaign();
    s.meters.supervillained = 100;
    expect(applyEffects(s, { supervillained: 3 })).toEqual([]);
    expect(s.meters.supervillained).toBe(100);
    applyEffects(s, { supervillained: -3 });
    expect(s.meters.supervillained).toBe(97);
  });

  it('lets him leave the dream at 90, and says how much he lacks', () => {
    const s = newCampaign();
    s.meters.supervillained = 72;
    expect(canLeaveDream(s)).toBe(false);
    expect(dreamShortfall(s)).toBe(18);
    expect(unshakeable(s)).toBe(false);
    s.meters.supervillained = STORY.SUPERVILLAINED.EXIT;
    expect(canLeaveDream(s)).toBe(true);
    expect(dreamShortfall(s)).toBe(0);
    expect(unshakeable(s)).toBe(true);
  });
});

describe('meters with consequences', () => {
  it('fades Sentiment only in the dream levels (2-7), never below zero', () => {
    const s = newCampaign();
    expect(fadeSentiment(s, 1)).toBe(0);
    expect(fadeSentiment(s, 3)).toBe(STORY.SENTIMENT_FADE);
    expect(s.meters.sentiment).toBe(20 - STORY.SENTIMENT_FADE);
    expect(fadeSentiment(s, 8)).toBe(0);
    s.meters.sentiment = 1;
    expect(fadeSentiment(s, 5)).toBe(1);
    expect(s.meters.sentiment).toBe(0);
  });

  it('lets Standing decide how the camp remembers him', () => {
    const s = newCampaign();
    s.meters.standing = 20;
    expect(endingNotes(s)[1]).toMatch(/MARSHAL REMEMBERS/);
    s.meters.standing = STORY.STANDING.FAIR;
    expect(endingNotes(s)[1]).toMatch(/MORE OR LESS/);
    s.meters.standing = 100;
    expect(endingNotes(s)[1]).toMatch(/FONDLY/);
  });

  it('shows Grace (the forms he swore to) in the telling and the ending', () => {
    const s = newCampaign();
    s.meters.grace = STORY.GRACE.HIGH;
    expect(graceTier(s)).toBe('high');
    s.meters.grace = STORY.GRACE.LOW;
    expect(graceTier(s)).toBe('mid');
    s.meters.grace = 0;
    expect(graceTier(s)).toBe('low');
    expect(endingNotes(s)[0]).toMatch(/BROKE THE FORMS HE SWORE TO/);
    s.meters.grace = 100;
    expect(endingNotes(s)[0]).toMatch(/KEPT THE FORMS HE SWORE TO/);
    expect(endingNotes(s)).toHaveLength(2);
  });

  it('locks costly choices when he is unmoved, and shows the cost', () => {
    const s = newCampaign();
    s.meters.sentiment = 5;
    const o = { label: 'WE DEFY YOU.', cost: 10 };
    expect(optionView(o, s)).toEqual({ label: 'WE DEFY YOU.', locked: 'TOO UNMOVED: NEEDS 10 SENTIMENT' });
    s.meters.sentiment = 10;
    expect(optionView(o, s)).toEqual({ label: 'WE DEFY YOU.  (-10 SENTIMENT)' });
    expect(optionView({ label: 'FREE' }, s)).toEqual({ label: 'FREE' });
  });
});

describe('VG1 campaign data', () => {
  it('has the eight levels in order with their titles', () => {
    expect(CHAPTERS.map((c) => c.number)).toEqual([1, 2, 3, 4, 5, 6, 7, 8]);
    expect(CHAPTERS.map((c) => c.title)).toEqual([...CHAPTER_TITLES]);
    expect(CHAPTER_TITLES[0]).toBe('The Greenzone');
    expect(CHAPTER_TITLES[7]).toBe('Back to the Greenzone');
  });

  it('no story card ends under TAP TO CONTINUE, upright or sideways: it fits on one page or goes on over two', () => {
    // Every card StoryCardScene shows: the notices, each level's card and the Professor's aside,
    // every scene's card (first played and replayed) and both endings at the extremes of the meters.
    const cards: Array<[string, CardLine[]]> = [
      ['the dream notice', noticeCard('dream-rewritten')],
      ['the Level 1 notice', noticeCard('level1-rewritten')],
    ];
    for (const ch of CHAPTERS) {
      cards.push([`level ${ch.number}`, levelCard(ch)], [`level ${ch.number}'s Professor`, professorCard(ch)]);
      for (const sub of ch.subLevels) cards.push([sub.id, subLevelCard(ch, sub, false)], [`${sub.id} replayed`, subLevelCard(ch, sub, true)]);
    }
    for (const oath of ['enforced', 'silent'])
      for (const grace of [0, 100])
        for (const standing of [0, 100]) {
          const s = newCampaign();
          s.flags.oath = oath;
          Object.assign(s.meters, { grace, standing, supervillained: 100 });
          s.book.values = ['COMRADESHIP', 'PHYSICAL COURAGE', 'KEPT OATHS', 'AN HONEST SHARE', 'RESISTANCE'];
          s.book.marvels = [...KNOWN_MARVELS];
          cards.push([`${ending(s)} ending, grace ${grace}, standing ${standing}`, endingCard(s)]);
        }
    // Upright views (computeViewport): the narrowest and the widest at their shortest, the 4:3
    // tablet, the phones (16:9, the screenshots' 400 x 860 at 2x, 18:9, 19:9) and the tallest.
    const views = [
      [192, 310],
      [270, 436],
      [211, 341],
      [216, 384],
      [200, 430],
      [216, 432],
      [216, 456],
      [192, 457],
    ] as const;
    const U = UPRIGHT_CARD;
    const wrong: string[] = [];
    for (const [name, lines] of cards) {
      // The pixel font (8 px a glyph, lines 8 px high) and the Professor's picture at 2x.
      const blocks = uprightBlocks(lines, 8, 8, SPRITES.professorFace.h * 2);
      for (const [w, h] of views) {
        const plan = planUprightCard(blocks, w, h);
        // Two pages at the most (today most scene cards on the two smallest views, 192 x 310 and
        // the 211 x 341 tablet; 7.7 replayed and the endings on more): a card that needs a third
        // has a text to shorten.
        if (plan.pages.length > 2) wrong.push(`${name} at ${w}x${h}: ${plan.pages.length} pages`);
        for (const page of plan.pages)
          for (const p of page) {
            const b = blocks[p.block]!;
            const bottom = p.y + (p.lines ? p.lines.count * (b.long!.lineH + b.long!.lineGap) - b.long!.lineGap : b.height(p.width, false));
            if (p.y < U.TOP || bottom > h - U.BOTTOM) wrong.push(`${name} at ${w}x${h}: block ${p.block} from y ${p.y} to ${bottom}`);
          }
        // Over pages, nothing is lost: each block shown whole once, or each of its lines once.
        const shown = plan.pages.flat();
        blocks.forEach((b, k) => {
          const pieces = shown.filter((p) => p.block === k);
          const count = pieces.some((p) => p.lines) ? pieces.reduce((n, p) => n + p.lines!.count, 0) : pieces.length;
          const want = pieces.some((p) => p.lines) ? b.long!.lines(w - U.MARGIN * 2) : 1;
          if (count !== want) wrong.push(`${name} at ${w}x${h}: block ${k} shows ${count} of ${want}`);
        });
      }
    }
    expect(wrong).toEqual([]);

    // Sideways (OPTIONS > LANDSCAPE: phones and the 4:3 tablet, computeViewport): every page within
    // the margins and above TAP TO CONTINUE, every block shown, a long text line by line once (the
    // left column of a side-by-side card is on every page).
    const sideways = [
      [430, 200],
      [457, 206],
      [480, 216],
      [523, 235],
      [341, 211],
      [320, 198],
    ] as const;
    const S = SIDEWAYS_CARD;
    for (const [name, lines] of cards) {
      const blocks = sidewaysBlocks(lines, 8, 8, SPRITES.professorFace.h * 2);
      for (const [w, h] of sideways) {
        const plan = planSidewaysCard(blocks, w, h);
        // Two pages at the most here too (today 69 of the 600 cards and views take two).
        if (plan.pages.length > 2) wrong.push(`${name} at ${w}x${h} sideways: ${plan.pages.length} pages`);
        for (const page of plan.pages)
          for (const p of page) {
            const b = blocks[p.block]!;
            const bottom = p.y + (p.lines ? p.lines.count * (b.long!.lineH + b.long!.lineGap) - b.long!.lineGap : b.height(p.width, p.left));
            if (p.y < S.TOP || bottom > h - S.BOTTOM) wrong.push(`${name} at ${w}x${h} sideways: block ${p.block} from y ${p.y} to ${bottom}`);
            if (p.x < S.MARGIN || p.x + p.width > w - S.MARGIN) wrong.push(`${name} at ${w}x${h} sideways: block ${p.block} from x ${p.x} to ${p.x + p.width}`);
          }
        const shown = plan.pages.flat();
        blocks.forEach((b, k) => {
          const pieces = shown.filter((p) => p.block === k);
          const cut = pieces.some((p) => p.lines);
          const count = cut ? pieces.reduce((n, p) => n + p.lines!.count, 0) : pieces.length;
          const want = cut ? b.long!.lines(pieces[0]!.width) : pieces.some((p) => p.left) ? plan.pages.length : 1;
          if (count !== want) wrong.push(`${name} at ${w}x${h} sideways: block ${k} shows ${count} of ${want}`);
        });
      }
    }
    expect(wrong).toEqual([]);
  });

  it('numbers sub-levels n.1, n.2 ... with unique ids (36, plus the 1.0 Green Zone walk)', () => {
    const ids = CHAPTERS.flatMap((c) => c.subLevels.map((s) => s.id));
    expect(new Set(ids).size).toBe(ids.length);
    expect(ids.length).toBe(37);
    expect(CHAPTERS.map((c) => c.subLevels.length)).toEqual([6, 3, 4, 3, 5, 3, 9, 4]);
    expect(ids[0]).toBe('1.0');
    expect(CHAPTERS[0]!.subLevels[0]!.greenZone).toBe(1);
    for (const c of CHAPTERS) c.subLevels.filter((s) => !s.greenZone).forEach((s, k) => expect(s.id).toBe(`${c.number}.${k + 1}`));
    expect(findSubLevel('7.3')?.chapter.number).toBe(7);
    expect(findSubLevel('9.1')).toBeNull();
  });

  it('gives every sub-level a script, a "what happens" and a source', () => {
    for (const c of CHAPTERS) {
      expect(c.professor.text.length).toBeGreaterThan(10);
      expect(THEMES[c.theme]).toBeDefined();
      for (const s of c.subLevels) {
        expect(s.happens, s.id).toBe(s.happens.toUpperCase());
        expect(s.source.length, s.id).toBeGreaterThan(5);
        if (s.greenZone) continue;
        const steps = s.script();
        expect(steps.length, s.id).toBeGreaterThan(1);
        // Scripts are rebuilt every time they are played.
        expect(s.script()).not.toBe(steps);
      }
    }
  });

  it("a game that cannot be lost earns less when played roughly, never nothing (mini()'s `rough`)", () => {
    const METERS = ['sentiment', 'supervillained', 'grace', 'standing'] as const;
    const found: string[] = [];
    let letters = 0;
    for (const c of CHAPTERS) {
      for (const s of c.subLevels) {
        if (s.greenZone) continue;
        for (const step of s.script()) {
          const o = miniOptionsOf(step);
          if (s.id === '5.4' && o) {
            // The letter pays by how the whole of it reads, inside LetterGame (its rewards: ch5.ts
            // LETTER_REWARDS; tested in tests/wordGames.test.ts), not by mini()'s won / rough.
            expect(o, '5.4').toEqual({});
            letters++;
            continue;
          }
          if (!o || !o.won || o.lost) continue;
          found.push(s.id);
          const won = o.won as Record<string, unknown>;
          expect(o.rough, s.id).toBeDefined();
          const rough = o.rough as Record<string, unknown>;
          const meters = (fx: Record<string, unknown>) => METERS.filter((k) => fx[k] !== undefined);
          expect(meters(rough), s.id).toEqual(meters(won));
          expect(meters(won).length, s.id).toBeGreaterThan(0);
          for (const k of meters(won)) {
            expect(rough[k] as number, `${s.id} ${k}`).toBeGreaterThan(0);
            expect(rough[k] as number, `${s.id} ${k}`).toBeLessThan(won[k] as number);
            // Half, rounded up.
            expect(rough[k], `${s.id} ${k}`).toBe(Math.ceil((won[k] as number) / 2));
          }
          const rest = (fx: Record<string, unknown>) => Object.fromEntries(Object.entries(fx).filter(([k]) => !(METERS as readonly string[]).includes(k)));
          expect(rest(rough), s.id).toEqual(rest(won));
        }
      }
    }
    expect(found).toEqual(['4.2', '5.2', '6.2', '7.7']);
    expect(letters).toBe(1);
  });

  it('parses every story map and its theme', () => {
    for (const [key, def] of Object.entries(STORY_MAPS)) {
      const m = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
      expect(m.width, key).toBe(def.rows[0]!.length);
      expect(THEMES[def.theme], key).toBeDefined();
    }
  });

  it('turns every marvel the dream can award into an object at home (8.2)', () => {
    const dir = 'src/content/campaign/chapters';
    const awarded = new Set<string>();
    for (const f of readdirSync(dir)) {
      const src = readFileSync(`${dir}/${f}`, 'utf8');
      for (const m of src.matchAll(/marvel: (?:'([^']+)'|"([^"]+)")/g)) awarded.add((m[1] ?? m[2])!);
    }
    expect(awarded.size).toBeGreaterThan(10);
    for (const m of awarded) expect(KNOWN_MARVELS, m).toContain(m);
    expect(awarded).toContain("THE PALACE OF THE LION'S MOUTH");
    expect(awarded).toContain('AN EMPTY PEDESTAL');
    expect(homeObject('THE HIPPODROME')).toBe('THE RUG (IT IS A RACETRACK)');
    expect(homeObject('AN EMPTY PEDESTAL')).toBe('AN EMPTY SPOT ON THE SHELF');
    expect(homeObject('THE MOON')).toBe('A SOUVENIR OF MOON');
  });
});

/** A localStorage stand-in for the tests (storage.ts reads globalThis.localStorage). */
function memoryStorage(): Map<string, string> {
  const mem = new Map<string, string>();
  (globalThis as { localStorage?: unknown }).localStorage = {
    getItem: (k: string) => (mem.has(k) ? mem.get(k)! : null),
    setItem: (k: string, v: string) => void mem.set(k, v),
    removeItem: (k: string) => void mem.delete(k),
  };
  return mem;
}

/** A version-1 save (the anthology dream) as the game wrote it: storage key and JSON shape. */
function v1Save(over: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    version: 1,
    completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '2.4', '2.5', '3.1', '6.4', '7.8'],
    meters: { commozione: 55, supervillain: 70, grace: 30, standing: 80 },
    flags: { pawOffered: true, longWay: false, santinaBall: 'kept', reenacted: true, oath: 'enforced', blackHole24: true },
    book: {
      marvels: ['THE DROMONS', 'THE HERMIT'],
      items: ['A RELIC'],
      values: ['Forms matter'],
      remembered: ['THERE WAS A GATE, AND IT WAS A CHIHUAHUA.', 'THERE WAS A FALCON, AND IT WAS A KING.'],
      shards: ['A FLEET BOUGHT ON CREDIT', 'A SHARD OF HATTIN'],
    },
    abilities: ['cross', 'knight', 'sermon'],
    coins: 17,
    playTime: 3600,
    savedAt: 1_700_000_000_000,
    ...over,
  };
}

describe('saves from before the Fourth Crusade rewrite (version 1)', () => {
  it('keeps the walk and the unchanged neighborhood scenes, and starts the dream again at 1.1', () => {
    const s = migrateV1(v1Save());
    expect(s.version).toBe(STORY_VERSION);
    expect(s.completed).toEqual(['1.0', '1.2', '1.3', '1.4']);
    expect(s.flags).toEqual({ pawOffered: true, longWay: false, santinaBall: 'kept' });
    expect(s.book.shards).toEqual(['A FLEET BOUGHT ON CREDIT']);
    expect(s.book.remembered).toEqual(['THERE WAS A GATE, AND IT WAS A CHIHUAHUA.']);
    expect(s.book.marvels).toEqual([]);
    expect(s.book.items).toEqual([]);
    expect(s.book.values).toEqual([]);
    expect(s.coins).toBe(17);
    expect(s.playTime).toBe(3600);
    expect(s.savedAt).toBe(1_700_000_000_000);
    expect(s.notice).toBe('dream-rewritten');
  });

  it('resets the meters and the costume: the rag cross and the armour are earned again', () => {
    const s = migrateV1(v1Save());
    expect(s.abilities).toEqual([]);
    // The kept 1.3 choice (offering the paw) keeps its own small cost.
    expect(s.meters).toEqual({ ...METER_START, supervillained: METER_START.supervillained - 3 });
    expect(migrateV1(v1Save({ flags: {} })).meters).toEqual(METER_START);
    expect(ending(s)).toBe('alpha');
  });

  it('says nothing when no played scene is lost', () => {
    expect(migrateV1(v1Save({ completed: ['1.0', '1.2'] })).notice).toBeNull();
    const empty = migrateV1(v1Save({ completed: [] }));
    expect(empty.notice).toBeNull();
    expect(empty.completed).toEqual([]);
    expect(empty.flags).toEqual({});
  });

  it('counts the Green Zone walk (1.0) as done in saves made before it became part of the story', () => {
    expect(migrateV1(v1Save({ completed: ['1.1', '1.2'] })).completed).toEqual(['1.0', '1.2']);
  });

  it('survives damaged saves', () => {
    const s = migrateV1({ version: 1, completed: 'nope', coins: -4, playTime: Number.NaN } as never);
    expect(s.completed).toEqual([]);
    expect(s.coins).toBe(0);
    expect(s.playTime).toBe(0);
  });

  it('migrates once on load, keeps the old save aside untouched, and remembers the notice until it is shown', () => {
    const mem = memoryStorage();
    const raw = v1Save();
    mem.set('supervillained:story', JSON.stringify(raw));
    const s = loadCampaign();
    expect(s.version).toBe(3);
    // Version 3 rewrote 1.2 and 1.4 again: only the walk and the bowl stay played.
    expect(s.completed).toEqual(['1.0', '1.3']);
    expect(s.flags).toEqual({ pawOffered: true, longWay: false });
    expect(s.book.shards).toEqual([]);
    expect(s.book.remembered).toEqual([]);
    expect(JSON.parse(mem.get(`supervillained:${V1_BACKUP_KEY}`)!)).toEqual(raw);
    expect(JSON.parse(mem.get('supervillained:story')!).version).toBe(3);
    // Loading again neither migrates again nor overwrites the backup.
    expect(loadCampaign()).toEqual(s);
    expect(loadCampaign().notice).toBe('dream-rewritten');
    // The flow clears the notice once it has shown it.
    s.notice = null;
    saveCampaign(s);
    expect(loadCampaign().notice).toBeNull();
    expect(JSON.parse(mem.get(`supervillained:${V1_BACKUP_KEY}`)!)).toEqual(raw);
  });

  it('still says the story changed when only 1.2 or 1.4, which version 3 rewrote again, are lost', () => {
    const mem = memoryStorage();
    mem.set('supervillained:story', JSON.stringify(v1Save({ completed: ['1.0', '1.2', '1.3', '1.4'] })));
    const s = loadCampaign();
    expect(s.completed).toEqual(['1.0', '1.3']);
    expect(s.notice).toBe('dream-rewritten');
  });
});

/** A version-2 save (the Fourth Crusade dream, before Level 1 was rewritten), as the game wrote it, in level 4. */
function v2Save(over: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    version: 2,
    completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '2.4', '3.1', '3.2', '3.3', '3.4', '4.1'],
    meters: { commozione: 33, supervillain: 41, grace: 64, standing: 47 },
    flags: { pawOffered: true, longWay: true, santinaBall: 'performed', comradeship: true, oath: 'enforced' },
    book: {
      marvels: ['THE GALLEYS'],
      items: ['MERAVIGLIA, THE BOOK OF MARVELS', 'A SWORD'],
      values: ['Comradeship'],
      remembered: ['THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.', 'AND A DOG DREAMS LECTURES.', 'THERE WAS A GATE, AND IT WAS A CHIHUAHUA.', 'THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.', 'THERE WAS A GATE, AND I WAS MAGNIFICENT AT IT.', 'THERE WAS A RAG, AND IT WAS A CROSS, AND NOBODY LOOKED.', 'THERE WERE SHIPS, AND THEY WERE OWED.'],
      shards: ['A FLEET BOUGHT ON CREDIT', 'A KNIGHT WHO KEPT WALKING', 'A CITY SEEN FROM ITS WALLS'],
    },
    abilities: ['cross', 'knight'],
    coins: 21,
    playTime: 5400,
    savedAt: 1_750_000_000_000,
    notice: null,
    ...over,
  };
}
const V2_KEPT = ['1.0', '1.1', '1.3', '2.1', '2.2', '2.3', '2.4', '3.1', '3.2', '3.3', '3.4', '4.1'];

describe('saves from before Level 1 was rewritten (version 2)', () => {
  it('renames the meters and the book, keeps the dream, and replays 1.2, 1.4 and 1.5', () => {
    const s = migrateV2(v2Save());
    expect(s.version).toBe(STORY_VERSION);
    expect(s.meters).toEqual({ sentiment: 33, supervillained: 41, grace: 64, standing: 47 });
    expect(s.completed).toEqual(V2_KEPT);
    expect(s.flags).toEqual({ pawOffered: true, longWay: true, comradeship: true, oath: 'enforced' });
    expect(s.book.items).toEqual(['THE WONDERS BOOK', 'A SWORD']);
    expect(s.book.marvels).toEqual(['THE GALLEYS']);
    expect(s.book.values).toEqual(['Comradeship']);
    expect(s.book.shards).toEqual([]);
    expect(s.book.remembered).toEqual(['THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.', 'THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.', 'THERE WERE SHIPS, AND THEY WERE OWED.']);
    // The rag cross is gone (the dream dresses him); the arms of 2.3 stay.
    expect(s.abilities).toEqual(['knight']);
    expect([s.coins, s.playTime, s.savedAt]).toEqual([21, 5400, 1_750_000_000_000]);
    expect(s.notice).toBe('level1-rewritten');
  });

  it('holds Supervillained under 100 while the dream is unfinished, not after it', () => {
    expect(migrateV2(v2Save({ meters: { supervillain: 100 } })).meters.supervillained).toBe(STORY.SUPERVILLAINED.DREAM_CAP);
    const done = migrateV2(v2Save({ completed: ['1.0', '7.9', '8.1'], meters: { supervillain: 100 } }));
    expect(done.meters.supervillained).toBe(100);
    expect(done.meters.sentiment).toBe(METER_START.sentiment);
  });

  it('drops the rag cross the old 8.2 gave back, and keeps the other things he brought home', () => {
    const s = migrateV2(v2Save({ completed: [...V2_KEPT, '7.9', '8.1', '8.2'], book: { items: ['MERAVIGLIA, THE BOOK OF MARVELS', 'THE RAG CROSS', 'A DRAWING OF THE BOWL'] } }));
    expect(s.book.items).toEqual(['THE WONDERS BOOK', 'A DRAWING OF THE BOWL']);
    expect(s.completed).toContain('8.2');
  });

  it('says nothing when no played scene is replayed, and keeps a notice not shown yet', () => {
    expect(migrateV2(v2Save({ completed: ['1.0', '1.1'] })).notice).toBeNull();
    expect(migrateV2(v2Save({ notice: 'dream-rewritten' })).notice).toBe('dream-rewritten');
  });

  it('survives damaged saves', () => {
    const s = migrateV2({ version: 2, completed: 'nope', meters: { commozione: 'x', supervillain: -5 }, abilities: 7, coins: -4, playTime: Number.NaN } as never);
    expect(s.completed).toEqual([]);
    expect(s.meters).toEqual({ ...METER_START, supervillained: 0 });
    expect(s.abilities).toEqual([]);
    expect([s.coins, s.playTime]).toEqual([0, 0]);
  });

  it('migrates once on load and keeps the old save aside untouched', () => {
    const mem = memoryStorage();
    const raw = v2Save();
    mem.set('supervillained:story', JSON.stringify(raw));
    const s = loadCampaign();
    expect(s.completed).toEqual(V2_KEPT);
    expect(JSON.parse(mem.get(`supervillained:${V2_BACKUP_KEY}`)!)).toEqual(raw);
    expect(JSON.parse(mem.get('supervillained:story')!).version).toBe(3);
    expect(loadCampaign()).toEqual(s);
    expect(loadCampaign().notice).toBe('level1-rewritten');
    s.notice = null;
    saveCampaign(s);
    expect(loadCampaign().notice).toBeNull();
  });
});

describe('saved stories', () => {
  it('round-trips a version-3 save and ignores unknown versions', () => {
    const mem = memoryStorage();
    const s = newCampaign();
    s.completed = ['1.0', '1.1', '2.1'];
    applyEffects(s, { unlock: 'knight', marvel: 'THE GALLEYS', flags: { comradeship: true } });
    saveCampaign(s);
    const back = loadCampaign();
    expect(back.completed).toEqual(['1.0', '1.1', '2.1']);
    expect(back.abilities).toEqual(['knight']);
    expect(back.book.marvels).toEqual(['THE GALLEYS']);
    expect(back.flags.comradeship).toBe(true);
    expect(back.notice).toBeNull();
    mem.set('supervillained:story', JSON.stringify({ version: 99, completed: ['1.0'] }));
    expect(loadCampaign().completed).toEqual([]);
  });

  it('keeps a save it does not know (a newer game) aside untouched before starting afresh', () => {
    const mem = memoryStorage();
    const newer = { version: 99, completed: ['1.0', '1.1', '9.9'], meters: { resolve: 12 }, playTime: 7200 };
    mem.set('supervillained:story', JSON.stringify(newer));
    const s = loadCampaign();
    expect(s).toEqual(newCampaign());
    expect(JSON.parse(mem.get(`supervillained:${UNKNOWN_BACKUP_KEY}`)!)).toEqual(newer);
    // The fresh campaign is saved over it; the backup stays.
    saveCampaign(s);
    expect(JSON.parse(mem.get('supervillained:story')!).version).toBe(STORY_VERSION);
    expect(loadCampaign().completed).toEqual([]);
    expect(JSON.parse(mem.get(`supervillained:${UNKNOWN_BACKUP_KEY}`)!)).toEqual(newer);
  });

  it('keeps the first unknown save: a later one does not overwrite the backup', () => {
    const mem = memoryStorage();
    const first = { version: 99, completed: ['1.0', '1.1'] };
    mem.set('supervillained:story', JSON.stringify(first));
    loadCampaign();
    // A damaged save with no version at all is not known either.
    mem.set('supervillained:story', JSON.stringify({ completed: ['1.0'], coins: 3 }));
    expect(loadCampaign().completed).toEqual([]);
    mem.set('supervillained:story', JSON.stringify({ version: '2', completed: ['1.0'] }));
    expect(loadCampaign().completed).toEqual([]);
    expect(JSON.parse(mem.get(`supervillained:${UNKNOWN_BACKUP_KEY}`)!)).toEqual(first);
  });

  it('keeps a damaged save aside too (no version, or a version that is not a number)', () => {
    const noVersion = { completed: ['1.0', '1.1'], coins: 3 };
    let mem = memoryStorage();
    mem.set('supervillained:story', JSON.stringify(noVersion));
    expect(loadCampaign()).toEqual(newCampaign());
    expect(JSON.parse(mem.get(`supervillained:${UNKNOWN_BACKUP_KEY}`)!)).toEqual(noVersion);
    const textVersion = { version: '2', completed: ['1.0'] };
    mem = memoryStorage();
    mem.set('supervillained:story', JSON.stringify(textVersion));
    expect(loadCampaign().completed).toEqual([]);
    expect(JSON.parse(mem.get(`supervillained:${UNKNOWN_BACKUP_KEY}`)!)).toEqual(textVersion);
  });

  it('keeps nothing aside for an empty storage or for the saves it knows', () => {
    const mem = memoryStorage();
    expect(loadCampaign()).toEqual(newCampaign());
    expect(mem.size).toBe(0);
    const s = newCampaign();
    s.completed = ['1.0'];
    saveCampaign(s);
    expect(loadCampaign().completed).toEqual(['1.0']);
    mem.set('supervillained:story', JSON.stringify(v1Save()));
    expect(loadCampaign().completed).toEqual(['1.0', '1.3']);
    mem.set('supervillained:story', JSON.stringify(v2Save()));
    expect(loadCampaign().completed).toEqual(V2_KEPT);
    expect(mem.has(`supervillained:${UNKNOWN_BACKUP_KEY}`)).toBe(false);
  });
});

describe('attempts at a sub-level (RESTART SCENE, QUIT TO TITLE, SKIP SCENE)', () => {
  /** What one attempt at 6.1 does: the feeling fades, he shares his half loaf (a costly choice). */
  function playShareTheLoaf(attempt: ReturnType<typeof newCampaign>, seconds: number): void {
    fadeSentiment(attempt, 6);
    spend(attempt, 'sentiment', 10);
    applyEffects(attempt, { supervillained: 8, value: 'Comradeship', flags: { comradeship: true } });
    attempt.playTime += seconds;
  }

  it('leaves the campaign untouched until the scene is finished', () => {
    const campaign = newCampaign();
    campaign.meters.sentiment = 40;
    const attempt = beginAttempt(campaign);
    playShareTheLoaf(attempt, 30);
    expect(campaign.meters).toEqual({ ...METER_START, sentiment: 40 });
    expect(campaign.flags).toEqual({});
    expect(campaign.book.values).toEqual([]);
  });

  it('counts a restarted scene once: the choices, the cost and the fade of the attempt that finishes', () => {
    let campaign = newCampaign();
    campaign.meters.sentiment = 40;
    const once = beginAttempt(campaign);
    playShareTheLoaf(once, 30);

    // First attempt abandoned half way (RESTART SCENE), then played to the end.
    const first = beginAttempt(campaign);
    playShareTheLoaf(first, 20);
    keepAttemptTime(campaign, first);
    const second = beginAttempt(campaign);
    playShareTheLoaf(second, 10);
    campaign = second; // finished: the attempt becomes the campaign

    expect(campaign.meters).toEqual(once.meters);
    expect(campaign.book.values).toEqual(['Comradeship']);
    expect(campaign.playTime).toBe(30); // both attempts' time is played time
  });

  it('keeps only the time played when an attempt is abandoned, never less than what was saved', () => {
    const campaign = newCampaign();
    campaign.playTime = 100;
    const attempt = beginAttempt(campaign);
    playShareTheLoaf(attempt, 12);
    keepAttemptTime(campaign, attempt);
    expect(campaign.playTime).toBe(112);
    expect(campaign.meters).toEqual(METER_START);
    keepAttemptTime(campaign, newCampaign());
    expect(campaign.playTime).toBe(112);
  });

  it('plays an attempt on its own copy: nested book lists and flags are not shared', () => {
    const campaign = newCampaign();
    applyEffects(campaign, { marvel: 'THE GALLEYS' });
    const attempt = beginAttempt(campaign);
    applyEffects(attempt, { marvel: 'THE HORSES OF SAINT MARK', flags: { x: 1 } });
    expect(campaign.book.marvels).toEqual(['THE GALLEYS']);
    expect(campaign.flags).toEqual({});
  });
});

describe('period words in the dialogue', () => {
  it('colours whole period words only, longest first, as the line is typed', async () => {
    const { oldWordRanges, withOldWords, OLD_WORD_COLOR } = await import('../src/story/names');
    const line = 'NOBODY SAYS CRUSADE, BROTHER. IT IS THE HOLY VOYAGE. AND WE ARE PILGRIMS.';
    const r = oldWordRanges(line);
    expect(r.map(([a, b]) => line.slice(a, b))).toEqual(['THE HOLY VOYAGE', 'PILGRIMS']);
    // Not inside another word.
    expect(oldWordRanges('UNROMANSLIKE LATINSKI')).toEqual([]);
    const all = withOldWords(line, line.length, '#fff');
    expect(all.map((s) => s.text).join('')).toBe(line);
    expect(all.filter((s) => s.color === OLD_WORD_COLOR).map((s) => s.text)).toEqual(['THE HOLY VOYAGE', 'PILGRIMS']);
    // Half typed: the visible part of the word is already coloured.
    const half = withOldWords(line, line.indexOf('VOYAGE'), '#fff');
    expect(half.map((s) => s.text).join('')).toBe(line.slice(0, line.indexOf('VOYAGE')));
    expect(half[half.length - 1]).toEqual({ text: 'THE HOLY ', color: OLD_WORD_COLOR });
  });

  it('every period word is spoken somewhere in the dream', () => {
    const dir = 'src/content/campaign/chapters';
    const all = readdirSync(dir)
      .map((f) => readFileSync(`${dir}/${f}`, 'utf8'))
      .join('\n')
      .replace(/\\'/g, "'");
    return import('../src/story/names').then(({ OLD_WORDS }) => {
      for (const w of OLD_WORDS) expect(all, w).toContain(w);
    });
  });
});
