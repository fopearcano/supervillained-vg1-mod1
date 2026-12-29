class_name JsNumber
extends RefCounted
## JavaScript's number text, where the TS shows a number as text, and the "d:" bits helpers of the fixtures
## (docs/godot-port/README.md, D8; phases/01-foundations.md, "Outputs").
##
## `to_str(x)` is String(x) for the few places the TS shows a non-integer as text: NaN, the infinities, -0 and the
## integers as JS writes them; otherwise Godot's String.num(|x|, p) for p = 1, 2, ... decimals, the first text that
## reads back to |x|'s own bits. The read-back is `parse_decimal`, never Godot's parser (not correctly rounded): the
## digits as an integer m and their decimals d, then one IEEE division m / 10^d of exact values, which is the correctly
## rounded value of the text (Clinger's fast path), for up to 15 significant digits. Past them, the 17-significant-digit
## text, which identifies x (JS would write 16 where 16 suffice: only float noise needs so many, and the game shows such
## values nowhere: they live in saves, which go through JSON). Outside 1e-6 <= |x| < 1e21 (JS's exponent forms) it logs
## an error and gives the 17-digit text: the game shows no such value.
## `parse_decimal(text)` is Number(text) for such a text, and for toFixed's (`+x.toFixed(2)` is
## `JsNumber.parse_decimal(JsMath.to_fixed(x, 2))`: its padding zeros do not count).
##
## The d: helpers write a double as its IEEE-754 bits, "d:<16 hex digits>", and read it back, through one reused
## byte buffer: the fixtures hold their doubles so (Godot's decimal parser is not correctly rounded).

## 2^53, from an integer literal (exact; a float literal of 16 digits or more may be misread by Godot's parser).
const TWO53: float = 9007199254740992

## 10^k for k = 0..22, each exact (built by multiplying by 10).
static var _pow10: PackedFloat64Array = _powers_of_ten()

static func _powers_of_ten() -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	var p: float = 1.0
	for k: int in 23:
		out.append(p)
		p *= 10.0
	return out

## String(x) (see above).
static func to_str(x: float) -> String:
	if is_nan(x):
		return "NaN"
	if is_inf(x):
		return "Infinity" if x > 0.0 else "-Infinity"
	if x == 0.0:
		return "0"
	var ax: float = absf(x)
	var minus: String = "-" if x < 0.0 else ""
	if ax < 1e21 and ax == floorf(ax):
		return minus + _integer_text(ax)
	if ax < 1e-6 or ax >= 1e21:
		push_error("JsNumber.to_str: %s needs JS's exponent form, which the port does not write" % _digits17(ax))
		return minus + _digits17(ax)
	for p: int in range(1, 40):
		var t: String = String.num(ax, p)
		if _significant(t) > 15:
			break
		if parse_decimal(t) == ax:
			return minus + t
	return minus + _digits17(ax)

## An integer below 1e21 as JS writes it: its digits below 2^53; above, the fewest significant digits (up to 16) that
## read back to it, padded with zeros (2^60 is "1152921504606847000"), else its 17 digits.
static func _integer_text(ax: float) -> String:
	if ax < TWO53:
		return str(int(ax))
	var exact: String = JsMath._exact_fixed(ax, 0)
	# Up to 16 digits a head is below 2^53 (or one carry above), so the fast path reads it back exactly.
	for k: int in range(1, mini(17, exact.length())):
		var head: String = _round_head(exact, k)
		var zeros: int = exact.length() - k
		if _integer_reads_back(exact, head, k, ax):
			return head + "0".repeat(zeros)
	if exact.length() <= 17:
		return exact
	return _round_head(exact, 17) + "0".repeat(exact.length() - 17)

## Whether head + zeros (head: the first k of the digits `exact` of ax, an integer in [2^53, 1e21), rounded) reads back
## to ax. A head up to 2^53: head * 10^zeros, one IEEE product of exact values, correctly rounded (Clinger's fast path).
## A larger head (16 digits, so at most 5 zeros): the exact distance d to ax, in integers, against ax's gap to its
## neighbours: |d| below half the gap, or at half with ax's mantissa even (a tie reads to the even one); below a power of
## two the gap is half as wide.
static func _integer_reads_back(exact: String, head: String, k: int, ax: float) -> bool:
	var zeros: int = exact.length() - k
	if int(head) <= 9007199254740992:
		return zeros <= 22 and _value(int(head), zeros) == ax
	if zeros > 5:
		return false
	var d: int = (int(head) - int(exact.substr(0, k))) * int(_pow10[zeros]) - int(exact.substr(k))
	var r: int = raw(ax)
	var ulp: int = 1 << (((r >> 52) & 0x7FF) - 1075)
	var twice: int = 2 * absi(d)
	if d < 0 and (r & 0xFFFFFFFFFFFFF) == 0:
		twice *= 2
	return twice < ulp or (twice == ulp and (r & 1) == 0)

## An integer's first k digits, rounded (half up) by the digits after them (one more digit when 9s carry over).
static func _round_head(digits: String, k: int) -> String:
	if digits.length() <= k:
		return digits
	var head: String = digits.substr(0, k)
	return JsMath._raise_last(head) if int(digits[k]) >= 5 else head

## The text of x with 17 significant digits (trailing zeros dropped), which identifies x.
static func _digits17(ax: float) -> String:
	if ax >= 1.0:
		if ax >= 1e16:
			var exact: String = JsMath._exact_fixed(ax, 0)
			return _round_head(exact, 17) + "0".repeat(exact.length() - 17)
		var whole: int = str(int(ax)).length()
		return JsMath._exact_fixed(ax, 17 - whole).rstrip("0").trim_suffix(".")
	# Below 1: the zeros after the point do not count.
	var zeros: int = 0
	var y: float = ax
	while y < 0.1 and zeros < 400:
		y *= 10.0
		zeros += 1
	return JsMath._exact_fixed(ax, mini(17 + zeros, 32)).rstrip("0").trim_suffix(".")

## How many significant digits a decimal text has (leading zeros apart; trailing zeros after the point count).
static func _significant(t: String) -> int:
	var n: int = 0
	var started: bool = false
	for c: String in t:
		if c == "." or c == "-":
			continue
		if c != "0":
			started = true
		if started:
			n += 1
	return n

## Number(text) for a plain decimal text ("-"? digits, "."? digits) whose digits, leading and trailing zeros apart, are
## an integer m up to 2^53 (15 significant digits always are) times 10^e with |e| <= 22: exact (Clinger's fast path;
## the zeros toFixed pads with, as in "123456789012.0000", go into e). Logs an error for anything else and gives
## Godot's own reading.
static func parse_decimal(text: String) -> float:
	var t: String = text
	var neg: bool = t.begins_with("-")
	if neg:
		t = t.substr(1)
	var dot: int = t.find(".")
	var digits: String = t if dot < 0 else t.substr(0, dot) + t.substr(dot + 1)
	var e: int = 0 if dot < 0 else -(t.length() - dot - 1)
	var m: String = digits.lstrip("0")
	while m.ends_with("0"):
		m = m.substr(0, m.length() - 1)
		e += 1
	if digits.is_empty() or not _all_digits(digits) or m.length() > 16 or (m.length() == 16 and int(m) > 9007199254740992) or (not m.is_empty() and absi(e) > 22):
		push_error("JsNumber.parse_decimal: not a plain decimal of up to 15 significant digits, read exactly: %s" % text)
		return text.to_float()
	var v: float = 0.0 if m.is_empty() else _value(int(m), e)
	return -v if neg else v

## Whether every character of s is a decimal digit.
static func _all_digits(s: String) -> bool:
	for c: String in s:
		if c < "0" or c > "9":
			return false
	return true

## m * 10^e for an integer m below 2^53 and |e| <= 22: one IEEE operation on exact values, correctly rounded.
static func _value(m: int, e: int) -> float:
	return float(m) * _pow10[e] if e >= 0 else float(m) / _pow10[-e]

## The bytes every conversion goes through (little-endian: the low word at 0, the high word at 4).
static var _buf: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])

## x's bits as "d:<16 hex digits>" (the high word first, as the TS dumps write them).
static func bits(x: float) -> String:
	_buf.encode_double(0, x)
	return "d:%08x%08x" % [_buf.decode_u32(4), _buf.decode_u32(0)]

## The double whose bits "d:<16 hex digits>" names; logs an error and gives NAN for anything else.
static func from_bits(s: String) -> float:
	if s.length() != 18 or not s.begins_with("d:") or not _all_hex(s.substr(2)):
		push_error("JsNumber.from_bits: not d:<16 hex digits>: %s" % s)
		return NAN
	_buf.encode_u32(4, s.substr(2, 8).hex_to_int())
	_buf.encode_u32(0, s.substr(10, 8).hex_to_int())
	return _buf.decode_double(0)

## Whether every character of s is a hex digit (no sign: is_valid_hex_number takes a "-" or "+").
static func _all_hex(s: String) -> bool:
	for c: String in s:
		if not ((c >= "0" and c <= "9") or (c >= "a" and c <= "f") or (c >= "A" and c <= "F")):
			return false
	return true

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
