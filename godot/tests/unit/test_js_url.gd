extends TestCase
## JsUrl (godot/src/port/js_url.gd), Godot-only (no TS twin): `new URLSearchParams(search).get(name)` against Chromium
## (scripts/godot/dump/jsurl.dump.ts: tricky queries, "+", percent escapes valid and malformed, UTF-8 valid and broken,
## repeated names), every case exact; plus the WHATWG UTF-8 decoder on byte sequences the queries cannot all reach.

func test_get_matches_url_search_params() -> void:
	var rows: Variant = Fixtures.load("jsurl/get")
	check(rows != null, "fixture jsurl/get")
	if rows == null:
		return
	check((rows as Array).size() > 1000, "%d cases" % (rows as Array).size())
	var misses: int = 0
	for row: Array in rows:
		var got: Variant = JsUrl.search_param(row[0], row[1])
		var want: Variant = row[2]
		var same: bool = (got == null and want == null) or (got is String and want is String and got == want)
		if not same:
			misses += 1
			if misses <= 10:
				check(false, "get(%s) of %s: got %s, expected %s" % [str(row[1]).c_escape(), str(row[0]).c_escape(),
					"null" if got == null else (got as String).c_escape(), "null" if want == null else (want as String).c_escape()])
	check_eq(misses, 0, "cases that differ")

func test_utf8_decode_replaces_each_malformed_sequence() -> void:
	var cases: Array = [
		[[0x41], "A"], [[0xC3, 0xA9], "é"], [[0xE2, 0x82, 0xAC], "€"], [[0xF0, 0x9F, 0x98, 0x80], "😀"],
		[[0xFF], "�"], [[0x80], "�"], [[0xC3], "�"], [[0xC3, 0x41], "�A"], [[0xE2, 0x82], "�"],
		[[0xE2, 0x82, 0x41], "�A"], [[0xC0, 0xAF], "��"], [[0xE0, 0x80, 0xAF], "���"],
		[[0xED, 0xA0, 0x80], "���"], [[0xF4, 0x90, 0x80, 0x80], "����"],
		[[0xF0, 0x9F, 0x98], "�"], [[0xF8, 0x88], "��"], [[], ""],
	]
	for c: Array in cases:
		var bytes: PackedByteArray = PackedByteArray(c[0])
		check_eq(JsUrl.utf8_decode(bytes), c[1], str(c[0]))
	expect_errors(0, func() -> void: JsUrl.utf8_decode(PackedByteArray([0xFF, 0xFE])))
