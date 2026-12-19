# Script inventory (from the frozen skeleton fixtures, which test_chapter_scripts.gd holds equal to the live chapter scripts)

Counts are top-level records plus nested option/branch records where the fixture nests them. Dynamic steps made inside callbacks (ctx.insert, S.fx in lambdas, pickups with text) are not in the skeleton; see the grep table below.

| scene | say | card | ask | walk | mini | fx | call | other |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| 1.1 | 5 | 4 | 0 | 1 | 0 | 0 | 4 | flash:1, move:2, shake:2, sound:2, stage:1 |
| 1.2 | 21 | 7 | 2 | 6 | 0 | 4 | 8 | branch:1, face:1, prof:5, shake:1, sound:1, wait:1 |
| 1.3 | 8 | 2 | 1 | 1 | 0 | 1 | 5 | move:1 |
| 1.4 | 11 | 2 | 0 | 2 | 0 | 2 | 4 | carry:1, face:1, move:1, shake:1 |
| 1.5 | 3 | 2 | 1 | 1 | 0 | 0 | 2 | carry:1, dropCarried:1, prof:2, wait:1 |
| 2.1 | 3 | 4 | 0 | 1 | 0 | 0 | 2 | prof:1 |
| 2.2 | 12 | 5 | 1 | 1 | 0 | 1 | 6 |  |
| 2.3 | 13 | 9 | 0 | 5 | 0 | 1 | 8 | emote:1, skin:1, sound:1 |
| 3.1 | 3 | 2 | 0 | 3 | 0 | 1 | 2 | objective:2 |
| 3.2 | 12 | 3 | 0 | 4 | 0 | 1 | 4 | carry:3, dropCarried:1, objective:3 |
| 3.3 | 3 | 3 | 0 | 2 | 0 | 1 | 1 | objective:1 |
| 3.4 | 9 | 4 | 0 | 3 | 0 | 1 | 6 | objective:4 |
| 4.1 | 7 | 3 | 0 | 2 | 1 | 0 | 5 | stage:1 |
| 4.2 | 2 | 0 | 0 | 1 | 1 | 0 | 2 | carry:1, dropCarried:1, stage:1 |
| 4.3 | 8 | 2 | 0 | 2 | 1 | 1 | 2 | stage:1 |
| 5.1 | 11 | 1 | 1 | 3 | 0 | 0 | 1 | carry:2, dropCarried:1, stage:1 |
| 5.2 | 6 | 4 | 0 | 2 | 1 | 1 | 4 | stage:1 |
| 5.3 | 9 | 2 | 1 | 2 | 0 | 0 | 4 | stage:1 |
| 5.4 | 5 | 0 | 0 | 0 | 1 | 0 | 1 | stage:1 |
| 5.5 | 2 | 2 | 0 | 3 | 0 | 0 | 2 | carry:1, dropCarried:1, stage:1 |
| 6.1 | 11 | 2 | 1 | 2 | 0 | 0 | 3 | move:1, stage:1 |
| 6.2 | 4 | 1 | 0 | 1 | 1 | 0 | 0 | stage:1 |
| 6.3 | 11 | 5 | 1 | 1 | 0 | 0 | 4 | stage:1 |
| 7.1 | 5 | 3 | 0 | 1 | 1 | 0 | 1 |  |
| 7.2 | 4 | 4 | 0 | 3 | 0 | 0 | 3 | carry:1, dropCarried:1 |
| 7.3 | 9 | 3 | 0 | 2 | 0 | 0 | 3 |  |
| 7.4 | 5 | 1 | 0 | 1 | 0 | 1 | 1 | stage:1 |
| 7.5 | 6 | 2 | 0 | 2 | 0 | 0 | 4 | carry:1, dropCarried:1, stage:1 |
| 7.6 | 5 | 5 | 0 | 2 | 0 | 0 | 2 |  |
| 7.7 | 9 | 8 | 1 | 3 | 2 | 1 | 3 | branch:1, stage:1 |
| 7.8 | 7 | 2 | 0 | 2 | 0 | 1 | 3 | branch:1, sound:1, stage:1 |
| 7.9 | 15 | 6 | 1 | 3 | 0 | 1 | 10 | branch:2, carry:2, dropCarried:2, prof:1, sound:1, stage:1 |
| 8.1 | 3 | 4 | 0 | 1 | 0 | 0 | 3 | sound:2 |
| 8.2 | 10 | 2 | 0 | 0 | 0 | 1 | 6 | branch:3, prof:1, shake:1, wait:1 |
| 8.3 | 8 | 3 | 0 | 2 | 0 | 1 | 3 | flash:1, sound:1 |
| 8.4 | 17 | 5 | 0 | 1 | 0 | 1 | 8 | branch:3, carry:1, dropCarried:1, move:1, wait:3 |
| **total** | 282 | 117 | 11 | 72 | 9 | 22 | 130 | |

Kit INVENTORY.md states 292 say, 117 cards, 11 asks across 36 scripted scenes (top level). Compare with the totals above (nested counts included).

## Dynamic inserts and callback-made steps (grep of live chapter sources)

| file | ctx.insert | ctx.say in callbacks | ctx.notice | ctx.apply(remembered) | ctx.card/ctx.show | 'remembered': true |
|---|---:|---:|---:|---:|---:|---:|
| ch1.gd | 1 | 11 | 5 | 0 | 0 | 6 |
| ch2.gd | 0 | 3 | 1 | 0 | 0 | 3 |
| ch3.gd | 0 | 7 | 1 | 0 | 0 | 4 |
| ch4.gd | 1 | 1 | 0 | 0 | 0 | 3 |
| ch5.gd | 1 | 3 | 3 | 0 | 0 | 5 |
| ch6.gd | 0 | 0 | 0 | 0 | 0 | 3 |
| ch7.gd | 2 | 15 | 14 | 0 | 0 | 9 |
| ch8.gd | 4 | 5 | 3 | 1 | 0 | 3 |
| chapters.gd | 0 | 0 | 0 | 0 | 0 | 0 |
| errand.gd | 1 | 0 | 0 | 0 | 0 | 0 |
| helpers.gd | 0 | 3 | 3 | 0 | 0 | 0 |
| raiders.gd | 0 | 0 | 0 | 0 | 0 | 0 |
