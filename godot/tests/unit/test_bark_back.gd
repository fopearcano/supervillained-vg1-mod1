## Port of tests/barkBack.test.ts: Zampanò barks back (godot/src/systems/green_zone/threats.gd, ambush.gd,
## threat_logic.gd, the real Zampano and Bagnaskiz): every it() of the TS test, with its setup: the 32 x 32 open park
## (the start in one corner, the exit in the other), a real Zampano a little past the middle of the walk, the fake
## rules, the BAND settings, Threats and Ambush, and the walk's press of BARK kept until the walk takes it (Presses).
##
## Where the TS's setup could not be copied as it is: the fake rules are a Rules subclass (Ambush types its rules
## `Rules`, where the TS passes a partial object `as unknown as Rules`): its constructor lays the treats of a level with
## none (NO_TREATS: the TS fake lays none either), `add_score` and `lose_life` do nothing, `hunger.lose` gives false
## (FakeHunger) and `drop_poop` records the pile, as the TS fake's members do. The world's `add_entity` and
## `remove_entity` do nothing, as the TS's, but keep what was added so that the test frees it (Godot frees no node by
## itself). SvRandom is seeded (1) at each walk: the TS test leaves Math.random unseeded; nothing it checks depends on a
## draw.
##
## The fixture checks: besides the TS's expectations, each it() that walks (all but the states and the ring) traces its
## walk (Walk.record: after every inner step, and once at its end) and compares it with the TS's own walk of the same
## script (`_check_trace`, the fixture green_zone/bark_back of scripts/godot/dump/green_zone.dump.ts, Math.random seeded
## with 1 there too): his facing, state and hold, the band's phase, the events heard, the piles, the press, the draws,
## the pug's state and hits exactly; his place, the action's length, the fright's cut, the band's and the pug's places
## within 1e-6. The longer run of the three controllers together is test_green_zone_replay.gd's.
extends TestCase

const DT: float = 1.0 / 60.0

## The level of the TS test (LEVEL): no cats, no balls, no waves, an attack only below 0.95 health.
const LEVEL: Dictionary = {
	"id": "t",
	"seed": 11,
	"events": {"underAttack": {"threshold": 0.95, "scriptedProgress": null}, "pollutionWaves": []},
	"spawns": {
		"cats": {"first": 1e9, "interval": [1e9, 1e9], "max": 0},
		"balls": {"first": 1e9, "interval": [1e9, 1e9], "max": 0},
	},
}

## What the fake rules' constructor (Rules._init) lays: no treat, as the TS fake.
const NO_TREATS: Dictionary = {"id": "t", "seed": 11, "spawns": {"treats": {"count": 0}}}

## The events the test counts (the TS `heard`), in its order.
const HEARD: Array[String] = ["bark", "barkHit", "bump", "bandFlinch", "bandPoop", "ambushScare", "ambushLeave"]

const BAND: Dictionary = {
	"warnFrom": 0.25,
	"at": 0.5,
	"until": 0.62,
	"band": ["bagnaskiz", "jack", "watson"],
	"voices": [{"who": "jack", "text": "HE'S COMING!"}],
	"now": "NOW!",
}

## The walk's press of BARK, kept until the walk takes it (as Input keeps it, INPUT.ACTION_TTL s).
class Presses extends SvInput:
	var pending: bool = false
	var taken: int = 0

	func press() -> void:
		pending = true

	func consume_any(_actions: Array) -> bool:
		if not pending:
			return false
		pending = false
		taken += 1
		return true

## A WorldAccess whose add_entity and remove_entity do nothing (the TS's), but keep what was added, to free it.
class FakeWorld extends RefCounted:
	var map: GameMap
	var player: Zampano
	var events: Emitter = Emitter.new()
	var added: Array[Entity] = []

	func _init(p_map: GameMap, p_player: Zampano) -> void:
		map = p_map
		player = p_player

	func add_entity(e: Entity) -> void:
		added.push_back(e)

	func remove_entity(_e: Entity) -> void:
		pass

## The TS fake's `hunger: { lose: () => false }`.
class FakeHunger extends Needs.Hunger:
	func lose(_amount: float) -> bool:
		return false

## The TS fake rules: stats (barkHits, coins, time at 0), addScore and loseLife doing nothing, hunger.lose false,
## dropPoop recording the pile.
class FakeRules extends Rules:
	var piles: Array[SvProjection.Vec2] = []

	func _init(world: FakeWorld) -> void:
		super(world, NO_TREATS)
		hunger = FakeHunger.new()

	func add_score(_amount: float, _x: float, _y: float, _label: String = "") -> void:
		pass

	func lose_life() -> void:
		pass

	func drop_poop(x: float, y: float) -> Items.PoopPile:
		piles.push_back(SvProjection.Vec2.new(x, y))
		return null

## The TS `walk()`'s result.
class Walk extends RefCounted:
	var map: GameMap
	var player: Zampano
	var world: FakeWorld
	var heard: Dictionary[String, int] = {}
	var rules: FakeRules
	var threats: Threats
	var ambush: Ambush = null
	var input: Presses = Presses.new()
	## A pug a test made (freed at the end).
	var pug: Critters.Bagnaskiz = null

	var piles: Array[SvProjection.Vec2]:
		get:
			return rules.piles

	## The trace (the fixture's records): its doubles (BB_FIELDS of the dump) and discrete lines.
	var values: PackedFloat64Array = PackedFloat64Array()
	var lines: Array[String] = []

	## The Green Zone's step for the bark: his legs and states (Rules), then the threats, then the band.
	func step(n: int = 1) -> void:
		for k: int in n:
			player.set_intent(0, 0)
			player.update_movement(DT, map)
			threats.update(DT, input)
			if ambush != null:
				ambush.update(DT)
			record()

	## One record of the trace, as the dump's `rec` makes it: after each inner step, and once at the end of a case.
	func record() -> void:
		var p: Zampano = player
		var a: Ambush = ambush
		var roaming: Critters.Bagnaskiz = threats.pug
		var at: Array[float] = []
		for k: int in 3:
			var m: Actor = a.band[k].actor if a != null and k < a.band.size() else null
			at.push_back(m.gx if m != null else NAN)
			at.push_back(m.gy if m != null else NAN)
		values.append_array([p.gx, p.gy, p.state_duration, a.director.cut_by if a != null else 0.0, at[0], at[1], at[2],
			at[3], at[4], at[5], roaming.gx if roaming != null else NAN, roaming.gy if roaming != null else NAN])
		var parts: PackedStringArray = PackedStringArray([p.facing, p.state, str(p.controllable),
			a.director.phase if a != null else "-"])
		for h: String in HEARD:
			parts.push_back(str(heard[h]))
		parts.append_array([str(piles.size()), str(input.pending), str(input.taken), str(SvRandom.draws),
			roaming.state if roaming != null else "-", JsNumber.to_str(roaming.hits) if roaming != null else "-",
			str(a.band.size()) if a != null else "-"])
		lines.push_back("|".join(parts))

	func dispose() -> void:
		for e: Entity in world.added:
			if is_instance_valid(e):
				e.free()
		world.added.clear()
		if pug != null and is_instance_valid(pug):
			pug.free()
		player.free()
		world.events.clear()

func _init() -> void:
	# The textures the walk's entities show (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("zampano_idle_S_0") or not Textures.textures.has("bagnaskiz_idle_S_0"):
		Build.build_global_textures("current")

## An open park, 30 x 30, the start in one corner and the exit in the other.
static func _park() -> GameMap:
	var rows: Array[String] = []
	for j: int in 32:
		var row: String = ""
		for i: int in 32:
			if i == 0 or j == 0 or i == 31 or j == 31:
				row += "#"
			elif i == 29 and j == 29:
				row += "S"
			elif i == 2 and j == 2:
				row += "E"
			else:
				row += "."
		rows.push_back(row)
	var level: Level.LevelData = Level.parse_ascii_map(rows)
	level.def = {"id": "t"}
	return GameMap.new(level)

static func _view() -> Dictionary:
	return {"w": 216.0, "h": 400.0}

func _walk(band: bool = false) -> Walk:
	SvRandom.seed(1)
	var w: Walk = Walk.new()
	var map: GameMap = _park()
	w.map = map
	# A spot a little past the middle of the walk (NOW! fires there at once).
	var spot: SvProjection.Vec2 = SvProjection.Vec2.new(15.5, 15.5)
	for j: int in range(1, 31):
		for i: int in range(1, 31):
			if absf(map.progress_at(i + 0.5, j + 0.5) - 0.52) < absf(map.progress_at(spot.x, spot.y) - 0.52):
				spot = SvProjection.Vec2.new(i + 0.5, j + 0.5)
	w.player = Zampano.new(spot.x, spot.y)
	w.world = FakeWorld.new(map, w.player)
	var heard: Dictionary[String, int] = w.heard
	for k: String in HEARD:
		heard[k] = 0
		w.world.events.on(k, func() -> void: heard[k] += 1)
	w.rules = FakeRules.new(w.world)
	w.threats = Threats.new(w.world, w.rules, LEVEL)
	if band:
		w.ambush = Ambush.new(w.world, w.rules, BAND, float(LEVEL["seed"]), func() -> Dictionary: return _view())
	w.threats.band = w.ambush
	return w

## The fixture green_zone/bark_back (scripts/godot/dump/green_zone.dump.ts, `barkBack`): the TS walks of the it()s
## below, Math.random seeded with 1 as `_walk` seeds SvRandom, traced the same way (Walk.record). The case `name` is
## compared with this walk's trace: the discrete line exactly, the doubles (his place, the action's length, the fright's
## cut, the band's and the pug's places) within 1e-6; the first difference is named.
func _check_trace(w: Walk, name: String) -> void:
	w.record()
	var layout: Dictionary = Fixtures.load("green_zone/bark_back")
	var values: PackedFloat64Array = Fixtures.doubles("green_zone/bark_back.bin")
	if layout == null:
		return
	var fields: Array = layout["fields"]
	var names: Array = layout["discrete"]
	var nf: int = fields.size()
	var offset: int = 0
	var want: Dictionary = {}
	for c: Dictionary in layout["cases"]:
		if str(c["name"]) == name:
			want = c
			break
		offset += int(c["records"]) * nf
	if want.is_empty():
		check(false, "no case %s in green_zone/bark_back" % name)
		return
	var want_lines: Array = want["lines"]
	check_eq(w.lines.size(), want_lines.size(), "%s: the records" % name)
	for r: int in mini(w.lines.size(), want_lines.size()):
		var got: PackedStringArray = w.lines[r].split("|")
		var wanted: PackedStringArray = str(want_lines[r]).split("|")
		for f: int in names.size():
			if got[f] != wanted[f]:
				check(false, "%s: record %d: %s %s, want %s" % [name, r, names[f], got[f], wanted[f]])
				return
		for f: int in nf:
			var a: float = w.values[r * nf + f]
			var b: float = values[offset + r * nf + f]
			if not ((is_nan(a) and is_nan(b)) or absf(a - b) <= 1e-6):
				check(false, "%s: record %d: %s %s, want %s" % [name, r, fields[f], String.num(a, 17), String.num(b, 17)])
				return

# --- the real Zampano: the rule and his states agree ---------------------------------------------------------------

func test_held_by_the_pug_or_the_band_he_may_bark_peeing_squatting_drinking_fetching_or_leaving_he_may_not() -> void:
	var w: Walk = _walk()
	var player: Zampano = w.player
	var states: Array[String] = ["free", "bark", "eat", "sniff", "pee", "poop", "fetch", "hurt", "scared", "drink", "exit"]
	var may: Array[String] = []
	for s: String in states:
		player.start_action(s, 1)
		if ThreatLogic.bark_allowed(player.state, player.controllable, 0):
			may.push_back(s)
	var want: Array[String] = ["free", "bark", "eat", "sniff", "hurt", "scared"]
	check_eq(may, want)
	w.dispose()

# --- Bagnaskiz bumps him: he barks back at once ----------------------------------------------------------------------

func test_a_bump_from_behind_the_press_barks_through_the_flinch_turned_to_the_pug_and_hits_him() -> void:
	var w: Walk = _walk()
	var player: Zampano = w.player
	player.face("N")
	# The pug right behind him (south on the screen), touching: he bumps on the next step.
	var back: SvProjection.Vec2 = SvProjection.dir_to_grid_vector("S")
	var pug: Critters.Bagnaskiz = Critters.Bagnaskiz.new(player.gx + back.x * 0.5, player.gy + back.y * 0.5)
	w.pug = pug
	pug.target = SvProjection.Vec2.new(player.gx, player.gy)
	w.threats.pug = pug
	w.step()
	check_eq(w.heard["bump"], 1, "bumped")
	check_eq(player.state, "hurt")
	check_eq(player.facing, "N")
	# Inside the 0.35 s flinch: the press is taken and he barks.
	w.input.press()
	w.step()
	check_eq(w.input.taken, 1, "the press taken")
	check_eq(w.heard["bark"], 1, "barked")
	check_eq(player.state, "bark")
	check_eq(player.controllable, true)
	# Turned to the pug behind him: the pug is in his bark's cone.
	var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(player.facing)
	check(ThreatLogic.in_bark_cone(player.gx, player.gy, f.x, f.y, pug.gx, pug.gy, Config.BARK.RANGE,
		Config.BARK.HALF_ANGLE), "the pug in the bark's cone")
	# The wave travels: a hit within a few steps.
	w.step(20)
	check_eq(w.heard["barkHit"], 1, "a hit")
	check_bits(pug.hits, 1)
	_check_trace(w, "bump")
	w.dispose()

func test_free_he_barks_where_he_faces_no_aim_help_the_pug_behind_him_is_missed() -> void:
	var w: Walk = _walk()
	var player: Zampano = w.player
	player.face("N")
	var back: SvProjection.Vec2 = SvProjection.dir_to_grid_vector("S")
	var pug: Critters.Bagnaskiz = Critters.Bagnaskiz.new(player.gx + back.x * 2, player.gy + back.y * 2)
	w.pug = pug
	pug.target = SvProjection.Vec2.new(pug.gx, pug.gy)
	w.threats.pug = pug
	w.input.press()
	w.step()
	check_eq(w.heard["bark"], 1, "barked")
	check_eq(player.facing, "N")
	w.step(30)
	check_bits(pug.hits, 0)
	_check_trace(w, "missed")
	w.dispose()

# --- a press is kept until the bark can go (not thrown away) --------------------------------------------------------

func test_pressed_while_he_pees_no_bark_then_the_bark_as_soon_as_the_pee_is_over() -> void:
	var w: Walk = _walk()
	var player: Zampano = w.player
	player.start_action("pee", 0.2)
	check_bits(w.threats.bark_readiness, 0)
	w.input.press()
	w.step(3)
	check_eq(w.input.pending, true, "the press kept")
	check_eq(w.heard["bark"], 0)
	w.step(12)
	check(player.state != "pee", "the pee over")
	check_eq(w.input.taken, 1, "the press taken")
	check_eq(w.heard["bark"], 1, "barked")
	_check_trace(w, "pee")
	w.dispose()

func test_pressed_in_the_cooldown_the_bark_when_it_runs_down_within_what_input_keeps() -> void:
	var w: Walk = _walk()
	w.input.press()
	w.step()
	check_eq(w.heard["bark"], 1, "the first bark")
	var left: int = int(ceilf((Config.BARK.COOLDOWN - Config.INPUT.ACTION_TTL) / DT)) + 1
	w.step(left)
	w.input.press()
	w.step()
	check_eq(w.heard["bark"], 1, "still in the cooldown")
	check_eq(w.input.pending, true, "the press kept")
	w.step(int(ceilf(Config.INPUT.ACTION_TTL / DT)))
	check_eq(w.heard["bark"], 2, "the second bark")
	_check_trace(w, "cooldown")
	w.dispose()

func test_the_bark_buttons_ring_ready_while_frightened_or_bumped_empty_while_peeing() -> void:
	var w: Walk = _walk()
	w.player.start_action("scared", 2)
	check_bits(w.threats.bark_readiness, 1)
	w.player.start_action("hurt", 0.35)
	check_bits(w.threats.bark_readiness, 1)
	w.player.start_action("drink", 0.6)
	check_bits(w.threats.bark_readiness, 0)
	w.dispose()

# --- the band's fright: he barks back -------------------------------------------------------------------------------

## Walks into the ambush: NOW!, the rush, until the fright starts.
func _to_the_fright() -> Walk:
	var w: Walk = _walk(true)
	w.step()
	check_eq(w.ambush.director.phase, "jump")
	var k: int = 0
	while k < 200 and w.ambush.director.phase != "scare":
		w.step()
		k += 1
	check_eq(w.ambush.director.phase, "scare")
	check_eq(w.player.state, "scared")
	return w

## Steps until they leave; the fright's length (s).
func _fright(w: Walk, bark_every: float = 0.0) -> float:
	var t: float = 0.0
	while w.ambush.director.phase == "scare" and t < 10:
		if bark_every > 0 and int(JsMath.round(t / DT)) % int(JsMath.round(bark_every / DT)) == 0:
			w.input.press()
		w.step()
		t += DT
	return t

func test_never_barking_the_fright_is_as_it_was_frozen_scare_time_six_piles() -> void:
	var w: Walk = _to_the_fright()
	check_bits(w.player.state_duration, Config.AMBUSH.SCARE_TIME)
	var t: float = _fright(w)
	# toBeCloseTo(SCARE_TIME, 1): within 0.05.
	check(absf(t - Config.AMBUSH.SCARE_TIME) < 0.05, "the fright lasts SCARE_TIME (%s s)" % t)
	check_eq(w.heard["bandFlinch"], 0, "no flinch")
	check_eq(w.piles.size(), 3 * int(Config.AMBUSH.POOPS_EACH), "six piles")
	_check_trace(w, "fright_never")
	w.dispose()

func test_a_bark_in_the_fright_he_is_free_at_once_the_nearest_is_reached_it_flinches_and_the_fright_runs_shorter() -> void:
	var w: Walk = _to_the_fright()
	var before: Array[float] = []
	for m: Ambush.Member in w.ambush.band:
		before.push_back(m.poop_in)
	w.input.press()
	w.step()
	check_eq(w.heard["bark"], 1, "barked")
	check_eq(w.player.state, "bark")
	check_eq(w.player.controllable, true)
	check(w.heard["bandFlinch"] >= 1, "one flinched at least")
	# toBeCloseTo(BARK_BACK_CUT, 9).
	check_abs(w.ambush.director.cut_by, Config.AMBUSH.BARK_BACK_CUT, 5e-10, "the fright cut")
	# The ones reached hold their next pile.
	var held: int = 0
	for k: int in w.ambush.band.size():
		if w.ambush.band[k].poop_in > before[k]:
			held += 1
	check_eq(held, w.heard["bandFlinch"], "the ones reached hold their pile")
	# The bark over, he walks again.
	w.step(int(ceilf(Config.BARK.ANIM_TIME / DT)) + 1)
	check_eq(w.player.state, "free")
	var from_x: float = w.player.gx
	var from_y: float = w.player.gy
	w.player.set_intent(0, -1)
	for k: int in 10:
		w.player.update_movement(DT, w.map)
	check(JsMath.hypot(w.player.gx - from_x, w.player.gy - from_y) > 0.1, "he walks")
	_check_trace(w, "fright_once")
	w.dispose()

func test_barking_back_all_through_the_fright_they_leave_sooner_and_drop_fewer_piles() -> void:
	var w: Walk = _to_the_fright()
	var t: float = _fright(w, Config.BARK.COOLDOWN + 2 * DT)
	check(w.heard["bark"] >= 2, "barked twice at least")
	check(w.heard["bandFlinch"] >= 2, "two flinches at least")
	check(t < Config.AMBUSH.SCARE_TIME - Config.AMBUSH.BARK_BACK_CUT, "they leave sooner (%s s)" % t)
	check(t >= Config.AMBUSH.SCARE_MIN - DT, "not before SCARE_MIN (%s s)" % t)
	check(w.piles.size() < 3 * int(Config.AMBUSH.POOPS_EACH), "fewer piles (%d)" % w.piles.size())
	_check_trace(w, "fright_all")
	w.dispose()

func test_a_bark_in_the_rush_that_reaches_them_counts_in_the_fright_he_is_frozen_for_less() -> void:
	var w: Walk = _walk(true)
	w.step()
	check_eq(w.ambush.director.phase, "jump")
	# Wait until one of them is in reach and in front of him, then bark.
	var barked: bool = false
	var k: int = 0
	while k < 200 and w.ambush.director.phase == "jump":
		var near: Ambush.Member = null
		for m: Ambush.Member in w.ambush.band:
			if JsMath.hypot(m.actor.gx - w.player.gx, m.actor.gy - w.player.gy) < Config.AMBUSH.BARK_BACK_RANGE - 0.3:
				near = m
				break
		if not barked and near != null:
			# Free in the rush he barks where he faces: face that one.
			w.player.face(SvProjection.dir_from_grid_vector(near.actor.gx - w.player.gx, near.actor.gy - w.player.gy))
			w.input.press()
			barked = true
		w.step()
		k += 1
	check(barked, "he barked in the rush")
	check(w.heard["bandFlinch"] >= 1, "one flinched at least")
	check_eq(w.ambush.director.phase, "scare")
	check_eq(w.player.state, "scared")
	# toBeCloseTo(SCARE_TIME - BARK_BACK_CUT, 9).
	check_abs(w.player.state_duration, Config.AMBUSH.SCARE_TIME - Config.AMBUSH.BARK_BACK_CUT, 5e-10, "frozen for less")
	_check_trace(w, "rush")
	w.dispose()
