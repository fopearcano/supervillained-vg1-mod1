## New, no TS twin: the smoke runner (`--runner=smoke [--group=<name>]`, headless: scripts/godot/smoke.sh), the Godot
## side of scripts/story-smoke.mjs: each group plays part of the game through the input (Input.trigger and steps) and
## checks what the scenes and the saved data show; a group fails on a failed check, on an error logged (Runner) and on
## a missing texture. `--group` runs one group; without it every group runs, one after the other in one game. Phase 02
## has `menus-basic` and `debug-menu`; phase 03 `textures` (every build of the texture registry: both art banks, every
## palette and every map's buildings), `sprites` (DEBUG > SPRITES: the sprite viewer of every character) and `sounds`
## (DEBUG > SOUNDS: every effect and track played, on an unlocked engine of its own: the game's stays locked); phase 04
## `stages` (DEBUG > STAGES: every stage walked in both art banks and each WORLD look); later phases add the TS smoke's
## groups (walk 05, menus and progress 09, trick, toll, band, kit 10, keys 11-12, the rest 15)
## and the story's sub-levels.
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
}

## The `stages` group: the WORLD looks each stage is walked in, and how many steps (WalkRunner.WALK_INPUT's 600 in each:
## the 204 walks take about 85 s headless, well under the 3 minutes past which the curved looks would walk fewer).
const STAGE_LOOKS: Dictionary[String, int] = {"flat": 600, "curved": 600, "globe": 600}
## The art banks each stage is built in (the default first).
const STAGE_BANKS: Array[String] = ["new", "current"]


func run() -> bool:
	var names: Array[String] = []
	if args.group != "":
		if not GROUPS.has(args.group):
			return fail("smoke: no group \"%s\" (%s)" % [args.group, ", ".join(GROUPS.keys())])
		names.append(args.group)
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


## The debug menu's OPTIONS (phase 02's acceptance check; story-smoke.mjs's menu checks over the title come in 09):
## OPTIONS opens from the debug menu, SOUND and TEXT change by the keys' actions (rows found by their labels), Back
## (the action `back`, Escape's) closes OPTIONS and shows the debug menu again, and the saved settings hold the new
## values. Needs the debug menu (automation/debug_menu.gd, kind "DebugMenuScene", with `actions["options"]`) as the
## boot scene, and the story's TEXT row in its OPTIONS.
func group_menus_basic() -> bool:
	step(30)
	if not check(top_kind() == "DebugMenuScene", "the game boots on the debug menu (%s)" % top_kind()):
		return false
	var was_muted: bool = game.settings.muted
	var was_speed: String = game.settings.text_speed
	var open_options: Callable = top_action("options")
	if not check(open_options.is_valid(), "the debug menu has actions[\"options\"]"):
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
	# Back closes OPTIONS and shows the debug menu again.
	press("back", 60)
	var t: SvScene = top()
	check(top_kind() == "DebugMenuScene" and t != null and t.root.visible,
		"Back closes OPTIONS and shows the debug menu again (%s)" % top_kind())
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


## The debug menu's other rows (no TS twin: it stands for the title until phase 06; README D13): CONTROLS opens the
## story's CONTROLS and BACK comes back; CONFIRM asks with NO selected, and NO and YES both close it; QUIT says goodbye
## (a desktop or a browser cannot close the app; on Android it closes) and the card closes; Android Back on the debug
## menu is QUIT; and OPTIONS' rows the story adds or that act on later systems (DIFFICULTY, MUSIC, ART, WORLD,
## LANDSCAPE, its CONTROLS, BACK) change what they show and the settings saved.
func group_debug_menu() -> bool:
	step(30)
	if not check(debug_menu_shown(), "the debug menu is on top (%s)" % top_kind()):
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
	# Android Back on the debug menu: QUIT (main.gd hands Game's back_requested to the top scene's back()).
	game.back_requested.emit()
	step(30)
	check(top_kind() == "GoodbyeScene", "Android Back on the debug menu is QUIT (%s)" % top_kind())
	game.back_requested.emit()
	step(30)
	check(debug_menu_shown(), "Android Back closes the goodbye card (%s)" % top_kind())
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
	# OPTIONS > CONTROLS, BACK comes back to OPTIONS; OPTIONS' BACK to the debug menu.
	open_row("CONTROLS")
	check(top_kind() == "ControlsScene", "OPTIONS > CONTROLS opens (%s)" % top_kind())
	press("back", 30)
	check(top_kind() == "OptionsScene", "Back comes back to OPTIONS (%s)" % top_kind())
	open_row("BACK")
	check(debug_menu_shown(), "OPTIONS' BACK shows the debug menu again (%s)" % top_kind())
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
	if not check(debug_menu_shown(), "the debug menu is on top (%s)" % top_kind()):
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
	if not check(debug_menu_shown(), "the debug menu is on top (%s)" % top_kind()):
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
	if not check(debug_menu_shown(), "the debug menu is on top (%s)" % top_kind()):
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
