/**
 * The campaign's fixtures (godot/src/systems/campaign/*.gd, godot/src/content/campaign/{home,endings}.gd,
 * godot/src/core/state/campaign_save.gd; godot/tests/unit/test_campaign.gd, test_band.gd, test_dream_costume.gd),
 * computed in the harness's Chromium with the real src/ modules over the page's localStorage (the story's items are
 * kept aside while the dump runs and put back after). Every number is encoded with `d`/`enc` (NaN, -0 and fractions
 * as their bits); a value the TS leaves undefined is a missing key.
 * - `new_campaign`: newCampaign().
 * - `effects`: sequences of operations on a campaign, `{name, start, steps}`: each step `{op, ..., result, state}` with
 *   `op` one of apply (fx: applyEffects' Changes), complete (markComplete), spend, canSpend (meter, amount), fade
 *   (fadeSentiment's chapter), the state after it. Every key of Effects, the caps at 0, 99 and 100, the dream cap before
 *   and after 7.9, meters a save holds outside 0..100, coins below 0, marvel lists, repeated entries, empty strings,
 *   effects of 0 and NaN, and meters a damaged save holds as something else than numbers (JS's `+`, `>=` and `-` over
 *   them).
 * - `meters`: graceTier and endingNotes over a grid of grace x standing; supervillainedCap, canLeaveDream,
 *   dreamShortfall, unshakeable over Supervillained x 7.9 done; ending over oath flags; fadeSentiment over Sentiment x
 *   chapters (the amount and the meter after); isDreamChapter.
 * - `clean`: cleanBand, cleanKit and cleanBelly over damaged inputs (`raw` missing: undefined).
 * - `migrate`: migrateV1 and migrateV2 over the TS tests' realistic old saves and more (`result`, or the thrown
 *   `error`'s message); replayLevel1 over states (`result` and the state after).
 * - `load`: loadCampaign over the items a storage starts with (`before`: key -> text): the result (or the error's
 *   message) and the items after; the baselines' saves (docs/baselines/save-first.json, save-random.json) among them.
 * - `save`: saveCampaign(state) on the page's fixed clock: the item's text.
 * - `band`: levelOf, isBandId, radiatorKnock, and mergeBand / mergeKit over seeded pairs of finds (the result and the
 *   finds after); findInstrument / findPiece / strikeRadiator sequences; kitPiece of every id.
 * - `home`: KNOWN_MARVELS and homeObject over every marvel and some unknown ones.
 * - `costume`: dreamSkin(), and dreamCostume over every character key x chapters x playAs (the default, then PLAY_AS).
 * - `progression`: the chapters (the real CHAPTERS' numbers, titles and sub-level ids and titles), then per state
 *   progressSummary (`summary`, its undefined values written as null, or the thrown `error`'s message: damaged
 *   completed entries and book lists) and nextUnfinished for every id (and unknown ones): [chapter number, sub id] or
 *   null.
 */
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import { homeObject, KNOWN_MARVELS } from '../../../src/content/campaign/home';
import { endingNotes } from '../../../src/content/campaign/endings';
import { STORY } from '../../../src/config';
import { CHARACTERS, PLAY_AS } from '../../../src/core/assets/manifest';
import { loadCampaign, migrateV1, migrateV2, replayLevel1, saveCampaign } from '../../../src/core/state/campaignSave';
import { BAND_IDS, cleanBand, findInstrument, isBandId, levelOf, mergeBand, radiatorKnock, strikeRadiator, type BandId } from '../../../src/systems/campaign/band';
import { cleanBelly } from '../../../src/systems/campaign/belly';
import { dreamCostume, dreamSkin } from '../../../src/systems/campaign/costumes';
import { cleanKit, findPiece, KIT_IDS, kitPiece, mergeKit, type KitId } from '../../../src/systems/campaign/kit';
import type { CampaignState, Effects, MeterKey } from '../../../src/systems/campaign/model';
import { nextUnfinished, progressSummary } from '../../../src/systems/campaign/progression';
import {
  applyEffects, canLeaveDream, canSpend, dreamShortfall, ending, fadeSentiment, graceTier, isDreamChapter, markComplete,
  newCampaign, spend, supervillainedCap, unshakeable,
} from '../../../src/systems/campaign/rules';
import { enc, fixture, inputs, type Fixture } from './_lib';

const AREA = 'campaign_rules';
const P = 'supervillained:';
const KEYS = ['story', 'story-v1-backup', 'story-v2-backup', 'story-unknown-backup'];

/** Runs fn with the story's items set aside (and none of them set), and puts them back after. */
function aside<T>(fn: () => T): T {
  const saved = KEYS.map((k) => localStorage.getItem(P + k));
  try {
    for (const k of KEYS) localStorage.removeItem(P + k);
    return fn();
  } finally {
    KEYS.forEach((k, i) => (saved[i] === null ? localStorage.removeItem(P + k) : localStorage.setItem(P + k, saved[i]!)));
  }
}

/** The story's items: key -> text, the missing ones left out. */
function items(): Record<string, string> {
  const out: Record<string, string> = {};
  for (const k of KEYS) {
    const v = localStorage.getItem(P + k);
    if (v !== null) out[k] = v;
  }
  return out;
}

type Any = Record<string, unknown>;
const clone = <T>(v: T): T => structuredClone(v);
const message = (e: unknown): string => (e instanceof Error ? e.message : String(e));

/** A campaign with some fields changed (meters merged). */
function state(over: Any = {}, meters: Any = {}): CampaignState {
  const s = newCampaign() as unknown as Any;
  Object.assign(s, over);
  s.meters = { ...(s.meters as Any), ...meters };
  return s as unknown as CampaignState;
}

// --- effects ----------------------------------------------------------------------------------------------------------

type Op =
  | { op: 'apply'; fx: Effects }
  | { op: 'complete'; id: string }
  | { op: 'spend' | 'canSpend'; meter: MeterKey; amount: number }
  | { op: 'fade'; chapter: number };

function run(name: string, start: CampaignState, ops: Op[]): unknown {
  const s = clone(start);
  const steps = ops.map((o) => {
    let result: unknown;
    if (o.op === 'apply') result = applyEffects(s, o.fx);
    else if (o.op === 'complete') result = markComplete(s, o.id);
    else if (o.op === 'fade') result = fadeSentiment(s, o.chapter);
    else result = o.op === 'spend' ? spend(s, o.meter, o.amount) : canSpend(s, o.meter, o.amount);
    return enc({ ...o, result, state: clone(s) });
  });
  return { name, start: enc(start), steps };
}

const apply = (fx: Effects): Op => ({ op: 'apply', fx });

function effects(): unknown[] {
  return [
    run('every key', newCampaign(), [
      apply({ sentiment: 5, supervillained: 3, grace: -4, standing: 2, flags: { a: 1, b: 'x', c: true }, marvel: 'THE GALLEYS', item: 'A rag cross', value: 'Kept oaths', remembered: 'THERE WAS A GATE.', shard: 'A lesson', unlock: 'knight', coins: 3 }),
      apply({ sentiment: 5, supervillained: 3, grace: -4, standing: 2, flags: { a: 2 }, marvel: 'THE GALLEYS', item: 'A rag cross', value: 'Kept oaths', remembered: 'THERE WAS A GATE.', shard: 'A lesson', unlock: 'knight', coins: 3 }),
      apply({ unlock: 'sermon', remembered: 'ANOTHER LINE.', item: 'a bowl', shard: 'A lesson', value: 'Comradeship' }),
      apply({}),
    ]),
    run('caps', newCampaign(), [
      apply({ sentiment: 500, grace: -500 }),
      apply({ sentiment: 10 }),
      apply({ standing: 1000 }),
      apply({ standing: -1000 }),
      apply({ standing: -1 }),
      apply({ supervillained: 500 }),
      apply({ supervillained: 5 }),
      apply({ supervillained: -3 }),
      apply({ supervillained: 7 }),
      { op: 'complete', id: '7.9' },
      apply({ supervillained: 25 }),
      apply({ supervillained: -3 }),
      apply({ supervillained: 3 }),
      apply({ supervillained: 3 }),
      { op: 'complete', id: '7.9' },
    ]),
    run('above the dream cap', state({}, { supervillained: 100 }), [
      apply({ supervillained: 3 }),
      apply({ supervillained: -3 }),
      apply({ supervillained: 5 }),
      apply({ supervillained: -50, grace: 30.5 }),
    ]),
    run('above the dream cap after it', state({ completed: ['7.9'] }, { supervillained: 99.5 }), [
      apply({ supervillained: 3 }),
      apply({ supervillained: -0.25 }),
    ]),
    run('fractions', newCampaign(), [
      apply({ sentiment: 0.1 }),
      apply({ sentiment: 0.2 }),
      apply({ grace: -0.7, standing: 1 / 3 }),
      apply({ coins: 0.5 }),
      apply({ coins: -0.25 }),
      apply({ coins: 1e21 }),
      apply({ sentiment: 1e-7 }),
    ]),
    run('coins below 0', newCampaign(), [
      apply({ coins: -5 }),
      apply({ coins: 3 }),
      apply({ coins: -10 }),
      apply({ coins: 0 }),
      apply({ coins: Number.NaN }),
      apply({ coins: 7, sentiment: 0, grace: Number.NaN }),
    ]),
    // Meters a save holds outside 0..100: the cap never lets one go above 100 (Math.min(before, METER_MAX)).
    run('outside 0 to 100', state({}, { supervillained: 150, sentiment: 120, grace: -10, standing: 100.5 }), [
      apply({ supervillained: 3 }),
      apply({ sentiment: 1 }),
      apply({ grace: 1 }),
      apply({ standing: -0.25 }),
      { op: 'complete', id: '7.9' },
      apply({ supervillained: 2 }),
    ]),
    run('above 100 after the dream', state({ completed: ['7.9'] }, { supervillained: 120 }), [
      apply({ supervillained: 1 }),
      apply({ supervillained: -1 }),
    ]),
    // Empty strings are falsy (skipped) except a marvel, which is only skipped when undefined.
    run('empty strings', newCampaign(), [
      apply({ marvel: '', item: '', value: '', remembered: '', shard: '', unlock: '' as never }),
      apply({ marvel: ['', 'THE GALLEYS', ''], item: 'x', value: 'y', remembered: 'z', shard: 'w', unlock: 'sermon' }),
    ]),
    run('marvel lists', newCampaign(), [
      apply({ marvel: ['THE GALLEYS', 'THE GALLEYS'] }),
      apply({ marvel: ['THE GREAT SHIPS', 'the galleys', 'THE GALLEYS'] }),
      apply({ marvel: 'THE GREAT SHIPS' }),
      apply({ marvel: [] }),
      apply({ marvel: 'An empty pedestal', item: 'A drawing of the bowl', value: 'An honest share' }),
    ]),
    run('flags', newCampaign(), [
      apply({ flags: { oath: 'enforced' } }),
      apply({ flags: { oath: 'silent', x: 2, y: false } }),
      apply({ flags: {} }),
      apply({ flags: { x: 2.5, oath: 'enforced' } }),
    ]),
    run('spend', newCampaign(), [
      { op: 'canSpend', meter: 'sentiment', amount: 21 },
      { op: 'spend', meter: 'sentiment', amount: 21 },
      { op: 'canSpend', meter: 'sentiment', amount: 20 },
      { op: 'spend', meter: 'sentiment', amount: 20 },
      { op: 'spend', meter: 'sentiment', amount: 0 },
      { op: 'spend', meter: 'grace', amount: -5 },
      { op: 'spend', meter: 'standing', amount: 0.5 },
      { op: 'canSpend', meter: 'supervillained', amount: 10 },
      { op: 'spend', meter: 'supervillained', amount: 10.5 },
    ]),
    run('fade', newCampaign(), [
      { op: 'fade', chapter: 1 },
      { op: 'fade', chapter: 3 },
      { op: 'fade', chapter: 8 },
      { op: 'fade', chapter: 2.5 },
      { op: 'fade', chapter: 7 },
      apply({ sentiment: -15 }),
      { op: 'fade', chapter: 5 },
      { op: 'fade', chapter: 5 },
      { op: 'fade', chapter: 0 },
    ]),
    // A damaged save: meters as other JSON values (JS's `+` concatenates a string, `>=` and `-` read ToNumber).
    run('damaged meters', state({ coins: '3' }, { sentiment: '5', supervillained: null, grace: [3], standing: {} }), [
      apply({ sentiment: 5, supervillained: 2, grace: 1, standing: 1 }),
      apply({ coins: 2 }),
    ]),
    run('damaged meters 2', state({ coins: [4] }, { sentiment: '1e', supervillained: '95', grace: '', standing: true }), [
      { op: 'canSpend', meter: 'sentiment', amount: 1 },
      apply({ sentiment: 5, supervillained: 3, grace: -1, standing: 2 }),
      apply({ coins: -2 }),
    ]),
    run('damaged meters 3', state({ coins: null }, { sentiment: '10', supervillained: [], grace: '70', standing: [1, 2] }), [
      { op: 'canSpend', meter: 'grace', amount: 70 },
      { op: 'fade', chapter: 4 },
      { op: 'spend', meter: 'grace', amount: 5 },
      apply({ supervillained: 4, standing: 3 }),
      apply({ coins: 1 }),
    ]),
    run('damaged meters 4', state({}, { sentiment: 'x', supervillained: ' 98 ', grace: { a: 1 }, standing: [[7]] }), [
      { op: 'fade', chapter: 6 },
      { op: 'canSpend', meter: 'grace', amount: 0 },
      apply({ supervillained: 5, standing: 1, grace: 2 }),
    ]),
  ];
}

// --- meters -----------------------------------------------------------------------------------------------------------

function meters(): unknown {
  const G: unknown[] = [-1, 0, 39, 39.5, 40, 41, 69, 69.99, 70, 71, 100, Number.NaN, '70', null, 'x'];
  const S: unknown[] = [-1, 0, 34, 35, 36, 59, 60, 61, 100, Number.NaN, '60', null];
  const V: unknown[] = [0, 50, 89, 89.5, 90, 91, 98, 99, 99.5, 100, 101, Number.NaN, '90', null, -5];
  const OATH: unknown[] = [undefined, 'enforced', 'silent', 'ENFORCED', true, null];
  const SENT: unknown[] = [0, 1, 1.5, 2, 2.5, 20, 100, Number.NaN, '10', -3, null];
  const CH = [0, 1, 1.5, 2, 3, 6.9, 7, 7.5, 8, 9, Number.NaN, -2];
  const grace = G.flatMap((g) => S.map((st) => {
    const s = state({}, { grace: g, standing: st });
    return enc({ grace: g, standing: st, tier: graceTier(s), notes: endingNotes(s) });
  }));
  const sv = V.flatMap((v) => [false, true].map((done) => {
    const s = state({ completed: done ? ['7.9'] : [] }, { supervillained: v });
    return enc({ supervillained: v, done, cap: supervillainedCap(s), leave: canLeaveDream(s), short: dreamShortfall(s), unshakeable: unshakeable(s) });
  }));
  const oath = OATH.map((o) => {
    const s = newCampaign();
    if (o !== undefined) (s.flags as Any).oath = o;
    return enc({ oath: o, ending: ending(s) });
  });
  const fade = SENT.flatMap((v) => CH.map((chapter) => {
    const s = state({}, { sentiment: v });
    const lost = fadeSentiment(s, chapter);
    return enc({ sentiment: v, chapter, lost, after: s.meters.sentiment });
  }));
  return { grace, sv, oath, fade, dream: CH.map((c) => enc({ chapter: c, dream: isDreamChapter(c) })) };
}

// --- clean ------------------------------------------------------------------------------------------------------------

function clean(): unknown {
  const junk: unknown[] = [undefined, null, true, false, 0, 5, 'x', '', [], [1, 2], {}, { a: 1 }];
  const band: unknown[] = [...junk,
    { found: 'echo-bucket' }, { found: ['mail-rings', 'kazoo', 'echo-bucket', 'mail-rings', 7] }, { found: [...BAND_IDS].reverse(), radiator: true },
    { found: [null, {}, ['echo-bucket'], 'ECHO BUCKET', ' last-chalk', 'last-chalk'] }, { radiator: 1 }, { radiator: 'true' }, { radiator: false },
    { radiator: null }, { radiator: [true] }, { found: { 0: 'echo-bucket' }, radiator: true }, { found: [], radiator: true, extra: 3 },
    [{ found: ['echo-bucket'] }], { found: ['campaign-pot', 'campaign-pot', 'campaign-pot'] }];
  const kit: unknown[] = [...junk,
    { found: 'pennon' }, { found: ['horn', 'pennon', 'kazoo', 'horn', 3] }, { found: [...KIT_IDS].reverse() }, { found: [null, ['seal'], 'SEAL', 'seal '] },
    { found: { 0: 'lance' } }, [{ found: ['lance'] }], { found: ['spurs'], radiator: true }];
  const belly: unknown[] = [...junk,
    { treats: 3 }, { treats: -3, poops: 2.7, shooed: 1e21, digestion: 250 }, { digestion: -0 }, { digestion: Number.NaN }, { digestion: Infinity },
    { digestion: -Infinity }, { treats: '5', poops: true, shooed: null, digestion: '50' }, { treats: 0.5, poops: 0.999, shooed: 1.0000000000000002 },
    { treats: [3], poops: { n: 2 }, digestion: [50] }, { digestion: 199.9 }, { digestion: 200 }, { digestion: 200.1 }, { digestion: -5 },
    { digestion: 1e-300, treats: Infinity, poops: -0 }, { treats: 1e300, poops: 9007199254740993, shooed: 4.5 }, [{ treats: 3 }]];
  const row = (raw: unknown, out: unknown) => (raw === undefined ? enc({ out }) : enc({ raw, out }));
  return {
    band: band.map((r) => row(r, cleanBand(r))),
    kit: kit.map((r) => row(r, cleanKit(r))),
    belly: belly.map((r) => row(r, cleanBelly(r))),
  };
}

// --- migrations -------------------------------------------------------------------------------------------------------

/** A version-1 save (the anthology dream) as the game wrote it (tests/campaign.test.ts). */
function v1Save(over: Any = {}): Any {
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

/** A version-2 save (the Fourth Crusade dream, before Level 1 was rewritten), in level 4 (tests/campaign.test.ts). */
function v2Save(over: Any = {}): Any {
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

function v1Raws(): Any[] {
  return [
    v1Save(), v1Save({ flags: {} }), v1Save({ completed: ['1.0', '1.2'] }), v1Save({ completed: [] }), v1Save({ completed: ['1.1', '1.2'] }),
    { version: 1, completed: 'nope', coins: -4, playTime: Number.NaN }, { version: 1 }, v1Save({ completed: ['1.0', '1.2', '1.3', '1.4'] }),
    v1Save({ completed: ['1.1', 5, null, '1.3', '1.1'], flags: [], coins: -0, playTime: 2186.4000000002284, savedAt: -0 }),
    v1Save({ flags: { pawOffered: 'yes', longWay: null, santinaBall: { kept: true } } }),
    v1Save({ flags: { pawOffered: true }, completed: [] }), v1Save({ flags: null, book: null, coins: '17', playTime: [5], savedAt: '1700000000000' }),
    v1Save({ book: { shards: null, remembered: ['AND A DOG DREAMS LECTURES.', 7, 'AND A DOG DREAMS LECTURES.'] } }),
    v1Save({ book: 'x' }), v1Save({ book: [] }), v1Save({ completed: ['1.4', '1.3', '1.2', '1.0'] }), v1Save({ savedAt: Infinity, coins: 1e400 }),
    // V8 throws on these (`in` on a value that is no object, `.filter` on scraps that are no array).
    v1Save({ flags: 'abc' }), v1Save({ flags: 5 }), v1Save({ flags: true }), v1Save({ flags: 1.5 }),
    v1Save({ book: { shards: 'x' } }), v1Save({ book: { shards: [], remembered: 5 } }), v1Save({ book: { remembered: {} } }),
  ];
}

function v2Raws(): Any[] {
  return [
    v2Save(), v2Save({ meters: { supervillain: 100 } }), v2Save({ completed: ['1.0', '7.9', '8.1'], meters: { supervillain: 100 } }),
    v2Save({ completed: [...V2_KEPT, '7.9', '8.1', '8.2'], book: { items: ['MERAVIGLIA, THE BOOK OF MARVELS', 'THE RAG CROSS', 'A DRAWING OF THE BOWL'] } }),
    v2Save({ completed: ['1.0', '1.1'] }), v2Save({ notice: 'dream-rewritten' }), v2Save({ notice: 'level1-rewritten' }), v2Save({ notice: 7 }),
    { version: 2, completed: 'nope', meters: { commozione: 'x', supervillain: -5 }, abilities: 7, coins: -4, playTime: Number.NaN },
    { version: 2 }, v2Save({ meters: null, flags: null, book: null }), v2Save({ meters: 'abc', flags: 'xyz', book: 'b' }),
    v2Save({ meters: [1, 2], flags: [true, 'a'], book: [] }), v2Save({ meters: { commozione: 12.5, supervillain: 99.25, grace: -0, standing: 1e21 } }),
    v2Save({ flags: { 7: 'x', b: 1, 2: 'y', a: 2 }, abilities: ['sermon', 'cross', 'knight', 3, 'KNIGHT'] }),
    v2Save({ book: { marvels: ['A', 5, 'B'], items: [null, 'MERAVIGLIA, THE BOOK OF MARVELS', 'THE RAG CROSS'], values: 'x', remembered: {}, shards: ['A CITY SEEN FROM ITS WALLS', 'OTHER'] } }),
    v2Save({ coins: '21', playTime: Infinity, savedAt: null, meters: { commozione: Infinity } }), v2Save({ completed: ['1.5', 7, '1.5', null] }),
  ];
}

function migrate(): unknown {
  const v1 = v1Raws().map((raw) => {
    try {
      return enc({ raw, result: migrateV1(clone(raw) as never) });
    } catch (e) {
      return enc({ raw, error: message(e) });
    }
  });
  const v2 = v2Raws().map((raw) => enc({ raw, result: migrateV2(clone(raw) as never) }));
  const replays: CampaignState[] = [
    newCampaign(),
    state({ completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1'], flags: { santinaBall: 'kept', pawOffered: true }, abilities: ['cross', 'knight', 'cross'], book: { marvels: ['M'], items: ['THE RAG CROSS', 'A SWORD'], values: ['V'], remembered: ['AND A DOG DREAMS LECTURES.', 'OTHER'], shards: ['A KNIGHT WHO KEPT WALKING', 'X'] } }),
    state({ completed: ['1.0', '1.3'], flags: { other: 1 } }),
    state({ completed: ['1.5'] }),
  ];
  const replay = replays.map((s) => {
    const after = clone(s);
    const result = replayLevel1(after);
    return enc({ state: s, result, after });
  });
  return { v1, v2, replay };
}

// --- load -------------------------------------------------------------------------------------------------------------

async function baseline(file: string): Promise<string> {
  const res = await fetch(`/docs/baselines/${file}`);
  const all = (await res.json()) as Any;
  return JSON.stringify(all['supervillained:story']);
}

function loads(first: string, random: string): unknown[] {
  const J = JSON.stringify;
  const v3 = newCampaign() as unknown as Any;
  v3.completed = ['1.0', '1.1', '2.1'];
  applyEffects(v3 as unknown as CampaignState, { unlock: 'knight', marvel: 'THE GALLEYS', flags: { comradeship: true } });
  const noBand = clone(v3);
  delete noBand.band;
  delete noBand.kit;
  delete noBand.belly;
  const with_ = (over: Any) => J({ ...v3, ...over });
  const cases: Array<Record<string, string>> = [
    {},
    { story: first },
    { story: random },
    { story: J(v1Save()) },
    { story: J(v1Save({ completed: ['1.0', '1.2', '1.3', '1.4'] })) },
    { story: J(v1Save()), 'story-v1-backup': J({ old: true }) },
    { story: J(v1Save()), 'story-v1-backup': 'null' },
    { story: J(v1Save({ flags: 'abc' })) },
    { story: J(v2Save()) },
    { story: J(v2Save({ notice: 'dream-rewritten' })) },
    { story: J(v2Save()), 'story-v2-backup': J([1, 2]) },
    { story: J(v3) },
    { story: J(noBand) },
    { story: with_({ band: { found: ['last-chalk', 'last-chalk', 'theremin'], radiator: 1 }, kit: { found: ['horn', 'x'] }, belly: { treats: 2.5, digestion: 300 } }) },
    { story: with_({ 7: 1, zz: 2, '01': 3, '4294967295': 4, 4294967294: 5 }) },
    { story: with_({ meters: 'ab' }) },
    { story: with_({ meters: [1, 2] }) },
    { story: with_({ meters: { sentiment: '5', resolve: 3, 3: 'x' } }) },
    { story: with_({ meters: null, flags: null, book: null }) },
    { story: with_({ flags: 'xy', book: { marvels: 'x', extra: [1] } }) },
    { story: with_({ flags: [true], book: 'abc' }) },
    { story: with_({ completed: 'nope', abilities: 7, playTime: -5, savedAt: 'x', notice: 'other', coins: '7' }) },
    { story: with_({ completed: ['1.0', 5, null], abilities: ['knight', 3], playTime: '5', savedAt: -0, notice: 'level1-rewritten' }) },
    { story: with_({ playTime: 2186.4000000002284, savedAt: 1767268800000.5, notice: 'dream-rewritten', coins: -3 }) },
    { story: with_({ version: 3.0000000000000004 }) },
    { story: J({ version: 99, completed: ['1.0', '1.1', '9.9'], meters: { resolve: 12 }, playTime: 7200 }) },
    { story: J({ completed: ['1.0'], coins: 3 }) },
    { story: J({ version: '2', completed: ['1.0'] }) },
    { story: J({ version: '3', completed: ['1.0'] }) },
    { story: J({ version: null }) },
    { story: J({ version: 3.5 }) },
    { story: J({ version: 99 }), 'story-unknown-backup': J({ first: true }) },
    { story: J({ version: 99 }), 'story-unknown-backup': 'false' },
    { story: '5' },
    { story: '"str"' },
    { story: 'true' },
    { story: 'false' },
    { story: '0' },
    { story: '""' },
    { story: '[]' },
    { story: '[{"version":3}]' },
    { story: 'null' },
    { story: '{oops' },
    { story: '' },
    { 'story-v1-backup': J(v1Save()) },
  ];
  return cases.map((before) =>
    aside(() => {
      for (const [k, v] of Object.entries(before)) localStorage.setItem(P + k, v);
      let loaded: unknown;
      let error: string | undefined;
      try {
        loaded = loadCampaign();
      } catch (e) {
        error = message(e);
      }
      return error === undefined ? enc({ before, loaded, after: items() }) : enc({ before, error, after: items() });
    }),
  );
}

function saves(): unknown[] {
  const states: Any[] = [
    newCampaign() as unknown as Any,
    { ...(newCampaign() as unknown as Any), playTime: 2186.4000000002284, coins: 12, flags: { 7: 'x', b: true, 2: 1.5 } },
    { ...(newCampaign() as unknown as Any), savedAt: 5, meters: { sentiment: 0.1 + 0.2, supervillained: 99, grace: -0, standing: 1e21 } },
  ];
  return states.map((s) =>
    aside(() => {
      const st = clone(s);
      saveCampaign(st as unknown as CampaignState);
      return enc({ state: s, text: localStorage.getItem(P + 'story') });
    }),
  );
}

// --- band and kit -----------------------------------------------------------------------------------------------------

function subset<T>(all: readonly T[], next: () => number): T[] {
  return all.filter(() => next() < 0.4);
}

function bandCases(): unknown {
  const knocks: Array<[number[], number[]]> = [[[1, 0.9, 1.1, 1], [0.2, 0.3]], [[1], []], [[...STORY.BAND.KNOCK_RATES], [...STORY.BAND.KNOCK_GAPS]],
    [[], [0.1]], [[1, 1, 1, 1, 1], [0.1]], [[2, 3], []], [[1, 2, 3, 4, 5, 6, 7], [0.1, 0.2, 0.7]]];
  const next = inputs(7);
  const merges = Array.from({ length: 30 }, () => {
    const into = newCampaign();
    for (const id of subset(BAND_IDS, next)) findInstrument(into, id as BandId);
    into.band.radiator = next() < 0.5;
    const from = { found: subset(BAND_IDS, next), radiator: next() < 0.5 };
    const start = clone(into.band);
    const added = mergeBand(into, from);
    return { into: start, from, added, after: into.band };
  });
  const kits = Array.from({ length: 30 }, () => {
    const into = newCampaign();
    for (const id of subset(KIT_IDS, next)) findPiece(into, id as KitId);
    const from = { found: subset(KIT_IDS, next) };
    const start = clone(into.kit);
    const added = mergeKit(into, from);
    return { into: start, from, added, after: into.kit };
  });
  const s = newCampaign();
  const finds = ['mail-rings', 'echo-bucket', 'echo-bucket', 'last-chalk', 'campaign-pot', 'squeak-pulley', 'silver-trumpet', 'mail-rings'].map((id) => ({
    id, result: findInstrument(s, id as BandId), found: [...s.band.found],
  }));
  const strikes = [strikeRadiator(s), strikeRadiator(s)];
  const k = newCampaign();
  const pieces = ['horn', 'pennon', 'pennon', 'seal', 'spurs', 'horn'].map((id) => ({ id, result: findPiece(k, id as KitId), found: [...k.kit.found] }));
  return enc({
    levelOf: ['3.1', '1.0', '10.2', 'x.1', '', '.5', ' 3.1', '3', '3.', '0x10.1', '1e1.2', 'Infinity.1'].map((sc) => ({ scene: sc, level: levelOf(sc) })),
    isBandId: ['echo-bucket', 'ECHO BUCKET', 3, null, '', 'mail-rings', ['echo-bucket'], 'kazoo'].map((v) => ({ v, is: isBandId(v) })),
    knocks: knocks.map(([rates, gaps]) => ({ rates, gaps, out: radiatorKnock(rates, gaps) })),
    merges,
    kits,
    finds,
    strikes,
    pieces,
    kitPieces: KIT_IDS.map((id) => kitPiece(id)),
  });
}

// --- home, costume, progression ---------------------------------------------------------------------------------------

function home(): unknown {
  const unknown = ['THE MOON', 'THE THE X', 'THEATRE', 'the moon', '', 'THE ', ' THE MOON', 'A THE B', 'THE DROMONS', 'THE GREAT SHIPS '];
  return { known: [...KNOWN_MARVELS], objects: [...KNOWN_MARVELS, ...unknown].map((m) => ({ marvel: m, object: homeObject(m) })) };
}

function costume(): unknown {
  const keys = Object.keys(CHARACTERS);
  const chapters = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 1.5, 7.5];
  const plays: Array<string | undefined> = [undefined, ...PLAY_AS];
  return enc({
    skin: dreamSkin(),
    keys,
    chapters,
    playAs: plays.map((p) => p ?? null),
    table: plays.map((p) => chapters.map((c) => keys.map((k) => (p === undefined ? dreamCostume(k, c) : dreamCostume(k, c, p as never))))),
  });
}

function progression(first: string, random: string): unknown {
  const chapters = CHAPTERS.map((ch) => ({ number: ch.number, title: ch.title, subLevels: ch.subLevels.map((s) => ({ id: s.id, title: s.title })) }));
  const ids = CHAPTERS.flatMap((c) => c.subLevels.map((s) => s.id));
  const loadText = (text: string) => aside(() => {
    localStorage.setItem(P + 'story', text);
    return loadCampaign();
  });
  const next = inputs(11);
  const states: Array<[string, CampaignState]> = [
    ['new', newCampaign()],
    ['the walk', state({ completed: ['1.0'] })],
    ['the dream begun', state({ completed: ['1.0', '1.1', '2.1'], coins: 4, playTime: 12.5, savedAt: 1767268800000 })],
    ['knight', state({ completed: ['1.0'], abilities: ['knight'] })],
    ['all done, the knight', state({ completed: [...ids], flags: { oath: 'enforced' } })],
    ['all done, the witness', state({ completed: [...ids].reverse(), flags: { oath: 'silent' } })],
    ['all but 7.3', state({ completed: ids.filter((id) => id !== '7.3') })],
    ['odd ids', state({ completed: ['2', '2.x', 'x.1', '', '10.1', '8.4'] })],
    // A damaged version-3 save keeps its completed entries and book lists as they are (loadCampaign).
    ['completed holds a number', state({ completed: ['1.0', 5, '2.1'] })],
    ['completed holds null', state({ completed: ['1.0', null] })],
    ['completed holds an object', state({ completed: [{ id: '2.1' }] })],
    ['a dream scene before the junk', state({ completed: ['2.1', 5, null] })],
    ['the knight before the junk', state({ completed: [5, null], abilities: ['knight'] })],
    ['book lists of other kinds', state({ book: { marvels: 'abc', items: 5, values: { length: 2 }, remembered: [], shards: true } })],
    ['book lists of other kinds 2', state({ book: { marvels: 'a\u{1F600}b', items: { size: 3 }, values: false, remembered: 'x', shards: ['', ''] } })],
    ['a book list null', state({ book: { marvels: [], items: [], values: null, remembered: [], shards: [] } })],
    ['loaded damaged', loadText(JSON.stringify({ ...(newCampaign() as unknown as Any), completed: ['1.0', 7], book: { marvels: 'xy', items: 3, extra: 1 } }))],
    ['level 8 only', state({ completed: ['8.1', '8.2'], abilities: ['sermon'] })],
    ['save-first', loadText(first)],
    ['save-random', loadText(random)],
    ['migrated v2', migrateV2(v2Save() as never)],
    ...Array.from({ length: 5 }, (_, k): [string, CampaignState] => [`random ${k}`, state({ completed: subset(ids, next), book: { marvels: ['A'], items: [], values: ['V', 'W'], remembered: [], shards: ['S'] } })]),
  ];
  const unknownIds = ['9.9', '', '1.0'];
  // A summary key the TS leaves undefined (`(5).length`) is null in the port's Dictionary: written as null here.
  const nullish = (o: Record<string, unknown>): Record<string, unknown> =>
    Object.fromEntries(Object.entries(o).map(([k, v]) => [k, v === undefined ? null : v]));
  const summary = (s: CampaignState): Record<string, unknown> => {
    try {
      return { summary: nullish(progressSummary(s, CHAPTERS) as unknown as Record<string, unknown>) };
    } catch (e) {
      return { error: message(e) };
    }
  };
  return enc({
    chapters,
    states: states.map(([name, s]) => ({
      name,
      state: s,
      ...summary(s),
      next: [...ids, ...unknownIds].map((id) => {
        const n = nextUnfinished(s, CHAPTERS, id);
        return n ? [n.chapter.number, n.sub.id] : null;
      }),
    })),
    ids: [...ids, ...unknownIds],
  });
}

export async function dump(): Promise<Fixture[]> {
  const first = await baseline('save-first.json');
  const random = await baseline('save-random.json');
  const S = 'src/systems/campaign/rules.ts';
  return [
    fixture(AREA, 'new_campaign', S, enc(newCampaign())),
    fixture(AREA, 'effects', S, effects()),
    fixture(AREA, 'meters', 'src/systems/campaign/rules.ts, src/content/campaign/endings.ts', meters()),
    fixture(AREA, 'clean', 'src/systems/campaign/band.ts, kit.ts, belly.ts', clean()),
    fixture(AREA, 'migrate', 'src/core/state/campaignSave.ts', migrate()),
    fixture(AREA, 'load', 'src/core/state/campaignSave.ts', loads(first, random)),
    fixture(AREA, 'save', 'src/core/state/campaignSave.ts', saves()),
    fixture(AREA, 'band', 'src/systems/campaign/band.ts, kit.ts', bandCases()),
    fixture(AREA, 'home', 'src/content/campaign/home.ts', home()),
    fixture(AREA, 'costume', 'src/systems/campaign/costumes.ts', costume()),
    fixture(AREA, 'progression', 'src/systems/campaign/progression.ts', progression(first, random)),
  ];
}
