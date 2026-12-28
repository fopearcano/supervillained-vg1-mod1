## New, no TS twin: the smoke runner (`--runner=smoke [--group=<name>]`, headless: scripts/godot/smoke.sh), the Godot
## side of scripts/story-smoke.mjs: each group plays part of the game through the input (Input.trigger and steps) and
## checks what the scenes and the saved data show; a group fails on a failed check, on an error logged (Runner) and on
## a missing texture. `--group` runs one group (`--group=a,b`: those, one after the other in one game, as the full run
## chains them); without it every group runs, one after the other in one game. Phase 02
## has `menus-basic` and `debug-menu`; phase 03 `textures` (every build of the texture registry: both art banks, every
## palette and every map's buildings), `sprites` (DEBUG > SPRITES: the sprite viewer of every character) and `sounds`
## (DEBUG > SOUNDS: every effect and track played, on an unlocked engine of its own: the game's stays locked); phase 04
## `stages` (DEBUG > STAGES: every stage walked in both art banks and each WORLD look); phase 05 `walk` (the TS smoke's
## walk checks: the band's ambush, Bagnaskiz's attack, the bark-back); phase 09 `progress`, `menus` (its story part:
## the walk's is `menus-walk`, phase 06) and `controls` (the TS smoke's groups of those names, the ported levels standing
## for the later ones they play: 2.3 itself in `controls` since phase 10; `progress`'s version-2 save goes on to 4.2 as
## the TS's since phase 11, and `progress` plays 6.1 as the TS's since phase 12, 2.1 standing in for it before); phase
## 10 `trick`, `toll` (automation/smoke_fights.gd) and `band`, `kit` (automation/smoke_band.gd; since phase 11 `trick`
## plays 4.3's errand and `band` 4.1's trumpeter, as the TS's; since phase 12 `trick` 6.3's errand too, `toll` 6.1's
## and 5.2's, `band` 5.5's chalk stub; since phase 13 `toll` 7.9's errand, `band` 7.3's cook's pot and 7.7's mail
## rings; since phase 14 `band` 8.2's radiator, the finale and its save with the drummer, as the TS's: no level stands
## in for another any more); phase 11 `keys` (the TS's keyChecks: the parade of 4.1; since phase 12 the letter 5.4 and
## the rumour 6.2 as the TS's, since phase 13 the flying bridge of the real 7.7, DEBUG > GAMES' BRIDGE (7.7) row
## standing for it in phase 12); phase 15 the checks on other pages of the same storage, each the game's own start
## again (`menus`: the saved ART at the next start, `?art=`, `?difficulty=`, `?world=` visits; the edition's `menus-walk`:
## the full game's debug URLs ignored; `_open_context`, `_open_page`, `_close_page`, `_close_context`) and the default run
## below.
##
## Phase 07, the story's sub-levels: `--story=<id>` (`npm run smoke -- <id>...`: scripts/godot/smoke.sh runs one
## for each id) plays that sub-level as scripts/story-smoke.mjs plays each one (`play_skipping`: `debugPlay`, then every
## few frames `debugSkip()` until the sub-level is no longer on top), failing on a logged error (a missing marker, an
## unknown actor, `checkSpot`'s error...), a missing texture, the 400 skips reached, or a script that never got to its
## end; with `--auto=1` (and `--skill`, `--ending`, `--choice`, as the TS's `?auto=1&skill=...`) the autopilot plays it to
## its end instead (`play_auto`: the playtest's batches of 600 steps; failing as above, or when it has not ended after
## the playtest's time cap, `--max` seconds of the scene's clock, 420 by default). The sub-levels are those of the
## chapters (Sv.story_ids: all eight levels since phase 14); `UI` is DEBUG > STORY UI's development sub-level
## (StoryFlow.debug_play). The group `story-ui` (in every full run, so in `npm run verify`) proves both ways on
## that sub-level (since phase 09 its end is StoryFlow's end of a level), and DEBUG > PLAY SCENE's list.
##
## Phase 15, the default run (`npm run smoke` with no names: every sub-level in one page, then the nine groups):
## `--sub-levels` (`run_sub_levels`; scripts/godot/smoke.sh runs it for the name `all`, and first of its three runs
## without names: the sub-levels, then every group of the full game, then the edition's) plays every sub-level of
## Sv.story_ids in story order in this one game, as story-smoke.mjs's loop plays them in its one page: the storage
## emptied first (its `localStorage.clear()`; the campaign then grows as the skipped sub-levels save it, as the TS's
## does), each one played as `--story=<id>` plays one (`play_skipping`, or `play_auto` with `--auto=1`) with a line of
## its own, failing on its own errors and missing textures alone (the TS empties its error list at each id), every one
## played even after one failed, and a last line counting the failures (the TS's `N failure(s)`). (Not `--story=all`:
## main_game.gd plays the run's `--story` at boot, and would warn of a sub-level "all" and open the story's menu.)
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
	"progress": "group_progress",
	"menus": "group_menus",
	"keys": "group_keys",
	"controls": "group_controls",
	"trick": "group_trick",
	"toll": "group_toll",
	"band": "group_band",
	"kit": "group_kit",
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
	if args.flag("sub-levels"):
		return run_sub_levels()
	if args.story != "":
		return run_story(args.story)
	var names: Array[String] = []
	var edition: bool = Edition.is_greenzone()
	if args.group != "":
		# Godot-only: `--group=a,b` plays those groups one after the other in one game, as the full run chains them.
		for g: String in args.group.split(","):
			if not GROUPS.has(g):
				return fail("smoke: no group \"%s\" (%s)" % [g, ", ".join(GROUPS.keys())])
			if edition and not EDITION_GROUPS.has(g):
				return fail("smoke: the group \"%s\" is not the edition's (%s)" % [g, ", ".join(EDITION_GROUPS)])
			names.append(g)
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
		# (An engine standing in for the game's, a group stopped half way: the game's own back.)
		_audio_back()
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
## LANDSCAPE, its CONTROLS, BACK) change what they show and the settings saved; since phase 11 DEBUG > GAMES
## (automation/smoke_games.gd: every game started from its list, its board drawn, the parade played to its end).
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
	# DEBUG > GAMES (phase 11; automation/smoke_games.gd): each game starts on its stage, its board draws, no texture
	# missing; the parade played to its end (TRY AGAIN, GO ON); back to the title.
	return SmokeGames.new(self).games()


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

	# Godot-only: the same fright on an Android phone, a thumb resting on the joystick meanwhile.
	play_walk()
	wait_ms(900)
	_resting_thumb_checks()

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


## A finger's touch at a logical place, as Android's engine sends it (SvInput.handle_event): down or up, `long_press` the
## flag of the second "pressed" it sends for a finger that rests still.
func _finger(index: int, down: bool, lx: float, ly: float, long_press: bool = false) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.pressed = down
	e.long_press = long_press
	e.position = Vector2(_window_x(lx), _window_y(ly))
	game.input.handle_event(e, game.time)


## The finger `index`, already down, moved to a logical place.
func _finger_drag(index: int, lx: float, ly: float) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = index
	e.position = Vector2(_window_x(lx), _window_y(ly))
	game.input.handle_event(e, game.time)


## Godot-only, group_walk: frightened by the band he barks back with the other thumb while a thumb rests on the joystick,
## waiting to be free; Android sends that resting finger again, pressed (Godot 4.8's long press). That thumb must still
## drive him, and so must the next one, here and (the joystick is the game's, not the scene's) in every scene after.
func _resting_thumb_checks() -> void:
	var s: GameScene = walk_scene()
	var z: InputTypes.Zone = game.input.joystick_zone
	var x: float = JsMath.round(z.x + z.w / 3)
	var y: float = JsMath.round(z.y + z.h * 0.7)
	s.teleport(51.1, 48.6)
	_finger(0, true, x, y)
	_finger_drag(0, x, y - Config.INPUT.JOYSTICK_RADIUS)
	var k: int = 0
	while k < 600 and s.ambush.director.phase != "scare":
		sv_step(1)
		k += 1
	var frozen: String = s.player.state
	_finger(0, false, x, y - Config.INPUT.JOYSTICK_RADIUS)
	var bark: InputTypes.VirtualButton = game.input.buttons.get("bark")
	_finger(1, true, bark.x, bark.y)
	sv_step(4)
	var barked: String = s.player.state
	_finger(1, false, bark.x, bark.y)
	# The thumb back down, at rest; half a second on, Android's second "pressed" for it.
	_finger(0, true, x, y)
	sv_step(30)
	_finger(0, true, x, y, true)
	sv_step(60)
	var moved: Array[float] = []
	for n: int in 2:
		var x0: float = s.player.gx
		var y0: float = s.player.gy
		if n == 1:
			_finger(0, true, x, y)
		_finger_drag(0, x + Config.INPUT.JOYSTICK_RADIUS * (1.0 if n == 0 else -1.0), y)
		sv_step(40)
		moved.append(_fixed(JsMath.hypot(s.player.gx - x0, s.player.gy - y0), 1))
		_finger(0, false, x, y, n == 0)
		sv_step(10)
	game.input.using_touch = false
	check(frozen == "scared" and barked == "bark" and moved[0] > 1 and moved[1] > 1,
		"a thumb resting through the fright (Android's long press) drives him again, and so does the next (%s -> %s; %s tiles)" % [
		frozen, barked, _join_numbers(moved, ", ")])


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
## `window_blur`. Since phase 15 the full game's debug URLs in the edition (greenzone-smoke.mjs's `${q} ignored: the
## title`): its page sent to each query on its storage is a page of the edition's own start at that query (`_open_page`:
## main_green_zone.gd's `boot`), the title waited for (30 s at most), 800 ms; then the run's page goes on, on its title
## (the TS's page goes back to the edition's address, a fresh title).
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
		# The full game's debug URL parameters do nothing.
		var pages: PageContext = _open_context()
		for q: String in ["?story=7.3", "?skip=game", "?auto=1", "?debug=sprites&char=jack", "?as=bagnaskiz&level=2"]:
			_open_page(pages, q)
			var on_title: bool = until_kind("TitleScene", PAGE_WAIT_STEPS)
			wait_ms(800)
			var t: String = top_kind()
			check(on_title and t == "TitleScene", "%s ignored: the title (%s)" % [q, t])
		_close_context(pages)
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
## stream, unless the game is fresh already (a group run alone). A group run after others (`smoke` without names)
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
	_reseed()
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


## The story (Sv.story, the flow's StoryFlow), or null.
func story() -> StoryFlow:
	var bridge: Node = Runner.sv()
	var s: Variant = bridge.get("story") if bridge != null else null
	return s as StoryFlow if s is StoryFlow else null


## The story scene on top while it plays the sub-level `id`, or null.
func story_on_top(id: String) -> StoryScene:
	var t: SvScene = top()
	return t as StoryScene if t is StoryScene and (t as StoryScene).sub.id == id else null


## The topmost story scene on the stack playing the sub-level `id` (under a screen pushed over it), or null.
func _story_on_stack(id: String) -> StoryScene:
	var all: Array[SvScene] = game.scenes.all
	for i: int in range(all.size() - 1, -1, -1):
		if all[i] is StoryScene and (all[i] as StoryScene).sub.id == id:
			return all[i] as StoryScene
	return null


## `--story=<id>`: the sub-level played as the TS smoke plays it (by skips), or by the autopilot with `--auto=1`; the
## textures it asked for and missed fail it too, every miss since the boot: the boot played this very sub-level
## (main_game.gd plays `--story` at boot, as the TS page opened at `?story=`) and no title, so a texture its start misses
## is a miss of this sub-level (a registry warns once per name: it is not missed again by the run's own play).
func run_story(id: String) -> bool:
	print("smoke %s" % id)
	var s: StoryFlow = story()
	if not check(s != null, "the full game's story (Sv.story)"):
		return false
	return _sub_level(s, id, PackedStringArray()) and failures.is_empty()


## `--sub-levels` (phase 15, see the header): story-smoke.mjs's default loop, every sub-level of Sv.story_ids in story
## order, after the storage was emptied; each failure counted, every sub-level played; true when none failed.
func run_sub_levels() -> bool:
	var s: StoryFlow = story()
	if not check(s != null, "the full game's story (Sv.story)"):
		return false
	# The TS's `localStorage.clear()` once its page is up.
	Runner._clear_dir(Storage.dir)
	var ids: Array[String] = []
	ids.assign(Runner.sv().call("story_ids"))
	if not check(not ids.is_empty(), "the chapters' sub-levels (Sv.story_ids: %d)" % ids.size()):
		return false
	var failed: Array[String] = []
	for id: String in ids:
		print("smoke %s" % id)
		if not _sub_level(s, id, missing_textures()):
			failed.append(id)
	print("smoke sub-levels: %d played, %s" % [ids.size(), "all ok" if failed.is_empty() else "%d failure(s): %s" % [
		failed.size(), ", ".join(failed)]])
	return failed.is_empty()


## One sub-level of `run_story` and `run_sub_levels`: `debugPlay(id)` played by skips (or by the autopilot with
## `--auto=1`); the textures missed meanwhile (those not in `missing_before`) fail it too. True when it passed.
func _sub_level(s: StoryFlow, id: String, missing_before: PackedStringArray) -> bool:
	var before: int = failures.size()
	var start: Callable = func() -> void: s.debug_play(id)
	var played: bool = play_auto(start, id) if args.auto != "" else play_skipping(start, id)
	var missing: PackedStringArray = PackedStringArray()
	for name: String in missing_textures():
		if not missing_before.has(name):
			missing.append(name)
	check(missing.is_empty(), "%s: no texture missing (%s)" % [id, _first(missing) if not missing.is_empty() else "none"])
	return played and failures.size() == before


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
			# Off the top: StoryFlow's end of a level (the snap pushed over the scene, phase 09) leaves it on the stack
			# for a moment; its end is read there (the TS's loop reads no `finished`: a Godot-only check).
			var under: StoryScene = _story_on_stack(id)
			if under != null:
				finished = finished or bool(under.debug_state()["finished"])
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
	var s: StoryFlow = story()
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
static func _logged(s: StoryFlow, from: int, id: String) -> bool:
	return not _log_entry(s, from, id).is_empty()


static func _log_entry(s: StoryFlow, from: int, id: String) -> Dictionary:
	for k: int in range(from, s.play_log.size()):
		if s.play_log[k]["id"] == id:
			return s.play_log[k]
	return {}




## The group `story-ui` (no TS twin: the story's sub-levels were proven on DEBUG > STORY UI's development sub-level
## before a chapter was ported): from the title, DEBUG > PLAY SCENE lists the ported sub-levels (none in 07: one row
## saying so; level 1's 1.0 to 1.5 from 08, DebugMenuScene.scene_ids) and its BACK comes back; its 1.0 row (picked as a
## player picks it) plays the story's 1.0 as StoryFlow.debugPlay plays it (startSub: Flow.playGreenZone, no card: the
## briefing over the walk, the walk the story's, so its pause offers SKIP SCENE), and QUIT TO TITLE comes back to the
## title. Phase 09: the STORY UI's sub-level (`story.start_sub(StoryUiScene.CHAPTER, StoryUiScene.SUB)`) is StoryFlow's
## like any sub-level: played as the TS smoke plays a sub-level (skips), its end is the end of a level (StoryFlow
## finishSub: no sub-level after it in the chapters, since it is in none): the snap (SupervillainedScene) over the
## scene, the Professor's card, then (phase 14: StoryFlow._show_ending, the TS's) the ending's card over black
## (StoryCards.ending_card of the campaign) and the story's menu, the sub-level marked complete in the saved campaign;
## then on a fresh campaign by the autopilot (DEFAULT_POLICY) to its end (logged: not skipped, the costly option paid),
## and the ending's card at once (no snap, no Professor under the autopilot) with the ending logged after it, then the
## story's menu; Back on the story's menu goes to the title; no error logged. (Until phase 14 the flow showed the
## development card NOT PORTED YET there, and nothing under the autopilot: the ending came only after the last level.) The run's storage is emptied after (the campaign it
## saved), so a group after this one finds the title with nothing saved.
func group_story_ui() -> bool:
	var errors_before: int = _counter.errors.size()
	step(30)
	var s: StoryFlow = story()
	if not check(s != null, "the full game's story (Sv.story)"):
		return false
	if not title_shown():
		_to_title()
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
	# Level 1 ported (08): its 1.0 row plays the story's 1.0 as `?story=1.0` does (StoryFlow.debugPlay -> startSub, no
	# card): the Green Zone walk, its briefing first, the walk the story's (its pause has SKIP SCENE: Flow.skipScene).
	if ids.has("1.0"):
		if not open_row("PLAY SCENE") or not open_row("1.0", true):
			return false
		var on_walk: Callable = func() -> bool:
			var all: Array[SvScene] = game.scenes.all
			return all.size() == 2 and all[0] is GameScene and not (all[0] as GameScene).active
		check(until_kind("BriefingScene", 120, on_walk), "PLAY SCENE 1.0: the Green Zone walk, its briefing first, no card (%s of %d)"
			% [top_kind(), game.scenes.all.size()])
		var f: Flow = flow() as Flow
		check(f != null and f.skip_scene() != null, "PLAY SCENE 1.0: the walk is the story's 1.0 (its pause offers SKIP SCENE)")
		flow().quit_to_title()
		if not check(until_kind("TitleScene", 120, title_shown), "QUIT TO TITLE: the title (%s)" % top_kind()) \
				or not open_debug_menu():
			return false
	# The STORY UI's sub-level by skips, as the TS smoke plays a sub-level; its end is the end of a level.
	var sub_id: String = StoryUiScene.SUB.id
	var start: Callable = func() -> void: s.start_sub(StoryUiScene.CHAPTER, StoryUiScene.SUB)
	if not play_skipping(start, sub_id):
		return false
	check(top_kind() == "SupervillainedScene" and _story_on_stack(sub_id) != null,
		"the end of the sub-level: the snap over the scene (%s)" % top_kind())
	var professor: String = JsJson.stringify(StoryCards.professor_card(StoryUiScene.CHAPTER))
	var is_professor: Callable = func() -> bool: return JsJson.stringify(top().get("lines")) == professor
	check(until_kind("StoryCardScene", 600, is_professor), "then the Professor's card (%s)" % top_kind())
	wait_ms(900)
	key("Enter", 0)
	var is_ending: Callable = func() -> bool:
		var card: StoryCardScene = top() as StoryCardScene
		return card != null and JsJson.stringify(card.lines) == JsJson.stringify(StoryCards.ending_card(s.state)) \
			and card.bg_color == 0x000000
	check(until_kind("StoryCardScene", 120, is_ending),
		"then (no sub-level after it) the ending's card over black (%s: %s)" % [top_kind(), _first_line(top())])
	wait_ms(900)
	key("Enter", 0)
	check(until_kind("StoryMenuScene", 120), "then the story's menu (%s)" % top_kind())
	check(CampaignRules.is_complete(s.state, sub_id) and _saved_completed().has(sub_id),
		"the sub-level is marked complete in the story's campaign, and saved")
	# By the autopilot (DEFAULT_POLICY: the first choice, skill 0.7) on a fresh campaign, to its end.
	s.debug_reset()
	var was: Autopilot.PilotPolicy = s.autopilot
	s.autopilot = Autopilot.PilotPolicy.new()
	var played: bool = play_auto(start, sub_id)
	if played:
		var entry: Dictionary = _log_entry(s, 0, sub_id)
		check(not entry.is_empty() and entry["skipped"] == false and float((entry["meters"] as Dictionary)["sentiment"]) == 10.0,
			"the autopilot's log: not skipped, the costly option paid (%s)" % JsJson.stringify(entry))
		check(until_kind("StoryCardScene", 120, is_ending),
			"under the autopilot its end shows the ending's card at once (%s: %s)" % [top_kind(), _first_line(top())])
		check(s.play_log.size() == 2 and s.play_log[0]["id"] == sub_id and s.play_log[1]["id"] == "ending"
			and s.play_log[1]["ending"] == CampaignRules.ending(s.state),
			"the ending logged after it (%s)" % JsJson.stringify(s.play_log))
		wait_ms(900)
		key("Enter", 0)
		check(until_kind("StoryMenuScene", 120), "then the story's menu (%s)" % top_kind())
	s.autopilot = was
	if not played:
		return false
	# Back on the story's menu: the title.
	game.back_requested.emit()
	check(until_kind("TitleScene", 120, title_shown), "Back on the story's menu goes to the title (%s)" % top_kind())
	s.debug_reset()
	Runner._clear_dir(Storage.dir)
	var logged: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	check(logged.is_empty(), "no error logged (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	return true


## The first line's text of a card on top ("" when the top is no card).
func _first_line(t: SvScene) -> String:
	var lines: Variant = t.get("lines") if t != null else null
	if not lines is Array or (lines as Array).is_empty():
		return ""
	var text: Variant = ((lines as Array)[0] as Dictionary).get("text", "")
	if text is String:
		return text
	var out: String = ""
	for span: Variant in text as Array:
		out += str((span as Dictionary).get("text", ""))
	return out


## The saved campaign's `completed` ([] when nothing is saved).
func _saved_completed() -> Array:
	var saved: Variant = Storage.get_value(CampaignSave.KEY, null)
	return (saved as Dictionary).get("completed", []) if saved is Dictionary else []


## The flow back at its title (the TS's `__sv.flow.toTitle()`), then steps until the title is shown (at most 2 s).
func _to_title() -> bool:
	flow().to_title()
	return until_kind("TitleScene", 120, title_shown)


# --- phase 09: the story flow (scripts/story-smoke.mjs's progress, menus and controls groups) -------------------------
#
# Played as the TS plays them, check for check, same messages: the TS's `localStorage` is the run's own storage
# (`Runner._clear_dir(Storage.dir)` its `clear()`, CampaignSave.KEY its 'supervillained:story'), `__sv.flow.story` the
# flow's StoryFlow (`story()`), a key pressed `key(code, 0)` (its actions through a KeyboardDevice of the smoke's own),
# its `wait(ms)` the steps they stand for (`wait_ms`), `__sv.step(n)` one `sv_step(n)`, `input.trigger` `press`, the
# Android Back (`svback`) Game's `back_requested`, a mouse click or a finger the pointer events SvInput.handle_event
# takes (window px, as the page's). Every level is ported since phase 14: each check plays the TS's own sub-level (the
# phases before stood a ported scene that exercises the same rule in for a level not ported yet, or left the check
# out, each named beside its check; the group docs below say which phase brought each back). Each group starts from a
# fresh page (`_fresh_page`: nothing saved, the default settings, the title) and ends on the title with nothing saved,
# as the next group expects.

## The story pause's rows (story-smoke.mjs PAUSE_ROWS, PAUSE), a setting's row without its value.
const STORY_PAUSE_ROWS: Array[String] = ["RESUME", "RESTART SCENE", "SKIP SCENE", "WONDERS BOOK", "SOUND:", "TEXT:",
	"CONTROLS", "QUIT TO TITLE"]
const PAUSE_RESTART: int = 1
const PAUSE_SKIP: int = 2
const PAUSE_QUIT: int = 7
## The Green Zone's pause while the walk is the story's 1.0 (GZ_PAUSE_ROWS, GZ_PAUSE).
const GZ_PAUSE_ROWS: Array[String] = ["RESUME", "RESTART", "SKIP SCENE", "SOUND:", "MUSIC:", "SOUNDS:", "CONTROLS",
	"QUIT TO TITLE"]
const GZ_PAUSE_SKIP: int = 2


## A key pressed (`page.keyboard.press`), then the TS's `wait(ms)`.
func _key_wait(code: String, ms: int) -> void:
	key(code, 0)
	wait_ms(ms)


## The Android Back button (story-smoke.mjs `androidBack`: the `svback` event, then 700 ms).
func _android_back() -> void:
	game.back_requested.emit()
	wait_ms(700)


## The saved campaign (`JSON.parse(localStorage.getItem('supervillained:story') ?? 'null')`), {} when none.
func _saved() -> Dictionary:
	var saved: Variant = Storage.get_value(CampaignSave.KEY, null)
	return saved if saved is Dictionary else {}


## story-smoke.mjs's `scene()`: the top's kind, and a story scene's sub-level, meters and flags (copies; null for
## another scene).
func _scene_info() -> Dictionary:
	var t: SvScene = top()
	var sc: StoryScene = t as StoryScene if t is StoryScene else null
	return {
		"name": top_kind(),
		"sub": sc.sub.id if sc != null else null,
		"meters": (sc.state["meters"] as Dictionary).duplicate() if sc != null else null,
		"flags": (sc.state["flags"] as Dictionary).duplicate() if sc != null else null,
	}


## A meter of `_scene_info` or `_saved` (NAN when absent: the TS's undefined compares false).
static func _meter(d: Variant, key_name: String) -> float:
	var m: Variant = (d as Dictionary).get("meters") if d is Dictionary else null
	var v: Variant = (m as Dictionary).get(key_name) if m is Dictionary else null
	return float(v) if v is float or v is int else NAN


## A meter as a template writes `${d.meters?.<key>}`: "undefined" when the meters or the key are absent, else the value
## as JS writes it (a number, "null").
static func _meter_text(d: Variant, key_name: String) -> String:
	var m: Variant = (d as Dictionary).get("meters") if d is Dictionary else null
	if not m is Dictionary or not (m as Dictionary).has(key_name):
		return "undefined"
	return Smoke._tpl((m as Dictionary)[key_name])


## A flag is `true` (`flags.smokeChoice === true`).
static func _flag(d: Variant, flag: String) -> bool:
	var f: Variant = (d as Dictionary).get("flags") if d is Dictionary else null
	return f is Dictionary and (f as Dictionary).get(flag) is bool and (f as Dictionary)[flag] == true


## A choice in the scene (story-smoke.mjs `choose`: the same call a story choice makes).
func _choose() -> void:
	(top() as StoryScene).apply({"supervillained": 8.0, "flags": {"smokeChoice": true}})


## story-smoke.mjs `pauseAndPick`: the pause opened (Escape), down to row `index`, picked (Enter). RESTART SCENE, SKIP
## SCENE and QUIT TO TITLE ask first: `answer` "yes" goes up to YES (NO is selected first) and picks it, "no" picks NO;
## the kind on top once the row was picked (the question, when one is asked), "" without an answer.
func _pause_and_pick(index: int, answer: String = "") -> String:
	_key_wait("Escape", 300)
	for k: int in index:
		_key_wait("ArrowDown", 60)
	key("Enter", 0)
	if answer == "":
		wait_ms(1200)
		return ""
	wait_ms(400)
	var asked: String = top_kind()
	if answer == "yes":
		_key_wait("ArrowUp", 60)
	key("Enter", 0)
	wait_ms(1200 if answer == "yes" else 300)
	return asked


## story-smoke.mjs `pauseRows`: the labels of the menu on top, a setting's row without its value (`/:.*/` -> ':').
func _pause_rows() -> Array[String]:
	var out: Array[String] = []
	for label: String in row_labels(top_menu()):
		var at: int = label.find(":")
		out.append(label.substr(0, at + 1) if at >= 0 else label)
	return out


## Whether the top scene is shown (`__sv.top().root.visible`).
func _top_shown() -> bool:
	var t: SvScene = top()
	return t != null and t.root.visible


## Godot-only, beside the TS's glitch counter (`_count_glitches`): `wait_ms(ms)` one step at a time, counting the scenes
## of `kind` that come on the stack meanwhile and are not in `known` (instance ids, which it gets). A change of scene
## runs inside one glitch, so a second glitch (a double press, Escape's two actions) makes a second scene.
func _wait_counting(ms: int, kind: String, known: Dictionary) -> int:
	_wait_units += ms * WAIT_STEPS_PER_SECOND
	var n: int = floori(_wait_units / 1000.0)
	_wait_units -= n * 1000
	var fresh: int = _note_scenes(kind, known)
	for k: int in n:
		sv_step(1)
		fresh += _note_scenes(kind, known)
	return fresh


## The scenes of `kind` on the stack not in `known` (added to it): how many.
func _note_scenes(kind: String, known: Dictionary) -> int:
	var fresh: int = 0
	for sc: SvScene in game.scenes.all:
		if sc.kind == kind and not known.has(sc.get_instance_id()):
			known[sc.get_instance_id()] = true
			fresh += 1
	return fresh


## story-smoke.mjs `countGlitches` itself: the 'glitch' sounds the game is asked to play (every glitch transition starts
## with one: the flows' `glitch`). The TS wraps `audio.play`; a Godot method cannot be wrapped, so an engine of this
## class (locked as the game's, AudioEngine.locked: nothing plays) stands in for the game's own from the first count to
## the group's end (`_audio_back`, in `_leave`). A back that changes the scene with no transition counts 0 here (the
## scenes counted by `_wait_counting` cannot tell), a second transition 2.
class GlitchLog extends AudioEngine:
	var glitches: int = 0

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		if sound_name == "glitch":
			glitches += 1
		return super.play(sound_name, opts)


## The game's own engine while another stands in for it (null when none does).
var _engine_was: AudioEngine = null


## `countGlitches()`: the count from 0 (a GlitchLog standing in for the game's engine from now on).
func _count_glitches() -> void:
	if not game.audio is GlitchLog:
		_stand_in(GlitchLog.new(game.settings))
	(game.audio as GlitchLog).glitches = 0


## `window.__glitches`: the 'glitch' sounds since `_count_glitches` (-1 when nothing counts).
func _glitches() -> int:
	return (game.audio as GlitchLog).glitches if game.audio is GlitchLog else -1


## `engine` in the game in place of its engine (in the tree under the Game, as group_sounds puts one; the track kept),
## until `_audio_back`; an engine that stood in before is dropped.
func _stand_in(engine: AudioEngine) -> void:
	var was: AudioEngine = game.audio
	if _engine_was == null:
		_engine_was = was
	engine.set_track(was.current_track())
	game.add_child(engine)
	game.audio = engine
	if was != _engine_was:
		was.stop_music()
		was.stop_all_loops()
		game.remove_child(was)
		was.queue_free()


## The game's own engine back (a group's end).
func _audio_back() -> void:
	if _engine_was == null:
		return
	var engine: AudioEngine = game.audio
	game.audio = _engine_was
	_engine_was = null
	if engine != game.audio:
		engine.stop_music()
		engine.stop_all_loops()
		game.remove_child(engine)
		engine.queue_free()


## A window position (px) of a logical one: the canvas's rectangle (the TS's `rect.left + (lx / g.width) * rect.width`).
func _window_x(lx: float) -> float:
	return game.view.css_left + (lx / game.width) * game.view.css_width


func _window_y(ly: float) -> float:
	return game.view.css_top + (ly / game.height) * game.view.css_height


## `page.mouse.click` at a logical position: the mouse's button down and up there (SvInput.handle_event).
func _click(lx: float, ly: float) -> void:
	for down: bool in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = Vector2(_window_x(lx), _window_y(ly))
		game.input.handle_event(e, game.time)


## `page.touchscreen.tap` at a window position (px): a finger down and up there.
func _touch_tap(cx: float, cy: float) -> void:
	for down: bool in [true, false]:
		var e: InputEventScreenTouch = InputEventScreenTouch.new()
		e.index = 0
		e.pressed = down
		e.position = Vector2(cx, cy)
		game.input.handle_event(e, game.time)


## story-smoke.mjs's `trickChecks` (automation/smoke_fights.gd).
func group_trick() -> bool:
	return await SmokeFights.new(self).trick()


## story-smoke.mjs's `tollChecks` (automation/smoke_fights.gd).
func group_toll() -> bool:
	return await SmokeFights.new(self).toll()


## story-smoke.mjs's `bandChecks` (automation/smoke_band.gd).
func group_band() -> bool:
	return await SmokeBand.new(self).band()


## story-smoke.mjs's `kitChecks` (automation/smoke_band.gd).
func group_kit() -> bool:
	return await SmokeBand.new(self).kit()


## story-smoke.mjs's `progressChecks`: what a story scene changes is saved only when it ends: RESTART SCENE and QUIT TO
## TITLE drop the attempt (keeping its play time), SKIP SCENE keeps it; RESTART SCENE and SKIP SCENE ask first, and NO
## changes nothing. The Green Zone walk's SKIP SCENE completes 1.0 and goes on into 1.1. A version-2 save's CONTINUE
## plays the rewritten Level 1 scenes and goes on. Played through the pause menus with the keyboard, checked against the
## real save. 6.1 is played as the TS plays it (since phase 12: level 6 is ported; phases 09 to 11 stood 2.1 in for it),
## and the version-2 save goes on to 4.2 as the TS's does (since phase 11: level 4 is ported).
func group_progress() -> bool:
	var f: Flow = flow() as Flow
	var s: StoryFlow = story()
	if not check(f != null and s != null, "the full game's flow and story"):
		return false
	_fresh_page(f)
	_settle()
	# A saved campaign with Sentiment to spend; 6.1 fades it on entry.
	Runner._clear_dir(Storage.dir)
	s.debug_reset()
	(s.state["meters"] as Dictionary)["sentiment"] = 40.0
	(s.state["completed"] as Array).append("1.0")
	Storage.set_value(CampaignSave.KEY, s.state)
	s.debug_play("6.1")
	wait_ms(600)
	var first: Dictionary = _scene_info()
	_choose()
	wait_ms(700)
	var saved: Dictionary = _saved()
	check(first["name"] == "StoryScene" and _meter(first, "sentiment") < 40,
		"6.1 fades Sentiment on entry (%s)" % Smoke._meter_text(first, "sentiment"))
	check(_meter(saved, "supervillained") == 10.0 and not _flag(saved, "smokeChoice"), "nothing the scene changes is saved half way through")
	_key_wait("Escape", 300)
	var rows: Array[String] = _pause_rows()
	_key_wait("Escape", 300)
	check(rows == STORY_PAUSE_ROWS, "the story pause's rows (%s)" % ", ".join(rows))

	# RESTART SCENE asks first: NO (selected first) goes back to the pause, the attempt untouched.
	var asked_no: String = _pause_and_pick(PAUSE_RESTART, "no")
	var bottom: SvScene = game.scenes.all[0] if not game.scenes.all.is_empty() else null
	var kept_choice: bool = bottom is StoryScene and _flag((bottom as StoryScene).state, "smokeChoice")
	var kept_name: String = top_kind()
	var kept_shown: bool = _top_shown()
	_key_wait("Escape", 300)
	check(asked_no == "ConfirmScene" and kept_name == "StoryPauseScene" and kept_shown and kept_choice,
		"RESTART SCENE asks first; NO goes back to the pause with the attempt untouched (%s -> %s, choice kept: %s)" % [
		asked_no, kept_name, kept_choice])

	var asked_restart: String = _pause_and_pick(PAUSE_RESTART, "yes")
	var again: Dictionary = _scene_info()
	check(asked_restart == "ConfirmScene" and again["name"] == "StoryScene" and again["sub"] == "6.1",
		"RESTART SCENE, YES: starts 6.1 again (%s -> %s)" % [asked_restart, again["name"]])
	check(_meter(again, "supervillained") == 10.0 and not _flag(again, "smokeChoice"),
		"RESTART SCENE drops the attempt's choices (supervillained %s)" % Smoke._meter_text(again, "supervillained"))
	check(_meter(again, "sentiment") == _meter(first, "sentiment"),
		"the feeling fades once, not once per attempt (%s)" % Smoke._meter_text(again, "sentiment"))

	_choose()
	var asked_quit_no: String = _pause_and_pick(PAUSE_QUIT, "no")
	var still_here: String = top_kind()
	check(asked_quit_no == "ConfirmScene" and still_here == "StoryPauseScene",
		"QUIT TO TITLE asks first; NO shows the pause again (%s -> %s)" % [asked_quit_no, still_here])
	_key_wait("Escape", 300)  # resume
	var asked_quit: String = _pause_and_pick(PAUSE_QUIT, "yes")
	saved = _saved()
	check(asked_quit == "ConfirmScene" and top_kind() == "TitleScene", "QUIT TO TITLE, YES: goes to the title (%s)" % asked_quit)
	check(_meter(saved, "supervillained") == 10.0 and _meter(saved, "sentiment") == 40.0 and not _flag(saved, "smokeChoice")
		and not (saved.get("completed", []) as Array).has("6.1"), "QUIT TO TITLE saves none of the abandoned scene")
	var play_time: float = float(saved.get("playTime", 0.0))
	check(play_time > 1, "the time played in abandoned attempts is kept (%s s)" % JsMath.to_fixed(play_time, 1))

	s.debug_play("6.1")
	wait_ms(600)
	_choose()
	var asked_skip: String = _pause_and_pick(PAUSE_SKIP, "yes")
	saved = _saved()
	check(asked_skip == "ConfirmScene" and (saved.get("completed", []) as Array).has("6.1"),
		"SKIP SCENE asks first; YES marks 6.1 complete (%s)" % asked_skip)
	check(_meter(saved, "supervillained") == 18.0 and _flag(saved, "smokeChoice") and _meter(saved, "sentiment") == _meter(first, "sentiment"),
		"SKIP SCENE keeps what was done, once (supervillained %s, sentiment %s)" % [Smoke._meter_text(saved, "supervillained"),
		Smoke._meter_text(saved, "sentiment")])

	# The Green Zone walk as the story's 1.0 (NEW GAME): its pause has SKIP SCENE too (a development aid, DEV.SKIP_SCENE),
	# which ends 1.0 the way reaching the exit does (the walk's coins and time go to the story) without the level end's
	# score or a record, on into 1.1.
	Runner._clear_dir(Storage.dir)
	s.new_game()
	wait_ms(900)
	_key_wait("Enter", 1400)  # the Level 1 card
	var briefing: String = top_kind()
	_key_wait("Enter", 700)  # the briefing
	var walking: String = top_kind()
	if walk_scene() != null:
		walk_scene().rules.stats.coins = 7
	_key_wait("Escape", 300)
	var gz_rows: Array[String] = _pause_rows()
	_key_wait("Escape", 300)
	check(briefing == "BriefingScene" and walking == "GameScene" and gz_rows == GZ_PAUSE_ROWS,
		"the Green Zone's pause as the story's 1.0 offers SKIP SCENE (%s)" % ", ".join(gz_rows))
	var asked_gz: String = _pause_and_pick(GZ_PAUSE_SKIP, "yes")
	var card: String = top_kind()
	saved = _saved()
	check(asked_gz == "ConfirmScene" and card == "StoryCardScene",
		"SKIP SCENE in the walk asks first; YES goes to 1.1's card, with no score in between (%s -> %s)" % [asked_gz, card])
	var completed: Array = saved.get("completed", [])
	var coins: float = float(saved.get("coins", NAN))
	play_time = float(saved.get("playTime", 0.0))
	check(completed.has("1.0") and not completed.has("1.1") and coins == 7.0 and play_time > 0.5,
		"SKIP SCENE in the walk completes 1.0 with the walk's coins and time (completed %s, coins %s, time %s s)" % [
		" ".join(PackedStringArray(completed)), JsNumber.to_str(coins), JsMath.to_fixed(play_time, 1)])
	check(Storage.get_value("records", null) == null, "SKIP SCENE in the walk saves no Green Zone record")
	_key_wait("Enter", 1400)
	var next: Dictionary = _scene_info()
	check(next["name"] == "StoryScene" and next["sub"] == "1.1",
		"the story goes on into 1.1 (%s %s)" % [next["name"], next["sub"] if next["sub"] != null else ""])

	# A save from before Level 1 was rewritten (version 2, in level 4): CONTINUE shows the notice, plays the three
	# rewritten scenes and goes on to 4.2, never playing a finished scene as new (it would count its effects twice).
	Runner._clear_dir(Storage.dir)
	Storage.set_value(CampaignSave.KEY, {
		"version": 2.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "3.4", "4.1"],
		"meters": {"commozione": 33.0, "supervillain": 41.0, "grace": 64.0, "standing": 47.0},
		"flags": {"pawOffered": true, "longWay": true, "santinaBall": "performed"},
		"book": {"marvels": ["THE GALLEYS"], "items": ["MERAVIGLIA, THE BOOK OF MARVELS"], "values": [], "remembered": [],
			"shards": ["A FLEET BOUGHT ON CREDIT"]},
		"abilities": ["cross", "knight"],
		"coins": 21.0,
		"playTime": 5400.0,
		"savedAt": 1750000000000.0,
		"notice": null,
	})
	s.continue_game()
	wait_ms(600)
	var notice: String = top_kind()
	var notice_line: String = _first_line(top())
	var played: Array[String] = []
	var k2: int = 0
	while k2 < 400 and not played.has("4.2"):
		var t: SvScene = top()
		if t is StoryScene:
			var id: String = (t as StoryScene).sub.id
			if played.is_empty() or played[played.size() - 1] != id:
				played.append(id)
			(t as StoryScene).debug_skip()
			wait_ms(60)
		else:
			_key_wait("Enter", 450)
		k2 += 1
	saved = _saved()
	# (The TS checks the notice's scene; its first line too here, the words the check names.)
	check(notice == "StoryCardScene" and notice_line == "LEVEL 1 HAS BEEN REWRITTEN",
		"a version-2 save: CONTINUE shows LEVEL 1 HAS BEEN REWRITTEN first (%s: %s)" % [notice, notice_line])
	check(" ".join(played) == "1.2 1.4 1.5 4.2",
		"a version-2 save plays 1.2, 1.4, 1.5, then goes on to 4.2, skipping what was done (%s)" % " ".join(played))
	completed = saved.get("completed", [])
	var book: Dictionary = saved.get("book", {})
	check(float(saved.get("version", 0.0)) == 3.0 and completed.has("1.2") and completed.has("1.4") and completed.has("1.5")
		and not (saved.get("abilities", []) as Array).has("cross") and (book.get("items", []) as Array).has("THE WONDERS BOOK"),
		"and saves version 3 with the three scenes done (completed %s)" % " ".join(PackedStringArray(completed)))
	# Godot-only: a fresh page again (nothing saved, the default settings, the title), the next group's start.
	_leave(f, s)
	return true


# --- phase 11: the keys (scripts/story-smoke.mjs's keyChecks) -------------------------------------------------------

## story-smoke.mjs's `keyChecks`: the parade lost (4.1, nothing pressed), TRY AGAIN and GO ON under its banner from the
## keys only (nothing is applied before GO ON; TRY AGAIN plays it again from the count-in; GO ON lets the scene go on
## with the loss, its reward, Sentiment +2, applied once); the letter (5.4) written, sent, written again with the debt
## named, sent and its answer heard out from the keys only (the flags letter 'named' and letterTone 'mixed'); the
## rumour (6.2) put in order with the arrows and the confirm keys, cleanly, its plate one line; the flying bridge (7.7)
## dropped and held from the keyboard only until everyone is over. Played as the TS plays them, check for check, same
## words: its `wait(ms)` the steps they stand for (`wait_ms`), its polls (`waitFor`: a look every 50 ms until the state
## holds or the time is up) the same waits counted, a key pressed `key(code, 0)` (its actions through the smoke's own
## KeyboardDevice). 4.1, 5.4, 6.2 and 7.7 are played as the TS plays them (levels 4 to 7 are ported since phases 11 to
## 13; in phase 12 DEBUG > GAMES' BRIDGE (7.7) row stood for 7.7). Godot-only: from a fresh page and a fresh campaign;
## back to the title with nothing saved at the end (`_leave`: the TS's `localStorage.clear()`).
func group_keys() -> bool:
	var errors_before: int = _counter.errors.size()
	var f: Flow = flow() as Flow
	var s: StoryFlow = story()
	if not check(f != null and s != null, "the full game's flow and story"):
		return false
	_fresh_page(f)
	_settle()
	Runner._clear_dir(Storage.dir)
	s.debug_reset()

	# 4.1: the parade lost (nothing pressed): TRY AGAIN and GO ON under its banner, from the keys only. Nothing is
	# applied before GO ON; TRY AGAIN plays it again from the count-in; GO ON lets the scene go on with the loss, its
	# reward (Sentiment +2) applied once.
	var st: Dictionary = _keys_to_mini(s, "4.1")
	check(Smoke._keys_game(st) == "RhythmGame", "4.1 reaches the parade (%s)" % Smoke._state_text(st, "step"))
	if Smoke._keys_game(st) == "RhythmGame":
		var before: float = _meter(st, "sentiment")
		st = _keys_wait_for(func(q: Dictionary) -> bool: return Smoke._choice(q, "live") == true, 20000)
		check(Smoke._choice_ids(st) == "retry,on" and Smoke._minis(st) == "RhythmGame:lost",
			"lost, TRY AGAIN and GO ON show under its banner (%s; %s)" % [Smoke._choice_text(st, "ids"), Smoke._minis(st)])
		check(_meter(st, "sentiment") == before, "nothing applied before GO ON (Sentiment %s, now %s)" % [
			Smoke._tpl(before), Smoke._tpl(_meter(st, "sentiment"))])
		check(st.get("choice") is Dictionary and Smoke._choice(st, "lit") == null,
			"no highlight before a key (%s)" % Smoke._choice_text(st, "lit"))
		st = _keys_press("Enter", func(q: Dictionary) -> bool: return Smoke._choice(q, "lit") == "retry")
		check(Smoke._choice(st, "lit") == "retry" and st.get("step") == "MiniGameStep",
			"with no highlight, Enter only lights TRY AGAIN (%s; %s)" % [Smoke._choice_text(st, "lit"),
			Smoke._state_text(st, "step")])
		st = _keys_press("Space", func(q: Dictionary) -> bool: return q.get("choice") == null)
		var time_now: Variant = st.get("gameTime")
		check(st.get("choice") == null and Smoke._keys_game(st) == "RhythmGame" and time_now is float
			and float(time_now) < 0, "Space on TRY AGAIN plays it again from the count-in (%s, time %s)" % [
			Smoke._keys_game_text(st), Smoke._state_text(st, "gameTime")])
		st = _keys_wait_for(func(q: Dictionary) -> bool: return Smoke._choice(q, "live") == true, 20000)
		check(Smoke._choice(st, "live") == true and Smoke._minis(st) == "RhythmGame:lost,RhythmGame:lost",
			"lost again: both buttons again (%s; %s)" % [Smoke._choice_text(st, "ids"), Smoke._minis(st)])
		st = _keys_press("ArrowRight", func(q: Dictionary) -> bool: return Smoke._choice(q, "lit") == "retry")
		check(Smoke._choice(st, "lit") == "retry",
			"an arrow shows the highlight where it is, on TRY AGAIN (%s)" % Smoke._choice_text(st, "lit"))
		st = _keys_press("ArrowRight", func(q: Dictionary) -> bool: return Smoke._choice(q, "lit") == "on")
		check(Smoke._choice(st, "lit") == "on", "the next arrow moves it to GO ON (%s)" % Smoke._choice_text(st, "lit"))
		st = _keys_press("KeyX", func(q: Dictionary) -> bool: return q.get("step") != "MiniGameStep")
		check(st.get("step") != "MiniGameStep" and Smoke._minis(st) == "RhythmGame:lost,RhythmGame:lost",
			"X on GO ON: the scene goes on with the loss (%s; %s)" % [Smoke._state_text(st, "step"), Smoke._minis(st)])
		check(_meter(st, "sentiment") == JsMath.min(100.0, before + 2.0),
			"the loss's reward, once: Sentiment +2 (%s, now %s)" % [Smoke._tpl(before), Smoke._tpl(_meter(st, "sentiment"))])

	# 5.4: write, send, write it again with the debt named, send, hear the answer out.
	st = _keys_to_mini(s, "5.4")
	check(Smoke._keys_game(st) == "LetterGame", "5.4 reaches the letter (%s)" % Smoke._state_text(st, "step"))
	if Smoke._keys_game(st) == "LetterGame":
		st = _keys_settle()
		# (`s.game.lit`: no game there throws in the TS, failing the run; here it fails the check.)
		check(st.get("game") is Dictionary and Smoke._game(st, "lit") == null,
			"no highlight before a key (touch players see nothing new)")
		st = _keys_press("Enter", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") == "send")
		check(Smoke._game(st, "lit") == "send" and Smoke._ids_has(st, "slot0"),
			"with no highlight, Enter only lights READ IT ALOUD AND SEND IT (%s; %s)" % [Smoke._game_text(st, "lit"),
			Smoke._game_text(st, "ids")])
		st = _keys_press("ArrowDown", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") == "slot0")
		check(Smoke._game(st, "lit") == "slot0", "down from the last button wraps to the first word (%s)"
			% Smoke._game_text(st, "lit"))
		st = _keys_press("ArrowUp", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") == "send")
		check(Smoke._game(st, "lit") == "send", "up from the first button wraps to READ IT ALOUD AND SEND IT (%s)"
			% Smoke._game_text(st, "lit"))
		st = _keys_press("Enter", func(q: Dictionary) -> bool: return Smoke._ids_has(q, "again"))
		check(Smoke._ids_join(st) == "again,accept", "Enter sends the letter (%s)" % Smoke._game_text(st, "ids"))
		st = _keys_settle()
		st = _keys_press("ArrowUp", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") == "again")
		st = _keys_press("KeyJ", func(q: Dictionary) -> bool: return Smoke._ids_has(q, "send"))
		check(Smoke._ids_has(st, "slot1"), "J on WRITE IT AGAIN goes back to the writing table")
		st = _keys_settle()
		st = _keys_press("ArrowDown", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") == "slot1")
		st = _keys_press("ArrowRight", func(q: Dictionary) -> bool: return Smoke._pick(q, 1) == 1.0)
		check(Smoke._pick(st, 1) == 1.0 and Smoke._game(st, "lit") == "slot1",
			"right on the second word steps it on to the debt (%s; %s)" % [Smoke._game_text(st, "picks"),
			Smoke._game_text(st, "lit")])
		st = _keys_press("ArrowLeft", func(q: Dictionary) -> bool: return Smoke._pick(q, 1) == 0.0)
		check(Smoke._pick(st, 1) == 0.0, "left steps it back (%s)" % Smoke._game_text(st, "picks"))
		st = _keys_press("Space", func(q: Dictionary) -> bool: return Smoke._pick(q, 1) == 1.0)
		check(Smoke._pick(st, 1) == 1.0, "Space on the second word changes it to the debt (%s)" % Smoke._game_text(st, "picks"))
		st = _keys_press("ArrowDown", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") == "slot2")
		st = _keys_press("ArrowDown", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") == "send")
		st = _keys_press("KeyX", func(q: Dictionary) -> bool: return Smoke._ids_has(q, "accept"))
		st = _keys_settle()
		var letter_ended: Callable = func(q: Dictionary) -> bool: return Smoke._ended(q, "LetterGame")
		st = _keys_press("Enter", letter_ended)
		check(Smoke._flag_of(st, "letter") == "named", "the debt is named (letter: %s)" % Smoke._flag_text(st, "letter"))
		# WERE COMPELLED, OUR DEBT TO VENICE, PENITENT: half-honest; ch5 passes LetterGame its rewards.
		check(Smoke._flag_of(st, "letterTone") == "mixed", "the letter reads half-honest (letterTone: %s)"
			% Smoke._flag_text(st, "letterTone"))
		check(Smoke._ended(st, "LetterGame"), "the scene moves on past the mini-game at once (%s; %s)" % [
			Smoke._state_text(st, "step"), Smoke._minis(st)])

	# 6.2: put the pieces in order as they arrive, with the arrows and the confirm keys.
	st = _keys_to_mini(s, "6.2")
	check(Smoke._keys_game(st) == "RumourGame", "6.2 reaches the rumour (%s)" % Smoke._state_text(st, "step"))
	if Smoke._keys_game(st) == "RumourGame":
		check(Smoke._game(st, "lit") == null, "no highlight before a direction key")
		st = _keys_settle()
		var confirms: Array[String] = ["Enter", "Space", "KeyJ", "KeyX"]
		var k: int = 0
		while k < 120 and Smoke._keys_game(st) == "RumourGame" and float(Smoke._game(st, "placed")) < 6:
			var ids: Array = Smoke._game(st, "ids")
			var lit: Variant = Smoke._game(st, "lit")
			var placed: float = float(Smoke._game(st, "placed"))
			var ready: bool = Smoke._game(st, "ready") == true
			var target: int = ids.find(JsJson.number_text(placed))
			# A placement holds the confirm keys for CHOICE_GUARD while the list reflows.
			if not ready:
				st = _keys_wait_for(func(q: Dictionary) -> bool: return Smoke._game(q, "ready") != false, 1000)
			elif target < 0:
				wait_ms(200)
				st = _keys_state()
			elif lit == null:
				st = _keys_press("ArrowDown", func(q: Dictionary) -> bool: return Smoke._game(q, "lit") != null)
			elif ids.find(lit) != target:
				var key_code: String = "ArrowDown" if ids.find(lit) < target else "ArrowUp"
				var was: String = ",".join(PackedStringArray(ids))
				var moved: Callable = func(q: Dictionary) -> bool: return Smoke._game(q, "lit") != lit or Smoke._ids_join(q) != was
				st = _keys_press(key_code, moved)
			else:
				var put: Callable = func(q: Dictionary) -> bool: return not q.get("game") is Dictionary or Smoke._game(q, "placed") != placed
				st = _keys_press(confirms[int(placed) % confirms.size()], put)
			k += 1
		check(st.get("step") == "MiniGameStep" and Smoke._game(st, "placed") == 6.0,
			"the whole offer held on the board before the scene goes on (%s; %s)" % [Smoke._state_text(st, "step"),
			Smoke._game_text(st, "placed")])
		# No piece was picked out of turn: a clean win, THE WHOLE OFFER on a green plate over the heading's place.
		var plate: Variant = _keys_plate()
		check(plate is Dictionary and (plate as Dictionary)["tone"] == "won" and (plate as Dictionary)["sub"] == ""
			and (plate as Dictionary)["h"] == 20.0, "the clean end's one-line plate (%s)" % JsJson.stringify(plate))
		var rumour_ended: Callable = func(q: Dictionary) -> bool: return Smoke._ended(q, "RumourGame")
		st = _keys_wait_for(rumour_ended)
		check(Smoke._ended(st, "RumourGame") and Smoke._minis_list(st).has("RumourGame:won"),
			"the pieces in order with the keyboard only, cleanly, and the scene moves on (%s; %s)" % [
			Smoke._state_text(st, "step"), Smoke._minis(st)])

	# 7.7: the flying bridge, from the keyboard only: drop it on a free opening (Space, Enter, J, X, Up in turn), then
	# hold her with the arrows until everyone is over. Won, its end is held on the board (STORY.MINI.OUTRO) with the
	# game still there: the loop stops at the result.
	st = _keys_to_mini(s, "7.7")
	check(Smoke._keys_game(st) == "BridgeGame", "7.7 reaches the flying bridge (%s)" % Smoke._state_text(st, "step"))
	if Smoke._keys_game(st) == "BridgeGame":
		var drops: Array[String] = ["Space", "Enter", "KeyJ", "KeyX", "ArrowUp"]
		var dropped: int = 0
		var bit: bool = false
		var hauled: int = 0
		var b: Dictionary = _bridge_probe()
		var n: int = 0
		while n < 1500 and not b["done"] and not Smoke._won_of(b["minis"], "BridgeGame"):
			if b["phase"] == "drop" and b["good"] and float(b["lock"]) <= 0:
				key(drops[dropped % drops.size()], 0)
				dropped += 1
			elif b["phase"] == "hold":
				bit = true
				if absf(float(b["needle"])) > 0.12:
					key("ArrowLeft" if float(b["needle"]) > 0 else "ArrowRight", 0)
					hauled += 1
			wait_ms(25)
			b = _bridge_probe()
			n += 1
		check(bit, "a drop key lays the bridge on the tower (%d drops)" % dropped)
		check(hauled > 0, "the arrows haul her ropes (%d hauls)" % hauled)
		st = _keys_state()
		check(Smoke._won_of(Smoke._minis_list(st), "BridgeGame"), "everyone over with the keyboard only (%s)" % Smoke._minis(st))
	var logged: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	check(logged.is_empty(), "no page errors (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	# Godot-only: a fresh page again (nothing saved, the default settings, the title), the next group's start.
	_leave(f, s)
	return true


## keyChecks's `state()`: the scene, and the mini-game it is running: its buttons, the highlighted one, the letter's
## words, the rumour's pieces placed, and whether its guard is over (`ready`: the word games drop taps and confirm keys
## for STORY.CHOICE_GUARD after they start and after a change of phase); a lost beat game's TRY AGAIN / GO ON
## (`choice`: {live: whether they take a pick yet, ids, lit: the highlighted one's id or null}, null when none), the
## game's clock (`gameTime`: under 0 in the count-in; null with no game), the metrics' minis, the flags and the meters
## (the attempt's: the scene's state). The game: {name, ids (its buttons' ids, [] for a game with none), lit (the
## highlighted one's id, null with none or no picker), picks (the letter's words: a copy, null for another game), placed
## (the rumour's pieces placed: how many, null for another game), ready (`!(g.guardT > 0)`)}. A top that is no story
## scene gives {scene} alone (the TS's `debugState` missing). (The TS reads `g.buttons`, `g.picker`, `g.picks`,
## `g.placed` and `g.guardT` of any game: `Object.get`, null where the game has no such member.)
func _keys_state() -> Dictionary:
	var t: SvScene = top()
	if not t is StoryScene:
		return {"scene": top_kind()}
	var sc: StoryScene = t
	var d: Dictionary = sc.debug_state()
	var cur: Step = sc.current
	var g_v: Variant = cur.get("game") if cur != null else null
	var g: MiniGame = g_v as MiniGame if g_v is MiniGame else null
	var c_v: Variant = cur.get("choice") if cur != null else null
	var c: RetryChoice = c_v as RetryChoice if c_v is RetryChoice else null
	var choice: Variant = null
	if c != null:
		var cids: Array[String] = []
		for b: ButtonList.ListButton in c.buttons:
			cids.append(b.id)
		var ck: int = c.picker.cursor.current(cids.size())
		var lit: Variant = null
		if ck >= 0:
			lit = cids[ck]
		choice = {"live": c.live, "ids": cids, "lit": lit}
	var game_time: Variant = null
	var game_of: Variant = null
	if g != null:
		game_time = g.time
		var ids: Array[String] = []
		var buttons: Variant = g.get("buttons")
		if buttons is Array:
			for b: Variant in buttons:
				ids.append(str((b as ButtonList.ListButton).id))
		var picker: Variant = g.get("picker")
		var k: int = (picker as ButtonPicker).cursor.current(ids.size()) if picker is ButtonPicker else -1
		var picks: Variant = g.get("picks")
		var placed: Variant = g.get("placed")
		var guard: Variant = g.get("guard_t")
		game_of = {
			"name": g.kind,
			"ids": ids,
			"lit": ids[k] if k >= 0 and k < ids.size() else null,
			"picks": (picks as Array).duplicate() if picks is Array else null,
			"placed": float((placed as Array).size()) if placed is Array else null,
			"ready": not ((guard is float or guard is int) and float(guard) > 0),
		}
	return {
		"scene": sc.kind,
		"sub": d["sub"],
		"step": d["step"],
		"minis": ((d["metrics"] as Dictionary)["minis"] as Array).duplicate(),
		"flags": (sc.state["flags"] as Dictionary).duplicate(),
		"meters": (sc.state["meters"] as Dictionary).duplicate(),
		"gameTime": game_time,
		"choice": choice,
		"game": game_of,
	}


## keyChecks's `waitFor`: the state, looked at again every 50 ms until `done` holds of it or `ms` have passed (a
## mini-game's end is held on the board STORY.MINI.OUTRO s).
func _keys_wait_for(done: Callable, ms: int = 4000) -> Dictionary:
	var waited: int = 0
	var st: Dictionary = _keys_state()
	while not done.call(st) and waited < ms:
		wait_ms(50)
		waited += 50
		st = _keys_state()
	return st


## keyChecks's `toMini`: starts a sub-level and skips its steps (150 ms apart, 40 at most) until a mini-game runs.
func _keys_to_mini(s: StoryFlow, id: String) -> Dictionary:
	s.debug_play(id)
	wait_ms(600)
	for k: int in 40:
		var st: Dictionary = _keys_state()
		if st.get("step") == "MiniGameStep" and st.get("game") != null:
			return st
		var t: SvScene = top()
		if t is StoryScene:
			(t as StoryScene).debug_skip()
		wait_ms(150)
	return _keys_state()


## keyChecks's `press`: a key pressed, then a little wait (50 ms) and the state polled for what it should do (1450 ms).
func _keys_press(code: String, done: Callable) -> Dictionary:
	key(code, 0)
	wait_ms(50)
	return _keys_wait_for(done, 1450)


## keyChecks's `settle`: a word game's guard waited out (after it starts, after a change of phase): the next confirm
## key counts (`waitFor((q) => !q.game || q.game.ready !== false, 2000)`).
func _keys_settle() -> Dictionary:
	return _keys_wait_for(func(q: Dictionary) -> bool: return not q.get("game") is Dictionary or Smoke._game(q, "ready") != false, 2000)


## keyChecks's `ended(name)`: won (cleanly or roughly: `<Class>:won(rough)`), and the scene has moved on.
static func _ended(st: Dictionary, game_kind: String) -> bool:
	return Smoke._won_of(Smoke._minis_list(st), game_kind) and st.get("step") != "MiniGameStep"


## Whether a list of minis has one that starts with `<kind>:won` (`minis.some((m) => m.startsWith(...))`).
static func _won_of(minis: Variant, game_kind: String) -> bool:
	if not minis is Array:
		return false
	for m: Variant in minis:
		if str(m).begins_with(game_kind + ":won"):
			return true
	return false


## The state's minis (`s.minis`), [] when the state has none.
static func _minis_list(st: Dictionary) -> Array:
	var m: Variant = st.get("minis")
	return m if m is Array else []


## A field of the state's game (`s.game?.<field>`), null when there is no game.
static func _game(st: Dictionary, field: String) -> Variant:
	var g: Variant = st.get("game")
	return (g as Dictionary).get(field) if g is Dictionary else null


## The same as a template writes `${s.game?.<field>}`: "undefined" with no game.
static func _game_text(st: Dictionary, field: String) -> String:
	if not st.get("game") is Dictionary:
		return "undefined"
	return Smoke._tpl(Smoke._game(st, field))


## `s.game?.ids.includes(id)`.
static func _ids_has(st: Dictionary, id: String) -> bool:
	var ids: Variant = Smoke._game(st, "ids")
	return ids is Array and (ids as Array).has(id)


## `s.game?.ids.join()` ("" with no game).
static func _ids_join(st: Dictionary) -> String:
	var ids: Variant = Smoke._game(st, "ids")
	return ",".join(PackedStringArray(ids as Array)) if ids is Array else ""


## `s.game?.picks?.[k]`: the letter's word in slot `k` (a float), null when there is none.
static func _pick(st: Dictionary, k: int) -> Variant:
	var picks: Variant = Smoke._game(st, "picks")
	return (picks as Array)[k] if picks is Array and k < (picks as Array).size() else null


## A flag of the state (`s.flags.<flag>`), null when absent (or no flags: the TS would throw there; the check fails).
static func _flag_of(st: Dictionary, flag: String) -> Variant:
	var f: Variant = st.get("flags")
	return (f as Dictionary).get(flag) if f is Dictionary else null


## The same as a template writes `${s.flags.<flag>}`: "undefined" when absent.
static func _flag_text(st: Dictionary, flag: String) -> String:
	var f: Variant = st.get("flags")
	if not f is Dictionary or not (f as Dictionary).has(flag):
		return "undefined"
	return Smoke._tpl((f as Dictionary)[flag])


## keyChecks's plate: the running step's banner (`__sv.top().current?.banner`): {tone, sub, y, h}, null when none.
func _keys_plate() -> Variant:
	var t: SvScene = top()
	var cur: Step = (t as StoryScene).current if t is StoryScene else null
	var b: Variant = cur.get("banner") if cur != null else null
	if not b is ResultBanner:
		return null
	var banner: ResultBanner = b
	return {"tone": banner.tone, "sub": banner.sub_text, "y": banner.rect.y, "h": banner.rect.h}


## keyChecks's `bridge()`: the flying bridge seen as a player sees it: where the bridge's end swings (`x`, the sea's
## sway) and how high it lifts (`lift`), the opening nearest it, and whether a drop now would bite (`good`: on the
## crest, a little early since the key lands a frame later, over an opening the axe-man does not hold, within half the
## bite); the bridge's phase, its lock, the needle, how many are over, the metrics' minis. `done` (with the minis) when
## the running step's game is no BridgeGame. (A top that is no story scene, which the TS's `debugState()` would throw
## on, is `done` with no minis: the checks after it fail.)
func _bridge_probe() -> Dictionary:
	var t: SvScene = top()
	if not t is StoryScene:
		return {"done": true, "minis": []}
	var sc: StoryScene = t
	var d: Dictionary = sc.debug_state()
	var minis: Array = ((d["metrics"] as Dictionary)["minis"] as Array).duplicate()
	var cur: Step = sc.current
	var g_v: Variant = cur.get("game") if cur != null else null
	if not g_v is MiniGame or (g_v as MiniGame).kind != "BridgeGame":
		return {"done": true, "minis": minis}
	var g: BridgeGame = g_v
	var b: FlyingBridge.BridgeState = g.s
	var cfg: Dictionary = g.cfg
	var x: float = JsMath.sin(float(cfg["SWING_RATE"]) * b.t) * float(cfg["SWING"])
	var lift: float = (1 + JsMath.sin(float(cfg["SWELL_RATE"]) * b.t - PI / 2)) / 2
	var near: Array = []
	var openings: Array = cfg["OPENINGS"]
	for k: int in openings.size():
		near.append({"o": float(openings[k]), "k": float(k)})
	var nearer: Callable = func(p: Dictionary, q: Dictionary) -> float: return absf(float(p["o"]) - x) - absf(float(q["o"]) - x)
	StableSort.sort(near, nearer)
	var first: Dictionary = near[0]
	# Drop a little early: the key lands a frame or two later.
	var good: bool = lift >= float(cfg["CREST"]) + 0.02 and first["k"] != b.axe \
		and absf(x - float(first["o"])) < float(cfg["BITE_X"]) * 0.5
	return {"done": false, "phase": b.phase, "lock": b.lock, "needle": b.needle, "crossed": b.crossed, "good": good,
		"minis": minis}


## The running game's kind (`s.game?.name`), "" with none.
static func _keys_game(st: Dictionary) -> String:
	var g: Variant = st.get("game")
	return str((g as Dictionary)["name"]) if g is Dictionary else ""


## The same as a template writes `${s.game?.name}`: "undefined" with none.
static func _keys_game_text(st: Dictionary) -> String:
	var g: Variant = st.get("game")
	return str((g as Dictionary)["name"]) if g is Dictionary else "undefined"


## A field of the state's choice (`s.choice?.<field>`), null when there is no choice.
static func _choice(st: Dictionary, field: String) -> Variant:
	var c: Variant = st.get("choice")
	return (c as Dictionary).get(field) if c is Dictionary else null


## The choice's ids as `s.choice?.ids.join()` writes them ("" with no choice).
static func _choice_ids(st: Dictionary) -> String:
	var ids: Variant = Smoke._choice(st, "ids")
	return ",".join(PackedStringArray(ids as Array)) if ids is Array else ""


## A field of the choice as a template writes `${s.choice?.<field>}`: "undefined" with no choice.
static func _choice_text(st: Dictionary, field: String) -> String:
	if not st.get("choice") is Dictionary:
		return "undefined"
	return Smoke._tpl(Smoke._choice(st, field))


## The metrics' minis as `s.minis.join()` writes them.
static func _minis(st: Dictionary) -> String:
	var m: Variant = st.get("minis")
	return ",".join(PackedStringArray(m as Array)) if m is Array else ""


## A field of the state as a template writes `${s.<key>}`: "undefined" when the state has no such key (a top that is no
## story scene, the TS's `debugState` missing).
static func _state_text(st: Dictionary, key_name: String) -> String:
	return Smoke._tpl(st[key_name]) if st.has(key_name) else "undefined"


## A value as a JS template literal writes it (`${v}`): null "null", a number as JS writes it (NaN and the infinities
## by name), an array its elements joined by commas (a null element as "").
static func _tpl(v: Variant) -> String:
	if v == null:
		return "null"
	if v is bool:
		return "true" if v else "false"
	if v is float or v is int:
		var x: float = float(v)
		if is_nan(x) or is_inf(x):
			return JsNumber.to_str(x)
		return JsJson.number_text(x)
	if v is Array:
		var parts: PackedStringArray = PackedStringArray()
		for e: Variant in v:
			parts.append("" if e == null else Smoke._tpl(e))
		return ",".join(parts)
	return str(v)


## story-smoke.mjs's `menuChecks`, its story part (the walk's part, from the walk's Back to OPTIONS' WORLD, is phase
## 06's `menus-walk`, which plays scripts/greenzone-smoke.mjs's walk through the same screens): the story menu's level
## list (Escape and Back return to the story menu, once; Back and Escape on the story menu go to the title); a story
## scene: Back opens and closes the pause, a resize under the pause leaves the hidden MENU corner off; the story pause
## asks too (SKIP SCENE, and Back says no; RESTART SCENE, and YES pressed twice restarts the scene once); J continues,
## confirms and picks wherever Space and Enter do (a card, the Briefing, the pause's RESUME, the GLOSSARY closed); the
## Briefing's hint follows the input in use; the GLOSSARY's pages turned by the arrows; Escape closes OPTIONS (the title
## not built again without an ART change) and the NEW GAME? question, and does nothing on the title; J mashed through a
## question's prompt picks nothing, a J once the answers are shown picks one; a tap on the card: the Briefing says TAP
## TO START; no error logged. The TS's glitch counter is `_count_glitches` (and, Godot-only, `_wait_counting`: the
## scenes the glitches bring). Godot-only:
## COUCH and the GLOSSARY closed by Back, COUCH by J. The GLOSSARY's and COUCH's checks run when their screens are
## among the project's classes (GlossaryScene and GlossaryEntries, CouchScene, ported in this phase alongside:
## `_has_classes`).
func group_menus() -> bool:
	var errors_before: int = _counter.errors.size()
	var f: Flow = flow() as Flow
	var s: StoryFlow = story()
	if not check(f != null and s != null, "the full game's flow and story"):
		return false
	_fresh_page(f)
	_settle()
	# The walk's part (story-smoke.mjs's first checks of menuChecks).
	_menus_walk_part(f, errors_before)

	# The story menu's level list: Escape and Back return to the story menu, once.
	s.open_menu()
	wait_ms(600)
	# A new story: the list starts at LEVEL 1 (no BEGIN row).
	_key_wait("Enter", 1200)
	check(top_kind() == "StoryChapterScene", "the story menu opens a level")
	var menus: Dictionary = {}
	_note_scenes("StoryMenuScene", menus)
	_count_glitches()
	key("Escape", 0)
	var menus_made: int = _wait_counting(1200, "StoryMenuScene", menus)
	var glitches: int = _glitches()
	check(top_kind() == "StoryMenuScene" and glitches == 1 and menus_made == 1,
		"Escape on the level list goes back once (%d transition(s), %d menu(s) made)" % [glitches, menus_made])
	wait_ms(400)
	# A new story menu: LEVEL 1 again.
	_key_wait("Enter", 1200)
	var reopened: String = top_kind()
	_android_back()
	wait_ms(500)
	var after: String = top_kind()
	check(reopened == "StoryChapterScene" and after == "StoryMenuScene",
		"Back on the level list goes back to the story menu (%s -> %s)" % [reopened, after])
	wait_ms(400)
	_android_back()
	wait_ms(1000)
	check(top_kind() == "TitleScene", "Back on the story menu goes to the title (%s)" % top_kind())
	s.open_menu()
	wait_ms(800)
	_key_wait("Escape", 90)
	wait_ms(1200)
	check(top_kind() == "TitleScene", "Escape on the story menu goes to the title (%s)" % top_kind())

	# A story scene: Back opens and closes the pause menu; a resize under it keeps MENU off.
	s.debug_play("1.1")
	wait_ms(900)
	_android_back()
	check(top_kind() == "StoryPauseScene", "Back pauses a story scene")
	var was_window: Vector2i = Game.window_override
	var size: Vector2i = Game.window_size()
	Game.window_override = Vector2i(size.x - 20, size.y)
	game.resize()
	wait_ms(300)
	Game.window_override = was_window
	game.resize()
	wait_ms(300)
	_click(game.width - 14, 12)
	wait_ms(400)
	check(top_kind() == "StoryPauseScene", "after a resize, a tap on the hidden MENU corner leaves the pause menu open")
	_android_back()
	check(top_kind() == "StoryScene", "Back resumes the story scene")
	# The story pause asks too: SKIP SCENE, and Back says no; RESTART SCENE, and YES pressed twice restarts the scene once.
	_android_back()
	for k: int in 2:
		_key_wait("ArrowDown", 90)  # SKIP SCENE
	_key_wait("Enter", 400)
	var asked_skip: String = top_kind()
	_android_back()
	var skip_no: String = top_kind()
	check(asked_skip == "ConfirmScene" and skip_no == "StoryPauseScene" and _top_shown(),
		"SKIP SCENE asks first; Back says no and shows the pause again (%s -> %s)" % [asked_skip, skip_no])
	_key_wait("ArrowUp", 90)  # RESTART SCENE
	var story_scene: SvScene = game.scenes.all[0]
	_key_wait("Enter", 400)
	var asked_restart: String = top_kind()
	var scenes: Dictionary = {}
	_note_scenes("StoryScene", scenes)
	_count_glitches()
	key("ArrowUp", 0)  # YES
	key("Enter", 0)
	var made: int = _wait_counting(30, "StoryScene", scenes)
	key("Enter", 0)
	made += _wait_counting(1400, "StoryScene", scenes)
	var fresh: bool = top() != story_scene
	var restart_glitches: int = _glitches()
	check(asked_restart == "ConfirmScene" and top_kind() == "StoryScene" and fresh and restart_glitches == 1 and made == 1,
		"RESTART SCENE asks first; YES pressed twice restarts the scene once (%s; %s, fresh %s, %d transition(s), %d scene(s) made)" % [
		asked_restart, top_kind(), fresh, restart_glitches, made])

	# J (and X) continue, confirm and pick wherever Space / Enter do (Input.consumeContinue).
	s.new_game()
	wait_ms(900)
	var card: String = top_kind()
	_key_wait("KeyJ", 90)
	wait_ms(1400)
	var after_card: String = top_kind()
	check(card == "StoryCardScene" and after_card == "BriefingScene", "J advances a story card (%s -> %s)" % [card, after_card])
	var touch: bool = game.input.using_touch
	var prompt: String = text_of(top().get("prompt")) if top_kind() == "BriefingScene" else ""
	check(prompt == ("TAP TO START" if touch else "PRESS SPACE"),
		"the Briefing's hint follows the input in use, like every other hint (%s, touch seen: %s)" % [prompt, touch])
	_key_wait("KeyJ", 90)
	wait_ms(500)
	check(top_kind() == "GameScene", "J starts the walk from the Briefing")
	s.debug_play("1.1")
	wait_ms(900)
	_key_wait("Escape", 90)
	wait_ms(300)
	var paused: String = top_kind()
	_key_wait("KeyJ", 90)
	wait_ms(400)
	var resumed: String = top_kind()
	check(paused == "StoryPauseScene" and resumed == "StoryScene", "J picks the selected menu item (RESUME: %s -> %s)" % [paused, resumed])
	# Each of the next checks starts from a fresh title, so one failure does not hide the others.
	if _has_classes(["GlossaryScene", "GlossaryEntries"]):
		_fresh_title()
		top_action("glossary").call()
		wait_ms(500)
		var glossary: String = top_kind()
		# The arrows turn the GLOSSARY's pages (right, right, left: page 2 of 41), down jumps a section.
		_key_wait("ArrowRight", 90)
		wait_ms(150)
		_key_wait("ArrowRight", 90)
		wait_ms(150)
		_key_wait("ArrowLeft", 90)
		wait_ms(150)
		var turned: Variant = top().get("page_index")
		_key_wait("ArrowDown", 90)
		wait_ms(150)
		var jumped: Variant = top().get("page_index")
		check(turned is float and turned == 1.0 and jumped is float and jumped == 4.0 \
				or turned is int and turned == 1 and jumped is int and jumped == 4,
			"the arrows turn the GLOSSARY's pages (right, right, left -> %s; down -> %s)" % [turned, jumped])
		_key_wait("KeyJ", 90)
		wait_ms(300)
		var after_glossary: String = top_kind()
		check(glossary == "GlossaryScene" and after_glossary == "TitleScene", "J closes the GLOSSARY card (%s -> %s)" % [glossary,
			after_glossary])
	else:
		print("  skip the GLOSSARY's checks: GlossaryScene (ui/screens/glossary_scene.gd) is not in the project's classes yet")
	# Godot-only (the TS smoke opens neither from the title's Back): COUCH and the GLOSSARY open from the title, and the
	# Android Back closes each and shows the title again; J closes COUCH too (Input.consumeContinue, as on the GLOSSARY).
	for screen: Array in [["couch", "CouchScene"], ["glossary", "GlossaryScene"]]:
		if not _has_classes([screen[1]] as Array[String]):
			print("  skip %s's Back: %s is not in the project's classes yet" % [screen[1], screen[1]])
			continue
		_fresh_title()
		top_action(screen[0]).call()
		wait_ms(500)
		var opened: String = top_kind()
		_android_back()
		check(opened == screen[1] and title_shown(), "Back closes %s and shows the title again (%s -> %s)" % [
			str(screen[0]).to_upper(), opened, top_kind()])
	if _has_classes(["CouchScene"]):
		_fresh_title()
		top_action("couch").call()
		wait_ms(500)
		var couch: String = top_kind()
		_key_wait("KeyJ", 90)
		wait_ms(300)
		check(couch == "CouchScene" and title_shown(), "J closes the COUCH card (%s -> %s)" % [couch, top_kind()])

	# Escape does what Back does on OPTIONS and on the NEW GAME? question; on the title, nothing.
	_fresh_title()
	top_action("options").call()
	wait_ms(500)
	var options: String = top_kind()
	var backdrop: GameScene = f.current
	_key_wait("Escape", 90)
	wait_ms(300)
	var same_backdrop: bool = f.current == backdrop
	check(options == "OptionsScene" and title_shown(), "Escape closes OPTIONS and shows the title again (%s -> %s)" % [options, top_kind()])
	check(same_backdrop, "without an ART change, the title is not built again on the way out")
	# A saved story, so NEW GAME asks first.
	s.debug_reset()
	(s.state["completed"] as Array).append("1.0")
	Storage.set_value(CampaignSave.KEY, s.state)
	_fresh_title()
	top_action("new_game").call()
	wait_ms(500)
	var confirm: String = top_kind()
	_key_wait("Escape", 90)
	wait_ms(300)
	check(confirm == "ConfirmScene" and title_shown(), "Escape closes the NEW GAME? question and shows the title again (%s -> %s)" % [
		confirm, top_kind()])
	_fresh_title()
	_key_wait("Escape", 90)
	wait_ms(400)
	check(title_shown(), "Escape on the title does nothing (Back quits there; %s)" % top_kind())
	# Fast text and J held down to skip dialogue: the presses never pick an answer not yet shown.
	game.update_settings(func(st: Settings) -> void: st.text_speed = "instant")
	# The presses are timed by the question's own clock (game time), not the wall clock, so a busy machine cannot push
	# them past the prompt and the guard (0.3 s + STORY.CHOICE_GUARD).
	var mashed: int = 0
	var attempt: int = 0
	while attempt < 3 and mashed < 3:
		mashed = 0
		# 1.5's question (IS THAT HER BALL?): 1.3's is optional since the bowl pilot, never on the ordinary path.
		s.debug_play("1.5")
		wait_ms(600)
		for k: int in 30:
			if _story_step() == "AskStep":
				break
			if top() is StoryScene:
				(top() as StoryScene).debug_skip()
			wait_ms(100)
		for k: int in 12:
			var t: float = _ask_time()
			if t < 0 or t > 0.48:
				break
			key("KeyJ", 0)
			mashed += 1
			wait_ms(40)
		attempt += 1
	wait_ms(600)
	# (A copy, as the page's evaluate returns one: debug_state's `metrics` is the scene's own.)
	var asked: Dictionary = (top() as StoryScene).debug_state().duplicate(true) if top() is StoryScene else {}
	_key_wait("KeyJ", 90)
	wait_ms(300)
	var answered: Dictionary = (top() as StoryScene).debug_state().duplicate(true) if top() is StoryScene else {}
	var asked_choices: Array = (asked.get("metrics", {}) as Dictionary).get("choices", [])
	var answered_choices: Array = (answered.get("metrics", {}) as Dictionary).get("choices", [])
	check(mashed >= 3 and asked.get("step") == "AskStep" and asked_choices.is_empty(),
		"J mashed through a question's prompt picks nothing (%d presses; %s, picked: %s)" % [mashed, asked.get("step"),
		", ".join(PackedStringArray(asked_choices)) if not asked_choices.is_empty() else "none"])
	check(answered_choices.size() == 1, "a J once the answers are shown picks one (%s)" % [", ".join(PackedStringArray(answered_choices))
		if not answered_choices.is_empty() else "none"])
	game.update_settings(func(st: Settings) -> void: st.text_speed = "normal")

	# The same Briefing reached with a finger on a phone: the touch wording (the runner counts as a touch screen).
	s.new_game()
	wait_ms(900)
	_touch_tap(200, 500)
	wait_ms(1400)
	var touched_top: String = top_kind()
	var touched: bool = game.input.using_touch
	var touch_prompt: String = text_of(top().get("prompt")) if touched_top == "BriefingScene" else ""
	check(touched_top == "BriefingScene" and touched and touch_prompt == "TAP TO START",
		"a tap on the card: the Briefing says TAP TO START (%s, touch seen: %s)" % [touch_prompt, touched])
	var logged: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	check(logged.is_empty(), "no page errors (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	# Godot-only: a fresh page again (nothing saved, the default settings, the title), the next group's start.
	game.input.using_touch = false
	_leave(f, s)
	return true


## A group's end (Godot-only): the game's own audio engine back (`_audio_back`), the story's campaign fresh, then a
## fresh page (`_fresh_page`: nothing saved, the default settings and art, the title built again when they changed), the
## title shown, no transition running.
func _leave(f: Flow, s: StoryFlow) -> void:
	_audio_back()
	s.debug_reset()
	if top_kind() != "TitleScene":
		_to_title()
	_fresh_page(f)
	_settle()
	check(title_shown() and _saved().is_empty(), "back to the title, nothing saved (%s)" % top_kind())


## A group's start (Godot-only): the title on top, shown, no transition running (a group run after another may find
## the title still under the glitch that brought it).
func _settle() -> void:
	until_kind("TitleScene", 120, title_shown)
	var k: int = 0
	while k < 120 and game.transition.busy:
		step(1)
		k += 1


## Whether every class of `names` is a global class of the project (its script in the tree and known to the class
## cache: npm run prepare), as a screen ported alongside this group must be before its checks run.
static func _has_classes(names: Array[String]) -> bool:
	var known: Dictionary = {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		known[str(c["class"])] = ResourceLoader.exists(str(c["path"]))
	for n: String in names:
		if not known.get(n, false):
			return false
	return true


## story-smoke.mjs's `freshTitle`: `__sv.flow.toTitle()`, then 1500 ms.
func _fresh_title() -> void:
	flow().to_title()
	wait_ms(1500)


## The kind of the story scene's current step (`__sv.top().debugState?.().step`), "" when the top is no story scene or
## no step runs.
func _story_step() -> String:
	var t: SvScene = top()
	if not t is StoryScene:
		return ""
	var st: Variant = (t as StoryScene).debug_state()["step"]
	return st if st is String else ""


## The question's own clock (`__sv.top().current?.t`: AskStep's `_t`), -1 when no question runs.
func _ask_time() -> float:
	var t: SvScene = top()
	var cur: Step = (t as StoryScene).current if t is StoryScene else null
	var at: Variant = cur.get("_t") if cur != null and cur.kind == "AskStep" else null
	return float(at) if at is float else -1.0


## story-smoke.mjs's `controlsChecks`, by steps with the loop stopped (no wall-clock waits): the joystick and the
## buttons come back after the pause menu (closed with Back and with RESUME); two cut-ins in one walk; a thumb held on
## the joystick through a cut-in drives him again once the walk is back; CONTROLS > RUN: PUSH STICK (no RUN button, a
## light push walks, a full push runs), HOLD mid-walk (the button back, a full push walks) and back; a walking-pace walk
## never runs; the Green Zone as the story's 1.0: the briefing (its touch hint as RUN works), the controls and HUD after
## it and after the pause, CONTROLS from its pause (BUTTONS: LEFT HAND mirrors the buttons, the radar moves off them),
## and PUSH STICK there (a full push runs and spends energy; out of energy he walks). The two cut-ins are 2.3's pickups
## walk (the sword's card and the belt's), as the TS plays them (phase 09 stood 1.2's dark corner in for them, before
## level 2 was ported). The pointer events go to the game's own PointerDevice (`SvInput._pointer`, the handlers the
## canvas calls), at window px of logical positions.
func group_controls() -> bool:
	var f: Flow = flow() as Flow
	var s: StoryFlow = story()
	if not check(f != null and s != null, "the full game's flow and story"):
		return false
	_fresh_page(f)
	_settle()
	Runner._clear_dir(Storage.dir)
	s.debug_reset()
	s.debug_play("1.2")
	sv_step(30)
	check(_to_walk(), "a walk starts in 1.2")
	sv_step(30)
	var c: Dictionary = _live()
	check(_is_live(c), "the walk has its controls (%s)" % _show(c))
	for pair: Array in [["Back", "back"], ["RESUME", "confirm"]]:
		press("menu", 24)
		var paused: String = top_kind()
		press(pair[1], 40)
		c = _live()
		check(paused != "StoryScene" and top_kind() == "StoryScene" and _walk_step() == "WalkStep" and _is_live(c),
			"the pause menu (%s) closed with %s: the walk has its controls again (%s)" % [paused, pair[0], _show(c)])
	# Two cut-ins in one walk: the sword and the belt in 2.3.
	s.debug_play("2.3")
	sv_step(30)
	check(_to_walk(2), "the pickups walk starts in 2.3")
	for m: String in ["2", "3"]:
		if top() is StoryScene:
			var at: SvProjection.Vec2 = (top() as StoryScene).marker(m)
			(top() as StoryScene).player.set_grid_position(at.x, at.y)
		sv_step(30)
		var k2: int = 0
		while k2 < 30 and _walk_step() != "WalkStep":
			press("confirm", 20)
			k2 += 1
	sv_step(30)
	c = _live()
	check(_walk_step() == "WalkStep" and _is_live(c),
		"after the second pickup's card the walk has its controls (%s)" % _show(c))

	# A thumb held on the joystick through a cut-in (the sword's card in 2.3) drives him again once the walk is back,
	# without lifting it. Pointer events go to the game's own PointerDevice (the handlers the canvas calls), at logical
	# positions.
	s.debug_play("2.3")
	sv_step(30)
	check(_to_walk(2), "the pickups walk starts in 2.3 again")
	_thumb_t = 1000.0
	# Two tiles before the sword, the thumb pushing up-right on screen (toward it).
	if top() is StoryScene:
		var m2: SvProjection.Vec2 = (top() as StoryScene).marker("2")
		(top() as StoryScene).player.set_grid_position(m2.x, m2.y + 2.2)
	sv_step(2)
	var zone: InputTypes.Zone = game.input.joystick_zone
	var tx: float = JsMath.round(zone.x + zone.w / 3)
	var ty: float = JsMath.round(zone.y + zone.h * 0.7)
	_thumb("down", 7, tx, ty)
	_thumb("move", 7, tx + 12, ty - 12)
	var cut: String = ""
	for k: int in 40:
		if cut != "":
			break
		sv_step(3)
		var st: String = _story_step()
		if st != "WalkStep" and st != "ResumeStep":
			cut = st
	sv_step(30)
	press("confirm", 10)
	var k3: int = 0
	while k3 < 20 and _walk_step() != "WalkStep":
		press("confirm", 10)
		k3 += 1
	var q0: SvProjection.Vec2 = _player_at()
	for k: int in 6:
		_thumb("move", 7, tx + 12 + (k % 2), ty - 12 - (k % 2))
		sv_step(10)
	var q1: SvProjection.Vec2 = _player_at()
	var moved: float = JsMath.hypot(q1.x - q0.x, q1.y - q0.y)
	_thumb("up", 7, tx + 12, ty - 12)
	# The other checks play with the keyboard's hints.
	game.input.using_touch = false
	check(cut == "CardStep" and moved > 2,
		"a thumb held through the sword's card (%s) drives him again: %s tiles in 60 steps" % [cut, JsMath.to_fixed(moved, 2)])

	# CONTROLS > RUN: PUSH STICK (the default): no RUN button; a light push of the joystick walks, a full push runs.
	# HOLD (CONTROLS, also from the pause menu) brings the button back at once, and then a full push walks. A
	# walking-pace walk (1.1) never runs. A thumb at a logical distance from where it went down, up-right on screen
	# (pointer id 8).
	var run_before: String = game.settings.controls.run
	var R: float = Config.INPUT.JOYSTICK_RADIUS
	_thumb_t = 5000.0
	_set_run("stick")
	s.debug_play("1.2")
	sv_step(30)
	check(_to_walk(), "a walk where he may run starts (1.2), RUN: PUSH STICK")
	sv_step(10)
	var rb: Dictionary = _run_button()
	check(not rb["shown"] and not rb["live"], "PUSH STICK: no RUN button (%s)" % _show_run(rb))
	var light: Dictionary = _thumb_push(R * 0.45, 20)
	var full: Dictionary = _thumb_push(R * 1.5, 20)
	check(light["moving"] and not light["running"] and full["moving"] and full["running"],
		"PUSH STICK: a light push walks (running %s), a full push runs (running %s); threshold %s of %s px" % [light["running"],
		full["running"], JsNumber.to_str(Config.INPUT.STICK_RUN_AT), JsNumber.to_str(R)])
	_set_run("hold")
	sv_step(2)
	rb = _run_button()
	var hold_full: Dictionary = _thumb_push(R * 1.5, 20)
	check(rb["shown"] and rb["live"] and hold_full["moving"] and not hold_full["running"],
		"RUN: HOLD mid-walk: the RUN button is back (%s) and a full push walks (running %s)" % [_show_run(rb), hold_full["running"]])
	_set_run("stick")
	sv_step(2)
	rb = _run_button()
	check(not rb["shown"] and not rb["live"], "back to PUSH STICK mid-walk: the RUN button goes (%s)" % _show_run(rb))
	s.debug_play("1.1")
	sv_step(30)
	check(_to_walk(), "the walking-pace walk starts (1.1)")
	sv_step(10)
	rb = _run_button()
	var paced: Dictionary = _thumb_push(R * 1.5, 20)
	check(not rb["shown"] and not rb["live"] and paced["moving"] and paced["held"] and not paced["running"],
		"1.1 (no running): a full push walks (asked %s, running %s; %s)" % [paced["held"], paced["running"], _show_run(rb)])
	game.input.using_touch = false

	# The Green Zone (the story's 1.0): the briefing (its touch hint as RUN works now), then the pause.
	game.input.using_touch = true
	f.play_green_zone(1.0, func() -> void: pass)
	sv_step(30)
	var briefing: String = top_kind()
	var touch_hint: String = text_of(top().get("hint")) if briefing == "BriefingScene" else ""
	game.input.using_touch = false
	check(briefing == "BriefingScene", "the briefing comes first (%s)" % briefing)
	check(touch_hint.contains("DRAG FAR TO RUN") and not touch_hint.contains("RUN TO RUN") and not touch_hint.contains("BARK, RUN"),
		"PUSH STICK: the briefing's touch hint has no RUN button (%s)" % touch_hint.replace("\n", " / "))
	press("confirm", 40)
	c = _gz_live()
	check(top_kind() == "GameScene" and _is_live(c), "after the briefing the walk has its controls and HUD (%s)" % _show(c))
	for pair: Array in [["Back", "back"], ["RESUME", "confirm"]]:
		press("menu", 24)
		var paused: String = top_kind()
		press(pair[1], 40)
		c = _gz_live()
		check(paused == "PauseScene" and top_kind() == "GameScene" and _is_live(c),
			"the pause (%s) closed with %s: the controls and HUD are back (%s)" % [paused, pair[0], _show(c)])
	# CONTROLS from the Green Zone's pause: the CONTROLS screen of OPTIONS. BUTTONS: LEFT HAND there mirrors the walk's
	# buttons; Back comes back to the pause, Back again resumes the walk. The radar moves off the mirrored buttons with
	# no resize (the HUD lays out again on the hand).
	var radar_before: Dictionary = _radar()
	press("menu", 24)
	var gz_rows: Array[String] = []
	var menu: Menu = top_menu() as Menu
	if menu != null:
		for r: SvMenuButton in menu.rows:
			var label: Variant = r.item.label
			gz_rows.append(str((label as Callable).call()) if label is Callable else str(label))
	for k: int in gz_rows.find("CONTROLS"):
		press("down", 2)
	press("confirm", 24)
	var controls_top: String = top_kind()
	for k: int in 5:
		press("down", 2)  # SWIPE UP, SWIPE DOWN, DOUBLE TAP, RUN, SWITCHER, BUTTONS
	press("confirm", 6)
	var hand: String = game.settings.controls.hand
	press("back", 12)
	var back_to: String = top_kind()
	press("back", 40)
	c = _gz_live()
	var gz_zone: InputTypes.Zone = game.input.joystick_zone
	check(gz_rows.has("CONTROLS") and controls_top == "ControlsScene" and hand == "left" and back_to == "PauseScene",
		"CONTROLS from the Green Zone's pause opens the CONTROLS screen (%s; BUTTONS: %s hand) and Back comes back to the pause (%s)" % [
		controls_top, hand, back_to])
	check(top_kind() == "GameScene" and _is_live(c) and gz_zone.x > 0,
		"after CONTROLS the walk has its controls, mirrored for the left hand (joystick zone from x %s; %s)" % [
		JsNumber.to_str(gz_zone.x), _show(c)])
	var radar_after: Dictionary = _radar()
	check(float(radar_before["x"]) < float(radar_before["w"]) / 2 and float(radar_after["x"]) > float(radar_after["w"]) / 2
		and JsMath.hypot(float(radar_after["x"]) - float(radar_after["barkX"]), float(radar_after["y"]) - float(radar_after["barkY"]))
		> 17 + float(radar_after["barkR"]),
		"the radar went to the other side, off the mirrored BARK (radar x %s -> %s; BARK at x %s)" % [
		JsNumber.to_str(float(radar_before["x"])), JsNumber.to_str(float(radar_after["x"])), JsNumber.to_str(float(radar_after["barkX"]))])
	game.update_settings(func(st: Settings) -> void: st.controls.hand = "right")
	# PUSH STICK in the Green Zone: no RUN button; a full push runs and spends energy; emptied, he walks on (until
	# ENERGY.MIN_TO_RUN is back).
	rb = _run_button()
	var walk: GameScene = top() as GameScene
	if walk != null:
		walk.player.energy.refill()
	var fresh: Dictionary = _thumb_push(R * 1.5, 30)
	if walk != null:
		walk.player.energy.value = 8
	var spent: Dictionary = _thumb_push(R * 1.5, 60)
	check(not rb["shown"] and not rb["live"] and fresh["running"] and float(fresh["energy"]) < 100 and spent["tired"]
		and not spent["running"] and spent["moving"],
		"Green Zone, PUSH STICK: no RUN button (%s); a full push runs (energy 100 -> %s), and out of energy he walks (tired %s, running %s)" % [
		_show_run(rb), JsMath.to_fixed(float(fresh["energy"]), 0), spent["tired"], spent["running"]])
	game.input.using_touch = false
	_set_run(run_before)
	# (The TS goes to the title and starts the page's loop again: the runner keeps it stopped.) Godot-only: a fresh page
	# again (nothing saved, the default settings, the title), the next group's start.
	_leave(f, s)
	return true


## The pointer events' clock (ms, the TS's `t`: 16 ms a pointer event).
var _thumb_t: float = 0.0


## story-smoke.mjs's `__svThumb` / `__svStick`: a touch pointer `id` going down, moving or up at a logical position,
## straight to the game's own PointerDevice (the handlers the canvas calls), at the window px of that position.
func _thumb(kind: String, id: int, lx: float, ly: float) -> void:
	_thumb_t += 16
	var p: PointerDevice = game.input._pointer
	var at: float = _thumb_t / 1000
	if kind == "down":
		p.on_pointer_down(id, "touch", _window_x(lx), _window_y(ly), at)
	elif kind == "move":
		p.on_pointer_move(id, _window_x(lx), _window_y(ly), at)
	else:
		p.on_pointer_up(id, at, false)


## story-smoke.mjs `thumbPush`: a thumb down in the joystick zone, pushed `d` px up-right on screen for `n` steps; what he
## did (running, moving, the RUN asked, his energy and whether he is tired); lifted, then 4 steps.
func _thumb_push(d: float, n: int) -> Dictionary:
	var z: InputTypes.Zone = game.input.joystick_zone
	var x: float = JsMath.round(z.x + z.w / 3)
	var y: float = JsMath.round(z.y + z.h * 0.7)
	var k: float = d / JsMath.SQRT2
	_thumb("down", 8, x, y)
	_thumb("move", 8, x + k, y - k)
	sv_step(n)
	var p: Zampano = top().get("player") as Zampano
	var r: Dictionary = {"running": p.running if p != null else false, "moving": p.moving if p != null else false,
		"held": game.input.run_held, "energy": p.energy.value if p != null else NAN,
		"tired": p.energy.exhausted if p != null else false}
	_thumb("up", 8, x + k, y - k)
	sv_step(4)
	return r


## CONTROLS > RUN set as the CONTROLS screen sets it (Game.update_settings).
func _set_run(run: String) -> void:
	game.update_settings(func(st: Settings) -> void: st.controls.run = run)


## story-smoke.mjs `live`: what the player can touch now: the controls drawn, the joystick and the round button live.
func _live() -> Dictionary:
	var t: SvScene = top()
	var controls: Variant = t.get("controls") if t != null else null
	var b: InputTypes.VirtualButton = game.input.buttons.get("bark")
	return {"visible": controls is TouchControls and (controls as TouchControls).visible,
		"joystick": game.input.joystick_enabled, "button": b != null and b.enabled}


## story-smoke.mjs `gz`: the same for the walk (`__sv.scene()`), its HUD too, and its MENU button live.
func _gz_live() -> Dictionary:
	var s: GameScene = walk_scene()
	var bark: InputTypes.VirtualButton = game.input.buttons.get("bark")
	var menu: InputTypes.VirtualButton = game.input.buttons.get("menu")
	return {"visible": s != null and s.controls.visible and s.hud.root.visible, "joystick": game.input.joystick_enabled,
		"button": bark != null and bark.enabled and menu != null and menu.enabled}


static func _is_live(c: Dictionary) -> bool:
	return c["visible"] and c["joystick"] and c["button"]


static func _show(c: Dictionary) -> String:
	return "visible %s, joystick %s, button %s" % [c["visible"], c["joystick"], c["button"]]


## story-smoke.mjs `runButton`: the RUN button drawn, and live under a finger.
func _run_button() -> Dictionary:
	var t: SvScene = top()
	var controls: Variant = t.get("controls") if t != null else null
	var run: InputTypes.VirtualButton = game.input.buttons.get("run")
	return {"shown": controls is TouchControls and (controls as TouchControls)._run_btn.visible,
		"live": run != null and run.enabled}


static func _show_run(b: Dictionary) -> String:
	return "button shown %s, live %s" % [b["shown"], b["live"]]


## story-smoke.mjs `toWalk`: debugSkip (and 6 steps) until the current step, unwrapped, is a walk, the `nth` seen.
func _to_walk(nth: int = 1) -> bool:
	var seen: int = 0
	for k: int in 80:
		if _story_step() == "WalkStep":
			seen += 1
			if seen >= nth:
				return true
		if top() is StoryScene:
			(top() as StoryScene).debug_skip()
		sv_step(6)
	return false


## story-smoke.mjs `walkStep`: the current step's kind, a ResumeStep unwrapped ("" when none).
func _walk_step() -> String:
	var t: SvScene = top()
	var c: Step = (t as StoryScene).current if t is StoryScene else null
	while c != null and c.kind == "ResumeStep":
		c = (c as Step.ResumeStep).inner
	return c.kind if c != null else ""


## Zampano's grid position in the story scene on top.
func _player_at() -> SvProjection.Vec2:
	var p: Zampano = (top() as StoryScene).player if top() is StoryScene else null
	return SvProjection.Vec2.new(p.gx, p.gy) if p != null else SvProjection.Vec2.new(NAN, NAN)


## story-smoke.mjs `radar`: the walk's radar centre, BARK's place and radius, the view's width.
func _radar() -> Dictionary:
	var s: GameScene = walk_scene()
	var b: InputTypes.VirtualButton = game.input.buttons.get("bark")
	var centre: SvProjection.Vec2 = s.hud._radar._center if s != null else SvProjection.Vec2.new(NAN, NAN)
	return {"x": centre.x, "y": centre.y, "barkX": b.x if b != null else NAN, "barkY": b.y if b != null else NAN,
		"barkR": b.r if b != null else NAN, "w": game.width}


## `menus`' first part, story-smoke.mjs's walk checks of `menuChecks` (the walk alone, `__sv.flow.play(1)`, and OPTIONS
## over the title), check for check: Android Back pauses and resumes the walk, which has no SKIP SCENE outside the
## story; RESTART asks first (Enter on NO, Escape and Back say no, the same walk) and YES pressed twice restarts it
## once; Game Over's RETRY and QUIT TO TITLE ask first (Escape says no) and RETRY, YES starts the walk again; QUIT TO
## TITLE asks first (NO shows the pause again) and YES pressed twice gives one title, the game going on; OPTIONS >
## CONTROLS and OPTIONS close with Back; MUSIC and SOUNDS saved apart and shown; DIFFICULTY cycles CRUSADER, SQUIRE,
## KNIGHT and saves each; ART both ways (saved, the bank loaded, the title rebuilt in it), and between them (phase 15)
## other starts of the game on the same storage: the saved ART used at the next start, a visit at `?art=current` (the
## row says so) and one at `?difficulty=crusader` (shown on the row, not saved); WORLD cycles CURVED, GLOBE, FLAT (saved,
## the stage on screen bent at once, the title not rebuilt), then (phase 15) visits at `?skip=game&world=globe` (the
## walk bent for that visit only), `?story=3.4&world=curved` (a story stage bent) and without `?world=` (the saved FLAT
## back). The TS opens those pages in a second browser context made from its page's storage; here each is the game's
## own start run again beside the run's game (`_open_context`, `_open_page`, `_close_page`, `_close_context`: see
## there). The TS's glitch counter is `_count_glitches` (and, Godot-only, `_wait_counting`: the scenes the glitches
## bring: a walk restarted twice would make two walks, a double QUIT two titles). The audio buses' levels are read on
## an unlocked engine standing in for the game's while MUSIC and SOUNDS change (as group_sounds plays on one), their
## gains once 700 ms of the engine's real-time approach have passed (its `_process`, which the runner's steps do not
## run). "The game goes on" after the double QUIT (the TS's `loopRunning`: the game's clock moved over 300 ms) is the
## clock moved by the runner's steps over those 300 ms: the loop is the runner's. `errors_before`: the logged errors
## before the group (the TS's page errors since `menuChecks` began).
func _menus_walk_part(f: Flow, errors_before: int) -> void:
	Runner._clear_dir(Storage.dir)
	f.play(1)
	wait_ms(900)
	_android_back()
	var walk_rows: PackedStringArray = row_labels(top_menu())
	check(top_kind() == "PauseScene", "Back pauses the walk")
	check(walk_rows.size() > 0 and not walk_rows.has("SKIP SCENE"),
		"the walk outside the story (?skip=game) has no SKIP SCENE (%s)" % ", ".join(walk_rows))
	_android_back()
	check(top_kind() == "GameScene", "Back resumes the walk")

	# RESTART asks first (the title's yes / no question): NO is selected, and Enter on it, Escape and Back all say no
	# and show the pause again; YES pressed twice restarts the walk once.
	_android_back()
	_key_wait("ArrowDown", 90)  # RESTART
	var walk: GameScene = f.current
	for how: String in ["Enter", "Escape", "Back"]:
		_key_wait("Enter", 400)
		var asked: String = top_kind()
		if how == "Back":
			_android_back()
		else:
			_key_wait(how, 300)
		var same: bool = f.current == walk
		check(asked == "ConfirmScene" and top_kind() == "PauseScene" and _top_shown() and same,
			"the walk's RESTART asks first; %s says no and shows the pause again (%s -> %s)" % [
			"Enter on NO" if how == "Enter" else how, asked, top_kind()])
	var walks: Dictionary = {}
	_note_scenes("GameScene", walks)
	_count_glitches()
	_key_wait("Enter", 400)
	key("ArrowUp", 0)  # YES
	key("Enter", 0)
	var made: int = _wait_counting(30, "GameScene", walks)
	key("Enter", 0)
	made += _wait_counting(1400, "GameScene", walks)
	var fresh: bool = f.current != walk
	var walk_glitches: int = _glitches()
	check(top_kind() == "GameScene" and fresh and walk_glitches == 1 and made == 1,
		"the walk's RESTART, YES pressed twice: restarted once (%s, fresh %s, %d transition(s), %d walk(s) made)" % [top_kind(),
		fresh, walk_glitches, made])

	# Game Over: RETRY and QUIT TO TITLE ask first; Escape says no and shows Game Over again; YES to RETRY starts the
	# walk again.
	walk = f.current
	var r: Rules = walk.rules
	while r.state == "playing":
		r.lose_life()
	wait_ms(2200)
	var over_top: String = top_kind()
	for row_label: Array in [[0, "RETRY"], [1, "QUIT TO TITLE"]]:
		var row: int = row_label[0]
		for k: int in row:
			_key_wait("ArrowDown", 90)
		_key_wait("Enter", 400)
		var asked: String = top_kind()
		_key_wait("Escape", 300)
		check(over_top == "GameOverScene" and asked == "ConfirmScene" and top_kind() == "GameOverScene" and _top_shown(),
			"Game Over's %s asks first; Escape says no and shows Game Over again (%s: %s -> %s)" % [row_label[1], over_top,
			asked, top_kind()])
		for k: int in row:
			_key_wait("ArrowUp", 90)
	_key_wait("Enter", 400)  # RETRY
	key("ArrowUp", 0)  # YES
	_key_wait("Enter", 1400)
	check(top_kind() == "GameScene" and f.current != walk, "Game Over's RETRY, YES: the walk starts again (%s, fresh %s)" % [
		top_kind(), f.current != walk])

	# QUIT TO TITLE asks first: NO shows the pause again; YES pressed twice gives one title.
	_android_back()
	for k: int in 6:
		_key_wait("ArrowDown", 90)  # RESUME, RESTART, SOUND, MUSIC, SOUNDS, CONTROLS, QUIT TO TITLE
	_key_wait("Enter", 400)
	var asked_quit: String = top_kind()
	_key_wait("Enter", 300)  # NO
	check(asked_quit == "ConfirmScene" and top_kind() == "PauseScene", "the walk's QUIT TO TITLE asks first; NO shows the pause again (%s)" % asked_quit)
	var titles: Dictionary = {}
	_note_scenes("TitleScene", titles)
	_key_wait("Enter", 400)
	key("ArrowUp", 0)  # YES
	key("Enter", 0)
	var shown_titles: int = _wait_counting(30, "TitleScene", titles)
	key("Enter", 0)
	shown_titles += _wait_counting(1600, "TitleScene", titles)
	var quit_top: String = top_kind()
	var time_before: float = game.time
	wait_ms(300)
	var going: bool = game.time > time_before
	var quit_errors: PackedStringArray = PackedStringArray(_counter.errors.slice(errors_before))
	check(quit_top == "TitleScene" and shown_titles == 1 and going and quit_errors.is_empty(),
		"QUIT TO TITLE, YES pressed twice: one title, the game goes on (%s; %d title(s))" % [quit_errors[0]
		if not quit_errors.is_empty() else "no errors", shown_titles])

	# Over the title: OPTIONS, CONTROLS, CONFIRM close with Back.
	top_action("options").call()
	wait_ms(500)
	for k: int in row_index(top_menu(), "CONTROLS"):
		_key_wait("ArrowDown", 90)
	_key_wait("Enter", 400)
	check(top_kind() == "ControlsScene", "OPTIONS > CONTROLS opens")
	_android_back()
	check(top_kind() == "OptionsScene", "Back closes CONTROLS")
	_android_back()
	check(title_shown(), "Back closes OPTIONS and shows the title again")

	# OPTIONS: MUSIC and SOUNDS are two levels, saved apart and given to the audio apart. From 70% each: MUSIC once
	# (100%), SOUNDS twice (100%, then OFF). (Godot: an unlocked engine stands in for the game's locked one meanwhile, so
	# that its buses exist to be read: see above.)
	var was_locked: bool = AudioEngine.locked
	AudioEngine.locked = false
	var live: AudioEngine = AudioEngine.new(game.settings)
	AudioEngine.locked = was_locked
	_stand_in(live)
	game.update_settings(func(st: Settings) -> void:
		st.music = 0.7
		st.sounds = 0.7)
	top_action("options").call()
	wait_ms(500)
	_key_wait("ArrowDown", 90)  # MUSIC
	_key_wait("Enter", 90)
	_key_wait("ArrowDown", 90)  # SOUNDS
	_key_wait("Enter", 90)
	_key_wait("Enter", 90)
	wait_ms(200)
	var saved_settings: Variant = Storage.get_value("settings", null)
	var st_saved: Dictionary = saved_settings if saved_settings is Dictionary else {}
	var level_rows: PackedStringArray = row_labels(top_menu()).slice(0, 3)
	check(st_saved.get("music") is float and st_saved["music"] == 1.0 and st_saved.get("sounds") is float and st_saved["sounds"] == 0.0
		and not st_saved.has("volume"), "OPTIONS saves MUSIC and SOUNDS apart (%s)" % JsJson.stringify({"music": st_saved.get("music"),
		"sounds": st_saved.get("sounds"), "volume": st_saved.get("volume")}))
	# What is actually heard: the engine's music and effects buses. (The TS: a bus's gain only moves while sound flows
	# through it, so a near-silent siren loop keeps the effects bus running while it is read; Godot's buses move in the
	# engine's `_process`, on real time, which the runner's steps do not run: the 700 ms are given to it at once.)
	# SOUNDS: OFF silences the effects; MUSIC: 100% is the title track's full level (AUDIO.MUSIC_FILE_VOLUME 0.55).
	game.audio.loop("siren", {"volume": 0.01})
	wait_ms(700)
	game.audio._process(0.7)
	var buses: AudioEngine.BusGains = game.audio.bus_values()
	var gains: Dictionary = {"music": null, "sfx": null, "master": null}
	if buses != null:
		gains = {"music": JsNumber.parse_decimal(JsMath.to_fixed(buses.music, 3)),
			"sfx": JsNumber.parse_decimal(JsMath.to_fixed(buses.sfx, 3)),
			"master": JsNumber.parse_decimal(JsMath.to_fixed(buses.master, 3))}
	game.audio.stop_loop("siren")
	_audio_back()
	check(buses != null and buses.sfx < 0.01 and buses.music > 0.5 and buses.master > 0.99,
		"the audio buses follow both levels (%s)" % JsJson.stringify(gains))
	check(level_rows.size() == 3 and level_rows[1] == "MUSIC: 100%" and level_rows[2] == "SOUNDS: OFF",
		"the rows show the new levels (%s)" % " | ".join(level_rows))
	_key_wait("Escape", 90)
	wait_ms(300)
	game.update_settings(func(st: Settings) -> void:
		st.music = 0.7
		st.sounds = 0.7)

	# OPTIONS > DIFFICULTY (the story's row, read as SQUIRE (EASY), KNIGHT (MEDIUM), CRUSADER (HARD)): from KNIGHT,
	# CRUSADER, SQUIRE and KNIGHT again in turn, each saved and the game's level with it.
	top_action("options").call()
	wait_ms(500)
	var before: String = _difficulty_now()
	var row_k: int = _difficulty_row()
	for k: int in maxi(row_k, 0):
		_key_wait("ArrowDown", 90)
	var turns: Array[String] = []
	for k: int in 3:
		_key_wait("Enter", 90)
		wait_ms(200)
		turns.append(_difficulty_now())
	check(before == "KNIGHT (MEDIUM)|knight|knight" and " ".join(turns) ==
		"CRUSADER (HARD)|crusader|crusader SQUIRE (EASY)|squire|squire KNIGHT (MEDIUM)|knight|knight",
		"OPTIONS > DIFFICULTY cycles CRUSADER, SQUIRE, KNIGHT and saves each (%s; %s)" % [before, " ".join(turns)])
	_key_wait("Escape", 90)
	wait_ms(300)

	# OPTIONS > ART (a temporary test option): NEW (TEST) loads the vibrant environment bank and saves the choice;
	# leaving OPTIONS rebuilds the title, whose Green Zone backdrop is drawn in the bank; a fresh start uses the saved
	# choice, and ?art= starts a visit with another bank (shown on the row); CURRENT goes back.
	check(str(Runner.sv().call("art")["bank"]) == "new", "Vibrant Color Ink is the default")
	_toggle_art_and_leave(f, "current")
	var art_new: Dictionary = _toggle_art_and_leave(f, "new")
	check(art_new["row"] == "ART: NEW (TEST)" and art_new["saved"] == true and art_new["bank"] == "new" and art_new["zones"] == 15,
		"OPTIONS > ART: NEW (TEST) loads and saves the vibrant art (%s)" % JsJson.stringify(art_new))
	check(art_new["top"] == "TitleScene" and art_new["rebuilt"] and art_new["shown"],
		"leaving OPTIONS after ART rebuilds the title's backdrop in that art (%s)" % JsJson.stringify(art_new))
	# Other starts of the game (same storage, fresh pages).
	var second: PageContext = _open_context()
	var restarted: Dictionary = _start_with(second, "")
	var overridden: Dictionary = _start_with(second, "?art=current")
	# ?difficulty= plays one visit at another level, shown on the row, and saves nothing.
	_open_page(second, "?difficulty=crusader")
	_wait_page("?difficulty=crusader", _page_on_title)
	_title_options()
	wait_ms(500)
	var hard_visit: Dictionary = {"game": game.difficulty, "row": _option_label("CRUSADER"),
		"saved": _saved_setting("difficulty", null)}
	_close_page(second)
	check(hard_visit["game"] == "crusader" and hard_visit["row"] == "CRUSADER (HARD)" and hard_visit["saved"] == "knight",
		"?difficulty=crusader plays one visit at CRUSADER, shown on the row, without saving it (%s)" % JsJson.stringify(hard_visit))
	_close_context(second)
	check(restarted["bank"] == "new" and restarted["row"] == "ART: NEW (TEST)",
		"the saved ART choice is used at the next start (%s)" % JsJson.stringify(restarted))
	check(overridden["bank"] == "current" and overridden["row"] == "ART: CURRENT",
		"?art=current starts a visit in the current art, and the row says so (%s)" % JsJson.stringify(overridden))
	var art_back: Dictionary = _toggle_art_and_leave(f, "current")
	check(art_back["row"] == "ART: CURRENT" and art_back["saved"] == false and art_back["bank"] == "current" and art_back["zones"] == 15
		and art_back["rebuilt"], "OPTIONS > ART: CURRENT goes back to the current art, title included (%s)" % JsJson.stringify(art_back))

	# OPTIONS > WORLD (a trial): FLAT, CURVED, GLOBE in turn, saved; the stage on screen (the title's park) is bent at
	# once, nothing is built again; ?world= picks a look for one visit.
	top_action("options").call()
	wait_ms(500)
	var backdrop: GameScene = f.current
	for k: int in maxi(row_index(top_menu(), "WORLD:", true), 0):
		_key_wait("ArrowDown", 90)
	var worlds: Array[String] = []
	for k: int in 3:
		_key_wait("Enter", 90)
		wait_ms(300)
		worlds.append(_world_now())
	check(" ".join(worlds) == "WORLD: CURVED|curved|curved|true WORLD: GLOBE|globe|globe|true WORLD: FLAT|flat|flat|false",
		"OPTIONS > WORLD cycles FLAT, CURVED, GLOBE, saves each and bends the stage on screen (%s)" % " ".join(worlds))
	_key_wait("Escape", 90)
	wait_ms(900)
	check(top_kind() == "TitleScene" and f.current == backdrop, "leaving OPTIONS after WORLD does not build the title again")
	var world_context: PageContext = _open_context()
	var walk_globe: Dictionary = _visit(world_context, "?skip=game&world=globe", _page_has_world)
	var story_curved: Dictionary = _visit(world_context, "?story=3.4&world=curved", _page_has_world)
	var title_flat: Dictionary = _visit(world_context, "", _page_on_title)
	_close_context(world_context)
	check(walk_globe["look"] == "globe" and walk_globe["curved"] and walk_globe.get("saved") == "flat"
		and (walk_globe["errors"] as Array).is_empty(),
		"?world=globe bends the Green Zone walk for that visit only (%s)" % JsJson.stringify(walk_globe))
	check(story_curved["look"] == "curved" and story_curved["curved"] and (story_curved["errors"] as Array).is_empty(),
		"?world=curved bends a story stage (%s)" % JsJson.stringify(story_curved))
	check(title_flat["look"] == "flat" and not title_flat["curved"],
		"without ?world= the saved FLAT is back (%s)" % JsJson.stringify(title_flat))


## story-smoke.mjs `difficultyNow`, as one text: the DIFFICULTY row's label ("" when none), the saved difficulty, the
## game's.
func _difficulty_now() -> String:
	var re: RegEx = RegEx.create_from_string("^(SQUIRE|KNIGHT|CRUSADER) \\(")
	var row: String = ""
	for label: String in row_labels(top_menu()):
		if re.search(label) != null:
			row = label
			break
	var saved: Variant = Storage.get_value("settings", null)
	var d: Variant = (saved as Dictionary).get("difficulty") if saved is Dictionary else null
	return "%s|%s|%s" % [row, d if d != null else "null", game.difficulty]


## The index of the DIFFICULTY row of the menu on top (-1 when none).
func _difficulty_row() -> int:
	var re: RegEx = RegEx.create_from_string("^(SQUIRE|KNIGHT|CRUSADER) \\(")
	var labels: PackedStringArray = row_labels(top_menu())
	for k: int in labels.size():
		if re.search(labels[k]) != null:
			return k
	return -1


## story-smoke.mjs `worldNow`, as one text: the WORLD row, the saved look, `__sv.world()`'s look and curved.
func _world_now() -> String:
	var saved: Variant = Storage.get_value("settings", null)
	var look: Variant = (saved as Dictionary).get("world") if saved is Dictionary else null
	var w: Dictionary = Runner.sv().call("world")
	return "%s|%s|%s|%s" % [row_label("WORLD:"), look if look != null else "null", w["look"], w["curved"]]


## story-smoke.mjs `toggleArtAndLeave`: ART from the title's OPTIONS (the bank loaded), then out with Escape: the title
## built again, in that art; the row, the saved choice, the bank and its zones, and whether the title was rebuilt.
func _toggle_art_and_leave(f: Flow, bank: String) -> Dictionary:
	top_action("options").call()
	wait_ms(500)
	for k: int in maxi(row_index(top_menu(), "ART:", true), 0):
		_key_wait("ArrowDown", 90)
	_key_wait("Enter", 90)
	var bank_is: Callable = func() -> bool: return str(Runner.sv().call("art")["bank"]) == bank
	var k2: int = 0
	while k2 < 900 and not bank_is.call():
		step(1)
		k2 += 1
	var saved: Variant = Storage.get_value("settings", null)
	var art: Dictionary = Runner.sv().call("art")
	var state: Dictionary = {"row": row_label("ART:"), "saved": (saved as Dictionary).get("newArt") if saved is Dictionary else null,
		"bank": art["bank"], "zones": float((art["loadedZones"] as Array).size())}
	var backdrop: GameScene = f.current
	_key_wait("Escape", 90)
	var rebuilt: Callable = func() -> bool: return f.current != backdrop
	until_kind("TitleScene", 600, rebuilt)
	wait_ms(900)
	state["top"] = top_kind()
	state["rebuilt"] = f.current != backdrop
	state["shown"] = _top_shown()
	return state


# --- phase 15: other pages of the run's storage ---------------------------------------------------------------------

## Other pages on the run's storage (story-smoke.mjs's `startWith`, its `?difficulty=crusader` page and `visit`: pages of
## a second browser context made from the main page's `storageState`, a game of their own each; greenzone-smoke.mjs's
## debug URLs, its page sent to each on its storage). Here a page is the game's own start run again, beside the run's
## game:
## - `_open_context()` (`browser.newContext({ storageState })`, a PageContext): the storage's files as the run's page
##   has them (the copy the context's pages start from and write to), and what a start changes that is not a page's
##   own (the run's Game, the options, flow and story Sv holds, the texture registry and the build caches, the art bank
##   in use, the query JsLocation gives, the random stream), to be put back;
## - `_open_page(c, query)` (`p = await c.newPage(); p.goto(query)`): the context's page before it closed, then a start
##   as main.gd makes one: the stream seeded as Runner.before_boot seeds it, JsLocation's query set to `query` (what
##   core/app/boot.gd and Game's constructor read: `?art=`, `?world=`, `?difficulty=`), an empty texture registry (a
##   new page has none), then the entry main.gd loads, by its path, booted under the main node with
##   Args.from_search(query) (no runner): main_game.gd's `boot` (the art bank, the Game with its settings from the
##   storage, the Flow and its StoryFlow from the storage, `?auto=`, `?as=`, the first scene by `?skip=game` / `?story=` /
##   the title, the DEBUG gate, and Sv attached to the page: `__sv` is the page's, its `scene()` reading the page's
##   `?story=`), or in the edition main_green_zone.gd's (the title whatever the query); the page's loop is stopped and
##   this runner's steps move it (as Runner._run stops the run's loop);
## - `_close_page(c)` (`p.close()`): the page's nodes freed, the run's Game and Sv's options, flow and story back;
## - `_close_context(c)` (`c.close()`): the page closed, the storage's files written back as the run's page had them,
##   the registry, the build caches, the art bank, the query and the stream back.
## The run's page stands still while another is open (the TS's runs beside it in real time; nothing of it is read
## meanwhile) and is the same page after (its scenes, settings, story and stream untouched). The errors are the run's:
## an error on another page fails the run and `menus`' "no page errors", which in the TS counts the main page's alone.
class PageContext extends RefCounted:
	## The storage's files: path inside Storage.dir -> bytes.
	var files: Dictionary = {}
	## The run's page: its Game, and Sv's options, flow and story.
	var game: Game
	var sv_args: Args
	var flow: WalkFlow
	var story: RefCounted
	## What a start changes for every page of the run: the registry and the build caches, the art bank, the query, the
	## random stream.
	var texture_map: Dictionary[String, Textures.Tex]
	var built_characters: Dictionary[String, bool]
	var built_palette: String
	var built_buildings: String
	var bank: String
	var search_override: String
	var random_a: int
	var random_draws: int
	var random_seeded: bool
	## The page open in this context: the nodes its start added under the main node (its Game, the DEBUG gate).
	var page_nodes: Array[Node] = []


## The TS's `waitForFunction(..., { timeout: 30000 })` on another page, as steps (60 a second).
const PAGE_WAIT_STEPS: int = 1800


## `browser.newContext({ storageState })`: see above. Called with the run's page on the title.
func _open_context() -> PageContext:
	var c: PageContext = PageContext.new()
	_files_of(Storage.dir, "", c.files)
	c.game = game
	var bridge: Node = Runner.sv()
	c.sv_args = bridge.get("args") as Args
	c.flow = flow()
	c.story = bridge.get("story") as RefCounted
	c.texture_map = Textures.textures.map.duplicate()
	c.built_characters = Build.built_characters.duplicate()
	c.built_palette = Build.built_palette
	c.built_buildings = Build.built_buildings
	c.bank = EnvironmentArt.wanted_art_bank()
	c.search_override = JsLocation.override
	c.random_a = SvRandom._a
	c.random_draws = SvRandom.draws
	c.random_seeded = SvRandom._seeded
	return c


## A page of the context `c` at `query` (`newPage`, `goto`): main_game.gd's start (see above).
func _open_page(c: PageContext, query: String) -> void:
	_close_page(c)
	var parent: Node = c.game.get_parent()
	var before: Array[Node] = parent.get_children()
	# Runner.before_boot's seed (the storage, the window and the touch screen are the run's already).
	_reseed()
	# The page's location.search ("?" for none: an empty override is the command line's).
	JsLocation.override = query if query != "" else "?"
	_fresh_registry()
	# main.gd's entry: the edition's (main_green_zone.gd) or the full game's (main_game.gd), loaded by its path.
	var entry: GDScript = load("res://src/main_green_zone.gd" if Edition.is_greenzone() else "res://src/main_game.gd") as GDScript
	entry.call("boot", parent, Args.from_search(query))
	for n: Node in parent.get_children():
		if not before.has(n):
			c.page_nodes.append(n)
	game = Runner.sv().call("game") as Game
	game.loop.stop()


## `p.close()`: the context's page gone, the run's Game and Sv's options, flow and story back.
func _close_page(c: PageContext) -> void:
	if c.page_nodes.is_empty():
		return
	for k: int in range(c.page_nodes.size() - 1, -1, -1):
		var n: Node = c.page_nodes[k]
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.free()
	c.page_nodes.clear()
	game = c.game
	Runner.attach_sv(c.game, c.sv_args, c.flow, c.story)
	JsLocation.override = c.search_override


## `context.close()`: its page closed, and the storage, the registry, the build caches, the art bank, the query and the
## stream as the run's page had them.
func _close_context(c: PageContext) -> void:
	_close_page(c)
	_put_files(Storage.dir, c.files)
	Textures.textures.map = c.texture_map
	Build.built_characters = c.built_characters
	Build.built_palette = c.built_palette
	Build.built_buildings = c.built_buildings
	EnvironmentArt.preload_environment_art(c.bank)
	JsLocation.override = c.search_override
	SvRandom._a = c.random_a
	SvRandom.draws = c.random_draws
	SvRandom._seeded = c.random_seeded


## The run's random stream seeded again, as Runner.before_boot seeds it before a boot (`--seed`, 1 by default).
func _reseed() -> void:
	var seed_args: PackedStringArray = PackedStringArray()
	if args.seed_value != "":
		seed_args.append("--seed=" + args.seed_value)
	SvRandom.seed_from_args(seed_args)


## The files under `dir` (their path inside it, after `inside` -> their bytes), added to `out`.
static func _files_of(dir: String, inside: String, out: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d: String in DirAccess.get_directories_at(dir):
		_files_of(dir.path_join(d), inside + d + "/", out)
	for f: String in DirAccess.get_files_at(dir):
		out[inside + f] = FileAccess.get_file_as_bytes(dir.path_join(f))


## `dir` holding the files `files` (from `_files_of`) and nothing else.
static func _put_files(dir: String, files: Dictionary) -> void:
	Runner._clear_dir(dir)
	for inside: String in files:
		var path: String = dir.path_join(inside)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(files[inside])
			file.close()


## The open page's `waitForFunction(ready, null, { timeout: 30000 })`: steps until `ready` holds, 30 s at most; the TS's
## timeout throws (the run fails), a failure here.
func _wait_page(query: String, ready: Callable) -> void:
	var k: int = 0
	while k < PAGE_WAIT_STEPS and not ready.call():
		step(1)
		k += 1
	if not ready.call():
		fail("the page at \"%s\" was not ready in 30 s (%s on top)" % [query, top_kind()])


## story-smoke.mjs's `() => window.__sv?.scene()?.world` on the open page (its `__sv`: Sv attached to it).
func _page_has_world() -> bool:
	var sc: Variant = Runner.sv().call("scene")
	return sc is SvScene and (sc as SvScene).get("world") != null


## Its `() => window.__sv?.top()?.constructor.name === 'TitleScene'`.
func _page_on_title() -> bool:
	return top_kind() == "TitleScene"


## The title's OPTIONS (`__sv.top().actions.options()`), when the title is on top.
func _title_options() -> void:
	var options: Callable = top_action("options")
	if options.is_valid():
		options.call()


## story-smoke.mjs `optionLabel(start)`: the label of the menu row on top that starts with `start` (null if none).
func _option_label(start: String) -> Variant:
	var label: String = row_label(start)
	return label if label != "" else null


## A saved setting: `JSON.parse(localStorage.getItem('supervillained:settings') ?? 'null')?.<key> ?? fallback`.
static func _saved_setting(key_name: String, fallback: Variant) -> Variant:
	var saved: Variant = Storage.get_value("settings", null)
	if saved is Dictionary and (saved as Dictionary).get(key_name) != null:
		return (saved as Dictionary)[key_name]
	return fallback


## story-smoke.mjs `startWith(query)`: a page of the context `c` at `query`, the title waited for (30 s at most), its
## OPTIONS opened, 500 ms: `{ bank, row }`, the art bank in use (`__sv.art().bank`) and the ART row; the page closed.
func _start_with(c: PageContext, query: String) -> Dictionary:
	_open_page(c, query)
	_wait_page(query, _page_on_title)
	_title_options()
	wait_ms(500)
	var seen: Dictionary = {"bank": Runner.sv().call("art")["bank"], "row": _option_label("ART:")}
	_close_page(c)
	return seen


## story-smoke.mjs `visit(query, ready)`: a page of the context `c` at `query`, `ready` waited for (30 s at most), then
## 1200 ms: `__sv.world()` (`look`, `curved`), the saved look (`saved`, absent when none is saved) and the errors logged
## meanwhile (the page's `pageerror`s); the page closed.
func _visit(c: PageContext, query: String, ready: Callable) -> Dictionary:
	var errors_before: int = _counter.errors.size()
	_open_page(c, query)
	_wait_page(query, ready)
	wait_ms(1200)
	var w: Dictionary = Runner.sv().call("world")
	var seen: Dictionary = {"look": w["look"], "curved": w["curved"]}
	var saved: Variant = Storage.get_value("settings", null)
	if saved is Dictionary and (saved as Dictionary).has("world"):
		seen["saved"] = (saved as Dictionary)["world"]
	seen["errors"] = Array(_counter.errors.slice(errors_before))
	_close_page(c)
	return seen
