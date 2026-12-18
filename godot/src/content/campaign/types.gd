## Port of src/content/campaign/types.ts
## The chapter data's types (docs/godot-port design note of phase 07, section 2): RefCounted inner classes with the TS
## fields in snake_case. An optional TS field is a Variant holding null when absent, or a typed field with a documented
## "absent" value where the TS only tests its truthiness. `Who` and `ThemeKey` are Strings. The script's steps are typed
## where the script is called (this file names no `Step`: no forward reference).
##
## Renamed: SubLevelDef's `script` is `script_fn` (Object's own property `script`).
class_name CampaignTypes
extends RefCounted

## One sub-level of the VG1 design ("what happens / play / source").
class SubLevelDef extends RefCounted:
	## '3.2'
	var id: String
	var title: String
	## Short "what happens", shown on the sub-level card.
	var happens: String
	## What it is built on: chronicle passages, the lecture, or "ADAPTATION" (docs/STORY-SOURCES.md).
	var source: String
	## The Green Zone walk (1.0): this sub-level is the walk in the park (docs/history/SPEC.md's level with this
	## number: treats, pee, poop, Bagnaskiz) instead of a story script. Absent (the TS undefined): 0 (the TS only tests
	## it for truth and passes it on as the level's number).
	var green_zone: int = 0
	## Builds a fresh script every time the sub-level is played: a Callable taking nothing and returning an Array of
	## Steps.
	var script_fn: Callable

	func _init(p_id: String = "", p_title: String = "", p_happens: String = "", p_source: String = "",
			p_script_fn: Callable = Callable(), p_green_zone: int = 0) -> void:
		id = p_id
		title = p_title
		happens = p_happens
		source = p_source
		script_fn = p_script_fn
		green_zone = p_green_zone

## A level (chapter) of the campaign.
class ChapterDef extends RefCounted:
	var number: int
	var title: String
	## Shorter title for the story menu (fits the 216-px-wide screen): a String, or null when absent.
	var menu_title: Variant = null
	var intro: String
	var cast: String
	## A ThemeKey (content/maps/story_maps.gd).
	var theme: String
	## Music for the chapter: 'greenzone' | 'level2' | 'level3' | 'level4' | 'level5' | 'level6' | 'level7' |
	## 'level8' | 'medieval'.
	var music: String
	var sub_levels: Array[SubLevelDef] = []
	## The Professor's aside after the level: a Dictionary {"text": String, "after": String (absent when the TS has
	## none)}.
	var professor: Dictionary = {}
	## The bullies in costume who come for the treats in this level's walks, in turn (the dream's
	## levels; story/walk/forage.gd): bark them off. None in the levels of the real world: an Array of RaiderDefs, or
	## null when absent.
	var raiders: Variant = null

## A bully at the treats: who comes (dressed in the level's costume), his name's speaker and his jeers.
class RaiderDef extends RefCounted:
	## A Who (entities/actor.gd).
	var who: String
	## The speaker (ui/story/speakers.gd) whose name and colour his notice and jeers take.
	var speaker: String
	## What he says over the treats, in turn.
	var lines: Array[String] = []

	func _init(p_who: String = "", p_speaker: String = "", p_lines: Array[String] = []) -> void:
		who = p_who
		speaker = p_speaker
		lines = p_lines
