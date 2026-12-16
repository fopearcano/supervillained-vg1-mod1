## Port of tests/level.test.ts
extends TestCase
## The ASCII level parser (godot/src/systems/world/level.gd, tiles.gd): every it() of "ASCII level parser" as a test_*
## method (a TS `toThrow` is an error logged with the TS message and a null result: godot/CLAUDE.md, rule 6).
## "shipped levels" (each level of LEVELS loads, its exit reachable from the start: GameMap's exitDistance over 50,
## playableCount over 500, progressAt 0 at the start and 1 at the exit): one test over Levels.LEVELS (the TS makes an
## it() per level, `${def.id} loads and the exit is reachable from the start`).
## Fixtures (scripts/godot/dump/world.dump.ts, the TS parser and GameMap in the harness's Chromium):
## - `world/parse_cases`: parseAsciiMap over small maps, good and bad: the error's message, or the map (its ground as
##   bytes, props, markers in their order, start, exit);
## - `world/parsed_maps`: every map of godot/data/maps/ (the data export, read here through JsData) parsed as the TS
##   parses it (a story stage with its base and requireExit false, the Green Zone with the defaults), the ground as its
##   FNV-1a hash and its counts per Ground, and the GameMap made of it (playableCount, cleanCount, the FNV-1a of
##   exitDistance's bytes, the distance at the start, the reachable tiles). The data files' own width, height and
##   checksum are checked against the rows too.

const TINY: Array = ["#####", "#S.T#", "#=B,#", "#W.E#", "#####"]

## FNV-1a (32 bits) over bytes: _lib.ts's `fnv1a`.
static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## Runs `fn` (a parse), checks it logs exactly one error and gives null; returns the error's text.
func _error_of(fn: Callable, label: String) -> String:
	var before: int = logged_errors.size()
	var out: Variant = fn.call()
	var got: int = logged_errors.size() - before
	check(got == 1, "%s: one error logged, got %d" % [label, got])
	check(out == null, "%s: no map" % label)
	var text: String = logged_errors[before] if got >= 1 else ""
	logged_errors.resize(before)
	return text

## The message of an error `push_error` logged (the runner's Logger writes "<file>:<line> push_error() <rationale>
## <code>", the message being the code), to compare with the TS's text exactly.
static func _message_of(text: String) -> String:
	var at: int = text.find("push_error() ")
	return text.substr(at + 13).strip_edges(true, false) if at >= 0 else text

## A fixture value with every whole float made an int (Godot's JSON reads every number as a float), walked.
static func _norm(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			var f: float = v
			return int(f) if f == floorf(f) and absf(f) < 9007199254740992 else f
		TYPE_ARRAY:
			var out: Array = []
			for x: Variant in v:
				out.append(_norm(x))
			return out
		TYPE_DICTIONARY:
			var src: Dictionary = v
			var out: Dictionary = {}
			for k: Variant in src:
				out[k] = _norm(src[k])
			return out
	return v

## The parsed map as the fixtures hold it (world.dump.ts `shape`).
static func _shape(m: Level.LevelData, ground_bytes: bool) -> Dictionary:
	var counts: Array = []
	counts.resize(14)
	counts.fill(0)
	for g: int in m.ground:
		counts[g] += 1
	var props: Array = []
	for p: Level.PropPlacement in m.props:
		props.append([p.kind, p.i, p.j])
	var markers: Array = []
	for k: String in m.markers:
		markers.append([k, m.markers[k].i, m.markers[k].j])
	return {
		"width": m.width,
		"height": m.height,
		"ground": Array(m.ground) if ground_bytes else fnv1a(m.ground),
		"counts": counts,
		"props": props,
		"markers": markers,
		"start": [m.start.i, m.start.j],
		"exit": [m.exit.i, m.exit.j],
	}

## The GameMap made of a parsed map, as the fixture holds it (world.dump.ts `mapShape`).
static func _map_shape(m: Level.LevelData) -> Dictionary:
	var map: GameMap = GameMap.new(m)
	var reachable: int = 0
	for x: int in map.exit_distance:
		if x >= 0:
			reachable += 1
	return {
		"playableCount": map.playable_count,
		"cleanCount": map.clean_count,
		"exitDistance": fnv1a(map.exit_distance.to_byte_array()),
		"startDistance": map.exit_distance[map.index(m.start.i, m.start.j)],
		"reachable": reachable,
	}

## Each key of `want` compared with `got`'s (a mismatch reported by key).
func _check_fields(got: Dictionary, want: Dictionary, label: String) -> void:
	for k: Variant in want:
		check(got.has(k), "%s: no %s" % [label, k])
		if got.has(k):
			check_eq(got[k], want[k], "%s %s" % [label, k])

# --- tests/level.test.ts, "ASCII level parser" ------------------------------------------------------------------------

func test_parses_ground_props_and_markers() -> void:
	var m: Level.LevelData = Level.parse_ascii_map(TINY)
	check_eq(m.width, 5)
	check_eq(m.height, 5)
	check_eq([m.start.i, m.start.j], [1, 1])
	check_eq([m.exit.i, m.exit.j], [3, 3])
	check_eq(m.ground[0], Tiles.Ground.FOREST)
	check_eq(m.ground[2 * 5 + 1], Tiles.Ground.PATH)
	check_eq(m.ground[3 * 5 + 1], Tiles.Ground.WATER)
	check_eq(m.ground[2 * 5 + 3], Tiles.Ground.TALL_GRASS)
	var kinds: Array[String] = []
	for p: Level.PropPlacement in m.props:
		kinds.append(p.kind)
	kinds.sort()
	var want: Array[String] = ["bush", "tree"]
	check_eq(kinds, want)

func test_rejects_unknown_symbols_with_a_position() -> void:
	var text: String = _error_of(func() -> Variant: return Level.parse_ascii_map(["S?E"]), "S?E")
	check(text.contains("row 0, column 1"), "the position: " + text)

func test_requires_exactly_one_start_and_one_exit() -> void:
	_error_of(func() -> Variant: return Level.parse_ascii_map(["...E"]), "...E")
	var m: Level.LevelData = Level.parse_ascii_map(["S.."], ".", false)
	check_eq([m.exit.i, m.exit.j], [0, 0])
	_error_of(func() -> Variant: return Level.parse_ascii_map(["S.."]), "S..")
	var text: String = _error_of(func() -> Variant: return Level.parse_ascii_map(["SSE"]), "SSE")
	check(text.contains("Duplicate start"), "Duplicate start: " + text)

func test_pads_short_rows_with_void() -> void:
	var m: Level.LevelData = Level.parse_ascii_map(["S.E", "."])
	check_eq(m.width, 3)
	check_eq(m.ground[1 * 3 + 2], Tiles.Ground.VOID)

# --- tests/level.test.ts, "shipped levels" -----------------------------------------------------------------------------

func test_every_shipped_level_loads_and_the_exit_is_reachable_from_the_start() -> void:
	check(Levels.LEVELS.size() >= 1, "LEVELS")
	for def: Dictionary in Levels.LEVELS:
		var id: String = str(def["id"])
		var level: Level.LevelData = Level.load_level(def)
		check(level != null, id + " loads")
		if level == null:
			continue
		var map: GameMap = GameMap.new(level)
		var d: int = map.exit_distance[map.index(level.start.i, level.start.j)]
		check(d > 50, "%s: exit distance %d" % [id, d])
		check(map.playable_count > 500, "%s: playableCount %d" % [id, map.playable_count])
		check_bits(map.progress_at(map.start.x, map.start.y), 0.0, id + ": progress at the start")
		check_bits(map.progress_at(map.exit.x, map.exit.y), 1.0, id + ": progress at the exit")

func test_level_by_number() -> void:
	check(Levels.level_by_number(1) == Levels.LEVEL_1, "level 1")
	check(Levels.level_by_number(2) == null, "no level 2")
	check(Levels.LEVELS[0] == Levels.LEVEL_1, "LEVELS lists LEVEL_1")

# --- The data loaders (Levels, StoryMaps: no TS test) -------------------------------------------------------------------

func test_the_story_maps_loader_holds_the_datas_stages_in_the_ts_order() -> void:
	var cases: Array = Fixtures.load("world/parsed_maps")
	var keys: Array[String] = []
	for c: Dictionary in cases:
		if c["key"] != "greenzone":
			keys.append(c["key"])
	var loaded: Array[String] = []
	for key: String in StoryMaps.STORY_MAPS:
		loaded.append(key)
	check_eq(loaded, keys, "STORY_MAPS's keys in the TS's order (Object.entries, the fixture's)")
	check_eq(Array(StoryMaps.MAP_KEYS), Array(keys), "MAP_KEYS")
	for key: String in StoryMaps.STORY_MAPS:
		var m: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var data: Dictionary = JsData.load("res://data/maps/%s.json" % key)
		check_eq(m.rows, PackedStringArray(data["rows"]), key + ": rows")
		check_eq(m.base, str(data["base"]), key + ": base")
		check_eq(m.theme, str(data["theme"]), key + ": theme")
		check_eq(m.apron, str(data.get("apron", "")), key + ": apron")
		var want: Array = data.get("buildings", [])
		check_eq(m.buildings.size(), want.size(), key + ": buildings")
		for k: int in mini(m.buildings.size(), want.size()):
			var b: Buildings.BuildingPlacement = m.buildings[k]
			check(b.kind == str(want[k]["kind"]) and b.i == float(want[k]["i"]) and b.j == float(want[k]["j"]),
				"%s: building %d" % [key, k])
		check(StoryMaps.THEMES.has(m.theme), key + ": its theme's palette")
		check(StoryMaps.APRON_BY_THEME.has(m.theme), key + ": its theme's apron")
	var gz: StoryMaps.StoryMap = StoryMaps.green_zone_map()
	check_eq(gz.rows, PackedStringArray(Levels.LEVEL_1["source"]["rows"]), "the Green Zone's map: LEVEL_1's rows")
	check_eq([gz.theme, gz.base, gz.apron, gz.buildings.size()], ["greenzone", ".", "", 0], "the Green Zone's map")
	check_eq(Levels.GREEN_ZONE_ROAD.size(), (JsData.load(Levels.DATA)["GREEN_ZONE_ROAD"] as Array).size(), "GREEN_ZONE_ROAD")
	check_bits(Levels.GREEN_ZONE_ROAD[0].x, 90.0, "the road's start")
	check_bits(Levels.GREEN_ZONE_ROAD[Levels.GREEN_ZONE_ROAD.size() - 1].y, 4.0, "the road's end")

# --- The loader and the rest of level.ts (no TS test) ----------------------------------------------------------------

func test_load_level_reads_ascii_and_refuses_tiled() -> void:
	var def: Dictionary = {"id": "x", "source": {"format": "ascii", "rows": ["S.E"]}}
	var level: Level.LevelData = Level.load_level(def)
	check(level != null and level.def == def, "an ASCII level keeps its def")
	check(level != null and level.exit.i == 2, "parsed with the defaults")
	var text: String = _error_of(func() -> Variant: return Level.load_level({"source": {"format": "tiled", "url": "x"}}), "tiled")
	check_eq(_message_of(text), "Tiled import is not implemented yet", "the TS message")
	var before: int = logged_errors.size()
	check(Level.load_level({"source": {"format": "other"}}) == null, "another format: nothing (the TS switch falls through)")
	check_eq(logged_errors.size(), before, "and no error")
	text = _error_of(func() -> Variant: return Level.load_level({"source": {"format": "ascii", "rows": ["S.."]}}), "no exit")
	check_eq(_message_of(text), "Map has no exit 'E'", "the parser's message")

func test_ground_at_is_void_outside() -> void:
	var m: Level.LevelData = Level.parse_ascii_map(TINY)
	check_eq(Level.ground_at(m, 1, 2), Tiles.Ground.PATH)
	check_eq(Level.ground_at(m, -1, 0), Tiles.Ground.VOID)
	check_eq(Level.ground_at(m, 5, 0), Tiles.Ground.VOID)
	check_eq(Level.ground_at(m, 0, 5), Tiles.Ground.VOID)
	check_eq(Level.ground_at(GameMap.new(m), 3, 2), Tiles.Ground.TALL_GRASS)

func test_the_legend_and_the_walkable_grounds() -> void:
	check_eq(Tiles.LEGEND.size(), 38)
	check_eq(Tiles.LEGEND["G"].ground, Tiles.Ground.DEEP)
	check_eq(Tiles.LEGEND["G"].prop, "galley")
	check_eq(Tiles.LEGEND["S"].ground, Tiles.BASE)
	check_eq(Tiles.LEGEND["S"].marker, "start")
	var walkable: Array[int] = []
	for g: int in 14:
		if Tiles.is_ground_walkable(g):
			walkable.append(g)
	var want: Array[int] = [1, 2, 3, 4, 6, 7, 8, 9, 12, 13]
	check_eq(walkable, want)
	check_eq(Tiles.PROP_INFO.size(), 23)
	check_eq(Tiles.PROP_SPRITE.size(), 23)
	for k: String in Tiles.PROP_INFO:
		check(Tiles.PROP_SPRITE.has(k) and Tiles.PROP_SPRITE[k].key == k, "a sprite for " + k)

# --- Fixtures -------------------------------------------------------------------------------------------------------

func test_parse_cases_as_the_ts() -> void:
	var cases: Array = Fixtures.load("world/parse_cases")
	check(cases.size() >= 30, "the fixture holds its cases (%d)" % cases.size())
	var errors: int = 0
	for c: Dictionary in cases:
		var rows: Array = c["rows"]
		var opts: Dictionary = c["opts"] if c["opts"] != null else {}
		var base: String = opts.get("base", ".")
		var require_exit: bool = not (opts.has("requireExit") and opts["requireExit"] == false)
		var label: String = "%s %s" % [str(rows), str(opts)]
		if c["error"] != null:
			errors += 1
			var text: String = _error_of(func() -> Variant: return Level.parse_ascii_map(rows, base, require_exit), label)
			check_eq(_message_of(text), str(c["error"]), "%s: the TS message (logged %s)" % [label, text])
		else:
			var m: Level.LevelData = Level.parse_ascii_map(rows, base, require_exit)
			check(m != null, label + ": parsed")
			if m != null:
				_check_fields(_shape(m, true), _norm(c["out"]), label)
	check(errors >= 15, "the fixture holds the errors (%d)" % errors)

func test_every_map_of_the_data_parsed_as_the_ts() -> void:
	var cases: Array = Fixtures.load("world/parsed_maps")
	var keys: Array[String] = []
	for c: Dictionary in cases:
		keys.append(c["key"])
	# Every map of godot/data/maps/, and no other: the fixture's maps are the data's.
	var files: Array[String] = []
	for f: String in DirAccess.get_files_at("res://data/maps"):
		if f.ends_with(".json"):
			files.append(f.get_basename())
	files.sort()
	var sorted_keys: Array[String] = keys.duplicate()
	sorted_keys.sort()
	check_eq(files, sorted_keys, "the maps of godot/data/maps/")
	check(keys.size() >= 34, "the 33 story and errand stages and the Green Zone (%d)" % keys.size())
	for c: Dictionary in cases:
		var key: String = c["key"]
		var data: Dictionary = JsData.load("res://data/maps/%s.json" % key)
		var rows: Array = data["rows"]
		var width: int = 0
		for r: Variant in rows:
			width = maxi(width, (r as String).length())
		check_eq(width, int(data["width"]), key + ": the data's width")
		check_eq(rows.size(), int(data["height"]), key + ": the data's height")
		check_eq(fnv1a("\n".join(PackedStringArray(rows)).to_utf8_buffer()), int(data["checksum"]), key + ": the data's checksum")
		check_eq(str(data["base"]), str(c["base"]), key + ": base")
		var m: Level.LevelData = Level.parse_ascii_map(rows, data["base"], bool(c["requireExit"]))
		check(m != null, key + ": parsed")
		if m == null:
			continue
		var want: Dictionary = _norm(c)
		_check_fields(_shape(m, false), {
			"width": want["width"], "height": want["height"], "ground": want["ground"], "counts": want["counts"],
			"props": want["props"], "markers": want["markers"], "start": want["start"], "exit": want["exit"],
		}, key)
		_check_fields(_map_shape(m), want["map"], key + " GameMap")

func test_the_green_zone_level_holds_the_green_zone_map() -> void:
	var level: Dictionary = JsData.load("res://data/levels/level1.json")
	var map: Dictionary = JsData.load("res://data/maps/greenzone.json")
	var def: Dictionary = level["LEVEL_1"]
	check_eq(def["source"]["rows"], map["rows"], "LEVEL_1's rows are the map's")
	check_eq(level["buildGreenZoneRows"], map["rows"], "buildGreenZoneRows() is the map's")
	# The data's doubles decoded (JsData): a pollution wave's radius, 2.4, and the level's seed.
	check_bits(def["events"]["pollutionWaves"][0]["radius"], 2.4, "a pollution wave's radius")
	check_bits(def["seed"], 20240501, "the seed")
	var m: Level.LevelData = Level.load_level(def)
	check(m != null and m.def == def, "LEVEL_1 loads")
	var cases: Array = Fixtures.load("world/parsed_maps")
	for c: Dictionary in cases:
		if c["key"] == "greenzone" and m != null:
			check_eq(fnv1a(m.ground), int(c["ground"]), "loadLevel(LEVEL_1)'s ground")
			check_eq([m.start.i, m.start.j, m.exit.i, m.exit.j], _norm(c["start"] + c["exit"]), "start and exit")
