## Port of src/core/util/color.ts
## Colour helpers: '#rrggbb' strings, Pixi tints, and the software rasteriser's packed ABGR (core/assets/pixelBuffer.ts).
##
## The TS `type Color = number` (a packed ABGR uint32, what `rgba` returns) is an int here, in [0, 2^32): the result of
## bit operations (godot/CLAUDE.md, rule 3). `hex` returns a float, as the TS's `parseInt` does (NaN for a string with
## no hex digit). Every 32-bit operator goes through JsMath (`shl`, `shr`, `ushr`, `i32`, `u32`: JS's ToInt32 of any
## double, NaN and the infinities giving 0), and `parseInt(s, 16)` is `_parse_int_hex`, JS's own rule (Godot's
## `String.hex_to_int` logs an error on a character that is not a hex digit and gives 0, where JS stops there: "1g"
## is 1, "zz" is NaN).
##
## Renamed (GDScript names): `mixHex`, `alphaOf`, `lerpColor` are `mix_hex`, `alpha_of`, `lerp_color`; rgba's
## parameter `hex` is `hex_text` (the static function `hex` has that name); the module's `parseCache` is
## `_parse_cache`; mixHex's closure `ch` is the static `_ch`.
class_name ColorUtil
extends RefCounted

## The key is the TS's `hex + a`: the string with JS's text of the number a (JsNumber.to_str: 255 is "255", 127.5 is
## "127.5"), so two calls whose texts join to the same key share one entry, as in the TS ('#abcde' with 1255 and
## '#abcde1' with 255).
static var _parse_cache: Dictionary[String, int] = {}

## Packs '#rrggbb' (+ alpha 0..255) into the ImageData's native ABGR uint32.
static func rgba(hex_text: String, a: float = 255.0) -> int:
	var key: String = hex_text + JsNumber.to_str(a)
	if _parse_cache.has(key):
		return _parse_cache[key]
	# hex.replace('#', ''): the first '#' only.
	var h: String = hex_text
	var at: int = hex_text.find("#")
	if at >= 0:
		h = hex_text.substr(0, at) + hex_text.substr(at + 1)
	var r: float = _parse_int_hex(h.substr(0, 2))
	var g: float = _parse_int_hex(h.substr(2, 2))
	var b: float = _parse_int_hex(h.substr(4, 2))
	# ((a & 255) << 24) | (b << 16) | (g << 8) | r: int32 values, sign-extended in Godot's int, so | gives the TS's.
	var c: int = JsMath.shl(JsMath.i32(a) & 255, 24) | JsMath.shl(b, 16) | JsMath.shl(g, 8) | JsMath.i32(r)
	var out: int = JsMath.u32(c)
	_parse_cache[key] = out
	return out

const CLEAR: int = 0

## Mixes two '#rrggbb' colors (t = 0 -> a, 1 -> b).
static func mix_hex(a: String, b: String, t: float) -> String:
	var pa: float = _parse_int_hex(a.substr(1))
	var pb: float = _parse_int_hex(b.substr(1))
	var v: int = JsMath.shl(_ch(pa, pb, t, 16), 16) | JsMath.shl(_ch(pa, pb, t, 8), 8) | JsMath.i32(_ch(pa, pb, t, 0))
	# v.toString(16).padStart(6, '0'): a negative v (t outside [0, 1] can make a channel negative) is written "-7f",
	# and padStart puts the zeros in front of the minus ("0000-5"), as JS does.
	var text: String = String.num_int64(v, 16)
	if text.length() < 6:
		text = "0".repeat(6 - text.length()) + text
	return "#" + text

## mixHex's `ch(shift)`: one channel of a and b, mixed and rounded (NaN when t is NaN; past 255 or below 0 when t is
## outside [0, 1]).
static func _ch(pa: float, pb: float, t: float, shift: int) -> float:
	var x: int = JsMath.shr(pa, shift) & 255
	var y: int = JsMath.shr(pb, shift) & 255
	return JsMath.round(x + (y - x) * t)

static func alpha_of(c: float) -> int:
	return JsMath.ushr(c, 24) & 255

## '#rrggbb' as a Pixi colour number.
static func hex(c: String) -> float:
	return _parse_int_hex(c.substr(1))

## Blends two 0xrrggbb tints (t = 0 -> a, 1 -> b).
static func lerp_color(a: float, b: float, t: float) -> int:
	var ar: int = JsMath.shr(a, 16) & 255
	var ag: int = JsMath.shr(a, 8) & 255
	var ab: int = JsMath.i32(a) & 255
	var br: int = JsMath.shr(b, 16) & 255
	var bg: int = JsMath.shr(b, 8) & 255
	var bb: int = JsMath.i32(b) & 255
	return (
		JsMath.shl(JsMath.round(ar + (br - ar) * t), 16) | JsMath.shl(JsMath.round(ag + (bg - ag) * t), 8)
		| JsMath.i32(JsMath.round(ab + (bb - ab) * t))
	)

# --- parseInt(s, 16) (Godot-only: JS's rule, ECMAScript's parseInt with the radix 16) ---------------------------------

## JS's parseInt(s, 16): leading white space skipped (JS's StrWhiteSpaceChar), one '+' or '-', a "0x" or "0X" prefix
## dropped, then the hex digits up to the first other character; NaN when there is none ("", "zz", "0x"), -0 for
## "-0". The value is exact and rounded once to the nearest double, a tie to even (V8's InternalStringToIntDouble for
## a power-of-two radix): up to 15 digits are kept in an int, the rest only as a binary exponent and whether any of
## them is not zero. The game's strings are '#rrggbb' (6 digits, exact); the rest is reached only by malformed input.
static func _parse_int_hex(s: String) -> float:
	var n: int = s.length()
	var k: int = 0
	while k < n and _is_js_space(s.unicode_at(k)):
		k += 1
	var negative: bool = false
	if k < n and (s[k] == "-" or s[k] == "+"):
		negative = s[k] == "-"
		k += 1
	if k + 1 < n and s[k] == "0" and (s[k + 1] == "x" or s[k + 1] == "X"):
		k += 2
	var m: int = 0
	var exponent: int = 0
	var sticky: bool = false
	var digits: int = 0
	while k < n:
		var dv: int = _hex_digit(s.unicode_at(k))
		if dv < 0:
			break
		if m < (1 << 56):
			m = m * 16 + dv
		else:
			exponent += 4
			if dv != 0:
				sticky = true
		digits += 1
		k += 1
	if digits == 0:
		return NAN
	# m to 53 significant bits, the dropped bits (and `sticky`, the digits past m) deciding the rounding.
	var shift: int = 0
	while (m >> shift) >= (1 << 53):
		shift += 1
	if shift > 0:
		var low: int = m & ((1 << shift) - 1)
		var half: int = 1 << (shift - 1)
		m >>= shift
		if low > half or (low == half and (sticky or (m & 1) == 1)):
			m += 1
	var value: float = float(m)
	for _i: int in shift + exponent:
		value *= 2.0
	return -value if negative else value

## A hex digit's value (0-9, a-f, A-F), or -1.
static func _hex_digit(c: int) -> int:
	if c >= 48 and c <= 57:
		return c - 48
	if c >= 97 and c <= 102:
		return c - 87
	if c >= 65 and c <= 70:
		return c - 55
	return -1

## JS's StrWhiteSpaceChar: WhiteSpace (tab, VT, FF, U+FEFF and the Zs spaces) and LineTerminator.
static func _is_js_space(c: int) -> bool:
	return (
		c == 0x09 or c == 0x0B or c == 0x0C or c == 0x20 or c == 0xA0 or c == 0xFEFF or c == 0x0A or c == 0x0D
		or c == 0x2028 or c == 0x2029 or c == 0x1680 or (c >= 0x2000 and c <= 0x200A) or c == 0x202F or c == 0x205F
		or c == 0x3000
	)
