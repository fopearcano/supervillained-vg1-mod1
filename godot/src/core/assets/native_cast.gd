## Port of src/core/assets/nativeCast.ts
class_name NativeCast
extends RefCounted
## The native animation deliveries of the story cast (zips/<Name>_Native_120px_Animations*.zip and
## Blind_Doge_Dandolo_Native_40px_Animations.zip; ASSETS.md, "The human cast").
##
## The humans are three times the dog's height, like the Professor: 120 x 120 cells, the feet at
## (60, 108), 93 px standing against Zampanò's 31. The game plays five of each pack's eight clips:
## idle, walk, run, talk (the cast's `bark` slot: the dialogue gesture, and a foe's wind-up) and
## hurt; the seated, eating and drinking clips stay in the zips (a registered `sit` would sit a
## crowd down after three idle seconds). Each is packed, frames trimmed, into one atlas with its
## 40 x 40 dialogue face by scripts/pack_cast_atlas.py: godot/art/sprites/cast/<key>.png + .json.
##
## The Doge stays a dog: his 40 x 40 sheets as delivered, in godot/art/sprites/blind-doge/.
##
## Godot (DATA+PORT): the tables are data (godot/data/manifest.json): HUMANS (each human's measured box and pack, in
## the TS's order), HUMAN_CAST and DOGE_CHARACTER as the TS builds them (with its private `timed` and HUMAN_ANIMS, not
## ported: the same five clips and holds in every human pack; the hurt's last frame is the neutral stance, reached at
## 280 ms, before the usual 300 ms hit reaction ends); HUMAN_CAST_KEYS and humanPack are ported over HUMANS.

static var _data: Dictionary = _load()

static func _load() -> Dictionary:
	var d: Variant = JsData.load(Manifest.DATA)
	return d if d is Dictionary else {}


## Each human's measured box (pixels from the feet, every delivered frame inside it: the pack's
## `suggested_body`), and the 0.45-tile step of a man; the pack it came from.
## (The bread seller of Constantinople is the city's face: the Greek of the crowd (7.9's family).)
## Each entry: { "box": { x, y, w, h }, "pack": String }, as the data holds it.
static var HUMANS: Dictionary[String, Dictionary] = _humans()

static func _humans() -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	var v: Variant = _data.get("HUMANS")
	if v is Dictionary:
		var d: Dictionary = v
		for k: Variant in d:
			out[str(k)] = d[k]
	return out

## The human cast's keys, in the order above.
static var HUMAN_CAST_KEYS: Array[String] = _keys(HUMANS)

static func _keys(d: Dictionary[String, Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for k: String in d:
		out.append(k)
	return out


## Where a human's delivery came from (zips/<pack>_Native_120px_...); "" for anyone else (the TS's undefined).
static func human_pack(key: String) -> String:
	var h: Variant = HUMANS.get(key)
	return str((h as Dictionary)["pack"]) if h != null else ""


static var HUMAN_CAST: Dictionary[String, Manifest.CharacterDef] = Manifest.CharacterDef.table_from_data(
	_data.get("HUMAN_CAST", {}))

## Blind Doge Dandolo: a hound at the dogs' scale, his eight-frame clips with their holds.
static var DOGE_CHARACTER: Manifest.CharacterDef = Manifest.CharacterDef.from_data(_data["DOGE_CHARACTER"]) \
	if _data.has("DOGE_CHARACTER") else null
