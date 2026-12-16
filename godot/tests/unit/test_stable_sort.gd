extends TestCase
## StableSort (godot/src/port/stable_sort.gd) against the sort fixtures (scripts/godot/dump/sort.dump.ts): arrays of
## every length from 0 to 300 sorted in the harness's Chromium by V8's Array.prototype.sort with consistent
## comparators (numbers ascending and descending, records by a key with many ties), the same orders here; an empty
## array, a comparator giving NaN or 0 (everything stays in place), special values (-0, the infinities, the extreme
## doubles); and the time of 10,000 elements (printed, for
## docs/godot-port/STATUS.md).

class Rec extends RefCounted:
	var k: float
	var i: int

	func _init(p_k: float, p_i: int) -> void:
		k = p_k
		i = p_i

func _rows(name: String) -> Array:
	var rows: Variant = Fixtures.load("sort/" + name)
	check(rows is Array and (rows as Array).size() > 0, "fixture sort/%s" % name)
	return rows if rows is Array else []

static func _values(c: Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for v: Variant in c[1]:
		out.append(Fixtures.num(v))
	return out

static func _order(c: Array) -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array()
	for v: Variant in c[2]:
		out.append(int(v))
	return out

## The order StableSort gives the case's values under its comparator, as indices (what the dump recorded).
static func _sorted_order(cmp_name: String, vals: PackedFloat64Array) -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array()
	if cmp_name == "key":
		var recs: Array = []
		for i: int in vals.size():
			recs.append(Rec.new(vals[i], i))
		StableSort.sort(recs, func(a: Rec, b: Rec) -> float: return a.k - b.k)
		for r: Rec in recs:
			out.append(r.i)
		return out
	var idx: Array = []
	for i: int in vals.size():
		idx.append(i)
	if cmp_name == "asc":
		StableSort.sort(idx, func(p: int, q: int) -> float: return vals[p] - vals[q])
	else:
		StableSort.sort(idx, func(p: int, q: int) -> float: return vals[q] - vals[p])
	for i: int in idx:
		out.append(i)
	return out

func _check_orders(name: String) -> void:
	var n: int = 0
	for c: Array in _rows(name):
		var vals: PackedFloat64Array = _values(c)
		var want: PackedInt64Array = _order(c)
		var cmp_name: String = str(c[0])
		var got: PackedInt64Array = _sorted_order(cmp_name, vals)
		check(got == want, "%s (%s), %d elements: got %s, want %s" % [name, cmp_name, vals.size(), got, want])
		if cmp_name != "key":
			# The numbers themselves, sorted as the TS sorts a number array: the values in V8's order.
			var arr: Array = Array(vals)
			if cmp_name == "asc":
				StableSort.sort(arr, func(a: float, b: float) -> float: return a - b)
			else:
				StableSort.sort(arr, func(a: float, b: float) -> float: return b - a)
			for j: int in arr.size():
				check_bits(float(arr[j]), vals[want[j]], "%s, %d elements, at %d" % [name, vals.size(), j])
		n += 1
	print("    sort/%s: %d arrays" % [name, n])

func test_orders_ascending() -> void:
	_check_orders("asc")

func test_orders_descending() -> void:
	_check_orders("desc")

func test_orders_records_by_key_with_ties() -> void:
	_check_orders("key")

func test_orders_special_values() -> void:
	# -0 beside 0, the infinities (Infinity - Infinity is NaN: a tie), the largest and smallest doubles, repeats.
	_check_orders("special")

func test_empty_and_single() -> void:
	var cmp: Callable = func(a: float, b: float) -> float: return a - b
	var empty: Array = []
	check(is_same(StableSort.sort(empty, cmp), empty), "returns the same array")
	check(empty.is_empty(), "empty stays empty")
	var one: Array = [3.5]
	check(is_same(StableSort.sort(one, cmp), one), "returns the same array (one element)")
	check_eq(one, [3.5])
	var typed: Array[float] = [3.0, 1.0, 2.0]
	StableSort.sort(typed, cmp)
	check_eq(typed, [1.0, 2.0, 3.0] as Array[float], "a typed array, in place")

func test_nan_or_zero_comparator_keeps_order() -> void:
	# JS reads a comparator's NaN (and 0, -0) as "equal": a stable sort leaves everything where it is.
	# -0 made at run time: GDScript merges the literals 0.0 and -0.0 of one function into one constant (godot/CLAUDE.md,
	# rule 3), which made this list [NAN, 0.0, 0.0].
	for result: float in [NAN, 0.0, JsNumber.from_bits("d:8000000000000000")]:
		var arr: Array = []
		for i: int in 300:
			arr.append((i * 7919) % 301)
		var before: Array = arr.duplicate()
		var got: Array = StableSort.sort(arr, func(_a: Variant, _b: Variant) -> float: return result)
		check(is_same(got, arr), "returns the same array")
		check_eq(arr, before, "comparator giving %s" % JsNumber.bits(result))
	# An int comparator works too (a TS comparator may give integers).
	var ints: Array = [5, 3, 9, 1]
	StableSort.sort(ints, func(a: int, b: int) -> int: return a - b)
	check_eq(ints, [1, 3, 5, 9], "int comparator")

func test_ten_thousand_elements_timed() -> void:
	var rows: Array = _rows("big")
	if rows.size() < 2:
		return
	# 10,000 random numbers, ascending.
	var c: Array = rows[0]
	var vals: PackedFloat64Array = _values(c)
	var want: PackedInt64Array = _order(c)
	var arr: Array = Array(vals)
	var t0: int = Time.get_ticks_usec()
	StableSort.sort(arr, func(a: float, b: float) -> float: return a - b)
	var t_nums: float = (Time.get_ticks_usec() - t0) / 1000.0
	check_eq(arr.size(), 10000)
	for j: int in arr.size():
		if JsNumber.raw(float(arr[j])) != JsNumber.raw(vals[want[j]]):
			check_bits(float(arr[j]), vals[want[j]], "10,000 numbers, at %d" % j)
			break
	# 10,000 records by a key from 0 to 99 (about a hundred ties each): stability shows in the indices.
	c = rows[1]
	vals = _values(c)
	want = _order(c)
	var recs: Array = []
	for i: int in vals.size():
		recs.append(Rec.new(vals[i], i))
	t0 = Time.get_ticks_usec()
	StableSort.sort(recs, func(a: Rec, b: Rec) -> float: return a.k - b.k)
	var t_recs: float = (Time.get_ticks_usec() - t0) / 1000.0
	var got: PackedInt64Array = PackedInt64Array()
	for r: Rec in recs:
		got.append(r.i)
	check(got == want, "10,000 records with ties: the order V8 gave")
	print("    StableSort: 10,000 numbers %.1f ms, 10,000 records with ties %.1f ms" % [t_nums, t_recs])
