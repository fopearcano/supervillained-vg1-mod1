extends TestCase
## Godot-only (no TS test drives these screens: they need a page): the first screens' behaviour as the TS has it, on a
## Game built headless outside the tree (as test_game.gd does; Storage in a scratch folder). The scenes are updated
## directly, one fixed step (1/60 s) at a time, their input queued with `trigger` and `push_tap`:
## - OptionsScene, ControlsScene and ConfirmScene take a tap only when its finger went down more than a double tap's 0.32 s
##   after they came, or came back, on top (the two pauses: after they came back; Overlay.TapGuard, 2026-12-28; the TS kept an earlier one and
##   picked with it at 0.25 s): a double tap never answers the question its first tap opened.
## - OptionsScene (src/ui/screens/optionsScene.ts): Escape ("back") does what Android Back does, BACK's action; "menu"
##   is not its key; no pick for its first 0.25 s; a row's action redraws the labels (the sound rows, ART, LANDSCAPE,
##   and the story's rows whose label is a function); held sideways in columns, left and right step across them.
## - ControlsScene (controlsScene.ts): "menu" and "back" both leave; no pick for its first 0.25 s; a row changes the
##   controls through game.update_settings (applied to the input, saved through Storage); DEFAULTS restores them; the
##   walk's scope has no SWITCHER and shows a SWORD binding as OFF.
## - ConfirmScene (confirmScene.ts): NO is selected first; no pick for its first 0.25 s; Back and Escape say NO.
## - GoodbyeScene (goodbyeScene.ts): a tap, a continue key or Back leaves, after 0.5 s only (a tap made sooner waits in
##   the queue, as in the TS, whose test short-circuits before reading the taps).

const SCRATCH: String = "user://test-storage/screens/"
const DT: float = 1.0 / 60.0


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	return Game.new()


func _end(game: Game, scenes: Array[Overlay]) -> void:
	for s: Overlay in scenes:
		s.root.free()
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


static func _steps(scene: SvScene, n: int) -> void:
	for k: int in n:
		scene.update(DT)


static func _label(menu: Menu, k: int) -> String:
	var out: String = ""
	for span: Dictionary in menu.rows[k].text.content:
		out += str(span["text"])
	return out


## Taps the middle of a menu's row k.
static func _tap_row(input: SvInput, menu: Menu, k: int) -> void:
	var r: Depth.Rect = menu.row_rect(k)
	input.push_tap(r.x + r.w / 2, r.y + r.h / 2)


## OPTIONS' actions over a state (the edition's rows, or the full game's with `story`): every call counted in `log`.
static func _options_actions(state: Dictionary, log_calls: Array[String], story: bool) -> Dictionary:
	var note: Callable = func(what: String) -> Callable:
		return func() -> void: log_calls.append(what)
	var a: Dictionary = {
		"toggle_sound": func() -> void:
			state["muted"] = not state["muted"]
			log_calls.append("toggle_sound"),
		"muted": func() -> bool: return state["muted"],
		"music": func() -> float: return state["music"],
		"cycle_music": func() -> void:
			state["music"] = Settings.next_level(state["music"])
			log_calls.append("cycle_music"),
		"sounds": func() -> float: return 0.7,
		"cycle_sounds": note.call("cycle_sounds"),
		"controls": note.call("controls"),
		"new_art": func() -> bool: return state["new_art"],
		"toggle_art": func() -> void:
			state["new_art"] = not state["new_art"]
			log_calls.append("toggle_art"),
		"world_look": func() -> String: return state["world"],
		"cycle_world": func() -> void:
			state["world"] = Settings.next_world_look(state["world"])
			log_calls.append("cycle_world"),
		"landscape": func() -> bool: return state["landscape"],
		"toggle_landscape": func() -> void:
			state["landscape"] = not state["landscape"]
			log_calls.append("toggle_landscape"),
		"back": note.call("back"),
	}
	if story:
		var difficulty: Array[Menu.MenuItem] = [
			Menu.item(func() -> String: return "DIFFICULTY %s" % str(state["difficulty"]).to_upper(), func() -> void:
				state["difficulty"] = Settings.next_difficulty(state["difficulty"])
				log_calls.append("cycle_difficulty"), Retro.C.orange),
		]
		var screens: Array[Menu.MenuItem] = [Menu.item("LEVELS (REPLAY)", note.call("levels"), Retro.C.yellow)]
		a["settings"] = difficulty
		a["screens"] = screens
	return a

# --- OPTIONS -------------------------------------------------------------------------------------------------------

func test_options_escape_and_android_back_do_what_back_does_menu_is_not_its_key() -> void:
	var game: Game = _begin()
	var calls: Array[String] = []
	var state: Dictionary = {"muted": false, "music": 0.7, "new_art": true, "world": "flat", "landscape": true}
	var options: OptionsScene = OptionsScene.new(game, _options_actions(state, calls, false))
	options.resize(game.width, game.height)
	check_eq(options.kind, "OptionsScene")
	check(options.pauses_below, "pauses the scenes below")
	check_eq(options.menu.count, 8, "the edition's eight rows")
	game.input.trigger("menu")
	_steps(options, 1)
	check_eq(calls, [] as Array[String], "menu does nothing on OPTIONS")
	check(game.input.consume("menu"), "and stays queued")
	game.input.trigger("back")
	_steps(options, 1)
	check_eq(calls, ["back"] as Array[String], "Escape: BACK")
	options.back()
	check_eq(calls, ["back", "back"] as Array[String], "Android Back: BACK")
	_end(game, [options])


func test_options_ignores_picks_for_its_first_quarter_second() -> void:
	var game: Game = _begin()
	var calls: Array[String] = []
	var state: Dictionary = {"muted": false, "music": 0.7, "new_art": true, "world": "flat", "landscape": true}
	var options: OptionsScene = OptionsScene.new(game, _options_actions(state, calls, false))
	options.resize(game.width, game.height)
	game.input.trigger("confirm")
	_tap_row(game.input, options.menu, 1)
	_steps(options, 15)
	# Fifteen steps of 1/60 add up to 0.24999999999999997: not past 0.25 yet, as in the TS.
	check(options.time <= 0.25, "15 steps: %s s" % JsNumber.to_str(options.time))
	check_eq(calls, [] as Array[String], "nothing picked up to 0.25 s")
	check(game.input.consume("confirm"), "the continue key was left alone")
	check_eq(game.input.consume_taps().size(), 0, "the tap is gone")
	# The 16th step: past 0.25 s (16 / 60), the menu reads its input.
	game.input.trigger("confirm")
	_steps(options, 1)
	check_eq(calls, ["toggle_sound"] as Array[String], "the selection (SOUND) picked")
	_end(game, [options])


func test_a_row_s_action_redraws_the_labels() -> void:
	var game: Game = _begin()
	var calls: Array[String] = []
	var state: Dictionary = {"muted": false, "music": 0.7, "new_art": true, "world": "flat", "landscape": true,
		"difficulty": "knight"}
	var options: OptionsScene = OptionsScene.new(game, _options_actions(state, calls, true))
	options.resize(game.width, game.height)
	var menu: Menu = options.menu
	var labels: Array[String] = []
	for k: int in menu.count:
		labels.append(_label(menu, k))
	check_eq(labels, ["SOUND: ON", "MUSIC: 70%", "SOUNDS: 70%", "DIFFICULTY KNIGHT", "CONTROLS", "LEVELS (REPLAY)",
		"ART: NEW (TEST)", "WORLD: FLAT", "LANDSCAPE: ON", "BACK"] as Array[String])
	_steps(options, 20)
	for k: int in [0, 1, 3, 6, 7, 8]:
		_tap_row(game.input, menu, k)
		_steps(options, 1)
	check_eq(calls, ["toggle_sound", "cycle_music", "cycle_difficulty", "toggle_art", "cycle_world", "toggle_landscape"]
		as Array[String])
	labels = []
	for k: int in menu.count:
		labels.append(_label(menu, k))
	check_eq(labels, ["SOUND: OFF", "MUSIC: 100%", "SOUNDS: 70%", "DIFFICULTY CRUSADER", "CONTROLS", "LEVELS (REPLAY)",
		"ART: CURRENT", "WORLD: CURVED", "LANDSCAPE: OFF", "BACK"] as Array[String])
	# CONTROLS and LEVELS (REPLAY) run their actions as given.
	_tap_row(game.input, menu, 4)
	_steps(options, 1)
	_tap_row(game.input, menu, 5)
	_steps(options, 1)
	check_eq(calls.slice(6), ["controls", "levels"])
	check_eq(OptionsScene.world_label("globe"), "WORLD: GLOBE")
	_end(game, [options])

func test_options_held_sideways_its_rows_in_columns_left_and_right_step_across() -> void:
	var game: Game = _begin()
	var calls: Array[String] = []
	var state: Dictionary = {"muted": false, "music": 0.7, "new_art": true, "world": "flat", "landscape": true,
		"difficulty": "knight"}
	var options: OptionsScene = OptionsScene.new(game, _options_actions(state, calls, true))
	options.resize(430, 200)
	var menu: Menu = options.menu
	check(menu.columns, "ten rows in 160 px: two columns of five")
	_steps(options, 16)
	game.input.trigger("right")
	_steps(options, 1)
	check_bits(menu.selected, 5, "right: the same row of the next column")
	game.input.trigger("down")
	_steps(options, 1)
	check_bits(menu.selected, 6, "down")
	game.input.trigger("left")
	_steps(options, 1)
	check_bits(menu.selected, 1, "left")
	# Upright again: one column, left and right are not the menu's.
	options.resize(200, 430)
	check(not menu.columns, "one column upright")
	game.input.trigger("right")
	_steps(options, 1)
	check_bits(menu.selected, 1, "right does nothing in one column")
	check(game.input.consume("right"), "and stays queued for the screen")
	_end(game, [options])

# --- CONTROLS ------------------------------------------------------------------------------------------------------

func test_controls_menu_and_back_both_leave() -> void:
	var game: Game = _begin()
	var left: Array[int] = [0]
	var controls: ControlsScene = ControlsScene.new(game, func() -> void: left[0] += 1)
	controls.resize(game.width, game.height)
	check_eq(controls.kind, "ControlsScene")
	game.input.trigger("menu")
	_steps(controls, 1)
	check_eq(left[0], 1, "menu leaves")
	game.input.trigger("back")
	_steps(controls, 1)
	check_eq(left[0], 2, "Escape leaves")
	controls.back()
	check_eq(left[0], 3, "Android Back leaves")
	_end(game, [controls])


func test_controls_change_the_settings_saved_and_applied_and_defaults_restores_them() -> void:
	var game: Game = _begin()
	var left: Array[int] = [0]
	var controls: ControlsScene = ControlsScene.new(game, func() -> void: left[0] += 1)
	controls.resize(game.width, game.height)
	var menu: Menu = controls.menu
	check_eq(menu.count, 8, "the story's eight rows")
	check_eq(_label(menu, 0), "SWIPE UP: SWORD")
	# No pick for the first 0.25 s.
	_tap_row(game.input, menu, 0)
	_steps(controls, 15)
	check_eq(game.settings.controls.swipe_up, "sword", "not yet")
	_steps(controls, 5)
	check_eq(game.settings.controls.swipe_up, "sword", "nor later: that tap is gone")
	# SWIPE UP: SWORD -> SHIELD; RUN: PUSH STICK -> HOLD; SWITCHER off; BUTTONS: LEFT HAND.
	for k: int in [0, 3, 4, 5]:
		_tap_row(game.input, menu, k)
		_steps(controls, 1)
	var c: Settings.ControlSettings = game.settings.controls
	check_eq([c.swipe_up, c.run, c.switcher, c.hand], ["shield", "hold", false, "left"], "the settings")
	check_eq(_label(menu, 0), "SWIPE UP: SHIELD")
	check_eq(_label(menu, 3), "RUN: HOLD")
	check_eq(_label(menu, 4), "SWITCHER: OFF")
	check_eq(_label(menu, 5), "BUTTONS: LEFT HAND")
	check_eq(game.input.gesture_actions["swipeUp"], "guard", "applied to the input")
	check(game.input.left_handed, "left hand applied")
	var saved: Dictionary = Storage.get_value("settings", {})
	check_eq(saved.get("controls"), {"swipeUp": "shield", "swipeDown": "shield", "doubleTap": "bark", "run": "hold",
		"switcher": false, "hand": "left"}, "saved")
	# DEFAULTS.
	_tap_row(game.input, menu, 6)
	_steps(controls, 1)
	check_eq(game.settings.controls.to_json(), Settings.DEFAULT_CONTROLS, "the defaults again")
	check_eq((Storage.get_value("settings", {}) as Dictionary).get("controls"), Settings.DEFAULT_CONTROLS, "saved")
	check_eq(_label(menu, 0), "SWIPE UP: SWORD")
	check(not game.input.left_handed, "right hand applied")
	# BACK.
	_tap_row(game.input, menu, 7)
	_steps(controls, 1)
	check_eq(left[0], 1, "BACK leaves")
	_end(game, [controls])


func test_controls_in_the_walk_s_scope() -> void:
	var game: Game = _begin()
	var walk: ControlsScene = ControlsScene.new(game, func() -> void: pass, "walk")
	walk.resize(game.width, game.height)
	var labels: Array[String] = []
	for k: int in walk.menu.count:
		labels.append(_label(walk.menu, k))
	check_eq(labels, ["SWIPE UP: OFF", "SWIPE DOWN: OFF", "DOUBLE TAP: BARK", "RUN: PUSH STICK", "BUTTONS: RIGHT HAND",
		"DEFAULTS", "BACK"] as Array[String], "no SWITCHER; SWORD and SHIELD read OFF")
	_steps(walk, 20)
	_tap_row(game.input, walk.menu, 0)
	_steps(walk, 1)
	check_eq(game.settings.controls.swipe_up, Settings.next_walk_binding("sword"), "the walk's next binding")
	check_eq(_label(walk.menu, 0), "SWIPE UP: %s" % ControlsScene.BINDING_LABEL[Settings.walk_binding(game.settings.controls.swipe_up)])
	_end(game, [walk])

# --- The confirm and the goodbye ---------------------------------------------------------------------------------------

func test_confirm_starts_on_no_and_back_says_no() -> void:
	var game: Game = _begin()
	var said: Array[String] = []
	var confirm: ConfirmScene = ConfirmScene.new(game, "QUIT TO TITLE?", "YOUR PROGRESS IN THIS SCENE IS LOST.",
		{"yes": func() -> void: said.append("yes"), "no": func() -> void: said.append("no"), "yes_label": "QUIT"})
	confirm.resize(game.width, game.height)
	check_eq(confirm.kind, "ConfirmScene")
	check_bits(confirm.menu.selected, 1)
	check_eq(_label(confirm.menu, 0), "QUIT")
	check_eq(_label(confirm.menu, 1), "NO")
	# No pick for the first 0.25 s (15 steps: 0.24999999999999997 s); the continue key is left alone.
	game.input.trigger("confirm")
	_steps(confirm, 15)
	check_eq(said, [] as Array[String], "nothing picked up to 0.25 s")
	check(game.input.consume("confirm"), "the continue key was left alone")
	_steps(confirm, 1)
	game.input.trigger("confirm")
	_steps(confirm, 1)
	check_eq(said, ["no"] as Array[String], "the continue key picks NO")
	game.input.trigger("back")
	_steps(confirm, 1)
	confirm.back()
	check_eq(said, ["no", "no", "no"] as Array[String], "Escape and Android Back: NO")
	game.input.trigger("up")
	game.input.trigger("confirm")
	_steps(confirm, 1)
	check_eq(said.back(), "yes", "up, then continue: YES")
	_end(game, [confirm])


## The second tap of a double tap on the row that opened a screen lands on what lies there now (YES over NEW GAME: the saved
## story lost, the question unseen). It picks nothing, whenever its finger lifts, as long as it went down within a double tap's
## time (INPUT.DOUBLE_TAP_TIME, 0.32 s); a tap made after that picks.
func test_a_double_tap_never_picks_in_the_screen_its_first_tap_opened() -> void:
	for name_of: String in ["confirm", "options", "controls"]:
		for case: Array in [["down and up early", 3, 6], ["down early, up late", 9, 24], ["down at a double tap's very end", 18, 24], ["down before it opened, up late", -1, 18]]:
			var game: Game = _begin()
			var calls: Array[String] = []
			var state: Dictionary = {"muted": false, "music": 0.7, "new_art": true, "world": "flat", "landscape": true}
			var screen: Overlay = null
			match name_of:
				"confirm":
					screen = ConfirmScene.new(game, "NEW GAME?", "THE SAVED STORY WILL BE LOST.",
						{"yes": func() -> void: calls.append("yes"), "no": func() -> void: calls.append("no")})
				"options":
					screen = OptionsScene.new(game, _options_actions(state, calls, false))
				_:
					screen = ControlsScene.new(game, func() -> void: calls.append("back"), "story")
			screen.resize(game.width, game.height)
			var menu: Menu = screen.get("menu")
			var was: String = JsJson.stringify(game.settings.to_json())
			var row: Depth.Rect = menu.row_rect(0)
			var at: SvProjection.Vec2 = SvProjection.Vec2.new(row.x + row.w / 2, row.y + row.h / 2)
			for k: int in 40:
				if k == int(case[1]):
					game.input.push_press(at.x, at.y)
				if k == int(case[2]):
					game.input.push_release(at.x, at.y)
				_steps(screen, 1)
			check_eq(calls, [] as Array[String], "%s, %s: nothing picked" % [name_of, case[0]])
			check_eq(JsJson.stringify(game.settings.to_json()), was, "%s, %s: nothing changed" % [name_of, case[0]])
			game.input.push_press(at.x, at.y)
			_steps(screen, 5)
			game.input.push_release(at.x, at.y)
			_steps(screen, 1)
			check(calls.size() == 1 or JsJson.stringify(game.settings.to_json()) != was, "%s: a tap of its own picks" % name_of)
			_end(game, [screen])


func test_goodbye_leaves_on_a_tap_after_half_a_second() -> void:
	var game: Game = _begin()
	var left: Array[int] = [0]
	var goodbye: GoodbyeScene = GoodbyeScene.new(game, func() -> void: left[0] += 1)
	goodbye.resize(game.width, game.height)
	check_eq(goodbye.kind, "GoodbyeScene")
	game.input.push_tap(10, 10)
	_steps(goodbye, 30)
	check_eq(left[0], 0, "not before 0.5 s")
	check_eq(game.input.peek_taps().size(), 1, "the tap waits")
	_steps(goodbye, 1)
	check_eq(left[0], 1, "past 0.5 s: the waiting tap leaves")
	game.input.trigger("confirm")
	_steps(goodbye, 1)
	game.input.trigger("back")
	_steps(goodbye, 1)
	goodbye.back()
	check_eq(left[0], 4, "a continue key, Escape and Android Back leave too")
	_end(game, [goodbye])
