/**
 * Settings', records' and coins' fixtures (godot/src/core/state/settings.gd, records.gd, storage.gd;
 * godot/tests/unit/test_settings.gd), computed in the harness's Chromium with the real src/core/state/settings.ts and
 * records.ts over the page's localStorage (the items the game owns are kept aside while the dump runs and put back
 * after).
 * - `load`: {raw, loaded, saved} for each saved settings text `raw` (null: no item): what loadSettings() makes of it
 *   (`loaded`, the Settings object encoded with `enc`) and the JSON text saveSettings writes of that (`saved`). The texts:
 *   valid saves, the legacy `volume`, RUN on HOLD with and without runDefaultV2, text that is no JSON, JSON that is no
 *   object, every field with every wrong type, unknown values, numbers with long fractions, levels and lives out of
 *   range (negative, huge, Infinity from 1e400, halves of Math.round), missing fields, junk nested in controls.
 * - `records`: {records, coins, ops, end}: the items to start with (texts, or null for none), the calls in order with
 *   their results (["saveRecord", id, rec, result], ["bestFor", id, result], ["loadRecords", result],
 *   ["loadCoins", result], ["addCoins", n, result]) and the items' texts at the end.
 */
import { addCoins, bestFor, loadCoins, loadRecords, saveRecord, type LevelRecord } from '../../../src/core/state/records';
import { loadSettings, saveSettings } from '../../../src/core/state/settings';
import { d, enc, fixture, type Fixture } from './_lib';

const SETTINGS = 'supervillained:settings';
const RECORDS = 'supervillained:records';
const COINS = 'supervillained:coins';

/** Runs fn with the game's items set aside, and puts them back after. */
function aside<T>(fn: () => T): T {
  const keys = [SETTINGS, RECORDS, COINS];
  const saved = keys.map((k) => localStorage.getItem(k));
  try {
    return fn();
  } finally {
    keys.forEach((k, i) => (saved[i] === null ? localStorage.removeItem(k) : localStorage.setItem(k, saved[i]!)));
  }
}

function put(key: string, text: string | null): void {
  if (text === null) localStorage.removeItem(key);
  else localStorage.setItem(key, text);
}

const J = JSON.stringify;
const CONTROLS = { swipeUp: 'bark', swipeDown: 'off', doubleTap: 'switch', run: 'toggle', switcher: false, hand: 'left' };
const FULL = { muted: true, music: 0.25, sounds: 1, textSpeed: 'fast', difficulty: 'crusader', lives: 5, controls: CONTROLS, newArt: false, world: 'globe', landscape: false, runDefaultV2: true };
const JUNK: unknown[] = [null, true, false, 0, -1, 1.5, 'x', '', [], {}, [1], { a: 1 }, 'hold', 'left', 'globe', 'knight', 'slow'];
const FIELDS = ['muted', 'music', 'sounds', 'volume', 'textSpeed', 'difficulty', 'lives', 'controls', 'newArt', 'world', 'landscape', 'runDefaultV2'];
const CONTROL_FIELDS = ['swipeUp', 'swipeDown', 'doubleTap', 'run', 'switcher', 'hand'];
const NUMBERS = ['0.30000000000000004', '0.3333333333333333', '0.6666666666666666', '0.7000000000000001', '1e-7', '5e-324', '-0', '1e308', '1e400',
  '-1e400', '2.5', '3.5', '-2.5', '8.5', '9.4999', '9.5', '1e21', '0.005', '0.004999', '1E0', '0.5e1', '123456789012345678901234567890', '0.1', '0.7',
  '1.0000000000000002', '0.9999999999999999', '42', '-3', '2.4999999999999996'];

function raws(): (string | null)[] {
  const out: (string | null)[] = [null, '{}', J(FULL), J({ ...FULL, controls: { ...CONTROLS, run: 'hold' } })];
  // The legacy VOLUME, and RUN on HOLD saved before runDefaultV2.
  out.push(J({ muted: false, volume: 0.5, textSpeed: 'slow', lives: 3, controls: { swipeUp: 'sword', swipeDown: 'shield', doubleTap: 'bark', run: 'hold', switcher: true, hand: 'left' } }));
  out.push(J({ volume: 3 }), J({ volume: 0.25, music: 0 }), J({ volume: 'max', music: null, sounds: 7 }), J({ music: 'loud', sounds: -2 }));
  out.push(J({ controls: { run: 'hold' } }), J({ controls: { run: 'hold' }, runDefaultV2: true }), J({ controls: { run: 'hold' }, runDefaultV2: 'yes' }),
    J({ controls: { run: 'hold' }, runDefaultV2: false }), J({ controls: { run: 'hold' }, runDefaultV2: 1 }), J({ controls: { run: 'toggle' } }));
  // No JSON, and JSON that is no object.
  out.push('{not json', '', ' ', 'undefined', 'NaN', '{"a":1,}', '[1,]', '01', '{"muted":true} x', '\u000b{}', 'nul', '{"muted": tru}', '{"muted":true',
    'null', '0.5', '"loud"', '[1, 2]', 'true', '[]', '[{"muted":true}]', '"{\\"muted\\":true}"', '{"muted":true,"muted":false}');
  // Every field with every wrong type, and the controls' fields.
  for (const f of FIELDS) for (const v of JUNK) out.push(J({ [f]: v }));
  for (const f of CONTROL_FIELDS) for (const v of JUNK) out.push(J({ controls: { ...CONTROLS, [f]: v } }));
  // Unknown values.
  out.push(J({ textSpeed: 'warp', difficulty: 'page', world: 'round', newArt: 'yes', landscape: 'no', art: 'new' }));
  out.push(J({ controls: { swipeUp: 'laser', swipeDown: 'run', run: 'sometimes', switcher: 'yes', hand: 'both' } }));
  out.push(J({ controls: { swipeUp: 'SWORD', hand: 'LEFT', run: 'Stick ' } }));
  // Numbers with long fractions, out of range, written in every form.
  for (const n of NUMBERS) {
    out.push(`{"music":${n},"sounds":${n},"lives":${n}}`, `{"volume":${n}}`);
  }
  for (const n of [-5, 0, 1, 2, 2.4, 2.5, 2.6, 3.5, 4.5, 8.4999, 8.5, 9, 9.5, 10, 1000, -0.5, 1e9]) out.push(J({ lives: n }));
  // Junk nested in controls.
  out.push(J({ controls: { swipeUp: { swipeUp: 'bark' }, swipeDown: ['off'], run: ['hold'], switcher: [true], hand: { left: true } } }));
  out.push(J({ controls: [CONTROLS] }), J({ controls: 'left' }), J({ controls: { controls: CONTROLS } }));
  out.push('{"controls":{"run":"hold","run":"toggle"}}', '{"controls":{"hand":"left","extra":{"deep":[1,[2,[3]]]}}}');
  // Extra keys a save may carry (dropped by the next save).
  out.push(J({ ...FULL, volume: 0.1, art: 'old', extra: [1, 2, 3] }));
  return out;
}

function loads(): unknown[] {
  return aside(() =>
    raws().map((raw) => {
      put(SETTINGS, raw);
      const s = loadSettings();
      saveSettings(s);
      return { raw, loaded: enc(s), saved: localStorage.getItem(SETTINGS) };
    }),
  );
}

type Op = ['saveRecord', string, LevelRecord] | ['bestFor', string] | ['loadRecords'] | ['loadCoins'] | ['addCoins', number];

const rec = (score: number, stars: number, time: number): LevelRecord => ({ score, stars, time });

const SEQS: { records: string | null; coins: string | null; ops: Op[] }[] = [
  {
    records: null,
    coins: null,
    ops: [['saveRecord', 'l1', rec(1000, 3, 120)], ['saveRecord', 'l1', rec(800, 4.5, 100)], ['bestFor', 'l1'], ['saveRecord', 'l1', rec(1500, 2, 200)],
      ['bestFor', 'l1'], ['bestFor', 'nope'], ['loadRecords'], ['loadCoins'], ['addCoins', 5], ['addCoins', 10], ['loadCoins']],
  },
  {
    records: J({ level1: rec(100, 1, 50.25) }),
    coins: '7',
    ops: [['saveRecord', 'level1', rec(100, 1, 50.25)], ['saveRecord', 'level1', rec(100.5, 0.5, 60)], ['saveRecord', 'level2', rec(0, 0, 0)],
      ['saveRecord', 'level2', rec(-5, -1, -2)], ['loadRecords'], ['addCoins', 2.7], ['addCoins', -1.5], ['addCoins', -0], ['addCoins', 0.999],
      ['addCoins', NaN], ['loadCoins'], ['addCoins', 3]],
  },
  { records: null, coins: '5.5', ops: [['loadCoins'], ['addCoins', 1], ['addCoins', 1e20], ['loadCoins'], ['addCoins', Infinity], ['loadCoins']] },
  { records: null, coins: '"lots"', ops: [['loadCoins'], ['addCoins', 1]] },
  { records: null, coins: '-3', ops: [['loadCoins'], ['addCoins', 4]] },
  { records: null, coins: 'null', ops: [['loadCoins']] },
  { records: null, coins: '1e400', ops: [['loadCoins'], ['addCoins', 2]] },
  { records: null, coins: '[5]', ops: [['loadCoins']] },
  { records: null, coins: 'true', ops: [['loadCoins']] },
  { records: null, coins: '{bad', ops: [['loadCoins'], ['addCoins', 0.5]] },
  { records: null, coins: '0.30000000000000004', ops: [['loadCoins'], ['addCoins', 1]] },
  // Broken records: texts that are no object, objects with odd entries and fields.
  { records: '{bad', coins: null, ops: [['bestFor', 'l1'], ['loadRecords'], ['saveRecord', 'l1', rec(1, 1, 1)], ['loadRecords']] },
  { records: 'null', coins: null, ops: [['bestFor', 'l1'], ['saveRecord', 'l1', rec(1, 1, 1)]] },
  { records: '5', coins: null, ops: [['loadRecords'], ['saveRecord', 'l1', rec(1, 1, 1)]] },
  { records: '"str"', coins: null, ops: [['saveRecord', 'l1', rec(1, 1, 1)]] },
  { records: '[1,2]', coins: null, ops: [['bestFor', 'l1'], ['bestFor', '0'], ['bestFor', '1'], ['bestFor', '5'], ['saveRecord', 'l1', rec(9, 9, 9)],
      ['saveRecord', '1', rec(3, 2, 1)], ['saveRecord', '4', rec(5, 5, 5)], ['bestFor', '4']] },
  {
    records: J({ l1: {}, l2: { score: null, stars: null, time: null }, l3: { score: 'abc', stars: ' 12 ', time: '0x10' }, l4: { score: '1e3', stars: '', time: 'Infinity' },
      l5: { score: [3], stars: [], time: [[4]] }, l6: { score: ['5'], stars: [null], time: { a: 1 } }, l7: { score: true, stars: false, time: '-0x5' },
      l8: { score: '+5', stars: '.5', time: '5.' }, l9: { score: '1_0', stars: ' 7\n', time: '-Infinity' }, l10: { score: 50 } }),
    coins: null,
    ops: [['saveRecord', 'l1', rec(10, 1, 30)], ['saveRecord', 'l2', rec(10, 1, 30)], ['saveRecord', 'l3', rec(10, 1, 30)], ['saveRecord', 'l4', rec(10, 1, 30)],
      ['saveRecord', 'l5', rec(10, 1, 30)], ['saveRecord', 'l6', rec(10, 1, 30)], ['saveRecord', 'l7', rec(10, 1, 30)], ['saveRecord', 'l8', rec(10, 1, 30)],
      ['saveRecord', 'l9', rec(10, 1, 30)], ['saveRecord', 'l10', rec(10, 1, 30)], ['saveRecord', 'l10', rec(60, 2, NaN)], ['loadRecords']],
  },
  {
    records: J({ a: 5, b: 'x', c: 0, d: '', e: null, f: [7], g: true, h: false, i: [], j: 'yes' }),
    coins: null,
    ops: [['bestFor', 'a'], ['bestFor', 'b'], ['bestFor', 'f'], ['saveRecord', 'a', rec(1, 2, 3)], ['saveRecord', 'b', rec(1, 2, 3)], ['saveRecord', 'c', rec(1, 2, 3)],
      ['saveRecord', 'd', rec(1, 2, 3)], ['saveRecord', 'e', rec(1, 2, 3)], ['saveRecord', 'f', rec(1, 2, 3)], ['saveRecord', 'g', rec(1, 2, 3)],
      ['saveRecord', 'h', rec(1, 2, 3)], ['saveRecord', 'i', rec(1, 2, 3)], ['saveRecord', 'j', rec(1, 2, 3)], ['loadRecords']],
  },
  {
    records: '{"l1":{"score":1,"stars":1,"time":1},"b":1,"2":{"score":5,"stars":1,"time":2}}',
    coins: null,
    ops: [['saveRecord', '0', rec(1, 1, 1)], ['saveRecord', 'a', rec(2, 2, 2)], ['saveRecord', '2', rec(6, 1, 1)], ['loadRecords']],
  },
];

function records(): unknown[] {
  return aside(() =>
    SEQS.map((seq) => {
      put(RECORDS, seq.records);
      put(COINS, seq.coins);
      const ops = seq.ops.map((op) => {
        switch (op[0]) {
          case 'saveRecord':
            return ['saveRecord', op[1], enc(op[2]), saveRecord(op[1], op[2])];
          case 'bestFor':
            return ['bestFor', op[1], enc(bestFor(op[1]) ?? null)];
          case 'loadRecords':
            return ['loadRecords', enc(loadRecords())];
          case 'loadCoins':
            return ['loadCoins', d(loadCoins())];
          case 'addCoins':
            return ['addCoins', d(op[1]), d(addCoins(op[1]))];
        }
      });
      return { records: seq.records, coins: seq.coins, ops, end: { records: localStorage.getItem(RECORDS), coins: localStorage.getItem(COINS) } };
    }),
  );
}

export function dump(): Fixture[] {
  return [fixture('settings', 'load', 'src/core/state/settings.ts', loads()), fixture('settings', 'records', 'src/core/state/records.ts', records())];
}
