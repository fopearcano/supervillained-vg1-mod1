## Port of src/content/campaign/chapters/index.ts
## The levels of the campaign. Until phase 14 CHAPTERS lists the ported levels only (level 1 since phase 08, levels 2
## and 3 since phase 10, level 4 since phase 11, levels 5 and 6 since phase 12, level 7 since phase 13; the TS lists
## [CH1, CH2, CH3, CH4, CH5, CH6, CH7, CH8]): each chapter phase adds its level here.
## Godot-only until phase 14: LEVELS_IN_GAME and `all_ported()`, which StoryFlow asks before it shows the ending (where
## the TS goes on into a level the port has not yet: the development card NOT PORTED YET, then the story's menu).
class_name Chapters
extends RefCounted

## The eight levels of the VG1 design, in order.
static var CHAPTERS: Array[CampaignTypes.ChapterDef] = [Ch1.CH1, Ch2.CH2, Ch3.CH3, Ch4.CH4, Ch5.CH5, Ch6.CH6, Ch7.CH7]

## Godot-only (see the header): the TS's number of levels.
const LEVELS_IN_GAME: int = 8


## Godot-only (see the header): every level of the TS is in CHAPTERS (false until phase 14 ports level 8).
static func all_ported() -> bool:
	return CHAPTERS.size() >= LEVELS_IN_GAME

## The sub-level of an id: a Dictionary {"chapter": ChapterDef, "index": int}, or null.
static func find_sub_level(id: String) -> Variant:
	for chapter: CampaignTypes.ChapterDef in CHAPTERS:
		var index: int = -1
		for k: int in chapter.sub_levels.size():
			if chapter.sub_levels[k].id == id:
				index = k
				break
		if index >= 0:
			return {"chapter": chapter, "index": index}
	return null
