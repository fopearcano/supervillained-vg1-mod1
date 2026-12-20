# SV-Bowl status (local, untracked; never stage `SV-Bowl/Run/`)

| | |
|---|---|
| Last prompt completed | **03 Vow** (2.1, 2.2, 2.3; 2026-12-19, Sonnet 5.5 High), after 02 Greenzone, 01 Bowl, 00 Baseline and branch |
| Next prompt | **04 Venice** (`Prompts/04-Venice.txt`: 3.1-3.4), Sonnet 5.5 · High. Start from `NEXT-SESSION-04.md` (the paste-ready context, with the fast-forward step). The human playbacks are deferred by the owner until the game works to the end (not a gate; see the note at the bottom). The owner's OK to record two pixel captures is still open (below). |
| Branch | `bowl-and-character`: 03's commit is **local until the owner pushes it** (`git push origin bowl-and-character`); `origin/bowl-and-character` is at `2126c77` (02) until then. `claude/blissful-darwin-201yw1` is at the base. |
| Last good revision | **`51cd296`** (= `3b679fe`, the game change, plus the two captures recorded: baselines only; HEAD of a 04 session). Detail of `3b679fe`: **`3b679fe`** (03: the vow and the armour; `npm run verify` green, 23 min, 2,436 unit tests; `lock -- check`: both playtests and saves hold, **49 of 51 captures hold, 2 differed by design: recorded afterwards in the commit after it, all 51 hold**). Was: **`2126c77`** (= `5314f6a` plus the seven pixel captures recorded on the owner's OK; `lock -- check pixels`: all 51 hold). Was: **`5314f6a`** (the park and the neighbourhood): `npm run verify` green (2419 unit tests, 36 sub-levels smoked); `lock -- check`: both playtests and saves hold against the re-recorded baselines, **44 of 51 pixel captures hold, 7 differ by design and are not re-recorded** (list below). Previous: `b11d17f` (1.3), then the base |
| Base | **`63faa6f300aab3c7041f454ec45511129e01056e`** = accepted port `a48eab3` + the committed kit. Green: `npm run verify` (exit 0), `npm test` 2382/0, `npm run lock -- check` identical, both web smokes ok. No game file differs from the accepted port. |
| Worktree at the end | clean (`git status --short` empty); only ignored generated outputs (`node_modules/`, `godot/.godot/`, `build/`) and the untracked, locally excluded `SV-Bowl/Run/` |
| Kit | `SV-Bowl/` is TRACKED in HEAD (DRIFT R1): no batch commit may touch it |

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
