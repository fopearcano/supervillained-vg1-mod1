# Phase 11: Mini-games I and level 4

**Goal.** The frame every mini-game runs in (controls handed to the game, the objective worded for touch or keys, the
game's own seeded `rng`, the graded end held on the board with its banner and sound, rough results, TRY AGAIN / GO ON,
SKIP SCENE's settle, the sideways layout under the pause), the beat games (the parade 4.1, the rowing 4.3) with their
music, the action games (the skiff 4.2, the ladders 5.2, the tug of war 7.1 and 7.7) with their boards, and level 4.

**Needs:** 10. **Size:** about 3,300 TS lines and 3,600 lines of tests (the largest test load). **Two sessions expected**:
checkpoint after step C (commit, push, `STATUS.md` "in progress (step C done)").

## Inputs

- TS files below and their tests; `ch4.ts` with `docs/STORY.md` (level 4); `CLAUDE.md` (root), "A mini-game" (the
  contract: `start`, `update`, `redraw`, `pilot`, `objective`, `ending`, `outro`, `tally`, `retry`, rewards after the hold);
  `DECISIONS.md` entries "The mini-games finished (2026-12-12)" and "The mini-games: the owner's calls decided for him";
  `docs/SCRIPT-CONTRACT.md` section 7 (`MiniGameStep.game`, `.choice`, `.banner`, `MiniGame.time`, the `metrics.minis`
  entries `<Kind>:<result>`); `scripts/story-smoke.mjs` group `keys` (the parade's TRY AGAIN / GO ON);
  `docs/baselines/story-4.1.png`; `public/minigame-art/` (the painted backdrops).

## The TS files of this phase (22 files, 3,308 lines)

Each row of `FILES.md` with phase 11: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/campaign/chapters/ch4.ts` | 269 | `godot/src/content/campaign/chapters/ch4.gd` | PORT |  |
| `src/story/minigames/action.ts` | 337 | `godot/src/story/minigames/action.gd` | PORT |  |
| `src/story/minigames/buttonPicker.ts` | 122 | `godot/src/story/minigames/button_picker.gd` | PORT |  |
| `src/story/minigames/index.ts` | 5 | `-` | DROP | barrel |
| `src/story/minigames/miniGame.ts` | 385 | `godot/src/story/minigames/mini_game.gd` | PORT |  |
| `src/story/minigames/retryChoice.ts` | 88 | `godot/src/story/minigames/retry_choice.gd` | PORT |  |
| `src/story/minigames/rhythm.ts` | 239 | `godot/src/story/minigames/rhythm.gd` | PORT | class_name RhythmGame |
| `src/systems/story/beatScore.ts` | 103 | `godot/src/systems/story/beat_score.gd` | PORT |  |
| `src/systems/story/boat.ts` | 86 | `godot/src/systems/story/boat.gd` | PORT |  |
| `src/systems/story/ladders.ts` | 158 | `godot/src/systems/story/ladders.gd` | PORT |  |
| `src/systems/story/miniGrade.ts` | 38 | `godot/src/systems/story/mini_grade.gd` | PORT |  |
| `src/systems/story/rhythm.ts` | 190 | `godot/src/systems/story/rhythm.gd` | PORT | class_name RhythmRules |
| `src/systems/story/tug.ts` | 40 | `godot/src/systems/story/tug.gd` | PORT |  |
| `src/ui/minigames/actionHints.ts` | 42 | `godot/src/ui/minigames/action_hints.gd` | PORT |  |
| `src/ui/minigames/beatFigure.ts` | 104 | `godot/src/ui/minigames/beat_figure.gd` | PORT |  |
| `src/ui/minigames/boatView.ts` | 243 | `godot/src/ui/minigames/boat_view.gd` | PORT |  |
| `src/ui/minigames/buttonList.ts` | 83 | `godot/src/ui/minigames/button_list.gd` | PORT |  |
| `src/ui/minigames/laddersView.ts` | 201 | `godot/src/ui/minigames/ladders_view.gd` | PORT |  |
| `src/ui/minigames/resultBanner.ts` | 101 | `godot/src/ui/minigames/result_banner.gd` | PORT |  |
| `src/ui/minigames/retryView.ts` | 42 | `godot/src/ui/minigames/retry_view.gd` | PORT |  |
| `src/ui/minigames/rhythmView.ts` | 171 | `godot/src/ui/minigames/rhythm_view.gd` | PORT |  |
| `src/ui/minigames/tugView.ts` | 261 | `godot/src/ui/minigames/tug_view.gd` | PORT |  |

## Steps

**A. Rules.** `systems/story/{rhythm,beatScore,boat,ladders,tug,miniGrade}.ts`. Fixtures: press-script judgement traces
at the three difficulties (`rhythm`), `VENI_CREATOR` and `ROWING_CALL` and `notesDue`, `pitchRate` through `JsMath.pow`,
seeded traces of boat, ladders (two draws per stone) and tug, `miniGrade`/`miniReward`/`retryPick` tables.

**B. The frame.** `story/minigames/miniGame.ts` (kind `MiniGameStep`; one `SvRandom` draw seeds each try's `Rng`;
rewards applied after the outro; `settle` on SKIP), `buttonPicker.ts`, `retryChoice.ts`; views `resultBanner`,
`retryView`, `buttonList`, `actionHints`. Port `tests/minigameFrame.test.ts` (phase traces for won, rough, lost + retry,
lost + go on).

**C. Beat games.** `story/minigames/rhythm.ts` (kind `RhythmGame`; judging on the game clock; notes on the SFX bus as voices
with `pitch_scale` and `stop()`), `rhythmView`, `beatFigure` (its oar drawn as the TS draws it; if it is code-drawn art,
bake it instead and say so). Measure the press-to-sound latency on the container and write it in `STATUS.md`; the judging
stays on game time. Play the parade in the web export too (Sample playback, as phase 10 checked for the band) and keep
what phase 10 chose for the web.

**D. Action games.** `story/minigames/action.ts` (`LaddersGame`, `TugGame`, `BoatGame`; kinds as the TS), `laddersView`
(the masonry tiled), `boatView`, `tugView` (the painted layers reduced with the ported `resample`/`downscale`).
Port `tests/actionGames.test.ts` and `actionGamesInput.test.ts` with the same press schedules.

**E. Level 4.** `ch4.gd`; skeleton, text and literals equal; smoke 4.1 to 4.3 and the `keys` group's parade part; traces; the
playtest to 4.3 compared for levels 1 to 4, and the losing path: `npm run godot:playtest -- --from=4.1 --to=4.3
--difficulty=crusader --skill=0` (TRY AGAIN then GO ON) compared with the TS run of the same flags.

**F. Screens and end.** `story-4.1` and every board of the TS `minigames` scenario of `scripts/screenshot.mjs` (upright and
sideways) next to the TS; APK (version code 110, `port-11`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/actionGames.test.ts` | 664 | `godot/tests/unit/test_action_games.gd` |  |
| `tests/actionGamesInput.test.ts` | 319 | `godot/tests/unit/test_action_games_input.gd` |  |
| `tests/beatScore.test.ts` | 96 | `godot/tests/unit/test_beat_score.gd` |  |
| `tests/minigameFrame.test.ts` | 862 | `godot/tests/unit/test_minigame_frame.gd` |  |
| `tests/minigamesSideways.test.ts` | 710 | `godot/tests/unit/test_minigames_sideways.gd` | sideways.ts in 07; boards in 11-12 |
| `tests/rhythm.test.ts` | 942 | `godot/tests/unit/test_rhythm.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass: rhythm, beatScore, actionGames, actionGamesInput, minigameFrame, the sideways boards |
| `npm run godot:smoke -- 4.1 4.2 4.3 keys` | exit 0 (keys: the parade lost twice, TRY AGAIN, then GO ON) |
| `npm run godot:trace -- --story=<id>` for 4.1, 4.2, 4.3 | to the end: no difference, or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step (any other difference is a port bug, fixed in this phase) |
| `npm run godot:playtest -- --to=4.3` + compare (both baselines, `--only=1.1-4.3`, with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3, if any); the crusader/skill 0 run against the TS's | equal or explained; level 4 at 150 s or more |
| screens of the boards + `godot:compare` | looked at |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach) and the board sheets (render).
- What to try: level 4: the parade (tap on the beat; lose it on purpose: TRY AGAIN and GO ON), the skiff, the rowing; also
  DEBUG > PLAY SCENE for the ladders (5.2) and the tug (7.1) boards. Listen: are the beats in time with the taps?
- The next prompt: phase 12.
