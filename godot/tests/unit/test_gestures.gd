extends TestCase
## Port of tests/gestures.test.ts (Gestures, godot/src/core/input/gestures.gd): each it() as a test_* method. The TS
## null is "" (classify_swipe, binding_action). Then cases the TS test does not have: the rules' edges, and both rules
## against the TS over grids (fixtures input/swipe and input/double_tap, scripts/godot/dump/input.dump.ts).

# --- describe('right-hand gestures') ---------------------------------------------------------------------------------

func test_reads_a_quick_vertical_stroke_as_a_swipe_up_or_down() -> void:
	check_eq(Gestures.classify_swipe(2.0, -Config.INPUT.SWIPE_MIN - 4.0, 0.15), "swipeUp")
	check_eq(Gestures.classify_swipe(-3.0, Config.INPUT.SWIPE_MIN + 1.0, 0.2), "swipeDown")

func test_ignores_short_slow_or_sideways_strokes() -> void:
	check_eq(Gestures.classify_swipe(0.0, -(Config.INPUT.SWIPE_MIN - 1.0), 0.1), "")
	check_eq(Gestures.classify_swipe(0.0, -40.0, Config.INPUT.SWIPE_MAX_TIME + 0.05), "")
	check_eq(Gestures.classify_swipe(30.0, -24.0, 0.1), "")

func test_counts_a_second_tap_close_in_time_and_place_as_a_double_tap() -> void:
	var first: Gestures.TapAt = Gestures.TapAt.new(180.0, 200.0, 10.0)
	check(Gestures.is_double_tap(first, 184.0, 203.0, 10.0 + Config.INPUT.DOUBLE_TAP_TIME * 0.5),
		"close in time and place")
	check(not Gestures.is_double_tap(first, 184.0, 203.0, 10.0 + Config.INPUT.DOUBLE_TAP_TIME + 0.05), "too late")
	check(not Gestures.is_double_tap(first, 180.0 + Config.INPUT.DOUBLE_TAP_DIST + 5.0, 200.0, 10.1), "too far")
	check(not Gestures.is_double_tap(null, 180.0, 200.0, 10.0), "no first tap")

func test_maps_every_controls_choice_to_an_input_action() -> void:
	check_eq(Gestures.binding_action("sword"), "strike")
	check_eq(Gestures.binding_action("shield"), "guard")
	check_eq(Gestures.binding_action("bark"), "bark")
	check_eq(Gestures.binding_action("action"), "action")
	check_eq(Gestures.binding_action("switch"), "switch")
	check_eq(Gestures.binding_action("run"), "runToggle")
	check_eq(Gestures.binding_action("off"), "")

## Not in the TS test: the edges of each rule (equal is in: `>`, `<` and `<=` as the TS writes them), and a time going
## backwards (dt < 0) is no double tap.
func test_the_edges_of_each_rule() -> void:
	check_eq(Gestures.classify_swipe(0.0, -Config.INPUT.SWIPE_MIN, Config.INPUT.SWIPE_MAX_TIME), "swipeUp",
		"at both limits")
	check_eq(Gestures.classify_swipe(10.0, Config.INPUT.SWIPE_MIN * 2.0, 0.1), "swipeDown", "32 >= 10 * 1.2")
	check_eq(Gestures.classify_swipe(20.0, 24.0, 0.1), "swipeDown", "24 is exactly 20 * 1.2")
	check_eq(Gestures.classify_swipe(20.0, 23.9, 0.1), "", "23.9 < 20 * 1.2")
	var first: Gestures.TapAt = Gestures.TapAt.new(0.0, 0.0, 0.0)
	check(Gestures.is_double_tap(first, Config.INPUT.DOUBLE_TAP_DIST, 0.0, 0.0), "at the distance, at once")
	check(Gestures.is_double_tap(first, 0.0, 0.0, Config.INPUT.DOUBLE_TAP_TIME), "at the time limit")
	check(not Gestures.is_double_tap(first, 0.0, 0.0, -0.01), "before the first tap")

# --- The TS's results over grids (fixtures input/swipe and input/double_tap, scripts/godot/dump/input.dump.ts) --------

## classify_swipe over the dump's strokes: [dx, dy, seconds, result or null], every result equal.
func test_classify_swipe_matches_the_ts_over_the_fixture() -> void:
	var cases: Array = Fixtures.load("input/swipe")
	check(cases.size() > 4000, "the fixture's cases")
	var bad: int = 0
	for c: Array in cases:
		var want: String = "" if c[3] == null else String(c[3])
		var got: String = Gestures.classify_swipe(Fixtures.num(c[0]), Fixtures.num(c[1]), Fixtures.num(c[2]))
		if got != want:
			bad += 1
			if bad <= 5:
				check_eq(got, want, "classify_swipe(%s, %s, %s)" % [c[0], c[1], c[2]])
	check_eq(bad, 0, "cases that differ")

## is_double_tap over the dump's taps: [prev ([x, y, at] or null), x, y, at, result], every result equal.
func test_is_double_tap_matches_the_ts_over_the_fixture() -> void:
	var cases: Array = Fixtures.load("input/double_tap")
	check(cases.size() > 2000, "the fixture's cases")
	var bad: int = 0
	for c: Array in cases:
		var prev: Gestures.TapAt = null
		if c[0] != null:
			var p: Array = c[0]
			prev = Gestures.TapAt.new(Fixtures.num(p[0]), Fixtures.num(p[1]), Fixtures.num(p[2]))
		var got: bool = Gestures.is_double_tap(prev, Fixtures.num(c[1]), Fixtures.num(c[2]), Fixtures.num(c[3]))
		if got != bool(c[4]):
			bad += 1
			if bad <= 5:
				check_eq(got, c[4], "is_double_tap(%s, %s, %s, %s)" % [c[0], c[1], c[2], c[3]])
	check_eq(bad, 0, "cases that differ")
