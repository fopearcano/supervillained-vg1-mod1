## New, no TS twin: the smoke runner (`--runner=smoke [--group=<name>]`, headless: scripts/godot/smoke.sh), the Godot
## side of scripts/story-smoke.mjs: each group plays part of the game through the input (Input.trigger and steps) and
## checks what the scenes and the saved data show; a group fails on a failed check, on an error logged (Runner) and on
## a missing texture. `--group` runs one group; without it every group runs, one after the other in one game. Phase 02
## has `menus-basic` and `debug-menu`; phase 03 `textures` (every build of the texture registry: both art banks, every
## palette and every map's buildings), `sprites` (DEBUG > SPRITES: the sprite viewer of every character) and `sounds`
## (DEBUG > SOUNDS: every effect and track played, on an unlocked engine of its own: the game's stays locked); phase 04
## `stages` (DEBUG > STAGES: every stage walked in both art banks and each WORLD look); phase 05 `walk` (the TS smoke's
## walk checks: the band's ambush, Bagnaskiz's attack, the bark-back); later phases add the TS smoke's other groups
## (menus and progress 09, trick, toll, band, kit 10, keys 11-12, the rest 15).
##
## Phase 07, the story's sub-levels: `--story=<id>` (`npm run godot:smoke -- <id>...`: scripts/godot/smoke.sh runs one
## for each id) plays that sub-level as scripts/story-smoke.mjs plays each one (`play_skipping`: `debugPlay`, then every
## few frames `debugSkip()` until the sub-level is no longer on top), failing on a logged error (a missing marker, an
## unknown actor, `checkSpot`'s error...), a missing texture, the 400 skips reached, or a script that never got to its
## end; with `--auto=1` (and `--skill`, `--ending`, `--choice`, as the TS's `?auto=1&skill=...`) the autopilot plays it to
## its end instead (`play_auto`: the playtest's batches of 600 steps; failing as above, or when it has not ended after
## the playtest's time cap, `--max` seconds of the scene's clock, 420 by default). The sub-levels are those of the ported
## chapters (Sv.story_ids); `UI` is DEBUG > STORY UI's development sub-level (StoryPlay.debug_play). The group
## `story-ui` (in every full run, so in `npm run godot:verify`) proves both ways on that sub-level, and DEBUG > PLAY
## SCENE's list.
class_name Smoke
extends Runner

## The groups: name -> the method that plays it.
const GROUPS: Dictionary[String, String] = {
	"menus-basic": "group_menus_basic",
	"debug-menu": "group_debug_menu",
	"textures": "group_textures",
	"sprites": "group_sprites",
	"sounds": "group_sounds",
	"stages": "group_stages",
	"walk": "group_walk",
	"menus-walk": "group_menus_walk",
	"story-ui": "group_story_ui",
}

## The groups the Green Zone test edition plays (`--edition=greenzone`: no DEBUG menu, no story; the whole run plays
## these without `--group`).
const EDITION_GROUPS: Array[String] = ["menus-walk", "walk"]

## The `stages` group: the WORLD looks each stage is walked in, and how many steps (WalkRunner.WALK_INPUT's 600 in each:
## the 204 walks take about 85 s headless, well under the 3 minutes past which the curved looks would walk fewer).
const STAGE_LOOKS: Dictionary[String, int] = {"flat": 600, "curved": 600, "globe": 600}
## The art banks each stage is built in (the default first).
const STAGE_BANKS: Array[String] = ["new", "current"]


func run() -> bool:
	if args.story != "":
		return run_story(args.story)
	var names: Array[String] = []
	var edition: bool = Edition.is_greenzone()
	if args.group != "":
		if not GROUPS.has(args.group):
			return fail("smoke: no group \"%s\" (%s)" % [args.group, ", ".join(GROUPS.keys())])
		if edition and not EDITION_GROUPS.has(args.group):
			return fail("smoke: the group \"%s\" is not the edition's (%s)" % [args.group, ", ".join(EDITION_GROUPS)])
		names.append(args.group)
	elif edition:
		names.assign(EDITION_GROUPS)
	else:
		names.assign(GROUPS.keys())
	var ok: bool = true
	for g: String in names:
		print("smoke %s" % g)
		var before: int = failures.size()
		var missing_before: PackedStringArray = missing_textures()
		var played: bool = await Callable(self, GROUPS[g]).call()
		# The names asked for and missing during this group (an earlier group's are its own failure).
		var missing: PackedStringArray = PackedStringArray()
		for name: String in missing_textures():
			if not missing_before.has(name):
				missing.append(name)
		check(missing.is_empty(), "no texture missing (%s)" % (_first(missing) if not missing.is_empty() else "none"))
		var group_ok: bool = played and failures.size() == before
		print("smoke %s: %s" % [g, "ok" if group_ok else "FAILED"])
		ok = ok and group_ok
	return ok


## The textures asked for and not found (the TS smoke fails on a "missing texture" console line): the registry's
## misses (core/assets/textures.gd, the names `get_tex` warned about).
func missing_textures() -> PackedStringArray:
	return Textures.textures.missing()


## The first SHOWN names of a list, and how many more (a failure line stays readable).
const SHOWN: int = 12


static func _first(names: PackedStringArray) -> String:
	var out: String = ", ".join(names.slice(0, SHOWN))
	if names.size() > SHOWN:
		out += " ... and %d more" % (names.size() - SHOWN)
	return out


## Moves a menu's selection to row `k` with the arrows ("down" or "up", 6 steps each), as a player would.
func select_row(menu: Object, k: int) -> void:
	var at: Variant = menu.get("selected")
	var from: int = int(at) if at is int or at is float else 0
	while from < k:
		press("down", 6)
		from += 1
	while from > k:
		press("up", 6)
		from -= 1


## The title's OPTIONS (phase 02's acceptance check, from the title since phase 06; story-smoke.mjs's other menu checks
## come in 09): OPTIONS opens from the title, SOUND and TEXT change by the keys' actions (rows found by their labels),
## Back (the action `back`, Escape's) closes OPTIONS and shows the title again, and the saved settings hold the new
## values. Needs the full game's title (kind "TitleScene", with `actions["options"]`) as the boot scene, and the story's
## TEXT row in its OPTIONS.
func group_menus_basic() -> bool:
	step(30)
	if not check(top_kind() == "TitleScene", "the game boots on the title (%s)" % top_kind()):
		return false
	var was_muted: bool = game.settings.muted
	var was_speed: String = game.settings.text_speed
	var open_options: Callable = top_action("options")
	if not check(open_options.is_valid(), "the title has actions[\"options\"]"):
		return false
	open_options.call()
	step(60)
	if not check(top_kind() == "OptionsScene", "OPTIONS opens (%s)" % top_kind()):
		return false
	var menu: Object = top_menu()
	var labels: PackedStringArray = row_labels(menu)
	var sound_row: int = row_index(menu, "SOUND:", true)
	var text_row: int = row_index(menu, "TEXT:", true)
	if not check(sound_row >= 0 and text_row >= 0, "OPTIONS has a SOUND and a TEXT row (%s)" % ", ".join(labels)):
		return false
	# SOUND: ON <-> OFF.
	select_row(menu, sound_row)
	press("confirm", 12)
	var sound_label: String = row_labels(menu)[sound_row]
	check(sound_label == ("SOUND: ON" if was_muted else "SOUND: OFF"), "SOUND turns %s (%s)" % ["on" if was_muted else "off", sound_label])
	# TEXT: the next speed (slow, normal, fast, instant).
	select_row(menu, text_row)
	press("confirm", 12)
	var want_speed: String = Settings.next_text_speed(was_speed)
	var text_label: String = row_labels(menu)[text_row]
	check(text_label.to_upper() == ("TEXT: " + want_speed).to_upper(), "TEXT turns to %s (%s)" % [want_speed, text_label])
	# Back closes OPTIONS and shows the title again.
	press("back", 60)
	check(title_shown(), "Back closes OPTIONS and shows the title again (%s)" % top_kind())
	# The settings were saved at once (Game.update_settings), with the TS's keys.
	check(game.settings.muted == (not was_muted) and game.settings.text_speed == want_speed,
		"the game's settings changed (muted %s, text %s)" % [game.settings.muted, game.settings.text_speed])
	var saved: Variant = Storage.get_value("settings", null)
	var saved_ok: bool = saved is Dictionary and (saved as Dictionary).get("muted") == (not was_muted) \
		and (saved as Dictionary).get("textSpeed") == want_speed
	check(saved_ok, "the saved settings (%s) hold muted %s and textSpeed %s" % [ProjectSettings.globalize_path(Storage.path_of("settings")),
		not was_muted, want_speed])
	return true


## Opens the row labelled `label` of the top scene's menu with the arrows and the continue key, as a player would, then
## runs `after` steps. False (and a failed check) when the menu has no such row.
func open_row(label: String, prefix: bool = false, after: int = 30) -> bool:
	var menu: Object = top_menu()
	var k: int = row_index(menu, label, prefix)
	if not check(k >= 0, "%s has a row %s (%s)" % [top_kind(), label, ", ".join(row_labels(menu))]):
		return false
	select_row(menu, k)
	press("confirm", after)
	return true


## The label of the top scene's menu row that starts with `prefix` ("" when none).
func row_label(prefix: String) -> String:
	var menu: Object = top_menu()
	var k: int = row_index(menu, prefix, true)
	return row_labels(menu)[k] if k >= 0 else ""


## Whether the debug menu is on top and shown (its rows hidden while a screen opened over it is open).
func debug_menu_shown() -> bool:
	var t: SvScene = top()
	return top_kind() == "DebugMenuScene" and t != null and t.root.visible


## Whether the title is on top and shown (its rows hidden while a menu opened over it is open).
func title_shown() -> bool:
	var t: SvScene = top()
	return top_kind() == "TitleScene" and t != null and t.root.visible


## The DEBUG menu opened over the title (Flow.open_debug, as the finger held on the logo or F2 opens it), from the title
## as at boot; false (and a failed check) when it did not open.
func open_debug_menu() -> bool:
	if not debug_menu_shown():
		if not check(title_shown(), "the title is on top (%s)" % top_kind()):
			return false
		var f: Flow = flow() as Flow
		if not check(f != null, "the full game's flow (%s)" % [flow()]):
			return false
		f.open_debug()
		step(30)
	return check(debug_menu_shown(), "the DEBUG menu opens over the title (%s)" % top_kind())


## The debug menu's other rows (no TS twin: it stands for the title until phase 06; README D13): CONTROLS opens the
## story's CONTROLS and BACK comes back; CONFIRM asks with NO selected, and NO and YES both close it; QUIT says goodbye
## (a desktop or a browser cannot close the app; on Android it closes) and the card closes; Android Back on the debug
## menu is QUIT; and OPTIONS' rows the story adds or that act on later systems (DIFFICULTY, MUSIC, ART, WORLD,
## LANDSCAPE, its CONTROLS, BACK) change what they show and the settings saved.
func group_debug_menu() -> bool:
	step(30)
	if not open_debug_menu():
		return false
	# CONTROLS (the story's: the SWITCHER row), BACK comes back.
	if not open_row("CONTROLS"):
		return false
	check(top_kind() == "ControlsScene" and row_index(top_menu(), "SWITCHER:", true) >= 0,
		"CONTROLS opens, the story's (%s: %s)" % [top_kind(), ", ".join(row_labels(top_menu()))])
	press("back", 30)
	check(debug_menu_shown(), "Back closes CONTROLS (%s)" % top_kind())
	# CONFIRM: NO selected first; NO closes it, YES too.
	if not open_row("CONFIRM"):
		return false
	var asked: Object = top_menu()
	check(top_kind() == "ConfirmScene" and asked != null and float(asked.get("selected")) == 1.0,
		"CONFIRM asks, NO selected (%s)" % top_kind())
	press("confirm", 30)
	check(debug_menu_shown(), "NO closes the question (%s)" % top_kind())
	if not open_row("CONFIRM"):
		return false
	press("up", 6)
	press("confirm", 30)
	check(debug_menu_shown(), "YES closes it too (%s)" % top_kind())
	# QUIT: the goodbye card over the hidden debug menu; Back closes it.
	if not open_row("QUIT"):
		return false
	check(top_kind() == "GoodbyeScene", "QUIT says goodbye (%s)" % top_kind())
	press("back", 30)
	check(debug_menu_shown(), "Back closes the goodbye card (%s)" % top_kind())
	# Android Back on the debug menu (main.gd hands Game's back_requested to the flow's back(), the top scene's): back to
	# the title (phase 06: it opens over the title); Escape too.
	game.back_requested.emit()
	step(30)
	check(title_shown(), "Android Back on the debug menu goes back to the title (%s)" % top_kind())
	if not open_debug_menu():
		return false
	press("back", 30)
	check(title_shown(), "Escape on the debug menu goes back to the title (%s)" % top_kind())
	if not open_debug_menu():
		return false
	# OPTIONS' other rows.
	var st: Settings = game.settings
	var was_difficulty: String = game.difficulty
	var was_music: float = st.music
	var was_art: bool = st.new_art
	var was_world: String = game.world_look
	var was_landscape: bool = st.landscape
	var open_options: Callable = top_action("options")
	if not check(open_options.is_valid(), "the debug menu has actions[\"options\"]"):
		return false
	open_options.call()
	step(60)
	if not check(top_kind() == "OptionsScene", "OPTIONS opens (%s)" % top_kind()):
		return false
	var want_difficulty: String = Settings.next_difficulty(was_difficulty)
	open_row(DebugMenuScene.DIFFICULTY_LABELS[was_difficulty], false, 12)
	check(game.difficulty == want_difficulty and row_index(top_menu(), DebugMenuScene.DIFFICULTY_LABELS[want_difficulty]) >= 0,
		"DIFFICULTY turns to %s (%s)" % [want_difficulty, game.difficulty])
	open_row("MUSIC:", true, 12)
	var want_music: float = Settings.next_level(was_music)
	check(st.music == want_music and row_label("MUSIC:") == "MUSIC: %s" % Format.level_label(want_music),
		"MUSIC turns to %s (%s)" % [Format.level_label(want_music), row_label("MUSIC:")])
	open_row("ART:", true, 12)
	check(st.new_art == (not was_art) and row_label("ART:") == ("ART: CURRENT" if was_art else "ART: NEW (TEST)"),
		"ART switches (%s)" % row_label("ART:"))
	open_row("WORLD:", true, 12)
	var want_world: String = Settings.next_world_look(was_world)
	check(game.world_look == want_world and row_label("WORLD:") == OptionsScene.world_label(want_world),
		"WORLD turns to %s (%s)" % [want_world, row_label("WORLD:")])
	open_row("LANDSCAPE:", true, 12)
	check(st.landscape == (not was_landscape) and row_label("LANDSCAPE:") == ("LANDSCAPE: OFF" if was_landscape else "LANDSCAPE: ON"),
		"LANDSCAPE switches (%s)" % row_label("LANDSCAPE:"))
	# OPTIONS > CONTROLS, BACK comes back to OPTIONS; OPTIONS' BACK, the art bank changed, builds the title again
	# under a glitch (WalkFlow's openOptions: its park is drawn in the bank of its time).
	open_row("CONTROLS")
	check(top_kind() == "ControlsScene", "OPTIONS > CONTROLS opens (%s)" % top_kind())
	press("back", 30)
	check(top_kind() == "OptionsScene", "Back comes back to OPTIONS (%s)" % top_kind())
	open_row("BACK", false, 60)
	check(title_shown(), "OPTIONS' BACK after ART builds the title again (%s)" % top_kind())
	var saved: Variant = Storage.get_value("settings", null)
	var d: Dictionary = saved if saved is Dictionary else {}
	check(d.get("difficulty") == want_difficulty and d.get("music") == want_music and d.get("newArt") == (not was_art)
		and d.get("world") == want_world and d.get("landscape") == (not was_landscape),
		"the saved settings hold them (%s)" % JsJson.stringify(saved))
	return true


# --- phase 03: the texture registry, the sprite viewer, the sounds --------------------------------------------------

## The texture registry's builds (phase 03's acceptance check; the TS smoke fails on any "missing texture" a scene asks
## for): in each art bank (current, new), the boot's global textures (the full game's, then the Green Zone edition's,
## godot/data/green_zone_edition.json EDITION_BOOT), the level textures of every palette the game uses
## (EnvironmentArt.palette_for_chapter over chapters 1 to 8 and every theme of godot/data/themes.json, and the Green
## Zone's: chapter 1, 'greenzone', LEVEL_1's palette; each distinct palette once per bank) and the building textures of
## every map that places buildings (godot/data/maps/*.json `buildings`, in each palette its theme gives over the
## chapters). Each build starts from an empty registry and fresh build caches, so no other build's name can stand in
## for one it failed to make; then every name the game asks for after that build is asked (Textures.get_tex, so a
## missing one is the registry's own warning, which `run` fails on): the build's own list (characters' frames in every
## direction, the boot's sprites and strips; the level's tiles, path masks, props, story tiles and props, pole,
## fountain, exit flag and landmarks, and the zone's terrain frames when the bank delivers its terrain; the buildings'
## `building_<kind>`). A drawing the bake lacks (Build.baked's "[assets] no baked drawing") or a sheet that does not load
## ("[assets] could not load") is a failure too. The registry, the build caches and the bank in use are put back after.
func group_textures() -> bool:
	var saved_map: Dictionary[String, Textures.Tex] = Textures.textures.map.duplicate()
	var saved_characters: Dictionary[String, bool] = Build.built_characters.duplicate()
	var saved_palette: String = Build.built_palette
	var saved_buildings: String = Build.built_buildings
	var saved_bank: String = EnvironmentArt.environment_art_bank()
	var warned_before: int = _counter.warnings.size()
	var themes: Dictionary = JsData.load("res://data/themes.json")["THEMES"]
	var level1: Dictionary = JsData.load("res://data/levels/level1.json")["LEVEL_1"]
	var edition: Dictionary = JsData.load("res://data/green_zone_edition.json")["EDITION_BOOT"]
	var maps: Array[Dictionary] = _maps_with_buildings()
	check(not maps.is_empty(), "maps with buildings in godot/data/maps (%d)" % maps.size())
	var lacking: Array[String] = []
	var unknown: Array[String] = []
	var builds: int = 0
	for bank: String in ["current", "new"]:
		EnvironmentArt.preload_environment_art(bank)
		check(EnvironmentArt.environment_art_bank() == bank, "the bank %s is in use (%s)" % [bank, EnvironmentArt.environment_art_bank()])
		# The boot: the full game's, then the edition's.
		_fresh_registry()
		Build.build_global_textures(bank)
		lacking.append_array(_ask("%s boot" % bank, _global_names(Build.BootArt.new())))
		check(Textures.textures.has("runIcon_0"), "%s boot: the RUN icon (%s) is registered" % [bank, Manifest.RUN_ICON])
		_fresh_registry()
		var edition_boot: Build.BootArt = Build.BootArt.from_data(edition)
		Build.build_global_textures(bank, edition_boot)
		lacking.append_array(_ask("%s edition boot" % bank, _global_names(edition_boot)))
		builds += 2
		# The level textures of every palette (each distinct one once).
		var palettes: Dictionary[String, Dictionary] = {}
		var uses: Dictionary[String, String] = {}
		var green: Dictionary = EnvironmentArt.palette_for_chapter(1.0, "greenzone", level1["palette"])
		palettes[Build.palette_key(green)] = green
		uses[Build.palette_key(green)] = "1:greenzone (LEVEL_1)"
		for chapter: int in range(1, 9):
			for theme: String in themes:
				var pal: Dictionary = EnvironmentArt.palette_for_chapter(float(chapter), theme, themes[theme])
				var key: String = Build.palette_key(pal)
				if not palettes.has(key):
					palettes[key] = pal
					uses[key] = "%d:%s" % [chapter, theme]
		for key: String in palettes:
			_fresh_registry()
			Build.build_level_textures(palettes[key])
			lacking.append_array(_ask("%s level %s (%s)" % [bank, key, uses[key]], _level_names(palettes[key])))
			builds += 1
		# The buildings of every map that places them, in each palette of its theme.
		for m: Dictionary in maps:
			var kinds: Array[String] = []
			for b: Variant in m["buildings"]:
				var kind: String = str((b as Dictionary)["kind"])
				if not Buildings.BUILDINGS.has(kind):
					unknown.append("%s: %s" % [m["key"], kind])
					continue
				if not kinds.has(kind):
					kinds.append(kind)
			var done: Dictionary[String, bool] = {}
			for chapter: int in range(1, 9):
				var theme: String = str(m["theme"])
				var pal: Dictionary = EnvironmentArt.palette_for_chapter(float(chapter), theme, themes.get(theme, {}))
				var key: String = Build.palette_key(pal)
				if done.has(key):
					continue
				done[key] = true
				_fresh_registry()
				Build.build_building_textures(pal, kinds)
				var names: Array[String] = []
				for kind: String in kinds:
					names.append(Buildings.building_texture(kind))
				lacking.append_array(_ask("%s buildings of %s (%d:%s)" % [bank, m["key"], chapter, theme], names))
				builds += 1
	check(unknown.is_empty(), "every building the maps place is in the catalogue (unknown: %s)" % (", ".join(unknown) if not unknown.is_empty() else "none"))
	check(lacking.is_empty(), "every name each build makes is registered (%d builds; lacking: %s)" % [builds,
		_first(PackedStringArray(lacking)) if not lacking.is_empty() else "none"])
	var asset_warnings: PackedStringArray = PackedStringArray()
	for w: String in _counter.warnings.slice(warned_before):
		if w.contains("[assets] "):
			asset_warnings.append(w)
	check(asset_warnings.is_empty(), "no drawing or sheet missing (%s)" % (_first(asset_warnings) if not asset_warnings.is_empty() else "none"))
	# Put back what the game had.
	Textures.textures.map = saved_map
	Build.built_characters = saved_characters
	Build.built_palette = saved_palette
	Build.built_buildings = saved_buildings
	EnvironmentArt.preload_environment_art(saved_bank)
	return true


## An empty registry and fresh build caches (a boot's, or a stage's first build).
func _fresh_registry() -> void:
	Textures.textures.map.clear()
	Build.built_characters = {}
	Build.built_palette = ""
	Build.built_buildings = ""


## Asks the registry for every name in `names` (Textures.get_tex: a missing one warns, as the TS's registry does, and
## `run` fails on it); returns the ones it lacks, each with `what` (the build).
func _ask(what: String, names: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for name: String in names:
		if not Textures.textures.has(name):
			out.append("%s: %s" % [what, name])
		Textures.textures.get_tex(name)
	return out


## Every frame of a character the game can show: each anim in each of the eight directions (the sprite viewer's).
static func _character_names(key: String) -> Array[String]:
	var out: Array[String] = []
	var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
	for anim: String in def.anims:
		for dir: String in SvProjection.DIRS8:
			for f: int in def.anims[anim].frames:
				out.append(Manifest.texture_name(key, anim, dir, f))
	return out


## Every variant of a sprite.
static func _sprite_names(key: String) -> Array[String]:
	var out: Array[String] = []
	for v: int in Manifest.SPRITES[key].variants:
		out.append(Manifest.sprite_name(key, v))
	return out


## The names a boot makes (Build.build_global_textures): its characters' frames, the drawn or delivered sprites (the
## items, effects, HUD icons, the story's items) and, with the story's strips, the band's delivered strips.
static func _global_names(boot: Build.BootArt) -> Array[String]:
	var out: Array[String] = []
	var keys: Array = boot.characters if boot.characters != null else Build.BOOT_CHARACTERS
	for key: String in keys:
		out.append_array(_character_names(key))
	for key: String in Build._gen_keys():
		out.append_array(_sprite_names(key))
	if boot.story_strips:
		for key: String in Manifest.BAND_STRIP_KEYS:
			if Manifest.SPRITES[key].file != "":
				out.append_array(_sprite_names(key))
	return out


## The names a palette's level build makes (Build.build_level_textures): the ground tiles and path masks, the trees and
## bushes, the story's tiles and props, pole, fountain, exit flag, the exit landmarks, and the zone's terrain frames
## when the bank delivers its terrain (core/stage/world.ts and mapRenderer.ts ask for them, the backdrop included).
static func _level_names(pal: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var tv: Dictionary[String, int] = Manifest.TILE_VARIANTS
	for tile: String in ["grass", "tallGrass", "water", "forest", "dirt"]:
		for v: int in tv[tile]:
			out.append("%s_%d" % [tile, v])
	for m: int in 16:
		for v: int in tv["path"]:
			out.append("path_%d_%d" % [m, v])
	out.append_array(["fresh_0", "exitRing_0"])
	for key: String in ["tree", "forestTree", "bush"]:
		out.append_array(_sprite_names(key))
	for kind: String in Build.STORY_TILES:
		var variants: int = 2 if kind == "deep" else (1 if kind == "wallBase" else 3)
		for v: int in variants:
			out.append("%s_%d" % [kind, v])
	for kind: String in Build.STORY_PROPS:
		out.append_array(_sprite_names(kind))
	out.append_array(["pole_0", "fountain_0", "exitFlag_0"])
	out.append_array(_sprite_names("exitLandmark"))
	if not EnvironmentArt.environment_terrain(pal).is_empty():
		for name: String in TerrainArt.TERRAIN_ARTWORK_FRAMES:
			out.append(name)
	return out


## The maps of godot/data/maps that place buildings: each map's data with its `key` (the file's name).
static func _maps_with_buildings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var files: Array = StableSort.sort(Array(DirAccess.get_files_at("res://data/maps/")),
		func(a: String, b: String) -> int: return -1 if a < b else (1 if a > b else 0))
	for f: String in files:
		if not f.ends_with(".json"):
			continue
		var d: Variant = JsData.load("res://data/maps/" + f)
		if d is Dictionary and (d as Dictionary).get("buildings") is Array and not ((d as Dictionary)["buildings"] as Array).is_empty():
			var m: Dictionary = (d as Dictionary).duplicate()
			m["key"] = f.get_basename()
			out.append(m)
	return out


## DEBUG > SPRITES (the owner's look at every character): the list opens from the debug menu; each character is picked
## (DebugListScene.pick: its page turned, as a player would) and its sprite viewer opens with the character's art made
## sure of (Build.ensure_characters), plays one whole turn of its longest animation (so every frame of every action in
## every direction is asked of the registry: a missing one fails the group), and Back closes it to the list; the
## list's Back comes back to the debug menu.
func group_sprites() -> bool:
	step(30)
	if not open_debug_menu():
		return false
	if not open_row("SPRITES"):
		return false
	var list: DebugListScene = top() as DebugListScene
	if not check(list != null, "SPRITES opens its list (%s)" % top_kind()):
		return false
	var keys: Array[String] = []
	keys.assign(Manifest.CHARACTERS.keys())
	check(Array(list.names) == Array(keys), "the list holds every character in the manifest's order (%d)" % list.names.size())
	var unregistered: Array[String] = []
	var not_opened: Array[String] = []
	for key: String in keys:
		if not list.pick(key):
			not_opened.append(key)
			continue
		var viewer: SpriteViewerScene = top() as SpriteViewerScene
		if viewer == null or viewer.key != key:
			not_opened.append(key)
			continue
		# One whole turn of the longest animation, a frame at a time (the viewer asks for each cell's frame per step).
		var longest: float = 0.0
		for anim: String in Manifest.CHARACTERS[key].anims:
			longest = maxf(longest, AnimationTiming.animation_duration(Manifest.CHARACTERS[key].anims[anim]))
		step(ceili(longest * 60.0) + 2)
		for name: String in _character_names(key):
			if not Textures.textures.has(name):
				unregistered.append(name)
		press("back", 6)
		if top() != list:
			not_opened.append("%s (Back left %s on top)" % [key, top_kind()])
			break
	check(not_opened.is_empty(), "every character's sprite viewer opens and Back closes it (%s)" %
		(", ".join(not_opened) if not not_opened.is_empty() else "%d characters" % keys.size()))
	check(unregistered.is_empty(), "every frame of every character is registered (%s)" %
		(_first(PackedStringArray(unregistered)) if not unregistered.is_empty() else "none lacking"))
	press("back", 30)
	check(debug_menu_shown(), "the list's Back comes back to the debug menu (%s)" % top_kind())
	return true


## DEBUG > SOUNDS (the owner hears every sound): SOUND on and the SOUNDS and MUSIC levels up, and the game's sound on an
## unlocked engine of its own for this group (the runners lock theirs, as the TS harness has no sound: AudioEngine.locked;
## the game's engine stays locked, so the groups after this one have no sound and no audio clock, as under the harness);
## the list opens from the debug menu with the story's sounds and music added. Every effect it lists is picked, and
## played again for its voice (AudioEngine.play, `always`, as the row plays it: a voice that starts at once on a player
## of the SFX bus, its stream loaded); every track is started by its row (the row then says ON, the engine is on it and
## wants music; a recorded one is heard: its position moves while the audio server mixes, with Godot's Dummy driver
## headless) and stopped by the same row. Any error the engine logs (a sound not baked, a file missing) fails the run.
## The game's engine, the lock and the settings are put back after, whatever the checks found.
func group_sounds() -> bool:
	step(30)
	if not open_debug_menu():
		return false
	var st: Settings = game.settings
	var was_muted: bool = st.muted
	var was_sounds: float = st.sounds
	var was_music: float = st.music
	game.update_settings(func(p: Settings) -> void:
		p.muted = false
		p.sounds = 1.0
		p.music = 1.0)
	# An engine made unlocked (as test_audio.gd makes one), in the tree under the Game as the game's own is, standing in
	# for it while the group plays.
	var locked_engine: AudioEngine = game.audio
	var was_locked: bool = AudioEngine.locked
	AudioEngine.locked = false
	var engine: AudioEngine = AudioEngine.new(game.settings)
	AudioEngine.locked = was_locked
	game.add_child(engine)
	game.audio = engine
	var played: bool = _play_every_sound()
	engine.stop_music()
	engine.stop_all_loops()
	game.audio = locked_engine
	game.remove_child(engine)
	engine.queue_free()
	game.update_settings(func(p: Settings) -> void:
		p.muted = was_muted
		p.sounds = was_sounds
		p.music = was_music)
	check(game.audio == locked_engine and not locked_engine.is_ready() and AudioEngine.locked == was_locked,
		"the game's own engine is back, locked as before")
	return played


## group_sounds' checks, on the engine it put in the game.
func _play_every_sound() -> bool:
	if not check(game.audio.is_ready(), "the audio engine unlocks"):
		return false
	if not open_row("SOUNDS"):
		return false
	var list: DebugListScene = top() as DebugListScene
	if not check(list != null, "SOUNDS opens its list (%s)" % top_kind()):
		return false
	var effects: PackedStringArray = game.audio.sound_names()
	var tracks: PackedStringArray = game.audio.track_names()
	check(list.names.size() == effects.size() + tracks.size(), "the list holds every effect and track (%d effects, %d tracks)" %
		[effects.size(), tracks.size()])
	var silent: Array[String] = []
	for name: String in effects:
		# Its row, as the owner picks it; then the same play (`always`) again, for the voice it gives.
		list.pick(name)
		var v: AudioEngine.Voice = game.audio.play(name, {"always": true})
		if v == null or v.player == null or v.player.stream == null or not v.started or not v.player.playing:
			silent.append(name)
		step(1)
	check(silent.is_empty(), "every effect plays (%d; silent: %s)" % [effects.size(),
		", ".join(silent) if not silent.is_empty() else "none"])
	var unheard: Array[String] = []
	for track: String in tracks:
		var entry: String = DebugMenuScene.TRACK_PREFIX + track
		list.pick(entry)
		step(2)
		var on: bool = game.audio.current_track() == track and game.audio.wants_music() \
			and list.label_of.call(list.names.find(entry)) == "MUSIC %s ON" % track.to_upper()
		if on and track != "medieval":
			# A recorded track is heard: its position moves while the audio server mixes (real time).
			var at: AudioEngine.MusicPosition = game.audio.music_position()
			OS.delay_msec(150)
			var later: AudioEngine.MusicPosition = game.audio.music_position()
			on = at != null and later != null and later.track == track and later.seconds > at.seconds
		if not on:
			unheard.append(track)
		list.pick(entry)
		step(2)
		if game.audio.wants_music():
			unheard.append("%s (not stopped)" % track)
	check(unheard.is_empty(), "every track plays from its row and stops from it (%d; not: %s)" % [tracks.size(),
		", ".join(unheard) if not unheard.is_empty() else "none"])
	press("back", 30)
	check(debug_menu_shown(), "the list's Back comes back to the debug menu (%s)" % top_kind())
	return true


# --- phase 04: the stages ------------------------------------------------------------------------------------------

## DEBUG > STAGES (phase 04's acceptance check, `--runner=smoke --group=stages`): the list opens from the debug menu with
## the Green Zone and the 33 story stages (StageWalkScene.stage_keys: StoryMaps.MAP_KEYS' order); in each art bank
## (STAGE_BANKS, loaded as ART loads it: EnvironmentArt.preload_environment_art) and each WORLD look (STAGE_LOOKS: the
## look of the run, Game.world_look, set as `--world=` sets it), every stage is picked from the list (its walk built
## and pushed: the World, its textures, the controls), Zampanò walks on the walk runner's fixed input
## (WalkRunner.WALK_INPUT: the joystick held, walking and running, let go) for the look's steps, and Escape (the action
## `back`) closes the walk back to the list. Each walk must open on its stage, be drawn curved exactly when the look
## is not flat (World.curve.on after a frame, and the automation's `__sv.world().curved`: Sv.world), and see Zampanò
## move from his start; an error logged (a broken map, a
## building out of its footprint) or a texture missing fails the group too. The bank and the look in use are put
## back after; the list's Back comes back to the debug menu. Each walk is freed before the next is built (a frame
## of the tree between them: Godot frees what queue_free queued at the end of a frame).
func group_stages() -> bool:
	step(30)
	if not open_debug_menu():
		return false
	if not open_row("STAGES"):
		return false
	var list: DebugListScene = top() as DebugListScene
	if not check(list != null, "STAGES opens its list (%s)" % top_kind()):
		return false
	var keys: PackedStringArray = StageWalkScene.stage_keys()
	check(list.names == keys and keys.size() == StoryMaps.MAP_KEYS.size() + 1,
		"the list holds the Green Zone and every story stage in StoryMaps.MAP_KEYS' order (%d)" % list.names.size())
	var was_bank: String = EnvironmentArt.wanted_art_bank()
	var was_look: String = game.world_look
	var tree: SceneTree = Runner.tree_of()
	var bridge: Node = Runner.sv()
	var not_opened: Array[String] = []
	var wrong_look: Array[String] = []
	var stuck: Array[String] = []
	var not_closed: Array[String] = []
	var walks: int = 0
	for bank: String in STAGE_BANKS:
		EnvironmentArt.preload_environment_art(bank)
		check(EnvironmentArt.environment_art_bank() == bank, "the bank %s is in use (%s)" % [bank,
			EnvironmentArt.environment_art_bank()])
		for look: String in STAGE_LOOKS:
			game.world_look = look
			var steps: int = STAGE_LOOKS[look]
			var t0: int = Time.get_ticks_msec()
			var least: float = INF
			for key: String in keys:
				var what: String = "%s %s %s" % [bank, look, key]
				var walk: StageWalkScene = top() as StageWalkScene if list.pick(key) else null
				if walk == null or walk.key != key:
					not_opened.append("%s (%s on top)" % [what, top_kind()])
					break
				var w: World = walk.world
				var start_x: float = w.player.gx
				var start_y: float = w.player.gy
				var done: int = 0
				var seg_index: int = 0
				while done < steps:
					var seg: Array = WalkRunner.WALK_INPUT[seg_index % WalkRunner.WALK_INPUT.size()]
					var n: int = mini(int(seg[2]), steps - done)
					WalkRunner.hold_stick(game.input, seg, game.width, game.height)
					step(n)
					if done == 0:
						# The world's own flag, and what the automation reads (`__sv.world().curved`).
						var said: Variant = bridge.call("world").get("curved") if bridge != null else w.curve.on
						if w.curve.on != (look != "flat") or said != w.curve.on:
							wrong_look.append("%s (curved: %s, __sv.world(): %s)" % [what, w.curve.on, said])
					done += n
					seg_index += 1
				game.input.joystick.active = false
				var moved: float = JsMath.hypot(w.player.gx - start_x, w.player.gy - start_y)
				least = minf(least, moved)
				if moved < 0.5:
					stuck.append("%s (%.2f tiles)" % [what, moved])
				press("back", 1)
				if top() != list:
					not_closed.append("%s (%s on top)" % [what, top_kind()])
					break
				walks += 1
				await tree.process_frame
			print("  %s %s: %d stages, %d steps each, %.1f s (Zampano moved %.2f tiles or more)" % [bank, look,
				keys.size(), steps, (Time.get_ticks_msec() - t0) / 1000.0, least])
			if not not_opened.is_empty() or not not_closed.is_empty():
				break
		if not not_opened.is_empty() or not not_closed.is_empty():
			break
	game.world_look = was_look
	EnvironmentArt.preload_environment_art(was_bank)
	check(not_opened.is_empty(), "every stage's walk opens from the list (%s)" %
		(", ".join(not_opened) if not not_opened.is_empty() else "%d walks" % walks))
	check(wrong_look.is_empty(), "every walk is curved exactly when the WORLD look is not flat (%s)" %
		(_first(PackedStringArray(wrong_look)) if not wrong_look.is_empty() else "none wrong"))
	check(stuck.is_empty(), "Zampano walks on every stage (%s)" %
		(_first(PackedStringArray(stuck)) if not stuck.is_empty() else "none stuck"))
	check(not_closed.is_empty(), "Escape closes every walk back to the list (%s)" %
		(", ".join(not_closed) if not not_closed.is_empty() else "none left open"))
	press("back", 30)
	check(debug_menu_shown(), "the list's Back comes back to the debug menu (%s)" % top_kind())
	return true


# --- phase 05: the walk ----------------------------------------------------------------------------------------------

## The walk group's look at the walk (story-smoke.mjs's `state()` in walkChecks): the band's phase ("null" when the
## walk has no ambush), Zampano's state, the band on the field, the piles, his own POOPS, whether Bagnaskiz is out,
## the attack's state, whether the ambush holds his attack, the band's voices heard so far.
class WalkState extends RefCounted:
	var phase: String
	var player: String
	var band: int
	var piles: int
	var own: float
	var pug: bool
	var attack: String
	var held: bool
	var voices: Array[String]


## The TS smoke's wall-clock waits (`wait(ms)`, the page's loop running in real time) as the steps they stand for: 60 a
## second, the loop being stopped (`step`); the fraction of a step left over is carried to the next wait (in ms x 60,
## exact), so 60 waits of 40 ms are 144 steps.
const WAIT_STEPS_PER_SECOND: int = 60
var _wait_units: int = 0


func wait_ms(ms: int) -> void:
	_wait_units += ms * WAIT_STEPS_PER_SECOND
	var n: int = floori(_wait_units / 1000.0)
	_wait_units -= n * 1000
	step(n)


## The keys the TS presses (`page.keyboard.down` / `up`) as the input they give: a KeyboardDevice of the smoke's own
## (core/input/keyboard.gd) whose presses trigger the game's SvInput as the game's own keyboard does (KeyW "up", KeyS
## "down"), and whose movement vector (KEYBOARD_WALK_MAG, 1 with Shift) and RUN (Shift or K) are the SvInput's
## override while a key is held; none held, no override.
var _keys: KeyboardDevice = null


func key_down(code: String) -> void:
	if _keys == null:
		_keys = KeyboardDevice.new(game.input)
	_keys.on_key(code, true, false)
	_hold_keys()


func key_up(code: String) -> void:
	if _keys == null:
		return
	_keys.on_key(code, false, false)
	_hold_keys()


func _hold_keys() -> void:
	if _keys.keys.is_empty():
		game.input.override = null
		return
	var move: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	_keys.vector(move)
	var run: bool = _keys.keys.has("ShiftLeft") or _keys.keys.has("ShiftRight") or _keys.keys.has("KeyK")
	game.input.override = SvInput.Override.new(move.x, move.y, run)


## The TS's `__sv.flow.play(1)`: the walk alone, LEVEL_1 (WalkFlow.play).
func play_walk() -> void:
	flow().play(1)


## `__sv.scene()`: the walk's scene (Sv.scene: the flow's current).
func walk_scene() -> GameScene:
	var bridge: Node = Runner.sv()
	var s: Variant = bridge.call("scene") if bridge != null else game.scenes.top
	return s as GameScene if s is GameScene else null


func walk_state(voices: Array[String]) -> WalkState:
	var s: GameScene = walk_scene()
	var st: WalkState = WalkState.new()
	st.phase = s.ambush.director.phase if s.ambush != null else "null"
	st.player = s.player.state
	st.band = s.ambush.band.size() if s.ambush != null else 0
	st.piles = s.rules.poops.size()
	st.own = s.rules.stats.poops
	st.pug = s.threats.pug != null
	st.attack = s.threats.director.state
	st.held = s.ambush.holds_attack if s.ambush != null else false
	st.voices = voices.duplicate()
	return st


## `+x.toFixed(n)` shown as JS shows a number.
static func _fixed(x: float, digits: int) -> float:
	return JsNumber.parse_decimal(JsMath.to_fixed(x, digits))


## Numbers joined as JS's `array.join(sep)` writes them.
static func _join_numbers(values: Array[float], sep: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for v: float in values:
		parts.append(JsNumber.to_str(v))
	return sep.join(parts)


## How far each of the band stands from Zampano, `+Math.hypot(...).toFixed(1)` each.
static func _band_distances(s: GameScene) -> Array[float]:
	var out: Array[float] = []
	for m: Ambush.Member in s.ambush.band:
		out.push_back(_fixed(JsMath.hypot(m.actor.gx - s.player.gx, m.actor.gy - s.player.gy), 1))
	return out


static func _all_below(values: Array[float], limit: float) -> bool:
	for v: float in values:
		if not v < limit:
			return false
	return true


## The TS smoke's walk checks (scripts/story-smoke.mjs, walkChecks), check for check, same thresholds and messages: the
## band lies in wait off-screen and is silent before a quarter of the way; their voices from a quarter; Bagnaskiz's
## usual attack held while they wait, even with the zone dirty; NOW! at the middle, big, and all three running in from
## outside the view; the fright, then they run off, their piles spread around him and none counted as his; NOW! shouted
## and their barks heard; the grace, then Bagnaskiz alone at 70 %; caught walking away, running up the road and on the
## west trail; the bark-back (frees him, makes them flinch, shortens the fright, fewer piles); bumped from behind by
## Bagnaskiz, his bark turned to him hits; no ambush when he is put past the middle; and no error logged (the TS's "no
## page errors": the runner counts them). The TS's `flow.play(1)` is the flow's (`play_walk`), its
## `localStorage.clear()` the run's own storage emptied, its key presses the input they give (`key_down` / `key_up`),
## its wall-clock waits the steps they stand for (`wait_ms`), its listeners on the scene's Emitter, `__sv.step(n)` one
## `sv_step(n)`, `__sv.faceToward` Sv.face_toward. Godot-only, after the checks: the walk goes back to the title (the
## flow's `quitToTitle`, as the pause's QUIT TO TITLE does once asked), so a group after this one finds the title as at
## boot.
func group_walk() -> bool:
	var errors_before: int = _counter.errors.size()
	Runner._clear_dir(Storage.dir)
	play_walk()
	wait_ms(1200)
	if not check(walk_scene() != null, "the walk is on (%s)" % top_kind()):
		return false
	var voices: Array[String] = []
	var heard: Dictionary = {"now": [] as Array[String], "barks": 0}
	var ev: Emitter = walk_scene().events
	ev.on("ambushVoice", func(e: Dictionary) -> void: voices.push_back(str(e["text"])))
	ev.on("ambushNow", func(e: Dictionary) -> void: (heard["now"] as Array[String]).push_back(str(e["text"])))
	ev.on("ambushBark", func() -> void: heard["barks"] = int(heard["barks"]) + 1)
	var st: WalkState = walk_state(voices)
	check(st.phase == "waiting" and st.band == 0, "no band in sight before the middle: they lie in wait off-screen (%s, %d on the field)" % [st.phase, st.band])
	# Just short of a quarter of the way: still silent.
	walk_scene().teleport(71.5, 71.5)  # on the road, about 22 %
	wait_ms(2500)
	st = walk_state(voices)
	check(st.phase == "waiting" and st.voices.size() == 0, "silent before a quarter of the way (%s, %d voices)" % [st.phase, st.voices.size()])
	# A third of the way up the road: their voices.
	walk_scene().teleport(58.9, 57.5)
	var k: int = 0
	while k < 40 and walk_state(voices).voices.is_empty():
		wait_ms(150)
		k += 1
	st = walk_state(voices)
	check(st.phase == "voices" and st.voices.size() > 0, "their voices from a quarter of the way (%s)" % (" / ".join(st.voices) if not st.voices.is_empty() else "none"))
	# Dirty the zone well below the attack threshold: without the hold, Bagnaskiz would come now.
	var s: GameScene = walk_scene()
	for a: int in range(-3, 4):
		for b: int in range(-3, 4):
			s.map.stamp_dirt(s.player.gx + a * 4, s.player.gy + b * 4, 3, 1)
	sv_step(90)
	var dirty: float = _fixed(s.map.health(), 3)
	st = walk_state(voices)
	check(dirty < 0.95 and not st.pug and st.attack == "calm" and st.held, "Bagnaskiz's usual attack waits while his band lies in wait, even with the zone dirty (health %s)" % JsNumber.to_str(dirty))
	# Up the road to the middle.
	walk_scene().teleport(51.1, 48.6)
	wait_ms(300)
	key_down("KeyW")
	k = 0
	while k < 60 and walk_state(voices).phase == "voices":
		wait_ms(40)
		k += 1
	key_up("KeyW")
	st = walk_state(voices)
	# NOW! and, in the same moment, the band running in from outside the view.
	s = walk_scene()
	var rush_shout: bool = s.shout.active
	var rush_scale: float = s.shout.word_scale
	var rush_band: int = s.ambush.band.size()
	var rush_outside: int = 0
	var rush_running: int = 0
	for m: Ambush.Member in s.ambush.band:
		if m.entry.offscreen:
			rush_outside += 1
		if m.actor.behavior["kind"] == "goto":
			rush_running += 1
	check(st.phase == "jump", "NOW! at the middle of the walk, and they rush in at once (%s)" % st.phase)
	check(rush_shout and rush_scale >= 4, "the NOW! is big: a sound word over the screen (scale %s)" % JsNumber.to_str(rush_scale))
	check(rush_band == 3 and rush_outside == 3 and rush_running == 3, "all three come from outside the view, running (%d of %d off-screen)" % [rush_outside, rush_band])
	k = 0
	while k < 60 and walk_state(voices).phase != "scare":
		wait_ms(50)
		k += 1
	st = walk_state(voices)
	check(st.phase == "scare" and st.player == "scared", "they jump in and he is frozen with fright (%s, %s)" % [st.phase, st.player])
	k = 0
	while k < 160 and walk_state(voices).phase != "done":
		wait_ms(50)
		k += 1
	st = walk_state(voices)
	check(st.phase == "done" and st.band == 0 and st.player == "free", "then they run off and he can move again (%s, %d left, %s)" % [st.phase, st.band, st.player])
	check(st.piles >= 6 and st.own == 0, "they pooped all around him; none counted as his (%d piles, his POOPS %s)" % [st.piles, JsNumber.to_str(st.own)])
	s = walk_scene()
	var d_min: float = INF
	var d_max: float = -INF
	for p: Items.PoopPile in s.rules.poops:
		var d: float = JsMath.hypot(p.gx - s.player.gx, p.gy - s.player.gy)
		d_min = JsMath.min(d_min, d)
		d_max = JsMath.max(d_max, d)
	var spread_min: float = _fixed(d_min, 1)
	var spread_max: float = _fixed(d_max, 1)
	var heard_now: Array[String] = heard["now"]
	var heard_barks: int = heard["barks"]
	check(spread_max > 2.5, "the piles are spread, not in one pee's reach (%s to %s tiles)" % [JsNumber.to_str(spread_min), JsNumber.to_str(spread_max)])
	check(",".join(heard_now) == "NOW!" and heard_barks >= 4, "Bagnaskiz shouted NOW! and they barked around him (%s / %d barks)" % [",".join(heard_now), heard_barks])
	check(st.held and not st.pug, "a grace period before Bagnaskiz comes back on his own")
	# Bagnaskiz comes back alone later (the scripted attack, 70 %), once the grace is over.
	s.teleport(27.5, 29.5)  # on the road at 72 %
	sv_step(60 * 9)
	wait_ms(300)
	st = walk_state(voices)
	check(st.attack == "attack" and st.pug and not st.held, "Bagnaskiz comes back alone after the grace, at 70 %% (%s, pug: %s)" % [st.attack, st.pug])

	# He walks away at the shout: they still run him down (they chase where he is now).
	play_walk()
	wait_ms(900)
	walk_scene().teleport(51.1, 48.6)
	wait_ms(300)
	key_down("KeyW")
	k = 0
	while k < 60 and walk_state(voices).phase == "voices":
		wait_ms(40)
		k += 1
	key_up("KeyW")
	key_down("KeyS")
	k = 0
	while k < 60 and walk_state(voices).phase != "scare":
		wait_ms(40)
		k += 1
	key_up("KeyS")
	var near: Array[float] = _band_distances(walk_scene())
	check(walk_state(voices).phase == "scare" and _all_below(near, 3.6), "walking away at NOW!, he is still caught (band at %s tiles)" % _join_numbers(near, ", "))

	# Running up the road through NOW!: the one coming from behind still catches him before the fright.
	play_walk()
	wait_ms(900)
	walk_scene().teleport(53.5, 51.5)
	wait_ms(300)
	key_down("ShiftLeft")
	key_down("KeyW")
	k = 0
	while k < 80 and walk_state(voices).phase != "scare":
		wait_ms(40)
		k += 1
	s = walk_scene()
	var ran_phase: String = s.ambush.director.phase
	var ran_far: Array[float] = _band_distances(s)
	key_up("KeyW")
	key_up("ShiftLeft")
	check(ran_phase == "scare" and ran_far.size() == 3 and _all_below(ran_far, 3.6), "running up the road at NOW!, all three still reach him (band at %s tiles)" % _join_numbers(ran_far, ", "))

	# On the west trail: they still come in from outside the view, clear of hedges, and reach him.
	play_walk()
	wait_ms(900)
	walk_scene().teleport(38.5, 58.5)
	wait_ms(300)
	key_down("KeyW")
	k = 0
	while k < 60 and walk_state(voices).phase == "voices":
		wait_ms(40)
		k += 1
	key_up("KeyW")
	k = 0
	while k < 60 and walk_state(voices).phase != "scare":
		wait_ms(50)
		k += 1
	s = walk_scene()
	var west_phase: String = s.ambush.director.phase
	var west_stuck: int = 0
	for m: Ambush.Member in s.ambush.band:
		if s.map.circle_blocked(m.actor.gx, m.actor.gy, 0.25):
			west_stuck += 1
	var west_far: Array[float] = _band_distances(s)
	check(west_phase == "scare" and west_stuck == 0 and _all_below(west_far, 3.6), "on the west trail too they run in and reach him (%s, band at %s, stuck %d)" % [west_phase, _join_numbers(west_far, ", "), west_stuck])

	# He barks back (the owner): frightened, a bark goes out at once and frees him; the one it reaches
	# flinches; barking on, the fright runs shorter and fewer piles are dropped. Played by steps.
	play_walk()
	wait_ms(900)
	if not _bark_back_checks():
		return false

	# Bagnaskiz bumps him from behind: the bark still goes out in the flinch, turned to him, and hits.
	play_walk()
	wait_ms(900)
	_bumped_checks()

	# Jumping past the middle (a teleport): no ambush, nothing held.
	play_walk()
	wait_ms(900)
	walk_scene().teleport(20.5, 22.5)
	wait_ms(300)
	st = walk_state(voices)
	check(st.phase == "done" and st.band == 0 and not st.held, "no ambush when he gets past it some other way (%s, held: %s)" % [st.phase, st.held])
	var logged: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	check(logged.is_empty(), "no error logged (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	Runner._clear_dir(Storage.dir)
	# Godot-only: back to the title (the pause's QUIT TO TITLE), for the groups after this one.
	flow().quit_to_title()
	k = 0
	while k < 120 and not title_shown():
		step(1)
		k += 1
	check(title_shown(), "Godot-only: QUIT TO TITLE goes back to the title (%s)" % top_kind())
	return true


## The bark-back part of group_walk (the TS's `back` evaluate, played by steps).
func _bark_back_checks() -> bool:
	var s: GameScene = walk_scene()
	if not check(s != null and s.ambush != null, "the walk and its band are on (%s)" % top_kind()):
		return false
	var input: SvInput = game.input
	var tally: Dictionary = {"scare": -1.0, "leave": -1.0, "flinch": 0, "barks": 0}
	var rules: Rules = s.rules
	s.events.on("ambushScare", func() -> void: tally["scare"] = rules.stats.time)
	s.events.on("ambushLeave", func() -> void: tally["leave"] = rules.stats.time)
	s.events.on("bandFlinch", func() -> void: tally["flinch"] = int(tally["flinch"]) + 1)
	s.events.on("bark", func() -> void: tally["barks"] = int(tally["barks"]) + 1)
	s.teleport(51.1, 48.6)
	input.override = SvInput.Override.new(0.0, -0.7)
	var k: int = 0
	while k < 600 and s.ambush.director.phase != "jump":
		sv_step(1)
		k += 1
	input.override = null
	k = 0
	while k < 300 and s.ambush.director.phase != "scare":
		sv_step(1)
		k += 1
	var frozen: String = s.player.state
	sv_step(6)
	input.trigger("bark")
	sv_step(1)
	var after: String = s.player.state
	var first_flinch: int = tally["flinch"]
	# Two more, each as the cooldown runs down (27 steps).
	for _n: int in 2:
		sv_step(28)
		input.trigger("bark")
		sv_step(1)
	k = 0
	while k < 600 and s.ambush.director.phase == "scare":
		sv_step(1)
		k += 1
	var flinch: int = tally["flinch"]
	var barks: int = tally["barks"]
	var fright: float = _fixed(float(tally["leave"]) - float(tally["scare"]), 2)
	var piles: int = s.rules.poops.size()
	var cut: float = _fixed(s.ambush.director.cut_by, 2)
	check(frozen == "scared" and after == "bark", "frightened, his bark goes out at once and frees him (%s -> %s)" % [frozen, after])
	check(first_flinch >= 1, "his bark-back reaches the band: %d flinch at the first bark, %d in all" % [first_flinch, flinch])
	check(barks == 3 and cut > 0 and fright > 0 and fright < 2.4 - 0.6, "barking back the fright runs shorter (%s s instead of 2.4, %s s cut by %d barks)" % [JsNumber.to_str(fright), JsNumber.to_str(cut), barks])
	check(piles < 6, "they drop fewer piles (%d instead of 6)" % piles)
	return true


## Where the bumped part puts Zampano beside Bagnaskiz (grid offsets from the pug), in the TS's order.
const BUMP_OFFSETS: Array[Array] = [[0.4, 0.2], [-0.4, -0.2], [0.2, -0.4], [-0.2, 0.4]]


## The bumped part of group_walk (the TS's `bumped` evaluate, played by steps).
func _bumped_checks() -> void:
	var s: GameScene = walk_scene()
	var input: SvInput = game.input
	var tally: Dictionary = {"bump": 0, "barks": 0, "hits": 0}
	s.events.on("bump", func() -> void: tally["bump"] = int(tally["bump"]) + 1)
	s.events.on("bark", func() -> void: tally["barks"] = int(tally["barks"]) + 1)
	s.events.on("barkHit", func() -> void: tally["hits"] = int(tally["hits"]) + 1)
	if s.ambush != null:
		s.ambush.skip()
	s.teleport(27.5, 29.5)  # on the road at 72 %: the scripted attack
	var k: int = 0
	while k < 240 and not (s.threats.pug != null and s.threats.pug.active):
		sv_step(1)
		k += 1
	var pug: Critters.Bagnaskiz = s.threats.pug
	var error: String = ""
	var flinch: String = "undefined"
	var after: String = "undefined"
	var faced_before: String = "undefined"
	var faced_after: String = "undefined"
	if pug == null:
		error = "no pug came"
	else:
		var tries: int = 0
		while tries < 8 and int(tally["bump"]) == 0:
			# Right beside the pug, his back to it.
			for o: Array in BUMP_OFFSETS:
				var dx: float = o[0]
				var dy: float = o[1]
				if s.map.is_walkable(floori(pug.gx + dx), floori(pug.gy + dy)) and not s.map.circle_blocked(pug.gx + dx, pug.gy + dy, 0.22):
					s.teleport(pug.gx + dx, pug.gy + dy)
					Runner.sv().call("face_toward", s.player.gx + dx, s.player.gy + dy)
					break
			k = 0
			while k < 90 and int(tally["bump"]) == 0:
				sv_step(1)
				k += 1
			tries += 1
		flinch = s.player.state
		faced_before = s.player.facing
		input.trigger("bark")
		sv_step(1)
		after = s.player.state
		faced_after = s.player.facing
		sv_step(30)
	var bump: int = tally["bump"]
	var barks: int = tally["barks"]
	var hits: int = tally["hits"]
	check(error == "" and bump >= 1 and flinch == "hurt" and after == "bark" and barks == 1, "bumped by Bagnaskiz, his bark goes out in the flinch (%s)" % (error if error != "" else "%d bump, %s -> %s, %d bark" % [bump, flinch, after, barks]))
	check(error == "" and hits >= 1, "turned to the pug behind him (%s -> %s), the bark hits him (%s hit)" % [faced_before, faced_after, str(hits) if error == "" else "undefined"])


# --- phase 06: the walk's screens (scripts/greenzone-smoke.mjs's play-through, for both editions) --------------------

## The walk's CONTROLS rows (the edition's, ControlsScene's scope "walk") and the story's (the full game's).
const WALK_CONTROLS: Array[String] = ["SWIPE UP: OFF", "SWIPE DOWN: OFF", "DOUBLE TAP: BARK", "RUN: PUSH STICK",
	"BUTTONS: RIGHT HAND", "DEFAULTS", "BACK"]
const STORY_CONTROLS: Array[String] = ["SWIPE UP: SWORD", "SWIPE DOWN: SHIELD", "DOUBLE TAP: BARK", "RUN: PUSH STICK",
	"SWITCHER: ON", "BUTTONS: RIGHT HAND", "DEFAULTS", "BACK"]


## A key pressed and let go (the TS's `page.keyboard.press`: its actions, Input's keyboard map), then `after` steps.
func key(code: String, after: int = 8) -> void:
	key_down(code)
	key_up(code)
	step(after)


## A PixelText's text as it reads (its spans joined).
static func text_of(t: Variant) -> String:
	var out: String = ""
	var content: Variant = (t as Object).get("content") if t is Object else null
	if content is Array:
		for span: Variant in content:
			if span is Dictionary:
				out += str((span as Dictionary).get("text", ""))
	elif content is String:
		out = content
	return out


## Steps until the top scene's kind is `kind` (and `extra`, when given, holds), at most `max_steps`.
func until_kind(kind: String, max_steps: int = 900, extra: Callable = Callable()) -> bool:
	for k: int in max_steps:
		if top_kind() == kind and (extra.is_null() or extra.call()):
			return true
		step(1)
	return top_kind() == kind and (extra.is_null() or extra.call())


func _check_controls(from: String, edition: bool) -> void:
	check(top_kind() == "ControlsScene", "CONTROLS opens from %s (%s)" % [from, top_kind()])
	var want: Array = WALK_CONTROLS if edition else STORY_CONTROLS
	var got: PackedStringArray = row_labels(top_menu())
	check(Array(got) == want, "CONTROLS (%s): %s" % [from, " / ".join(got)])
	var help: String = text_of(top().get("help"))
	if edition:
		check(RegEx.create_from_string("SWORD|SHIELD|SWITCH|KNIGHT").search(help) == null,
			"CONTROLS (%s): no knight in the help (%s)" % [from, help.replace("\n", " | ")])


## scripts/greenzone-smoke.mjs's play-through of the walk's screens, step for step where the TS waits (60 steps a
## second), in the Green Zone test edition or (Godot-only) the full game, whose title, OPTIONS and CONTROLS have the
## story's rows and whose Level End counts the story's coins (a new campaign's, phase 06's Flow): the title (its rows,
## the tag fitted, the lives counter; on a 160 px window the shorter tag), OPTIONS (its rows, CONTROLS, Back, ART both
## ways: the title built again in the bank, its zone loaded alone in the edition), PLAY or the briefing (the full game
## until the story: Flow.playWithBriefing), the walk, the pause (its rows, CONTROLS and Back, RESTART and QUIT TO TITLE
## asking first, Escape), Android Back pausing and resuming, the app sent to the background, the band's ambush to its
## end, the exit (the snap, Level End's rows and coins, RETRY and TITLE asking first), RETRY, starving twice to Game Over
## (its rows), QUIT TO TITLE and Back on the title (QUIT: a goodbye on a desktop). The TS's `localStorage` is the run's
## own storage; the 160 px page a window override for a moment; `svback` Game's `back_requested`; `blur` its
## `window_blur`. Not here: the full game's debug options in the edition (one run has one set of options:
## test_green_zone_edition.gd checks that the edition's entry reads none).
func group_menus_walk() -> bool:
	var edition: bool = Edition.is_greenzone()
	var errors_before: int = _counter.errors.size()
	var f: WalkFlow = flow()
	if not check(f != null, "a flow (%s)" % [f]):
		return false
	_fresh_page(f)
	# The title.
	if not check(until_kind("TitleScene", 1800), "boots to the title (%s)" % top_kind()):
		return false
	step(150)
	var title: TitleScene = top() as TitleScene
	var title_rows: PackedStringArray = row_labels(title.menu)
	var want_rows: Array = ["PLAY", "OPTIONS", "QUIT"] if edition else ["NEW GAME", "CONTINUE", "COUCH", "OPTIONS",
		"GLOSSARY", "QUIT"]
	check(Array(title_rows) == want_rows, "title rows: %s" % " / ".join(title_rows))
	if edition:
		var tag: String = text_of(title.tag)
		check(tag == "TEST: THE GREEN ZONE" and title.tag.visible and title.lives_counter.visible
			and title.tag.text_width <= title.w - 4, "the test tag and the lives counter: %s, %s px of %s" % [tag,
			JsNumber.to_str(title.tag.text_width), JsNumber.to_str(title.w)])
		# A window 160 px wide (under DISPLAY.MIN_WIDTH: the view is 160 px wide): the shorter tag, inside the screen.
		var was: Vector2i = Game.window_override
		Game.window_override = Vector2i(160, 568)
		game.resize()
		step(1)
		var narrow: String = text_of(title.tag)
		check(title.w == 160.0 and narrow == "TEST: GREEN ZONE" and title.tag.text_width <= title.w - 4,
			"a 160 px screen: the tag fits (%s, %s px of %s)" % [narrow, JsNumber.to_str(title.tag.text_width), JsNumber.to_str(title.w)])
		Game.window_override = was
		game.resize()
		step(1)
	else:
		check(title.tag == null and title.lives_counter.visible, "no tag in the full game; the lives counter")
	# OPTIONS: its rows; CONTROLS; ART switches the bank (both ship the Green Zone).
	top_action("options").call()
	step(36)
	check(top_kind() == "OptionsScene", "OPTIONS opens (%s)" % top_kind())
	var option_rows: PackedStringArray = row_labels(top_menu())
	var want_options: Array = ["SOUND: ON", "MUSIC: 70%", "SOUNDS: 70%"]
	if not edition:
		want_options.append_array(["KNIGHT (MEDIUM)", "TEXT: NORMAL"])
	want_options.append("CONTROLS")
	if not edition:
		want_options.append_array(["LEVELS (REPLAY)", "WONDERS BOOK"])
	want_options.append_array(["ART: NEW (TEST)", "WORLD: FLAT", "LANDSCAPE: ON", "BACK"])
	check(Array(option_rows) == want_options, "OPTIONS rows: %s" % " / ".join(option_rows))
	select_row(top_menu(), row_index(top_menu(), "CONTROLS"))
	key("Enter", 30)
	_check_controls("OPTIONS", edition)
	game.back_requested.emit()
	step(24)
	check(top_kind() == "OptionsScene", "Back closes CONTROLS (%s)" % top_kind())
	select_row(top_menu(), row_index(top_menu(), "ART:", true))
	key("Enter", 18)
	check(row_labels(top_menu()).has("ART: CURRENT"), "ART toggles to CURRENT")
	key("Escape")
	var bank_is: Callable = func(bank: String) -> bool: return Runner.sv().call("art")["bank"] == bank
	check(until_kind("TitleScene", 900, bank_is.bind("current")), "leaving OPTIONS: the title in the classic art (%s)" % top_kind())
	step(90)
	var art_current: Dictionary = Runner.sv().call("art")
	_check_art(art_current, "current", edition)
	top_action("options").call()
	step(30)
	select_row(top_menu(), row_index(top_menu(), "ART:", true))
	key("Enter", 12)
	key("Escape")
	check(until_kind("TitleScene", 900, bank_is.bind("new")), "ART back to vibrant, the title again (%s)" % top_kind())
	step(90)
	_check_art(Runner.sv().call("art"), "new", edition)
	# PLAY (selected first) -> the briefing -> the walk. (The full game until the story: the briefing as the story's 1.0
	# opens it, Flow.playGreenZone's playWithBriefing.)
	if edition:
		key("Enter")
	else:
		f.glitch(func() -> void: f.play_with_briefing(1))
	check(until_kind("BriefingScene"), "PLAY opens the briefing (%s)" % top_kind())
	step(90)
	game.input.push_tap(100, 250)
	step(24)
	game.input.push_tap(100, 250)
	var playing: Callable = func() -> bool: return walk_scene() != null and walk_scene().active
	check(until_kind("GameScene", 900, playing), "the walk starts (%s)" % top_kind())
	key_down("KeyW")
	wait_ms(1200)
	key_up("KeyW")
	wait_ms(300)
	# The pause: its rows, CONTROLS, RESTART and QUIT TO TITLE ask first; Escape resumes.
	key("Escape", 24)
	check(top_kind() == "PauseScene", "Escape pauses the walk (%s)" % top_kind())
	var pause_rows: PackedStringArray = row_labels(top_menu())
	check(Array(pause_rows) == ["RESUME", "RESTART", "SOUND: ON", "MUSIC: 70%", "SOUNDS: 70%", "CONTROLS", "QUIT TO TITLE"],
		"pause rows: %s" % " / ".join(pause_rows))
	for k: int in 5:
		key("ArrowDown")
	key("Enter", 30)
	_check_controls("the pause", edition)
	game.back_requested.emit()
	step(24)
	check(top_kind() == "PauseScene", "Back: CONTROLS back to the pause (%s)" % top_kind())
	for k: int in 4:
		key("ArrowUp")
	key("Enter", 24)
	check(top_kind() == "ConfirmScene", "RESTART asks first (%s)" % top_kind())
	key("Escape", 18)
	check(top_kind() == "PauseScene", "NO (Escape): back to the pause (%s)" % top_kind())
	for k: int in 5:
		key("ArrowDown")
	key("Enter", 24)
	check(top_kind() == "ConfirmScene", "QUIT TO TITLE asks first (%s)" % top_kind())
	key("Escape", 18)
	key("Escape", 24)
	check(top_kind() == "GameScene", "Escape resumes (%s)" % top_kind())
	# Android Back pauses, then resumes; the app sent to the background (blur) pauses.
	game.back_requested.emit()
	step(24)
	var back_pause: String = top_kind()
	game.back_requested.emit()
	step(24)
	var back_resume: String = top_kind()
	check(back_pause == "PauseScene" and back_resume == "GameScene", "Back pauses (%s) and resumes (%s)" % [back_pause, back_resume])
	game.window_blur.emit()
	step(24)
	check(top_kind() == "PauseScene", "the app to the background (blur) pauses (%s)" % top_kind())
	key("Escape", 24)
	# The band's ambush (Jack and Watson): voices, NOW!, the rush, to the end.
	var phase: Callable = func() -> String:
		var s: GameScene = walk_scene()
		return str(s.debug_state()["ambush"]) if s != null else ""
	walk_scene().teleport(58.9, 57.5)
	wait_ms(1500)
	walk_scene().teleport(51.1, 48.6)
	wait_ms(2000)
	key_down("KeyW")
	var k2: int = 0
	while k2 < 60 and phase.call() == "voices":
		wait_ms(50)
		k2 += 1
	key_up("KeyW")
	wait_ms(450)
	k2 = 0
	while k2 < 200 and phase.call() != "done":
		wait_ms(50)
		k2 += 1
	check(phase.call() == "done", "the ambush plays to the end (%s)" % phase.call())
	# The exit: the supervillained snap, then Level End: RETRY and TITLE, the run's coins (and the story's in the full
	# game).
	var s: GameScene = walk_scene()
	s.player.invulnerable = 99
	s.rules.stats.coins = 10
	s.teleport(s.map.exit.x + 1.2, s.map.exit.y + 1.2)
	key_down("KeyW")
	wait_ms(700)
	key_up("KeyW")
	check(until_kind("SupervillainedScene"), "the exit: the supervillained snap (%s)" % top_kind())
	check(until_kind("LevelEndScene"), "then Level End (%s)" % top_kind())
	wait_ms(4200)
	var end_rows: PackedStringArray = row_labels(top_menu())
	check(Array(end_rows) == ["RETRY", "TITLE"], "Level End rows: %s" % " / ".join(end_rows))
	var lines: Array = top().get("lines")
	var coins: String = text_of(lines[3]) if lines.size() > 3 else ""
	var coins_re: String = "^COINS\\s+10\\z" if edition else "^COINS\\s+10  \\(10\\)\\z"
	check(RegEx.create_from_string(coins_re).search(coins) != null, "Level End: the run's coins%s (%s)" % [
		", no total" if edition else " and the story's (a new campaign's 0)", coins])
	key("Enter", 24)
	check(top_kind() == "ConfirmScene", "RETRY asks first (%s)" % top_kind())
	var retry_ask: String = text_of(top().get("text"))
	check(("COIN" in retry_ask) != edition, "RETRY's question %s coins (%s)" % ["does not mention" if edition else "mentions", retry_ask])
	key("Escape", 18)
	key("ArrowDown")
	key("Enter", 24)
	check(top_kind() == "ConfirmScene", "TITLE asks first (%s)" % top_kind())
	key("Escape", 18)
	check(top_kind() == "LevelEndScene", "NO: back to Level End (%s)" % top_kind())
	# RETRY (YES), then starving twice: Game Over.
	key("ArrowUp")
	key("Enter", 18)
	key("ArrowUp")
	key("Enter")
	var again: Callable = func() -> bool:
		return walk_scene() != null and walk_scene().active and walk_scene().rules.stats.time < 2
	check(until_kind("GameScene", 900, again), "RETRY, YES: the walk again (%s)" % top_kind())
	wait_ms(500)
	for k: int in 2:
		var w: GameScene = walk_scene()
		if w == null:
			break
		w.player.invulnerable = 0
		w.rules.hunger.value = 0.01
		wait_ms(900)
	check(until_kind("GameOverScene"), "starving twice: Game Over (%s)" % top_kind())
	wait_ms(1500)
	var over_rows: PackedStringArray = row_labels(top_menu())
	check(Array(over_rows) == ["RETRY", "QUIT TO TITLE"], "Game Over rows: %s" % " / ".join(over_rows))
	# QUIT TO TITLE (YES); Back on the title is QUIT (a goodbye on a desktop).
	key("ArrowDown")
	key("Enter", 18)
	key("ArrowUp")
	key("Enter")
	check(until_kind("TitleScene"), "QUIT TO TITLE, YES: the title (%s)" % top_kind())
	wait_ms(1200)
	game.back_requested.emit()
	wait_ms(500)
	check(top_kind() == "GoodbyeScene", "Back on the title: QUIT (%s)" % top_kind())
	game.back_requested.emit()
	wait_ms(500)
	check(title_shown(), "Back closes the goodbye card (%s)" % top_kind())
	var logged: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	check(logged.is_empty(), "no error logged (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	return true


## The TS's fresh page: no saved settings (the run's storage emptied, the defaults applied and saved: the sound levels,
## the controls, LANDSCAPE, the WORLD look, the difficulty), the default art bank, and the title built again, on the run's
## stream, unless the game is fresh already (a group run alone). A group run after others (`godot:smoke` without names)
## finds what they changed.
func _fresh_page(f: WalkFlow) -> void:
	Runner._clear_dir(Storage.dir)
	var fresh: Settings = Settings.load_settings()
	var s: Settings = game.settings
	var same: bool = JsJson.stringify(s) == JsJson.stringify(fresh) \
		and game.world_look == fresh.world and game.difficulty == fresh.difficulty \
		and EnvironmentArt.environment_art_bank() == EnvironmentArt.chosen_art_bank(fresh.new_art, "") \
		and top_kind() == "TitleScene" and game.scenes.all.size() == 2
	if same:
		return
	game.settings = fresh
	game.update_settings(func(_st: Settings) -> void: pass)
	game.set_world_look(fresh.world)
	game.set_difficulty(fresh.difficulty)
	EnvironmentArt.preload_environment_art(EnvironmentArt.chosen_art_bank(fresh.new_art, ""))
	var seed_args: PackedStringArray = PackedStringArray()
	if args.seed_value != "":
		seed_args.append("--seed=" + args.seed_value)
	SvRandom.seed_from_args(seed_args)
	f.to_title()
	step(1)


## `__sv.art()` after the title was built again in `bank`: that bank, its zone loaded (in the edition the Green Zone's
## alone: its cut manifests), no warning.
func _check_art(art: Dictionary, bank: String, edition: bool) -> void:
	var zones: Array = art.get("loadedZones", [])
	var warnings: Array = art.get("warnings", [])
	var ok: bool = art.get("bank") == bank and warnings.is_empty() and zones.has("ch01_greenzone")
	if edition:
		ok = ok and zones == ["ch01_greenzone"]
	check(ok, "%s bank: %s (%s)" % [bank, "the Green Zone zone alone" if edition else "the Green Zone zone", JsJson.stringify(art)])


# --- phase 07: the story's sub-levels ---------------------------------------------------------------------------------

## story-smoke.mjs's loop: at most this many skips of a sub-level (more is a failure here: a step that will not end).
const SKIP_GUARD: int = 400
## Its waits as steps: 250 ms after `debugPlay`, then 90 ms between two skips (WAIT_STEPS_PER_SECOND).
const SKIP_FIRST_STEPS: int = 15
const SKIP_EVERY_STEPS: int = 6
## The playtest's batch (scripts/playtest.mjs STEPS: 10 s of game time per call) and its time cap per sub-level
## (MAX_SUB_SECONDS, `--max`).
const AUTO_BATCH: int = 600
const AUTO_MAX_SECONDS: float = 420


## The story (Sv.story, the full game's StoryPlay until StoryFlow comes in 09), or null.
func story() -> StoryPlay:
	var bridge: Node = Runner.sv()
	var s: Variant = bridge.get("story") if bridge != null else null
	return s as StoryPlay if s is StoryPlay else null


## The story scene on top while it plays the sub-level `id`, or null.
func story_on_top(id: String) -> StoryScene:
	var t: SvScene = top()
	return t as StoryScene if t is StoryScene and (t as StoryScene).sub.id == id else null


## `--story=<id>`: the sub-level played as the TS smoke plays it (by skips), or by the autopilot with `--auto=1`; the
## textures it asked for and missed fail it too, every miss since the boot: the boot played this very sub-level
## (main_game.gd plays `--story` at boot, as the TS page opened at `?story=`) and no title, so a texture its start misses
## is a miss of this sub-level (a registry warns once per name: it is not missed again by the run's own play).
func run_story(id: String) -> bool:
	print("smoke %s" % id)
	var s: StoryPlay = story()
	if not check(s != null, "the full game's story (Sv.story)"):
		return false
	var start: Callable = func() -> void: s.debug_play(id)
	var played: bool = play_auto(start, id) if args.auto != "" else play_skipping(start, id)
	var missing: PackedStringArray = missing_textures()
	check(missing.is_empty(), "no texture missing (%s)" % (_first(missing) if not missing.is_empty() else "none"))
	return played and failures.is_empty()


## story-smoke.mjs's sub-level loop: `start` (its `debugPlay(id)`), 250 ms, then while the sub-level `id` is on top: its
## state read, 90 ms, `debugSkip()`; the kinds of the steps seen printed as the TS prints them. Fails (and stops) on an
## error logged, and when the 400 skips are reached or the script did not run to its end (`finished`) before it left.
func play_skipping(start: Callable, id: String) -> bool:
	var errors_before: int = _counter.errors.size()
	start.call()
	step(SKIP_FIRST_STEPS)
	var steps: int = 0
	var seen: Array[String] = []
	var finished: bool = false
	var guard: int = 0
	while guard < SKIP_GUARD:
		var on: StoryScene = story_on_top(id)
		if on == null:
			break
		var d: Dictionary = on.debug_state()
		if d["step"] != null and not seen.has(str(d["step"])):
			seen.append(str(d["step"]))
		finished = finished or bool(d["finished"])
		step(SKIP_EVERY_STEPS)
		on = story_on_top(id)
		if on != null:
			on.debug_skip()
		steps += 1
		guard += 1
		if _counter.errors.size() > errors_before:
			break
	var kinds: String = ",".join(seen)
	var logged: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	if not logged.is_empty():
		return fail("%s after %d steps: %s" % [id, steps, " | ".join(logged)])
	if not check(guard < SKIP_GUARD, "%s: off the stage before %d skips (%d steps [%s])" % [id, SKIP_GUARD, steps, kinds]):
		return false
	if not check(finished, "%s: the script ran to its end (%d steps [%s])" % [id, steps, kinds]):
		return false
	print("ok   %s  %d steps  [%s]" % [id, steps, kinds])
	return true


## The sub-level `id` played by the autopilot (the story's `autopilot` set: `--auto=1`, or the group's own) to its end, as
## the playtest plays it: `start`, then batches of AUTO_BATCH steps until the story's log has the sub-level (StoryFlow's
## finishSub logs it at once). Fails (and stops) on an error logged, and when the scene's clock passes the cap (`--max`,
## AUTO_MAX_SECONDS) before the end: the step it was on is named.
func play_auto(start: Callable, id: String) -> bool:
	var s: StoryPlay = story()
	if not check(s != null and s.autopilot != null, "%s: the autopilot is on (--auto=1)" % id):
		return false
	# `Number(args.max ?? 420)` (JsJson.string_to_number); a cap that is not a number keeps the default here (the
	# playtest's would never stop the sub-level).
	var cap: float = AUTO_MAX_SECONDS
	var asked: Variant = args.param("max")
	if asked != null and not is_nan(JsJson.string_to_number(asked as String)):
		cap = JsJson.string_to_number(asked as String)
	var errors_before: int = _counter.errors.size()
	var logged_before: int = s.play_log.size()
	start.call()
	var last: String = ""
	while true:
		for k: int in range(0, AUTO_BATCH, Runner.BATCH):
			step(Runner.BATCH)
			if _logged(s, logged_before, id) or _counter.errors.size() > errors_before:
				break
		var errors: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
		if not errors.is_empty():
			return fail("%s under the autopilot: %s" % [id, " | ".join(errors)])
		if _logged(s, logged_before, id):
			break
		var on: StoryScene = story_on_top(id)
		if on == null:
			return fail("%s under the autopilot: it left the stage unfinished (%s on top)" % [id, top_kind()])
		var d: Dictionary = on.debug_state()
		last = "%s %ss %s" % [d["sub"], JsNumber.to_str(float(d["time"])), d["step"]]
		if float(d["time"]) > cap:
			return fail("%s under the autopilot: not over after %s s (%s)" % [id, JsNumber.to_str(cap), last])
	var entry: Dictionary = _log_entry(s, logged_before, id)
	print("ok   %s  under the autopilot: %s s, %s" % [id, JsNumber.to_str(float(entry["time"])),
		JsJson.stringify(entry["metrics"])])
	return true


## Whether the story's log has an entry for `id` from index `from` on.
static func _logged(s: StoryPlay, from: int, id: String) -> bool:
	return not _log_entry(s, from, id).is_empty()


static func _log_entry(s: StoryPlay, from: int, id: String) -> Dictionary:
	for k: int in range(from, s.play_log.size()):
		if s.play_log[k]["id"] == id:
			return s.play_log[k]
	return {}


## The group `story-ui` (no TS twin: the story's sub-levels are proven on DEBUG > STORY UI's development sub-level while
## no chapter is ported): from the title, DEBUG > PLAY SCENE lists the ported sub-levels (none in 07: one row saying
## so; level 1's 1.0 to 1.5 from 08, DebugMenuScene.scene_ids) and its BACK comes back; from 08 its 1.0 row (picked as
## a player picks it) starts the Green Zone walk as the story plays it (the briefing over the walk), and QUIT TO TITLE
## comes back to the title; the STORY UI's sub-level played as the TS smoke plays a sub-level (skips) back to the
## DEBUG menu; then by the autopilot (DEFAULT_POLICY) to its end (logged, then the ending, as the playtest's last
## sub-level), back to the DEBUG menu; no error logged.
func group_story_ui() -> bool:
	var errors_before: int = _counter.errors.size()
	step(30)
	var s: StoryPlay = story()
	if not check(s != null, "the full game's story (Sv.story)"):
		return false
	if not open_debug_menu():
		return false
	# PLAY SCENE: the list of the ported sub-levels.
	if not open_row("PLAY SCENE"):
		return false
	var list: DebugListScene = top() as DebugListScene
	var ids: PackedStringArray = PackedStringArray(DebugMenuScene.scene_ids())
	var names: String = ",".join(list.names) if list != null else ""
	var rows: PackedStringArray = row_labels(list.menu) if list != null else PackedStringArray()
	# None ported (07): one row saying so, then BACK; else the sub-levels' ids, a page at a time.
	var listed: bool = names == ",".join(ids) if not ids.is_empty() \
		else names == DebugMenuScene.NONE_PORTED and ",".join(rows) == DebugMenuScene.NONE_PORTED + ",BACK"
	check(list != null and listed, "PLAY SCENE lists the ported sub-levels (%s: %s)" % [names, ", ".join(rows)])
	press("back", 30)
	if not check(debug_menu_shown(), "its Back comes back to the DEBUG menu (%s)" % top_kind()):
		return false
	# Level 1 ported (08): its 1.0 row starts the Green Zone walk (the briefing over it), as `?story=1.0` does.
	if ids.has("1.0"):
		if not open_row("PLAY SCENE") or not open_row("1.0", true):
			return false
		var on_walk: Callable = func() -> bool:
			var all: Array[SvScene] = game.scenes.all
			return all.size() == 2 and all[0] is GameScene and not (all[0] as GameScene).active
		check(until_kind("BriefingScene", 120, on_walk), "PLAY SCENE 1.0: the Green Zone walk, its briefing first (%s of %d)"
			% [top_kind(), game.scenes.all.size()])
		flow().quit_to_title()
		var k: int = 0
		while k < 120 and not title_shown():
			step(1)
			k += 1
		if not check(title_shown(), "QUIT TO TITLE: the title (%s)" % top_kind()) or not open_debug_menu():
			return false
	# The STORY UI's sub-level by skips, as the TS smoke plays a sub-level; its end goes back to the DEBUG menu.
	var sub_id: String = StoryUiScene.SUB.id
	var start: Callable = func() -> void: s.start_sub(StoryUiScene.CHAPTER, StoryUiScene.SUB)
	if not play_skipping(start, sub_id):
		return false
	check(until_kind("DebugMenuScene", 120, debug_menu_shown), "the end goes back to the DEBUG menu (%s)" % top_kind())
	check(CampaignRules.is_complete(s.state, sub_id), "the sub-level is marked complete in the story's campaign")
	# By the autopilot (DEFAULT_POLICY: the first choice, skill 0.7), to its end.
	var was: Autopilot.PilotPolicy = s.autopilot
	s.autopilot = Autopilot.PilotPolicy.new()
	var played: bool = play_auto(start, sub_id)
	s.autopilot = was
	if not played:
		return false
	var entry: Dictionary = _log_entry(s, 0, sub_id)
	check(not entry.is_empty() and entry["skipped"] == false and float((entry["meters"] as Dictionary)["sentiment"]) == 10.0,
		"the autopilot's log: not skipped, the costly option paid (%s)" % JsJson.stringify(entry))
	check(until_kind("DebugMenuScene", 120, debug_menu_shown), "then the ending, back to the DEBUG menu (%s)" % top_kind())
	check(not s.play_log.is_empty() and s.play_log[s.play_log.size() - 1]["id"] == "ending",
		"the ending logged after it (%s)" % JsJson.stringify(s.play_log))
	var logged: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	check(logged.is_empty(), "no error logged (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	return true
