extends TestCase
## Godot-only (DEBUG > STORY UI has no TS test: README D13): godot/src/automation/story_ui_scene.gd, the port of
## scripts/godot/story_ui.ts, on a Game built headless outside the tree (Storage in a scratch folder, the dump's art
## bank), against the TS's (scripts/godot/dump/story_ui_scene.dump.ts: the module's scene made over the booted game,
## resized to the view and entered by hand, stepped as the loop steps it, the schedule's inputs given after their step
## as scripts/godot/ts_shots.mjs gives them; Math.random seeded 1 just before the scene is made and counted, as SvRandom
## counts here):
## - the tables (INPUTS, MOMENTS, FINISHED) are the module's, and the sub-level and chapter what the TS has;
## - the whole timeline upright (200 x 430) and sideways (430 x 200), compared as a trace (README, section 6: the draws
##   and the discrete record exactly at every step, the continuous one within 1e-6): the running step, the queue, the
##   dialogue, the choices, the cards (their texts, colour and dim), the notices, the HUD's objective (shown, its text),
##   the meters, the carried label (its text), the bucket, the showcase (its caption, its picture's size), the stage's
##   map, the figures (their characters, places, animations), the visor, the fog, the camera; every moment's state as
##   ts_shots.mjs checks it (ScreensRunner.story_ui_problem: nothing wrong), and that check of every moment (and of an
##   unknown one) after every step, whichever moment the scene is at (its every message, word for word as the TS's);
##   the hooks (on_finished once, at FINISHED);
## - mount_story_ui (the screens runner's mount): the game's only scene, the draws at the mount as the TS page's, its
##   hooks doing nothing at the end;
## - VisorStep (kind, down to STORY.VISOR.MAX and up to 0, at their rates);
## - the DEBUG menu's STORY UI: the scene over the menu (its rows hidden), MENU (Escape) and the end back to the menu
##   under a glitch, the rows shown again.

const SCRATCH: String = "user://test-storage/story-ui-scene/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const DT: float = 1.0 / 60.0
## The names the dump's `checks` asks the moment check about: every moment, then one it does not know.
const CHECKED: Array[String] = ["line", "line-old-word", "prof", "choice", "choice-picked", "card", "notice", "showcase",
	"visor", "fog", "none"]
## The figures and portraits the scene shows (the dump makes them first).
const CAST: Array[String] = ["zampano", "watson", "confusione", "professor", "bagnaskizMarshal"]

var _bank_was: String = ""


## Hooks writing [name, step] into `fired` (the step read from `clock["at"]`, rule 7).
class Hooks extends StoryHooks:
	var fired: Array
	var clock: Dictionary

	func _init(p_fired: Array, p_clock: Dictionary) -> void:
		fired = p_fired
		clock = p_clock

	func on_finished(_scene: StoryScene) -> void:
		fired.append(["finished", float(clock["at"])])

	func on_menu(_scene: StoryScene) -> void:
		fired.append(["menu", float(clock["at"])])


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


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here, with the scene's root.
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


## `got` against `want` (a decoded fixture value): numbers within `eps` (exactly when 0), the rest equal, arrays and
## dictionaries walked (keys in the same order). "" when they agree, else the first difference.
static func _diff(got: Variant, want: Variant, at: String, eps: float = 0.0) -> String:
	if want is float or want is int:
		if not (got is float or got is int):
			return "%s: expected the number %s, got %s" % [at, str(want), str(got)]
		var a: float = float(got)
		var b: float = float(want)
		var same: bool = (is_nan(a) and is_nan(b)) or (JsNumber.raw(a) == JsNumber.raw(b) if eps == 0.0 else absf(a - b) <= eps or a == b)
		return "" if same else "%s: expected %s (%s), got %s (%s)" % [at, String.num(b, 17), JsNumber.bits(b), String.num(a, 17),
			JsNumber.bits(a)]
	if want is Array:
		if not (got is Array) or (got as Array).size() != (want as Array).size():
			return "%s: expected %s, got %s" % [at, str(want), str(got)]
		for k: int in (want as Array).size():
			var d: String = _diff(got[k], want[k], "%s[%d]" % [at, k], eps)
			if d != "":
				return d
		return ""
	if want is Dictionary:
		if not (got is Dictionary) or (got as Dictionary).keys() != (want as Dictionary).keys():
			return "%s: expected the keys %s, got %s" % [at, str((want as Dictionary).keys()),
				str((got as Dictionary).keys()) if got is Dictionary else str(got)]
		for key: Variant in want:
			var d: String = _diff(got[key], want[key], "%s.%s" % [at, key], eps)
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: expected %s, got %s" % [at, str(want), str(got)]
	return ""


## A failure with `_diff`'s first difference, if any.
func _deep_check(got: Variant, want: Variant, msg: String) -> void:
	var d: String = _diff(got, want, msg)
	if d != "":
		failures.append("%s: %s" % [current, d])


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The dump's discrete record of the scene now (see story_ui_scene.dump.ts).
static func _discrete(scene: StoryScene, fired: Array) -> Array:
	var cur: Step = scene.current
	var kind: Variant = null
	if cur != null:
		kind = "ResumeStep/%s" % (cur as Step.ResumeStep).inner.kind if cur is Step.ResumeStep else cur.kind
	var box: DialogueBox = scene.dialogue
	var cards: CardLayer = scene.cards
	var w: World = scene.world
	var pl: Zampano = w.player if w != null else null
	var m: Dictionary = scene.state["meters"]
	var buttons: Array = []
	for b: DialogueBox.ChoiceButton in box._choice_list.buttons:
		buttons.append([_text_of(b._text), b.locked])
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append([n.words, n._text.visible])
	var labels: Variant = null
	var gears: Variant = null
	if w != null:
		var n_labels: int = 0
		var g_list: Array = []
		for e: Entity in w.entities:
			if e is CarriedLabel:
				n_labels += 1
			if e is HeadGear:
				var g: HeadGear = e
				g_list.append([g.kind, g.worn, g._mode])
		labels = float(n_labels)
		gears = g_list
	var actors: Array = []
	for a: Actor in scene.actors.values():
		actors.append([a.label, a.animator.anim if a.animator != null else null, a.animator.dir if a.animator != null else null])
	var shown: Dictionary = cards._shown if cards._shown != null else {}
	var captions: Variant = null
	if w != null:
		var c_list: Array = []
		for e: Entity in w.entities:
			if e is CarriedLabel:
				c_list.append(_text_of((e as CarriedLabel).caption))
		captions = c_list
	var sc: Showcase = scene.showcase
	var keys: Array = []
	for a: Actor in scene.actors.values():
		keys.append(a.animator.key if a.animator != null else null)
	return [
		kind,
		float(scene._runner.queue.size()),
		scene._runner.finished,
		[box.visible, _text_of(box._speaker_text), box._full, box.typing, buttons],
		[cards.visible, shown.get("big") if cards._shown != null else null, cards.tap.visible],
		notices,
		scene.hud._objective_shown,
		[m["sentiment"], m["supervillained"], m["grace"], m["standing"]],
		labels,
		gears,
		scene.visor_style,
		scene.showcase.visible,
		[pl.animator.anim, pl.facing] if pl != null else null,
		actors,
		float(fired.size()),
		scene.map_key,
		pl.animator.key if pl != null else null,
		[shown["small"], shown["color"], shown["dim"], shown["above"]] if cards._shown != null else null,
		_text_of(scene.hud._objective),
		captions,
		[_text_of(sc._caption), float(sc._picture_tex.texture.get_width()), float(sc._picture_tex.texture.get_height())]
			if sc.visible else null,
		keys,
	]


## The dump's continuous record of the scene now.
static func _continuous(scene: StoryScene) -> Array:
	var w: World = scene.world
	var out: Array = [scene.dialogue._shown, scene.visor, scene.fog, scene.showcase.alpha]
	if w != null:
		out.append_array([w.camera.x, w.camera.y])
	if w != null and w.player != null:
		out.append_array([w.player.gx, w.player.gy])
	for a: Actor in scene.actors.values():
		out.append_array([a.gx, a.gy])
	for n: NoticeStack.Notice in scene._notices.items:
		out.append(n._text.modulate.a)
	return out


## The dump's `checks` row now: the moment check of every name of CHECKED.
static func _checks(scene: StoryScene) -> Array:
	var out: Array = []
	for m: String in CHECKED:
		out.append(ScreensRunner.story_ui_problem(scene, m))
	return out


## The record of a [[step, row]] list of changes at `step`: the last change at or before it.
static func _at(changes: Array, step: int, from: int) -> int:
	var k: int = from
	while k + 1 < changes.size() and int((changes[k + 1] as Array)[0]) <= step:
		k += 1
	return k


# ------------------------------------------------------------------ the module's tables

func test_the_tables_and_the_sub_level_are_the_modules() -> void:
	var fx: Dictionary = Fixtures.load("story_ui_scene/run_upright")
	_deep_check(StoryUiScene.INPUTS, fx["inputs"], "INPUTS")
	_deep_check(StoryUiScene.MOMENTS, fx["moments"], "MOMENTS")
	check_eq(StoryUiScene.FINISHED, int(fx["finished"]), "FINISHED")
	var keys: Array = StoryUiScene.MOMENTS.keys()
	check_eq(keys, ["line", "line-old-word", "prof", "choice", "choice-picked", "card", "notice", "showcase", "visor",
		"fog"], "the moments in step order (ts_shots.mjs checks the same list)")
	# The sub-level and its chapter (the HUD's "UI STORY UI"; level 1, not the dream).
	var sub: CampaignTypes.SubLevelDef = StoryUiScene.SUB
	check_eq([sub.id, sub.title, sub.happens, sub.source, sub.green_zone], ["UI", "STORY UI", "", "", 0], "the sub-level")
	var ch: CampaignTypes.ChapterDef = StoryUiScene.CHAPTER
	check_eq([ch.number, ch.title, ch.intro, ch.cast, ch.theme, ch.music, ch.professor, ch.menu_title, ch.raiders],
		[1, "STORY UI", "", "", "greenzone", "greenzone", {"text": ""}, null, null], "the chapter")
	check_eq(ch.sub_levels.size(), 1, "one sub-level")
	check(ch.sub_levels[0] == sub, "the chapter's sub-level is SUB")
	# A fresh script every time (24 steps: the header's list), the kinds as the TS's constructor names.
	var a: Array = sub.script_fn.call()
	var b: Array = sub.script_fn.call()
	check_eq(a.size(), 24, "24 steps")
	check(a[1] != b[1], "a fresh list every time")
	var kinds: Array = []
	for s: Step in a:
		kinds.append(s.kind)
	check_eq(kinds, ["Object", "SayStep", "SayStep", "SayStep", "AskStep", "CardStep", "CardStep", "Object", "Object",
		"Object", "Object", "Object", "Object", "Object", "Object", "VisorStep", "Object", "VisorStep", "Object", "Object",
		"Object", "Object", "Object", "Object"], "the kinds")


# ------------------------------------------------------------------ the timeline

func test_the_timeline_upright_as_the_ts() -> void:
	_run("upright", false)


func test_the_timeline_sideways_as_the_ts() -> void:
	_run("sideways", true)


func _run(view_name: String, sideways: bool) -> void:
	var fx: Dictionary = Fixtures.load("story_ui_scene/run_" + view_name)
	var game: Game = _begin(str(fx["bank"]))
	var speed_was: String = game.settings.text_speed
	game.settings.text_speed = "normal"
	game.input.clear_pending()
	game.input.consume_taps()
	game.input.consume_presses()
	SvRandom.seed(float(fx["seed"]))
	var fired: Array = []
	var clock: Dictionary = {"at": 0}
	var scene: StoryScene = StoryUiScene.story_ui_scene(game, Hooks.new(fired, clock))
	var view: Array = fx["view"]
	scene.resize(float(view[0]), float(view[1]))
	scene.enter()
	var draws: Array = fx["draws"]
	var discrete: Array = fx["discrete"]
	var continuous: Array = fx["continuous"]
	var checks: Array = fx["checks"]
	var steps: int = int(fx["steps"])
	check_eq(draws.size(), steps + 1, "the draws' records")
	var kd: int = 0
	var kc: int = 0
	var kk: int = 0
	var diff: String = ""
	var problems: Array = []
	var finished_at: Variant = null
	for at: int in range(0, steps + 1):
		clock["at"] = at
		if at > 0:
			game.input.update(DT)
			scene.update(DT)
			scene.render(1, DT)
		if diff == "":
			diff = _diff(float(SvRandom.draws), draws[at], "step %d draws" % at)
		if diff == "":
			kd = _at(discrete, at, kd)
			diff = _diff(_discrete(scene, fired), (discrete[kd] as Array)[1], "step %d discrete" % at)
		if diff == "":
			kc = _at(continuous, at, kc)
			diff = _diff(_continuous(scene), (continuous[kc] as Array)[1], "step %d continuous" % at, EPS)
		if diff == "":
			kk = _at(checks, at, kk)
			diff = _diff(_checks(scene), (checks[kk] as Array)[1], "step %d checks" % at)
		if at == 0:
			continue
		if finished_at == null and scene._runner.finished:
			finished_at = float(at)
		for moment: String in StoryUiScene.MOMENTS:
			if StoryUiScene.MOMENTS[moment] == at:
				problems.append([moment, ScreensRunner.story_ui_problem(scene, moment)])
		for input: Dictionary in StoryUiScene.INPUTS:
			if int(input["step"]) == at:
				ScreensRunner.story_ui_input(game, input, sideways)
	if diff != "":
		failures.append("%s: %s" % [current, diff])
	_deep_check(problems, fx["problems"], "the moments' problems")
	_deep_check(fired, fx["fired"], "the hooks")
	_deep_check(finished_at, fx["finishedAt"], "finished at")
	check_eq(finished_at, float(StoryUiScene.FINISHED), "the script ends at FINISHED")
	scene.exit()
	game.settings.text_speed = speed_was
	game.input.clear_pending()
	game.input.consume_taps()
	game.input.consume_presses()
	_free_scene(scene)
	_end(game)


# ------------------------------------------------------------------ mount_story_ui (the screens' mount)

func test_mount_story_ui_makes_it_the_game_s_only_scene_with_hooks_that_do_nothing() -> void:
	var fx: Dictionary = Fixtures.load("story_ui_scene/run_upright")
	var game: Game = _begin()
	var menu: DebugMenuScene = DebugMenuScene.new(game)
	game.scenes.replace_all(menu)
	SvRandom.seed(float(fx["seed"]))
	var scene: StoryScene = StoryUiScene.mount_story_ui(game)
	check_eq(game.scenes.all.size(), 1, "the game's only scene (the stack replaced)")
	check(game.scenes.top == scene, "the story scene on top")
	check_eq(scene.sub.id, "UI", "the STORY UI sub-level")
	check_eq(scene.chapter.number, 1, "level 1")
	# The stream as the TS page's (ts_shots.mjs: seeded, no draw before the mount): the dump's draws after it.
	check_eq(float(SvRandom.draws), float((fx["draws"] as Array)[0]), "the draws at the mount")
	# Played to its end: the hooks do nothing (no glitch, nothing popped), the scene stays on top.
	var at: int = 0
	for input: Dictionary in StoryUiScene.INPUTS:
		game.loop.step_now(int(input["step"]) - at)
		at = int(input["step"])
		ScreensRunner.story_ui_input(game, input, false)
	game.loop.step_now(StoryUiScene.FINISHED - at)
	check(bool(scene.debug_state()["finished"]), "the script ended")
	game.loop.step_now(60)
	check(not game.transition.busy, "no glitch")
	check(game.scenes.top == scene and game.scenes.all.size() == 1, "still the only scene")
	game.scenes.pop()
	_free_scene(scene)
	if is_instance_valid(menu.root):
		menu.root.free()
	_end(game)


# ------------------------------------------------------------------ VisorStep

func test_the_visor_step_goes_down_and_up_at_its_rates() -> void:
	var game: Game = _begin()
	var fired: Array = []
	var scene: StoryScene = StoryUiScene.story_ui_scene(game, Hooks.new(fired, {"at": 0}))
	scene.resize(200, 430)
	const V := Config.STORY.VISOR
	var down: StoryUiScene.VisorStep = StoryUiScene.VisorStep.new(true)
	check_eq(down.kind, "VisorStep", "its kind")
	check_eq(down.play, "", "no play time (not a walk)")
	down.start(scene)
	var n: int = 0
	var status: String = "running"
	while status == "running" and n < 100:
		status = down.update(DT, scene)
		n += 1
		if status == "running":
			check(scene.visor < V.MAX, "below MAX while running")
	check_eq(n, 22, "down in 22 steps (0.04 a step, the last one clamped)")
	check_bits(scene.visor, V.MAX, "at MAX")
	var up: StoryUiScene.VisorStep = StoryUiScene.VisorStep.new(false)
	n = 0
	status = "running"
	while status == "running" and n < 100:
		status = up.update(DT, scene)
		n += 1
	check_eq(n, 35, "up in 35 steps (0.025 a step, the last one clamped at 0)")
	check_bits(scene.visor, 0.0, "at 0")
	# From MAX down again: done at once, the visor stays at MAX.
	scene.visor = V.MAX
	check_eq(StoryUiScene.VisorStep.new(true).update(DT, scene), "done", "already down")
	check_bits(scene.visor, V.MAX)
	_free_scene(scene)
	_end(game)


# ------------------------------------------------------------------ the DEBUG menu's STORY UI

func test_the_debug_menu_opens_it_and_comes_back_on_menu_and_at_the_end() -> void:
	var game: Game = _begin()
	var menu: DebugMenuScene = DebugMenuScene.new(game)
	game.scenes.replace_all(menu)
	menu.actions["story_ui"].call()
	var scene: StoryScene = game.scenes.top as StoryScene
	check(scene != null, "STORY UI opens a story scene (%s)" % game.scenes.top.kind)
	check(not menu.root.visible, "the menu's rows hidden under it")
	check_eq(scene.sub.id, "UI", "the STORY UI sub-level")
	check_eq(scene.dialogue.visible, false, "nothing said yet")
	# MENU (Escape): back to the menu under a glitch.
	game.input.trigger("menu")
	game.loop.step_now(1)
	check(game.transition.busy, "a glitch")
	for k: int in 120:
		game.loop.step_now(1)
	check(game.scenes.top == menu, "back to the DEBUG menu (%s)" % game.scenes.top.kind)
	check(menu.root.visible, "its rows shown again")
	_free_scene(scene)
	# Again, played to the end: back to the menu.
	menu.actions["story_ui"].call()
	scene = game.scenes.top as StoryScene
	check(scene != null, "STORY UI opens again")
	var at: int = 0
	for input: Dictionary in StoryUiScene.INPUTS:
		game.loop.step_now(int(input["step"]) - at)
		at = int(input["step"])
		ScreensRunner.story_ui_input(game, input, false)
	game.loop.step_now(StoryUiScene.FINISHED - at)
	check(bool(scene.debug_state()["finished"]), "the script ended")
	check(game.transition.busy, "a glitch at the end")
	for k: int in 120:
		game.loop.step_now(1)
	check(game.scenes.top == menu, "back to the DEBUG menu at the end (%s)" % game.scenes.top.kind)
	check(menu.root.visible, "its rows shown again")
	_free_scene(scene)
	game.scenes.pop()
	menu.root.free()
	_end(game)
