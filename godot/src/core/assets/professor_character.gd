## Port of src/core/assets/professorCharacter.ts
class_name ProfessorCharacter
extends RefCounted
## The Professor, Alex Bearder: his delivered eight-direction animations (Barbero_8_Directions_3x.zip
## at the repo root, with its README; the sheets renamed professor_*.png in godot/art/sprites/professor/).
## A man three times the dog's height: 120 x 120 frames, the feet at (60, 108); his talk is the
## cast's `bark` slot (the dialogue gesture), with no bark sound. ASSETS.md, DECISIONS.md.
##
## Godot (DATA): the definition is data (godot/data/manifest.json's PROFESSOR_CHARACTER): his sheets (idle; walk,
## run, talk as `bark`, hurt of their own), his clips (idle: eyes open 1600 ms, a 120 ms blink), and his body (every
## delivered frame lies inside x -33..33, y -97..0 of the feet; a man's step, not a dog's).

static var PROFESSOR_CHARACTER: Manifest.CharacterDef = _professor()

static func _professor() -> Manifest.CharacterDef:
	var d: Variant = JsData.load(Manifest.DATA)
	if not d is Dictionary or not (d as Dictionary).has("PROFESSOR_CHARACTER"):
		return null
	return Manifest.CharacterDef.from_data((d as Dictionary)["PROFESSOR_CHARACTER"])
