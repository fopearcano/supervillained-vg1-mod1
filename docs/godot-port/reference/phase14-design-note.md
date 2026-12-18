# Phase 14 design note (shared representations; every agent of this phase follows it)

Read first: docs/godot-port/phases/14-level-8-campaign.md, godot/CLAUDE.md (the porting rules, to the letter: every
`Math.round` is `JsMath.round`, every `Math.*` is `JsMath.*` (`Math.abs` is `absf`, `Math.max`/`min` `JsMath.max`/`min`
where a NaN or a signed zero can reach, else `maxf`/`minf`), `Math.floor` for an index `floori` else `floorf`, `%` on
floats `JsMath.rem`, every `.sort` `StableSort.sort`, every `Math.random()` `SvRandom.random()` at the same place, number
text as the TS writes it (`${n}` of a number: `JsJson.number_text`), no `Vector2` in logic, typed everything, `## Port
of src/<path>.ts` on top), docs/godot-port/phases/COMMON.md ("Method"), and the notes of the phases this one builds on:
`reference/phase08-design-note.md` (Dictionaries for the TS's object literals; the walk's hooks; reference cycles),
`reference/phase10-design-note.md` (fights, errands, the band; the lock and command rules; mutation checks),
`reference/phase13-design-note.md` (the level hooks tests, the smoke's band group). The TS is the reference: never edit
`src/`. Do not commit: the session commits. Do not edit docs/godot-port/FILES.md, STATUS.md or godot/CLAUDE.md (the
session does); DO list, in your final answer, the files you wrote, any deviation, the fixture areas and their sizes,
the test counts, and the mutations you tried and which the tests caught.

## What the session wrote (review it; do not rewrite it)

- `godot/src/content/campaign/chapters/ch8.gd` (`class_name Ch8`), the port of src/content/campaign/chapters/ch8.ts:
  `RADIATOR_AT` (a static var SvProjection.Vec2), `SHIP_MARVELS`, `CITY_MARVELS` (const Array[String]), `STUDY_SPOTS`
  (a static var Array of Dictionaries {marvel, at (Vec2), plain}, the TS literal's key order), `_scrap_of(col, row)`
  (the TS's `scrapOf`: an errand Rect Dictionary {x, y, w, h}), `CH8` made by `_chapter()`, `_sub_8_N()` before each
  `script_8_N()`. The `let`s the closures share are one scope Dictionary per script, the TS's names as keys: 8.1's
  `sc["smellT"]`, `sc["jerusalem"]` (a Vec2), `sc["jT"]`; 8.2's `sc["radiator"]` (a BandThing or null); 8.3's
  `sc["bowl"]` (a PropEntity or null), `sc["flinchT"]`; 8.4's `sc["ball"]`. 8.1's `knock` (Helpers.sounder's Callable
  (ctx, where, dt)) and `smell` (ctx, dt), 8.3's `beside` (ctx, wait_up) are lambdas. 8.2's `knock` is BandSteps.band_spot's
  Dictionary {"onPerform", "onUpdate"}; the walk LOOK AROUND THE STUDY takes its two hooks as the TS's spread does. The
  drawing's ask: an option the TS leaves unlocked (`locked: undefined`) has `"locked": null`.
- `godot/src/content/campaign/chapters/chapters.gd`: `CHAPTERS` lists all eight levels (`Ch8.CH8` last). The
  Godot-only `LEVELS_IN_GAME` and `all_ported()` are gone.
- `godot/src/core/flow/story_flow.gd`: `_show_ending` is the TS's `showEnding` again (the ending card, the autopilot's
  `ending` entry); the development card `NOT_PORTED_CARD` and `_not_ported_yet` are gone (phase 09's deviation closed).
- `godot/src/automation/playtest.gd`: no stop at the story's menu after the ported levels (the TS's rule: a run without
  `--to` ends at the ending).

Members a script or a test reaches (check the signatures in the files): `ctx.set_stage(key, opts)`,
`ctx.add_actor(name, who, at, behavior)`, `ctx.actor(name)`, `ctx.marker(m)`, `ctx.player` (Zampano: `vx`, `vy`, `gx`,
`gy`, `start_action`, `set_grid_position`), `ctx.particles.burst(x, y, {...})`, `ctx.insert([...] as Array[Step])`,
`ctx.notice(text, color, delay?)`, `ctx.say(text, at, color?)`, `ctx.apply(fx)`, `ctx.state` (Dictionary),
`ctx.game.audio.play(name, opts)`; Actor: `set_behavior`, `behavior` (Dictionary); Helpers: `sounder`, `dist_to`,
`place_object`; BandSteps: `band_spot`, `band_walk`, `place_thing`, `knock_radiator`, `band_played`; `Home.home_object`;
`CampaignRules.grace_tier`; `Errand.errand`; `S.*`.

## Locks and commands (from the repository root /home/user/supervillained-vg1-mod1)

Several agents and the session work in the tree at once: EVERY Godot or dump command runs under the one lock:
- `flock build/godot.lock npm run godot:prepare`  (after adding or renaming a class_name: the global class cache)
- `flock build/godot.lock npm run godot:test -- <test stem>`  (one test file, e.g. test_ch8_hooks)
- `flock build/godot.lock npm run godot:dump -- --only=<area>`  (your fixtures; then `godot:dump:check -- --only=<area>`)
- `flock build/godot.lock npm run godot:smoke -- <ids or groups>`  (only when your brief says so)
- `flock build/godot.lock npm run godot:screens -- <names>` and `flock build/godot.lock node scripts/godot/ts_shots.mjs
  <names>` (the screens package only)
Never run the whole suite, verify, a trace or the playtest (the session does). Never run two Godot commands at once,
and never hold the lock longer than one command needs (others wait on it). Scratch files: a folder of your own under
/tmp/claude-0/s/121827154417/scratchpad/<your-label>/. A mutation check (godot/CLAUDE.md, "Fixtures that bite"): one
plausible mutation applied, the test run and the file restored INSIDE ONE hold of the lock (`flock build/godot.lock
bash -c '...'`), never leaving a mutant behind (write the (file, old, new) list in your scratch folder first; after the
last one, `git diff --stat` and a grep for each `new` prove the tree is clean). Keep each new fixture file under 1 MB
(binary over that: `binary()` of `_lib.ts`) and each area small (the fixtures are over budget, 83 MB: aim for under
0.5 MB an area; record only what changed, as level_7.dump.ts does).

A new file's class_name must be unique and not a Godot class: `grep -rn "class_name X$" godot/src godot/tests` first.
The parse check (`godot:prepare`) parses every .gd: a file of yours that does not parse breaks every other agent. Write
a file whole, then prepare at once; never leave a half-written .gd in godot/src or godot/tests.

## Packages (one writer per file at a time)

| Package | Writes |
|---|---|
| level 8 hooks | `scripts/godot/dump/level_8.dump.ts` (page; area `level_8`, fixtures `hooks` (and `games` if level 8 has a `mini()`: it has none, so none)), `godot/tests/unit/test_ch8_hooks.gd` (new; test_ch7_hooks.gd is the model, its ops and record vocabulary). The review of ch8.gd side by side with ch8.ts (members, order of statements, texts, numbers, key orders, the closures) with mutation checks of ch8.gd that the hooks test and test_chapter_scripts must catch |
| level 8 tests | `godot/tests/unit/test_campaign.gd` (whole: every it() of tests/campaign.test.ts over the eight real levels), `test_summary.gd` (over the real CHAPTERS now, plus the fixture's check that `StoryChaptersFixture` equals them), `test_errand.gd` (level 8's two errands, 8.1 and 8.4, from Ch8 as the TS test reads the chapter; the count per chapter `'ch8.ts': 0`...), `test_exit_landmark_content.gd` (ch8's half: directLandmarks('8.1') is ['shattered'], none for 8.2 to 8.4), `test_forage.gd` (any case that stood in for 8.1 or 8.4 from the fixture now reads Ch8), `test_audio.gd` (the CHAPTERS music half whole), `test_story_flow.gd` (the NOT PORTED YET cases become the TS's ending: the ending card, black, `StoryCards.ending_card(state)`, then the story's menu; the autopilot's `ending` entry; the title's CONTINUE after the last scene: the ending card again, as the TS), `godot/tests/story_chapters.gd` header (no longer "until phase 14"), any other test that names phase 14 or NOT PORTED YET (grep) |
| smoke | `godot/src/automation/smoke_band.gd` (the stand-in for 8.2 replaced by the TS's own checks, line for line as scripts/story-smoke.mjs: 8.2 started with every instrument found and the radiator not knocked, the walk LOOK AROUND THE STUDY, the radiator with its note, knocked: it knocks back three times and is the drummer, the band's page from the pause menu, the finale, and "8.2 finished: saved with the drummer"), `godot/src/automation/smoke.gd` (the `story-ui` group's NOT PORTED YET check: what DEBUG > STORY UI's sub-level now ends on, by the rule StoryFlow follows: its "level" is not a CHAPTERS level, so read StoryFlow and check what the flow does after it, and write the check as the flow now behaves; every comment naming phase 14 or the stand-ins brought up to date), `godot/src/automation/smoke_fights.gd` if it names phase 14 |
| screens | `godot/src/automation/screens.gd` (the lock capture's twin `story-8.1` as `story-7.1` is made; the stages of level 8 in ENV_SHOTS: `ch08-shattered` (8.1, shattered), `ch08-study` (8.2, study), `ch08-neighborhood` (8.3, neighborhood), both banks, and `-landscape` for one; the two ending cards `ending-knight` and `ending-witness` (the card StoryFlow shows at the end, `StoryCards.ending_card(state)` over a campaign whose ending is THE KNIGHT, and one whose ending is THE WITNESS (the alpha ending), upright and `-landscape`), `scripts/godot/ts_shots.mjs` (their TS twins, the same steps and seeds), the comparison sheets (`npm run godot:compare -- <name>` and `--own` where the TS twin is the reference) |

## Fixtures

| Area | Dump | What it records |
|---|---|---|
| `level_8` | `level_8.dump.ts` (page) | level 8's closures and hooks as level_7.dump.ts records level 7's (its ops and records), on paths the autopilot's trace may not take: 8.1's set-up, the scraps' errand (the stage, the strays placed), the shattered walk's onUpdate (the knock at marker 2 when his gy is past 18 exactly and not, at 4 otherwise, every 1.3 s; the smell's burst every 0.5 s at marker 5 with its five draws; Jerusalem said every 1.6 s, moved when he comes within 2.2 exactly and under it, to 10.5 or 5.5 by his gx at 8 exactly, its y `max(4.5, gy - 4)` either side); 8.2's set-up (the bed, the ball, the radiator with its cue for a band with and without the radiator), the study's pickups with every marvel seen and none (labels and texts), the radiator's band spot (the hint, a LOOK beside it and out of reach, a bark, the knock's three sounds, played), the radiator's own knock and the band walk when not played (and nothing when played), the branches (oath enforced or not, lamp kept, declared, none), the drawing's options locked and unlocked for every marvel set (none, a ship, a city marvel, the pedestal, all), the grace tier's card for high, mid and low (the burst's 18 draws for high), the cat's goto; 8.3's set-up, the flinch (stopping, stepping back at vx -0.3 exactly and under it; flinchT 0.6 exactly and over: the wait, the notice; walking on: following again), the friends falling in at gx 7.5 exactly and past it, Bagnaskiz's goto, the DRINK walk's pilot (with a bowl, near and far: 1.4 exactly) and its action (1.6 exactly and past: nothing), the fx; 8.4's set-up, the carried ball, the errand's stage and foes, the gate's set-up, the PUSH walk's pilot (1.2 exactly) and its action (1.4 exactly; out of reach: the pose), the ball rolled on, the branches (vanguard, santinaBall ranOff, bulliesRouted: the two bullies' goto and their flight at FLEE_SPEED), the dog and the bark, the last fx and the remembered line |

Compare a run as a trace (godot/CLAUDE.md, "Tests": discrete fields exactly, continuous ones within 1e-6), a
computed-once double with `check_near` where it went through transcendental maths, else `check_bits`. Each Godot test
covers every `it()` of its TS twin.

## Reference cycles, nodes, notifications

As phases 08, 10, 11, 12 and 13: a lambda that uses `self` holds self; a bound method does not. A test frees what it
made (the runner never flushes the queue: phase 04's `_free_world`), and checks no "ObjectDB instances leaked" line.
