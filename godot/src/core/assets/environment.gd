## Port of src/core/assets/environment.ts
## The environment art banks: each bank's manifest.json (its zones' atlases, their palettes, the chapter and theme
## lookups, the floor designs, the terrain, buildings and landmarks supplements), checked and loaded once; the
## delivered frames handed to the level texture build in place of the generated ones.
##
## Godot:
## - Loading is synchronous (`ResourceLoader`/`FileAccess`, docs/godot-port/phases/03-assets-audio.md, step D):
##   `preload_environment_art` loads the bank at once and switches to it. The TS decodes a bank asynchronously and
##   switches only once it is decoded, the last bank asked for winning ("Switched back and forth quickly"): here no
##   stage can be built while a bank is half loaded, so the switch is immediate (STATUS.md, "Deviations"). A bank's
##   pieces load in the manifest's order, one after the other (the landmarks first, then each zone's terrain, buildings
##   and atlas), where the TS starts them all and finishes them in the order the browser decodes them: only the order
##   of `loadedZones` and of the warnings can differ.
## - A delivered frame is not copied out of its PNG: its `image` is the place it is drawn from (`Textures.Region` of
##   the zone, terrain, buildings or landmarks image as loaded; the TS copies the pixels into a PixelBuffer). The bounds
##   check and its message are kept. An image is loaded as Godot imported it (res://), or, where none was imported (a
##   test's scratch folder under user://), decoded from the file. A frame's numbers are ints, a whole number past 2^53
##   held there (`FrameDef._whole`), so the checks on it come out as the TS's.
## - A TS `throw` caught here is an error text returned ("" for none); `String(error)` of the TS's Error is
##   "Error: <message>", so the warnings read as the TS's. A missing manifest reads as the TS's answer from a real server
##   ("Error: manifest HTTP 404"); one that is not JSON as "SyntaxError: <file> is not valid JSON" (the browser's text
##   differs); a missing or broken PNG as Chromium's `image.decode()` rejection ("EncodingError: The source image cannot
##   be decoded."). The exported `parseLandmarks` and `parseBuildings` log the TS's error (push_error) and give null.
## - JSON is read with `JsJson.parse` (JSON.parse: objects in JS's key order, index keys first); a manifest key absent
##   (JS undefined) is told from one holding null where the TS does (`_UNDEFINED`). JS's `in` and object lookups also
##   find Object.prototype's members (a zone named "constructor"); not ported (no bank uses such names).
## - `BANK_DIRS` holds res:// folders and is a static var a test may point at a scratch folder (user://...); the
##   module state (`banks`, `active`, `wanted`, `warned`, `warnings`) is reset by `reset_for_tests()`, test-only (the
##   TS tests get a fresh module from vi.resetModules()).
## - Warnings go through push_warning with the TS text ("[environment-ink] <message>"); the `console.info` of a loaded
##   bank is a print. `environmentDiagnostics()` is a Dictionary with the TS keys (`bank`, `loadedZones`, `warnings`),
##   what `Sv.art()` reports.
## - The TS interfaces are inner classes: `FloorDesign`, `FrameDef` (`anchorX`, `anchorY` as `anchor_x`, `anchor_y`),
##   `DeliveredFrame` (a FrameDef with its picture: it extends `EnvironmentLandmarks.DeliveredLandmark`, so a bank's
##   landmark frames are the DeliveredLandmarks `exit_landmark_art` takes), `BankState`, and the results of
##   `parseLandmarks` and `parseBuildings` (`ParsedLandmarks`, `ParsedBuildings`, the frames as [name, FrameDef] pairs).
##   A Palette is a Dictionary with the TS keys (godot/data/themes.json); a TS `string | undefined` result is "" for
##   undefined, a `FloorDesign | undefined` null.
## Renamed (GDScript names): `environmentArtBank`, `hasEnvironmentArt`, `environmentTerrain`, `environmentBuildings`,
## `environmentLandmarks`, `warnBuildingShape`, `wantedArtBank`, `chosenArtBank`, `environmentDiagnostics`,
## `floorDesignForMap`, `floorFrameForGround`, `paletteForChapter`, `parseLandmarks`, `parseBuildings`,
## `preloadEnvironmentArt`, `withEnvironmentArt` are `environment_art_bank`, `has_environment_art`,
## `environment_terrain`, `environment_buildings`, `environment_landmarks`, `warn_building_shape`, `wanted_art_bank`,
## `chosen_art_bank`, `environment_diagnostics`, `floor_design_for_map`, `floor_frame_for_ground`, `palette_for_chapter`,
## `parse_landmarks`, `parse_buildings`, `preload_environment_art`, `with_environment_art`; the module's `bankState`,
## `warnOnce`, `isRecord`, `readFloorDesigns`, `parseManifest`, `clonePalette`, `decodeFrames`, `decodeTerrain`,
## `frameDef`, `decodeLandmarks`, `decodeBuildings`, `loadBank` are `_bank_state`, `_warn_once`, `_is_record`,
## `_read_floor_designs`, `_parse_manifest`, `_clone_palette`, `_decode_frames`, `_decode_terrain`, `_frame_def`,
## `_decode_landmarks`, `_decode_buildings`, `_load_bank`; `NO_BUILDINGS`, `SWATCHES`, `HEX`, `FLOOR_FRAME`, `PNG_NAME`
## keep their names.
class_name EnvironmentArt
extends RefCounted

## Visual-only tile choices; ground types, props and collision stay in LevelData.
class FloorDesign extends RefCounted:
	var environment: String
	var width: int
	var height: int
	## Row-major tile index -> native 32x16 floorArt_ atlas entry.
	var tiles: Dictionary[String, String]

	func _init(p_environment: String, p_width: int, p_height: int, p_tiles: Dictionary[String, String]) -> void:
		environment = p_environment
		width = p_width
		height = p_height
		tiles = p_tiles


## A frame's rectangle and anchor in its atlas (the TS interface FrameDef).
class FrameDef extends RefCounted:
	var x: int
	var y: int
	var w: int
	var h: int
	var anchor_x: int
	var anchor_y: int

	func _init(p_x: int, p_y: int, p_w: int, p_h: int, p_anchor_x: int, p_anchor_y: int) -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y

	## A manifest's frame record, already checked (whole non-negative numbers).
	static func from_record(r: Dictionary) -> FrameDef:
		return FrameDef.new(_whole(r["x"]), _whole(r["y"]), _whole(r["w"]), _whole(r["h"]), _whole(r["anchorX"]),
			_whole(r["anchorY"]))

	## 2^53: past it a JS integer (Number.isInteger(1e20) is true) no longer fits an int (int() of 1e20 wraps to
	## -2^63, and a frame at x = 1e20 would then pass the bounds check the TS fails it on).
	const TWO53: float = 9007199254740992

	## A checked whole number as an int, held at 2^53: no image is that large, so every check the TS makes on such a
	## number (a frame's bounds, the landmark and building contracts, the anchors) comes out as it does in the TS.
	static func _whole(v: Variant) -> int:
		return int(minf(float(v), TWO53))


## A delivered frame: its rectangle and anchor, and its picture (the place in the loaded image it is drawn from).
class DeliveredFrame extends EnvironmentLandmarks.DeliveredLandmark:
	var x: int
	var y: int

	func _init(f: FrameDef, p_image: Textures.Region) -> void:
		super(f.w, f.h, f.anchor_x, f.anchor_y, p_image)
		x = f.x
		y = f.y


## What parseLandmarks gives: `{ image, frames, problems }` (each frame a [name, FrameDef] pair).
class ParsedLandmarks extends RefCounted:
	var image: String
	var frames: Array[Array] = []
	var problems: Array[String] = []
	## Godot: the TS's thrown error ("" when none).
	var error: String = ""


## What parseBuildings gives: `{ image, frames }` (each frame a [name, FrameDef] pair).
class ParsedBuildings extends RefCounted:
	var image: String
	var frames: Array[Array] = []
	## Godot: the TS's thrown error ("" when none).
	var error: String = ""


## The environment art banks. `current` is the Color Ink delivery the game ships with
## (godot/art/environment-ink/); `new` is its vibrant v2 recolour on trial
## (godot/art/environment-ink-vibrant/: same frames, anchors, floors and alpha, other colours),
## chosen by OPTIONS > ART, a temporary testing option (or `?art=new`). (The TS type ArtBank: a String.)
static var BANK_DIRS: Dictionary[String, String] = {
	"current": "res://art/environment-ink/",
	"new": "res://art/environment-ink-vibrant/",
}


## Everything one bank's manifest and atlases give, decoded once.
class BankState extends RefCounted:
	## Which bank (also tags its warnings: each bank reports its own problems).
	var name: String
	var frames_by_zone: Dictionary[String, Dictionary] = {}
	var terrain_by_zone: Dictionary[String, Array] = {}
	var buildings_by_zone: Dictionary[String, Dictionary] = {}
	## The delivered exit-threshold pieces (the bank's `landmarks` supplement), by frame name.
	var landmarks: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = {}
	var palettes_by_zone: Dictionary[String, Dictionary] = {}
	var floor_designs: Dictionary[String, FloorDesign] = {}
	var chapter_themes: Dictionary = {}
	var theme_fallbacks: Dictionary = {}
	## The TS's `preload` promise: whether the bank's load has run.
	var preloaded: bool = false

	func _init(p_name: String) -> void:
		name = p_name


static var banks: Dictionary[String, BankState] = {}
## The bank new stages are built from (it changes only once the other bank is loaded)...
static var active: String = "current"
## ...and the one last asked for.
static var wanted: String = "current"
static var warned: Dictionary[String, bool] = {}
static var warnings: Array[String] = []

## A manifest key that is absent (JS undefined), told from one holding null.
const _UNDEFINED: StringName = &"EnvironmentArt.undefined"


## Test-only: the module as a fresh import leaves it (the TS tests' vi.resetModules()). BANK_DIRS is left as it is.
static func reset_for_tests() -> void:
	banks = {}
	active = "current"
	wanted = "current"
	warned = {}
	warnings = []


static func _bank_state(which: String) -> BankState:
	var b: BankState = banks.get(which)
	if b == null:
		b = BankState.new(which)
		banks[which] = b
	return b


## The bank in use: also part of the level texture cache key (core/assets/build.gd).
static func environment_art_bank() -> String:
	return active


## Whether the bank in use has the zone's atlas (`id`: null or "" for none).
static func has_environment_art(id: Variant) -> bool:
	return id != null and _bank_state(active).frames_by_zone.has(id)


## The palette's zone ("" when it names none, the TS's falsy `palette.environment`).
static func _environment_of(palette: Dictionary) -> String:
	var id: Variant = palette.get("environment")
	return id if id is String else ""


## The zone's terrain frames (the terrain supplement), in the bank in use; none for a palette without a zone.
static func environment_terrain(palette: Dictionary) -> Array[Textures.AtlasEntry]:
	var out: Array[Textures.AtlasEntry] = []
	var id: String = _environment_of(palette)
	if id == "":
		return out
	var got: Variant = _bank_state(active).terrain_by_zone.get(id)
	if got != null:
		out.assign(got)
	return out


static var NO_BUILDINGS: Dictionary[String, DeliveredFrame] = {}

## The drawings of the zone's buildings bigger than a tile (by kind), in the bank in use.
static func environment_buildings(palette: Dictionary) -> Dictionary[String, DeliveredFrame]:
	var id: String = _environment_of(palette)
	if id == "":
		return NO_BUILDINGS
	var got: Variant = _bank_state(active).buildings_by_zone.get(id)
	if got == null:
		return NO_BUILDINGS
	var out: Dictionary[String, DeliveredFrame] = got
	return out


## The delivered exit-threshold pieces of the bank in use, by frame name (`exit_<style>_<orientation>_<part>`).
static func environment_landmarks() -> Dictionary[String, EnvironmentLandmarks.DeliveredLandmark]:
	return _bank_state(active).landmarks


## Reports once (per bank) that the zone's buildings atlas lacks a building or draws it out of shape.
static func warn_building_shape(kind: String, missing: bool) -> void:
	var why: String = "not in the buildings atlas" if missing else "size or anchor differ from its footprint"
	_warn_once("%s:building:%s" % [active, kind], "%s art, building '%s': %s; using a stand-in" % [active, kind, why])


## The bank last asked for (at boot or by OPTIONS > ART): the one in use, or the one being decoded
## to replace it. OPTIONS shows this one, so `?art=` and the row always agree.
static func wanted_art_bank() -> String:
	return wanted


## The bank a visit starts with: `?art=new|current` in the address (screenshots, a quick look; not
## saved) wins over the saved OPTIONS > ART choice (`Settings.newArt`).
static func chosen_art_bank(new_art: bool, search: String = "") -> String:
	var asked: Variant = JsUrl.search_param(search, "art")
	if asked == "new" or asked == "current":
		return asked
	return "new" if new_art else "current"


static func _warn_once(key: String, message: String) -> void:
	if warned.has(key):
		return
	warned[key] = true
	warnings.append(message)
	push_warning("[environment-ink] %s" % message)


## The bank in use, the zones it loaded, and every warning so far (`Sv.art()`).
static func environment_diagnostics() -> Dictionary:
	var zones: Array[String] = []
	zones.assign(_bank_state(active).frames_by_zone.keys())
	return {"bank": active, "loadedZones": zones, "warnings": warnings.duplicate()}


static func _is_record(value: Variant) -> bool:
	return value is Dictionary


## A JS number (a JSON number is a float here; a test may write an int).
static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT


## Number.isInteger.
static func _is_integer(v: Variant) -> bool:
	if not _is_number(v):
		return false
	var x: float = v
	return not is_inf(x) and x == floorf(x)


## Number.isSafeInteger.
static func _is_safe_integer(v: Variant) -> bool:
	return _is_integer(v) and absf(float(v)) <= 9007199254740991


## A record's member, or _UNDEFINED when it has none.
static func _member(r: Dictionary, key: String) -> Variant:
	return r[key] if r.has(key) else _UNDEFINED


static func _is_undefined(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING_NAME and v == _UNDEFINED


## JS's String(value) of a JSON value (an error message's `${String(name)}`).
static func _js_string(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_INT, TYPE_FLOAT:
			return JsNumber.to_str(float(v))
		TYPE_STRING, TYPE_STRING_NAME:
			return str(v)
		TYPE_ARRAY:
			var parts: PackedStringArray = []
			for x: Variant in v:
				parts.append("" if x == null else _js_string(x))
			return ",".join(parts)
	return "[object Object]"


static var SWATCHES: Dictionary[String, bool] = {"grass": true, "tallGrass": true, "path": true, "water": true,
	"forest": true, "foliage": true, "pollution": true, "floor": true, "stone": true, "sand": true, "snow": true,
	"deep": true, "wall": true, "roof": true, "cloth": true, "dock": true, "carpet": true}
static var HEX: RegEx = RegEx.create_from_string("^#[0-9a-fA-F]{6}\\z")
static var FLOOR_FRAME: RegEx = RegEx.create_from_string("^floorArt_[a-z][A-Za-z0-9_]*\\z")
static var _FLOOR_KEY: RegEx = RegEx.create_from_string("^[1-9][0-9]*:[a-zA-Z][a-zA-Z0-9_]*\\z")
static var _TILE_INDEX: RegEx = RegEx.create_from_string("^(0|[1-9][0-9]*)\\z")
static var _ZONE_IMAGE: RegEx = RegEx.create_from_string("^[a-zA-Z0-9][a-zA-Z0-9_.-]*\\.png\\z")


static func _matches(re: RegEx, s: Variant) -> bool:
	return s is String and re.search(s) != null


## Optional design data can fail independently of the chapter art banks.
static func _read_floor_designs(raw: Variant, manifest: Dictionary, bank: BankState) -> void:
	if _is_undefined(raw):
		return
	if not _is_record(raw):
		_warn_once("floor:metadata", "bad floorDesigns; using native ground choices")
		return
	var designs: Dictionary = raw
	for key: String in designs:
		var error: String = _read_floor_design(key, designs[key], manifest, bank)
		if error != "":
			_warn_once("%s:floor:%s" % [bank.name, key], "%s art, %s: %s; using native ground choices" % [bank.name, key, error])


## One floor design, checked and kept; the TS's thrown error as its String ("" when none).
static func _read_floor_design(key: String, candidate: Variant, manifest: Dictionary, bank: BankState) -> String:
	if not _FLOOR_KEY.search(key) or not _is_record(candidate):
		return "Error: invalid chapter/map key"
	var c: Dictionary = candidate
	var environment: Variant = c.get("environment")
	var width: Variant = c.get("width")
	var height: Variant = c.get("height")
	var tiles: Variant = c.get("tiles")
	var zones: Dictionary = manifest["zones"]
	if not environment is String or not zones.has(environment):
		return "Error: unknown environment"
	if not _is_safe_integer(width) or float(width) < 1 or not _is_safe_integer(height) or float(height) < 1 \
			or not _is_safe_integer(float(width) * float(height)):
		return "Error: invalid dimensions"
	if not _is_record(tiles):
		return "Error: invalid tile choices"
	var chapter: String = key.substr(0, key.find(":"))
	var themes: Variant = manifest.get("chapterThemes")
	var lookup: Variant = themes.get(chapter) if themes is Dictionary else null
	var selected: Array = (lookup as Dictionary).values() if lookup is Dictionary else []
	if not selected.has(environment):
		return "Error: environment is not selected by this chapter"
	var choices: Dictionary[String, String] = {}
	var area: float = float(width) * float(height)
	var zone_frames: Dictionary = (zones[environment] as Dictionary)["frames"]
	var tile_table: Dictionary = tiles
	for index: String in tile_table:
		var name: Variant = tile_table[index]
		if not _TILE_INDEX.search(index) or not _is_safe_integer(JsJson.string_to_number(index)) \
				or JsJson.string_to_number(index) >= area:
			return "Error: invalid tile index '%s'" % index
		if not _matches(FLOOR_FRAME, name):
			return "Error: invalid floor frame '%s'" % _js_string(name)
		var frame: Variant = zone_frames.get(name)
		if frame == null or not _is_record(frame) or float(frame.get("w")) != 32 or float(frame.get("h")) != 16 \
				or float(frame.get("anchorX")) != 16 or float(frame.get("anchorY")) != 0:
			return "Error: missing or non-native frame '%s'" % name
		choices[index] = name
	bank.floor_designs[key] = FloorDesign.new(environment, int(width), int(height), choices)
	return ""


## A design is only valid for the exact current map dimensions and chapter art. `level`: anything with `width` and
## `height` (a LevelData, a GameMap, a Dictionary).
static func floor_design_for_map(chapter: float, map_key: String, palette: Dictionary, level: Variant) -> FloorDesign:
	var key: String = "%s:%s" % [JsNumber.to_str(chapter), map_key]
	var bank: BankState = _bank_state(active)
	var design: FloorDesign = bank.floor_designs.get(key)
	if design == null:
		return null
	var level_width: Variant = level.get("width")
	var level_height: Variant = level.get("height")
	if design.environment != _environment_of(palette) or float(design.width) != float(level_width) \
			or float(design.height) != float(level_height) or not bank.frames_by_zone.has(design.environment):
		_warn_once("%s:floor:selection:%s" % [bank.name, key],
			"%s art, %s: floor layout does not match the current map/art bank; using native ground choices" % [bank.name, key])
		return null
	return design


## Preserve wet, tall, blocked and void ground cues even if authoring data is wrong. The one wall a
## design may floor is a building's footprint (`under_building`: StoryMap.buildings): the ground under
## it, which shows where its drawing leaves the footprint open (posts, an awning, a round tent, a
## pole); a bare wall keeps its masonry. "" for none.
static func floor_frame_for_ground(design: FloorDesign, index: float, ground: int, under_building: bool = false) -> String:
	if design == null or index != floorf(index) or is_inf(index) or index < 0 or index >= float(design.width) * float(design.height):
		return ""
	var at: String = JsNumber.to_str(index)
	match ground:
		Tiles.Ground.GRASS, Tiles.Ground.PATH, Tiles.Ground.FLOOR, Tiles.Ground.STONE, Tiles.Ground.SAND, Tiles.Ground.SNOW, Tiles.Ground.DOCK, Tiles.Ground.CARPET:
			return design.tiles.get(at, "")
		Tiles.Ground.WALL:
			return design.tiles.get(at, "") if under_building else ""
		_:
			return ""


## Validate colours as well as geometry so malformed metadata cannot break fallback art. The TS's thrown error as its
## String ("" when the manifest is good: the TS then reads `raw` as the manifest).
static func _parse_manifest(raw: Variant) -> String:
	if not _is_record(raw) or not _is_number(raw.get("version")) or float(raw.get("version")) != 1 \
			or not _is_record(raw.get("zones")) or (raw["zones"] as Dictionary).is_empty():
		return "Error: unsupported or malformed manifest"
	var zones: Dictionary = raw["zones"]
	for id: String in zones:
		var zone: Variant = zones[id]
		if not _is_record(zone) or not _matches(_ZONE_IMAGE, zone.get("image")) or not _is_record(zone.get("frames")) \
				or (zone["frames"] as Dictionary).is_empty():
			return "Error: bad zone '%s'" % id
		var frames: Dictionary = zone["frames"]
		for name: String in frames:
			var frame: Variant = frames[name]
			if not _is_record(frame):
				return "Error: bad frame '%s/%s'" % [id, name]
			for k: String in ["x", "y", "w", "h", "anchorX", "anchorY"]:
				var v: Variant = frame.get(k)
				if not _is_integer(v) or float(v) < 0:
					return "Error: bad %s in '%s/%s'" % [k, id, name]
			if float(frame["w"]) < 1 or float(frame["h"]) < 1 or float(frame["anchorX"]) > float(frame["w"]) \
					or float(frame["anchorY"]) > float(frame["h"]):
				return "Error: empty frame or invalid anchor '%s/%s'" % [id, name]
		var palette: Variant = _member(zone, "palette")
		if not _is_undefined(palette):
			if not _is_record(palette):
				return "Error: bad palette '%s'" % id
			var swatches: Dictionary = palette
			for name: String in swatches:
				var value: Variant = swatches[name]
				if name == "background":
					if not _matches(HEX, value):
						return "Error: bad palette '%s/%s'" % [id, name]
					continue
				if (not SWATCHES.has(name) and name != "flowers") or not value is Array \
						or ((value as Array).is_empty() if name == "flowers" else (value as Array).size() != 3) \
						or (value as Array).any(func(c: Variant) -> bool: return not _matches(HEX, c)):
					return "Error: bad palette '%s/%s'" % [id, name]
	var validate_lookup: Callable = func(value: Variant, lookup_name: String) -> String:
		if _is_undefined(value):
			return ""
		if not _is_record(value):
			return "Error: bad %s" % lookup_name
		var table: Dictionary = value
		for theme: String in table:
			var zone_id: Variant = table[theme]
			if not zone_id is String or not zones.has(zone_id):
				return "Error: bad atlas in '%s/%s'" % [lookup_name, theme]
		return ""
	var error: String = validate_lookup.call(_member(raw, "themeFallbacks"), "themeFallbacks")
	if error != "":
		return error
	var chapter_themes: Variant = _member(raw, "chapterThemes")
	if not _is_undefined(chapter_themes):
		if not _is_record(chapter_themes):
			return "Error: bad chapterThemes"
		var by_chapter: Dictionary = chapter_themes
		for chapter: String in by_chapter:
			error = validate_lookup.call(by_chapter[chapter], "chapterThemes/%s" % chapter)
			if error != "":
				return error
	return ""


static func _clone_palette(palette: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for name: Variant in palette:
		var value: Variant = palette[name]
		out[name] = (value as Array).duplicate() if value is Array else value
	return out


## Same map can have its own opening, dream and homecoming colour identity.
static func palette_for_chapter(chapter: float, theme: String, fallback: Dictionary) -> Dictionary:
	var bank: BankState = _bank_state(active)
	var id: Variant = null
	var by_chapter: Variant = bank.chapter_themes.get(JsNumber.to_str(chapter))
	if by_chapter is Dictionary:
		id = by_chapter.get(theme)
	if id == null:
		id = bank.theme_fallbacks.get(theme)
	if id == null:
		id = fallback.get("environment")
	if id == null or (id is String and id == ""):
		return _clone_palette(fallback)
	var merged: Dictionary = fallback.duplicate()
	var zone_palette: Dictionary = bank.palettes_by_zone.get(id, {})
	for name: Variant in zone_palette:
		merged[name] = zone_palette[name]
	merged["environment"] = id
	return _clone_palette(merged)


## An image of a bank: as Godot imported it, or decoded from the file where it was not imported (user://); null when
## missing or broken (the TS's `image.decode()` rejection).
static func _load_image(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var t: Variant = ResourceLoader.load(path)
		return t if t is Texture2D else null
	if not FileAccess.file_exists(path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	# Not a PNG at all: refused before Godot's decoder (which would log an engine error of its own).
	if bytes.size() < 8 or bytes.slice(0, 8) != PNG_SIGNATURE:
		return null
	var img: Image = Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


const PNG_SIGNATURE: PackedByteArray = [137, 80, 78, 71, 13, 10, 26, 10]


const _DECODE_ERROR: String = "EncodingError: The source image cannot be decoded."

## The frames ([name, FrameDef] pairs) of `file` (in the bank's folder `dir`) as DeliveredFrames, by name; or the
## TS's thrown error as a String.
static func _decode_frames(file: String, frames: Array[Array], dir: String) -> Variant:
	var image: Texture2D = _load_image(dir + file)
	if image == null:
		return _DECODE_ERROR
	var width: int = image.get_width()
	var height: int = image.get_height()
	var decoded: Dictionary[String, DeliveredFrame] = {}
	for pair: Array in frames:
		var name: String = pair[0]
		var frame: FrameDef = pair[1]
		if frame.x + frame.w > width or frame.y + frame.h > height:
			return "Error: frame '%s' exceeds %s" % [name, file]
		decoded[name] = DeliveredFrame.new(frame, Textures.Region.new(image, frame.x, frame.y, frame.w, frame.h))
	return decoded


static func _decode_terrain(id: String, file: Variant, dir: String, bank: BankState) -> void:
	var error: String = ""
	if not _matches(_ZONE_IMAGE, file):
		error = "Error: invalid terrain image"
	else:
		var pairs: Array[Array] = []
		for name: String in TerrainArt.TERRAIN_ARTWORK_FRAMES:
			var t: TerrainArt.TerrainFrame = TerrainArt.TERRAIN_ARTWORK_FRAMES[name]
			pairs.append([name, FrameDef.new(t.x, t.y, t.w, t.h, t.anchor_x, t.anchor_y)])
		var got: Variant = _decode_frames(file, pairs, dir)
		if got is String:
			error = got
		else:
			var frames: Dictionary[String, DeliveredFrame] = got
			var entries: Array[Textures.AtlasEntry] = []
			for name: String in frames:
				var f: DeliveredFrame = frames[name]
				entries.append(Textures.AtlasEntry.new(name, f.image, f.anchor_x, f.anchor_y))
			bank.terrain_by_zone[id] = entries
	if error != "":
		_warn_once("%s:terrain:%s" % [bank.name, id], "%s art, %s: %s; using its base environment art" % [bank.name, id, error])


static var PNG_NAME: RegEx = RegEx.create_from_string("^[a-zA-Z0-9][a-zA-Z0-9_.-]*\\.png\\z")

## A frame's rectangle and anchor: non-negative integers (`what` names it in the error). The FrameDef, or the TS's
## thrown Error's message.
static func _frame_def(frame: Variant, what: String) -> Variant:
	if not _is_record(frame):
		return "bad %s" % what
	for k: String in ["x", "y", "w", "h", "anchorX", "anchorY"]:
		var v: Variant = frame.get(k)
		if not _is_integer(v) or float(v) < 0:
			return "bad %s in %s" % [k, what]
	return FrameDef.from_record(frame)


## A bank's `landmarks` supplement, checked (pure: godot/tests/unit/test_landmark_art.gd): its image, and the
## frames it may use. A frame with an unknown name or out of the threshold's contract (the size and
## anchor of EXIT_LANDMARK_FRAME) is left out and named in `problems`; its piece stays drawn in code. null, with the
## TS's error logged, for a broken supplement.
static func parse_landmarks(def: Variant) -> ParsedLandmarks:
	var parsed: ParsedLandmarks = _parse_landmarks(def)
	if parsed.error != "":
		push_error(parsed.error)
		return null
	return parsed


static func _parse_landmarks(def: Variant) -> ParsedLandmarks:
	var out: ParsedLandmarks = ParsedLandmarks.new()
	if not _is_record(def) or not _matches(PNG_NAME, def.get("image")) or not _is_record(def.get("frames")):
		out.error = "invalid landmarks atlas"
		return out
	var frames: Dictionary = def["frames"]
	for name: String in frames:
		if not EnvironmentLandmarks.EXIT_LANDMARK_FRAME_NAMES.has(name):
			out.problems.append("unknown landmark frame '%s'" % name)
			continue
		var got: Variant = _frame_def(frames[name], "landmark '%s'" % name)
		if got is String:
			out.problems.append(got)
			continue
		var frame: FrameDef = got
		var c: EnvironmentLandmarks.LandmarkFrame = EnvironmentLandmarks.EXIT_LANDMARK_FRAME
		if frame.w != c.w or frame.h != c.h or frame.anchor_x != c.anchor_x or frame.anchor_y != c.anchor_y:
			out.problems.append("landmark '%s' is not %d x %d anchored at (%d, %d)" % [name, c.w, c.h, c.anchor_x, c.anchor_y])
			continue
		out.frames.append([name, frame])
	out.image = def["image"]
	return out


static func _decode_landmarks(def: Variant, dir: String, bank: BankState) -> void:
	var parsed: ParsedLandmarks = _parse_landmarks(def)
	var error: String = "Error: " + parsed.error if parsed.error != "" else ""
	if error == "":
		for problem: String in parsed.problems:
			_warn_once("%s:landmarks:%s" % [bank.name, problem],
				"%s art, landmarks: %s; drawing that piece in code" % [bank.name, problem])
		var got: Variant = _decode_frames(parsed.image, parsed.frames, dir)
		if got is String:
			error = got
		else:
			var frames: Dictionary[String, DeliveredFrame] = got
			var landmarks: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = {}
			for name: String in frames:
				landmarks[name] = frames[name]
			bank.landmarks = landmarks
	if error != "":
		_warn_once("%s:landmarks" % bank.name, "%s art, landmarks: %s; drawing the thresholds in code" % [bank.name, error])


static var _BUILDING_NAME: RegEx = RegEx.create_from_string("^[a-zA-Z][a-zA-Z0-9]*\\z")

## A zone's `buildings` supplement, checked (pure): its image and frames, or (null, with the TS's error logged) an
## error for the whole supplement (its buildings then show as their blocks). Each drawing's shape is checked against
## its footprint where the stage builds it (core/assets/build.gd, build_building_textures).
static func parse_buildings(def: Variant) -> ParsedBuildings:
	var parsed: ParsedBuildings = _parse_buildings(def)
	if parsed.error != "":
		push_error(parsed.error)
		return null
	return parsed


static func _parse_buildings(def: Variant) -> ParsedBuildings:
	var out: ParsedBuildings = ParsedBuildings.new()
	if not _is_record(def) or not _matches(PNG_NAME, def.get("image")) or not _is_record(def.get("frames")):
		out.error = "invalid buildings atlas"
		return out
	var frames: Dictionary = def["frames"]
	for name: String in frames:
		var frame: Variant = frames[name]
		if not _BUILDING_NAME.search(name) or not _is_record(frame):
			out.error = "bad building frame '%s'" % name
			return out
		var got: Variant = _frame_def(frame, "building '%s'" % name)
		if got is String:
			out.error = got
			return out
		out.frames.append([name, got])
	out.image = def["image"]
	return out


static func _decode_buildings(id: String, def: Variant, dir: String, bank: BankState) -> void:
	var parsed: ParsedBuildings = _parse_buildings(def)
	var error: String = "Error: " + parsed.error if parsed.error != "" else ""
	if error == "":
		var got: Variant = _decode_frames(parsed.image, parsed.frames, dir)
		if got is String:
			error = got
		else:
			bank.buildings_by_zone[id] = got
	if error != "":
		_warn_once("%s:buildings:%s" % [bank.name, id], "%s art, %s: %s; using stand-ins for its buildings" % [bank.name, id, error])


## The text of a bank's manifest.json at `url` (null when there is none: the TS's 404). Godot-only: the Green Zone test
## edition (Edition.is_greenzone()) ships each bank's manifest cut down to its zones, as the TS's vite.config.ts writes it
## over the bank's own in the edition's build: the dump's godot/data/edition/<bank folder, '_' for '-'>.json, `manifest`
## (GreenZoneEdition.edition_bank; the export presets of the edition leave the banks' own manifests out).
static func _manifest_text(dir: String, url: String) -> Variant:
	if Edition.is_greenzone():
		var cut: String = "res://data/edition/%s.json" % dir.trim_suffix("/").get_file().replace("-", "_")
		if FileAccess.file_exists(cut):
			return String(JsData.load(cut)["manifest"])
	if not FileAccess.file_exists(url):
		return null
	return FileAccess.get_file_as_string(url)


## Load a bank once (at boot, or when OPTIONS > ART changes) and make it the one new stages are built from; World and
## level texture construction stay synchronous. Without an argument: the bank last asked for. (The TS decodes it
## asynchronously and switches only once it is decoded, so a stage built meanwhile still has a complete bank; here the
## load is done before this returns.)
static func preload_environment_art(which: String = "") -> void:
	if which == "":
		which = wanted
	wanted = which
	var bank: BankState = _bank_state(which)
	if not bank.preloaded:
		bank.preloaded = true
		_load_bank(which, bank)
	# Switched back and forth quickly: the last bank asked for wins, whichever loads last.
	if wanted == which:
		active = which


static func _load_bank(which: String, bank: BankState) -> void:
	var dir: String = BANK_DIRS[which]
	var url: String = dir + "manifest.json"
	var error: String = ""
	var raw: Variant = null
	var text: Variant = _manifest_text(dir, url)
	if text == null:
		error = "Error: manifest HTTP 404"
	else:
		raw = JsJson.parse(text)
		if JsJson.failed(raw):
			error = "SyntaxError: %s is not valid JSON" % url.get_file()
		else:
			error = _parse_manifest(raw)
	if error != "":
		_warn_once("%s:manifest" % which, "%s art: %s; using generated environment art" % [which, error])
		return
	var manifest: Dictionary = raw
	var themes: Variant = manifest.get("chapterThemes")
	bank.chapter_themes = themes if themes is Dictionary else {}
	var fallbacks: Variant = manifest.get("themeFallbacks")
	bank.theme_fallbacks = fallbacks if fallbacks is Dictionary else {}
	_read_floor_designs(_member(manifest, "floorDesigns"), manifest, bank)
	# Only a supplement the manifest lists is fetched: no request for a file not delivered.
	var landmarks: Variant = _member(manifest, "landmarks")
	if not _is_undefined(landmarks):
		_decode_landmarks(landmarks, dir, bank)
	var zones: Dictionary = manifest["zones"]
	for id: String in zones:
		var palette: Variant = (zones[id] as Dictionary).get("palette")
		bank.palettes_by_zone[id] = palette if palette is Dictionary else {}
	for id: String in zones:
		var zone: Dictionary = zones[id]
		var terrain: Variant = _member(zone, "terrain")
		if not _is_undefined(terrain):
			_decode_terrain(id, terrain, dir, bank)
		var buildings: Variant = _member(zone, "buildings")
		if not _is_undefined(buildings):
			_decode_buildings(id, buildings, dir, bank)
		var pairs: Array[Array] = []
		var frames: Dictionary = zone["frames"]
		for name: String in frames:
			pairs.append([name, FrameDef.from_record(frames[name])])
		var got: Variant = _decode_frames(zone["image"], pairs, dir)
		if got is String:
			_warn_once("%s:load:%s" % [which, id], "%s art, %s: %s; using generated art for this zone" % [which, id, got])
		else:
			bank.frames_by_zone[id] = got
	print("[environment-ink] %s art: loaded %d/%d delivered zones" % [which, bank.frames_by_zone.size(), zones.size()])


## Only replace existing native frames; geometry and gameplay footprints remain authoritative.
static func with_environment_art(palette: Dictionary, entries: Array[Textures.AtlasEntry]) -> Array[Textures.AtlasEntry]:
	var id: String = _environment_of(palette)
	if id == "":
		return entries
	var bank: BankState = _bank_state(active)
	var got: Variant = bank.frames_by_zone.get(id)
	if got == null:
		_warn_once("%s:missing:%s" % [bank.name, id], "%s art: no delivered atlas for '%s'; using generated art" % [bank.name, id])
		return entries
	var delivered: Dictionary[String, DeliveredFrame] = got
	var missing: Array[String] = []
	var result: Array[Textures.AtlasEntry] = []
	for entry: Textures.AtlasEntry in entries:
		var frame: DeliveredFrame = delivered.get(entry.name)
		if frame == null:
			missing.append(entry.name)
			result.append(entry)
			continue
		if frame.w != entry.image.w or frame.h != entry.image.h or float(frame.anchor_x) != entry.anchor_x \
				or float(frame.anchor_y) != entry.anchor_y:
			_warn_once("%s:shape:%s:%s" % [bank.name, id, entry.name],
				"%s art, %s/%s: dimensions or anchor differ from the game contract; using generated frame" % [bank.name, id, entry.name])
			result.append(entry)
			continue
		result.append(Textures.AtlasEntry.new(entry.name, frame.image, entry.anchor_x, entry.anchor_y))
	if not missing.is_empty():
		_warn_once("%s:partial:%s" % [bank.name, id],
			"%s art, %s: atlas lacks %s; using generated art for those frames" % [bank.name, id, ", ".join(missing)])
	# Extra authored floor frames have their own namespace and exactly the ground contract.
	var names: Dictionary[String, bool] = {}
	for entry: Textures.AtlasEntry in result:
		names[entry.name] = true
	for name: String in delivered:
		var frame: DeliveredFrame = delivered[name]
		if not FLOOR_FRAME.search(name) or names.has(name):
			continue
		if frame.w != 32 or frame.h != 16 or frame.anchor_x != 16 or frame.anchor_y != 0:
			_warn_once("%s:floor:shape:%s:%s" % [bank.name, id, name],
				"%s art, %s/%s: non-native floor frame; ignoring it" % [bank.name, id, name])
			continue
		result.append(Textures.AtlasEntry.new(name, frame.image, 16, 0))
	return result
