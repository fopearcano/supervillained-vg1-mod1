## Port of src/core/assets/build.ts
## Builds every texture: loads optional final art listed in the manifest, and generates
## placeholders for everything else.
##
## Godot: nothing is drawn here (DECISIONS.md, "Art from ChatGPT, maps by Claude"). Where the TS draws a placeholder
## into a PixelBuffer (placeholders/*.ts, environmentLandmarks.ts), the port takes the same drawing baked once from the
## TS (godot/art-baked/placeholders/: `Build.baked(name, palette)`, the drawing the TS registers under that name, in
## that palette; godot/tests/unit/test_registry.gd checks every name, file, region and anchor against the TS's
## registry). The one drawing made at run time is the labelled building block (placeholders/building_art.gd). An entry
## whose drawing the bake lacks is left out, with `baked`'s warning (a texture asked for later shows the registry's
## missing-texture warning, which the smoke fails on). So the level build is the TS's: every entry made from its
## drawing, then `with_environment_art` puts the delivered frames in place of those the bank delivers.
## - Loading is synchronous (`ResourceLoader`, `FileAccess`): `build_global_textures` and `ensure_characters` return
##   with every sheet loaded (the TS awaits the same loads before it returns; its sheets load side by side, so its
##   registry is filled in another order, which changes nothing: no name is set twice). A cast atlas's .json is read
##   with FileAccess and JsJson.parse (the TS's fetch and response.json()); a file that cannot be read warns as the
##   TS's failed fetch does.
## - The texture pages the TS keeps to destroy (`paletteAtlases`, `buildingAtlases`: the atlases of the palettes and
##   stages before the last two) hold nothing here: `pack_atlas` registers each region where it lies and makes no page
##   (core/assets/textures.gd), so there is nothing to free; the lists and their trimming are kept, empty.
## - A palette is a Dictionary (godot/data/themes.json's shape); the TS cache keys' `JSON.stringify(pal)` is
##   `JsJson.stringify`. `BootArt` is an inner class (`characters`: null for the default list, else the keys;
##   `story_strips`); `BOOT_CHARACTERS` is read from godot/data/manifest.json (the dump checks it is build.ts's list).
## - `characterEntries` takes each figure's baked drawing by its texture name. The bake has none (every character has
##   a delivered sheet or atlas that loads), so a sheet that fails to load leaves its frames missing, with the
##   warnings; the TS would draw a CAST_SPECS figure (STATUS.md, "Deviations"). The pose rules (`poseFor`,
##   `NEW_ONLY_ANIMS`) are part of the drawing, baked; a figure drawn in a frame other than its delivered one (the
##   Professor's 40 x 40 fallback) would stand on its CAST_SPECS ground point, which the bake does not record: such an
##   entry keeps the delivered anchor.
## - Godot-only: `palette_key(pal)` (the bake's key of a palette: FNV-1a of its canonical JSON) and `baked(name,
##   pal)`, the reader of godot/art-baked/placeholders/index.json; `reset_for_tests()` empties the module's caches
##   (test-only).
## Renamed (GDScript names): `ensureCharacters`, `runIconTexture`, `buildGlobalTextures`, `buildLevelTextures`,
## `buildBuildingTextures` are `ensure_characters`, `run_icon_texture`, `build_global_textures`, `build_level_textures`,
## `build_building_textures`; the module's `builtCharacters`, `characterEntries`, `loadRunIcon`, `sprite`,
## `builtPalette`, `paletteAtlases`, `builtBuildings`, `buildingAtlases`, `loadCharacterAtlas`, `loadCharacterSheet`,
## `loadSpriteStrip` are `built_characters`, `_character_entries`, `_load_run_icon`, `_sprite`, `built_palette`,
## `palette_atlases`, `built_buildings`, `building_atlases`, `_load_character_atlas`, `_load_character_sheet`,
## `_load_sprite_strip`; BootArt's `storyStrips` is `story_strips`.
class_name Build
extends RefCounted

## Characters built at boot: the Green Zone's, plus every character with a sheet (loading a PNG
## is asynchronous, so they must be ready before a scene spawns them). The rest of the story cast
## is generated on demand, synchronously (ensureCharacters).
static var BOOT_CHARACTERS: Array[String] = _boot_characters()

static func _boot_characters() -> Array[String]:
	var out: Array[String] = []
	var data: Variant = JsData.load(Manifest.DATA)
	if data is Dictionary:
		out.assign((data as Dictionary).get("BOOT_CHARACTERS", []))
	return out

static var built_characters: Dictionary[String, bool] = {}


## What the boot builds besides the environment art bank. The full game takes the defaults; the
## Green Zone test edition (src/greenZoneEdition.ts) builds only the walk's cast and requests no
## file it does not ship.
class BootArt extends RefCounted:
	## Characters built at boot (their delivered sheets loaded); by default (null) the Green Zone's plus every one with
	## a sheet; else an Array[String] of keys.
	var characters: Variant = null
	## Load the story items' delivered strips (default true); false: they are drawn in code and their files never
	## requested.
	var story_strips: bool = true

	## A BootArt as the data export writes one (green_zone_edition.json's EDITION_BOOT).
	static func from_data(d: Dictionary) -> BootArt:
		var b: BootArt = BootArt.new()
		if d.has("characters"):
			var keys: Array[String] = []
			keys.assign(d["characters"])
			b.characters = keys
		if d.has("storyStrips"):
			b.story_strips = bool(d["storyStrips"])
		return b


## Anims the procedural art never had (it shows idle frames for them). (Part of the drawing: baked.)
const NEW_ONLY_ANIMS: Array[String] = ["tired", "sit"]


## A character's figures, drawn in code where its sheet is missing: here the baked drawings (see the top).
static func _character_entries(def: Manifest.CharacterDef) -> Array[Textures.AtlasEntry]:
	var entries: Array[Textures.AtlasEntry] = []
	for anim: String in def.anims:
		var ad: Manifest.AnimDef = def.anims[anim]
		for dir: String in SvProjection.DIRS8:
			for f: int in ad.frames:
				var name: String = Manifest.texture_name(def.key, anim, dir, f)
				var image: Textures.Region = baked(name)
				if image == null:
					continue
				entries.append(Textures.AtlasEntry.new(name, image, def.anchor_x, def.anchor_y))
	return entries


## Makes sure the given characters have textures (loads their sheet or generates placeholders).
static func ensure_characters(keys: Array) -> void:
	var entries: Array[Textures.AtlasEntry] = []
	for key: String in keys:
		if built_characters.has(key):
			continue
		var def: Manifest.CharacterDef = Manifest.CHARACTERS.get(key)
		if def == null:
			continue
		built_characters[key] = true
		if (def.sheet != "" or def.atlas != "") and _load_character_sheet(def):
			continue
		entries.append_array(_character_entries(def))
	if not entries.is_empty():
		Textures.pack_atlas(entries, Textures.textures, "cast")


## The RUN button icon, or null (missing: the chevrons drawn in code).
static func run_icon_texture() -> Textures.Tex:
	return Textures.textures.get_tex("runIcon_0") if Textures.textures.has("runIcon_0") else null


static func _load_run_icon() -> void:
	if Textures.textures.has("runIcon_0"):
		return
	var icon: Texture2D = Textures.try_load_texture(Manifest.RUN_ICON)
	if icon != null:
		Textures.textures.set_tex("runIcon_0", Textures.sub_texture(icon, 0, 0, icon.get_width(), icon.get_height(), 0, 0))


static func _sprite(def: Manifest.SpriteDef, variant: int, image: Textures.Region) -> Textures.AtlasEntry:
	return Textures.AtlasEntry.new(Manifest.sprite_name(def.key, variant), image, def.anchor_x, def.anchor_y)


## The gen list's sprites (the TS's [SpriteDef, draw] pairs: the drawing is the baked one of each variant's name).
static func _gen_keys() -> Array[String]:
	var keys: Array[String] = ["treat", "ball", "poop", "coin", "shadow", "shadowSmall", "shadowBig", "rainbow",
		"thought", "wave", "sparkle", "tri", "cross", "ring", "pixel", "star", "dogFace", "peeIcon", "barkIcon", "drop"]
	keys.append_array(Manifest.STORY_ITEM_KEYS)
	keys.append_array(["hudTear", "hudMask", "hudHalo", "pole", "fountain", "exitFlag"])
	return keys


## Palette-independent textures: characters, items, FX, HUD icons; and the environment art bank. `boot`: null for
## the defaults, else a BootArt.
static func build_global_textures(art: String = "current", boot: BootArt = null) -> void:
	if boot == null:
		boot = BootArt.new()
	EnvironmentArt.preload_environment_art(art)
	var entries: Array[Textures.AtlasEntry] = []
	var keys: Array = boot.characters if boot.characters != null else BOOT_CHARACTERS
	var defs: Array[Manifest.CharacterDef] = []
	for key: String in keys:
		defs.append(Manifest.CHARACTERS[key])
	for def: Manifest.CharacterDef in defs:
		built_characters[def.key] = true
	# The delivered sheets and atlases (the twelve 120 px men alone are 36 MB of PNG); the ones that fail are drawn
	# in code, in the boot list's order as before.
	var loaded: Array[bool] = []
	for def: Manifest.CharacterDef in defs:
		loaded.append(_load_character_sheet(def) if def.sheet != "" or def.atlas != "" else false)
	for i: int in defs.size():
		if not loaded[i]:
			entries.append_array(_character_entries(defs[i]))
	_load_run_icon()
	var SPR: Dictionary[String, Manifest.SpriteDef] = Manifest.SPRITES
	var gen: Array[Manifest.SpriteDef] = []
	for k: String in _gen_keys():
		gen.append(SPR[k])
	var skip_strips: Dictionary[Manifest.SpriteDef, bool] = {}
	if not boot.story_strips:
		for k: String in Manifest.STORY_ITEM_KEYS:
			skip_strips[SPR[k]] = true
	# The band's delivered strips with the story's (nothing drawn for them here: the band draws its own).
	var band: Array[Manifest.SpriteDef] = []
	if boot.story_strips:
		for k: String in Manifest.BAND_STRIP_KEYS:
			if SPR[k].file != "":
				band.append(SPR[k])
	var strips: Array[bool] = []
	for def: Manifest.SpriteDef in gen:
		strips.append(_load_sprite_strip(def) if def.file != "" and not skip_strips.has(def) else false)
	for def: Manifest.SpriteDef in band:
		_load_sprite_strip(def)
	for i: int in gen.size():
		if strips[i]:
			continue
		var def: Manifest.SpriteDef = gen[i]
		for v: int in def.variants:
			var image: Textures.Region = baked(Manifest.sprite_name(def.key, v))
			if image != null:
				entries.append(_sprite(def, v, image))
	Textures.pack_atlas(entries, Textures.textures, "global")


static var built_palette: String = ""
## Atlases of the last two palettes: older ones are destroyed (their scenes are gone). (Empty here: see the top.)
static var palette_atlases: Array[Array] = []

const STORY_TILES: Array[String] = ["floor", "stone", "sand", "snow", "deep", "dock", "carpet", "wallBase"]
const STORY_PROPS: Array[String] = [
	"column",
	"desk",
	"shelf",
	"house",
	"tent",
	"galley",
	"rock",
	"statue",
	"crate",
	"palm",
	"altar",
	"stall",
	"throne",
	"vine",
	"gate",
	"wicket",
	"bones",
	"table",
	"wallBlock",
]

## placeholders/tiles.ts's TALL_GRASS_OFFSET (that file is baked, not ported): tall grass stands this many pixels
## above its tile.
const TALL_GRASS_OFFSET: float = 5


## Zone-specific textures: ground tiles and props, colored by the level palette.
static func build_level_textures(pal: Dictionary) -> void:
	# The art bank too (OPTIONS > ART): the same palette in the other bank is other art.
	var key: String = "%s|%s" % [EnvironmentArt.environment_art_bank(), JsJson.stringify(pal)]
	if key == built_palette:
		return
	built_palette = key
	var entries: Array[Textures.AtlasEntry] = []
	var tw: float = SvProjection.TW
	var tile: Callable = func(name: String, anchor_y: float) -> void:
		var image: Textures.Region = baked(name, pal)
		if image != null:
			entries.append(Textures.AtlasEntry.new(name, image, tw / 2, anchor_y))
	var drawn: Callable = func(def: Manifest.SpriteDef, v: int) -> void:
		var image: Textures.Region = baked(Manifest.sprite_name(def.key, v), pal)
		if image != null:
			entries.append(_sprite(def, v, image))
	var tv: Dictionary[String, int] = Manifest.TILE_VARIANTS
	for v: int in tv["grass"]:
		tile.call("grass_%d" % v, 0.0)
	for v: int in tv["tallGrass"]:
		tile.call("tallGrass_%d" % v, TALL_GRASS_OFFSET)
	for v: int in tv["water"]:
		tile.call("water_%d" % v, 0.0)
	for v: int in tv["forest"]:
		tile.call("forest_%d" % v, 0.0)
	for m: int in 16:
		for v: int in tv["path"]:
			tile.call("path_%d_%d" % [m, v], 0.0)
	for v: int in tv["dirt"]:
		tile.call("dirt_%d" % v, 0.0)
	tile.call("fresh_0", 0.0)
	tile.call("exitRing_0", 0.0)
	var SPR: Dictionary[String, Manifest.SpriteDef] = Manifest.SPRITES
	for v: int in SPR["tree"].variants:
		drawn.call(SPR["tree"], v)
	for v: int in SPR["forestTree"].variants:
		drawn.call(SPR["forestTree"], v)
	for v: int in SPR["bush"].variants:
		drawn.call(SPR["bush"], v)
	for kind: String in STORY_TILES:
		var variants: int = 2 if kind == "deep" else (1 if kind == "wallBase" else 3)
		for v: int in variants:
			tile.call("%s_%d" % [kind, v], 0.0)
	for kind: String in STORY_PROPS:
		var def: Manifest.SpriteDef = SPR[kind]
		for v: int in def.variants:
			drawn.call(def, v)
	# These also exist at boot; include them here so their final art follows the active chapter.
	drawn.call(SPR["pole"], 0)
	drawn.call(SPR["fountain"], 0)
	drawn.call(SPR["exitFlag"], 0)
	var level_entries: Array[Textures.AtlasEntry] = []
	level_entries.append_array(EnvironmentArt.with_environment_art(pal, entries))
	level_entries.append_array(EnvironmentArt.environment_terrain(pal))
	var level: Array = Textures.pack_atlas(level_entries, Textures.textures, "level")
	# The threshold landmarks live on a page of their own: the bank's delivered drawings (its
	# `landmarks` supplement), or, for a piece it does not list, the drawing in code in the active
	# palette (the zone atlases never report them as missing frames).
	var extra: Array[Textures.AtlasEntry] = []
	var delivered: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = EnvironmentArt.environment_landmarks()
	for v: int in SPR["exitLandmark"].variants:
		var image: Textures.Region = EnvironmentLandmarks.exit_landmark_art(pal, v, delivered)
		if image != null:
			extra.append(_sprite(SPR["exitLandmark"], v, image))
	var pages: Array = level.duplicate()
	pages.append_array(Textures.pack_atlas(extra, Textures.textures, "level-landmarks"))
	palette_atlases.append(pages)
	while palette_atlases.size() > 2:
		palette_atlases.pop_front()


static var built_buildings: String = ""
## The building pages of the last two stages that had buildings (older ones are destroyed). (Empty here.)
static var building_atlases: Array[Array] = []


## The drawings of the buildings a stage places (`building_<kind>`, systems/world/buildings.gd):
## the art bank's (the kind's zone's delivered buildings atlas, the manifest's `buildings` of that
## zone), or, for a kind it does not draw at its footprint's width, a plain block labelled with the
## kind's name (placeholders/building_art.gd), each zone's on a page of its own. Built only for the
## stages that have buildings (the Green Zone edition never builds them).
static func build_building_textures(pal: Dictionary, kinds: Array) -> void:
	var unique: Dictionary[String, bool] = {}
	for kind: String in kinds:
		unique[kind] = true
	var wanted: Array = StableSort.sort(unique.keys(), func(a: String, b: String) -> int:
		return -1 if a < b else (1 if a > b else 0))
	var key: String = "%s|%s|%s" % [EnvironmentArt.environment_art_bank(), JsJson.stringify(pal), ",".join(wanted)]
	if key == built_buildings:
		return
	built_buildings = key
	var by_zone: Dictionary[String, Array] = {}
	for kind: String in wanted:
		var zone: String = Buildings.BUILDINGS[kind].zone
		var list: Array = by_zone.get(zone, []).duplicate()
		list.append(kind)
		by_zone[zone] = list
	var pages: Array = []
	for zone: String in by_zone:
		var zone_pal: Dictionary = pal.duplicate()
		zone_pal["environment"] = zone
		var delivered: Dictionary[String, EnvironmentArt.DeliveredFrame] = EnvironmentArt.environment_buildings(zone_pal)
		var entries: Array[Textures.AtlasEntry] = []
		for kind: String in by_zone[zone]:
			var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
			var frame: EnvironmentArt.DeliveredFrame = delivered.get(kind)
			if frame != null and float(frame.w) == (def.a + def.b) * 16 and float(frame.anchor_x) == def.a * 16 \
					and frame.anchor_y == frame.h:
				entries.append(Textures.AtlasEntry.new(Buildings.building_texture(kind), frame.image, frame.anchor_x, frame.anchor_y))
				continue
			if frame != null or delivered.size() > 0:
				EnvironmentArt.warn_building_shape(kind, frame == null)
			var block: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def, PixelFont.pixel_font())
			var image: Textures.Region = Textures.Region.whole(ImageTexture.create_from_image(block.to_image()))
			entries.append(Textures.AtlasEntry.new(Buildings.building_texture(kind), image, def.a * 16, image.h))
		pages.append_array(Textures.pack_atlas(entries, Textures.textures, "level-buildings-%s" % zone))
	building_atlases.append(pages)
	while building_atlases.size() > 2:
		building_atlases.pop_front()


## A character packed in one atlas: every frame placed as it stood in its cell; false if missing.
## (The atlas's .json, scripts/pack_cast_atlas.py: `image`, `cell`, `anchor`, `frames[anim][dir][frame] = [x, y, w, h,
## ox, oy]` (the trimmed piece, and where it sat in the cell), `portrait` [x, y, w, h], the 40 x 40 dialogue face.)
static func _load_character_atlas(def: Manifest.CharacterDef) -> bool:
	var path: String = def.atlas
	var file: String = "res://art/" + path
	var data: Variant = JsJson.parse(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else JsJson.FAILED
	if JsJson.failed(data) or not data is Dictionary:
		push_warning("[assets] could not load %s, using placeholder for %s" % [path, def.key])
		return false
	var dir: String = path.substr(0, path.rfind("/") + 1)
	var sheet: Texture2D = Textures.try_load_texture(dir + str(data["image"]))
	if sheet == null:
		push_warning("[assets] could not load %s, using placeholder for %s" % [dir + str(data["image"]), def.key])
		return false
	var frames: Dictionary = data["frames"]
	var idle: Array = frames["idle"] if frames.has("idle") else []
	for anim: String in def.anims:
		var ad: Manifest.AnimDef = def.anims[anim]
		var rows: Variant = frames.get(anim)
		for d: int in Manifest.SHEET_DIRS.size():
			var dir8: String = Manifest.SHEET_DIRS[d]
			for f: int in ad.frames:
				# An anim the atlas lacks shows the idle frames.
				var r: Variant = null
				if rows is Array and d < (rows as Array).size() and rows[d] is Array and f < (rows[d] as Array).size():
					r = rows[d][f]
				if r == null:
					var idle_row: Array = idle[d]
					r = idle_row[f % idle_row.size()]
				var piece: Dictionary = {"x": r[0], "y": r[1], "w": r[2], "h": r[3], "ox": r[4], "oy": r[5]}
				Textures.textures.set_tex(Manifest.texture_name(def.key, anim, dir8, f),
					Textures.trimmed_sub_texture(sheet, piece, def.frame_w, def.frame_h, def.anchor_x, def.anchor_y))
	var portrait: Variant = data.get("portrait")
	if portrait is Array and not (portrait as Array).is_empty():
		Textures.textures.set_tex("%s_portrait" % def.key,
			Textures.sub_texture(sheet, int(portrait[0]), int(portrait[1]), int(portrait[2]), int(portrait[3]), 0, 0))
	return true


static func _load_character_sheet(def: Manifest.CharacterDef) -> bool:
	if def.atlas != "":
		return _load_character_atlas(def)
	var path: String = def.sheet
	var sheet: Texture2D = Textures.try_load_texture(path)
	if sheet == null:
		push_warning("[assets] could not load %s, using placeholder for %s" % [path, def.key])
		return false
	var own: Dictionary[String, String] = def.anim_sheets
	var rows: int = floori(float(sheet.get_height()) / float(def.frame_h))
	var cut: Callable = func(src: Texture2D, anim: String, dir: String, f: int, row: int, col: int) -> void:
		Textures.textures.set_tex(Manifest.texture_name(def.key, anim, dir, f),
			Textures.sub_texture(src, col * def.frame_w, row * def.frame_h, def.frame_w, def.frame_h, def.anchor_x, def.anchor_y))
	var row: int = 0
	for anim: String in def.anims:
		var ad: Manifest.AnimDef = def.anims[anim]
		var own_path: String = own.get(anim, "")
		var own_sheet: Texture2D = Textures.try_load_texture(own_path) if own_path != "" else null
		if own_path != "" and own_sheet == null:
			push_warning("[assets] could not load %s, %s %s shows idle" % [own_path, def.key, anim])
		for d: int in Manifest.SHEET_DIRS.size():
			var dir: String = Manifest.SHEET_DIRS[d]
			for f: int in ad.frames:
				if own_sheet != null:
					cut.call(own_sheet, anim, dir, f, d, f)
				elif own_path == "" and row < rows:
					cut.call(sheet, anim, dir, f, row, f)
				# An anim this sheet predates: the idle frames (idle is always the first anim).
				else:
					cut.call(sheet, anim, dir, f, d, f % 2)
			if own_path == "":
				row += 1
	return true


static func _load_sprite_strip(def: Manifest.SpriteDef) -> bool:
	var strip: Texture2D = Textures.try_load_texture(def.file)
	if strip == null:
		return false
	for v: int in def.variants:
		Textures.textures.set_tex(Manifest.sprite_name(def.key, v),
			Textures.sub_texture(strip, v * def.w, 0, def.w, def.h, def.anchor_x, def.anchor_y))
	return true


# --- Godot only: the baked drawings (godot/art-baked/placeholders/) --------------------------------------------------

## The bake's index: `pages` (the page files), `images` ([page, x, y, w, h] each), `common` (name -> image) and
## `palettes` (key -> {palette: its canonical JSON, names: name -> image}). scripts/godot/bake/placeholders.ts.
const BAKE_DIR: String = "res://art-baked/placeholders/"
static var _bake_pages: Dictionary[int, Texture2D] = {}
static var _bake_warned: Dictionary[String, bool] = {}


## A palette's canonical JSON: object keys sorted by code point at every level, arrays in order, no spaces, the string
## escapes and number text of JSON.stringify (scripts/godot/bake/placeholders.ts, `canonicalJson`).
static func canonical_json(v: Variant) -> String:
	match typeof(v):
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var keys: Array = StableSort.sort(d.keys().map(func(k: Variant) -> String: return str(k)),
				func(a: String, b: String) -> int: return -1 if a < b else (1 if a > b else 0))
			var parts: PackedStringArray = []
			for k: String in keys:
				parts.append(JsJson.quote(k) + ":" + canonical_json(d[k]))
			return "{" + ",".join(parts) + "}"
		TYPE_ARRAY:
			var parts: PackedStringArray = []
			for x: Variant in v:
				parts.append(canonical_json(x))
			return "[" + ",".join(parts) + "]"
	return JsJson.stringify(v)


## The bake's key of a palette: 8 lower-case hex digits of FNV-1a (32 bits) over the UTF-8 bytes of its canonical JSON.
static func palette_key(pal: Dictionary) -> String:
	return _fnv1a_hex(canonical_json(pal))


static func _fnv1a_hex(text: String) -> String:
	var h: int = 0x811c9dc5
	for b: int in text.to_utf8_buffer():
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return "%08x" % h


static func _bake_index() -> Dictionary:
	var index: Variant = JsData.load(BAKE_DIR + "index.json")
	return index if index is Dictionary else {}


static func _bake_page(page: int) -> Texture2D:
	if not _bake_pages.has(page):
		var pages: Array = _bake_index().get("pages", [])
		var t: Variant = ResourceLoader.load(BAKE_DIR + str(pages[page])) if page < pages.size() else null
		_bake_pages[page] = t if t is Texture2D else null
	return _bake_pages[page]


## The drawing the TS makes for `name` (the name it registers), baked: palette-independent (`pal` null) or in the
## palette `pal`. null, with a warning, when the bake lacks it (godot/art-baked/ is committed: the bake is frozen since the switch-over).
static func baked(name: String, pal: Variant = null) -> Textures.Region:
	var index: Dictionary = _bake_index()
	var names: Dictionary = {}
	var where: String = ""
	if pal == null:
		names = index.get("common", {})
	else:
		var canonical: String = canonical_json(pal)
		var key: String = _fnv1a_hex(canonical)
		where = " in palette %s" % key
		var table: Variant = (index.get("palettes", {}) as Dictionary).get(key)
		if table is Dictionary and str(table.get("palette")) == canonical:
			names = table.get("names", {})
	if not names.has(name):
		if not _bake_warned.has(name + where):
			_bake_warned[name + where] = true
			push_warning("[assets] no baked drawing '%s'%s (godot/art-baked/placeholders: a committed bake, frozen since the switch-over)" % [name, where])
		return null
	var im: Array = (index["images"] as Array)[int(names[name])]
	var page: Texture2D = _bake_page(int(im[0]))
	if page == null:
		return null
	return Textures.Region.new(page, int(im[1]), int(im[2]), int(im[3]), int(im[4]))


## Test-only: the module's caches as a fresh start has them (the characters built, the last palette and buildings
## built).
static func reset_for_tests() -> void:
	built_characters = {}
	built_palette = ""
	palette_atlases = []
	built_buildings = ""
	building_atlases = []
