/**
 * JsJson's fixtures (godot/src/port/js_json.gd; godot/tests/unit/test_js_json.gd): what Chromium's JSON.stringify and
 * JSON.parse give.
 * - `stringify`: [value, JSON.stringify(value)] over numbers (integers up to 2^53 and past it, -0, short and long
 *   fractions, tiny and huge magnitudes, subnormals, NaN and the infinities), strings (quotes, backslashes, every
 *   control character, non-ASCII, U+2028), booleans, null, arrays and objects (nested, empty, keys that need escapes, keys
 *   that are array indices: JS writes those first, ascending), and random doubles over every magnitude. The value is
 *   encoded with `enc` (numbers as `d`), so Godot rebuilds the same doubles; key order in the fixture is JS's.
 * - `parse`: [text, ok, value]: JSON.parse(text) (ok true, the value encoded with `enc`) or its SyntaxError (ok false,
 *   value null), over valid texts, numbers in every form, escapes, and what JSON.parse refuses but Godot's own JSON
 *   takes (leading zeros, trailing commas, "1.", raw control characters in strings, other white space).
 * No string in either starts with "d:" (the fixtures' double prefix), and none holds U+0000 (a GDScript String ends there).
 */
import { enc, fixture, inputs, type Fixture } from './_lib';

const SRC = 'JSON.stringify and JSON.parse (Chromium)';

function numbers(): number[] {
  const r = inputs(77);
  const xs = [
    0, -0, 1, -1, 2, 3, 42, 100, 255, 1000, 65536, 2 ** 31, 2 ** 32, 2 ** 53, -(2 ** 53), 2 ** 53 + 2, 2 ** 60, 2 ** 64, 1e15, 1e16, 1e20,
    1e21, 1e22, 1e23, 1.5e21, 123456789012345680000, 0.5, 0.25, 0.1, 0.2, 0.3, 0.7, 0.1 + 0.2, 1 / 3, 2 / 3, 0.70000001, 123.456, -123.456,
    1e-6, 1e-7, 1.5e-7, 9.999999e-7, 0.000001234, 1e-300, 1e300, 5e-324, 2.2250738585072014e-308, 2.225073858507201e-308,
    1.7976931348623157e308, Number.EPSILON, Math.PI, Math.E, 4.35, 0.07, 1 / 60, 8.64e15, 1e-5, 12345.6789, NaN, Infinity, -Infinity,
  ];
  for (let k = 0; k < 400; k++) {
    const e = Math.floor(r() * 60) - 30;
    xs.push((r() - 0.5) * 2 * 10 ** e);
  }
  for (let k = 0; k < 100; k++) xs.push(Math.floor((r() - 0.5) * 2 ** 53));
  for (let k = 0; k < 50; k++) xs.push(Math.floor(r() * 1000) / 1000);
  return xs;
}

function strings(): string[] {
  const out = ['', 'a', 'HELLO WORLD', 'quote " here', 'back \\ slash', 'slash / here', 'tab\there', 'line\nbreak', 'cr\rhere',
    'bell\u0007', 'soh\u0001x', 'vt\u000b', 'ff\u000c', 'bs\u0008', 'us\u001f', 'del\u007f', 'é', 'naïve café', '日本語', '😀 emoji',
    '  ', ' nbsp', '{"json":"inside"}', 'supervillained:settings'];
  let all = '';
  for (let c = 1; c < 32; c++) all += String.fromCharCode(c);
  out.push(all);
  return out;
}

function values(): unknown[] {
  const vals: unknown[] = [null, true, false];
  for (const x of numbers()) vals.push(x);
  for (const s of strings()) vals.push(s);
  vals.push([], {}, [1, 2, 3], [0.5, 'x', null, true, [], {}], [[[[1]]]], [NaN, Infinity, -0]);
  vals.push({ a: 1, b: [1, 2], c: { d: 'e' } });
  vals.push({ muted: true, music: 0.25, sounds: 1, textSpeed: 'fast', difficulty: 'crusader', lives: 5, controls: { swipeUp: 'sword', swipeDown: 'shield', doubleTap: 'bark', run: 'stick', switcher: true, hand: 'right' }, newArt: true, world: 'globe', landscape: false, runDefaultV2: true });
  vals.push({ b: 1, 2: 'two', a: 3, 0: 'zero', 10: 'ten', '01': 'not an index', '-1': 'nor this', 4294967294: 'last index', 4294967295: 'not an index' });
  vals.push({ 'key "quoted"': 1, 'back\\slash': 2, 'new\nline': 3, '': 4, 'é': 5 });
  vals.push({ nan: NaN, inf: Infinity, neg: -Infinity, zero: -0, tiny: 5e-324 });
  vals.push({ level1: { score: 1000, stars: 4.5, time: 100 }, level2: { score: 0, stars: 0, time: 0.016666666666666666 } });
  return vals.map((v) => [enc(v), JSON.stringify(v)]);
}

const PARSE = [
  '0', '-0', '1', '-1', '0.5', '-0.5', '1e2', '1E2', '1e+2', '1e-2', '1.5e300', '1e400', '-1e400', '1e-400', '5e-324', '2.4703282292062328e-324',
  '0.30000000000000004', '0.1', '0.7', '123456789012345678901234567890', '9007199254740993', '9007199254740992', '1e23', '8.98846567431158e307',
  '2.2250738585072011e-308', '0.000001', '1.7976931348623157e308', '1.7976931348623159e308',
  'true', 'false', 'null', '"x"', '""', '"\\u00e9"', '"\\u00E9"', '"\\ud83d\\ude00"', '"\\"\\\\\\/\\b\\f\\n\\r\\t"', '"a\\u0001b"',
  '[]', '{}', '[1,2,3]', ' [ 1 , 2 ] ', '\t\n\r {"a" : 1}\n', '{"a":1,"b":{"c":[true,false,null]}}', '{"a":1,"a":2}', '{"b":1,"a":2,"b":3}',
  '{"b":1,"2":2,"a":3,"0":0,"10":10,"01":1,"4294967295":5,"4294967294":4}', '[[[[[[[[[[[[[[[[[[[[1]]]]]]]]]]]]]]]]]]]]',
  '{"muted":true,"music":0.25,"sounds":1,"textSpeed":"fast","lives":5}',
  // Refused by JSON.parse.
  '', ' ', '01', '-01', '00', '1.', '.5', '+1', '-', '1e', '1e+', '0x10', 'NaN', 'Infinity', '-Infinity', '[1,]', '{"a":1,}', '[,1]', '{,}',
  '{"a" 1}', '{a:1}', "{'a':1}", "'x'", '"abc', '"a\tb"', '"a\nb"', '"\\x"', '"\\u12"', '"\\u12G4"', '{} x', '1 2', '[1] [2]', 'tru', 'nul',
  'True', 'undefined', '\u000b5', ' 5', '﻿5', '[1]\u000b', '{not json', '[', ']', '{', '}', '[1', '{"a":', '{"a"}', '"\\', '1_000',
];

function parses(): unknown[] {
  return PARSE.map((text) => {
    try {
      return [text, true, enc(JSON.parse(text))];
    } catch {
      return [text, false, null];
    }
  });
}

export function dump(): Fixture[] {
  // A check that the corpus keeps clear of the fixtures' double prefix.
  for (const s of [...strings(), ...PARSE]) if (s.startsWith('d:')) throw new Error(`jsjson: "${s}" starts with d:`);
  return [fixture('jsjson', 'stringify', SRC, values()), fixture('jsjson', 'parse', SRC, parses())];
}

