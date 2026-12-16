/**
 * JsUrl's fixtures (godot/src/port/js_url.gd; godot/tests/unit/test_js_url.gd): what Chromium's URLSearchParams gives,
 * `new URLSearchParams(search).get(name)` (a string or null), over tricky queries: the game's debug URLs, a leading "?"
 * or none (and two), "+" and "%20", percent escapes in names and values (lower and upper case, malformed: "%", "%2",
 * "%zz"), UTF-8 escapes (valid, overlong, surrogates, truncated, stray continuation bytes), repeated names (the first
 * wins), "=" inside a value, empty pieces, names without "=", non-ASCII text as it is. No case decodes to a text that
 * starts with "d:" (the fixtures' double prefix), and none holds U+0000 ("%00": a GDScript String cannot hold it quietly).
 * - `get`: [search, name, value or null].
 */
import { fixture, type Fixture } from './_lib';

const SRC = 'URLSearchParams (Chromium)';

const SEARCHES = [
  '', '?', '??', '?&', '&&&', '?story=7.3', 'story=7.3', '??story=7.3', '?auto=1&skill=0.7&ending=knight&choice=first',
  '?skip=game&world=globe', '?world=flat', '?world=wavy', '?difficulty=crusader&difficulty=squire', '?auto=1&difficulty=crusader',
  '?art=new', '?as=sbrimbrulon', '?debug=sprites&char=zampano', '?world', '?world=', '?=x', '?=', '?world=globe=round',
  '?a+b=c+d', '?a%20b=c%20d', '?a=1+2', '?a=%2B', '?a=%2b', '?a=%', '?a=%2', '?a=%zz', '?a=%%41', '?a=%41%42%43', '?%61=x',
  '?a=%C3%A9', '?a=%c3%a9', '?a=%C3', '?a=%C3x', '?a=%FF', '?a=%80', '?a=%E2%82%AC', '?a=%E2%82', '?a=%F0%9F%98%80',
  '?a=%F0%9F%98', '?a=%ED%A0%80', '?a=%C0%AF', '?a=%E0%80%AF', '?a=%F4%90%80%80', '?a=%F8%88%80%80%80', '?a=%C2%A0x',
  '?a=é', '?a=日本', '?a=😀', '?é=1', '?a=1&a=2', '?b=1&a=2&a=3', '?a&a=2', '?a=&a=2', '?A=1&a=2', '?a=1#hash',
  '?a=1;b=2', '?a=x&&b=y', '?%26=amp', '?a=%3D', '?a==', '?a=b=c', '? a=1', '?a =1', '?a= 1', '?a=1 ', '?world=GLOBE',
  '?world=%67lobe', '?world=glo+be', '?difficulty=%20knight', '?x=%0A', '?x=\n', '?x=\t',
];
const NAMES = ['story', 'auto', 'skill', 'ending', 'choice', 'world', 'difficulty', 'art', 'as', 'debug', 'char', 'a', 'b', 'a b', 'A', '',
  'é', '&', 'x', 'skip', 'a ', ' a'];

function get(): unknown[] {
  const out: unknown[] = [];
  for (const s of SEARCHES) {
    for (const name of NAMES) {
      const v = new URLSearchParams(s).get(name);
      if (v !== null && v.startsWith('d:')) continue;
      out.push([s, name, v]);
    }
  }
  return out;
}

export function dump(): Fixture[] {
  return [fixture('jsurl', 'get', SRC, get())];
}
