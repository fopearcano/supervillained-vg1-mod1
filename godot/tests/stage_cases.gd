class_name StageCases
extends RefCounted
## The stages scripts/godot/dump/stage.dump.ts builds, built here the same way (test_map_renderer.gd, test_world.gd):
## a story stage as story/engine/stage.ts builds it (its rows parsed with its base and no exit required, the palette of
## `chapter` for its theme, the floor design of that chapter and map, the apron `apronFill(def.apron ??
## APRON_BY_THEME[theme])`, its buildings), the Green Zone as greenZoneScene.ts does (LEVEL_1 loaded, the palette of
## level 1 for 'greenzone', no floor design, the forest apron); and the dump's helpers: FNV-1a over text, numbers in
## hashed text written as `d` writes them.

## One stage, as the dump's `Stage`.
class Stage extends RefCounted:
	var key: String
	var chapter: float
	var level: Level.LevelData
	var palette: Dictionary
	var design: EnvironmentArt.FloorDesign
	var apron: int
	var buildings: Array[Buildings.BuildingPlacement] = []
	## A story stage (false: the Green Zone).
	var story: bool = true


## story/engine/stage.ts apronFill (module-private there): a solid ground of the legend, forest otherwise.
static func apron_fill(symbol: String) -> int:
	var e: Tiles.LegendEntry = Tiles.LEGEND.get(symbol)
	if e == null or e.ground == Tiles.BASE:
		return Tiles.Ground.FOREST
	var g: int = e.ground
	return g if not Tiles.is_ground_walkable(g) and g != Tiles.Ground.VOID else Tiles.Ground.FOREST


## The story stage `key` in the active art bank, `chapter` its first level.
static func story_stage(key: String, chapter: float) -> Stage:
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	var s: Stage = Stage.new()
	s.key = key
	s.chapter = chapter
	s.level = Level.parse_ascii_map(def.rows, def.base, false)
	s.palette = EnvironmentArt.palette_for_chapter(chapter, def.theme, StoryMaps.THEMES[def.theme])
	s.design = EnvironmentArt.floor_design_for_map(chapter, key, s.palette, s.level)
	s.apron = apron_fill(def.apron if def.apron != "" else StoryMaps.APRON_BY_THEME[def.theme])
	s.buildings = def.buildings
	return s


## The Green Zone in the active art bank.
static func green_zone() -> Stage:
	var s: Stage = Stage.new()
	s.key = "greenzone"
	s.chapter = 1
	s.level = Level.load_level(Levels.LEVEL_1)
	s.palette = EnvironmentArt.palette_for_chapter(1, "greenzone", Levels.LEVEL_1["palette"])
	s.design = null
	s.apron = Tiles.Ground.FOREST
	s.story = false
	return s


## Every stage of the dump, in its order (STORY_MAPS's, then the Green Zone); `chapters`: the fixture's table.
static func all(chapters: Dictionary) -> Array[Stage]:
	var out: Array[Stage] = []
	for key: String in StoryMaps.MAP_KEYS:
		out.append(story_stage(key, float(chapters[key])))
	out.append(green_zone())
	return out


## The MapRenderer World makes for a stage (its level textures built first).
static func renderer_for(s: Stage) -> MapRenderer:
	Build.build_level_textures(s.palette)
	var map: GameMap = GameMap.new(s.level)
	var terrain: bool = EnvironmentArt.environment_terrain(s.palette).size() > 0
	var env_id: Variant = s.palette.get("environment")
	var environment: String = str(env_id) if EnvironmentArt.has_environment_art(env_id) else ""
	var under: Dictionary[int, bool] = {}
	for p: Buildings.BuildingPlacement in s.buildings:
		if not Buildings.BUILDINGS.has(p.kind):
			continue
		for t: Buildings.FootprintTile in Buildings.footprint_tiles(p):
			under[map.index(int(t.i), int(t.j))] = true
	return MapRenderer.new(map, s.design, s.apron, environment, terrain, under)


## A chunk's draws in order: its sprites, then its overlays.
static func chunk_sprites(c: MapRenderer.Chunk) -> Array[MapRenderer.TileSprite]:
	var out: Array[MapRenderer.TileSprite] = []
	out.append_array(c.sprites)
	out.append_array(c.overlays)
	return out


## "name,x,y;" over draws (the dump's drawText).
static func draw_text(sprites: Array[MapRenderer.TileSprite]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for s: MapRenderer.TileSprite in sprites:
		parts.append("%s,%s,%s;" % [s.name, n(s.x), n(s.y)])
	return "".join(parts)


## A number as the dump's hashed text writes it (`d`): a safe integer plain, anything else (-0 included) its bits.
static func n(x: float) -> String:
	if is_finite(x) and x == floorf(x) and absf(x) <= 9007199254740991 and JsNumber.bits(x) != "d:8000000000000000":
		return "%d" % int(x)
	return JsNumber.bits(x)


## _lib.ts fnv1a over a text's UTF-8 bytes.
static func fnv(text: String) -> int:
	var h: int = 0x811c9dc5
	for b: int in text.to_utf8_buffer():
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h


## The dump's first view: 200 x 430 round the map's start.
static func start_view(map: GameMap) -> Depth.Rect:
	var sx: float = (map.start.x - map.start.y) * 16
	var sy: float = (map.start.x + map.start.y) * 8
	return Depth.Rect.new(JsMath.round(sx - 100), JsMath.round(sy - 215), 200, 430)


## A fixture's list of whole numbers (JSON gives floats) as ints, for check_eq against ints.
static func ints(list: Array) -> Array:
	var out: Array = []
	for x: Variant in list:
		out.append(int(x))
	return out
