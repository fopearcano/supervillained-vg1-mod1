# The chapters' skeleton, text and literals: the fixture format

Phase 07, step F. The TS side is built for all eight chapters now; each chapter phase (08: ch1, 10: ch2 and ch3, ...)
only compares. Made by `npm run godot:dump` (all areas, or `-- --only=campaign`), checked by `npm run godot:dump:check`
(always under `flock build/godot.lock`):

| Fixture | Made by | Source field |
|---|---|---|
| `godot/tests/fixtures/campaign/skeleton/<id>.json` (36: every sub-level with a script) | `scripts/godot/dump/campaign.vitest.dump.ts` (Vitest, `scripts/godot/vitest.dump.config.ts`) | the chapter's file |
| `godot/tests/fixtures/campaign/text/<id>.json` (36) | the same | the chapter's file |
| `godot/tests/fixtures/campaign/chapters.json` (the 8 chapters and their 37 sub-levels) | the same | `src/content/campaign/chapters/index.ts` |
| `godot/tests/fixtures/campaign/literals/ch<N>.json` (8) | `scripts/godot/chapter_strings.mjs` | the chapter's file |

1.0 (the Green Zone walk: `greenZone: 1`, `script: () => []`) has no script: it has its line in `chapters.json` and no
skeleton or text. Every file is `{"source": ..., "cases": [...]}` with one case to a line (run.mjs, as every fixture);
`Fixtures.load("campaign/skeleton/1.1")` reads one (it decodes the `d:` strings; a comparison can as well read the
JSON raw and compare the encoded forms). The dump's header (`campaign.vitest.dump.ts`) says the same as this page.

## 1. What is recorded

`sub.script()` is called once per sub-level with the **step factories** replaced by recorders: each factory call is
recorded, in evaluation order, with its arguments, and returns a **token** in place of a Step. GDScript evaluates a
call's arguments left to right before the call, and the elements of an array or dictionary literal in order, as JS
does, so `S` in its recording mode gives the same sequence when the chapter is ported statement for statement.

**Factory modules** (mocked: the exported functions of `src/story/` that return a `Step` built from their arguments alone;
the dump checks this list against the sources and stops on a new step builder it does not know):

| TS module | Factories (the names recorded) |
|---|---|
| `src/story/steps/dialogue.ts` | `say`, `prof`, `ask` |
| `src/story/steps/control.ts` | `call`, `fx`, `wait`, `branch`, `objective` |
| `src/story/steps/card.ts` | `card` |
| `src/story/steps/stage.ts` | `stage`, `actor`, `behave`, `remove`, `move`, `moveAsync`, `face`, `skin`, `emote` |
| `src/story/steps/effects.ts` | `sound`, `shake`, `flash` |
| `src/story/steps/carry.ts` | `carry`, `dropCarried` |
| `src/story/walk/walkStep.ts` | `walk` |
| `src/story/minigames/miniGame.ts` (re-exported by `minigames/index.ts`) | `mini` |

Their other exports are the real ones. `steps/headGear.ts` builds no Step (`putOnHeadGear`, `takeOffHeadGear` act on a
scene at run time). `actor`, `behave`, `remove` and `moveAsync` are never called by a chapter today.

**Helper modules** (not mocked: chapter content, ported with the chapters; what they call is recorded):
`src/content/campaign/chapters/helpers.ts`, `src/content/campaign/chapters/errand.ts`, `src/story/band.ts`. band.ts is a
helper although `bandWalk` returns a Step: it builds it by calling `walk`, and `bandSpot` returns walk hooks that a
script spreads into a walk's options (`...squeak` in 3.1). A call of an exported function of a helper module made
while a script is built is recorded too, as a **note**, before what it calls: what `errand()`, `lullWalk()` and
`bandSpot()` are given lives in closures (the errand's things, foes and fight, the preacher's noise, the band's hint),
and the note keeps it. The notes made today: `errand` 13, `followLeader` 7, `bandSpot` 6, `bandWalk` 4, `lullWalk` 3,
`blockGap` 2, `sounder` 2. A port records a note with one line at the top of the ported helper. A comparison that
leaves the notes out drops the `"h"` records: nothing else moves (notes take no token number).

Not recorded: anything a closure builds when it runs (`call((ctx) => ctx.insert([say(...)]))`, a walk's `caught`, the
steps `errand()` inserts at run time): only the literals (section 4) see that text.

## 2. Skeleton: `campaign/skeleton/<id>`

`cases` is a list, one record to a line, in evaluation order:

```
{"t": <token>, "f": "<factory's TS name>", "a": [<arguments>]}   a factory call; t counts this build's factory calls from 0
{"h": "<helper's TS name>", "a": [<arguments>]}                 a helper's note (no token)
{"script": <the value script() returned>}                       the last line: a list of "<ref:t>"
```

**Arguments**: the function's parameters in their TS order, one entry each, whatever the call passed. A parameter with
a default that got `undefined` (not passed, or passed undefined: JS applies the default then) is recorded with the
default's value: `card('X')` is `["X", "", {}]`, `move('zampano', p)` is `["zampano", {...}, "d:4003333333333333",
false]`, the note of `sounder('...RATTLE...', '#b8b8c8')` is `["...RATTLE...", "#b8b8c8", "d:3ff999999999999a"]` (its
`every` is `STORY.HEAR_EVERY`, 1.6): what a GDScript function with the same defaults has. An optional parameter without a default that got nothing is `"<undefined>"`. More arguments
than parameters stop the dump. Parameters and defaults are read from the TS sources (oxc), so they cannot drift.

**Encoding** (each argument when the call is made; a dictionary the script changes afterwards does not matter):

| Value | Recorded as |
|---|---|
| string | itself (a real string that looks like a marker below stops the dump) |
| `true`, `false`, `null` | themselves (no `null` is recorded today) |
| number | a safe integer, not -0: a JSON number; any other double: `"d:<16 hex digits>"`, its IEEE-754 bits (`_lib.ts` `d`). The GDScript recorder writes a `float` with an integral value within 2^53 as the integer too, so `2` and `2.0` agree |
| `undefined` | `"<undefined>"`, a key whose value is undefined kept in its place |
| a token | `"<ref:t>"` |
| a function | `"<fn:<key>>"` when it is the value of an object's key (`"<fn:onUpdate>"`, `"<fn:pilot>"`), `"<fn>"` anywhere else (an argument itself, an array's element) |
| an array | its elements, in order |
| a plain object | its own enumerable keys **in their order** |
| a class instance | `{"<obj>": "<constructor name>", ...its own enumerable fields}` (none occurs today) |

A getter or setter, a symbol key, an integer-like key (JS lists those first whatever the source's order), a Map, a
Set, a typed array, a cycle, a bigint or a symbol stops the dump; none occurs. A token is opaque: a script that reads,
writes, enumerates or spreads a token while it is built stops the dump (none does).

**Math.random** is the harness's stream seeded with 1 during each build. Three builds draw once, `lullWalk`'s first
phase: 2.2, 3.3, 7.8. The skeleton does not depend on it; the port's `lull_walk` must draw there too for the traces.

**Every double recorded is written as a literal somewhere in the TS** (`src/content`, `src/config`, `src/story`; checked
when the fixtures were made): no argument is computed with `Math.*` at build time, so the bits compare exactly.

Example (1.1, first lines):

```
{"t":0,"f":"stage","a":["neighborhood",[{"name":"watson","who":"watson","at":{"x":"d:4012000000000000","y":"d:4033666666666666"},"face":"NW"}],{"skin":"plain","at":{"x":"d:400c000000000000","y":"d:4032800000000000"},"face":"E"}]}
{"t":1,"f":"call","a":["<fn>"]}
{"t":2,"f":"card","a":["","AFTER THE WALK, ON THE LAWN, HE DOZES OFF...",{"color":"#4dff5a","seconds":"d:3ffccccccccccccd","dim":"d:3feccccccccccccd"}]}
...
{"script":["<ref:0>","<ref:1>","<ref:2>", ...]}
```

## 3. Text: `campaign/text/<id>` and `campaign/chapters`

**Text** is every player-facing string of the skeleton, one entry to a line, each an array `[kind, ...strings]`,
derived from the skeleton alone: a port whose skeleton matches has the same text, so a Godot test may compare only the
skeleton, or derive the text from its records the same way. Markers (`"<undefined>"`, `"<fn...>"`) are never text.

Order: the script's tree, depth first. The script's tokens in order; at a token, first the text of the notes recorded
just before it (those between the previous factory call and it, in order), then its own entries, its arguments read in
order, a `"<ref:t>"` met in them visited where it stands (an ask option's `then` after its label, a branch's two
arms). Then the tokens no tree reaches, in record order; then the notes after the last factory call. Today every token
is reached exactly once and every note comes before a factory call.

| Record | Entries |
|---|---|
| `say` | `["say", speaker, text]`; `opts.fx`: the effects' entries |
| `prof` | `["say", "professor", text]` |
| `ask` | `["ask", speaker, prompt]`, then per option, by its keys: `label` `["option", label]`, `locked` `["locked", text]`, `saysInstead` `["saysInstead", text]`, `effects` (entries), `then` (visited) |
| `card` | `["card", big, small]`, or `["card", big, small, above]` with `opts.above` |
| `objective`, `carry` | `["objective", text]`, `["carry", text]` |
| `fx` | the effects' entries |
| `mini` | the effects' entries of `opts`' values in its key order (`won`, `rough`, `lost`) |
| `walk`, by its keys | `objective`, `action`, `counter`: `[key, text]`; `goal.label` `["goal", label]`; each pickup `["pickup", label, text]` (the ones it has) and its effects; `caughtText` `["caught", text]`; `pace.broken` `["broken", title, text]`; `thirst.mirage` `["mirage", text]`; `fight` (below) |
| fight, by its keys | `routLines` `["rout", ...lines]`; `knockedText` `["knocked", text]`; `swordCostText` `["swordCost", text]`; `swordCost` (effects); `cutOffLines` `["cutOff", ...]`; `trickLines`, `tollLines` `["trick", ...values]`, `["toll", ...values]` in key order |
| effects, by their keys | `marvel` `["marvel", name]` (each, for a list); `item`, `value`, `remembered`, `shard`: `[key, text]`; numbers, `flags`, `unlock` are not text |
| note `errand(def)` | `objective`, `counter` as a walk's; each thing `["thing", label]` and its effects; `fight`; `walk` (as a walk's options) |
| note `lullWalk(o)` | `["noise", ...lines]`, `["noiseLabel", s]`, `["drowned", s]`, `["actText", s]` (its objective and action are its walk's) |
| note `bandSpot(def)` | `["hint", s]` |
| note `sounder(text, ...)` | `["heard", text]` |
| anything else | only the tokens met in it are visited |

**Chapters** (`campaign/chapters`): one line per chapter, its `ChapterDef` encoded as arguments are, keys in the TS
literal's order (`number`, `title`, `menuTitle` where set, `intro`, `cast`, `theme`, `music`, `raiders` where set,
`professor`), with `subLevels` the list of its sub-levels' ids; then one line per sub-level, every chapter in order: its
`SubLevelDef`'s keys in order (`id`, `title`, `happens`, `source`, `greenZone` where set), `script` left out. Titles
are stored mixed case (`"The Greenzone"`), as in the TS. A port that holds these in classes compares them key by key.

## 4. Literals: `campaign/literals/ch<N>`

Every string literal and template part of `src/content/campaign/chapters/ch<N>.ts`, in source order (oxc's
`parseSync`, sorted by offset, so a template's parts and the literals inside its substitutions interleave as in the
text), kept when it matches `\p{Lu}` and not `\p{Ll}` (Unicode upper and lower case letters; PCRE2, Godot's RegEx, has
the same classes). String literals inside TypeScript types are left out (none is uppercase today), and comments are
not literals. An entry is `[line, kind, text]`:
- `line`: the 1-based source line where the literal or the part starts (for messages only);
- `kind`: `"s"` a string literal (`'...'`, `"..."`), `"t"` a part of a template literal: the text between the backtick
  and a `${`, between two substitutions, or after the last one (`` `${lost} SACKS WENT TO THE SHIPS. WE SWORE. THEY DID
  NOT.` `` gives `" SACKS WENT TO THE SHIPS. WE SWORE. THEY DID NOT."`); a template with no substitution is one part;
- `text`: the value with its escapes resolved (oxc's `value`; a part's `cooked`): `\'` is `'`, `\n` a newline, `\\` a
  backslash, `\u{...}` the character; JSON escapes it again in the file (`"SUPER\nVILLAINED"`).

Counts today: ch1 189, ch2 138, ch3 160, ch4 103, ch5 160, ch6 110, ch7 404, ch8 176. The Godot side (its tokenizer
reads `ch<N>.gd`'s literals, decoding GDScript's escapes, and `&"..."`, `^"..."`, `"""..."""` and raw strings if the
port uses them) checks the list is there in order. A suggested rule: a cursor (literal, offset) moves forward; each
entry is looked for from the cursor, in the rest of the current literal and then in the following ones, as a substring
(a `"t"` part, or an `"s"` the port formats, sits inside a longer literal: `"HE CANNOT WAKE UP YET. SUPERVILLAINED
%d: %d SHORT OF %d. ..."` holds three parts of ch7's template); found, the cursor moves past it.

## 5. What the GDScript side must know

- **Names.** Records hold the TS names. `call` is a method of every Godot Object: the GDScript factory is `S.call_fn`
  and records `"call"`. The camelCase factories and helpers are snake_case in GDScript and still record their TS names:
  `moveAsync` (`move_async`), `dropCarried` (`drop_carried`), notes `followLeader`, `lullWalk`, `blockGap`, `bandSpot`,
  `bandWalk` (`follow_leader`, ...). No other factory name clashes with a Godot Object method, a global function or a
  keyword.
- **Tokens.** In recording mode a factory returns a token the port can put where a Step goes (`Array[Step]`: a small
  Step subclass holding `t`); the recorder writes it as `"<ref:t>"`. Count `t` per build from 0, factory calls only.
- **Defaults.** The GDScript factories and helpers take the TS defaults (`card(big, small := "", opts := {})`,
  `move(..., speed := 2.4, run := false)`, `shake(amount := 4.0)`, `flash(color := 0xffffff)`, `emote(name, anim :=
  "bark")`, `branch(cond, yes, no := [])`, `stage(map, actors := [], opts := {})`, `mini(factory, opts := {})`,
  `say(speaker, text, opts := {})`, `sounder(text, color := C.cyan, every := STORY.HEAR_EVERY)`) and record every
  parameter.
- **Undefined.** 56 values, all from the helpers' walk options: `followLeader` passes `action`, `onAction`, `pickups`,
  `caught`, `caughtText`, `caughtBack`, `noRun` straight on (undefined when its caller gave none), and `bandWalk` passes
  `noRun`, `speed`, `forage` (and `onAction` for a BARK) the same way. The port's `o.get("action")` gives null: a
  comparison takes `"<undefined>"` in the fixture for `null` in the port's record. No `null` is recorded anywhere in the
  TS fixtures, so that rule cannot hide a difference. The keys stay in their place: write them in the port.
- **Key order** matters: write each dictionary's keys in the TS literal's order. Spreads: JS `{...a, ...b}` keeps a key
  `b` overwrites at its place in `a` and appends the new ones, as GDScript's `a.merged(b, true)` does. The spreads that
  reach a record: 3.1's `...squeak` (the bandSpot hooks `onPerform`, `onUpdate` appended to the walk's options);
  `lullWalk`'s `...(o.forage === false ? { forage: false } : {})` (the key between `need` and `pilot` only when false:
  3.3); ch4's `{ ...TRICK_LINES, yuck: ... }`; ch7's `{ ...TOLL_LINES, stopped, foiled }`, `{ ...PLUNDER_THINGS[3],
  count, area }`, `...PLUNDER_THINGS.map(...)` and 7.9's `errand({ ...ASHES_ERRAND, walk: { ...ASHES_ERRAND.walk,
  ...race.walk() } })` (the SackRace's hooks: `onUpdate`, `onPerform`, `onBlow`, `onKnockedDown`, `doneWhen`,
  `pointer`, `pilot`). Lists spread into lists (`[...VENICE_PLACES.LEAD, '7']`) record their values only.
- **Numbers**: encode as `_lib.ts` `d` does (`JsNumber`'s bits for a non-integer); compare element by element (`[1] ==
  [1.0]` is false in GDScript), or the encoded strings.
- **Functions**: any Callable is `"<fn:<key>>"` as a dictionary's value, else `"<fn>"`; an empty `Callable()` (a port
  holding an absent hook so) records as null, the TS's undefined, and compares with the fixtures' `"<undefined>"`
  (found by the phase 07 review of `S`). So `mini(parade, ...)` and
  `mini(rowing, ...)` are both `["<fn>", {...}]`, and the mini-games built in factories (`mini(() => new BoatGame({...}))`)
  show neither the game nor its options: the literals check sees their text, the traces their play.
- **What the skeleton cannot see**: steps and text built inside closures at run time (ch3's cook, 8.4's drawings with
  their `locked` lines, every `ctx.insert([...])`), the mini-games' options, the helpers' and errands' run-time steps.
  The literals cover the text; the traces cover the rest.
- **Literals in GDScript**: Godot 4.8 accepts a line break inside a one-line string (measured in phase 07); the
  tokenizer of `test_chapter_scripts.gd` keeps it and counts its line. Raw strings resolve nothing, but a backslash
  before the quote or another backslash is kept with it (`tests/samples/literals_sample.gd` proves every kind).
- **Hard shapes found**: no getter, no symbol key, no class instance, no integer-like key, no `null`, no -0 or NaN in any
  record. The SackRace of 7.9 is built at build time (`new SackRace(ASHES_SACKS)`) but reaches the records only through
  its `walk()` hooks in the errand's note.
