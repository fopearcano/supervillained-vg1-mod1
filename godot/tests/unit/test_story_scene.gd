extends TestCase
## Godot-only (the TS has no test of the engine on a real stage): the story engine (godot/src/story/engine/*.gd,
## entities/head_gear.gd, entities/carried_label.gd) on a Game built headless outside the tree (Storage in a scratch
## folder, the dump's art bank), against the TS's (scripts/godot/dump/story_engine.dump.ts: a StoryScene made over the
## booted game with a test chapter and sub-level, resized and entered by hand, its script made of logging steps; every
## run's draws counted from its seed, as SvRandom counts them here):
## - the queue (story_engine/queue), with an autopilot: start, update, the controls, interrupt (twice, the second
##   inside the ResumeStep), insert, resize, debug_skip, settle, MENU and Back (on_menu, the update cut short), the end
##   and the hooks, a cut-in after the end, exit while a step runs (the music hushed), a dream scene restarted: the log
##   of start/stop/resume/update/settle/resize/pilot in order, the queue's length, the running step's kind and name,
##   whether the runner cleared the pending input, controls_wanted, the stick and the notices' `board` after each
##   operation, the metrics, debug_state();
## - three replays (story_engine/replay_neighborhood, replay_venice, replay_sideways: a stage of level 1, one of the
##   dream, and level 1 laid out sideways): actors with behaviours, later timers due in one step in another order than
##   pushed, say, say_over, notice, apply, shake, flash, hush_music, a behaviour changed, an actor removed, an
##   interrupt, the controls; their steps of update and render, compared as a trace (README, section 6: the draws, the
##   step's kind, the log, the timers and the music's ducking exactly, positions and the camera within 1e-6),
##   debug_state(), the actors, the popups (words, places, boxes) and their keep-in, the notices' words and the
##   controls every 30 steps;
## - HeadGear and CarriedLabel over a scripted host (story_engine/gear_*): worn, the visor going down, the rattle, knock
##   -> tumble -> roll -> lying (knocked with no one to fly from, the host's world gone a while; knocked from where it
##   stands), lift -> gone;
## - the bleach (story_engine/bleach): the layers drawn through it, its matrix and clip_to_viewport, flat and curved;
##   its layers' nodes (a SubViewport shown by a Sprite2D at the layer's place) and their going;
## - apron_fill for every legend symbol (story_engine/apron), through set_stage too;
## - ensure_exit_landmark (story_engine/landmarks): the pieces added (variant, place, depth bias, fade), a key met
##   again (to 3 places) adding none, the stage set again forgetting them, and the error with no stage;
## - knighted, costume, dress and portrait_of over levels, the dog played, the stage's options and the knight ability
##   (story_engine/cast);
## - marker (S, E, digits, a point, a missing one: the error) and check_spot (one error per spot, the TS's text)
##   (story_engine/spots); actor() of an unknown name and add_actor without a stage (the errors);
## - set_stage's layers, a second stage (the first world destroyed, the actors gone), exit (the FX layers and the world
##   queued, the timers dropped, the scene and its helpers freed once dropped: no reference cycle).

const SCRATCH: String = "user://test-storage/story-scene/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const DT: float = 1.0 / 60.0
## The view the dump lays its scenes out for.
const W: float = 216
const H: float = 400
const CAST: Array[String] = ["zampano", "zampanoKnight", "sbrimbrulon", "sbrimbrulonKnight", "jack", "jackKnight", "watson",
	"watsonKnight", "santina", "santinaKnight", "cat", "doge", "bagnaskiz", "professor"]

var _bank_was: String = ""


## A step that writes what is done to it into `entries` (the dump's LogStep, kind "LogStep").
class LogStep extends Step:
	var step_name: String
	var run_for: int
	var k: int = 0
	var entries: Array
	## (ctx: StoryScene, k: int) -> void, or empty.
	var on_update: Callable

	func _init(p_name: String, p_run_for: int, p_entries: Array, p_play: String = "", p_on_update: Callable = Callable()) -> void:
		kind = "LogStep"
		step_name = p_name
		run_for = p_run_for
		entries = p_entries
		play = p_play
		on_update = p_on_update

	func start(_ctx: StoryScene) -> void:
		entries.append(["start", step_name])

	func update(_dt: float, ctx: StoryScene) -> String:
		k += 1
		entries.append(["update", step_name, float(k)])
		if on_update.is_valid():
			on_update.call(ctx, k)
		return "done" if k >= run_for else "running"

	func stop(_ctx: StoryScene) -> void:
		entries.append(["stop", step_name])

	func resume(_ctx: StoryScene) -> void:
		entries.append(["resume", step_name])

	func settle(_ctx: StoryScene) -> void:
		entries.append(["settle", step_name])

	func resize(w: float, h: float, _ctx: StoryScene) -> void:
		entries.append(["resize", step_name, w, h])

	func pilot(_dt: float, _ctx: StoryScene, _p: Autopilot) -> void:
		entries.append(["pilot", step_name])


## The dump's object literal `{ start: (ctx) => ctx.setStage(map), update: () => 'done' }` (kind "Object").
class StageStep extends Step:
	var map: String

	func _init(p_map: String) -> void:
		map = p_map

	func start(ctx: StoryScene) -> void:
		ctx.set_stage(map)

	func update(_dt: float, _ctx: StoryScene) -> String:
		return "done"


## Hooks writing their names into `fired`.
class Hooks extends StoryHooks:
	var fired: Array

	func _init(p_fired: Array) -> void:
		fired = p_fired

	func on_finished(_scene: StoryScene) -> void:
		fired.append("finished")

	func on_menu(_scene: StoryScene) -> void:
		fired.append("menu")


## The head gear's host: the TS's `{ player, visor, world }`.
class GearHost extends RefCounted:
	var player: Zampano
	var visor: float = 0.0
	var world: Variant = null


class MapHolder extends RefCounted:
	var map: GameMap

	func _init(p_map: GameMap) -> void:
		map = p_map


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin(bank: String = "") -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(bank if bank != "" else _bank_was)
	Build.ensure_characters(CAST)
	return Game.new()


func _end(game: Game) -> void:
	game.input.override = null
	game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## The dump's test chapter (level `number`) and its one sub-level, whose script is `script`.
static func _chapter_of(number: int, script: Callable) -> CampaignTypes.ChapterDef:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION", script)
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = number
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	return chapter


## A scene over `game`: made and laid out w x h (W x H by default; not pushed, not entered).
static func _scene_of(game: Game, state: Dictionary, number: int, script: Callable, fired: Array, w: float = W,
		h: float = H) -> StoryScene:
	var chapter: CampaignTypes.ChapterDef = _chapter_of(number, script)
	var scene: StoryScene = StoryScene.new(game, state, chapter, chapter.sub_levels[0], Hooks.new(fired))
	scene.resize(w, h)
	return scene


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here.
static func _free_scene(scene: StoryScene) -> void:
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## A world's root destroyed (queued): freed here.
static func _free_world(w: World) -> void:
	if w != null and is_instance_valid(w.root):
		var parent: Node = w.root.get_parent()
		if parent != null:
			parent.remove_child(w.root)
		w.root.free()


## The running step's LogStep name (a ResumeStep's inner one), or null.
static func _step_name(scene: StoryScene) -> Variant:
	var cur: Step = scene.current
	if cur == null:
		return null
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return (cur as LogStep).step_name if cur is LogStep else null


static func _kind_of(scene: StoryScene) -> Variant:
	return scene.current.kind if scene.current != null else null


## `got` against `want` (a decoded fixture value): numbers within `eps` (exactly when 0), the rest equal, arrays and
## dictionaries walked (keys in the same order).
func _deep(got: Variant, want: Variant, msg: String, eps: float = 0.0) -> bool:
	if want is float or want is int:
		if not (got is float or got is int):
			failures.append("%s: %s: expected the number %s, got %s" % [current, msg, str(want), str(got)])
			return false
		var a: float = float(got)
		var b: float = float(want)
		var same: bool = (is_nan(a) and is_nan(b)) or (JsNumber.raw(a) == JsNumber.raw(b) if eps == 0.0 else absf(a - b) <= eps or a == b)
		if not same:
			failures.append("%s: %s: expected %s (%s), got %s (%s)" % [current, msg, String.num(b, 17), JsNumber.bits(b),
				String.num(a, 17), JsNumber.bits(a)])
		return same
	if want is Array:
		if not (got is Array) or (got as Array).size() != (want as Array).size():
			failures.append("%s: %s: expected %s, got %s" % [current, msg, str(want), str(got)])
			return false
		var ok: bool = true
		for k: int in (want as Array).size():
			ok = _deep(got[k], want[k], "%s[%d]" % [msg, k], eps) and ok
		return ok
	if want is Dictionary:
		if not (got is Dictionary) or (got as Dictionary).keys() != (want as Dictionary).keys():
			failures.append("%s: %s: expected the keys %s, got %s" % [current, msg, str((want as Dictionary).keys()),
				str((got as Dictionary).keys()) if got is Dictionary else str(got)])
			return false
		var ok: bool = true
		for key: Variant in want:
			ok = _deep(got[key], want[key], "%s.%s" % [msg, key], eps) and ok
		return ok
	if got != want:
		failures.append("%s: %s: expected %s, got %s" % [current, msg, str(want), str(got)])
		return false
	return true


## A fixture's point ({x, y}) or marker (a String) as set_stage, marker and add_actor take it.
static func _at(v: Variant) -> Variant:
	if v is Dictionary:
		return SvProjection.Vec2.new(float(v["x"]), float(v["y"]))
	return v


## A fixture's Behavior with its points as Vec2s (the Godot Behavior's).
static func _behavior(b: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in b:
		var v: Variant = b[key]
		if key == "points":
			var pts: Array = []
			for q: Variant in v:
				pts.append(_at(q))
			out[key] = pts
		elif v is Dictionary:
			out[key] = _at(v)
		else:
			out[key] = v
	return out


# ------------------------------------------------------------------ queue

func test_the_queue_runs_interrupts_inserts_and_skips_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("story_engine/queue")
	var game: Game = _begin()
	SvRandom.seed(1)
	var entries: Array = []
	var fired: Array = []
	var a: LogStep = LogStep.new("A", 3, entries)
	var b: LogStep = LogStep.new("B", 2, entries, "walk")
	var c: LogStep = LogStep.new("C", 1, entries, "mini")
	var script: Callable = func() -> Array: return [a, b, c]
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 1, script, fired)
	# An autopilot: its begin_step sets the stick before every step update, the running step's pilot is called (a
	# ResumeStep's passed on), and exit lets the stick go.
	scene.pilot = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, "knight", 5.0))
	var input: SvInput = game.input
	# The pause menu asked for: the hooks' on_menu, and the update goes no further (no step updated).
	var menu_key: Callable = func() -> void:
		input.trigger("menu")
		scene.update(DT)
	var back_key: Callable = func() -> void:
		input.trigger("back")
		scene.update(DT)
	var rows: Array = fx["rows"]
	var ops: Array[Callable] = [
		func() -> void: scene.enter(),
		func() -> void: scene.update(DT),
		func() -> void: scene.set_controls(true, "LOOK", true, {"own": true}),
		func() -> void: scene.interrupt([LogStep.new("X", 2, entries), LogStep.new("Y", 1, entries)] as Array[Step]),
		func() -> void: scene.update(DT),
		func() -> void: scene.update(DT),
		func() -> void: scene.update(DT),
		func() -> void: scene.update(DT),
		func() -> void: scene.interrupt([LogStep.new("Z", 1, entries)] as Array[Step]),
		func() -> void: scene.update(DT),
		func() -> void: scene.insert([LogStep.new("I", 1, entries)] as Array[Step]),
		func() -> void: scene.resize(W, H),
		func() -> void: scene.update(DT),
		func() -> void: scene.debug_skip(),
		func() -> void: scene.update(DT),
		func() -> void: scene.settle(),
		menu_key,
		back_key,
		func() -> void: scene.back(),
		func() -> void: scene.update(DT),
		func() -> void: scene.update(DT),
		func() -> void: scene.update(DT),
		# After the end: a cut-in with no step to resume, debug_skip doing nothing (finished), the end not told twice.
		func() -> void: scene.interrupt([LogStep.new("W", 2, entries)] as Array[Step]),
		func() -> void: scene.debug_skip(),
		func() -> void: scene.update(DT),
		func() -> void: scene.update(DT),
		func() -> void: scene.debug_skip(),
		func() -> void: scene.update(DT),
		func() -> void: scene.exit(),
	]
	check_eq(ops.size(), rows.size(), "the ops")
	var seen: int = 0
	var fired_seen: int = 0
	for k: int in mini(ops.size(), rows.size()):
		# Every op runs with BARK pending: whether it still is afterwards says if the runner's `next` ran.
		input.trigger("bark")
		ops[k].call()
		var row: Array = rows[k]
		var o: SvInput.Override = input.override
		var got: Array = [row[0], entries.slice(seen), float(scene._runner.queue.size()), _kind_of(scene), _step_name(scene),
			scene._runner.finished, fired.slice(fired_seen), input.consume("bark"), scene.controls_wanted,
			[o.x, o.y, o.run] if o != null else null, scene._notices.board]
		_deep(got, row, "op %d (%s)" % [k, row[0]])
		seen = entries.size()
		fired_seen = fired.size()
	_deep(scene.debug_state()["metrics"], fx["metrics"], "metrics")
	_deep(scene.debug_state(), fx["debug"], "debug_state")
	_free_scene(scene)
	# A second scene left while its step runs (the music hushed): the step is stopped, the queue left as it is, the
	# music back up.
	var entries2: Array = []
	var fired2: Array = []
	var script2: Callable = func() -> Array: return [LogStep.new("P", 5, entries2), LogStep.new("Q", 1, entries2)]
	var scene2: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 3, script2, fired2)
	scene2.enter()
	var duck_before: float = game.audio._duck
	scene2.hush_music(5)
	scene2.update(DT)
	var duck_hushed: float = game.audio._duck
	scene2.exit()
	_deep([entries2, float(scene2._runner.queue.size()), _kind_of(scene2), scene2._runner.finished, fired2,
		[duck_before, duck_hushed, game.audio._duck]], fx["second"], "second")
	_free_scene(scene2)
	# A dream scene entered fresh and restarted (the feeling fades both times, its notice only the first), with an
	# empty script: finished at once.
	var restarted: Array = []
	for again: bool in [false, true]:
		var fired3: Array = []
		var state: Dictionary = CampaignRules.new_campaign()
		(state["meters"] as Dictionary)["sentiment"] = 40.0
		var scene3: StoryScene = _scene_of(game, state, 3, func() -> Array: return [], fired3)
		scene3.restarted = again
		scene3.enter()
		var words: Array = []
		for n: NoticeStack.Notice in scene3._notices.items:
			words.append(n.words)
		restarted.append([again, (state["meters"] as Dictionary)["sentiment"], words, scene3._runner.finished, fired3,
			_kind_of(scene3)])
		scene3.exit()
		_free_scene(scene3)
	_deep(restarted, fx["restarted"], "restarted")
	_end(game)


# ------------------------------------------------------------------ replays

func test_a_scene_on_a_stage_of_level_1_replays_as_the_ts() -> void:
	_replay("neighborhood")


func test_a_scene_on_a_stage_of_the_dream_replays_as_the_ts() -> void:
	_replay("venice")


func test_a_scene_laid_out_sideways_replays_as_the_ts() -> void:
	_replay("sideways")


func _replay(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("story_engine/replay_" + name_of)
	var game: Game = _begin(str(fx["bank"]))
	SvRandom.seed(int(fx["seed"]))
	var entries: Array = []
	var fired: Array = []
	var ran: Array[String] = []
	var state: Dictionary = CampaignRules.new_campaign()
	(state["meters"] as Dictionary)["sentiment"] = float(fx["sentiment"])
	var steps: Array = [StageStep.new(str(fx["map"]))]
	for s: Array in fx["script"]:
		var x: float = float(s[2])
		var y: float = float(s[3])
		var run: bool = s[4]
		var steer: Callable = func(ctx: StoryScene, _k: int) -> void: ctx.player.set_intent(x, y, run)
		steps.append(LogStep.new(str(s[0]), int(s[1]), entries, "walk" if x != 0.0 or y != 0.0 else "", steer))
	var script: Callable = func() -> Array: return steps
	var scene: StoryScene = _scene_of(game, state, int(fx["level"]), script, fired, float(fx["w"]), float(fx["h"]))
	scene.enter()
	for a: Dictionary in fx["actors"]:
		scene.add_actor(str(a["name"]), str(a["who"]), _at(a["at"]), _behavior(a["behavior"]))
	var samples: Array = fx["samples"]
	var discrete: Array = fx["discrete"]
	var continuous: Array = fx["continuous"]
	var next_sample: int = 0
	next_sample = _sample(scene, samples, next_sample, 0, entries)
	var first_diff: int = -1
	for step: int in range(1, int(fx["steps"]) + 1):
		for e: Array in fx["events"]:
			if int(e[0]) == step:
				_apply_event(scene, e, entries, ran)
		var notices_bottom: float = scene.notices_bottom
		scene.update(DT)
		scene.render(1, DT)
		var pl: Zampano = scene.player
		var want_d: Array = discrete[step - 1]
		var got_d: Array = [float(SvRandom.draws), _kind_of(scene), float(entries.size()), ",".join(ran), game.audio._duck]
		var want_c: Array = continuous[step - 1]
		var got_c: Array = [pl.gx, pl.gy, scene.world.camera.x, scene.world.camera.y]
		if first_diff < 0:
			var before: int = failures.size()
			_deep(got_d, want_d, "step %d discrete" % step)
			_deep(got_c, want_c, "step %d continuous" % step, EPS)
			if failures.size() > before:
				first_diff = step
		if step % 30 == 0:
			next_sample = _sample(scene, samples, next_sample, step, entries, notices_bottom)
	check_eq(next_sample, samples.size(), "every sample compared")
	# (The dump's log is written after its exit: the running step's stop is the last line.)
	scene.exit()
	_deep(entries, fx["log"], "the log")
	_deep(fired, fx["fired"], "the hooks")
	_deep(ran, fx["ran"], "the timers run")
	_free_scene(scene)
	_end(game)


## The sample of `step` against the fixture's next one; returns the index of the one after.
func _sample(scene: StoryScene, samples: Array, k: int, step: int, entries: Array, notices_bottom: float = 0.0) -> int:
	if k >= samples.size():
		failures.append("%s: no sample left for step %d" % [current, step])
		return k
	var want: Dictionary = samples[k]
	# The TS reserved a fixed 76 px above speech. In portrait a taller stack
	# now pushes down the top edge only. The bottom and the popup positions in
	# these replays still match the old frames.
	if notices_bottom > 76.0 and want["keepIn"] != null:
		var extra: float = notices_bottom - 76.0
		want = want.duplicate(true)
		want["keepIn"][1] += extra
		want["keepIn"][3] -= extra
	var actors: Array = []
	for a: Actor in scene.actors.values():
		actors.append([a.label, a.animator.key if a.animator != null else null, a.gx, a.gy,
			a.animator.anim if a.animator != null else null, a.animator.dir if a.animator != null else null])
	var popups: Array = []
	for p: Popups.PopupEntry in scene.popups._live:
		var size: Popups.Size = p.size()
		popups.append([_text_of(p.text) if p.text != null else null, p.x, p.y, p.sx, p.sy, size.w, size.h])
	var keep: Depth.Rect = scene.popups.keep_in
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append(n.words)
	var got: Dictionary = {"step": float(step), "draws": float(SvRandom.draws), "debug": scene.debug_state(),
		"actors": actors, "popups": popups, "keepIn": [keep.x, keep.y, keep.w, keep.h] if keep != null else null,
		"notices": notices, "controls": [scene.controls_wanted, scene.action_modes.duplicate(), scene.action_mode],
		"log": float(entries.size())}
	_deep(got, want, "sample at step %d" % step, EPS)
	return k + 1


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


func _apply_event(scene: StoryScene, e: Array, entries: Array, ran: Array[String]) -> void:
	match str(e[1]):
		"later":
			var tag: String = e[3]
			scene.later(float(e[2]), func() -> void: ran.append(tag))
		"say":
			var a: Actor = scene.actor(str(e[3]))
			var dx: float = float(e[4]) if e.size() > 4 else 0.0
			var dy: float = float(e[5]) if e.size() > 5 else 0.0
			scene.say(str(e[2]), SvProjection.Vec2.new(a.gx + dx, a.gy + dy))
		"sayOver":
			scene.say_over(scene.actor(str(e[2])), str(e[3]))
		"notice":
			scene.notice(str(e[2]))
		"apply":
			scene.apply((e[2] as Dictionary).duplicate(true))
		"shake":
			scene.shake(float(e[2]))
		"flash":
			scene.flash(float(e[2]), float(e[3]))
		"hush":
			scene.hush_music()
		"behavior":
			scene.actor(str(e[2])).set_behavior(_behavior(e[3]))
		"remove":
			scene.remove_actor(str(e[2]))
		"interrupt":
			scene.interrupt([LogStep.new(str(e[2]), int(e[3]), entries)] as Array[Step])
		"controls":
			scene.set_controls(bool(e[2]), str(e[3]), bool(e[4]), (e[5] as Dictionary).duplicate())
		_:
			failures.append("%s: unknown event %s" % [current, str(e)])


# ------------------------------------------------------------------ head gear and the carried label

func test_the_bucket_worn_knocked_tumbling_rolling_and_lying_as_the_ts() -> void:
	_gear("bucket")


func test_the_bucket_knocked_from_nowhere_the_world_gone_a_while_as_the_ts() -> void:
	_gear("bucket_left")


func test_the_bucket_knocked_from_where_it_stands_as_the_ts() -> void:
	_gear("bucket_still")


func test_the_great_helm_worn_and_lifted_off_as_the_ts() -> void:
	_gear("helmet")


func _gear(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("story_engine/gear_" + name_of)
	var game: Game = _begin()
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[str(fx["map"])]
	var map: GameMap = GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))
	SvRandom.seed(int(fx["seed"]))
	var at: Array = fx["at"]
	var player: Zampano = Zampano.new(float(at[0]), float(at[1]), str(fx["skin"]))
	var host: GearHost = GearHost.new()
	host.player = player
	host.world = MapHolder.new(map)
	var g: HeadGear = HeadGear.new(host, str(fx["kind"]))
	var label: CarriedLabel = CarriedLabel.new(host, str(fx["label"]))
	check_eq(float(SvRandom.draws), fx["made"], "the draws made")
	_deep(g.cull_box.x, fx["cullBox"]["x"], "cull box x")
	_deep([g.cull_box.x, g.cull_box.y, g.cull_box.w, g.cull_box.h], [fx["cullBox"]["x"], fx["cullBox"]["y"], fx["cullBox"]["w"],
		fx["cullBox"]["h"]], "the cull box")
	_deep([g.depth_bias, label.depth_bias, float(label.caption.position.y)], [fx["depthBias"], fx["labelDepthBias"], fx["labelY"]],
		"the depth biases, the caption's place")
	var intent: Array = [0.0, 0.0, false]
	var no_world: Variant = fx.get("noWorld")
	var discrete: Array = fx["discrete"]
	var continuous: Array = fx["continuous"]
	var first_diff: int = -1
	for step: int in range(1, int(fx["steps"]) + 1):
		for i: Array in fx["intents"]:
			if int(i[0]) == step:
				intent = [float(i[1]), float(i[2]), bool(i[3])]
		for v: Array in fx["visor"]:
			if int(v[0]) == step:
				host.visor = float(v[1])
		for a: Array in fx["acts"]:
			if int(a[0]) != step:
				continue
			if a[1] == "knock":
				var from: Variant = a[2]
				g.knock(SvProjection.Vec2.new(float(from[0]), float(from[1])) if from != null else null)
			else:
				g.lift_off()
		if no_world != null:
			host.world = null if step >= int(no_world[0]) and step < int(no_world[1]) else MapHolder.new(map)
		player.save_prev()
		g.save_prev()
		label.save_prev()
		player.set_intent(intent[0], intent[1], intent[2])
		player.update_movement(DT, map)
		g.update(DT)
		label.update(DT)
		var pose: Dictionary = g.debug_pose()
		var got_c: Array = [g.gx, g.gy, g.z, pose["x"], pose["y"], pose["rotation"], pose["alpha"], pose["shadowAlpha"], label.gx,
			label.gy, player.gx, player.gy]
		var got_d: Array = [pose["mode"], pose["visible"], pose["shadow"], g.worn, float(SvRandom.draws)]
		if first_diff < 0:
			var before: int = failures.size()
			_deep(got_d, discrete[step - 1], "step %d discrete" % step)
			_deep(got_c, continuous[step - 1], "step %d continuous" % step, EPS)
			if failures.size() > before:
				first_diff = step
	g.free()
	label.free()
	player.free()
	_end(game)


# ------------------------------------------------------------------ bleach, apron, cast, spots

func test_the_bleach_on_the_four_layers_as_the_ts() -> void:
	var rows: Array = Fixtures.load("story_engine/bleach")
	var game: Game = _begin()
	var k: int = 0
	for curved: bool in [false, true]:
		game.set_world_look("curved" if curved else "flat")
		var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 6, func() -> Array: return [], [])
		scene.set_stage("study")
		var w: World = scene.world
		var layers: Array[Node2D] = [w.map_renderer.root, w.decal_layer, w.stand_layer, w.object_layer]
		var homes: Array = []
		for l: Node2D in layers:
			homes.append([l.get_parent(), l.get_index()])
		var f: StoryEffects.ColorMatrixFilter = scene.effects.bleach_filter
		while k < rows.size() and rows[k][0] == curved:
			var row: Array = rows[k]
			scene.bleach = float(row[1])
			var on: Array = []
			for l: Node2D in layers:
				on.append(scene.effects.bleached(l))
			_deep([curved, scene.bleach, on, Array(f.matrix), f.clip_to_viewport], row, "bleach row %d" % k)
			# The nodes: a bleached layer inside a SubViewport shown by a Sprite2D at its place; else at home.
			for li: int in layers.size():
				var l: Node2D = layers[li]
				var home: Node = homes[li][0]
				var index: int = homes[li][1]
				if scene.effects.bleached(l):
					var vp: Node = l.get_parent()
					var display: Node = vp.get_parent() if vp != null else null
					check(vp is SubViewport and display is Sprite2D and display.get_parent() == home and display.get_index() == index
						and (display as Sprite2D).material == f.material, "row %d: layer %d drawn through the bleach" % [k, li])
				else:
					check(l.get_parent() == home and l.get_index() == index, "row %d: layer %d at home" % [k, li])
			k += 1
		scene.bleach = 0.5
		var w_ref: World = scene.world
		scene.exit()
		check(scene.effects._bleached.is_empty() and scene.effects.bleach_filter.material == null, "exit: the bleach let go")
		_free_world(w_ref)
		_free_scene(scene)
	check_eq(k, rows.size(), "every row")
	game.set_world_look("flat")
	_end(game)


func test_apron_fill_for_every_legend_symbol_as_the_ts() -> void:
	var rows: Array = Fixtures.load("story_engine/apron")
	for row: Array in rows:
		check_eq(float(StoryStage.apron_fill(str(row[0]))), row[1], "the apron of '%s'" % row[0])
	# Through set_stage, as the TS read it: the map renderer's fill.
	var game: Game = _begin()
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["study"]
	var was: String = def.apron
	for row: Array in rows:
		if not (row[0] in ["~", "%", "G", "."]):
			continue
		def.apron = row[0]
		var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 1, func() -> Array: return [], [])
		scene.set_stage("study")
		check_eq(float(scene.world.map_renderer._apron_fill), row[1], "set_stage's apron of '%s'" % row[0])
		var w: World = scene.world
		scene.exit()
		_free_world(w)
		_free_scene(scene)
	def.apron = was
	_end(game)


func test_knighted_costume_dress_and_portraits_as_the_ts() -> void:
	var rows: Array = Fixtures.load("story_engine/cast")
	var game: Game = _begin()
	var keys: Array[String] = ["zampano", "jack", "watson", "santina", "bagnaskiz", "sbrimbrulon", "zampanoKnight", "jackKnight",
		"professor", "doge", "cat"]
	var options: Dictionary = {"default": {}, "plain": {"skin": "plain"}, "dream": {"skin": "dream"},
		"skinKey": {"skinKey": "sbrimbrulon"}}
	for row: Dictionary in rows:
		var state: Dictionary = CampaignRules.new_campaign()
		if row["knight"]:
			(state["abilities"] as Array).append("knight")
		var scene: StoryScene = _scene_of(game, state, int(row["level"]), func() -> Array: return [], [])
		scene.play_as = row["playAs"]
		var before: Array = []
		for key: String in keys:
			before.append(scene.portrait_of(key))
		scene.set_stage("study", options[row["opts"]])
		var portrait: Array = []
		var dress: Array = []
		for key: String in keys:
			portrait.append(scene.portrait_of(key))
			dress.append(scene.dress(key))
		var got: Dictionary = {"level": float(row["level"]), "playAs": scene.play_as, "knight": row["knight"], "opts": row["opts"],
			"skin": scene.player.animator.key, "knighted": scene.knighted, "before": before, "portrait": portrait, "dress": dress,
			"costume": [scene.costume("zampano"), scene.costume("zampanoKnight")]}
		_deep(got, row, "level %s, %s, knight %s, %s" % [row["level"], row["playAs"], row["knight"], row["opts"]])
		var w: World = scene.world
		scene.exit()
		_free_world(w)
		_free_scene(scene)
	_end(game)


func test_exit_landmarks_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("story_engine/landmarks")
	var game: Game = _begin()
	SvRandom.seed(45)
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 2, func() -> Array: return [], [])
	var no_stage: Array = [null]
	_check_errors(func() -> void: no_stage[0] = scene.ensure_exit_landmark({"style": "ivy"}, SvProjection.Vec2.new(1.5, 1.5)),
		[fx["error"]], "no stage")
	check_eq(no_stage[0], float(EnvironmentLandmarks.EXIT_LANDMARK_TOP), "no stage: the TS's top all the same")
	var calls: Array = fx["calls"]
	var stages: Array = fx["stages"]
	var worlds: Array[World] = []
	for k: int in stages.size():
		scene.set_stage("study")
		var w: World = scene.world
		worlds.append(w)
		var rows: Array = []
		for c: Array in calls:
			var def: Dictionary = {"style": c[0]}
			if c[1] != null:
				def["orientation"] = c[1]
			var before: int = w.entities.size()
			var top: float = scene.ensure_exit_landmark(def, SvProjection.Vec2.new(float(c[2]), float(c[3])))
			var added: Array = []
			for e: Entity in w.entities.slice(before):
				var prop: PropEntity = e as PropEntity
				added.append([prop.kind if prop != null else null, _variant_of(prop), e.gx, e.gy, e.depth_bias, e.fadeable])
			rows.append([top, added])
		_deep(rows, stages[k], "stage %d" % k)
	scene.exit()
	for w: World in worlds:
		_free_world(w)
	_free_scene(scene)
	_end(game)


## The exit landmark's variant a prop shows (its texture), or -1.
static func _variant_of(prop: PropEntity) -> float:
	if prop == null:
		return -1.0
	for v: int in EnvironmentLandmarks.EXIT_LANDMARK_VARIANTS:
		if prop.sprite.texture == Textures.textures.get_tex(Manifest.sprite_name("exitLandmark", v)).texture:
			return float(v)
	return -1.0


func test_markers_and_check_spot_as_the_ts() -> void:
	var rows: Array = Fixtures.load("story_engine/spots")
	var game: Game = _begin()
	for row: Dictionary in rows:
		var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 3, func() -> Array: return [], [])
		scene.set_stage(str(row["key"]))
		for m: Array in row["markers"]:
			var q: SvProjection.Vec2 = scene.marker(str(m[0]))
			_deep([m[0], q.x, q.y], m, "%s: marker %s" % [row["key"], m[0]])
		var pt: SvProjection.Vec2 = SvProjection.Vec2.new(3.25, 4.75)
		check(scene.marker(pt) == pt, "a point is its own place")
		var checks: Array = row["checks"]
		for k: int in checks.size():
			var c: Array = checks[k]
			var before: int = logged_errors.size()
			scene.check_spot(SvProjection.Vec2.new(float(c[0]), float(c[1])), "a test spot", float(c[2]))
			var got: Array = logged_errors.slice(before)
			logged_errors.resize(before)
			var want: Array = row["spotErrors"][k]
			check_eq(got.size(), want.size(), "%s: check %d's errors" % [row["key"], k])
			for e: int in mini(got.size(), want.size()):
				check(str(got[e]).contains(str(want[e])), "%s: check %d: %s in %s" % [row["key"], k, want[e], got[e]])
		var w: World = scene.world
		scene.exit()
		_free_world(w)
		_free_scene(scene)
	_end(game)


## `fn` logs one error per text of `want`, in order, each holding it (the logger keeps push_error's text with its place);
## they are taken off the log.
func _check_errors(fn: Callable, want: Array, msg: String) -> void:
	var before: int = logged_errors.size()
	fn.call()
	var got: Array = logged_errors.slice(before)
	logged_errors.resize(before)
	var ok: bool = got.size() == want.size()
	for k: int in mini(got.size(), want.size()):
		ok = ok and str(got[k]).contains(str(want[k]))
	check(ok, "%s: expected the errors %s, got %s" % [msg, str(want), str(got)])


func test_a_missing_marker_an_unknown_actor_and_an_actor_without_a_stage_are_errors() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 1, func() -> Array: return [], [])
	check(scene.marker("3").x == 0.0 and scene.marker("S").y == 0.0, "no stage: (0, 0), no error")
	var made: Array = [null]
	_check_errors(func() -> void: made[0] = scene.add_actor("jack", "jack", "S"), ["addActor without a stage"], "no stage")
	check(made[0] == null, "no actor made")
	scene.set_stage("study")
	var q: Array = [null]
	expect_errors(1, func() -> void: q[0] = scene.marker("9"), "a marker the map lacks")
	check(q[0] is SvProjection.Vec2 and (q[0] as SvProjection.Vec2).x == 0.0 and (q[0] as SvProjection.Vec2).y == 0.0, "(0, 0)")
	var before: int = logged_errors.size()
	scene.marker("9")
	check(str(logged_errors.back()).contains("marker 9 missing on map study"), "the TS's message")
	logged_errors.resize(before)
	expect_errors(1, func() -> void: q[0] = scene.add_actor("jack", "jack", "9"), "an actor at a marker the map lacks")
	check(q[0] == null and scene.actors.is_empty(), "no actor placed (the TS's throw)")
	# A stage started at a marker its map lacks: the TS's throw stops setStage once the world is built (one error, he
	# stays at the map's start).
	var w0: World = scene.world
	_check_errors(func() -> void: q[0] = scene.set_stage("study", {"at": "9", "face": "N"}),
		["marker 9 missing on map study"], "a stage start the map lacks")
	var start: SvProjection.Vec2 = scene.marker("S")
	check(q[0] == scene.world and scene.player.gx == start.x and scene.player.gy == start.y, "the world built, he at S")
	_free_world(w0)
	_check_errors(func() -> void: q[0] = scene.actor("nobody"), ["no actor nobody"], "an unknown actor")
	check(q[0] == null, "null")
	var w: World = scene.world
	scene.exit()
	_free_world(w)
	_free_scene(scene)
	_end(game)


# ------------------------------------------------------------------ layers, stages, exit

func test_set_stage_builds_the_layers_and_a_second_stage_replaces_the_first() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 3, func() -> Array: return [], [])
	check(scene.root.get_children() == [scene.stage_layer, scene.game_layer, scene.ui_layer], "the scene's three layers")
	check(scene.ui_layer.get_children() == [scene.screen_overlay, scene.showcase, scene.controls.root, scene.hud.root,
		scene.dialogue.root, scene.cards.root], "the ui layer's children in the TS's order")
	check(scene.kind == "StoryScene" and scene.pauses_below, "kind, pauses_below")
	var w1: World = scene.set_stage("venice", {"at": "5", "face": "SW"})
	check(scene.world == w1 and scene.map_key == "venice", "the world and its key")
	check(w1.root.get_parent() == scene.stage_layer, "the world in the stage layer")
	check(scene.world_fx.get_parent() == w1.fx_layer and scene.world_fx.get_children() == [scene.particles, scene.popups],
		"the scene's FX in the world's fx layer")
	check(scene.particles.ground == w1.curve and scene.popups.ground == w1.curve, "the effects on the world's curve")
	var m5: SvProjection.Vec2 = scene.marker("5")
	check(scene.player.gx == m5.x and scene.player.gy == m5.y and scene.player.facing == "SW", "at the marker, facing SW")
	check(scene.player.animator.key == "zampanoKnight", "the dream's costume by default")
	scene.add_actor("jack", "jack", "6", {"kind": "idle"})
	check(scene.actor("jack").animator.key == "jackKnight", "the cast in armour in the dream")
	scene.visor = 0.5
	scene.fog = 0.4
	scene.visor_style = "bucket"
	scene.bleach = 1
	var w2: World = scene.set_stage("study")
	check(w1.root.is_queued_for_deletion() and w1.root.get_parent() == null, "the first world destroyed")
	check(scene.actors.is_empty(), "its actors gone")
	check(scene.visor == 0.0 and scene.fog == 0.0 and scene.visor_style == "helmet" and scene.bleach == 0.0,
		"the visor, the fog and the bleach reset")
	check(scene.stage_layer.get_children() == [w2.root], "only the new world in the stage layer")
	check(scene.world_fx.get_parent() == w2.fx_layer, "the FX moved over")
	_free_world(w1)
	scene.exit()
	_free_world(w2)
	_free_scene(scene)
	_end(game)


func test_exit_frees_the_scene_its_world_and_its_helpers() -> void:
	var game: Game = _begin()
	var entries: Array = []
	var step: LogStep = LogStep.new("S", 100, entries)
	var steps: Array = [StageStep.new("study"), step]
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 3, func() -> Array: return steps, [])
	steps = []
	scene.enter()
	scene.add_actor("jack", "jack", "1", {"kind": "idle", "face": "player"})
	scene.later(10, func() -> void: entries.append("never"))
	scene.pilot = Autopilot.new()
	for k: int in 3:
		scene.update(DT)
		scene.render(1, DT)
	var w: World = scene.world
	var world_fx: Node2D = scene.world_fx
	var popups: Popups = scene.popups
	var watch: WeakRef = weakref(scene)
	var stage_ref: WeakRef = weakref(scene._stage)
	var runner_ref: WeakRef = weakref(scene._runner)
	var effects_ref: WeakRef = weakref(scene.effects)
	var world_ref: WeakRef = weakref(w)
	scene.exit()
	check(entries.back() == ["stop", "S"], "the running step stopped")
	check(world_fx.get_parent() == null and world_fx.is_queued_for_deletion(), "the FX layer out and queued")
	check(popups.is_queued_for_deletion(), "the popups queued")
	check(w.root.is_queued_for_deletion() and w.root.get_parent() == null, "the world's root out and queued")
	check(scene.world == null, "no world")
	check(scene._timers.is_empty(), "the timers dropped")
	check(game.input.override == null, "the autopilot's stick let go")
	var menu: InputTypes.VirtualButton = game.input.buttons.get("menu")
	check(menu == null or not menu.enabled, "the MENU button off")
	_free_world(w)
	w = null
	_free_scene(scene)
	world_fx = null
	popups = null
	step = null
	scene = null
	check(watch.get_ref() == null, "the scene freed once dropped (no reference cycle)")
	check(stage_ref.get_ref() == null and runner_ref.get_ref() == null and effects_ref.get_ref() == null,
		"its stage, runner and effects freed with it")
	check(world_ref.get_ref() == null, "its world freed")
	_end(game)


func test_a_scene_dropped_without_a_stage_or_its_exit_frees_its_nodes() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 1, func() -> Array: return [], [])
	var particles: WeakRef = weakref(scene.particles)
	var popups: WeakRef = weakref(scene.popups)
	var world_fx: WeakRef = weakref(scene.world_fx)
	var root: WeakRef = weakref(scene.root)
	scene = null
	check(particles.get_ref() == null and popups.get_ref() == null and world_fx.get_ref() == null and root.get_ref() == null,
		"the FX layer, the effects and the root freed with the scene")
	_end(game)
