## Port of src/content/levels/index.ts
class_name Levels
extends RefCounted
## The playable levels (the Green Zone's), and the data of src/content/levels/level1.ts (DATA+PORT): its
## GREEN_ZONE_ROAD, the rows `buildGreenZoneRows()` makes and LEVEL_1, in godot/data/levels/level1.json (exported from
## the TS in phases 03 to 15, when the export failed unless LEVEL_1 held the generator's rows; since phase 16 the file is
## the source, which `npm run tiled:import` writes: docs/godot-port/reference/phase16-design-note.md). A LevelDef is a
## Dictionary with the TS's keys (Level, "LevelDef"): JsData's shared value, never changed.

const DATA: String = "res://data/levels/level1.json"

static var _data: Dictionary = JsData.load(DATA)

## The park's main gravel road, start (90, 90) to exit (4, 4), in tile coordinates (level1.ts GREEN_ZONE_ROAD).
static var GREEN_ZONE_ROAD: Array[SvProjection.Vec2] = _road()

static func _road() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for p: Dictionary in _data["GREEN_ZONE_ROAD"]:
		out.append(SvProjection.Vec2.new(float(p["x"]), float(p["y"])))
	return out

## The Green Zone's rows (level1.ts `buildGreenZoneRows()`, made by the TS and exported): a fresh copy each call.
static func build_green_zone_rows() -> PackedStringArray:
	return PackedStringArray(_data["buildGreenZoneRows"])

## level1.ts LEVEL_1.
static var LEVEL_1: Dictionary = _data["LEVEL_1"]

## Ordered list of playable levels. Add new levels here.
static var LEVELS: Array[Dictionary] = [LEVEL_1]

## The level of that number, or null (the TS's undefined).
static func level_by_number(n: float) -> Variant:
	for l: Dictionary in LEVELS:
		if float(l["number"]) == n:
			return l
	return null
