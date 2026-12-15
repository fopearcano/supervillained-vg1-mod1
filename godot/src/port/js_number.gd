class_name JsNumber
extends RefCounted
## JavaScript's number text, where the TS shows a number as text, and the "d:" bits helpers of the fixtures
## (docs/godot-port/README.md, D8; phases/01-foundations.md, "Outputs").
##
## The d: helpers write a double as its IEEE-754 bits, "d:<16 hex digits>", and read it back, through one reused
## byte buffer: the fixtures hold their doubles so (Godot's decimal parser is not correctly rounded).

## The bytes every conversion goes through (little-endian: the low word at 0, the high word at 4).
static var _buf: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])

## x's bits as "d:<16 hex digits>" (the high word first, as the TS dumps write them).
static func bits(x: float) -> String:
	_buf.encode_double(0, x)
	return "d:%08x%08x" % [_buf.decode_u32(4), _buf.decode_u32(0)]

## The double whose bits "d:<16 hex digits>" names; logs an error and gives NAN for anything else.
static func from_bits(s: String) -> float:
	if s.length() != 18 or not s.begins_with("d:") or not s.substr(2).is_valid_hex_number(false):
		push_error("JsNumber.from_bits: not d:<16 hex digits>: %s" % s)
		return NAN
	_buf.encode_u32(4, s.substr(2, 8).hex_to_int())
	_buf.encode_u32(0, s.substr(10, 8).hex_to_int())
	return _buf.decode_double(0)

## x's bits as a signed 64-bit integer.
static func raw(x: float) -> int:
	_buf.encode_double(0, x)
	return _buf.decode_s64(0)

## How many doubles lie between a and b (0 when equal, -0 and 0 included); the largest int when either is NaN
## (unless both are) or when the distance does not fit.
static func ulps(a: float, b: float) -> int:
	const BIG: int = 0x7FFFFFFFFFFFFFFF
	if is_nan(a) or is_nan(b):
		return 0 if is_nan(a) and is_nan(b) else BIG
	var ia: int = _ordered(a)
	var ib: int = _ordered(b)
	if (ia >= 0) == (ib >= 0):
		return absi(ia - ib)
	var pa: int = absi(ia)
	var pb: int = absi(ib)
	return BIG if pa > BIG - pb else pa + pb

## The bits as an integer that orders like the doubles (negative doubles below zero, -0 at 0).
static func _ordered(x: float) -> int:
	var i: int = raw(x)
	return -(i & 0x7FFFFFFFFFFFFFFF) if i < 0 else i
