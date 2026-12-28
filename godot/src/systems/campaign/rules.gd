## Port of src/systems/campaign/rules.ts
## The campaign's rules (pure, tested): meters, costs, completion, Sentiment fading, Grace tiers, the ending.
##
## The state is a Dictionary (systems/campaign/model.gd). A loaded version-3 save keeps its meters and coins as the
## JSON held them (core/state/campaign_save.gd), so a meter may be something else than a number in a damaged save: the
## arithmetic and comparisons on a meter follow JS's (`before + d` is `_plus`, `>=` and `-` read ToNumber,
## JsJson.to_number), as the TS computes them.
class_name CampaignRules
extends RefCounted

const METER_START: Dictionary = {
	"sentiment": 20.0,
	"supervillained": 10.0,
	"grace": 70.0,
	"standing": 50.0,
}

const METER_MAX: float = 100.0

static func new_campaign() -> Dictionary:
	return {
		"version": 3.0,
		"completed": [],
		"meters": METER_START.duplicate(),
		"flags": {},
		"book": {"marvels": [], "items": [], "values": [], "remembered": [], "shards": []},
		"band": CampaignBand.new_band(),
		"kit": Kit.new_kit(),
		"belly": Belly.new_belly(),
		"abilities": [],
		"coins": 0.0,
		"playTime": 0.0,
		"savedAt": null,
		"notice": null,
	}

const METER_LABEL: Dictionary[String, String] = {
	"sentiment": "SENTIMENT",
	"supervillained": "SUPERVILLAINED",
	"grace": "GRACE",
	"standing": "STANDING",
}

static func add_unique(list: Array, v: String) -> bool:
	if list.has(v):
		return false
	list.append(v)
	return true

## Applies effects in place and returns what changed (Changes: {"label", "positive"}).
static func apply_effects(state: Dictionary, fx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var meters: Dictionary = state["meters"]
	for key: String in ["sentiment", "supervillained", "grace", "standing"]:
		var d: float = _number_or_zero(fx.get(key))
		if d == 0.0 or is_nan(d):
			continue
		var before: Variant = meters.get(key)
		# Supervillained stops at 99 in the dream; a cap never takes away what he already has.
		var top: float = JsMath.max(supervillained_cap(state), JsMath.min(JsJson.to_number(before), METER_MAX)) \
			if d > 0.0 and key == "supervillained" else METER_MAX
		meters[key] = JsMath.max(0.0, JsMath.min(top, _plus(before, d)))
		var real: float = float(meters[key]) - JsJson.to_number(before)
		if real != 0.0:
			out.append({"label": "%s%s %s" % ["+" if real > 0.0 else "", _number_string(real), METER_LABEL[key]],
				"positive": real > 0.0})
	if fx.get("flags") != null:
		(state["flags"] as Dictionary).merge(fx["flags"], true)
	var marvel: Variant = fx.get("marvel")
	var book: Dictionary = state["book"]
	for m: String in ([] if marvel == null else (marvel as Array) if marvel is Array else [marvel]):
		if add_unique(book["marvels"], m):
			out.append({"label": "MARVEL: %s" % m.to_upper(), "positive": true})
	var item: String = _text(fx.get("item"))
	if item != "" and add_unique(book["items"], item):
		out.append({"label": "GOT: %s" % item.to_upper(), "positive": true})
	var value: String = _text(fx.get("value"))
	if value != "" and add_unique(book["values"], value):
		out.append({"label": "VALUE: %s" % value.to_upper(), "positive": true})
	var remembered: String = _text(fx.get("remembered"))
	if remembered != "":
		add_unique(book["remembered"], remembered)
	var shard: String = _text(fx.get("shard"))
	if shard != "" and add_unique(book["shards"], shard):
		out.append({"label": "LESSON: %s" % shard.to_upper(), "positive": true})
	var unlock: String = _text(fx.get("unlock"))
	if unlock != "" and not (state["abilities"] as Array).has(unlock):
		(state["abilities"] as Array).append(unlock)
		out.append({"label": "UNLOCKED: %s" % unlock.to_upper(), "positive": true})
	var coins: float = _number_or_zero(fx.get("coins"))
	if coins != 0.0 and not is_nan(coins):
		state["coins"] = JsMath.max(0.0, _plus(state.get("coins"), coins))
		out.append({"label": "%s%s COINS" % ["+" if coins > 0.0 else "", _number_string(coins)], "positive": coins > 0.0})
	return out

## Actions that need feeling: "an unmoved Zampanò cannot act".
static func can_spend(state: Dictionary, meter: String, amount: float) -> bool:
	return JsJson.to_number((state["meters"] as Dictionary).get(meter)) >= amount

static func spend(state: Dictionary, meter: String, amount: float) -> bool:
	if not can_spend(state, meter, amount):
		return false
	var meters: Dictionary = state["meters"]
	meters[meter] = JsJson.to_number(meters.get(meter)) - amount
	return true

static func mark_complete(state: Dictionary, id: String) -> void:
	if not (state["completed"] as Array).has(id):
		(state["completed"] as Array).append(id)

static func is_complete(state: Dictionary, id: String) -> bool:
	return (state["completed"] as Array).has(id)

## The scene where he is armed.
const ARMING_SCENE: String = "2.3"

## The SWORD and the SHIELD are his: the `knight` ability, which 2.3's script gives, or 2.3 behind him. SKIP SCENE keeps only
## what was done, so a 2.3 skipped before its arms were found is done without the ability, and no replay gives it.
static func is_armed(state: Dictionary) -> bool:
	return (state["abilities"] as Array).has("knight") or is_complete(state, ARMING_SCENE)

## The last scene of the dream: Supervillained can be full only once it is done.
const LAST_DREAM_SCENE: String = "7.9"

## How high Supervillained can go: 99 until the dream is over (7.9 done), 100 after it. He grows
## up in the dream, but becomes fully himself only once he is awake (level 8).
static func supervillained_cap(state: Dictionary) -> float:
	return METER_MAX if is_complete(state, LAST_DREAM_SCENE) else Config.STORY.SUPERVILLAINED.DREAM_CAP

## He can leave the dream (the end of 7.9) only with Supervillained at 90 or more.
static func can_leave_dream(state: Dictionary) -> bool:
	return JsJson.to_number((state["meters"] as Dictionary).get("supervillained")) >= Config.STORY.SUPERVILLAINED.EXIT

## How much Supervillained he still lacks to leave the dream (0 when he can).
static func dream_shortfall(state: Dictionary) -> float:
	var supervillained: float = JsJson.to_number((state["meters"] as Dictionary).get("supervillained"))
	return JsMath.max(0.0, Config.STORY.SUPERVILLAINED.EXIT - supervillained)

## Supervillained enough to wake (90+): his nerve no longer breaks, and he holds the lawn.
static func unshakeable(state: Dictionary) -> bool:
	return can_leave_dream(state)

static func ending(state: Dictionary) -> String:
	var oath: Variant = (state["flags"] as Dictionary).get("oath")
	return "knight" if oath is String and oath == "enforced" else "alpha"

## Levels 2 to 7 are the dream (the Fourth Crusade); 1 and 8 are the lawn and the study.
static func is_dream_chapter(chapter: float) -> bool:
	return chapter >= 2.0 and chapter <= 7.0

## The feeling fades: every dream sub-level (levels 2 to 7) starts with a little less Sentiment,
## so wonder and weeping must keep filling it. Returns the amount actually lost.
static func fade_sentiment(state: Dictionary, chapter: float) -> float:
	if not is_dream_chapter(chapter):
		return 0.0
	var meters: Dictionary = state["meters"]
	var before: float = JsJson.to_number(meters.get("sentiment"))
	meters["sentiment"] = JsMath.max(0.0, before - Config.STORY.SENTIMENT_FADE)
	return before - float(meters["sentiment"])

static func grace_tier(state: Dictionary) -> String:
	var g: float = JsJson.to_number((state["meters"] as Dictionary).get("grace"))
	return "high" if g >= Config.STORY.GRACE.HIGH else "mid" if g >= Config.STORY.GRACE.LOW else "low"

## An effect's text for `if (fx.item && ...)` (Effects hold strings; absent or null, the TS undefined, reads "": falsy).
static func _text(v: Variant) -> String:
	return str(v) if v is String else ""

## An effect's number (Effects hold numbers; absent, the TS undefined, reads 0: falsy, skipped as `!d` skips it).
static func _number_or_zero(v: Variant) -> float:
	return float(v) if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT else 0.0

## JS's `a + d` for a saved value `a` (a number in every save the game writes) and a number `d`, as a number: a String
## (or an Array, through its join, or an object, "[object Object]") is concatenated with String(d) and the text read
## back by ToNumber (Math.min and Math.max read it so); anything else is ToNumber(a) + d.
static func _plus(a: Variant, d: float) -> float:
	match typeof(a):
		TYPE_STRING, TYPE_STRING_NAME:
			return JsJson.string_to_number(str(a) + _number_string(d))
		TYPE_ARRAY:
			return JsJson.string_to_number(JsJson._join_text(a) + _number_string(d))
		TYPE_DICTIONARY:
			return NAN
	return JsJson.to_number(a) + d

## String(x) of a number, as a template literal writes it: Number::toString in full (JsJson.number_text: the shortest
## digits, the exponent forms "1e+21" and "1e-7"), NaN and the infinities by name. (JsNumber.to_str writes 17 digits
## for float noise such as 0.1999999999999993 and refuses the exponent forms; a label shows what applyEffects computed.)
static func _number_string(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)
