## Port of tests/threats.test.ts
extends TestCase
## ThreatLogic (godot/src/systems/green_zone/threat_logic.gd): every it() of tests/threats.test.ts as a test_* method,
## then the fixtures of scripts/godot/dump/threats.dump.ts (the TS's threatLogic.ts in the harness's Chromium):
## - `threats/angles`: fleeDirection's 16 directions (the angle exactly, its cosine and sine within check_near);
## - `threats/flee`: flee_direction over LEVEL_1's map and the test's 9 x 6 map, inputs made here by the dump's generator
##   (`FleeGen` below: the same Rng draws in the same order), `random` the SvRandom stream seeded as the dump seeds the
##   harness's: the direction chosen and the draws made compared exactly, the components within check_near;
## - `threats/cone`: in_bark_cone over 0.25 grids round two origins for 13 facings and 4 cones, and its edge cases;
## - `threats/bark`: held_by_bully, bark_allowed, bark_readiness, bark_aims over every Zampanò state;
## - `threats/nearest`: nearest_bully over 300 seeded sets, ties and edge cases (exact: hypot is V8's);
## - `threats/magnet`: magnet_pull (Math.pow: check_near);
## - `threats/waves`, `threats/attack`: the two directors stepped over scripted sequences, every field each step
##   (only + - * /, comparisons, max and min: exact); the waves include 40 on 5 milestones, so the sort must be stable.
## A discrete result that flips only because its input sat on a boundary within float noise would be listed in
## FLEE_FLIPS or CONE_FLIPS with the reason; none does.

## Calls of flee_direction whose choice may differ from the TS's (float noise between two scores): "<map>:<call>" ->
## the reason. Empty: every choice is the TS's.
const FLEE_FLIPS: Dictionary[String, String] = {}
## Cone tests whose result may differ (the cosine on the half-angle's within float noise). Empty.
const CONE_FLIPS: Dictionary[String, String] = {}

## The test's map (tests/threats.test.ts, "flee direction").
const SMALL: Array = ["#########", "#S......#", "#.......#", "#.......#", "#......E#", "#########"]

func _small_map() -> GameMap:
	var lvl: Level.LevelData = Level.parse_ascii_map(SMALL)
	lvl.def = {"id": "t"}
	return GameMap.new(lvl)

## A constant `random` (the TS's `() => 0.5`).
static func _half() -> float:
	return 0.5

# --- tests/threats.test.ts, "bark cone" ---------------------------------------------------------------------------------

func test_hits_targets_in_front_within_range() -> void:
	check_eq(ThreatLogic.in_bark_cone(0, 0, 1, 0, 2, 0, 2.8, 0.75), true)
	check_eq(ThreatLogic.in_bark_cone(0, 0, 1, 0, 2, 0.5, 2.8, 0.75), true)

func test_misses_targets_behind_to_the_side_or_too_far() -> void:
	check_eq(ThreatLogic.in_bark_cone(0, 0, 1, 0, -2, 0, 2.8, 0.75), false)
	check_eq(ThreatLogic.in_bark_cone(0, 0, 1, 0, 0, 2, 2.8, 0.75), false)
	check_eq(ThreatLogic.in_bark_cone(0, 0, 1, 0, 3, 0, 2.8, 0.75), false)

func test_always_hits_when_touching() -> void:
	check_eq(ThreatLogic.in_bark_cone(0, 0, 1, 0, -0.2, 0.1, 2.8, 0.75), true)

# --- "ball magnet" ------------------------------------------------------------------------------------------------------

func test_is_zero_outside_strongest_at_the_ball_and_monotonic() -> void:
	var radius: float = Config.BALL.MAGNET_RADIUS
	var strength: float = Config.BALL.MAGNET_STRENGTH
	check_bits(ThreatLogic.magnet_pull(radius, radius, strength), 0.0)
	# toBeCloseTo(v, 9): within 5e-10.
	check(absf(ThreatLogic.magnet_pull(0, radius, strength) - strength) < 5e-10, "strongest at the ball")
	var prev: float = INF
	var d: float = 0.0
	while d < radius:
		var p: float = ThreatLogic.magnet_pull(d, radius, strength)
		check(p <= prev, "monotonic at %s" % d)
		prev = p
		d += 0.25

func test_running_escapes_walking_near_the_ball_does_not() -> void:
	check(Config.PLAYER.RUN_SPEED > Config.BALL.MAGNET_STRENGTH, "running escapes")
	check(ThreatLogic.magnet_pull(0.6, Config.BALL.MAGNET_RADIUS, Config.BALL.MAGNET_STRENGTH) > Config.PLAYER.WALK_SPEED,
		"walking near the ball does not")

# --- "flee direction" ---------------------------------------------------------------------------------------------------

func test_runs_away_from_the_chaser() -> void:
	var m: GameMap = _small_map()
	var d: SvProjection.Vec2 = ThreatLogic.flee_direction(m, 4.5, 2.5, 2.5, 2.5, SvProjection.Vec2.new(0, 0), 0.22,
		func() -> float: return _half())
	check(d.x > 0.5, "x %s > 0.5" % d.x)

func test_avoids_walls() -> void:
	var m: GameMap = _small_map()
	var d: SvProjection.Vec2 = ThreatLogic.flee_direction(m, 7.4, 2.5, 5.5, 2.5, SvProjection.Vec2.new(1, 0), 0.22,
		func() -> float: return _half())
	check_eq(m.circle_blocked(7.4 + d.x * 0.6, 2.5 + d.y * 0.6, 0.22), false)

# --- "attack director" --------------------------------------------------------------------------------------------------

func test_starts_when_health_drops_below_the_threshold_and_ends_only_after_the_pug_left_and_health_recovered() -> void:
	var thr: float = Config.ATTACK.HEALTH_THRESHOLD
	var a: ThreatLogic.AttackDirector = ThreatLogic.AttackDirector.new(thr, null)
	check_eq(a.update(1, 1, 0, true), "")
	check_eq(a.update(1, thr - 0.01, 0, true), "start")
	check(a.intensity(thr - 0.01) > Config.ATTACK.BASE_INTENSITY, "intensity above the base")
	# Pug still around -> keeps going even if healthy.
	check_eq(a.update(1, 1, 0, false), "")
	# Pug gone but zone still sick -> keeps going.
	check_eq(a.update(1, thr - 0.02, 0, true), "")
	check_eq(a.update(1, 1, 0, true), "end")
	check_bits(a.intensity(0.5), 0.0)

func test_respects_the_cooldown() -> void:
	var a: ThreatLogic.AttackDirector = ThreatLogic.AttackDirector.new(0.95, null)
	a.update(1, 0.9, 0, true)
	a.update(1, 1, 0, true)
	check_eq(a.update(1, 0.9, 0, true), "")
	check_eq(a.update(Config.ATTACK.COOLDOWN - 2, 0.9, 0, true), "")
	check_eq(a.update(1.5, 0.9, 0, true), "start")

func test_fires_the_scripted_attack_once() -> void:
	var a: ThreatLogic.AttackDirector = ThreatLogic.AttackDirector.new(0.95, 0.5)
	check_eq(a.update(1, 1, 0.4, true), "")
	check_eq(a.update(1, 1, 0.55, true), "start")
	check_eq(a.update(1, 1, 0.6, true), "end")
	check_eq(a.update(Config.ATTACK.COOLDOWN + 1, 1, 0.8, true), "")

func test_intensity_grows_with_the_deficit() -> void:
	var a: ThreatLogic.AttackDirector = ThreatLogic.AttackDirector.new(0.95, null)
	a.update(1, 0.9, 0, false)
	check(absf(a.intensity(0.95) - Config.ATTACK.BASE_INTENSITY) < 5e-10, "base intensity at the threshold")
	check(absf(a.intensity(0.95 - Config.ATTACK.FULL_INTENSITY_DEFICIT) - 1) < 5e-10, "full at the full deficit")

# --- "pollution wave director" ------------------------------------------------------------------------------------------

func _test_waves() -> Array:
	return [
		{"progress": 0.7, "count": 3, "radius": 3, "strength": 0.9, "distance": [2, 8]},
		{"progress": 0.2, "count": 1, "radius": 2, "strength": 0.7, "distance": [3, 6]},
		{"progress": 0.45, "count": 2, "radius": 2.5, "strength": 0.8, "distance": [3, 7]},
	]

## The waves' progress values, as the TS's `.map((w) => w.progress)`.
static func _progresses(waves: Array[Dictionary]) -> Array[float]:
	var out: Array[float] = []
	for w: Dictionary in waves:
		out.append(float(w["progress"]))
	return out

func test_sorts_milestones_and_emits_each_wave_exactly_once() -> void:
	var d: ThreatLogic.PollutionWaveDirector = ThreatLogic.PollutionWaveDirector.new(_test_waves())
	check_eq(d.remaining, 3)
	check_eq(d.update(0.1).size(), 0)
	var w1: Array[float] = [0.2]
	var w2: Array[float] = [0.45]
	var w3: Array[float] = [0.7]
	check_eq(_progresses(d.update(0.21)), w1)
	check_eq(_progresses(d.update(0.6)), w2)
	check_eq(d.update(0.6).size(), 0)
	check_eq(_progresses(d.update(1)), w3)
	check_eq(d.remaining, 0)

func test_returns_every_crossed_milestone_after_a_large_progress_jump() -> void:
	var d: ThreatLogic.PollutionWaveDirector = ThreatLogic.PollutionWaveDirector.new(_test_waves())
	var want: Array[float] = [0.2, 0.45, 0.7]
	check_eq(_progresses(d.update(0.8)), want)

# --- "the bark rule: held by a bully he still barks" --------------------------------------------------------------------

## Zampanò's states and whether each one lets him move (entities/zampano.gd, LOCKS_MOVEMENT; test_bark_back.gd checks
## the same against the real Zampano).
const STATES: Array = [
	["free", true],
	["bark", true],
	["eat", true],
	["sniff", true],
	["pee", false],
	["poop", false],
	["fetch", false],
	["hurt", false],
	["scared", false],
	["drink", false],
	["exit", false],
]
const HOLDS: Array[String] = ["pee", "poop", "fetch", "drink", "exit"]

func test_barks_free_and_held_by_a_bully_off_its_cooldown() -> void:
	var allowed: Array[String] = []
	var held: Array[String] = []
	for s: Array in STATES:
		if ThreatLogic.bark_allowed(s[0], s[1], 0):
			allowed.append(s[0])
		if ThreatLogic.held_by_bully(s[0]):
			held.append(s[0])
	var want_allowed: Array[String] = ["free", "bark", "eat", "sniff", "hurt", "scared"]
	check_eq(allowed, want_allowed)
	check_eq(ThreatLogic.held_by_bully("hurt") and ThreatLogic.held_by_bully("scared"), true)
	var want_held: Array[String] = ["hurt", "scared"]
	check_eq(held, want_held)

func test_a_pee_a_squat_a_drink_a_fetch_or_the_exit_still_hold_the_bark() -> void:
	for state: String in HOLDS:
		check_eq(ThreatLogic.bark_allowed(state, false, 0), false, state)

func test_never_during_the_cooldown_whatever_holds_him() -> void:
	for s: Array in STATES:
		check_eq(ThreatLogic.bark_allowed(s[0], s[1], 0.01), false, s[0])
		check_eq(ThreatLogic.bark_allowed(s[0], s[1], Config.BARK.COOLDOWN), false, s[0])
	# Run down (a step can take it just under 0): it goes.
	check_eq(ThreatLogic.bark_allowed("free", true, -0.005), true)

func test_the_bark_buttons_ring_the_cooldown_run_down_empty_while_the_bark_is_held_by_a_pee_a_squat() -> void:
	var full: float = Config.BARK.COOLDOWN
	check_bits(ThreatLogic.bark_readiness("free", true, 0, full), 1.0)
	check_bits(ThreatLogic.bark_readiness("free", true, -0.01, full), 1.0)
	check_bits(ThreatLogic.bark_readiness("bark", true, full, full), 0.0)
	check(absf(ThreatLogic.bark_readiness("free", true, full / 2, full) - 0.5) < 5e-10, "half way")
	# Frightened or bumped he can bark: the ring says so.
	check_bits(ThreatLogic.bark_readiness("scared", false, 0, full), 1.0)
	check_bits(ThreatLogic.bark_readiness("hurt", false, 0, full), 1.0)
	for state: String in HOLDS:
		check_bits(ThreatLogic.bark_readiness(state, false, 0, full), 0.0, state)
	# Every state agrees with the rule: full ring <=> a press barks now.
	for s: Array in STATES:
		check_eq(ThreatLogic.bark_readiness(s[0], s[1], 0, full) == 1, ThreatLogic.bark_allowed(s[0], s[1], 0), s[0])

func test_aims_at_a_bully_only_while_one_holds_him_or_the_band_frightens_him() -> void:
	check_eq(ThreatLogic.bark_aims("hurt", false), true)
	check_eq(ThreatLogic.bark_aims("scared", false), true)
	check_eq(ThreatLogic.bark_aims("free", true), true)
	for state: String in ["free", "bark", "eat", "sniff"]:
		check_eq(ThreatLogic.bark_aims(state, false), false, state)

# --- "the nearest bully in reach" ---------------------------------------------------------------------------------------

## A BullySpot with a name, as the TS test's objects ({ x, y, reach, who }).
class Who extends ThreatLogic.BullySpot:
	var who: String

	func _init(p_x: float, p_y: float, p_reach: float, p_who: String) -> void:
		super(p_x, p_y, p_reach)
		who = p_who

static func _who(o: Object) -> String:
	return "" if o == null else (o as Who).who

func test_picks_the_nearest_within_its_own_reach_none_out_of_reach() -> void:
	var pug: Who = Who.new(2, 0, Config.BARK.RANGE, "pug")
	var far: Who = Who.new(0, 3.2, Config.AMBUSH.BARK_BACK_RANGE, "jack")
	check_eq(_who(ThreatLogic.nearest_bully(0, 0, [far, pug])), "pug")
	# The band reaches farther than the pug: at 3.2 tiles only a band member is answered.
	check_eq(_who(ThreatLogic.nearest_bully(0, 0, [Who.new(3.2, pug.y, pug.reach, pug.who), far])), "jack")
	check_eq(ThreatLogic.nearest_bully(0, 0, [Who.new(3, pug.y, pug.reach, pug.who)]), null)
	check_eq(ThreatLogic.nearest_bully(0, 0, [Who.new(far.x, Config.AMBUSH.BARK_BACK_RANGE + 0.01, far.reach, far.who)]), null)
	check_eq(ThreatLogic.nearest_bully(0, 0, []), null)

func test_on_a_tie_the_first_listed() -> void:
	var a: Who = Who.new(1, 0, 3, "a")
	var b: Who = Who.new(0, 1, 3, "b")
	check_eq(_who(ThreatLogic.nearest_bully(0, 0, [a, b])), "a")
	check_eq(_who(ThreatLogic.nearest_bully(0, 0, [b, a])), "b")

func test_turned_to_it_8_facings_his_bark_reaches_it_a_bump_from_any_side_is_answered() -> void:
	var cases: Array = [
		[Config.BARK.RANGE - 0.05, Config.BARK.RANGE, Config.BARK.HALF_ANGLE],
		[Config.AMBUSH.BARK_BACK_RANGE - 0.05, Config.AMBUSH.BARK_BACK_RANGE, Config.AMBUSH.BARK_BACK_HALF_ANGLE],
	]
	for k: int in 64:
		var a: float = float(k) / 64.0 * PI * 2.0
		for c: Array in cases:
			var d: float = c[0]
			var tx: float = JsMath.cos(a) * d
			var ty: float = JsMath.sin(a) * d
			var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(SvProjection.dir_from_grid_vector(tx, ty, "N"))
			check_eq(ThreatLogic.in_bark_cone(0, 0, f.x, f.y, tx, ty, c[1], c[2]), true, "k %d, range %s" % [k, c[1]])

# --- fixtures: angles and flee ------------------------------------------------------------------------------------------

func test_angles_fixture() -> void:
	var rows: Array = Fixtures.load("threats/angles")
	check_eq(rows.size(), 16)
	for row: Array in rows:
		var k: int = int(row[0])
		var a: float = float(k) / 16.0 * PI * 2.0
		check_bits(a, row[1], "angle %d" % k)
		check_near(JsMath.cos(a), row[2], "cos %d" % k)
		check_near(JsMath.sin(a), row[3], "sin %d" % k)

const CURRENTS: Array = [[1.0, 0.0], [0.0, 1.0], [-1.0, 0.0], [0.0, -1.0], [0.6, 0.8], [-0.8, 0.6]]
## The grid's chasers: [ox, oy, current x, current y].
const GRID_CHASERS: Array = [[-2.0, 0.0, 0.0, 0.0], [2.0, 0.0, 0.0, 0.0], [0.0, -1.5, 1.0, 0.0], [0.7, 0.7, 0.0, -1.0]]

## One call's inputs.
class FleeIn extends RefCounted:
	var x: float
	var y: float
	var fx: float
	var fy: float
	var cx: float
	var cy: float
	var r: float

	func _init(p_x: float, p_y: float, p_fx: float, p_fy: float, p_cx: float, p_cy: float, p_r: float) -> void:
		x = p_x
		y = p_y
		fx = p_fx
		fy = p_fy
		cx = p_cx
		cy = p_cy
		r = p_r

## The dump's `FleeGen`: the map's walkable tiles, those next to ground that is not, and a call's inputs from them.
class FleeGen extends RefCounted:
	var m: GameMap
	var walk: PackedInt32Array = PackedInt32Array()
	var edge: PackedInt32Array = PackedInt32Array()

	func _init(p_m: GameMap) -> void:
		m = p_m
		for j: int in m.height:
			for i: int in m.width:
				if not m.is_walkable(i, j):
					continue
				var k: int = m.index(i, j)
				walk.append(k)
				var nbs: Array = [[i + 1, j], [i - 1, j], [i, j + 1], [i, j - 1]]
				for nb: Array in nbs:
					if m.in_bounds(nb[0], nb[1]) and not m.is_walkable(nb[0], nb[1]):
						edge.append(k)
						break

	func input(rng: Rng) -> FleeIn:
		var c: float = rng.next()
		var x: float
		var y: float
		if c < 0.9:
			var list: PackedInt32Array = edge if c < 0.55 and edge.size() > 0 else walk
			var t: int = list[floori(rng.next() * list.size())]
			var ti: int = t % m.width
			var tj: int = floori(float(t - ti) / float(m.width))
			x = ti + rng.next()
			y = tj + rng.next()
		else:
			x = rng.next() * m.width
			y = rng.next() * m.height
		var fx: float
		var fy: float
		if rng.next() < 0.05:
			fx = x
			fy = y
		else:
			fx = x + (rng.next() * 2 - 1) * 3
			fy = y + (rng.next() * 2 - 1) * 3
		var cx: float = 0.0
		var cy: float = 0.0
		var mo: float = rng.next()
		if mo >= 0.3 and mo < 0.6:
			cx = rng.next() * 2 - 1
			cy = rng.next() * 2 - 1
		elif mo >= 0.6:
			var cur: Array = CURRENTS[floori(rng.next() * CURRENTS.size())]
			cx = cur[0]
			cy = cur[1]
		var rr: float = rng.next()
		var r: float = Config.CAT.RADIUS if rr < 0.35 else (Config.BAGNASKIZ.RADIUS if rr < 0.6 else 0.1 + rng.next() * 0.4)
		return FleeIn.new(x, y, fx, fy, cx, cy, r)

## The index k of a result among the 16 directions (as flee_direction computes them), -1 for {0, 0}, -2 for neither.
static func _dir_index(v: SvProjection.Vec2) -> int:
	for k: int in 16:
		var a: float = float(k) / 16.0 * PI * 2.0
		if v.x == JsMath.cos(a) and v.y == JsMath.sin(a):
			return k
	if v.x == 0.0 and v.y == 0.0:
		return -1
	return -2

## _lib.ts fnv1a over bytes.
static func _fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## The dump's `fleeRun`: the calls with SvRandom seeded with `seed_value`, checked against `out` (two characters a
## call: the direction, 'a' + k or '-', and the draws, 'A' + n) and the components against the TS's angles.
func _flee_run(key: String, m: GameMap, seed_value: int, list: Array[FleeIn], want_inputs: int, want_out: String,
		first: Array) -> void:
	var angles: Array = Fixtures.load("threats/angles")
	var ins: PackedByteArray = PackedByteArray()
	ins.resize(list.size() * 7 * 8)
	var at: int = 0
	var bad: Array[String] = []
	var flips: int = 0
	check_eq(want_out.length(), list.size() * 2, key + ": calls")
	SvRandom.seed(seed_value)
	var random: Callable = func() -> float: return SvRandom.random()
	for n: int in list.size():
		var p: FleeIn = list[n]
		for v: float in [p.x, p.y, p.fx, p.fy, p.cx, p.cy, p.r]:
			ins.encode_double(at, v)
			at += 8
		var before: int = SvRandom.draws
		var res: SvProjection.Vec2 = ThreatLogic.flee_direction(m, p.x, p.y, p.fx, p.fy, SvProjection.Vec2.new(p.cx, p.cy), p.r,
			random)
		var draws: int = SvRandom.draws - before
		var k: int = _dir_index(res)
		if k == -2:
			bad.append("%s call %d: a result not among the 16 directions (%s, %s)" % [key, n, res.x, res.y])
			continue
		var want_k: int = -1 if want_out[n * 2] == "-" else want_out.unicode_at(n * 2) - 97
		var want_draws: int = want_out.unicode_at(n * 2 + 1) - 65
		if draws != want_draws:
			bad.append("%s call %d: %d draws, the TS %d" % [key, n, draws, want_draws])
		if k != want_k:
			if FLEE_FLIPS.has("%s:%d" % [key, n]):
				flips += 1
			else:
				bad.append("%s call %d: direction %d, the TS %d (x %s, y %s, from %s, %s, current %s, %s, r %s)" % [key, n, k,
					want_k, p.x, p.y, p.fx, p.fy, p.cx, p.cy, p.r])
			continue
		var tx: float = 0.0 if k < 0 else Fixtures.num(angles[k][2])
		var ty: float = 0.0 if k < 0 else Fixtures.num(angles[k][3])
		if not near(res.x, tx) or not near(res.y, ty):
			bad.append("%s call %d: (%s, %s), the TS (%s, %s)" % [key, n, res.x, res.y, tx, ty])
		if n < first.size():
			var f: Array = first[n]
			check_bits(p.x, f[0], "%s first %d: x" % [key, n])
			check_bits(p.y, f[1], "%s first %d: y" % [key, n])
			check_bits(p.fx, f[2], "%s first %d: fromX" % [key, n])
			check_bits(p.fy, f[3], "%s first %d: fromY" % [key, n])
			check_bits(p.cx, f[4], "%s first %d: current x" % [key, n])
			check_bits(p.cy, f[5], "%s first %d: current y" % [key, n])
			check_bits(p.r, f[6], "%s first %d: radius" % [key, n])
			check_eq(k, int(f[7]), "%s first %d: k" % [key, n])
			check_eq(draws, int(f[8]), "%s first %d: draws" % [key, n])
			check_near(res.x, f[9], "%s first %d: result x" % [key, n])
			check_near(res.y, f[10], "%s first %d: result y" % [key, n])
	check_eq(_fnv1a(ins), want_inputs, key + ": the generator's inputs")
	if flips > 0:
		print("  %s: %d listed flip(s) (FLEE_FLIPS)" % [key, flips])
	for k: int in mini(bad.size(), 12):
		check(false, bad[k])
	check_eq(bad.size(), 0, key + ": calls that differ")

func test_flee_fixture() -> void:
	var cases: Array = Fixtures.load("threats/flee")
	check_eq(cases.size(), 2)
	for c: Dictionary in cases:
		var key: String = c["key"]
		var m: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1)) if key == "greenzone" else _small_map()
		var gen: FleeGen = FleeGen.new(m)
		check_eq(gen.walk.size(), int(c["walk"]), key + ": walkable tiles")
		check_eq(gen.edge.size(), int(c["edge"]), key + ": edge tiles")
		var rng: Rng = Rng.new(c["seed"])
		var list: Array[FleeIn] = []
		for n: int in int(c["calls"]):
			list.append(gen.input(rng))
		_flee_run(key, m, int(c["seed"]), list, int(c["inputs"]), c["out"], c["first"])
		if c.has("grid"):
			var g: Dictionary = c["grid"]
			var grid: Array[FleeIn] = []
			for a: int in 35:
				for b: int in 23:
					var x: float = 0.25 + 0.25 * a
					var y: float = 0.25 + 0.25 * b
					for ch: Array in GRID_CHASERS:
						grid.append(FleeIn.new(x, y, x + float(ch[0]), y + float(ch[1]), ch[2], ch[3], 0.22))
			check_eq(grid.size(), int(g["calls"]), "grid calls")
			_flee_run(key + " grid", m, int(g["seed"]), grid, int(g["inputs"]), g["out"], [])

# --- fixtures: cone, bark, nearest, magnet ------------------------------------------------------------------------------

func test_cone_fixture() -> void:
	var data: Dictionary = Fixtures.load("threats/cone")
	var grid: Array = data["grid"]
	check_eq(grid.size(), 2 * 13 * 4)
	var bad: Array[String] = []
	for gi: int in grid.size():
		var g: Dictionary = grid[gi]
		var px: float = g["origin"][0]
		var py: float = g["origin"][1]
		var fx: float = g["facing"][0]
		var fy: float = g["facing"][1]
		var cone_range: float = g["cone"][0]
		var half: float = g["cone"][1]
		var want: String = g["out"]
		var n: int = 0
		for a: int in 33:
			for b: int in 33:
				var tx: float = px + (a - 16) * 0.25
				var ty: float = py + (b - 16) * 0.25
				var got: bool = ThreatLogic.in_bark_cone(px, py, fx, fy, tx, ty, cone_range, half)
				if got != (want[n] == "1") and not CONE_FLIPS.has("%d:%d" % [gi, n]):
					bad.append("grid %d target %d (%s, %s) facing (%s, %s) cone (%s, %s): %s" % [gi, n, tx, ty, fx, fy, cone_range,
						half, got])
				n += 1
	for k: int in mini(bad.size(), 12):
		check(false, bad[k])
	check_eq(bad.size(), 0, "cone tests that differ")
	var edges: Array = data["edges"]
	for e: Array in edges:
		check_eq(ThreatLogic.in_bark_cone(e[0], e[1], e[2], e[3], e[4], e[5], e[6], e[7]), e[8], str(e))

func test_bark_fixture() -> void:
	var rows: Array = Fixtures.load("threats/bark")
	var seen: Dictionary[String, int] = {}
	for row: Array in rows:
		var kind: String = row[0]
		seen[kind] = seen.get(kind, 0) + 1
		match kind:
			"held":
				check_eq(ThreatLogic.held_by_bully(row[1]), row[2], str(row))
			"allowed":
				check_eq(ThreatLogic.bark_allowed(row[1], row[2], row[3]), row[4], str(row))
			"readiness":
				check_bits(ThreatLogic.bark_readiness(row[1], row[2], row[3], row[4]), row[5], str(row))
			"aims":
				check_eq(ThreatLogic.bark_aims(row[1], row[2]), row[3], str(row))
			_:
				check(false, "unknown row " + kind)
	check_eq(seen.get("held", 0), 13, "held rows")
	check_eq(seen.get("allowed", 0), 13 * 2 * 11, "allowed rows")
	check_eq(seen.get("readiness", 0), 13 * 2 * 11 * 4, "readiness rows")
	check_eq(seen.get("aims", 0), 13 * 2, "aims rows")

func test_nearest_fixture() -> void:
	var rows: Array = Fixtures.load("threats/nearest")
	check_eq(rows.size(), 308)
	for n: int in rows.size():
		var row: Array = rows[n]
		var bullies: Array[ThreatLogic.BullySpot] = []
		for u: Array in row[2]:
			bullies.append(ThreatLogic.BullySpot.new(u[0], u[1], u[2]))
		var got: Object = ThreatLogic.nearest_bully(row[0], row[1], bullies)
		var index: int = -1
		for k: int in bullies.size():
			if is_same(bullies[k], got):
				index = k
				break
		check_eq(index, int(row[3]), "set %d" % n)

func test_magnet_fixture() -> void:
	var rows: Array = Fixtures.load("threats/magnet")
	check_eq(rows.size(), 3 * 51)
	for row: Array in rows:
		check_near(ThreatLogic.magnet_pull(row[0], row[1], row[2]), row[3], str(row))

# --- fixtures: the directors --------------------------------------------------------------------------------------------

func test_waves_fixture() -> void:
	var cases: Array = Fixtures.load("threats/waves")
	# LEVEL_1's, the test's, equal milestones, none, and 40 waves on 5 milestones (more than sort_custom's
	# insertion-sort cutoff of 16: only a stable sort keeps the TS order there).
	check_eq(cases.size(), 5)
	check_eq((cases[4]["waves"] as Array).size(), 40, "the long list with ties")
	# The first list is LEVEL_1's: the same milestones here.
	var level: Array = Levels.LEVEL_1["events"]["pollutionWaves"]
	var first: Array = cases[0]["waves"]
	check_eq(level.size(), first.size(), "LEVEL_1's waves")
	for k: int in mini(level.size(), first.size()):
		for field: String in ["progress", "count", "radius", "strength"]:
			check_bits(float(level[k][field]), float(first[k][field]), "LEVEL_1 wave %d %s" % [k, field])
		for e: int in 2:
			check_bits(float(level[k]["distance"][e]), float(first[k]["distance"][e]), "LEVEL_1 wave %d distance %d" % [k, e])
	for ci: int in cases.size():
		var waves: Array = level if ci == 0 else cases[ci]["waves"]
		for ri: int in (cases[ci]["runs"] as Array).size():
			var steps: Array = cases[ci]["runs"][ri]["steps"]
			var director: ThreatLogic.PollutionWaveDirector = ThreatLogic.PollutionWaveDirector.new(waves)
			for si: int in steps.size():
				var step: Array = steps[si]
				var due: Array[Dictionary] = director.update(step[0])
				var got: Array[int] = []
				for w: Dictionary in due:
					var index: int = -1
					for k: int in waves.size():
						if is_same(waves[k], w):
							index = k
							break
					got.append(index)
				var want: Array[int] = []
				for x: Variant in step[1]:
					want.append(int(x))
				var where: String = "list %d run %d step %d" % [ci, ri, si]
				check_eq(got, want, where + ": due")
				check_eq(director.remaining, int(step[2]), where + ": remaining")
	# The TS's default: no waves.
	var none: ThreatLogic.PollutionWaveDirector = ThreatLogic.PollutionWaveDirector.new()
	check_eq(none.remaining, 0)
	check_eq(none.update(1).size(), 0)

func test_attack_fixture() -> void:
	var cases: Array = Fixtures.load("threats/attack")
	check_eq(cases.size(), 4)
	for ci: int in cases.size():
		var c: Dictionary = cases[ci]
		var a: ThreatLogic.AttackDirector = ThreatLogic.AttackDirector.new(c["threshold"], c["scripted"])
		var steps: Array = c["steps"]
		var signals: int = 0
		for si: int in steps.size():
			var s: Array = steps[si]
			var where: String = "configuration %d step %d" % [ci, si]
			var signal_got: String = a.update(s[0], s[1], s[2], s[3])
			if signal_got != "":
				signals += 1
			check_eq(signal_got, s[4], where + ": signal")
			check_eq(a.state, s[5], where + ": state")
			check_bits(a.elapsed, s[6], where + ": elapsed")
			check_bits(a._cooldown, s[7], where + ": cooldown")
			check_eq(a._scripted_done, s[8], where + ": scriptedDone")
			check_bits(a.intensity(s[1]), s[9], where + ": intensity")
		check(signals >= 4, "configuration %d: the attack starts and ends (%d signals)" % [ci, signals])
