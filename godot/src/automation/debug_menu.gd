## New, no TS twin (docs/godot-port/README.md, D13): the DEBUG menu, a development aid of the debug exports (the test
## APKs), not game UI. The TS game's debug URLs cannot be typed on a phone; this menu reaches the same things. Until the
## title exists (phase 06) every build opens on it (main.gd), the web export included; later phases add rows (SPRITES,
## SOUNDS, ART in 03, STAGES in 04, GREEN ZONE in 05, PLAY SCENE and STORY UI in 07) and, once the title has it, it
## opens from the title (a finger held on the logo for two seconds, or F2) in debug exports only.
##
## Phase 02: OPTIONS, CONTROLS, CONFIRM (a test question) and QUIT. It stands for the full game's title where the
## screens of this phase open from: OPTIONS is the full game's (src/core/flow/walkFlow.ts `openOptions` with
## src/core/flow/flow.ts `moreOptions`, the rows of src/ui/screens/story/storyOptions.ts), opened over it as WalkFlow's
## `overTitle` opens it over the title (this menu hidden while it is open, shown again by `closeOverTitle`); QUIT is
## WalkFlow's `quit`; Android Back is QUIT, as on the title (TitleScene.back), and Escape does nothing here, as there
## (the title reads no `back` action). Rows that act on later systems change the setting only: ART (the bank is loaded
## from phase 03), WORLD (the stages from 04); LEVELS (REPLAY) and the WONDERS BOOK do nothing until their screens
## exist (07 and 09). WalkFlow's and Flow's own ports (06, 09) replace these stand-ins.
##
## `actions` (a Dictionary of Callables: "options", "controls", "confirm", "quit") is what scripts call, as the TS lock
## captures call the title's (`window.__sv.top().actions.options()`): `Runner.sv().top().actions["options"].call()`.
class_name DebugMenuScene
extends Overlay

## The DIFFICULTY row's label (src/ui/screens/story/storyOptions.ts, DIFFICULTY_LABELS: the level's name and what it
## means; "DIFFICULTY: CRUSADER" is wider than an OPTIONS button). ui/screens/story/story_options.gd takes it in 09.
const DIFFICULTY_LABELS: Dictionary[String, String] = {
	"squire": "SQUIRE (EASY)",
	"knight": "KNIGHT (MEDIUM)",
	"crusader": "CRUSADER (HARD)",
}

## The test question of CONFIRM (a ConfirmScene: NO selected first; YES and NO both close it).
const CONFIRM_TITLE: String = "CONFIRM?"
const CONFIRM_TEXT: String = "A TEST QUESTION. YES AND NO BOTH CLOSE IT."

## The menus' guard (OPTIONS, CONTROLS, the confirm): no pick in the first moments, so the press that opened the menu
## (or closed the one above) does not pick here too.
const GUARD: float = 0.25

var heading: PixelText = Overlay.big("DEBUG", Retro.C.yellow, 2)
var menu: Menu
## What the rows do, by name (scripts call them): "options", "controls", "confirm", "quit".
var actions: Dictionary[String, Callable] = {}


func _init(p_game: Game) -> void:
	# Opaque: nothing is under it (the title's frozen park comes in 06).
	super(p_game, 1)
	kind = "DebugMenuScene"
	actions = {
		"options": open_options,
		"controls": open_controls,
		"confirm": open_confirm,
		"quit": quit,
	}
	var items: Array[Menu.MenuItem] = [
		Menu.item("OPTIONS", actions["options"], Retro.C.cyan),
		Menu.item("CONTROLS", actions["controls"], Retro.C.green),
		Menu.item("CONFIRM", actions["confirm"], Retro.C.yellow),
		Menu.item("QUIT", actions["quit"], Retro.C.pink),
	]
	menu = Menu.new(items, 160, 18, 6)
	root.add_child(heading)
	root.add_child(menu.root)


## As OPTIONS lays out (OptionsLayout.options_place): the heading at 22 % of the height, the rows a third of the way
## down, raised on a short screen; sideways, the rows go in columns if they must (Menu.layout with its room).
func layout() -> void:
	var p: OptionsLayout.OptionsPlace = OptionsLayout.options_place(w, h,
		func(room: float) -> float: return menu.width_within(room),
		func(room: float) -> float: return menu.height_within(room))
	heading.visible = p.heading_y != null
	if p.heading_y != null:
		heading.position = Vector2(JsMath.round(w / 2), float(p.heading_y))
	menu.layout(w / 2, p.top, p.room)


## Android Back: QUIT (TitleScene.back).
func back() -> void:
	quit()


func update(dt: float) -> void:
	super.update(dt)
	# Covered by another screen: that one has the input (TitleScene.update).
	if game.scenes.top != self:
		return
	if time > GUARD:
		menu.update(dt, game.input)


## Opens a menu over this one, hiding its own rows underneath (WalkFlow.overTitle).
func over_title(scene: SvScene) -> void:
	var top: SvScene = game.scenes.top
	if top is DebugMenuScene:
		top.root.visible = false
	game.scenes.push(scene)


## Closes the menu opened over this one (WalkFlow.closeOverTitle).
func close_over_title() -> void:
	game.scenes.pop()
	var top: SvScene = game.scenes.top
	if top is DebugMenuScene:
		top.root.visible = true


## OPTIONS, the full game's (WalkFlow.openOptions with Flow.moreOptions). The TS's ART row reads and switches the art
## bank in use (`wantedArtBank()`, the saved choice or `?art=`) and BACK builds the title again when it changed; there is
## no bank before phase 03, so ART reads and switches the saved choice (Settings.new_art) and BACK only closes.
func open_options() -> void:
	var s: Settings = game.settings
	var options: OptionsScene = OptionsScene.new(game, {
		"toggle_sound": _toggle_sound,
		"muted": func() -> bool: return s.muted,
		"cycle_music": _cycle_music,
		"music": func() -> float: return s.music,
		"cycle_sounds": _cycle_sounds,
		"sounds": func() -> float: return s.sounds,
		# Flow.moreOptions: storyOptions' DIFFICULTY and TEXT under the sound rows, LEVELS (REPLAY) and the WONDERS BOOK
		# under CONTROLS.
		"settings": _story_settings(),
		"screens": _story_screens(),
		"controls": _open_controls,
		"new_art": func() -> bool: return game.settings.new_art,
		"toggle_art": _toggle_art,
		"world_look": func() -> String: return game.world_look,
		"cycle_world": _cycle_world,
		"landscape": func() -> bool: return s.landscape,
		"toggle_landscape": func() -> void:
			game.update_settings(func(st: Settings) -> void: st.landscape = not st.landscape)
			game.audio.play("click"),
		"back": close_over_title,
	})
	over_title(options)


## CONTROLS, the story's (Flow.controlsScope), over this menu; BACK comes back to it.
func open_controls() -> void:
	_open_controls()


## CONFIRM: a test question (ConfirmScene, NO selected first) over this menu, as Flow.newGame asks over the title;
## YES and NO both close it.
func open_confirm() -> void:
	over_title(ConfirmScene.new(game, CONFIRM_TITLE, CONFIRM_TEXT, {
		"yes": close_over_title,
		"no": close_over_title,
	}))


## QUIT: closes the app on Android; a browser tab or an iOS app cannot close itself, so it says goodbye
## (WalkFlow.quit).
func quit() -> void:
	game.audio.play("click")
	if Native.quit_app():
		return
	over_title(GoodbyeScene.new(game, close_over_title))


## storyOptions' rows under SOUND, MUSIC and SOUNDS: DIFFICULTY (SQUIRE, KNIGHT, CRUSADER) and TEXT speed
## (Flow.moreOptions: `cycleDifficulty`, `difficulty`, `cycleTextSpeed`, `textSpeed`).
func _story_settings() -> Array[Menu.MenuItem]:
	var rows: Array[Menu.MenuItem] = [
		Menu.item(func() -> String: return DIFFICULTY_LABELS[game.difficulty],
			func() -> void: game.set_difficulty(Settings.next_difficulty(game.difficulty)), Retro.C.orange),
		Menu.item(func() -> String: return "TEXT: %s" % game.settings.text_speed.to_upper(),
			func() -> void: game.update_settings(func(st: Settings) -> void: st.text_speed = Settings.next_text_speed(st.text_speed)),
			Retro.C.cyan),
	]
	return rows


## storyOptions' rows under CONTROLS: LEVELS (REPLAY) (the story's menu, phase 07) and the WONDERS BOOK (phase 09); they
## do nothing until those screens exist.
func _story_screens() -> Array[Menu.MenuItem]:
	var rows: Array[Menu.MenuItem] = [
		Menu.item("LEVELS (REPLAY)", func() -> void: pass, Retro.C.yellow),
		Menu.item("WONDERS BOOK", func() -> void: pass, Retro.C.pink),
	]
	return rows


## CONTROLS (from OPTIONS or this menu); BACK comes back to the screen it opened over (WalkFlow.openControls).
func _open_controls() -> void:
	game.scenes.push(ControlsScene.new(game, func() -> void: game.scenes.pop(), "story"))


## SOUND: ON / OFF (WalkFlow.toggleSound).
func _toggle_sound() -> void:
	game.update_settings(func(st: Settings) -> void: st.muted = not st.muted)


## MUSIC: the next level. No click: the music itself is heard at the new level (WalkFlow.cycleMusic).
func _cycle_music() -> void:
	game.update_settings(func(st: Settings) -> void: st.music = Settings.next_level(st.music))


## SOUNDS: the next level, with a click at the new level to hear it (WalkFlow.cycleSounds).
func _cycle_sounds() -> void:
	game.update_settings(func(st: Settings) -> void: st.sounds = Settings.next_level(st.sounds))
	game.audio.play("click", {"delay": Config.AUDIO.LEVEL_CLICK_DELAY})


## OPTIONS > ART (WalkFlow.toggleArt): the other bank, saved; the bank itself is loaded from phase 03.
func _toggle_art() -> void:
	var next: String = "current" if game.settings.new_art else "new"
	game.update_settings(func(st: Settings) -> void: st.new_art = next == "new")
	game.audio.play("click")


## OPTIONS > WORLD (WalkFlow.cycleWorld): the next look (FLAT, CURVED, GLOBE), saved.
func _cycle_world() -> void:
	game.set_world_look(Settings.next_world_look(game.world_look))
	game.audio.play("click")
