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
