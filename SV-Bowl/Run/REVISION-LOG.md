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
