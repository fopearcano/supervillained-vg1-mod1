extends RefCounted
## mulberry32, bit-exact with the TS game's core/util/rng.ts (ints kept in [0, 2^32)).

const M32 := 0xFFFFFFFF
var s: int

func _init(seed_v: int) -> void:
	s = seed_v & M32
	if s == 0:
		s = 0x9e3779b9

static func imul(a: int, b: int) -> int:
	a &= M32
	b &= M32
	return (a * (b & 0xFFFF) + (((a * (b >> 16)) & 0xFFFF) << 16)) & M32

func next_u32() -> int:
	s = (s + 0x6d2b79f5) & M32
	var t := s
	t = imul(t ^ (t >> 15), t | 1)
	t = (t ^ ((t + imul(t ^ (t >> 7), t | 61)) & M32)) & M32
	return (t ^ (t >> 14)) & M32

func next() -> float:
	return float(next_u32()) / 4294967296.0

static func hash2(i: int, j: int, seed_v: int = 0) -> float:
	var h := imul(i, 374761393) ^ imul(j, 668265263) ^ imul(seed_v, 2246822519)
	h = imul(h ^ (h >> 13), 1274126177)
	h ^= h >> 16
	return float(h & M32) / 4294967296.0
