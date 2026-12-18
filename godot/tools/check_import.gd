extends SceneTree
## The Godot game's own loader on an art import (development only; `python3 -I scripts/art/import_brief.py --self-test`
## runs it on the copy it imports into, under build/godot.lock, and on a copy of that broken on purpose, which it must
## refuse with each defect's FAIL line):
##   godot --headless --path godot -s res://tools/check_import.gd -- <root> [--keys k1,k2,...]
##
## New in phase 16 (docs/godot-port/phases/16-tools.md, step D): the twin of the TS's scripts/art/check_import.mts, which
## served <root>/public to the TS game's loader, and which it replaces; it reports what that reported. <root> is a
## copy of the repository's art (a relative one is taken from the repository's root): EnvironmentArt.BANK_DIRS points
## at <root>/godot/art/environment-ink/ and environment-ink-vibrant/ (<root>/public/ until the switch-over, port phase
## 18; images there are not imported: the loader decodes
## the files, as it does for the tests' user:// banks, godot/CLAUDE.md "Assets and audio"), both banks are loaded as
## the game loads them (EnvironmentArt.preload_environment_art) and it checks that what the importer wrote is what the
## game takes, for the zone of docs/art-brief/level3/catalogue.json (the repository's):
## - every building of the zone's buildings supplement at the frame Build accepts (build.gd, build_building_textures:
##   a kind of the zone in the catalogue, Buildings, its width (a + b) * 16, its anchor at (a * 16, its height)) and
##   as tall as its labelled block (Buildings.block_frame) and as the brief asks (the catalogue's `size`);
## - the landmarks, and the delivered floor, native and terrain frames served (the zone's native frames as the level's
##   textures take them, EnvironmentArt.with_environment_art over frames of the brief's size and anchor; the delivered
##   floors beside them; the terrain supplement);
## - no warning about the zone, its buildings or the landmarks;
## - the same pixels in both banks (every building, landmark and delivered frame);
## - every strip <root>/godot/data/brief_art.json lists (BRIEF_STRIPS) in <root>/godot/art at its sprite's size
##   (Manifest.SPRITES: w * variants x h, an 8-bit RGBA or RGB PNG not interlaced, what the importer writes);
## - with `--keys` (the keys the import must have brought): each one of the buildings, landmarks, terrain, zone or
##   floor served by the loader in both banks, each world prop listed in brief_art.json.
## Prints an "ok   ..." or "FAIL ..." line a check and then "check_import: all passed" or "check_import: N FAILED", and
## exits 0 or 1; any error logged while it runs (a script error included) is a failure too, and a run that does not
## reach its end exits 2.

const BANKS: Dictionary[String, String] = {"current": "environment-ink", "new": "environment-ink-vibrant"}
## Where a root holds the art (the banks and the sprites): the Godot project's art folder.
const ART: String = "godot/art"
const CATALOGUE: String = "docs/art-brief/level3/catalogue.json"
const BRIEF_ART: String = "godot/data/brief_art.json"
const SERVED: Array[String] = ["buildings", "landmarks", "terrain", "zone", "floor"]


## The errors logged while it runs (warnings are the loader's to report: EnvironmentArt.warnings).
class ErrorLog extends Logger:
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			errors.append("%s:%d %s() %s %s" % [file, line, function, rationale, code])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _failures: Array[String] = []
## A loaded image's pixels, by the texture they were loaded into (each atlas read back once).
var _images: Dictionary = {}


func _init() -> void:
	# Pessimistic exit first: a script error that aborts _init leaves the tree quitting with 2, not idling.
	quit(2)
	var logged: ErrorLog = ErrorLog.new()
	OS.add_logger(logged)
	_run()
	_check(logged.errors.is_empty(), "no error logged while the loader ran%s" % (
		(": " + " | ".join(logged.errors.slice(0, 5))) if not logged.errors.is_empty() else ""))
	OS.remove_logger(logged)
	print(("check_import: %d FAILED" % _failures.size()) if not _failures.is_empty() else "check_import: all passed")
	quit(1 if not _failures.is_empty() else 0)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures.append(what)


func _run() -> void:
	var repo: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var root: String = ""
	var keys: Array[String] = []
	var k: int = 0
	while k < args.size():
		if args[k] == "--keys":
			if k + 1 < args.size():
				for key: String in args[k + 1].split(",", false):
					keys.append(key)
			k += 2
			continue
		if root == "":
			root = args[k]
		k += 1
	if root == "":
		root = "."
	if not root.is_absolute_path():
		root = repo.path_join(root)
	root = root.simplify_path()

	var catalogue: Variant = _json(repo.path_join(CATALOGUE))
	if not catalogue is Dictionary:
		_check(false, "%s is read" % CATALOGUE)
		return
	var zone_id: String = String(catalogue["zone"])
	var items: Dictionary[String, Dictionary] = {}
	for e: Dictionary in catalogue["items"]:
		items[String(e["key"])] = e
	var manifests: Array[Dictionary] = []
	for bank: String in BANKS:
		var path: String = root.path_join(ART).path_join(BANKS[bank]).path_join("manifest.json")
		var manifest: Variant = _json(path)
		if not manifest is Dictionary:
			_check(false, "%s is read" % path)
			return
		manifests.append(manifest)
	var zone: Dictionary = (manifests[0]["zones"] as Dictionary).get(zone_id, {})
	var delivered: Array[String] = []
	for name: Variant in zone.get("delivered", []):
		delivered.append(String(name))

	EnvironmentArt.reset_for_tests()
	var dirs: Dictionary[String, String] = {}
	for bank: String in BANKS:
		dirs[bank] = root.path_join(ART).path_join(BANKS[bank]) + "/"
	EnvironmentArt.BANK_DIRS = dirs
	var palette: Dictionary = {"environment": zone_id}
	var seen: Array[Dictionary] = []
	for bank: String in BANKS:
		EnvironmentArt.preload_environment_art(bank)
		var got: Dictionary[String, PackedByteArray] = {}
		var buildings: Dictionary[String, EnvironmentArt.DeliveredFrame] = EnvironmentArt.environment_buildings(palette)
		for kind: String in buildings:
			# build.gd (build_building_textures) asks a kind's own zone's supplement and takes a drawing whose width and
			# anchor fit the kind's footprint in Buildings (systems/world/buildings.gd); the brief asks the block's frame.
			var f: EnvironmentArt.DeliveredFrame = buildings[kind]
			var e: Variant = items.get(kind)
			var def: Buildings.BuildingDef = Buildings.BUILDINGS.get(kind)
			var accepted: bool = def != null and def.zone == zone_id and float(f.w) == (def.a + def.b) * 16 \
				and float(f.anchor_x) == def.a * 16 and f.anchor_y == f.h
			_check(e != null and accepted and float(f.h) == Buildings.block_frame(def).h and float(f.h) == float(e["size"][1]),
				"%s: building '%s' at the frame build.gd accepts (%d x %d, anchor %d, %d)" % [bank, kind, f.w, f.h, f.anchor_x, f.anchor_y])
			got["building:" + kind] = _pixels(f.image)
		var landmarks: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = EnvironmentArt.environment_landmarks()
		for name: String in landmarks:
			got["landmark:" + name] = _pixels(landmarks[name].image)
		# The zone's native frames and floors as the level's textures take them (with_environment_art), over stand-ins of
		# the brief's size and anchor (a stand-in handed back is a frame the bank does not serve).
		var natives: Array[Textures.AtlasEntry] = []
		var stubs: Dictionary = {}
		for key: String in delivered:
			var e: Variant = items.get(key)
			if e == null or e["target"] != "zone":
				continue
			var stub: Textures.Region = Textures.Region.new(null, 0, 0, int(e["size"][0]), int(e["size"][1]))
			stubs[stub] = true
			natives.append(Textures.AtlasEntry.new(key, stub, float(e["anchor"][0]), float(e["anchor"][1])))
		for entry: Textures.AtlasEntry in EnvironmentArt.with_environment_art(palette, natives):
			if stubs.has(entry.image):
				continue
			got["frame:" + entry.name] = _pixels(entry.image)
		for t: Textures.AtlasEntry in EnvironmentArt.environment_terrain(palette):
			got["terrain:" + t.name] = _pixels(t.image)
		for key: String in keys:
			var e: Variant = items.get(key)
			if e == null or not SERVED.has(String(e["target"])):
				continue
			var target: String = e["target"]
			var where: String = ("building:" if target == "buildings" else "landmark:" if target == "landmarks" \
				else "terrain:" if target == "terrain" else "frame:") + key
			_check(got.has(where), "%s: the loader serves '%s' (%s)" % [bank, key, target])
		for key: String in delivered:
			_check(got.has("frame:" + key) or got.has("terrain:" + key), "%s: the delivered '%s' is served" % [bank, key])
		var mine: Array[String] = []
		for w: String in EnvironmentArt.warnings:
			if w.contains(zone_id) or w.contains("landmarks") or w.contains("building"):
				mine.append(w)
		_check(mine.is_empty(), "%s: no warning about the zone, its buildings or the landmarks%s" % [bank,
			(": " + " | ".join(mine)) if not mine.is_empty() else ""])
		seen.append(got)
	var differ: Array[String] = []
	for key: String in seen[0]:
		var name: String = key.get_slice(":", 1)
		if not (key.begins_with("building:") or key.begins_with("landmark:") or delivered.has(name)):
			continue
		if seen[0][key] != seen[1].get(key, PackedByteArray()):
			differ.append(key)
	_check(differ.is_empty(), "the delivered art is the same in both banks%s" % (
		(": %s differ" % ", ".join(differ)) if not differ.is_empty() else ""))

	# The strips brief_art.json lists: in godot/art/, at their sprite's size.
	var brief_path: String = root.path_join(BRIEF_ART)
	var strips: Dictionary = {}
	if not FileAccess.file_exists(brief_path):
		_check(false, "%s is there" % brief_path)
	else:
		var data: Variant = JsData.load(brief_path)
		var listed: Variant = (data as Dictionary).get("BRIEF_STRIPS") if data is Dictionary else null
		if listed is Dictionary:
			strips = listed
		else:
			_check(false, "%s has BRIEF_STRIPS" % brief_path)
	for key: Variant in strips:
		var file: String = String(strips[key])
		var def: Manifest.SpriteDef = Manifest.SPRITES.get(String(key))
		var size: Vector2i = _png_size(root.path_join(ART).path_join(file))
		var ok: bool = def != null and size.x == def.w * def.variants and size.y == def.h
		_check(ok, "strip '%s': %s is %s (%s)" % [key, file, ("%d x %d" % [size.x, size.y]) if size.x >= 0 else "not an 8-bit RGBA or RGB PNG",
			("%d x %d x %d" % [def.variants, def.w, def.h]) if def != null else "no such sprite"])
	for key: String in keys:
		var e: Variant = items.get(key)
		if e != null and e["target"] == "world-props":
			_check(strips.has(key), "brief_art.json lists '%s'" % key)


## A JSON file (JS's JSON.parse: JsJson), or null when it is missing or not JSON.
func _json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var v: Variant = JsJson.parse(FileAccess.get_file_as_string(path))
	return null if JsJson.failed(v) else v


## A frame's pixels as RGBA bytes (the TS's PixelBuffer data), from the image the bank loaded.
func _pixels(region: Textures.Region) -> PackedByteArray:
	var whole: Variant = _images.get(region.texture)
	if whole == null:
		var img: Image = region.texture.get_image()
		img.convert(Image.FORMAT_RGBA8)
		_images[region.texture] = img
		whole = img
	return (whole as Image).get_region(Rect2i(region.x, region.y, region.w, region.h)).get_data()


## A PNG's width and height from its header, or (-1, -1) when it is missing or not what the importer writes (8-bit
## RGBA or RGB, not interlaced: the TS's decoder threw on anything else).
func _png_size(path: String) -> Vector2i:
	if not FileAccess.file_exists(path):
		return Vector2i(-1, -1)
	var b: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if b.size() < 33 or b.slice(0, 8) != EnvironmentArt.PNG_SIGNATURE or b[24] != 8 or not (b[25] == 6 or b[25] == 2) or b[28] != 0:
		return Vector2i(-1, -1)
	return Vector2i(_u32be(b, 16), _u32be(b, 20))


static func _u32be(b: PackedByteArray, at: int) -> int:
	return (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3]
