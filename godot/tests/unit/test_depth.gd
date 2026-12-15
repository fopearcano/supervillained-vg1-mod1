## Port of tests/depth.test.ts
extends TestCase
## Every it() of tests/depth.test.ts, then the depth fixtures (scripts/godot/dump/depth.dump.ts, computed in the
## harness's Chromium): sortByDepth's id orders over seeded random sets without near ties, compareDepth's results (the
## tolerance's edges among them) bit for bit, rectsOverlap / overlapWidth and occludes tables.

static func obj(id: int, gx: float, gy: float, depth_bias: float = 0.0) -> Depth.Sortable:
	return Depth.Sortable.new(gx, gy, depth_bias, id)

static func rect(x: float, y: float, w: float, h: float) -> Depth.Rect:
	return Depth.Rect.new(x, y, w, h)

static func ids(items: Array) -> Array[int]:
	var out: Array[int] = []
	for o: Depth.Sortable in items:
		out.append(o.id)
	return out

# --- describe('depth sorting') --------------------------------------------------------------------------------------

func test_sorts_back_to_front_by_gx_plus_gy() -> void:
	var items: Array = [obj(1, 5, 5), obj(2, 1, 1), obj(3, 3, 2)]
	check_eq(ids(Depth.sort_by_depth(items)), [2, 3, 1] as Array[int])

func test_breaks_ties_by_gx_then_by_id_stable() -> void:
	var a: Depth.Sortable = obj(7, 2, 3)
	var b: Depth.Sortable = obj(4, 3, 2)
	var c: Depth.Sortable = obj(9, 3, 2)
	check_eq(ids(Depth.sort_by_depth([c, a, b])), [7, 4, 9] as Array[int])
	check(Depth.compare_depth(b, c) < 0.0, "compareDepth(b, c) < 0")
	check(Depth.compare_depth(c, b) > 0.0, "compareDepth(c, b) > 0")

func test_uses_the_depth_bias() -> void:
	check(Depth.compare_depth(obj(1, 2, 2, 0.1), obj(2, 2, 2)) > 0.0, "bias 0.1 goes after")

func test_a_tree_in_front_of_the_dog_occludes_it_only_when_their_sprites_overlap() -> void:
	var dog: Depth.Sortable = obj(1, 4.4, 4.4)
	var tree: Depth.Sortable = obj(2, 5.5, 5.5)
	var dog_rect: Depth.Rect = rect(-15, -32, 30, 35)
	var tree_rect: Depth.Rect = rect(-20, -50, 40, 60)
	check_eq(Depth.occludes(tree, tree_rect, dog, dog_rect), true)
	check_eq(Depth.occludes(tree, rect(200, tree_rect.y, tree_rect.w, tree_rect.h), dog, dog_rect), false)
	var behind_tree: Depth.Sortable = obj(3, 2, 2)
	check_eq(Depth.occludes(behind_tree, tree_rect, dog, dog_rect), false)

func test_measures_how_much_of_one_rectangles_width_another_covers() -> void:
	var dog: Depth.Rect = rect(0, 0, 30, 35)
	check_bits(Depth.overlap_width(rect(28, -100, 16, 200), dog), 2.0)
	check_bits(Depth.overlap_width(rect(8, -100, 16, 200), dog), 16.0)
	check_bits(Depth.overlap_width(rect(40, 0, 16, 200), dog), 0.0)

# --- The fixtures ---------------------------------------------------------------------------------------------------

func _rows(name: String) -> Array:
	var rows: Variant = Fixtures.load("depth/" + name)
	check(rows is Array and (rows as Array).size() > 0, "fixture depth/%s" % name)
	return rows if rows is Array else []

## A fixture's Sortable, [gx, gy, depthBias, id].
static func _obj(v: Array) -> Depth.Sortable:
	return Depth.Sortable.new(Fixtures.num(v[0]), Fixtures.num(v[1]), Fixtures.num(v[2]), int(v[3]))

## A fixture's Rect, [x, y, w, h].
static func _rect(v: Array) -> Depth.Rect:
	return Depth.Rect.new(Fixtures.num(v[0]), Fixtures.num(v[1]), Fixtures.num(v[2]), Fixtures.num(v[3]))

static func _s(o: Depth.Sortable) -> String:
	return "{%s, %s, %s, %d}" % [JsNumber.bits(o.gx), JsNumber.bits(o.gy), JsNumber.bits(o.depth_bias), o.id]

func test_eps_is_js_one_millionth() -> void:
	# 1e-6 as JS reads it (Godot's float parser is not correctly rounded for every literal).
	check_bits(Depth.EPS, JsNumber.from_bits("d:3eb0c6f7a0b5ed8d"))

func test_fixture_orders() -> void:
	var n: int = 0
	for c: Array in _rows("orders"):
		var items: Array = []
		for v: Array in c[0]:
			items.append(_obj(v))
		var want: Array[int] = []
		for v: Variant in c[1]:
			want.append(int(v))
		check_eq(ids(Depth.sort_by_depth(items)), want, "a set of %d" % items.size())
		n += 1
	print("    depth/orders: %d sets" % n)

func test_fixture_compare() -> void:
	for c: Array in _rows("compare"):
		var a: Depth.Sortable = _obj(c[0])
		var b: Depth.Sortable = _obj(c[1])
		check_bits(Depth.compare_depth(a, b), Fixtures.num(c[2]), "compareDepth(%s, %s)" % [_s(a), _s(b)])

func test_fixture_rects() -> void:
	for c: Array in _rows("rects"):
		var a: Depth.Rect = _rect(c[0])
		var b: Depth.Rect = _rect(c[1])
		var at: String = "%s, %s" % [str(c[0]), str(c[1])]
		check_eq(Depth.rects_overlap(a, b), bool(c[2]), "rectsOverlap(%s)" % at)
		check_bits(Depth.overlap_width(a, b), Fixtures.num(c[3]), "overlapWidth(%s)" % at)

func test_fixture_occludes() -> void:
	for c: Array in _rows("occludes"):
		var front: Depth.Sortable = _obj(c[0])
		var subject: Depth.Sortable = _obj(c[2])
		check_eq(Depth.occludes(front, _rect(c[1]), subject, _rect(c[3])), bool(c[4]),
			"occludes(%s, %s, %s, %s)" % [_s(front), str(c[1]), _s(subject), str(c[3])])
