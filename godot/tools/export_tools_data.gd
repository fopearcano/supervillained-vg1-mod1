extends SceneTree
## npm run godot:tools-data            the tables the tools read, written by the game: godot/data/tools.json, and the
##                                     Green Zone edition's cut bank manifests, godot/data/edition/<bank>.json
## npm run godot:tools-data -- --check the same made in memory and compared with what is committed (exit 1 if stale)
##   godot --headless --path godot -s res://tools/export_tools_data.gd [-- --check]   (after an import: the class cache)
##
## New, no TS twin (docs/godot-port/phases/16-tools.md, step A). From phase 16 no tool imports the TypeScript game: the
## tools read the game's tables from Godot data (scripts/shared/tables.ts, scripts/shared/godot_data.py), and the
## tables no data file held are written here by the Godot game itself, one source:
## - `Ground`: the grounds by their TS names (Tiles.Ground: VOID is Void, TALL_GRASS TallGrass), their numbers;
## - `LEGEND`: the ASCII legend (Tiles.LEGEND), each entry `{ground, prop?, marker?}` as the TS writes it (`ground` a
##   number or "base", an absent prop or marker left out);
## - `PROP_INFO`, `PROP_SPRITE`: the props' rules and sprites (Tiles), the TS's keys;
## - `WALKABLE_GROUNDS`: the grounds `Tiles.is_ground_walkable` takes, ascending;
## - `TILE_VARIANTS`, `BAND_STRIP_KEYS`: Manifest's;
## - `EXIT_LANDMARK_FRAME` (`{w, h, anchorX, anchorY}`), `EXIT_LANDMARK_FRAME_NAMES`: EnvironmentLandmarks';
## - `TERRAIN_ARTWORK_FRAMES`: TerrainArt's (the TS's `terrainArtworkFrames`: every edge, accent and the backdrop).
## And the edition's cut manifests, which follow the banks' manifests an art delivery changes (the export wrote them
## until phase 15): for each bank of GreenZoneEdition.EDITION_BANKS, its public/<bank>/manifest.json (the repository's,
## which both games read until the art moves in phase 18) cut by GreenZoneEdition.edition_bank, as
## `{"manifest": <the cut manifest's JSON text, JSON.stringify's>, "files": [...]}`.
##
## The files are data files as the export wrote them (scripts/shared/godotData.ts has the format): one top-level key to
## a line, a table longer than 100 characters one entry to a line, a safe integer as a number and every other double as
## "d:<16 hex digits>", text through JsJson (JSON.stringify's). A file's `source` line is kept as it is (a new file
## gets this tool's path). `--check` lists the stale files and exits 1; without it the stale ones are rewritten.

const TOOLS: String = "res://data/tools.json"
const EDITION_DIR: String = "res://data/edition/"
const SPLIT: int = 100
const TWO53: float = 9007199254740991


func _init() -> void:
	quit(2)
	var check: bool = OS.get_cmdline_user_args().has("--check")
	var files: Dictionary[String, String] = {}
	files[TOOLS] = _text(TOOLS, "godot/tools/export_tools_data.gd", _tools())
	var public: String = ProjectSettings.globalize_path("res://").path_join("../public").simplify_path()
	for bank: String in GreenZoneEdition.EDITION_BANKS:
		var path: String = public.path_join(bank).path_join("manifest.json")
		if not FileAccess.file_exists(path):
			push_error("export_tools_data: no %s" % path)
			return
		var manifest: Variant = JsJson.parse(FileAccess.get_file_as_string(path))
		if not manifest is Dictionary:
			push_error("export_tools_data: %s is not a JSON object" % path)
			return
		var cut: GreenZoneEdition.EditionBank = GreenZoneEdition.edition_bank(manifest)
		if cut == null:
			return
		var value: Dictionary = {"manifest": JsJson.stringify(cut.manifest), "files": Array(cut.files)}
		var out: String = EDITION_DIR + bank.replace("-", "_") + ".json"
		files[out] = _text(out, "src/greenZoneEdition.ts, public/%s/manifest.json" % bank, value)
	var stale: Array[String] = []
	for path: String in files:
		var old: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
		if old == files[path]:
			continue
		stale.append(path)
		if check:
			continue
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			push_error("export_tools_data: cannot write %s" % path)
			return
		f.store_string(files[path])
		f.close()
	for path: String in stale:
		print(("stale    " if check else "written  ") + ProjectSettings.globalize_path(path))
	if stale.is_empty():
		print("tools data: up to date (%d files)" % files.size())
	elif check:
		print("tools data: %d stale: run npm run godot:tools-data" % stale.size())
	quit(1 if check and not stale.is_empty() else 0)


## The tables, in the order the header lists them.
func _tools() -> Dictionary:
	var ground: Dictionary = {}
	for key: String in Tiles.Ground:
		ground[_pascal(key)] = Tiles.Ground[key]
	var legend: Dictionary = {}
	for symbol: String in Tiles.LEGEND:
		var e: Tiles.LegendEntry = Tiles.LEGEND[symbol]
		var entry: Dictionary = {"ground": "base" if e.ground == Tiles.BASE else e.ground}
		if e.prop != "":
			entry["prop"] = e.prop
		if e.marker != "":
			entry["marker"] = e.marker
		legend[symbol] = entry
	var info: Dictionary = {}
	for kind: String in Tiles.PROP_INFO:
		var p: Tiles.PropInfo = Tiles.PROP_INFO[kind]
		info[kind] = {"solid": p.solid, "radius": p.radius, "tall": p.tall, "vertical": p.vertical}
	var sprite: Dictionary = {}
	for kind: String in Tiles.PROP_SPRITE:
		var s: Tiles.PropSprite = Tiles.PROP_SPRITE[kind]
		sprite[kind] = {"key": s.key, "variants": s.variants}
	var walkable: Array = []
	for key: String in Tiles.Ground:
		var g: int = Tiles.Ground[key]
		if Tiles.is_ground_walkable(g):
			walkable.append(g)
	walkable.sort()
	var variants: Dictionary = {}
	for k: String in Manifest.TILE_VARIANTS:
		variants[k] = Manifest.TILE_VARIANTS[k]
	var lf: EnvironmentLandmarks.LandmarkFrame = EnvironmentLandmarks.EXIT_LANDMARK_FRAME
	var terrain: Dictionary = {}
	for name: String in TerrainArt.TERRAIN_ARTWORK_FRAMES:
		var t: TerrainArt.TerrainFrame = TerrainArt.TERRAIN_ARTWORK_FRAMES[name]
		terrain[name] = {"x": t.x, "y": t.y, "w": t.w, "h": t.h, "anchorX": t.anchor_x, "anchorY": t.anchor_y}
	return {
		"Ground": ground,
		"LEGEND": legend,
		"PROP_INFO": info,
		"PROP_SPRITE": sprite,
		"WALKABLE_GROUNDS": walkable,
		"TILE_VARIANTS": variants,
		"BAND_STRIP_KEYS": Array(Manifest.BAND_STRIP_KEYS),
		"EXIT_LANDMARK_FRAME": {"w": lf.w, "h": lf.h, "anchorX": lf.anchor_x, "anchorY": lf.anchor_y},
		"EXIT_LANDMARK_FRAME_NAMES": Array(EnvironmentLandmarks.EXIT_LANDMARK_FRAME_NAMES),
		"TERRAIN_ARTWORK_FRAMES": terrain,
	}


## TALL_GRASS -> TallGrass (the TS's names of the grounds).
static func _pascal(key: String) -> String:
	var out: String = ""
	for part: String in key.split("_"):
		out += part.substr(0, 1) + part.substr(1).to_lower()
	return out


## A data file's text: the source the committed file has (or `source`), then each key of `value`, encoded.
func _text(path: String, source: String, value: Dictionary) -> String:
	if FileAccess.file_exists(path):
		var old: Variant = JsJson.parse(FileAccess.get_file_as_string(path))
		if old is Dictionary and (old as Dictionary).get("source") is String:
			source = old["source"]
	var lines: Array[String] = ["{\"source\":" + JsJson.quote(source)]
	for k: String in value:
		var v: Variant = _enc(value[k])
		var flat: String = JsJson.stringify(v)
		var key: String = JsJson.quote(k)
		if flat.length() > SPLIT and v is Array and not (v as Array).is_empty():
			var items: Array[String] = []
			for x: Variant in v:
				items.append(JsJson.stringify(x))
			lines.append(key + ":[\n" + ",\n".join(items) + "\n]")
		elif flat.length() > SPLIT and v is Dictionary and not (v as Dictionary).is_empty():
			var items: Array[String] = []
			for kk: String in JsJson.ordered_keys((v as Dictionary).keys()):
				items.append(JsJson.quote(kk) + ":" + JsJson.stringify(v[kk]))
			lines.append(key + ":{\n" + ",\n".join(items) + "\n}")
		else:
			lines.append(key + ":" + flat)
	return ",\n".join(lines) + "\n}\n"


## A value as a data file holds it: a safe integer as a number, every other double as its bits (NaN canonical).
static func _enc(v: Variant) -> Variant:
	match typeof(v):
		TYPE_INT:
			return _enc(float(v))
		TYPE_FLOAT:
			var x: float = v
			if is_nan(x):
				return "d:7ff8000000000000"
			if is_finite(x) and x == floorf(x) and absf(x) <= TWO53 and not (x == 0.0 and JsNumber.bits(x) != "d:0000000000000000"):
				return x
			return JsNumber.bits(x)
		TYPE_ARRAY:
			var out: Array = []
			for x: Variant in v:
				out.append(_enc(x))
			return out
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k: Variant in v:
				out[k] = _enc(v[k])
			return out
	return v
