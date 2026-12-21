# The framing (entry cards, level openings, the Professor, both endings): playback checklist (for the human playtest; prompt 13 stops here)

Nothing below has been observed by a person. Tick a box only from an observation. "Automated" says what a script already proved. The owner has deferred every human playtest until the game works to the end: these are NOT a gate.

## What to play
1. The reference (`63faa6f`, a web build or `npm run play` in a worktree of it) and this branch, same device and orientation, muted first.
2. NEW GAME through 2.1 (level 1's scenes, then level 2's first card); CONTINUE from a save in the middle of a level; a level's screen: its first scene fresh, then replayed.
3. From 8.4's gate to the menu, once after an enforced oath (THE KNIGHT), once after a silent or drowned 7.8 (THE WITNESS), with low, middle and high Grace and Standing.
4. Upright on the narrowest phone (about 216 px of logical width, 192 x 310 the smallest) and held sideways (320 x 198 the shortest), once each.

## Observe
| # | Question | Pass looks like | Automated | Result |
|---|---|---|---|---|
| 1 | Each scene's card: did you know what to do first, without being told the scene's plot? | yes | every `happens` is the sheet's cue, at most 60 characters, once on its card, never a card again inside its scene (`test_framing.gd`) | pending |
| 2 | A level's first scene: one card with the level's opening and the scene's cue; was it enough to know where and when you were? | yes | one card (LEVEL N, title, opening, id + title, cue) on NEW GAME's level 2, CONTINUE at a level's first, the end of a level and the level's screen (`test_story_flow.gd`, the game's chapters, levels 2-8) | pending |
| 3 | CONTINUE in the middle of a level, a replay, a migrated save: no level opening shown that the level never opened with? | yes | the scene's card alone (all levels), the replay note without the opening, v1/v2 saves' notice then the scene's card | pending |
| 4 | The Professor after each level: did his one line tell you something you could not see? | yes | one observation per level, the portrait and his name kept (`story-professor` capture differs on purpose) | pending |
| 5 | After 8.4: did the last dog's drink stay in your mind through CUT and the logo? | yes | the drink, then CUT., then the logo over the frozen gate with the dog still at the rim and the bowl, Zampano and Santina on the view; no line between (`test_story_flow.gd`) | pending |
| 6 | The ending: did THE WITNESS read as a different honesty, not a failure? Did THE KNIGHT name what he did? | yes | the title by the oath alone; the two bodies; no SILENT, FAIL or NOTHING in the witness's | pending |
| 7 | The two notes and the counts: readable together before TAP TO CONTINUE? | yes | one page on every upright and sideways view, the notes, counts and meters on it (`test_framing.gd`) | pending |
| 8 | Timing: the whole run on the reference and here (TIMING.md): how much shorter is the reading between scenes for a person? | reported, not judged | about 2,600 words fewer (2,984 -> 378 over the cards; the endings 69/56 -> 13/11); the autopilot never read cards: its times do not move | pending |
