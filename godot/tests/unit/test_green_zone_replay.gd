## The Green Zone walk's controllers at work together, step by step against the TS (no TS test twin: the fixtures of
## scripts/godot/dump/green_zone.dump.ts, `green_zone/replay` and `green_zone/starve`, each a .json + .bin and a
## `_log`): the real Rules (godot/src/systems/green_zone/rules.gd), Threats (threats.gd) and Ambush (ambush.gd) built on
## LEVEL_1 as the Green Zone's scene builds them (its seed, its ambush, LIVES.START lives; `attack_held` the ambush's
## hold, `band` the ambush), a fake WorldAccess (the map, a real Zampano at the start, an Emitter that logs every emit,
## the entities in a list), SvRandom seeded with the dump's seed before the player is made, then the run's steps of
## 1/60 s in the Green Zone's order (rules.update; while playing, threats.update and ambush.update) with the inputs the
## dump's script chose (the stick's change points, the presses of PEE and BARK, the teleports). `replay`: the scripted
## 120-second walk up the park and back to the exit (treats, poops, pees, marks, drinks, cats, balls, the pollution
## waves, the band's ambush and his barks back, Bagnaskiz's attack, the exit); `starve`: laps round the start, where no
## treat lies, until both lives are lost (lifeLost, gameOver).
## Compared as a trace (README, section 6): the discrete line (facing, state, every stat but the time, bladder
## charges, the run's state, the two directors, the counts, the pug's state and hits), the draws, the dirt (the FNV-1a
## of the tiles changed in the step, and of the whole field every 600 steps) and the event log (types, keys and their
## discrete values) exactly; the continuous fields (position, invulnerability, health, hunger, the stats' time, the
## pug's position) and the events' coordinates, radius, intensity and loudness within 1e-6. The first difference is
## named (step and field) and ends the run. No discrete flip is excepted (both runs are bit-identical to the TS's).
extends TestCase

const DT: float = 1.0 / 60.0
const EPS: float = 1e-6
## An event's keys compared within EPS (the rest exactly).
const CONTINUOUS_KEYS: Array[String] = ["x", "y", "radius", "intensity", "loud"]

## The dump's scripted Input: `move`, RUN (through `override`, which `run_held` reads; the stick is `move`), and the
## presses kept until consumed (no ACTION_TTL).
class ScriptInput extends SvInput:
	var pending: Dictionary[String, bool] = {}

	func consume(action: String) -> bool:
		if not pending.has(action):
			return false
		pending.erase(action)
		return true

	func consume_any(actions: Array) -> bool:
		var hit: bool = false
		for a: String in actions:
			if consume(a):
				hit = true
		return hit

## The world's Emitter, logging every emit (type, payload) before its handlers run, as the dump's wrapper does.
class LogEmitter extends Emitter:
	var emitted: Array[Array] = []

	func emit(type: String, payload: Variant) -> void:
		emitted.push_back([type, payload])
		super.emit(type, payload)

## A WorldAccess: the map, the player, the events, the entities. A removed entity is freed at the end only: the rules
## read an eaten treat's place after removing it (the World's destroy queues the free).
class FakeWorld extends RefCounted:
	var map: GameMap
	var player: Zampano
	var events: LogEmitter = LogEmitter.new()
	var entities: Array[Entity] = []
	var removed: Array[Entity] = []

	func _init(p_map: GameMap, p_player: Zampano) -> void:
		map = p_map
		player = p_player

	func add_entity(e: Entity) -> void:
		entities.push_back(e)

	func remove_entity(e: Entity) -> void:
		var k: int = entities.find(e)
		if k >= 0:
			entities.remove_at(k)
		removed.push_back(e)

	func dispose() -> void:
		var seen: Dictionary[Entity, bool] = {}
		for e: Entity in entities + removed:
			if not seen.has(e) and is_instance_valid(e):
				seen[e] = true
				e.free()
		entities.clear()
		removed.clear()
		player.free()
		events.clear()

func _init() -> void:
	# The textures the walk's entities show (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("zampano_idle_S_0") or not Textures.textures.has("bagnaskiz_idle_S_0"):
		Build.build_global_textures("current")

## _lib.ts fnv1a over bytes.
static func _fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## The dump's `changed()`: the tiles marked changed (index i32, dirt f32, in the order they were marked), hashed; then
## forgotten.
static func _changed_dirt(map: GameMap) -> int:
	var b: PackedByteArray = PackedByteArray()
	b.resize(map.changed.size() * 8)
	var n: int = 0
	for k: int in map.changed:
		b.encode_s32(n, k)
		b.encode_float(n + 4, map.dirt[k])
		n += 8
	map.changed.clear()
	return _fnv1a(b)

## The run's discrete line, as the dump writes it (String(x) of each field, joined with "|").
static func _line(world: FakeWorld, rules: Rules, threats: Threats, ambush: Ambush) -> PackedStringArray:
	var p: Zampano = world.player
	var s: Scoring.LevelStats = rules.stats
	var pug: Critters.Bagnaskiz = threats.pug
	return PackedStringArray([
		p.facing, p.state, JsNumber.to_str(s.score), JsNumber.to_str(s.pees), JsNumber.to_str(s.poops),
		JsNumber.to_str(s.treats), JsNumber.to_str(s.coins), JsNumber.to_str(s.marks), JsNumber.to_str(s.lives),
		JsNumber.to_str(s.bark_hits), JsNumber.to_str(rules.bladder.charges), rules.state, threats.director.state,
		ambush.director.phase, str(rules.treats.size()), str(rules.poops.size()), str(threats.cats.size()),
		str(threats.balls.size()), str(world.entities.size()), pug.state if pug != null else "-",
		JsNumber.to_str(pug.hits) if pug != null else "-",
	])

static func _is_num(v: Variant) -> bool:
	return v is float or v is int

## The first difference between an event the TS emitted and the one Godot emitted ("" when none).
static func _event_diff(want: Array, got: Array) -> String:
	if str(want[0]) != str(got[0]):
		return "type %s, want %s" % [got[0], want[0]]
	var wp: Dictionary = want[1]
	var gp: Dictionary = got[1] if got[1] is Dictionary else {}
	var wk: Array[String] = []
	for k: Variant in wp:
		wk.push_back(str(k))
	var gk: Array[String] = []
	for k: Variant in gp:
		gk.push_back(str(k))
	if wk != gk:
		return "%s's keys %s, want %s" % [want[0], gk, wk]
	for k: String in wk:
		var w: Variant = wp[k]
		var g: Variant = gp[k]
		if CONTINUOUS_KEYS.has(k) and _is_num(w) and _is_num(g):
			var a: float = float(g)
			var b: float = float(w)
			if not ((is_nan(a) and is_nan(b)) or absf(a - b) <= EPS):
				return "%s.%s %s, want %s" % [want[0], k, String.num(a, 17), String.num(b, 17)]
		elif _is_num(w) and _is_num(g):
			if float(g) != float(w):
				return "%s.%s %s, want %s" % [want[0], k, String.num(float(g), 17), String.num(float(w), 17)]
		elif typeof(w) != typeof(g) or w != g:
			return "%s.%s %s, want %s" % [want[0], k, str(g), str(w)]
	return ""

func test_the_scripted_120_second_run_equals_the_ts_step_by_step() -> void:
	var counts: Dictionary[String, int] = _replay("replay")
	if counts.is_empty():
		return
	# Every event of the walk is in it.
	for type: String in ["treat", "digestWarning", "poop", "pee", "poopCleaned", "drink", "splash", "tired", "cat",
			"ballSpawn", "fetch", "bark", "barkHit", "bump", "pollutionSurge", "attackStart", "bagnaskizFled",
			"ambushVoice", "ambushNow", "ambushJump", "ambushScare", "ambushBark", "bandFlinch", "bandPoop",
			"ambushLeave", "levelComplete", "score"]:
		check(counts.get(type, 0) > 0, "the run has a %s" % type)

func test_the_starving_walk_round_the_start_equals_the_ts_step_by_step_to_the_game_over() -> void:
	var counts: Dictionary[String, int] = _replay("starve")
	if counts.is_empty():
		return
	for type: String in ["lifeLost", "gameOver", "pee", "drink", "bark", "treat", "score"]:
		check(counts.get(type, 0) > 0, "the run has a %s" % type)
	check_eq(counts.get("lifeLost", 0), int(Config.LIVES.START), "every life lost")

## Replays the dump's run `name` (fixtures green_zone/<name>, <name>.bin, <name>_log) and compares it step by step; the
## events of each type it matched (empty when it differs or a fixture is missing).
func _replay(name: String) -> Dictionary[String, int]:
	var none: Dictionary[String, int] = {}
	var layout: Dictionary = Fixtures.load("green_zone/%s" % name)
	var values: PackedFloat64Array = Fixtures.doubles("green_zone/%s.bin" % name)
	var log_rows: Array = Fixtures.load("green_zone/%s_log" % name)
	if layout == null or log_rows == null:
		return none
	var steps: int = int(layout["steps"])
	var fields: Array = layout["fields"]
	var names: Array = layout["discrete"]
	var nf: int = fields.size()
	check_eq(values.size(), steps * nf, "the .bin holds every step's fields")
	check_bits(float(layout["dt"]), DT, "the dump's dt")
	if values.size() != steps * nf:
		return none

	# The inputs by step.
	var moves: Dictionary[int, Array] = {}
	for r: Array in layout["inputs"]:
		moves[int(r[0])] = r
	var presses: Dictionary[int, Array] = {}
	for r: Array in layout["presses"]:
		var at: int = int(r[0])
		if not presses.has(at):
			presses[at] = []
		presses[at].push_back(str(r[1]))
	var teleports: Dictionary[int, Array] = {}
	for r: Array in layout["teleports"]:
		teleports[int(r[0])] = r
	# The log by step.
	var lines: Dictionary[int, String] = {}
	var draws_at: Dictionary[int, int] = {}
	var dirt_at: Dictionary[int, int] = {}
	var dirt_all_at: Dictionary[int, int] = {}
	var events_at: Dictionary[int, Array] = {}
	for r: Array in log_rows:
		var at: int = int(r[1])
		match str(r[0]):
			"s":
				lines[at] = str(r[2])
			"r":
				draws_at[at] = int(r[2])
			"m":
				dirt_at[at] = int(r[2])
			"M":
				dirt_all_at[at] = int(r[2])
			"e":
				if not events_at.has(at):
					events_at[at] = []
				events_at[at].push_back([r[2], r[3]])

	# The run, built as the dump builds it.
	SvRandom.seed(float(layout["seed"]))
	var map: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var player: Zampano = Zampano.new(map.start.x, map.start.y)
	player.speed_mul = Lives.lives_speed(Config.LIVES.START)
	var world: FakeWorld = FakeWorld.new(map, player)
	var rules: Rules = Rules.new(world, Levels.LEVEL_1, Config.LIVES.START)
	var threats: Threats = Threats.new(world, rules, Levels.LEVEL_1)
	var ambush_settings: Dictionary = Levels.LEVEL_1["events"]["ambush"]
	var view: Dictionary = layout["view"]
	var view_size: Dictionary = {"w": float(view["w"]), "h": float(view["h"])}
	var ambush: Ambush = Ambush.new(world, rules, ambush_settings, float(Levels.LEVEL_1["seed"]),
		func() -> Dictionary: return view_size)
	threats.attack_held = func() -> bool: return ambush.holds_attack
	threats.band = ambush
	check_eq(SvRandom.draws, int(layout["setupDraws"]), "the draws when the controllers are made (the treats' phases)")
	var input: ScriptInput = ScriptInput.new()

	var want_line: PackedStringArray = PackedStringArray()
	var want_draws: int = int(layout["setupDraws"])
	var counts: Dictionary[String, int] = {}
	var diff: String = ""
	var largest: float = 0.0
	var step: int = 0
	while step < steps:
		# The script's inputs for this step.
		if teleports.has(step):
			var t: Array = teleports[step]
			player.set_grid_position(float(t[1]), float(t[2]))
		for a: String in presses.get(step, []):
			input.pending[a] = true
		if moves.has(step):
			var m: Array = moves[step]
			input.move.x = float(m[1])
			input.move.y = float(m[2])
			input.override = SvInput.Override.new(float(m[1]), float(m[2]), bool(m[3]))
		var logged: int = world.events.emitted.size()

		rules.update(DT, input)
		if rules.state == "playing":
			threats.update(DT, input)
			ambush.update(DT)

		# The continuous fields.
		var pug: Critters.Bagnaskiz = threats.pug
		var got: Array[float] = [player.gx, player.gy, player.invulnerable, rules.health, rules.hunger.value,
			rules.stats.time, pug.gx if pug != null else NAN, pug.gy if pug != null else NAN]
		for f: int in nf:
			var a: float = got[f]
			var b: float = values[step * nf + f]
			if is_nan(a) and is_nan(b):
				continue
			var off: float = absf(a - b)
			if not (off <= EPS):
				diff = "%s %s, want %s" % [fields[f], String.num(a, 17), String.num(b, 17)]
				break
			largest = maxf(largest, off)
		# The discrete line.
		if diff == "":
			if lines.has(step):
				want_line = lines[step].split("|")
			var line: PackedStringArray = _line(world, rules, threats, ambush)
			for f: int in names.size():
				if f >= want_line.size() or line[f] != want_line[f]:
					diff = "%s %s, want %s" % [names[f], line[f], want_line[f] if f < want_line.size() else "?"]
					break
		# The draws.
		if diff == "":
			if draws_at.has(step):
				want_draws = draws_at[step]
			if SvRandom.draws != want_draws:
				diff = "draws %d, want %d" % [SvRandom.draws, want_draws]
		# The dirt.
		if diff == "":
			var had: bool = not map.changed.is_empty()
			var h: int = _changed_dirt(map) if had else -1
			if had != dirt_at.has(step):
				diff = "dirt changed: %s, want %s" % [had, dirt_at.has(step)]
			elif had and h != dirt_at[step]:
				diff = "the changed dirt's hash %d, want %d" % [h, dirt_at[step]]
		if diff == "" and dirt_all_at.has(step):
			var all: int = _fnv1a(map.dirt.to_byte_array())
			if all != dirt_all_at[step]:
				diff = "the dirt field's hash %d, want %d" % [all, dirt_all_at[step]]
		# The events.
		if diff == "":
			var want_events: Array = events_at.get(step, [])
			var got_events: Array[Array] = world.events.emitted.slice(logged)
			for k: int in maxi(want_events.size(), got_events.size()):
				if k >= want_events.size():
					diff = "an extra event %s" % got_events[k][0]
				elif k >= got_events.size():
					diff = "event %s missing" % want_events[k][0]
				else:
					diff = _event_diff(want_events[k], got_events[k])
					if diff == "":
						var type: String = str(got_events[k][0])
						counts[type] = counts.get(type, 0) + 1
				if diff != "":
					diff = "event %d: %s" % [k, diff]
					break
		if diff != "":
			break
		step += 1

	check(diff == "", "%s: first difference at step %d: %s (the largest continuous difference before it: %s)" % [name,
		step, diff, String.num_scientific(largest)])
	if diff == "":
		# The run did what the dump saw it do (its counts).
		var want_counts: Dictionary = layout["counts"]
		for type: Variant in want_counts:
			check_eq(counts.get(str(type), 0), int(want_counts[type]), "%s: %s events" % [name, type])
		check_eq(counts.size(), want_counts.size(), "%s: the kinds of event" % name)
	if name == "replay":
		check(rules.stats.marks > 0, "a tree marked")
	world.dispose()
	return counts if diff == "" else none
