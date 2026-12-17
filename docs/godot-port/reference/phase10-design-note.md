# Phase 10 design note (shared representations; every agent of this phase follows it)

Read first: docs/godot-port/phases/10-fights-band-levels-2-3.md, godot/CLAUDE.md (the porting rules, to the letter:
every `Math.round` is `JsMath.round`, every `Math.*` is `JsMath.*`, `Math.floor` for an index `floori` else `floorf`,
`%` on floats `JsMath.rem`, every `.sort` `StableSort.sort`, every `Math.random()` `SvRandom.random()` at the same place,
number text as the TS writes it, no `Vector2` in logic, typed everything, `## Port of src/<path>.ts` on top),
docs/godot-port/phases/COMMON.md ("Method"), and the notes of the phases this one builds on:
`reference/phase08-design-note.md` (the walk, the fight rules, FightDef and the reference-cycle rules) and
`reference/phase09-design-note.md` (screens, the band page stub). The TS is the reference: never edit src/. Do not
commit: the session commits. Do not edit docs/godot-port/FILES.md, STATUS.md or godot/CLAUDE.md (the session does); DO
list, in your final answer, the files you wrote, the class names, any rename of a member (Node2D clashes etc.), any
deviation, the fixture areas and sizes, the test counts, and the mutations you tried and that the tests caught.

## Locks and commands (from the repository root /home/user/supervillained-vg1-mod1)

Several agents and the session work in the tree at once: EVERY Godot or dump command runs under the one lock:
- `flock build/godot.lock npm run godot:prepare`  (after adding or renaming a class_name: the global class cache)
- `flock build/godot.lock npm run godot:test -- <test stem>`  (one test file, e.g. test_funk_loop)
- `flock build/godot.lock npm run godot:dump -- --only=<area>`  (your fixtures; then `godot:dump:check -- --only=<area>`)
- `flock build/godot.lock npm run godot:smoke -- <ids or groups>`  (only when your brief says so)
Never run the whole suite, verify, the trace or the playtest (the session does). Never run two Godot commands at once.
Scratch files: a folder of your own under /tmp/claude-0/s/781206470128/scratchpad/<your-label>/. A mutation check (rule
of godot/CLAUDE.md, "Fixtures that bite"): one plausible mutation applied, the test run and the file restored INSIDE
ONE hold of the lock (`flock build/godot.lock bash -c '...'`), never leaving a mutant behind. Keep each new fixture file
under 1 MB (binary over that, `binary()` of `_lib.ts`) and each area small: the fixtures are over budget (64 MB).

## Names (class_name unique, never a Godot class; `grep -rn "class_name X$" godot/src` first)

| TS file | Godot file | class_name | inner classes / notes |
|---|---|---|---|
| src/entities/markers/combatMarkers.ts | godot/src/entities/markers/combat_markers.gd | CombatMarkers (RefCounted: `marks`, `rings`, `attach(decal_layer, fx_layer)`, `destroy()`) | `CombatMarkers.FoeRings` and `CombatMarkers.FightMarks` (Node2D, each owning its graphics; PIXI's `ellipse` is `RingLayer.EllipseGraphics`'s, as the rings and magnet rings use); methods `clear`, `draw_windup`, `draw_stun`, `draw_lane`, `draw_trick`, `draw_toll`, `draw_pile`, `draw_sword_arc`, `draw_bark_ring`, `draw_shield`, `draw_pips`, `destroy` |
| src/story/walk/combat.ts | godot/src/story/walk/combat.gd (replaces the phase 08 stub) | Combat (RefCounted) | keep every public name the stub has (walk_step.gd and its pilot use them: `foes`, `health`, `max_health`, `routed`, `guarding`, `tolls_taken`, `toll_stores` (`Combat.TollStores`), `pickup_spots` (Callable), `on_knocked_down` (Callable), `active`, `forgives_knockdown`, `need`, `won`, `start`, `reset`, `nearest_standing`, `bark`, `strike`, `raise_shield`, `update`, `pile_spots`, `stop`); privates `_`-prefixed (`_level`, `_markers`, `_snapshots`, `_strike_cd`... `_trick_voice`, `_trick_line`, `_last_at`, `_cut_off_line`, `_has_tricks`, `_has_tolls`, `_piles`, `_told`); inner `Snapshot`, `Pile` (the TS's `Pile & { e }`: at, inside, e), `TrickLine` (actor, text, color), `Coming` (actor, due) |
| src/content/campaign/chapters/errand.ts | godot/src/content/campaign/chapters/errand.gd | Errand | statics `errand(def: Dictionary) -> Step`, `errand_pickups(ctx, def: Dictionary) -> Array` (Pickup Dictionaries), `_free_tiles(ctx, area: Dictionary) -> Array[SvProjection.Vec2]`; consts `CUT_OFF_LINES: Array[String]`, `TRICK_LINES`, `TOLL_LINES` (Dictionaries in the TS key order) |
| src/content/campaign/chapters/raiders.ts | godot/src/content/campaign/chapters/raiders.gd | Raiders | static vars `JACK_AT_THE_TREATS`, `WATSON_AT_THE_TREATS`, `EMPEROR_AT_THE_TREATS` (CampaignTypes.RaiderDef) |
| src/content/campaign/chapters/ch2.ts | godot/src/content/campaign/chapters/ch2.gd | Ch2 | `CH2` (ChapterDef), `ALMS_ERRAND` (ErrandDef Dictionary); ch1.gd is the model |
| src/content/campaign/chapters/ch3.ts | godot/src/content/campaign/chapters/ch3.gd | Ch3 | `CH3`, `FARES_ERRAND`; the places of venicePlan.ts read from `StoryMaps.VENICE_PLAN` (godot/data/plans/venice.json; JsData decodes `d:` bits) as SvProjection.Vec2 |
| src/systems/story/funkLoop.ts | godot/src/systems/story/funk_loop.gd | FunkLoop | `LOOP_PARTS: Array[String]`, `FUNK_PATTERN: Array[FunkLoop.LoopNote]` (static var), `STEPS_PER_BEAT`; inner `LoopNote` (part: String, step: int, rate: Variant, volume: Variant: null is the TS's absent) and `DueNote` (extends LoopNote: time: float, index: int); `_init(step_seconds, steps, pattern = null -> FUNK_PATTERN)`, static `from_bpm`, property `length`, `due`, `toggle`, `is_on`, `is_asked`, `beat_at` |
| src/ui/story/band/focus.ts | godot/src/ui/story/band/focus.gd | BandFocus (the module name `Focus` is too generic for a global; check `ClassDB.class_exists`) | static `next_focus(rects: Array, from: int, dir: String) -> int`; a rect is any object with `x`, `y`, `w`, `h` read through a small inner class `BandFocus.FocusRect` (x, y, w, h floats): the page builds one per focusable from its `pos_x`, `pos_y`, `w`, `h` |
| src/ui/story/band/loopPlayer.ts | godot/src/ui/story/band/loop_player.gd | LoopPlayer (RefCounted) | static var `current`; `playing`, `beat` (inner `Beat`: n, phase) properties; `start`, `stop`, `toggle`, `is_on`, `is_asked`, `update(dt) -> Array` of DueNotes |
| src/ui/story/band/bandPad.ts | godot/src/ui/story/band/band_pad.gd | BandPad (Node2D) | `PAPER` moves here from band_page.gd (`BandPad.PAPER`; band_page.gd and book_scene.gd follow); `kind`, `unlocked`, `w`, `h`, `focused`, `loop` (null or `BandPad.PadLoop`: on, asked), `pulse`; `layout`, `contains`, `hit`, `update`; the TS's private `draw` is `paint` (CanvasItem's `draw` signal); `position.set` is `place(x, y)` keeping `pos_x`, `pos_y` (as PaperButton does) |
| src/ui/story/band/bandPage.ts | godot/src/ui/story/band/band_page.gd (replaces the phase 09 stub) | BandPage (Node2D) | keep `BandPage.PaperButton` exactly as the stub has it (book_scene.gd uses it: `paint`, `place`, `pos_x`, `pos_y`, `contains`, `set_word`); `_init(game, band: Dictionary)`, `layout(w, h, wide)`, `update(dt, input) -> Variant` ("prev" / "close" / null), `stop()`; `prevButton`, `closeButton` stay `prev_button`, `close_button`; the TS's `sentence` is `_sentence` |

The TS shapes that stay Dictionaries with the TS's camelCase keys, in the TS literal's key order (the literals check
reads ch2.gd and ch3.gd's string literals in order): FightDef (`foes`, `rout`, `health`, `hp`, `speed`, `radius`,
`leash`, `routLines`, `swordCost`, `swordCostText`, `knockedText`, `parry`, `cutOff`, `cutOffLines`, `trick`,
`trickLines`, `toll`, `tollLines`, `keepRouted`), TrickLines (`go`, `drop`, `stopped`, `foiled`, `yuck`), TollLines
(`go`, `take`, `again`, `stopped`, `foiled`, `routed`), ErrandDef (`objective`, `counter`, `things`, `need`, `seed`,
`area`, `foes`, `fight`, `kit`, `walk`), ErrandThing (`sprite`, `label`, `count`, `area`, `at`, `effects`, `kind`,
`detail`), ErrandFoe (`who`, `at`, `cutOff`, `trick`, `toll`), Rect `{x, y, w, h}` (a Dictionary: it is script data),
an Effects Dictionary (phase 07: every number a float, `5.0`). A grid point the TS writes `{ x: 10.5, y: 20.5 }` is
`SvProjection.Vec2.new(10.5, 20.5)`; a marker a String. An absent key is the TS's undefined: read with `.get(key)` and JS
truthiness (`WalkStep._truthy`). A Pickup is phase 08's Dictionary (`at`, `kind`, `label`, `sprite`, `bob`, `effects`,
`detail`, `text`), in the order errandPickups builds it (`kind`, `label`, `sprite`, `bob`, then `effects`, `detail`
when given, then `at`).

## Combat (step B)

- Port combat.ts whole into the stub's file, keeping its names. FightDef keys are read with `.get` and the TS defaults
  (`d.hp ?? COMBAT.FOE.HP`). Throws (`fight: X cannot both...`) are `push_error` with the TS message and a return.
- The TS's `Set<string>` `told` is a Dictionary; `Map<Actor, Point>` `lastAt` a Dictionary keyed by the Actor;
  `foes.map((x) => x.foe)` an Array the rule functions take as phase 08 ported them (`DirtyTrick.others_busy`).
- Callables stored on what the walk holds are the walk's bound methods (already: `toll_stores`, `pickup_spots`,
  `on_knocked_down`); Combat stores no lambda over itself. The knockdown's `call(() => this.onKnockedDown?.())` is a
  ControlSteps step whose Callable is a bound method of Combat (`_knocked_down_call(_ctx)`); Combat holds no cycle
  through the scene (it is held by the WalkStep; the steps are held by the scene's runner).
- `animationDuration(clip)` is `AnimationTiming.animation_duration(def)`; `CHARACTERS[key].anims.poop` is
  `Manifest.CHARACTERS[key].anims.get("poop")` (check the Godot shape); `a.animator.speed` the animator's speed member.
- The one `Math.random()` (the rout line) stays where the TS draws it. `PropEntity('poop', 0, x, y, null, false)` with
  `depth_bias = -0.3`. `ctx.particles.burst(x, y, {...})` takes the TS's option keys.
- Drawing: `draw(dt, ctx)` is `_draw_marks(dt, ctx)` (CanvasItem owns `_draw`; Combat is no Node, but keep the stub's
  name). `world.curve` and `dropAt` as phase 04 ported them (`CurvedGround.drop_at`).
- Fixtures: a dump `scripts/godot/dump/fight.dump.ts` (area `fight`) that plays scripted fights in the booted TS game on
  real stages (model: `walk_step.dump.ts` and `test_walk_step.gd`, which build a StoryScene, a WalkStep and feed inputs
  step by step), one run per style at least: a bark-only fight not knighted in chapter 2 (the NO SWORD notice, 2.3's
  first fight's def), a knight's sword-and-shield fight with `parry` (blocks, parries, a knockdown and its reset, the
  rout lines' draw), a cut-off (Jack: the lane, a run broken on the shield, a miss and the winded, a run down), a dirty
  trick (Watson's clip: the squat, the pile, a yuck, stopped and foiled), a toll (Bagnaskiz's eat clip with a walk's
  stores: the take, stopped, foiled, `tolls_taken`), `keepRouted` and SQUIRE's forgiven knockdown, `swordCost`, and a
  fight played by the autopilot. Record each step: the player (gx, gy, facing, state, anim), health, routed, guarding,
  each foe (gx, gy, hp, stun, cooldown, windup, routed, behaviour kind, rush/trick/toll phase and t), the piles, the
  tolls taken, `SvRandom`'s draws, and the events (say texts, notices, sounds); the markers' Graphics instructions at
  chosen steps (as walk_markers.dump.ts records PIXI's instructions). Compare as a trace (discrete exact, continuous
  within 1e-6). The Godot test is `godot/tests/unit/test_fight.gd` (Godot-only name: no TS test covers story/walk/combat.ts;
  the rules' tests are phase 08's). A chapter number 2 the test needs is a ChapterDef it builds itself (Ch2 may not be
  ported yet when you run).

## Errands and levels 2 and 3 (steps C and E)

- `errand()` is a helper: while recording it notes itself (`if S.is_recording(): S.note("errand", [...])`, the format in
  `docs/godot-port/reference/skeleton-format.md`, "note errand(def)") and returns what the TS returns: a `S.call_fn`
  step whose closure does the TS's run-time work (actors, checks, `errand_pickups`, `ctx.insert([S.walk({...}), S.call_fn(...)])`).
  Its closure captures `def` (a Dictionary) and nothing that holds it back.
- `errandPickups` draws only from `Rng.new(def.seed)` (seeded): exact. `map.bfs`, `in_bounds`, `is_walkable`, `prop_at`,
  `index` as phase 03/04 ported them. `STORY.ERRAND.START_CLEAR`, `CANDIDATES`.
- Fixtures for `errandPickups`: all 13 errand calls of the TS (levels 2, 3, 4, 5, 6, 7), each recorded with its stage
  key, where the player stands, its def's things/seed/area/need (everything errandPickups reads) and the pickups it gives
  (exact tiles): the Godot test rebuilds each def from the fixture and runs `Errand.errand_pickups` on the real stage, so
  the later levels' errands are covered before their chapters exist. Plus the TS test's `it()`s (`tests/errand.test.ts`:
  levels 2-3's cases now, the others named for their phase) and test_forage.gd's errand cases that wait for phase 10.
- ch2.gd and ch3.gd: ch1.gd is the model (a `_sub_N_M()` before each `script_N_M()`, the closures inline, the `let`s the
  closures share a Dictionary per script `sc`). 3.1's `PULLEY`/`pulley`, 3.3's `moved`/`spreadT`, 3.4's `listen` are
  fields of that Dictionary (rule 7). The registry: `Chapters.CHAPTERS = [Ch1.CH1, Ch2.CH2, Ch3.CH3]`. The skeleton, text
  and literals checks (`test_chapter_scripts.gd`) then compare levels 2 and 3 with the fixtures recorded in phase 07.
- `tests/venicePlan.test.ts`: the rules phase 04 left (hidesSpot, the tableau rule, each spot's room, the straight lines
  walked, the says) in `godot/tests/unit/test_venice_plan.gd` over the Godot data and `World.hides_spot`.

## The band's page (step D)

- The loop schedules notes on the existing AudioEngine exactly as the TS does: `audio.clock` (the logic clock, null while
  locked or suspended), `audio.play(BandSounds.BAND_SOUND[part], {"delay": ..., "always": true, "rate": ..., "volume":
  ...})` returning an `AudioEngine.Voice` or null, `voice.stop()`. Do not change audio_engine.gd's scheduling (the
  session measures the timing and decides). The TS's `document` visibility listener: AudioEngine gets a Godot-only
  signal `hidden_changed(hidden: bool)` emitted by `_visibility`; LoopPlayer connects a bound method in `start` and
  disconnects it in `stop` (only an app going to the background stops it, as the TS's `visibilitychange`; a window's
  focus loss does not).
- Fixtures (area `band`): `FunkLoop.due` over four bars with toggles at chosen times (every DueNote), `next_focus` over
  the page's real rects upright and sideways for every item and direction, and the page and its pads as they draw: every
  PixelText (content, color, scale, max_width, position, origin), every Graphics' instructions, every sprite's texture
  name, position, scale, rotation and alpha, over the views of `layout.dump.ts`'s SIZES plus a negative or odd one,
  for a band with nothing found, some found, all six found without and with the radiator (PLAY shown), and scripted runs
  (taps and keys: a pad struck, PLAY, a part toggled on the beat, STOP; `update` with `audio.clock` null so the loop keeps
  the frame's time: the pads hit on the beat). The Godot tests: `test_funk_loop.gd` (the TS test's `it()`s; the sounds'
  `it()`s over the baked WAVs where the TS reads the synth's buffers) and `test_band_page.gd` (the fixtures).

## Reference cycles, nodes, notifications

As phase 08: a lambda that uses `self` holds self; a bound method does not. A node the TS keeps off the display list is
freed by its owner (`NOTIFICATION_PREDELETE`). `destroy()` of a PIXI container is `remove_child` + `queue_free()`.
Node positions are float32: keep the doubles (`pos_x`, `pos_y`) the TS reads back.
