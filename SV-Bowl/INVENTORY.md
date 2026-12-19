# Reading inventory and route evidence

[Original dialogue fixture revision](https://github.com/fopearcano/supervillained-vg1-mod1/tree/319868a63e061d6980fdfaabda296d6267715d6c) · godot-port · 17 December 2026. The reviewed ledger recorded Phase 08 done. The finished Godot checkout is the authority for implementation, state and testing.

## Godot evidence for the action plan

- [Switch-over record](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/docs/godot-port/STATUS.md) records Phase 18 done. Validate the local branch and use its actual baseline.
- [First route](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/docs/baselines/playtest-first.md) and [random route](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/docs/baselines/playtest-random.md) both logged zero Treats eaten in 1.3. The first run logged 796 across the automated campaign. Focus on the placement and action around them. These runs exclude 1.0 and do not estimate how long a player reads.
- Inspect [the current walks](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/src/story/walk/forage.gd), [chapter one](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/src/content/campaign/chapters/ch1.gd), [the neighborhood](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/data/maps/neighborhood.json) and [the return](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/src/content/campaign/chapters/ch8.gd). The gang scare at the bowl is a proposed change. The original source has the toll and the compulsory choice.

## Scope

All 37 scenes are present. The old manuscript word counts have been removed from this edition because the revised copy is a working draft. Measure actual words seen across matched routes as directed in QA.md, including the dynamic material outside the recorded fixtures. A row is an editorial decision, not a mandatory tap.

## Decision coverage

The reference contains 292 say entries, 117 cards and 11 ask prompts across the 36 scripted scenes. The separate park gets an entry-body edit and manual tests. All 36 remembered say entries keep their exact text keys. Callback-based memories are additional. The scene sheets also preserve the 23 recorded answer labels, with proposed copy for the 85 non-empty recorded objectives. Existing blank objective clears stay intact. These counts exclude dynamically created steps. See RUNTIME.md.

| Scene | KEEP | EDIT | CUT | PLAY | BOOK | Old walk s | Old mini s |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1.0 | — | — | — | — | — | park | manual |
| 1.1 | 1 | 4 | 2 | 1 | 1 | 4 | 0 |
| 1.2 | 7 | 20 | 6 | 1 | 1 | 12 | 0 |
| 1.3 | 2 | 0 | 5 | 4 | 0 | 16 | 0 |
| 1.4 | 2 | 4 | 4 | 2 | 1 | 2 | 0 |
| 1.5 | 2 | 5 | 0 | 0 | 1 | 1 | 0 |
| 2.1 | 3 | 2 | 3 | 0 | 0 | 17 | 0 |
| 2.2 | 3 | 8 | 3 | 3 | 1 | 79 | 0 |
| 2.3 | 2 | 10 | 6 | 3 | 1 | 161 | 0 |
| 3.1 | 1 | 2 | 1 | 0 | 1 | 57 | 0 |
| 3.2 | 5 | 3 | 5 | 2 | 0 | 105 | 0 |
| 3.3 | 1 | 4 | 0 | 0 | 1 | 8 | 0 |
| 3.4 | 2 | 5 | 4 | 2 | 0 | 69 | 0 |
| 4.1 | 3 | 1 | 4 | 1 | 1 | 133 | 14 |
| 4.2 | 0 | 1 | 0 | 0 | 1 | 2 | 7 |
| 4.3 | 3 | 5 | 1 | 1 | 0 | 65 | 15 |
| 5.1 | 4 | 6 | 2 | 0 | 1 | 11 | 0 |
| 5.2 | 0 | 5 | 2 | 2 | 1 | 81 | 24 |
| 5.3 | 3 | 6 | 1 | 1 | 1 | 159 | 0 |
| 5.4 | 1 | 4 | 0 | 0 | 0 | 0 | 3 |
| 5.5 | 0 | 1 | 1 | 1 | 1 | 13 | 0 |
| 6.1 | 2 | 5 | 4 | 2 | 1 | 148 | 0 |
| 6.2 | 1 | 2 | 1 | 0 | 1 | 24 | 10 |
| 6.3 | 5 | 8 | 3 | 1 | 0 | 80 | 0 |
| 7.1 | 1 | 3 | 3 | 0 | 1 | 18 | 12 |
| 7.2 | 1 | 4 | 1 | 1 | 1 | 33 | 0 |
| 7.3 | 5 | 4 | 2 | 1 | 0 | 36 | 0 |
| 7.4 | 2 | 2 | 0 | 1 | 1 | 53 | 0 |
| 7.5 | 1 | 5 | 1 | 1 | 0 | 11 | 0 |
| 7.6 | 1 | 5 | 3 | 0 | 1 | 10 | 0 |
| 7.7 | 6 | 10 | 2 | 0 | 0 | 4 | 27 |
| 7.8 | 0 | 8 | 0 | 0 | 1 | 33 | 0 |
| 7.9 | 3 | 11 | 7 | 2 | 0 | 172 | 0 |
| 8.1 | 1 | 2 | 3 | 0 | 1 | 93 | 0 |
| 8.2 | 4 | 7 | 2 | 0 | 0 | 5 | 0 |
| 8.3 | 2 | 0 | 7 | 2 | 0 | 3 | 0 |
| 8.4 | 6 | 6 | 7 | 3 | 0 | 118 | 0 |

## Reference material

Source anchors in the reviewed revision include docs/STORY.md, docs/STORY-SOURCES.md, the eight src/content/campaign/chapters files, src/core/flow/storyCards.ts and storyFlow.ts, campaign rules and endings, the park loop, dialogue and walk steps, Godot chapter 1 and its walk, dialogue and save implementations, and godot/tests/fixtures/campaign/text for each scripted scene. The available record of 7.9 disagrees on the total ash population. Verify the port. Keep the ash requirement distinct from optional Treats.

Timing columns quote the archived docs/baselines/playtest-first.md at this revision, using choice first, skill 0.7, seed 1 and the knight policy. They describe the original automated run. Use them to recognise unusually dense or sparse activities. No minimum per scene follows. Consult the current Phase 18 switch-over record and its replacements for verification. The plan requires no TypeScript source in the working tree.
