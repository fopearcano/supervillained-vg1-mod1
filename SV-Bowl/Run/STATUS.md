# SV-Bowl status (local, untracked; never stage `SV-Bowl/Run/`)

| | |
|---|---|
| Last prompt completed | **14 Verification** (2026-12-21, Opus 5.6 High; `d3b1a0c`), after 13 Endings (the framing: every entry card, the level openings, the Professor, both endings; 2026-12-21, Opus 5.5 High), after 12 Homecoming, 11 Lamp, 10 Oath, 09 Courtyard, 08 Pierre, 07 Winter, 06 Zara, 05 Sea, 04 Venice, 03 Vow, 02 Greenzone, 01 Bowl, 00 Baseline and branch |
| Next prompt | **None: 14 was the last.** What is left is the owner's: the human playbacks (`PLAYBACK-14.md`, the route and the questions), the device checks, and whether to push, merge or refresh `docs/screens/`. |
| Branch | `bowl-and-character`: `d3b1a0c` (14) is pushed (the owner asked, 2026-12-22); the notes branch `bowl-run-notes` is refreshed with it. Nothing merged or tagged. |
| Last good revision | **`d3b1a0c`** (14: verify green, 2,604 unit tests, 0 failures; all 51 captures hold; playtests and saves recorded in it). Was: **`f00a04f`** (13: the framing; `npm run verify` green, 2,600 unit tests, 0 failures; `lock -- check`: the playtests and saves identical, `story-professor` differs on purpose, recorded on the owner's OK in `0830a9f`, after which all 51 captures hold; pushed). Was: **`3bdd0f6`** (12's capture) on **`4ba0538`** (12: the homecoming, 8.1-8.4; `npm run verify` green, 2,590 unit tests, 0 failures; `lock -- check`: the playtests and saves re-recorded, `story-8.1` differs on purpose and is NOT recorded; local, not pushed). Was: **`351c3fa`** (11: the lamp and the common pile, 7.9; verify green, 2,576 tests), `a2339b0` (10), `5b1d637` (09's captures), `ab3aaa7` (09), `9129a08` (08 plus the `story-7.1` capture), `92dbe87` (08), `4c94531` (07's captures), `b3f4066` (07), `012c3bf` (06), `643d728` (05 plus its capture), `dbb7138` (04 plus its captures), `489ef1e` (04), `51cd296` (03 plus its captures), `2126c77` (02 plus its seven), `5314f6a` (02), `b11d17f` (01), then the base |
| Base | **`63faa6f300aab3c7041f454ec45511129e01056e`** = accepted port `a48eab3` + the committed kit. Green: `npm run verify` (exit 0), `npm test` 2382/0, `npm run lock -- check` identical, both web smokes ok. No game file differs from the accepted port. |
| Worktree at the end | clean (`git status --short` empty); only ignored generated outputs (`node_modules/`, `godot/.godot/`, `build/`) and the untracked, locally excluded `SV-Bowl/Run/` |
| Kit | `SV-Bowl/` is TRACKED in HEAD (DRIFT R1): no batch commit may touch it |

## After prompt 14 (2026-12-21)

- Commit `d3b1a0c` (pushed on the owner's request, 2026-12-22): staging repairs in 1.3, 7.8, 8.3, 8.4, two clipped texts (5.5, 7.5), the `words` screenshot recipe. No line, rule, meter or choice changed. REVISION-LOG entry 14; `PLAYBACK-14.md` has the 37 scenes and the human route; `p14/` the gates, measurements, sheets and mutations.
- **No pixel decision is open** (all 51 captures hold).
- **Pending, never observed:** comprehension, readability, sound, touch, human duration. QA.md's "at least as long" is not shown: about 5,900 fewer words to read, time in control +1%.
- The owner's calls: the last dog is Sbrimbrulon (8.4); LI RIKE HOMME / LI POVRE CHEVALIER only in the glossary; the pilgrim's answer in 7.8 has no gesture; `docs/screens/` not refreshed.

## After prompt 13 (2026-12-21)

- Commit `f00a04f` (local): the framing. `npm run verify` green on the committed tree (2,600 unit tests, 0 failures, `p13/verify-final.log`; the first run failed on `test_errand.gd`'s TS check that the five toll scenes' cards name BAGNASKIZ, changed on purpose; the second was killed at 1,600 tests by a worker restart, `p13/verify-killed-by-restart.log`). Mutations: 14 of 14 caught (`p13/mutate.log`).
- **Update:** the owner approved; `story-professor` is recorded in `0830a9f` (baselines only; `lock -- check pixels`: all 51 hold). Was: pixel decision open, `story-professor` (level 1's aside, CLARI USUALLY HEARD ABOUT DECISIONS AFTERWARDS.; before/after in `p13/captures/`). The other 50 captures hold; the playtests and saves are identical (the autopilot never reads cards).
- **What changed**: all 37 entry cards are the sheets' cues; a fresh level's opening and its first scene's cue are one card (levels 2-8; 7 cards, taps and glitches fewer); the Professor's eight one-liners; both ending bodies and the six meter notes (FRAMING.md, FINAL-VOICE's level 7 opening). Level 2's opening shortened to 57 characters (THE FOURTH CRUSADE. DREAMING, ZAMPANO TAKES CLARI'S PLACE.): the kit's 61 would be a sideways body out of reading order. Framing words 2,984 -> 378; endings 69/56 -> 13/11 words; every ending on one page on every view.
- Findings for 14: `DRIFT.md` "After prompt 13" (three minor story-check gaps: 5.3's Venetians vs pilgrims, 5.5's winter, 7.6's faces), `PLAYBACK-13.md`, `NEXT-SESSION-14.md`. Duration: active play unchanged; the human whole-run time is PENDING (about 2,600 fewer words to read between scenes).
- Gates that exist now: `test_framing.gd` (8 tests), `test_story_flow.gd`'s real-chapters entry test and the end after the real 8.4 (both oaths), `test_summary.gd`'s `DELIBERATE_HAPPENS`/`DELIBERATE_INTRO`/`DELIBERATE_PROFESSOR`, the recorder's `--chapter=<n>`, the screenshot scenarios `story-entry`(`-landscape`).
- **Pushed (owner's request):** `bowl-and-character` `3bdd0f6..0830a9f` and the notes branch `bowl-run-notes` (`sync-notes.sh --push`).

## After prompt 12 (2026-12-21)

- Commit `4ba0538` (local): 8.1-8.4. `npm run verify` green (2,590 unit tests, 0 failures, `p12/verify-final.log`). Mutations: 27 of 27 caught in one pass (`p12/mutate.log`; each mutation's text asserted to occur once).
- **Update:** the owner approved; `story-8.1` is recorded in `3bdd0f6` (baselines only; `lock -- check pixels`: all 51 hold). Was: **pixel decision open: `story-8.1`** differs by design (8.1's shorter objective GET THE DREAM SCRAPS BEFORE THE STRAYS.; draws 232 -> 208; before/after in `p12/captures/`); NOT recorded. On the owner's OK: `npm run lock -- record pixels --only story-8.1`, a commit of its own. The other 50 captures hold; the playtests and saves were re-recorded in `4ba0538` (level 8 only: action 215 -> 222 s first, 217 -> 226 random; game 35.7 / 36.0 min as before).
- **FINAL-VOICE.md applied** for 8.1-8.4 (I HEARD YOU kept, IT IS NOT HERE, HIS WORDS, AT A WALK, TO THE BOWL, Watson's MAN as a popup, THEY WERE SHOUTING on `vanguard`, the angel boast's original); only the FRAMING.md rows stay for 13.
- **Owner decision noted (DECISIONS.md "The homecoming")**: 8.4's last dog is Sbrimbrulòn (1.3's drinker): the TS's `crowdC` has no `eat` clip, so its sip could not be seen and no art is made by code.
- Findings for 13 and later: `DRIFT.md` "After prompt 12", `PLAYBACK-12.md`, `NEXT-SESSION-13.md`; the autopilot's split before/after in REVISION-LOG entry 12 (reading 8.1 3.4 -> 1.9 s, 8.2 7.2 -> 6.2, 8.3 5.0 -> 1.0, 8.4 10.8 -> 5.4; walking 8.1 94.6 -> 97.4, 8.3 2.7 -> 3.6, 8.4 114.0 -> 122.0).
- Gates that exist now: `test_homecoming.gd` (13 tests; `SV_SPLIT=1`, `SV_TEST=<part of a name>`), `test_ch8_hooks.gd`'s `PICKS`/`RENAMED`/`ADDED_PROPS`/`STOP_AT`/`RETIRED`, `test_errand.gd`'s 8.1/8.4 `CHANGED_ON_PURPOSE`, `test_oath.gd`'s 8.2-after-drowned check.
- Nothing pushed; the notes branch is not refreshed (`bash SV-Bowl/Run/sync-notes.sh --push` when the owner asks).

## After prompt 11 (2026-12-21)

- Commit `351c3fa` (local): 7.9. `npm run verify` green (2,576 unit tests, 0 failures, `p11/verify-final.log`). Mutations: 21 of 21 caught after three were dealt with (two tests strengthened, one mutation void: its text matched 7.4's call; `p11/mutate.log`).
- **No pixel decision is open:** none of the 51 captures shows 7.9 and all 51 hold; the playtests and saves were re-recorded (draws 579,806 -> 576,923 first; level 7 action 411 s as before; game 35.7 min from 35.8).
- **FINAL-VOICE.md applied** for 7.9 (SOMEBODY ELSE'S HOUSE, the reserved demand, ON OUR SHIPS, (TOO BIG FOR A SACK.), SAINT-POL SAID SO; LI RIKE HOMME's line cut: the owner decides whether the glossary keeps the words); 8.1-8.4 and FRAMING.md rows stay for 12-13.
- Ash population: 16 things, 12 to find (the kit's 13/14/16 discrepancy: 16 is right). The kit's "space ash groups along these crossings" was measured in three layouts and rejected (each shortened the route).
- Findings for 12 and later: `DRIFT.md` "After prompt 11", `PLAYBACK-11.md`, `NEXT-SESSION-12.md`; the autopilot's split before/after in REVISION-LOG entry 11 (Supervillained 90: walk 160.3 -> 164.7 s unarmed, 171.1 -> 170.7 armed; reading 11.4 -> 8.6 s, 417 -> 201 words).
- After the commit, `npm run lock -- check` on `351c3fa`: the locks hold (`p11/lock-check-3.log`). Nothing pushed; the notes branch is not refreshed (`bash SV-Bowl/Run/sync-notes.sh --push` when the owner asks).
- Gates that exist now: `test_lamp.gd` (16 tests; `SV_SPLIT=1`, `SV_KNIGHT=1`, `SV_ONLY=<0|1>-<fresh|90>`, `SV_TEST=<part of a name>`; `_ash_scene` plays 7.9 from the burned quarter on, `_tail_scene` from the memory on), `test_ch7_hooks.gd`'s new `ADDED_PROPS`.

## After prompt 10 (2026-12-21)

- Commit `a2339b0` (local): 7.7, 7.8. `npm run verify` green (2,560 unit tests, 0 failures, `p10/verify-final.log`). Mutations: 21 of 22 caught, the one survivor (`forage: false` on the call's walk) is defensive by design (`p10/mutate.log`; re-run after the tests were restructured: all caught again).
- **No pixel decision is open:** none of the 51 captures shows 7.7 or 7.8 and all 51 hold; the playtests and saves were re-recorded (draws 579,844 -> 579,806; level 7 action 411 s from 412).
- **FINAL-VOICE.md applied** for 7.7 and 7.8 (4 kept-on-purpose lines the kit's drafts drop: HE HAS HEARD THAT BEFORE., GO THITHER! COME HITHER!, the oath's bringing-in, NIKETAS WRITES:); 7.9, 8.1-8.4 and FRAMING.md rows stay for 11-13.
- Findings for 11 and later: `DRIFT.md` "After prompt 10", `PLAYBACK-10.md`, `NEXT-SESSION-11.md`; the autopilot's split before/after in REVISION-LOG entry 10 (7.7 walk 3.7 -> 3.1 s, games 26.0 -> 27.1, words 281 -> 155; 7.8 unchanged in walk 33.0 s, words 180 -> 108). **8.2's silent branch still says I SAID NOTHING** (12).
- Gates that exist now: `test_oath.gd` (23 tests; `SV_SPLIT=1`, `SV_KNIGHT=1`, `SV_TEST=<part of a name>`; `_street_scene` plays 7.8 from the household's flight on), `Forage.clear_near`, `test_ch7_hooks.gd`'s `RECAST`.

## After prompt 09 (2026-12-21)

- Commit `ab3aaa7` (local): 7.4, 7.5, 7.6. `npm run verify` green (2,537 tests, `p09/verify-final.log`). Mutations: 18 of 18 caught (`p09/mutate.log`).
- **Pixel decision open:** `story-7.5` and `story-7.5-fog` differ by design and are not recorded (the owner's OK: `npm run lock -- record pixels --only story-7.5,story-7.5-fog`, a commit of its own); before/after in `p09/captures/`.
- **Editorial handoff written, not applied:** `FINAL-VOICE.md` (overrides for 7.7-7.9, 8.1-8.4 and FRAMING.md; the locked list by reference; 7.9's note reserves the full demand for a live toll). 10 reads it.
- Findings for 10 and later: `DRIFT.md` "After prompt 09", `PLAYBACK-09.md`, the autopilot's split before/after in REVISION-LOG entry 09 (7.4 walk 51.9 -> 55.8 s, 7.5 11.0 -> 8.8, 7.6 10.3 -> 8.7; reading 14.4 -> 12.2 s; level 7 action 412 s from 410).

## After prompt 08 (2026-12-20)

- Commit `92dbe87` (local): 7.1, 7.2, 7.3. `npm run verify` green (2,520 tests, `p08/verify-final.log`; a first run failed in `test_summary.gd` and is `p08/verify-first-attempt.log`). Mutations: 17 of 17 caught (`p08/mutate.log`).
- **Pixel capture:** `story-7.1` was recorded on the owner's OK in `9129a08` (baselines only; `lock -- check pixels`: all 51 hold); before/after in `p08/captures/`.
- Findings for 09 and later: `p08/CUES-FOR-12.md` (the halt's framing and movement; the emperor is off the narrowest upright view), `DRIFT.md` "After prompt 08", `PLAYBACK-08.md`; the autopilot's split before/after in REVISION-LOG entry 08 (7.1's walking 1.3 s shorter).

## Verified baseline (all at 63faa6f, seed 1, isolated profile `build/xdg-baseline`)

- `npm run verify`: exit 0 (1459 s). `npm test`: 2382 tests, 0 failures (10m38 alone). `npm run lock -- check`: "the locks hold: identical to the baselines" (6.6 min).
- Whole campaign, skill 0.7, choice first, seed 1: **knight** = byte-identical to `docs/baselines/playtest-first.md` and `save-first.json` (36.3 min game time, 36 sub-levels, 579,561
  draws); **alpha (THE WITNESS)** = 36.5 min, 584,221 draws, first record of that policy (`baseline/playtest-first-alpha.md`, `save-first-alpha.json`). 1.0 is not autoplayed
  (logged zero time).
- Per-scene automated numbers relevant to the bowl (knight run): 1.2 29 s, **1.3 22 s (walk 16)**, 1.4 11 s, 1.5 6 s, **8.3 8 s (walk 3)**, 8.4 133 s (walk 118); level action
  seconds L1 36 (park excluded), L2 257, L3 239, L4 237, L5 291, L6 263, L7 410, L8 219 (floor 150 holds for 2-8).
- 1.3 refusal path (choice last): no `pawOffered`, Supervillained unchanged; paw path: `pawOffered`, -3 Supervillained; both set `longWay`.
- The pilot's start save: `baseline/save-after-1.2.json` (completed 1.1, 1.2; flags {}; meters 22/22/70/50). Saves after 1.3 for the three variants are in `baseline/`.
- Step traces for later `npm run trace -- --story=X.Y --against=<file>`: `baseline/traces/story-{1.3,8.3,1.5}.jsonl` and the park (`greenzone-greenzone-{ambush,walk}.jsonl`).
  `baseline/trace-summary.txt` has the segment timing and a 7 s autopilot stall at the hedge gap in 1.3.
- Smoke: scenes 1.2 1.3 1.5 8.3 8.4, groups progress menus keys controls walk toll trick kit, the edition's groups, 1.3 `--auto`: all ok. Web: Green Zone edition and the full game, both
  played in Chromium (websmoke ok). The park (1.0) was checked separately by the `walk` and `menus-walk` groups, the edition smoke, both web smokes and two traces; **its ambush with
  and without bark by a human is PENDING**.
- The playable reference: `SV-Bowl/Run/reference-web-63faa6f/` (web export of the untouched tree). Serve: `npm run web:serve -- SV-Bowl/Run/reference-web-63faa6f --port 5201`.

All commands, exits and durations: `baseline/RESULTS.md`, `baseline/results.tsv`; logs in `logs/`. Two exports first failed because my isolated profile hid the export
templates (my setup error, not the game): re-run green after linking them (`14b`, `21b`, `22b`).

## Written in this folder

`BASELINE-TRACE.md` (lawn layouts, 1.2->1.3 handoff, 1.5 ending, how 8.4 loads props, toll/banter/lean/eligibility in 2.2 3.2 5.2 6.1 7.9, forage/placement/bark/scare, untested camera and
input assumptions, tooling inventory) · `CUES.md` (essential cues per scene, title paths, replay, frames, the 17 fragile or missing cues) · `DRIFT.md` · `TIMING.md` and
`measurements/` (blank human forms, automated CSVs kept apart) · `baseline/` (reports, saves, traces, queue scripts) · `REVISION-LOG.md`.

## Blockers and risks for 01

1. **Chapter-script fixtures gate**: any script edit fails `test_chapter_scripts.gd` (TS-recorded goldens) and no Godot-side recorder exists for `campaign/{skeleton,text,literals}`.
   01 must write the smallest test-only recorder (CLAUDE.md "Behaviour changes") or mark that gate pending; `npm run lock -- check` will also move (1.3 changes) and must be
   re-recorded deliberately for its playtests/saves (`docs/baselines/README.md`).
2. No story-side scare helper and no `onAction` on the 1.3 walk: the scare must be composed from walk hooks; an `onAction` BARK bypasses `onBlow` and `Forage.barked`.
3. 1.3 and 1.2 are separate scenes; the dog is re-placed at (10.5, 3.5) after two glitches and the 1.3 entry card (DRIFT C-1.2/1.3).
4. No screenshot recipe exists for 1.3, 8.3, 8.4 (portrait or landscape): add test-only recipes in 01 if visuals are to be judged; baseline pixels (51 captures) must not be re-recorded together
   with a game change.
5. The 1.3 hedge gap 6 is one tile wide; the autopilot stalls there about 7 s (cause inferred, untested).

## PENDING (not observed; never a pass)

- Every human timing and comprehension observation (ordinary, direct, explore, park, both endings; TIMING.md); no human run exists.
- Device, touch, held-stick, Android Back and sideways passes; muted-phone runs; Windows run (this session is Linux).
- Runtime counts: treats laid in 1.3 (helper estimate about 20, unverified); 7.9's toll stores (literal reads 13, validator needs at least 14, helper said 16); runtime confirmation that 8.4 has no bowl.
- Screenshots of 1.3 / 8.3 / 8.4; the park's ambush with/without bark by hand; the owner's meaning of "two lawn layouts" (assumed: the 1.3 and 8.3 stagings of the `neighborhood` map).
- Helper reports (read-only subagents) supplied the toll, forage and cue tables; their constants were spot-checked, their line numbers and quotes mostly were not.


## After prompt 01 (2026-12-19)

- Commit `b11d17f` on `bowl-and-character` (local; nothing pushed). Worktree clean. The kit and `SV-Bowl/Run/` are not in it.
- What changed and the evidence: `REVISION-LOG.md` entry 01, `PILOT-PLAYBACK.md`, `DRIFT.md` (bottom), `pilot/` (results, trace of the pilot scene, the queue scripts).
- The baselines to compare later prompts with are now the **re-recorded** `docs/baselines/` (the 00 baseline outputs in `baseline/` stay the reference for "before the pilot").
- Gates that exist now: `npm run record-chapters` (re-record a scene's goldens: `-- --only=<id> --literals=<stem>`), `test_bowl_pilot.gd`. A scene whose `happens`/title/`source` changes also needs `chapters.json` and `story_chapters/chapters.json` (the recorder does not write metadata yet).
- Open for 02: the 1.2 -> 1.3 handoff (entry 01's last section), the 1.5 sentence, the 1.0 entry body. Open for 12: 8.4 has no bowl.


## After prompt 02 (2026-12-19)

- Commit `5314f6a` on `bowl-and-character` (local; nothing pushed). Worktree clean. `SV-Bowl/` and `SV-Bowl/Run/` are not in it. The restore of this folder came from `origin/bowl-run-notes` (stale copy: it ends at prompt 01; this folder is the current one).
- What changed and the evidence: `REVISION-LOG.md` entry 02 (files, tests, mutation checks, measurements before/after, the before/after exchange, the story check, locks), `DRIFT.md` (bottom), `PLAYBACK-02.md` (human checklist), `p02/` (verify and lock logs, the autopilot's split before/after, the 1.1 capture comparisons, the mutation scripts).
- Gates that exist now: `npm run record-chapters -- --only=<ids> --meta=<id> --literals=ch1 [--check]` (`--meta` re-records a sub-level's title/happens/source in `campaign/chapters.json`; `story_chapters/chapters.json` stays the TS's), `test_park_and_lane.gd` (23 tests, prints `METRIC` and `SPLIT` lines), `test_ch1_hooks.gd` keeps all ten TS cases with PICKS/RENAMED/ADDED_*/TS_RANGES.
- Baselines to compare later prompts with: the playtests and saves re-recorded in 02 (`docs/baselines/`); the 00 baseline outputs in `baseline/` stay "before the pilot"; `p02/split-before.txt` / `split-after.txt` are 1.1/1.2/1.4/1.5's autopilot split before and after.
- **Pending checks (not observed):** every human observation (PILOT-PLAYBACK.md, PLAYBACK-02.md, TIMING.md); the automated four-scene time fell 54.9 -> 48.2 s and walking 20.4 -> 19.9 s (QA.md step 5 if a human run confirms: 1.1/1.4 Extend routes), the shared entry cards (`happens`) of 1.1-1.5 are the framing pass's (13), the park's ambush by hand (from 00), device passes (touch, held stick, Back, sideways), `smoke:greenzone`/`websmoke` (not run: nothing the edition or the web build's entry loads changed).
- **Decision needed from the owner:** re-record the seven pixel captures that differ by design (`gz-card`, `story-1.1-visor`, `story-1.1-walking`, `story-pause`, `story-pause-resumed`, `story-snap`, `story-professor`) with `npm run lock -- record pixels --only <those ids>`, in a commit of its own (the instruction: never together with a game change). Until then `lock -- check` is red on exactly those seven.
- Open for later prompts: 1.3's entry card text (13); 8.4 has no bowl (12); the 1.5 sentence appears once, in the source, nowhere else (a test counts it).

- **Update:** the owner approved; the seven captures are recorded in commit `2126c77` (a commit of its own, baselines only). `lock -- check pixels`: "the locks hold". The decision-needed item above is closed; the other pending checks stand.


## After prompt 03 (2026-12-19)

- Commit `3b679fe` on `bowl-and-character` (local; nothing pushed). Worktree clean. `SV-Bowl/` and `SV-Bowl/Run/` are not in it. The container's clone began at `b11d17f` (stale: the push of 02 was not in it); the owner approved the fast-forward to `2126c77`. **For 04: step 0 of `README-RESTORE.md` (`git fetch` + `git merge --ff-only`) is now the first thing to do, and `NEXT-SESSION-04.md` has it in the paste-ready context.**
- What changed and the evidence: `REVISION-LOG.md` entry 03 (files, tests, mutation checks, measurements before/after, the before/after exchange, the story check, locks), `DRIFT.md` (bottom), `PLAYBACK-03.md` (human checklist), `p03/` (verify and lock logs, the autopilot's split before/after, the two differing captures before/after, the mutation scripts).
- Gates that exist now: `record-chapters --head` (the strings above a chapter's first sub-level), `test_vow_and_armour.gd` (the toll model: `_stage_toll`, `_coins`, `_pug`, `_toll`; `SV_SPLIT=1`, `SV_SLOW=1`), the named tables in `test_ch2_ch3_hooks.gd` (PICKS / RENAMED / ADDED_NOTICES / RETIRED), `test_errand.gd` and `test_forage.gd` (CHANGED_ON_PURPOSE), `scripts/godot/test.sh` timeout 1800 s.
- Baselines to compare later prompts with: the playtests and saves re-recorded in 03 (`docs/baselines/`); `p02/split-*.txt` (1.x) and `p03/split-before.txt` / `split-after.txt` (2.x) are the autopilot's split before and after.
- **Pending checks (not observed):** every human observation (PILOT-PLAYBACK.md, PLAYBACK-02.md, PLAYBACK-03.md, TIMING.md); the door voices (1.2 s popups) and Pierre's order and Jack's taunt as popups on a phone; recognition of the pug's toll in 2.2 without the narrator's line (muted); touch/keyboard combat on a device; sideways; Android Back; `smoke:greenzone` and `websmoke` (not run: nothing the edition or the web entry loads changed); the park's ambush by hand (since 00).
- **Decision needed from the owner:** record the two pixel captures that differ by design (`story-2.1-helm`, `story-2.3-second-pickup`: the objective copy, and the Treats on 2.1's plain) with `npm run lock -- record pixels --only story-2.1-helm,story-2.3-second-pickup`, in a commit of its own. Until then `lock -- check` is red on exactly those two.
- **Also for the owner:** the shortfalls in REVISION-LOG entry 03 (the three scenes' automated active time rose by 2 s, reading fell by about 10 s; the kit's farm layout was measured shorter and reverted) and the open item that the toll's go line still reads SIGNOR VILLANO. YOU KNOW THE TOLL. in the five errands (the lawn dropped the title).
- Open for later prompts: 3.2's toll (own stage, `Errand.TOLL_LINES` shared), the shared entry cards (`happens`) of 1.1-1.5 and 2.1-2.3 are the TS's (13), 8.4 has no bowl (12), 1.3's entry card text (13).

- **Owner's decision (2026-12-20): no human playtest until the game works to the end.** The human playbacks (PILOT-PLAYBACK.md, PLAYBACK-02.md, PLAYBACK-03.md, TIMING.md) are deferred to after prompt 14; they are NOT a gate for any prompt and a session must not ask for them or stop for them. Comprehension, readability and duration stay "pending" in every report (never a pass), and the automated checks (verify, the playtests, the lock, the scene tests) carry each batch until then.

- **Update (2026-12-20):** the owner approved; the two captures are recorded in the commit after `3b679fe` (baselines only) and pushed. `lock -- check pixels`: all 51 hold. The decision-needed item above is closed.


## After prompt 04 (2026-12-20)

- Commit `489ef1e` on `bowl-and-character` (pushed with `dbb7138`; HEAD of a 05 session is `dbb7138`, on top of `51cd296`). Worktree clean. `SV-Bowl/` and `SV-Bowl/Run/` are not in it. The container's clone began at `b11d17f` (stale); `git fetch` + `merge --ff-only` brought it to `51cd296`, as NEXT-SESSION-04.md said.
- What changed and the evidence: `REVISION-LOG.md` entry 04 (files, tests, mutation checks, measurements before/after, the before/after exchange, the story check, locks, the shortfalls), `DRIFT.md` (bottom), `PLAYBACK-04.md` (human checklist), `p04/` (verify and lock logs, the autopilot's split before/after, the three differing captures before/after, the mutation script and its log).
- Gates that exist now: `test_venice_debt.gd` (20 tests; `SV_SPLIT=1`), the named tables of `test_ch2_ch3_hooks.gd` (3.x: PICKS / RENAMED / ADDED_NOTICES / RETIRED_NOTICES), `test_venice_plan.gd`'s `CHANGED_LINES` (a cut or rewritten spoken line in ch3.gd, held to the TS's plan data and fixture), `test_campaign.gd`'s `UNSPOKEN_ON_PURPOSE` (period words no longer spoken), one opt-in walk input `treatClear` (Treats off a stealth walk's way) beside `treatArcs`.
- Baselines to compare later prompts with: the playtests and saves re-recorded in 04 (`docs/baselines/`); `p04/split-before.txt` / `split-after.txt` are the autopilot's split before and after for 3.1-3.4 (`p03/` 2.x, `p02/` 1.x).
- **Pending checks (not observed):** every human observation (PILOT-PLAYBACK.md, PLAYBACK-02.md, -03.md, -04.md, TIMING.md); the bell as the bowl's CLONG; the toll's recognition in 3.2 without the narrator; whether the quay trail and the pulley are taken; touch/keyboard; sideways; Android Back; `smoke:greenzone` and `websmoke` (not run); the park's ambush by hand (since 00).
- **Decision needed from the owner:** record the three pixel captures that differ by design (`story-3.4`, `story-3.4-new`, `story-3.4-globe`: the food walk's first frame, the objective copy and Pierre's notice) with `npm run lock -- record pixels --only story-3.4,story-3.4-new,story-3.4-globe`, in a commit of its own. Until then `lock -- check` is red on exactly those three.
- **Also for the owner:** the shortfalls in REVISION-LOG entry 04 (3.1 flat by the autopilot's clock; 3.2's +7 s comes from the Treat roads; the kit's "fares among camps" layout was shorter and reverted; 3.4 is 2 s shorter; the four scenes' forced reading fell by about 7.6 s and 420 words), the open item that 3.2's toll line still opens with SIGNOR VILLANO. (shared `Errand.TOLL_LINES`: 05-07 and 11 decide), and that 3.1-3.4's entry cards (`happens`) are still the TS's (13).
- Open for later prompts: the shared entry cards (`happens`) of 1.1-1.5, 2.1-2.3 and 3.1-3.4 (13), 8.4 has no bowl (12), 1.3's entry card text (13), 5.2's and 7.9's tolls (06, 11), the bucket's CLONG (05).

- **Update (2026-12-20):** the owner approved; the three captures are recorded in the commit after `489ef1e` (baselines only; local, not pushed). `lock -- check pixels`: all 51 hold. The decision-needed item above is closed; the other pending checks stand.
- **Update (2026-12-20, later):** the owner asked for the push: `bowl-and-character` (`489ef1e`, `dbb7138`) and the notes branch are published; `NEXT-SESSION-05.md` is the paste-ready start of prompt 05.


## After prompt 05 (2026-12-20)

- Commit `69809ec` on `bowl-and-character` (local; nothing pushed). Worktree clean. `SV-Bowl/` and `SV-Bowl/Run/` are not in it. The container's clone began at `b11d17f` (stale); `git fetch` + `merge --ff-only` brought it to `dbb7138`, as NEXT-SESSION-05.md said.
- What changed and the evidence: `REVISION-LOG.md` entry 05 (files, tests, mutation checks, measurements before/after, the before/after exchange, the story check, locks, the shortfalls), `DRIFT.md` (bottom), `PLAYBACK-05.md` (human checklist), `p05/` (verify and lock logs, the autopilot's split before/after, the differing capture before/after, the mutation script and its log).
- Gates that exist now: `test_sea.gd` (12 tests; `SV_SPLIT=1`; the model for a scene test with a plan checked on every angle of a stall), the named tables of `test_ch4_hooks.gd` (`PICKS`, `RENAMED`, `ADDED_POPUPS`, `GAME_AT`, `RETIRED`), `CHANGED_ON_PURPOSE` in `test_errand.gd` (4.1, 4.3) and `test_forage.gd` (the saddle), `Ch4.hold_last_card` (a walk's last text card is cut by its own end: use it for any walk whose last pickup must speak: 5.x, 6.x have such pickups: check), `Ch4.shove_plan` / `ShoveStep` (the bucket's slide; the bowl's model for 12).
- Baselines to compare later prompts with: the playtests and saves re-recorded in 05 (`docs/baselines/`); `p05/split-before.txt` / `split-after.log` are the autopilot's split before and after for 4.1-4.3 (`p04/` 3.x, `p03/` 2.x, `p02/` 1.x).
- **Pending checks (not observed):** every human observation (PILOT-PLAYBACK.md, PLAYBACK-02..05.md, TIMING.md); the bucket as the bowl's CLONG muted; the thirst read before the slide; the four men's places; whether the sweeps round Jack and the planks' Treats are taken; touch/keyboard; sideways; Android Back; `smoke:greenzone` and `websmoke` (not run); the park's ambush by hand (since 00).
- **Decision needed from the owner:** record the one pixel capture that differs by design (`story-4.1`: the quays walk's first frame, the objective copy) with `npm run lock -- record pixels --only story-4.1`, in a commit of its own. Until then `lock -- check` is red on exactly that one.
- **Also for the owner:** the shortfalls in REVISION-LOG entry 05 (4.1's walk +2.8 s and 4.3's squall -1.4 s by the autopilot's clock; the three scenes about 1.2 s shorter and the campaign 12 s shorter by the autopilot, most of it the later levels' shifted stream; forced reading -2.7 s / -209 words), that the last pickup's card of a walk is dropped by the engine (worked round locally in 4.2 and 4.3; other scenes unchanged), and the open item that the shared entry cards of 4.1-4.3 are the TS's (13) and that `Errand.TOLL_LINES` still opens with SIGNOR VILLANO. (06 and 11 decide).
- Open for later prompts: the shared entry cards (`happens`) of 1.1-1.5, 2.1-2.3, 3.1-3.4 and 4.1-4.3 (13), 8.4 has no bowl (12), 1.3's entry card text (13), 5.2's and 7.9's tolls (06, 11).

- **Update (2026-12-20, later):** the owner approved; the `story-4.1` capture is recorded in `643d728` (a commit of its own, baselines only; local, not pushed). `lock -- check pixels`: all 51 hold (`p05/lock-check-pixels-2.log`). The decision-needed item above is closed; the other pending checks stand.
- **Update (2026-12-20, later still):** the owner asked for the push: `bowl-and-character` (`69809ec`, `643d728`) is published. The notes branch (`bowl-run-notes`) is NOT refreshed by this session; the owner refreshes it or asks. HEAD of a 06 session is `643d728`.


## After prompt 06 (2026-12-20)

- Commit `012c3bf` on `bowl-and-character` (local; nothing pushed). Worktree clean. `SV-Bowl/` and `SV-Bowl/Run/` are not in it. The container's clone began at `b11d17f` (stale); `git fetch` + `merge --ff-only` brought it to `643d728`, as NEXT-SESSION-06.md said.
- What changed and the evidence: `REVISION-LOG.md` entry 06 (files, tests, mutation checks, measurements before/after incl. the armed state, the before/after exchange, the story check, locks, the shortfalls), `DRIFT.md` (bottom), `PLAYBACK-06.md` (human checklist), `p06/` (verify and lock logs, the autopilot's split before/after, the armed splits, the mutation script and its log).
- Gates that exist now: `test_zara.gd` (21 tests; `SV_SPLIT=1`, `SV_KNIGHT=1` plays the split armed as a whole run has it by level 5; the model for a scene with a toll (`_stage_toll`), a letter (`_write_letter`), claims in any order, a question's views at a cost), the named tables of `test_ch5_6_hooks.gd` (`PICKS`, `RENAMED`, `ADDED_NOTICES`, `STUB_MOVED`, `STOP_AT`, `RETIRED`), `CHANGED_ON_PURPOSE` / `NEAR_HOME_ON_PURPOSE` in `test_errand.gd` (5.2, 5.3), `test_forage.gd` (mittens, bridle), `smoke_band.gd` finds 5.5's stub walk by "LOOK AT THE STUB" (a smoke group matches objectives by substring: grep `godot/src/automation/` for an objective you shorten).
- Baselines to compare later prompts with: the playtests and saves re-recorded in 06 (`docs/baselines/`); `p06/split-before.txt` / `split-after-final.log` are the autopilot's split before and after for 5.1-5.5 (fresh campaign), `p06/split-knight-*.log` the same for 5.2 and 5.3 armed (`p05/` 4.x, `p04/` 3.x, `p03/` 2.x, `p02/` 1.x).
- **Pending checks (not observed):** every human observation (PILOT-PLAYBACK.md, PLAYBACK-02..06.md, TIMING.md); the toll's recognition at the crossing muted; whether the roads, the hounds' corners and the chalk bend are taken; the hold and the cloth on a phone; the letter's reading; touch/keyboard; sideways; Android Back; `smoke:greenzone` and `websmoke` (not run); the park's ambush by hand (since 00).
- **No pixel decision is open:** `lock -- check pixels` is identical for all 51 captures at this commit.
- **Also for the owner:** the shortfall in REVISION-LOG entry 06: **5.3's dawn errand is shorter by the autopilot's clock** (the whole run's walk 130 s from 159 s; armed split 112.8 s from 123.4 s) after five layouts; an authored line of crosses is a cheaper tour than the baseline's uniform scatter; 5.2's field is flat unarmed and +8 s armed; the five scenes' forced reading fell by 4.3 s and 316 words; level 5's action time is 273 s against 289 and the whole game 0.1 to 0.5 min shorter. QA.md step 5 applies if a human run confirms it. Also: 5.2's toll line was left as the five errands share it (SIGNOR VILLANO. YOU KNOW THE TOLL.; VOICE.md: mock politeness in the dream); the shared entry cards (`happens`) of 5.1-5.5 are the TS's (13).
- Open for later prompts: the shared entry cards (`happens`) of 1.x-5.x (13), 8.4 has no bowl (12), 1.3's entry card text (13), 6.1's and 7.9's tolls (07, 11), `Ch4.hold_last_card` is used by 4.2, 4.3 and 5.3: check 6.x walks whose last pickup has a text.


## After prompt 07 (2026-12-20)

- Commit `b3f4066` on `bowl-and-character` (local; nothing pushed). Worktree clean. `SV-Bowl/` and `SV-Bowl/Run/` are not in it. The container's clone began at `643d728`; `git fetch` + `merge --ff-only` brought it to `012c3bf`, as NEXT-SESSION-07.md said.
- What changed and the evidence: `REVISION-LOG.md` entry 07 (files, tests, mutation checks, measurements before/after incl. the armed state, the before/after exchange, the story check, locks, the shortfalls), `DRIFT.md` (bottom), `PLAYBACK-07.md` (human checklist), `p07/` (verify, lock and playtest logs, the autopilot's split before/after fresh and armed, the two differing captures before/after in `p07/captures/`, the mutation scripts and their log).
- Gates that exist now: `test_winter.gd` (17 tests; `SV_SPLIT=1`, `SV_KNIGHT=1`, `SV_FAST=1`; the model for a scene with a question's cost and lock, a toll on yard stores, a save carried into a later scene (`_breach`), a word game tapped through the scene), the named tables of `test_ch5_6_hooks.gd` (`PICKS` for 6.3, `RENAMED`, `ADDED_NOTICES`, `RETIRED`: "6.1-dice", "6.1-share", "6.2-trail"), `CHANGED_ON_PURPOSE` in `test_errand.gd` (6.1, 6.3) and `test_forage.gd` (the whetstone), `UNSPOKEN_ON_PURPOSE` (THE LOMBARD), `Ch4.hold_last_card` (6.1's tents; 6.2 has the same idea inside its own hook).
- Baselines to compare later prompts with: the playtests and saves re-recorded in 07 (`docs/baselines/`); `p07/split-before-*.log` / `split-final-*.log` are the autopilot's split before and after for 6.1-6.3 (fresh and armed) (`p06/` 5.x, `p05/` 4.x, `p04/` 3.x, `p03/` 2.x, `p02/` 1.x).
- **Pending checks (not observed):** every human observation (PILOT-PLAYBACK.md, PLAYBACK-02..07.md, TIMING.md); the toll's recognition in 6.1 muted; the half loaf over his head and Aleaume's departure on a phone; Jack's call as a popup; whether the roads and the cluster by the hound are taken; the kneeling card and the prince's line; the breach with and without the bread by a person; touch/keyboard; sideways; Android Back; `smoke:greenzone` and `websmoke` (not run); the park's ambush by hand (since 00).
- **Decision needed from the owner:** record the two pixel captures that differ by design (`story-6.2`: the walk's objective copy and the first rumour at the cook's feet instead of far in the west; `story-6.3`: the walk's objective copy) with `npm run lock -- record pixels --only story-6.2,story-6.3`, in a commit of its own. Until then `lock -- check` is red on exactly those two.
- **Also for the owner:** the shortfall in REVISION-LOG entry 07: **6.1's errand is shorter in the whole-run playtests** (walk 145 s from 149 first policy, 143 s from 152 random) although it is 8.8 s longer on a fresh campaign and 0.7 s armed; the two loaves in the pug's yard and the Treat roads did not lengthen the armed tour; 6.3's loading is 4 s longer, 6.2's walk 1.3 s longer; a staggered layout of 6.3's supply groups was 11.2 s shorter armed and was reverted; level 6's action time is 265 s against 263 (first) and 266 against 271 (random); forced reading fell by 3.9 s and 266 words. QA.md step 5 applies if a human run confirms it, first for 6.1. Also: the baseline's pug in 6.1 could start his toll on one store only (three of the four in his yard had no stand for him); the BOOK rows (the THERE WAS lines) are still remembered lines said at their beats (13/14 decide); the shared entry cards (`happens`) of 6.1-6.3 are the TS's (13), 6.1's still previews the last tent and Jack's dice; the toll's go line is still the five errands' SIGNOR VILLANO. YOU KNOW THE TOLL.
- Open for later prompts: the shared entry cards (`happens`) of 1.x-6.x (13), 8.4 has no bowl (12), 1.3's entry card text (13), 7.9's toll (11), the BOOK rows (13/14), `Ch4.hold_last_card` is used by 4.2, 4.3, 5.3 and 6.1: check 7.x walks whose last pickup has a text.

- **Update (2026-12-20, later):** the owner approved; the two captures are recorded in `4c94531` (a commit of its own, baselines only; local, not pushed). `lock -- check pixels`: all 51 hold. The decision-needed item above is closed; the other pending checks stand. HEAD of an 08 session is `4c94531` (06 `012c3bf`, 07 `b3f4066` and this are local until the owner asks for the push); `NEXT-SESSION-08.md` says `b3f4066`: use `4c94531`.
- **Update (2026-12-20, latest):** the owner asked for the push: `bowl-and-character` (`b3f4066`, `4c94531`) is published; `origin/bowl-and-character` is at `4c94531`. The notes branch (`bowl-run-notes`) is NOT refreshed by this session; the owner refreshes it or asks. HEAD of an 08 session is `4c94531`.
