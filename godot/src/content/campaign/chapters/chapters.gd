## Port of src/content/campaign/chapters/index.ts
## The levels of the campaign: all eight, as the TS's [CH1, CH2, CH3, CH4, CH5, CH6, CH7, CH8] (each chapter phase added
## its level: level 1 in phase 08, levels 2 and 3 in 10, 4 in 11, 5 and 6 in 12, 7 in 13, 8 in 14).
class_name Chapters
extends RefCounted

## The eight levels of the VG1 design, in order.
static var CHAPTERS: Array[CampaignTypes.ChapterDef] = [Ch1.CH1, Ch2.CH2, Ch3.CH3, Ch4.CH4, Ch5.CH5, Ch6.CH6, Ch7.CH7, Ch8.CH8]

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
