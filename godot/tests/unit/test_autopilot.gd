extends TestCase
## Godot-only (the TS has no unit test of the autopilot: the playtest plays it): the autopilot
## (godot/src/story/pilot/autopilot.gd) against the TS's, fixtures of area `autopilot` (scripts/godot/dump/autopilot.dump.ts,
## computed in the harness's Chromium with src/story/pilot/autopilot.ts as it is, its `ctx` a stand-in holding the map,
## the player's place and the input: here a real StoryScene where the autopilot needs one):
## - `random`: 1,000 draws for the policy seeds 1..10, the default seed (12345), 0, -1, 2^32 + 7, 123456789012,
##   2^53 - 1 and 2.5, each as `random() * 2^32` (the xorshift's state), exactly;
## - `gauss`: 300 values of gauss(sigma) for the same streams (check_near: JsMath.log, cos, sqrt), the state left exactly;
## - `pick`: pick_for and pick_index for the three choice policies (and `random` with a second seed), prompts seen again,
##   n from 0 to 6: every result and the state after, exactly;
## - `paths`: find_path (Autopilot.find_path_on over the GameMap stage.gd builds for the map) for start/target samples
##   on all 33 story maps, with no danger and with the dump's danger function (`_danger`: 0, small costs, INF tiles):
##   the paths exactly and how often the danger was called (its memo); the samples of the two walk maps also through
##   find_path(scene, ...) on a real stage (set_stage);
## - `navigate_neighborhood`, `navigate_venice`: a scripted walk on a StoryScene's stage, the positions fed in, each step
##   begin_step then navigate (targets, run, arrive, a scramble angle and the moment it is noticed, cautious with a
##   blinking danger, a hold long enough to be stuck: the jitter's draw, a stand on the target with arrive -1): the
##   result, the stick (game.input.override: x and y within 1e-6, run), the path's length and first tile and the
##   xorshift's state exactly, compared as a trace (README, section 6);
## - `timers`: begin_step (dt 1/60, 1/30, 0.2) then tick and every with several keys (0 and negative seconds, a key twice
##   in a step): the results, the presses every made (the input's pending bark and strike) and the timers, exactly.
## And without a fixture: DEFAULT_POLICY, press, tap, and navigate with no stage (false, the stick untouched).

const SCRATCH: String = "user://test-storage/autopilot/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const TWO32: float = 4294967296
const CAST: Array[String] = ["zampano", "zampanoKnight", "sbrimbrulon", "sbrimbrulonKnight", "jack", "jackKnight", "watson",
	"watsonKnight", "santina", "santinaKnight", "cat", "doge", "bagnaskiz", "professor"]

var _bank_was: String = ""


## Hooks that do nothing (no scene here ends or opens its menu).
class Hooks extends StoryHooks:
	pass


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
	Build.ensure_characters(CAST)
	return Game.new()


func _end(game: Game) -> void:
	game.input.override = null
	game.free()
	SvRandom.seed(1)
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


## A scene over `game` with a test chapter of level `number` and an empty script (made, laid out, not entered).
static func _scene_of(game: Game, number: int) -> StoryScene:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION",
		func() -> Array: return [])
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = number
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	var scene: StoryScene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, sub, Hooks.new())
	scene.resize(216, 400)
	return scene


## A scene's nodes freed (exit queues them; the test runner never flushes the queue), its world's too.
static func _free_scene(scene: StoryScene, w: World) -> void:
	if w != null and is_instance_valid(w.root):
		var wp: Node = w.root.get_parent()
		if wp != null:
			wp.remove_child(w.root)
		w.root.free()
	for n: Variant in [scene.world_fx, scene.particles, scene.popups]:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()
	if is_instance_valid(scene.root):
		scene.root.free()


## The dump's danger of tile (i, j): INF on every 23rd, 0.3 to 1.2 on 4 in 23, else 0 (the same integers).
static func _danger(i: int, j: int) -> float:
	var r: int = (i * 7 + j * 13) % 23
	return INF if r == 0 else (r * 0.3 if r < 5 else 0.0)


## A fixture's policy seed (null: none) as an Autopilot, as the dump makes it.
static func _pilot_of(seed_in: Variant, choice: String = "first", skill: float = 0.7) -> Autopilot:
	if seed_in == null:
		return Autopilot.new()
	return Autopilot.new(Autopilot.PilotPolicy.new(choice, skill, "knight", float(seed_in)))


## The GameMap a stage of `key` has (stage.gd's set_stage: the level the World is built on).
static func _map_of(key: String) -> GameMap:
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	return GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))


## A fixture's list of ints as ints.
static func _ints(a: Array) -> Array[int]:
	var out: Array[int] = []
	for x: Variant in a:
		out.append(int(x))
	return out


# ------------------------------------------------------------------ random, gauss, pick

func test_random_sequences_for_seeds_1_to_10_the_default_and_large_ones() -> void:
	var cases: Array = Fixtures.load("autopilot/random")
	check_eq(cases.size(), 17, "streams")
	for c: Dictionary in cases:
		var p: Autopilot = _pilot_of(c["seed"])
		var draws: Array = c["draws"]
		var bad: int = 0
		for k: int in draws.size():
			var got: float = p.random()
			if got * TWO32 != float(draws[k]):
				if bad == 0:
					check_bits(got * TWO32, float(draws[k]), "seed %s: draw %d" % [str(c["seed"]), k])
				bad += 1
		check(bad == 0, "seed %s: %d draws differ" % [str(c["seed"]), bad])


func test_the_default_policy_and_its_seed() -> void:
	var p: Autopilot = Autopilot.new()
	check(p.policy == Autopilot.DEFAULT_POLICY, "the default policy when none is given")
	var d: Autopilot.PilotPolicy = Autopilot.DEFAULT_POLICY
	check(d.choice == "first" and d.skill == 0.7 and d.ending == "knight" and d.seed_value == null,
		"DEFAULT_POLICY: first, 0.7, knight, no seed")
	var q: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, "knight", 12345.0))
	for k: int in 20:
		check_bits(q.random(), p.random(), "no seed is the seed 12345 (draw %d)" % k)


func test_gauss_for_the_same_streams() -> void:
	var cases: Array = Fixtures.load("autopilot/gauss")
	check_eq(cases.size(), 17, "streams")
	for c: Dictionary in cases:
		var p: Autopilot = _pilot_of(c["seed"])
		var sigmas: Array = c["sigmas"]
		var values: Array = c["values"]
		var bad: int = 0
		for k: int in values.size():
			var got: float = p.gauss(float(sigmas[k % sigmas.size()]))
			if not TestCase.near(got, float(values[k])):
				if bad == 0:
					check_near(got, float(values[k]), "seed %s: gauss %d" % [str(c["seed"]), k])
				bad += 1
		check(bad == 0, "seed %s: %d values differ" % [str(c["seed"]), bad])
		check_eq(p._rng_state, int(c["after"]), "seed %s: the state after (two draws a value)" % str(c["seed"]))


func test_pick_for_and_pick_index_for_the_three_policies() -> void:
	var cases: Array = Fixtures.load("autopilot/pick")
	check_eq(cases.size(), 4, "runs")
	for c: Dictionary in cases:
		var p: Autopilot = _pilot_of(c["seed"], str(c["choice"]))
		var what: String = "%s (seed %d)" % [c["choice"], int(c["seed"])]
		var calls: Array = c["calls"]
		for k: int in calls.size():
			var call: Array = calls[k]
			if call[0] == "pickFor":
				check_eq(p.pick_for(str(call[1]), int(call[2])), int(call[3]), "%s: call %d, pick_for(%s, %d)" % [what, k,
					call[1], int(call[2])])
			else:
				check_eq(p.pick_index(int(call[1])), int(call[2]), "%s: call %d, pick_index(%d)" % [what, k, int(call[1])])
		check_eq(p._rng_state, int(c["after"]), "%s: the state after (the draws the random policy made)" % what)


# ------------------------------------------------------------------ find_path

## One map's samples: [si, sj, ti, tj, path, path with danger, the danger's calls], through `find`
## ((si, sj, ti, tj, danger) -> Array[int]).
func _check_samples(key: String, samples: Array, find: Callable) -> void:
	for k: int in samples.size():
		var s: Array = samples[k]
		var si: int = int(s[0])
		var sj: int = int(s[1])
		var ti: int = int(s[2])
		var tj: int = int(s[3])
		var what: String = "%s: sample %d (%d, %d) -> (%d, %d)" % [key, k, si, sj, ti, tj]
		var plain: Array[int] = find.call(si, sj, ti, tj, Callable())
		check_eq(plain, _ints(s[4]), what + ": the path")
		var calls: Array = [0]
		var counted: Callable = func(i: int, j: int) -> float:
			calls[0] += 1
			return _danger(i, j)
		var risky: Array[int] = find.call(si, sj, ti, tj, counted)
		check_eq(risky, _ints(s[5]), what + ": the path with danger")
		check_eq(calls[0], int(s[6]), what + ": the danger's calls (once a tile)")


func test_find_path_on_all_33_story_maps_with_and_without_danger() -> void:
	var cases: Dictionary = Fixtures.load("autopilot/paths")
	var keys: Array = []
	for key: Variant in cases:
		keys.append(str(key))
	check_eq(keys, Array(StoryMaps.MAP_KEYS), "every story map, in STORY_MAPS's order")
	check_eq(keys.size(), 33, "33 maps")
	for key: String in keys:
		var map: GameMap = _map_of(key)
		var find: Callable = func(si: int, sj: int, ti: int, tj: int, danger: Callable) -> Array[int]:
			return Autopilot.find_path_on(map, si, sj, ti, tj, danger)
		_check_samples(key, cases[key], find)


# ------------------------------------------------------------------ navigate

## The dump's scripted walk on `key`'s stage: positions fed in, begin_step and navigate each step.
func _navigate(key: String) -> void:
	var c: Dictionary = Fixtures.load("autopilot/navigate_" + key)
	var game: Game = _begin()
	var scene: StoryScene = _scene_of(game, int(c["level"]))
	var w: World = scene.set_stage(key)
	var start: Array = c["start"]
	check(scene.player.gx == float(start[0]) and scene.player.gy == float(start[1]), "%s: he starts at S" % key)
	# find_path through the scene reads the stage's map: the paths fixture's samples of this map.
	var pilot0: Autopilot = Autopilot.new()
	var through_scene: Callable = func(si: int, sj: int, ti: int, tj: int, danger: Callable) -> Array[int]:
		return pilot0.find_path(scene, si, sj, ti, tj, danger)
	var paths: Dictionary = Fixtures.load("autopilot/paths")
	_check_samples(key + " (the scene's stage)", paths[key], through_scene)
	var pilot: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", float(c["skill"]), "knight", float(c["seed"])))
	var rows: Array = c["rows"]
	var counter: Dictionary = {"step": 0}
	var static_danger: Callable = func(i: int, j: int) -> float: return _danger(i, j)
	var blink: Callable = func(i: int, j: int) -> float:
		return _danger(i, j) if floori(float(counter["step"]) / 45.0) % 2 == 0 else 0.0
	var step: int = 0
	var first_bad: int = -1
	var bad: int = 0
	var worst: float = 0.0
	for seg: Dictionary in c["segments"]:
		var target: SvProjection.Vec2 = SvProjection.Vec2.new(float(seg["target"][0]), float(seg["target"][1]))
		var o: Autopilot.NavOptions = Autopilot.NavOptions.new()
		if seg["run"] != null:
			o.run = bool(seg["run"])
		if seg["arrive"] != null:
			o.arrive = float(seg["arrive"])
		if seg["scramble"] != null:
			o.scramble = float(seg["scramble"])
		if seg["cautious"] != null:
			o.cautious = bool(seg["cautious"])
		if seg["danger"] == "static":
			o.danger = static_danger
		elif seg["danger"] == "blink":
			o.danger = blink
		var dt: float = float(seg["dt"])
		for k: int in int(seg["steps"]):
			var row: Array = rows[step]
			counter["step"] = step
			scene.player.gx = float(row[0])
			scene.player.gy = float(row[1])
			pilot.begin_step(dt, scene)
			var arrived: bool = pilot.navigate(scene, target, o)
			var s: SvInput.Override = game.input.override
			var path_first: int = pilot._path[0] if not pilot._path.is_empty() else -1
			var discrete: Array = [arrived, s.run, pilot._path.size(), path_first, pilot._rng_state]
			var want: Array = [row[2], row[5], int(row[6]), int(row[7]), int(row[8])]
			var dx: float = absf(s.x - float(row[3]))
			var dy: float = absf(s.y - float(row[4]))
			worst = maxf(worst, maxf(dx, dy))
			if discrete != want or not (dx <= EPS) or not (dy <= EPS):
				if first_bad < 0:
					first_bad = step
					failures.append("%s: %s: step %d: expected [arrived, run, path, first, state] %s and the stick (%s, %s), got %s and (%s, %s)"
						% [current, key, step, str(want), String.num(float(row[3]), 17), String.num(float(row[4]), 17),
						str(discrete), String.num(s.x, 17), String.num(s.y, 17)])
				bad += 1
			step += 1
	check_eq(step, rows.size(), "%s: every row replayed" % key)
	check(bad == 0, "%s: %d steps differ (the first: %d; the stick's worst %s)" % [key, bad, first_bad, String.num(worst, 17)])
	scene.exit()
	_free_scene(scene, w)
	_end(game)


func test_navigate_steers_a_scripted_walk_on_a_stage_of_level_1() -> void:
	_navigate("neighborhood")


func test_navigate_steers_a_scripted_walk_on_a_stage_of_the_dream() -> void:
	_navigate("venice")


# ------------------------------------------------------------------ timers, press, tap

func test_begin_step_tick_and_every_as_the_ts() -> void:
	var rows: Array = Fixtures.load("autopilot/timers")
	var game: Game = _begin()
	var scene: StoryScene = _scene_of(game, 1)
	var p: Autopilot = Autopilot.new()
	game.input.clear_pending()
	for k: int in rows.size():
		var row: Array = rows[k]
		var dt: float = float(row[0])
		check_bits(dt, 0.2 if k == 100 else (1.0 / 30.0 if k % 50 == 49 else 1.0 / 60.0), "step %d: dt" % k)
		p.begin_step(dt, scene)
		var got: Array = []
		got.append(p.tick("a", 0.5))
		got.append(p.tick("b", 0.25))
		got.append(p.every(scene, "c", 0.3, "bark"))
		got.append(p.every(scene, "d", 1.0 / 7.0, "strike"))
		got.append(p.tick("a", 0.5) if k % 3 == 0 else false)
		got.append(p.tick("z", 0))
		got.append(p.tick("n", -1))
		check_eq(got, row[1], "step %d: the results" % k)
		check_eq(game.input.consume("bark"), row[2], "step %d: bark pressed" % k)
		check_eq(game.input.consume("strike"), row[3], "step %d: strike pressed" % k)
		var want: Array = row[4]
		var keys_got: Array = []
		for key: String in p._timers:
			keys_got.append(key)
		var keys_want: Array = []
		for e: Array in want:
			keys_want.append(str(e[0]))
		check_eq(keys_got, keys_want, "step %d: the timers' keys, in the order set" % k)
		for e: Array in want:
			check_bits(p._timers.get(str(e[0]), NAN), float(e[1]), "step %d: timer %s" % [k, e[0]])
		check(game.input.override != null and game.input.override.x == 0.0 and game.input.override.y == 0.0
			and not game.input.override.run, "step %d: begin_step lets the stick go" % k)
	# press and tap reach the input.
	p.press(scene, "action")
	check(game.input.consume("action"), "press triggers the action")
	p.tap(scene, 12.5, 30)
	var taps: Array[InputTypes.Tap] = game.input.consume_taps()
	check(taps.size() == 1 and taps[0].x == 12.5 and taps[0].y == 30.0, "tap pushes a tap")
	# navigate with no stage: false, the stick as begin_step left it.
	p.begin_step(1.0 / 60.0, scene)
	var before: SvInput.Override = game.input.override
	check(not p.navigate(scene, SvProjection.Vec2.new(3.5, 4.5)), "no stage: navigate is false")
	check(game.input.override == before, "no stage: the stick untouched")
	scene.exit()
	_free_scene(scene, null)
	_end(game)
