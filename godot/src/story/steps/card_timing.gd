## Port of src/story/steps/cardTiming.ts
## How long a card stays up, and whether it shows TAP (pure: godot/tests/unit/test_cards.gd).
##
## (A module with no class: `class_name CardTiming`, its function static. The TS interface CardTiming (named like the
## module) is the inner class `CardTiming.Timing` (`seconds`: a float, or null for the TS undefined; `show_tap`).
## Renamed (GDScript names): `cardTiming` is the static `CardTiming.card_timing`; `showTap` is `show_tap`. The text's
## length is counted in characters (Godot's code points; JS counts UTF-16 units: the same for every card text, none
## lies outside the Basic Multilingual Plane), and `trim()` is `_js_trim`: JS's white space and line terminators.)
class_name CardTiming
extends RefCounted


## The TS interface CardTiming.
class Timing extends RefCounted:
	## Seconds before the card closes by itself (a float; null: it waits for a tap).
	var seconds: Variant
	## The blinking TAP under the card.
	var show_tap: bool

	func _init(p_seconds: Variant = null, p_show_tap: bool = true) -> void:
		seconds = p_seconds
		show_tap = p_show_tap


## A card's timing from what it says and the `seconds` its script asked for (a float or null). An untimed card waits
## for a tap, as before. A timed card of STORY.CARD_READ.MIN_CHARS or more that would close before
## it can be read is lengthened to its reading time, with TAP shown (a tap still closes it); if
## that time is over TAP_ABOVE seconds, it waits for a tap instead. Short cards keep their time.
static func card_timing(big: String, small: String, seconds: Variant) -> Timing:
	if seconds == null:
		return Timing.new(null, true)
	const R := Config.STORY.CARD_READ
	var n: float = CardTiming._js_trim("%s %s" % [big, small]).length()
	var need: float = R.BASE + n / R.CPS
	if n < R.MIN_CHARS or need <= float(seconds):
		return Timing.new(float(seconds), false)
	if need > R.TAP_ABOVE:
		return Timing.new(null, true)
	return Timing.new(need, true)


## JS's String.prototype.trim: white space (tab, vertical tab, form feed, space, no-break space, the BOM, the Unicode
## space separators) and line terminators (LF, CR, U+2028, U+2029) off both ends. Godot's strip_edges also takes the
## other control characters.
static func _js_trim(s: String) -> String:
	var a: int = 0
	var b: int = s.length()
	while a < b and CardTiming._js_space(s.unicode_at(a)):
		a += 1
	while b > a and CardTiming._js_space(s.unicode_at(b - 1)):
		b -= 1
	return s.substr(a, b - a)


static func _js_space(c: int) -> bool:
	return (c == 0x09 or c == 0x0A or c == 0x0B or c == 0x0C or c == 0x0D or c == 0x20 or c == 0xA0 or c == 0x1680
		or (c >= 0x2000 and c <= 0x200A) or c == 0x2028 or c == 0x2029 or c == 0x202F or c == 0x205F or c == 0x3000
		or c == 0xFEFF)
