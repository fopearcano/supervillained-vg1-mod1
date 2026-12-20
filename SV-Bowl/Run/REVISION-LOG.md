# Revision log (local, untracked; never stage `SV-Bowl/Run/`)

## Entry 00: baseline and branch (prompt 00, Sonnet 5.5, 2026-12-19)

**Verified base SHA:** `63faa6f300aab3c7041f454ec45511129e01056e` ("Add files via upload": the kit) on top of the accepted port's last commit
`a48eab392f47cff0870f374751d7824dc7d2b290` ("Godot port 18: the ledger: the Pages workflow's first real run").
**Branch created:** `bowl-and-character` at exactly `63faa6f` (it did not exist; `git switch -c`). The session's own branch
`claude/blissful-darwin-201yw1` is at the same SHA. Nothing pushed, tagged, stashed, reset or published; no tracked file edited.
**Scope of this entry:** none changed (baseline only). Changed scopes of later prompts go below, one entry each.

### Evidence that the checkout is the completed, accepted Godot game
- `docs/godot-port/STATUS.md` line 3: "The port is done (phase 18, the switch-over, 2026-12-18). Godot is the game; the TypeScript game is kept in git under the tag
  `web-ts-final` (`68282d6`)"; phase row 18 "done (open: the tag's push awaits the owner's approval; the Pages setting)"; last green `npm run verify` 2026-12-18 on `4bc1610`.
- the tree: `godot/project.godot` (Godot 4.8, Compatibility), no `src/`, `index.html`, Capacitor dirs (removed by `f0acbc7`); `package.json` scripts are the post-switch names
  (`test`, `smoke`, `playtest`, `lock`, `verify`, `build`...); root `CLAUDE.md` is the Godot rewrite; the game is `godot/`.
- `git diff a48eab3 HEAD -- . ':!SV-Bowl'` is empty: the kit commit changed no game file.
- Not done / not interrupted: the port is not touched; the tag `web-ts-final` does not exist in this shallow clone (no tags fetched) and was not needed.
- **Open items of the port that remain open** (not this task's): the tag's push, the Pages setting, the owner's phone checklist and iOS run (STATUS).

### Environment
- Host: Linux 6.18 (cloud container, 4 cores, 16 GB), bash; project path `/home/user/supervillained-vg1-mod1`, game project `godot/`. Not Windows (DRIFT R4).
- Tools: Godot `4.8.stable.official.6b1d9928d` (installed; templates not re-checked), Node v22.23.5, npm 10.9.9, Python 3.13.18, ffmpeg 6.1.1, git 2.43.0, jq 1.7,
  xvfb-run present (no `--version`), Chromium/Playwright preinstalled by the container.
- Setup run: `npm install --no-audit --no-fund` (exit 0), `npm run prepare` (exit 0: "508 scripts parsed, no parse error", 1m28s). `npm run setup` was **not** needed (Godot present).
- Worktree: clean (`git status --short` empty) before and after every command. Ignored generated outputs created: `node_modules/`, `godot/.godot/`, `build/`. Untracked, excluded locally:
  `SV-Bowl/Run/` (via `.git/info/exclude`).
- Isolated profile: every command ran with `XDG_DATA_HOME=/home/user/supervillained-vg1-mod1/build/xdg-baseline`, and the runners empty `user://automation/<runner>/storage/` themselves.
  No owner save exists in this container; nothing was installed, exported for release or published.

### Commands run and results
(see `baseline/results.tsv` for the queue; exit codes and seconds are copied into STATUS.md when the queue is done)

| # | command | result |
|---|---|---|
| 0a | `npm install --no-audit --no-fund` | exit 0 |
| 0b | `npm run prepare` | exit 0, 508 scripts parsed |
| 0c | `flock build/godot.lock npm test` | **2382 tests, 0 failures**, 10m38s (equals the ledger's 2,382); log `logs/00-npm-test.log`. The one logged `ERROR: [audio] no sound bandPulley` is inside an `expect_errors` test. |
| 1 | `npm run verify` (queue 1) | exit 0, 1459 s |
| 2 | `npm run lock -- check` | identical to baselines, 395 s |
| 3-9 | `npm run playtest` x7 (first/knight, first/alpha, 1.1-1.2 save, 1.3 x2, 8.3-8.4 x2) + 1.1-1.3 refusal | all exit 0; knight run byte-identical to the committed baseline (`compare-playtest`, `compare-save`) |
| 10-13 | `npm run smoke` scenes / groups / edition / 1.3 --auto | all ok, 0 errors |
| 16-20 | `npm run trace` 1.3, 8.3, 1.5, park ambush, park walk | written to `baseline/traces/` |
| 14b, 21b, 22b | `npm run build`, `npm run smoke:greenzone`, `npm run websmoke -- --full` | exit 0 (the first attempts failed on my isolated profile hiding the export templates) |

Full table with durations: `baseline/RESULTS.md`.

### Pending checks (carry to later entries)
Every human timing and comprehension observation (TIMING.md); phone/device and touch passes; Windows run; runtime count of 7.9's errand stores; runtime
treat count laid in 1.3; runtime confirmation that 8.4 has no bowl; screenshots of 1.3/8.3/8.4 (no recipe exists); sideways passes of the same.

---

## Entry 01: the bowl pilot, scene 1.3 (prompt 01, Sonnet 5.5, 2026-12-19)

**Starting SHA:** `63faa6f` (branch `bowl-and-character`, clean). **Scope:** scene 1.3 only (its script, the Treat arcs of its second walk), one narrow
engine opt-in, the missing fixture recorder, tests, the active docs. Not touched: 1.2 and every other scene, 8.3, 8.4, the park, config, the kit, the
unchanged `happens`/title/source of 1.3 (framing belongs to 13), `docs/screens`, the 51 captures.
**Result:** commit `b11d17f` ("The bowl pilot: scene 1.3 plays instead of asking"), local only, on `bowl-and-character`; `npm run verify` green on the tree it commits (947 s, `logs/02-verify-final.log`).

### Files

- `godot/src/content/campaign/chapters/ch1.gd`: `script_1_3` rewritten; new `BOWL_ARCS` (17 reserved points) and `_paw_ask()`.
- `godot/src/story/walk/forage.gd`, `walk_step.gd`: the opt-in walk option `treatArcs` (`ForageWalk.arcs`, `Forage._reserve`); empty = the old call.
- `godot/tools/record_chapter_fixtures.gd` + `package.json` (`record-chapters`): the Godot-side recorder of the chapter goldens (new; DECISIONS.md).
- `godot/tests/fixtures/campaign/{skeleton,text}/1.3.json`, `literals/ch1.json` (1.3's part): re-recorded by that tool; `test_chapter_scripts.gd` unchanged and green.
- `godot/tests/unit/test_bowl_pilot.gd` (new, 15 tests); `test_ch1_hooks.gd` retires the TS-recorded `1.3-lane` case (fixture untouched, reasons in the file).
- `docs/baselines/{playtest-first,playtest-random}.md`, `save-first.json`, `save-random.json` re-recorded, `docs/baselines/README.md`, `docs/STORY.md` (1.3 row), `DECISIONS.md`, `CLAUDE.md` (command + rule).

### What 1.3 does now (ordinary path, no tap)

REACH THE WATER BOWL. Sbrimbrulòn sips (the `eat` clip, the drink sound, every 1.6 s) and the pug's invitation shows once as a bubble; from 2.2 s, when
he comes within 2.6 tiles of the rim, the pug steps to the toll's stand (rim + 0.6 tiles up-screen) in the dream toll's pose (turned to the rim, the `eat`
clip, 1.4 s) and says YOU KNOW THE TOLL.; 1.8 s later the gang springs out: Zampanò is frightened (`scared`, `AMBUSH.SCARE_TIME` 2.4 s, the stick held
through it is ignored, then used at once), Jack runs in, "BARK BACK!" (once, if he has not barked); at 0.55 s Watson drags the rim to (14.6, 2.4) (hit, a 0.3 s
slide, one CLONG.); 1.3 s after the jump Jack laughs HA! HE JUMPED! (not if the bark chased him). A bark in the fright frees him at once, the gang recoils (hurt
emote, knocked back) and a late one is answered by a YIP!. Then REACH SANTINA'S GATE.: checkpoint 6, Jack stands in the east gate and bounces him back (told once),
Treats lead down the hedge gap, fork at the corner (inside bend 4-5 bones, outer sweep through the south opening 7), rejoining up the far gap; at gate 8 `longWay`
and the first bowl memory are applied and the line shows as a 2.6 s caption (a tap skips it after 0.4 s, none is asked). The paw question, only after he has left
the pug (> 3.4 tiles), come back to within 1.8 and stood 0.5 s (a notice then says BAGNASKIZ WAITS. PRESS THE ROUND BUTTON TO FACE HIM / PRESS J TO FACE HIM), and a
fresh press at least 0.3 s after it armed: once; apology -3 Supervillained + `pawOffered` + "AND THE OTHER ONE."; refusal free + "THE WATER IS NOT LOOKING AT YOU.".

### Tests and measurements (all under `XDG_DATA_HOME=build/xdg-p01`, seed 1)

- `npm test -- test_bowl_pilot`: 15 tests, 0 failures. `npm test -- test_chapter_scripts` / `test_ch1_hooks`: 0 failures. Full `npm test` after the change: 2394 tests, 1
  failure (`1.3-lane`, the retired case), fixed as above (log `logs/01-npm-test-1.log`).
- Scripted routes, steps at 60/s (the walk home only): direct 295 (4.9 s), inside bend 281 (4.7 s), outer sweep 373 (6.2 s); Treats eaten 10 / 10 / 13 (of 20 laid, 17 reserved).
- Autopilot 1.3: 10.6 s, walk 9.8 s (baseline 22 s, walk 16 s incl. a 7 s pilot stall at the hedge gap), 10 Treats eaten (baseline 0), Supervillained 10 -> 10 (the paw is
  optional; the old first-policy run paid -3). Whole campaign (re-recorded): 36.5 min, 591,333 draws, ending KNIGHT; Level 1 65 s (was 77), action 30 s (was 36; level 1 holds the
  park); levels 2-8 move by -4..+9 s (a shifted random stream and +3 Supervillained, nothing else touches them); the 51 captures hold.
- Words and taps, ordinary path: old 2 cards, 6-7 say lines, 1 forced ask, ~75 words, 7-8 taps; new 1 timed caption (10 words), 4 bubbles in motion (15 words), 0 taps.
- Visibility: rim, pug, Watson, Jack and Zampanò sit inside the goal pointer's visible band at 216x400, 430x200 and 341x211 when the rim is dragged away.

### Before / after exchange (VOICE.md)

Before: BAGNASKIZ: "(HE PUTS HIS PAW OVER THE BOWL.) SIGNOR VILLANO. YOU KNOW THE TOLL. THE USUAL APOLOGY." / JACK: "EVERYBODY! COME AND WATCH!" -> a forced question, THE PAW,
ZAMPANO. After: BAGNASKIZ (paw down in the toll's pose, as a bubble): "YOU KNOW THE TOLL." -> the gang springs out, CLONG. -> JACK: "HA! HE JUMPED!" -> the walk home.
Why it reads better: the demand is the one phrase the dream's tolls and 8.3 repeat, so it keeps only that; the explanation ("THE USUAL APOLOGY") and Jack's announcing
to an audience are gone because the player has just *seen* the pug cover the water; Jack needs an audience, so he laughs after the jump instead of calling one.

### Story check without the Book (observer's view; human check PENDING)

- Another dog drinks freely: sip clip + sound + invitation bubble. *Gap:* Sbrimbrulòn's sip is the `eat` clip at 16 px scale; whether it reads as drinking is unproven.
- The pug covers the water and demands the toll from Zampanò: pose + bubble. *Gap:* the bubble does not name Zampanò (the old line began SIGNOR VILLANO.); who is
  singled out rests on the pug's turning to him; the old `happens` card (unchanged) names the toll.
- Why the detour: Jack stands in the east gate and bounces him; the Treats lead down the gap. *Gap:* "NOT THIS WAY, SIGNOR!" and the cut-off notice only show when he tries the gate.
- Voice, gesture, CLONG: present muted except the bubbles' words; the hit and CLONG are visual (slide + bubble). Human comprehension: PENDING.

### Input and camera assumptions from prompt 00, now

Held bark: key echoes are ignored (`keyboard.gd:49`) and a queued press older than the arming is ignored (0.3 s guard, tested); a held touch BARK is not auto-repeated (code,
not a device test). Interact re-entry and a double press: tested (second press asks nothing). Camera: the prank is in view upright and sideways (tested). Still PENDING: touch, a
held stick through the recovery on a device, Android Back, pause mid-fright, RESTART SCENE (a new scene: the script is rebuilt, state per build).

### For prompt 02 (the 1.2 side of the handoff, recorded, not done)

1.2 ends with two walks to marker 1 = (13.5, 3.5) (the bowl's marker) and `THERE WAS A GATE...`; the glitch and the 1.3 entry card follow; 1.3 re-places him at (10.5, 3.5)
facing E and the bowl at (13.5, 3.5). To avoid replaying the lane: end 1.2's last walk where 1.3 starts, or start 1.3 at 1.2's end marker (the bowl would then be at 3 tiles, not 6).
The 1.3 prank now runs 2.2 s minimum before the toll (the invitation's moment), so a longer approach from 1.2 should not add more waiting.

### Verification of entry 01 (commands, exits, seconds; `pilot/results.tsv`)

| command | result |
|---|---|
| `npm test` (first full run after the change) | 2394 tests, 1 failure: `test_ch1_hooks 1.3-lane` (the old scene's TS-recorded case), retired with its reasons; then green inside verify |
| `npm run verify` (first) | failed in the smoke group `menus`: its J-mashing check reached a question by skipping through 1.3, which no longer has one on the ordinary path; the check now uses 1.5's question |
| `npm run smoke -- menus` | ok (26 s) |
| `npm run verify` (final, on the committed tree) | **green**, 947 s: tools typecheck + 201 tool tests, prepare (510 scripts), 2396 unit tests 0 failures, sounds, edition filter, tools-data, version, record-config, licenses, the full smoke |
| `npm run lock -- check` (after `lock -- record playtest`) | "the locks hold" (394 s): both playtests, both saves, 51 captures |
| `npm run record-chapters -- --only=1.3 --literals=ch1 --check` | would change 0 files (idempotent) |
| `npm run trace -- --story=1.3` | `pilot/trace-1.3-pilot.jsonl` + `trace-1.3-summary.txt` (1.3 = 633 steps; walk 588) |

Edits made while a lock was running: `smoke.gd` (the menus check) during `lock check`; no capture or playtest reads it, and the final `lock check` ran on a tree whose only later change was nothing.
Not run: `smoke:greenzone`/`websmoke` (no scene or edition file changed that they load; the edition filter and tools-data checks inside verify passed), `screens` (no recipe covers 1.3), device passes, Windows.

### Remaining manual checks (all PENDING)

The whole of PILOT-PLAYBACK.md (muted first, then with sound, then touch, then sideways on a device), the "who is singled out" gap, the sip's readability, the held-stick and Android Back passes,
and the human timing comparison (TIMING.md): the pilot scene's autopilot play is 10.6 s against 22 s, **forced reading and tapping fell by about 75 words and 7-8 taps; active play did not grow
by itself** (the new route's walk is 4.7-6.2 s scripted at full pace; the old autopilot's 16 s included a 7 s stall): if the human comparison shows a shortfall in the ordinary run, QA.md
step 5 applies (the Extend route through another existing play space), not slower movement.

---

## Entry 02: the park and the neighbourhood (prompt 02, Sonnet 5.5, 2026-12-19) - DONE: commit 5314f6a

**Starting SHA:** `b11d17f` (branch `bowl-and-character`, worktree clean). `SV-Bowl/Run/` was missing from this container; restored from `origin/bowl-run-notes` (README-RESTORE.md), kept untracked and in `.git/info/exclude`.
**Scope:** scenes 1.0 (the entry body, `happens`), 1.1, 1.2 (and its handoff to 1.3's spawn), 1.4, 1.5 (the sentence). Not touched: 1.3's script (unless the alignment cannot be done on the 1.2 side), 8.3/8.4, every dream scene, the chapter-entry renderer, the standalone Green Zone edition.
**Profile:** `XDG_DATA_HOME=build/xdg-p02`, every Godot command under `flock build/godot.lock`. The pilot playtest (PILOT-PLAYBACK.md) has NOT happened: every comprehension, readability and duration claim below is pending.

### RESULT of entry 02

**Commit:** `5314f6a` ("The park and the neighbourhood: scenes 1.0, 1.1, 1.2, 1.4, 1.5 play instead of explain"), local on `bowl-and-character`, nothing pushed. `npm run verify` green on the tree it commits (`p02/verify-final.log`: exit 0, 2419 unit tests 0 failures, 36 sub-levels smoked, the flow and edition groups ok; about 24 min).
`SV-Bowl/` and `SV-Bowl/Run/` are not in it.

#### Files (tracked, in the commit)
- `godot/src/content/campaign/chapters/ch1.gd`: 1.0's `happens`; 1.1, 1.2, 1.4, 1.5 scripts; `LAWN_ARCS`, `LANE_ARCS`, `KEEP_AWAY_ARCS`, `BOWL_SPAWN_X/Y`. 1.3 is NOT touched.
- `godot/tools/record_chapter_fixtures.gd`: `--meta=<id>` (a sub-level's title/happens/source in `campaign/chapters.json`), `--literals` may end at a chapter's last sub-level. `CLAUDE.md` (the command's line).
- fixtures re-recorded by it: `campaign/{skeleton,text}/{1.1,1.2,1.4,1.5}.json`, `campaign/literals/ch1.json`, `campaign/chapters.json` (1.0's `happens`). `story_chapters/chapters.json` and the card-layout goldens are untouched.
- tests: `godot/tests/unit/test_park_and_lane.gd` (new, 23 tests); `test_ch1_hooks.gd` (PICKS / RENAMED / ADDED_* / TS_RANGES, all ten TS cases kept); `test_chapter_scripts.gd` (its transcribed-1.1 proof reads `tests/samples/campaign/ts/`, the TS's 1.1 records as they were); `test_story_card_layout.gd` (`_chapters()` = the TS's chapters fixture); `test_summary.gd` (`DELIBERATE_HAPPENS`: 1.0).
- docs: `docs/STORY.md` (rows 1.0 to 1.5), `DECISIONS.md` ("The park and the neighbourhood"), `docs/baselines/README.md` (History) and the re-recorded `playtest-{first,random}.md`, `save-{first,random}.json`, `docs/BACKLOG.md`.

#### What the scenes do now (ordinary path)
- **1.0** entry card: LEVEL 1 / The Greenzone / EAT THE TREATS BEFORE HUNGER WINS. (+ the replay note). The park, its briefing, tips and the edition are untouched (smoke `walk`, `menus-walk`, `--edition=greenzone` green inside verify; `smoke:greenzone` not run: nothing the edition loads changed).
- **1.1** cards HE DOZES OFF. / CLONK / SLAP! (one line each), Watson OOPS, MAN. IT SUITS YOU., a 0.9 s wait for Confusione's run-in, THE WHOLE LANE SAW. / I WAS KEEPING MY HEAD UP., both exit moves, the bucket memory straight to the Book; the walk has 12 reserved Treats (lead up the lawn, a rising curve over the yard, a shorter turn along its foot).
- **1.2** no heading cards; Professor lines name courage / great heart / wisdom / self-respect / honour; Confusione's corner cue is a bubble at the armchair; Jack steps aside, the other dog trots through (waits 0.8 + 1.1 + 0.6 s), EVERYBODY EXCEPT YOU.; GET PAST JACK. DO NOT TURN BACK.; then THROUGH THE GATE TO THE BOWL. ends within 0.8 tiles of (10.5, 3.5) (no `goal`: a goal clears the Treats round it; the scene's own pointer rings the spot). 6 reserved Treats: 3 to the gate, 3 past Jack.
- **1.4** no card, Gomona MINE NOW, FOUR-EYES., Santina THEY TOOK MY BALL. NOTHING MATTERS. IT WAS RED., then the walk with the banter in motion (1.2 s, 3.4 s); the pair range more ground (Gomona r 1.3, Menomale r 1.5), 10 reserved Treats round the outside; the return and the dash as before with Santina's admission at the gate.
- **1.5** no HOME card; the Professor, the promise question (both answers), the walk, the ball by the bed, the bed memory kept silently, the Venice aside, IF I WERE A KNIGHT, THEY'D LET ME DRINK. (a normal say, once), a 0.8 s wait, the sail card.

#### Handoff 1.2 -> 1.3 (DRIFT C-1.2/1.3: done on the 1.2 side)
1.2's last walk ends within 0.8 of (10.5, 3.5), where 1.3's `set_stage` places him; he arrives heading along the lane (SE on the screen) and 1.3 turns him to E across the glitch and its card: the turn is not shown, not changed (1.3 untouched). Nothing of the lane is walked twice: 1.3's first walk lays no Treat; its arcs start at x 12.5 (>= 2 tiles past the spawn); the lane's Treats end at x 10.0. Jack's gap lies behind him. Test: `test_1_2_ends_on_the_spot_1_3_begins_on`.

#### Tests (all under `XDG_DATA_HOME=build/xdg-p02`, seed 1)
- `npm test -- test_park_and_lane`: 23 tests, 0 failures. Full `npm test` (inside verify): 2419 tests, 0 failures.
- Lessons, every path: jump/stand/won race = +12 Supervillained +2 Sentiment; look/look away/lost = +10, 0; counsel/stand/won = +15, +4; jump/look away/lost = +7, 0; five shards each time, five LESSON notices first time, none on a replay, the Book holds each once.
- Jack: 14 pushes without a bark open the gap (NOPE! x14, the hint at the 3rd and 8th push); 3 barks open it too.
- 1.5: both answers, the sentence once, between Venice and the sail; ballPromise/+3 Sentiment only with the promise; Book = the bed memory only; a press inside the 0.15 s guard is dropped, no press for 3 s keeps it, a fresh press ends it; mashing keeps it >= 9 frames; a replay shows it once and leaves the Book as it was; the box takes <= half the view at 216x400, 430x200, 341x211, 320x198 (tallest 84, 48, 58, 58 px).
- Mutation checks (one plausible mutation each, test run, file restored, inside one hold of the lock; `p02/mutate.sh`, `mutate2.sh`): the dog's wait 1.1 -> 0.1 (first survived; the test now presses every frame and fails it), Confusione's wait 0.9 -> 0.1, the thought moved after the sail card, a lane Treat in Jack's gap, the bucket memory dropped, the thought only after the promise: all caught.
- `npm run record-chapters -- --only=1.1,1.2,1.4,1.5 --meta=1.0 --literals=ch1 --check`: would change 0 files.

#### Measurements: the autopilot, "first" answers, seed 1, steps at 60/s (`p02/split-before.txt` = 63faa6f's script + pilot b11d17f, `split-after.txt`)
| scene | walk (before -> after) | reading | other | lines/cards/questions | words | Treats eaten |
|---|---|---|---|---|---|---|
| 1.1 | 3.9 -> 4.5 s | 4.3 -> 2.9 s | 0.7 -> 1.6 s | 5/4/0 -> 3/3/0 | 86 -> 20 | 0 -> 10 |
| 1.2 | 12.5 -> 11.8 s | 15.2 -> 11.3 s | 0.8 -> 2.8 s | 23/7/2 -> 21/1/2 | 410 -> 175 | 5 -> 11 |
| 1.4 | 2.6 -> 2.2 s | 6.2 -> 2.8 s | 2.6 -> 2.6 s | 11/2/0 -> 6/0/0 | 149 -> 34 | 0 -> 0 |
| 1.5 | 1.4 -> 1.4 s | 3.9 -> 3.4 s | 0.8 -> 0.9 s | 5/2/1 -> 5/1/1 | 99 -> 53 | 0 -> 0 |
| four scenes | 20.4 -> 19.9 s | 29.6 -> 20.4 s | 4.9 -> 7.9 s | | 744 -> 282 | 5 -> 21 |
Total of the four: 54.9 -> 48.2 s. Whole campaign (docs/baselines, re-recorded): first policy 36.1 min (was 36.5, draws 589,650 vs 591,333), random 36.0 min; level 1 63 s (65), action 34 s (30); levels 2-8 -11..+4 s on a shifted stream, floor 150 s holds. Scripted hand routes (1.1, steps at 60/s from the walk's start to the gate): rising curve 391 steps (6.5 s, 8 of 15 Treats), shorter turn 395 (6.6 s, 9), direct 391 (6.5 s, 9: the direct line passes most of the turn's Treats). 1.2 lane walked by hand with 3 barks: all 6 Treats, once each. **Shortfall, stated openly:** the four scenes' automated time fell by 6.7 s and their walking did not grow; the Extend arcs added pickups, not seconds, to the autopilot; a wider keep-away (radius 1.6, Gomona's and Menomale's centres 2 tiles apart) was tried and gave 2.8 s against 2.2 s with 18 Treats laid, so it was reverted. QA.md step 5 applies if the human comparison confirms it (BACKLOG). No human timing exists: pending.

#### Before / after exchange (VOICE.md; 1.2, outdoors)
Before: [card OUTSIDE / TWO GARDEN GATES, AND JACK IN BETWEEN, 1.8 s] JACK: "GO ON, GO ON. EVERYBODY PASSES. (THE OTHER DOG TROTS THROUGH.)" ... JACK: "EVERYBODY EXCEPT YOU." -> the walk.
After: the lane shows, the other dog trots up to him; JACK steps aside: "GO ON. EVERYBODY PASSES." -> the dog is through the gap, Jack steps back in -> JACK: "EVERYBODY EXCEPT YOU." -> GET PAST JACK. DO NOT TURN BACK. (next existing action: the lane walk with three Treats up to him and the bark that opens him).
Why it reads better: the parenthesis described what the screen now shows; the card named the place the lane already shows; the two-beat line keeps its turn (everybody / except you) and lands after the dog has really gone through (tested: the dog is past x 8.45 and Jack is back in the gap when the second line starts, even for the fastest reader).

#### Story check, ordinary run, without the Book (human check PENDING for all)
- **1.0** (the park belongs to the neighbourhood; three dogs scare him; a bark frees him): carried by the park scene (unchanged) and its tips. Gap: the entry card no longer says BARK HIM OFF; the park's briefing and tip queue teach it (read, not played by a person).
- **1.1** (the audience; the bucket slips; the helmet later): the slit, the walk-on notice, SLAP!, THE WHOLE LANE SAW., I WAS KEEPING MY HEAD UP. Gap: the bucket-as-helmet comparison is only in the Book now (BOOK action); 2.1's helmet repeats the effect.
- **1.2** (five lessons, Jack's exception): each named in a line, shown by the walk/race/choice and the lesson notice (first run). Gaps: a lost race is answered by SECOND ASHORE. STILL ASHORE. alone (the Doge clause is cut); the gate memory is only in the Book.
- **1.4** (whose ball; he stands up for her; he runs off with it): THEY TOOK MY BALL. before play, the carried-ball label, her admission at the gate, the dash. Gaps: Santina's heat-death line is cut by the kit's copy; "the ball is in his mouth" is the carry label, no longer a card.
- **1.5** (the ball by him; a knight would be allowed to drink; the sail): the thought after the Venice aside. Gaps: why *this* dog wants armour needs the 1.3 sip (human check of the pilot pending); the last card no longer says HE IS ASLEEP. (the kit's copy; the sleep is the bed, the yawn and EVEN KNIGHTS SLEEP.).

#### Locks
`npm run lock -- check` (`p02/lock-check.log`, 6.9 min, exit 1): the two whole-campaign playtests and their saves HOLD against the re-recorded baselines (first 36.1 min, 589,650 draws; random 36.0 min, 583,094 draws; both ending KNIGHT, 0 flagged). **Pixels: 44 of 51 hold, 7 FAIL, all by design and NOT re-recorded** (the instruction: never record pixel baselines together with a game change; CLAUDE.md asks the owner's OK for a visible change): `gz-card` (1.0's one-cue entry card), `story-1.1-visor` and `story-1.1-walking` (objective copy + the lawn's Treats; side by side in `p02/cmp-story-1.1-*.png`), `story-pause` and `story-pause-resumed` (1.2's dark-corner objective), `story-snap` (draws 378 -> 366, and pixels) and `story-professor` (draws 602 -> 590) (1.5 without its HOME card and lines). To record them once approved: `npm run lock -- record pixels --only gz-card,story-1.1-visor,story-1.1-walking,story-pause,story-pause-resumed,story-snap,story-professor`, in a commit of its own. `lock -- check` is therefore RED at this commit on those seven only.

#### Remaining manual checks (all PENDING; see PLAYBACK-02.md)
The human playthrough of 1.0-1.5 (muted first); lessons readable without the Book and on a replay; the sentence's beat with held and rapid input on a device; the arcs on a phone (portrait and sideways); the 1.2 -> 1.3 transition watched; timing comparison (TIMING.md); the two pixel captures' re-record after the owner has seen them; the park's ambush with and without a bark by hand (still pending from 00).


---

## Entry 03: the vow and the armour (prompt 03, Sonnet 5.5, 2026-12-19) - DONE: commit 3b679fe

**Starting SHA:** `2126c77` (branch `bowl-and-character`, worktree clean). The container's clone began at `b11d17f` (a stale local `origin/bowl-and-character`: the clone predates the push of 02);
the owner said to fast-forward: `git fetch origin bowl-and-character && git merge --ff-only origin/bowl-and-character` (nothing rewritten). `SV-Bowl/Run/` was restored from `origin/bowl-run-notes`, unstaged, excluded.
**Scope:** sub-levels 2.1, 2.2, 2.3 (`ch2.gd`), their fixtures, tests, STORY.md rows, DECISIONS.md, the playtest baselines. Not touched: 1.x, 3.x-8.x, 8.4's bowl, the chapter-entry renderer and `happens`/`ch.intro` (13), the kit, the 51 pixel captures (two differ by design, NOT recorded), any scene outside level 2.
**Profile:** `XDG_DATA_HOME=build/xdg-p03`, every Godot command under `flock build/godot.lock`. Human playbacks (PILOT-PLAYBACK.md, PLAYBACK-02.md, PLAYBACK-03.md) have NOT happened: every comprehension, readability and duration claim is pending.

### RESULT of entry 03

**Commit:** `3b679fe` ("The vow and the armour: scenes 2.1, 2.2, 2.3 play instead of explain"), local on `bowl-and-character`, nothing pushed. `npm run verify` green on the tree it commits (`p03/verify-final.log`).
`SV-Bowl/` and `SV-Bowl/Run/` are not in it.

#### Files (tracked, in the commit)
- `godot/src/content/campaign/chapters/ch2.gd`: the three scripts; `ALMS_ERRAND` (six pockets, `ALMS_ARCS`), `FARMS_ERRAND` (a static var now, `FARM_ARCS`), `GATE_ARCS`, the door and gate constants, `_gate_prop`, `_slide_gate`.
- `godot/tools/record_chapter_fixtures.gd` + `CLAUDE.md`: `--head` (the strings above a chapter's first sub-level, ch2.gd's ALMS_ERRAND). Fixtures re-recorded by it: `campaign/{skeleton,text}/{2.1,2.2,2.3}.json`, `literals/ch2.json`. `--check`: would change 0 files.
- tests: `godot/tests/unit/test_vow_and_armour.gd` (new, 18 tests; `SV_SPLIT=1` / `SV_SLOW=1` run the measurement and the whole-scene checks), `test_ch2_ch3_hooks.gd` (PICKS / RENAMED / ADDED_NOTICES; "2.1-helmet" retired), `test_errand.gd` (CHANGED_ON_PURPOSE), `test_forage.gd` (CHANGED_ON_PURPOSE: the pennon's hideout), `test_campaign.gd` (two period words named as no longer spoken).
- `scripts/godot/test.sh`: the timeout 900 -> 1800 s (the suite takes 15 min here; the tail was being cut off).
- docs: `docs/STORY.md` (rows 2.1-2.3), `DECISIONS.md` ("The vow and the armour"), `docs/baselines/README.md` (History) and the re-recorded `playtest-{first,random}.md`, `save-{first,random}.json`.

#### What the scenes do now (ordinary path)
- **2.1** no opening card: the great helm has already slipped (the first-slip hint shows at once), the Professor: JERUSALEM, YOU UNDERSTAND. THAT WAS WHAT THEY PREACHED.; WALK TO THE GATE. KEEP YOUR HEAD UP. along 20 reserved Treats on the bends (the helm rises while he walks, falls when he stands or barks); as he passes the house on the corridor two voices, once: "(BEHIND A DOOR) ...EGYPT FIRST..." / 1.4 s later "...NOT A WORD TO THE MEN." (the door is in view for both on 216x400, 430x200, 341x211; 675 steps (11 s) remain to the end of a direct run); when he is within 6 tiles of marker 1 the gate slides 1.5 tiles back in 1 s (as the bowl was dragged); the card ONE STEP AWAY / THE GATE MOVES BACK.; NOBODY SAID ANYTHING ABOUT EGYPT. / NOBODY SAID ANYTHING TO YOU.; the city memory (a line, as before: 2.1's memory is the one the kit keeps in play).
- **2.2** CHAMPAGNE / THE TOURNAMENT; Fulk: TAKE THE CROSS FOR JERUSALEM! WHOEVER GOES, GOES FORGIVEN.; the vow walk (SHOUT YOUR VOW IN THE PAUSES.), the third vow adds the notice A VOW. HE HAS SAID IT ALOUD.; the counts' line is a notice, 1.6 s, then the clerk asks (both answers: RANK FIRST. YOU GO AT THE BOTTOM. / (AT THE BOTTOM, VERY SMALL.)); BAGNASKIZ / VILLEHARDOUIN, THE MARSHAL; SIX OF US GO TO VENICE TO HIRE SHIPS. / CAN I COME? / YOU CAN PAY, LATER. EVERYONE WILL PAY, LATER.; the BARK TWICE card; the alms (GET THE ALMS TO THE BOX BEFORE THE CUTPURSES DO.) in six pockets (south entrance 2, four corners 3 each, the lists 4 with the pug at (21.5, 17.5)); 20 Treats outside the ring; Fulk: GOD COUNTS EVERY DENIER. SO WILL THE VENETIANS.; the list memory to the Book without a line.
- **2.3** CONFUSIONE / ALEAUME, CLARI'S BROTHER; BROTHER. FETCH YOUR SWORD, BELT AND SHIELD.; BARK card; Jack's taunt as a popup once on the approach (9 tiles); the three kit labels (any order); WOOF. (DEEPER.) / IT IS THE HELMET. IT ECHOES.; CHARGE! RUN DOWN THE ROAD.; SBRIMBRULON / PIERRE D'AMIENS, YOUR LORD; TRY SOMETHING THAT HITS BACK. MY SQUIRES HAVE STICKS.; the SWORD AND SHIELD and RED RING cards; TO THE CRUSADE! / THE HOLY VOYAGE, BROTHER. WE ARE PILGRIMS.; Pierre's order on the follow; no cards before the farm run (BREAD FROM FARMS. WATER FROM THE STREAM.; 6 Treats on the approach and after the bend; the loaves and skins as before: 40 of 44); THE SHIPS WILL COST MORE THAN BREAD.; the mail memory to the Book without a line.

#### Tests (all under `XDG_DATA_HOME=build/xdg-p03`, seed 1)
- `npm test -- test_vow_and_armour`: 18 tests, 0 failures (about 55 s). Whole `npm test` (inside verify): see `p03/verify-final.log`.
- 2.1: shape; the helm down before input, up while walking, down after 0.7 s still or a bark, the hint once; a direct run along the route (door lines once, in order, 1.4 s apart, the door in view; the gate moved exactly 1.5 at the card); the door in view at the three screen shapes; lingering and barking, then through: Egypt heard once, visor cleared, the gate out of reach (> 4 tiles), memory once; Story paragraph without the Book (the city, the gate, Egypt overheard, the gate going back, the question); the arcs laid (>= 14 of 20) on walkable ground and a direct walk eats >= 8.
- 2.2: shape; both clerk answers (meters, the vow notice once at the third, six faces turned, the question 1.6 s after the counts' line); the pockets (18, six, 16 to find, reachable, distinct, >= 3 by the pug, stands clear); the new notices fit upright; **the toll on one run: stopped by a bark (nothing lost), foiled by reaching the denier first (counted, 17 lying), allowed (one denier lost, not counted, one spare, no store offered, no second toll in 25 s), loss kept over a knockdown, the pennon hidden and found, the arcs laid, the quota completes from what is left**; whole-scene checks under `SV_SLOW=1`.
- 2.3: shape; Jack's taunt once; the kit in the order shield, sword, belt (no knight, no strike until the third; +8 once), the charge slower walking (0.8), the farm run at 1.0, Pierre's order once, the spurs hidden and found; the supply run's numbers; whole scene under `SV_SLOW=1`.
- Mutation checks (one plausible mutation each, test run, file restored, inside one hold of the lock; `p03/mutate.sh`, `mutate-b.sh`, logs `mutate*.log`): the door range 6 -> 0.5, the gate step 1.5 -> 0 (first survived: the test compared with the constant; now the literal), the visor starting up, the vow binding at n >= 4, the 1.6 s wait -> 0.1, need 16 -> 17, the toll removed, the knight's +8 -> +9, the taunt range 9 -> 0.5, the arcs of 2.2 removed (first survived: no test counted them; now one does), the farm arcs removed: all caught.

#### Measurements: the autopilot, "first" answers, seed 1, steps at 60/s (`p03/split-before.txt` = 2126c77's scripts; `split-after.txt` this tree; `SV_SPLIT=1 npm test -- test_vow_and_armour`)
| scene | walk (before -> after) | reading | other | lines/cards/questions | words | Treats eaten |
|---|---|---|---|---|---|---|
| 2.1 | 16.7 -> 19.4 s | 3.9 -> 2.4 s | 0.0 -> 0.0 s | 4/4/0 -> 4/1/0 | 71 -> 36 | 13 -> 23 |
| 2.2 | 85.2 -> 85.8 s | 8.7 -> 5.3 s | 0.1 -> 1.8 s (the wait) | 12/5/1 -> 7/3/1 | 267 -> 80 | 43 -> 30 |
| 2.3 | 164.9 -> 163.7 s | 11.5 -> 6.7 s | 0.2 -> 0.2 s | 13/11/0 -> 7/7/0 | 367 -> 116 | 94 -> 64 |
| three scenes | 266.8 -> 268.9 s | 24.1 -> 14.4 s | 0.3 -> 2.0 s | | 705 -> 232 | |
Whole campaign (docs/baselines, re-recorded): first policy 36.2 min (was 36.1), draws 585,263 (589,650); random 36.4 min; level 2 action 266 s (was 256), 2.1 22 s (21), 2.2 87 s (86), 2.3 174 s (173); the 150 s floor holds in every level.
**Shortfalls, stated openly:** (1) the three scenes' automated active time rose by 2 s only (19 s more walking in 2.1, the rest flat); forced reading fell by about 10 s and 470 words, so the total of the three is about 8 s shorter by the autopilot's clock: QA.md step 5 applies if the human comparison confirms it. (2) A farm layout by pockets (the kit's "circuit of farms") was measured at 2.3 walking 149.5 s against 164.9 (a greedy tour by paths 441 against 508) and **reverted**; the same bread and skins lie where the seed puts them. Six Treat arcs on the approach and after the bend leave the walk at 163.7 s (a 14-point trail along the road and the west edge shortened it by 10 s, a straight line of Treats pulls the autopilot along it); the kit's "decisions between cutting past dogs and turning behind a building" is therefore carried by the existing hounds, houses and Jack's cut-off, not by a new layout. (3) The "first" run's kit is 8/12 against 9/12: the spurs were not scented in that run (a hash roll and the route; the piece is laid and found when stood on: tested).

#### Before / after exchange (VOICE.md; 2.2, the field after the vow)
Before: [the faces turn] VOICE: "THEN THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS ON THE PLATFORM, AND EVERY HEAD THAT HAD TURNED TO HIM TURNS TO THEM." -> CLERK: "(A CLERK, WRITING) CRUCESIGNATI: SIGNED WITH THE CROSS. THE COUNTS. THEIR KNIGHTS. THEIR KNIGHTS' KNIGHTS. AND YOU ARE?" -> ASK: NAME, AND WHOSE MAN YOU ARE. -> CLERK: "THE LIST GOES BY RANK. (HE WRITES AT THE BOTTOM.)"
After: [the faces turn to the counts; a notice, THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS., 1.6 s] -> ASK: NAME, AND WHOSE MAN YOU ARE. -> CLERK: "RANK FIRST. YOU GO AT THE BOTTOM." (next existing action: the Marshal's card, then the alms).
Why it reads better: the narrator and the clerk's Latin explained what the crowd's turning already shows and made two taps before the question; the clerk's own dry logic (rank first, you at the bottom) is the whole joke and now lands the moment he is asked, with the stage direction left to the actor.

#### Story check, ordinary run, without the Book (human check PENDING for all)
- **2.1** (the promised city; Egypt overheard; the gate recedes like the bowl): the Professor's line and the objective carry the city; the two door lines (1.2 s popups, one at a time, the house in view) carry Egypt; the gate's slide and the card carry the recession; the questions after it carry the cut-off. *Gaps:* the popup is 1.2 s and 4-5 words each: whether a first-time player reads both while walking is unproven (Zampanò's "NOBODY SAID ANYTHING ABOUT EGYPT." repeats the word after); BABYLON (the plan's other name) is no longer said; "ALWAYS ONE STEP AWAY" is the memory (Book) and the card.
- **2.2** (he calls out to join; the faces turn to the counts; the bottom of the list; the Marshal's face; ships; the pug's later toll): the vow walk and its binding notice; the counts' notice and the clerk's question; the Marshal's card and lines; the toll's own hint and the line. *Gaps:* the pug is not introduced by a line any more (the cut narrator's PUG sentence): recognition rests on the toll's pose, the line YOU KNOW THE TOLL. and the hint (human check; muted recognition pending); the Marshal's "I AM ONE OF THE SIX." is gone, so that Bagnaskiz is one of the six is carried by the card (VILLEHARDOUIN, THE MARSHAL) only; the Latin CRUCESIGNATI and THE GENERAL PASSAGE are no longer spoken.
- **2.3** (borrowed gear; a bigger bark; Jack claims the road; Pierre; bread against glory): the BROTHER line, the taunt popup (1.2 s), the kit labels, the unlock, the cards; Pierre's order popup and rumour; the objective for the farms. *Gaps:* "the road south, weeks of it, every pilgrim pays for his own bread" and Pierre's "THE MONEY IS FOR THE SHIPS" are cut, so why the men need bread rests on the objective and the closing line (THE SHIPS WILL COST MORE THAN BREAD.); Jack's taunt and Pierre's order are 1.2 s popups on the move.

#### Locks
`npm run lock -- check` (`p03/lock-check-1.log`, 9.3 min, exit 1) before the re-record: both playtests and saves differ (expected, below); **two of the 51 captures differ by design and are NOT re-recorded** (the instruction: never record pixel baselines with a game change; the owner's OK): `story-2.1-helm` (the objective copy and the Treats on the plain; the first-slip hint has gone by the shot; `p03/captures/story-2.1-helm.{before,after}.png`) and `story-2.3-second-pickup` (the objective copy; `.before/.after.png`). `npm run lock -- record playtest` (`p03/lock-record-playtest.log`, 8.5 min) re-recorded the playtests and saves. To record the two once approved: `npm run lock -- record pixels --only story-2.1-helm,story-2.3-second-pickup`, in a commit of its own. `lock -- check` is therefore RED at this commit on those two only.

#### Remaining manual checks (all PENDING; see PLAYBACK-03.md)
The human playthrough of 2.1-2.3 (muted first); the door voices and Pierre's order as 1.2 s popups on a phone; recognition of the pug's toll without the narrator line; the Book never opened; touch and keyboard combat on a device; sideways; the timing comparison (TIMING.md). Not run: `smoke:greenzone`, `websmoke` (nothing the edition or the web build's entry loads changed), `screens` (no recipe for these walks beyond the two captures), device passes, Windows.


## Entry 04: Venice and the debt (prompt 04, Sonnet 5.5, 2026-12-20) - DONE: commit 489ef1e

**Starting SHA:** `51cd296` (branch `bowl-and-character`, worktree clean; `git fetch` + `merge --ff-only` brought the clone from `b11d17f` to `51cd296`). `SV-Bowl/Run/` restored from `origin/bowl-run-notes`, unstaged, excluded.
**Scope:** sub-levels 3.1, 3.2, 3.3, 3.4 (`ch3.gd`), their fixtures (`record-chapters --only=3.1,3.2,3.3,3.4 --literals=ch3 --head`), tests, `docs/STORY.md` rows 3.1-3.4, DECISIONS.md, the playtest baselines if they move. Not touched: 1.x, 2.x, 4.x-8.x, 8.4's bowl, the chapter-entry renderer, `happens`/`ch.intro` (13), the kit, the pixel baselines (never recorded with a game change), the shared `Errand.TOLL_LINES`.
**Profile:** `XDG_DATA_HOME=build/xdg-p04`, every Godot command under `flock build/godot.lock`. Human playbacks have NOT happened and are deferred by the owner: every comprehension, readability and duration claim is pending.

### RESULT of entry 04

**Commit:** `489ef1e` ("Venice and the debt: scenes 3.1, 3.2, 3.3, 3.4 play instead of explain"), local on `bowl-and-character`, nothing pushed. `npm run verify` green on the tree it commits (`p04/verify-final.log`: 2,455 unit tests, 0 failures; smoke; the edition's groups). `SV-Bowl/` and `SV-Bowl/Run/` are not in it.

#### Files (tracked, in the commit)
- `godot/src/content/campaign/chapters/ch3.gd`: the four scripts; `BELL_AT_X/Y`, `QUAY_ARCS`, `ISLAND_ARCS`, `FOOD_ARCS`, `_points`, `_along`, `_in_view`; the errand's objective (3.2's things are the old ones) and 3.4's `walk: {treatArcs}`.
- Engine, one narrow opt-in: `godot/src/story/walk/forage.gd` (`ForageWalk.clear_at/clear_radius`, `Forage._clear_near`), `walk_step.gd` (reads the walk option `treatClear`), `content/campaign/chapters/helpers.gd` (`follow_leader` passes `treatArcs` and `treatClear` when present). A walk without them is as it was.
- Fixtures re-recorded by `record-chapters --only=3.1,3.2,3.3,3.4 --literals=ch3 --head` (`--check`: would change 0 files): `campaign/{skeleton,text}/3.1..3.4.json`, `literals/ch3.json`.
- tests: `test_venice_debt.gd` (new, 20 tests; `SV_SPLIT=1` runs the split), `test_ch2_ch3_hooks.gd` (PICKS / RENAMED / ADDED_NOTICES / RETIRED_NOTICES; "3.1-venice" retired), `test_errand.gd` (CHANGED_ON_PURPOSE: the two objectives), `test_venice_plan.gd` (`CHANGED_LINES`: the lines cut or rewritten, held against the TS's plan data and fixture), `test_campaign.gd` (four period words no longer spoken).
- docs: `docs/STORY.md` (rows 3.1-3.4), `DECISIONS.md` ("Venice and the debt"), `docs/baselines/README.md` (History) and the re-recorded `playtest-{first,random}.md`, `save-{first,random}.json`.

#### What the scenes do now (ordinary path)
- **3.1** the walk begins on Pierre's first step (FOLLOW PIERRE.): no speech, no ship catalogue; the bell rings from the start with `clang` and "CLONG." over him, and over the campanile (13, 53) the moment the tower is in the view and at every ring after (tested on 216x400, 430x200, 341x211); Pierre's three lines on the way as before; the Book item and one card (WONDERS BOOK / LOOK TO RECORD A MARVEL.), then LOOK AT THE SHIPS. in any order (+3 Sentiment each, the transports: UISSIERS. HORSES WALK IN THE SIDE DOOR. KNIGHTS WILL RIDE OUT.); eight Treats: one on the dock of each pier and a trail south from the last one along the quay to the pulley's pier; NOW TURN AROUND. COUNT THE EMPTY BERTHS. (as written), the berths (three labels), the card THE SHIPS WERE ALL HERE / TOO FEW MEN CAME TO PAY.; the ships memory to the Book without a line.
- **3.2** I SIGNED FOR 85,000 MARKS. WHERE IS MY ARMY? and the bowl over his head; TAKE THE BOWL ROUND SIX TENTS.; SHOW THE MARSHAL THE BOWL.; SIX TENTS? THE WHOLE ISLAND, LITTLE KNIGHT.; the island errand (COLLECT FARES ACROSS THE ISLAND.; 30 fares, 26 to find, the bowl kept; Bagnaskiz's toll on fares only); the card 50,000 STILL OWED; the third order as a notice (AGAIN. THE GREAT LORDS THIS TIME. TAKE THEIR PLATE.) and TAKE THE GREAT LORDS' PLATE. (five lords); the card 36,000 STILL OWED; HAND THE BOWL TO THE MARSHAL.; THIRTY-FOUR THOUSAND STILL OWED. / I COUNTED THIRTY-SIX. / THEN ONE OF US IS WRONG, AND IT IS NOT THE ONE WHO SIGNED.; `shortfall` 36000; THERE WAS A BOWL, AND IT WAS ALWAYS EMPTY. (shown, KEEP). 18 Treats on the roads round the pug's pitch.
- **3.3** SAINT MARK'S, 1201 / THE MARSHAL REMEMBERS. ZAMPANO WASN'T THERE.; NO MONEY. JUST A PLEA FOR JERUSALEM. TAKE MY PLACE.; the walk to the front; the WEEP button and KNEEL. WEEP WHEN THE CHURCH FALLS QUIET. only there; the first Venetian's SOB... (no notice); YES! YES!; THEY PROMISED THE SHIPS. WE PROMISED THE MONEY.; THE ISLAND, 1202 / THE MEMORY ENDS. THE BILL DOES NOT.; the weeping memory to the Book without a line.
- **3.4** UNTIL YOU PAY, NOBODY LEAVES. NOT A LOAF CROSSES THE LAGOON. and straight to the market: a notice (HIS BOATMEN UNLOAD IT ANYWAY. GET IT TO OUR TENTS.) and BRING THE BOATS' FOOD TO THE TENTS.; six Treats on the south road; HALF A LOAF TODAY. TOMORROW TOO.; FOLLOW THE BREAD SELLER. STAY HIDDEN. (no Treat within 2 tiles of his way, the guards or the awning); STAY CLOSE TO HEAR THE COUNCIL. (none within 4 of the awning); one card, ZARA / ONLY THE LEADERS KNOW. TAKE ZARA FOR VENICE AND THE DEBT CAN WAIT.; BACK TO THE GANGPLANK.; the cross on the cotton hat, I AM OLD AND BLIND. I WILL GO. SOMEBODY HAS TO STEER., WHERE ARE THE TURKS?, FIRST ZARA.

#### Tests (all under `XDG_DATA_HOME=build/xdg-p04`, seed 1)
- `npm test -- test_venice_debt`: 20 tests, 0 failures (about 2.5 min). 3.1: the cards and lines in order and the Book; the bell in three views; the three piers in reverse order with and without the pulley reach the Book and the berths; the quay arcs on legal ground. 3.2: the bowl kept at all five walks, both counts, their order, the shortfall, the purse; thirty fares in the old layout; a fare reaches neither the purse nor the Treats and a Treat is no fare; the arcs outside the pug's range; the toll (a bark, reaching it first, allowed, kept over a knockdown; the second loss's arithmetic: three spare over KEEP, TAKES two); nothing taken far from him. 3.3: the whole scene, a press in the chant pays nothing and is told, two presses in two lulls pay +5 each, no WEEP before the front, no treats in church. 3.4: the whole scene in order; the food errand (18, 16, the arc); no Treat near the stealth walks (the baseline had some); listening pauses and resumes, the bargain is told; a guard's catch sends him back to the seller. The six new cards fit in three views; the two notices keep the upper half.
- Mutation checks (one plausible mutation each, test run, file restored, inside one hold of the lock; `p04/mutate.sh`, log `p04/mutate.log`): the seller walk keeping its treats, the CLONG always over him, the Book after the look, the first Venetian announced again, the fares without a toll, the bowl not carried into the errand, 16 -> 17, an arc point inside the pug's range, `_clear_near` never applied, the weeping paying 6: **all ten caught**.
- Failures met on the way, fixed inside the batch: `test_ch2_ch3_hooks` (the retired case, named tables), `test_errand` (objectives), `test_venice_plan` (three tests: ch3.gd's spoken lines against the TS's plan and fixture: `CHANGED_LINES`), `test_campaign` (four period words), and my own harness (a say needs the autopilot or a tap to go on; a toll staging walks over other fares).
- `npm run smoke -- 3.1 3.2 3.3 3.4`: ok (`p04/smoke-3x.log`). `npm run playtest -- --from 3.1 --to 3.4`: level 3 action 253 s (`p04/playtest-3x.md`).

#### Measurements: the autopilot, "first" answers, seed 1, steps at 60/s (`p04/split-before.txt` = 51cd296's scripts; `split-after.txt` this tree; `SV_SPLIT=1 npm test -- test_venice_debt`)
| scene | walk (before -> after) | reading | other | lines/cards/questions | words | Treats eaten |
|---|---|---|---|---|---|---|
| 3.1 | 57.4 -> 57.3 s | 3.4 -> 2.4 s | 0.1 -> 0.1 s | 3/4/0 -> 1/4/0 | 101 -> 46 | 0 -> 3 |
| 3.2 | 115.8 -> 122.8 s | 7.6 -> 4.3 s | 0.2 -> 0.2 s | 12/4/0 -> 6/3/0 | 263 -> 69 | 50 -> 46 |
| 3.3 | 7.3 -> 7.3 s | 2.9 -> 2.4 s | 0.1 -> 0.1 s | 3/3/0 -> 2/3/0 | 76 -> 39 | 0 -> 0 |
| 3.4 | 74.9 -> 73.0 s | 6.2 -> 3.4 s | 0.2 -> 0.2 s | 9/4/0 -> 5/2/0 | 195 -> 62 | 20 -> 18 |
| four scenes | 255.4 -> 260.4 s | 20.1 -> 12.5 s | 0.6 -> 0.6 s | | 635 -> 216 | |
The notices of 3.2 and 3.4 are not counted in the words above (about 20 words; they come while he walks). Whole campaign (docs/baselines, re-recorded): first policy 36.3 min (was 36.2), draws 589,519 (585,263); random 36.4 min; level 3 action 252 s (was 242): 3.1 60 s (61), 3.2 123 s (114, walk 119 from 107), 3.3 10 s (11), 3.4 72 s (76, walk 68 from 70); the 150 s floor holds in every level.
**Shortfalls, stated openly:** (1) 3.1 is flat: the autopilot does not take the pier spurs or the pulley trail (it eats three of the eight), so the "richer turn towards the pulley" is an offer that the autopilot's clock does not show; whether a person takes it is pending. Nothing in the existing mechanics makes the three LOOK stops a longer route than the map already does. (2) 3.2's +7 s of walking comes from the Treat roads (the autopilot is drawn along them), not from the fares: **the kit's "redistribute fares among camps" was tried and reverted** (five camps of 7/5/8/5/5 fares: the errand's walk 76 s against 83 s on its own, the same trap as prompt 03's farm pockets); the fares lie where the seed has always put them. (3) 3.4 is 2 s shorter (the south-road arc shortens the autopilot's route, as a straight line of Treats does); it is a Shape scene (no growth owed), and the kit asks for the arc and the choice to cut across, not for a longer route. Forced reading fell by about 7.6 s and 420 words, so the four scenes are about 2.6 s longer by the autopilot's clock, almost all of it in 3.2's walking: QA.md step 5 applies if the human comparison confirms a shortfall (3.1's and 3.4's Extend/Shape routes).

#### Before / after exchange (VOICE.md; 3.4, the ban on bread)
Before: DOGE: "YOU ORDERED SHIPS FOR AN ARMY. I BUILT THEM. FOR A YEAR AND A HALF NO MERCHANT OF MINE HAS TRADED. NOW PAY WHAT YOU PROMISED." -> "AND UNTIL YOU PAY, NOT A LOAF CROSSES THE LAGOON." -> VOICE: "NOBODY LEAVES THE ISLAND. THE CAMP COUNTS ITS BREAD." -> card THE LANDING: THE BOATS COME ALL THE SAME... -> PIERRE: "THE DOGE SAYS NO BREAD, AND HIS BOATMEN UNLOAD IT ANYWAY. UNPAID, THEY WILL TAKE IT BACK IF THEY CAN. THE DOGS OF THE ISLAND ARE HUNGRY TOO. BRING WHAT YOU CAN TO OUR TENTS, LITTLE ONE."
After: DOGE: "UNTIL YOU PAY, NOBODY LEAVES. NOT A LOAF CROSSES THE LAGOON." -> [the market, the boats at the jetty] -> notice HIS BOATMEN UNLOAD IT ANYWAY. GET IT TO OUR TENTS. and the objective BRING THE BOATS' FOOD TO THE TENTS. (next existing action: the food errand).
Why it reads better: the contract recap told the player what the Doge's anger already said, then the narrator and a card told the ban a third and a fourth time; the Doge's one threat is the line worth keeping (it is his, and it holds the three things the scene is about: the debt, the island, the bread), and the bread lying on the quay shows what Pierre's speech explained. The player goes from the ban to the pickup.

#### Story check, ordinary run, without the Book (observer's view; human check PENDING for all)
- **3.1** (the fleet in wonder; the spaces left by the missing passengers; the ships were delivered, too few came to pay): the walk, the bell's CLONG over the tower, the three named marvels, Pierre's turn-around line, the three berth labels, the card. *Gaps:* the connection of the bell to the bowl is the sound and the word (and the tower), nothing says the bowl; whether a person hears it as the bowl's is unproven. The marvels' names appear as floating labels when LOOKed at, not on approach (the kit: "name ships at LOOK"). "The shipbuilders delivered the ships" is carried by the card's THE SHIPS WERE ALL HERE and Pierre's lines on the way (THEY BUILT IT ALL FOR US. EVERY PLANK.).
- **3.2** (a full bowl cannot pay the contract; Clari's figure and the Marshal's, distinct): the Marshal's opening line, the bowl over his head, the three orders, the 50,000 and 36,000 cards, the Marshal's 34,000, Zampano's count and the retort. *Gaps:* why the island's fares are being collected (the Venetians' money) is carried by the objective only, the contract is the one 85,000 line; "who signed" is the retort's whole point and the ordinary run shows it at the end only; the pug's recognition without the narrator's line rests on the toll's pose (as 03) and the line.
- **3.3** (the Marshal's recollection in 1201 and the return to 1202; Zampano acts out the tears in a meeting he missed): the dated frames and the weeping, the church's answer. *Gaps:* "one man promises ships, the other payment" is one line (THEY PROMISED THE SHIPS. WE PROMISED THE MONEY.); the second card of the original (YES! YES! THE WHOLE CHURCH ANSWERS) lost its subtitle on the kit's order.
- **3.4** (food, debt and secrecy; Venice waits for payment if the host helps take Zara): the ban, the food, the stealth follow, the ZARA card. *Gaps:* "nobody in the army knows" is in the card as ONLY THE LEADERS KNOW; the fragments overheard (random) are optional and the card carries the bargain whatever was heard; why the army cannot leave rests on the Doge's one line.

#### Locks
`npm run lock -- check` (`p04/lock-check-1.log`, 6.4 min, exit 1) before the re-record: both playtests and saves differ (expected), **three of the 51 captures differ by design and are NOT re-recorded** (never with a game change; the owner's OK): `story-3.4`, `story-3.4-new`, `story-3.4-globe` (the first frame of the food walk: the new objective copy and Pierre's notice over it; draws 252 -> 204; `p04/captures/story-3.4.{before,after}.png` and the two others). `npm run lock -- record playtest` (`p04/lock-record-playtest.log`, 6.6 min) re-recorded the playtests and saves. To record the three once approved: `npm run lock -- record pixels --only story-3.4,story-3.4-new,story-3.4-globe`, in a commit of its own. `lock -- check` is therefore RED at this commit on those three only.

#### Remaining manual checks (all PENDING; see PLAYBACK-04.md)
The human playthrough of 3.1-3.4 (muted first); the bell as the bowl's CLONG; the pier spurs and the pulley trail; the toll's recognition in 3.2 without the narrator; the Treat roads as the way round; the weeping's timing by hand on a phone; the seller's follow with no tempting Treats; touch and keyboard; sideways; the timing comparison (TIMING.md). Not run: `smoke:greenzone`, `websmoke` (nothing the edition or the web build's entry loads changed beyond ch3 and the walk's forage, both inside verify's smoke), `screens` (no recipe for these walks beyond the three captures), device passes, Windows.


## Entry 05: the sea (prompt 05, Sonnet 5.5, 2026-12-20) - DONE: commit 69809ec

**Starting SHA:** `dbb7138` (branch `bowl-and-character`, worktree clean; `git fetch` + `merge --ff-only` brought the clone from `b11d17f` to `dbb7138`, as NEXT-SESSION-05.md said). `SV-Bowl/Run/` restored from `origin/bowl-run-notes` (it ended at prompt 04), unstaged, excluded.
**Scope:** sub-levels 4.1, 4.2, 4.3 (`ch4.gd`), their fixtures (`record-chapters --only=4.1,4.2,4.3 --literals=ch4 --head`), tests (`test_ch4_hooks.gd` TS cases with named tables, `test_errand.gd`, `test_forage.gd` if they move; a new scene test for the sea), `docs/STORY.md` rows 4.1-4.3, `DECISIONS.md`, `docs/baselines/` if the playtests move. Not touched: 1.x-3.x, 5.x-8.x, 8.4's bowl, the chapter-entry renderer, `happens` / `ch.intro` (13), the kit, the pixel baselines (never recorded with a game change), the shared `Errand.TOLL_LINES`.
**Task (Prompts/05-Sea.txt):** 4.1 Veni Creator (Open: stores across the ovens, wells and ropewalk, the trail round Jack, the collection over before the shield beat, the trumpet voluntary), 4.2 Horses below deck (Join: the skiff, three horses, then the thirst and the bucket's shift with Watson's hit and CLONG, then OOPS, MAN.; every possible last stall after a clean and a rough crossing), 4.3 Rumours on deck (Join: four rumours each at a place, the Marshal's fifth, the squall as one order, stores on different decks with a Treat arc, the rowing count-in straight after the last pickup, the place card after the last stroke).
**Profile:** `XDG_DATA_HOME=build/xdg-p05`, every Godot command under `flock build/godot.lock`. Human playbacks have NOT happened and are deferred by the owner: every comprehension, readability and duration claim is pending.
**Known shortfalls to keep in view (QA.md step 5):** after 02, 03 and 04 the autopilot's walking time barely grew where the kit asks for Extend routes; layouts that shorten the autopilot's route are not Extend routes (03 and 04 reverted two); measure before and after with the split test.

### RESULT of entry 05

**Commit:** `69809ec` ("The sea: scenes 4.1, 4.2, 4.3 play instead of explain"), local on `bowl-and-character`, nothing pushed. `npm run verify` green on the tree it commits (`p05/verify-final.log`: 2,466 unit tests, 0 failures; smoke; the edition's groups). `SV-Bowl/` and `SV-Bowl/Run/` are not in it.

#### Files (tracked, in the commit)
- `godot/src/content/campaign/chapters/ch4.gd`: the three scripts; `QUAY_ARCS`, `DECK_ARCS`, `RUMOUR_AT`, `shove_plan` (where the bucket, its slide and Watson go), `ShoveStep` (Watson's hit, the slide, the CLONG., a half-second hold), `hold_last_card`, `_behind_horse`, `_in_view`, `_points`. No engine file changed (one local workaround, below).
- Fixtures re-recorded by `record-chapters --only=4.1,4.2,4.3 --literals=ch4 --head`: `campaign/{skeleton,text}/4.1..4.3.json`, `literals/ch4.json`.
- tests: `test_sea.gd` (new, 12 tests; `SV_SPLIT=1` runs the split), `test_ch4_hooks.gd` (`PICKS`, `RENAMED`, `ADDED_POPUPS`, `GAME_AT`; "4.2-horses" retired for `test_sea.gd`), `test_errand.gd` (`CHANGED_ON_PURPOSE`: 4.1 objective and things, 4.3 objective), `test_forage.gd` (the saddle's hideout), `test_band_steps.gd` (the stern's objective).
- docs: `docs/STORY.md` rows 4.1-4.3, `DECISIONS.md` ("The sea"), `docs/baselines/README.md` (History) and the re-recorded `playtest-{first,random}.md`, `save-{first,random}.json`.

#### What the scenes do now (ordinary path)
- **4.1** the scene opens on the stores' walk: no card, no line. Watson's first order, BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN., is said over him (a popup, nothing to dismiss) and is the objective (BISCUIT, WATER AND ROPE TO THE GALLEYS.). 26 stores (22 needed): biscuit west, rope east and at the pier heads, the seven water skins now in the south square behind the lanes that run past Jack (no district can be left out: 12/8/6). Sixteen reserved Treats in two sweeps round Jack's plaza (about six tiles from him, meeting at the lane mouths south of him). ALL ABOARD, MAN. NOW THEY SING.; WALK TO THE BOW.; SHIELD UP ON THE BEAT, MAN. right before the count-in; the parade; GO TO THE STERN. WATCH VENICE GO. (the trumpet voluntary, untouched); WHERE ARE WE GOING? / WHERE THE DOGE STEERS, MAN. / the ship memory.
- **4.2** THIRSTY HORSES BELOW, MAN. EASY WITH THAT SKIFF.; the skiff; Watson comes aboard and follows; FEED THE THREE HORSES BELOW DECK.; the three cards (the last one is no longer cut off); then (NOW I AM THIRSTY TOO.) with the bucket beside him on his right (left, in front or a shorter slide where the deck leaves no room), Watson steps beyond it, the `hit`, the bucket slides 1.1 along the screen's width in 0.3 s, CLONG., half a second, OOPS, MAN., the bucket memory.
- **4.3** EVERYBODY KNOWS. NOBODY AGREES.; ASK FOUR MEN WHERE THE FLEET IS GOING.: a sergeant (Babylon), a pilgrim (Alexandria), Jack (Jerusalem by Tuesday), a knight (nowhere until the debt is paid), at four places along the deck, 8 tiles from the stern to the bow; the marshal: ZARA FOR VENICE. IN RETURN THE DOGE WAITS FOR HIS MONEY. / AND JERUSALEM? / IF THE HOST BREAKS UP, NOBODY GOES ANYWHERE.; `heardZara`; the card A SQUALL / THE DECKS ARE CLOSE ENOUGH TO CROSS.; one order (objective CROSS THE DECKS FOR BISCUIT, ROPE AND WATER., also said over the marshal); 19 stores on six ships (3/2/3/3/4/4, 18 needed), 11 of 15 plank Treats laid; THAT IS WHAT HOLDS US TOGETHER. BISCUIT. into the rowing's count-in; the ZARA card after the last stroke; the fifth destination.

#### Found on the way (an engine order, worked round locally)
In a walk, the card of the pickup that ends the walk is cut off by the walk's own end (the runner starts the card, then reads the walk's "done"). The TS's last rumour in 4.3 (the knight's debt objection) and the third horse (Pierre's) were never heard, whichever they were. `Ch4.hold_last_card` holds the walk's end one update (`onPickup` + `doneWhen`); other walks keep the behaviour (not touched: 2.3's and others' last cards).

#### Tests (all under `XDG_DATA_HOME=build/xdg-p05`, seed 1)
- `npm test -- test_sea`: 12 tests, 0 failures (about 3.5 min). 4.1: the first thing met is the walk; the cut cards and lines are gone; Watson's order once, in his colour; the beats in order; the parade pays its marvel once (8; the loss path, 2, is played by the smoke's keys group: the autopilot at skill 0 on crusader still won); each district holds more stores than the quota can skip; seven skins in the south; 15 of 16 sweep points laid, none inside Jack's range, Jack in the plaza; the stern ends without a bark. 4.2: all six orders of the horses x a clean (+4) and a swamped (+2) crossing: the bucket beside him on the screen's width, in the view, drawn clear of every horse, on the deck; one `hit`, one CLONG., the slide 1.1 (0.7 by the edge) along the screen's width, level; thirst, OOPS, MAN. and the memory in order, once; no toll, no DRINK, no question, no narration; Watson by the bucket; and the plan fits all round each stall (3 stalls x 8 angles x 2 distances: 48 of 48 clear of every horse; the first version had 20 hidden). 4.3: the ordinary run in order and the cut lines absent; four spots at least 3 tiles apart over 8 tiles of deck; the bow reached first: nothing said, no `heardZara`, the four reversed, then the marshal's walk; every ship holds a store; the plank Treats laid on legal ground and off Watson's squat; the order said once; the two cards fit three views.
- Mutation checks (one plausible mutation each, test run, file restored, inside one hold of the lock; `p05/mutate.sh`, log `p05/mutate.log`): no CLONG., no horse check in the plan (survived the first time: the test used the same rule; given its own independent rule, caught), the last card not held, the water skins back over the whole plaza, no order over Watson, the four men in a knot, a doubled slide: **all seven caught**.
- Failures met on the way, fixed inside the batch: `test_ch4_hooks` (named tables; "4.2-horses" retired), `test_errand` (objectives, things), `test_forage` (the saddle), `test_band_steps` (the objective), and my own harness (a pickup's card cuts in before the stop; the last card was lost, which is how the engine order was found).
- `npm run smoke -- 4.1 4.2 4.3`: ok (`p05/smoke-4x.log`). `npm run playtest -- --from 4.1 --to 4.3`: level 4 action 258 s (`p05/playtest-4x.md`).

#### Measurements: the autopilot, "first" answers, seed 1, steps at 60/s (`p05/split-before.txt` = dbb7138's scripts; `p05/split-after.log` this tree; `SV_SPLIT=1 npm test -- test_sea`)
| scene | walk (before -> after) | games | reading | other | lines/cards | words | Treats eaten |
|---|---|---|---|---|---|---|---|
| 4.1 | 142.9 -> 146.5 s (stores 133.6 -> 136.4, bow 4.8 -> 5.6, stern 4.5 -> 4.5) | 14.1 -> 14.1 | 5.3 -> 2.9 s | 0.1 -> 0.1 | 7/4 -> 5/1 | 142 -> 40 | 50 -> 32 |
| 4.2 | 2.5 -> 2.5 s | 6.6 -> 6.6 | 2.9 -> 3.1 s | 0.1 -> 1.3 (the slide and the hold) | 4/2 -> 4/3 | 65 -> 52 | 1 -> 1 |
| 4.3 | 73.2 -> 73.7 s (rumours 5.7 -> 7.0 + 0.5 -> 1.1; squall 67.1 -> 65.7) | 15.2 -> 15.2 | 6.7 -> 6.2 s | 0.1 -> 0.1 | 8/6 -> 6/7 | 199 -> 105 | 27 -> 26 |
| three scenes | 218.6 -> 222.7 s | 35.9 -> 35.9 | 14.9 -> 12.2 s | 0.3 -> 1.5 | | 406 -> 197 | |
Whole campaign (docs/baselines, re-recorded): first policy 36.1 min (was 36.3), draws 582,492 (589,519); random 36.2 (36.4); level 4 whole 255 s (251), action 242 s (237; walk 205 from 200); the 150 s floor holds in every level. Levels 5-8 moved by -6 to 0 s on the shifted stream (level 5 312 from 318, level 7 463 from 468): **the whole game is 0.2 min shorter by the autopilot's clock, level 4's own +4 s notwithstanding**.
**Shortfalls, stated openly:** (1) 4.1's stores walk grew 2.8 s only (the autopilot goes store to store, the sweeps round Jack lie off its way; it ate 32 Treats from 50; the water skins in the south are the real change: a required group beyond Jack's lanes). Nothing in the existing mechanics makes the stores a longer route than the map already does (136 s, the longest walk in the campaign). (2) 4.3's squall shrank 1.4 s (the arcs shorten the autopilot's route as 3.4's south road did); the rumours grew 1.9 s from the men's places. (3) 4.2 is a Shape scene: the feeding walk is 2.5 s whatever the order (three stalls within ten tiles); nothing was owed, nothing was made. (4) Forced reading fell by 2.7 s and 209 words; the bucket's slide adds 1.2 s of non-control. Net: the three scenes are about 1.2 s shorter by the autopilot's clock and the campaign 12 s shorter, of which the later levels' noise is most: QA.md step 5 applies if a human run confirms it, with 4.1's and 4.3's Extend routes first.

#### Before / after exchange (VOICE.md; 4.2, the bucket)
Before: ZAMPANO: "(NOW I AM THIRSTY TOO.)" -> the bucket (put 0.8 and 0.4 from him) jumps 1.6 and 0.8 down the screen with a `hit` and CLONG. -> WATSON: "(HE DRAGS THE BUCKET JUST OUT OF REACH.) OOPS, MAN." -> the bucket memory.
After: ZAMPANO: "(NOW I AM THIRSTY TOO.)" [the bucket already beside him, Watson stepping up] -> the `hit`, the bucket slides 1.1 along the screen's width toward Watson, CLONG. over it -> WATSON: "OOPS, MAN." -> the bucket memory (next existing action: the scene's end).
Why it reads better: the old line described the joke before the player had seen it and the bucket jumped without a mover; now the player sees who moves it, where it goes and hears the clang before the apology, in the lawn's own direction, and Watson's two words are the whole of what he says.

#### Story check, ordinary run, without the Book (observer's view; human check PENDING for all)
- **4.1** (the crew loads ships and sings as one; Zampano asks where; Watson's answer gives the Doge the course): the stores' walk, ALL ABOARD, MAN. NOW THEY SING., the parade, the question and WHERE THE DOGE STEERS, MAN. *Gaps:* "sings as one" is the parade's music and the marching figure, no words; the Doge's control is one line and the card nothing; the reader meets Watson by one popup (1.2 s) and the objective.
- **4.2** (thirst after the horses; Watson takes the bucket with the clang; the prank came aboard): the three horses at their stalls, the thirst line, the bucket's slide, CLONG., OOPS, MAN. *Gaps:* that the bucket is the lawn's bowl rests on the sprite (the same bowl), the direction and the clang; nothing says so, and nothing is to; unobserved muted (the slide is 0.3 s and the CLONG. popup 1.2 s).
- **4.3** (four incompatible destinations; the leaders' fifth; the Marshal's admission): four men at four places, the marshal's two lines, `heardZara`, the ZARA card and the fifth line. *Gaps:* the admission is now ZARA FOR VENICE for the Doge's money and one line on the host (the kit cut KEEP THE HOST TOGETHER. THAT IS THE WHOLE ART.); that the sailors did not know what the leaders knew is carried by the order (four men, then the marshal) and the card, not by a line; the knight's objection now reaches the player (it did not, as the last pickup, before).

#### Locks
`npm run lock -- check pixels` (`p05/lock-check-pixels.log`): 50 of 51 hold; **`story-4.1` differs by design and is NOT re-recorded** (never with a game change; the owner's OK): the first frame of the quays' walk, the objective BISCUIT, WATER AND ROPE TO THE GALLEYS., draws 252 -> 204 (`p05/captures/story-4.1.{before,after}.png`). `npm run lock -- record playtest` (`p05/lock-record-playtest.log`, 7.0 min) re-recorded the playtests and saves. To record the one once approved: `npm run lock -- record pixels --only story-4.1`, in a commit of its own. `lock -- check` is therefore RED at this commit on that one capture only.

#### Remaining manual checks (all PENDING; see PLAYBACK-05.md)
The human playthrough of 4.1-4.3 (muted first); the bucket's recognition as the bowl; the thirst before the slide; the four men's places; whether the sweeps round Jack and the planks' Treats are taken; the parade's shield beat with the shorter instruction; touch and keyboard; sideways; Android Back; the timing comparison (TIMING.md). Not run: `smoke:greenzone`, `websmoke` (nothing the edition or the web build's entry loads changed beyond ch4), `screens`, device passes, Windows.


## Entry 06: Zara (prompt 06, Sonnet 5.5, 2026-12-20) - DONE: commit 012c3bf

**Starting SHA:** `643d728` (branch `bowl-and-character`, worktree clean; `git fetch` + `merge --ff-only` was already a no-op after the fast-forward from `b11d17f`; `git log -3`: `643d728`, `69809ec`, `dbb7138`). `SV-Bowl/Run/` restored from `origin/bowl-run-notes` (STATUS.md: "Last prompt completed: 05 Sea"), unstaged, excluded.
**Scope:** sub-levels 5.1, 5.2, 5.3, 5.4, 5.5 (`ch5.gd`), their fixtures (`record-chapters --only=5.1,5.2,5.3,5.4,5.5 --literals=ch5 --head`), tests (`test_ch5_6_hooks.gd` named tables, `test_errand.gd`, `test_forage.gd`, `test_campaign.gd`, `test_band_steps.gd` if they move; a new scene test `test_zara.gd`), `docs/STORY.md` rows 5.1-5.5, `DECISIONS.md`, `docs/baselines/` if the playtests move. Not touched: 1.x-4.x, 6.x-8.x, 8.4's bowl, the chapter-entry renderer, `happens` / `ch.intro` (13), the kit, the pixel baselines (never recorded with a game change), the shared `Errand.TOLL_LINES`.
**Task (Prompts/06-Zara.txt):** 5.1 (Protect: the messenger carries the Pope's prohibition and the marshal's answer across the quay, both before the dissent choice; the cost and lock in the choice view), 5.2 (Join/Extend: the ladder and the three-second hold untouched; the cloth to the common pile as the objective; the toll on the spent-bolt field only, an eligible bolt on a visible line and a turn round the contest; never over the ladder or the cloth), 5.3 (Join/Extend: three claims, the escort with the Grace cost of the sword before the first strike and on the dawn objective, torn crosses on two linked sides of the fight, a Treat way round), 5.4 (Quiet: the letter table untouched; `letterTone` and `letter` independent; the two absolutions), 5.5 (Open: the sail in hand, the walk to the storehouse, CHALK at the board only, the stub optional and off the required route).
**Profile:** `XDG_DATA_HOME=build/xdg-p06`, every Godot command under `flock build/godot.lock`. Human playbacks have NOT happened and are deferred by the owner: every comprehension, readability and duration claim is pending.
**Known engine order (from 05):** the card of the pickup that ends a walk is cut off by the walk's own end in the same update. 5.3's first walk (three spot pickups with text, no goal) ends on its last pickup: use `Ch4.hold_last_card`. **Known shortfall to keep in view (QA.md step 5):** after 02-05 the autopilot's walking time barely grew where the kit asks for Extend routes; layouts that shorten the autopilot's route are not Extend routes.
**Decision taken before editing (5.2's toll line):** the dream keeps `SIGNOR VILLANO. YOU KNOW THE TOLL.` (VOICE.md: Bagnaskiz uses mock politeness where the dream needs it; the lawn's short demand is the lawn's); no shared change, no local override.

### RESULT of entry 06

**Commit:** `012c3bf` ("Zara: scenes 5.1, 5.2, 5.3, 5.4, 5.5 play instead of explain"), local on `bowl-and-character`, nothing pushed. `npm run verify` green on the tree it commits (`p06/verify-final.log`: exit 0, 2,487 unit tests, 0 failures; smoke; the edition's groups). `SV-Bowl/` and `SV-Bowl/Run/` are not in it.

#### Files (tracked, in the commit)
- `godot/src/content/campaign/chapters/ch5.gd`: the five scripts; `QUAY_ARCS`, `YARD_BOLTS`, `FIELD_ARCS`, `STREET_ARCS`, `SQUARE_CROSSES`, `CAMP_ARCS`, `STUB_AT`, `_points`; `QUARRELS_ERRAND` (objective, `walk: {treatArcs}`, the bolts in five groups); `LETTER_BARONS` (the three shorter reactions). No engine file changed: `Ch4.hold_last_card` is used by 5.3's first walk, `treatArcs` is 05's opt-in.
- Fixtures re-recorded by `record-chapters --only=5.1,5.2,5.3,5.4,5.5 --literals=ch5 --head` (`--check`: would change 0 files): `campaign/{skeleton,text}/5.1..5.5.json`, `literals/ch5.json`.
- tests: `test_zara.gd` (new, 21 tests; `SV_SPLIT=1` runs the split, `SV_KNIGHT=1` plays it armed), `test_ch5_6_hooks.gd` (`PICKS`, `RENAMED`, `ADDED_NOTICES`, `STUB_MOVED`, `STOP_AT`; "5.1-marshal" retired), `test_errand.gd` (`CHANGED_ON_PURPOSE`: 5.2 and 5.3 objective and things; `NEAR_HOME_ON_PURPOSE`: 5.2 two), `test_forage.gd` (the mittens' and the bridle's hideouts).
- docs: `docs/STORY.md` (rows 5.1-5.5), `DECISIONS.md` ("Zara"), `docs/baselines/README.md` (History) and the re-recorded `playtest-{first,random}.md`, `save-{first,random}.json`.

#### What the scenes do now (ordinary path)
- **5.1** CROSSES ON THE CHURCH TOWERS.; the abbot (IN THE POPE'S NAME I FORBID THIS ATTACK. THESE PEOPLE ARE CHRISTIANS.) and the Doge (THIS CITY WAS MINE. I WANT IT BACK.) one line each; HEAR THE FIRST GROUP. (the camp's edge is laid with seven reserved Treats, six laid; the lawn is the short way); WE SWORE TO GO TO JERUSALEM. NOT TO SACK A CHRISTIAN CITY. and THE MESSAGE carried; TAKE THEIR MESSAGE TO THE MARSHAL.; NO ZARA, NO SHIPS, NO JERUSALEM. and THE ANSWER carried back while the marshal walks across the quay (2.2 tiles/s from marker 9 to marker 7, then faces west); the question (cost 10 and lock in the choice view); the Doge, the card THE SIEGE BEGINS / SOME LORDS CAMP APART., the memory.
- **5.2** HIS CROSS SNAGS card; the ladders; HOLD STEADY. THE NEXT ONE IS SMALLER THAN YOU.; HOLD THE LADDER. STAND STILL. (3 s, a step puts the count back, no foe); ZARA SURRENDERS; FOLLOW THE RED CLOTH FROM THE HOUSE TO THE COMMON PILE. (the porter's red label, no pile card, `clothRoute`, 5 coins, no foe); the field: BARK OR USE THE SWORD. THE POPE SAID NOTHING ABOUT DOGS. and the notice FETCH THE SPENT BOLTS. WE CANNOT AFFORD NEW ONES.; GATHER SPENT BOLTS BELOW THE WALLS. (26 bolts, 24 to find: 24 beyond the pug's 6-tile range in the strip, the fields and the two hounds' corners, two in his yard; ten Treats along the roads); WE SHOOT THEM AGAIN. AT WHOMEVER THE DOGE NAMES.; the memory.
- **5.3** the walk among the three claims (each card heard, the last too); the question and its three answers; BARK OR SHIELD. EVERY SWORD HIT COSTS GRACE.; GET HOME THROUGH THE BRAWL. SWORD HITS COST GRACE.; DAWN; TORN CROSSES, BROTHER. EVERY ONE OF THEM WAS A VOW.; the notice BRING THEM BACK TO SEW. SWORD HITS STILL COST GRACE.; BRING BACK THE CROSSES. SWORD HITS COST GRACE. (34 crosses, 30 to find: six along the north and east avenues, the rest scattered; a line of Treats round the square where Jack stands); (SEWING) THIRTY CROSSES. WHO KNOWS WHOSE BACKS?; A WEEK LATER / PEACE IN THE STREETS. NONE WITH THE DEBT.; the memory.
- **5.4** READ IT ALOUD. YOUR VOICE IS THE BIGGEST THING ABOUT YOU.; the table (every word kept); the tone's notice and the envoy's one reaction; THE POPE ABSOLVED THE PILGRIMS. / EVERYONE IS ABSOLVED. EVEN THE VENETIANS, THEY SAY. / WE CAN WAIT.; the memory.
- **5.5** the sail in his mouth from the first step, NOBODY SAILS IN WINTER. over the sailmaker; TAKE THE SAIL TO THE STOREHOUSE.; CHALK THE DEBT ON THE BOARD. (only CHALK beside the board ends it and shows the heading); SOMEONE HAS ALREADY WRITTEN / JERUSALEM / 36,000 OWED. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA.; LOOK AT THE STUB OR RETURN TO CAMP. (the stub west of the road, three tiles off both legs; a short bend of Treats leads to it); the memory.

#### Tests (all under `XDG_DATA_HOME=build/xdg-p06`, seed 1)
- `npm test -- test_zara`: 21 tests, 0 failures (about 4 min). 5.1: the order of the beats and the cut lines; both messages carried and the marshal on his way at 0.5 s, not yet there, and at marker 7 facing west at the question; the dissent at exactly 10 (open, `(-10 SENTIMENT)`, charged once, -12 Standing, +4 Grace, +5 Supervillained, `dissent`, I WILL REMEMBER WHO SAID THAT.), at 9 (locked with its reason, the question stays on, nothing spent, the other answer open), the host answer (+5 Standing, GOOD DOG.); the arcs laid (6 of 7) and the lawn a clear way about as long as the straight line. 5.2: the hold (a second held, a step puts it back, the wobble once, three seconds finish it, no foe), the cloth (no foe, no pile card, the red label, `clothRoute`, +5 coins once) and the order of the beats; the field (26 bolts, need 24, the pug at his crossing, 2 in his yard, 24 beyond range + 0.5, four by each corner hound, the yard bolts at their places, 8 of 10 arc points laid and each outside his range, a toll target for each yard bolt from at least three of eight sides); the toll: a bark stops it, reaching the bolt first foils it, the second yard bolt is taken and not counted, the quota is within reach, no second toll, the purse untouched, the last pickups complete the walk; a wide route over all 24 bolts starts no toll and completes the walk; the field's entry (Confusione's line, the notice, the cut cards, the errands' demand). 5.3: every claim heard whichever spot is first (three runs), the question directly after the last claim; each answer's payment, flag and reply; a landed sword costs exactly one Grace in the brawl and at dawn and a bark none (armed state); the dawn's layout (34, 30, the six crosses at their places on open ground he can reach on the two avenues, 3.9 tiles apart at least, 10 of 10 arc points laid and outside Jack's run); the whole scene in order with the cut lines absent. 5.4: the table's twelve words; four letters (honest [1,1,0]; named + mixed [0,1,3]; necessity + mixed [1,0,0]; excusing [0,0,3]): the flags `letter` and `letterTone` apart, the three payments, the notice, one envoy reaction and not the others' then both absolutions, the Doge and the memory; a draft sent and written again pays once (two letters sent); no Sentiment changes nothing. 5.5: the sail at once and the sailmaker's line over him, no card before the chalk, a press from afar and one beside the board, the heading under its caption, the arcs laid (4 of 5) near the stub, the stub three tiles off both legs, a press beside it plays and the camp ends the scene without it, the whole scene in order; the new cards and the two notices fit three views.
- Mutation checks (one plausible mutation each, test run, file restored, inside one hold of the lock; `p06/mutate.sh`, log `p06/mutate.log`): the marshal back at once (no `move_async`), the last claim's card cut (no `hold_last_card`), one yard bolt moved out, no toll on the pug, no sword cost in the brawl, the honest reaction swapped, the stub back on the board's doorstep, no sail in hand, CHALK from nine tiles, the crosses in a heap, the dissent at 5: **all eleven caught** (the file restored identical).
- Failures met on the way, fixed inside the batch: `test_ch5_6_hooks` (nine cases: named tables, 5.1's retired, 5.5's stopped where the TS's player stands at the board and the stub's hint shows), `test_errand` (two: objectives and things, and the two near the pug's home), `test_forage` (two hideouts moved with their errands' things), and my own harness (a dialogue line is a step's text, not a popup; a layout of a straight line is blocked by a tent; the last text needs a tap to go on). The first `npm run verify` (`p06/verify-first.log`: 2,487 unit tests, 0 failures) failed in the smoke only: `smoke_band.gd` found 5.5's stub walk by "CHALK STUB" in its objective, which the kit shortened (LOOK AT THE STUB OR RETURN TO CAMP.); the match moved with the objective (`smoke -- band`: ok), then verify ran again on the tree committed.
- `npm run smoke -- 5.1 5.2 5.3 5.4 5.5`: ok (`p06/smoke-5x.log`). `npm run playtest -- --from 5.1 --to 5.5`: level 5 action 313 s (`p06/playtest-5x.md`, fresh from the sea; the whole run's is below).

#### Measurements: the autopilot, "first" answers, seed 1, steps at 60/s (`p06/split-before.txt` = 643d728's scripts, a fresh campaign; `p06/split-after-final.log` this tree; `SV_SPLIT=1 npm test -- test_zara`)
| scene | walk (before -> after) | games | reading | other | lines/cards/questions | words | Treats eaten |
|---|---|---|---|---|---|---|---|
| 5.1 | 10.3 -> 12.7 s (first group 4.3 -> 5.0, message 3.8 -> 5.5, answer 2.2 -> 2.2) | 0 | 6.3 -> 5.3 s | 0.1 -> 0.5 (the marshal's last steps) | 11/1/1 -> 9/1/1 | 159 -> 88 | 11 -> 16 |
| 5.2 | 93.5 -> 92.0 s (the field 85.5 -> 84.1) | 22.7 -> 22.7 | 5.3 -> 3.4 s | 0.1 -> 0.1 | 6/5/0 -> 4/3/0 | 157 -> 60 | 26 -> 28 |
| 5.3 | 154.6 -> 160.0 s (claims 14.8, brawl 8.2, dawn 131.7 -> 137.0) | 0 | 6.8 -> 6.3 s | 0.1 -> 0.1 | 8/5/1 -> 6/6/1 | 214 -> 122 | 58 -> 70 |
| 5.4 | 0 | 2.7 -> 2.7 | 2.8 -> 2.8 s | 0 -> 0 | 6/0/0 -> 6/0/0 | 78 -> 48 | 0 -> 0 |
| 5.5 | 12.6 -> 13.0 s | 0 | 1.9 -> 1.0 s | 0.1 -> 0.1 | 2/2/0 -> 1/1/0 | 49 -> 23 | 1 -> 2 |
| five scenes | 271.0 -> 277.7 s | 25.4 -> 25.4 | 23.1 -> 18.8 s | 0.4 -> 0.8 | | 657 -> 341 | |
The notices of 5.2 and 5.3 (about 20 words) and the sailmaker's popup are not counted in the words. **Armed** (`SV_KNIGHT=1`, the state a whole run has by level 5: `p06/split-knight-*.log`): 5.2's field 78.4 -> 86.5 s (+8.1), 5.3's dawn 123.4 -> 112.8 s (-10.6).
Whole campaign (docs/baselines, re-recorded): first policy 36.0 min (was 36.1), draws 582,947 (582,492); random 35.7 (36.2). Level 5 whole 292 s (312), action 273 s (289; walk 248 from 264); 5.1 19 s (18), 5.2 117 s (109, walk 91 from 81), 5.3 136 s (165, walk 130 from 159), 5.5 14 s (15); levels 6-8 on the shifted stream: action 263 (263), 412 (410), 222 (213); the 150 s floor holds in every level.
**Shortfalls, stated openly:** (1) **5.3's dawn is the one real loss**: the whole run's walk is 29 s shorter (130 s from 159 s) and the armed split 10.6 s shorter; five layouts were measured (a heap of eleven crosses along the two avenues 121.6 s; nine 123.1 s; six spaced with the Treat line 137.0 s unarmed / 112.8 s armed; nine spaced along the two long avenues 125.5 / 113.9; six without the Treat line 126.7 / 106.8) against the baseline's 131.7 / 123.4: an authored line of crosses is a cheaper tour than a uniform scatter, and the Treat line lengthens it by about 6 s armed. Nothing in the existing mechanics makes the dawn a longer route than the map's uniform 34 already does; the kit's "two linked sides of the fight" is kept as an offer of a place, not as a longer walk. (2) 5.2's field is flat unarmed (84.1 from 85.5; three layouts 77.5, 81.4, 84.1) and +8.1 s armed: the hounds' corners are required groups across a rival, the middle is optional; whether a person goes wide or across is pending. (3) 5.1 grew 2.4 s (the marshal's walk and the Treats of the edge), 5.5 0.4 s: Shape and Open scenes, nothing owed. (4) Forced reading fell by 4.3 s and 316 words; the marshal's walk (about 3 s) is not control. Net: the five scenes are 2.8 s longer by the autopilot's clock on a fresh campaign, and the recorded whole-run level is 16 s shorter in walking; QA.md step 5 applies if a human run confirms it, with 5.3's dawn first.

#### Before / after exchange (VOICE.md; 5.1, the marshal's answer)
Before: MARSHAL: "TELL THEM THE HOST FALLS APART UNLESS WE HELP THE DOGE. NO ZARA, NO SHIPS, NO JERUSALEM." -> [the answer carried back; the marshal set down beside the group at once] -> VOICE: "NOW BOTH GROUPS ARE LISTENING TO THE DOG." -> ASK: "WELL, LITTLE KNIGHT? SAY IT OUT LOUD."
After: MARSHAL: "NO ZARA, NO SHIPS, NO JERUSALEM." -> [the answer carried back as the marshal walks across the quay to hear it] -> ASK: "WELL, LITTLE KNIGHT? SAY IT OUT LOUD." (next existing action: the choice, with both answers' labels, the cost and the lock).
Why it reads better: the marshal's first half (THE HOST FALLS APART...) is the second answer's label, which the player reads, with its cost, at the choice, so the line said it twice; the three words that remain are his; the narrator told what the marshal's walking over shows; and the walk is the cue for the question.

#### Story check, ordinary run, without the Book (observer's view; human check PENDING for all)
- **5.1** (the crosses on the towers matter; the prohibition and the loss of the ships carried before the choice; speaking has a cost): CROSSES ON THE CHURCH TOWERS., the abbot's and the Doge's lines, the knight's objection carried, the marshal's NO ZARA, NO SHIPS, NO JERUSALEM. carried back, the marshal coming over, the question with its cost. *Gaps:* "the host falls apart" is in the second answer's label only (the marshal's answer is three words, as the kit says); the towers are one line, the stage draws walls and gate; that the siege goes ahead either way rests on the card and the Doge's A SMALL FAVOUR FOR VENICE. THEN JERUSALEM.
- **5.2** (steady the ladder for someone smaller; after surrender follow the cloth to the pile; a brave deed and a taking): HOLD STEADY. THE NEXT ONE IS SMALLER THAN YOU., the hold's gauge and wobble notice, ZARA SURRENDERS, the red label over the porter, the objective naming the pile, the pug at the crossing with his demand. *Gaps:* "the brave thing and the taking" is the cloth walk and `clothRoute` only; the pile is named by the objective, not a card; the pug's recognition without the narrator's AMONG THE STRAYS... line rests on his paw over a bolt, his demand and the lawn's pug sprite (pending, muted).
- **5.3** (the Pope's, the host's and Venice's claims distinct; the Grace cost of the sword legible; Aleaume and the torn crosses as broken vows): three claims at three places, the question, the warning said and on both objectives, EVERY ONE OF THEM WAS A VOW. before the crosses. *Gaps:* the claims are three sentences on cards (the marshal's with its argument for unity, the Venetian's 36,000); Aleaume's sewing line is the scale of the quarrel; who owns which cross is the sewing line's WHO KNOWS WHOSE BACKS?
- **5.4** (what the player wrote is read; responsibility, excuses and penance distinct; the marshal's absolution against the camp's): the table, the tone's notice and one reaction, the two reports one after the other and the Doge's WE CAN WAIT. *Gaps:* none new: the letter's own text and the two reports are on the table's answer too; the contradiction is left unresolved.
- **5.5** (Jerusalem stays at the top; a stroke of chalk uncovers the debt, winter and the shortages): the sail in his mouth, the winter line, CHALK beside the board, the heading under SOMEONE HAS ALREADY WRITTEN, the memory. *Gaps:* why the sail matters (winter) is one line; the stub is unmarked by design.

#### Locks
`npm run lock -- record playtest` (`p06/lock-record-playtest.log`, 6.5 min) re-recorded the playtests and saves; `npm run lock -- check pixels` (`p06/lock-check-pixels.log`, 1.5 min, exit 0): **"the locks hold: identical to the baselines": all 51 captures hold, no pixel decision is open.** The playtests were re-recorded on this commit's tree only. After the commit, `npm run lock -- check` (everything: both whole-campaign playtests, their saves and the 51 captures; `p06/lock-check-full.log`, 6.2 min, exit 0): "the locks hold: identical to the baselines" at `012c3bf`.

#### Remaining manual checks (all PENDING; see PLAYBACK-06.md)
The human playthrough of 5.1-5.5 (muted first); the toll's recognition at the crossing; the roads, the corners and the chalk bend as chosen routes; the hold and the cloth on a phone; the letter's reading; touch and keyboard; sideways; Android Back; the timing comparison (TIMING.md). Not run: `smoke:greenzone`, `websmoke` (nothing the edition or the web build's entry loads changed beyond ch5), `screens` (no recipe for these walks; the one capture, story-5.4, holds), device passes, Windows.
