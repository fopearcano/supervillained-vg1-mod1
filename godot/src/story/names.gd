## Port of src/story/names.ts
## The names shown in yellow in the card texts and the period words coloured in the dialogue box (tested against every
## say line and card text of the chapters: godot/tests/unit/test_cards.gd, fixtures story_text/*).
##
## (A module with no class: `class_name Names`, its functions static. The set NAMES is a Dictionary used as a set;
## OLD_WORDS an Array[String]. A span is PixelText's `{"text": String, "color": String}` (the TS `Span`); a range
## `[start, end)` a two-int Array. Renamed (GDScript names): `oldWordRanges`, `withOldWords`, `withNames` are the
## statics `old_word_ranges`, `with_old_words`, `with_names`; the module's private `isLetter` is `_is_letter`, the
## closure `push` of withNames the static `_push`. Positions count characters (Godot's code points; JS counts UTF-16
## units: the same for every text of the game, none lies outside the Basic Multilingual Plane).)
class_name Names
extends RefCounted

## Names shown in yellow in the story's card texts (level intros, scene cards, the Professor,
## the ending): the cast and the historical people. Whole words; a possessive ('S) counts.
## Places are not names here.
const NAMES: Dictionary = {
	# The cast
	"ZAMPANO": true,
	"BAGNASKIZ": true,
	"SANTINA": true,
	"JACK": true,
	"WATSON": true,
	"SBRIMBRULON": true,
	"CONFUSIONE": true,
	"PROFESSOR": true,
	"ALEX": true,
	"BEARDER": true,
	# History (the Fourth Crusade: docs/STORY.md)
	"ALEAUME": true,
	"ALEXIOS": true,
	"BONIFACE": true,
	"CHONIATES": true,
	"CLARI": true,
	"DANDOLO": true,
	"FULK": true,
	"GEOFFROI": true,
	"INNOCENT": true,
	"ISAAC": true,
	"MOURTZOUPHLOS": true,
	"NIKETAS": true,
	"PIERRE": true,
	"D'AMIENS": true,
	"ROBERT": true,
	"SAINT-POL": true,
	"VILLEHARDOUIN": true,
}

## Period words the dream's characters use, taken from Alessandro Barbero's lecture on the Fourth
## Crusade and the chronicles it quotes (docs/STORY-SOURCES.md, "Period words"). Shown in
## OLD_WORD_COLOR in the dialogue box. Whole words; a longer phrase wins over a shorter one.
const OLD_WORDS: Array[String] = [
	"THE HOLY VOYAGE",
	"THE GENERAL PASSAGE",
	"CRUCESIGNATI",
	"PILGRIMS",
	"MESSIRE",
	"DROMONS",
	"UISSIERS",
	"A WEIGHT OF SILVER",
	"OUR COMPANY",
	"IN THRALL TO THE TURKS",
	"OUTREMER",
	"THE LOMBARD",
	"LI RIKE HOMME",
	"LI POVRE CHEVALIER",
	"IN GOD'S NAME",
	"THOSE OF THE WEST",
	"LATINS",
	"BARBARIANS",
	"ROMANS",
	"THE YEAR 6711",
	"ON THE SAINTS",
	"MERVEILLE",
]

## Colour of the period words in the dialogue box (parchment amber; names in cards stay yellow).
const OLD_WORD_COLOR: String = "#ffb45a"

## `/([A-Z][A-Z'-]*)/`: the words withNames looks up (an ASCII capital, then capitals, apostrophes and hyphens).
static var _WORD: RegEx = RegEx.create_from_string("[A-Z][A-Z'-]*")


## The character at `at` (undefined outside the text: false) is a capital, a digit or an apostrophe
## (`/[A-Z0-9']/.test(ch)`).
static func _is_letter(text: String, at: int) -> bool:
	if at < 0 or at >= text.length():
		return false
	var c: int = text.unicode_at(at)
	return (c >= 0x41 and c <= 0x5A) or (c >= 0x30 and c <= 0x39) or c == 0x27


## [start, end) of every period word in `text`, in order, never overlapping.
static func old_word_ranges(text: String) -> Array[Array]:
	var found: Array[Array] = []
	var words: Array[String] = OLD_WORDS.duplicate()
	StableSort.sort(words, func(a: String, b: String) -> float: return float(b.length() - a.length()))
	for w: String in words:
		var at: int = text.find(w)
		while at >= 0:
			var end: int = at + w.length()
			var skip: bool = Names._is_letter(text, at - 1) or Names._is_letter(text, end)
			if not skip:
				for r: Array in found:
					if at < int(r[1]) and end > int(r[0]):
						skip = true
						break
			if not skip:
				found.push_back([at, end])
			at = text.find(w, at + 1)
	StableSort.sort(found, func(a: Array, b: Array) -> float: return float(int(a[0]) - int(b[0])))
	return found


## The first `shown` characters of a dialogue line as spans, with the period words in
## `word_color` (the typewriter reveals them already coloured).
static func with_old_words(text: String, shown: float, color: String, word_color: String = OLD_WORD_COLOR) -> Array:
	var spans: Array = []
	var end: float = JsMath.max(0.0, JsMath.min(shown, text.length()))
	var at: float = 0.0
	for r: Array in Names.old_word_ranges(text):
		var a: float = float(r[0])
		var b: float = float(r[1])
		if a >= end:
			break
		if a > at:
			spans.push_back({"text": Names._slice(text, at, a), "color": color})
		spans.push_back({"text": Names._slice(text, a, JsMath.min(b, end)), "color": word_color})
		at = JsMath.min(b, end)
	if at < end:
		spans.push_back({"text": Names._slice(text, at, end), "color": color})
	return spans


## The text as spans, with the names in `name_color`.
static func with_names(text: String, color: String, name_color: String = Config.C.yellow) -> Array:
	var spans: Array = []
	# `text.split(/([A-Z][A-Z'-]*)/)`: the text between the words, and each word (a split on a capturing group).
	var parts: Array[String] = []
	var at: int = 0
	for m: RegExMatch in _WORD.search_all(text):
		parts.push_back(text.substr(at, m.get_start() - at))
		parts.push_back(m.get_string())
		at = m.get_end()
	parts.push_back(text.substr(at))
	for part: String in parts:
		if part.is_empty():
			continue
		# `part.replace(/'S$/, '').replace(/'$/, '')`.
		var bare: String = part
		if bare.ends_with("'S"):
			bare = bare.substr(0, bare.length() - 2)
		if bare.ends_with("'"):
			bare = bare.substr(0, bare.length() - 1)
		Names._push(spans, part, name_color if NAMES.has(bare) else color)
	return spans


## withNames' `push`: the text joins the last span when it has the same colour.
static func _push(spans: Array, t: String, c: String) -> void:
	var last: Variant = null if spans.is_empty() else spans[spans.size() - 1]
	if last != null and str((last as Dictionary)["color"]) == c:
		(last as Dictionary)["text"] = str((last as Dictionary)["text"]) + t
	else:
		spans.push_back({"text": t, "color": c})


## `text.slice(a, b)` for 0 <= a, b <= the text's length (JS truncates fractional positions).
static func _slice(text: String, a: float, b: float) -> String:
	var from: int = int(a)
	var to: int = int(b)
	return text.substr(from, to - from) if to > from else ""
