## Port of tests/follow.test.ts
extends TestCase
## Every it() of tests/follow.test.ts (Follow, godot/src/systems/story/follow.gd) as a test_* method (the TS's generated
## its, one per look-round and lag, each a method of its own), then the fixtures of scripts/godot/dump/follow.dump.ts,
## computed by the TS and compared exactly (only + - * /, floor, round, min, max and Math.hypot, which JsMath.hypot
## ports exactly, make them; the TS test's own replays of the guard's beat use cos and sin, as the TS does):
## - `follow/plan_3_4`: 3.4's plan on the real stage (lido), the stage's `fits` replayed call by call (circleBlocked and
##   hidesSpot as the TS answered, the overlap with a guard's figure computed again here);
## - `follow/plans`: every other followLeader's plan (unplanned: the path's points), and 3.4's path unplanned;
## - `follow/planned`: 70 sampled plans (checkpoints, gates, several watchers, ties of `along`, fits replayed);
## - `follow/geometry`: distToBeat, overlookedBy, pathLengths, pointAlong, screenOverlap over sampled inputs with ties
##   (a -0 start, a leg too short to count, legs whose end is not a + (b - a));
## - `follow/gate`: backTurned, nextTurn, gateOpen, atGate, lastCheckpoint over sampled inputs with ties.

const LEAD := Config.STORY.LEAD
## toBeCloseTo(x) (precision 2): |got - x| < 10^-2 / 2.
const CLOSE_2: float = 0.005

## 3.4's follow (content/campaign/chapters/ch3.ts): the seller from '9' (58.5, 30.5) up to the camp's
## road, west across the end of the guard's beat, north to the council awning '8' (35.5, 22.5); the
## guard walks GUARD_A - GUARD_B, sight 3 tiles, half-angle 0.5, at 1 tile/s, 1.2 s at each end.
const SIGHT_RANGE: float = 3.0
const SIGHT_HALF_ANGLE: float = 0.5

var _plan_cache: Array[Follow.FollowWaypoint] = []
## GUARD_A, GUARD_B and GUARD, read once for the beat's replays (the TS reads its constants).
var _ga: SvProjection.Vec2 = null
var _gb: SvProjection.Vec2 = null
var _gw: Follow.Watcher = null

func _init() -> void:
	_ga = _guard_a()
	_gb = _guard_b()
	_gw = _guard()

## LIDO_PLACES (content/maps/venicePlan.ts, godot/data/plans/venice.json).
static func _l() -> Dictionary:
	return StoryMaps.VENICE_PLAN["LIDO_PLACES"]

static func _pt(d: Variant) -> SvProjection.Vec2:
	var p: Dictionary = d
	return SvProjection.Vec2.new(float(p["x"]), float(p["y"]))

static func _guard_a() -> SvProjection.Vec2:
	return _pt(_l()["GUARD_A"])

static func _guard_b() -> SvProjection.Vec2:
	return _pt(_l()["GUARD_B"])

static func _sel(k: int) -> SvProjection.Vec2:
	return _pt((_l()["SEL"] as Array)[k])

static func _seller_start() -> SvProjection.Vec2:
	return SvProjection.Vec2.new(58.5, 30.5)

static func _awning() -> SvProjection.Vec2:
	return SvProjection.Vec2.new(35.5, 22.5)

## `[SELLER_START, SELLER_START, ...L.SEL, AWNING]`.
static func _path() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = [_seller_start(), _seller_start()]
	for p: Variant in (_l()["SEL"] as Array):
		out.push_back(_pt(p))
	out.push_back(_awning())
	return out

static func _guard() -> Follow.Watcher:
	var beat: Array[SvProjection.Vec2] = [_guard_a(), _guard_b()]
	return Follow.Watcher.new(beat, SIGHT_RANGE + LEAD.SIGHT_MARGIN)

static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)

## `plan(o)`: planFollow of PATH with 3.4's options, `fits` given or not.
static func _plan(fits: Callable = Callable()) -> Array[Follow.FollowWaypoint]:
	var watchers: Array[Follow.Watcher] = [_guard()]
	return Follow.plan_follow(_path(), Follow.FollowPlanOptions.new(LEAD.CHECKPOINT_EVERY, LEAD.BEHIND, LEAD.STEP,
		watchers, true, fits))

## `plan()` without options, made once (pure: the TS makes it again each time).
func _plain_plan() -> Array[Follow.FollowWaypoint]:
	if _plan_cache.is_empty():
		_plan_cache = _plan()
	return _plan_cache

static func _cps(wps: Array[Follow.FollowWaypoint]) -> Array[Follow.FollowWaypoint]:
	var out: Array[Follow.FollowWaypoint] = []
	for w: Follow.FollowWaypoint in wps:
		if w.back != null:
			out.push_back(w)
	return out

static func _gates(wps: Array[Follow.FollowWaypoint]) -> Array[Follow.FollowWaypoint]:
	var out: Array[Follow.FollowWaypoint] = []
	for w: Follow.FollowWaypoint in wps:
		if w.gate != null:
			out.push_back(w)
	return out

static func _hurries(wps: Array[Follow.FollowWaypoint]) -> Array[Follow.FollowWaypoint]:
	var out: Array[Follow.FollowWaypoint] = []
	for w: Follow.FollowWaypoint in wps:
		if w.hurry:
			out.push_back(w)
	return out

func _check_pt(got: SvProjection.Vec2, x: float, y: float, msg: String) -> void:
	check_bits(got.x, x, msg + " x")
	check_bits(got.y, y, msg + " y")

# --- describe('following past a guard: the geometry') ----------------------------------------------------------------

func test_measures_a_point_against_a_beat() -> void:
	var one: Array[SvProjection.Vec2] = [_v(0, 0)]
	var line: Array[SvProjection.Vec2] = [_v(0, 0), _v(0, 4)]
	check(absf(Follow.dist_to_beat(_v(0, 3), one) - 3) < CLOSE_2, "to a point")
	check(absf(Follow.dist_to_beat(_v(2, 1), line) - 2) < CLOSE_2, "beside a leg")
	check(absf(Follow.dist_to_beat(_v(0, 6), line) - 2) < CLOSE_2, "past its end")
	var guards: Array[Follow.Watcher] = [_guard()]
	check_eq(Follow.overlooked_by(_v(_guard_a().x, 28.5), guards), [0] as Array[int])
	check_eq(Follow.overlooked_by(_v(44.5, 28.5), guards), [] as Array[int])

func test_walks_a_polyline_by_its_length() -> void:
	var p: Array[SvProjection.Vec2] = [_v(0, 0), _v(4, 0), _v(4, 3)]
	var l: Array[float] = Follow.path_lengths(p)
	check_eq(l, [0.0, 4.0, 7.0] as Array[float])
	_check_pt(Follow.point_along(p, l, 2), 2, 0, "2")
	_check_pt(Follow.point_along(p, l, 5), 4, 1, "5")
	_check_pt(Follow.point_along(p, l, -1), 0, 0, "-1")
	_check_pt(Follow.point_along(p, l, 99), 4, 3, "99")

# --- describe('following past a guard: the plan') --------------------------------------------------------------------

func test_without_checkpoints_or_gates_is_the_path_itself_the_other_follows_are_unchanged() -> void:
	var watchers: Array[Follow.Watcher] = [_guard()]
	var wps: Array[Follow.FollowWaypoint] = Follow.plan_follow(_path(), Follow.FollowPlanOptions.new(0, LEAD.BEHIND,
		LEAD.STEP, watchers, false))
	var path: Array[SvProjection.Vec2] = _path()
	check_eq(wps.size(), path.size() - 1, "one waypoint a point")
	for k: int in wps.size():
		_check_pt(wps[k].at, path[k + 1].x, path[k + 1].y, "point %d" % k)
		check_eq(wps[k].src, k, "src %d" % k)
		check(wps[k].back == null and wps[k].gate == null and not wps[k].hurry, "point %d: no back, gate, hurry" % k)

func test_puts_a_gate_on_the_camps_road_just_before_the_guards_beat_a_checkpoint_too() -> void:
	var wps: Array[Follow.FollowWaypoint] = _plan()
	var gates: Array[Follow.FollowWaypoint] = _gates(wps)
	check_eq(gates.size(), 1, "gates")
	if gates.size() != 1:
		return
	var g: Follow.FollowWaypoint = gates[0]
	var guard: Follow.Watcher = _guard()
	# On the road (y 28.5), east of the crossing, outside the guard's reach; the dog behind it further east.
	check(absf(g.at.y - 28.5) < CLOSE_2, "on the road: %s" % g.at.y)
	check(g.at.x > _guard_a().x + 2, "east of the crossing")
	check(g.at.x < _sel(0).x, "west of the road's start")
	check(Follow.dist_to_beat(g.at, guard.beat) > guard.reach, "out of reach")
	check(g.back != null, "a checkpoint")
	check(g.back.x > g.at.x, "the dog behind it, further east")
	# Its stretch is the crossing: it holds the point where the road meets the beat's line.
	check_eq(g.gate.watchers, [0] as Array[int])
	var meets: bool = false
	var all_in: bool = true
	for q: SvProjection.Vec2 in g.gate.stretch:
		if absf(q.x - _guard_a().x) < LEAD.STEP:
			meets = true
		if not (Follow.dist_to_beat(q, guard.beat) <= guard.reach):
			all_in = false
	check(meets, "the stretch holds the crossing")
	check(all_in, "the stretch is overlooked")
	# Then the end of the crossing, hurried to, a step past the stretch and out of the guard's reach.
	var after: Follow.FollowWaypoint = wps[wps.find(g) + 1]
	check(after.hurry, "hurried to")
	check(after.at.x < g.gate.stretch[g.gate.stretch.size() - 1].x, "past the stretch")
	check(Follow.dist_to_beat(after.at, guard.beat) > guard.reach, "out of reach")
	check_eq(_hurries(wps).size(), 1, "one hurried")

func test_puts_no_checkpoint_where_the_guard_could_see_the_seller_or_the_dog_put_back_behind_him() -> void:
	var wps: Array[Follow.FollowWaypoint] = _plan()
	var cps: Array[Follow.FollowWaypoint] = _cps(wps)
	var guard: Follow.Watcher = _guard()
	check(cps.size() >= 3, "checkpoints: %d" % cps.size())
	for c: Follow.FollowWaypoint in cps:
		check(Follow.dist_to_beat(c.at, guard.beat) > guard.reach, "the seller unseen")
		check(Follow.dist_to_beat(c.back, guard.beat) > guard.reach, "the dog unseen")
		# The dog's spot is BEHIND tiles back along the path (less only near the start).
		check(c.along - JsMath.hypot(c.at.x - c.back.x, c.at.y - c.back.y) <= c.along, "behind him")
	# In order along the path, the path's own points among them in their order, half a spacing apart at least.
	for k: int in range(1, wps.size()):
		check(wps[k].along >= wps[k - 1].along, "in order at %d" % k)
	var srcs: Array = []
	for w: Follow.FollowWaypoint in wps:
		if w.src != null:
			srcs.push_back(w.src)
	check_eq(srcs, [0, 1, 2, 3, 4])
	for k: int in range(1, cps.size()):
		check(cps[k].along - cps[k - 1].along >= LEAD.CHECKPOINT_EVERY / 2 - LEAD.STEP, "spacing at %d" % k)
	# One past the crossing: caught after it, he does not cross again.
	var path: Array[SvProjection.Vec2] = _path()
	var crossing: float = (path[2].x - _guard_a().x
		+ JsMath.hypot(path[2].x - _seller_start().x, path[2].y - _seller_start().y))
	var past: bool = false
	for c: Follow.FollowWaypoint in cps:
		if c.along > crossing:
			past = true
	check(past, "one past the crossing")

func test_measures_figures_covering_each_other_on_screen() -> void:
	var man: Depth.Rect = NativeCast.HUMAN_CAST["knight"].body.box
	check_eq(Follow.screen_overlap(_v(10, 10), Actor.CAST_BOX, _v(10, 10), man, 0.25), true, "on him")
	# A row behind him on screen, right above his feet: covered by him (or covering him).
	check_eq(Follow.screen_overlap(_v(9.5, 9.5), Actor.CAST_BOX, _v(10, 10), man, 0.25), true, "a row behind")
	check_eq(Follow.screen_overlap(_v(14, 10), Actor.CAST_BOX, _v(10, 10), man, 0.25), false, "aside")

## The stage's rule of the TS test: clear of the guard's figure at either end of his beat.
static func _clear(p: SvProjection.Vec2, who: String) -> bool:
	var man: Depth.Rect = NativeCast.HUMAN_CAST["knight"].body.box
	var seller: Depth.Rect = NativeCast.HUMAN_CAST["venetian"].body.box
	for g: SvProjection.Vec2 in [_guard_a(), _guard_b()]:
		if Follow.screen_overlap(p, Actor.CAST_BOX if who == "dog" else seller, g, man, Config.STORY.SPOT_HIDDEN):
			return false
	return true

func test_with_the_stages_rule_puts_the_dog_and_the_seller_back_clear_of_the_guards_figure_at_either_end_of_his_beat() -> void:
	var wps: Array[Follow.FollowWaypoint] = _plan(func(p: SvProjection.Vec2, who: String) -> bool: return _clear(p, who))
	var cps: Array[Follow.FollowWaypoint] = _cps(wps)
	check_eq(_gates(wps).size(), 1, "gates")
	# Still one after the crossing (where the guard's figure at the near end of his beat, which
	# covers the road up-screen of him, no longer covers the dog).
	var hurries: Array[Follow.FollowWaypoint] = _hurries(wps)
	check(not hurries.is_empty(), "a hurried waypoint")
	if hurries.is_empty():
		return
	var end: Follow.FollowWaypoint = hurries[0]
	var after: bool = false
	for c: Follow.FollowWaypoint in cps:
		if c.along > end.along and c.along < end.along + 2 * LEAD.CHECKPOINT_EVERY:
			after = true
	check(after, "one after the crossing")
	for c: Follow.FollowWaypoint in cps:
		check(_clear(c.at, "leader"), "the seller clear at %s" % c.along)
		check(_clear(c.back, "dog"), "the dog clear at %s" % c.along)

func test_keeps_checkpoints_off_ground_the_stage_says_does_not_fit() -> void:
	var fits: Callable = func(p: SvProjection.Vec2, _who: String) -> bool: return p.x > 45 or p.y < 27
	var wps: Array[Follow.FollowWaypoint] = _plan(fits)
	for c: Follow.FollowWaypoint in _cps(wps):
		for q: SvProjection.Vec2 in [c.at, c.back]:
			check(q.x > 45 or q.y < 27, "(%s, %s) fits" % [q.x, q.y])

func test_knows_the_last_checkpoint_the_leader_passed() -> void:
	var wps: Array[Follow.FollowWaypoint] = _plan()
	var first: int = -1
	var gate: int = -1
	var last: int = -1
	for k: int in wps.size():
		if wps[k].back != null and first < 0:
			first = k
		if wps[k].gate != null and gate < 0:
			gate = k
		last = maxi(last, k if wps[k].back != null else -1)
	check_eq(Follow.last_checkpoint(wps, 0), -1, "none reached")
	check_eq(Follow.last_checkpoint(wps, first), -1, "before the first")
	check_eq(Follow.last_checkpoint(wps, first + 1), first, "the first")
	# The gate counts as soon as he stands at it (reached, announced), before he crosses.
	check_eq(Follow.last_checkpoint(wps, gate + 1), gate, "the gate")
	check_eq(Follow.last_checkpoint(wps, wps.size()), last, "the last")

# --- describe('following past a guard: the gate') --------------------------------------------------------------------

static func _stretch() -> Array[SvProjection.Vec2]:
	return [_v(50, 28.5), _v(51.5, 28.5), _v(53, 28.5)]

func test_sees_a_back_turned_on_the_stretch_or_a_guard_out_of_reach() -> void:
	var reach: float = _guard().reach
	check_eq(Follow.back_turned(_guard_a(), _v(0, -1), _stretch(), reach), false, "facing it")
	check_eq(Follow.back_turned(_guard_a(), _v(0, 1), _stretch(), reach), true, "his back to it")
	check_eq(Follow.back_turned(_v(51.5, 40), _v(0, -1), _stretch(), reach), true, "out of reach")
	# Half turned (looking along the road): part of the stretch is still in front of him.
	check_eq(Follow.back_turned(_guard_a(), _v(1, 0), _stretch(), reach), false, "half turned")

static func _turns(t: Follow.Turn) -> Array[Follow.Turn]:
	return [t]

func test_opens_only_on_a_fresh_turn_of_his_back_or_after_the_longest_wait() -> void:
	var t: Follow.Turn = Follow.next_turn(null, true, 1.0 / 60.0)
	# Turned away before the leader looked: not seen turning, the gate stays shut.
	check_eq(t.away_for, INF, "never seen turning")
	check_eq(Follow.gate_open(_turns(t), 0, LEAD.FRESH, LEAD.MAX_WAIT), false, "shut")
	t = Follow.next_turn(t, false, 1.0 / 60.0)
	check_eq(Follow.gate_open(_turns(t), 0, LEAD.FRESH, LEAD.MAX_WAIT), false, "facing")
	t = Follow.next_turn(t, true, 1.0 / 60.0)
	check_bits(t.away_for, 0, "just turned")
	check_eq(Follow.gate_open(_turns(t), 0, LEAD.FRESH, LEAD.MAX_WAIT), true, "fresh")
	var k: int = 0
	while k < 60 * LEAD.FRESH + 2:
		t = Follow.next_turn(t, true, 1.0 / 60.0)
		k += 1
	check_eq(Follow.gate_open(_turns(t), 0, LEAD.FRESH, LEAD.MAX_WAIT), false, "stale")
	check_eq(Follow.gate_open(_turns(t), LEAD.MAX_WAIT, LEAD.FRESH, LEAD.MAX_WAIT), true, "the longest wait")
	check_eq(Follow.gate_open(_turns(Follow.Turn.new(false, 0)), LEAD.MAX_WAIT, LEAD.FRESH, LEAD.MAX_WAIT), true,
		"the longest wait, facing")
	check_eq(Follow.gate_open([] as Array[Follow.Turn], 0, LEAD.FRESH, LEAD.MAX_WAIT), true, "nobody")

func _check_at(got: Follow.AtGate, go: bool, waited: float, msg: String) -> void:
	check_eq(got.go, go, msg + " go")
	check_bits(got.waited, waited, msg + " waited")

func test_counts_the_longest_wait_only_while_the_dog_stands_close() -> void:
	var shut: Follow.Turn = Follow.Turn.new(false, 0)
	var fresh: Follow.Turn = Follow.Turn.new(true, 0)
	# Hanging back: never goes, and the wait starts again, however long he has waited.
	_check_at(Follow.at_gate(LEAD.MAX_WAIT + 5, _turns(fresh), false, 1.0 / 60.0, LEAD.FRESH, LEAD.MAX_WAIT), false, 0,
		"hanging back")
	# Close: waits on a guard who faces the road, goes on his fresh turn or after the longest wait.
	_check_at(Follow.at_gate(1, _turns(shut), true, 0.5, LEAD.FRESH, LEAD.MAX_WAIT), false, 1.5, "facing")
	_check_at(Follow.at_gate(1, _turns(fresh), true, 0.5, LEAD.FRESH, LEAD.MAX_WAIT), true, 1, "fresh")
	check_eq(Follow.at_gate(LEAD.MAX_WAIT, _turns(shut), true, 0.5, LEAD.FRESH, LEAD.MAX_WAIT).go, true, "longest")

## The guard's beat as the actor walks it (entities/actor.ts `patrol`): to the next point at his
## speed facing the way he walks, then a pause there, looking round (his facing swinging by
## `swing` rad at most); the seller and a dog `lag` tiles behind him along the road. For every
## phase of the beat the seller reaches the gate in, he waits for it to open and crosses: the dog
## is never inside the guard's cone on the way. (Returns [at, facing].)
func _beat_at(t: float, swing: float) -> Array[SvProjection.Vec2]:
	var a: SvProjection.Vec2 = _ga
	var b: SvProjection.Vec2 = _gb
	var leg: float = JsMath.hypot(b.x - a.x, b.y - a.y) / 1
	var pause: float = 1.2
	var cycle: float = 2 * (leg + pause)
	var u: float = JsMath.rem(JsMath.rem(t, cycle) + cycle, cycle)
	if u < leg:
		return [_v(a.x + (b.x - a.x) * (u / leg), a.y + (b.y - a.y) * (u / leg)), _dir(a, b)]
	if u < leg + pause:
		return [b, _turn(_dir(a, b), swing)]
	if u < 2 * leg + pause:
		var v: float = u - leg - pause
		return [_v(b.x + (a.x - b.x) * (v / leg), b.y + (a.y - b.y) * (v / leg)), _dir(b, a)]
	return [a, _turn(_dir(b, a), swing)]

static func _dir(p: SvProjection.Vec2, q: SvProjection.Vec2) -> SvProjection.Vec2:
	var l: float = JsMath.hypot(q.x - p.x, q.y - p.y)
	return _v((q.x - p.x) / l, (q.y - p.y) / l)

static func _turn(f: SvProjection.Vec2, a: float) -> SvProjection.Vec2:
	return _v(f.x * JsMath.cos(a) - f.y * JsMath.sin(a), f.x * JsMath.sin(a) + f.y * JsMath.cos(a))

static func _sees(g: Array[SvProjection.Vec2], p: SvProjection.Vec2) -> bool:
	var dx: float = p.x - g[0].x
	var dy: float = p.y - g[0].y
	var d: float = JsMath.hypot(dx, dy)
	return d <= SIGHT_RANGE and (d < 0.8 or (dx * g[1].x + dy * g[1].y) / d >= JsMath.cos(SIGHT_HALF_ANGLE))

## `gate`: the plan's gate.
func _gate() -> Follow.FollowWaypoint:
	return _gates(_plain_plan())[0]

## Whether the guard, at `t` s into his beat, has his back to the gate's stretch.
func _away(t: float, swing: float, gate: Follow.FollowWaypoint, reach: float) -> bool:
	var g: Array[SvProjection.Vec2] = _beat_at(t, swing)
	return Follow.back_turned(g[0], g[1], gate.gate.stretch, reach)

## His back watched from the follow's start, a beat before `t` (the seller may reach the gate just after a turn, up to
## FRESH s late).
func _watched(t: float, swing: float, dt: float, gate: Follow.FollowWaypoint, reach: float) -> Follow.Turn:
	var turn: Follow.Turn = null
	var u: float = t - 7
	while u < t:
		turn = Follow.next_turn(turn, _away(u, swing, gate, reach), dt)
		u += dt
	return turn

## From the gate at `t` s into the guard's beat, across at 3.4's pace (1.8 tiles/s) hurried
## (CROSS_PACE) to the end of the stretch, the dog `lag` behind him on the road, until the dog is
## past the beat's reach: the longest the dog stays in the guard's cone, seconds.
func _crossing(t: float, swing: float, lag: float, dt: float, gate: Follow.FollowWaypoint) -> float:
	var guard: Follow.Watcher = _gw
	var ahead: SvProjection.Vec2 = _v(_sel(1).x, _sel(1).y)
	var end: float = _hurries(_plain_plan())[0].at.x
	var seen: float = 0
	var worst: float = 0
	var s: float = 0
	while true:
		var dog: SvProjection.Vec2 = _v(gate.at.x - s + lag, ahead.y)
		if Follow.dist_to_beat(dog, guard.beat) > guard.reach and dog.x < _ga.x:
			break
		seen = seen + dt if _sees(_beat_at(t, swing), dog) else 0.0
		worst = JsMath.max(worst, seen)
		s += 1.8 * (LEAD.CROSS_PACE if gate.at.x - s > end else 1.0) * dt
		t += dt
	return worst

## The dog a step behind (the autopilot), as far as the seller sets off with, and nearly as far as he lets him lag.
func _cross_whenever_he_comes(swing: float, lag: float) -> void:
	var dt: float = 1.0 / 60.0
	var gate: Follow.FollowWaypoint = _gate()
	var reach: float = _gw.reach
	var worst: float = 0
	var phase: float = 0
	while phase < 6.4:
		var t: float = phase
		var turn: Follow.Turn = _watched(phase, swing, dt, gate, reach)
		# Waiting at the gate, the dog close.
		var waited: float = 0
		while true:
			turn = Follow.next_turn(turn, _away(t, swing, gate, reach), dt)
			var at: Follow.AtGate = Follow.at_gate(waited, _turns(turn), true, dt, LEAD.FRESH, LEAD.MAX_WAIT)
			if at.go:
				break
			waited = at.waited
			if not (waited < LEAD.MAX_WAIT):
				check(false, "phase %s: waited %s" % [phase, waited])
			t += dt
		worst = JsMath.max(worst, _crossing(t, swing, lag, dt, gate))
		phase += 0.1
	check_bits(worst, 0, "the longest the dog is seen")

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_0_rad_the_dog_1_1_tiles_behind() -> void:
	_cross_whenever_he_comes(0, 1.1)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_0_rad_the_dog_close_tiles_behind() -> void:
	_cross_whenever_he_comes(0, LEAD.CLOSE)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_0_rad_the_dog_wait_distance_tiles_behind() -> void:
	_cross_whenever_he_comes(0, LEAD.WAIT_DISTANCE - 0.2)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_0_75_rad_the_dog_1_1_tiles_behind() -> void:
	_cross_whenever_he_comes(0.75, 1.1)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_0_75_rad_the_dog_close_tiles_behind() -> void:
	_cross_whenever_he_comes(0.75, LEAD.CLOSE)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_0_75_rad_the_dog_wait_distance_tiles_behind() -> void:
	_cross_whenever_he_comes(0.75, LEAD.WAIT_DISTANCE - 0.2)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_minus_0_75_rad_the_dog_1_1_tiles_behind() -> void:
	_cross_whenever_he_comes(-0.75, 1.1)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_minus_0_75_rad_the_dog_close_tiles_behind() -> void:
	_cross_whenever_he_comes(-0.75, LEAD.CLOSE)

func test_lets_the_dog_cross_unseen_whenever_the_seller_comes_look_round_minus_0_75_rad_the_dog_wait_distance_tiles_behind() -> void:
	_cross_whenever_he_comes(-0.75, LEAD.WAIT_DISTANCE - 0.2)

## The dog hangs back at the gate, inside WAIT_DISTANCE but further than CLOSE, longer than the
## longest wait, then comes close at any moment of the guard's beat (the worst included): the
## seller still waits for the guard's fresh turn, and the dog, following closely, is never seen.
func _cross_after_hanging_back(swing: float) -> void:
	var dt: float = 1.0 / 60.0
	var gate: Follow.FollowWaypoint = _gate()
	var reach: float = _gw.reach
	var worst: float = 0
	var comes: float = 0
	while comes < 6.4:
		var t: float = 0
		var turn: Follow.Turn = _watched(t, swing, dt, gate, reach)
		var waited: float = 0
		# Hanging back from the seller's arrival until MAX_WAIT + 1 + `comes` s, then close.
		while true:
			turn = Follow.next_turn(turn, _away(t, swing, gate, reach), dt)
			var at: Follow.AtGate = Follow.at_gate(waited, _turns(turn), t >= LEAD.MAX_WAIT + 1 + comes, dt, LEAD.FRESH,
				LEAD.MAX_WAIT)
			if at.go:
				break
			waited = at.waited
			if not (waited < LEAD.MAX_WAIT):
				check(false, "comes %s: waited %s" % [comes, waited])
			t += dt
		for lag: float in [1.1, 1.3, LEAD.CLOSE]:
			worst = JsMath.max(worst, _crossing(t, swing, lag, dt, gate))
		comes += 0.1
	check_bits(worst, 0, "the longest the dog is seen")

func test_lets_the_dog_cross_unseen_after_hanging_back_longer_than_the_longest_wait_look_round_0_rad() -> void:
	_cross_after_hanging_back(0)

func test_lets_the_dog_cross_unseen_after_hanging_back_longer_than_the_longest_wait_look_round_0_75_rad() -> void:
	_cross_after_hanging_back(0.75)

func test_lets_the_dog_cross_unseen_after_hanging_back_longer_than_the_longest_wait_look_round_minus_0_75_rad() -> void:
	_cross_after_hanging_back(-0.75)

# --- describe('following past a guard: the numbers') -----------------------------------------------------------------

func test_puts_the_dog_back_further_than_he_must_come_for_the_leader_to_set_off() -> void:
	check(LEAD.BEHIND > LEAD.CLOSE, "BEHIND > CLOSE")
	check(LEAD.CLOSE < LEAD.WAIT_DISTANCE, "CLOSE < WAIT_DISTANCE")

func test_every_waypoint_of_3_4_is_a_point_of_the_path_or_on_it() -> void:
	var wps: Array[Follow.FollowWaypoint] = _plan()
	var path: Array[SvProjection.Vec2] = _path()
	var l: Array[float] = Follow.path_lengths(path)
	for w: Follow.FollowWaypoint in wps:
		var on: SvProjection.Vec2 = Follow.point_along(path, l, w.along)
		check(JsMath.hypot(on.x - w.at.x, on.y - w.at.y) < 1e-9, "at %s" % w.along)

# --- Not in the TS test: the fixtures --------------------------------------------------------------------------------

static func _fpt(v: Variant) -> SvProjection.Vec2:
	var a: Array = v
	return SvProjection.Vec2.new(Fixtures.num(a[0]), Fixtures.num(a[1]))

static func _fpts(v: Variant) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for p: Variant in (v as Array):
		out.push_back(_fpt(p))
	return out

static func _fbox(v: Variant) -> Depth.Rect:
	var a: Array = v
	return Depth.Rect.new(Fixtures.num(a[0]), Fixtures.num(a[1]), Fixtures.num(a[2]), Fixtures.num(a[3]))

static func _fwatchers(v: Variant) -> Array[Follow.Watcher]:
	var out: Array[Follow.Watcher] = []
	for w: Variant in (v as Array):
		var d: Dictionary = w
		out.push_back(Follow.Watcher.new(_fpts(d["beat"]), Fixtures.num(d["reach"])))
	return out

static func _ints(v: Variant) -> Array[int]:
	var out: Array[int] = []
	for x: Variant in (v as Array):
		out.push_back(int(x))
	return out

static func _same(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)

static func _same_pt(p: SvProjection.Vec2, want: Variant) -> bool:
	if want == null or p == null:
		return want == null and p == null
	var a: Array = want
	return _same(p.x, Fixtures.num(a[0])) and _same(p.y, Fixtures.num(a[1]))

## A waypoint as the dump writes it: [x, y, along, src, back, gate, hurry]; "" when it is the same, else what differs.
static func _wp_diff(w: Follow.FollowWaypoint, want: Array) -> String:
	var out: PackedStringArray = []
	if not (_same(w.at.x, Fixtures.num(want[0])) and _same(w.at.y, Fixtures.num(want[1]))):
		out.append("at (%s, %s) vs (%s, %s)" % [w.at.x, w.at.y, Fixtures.num(want[0]), Fixtures.num(want[1])])
	if not _same(w.along, Fixtures.num(want[2])):
		out.append("along %s vs %s" % [w.along, Fixtures.num(want[2])])
	var src: Variant = null if want[3] == null else int(want[3])
	if typeof(w.src) != typeof(src) or w.src != src:
		out.append("src %s vs %s" % [w.src, src])
	if not _same_pt(w.back, want[4]):
		out.append("back differs")
	var g: Variant = want[5]
	if (w.gate == null) != (g == null):
		out.append("gate %s vs %s" % [w.gate != null, g != null])
	elif w.gate != null:
		var gd: Dictionary = g
		var stretch: Array = gd["stretch"]
		var ok: bool = w.gate.stretch.size() == stretch.size()
		if ok:
			for k: int in stretch.size():
				ok = ok and _same_pt(w.gate.stretch[k], stretch[k])
		if not ok:
			out.append("gate stretch differs")
		if w.gate.watchers != _ints(gd["watchers"]):
			out.append("gate watchers %s vs %s" % [w.gate.watchers, gd["watchers"]])
	if w.hurry != (int(want[6]) == 1):
		out.append("hurry %s" % w.hurry)
	return ", ".join(out)

func _check_plan(got: Array[Follow.FollowWaypoint], want: Array, msg: String) -> void:
	check_eq(got.size(), want.size(), msg + ": waypoints")
	var bad: int = 0
	for k: int in mini(got.size(), want.size()):
		var diff: String = _wp_diff(got[k], want[k])
		if diff != "":
			bad += 1
			if bad <= 5:
				check(false, "%s: waypoint %d: %s" % [msg, k, diff])
	check_eq(bad, 0, msg + ": waypoints that differ")

## A `fits` recorded call by call, replayed: each call must be the TS's next one (the point's bits and who); the answer
## is the recorded one, or for 3.4 computed from the recorded circleBlocked and hidesSpot and the overlap with the
## posts computed here (and checked against the TS's).
class Replay extends RefCounted:
	var calls: Array
	var next: int = 0
	var errors: PackedStringArray = []
	## 3.4: the posts ([at, box]) and the boxes of the leader and the dog; empty: answers as recorded.
	var posts: Array = []
	var leader_box: Depth.Rect = null
	var dog_box: Depth.Rect = null

	func _init(p_calls: Array) -> void:
		calls = p_calls

	func fits(p: SvProjection.Vec2, who: String) -> bool:
		if next >= calls.size():
			errors.append("call %d (%s, %s, %s): the TS made only %d" % [next, p.x, p.y, who, calls.size()])
			next += 1
			return true
		var c: Array = calls[next]
		if not (_same_d(p.x, Fixtures.num(c[0])) and _same_d(p.y, Fixtures.num(c[1])) and who == str(c[2])):
			errors.append("call %d: (%s, %s, %s), the TS asked (%s, %s, %s)" % [next, p.x, p.y, who,
				Fixtures.num(c[0]), Fixtures.num(c[1]), c[2]])
		next += 1
		if posts.is_empty():
			return int(c[3]) == 1
		var box: Depth.Rect = leader_box if who == "leader" else dog_box
		var covered: bool = false
		for post: Array in posts:
			if Follow.screen_overlap(p, box, post[0], post[1], Config.STORY.SPOT_HIDDEN):
				covered = true
				break
		if covered != (int(c[5]) == 1):
			errors.append("call %d: covered %s, the TS %s" % [next - 1, covered, c[5]])
		return int(c[3]) == 0 and int(c[4]) == 0 and not covered

	static func _same_d(a: float, b: float) -> bool:
		return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)

func _check_replay(rep: Replay, msg: String) -> void:
	check_eq(rep.next, rep.calls.size(), msg + ": fits calls")
	for k: int in mini(rep.errors.size(), 5):
		check(false, "%s: %s" % [msg, rep.errors[k]])
	check_eq(rep.errors.size(), 0, msg + ": fits calls that differ")

func test_fixture_plan_3_4_on_the_real_stage() -> void:
	var f: Dictionary = Fixtures.load("follow/plan_3_4")
	var points: Array[SvProjection.Vec2] = _fpts(f["points"])
	# The path as the TS test writes it: the seller's start, '9', SEL, '8'.
	var path: Array[SvProjection.Vec2] = _path()
	check_eq(points.size(), path.size(), "points")
	for k: int in mini(points.size(), path.size()):
		_check_pt(points[k], path[k].x, path[k].y, "point %d" % k)
	var watchers: Array[Follow.Watcher] = _fwatchers(f["watchers"])
	var rep: Replay = Replay.new(f["calls"])
	rep.leader_box = _fbox(f["leaderBox"])
	rep.dog_box = _fbox(f["dogBox"])
	for post: Variant in (f["posts"] as Array):
		var pd: Dictionary = post
		rep.posts.push_back([_fpt(pd["at"]), _fbox(pd["box"])])
	# The boxes as the game has them: the dog's CAST_BOX, the seller's and the guard's figures.
	check_eq([rep.dog_box.x, rep.dog_box.y, rep.dog_box.w, rep.dog_box.h],
		[Actor.CAST_BOX.x, Actor.CAST_BOX.y, Actor.CAST_BOX.w, Actor.CAST_BOX.h], "the dog's box")
	# An actor's cullBox is his body's box (entities/actor.ts): the seller a venetian, the guard a knight.
	var seller: Depth.Rect = NativeCast.HUMAN_CAST["venetian"].body.box
	check_eq([rep.leader_box.x, rep.leader_box.y, rep.leader_box.w, rep.leader_box.h],
		[seller.x, seller.y, seller.w, seller.h], "the seller's box")
	var man: Depth.Rect = NativeCast.HUMAN_CAST["knight"].body.box
	check_eq(rep.posts.size(), 2, "the guard's posts: either end of his beat")
	for post: Array in rep.posts:
		var b: Depth.Rect = post[1]
		check_eq([b.x, b.y, b.w, b.h], [man.x, man.y, man.w, man.h], "the guard's box")
	# The watcher: the TS test's GUARD (his beat GUARD_A - GUARD_B, sight 3 plus the margin).
	var guard: Follow.Watcher = _guard()
	check_eq(watchers.size(), 1, "one watcher")
	if watchers.size() == 1:
		check_bits(watchers[0].reach, guard.reach, "the guard's reach")
		check_eq(watchers[0].beat.size(), 2, "the guard's beat")
		for k: int in mini(watchers[0].beat.size(), 2):
			_check_pt(watchers[0].beat[k], guard.beat[k].x, guard.beat[k].y, "the guard's beat %d" % k)
	var plan: Array[Follow.FollowWaypoint] = Follow.plan_follow(points, Follow.FollowPlanOptions.new(
		LEAD.CHECKPOINT_EVERY, LEAD.BEHIND, LEAD.STEP, watchers, true, rep.fits))
	_check_replay(rep, "3.4")
	_check_plan(plan, f["plan"], "3.4")
	check_eq(_gates(plan).size(), 1, "3.4: one gate")

func test_fixture_plans_of_the_other_follows() -> void:
	var cases: Array = Fixtures.load("follow/plans")
	check_eq(cases.size(), 7, "follows")
	for c: Variant in cases:
		var cd: Dictionary = c
		var points: Array[SvProjection.Vec2] = _fpts(cd["points"])
		var plan: Array[Follow.FollowWaypoint] = Follow.plan_follow(points, Follow.FollowPlanOptions.new(0, 0, 1,
			[] as Array[Follow.Watcher], false))
		_check_plan(plan, cd["plan"], "%s (%s)" % [cd["sub"], cd["stage"]])

func test_fixture_sampled_plans() -> void:
	var cases: Array = Fixtures.load("follow/planned")
	check_eq(cases.size(), 70, "cases")
	var gates: int = 0
	for k: int in cases.size():
		var cd: Dictionary = cases[k]
		var rep: Replay = null if cd["calls"] == null else Replay.new(cd["calls"])
		var o: Follow.FollowPlanOptions = Follow.FollowPlanOptions.new(Fixtures.num(cd["every"]), Fixtures.num(cd["behind"]),
			Fixtures.num(cd["step"]), _fwatchers(cd["watchers"]), bool(cd["gates"]), Callable() if rep == null else rep.fits)
		var plan: Array[Follow.FollowWaypoint] = Follow.plan_follow(_fpts(cd["path"]), o)
		if rep != null:
			_check_replay(rep, "case %d" % k)
		_check_plan(plan, cd["plan"], "case %d" % k)
		gates += _gates(plan).size()
	check(gates >= 10, "gates: %d" % gates)

func test_fixture_geometry() -> void:
	var f: Dictionary = Fixtures.load("follow/geometry")
	var bad: int = 0
	var rows: int = 0
	for e: Dictionary in (f["dist"] as Array):
		var beat: Array[SvProjection.Vec2] = _fpts(e["beat"])
		for row: Array in (e["rows"] as Array):
			rows += 1
			var got: float = Follow.dist_to_beat(_fpt(row[0]), beat)
			if not _same(got, Fixtures.num(row[1])):
				bad += 1
				if bad <= 5:
					check(false, "distToBeat %s to %s: %s vs %s" % [var_to_str(row[0]), var_to_str(e["beat"]), got,
						Fixtures.num(row[1])])
	for row: Array in (f["over"] as Array):
		rows += 1
		var got: Array[int] = Follow.overlooked_by(_fpt(row[0]), _fwatchers(row[1]))
		if got != _ints(row[2]):
			bad += 1
			if bad <= 10:
				check(false, "overlookedBy %s: %s vs %s" % [var_to_str(row[0]), got, row[2]])
	for e: Dictionary in (f["along"] as Array):
		var path: Array[SvProjection.Vec2] = _fpts(e["path"])
		var want: Array = e["lengths"]
		var got_lengths: Array[float] = Follow.path_lengths(path)
		var ok: bool = got_lengths.size() == want.size()
		for k: int in mini(got_lengths.size(), want.size()):
			ok = ok and _same(got_lengths[k], Fixtures.num(want[k]))
		if not ok:
			bad += 1
			check(false, "pathLengths %s: %s vs %s" % [var_to_str(e["path"]), got_lengths, want])
		# pointAlong takes the TS's lengths (tested apart from pathLengths).
		var lengths: Array[float] = []
		for x: Variant in want:
			lengths.push_back(Fixtures.num(x))
		for row: Array in (e["rows"] as Array):
			rows += 1
			var got: SvProjection.Vec2 = Follow.point_along(path, lengths, Fixtures.num(row[0]))
			if not _same_pt(got, row[1]):
				bad += 1
				if bad <= 15:
					check(false, "pointAlong %s s %s: (%s, %s) vs %s" % [var_to_str(e["path"]), Fixtures.num(row[0]),
						got.x, got.y, var_to_str(row[1])])
	var boxes: Array[Depth.Rect] = []
	for b: Variant in (f["boxes"] as Array):
		boxes.push_back(_fbox(b))
	var met: int = 0
	var shares: int = 0
	for e: Dictionary in (f["overlap"] as Array):
		var p: SvProjection.Vec2 = _fpt(e["p"])
		var q: SvProjection.Vec2 = _fpt(e["q"])
		var box: Depth.Rect = boxes[int(e["box"])]
		var other: Depth.Rect = boxes[int(e["other"])]
		for row: Array in (e["rows"] as Array):
			rows += 1
			shares += 1
			var got: bool = Follow.screen_overlap(p, box, q, other, Fixtures.num(row[0]))
			if got:
				met += 1
			if got != bool(row[1]):
				bad += 1
				if bad <= 20:
					check(false, "screenOverlap %s share %s: %s" % [var_to_str(e), Fixtures.num(row[0]), got])
	check_eq(bad, 0, "rows that differ")
	check(rows > 2000, "rows: %d" % rows)
	check(met > 100 and met < shares - 100, "overlaps both ways: %d of %d" % [met, shares])

static func _fturn(v: Variant) -> Follow.Turn:
	var a: Array = v
	return Follow.Turn.new(bool(a[0]), Fixtures.num(a[1]))

static func _fturns(v: Variant) -> Array[Follow.Turn]:
	var out: Array[Follow.Turn] = []
	for t: Variant in (v as Array):
		out.push_back(_fturn(t))
	return out

func test_fixture_the_gate() -> void:
	var f: Dictionary = Fixtures.load("follow/gate")
	var bad: int = 0
	for e: Dictionary in (f["back"] as Array):
		var stretch: Array[SvProjection.Vec2] = _fpts(e["stretch"])
		for row: Array in (e["rows"] as Array):
			var got: bool = Follow.back_turned(_fpt(row[0]), _fpt(row[1]), stretch, Fixtures.num(row[2]))
			if got != bool(row[3]):
				bad += 1
				if bad <= 5:
					check(false, "backTurned %s over %s: %s" % [var_to_str(row), var_to_str(e["stretch"]), got])
	for row: Array in (f["turn"] as Array):
		var prev: Follow.Turn = null if row[0] == null else _fturn(row[0])
		var got: Follow.Turn = Follow.next_turn(prev, bool(row[1]), Fixtures.num(row[2]))
		var want: Follow.Turn = _fturn(row[3])
		if got.away != want.away or not _same(got.away_for, want.away_for):
			bad += 1
			if bad <= 10:
				check(false, "nextTurn %s: [%s, %s]" % [var_to_str(row), got.away, got.away_for])
	for e: Dictionary in (f["open"] as Array):
		var turns: Array[Follow.Turn] = _fturns(e["turns"])
		for row: Array in (e["rows"] as Array):
			var got: bool = Follow.gate_open(turns, Fixtures.num(row[0]), Fixtures.num(row[1]), Fixtures.num(row[2]))
			if got != bool(row[3]):
				bad += 1
				if bad <= 15:
					check(false, "gateOpen %s %s: %s" % [var_to_str(e["turns"]), var_to_str(row), got])
	for e: Dictionary in (f["at"] as Array):
		var turns: Array[Follow.Turn] = _fturns(e["turns"])
		for row: Array in (e["rows"] as Array):
			var got: Follow.AtGate = Follow.at_gate(Fixtures.num(row[0]), turns, bool(row[1]), Fixtures.num(row[2]),
				Fixtures.num(row[3]), Fixtures.num(row[4]))
			var want: Array = row[5]
			if got.go != bool(want[0]) or not _same(got.waited, Fixtures.num(want[1])):
				bad += 1
				if bad <= 20:
					check(false, "atGate %s %s: [%s, %s]" % [var_to_str(e["turns"]), var_to_str(row), got.go, got.waited])
	for e: Dictionary in (f["last"] as Array):
		var wps: Array[Follow.FollowWaypoint] = []
		var backs: Array = e["backs"]
		for k: int in backs.size():
			var cp: bool = int(backs[k]) == 1
			wps.push_back(Follow.FollowWaypoint.new(_v(k, 0), k, null if cp else k, _v(k - 1, 0) if cp else null, null, false))
		var results: Array = e["results"]
		check_eq(results.size(), backs.size() + 3, "lastCheckpoint results")
		for r: int in results.size():
			var reached: int = r - 1
			var got: int = Follow.last_checkpoint(wps, reached)
			if got != int(results[r]):
				bad += 1
				if bad <= 25:
					check(false, "lastCheckpoint %s reached %d: %d vs %s" % [var_to_str(backs), reached, got, results[r]])
	check_eq(bad, 0, "rows that differ")
