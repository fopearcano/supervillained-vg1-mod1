## Port of tests/environmentAssets.test.ts: the two delivered environment banks (OPTIONS > ART), as the port reads
## them: their copies under res://art/ (scripts/godot/sync_art.py), the manifests read with JsJson (JSON.parse), the
## pictures decoded from their files (PngPixels). The TS's describe.each over the banks is a loop over BANKS in each
## method. The STORY_MAPS case ('matches story floor dimensions') reads the maps the dump exported (godot/data/maps/:
## their final rows, parsed with Level.parse_ascii_map as stage.ts parses them) until phase 04 ports the loader. The
## vibrant palette report is docs/art-direction/vibrant-palette-report.json in the repository (read by its absolute
## path: the tests run in the checkout).
extends TestCase

## The two banks OPTIONS > ART chooses between (environment.gd, BANK_DIRS), as public-relative folders.
const BANKS: Array[String] = ["environment-ink", "environment-ink-vibrant"]

func _manifest(bank: String) -> Dictionary:
	return JsJson.parse(FileAccess.get_file_as_string("res://art/%s/manifest.json" % bank))

func _sorted(a: Array) -> Array:
	return StableSort.sort(a.duplicate(), func(x: String, y: String) -> int: return -1 if x < y else (1 if x > y else 0))

## A frame's [w, h, anchorX, anchorY] as numbers.
func _shape(f: Dictionary) -> Array[float]:
	return [float(f["w"]), float(f["h"]), float(f["anchorX"]), float(f["anchorY"])]

func _rgb(hex: String) -> Array[float]:
	var out: Array[float] = []
	for i: int in [1, 3, 5]:
		out.append(float(hex.substr(i, 2).hex_to_int()))
	return out

func _color_distance(a: String, b: String) -> float:
	var aa: Array[float] = _rgb(a)
	var bb: Array[float] = _rgb(b)
	return JsMath.hypot3(aa[0] - bb[0], aa[1] - bb[1], aa[2] - bb[2])

# --- delivered Color Ink runtime assets (each bank) ---------------------------------------------------------------------

func test_ships_every_local_chapter_bank_with_the_same_native_frame_contract() -> void:
	for bank: String in BANKS:
		var manifest: Dictionary = _manifest(bank)
		check_eq(float(manifest["version"]), 1.0, bank)
		var zones: Dictionary = manifest["zones"]
		check_eq(zones.size(), 15, bank)
		var baseline: Dictionary = zones["ch01_greenzone"]["frames"]
		var native_names: Array = _sorted((baseline.keys() as Array).filter(func(n: String) -> bool: return not n.begins_with("floorArt_")))
		check_eq(native_names.size(), 104, bank)
		var png: RegEx = RegEx.create_from_string("^[a-zA-Z0-9_.-]+\\.png\\z")
		for id: String in zones:
			var zone: Dictionary = zones[id]
			check(png.search(str(zone["image"])) != null, "%s %s" % [bank, id])
			check(FileAccess.get_file_as_bytes("res://art/%s/%s" % [bank, zone["image"]]).size() > 0, "%s %s: its picture" % [bank, id])
			var frames: Dictionary = zone["frames"]
			var names: Array = _sorted((frames.keys() as Array).filter(func(n: String) -> bool: return not n.begins_with("floorArt_")))
			check_eq(names, native_names, "%s %s" % [bank, id])
			for name: String in native_names:
				if frames.has(name):
					check_eq(_shape(frames[name]), _shape(baseline[name]), "%s %s/%s" % [bank, id, name])
			for name: String in frames:
				if name.begins_with("floorArt_"):
					check_eq(_shape(frames[name]), [32.0, 16.0, 16.0, 0.0], "%s %s/%s" % [bank, id, name])

func test_covers_every_current_story_theme_and_matches_story_floor_dimensions() -> void:
	var themes: Dictionary = JsData.load("res://data/themes.json")["THEMES"]
	for bank: String in BANKS:
		var manifest: Dictionary = _manifest(bank)
		for theme: String in themes:
			var zone: Variant = manifest["themeFallbacks"].get(theme)
			check(zone is String, "%s %s" % [bank, theme])
			check(manifest["zones"].has(zone), "%s %s" % [bank, theme])
		var designs: Dictionary = manifest["floorDesigns"]
		for key: String in designs:
			if key == "1:arcade":
				continue # Intentionally not selected by the redesigned Green Zone.
			var map_key: String = key.substr(key.find(":") + 1)
			var path: String = "res://data/maps/%s.json" % map_key
			check(FileAccess.file_exists(path), "%s %s: a story map" % [bank, key])
			if not FileAccess.file_exists(path):
				continue
			var def: Dictionary = JsData.load(path)
			# A STORY_MAPS stage (the TS looks the key up there): not the Green Zone's map, which the data export
			# writes beside them (maps/greenzone.json, from level1.ts).
			check(str(def.get("source")).begins_with("src/content/maps/"), "%s %s: a story map, not %s" % [bank, key, def.get("source")])
			var level: Level.LevelData = Level.parse_ascii_map(def["rows"], def["base"], false)
			check_eq([float(designs[key]["width"]), float(designs[key]["height"])], [float(level.width), float(level.height)], "%s %s" % [bank, key])
			check(manifest["zones"].has(designs[key]["environment"]), "%s %s" % [bank, key])

# --- the vibrant bank (OPTIONS > ART: NEW (TEST)) is the current one recoloured -----------------------------------------

func test_changes_nothing_but_colours_zones_atlas_sizes_frame_rectangles_floors_and_themes() -> void:
	var c: Dictionary = _manifest(BANKS[0])
	var v: Dictionary = _manifest(BANKS[1])
	check_eq(_sorted(v["zones"].keys()), _sorted(c["zones"].keys()))
	for id: String in c["zones"]:
		var zone: Dictionary = c["zones"][id]
		var other: Dictionary = v["zones"][id]
		check_eq(other["image"], zone["image"], id)
		check_eq(other["frames"], zone["frames"], id)
		check_eq(PngPixels.png_size("%s/%s" % [BANKS[1], other["image"]]), PngPixels.png_size("%s/%s" % [BANKS[0], zone["image"]]), id)
	# Floor compositions are visual only, and the same in both banks: no map, marker or script changes.
	check_eq(v["floorDesigns"], c["floorDesigns"])
	check_eq(v.get("chapterThemes"), c.get("chapterThemes"))
	check_eq(v["themeFallbacks"], c["themeFallbacks"])

func test_declares_and_verifies_the_vibrant_multi_material_art_direction() -> void:
	var manifest: Dictionary = _manifest(BANKS[1])
	var current: Dictionary = _manifest(BANKS[0])
	var report_path: String = ProjectSettings.globalize_path("res://").path_join("../docs/art-direction/vibrant-palette-report.json")
	check(FileAccess.file_exists(report_path), report_path)
	var report: Dictionary = JsJson.parse(FileAccess.get_file_as_string(report_path))
	check_eq(float(manifest["artDirection"]["version"]), 2.0)
	check(not current.has("artDirection"), "the current bank declares none")
	check_eq(_sorted(report["zones"].keys()), _sorted(manifest["zones"].keys()))
	check_eq(report["geometryInvariant"], true)
	check_eq(report["alphaInvariant"], true)
	var sha: RegEx = RegEx.create_from_string("^[0-9a-f]{64}\\z")
	for id: String in manifest["zones"]:
		var zone: Dictionary = manifest["zones"][id]
		check_eq(float(zone["artDirection"]["version"]), 2.0, id)
		check_eq(zone["artDirection"]["strategy"], "dominant-plus-semantic-material-ramps", id)
		var grass: Array = zone["palette"]["grass"]
		var water: Array = zone["palette"]["water"]
		var path: Array = zone["palette"]["path"]
		check(_color_distance(grass[0], water[0]) > 35, "%s: grass/water" % id)
		check(_color_distance(grass[0], path[0]) > 35, "%s: grass/path" % id)
		var zone_report: Dictionary = report["zones"][id]
		# A zone with delivered art is one drawing in both banks where it was delivered: only the rest
		# of its atlas is held to the recolour (every other zone as before, the whole atlas).
		var delivered: Array = _sorted(zone.get("delivered", []))
		check_eq(zone_report.get("delivered") == true, delivered.size() > 0, "%s: the report marks a delivered zone" % id)
		if delivered.size() > 0:
			check_eq(zone_report["deliveredFrames"], delivered, id)
			var rest: float = zone_report["undeliveredOpaquePixels"]
			check(float(zone_report["undeliveredChangedPixels"]) >= (rest * 0.45 if rest > 0 else 0.0), id)
		else:
			check(float(zone_report["changedOpaquePixels"]) > float(zone_report["opaquePixels"]) * 0.45, id)
		check(sha.search(str(zone_report["alphaSha256"])) != null, id)

func test_keeps_delivered_art_identical_in_both_banks_frames_terrain_cells_buildings() -> void:
	var current: Dictionary = _manifest(BANKS[0])
	var vibrant: Dictionary = _manifest(BANKS[1])
	for id: String in current["zones"]:
		var zone: Dictionary = current["zones"][id]
		var other: Dictionary = vibrant["zones"][id]
		check_eq(other.get("delivered", []), zone.get("delivered", []), id)
		check_eq(other.get("buildings"), zone.get("buildings"), id)
		if zone.has("buildings"):
			var a: PackedByteArray = FileAccess.get_file_as_bytes("res://art/%s/%s" % [BANKS[0], zone["buildings"]["image"]])
			check(FileAccess.get_file_as_bytes("res://art/%s/%s" % [BANKS[1], zone["buildings"]["image"]]) == a, "%s: buildings" % id)
		var names: Array = zone.get("delivered", [])
		var unique: Dictionary[String, bool] = {}
		for n: String in names:
			unique[n] = true
		check_eq(unique.size(), names.size(), id)
		if names.is_empty():
			continue
		var atlas: Array[Image] = [PngPixels.decode("%s/%s" % [BANKS[0], zone["image"]]), PngPixels.decode("%s/%s" % [BANKS[1], zone["image"]])]
		var terrain: Array[Image] = []
		if zone.has("terrain"):
			terrain = [PngPixels.decode("%s/%s" % [BANKS[0], zone["terrain"]]), PngPixels.decode("%s/%s" % [BANKS[1], other["terrain"]])]
		for name: String in names:
			var frame: Variant = (zone["frames"] as Dictionary).get(name)
			var cell: TerrainArt.TerrainFrame = TerrainArt.TERRAIN_ARTWORK_FRAMES.get(name)
			check(frame != null or cell != null, "%s: delivered '%s' is a frame or a terrain cell" % [id, name])
			if frame != null:
				var r: Rect2i = Rect2i(int(frame["x"]), int(frame["y"]), int(frame["w"]), int(frame["h"]))
				check(atlas[1].get_region(r).get_data() == atlas[0].get_region(r).get_data(), "%s: %s" % [id, name])
			elif cell != null and not terrain.is_empty():
				var r: Rect2i = Rect2i(cell.x, cell.y, cell.w, cell.h)
				check(terrain[1].get_region(r).get_data() == terrain[0].get_region(r).get_data(), "%s: %s" % [id, name])
