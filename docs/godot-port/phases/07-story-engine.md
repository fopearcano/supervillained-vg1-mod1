# Phase 07: Story engine

**Goal.** Everything a story scene runs on except walks and mini-games: the campaign state, its rules and its save
(with the migrations), the step runner and its vocabulary (say, ask, card, prof, stage, actor, move, face, skin, emote,
call, fx, wait, branch, objective, sound, shake, flash, head gear, carry), the `StoryScene` facade, the autopilot, the
story UI (dialogue box and choices, cards, HUD, notices, the showcase, the visor and fog overlays) with its sideways
layouts. The tools that prove the chapters later (the script skeleton and text dumps of all 36 scripted sub-levels)
are built here.

**Needs:** 06. **Size:** about 5,500 TS lines and 1,500 lines of tests. **Two sessions expected**: checkpoint after step C
(commit, push, `STATUS.md` "in progress (step C done)").

## Inputs

- TS files below and their tests; `docs/STORY.md` ("Systems, as the story uses them"); `docs/STORY-SOURCES.md` (save
  migration notes); `DECISIONS.md` entries "Level 1 rewritten, the meters renamed, and the dream's exit (save version 3)",
  "The dialogue's choices take taps as the menus do", "The story text revised"; `docs/SCRIPT-CONTRACT.md` sections 5 to 7
  (the kinds, `StoryScene` members, steps); `docs/baselines/save-first.json`, `save-random.json`;
  `docs/baselines/story-pause.png`, `story-professor.png`, `story-1.1-visor.png` (for the look);
  `docs/godot-port/README.md` D6 and `godot/CLAUDE.md` rules 7 and 13 (closures, kinds).

## The TS files of this phase (46 files, 5,517 lines)

Each row of `FILES.md` with phase 07: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/campaign/chapters/index.ts` | 20 | `godot/src/content/campaign/chapters/chapters.gd` | PORT | CHAPTERS lists the ported levels only until phase 14 |
| `src/content/campaign/endings.ts` | 26 | `godot/src/content/campaign/endings.gd` | PORT |  |
| `src/content/campaign/home.ts` | 28 | `godot/src/content/campaign/home.gd` | PORT |  |
| `src/content/campaign/titles.ts` | 11 | `godot/src/content/campaign/titles.gd` | PORT |  |
| `src/content/campaign/types.ts` | 51 | `godot/src/content/campaign/types.gd` | PORT | class_name CampaignTypes |
| `src/core/state/campaignSave.ts` | 225 | `godot/src/core/state/campaign_save.gd` | PORT | user:// JSON; same shape as the localStorage save |
| `src/entities/carriedLabel.ts` | 34 | `godot/src/entities/carried_label.gd` | PORT |  |
| `src/entities/headGear.ts` | 189 | `godot/src/entities/head_gear.gd` | PORT | class_name HeadGear |
| `src/story/engine/context.ts` | 19 | `godot/src/story/engine/context.gd` | PORT |  |
| `src/story/engine/controls.ts` | 82 | `godot/src/story/engine/controls.gd` | PORT |  |
| `src/story/engine/effects.ts` | 104 | `godot/src/story/engine/effects.gd` | PORT | class_name StoryEffects |
| `src/story/engine/runner.ts` | 60 | `godot/src/story/engine/runner.gd` | PORT |  |
| `src/story/engine/stage.ts` | 248 | `godot/src/story/engine/stage.gd` | PORT | class_name StoryStage |
| `src/story/engine/step.ts` | 73 | `godot/src/story/engine/step.gd` | PORT |  |
| `src/story/engine/storyScene.ts` | 535 | `godot/src/story/engine/story_scene.gd` | PORT | Forage is a stub (peek, debug_state) until 08 |
| `src/story/names.ts` | 123 | `godot/src/story/names.gd` | PORT |  |
| `src/story/pilot/autopilot.ts` | 276 | `godot/src/story/pilot/autopilot.gd` | PORT |  |
| `src/story/steps/card.ts` | 57 | `godot/src/story/steps/card.gd` | PORT |  |
| `src/story/steps/cardTiming.ts` | 25 | `godot/src/story/steps/card_timing.gd` | PORT |  |
| `src/story/steps/carry.ts` | 49 | `godot/src/story/steps/carry.gd` | PORT |  |
| `src/story/steps/control.ts` | 42 | `godot/src/story/steps/control.gd` | PORT | class_name ControlSteps |
| `src/story/steps/dialogue.ts` | 165 | `godot/src/story/steps/dialogue.gd` | PORT |  |
| `src/story/steps/effects.ts` | 15 | `godot/src/story/steps/effects.gd` | PORT | class_name EffectSteps |
| `src/story/steps/headGear.ts` | 36 | `godot/src/story/steps/head_gear.gd` | PORT | class_name HeadGearSteps |
| `src/story/steps/stage.ts` | 102 | `godot/src/story/steps/stage.gd` | PORT | class_name StageSteps |
| `src/systems/campaign/band.ts` | 120 | `godot/src/systems/campaign/band.gd` | PORT | class_name CampaignBand |
| `src/systems/campaign/belly.ts` | 38 | `godot/src/systems/campaign/belly.gd` | PORT |  |
| `src/systems/campaign/costumes.ts` | 25 | `godot/src/systems/campaign/costumes.gd` | PORT |  |
| `src/systems/campaign/kit.ts` | 97 | `godot/src/systems/campaign/kit.gd` | PORT |  |
| `src/systems/campaign/model.ts` | 108 | `godot/src/systems/campaign/model.gd` | PORT |  |
| `src/systems/campaign/progression.ts` | 81 | `godot/src/systems/campaign/progression.gd` | PORT |  |
| `src/systems/campaign/rules.ts` | 148 | `godot/src/systems/campaign/rules.gd` | PORT | class_name CampaignRules |
| `src/systems/story/dialogueGestures.ts` | 30 | `godot/src/systems/story/dialogue_gestures.gd` | PORT |  |
| `src/systems/story/headGearPose.ts` | 45 | `godot/src/systems/story/head_gear_pose.gd` | PORT |  |
| `src/systems/story/visorSlit.ts` | 55 | `godot/src/systems/story/visor_slit.gd` | PORT |  |
| `src/ui/effects/screenOverlay.ts` | 80 | `godot/src/ui/effects/screen_overlay.gd` | PORT |  |
| `src/ui/effects/visorOverlay.ts` | 116 | `godot/src/ui/effects/visor_overlay.gd` | PORT |  |
| `src/ui/hud/noticeStack.ts` | 284 | `godot/src/ui/hud/notice_stack.gd` | PORT | the story HUD's notices (storyHudLayout); the Green Zone does not use it |
| `src/ui/minigames/sideways.ts` | 588 | `godot/src/ui/minigames/sideways.gd` | PORT | pure; storyHudLayout needs it |
| `src/ui/story/cardLayer.ts` | 81 | `godot/src/ui/story/card_layer.gd` | PORT |  |
| `src/ui/story/dialogueBox.ts` | 345 | `godot/src/ui/story/dialogue_box.gd` | PORT |  |
| `src/ui/story/showcase.ts` | 154 | `godot/src/ui/story/showcase.gd` | PORT |  |
| `src/ui/story/speakers.ts` | 52 | `godot/src/ui/story/speakers.gd` | PORT |  |
| `src/ui/story/storyHud.ts` | 201 | `godot/src/ui/story/story_hud.gd` | PORT |  |
| `src/ui/story/storyHudLayout.ts` | 169 | `godot/src/ui/story/story_hud_layout.gd` | PORT |  |
| `src/ui/story/storyLayout.ts` | 105 | `godot/src/ui/story/story_layout.gd` | PORT |  |

## Outputs (new, no TS twin)

| Path | What |
|---|---|
| `godot/shaders/color_matrix.gdshader` | the bleach of `story/engine/effects.ts` (PIXI `ColorMatrixFilter.saturate`'s matrix) |
| `godot/src/story/steps/s.gd` | `class_name S`: the step factories (`S.say`, `S.ask`, `S.card`, `S.walk`, ...) with a recording mode for the skeleton test; `move`, `wait` as Step classes |
| `scripts/godot/dump/campaign.dump.ts` | runs under Vitest (`scripts/godot/vitest.dump.config.ts`, called by `dump/run.mjs`), not in the page nor as a plain Node dump: it needs `vi.mock`. It records literals and strings (an argument computed with `Math.*` is recorded as its source text: the skeleton compares the calls, not their numbers). For every scripted sub-level (36): the **skeleton** (with `vi.mock` of the factory modules recording each call with its literal arguments in order; nested `ask` options and `branch` arms included; functions written as `"<fn:onUpdate>"`) into `godot/tests/fixtures/campaign/skeleton/<id>.json`, and the **text** (every player-facing string in order: say, card, ask, options, objectives, pickup labels and texts, `happens`, `source`, intros, casts, the Professor) into `godot/tests/fixtures/campaign/text/<id>.json`; plus chapter metadata |
| `scripts/godot/chapter_strings.mjs` | the **literals** check: every string literal and template part of `src/content/campaign/chapters/chN.ts` in source order (`parseSync` of vite's oxc, already used by `scripts/tiled/source.ts`), kept when it holds an uppercase letter and no lowercase one (game text is uppercase), written to `godot/tests/fixtures/campaign/literals/chN.json`; a GDScript tokenizer in the test reads `chN.gd`'s string literals and checks the TS list is in it in the same order. It catches text built inside closures at run time (`ch3.ts` builds the cook's lines inside a function), which the skeleton and text dumps never see |
| `godot/src/automation/sv.gd` | `story_ids()`, `play_story(id)` (what `?story=X.Y` does until the flow comes in phase 09), `StoryScene` reachable through `scene()`/`top()` with `debug_state()`, `debug_skip()`, `marker(m)` |
| `godot/src/automation/debug_menu.gd` | adds PLAY SCENE (the sub-levels of the ported chapters; empty until phase 08) and STORY UI (a development scene showing the dialogue box, a choice, a card, a notice, the showcase and the visor, with lines taken from the text fixtures: no new text) |
| `godot/src/automation/smoke.gd` | plays a sub-level by id under the autopilot to its end (`--runner=smoke --story=X.Y`), failing on logged errors, missing textures, a step that never ends, and the marker check (`checkSpot`'s error) |

## Steps

**A. The campaign.** `systems/campaign/*`, `core/state/campaignSave.ts` (`beginAttempt` with `duplicate(true)`,
`savedAt` from an injectable clock, the harness's 1 January 2026 12:00 UTC under automation; saved and loaded with
`JsJson`, phase 02: 17 significant digits, so `playTime = 2186.4000000002284` comes back within an ulp). Fixtures:
`newCampaign()`; effect sequences and their change labels; `graceTier`, `ending`, `endingNotes` over a meter grid;
`cleanBand`/`cleanKit`/`cleanBelly` on damaged inputs; `migrateV1` and `migrateV2` on the realistic old saves of the TS
tests; `loadCampaign` on `docs/baselines/save-*.json` (parsed, compared key-order-free: integers and strings exactly,
other numbers with `check_near`).

**B. The engine.** `step.ts`, `runner.ts`, `context.ts`, `controls.ts`, `stage.ts` (a `World` from `story_maps.gd`,
actors dressed, markers, `checkSpot`), `effects.ts` (the colour matrix shader), `storyScene.ts` (kind `StoryScene`; the
update order: menu, pilot, step, player, actors, world, fx; timers sorted with `StableSort`; `settle`; `back`; metrics;
`debugState`; `Forage` is a stub until phase 08, `FILES.md`, "Stubs"), the small systems it needs (`dialogueGestures`, `headGearPose`, `visorSlit`), `entities/headGear.ts`,
`carriedLabel.ts`. Port `tests/resumeStep.test.ts` and `storyControls.test.ts`; a queue-operation fixture (start, stop,
resume order of a scripted interrupt sequence).

**C. Steps and names.** `story/steps/*` with `S`, `story/names.ts` (the sort by length through `StableSort`). Every step
and wrapper has `kind` = its TS class name (`SayStep`, `AskStep`, `CardStep`, `ResumeStep`, ...). Fixtures: `cardTiming`
for every card text; `optionView` over options and Sentiment; `oldWordRanges`/`withNames` for every say and card text.

**D. The story UI.** `ui/story/*` (not `band/`), `ui/hud/noticeStack.ts` (the story HUD's notices), `ui/effects/screenOverlay.ts`, `visorOverlay.ts`,
`ui/minigames/sideways.ts` (pure; the HUD's layout imports it). Fixtures: every layout function over the grids (upright
192..270 x 310..600, sideways 320..642 x 198..270); the dialogue's wrapped lines for every say line at 192, 216 and 270
px; the choice rects per viewport.

**E. The autopilot.** `story/pilot/autopilot.ts` (its xorshift with 32-bit masks, `gauss` through `JsMath.log/cos`,
`pickFor`, Dijkstra `findPath` with the TS open-list order; acting only through `SvInput`). Fixtures: its random
sequences for seeds 1..10; `findPath` for start/target samples on all 33 maps with and without a danger grid.

**F. Skeleton, text and literals.** `campaign.dump.ts` and `chapter_strings.mjs` for all chapters now (the later phases
only compare). `S`'s recording mode, and the test that compares a ported chapter's recorded skeleton, text and string
literals with the fixtures (it skips chapters not ported yet and says so).

**G. Automation, screens, end.** `Sv` story members, `--story=X.Y`, PLAY SCENE, STORY UI, the story smoke runner; screens
of STORY UI's states next to `docs/baselines/story-pause.png`-like TS shots (take the TS ones with the harness on 1.1 at
the same moments if needed); APK (version code 70, `port-07`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/band.test.ts` | 153 | `godot/tests/unit/test_band.gd` | the campaign band rules (systems/campaign/band, the save) |
| `tests/cards.test.ts` | 60 | `godot/tests/unit/test_cards.gd` |  |
| `tests/choiceTaps.test.ts` | 273 | `godot/tests/unit/test_choice_taps.gd` |  |
| `tests/dialogueGestures.test.ts` | 54 | `godot/tests/unit/test_dialogue_gestures.gd` |  |
| `tests/dreamCostume.test.ts` | 68 | `godot/tests/unit/test_dream_costume.gd` |  |
| `tests/headGear.test.ts` | 140 | `godot/tests/unit/test_head_gear.gd` | the pose in 07; the art checks become checks of the baked PNGs (03) |
| `tests/resumeStep.test.ts` | 44 | `godot/tests/unit/test_resume_step.gd` |  |
| `tests/showcase.test.ts` | 176 | `godot/tests/unit/test_showcase.gd` |  |
| `tests/storyControls.test.ts` | 81 | `godot/tests/unit/test_story_controls.gd` |  |
| `tests/storyHudSideways.test.ts` | 168 | `godot/tests/unit/test_story_hud_sideways.gd` | the bridge notices' cases in 12 |
| `tests/storyLandscape.test.ts` | 190 | `godot/tests/unit/test_story_landscape.gd` |  |
| `tests/visorSlit.test.ts` | 81 | `godot/tests/unit/test_visor_slit.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:dump:check` | exits 0 (the skeleton and text fixtures for all 36 sub-levels are committed) |
| `npm run godot:test` | all pass: campaign rules and migrations, the baselines' saves loaded, the engine's queue trace, card timing, option views, names, layouts, wrapped lines, autopilot sequences and paths |
| `--runner=screens --scenario=story-ui-*` + `godot:compare` | sheets looked at |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach) and the story UI sheets (render).
- What to try: DEBUG > STORY UI: tap through the lines (a tap finishes the typing, the next shows the line), pick a choice
  with a tap and with the keys, look at a card, the showcase, the visor; sideways too. The real scenes come in the next
  phase.
- The next prompt: phase 08.
