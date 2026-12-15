# Phase 08: Walks and level 1

**Goal.** The dream walk step with everything it does short of fighting (goals, pickups, quotas, sight cones and being
caught, pace and nerve, thirst and mirages, scrambled controls, spreading fire, checkpoints, the goal pointer, the hooks),
the treats in story walks (forage, digestion, the hide spot, raiders, the kit piece), following a leader past guards,
the One-Dog Band's things in the scenes, the chapter helpers, the fight rules the walk already uses (`systems/combat`:
the arcs, Jack's cut-off lanes, Watson's tricks, Bagnaskiz's toll; their scene side comes in phase 10), and the first
level: 1.1 to 1.5 play in Godot and match the TS step by step.

**Needs:** 07. **Size:** about 4,200 TS lines and 2,600 lines of tests, plus level 1's traces. **Two sessions expected**:
checkpoint after step B (commit, push, `STATUS.md` "in progress (step B done)").

## Inputs

- TS files below and their tests; `src/content/campaign/chapters/ch1.ts` side by side with `docs/STORY.md` ("Level 1");
  `DECISIONS.md` entries "Treats everywhere, the bullies at the treats and the knight's kit", "3.4's follow softened"
  (checkpoints, gates), "The Professor, Alex Bearder, and the purple dog bed"; `docs/SCRIPT-CONTRACT.md` section 7
  (`WalkStep` members scripts read); `DECISIONS.md` "Jack cuts across", "Watson's dirty trick", "Bagnaskiz's toll" (the fight rules); `scripts/playtest.mjs`, `scripts/story-smoke.mjs` (what they check per sub-level);
  `docs/baselines/playtest-first.md` (level 1's rows), `story-1.1-walking.png`, `story-1.1-visor.png`.

## The TS files of this phase (19 files, 4,840 lines)

Each row of `FILES.md` with phase 08: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/campaign/chapters/ch1.ts` | 553 | `godot/src/content/campaign/chapters/ch1.gd` | PORT |  |
| `src/content/campaign/chapters/helpers.ts` | 467 | `godot/src/content/campaign/chapters/helpers.gd` | PORT |  |
| `src/entities/markers/flames.ts` | 53 | `godot/src/entities/markers/flames.gd` | PORT |  |
| `src/entities/markers/goalMarkers.ts` | 45 | `godot/src/entities/markers/goal_markers.gd` | PORT |  |
| `src/entities/markers/sightCone.ts` | 36 | `godot/src/entities/markers/sight_cone.gd` | PORT |  |
| `src/story/band.ts` | 201 | `godot/src/story/band.gd` | PORT | level 1 discovers and plays the first instruments; class_name BandSteps |
| `src/story/bandThing.ts` | 100 | `godot/src/story/band_thing.gd` | PORT | level 1 discovers and plays the first instruments |
| `src/story/walk/forage.ts` | 570 | `godot/src/story/walk/forage.gd` | PORT | class_name Forage |
| `src/story/walk/walkStep.ts` | 949 | `godot/src/story/walk/walk_step.gd` | PORT | Combat is a stub (its null-fight path) until 10 |
| `src/systems/combat/cutOff.ts` | 270 | `godot/src/systems/combat/cut_off.gd` | PORT | in 08: the walk and forage use cutOff and toll |
| `src/systems/combat/dirtyTrick.ts` | 172 | `godot/src/systems/combat/dirty_trick.gd` | PORT | in 08: the walk and forage use cutOff and toll |
| `src/systems/combat/index.ts` | 127 | `godot/src/systems/combat/combat_rules.gd` | PORT | class_name CombatRules (inner class Foe); in 08: the walk, forage and the walk pilot use the fight rules; a stub holding Foe alone from 05 (actor.foe) |
| `src/systems/combat/toll.ts` | 173 | `godot/src/systems/combat/toll.gd` | PORT | in 08: the walk and forage use cutOff and toll |
| `src/systems/story/follow.ts` | 242 | `godot/src/systems/story/follow.gd` | PORT |  |
| `src/systems/story/forage.ts` | 100 | `godot/src/systems/story/forage.gd` | PORT | class_name ForageRules |
| `src/systems/story/goalPointer.ts` | 100 | `godot/src/systems/story/goal_pointer.gd` | PORT |  |
| `src/ui/hud/offscreenArrow.ts` | 82 | `godot/src/ui/hud/offscreen_arrow.gd` | PORT | the walk's goal pointer (goalPointer); the Green Zone does not use it |
| `src/ui/story/band/bandArt.ts` | 333 | `godot/src/ui/story/band/band_art.gd` | BAKE+PORT | drawings baked in phase 03; the delivered-strip choice ported (level 1 finds the first instruments) |
| `src/ui/story/band/bandWorldArt.ts` | 267 | `godot/src/ui/story/band/band_world_art.gd` | BAKE+PORT | drawings baked in phase 03; the delivered-strip choice ported (level 1 finds the first instruments) |

## Steps

**A. Walk and fight rules.** `systems/combat/*` (`index.ts` as `combat_rules.gd`, `class_name CombatRules`, replacing the
phase 05 stub; `cutOff`, `dirtyTrick`, `toll`; their sorts through `StableSort`, their trigonometry through `JsMath`;
fixtures: `stepFoe` traces, arcs, lanes on test maps, trick spots and toll targets with ties, rush traces; port
`tests/combat`, `cutOff`, `dirtyTrick` and `toll`), then `systems/story/follow.ts`, `forage.ts` (FNV `forageSeed` with
`JsMath.imul`, `kitHideout` with `StableSort`), `goalPointer.ts`. Fixtures: `planFollow` of the real 3.4 path and of every `followLeader` in the chapters;
`treatCount`, `reachableTiles`, `kitHideout`, `raiderTarget` for every stage a walk runs on; goal pointer placements
over its input grid.

**B. The walk.** `story/walk/walkStep.ts` (kind `WalkStep`; its four `Math.random` sites through `SvRandom` in place;
pickups iterated backwards; the fire's tiles in insertion order; `reacts` keyed by the actor's instance id; every hook;
`Combat` is a stub until phase 10, `FILES.md`, "Stubs": exactly what the TS `Combat` does with a null `def`, read from
its `if (!this.def)` paths, since level 1 has no fight), `story/walk/forage.ts` (one per scene and stage, replacing the
phase 07 stub), `ui/hud/offscreenArrow.ts` (the goal pointer), the markers (`sightCone`, `goalMarkers`, `flames`). Fixtures:
`lineOfSight`/`canSee` over sampled points on every map with a guard; scripted walk traces (inputs per step, a fixed
seed) on two stages.

**C. The band in the scenes.** `story/band.ts` and `bandThing.ts` (a thing played by a deliberate press beside it,
never a pickup; `bandSpot`, `bandWalk` as Step classes), and the choice between the delivered strip and the baked
drawing in `ui/story/band/bandArt.ts` and `bandWorldArt.ts` (the drawings themselves were baked in phase 03). Level 1
discovers and plays the first instruments; the Book's band page and the funk loop come in phase 10.

**D. Helpers and level 1.** `content/campaign/chapters/helpers.ts` (`followLeader`, `lullWalk` and their state as Step
classes; `clearNear`, `inSightNear`, `walkableNear`, `placeObject`, `sounder`, `blockGap`), then `ch1.ts` as `ch1.gd`:
metadata and `static func script_1_1() -> Array[Step]` ... `script_1_5()`, text inline and verbatim, every `let` shared by
closures moved into a scope object (`godot/CLAUDE.md` rule 7). The chapters registry lists level 1. Level 1's 1.0 is the
Green Zone walk (`SubLevelDef.greenZone`): the flow plays it in phase 09; PLAY SCENE 1.0 starts the walk.

**E. Prove level 1.** The skeleton, text and literals tests for 1.1 to 1.5 (from phase 07's fixtures): equal. The smoke:
`--runner=smoke --story=1.1` ... `1.5`. The traces: `npm run godot:trace -- --story=1.1` (and each of 1.2 to 1.5) to the
end of the sub-level under the autopilot (`--auto`, skill 0.7, choices first, seed 1): no difference (discrete fields
exact, continuous ones within 1e-6), or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a
boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step (that sub-level is then held to
tier 3). Any other difference is a port bug, fixed in this phase.

**F. Screens and end.** `story-1.1-walking`, `story-1.1-visor` next to the baselines; APK (version code 80, `port-08`);
`COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/blockGap.test.ts` | 45 | `godot/tests/unit/test_block_gap.gd` |  |
| `tests/clearNear.test.ts` | 162 | `godot/tests/unit/test_clear_near.gd` | helpers in 08; the city cases in 13 |
| `tests/combat.test.ts` | 161 | `godot/tests/unit/test_combat.gd` | with the fight rules in 08 |
| `tests/cutOff.test.ts` | 290 | `godot/tests/unit/test_cut_off.gd` | with the fight rules in 08 |
| `tests/dirtyTrick.test.ts` | 431 | `godot/tests/unit/test_dirty_trick.gd` | with the fight rules in 08 |
| `tests/exitLandmarkContent.test.ts` | 60 | `godot/tests/unit/test_exit_landmark_content.gd` |  |
| `tests/follow.test.ts` | 318 | `godot/tests/unit/test_follow.gd` |  |
| `tests/forage.test.ts` | 388 | `godot/tests/unit/test_forage.gd` | story forage, the walk and the cut-off cases in 08; its errand cases in 10 |
| `tests/goalPointer.test.ts` | 263 | `godot/tests/unit/test_goal_pointer.gd` |  |
| `tests/ivyGate.test.ts` | 60 | `godot/tests/unit/test_ivy_gate.gd` |  |
| `tests/toll.test.ts` | 435 | `godot/tests/unit/test_toll.gd` | with the fight rules in 08 |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass, the skeleton, text and literals of 1.1 to 1.5 equal to the TS |
| `npm run godot:smoke -- 1.1 1.2 1.3 1.4 1.5` | every sub-level finished by the autopilot, no errors, no missing textures |
| `npm run godot:trace -- --story=1.1` (and 1.2 to 1.5) | to the end: no difference, or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step |
| `npm run godot:screens -- story-1.1-walking story-1.1-visor` + `godot:compare` | looked at |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach) and the sheets (render).
- What to try: DEBUG > PLAY SCENE > 1.1 to 1.5, one after the other: the bucket, the lessons, the bowl, Santina's ball and
  the two bullies, the dog bed. Read the text, make the choices, walk the walks. The scenes do not chain yet (next phase).
- The next prompt: phase 09.
