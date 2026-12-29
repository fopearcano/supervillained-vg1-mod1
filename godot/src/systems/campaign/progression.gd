## Port of src/systems/campaign/progression.ts
## The saved story at a glance (for COUCH): pure.
##
## What the COUCH card shows about a saved story (pure: from the state and the chapters), the TS ProgressSummary, is a
## Dictionary with the TS keys (numbers as floats): {
##   "started": At least one scene done.
##   "done", "total",
##   "levels": an Array of {"number", "done", "total"},
##   "next": The next unfinished scene, {"level", "id", "title"}, or null when the story is finished.
##   "ending": The ending his choices lead to, once the story is finished (else null).
##   "meters", "values", "marvels", "items", "shards", "coins",
##   "costume": The costume he wears in the dream: 'mail' from 2.1, 'knight' once armed (including a skipped 2.3);
##     null before the dream.
##   "abilities", "playTime", "savedAt"
## }
class_name Progression
extends RefCounted

## The first unfinished scene in story order, or null. With an id, start just after that scene.
## Scenes already done are skipped: a migrated save has gaps (its rewritten scenes are played
## again), and a finished scene must never be played again as new, its effects counted twice.
## Earlier unfinished scenes are not looked at (a `--from` playtest starts in the middle).
## Gives a Dictionary {"chapter": ChapterDef, "sub": SubLevelDef}, or null.
static func next_unfinished(state: Dictionary, chapters: Array[CampaignTypes.ChapterDef], id: Variant = null) -> Variant:
	# Null starts the search at the beginning. An unknown id (even "") is never a restart.
	var after: bool = id == null
	for chapter: CampaignTypes.ChapterDef in chapters:
		for sub: CampaignTypes.SubLevelDef in chapter.sub_levels:
			if sub.id == id:
				after = true
			elif after and not CampaignRules.is_complete(state, sub.id):
				return {"chapter": chapter, "sub": sub}
	return null

static func progress_summary(state: Dictionary, chapters: Array[CampaignTypes.ChapterDef]) -> Dictionary:
	var levels: Array = []
	for ch: CampaignTypes.ChapterDef in chapters:
		var level_done: int = 0
		for s: CampaignTypes.SubLevelDef in ch.sub_levels:
			if CampaignRules.is_complete(state, s.id):
				level_done += 1
		levels.append({"number": float(ch.number), "done": float(level_done), "total": float(ch.sub_levels.size())})
	var done: float = levels.reduce(func(n: float, l: Dictionary) -> float: return n + float(l["done"]), 0.0)
	var total: float = levels.reduce(func(n: float, l: Dictionary) -> float: return n + float(l["total"]), 0.0)
	var next: Variant = null
	var pending: Variant = next_unfinished(state, chapters)
	if pending != null:
		var ch: CampaignTypes.ChapterDef = pending["chapter"]
		var sub: CampaignTypes.SubLevelDef = pending["sub"]
		next = {"level": float(ch.number), "id": sub.id, "title": sub.title}
	var book: Dictionary = state["book"]
	return {
		"started": done > 0.0,
		"done": done,
		"total": total,
		"levels": levels,
		"next": next,
		"ending": null if next != null else CampaignRules.ending(state),
		"meters": (state["meters"] as Dictionary).duplicate(),
		"values": _length(book.get("values")),
		"marvels": _length(book.get("marvels")),
		"items": _length(book.get("items")),
		"shards": _length(book.get("shards")),
		"coins": state["coins"],
		"costume": "knight" if CampaignRules.is_armed(state)
			else "mail" if (state["completed"] as Array).any(func(id: Variant) -> bool: return _in_dream(id)) else null,
		"abilities": (state["abilities"] as Array).duplicate(),
		"playTime": state["playTime"],
		"savedAt": state["savedAt"],
	}

## `isDreamChapter(Number(id.split('.')[0]))` of a completed scene's id. A saved list may hold something else than a
## String (a damaged version-3 save keeps it as it is): the TS's `id.split` throws there (V8's TypeError, logged; read
## as no dream scene).
static func _in_dream(id: Variant) -> bool:
	if id == null:
		push_error("Cannot read properties of null (reading 'split')")
		return false
	if not id is String:
		push_error("id.split is not a function")
		return false
	return CampaignRules.is_dream_chapter(JsJson.string_to_number((id as String).split(".")[0]))

## `list.length` of a book list as a damaged version-3 save may hold it (loadCampaign keeps the book's values as they
## are): an array's size, a string's length in UTF-16 code units, an object's own `length`, undefined (null) for a
## number or a boolean; on null the TS throws (V8's TypeError, logged; read as undefined).
static func _length(list: Variant) -> Variant:
	match typeof(list):
		TYPE_ARRAY:
			return float((list as Array).size())
		TYPE_STRING, TYPE_STRING_NAME:
			return float(str(list).to_utf16_buffer().size()) / 2.0
		TYPE_DICTIONARY:
			return (list as Dictionary).get("length")
		TYPE_NIL:
			push_error("Cannot read properties of null (reading 'length')")
	return null
