# Phase 04: World

**Goal.** The isometric stage and Zampanò walking on it: the map with its collision and pollution field, the ground
beyond the edges, buildings bigger than a tile, the camera, the chunked map renderer, the curved world, `World` with its
layers and painter's sort, the entity base, the steed, Zampanò's movement and needs, the touch controls. Every story
and errand stage and the Green Zone can be walked in a debug APK.

**Needs:** 03. **Size:** about 3,100 TS lines ported and 900 lines of tests, plus the map data loaders.

## Inputs

- TS files below and their tests; `DECISIONS.md` entries "The story maps enlarged, and the ground beyond them", "The
  curved world, a trial (OPTIONS > WORLD)", "The big Constantinople", "Level 3 on the real Venice", "The story camera
  past a stage's top", "Gameplay pass 1" and "round 2" (movement feel), "Owner's requests: ... RUN by the stick, the
  resting joystick"; `docs/CITY.md`, `docs/VENICE.md` (what the maps are); `godot/data/maps/`, `plans/`, `levels/`.
- BLUEPRINT.md, rule 2, lock 3 ("Update order": `World.endStep` and the entity order) and section 5 (entity model).

## The TS files of this phase (31 files, 6,371 lines)

Each row of `FILES.md` with phase 04: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/levels/index.ts` | 9 | `godot/src/content/levels/levels.gd` | PORT |  |
| `src/content/levels/level1.ts` | 248 | `godot/data/levels/level1.json` | DATA+PORT | rows exported (the generator stays a TS check); def loaded by godot/src/content/levels/levels.gd |
| `src/content/maps/cityPlan.ts` | 697 | `godot/data/plans/city.json, venice.json` | DATA | buildings, places, spots; loader in story_maps.gd |
| `src/content/maps/errands/index.ts` | 18 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/errands/level2.ts` | 125 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/errands/level3.ts` | 72 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/errands/level4.ts` | 131 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/errands/level5.ts` | 135 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/errands/level6.ts` | 135 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/errands/level7.ts` | 76 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/errands/level8.ts` | 138 | `godot/data/maps/<key>.json` | DATA | errand stages, same format as the story maps |
| `src/content/maps/mapRows.ts` | 82 | `godot/data/maps/` | DATA | applied by the exporter; the runtime needs only final rows |
| `src/content/maps/storyMaps.ts` | 1027 | `godot/data/maps/<key>.json + godot/data/themes.json` | DATA | final rows (after structureStoryRows), exported in phase 03; loader story_maps.gd |
| `src/content/maps/venicePlan.ts` | 399 | `godot/data/plans/city.json, venice.json` | DATA | buildings, places, spots; loader in story_maps.gd |
| `src/core/render/filters/curveFilter.ts` | 103 | `godot/shaders/curve.gdshader` | SHADER | + godot/src/core/render/filters/curve_filter.gd (ground SubViewport) |
| `src/core/stage/camera.ts` | 155 | `godot/src/core/stage/camera.gd` | PORT |  |
| `src/core/stage/mapRenderer.ts` | 378 | `godot/src/core/stage/map_renderer.gd` | PORT |  |
| `src/core/stage/world.ts` | 431 | `godot/src/core/stage/world.gd` | PORT |  |
| `src/core/stage/worldCurve.ts` | 86 | `godot/src/core/stage/world_curve.gd` | PORT |  |
| `src/entities/building.ts` | 69 | `godot/src/entities/building.gd` | PORT | steed art baked in phase 03 |
| `src/entities/entity.ts` | 116 | `godot/src/entities/entity.gd` | PORT | steed art baked in phase 03 |
| `src/entities/prop.ts` | 26 | `godot/src/entities/prop.gd` | PORT | steed art baked in phase 03 |
| `src/entities/steed.ts` | 81 | `godot/src/entities/steed.gd` | PORT | steed art baked in phase 03 |
| `src/entities/zampano.ts` | 396 | `godot/src/entities/zampano.gd` | PORT | steed art baked in phase 03 |
| `src/systems/player/needs.ts` | 205 | `godot/src/systems/player/needs.gd` | PORT |  |
| `src/systems/player/stride.ts` | 51 | `godot/src/systems/player/stride.gd` | PORT |  |
| `src/systems/world/apron.ts` | 126 | `godot/src/systems/world/apron.gd` | PORT |  |
| `src/ui/touch/gestureHints.ts` | 174 | `godot/src/ui/touch/gesture_hints.gd` | PORT |  |
| `src/ui/touch/touchButtons.ts` | 269 | `godot/src/ui/touch/touch_buttons.gd` | PORT |  |
| `src/ui/touch/touchControls.ts` | 299 | `godot/src/ui/touch/touch_controls.gd` | PORT |  |
| `src/ui/touch/touchLayout.ts` | 114 | `godot/src/ui/touch/touch_layout.gd` | PORT |  |

## Outputs (new, no TS twin)

| Path | What |
|---|---|
| `godot/shaders/curve.gdshader` | the curved world's ground (`curveFilter.ts`): per pixel, the near root of the dome, sampled at the texel centre, transparent above the horizon |
| `godot/src/core/render/filters/curve_filter.gd` | the ground layer drawn into its own `SubViewport` of `view.w x (view.h + reach)` following the camera, shown through the curve shader; upright things stay in the main viewport, moved by `dropAt` |
| `godot/src/content/maps/story_maps.gd` | `STORY_MAPS`, `THEMES`, `APRON_BY_THEME`, the plans, loaded once from `godot/data/` |
| `godot/src/automation/debug_menu.gd` | adds STAGES: any of the 33 stages or the Green Zone, then walk it (no rules, no foes): `--runner=walk --stage=<key>` for automation |
| `godot/src/automation/smoke.gd` | group `stages`: builds every stage in both banks and in each WORLD look, walks Zampanò 600 steps on a fixed input, fails on errors or missing textures |

## Steps

**A. The map.** `map.ts` (ported in phase 03 because `terrainArt` takes a `GameMap`; its tests and fixtures now, and
its row set to `done`: `GameMap` on packed arrays; `circleBlocked`, `lineClear`, `moveCircle`, `slideCircle`, the
dirt field as `PackedFloat32Array`, `fresh` deleted over a copy of its keys, BFS `exitDistance` with the TS neighbour
order), `apron.ts`. Fixtures: 10,000 seeded random calls of each collision function on LEVEL_1, `city` and `venice`
(inputs and outputs as `d:` bits, compared exactly: `hypot` is ported exactly and IEEE rounds `sqrt` correctly), every
map's `exitDistance`, a `stampDirt`/`clean` sequence (dirt bits, `cleanCount`),
`apronGround`/`apronDecor` over a 12-tile ring round three maps. (The building catalogue, its pieces and its map
checks came in phase 03.)

**B. Entities and Zampanò.** `entity.ts` (the `id` counter, resettable for tests; `step`, `save_prev`, `sync(alpha)`
placing at `JsMath.round` of the interpolated screen point), `prop`, `building` (columns as `Sprite2D` regions, faded
together), `steed` (baked frames; its tables from `manifest.json`), `zampano.ts` with its movement exactly (`exp` smoothing through `JsMath.exp`, terrain
factors, run and energy, knockback, facing with the joystick's hysteresis) split from its drawing as the TS does.
Fixture: a scripted 30-second walk on LEVEL_1 (intents per step, run on and off, against trees and water) dumped from
the TS with the PIXI mocks: per step `gx`, `gy`, `vx`, `vy`, facing, anim, energy, compared as a scripted replay (README,
section 6): facing and anim exactly, positions, speeds and energy within 1e-6; a facing that flips on the joystick's
hysteresis edge right after values within tolerance is listed in the test with its step. `needs.ts`, `stride.ts` with
their tables.

**C. Camera, renderer, curve, World.** `camera.ts` (shake through `SvRandom`, the rounding relative to the followed
character), `mapRenderer.ts` (chunks of 8 x 8 tiles as nodes drawing their tiles in `_draw()` with the TS order, the
apron by `cover(view)`, water and grass ticks on the render clock, pollution tint), `worldCurve.ts` + the curve shader,
`world.ts` (layers: backdrop, ground, stand, objects sorted by `compareDepth` every render and applied in draw order,
fx; culling; occlusion fade; `hidesSpot`, `teleport`, `replaceBuilding`). Fixtures: camera traces (target, look, dt in;
x, y, clamped, origin out), per map the frame name and draw order of every tile and apron tile, `curveFor`/`dropAt` for
views and anchors.

**D. Touch controls.** `touchLayout`, `touchControls` (the floating joystick zone, the buttons in hit order, the action
button's modes, the switcher, the left-hand mirror), `touchButtons`, `gestureHints`; `tests/touchControls.test.ts`.

**E. Levels and stages.** `godot/data/levels/level1.json` loaded by `levels.gd`; `story_maps.gd`; STAGES in the debug
menu; the walk runner.

**F. Speed.** Headless and under Xvfb, measure milliseconds per step and per frame on the Green Zone, `venice` and
`city` (96 x 72, 660 buildings) while walking; write them in `STATUS.md`. If a frame passes 8 ms in the container, find
why and speed it up without changing what is drawn or decided (cache chunk draws, typed packed arrays, fewer node moves
in the sort); note what was done.

**G. Screens and end.** Scenarios `stage-greenzone`, `stage-venice`, `stage-city`, `stage-stmarks`, `stage-lido` in
both banks, `gz-walk-curved`, the same sideways; side by side with the TS (`scripts/capture_environment_screens.mjs`
output, `docs/screens/environments/`, `docs/baselines/gz-walk-curved.png`); APK (version code 40, `port-04`).

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/apron.test.ts` | 143 | `godot/tests/unit/test_apron.gd` |  |
| `tests/map.test.ts` | 139 | `godot/tests/unit/test_map.gd` |  |
| `tests/stride.test.ts` | 50 | `godot/tests/unit/test_stride.gd` |  |
| `tests/terrainArt.test.ts` | 140 | `godot/tests/unit/test_terrain_art.gd` | in 04: it needs LEVEL_1, STORY_MAPS and GameMap's tests |
| `tests/topology.test.ts` | 88 | `godot/tests/unit/test_topology.gd` |  |
| `tests/touchControls.test.ts` | 337 | `godot/tests/unit/test_touch_controls.gd` | briefing cases in 06 |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass: collision traces, BFS distances, dirt, apron, Zampanò's 30 s walk, needs, stride, camera, renderer order, curve, touch layout and controls (exact, or with `check_near` where a value went through transcendental maths; the 30 s walk and the camera traces as scripted replays: README, section 6), terrain frame choices for every map tile (`test_terrain_art`) |
| `--runner=smoke --group=stages` | exit 0 for every stage, both banks, flat, curved and globe |
| `npm run godot:screens -- stage-greenzone stage-venice stage-city stage-stmarks stage-lido gz-walk-curved` (+ sideways) and `godot:compare` | sheets looked at: tiles, floor designs, props, buildings and their labels, the apron where the TS has them |
| speed numbers | in `STATUS.md`; a frame of the city under 8 ms in the container, or the reason |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach) and the stage sheets (render).
- What to try: DEBUG > STAGES, pick the Green Zone, then Venice (its delivered drawings), Constantinople, a few errands;
  walk with the floating joystick (put the thumb anywhere on the left; push it all the way to run); walk behind
  houses and trees (they fade); OPTIONS > WORLD (curved, globe) and OPTIONS > ART; turn the phone with LANDSCAPE on. Say
  whether the walk feels like the current game and whether anything stutters (which stage).
- The next prompt: phase 05.
