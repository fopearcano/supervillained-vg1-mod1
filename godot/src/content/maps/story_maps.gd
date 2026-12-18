## Port of src/content/maps/storyMaps.ts
class_name StoryMaps
extends RefCounted
## The story's stages (STORY_MAPS: the story maps of storyMaps.ts and each level's errand stages of errands/*.ts, which
## errands/index.ts spreads into it), the themes' palettes (THEMES), what lies beyond an open edge (APRON_BY_THEME,
## mapRows.ts) and the plans (cityPlan.ts, venicePlan.ts): data (README, section 7), exported from the TS in phases 03 to
## 15 into godot/data/maps/<key>.json (the final rows, after `structureStoryRows`; its `width`, `height` and `checksum`
## are the exporter's), godot/data/themes.json (with STORY_MAP_KEYS: STORY_MAPS's keys in the TS's order) and
## godot/data/plans/{city,venice}.json, and read here once. Since phase 16 those files are the source, written by the
## tools (scripts/city/write.py, scripts/venice/write.py, npm run tiled:import; docs/godot-port/reference/
## phase16-design-note.md) in the same format. `structureStoryRows` was applied by the exporter (the runtime needs only
## the final rows) and is not ported.
##
## Types: ThemeKey and MapKey are Strings; a Palette is a Dictionary with the TS's keys (JsData's shared value: never
## changed, `duplicate(true)` first); a StoryMap (mapRows.ts) is the inner class below. The plans are JsData's values
## as they are: their `BuildingPlacement` lists are read into Buildings.BuildingPlacement by the maps that use them.

const THEMES_DATA: String = "res://data/themes.json"
const MAPS_DIR: String = "res://data/maps/"
const CITY_PLAN_DATA: String = "res://data/plans/city.json"
const VENICE_PLAN_DATA: String = "res://data/plans/venice.json"

## What a story stage is made of (mapRows.ts StoryMap).
class StoryMap extends RefCounted:
	## A ThemeKey.
	var theme: String
	## Ground under props and markers.
	var base: String
	var rows: PackedStringArray
	## The ground drawn outside the map where its edge is open (a legend symbol of a solid ground: '#', '%' or '~');
	## "" when the map has none of its own (the TS's undefined: APRON_BY_THEME then). Drawing only
	## (systems/world/apron.ts).
	var apron: String = ""
	## Buildings bigger than a tile (systems/world/buildings.ts): each on a rectangle of '%' tiles of the rows, (i, j)
	## its back (top) corner. Drawing only: the rows stay the collision. Empty when the map has none (the TS's undefined;
	## every reader takes undefined and [] alike: `opts.buildings?.length`, `?? []`).
	var buildings: Array[Buildings.BuildingPlacement] = []

static var _themes: Dictionary = JsData.load(THEMES_DATA)

## Every theme's palette (storyMaps.ts THEMES), by ThemeKey.
static var THEMES: Dictionary[String, Dictionary] = _theme_table()

static func _theme_table() -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	var t: Dictionary = _themes["THEMES"]
	for k: String in t:
		out[k] = t[k]
	return out

## What lies beyond a map whose edge is open, by theme (mapRows.ts APRON_BY_THEME): a legend symbol.
static var APRON_BY_THEME: Dictionary[String, String] = _apron_table()

static func _apron_table() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	var t: Dictionary = _themes["APRON_BY_THEME"]
	for k: String in t:
		out[k] = str(t[k])
	return out

## STORY_MAPS's keys, in the TS's order (Object.keys(STORY_MAPS)).
static var MAP_KEYS: PackedStringArray = PackedStringArray(_themes["STORY_MAP_KEYS"])

## Every story stage, by MapKey, in the TS's order.
static var STORY_MAPS: Dictionary[String, StoryMap] = _maps()

static func _maps() -> Dictionary[String, StoryMap]:
	var out: Dictionary[String, StoryMap] = {}
	for key: String in MAP_KEYS:
		out[key] = map_from_data(JsData.load(MAPS_DIR + key + ".json"))
	return out

## A StoryMap of a map's data file (godot/data/maps/<key>.json).
static func map_from_data(d: Dictionary) -> StoryMap:
	var m: StoryMap = StoryMap.new()
	m.theme = str(d["theme"])
	m.base = str(d["base"])
	m.rows = PackedStringArray(d["rows"])
	if d.has("apron"):
		m.apron = str(d["apron"])
	if d.has("buildings"):
		m.buildings = placements(d["buildings"])
	return m

## A plan's `BuildingPlacement[]` (data: `{ kind, i, j }`) as Buildings.BuildingPlacement.
static func placements(list: Array) -> Array[Buildings.BuildingPlacement]:
	var out: Array[Buildings.BuildingPlacement] = []
	for p: Dictionary in list:
		out.append(Buildings.BuildingPlacement.new(str(p["kind"]), float(p["i"]), float(p["j"])))
	return out

## The Green Zone's map file (godot/data/maps/greenzone.json: LEVEL_1's rows, base '.', theme greenzone), as a StoryMap
## (no TS twin: the debug menu's STAGES lists it beside the story's stages).
static func green_zone_map() -> StoryMap:
	return map_from_data(JsData.load(MAPS_DIR + "greenzone.json"))

## cityPlan.ts's exports (CITY_BUILDINGS, CITY_SPOTS), as the data holds them.
static var CITY_PLAN: Dictionary = JsData.load(CITY_PLAN_DATA)

## venicePlan.ts's exports (VENICE_BUILDINGS, ST_MARKS_BUILDINGS, LIDO_BUILDINGS, the places, LEVEL3_SPOTS, LEVEL3_LINES,
## LEVEL3_SAYS), as the data holds them.
static var VENICE_PLAN: Dictionary = JsData.load(VENICE_PLAN_DATA)
