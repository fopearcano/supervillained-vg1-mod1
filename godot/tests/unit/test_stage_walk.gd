extends TestCase
## Godot-only (the stage walk has no TS twin in the game: docs/godot-port/README.md, D13): the walk of DEBUG > STAGES
## (godot/src/automation/stage_walk_scene.gd) and the walk runner's input (walk.gd), on a Game built headless outside
## the tree (as test_debug_menu.gd does; Storage in a scratch folder, a 400 x 860 window: the 200 x 430 view):
## - every story stage has its chapter (CHAPTERS names every key of StoryMaps.MAP_KEYS and no other, with the chapters
##   scripts/godot/dump/stage.dump.ts used: stage/renderer's `chapters`), and the apron's fill is stage.ts's (the
##   tests' StageCases.apron_fill, which test_map_renderer.gd holds to the TS) for every map;
## - the walk builds its World as the story's stage and the Green Zone do: the entities, the walkable bounds and the
##   camera's bounds of the TS's World (stage/world_<key>: greenzone, venice, city), the story's top reach;
## - a 600-step walk on the walk runner's input against the TS twin's (scripts/godot/stage_walk.ts through
##   scripts/godot/dump/walk.dump.ts: walk/walk_<key>, the joystick held, each step `loop.step_now(1)`): per step his
##   position, the camera, his energy and the Input's move within 1e-6 (a scripted replay: README, section 6), his
##   facing, running and state, moveAnalog, stickRun and the view's origin exactly; before the first step, the touch
##   controls as the walk set them (TouchControls' state, the action button's caption, the Input's buttons, zones and
##   switches: the fixture's `controls`) exactly; and every step begins with World.begin_step (his previous position,
##   which the frame interpolates from, is where the step found him);
## - the walk runner's input repeats every 600 steps and holds the joystick as it says.

const SCRATCH: String = "user://test-storage/stage-walk/"
const WALKS: Array[String] = ["greenzone", "venice", "city"]

var _bank_was: String = ""


func _init() -> void:
	_bank_was = EnvironmentArt.active
	# The registered textures the entities show (built as the game builds them at boot).
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art("new")
	return Game.new()


func _end(game: Game) -> void:
	while game.scenes.top != null:
		var s: SvScene = game.scenes.top
		game.scenes.pop()
		if s is StageWalkScene:
			_free_walk(s as StageWalkScene)
		elif is_instance_valid(s.root):
			s.root.free()
	game.free()
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


## A walk off the stack: World.destroy and the scene manager queue its nodes (queue_free), which the test runner never
## flushes: freed here (the world's root first, which World.destroy took out of the scene's).
static func _free_walk(walk: StageWalkScene) -> void:
	if is_instance_valid(walk.world.root):
		walk.world.root.free()
	if is_instance_valid(walk.root):
		walk.root.free()


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


func test_every_story_stage_has_its_chapter() -> void:
	var keys: Array = StageWalkScene.CHAPTERS.keys()
	var want: Array = Array(StoryMaps.MAP_KEYS)
	keys.sort()
	want.sort()
	check_eq(keys, want, "CHAPTERS names every key of StoryMaps.MAP_KEYS, and no other")
	var data: Variant = Fixtures.load("stage/renderer")
	check(data != null, "fixture stage/renderer")
	if data == null:
		return
	var chapters: Dictionary = data["chapters"]
	for key: String in StoryMaps.MAP_KEYS:
		check_eq(float(StageWalkScene.CHAPTERS[key]), float(chapters[key]), "%s: the chapter the dump used" % key)
	check_eq(StageWalkScene.stage_keys(), PackedStringArray(["greenzone"]) + StoryMaps.MAP_KEYS,
		"the stages: the Green Zone, then MAP_KEYS' order")
	check(StageWalkScene.has_stage("greenzone") and StageWalkScene.has_stage("stMarks")
		and not StageWalkScene.has_stage("stmarks"), "has_stage takes the keys as they are")


func test_the_apron_is_filled_as_stage_ts_fills_it() -> void:
	for key: String in StoryMaps.MAP_KEYS:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var symbol: String = def.apron if def.apron != "" else StoryMaps.APRON_BY_THEME[def.theme]
		check_eq(StageWalkScene._apron_fill(symbol), StageCases.apron_fill(symbol), "%s: the apron of '%s'" % [key, symbol])
	for symbol: String in Tiles.LEGEND:
		check_eq(StageWalkScene._apron_fill(symbol), StageCases.apron_fill(symbol), "the legend's '%s'" % symbol)
	check_eq(StageWalkScene._apron_fill("?"), Tiles.Ground.FOREST, "a symbol the legend lacks: forest")


static func _kind_of(e: Entity) -> String:
	if e is Zampano:
		return "player"
	if e is BuildingColumn:
		var c: BuildingColumn = e
		return "building:%s:%d" % [c.group.kind(), c.column]
	if e is PropEntity:
		return (e as PropEntity).kind
	return "?"


static func _variant_of(e: Entity) -> int:
	if not e is PropEntity:
		return -1
	var p: PropEntity = e
	for v: int in Manifest.SPRITES[p.kind].variants:
		if p.sprite.texture == Textures.textures.get_tex(Manifest.sprite_name(p.kind, v)).texture:
			return v
	return -2


## The dump's entity text (stage.dump.ts `world_<key>`, test_world.gd's).
static func _entity_text(e: Entity) -> String:
	var c: Depth.Rect = e.cull_box
	return "%s,%d,%s,%s,%s,%s,%s,%s,%s,%s;" % [_kind_of(e), _variant_of(e), StageCases.n(e.gx), StageCases.n(e.gy),
		str(e.fadeable), StageCases.n(e.depth_bias), StageCases.n(c.x), StageCases.n(c.y), StageCases.n(c.w), StageCases.n(c.h)]


func _check_rect(got: Depth.Rect, want: Dictionary, msg: String) -> void:
	check_bits(got.x, Fixtures.num(want["x"]), msg + " x")
	check_bits(got.y, Fixtures.num(want["y"]), msg + " y")
	check_bits(got.w, Fixtures.num(want["w"]), msg + " w")
	check_bits(got.h, Fixtures.num(want["h"]), msg + " h")


func test_the_walk_builds_its_world_as_the_story_and_the_green_zone_do() -> void:
	var game: Game = _begin()
	for key: String in WALKS:
		var data: Variant = Fixtures.load("stage/world_" + key)
		check(data != null, "fixture stage/world_" + key)
		if data == null:
			continue
		var walk: StageWalkScene = DebugMenuScene.stage_walk(game, key)
		game.scenes.push(walk)
		var w: World = walk.world
		var texts: PackedStringArray = PackedStringArray()
		for e: Entity in w.entities:
			texts.append(_entity_text(e))
		check_eq([StageCases.fnv("".join(texts)), w.entities.size()], StageCases.ints(data["entities"]),
			key + ": the entities of the TS's World")
		_check_rect(w.walkable_bounds(4), data["walkable"], key + ": walkableBounds")
		_check_rect(w.camera.bounds, data["camera"], key + ": the camera's bounds")
		var reach: Camera.TopReach = w.camera.top_reach
		if key == "greenzone":
			check(reach == Camera.NO_TOP_REACH, "the Green Zone: no top reach")
		else:
			check_eq([reach.upright, reach.sideways], [Config.CAMERA.STORY_TOP_REACH, Config.CAMERA.LANDSCAPE_STORY_TOP_REACH],
				key + ": the story's top reach")
		check(w.player.gx == w.map.start.x and w.player.gy == w.map.start.y and w.player.facing == "N",
			key + ": Zampano at the start, facing N")
		check_eq(walk.label.content, [{"text": "GREEN ZONE" if key == "greenzone" else key.to_upper()}],
			key + ": the stage's key at the top left")
		check(walk.controls.visible and game.input.joystick_enabled, key + ": the controls on")
		game.scenes.pop()
		check(not w.player.alive and not game.input.joystick_enabled, key + ": closed, the world gone, the controls off")
		_free_walk(walk)
	_end(game)


## The touch controls as the walk set them, in the fixture's `controls` form (scripts/godot/dump/walk.dump.ts,
## controlsState: TouchControls' private members, read here by their Godot names).
static func _controls_state(walk: StageWalkScene, input: SvInput) -> Dictionary:
	var c: TouchControls = walk.controls
	var flag: Callable = func(b: bool) -> float: return 1.0 if b else 0.0
	var caption: String = ""
	for span: Dictionary in c._bark_btn._caption.content:
		caption += str(span["text"])
	var buttons: Array = []
	for id: String in ["pee", "bark", "run", "switch"]:
		var b: InputTypes.VirtualButton = input.buttons.get(id)
		buttons.append([b.action, b.x, b.y, b.r, flag.call(b.enabled)] if b != null else null)
	var jz: InputTypes.Zone = input.joystick_zone
	var gz: InputTypes.Zone = input.gesture_zone
	return {
		"state": [flag.call(c._pee_visible), flag.call(c._run_allowed), flag.call(c._story_extras), flag.call(c._knight),
			c._mode, c._mode_index, c._mode_count, flag.call(c.visible)],
		"caption": caption,
		"buttons": buttons,
		"zones": [jz.x, jz.y, jz.w, jz.h, gz.x, gz.y, gz.w, gz.h],
		"enabled": [flag.call(input.joystick_enabled), flag.call(input.gestures_enabled)],
	}


func test_a_walk_steps_as_the_ts_twin() -> void:
	var game: Game = _begin()
	for key: String in WALKS:
		var data: Variant = Fixtures.load("walk/walk_" + key)
		var values: PackedFloat64Array = Fixtures.doubles("walk/walk_%s_trace.bin" % key)
		check(data != null and not values.is_empty(), "fixture walk/walk_" + key)
		if data == null or values.is_empty():
			continue
		var walk: StageWalkScene = DebugMenuScene.stage_walk(game, key)
		game.scenes.push(walk)
		var w: World = walk.world
		var p: Zampano = w.player
		var start: Array = data["start"]
		check(p.gx == float(start[0]) and p.gy == float(start[1]) and p.facing == start[2], key + ": the start")
		var want_controls: Dictionary = data["controls"]
		var got_controls: Dictionary = _controls_state(walk, game.input)
		for part: String in ["state", "caption", "buttons", "zones", "enabled"]:
			check_eq(got_controls[part], want_controls[part], "%s: the controls' %s as the TS twin set them" % [key, part])
		var steps: Array = data["steps"]
		var fields: int = 7
		var worst: float = 0.0
		var first_diff: String = ""
		var not_begun: String = ""
		var input: SvInput = game.input
		for k: int in steps.size():
			WalkRunner.hold_stick(input, WalkRunner.segment_at(k), game.width, game.height)
			var was_x: float = p.gx
			var was_y: float = p.gy
			game.loop.step_now(1)
			if (p.prev_x != was_x or p.prev_y != was_y) and not_begun == "":
				not_begun = "step %d: previous position (%s, %s), the step found him at (%s, %s)" % [k, p.prev_x, p.prev_y,
					was_x, was_y]
			var got_c: Array[float] = [p.gx, p.gy, w.camera.x, w.camera.y, p.energy.fraction, input.move.x, input.move.y]
			for f: int in fields:
				var diff: float = absf(got_c[f] - values[k * fields + f])
				worst = maxf(worst, diff)
				if not (diff <= 1e-6) and first_diff == "":
					first_diff = "step %d, continuous field %d: got %s, expected %s" % [k, f, got_c[f], values[k * fields + f]]
			var want: Array = steps[k]
			var got: Array = [p.facing, 1.0 if p.running else 0.0, p.state, 1.0 if input.move_analog else 0.0,
				1.0 if input.stick_run else 0.0, -float(w.root.position.x), -float(w.root.position.y)]
			if got != want and first_diff == "":
				first_diff = "step %d: got %s, expected %s (largest continuous difference before it %s)" % [k, got, want, worst]
		input.joystick.active = false
		check(first_diff == "", "%s: %s" % [key, first_diff if first_diff != "" else "every step as the TS"])
		check(not_begun == "", "%s: every step begins with World.begin_step (%s)" % [key,
			not_begun if not_begun != "" else "each one"])
		check_eq(w.entities.size(), int(data["entities"]), key + ": the entities after the walk (the apron's trees added)")
		print("    %s: %d steps, largest continuous difference %s" % [key, steps.size(), worst])
		game.scenes.pop()
		_free_walk(walk)
	_end(game)


func test_the_walk_input_repeats_and_holds_the_joystick() -> void:
	var total: int = 0
	for seg: Array in WalkRunner.WALK_INPUT:
		total += int(seg[2])
	check_eq(total, WalkRunner.DEFAULT_STEPS, "600 steps in all")
	check(WalkRunner.segment_at(0) == WalkRunner.WALK_INPUT[0] and WalkRunner.segment_at(89) == WalkRunner.WALK_INPUT[0]
		and WalkRunner.segment_at(90) == WalkRunner.WALK_INPUT[1] and WalkRunner.segment_at(599) == WalkRunner.WALK_INPUT[7]
		and WalkRunner.segment_at(600) == WalkRunner.WALK_INPUT[0], "the segments in order, then again")
	var running: int = 0
	var walking: int = 0
	for seg: Array in WalkRunner.WALK_INPUT:
		var push: float = JsMath.hypot(float(seg[0]), float(seg[1]))
		if push >= Config.INPUT.STICK_RUN_AT:
			running += 1
		elif push > 0.0:
			walking += 1
	check(running >= 2 and walking >= 2, "pushed to the rim (running) and lightly (walking): %d and %d" % [running, walking])
	var input: SvInput = SvInput.new()
	WalkRunner.hold_stick(input, [0.0, 1.0, 90], 200, 430)
	var at: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(200, 430, false)
	check(input.joystick.active and input.joystick.base_x == at.x and input.joystick.base_y == at.y
		and input.joystick.knob_x == at.x and input.joystick.knob_y == at.y + Config.INPUT.JOYSTICK_RADIUS,
		"held: its base at the resting joystick, the knob pushed")
	WalkRunner.hold_stick(input, [0.0, 0.0, 30], 200, 430)
	check(not input.joystick.active, "let go")
