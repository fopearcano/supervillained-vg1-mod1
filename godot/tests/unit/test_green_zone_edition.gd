extends TestCase
## Port of tests/greenZoneEdition.test.ts: the Green Zone test edition (main_green_zone.gd, the presets "Web Green Zone"
## and "Android Green Zone") keeps the story out: its entry never reaches a story file or a story track, and its data
## (godot/src/green_zone_edition.gd over godot/data/green_zone_edition.json, exported from src/greenZoneEdition.ts)
## agrees with the walk's level data and the sprite manifest. Godot's twin of the TS's bundler is the export presets'
## filter (scripts/godot/edition_filter.py writes it): checked here against the data, file by file.
##
## The reach: what a script names (a global class_name, or a `load`/`preload` of a .gd path) is loaded with it, its
## static vars initialized, so the scan follows those from the edition's entry (the TS follows imports). main.gd, the
## main scene's script both editions start from, names no class and loads each entry by its path.

const STORY: Array[String] = [
	"^godot/src/story/",
	"^godot/src/content/campaign/",
	"^godot/src/content/maps/",
	"^godot/src/systems/campaign/",
	"^godot/src/ui/story/",
	"^godot/src/ui/minigames/",
	"^godot/src/ui/screens/story/",
	"^godot/src/core/flow/(flow|story_flow)\\.gd$",
	"^godot/src/core/state/campaign_save\\.gd$",
	"^godot/src/core/audio/(story_music|band_sounds|beat_sounds)\\.gd$",
	"^godot/src/systems/story/(funk_loop|beat_score)\\.gd$",
	"^godot/src/ui/screens/(glossary_scene|glossary_entries|couch_scene)\\.gd$",
	"^godot/src/main_game\\.gd$",
]



# --- the reach ----------------------------------------------------------------------------------------------------

## Every .gd under godot/src: path (godot/src/...) -> its text without comments and string contents (but the loads).
func _sources() -> Dictionary:
	var out: Dictionary = {}
	_walk("res://src", out)
	return out


func _walk(dir: String, out: Dictionary) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var p: String = dir.path_join(f)
			out[p.replace("res://", "godot/")] = FileAccess.get_file_as_string(p)
	for d: String in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(d), out)


## class_name -> its file.
func _classes(sources: Dictionary) -> Dictionary:
	var re: RegEx = RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	var out: Dictionary = {}
	for p: String in sources:
		var m: RegExMatch = re.search(sources[p])
		if m != null:
			out[m.get_string(1)] = p
	return out


## The files a script names: the classes it mentions in code (comments and strings left out) and the .gd paths it loads.
func _deps(path: String, sources: Dictionary, classes: Dictionary) -> Array[String]:
	var text: String = sources[path]
	# A `load(...)` or `preload(...)` whose argument holds a literal .gd path (main.gd's two entries); the runners'
	# table (Runner.RUNNERS), loaded by a path held in a variable, only when a runner runs, is not followed.
	var loads: RegEx = RegEx.create_from_string("\\b(?:load|preload)\\(([^()]*)\\)")
	var gd_path: RegEx = RegEx.create_from_string("\"(res://[^\"]+\\.gd)\"")
	var out: Array[String] = []
	for m: RegExMatch in loads.search_all(text):
		for q: RegExMatch in gd_path.search_all(m.get_string(1)):
			out.append(q.get_string(1).replace("res://", "godot/"))
	var code: String = RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"").sub(
		RegEx.create_from_string("#[^\\n]*").sub(text, "", true), "\"\"", true)
	for m: RegExMatch in RegEx.create_from_string("\\b([A-Z]\\w+)\\b").search_all(code):
		var c: String = m.get_string(1)
		if classes.has(c) and classes[c] != path and not out.has(classes[c]):
			out.append(classes[c])
	return out


func _reachable(entry: String) -> Array[String]:
	var sources: Dictionary = _sources()
	var classes: Dictionary = _classes(sources)
	var seen: Dictionary = {}
	var stack: Array[String] = [entry]
	while not stack.is_empty():
		var p: String = stack.pop_back()
		if seen.has(p) or not sources.has(p):
			continue
		seen[p] = true
		stack.append_array(_deps(p, sources, classes))
	var out: Array[String] = []
	out.assign(seen.keys())
	out.sort()
	return out


func _story_of(files: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for f: String in files:
		for re: String in STORY:
			if RegEx.create_from_string(re).search(f) != null:
				out.append(f)
				break
	return out


func test_reaches_the_walk_and_none_of_the_story() -> void:
	var modules: Array[String] = _reachable("godot/src/main_green_zone.gd")
	check(modules.has("godot/src/core/flow/green_zone_flow.gd"), "the edition reaches its flow")
	check(modules.has("godot/src/core/flow/green_zone/green_zone_scene.gd"), "the edition reaches the walk")
	check_eq(_story_of(modules), [] as Array[String], "no story file")
	# The same walk from the full game's entry does find the story (the check can see it; the story is ported from phase
	# 07 on: the TS's count, over 50, comes with it).
	var full: Array[String] = _reachable("godot/src/main_game.gd")
	check(_story_of(full).size() > 0, "the full game reaches the story (%d files)" % _story_of(full).size())
	check(full.has("godot/src/core/audio/story_music.gd") or full.has("godot/src/automation/debug_menu.gd"),
		"the full game reaches the story's music")
	# Every level track in godot/art/music (levels 2 to 8) is the full game's (the .import files beside them apart).
	var tracks: Array[String] = []
	for f: String in DirAccess.get_files_at("res://art/music"):
		if f.begins_with("Level-") and f.ends_with(".mp3"):
			tracks.append(f)
	check_eq(tracks.size(), 7, "seven level tracks")
	for f: String in tracks:
		check(StoryMusic.STORY_MUSIC_FILES.values().has("res://art/music/" + f), "%s is a story track" % f)
	# main.gd, which both editions start from, names no class of either entry: it loads each by its path (and names
	# WalkFlow, the base both flows share).
	var main_text: String = FileAccess.get_file_as_string("res://src/main.gd")
	var sources: Dictionary = _sources()
	var named: Array[String] = _deps("godot/src/main.gd", sources, _classes(sources))
	check(named.has("godot/src/main_green_zone.gd") and named.has("godot/src/main_game.gd"), "main.gd loads both entries")
	var by_name: Array[String] = []
	var classes: Dictionary = _classes(sources)
	for c: String in classes:
		if RegEx.create_from_string("\\b%s\\b" % c).search(RegEx.create_from_string("#[^\\n]*").sub(main_text, "", true)) != null:
			by_name.append(classes[c])
	for p: String in by_name:
		check(not p in ["godot/src/main_game.gd", "godot/src/main_green_zone.gd", "godot/src/core/flow/flow.gd",
			"godot/src/core/flow/green_zone_flow.gd"] and not p.begins_with("godot/src/automation/debug"),
			"main.gd names no entry, flow of its own nor the DEBUG menu (%s)" % p)
	check(main_text.contains("Edition.is_greenzone()"), "the edition switch")


func test_imports_only_the_title_and_walk_music_never_a_story_track() -> void:
	var music: Array = _walk_music()
	music.sort()
	check_eq(music, ["res://art/music/greenzone-music.mp3", "res://art/music/intro-music.mp3"], "the walk's music")
	var modules: Array[String] = _reachable("godot/src/main_green_zone.gd")
	check(not modules.has("godot/src/core/audio/story_music.gd"), "no story track table")


## The base music table the AudioEngine loads (core/audio/files.gd, MUSIC_FILES), its paths.
static func _walk_music() -> Array:
	return Files.MUSIC_FILES.values()


# --- the data ------------------------------------------------------------------------------------------------------

func test_builds_the_walk_cast_at_boot() -> void:
	var band: Array = Levels.LEVEL_1["events"]["ambush"]["band"]
	var want: Dictionary = {"zampano": true, "cat": true, "bagnaskiz": true}
	for b: String in band:
		want[b] = true
	var got: Dictionary = {}
	for k: String in GreenZoneEdition.WALK_CHARACTERS:
		got[k] = true
	var a: Array = got.keys()
	var b2: Array = want.keys()
	a.sort()
	b2.sort()
	check_eq(a, b2, "the walk's cast: Zampano, the cats, Bagnaskiz and his band")


func test_ships_exactly_the_walk_cast_pickups_and_run_icon_and_every_file_exists() -> void:
	var sheets: Dictionary = {}
	for key: String in GreenZoneEdition.WALK_CHARACTERS:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS.get(key)
		check(def != null, key)
		if def == null:
			continue
		if def.sheet != "":
			sheets[def.sheet] = true
		for v: String in def.anim_sheets.values():
			if v != "":
				sheets[v] = true
	var SPR: Dictionary = Manifest.SPRITES
	for k: String in ["treat", "ball", "poop", "coin"]:
		sheets[(SPR[k] as Manifest.SpriteDef).file] = true
	sheets[Manifest.RUN_ICON] = true
	var sprites: Dictionary = {}
	for f: String in GreenZoneEdition.EDITION_FILES:
		if f.begins_with("sprites/"):
			sprites[f] = true
	var a: Array = sprites.keys()
	var b: Array = sheets.keys()
	a.sort()
	b.sort()
	check_eq(a, b, "the sprites shipped")
	for f: String in GreenZoneEdition.EDITION_FILES:
		check(FileAccess.file_exists("res://art/" + f), "godot/art/%s" % f)


func test_requests_no_sprite_strip_it_does_not_ship() -> void:
	check(not GreenZoneEdition.EDITION_BOOT.story_strips, "the story's strips are drawn in code")
	var story: Dictionary = {}
	for k: String in Manifest.STORY_ITEM_KEYS:
		story[k] = true
	for k: String in Manifest.BAND_STRIP_KEYS:
		story[k] = true
	var with_file: int = 0
	var unshipped: Array[String] = []
	for d: Manifest.SpriteDef in Manifest.SPRITES.values():
		if d.file == "":
			continue
		with_file += 1
		if not story.has(d.key) and not GreenZoneEdition.EDITION_FILES.has(d.file):
			unshipped.append("%s: %s" % [d.key, d.file])
	check(with_file > 0, "sprites with a file")
	check_eq(unshipped, [] as Array[String], "every strip it asks for is shipped")
	# And the edition's boot builds only the walk's cast.
	check_eq(GreenZoneEdition.EDITION_BOOT.characters, GreenZoneEdition.WALK_CHARACTERS, "the boot's characters")


func test_fits_its_tag_under_the_title_on_every_screen_width() -> void:
	var widths: Dictionary = {}
	for css: int in range(271, 1401):
		for dpr: float in [1.0, 1.5, 2.0, 2.625, 3.0]:
			for h: float in [css * 2.0, 360.0, 640.0]:
				widths[Display.compute_viewport(css, h, dpr).width] = true
	var narrowest: float = INF
	for w: float in widths:
		narrowest = minf(narrowest, w)
	check_eq(narrowest, 192.0, "the narrowest view")
	var tags: Array[String] = GreenZoneEdition.EDITION_TAGS
	for w: float in widths:
		var fit: Dictionary = Format.fit_line(tags, w - 4, 8, 1)
		var text: String = fit["text"]
		var spacing: float = fit["letter_spacing"]
		check(text.length() * (8 + spacing) - spacing <= w - 4, "width %s: %s" % [JsNumber.to_str(w), text])
	check_eq(Format.fit_line(tags, 216 - 4, 8, 1), {"text": "TEST: THE GREEN ZONE", "letter_spacing": 1.0}, "216 px")
	check_eq(Format.fit_line(tags, 170 - 4, 8, 1), {"text": "TEST: THE GREEN ZONE", "letter_spacing": 0.0}, "170 px")
	check_eq(Format.fit_line(tags, 160 - 4, 8, 1), {"text": "TEST: GREEN ZONE", "letter_spacing": 1.0}, "160 px")
	check_eq(Format.fit_line(tags, 135 - 4, 8, 1), {"text": "TEST: GREEN ZONE", "letter_spacing": 0.0}, "135 px")


func test_draws_the_walk_from_the_zones_it_ships_in_both_art_banks() -> void:
	check_eq(GreenZoneEdition.EDITION_ZONES, [String(Levels.LEVEL_1["palette"]["environment"])] as Array[String], "the zone")
	for bank: String in GreenZoneEdition.EDITION_BANKS:
		var manifest: Variant = JsJson.parse(FileAccess.get_file_as_string("res://art/%s/manifest.json" % bank))
		check(manifest is Dictionary, "godot/art/%s/manifest.json" % bank)
		if not manifest is Dictionary:
			continue
		for id: String in GreenZoneEdition.EDITION_ZONES:
			var zone: Variant = (manifest["zones"] as Dictionary).get(id)
			check(zone != null, "%s/%s" % [bank, id])
			if zone != null:
				check(FileAccess.file_exists("res://art/%s/%s" % [bank, zone["image"]]), "%s/%s's image" % [bank, id])


func test_cuts_each_bank_down_to_its_zones_and_ships_every_file_it_names() -> void:
	for bank: String in GreenZoneEdition.EDITION_BANKS:
		var full: Dictionary = JsJson.parse(FileAccess.get_file_as_string("res://art/%s/manifest.json" % bank))
		var cut: GreenZoneEdition.EditionBank = GreenZoneEdition.edition_bank(full)
		var m: Dictionary = cut.manifest
		check_eq(m["zones"].keys(), GreenZoneEdition.EDITION_ZONES, bank)
		check(not m.has("floorDesigns"), "%s: no floor designs" % bank)
		for lookup: Variant in (m["chapterThemes"] as Dictionary).values():
			for id: Variant in (lookup as Dictionary).values():
				check(GreenZoneEdition.EDITION_ZONES.has(String(id)), "%s: %s" % [bank, id])
		check_eq(JsJson.stringify(m.get("landmarks")), JsJson.stringify(full.get("landmarks")), "%s: the thresholds' drawings" % bank)
		if full.get("landmarks") != null:
			check(cut.files.has(String(full["landmarks"]["image"])), "%s ships its landmarks' atlas" % bank)
		for f: String in cut.files:
			check(FileAccess.file_exists("res://art/%s/%s" % [bank, f]), "%s/%s" % [bank, f])
		# The cut the edition reads (godot/data/edition/, npm run tools-data; the TS's editionBank, as vite.config.ts
		# wrote it, until the switch-over): the same.
		var dumped: Dictionary = JsData.load("res://data/edition/%s.json" % bank.replace("-", "_"))
		check_eq(String(dumped["manifest"]), JsJson.stringify(m), "%s: the TS's cut manifest, byte for byte" % bank)
		var files: Array = dumped["files"]
		check_eq(files, Array(cut.files), "%s: the TS's files" % bank)
	# A bank with delivered thresholds: the edition lists them and ships their atlas.
	var zone: Dictionary = {"image": "z.png", "terrain": "z-terrain.png"}
	var with_landmarks: GreenZoneEdition.EditionBank = GreenZoneEdition.edition_bank({"version": 1.0,
		"zones": {"ch01_greenzone": zone, "other": {"image": "o.png"}}, "landmarks": {"image": "landmarks.png"}})
	check_eq(with_landmarks.files, ["z.png", "z-terrain.png", "landmarks.png"] as Array[String], "the files")
	check_eq(with_landmarks.manifest.keys(), ["version", "chapterThemes", "themeFallbacks", "zones", "landmarks"], "the keys")
	# A zone the manifest lacks: the TS throws.
	expect_errors(1, func() -> void:
		check(GreenZoneEdition.edition_bank({"version": 1.0, "zones": {}}) == null, "no zone: null"))


# --- the presets (Godot-only: the TS's bundler is the presets' filter) ------------------------------------------------

## The preset named `preset_name` as key -> value (its options too), from godot/export_presets.cfg.
func _preset(preset_name: String) -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg")
	for section: String in cfg.get_sections():
		if section.ends_with(".options"):
			continue
		if cfg.get_value(section, "name", "") == preset_name:
			var out: Dictionary = {}
			for k: String in cfg.get_section_keys(section):
				out[k] = cfg.get_value(section, k)
			for k: String in cfg.get_section_keys(section + ".options"):
				out[k] = cfg.get_value(section + ".options", k)
			return out
	return {}


## Whether a res:// path (without the prefix) is left out by an exclude filter (Godot's: comma-separated globs).
static func _excluded(path: String, filters: PackedStringArray) -> bool:
	for f: String in filters:
		if path.matchn(f):
			return true
	return false


func test_the_edition_presets_carry_the_feature_ids_and_names() -> void:
	var web: Dictionary = _preset("Web Green Zone")
	var android: Dictionary = _preset("Android Green Zone")
	check(not web.is_empty() and not android.is_empty(), "both presets")
	for p: Dictionary in [web, android]:
		check_eq(p.get("custom_features"), "greenzone", "the feature greenzone")
		check_eq(p.get("export_filter"), "all_resources", "every resource, minus the filter")
	check_eq(android.get("package/unique_name"), "com.zampano.supervillained.greenzone", "the edition's id (the TS edition app's)")
	check_eq(android.get("package/name"), "SV GREEN ZONE TEST", "the edition's name (the TS edition app's)")
	check_eq(android.get("export_path"), "../build/apk/SUPERVILLAINED-greenzone-debug.apk", "its APK")
	check_eq(web.get("export_path"), "../build/web-greenzone/index.html", "its web build")
	var full: Dictionary = _preset("Android")
	check_eq(full.get("package/unique_name"), "com.zampano.supervillained", "the full game's id (the TS app's)")
	check_eq(full.get("package/name"), "SUPERVILLAINED: CRUSADER", "the full game's name (the TS app's)")
	check_eq(android.get("version/code"), full.get("version/code"), "one version for both apps")
	check_eq(web.get("exclude_filter"), android.get("exclude_filter"), "the same filter in both")


func test_the_edition_filter_ships_what_the_ts_edition_ships() -> void:
	var filters: PackedStringArray = PackedStringArray()
	for f: String in String(_preset("Android Green Zone").get("exclude_filter", "")).split(","):
		filters.append(f.strip_edges())
	check(filters.has("tests/*") and filters.has("tools/*"), "the presets' own exclusions")
	# The sprites: exactly the edition's.
	var sprites: Array[String] = []
	_list_files("res://art/sprites", "sprites", sprites)
	check(sprites.size() > 50, "the sprites synced (%d)" % sprites.size())
	for s: String in sprites:
		var shipped: bool = GreenZoneEdition.EDITION_FILES.has(s)
		check_eq(not _excluded("art/" + s, filters), shipped, "%s %s" % [s, "shipped" if shipped else "left out"])
	# Each bank: the files its cut manifest names; never its own manifest (the edition reads the cut one).
	for bank: String in GreenZoneEdition.EDITION_BANKS:
		var keep: Array = JsData.load("res://data/edition/%s.json" % bank.replace("-", "_"))["files"]
		var files: Array[String] = []
		_list_files("res://art/" + bank, "", files)
		for f: String in files:
			check_eq(not _excluded("art/%s/%s" % [bank, f], filters), keep.has(f), "%s/%s" % [bank, f])
	# The music: the title's and the walk's only; the sounds and the title's art whole; no mini-game art.
	var music: Array[String] = []
	_list_files("res://art/music", "music", music)
	for m: String in music:
		var walk: bool = Files.MUSIC_FILES.values().has("res://art/" + m)
		check_eq(not _excluded("art/" + m, filters), walk, m)
	for t: String in StoryMusic.STORY_MUSIC_FILES.values():
		check(_excluded(t.trim_prefix("res://"), filters), "%s left out" % t)
	for s: String in Files.SOUND_FILES.values():
		check(not _excluded(s.trim_prefix("res://"), filters), "%s shipped" % s)
	check(not _excluded("art/title/frames/000.png", filters) and not _excluded("art/title/frames.json", filters), "the title")
	var minis: Array[String] = []
	_list_files("res://art/minigame-art", "minigame-art", minis)
	check(minis.size() > 0, "the mini-games' art synced")
	for f: String in minis:
		check(_excluded("art/" + f, filters), "%s left out" % f)
	# The story's baked sounds, stages, plans and themes left out; the walk's data kept.
	for k: String in BandSounds.BAND_SOUNDS:
		check(_excluded("art-baked/audio/%s.wav" % k, filters), "%s left out" % k)
	for k: String in BeatSounds.BEAT_SOUNDS:
		check(_excluded("art-baked/audio/%s.wav" % k, filters), "%s left out" % k)
	check(not _excluded("art-baked/audio/click.wav", filters) and not _excluded("art-baked/audio/glitch.wav", filters),
		"the base sounds shipped")
	check(_excluded("data/maps/city.json", filters) and _excluded("data/themes.json", filters)
		and _excluded("data/plans/venice.json", filters), "the story's stages left out")
	for d: String in ["data/levels/level1.json", "data/manifest.json", "data/green_zone_edition.json",
			"data/edition/environment_ink.json", "data/brief_art.json"]:
		check(not _excluded(d, filters), "%s shipped" % d)


## Every file under `dir` (recursively), as `prefix/<relative path>`, .import files left out.
static func _list_files(dir: String, prefix: String, out: Array[String]) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".import"):
			continue
		out.append(f if prefix == "" else prefix.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		_list_files(dir.path_join(d), d if prefix == "" else prefix.path_join(d), out)
