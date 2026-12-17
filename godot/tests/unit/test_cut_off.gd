## Port of tests/cutOff.test.ts
extends TestCase
## CutOff (godot/src/systems/combat/cut_off.gd) with CombatRules: every it() of tests/cutOff.test.ts ("the cut-off
## lane", "the cut-off (stepRush)") as a test_* method, then the fixtures of scripts/godot/dump/combat.dump.ts, compared
## exactly (only + - * /, floor, abs, max/min and Math.hypot, which JsMath.hypot ports exactly, make them):
## - `combat/lanes_field`, `lanes_neighborhood`, `lanes_farms`, `lanes_venice`: over the TS test's FIELD and the
##   stages `neighborhood`, `farms` (water) and `venice` (walkable on its top row): clearAt (points touching walls and
##   props exactly, by the map's edges, and just off its walkable top row with no radius, too), clearWay, laneThrough,
##   cutOffLane (standing still, too slow to count, coming head on, walking past), and about each lane found laneDir,
##   laneSide, inLane (in the run-up, the run and ready, with and without a margin), rushDue and distToSegment; FIELD's adds rows at the boundaries (an aim exactly
##   1e-3 away, just short of a whole number of LANE_STEPs, a clear stretch exactly d + CONTACT, a way passing exactly
##   HEAD_ON from Jack, Zampanò on Jack's spot, a lead's aim exactly CONTACT away, clearWay from a start not clear),
##   `inLaneEdges` (inLane and rushDue exactly BODY behind the runner, exactly CONTACT + margin across, on a lane
##   shorter than 1e-9 and one exactly 1e-9 long, in the four phases), `segEdges` (distToSegment on segments whose l2 is
##   under, exactly at and over 1e-9) and `openEdges` (clearAt round a small map with no border; clearWay and
##   laneThrough rows whose step point lands an ulp or two from the edge of its void, where the order of the
##   arithmetic shows, and clearWay rows exactly 1 long ending on that edge, where its `s < d` shows);
## - `combat/rush`: a fresh newRush() (its fields, rushDue on its lane of no length), then traces of a cutting foe
##   stepped as story/walk/combat.ts steps one (stepFoe while ready, stepRush), with barks, blows, staggers and contacts
##   (rushContact, a block) between the steps: every event and the rush's and the foe's state after each step, and how
##   often the lane was asked for. The first is scripted to meet every boundary exactly (a run-up at MIN and at MAX,
##   each phase's time ending exactly, a contact at CONTACT and BODY behind and none in the run-up or winded, a stall at
##   STALL_GRACE exactly, a run moving exactly the stall's threshold, a lane shorter than 1e-9).
## Not in the TS either: the lanes laneThrough and cutOffLane return are new objects (the TS's fresh literals), never
## the caller's point.

const C := Config.COMBAT.CUT_OFF
const DT: float = 1.0 / 60.0
## toBeCloseTo(x, 9): |got - x| < 10^-9 / 2.
const CLOSE_9: float = 5e-10
## toBeCloseTo(x, 5): |got - x| < 10^-5 / 2.
const CLOSE_5: float = 5e-6

## An open field 20 × 9 with a wall in the middle of its lower half.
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

var _field: GameMap = null
## The TS test's LANE.
var _lane: CutOff.Lane = CutOff.Lane.new(_v(2, 3), _v(9, 3))

static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)

func _the_field() -> GameMap:
	if _field == null:
		_field = GameMap.new(Level.parse_ascii_map(FIELD_ROWS))
	return _field

## A foe who cuts across, as story/walk/combat.ts arms one: [foe, rush].
static func _rusher() -> Array:
	var f: CombatRules.Foe = CombatRules.new_foe(2)
	var r: CutOff.Rush = CutOff.new_rush()
	f.rush = r
	return [f, r]

## The TS test's `() => LANE`.
func _the_lane() -> CutOff.Lane:
	return _lane

## The TS test's `input(over)`: dt DT, dist 3, engaged, lane LANE, moved SPEED * DT, not arrived; `over` replaces
## any of them (its keys the TS's: dt, dist, engaged, lane, moved, arrived).
func _rush_input(over: Dictionary = {}) -> CutOff.RushInput:
	var s: CutOff.RushInput = CutOff.RushInput.new()
	s.dt = over.get("dt", DT)
	s.dist = over.get("dist", 3.0)
	s.engaged = over.get("engaged", true)
	s.lane = over.get("lane", _the_lane)
	s.moved = over.get("moved", C.SPEED * DT)
	s.arrived = over.get("arrived", false)
	return s

## Steps the rush for `seconds`; the events in order (no 'none').
func _run(r: CutOff.Rush, f: CombatRules.Foe, seconds: float, over: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	var t: float = 0.0
	while t < seconds - 1e-9:
		var ev: String = CutOff.step_rush(r, f, _rush_input(over))
		if ev != "none":
			out.append(ev)
		t += DT
	return out

# --- the cut-off lane ------------------------------------------------------------------------------------------------

func test_runs_from_his_feet_through_where_they_would_meet_and_on_past_it() -> void:
	# Zampanò at (8, 3) walking south at 2 tiles/s: aimed where he will be when the run gets
	# there (the run-up, then the run to a first guess at the run-up's end).
	var from: SvProjection.Vec2 = _v(4.5, 2.5)
	var lane: CutOff.Lane = CutOff.cut_off_lane(_the_field(), from, _v(8, 3), _v(0, 2))
	check(lane != null, "a lane")
	if lane == null:
		return
	var first: SvProjection.Vec2 = _v(8, 3 + 2 * C.WINDUP)
	var t: float = C.WINDUP + JsMath.hypot(first.x - from.x, first.y - from.y) / C.SPEED
	var aim: SvProjection.Vec2 = _v(8, 3 + 2 * t)
	check(t > C.WINDUP, "t %s > WINDUP" % t)
	check(CutOff.dist_to_segment(aim, lane.from, lane.to) < 1e-6, "through the aim")
	# On past the aim: by OVERSHOOT, unless the ground stops sooner.
	var past: float = JsMath.hypot(lane.to.x - aim.x, lane.to.y - aim.y)
	check(past >= C.CONTACT, "past %s >= CONTACT" % past)
	check(past <= C.OVERSHOOT + 1e-6, "past %s <= OVERSHOOT" % past)
	check_bits(lane.from.x, 4.5)
	check_bits(lane.from.y, 2.5)

func test_leads_him_by_lead_tiles_at_most_and_aims_straight_at_him_when_he_stands_still() -> void:
	var fast: CutOff.Lane = CutOff.cut_off_lane(_the_field(), _v(3.5, 2.5), _v(6, 2.5), _v(20, 0))
	var aim: SvProjection.Vec2 = _v(6 + C.LEAD, 2.5)
	check(fast != null and CutOff.dist_to_segment(aim, fast.from, fast.to) < 1e-6, "led by LEAD")
	var still: CutOff.Lane = CutOff.cut_off_lane(_the_field(), _v(3.5, 2.5), _v(6, 4.5), _v(0, 0))
	check(still != null and CutOff.dist_to_segment(_v(6, 4.5), still.from, still.to) < 1e-6, "straight at him")

func test_stops_short_of_a_wall_and_there_is_no_lane_through_one() -> void:
	# East along row 6: the wall at x 11 cuts the overshoot short.
	var short: CutOff.Lane = CutOff.lane_through(_the_field(), _v(6.5, 6.5), _v(9.5, 6.5))
	check(short != null, "a short lane")
	if short != null:
		check(short.to.x < 11 - C.BODY + 1e-6, "short of the wall: %s" % short.to.x)
		check(short.to.x >= 9.5 + C.CONTACT, "CONTACT past him: %s" % short.to.x)
	# Zampanò behind the wall: no lane.
	check(CutOff.lane_through(_the_field(), _v(8.5, 6.5), _v(14.5, 6.5)) == null, "behind the wall")
	# Too close to the wall to get CONTACT past him: no lane either.
	check(CutOff.lane_through(_the_field(), _v(6.5, 6.5), _v(10.4, 6.5)) == null, "too close to the wall")

func test_charges_straight_at_him_when_he_comes_for_jack_and_never_cuts_behind_his_own_back() -> void:
	# Head on: Zampanò 3 tiles east walking west, at Jack. A lead would put the aim past Jack
	# (the lane pointing away from him): the lane runs straight at him instead.
	var from: SvProjection.Vec2 = _v(3.5, 2.5)
	for speed: float in [4.4, 7.5]:
		var head: CutOff.Lane = CutOff.cut_off_lane(_the_field(), from, _v(6.5, 2.5), _v(-speed, 0))
		check(head != null, "head on at %s" % speed)
		if head == null:
			continue
		check(CutOff.lane_dir(head).x > 0.99, "east")
		check(CutOff.dist_to_segment(_v(6.5, 2.5), head.from, head.to) < 1e-6, "straight at him")
	# Slightly off (his way passes within HEAD_ON of Jack): still a charge.
	var near: CutOff.Lane = CutOff.cut_off_lane(_the_field(), from, _v(6.5, 3.5), _v(-4.4, 0))
	check(near != null and CutOff.dist_to_segment(_v(6.5, 3.5), near.from, near.to) < 1e-6, "still a charge")
	# Farther off, closing: led, but never past the line across Jack's feet.
	var p: SvProjection.Vec2 = _v(6.5, 4.5)
	var wide: CutOff.Lane = CutOff.cut_off_lane(_the_field(), from, p, _v(-4.4, 0))
	check(wide != null, "a wide lane")
	if wide == null:
		return
	check(CutOff.dist_to_segment(p, wide.from, wide.to) > C.CONTACT, "led")
	var u: CutOff.LaneDir = CutOff.lane_dir(wide)
	check(u.x * (p.x - from.x) + u.y * (p.y - from.y) >= -1e-9, "not behind Jack's back")
	check(u.y > 0, "south")

func test_knows_a_straight_way_a_body_can_walk_and_one_a_wall_cuts() -> void:
	check_eq(CutOff.clear_way(_the_field(), _v(6.5, 6.5), _v(9.5, 6.5)), true, "clear")
	# Through the wall at column 11, though both ends are clear.
	check_eq(CutOff.clear_way(_the_field(), _v(9.5, 6.5), _v(13.5, 6.5)), false, "through the wall")
	# Round it, above its top (row 4 is open).
	check_eq(CutOff.clear_way(_the_field(), _v(9.5, 3.5), _v(13.5, 3.5)), true, "round it")
	# Into a wall.
	check_eq(CutOff.clear_way(_the_field(), _v(9.5, 6.5), _v(11.5, 6.5)), false, "into a wall")

func test_falls_back_on_a_straight_lane_when_the_lead_runs_into_a_wall() -> void:
	# He heads east into the wall: the lead point is behind it, the straight lane is clear.
	var lane: CutOff.Lane = CutOff.cut_off_lane(_the_field(), _v(7.5, 3.5), _v(10, 6.5), _v(4, 0))
	check(lane != null, "a lane")
	if lane != null:
		check(CutOff.dist_to_segment(_v(10, 6.5), lane.from, lane.to) < 1e-6, "straight")

func test_knows_which_side_of_it_he_stands_on_and_who_is_in_it() -> void:
	var below: SvProjection.Vec2 = CutOff.lane_side(_lane, 5, 4)
	check(absf(below.x) < CLOSE_9, "below x %s" % below.x)
	check_bits(below.y, 1.0)
	var above: SvProjection.Vec2 = CutOff.lane_side(_lane, 5, 2)
	check(absf(above.x) < CLOSE_9, "above x %s" % above.x)
	check_bits(above.y, -1.0)
	var u: CutOff.LaneDir = CutOff.lane_dir(_lane)
	check_bits(u.x, 1.0)
	check_bits(u.y, 0.0)
	check_bits(u.length, 7.0)
	var r: CutOff.Rush = CutOff.new_rush()
	var at: SvProjection.Vec2 = _lane.from
	check_eq(CutOff.in_lane(r, 5, 3, at), false, "ready: no lane")
	r.phase = "windup"
	r.lane = _lane
	check_eq(CutOff.in_lane(r, 5, 3 + C.CONTACT - 0.01, at), true, "within CONTACT")
	check_eq(CutOff.in_lane(r, 5, 3 + C.CONTACT + 0.1, at), false, "out of CONTACT")
	check_eq(CutOff.in_lane(r, 5, 3 + C.CONTACT + 0.1, at, 0.2), true, "within the margin")
	# Behind his back is not in the lane (more than BODY behind him).
	check_eq(CutOff.in_lane(r, 0.5, 3, at), false, "behind his back")
	check_eq(CutOff.in_lane(r, at.x - C.BODY + 0.05, 3, at), true, "just behind him")
	# In the run: what he has run is no longer the lane.
	r.phase = "run"
	check_eq(CutOff.in_lane(r, 4, 3, _v(6, 3)), false, "run already")
	check_eq(CutOff.in_lane(r, 7, 3, _v(6, 3)), true, "ahead of him")

func test_knows_when_a_run_up_or_a_run_will_reach_a_point_in_its_lane() -> void:
	var r: CutOff.Rush = CutOff.new_rush()
	r.phase = "windup"
	r.lane = _lane
	r.t = 0.5
	var due: float = CutOff.rush_due(r, 5, 3, _lane.from)
	check(absf(due - (0.5 + (3 - C.CONTACT) / C.SPEED)) < CLOSE_9, "run-up %s" % due)
	r.phase = "run"
	due = CutOff.rush_due(r, 5, 3, _v(4, 3))
	check(absf(due - (1 - C.CONTACT) / C.SPEED) < CLOSE_9, "run %s" % due)
	# Within CONTACT: now.
	check_bits(CutOff.rush_due(r, 4.3, 3, _v(4, 3)), 0.0)

# --- the cut-off (stepRush) ------------------------------------------------------------------------------------------

func test_waits_first_seconds_then_a_run_up_only_between_min_and_max_tiles_from_him() -> void:
	var fr: Array = _rusher()
	var f: CombatRules.Foe = fr[0]
	var r: CutOff.Rush = fr[1]
	check_eq(_run(r, f, C.FIRST - 0.05), [] as Array[String], "FIRST")
	check_eq(_run(r, f, 0.5, {"dist": C.MIN - 0.1}), [] as Array[String], "under MIN")
	check_eq(_run(r, f, 0.5, {"dist": C.MAX + 0.1}), [] as Array[String], "over MAX")
	check_eq(_run(r, f, 0.5, {"engaged": false}), [] as Array[String], "not engaged")
	check_eq(CutOff.step_rush(r, f, _rush_input({"dist": (C.MIN + C.MAX) / 2})), "windup")
	check_eq(r.phase, "windup")
	check(r.lane == _lane, "the lane asked for")

func test_never_starts_over_a_swing_or_a_stagger_and_looks_again_after_retry_with_no_lane() -> void:
	var fr: Array = _rusher()
	var f: CombatRules.Foe = fr[0]
	var r: CutOff.Rush = fr[1]
	r.t = 0
	f.windup = Config.COMBAT.FOE.WINDUP
	check_eq(CutOff.step_rush(r, f, _rush_input()), "none", "over a swing")
	f.windup = 0
	f.stun = 0.2
	check_eq(CutOff.step_rush(r, f, _rush_input()), "none", "over a stagger")
	f.stun = 0
	var asked: Dictionary = {"n": 0}
	var none: Callable = func() -> CutOff.Lane:
		asked["n"] = int(asked["n"]) + 1
		return null
	check_eq(CutOff.step_rush(r, f, _rush_input({"lane": none})), "none", "no lane")
	check_bits(r.t, C.RETRY)
	check_eq(_run(r, f, C.RETRY - 0.05, {"lane": none}), [] as Array[String], "not asked again before RETRY")
	check_eq(asked["n"], 1)

func test_run_up_run_miss_winded_for_winded_seconds_open_then_ready_again() -> void:
	var fr: Array = _rusher()
	var f: CombatRules.Foe = fr[0]
	var r: CutOff.Rush = fr[1]
	r.t = 0
	check_eq(CutOff.step_rush(r, f, _rush_input()), "windup")
	check_eq(_run(r, f, C.WINDUP + DT), ["run"] as Array[String])
	check(r.t > 0, "the run's time")
	check_eq(CombatRules.is_open(f), false, "running: not open")
	# Off the end of the lane without reaching him.
	check_eq(CutOff.step_rush(r, f, _rush_input({"arrived": true})), "missed")
	check_eq(r.phase, "winded")
	check_eq(CombatRules.is_open(f), true, "winded: open")
	# Winded WINDED seconds, to a step.
	var steps: int = 0
	# (Not in the TS: a cap, so that a broken port fails here instead of looping for ever.)
	while CutOff.step_rush(r, f, _rush_input()) != "recovered" and steps < 100000:
		steps += 1
	check(absf(steps * DT - C.WINDED) <= DT + 1e-9, "winded %d steps" % steps)
	check_eq(r.phase, "ready")
	check_bits(r.t, C.COOLDOWN)
	check_eq(CombatRules.is_open(f), false, "ready: not open")

func test_reaches_him_once_per_run_and_then_is_not_winded() -> void:
	var fr: Array = _rusher()
	var f: CombatRules.Foe = fr[0]
	var r: CutOff.Rush = fr[1]
	r.t = 0
	CutOff.step_rush(r, f, _rush_input())
	_run(r, f, C.WINDUP + DT)
	check_eq(CutOff.rush_contact(r, C.CONTACT + 0.1, 0.5), false, "out of CONTACT")
	# Behind his back (out of the drawn lane): no contact.
	check_eq(CutOff.rush_contact(r, C.CONTACT - 0.1, -C.BODY - 0.05), false, "behind his back")
	check_eq(CutOff.rush_contact(r, C.CONTACT - 0.1, -C.BODY + 0.05), true, "reached")
	check_eq(CutOff.rush_contact(r, 0, 0), false, "once per run")
	check_eq(CutOff.step_rush(r, f, _rush_input({"arrived": true})), "done")
	check_eq(r.phase, "ready")
	# Not in a run: no contact.
	check_eq(CutOff.rush_contact(r, 0, 0), false, "not in a run")

func test_a_bark_or_a_blow_in_the_run_up_or_the_shield_in_the_run_breaks_it_off() -> void:
	var fr: Array = _rusher()
	var f: CombatRules.Foe = fr[0]
	var r: CutOff.Rush = fr[1]
	r.t = 0
	CutOff.step_rush(r, f, _rush_input())
	CombatRules.damage_foe(f, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false)
	check_eq(CutOff.step_rush(r, f, _rush_input()), "cancel", "a bark in the run-up")
	check_eq(r.phase, "ready")
	# The run on the shield.
	var gs: Array = _rusher()
	var g: CombatRules.Foe = gs[0]
	var s: CutOff.Rush = gs[1]
	s.t = 0
	CutOff.step_rush(s, g, _rush_input())
	_run(s, g, C.WINDUP + DT)
	check_eq(s.phase, "run")
	check_eq(CutOff.rush_contact(s, 0.1, 0.1), true, "reached")
	CombatRules.stagger_foe(g, C.BLOCK_STUN)
	check_eq(CutOff.step_rush(s, g, _rush_input()), "cancel", "the shield in the run")
	check_eq(CombatRules.is_open(g), true, "open")

func test_gives_up_a_run_that_makes_no_way_a_wall_and_one_that_runs_out_of_time() -> void:
	var fr: Array = _rusher()
	var f: CombatRules.Foe = fr[0]
	var r: CutOff.Rush = fr[1]
	r.t = 0
	CutOff.step_rush(r, f, _rush_input())
	_run(r, f, C.WINDUP + DT)
	# The first steps are free (he has only just set off)...
	check_eq(CutOff.step_rush(r, f, _rush_input({"moved": 0.0})), "none", "just set off")
	check_eq(_run(r, f, 0.1, {"moved": 0.0}), ["missed"] as Array[String], "stalled")
	# ...and a run that goes on and on ends with its time (length / SPEED + RUN_SLACK).
	var gs: Array = _rusher()
	var g: CombatRules.Foe = gs[0]
	var s: CutOff.Rush = gs[1]
	s.t = 0
	CutOff.step_rush(s, g, _rush_input())
	_run(s, g, C.WINDUP + DT)
	var left: float = CutOff.lane_dir(_lane).length / C.SPEED + C.RUN_SLACK
	check_eq(_run(s, g, left - 3 * DT), [] as Array[String], "still running")
	check_eq(_run(s, g, 5 * DT), ["missed"] as Array[String], "out of time")

func test_keeps_the_swing_timers_going_while_it_runs_and_leaves_a_plain_foe_as_it_was() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe(2)
	f.cooldown = 1
	var r: CutOff.Rush = CutOff.new_rush()
	r.t = 0
	CutOff.step_rush(r, f, _rush_input())
	_run(r, f, 0.5)
	check(absf(f.cooldown - 0.5) < CLOSE_5, "cooldown %s" % f.cooldown)
	# A routed foe does nothing.
	f.routed = true
	check_eq(CutOff.step_rush(r, f, _rush_input()), "none", "routed")
	# A foe with no rush: the swing rules and the opening as before.
	var plain: CombatRules.Foe = CombatRules.new_foe(2)
	check(plain.rush == null, "no rush")
	check_eq(CombatRules.step_foe(plain, DT, Config.COMBAT.FOE.ATTACK_RANGE), "none")
	check_eq(CombatRules.is_open(plain), false, "not open")

# --- Not in the TS test: the fixtures --------------------------------------------------------------------------------

static func _f(v: Variant) -> float:
	return Fixtures.num(v)

## Exact equality of a double and a fixture's (by the bits: -0 is not 0; any NaN equals any NaN).
static func _eq(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)

## A lane (or null) against the fixture's [from x, from y, to x, to y] (or null).
static func _lane_eq(l: CutOff.Lane, want: Variant) -> bool:
	if want == null or l == null:
		return want == null and l == null
	var w: Array = want
	return _eq(l.from.x, _f(w[0])) and _eq(l.from.y, _f(w[1])) and _eq(l.to.x, _f(w[2])) and _eq(l.to.y, _f(w[3]))

static func _lane_text(l: CutOff.Lane) -> String:
	return "null" if l == null else "(%s, %s)-(%s, %s)" % [l.from.x, l.from.y, l.to.x, l.to.y]

## The stage `key` as story/engine/stage.gd parses it.
static func _story_map(key: String) -> GameMap:
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	return GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))

## `about(lane)` of the dump: laneDir, laneSide, inLane, rushDue, distToSegment at the row's point and runner.
static func _about(lane: CutOff.Lane, more: Array) -> Array:
	var u: CutOff.LaneDir = CutOff.lane_dir(lane)
	var q: SvProjection.Vec2 = _v(_f(more[3]), _f(more[4]))
	var side: SvProjection.Vec2 = CutOff.lane_side(lane, q.x, q.y)
	var runner: SvProjection.Vec2 = _v(_f(more[7]), _f(more[8]))
	var r: CutOff.Rush = CutOff.new_rush()
	r.lane = lane
	r.t = _f(more[9])
	r.phase = "windup"
	var w0: bool = CutOff.in_lane(r, q.x, q.y, runner)
	var w1: bool = CutOff.in_lane(r, q.x, q.y, runner, 0.3)
	var w2: bool = CutOff.in_lane(r, q.x, q.y, runner, C.PILOT_MARGIN)
	var due_w: float = CutOff.rush_due(r, q.x, q.y, runner)
	r.phase = "run"
	var r0: bool = CutOff.in_lane(r, q.x, q.y, runner)
	var r1: bool = CutOff.in_lane(r, q.x, q.y, runner, C.GUARD_MARGIN)
	var due_r: float = CutOff.rush_due(r, q.x, q.y, runner)
	r.phase = "ready"
	var ready: bool = CutOff.in_lane(r, q.x, q.y, runner)
	var b: Callable = func(x: bool) -> float: return 1.0 if x else 0.0
	return [u.x, u.y, u.length, q.x, q.y, side.x, side.y, runner.x, runner.y, r.t, b.call(w0), b.call(w1), b.call(w2),
		b.call(r0), b.call(r1), b.call(ready), due_w, due_r, CutOff.dist_to_segment(q, runner, lane.to)]

## Checks one map's fixture; [laneThrough lanes found, cutOff lanes found, rows checked].
func _check_lanes(fixture_name: String, map: GameMap) -> Array[int]:
	var data: Dictionary = Fixtures.load(fixture_name)
	check_eq(float(map.width), _f(data["width"]), fixture_name + " width")
	check_eq(float(map.height), _f(data["height"]), fixture_name + " height")
	# A lambda captures by value: the count of rows that differ lives in a Dictionary.
	var st: Dictionary = {"bad": 0}
	var rows: int = 0
	var report: Callable = func(msg: String) -> void:
		st["bad"] = int(st["bad"]) + 1
		if int(st["bad"]) <= 10:
			check(false, "%s: %s" % [fixture_name, msg])
	# clearAt
	for row: Array in data["clearAt"]:
		rows += 1
		var got: bool = CutOff.clear_at(map, _f(row[0]), _f(row[1]), _f(row[2]))
		if got != (_f(row[3]) == 1.0):
			report.call("clear_at(%s, %s, %s) gave %s" % [_f(row[0]), _f(row[1]), _f(row[2]), got])
	# clearWay
	for row: Array in data["clearWay"]:
		rows += 1
		var got: bool = CutOff.clear_way(map, _v(_f(row[0]), _f(row[1])), _v(_f(row[2]), _f(row[3])))
		if got != (_f(row[4]) == 1.0):
			report.call("clear_way(%s, %s, %s, %s) gave %s" % [_f(row[0]), _f(row[1]), _f(row[2]), _f(row[3]), got])
	# laneThrough
	var through: int = 0
	for row: Array in data["laneThrough"]:
		rows += 1
		var from: SvProjection.Vec2 = _v(_f(row[0]), _f(row[1]))
		var lane: CutOff.Lane = CutOff.lane_through(map, from, _v(_f(row[2]), _f(row[3])))
		if lane != null:
			through += 1
			if lane.from == from:
				report.call("lane_through's lane starts at the caller's own point, not a new one")
		if not _lane_eq(lane, row[4]):
			report.call("lane_through(%s, %s, %s, %s) gave %s, expected %s" % [_f(row[0]), _f(row[1]), _f(row[2]),
				_f(row[3]), _lane_text(lane), var_to_str(row[4])])
	# cutOffLane, and about each lane
	var cut: int = 0
	for row: Array in data["cutOff"]:
		rows += 1
		var from: SvProjection.Vec2 = _v(_f(row[0]), _f(row[1]))
		var p: SvProjection.Vec2 = _v(_f(row[2]), _f(row[3]))
		var lane: CutOff.Lane = CutOff.cut_off_lane(map, from, p, _v(_f(row[4]), _f(row[5])))
		if lane != null and (lane.from == from or lane.to == p):
			report.call("cut_off_lane's lane holds the caller's own point, not a new one")
		if not _lane_eq(lane, row[6]):
			report.call("cut_off_lane(%s) gave %s, expected %s" % [var_to_str(row.slice(0, 6)), _lane_text(lane),
				var_to_str(row[6])])
			continue
		if lane == null:
			continue
		cut += 1
		var more: Array = row[7]
		var got: Array = _about(lane, more)
		for k: int in got.size():
			if not _eq(got[k], _f(more[k])):
				report.call("about %s: field %d is %s, expected %s" % [_lane_text(lane), k, got[k], _f(more[k])])
				break
	check_eq(st["bad"], 0, fixture_name + ": rows that differ")
	return [through, cut, rows]

func test_fixture_lanes_over_the_ts_test_field() -> void:
	var n: Array[int] = _check_lanes("combat/lanes_field", _the_field())
	check_eq(n[2], 925, "rows (with the boundaries' 25)")
	check(n[0] > 40 and n[1] > 40, "lanes found: %d through, %d cut-off" % [n[0], n[1]])
	# inLane and rushDue at their boundaries, on lanes of their own.
	var rows: Array = (Fixtures.load("combat/lanes_field") as Dictionary)["inLaneEdges"]
	check_eq(rows.size(), 720, "inLaneEdges rows")
	var bad: int = 0
	var inside: int = 0
	for row: Array in rows:
		var l: Array = row[0]
		var r: CutOff.Rush = CutOff.new_rush()
		r.lane = CutOff.Lane.new(_v(_f(l[0]), _f(l[1])), _v(_f(l[2]), _f(l[3])))
		var runner: SvProjection.Vec2 = _v(_f(row[1]), _f(row[2]))
		var qx: float = _f(row[3])
		var qy: float = _f(row[4])
		r.phase = row[5]
		r.t = _f(row[7])
		var got: bool = CutOff.in_lane(r, qx, qy, runner) if row[6] == null else CutOff.in_lane(r, qx, qy, runner, _f(row[6]))
		var due: float = CutOff.rush_due(r, qx, qy, runner)
		if got:
			inside += 1
		if got != (_f(row[8]) == 1.0) or not _eq(due, _f(row[9])):
			bad += 1
			if bad <= 10:
				check(false, "inLaneEdges %s: in_lane %s, rush_due %s" % [var_to_str(row), got, due])
	check_eq(bad, 0, "inLaneEdges rows that differ")
	check_eq(inside, 266, "in the lane")
	# distToSegment at its `l2 > 1e-9`.
	var segs: Array = (Fixtures.load("combat/lanes_field") as Dictionary)["segEdges"]
	check_eq(segs.size(), 16, "segEdges rows")
	for row: Array in segs:
		var v: Array[float] = []
		for x: Variant in row:
			v.append(_f(x))
		var dist: float = CutOff.dist_to_segment(_v(v[0], v[1]), _v(v[2], v[3]), _v(v[4], v[5]))
		check(_eq(dist, v[6]), "dist_to_segment%s gave %s, expected %s" % [var_to_str(v.slice(0, 6)), dist, v[6]])
	# clearAt round a small map with no border (the floor of a negative fraction is -1: off the map).
	var open: Dictionary = (Fixtures.load("combat/lanes_field") as Dictionary)["openEdges"]
	var open_map: GameMap = GameMap.new(Level.parse_ascii_map(open["rows"]))
	var open_rows: Array = open["clearAt"]
	check_eq(open_rows.size(), 48, "openEdges rows")
	var clear: int = 0
	for row: Array in open_rows:
		var got: bool = CutOff.clear_at(open_map, _f(row[0]), _f(row[1]), _f(row[2]))
		if got:
			clear += 1
		check_eq(got, _f(row[3]) == 1.0, "clear_at(%s, %s, %s) on the open map" % [_f(row[0]), _f(row[1]), _f(row[2])])
	check(clear > 0 and clear < 48, "clear: %d" % clear)
	# clearWay and laneThrough where a step point lands an ulp or two from the edge of the void (the order of the
	# arithmetic shows).
	var ways: Array = open["clearWay"]
	check_eq(ways.size(), 5, "openEdges clearWay rows (3, then 2 exactly 1 long ending on the edge)")
	for row: Array in ways:
		var got: bool = CutOff.clear_way(open_map, _v(_f(row[0]), _f(row[1])), _v(_f(row[2]), _f(row[3])))
		check_eq(got, _f(row[4]) == 1.0, "clear_way(%s, %s, %s, %s) on the open map" % [_f(row[0]), _f(row[1]), _f(row[2]),
			_f(row[3])])
	var throughs: Array = open["laneThrough"]
	check_eq(throughs.size(), 4, "openEdges laneThrough rows")
	for row: Array in throughs:
		var lane: CutOff.Lane = CutOff.lane_through(open_map, _v(_f(row[0]), _f(row[1])), _v(_f(row[2]), _f(row[3])))
		check(_lane_eq(lane, row[4]), "lane_through(%s, %s, %s, %s) on the open map gave %s, expected %s" % [_f(row[0]),
			_f(row[1]), _f(row[2]), _f(row[3]), _lane_text(lane), var_to_str(row[4])])

func test_fixture_lanes_over_the_neighborhood_stage() -> void:
	var n: Array[int] = _check_lanes("combat/lanes_neighborhood", _story_map("neighborhood"))
	check_eq(n[2], 900, "rows")
	check(n[0] > 40 and n[1] > 40, "lanes found: %d through, %d cut-off" % [n[0], n[1]])

func test_fixture_lanes_over_the_farms_stage() -> void:
	var n: Array[int] = _check_lanes("combat/lanes_farms", _story_map("farms"))
	check_eq(n[2], 900, "rows")
	check(n[0] > 40 and n[1] > 40, "lanes found: %d through, %d cut-off" % [n[0], n[1]])

func test_fixture_lanes_over_the_venice_stage() -> void:
	var n: Array[int] = _check_lanes("combat/lanes_venice", _story_map("venice"))
	check_eq(n[2], 916, "rows (with 16 by its walkable top row)")
	check(n[0] > 20 and n[1] > 20, "lanes found: %d through, %d cut-off" % [n[0], n[1]])

## One trace replayed: the count of steps that differ (the first ones reported) and the events met.
func _replay(index: int, trace: Dictionary, lanes: Array[CutOff.Lane], events: Dictionary) -> int:
	var f: CombatRules.Foe = CombatRules.new_foe(_f(trace["hp"]))
	var r: CutOff.Rush = CutOff.new_rush()
	f.rush = r
	var first: float = _f(trace["first"])
	if first == 0.0:
		r.t = 0
	else:
		check_bits(r.t, first, "trace %d: newRush's FIRST" % index)
	var asked: Dictionary = {"n": 0, "k": -1}
	var give: Callable = func() -> CutOff.Lane:
		asked["n"] = int(asked["n"]) + 1
		var k: int = asked["k"]
		return null if k < 0 else lanes[k]
	var bad: int = 0
	var rows: Array = trace["rows"]
	for step: int in rows.size():
		var row: Array = rows[step]
		var s: CutOff.RushInput = CutOff.RushInput.new()
		s.dt = _f(row[0])
		s.dist = _f(row[1])
		s.engaged = _f(row[2]) == 1.0
		asked["k"] = int(_f(row[3]))
		s.lane = give
		s.moved = _f(row[4])
		s.arrived = _f(row[5]) == 1.0
		# The action, before the step.
		var act: String = row[6]
		var contact: Variant = null
		match act:
			"bark":
				CombatRules.damage_foe(f, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false)
			"sword":
				CombatRules.damage_foe(f, Config.COMBAT.SWORD.DAMAGE, Config.COMBAT.SWORD.STUN)
			"stagger":
				CombatRules.stagger_foe(f, _f(row[7]))
			"contact":
				var hit: bool = CutOff.rush_contact(r, _f(row[7]), _f(row[8]))
				contact = 1.0 if hit else 0.0
				if hit and _f(row[9]) == 1.0:
					CombatRules.stagger_foe(f, C.BLOCK_STUN)
			"":
				pass
			_:
				check(false, "unknown action %s" % act)
		# The step, as combat.ts makes it.
		var ev_f: String = ""
		var ev_r: String = ""
		if not f.routed:
			if r.phase != "ready":
				ev_r = CutOff.step_rush(r, f, s)
			else:
				ev_f = CombatRules.step_foe(f, s.dt, s.dist)
				if ev_f == "none":
					ev_r = CutOff.step_rush(r, f, s)
		events[ev_r] = int(events.get(ev_r, 0)) + 1
		var got: Array = [ev_f, ev_r, contact, float(asked["n"]), r.phase, r.t, 1.0 if r.landed else 0.0, r.ran, f.stun,
			f.cooldown, f.windup, f.hp, 1.0 if f.routed else 0.0, float(lanes.find(r.lane))]
		var want: Array = row.slice(10)
		var same: bool = got.size() == want.size()
		for k: int in got.size():
			if not same:
				break
			var a: Variant = got[k]
			var b: Variant = want[k]
			if a is float and b is float:
				same = _eq(a, b)
			else:
				same = typeof(a) == typeof(b) and a == b
		if not same:
			bad += 1
			if bad <= 5:
				check(false, "trace %d step %d (%s): got %s, expected %s" % [index, step, var_to_str(row.slice(0, 10)),
					var_to_str(got), var_to_str(want)])
	return bad

func test_fixture_rush_traces_stepped_as_the_fight_steps_them() -> void:
	var data: Dictionary = Fixtures.load("combat/rush")
	var lanes: Array[CutOff.Lane] = []
	for l: Array in data["lanes"]:
		lanes.append(CutOff.Lane.new(_v(_f(l[0]), _f(l[1])), _v(_f(l[2]), _f(l[3]))))
	var traces: Array = data["traces"]
	check_eq(lanes.size(), 6, "lanes")
	check_eq(traces.size(), 7, "traces (the scripted one, then 6)")
	var events: Dictionary = {}
	var bad: int = 0
	for n: int in traces.size():
		var trace: Dictionary = traces[n]
		check_eq((trace["rows"] as Array).size(), 20 if n == 0 else 400, "trace %d steps" % n)
		bad += _replay(n, trace, lanes, events)
	check_eq(bad, 0, "steps that differ")
	# The traces reach every event of stepRush.
	for e: String in ["none", "windup", "run", "missed", "done", "recovered", "cancel"]:
		check(int(events.get(e, 0)) > 0, "the traces reach %s (%s)" % [e, var_to_str(events)])

func test_fixture_a_fresh_rush() -> void:
	var fresh: Dictionary = (Fixtures.load("combat/rush") as Dictionary)["fresh"]
	var r: CutOff.Rush = CutOff.new_rush()
	check_eq(r.phase, fresh["phase"])
	check_bits(r.t, _f(fresh["t"]), "t")
	check(_lane_eq(r.lane, fresh["lane"]), "its lane: %s" % _lane_text(r.lane))
	check_eq(r.landed, _f(fresh["landed"]) == 1.0, "landed")
	check_bits(r.ran, _f(fresh["ran"]), "ran")
	check_bits(CutOff.rush_due(r, 3, 4, _v(1, 1)), _f(fresh["due"]), "rushDue on its lane of no length")
	# (Not in the TS: its lane's two points are two objects, and each rush has its own, as the TS's literals.)
	if r.lane != null:
		check(r.lane.from != r.lane.to, "two points")
		check(CutOff.new_rush().lane != r.lane, "a lane of its own")
