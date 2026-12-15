# Phase 09: Story flow and screens

**Goal.** The full game's shell: NEW GAME, CONTINUE, COUCH, GLOSSARY on the title; the story menu and a level's
sub-levels; the cards; the 1.0 walk played for the story with SKIP SCENE and CONTINUE into 1.1; every attempt played on a
copy of the campaign and committed when the scene ends; the Professor's aside; the story pause with RESTART SCENE and
QUIT TO TITLE; the Wonders Book (its band page comes in phase 10); and the Godot playtest with its report. The owner
plays the game from NEW GAME through level 1.

**Needs:** 08. **Size:** about 3,200 TS lines, plus the playtest runner.

## Inputs

- TS files below and their tests; `src/main.ts` (every debug URL); `docs/SCRIPT-CONTRACT.md` sections 1, 4, 5, 6 (the
  flow's and the story's members, `story.log` and `PlaytestEntry`); `scripts/playtest.mjs` (the report: columns, the
  action-time rule, the forage column, flags, page errors, random draws) and `scripts/story-smoke.mjs` (its `progress`,
  `menus`, `controls` groups); `docs/baselines/playtest-first.md`, `playtest-random.md`; `DECISIONS.md` entries "Level 1
  rewritten..." and "QUIT TO TITLE and RETRY ask first"; `docs/baselines/couch.png`, `glossary-1.png`,
  `glossary-crusader.png`, `glossary-bullying.png`, `story-pause.png`, `story-pause-resumed.png`, `story-professor.png`,
  `story-snap.png`.

## The TS files of this phase (13 files, 3,127 lines)

Each row of `FILES.md` with phase 09: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/core/flow/flow.ts` | 155 | `godot/src/core/flow/flow.gd` | PORT |  |
| `src/core/flow/storyCards.ts` | 86 | `godot/src/core/flow/story_cards.gd` | PORT |  |
| `src/core/flow/storyFlow.ts` | 366 | `godot/src/core/flow/story_flow.gd` | PORT |  |
| `src/ui/screens/couchScene.ts` | 386 | `godot/src/ui/screens/couch_scene.gd` | PORT |  |
| `src/ui/screens/glossaryEntries.ts` | 587 | `godot/src/ui/screens/glossary_entries.gd` | PORT |  |
| `src/ui/screens/glossaryScene.ts` | 310 | `godot/src/ui/screens/glossary_scene.gd` | PORT |  |
| `src/ui/screens/story/bookScene.ts` | 271 | `godot/src/ui/screens/story/book_scene.gd` | PORT | the Book's band page completes in phase 10; BandPage is a stub until 10 |
| `src/ui/screens/story/storyCardLayout.ts` | 257 | `godot/src/ui/screens/story/story_card_layout.gd` | PORT | the Book's band page completes in phase 10 |
| `src/ui/screens/story/storyCardScene.ts` | 327 | `godot/src/ui/screens/story/story_card_scene.gd` | PORT | the Book's band page completes in phase 10 |
| `src/ui/screens/story/storyChapterScene.ts` | 95 | `godot/src/ui/screens/story/story_chapter_scene.gd` | PORT | the Book's band page completes in phase 10 |
| `src/ui/screens/story/storyMenuScene.ts` | 136 | `godot/src/ui/screens/story/story_menu_scene.gd` | PORT | the Book's band page completes in phase 10 |
| `src/ui/screens/story/storyOptions.ts` | 42 | `godot/src/ui/screens/story/story_options.gd` | PORT | the Book's band page completes in phase 10 |
| `src/ui/screens/story/storyPauseScene.ts` | 109 | `godot/src/ui/screens/story/story_pause_scene.gd` | PORT | the Book's band page completes in phase 10 |

## Outputs (new, no TS twin)

| Path | What |
|---|---|
| `godot/src/automation/playtest.gd` | `--runner=playtest` with the flags of `npm run playtest` (`--skill`, `--ending`, `--choice`, `--seed`, `--from`, `--to`, `--difficulty`, `--action-min`, `--max`, `--save`, `--out`): the autopilot chains the sub-levels through `StoryFlow` as the TS does (seed = the policy's seed + the log's length), stepping as fast as the CPU goes; writes the report in the TS format (same headers, columns and rules; the "Math.random draws" line counts `SvRandom.draws`), its numbers formatted as the TS formats them, call by call (`JsMath.to_fixed`, `JsNumber.to_str`, `padStart`), the `--save` file through `JsJson`; exits 1 when a sub-level cannot be won or a level's action time is under the minimum |
| `scripts/godot/compare_playtest.mjs` + `package.json` `godot:playtest`, `godot:compare-playtest` | compares two reports per sub-level: equal for finished, restarts, caught, nerve, mini-game results, meters (each printed number compared as a number: whole ones exactly, others within 1e-6), forage, notes, ending; seconds within 1; the report's rules (action time, every sub-level won, no flags, no page errors); prints a table of differences; with `--only=1.1-1.5` restricts to ported levels; `--noise=<ids>` (the sub-levels `STATUS.md` holds to tier 3, whose random stream may have shifted, and the ones after the first of them in the run, since one stream runs through a playtest) requires only the same finished, outcomes (mini-game results and ending) and meters (as above) and the rules there, and lists their other differences for the owner instead of failing (README, section 6, tier 3) |
| `godot/src/automation/smoke.gd` | groups `progress` (saving: restart, quit, skip, continue, the attempt copy), `menus` (title rows, story menu, chapter, pause, confirm, Back), `controls` (CONTROLS settings reaching the walk), as `scripts/story-smoke.mjs` does them |
| `godot/src/automation/sv.gd` | `flow` with `story` (`debug_play`, `debug_reset`, `debug_skip_current`, `log`, `state`, `new_game`, `continue_game`, `open_menu`), `face_toward`; `--story=X.Y` now through the flow as the TS |
| `godot/src/content/campaign/chapters/chapters.gd` (from phase 07) | still lists only the ported levels: after the last ported sub-level the flow goes back to the story menu, and debug exports show a development card "NOT PORTED YET" first (a temporary deviation written in `STATUS.md`, gone in phase 14) |

## Steps

**A. Story screens.** `ui/screens/story/*` (story card layout and scene, the story menu and a level's chapter screen, the
story OPTIONS rows, the story pause, the Book with its band page as a stub until phase 10, `FILES.md`, "Stubs"), `couchScene`, `glossaryScene` + `glossaryEntries`.
Fixtures: every campaign card's layout over the viewport list; the glossary's pages and layout; COUCH's card text for three
sample saves; `storyOptions`; the meters column lines.

**B. Flows.** `storyCards.ts`, `flow.ts` (NEW GAME, CONTINUE, COUCH, GLOSSARY; the 1.0 walk for the story
with SKIP SCENE and CONTINUE), `storyFlow.ts` (menu, cards, sub-level, the Professor, endings; `beginAttempt`, commit and save
on finish or skip; RESTART SCENE and QUIT TO TITLE keep only the play time; the autopilot's log entries). `main.gd`: every
debug argument of `main.ts` (`--story`, `--auto` + `--skill`/`--ending`/`--choice`, `--as`, `--skip=game`, `--level`,
`--debug=sprites --char=`).

**C. The playtest.** `playtest.gd`, `compare_playtest.mjs`. The runner boots and steps as `scripts/playtest.mjs` (and
`ts_trace.mjs`, phase 01): saves cleared, the loop stopped, `debug_reset`, `debug_play(from)`, then batches of 600 steps
with the per-step controls check, and at each batch's end the time cap (`debug_skip_current` past `--max`, 420 s), the
"done" test and the report's progress, so a skip lands at the same step as in the TS. Before comparing, run
`npm run lock -- check playtest save` again (in the background): if the TS no longer reproduces the baselines, compare
with the live TS's reports instead (README, section 6, tier 3). Run `npm run godot:playtest -- --to=1.5` and compare
level 1 with both baselines (`--only=1.1-1.5`, with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3, if
any); every difference explained (it should match where 1.1 to 1.5's traces match; a sub-level held to tier 3 is
compared as README section 6, tier 3, says).

**D. Smoke and screens.** Groups `progress`, `menus`, `controls`; screens `couch`, `glossary-1`, `glossary-crusader`,
`glossary-bullying`, `story-pause`, `story-pause-resumed`, `story-professor`, `story-snap` next to the baselines; APK
(version code 90, `port-09`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/glossary.test.ts` | 318 | `godot/tests/unit/test_glossary.gd` |  |
| `tests/pauseMenus.test.ts` | 210 | `godot/tests/unit/test_pause_menus.gd` | walk pause in 06; story pause in 09 |
| `tests/sidewaysText.test.ts` | 76 | `godot/tests/unit/test_sideways_text.gd` |  |
| `tests/storyCardLayout.test.ts` | 390 | `godot/tests/unit/test_story_card_layout.gd` |  |
| `tests/storyOptions.test.ts` | 29 | `godot/tests/unit/test_story_options.gd` |  |
| `tests/summary.test.ts` | 131 | `godot/tests/unit/test_summary.gd` | with the chapters ported so far; whole in 14 |
| `tests/walkFlowLifecycle.test.ts` | 236 | `godot/tests/unit/test_walk_flow_lifecycle.gd` | walk part in 06; story part in 09 |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass |
| `npm run godot:smoke -- progress menus controls 1.1 1.2 1.3 1.4 1.5` | exit 0 |
| `npm run godot:playtest -- --to=1.5 --out=build/PLAYTEST-1.md` then `npm run godot:compare-playtest -- build/PLAYTEST-1.md docs/baselines/playtest-first.md --only=1.1-1.5` (with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3, if any) | no difference, or each one explained in `STATUS.md` |
| the same with `--choice=random` against `playtest-random.md` | the same |
| `npm run godot:screens -- couch glossary-1 story-pause story-professor story-snap` + `godot:compare` | looked at |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach) and the sheets (render).
- What to try: from the title, NEW GAME: the 1.0 walk (or SKIP SCENE), then 1.1 to 1.5 in a row; quit to the title in the
  middle and CONTINUE; COUCH; GLOSSARY; the story pause's rows; Back on each screen. The game stops after level 1 for now.
- The next prompt: phase 10.
