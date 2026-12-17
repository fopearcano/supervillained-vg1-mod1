## Port of tests/sidewaysText.test.ts
extends TestCase
## Every it() of tests/sidewaysText.test.ts: "balanced lines" (Format.balanced_chars, godot/src/ui/text/format.gd) and
## "the story menu held sideways" (StoryMenuScene.sideways_meters, godot/src/ui/screens/story/story_menu_scene.gd).
## The TS mocks PIXI and PixelText; sideways_meters is static here and needs neither. Godot-only: sideways_meters over
## rows and widths against the TS (fixture story_menus/sideways_meters, scripts/godot/dump/story_menus.dump.ts).

## Greedy word wrap at `max_chars` characters, as the pixel font does (the TS `wrap`; Godot owns `wrap`).
static func wrap_words(text: String, max_chars: float) -> Array[String]:
	var out: Array[String] = []
	var line: String = ""
	for word: String in text.split(" "):
		var next: String = "%s %s" % [line, word] if line != "" else word
		if next.length() > max_chars and line != "":
			out.append(line)
			line = word
		else:
			line = next
	out.append(line)
	return out


## Math.max(...text.split(' ').map((w) => w.length)).
static func _longest(text: String) -> float:
	var out: float = -INF
	for w: String in text.split(" "):
		out = maxf(out, w.length())
	return out


## The spans' texts joined (`spans.map((s) => s.text).join('')`).
static func _joined(spans: Array) -> String:
	var out: String = ""
	for s: Dictionary in spans:
		out += str(s["text"])
	return out

# --- describe('balanced lines (format.ts balancedChars)') ------------------------------------------------------------

func test_a_label_that_takes_two_lines_comes_out_even_no_word_alone_under_the_rest() -> void:
	# The letter's send button in the tablet's column (21 characters).
	var send: String = "READ IT ALOUD AND SEND IT"
	check_eq(wrap_words(send, 21), ["READ IT ALOUD AND", "SEND IT"] as Array[String])
	check_eq(wrap_words(send, Format.balanced_chars(send, 21)), ["READ IT ALOUD", "AND SEND IT"] as Array[String])
	check_eq(wrap_words("< OUR DEBT TO VENICE >", Format.balanced_chars("< OUR DEBT TO VENICE >", 21)),
		["< OUR DEBT", "TO VENICE >"] as Array[String])


func test_never_more_lines_than_at_the_full_width_and_never_narrower_than_the_longest_word() -> void:
	for text: String in ["READ IT ALOUD AND SEND IT", "< AVAILABLE FOR PENANCE >", "HEAR THE ANSWER OUT", "WRITE IT AGAIN",
			"A"]:
		for max_chars: int in range(10, 31):
			var c: float = Format.balanced_chars(text, max_chars)
			check(c <= max_chars, "%s at %d: %s <= %d" % [text, max_chars, c, max_chars])
			check(wrap_words(text, c).size() <= wrap_words(text, max_chars).size(), "%s at %d" % [text, max_chars])
			check(c >= minf(max_chars, _longest(text)), "%s at %d: %s >= the longest word" % [text, max_chars, c])
	# One line where it fits: as wide as the text.
	check_bits(Format.balanced_chars("WRITE IT AGAIN", 27), "WRITE IT AGAIN".length())

# --- describe('the story menu held sideways (storyMenuScene.ts sidewaysMeters)') ---------------------------------------

const ROWS: Array = [
	["SENTIMENT", 40.0],
	["GRACE", 75.0],
	["SUPERVILLAINED", 30.0],
	["COINS", 12.0],
]


func test_one_meter_a_line_where_every_line_fits_the_column() -> void:
	check_eq(StoryMenuScene.sideways_meters(ROWS, 17), "SENTIMENT 40\nGRACE 75\nSUPERVILLAINED 30\nCOINS 12")


func test_a_name_over_its_number_in_yellow_where_one_would_not_fit_never_a_number_alone_under_the_wrong_name() -> void:
	# The tablet's column: 14 characters, "SUPERVILLAINED 30" is 17.
	var got: Variant = StoryMenuScene.sideways_meters(ROWS, 14)
	check(got is Array, "spans")
	if not got is Array:
		return
	var spans: Array = got
	check_eq(_joined(spans), "SENTIMENT\n40\nGRACE\n75\nSUPERVILLAINED\n30\nCOINS\n12")
	var yellow: Array[String] = []
	for s: Dictionary in spans:
		if s.get("color") == Retro.C.yellow:
			yellow.append(str(s["text"]))
	check_eq(yellow, ["40", "75", "30", "12"] as Array[String])
	for line: String in _joined(spans).split("\n"):
		check(line.length() <= 14, line)

# --- Godot-only: against the TS --------------------------------------------------------------------------------------

## What sideways_meters gives, as the fixture writes it: a String, or [[text, color | null], ...].
static func _as_fixture(v: Variant) -> Variant:
	if v is String:
		return v
	var out: Array = []
	for s: Dictionary in v:
		out.append([s["text"], s.get("color")])
	return out


func test_sideways_meters_over_rows_and_widths_as_the_ts_gives_them() -> void:
	var f: Dictionary = Fixtures.load("story_menus/sideways_meters")
	var sets: Array = f["rows"]
	var cases: Array = f["cases"]
	var spans: int = 0
	var bad: int = 0
	for c: Array in cases:
		var rows: Array = sets[int(c[0])]
		var got: Variant = _as_fixture(StoryMenuScene.sideways_meters(rows, c[1]))
		spans += 1 if got is Array else 0
		# check_eq compares an Array element by element, Strings exactly; JSON gives no ints here (texts and null).
		if typeof(got) != typeof(c[2]) or got != c[2]:
			bad += 1
			if bad <= 5:
				check_eq(got, c[2], "rows %d at %s chars" % [int(c[0]), JsNumber.to_str(c[1])])
	check_eq(bad, 0, "of %d" % cases.size())
	check(spans > 0 and spans < cases.size(), "both forms reached (%d spans of %d)" % [spans, cases.size()])
