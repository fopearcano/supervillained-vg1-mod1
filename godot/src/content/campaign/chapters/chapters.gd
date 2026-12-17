## Port of src/content/campaign/chapters/index.ts
## The levels of the campaign. Until phase 14 CHAPTERS lists the ported levels only (level 1 since phase 08; the TS
## lists [CH1, CH2, CH3, CH4, CH5, CH6, CH7, CH8]): each chapter phase adds its level here.
class_name Chapters
extends RefCounted

## The eight levels of the VG1 design, in order.
static var CHAPTERS: Array[CampaignTypes.ChapterDef] = [Ch1.CH1]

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
