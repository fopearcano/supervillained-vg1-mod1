## Port of tests/cards.test.ts
extends TestCase
## Every it() of tests/cards.test.ts (CardTiming.card_timing, godot/src/story/steps/card_timing.gd), then, Godot-only,
## the story's text rules over every text the chapters' scripts hold, against the TS (fixtures story_text/*,
## scripts/godot/dump/story_text.dump.ts, the texts collected by scripts/godot/dump/_story_texts.ts): card_timing for
## every card and made-up ones round the rules' edges; Names.old_word_ranges, with_old_words and with_names (names.gd)
## for every say line, prompt, option, card text and the chapters' own texts; the tables of names.gd; Speakers'
## table and speaker_of (speakers.gd). The card timing's seconds are the script's own or BASE + n / CPS: check_bits.

const R := Config.STORY.CARD_READ

## A card whose big + ' ' + small text is `n` characters long.
static func of_length(n: int) -> Array[String]:
	return ["TITLE", "X".repeat(n - "TITLE ".length())]

func _check_timing(t: CardTiming.Timing, seconds: Variant, show_tap: bool, msg: String = "") -> void:
	if seconds == null:
		check(t.seconds == null, "seconds: expected undefined, got %s %s" % [t.seconds, msg])
	else:
		check(t.seconds != null, "seconds: expected %s, got undefined %s" % [seconds, msg])
		if t.seconds != null:
			check_bits(float(t.seconds), float(seconds), "seconds " + msg)
	check_eq(t.show_tap, show_tap, "showTap " + msg)

# describe('card timing (STORY.CARD_READ)')

func test_an_untimed_card_waits_for_a_tap_as_before() -> void:
	_check_timing(CardTiming.card_timing("THE END", "", null), null, true)
	_check_timing(CardTiming.card_timing("SWORD AND SHIELD", "X".repeat(200), null), null, true)

func test_a_short_card_keeps_its_time_and_shows_no_tap_1_1_clonk_37_character_line_at_1_6_s() -> void:
	var line: String = "SOMETHING HAS COME DOWN OVER HIS HEAD"
	check_eq(line.length(), 37)
	_check_timing(CardTiming.card_timing("CLONK", line, 1.6), 1.6, false)
	# Just under MIN_CHARS: unchanged whatever its time.
	var c: Array[String] = of_length(int(R.MIN_CHARS) - 1)
	_check_timing(CardTiming.card_timing(c[0], c[1], 0.9), 0.9, false)

func test_a_long_card_that_already_lasts_its_reading_time_keeps_it_with_no_tap() -> void:
	var c: Array[String] = of_length(70)
	var need: float = R.BASE + 70 / R.CPS
	_check_timing(CardTiming.card_timing(c[0], c[1], need), need, false)
	_check_timing(CardTiming.card_timing(c[0], c[1], 5.5), 5.5, false)

func test_a_long_card_too_short_to_read_is_lengthened_to_its_reading_time_with_tap_61_characters_at_2_s() -> void:
	var t: CardTiming.Timing = CardTiming.card_timing("A TOURNAMENT IN CHAMPAGNE", "A PREACHER HAS TAKEN OVER THE FIELD", 2.0)
	check_eq("A TOURNAMENT IN CHAMPAGNE A PREACHER HAS TAKEN OVER THE FIELD".length(), 61)
	check_eq(t.show_tap, true)
	# toBeCloseTo(x, 6): within 5e-7; toBeCloseTo(x, 2): within 5e-3.
	check_abs(float(t.seconds), R.BASE + 61 / R.CPS, 5e-7)
	check_abs(float(t.seconds), 4.39, 5e-3)
	# Exactly MIN_CHARS counts as long.
	var c: Array[String] = of_length(int(R.MIN_CHARS))
	check_abs(float(CardTiming.card_timing(c[0], c[1], 1.0).seconds), R.BASE + R.MIN_CHARS / R.CPS, 5e-7)

func test_a_card_that_would_need_more_than_tap_above_seconds_waits_for_a_tap_2_3_sword_and_shield_163_characters_at_3_6_s() -> void:
	var small: String = "SWIPE UP OVER THE BUTTONS TO STRIKE (U), SWIPE DOWN TO RAISE THE SHIELD (I, HOLD IT). THE SMALL BUTTON BY THE ROUND ONE SWITCHES WHAT IT DOES (Q)."
	check_eq(("SWORD AND SHIELD %s" % small).length(), 163)
	_check_timing(CardTiming.card_timing("SWORD AND SHIELD", small, 3.6), null, true)
	# The edge: TAP_ABOVE itself is still a timed card.
	var at_edge: int = int(JsMath.round((R.TAP_ABOVE - R.BASE) * R.CPS))
	var c: Array[String] = of_length(at_edge)
	var edge: CardTiming.Timing = CardTiming.card_timing(c[0], c[1], 2.0)
	check(edge.seconds != null and float(edge.seconds) <= R.TAP_ABOVE, "at the edge: %s" % edge.seconds)
	var over: Array[String] = of_length(at_edge + 2)
	_check_timing(CardTiming.card_timing(over[0], over[1], 2.0), null, true)

func test_counts_the_text_without_surrounding_spaces_a_card_with_only_a_small_line() -> void:
	var small: String = "X".repeat(int(R.MIN_CHARS) - 1)
	# '' + ' ' + small trims to MIN_CHARS - 1 characters: short, unchanged.
	_check_timing(CardTiming.card_timing("", small, 1.0), 1.0, false)

# --- Godot-only: the story's texts against the TS -------------------------------------------------------------------

func test_the_seconds_a_card_keeps_are_a_number_even_when_a_script_writes_a_whole_one() -> void:
	# A JS number is a float here: a script's `seconds: 2` comes back as 2.0, as every number the engine reads.
	var t: CardTiming.Timing = CardTiming.card_timing("CLONK", "SOMETHING HAS COME DOWN OVER HIS HEAD", 2)
	check_eq(typeof(t.seconds), TYPE_FLOAT)
	check_bits(float(t.seconds), 2.0)
	check_eq(t.show_tap, false)

func _timing_rows(rows: Array, what: String) -> int:
	var bad: Array[String] = []
	for r: Array in rows:
		var t: CardTiming.Timing = CardTiming.card_timing(r[0], r[1], r[2])
		var ok: bool = t.show_tap == bool(r[4])
		if r[3] == null:
			ok = ok and t.seconds == null
		else:
			ok = ok and t.seconds != null and (JsNumber.raw(float(t.seconds)) == JsNumber.raw(r[3])
				or (is_nan(float(t.seconds)) and is_nan(float(r[3]))))
		if not ok:
			bad.append("%s / %s / %s: got %s %s, want %s %s" % [str(r[0]).c_escape(), str(r[1]).left(20).c_escape(), r[2],
				t.seconds, t.show_tap, r[3], r[4]])
	check(bad.is_empty(), "%s: %d of %d differ: %s" % [what, bad.size(), rows.size(), "; ".join(bad.slice(0, 5))])
	return rows.size()

func test_card_timing_of_every_card_of_the_scripts_and_round_the_edges_against_the_ts() -> void:
	var f: Dictionary = Fixtures.load("story_text/card_timing")
	check(_timing_rows(f["cards"], "cards") > 100, "the scripts' cards")
	check(_timing_rows(f["synthetic"], "synthetic") > 200, "the made-up cards")

## A text's spans as the fixtures write them: [length, other colour (0 or 1), ...]; their texts must make the text's
## first characters, in order.
func _flat(text: String, spans: Array, other: String) -> Array[int]:
	var out: Array[int] = []
	var joined: String = ""
	for s: Dictionary in spans:
		var t: String = s["text"]
		joined += t
		out.append(t.length())
		out.append(1 if str(s["color"]) == other else 0)
	check(text.begins_with(joined), "the spans of '%s' are its text" % text.left(40))
	return out

static func _ints(a: Array) -> Array[int]:
	var out: Array[int] = []
	for v: Variant in a:
		out.append(int(v))
	return out

func test_names_and_period_words_of_every_text_of_the_chapters_against_the_ts() -> void:
	var rows: Array = Fixtures.load("story_text/names")
	var bad: Array[String] = []
	var spans_checked: int = 0
	for r: Array in rows:
		var text: String = r[0]
		var ranges: Array[int] = []
		for pair: Array in Names.old_word_ranges(text):
			ranges.append(int(pair[0]))
			ranges.append(int(pair[1]))
		if ranges != _ints(r[1]):
			bad.append("ranges of '%s': got %s, want %s" % [text.left(40), ranges, r[1]])
		var names: Array[int] = _flat(text, Names.with_names(text, Config.C.white), Config.C.yellow)
		if names != _ints(r[2]):
			bad.append("names of '%s': got %s, want %s" % [text.left(40), names, r[2]])
		for o: Array in r[3]:
			var shown: float = o[0]
			var old: Array[int] = _flat(text, Names.with_old_words(text, shown, Config.C.white), Names.OLD_WORD_COLOR)
			spans_checked += 1
			if old != _ints(o[1]):
				bad.append("old words of '%s' at %s: got %s, want %s" % [text.left(40), shown, old, o[1]])
	check(rows.size() > 500, "%d texts" % rows.size())
	check(spans_checked > 4000, "%d typewriter cuts" % spans_checked)
	check(bad.is_empty(), "%d differ: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])

func test_names_and_period_words_in_other_colours_against_the_ts() -> void:
	var rows: Array = Fixtures.load("story_text/names_other")
	for r: Array in rows:
		var text: String = r[1]
		var args: Array = r[2]
		var spans: Array = (Names.with_names(text, args[0], args[1]) if r[0] == "withNames"
			else Names.with_old_words(text, args[0], args[1], args[2]))
		var got: Array = []
		for s: Dictionary in spans:
			got.append([s["text"], s["color"]])
		check_eq(got, r[3], "%s('%s', %s)" % [r[0], text, args])

func test_the_tables_of_names_are_the_ts_ones() -> void:
	var f: Dictionary = Fixtures.load("story_text/tables")
	var names: Array = []
	for k: Variant in Names.NAMES:
		names.append(str(k))
	check_eq(names, f["NAMES"])
	var old: Array = []
	for w: String in Names.OLD_WORDS:
		old.append(w)
	check_eq(old, f["OLD_WORDS"])
	check_eq(Names.OLD_WORD_COLOR, f["OLD_WORD_COLOR"])

static func _speaker_row(key: String) -> Array:
	var s: Dictionary = Speakers.speaker_of(key)
	return [key, s["name"], s["color"], s["portrait"]]

func test_the_speakers_table_and_speaker_of_are_the_ts_ones() -> void:
	var f: Dictionary = Fixtures.load("story_text/speakers")
	var table: Array = []
	for k: Variant in Speakers.SPEAKERS:
		table.append(_speaker_row(str(k)))
	check_eq(table, f["table"])
	for want: Array in f["of"]:
		check_eq(_speaker_row(want[0]), want, want[0])
