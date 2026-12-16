## New, no TS twin: the smoke runner (`--runner=smoke [--group=<name>]`, headless: scripts/godot/smoke.sh), the Godot
## side of scripts/story-smoke.mjs: each group plays part of the game through the input (Input.trigger and steps) and
## checks what the scenes and the saved data show; a group fails on a failed check, on an error logged (Runner) and on
## a missing texture. `--group` runs one group; without it every group runs, one after the other in one game. This phase
## has `menus-basic` and `debug-menu`; later phases
## add the TS smoke's groups (walk 05, menus and progress 09, trick, toll, band, kit 10, keys 11-12, the rest 15) and
## the story's sub-levels.
class_name Smoke
extends Runner

## The groups: name -> the method that plays it.
const GROUPS: Dictionary[String, String] = {
	"menus-basic": "group_menus_basic",
	"debug-menu": "group_debug_menu",
}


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
		var played: bool = await Callable(self, GROUPS[g]).call()
		var missing: PackedStringArray = missing_textures()
		check(missing.is_empty(), "no texture missing (%s)" % (", ".join(missing) if not missing.is_empty() else "none"))
		var group_ok: bool = played and failures.size() == before
		print("smoke %s: %s" % [g, "ok" if group_ok else "FAILED"])
		ok = ok and group_ok
	return ok


## The textures asked for and not found (the TS smoke fails on a "missing texture" console line). There is no texture
## registry before phase 03 (core/assets/index.ts, `Textures`): nothing can be missing yet, and phase 03 reads the
## registry's misses here.
func missing_textures() -> PackedStringArray:
	return PackedStringArray()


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
