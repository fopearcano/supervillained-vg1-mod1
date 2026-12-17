## Port of tests/pauseMenus.test.ts
extends TestCase
## The describe blocks "the Green Zone walk's pause" (PauseScene, godot/src/ui/screens/pause_scene.gd), "RESTART and
## SKIP SCENE ask first (confirmOver)" (ConfirmOver.confirm_over over a pause menu on a scene stack) and "CONTROLS"
## (ControlsScene and its help) of tests/pauseMenus.test.ts, each it() as a test_* method. The TS mocks PIXI and
## PixelText; here the menus are built whole on a Game made headless outside the tree (as test_screens.gd does: Storage
## in a scratch folder), and the TS's fake game (`{ scenes, input, audio }`) is that Game with a scene stack of the
## test's own on a layer of its own (as the TS's SceneManager, no on_change) and a fresh SvInput.
## The block "the story pause" (StoryPauseScene, phase 09) builds the story's pause menu the same way.

const SCRATCH: String = "user://test-storage/pause-menus/"
const DT: float = 1.0 / 60.0


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	return Game.new()


func _end(game: Game) -> void:
	game.free()
	Game.window_override = Vector2i.ZERO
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


## A menu scene's rows (its Menu), as the player reads them: [label, action] each.
static func _rows(menu: Menu) -> Array[Array]:
	var out: Array[Array] = []
	for r: SvMenuButton in menu.rows:
		var label: Variant = r.item.label
		out.append([(label as Callable).call() if label is Callable else str(label), r.item.action])
	return out


static func _labels(menu: Menu) -> Array[String]:
	var out: Array[String] = []
	for r: Array in _rows(menu):
		out.append(r[0])
	return out


## The sound rows' actions (the TS `sound`).
static func _sound() -> Dictionary:
	var noop: Callable = func() -> void: pass
	return {
		"toggle_sound": noop,
		"muted": func() -> bool: return false,
		"music": func() -> float: return 0.7,
		"cycle_music": noop,
		"sounds": func() -> float: return 0.7,
		"cycle_sounds": noop,
	}


## The TS `walkPause(skip?, controls = () => {}, on = game)`: an empty Callable is the TS's undefined skip.
static func _walk_pause(game: Game, skip: Callable = Callable(), controls: Callable = Callable()) -> PauseScene:
	var noop: Callable = func() -> void: pass
	var actions: Dictionary = _sound()
	actions.merge({"resume": noop, "restart": noop, "quit": noop, "controls": controls if not controls.is_null() else noop,
		"skip": skip})
	return PauseScene.new(game, actions)

# --- describe("the Green Zone walk's pause") ---------------------------------------------------------------------------

func test_outside_the_story_no_skip_scene_given_resume_restart_the_sound_rows_controls_quit_to_title() -> void:
	var game: Game = _begin()
	var pause: PauseScene = _walk_pause(game)
	check_eq(pause.kind, "PauseScene")
	check_eq(_labels(pause.menu), ["RESUME", "RESTART", "SOUND: ON", "MUSIC: 70%", "SOUNDS: 70%", "CONTROLS",
		"QUIT TO TITLE"] as Array[String])
	# Absent (the TS's undefined) is the same as an empty Callable.
	var noop: Callable = func() -> void: pass
	var actions: Dictionary = _sound()
	actions.merge({"resume": noop, "restart": noop, "quit": noop, "controls": noop})
	var without: PauseScene = PauseScene.new(game, actions)
	check_eq(without.menu.count, 7, "no skip key: no SKIP SCENE row")
	pause.root.free()
	without.root.free()
	_end(game)


func test_as_the_story_s_1_0_skip_scene_after_restart_and_it_runs_the_skip_it_was_given() -> void:
	var game: Game = _begin()
	var skipped: Array[int] = [0]
	var pause: PauseScene = _walk_pause(game, func() -> void: skipped[0] += 1)
	var r: Array[Array] = _rows(pause.menu)
	var labels: Array[String] = []
	for x: Array in r:
		labels.append(x[0])
	check_eq(labels, ["RESUME", "RESTART", "SKIP SCENE", "SOUND: ON", "MUSIC: 70%", "SOUNDS: 70%", "CONTROLS",
		"QUIT TO TITLE"] as Array[String])
	(r[2][1] as Callable).call()
	check_eq(skipped[0], 1, "the skip ran once")
	pause.root.free()
	_end(game)


func test_controls_runs_the_controls_action_it_was_given_the_flow_opens_the_controls_screen() -> void:
	var game: Game = _begin()
	var opened: Array[int] = [0]
	var pause: PauseScene = _walk_pause(game, Callable(), func() -> void: opened[0] += 1)
	for x: Array in _rows(pause.menu):
		if x[0] == "CONTROLS":
			(x[1] as Callable).call()
	check_eq(opened[0], 1, "the controls action ran once")
	pause.root.free()
	_end(game)

# --- describe('the story pause') (StoryPauseScene, godot/src/ui/screens/story/story_pause_scene.gd) ----------------

## The TS `storyPause(skip?)`: an empty Callable is the TS's undefined skip.
static func _story_pause(game: Game, skip: Callable = Callable()) -> StoryPauseScene:
	var noop: Callable = func() -> void: pass
	return StoryPauseScene.new(game, {
		"resume": noop,
		"restart": noop,
		"book": noop,
		"sound": noop,
		"muted": func() -> bool: return false,
		"text_speed": noop,
		"text_speed_label": func() -> String: return "NORMAL",
		"controls": noop,
		"menu": noop,
		"skip": skip,
	})


func test_with_skip_scene_dev_skip_scene_on_the_order_the_scripts_rely_on() -> void:
	var game: Game = _begin()
	var pause: StoryPauseScene = _story_pause(game, func() -> void: pass)
	check_eq(pause.kind, "StoryPauseScene")
	check_eq(_labels(pause.menu), ["RESUME", "RESTART SCENE", "SKIP SCENE", "WONDERS BOOK", "SOUND: ON", "TEXT: NORMAL",
		"CONTROLS", "QUIT TO TITLE"] as Array[String])
	pause.root.free()
	_end(game)


func test_without_it_the_final_release_no_skip_scene_row() -> void:
	var game: Game = _begin()
	var pause: StoryPauseScene = _story_pause(game)
	check_eq(_labels(pause.menu), ["RESUME", "RESTART SCENE", "WONDERS BOOK", "SOUND: ON", "TEXT: NORMAL", "CONTROLS",
		"QUIT TO TITLE"] as Array[String])
	pause.root.free()
	_end(game)

# --- describe('RESTART and SKIP SCENE ask first (confirmOver)') --------------------------------------------------------

## A pause menu on a scene stack, with the parts of the Game the question uses (the TS `paused()`): the Game's
## `scenes` is a SceneManager of the test's own (216 x 400, no on_change, as the TS's), its `input` a fresh SvInput.
class Paused:
	extends RefCounted
	var game: Game
	var layer: Node2D = Node2D.new()
	var scenes: SvScene.SceneManager
	var input: SvInput = SvInput.new()
	var menu: PauseScene
	var yes: Array[int] = [0]
	## Every root the stack held (the manager queue_frees them; the test runner never flushes the queue).
	var roots: Array[Node2D] = []

	## `make_menu` builds the pause menu on the game once its stack and input are in place.
	func _init(p_game: Game, make_menu: Callable) -> void:
		game = p_game
		scenes = SvScene.SceneManager.new(layer, 216.0, 400.0)
		game.scenes = scenes
		game.input = input
		menu = make_menu.call(game)
		scenes.push(menu)
		roots.append(menu.root)

	## A step of the game: the input's clock, then the scene on top.
	func step(dt: float = 1.0 / 60.0) -> void:
		input.update(dt)
		scenes.update(dt)

	func ask() -> void:
		var counter: Array[int] = yes
		ConfirmOver.confirm_over(game, menu, ConfirmOver.Question.new("RESTART?", "THE WALK STARTS OVER."),
			func() -> void: counter[0] += 1)
		roots.append(scenes.top.root)
		# The question ignores presses for its first quarter second.
		for k: int in 20:
			step()

	## Frees every root and the layer (the Game is freed by the test).
	func free_all() -> void:
		while scenes.top != null:
			scenes.pop()
		for r: Node2D in roots:
			if is_instance_valid(r):
				r.free()
		layer.free()


func test_opens_the_question_over_the_hidden_menu_no_the_safe_answer_selected() -> void:
	var game: Game = _begin()
	var p: Paused = Paused.new(game, func(g: Game) -> PauseScene: return _walk_pause(g))
	p.ask()
	check(p.scenes.top is ConfirmScene, "the question on top")
	check_eq(p.menu.root.visible, false, "the menu hidden")
	check_bits((p.scenes.top as ConfirmScene).menu.selected, 1, "NO selected")
	p.free_all()
	_end(game)


func test_confirm_on_the_first_answer_escape_back_and_the_back_button_all_say_no_the_menu_again_nothing_run() -> void:
	var game: Game = _begin()
	var p: Paused = Paused.new(game, func(g: Game) -> PauseScene: return _walk_pause(g))
	var nos: Array[Callable] = [
		func() -> void: p.input.trigger("confirm"),
		func() -> void: p.input.trigger("back"),
		func() -> void: p.scenes.top.back(),
	]
	for k: int in nos.size():
		p.ask()
		nos[k].call()
		p.step()
		check(p.scenes.top == p.menu, "%d: the menu on top again" % k)
		check_eq(p.menu.root.visible, true, "%d: the menu shown again" % k)
	check_eq(p.yes[0], 0, "nothing run")
	nos.clear()
	p.free_all()
	_end(game)


func test_up_to_yes_and_confirm_runs_the_action_once() -> void:
	var game: Game = _begin()
	var p: Paused = Paused.new(game, func(g: Game) -> PauseScene: return _walk_pause(g))
	p.ask()
	p.input.trigger("up")
	p.input.trigger("confirm")
	p.step()
	check_eq(p.yes[0], 1, "YES ran once")
	p.free_all()
	_end(game)

# --- describe('CONTROLS') ------------------------------------------------------------------------------------------

static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


## The screen over a game whose settings it changes (update_settings), with the full game's defaults.
static func _controls(game: Game, scope: String = "story") -> ControlsScene:
	game.settings.controls = Settings.default_controls()
	game.input.apply_controls(game.settings.controls)
	return ControlsScene.new(game, func() -> void: pass, scope)


func test_the_full_game_s_the_story_s_every_control_the_knight_s_sword_and_shield_and_the_switcher_included() -> void:
	var game: Game = _begin()
	var scene: ControlsScene = _controls(game)
	check_eq(_labels(scene.menu), [
		"SWIPE UP: SWORD",
		"SWIPE DOWN: SHIELD",
		"DOUBLE TAP: BARK",
		"RUN: PUSH STICK",
		"SWITCHER: ON",
		"BUTTONS: RIGHT HAND",
		"DEFAULTS",
		"BACK",
	] as Array[String])
	check(_text_of(scene.help).contains("SWORD AND SHIELD ONCE HE IS A KNIGHT"), "the help names the knight's arms")
	scene.root.free()
	_end(game)


func test_the_walk_s_alone_the_test_edition_no_sword_shield_or_switcher_in_the_rows_or_the_help() -> void:
	var game: Game = _begin()
	var scene: ControlsScene = _controls(game, "walk")
	var r: Array[Array] = _rows(scene.menu)
	var labels: Array[String] = []
	for x: Array in r:
		labels.append(x[0])
	check_eq(labels, ["SWIPE UP: OFF", "SWIPE DOWN: OFF", "DOUBLE TAP: BARK", "RUN: PUSH STICK", "BUTTONS: RIGHT HAND",
		"DEFAULTS", "BACK"] as Array[String])
	var help: String = _text_of(scene.help)
	var regex: RegEx = RegEx.create_from_string("SWORD|SHIELD|SWITCH|KNIGHT")
	check(regex.search(help) == null, "no SWORD, SHIELD, SWITCH or KNIGHT in the help: %s" % help)
	check(help.contains("SPACE PEE"), "the walk's keys")
	# SWIPE UP cycles through what the walk does: ACTION BUTTON, BARK, RUN ON/OFF, OFF.
	var seen: Array[String] = []
	for k: int in 4:
		(r[0][1] as Callable).call()
		seen.append(game.settings.controls.swipe_up)
	check_eq(seen, ["action", "bark", "run", "off"] as Array[String])
	scene.root.free()
	_end(game)


func test_the_help_keeps_its_upright_wording_held_sideways_in_a_narrow_column_one_key_a_line() -> void:
	# Upright (no width) and wherever every pair fits: two keys a line, as it always read.
	check_eq(ControlsScene.controls_help("story"),
		"GESTURES: ON THE BUTTON SIDE, ABOVE THE BUTTONS. SWORD AND SHIELD ONCE HE IS A KNIGHT.\n\nKEYS: J ACTION   B BARK\nU SWORD   I SHIELD (HOLD)\nQ SWITCH   K RUN")
	check_eq(ControlsScene.controls_help("walk"),
		"GESTURES: ON THE BUTTON SIDE, ABOVE THE BUTTONS.\n\nKEYS: J ACTION   B BARK\nSPACE PEE   K RUN")
	check_eq(ControlsScene.controls_help("story", 26), ControlsScene.controls_help("story"))
	# The tablet's column (17 characters): "I SHIELD (HOLD)" whole on its line, no pair split by the wrap.
	for scope: String in ["story", "walk"]:
		var keys: PackedStringArray = ControlsScene.controls_help(scope, 17).split("\n\n")[1].split("\n")
		check_eq(keys[0], "KEYS:", scope)
		for line: String in keys:
			check(line.length() <= 17, "%s: %s" % [scope, line])
		var rest: Array[String] = []
		for k: int in range(1, keys.size()):
			rest.append(keys[k])
		var want: Array[String] = ["J ACTION", "B BARK", "SPACE PEE", "K RUN"]
		if scope == "story":
			want = ["J ACTION", "B BARK", "U SWORD", "I SHIELD (HOLD)", "Q SWITCH", "K RUN"]
		check_eq(rest, want, scope)
