extends TestCase
## Format (godot/src/ui/text/format.gd), Godot-only: format.ts has no TS test of its own (levelLabel's cases are in
## tests/settings.test.ts, test_settings.gd); its fixtures (scripts/godot/dump/format.dump.ts, Chromium) cover each
## function over many inputs, every result exact: levelLabel, formatPlayTime, fitLine, balancedChars, formatSavedAt.
## formatSavedAt reads local time: the harness's Chromium runs in UTC (scripts/harness.mjs, timezoneId), so the test
## sets Format.time_zone_bias to 0 while it compares (the system's own zone is used otherwise).

func _rows(name: String) -> Array:
	var rows: Variant = Fixtures.load("format/" + name)
	check(rows != null, "fixture format/" + name)
	return [] if rows == null else rows

func test_level_label_matches_the_ts() -> void:
	var rows: Array = _rows("level_label")
	check(rows.size() > 200, "%d cases" % rows.size())
	for row: Array in rows:
		check_eq(Format.level_label(Fixtures.num(row[0])), row[1], JsNumber.bits(Fixtures.num(row[0])))

func test_format_play_time_matches_the_ts() -> void:
	var rows: Array = _rows("play_time")
	check(rows.size() > 200, "%d cases" % rows.size())
	for row: Array in rows:
		check_eq(Format.format_play_time(Fixtures.num(row[0])), row[1], JsNumber.bits(Fixtures.num(row[0])))

func test_fit_line_matches_the_ts() -> void:
	var rows: Array = _rows("fit_line")
	check(rows.size() > 1000, "%d cases" % rows.size())
	var misses: int = 0
	for row: Array in rows:
		var lines: Array[String] = []
		lines.assign(row[0])
		var f: Dictionary = Format.fit_line(lines, Fixtures.num(row[1]), Fixtures.num(row[2]), Fixtures.num(row[3]))
		if f["text"] != row[4] or JsNumber.raw(f["letter_spacing"]) != JsNumber.raw(Fixtures.num(row[5])):
			misses += 1
			if misses <= 5:
				check(false, "%s: got %s, expected %s" % [str(row.slice(0, 4)), str(f), str(row.slice(4))])
	check_eq(misses, 0, "fitLine cases that differ")

func test_balanced_chars_matches_the_ts() -> void:
	var rows: Array = _rows("balanced_chars")
	check(rows.size() > 200, "%d cases" % rows.size())
	for row: Array in rows:
		check_bits(Format.balanced_chars(row[0], Fixtures.num(row[1])), Fixtures.num(row[2]), "%s, %s" % [str(row[0]).c_escape(), JsNumber.bits(Fixtures.num(row[1]))])

func test_format_saved_at_matches_the_ts_in_utc() -> void:
	var rows: Array = _rows("saved_at")
	check(rows.size() > 1000, "%d cases" % rows.size())
	var saved: float = Format.time_zone_bias
	Format.time_zone_bias = 0.0
	var misses: int = 0
	for row: Array in rows:
		var ms: Variant = null if row[0] == null else Fixtures.num(row[0])
		var got: String = Format.format_saved_at(ms, Fixtures.num(row[1]))
		if got != row[2]:
			misses += 1
			if misses <= 5:
				check(false, "formatSavedAt(%s, %s): got %s, expected %s" % [str(row[0]), str(row[1]), got, row[2]])
	Format.time_zone_bias = saved
	check_eq(misses, 0, "formatSavedAt cases that differ")

func test_format_saved_at_reads_the_time_zone() -> void:
	var saved: float = Format.time_zone_bias
	# 1 January 2026, 12:00 UTC, two hours east (UTC+2): 14:00; ten hours west on 1 January 00:30: still the old year.
	Format.time_zone_bias = 120.0
	check_eq(Format.format_saved_at(1767268800000.0, 1767268800000.0), "1 JAN 14:00")
	Format.time_zone_bias = -600.0
	check_eq(Format.format_saved_at(1767227400000.0, 1767268800000.0), "31 DEC 2025")
	Format.time_zone_bias = saved
	# Now, by default: this year, so the time of day.
	check(Format.format_saved_at(Format.now_ms()).contains(":"), "now reads as a time of day")
	check_eq(Format.format_saved_at(null), "NEVER")
