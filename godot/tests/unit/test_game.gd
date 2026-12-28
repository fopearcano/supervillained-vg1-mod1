extends TestCase
## Godot-only: Game (godot/src/core/app/game.gd, the port of src/core/app/game.ts) built headless, outside the tree,
## as the unit tests can (no TS test builds a Game: it needs a page). Its services, the step order of game.ts's
## `step`, `updateSettings`, the LANDSCAPE listener, `toLogical` through the presenting rect, `start`. Storage points at
## a scratch folder, so no test touches the game's own settings.

const SCRATCH: String = "user://test-storage/game/"


class Probe extends SvScene:
	var events: Array[String]
	var tag: String
	var input: SvInput

	func _init(p_log: Array[String], p_tag: String, p_input: SvInput) -> void:
		events = p_log
		tag = p_tag
		input = p_input
		root = Node2D.new()
		kind = "Probe"

	func update(dt: float) -> void:
		# What the input holds when the scene updates: the step's input update ran first.
		events.append("%s update %s pending-confirm=%s" % [tag, String.num(dt, 6), str(input.consume("confirm"))])

	func render(alpha: float, frame_dt: float) -> void:
		events.append("%s render %s %s" % [tag, String.num(alpha, 3), String.num(frame_dt, 6)])

	func resize(width: float, height: float) -> void:
		events.append("%s resize %dx%d" % [tag, int(width), int(height)])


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


func test_a_game_built_headless_has_the_view_of_its_window() -> void:
	var game: Game = _begin()
	# 400 x 860 device px: a 200 x 430 view at scale 2 (the TS locks' window, halved).
	check_eq(game.width, 200.0, "width")
	check_eq(game.height, 430.0, "height")
	check_eq(game.view.scale, 2.0, "scale")
	check(not game.landscape, "upright")
	check_eq(game.logical_view.size, Vector2i(200, 430), "the SubViewport is the logical size")
	check_eq(game.present.size, Vector2(400, 860), "the view is shown at its scale")
	check_eq(game.time, 0.0, "no step ran while booting (the harness checks game.time is 0)")
	check(not game.loop.running, "the loop waits for the entry's first scene")
	check_eq(game.world_look, game.settings.world, "no ?world= here")
	check_eq(game.difficulty, game.settings.difficulty, "no ?difficulty= here")
	_end(game)


func test_to_logical_goes_through_the_presenting_rect() -> void:
	var game: Game = _begin()
	var p: SvProjection.Vec2 = game.to_logical(200.0, 430.0)
	check_bits(p.x, 100.0)
	check_bits(p.y, 215.0)
	Game.window_override = Vector2i(500, 860)
	game.resize()
	# 500 wide: a scale-2 view 250 wide... computeViewport decides; the rect is centred, and a point at its left edge
	# is logical 0.
	var left: float = game.present.position.x
	check_bits(game.to_logical(left, 0.0).x, 0.0, "the left edge")
	check_bits(game.to_logical(left + game.present.size.x, 0.0).x, game.width, "the right edge")
	_end(game)


func test_a_step_runs_time_input_scenes_then_the_transition() -> void:
	var game: Game = _begin()
	var events: Array[String] = []
	game.start(Probe.new(events, "A", game.input))
	check(game.loop.running, "start() starts the loop")
	check_eq(events, ["A resize 200x430"] as Array[String], "pushed with the view's size")
	events.clear()
	game.input.trigger("confirm")
	game.loop.step_now(1)
	check_bits(game.time, Config.LOOP.STEP, "time advanced by one step")
	check_eq(events, ["A update 0.016667 pending-confirm=true", "A render 1.0 0.016667"] as Array[String], "update then render")
	events.clear()
	# step_now(0) only draws, with no frame time.
	game.loop.step_now(0)
	check_eq(events, ["A render 1.0 0.0"] as Array[String], "render only")
	_end(game)


func test_presses_are_dropped_while_a_transition_swaps() -> void:
	var game: Game = _begin()
	var events: Array[String] = []
	game.start(Probe.new(events, "A", game.input))
	game.transition.play(func() -> void: events.append("swap"), 1.0)
	events.clear()
	game.input.trigger("confirm")
	game.loop.step_now(1)
	check_eq(events[0], "A update 0.016667 pending-confirm=false", "the press meant for the leaving scene is dropped")
	_end(game)


func test_update_settings_saves_and_tells_the_listeners() -> void:
	var game: Game = _begin()
	var seen: Array[bool] = []
	game.settings_listeners.append(func(st: Settings) -> void: seen.append(st.muted))
	game.update_settings(func(st: Settings) -> void: st.muted = true)
	check_eq(seen, [true] as Array[bool], "the listener saw the change")
	var saved: Variant = Storage.get_value("settings", null)
	check(saved is Dictionary and (saved as Dictionary).get("muted") == true, "saved under the settings key")
	# The input's controls listener: CONTROLS > RUN applies at once.
	game.update_settings(func(st: Settings) -> void: st.controls.run = "toggle")
	check_eq(game.input.run_mode, "toggle", "Input.applyControls ran")
	_end(game)


func test_set_world_look_and_difficulty_are_saved() -> void:
	var game: Game = _begin()
	game.set_world_look("globe")
	game.set_difficulty("crusader")
	check_eq(game.world_look, "globe")
	check_eq(game.difficulty, "crusader")
	var saved: Dictionary = Storage.get_value("settings", {})
	check_eq(saved.get("world"), "globe")
	check_eq(saved.get("difficulty"), "crusader")
	check(game.world_curve() != null, "a curved look gives a dome")
	game.set_world_look("flat")
	check(game.world_curve() == null, "flat gives none")
	_end(game)


## Both focus notifications: the apps' (Android, a desktop) and the window's, the only one the web sends.
func test_the_focus_lost_lets_go_of_the_keys_and_says_so() -> void:
	for what: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		var game: Game = _begin()
		var blurs: Array[int] = [0]
		game.window_blur.connect(func() -> void: blurs[0] += 1)
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_UP
		key.pressed = true
		game._input(key)
		game.input.update(1.0 / 60.0)
		check(game.input.move.y < 0.0, "%d: he walks" % what)
		game.notification(what)
		game.input.update(1.0 / 60.0)
		check_bits(game.input.move.y, 0.0, "%d: the key is let go" % what)
		check_eq(blurs[0], 1, "%d: the flow is told (it pauses)" % what)
		_end(game)


## A phone turned end for end: the camera hole on the other side, the window's size as it was.
func test_the_safe_area_moved_lays_the_view_out_again_and_only_then() -> void:
	var game: Game = _begin()
	var events: Array[String] = []
	var probe: Probe = Probe.new(events, "p", game.input)
	game.scenes.push(probe)
	events.clear()
	game.follow_insets(Game.INSETS_EVERY)
	check_eq(events, [] as Array[String], "the safe area as it was: nothing")
	# From one look to the next: the clock starts again at each.
	game._insets_clock = 0.0
	for side: int in 4:
		var v: Array[float] = [0.0, 0.0, 0.0, 0.0]
		v[side] = 44.0
		game._insets = Display.Insets.new(v[0], v[1], v[2], v[3])
		events.clear()
		var frames: int = 0
		while events.is_empty() and frames < 120:
			game.follow_insets(1.0 / 60.0)
			frames += 1
		check_eq(events, ["p resize 200x430"] as Array[String], "side %d moved: laid out again" % side)
		check(frames >= 29 and frames <= 31, "side %d: within half a second, not at every frame (%d)" % [side, frames])
	for k: int in 90:
		game.follow_insets(1.0 / 60.0)
	check_eq(events.size(), 1, "and once")
	game.scenes.pop()
	probe.root.free()
	_end(game)


func test_landscape_lays_the_view_out_again_when_it_changes() -> void:
	var game: Game = _begin()
	Game.window_override = Vector2i(860, 400)
	var was: int = Display.touch_override
	Display.touch_override = 1
	game.update_settings(func(st: Settings) -> void: st.landscape = false)
	check(not game.landscape, "LANDSCAPE off: a wide window keeps the portrait view")
	game.update_settings(func(st: Settings) -> void: st.landscape = true)
	check(game.landscape, "LANDSCAPE on, a touch screen held sideways: laid out sideways at once")
	check_eq(game.width, 430.0, "the turned view")
	check_eq(game.height, 200.0)
	Display.touch_override = was
	_end(game)
