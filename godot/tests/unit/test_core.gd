extends TestCase
## Port of tests/core.test.ts: describe('fixed timestep') (Loop.FixedStep and Loop.GameLoop, godot/src/core/app/loop.gd),
## describe('viewport') (Display.compute_viewport, godot/src/core/app/display.gd), describe('camera') (Camera,
## godot/src/core/stage/camera.gd) and describe('rng') (Rng and hash2, godot/src/core/util/rng.gd), each it() as a
## test_* method.
## Fixtures: the viewport grid (scripts/godot/dump/viewport.dump.ts: every field of computeViewport over window sizes,
## pixel ratios and LANDSCAPE, exact: check_bits); the rng fixtures (scripts/godot/dump/rng.dump.ts, computed in the
## harness's Chromium, all exact): 10,000 draws for each of nine seeds (zero, negative and fractional among them), 100
## for more seeds through ToUint32, mixed traces of next, range, int, pick and chance, and hash2 over i, j in -64..64 for
## four seeds and odd inputs; the camera traces (scripts/godot/dump/camera.dump.ts: scripted runs over views upright and
## sideways, bounds or none, top reaches, shakes and snaps, Math.random the harness's stream seeded per run, SvRandom
## seeded alike here; compared as a trace: continuous fields within 1e-6, the rounded origins and the clamps exactly).

const NEXT_SEEDS: PackedStringArray = ["0", "1", "7", "42", "20240501", "2654435769", "4294967295", "-12345", "3.7"]
const OPS_SEEDS: PackedStringArray = ["1", "42", "-12345"]
const HASH_SEEDS: PackedStringArray = ["0", "1", "99", "2246822519"]

## The first draw (of a long stream) that differs is reported, with how many differ: not one failure per draw.
var _misses: int = 0
var _first_miss: String = ""

func _cases(name: String) -> Variant:
	var data: Variant = Fixtures.load("rng/" + name)
	check(data != null, "fixture rng/%s" % name)
	return data

func _same(got: float, want: float, at: String) -> void:
	if is_nan(got) and is_nan(want):
		return
	if JsNumber.raw(got) != JsNumber.raw(want):
		_misses += 1
		if _first_miss == "":
			_first_miss = "%s: got %s, expected %s" % [at, JsNumber.bits(got), JsNumber.bits(want)]

func _report(what: String) -> void:
	check(_misses == 0, "%s: %d differ, the first at %s" % [what, _misses, _first_miss])
	_misses = 0
	_first_miss = ""

# --- describe('fixed timestep') ------------------------------------------------------------------------------------

func test_accumulates_partial_frames() -> void:
	var f: Loop.FixedStep = Loop.FixedStep.new(1.0 / 60.0, 0.25, 5.0)
	check_eq(f.advance(1.0 / 120.0).steps, 0)
	var r: Loop.Advance = f.advance(1.0 / 120.0)
	check_eq(r.steps, 1)
	# toBeCloseTo(0, 6): within 5e-7.
	check(absf(r.alpha) < 5e-7, "alpha %s is close to 0" % r.alpha)

func test_caps_steps_per_frame_and_drops_the_backlog() -> void:
	var f: Loop.FixedStep = Loop.FixedStep.new(1.0 / 60.0, 0.25, 5.0)
	check_eq(f.advance(0.2).steps, 5)
	check_eq(f.advance(0.0).steps, 0)

func test_ignores_negative_elapsed_time() -> void:
	var f: Loop.FixedStep = Loop.FixedStep.new(1.0 / 60.0, 0.25, 5.0)
	check_eq(f.advance(-1.0).steps, 0)

func test_step_now_0_draws_without_moving_any_clock() -> void:
	var updates: Array[float] = []
	var renders: Array = []
	var loop: Loop.GameLoop = Loop.GameLoop.new(
		func(dt: float) -> void: updates.append(dt),
		func(alpha: float, frame_dt: float) -> void: renders.append([alpha, frame_dt]))
	loop.step_now(3)
	check_eq(updates, [Config.LOOP.STEP, Config.LOOP.STEP, Config.LOOP.STEP] as Array[float])
	check_eq(renders, [[1.0, Config.LOOP.STEP]])
	loop.step_now(0)
	check_eq(updates.size(), 3)
	check_eq(renders, [[1.0, Config.LOOP.STEP], [1.0, 0.0]])

## Not in the TS test: the frame driver (the TS's requestAnimationFrame callback) steps and renders as FixedStep says,
## only while running.
func test_tick_runs_the_fixed_steps_while_running() -> void:
	var updates: Array[float] = []
	var renders: Array = []
	var loop: Loop.GameLoop = Loop.GameLoop.new(
		func(dt: float) -> void: updates.append(dt),
		func(alpha: float, frame_dt: float) -> void: renders.append([alpha, frame_dt]))
	loop.tick(0.1)
	check(updates.is_empty() and renders.is_empty(), "nothing before start")
	check(not loop.running, "not running before start")
	loop.start()
	check(loop.running, "running after start")
	loop.tick(2.5 / 60.0)
	check_eq(updates.size(), 2)
	check_eq(renders.size(), 1)
	check_near(float(renders[0][0]), (2.5 / 60.0 - 2.0 * Config.LOOP.STEP) / Config.LOOP.STEP, "alpha")
	check_bits(float(renders[0][1]), 2.5 / 60.0, "frame dt")
	loop.tick(1.0)
	check_eq(updates.size(), 2 + int(Config.LOOP.MAX_STEPS), "a long frame runs MAX_STEPS")
	check_bits(float(renders[1][1]), Config.LOOP.MAX_FRAME, "frame dt capped")
	loop.tick(-1.0)
	check_bits(float(renders[2][1]), 0.0, "a negative frame time is 0")
	loop.stop()
	loop.tick(1.0)
	check_eq(renders.size(), 3, "nothing after stop")

# --- describe('viewport') ------------------------------------------------------------------------------------------

func _is_integer(x: float) -> bool:
	return is_finite(x) and x == floorf(x)

func test_uses_an_integer_scale_and_a_logical_width_in_range() -> void:
	for c: Array in [[412.0, 915.0, 2.625], [360.0, 800.0, 3.0], [390.0, 844.0, 3.0], [1280.0, 720.0, 1.0], [1920.0, 1080.0, 2.0], [768.0, 1024.0, 2.0]]:
		var w: float = c[0]
		var h: float = c[1]
		var v: Display.SvViewport = Display.compute_viewport(w, h, c[2])
		var at: String = "%s x %s @ %s" % [w, h, c[2]]
		check(_is_integer(v.scale), at)
		check(v.width >= Config.DISPLAY.MIN_WIDTH - 40.0, at)
		check(v.width <= Config.DISPLAY.MAX_WIDTH, at)
		check(v.width / v.height <= Config.DISPLAY.MAX_ASPECT + 0.01, at)
		check(v.css_width <= w + 0.001, at)
		check(v.css_height <= h + 0.001, at)

func test_lays_a_phone_held_sideways_out_sideways_when_landscape_allows_it() -> void:
	for c: Array in [[915.0, 412.0, 2.625], [800.0, 360.0, 3.0], [844.0, 390.0, 3.0], [1024.0, 768.0, 2.0]]:
		var w: float = c[0]
		var h: float = c[1]
		var v: Display.SvViewport = Display.compute_viewport(w, h, c[2], true)
		var upright: Display.SvViewport = Display.compute_viewport(h, w, c[2])
		var at: String = "%s x %s @ %s" % [w, h, c[2]]
		check_eq(v.width, upright.height, at)
		check_eq(v.height, upright.width, at)
		check_eq(v.scale, upright.scale, at)
		check(v.width > v.height, at)
		check(v.height / v.width >= Config.DISPLAY.MIN_ASPECT - 0.01, at)
		check(v.css_left >= 0.0, at)
		check(v.css_width <= w + 0.001, at)
		check(v.css_height <= h + 0.001, at)
	# Held upright, or LANDSCAPE off: the portrait view as always.
	check(Display.compute_viewport(412.0, 915.0, 2.625, true).equals(Display.compute_viewport(412.0, 915.0, 2.625)), "upright with LANDSCAPE")
	check(Display.compute_viewport(915.0, 412.0, 2.625).width < Display.compute_viewport(915.0, 412.0, 2.625).height, "LANDSCAPE off")

func _fits(v: Display.SvViewport, css_w: float, css_h: float, at: String) -> void:
	var bad: int = 0
	for ok: bool in [_is_integer(v.scale), v.width >= Config.DISPLAY.MIN_WIDTH, v.width <= Config.DISPLAY.MAX_WIDTH,
			v.width / v.height <= Config.DISPLAY.MAX_ASPECT + 0.01, v.height / v.width <= 1.0 / Config.DISPLAY.MIN_ASPECT + 0.01,
			v.css_left >= 0.0, v.css_top >= 0.0, v.css_width <= css_w + 0.001, v.css_height <= css_h + 0.001]:
		if not ok:
			bad += 1
	if bad > 0:
		check(false, "%s: %d expectations fail" % [at, bad])

func test_is_never_narrower_than_min_width_where_the_usable_area_is_that_wide() -> void:
	var w: float = Config.DISPLAY.MIN_WIDTH
	while w <= 3000.0:
		# A tall window w device px wide, and a wide one whose usable width (MAX_ASPECT) is w.
		var tall_h: float = ceilf(w / 0.5)
		_fits(Display.compute_viewport(w, tall_h, 1.0), w, tall_h, "%d x %d" % [w, tall_h])
		var wide_h: float = ceilf(w / Config.DISPLAY.MAX_ASPECT)
		_fits(Display.compute_viewport(4000.0, wide_h, 1.0), 4000.0, wide_h, "4000 x %d" % wide_h)
		w += 1.0

func test_takes_one_scale_less_where_no_scale_lands_the_width_in_range() -> void:
	var tall: Callable = func(w: float) -> Display.SvViewport: return Display.compute_viewport(w, w * 2.0, 1.0)
	for w: int in range(271, 384):
		var v: Display.SvViewport = tall.call(float(w))
		check(v.width == Config.DISPLAY.MAX_WIDTH and v.scale == 1.0, "%d: %s, %s" % [w, v.width, v.scale])
	for w: int in range(542, 576):
		var v: Display.SvViewport = tall.call(float(w))
		check(v.width == Config.DISPLAY.MAX_WIDTH and v.scale == 2.0, "%d: %s, %s" % [w, v.width, v.scale])
		check(v.css_left > 0.0, "%d: bars" % w)
	# The neighbours as they were.
	for c: Array in [[270.0, 270.0, 1.0], [384.0, 192.0, 2.0], [540.0, 270.0, 2.0], [541.0, 270.0, 2.0], [576.0, 192.0, 3.0]]:
		var v: Display.SvViewport = tall.call(c[0])
		check(v.width == c[1] and v.scale == c[2], "%s: %s, %s" % [c[0], v.width, v.scale])
	# A 320 x 640 phone at a pixel ratio of 1.75 (560 device px): 270 wide at 2x, not 186 at 3x.
	var p: Display.SvViewport = Display.compute_viewport(320.0, 640.0, 1.75)
	check(p.width == 270.0 and p.height == 560.0 and p.scale == 2.0, "320 x 640 @ 1.75")

func test_held_sideways_is_never_shorter_than_sideways_min_height() -> void:
	var bad: int = 0
	for ratio: float in [1.6, 1.78, 2.17, 3.0]:
		var s: float = Config.DISPLAY.SIDEWAYS_MIN_HEIGHT
		while s <= 2500.0:
			var long_side: float = ceilf(s * ratio)
			var v: Display.SvViewport = Display.compute_viewport(long_side, s, 1.0, true)
			# The usable short side: a 16:10 screen is a little wider than MAX_ASPECT allows turned.
			var usable: float = minf(s, floorf(long_side * Config.DISPLAY.MAX_ASPECT))
			var ok: bool = _is_integer(v.scale) and v.height >= minf(Config.DISPLAY.SIDEWAYS_MIN_HEIGHT, usable) \
				and v.height <= Config.DISPLAY.MAX_WIDTH and v.width > v.height \
				and (usable < Config.DISPLAY.SIDEWAYS_MIN_HEIGHT or v.width >= floorf(Config.DISPLAY.SIDEWAYS_MIN_HEIGHT / Config.DISPLAY.MAX_ASPECT)) \
				and v.css_width <= long_side + 0.001 and v.css_height <= s + 0.001
			if not ok:
				bad += 1
				if bad <= 5:
					check(false, "%d x %d" % [long_side, s])
			s += 1.0
	check_eq(bad, 0, "sideways sizes that fail")
	# An old 384-px Android at 1.5, and a Nexus 7 (2013): no longer under 198 tall.
	_has(Display.compute_viewport(640.0, 384.0, 1.5, true), 480.0, 270.0, 2.0, "640 x 384 @ 1.5")
	_has(Display.compute_viewport(960.0, 600.0, 1.325, true), 424.0, 262.0, 3.0, "960 x 600 @ 1.325")
	# A 16:10 tablet at a pixel ratio of 1: the shortest sideways view, 320 x 198.
	_has(Display.compute_viewport(1280.0, 800.0, 1.0, true), 320.0, 198.0, 4.0, "1280 x 800 @ 1")

func _has(v: Display.SvViewport, width: float, height: float, scale: float, at: String) -> void:
	check(v.width == width and v.height == height and v.scale == scale, "%s: got %s x %s at %s" % [at, v.width, v.height, v.scale])

func test_keeps_the_sizes_the_checks_run_at() -> void:
	# The harness and the screenshots (scripts/harness.mjs, scripts/screenshot.mjs), a Pixel 7 sideways.
	_has(Display.compute_viewport(400.0, 860.0, 1.0), 200.0, 430.0, 2.0, "400 x 860 @ 1")
	_has(Display.compute_viewport(400.0, 860.0, 2.0), 200.0, 430.0, 4.0, "400 x 860 @ 2")
	_has(Display.compute_viewport(860.0, 400.0, 2.0, true), 430.0, 200.0, 4.0, "860 x 400 @ 2 sideways")
	_has(Display.compute_viewport(1024.0, 768.0, 2.0, true), 341.0, 211.0, 6.0, "1024 x 768 @ 2 sideways")
	_has(Display.compute_viewport(915.0, 412.0, 2.625, true), 480.0, 216.0, 5.0, "915 x 412 @ 2.625 sideways")

func test_viewport_grid_matches_the_ts() -> void:
	var rows: Variant = Fixtures.load("viewport/grid")
	check(rows != null, "fixture viewport/grid")
	if rows == null:
		return
	check((rows as Array).size() > 4000, "%d rows" % (rows as Array).size())
	for row: Array in rows:
		var w: float = Fixtures.num(row[0])
		var h: float = Fixtures.num(row[1])
		var dpr: float = Fixtures.num(row[2])
		var landscape: bool = row[3]
		var v: Display.SvViewport = Display.compute_viewport(w, h, dpr, landscape)
		var got: Array[float] = [v.width, v.height, v.scale, v.css_left, v.css_top, v.css_width, v.css_height]
		for k: int in got.size():
			_same(got[k], Fixtures.num(row[4 + k]), "%s x %s @ %s %s field %d" % [w, h, dpr, landscape, k])
	_report("the viewport grid")

## Not in the TS test: the small helpers (the TS's isLandscape; safeAreaInsets reads nothing headless).
func test_is_landscape_and_the_safe_area() -> void:
	check(Display.is_landscape(430.0, 200.0), "wider than tall")
	check(not Display.is_landscape(200.0, 430.0), "taller than wide")
	check(not Display.is_landscape(300.0, 300.0), "square")
	var ins: Display.Insets = Display.safe_area_insets()
	check(ins.top >= 0.0 and ins.right >= 0.0 and ins.bottom >= 0.0 and ins.left >= 0.0, "insets are never negative")
	var saved: int = Display.touch_override
	Display.touch_override = 1
	check(Display.touch_screen(), "the override says touch")
	Display.touch_override = 0
	check(not Display.touch_screen(), "the override says no touch")
	Display.touch_override = saved

# --- describe('camera') --------------------------------------------------------------------------------------------

func test_clamps_to_bounds_and_centers_small_maps() -> void:
	check_eq(Camera.clamp_axis(0, 0, 1000, 200), 100.0)
	check_eq(Camera.clamp_axis(990, 0, 1000, 200), 900.0)
	check_eq(Camera.clamp_axis(500, 0, 100, 200), 50.0)
	# A reach past the low end: the view may start `reach` before min, never past max; a span that
	# fits with it is centred with it.
	check_eq(Camera.clamp_axis(0, 0, 1000, 200, 50), 50.0)
	check_eq(Camera.clamp_axis(990, 0, 1000, 200, 50), 900.0)
	check_eq(Camera.clamp_axis(500, 0, 100, 200, 50), 25.0)
	check_eq(Camera.clamp_axis(500, 0, 180, 200, 50), 80.0)

## The view's edges at the camera's stops: up-left and down-right ([left, top, right, bottom]).
func _stops(bounds: Depth.Rect, w: float, h: float, reach: Camera.TopReach = Camera.NO_TOP_REACH) -> Array[float]:
	var c: Camera = Camera.new()
	c.bounds = bounds
	c.top_reach = reach
	c.set_view(w, h)
	c.snap_to(-1e6, -1e6)
	var top: Depth.Rect = c.view_rect()
	c.snap_to(1e6, 1e6)
	var bottom: Depth.Rect = c.view_rect()
	return [top.x, top.y, bottom.x + bottom.w, bottom.y + bottom.h]

func test_goes_past_the_top_of_its_bounds_by_its_reach_upright_and_sideways_and_nowhere_else() -> void:
	# (a story stage's: the HUD's band and a margin)
	var bounds: Depth.Rect = Depth.Rect.new(0, 0, 2000, 2000)
	var m: float = Config.CAMERA.BOUNDS_MARGIN
	var story: Camera.TopReach = Camera.TopReach.new(Config.CAMERA.STORY_TOP_REACH, Config.CAMERA.LANDSCAPE_STORY_TOP_REACH)
	check_eq(_stops(bounds, 200, 430), [-m, -m, 2000 + m, 2000 + m] as Array[float])
	check_eq(_stops(bounds, 200, 430, story), [-m, -m - Config.CAMERA.STORY_TOP_REACH, 2000 + m, 2000 + m] as Array[float])
	check_eq(_stops(bounds, 430, 200, story), [-m, -m - Config.CAMERA.LANDSCAPE_STORY_TOP_REACH, 2000 + m, 2000 + m] as Array[float])
	# The reach is the band the story HUD covers along the top of the view (where the goal pointer
	# counts a target as under it) and a margin: what the camera stopped at before shows below it.
	check_eq(Config.CAMERA.STORY_TOP_REACH, Config.STORY.GOAL_POINTER.VISIBLE_TOP + m)
	check_eq(Config.CAMERA.LANDSCAPE_STORY_TOP_REACH, Config.STORY.GOAL_POINTER.LANDSCAPE_VISIBLE_TOP + m)

func test_follows_its_target_with_lag() -> void:
	SvRandom.seed(1)
	var c: Camera = Camera.new()
	c.set_view(200, 400)
	c.snap_to(0, 0)
	for k: int in 10:
		c.update(1.0 / 60.0, 100, 0, 0, 0)
	check(c.x > 10.0, "x %s > 10" % c.x)
	check(c.x < 100.0, "x %s < 100" % c.x)
	for k: int in 600:
		c.update(1.0 / 60.0, 100, 0, 0, 0)
	# Within the handheld sway amplitude.
	check(absf(c.x - 100.0) <= Config.CAMERA.SWAY_AMPLITUDE + 0.01, "x %s settles within the sway" % c.x)

## Where the camera settles relative to a still target, moving one way (sway averaged out).
func _lead(vx: float, vy: float) -> SvProjection.Vec2:
	var c: Camera = Camera.new()
	c.set_view(200, 430)
	c.snap_to(0, 0)
	var sx: float = 0.0
	var sy: float = 0.0
	for k: int in 1200:
		c.update(1.0 / 60.0, 0, 0, vx, vy)
		if k >= 600:
			sx += c.x
			sy += c.y - Config.CAMERA.BIAS_Y
	return SvProjection.Vec2.new(sx / 600.0, sy / 600.0)

## toBeCloseTo(expected, 0): |got - expected| < 0.5.
func _close0(got: float, expected: float, msg: String) -> void:
	check(absf(got - expected) < 0.5, "%s: %s is close to %s" % [msg, got, expected])

func test_looks_further_ahead_sideways_than_up_and_down() -> void:
	# (the portrait view is narrow)
	SvRandom.seed(1)
	check(Config.CAMERA.LOOK_AHEAD_X > Config.CAMERA.LOOK_AHEAD_Y, "LOOK_AHEAD_X > LOOK_AHEAD_Y")
	_close0(_lead(1, 0).x, Config.CAMERA.LOOK_AHEAD_X, "right")
	_close0(_lead(-1, 0).x, -Config.CAMERA.LOOK_AHEAD_X, "left")
	_close0(_lead(0, -1).y, -Config.CAMERA.LOOK_AHEAD_Y, "up")
	check(absf(_lead(0, -1).x) < 0.5, "up keeps x")

## How many times a sequence of whole-pixel positions changes direction.
func _reversals(xs: Array[float]) -> int:
	var n: int = 0
	var last: float = 0.0
	for k: int in range(1, xs.size()):
		var d: float = JsMath.sign(xs[k] - xs[k - 1])
		if d == 0.0:
			continue
		if last != 0.0 and d != last:
			n += 1
		last = d
	return n

## A target walking 0.37 px a step (no bounds, no shake): his on-screen x is his rounded
## sprite position minus the rounded view origin.
func _on_screen(anchored: bool) -> Array[float]:
	var c: Camera = Camera.new()
	c.set_view(216, 400)
	c.snap_to(0, 0)
	var xs: Array[float] = []
	var t: float = 0.0
	for k: int in 200:
		t += 0.37
		c.update(1.0 / 60.0, t, 0, 0.37, 0)
		xs.append(JsMath.round(t) - c.view_origin(1, SvProjection.Vec2.new(t, 0.0) if anchored else null).x)
	return xs

func test_rounds_the_view_relative_to_the_followed_character_so_he_stays_still_on_screen() -> void:
	SvRandom.seed(1)
	check(_reversals(_on_screen(true)) <= 2, "anchored: %d reversals" % _reversals(_on_screen(true)))
	check(_reversals(_on_screen(false)) > 10, "unanchored: %d reversals" % _reversals(_on_screen(false)))

func test_rounds_an_axis_held_back_by_the_bounds_on_its_own() -> void:
	SvRandom.seed(1)
	var c: Camera = Camera.new()
	c.set_view(216, 400)
	# A map narrower than the view: x stays centred, y follows freely.
	c.bounds = Depth.Rect.new(0, -5000, 100, 10000)
	c.snap_to(300, 0)
	c.update(1.0 / 60.0, 300.4, 0.4, 1, 0)
	check_eq(c.clamped_x, true)
	check_eq(c.clamped_y, false)
	var anchor: SvProjection.Vec2 = SvProjection.Vec2.new(300.4, 0.4)
	var o: SvProjection.Vec2 = c.view_origin(1, anchor)
	check_bits(o.x, JsMath.round(c.x - 108))
	check_bits(o.y, JsMath.round(anchor.y) + JsMath.round(c.y - 200 - anchor.y))
	# Without an anchor, both axes are rounded on their own, as before.
	var p: SvProjection.Vec2 = c.view_origin(1)
	check_eq([p.x, p.y], [JsMath.round(c.x - 108), JsMath.round(c.y - 200)])

## The camera traces (camera.dump.ts, `traces`): each scenario replayed with the same Rng-drawn script and SvRandom
## seeded as the dump seeded Math.random; per step the fields compared as a trace (README, section 6): the clamps and
## the rounded origins exactly, every other field within 1e-6.
func test_camera_traces_match_the_ts() -> void:
	var layout: Variant = Fixtures.load("camera/traces")
	var values: PackedFloat64Array = Fixtures.doubles("camera/traces.bin")
	if layout == null or values.is_empty():
		check(false, "fixture camera/traces")
		return
	var fields: int = int(layout["fields"])
	var alphas: Array = layout["alphas"]
	var dts: Array[float] = [1.0 / 60.0, 1.0 / 60.0, 1.0 / 60.0, 1.0 / 30.0, 0.25, -1.0]
	var at: int = 0
	var worst: float = 0.0
	var first: String = ""
	var steps: int = 0
	for s: Dictionary in layout["scenarios"]:
		var seed_value: float = s["seed"]
		var rng: Rng = Rng.new(seed_value)
		SvRandom.seed(seed_value)
		var c: Camera = Camera.new()
		c.set_view(s["w"], s["h"])
		if s["bounds"] != null:
			var b: Dictionary = s["bounds"]
			c.bounds = Depth.Rect.new(b["x"], b["y"], b["w"], b["h"])
		c.top_reach = Camera.TopReach.new(s["reach"][0], s["reach"][1]) if s["reach"] != null else Camera.NO_TOP_REACH
		c.snap_to(0, 0)
		var tx: float = 0.0
		var ty: float = 0.0
		var vx: float = 0.0
		var vy: float = 0.0
		for k: int in int(s["steps"]):
			var r: float = rng.next()
			if r < 0.04:
				c.snap_to(tx, ty)
			else:
				if r < 0.12:
					c.shake(rng.next() * 6)
					if s["swap"] and r >= 0.1:
						c.set_view(c.view_h, c.view_w)
				var dt: float = dts[floori(rng.next() * dts.size())]
				if dt < 0.0:
					dt = rng.next() * 0.1
				if rng.next() < 0.06:
					vx = (rng.next() * 2 - 1) * 4
					vy = (rng.next() * 2 - 1) * 4
					if rng.next() < 0.1:
						vy = 0.0
						vx = 0.0
				tx += vx * dt * 60
				ty += vy * dt * 60
				c.update(dt, tx, ty, vx, vy)
			var anchor: SvProjection.Vec2 = SvProjection.Vec2.new(tx + rng.next() - 0.5, ty + rng.next() - 0.5)
			var got: Array[float] = [c.x, c.y, c.prev_x, c.prev_y, 1.0 if c.clamped_x else 0.0, 1.0 if c.clamped_y else 0.0,
				c.shake_x, c.shake_y]
			for a: float in alphas:
				var o: SvProjection.Vec2 = c.view_origin(a)
				var oa: SvProjection.Vec2 = c.view_origin(a, anchor)
				got.append_array([o.x, o.y, oa.x, oa.y])
			var v: Depth.Rect = c.view_rect(24)
			got.append_array([v.x, v.y, v.w, v.h])
			check_eq(got.size(), fields, "fields")
			for f: int in fields:
				var want: float = values[at + f]
				# The clamps (4, 5) and the rounded origins (8 .. 8 + 4 * alphas) are discrete.
				var discrete: bool = f == 4 or f == 5 or (f >= 8 and f < 8 + 4 * alphas.size())
				var diff: float = absf(got[f] - want)
				if not discrete:
					worst = maxf(worst, diff)
				if (discrete and got[f] != want) or (not discrete and not (diff <= 1e-6)):
					if first == "":
						first = "seed %d step %d field %d: got %s, expected %s" % [int(seed_value), k, f, got[f], want]
			at += fields
			steps += 1
	check_eq(at, values.size(), "every value read")
	check(first == "", "the camera traces differ: %s (largest continuous difference %s)" % [first, worst])
	check(steps > 1000, "steps %d" % steps)

# --- describe('rng') -------------------------------------------------------------------------------------------------

func test_is_deterministic() -> void:
	var a: Rng = Rng.new(42)
	var b: Rng = Rng.new(42)
	for k: int in 10:
		check_bits(a.next(), b.next(), "draw %d" % k)
	check_bits(Rng.hash2(3, 4, 5), Rng.hash2(3, 4, 5))
	check(JsNumber.raw(Rng.hash2(3, 4, 5)) != JsNumber.raw(Rng.hash2(4, 3, 5)), "hash2(3, 4, 5) is not hash2(4, 3, 5)")

# --- The fixtures ----------------------------------------------------------------------------------------------------

func test_next_streams_match_the_ts() -> void:
	for s: String in NEXT_SEEDS:
		var c: Variant = _cases("next_seed_" + s)
		if c == null:
			continue
		var seed_value: float = Fixtures.num((c as Dictionary)["seed"])
		var draws: Array = (c as Dictionary)["next"]
		check_eq(draws.size(), 10000, "draws of seed %s" % s)
		var r: Rng = Rng.new(seed_value)
		for k: int in draws.size():
			_same(r.next(), Fixtures.num(draws[k]), "draw %d" % k)
		_report("seed " + s)

func test_seeds_go_through_to_uint32() -> void:
	var c: Variant = _cases("next_seeds")
	if c == null:
		return
	for row: Dictionary in c:
		var seed_value: float = Fixtures.num(row["seed"])
		var r: Rng = Rng.new(seed_value)
		var draws: Array = row["next"]
		for k: int in draws.size():
			_same(r.next(), Fixtures.num(draws[k]), "draw %d" % k)
		_report("seed %s" % JsNumber.bits(seed_value))
	# 0, 2^32 and NaN all become 0, then 0x9e3779b9.
	for alias: float in [0.0, 4294967296.0, NAN, 2654435769.0]:
		check_bits(Rng.new(alias).next(), Rng.new(0.0).next(), "seed %s draws as seed 0x9e3779b9" % JsNumber.bits(alias))

func test_int_range_pick_chance_traces_match_the_ts() -> void:
	for s: String in OPS_SEEDS:
		var rows: Variant = _cases("ops_seed_" + s)
		if rows == null:
			continue
		var head: Array = (rows as Array)[0]
		check_eq(head[0], "seed", "the first row names the seed")
		var r: Rng = Rng.new(Fixtures.num(head[1]))
		var counts: Dictionary[String, int] = {}
		for k: int in range(1, (rows as Array).size()):
			var row: Array = (rows as Array)[k]
			var op: String = row[0]
			counts[op] = counts.get(op, 0) + 1
			var at: String = "seed %s, call %d (%s)" % [s, k, op]
			match op:
				"next":
					_same(r.next(), Fixtures.num(row[1]), at)
				"range":
					_same(r.range(Fixtures.num(row[1]), Fixtures.num(row[2])), Fixtures.num(row[3]), at)
				"int":
					_same(r.int_in(Fixtures.num(row[1]), Fixtures.num(row[2])), Fixtures.num(row[3]), at)
				"pick":
					var items: Array = []
					for i: int in int(row[1]):
						items.append(i)
					var got: Variant = r.pick(items)
					var want: Variant = row[2]
					if want == null:
						check(got == null, "%s: an empty array gives null" % at)
					else:
						check(got != null and int(got) == int(want), "%s: got %s, expected %s" % [at, str(got), str(want)])
				"chance":
					check_eq(r.chance(Fixtures.num(row[1])), bool(row[2]), at)
				_:
					check(false, "%s: unknown call" % at)
		_report("ops of seed " + s)
		for op: String in ["next", "range", "int", "pick", "chance"]:
			check(counts.get(op, 0) > 0, "seed %s: the trace calls %s" % [s, op])

func test_hash2_tables_match_the_ts() -> void:
	for s: String in HASH_SEEDS:
		var rows: Variant = _cases("hash2_seed_" + s)
		if rows == null:
			continue
		check_eq((rows as Array).size(), 129, "rows of seed %s" % s)
		for row: Dictionary in rows:
			var seed_value: float = Fixtures.num(row["seed"])
			var i: float = Fixtures.num(row["i"])
			var h: Array = row["h"]
			for k: int in h.size():
				var j: float = k - 64.0
				var at: String = "hash2(%d, %d, %s)" % [int(i), int(j), s]
				# Seed 0 goes through the default argument, as the dump called it; the explicit 0 is the same.
				if s == "0":
					_same(Rng.hash2(i, j), Fixtures.num(h[k]), at)
					_same(Rng.hash2(i, j, 0.0), Fixtures.num(h[k]), at + " explicit")
				else:
					_same(Rng.hash2(i, j, seed_value), Fixtures.num(h[k]), at)
		_report("hash2, seed " + s)

func test_hash2_odd_inputs_match_the_ts() -> void:
	var rows: Variant = _cases("hash2_odd")
	if rows == null:
		return
	for row: Array in rows:
		var i: float = Fixtures.num(row[0])
		var j: float = Fixtures.num(row[1])
		var seed_value: float = Fixtures.num(row[2])
		_same(Rng.hash2(i, j, seed_value), Fixtures.num(row[3]),
			"hash2(%s, %s, %s)" % [JsNumber.bits(i), JsNumber.bits(j), JsNumber.bits(seed_value)])
	_report("hash2 of odd inputs")
