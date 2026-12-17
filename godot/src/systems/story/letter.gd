## Port of src/systems/story/letter.ts
## 5.4, the barons' letter to Rome, pure (the game: story/minigames/words.gd WordGames.LetterGame; tested in
## godot/tests/unit/test_word_rules.gd). The letter is written from the words on the writing table: each slot
## holds one of its words, stepped on or back and wrapping round. READ IT ALOUD AND SEND IT sends
## it and the answer comes back from Rome; WRITE IT AGAIN goes back to the table; HEAR THE ANSWER
## OUT ends it. It cannot be lost. The whole letter reads honest, mixed or excusing (`letter_tone`):
## each slot's word either owns what was done (`LetterSlot.owns`) or excuses it, and the letter is
## honest when every word owns it, excusing when none does. `named` / `necessity` (letter_outcome)
## stays the second word's alone: the letter named the debt if one slot holds one word (the
## script's DEBT), else it pleaded necessity.
##
## Godot: the TS interface LetterSlot is a Dictionary {"before": String, "options": Array of Strings, "owns"?: Array of
## floats} (an absent `owns`: no word owns it); the interface LetterState is the inner class `LetterState` (its picks
## kept as floats: game numbers); LetterPhase ("write" | "answer"), LetterEvent ("word" | "sent" | "again" | "accepted",
## or null: the TS's null), LetterOutcome ("named" | "necessity") and LetterTone ("honest" | "mixed" | "excusing") are
## Strings with the TS text. `includes` is JS's (SameValueZero: `_includes`). An array read past its end (or at a key
## that is no index) gives the TS's undefined: "undefined" in the letter's text (`_word`), NaN in a sum (`_at`), equal
## to no number and in no list of numbers. `${k}` of a number is `JsJson.number_text`; `Number(text)` is
## `JsJson.string_to_number`; the regex /^slot\d+$/ is `_SLOT` in PCRE.
class_name Letter
extends RefCounted


## One slot of the letter (the TS interface LetterSlot, a Dictionary): "before", the text before it; "options", the
## words it can hold; "owns" (optional), the words that own what was done (the deed, its cause, the penance); the
## others excuse it. None: no word owns it.

## Writing at the table ("write"), or the answer from Rome come back ("answer"): LetterPhase.

class LetterState:
	extends RefCounted
	## Each slot's word: an index into its options.
	var picks: Array[float] = []
	var phase: String = "write"
	## Letters sent so far (the answer is numbered by it).
	var sent: float = 0.0


## What a pick did (LetterEvent): a word changed ("word"), the letter sent ("sent"), back to the table ("again"), the
## answer heard out ("accepted": the end), or nothing (null).

## How the letter ended (LetterOutcome): the debt named outright ("named"), or necessity pleaded ("necessity").

## How the whole letter reads (LetterTone): every word owns what was done ("honest"), some do ("mixed"), or none (it
## excuses it: "excusing").

static func new_letter(slots: float) -> LetterState:
	var s: LetterState = LetterState.new()
	# Array.from({ length: slots }, () => 0)
	for _k: int in _length(slots):
		s.picks.append(0.0)
	s.phase = "write"
	s.sent = 0.0
	return s


## The button of slot `k` (`slot0`, `slot1`...; the ids scripts/story-smoke.mjs presses).
static func slot_id(k: float) -> String:
	return "slot" + JsJson.number_text(k)


## /^slot\d+$/ in PCRE: `\d` is [0-9] (JS's, ASCII only), `$` is `\z` (PCRE's `$` also matches before a final line
## break, JS's does not).
static var _SLOT: RegEx = RegEx.create_from_string("^slot[0-9]+\\z")


## The slot a button changes, or -1 (SEND, WRITE IT AGAIN, HEAR THE ANSWER OUT).
static func slot_of(id: String) -> float:
	return JsJson.string_to_number(id.substr(4)) if _SLOT.search(id) != null else -1.0


## The buttons of the phase, top to bottom: the slots then SEND; or WRITE IT AGAIN then HEAR THE ANSWER OUT.
static func letter_buttons(s: LetterState) -> Array[String]:
	var out: Array[String] = []
	if s.phase == "write":
		for k: int in s.picks.size():
			out.append(slot_id(k))
		out.append("send")
	else:
		out.append("again")
		out.append("accept")
	return out


## The button a confirm key lights up first, while no highlight shows: SEND, then HEAR THE ANSWER OUT.
static func letter_default(s: LetterState) -> String:
	return "send" if s.phase == "write" else "accept"


## Word `pick` of `count`, one on (or one back), wrapping round.
static func step_word(pick: float, count: float, back: bool) -> float:
	return JsMath.rem(pick + (count - 1.0 if back else 1.0), count)


## Button `id` picked (`back`: a slot stepped backwards): what it did. `counts` is each slot's
## number of words. A button of the other phase does nothing.
static func letter_pick(s: LetterState, id: String, counts: Array, back: bool = false) -> Variant:
	if s.phase == "write":
		var k: float = slot_of(id)
		if k >= 0.0 and k < s.picks.size():
			var i: int = int(k)
			s.picks[i] = step_word(s.picks[i], _at(counts, k), back)
			return "word"
		if id == "send":
			s.sent += 1.0
			s.phase = "answer"
			return "sent"
		return null
	if id == "again":
		s.phase = "write"
		return "again"
	return "accepted" if id == "accept" else null


## The letter as it stands: each slot's text, then its word, and a full stop.
static func letter_text(slots: Array, picks: Array) -> String:
	var parts: PackedStringArray = []
	for k: int in slots.size():
		var slot: Dictionary = slots[k]
		parts.append(String(slot["before"]) + _word(slot["options"], _at(picks, k)))
	return "".join(parts) + "."


## Named if slot `debt.slot` holds word `debt.word`, else necessity.
static func letter_outcome(picks: Array, debt: Dictionary) -> String:
	return "named" if _at(picks, float(debt["slot"])) == float(debt["word"]) else "necessity"


## How many of the letter's words own what was done (a slot without `owns` never does).
static func letter_owned(slots: Array, picks: Array) -> float:
	var n: float = 0.0
	for k: int in slots.size():
		# s.owns?.includes(picks[k]!) ?? false (picks[k] past the end, undefined, is in no list of numbers)
		var owns: Variant = (slots[k] as Dictionary).get("owns")
		if owns != null and k < picks.size() and _includes(owns, float(picks[k])):
			n += 1.0
	return n


## The whole letter: honest if every word owns what was done, excusing if none does, else mixed.
static func letter_tone(slots: Array, picks: Array) -> String:
	var n: float = letter_owned(slots, picks)
	return "honest" if n == slots.size() else ("excusing" if n == 0.0 else "mixed")


# --- Godot-only helpers (JS semantics) ---------------------------------------------------------------------------------

## `Array.from({ length })`'s ToLength of a count: whole, at least 0.
static func _length(x: float) -> int:
	if not (x > 0.0):
		return 0
	return int(floorf(x))


## `list[k]` read as a number: the TS's undefined (k past the end, below 0, or no whole number) is NaN, which it turns
## into in a sum and which equals no number (-0 reads item 0, as JS's key "0").
static func _at(list: Array, k: float) -> float:
	if k >= 0.0 and k < list.size() and floorf(k) == k:
		return float(list[int(k)])
	return NAN


## `${options[pick]}`: the word, or "undefined" where the TS's index reads past the options (NaN included).
static func _word(options: Array, pick: float) -> String:
	if pick >= 0.0 and pick < options.size() and floorf(pick) == pick:
		return String(options[int(pick)])
	return "undefined"


## Array.prototype.includes of a number (SameValueZero: NaN finds NaN, 0 finds -0) in a list of numbers.
static func _includes(list: Array, x: float) -> bool:
	for v: Variant in list:
		if (v is float or v is int) and (float(v) == x or (is_nan(float(v)) and is_nan(x))):
			return true
	return false
