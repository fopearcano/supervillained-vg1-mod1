## Port of tests/terrainArt.test.ts
extends TestCase
## The Color Ink ground composition (godot/src/core/assets/terrain_art.gd): every it() of "Color Ink ground composition"
## as a test_* method. The banks' manifests are their copies under res://art/ (scripts/godot/sync_art.py), read with
## JsJson (JSON.parse); a PNG's size comes from its file's header (PngPixels.png_size, the TS's readUInt32BE(16) and
## (20)); the maps are the data's (StoryMaps, Levels.LEVEL_1's rows), parsed as the TS test parses them. Then the
## fixture `terrain/frames` (scripts/godot/dump/terrain.dump.ts: terrainArt.ts in the harness's Chromium): the frame
## choices for every tile of every map (the 33 stages and the Green Zone) with the zone its theme falls back to in each
## bank, compared exactly (integer maths and hash2 only), as one FNV-1a per map and stream.

const BANKS: Array[String] = ["environment-ink", "environment-ink-vibrant"]

func _manifest(bank: String) -> Dictionary:
	return JsJson.parse(FileAccess.get_file_as_string("res://art/%s/manifest.json" % bank))

static func _map(rows: Array, base: String = ".") -> GameMap:
	return GameMap.new(Level.parse_ascii_map(rows, base, false))

## [theme, map] for the Green Zone (LEVEL_1's rows) and every story stage, in the TS order.
static func _maps() -> Array:
	var park: Dictionary = Levels.LEVEL_1["source"]
	var out: Array = [["greenzone", _map(park["rows"])]]
	for key: String in StoryMaps.STORY_MAPS:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		out.append([def.theme, _map(def.rows, def.base)])
	return out

static var _material_re: RegEx = RegEx.create_from_string("^floorArt_([a-z]+)_")

static func _material(frame: String) -> String:
	return _material_re.search(frame).get_string(1)

## A string's padEnd(n, fill) (fill one character).
static func _pad_end(s: String, n: int, fill: String) -> String:
	return s + fill.repeat(maxi(0, n - s.length()))

# --- tests/terrainArt.test.ts, "Color Ink ground composition" ---------------------------------------------------------

func test_uses_delivered_material_frames_on_the_reworked_park_and_every_campaign_map() -> void:
	check_eq(str(Levels.LEVEL_1["source"]["format"]), "ascii", "test requires the ASCII park")
	var maps: Array = _maps()
	var authored: int = 0
	for dir: String in BANKS:
		var bank: Dictionary = _manifest(dir)
		var fallbacks: Dictionary = bank["themeFallbacks"]
		for entry: Array in maps:
			var theme: String = entry[0]
			var level: GameMap = entry[1]
			check(fallbacks.get(theme) is String, theme)
			if not fallbacks.get(theme) is String:
				continue
			var zone: String = fallbacks[theme]
			var frames: Dictionary = bank["zones"][zone]["frames"]
			var missing: Array[String] = []
			for y: int in level.height:
				for x: int in level.width:
					var frame: String = TerrainArt.material_floor_frame(level, x, y, zone)
					if frame == "":
						continue
					if not frames.has(frame) and missing.size() < 5:
						missing.append(frame)
					authored += 1
			check(missing.is_empty(), "%s/%s: %s" % [dir, zone, str(missing)])
	check(authored > 1000, "authored %d" % authored)

func test_distinguishes_natural_shore_quay_wall_footing_and_woodland_boundaries() -> void:
	var scenery: GameMap = _map(["S.~..", ".^~_.", "..%#.", ".=..#"])
	var want: Array[String] = ["terrainEdge_quay_14"]
	check_eq(TerrainArt.terrain_edge_frames(scenery, 2, 1), want)
	want = ["terrainEdge_shore_10"]
	check_eq(TerrainArt.terrain_edge_frames(scenery, 2, 0), want)
	want = ["terrainEdge_masonry_1"]
	check_eq(TerrainArt.terrain_edge_frames(scenery, 2, 3), want)
	want = ["terrainEdge_verge_3"]
	check_eq(TerrainArt.terrain_edge_frames(scenery, 3, 3), want)
	want = []
	check_eq(TerrainArt.terrain_edge_frames(scenery, 2, 2), want)
	check_eq(TerrainArt.material_floor_frame(scenery, 2, 1, "ch03_venice"), "")
	check_eq(TerrainArt.material_floor_frame(scenery, 1, 3, "ch01_greenzone"), "")

func test_has_a_backdrop_60_native_border_masks_and_four_accent_frames_in_every_supplied_zone() -> void:
	var entries: Dictionary[String, TerrainArt.TerrainFrame] = TerrainArt.TERRAIN_ARTWORK_FRAMES
	check_eq(entries.size(), 65)
	var tw: int = int(SvProjection.TW)
	var th: int = int(SvProjection.TH)
	for name: String in entries:
		var f: TerrainArt.TerrainFrame = entries[name]
		var want: Array = [128, 128, 0, 0] if name == TerrainArt.TERRAIN_BACKDROP else [tw, th, floori(tw / 2.0), 0]
		check_eq([f.w, f.h, f.anchor_x, f.anchor_y], want, name)
	for bank: String in BANKS:
		var zones: Dictionary = _manifest(bank)["zones"]
		for zone: String in zones:
			var terrain: String = zones[zone]["terrain"]
			check_eq(terrain, "%s-terrain.png" % zone, zone)
			var size: Vector2i = PngPixels.png_size("%s/%s" % [bank, terrain])
			for name: String in entries:
				var f: TerrainArt.TerrainFrame = entries[name]
				check(f.x + f.w <= size.x, "%s/%s: x" % [zone, name])
				check(f.y + f.h <= size.y, "%s/%s: y" % [zone, name])

func test_places_every_regional_accent_variant_on_its_own_surface_and_avoids_props() -> void:
	var rows: Array[String] = []
	for y: int in 30:
		rows.append(_pad_end("TS" if y == 0 else "T", 15, ".") + "*".repeat(15))
	var fields: GameMap = _map(rows)
	var accents: Dictionary[String, bool] = {}
	for y: int in fields.height:
		for x: int in fields.width:
			var accent: String = TerrainArt.terrain_surface_frame(fields, x, y, "ch01_greenzone")
			if x == 0 or x >= 15:
				check_eq(accent, "", "(%d, %d)" % [x, y])
			if accent != "":
				accents[accent] = true
	var got: PackedStringArray = PackedStringArray(accents.keys())
	got.sort()
	check_eq(got, PackedStringArray(["terrainAccent_0", "terrainAccent_1", "terrainAccent_2", "terrainAccent_3"]))

func test_draws_a_pitch_the_lidos_battalion_pitches_as_sand_the_sands_details_not_the_pavings() -> void:
	# ch06_island's details lie on sand: a pitch tile keeps them, cobbles there do not.
	var rows: Array[String] = []
	for y: int in 30:
		rows.append(_pad_end("S" if y == 0 else "-", 30, "-"))
	var beach: GameMap = _map(rows, "-")
	var sand: int = 0
	for y: int in beach.height:
		for x: int in beach.width:
			var plain: String = TerrainArt.terrain_surface_frame(beach, x, y, "ch06_island", Callable(), "floorArt_sand_0_0")
			check_eq(TerrainArt.terrain_surface_frame(beach, x, y, "ch06_island", Callable(), "floorArt_pitch_0_0"), plain,
				"%d,%d" % [x, y])
			if plain != "":
				sand += 1
				check_eq(TerrainArt.terrain_surface_frame(beach, x, y, "ch06_island", Callable(), "floorArt_cobble_0_0"), "")
	check(sand > 0, "sand %d" % sand)

func test_puts_no_accent_where_a_floor_design_paints_another_kind_of_surface() -> void:
	for dir: String in BANKS:
		var designs: Dictionary = _manifest(dir)["floorDesigns"]
		var kept: Dictionary[String, int] = {}
		var dropped: Dictionary[String, int] = {}
		for key: String in designs:
			var design: Dictionary = designs[key]
			var map_key: String = key.split(":")[1]
			if not StoryMaps.STORY_MAPS.has(map_key):
				continue
			var source: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[map_key]
			var level: GameMap = _map(source.rows, source.base)
			var env: String = design["environment"]
			var tiles: Dictionary = design["tiles"]
			for y: int in level.height:
				for x: int in level.width:
					var frame: String = str(tiles.get(str(level.index(x, y)), ""))
					if frame == "" or TerrainArt.terrain_surface_frame(level, x, y, env) == "":
						continue
					var k: String = "%s:%s" % [env, _material(frame)]
					if TerrainArt.terrain_surface_frame(level, x, y, env, Callable(), frame) != "":
						kept[k] = kept.get(k, 0) + 1
					else:
						dropped[k] = dropped.get(k, 0) + 1
		# The study's rug (markers 1 and 6 are boards under it) and the palace's carpet keep no scratches or inlay.
		check_eq(dropped.get("ch01_study:rug"), 2, dir)
		check_eq(dropped.get("ch08_study:rug"), 2, dir)
		check_eq(dropped.get("ch07_palace:rug"), 2, dir)
		# Flowers stay on the meadow, scratches on the boards, cracks on the paving (the quay is paving too).
		for k: String in ["ch01_greenzone:meadow", "ch01_study:planks", "ch03_venice:quay", "ch06_winter:snow",
				"ch07_constantinople:cobble"]:
			check(kept.get(k, 0) > 0, "%s %s" % [dir, k])
		for k: String in dropped:
			check(not kept.has(k), "%s %s" % [dir, k])
		for k: String in ["ch01_greenzone:cobble", "ch06_winter:mud", "ch07_constantinople:sand"]:
			check(dropped.get(k, 0) > 0, "%s %s" % [dir, k])

# --- Fixture: the terrain frame choices for every map tile -------------------------------------------------------------

## _lib.ts fnv1a over bytes.
static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## story/engine/stage.ts apronFill (module-private there, ported with stage.ts later): a solid ground of the legend,
## forest otherwise.
static func _apron_fill(symbol: String) -> int:
	var e: Tiles.LegendEntry = Tiles.LEGEND.get(symbol)
	var g: int = e.ground if e != null else Tiles.BASE
	return g if g != Tiles.BASE and not Tiles.is_ground_walkable(g) and g != Tiles.Ground.VOID else Tiles.Ground.FOREST

## A stream's bytes (terrain.dump.ts `encode`) and how many tiles gave something.
class Stream extends RefCounted:
	var codes: Dictionary
	var bytes: PackedByteArray = PackedByteArray()
	var count: int = 0

	func _init(p_codes: Dictionary) -> void:
		codes = p_codes

	func _u16(c: int) -> void:
		bytes.append(c & 255)
		bytes.append(c >> 8)

	## One name, "" for none.
	func one(name: String) -> void:
		_u16(0 if name == "" else int(codes.get(name, 65535)))
		if name != "":
			count += 1

	## A list of names.
	func many(names: Array[String]) -> void:
		bytes.append(names.size())
		for n: String in names:
			_u16(int(codes.get(n, 65535)))
		if not names.is_empty():
			count += 1

## The dump's maps: [key, theme, design (the floor designs' map key), map, fill].
static func _fixture_maps() -> Array:
	var out: Array = []
	for key: String in StoryMaps.STORY_MAPS:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var symbol: String = def.apron if def.apron != "" else StoryMaps.APRON_BY_THEME[def.theme]
		out.append([key, def.theme, key, _map(def.rows, def.base), _apron_fill(symbol)])
	var park: Dictionary = Levels.LEVEL_1["source"]
	out.append(["greenzone", "greenzone", "arcade", _map(park["rows"]), Tiles.Ground.FOREST])
	return out

func test_terrain_frame_choices_for_every_map_tile_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("terrain/frames")
	var codes: Dictionary = {}
	var names: Array = fx["names"]
	for k: int in names.size():
		codes[names[k]] = k + 1
	var runs: Array = fx["maps"]
	var maps: Array = _fixture_maps()
	check_eq(runs.size(), BANKS.size() * maps.size(), "every bank and map")
	var r: int = 0
	var differing: Array[String] = []
	for dir: String in BANKS:
		var bank: Dictionary = _manifest(dir)
		var designs: Dictionary = bank["floorDesigns"]
		for entry: Array in maps:
			var key: String = entry[0]
			var map: GameMap = entry[3]
			var fill: int = entry[4]
			var zone: String = bank["themeFallbacks"][entry[1]]
			var want: Dictionary = runs[r]
			r += 1
			check_eq([str(want["bank"]), str(want["key"]), str(want["zone"])], [dir, key, zone], "the run's bank, map, zone")
			var streams: Dictionary[String, Stream] = {}
			var floor_s: Stream = Stream.new(codes)
			var edges_s: Stream = Stream.new(codes)
			var surface_s: Stream = Stream.new(codes)
			for y: int in map.height:
				for x: int in map.width:
					floor_s.one(TerrainArt.material_floor_frame(map, x, y, zone))
					edges_s.many(TerrainArt.terrain_edge_frames(map, x, y))
					surface_s.one(TerrainArt.terrain_surface_frame(map, x, y, zone))
			streams["floor"] = floor_s
			streams["edges"] = edges_s
			streams["surface"] = surface_s
			for dkey: String in designs:
				if dkey.split(":")[1] != entry[2]:
					continue
				var d: Dictionary = designs[dkey]
				var env: String = d["environment"]
				var tiles: Dictionary = d["tiles"]
				var with_frame: Stream = Stream.new(codes)
				var bare: Stream = Stream.new(codes)
				for y: int in map.height:
					for x: int in map.width:
						with_frame.one(TerrainArt.terrain_surface_frame(map, x, y, env, Callable(),
							str(tiles.get(str(map.index(x, y)), ""))))
						bare.one(TerrainArt.terrain_surface_frame(map, x, y, env))
				streams["design " + dkey] = with_frame
				streams["design %s bare" % dkey] = bare
			var around: Callable = func(i: int, j: int) -> int:
				return map.ground_at(i, j) if map.in_bounds(i, j) else Apron.apron_ground(map, i, j, fill)
			var ring: Stream = Stream.new(codes)
			for j: int in range(-2, map.height + 2):
				for i: int in range(-2, map.width + 2):
					if map.in_bounds(i, j):
						continue
					ring.one(TerrainArt.material_floor_frame(map, i, j, zone, around))
					ring.many(TerrainArt.terrain_edge_frames(map, i, j, around))
					ring.one(TerrainArt.terrain_surface_frame(map, i, j, zone, around))
			streams["ring"] = ring
			var want_streams: Dictionary = want["streams"]
			check_eq(PackedStringArray(streams.keys()), PackedStringArray(want_streams.keys()), "%s %s: the streams" % [dir, key])
			for sname: String in streams:
				if not want_streams.has(sname):
					continue
				var s: Stream = streams[sname]
				var w: Array = want_streams[sname]
				if fnv1a(s.bytes) != int(w[0]) or s.count != int(w[1]):
					differing.append("%s %s %s (%d tiles, want %d)" % [dir, key, sname, s.count, int(w[1])])
	check(differing.is_empty(), "streams that differ: %s" % str(differing))
	# The plain sample: the first tiles that gave something, in the first bank.
	var sample: Dictionary = fx["sample"]
	var by_key: Dictionary = {}
	for entry: Array in maps:
		by_key[entry[0]] = entry
	var zones: Dictionary = _manifest(BANKS[0])["themeFallbacks"]
	for kind: String in sample:
		for row: Array in sample[kind]:
			var e: Array = by_key[row[0]]
			var map: GameMap = e[3]
			var x: int = int(row[1])
			var y: int = int(row[2])
			var zone: String = zones[e[1]]
			var label: String = "%s %s (%d, %d)" % [kind, row[0], x, y]
			match kind:
				"floor":
					check_eq(TerrainArt.material_floor_frame(map, x, y, zone), str(row[3]), label)
				"edges":
					check_eq(PackedStringArray(TerrainArt.terrain_edge_frames(map, x, y)), PackedStringArray(row[3]), label)
				"surface":
					check_eq(TerrainArt.terrain_surface_frame(map, x, y, zone), str(row[3]), label)
				_:
					# "design" and "design bare": the sample does not name the floor design (a map may have more than
					# one), so these rows are not recomputed; the streams' hashes above cover every design tile.
					pass
