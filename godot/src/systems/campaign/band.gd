## Port of src/systems/campaign/band.ts
## Zampanò's One-Dog Band (pure, tested): six ordinary things whose sounds he remembers, found in
## the story, and the Professor's radiator that keeps time. The finds are optional: they never touch
## the story's choices, meters, quotas, fights or the ending, only the band's page in the Wonders
## Book. The ids are stable save keys, independent of the names shown.
##
## The state is a Dictionary (systems/campaign/model.gd); a Band is a Dictionary {"found": Array of BandIds (Strings,
## untyped), "radiator": bool}, as the save holds it. BandId: a String of BAND_IDS.
class_name CampaignBand
extends RefCounted

## The six instruments, in the order the story meets them (and the Book shows them).
const BAND_IDS: Array[String] = ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "campaign-pot", "mail-rings"]

## An instrument of the band (the TS interface Instrument).
class Instrument extends RefCounted:
	var id: String
	## Its name (the Book's caption).
	var name: String
	## The short name on its pad.
	var short: String
	## The sound it makes, as written.
	var sound: String
	## The Book's line about it.
	var line: String
	## The scene where it is found (a locked pad says only the level).
	var scene: String

	func _init(p_id: String, p_name: String, p_short: String, p_sound: String, p_line: String, p_scene: String) -> void:
		id = p_id
		name = p_name
		short = p_short
		sound = p_sound
		line = p_line
		scene = p_scene

## The band's pads, in BAND_IDS order.
static var INSTRUMENTS: Array[Instrument] = [
	Instrument.new("echo-bucket", "ECHO BUCKET", "BUCKET", "BWOOF", "THE BUCKET SAYS IT BACK, LOWER.", "1.1"),
	Instrument.new("squeak-pulley", "SQUEAKING PULLEY", "PULLEY", "EE-YIK", "HE SNIFFED IT. NO ANIMAL INSIDE.", "3.1"),
	Instrument.new("silver-trumpet", "SILVER TRUMPET", "TRUMPET", "BAH!", "IT ANSWERS IF YOU BARK FIRST.", "4.1"),
	Instrument.new("last-chalk", "THE LAST PIECE OF CHALK", "CHALK", "SKRITCH-KA", "THEY RAN OUT OF CHALK FIRST.", "5.5"),
	Instrument.new("campaign-pot", "THE COOK'S CAMPAIGN POT", "POT", "KLANG", "THE DENT IS WHERE THE PESTLE GOES.", "7.3"),
	Instrument.new("mail-rings", "ALEAUME'S MAIL RINGS", "RINGS", "CHIK-A-CHIK", "HE SHOOK OUT THE GRIT. THE RINGS KEPT GOING.", "7.7"),
]

## The radiator, the band's drummer: struck in 8.2 (its pad says nothing of it before). (The TS object has no id: "".)
static var RADIATOR: Instrument = Instrument.new("", "THE PROFESSOR'S RADIATOR", "RADIATOR", "TONK", "IT KEEPS TIME. NOBODY ASKED IT TO.", "8.2")

## The level a scene belongs to ('3.1' is in level 3).
static func level_of(scene: String) -> float:
	return JsJson.string_to_number(scene.split(".")[0])

static func is_band_id(v: Variant) -> bool:
	return v is String and BAND_IDS.has(v)

static func new_band() -> Dictionary:
	return {"found": [], "radiator": false}

## A band as a save holds it, made safe: only known ids, each once, in the book's order; the
## radiator only if it is `true`. Anything else (missing, damaged, an older save) is an empty band.
static func clean_band(raw: Variant) -> Dictionary:
	# `raw && typeof raw === 'object'`: an array too, whose `found` and `radiator` are undefined.
	var r: Dictionary = raw if raw is Dictionary else {}
	var list: Array = r.get("found") if r.get("found") is Array else []
	var radiator: Variant = r.get("radiator")
	return {"found": _ids_in(BAND_IDS, func(id: String) -> bool: return list.has(id)),
		"radiator": typeof(radiator) == TYPE_BOOL and radiator == true}

## He found an instrument: true the first time, false (and nothing changes) after.
static func find_instrument(state: Dictionary, id: String) -> bool:
	var band: Dictionary = state["band"]
	if (band["found"] as Array).has(id):
		return false
	var found: Array = band["found"]
	band["found"] = _ids_in(BAND_IDS, func(b: String) -> bool: return b == id or found.has(b))
	return true

static func has_instrument(state: Dictionary, id: String) -> bool:
	return (state["band"]["found"] as Array).has(id)

## He struck the radiator in 8.2: true the first time.
static func strike_radiator(state: Dictionary) -> bool:
	var band: Dictionary = state["band"]
	if band["radiator"]:
		return false
	band["radiator"] = true
	return true

## The radiator's knock (8.2): one strike per entry of `rates` (its pitch), the strikes `gaps`
## seconds apart in turn, so the beat is a little uneven. Pure. Gives Dictionaries {"at", "rate"}.
static func radiator_knock(rates: Array, gaps: Array) -> Array[Dictionary]:
	var at: float = 0.0
	var out: Array[Dictionary] = []
	for k: int in rates.size():
		var rate: float = float(rates[k])
		if k > 0 and gaps.size() > 0:
			at += float(gaps[(k - 1) % gaps.size()])
		out.append({"at": at, "rate": rate})
	return out

## All six instruments found.
static func band_complete(band: Dictionary) -> bool:
	var found: Array = band["found"]
	return BAND_IDS.all(func(id: String) -> bool: return found.has(id))

## The funk loop: all six found and the radiator struck, in either order.
static func finale_unlocked(band: Dictionary) -> bool:
	return band["radiator"] and band_complete(band)

## A finished replay keeps only what it newly earned for the band: the instruments found and the
## radiator struck are added to the saved campaign; nothing else of the replay (choices, meters,
## coins, flags, the book's other pages) is. Returns the instruments added (the radiator aside).
static func merge_band(into: Dictionary, from: Dictionary) -> Array:
	var band: Dictionary = into["band"]
	var from_found: Array = from["found"]
	var into_found: Array = band["found"]
	var added: Array = _ids_in(BAND_IDS, func(id: String) -> bool: return from_found.has(id) and not into_found.has(id))
	if added.size() > 0:
		band["found"] = _ids_in(BAND_IDS, func(id: String) -> bool: return into_found.has(id) or added.has(id))
	if from["radiator"]:
		band["radiator"] = true
	return added

## `IDS.filter(keep)` as the plain (untyped) Array the state holds (a filter of a typed Array stays typed).
static func _ids_in(ids: Array[String], keep: Callable) -> Array:
	var out: Array = []
	for id: String in ids:
		if keep.call(id):
			out.append(id)
	return out
