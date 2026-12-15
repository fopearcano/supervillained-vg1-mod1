# Phase 12: Word games, the flying bridge, levels 5 and 6

**Goal.** The letter (5.4: its slots, its tone read honest, mixed or excusing, its rewards inside the game), the rumour
(6.2: slips counted once per piece), the flying bridge (7.7: the sea's swing, the axe-man, the drop, the haul and the
hold, misses and tears), their boards, and levels 5 and 6. The bridge's level comes in phase 13; its game is ported and
proven here.

**Needs:** 11. **Size:** about 2,600 TS lines.

## Inputs

- TS files below and their tests; `ch5.ts`, `ch6.ts` with `docs/STORY.md` (levels 5 and 6); `CLAUDE.md` (root), "A
  mini-game" (the letter is not graded; every outcome a tap reaches is reachable from the keys); `DECISIONS.md` entries on
  the mini-games and "The siege of Constantinople, played"; `docs/SCRIPT-CONTRACT.md` section 7 (the word games' `buttons`,
  `picker`, `guardT`, `LetterGame.picks`, `RumourGame.placed`, button ids, the letter's flags, `BridgeGame.s` and `.cfg`);
  `scripts/story-smoke.mjs` group `keys` (letter, rumour, bridge); `docs/baselines/story-5.4.png`, `story-6.2.png`,
  `story-6.3.png`.

## The TS files of this phase (10 files, 2,576 lines)

Each row of `FILES.md` with phase 12: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/campaign/chapters/ch5.ts` | 402 | `godot/src/content/campaign/chapters/ch5.gd` | PORT |  |
| `src/content/campaign/chapters/ch6.ts` | 248 | `godot/src/content/campaign/chapters/ch6.gd` | PORT |  |
| `src/story/minigames/bridge.ts` | 223 | `godot/src/story/minigames/bridge.gd` | PORT |  |
| `src/story/minigames/words.ts` | 387 | `godot/src/story/minigames/words.gd` | PORT |  |
| `src/systems/story/flyingBridge.ts` | 257 | `godot/src/systems/story/flying_bridge.gd` | PORT |  |
| `src/systems/story/letter.ts` | 114 | `godot/src/systems/story/letter.gd` | PORT |  |
| `src/systems/story/rumour.ts` | 82 | `godot/src/systems/story/rumour.gd` | PORT |  |
| `src/ui/minigames/bridgeView.ts` | 469 | `godot/src/ui/minigames/bridge_view.gd` | PORT |  |
| `src/ui/minigames/wordsLayout.ts` | 106 | `godot/src/ui/minigames/words_layout.gd` | PORT |  |
| `src/ui/minigames/wordsView.ts` | 288 | `godot/src/ui/minigames/words_view.gd` | PORT |  |

## Steps

**A. Rules.** `systems/story/{letter,rumour,flyingBridge}.ts`. Fixtures: the tone for every slot combination; rumour
shuffles per seed (n-1 draws) and slip counts for pick sequences; bridge traces for seeds and press schedules (`sin` of
time through `JsMath`).

**B. Word games.** `story/minigames/words.ts` (`WordGame`, `LetterGame`, `RumourGame`; kinds; the guard after each phase;
`ButtonPicker`), `ui/minigames/wordsLayout.ts` (heights measured with `PixelText`), `wordsView.ts`. Port
`tests/wordGames.test.ts` and `wordRules.test.ts`.

**C. The bridge.** `story/minigames/bridge.ts` (kind `BridgeGame`; tap thirds), `ui/minigames/bridgeView.ts` (the painted
sky cropped and reduced as the TS). Port `tests/bridgeGame.test.ts`, `bridgeScreen.test.ts`, `flyingBridge.test.ts`.

**D. Levels 5 and 6.** `ch5.gd`, `ch6.gd` (ch5's popup draw through `SvRandom`); skeleton, text and literals equal; smoke 5.1 to
6.3 and the `keys` group (letter, rumour, bridge from the keyboard); traces; the playtest to 6.3 compared for levels 1 to 6.

**E. Screens and end.** `story-5.4`, `story-6.2`, `story-6.3`, the word boards and the bridge upright and sideways next to
the TS; APK (version code 120, `port-12`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/bridgeGame.test.ts` | 337 | `godot/tests/unit/test_bridge_game.gd` |  |
| `tests/bridgeScreen.test.ts` | 218 | `godot/tests/unit/test_bridge_screen.gd` |  |
| `tests/flyingBridge.test.ts` | 400 | `godot/tests/unit/test_flying_bridge.gd` |  |
| `tests/wordGames.test.ts` | 772 | `godot/tests/unit/test_word_games.gd` |  |
| `tests/wordRules.test.ts` | 188 | `godot/tests/unit/test_word_rules.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass |
| `npm run godot:smoke -- 5.1 5.2 5.3 5.4 5.5 6.1 6.2 6.3 keys` | exit 0 (keys: letter, rumour and bridge played from the keyboard, the letter's tone flag `mixed` for the smoke's letter) |
| `npm run godot:trace -- --story=<id>` for 5.1 to 6.3 | to the end: no difference, or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step (any other difference is a port bug, fixed in this phase) |
| `npm run godot:playtest -- --to=6.3` + compare (both baselines, `--only=1.1-6.3`, with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3, if any) | equal or explained; levels 5 and 6 at 150 s or more |
| screens + `godot:compare` | looked at |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach) and the sheets (render).
- What to try: levels 5 and 6: the ladders at Zara, the letter (write it honest, then excusing, and see the replies), the
  rumour in the winter camp; DEBUG > PLAY SCENE 7.7 for the flying bridge (its level comes next).
- The next prompt: phase 13.
