## Port of src/core/assets/menomaleAnimationTiming.ts
class_name MenomaleAnimationTiming
extends RefCounted
## Menomale's delivered animation timing (frame holds as authored).
##
## Godot (DATA+PORT): MENOMALE_ANIMS is data (godot/data/manifest.json, written by the TS's own `timed`, which is not
## ported); makeMenomaleDefinition is ported.

## Insertion order is the main-atlas action row order. Tired uses its own sheet.
static var MENOMALE_ANIMS: Dictionary[String, Manifest.AnimDef] = _anims()

static func _anims() -> Dictionary[String, Manifest.AnimDef]:
	var d: Variant = JsData.load(Manifest.DATA)
	if not d is Dictionary or not (d as Dictionary).has("MENOMALE_ANIMS"):
		return {}
	return Manifest.AnimDef.table_from_data((d as Dictionary)["MENOMALE_ANIMS"])


## Paths are relative to the game's art folder (godot/art/, res://art/). Each costume loads independently.
static func make_menomale_definition(key: String, basename: String) -> Manifest.CharacterDef:
	var def: Manifest.CharacterDef = Manifest.CharacterDef.new()
	def.key = key
	def.frame_w = 40
	def.frame_h = 40
	def.anchor_x = 20.0
	def.anchor_y = 36.0
	def.sheet = "sprites/%s.png" % basename
	def.anim_sheets = { "tired": "sprites/%s-tired.png" % basename }
	def.anims = MENOMALE_ANIMS
	return def
