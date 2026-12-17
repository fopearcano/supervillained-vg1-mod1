extends TestCase
## Port of tests/wordRules.test.ts (Letter: godot/src/systems/story/letter.gd; Rumour: godot/src/systems/story/
## rumour.gd), each it() as a test_* method; the TS's `seq(...values)` (a random source that returns `values` in turn,
## the last one over and over) is `_seq`.
## Then the fixture checks (scripts/godot/dump/word_rules.dump.ts, area word_rules), each exact (only + - * /, `%`, the
## comparisons, floor and mulberry32 make the numbers; -0 and NaN by their bits): `letter/table` (LETTER_SLOTS' 64
## combinations and odd picks, other slot lists: the text, the outcome for each debt, the words owned, the tone),
## `letter/new`, `letter/ids` (slotId, slotOf over the buttons' ids and texts the regex refuses), `letter/steps`
## (stepWord), `letter/picks` (letterPick sequences, the state after each pick), `rumour/shuffled` (Rng-seeded
## shuffles: the draws used, in order, and the order), `rumour/ticks` (rumourTick runs: the arrivals, every 30th step,
## the end) and `rumour/places` (rumourPlace sequences: the state after each tick or place; some start from a state made
## by hand, `from`: NaN and -0 pieces, NaN placed or tried, where `includes` is not a strict search).
## Godot-only: the letter's tables and picks again with every whole number handed as an int (`_ints`): JS has one kind
## of number, Godot two (`[1] == [1.0]` is false), and the rules read both alike.


## A random source that returns `values` in turn (the last one over and over).
static func _seq(values: Array) -> Callable:
	var at: Dictionary = {"k": 0}
	return func() -> float:
		var k: int = mini(int(at["k"]), values.size() - 1)
		at["k"] = int(at["k"]) + 1
		return float(values[k])


# --- describe("5.4 the letter's rules") --------------------------------------------------------------------------------

## The TS test's SLOTS (no `owns`).
static func _slots() -> Array:
	return [
		{"before": "AT ZARA WE ", "options": ["A", "B", "C"]},
		{"before": ", BY ", "options": ["NECESSITY", "THE DEBT"]},
	]


static func _counts() -> Array:
	var out: Array = []
	for s: Dictionary in _slots():
		out.append(float((s["options"] as Array).size()))
	return out


func test_starts_at_the_writing_table_every_slot_on_its_first_word_with_the_slots_and_send_to_press() -> void:
	var s: Letter.LetterState = Letter.new_letter(2.0)
	check_eq(s.picks, [0.0, 0.0] as Array[float], "picks")
	check_eq(s.phase, "write")
	check_bits(s.sent, 0.0, "sent")
	check_eq(Letter.letter_buttons(s), ["slot0", "slot1", "send"] as Array[String])
	check_eq(Letter.letter_default(s), "send")
	check_eq(Letter.letter_text(_slots(), s.picks), "AT ZARA WE A, BY NECESSITY.")


func test_steps_a_word_on_or_back_wrapping_round_both_ways() -> void:
	check_bits(Letter.step_word(0.0, 4.0, false), 1.0)
	check_bits(Letter.step_word(3.0, 4.0, false), 0.0)
	check_bits(Letter.step_word(0.0, 4.0, true), 3.0)
	check_bits(Letter.step_word(2.0, 4.0, true), 1.0)
	check_eq(Letter.slot_id(2.0), "slot2")
	check_bits(Letter.slot_of("slot2"), 2.0)
	check_bits(Letter.slot_of("send"), -1.0)
	check_bits(Letter.slot_of("slotx"), -1.0)


func test_changes_words_while_writing_sends_goes_back_to_the_table_and_ends_when_the_answer_is_heard_out() -> void:
	var counts: Array = _counts()
	var s: Letter.LetterState = Letter.new_letter(2.0)
	check_eq(Letter.letter_pick(s, "slot1", counts), "word")
	check_eq(s.picks, [0.0, 1.0] as Array[float])
	check_eq(Letter.letter_pick(s, "slot0", counts, true), "word")
	check_eq(s.picks, [2.0, 1.0] as Array[float])
	check_eq(Letter.letter_text(_slots(), s.picks), "AT ZARA WE C, BY THE DEBT.")
	# HEAR THE ANSWER OUT belongs to the answer: nothing while writing.
	check_eq(Letter.letter_pick(s, "accept", counts), null)
	check_eq(Letter.letter_pick(s, "send", counts), "sent")
	check_eq(s.phase, "answer")
	check_bits(s.sent, 1.0)
	check_eq(Letter.letter_buttons(s), ["again", "accept"] as Array[String])
	check_eq(Letter.letter_default(s), "accept")
	# The words cannot change while the answer is read.
	check_eq(Letter.letter_pick(s, "slot0", counts), null)
	check_eq(s.picks, [2.0, 1.0] as Array[float])
	check_eq(Letter.letter_pick(s, "again", counts), "again")
	check_eq(s.phase, "write")
	check_eq(Letter.letter_pick(s, "send", counts), "sent")
	check_bits(s.sent, 2.0)
	check_eq(Letter.letter_pick(s, "accept", counts), "accepted")


func test_names_the_debt_only_with_that_word_in_that_slot() -> void:
	var debt: Dictionary = {"slot": 1.0, "word": 1.0}
	check_eq(Letter.letter_outcome([0.0, 1.0], debt), "named")
	check_eq(Letter.letter_outcome([2.0, 1.0], debt), "named")
	check_eq(Letter.letter_outcome([1.0, 0.0], debt), "necessity")
	check_eq(Letter.letter_outcome([0.0, 3.0], debt), "necessity")


func test_reads_the_whole_letter_honest_when_every_word_owns_what_was_done_excusing_when_none_does_else_mixed() -> void:
	# The table's shape: the deed and its cause own it by one word each, the penance by two.
	var owns: Array = [
		{"before": "", "options": ["A", "B", "C", "D"], "owns": [1.0]},
		{"before": "", "options": ["A", "B", "C", "D"], "owns": [1.0]},
		{"before": "", "options": ["A", "B", "C", "D"], "owns": [0.0, 1.0]},
	]
	check_bits(Letter.letter_owned(owns, [1.0, 1.0, 0.0]), 3.0)
	check_bits(Letter.letter_owned(owns, [1.0, 0.0, 0.0]), 2.0)
	check_bits(Letter.letter_owned(owns, [0.0, 0.0, 0.0]), 1.0)
	check_bits(Letter.letter_owned(owns, [0.0, 0.0, 3.0]), 0.0)
	check_eq(Letter.letter_tone(owns, [1.0, 1.0, 0.0]), "honest")
	check_eq(Letter.letter_tone(owns, [1.0, 1.0, 1.0]), "honest")
	check_eq(Letter.letter_tone(owns, [0.0, 0.0, 3.0]), "excusing")
	check_eq(Letter.letter_tone(owns, [2.0, 3.0, 2.0]), "excusing")
	check_eq(Letter.letter_tone(owns, [0.0, 0.0, 0.0]), "mixed")
	check_eq(Letter.letter_tone(owns, [0.0, 1.0, 3.0]), "mixed")
	# A slot without `owns` never owns: the test table above has none.
	check_bits(Letter.letter_owned(_slots(), [1.0, 1.0]), 0.0)
	check_eq(Letter.letter_tone(_slots(), [1.0, 1.0]), "excusing")
	# `named` stays the second word's alone: this letter names the debt and is mixed.
	check_eq(Letter.letter_outcome([0.0, 1.0, 3.0], {"slot": 1.0, "word": 1.0}), "named")
	check_eq(Letter.letter_tone(owns, [0.0, 1.0, 3.0]), "mixed")


# --- describe("6.2 the rumour's rules") --------------------------------------------------------------------------------

func test_shuffles_from_the_last_index_one_draw_a_swap_into_an_order_of_every_piece() -> void:
	# Every draw 0: each piece swapped with the first; they arrive 1, 2, 3, 4, 5, 0.
	check_eq(Rumour.shuffled(6.0, _seq([0.0])), [1.0, 2.0, 3.0, 4.0, 5.0, 0.0] as Array[float])
	# Every draw near 1: nothing moves.
	check_eq(Rumour.shuffled(6.0, _seq([0.99])), [0.0, 1.0, 2.0, 3.0, 4.0, 5.0] as Array[float])
	check_eq(Rumour.shuffled(6.0, _seq([0.99, 0.99, 0.99, 0.99, 0.0])), [1.0, 0.0, 2.0, 3.0, 4.0, 5.0] as Array[float])
	var draws: Dictionary = {"n": 0}
	var counted: Callable = func() -> float:
		draws["n"] = int(draws["n"]) + 1
		return 0.37
	var order: Array[float] = Rumour.shuffled(6.0, counted)
	check_eq(draws["n"], 5)
	# [...order].sort(): a copy, sorted as texts (one digit each: as numbers).
	var sorted: Array[float] = order.duplicate()
	sorted.sort()
	check_eq(sorted, [0.0, 1.0, 2.0, 3.0, 4.0, 5.0] as Array[float])


func test_brings_the_first_piece_at_once_then_one_every_every_seconds_and_no_more_than_there_are() -> void:
	var s: Rumour.RumourState = Rumour.new_rumour(3.0, _seq([0.99]))
	var arrivals: Array = []
	for k: int in 40:
		if Rumour.rumour_tick(s, 0.25, 1.0):
			arrivals.append(k)
	check_eq(arrivals, [0, 4, 8])
	check_bits(s.arrived, 3.0)
	check_eq(Rumour.rumour_waiting(s), [0.0, 1.0, 2.0] as Array[float])


func test_places_the_pieces_in_the_order_they_happened_only_and_is_whole_when_every_one_is_placed() -> void:
	var s: Rumour.RumourState = Rumour.new_rumour(3.0, _seq([0.0]))  # they arrive 1, 2, 0
	Rumour.rumour_tick(s, 0.0, 1.0)
	check_eq(Rumour.rumour_waiting(s), [1.0] as Array[float])
	# Piece 1 came later than piece 0; piece 0 has not arrived yet.
	check_eq(Rumour.rumour_place(s, 1.0), false)
	check_eq(Rumour.rumour_place(s, 0.0), false)
	Rumour.rumour_tick(s, 1.0, 1.0)
	Rumour.rumour_tick(s, 1.0, 1.0)
	check_eq(Rumour.rumour_waiting(s), [1.0, 2.0, 0.0] as Array[float])
	check_bits(Rumour.rumour_next(s), 0.0)
	check_eq(Rumour.rumour_place(s, 2.0), false)
	check_eq(Rumour.rumour_place(s, 0.0), true)
	check_eq(Rumour.rumour_waiting(s), [1.0, 2.0] as Array[float])
	check_eq(Rumour.rumour_place(s, 0.0), false)
	check_eq(Rumour.rumour_place(s, 1.0), true)
	check_eq(Rumour.rumour_done(s), false)
	check_eq(Rumour.rumour_place(s, 2.0), true)
	check_eq(s.placed, [0.0, 1.0, 2.0] as Array[float])
	check_eq(Rumour.rumour_done(s), true)
	check_eq(Rumour.rumour_waiting(s), [] as Array[float])


func test_counts_a_piece_picked_out_of_turn_once_while_the_same_piece_is_next_none_for_a_piece_not_arrived_or_already_placed() -> void:
	var s: Rumour.RumourState = Rumour.new_rumour(3.0, _seq([0.0]))  # they arrive 1, 2, 0
	check_bits(s.mistakes, 0.0)
	check_eq(s.tried, [] as Array[float])
	Rumour.rumour_tick(s, 0.0, 1.0)
	# Piece 0 has not arrived: refused, no slip.
	check_eq(Rumour.rumour_place(s, 0.0), false)
	check_bits(s.mistakes, 0.0)
	Rumour.rumour_tick(s, 1.0, 1.0)
	Rumour.rumour_tick(s, 1.0, 1.0)
	check_eq(Rumour.rumour_waiting(s), [1.0, 2.0, 0.0] as Array[float])
	# Piece 1 came later: a slip; again (a double tap, the blinking piece tapped again): no more.
	check_eq(Rumour.rumour_place(s, 1.0), false)
	check_bits(s.mistakes, 1.0)
	check_eq(Rumour.rumour_place(s, 1.0), false)
	check_bits(s.mistakes, 1.0)
	# Another piece that came later: a second slip.
	check_eq(Rumour.rumour_place(s, 2.0), false)
	check_bits(s.mistakes, 2.0)
	check_eq(s.tried, [1.0, 2.0] as Array[float])
	# The right piece: placed, and the slips counted for it are forgotten (not the count).
	check_eq(Rumour.rumour_place(s, 0.0), true)
	check_eq(s.tried, [] as Array[float])
	check_bits(s.mistakes, 2.0)
	# 1 is next now: 2 out of turn again is a new slip; 0, placed already, is none.
	check_eq(Rumour.rumour_place(s, 2.0), false)
	check_bits(s.mistakes, 3.0)
	check_eq(Rumour.rumour_place(s, 0.0), false)
	check_bits(s.mistakes, 3.0)
	check_eq(Rumour.rumour_place(s, 1.0), true)
	check_eq(Rumour.rumour_place(s, 2.0), true)
	check_eq(Rumour.rumour_done(s), true)
	check_bits(s.mistakes, 3.0)


# --- the fixtures (scripts/godot/dump/word_rules.dump.ts) --------------------------------------------------------------

## Where `got` and `want` first differ ("" when they agree): Arrays item by item, numbers by their bits (any NaN equals
## any NaN, -0 is not 0), the rest exactly (a String, a bool, null).
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s (%s), want %s (%s)" % [path, JsNumber.to_str(a), JsNumber.bits(a), JsNumber.to_str(b), JsNumber.bits(b)]
	if gt == TYPE_ARRAY and wt == TYPE_ARRAY:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga), str(wa)]
		for k: int in ga.size():
			var d: String = _diff(ga[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


## `v` with every whole number in it (finite, not -0, at most 2^53 in size) an int, through Arrays and Dictionaries.
static func _ints(v: Variant) -> Variant:
	if v is float:
		var x: float = v
		var minus_zero: bool = x == 0.0 and JsNumber.raw(x) != 0
		if is_finite(x) and floorf(x) == x and absf(x) <= 9007199254740992.0 and not minus_zero:
			return int(x)
		return x
	if v is Array:
		var out: Array = []
		for item: Variant in v:
			out.append(_ints(item))
		return out
	if v is Dictionary:
		var src: Dictionary = v
		var dict: Dictionary = {}
		for key: Variant in src:
			dict[key] = _ints(src[key])
		return dict
	return v


## A Rng's `next` that keeps its draws, in order, in `draws`.
static func _recorded(seed_value: float, draws: Array) -> Callable:
	var rng: Rng = Rng.new(seed_value)
	return func() -> float:
		var x: float = rng.next()
		draws.append(x)
		return x


func test_the_letter_table_is_the_ts_text_outcome_owned_and_tone_for_every_combination() -> void:
	var tables: Array = Fixtures.load("word_rules/letter/table")
	check_eq(tables.size(), 7, "tables")
	var names: Array = []
	for t: Dictionary in tables:
		names.append(t["name"])
		var slots: Array = t["slots"]
		var debts: Array = t["debts"]
		for row: Array in t["rows"]:
			var picks: Array = row[0]
			var outcomes: Array = []
			for debt: Dictionary in debts:
				outcomes.append(Letter.letter_outcome(picks, debt))
			var got: Array = [picks, Letter.letter_text(slots, picks), outcomes, Letter.letter_owned(slots, picks),
				Letter.letter_tone(slots, picks)]
			var d: String = _diff(got, row, "%s %s" % [t["name"], str(picks)])
			check_eq(d, "")
	check_eq(names, ["letter", "no owns", "one slot", "all owning", "the test's owns", "NaN owns", "empty"])
	# LETTER_SLOTS' 64 combinations (and 14 odd picks), each tone met.
	var letter: Dictionary = tables[0]
	check_eq((letter["rows"] as Array).size(), 64 + 14, "the letter's rows")
	var tones: Dictionary = {}
	for row: Array in letter["rows"]:
		tones[row[4]] = true
	check_eq(tones.keys().size(), 3, "every tone")


## Godot-only: the table and the picks with their slots, picks, debts and counts handed as ints where whole
## (LETTER_SLOTS' `owns`, the picks, a debt's slot and word, the counts): the same texts, outcomes, words owned, tones
## and states. Three rounds: the slots and debts as ints (the picks floats), the picks as ints (the slots floats), both
## (Godot's `[1].has(1.0)` is false: an `owns` of ints must still own a pick of floats, and the other way round).
func test_the_letter_reads_whole_numbers_given_as_ints_as_the_same_numbers() -> void:
	var tables: Array = Fixtures.load("word_rules/letter/table")
	var ints: int = 0
	for round_k: int in 3:
		for t: Dictionary in tables:
			var slots: Array = t["slots"] if round_k == 1 else _ints(t["slots"])
			var debts: Array = t["debts"] if round_k == 1 else _ints(t["debts"])
			for row: Array in t["rows"]:
				var picks: Array = row[0] if round_k == 0 else _ints(row[0])
				for p: Variant in picks:
					if p is int:
						ints += 1
				var outcomes: Array = []
				for debt: Dictionary in debts:
					outcomes.append(Letter.letter_outcome(picks, debt))
				var got: Array = [row[0], Letter.letter_text(slots, picks), outcomes, Letter.letter_owned(slots, picks),
					Letter.letter_tone(slots, picks)]
				check_eq(_diff(got, row, "%s %s (ints, round %d)" % [t["name"], str(picks), round_k]), "")
	check(ints > 400, "%d picks handed as ints" % ints)
	var seqs: Array = Fixtures.load("word_rules/letter/picks")
	for seq: Dictionary in seqs:
		var s: Letter.LetterState = Letter.new_letter(seq["slots"])
		var counts: Array = _ints(seq["counts"])
		var ops: Array = seq["ops"]
		var out: Array = seq["out"]
		for k: int in ops.size():
			var e: Variant = Letter.letter_pick(s, ops[k][0], counts, ops[k][1])
			var got: Array = [e, s.picks, s.phase, s.sent, Letter.letter_buttons(s), Letter.letter_default(s)]
			var d: String = _diff(got, out[k], "%s, pick %d (%s, counts as ints)" % [seq["name"], k + 1, JSON.stringify(ops[k])])
			check_eq(d, "")
			if d != "":
				break


func test_new_letter_is_the_ts() -> void:
	var rows: Array = Fixtures.load("word_rules/letter/new")
	check_eq(rows.size(), 10, "rows")
	for row: Array in rows:
		var s: Letter.LetterState = Letter.new_letter(row[0])
		var got: Array = [row[0], s.picks, s.phase, s.sent, Letter.letter_buttons(s), Letter.letter_default(s)]
		check_eq(_diff(got, row, "newLetter(%s)" % JsNumber.to_str(row[0])), "")


func test_slot_ids_are_the_ts_slot_id_and_slot_of_with_the_regex_and_number() -> void:
	var f: Dictionary = Fixtures.load("word_rules/letter/ids")
	check_eq((f["slotId"] as Array).size(), 21, "slotId rows")
	for row: Array in f["slotId"]:
		check_eq(Letter.slot_id(row[0]), row[1], "slotId(%s)" % JsNumber.bits(row[0]))
	check_eq((f["slotOf"] as Array).size(), 41, "slotOf rows")
	for row: Array in f["slotOf"]:
		var got: float = Letter.slot_of(row[0])
		var label: String = "slotOf(%s)" % JSON.stringify(row[0])
		# Digits past 2^53 leave Clinger's fast path: JsJson.string_to_number reads them through Godot's String.to_float,
		# within an ulp (its header; README, D8): "slot9007199254740993" is 2^53 + 1, a tie JS rounds to even. The game's
		# ids are slot0..slot2.
		if absf(float(row[1])) >= 9007199254740992.0:
			check_near(got, row[1], label)
		else:
			check_eq(_diff(got, row[1], label), "")


func test_step_word_is_the_ts_both_ways() -> void:
	var rows: Array = Fixtures.load("word_rules/letter/steps")
	check_eq(rows.size(), 13 * 7 * 2, "rows")
	for row: Array in rows:
		var got: float = Letter.step_word(row[0], row[1], row[2])
		check_eq(_diff(got, row[3], "stepWord(%s, %s, %s)" % [JsNumber.bits(row[0]), JsNumber.bits(row[1]), row[2]]), "")


func test_the_letter_picks_are_the_ts_the_state_after_each_pick() -> void:
	var seqs: Array = Fixtures.load("word_rules/letter/picks")
	check_eq(seqs.size(), 8 + 4, "sequences")
	var events: Dictionary = {}
	for seq: Dictionary in seqs:
		var s: Letter.LetterState = Letter.new_letter(seq["slots"])
		var counts: Array = seq["counts"]
		var ops: Array = seq["ops"]
		var out: Array = seq["out"]
		check_eq(out.size(), ops.size(), seq["name"])
		for k: int in ops.size():
			var e: Variant = Letter.letter_pick(s, ops[k][0], counts, ops[k][1])
			events[e] = true
			var got: Array = [e, s.picks, s.phase, s.sent, Letter.letter_buttons(s), Letter.letter_default(s)]
			var d: String = _diff(got, out[k], "%s, pick %d (%s)" % [seq["name"], k + 1, JSON.stringify(ops[k])])
			check_eq(d, "")
			if d != "":
				break
	# Every event met, and nothing (null).
	check_eq(events.size(), 5, "events: %s" % str(events.keys()))


func test_shuffled_is_the_ts_with_the_same_draws_n_minus_1_of_them() -> void:
	var rows: Array = Fixtures.load("word_rules/rumour/shuffled")
	check_eq(rows.size(), 12 * 7, "rows")
	for row: Dictionary in rows:
		var draws: Array = []
		var order: Array[float] = Rumour.shuffled(row["n"], _recorded(row["seed"], draws))
		var label: String = "shuffled(%s) seed %s" % [JsNumber.to_str(row["n"]), JsNumber.to_str(row["seed"])]
		check_eq(_diff(draws, row["draws"], label + ": the draws"), "")
		check_eq(_diff(order, row["order"], label + ": the order"), "")
		check_eq(draws.size(), maxi(0, order.size() - 1), label + ": n - 1 draws")


func test_the_rumour_ticks_are_the_ts() -> void:
	var runs: Array = Fixtures.load("word_rules/rumour/ticks")
	check_eq(runs.size(), 7 + 7, "runs")
	for run: Dictionary in runs:
		# (The Rng held here: a bound method does not keep its object alive.)
		var rng: Rng = Rng.new(run["seed"])
		var s: Rumour.RumourState = Rumour.new_rumour(run["n"], rng.next)
		var label: String = "n %s, dt %s, every %s" % [JsNumber.to_str(run["n"]), JsNumber.to_str(run["dt"]),
			JsNumber.to_str(run["every"])]
		check_eq(_diff(s.order, run["order"], label + ": the order"), "")
		var arrivals: Array = []
		var marks: Array = []
		for k: int in range(1, int(run["steps"]) + 1):
			if Rumour.rumour_tick(s, run["dt"], run["every"]):
				arrivals.append([k, s.arrived, s.arrive_t])
			if k % 30 == 0:
				marks.append([k, s.arrived, s.arrive_t])
		check_eq(_diff(arrivals, run["arrivals"], label + ": the arrivals"), "")
		check_eq(_diff(marks, run["marks"], label + ": every 30th step"), "")
		check_eq(_diff([s.arrived, s.arrive_t], run["end"], label + ": the end"), "")


func test_the_rumour_places_are_the_ts_the_state_after_each_tick_or_place() -> void:
	var seqs: Array = Fixtures.load("word_rules/rumour/places")
	check_eq(seqs.size(), 11 + 2 + 6, "sequences")
	var slips: float = 0.0
	var done: int = 0
	var by_hand: int = 0
	for seq: Dictionary in seqs:
		var s: Rumour.RumourState
		if seq.get("from") != null:
			# A state made by hand (the dump's stateSeq; the game never makes one): NaN and -0 pieces, NaN placed or tried.
			var start: Dictionary = seq["from"]
			s = Rumour.RumourState.new()
			s.order.assign(start["order"])
			s.placed.assign(start["placed"])
			s.arrived = start["arrived"]
			s.arrive_t = start["arriveT"]
			s.mistakes = start["mistakes"]
			s.tried.assign(start["tried"])
			by_hand += 1
		else:
			# (The Rng held here while newRumour draws: a bound method does not keep its object alive.)
			var rng: Rng = Rng.new(seq["seed"])
			s = Rumour.new_rumour(seq["n"], rng.next)
		check_eq(_diff(s.order, seq["order"], "%s: the order" % seq["name"]), "")
		var ops: Array = seq["ops"]
		var out: Array = seq["out"]
		check_eq(out.size(), ops.size(), seq["name"])
		for k: int in ops.size():
			var op: Array = ops[k]
			var result: bool = false
			if op[0] == "arrived":
				# (A state set by hand, as the dump does: slice's end below 0, a fraction, NaN, the infinities.)
				s.arrived = op[1]
			else:
				result = Rumour.rumour_tick(s, op[1], op[2]) if op[0] == "tick" else Rumour.rumour_place(s, op[1])
			var got: Array = [result, s.placed, s.mistakes, s.tried, Rumour.rumour_waiting(s), Rumour.rumour_next(s),
				Rumour.rumour_done(s), s.arrived, s.arrive_t]
			var d: String = _diff(got, out[k], "%s, op %d (%s)" % [seq["name"], k + 1, str(op)])
			check_eq(d, "")
			if d != "":
				break
		slips += s.mistakes
		if Rumour.rumour_done(s):
			done += 1
	check(slips >= 20.0, "%s slips in the sequences" % JsNumber.to_str(slips))
	check(done >= 5, "%d sequences done" % done)
	check_eq(by_hand, 2, "sequences from a state made by hand")
