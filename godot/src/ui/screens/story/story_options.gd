## Port of src/ui/screens/story/storyOptions.ts
## The story's rows of OPTIONS (the full game; the Green Zone test edition has none).
##
## (`class_name StoryOptions`: the module's `storyOptions` is the static `StoryOptions.story_options`; the TS interface
## `StoryOptionActions` is a Dictionary of Callables with the keys `difficulty` (-> String), `cycle_difficulty`,
## `text_speed` (-> String), `cycle_text_speed`, `levels`, `book`; the TS `MoreOptions` it returns is the Dictionary
## OptionsScene reads: `settings` and `screens`, each an Array of Menu.MenuItem.)
class_name StoryOptions
extends RefCounted

## The DIFFICULTY row's label: the level's name and what it means. "DIFFICULTY: CRUSADER" (20
## letters) is wider than an OPTIONS button (the pixel font has no narrower spacing), so the row
## reads the name with EASY, MEDIUM or HARD instead.
const DIFFICULTY_LABELS: Dictionary[String, String] = {
	"squire": "SQUIRE (EASY)",
	"knight": "KNIGHT (MEDIUM)",
	"crusader": "CRUSADER (HARD)",
}


## The story's rows of OPTIONS (the full game; the Green Zone test edition has none): DIFFICULTY
## (SQUIRE, KNIGHT, CRUSADER) and TEXT speed under the sound rows, LEVELS (REPLAY) and the WONDERS
## BOOK under CONTROLS.
static func story_options(actions: Dictionary) -> Dictionary:
	var difficulty: Callable = actions["difficulty"]
	var text_speed: Callable = actions["text_speed"]
	var settings: Array[Menu.MenuItem] = [
		Menu.item(func() -> String: return DIFFICULTY_LABELS[difficulty.call()], actions["cycle_difficulty"], Retro.C.orange),
		Menu.item(func() -> String: return "TEXT: %s" % text_speed.call(), actions["cycle_text_speed"], Retro.C.cyan),
	]
	var screens: Array[Menu.MenuItem] = [
		Menu.item("LEVELS (REPLAY)", actions["levels"], Retro.C.yellow),
		Menu.item("WONDERS BOOK", actions["book"], Retro.C.pink),
	]
	return {"settings": settings, "screens": screens}
