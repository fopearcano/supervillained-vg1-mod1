## New, no TS twin: the texture registry the builds leave (godot/src/core/assets/build.gd, environment.gd,
## environment_landmarks.gd, textures.gd) against the TS's, name by name. The fixtures
## (godot/tests/fixtures/assets/registry_*.json, scripts/godot/dump/assets.dump.ts over scripts/godot/bake/placeholders.ts)
## record what the real TS builds registered in the booted game: each name's file (a delivered PNG under res://art/, or a
## baked page under res://art-baked/placeholders/), region, anchor and trim; `registry_index` says what each is (the
## casts, the palettes with their canonical JSON and the chapter:theme uses, the level and building builds per bank).
## Each build runs here from a clean state (the registry emptied, the module caches reset, the bank loaded) and must
## register the same set of names, each with `Tex.describe()` equal to the case. The palettes are made by
## EnvironmentArt.palette_for_chapter for the uses the index names (which checks palette_for_chapter and the palette
## key too). A building case "block" is the labelled block, drawn at run time (building_art.gd): checked by its size
## and anchor. Last, boot.gd's call (the chosen bank) leaves every frame the sprite viewer shows.
extends TestCase

const INDEX: String = "assets/registry_index"

var _index: Dictionary = {}
var _themes: Dictionary = {}
var _level1_palette: Dictionary = {}

func _init() -> void:
	_index = Fixtures.load(INDEX)
	_themes = JsData.load("res://data/themes.json")["THEMES"]
	_level1_palette = JsData.load("res://data/levels/level1.json")["LEVEL_1"]["palette"]

## A clean state: the registry emptied, the build caches reset (the environment banks are kept, as a game keeps
## them; `fresh_banks` resets them too).
func _clean(fresh_banks: bool = false) -> void:
	Textures.textures.map.clear()
	Textures.textures.warned.clear()
	Build.reset_for_tests()
	if fresh_banks:
		EnvironmentArt.reset_for_tests()

## The registered names, sorted.
func _registered() -> Array:
	return _sorted(Textures.textures.map.keys())

func _sorted(a: Array) -> Array:
	return StableSort.sort(a.duplicate(), func(x: String, y: String) -> int: return -1 if x < y else (1 if x > y else 0))

## A Tex's description and a case, element by element (the case's numbers are JSON floats).
func _same(got: Array, want: Array) -> bool:
	if got.size() != want.size() or str(got[0]) != str(want[0]):
		return false
	for k: int in range(1, got.size()):
		if float(got[k]) != float(want[k]):
			return false
	return true

## Every name of `cases` registered as the case says, and (with `exact`) no other name.
func _compare(what: String, cases: Dictionary, exact: bool = true) -> void:
	var bad: Array[String] = []
	for name: String in cases:
		if not Textures.textures.map.has(name):
			bad.append("%s: '%s' not registered" % [what, name])
			continue
		var got: Array = Textures.textures.map[name].describe()
		if not _same(got, cases[name]):
			bad.append("%s: '%s' is %s, the TS's %s" % [what, name, str(got), str(cases[name])])
	if exact:
		for name: String in Textures.textures.map:
			if not cases.has(name):
				bad.append("%s: '%s' registered, not by the TS" % [what, name])
	for b: String in bad.slice(0, 20):
		check(false, b)
	if bad.size() > 20:
		check(false, "%s: ... and %d more" % [what, bad.size() - 20])

## The palette a use names ("current 3:venice", "new 1:greenzone (LEVEL_1)"), made in that use's bank.
func _palette_of(use: String) -> Dictionary:
	var parts: PackedStringArray = use.split(" ")
	var bank: String = parts[0]
	var ct: PackedStringArray = parts[1].split(":")
	EnvironmentArt.preload_environment_art(bank)
	var fallback: Dictionary = _level1_palette if use.ends_with("(LEVEL_1)") else _themes[ct[1]]
	return EnvironmentArt.palette_for_chapter(float(ct[0]), ct[1], fallback)

## The first use of a palette key in a bank.
func _first_use(key: String, bank: String) -> String:
	for use: String in _index["palettes"][key]["uses"]:
		if use.begins_with(bank + " "):
			return use
	return ""

# --- the palettes ---------------------------------------------------------------------------------------------------

func test_every_use_makes_the_palette_and_key_the_ts_made() -> void:
	_clean(true)
	var palettes: Dictionary = _index["palettes"]
	check(palettes.size() > 0, "palettes in the index")
	for key: String in palettes:
		for use: String in palettes[key]["uses"]:
			var pal: Dictionary = _palette_of(use)
			check_eq(Build.canonical_json(pal), palettes[key]["palette"], use)
			check_eq(Build.palette_key(pal), key, use)
	check_eq(EnvironmentArt.environment_diagnostics()["warnings"], [])

# --- the boot -------------------------------------------------------------------------------------------------------

## The names a character can register (each anim x direction x frame, its face): the cast fixtures' names.
func _cast_cases() -> Dictionary:
	var out: Dictionary = {}
	var casts: Dictionary = _index["casts"]
	for key: String in casts:
		var cases: Dictionary = Fixtures.load("assets/" + str(casts[key]))
		for name: String in cases:
			out[name] = cases[name]
	return out

func test_the_boot_registers_the_ts_names_in_both_banks() -> void:
	var boot: Dictionary = Fixtures.load("assets/registry_boot")
	var all: Dictionary = _cast_cases()
	for name: String in boot:
		all[name] = boot[name]
	for bank: String in ["current", "new"]:
		_clean(true)
		Build.build_global_textures(bank)
		_compare("boot (%s)" % bank, all)
	check_eq(EnvironmentArt.environment_diagnostics()["warnings"], [])

func test_each_character_registers_the_ts_names() -> void:
	_clean(true)
	EnvironmentArt.preload_environment_art("current")
	var casts: Dictionary = _index["casts"]
	for key: String in casts:
		Textures.textures.map.clear()
		Build.reset_for_tests()
		Build.ensure_characters([key])
		_compare("ensure_characters(['%s'])" % key, Fixtures.load("assets/" + str(casts[key])))

func test_the_green_zone_edition_boot_registers_the_ts_names() -> void:
	var edition: Dictionary = JsData.load("res://data/green_zone_edition.json")["EDITION_BOOT"]
	var cases: Dictionary = Fixtures.load("assets/registry_boot_greenzone")
	var cast: Dictionary = _cast_cases()
	var keys: Array = edition["characters"]
	# The edition's characters: their cast fixtures' names (only theirs).
	var casts: Dictionary = _index["casts"]
	for key: String in keys:
		var own: Dictionary = Fixtures.load("assets/" + str(casts[key]))
		for name: String in own:
			cases[name] = own[name]
	check(cast.size() > cases.size(), "the edition builds fewer characters")
	for bank: String in ["current", "new"]:
		_clean(true)
		Build.build_global_textures(bank, Build.BootArt.from_data(edition))
		_compare("edition boot (%s)" % bank, cases)

# --- the level textures -----------------------------------------------------------------------------------------------

func test_each_palette_builds_the_ts_level_textures() -> void:
	_clean(true)
	var levels: Dictionary = _index["levels"]
	var n: int = 0
	for bank: String in levels:
		for key: String in levels[bank]:
			_clean()
			var use: String = _first_use(key, bank)
			check(use != "", "%s %s: a use" % [bank, key])
			var pal: Dictionary = _palette_of(use)
			check_eq(Build.palette_key(pal), key, use)
			Build.build_level_textures(pal)
			_compare("%s %s (%s)" % [bank, key, use], Fixtures.load("assets/registry_%s_%s" % [bank, key]))
			n += 1
	check_eq(n, 30)
	check_eq(EnvironmentArt.environment_diagnostics()["warnings"], [])

func test_a_palette_built_twice_in_a_row_builds_once() -> void:
	_clean(true)
	var pal: Dictionary = _palette_of("current 1:greenzone (LEVEL_1)")
	Build.build_level_textures(pal)
	Textures.textures.map.clear()
	Build.build_level_textures(pal)
	check_eq(Textures.textures.map.size(), 0)
	# The other bank: the same palette is other art.
	EnvironmentArt.preload_environment_art("new")
	Build.build_level_textures(pal)
	check(Textures.textures.map.size() > 0, "built again in the other bank")
	EnvironmentArt.preload_environment_art("current")

# --- the buildings ----------------------------------------------------------------------------------------------------

func test_each_zone_builds_the_ts_building_textures() -> void:
	_clean(true)
	var buildings: Dictionary = _index["buildings"]
	var font: PixelFont = PixelFont.pixel_font()
	for bank: String in buildings:
		EnvironmentArt.preload_environment_art(bank)
		for zone: String in buildings[bank]:
			_clean()
			var kinds: Array[String] = []
			for kind: String in Buildings.BUILDINGS:
				if Buildings.BUILDINGS[kind].zone == zone:
					kinds.append(kind)
			Build.build_building_textures(_level1_palette, kinds)
			var cases: Dictionary = Fixtures.load("assets/registry_%s_buildings_%s" % [bank, zone])
			var delivered: Dictionary = {}
			for name: String in cases:
				if cases[name] is Array:
					delivered[name] = cases[name]
			_compare("%s %s" % [bank, zone], delivered, false)
			check_eq(_registered(), _sorted(cases.keys()), "%s %s: the names" % [bank, zone])
			for name: String in cases:
				if cases[name] is Array:
					continue
				check_eq(cases[name], "block", name)
				var tex: Textures.Tex = Textures.textures.map.get(name)
				if tex == null:
					continue
				var kind: String = name.trim_prefix("building_")
				var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
				var block: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def, font)
				check_eq(tex.path(), "", "%s: drawn at run time" % name)
				check_eq([tex.width(), tex.height(), tex.anchor_x, tex.anchor_y],
					[float(block.w), float(block.h), def.a * 16, float(block.h)], name)
				check(tex.region.image().get_data() == block.to_image().get_data(), "%s: the block's pixels" % name)
	EnvironmentArt.preload_environment_art("current")

# --- what the sprite viewer shows after the boot --------------------------------------------------------------------

func test_the_boot_leaves_every_frame_of_the_sprite_viewer() -> void:
	_clean(true)
	# What boot.gd builds: the bank of this visit (OPTIONS > ART, ?art=).
	Build.build_global_textures(EnvironmentArt.chosen_art_bank(false, ""))
	var lacking: Array[String] = []
	for key: String in Manifest.CHARACTERS:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		for anim: String in def.anims:
			for dir: String in SpriteViewerScene.SPRITE_VIEW_DIRS:
				for f: int in def.anims[anim].frames:
					var name: String = Manifest.texture_name(key, anim, dir, f)
					if not Textures.textures.has(name):
						lacking.append(name)
	check_eq(lacking.slice(0, 10), [], "%d frames missing" % lacking.size())
	check_eq(Textures.textures.missing(), PackedStringArray())
