## Port of src/ui/text/format.ts
## How numbers and times read on screen (pure).
##
## Number text is JS's String(x) (JsNumber.to_str: integers, NaN, the infinities), `padStart` is `_pad_start`.
## `formatSavedAt` reads a time as JS's Date does, its algorithms written out (ECMAScript, "Date Objects": TimeClip,
## Day, YearFromTime, MonthFromTime, DateFromTime, HourFromTime, MinFromTime: exact on every time a Date holds) in local
## time: the time plus the time zone's offset. JS takes the offset the zone had at that time; Godot gives only the
## system's offset now (Time.get_time_zone_from_system), used for every time, so a time saved on the other side of a
## summer-time change reads an hour off (docs/BACKLOG.md). `time_zone_bias` stands in for the system's offset in the
## tests (the fixtures come from the harness's Chromium, which runs in UTC). Lengths are GDScript's (code points; JS
## counts UTF-16 units: the same for the game's text, plain ASCII).
##
## Renamed: `fitLine` returns a Dictionary `{"text", "letter_spacing"}` (the TS `{ text, letterSpacing }`); in
## balancedChars the parameter `max` of `count` is `max_len`, its `len` is `length` (Godot's global functions).
class_name Format
extends RefCounted

## How a level reads in the menus: OFF, 25%, 50%, 70%, 100%. Pure (tested).
static func level_label(level: float) -> String:
	return "OFF" if level < 0.005 else "%s%%" % JsNumber.to_str(JsMath.round(level * 100.0))

## "1H 05M", "12M", "45S".
static func format_play_time(seconds: float) -> String:
	var s: float = JsMath.max(0.0, floorf(seconds))
	var h: float = floorf(s / 3600.0)
	var m: float = floorf(JsMath.rem(s, 3600.0) / 60.0)
	if h > 0.0:
		return "%sH %sM" % [JsNumber.to_str(h), _pad_start(JsNumber.to_str(m), 2, "0")]
	if m > 0.0:
		return "%sM" % JsNumber.to_str(m)
	return "%sS" % JsNumber.to_str(s)

const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

## The local time's offset from UTC in minutes (east positive) used in place of the system's when not NaN (tests).
static var time_zone_bias: float = NAN

## Date.now(): the system clock in ms.
static func now_ms() -> float:
	return floorf(Time.get_unix_time_from_system() * 1000.0)

## "17 NOV 18:52" this year, "17 NOV 2025" before (local time), or "NEVER". Fits the card.
## `ms` is a float or null (the TS's `number | null`).
static func format_saved_at(ms: Variant, now: float = now_ms()) -> String:
	if typeof(ms) == TYPE_NIL:
		return "NEVER"
	var d: float = _local_time(float(ms))
	var day: String = "%s %s" % [JsNumber.to_str(_date_from_time(d)), _month_name(_month_from_time(d))]
	if _year_from_time(d) != _year_from_time(_local_time(now)):
		return "%s %s" % [day, JsNumber.to_str(_year_from_time(d))]
	return "%s %s:%s" % [day, _pad_start(JsNumber.to_str(_hour_from_time(d)), 2, "0"),
		_pad_start(JsNumber.to_str(_min_from_time(d)), 2, "0")]

## A line that must fit one row (the test edition's tag under the title): the first of `lines`
## (longest first) that fits `max_width` px in a monospace font `advance` px wide, with `spacing`
## px between its letters or else none; when none fits, the last one without spacing. Pure (tested).
static func fit_line(lines: Array[String], max_width: float, advance: float, spacing: float) -> Dictionary:
	var width: Callable = func(text: String, gap: float) -> float:
		return text.length() * (advance + gap) - (gap if text.length() > 0 else 0.0)
	var gaps: Array[float] = [0.0]
	if spacing > 0.0:
		gaps = [spacing, 0.0]
	for text: String in lines:
		for gap: float in gaps:
			if float(width.call(text, gap)) <= max_width:
				return {"text": text, "letter_spacing": gap}
	return {"text": lines[lines.size() - 1] if lines.size() > 0 else "", "letter_spacing": 0.0}

## The narrowest line, in characters, that word-wraps `text` (greedy, as PixelText: single spaces,
## '\n' kept, words never cut) into no more lines than `max_chars` does: wrapped there, its lines
## come out even ("READ IT ALOUD" over "AND SEND IT", not "IT" alone under the rest). Pure (tested).
static func balanced_chars(text: String, max_chars: float) -> float:
	var count: Callable = func(max_len: float) -> float:
		var n: float = 0.0
		for para: String in text.split("\n"):
			var lines: float = 1.0
			var length: float = 0.0
			for word: String in para.split(" "):
				if word.length() == 0:
					continue
				if length > 0.0 and length + 1.0 + word.length() > max_len:
					lines += 1.0
					length = word.length()
				else:
					length += (1.0 if length > 0.0 else 0.0) + word.length()
			n += lines
		return n
	var target: float = count.call(max_chars)
	# Math.max(0, ...text.split(/\s+/).map((w) => w.length)): the longest run without white space.
	var longest: float = 0.0
	var run: float = 0.0
	for ch: String in text:
		if JsJson.is_space(ch):
			run = 0.0
		else:
			run += 1.0
			longest = maxf(longest, run)
	var c: float = maxf(1.0, longest)
	while c < max_chars:
		if float(count.call(c)) <= target:
			return c
		c += 1.0
	return max_chars

## String.prototype.padStart(n, fill) for a one-character fill.
static func _pad_start(s: String, n: int, fill: String) -> String:
	return fill.repeat(n - s.length()) + s if s.length() < n else s

# --- JS's Date, in local time (ECMAScript, "Date Objects") ---------------------------------------------------------------

const MS_PER_DAY: float = 86400000.0
## 8.64e15, TimeClip's limit (an integer constant: exact).
const MAX_TIME: float = 8640000000000000

## new Date(ms)'s time value (TimeClip: NaN past 8.64e15, else the integer part, -0 as 0) in local time; NaN stays.
static func _local_time(ms: float) -> float:
	if not is_finite(ms) or absf(ms) > MAX_TIME:
		return NAN
	var t: float = JsMath.trunc(ms) + 0.0
	var bias: float = time_zone_bias if not is_nan(time_zone_bias) else float(Time.get_time_zone_from_system()["bias"])
	return t + bias * 60000.0

static func _day(t: float) -> float:
	return floorf(t / MS_PER_DAY)

static func _days_in_year(y: float) -> float:
	if JsMath.rem(y, 4.0) != 0.0:
		return 365.0
	if JsMath.rem(y, 100.0) != 0.0:
		return 366.0
	if JsMath.rem(y, 400.0) != 0.0:
		return 365.0
	return 366.0

static func _day_from_year(y: float) -> float:
	return 365.0 * (y - 1970.0) + floorf((y - 1969.0) / 4.0) - floorf((y - 1901.0) / 100.0) + floorf((y - 1601.0) / 400.0)

static func _year_from_time(t: float) -> float:
	if is_nan(t):
		return NAN
	var y: float = floorf(_day(t) / 365.2425) + 1970.0
	while _day_from_year(y) * MS_PER_DAY > t:
		y -= 1.0
	while _day_from_year(y + 1.0) * MS_PER_DAY <= t:
		y += 1.0
	return y

## The day within its year (0-based).
static func _day_within_year(t: float) -> float:
	return _day(t) - _day_from_year(_year_from_time(t))

## The 0-based month (NaN for NaN).
static func _month_from_time(t: float) -> float:
	if is_nan(t):
		return NAN
	var d: float = _day_within_year(t)
	var leap: float = 1.0 if _days_in_year(_year_from_time(t)) == 366.0 else 0.0
	var ends: Array[float] = [31.0, 59.0 + leap, 90.0 + leap, 120.0 + leap, 151.0 + leap, 181.0 + leap, 212.0 + leap,
		243.0 + leap, 273.0 + leap, 304.0 + leap, 334.0 + leap, 365.0 + leap]
	for k: int in ends.size():
		if d < ends[k]:
			return float(k)
	return 11.0

## The 1-based day of the month (NaN for NaN).
static func _date_from_time(t: float) -> float:
	if is_nan(t):
		return NAN
	var d: float = _day_within_year(t)
	var leap: float = 1.0 if _days_in_year(_year_from_time(t)) == 366.0 else 0.0
	var starts: Array[float] = [0.0, 31.0, 59.0 + leap, 90.0 + leap, 120.0 + leap, 151.0 + leap, 181.0 + leap,
		212.0 + leap, 243.0 + leap, 273.0 + leap, 304.0 + leap, 334.0 + leap]
	return d - starts[int(_month_from_time(t))] + 1.0

static func _hour_from_time(t: float) -> float:
	return JsMath.rem(JsMath.rem(floorf(t / 3600000.0), 24.0) + 24.0, 24.0)

static func _min_from_time(t: float) -> float:
	return JsMath.rem(JsMath.rem(floorf(t / 60000.0), 60.0) + 60.0, 60.0)

## MONTHS[m]: a month's name, or "undefined" (the TS's text for MONTHS[NaN]).
static func _month_name(m: float) -> String:
	return "undefined" if is_nan(m) else MONTHS[int(m)]
