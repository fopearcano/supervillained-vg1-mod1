## Port of src/core/util/rng.ts
## Small deterministic RNG (mulberry32) so levels and decorations are reproducible.
##
## Bit-exact with the TS (godot/tests/unit/test_core.gd, the rng fixtures). The state is kept as an int in [0, 2^32)
## (the TS's `>>> 0` numbers); between the steps of the mix the int32 values the TS holds are kept as their low 32 bits
## in [0, 2^32), which `^`, `|`, `+` and Math.imul treat alike, so every draw has the TS's bits (the arithmetic of the
## proven port, docs/godot-port/reference/mulberry32.gd, with JsMath.imul). Not Math.random: that is SvRandom.
##
## Renamed (GDScript names): `int` (a type name) is `int_in`; the parameters `min`, `max` and `seed` (global functions)
## are `min_value`, `max_value` and `seed_value`; the private `s` is `_s`. `range` keeps its name (a method may share a
## global function's name; only a bare call inside the class would reach the global one).
class_name Rng
extends RefCounted

const M32: int = 0xFFFFFFFF

## The TS's private `s`: the state, in [0, 2^32).
var _s: int

## `seed >>> 0 || 0x9e3779b9`: any number through ToUint32 (a negative or fractional seed, 2^32), and 0 becomes
## 0x9e3779b9.
func _init(seed_value: float) -> void:
	_s = JsMath.u32(seed_value)
	if _s == 0:
		_s = 0x9e3779b9

## Float in [0, 1).
func next() -> float:
	# let t = (this.s = (this.s + 0x6d2b79f5) >>> 0);
	_s = (_s + 0x6d2b79f5) & M32
	var t: int = _s
	# t = Math.imul(t ^ (t >>> 15), t | 1);
	t = JsMath.imul(t ^ (t >> 15), t | 1) & M32
	# t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
	t = (t ^ (t + JsMath.imul(t ^ (t >> 7), t | 61))) & M32
	# return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	return float(t ^ (t >> 14)) / 4294967296.0

## Inside this class it is called as `self.range(...)`: a bare `range(...)` is Godot's global range().
func range(min_value: float, max_value: float) -> float:
	return min_value + (max_value - min_value) * next()

## The TS's `int(min, maxInclusive)`: a whole number as a float (Math.floor of a double).
func int_in(min_value: float, max_inclusive: float) -> float:
	return floorf(self.range(min_value, max_inclusive + 1.0))

## `items[Math.floor(this.next() * items.length)]`; an empty array gives null (the TS's undefined), after its draw.
func pick(items: Array) -> Variant:
	var k: int = floori(next() * items.size())
	if k >= items.size():
		return null
	return items[k]

func chance(p: float) -> bool:
	return next() < p

## Stable hash of two integers (and a seed) to [0, 1). Used for per-tile decoration choices.
static func hash2(i: float, j: float, seed_value: float = 0.0) -> float:
	# let h = Math.imul(i, 374761393) ^ Math.imul(j, 668265263) ^ Math.imul(seed, 2246822519);
	var h: int = JsMath.imul(i, 374761393) ^ JsMath.imul(j, 668265263) ^ JsMath.imul(seed_value, 2246822519)
	# h = Math.imul(h ^ (h >>> 13), 1274126177);
	h = JsMath.imul(h ^ JsMath.ushr(h, 13), 1274126177)
	# h ^= h >>> 16;
	h ^= JsMath.ushr(h, 16)
	# return (h >>> 0) / 4294967296;
	return float(JsMath.u32(h)) / 4294967296.0
