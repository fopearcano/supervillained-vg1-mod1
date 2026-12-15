extends TestCase
## SvRandom (godot/src/port/sv_random.gd), the stream standing for every Math.random() of the TS, against the
## harness's own generator (scripts/godot/dump/sv_random.dump.ts copies it verbatim from harnessInit in
## scripts/harness.mjs and runs it in the harness's Chromium): 10,000 draws for the seeds 0, 1, 7, 42 and 2^32-1 and
## 100 for seeds through ToUint32, exact (check_bits); the draw counter (`__harness.draws`); a seed of 0 staying 0
## (unlike Rng); seed_from_args (the automation's --seed). SvRandom is global: each test seeds it, and the last one
## leaves it seeded with 1 (the automation's default).

const SEEDS: PackedStringArray = ["0", "1", "7", "42", "4294967295"]

func _stream(name: String) -> Dictionary:
	var data: Variant = Fixtures.load("sv_random/" + name)
	check(data is Dictionary, "fixture sv_random/%s" % name)
	return data if data is Dictionary else {}

## Draws `want.size()` numbers from SvRandom (already seeded) and compares them; reports the first that differs.
func _check_draws(want: Array, what: String) -> void:
	var misses: int = 0
	var first: String = ""
	for k: int in want.size():
		var got: float = SvRandom.random()
		var expected: float = Fixtures.num(want[k])
		if JsNumber.raw(got) != JsNumber.raw(expected):
			misses += 1
			if first == "":
				first = "draw %d: got %s, expected %s" % [k, JsNumber.bits(got), JsNumber.bits(expected)]
	check(misses == 0, "%s: %d draws differ, the first %s" % [what, misses, first])

func test_streams_match_the_harness() -> void:
	for s: String in SEEDS:
		var c: Dictionary = _stream("stream_seed_" + s)
		if c.is_empty():
			continue
		var want: Array = c["next"]
		check_eq(want.size(), 10000, "draws of seed " + s)
		SvRandom.seed(Fixtures.num(c["seed"]))
		_check_draws(want, "seed " + s)
		# __harness.draws counted the same draws.
		check_eq(SvRandom.draws, int(c["draws"]), "draws counted, seed " + s)

func test_seeds_go_through_to_uint32() -> void:
	var rows: Variant = Fixtures.load("sv_random/stream_seeds")
	check(rows is Array and (rows as Array).size() > 0, "fixture sv_random/stream_seeds")
	if not rows is Array:
		return
	for row: Dictionary in rows:
		var seed_value: float = Fixtures.num(row["seed"])
		SvRandom.seed(seed_value)
		_check_draws(row["next"], "seed %s" % JsNumber.bits(seed_value))
		check_eq(SvRandom.draws, int(row["draws"]), "draws counted, seed %s" % JsNumber.bits(seed_value))

func test_draws_counts_every_draw_and_restarts_with_a_seed() -> void:
	SvRandom.seed(5)
	check_eq(SvRandom.draws, 0, "a fresh stream")
	for k: int in 3:
		check(SvRandom.random() < 1.0, "draw %d" % k)
	check_eq(SvRandom.draws, 3, "three draws")
	SvRandom.seed(5)
	check_eq(SvRandom.draws, 0, "seeded again")

func test_a_seed_of_0_stays_0_unlike_rng() -> void:
	SvRandom.seed(0)
	var first: float = SvRandom.random()
	var c: Dictionary = _stream("stream_seed_0")
	if not c.is_empty():
		check_bits(first, Fixtures.num((c["next"] as Array)[0]), "the harness's seed 0")
	# Rng turns 0 into 0x9e3779b9; the harness keeps 0.
	check(JsNumber.raw(first) != JsNumber.raw(Rng.new(0).next()), "SvRandom seed 0 is not Rng(0)")
	SvRandom.seed(0x9e3779b9)
	check_bits(SvRandom.random(), Rng.new(0).next(), "SvRandom seed 0x9e3779b9 is Rng(0)")
	# Any other seed: the same generator as Rng's, draw for draw.
	for s: float in [1.0, 42.0, 4294967295.0, -12345.0]:
		SvRandom.seed(s)
		var r: Rng = Rng.new(s)
		var same: bool = true
		for k: int in 1000:
			same = same and JsNumber.raw(SvRandom.random()) == JsNumber.raw(r.next())
		check(same, "SvRandom seed %s draws as Rng(%s)" % [str(s), str(s)])

## The first draw after seed_from_args(args), and the draw count before it.
func _first_after(args: PackedStringArray) -> float:
	SvRandom.seed_from_args(args)
	check_eq(SvRandom.draws, 0, "a fresh stream after %s" % str(args))
	return SvRandom.random()

func _first_of(s: float) -> float:
	SvRandom.seed(s)
	return SvRandom.random()

func test_seed_from_args() -> void:
	var one: float = _first_of(1)
	var c: Dictionary = _stream("stream_seed_1")
	if not c.is_empty():
		check_bits(one, Fixtures.num((c["next"] as Array)[0]), "the harness's seed 1")
	# No --seed: 1, as scripts/playtest.mjs.
	check_bits(_first_after(PackedStringArray()), one, "no --seed")
	check_bits(_first_after(PackedStringArray(["--runner=smoke", "--story=3.2"])), one, "other arguments only")
	check_bits(_first_after(PackedStringArray(["--seed=42"])), _first_of(42), "--seed=42")
	check_bits(_first_after(PackedStringArray(["--seed", "7"])), _first_of(7), "--seed 7")
	check_bits(_first_after(PackedStringArray(["--seed=7", "--out=x", "--seed=42"])), _first_of(42), "the last --seed wins")
	check_bits(_first_after(PackedStringArray(["--seed=4294967295"])), _first_of(4294967295.0), "--seed=2^32-1")
	# Number(text) >>> 0: -1 is 2^32-1, 2^32 is 0, junk and blank are 0, hexadecimal is read.
	check_bits(_first_after(PackedStringArray(["--seed=-1"])), _first_of(4294967295.0), "--seed=-1")
	check_bits(_first_after(PackedStringArray(["--seed=4294967296"])), _first_of(0), "--seed=2^32")
	check_bits(_first_after(PackedStringArray(["--seed=abc"])), _first_of(0), "--seed=abc")
	check_bits(_first_after(PackedStringArray(["--seed="])), _first_of(0), "--seed=")
	check_bits(_first_after(PackedStringArray(["--seed=0x10"])), _first_of(16), "--seed=0x10")
	check_bits(_first_after(PackedStringArray(["--seed=3.7"])), _first_of(3), "--seed=3.7")
	# A last --seed with no value: playtest.mjs reads "true", NaN, 0.
	check_bits(_first_after(PackedStringArray(["--seed=7", "--seed"])), _first_of(0), "a bare last --seed")
	# Long texts, as JS's Number(text) >>> 0 (values from Node), and no error logged (to_int/hex_to_int past 64 bits).
	var long_seeds: Dictionary[String, float] = {
		"99999999999999999999": 1661992960.0, "12345678901234567": 1567312776.0,
		"-12345678901234567": 2727654520.0, "123456789012345678": 2788225872.0,
		"0x123456789ABCDEF01": 2882400256.0, "0x1FFFFFFFFFFFFFFFFF": 0.0, "0x00000000000000000000ab": 171.0,
		# 2^64 + 2^11, a tie, rounds to even (2^64); one more rounds up (2^64 + 2^12); 2^64 + 3 * 2^11 up to even.
		"0x10000000000000800": 0.0, "0x10000000000000801": 4096.0, "0x10000000000001800": 8192.0,
		".5": 0.0, "5.": 5.0, "1E3": 1000.0, "-0x10": 0.0,
	}
	for text: String in long_seeds:
		check_eq(float(JsMath.u32(SvRandom._number(text))), long_seeds[text], "Number(\"%s\") >>> 0" % text)
		check_bits(_first_after(PackedStringArray(["--seed=" + text])), _first_of(long_seeds[text]), "--seed=" + text)
	# --seed=off: the clock; a fresh stream all the same.
	var off: float = _first_after(PackedStringArray(["--seed=off"]))
	check(off >= 0.0 and off < 1.0, "--seed=off draws in [0, 1)")
	check_eq(SvRandom.draws, 1, "--seed=off counts from 0")
	SvRandom.seed(1)

func test_an_unseeded_stream_seeds_itself_at_its_first_draw() -> void:
	# The private flag is reset here only to stand for a run that never seeded (no automation).
	SvRandom._seeded = false
	var x: float = SvRandom.random()
	check(x >= 0.0 and x < 1.0, "a draw in [0, 1)")
	check(SvRandom._seeded, "seeded by the clock")
	check_eq(SvRandom.draws, 1, "the draw counted from the clock's seed")
	SvRandom.seed(1)
