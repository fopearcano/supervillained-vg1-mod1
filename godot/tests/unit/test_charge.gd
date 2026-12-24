extends TestCase
## Port of tests/charge.test.ts: the charge's rules (godot/src/systems/story/charge.gd, Charge), each it() a test_*
## method, the describes "the line", "his nerve" and "the calls and the herd" in order. `toBeCloseTo(x)` is
## |got - x| < 0.005 (`_close`).
## Then the fixture checks (scripts/godot/dump/charge_rules.dump.ts, area charge_rules), every result exactly
## (check_bits: + - * /, Math.abs/max/min, comparisons, Math.hypot) but herdPull's x and y where the sway went through
## sin (check_near; at t 0 and -0 the sine is exact and so are they): `way` (7.3's plain from Godot's own map data),
## `line` (lineCheck over grids of me and Pierre on ten ways, the bounds on band and side met exactly, each alone, and
## outOfStep there), `out`, `nerve`, `drain` (the nerve stepped as 7.3's onUpdate steps it), `call`, `herd` and `rein`.

## 7.3, the charge: they ride north up the plain (screen up-right is -y in the grid).
static func _north() -> SvProjection.Vec2:
	return SvProjection.Vec2.new(0, -1)


static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)


## A number for a message (any double: JsNumber.to_str has no exponent form).
static func _n(x: float) -> String:
	return String.num_scientific(x)


## Whether a and b have the same bits (any NaN for any NaN).
static func _same(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)


## toBeCloseTo(want): |got - want| < 10^-2 / 2.
func _close(got: float, want: float, msg: String = "") -> void:
	if not (absf(got - want) < 0.005):
		check(false, "%s: %s, want %s (toBeCloseTo)" % [msg, String.num(got, 17), String.num(want, 17)])


# --- describe('the charge: the line') ---------------------------------------------------------------------------------

func test_is_level_beside_him_across_the_way_inside_the_band() -> void:
	var pierre: SvProjection.Vec2 = _v(10, 40)
	var c: Charge.LineCheck = Charge.line_check(_v(11.2, 40.3), pierre, _north(), Config.STORY.CHARGE.BAND,
		Config.STORY.CHARGE.SIDE)
	check_eq(c.level, true)
	_close(c.ahead, -0.3, "ahead")
	_close(c.across, 1.2, "across")
	check_eq(Charge.out_of_step(c, Config.STORY.CHARGE.BAND), null)


func test_tells_ahead_behind_and_aside_apart() -> void:
	var pierre: SvProjection.Vec2 = _v(10, 40)
	var band: float = Config.STORY.CHARGE.BAND
	var side: float = Config.STORY.CHARGE.SIDE
	check_eq(Charge.out_of_step(Charge.line_check(_v(11, 37), pierre, _north(), band, side), band), "ahead")
	check_eq(Charge.out_of_step(Charge.line_check(_v(11, 44), pierre, _north(), band, side), band), "behind")
	check_eq(Charge.out_of_step(Charge.line_check(_v(15, 40), pierre, _north(), band, side), band), "aside")


func test_measures_across_without_a_side_left_and_right_alike() -> void:
	var pierre: SvProjection.Vec2 = _v(10, 40)
	var band: float = Config.STORY.CHARGE.BAND
	var side: float = Config.STORY.CHARGE.SIDE
	var l: Charge.LineCheck = Charge.line_check(_v(8, 40), pierre, _north(), band, side)
	var r: Charge.LineCheck = Charge.line_check(_v(12, 40), pierre, _north(), band, side)
	_close(l.across, r.across)


# --- describe('the charge: his nerve') --------------------------------------------------------------------------------

func test_fills_while_level_and_drains_out_of_step_in_0_1() -> void:
	var react: float = Config.STORY.CHARGE.REACT
	var gain: float = Config.STORY.CHARGE.GAIN
	var lose: float = Config.STORY.CHARGE.LOSE
	_close(Charge.nerve_step(0.5, true, 5, react, gain, lose, 1), 0.5 + gain)
	_close(Charge.nerve_step(0.5, false, 5, react, gain, lose, 1), 0.5 - lose)
	check_bits(Charge.nerve_step(0.99, true, 5, react, gain, lose, 1), 1.0)
	check_bits(Charge.nerve_step(0.01, false, 5, react, gain, lose, 1), 0.0)


func test_loses_nothing_just_after_a_call_he_hears_it_then_answers() -> void:
	var react: float = Config.STORY.CHARGE.REACT
	var gain: float = Config.STORY.CHARGE.GAIN
	var lose: float = Config.STORY.CHARGE.LOSE
	check_bits(Charge.nerve_step(0.5, false, react / 2.0, react, gain, lose, 0.5), 0.5)
	check(Charge.nerve_step(0.5, true, react / 2.0, react, gain, lose, 0.5) > 0.5, "rises")


func test_a_full_nerve_lasts_a_few_seconds_out_of_step_not_one() -> void:
	var n: float = 1.0
	var t: float = 0.0
	while n > 0.0 and t < 60.0:
		n = Charge.nerve_step(n, false, 99, Config.STORY.CHARGE.REACT, Config.STORY.CHARGE.GAIN,
			Config.STORY.CHARGE.LOSE, 1.0 / 60.0)
		t += 1.0 / 60.0
	check(t > 3.0, "t %s" % t)


# --- describe('the charge: the calls and the herd') -------------------------------------------------------------------

func test_rides_at_a_walk_at_full_speed_and_stands_for_hold_and_halt() -> void:
	var walk: float = Config.STORY.CHARGE.WALK
	var gallop: float = Config.STORY.CHARGE.GALLOP
	check_bits(Charge.call_speed("walk", walk, gallop), walk)
	check_bits(Charge.call_speed("gallop", walk, gallop), gallop)
	check_bits(Charge.call_speed("hold", walk, gallop), 0.0)
	check_bits(Charge.call_speed("halt", walk, gallop), 0.0)
	check(gallop > walk, "GALLOP > WALK")


func test_pulls_toward_the_camp_at_its_strength_swaying_and_not_at_the_camp_itself() -> void:
	var herd: float = Config.STORY.CHARGE.HERD
	var camp: SvProjection.Vec2 = _v(10, 62)
	var me: SvProjection.Vec2 = _v(10, 50)
	var v: SvProjection.Vec2 = Charge.herd_pull(me, camp, herd, 0)
	_close(v.x, 0.0, "x")
	_close(v.y, herd, "y")
	var swayed: SvProjection.Vec2 = Charge.herd_pull(me, camp, herd, 0.7)
	_close(swayed.y, herd, "swayed y")
	check(absf(swayed.x) > 0.1, "swayed x %s" % swayed.x)
	var at_camp: SvProjection.Vec2 = Charge.herd_pull(camp, camp, herd, 1)
	check_bits(at_camp.x, 0.0, "at the camp x")
	check_bits(at_camp.y, 0.0, "at the camp y")
	var none: SvProjection.Vec2 = Charge.herd_pull(me, camp, 0, 1)
	check_bits(none.x, 0.0, "no strength x")
	check_bits(none.y, 0.0, "no strength y")


func test_the_herd_pulls_less_than_he_can_ride_against_it() -> void:
	# Mounted, he walks at PLAYER.WALK_SPEED * CHARGE.MOUNT: more than the full pull.
	check(Config.STORY.CHARGE.HERD < 4.4 * Config.STORY.CHARGE.MOUNT, "HERD < 4.4 * MOUNT")


func test_pierre_draws_rein_before_the_hillock_never_to_a_stop() -> void:
	var draw: float = Config.STORY.CHARGE.DRAW
	var floor_share: float = Config.STORY.CHARGE.FLOOR
	check_bits(Charge.draw_rein(10, draw, floor_share), 1.0)
	_close(Charge.draw_rein(draw / 2.0, draw, floor_share), 0.5)
	check_bits(Charge.draw_rein(0, draw, floor_share), floor_share)


func test_mounted_he_can_keep_up_with_the_gallop_running() -> void:
	# RUN_SPEED 7.5 under the walk's speed factor.
	check(7.5 * Config.STORY.CHARGE.MOUNT > Config.STORY.CHARGE.GALLOP, "7.5 * MOUNT > GALLOP")
	check(4.4 * Config.STORY.CHARGE.MOUNT > Config.STORY.CHARGE.WALK, "4.4 * MOUNT > WALK")


# --- the line bends (7.3's rework) ------------------------------------------------------------------------------------

const KNOTS: Array = [[50.0, 10.0], [40.0, 6.0], [20.0, 16.0]]


func test_the_line_swings_from_knot_to_knot_and_runs_straight_before_and_past_them() -> void:
	for q: Array in [[70.0, 10.0], [50.0, 10.0], [45.0, 8.0], [40.0, 6.0], [30.0, 11.0], [20.0, 16.0], [3.0, 16.0]]:
		_close(Charge.line_x(KNOTS, q[0]), q[1], "column at row %s" % q[0])
	# Just before a knot it is still on the bend that ends there.
	_close(Charge.line_x(KNOTS, 41.0), 10.0 - 4.0 * (1 - JsMath.cos(PI * 0.9)) / 2, "a row before a knot")
	# A quarter of the way along a bend it has gone only a seventh of the way across: it leaves and arrives straight.
	_close(Charge.line_x(KNOTS, 35.0), 6.0 + 10.0 * (1 - JsMath.SQRT2 / 2) / 2, "a quarter along")


func test_the_way_is_the_line_s_own_direction_up_the_plain_one_long() -> void:
	for y: float in [60.0, 50.0, 47.5, 45.0, 40.0, 36.0, 30.0, 21.0, 20.0, 10.0]:
		var w: SvProjection.Vec2 = Charge.line_way(KNOTS, y)
		check(w.y < 0, "up the plain at row %s" % y)
		check_abs(JsMath.hypot(w.x, w.y), 1.0, 1e-9, "one long at row %s" % y)
		var over: float = Charge.line_x(KNOTS, y - 0.001) - Charge.line_x(KNOTS, y + 0.001)
		check_abs(w.x / -w.y, over / 0.002, 1e-3, "along the line at row %s" % y)
	check(Charge.line_way(KNOTS, 45.0).x < 0, "to the left on the first bend")
	check(Charge.line_way(KNOTS, 30.0).x > 0, "to the right on the second")


func test_beside_is_across_the_way_to_the_right_and_back_is_behind() -> void:
	var at: SvProjection.Vec2 = _v(10, 40)
	var r: SvProjection.Vec2 = Charge.beside(at, _north(), 1.5)
	_close(r.x, 11.5, "right of north x")
	_close(r.y, 40.0, "right of north y")
	var b: SvProjection.Vec2 = Charge.beside(at, _north(), -2.0, 1.7)
	_close(b.x, 8.0, "left and behind x")
	_close(b.y, 41.7, "left and behind y")
	# On a bend: still level with him, `dx` across.
	var way: SvProjection.Vec2 = _v(-0.6, -0.8)
	var c: Charge.LineCheck = Charge.line_check(Charge.beside(at, way, 1.6), at, way, 1.4, 3.0)
	check_abs(c.ahead, 0.0, 1e-9, "level on a bend")
	check_abs(c.across, 1.6, 1e-9, "at his distance on a bend")
	check(Charge.beside(at, way, 1.6).y < at.y, "turning left, the right shoulder goes round the outside, ahead of him up the plain")
	check_abs(Charge.line_check(Charge.beside(at, way, 0.0, 2.0), at, way, 1.4, 3.0).ahead, -2.0, 1e-9, "behind on a bend")


# --- the fixtures (charge_rules) --------------------------------------------------------------------------------------

## A fixture's [x, y] as an SvProjection.Vec2.
static func _pt(a: Array) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(a[0], a[1])


## The double just above x (x >= 0 or NaN or an infinity: what |ahead| and across are).
static func _up(x: float) -> float:
	if is_nan(x) or is_inf(x):
		return x
	var b: PackedByteArray = PackedByteArray()
	b.resize(8)
	b.encode_double(0, x)
	var raw: int = b.decode_s64(0)
	b.encode_s64(0, raw + 1 if raw >= 0 else raw - 1)
	return b.decode_double(0)


## outOfStep's answer as the dump's letter: null n, ahead a, behind b, aside s.
static func _out_letter(v: Variant) -> String:
	if v == null:
		return "n"
	return String({"ahead": "a", "behind": "b", "aside": "s"}.get(v, "?"))


func test_the_plain_s_way_is_the_ts_from_godot_s_map_data() -> void:
	var f: Dictionary = Fixtures.load("charge_rules/way")
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["plain"]
	var level: Level.LevelData = Level.parse_ascii_map(def.rows, def.base, false)
	var s0: SvProjection.Vec2 = _v(level.start.i + 0.5, level.start.j + 0.5)
	var m: Level.TilePoint = level.markers["1"]
	var g: SvProjection.Vec2 = _v(m.i + 0.5, m.j + 0.5)
	# 7.3's wayOf: `Math.hypot(...) || 1`.
	var l: float = JsMath.hypot(g.x - s0.x, g.y - s0.y)
	if l == 0.0 or is_nan(l):
		l = 1.0
	for pair: Array in [["s0", s0], ["g", g], ["way", _v((g.x - s0.x) / l, (g.y - s0.y) / l)]]:
		var got: SvProjection.Vec2 = pair[1]
		check_bits(got.x, f[pair[0]][0], pair[0] + " x")
		check_bits(got.y, f[pair[0]][1], pair[0] + " y")


func test_line_check_and_out_of_step_are_the_ts_on_ten_ways_with_the_bounds_met_exactly() -> void:
	var f: Dictionary = Fixtures.load("charge_rules/line")
	var ways: Array = f["ways"]
	var pierres: Array = f["pierres"]
	var offs: Array = f["offs"]
	var rows: Array = f["rows"]
	check_eq(rows.size(), pierres.size() * ways.size() * offs.size() * offs.size(), "rows")
	var band0: float = Config.STORY.CHARGE.BAND
	var side0: float = Config.STORY.CHARGE.SIDE
	var bad: int = 0
	var seen: Dictionary = {}
	for row: Array in rows:
		var p: SvProjection.Vec2 = _pt(pierres[int(row[0])])
		var way: SvProjection.Vec2 = _pt(ways[int(row[1])])
		var me: SvProjection.Vec2 = _v(p.x + float(offs[int(row[2])]), p.y + float(offs[int(row[3])]))
		var c: Charge.LineCheck = Charge.line_check(me, p, way, band0, side0)
		var ahead: float = row[4]
		var across: float = row[5]
		if not _same(c.ahead, ahead) or not _same(c.across, across):
			var at0: String = "pierre %d way %d me %d %d" % [row[0], row[1], row[2], row[3]]
			check_bits(c.ahead, ahead, at0 + " ahead")
			check_bits(c.across, across, at0 + " across")
		var a: float = absf(ahead)
		var bands: Array = [[band0, side0], [a, _up(across)], [_up(a), across], [_up(a), _up(across)], [0.0, 0.0]]
		var levels: String = ""
		var outs: String = ""
		for b: Array in bands:
			var k: Charge.LineCheck = Charge.line_check(me, p, way, b[0], b[1])
			levels += "1" if k.level else "0"
			outs += _out_letter(Charge.out_of_step(k, b[0]))
		if levels != row[6] or outs != row[7]:
			bad += 1
			if bad <= 5:
				check(false, "pierre %d way %d me %d %d: levels %s outs %s, want %s %s" % [row[0], row[1], row[2], row[3],
					levels, outs, row[6], row[7]])
		seen[outs] = true
	check_eq(bad, 0, "rows that differ")
	# Every answer is met, on the bounds too.
	for want: String in ["nasna", "nbsnb", "sasna"]:
		check(seen.has(want), "an outs %s" % want)


func test_out_of_step_is_the_ts_on_plus_and_minus_band_exactly_and_odd_numbers() -> void:
	var rows: Array = Fixtures.load("charge_rules/out")
	check_eq(rows.size(), 6 * 2 * 13, "rows")
	var answers: Dictionary = {}
	for row: Array in rows:
		var c: Charge.LineCheck = Charge.LineCheck.new(row[0], row[1], row[2])
		var got: Variant = Charge.out_of_step(c, row[3])
		check_eq(got, row[4], "level %s ahead %s band %s" % [row[0], _n(row[1]), _n(row[3])])
		answers[str(row[4])] = true
	for want: String in ["<null>", "ahead", "behind", "aside"]:
		check(answers.has(want), "an answer %s" % want)


func test_nerve_step_is_the_ts_around_react_and_at_the_ends() -> void:
	var f: Dictionary = Fixtures.load("charge_rules/nerve")
	var nerves: Array = f["nerves"]
	var sinces: Array = f["sinces"]
	var pairs: Array = f["pairs"]
	var dts: Array = f["dts"]
	var react: float = f["react"]
	check_bits(react, Config.STORY.CHARGE.REACT, "REACT")
	var rows: Array = f["rows"]
	check_eq(rows.size(), 9 * 2 * 7 * 3 * 4, "rows")
	for row: Array in rows:
		var pair: Array = pairs[int(row[3])]
		var got: float = Charge.nerve_step(nerves[int(row[0])], row[1], sinces[int(row[2])], react, pair[0], pair[1],
			dts[int(row[4])])
		if not _same(got, row[5]):
			check_bits(got, row[5], "nerve %s level %s since %s pair %s dt %s" % [_n(nerves[int(row[0])]),
				row[1], _n(sinces[int(row[2])]), row[3], _n(dts[int(row[4])])])


func test_the_nerve_stepped_as_7_3_steps_it_is_the_ts_every_step() -> void:
	var f: Dictionary = Fixtures.load("charge_rules/drain")
	var calls: Array = f["calls"]
	var rows: Array = f["rows"]
	check_eq(rows.size(), 1200, "rows")
	var n: float = 1.0
	var since_call: float = 0.0
	var dt: float = 1.0 / 60.0
	var zeros: int = 0
	var ones: int = 0
	for step: int in 1200:
		if calls.has(float(step)):
			since_call = 0.0
		since_call += dt
		var level: bool = floori(step / 97.0) % 3 == 0
		n = Charge.nerve_step(n, level, since_call, Config.STORY.CHARGE.REACT, Config.STORY.CHARGE.GAIN,
			Config.STORY.CHARGE.LOSE, dt)
		var want: Array = rows[step]
		if JsNumber.raw(n) != JsNumber.raw(want[0]) or JsNumber.raw(since_call) != JsNumber.raw(want[1]):
			check_bits(n, want[0], "step %d nerve" % step)
			check_bits(since_call, want[1], "step %d sinceCall" % step)
			break
		if n == 0.0:
			zeros += 1
		if n == 1.0:
			ones += 1
	# The run reaches both ends (the clamps are met).
	check(zeros > 0 and ones > 0, "zeros %d, ones %d" % [zeros, ones])


func test_call_speed_is_the_ts_for_every_call_and_others() -> void:
	var rows: Array = Fixtures.load("charge_rules/call")
	check_eq(rows.size(), 7 * 3, "rows")
	for row: Array in rows:
		check_bits(Charge.call_speed(row[0], row[1], row[2]), row[3], "%s %s %s" % [row[0], _n(row[1]),
			_n(row[2])])


func test_herd_pull_is_the_ts_over_its_grid_its_bounds_and_a_sweep_of_time() -> void:
	var f: Dictionary = Fixtures.load("charge_rules/herd")
	var camps: Array = f["camps"]
	var offs: Array = f["offs"]
	var strengths: Array = f["strengths"]
	var ts: Array = f["ts"]
	var grid: Array = f["grid"]
	check_eq(grid.size(), camps.size() * offs.size() * offs.size() * strengths.size() * ts.size(), "grid")
	for row: Array in grid:
		var camp: SvProjection.Vec2 = _pt(camps[int(row[0])])
		var me: SvProjection.Vec2 = _v(camp.x + float(offs[int(row[1])]), camp.y + float(offs[int(row[2])]))
		var t: float = ts[int(row[4])]
		var v: SvProjection.Vec2 = Charge.herd_pull(me, camp, strengths[int(row[3])], t)
		_check_pull(v, row[5], row[6], t, "camp %s me %s %s strength %s t %s" % [row[0], row[1], row[2], row[3], _n(t)])
	var bounds: Array = f["bounds"]
	check_eq(bounds.size(), 10 * 6 * 2 + 5 * 3 * 3, "bounds")
	var zero: int = 0
	for row: Array in bounds:
		var v: SvProjection.Vec2 = Charge.herd_pull(_v(row[0], row[1]), _v(row[2], row[3]), row[4], row[5])
		var at: String = "me %s %s camp %s %s strength %s t %s" % [_n(row[0]), _n(row[1]),
			_n(row[2]), _n(row[3]), _n(row[4]), _n(row[5])]
		_check_pull(v, row[6], row[7], row[5], at)
		if JsNumber.raw(row[6]) == 0 and JsNumber.raw(row[7]) == 0:
			zero += 1
	check(zero > 0 and zero < bounds.size(), "some pulls are none, some are not: %d" % zero)
	var sweep: Dictionary = f["sweep"]
	var sme: SvProjection.Vec2 = _pt(sweep["me"])
	var rows: Array = sweep["rows"]
	check_eq(rows.size(), 607, "sweep")
	for row: Array in rows:
		var v: SvProjection.Vec2 = Charge.herd_pull(sme, _pt(camps[0]), Config.STORY.CHARGE.HERD, row[0])
		_check_pull(v, row[1], row[2], row[0], "sweep t %s" % _n(row[0]))


## A pull against the TS's: exactly when the sine is exact (t 0 or -0) or the pull is none (+0, +0), else near.
func _check_pull(v: SvProjection.Vec2, x: float, y: float, t: float, at: String) -> void:
	if t == 0.0 or (JsNumber.raw(x) == 0 and JsNumber.raw(y) == 0):
		check_bits(v.x, x, at + " x")
		check_bits(v.y, y, at + " y")
	else:
		check_near(v.x, x, at + " x")
		check_near(v.y, y, at + " y")


func test_draw_rein_is_the_ts_at_draw_exactly_and_around_it() -> void:
	var f: Dictionary = Fixtures.load("charge_rules/rein")
	var draws: Array = f["draws"]
	var floors: Array = f["floors"]
	var rows: Array = f["rows"]
	check_eq(rows.size(), draws.size() * floors.size() * 13, "rows")
	for row: Array in rows:
		var draw: float = draws[int(row[1])]
		var floor_share: float = floors[int(row[2])]
		check_bits(Charge.draw_rein(row[0], draw, floor_share), row[3], "left %s draw %s floor %s" % [
			_n(row[0]), _n(draw), _n(floor_share)])
