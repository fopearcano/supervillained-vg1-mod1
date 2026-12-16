## Port of src/core/state/campaignSave.ts
## The campaign in localStorage: load (with the v1 and v2 migrations), attempts, save, reset.
##
## The save is the item "story" of Storage (core/state/storage.gd: a JSON file through JsJson, the same text as the TS's
## localStorage item "supervillained:story"); the backups are the TS's items under the same keys. The state is a
## Dictionary (systems/campaign/model.gd). A saved value is read as JSON.parse gives it and handled as the TS handles
## it: `raw.x` of anything but an object is undefined (`_prop`), an object spread copies an object's keys, an array's
## or a string's indices and nothing of a number (`_spread`), and the keys of a built object come out in JS's order
## (index keys first, `_js_object`).
##
## Where the TS throws (V8's TypeError on a damaged version-1 save: `in` on a flags value that is no object, `.filter`
## on scraps that are no array), the port logs the same message (push_error, the error's message) and goes on as if
## the value were empty: the TS's loadCampaign stops there (the backup written, the save left as it was).
##
## The clock (`Date.now()` of saveCampaign) is injectable: `clock`, a Callable giving ms since 1970 as a float;
## empty, the system clock (whole ms, as Date.now() gives them). The runners set it to the harness's fixed time
## (scripts/harness.mjs FIXED_NOW, Date.UTC(2026, 0, 1, 12, 0, 0) = 1767268800000).
class_name CampaignSave
extends RefCounted

const KEY: String = "story"

## Where a version-1 save is kept, untouched, when it is migrated.
const V1_BACKUP_KEY: String = "story-v1-backup"

## Where a version-2 save is kept, untouched, when it is migrated.
const V2_BACKUP_KEY: String = "story-v2-backup"

## Where a save of a version this game does not know (written by a newer game, or damaged) is
## kept, untouched, before a fresh campaign replaces it. Only the first one is kept.
const UNKNOWN_BACKUP_KEY: String = "story-unknown-backup"

## The clock of save_campaign (see above): empty for the system clock.
static var clock: Callable = Callable()

## Version-1 scenes whose meaning the rewrite keeps (docs/STORY-SOURCES.md, "Save migration").
## 1.1 and 1.5 changed (the bucket, the rag cross and the sleep boundary) and every dream scene
## belongs to the new story, so they are played again; nothing old counts as a new scene.
const V1_KEPT_SCENES: Array[String] = ["1.0", "1.2", "1.3", "1.4"]

## Flags only the kept scenes set.
const V1_KEPT_FLAGS: Array[String] = ["pawOffered", "longWay", "santinaBall"]

## The lecture scraps of 1.2 (same names in both versions).
const V1_KEPT_SHARDS: Array[String] = ["A FLEET BOUGHT ON CREDIT", "A KNIGHT WHO KEPT WALKING", "A CITY SEEN FROM ITS WALLS"]

## The remembered lines of the kept scenes.
const V1_KEPT_REMEMBERED: Array[String] = ["AND A DOG DREAMS LECTURES.", "THERE WAS A GATE, AND IT WAS A CHIHUAHUA.",
	"THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.", "THERE WAS A GATE, AND I WAS MAGNIFICENT AT IT."]

## A version-1 save in the rewritten story: the Green Zone and the unchanged neighborhood scenes
## (1.0, 1.2-1.4) with their flags, scraps and remembered lines, coins and play time are kept; the
## dream starts again at 1.1 with fresh meters, book and costume. A one-time notice says so.
## Pure (the caller keeps the original under V1_BACKUP_KEY).
static func migrate_v1(raw: Dictionary) -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	var old: Array = []
	if raw.get("completed") is Array:
		for x: Variant in raw["completed"]:
			if x is String:
				old.append(x)
	# Saves from before the Green Zone walk became 1.0: whoever reached 1.1 has walked it.
	if old.has("1.1") and not old.has("1.0"):
		old.push_front("1.0")
	s["completed"] = _kept(V1_KEPT_SCENES, old)
	var flags: Variant = raw.get("flags") if raw.get("flags") != null else {}
	if not (flags is Dictionary or flags is Array):
		# `f in flags` throws on a value that is no object, at the first flag (V8's TypeError, logged; read as {}).
		push_error("Cannot use 'in' operator to search for '%s' in %s" % [V1_KEPT_FLAGS[0], _js_text(flags)])
		flags = {}
	var s_flags: Dictionary = s["flags"]
	for f: String in V1_KEPT_FLAGS:
		# `f in flags`: an object's key (an array has none of these).
		if flags is Dictionary and (flags as Dictionary).has(f) and (s["completed"] as Array).size() > 0:
			s_flags[f] = (flags as Dictionary)[f]
	# The kept scenes' own meter change: offering the paw at the bowl (1.3).
	if typeof(s_flags.get("pawOffered")) == TYPE_BOOL and s_flags["pawOffered"] == true:
		s["meters"]["supervillained"] = JsMath.max(0.0, float(s["meters"]["supervillained"]) - 3.0)
	var book: Variant = _prop(raw, "book")
	s["book"]["shards"] = _filter_strings(_prop(book, "shards"), V1_KEPT_SHARDS, "((intermediate value) ?? [])")
	s["book"]["remembered"] = _filter_strings(_prop(book, "remembered"), V1_KEPT_REMEMBERED,
		"((intermediate value) ?? [])")
	s["coins"] = JsMath.max(0.0, float(raw["coins"])) if _finite_number(raw.get("coins")) else 0.0
	s["playTime"] = JsMath.max(0.0, float(raw["playTime"])) if _finite_number(raw.get("playTime")) else 0.0
	s["savedAt"] = float(raw["savedAt"]) if _finite_number(raw.get("savedAt")) else null
	# Tell the player only when something they played is being played again.
	s["notice"] = "dream-rewritten" if old.any(func(id: String) -> bool: return not V1_KEPT_SCENES.has(id)) else null
	return s

## Version-2 scenes the Level 1 rewrite changed (docs/STORY-SOURCES.md, "Save migration"): 1.2 (the
## knight's lessons instead of the lecture scraps), 1.4 (the bullies and the ball he runs off with)
## and 1.5 (the dog bed instead of the rag cross). They are played again; the rest is kept.
const V2_REPLAYED_SCENES: Array[String] = ["1.2", "1.4", "1.5"]

## What only the replayed scenes put in a version-2 save: flags, scraps, remembered lines.
const V2_REPLAYED_FLAGS: Array[String] = ["santinaBall"]
const V2_REPLAYED_SHARDS: Array[String] = ["A FLEET BOUGHT ON CREDIT", "A KNIGHT WHO KEPT WALKING", "A CITY SEEN FROM ITS WALLS"]
const V2_REPLAYED_REMEMBERED: Array[String] = [
	"AND A DOG DREAMS LECTURES.",
	"THERE WAS A GATE, AND IT WAS A CHIHUAHUA.",
	"THERE WAS A GATE, AND I WAS MAGNIFICENT AT IT.",
	"THERE WAS A RAG, AND IT WAS A CROSS, AND NOBODY LOOKED.",
]
## Items renamed with the book (3.1).
const V2_ITEMS: Dictionary[String, String] = {"MERAVIGLIA, THE BOOK OF MARVELS": "THE WONDERS BOOK"}
## Meters renamed in version 3.
const V2_METERS: Dictionary[String, String] = {"commozione": "sentiment", "supervillain": "supervillained", "grace": "grace", "standing": "standing"}

## `typeof v === 'number' && Number.isFinite(v) ? v : fallback`.
static func num(v: Variant, fallback: float) -> float:
	return float(v) if _finite_number(v) else fallback

## The Strings of an array (anything else: none).
static func strings(v: Variant) -> Array:
	var out: Array = []
	if v is Array:
		for x: Variant in v:
			if x is String:
				out.append(x)
	return out

## Items of version 2 that no longer exist: the rag cross the old 8.2 gave back (gone with the old 1.5).
const V2_DROPPED_ITEMS: Array[String] = ["THE RAG CROSS"]

## Takes the rewritten Level 1 scenes (V2_REPLAYED_SCENES) out of a campaign, in place, with what
## only they gave: the rag cross (the `cross` ability, and the item the old 8.2 gave back), Santina's
## ball, the lecture scraps and their remembered lines. Their meter changes stay (the old 1.5's +3 cannot be told apart).
## Returns whether a played scene was taken out. Pure apart from the state it is given.
static func replay_level1(s: Dictionary) -> bool:
	var completed: Array = s["completed"]
	var lost: bool = completed.any(func(id: Variant) -> bool: return _listed(V2_REPLAYED_SCENES, id))
	s["completed"] = completed.filter(func(id: Variant) -> bool: return not _listed(V2_REPLAYED_SCENES, id))
	for f: String in V2_REPLAYED_FLAGS:
		(s["flags"] as Dictionary).erase(f)
	var book: Dictionary = s["book"]
	book["shards"] = (book["shards"] as Array).filter(func(x: Variant) -> bool: return not _listed(V2_REPLAYED_SHARDS, x))
	var not_replayed: Callable = func(x: Variant) -> bool: return not _listed(V2_REPLAYED_REMEMBERED, x)
	book["remembered"] = (book["remembered"] as Array).filter(not_replayed)
	s["abilities"] = (s["abilities"] as Array).filter(func(a: Variant) -> bool: return not (a is String and a == "cross"))
	book["items"] = (book["items"] as Array).filter(func(x: Variant) -> bool: return not _listed(V2_DROPPED_ITEMS, x))
	return lost

## A version-2 save in version 3: the meters renamed (commozione → sentiment, supervillain →
## supervillained) and Supervillained held under 100 while the dream is unfinished; the book's
## MERAVIGLIA item renamed; the rewritten Level 1 scenes (1.2, 1.4, 1.5) played again, everything
## else kept as it was (the dream's scenes, flags, book, coins, play time). A one-time notice says
## so when a played scene is replayed. Pure (the caller keeps the original under V2_BACKUP_KEY).
static func migrate_v2(raw: Dictionary) -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	var meters: Variant = raw.get("meters") if raw.get("meters") != null else {}
	var s_meters: Dictionary = s["meters"]
	for old: String in V2_METERS:
		var key: String = V2_METERS[old]
		s_meters[key] = JsMath.max(0.0, num(_prop(meters, old), float(CampaignRules.METER_START[key])))
	s["completed"] = strings(raw.get("completed"))
	var flags: Dictionary = {}
	_spread(flags, raw.get("flags") if raw.get("flags") != null else {})
	s["flags"] = _js_object(flags)
	var book: Variant = raw.get("book") if raw.get("book") != null else {}
	var items: Array = []
	for x: String in strings(_prop(book, "items")):
		items.append(V2_ITEMS.get(x, x))
	s["book"] = {
		"marvels": strings(_prop(book, "marvels")),
		"items": items,
		"values": strings(_prop(book, "values")),
		"remembered": strings(_prop(book, "remembered")),
		"shards": strings(_prop(book, "shards")),
	}
	# `cross` (the old 1.5's rag) is gone: the dream dresses him itself.
	s["abilities"] = strings(raw.get("abilities")).filter(func(a: String) -> bool: return a == "knight" or a == "sermon")
	s["coins"] = JsMath.max(0.0, num(raw.get("coins"), 0.0))
	s["playTime"] = JsMath.max(0.0, num(raw.get("playTime"), 0.0))
	s["savedAt"] = float(raw["savedAt"]) if _finite_number(raw.get("savedAt")) else null
	var replayed: bool = replay_level1(s)
	if not (s["completed"] as Array).has(CampaignRules.LAST_DREAM_SCENE):
		s_meters["supervillained"] = JsMath.min(float(s_meters["supervillained"]), Config.STORY.SUPERVILLAINED.DREAM_CAP)
	# A notice not shown yet stays; otherwise one when something played is played again.
	var notice: Variant = raw.get("notice")
	s["notice"] = "dream-rewritten" if notice is String and notice == "dream-rewritten" \
		else "level1-rewritten" if replayed else null
	return s

## Keeps a save of an older version aside, untouched, once.
static func keep_aside(key: String, raw: Variant) -> void:
	if Storage.get_value(key, null) == null:
		Storage.set_value(key, raw)

static func load_campaign() -> Dictionary:
	var raw: Variant = Storage.get_value(KEY, null)
	var base: Dictionary = CampaignRules.new_campaign()
	if _falsy(raw):
		return base
	var version: Variant = _prop(raw, "version")
	if _number_is(version, 1.0):
		keep_aside(V1_BACKUP_KEY, raw)
		# Version 1 to 2 kept 1.2 and 1.4, which version 3 rewrote again: they are played again too.
		var migrated: Dictionary = migrate_v1(raw)
		# A save that only loses 1.2 or 1.4 here still hears that the story changed.
		if replay_level1(migrated):
			migrated["notice"] = "dream-rewritten"
		Storage.set_value(KEY, migrated)
		return migrated
	if _number_is(version, 2.0):
		keep_aside(V2_BACKUP_KEY, raw)
		var migrated2: Dictionary = migrate_v2(raw)
		Storage.set_value(KEY, migrated2)
		return migrated2
	if not _number_is(version, CampaignModel.STORY_VERSION):
		# The next save would overwrite it: keep it aside first, once.
		keep_aside(UNKNOWN_BACKUP_KEY, raw)
		return base
	var r: Dictionary = raw
	var out: Dictionary = {}
	_spread(out, base)
	_spread(out, r)
	out["version"] = CampaignModel.STORY_VERSION
	var meters: Dictionary = {}
	_spread(meters, base["meters"])
	_spread(meters, r["meters"] if r.get("meters") != null else {})
	out["meters"] = _js_object(meters)
	var flags: Dictionary = {}
	_spread(flags, r["flags"] if r.get("flags") != null else {})
	out["flags"] = _js_object(flags)
	var book: Dictionary = {}
	_spread(book, base["book"])
	_spread(book, r["book"] if r.get("book") != null else {})
	out["book"] = _js_object(book)
	# The One-Dog Band came inside version 3: a save without it opens with an empty band.
	out["band"] = CampaignBand.clean_band(r.get("band"))
	# The knight's kit and the belly came inside version 3 too: a save without them opens empty.
	out["kit"] = Kit.clean_kit(r.get("kit"))
	out["belly"] = Belly.clean_belly(r.get("belly"))
	out["abilities"] = r["abilities"] if r.get("abilities") is Array else []
	out["completed"] = (r["completed"] as Array).duplicate() if r.get("completed") is Array else []
	out["playTime"] = JsMath.max(0.0, float(r["playTime"])) if _finite_number(r.get("playTime")) else 0.0
	out["savedAt"] = float(r["savedAt"]) if _finite_number(r.get("savedAt")) else null
	var notice: Variant = r.get("notice")
	out["notice"] = notice if notice is String and (notice == "dream-rewritten" or notice == "level1-rewritten") else null
	return _js_object(out)

## One attempt at a sub-level plays on a copy of the campaign: its choices, meters, Sentiment
## costs, flags and book entries count only when the scene is finished (or skipped from the pause
## menu, which keeps what was done so far). RESTART SCENE and QUIT TO TITLE abandon the attempt,
## so the scene starts again from the campaign as it was before it, and nothing applies twice.
static func begin_attempt(state: Dictionary) -> Dictionary:
	return state.duplicate(true)

## An abandoned attempt keeps only the time played (pure, tested).
static func keep_attempt_time(state: Dictionary, attempt: Dictionary) -> void:
	state["playTime"] = JsMath.max(float(state["playTime"]), float(attempt["playTime"]))

## `now` null: `Date.now()` (the clock above).
static func save_campaign(state: Dictionary, now: Variant = null) -> void:
	state["savedAt"] = date_now() if now == null else float(now)
	Storage.set_value(KEY, state)

static func reset_campaign() -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	save_campaign(s)
	return s

## `Date.now()`: the injected clock, else the system's (whole milliseconds since 1970).
static func date_now() -> float:
	if clock.is_valid():
		return float(clock.call())
	return floorf(Time.get_unix_time_from_system() * 1000.0)

# --- JS semantics over a saved value ----------------------------------------------------------------------------------

## `typeof v === 'number' && Number.isFinite(v)`.
static func _finite_number(v: Variant) -> bool:
	return (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and is_finite(float(v))

## `v === x` for a number x.
static func _number_is(v: Variant, x: float) -> bool:
	return (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and float(v) == x

## `!v` of a JSON value: null, false, 0, -0, NaN and "" (arrays and objects are truthy).
static func _falsy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return true
		TYPE_BOOL:
			return not v
		TYPE_FLOAT, TYPE_INT:
			return float(v) == 0.0 or is_nan(float(v))
		TYPE_STRING, TYPE_STRING_NAME:
			return str(v).is_empty()
	return false

## `v.key` (also `v?.key`) of a JSON value: an object's own key, undefined (null) for anything else.
static func _prop(v: Variant, key: String) -> Variant:
	return (v as Dictionary).get(key) if v is Dictionary else null

## `(list ?? []).filter((x) => kept.includes(x))`; on anything but an array JS throws (V8's TypeError names the
## expression `what`: `raw.book?.x` is "(intermediate value)" there; logged, read as []).
static func _filter_strings(list: Variant, kept: Array[String], what: String) -> Array:
	var out: Array = []
	if list == null:
		return out
	if not list is Array:
		push_error("%s.filter is not a function" % what)
		return out
	for x: Variant in list:
		if _listed(kept, x):
			out.append(x)
	return out

## `kept.filter((id) => list.includes(id))` as a plain Array.
static func _kept(kept: Array[String], list: Array) -> Array:
	var out: Array = []
	for id: String in kept:
		if list.has(id):
			out.append(id)
	return out

## `list.includes(x)` for a list of Strings and any value (a typed Array's `has` logs an error for another type).
static func _listed(list: Array[String], x: Variant) -> bool:
	return x is String and list.has(x)

## JS's String(v) of a JSON value that is no object (a TypeError's text).
static func _js_text(v: Variant) -> String:
	match typeof(v):
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_FLOAT, TYPE_INT:
			return CampaignRules._number_string(float(v))
	return str(v)

## `{ ...out, ...v }` into `out`: an object's keys (an existing key keeps its place), an array's or a string's indices
## ("0", "1", ...: its elements, its characters); nothing of null, a number or a boolean.
static func _spread(out: Dictionary, v: Variant) -> void:
	match typeof(v):
		TYPE_DICTIONARY:
			var d: Dictionary = v
			for k: Variant in d:
				out[k] = d[k]
		TYPE_ARRAY:
			var a: Array = v
			for k: int in a.size():
				out[str(k)] = a[k]
		TYPE_STRING, TYPE_STRING_NAME:
			var s: String = str(v)
			for k: int in s.length():
				out[str(k)] = s[k]

## A built object's keys in JS's order: index keys ascending first, then the others as they were made.
static func _js_object(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in JsJson.ordered_keys(d.keys()):
		out[k] = d[k]
	return out
