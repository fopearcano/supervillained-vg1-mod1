class_name JsJson
extends RefCounted
## JavaScript's JSON.stringify and JSON.parse for plain data (docs/godot-port/README.md, D8; godot/CLAUDE.md, rule 3):
## what the TS saves in localStorage (settings and records from phase 02, the campaign in 07, the reports in 09) goes
## through here, so the files keep the TS's shape, keys and number text. Godot's own JSON differs where it matters:
## it writes a whole number as `3.0` and `\v` as an invalid escape, and its parser takes what JSON.parse refuses
## (`01`, `[1,]`, `{"a":1,}`, `1.`, a raw tab in a string, a vertical tab as white space). Measured in phase 02.
##
## `stringify(v)`: JSON.stringify(v) (no replacer, no indent) of null, bool, int, float, String, StringName, Array (and
## the packed arrays), Dictionary and an Object with `to_json()` (JS's toJSON: the Settings class). An object's keys
## come out in JS's order: the array-index keys ("0", "17": canonical integers below 2^32 - 1) first, ascending, then
## the others in insertion order; a key that is not a String is written as JS's String(key) would. Numbers as JS's
## Number::toString writes them: a whole number below 2^53 as an integer (`3`; -0 as `0`), NaN and the infinities as
## `null`, any other number from its shortest round-trip digits (Godot's String.num_scientific) in JS's layout (`0.25`,
## `1e+21`, `1.5e-7`). Strings with JS's escapes (`\"`, `\\`, `\b`, `\f`, `\n`, `\r`, `\t`, other controls as `\u00xx`,
## lowercase). What JS leaves out (undefined: a Callable) is left out of an object, `null` in an array, and the whole
## result is "" at the top; a cycle (JSON.stringify throws) gives "" too ("" is no JSON text: JSON.stringify never
## gives it). A value with no plain-data twin in the TS (a Vector2, an Object without to_json) logs an error (a port
## bug) and counts as undefined.
##
## `parse(s)`: JSON.parse(s), strict as ECMA-404 (white space is space, tab, LF and CR; no leading zeros, no trailing
## commas, no raw control characters in strings), iterative (no depth limit but memory). Every number is a float, as
## the TS reads it: exact when its digits, as an integer, are at most 2^53 and their power of ten is within 10^-22 to
## 10^22 (Clinger's fast path: every number the game writes), else Godot's String.to_float of the text (within an ulp:
## README, D8); `-0` is -0. Objects are Dictionaries with String keys in JS's order (index keys first; a repeated key
## keeps its first place and its last value). A lone surrogate escape (`\ud800`) becomes U+FFFD (GDScript's String
## holds no lone surrogate; JS keeps it). A text JSON.parse refuses gives `FAILED` and logs nothing: test it with
## `JsJson.failed(v)` (never `==`: a parsed String could hold the same characters).

##
## Also JS's ToNumber of a value as JSON.parse gives it (`to_number`: the TS's Math.min, Math.max and comparisons over a
## saved value of another type, records.gd) and its white space (`is_space`: String.prototype.trim, Number(" 1 "),
## /\s/).

## What `parse` gives for a text JSON.parse refuses (where the TS's JSON.parse throws). Parsing never yields a StringName.
const FAILED: StringName = &"JsJson.FAILED"
## 2^53, from an integer literal.
const TWO53: float = 9007199254740992
## 2^53 as an int: the largest integer of the fast path.
const MAX_EXACT: int = 9007199254740992
## 2^32 - 1: an array index is below it.
const MAX_INDEX: float = 4294967295

# --- stringify ---------------------------------------------------------------------------------------------------------

## JSON.stringify(v), or "" where JS gives undefined or throws (see above).
static func stringify(v: Variant) -> String:
	var out: Variant = _value_text(v, [])
	return out if out is String else ""

## Whether `v` is what `parse` gives for a text JSON.parse refuses.
static func failed(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING_NAME

## A value's text, or null where JS's SerializeJSONProperty gives undefined; `stack` holds the containers being written
## (a cycle throws in JS: here the whole stringify gives "").
static func _value_text(v: Variant, stack: Array) -> Variant:
	match typeof(v):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_INT:
			return str(v)
		TYPE_FLOAT:
			return number_text(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return quote(str(v))
		TYPE_CALLABLE:
			return null
		TYPE_OBJECT:
			if v != null and (v as Object).has_method("to_json"):
				return _value_text((v as Object).call("to_json"), stack)
			if v == null:
				return "null"
			push_error("JsJson.stringify: an Object with no to_json() has no JSON twin in the TS: %s" % str(v))
			return null
		TYPE_DICTIONARY:
			return _object_text(v, stack)
		TYPE_ARRAY, TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			return _array_text(v, stack)
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY:
			return _array_text(v, stack)
	push_error("JsJson.stringify: a %s has no JSON twin in the TS" % type_string(typeof(v)))
	return null

static func _on_stack(v: Variant, stack: Array) -> bool:
	for s: Variant in stack:
		if is_same(s, v):
			return true
	return false

static func _array_text(v: Variant, stack: Array) -> Variant:
	if v is Array:
		if _on_stack(v, stack):
			stack.append(FAILED)
			return null
		stack.append(v)
	var parts: PackedStringArray = []
	for x: Variant in v:
		var t: Variant = _value_text(x, stack)
		if _broken(stack):
			return null
		parts.append(t if t is String else "null")
	if v is Array:
		stack.pop_back()
	return "[" + ",".join(parts) + "]"

static func _object_text(d: Dictionary, stack: Array) -> Variant:
	if _on_stack(d, stack):
		stack.append(FAILED)
		return null
	stack.append(d)
	# The keys as JS holds them (String(key); a later key with the same text keeps the first one's place).
	var by_key: Dictionary = {}
	for k: Variant in d:
		by_key[key_text(k)] = d[k]
	var parts: PackedStringArray = []
	for k: String in ordered_keys(by_key.keys()):
		var t: Variant = _value_text(by_key[k], stack)
		if _broken(stack):
			return null
		if t is String:
			parts.append(quote(k) + ":" + t)
	stack.pop_back()
	return "{" + ",".join(parts) + "}"

## Whether a cycle was met (the stack ends with FAILED).
static func _broken(stack: Array) -> bool:
	return not stack.is_empty() and typeof(stack.back()) == TYPE_STRING_NAME

## A key as JS's String(key) would write a property key.
static func key_text(k: Variant) -> String:
	match typeof(k):
		TYPE_STRING, TYPE_STRING_NAME:
			return str(k)
		TYPE_INT:
			return str(k)
		TYPE_FLOAT:
			var x: float = k
			if is_nan(x):
				return "NaN"
			if is_inf(x):
				return "Infinity" if x > 0.0 else "-Infinity"
			return number_text(x)
		TYPE_BOOL:
			return "true" if k else "false"
		TYPE_NIL:
			return "null"
	return str(k)

## Keys in JS's property order: array indices ascending, then the rest as given.
static func ordered_keys(keys: Array) -> Array[String]:
	var index_keys: Array[String] = []
	var others: Array[String] = []
	for k: String in keys:
		if is_index(k):
			index_keys.append(k)
		else:
			others.append(k)
	if index_keys.size() > 1:
		StableSort.sort(index_keys, func(a: String, b: String) -> int: return -1 if a.to_float() < b.to_float() else (1 if a.to_float() > b.to_float() else 0))
	index_keys.append_array(others)
	return index_keys

## Whether a key is an array index: "0", or digits without a leading zero, below 2^32 - 1.
static func is_index(k: String) -> bool:
	if k.is_empty() or k.length() > 10:
		return false
	for c: String in k:
		if c < "0" or c > "9":
			return false
	if k.length() > 1 and k.begins_with("0"):
		return false
	return k.to_float() < MAX_INDEX

## JS's JSON text of a number: NaN and the infinities `null`, else Number::toString (see above).
static func number_text(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return "null"
	if x == 0.0:
		return "0"
	var ax: float = absf(x)
	var minus: String = "-" if x < 0.0 else ""
	if ax < TWO53 and ax == floorf(ax):
		return minus + String.num_int64(int(ax))
	# The shortest round-trip digits, from Godot's text ("0.30000000000000004", "1e+21", "1.2345678901234568e+20").
	var t: String = String.num_scientific(ax)
	var mant: String = t
	var exp10: int = 0
	var e_at: int = t.findn("e")
	if e_at >= 0:
		mant = t.substr(0, e_at)
		exp10 = t.substr(e_at + 1).to_int()
	var dot: int = mant.find(".")
	var int_part: String = mant if dot < 0 else mant.substr(0, dot)
	var digits: String = int_part + ("" if dot < 0 else mant.substr(dot + 1))
	# The value is 0.<digits> x 10^n.
	var n: int = int_part.length() + exp10
	while digits.begins_with("0"):
		digits = digits.substr(1)
		n -= 1
	while digits.ends_with("0"):
		digits = digits.substr(0, digits.length() - 1)
	var k: int = digits.length()
	if k == 0:
		return "0"
	# ECMAScript Number::toString(10), from k digits and n.
	if k <= n and n <= 21:
		return minus + digits + "0".repeat(n - k)
	if 0 < n and n <= 21:
		return minus + digits.substr(0, n) + "." + digits.substr(n)
	if -6 < n and n <= 0:
		return minus + "0." + "0".repeat(-n) + digits
	var e: int = n - 1
	var e_text: String = ("+" if e >= 0 else "-") + str(absi(e))
	if k == 1:
		return minus + digits + "e" + e_text
	return minus + digits.substr(0, 1) + "." + digits.substr(1) + "e" + e_text

## A string as JSON.stringify quotes it (QuoteJSONString). The pieces are joined once (adding to a String a character
## at a time copies it each time).
static func quote(s: String) -> String:
	var out: PackedStringArray = ["\""]
	var start: int = 0
	var n: int = s.length()
	for i: int in n:
		var u: int = s.unicode_at(i)
		var e: String = ""
		match u:
			0x22:
				e = "\\\""
			0x5C:
				e = "\\\\"
			0x08:
				e = "\\b"
			0x0C:
				e = "\\f"
			0x0A:
				e = "\\n"
			0x0D:
				e = "\\r"
			0x09:
				e = "\\t"
			_:
				if u < 0x20 or (u >= 0xD800 and u <= 0xDFFF):
					e = "\\u%04x" % u
		if e != "":
			out.append(s.substr(start, i - start))
			out.append(e)
			start = i + 1
	out.append(s.substr(start))
	out.append("\"")
	return "".join(out)

# --- parse -------------------------------------------------------------------------------------------------------------

## JSON.parse(s), or FAILED (see above).
static func parse(s: String) -> Variant:
	var p: _Parser = _Parser.new(s)
	return p.run()

## The parser: one pass over the text, an explicit stack of the containers being filled (no recursion).
class _Parser:
	extends RefCounted
	var s: String
	var i: int = 0
	var n: int = 0

	func _init(text: String) -> void:
		s = text
		n = text.length()

	func run() -> Variant:
		# Each frame: [container, key] (key "" for an array; for an object the key whose value comes next).
		var stack: Array = []
		var value: Variant = null
		while true:
			_ws()
			if i >= n:
				return FAILED
			var c: String = s[i]
			var done: bool = true
			if c == "{":
				i += 1
				_ws()
				var d: Dictionary = {}
				if i < n and s[i] == "}":
					i += 1
					value = d
				else:
					var key: Variant = _key()
					if key == null:
						return FAILED
					stack.append([d, key])
					done = false
			elif c == "[":
				i += 1
				_ws()
				var a: Array = []
				if i < n and s[i] == "]":
					i += 1
					value = a
				else:
					stack.append([a, ""])
					done = false
			else:
				value = _scalar()
				if typeof(value) == TYPE_STRING_NAME:
					return FAILED
			if not done:
				continue
			# A value is complete: it goes into its container, which may complete in turn.
			while true:
				if stack.is_empty():
					_ws()
					return value if i == n else FAILED
				var top: Array = stack.back()
				var into: Variant = top[0]
				if into is Array:
					(into as Array).append(value)
				else:
					(into as Dictionary)[top[1]] = value
				_ws()
				if i >= n:
					return FAILED
				var sep: String = s[i]
				i += 1
				if sep == ",":
					if into is Dictionary:
						_ws()
						var key: Variant = _key()
						if key == null:
							return FAILED
						top[1] = key
					break
				if (into is Array and sep == "]") or (into is Dictionary and sep == "}"):
					stack.pop_back()
					value = into if into is Array else JsJson._js_order(into)
					continue
				return FAILED
		return FAILED

	## A key and its colon (the white space after the colon is the value's); null when malformed.
	func _key() -> Variant:
		if i >= n or s[i] != "\"":
			return null
		var k: Variant = _string()
		if k == null:
			return null
		_ws()
		if i >= n or s[i] != ":":
			return null
		i += 1
		return k

	func _ws() -> void:
		while i < n:
			var c: String = s[i]
			if c == " " or c == "\t" or c == "\n" or c == "\r":
				i += 1
			else:
				return

	## A string, number, true, false or null; FAILED when malformed.
	func _scalar() -> Variant:
		var c: String = s[i]
		if c == "\"":
			var t: Variant = _string()
			return FAILED if t == null else t
		if c == "-" or (c >= "0" and c <= "9"):
			return _number()
		for word: String in ["true", "false", "null"]:
			if s.substr(i, word.length()) == word:
				i += word.length()
				return true if word == "true" else (false if word == "false" else null)
		return FAILED

	## A string from its opening quote; null when malformed.
	func _string() -> Variant:
		i += 1
		var out: String = ""
		var start: int = i
		while i < n:
			var c: String = s[i]
			var u: int = c.unicode_at(0)
			if c == "\"":
				out += s.substr(start, i - start)
				i += 1
				return out
			if u < 0x20:
				return null
			if c == "\\":
				out += s.substr(start, i - start)
				i += 1
				if i >= n:
					return null
				var e: String = s[i]
				i += 1
				match e:
					"\"", "\\", "/":
						out += e
					"b":
						out += "\b"
					"f":
						out += "\f"
					"n":
						out += "\n"
					"r":
						out += "\r"
					"t":
						out += "\t"
					"u":
						var cp: int = _hex4()
						if cp < 0:
							return null
						if cp >= 0xD800 and cp <= 0xDBFF and s.substr(i, 2) == "\\u":
							var save: int = i
							i += 2
							var low: int = _hex4()
							if low >= 0xDC00 and low <= 0xDFFF:
								cp = 0x10000 + ((cp - 0xD800) << 10) + (low - 0xDC00)
							else:
								i = save
						if cp >= 0xD800 and cp <= 0xDFFF:
							cp = 0xFFFD
						out += String.chr(cp)
					_:
						return null
				start = i
				continue
			i += 1
		return null

	## Four hex digits as a code unit, or -1.
	func _hex4() -> int:
		if i + 4 > n:
			return -1
		var h: String = s.substr(i, 4)
		for c: String in h:
			if not ((c >= "0" and c <= "9") or (c >= "a" and c <= "f") or (c >= "A" and c <= "F")):
				return -1
		i += 4
		return h.hex_to_int()

	## -? (0 | [1-9][0-9]*) (. [0-9]+)? ([eE] [+-]? [0-9]+)?; FAILED when malformed.
	func _number() -> Variant:
		var start: int = i
		var neg: bool = false
		if s[i] == "-":
			neg = true
			i += 1
		var int_start: int = i
		if i < n and s[i] == "0":
			i += 1
		elif i < n and s[i] >= "1" and s[i] <= "9":
			while i < n and s[i] >= "0" and s[i] <= "9":
				i += 1
		else:
			return FAILED
		var int_digits: String = s.substr(int_start, i - int_start)
		var frac_digits: String = ""
		if i < n and s[i] == ".":
			i += 1
			var f0: int = i
			while i < n and s[i] >= "0" and s[i] <= "9":
				i += 1
			if i == f0:
				return FAILED
			frac_digits = s.substr(f0, i - f0)
		var exp10: int = 0
		var exp_text: String = ""
		if i < n and (s[i] == "e" or s[i] == "E"):
			i += 1
			var e0: int = i
			if i < n and (s[i] == "+" or s[i] == "-"):
				i += 1
			var d0: int = i
			while i < n and s[i] >= "0" and s[i] <= "9":
				i += 1
			if i == d0:
				return FAILED
			exp_text = s.substr(e0, i - e0)
			# A huge exponent only says 0 or infinity: keep it within int range.
			var digits_only: String = s.substr(d0, i - d0).lstrip("0")
			exp10 = 99999 if digits_only.length() > 5 else digits_only.to_int()
			if exp_text.begins_with("-"):
				exp10 = -exp10
		var v: float = JsJson._decimal(int_digits + frac_digits, exp10 - frac_digits.length(), s.substr(start, i - start))
		return -v if neg else v

## JS's object after JSON.parse filled it: the index keys first, ascending (a Dictionary keeps insertion order).
static func _js_order(d: Dictionary) -> Dictionary:
	var any_index: bool = false
	for k: String in d:
		if is_index(k):
			any_index = true
			break
	if not any_index:
		return d
	var out: Dictionary = {}
	for k: String in ordered_keys(d.keys()):
		out[k] = d[k]
	return out

## The value of the digits (an integer) times 10^e, positive: exact on Clinger's fast path, else Godot's reading of
## the number's text (`text`, its sign dropped).
static func _decimal(digits: String, e: int, text: String) -> float:
	var m: String = digits.lstrip("0")
	if m.is_empty():
		return 0.0
	while m.ends_with("0"):
		m = m.substr(0, m.length() - 1)
		e += 1
	if m.length() <= 16 and m.to_int() <= MAX_EXACT:
		var mi: int = m.to_int()
		# A few powers past 10^22 still fit: the integer times 10^(e - 22) is exact while it stays below 2^53.
		while e > 22 and mi * 10 <= MAX_EXACT:
			mi *= 10
			e -= 1
		if absi(e) <= 22:
			return float(mi) * _pow10(e) if e >= 0 else float(mi) / _pow10(-e)
	return absf(text.trim_prefix("-").to_float())

## 10^k for k in 0..22, exact (each product of exact powers of ten up to 10^22 is exact).
static func _pow10(k: int) -> float:
	var p: float = 1.0
	for j: int in k:
		p *= 10.0
	return p

# --- ToNumber ----------------------------------------------------------------------------------------------------------

## JS's white space and line terminators (WhiteSpace, LineTerminator: what trim() removes and /\s/ matches).
const SPACES: String = "\t\n\u000b\u000c\r \u00a0\u1680\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u2028\u2029\u202f\u205f\u3000\ufeff"

## Whether a character is JS white space or a line terminator.
static func is_space(c: String) -> bool:
	return c.length() == 1 and SPACES.contains(c)

## JS's ToNumber(v) for a value as JSON.parse gives it: null 0, a bool 0 or 1, a number itself, a string as Number(s)
## reads it, an array through its join(",") text, an object NaN.
static func to_number(v: Variant) -> float:
	match typeof(v):
		TYPE_NIL:
			return 0.0
		TYPE_BOOL:
			return 1.0 if v else 0.0
		TYPE_FLOAT, TYPE_INT:
			return float(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return string_to_number(str(v))
		TYPE_ARRAY:
			return string_to_number(_join_text(v))
	return NAN

## Array.prototype.join(",") over JSON values (null as "", an object as "[object Object]").
static func _join_text(a: Array) -> String:
	var parts: PackedStringArray = []
	for x: Variant in a:
		match typeof(x):
			TYPE_NIL:
				parts.append("")
			TYPE_BOOL:
				parts.append("true" if x else "false")
			TYPE_FLOAT, TYPE_INT:
				parts.append(key_text(x))
			TYPE_STRING, TYPE_STRING_NAME:
				parts.append(str(x))
			TYPE_ARRAY:
				parts.append(_join_text(x))
			_:
				parts.append("[object Object]")
	return ",".join(parts)

## Number(s): white space trimmed; "" is 0; a decimal literal (sign, digits, point, exponent, "Infinity"), or 0x, 0o,
## 0b and their digits (no sign); anything else NaN.
static func string_to_number(s: String) -> float:
	var a: int = 0
	var b: int = s.length()
	while a < b and is_space(s[a]):
		a += 1
	while b > a and is_space(s[b - 1]):
		b -= 1
	var t: String = s.substr(a, b - a)
	if t.is_empty():
		return 0.0
	if t.length() > 2 and t[0] == "0" and "xXoObB".contains(t[1]):
		var radix: int = 16 if "xX".contains(t[1]) else (8 if "oO".contains(t[1]) else 2)
		var v: float = 0.0
		for c: String in t.substr(2):
			var digit: int = "0123456789abcdef".find(c.to_lower())
			if digit < 0 or digit >= radix:
				return NAN
			v = v * radix + digit
		return v
	var neg: bool = t.begins_with("-")
	var body: String = t.substr(1) if t.begins_with("-") or t.begins_with("+") else t
	if body == "Infinity":
		return -INF if neg else INF
	# DecimalDigits? ("." DecimalDigits?)? (e [+-]? DecimalDigits)?, with at least one digit before the exponent.
	var i: int = 0
	var n: int = body.length()
	var int_digits: String = ""
	while i < n and body[i] >= "0" and body[i] <= "9":
		int_digits += body[i]
		i += 1
	var frac_digits: String = ""
	if i < n and body[i] == ".":
		i += 1
		while i < n and body[i] >= "0" and body[i] <= "9":
			frac_digits += body[i]
			i += 1
	if int_digits.is_empty() and frac_digits.is_empty():
		return NAN
	var exp10: int = 0
	if i < n and (body[i] == "e" or body[i] == "E"):
		i += 1
		var sign_minus: bool = false
		if i < n and (body[i] == "+" or body[i] == "-"):
			sign_minus = body[i] == "-"
			i += 1
		var d0: int = i
		while i < n and body[i] >= "0" and body[i] <= "9":
			i += 1
		if i == d0:
			return NAN
		var digits_only: String = body.substr(d0, i - d0).lstrip("0")
		exp10 = 99999 if digits_only.length() > 5 else digits_only.to_int()
		if sign_minus:
			exp10 = -exp10
	if i != n:
		return NAN
	var text: String = (int_digits if not int_digits.is_empty() else "0") + "." + (frac_digits if not frac_digits.is_empty() else "0") + "e" + str(exp10)
	var value: float = _decimal(int_digits + frac_digits, exp10 - frac_digits.length(), text)
	return -value if neg else value
