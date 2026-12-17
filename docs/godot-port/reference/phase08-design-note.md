# Phase 08 design note (shared representations; every agent of this phase followed it)

Read first: docs/godot-port/phases/08-walks-level-1.md, godot/CLAUDE.md (the porting rules, to the letter),
docs/godot-port/phases/COMMON.md ("Method"). The TS is the reference: never edit src/. Do not commit: the session
commits. Do not edit docs/godot-port/FILES.md or STATUS.md (the session does); DO list, in your final answer, the files
you wrote, the class names, any rename of a member (Node2D clashes etc.), any deviation, and the test counts.

## Locks and commands (from the repository root /home/user/supervillained-vg1-mod1)

Two agents work in the tree at once: EVERY Godot or dump command runs under the one lock:
- `flock build/godot.lock npm run godot:prepare`  (after adding or renaming a class_name: the global class cache)
- `flock build/godot.lock npm run godot:test -- <test stem>`  (one test file, e.g. test_cut_off)
- `flock build/godot.lock npm run godot:dump -- --only=<area>`  (your fixtures; then `godot:dump:check -- --only=<area>`)
Never run the whole suite or verify (the session does). Never run two Godot commands at once. Scratch files: a folder
of your own under /tmp/claude-0/s/881647889151/scratchpad/<your-label>/.

## Names (class_name, unique, never a Godot class; inner classes neither)

| TS file | Godot file | class_name | inner classes (the TS interfaces) |
|---|---|---|---|
| src/systems/combat/index.ts | godot/src/systems/combat/combat_rules.gd (replaces the stub) | CombatRules | Foe (hp, max_hp, stun, cooldown, windup, windup_time, routed, rush: CutOff.Rush = null, trick: DirtyTrick.Trick = null, toll: Toll.TollState = null) |
| src/systems/combat/cutOff.ts | godot/src/systems/combat/cut_off.gd | CutOff | Lane (from, to: Vec2), Rush, RushInput, LaneDir (x, y, length) |
| src/systems/combat/dirtyTrick.ts | godot/src/systems/combat/dirty_trick.gd | DirtyTrick | Trick, TrickInput, Pile, TrickSpot (spot, target) |
| src/systems/combat/toll.ts | godot/src/systems/combat/toll.gd | Toll | TollState (the TS interface Toll), TollInput, ViewRect, TollTarget (target, stand) |
| src/systems/story/follow.ts | godot/src/systems/story/follow.gd | Follow | Watcher, FollowWaypoint, Gate, FollowPlanOptions, Turn, AtGate (go, waited) |
| src/systems/story/forage.ts | godot/src/systems/story/forage.gd | ForageRules | (none) |
| src/systems/story/goalPointer.ts | godot/src/systems/story/goal_pointer.gd | GoalPointer | PointerSlit, PointerPlace |
| src/entities/markers/sightCone.ts | godot/src/entities/markers/sight_cone.gd | SightCones | |
| src/entities/markers/goalMarkers.ts | godot/src/entities/markers/goal_markers.gd | GoalMarkers | |
| src/entities/markers/flames.ts | godot/src/entities/markers/flames.gd | Flames | |
| src/ui/hud/offscreenArrow.ts | godot/src/ui/hud/offscreen_arrow.gd | OffscreenArrow | |
| src/story/walk/walkStep.ts | godot/src/story/walk/walk_step.gd | WalkStep (extends Step, kind "WalkStep", play "walk") | WalkState, PickupEntity |
| src/story/walk/forage.ts | godot/src/story/walk/forage.gd (replaces the stub) | Forage | ForageWalk, Raider, KitHold, LeftStage |
| src/story/walk/combat.ts (STUB until 10) | godot/src/story/walk/combat.gd | Combat | TollStores |
| src/story/band.ts | godot/src/story/band.gd | BandSteps | BandSpotDef, BandSpot |
| src/story/bandThing.ts | godot/src/story/band_thing.gd | BandThing | |
| src/ui/story/band/bandArt.ts | godot/src/ui/story/band/band_art.gd | BandArt | |
| src/ui/story/band/bandWorldArt.ts | godot/src/ui/story/band/band_world_art.gd | BandWorldArt | |
| src/content/campaign/chapters/helpers.ts | godot/src/content/campaign/chapters/helpers.gd | Helpers | FollowState, LullState, GapState, SounderState |
| src/content/campaign/chapters/ch1.ts | godot/src/content/campaign/chapters/ch1.gd | Ch1 | per sub-level scope classes |

Grep the tree before a new class_name (`grep -rn "class_name X$" godot/src`), and `ClassDB.class_exists` must be false.

## Shapes

- A TS `Point`/`Pt`/`{x, y}` is `SvProjection.Vec2` (mutable x, y floats). A TS `Box`/`Rect` is `Depth.Rect`. Never
  `Vector2` in logic. Functions returning `{x, y}` return a NEW Vec2 (the TS returns fresh objects; callers mutate).
- TS string unions (`'ready' | 'windup' | ...`, events like `'hit' | 'routed' | 'none'`) are Strings with the TS text.
- A TS interface of plain data becomes an inner class with the TS members in snake_case and the TS defaults
  (`newRush()` builds one). A TS optional member left undefined is null (or an absent key in a Dictionary).
- `readonly T[]` arrays: `Array[SvProjection.Vec2]` etc. Typed where the element type is one; untyped `Array` where
  the TS mixes.
- Script-facing option objects are Dictionaries with the TS keys in camelCase, in the TS literal's key order, as
  `Behavior` is (godot/src/entities/actor.gd's header): the WalkDef (`objective`, `action`, `goal`, `pickups`, `need`,
  `survive`, `caught`, `caughtText`, `caughtBack`, `onAction`, `onUpdate`, `onPickup`, `pace`, `thirst`, `scramble`,
  `fire`, `speed`, `noRun`, `checkpoints`, `restartHere`, `onReset`, `counter`, `pilot`, `fight`, `onPerform`,
  `onBlow`, `onKnockedDown`, `doneWhen`, `pointer`, `forage`, `kit`), a Pickup, a goal, PaceDef, PilotHint, FightDef,
  FollowOptions, LullOptions, BandSpotDef, the forage's walk record is the inner class ForageWalk. A TS function value
  is a Callable with the same parameters (declare every parameter, even unused: a Callable refuses extra arguments);
  absent: the key absent or null (read with `.get(key)` and JS truthiness: an empty Callable() is absent too).
- WalkState is a RefCounted (`time`, `collected`, `nerve`, `thirst` floats; `data` a Dictionary; `complete` bool;
  `spawn` a Callable taking a Pickup Dictionary). Scripts write `w.data["bow"] = 0.8`, `w.complete = true`.
  automation/trace.gd reads the walk's `w` by name (`inner.get("w")`, then `collected`, `time`, `nerve`, `thirst`).
- Game numbers are floats (counts the TS keeps as numbers too: `collected`, `routed`, `barks`...).

## Reference cycles (Godot never frees a cycle; JS does)

A lambda that uses `self` holds a reference to self; a bound-method Callable (`_on_x`) holds NONE. So:
- a Callable stored on an object the owner holds (Combat's `toll_stores`, `pickup_spots`, `on_knocked_down`, the
  WalkState's `spawn`) is a bound method of the owner, never a lambda over self;
- what the TS closures read of the scene (`ctx`) comes from a `weakref(ctx)` the step keeps (StoryScene's helpers do
  the same: godot/CLAUDE.md, "The story engine");
- a helper's closure state (followLeader's `wps`, `idx`...; blockGap's `last`; lullWalk's `talking`...) is a small
  RefCounted scope object captured by the lambdas (they hold it; it does not hold them).

## Numbers, random draws, order

- `Math.random()` is `SvRandom.random()` at the same place (walkStep has four: PickupEntity's `t`, the scramble, the
  fire's two; combat.ts's `land` one (phase 10); lullWalk one at build time). Count them after each file: the .gd has
  as many `SvRandom.random()` as the .ts has `Math.random()`, and as many `JsMath.round(` as `Math.round(`.
- Every `Math.*`: `JsMath.*` (hypot, sin, cos, atan2, sqrt, pow, round, sign, max/min where NaN or -0 can reach).
  `x ** 2` is `x * x`. `Math.floor` for an index: `floori`; for a double: `floorf`. JS `%`: `JsMath.rem`.
- `.sort` is `StableSort.sort(array, compare)` with the TS comparator (returning a float: negative, 0, positive).
- `Map`/`Set` are Dictionaries (insertion order). A Map keyed by an Actor: keyed by the Actor object (its instance id
  as key if a typed dict is awkward). A WeakMap keyed by the scene: the scene's metadata (`has_meta` first).
- A TS `throw`: `push_error(<the TS message>)` and a harmless return; callers that relied on it check.
- `a || b` on numbers: `a if a != 0.0 and not is_nan(a) else b`.

## Fixtures and tests

- A dump `scripts/godot/dump/<area>.dump.ts` (runs in the harness's Chromium with the real TS; see `_lib.ts`: `d`,
  `fixture`, `binary`, `inputs`, `seeded`), fixtures under `godot/tests/fixtures/<area>/`. Read
  `scripts/godot/dump/hide_spot.dump.ts` and `godot/tests/unit/test_hide_spot.gd` as a model. Keep each fixture under
  1 MB (binary over that); keep the area small: the fixtures are already over budget (53.6 MB).
- The Godot test of a TS test `tests/<x>.test.ts` is `godot/tests/unit/test_<x_snake>.gd` (`## Port of tests/<x>.test.ts`,
  `extends TestCase`): every `it()` as a `test_*` method, then the fixture checks (`check_bits` exact, `check_near` for
  transcendental results, scripted replays compared as traces: discrete exact, continuous within 1e-6).
- Maps for fixtures: the real stages (`StoryMaps`/`GameMap` from `godot/data/maps/*.json`; the TS's STORY_MAPS) and
  the TS tests' own small maps (port their builders).
- After the tests pass, mutation-check the port: apply a plausible mutation (a `<` for `<=`, a sign, a dropped
  branch, a swapped draw) inside one hold of the lock, run the test, restore the file; every mutation the tests let
  through gets a case. Report the mutations tried and caught.
