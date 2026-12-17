## Port of tests/toll.test.ts
extends TestCase
## Toll (godot/src/systems/combat/toll.gd) with DirtyTrick.others_busy, CutOff and CombatRules: every it() of
## tests/toll.test.ts ("the spare stores", "Bagnaskiz's store", "only a store in the view", "the toll", "one bully move
## at a time and the toll", "the toll numbers"; the it.each as one test_* method per case) as a test_* method, then the
## fixtures of scripts/godot/dump/trick_toll.dump.ts:
## - `trick_toll/spots_field`, `spots_decks`, `spots_deck_to_deck`, `spots_tourney`: tollTarget over the TS test's
##   FIELD and DECKS and the stages of the 4.3 and 2.2 errands, with store sets mirrored round Zampanò (ties in the
##   nearest-first sort, which must keep the walk's order), and FIELD's rows at each boundary beside a twin a double
##   past it (a store exactly REACH from his feet, exactly TARGET_MIN and SEEN from Zampanò). The store picked (a copy)
##   and null compare exactly, the stand within 4 ulps (its bearing goes through cos and sin: the platform's maths);
## - `trick_toll/toll`: stepToll traces stepped as story/walk/combat.ts steps a toll-taking foe (stepFoe while ready),
##   with barks, blows, staggers and swings between the steps, Zampanò wandering round the store; the first scripted to
##   meet every event and boundary exactly (the clock ending exactly in each phase, Zampanò exactly MIN away and exactly
##   PICKUP_RADIUS from the store, a shove exactly SPOT_SLACK, the store gone and closed, the order of the checks on one
##   step, a routed foe changing nothing). Every field compares exactly: stepToll and stepFoe are + - / and Math.hypot;
## - `trick_toll/spare`: spareFor and tollAllowed over grids (KEEP and TAKES exactly and a double past them; -0),
##   storesInView over views (negative and fractional corners, narrower than twice VIEW_INSET, of no size) with points
##   exactly on each inset edge and a quarter pixel either side (the stores kept, in order, are the caller's own
##   points), and UP (Math.atan2(-1, -1), within 4 ulps).
## Not in the TS either: the target and stand tollTarget returns and the ones a toll keeps are new objects, never the
## caller's; nothing here draws a random number (SvRandom.draws stays as it was).

const T := Config.COMBAT.TOLL
const DT: float = 1.0 / 60.0
## toBeCloseTo(x, 9): |got - x| < 10^-9 / 2.
const CLOSE_9: float = 5e-10
## toBeCloseTo(x, 1): |got - x| < 10^-1 / 2.
const CLOSE_1: float = 0.05

## An open field 20 × 8 with a wall in the middle of its lower half (as tests/dirtyTrick.test.ts).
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

## Two decks joined by a gangplank (tests/dirtyTrick.test.ts's DECKS): the fixture's second map.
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
## The random draws made before these tests: none of them may draw one.
var _draws: int = SvRandom.draws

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

## Screen-up in grid space: (-1, -1).
static func _up() -> float:
	return JsMath.atan2(-1, -1)

static func _stand_at(t: SvProjection.Vec2, turn: float) -> SvProjection.Vec2:
	return _v(t.x + JsMath.cos(_up() + turn) * T.STAND, t.y + JsMath.sin(_up() + turn) * T.STAND)

static func _dist(a: SvProjection.Vec2, b: SvProjection.Vec2) -> float:
	return JsMath.hypot(a.x - b.x, a.y - b.y)

static func _pt_text(p: SvProjection.Vec2) -> String:
	return "null" if p == null else "(%s, %s)" % [p.x, p.y]

## toEqual on two points (exactly).
func _check_pt(got: SvProjection.Vec2, want: SvProjection.Vec2, msg: String = "") -> void:
	check(got != null and got.x == want.x and got.y == want.y,
		"%s: %s, expected %s" % [msg, _pt_text(got), _pt_text(want)])

## toEqual on two lists of points (exactly, in order).
func _check_pts(got: Array[SvProjection.Vec2], want: Array[SvProjection.Vec2], msg: String = "") -> void:
	var same: bool = got.size() == want.size()
	for k: int in mini(got.size(), want.size()):
		same = same and got[k].x == want[k].x and got[k].y == want[k].y
	var text: Callable = func(p: SvProjection.Vec2) -> String: return _pt_text(p)
	check(same, "%s: %s, expected %s" % [msg, got.map(text), want.map(text)])

## Nothing drew a random number.
func _pure() -> void:
	check_eq(SvRandom.draws, _draws, "no random draw")

# --- the spare stores (spareFor, tollAllowed) -------------------------------------------------------------------------

func test_counts_the_stores_over_what_the_quota_still_needs_none_once_it_is_met_or_with_no_quota() -> void:
	check_bits(Toll.spare_for(18, 16, 0), 2)
	check_bits(Toll.spare_for(10, 16, 8), 2)
	check_bits(Toll.spare_for(5, 16, 16), 0)
	check_bits(Toll.spare_for(3, 0, 0), 0)
	_pure()

func test_allows_a_toll_only_over_keep_spare_stores_and_under_takes_taken() -> void:
	check_eq(Toll.toll_allowed(2, 0), true)
	check_eq(Toll.toll_allowed(T.KEEP, 0), false)
	check_eq(Toll.toll_allowed(5, T.TAKES), false)
	check_eq(Toll.toll_allowed(5, T.TAKES - 1), true)
	_pure()

## The it.each's body: never takes the quota out of reach (`count` stores for `need`).
func _never_out_of_reach(count: float, need: float) -> void:
	# A seeded local generator: the rules' own Math.random is forbidden here.
	var st: Dictionary = {"seed": count * 1000 + need}
	var next: Callable = func() -> float:
		st["seed"] = JsMath.rem(float(st["seed"]) * 1664525 + 1013904223, 4294967296.0)
		return float(st["seed"]) / 4294967296.0
	var most: float = 0
	for _run: int in 200:
		var remaining: float = count
		var collected: float = 0
		var taken: float = 0
		var step: int = 0
		while step < 60 and collected < need:
			var r: float = next.call()
			if r < 0.4 and remaining > 0:
				remaining -= 1
				collected += 1
			elif r < 0.8 and Toll.toll_allowed(Toll.spare_for(remaining, need, collected), taken):
				remaining -= 1
				taken += 1
			check(remaining >= need - collected, "%s for %s: remaining %s, need %s" % [count, need, remaining, need - collected])
			step += 1
		most = JsMath.max(most, taken)
		check(taken <= T.TAKES, "taken %s" % taken)
	if count - need <= T.KEEP:
		check_bits(most, 0, "%s for %s" % [count, need])
	else:
		check(most > 0, "%s for %s: most %s" % [count, need, most])
	_pure()

func test_never_takes_the_quota_out_of_reach_18_stores_for_16() -> void:
	_never_out_of_reach(18, 16)

func test_never_takes_the_quota_out_of_reach_30_stores_for_26() -> void:
	_never_out_of_reach(30, 26)

func test_never_takes_the_quota_out_of_reach_26_stores_for_24() -> void:
	_never_out_of_reach(26, 24)

func test_never_takes_the_quota_out_of_reach_44_stores_for_40() -> void:
	_never_out_of_reach(44, 40)

func test_never_takes_the_quota_out_of_reach_28_stores_for_22() -> void:
	_never_out_of_reach(28, 22)

func test_never_takes_the_quota_out_of_reach_19_stores_for_18() -> void:
	_never_out_of_reach(19, 18)

# --- Bagnaskiz's store (tollTarget) -----------------------------------------------------------------------------------

## The describe's foe, Zampanò and store.
static func _foe() -> SvProjection.Vec2:
	return _v(12.5, 3.5)

static func _p() -> SvProjection.Vec2:
	return _v(6.5, 3.5)

static func _store() -> SvProjection.Vec2:
	return _v(10.5, 3.5)

func test_stands_stand_behind_the_store_screen_up_when_the_ground_there_is_clear() -> void:
	var store: SvProjection.Vec2 = _store()
	var r: Toll.TollTarget = Toll.toll_target(_the_field(), _foe(), _p(), _pts([store]))
	check(r != null, "a store")
	if r == null:
		return
	_check_pt(r.target, store, "the target")
	check(not is_same(r.target, store), "the target is a copy")
	var want: SvProjection.Vec2 = _stand_at(store, 0)
	check(absf(r.stand.x - want.x) < CLOSE_9, "stand x %s" % r.stand.x)
	check(absf(r.stand.y - want.y) < CLOSE_9, "stand y %s" % r.stand.y)
	check(absf(_dist(r.stand, store) - T.STAND) < CLOSE_9, "STAND from the store")
	check(CutOff.clear_at(_the_field(), r.stand.x, r.stand.y, Config.COMBAT.CUT_OFF.BODY), "clear")
	check(CutOff.clear_way(_the_field(), _foe(), r.stand), "a straight way")
	_pure()

func test_turns_round_the_store_when_a_wall_is_behind_it_the_first_clear_bearing_of_turns() -> void:
	# Against the top wall: screen-up of (14.5, 1.5) is in the wall.
	var t: SvProjection.Vec2 = _v(14.5, 1.5)
	var from: SvProjection.Vec2 = _v(16.5, 2.5)
	var r: Toll.TollTarget = Toll.toll_target(_the_field(), from, _v(12.5, 5.5), _pts([t]))
	check(r != null, "a store")
	if r == null:
		return
	var first: int = -1
	for i: int in T.TURNS.size():
		var s: SvProjection.Vec2 = _stand_at(t, T.TURNS[i])
		if CutOff.clear_at(_the_field(), s.x, s.y, Config.COMBAT.CUT_OFF.BODY) and CutOff.clear_way(_the_field(), from, s):
			first = i
			break
	check(first > 0, "first %d" % first)
	if first < 0:
		return
	var want: SvProjection.Vec2 = _stand_at(t, T.TURNS[first])
	check(absf(r.stand.x - want.x) < CLOSE_9, "stand x %s" % r.stand.x)
	check(absf(r.stand.y - want.y) < CLOSE_9, "stand y %s" % r.stand.y)
	_pure()

func test_skips_stores_beyond_reach_of_his_feet_under_target_min_or_over_seen_from_zampano() -> void:
	var far: SvProjection.Vec2 = _v(12.5 - T.REACH - 0.5, 6.5)
	check(Toll.toll_target(_the_field(), _foe(), _v(2.5, 6.5), _pts([far])) == null, "beyond REACH")
	var underfoot: SvProjection.Vec2 = _v(_p().x + T.TARGET_MIN - 0.2, _p().y)
	check(Toll.toll_target(_the_field(), _foe(), _p(), _pts([underfoot])) == null, "under TARGET_MIN")
	var off: SvProjection.Vec2 = _v(15.5, 3.5)
	check(_dist(off, _p()) > T.SEEN, "off is over SEEN")
	check(Toll.toll_target(_the_field(), _foe(), _p(), _pts([off])) == null, "over SEEN")
	_pure()

func test_goes_for_the_store_nearest_zampano_at_a_tie_the_first_in_the_walk() -> void:
	var near: SvProjection.Vec2 = _v(9.5, 3.5)
	var r: Toll.TollTarget = Toll.toll_target(_the_field(), _foe(), _p(), _pts([_store(), near]))
	check(r != null, "a store")
	if r != null:
		_check_pt(r.target, near, "the nearest")
	var a: SvProjection.Vec2 = _v(9.5, 2.5)
	var b: SvProjection.Vec2 = _v(9.5, 4.5)
	check(absf(_dist(a, _p()) - _dist(b, _p())) < CLOSE_9, "a tie")
	var ra: Toll.TollTarget = Toll.toll_target(_the_field(), _foe(), _p(), _pts([a, b]))
	var rb: Toll.TollTarget = Toll.toll_target(_the_field(), _foe(), _p(), _pts([b, a]))
	check(ra != null and rb != null, "stores")
	if ra != null and rb != null:
		_check_pt(ra.target, a, "a first")
		_check_pt(rb.target, b, "b first")
	_pure()

func test_null_with_no_straight_way_from_his_feet_or_no_store() -> void:
	# Across the wall's lower half: the store within REACH and on screen, every stand cut off by the wall.
	var from: SvProjection.Vec2 = _v(13.5, 7.5)
	var t: SvProjection.Vec2 = _v(8.5, 7.5)
	var at: SvProjection.Vec2 = _v(8.5, 4.5)
	check(_dist(from, t) <= T.REACH, "within REACH")
	check(_dist(at, t) >= T.TARGET_MIN, "over TARGET_MIN")
	check(_dist(at, t) <= T.SEEN, "within SEEN")
	check(Toll.toll_target(_the_field(), from, at, _pts([t])) == null, "the wall between")
	# From the same side, the same store is his.
	check(Toll.toll_target(_the_field(), _v(6.5, 4.5), _v(6.5, 5.5), _pts([t])) != null, "the same side")
	check(Toll.toll_target(_the_field(), _foe(), _p(), _pts([])) == null, "no store")
	_pure()

# --- the toll's steps -------------------------------------------------------------------------------------------------

## The TS test's `pick`: the store at (10.5, 3.5), stood over from screen-up.
static func _the_pick() -> Toll.TollTarget:
	return Toll.TollTarget.new(_v(10.5, 3.5), _stand_at(_v(10.5, 3.5), 0))

## The TS test's `input(over)`: at his feet `at` ((12.5, 3.5)), Zampanò `player` ((8.5, 3.5)), dist between them, the
## pick given; `over` replaces any of them (its keys the TS's: dt, dist, engaged, quiet, at, player, pick, store,
## arrived).
func _input(over: Dictionary = {}) -> Toll.TollInput:
	var at: SvProjection.Vec2 = over.get("at", _v(12.5, 3.5))
	var player: SvProjection.Vec2 = over.get("player", _v(8.5, 3.5))
	var s: Toll.TollInput = Toll.TollInput.new()
	s.dt = over.get("dt", DT)
	s.dist = over.get("dist", _dist(at, player))
	s.engaged = over.get("engaged", true)
	s.quiet = over.get("quiet", true)
	s.at = at
	s.player = player
	s.pick = over.get("pick", _the_pick)
	s.store = over.get("store", "there")
	s.arrived = over.get("arrived", false)
	return s

## A toll already on its way (go): [toll, foe].
func _going() -> Array:
	var k: Toll.TollState = Toll.new_toll()
	var f: CombatRules.Foe = CombatRules.new_foe()
	k.t = 0
	check_eq(Toll.step_toll(k, f, _input()), "go", "going: go")
	return [k, f]

## A toll already taking (on the stand): [toll, foe].
func _taking() -> Array:
	var g: Array = _going()
	var k: Toll.TollState = g[0]
	check_eq(Toll.step_toll(k, g[1], _input({"at": k.stand, "arrived": true})), "take", "taking: take")
	return g

# --- only a store in the view (storesInView) --------------------------------------------------------------------------

func test_keeps_the_stores_view_inset_px_or_more_inside_the_view_edges_included_and_nothing_else() -> void:
	var c: SvProjection.Vec2 = _v(20.5, 20.5)
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(c.x, c.y)
	# A 216 x 400 view centred on the store's point.
	var view: Toll.ViewRect = Toll.ViewRect.new(s.x - 108, s.y - 200, 216, 400)
	_check_pts(Toll.stores_in_view(_pts([c]), view), _pts([c]), "the centre")
	# Along the screen's x axis (gx + 1, gy - 1 is 32 px right): just inside, and just past, the inset.
	var right: Callable = func(px: float) -> SvProjection.Vec2: return _v(c.x + px / 32, c.y - px / 32)
	var inside: SvProjection.Vec2 = right.call(108 - T.VIEW_INSET)
	var past: SvProjection.Vec2 = right.call(108 - T.VIEW_INSET + 0.5)
	check(absf(SvProjection.grid_to_screen(inside.x, inside.y).x - s.x - (108 - T.VIEW_INSET)) < CLOSE_9, "inside")
	_check_pts(Toll.stores_in_view(_pts([inside, past]), view), _pts([inside]), "right")
	# The same at the left edge (the review: a left bound dropped or off by the inset is caught).
	var left: Callable = func(px: float) -> SvProjection.Vec2: return right.call(-px)
	var l0: SvProjection.Vec2 = left.call(108 - T.VIEW_INSET)
	check(absf(SvProjection.grid_to_screen(l0.x, l0.y).x - s.x - -(108 - T.VIEW_INSET)) < CLOSE_9, "left inside")
	var l_past: SvProjection.Vec2 = left.call(108 - T.VIEW_INSET + 0.5)
	var l_in: SvProjection.Vec2 = left.call(108 - T.VIEW_INSET)
	_check_pts(Toll.stores_in_view(_pts([l_past, l_in]), view), _pts([l_in]), "left")
	# Below (gx + 1, gy + 1 is 16 px down) and above, and the order kept.
	var down: Callable = func(px: float) -> SvProjection.Vec2: return _v(c.x + px / 16, c.y + px / 16)
	var low: SvProjection.Vec2 = down.call(200 - T.VIEW_INSET - 1)
	var lower: SvProjection.Vec2 = down.call(200 - T.VIEW_INSET + 1)
	var high: SvProjection.Vec2 = down.call(-(200 - T.VIEW_INSET - 1))
	var higher: SvProjection.Vec2 = down.call(-(200 - T.VIEW_INSET + 1))
	_check_pts(Toll.stores_in_view(_pts([high, lower, c, higher, low]), view), _pts([high, c, low]), "the order kept")
	# Exactly at the inset above and below: kept; half a pixel past it: not (the edges included).
	var top: SvProjection.Vec2 = down.call(-(200 - T.VIEW_INSET))
	var bottom: SvProjection.Vec2 = down.call(200 - T.VIEW_INSET)
	check(absf(SvProjection.grid_to_screen(bottom.x, bottom.y).y - s.y - (200 - T.VIEW_INSET)) < CLOSE_9, "bottom")
	_check_pts(Toll.stores_in_view(_pts([down.call(-(200 - T.VIEW_INSET + 0.5)), top, bottom,
		down.call(200 - T.VIEW_INSET + 0.5)]), view), _pts([top, bottom]), "the edges included")
	_check_pts(Toll.stores_in_view(_pts([]), view), _pts([]), "none")
	_pure()

func test_keeps_the_ring_story_pickup_radius_on_the_ground_drawn_in_draw_toll_inside_the_view() -> void:
	check(T.VIEW_INSET >= Config.STORY.PICKUP_RADIUS * JsMath.SQRT2 * 16, "VIEW_INSET")

# --- the toll (stepToll) ----------------------------------------------------------------------------------------------

func test_waits_first_seconds_then_sets_off_toward_the_stand_with_time_for_the_way_and_slack() -> void:
	var k: Toll.TollState = Toll.new_toll()
	var f: CombatRules.Foe = CombatRules.new_foe()
	check_bits(k.t, T.FIRST)
	var ev: String = "none"
	var n: int = 0
	while ev == "none" and n < 1000:
		ev = Toll.step_toll(k, f, _input())
		n += 1
	check_eq(ev, "go")
	check(absf(n * DT - T.FIRST) < CLOSE_1, "n %d" % n)
	check_eq(k.phase, "go")
	_check_pt(k.target, _v(10.5, 3.5), "the target")
	var way: float = _dist(_v(12.5, 3.5), k.stand)
	check(absf(k.t - (way / T.SPEED + T.SLACK)) < CLOSE_9, "t %s" % k.t)
	_pure()

## (it: "never starts too close, off range, while another foe moves, staggered, mid-swing or routed: the clock left as
## it is")
func test_never_starts_too_close_off_range_while_another_foe_moves_staggered_mid_swing_or_routed() -> void:
	var nothing: Callable = func(_f: CombatRules.Foe) -> void: pass
	var cases: Array = [
		["too close", {"player": _v(12.5 - T.MIN + 0.1, 3.5)}, nothing],
		["not engaged", {"engaged": false}, nothing],
		["not quiet", {"quiet": false}, nothing],
		["staggered", {}, func(f: CombatRules.Foe) -> void: f.stun = 0.3],
		["mid-swing", {}, func(f: CombatRules.Foe) -> void: f.windup = 0.3],
	]
	for c: Array in cases:
		var why: String = c[0]
		var k: Toll.TollState = Toll.new_toll()
		var f: CombatRules.Foe = CombatRules.new_foe()
		k.t = 0
		(c[2] as Callable).call(f)
		check_eq(Toll.step_toll(k, f, _input(c[1])), "none", why)
		check_eq(k.phase, "ready", why)
		check_bits(k.t, 0, why)
	var k2: Toll.TollState = Toll.new_toll()
	var f2: CombatRules.Foe = CombatRules.new_foe()
	k2.t = 0
	f2.routed = true
	check_eq(Toll.step_toll(k2, f2, _input()), "none", "routed")
	check_bits(k2.t, 0, "routed")
	_pure()

func test_looks_again_after_retry_only_when_there_is_no_store_to_take() -> void:
	var k: Toll.TollState = Toll.new_toll()
	var f: CombatRules.Foe = CombatRules.new_foe()
	k.t = 0
	var none: Callable = func() -> Toll.TollTarget: return null
	check_eq(Toll.step_toll(k, f, _input({"pick": none})), "none")
	check_bits(k.t, T.RETRY)
	check_eq(k.phase, "ready")
	_pure()

func test_takes_on_arrival_the_feet_kept_for_the_shove_and_the_store_is_taken_after_take() -> void:
	var g: Array = _going()
	var k: Toll.TollState = g[0]
	var f: CombatRules.Foe = g[1]
	var feet: SvProjection.Vec2 = _v(k.stand.x + 0.1, k.stand.y)
	check_eq(Toll.step_toll(k, f, _input({"at": feet, "arrived": true})), "take")
	check_eq(k.phase, "take")
	check_bits(k.t, T.TAKE)
	_check_pt(k.at, feet, "k.at")
	check(not is_same(k.at, feet), "k.at is a copy")
	var ev: String = "none"
	var n: int = 0
	while ev == "none" and n < 1000:
		ev = Toll.step_toll(k, f, _input({"at": feet, "arrived": true}))
		n += 1
	check_eq(ev, "taken")
	check(absf(n * DT - T.TAKE) < CLOSE_1, "n %d" % n)
	check_eq(k.phase, "ready")
	check_bits(k.t, T.AGAIN)
	_pure()

func test_ticks_the_swing_cooldown_on_the_way_and_in_the_take_no_swing_in_between() -> void:
	var g: Array = _going()
	var k: Toll.TollState = g[0]
	var f: CombatRules.Foe = g[1]
	f.cooldown = 1
	Toll.step_toll(k, f, _input())
	check(absf(f.cooldown - (1 - DT)) < CLOSE_9, "cooldown %s" % f.cooldown)
	Toll.step_toll(k, f, _input({"at": k.stand, "arrived": true}))
	Toll.step_toll(k, f, _input({"at": k.stand, "arrived": true}))
	check(absf(f.cooldown - (1 - 3 * DT)) < CLOSE_9, "cooldown %s" % f.cooldown)
	_pure()

func test_a_bark_or_a_blow_on_the_way_or_in_the_take_stops_it_with_cooldown() -> void:
	for phase: String in ["go", "take"]:
		var g: Array = _going() if phase == "go" else _taking()
		var k: Toll.TollState = g[0]
		var f: CombatRules.Foe = g[1]
		CombatRules.damage_foe(f, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false)
		check_eq(Toll.step_toll(k, f, _input({"at": k.stand, "arrived": true})), "stopped", phase)
		check_eq(k.phase, "ready", phase)
		check_bits(k.t, T.COOLDOWN, phase)
	_pure()

func test_a_shove_off_his_spot_stops_the_take_over_spot_slack_not_under_it() -> void:
	var g: Array = _taking()
	var k: Toll.TollState = g[0]
	check_eq(Toll.step_toll(k, g[1], _input({"at": _v(k.at.x + T.SPOT_SLACK - 0.01, k.at.y), "arrived": true})), "none")
	g = _taking()
	k = g[0]
	check_eq(Toll.step_toll(k, g[1], _input({"at": _v(k.at.x + T.SPOT_SLACK + 0.01, k.at.y), "arrived": true})), "stopped")
	check_bits(k.t, T.COOLDOWN)
	_pure()

func test_zampano_on_the_store_foils_it_even_at_pickup_radius_and_on_the_step_the_take_would_end() -> void:
	var g: Array = _taking()
	var k: Toll.TollState = g[0]
	k.t = DT / 2
	var on: SvProjection.Vec2 = _v(k.target.x - Config.STORY.PICKUP_RADIUS, k.target.y)
	check_eq(Toll.step_toll(k, g[1], _input({"at": k.stand, "arrived": true, "player": on})), "foiled")
	check_eq(k.phase, "ready")
	check_bits(k.t, T.COOLDOWN)
	var h: Array = _going()
	check_eq(Toll.step_toll(h[0], h[1], _input({"store": "gone"})), "foiled")
	_pure()

func test_gives_up_silently_when_the_store_is_no_longer_spare_or_the_trot_never_gets_there_again() -> void:
	var g: Array = _taking()
	var k: Toll.TollState = g[0]
	check_eq(Toll.step_toll(k, g[1], _input({"at": k.stand, "arrived": true, "store": "closed"})), "abort")
	check_bits(k.t, T.AGAIN)
	g = _going()
	k = g[0]
	var ev: String = "none"
	var n: int = 0
	while n < 2000 and ev == "none":
		ev = Toll.step_toll(k, g[1], _input())
		n += 1
	check_eq(ev, "abort")
	check_bits(k.t, T.AGAIN)
	_pure()

## JSON.stringify(k): every field of a toll, in order.
static func _toll_text(k: Toll.TollState) -> String:
	return "%s %s %s %s %s" % [k.phase, JsNumber.bits(k.t), _bits_pt(k.target), _bits_pt(k.stand), _bits_pt(k.at)]

static func _bits_pt(p: SvProjection.Vec2) -> String:
	return "(%s, %s)" % [JsNumber.bits(p.x), JsNumber.bits(p.y)]

func test_a_routed_foe_stops_nothing_and_changes_nothing() -> void:
	var g: Array = _taking()
	var k: Toll.TollState = g[0]
	var f: CombatRules.Foe = g[1]
	f.routed = true
	var before: String = _toll_text(k)
	check_eq(Toll.step_toll(k, f, _input({"at": k.stand, "arrived": true})), "none")
	check_eq(_toll_text(k), before)
	_pure()

# --- one bully move at a time (othersBusy) and the toll ---------------------------------------------------------------

func test_sees_another_foe_s_trot_or_take_not_itself_not_the_ready_not_the_routed() -> void:
	var me: CombatRules.Foe = CombatRules.new_foe()
	var other: CombatRules.Foe = CombatRules.new_foe()
	other.toll = Toll.new_toll()
	check(not DirtyTrick.others_busy([me, other], me), "ready")
	other.toll.phase = "go"
	check(DirtyTrick.others_busy([me, other], me), "go")
	check(not DirtyTrick.others_busy([other], other), "himself")
	other.toll.phase = "take"
	check(DirtyTrick.others_busy([me, other], me), "take")
	other.routed = true
	check(not DirtyTrick.others_busy([me, other], me), "routed")
	_pure()

# --- the toll numbers (COMBAT.TOLL) -----------------------------------------------------------------------------------

func test_keep_the_bark_the_walk_the_store_and_the_telegraphs_fair() -> void:
	var walk: float = Config.PLAYER.WALK_SPEED
	var bark: float = Config.COMBAT.BARK.RADIUS
	check(T.MIN > bark, "MIN")
	check(T.TARGET_MIN > Config.STORY.PICKUP_RADIUS, "TARGET_MIN")
	check(T.SPEED < walk, "SPEED")
	# Time to walk into bark range of the stand and bark, or onto the store, even from SEEN.
	check(T.TAKE >= (T.SEEN + T.STAND - bark) / walk + 0.5, "TAKE: to bark")
	check(T.TAKE >= (T.SEEN - Config.STORY.PICKUP_RADIUS) / walk + 0.5, "TAKE: to take it first")
	check(T.TAKE >= Config.COMBAT.BARK.COOLDOWN, "TAKE: a bark's cooldown")
	check(T.COOLDOWN > T.TAKE, "COOLDOWN")
	check(T.RANGE >= Config.COMBAT.FOE.CHASE_RADIUS, "RANGE")
	check(T.SEEN > T.TARGET_MIN, "SEEN")
	check(T.KEEP >= 1, "KEEP")
	check(T.TAKES >= 1, "TAKES")
	check_bits(T.TURNS[0], 0)

func test_stand_him_behind_the_store_so_it_is_drawn_in_front_of_his_paws_painter_gx_gy_depth_bias() -> void:
	# A pickup's depthBias is -0.2 (walkStep.ts, PickupEntity), an actor's 0; his goto stops up to
	# 0.15 tiles short of the stand in any direction (actor.ts), which moves gx + gy by 0.15 × √2.
	var pickup_bias: float = -0.2
	var up: float = JsMath.atan2(-1, -1)
	for turn: float in T.TURNS:
		var a: float = up + turn
		var sum: float = T.STAND * (JsMath.cos(a) + JsMath.sin(a))
		check(sum + 0.15 * JsMath.SQRT2 < pickup_bias, "turn %s" % turn)

func test_fit_bagnaskiz_s_delivered_eat_clip_plain_and_crowned_bites_bites_in_take_never_too_fast() -> void:
	for key: String in ["bagnaskiz", "bagnaskizEmperor"]:
		var clip: Manifest.AnimDef = Manifest.CHARACTERS[key].anims.get("eat")
		check(clip != null, key)
		if clip == null:
			continue
		var duration: float = AnimationTiming.animation_duration(clip)
		check(T.TAKE >= duration, key)
		var rate: float = (T.BITES * duration) / T.TAKE
		check(rate >= 1, "%s: rate %s" % [key, rate])
		check(rate <= 1.5, "%s: rate %s" % [key, rate])

func test_his_dream_faces_keep_the_eat_clip_whoever_zampano_is_played_as() -> void:
	for key: String in ["bagnaskiz", "bagnaskizEmperor"]:
		for ch: float in [2.0, 3.0, 5.0, 6.0, 7.0]:
			for play_as: String in Manifest.PLAY_AS:
				var k: String = Costumes.dream_costume(key, ch, play_as)
				check(Manifest.CHARACTERS.has(k) and Manifest.CHARACTERS[k].anims.has("eat"), "%s %s %s" % [key, ch, play_as])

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

static func _target_text(r: Toll.TollTarget) -> String:
	return "null" if r == null else "target %s stand %s" % [_pt_text(r.target), _pt_text(r.stand)]

## tollTarget against the fixture's null or [target x, y, stand x, y]: the target exactly, the stand within 4 ulps.
static func _target_eq(r: Toll.TollTarget, want: Variant) -> bool:
	if want == null or r == null:
		return want == null and r == null
	var w: Array = want
	return _eq(r.target.x, _f(w[0])) and _eq(r.target.y, _f(w[1])) and TestCase.near(r.stand.x, _f(w[2])) \
		and TestCase.near(r.stand.y, _f(w[3]))

## Checks tollTarget over one map's fixture; [rows, stores found].
func _check_targets(fixture_name: String, map: GameMap) -> Array[int]:
	var data: Dictionary = Fixtures.load(fixture_name)
	check_eq(float(map.width), _f(data["width"]), fixture_name + " width")
	check_eq(float(map.height), _f(data["height"]), fixture_name + " height")
	var sets: Array = []
	for s: Dictionary in data["sets"]:
		sets.append(_pts_of(s["stores"]))
	var bad: int = 0
	var found: int = 0
	var rows: int = 0
	for row: Array in data["rows"]:
		rows += 1
		var from: SvProjection.Vec2 = _v(_f(row[0]), _f(row[1]))
		var p: SvProjection.Vec2 = _v(_f(row[2]), _f(row[3]))
		var stores: Array[SvProjection.Vec2] = sets[int(_f(row[4]))]
		var r: Toll.TollTarget = Toll.toll_target(map, from, p, stores)
		if r != null:
			found += 1
			if stores.any(func(s: SvProjection.Vec2) -> bool: return is_same(s, r.target)):
				bad += 1
				check(false, "%s: toll_target's target is the caller's own point" % fixture_name)
		if not _target_eq(r, row[7]):
			bad += 1
			if bad <= 10:
				check(false, "%s: toll_target(%s, %s, set %d) gave %s, expected %s" % [fixture_name, _pt_text(from),
					_pt_text(p), int(_f(row[4])), _target_text(r), var_to_str(row[7])])
	if data.has("edges"):
		for row: Array in data["edges"]:
			rows += 1
			var from: SvProjection.Vec2 = _v(_f(row[1]), _f(row[2]))
			var p: SvProjection.Vec2 = _v(_f(row[3]), _f(row[4]))
			var r: Toll.TollTarget = Toll.toll_target(map, from, p, _pts_of(row[5]))
			if not _target_eq(r, row[8]):
				bad += 1
				check(false, "%s: the edge %s gave %s, expected %s" % [fixture_name, row[0], _target_text(r), var_to_str(row[8])])
	check_eq(bad, 0, fixture_name + ": rows that differ")
	_pure()
	return [rows, found]

## The stage `key` as story/engine/stage.gd parses it.
static func _story_map(key: String) -> GameMap:
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	return GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))

func test_fixture_targets_over_the_ts_test_field() -> void:
	var n: Array[int] = _check_targets("trick_toll/spots_field", _the_field())
	check(n[0] == 214 and n[1] > 20, "rows %d, stores %d" % [n[0], n[1]])

func test_fixture_targets_over_the_ts_test_decks() -> void:
	var n: Array[int] = _check_targets("trick_toll/spots_decks", GameMap.new(Level.parse_ascii_map(DECKS_ROWS)))
	check(n[0] == 198 and n[1] > 20, "rows %d, stores %d" % [n[0], n[1]])

func test_fixture_targets_over_the_deck_to_deck_stage() -> void:
	var n: Array[int] = _check_targets("trick_toll/spots_deck_to_deck", _story_map("deckToDeck"))
	check(n[0] == 198 and n[1] > 20, "rows %d, stores %d" % [n[0], n[1]])

func test_fixture_targets_over_the_tourney_stage() -> void:
	var n: Array[int] = _check_targets("trick_toll/spots_tourney", _story_map("tourney"))
	check(n[0] == 198 and n[1] > 20, "rows %d, stores %d" % [n[0], n[1]])

## Replays one toll trace; the number of rows that differ.
func _replay_toll(index: int, trace: Dictionary, picks: Array[Toll.TollTarget], events: Dictionary) -> int:
	var f: CombatRules.Foe = CombatRules.new_foe(_f(trace["hp"]))
	var k: Toll.TollState = Toll.new_toll()
	f.toll = k
	check_bits(k.t, T.FIRST, "trace %d: a new toll's clock" % index)
	k.t = _f(trace["first"])
	var st: Dictionary = {"asked": 0}
	var bad: int = 0
	var n: int = 0
	for row: Array in trace["rows"]:
		n += 1
		var act: String = row[11]
		var a: float = _f(row[12]) if row[12] != null else 0.0
		match act:
			"bark":
				CombatRules.damage_foe(f, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false)
			"sword":
				CombatRules.damage_foe(f, Config.COMBAT.SWORD.DAMAGE, Config.COMBAT.SWORD.STUN)
			"stagger":
				CombatRules.stagger_foe(f, a)
			"windup":
				f.windup = a
			"route":
				f.routed = true
		var dt: float = _f(row[0])
		var dist: float = _f(row[1])
		var kk: int = int(_f(row[8]))
		var s: Toll.TollInput = Toll.TollInput.new()
		s.dt = dt
		s.dist = dist
		s.engaged = _f(row[2]) == 1.0
		s.quiet = _f(row[3]) == 1.0
		s.at = _v(_f(row[4]), _f(row[5]))
		s.player = _v(_f(row[6]), _f(row[7]))
		s.pick = func() -> Toll.TollTarget:
			st["asked"] = int(st["asked"]) + 1
			return null if kk < 0 else picks[kk]
		s.store = row[9]
		s.arrived = _f(row[10]) == 1.0
		var ev_f: String = ""
		var ev_t: String = ""
		if f.routed:
			ev_t = Toll.step_toll(k, f, s)
		elif k.phase != "ready":
			ev_t = Toll.step_toll(k, f, s)
		else:
			ev_f = CombatRules.step_foe(f, dt, dist)
			if ev_f == "none":
				ev_t = Toll.step_toll(k, f, s)
		events[ev_t] = true
		if ev_t == "go" and (is_same(k.target, picks[kk].target) or is_same(k.stand, picks[kk].stand)):
			bad += 1
			check(false, "trace %d step %d: the toll keeps the pick's own points" % [index, n])
		var got: Array = [ev_f, ev_t, float(st["asked"]), k.phase, k.t, k.target.x, k.target.y, k.stand.x, k.stand.y,
			k.at.x, k.at.y, f.stun, f.cooldown, f.windup, f.hp, 1.0 if f.routed else 0.0]
		var want: Array = row.slice(13)
		for j: int in got.size():
			var same: bool = _eq(got[j], _f(want[j])) if got[j] is float else got[j] == want[j]
			if not same:
				bad += 1
				if bad <= 5:
					check(false, "trace %d step %d (act '%s', dt %s): field %d is %s, expected %s" % [index, n, act, dt,
						j + 13, got[j], want[j]])
				break
	return bad

func test_fixture_toll_traces_stepped_as_the_fight_steps_them() -> void:
	var data: Dictionary = Fixtures.load("trick_toll/toll")
	var picks: Array[Toll.TollTarget] = []
	for w: Array in data["picks"]:
		picks.append(Toll.TollTarget.new(_v(_f(w[0]), _f(w[1])), _v(_f(w[2]), _f(w[3]))))
	var events: Dictionary = {}
	var bad: int = 0
	var traces: Array = data["traces"]
	for index: int in traces.size():
		bad += _replay_toll(index, traces[index], picks, events)
	check_eq(bad, 0, "rows that differ")
	for e: String in ["none", "go", "take", "taken", "stopped", "foiled", "abort"]:
		check(events.has(e), "the traces meet '%s'" % e)
	check_eq(traces.size(), 7, "traces")
	_pure()

func test_fixture_spare_stores_and_the_toll_allowed() -> void:
	var data: Dictionary = Fixtures.load("trick_toll/spare")
	check_near(Toll.UP, _f(data["up"]), "UP")
	var bad: int = 0
	for row: Array in data["spareFor"]:
		var got: float = Toll.spare_for(_f(row[0]), _f(row[1]), _f(row[2]))
		if not _eq(got, _f(row[3])):
			bad += 1
			if bad <= 10:
				check(false, "spare_for(%s, %s, %s) gave %s, expected %s" % [_f(row[0]), _f(row[1]), _f(row[2]), got, _f(row[3])])
	var allowed: int = 0
	for row: Array in data["tollAllowed"]:
		var got: bool = Toll.toll_allowed(_f(row[0]), _f(row[1]))
		if got:
			allowed += 1
		if got != (_f(row[2]) == 1.0):
			bad += 1
			if bad <= 10:
				check(false, "toll_allowed(%s, %s) gave %s" % [_f(row[0]), _f(row[1]), got])
	check_eq(bad, 0, "rows that differ")
	check(allowed > 5, "allowed %d" % allowed)
	_pure()

func test_fixture_stores_in_view() -> void:
	var views: Array = (Fixtures.load("trick_toll/spare") as Dictionary)["views"]
	var bad: int = 0
	var kept_n: int = 0
	for row: Dictionary in views:
		var w: Array = row["view"]
		var view: Depth.Rect = Depth.Rect.new(_f(w[0]), _f(w[1]), _f(w[2]), _f(w[3]))
		var points: Array[SvProjection.Vec2] = _pts_of(row["points"])
		var kept: Array[SvProjection.Vec2] = Toll.stores_in_view(points, view)
		var got: Array = kept.map(func(q: SvProjection.Vec2) -> float: return float(points.find(q)))
		var want: Array = (row["kept"] as Array).map(func(v: Variant) -> float: return _f(v))
		kept_n += kept.size()
		if got != want:
			bad += 1
			check(false, "stores_in_view over %s kept %s, expected %s" % [var_to_str(w), got, want])
	check_eq(bad, 0, "views that differ")
	check(kept_n > 50, "kept %d" % kept_n)
	_pure()
