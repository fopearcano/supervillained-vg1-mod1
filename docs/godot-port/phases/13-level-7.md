# Phase 13: Level 7, Constantinople

**Goal.** The longest level: nine sub-levels (7.1 to 7.9) on the big city (96 x 72, 660 buildings) and the siege: the
tug, the charge with Pierre on the war horses, the flying bridge, the plunder and the sack race, the ending's choice at
7.8. And the city fast enough on a phone.

**Needs:** 12. **Size:** about 1,800 TS lines, plus speed work and nine sub-levels to prove.

## Inputs

- TS files below and their tests; `ch7.ts` with `docs/STORY.md` (level 7) and `docs/CITY.md`; `DECISIONS.md` entries "The
  city laid out as a city", "The big Constantinople", "The siege of Constantinople, played", "The human cast at 120 px,
  the blind Doge and the plunder of 1204"; `tests/cityPlan.test.ts`, `clearNear.test.ts` (city cases),
  `wanderActor.test.ts`; `docs/baselines/story-7.1.png`, `story-7.5.png`, `story-7.5-fog.png`; the playtest baselines'
  level 7 rows (7.9 is the longest sub-level: 172 s of walk).

## The TS files of this phase (4 files, 1,786 lines)

Each row of `FILES.md` with phase 13: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/campaign/chapters/ch7.ts` | 1099 | `godot/src/content/campaign/chapters/ch7.gd` | PORT |  |
| `src/story/walk/sackRace.ts` | 354 | `godot/src/story/walk/sack_race.gd` | PORT | class_name SackRace |
| `src/systems/story/charge.ts` | 85 | `godot/src/systems/story/charge.gd` | PORT |  |
| `src/systems/story/sackRace.ts` | 248 | `godot/src/systems/story/sack_race.gd` | PORT | class_name SackRaceRules |

## Steps

**A. Rules.** `systems/story/{sackRace,charge}.ts`. Fixtures: `lineCheck`, `outOfStep`, `nerveStep`, `callSpeed`,
`herdPull`, `drawRein` tables; sack race traces over 7.9's paths (`choosePath`, blows, carry, `pilotAim`).

**B. The sack race in the walk.** `story/walk/sackRace.ts` through the walk's hooks (`onPerform`, `onBlow`,
`onKnockedDown`, `doneWhen`, `pointer`), with its pilot hint.

**C. Level 7.** `ch7.gd` (19 shared `let`s in scope objects; `CITY_SPOTS` from `plans/city.json`); skeleton, text and literals equal;
`tests/cityPlan.test.ts` over the Godot data; the city cases of `clearNear`.

**D. Speed.** Profile 7.1, 7.4, 7.5, 7.8 and 7.9 on the city, headless (ms per step) and under Xvfb (ms per frame): the
wanderers, `circleBlocked`, the painter's sort of hundreds of columns, the map renderer, the autopilot's paths. Make the slow
parts faster without changing a decision or a pixel (cache, packed arrays, fewer node moves, culling first); the traces
must stay equal. Send the owner an APK early in this step if a frame was slow before, and ask how it feels on the phone.

**E. Prove.** Smoke 7.1 to 7.9; traces for each; the playtest to 7.9 compared for levels 1 to 7 (7.9's length, within
1 s, is the check that the sack race ports right).

**F. Screens and end.** `story-7.1`, `story-7.5`, `story-7.5-fog`, the city in both banks, sideways; APK (version code 130,
`port-13`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/charge.test.ts` | 86 | `godot/tests/unit/test_charge.gd` |  |
| `tests/cityPlan.test.ts` | 152 | `godot/tests/unit/test_city_plan.gd` | data part in 04; scenes in 13 |
| `tests/sackRace.test.ts` | 182 | `godot/tests/unit/test_sack_race.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass, skeleton, text and literals of 7.1 to 7.9 equal |
| `npm run godot:smoke -- 7.1 7.2 7.3 7.4 7.5 7.6 7.7 7.8 7.9` | exit 0 |
| `npm run godot:trace -- --story=<id>` for 7.1 to 7.9 | to the end: no difference, or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step (any other difference is a port bug, fixed in this phase) |
| `npm run godot:playtest -- --to=7.9` + compare (both baselines, `--only=1.1-7.9`, with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3, if any) | equal or explained; level 7 at 150 s or more |
| speed numbers before and after, in `STATUS.md` | a city frame under 8 ms in the container, or the reason and the owner's word on the phone |
| screens + `godot:compare`; `npm run godot:apk` | looked at; verifies |

## Send the owner

- The APK (attach) and the city sheets (render).
- What to try: level 7 from 7.1 to 7.9: the tug, the charge, the flying bridge, the plunder, the sack race, the choice at
  7.8. Walk through the busiest streets: does it stay smooth? Name any place where it stutters.
- The next prompt: phase 14.
