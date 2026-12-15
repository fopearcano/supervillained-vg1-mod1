extends TestCase
## Port of tests/core.test.ts: for now its describe('rng') (Rng and hash2, godot/src/core/util/rng.gd), plus the rng
## fixtures (scripts/godot/dump/rng.dump.ts, computed in the harness's Chromium), all exact (check_bits): 10,000
## draws for each of nine seeds (zero, negative and fractional among them), 100 for more seeds through ToUint32, mixed
## traces of next, range, int, pick and chance, and hash2 over i, j in -64..64 for four seeds and odd inputs.
## Coming with their phases: describe('fixed timestep') and describe('viewport') in phase 02 (loop.gd, display.gd),
## describe('camera') in phase 04 (camera.gd).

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
