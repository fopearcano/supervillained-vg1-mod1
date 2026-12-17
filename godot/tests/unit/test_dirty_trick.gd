## Port of tests/dirtyTrick.test.ts
extends TestCase
## DirtyTrick (godot/src/systems/combat/dirty_trick.gd) with CutOff and CombatRules: every it() of
## tests/dirtyTrick.test.ts ("Watson's spot", "the trick", "one bully move at a time", "a pile under him", "the trick
## numbers") as a test_* method, then the fixtures of scripts/godot/dump/trick_toll.dump.ts:
## - `trick_toll/spots_field`, `spots_decks`, `spots_deck_to_deck`, `spots_tourney`: trickSpot over the TS test's FIELD
##   and DECKS and the stages of the 4.3 and 2.2 errands, with store sets mirrored round Zampanò (ties in the
##   nearest-first sort), piles, and FIELD's rows at each boundary beside a twin a double past it (a store exactly REACH
##   from his feet and TARGET_MIN from Zampanò, a spot exactly CLEAR and SEEN from him, another store exactly
##   BESIDE - 1e-6 and a pile exactly PILE_GAP from the spot). The store picked (a copy) and null compare exactly, the
##   spot within 4 ulps (its bearing goes through atan2, cos and sin: the platform's maths);
## - `trick_toll/busy`: othersBusy over lists of foes (nulls, routed foes, every phase of a rush, a trick and a toll);
## - `trick_toll/trick`: stepTrick traces stepped as story/walk/combat.ts steps a tricking foe (stepFoe while ready),
##   with barks, blows, staggers, swings and re-arms between the steps; the first scripted to meet every event and
##   boundary exactly (the clock ending exactly in each phase, Zampanò exactly MIN away, a shove exactly SPOT_SLACK from
##   where he squats, no piles left, a routed foe changing nothing). Every field compares exactly: stepTrick and
##   stepFoe are + - / and Math.hypot (JsMath.hypot is V8's exactly);
## - `trick_toll/piles`: stepPile sequences (exactly CONTACT away on an axis, too).
## Not in the TS either: the spot and store trickSpot returns and the ones a trick keeps are new objects, never the
## caller's (the TS's fresh literals); nothing here draws a random number (the TS test makes Math.random throw: here
## SvRandom.draws stays as it was).

const T := Config.COMBAT.TRICK
const DT: float = 1.0 / 60.0
## toBeCloseTo(x, 9): |got - x| < 10^-9 / 2.
const CLOSE_9: float = 5e-10
## toBeCloseTo(x, 6): |got - x| < 10^-6 / 2.
const CLOSE_6: float = 5e-7

## An open field 20 × 8 with a wall in the middle of its lower half (as tests/cutOff.test.ts).
const FIELD_ROWS: Array[String] = [
	"######################",
	"#S...................#",
	"#....................#",
	"#....................#",
	"#....................#",
	"#..........#.........#",
	"#..........#.........#",
	"#..........#.........#",
	"#..........#........E#",
	"######################",
]

## Two decks joined by a gangplank two tiles wide over deep water (4.3's decks, in small).
const DECKS_ROWS: Array[String] = [
	"##############",
	"#S...~~~~....#",
	"#....~~~~....#",
	"#....^^^^....#",
	"#....^^^^....#",
	"#....~~~~....#",
	"#....~~~~...E#",
	"##############",
]

var _field: GameMap = null
var _decks: GameMap = null
## The random draws made before these tests: none of them may draw one.
var _draws: int = SvRandom.draws
## The TS test's SPOT (stepTrick's tests).
var _spot: DirtyTrick.TrickSpot = DirtyTrick.TrickSpot.new(_v(6, 4), _v(7, 4))

static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)

## A typed list of points.
static func _pts(a: Array) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for p: SvProjection.Vec2 in a:
		out.append(p)
	return out

func _the_field() -> GameMap:
	if _field == null:
		_field = GameMap.new(Level.parse_ascii_map(FIELD_ROWS))
	return _field

func _the_decks() -> GameMap:
	if _decks == null:
		_decks = GameMap.new(Level.parse_ascii_map(DECKS_ROWS))
	return _decks

## The spot BESIDE tiles from the store `t`, turned `turn` radians off the way to Zampanò at `p`.
static func _beside(t: SvProjection.Vec2, p: SvProjection.Vec2, turn: float) -> SvProjection.Vec2:
	var a: float = JsMath.atan2(p.y - t.y, p.x - t.x) + turn
	return _v(t.x + JsMath.cos(a) * T.BESIDE, t.y + JsMath.sin(a) * T.BESIDE)

static func _dist(a: SvProjection.Vec2, b: SvProjection.Vec2) -> float:
	return JsMath.hypot(a.x - b.x, a.y - b.y)

static func _pt_text(p: SvProjection.Vec2) -> String:
	return "null" if p == null else "(%s, %s)" % [p.x, p.y]

## toEqual on two points (exactly).
func _check_pt(got: SvProjection.Vec2, want: SvProjection.Vec2, msg: String = "") -> void:
	check(got != null and got.x == want.x and got.y == want.y,
		"%s: %s, expected %s" % [msg, _pt_text(got), _pt_text(want)])

## Nothing drew a random number.
func _pure() -> void:
	check_eq(SvRandom.draws, _draws, "no random draw")

## Every rule a chosen spot keeps.
func _expect_fair(map: GameMap, from: SvProjection.Vec2, p: SvProjection.Vec2, stores: Array[SvProjection.Vec2],
		piles: Array[SvProjection.Vec2], spot: SvProjection.Vec2, why: String = "") -> void:
	check(CutOff.clear_at(map, spot.x, spot.y, T.ROOM), "%s: ROOM round %s" % [why, _pt_text(spot)])
	check(CutOff.clear_way(map, from, spot), "%s: a straight way to %s" % [why, _pt_text(spot)])
	for s: SvProjection.Vec2 in stores:
		check(_dist(s, spot) >= T.BESIDE - 1e-6, "%s: BESIDE from the store %s" % [why, _pt_text(s)])
	for q: SvProjection.Vec2 in piles:
		check(_dist(q, spot) >= T.PILE_GAP, "%s: PILE_GAP from the pile %s" % [why, _pt_text(q)])
	check(_dist(spot, p) >= T.CLEAR, "%s: CLEAR from Zampanò" % why)
	check(_dist(spot, p) <= T.SEEN, "%s: SEEN from Zampanò" % why)

# --- Watson's spot (trickSpot) ----------------------------------------------------------------------------------------

## The describe's foe, Zampanò and store.
const FOE: Array[float] = [10.5, 3.5]
const P: Array[float] = [4.5, 4.5]
const STORE: Array[float] = [8.5, 4.5]

static func _foe() -> SvProjection.Vec2:
	return _v(FOE[0], FOE[1])

static func _p() -> SvProjection.Vec2:
	return _v(P[0], P[1])

static func _store() -> SvProjection.Vec2:
	return _v(STORE[0], STORE[1])

func test_goes_beside_the_store_nearest_zampano_on_his_side() -> void:
	var far: SvProjection.Vec2 = _v(13.5, 2.5)
	var store: SvProjection.Vec2 = _store()
	var stores: Array[SvProjection.Vec2] = _pts([far, store])
	var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_field(), _foe(), _p(), stores, _pts([]))
	check(r != null, "a spot")
	if r == null:
		return
	_check_pt(r.target, store, "the target")
	check(not is_same(r.target, store), "the target is a copy")
	var want: SvProjection.Vec2 = _beside(store, _p(), 0)
	check(absf(r.spot.x - want.x) < CLOSE_9, "spot x %s" % r.spot.x)
	check(absf(r.spot.y - want.y) < CLOSE_9, "spot y %s" % r.spot.y)
	_expect_fair(_the_field(), _foe(), _p(), stores, _pts([]), r.spot)
	_pure()

func test_turns_round_the_store_when_a_wall_is_in_the_way_turns_in_turn() -> void:
	var t: SvProjection.Vec2 = _v(12.6, 4.6)
	var z: SvProjection.Vec2 = _v(9, 7)
	var from: SvProjection.Vec2 = _v(14.5, 3.5)
	for turn: float in [0.0, 0.6, -0.6]:
		var b: SvProjection.Vec2 = _beside(t, z, turn)
		check(not CutOff.clear_at(_the_field(), b.x, b.y, T.ROOM), "turn %s is walled" % turn)
	var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_field(), from, z, _pts([t]), _pts([]))
	check(r != null, "a spot")
	if r == null:
		return
	var want: SvProjection.Vec2 = _beside(t, z, 1.2)
	check(absf(r.spot.x - want.x) < CLOSE_9, "spot x %s" % r.spot.x)
	check(absf(r.spot.y - want.y) < CLOSE_9, "spot y %s" % r.spot.y)
	_expect_fair(_the_field(), from, z, _pts([t]), _pts([]), r.spot)
	_pure()

func test_falls_back_to_the_next_store_when_no_bearing_round_the_first_is_fair() -> void:
	var from: SvProjection.Vec2 = _v(9.5, 7.5)
	var z: SvProjection.Vec2 = _v(9.5, 3.5)
	var boxed: SvProjection.Vec2 = _v(12.5, 7.5)
	var open: SvProjection.Vec2 = _v(5.5, 7.5)
	check(_dist(boxed, z) < _dist(open, z), "boxed is nearer")
	check(DirtyTrick.trick_spot(_the_field(), from, z, _pts([boxed]), _pts([])) == null, "boxed alone: null")
	var stores: Array[SvProjection.Vec2] = _pts([boxed, open])
	var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_field(), from, z, stores, _pts([]))
	check(r != null, "a spot")
	if r == null:
		return
	_check_pt(r.target, open, "the target")
	_expect_fair(_the_field(), from, z, stores, _pts([]), r.spot)
	_pure()

func test_leaves_alone_a_store_zampano_is_about_to_take_and_one_out_of_his_own_patch() -> void:
	check(DirtyTrick.trick_spot(_the_field(), _foe(), _p(), _pts([_v(6.5, 4.5)]), _pts([])) == null, "2 from Zampanò")
	check(DirtyTrick.trick_spot(_the_field(), _v(18.5, 3.5), _p(), _pts([_store()]), _pts([])) == null, "10 from Watson")
	check(DirtyTrick.trick_spot(_the_field(), _foe(), _p(), _pts([]), _pts([])) == null, "no store")
	_pure()

func test_keeps_every_store_clear_never_within_beside_of_another_one() -> void:
	var z: SvProjection.Vec2 = _v(4.9, 4.5)
	var store: SvProjection.Vec2 = _store()
	# 2.3 from Zampanò: no target, still a store to keep clear.
	var other: SvProjection.Vec2 = _beside(store, z, 0)
	var stores: Array[SvProjection.Vec2] = _pts([store, other])
	var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_field(), _foe(), z, stores, _pts([]))
	check(r != null, "a spot")
	if r == null:
		return
	_check_pt(r.target, store, "the target")
	check(absf(r.spot.x - _beside(store, z, 1.2).x) < CLOSE_9, "spot x %s" % r.spot.x)
	_expect_fair(_the_field(), _foe(), z, stores, _pts([]), r.spot)
	_pure()

func test_never_puts_two_piles_near_each_other() -> void:
	var stores: Array[SvProjection.Vec2] = _pts([_store()])
	check(DirtyTrick.trick_spot(_the_field(), _foe(), _p(), stores, _pts([_beside(_store(), _p(), 0)])) == null,
		"a pile on the only spots")
	var pile: SvProjection.Vec2 = _v(3, 2)
	var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_field(), _foe(), _p(), stores, _pts([pile]))
	check(r != null, "a spot")
	if r == null:
		return
	_expect_fair(_the_field(), _foe(), _p(), stores, _pts([pile]), r.spot)
	_pure()

func test_keeps_the_spot_off_his_feet_and_on_the_screen_clear_to_seen_from_zampano() -> void:
	var z: SvProjection.Vec2 = _v(5.9, 4.5)
	var stores: Array[SvProjection.Vec2] = _pts([_store()])
	var near: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_field(), _foe(), z, stores, _pts([]))
	check(_dist(_beside(_store(), z, 0), z) < T.CLEAR, "the first bearing is too near")
	check(near != null, "a spot")
	if near != null:
		_expect_fair(_the_field(), _foe(), z, stores, _pts([]), near.spot)
	check(DirtyTrick.trick_spot(_the_field(), _v(11.5, 3.5), _v(3.5, 2.5), _pts([_v(10.5, 2.5)]), _pts([])) == null,
		"off the screen")
	_pure()

func test_only_where_he_can_trot_in_a_straight_line() -> void:
	var t: SvProjection.Vec2 = _v(8.5, 7.5)
	var z: SvProjection.Vec2 = _v(5.5, 7.5)
	check(DirtyTrick.trick_spot(_the_field(), _v(12.5, 7.5), z, _pts([t]), _pts([])) == null, "the wall between")
	check(DirtyTrick.trick_spot(_the_field(), _v(10.3, 7.5), z, _pts([t]), _pts([])) != null, "on his side of it")
	_pure()

func test_never_on_a_gangplank_or_anywhere_narrower_than_twice_room() -> void:
	# Zampanò across the plank: the spot toward him would be on it.
	var t: SvProjection.Vec2 = _v(3, 3.5)
	var z: SvProjection.Vec2 = _v(11, 4)
	var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_decks(), _v(2.5, 2.5), z, _pts([t]), _pts([]))
	if r != null:
		check(_the_decks().ground_at(floori(r.spot.x), floori(r.spot.y)) != 12, "not on the plank")
	var x: float = 5.05
	while x < 9:
		var y: float = 3.05
		while y < 5:
			check(not CutOff.clear_at(_the_decks(), x, y, T.ROOM), "(%s, %s) is narrow" % [x, y])
			y += 0.1
		x += 0.1
	_pure()

func test_keeps_every_rule_wherever_zampano_stands_round_him_field() -> void:
	var stores: Array[SvProjection.Vec2] = _pts([_v(8.5, 4.5), _v(13.5, 2.5), _v(6.5, 7.5), _v(14.5, 6.5)])
	var piles: Array[SvProjection.Vec2] = _pts([_v(3.5, 1.5)])
	var found: int = 0
	for j: int in range(1, 9):
		for i: int in range(1, 21):
			var z: SvProjection.Vec2 = _v(i + 0.5, j + 0.5)
			var d: float = _dist(z, _foe())
			if not _the_field().is_walkable(i, j) or d < 2.4 or d > 5:
				continue
			var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(_the_field(), _foe(), z, stores, piles)
			if r == null:
				continue
			found += 1
			_expect_fair(_the_field(), _foe(), z, stores, piles, r.spot, _pt_text(z))
			check(_dist(r.target, _foe()) <= T.REACH, "REACH")
			check(_dist(r.target, z) >= T.TARGET_MIN, "TARGET_MIN")
	check(found > 10, "found %d" % found)
	_pure()

# --- the trick (stepTrick) --------------------------------------------------------------------------------------------

## A trick foe, as story/walk/combat.ts arms one: [foe, trick].
static func _trickster() -> Array:
	var f: CombatRules.Foe = CombatRules.new_foe(2)
	var k: DirtyTrick.Trick = DirtyTrick.new_trick()
	f.trick = k
	return [f, k]

## The TS test's `() => SPOT`.
func _the_spot() -> DirtyTrick.TrickSpot:
	return _spot

## The TS test's `input(over)`: dt DT, dist 3, engaged, quiet, at (9, 4), spot SPOT, the target there, not arrived;
## `over` replaces any of them (its keys the TS's: dt, dist, engaged, quiet, at, spot, targetThere, arrived).
func _input(over: Dictionary = {}) -> DirtyTrick.TrickInput:
	var s: DirtyTrick.TrickInput = DirtyTrick.TrickInput.new()
	s.dt = over.get("dt", DT)
	s.dist = over.get("dist", 3.0)
	s.engaged = over.get("engaged", true)
	s.quiet = over.get("quiet", true)
	s.at = over.get("at", _v(9, 4))
	s.spot = over.get("spot", _the_spot)
	s.target_there = over.get("targetThere", true)
	s.arrived = over.get("arrived", false)
	return s

## Steps the trick for `seconds`; the events in order (no 'none').
func _run(k: DirtyTrick.Trick, f: CombatRules.Foe, seconds: float, over: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	var t: float = 0.0
	while t < seconds - 1e-9:
		var ev: String = DirtyTrick.step_trick(k, f, _input(over))
		if ev != "none":
			out.append(ev)
		t += DT
	return out

## Ready → go → squat: the trick on its spot, squatting ([foe, trick]).
func _squatting() -> Array:
	var s: Array = _trickster()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	k.t = 0
	check_eq(DirtyTrick.step_trick(k, f, _input()), "go", "squatting: go")
	check_eq(DirtyTrick.step_trick(k, f, _input({"at": _spot.spot, "arrived": true})), "squat", "squatting: squat")
	return s

func test_waits_first_seconds_then_starts_toward_the_spot() -> void:
	var s: Array = _trickster()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	check_bits(k.t, T.FIRST)
	check(_run(k, f, T.FIRST - 0.1).is_empty(), "nothing before FIRST")
	var ev: String = "none"
	var n: int = 0
	while n < 12 and ev == "none":
		ev = DirtyTrick.step_trick(k, f, _input())
		n += 1
	check_eq(ev, "go")
	check_eq(k.phase, "go")
	_check_pt(k.spot, _spot.spot, "k.spot")
	_check_pt(k.target, _spot.target, "k.target")
	check(not is_same(k.spot, _spot.spot) and not is_same(k.target, _spot.target), "copies, not the pick's points")
	check(absf(k.t - (3 / T.SPEED + T.SLACK)) < CLOSE_9, "t %s" % k.t)
	_pure()

func test_never_starts_too_close_off_his_patch_while_another_foe_moves_staggered_mid_swing_routed_or_spent() -> void:
	var nothing: Callable = func(_f: CombatRules.Foe, _k: DirtyTrick.Trick) -> void: pass
	var cases: Array = [
		[{"dist": T.MIN - 0.01}, nothing],
		[{"engaged": false}, nothing],
		[{"quiet": false}, nothing],
		[{}, func(f: CombatRules.Foe, _k: DirtyTrick.Trick) -> void: f.stun = 0.5],
		[{}, func(f: CombatRules.Foe, _k: DirtyTrick.Trick) -> void: f.windup = 0.3],
		[{}, func(f: CombatRules.Foe, _k: DirtyTrick.Trick) -> void: f.routed = true],
		[{}, func(_f: CombatRules.Foe, k: DirtyTrick.Trick) -> void: k.left = 0],
	]
	for c: Array in cases:
		var over: Dictionary = c[0]
		var s: Array = _trickster()
		var f: CombatRules.Foe = s[0]
		var k: DirtyTrick.Trick = s[1]
		k.t = 0
		(c[1] as Callable).call(f, k)
		check_eq(DirtyTrick.step_trick(k, f, _input(over)), "none", str(over))
		check_eq(k.phase, "ready", str(over))
	_pure()

func test_looks_again_after_retry_when_there_is_no_spot() -> void:
	var s: Array = _trickster()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	k.t = 0
	var no_spot: Callable = func() -> DirtyTrick.TrickSpot: return null
	check_eq(DirtyTrick.step_trick(k, f, _input({"spot": no_spot})), "none")
	check_bits(k.t, T.RETRY)
	check_eq(k.phase, "ready")
	_pure()

func test_squats_on_arrival_and_leaves_exactly_one_pile_after_squat() -> void:
	var s: Array = _squatting()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	check_bits(k.t, T.SQUAT)
	check(_run(k, f, T.SQUAT - 0.05, {"at": _spot.spot}).is_empty(), "nothing before SQUAT")
	var ev: String = "none"
	var n: int = 0
	while n < 6 and ev == "none":
		ev = DirtyTrick.step_trick(k, f, _input({"at": _spot.spot}))
		n += 1
	check_eq(ev, "dropped")
	check_bits(k.left, T.PILES - 1)
	check_eq(k.phase, "ready")
	check_bits(k.t, T.COOLDOWN)
	check(_run(k, f, T.COOLDOWN - 0.1, {"at": _spot.spot}).is_empty(), "nothing before COOLDOWN")
	_pure()

func test_leaves_at_most_piles_piles() -> void:
	var s: Array = _trickster()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	var drops: int = 0
	for _n: int in 6:
		k.t = 0
		if DirtyTrick.step_trick(k, f, _input()) != "go":
			continue
		DirtyTrick.step_trick(k, f, _input({"at": _spot.spot, "arrived": true}))
		drops += _run(k, f, T.SQUAT + 0.1, {"at": _spot.spot}).count("dropped")
	check_eq(float(drops), T.PILES, "drops")
	check_bits(k.left, 0)
	_pure()

func test_ticks_the_swing_cooldown_while_it_trots_and_squats_no_swing_in_between() -> void:
	var s: Array = _trickster()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	k.t = 0
	f.cooldown = 1
	DirtyTrick.step_trick(k, f, _input())
	_run(k, f, 0.5)
	check(absf(f.cooldown - 0.5) < CLOSE_6, "cooldown %s" % f.cooldown)
	check_bits(f.windup, 0)
	_pure()

func test_a_bark_or_a_blow_during_the_trot_or_the_squat_stops_it_no_pile_none_spent() -> void:
	for phase: String in ["go", "squat"]:
		for interrupt: bool in [false, true]:
			var s: Array = _squatting() if phase == "squat" else _trickster()
			var f: CombatRules.Foe = s[0]
			var k: DirtyTrick.Trick = s[1]
			var why: String = "%s %s" % [phase, interrupt]
			if phase == "go":
				k.t = 0
				check_eq(DirtyTrick.step_trick(k, f, _input()), "go", why)
			check_bits(f.windup, 0, why)
			CombatRules.damage_foe(f, Config.COMBAT.SWORD.DAMAGE if interrupt else Config.COMBAT.BARK.DAMAGE,
				Config.COMBAT.SWORD.STUN if interrupt else Config.COMBAT.BARK.STUN, interrupt)
			check_eq(DirtyTrick.step_trick(k, f, _input({"at": _spot.spot})), "stopped", why)
			check_bits(k.left, T.PILES, why)
			check_eq(k.phase, "ready", why)
			check_bits(k.t, T.COOLDOWN, why)
	_pure()

func test_a_shove_off_the_spot_stops_the_squat_a_shove_on_the_way_does_not_stop_the_trot() -> void:
	var s: Array = _squatting()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	check_eq(DirtyTrick.step_trick(k, f, _input({"at": _v(_spot.spot.x + T.SPOT_SLACK - 0.01, _spot.spot.y)})), "none")
	check_eq(DirtyTrick.step_trick(k, f, _input({"at": _v(_spot.spot.x + T.SPOT_SLACK + 0.01, _spot.spot.y)})), "stopped")
	check_bits(k.left, T.PILES)
	var g: Array = _trickster()
	var gf: CombatRules.Foe = g[0]
	var gk: DirtyTrick.Trick = g[1]
	gk.t = 0
	DirtyTrick.step_trick(gk, gf, _input())
	check_eq(DirtyTrick.step_trick(gk, gf, _input({"at": _v(12, 7)})), "none")
	check_eq(gk.phase, "go")
	_pure()

func test_measures_the_shove_from_where_he_squats_arrived_short_of_the_spot_a_bash_through_it_still_stops_him() -> void:
	# The goto counts as arrived up to 0.15 tiles short (here on the side he came from, +x).
	var s: Array = _trickster()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	k.t = 0
	check_eq(DirtyTrick.step_trick(k, f, _input()), "go")
	var short: SvProjection.Vec2 = _v(_spot.spot.x + 0.15, _spot.spot.y)
	check_eq(DirtyTrick.step_trick(k, f, _input({"at": short, "arrived": true})), "squat")
	_check_pt(k.at, short, "k.at")
	check(not is_same(k.at, short), "k.at is a copy")
	# A bash from behind carries him 0.47 tiles on, through the spot: 0.32 from it, 0.47 from his squat.
	var on: SvProjection.Vec2 = _v(short.x - 0.47, short.y)
	check(JsMath.hypot(on.x - _spot.spot.x, on.y - _spot.spot.y) < T.SPOT_SLACK, "within SPOT_SLACK of the spot")
	check_eq(DirtyTrick.step_trick(k, f, _input({"at": on})), "stopped")
	check_bits(k.left, T.PILES)
	_pure()

func test_the_store_taken_first_foils_it_on_the_way_or_squatting() -> void:
	var s: Array = _squatting()
	var f: CombatRules.Foe = s[0]
	var k: DirtyTrick.Trick = s[1]
	check_eq(DirtyTrick.step_trick(k, f, _input({"at": _spot.spot, "targetThere": false})), "foiled")
	check_bits(k.left, T.PILES)
	var g: Array = _trickster()
	var gf: CombatRules.Foe = g[0]
	var gk: DirtyTrick.Trick = g[1]
	gk.t = 0
	DirtyTrick.step_trick(gk, gf, _input())
	check_eq(DirtyTrick.step_trick(gk, gf, _input({"targetThere": false})), "foiled")
	_pure()

func test_gives_up_a_trot_that_never_gets_there_and_every_phase_ends_on_its_own() -> void:
	var g: Array = _trickster()
	var gf: CombatRules.Foe = g[0]
	var gk: DirtyTrick.Trick = g[1]
	gk.t = 0
	DirtyTrick.step_trick(gk, gf, _input())
	var bound: float = 3 / T.SPEED + T.SLACK
	var gave: Array[String] = _run(gk, gf, bound + 0.05)
	check(gave.size() == 1 and gave[0] == "abort", "abort: %s" % [gave])
	check_bits(gk.left, T.PILES)
	# Stuck short of the spot, or on it: back to ready within the bounds, again and again.
	for arrived: bool in [false, true]:
		var s: Array = _trickster()
		var f: CombatRules.Foe = s[0]
		var k: DirtyTrick.Trick = s[1]
		var ev: Array[String] = _run(k, f, 30, {"arrived": arrived, "at": _spot.spot if arrived else _v(9, 4)})
		check(ev.size() > 2, "arrived %s: %s" % [arrived, ev])
		check(k.phase == "ready" or k.t <= JsMath.max(T.SQUAT, bound) + 1e-6, "arrived %s: bounded" % arrived)
	_pure()

# --- one bully move at a time (othersBusy) ----------------------------------------------------------------------------

func test_sees_another_foe_s_run_up_run_trot_or_squat_not_itself_not_the_winded_the_ready_or_the_routed() -> void:
	var me: CombatRules.Foe = _trickster()[0]
	var jack: CombatRules.Foe = CombatRules.new_foe(2)
	jack.rush = CutOff.new_rush()
	var watson2: CombatRules.Foe = _trickster()[0]
	check(not DirtyTrick.others_busy([me, jack, watson2, null, null], me), "all ready")
	for phase: String in ["windup", "run"]:
		jack.rush.phase = phase
		check(DirtyTrick.others_busy([me, jack], me), "jack " + phase)
	jack.rush.phase = "winded"
	check(not DirtyTrick.others_busy([me, jack], me), "jack winded")
	for phase: String in ["go", "squat"]:
		watson2.trick.phase = phase
		check(DirtyTrick.others_busy([me, watson2], me), "watson2 " + phase)
		watson2.routed = true
		check(not DirtyTrick.others_busy([me, watson2], me), "watson2 routed " + phase)
		watson2.routed = false
	me.trick.phase = "squat"
	check(not DirtyTrick.others_busy([me], me), "himself")
	_pure()

# --- a pile under him (stepPile) --------------------------------------------------------------------------------------

func test_counts_walking_into_it_once_again_only_after_walking_out() -> void:
	var q: DirtyTrick.Pile = DirtyTrick.Pile.new(_v(5, 5), false)
	check_eq(DirtyTrick.step_pile(q, 6, 5, true), false)
	check_eq(DirtyTrick.step_pile(q, 5.2, 5, true), true)
	check_eq(DirtyTrick.step_pile(q, 5.1, 5, true), false)
	check_eq(DirtyTrick.step_pile(q, 5, 5, true), false)
	check_eq(DirtyTrick.step_pile(q, 5.6, 5, true), false)
	check_eq(DirtyTrick.step_pile(q, 5.3, 5, true), true)
	_pure()

func test_never_counts_a_shove_into_it_or_getting_up_in_it_even_once_he_is_free_again() -> void:
	var q: DirtyTrick.Pile = DirtyTrick.Pile.new(_v(5, 5), false)
	check_eq(DirtyTrick.step_pile(q, 5.1, 5, false), false)
	check_eq(DirtyTrick.step_pile(q, 5.1, 5, true), false)
	check_eq(DirtyTrick.step_pile(q, 5.2, 5, true), false)
	_pure()

func test_never_counts_a_pile_left_under_him_until_he_has_left_it() -> void:
	var at: SvProjection.Vec2 = _v(5, 5)
	var q: DirtyTrick.Pile = DirtyTrick.Pile.new(at, JsMath.hypot(5.2 - at.x, 0) < T.CONTACT)
	check_eq(DirtyTrick.step_pile(q, 5.2, 5, true), false)
	check_eq(DirtyTrick.step_pile(q, 6, 5, true), false)
	check_eq(DirtyTrick.step_pile(q, 5.1, 5, true), true)
	_pure()

# --- the trick numbers (COMBAT.TRICK) ---------------------------------------------------------------------------------

func test_keep_stores_the_bark_the_walk_the_recoil_and_the_telegraphs_fair() -> void:
	check(T.BESIDE >= Config.STORY.PICKUP_RADIUS + T.CONTACT, "BESIDE")
	check(T.MIN > Config.COMBAT.BARK.RADIUS, "MIN")
	check(T.SPEED < Config.PLAYER.WALK_SPEED, "SPEED")
	check(T.PILE_GAP > 2 * T.CONTACT + T.YUCK_KNOCK / Config.COMBAT.FOE.KNOCK_DECAY, "PILE_GAP")
	check(T.YUCK_TIME <= Config.COMBAT.HURT.TIME, "YUCK_TIME <= HURT.TIME")
	var crusader: float = Config.DIFFICULTY.LEVELS["crusader"]["FOE_WINDUP"]
	check(T.YUCK_TIME < Config.COMBAT.FOE.WINDUP * crusader, "YUCK_TIME < a windup")
	check(2 * T.ROOM > 2, "ROOM")
	check(T.SEEN > T.CLEAR, "SEEN")
	check_bits(T.TURNS[0], 0)

func test_fit_watson_s_delivered_squat_plain_and_in_arms() -> void:
	for key: String in ["watson", "watsonKnight"]:
		var clip: Manifest.AnimDef = Manifest.CHARACTERS[key].anims.get("poop")
		check(clip != null, key)
		if clip != null:
			check(absf(AnimationTiming.animation_duration(clip) - T.SQUAT) < 0.05, key)

# --- Not in the TS test: the fixtures ---------------------------------------------------------------------------------

static func _f(v: Variant) -> float:
	return Fixtures.num(v)

## Exact equality of a double and a fixture's (by the bits: -0 is not 0; any NaN equals any NaN).
static func _eq(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)

static func _pt_of(v: Variant) -> SvProjection.Vec2:
	var a: Array = v
	return _v(_f(a[0]), _f(a[1]))

static func _pts_of(v: Variant) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for a: Variant in v:
		out.append(_pt_of(a))
	return out

static func _spot_text(r: DirtyTrick.TrickSpot) -> String:
	return "null" if r == null else "spot %s target %s" % [_pt_text(r.spot), _pt_text(r.target)]

## trickSpot against the fixture's null or [spot x, y, target x, y]: the target exactly, the spot within 4 ulps.
static func _spot_eq(r: DirtyTrick.TrickSpot, want: Variant) -> bool:
	if want == null or r == null:
		return want == null and r == null
	var w: Array = want
	return TestCase.near(r.spot.x, _f(w[0])) and TestCase.near(r.spot.y, _f(w[1])) and _eq(r.target.x, _f(w[2])) \
		and _eq(r.target.y, _f(w[3]))

## Checks trickSpot over one map's fixture; [rows, spots found].
func _check_spots(fixture_name: String, map: GameMap) -> Array[int]:
	var data: Dictionary = Fixtures.load(fixture_name)
	check_eq(float(map.width), _f(data["width"]), fixture_name + " width")
	check_eq(float(map.height), _f(data["height"]), fixture_name + " height")
	var sets: Array = []
	for s: Dictionary in data["sets"]:
		sets.append([_pts_of(s["stores"]), _pts_of(s["piles"])])
	var bad: int = 0
	var found: int = 0
	var rows: int = 0
	var none: Array[SvProjection.Vec2] = []
	for row: Array in data["rows"]:
		rows += 1
		var from: SvProjection.Vec2 = _v(_f(row[0]), _f(row[1]))
		var p: SvProjection.Vec2 = _v(_f(row[2]), _f(row[3]))
		var group: Array = sets[int(_f(row[4]))]
		var stores: Array[SvProjection.Vec2] = group[0]
		var piles: Array[SvProjection.Vec2] = group[1] if _f(row[5]) == 1.0 else none
		var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(map, from, p, stores, piles)
		if r != null:
			found += 1
			if stores.any(func(s: SvProjection.Vec2) -> bool: return is_same(s, r.target)):
				bad += 1
				check(false, "%s: trick_spot's target is the caller's own point" % fixture_name)
		if not _spot_eq(r, row[6]):
			bad += 1
			if bad <= 10:
				check(false, "%s: trick_spot(%s, %s, set %d, piles %d) gave %s, expected %s" % [fixture_name,
					_pt_text(from), _pt_text(p), int(_f(row[4])), int(_f(row[5])), _spot_text(r), var_to_str(row[6])])
	# FIELD's rows at the boundaries.
	if data.has("edges"):
		for row: Array in data["edges"]:
			rows += 1
			var from: SvProjection.Vec2 = _v(_f(row[1]), _f(row[2]))
			var p: SvProjection.Vec2 = _v(_f(row[3]), _f(row[4]))
			var r: DirtyTrick.TrickSpot = DirtyTrick.trick_spot(map, from, p, _pts_of(row[5]), _pts_of(row[6]))
			if not _spot_eq(r, row[7]):
				bad += 1
				check(false, "%s: the edge %s gave %s, expected %s" % [fixture_name, row[0], _spot_text(r), var_to_str(row[7])])
	check_eq(bad, 0, fixture_name + ": rows that differ")
	_pure()
	return [rows, found]

## The stage `key` as story/engine/stage.gd parses it.
static func _story_map(key: String) -> GameMap:
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	return GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))

func test_fixture_spots_over_the_ts_test_field() -> void:
	var n: Array[int] = _check_spots("trick_toll/spots_field", _the_field())
	check(n[0] == 214 and n[1] > 20, "rows %d, spots %d" % [n[0], n[1]])

func test_fixture_spots_over_the_ts_test_decks() -> void:
	var n: Array[int] = _check_spots("trick_toll/spots_decks", _the_decks())
	check(n[0] == 198 and n[1] >= 3, "rows %d, spots %d" % [n[0], n[1]])

func test_fixture_spots_over_the_deck_to_deck_stage() -> void:
	var n: Array[int] = _check_spots("trick_toll/spots_deck_to_deck", _story_map("deckToDeck"))
	check(n[0] == 198 and n[1] > 20, "rows %d, spots %d" % [n[0], n[1]])

func test_fixture_spots_over_the_tourney_stage() -> void:
	var n: Array[int] = _check_spots("trick_toll/spots_tourney", _story_map("tourney"))
	check(n[0] == 198 and n[1] > 20, "rows %d, spots %d" % [n[0], n[1]])

func test_fixture_others_busy() -> void:
	var rows: Array = Fixtures.load("trick_toll/busy")
	var bad: int = 0
	var busy: int = 0
	for row: Array in rows:
		var foes: Array = []
		for d: Variant in row[0]:
			if d == null:
				foes.append(null)
				continue
			var desc: Array = d
			var f: CombatRules.Foe = CombatRules.new_foe()
			f.routed = _f(desc[0]) == 1.0
			if desc[1] != null:
				f.rush = CutOff.new_rush()
				f.rush.phase = desc[1]
			if desc[2] != null:
				f.trick = DirtyTrick.new_trick()
				f.trick.phase = desc[2]
			if desc[3] != null:
				f.toll = Toll.new_toll()
				f.toll.phase = desc[3]
			foes.append(f)
		var me_k: int = int(_f(row[1]))
		var me: CombatRules.Foe = foes[me_k] if me_k >= 0 else CombatRules.new_foe()
		var got: bool = DirtyTrick.others_busy(foes, me)
		if got:
			busy += 1
		if got != (_f(row[2]) == 1.0):
			bad += 1
			if bad <= 10:
				check(false, "others_busy(%s, %d) gave %s" % [var_to_str(row[0]), me_k, got])
	check_eq(bad, 0, "rows that differ")
	check(busy > 20 and busy < rows.size() - 20, "busy %d of %d" % [busy, rows.size()])
	_pure()

## The state the traces record after a step, from `stun` on: [stun, cooldown, windup, hp, routed].
static func _foe_state(f: CombatRules.Foe) -> Array:
	return [f.stun, f.cooldown, f.windup, f.hp, 1.0 if f.routed else 0.0]

## Replays one trick trace; the number of rows that differ.
func _replay_trick(index: int, trace: Dictionary, spots: Array[DirtyTrick.TrickSpot], events: Dictionary) -> int:
	var f: CombatRules.Foe = CombatRules.new_foe(_f(trace["hp"]))
	var k: DirtyTrick.Trick = DirtyTrick.new_trick()
	f.trick = k
	check_bits(k.t, T.FIRST, "trace %d: a new trick's clock" % index)
	k.t = _f(trace["first"])
	var st: Dictionary = {"asked": 0}
	var bad: int = 0
	var n: int = 0
	for row: Array in trace["rows"]:
		n += 1
		var act: String = row[9]
		var a: float = _f(row[10]) if row[10] != null else 0.0
		match act:
			"bark":
				CombatRules.damage_foe(f, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false)
			"sword":
				CombatRules.damage_foe(f, Config.COMBAT.SWORD.DAMAGE, Config.COMBAT.SWORD.STUN)
			"stagger":
				CombatRules.stagger_foe(f, a)
			"windup":
				f.windup = a
			"left":
				k.left = a
			"rearm":
				k.left = T.PILES
			"route":
				f.routed = true
		var dt: float = _f(row[0])
		var dist: float = _f(row[1])
		var kk: int = int(_f(row[6]))
		var s: DirtyTrick.TrickInput = DirtyTrick.TrickInput.new()
		s.dt = dt
		s.dist = dist
		s.engaged = _f(row[2]) == 1.0
		s.quiet = _f(row[3]) == 1.0
		s.at = _v(_f(row[4]), _f(row[5]))
		s.spot = func() -> DirtyTrick.TrickSpot:
			st["asked"] = int(st["asked"]) + 1
			return null if kk < 0 else spots[kk]
		s.target_there = _f(row[7]) == 1.0
		s.arrived = _f(row[8]) == 1.0
		var ev_f: String = ""
		var ev_t: String = ""
		if f.routed:
			ev_t = DirtyTrick.step_trick(k, f, s)
		elif k.phase != "ready":
			ev_t = DirtyTrick.step_trick(k, f, s)
		else:
			ev_f = CombatRules.step_foe(f, dt, dist)
			if ev_f == "none":
				ev_t = DirtyTrick.step_trick(k, f, s)
		events[ev_t] = true
		if ev_t == "go" and (is_same(k.spot, spots[kk].spot) or is_same(k.target, spots[kk].target)):
			bad += 1
			check(false, "trace %d step %d: the trick keeps the pick's own points" % [index, n])
		var got: Array = [ev_f, ev_t, float(st["asked"]), k.phase, k.t, k.spot.x, k.spot.y, k.target.x, k.target.y,
			k.at.x, k.at.y, k.left]
		got.append_array(_foe_state(f))
		var want: Array = row.slice(11)
		for j: int in got.size():
			var same: bool = _eq(got[j], _f(want[j])) if got[j] is float else got[j] == want[j]
			if not same:
				bad += 1
				if bad <= 5:
					check(false, "trace %d step %d (act '%s', dt %s): field %d is %s, expected %s" % [index, n, act, dt,
						j + 11, got[j], want[j]])
				break
	return bad

func test_fixture_trick_traces_stepped_as_the_fight_steps_them() -> void:
	var data: Dictionary = Fixtures.load("trick_toll/trick")
	var spots: Array[DirtyTrick.TrickSpot] = []
	for w: Array in data["spots"]:
		spots.append(DirtyTrick.TrickSpot.new(_v(_f(w[0]), _f(w[1])), _v(_f(w[2]), _f(w[3]))))
	var events: Dictionary = {}
	var bad: int = 0
	var traces: Array = data["traces"]
	for index: int in traces.size():
		bad += _replay_trick(index, traces[index], spots, events)
	check_eq(bad, 0, "rows that differ")
	for e: String in ["none", "go", "squat", "dropped", "stopped", "foiled", "abort"]:
		check(events.has(e), "the traces meet '%s'" % e)
	check_eq(traces.size(), 7, "traces")
	_pure()

func test_fixture_piles() -> void:
	var seqs: Array = Fixtures.load("trick_toll/piles")
	var bad: int = 0
	var entered: int = 0
	for n: int in seqs.size():
		var seq: Dictionary = seqs[n]
		var q: DirtyTrick.Pile = DirtyTrick.Pile.new(_pt_of(seq["at"]), _f(seq["inside"]) == 1.0)
		for row: Array in seq["steps"]:
			var got: bool = DirtyTrick.step_pile(q, _f(row[0]), _f(row[1]), _f(row[2]) == 1.0)
			if got:
				entered += 1
			if got != (_f(row[3]) == 1.0) or q.inside != (_f(row[4]) == 1.0):
				bad += 1
				if bad <= 10:
					check(false, "sequence %d: step_pile(%s, %s, %s) gave %s (inside %s), expected %s" % [n, _f(row[0]),
						_f(row[1]), row[2], got, q.inside, var_to_str(row)])
	check_eq(bad, 0, "rows that differ")
	check(entered > 10, "entered %d" % entered)
	_pure()
