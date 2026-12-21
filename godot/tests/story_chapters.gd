## New, no TS twin (phase 09): the eight levels of the TS campaign as the story's screens read them, built from the
## fixture story_chapters/chapters (scripts/godot/dump/story_chapters.dump.ts): ChapterDefs with every field the cards,
## the story menu, a level's screen, COUCH and the summary read (number, title, menu_title, intro, cast, theme, music,
## professor, the sub-levels' id, title, happens, source and green_zone; no script: `script_fn` empty). Phases 09 to 13
## read it where `Chapters.CHAPTERS` listed the ported levels only; since phase 14 CHAPTERS lists all eight, and
## test_summary.gd checks this fixture equals them field by field (the screens' tests that still build from it read the
## TS's chapters).
## `swap(list)` puts a list in `Chapters.CHAPTERS` and gives the one it replaced; `restore(old)` puts that back (a test
## swaps in `_begin` or around its body, and restores even when a check fails: the next test reads the real list).
## `TS_ENDING_BODY` and `TS_NOTES` (SV-Bowl prompt 13): the TS's endings' copy, beside its chapters.
class_name StoryChaptersFixture
extends RefCounted

## The TS's endings' copy (src/core/flow/storyCards.ts's two paragraphs, src/content/campaign/endings.ts's six notes), as
## StoryCards.ending_card and Endings.ending_notes take it: the copy the TS's card and meter fixtures were recorded on.
## SV-Bowl prompt 13 rewrote the live copy on purpose (StoryCards.ENDING_BODY, Endings.NOTES; DECISIONS.md, "The
## framing"): the fixtures hold the renderer and the branches to the TS's with this.
const TS_ENDING_BODY: Dictionary = {
	"knight": "IN A LULL IN THE LOOTING HE CALLED THE PILGRIMS TO THEIR OATH, IN HIS OWN WORDS, AND UNDER THE DESK HE TOLD IT THAT WAY. ON THE LAWN BAGNASKIZ STEPPED ASIDE AND THE LANE STAYED OPEN. ZAMPANO DID NOT BECOME A HERO. HE WAS A SMALL KNIGHT WHO SAID ONE TRUE THING AT THE RIGHT MOMENT, AND HE IS A SMALL DOG WHO CAN SAY IT AGAIN TOMORROW.",
	"alpha": "HE STOOD SILENT WHILE NIKETAS CALLED THE PILGRIMS TO THEIR OATH, AND UNDER THE DESK HE GAVE THE LINE BACK TO ITS OWNER. ON THE LAWN BAGNASKIZ STEPPED ASIDE ANYWAY, AND THE LANE STAYED OPEN. THE GIRL IS WITH HER FAMILY EITHER WAY; WHAT DIFFERS IS THE STORY HE CAN HONESTLY TELL. HE TOLD THAT ONE.",
}
const TS_NOTES: Dictionary = {
	"high": "HE KEPT THE FORMS HE SWORE TO, EVEN THE SMALL ONES NOBODY CHECKS.",
	"mid": "HE KEPT MOST OF THE FORMS HE SWORE TO. ABOUT THE REST HE HAS A LONG EXPLANATION.",
	"low": "HE BROKE THE FORMS HE SWORE TO, AND EVERY AUTHORITY FORGAVE HIM. HE HAS NOT QUITE FORGIVEN HIMSELF.",
	"fond": "THE CAMP REMEMBERS HIM FONDLY. THE DOGS AT THE FENCES WATCH HIM DRINK AND SAY NOTHING.",
	"fair": "THE CAMP REMEMBERS HIM, MORE OR LESS.",
	"marshal": "THE MARSHAL REMEMBERS WHO SPOKE AGAINST HIM. HE WALKED ON ANYWAY.",
}


## The TS's CHAPTERS (all eight), as ChapterDefs.
static func chapters() -> Array[CampaignTypes.ChapterDef]:
	var out: Array[CampaignTypes.ChapterDef] = []
	for c: Dictionary in Fixtures.load("story_chapters/chapters"):
		var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
		ch.number = int(c["number"])
		ch.title = str(c["title"])
		ch.menu_title = c["menuTitle"]
		ch.intro = str(c["intro"])
		ch.cast = str(c["cast"])
		ch.theme = str(c["theme"])
		ch.music = str(c["music"])
		var prof: Dictionary = c["professor"]
		ch.professor = {"text": str(prof["text"])}
		if prof["after"] != null:
			ch.professor["after"] = str(prof["after"])
		for s: Dictionary in c["subLevels"]:
			ch.sub_levels.append(CampaignTypes.SubLevelDef.new(str(s["id"]), str(s["title"]), str(s["happens"]),
				str(s["source"]), Callable(), int(s["greenZone"])))
		out.append(ch)
	return out


## The chapter of number `n` among `list` (null when none).
static func chapter(list: Array[CampaignTypes.ChapterDef], n: int) -> CampaignTypes.ChapterDef:
	for ch: CampaignTypes.ChapterDef in list:
		if ch.number == n:
			return ch
	return null


## The sub-level `id` among `list` (null when none).
static func sub_level(list: Array[CampaignTypes.ChapterDef], id: String) -> CampaignTypes.SubLevelDef:
	for ch: CampaignTypes.ChapterDef in list:
		for s: CampaignTypes.SubLevelDef in ch.sub_levels:
			if s.id == id:
				return s
	return null


## Puts `list` in Chapters.CHAPTERS; gives the list it replaced (for `restore`).
static func swap(list: Array[CampaignTypes.ChapterDef]) -> Array[CampaignTypes.ChapterDef]:
	var old: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	Chapters.CHAPTERS = list
	return old


## Puts back the list `swap` gave.
static func restore(old: Array[CampaignTypes.ChapterDef]) -> void:
	Chapters.CHAPTERS = old
