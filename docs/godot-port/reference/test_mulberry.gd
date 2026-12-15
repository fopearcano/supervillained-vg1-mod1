extends TestCase
## The GDScript port of the TS mulberry32 must give the same numbers (tests/mulberry_expected.json,
## made by node from the TS algorithm).

const Mulberry := preload("res://src/mulberry32.gd")

func test_matches_typescript() -> void:
	var exp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/mulberry_expected.json"))
	for seed_s in ["1", "42", "3735928559", "0"]:
		var r := Mulberry.new(int(seed_s))
		var fold := 0
		var first: Array = []
		for k in 100000:
			var v := r.next_u32()
			if k < 3:
				first.append(float(v) / 4294967296.0)
			fold = (Mulberry.imul(fold, 31) + v) & 0xFFFFFFFF
		check_eq(fold, int(exp[seed_s]["fold"]), "fold seed " + seed_s)
		for k in 3:
			# Godot's decimal parser (JSON, to_float) is not correctly rounded: 1 ulp off at times.
			check_near(first[k], float(exp[seed_s]["first"][k]), 1e-15, "value %d seed %s" % [k, seed_s])
	var h: Array = exp["hash"]
	check_near(Mulberry.hash2(3, 7), float(h[0]), 1e-15, "hash2 a")
	check_near(Mulberry.hash2(-5, 12, 99), float(h[1]), 1e-15, "hash2 b")
	check_near(Mulberry.hash2(1000, 2000, 123456), float(h[2]), 1e-15, "hash2 c")
