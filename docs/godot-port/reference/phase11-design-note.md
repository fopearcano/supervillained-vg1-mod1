# Phase 11 design note (shared representations; every agent of this phase follows it)

Read first: docs/godot-port/phases/11-minigames-level-4.md, godot/CLAUDE.md (the porting rules, to the letter: every
`Math.round` is `JsMath.round`, every `Math.*` is `JsMath.*` (`2 ** x` is `JsMath.pow(2.0, x)`), `Math.floor` for an
index `floori` else `floorf`, `%` on floats `JsMath.rem`, every `.sort` `StableSort.sort`, every `Math.random()`
`SvRandom.random()` at the same place, number text as the TS writes it (`${n}` of a number: `JsJson.number_text`; an
integer count shown in a label the same), no `Vector2` in logic, typed everything, `## Port of src/<path>.ts` on top),
docs/godot-port/phases/COMMON.md ("Method"), and the notes of the phases this one builds on:
`reference/phase08-design-note.md` (the walk, Dictionaries for the TS's object literals, reference cycles),
`reference/phase09-design-note.md` (screens) and `reference/phase10-design-note.md` (the band's page: how a drawing is
recorded as a tree of records and compared, the lock and command rules, the mutation checks). The TS is the reference:
never edit src/. Do not commit: the session commits. Do not edit docs/godot-port/FILES.md, STATUS.md or godot/CLAUDE.md
(the session does); DO list, in your final answer, the files you wrote, the class names, any rename of a member (Node2D
clashes etc.), any deviation, the fixture areas and sizes, the test counts, and the mutations you tried and that the
tests caught.

## Locks and commands (from the repository root /home/user/supervillained-vg1-mod1)

Several agents and the session work in the tree at once: EVERY Godot or dump command runs under the one lock:
- `flock build/godot.lock npm run godot:prepare`  (after adding or renaming a class_name: the global class cache)
- `flock build/godot.lock npm run godot:test -- <test stem>`  (one test file, e.g. test_beat_score)
- `flock build/godot.lock npm run godot:dump -- --only=<area>`  (your fixtures; then `godot:dump:check -- --only=<area>`)
- `flock build/godot.lock npm run godot:smoke -- <ids or groups>`  (only when your brief says so)
Never run the whole suite, verify, a trace or the playtest (the session does). Never run two Godot commands at once.
Scratch files: a folder of your own under /tmp/claude-0/s/696039724812/scratchpad/<your-label>/. A mutation check
(godot/CLAUDE.md, "Fixtures that bite"): one plausible mutation applied, the test run and the file restored INSIDE ONE
hold of the lock (`flock build/godot.lock bash -c '...'`), never leaving a mutant behind. Keep each new fixture file
under 1 MB (binary over that: `binary()` of `_lib.ts`) and each area small (the fixtures are over budget, 68 MB: aim
for under 1.5 MB an area; record a drawing only where it changes, as band.dump.ts does).

A new file's class_name must be unique and not a Godot class: `grep -rn "class_name X$" godot/src` first. The parse
check (`godot:prepare`) parses every .gd: a file of yours that does not parse breaks every other agent. Write a file
whole, then prepare at once; never leave a half-written .gd in godot/src.

## Already written (by the session, before the agents)

- `godot/src/systems/story/mini_grade.gd`: `class_name MiniGrade`, inner `MiniGrade.MiniTally` (mistakes, clean,
  line), statics `mini_grade(t) -> String` ("clean"/"rough"), `mini_reward(o: Dictionary, result, grade) -> Variant`
  (an Effects Dictionary or null), `retry_pick(tries, retries) -> String` ("retry"/"on").
- `godot/src/story/minigames/mini_game.gd`: `class_name MiniGame extends RefCounted`, the TS's abstract class: `kind`
  (each subclass sets its TS class name in `_init`: "RhythmGame", "LaddersGame", "TugGame", "BoatGame"), `root:
  Node2D`, `w`, `h`, `time`, `objective`, `key_objective`, `ending` (Dictionary {"won", "lost"}, "rough" only when set),
  `outro`, `retry`, `hides_stage`, `hides_player`, `notices_bottom`, `hush_music`, `touch`, `rng() -> float` (the TS's
  `this.rng()`; pass the bound method `rng` where a rule takes `rnd: () => number`), `seed(seed_value)`,
  `banner_top(banner_h) -> Variant`, `layout`, `on_layout()` (the TS's onLayout: override it), `fit`, `redraw`,
  `tally() -> MiniGrade.MiniTally`, `start(ctx)`, `update(dt, ctx) -> String`, `pilot(dt, ctx, p)` and `end(ctx)` (no-op
  defaults: the TS's optional members), `destroy()`, static `objective_for(g, touch)` and `ROUGH_NOTE`. Step B adds
  `MiniGameStep` (an inner class) and the statics `mini`, `mini_options_of` to this file (below); do not change the base's
  names (every game overrides them).

## Names (class_name unique, never a Godot class)

| TS file | Godot file | class_name | members, inner classes, notes |
|---|---|---|---|
| src/systems/story/rhythm.ts | godot/src/systems/story/rhythm.gd | RhythmRules | inner `RhythmConfig` (beats, bpm, need, window, start_delay, count_in, end_hold, bounce: floats; `_init` taking them in that order), `RhythmState` (time, hits, `marks: Array` (each "hit", "miss" or null), `hit_at: Array[float]`, `first_at: Array` (a float or null), clicked, ended), `RhythmEvent` (kind: String, beat: float). Statics `rhythm_config(level: Dictionary, tuning: Dictionary, window_factor, tempo_factor = 1.0) -> RhythmConfig` (level: any Dictionary with "beats", "bpm", "need", the RhythmOptions; tuning: a Dictionary with WINDOW, START_DELAY, COUNT_IN, END_HOLD, BOUNCE: `RhythmRules.tuned()` gives `Config.STORY.RHYTHM`'s), `tuned() -> Dictionary` (Godot-only: `(Config.STORY.RHYTHM as GDScript).get_script_constant_map()`, a fresh Dictionary), `beat_interval(cfg: RhythmConfig)`, `beat_at(cfg, k)`, `new_rhythm(cfg) -> RhythmState`, `step_rhythm(s, cfg, pressed, dt) -> Array[RhythmEvent]`, `rhythm_won(s, cfg) -> bool`; privates `_mark`, `_press_beat`, `_TIE`. The TS's `Math.round(x) \|\| 0` gives +0 for -0 and for NaN (both falsy): `var near: float = JsMath.round(...)`, then `if near == 0.0 or is_nan(near): near = 0.0` (the assignment of the literal makes it +0; never write a literal `-0.0`) |
| src/systems/story/beatScore.ts | godot/src/systems/story/beat_score.gd | BeatScore | inner `ScoreNote` (at, voice: String, pitch, volume); static vars `VENI_CREATOR: Array[ScoreNote]`, `ROWING_CALL: Array[ScoreNote]` (built with the TS's `sorted`, a StableSort); `notes_due(score: Array[ScoreNote], prev, now) -> Array[ScoreNote]`, `pitch_rate(semitones) -> float` (`JsMath.pow(2.0, semitones / 12.0)`); privates `_sorted`, `_chant` (`Number.isInteger(at)`: finite and `floorf(at) == at`) |
| src/systems/story/boat.ts | godot/src/systems/story/boat.gd | Boat | BoatConfig is a Dictionary with the TS's keys (STROKE, MIN_GAP, SPLASH, DRAIN, SWAMP_LOSS, SWAMP_TIME, and CLEAN as STORY.BOAT has it); `tuned() -> Dictionary` (Godot-only, `Config.STORY.BOAT`'s constant map, fresh); inner `BoatState` (t, progress, water, last_stroke, swamped_t, swamps); `boat_config(base: Dictionary, splash) -> Dictionary` (`{...base, SPLASH}`: `base.merged({"SPLASH": ...}, true)`), `new_boat()`, `step_boat(s, strokes, dt, cfg) -> Array[String]` (events "stroke", "splash", "swamped", "afloat"), `boat_won`, `boat_ready`, `boat_water_shown` |
| src/systems/story/ladders.ts | godot/src/systems/story/ladders.gd | Ladders | `LADDER_LANES` (3.0); LaddersConfig a Dictionary (the TS's keys, as STORY.LADDERS: FIRST_SPAWN, SPAWN, SPAWN_TOP, SPAWN_LO, SPAWN_SPAN, CLIMB_GAP, WARN, FALL_FROM, CLEAR, STONE_SPEED, HIT_ABOVE, HIT_REACH, HIT_TIME, SLIDE_TIME, SLIDE_RUNGS, CLEAN); `tuned()`; inner `Stone` (lane, r, warn), `LaddersState` (rungs, lane, rung, slide, slide_from, hit_t, climb_t, queued, spawn_t, `stones: Array[Ladders.Stone]`, hits), `LaddersInput` (climb: bool, moves: float); `ladders_config(base, spawn)`, `new_ladders(rungs, cfg)`, `ladders_height(s, cfg)`, `ladders_spawn_gap(s, cfg)`, `step_ladders(s, input: LaddersInput, dt, rnd: Callable, cfg) -> Array[String]` ("climb", "hit"; two draws per stone, in the TS order), `ladders_won(s)`. `splice(k, 1)` is `remove_at(k)` |
| src/systems/story/tug.ts | godot/src/systems/story/tug.gd | Tug | TugConfig a Dictionary (BASE, GROW, PULL, MIN); `tuned()`; inner `TugState` (t, pos, last_pull); `new_tug()`, `step_tug(s, pulls, dt, cfg)`, `tug_lost(s)` |
| src/ui/minigames/resultBanner.ts | godot/src/ui/minigames/result_banner.gd | ResultBanner (Node2D) | statics `banner_height(text_h)`, `banner_rect(w, h, text_w, text_h, at: Variant = null) -> Depth.Rect`, `banner_text_width(w)`, `banner_block(line: ResultBanner.Block, sub: ResultBanner.Block) -> ResultBanner.Block` (inner `Block`: w, h; sub null for none); members `plate` (SvGraphics), `line`, `sub` (PixelText), `tone` (String "won"/"rough"/"lost"), `sub_text`, `rect: Depth.Rect`, `_shown_w`, `_place: Callable` (returns null when unset); the TS's `show(...)` is `show_result(text, tone, w, h, place: Callable = Callable(), sub = "")` (CanvasItem owns `show`); `layout(w, h)`. A PixelText's `setOrigin(0.5)` and styles as the TS; `frameRect` is `Retro.frame_rect`; `hex(C.x)` as the ported ColorUtil does |
| src/ui/minigames/buttonList.ts | godot/src/ui/minigames/button_list.gd | ButtonList (Node2D) | the TS interface Button is the inner class `ButtonList.ListButton` (Godot owns `Button`): x, y, w, h, t (PixelText), id; and it exposes `box_x`, `box_y`, `box_w`, `box_h` getters (PickList.tap_hit reads those: the TS maps the buttons to {boxX...}); `buttons: Array[ButtonList.ListButton]`; `clear()`, `add(id, label, x, y, w, color = C.cyan, even = false)`, `place(b, y, h)`, `add_row(id, label, y, color, w) -> float`; static `draw_highlight(g: SvGraphics, buttons: Array[ListButton], cursor: Object, time)` (the TS interface ButtonCursor: any object with `current(count: int) -> int`, called as `cursor.call("current", n)`) |
| src/story/minigames/buttonPicker.ts | godot/src/story/minigames/button_picker.gd | ButtonPicker (RefCounted) | inner `KeyCursor` (`shown`, `_index`; `current(count: int) -> int`, `move(dir, count, step: Callable = <column_step>)`, `select(i)`, `clamp(count)`, `show(count)`), inner `Picked` (id: String, back: bool); ArrowStep is a Callable (k: float, n: float, dir: String) -> float, as `PickList.column_step(k: float, n: float, dir) -> float` (wrap it in a lambda: a static method passed as a value is unreliable; cast the result where an index is needed); PickOptions a Dictionary {first?, guard?, steps? (Callable id -> bool)}; `cursor`, `arrows: Callable`, `pick(input: SvInput, buttons: Array[ButtonList.ListButton], o: Dictionary = {}) -> Picked` (null: none) |
| src/story/minigames/retryChoice.ts | godot/src/story/minigames/retry_choice.gd | RetryChoice (RefCounted) | `RETRY_LABELS` (Dictionary {"retry": "TRY AGAIN", "on": "GO ON"}), `_TOGGLE` (Callable); `view: RetryView`, `picker: ButtonPicker`, `t`, `_armed`, `_tapped`; properties `live` (bool) and `buttons` (Array[ButtonList.ListButton]); `layout(w, h, banner: Depth.Rect)`, `update(dt, input: SvInput) -> Variant` ("retry", "on" or null), `pilot(ctx, p, want: String)`, `destroy()` (frees `view` as a PIXI destroy: out of its parent, queue_free) |
| src/ui/minigames/retryView.ts | godot/src/ui/minigames/retry_view.gd | RetryView (Node2D) | `g`, `list`; property `buttons`; `layout(w, h, banner: Depth.Rect, labels: Dictionary)`; the TS's `draw(cursor, time)` is `paint(cursor: Object, time)` (CanvasItem owns `draw`) |
| src/ui/minigames/actionHints.ts | godot/src/ui/minigames/action_hints.gd | ActionHints | `ladders_info(touch, rung, rungs, max_chars) -> String`, `ladders_climb_zone(touch, rung, rungs)`, `LADDER_ZONE_NAMES: Array[String]`, `boat_caption(touch, sideways, bailing, progress)`, `BOAT_BAR_NAMES: Array[String]` |
| src/ui/minigames/beatFigure.ts | godot/src/ui/minigames/beat_figure.gd | BeatFigure (Node2D) | BeatPose a String ("march"/"row"); `OAR_STROKE`, `_OAR_FROM_X`, `_OAR_FROM_Y`; statics `pose_clock(time)`, `march_frame(walk: Manifest.AnimDef, since_hit, hits) -> Variant` (an int or null), `oar_stroke(since_hit)` (`JsMath.sin`); `_init(skin, pose)` (members `skin`, `pose`, `body` (Sprite2D, anchor (0.5, 0.9) as phase 03's sprites do it), `oar` (SvGraphics)); the TS's `draw(time, lastHitAt, hits)` is `paint(time, last_hit_at, hits)`. The oar is drawn in code as the TS draws it (rects, a moveTo/lineTo stroke): port it, it is a drawing, not art |
| src/ui/minigames/rhythmView.ts | godot/src/ui/minigames/rhythm_view.gd | RhythmView (Node2D) | inner `RhythmFrame` (time, interval, count_in, need, hits, `marks: Array`, `hit_at: Array[float]`, status, touch, notices_bottom); `RHYTHM_HINT` (Dictionary {"touch", "keys"}), static `rhythm_score(hits, beats, need) -> String`; `_PULSE`, `_CUE_FADE`, `_BANNER_POOL`; members `bg`, `lane` (SvGraphics), `title`, `status`, `score`, `hint` (PixelText), `cues: Array[PixelText]`, `banners: Array[Sprite2D]`, `lay: Sideways.RhythmLayout` (the TS's `L`), `_score_won`, `figure: BeatFigure`; `set_figure(skin, pose)`, `layout(w, h)`, the TS's `draw(f)` is `paint(f: RhythmFrame)`, `_draw_banners(f)` |
| src/ui/minigames/boatView.ts | godot/src/ui/minigames/boat_view.gd | BoatView (Node2D) | inner `BoatFrame` (w, h, progress, water, bailing, ready, since_stroke, time, touch); the TS's `draw(f)` is `paint(f)`; the painted layers through the ported `tryLoadTexture`, `Resample`, `Downscale` as the TS reduces them |
| src/ui/minigames/laddersView.ts | godot/src/ui/minigames/ladders_view.gd | LaddersView (Node2D) | inner `LaddersFrame` (w, h, `layout: Sideways.LaddersLayout`, `wall: Array` (three colour Strings), rung, rungs, height, lane, hit_t, `stones: Array[Ladders.Stone]`, touch, time); `paint(f)` |
| src/ui/minigames/tugView.ts | godot/src/ui/minigames/tug_view.gd | TugView (Node2D) | `_init(skin, label: Dictionary {"touch", "keys"}, friend: String)`; the TS's `draw(w, h, pos, t, sincePull, touch)` is `paint(...)` |
| src/story/minigames/miniGame.ts | godot/src/story/minigames/mini_game.gd (step B adds) | MiniGame | inner `MiniGameStep extends Step` (`kind` "MiniGameStep", `play` "mini"): public `game` (MiniGame or null), `banner` (ResultBanner or null), `choice` (RetryChoice or null), `options` (Dictionary: MiniOptions {won?, rough?, lost?}), the scripts read `game`, `choice`, `banner` (docs/SCRIPT-CONTRACT.md, section 7); privates `_factory: Callable`, `_phase` ("play", "outro", "choice"), `_tries`, `_outro_t`, `_pending` (Effects Dictionary or null), `_worded_for` (Variant: null, true, false), `_hidden` (the Zampano entity or null; `off_stage`), `_begin`, `_word`, `_finish`, `_lose`, `_choose`, `_show_banner`, `_anchor`, `_clear`; overrides `start`, `update`, `settle`, `resize(w, h, ctx)`, `pilot`, `stop`. Statics `mini(factory: Callable, opts: Dictionary = {}) -> Step`, `mini_options_of(step: Step) -> Variant`. And the factory in `S` (story/steps/s.gd): `static func mini(factory: Callable, opts: Dictionary = {}) -> Step` recording `["mini", [factory, opts]]` (the recording mode's rules, its header) then `return MiniGame.mini(factory, opts)` |
| src/story/minigames/rhythm.ts | godot/src/story/minigames/rhythm.gd | RhythmGame (extends MiniGame) | consts `RHYTHM_EARLY`, `RHYTHM_LATE`, `RHYTHM_EXTRA`; static `rhythm_statuses(o: Dictionary) -> Array[String]`; static vars `PARADE_RHYTHM`, `ROWING_RHYTHM` (Dictionaries: RhythmOptions with the TS's keys in the TS literal's order: beats, bpm, need, title, objective, cue?, hit?, miss?, won, lost, score (Array[BeatScore.ScoreNote]), figure); statics `parade() -> RhythmGame`, `rowing() -> RhythmGame`; privates `_o`, `_view`, `_cfg`, `_s`, `_feedback_text`, `_feedback_until`, `_plan` (null or an Array of a small inner `PlanPress` {at, done}), `_voices` (Dictionary "chant"/"drone" -> AudioEngine.Voice), `_sound`, `_note`, `_feedback` |
| src/story/minigames/action.ts | godot/src/story/minigames/action.gd | ActionGames | inner classes `LaddersGame`, `TugGame`, `BoatGame` (each `extends MiniGame`, `kind` its TS name); `_pressed(ctx)`, `PLAIN_WALL` (Array[String]), `LADDERS_NOTICES` {"stone"}, `ladders_rough_line(hits)`, `BOAT_NOTICES` {"splash", "swamped"}, `boat_rough_line(swamps)`; LaddersOptions {rungs, objective, won}, TugOptions {objective, label {touch, keys}, lost, friend}, BoatOptions {objective, won, mate?} are Dictionaries. ch4 writes `ActionGames.BoatGame.new({...})` |
| src/content/campaign/chapters/ch4.ts | godot/src/content/campaign/chapters/ch4.gd | Ch4 | as ch2.gd/ch3.gd (phase 10): `CH4`, `_sub_4_N()` before each `script_4_N()`, the closures inline, the `let trumpet` a field of a scope Dictionary; `mini(parade, ...)` is `S.mini(func() -> MiniGame: return RhythmGame.parade(), {...})`; `Chapters.CHAPTERS` gets `Ch4.CH4` |

The TS's string unions (MiniResult, BannerTone, BeatPose, BeatMark, the events) are Strings with the TS text. An
absent optional key is the TS's undefined (read with `.get(key)` and JS truthiness). A rect is `Depth.Rect` (as
sideways.gd's). Node2D members renamed: `draw` -> `paint`, `show` -> `show_result`; a node's float32 `position` is
never read back for arithmetic (keep the doubles you set; the TS reads `sprite.width` from its own numbers). A PIXI
`destroy({children: true})` is: out of its parent now, `queue_free()`; a node the TS keeps off the display list is freed
by its owner (`NOTIFICATION_PREDELETE`). The PIXI `visible` and `alpha` of a container are the node's `visible` and
`modulate.a`.

## The input (core/input/input.gd, SvInput)

`consume_presses() -> Array[InputTypes.Tap]`, `peek_presses()`, `consume_taps()`, `consume_any(actions: Array) -> bool`
(one call for several actions, as the TS), `consume(action)`, `consume_continue()`, `clear_pending()`, `using_touch`;
tests push input with `push_press(x, y)`, `push_tap(x, y)` (a lift), `trigger(action)`; `update(dt)` as the TS's.
`ctx.game.input`, `ctx.game.audio` (`play(name, opts: Dictionary) -> AudioEngine.Voice` or null: opts keys as the TS's
`volume`, `rate`, `always`, `delay`), `ctx.game.difficulty` (a String key of `Config.DIFFICULTY.LEVELS`, a Dictionary
with RHYTHM_WINDOW, RHYTHM_TEMPO, LADDERS_SPAWN, BOAT_SPLASH), `ctx.costume(key)`, `ctx.dress(who)`, `ctx.notice(text,
color)`, `ctx.apply(fx)`, `ctx.hush_music(seconds)`, `ctx.hud.set_objective(text)`, `ctx.hud.bottom`, `ctx.set_controls(on)`,
`ctx.game_layer`, `ctx.stage_layer`, `ctx.world` (null or World: `world.player`, `world.palette`), `ctx.metrics["minis"]`,
`ctx.notices_bottom`, `ctx.w`, `ctx.h`. The autopilot: `p.press(ctx, action)`, `p.tap(ctx, x, y)`, `p.every(ctx, key,
seconds, action)`, `p.tick(key, seconds)`, `p.gauss(sigma)`, `p.random()`, `p.policy.skill`. The beat sounds:
`BeatSounds.BEAT_VOICE_SOUND[voice]` (the engine knows them once StoryFlow added them; a test adds them as StoryFlow does).

## Fixtures (one area per package; dumps under scripts/godot/dump/)

| Area | Dump | What it records |
|---|---|---|
| `minigame_rules` | `minigame_rules.dump.ts` (page) | rhythmConfig of both levels at the three difficulties; press scripts stepped at 1/60 (on the beat, early, late, extra, bounce, the half-beat tie, the count-in, mashes and steady rates from seeded Rng schedules) with every step's events (only the steps that have some) and the end state; VENI_CREATOR and ROWING_CALL; notesDue over every game's steps at each tempo; pitchRate over -24..24 semitones by quarters (check_near); boat, ladders (a seeded Rng: its draws, two a stone) and tug runs per difficulty with press schedules, each step's state; boatConfig/laddersConfig; miniGrade, miniReward, retryPick tables |
| `minigame_ui` | `minigame_ui.dump.ts` (page) | bannerRect/bannerBlock/bannerTextWidth over view grids upright and sideways (negative and odd views too); ResultBanner, RetryView, ButtonList (add with and without `even`, addRow, place) and drawHighlight drawn as tree records (band.dump.ts's format); ButtonPicker.pick and KeyCursor over scripted inputs (taps on and between buttons, arrows, confirms, guard, first, steps); RetryChoice runs (the delay, the armed rule, picks by taps and keys, the pilot's tap); actionHints' texts over their inputs |
| `beat_view` | `beat_view.dump.ts` (page) | RhythmView and BeatFigure drawn (tree records; only what changed per frame) over upright and sideways views for both games' options, through the frames of a scripted game (count-in, hits, misses, statuses, notices over the title), set_figure for both poses and two skins; marchFrame, oarStroke, poseClock tables |
| `action_view` | `action_view.dump.ts` (page) | BoatView, LaddersView, TugView drawn (tree records, changes only) over upright and sideways views, touch and keys, through scripted frames (the boat's progress, water, bailing, ready; the ladders' rungs, lanes, stones warning and falling, a hit; the tug's pos and pulls) |
| `minigame_frame` | `minigame_frame.dump.ts` (page) | MiniGameStep in a real StoryScene of the booted TS with a probe game (defined in the dump): won, rough (own line and not), lost with no retry, lost + TRY AGAIN by keys and by taps, lost + GO ON by keys and taps, a finger down before the buttons show, SKIP during the hold and during the choice, resizes upright and sideways, the autopilot's retry and go on; each step: phase, outroT, tries, pending, the banner's rect and texts, the choice's t, live and buttons, metrics.minis, the effects applied, sounds, the HUD objective, controls on, stage visible, player offStage, draws |
| `rhythm_game` | `rhythm_game.dump.ts` (page) | the parade and the rowing played as `mini()` steps in a real StoryScene by press schedules (finger presses and keys) at the three difficulties, won and lost, and by the autopilot (skill 0.7; skill 0 on CRUSADER, seeded): each step's state (time, hits, marks, feedback), the sounds played with their options and the voices stopped, the view's frame values, the result |
| `action_games` | `action_games.dump.ts` (page) | the ladders, the tug and the boat as `mini()` steps in a real StoryScene by press schedules (taps at x positions, keys) and by the autopilot at each difficulty and two skills, upright and sideways: each step's state, sounds, notices, the frame values handed to the view, the result and tally |

Compare a run as a trace (godot/CLAUDE.md, "Tests": discrete fields exactly, continuous ones within 1e-6), a
computed-once double with `check_near` where it went through transcendental maths, else `check_bits`. Each Godot test
covers every `it()` of its TS twin whose code exists (the cases that need a later level, 5.2, 7.1, 7.7, name their phase).

## Test files (who writes what; one writer per file at a time)

| Godot test | Writer |
|---|---|
| test_beat_score.gd (whole) | the rules package |
| test_rhythm.gd | the rules package: describe "the rules" whole; the rhythm game package adds the rest (the upright layout's it()s, the game, the figure) |
| test_action_games.gd | the rules package: the ladders, ladders board, tug and boat describes; the action games package adds "what the action boards say fits them" and "in their scenes" (the cases of 5.2, 7.1 and 7.7 name their phase) |
| test_minigame_ui.gd (Godot-only) | the UI package (fixtures of `minigame_ui`) |
| test_beat_view.gd (Godot-only) | the beat view package |
| test_action_views.gd (Godot-only) | the action view package |
| test_minigame_frame.gd (whole) | the frame package |
| test_action_games_input.gd (whole) | the action games package |

## Reference cycles, nodes, notifications

As phases 08 and 10: a lambda that uses `self` holds self; a bound method does not. A MiniGame holds its nodes; the
MiniGameStep holds the game, the banner and the choice; nothing a game holds may hold the step or the scene (read the
scene from the `ctx` each call hands you). A RefCounted that holds a Node2D frees it when it is never parented
(`NOTIFICATION_PREDELETE`, as MiniGame does with `root`).
