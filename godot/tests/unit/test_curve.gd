## Port of tests/curve.test.ts
extends TestCase
## Every it() of tests/curve.test.ts, then the curve fixtures (scripts/godot/dump/curve.dump.ts, computed in the
## harness's Chromium): curveFor over every view size 192..642 x 198..575 for each shape of Config.WORLD_CURVE (as
## FNV-1a hashes of the kx, ky bytes), explicit curveFor cases, curveDrop / unbendY samples and curveReach over sizes
## and lifts. curve.ts is + - * / and sqrt only, so every value is compared bit for bit.
## (toBeCloseTo(x, 9) is |a - b| < 5e-10, toBeCloseTo(x, 6) is < 5e-7: check_abs.)

## A dome shape of the test's own (the TS object literals { RADIUS_X, RADIUS_Y }): curve_for reads the two members.
class Shape extends RefCounted:
	var RADIUS_X: float
	var RADIUS_Y: float

	func _init(p_radius_x: float, p_radius_y: float) -> void:
		RADIUS_X = p_radius_x
		RADIUS_Y = p_radius_y

static var SHAPE: Shape = Shape.new(520.0, 2600.0)
const TILT: float = 0.866

const FNV_BASIS: int = 0x811c9dc5

# --- describe('curved world') ---------------------------------------------------------------------------------------

func test_the_flat_curve_changes_nothing() -> void:
	check_eq(SvCurve.is_flat(SvCurve.FLAT_CURVE), true)
	check_bits(SvCurve.curve_drop(SvCurve.FLAT_CURVE, 100.0, -180.0), 0.0)
	check_bits(SvCurve.unbend_y(SvCurve.FLAT_CURVE, 100.0, -180.0), -180.0)
	check_bits(SvCurve.curve_reach(SvCurve.FLAT_CURVE, 216.0, 400.0), 0.0)

func test_is_flat_at_the_centre_and_sinks_faster_towards_the_edges() -> void:
	var c: SvCurve.Bend = SvCurve.curve_for(SHAPE, TILT, 0.8, 216.0, 400.0)
	check_bits(SvCurve.curve_drop(c, 0.0, 0.0), 0.0)
	var d1: float = SvCurve.curve_drop(c, 0.0, -50.0)
	var d2: float = SvCurve.curve_drop(c, 0.0, -100.0)
	var d3: float = SvCurve.curve_drop(c, 0.0, -150.0)
	check(d1 > 0.0, "d1 > 0")
	# Quadratic: each step down from the centre sinks more than the one before.
	check(d3 - d2 > d2 - d1, "d3 - d2 > d2 - d1")
	check(SvCurve.curve_drop(c, 108.0, 0.0) > SvCurve.curve_drop(c, 54.0, 0.0), "drop(108, 0) > drop(54, 0)")
	check_abs(SvCurve.curve_drop(c, -108.0, 30.0), SvCurve.curve_drop(c, 108.0, 30.0), 5e-10)

func test_unbend_y_inverts_the_drop_on_the_whole_view() -> void:
	var c: SvCurve.Bend = SvCurve.curve_for(Shape.new(300.0, 1500.0), TILT, 0.8, 216.0, 400.0)
	var x: float = -108.0
	while x <= 108.0:
		var y: float = -260.0
		while y <= 200.0:
			var shown: float = y + SvCurve.curve_drop(c, x, y)
			check_abs(SvCurve.unbend_y(c, x, shown), y, 5e-7, "x %s y %s" % [x, y])
			y += 23.0
		x += 27.0

func test_keeps_the_top_corners_of_a_tall_view_short_of_the_horizon() -> void:
	var limit: float = 0.8
	for wh: Array in [[216.0, 400.0], [192.0, 457.0], [270.0, 435.0], [180.0, 640.0]]:
		var w: float = wh[0]
		var h: float = wh[1]
		var c: SvCurve.Bend = SvCurve.curve_for(Shape.new(120.0, 300.0), TILT, limit, w, h)
		var reach: float = h / 2.0 + c.kx * ((w / 2.0) * (w / 2.0))
		check(1.0 - 4.0 * c.ky * reach >= 1.0 - limit - 1e-12, "%s x %s: 1 - 4·ky·reach" % [w, h])
		var corner: float = SvCurve.unbend_y(c, w / 2.0, -h / 2.0)
		var middle: float = SvCurve.unbend_y(c, 0.0, -h / 2.0)
		check(not is_inf(corner) and not is_nan(corner), "%s x %s: the corner is finite" % [w, h])
		check(not is_inf(middle) and not is_nan(middle), "%s x %s: the top's middle is finite" % [w, h])

func test_what_lies_past_the_horizon_stays_out_of_view_never_folds_back_into_it() -> void:
	var c: SvCurve.Bend = SvCurve.curve_for(Shape.new(280.0, 1500.0), TILT, 0.8, 216.0, 400.0)
	var last: float = INF
	var y: float = 0.0
	while y >= -6000.0:
		var shown: float = y + SvCurve.curve_drop(c, 0.0, y)
		# Further up the stage is always further up the screen...
		check(shown <= last + 1e-9, "y %s: shown %s, last %s" % [y, shown, last])
		last = shown
		y -= 50.0
	# ...and the far stage is above the view's top edge.
	check(-6000.0 + SvCurve.curve_drop(c, 0.0, -6000.0) < -200.0, "the far stage is above the view")

func test_above_the_horizon_there_is_nothing() -> void:
	var c: SvCurve.Bend = SvCurve.Bend.new(0.0, 0.01)
	check(is_nan(SvCurve.unbend_y(c, 0.0, -40.0)), "unbendY above the horizon is NaN")

func test_reach_says_how_far_above_the_view_the_top_corners_pull_the_ground_from() -> void:
	var w: float = 216.0
	var h: float = 400.0
	var c: SvCurve.Bend = SvCurve.curve_for(SHAPE, TILT, 0.8, w, h)
	var reach: float = SvCurve.curve_reach(c, w, h)
	check(reach > 0.0, "reach > 0")
	# What the top corner shows was drawn within `reach` px above the view: the ground drawn
	# `reach` px above it is shown at (or above) the top edge.
	var y: float = -h / 2.0 - reach
	check(y + SvCurve.curve_drop(c, w / 2.0, y) <= -h / 2.0 + 1e-9, "the ground reach px above shows at the top edge")
	# The top corners pull from further than the middle of the top edge.
	check(reach >= -SvCurve.unbend_y(c, 0.0, -h / 2.0) - h / 2.0, "the corners pull from further than the middle")

# --- Port-only: the TS constants' Godot forms -------------------------------------------------------------------------

## A dome whose drop is its point, to see which one was asked.
class Asked extends SvCurve.CurvedGround:
	func drop_at(x: float, y: float) -> float:
		return x * 10000.0 + y

## Godot-only: what lies off a side of the view is looked for by the drop at that side, at its own height.
func test_the_drop_to_look_for_something_off_a_side_is_that_side_s() -> void:
	var g: Asked = Asked.new()
	var view: Depth.Rect = Depth.Rect.new(100, 200, 50, 80)
	for q: Array in [[120, 230, 120, 230, "inside: its own"], [100, 280, 100, 280, "on its corner"], [90, 230, 100, 230, "off the left"],
			[900, 230, 150, 230, "off the right"], [120, -50, 120, -50, "over the top: its own"], [120, 999, 120, 999, "under it: its own"], [-900, -900, 100, -900, "past a corner"]]:
		check_bits(g.drop_near(q[0], q[1], view), g.drop_at(q[2], q[3]), q[4])
	check_bits(SvCurve.FLAT_GROUND.drop_near(5000, -5000, view), 0, "flat: none")

func test_flat_ground_and_the_config_shapes() -> void:
	# FLAT_GROUND: the flat stage moves nothing.
	check_bits(SvCurve.FLAT_GROUND.drop_at(123.5, -40.0), 0.0)
	check_bits(SvCurve.FLAT_CURVE.kx, 0.0)
	check_bits(SvCurve.FLAT_CURVE.ky, 0.0)
	# The generated Config.WORLD_CURVE.CURVED (an inner class) serves as a shape like the test's own object.
	var a: SvCurve.Bend = SvCurve.curve_for(Config.WORLD_CURVE.CURVED, TILT, 0.8, 216.0, 400.0)
	var b: SvCurve.Bend = SvCurve.curve_for(SHAPE, TILT, 0.8, 216.0, 400.0)
	check_bits(a.kx, b.kx, "kx")
	check_bits(a.ky, b.ky, "ky")
	check(a.kx > 0.0 and a.ky > 0.0, "the CURVED shape was read")

# --- The fixtures ---------------------------------------------------------------------------------------------------

func _rows(fixture_name: String) -> Array:
	var rows: Variant = Fixtures.load("curve/" + fixture_name)
	check(rows is Array and (rows as Array).size() > 0, "fixture curve/%s" % fixture_name)
	return rows if rows is Array else []

## The shapes of Config.WORLD_CURVE by name (its constants that hold RADIUS_X).
static func _config_shapes() -> Dictionary:
	var out: Dictionary = {}
	var consts: Dictionary = (Config.WORLD_CURVE as GDScript).get_script_constant_map()
	for k: Variant in consts:
		var v: Variant = consts[k]
		if v is GDScript and (v as GDScript).get_script_constant_map().has("RADIUS_X"):
			out[String(k)] = v
	return out

## FNV-1a (32 bits) over bytes, continuing from `h` (FNV_BASIS to start): _lib.ts's fnv1a.
static func _fnv(h: int, bytes: PackedByteArray) -> int:
	var out: int = h
	for b: int in bytes:
		out = ((out ^ b) * 0x01000193) & 0xFFFFFFFF
	return out

func test_fixture_grid() -> void:
	var shapes: Dictionary = _config_shapes()
	var cases: Array = _rows("grid")
	var names: Array[String] = []
	for g: Dictionary in cases:
		names.append(g["shape"])
	var expected_names: Array[String] = []
	for k: String in shapes:
		expected_names.append(k)
	expected_names.sort()
	var got_names: Array[String] = names.duplicate()
	got_names.sort()
	check_eq(got_names, expected_names, "the dump covers every shape of Config.WORLD_CURVE")
	for g: Dictionary in cases:
		var shape_name: String = g["shape"]
		if not shapes.has(shape_name):
			continue
		var shape: Object = shapes[shape_name]
		check_bits(shape.RADIUS_X, Fixtures.num(g["radiusX"]), shape_name + " RADIUS_X")
		check_bits(shape.RADIUS_Y, Fixtures.num(g["radiusY"]), shape_name + " RADIUS_Y")
		check_bits(Config.WORLD_CURVE.TILT, Fixtures.num(g["tilt"]), "TILT")
		check_bits(Config.WORLD_CURVE.HORIZON_LIMIT, Fixtures.num(g["limit"]), "HORIZON_LIMIT")
		var w0: int = int(g["w"][0])
		var w1: int = int(g["w"][1])
		var h0: int = int(g["h"][0])
		var h1: int = int(g["h"][1])
		var nh: int = h1 - h0 + 1
		check_eq(int(g["count"]), (w1 - w0 + 1) * nh, shape_name + " count")
		var row: PackedFloat64Array = PackedFloat64Array()
		row.resize(2 * nh)
		var row_bytes: Array[PackedByteArray] = []
		var full: int = FNV_BASIS
		for w: int in range(w0, w1 + 1):
			for k: int in nh:
				var c: SvCurve.Bend = SvCurve.curve_for(shape, Config.WORLD_CURVE.TILT, Config.WORLD_CURVE.HORIZON_LIMIT,
					float(w), float(h0 + k))
				row[2 * k] = c.kx
				row[2 * k + 1] = c.ky
			var bytes: PackedByteArray = row.to_byte_array()
			row_bytes.append(bytes)
			full = _fnv(full, bytes)
		if full == int(g["hash"]):
			continue
		# The whole shape differs: name the first width whose row does, and its first size.
		check_eq(full, int(g["hash"]), shape_name + " hash of every size")
		var rows: Array = g["rows"]
		for i: int in row_bytes.size():
			if _fnv(FNV_BASIS, row_bytes[i]) != int(rows[i]):
				failures.append("%s: %s: the first width that differs is %d" % [current, shape_name, w0 + i])
				break

func test_fixture_curve_for() -> void:
	var shapes: Dictionary = _config_shapes()
	for r: Array in _rows("curve_for"):
		var shape: Object
		var label: String
		if r[0] is String:
			label = r[0]
			check(shapes.has(label), "shape %s in Config.WORLD_CURVE" % label)
			if not shapes.has(label):
				continue
			shape = shapes[label]
		else:
			shape = Shape.new(r[0][0], r[0][1])
			label = "[%s, %s]" % [JsNumber.bits(r[0][0]), JsNumber.bits(r[0][1])]
		var c: SvCurve.Bend = SvCurve.curve_for(shape, r[1], r[2], r[3], r[4])
		var msg: String = "curveFor(%s, %s, %s, %s, %s)" % [label, JsNumber.bits(r[1]), JsNumber.bits(r[2]),
			JsNumber.bits(r[3]), JsNumber.bits(r[4])]
		check_bits(c.kx, Fixtures.num(r[5]), msg + ".kx")
		check_bits(c.ky, Fixtures.num(r[6]), msg + ".ky")

func test_fixture_drop() -> void:
	for r: Array in _rows("drop"):
		var c: SvCurve.Bend = SvCurve.Bend.new(r[0], r[1])
		var x: float = r[2]
		var y: float = r[3]
		var msg: String = "(%s, %s) at (%s, %s)" % [JsNumber.bits(c.kx), JsNumber.bits(c.ky), JsNumber.bits(x), JsNumber.bits(y)]
		var dy: float = SvCurve.curve_drop(c, x, y)
		check_bits(dy, Fixtures.num(r[4]), "curveDrop " + msg)
		check_bits(SvCurve.unbend_y(c, x, y), Fixtures.num(r[5]), "unbendY " + msg)
		check_bits(SvCurve.unbend_y(c, x, y + dy), Fixtures.num(r[6]), "unbendY of the drop " + msg)

func test_fixture_reach() -> void:
	for r: Array in _rows("reach"):
		var c: SvCurve.Bend = SvCurve.Bend.new(r[0], r[1])
		var w: float = r[2]
		var h: float = r[3]
		var got: float
		if r[4] == null:
			got = SvCurve.curve_reach(c, w, h)
		else:
			got = SvCurve.curve_reach(c, w, h, r[4])
		var msg: String = "curveReach((%s, %s), %s, %s, %s)" % [JsNumber.bits(c.kx), JsNumber.bits(c.ky), JsNumber.bits(w),
			JsNumber.bits(h), "default" if r[4] == null else JsNumber.bits(r[4])]
		check_bits(got, Fixtures.num(r[5]), msg)
