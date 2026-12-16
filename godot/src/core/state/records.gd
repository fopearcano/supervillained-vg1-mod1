## Port of src/core/state/records.ts
## The Green Zone's best results per level and the coins, saved in localStorage.
##
## A record (the TS's LevelRecord) is a Dictionary `{"score", "stars", "time"}` (floats), as it is stored. The saved
## records are read as JSON.parse gives them and handled as the TS handles them, a hand-edited or broken file included:
## any object counts (a saved array too, whose entries only an index-like level id reaches, and which a new record of
## another id leaves as it was: JSON.stringify drops an array's named properties); a missing field reads as undefined
## (NaN in Math.min, false in a comparison), a null one as 0, any other value through JS's ToNumber
## (JsJson.to_number). `load_records()` gives a Dictionary (an array as {}); `best_for` and `save_record` read the
## saved value as it is.
class_name Records
extends RefCounted

static func load_records() -> Dictionary:
	var r: Variant = _load_any()
	return r if r is Dictionary else {}

static func best_for(level_id: String) -> Variant:
	return _entry(_load_any(), level_id)

## Saves a finished level. Keeps the best score, the best stars and the best time independently.
## Returns true if the score is a new best.
static func save_record(level_id: String, rec: Dictionary) -> bool:
	var all: Variant = _load_any()
	var old: Variant = _entry(all, level_id)
	var new_best: bool = _falsy(old) or float(rec["score"]) > _field(old, "score")
	var entry: Dictionary = {
		"score": JsMath.max(_field_or_zero(old, "score"), float(rec["score"])),
		"stars": JsMath.max(_field_or_zero(old, "stars"), float(rec["stars"])),
		"time": float(rec["time"]) if _falsy(old) else JsMath.min(_field(old, "time"), float(rec["time"])),
	}
	if all is Dictionary:
		(all as Dictionary)[level_id] = entry
	elif JsJson.is_index(level_id):
		var arr: Array = all
		var k: int = level_id.to_int()
		if k >= arr.size():
			arr.resize(k + 1)
		arr[k] = entry
	Storage.set_value("records", all)
	return new_best

## Coins are saved for a future shop.
static func load_coins() -> float:
	var c: Variant = Storage.get_value("coins", 0.0)
	return float(c) if (typeof(c) == TYPE_FLOAT or typeof(c) == TYPE_INT) and is_finite(float(c)) else 0.0

static func add_coins(n: float) -> float:
	var total: float = load_coins() + JsMath.max(0.0, floorf(n))
	Storage.set_value("coins", total)
	return total

## `storage.get('records', {})` kept when it is an object (`r && typeof r === 'object'`: an array too), else {}.
static func _load_any() -> Variant:
	var r: Variant = Storage.get_value("records", {})
	return r if r is Dictionary or r is Array else {}

## `all[levelId] ?? null`.
static func _entry(all: Variant, level_id: String) -> Variant:
	if all is Dictionary:
		return (all as Dictionary).get(level_id)
	if all is Array and JsJson.is_index(level_id) and level_id.to_int() < (all as Array).size():
		return (all as Array)[level_id.to_int()]
	return null

## `!old`: null, false, 0, NaN and "" are falsy (JSON gives no undefined); arrays and objects are not.
static func _falsy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return true
		TYPE_BOOL:
			return not v
		TYPE_FLOAT, TYPE_INT:
			return float(v) == 0.0 or is_nan(float(v))
		TYPE_STRING:
			return (v as String).is_empty()
	return false

## `old.<key>` as a number (Math.min and `>` apply ToNumber): undefined (no such field, or `old` no object) is NaN.
static func _field(old: Variant, key: String) -> float:
	if not (old is Dictionary) or not (old as Dictionary).has(key):
		return NAN
	return JsJson.to_number((old as Dictionary)[key])

## `old?.<key> ?? 0` as a number (Math.max applies ToNumber).
static func _field_or_zero(old: Variant, key: String) -> float:
	if not (old is Dictionary) or typeof((old as Dictionary).get(key)) == TYPE_NIL:
		return 0.0
	return JsJson.to_number((old as Dictionary)[key])
