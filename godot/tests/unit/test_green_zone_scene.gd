extends TestCase
## Godot-only (the TS has no test of the scene: tests/walkFlowLifecycle.test.ts stubs it): the Green Zone's scene
## (godot/src/core/flow/green_zone/green_zone_scene.gd, with green_zone_fx.gd and green_zone_audio.gd) on a Game built
## headless outside the tree (as test_stage_walk.gd does: Storage in a scratch folder, a 400 x 860 window: the 200 x 430
## view, the art bank "new", flat), against the TS's (scripts/godot/dump/green_zone_scene.dump.ts: the walk played as
## `?skip=game` plays it, WalkFlow.play, in the harness's Chromium, Math.random seeded and counted; here
## GameScene.play_alone, SvRandom seeded alike):
## - play_alone's state (WalkFlow.play): alone on the stack, active, the HUD and the controls shown and on, the Green
##   Zone's track asked, the loops stopped first, the sounds bound;
## - construction (green_zone_scene/construction): the draws a new GameScene of LEVEL_1 makes, the World's entities in
##   order, the treats and their bob phases, debugState(), no tip, the frame's camera and view;
## - a walk of 600 steps of the scripted stick (green_zone_scene/walk: scripts/godot/inputs/greenzone-walk.json, applied
##   as scripts/godot/ts_trace.mjs applies it, each step `loop.step_now(1)`) compared as a trace (README, section 6):
##   per step the draws, facing, states, view, stats, counts, attack and ambush phases exactly, positions, the camera,
##   hunger, health and the attack's intensity within 1e-6; debugState() and the tips at the end;
## - the end (green_zone_scene/end): MENU while playing fires on_menu once, teleport (the player and the camera), the
##   exit reached, the controls off, on_complete once 1.1 s after it, MENU then nothing; the game over
##   (green_zone_scene/gameover): on_game_over once 1.1 s after the last life;
## - the one-time tips (green_zone_scene/tips): each given once, in turn on the banner's hint line, the hide spot;
## - the hooks the TS leaves out (an empty Callable) and a hook that takes no parameter;
## - exit(): the entities dead, the Emitter emptied, the MENU button off, the popups, the world and the attack glitch's
##   nodes queued for freeing, and the scene itself freed once dropped (no reference cycle), the glitch off or on;
## - the attack glitch: the world's root drawn through the GlitchFilter's material while the zone is under attack; the
##   attack's effects step by step against the TS's (green_zone_scene/attack: the draws in the TS order, the glitch on
##   and off, the banner, the intensity, the burst and the filter's uniforms);
## - GreenZoneAudio: its pitch jitter draws through SvRandom even with the engine locked;
## - `--skip=game` and Sv.face_toward: the game run headless on the walk for a few thousand steps, no error logged.

const SCRATCH: String = "user://test-storage/green-zone-scene/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6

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
		if s is GameScene:
			_free_walk(s as GameScene)
		elif is_instance_valid(s.root):
			s.root.free()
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


## A walk off the stack: World.destroy, the scene manager, Popups.destroy and the attack glitch queue its nodes
## (queue_free), which the test runner never flushes: freed here.
static func _free_walk(walk: GameScene) -> void:
	if is_instance_valid(walk.world.root):
		walk.world.root.free()
	if is_instance_valid(walk.root):
		walk.root.free()
	if is_instance_valid(walk._world_glitch.display):
		walk._world_glitch.display.free()
	for p: Popups in [walk.fx.popups, walk.fx.voices]:
		if is_instance_valid(p):
			p.free()


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## The hooks recorded as the dump records them: [name, step, the scene given].
class Fired extends RefCounted:
	var rows: Array = []
	var step: int = 0


## The walk as `?skip=game` plays it (GameScene.play_alone), its hooks replaced by recorders, SvRandom seeded first.
func _play(game: Game, seed_value: int, fired: Fired) -> GameScene:
	SvRandom.seed(seed_value)
	var scene: GameScene = GameScene.play_alone(game, Levels.LEVEL_1)
	# (The scene held weakly: its hooks holding it would be a cycle never freed.)
	var held: WeakRef = weakref(scene)
	var rec: Callable = func(name: String) -> Callable:
		return func(s: GameScene) -> void: fired.rows.append([name, float(fired.step), s == held.get_ref()])
	scene.hooks.on_complete = rec.call("complete")
	scene.hooks.on_game_over = rec.call("gameover")
	scene.hooks.on_menu = rec.call("menu")
	return scene


## The TS constructor name of an entity (the dump's `e.constructor.name`).
static func _ctor_name(e: Entity) -> String:
	if e is Zampano:
		return "Zampano"
	if e is PropEntity:
		return "PropEntity"
	if e is Items.Treat:
		return "Treat"
	if e is Items.PoopPile:
		return "PoopPile"
	if e is Critters.Cat:
		return "Cat"
	if e is Critters.Ball:
		return "Ball"
	if e is Critters.Bagnaskiz:
		return "Bagnaskiz"
	if e is Actor:
		return "Actor"
	return e.get_class()


## Two JSON-like values as JSON text, keys in order (debugState).
func _check_json(got: Variant, want: Variant, msg: String) -> void:
	check_eq(JsJson.stringify(got), JsJson.stringify(want), msg)


func test_play_alone_sets_the_walk_playing() -> void:
	var game: Game = _begin()
	game.scenes.push(DebugMenuScene.new(game))
	game.audio.loop("siren")
	var scene: GameScene = GameScene.play_alone(game, Levels.LEVEL_1)
	check(game.scenes.top == scene and game.scenes.all.size() == 1, "alone on the stack")
	check_eq(scene.kind, "GameScene")
	check(scene.pauses_below, "it pauses what is below it")
	check(scene.active and scene.hud.root.visible and scene.controls.root.visible, "active, the HUD and the controls shown")
	check(game.input.joystick_enabled and game.input.gestures_enabled, "the controls on")
	var menu: InputTypes.VirtualButton = game.input.buttons.get("menu")
	check(menu != null and menu.enabled, "the HUD's MENU button on")
	check_eq(game.audio.current_track(), "greenzone", "the Green Zone's track")
	check(game.audio.wants_music(), "the music asked for")
	check(not game.audio._loops.has("siren"), "the loops stopped first")
	check(not scene.world_glitched(), "no filter on the world")
	check(scene.hooks.on_menu.is_valid() and scene.hooks.on_complete.is_valid() and scene.hooks.on_game_over.is_valid(),
		"the hooks set")
	# The sounds bound (GreenZoneAudio), after the effects' and the scene's own handlers.
	check(scene.events._handlers.has("bark") and scene.events._handlers.has("gameOver"), "the sounds bound")
	_end(game)


## play_alone's hooks, until the flow: the end goes back to a new DEBUG menu 1.1 s after the exit, under a glitch, the
## controls off at once; MENU and Back during the end do nothing (WalkFlow.pause's guard); MENU while playing goes back.
func test_play_alone_hooks_go_back_to_the_debug_menu() -> void:
	var game: Game = _begin()
	var scene: GameScene = GameScene.play_alone(game, Levels.LEVEL_1)
	scene.teleport(scene.map.exit.x + 0.5, scene.map.exit.y)
	game.loop.step_now(1)
	check_eq(scene.rules.state, "complete", "the exit reached")
	scene.back()
	game.input.trigger("menu")
	game.loop.step_now(1)
	check(not game.transition.busy and game.scenes.top == scene, "MENU and Back during the end: nothing")
	var steps: int = 0
	while not game.transition.busy and steps < 120:
		game.loop.step_now(1)
		steps += 1
	check(game.transition.busy, "the end starts the glitch (%d steps)" % steps)
	check(steps >= 60 and steps <= 70, "1.1 s after the exit (%d steps)" % steps)
	check(not game.input.joystick_enabled and not scene.controls.visible, "the controls off at once")
	game.loop.step_now(60)
	check(game.scenes.top is DebugMenuScene and game.scenes.all.size() == 1, "a new DEBUG menu (%s)" % game.scenes.top.kind)
	check(not game.audio.wants_music(), "the music stopped")
	_free_walk(scene)
	# MENU while playing: back too.
	scene = GameScene.play_alone(game, Levels.LEVEL_1)
	game.loop.step_now(5)
	scene.back()
	check(game.transition.busy, "Android Back while playing starts the glitch")
	check(not game.input.joystick_enabled, "the controls off at once")
	game.loop.step_now(60)
	check(game.scenes.top is DebugMenuScene, "a new DEBUG menu (%s)" % game.scenes.top.kind)
	_free_walk(scene)
	_end(game)


func test_construction_draws_and_entities_as_the_ts() -> void:
	var data: Variant = Fixtures.load("green_zone_scene/construction")
	check(data != null, "fixture green_zone_scene/construction")
	if data == null:
		return
	var game: Game = _begin()
	var fired: Fired = Fired.new()
	var scene: GameScene = _play(game, int(data["seed"]), fired)
	check_eq(SvRandom.draws, int(data["draws"]), "the draws the play made")
	var want: Array = data["entities"]
	var w: World = scene.world
	check_eq(w.entities.size(), want.size(), "the World's entities")
	var first_bad: int = -1
	for k: int in mini(w.entities.size(), want.size()):
		var e: Entity = w.entities[k]
		var row: Array = want[k]
		var kind: String = (e as PropEntity).kind if e is PropEntity else ""
		if _ctor_name(e) != row[0] or kind != row[1] or e.gx != float(row[2]) or e.gy != float(row[3]) \
				or e.depth_bias != float(row[4]):
			first_bad = k
			break
	check(first_bad < 0, "the entities in order (the first that differs: %d %s)" % [first_bad,
		str(want[first_bad]) if first_bad >= 0 else ""])
	var treats: Array = data["treats"]
	check_eq(scene.rules.treats.size(), treats.size(), "the treats")
	for k: int in mini(scene.rules.treats.size(), treats.size()):
		var t: Items.Treat = scene.rules.treats[k]
		var row: Array = treats[k]
		check_bits(t.gx, row[0], "treat %d gx" % k)
		check_bits(t.gy, row[1], "treat %d gy" % k)
		check_bits(t.phase, row[2], "treat %d phase (its draw)" % k)
	_check_json(scene.debug_state(), data["debug"], "debugState() after construction")
	check_eq(scene._tips_given.keys(), data["tips"], "no tip yet")
	var shown: Array = data["shown"]
	check_eq([scene.active, scene.hud.root.visible, scene.controls.root.visible, game.input.joystick_enabled], shown,
		"active, the HUD, the controls, the joystick")
	var made: int = SvRandom.draws
	game.loop.step_now(0)
	check_eq(SvRandom.draws, made, "a frame alone draws nothing")
	var frame: Array = data["frame"]
	check_bits(scene.camera.x, frame[0], "the camera x")
	check_bits(scene.camera.y, frame[1], "the camera y")
	check_bits(w.root.position.x, frame[2], "the view x")
	check_bits(w.root.position.y, frame[3], "the view y")
	_end(game)


## The step's discrete fields, as the dump writes them.
static func _discrete(scene: GameScene) -> Array:
	var p: Zampano = scene.player
	var st: Scoring.LevelStats = scene.rules.stats
	return [float(SvRandom.draws), p.facing, p.state, scene.rules.state, float(scene.world.root.position.x),
		float(scene.world.root.position.y), st.score, st.pees, st.poops, st.treats, st.coins, st.marks, st.lives,
		st.bark_hits, scene.rules.bladder.charges, float(scene.rules.treats.size()), float(scene.threats.cats.size()),
		float(scene.threats.balls.size()), scene.threats.director.state,
		scene.ambush.director.phase if scene.ambush != null else null, 1.0 if scene.world_glitched() else 0.0]


func test_a_scripted_walk_steps_as_the_ts() -> void:
	var data: Variant = Fixtures.load("green_zone_scene/walk")
	check(data != null, "fixture green_zone_scene/walk")
	if data == null:
		return
	var game: Game = _begin()
	var fired: Fired = Fired.new()
	var scene: GameScene = _play(game, int(data["seed"]), fired)
	var inputs: Array = data["inputs"]
	var discrete: Array = data["discrete"]
	var continuous: Array = data["continuous"]
	var steps: int = int(data["steps"])
	var p: Zampano = scene.player
	var bad_discrete: int = -1
	var bad_continuous: int = -1
	var why: String = ""
	for at: int in range(1, steps + 1):
		fired.step = at
		for e: Dictionary in inputs:
			if int(e["step"]) != at:
				continue
			if e.has("override"):
				var o: Variant = e["override"]
				game.input.override = SvInput.Override.new(float(o["x"]), float(o["y"])) if o != null else null
			if e.has("trigger"):
				game.input.trigger(e["trigger"])
		game.loop.step_now(1)
		if bad_discrete < 0:
			var got: Array = _discrete(scene)
			var want: Array = discrete[at - 1]
			if JsJson.stringify(got) != JsJson.stringify(want):
				bad_discrete = at
				why = "%s != %s" % [JsJson.stringify(got), JsJson.stringify(want)]
		if bad_continuous < 0:
			var got_c: Array = [p.gx, p.gy, scene.camera.x, scene.camera.y, scene.rules.hunger.value, scene.map.health(),
				scene._attack_fx]
			var want_c: Array = continuous[at - 1]
			for k: int in got_c.size():
				if absf(float(got_c[k]) - float(want_c[k])) > EPS:
					bad_continuous = at
					why += " | continuous %d: %s != %s" % [k, JsNumber.to_str(got_c[k]), JsNumber.to_str(want_c[k])]
					break
	check(bad_discrete < 0, "the discrete fields step by step (first difference at step %d: %s)" % [bad_discrete, why])
	check(bad_continuous < 0, "the continuous fields within 1e-6 (first difference at step %d: %s)" % [bad_continuous, why])
	_check_json(scene.debug_state(), data["debug"], "debugState() after the walk")
	check_eq(scene._tips_given.keys(), data["tips"], "the tips given")
	check_eq(fired.rows, data["fired"], "no hook fired")
	_end(game)


func test_the_end_fires_its_hook_once_after_1_1_s() -> void:
	var data: Variant = Fixtures.load("green_zone_scene/end")
	check(data != null, "fixture green_zone_scene/end")
	if data == null:
		return
	var game: Game = _begin()
	var fired: Fired = Fired.new()
	var scene: GameScene = _play(game, int(data["seed"]), fired)
	# MENU while playing: on_menu once.
	game.input.trigger("menu")
	fired.step = 1
	game.loop.step_now(1)
	var to: Array = data["to"]
	check_bits(scene.map.exit.x + 0.5, to[0], "the exit's x + 0.5")
	check_bits(scene.map.exit.y, to[1], "the exit's y")
	scene.teleport(scene.map.exit.x + 0.5, scene.map.exit.y)
	var teleported: Array = data["teleported"]
	check_bits(scene.player.gx, teleported[0], "teleport: gx")
	check_bits(scene.player.gy, teleported[1], "teleport: gy")
	check_bits(scene.camera.x, teleported[2], "teleport: the camera snapped, x")
	check_bits(scene.camera.y, teleported[3], "teleport: the camera snapped, y")
	var steps: Array = data["steps"]
	var bad: int = -1
	for at: int in range(2, steps.size() + 2):
		fired.step = at
		if at == 10:
			game.input.trigger("menu")
		game.loop.step_now(1)
		var want: Array = steps[at - 2]
		if scene.rules.state != want[0] or scene.rules.ended_for != float(want[1]) \
				or (1.0 if game.input.joystick_enabled else 0.0) != float(want[2]):
			bad = at
			break
	check(bad < 0, "the state, endedFor and the controls step by step (first difference at step %d)" % bad)
	check_eq(fired.rows, data["fired"], "on_menu at once, on_complete once 1.1 s after the exit")
	check_eq(SvRandom.draws, int(data["draws"]), "the draws")
	_check_json(scene.debug_state(), data["debug"], "debugState() at the end")
	check(not scene.controls.visible and not game.input.joystick_enabled, "the controls off at the exit")
	_end(game)


func test_the_game_over_fires_its_hook_once_after_1_1_s() -> void:
	var data: Variant = Fixtures.load("green_zone_scene/gameover")
	check(data != null, "fixture green_zone_scene/gameover")
	if data == null:
		return
	var game: Game = _begin()
	var fired: Fired = Fired.new()
	var scene: GameScene = _play(game, int(data["seed"]), fired)
	var lost: int = 0
	while scene.rules.state == "playing":
		scene.rules.lose_life()
		lost += 1
	check_eq(lost, int(data["lost"]), "the lives lost")
	check_eq(SvRandom.draws, int(data["after"]), "the draws after")
	var steps: Array = data["steps"]
	var bad: int = -1
	for at: int in range(1, steps.size() + 1):
		fired.step = at
		game.loop.step_now(1)
		var want: Array = steps[at - 1]
		if scene.rules.state != want[0] or scene.rules.ended_for != float(want[1]):
			bad = at
			break
	check(bad < 0, "the state and endedFor step by step (first difference at step %d)" % bad)
	check_eq(fired.rows, data["fired"], "on_game_over once 1.1 s after the last life")
	check_eq(SvRandom.draws, int(data["draws"]), "the draws")
	_check_json(scene.debug_state(), data["debug"], "debugState() at the end")
	_end(game)


## The one-time tips (green_zone_scene/tips): PEE with no charge, hungry, a digestion warning (the hide spot), a
## pollution surge, each tip given once (the same events again add none), shown in turn on the banner's hint line.
func test_the_tips_are_given_once_each_in_turn() -> void:
	var data: Variant = Fixtures.load("green_zone_scene/tips")
	check(data != null, "fixture green_zone_scene/tips")
	if data == null:
		return
	var game: Game = _begin()
	var fired: Fired = Fired.new()
	var scene: GameScene = _play(game, int(data["seed"]), fired)
	var p: Zampano = scene.player
	var steps: Array = data["steps"]
	var bad: int = -1
	var why: String = ""
	for at: int in range(1, steps.size() + 1):
		fired.step = at
		if at == 1:
			scene.rules.bladder.charges = 0
			game.input.trigger("pee")
		if at == 2:
			scene.rules.hunger.value = float(data["hungry"])
		if at == 3 or at == 5:
			scene.events.emit("digestWarning", {"x": p.gx, "y": p.gy})
		if at == 4 or at == 5:
			scene.events.emit("pollutionSurge", {"x": p.gx + 2, "y": p.gy, "radius": 2.0, "tiles": 5.0})
		game.loop.step_now(1)
		if at == 3:
			var spot: Array = data["spot"]
			check(scene.fx.hide_spot != null, "the hide spot")
			if scene.fx.hide_spot != null:
				check_bits(scene.fx.hide_spot.x, spot[0], "the hide spot x")
				check_bits(scene.fx.hide_spot.y, spot[1], "the hide spot y")
		if bad >= 0:
			continue
		var hint: PixelText = scene.banner._hint
		var text: String = ""
		for span: Dictionary in hint.content:
			text += str(span["text"])
		var got: Array = ["|".join(scene._tips_given.keys()), text, 1.0 if hint.visible else 0.0, float(SvRandom.draws)]
		if JsJson.stringify(got) != JsJson.stringify(steps[at - 1]):
			bad = at
			why = "%s != %s" % [JsJson.stringify(got), JsJson.stringify(steps[at - 1])]
	check(bad < 0, "the tips and the hint line step by step (first difference at step %d: %s)" % [bad, why])
	check_eq(fired.rows, data["fired"], "no hook fired")
	_check_json(scene.debug_state(), data["debug"], "debugState() at the end")
	_end(game)


func test_hooks_absent_or_without_the_scene() -> void:
	var game: Game = _begin()
	var scene: GameScene = GameScene.new(game, Levels.LEVEL_1)
	game.scenes.push(scene)
	# The TS's `hooks = {}`: Back and MENU do nothing.
	scene.back()
	game.input.trigger("menu")
	game.loop.step_now(1)
	check(game.scenes.top == scene, "no hook: nothing")
	# A hook that takes no parameter (the flow's `() => this.pause()`) is called without the scene.
	var count: Array[int] = [0]
	scene.hooks.on_menu = func() -> void: count[0] += 1
	scene.back()
	check_eq(count[0], 1, "Back: on_menu")
	game.input.trigger("menu")
	game.loop.step_now(1)
	check_eq(count[0], 2, "MENU: on_menu")
	_end(game)


func test_exit_frees_what_it_should() -> void:
	var game: Game = _begin()
	var scene: GameScene = GameScene.play_alone(game, Levels.LEVEL_1)
	game.loop.step_now(30)
	var world_root: Node2D = scene.world.root
	var popups: Popups = scene.fx.popups
	var voices: Popups = scene.fx.voices
	var display: Sprite2D = scene._world_glitch.display
	var entities: Array[Entity] = scene.entities.duplicate()
	var watch: WeakRef = weakref(scene)
	var rules_ref: WeakRef = weakref(scene.rules)
	var fx_ref: WeakRef = weakref(scene.fx)
	var map_ref: WeakRef = weakref(scene.map)
	game.scenes.replace_all(DebugMenuScene.new(game))
	var dead: bool = true
	for e: Entity in entities:
		dead = dead and not e.alive
	check(dead, "every entity dead")
	check(scene.events._handlers.is_empty(), "the Emitter emptied")
	var menu: InputTypes.VirtualButton = game.input.buttons.get("menu")
	check(menu == null or not menu.enabled, "the MENU button off")
	# (The joystick is left as it was, as the TS's exit leaves it: the next scene, or the flow, sets the controls.)
	check(popups.is_queued_for_deletion() and voices.is_queued_for_deletion(), "the popups (and their pools) queued")
	check(world_root.is_queued_for_deletion() and world_root.get_parent() == null, "the world's root out and queued")
	check(display.is_queued_for_deletion(), "the attack glitch's drawing queued")
	_free_walk(scene)
	scene = null
	check(watch.get_ref() == null, "the scene freed once dropped (no reference cycle)")
	check(rules_ref.get_ref() == null and fx_ref.get_ref() == null and map_ref.get_ref() == null,
		"its rules, effects and map freed with it")
	_end(game)


func test_the_attack_glitch_is_on_while_the_zone_is_under_attack() -> void:
	var game: Game = _begin()
	var scene: GameScene = GameScene.play_alone(game, Levels.LEVEL_1)
	var world_root: Node2D = scene.world.root
	check(world_root.get_parent() == scene.root and world_root.get_index() == 0, "the world first in the scene's root")
	check(not scene.world_glitched(), "calm: no glitch")
	# Dirt all over the park and the attack on (the band holds Bagnaskiz's own until it has been: forced here): the
	# director's intensity rises, the glitch goes on.
	var m: GameMap = scene.map
	for j: int in m.height:
		for i: int in m.width:
			m.stamp_dirt(i + 0.5, j + 0.5, 1.0, 1.0)
	scene.threats.director.state = "attack"
	game.loop.step_now(5)
	var target: float = scene.threats.director.intensity(m.health())
	check(target > 0, "the zone polluted (intensity %s)" % JsNumber.to_str(target))
	check(scene.world_glitched(), "the world drawn through the glitch")
	var g: GameScene.WorldGlitch = scene._world_glitch
	check(world_root.get_parent() == g.viewport, "the world's root in the glitch's viewport")
	check(g.display.get_parent() == scene.root and g.display.get_index() == 0, "the glitch's drawing in its place")
	check(g.display.material == scene._attack_filter.material, "drawn with the GlitchFilter's material")
	check_eq(g.viewport.size, Vector2i(200, 430), "the view's size")
	check(g.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "the viewport rendering")
	check_near(scene._attack_filter.sepia, JsMath.min(0.9, scene._attack_fx * 0.95), "the sepia follows the intensity")
	# Clean again: the intensity fades, the glitch goes off, the world back in its place.
	for j: int in m.height:
		for i: int in m.width:
			m.clean(i + 0.5, j + 0.5, 1.0)
	var steps: int = 0
	while scene.world_glitched() and steps < 2000:
		game.loop.step_now(1)
		steps += 1
	check(not scene.world_glitched(), "the glitch off once calm (%d steps)" % steps)
	check(world_root.get_parent() == scene.root and world_root.get_index() == 0, "the world back first in the root")
	check(g.display.get_parent() == null, "the drawing out")
	check(g.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the viewport idle")
	_end(game)


## exit() while the world is drawn through the attack glitch (the walk left during an attack): the world's root out of
## the glitch's viewport and queued, the glitch's drawing out of the scene's root and queued, the scene freed once dropped.
func test_exit_during_the_attack_frees_the_glitch() -> void:
	var game: Game = _begin()
	var scene: GameScene = GameScene.play_alone(game, Levels.LEVEL_1)
	var m: GameMap = scene.map
	for j: int in m.height:
		for i: int in m.width:
			m.stamp_dirt(i + 0.5, j + 0.5, 1.0, 1.0)
	scene.threats.director.state = "attack"
	game.loop.step_now(5)
	check(scene.world_glitched(), "the world drawn through the glitch")
	var world_root: Node2D = scene.world.root
	var display: Sprite2D = scene._world_glitch.display
	var watch: WeakRef = weakref(scene)
	game.scenes.replace_all(DebugMenuScene.new(game))
	check(world_root.get_parent() == null and world_root.is_queued_for_deletion(), "the world's root out and queued")
	check(display.get_parent() == null and display.is_queued_for_deletion(), "the glitch's drawing out and queued")
	_free_walk(scene)
	scene = null
	check(watch.get_ref() == null, "the scene freed once dropped (no reference cycle)")
	_end(game)


## The attack's effects against the TS's (green_zone_scene/attack): dirt on every tile, the attack forced and
## `attackStart` emitted (no pug), the stick pushed fully, PEE and BARK now and then, every tile cleaned before step
## `clean`; per step the draws (the attack's two, the banner's, the footsteps' and the pee stream's, in the TS order),
## the glitch on the world, the director's state, the banner's lines and hint exactly, the intensity, the burst and the
## filter's uniforms within 1e-6 (a trace: README, section 6).
func test_the_attack_effects_step_as_the_ts() -> void:
	var data: Variant = Fixtures.load("green_zone_scene/attack")
	check(data != null, "fixture green_zone_scene/attack")
	if data == null:
		return
	var game: Game = _begin()
	var fired: Fired = Fired.new()
	var scene: GameScene = _play(game, int(data["seed"]), fired)
	var m: GameMap = scene.map
	for j: int in m.height:
		for i: int in m.width:
			m.stamp_dirt(i + 0.5, j + 0.5, 1.0, 1.0)
	scene.threats.director.state = "attack"
	scene.events.emit("attackStart", {"intensity": 1.0})
	var inputs: Array = data["inputs"]
	var discrete: Array = data["discrete"]
	var continuous: Array = data["continuous"]
	var clean_at: int = int(data["clean"])
	var b: AttackBanner = scene.banner
	var f: GlitchFilter = scene._attack_filter
	var bad_discrete: int = -1
	var bad_continuous: int = -1
	var why: String = ""
	for at: int in range(1, int(data["steps"]) + 1):
		fired.step = at
		if at == clean_at:
			for j: int in m.height:
				for i: int in m.width:
					m.clean(i + 0.5, j + 0.5, 1.0)
		for e: Dictionary in inputs:
			if int(e["step"]) != at:
				continue
			if e.has("override"):
				var o: Variant = e["override"]
				game.input.override = SvInput.Override.new(float(o["x"]), float(o["y"])) if o != null else null
			if e.has("trigger"):
				game.input.trigger(e["trigger"])
		game.loop.step_now(1)
		if bad_discrete < 0:
			var text: String = ""
			for span: Dictionary in b._hint.content:
				text += str(span["text"])
			var got: Array = [float(SvRandom.draws), 1.0 if scene.world_glitched() else 0.0, scene.threats.director.state,
				1.0 if b._line1.visible else 0.0, 1.0 if b._line2.visible else 0.0, 1.0 if b._small.visible else 0.0,
				1.0 if b._saved.visible else 0.0, text, 1.0 if b._hint.visible else 0.0]
			if JsJson.stringify(got) != JsJson.stringify(discrete[at - 1]):
				bad_discrete = at
				why = "%s != %s" % [JsJson.stringify(got), JsJson.stringify(discrete[at - 1])]
		if bad_continuous < 0:
			var got_c: Array = [scene._attack_fx, scene._burst, f.sepia, f.scanlines, f.glitch, f.rgb, f.time]
			var want_c: Array = continuous[at - 1]
			for k: int in got_c.size():
				if absf(float(got_c[k]) - float(want_c[k])) > EPS:
					bad_continuous = at
					why += " | continuous %d: %s != %s" % [k, JsNumber.to_str(got_c[k]), JsNumber.to_str(want_c[k])]
					break
	check(bad_discrete < 0, "the draws, the glitch, the banner step by step (first difference at step %d: %s)" % [
		bad_discrete, why])
	check(bad_continuous < 0, "the intensity, the burst, the filter within 1e-6 (first difference at step %d: %s)" % [
		bad_continuous, why])
	check_eq(fired.rows, data["fired"], "no hook fired")
	check_eq(SvRandom.draws, int(data["draws"]), "the draws")
	_check_json(scene.debug_state(), data["debug"], "debugState() at the end")
	game.input.override = null
	_end(game)


func test_audio_jitter_draws_with_the_engine_locked() -> void:
	check(AudioEngine.locked, "the tests' engine is locked")
	var game: Game = _begin()
	var events: Emitter = Emitter.new()
	GreenZoneAudio.bind_game_audio(events, game.audio)
	SvRandom.seed(3)
	events.emit("bark", {"x": 0.0, "y": 0.0, "dir": "N"})
	check_eq(SvRandom.draws, 1, "a bark: its pitch drawn")
	events.emit("ambushNow", {"x": 0.0, "y": 0.0, "text": "NOW!", "who": "bagnaskiz"})
	events.emit("ambushBark", {"x": 0.0, "y": 0.0, "who": "jack"})
	events.emit("bandFlinch", {"x": 0.0, "y": 0.0, "who": "nobody"})
	check_eq(SvRandom.draws, 4, "the band's three pitches drawn")
	events.emit("treat", {"x": 0.0, "y": 0.0, "score": 10.0})
	events.emit("attackStart", {"intensity": 1.0})
	events.emit("pee", {"x": 0.0, "y": 0.0, "marking": true, "radius": 1.0, "score": 1.0})
	check_eq(SvRandom.draws, 4, "the others draw nothing")
	check_near(GreenZoneAudio.BAND_PITCH["jack"], 1.35, "jack's pitch")
	events.clear()
	_end(game)


## The walk as `--skip=game` opens it (main.gd: GameScene.play_alone of LEVEL_1, the first scene), run for a few
## thousand steps with the stick turning, barking and peeing: no error logged; Sv.face_toward turns him.
func test_the_walk_runs_for_thousands_of_steps() -> void:
	var game: Game = _begin()
	var scene: GameScene = GameScene.play_alone(game, Levels.LEVEL_1)
	var dirs: Array = [[0.0, -1.0], [1.0, 0.0], [0.0, 1.0], [-1.0, 0.0], [0.7, -0.7], [-0.7, 0.7]]
	for k: int in 2400:
		if k % 240 == 0:
			var d: Array = dirs[floori(k / 240.0) % dirs.size()]
			game.input.override = SvInput.Override.new(d[0], d[1], k % 480 == 0)
		if k % 97 == 0:
			game.input.trigger("bark")
		if k % 311 == 0:
			game.input.trigger("pee")
		game.loop.step_now(1)
		if game.scenes.top != scene:
			break
	check(scene.rules.stats.time > 0, "the walk ran (%s s)" % JsNumber.to_str(scene.rules.stats.time))
	# Sv.face_toward (the TS's __sv.faceToward): the walk's Zampano faces the point; with no walk, nothing.
	var bridge: Node = load("res://src/automation/sv.gd").new()
	bridge.call("attach", game, Args.from_search(""))
	check(bridge.call("current") == scene, "the walk is the flow's current")
	check(bridge.call("scene") == scene, "__sv.scene(): the walk")
	var p: Zampano = scene.player
	bridge.call("face_toward", p.gx + 3.0, p.gy)
	check_eq(p.facing, SvProjection.dir_from_grid_vector(3.0, 0.0), "faces the point")
	bridge.call("face_toward", p.gx, p.gy - 2.0)
	check_eq(p.facing, SvProjection.dir_from_grid_vector(0.0, -2.0), "faces the other point")
	game.input.override = null
	game.scenes.replace_all(DebugMenuScene.new(game))
	check(bridge.call("current") == null, "no walk: no current")
	bridge.call("face_toward", 0.0, 0.0)
	bridge.free()
	_free_walk(scene)
	_end(game)
