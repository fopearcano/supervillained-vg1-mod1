class_name SvRandom
extends RefCounted
## The one global random stream: `SvRandom.random()` stands for every `Math.random()` of the TS (godot/CLAUDE.md,
## rule 4), at the same place and in the same order, cosmetic draws included (a particle's draw moves the next cat's).
## Never Godot's randf(), randi() or RandomNumberGenerator in game code; a seeded `new Rng(seed)` is `Rng.new(seed)`.
##
## The generator is the harness's (scripts/harness.mjs, `harnessInit`: the seeded Math.random every TS check, trace
## and playtest runs with), so a Godot run seeded like a TS run draws the same numbers: mulberry32 whose state starts
## at `s >>> 0` (a seed of 0 stays 0, unlike Rng, which turns 0 into 0x9e3779b9), each draw
## `a = (a + 0x6d2b79f5) | 0`, then the mix, `/ 4294967296`. The state is kept as an int in [0, 2^32) (the int32 the
## harness holds, as its low 32 bits: `^`, `|`, `+` and Math.imul treat them alike), so every draw has the harness's
## bits (godot/tests/unit/test_sv_random.gd, the fixtures of scripts/godot/dump/sv_random.dump.ts).
##
## `draws` counts the draws since the stream was seeded, like `__harness.draws` (the traces' `draws` field).
## Under automation the stream is seeded from the command line (`seed_from_args`: `--seed=N`, `--seed=off` for the
## clock, 1 by default, as scripts/playtest.mjs); otherwise it seeds itself from the clock at its first draw (the
## browser's Math.random is unseeded).

const M32: int = 0xFFFFFFFF

## How many draws since the stream was seeded (`__harness.draws`).
static var draws: int = 0

## The harness's `a`, in [0, 2^32).
static var _a: int = 0
## Whether a seed (or the clock) started the stream; the first draw without one seeds from the clock.
static var _seeded: bool = false

## Starts a fresh stream from `s` (`a = seed >>> 0`: any number through ToUint32, 0 stays 0); `draws` restarts at 0.
## Always called as `SvRandom.seed(...)`, here too: a bare `seed(...)` is Godot's own global seed() (the lint refuses it).
static func seed(s: float) -> void:
	_a = JsMath.u32(s)
	_seeded = true
	draws = 0

## Math.random(): a float in [0, 1).
static func random() -> float:
	if not _seeded:
		_seed_from_clock()
	# H.draws++;
	draws += 1
	# a = (a + 0x6d2b79f5) | 0;
	_a = (_a + 0x6d2b79f5) & M32
	# let t = Math.imul(a ^ (a >>> 15), 1 | a);
	var t: int = JsMath.imul(_a ^ (_a >> 15), 1 | _a) & M32
	# t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
	t = ((t + JsMath.imul(t ^ (t >> 7), 61 | t)) ^ t) & M32
	# return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	return float(t ^ (t >> 14)) / 4294967296.0

## Seeds the stream from the command line, as scripts/playtest.mjs reads its `--seed`: `--seed=N` (or `--seed N`)
## seeds `Number(N) >>> 0`, `--seed=off` seeds from the clock (the TS keeps the browser's own Math.random), no `--seed`
## seeds 1. The last `--seed` given wins.
static func seed_from_args(args: PackedStringArray) -> void:
	var value: String = "1"
	for k: int in args.size():
		var arg: String = args[k]
		if arg.begins_with("--seed="):
			value = arg.substr(7)
		elif arg == "--seed":
			# A last `--seed` with no value: playtest.mjs reads it as "true", Number("true") is NaN, seed 0.
			value = args[k + 1] if k + 1 < args.size() else "true"
	if value == "off":
		_seed_from_clock()
	else:
		SvRandom.seed(_number(value))

## JS's Number(text) for a seed: blank is 0, a decimal or 0x hexadecimal number its value, anything else NaN (which
## `>>> 0` makes 0). Correctly rounded like JS's for decimal integers up to 18 digits and any 0x number (Godot's
## to_int and hex_to_int log an error past 64 bits, so longer texts are not given to them); a longer decimal text or a
## fraction goes through Godot's to_float, which may be an ulp off past 15 significant digits (no seed is written so).
static func _number(text: String) -> float:
	var t: String = text.strip_edges()
	if t.is_empty():
		return 0.0
	if t.is_valid_int():
		var digits: int = t.length() - (1 if t.begins_with("-") or t.begins_with("+") else 0)
		if digits <= 18:
			# An int64, then one correctly rounded conversion: JS's Number of the text.
			return float(t.to_int())
		return t.to_float()
	if t.is_valid_float():
		return t.to_float()
	if (t.begins_with("0x") or t.begins_with("0X")) and t.substr(2).is_valid_hex_number(false):
		var hex: String = t.substr(2).lstrip("0")
		if hex.length() <= 15:
			return float(hex.hex_to_int()) if not hex.is_empty() else 0.0
		# The top 15 digits (60 bits) exactly, the rest as a sticky bit below the 53 kept (so a tie rounds as JS's
		# single rounding of the whole value), then scaled by 16 per digit dropped (exact: a power of two).
		var top: int = ("0" + hex.substr(0, 15)).hex_to_int()
		if not hex.substr(15).lstrip("0").is_empty():
			top |= 1
		var x: float = float(top)
		for _k: int in hex.length() - 15:
			x *= 16.0
		return x
	return NAN

## A seed from the clock (milliseconds since 1970 mixed with the microseconds since the engine started).
static func _seed_from_clock() -> void:
	SvRandom.seed(float((int(Time.get_unix_time_from_system() * 1000.0) ^ Time.get_ticks_usec()) & M32))
