# The reading between scenes

These are TypeScript reference names. Find their equivalents in the finished Godot port. Test from New Game and Continue. Autopilot skips entry and Professor cards and the 1.0 walk. Direct scene launch also misses the lead-in.

## Entering a scene

In `StoryFlow.showSub()`, 1.0 uses only `subLevelCard()`. Its `happens` carries the premise. Never count the unused level-one `intro` as a saving. For later chapter starts, combine `levelCard()` orientation and the first scene’s cue in one existing card. Keep the level, title and scene ID. Elsewhere replace plot previews with the cue. Avoid repeating it as a separate in-scene card. Cast and sources are design notes.

## Chapter boundaries

Keep `finishSub()` saving before the logo, `professorCard()` and next transition. Keep Bearder’s portrait. Give him one observation the player couldn’t learn by looking. Suggested copy follows.

| Level | Opening | Bearder after play |
|---|---|---|
| 1 | Use the walk cue | CLARI USUALLY HEARD ABOUT DECISIONS AFTERWARDS. |
| 2 | THE FOURTH CRUSADE. IN HIS DREAM ZAMPANO TAKES CLARI'S PLACE. | VILLEHARDOUIN SIGNED FOR THE SHIPS. LITTLE KNIGHTS LIKE CLARI HAD TO PAY. |
| 3 | VENICE, SUMMER 1202. | THE MARSHAL SAYS THEY OWED 34,000 MARKS. CLARI SAYS 36,000. |
| 4 | AUTUMN 1202. EVERY HORSE IS SEASICK. | ONLY THE GREAT MEN KNEW THE PLAN, SAYS CLARI. |
| 5 | THE SAME CROSS ON HIS BACK AND THEIR TOWERS. | EVEN OUR TWO CHRONICLERS DISAGREE ABOUT WHO WAS ABSOLVED. |
| 6 | ZARA, WINTER 1202-03. | A PRINCE PROMISED TWO HUNDRED THOUSAND MARKS. YOU WOULD HAVE BELIEVED HIM TOO. |
| 7 | CONSTANTINOPLE, JUNE 1203. THE CITY LOOKS BACK. | NO HARM, SAYS CLARI. ASK NIKETAS IN HIS OWN DOORWAY. |
| 8 | THE DREAM IS COMING APART. | CLARI SWORE HE TOLD THE TRUTH. I THINK HE BELIEVED IT. |

## After 8.4

Retain `showEnding()` and `endingCard()` after Bearder. Only the 7.8 oath selects the ending title. The shared SUPERVILLAINED moment already happened in 8.3 on both paths. Never present The Witness as failure to stand up on the lawn.

- **THE KNIGHT** (`knight`, enforced) — ZAMPANO SPOKE WHEN THE STREET FELL QUIET. TOMORROW HE CAN DO IT AGAIN.
- **THE WITNESS** (`alpha`, otherwise) — NIKETAS SPOKE. UNDER THE DESK, ZAMPANO GAVE HIM BACK HIS WORDS.

Keep both `endingNotes()` clauses brief. Test Grace boundaries 40 and 70, Standing 35 and 60, both titles, totals, THE END and menu return.

## Runtime checks

Audit inserted dialogue, interrupts, pickup lines, notices and retry hints during play. Separate optional Book and glossary reading. Protect saved strings, replay warnings, migration notices, pause confirmations and control cues. Check both orientations. In the reference, nonjustified text shortened to 60 characters or fewer can change columns in landscape. Keep meter groups together above TAP TO CONTINUE.

### Exact meter copy

Use the existing Grace and Standing branches in that order. Keep the source thresholds in configuration and do not hard-code them again. Pair one line from each column.

| Tier | Grace | Standing |
|---|---|---|
| High | HE KEPT EVEN THE PROMISES NOBODY CHECKED. | THE CAMP REMEMBERS HIM FONDLY. |
| Middle | HE KEPT MOST. THE REST NEEDS A LONG EXPLANATION. | THE CAMP REMEMBERS HIM. MORE OR LESS. |
| Low | EVERYONE FORGAVE HIM. HE HASN'T QUITE MANAGED IT. | THE MARSHAL REMEMBERS WHO SPOKE AGAINST HIM. |

Retain Bearder’s existing attribution when present. Keep the ending title, body, two clauses, Values and Marvels counts, Supervillained and Grace values, THE END and the existing exit. Preserve the internal identifier alpha. Winning the last encounter, Grace, the lamp and the sharing decision never select an ending.

### Entry flow

Use the short cue as the entire `happens` body. Keep the park briefing separate. In a normal fresh chapter, use the existing sub-level renderer to show the short level line plus the cue in a single card, once. Respect the existing with-chapter flag on Continue. On a replay preserve the replay warning. Keep the audio and one transition into the existing start callback, including on restart or load. No extra card on direct entry. In the scenario where a chapter is resumed midway, avoid adding a chapter opener that was never shown there. Keep all existing save and attempt boundaries.
