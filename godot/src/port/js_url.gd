class_name JsUrl
extends RefCounted
## The browser's URLSearchParams where the TS reads the page's query (`new URLSearchParams(search).get(name)`:
## Settings.world_look_for and difficulty_for, the debug URLs of main.ts through JsLocation). WHATWG URL, section
## "application/x-www-form-urlencoded parsing": one leading "?" dropped, the text split on "&" (empty pieces skipped),
## each piece split at its first "=" (no "=": the whole piece is the name, the value ""), "+" read as a space, then
## percent-decoding of the UTF-8 bytes ("%" and two hex digits is a byte, any other "%" stays) and UTF-8 decoding with
## U+FFFD for each malformed sequence (the WHATWG decoder: "%FF" and a lone "%C3" are one U+FFFD each). `get` gives the
## value of the first pair with that name, or null. Godot's uri_decode differs (no "+", Godot's own replacement and an
## error printed for bad UTF-8), so the decoding is written out. A "%00" gives U+0000, which a GDScript String holds
## only with an error printed (no query of the game carries one). Checked against Chromium
## (scripts/godot/dump/jsurl.dump.ts, godot/tests/unit/test_js_url.gd).

## `new URLSearchParams(search).get(name)`: a String, or null when no pair has that name.
static func search_param(search: String, name: String) -> Variant:
	var text: String = search.substr(1) if search.begins_with("?") else search
	for piece: String in text.split("&"):
		if piece.is_empty():
			continue
		var eq: int = piece.find("=")
		var key: String = piece if eq < 0 else piece.substr(0, eq)
		if decode_component(key) == name:
			return "" if eq < 0 else decode_component(piece.substr(eq + 1))
	return null

## A name or a value of a query: "+" as a space, then percent-decoded and read as UTF-8 (see above).
static func decode_component(s: String) -> String:
	var bytes: PackedByteArray = s.replace("+", " ").to_utf8_buffer()
	var out: PackedByteArray = PackedByteArray()
	var k: int = 0
	var n: int = bytes.size()
	while k < n:
		var b: int = bytes[k]
		if b == 0x25 and k + 2 < n and _hex(bytes[k + 1]) >= 0 and _hex(bytes[k + 2]) >= 0:
			out.append(_hex(bytes[k + 1]) * 16 + _hex(bytes[k + 2]))
			k += 3
		else:
			out.append(b)
			k += 1
	return utf8_decode(out)

## The value of a hex digit's byte, or -1.
static func _hex(b: int) -> int:
	if b >= 0x30 and b <= 0x39:
		return b - 0x30
	if b >= 0x41 and b <= 0x46:
		return b - 0x41 + 10
	if b >= 0x61 and b <= 0x66:
		return b - 0x61 + 10
	return -1

## UTF-8 bytes as text, the WHATWG decoder's way: each malformed sequence (its maximal valid prefix) is one U+FFFD,
## and nothing is logged (Godot's get_string_from_utf8 prints an error and replaces otherwise). Plain ASCII without
## U+0000 (what the game writes) is read by Godot at once; the rest is gathered piece by piece and joined once (adding
## to a String a character at a time copies it each time: 0.3 s for 80 KB, measured).
static func utf8_decode(bytes: PackedByteArray) -> String:
	var ascii: String = bytes.get_string_from_ascii()
	if ascii.length() == bytes.size() and ascii.to_utf8_buffer().size() == bytes.size():
		return ascii
	var out: PackedStringArray = PackedStringArray()
	var needed: int = 0
	var seen: int = 0
	var cp: int = 0
	var lower: int = 0x80
	var upper: int = 0xBF
	var k: int = 0
	var n: int = bytes.size()
	while k < n:
		var b: int = bytes[k]
		if needed == 0:
			k += 1
			if b <= 0x7F:
				out.append(String.chr(b))
			elif b >= 0xC2 and b <= 0xDF:
				needed = 1
				cp = b & 0x1F
			elif b >= 0xE0 and b <= 0xEF:
				if b == 0xE0:
					lower = 0xA0
				if b == 0xED:
					upper = 0x9F
				needed = 2
				cp = b & 0x0F
			elif b >= 0xF0 and b <= 0xF4:
				if b == 0xF0:
					lower = 0x90
				if b == 0xF4:
					upper = 0x8F
				needed = 3
				cp = b & 0x07
			else:
				out.append(String.chr(0xFFFD))
			continue
		if b < lower or b > upper:
			# The sequence breaks off: one U+FFFD, and this byte is read again from the start.
			cp = 0
			needed = 0
			seen = 0
			lower = 0x80
			upper = 0xBF
			out.append(String.chr(0xFFFD))
			continue
		k += 1
		lower = 0x80
		upper = 0xBF
		cp = (cp << 6) | (b & 0x3F)
		seen += 1
		if seen == needed:
			out.append(String.chr(cp))
			cp = 0
			needed = 0
			seen = 0
	if needed != 0:
		out.append(String.chr(0xFFFD))
	return "".join(out)
