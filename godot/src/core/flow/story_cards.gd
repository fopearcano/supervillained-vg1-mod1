## Port of src/core/flow/storyCards.ts
## What the story's cards say (StoryCardScene, shown by story_flow.gd): the blocks of each, pure, so
## tests/campaign.test.ts can check that every card fits above TAP TO CONTINUE or goes on over pages.
##
## (A module with no class: `class_name StoryCards`, its functions static. A CardLine is a Dictionary with the TS
## keys in the TS literal's order, absent where the TS leaves them out (story_card_scene.gd): `text` (a String, or an
## Array of span Dictionaries as `Names.with_names` returns them), `color`, `scale` and `gap` (floats), `align`,
## `portrait`. Renamed (GDScript names): `noticeCard`, `levelCard`, `subLevelCard`, `professorCard`, `endingCard` are
## the statics `notice_card`, `level_card`, `sub_level_card`, `professor_card`, `ending_card`; a StoryNotice is its
## String. A number a template writes (`${ch.number}`, `${state.meters.grace}`, a list's length) goes through
## `_template`, JS's String() of the value (`_field` for a meter a damaged save may lack: "undefined"). `toUpperCase()`
## is `to_upper()` (the same for the titles' ASCII).)
class_name StoryCards
extends RefCounted

const C := Config.C


## A save from before a rewrite (migrateV1, migrateV2): what was kept.
static func notice_card(notice: String) -> Array:
	var text: Dictionary = {
		"title": "THE DREAM HAS BEEN REWRITTEN",
		"body": "ZAMPANO NOW DREAMS ONE STORY: THE FOURTH CRUSADE, FROM VENICE TO CONSTANTINOPLE, AS A SMALL KNIGHT SEES IT. YOUR WALK IN THE GREEN ZONE AND THE BOWL (1.3) ARE KEPT, WITH YOUR COINS AND PLAY TIME; THE REST OF LEVEL 1 IS NEW. THE STORY STARTS AGAIN FROM 1.1, WITH FRESH METERS, BOOK AND COSTUMES.",
	} if notice == "dream-rewritten" else {
		"title": "LEVEL 1 HAS BEEN REWRITTEN",
		"body": "THREE SCENES OF LEVEL 1 ARE NEW: THE KNIGHT'S LESSONS UNDER THE DESK (1.2), SANTINA'S BALL (1.4) AND HIS OWN BED (1.5). PLAY THEM FIRST; EVERYTHING ELSE YOU PLAYED IS KEPT. COMMOZIONE IS NOW SENTIMENT, SUPERVILLAIN IS SUPERVILLAINED, AND THE MERAVIGLIA BOOK IS THE WONDERS BOOK.",
	}
	return [
		{"text": text["title"], "color": C.yellow, "scale": 1.0, "gap": 14.0},
		{"text": text["body"], "color": C.white, "align": "justify", "gap": 12.0},
		{"text": "YOUR OLD SAVE IS KEPT ASIDE, UNTOUCHED.", "color": "#9aa4c0"},
	]


## A level's card, before its first scene (the cast list and the scenes' sources in the chapter data are design
## information, not shown).
static func level_card(ch: CampaignTypes.ChapterDef) -> Array:
	return [
		{"text": "LEVEL %s" % StoryCards._template(ch.number), "color": C.hotPink, "scale": 3.0, "gap": 6.0},
		{"text": ch.title, "color": C.green, "scale": 2.0, "gap": 16.0},
		{"text": Names.with_names(ch.intro, C.white), "color": C.white},
	]


## A sub-level's card: what happens in it, and a note when it is replayed. The Green Zone walk's
## (1.0) is one page with its level and what the walk is. `with_chapter` (SV-Bowl prompt 13, FRAMING.md "Entry flow"): a
## level entered at its first scene, fresh (StoryFlow's with-chapter flag): the level's number, title and opening line
## (`ch.intro`) head the same card, over the scene's id, title and entry cue, so one card stands where the level's card
## and the scene's stood one after the other (level_card stays the TS's, which the card fixtures were recorded on).
static func sub_level_card(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef, replaying: bool,
		with_chapter: bool = false) -> Array:
	var replay_note: Array = [{"text": "REPLAY: THE CAMPAIGN WILL NOT CHANGE", "color": C.cyan}] if replaying else []
	if sub.green_zone != 0:
		var green: Array = [
			{"text": "LEVEL %s" % StoryCards._template(ch.number), "color": C.hotPink, "scale": 3.0, "gap": 6.0},
			{"text": ch.title, "color": C.green, "scale": 2.0, "gap": 16.0},
			{"text": Names.with_names(sub.happens, C.white), "color": C.white, "gap": 12.0},
		]
		green.append_array(replay_note)
		return green
	var out: Array = [
		{"text": "LEVEL %s" % StoryCards._template(ch.number), "color": "#9aa4c0"},
	] if not with_chapter else [
		{"text": "LEVEL %s" % StoryCards._template(ch.number), "color": C.hotPink, "scale": 3.0, "gap": 6.0},
		{"text": ch.title, "color": C.green, "scale": 2.0, "gap": 10.0},
		{"text": Names.with_names(ch.intro, C.white), "color": C.white, "gap": 16.0},
	]
	out.append_array([
		{"text": "%s %s" % [sub.id, sub.title.to_upper()], "color": C.yellow, "scale": 1.0, "gap": 14.0},
		{"text": Names.with_names(sub.happens, C.white), "color": C.white, "gap": 14.0},
	])
	out.append_array(replay_note)
	return out


## The Professor's aside at the end of a level.
static func professor_card(ch: CampaignTypes.ChapterDef) -> Array:
	# `ch.professor.after ? ... : ...`: absent (or empty) is no "after".
	var after: Variant = ch.professor.get("after")
	var has_after: bool = after != null and str(after) != ""
	return [
		{"text": "", "portrait": true, "gap": 10.0},
		{"text": "PROFESSOR BEARDER (AFTER %s)" % str(after) if has_after else "PROFESSOR BEARDER", "color": "#f0d8a0",
			"gap": 12.0},
		{"text": Names.with_names(str(ch.professor["text"]), C.white), "color": C.white, "align": "justify"},
	]


## The two endings' bodies (SV-Bowl prompt 13, FRAMING.md "After 8.4"; the TS's longer paragraphs were replaced on
## purpose: DECISIONS.md, "The framing"): "knight" (the oath enforced at 7.8) and "alpha" (THE WITNESS, every other path).
const ENDING_BODY: Dictionary = {
	"knight": "ZAMPANO SPOKE WHEN THE STREET FELL QUIET. TOMORROW HE CAN DO IT AGAIN.",
	"alpha": "NIKETAS SPOKE. UNDER THE DESK, ZAMPANO GAVE HIM BACK HIS WORDS.",
}


## The ending (THE KNIGHT or THE WITNESS, decided at 7.8), with what it says about his meters. `body` and `notes`: the
## copy (ENDING_BODY, Endings.NOTES; the layout tests hand the TS's, which the TS's card fixtures were recorded on).
static func ending_card(state: Dictionary, body: Dictionary = ENDING_BODY, notes: Dictionary = Endings.NOTES) -> Array:
	var e: String = CampaignRules.ending(state)
	var lines: String = str(body["knight"]) if e == "knight" else str(body["alpha"])
	var book: Dictionary = state["book"]
	var meters: Dictionary = state["meters"]
	return [
		{"text": "THE KNIGHT" if e == "knight" else "THE WITNESS", "color": C.cyan if e == "knight" else "#c8a0ff",
			"scale": 2.0, "gap": 14.0},
		{"text": Names.with_names(lines, C.white), "color": C.white, "align": "justify", "gap": 10.0},
		{"text": Names.with_names(" ".join(Endings.ending_notes(state, notes)), "#c8c0e0"), "color": "#c8c0e0",
			"align": "justify", "gap": 14.0},
		{"text": "VALUES: %s  MARVELS: %s" % [StoryCards._template((book["values"] as Array).size()),
			StoryCards._template((book["marvels"] as Array).size())], "color": C.yellow, "gap": 6.0},
		{"text": "SUPERVILLAINED %s  GRACE %s" % [StoryCards._field(meters, "supervillained"),
			StoryCards._field(meters, "grace")], "color": C.pink, "gap": 16.0},
		{"text": "THE END", "color": C.green, "scale": 2.0},
	]


## `${o.key}`: "undefined" for a key `o` lacks (a damaged save), else `_template` of its value.
static func _field(o: Dictionary, key: String) -> String:
	return StoryCards._template(o[key]) if o.has(key) else "undefined"


## JS's String(v) as a template literal writes a value (`${v}`): a number as Number::toString writes it (the shortest
## digits; NaN and the infinities by name), a string as it is, null (JSON's null in a loaded save) as "null", a boolean
## as true / false.
static func _template(v: Variant) -> String:
	if v is int:
		return str(v)
	if v is float:
		var x: float = v
		if is_nan(x) or is_inf(x):
			return JsNumber.to_str(x)
		return JsJson.number_text(x)
	if v is String or v is StringName:
		return str(v)
	if v == null:
		return "null"
	if v is bool:
		return "true" if v else "false"
	return str(v)
