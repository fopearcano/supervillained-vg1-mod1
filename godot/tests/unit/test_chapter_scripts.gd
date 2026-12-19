extends TestCase
## Godot-only (phase 07, step F; the format: docs/godot-port/reference/skeleton-format.md): the chapters' scripts
## against the TS's, three ways, for every chapter in Chapters.CHAPTERS (all eight since phase 14: a level of the
## fixture missing from CHAPTERS fails; until then a chapter not ported yet was skipped):
## - the SKELETON: every scripted sub-level's script built with S recording (s.gd, "the recording mode") equals its
##   fixture campaign/skeleton/<id> (scripts/godot/dump/campaign.vitest.dump.ts: the TS script built with the factory
##   modules mocked): every record and the script line, strings, booleans and structure exactly (a dictionary's keys in
##   the same order), numbers within check_near's tolerance, the fixtures' "<undefined>" taken for the port's null; and
##   the sub-level draws Math.random while it is built exactly where the TS does (the dump's log: 2.2, 3.3, 7.8, once);
## - the TEXT: the skeleton's player-facing strings, derived from the records as the dump derives them (`TextWalk`, the
##   port of its `textOf`), equal campaign/text/<id>;
## - the METADATA: the ChapterDef and its SubLevelDefs equal campaign/chapters, key by key;
## - the LITERALS: the TS chapter's uppercase string literals and template parts (campaign/literals/chN,
##   scripts/godot/chapter_strings.mjs) are in content/campaign/chapters/chN.gd's string literals in the same order
##   (`string_literals`, a tokenizer of GDScript's strings: quotes, triple quotes, raw strings, `&"..."` and `^"..."`,
##   escapes, comments; literals joined by a lone `+` count as one; each entry is looked for from a cursor, in the rest
##   of the current literal and then in the next ones, as a substring, its `%` also as `%%`), naming the first missing.
## With no chapter ported yet (phase 07) the machinery is proved on samples (godot/tests/samples/): a made-up level 9
## using every factory and shape, its records, text, metadata and literal list written by hand from the format's rules;
## two real sub-levels (1.1 and 8.2) written through S statement for statement and compared with the real fixtures;
## `TextWalk` run on all 36 real skeleton fixtures giving their text fixtures; every kind of GDScript string literal
## against Godot's own reading of them; and the checks shown to catch each kind of difference (the draws too).

const FIXTURES: String = "res://tests/fixtures/campaign/"
const SAMPLES: String = "res://tests/samples/campaign/"
const SAMPLE_CHAPTER: String = "res://tests/samples/sample_chapter.gd"
const LITERALS_SAMPLE: String = "res://tests/samples/literals_sample.gd"
const TRANSCRIBED: String = "res://tests/samples/transcribed.gd"
## The sub-levels whose build draws Math.random, and how often (the dump's log: lullWalk's first phase).
const DRAWS: Dictionary = {"2.2": 1, "3.3": 1, "7.8": 1}


# ------------------------------------------------------------------ the tests

func test_recording_is_off_by_default_and_ends_cleanly() -> void:
	check(not S.is_recording(), "off by default")
	var step: Step = S.say("watson", "OOPS, MAN.")
	check_eq(step.kind, "SayStep", "a real step when off")
	S.note("followLeader", [{"path": ["1"]}])
	S.begin_recording()
	check(S.is_recording(), "on after begin_recording")
	var token: Step = S.say("watson", "OOPS, MAN.")
	check(token is S.Token, "a token while recording")
	check_eq(token.kind, "Token")
	check_eq((token as S.Token).t, 0)
	S.note("followLeader", [{"path": ["1"]}])
	check_eq((S.card("X") as S.Token).t, 1, "a note takes no token number")
	check_eq((S.drop_carried() as S.Token).t, 2)
	var recs: Array = S.end_recording()
	check(not S.is_recording(), "off after end_recording")
	check_eq(recs.size(), 4)
	check_eq(JSON.stringify(recs), JSON.stringify([
		{"t": 0, "f": "say", "a": ["watson", "OOPS, MAN.", {}]},
		{"h": "followLeader", "a": [{"path": ["1"]}]},
		{"t": 1, "f": "card", "a": ["X", "", {}]},
		{"t": 2, "f": "dropCarried", "a": []},
	]), "the records, a note between two calls, the defaults filled")
	check_eq(S.card("X").kind, "CardStep", "a real step again")
	# A new build counts its tokens from 0 again.
	S.begin_recording()
	check_eq((S.wait(1.0) as S.Token).t, 0)
	S.end_recording()
	expect_errors(1, func() -> void: check_eq(S.end_recording(), [], "nothing to end"))
	expect_errors(1, func() -> void: check_eq((S.record("walk", [{}]) as S.Token).t, -1, "nothing to record into"))


func test_the_recorder_encodes_values_as_the_format_says() -> void:
	check_eq(S.encode(3.0), 3.0, "a whole number")
	check_eq(typeof(S.encode(7)), TYPE_FLOAT, "an int as a number")
	check_eq(S.encode(-5), -5.0)
	check_eq(S.encode(2.5), "d:4004000000000000", "a fraction: its bits")
	check_eq(S.encode(JsNumber.from_bits("d:8000000000000000")), "d:8000000000000000", "-0: its bits")
	check_eq(S.encode(0.0), 0.0, "0")
	check_eq(S.encode(NAN), "d:7ff8000000000000", "NaN canonical")
	check_eq(S.encode(INF), "d:7ff0000000000000")
	const SAFE: float = 9007199254740991
	const TWO53: float = 9007199254740992
	check_eq(S.encode(SAFE), SAFE, "the largest safe integer")
	check_eq(S.encode(TWO53), "d:4340000000000000", "2^53 is not safe")
	check_eq(S.encode(-SAFE), -SAFE)
	check_eq(S.encode(true), true)
	check_eq(S.encode(null), null, "null (the TS undefined)")
	check_eq(S.encode(&"NAME"), "NAME", "a StringName as its text")
	check_eq(typeof(S.encode(&"NAME")), TYPE_STRING)
	var fn: Callable = func() -> void: pass
	check_eq(S.encode(fn), "<fn>", "a function as an argument")
	check_eq(S.encode(Callable()), null, "no function (an empty Callable): the TS's undefined")
	check_eq(JSON.stringify(S.encode({"onAction": Callable(), "pilot": fn})), JSON.stringify({"onAction": null,
		"pilot": "<fn:pilot>"}), "an empty Callable as a key's value")
	check_eq(JSON.stringify(S.encode([fn, {"onUpdate": fn, "x": [fn]}])), JSON.stringify(["<fn>", {"onUpdate": "<fn:onUpdate>",
		"x": ["<fn>"]}]), "a function as an element and as a key's value")
	check_eq(JSON.stringify(S.encode(SvProjection.Vec2.new(4.5, 2))), JSON.stringify({"x": "d:4012000000000000", "y": 2.0}),
		"a Point")
	check_eq(S.encode(S.Token.new(12)), "<ref:12>", "a token")
	check_eq(JSON.stringify(S.encode(PackedStringArray(["A", "B"]))), JSON.stringify(["A", "B"]), "a packed array")
	check_eq(JSON.stringify(S.encode({"b": 1, "a": {"d": 2.5, "c": []}})), JSON.stringify({"b": 1.0, "a": {"d": "d:4004000000000000",
		"c": []}}), "keys in their order")
	var kinds: Dictionary = S.encode(DialogueSteps.say("watson", "OOPS, MAN.", {}))
	check_eq(kinds.get("<obj>"), "SayStep", "a step made without S: an object named by its kind")
	var other: Dictionary = S.encode(CampaignTypes.RaiderDef.new("jack", "jack", ["A"] as Array[String]))
	check(other.has("<obj>"), "another object: {\"<obj>\": its name, ...}")
	check_eq(other.get("who"), "jack", "with its fields")
	check_eq(other.get("lines"), ["A"])
	expect_errors(1, func() -> void: S.encode("<fn:onUpdate>"), "a text that looks like a marker")
	expect_errors(1, func() -> void: S.encode("d:4004000000000000"))
	expect_errors(1, func() -> void: S.encode("<fn>"))
	expect_errors(1, func() -> void: S.encode("<ref:3> AND MORE"), "a marker's start is enough")
	expect_errors(1, func() -> void: S.encode("<obj>"))
	expect_errors(1, func() -> void: S.encode("<undefined>"))
	expect_errors(0, func() -> void: S.encode("d:400400000000000G"))
	expect_errors(0, func() -> void: S.encode("d:400400000000000A"), "the bits are lowercase hex")
	expect_errors(0, func() -> void: S.encode("d:40040000000000000"), "17 digits")
	expect_errors(0, func() -> void: S.encode("<odd>"))
	expect_errors(0, func() -> void: S.encode(" <fn>"), "only at the start")
	expect_errors(1, func() -> void: S.encode({1: "A"}), "a key that is not a String")
	expect_errors(1, func() -> void: S.encode({"3": "A"}), "an integer-like key")
	expect_errors(1, func() -> void: S.encode({"0": "A"}), "0 is integer-like")
	expect_errors(0, func() -> void: S.encode({"03": "A", "3a": "B", "": "C", "-1": "D"}))
	var loop: Array = []
	loop.append(loop)
	expect_errors(1, func() -> void: S.encode(loop), "a cycle")
	loop.clear()
	var ring: Dictionary = {"a": 1}
	ring["self"] = [ring]
	expect_errors(1, func() -> void: S.encode(ring), "a cycle through a dictionary")
	ring.clear()
	var shared: Dictionary = {"color": "#4dff5a"}
	check_eq(JSON.stringify(S.encode([shared, {"again": shared}])), JSON.stringify([{"color": "#4dff5a"},
		{"again": {"color": "#4dff5a"}}]), "the same dictionary twice is no cycle")
	expect_errors(1, func() -> void: S.encode(Vector2(1, 2)), "a type the records have no form for")


func test_two_real_sub_levels_record_as_the_ts_dump_does() -> void:
	var tr: GDScript = load(TRANSCRIBED)
	var builds: Dictionary = {
		"1.1": func() -> Array[Step]: return tr.call("script_1_1"),
		"8.2": func() -> Array[Step]: return tr.call("script_8_2"),
	}
	for id: String in builds:
		var rec: Dictionary = _record(builds[id])
		# 1.1's own fixtures were re-recorded from the live script when SV-Bowl prompt 02 rewrote the scene on purpose: the
		# TS dump's records of it, as they were, are kept under samples/campaign/ts/ for this proof of the recorder.
		var root: String = SAMPLES + "ts/" if id == "1.1" else FIXTURES
		var skel: Variant = _cases(root + "skeleton/%s.json" % id)
		check(skel is Array and (skel as Array).size() > 10, "%s: the real fixture" % id)
		check_eq(_skeleton_diff(rec["records"], rec["script"], skel), "", id)
		check_eq(_text_diff(text_of(rec["records"], rec["script"]), _cases(root + "text/%s.json" % id)), "", id)
		check_eq(rec["draws"], 0, "%s draws nothing" % id)


func test_the_sample_chapter_passes_every_check() -> void:
	var ch: CampaignTypes.ChapterDef = _sample_chapter()
	check_eq(_check_chapter(ch, SAMPLES, SAMPLE_CHAPTER), [] as Array[String])
	# The text the walk of 9.2 and its notes hold, derived from the records alone, is the hand-written list; and the
	# hand-written lists were checked against the dump's own textOf (scripts/godot/dump/campaign.vitest.dump.ts) when
	# they were written.
	var rec: Dictionary = _record(ch.sub_levels[2].script_fn)
	check_eq((text_of(rec["records"], rec["script"]) as Array).size(), 38)


func test_the_checks_catch_each_kind_of_difference() -> void:
	var ch: CampaignTypes.ChapterDef = _sample_chapter()
	var rec: Dictionary = _record(ch.sub_levels[1].script_fn)
	var records: Array = rec["records"]
	var steps: Variant = rec["script"]
	var want: Array = _cases(SAMPLES + "skeleton/9.1.json")
	check_eq(_skeleton_diff(records, steps, want), "", "as written")
	var cases: Array = [
		["a string", func(w: Array) -> void: w[5]["a"][1] = "OOPS, MAN!", "record 5 (say).a[1]"],
		["a factory's name", func(w: Array) -> void: w[27]["f"] = "move_async", "record 27"],
		["a number beyond the tolerance", func(w: Array) -> void: w[12]["a"][0] = JsNumber.bits(1.2 + 1e-9), "record 12 (wait).a[0]"],
		["an integer", func(w: Array) -> void: w[20]["a"][0] = 4, "record 20 (shake).a[0]"],
		["a bool", func(w: Array) -> void: w[26]["a"][3] = true, "record 26 (move).a[3]"],
		["a key's order", func(w: Array) -> void: w[2]["a"][2] = {"seconds": 2, "color": "#4dff5a", "dim": "d:3feccccccccccccd"},
			"record 2 (card).a[2]: expected the keys"],
		["a missing key", func(w: Array) -> void: (w[24]["a"][1] as Dictionary).erase("speed"), "record 24 (behave).a[1]"],
		["an undefined that is a value", func(w: Array) -> void: w[22]["a"][3] = "idle", "record 22 (actor).a[3]"],
		["a value that is undefined", func(w: Array) -> void: w[23]["a"][4] = "<undefined>", "record 23 (actor).a[4]"],
		["a reference", func(w: Array) -> void: w[16]["a"][1] = ["<ref:14>", "<ref:13>"], "record 16 (branch).a[1][0]"],
		["an element too many", func(w: Array) -> void: w[16]["a"][2] = [], "record 16 (branch).a[2]: expected 0 elements, got 1"],
		["an element missing", func(w: Array) -> void: (w[16]["a"][1] as Array).append("<ref:15>"),
			"record 16 (branch).a[1]: expected 3 elements, got 2"],
		["a default not filled", func(w: Array) -> void: w[34]["a"] = ["home"], "record 34 (stage).a: expected 1 elements, got 3"],
		["the script's order", func(w: Array) -> void: w[37]["script"] = ["<ref:1>", "<ref:0>"], "record 37 (script).script[0]"],
		["a record too many", func(w: Array) -> void: w.insert(1, {"h": "blockGap", "a": [{}]}), "record 1"],
		["a record missing", func(w: Array) -> void: w.remove_at(33), "record 33"],
	]
	for c: Array in cases:
		var w: Array = want.duplicate(true)
		(c[1] as Callable).call(w)
		var d: String = _skeleton_diff(records, steps, w)
		check(d.contains(c[2]), "%s: %s" % [c[0], d])
	# A double within the tolerance (one ulp off) passes; "<undefined>" stands for the port's null.
	var w1: Array = want.duplicate(true)
	w1[12]["a"][0] = "d:3ff3333333333334"
	check_eq(_skeleton_diff(records, steps, w1), "", "one ulp off")
	check_eq(_value_diff(null, "<undefined>", "x", true), "", "null for \"<undefined>\"")
	check(_value_diff("<undefined>", null, "x", true) != "", "but not the other way round")
	check(_value_diff("SW", "<undefined>", "x", true) != "", "nor for a value")
	check(_value_diff(1.0, "1", "x", true) != "", "a number is no string")
	check(_value_diff(true, 1.0, "x", true) != "", "a bool is no number")
	check(_value_diff({"a": 1, "b": 2}, {"b": 2, "a": 1}, "x", true) != "", "key order counts")
	check_eq(_value_diff({"a": 1, "b": 2}, {"b": 2, "a": 1}, "x", false), "", "except in the metadata")

	# The text.
	var text: Array = text_of(records, steps)
	var want_text: Array = _cases(SAMPLES + "text/9.1.json")
	check_eq(_text_diff(text, want_text), "")
	var t1: Array = want_text.duplicate(true)
	t1[3][2] = "OOPS, MAN!"
	check(_text_diff(text, t1).contains("text 3"), "a changed line")
	var t2: Array = want_text.duplicate(true)
	t2.remove_at(0)
	check(_text_diff(text, t2).contains("text 0"), "a missing line")
	var t3: Array = want_text.duplicate(true)
	t3.append(["say", "nobody", "MORE."])
	check(_text_diff(text, t3).contains("24"), "a line too many")

	# The metadata.
	var lines: Array = _cases(SAMPLES + "chapters.json")
	var meta: Dictionary = _chapter_meta(ch)
	check_eq(_value_diff(meta, Fixtures.decode(lines[0]), "ch9", false), "")
	var m1: Dictionary = Fixtures.decode(lines[0])
	m1.erase("menuTitle")
	check(_value_diff(meta, m1, "ch9", false).contains("menuTitle"), "a menu title the TS has not")
	var m2: Dictionary = Fixtures.decode(lines[0])
	m2["raiders"][0]["lines"][1] = "TOO SLOW."
	check(_value_diff(meta, m2, "ch9", false).contains("raiders[0].lines[1]"), "a raider's line")
	var m3: Dictionary = Fixtures.decode(lines[0])
	m3["professor"].erase("after")
	check(_value_diff(meta, m3, "ch9", false).contains("after"), "the Professor's after")
	var sub0: Dictionary = _sub_level_meta(ch.sub_levels[0])
	check_eq(_value_diff(sub0, Fixtures.decode(lines[1]), "9.0", false), "")
	var s1: Dictionary = Fixtures.decode(lines[1])
	s1.erase("greenZone")
	check(_value_diff(sub0, s1, "9.0", false).contains("greenZone"), "a Green Zone the TS has not")
	var s2: Dictionary = Fixtures.decode(lines[2])
	s2["title"] = "Every factory!"
	check(_value_diff(_sub_level_meta(ch.sub_levels[1]), s2, "9.1", false).contains("9.1.title"), "a title")

	# The literals.
	var lits: Array = string_literals(FileAccess.get_file_as_string(SAMPLE_CHAPTER))
	var entries: Array = _cases(SAMPLES + "literals/ch9.json")
	check_eq(_literals_missing(entries, lits), "")
	var e1: Array = entries.duplicate(true)
	e1.insert(20, [99, "s", "A LINE THE PORT LOST"])
	check(_literals_missing(e1, lits).contains("A LINE THE PORT LOST"), "a missing literal named")
	var e2: Array = entries.duplicate(true)
	var swapped: Variant = e2[5]
	e2[5] = e2[6]
	e2[6] = swapped
	check(_literals_missing(e2, lits).contains("A WALK, NOT A SCRIPT."), "two literals in the other order")
	var e3: Array = entries.duplicate(true)
	e3[1][2] = "WATSON AS HIMSELF;  JACK AS A SAMPLE"
	check(_literals_missing(e3, lits).contains("line 21"), "a changed literal, with its line")


func test_the_tokenizer_reads_every_literal_as_godot_does() -> void:
	var sample: GDScript = load(LITERALS_SAMPLE)
	var values: Array = sample.call("values")
	var lits: Array = string_literals(FileAccess.get_file_as_string(LITERALS_SAMPLE))
	check_eq(lits.size(), values.size(), "one literal per value, none from the comments")
	for k: int in mini(lits.size(), values.size()):
		check_eq(lits[k]["text"], str(values[k]), "literal %d" % k)
	check_eq(lits[0]["line"], 12, "a literal's line")
	check_eq(lits[8]["line"], 21, "a triple-quoted literal's line, after a continued one")
	check_eq(lits[9]["line"], 23, "the lines a literal spans are counted")
	check_eq(lits[19]["line"], 33, "a one-line string with a line break in it")
	check_eq(lits[19]["text"], "A LINE BREAK IN A\nONE-LINE STRING")
	check_eq(_literals_missing(_cases(SAMPLES + "literals/escapes.json"), lits), "", "the list with every escape kind")


func test_the_tokenizer_joins_skips_and_reports() -> void:
	var texts: Callable = func(src: String) -> Array:
		var out: Array = []
		for l: Dictionary in string_literals(src):
			out.append(l["text"])
		return out
	check_eq(texts.call("var a: String = \"A\" + \"B\"\n"), ["AB"], "joined by a lone +")
	check_eq(texts.call("var a: String = (\"A \" +  # a comment \"C\"\n\t\t\"B\")\n"), ["A B"], "over a line and a comment")
	check_eq(texts.call("var a: String = \"A \" + \\\n\t\"B\"\n"), ["A B"], "over a continued line")
	check_eq(texts.call("f(\"A\", \"B\")\nvar b: String = \"%d C\" % [n] + \"D\"\n"), ["A", "B", "%d C", "D"], "a comma or a format")
	check_eq(texts.call("var r: String = \"X\"\nvar s: String = r\"Y\\\\\"\nvar t: String = for_r(\"Z\")\n"),
		["X", "Y\\\\", "Z"], "r alone before a quote makes a raw string")
	check_eq(texts.call("# \"NOT\" \"THIS\"\nvar x: StringName = &\"A\" if y & z else ^\"B\" # \"NOR THIS\"\n"),
		["A", "B"], "comments, & and ^")
	check_eq(string_literals("var a: String = \"A\"\nvar b: String = \"B\" + \"C\"\n")[1]["line"], 2, "a joined literal's line")
	expect_errors(1, func() -> void: string_literals("var x: String = \"\\x\"\n"), "an invalid escape")
	expect_errors(1, func() -> void: string_literals("var x: String = \"A"), "an unterminated string")
	expect_errors(1, func() -> void: string_literals("var x: String = \"\\u+0C8\"\n"), "a sign is no hexadecimal digit")
	expect_errors(1, func() -> void: string_literals("var x: String = \"\\uD83D A\"\n"), "a lead surrogate before a character")
	expect_errors(1, func() -> void: string_literals("var x: String = \"\\uD83D\"\n"), "a lead surrogate at the end")
	expect_errors(1, func() -> void: string_literals("var x: String = \"\\uD83D\\n\"\n"), "a lead surrogate before an escape")
	expect_errors(1, func() -> void: string_literals("var x: String = \"\\uD83D\\uD83D\"\n"), "two lead surrogates")
	expect_errors(1, func() -> void: string_literals("var x: String = \"\\uDE00\"\n"), "a trail surrogate alone")
	# Godot 4.8 reads a line break inside a one-line string as part of it (literals_sample.gd's last value too).
	var broken: Array = string_literals("var x: String = \"A\nB\"\nvar y: String = \"C\"\n")
	check_eq(broken.size(), 2, "a line break in a one-line string")
	check_eq(broken[0]["text"], "A\nB")
	check_eq(broken[1]["line"], 3, "the line break is counted")
	# A part of a template, and a `%` the port writes as `%%` in a format.
	var lits: Array = string_literals("var x: String = \"HE CANNOT WAKE UP YET. SUPERVILLAINED %d: %d SHORT OF %d.\" % [a, b, c]\n" +
		"var y: String = \"50%% DONE\" % []\n")
	check_eq(_literals_missing([[1, "t", "HE CANNOT WAKE UP YET. SUPERVILLAINED "], [1, "t", " SHORT OF "], [2, "s", "50% DONE"]], lits), "")
	check(_literals_missing([[1, "t", " SHORT OF "], [1, "t", "HE CANNOT WAKE UP YET. SUPERVILLAINED "]], lits) != "",
		"the parts in the other order")


func test_the_text_walk_gives_every_text_fixture_from_its_skeleton() -> void:
	# TextWalk (the dump's textOf) run on the TS's own records gives the TS's text for every scripted sub-level, so its
	# port is proved on every shape the real chapters hold (errands, lull walks, band spots, fights, the sack race) before
	# a chapter is ported; and the skeleton comparison finds nothing between a fixture and itself.
	var ids: Array[String] = []
	for f: String in DirAccess.get_files_at(FIXTURES + "skeleton"):
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	check_eq(ids.size(), 36, "every scripted sub-level")
	for id: String in ids:
		var cases: Array = _cases(FIXTURES + "skeleton/%s.json" % id)
		var records: Array = cases.slice(0, cases.size() - 1)
		var steps: Variant = (cases.back() as Dictionary)["script"]
		check_eq(_text_diff(text_of(records, steps), _cases(FIXTURES + "text/%s.json" % id)), "", id)
		check_eq(_skeleton_diff(records, steps, cases), "", "%s against itself" % id)


func test_the_draws_while_built_are_counted_and_checked() -> void:
	# `_record` builds on the harness's stream seeded with 1, as the dump does, and counts the draws made meanwhile.
	SvRandom.seed(1)
	var first: float = SvRandom.random()
	var seen: Dictionary = {"drawn": NAN}
	var drawing: Callable = func() -> Array[Step]:
		seen["drawn"] = SvRandom.random()
		return [S.say("watson", "OOPS, MAN.")]
	SvRandom.seed(5)
	SvRandom.random()
	var rec: Dictionary = _record(drawing)
	check_eq(rec["draws"], 1, "one draw while built")
	check_bits(seen["drawn"], first, "the stream seeded with 1")
	# A sub-level that draws where the TS draws nothing fails the chapter's check (and only that).
	var ch: CampaignTypes.ChapterDef = _sample_chapter()
	var every: Callable = ch.sub_levels[1].script_fn
	ch.sub_levels[1].script_fn = func() -> Array[Step]:
		SvRandom.random()
		return every.call()
	check_eq(_check_chapter(ch, SAMPLES, SAMPLE_CHAPTER),
		["9.1: Math.random drawn 1 times while built, the TS draws 0"] as Array[String])


func test_ported_chapters_match_the_fixtures() -> void:
	var lines: Variant = _cases(FIXTURES + "chapters.json")
	check(lines is Array, "campaign/chapters")
	if not lines is Array:
		return
	var numbers: Array[int] = []
	for l: Dictionary in lines:
		if l.has("number"):
			numbers.append(int(l["number"]))
	check_eq(numbers, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int], "the eight levels in the fixture")
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		check(numbers.has(ch.number), "level %d is in the fixture" % ch.number)
	var skipped: Array[String] = []
	for n: int in numbers:
		var ported: CampaignTypes.ChapterDef = null
		for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
			if ch.number == n:
				ported = ch
		if ported == null:
			skipped.append("ch%d" % n)
			continue
		for f: String in _check_chapter(ported, FIXTURES, "res://src/content/campaign/chapters/ch%d.gd" % n):
			check(false, f)
	# Every level is ported since phase 14: none of the fixture's may be missing from CHAPTERS.
	check(skipped.is_empty(), "every level of the fixture checked (missing: %s)" % " ".join(skipped))


# ------------------------------------------------------------------ the checks

## Every check of one chapter (metadata, then each sub-level's skeleton, text and draws, then the literals) against the
## fixtures under `root` (FIXTURES, or SAMPLES for level 9); `gd_path` is the chapter's GDScript file. The failures, in
## that order (empty: all equal).
static func _check_chapter(ch: CampaignTypes.ChapterDef, root: String, gd_path: String) -> Array[String]:
	var fails: Array[String] = []
	var lines: Variant = _cases(root + "chapters.json")
	if not lines is Array:
		fails.append("no %schapters.json" % root)
		return fails
	var want_ch: Variant = null
	var want_subs: Dictionary = {}
	for l: Dictionary in lines:
		if l.has("number") and int(l["number"]) == ch.number:
			want_ch = Fixtures.decode(l)
		elif l.has("id"):
			want_subs[l["id"]] = Fixtures.decode(l)
	if want_ch == null:
		fails.append("ch%d: no line in %schapters.json" % [ch.number, root])
		return fails
	var d: String = _value_diff(_chapter_meta(ch), want_ch, "ch%d" % ch.number, false)
	if d != "":
		fails.append(d)
	for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
		if not want_subs.has(sub.id):
			fails.append("%s: no line in %schapters.json" % [sub.id, root])
			continue
		d = _value_diff(_sub_level_meta(sub), want_subs[sub.id], sub.id, false)
		if d != "":
			fails.append(d)
		if sub.green_zone != 0:
			continue
		var rec: Dictionary = _record(sub.script_fn)
		var skel: Variant = _cases(root + "skeleton/%s.json" % sub.id)
		var text: Variant = _cases(root + "text/%s.json" % sub.id)
		if not skel is Array or not text is Array:
			fails.append("%s: no skeleton or text fixture under %s" % [sub.id, root])
			continue
		d = _skeleton_diff(rec["records"], rec["script"], skel)
		if d != "":
			fails.append("%s: %s" % [sub.id, d])
		d = _text_diff(text_of(rec["records"], rec["script"]), text)
		if d != "":
			fails.append("%s: %s" % [sub.id, d])
		if int(rec["draws"]) != int(DRAWS.get(sub.id, 0)):
			fails.append("%s: Math.random drawn %d times while built, the TS draws %d" % [sub.id, rec["draws"],
				DRAWS.get(sub.id, 0)])
	var entries: Variant = _cases(root + "literals/ch%d.json" % ch.number)
	if not entries is Array or not FileAccess.file_exists(gd_path):
		fails.append("ch%d: no literal list under %s or no %s" % [ch.number, root, gd_path])
		return fails
	d = _literals_missing(entries, string_literals(FileAccess.get_file_as_string(gd_path)))
	if d != "":
		fails.append("ch%d: %s" % [ch.number, d])
	return fails


## A sub-level's script built with S recording, as the dump builds it (Math.random the harness's stream seeded with 1):
## {"records", "script" (the returned list, encoded), "draws"}.
static func _record(script_fn: Callable) -> Dictionary:
	SvRandom.seed(1)
	S.begin_recording()
	var built: Variant = script_fn.call()
	var steps: Variant = S.encode(built)
	var records: Array = S.end_recording()
	return {"records": records, "script": steps, "draws": SvRandom.draws}


## The first difference between the records (plus their script line) and a skeleton fixture's cases, or "".
static func _skeleton_diff(records: Array, steps: Variant, want: Variant) -> String:
	if not want is Array:
		return "no skeleton fixture"
	var w: Array = want
	var got: Array = records.duplicate()
	got.append({"script": steps})
	for k: int in mini(got.size(), w.size()):
		var g: Dictionary = got[k]
		var label: String = str(g.get("f", g.get("h", "script")))
		var d: String = _value_diff(Fixtures.decode(g), Fixtures.decode(w[k]), "record %d (%s)" % [k, label], true)
		if d != "":
			return d
	if got.size() != w.size():
		return "record %d: expected %d records, got %d" % [mini(got.size(), w.size()), w.size(), got.size()]
	return ""


## The first difference between two text lists, or "".
static func _text_diff(got: Array, want: Variant) -> String:
	if not want is Array:
		return "no text fixture"
	var w: Array = want
	for k: int in mini(got.size(), w.size()):
		if got[k] != w[k]:
			return "text %d: expected %s, got %s" % [k, JSON.stringify(w[k]), JSON.stringify(got[k])]
	if got.size() != w.size():
		return "text %d: expected %d entries, got %d" % [mini(got.size(), w.size()), w.size(), got.size()]
	return ""


## The first difference between a value (`got`) and the fixture's (`want`, "d:" decoded), or "": strings, booleans and
## null exactly, any two numbers within check_near's tolerance, "<undefined>" for a null, arrays element by element,
## dictionaries by their keys (in the same order when `ordered`) and values.
static func _value_diff(got: Variant, want: Variant, path: String, ordered: bool) -> String:
	if want is String and want == "<undefined>" and got == null:
		return ""
	var got_number: bool = typeof(got) == TYPE_INT or typeof(got) == TYPE_FLOAT
	var want_number: bool = typeof(want) == TYPE_INT or typeof(want) == TYPE_FLOAT
	if got_number or want_number:
		if got_number and want_number and TestCase.near(float(got), float(want)):
			return ""
		return "%s: expected %s, got %s" % [path, _show(want), _show(got)]
	if typeof(got) != typeof(want):
		return "%s: expected %s, got %s" % [path, _show(want), _show(got)]
	match typeof(want):
		TYPE_ARRAY:
			var ga: Array = got
			var wa: Array = want
			for k: int in mini(ga.size(), wa.size()):
				var d: String = _value_diff(ga[k], wa[k], "%s[%d]" % [path, k], ordered)
				if d != "":
					return d
			if ga.size() != wa.size():
				return "%s: expected %d elements, got %d" % [path, wa.size(), ga.size()]
			return ""
		TYPE_DICTIONARY:
			var gd: Dictionary = got
			var wd: Dictionary = want
			if ordered and gd.keys() != wd.keys():
				return "%s: expected the keys %s, got %s" % [path, JSON.stringify(wd.keys()), JSON.stringify(gd.keys())]
			for k: Variant in wd:
				if not gd.has(k):
					return "%s.%s: missing (the fixture has %s)" % [path, k, _show(wd[k])]
			for k: Variant in gd:
				if not wd.has(k):
					return "%s.%s: %s, which the fixture has not" % [path, k, _show(gd[k])]
			for k: Variant in wd:
				var d: String = _value_diff(gd[k], wd[k], "%s.%s" % [path, k], ordered)
				if d != "":
					return d
			return ""
	return "" if got == want else "%s: expected %s, got %s" % [path, _show(want), _show(got)]


static func _show(v: Variant) -> String:
	if typeof(v) == TYPE_FLOAT:
		return "%s (%s)" % [String.num(v, 17), JsNumber.bits(v)]
	return JSON.stringify(v)


## A ChapterDef as the fixture writes it (campaign/chapters: the TS keys, menuTitle and raiders only where set,
## subLevels as the ids).
static func _chapter_meta(ch: CampaignTypes.ChapterDef) -> Dictionary:
	var m: Dictionary = {"number": float(ch.number), "title": ch.title}
	if ch.menu_title != null:
		m["menuTitle"] = ch.menu_title
	m["intro"] = ch.intro
	m["cast"] = ch.cast
	m["theme"] = ch.theme
	m["music"] = ch.music
	if ch.raiders != null:
		var raiders: Array = []
		for r: Variant in ch.raiders:
			if r is CampaignTypes.RaiderDef:
				var rd: CampaignTypes.RaiderDef = r
				raiders.append({"who": rd.who, "speaker": rd.speaker, "lines": Array(rd.lines)})
			else:
				raiders.append(r)
		m["raiders"] = raiders
	m["professor"] = ch.professor
	var ids: Array = []
	for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
		ids.append(sub.id)
	m["subLevels"] = ids
	return m


## A SubLevelDef as the fixture writes it (greenZone only where set, the script left out).
static func _sub_level_meta(sub: CampaignTypes.SubLevelDef) -> Dictionary:
	var m: Dictionary = {"id": sub.id, "title": sub.title, "happens": sub.happens, "source": sub.source}
	if sub.green_zone != 0:
		m["greenZone"] = float(sub.green_zone)
	return m


## A fixture's (or a sample's) cases as JSON gives them ("d:" strings kept), or null when the file is missing.
static func _cases(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not (data as Dictionary).has("cases"):
		return null
	return data["cases"]


static func _sample_chapter() -> CampaignTypes.ChapterDef:
	var sample: GDScript = load(SAMPLE_CHAPTER)
	return sample.call("chapter")


# ------------------------------------------------------------------ the text (the dump's textOf)

## The text of a skeleton: its records (no script line) and its script, as recorded (encoded), in the format's order.
static func text_of(records: Array, steps: Variant) -> Array:
	return TextWalk.new(records).run(steps)


## The port of the dump's `textOf` (campaign.vitest.dump.ts), its closures as methods, statement for statement.
class TextWalk extends RefCounted:
	var out: Array = []
	## t -> its record, in record order (the TS Map byT).
	var by_t: Dictionary = {}
	## t -> the notes recorded just before it.
	var notes_before: Dictionary = {}
	## The notes after the last factory call.
	var pending: Array = []
	var visited: Dictionary = {}

	func _init(recs: Array) -> void:
		for r: Dictionary in recs:
			if r.has("h"):
				pending.append(r)
			else:
				by_t[int(r["t"])] = r
				notes_before[int(r["t"])] = pending
				pending = []

	func run(steps: Variant) -> Array:
		refs(steps)
		for t: Variant in by_t:
			if not visited.has(t):
				visit(t)
		for n: Dictionary in pending:
			note(n)
		return out

	## The dump's MARKER: "<fn", "<ref:", "<obj", "<undefined>" at the start, or "d:" and 16 lowercase hex digits.
	static func is_marker(s: String) -> bool:
		if s.begins_with("<fn") or s.begins_with("<ref:") or s.begins_with("<obj") or s.begins_with("<undefined>"):
			return true
		if s.length() != 18 or not s.begins_with("d:"):
			return false
		for c: String in s.substr(2):
			if not ((c >= "0" and c <= "9") or (c >= "a" and c <= "f")):
				return false
		return true

	## The digits of a reference (the dump's REF, /^<ref:(\d+)>$/: "<ref:", decimal digits, ">"), or "".
	static func ref_digits(s: String) -> String:
		if s.length() < 7 or not s.begins_with("<ref:") or not s.ends_with(">"):
			return ""
		var digits: String = s.substr(5, s.length() - 6)
		for c: String in digits:
			if c < "0" or c > "9":
				return ""
		return digits

	static func is_text(v: Variant) -> bool:
		return v is String and not is_marker(v)

	static func texts(list: Array) -> Array:
		var kept: Array = []
		for v: Variant in list:
			if is_text(v):
				kept.append(v)
		return kept

	func push(e: Array) -> void:
		out.append(e)

	## Visits the tokens met in a value, in order; nothing else.
	func refs(v: Variant) -> void:
		if v is String:
			var t: String = ref_digits(v)
			if t != "":
				visit(t.to_int())
		elif v is Array:
			for x: Variant in v:
				refs(x)
		elif v is Dictionary:
			for x: Variant in (v as Dictionary).values():
				refs(x)

	func effects(e: Variant) -> void:
		if not e is Dictionary:
			refs(e)
			return
		for k: Variant in e:
			var v: Variant = e[k]
			if k == "marvel":
				for m: Variant in texts(v if v is Array else [v]):
					push(["marvel", m])
			elif k in ["item", "value", "remembered", "shard"] and is_text(v):
				push([k, v])
			else:
				refs(v)

	func lines(kind: String, v: Variant) -> void:
		if v is Array:
			push([kind] + texts(v))
		elif v is Dictionary:
			push([kind] + texts((v as Dictionary).values()))
		else:
			refs(v)

	func fight(f: Variant) -> void:
		if not f is Dictionary:
			refs(f)
			return
		for k: Variant in f:
			var v: Variant = f[k]
			if k == "routLines":
				lines("rout", v)
			elif k == "knockedText" and is_text(v):
				push(["knocked", v])
			elif k == "swordCostText" and is_text(v):
				push(["swordCost", v])
			elif k == "swordCost":
				effects(v)
			elif k == "cutOffLines":
				lines("cutOff", v)
			elif k == "trickLines":
				lines("trick", v)
			elif k == "tollLines":
				lines("toll", v)
			else:
				refs(v)

	func walk_def(def: Variant) -> void:
		if not def is Dictionary:
			refs(def)
			return
		for k: Variant in def:
			var v: Variant = def[k]
			if (k == "objective" or k == "action" or k == "counter") and is_text(v):
				push([k, v])
			elif k == "goal" and v is Dictionary:
				if is_text((v as Dictionary).get("label")):
					push(["goal", v["label"]])
				refs(v)
			elif k == "pickups" and v is Array:
				for p: Variant in v:
					if not p is Dictionary:
						refs(p)
						continue
					var pd: Dictionary = p
					if is_text(pd.get("label")) or is_text(pd.get("text")):
						push(["pickup"] + texts([pd.get("label"), pd.get("text")]))
					if pd.has("effects"):
						effects(pd["effects"])
			elif k == "caughtText" and is_text(v):
				push(["caught", v])
			elif k == "pace" and v is Dictionary and (v as Dictionary).get("broken") is Dictionary:
				var broken: Dictionary = v["broken"]
				push(["broken"] + texts([broken.get("title"), broken.get("text")]))
				refs(v)
			elif k == "thirst" and v is Dictionary and is_text((v as Dictionary).get("mirage")):
				push(["mirage", v["mirage"]])
			elif k == "fight":
				fight(v)
			else:
				refs(v)

	func note(n: Dictionary) -> void:
		var a: Array = n["a"]
		var a0: Variant = a[0] if a.size() > 0 else null
		var h: String = n["h"]
		if h == "errand" and a0 is Dictionary:
			for k: Variant in a0:
				var v: Variant = a0[k]
				if (k == "objective" or k == "counter") and is_text(v):
					push([k, v])
				elif k == "things" and v is Array:
					for t: Variant in v:
						if not t is Dictionary:
							continue
						var td: Dictionary = t
						if is_text(td.get("label")):
							push(["thing", td["label"]])
						if td.has("effects"):
							effects(td["effects"])
				elif k == "fight":
					fight(v)
				elif k == "walk":
					walk_def(v)
				else:
					refs(v)
		elif h == "lullWalk" and a0 is Dictionary:
			var o: Dictionary = a0
			if o.get("noise") is Array:
				push(["noise"] + texts(o["noise"]))
			for k: String in ["noiseLabel", "drowned", "actText"]:
				if is_text(o.get(k)):
					push([k, o[k]])
		elif h == "bandSpot" and a0 is Dictionary:
			if is_text((a0 as Dictionary).get("hint")):
				push(["hint", a0["hint"]])
		elif h == "sounder" and is_text(a0):
			push(["heard", a0])

	func own(r: Dictionary) -> void:
		var a: Array = r["a"]
		match str(r["f"]):
			"say":
				push(["say", a[0], a[1]])
				if a[2] is Dictionary and (a[2] as Dictionary).has("fx"):
					effects(a[2]["fx"])
			"prof":
				push(["say", "professor", a[0]])
			"ask":
				push(["ask", a[0], a[1]])
				for o: Variant in (a[2] if a[2] is Array else []):
					if not o is Dictionary:
						refs(o)
						continue
					for k: Variant in o:
						var v: Variant = o[k]
						if k == "label" and is_text(v):
							push(["option", v])
						elif (k == "locked" or k == "saysInstead") and is_text(v):
							push([k, v])
						elif k == "effects":
							effects(v)
						else:
							refs(v)
			"card":
				var opts: Dictionary = a[2] if a[2] is Dictionary else {}
				if is_text(opts.get("above")):
					push(["card", a[0], a[1], opts["above"]])
				else:
					push(["card", a[0], a[1]])
			"objective", "carry":
				push([r["f"], a[0]])
			"fx":
				effects(a[0])
			"mini":
				if a[1] is Dictionary:
					for v: Variant in (a[1] as Dictionary).values():
						effects(v)
			"walk":
				walk_def(a[0])
			_:
				for v: Variant in a:
					refs(v)

	func visit(t: int) -> void:
		if not by_t.has(t):
			push_error("text_of: a reference to token %d, which no call made" % t)
			return
		visited[t] = true
		for n: Dictionary in notes_before[t]:
			note(n)
		own(by_t[t])


# ------------------------------------------------------------------ the literals

## Whether the TS list's entries ([line, kind, text]) are in the GDScript literals (`string_literals`) in the same
## order (skeleton-format.md, section 4): a cursor (literal, offset) moves forward; each entry is looked for from it, in
## the rest of the current literal and then in the next ones, as a substring (a template part, or a string the port
## formats, sits inside a longer literal; its `%` may be written `%%` there); found, the cursor moves past it. "" when
## all are there, else the first missing one.
static func _literals_missing(entries: Variant, lits: Array) -> String:
	if not entries is Array:
		return "no literal list"
	var li: int = 0
	var off: int = 0
	for e: Array in entries:
		var text: String = e[2]
		var found: bool = false
		while li < lits.size():
			var end: int = _find_end(lits[li]["text"], text, off)
			if end >= 0:
				off = end
				found = true
				break
			li += 1
			off = 0
		if not found:
			return "the literal of line %d (%s) is not in the port in its order: %s" % [int(e[0]), e[1],
				JSON.stringify(text.substr(0, 80))]
	return ""


## Where `text` (or `text` with its `%` doubled) ends in `lit` at its first place from `from`, or -1.
static func _find_end(lit: String, text: String, from: int) -> int:
	var p: int = lit.find(text, from)
	var end: int = -1 if p < 0 else p + text.length()
	var doubled: String = text.replace("%", "%%")
	if doubled != text:
		var q: int = lit.find(doubled, from)
		if q >= 0 and (p < 0 or q < p):
			end = q + doubled.length()
	return end


## The string literals of a GDScript source, in order: [{"line": its first line, "text": its value}], escapes resolved
## as Godot's tokenizer resolves them (n t r a b f v, the quotes, the backslash, u with 4 hex digits and U with 6, a
## UTF-16 pair joined, a backslash before a line break continuing the line), raw strings (r"...": nothing resolved,
## a backslash before the quote or a backslash kept with it), `&"..."` and `^"..."`, triple quotes, a line break inside
## a one-line string kept (Godot 4.8 takes it), comments skipped. Literals joined by a lone `+` (spaces, line breaks,
## continued lines and comments between) count as one.
static func string_literals(src: String) -> Array:
	var out: Array = []
	var n: int = src.length()
	var i: int = 0
	var line: int = 1
	## What stands between the last literal and here (no spaces, line breaks or comments).
	var between: String = ""
	while i < n:
		var c: String = src[i]
		if c == "\n":
			line += 1
			i += 1
			continue
		if c == " " or c == "\t" or c == "\r":
			i += 1
			continue
		if c == "\\" and i + 1 < n and (src[i + 1] == "\n" or src[i + 1] == "\r"):
			i += 1
			continue
		if c == "#":
			while i < n and src[i] != "\n":
				i += 1
			continue
		var raw: bool = false
		if (c == "&" or c == "^") and i + 1 < n and _is_quote(src[i + 1]):
			i += 1
		elif _is_word(c):
			var j: int = i
			while j < n and _is_word(src[j]):
				j += 1
			var word: String = src.substr(i, j - i)
			if word == "r" and j < n and _is_quote(src[j]):
				raw = true
				i = j
			else:
				between += word
				i = j
				continue
		if not _is_quote(src[i]):
			between += src[i]
			i += 1
			continue
		var lit: Dictionary = _read_string(src, i, raw, line)
		if between == "+" and not out.is_empty():
			out.back()["text"] += lit["text"]
		else:
			out.append({"line": line, "text": lit["text"]})
		line += int(lit["lines"])
		i = int(lit["end"])
		between = ""
	return out


static func _is_quote(c: String) -> bool:
	return c == "\"" or c == "'"


## Whether every character is a hexadecimal digit (no sign, no prefix: Godot's tokenizer reads digit by digit).
static func _is_hex(s: String) -> bool:
	for c: String in s:
		if not ((c >= "0" and c <= "9") or (c >= "a" and c <= "f") or (c >= "A" and c <= "F")):
			return false
	return true


static func _is_word(c: String) -> bool:
	return (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "_"


## One string literal from its opening quote at `i`: {"text", "end" (just past it), "lines" (the line breaks inside)}.
## As Godot 4.8's tokenizer reads it: a line break inside a one-line string is part of it (Godot accepts it), an escape
## it refuses, a bad hexadecimal digit or an unpaired UTF-16 surrogate logs an error.
static func _read_string(src: String, i: int, raw: bool, line: int) -> Dictionary:
	var n: int = src.length()
	var q: String = src[i]
	var triple: bool = src.substr(i, 3) == q + q + q
	var j: int = i + (3 if triple else 1)
	var text: String = ""
	var lines: int = 0
	## A UTF-16 lead surrogate waiting for its trail.
	var lead: int = 0
	while true:
		if j >= n:
			push_error("string_literals: line %d: an unterminated string" % line)
			break
		var ch: String = src[j]
		if ch != "\\" and lead != 0:
			push_error("string_literals: line %d: an unpaired lead surrogate" % line)
			lead = 0
		if triple and src.substr(j, 3) == q + q + q:
			j += 3
			break
		if not triple and ch == q:
			j += 1
			break
		if ch == "\n":
			lines += 1
			text += ch
			j += 1
			continue
		if ch != "\\":
			text += ch
			j += 1
			continue
		if j + 1 >= n:
			push_error("string_literals: line %d: an unterminated string" % line)
			j += 1
			break
		var e: String = src[j + 1]
		if raw:
			if e == q or e == "\\":
				text += "\\" + e
				j += 2
			else:
				text += "\\"
				j += 1
			continue
		j += 2
		var code: int = -1
		match e:
			"n":
				code = 10
			"t":
				code = 9
			"r":
				code = 13
			"a":
				code = 7
			"b":
				code = 8
			"f":
				code = 12
			"v":
				code = 11
			"\"", "'", "\\":
				code = e.unicode_at(0)
			"u", "U":
				var digits: int = 4 if e == "u" else 6
				var hex: String = src.substr(j, digits)
				if hex.length() != digits or not _is_hex(hex):
					push_error("string_literals: line %d: a bad unicode escape" % line)
				else:
					code = hex.hex_to_int()
				j += digits
			"\n":
				lines += 1
			"\r":
				if j < n and src[j] == "\n":
					j += 1
				lines += 1
			_:
				push_error("string_literals: line %d: an invalid escape \\%s" % [line, e])
		if code < 0:
			continue
		if code >= 0xD800 and code < 0xDC00:
			if lead != 0:
				push_error("string_literals: line %d: an unpaired lead surrogate" % line)
				lead = 0
				continue
			lead = code
			continue
		if code >= 0xDC00 and code < 0xE000:
			if lead == 0:
				push_error("string_literals: line %d: an unpaired trail surrogate" % line)
				continue
			code = (lead - 0xD800) * 0x400 + (code - 0xDC00) + 0x10000
			lead = 0
		elif lead != 0:
			push_error("string_literals: line %d: an unpaired lead surrogate" % line)
			lead = 0
		text += char(code)
	return {"text": text, "end": j, "lines": lines}
