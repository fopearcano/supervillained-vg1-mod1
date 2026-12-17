## New, no TS twin (docs/godot-port/README.md, D13): the DEBUG menu, a development aid of the debug exports (the test
## APKs), not game UI. The TS game's debug URLs cannot be typed on a phone; this menu reaches the same things. Until the
## title exists (phase 06) every build opens on it (main.gd), the web export included; later phases add rows (STAGES in
## 04, GREEN ZONE in 05, PLAY SCENE and STORY UI in 07) and, once the title has it, it opens from the title (a finger
## held on the logo for two seconds, or F2) in debug exports only.
##
## Phase 02: OPTIONS, CONTROLS, CONFIRM (a test question) and QUIT. It stands for the full game's title where the
## screens of this phase open from: OPTIONS is the full game's (src/core/flow/walkFlow.ts `openOptions` with
## src/core/flow/flow.ts `moreOptions`, the rows of src/ui/screens/story/storyOptions.ts), opened over it as WalkFlow's
## `overTitle` opens it over the title (this menu hidden while it is open, shown again by `closeOverTitle`); QUIT is
## WalkFlow's `quit`; Android Back was QUIT, as on the title (TitleScene.back), and Escape did nothing, as there
## (the title reads no `back` action). WORLD changes the setting (the walks of STAGES, phase 04, are drawn in it);
## LEVELS (REPLAY) and the WONDERS BOOK do nothing until their screens exist (07 and 09). WalkFlow's and Flow's own
## ports (06, 09) replace these stand-ins.
##
## Phase 03: SPRITES, SOUNDS and ART.
## - SPRITES: every character (Manifest.CHARACTERS, in its order) in a list a page at a time (DebugListScene); a pick
##   opens the sprite viewer (ui/screens/sprite_viewer_scene.gd) as `?debug=sprites&char=<key>` opens it (main.ts:
##   the character's art first, `ensureCharacters`; `sprite_viewer`, which main.gd's `--debug=sprites --char=<key>` and
##   the screenshots use too). Back (Android's, or Escape) closes the viewer, then the list.
## - SOUNDS: every sound effect, then every music track, by name (AudioEngine.sound_names, track_names), with the
##   story's own added first as StoryFlow adds them (its music, the One-Dog Band's and the beat games' sounds); a pick
##   plays the effect, or starts the track (stops it when it is the one playing). A development list.
## - ART: the art bank in use (ART: NEW (TEST) / ART: CURRENT, as OPTIONS labels it: the bank last asked for,
##   EnvironmentArt.wanted_art_bank) switched as WalkFlow.toggleArt switches it: the setting saved, the other bank
##   loaded (EnvironmentArt.preload_environment_art; synchronous here) and a click. OPTIONS' ART row does the same now,
##   and OPTIONS' BACK, when the bank changed while it was open, builds this menu again under a glitch, as WalkFlow's
##   BACK builds the title again (its backdrop is drawn in the bank of its time; nothing here is yet).
##
## Phase 04: STAGES (between SOUNDS and ART): the Green Zone and every story stage (StoryMaps.MAP_KEYS, in its order) in
## a list (DebugListScene); a pick opens the stage's walk (automation/stage_walk_scene.gd: Zampanò on the stage, no
## rules, no foes; built in the bank in use and the WORLD look of OPTIONS), whose Back (Android's, or Escape) comes back
## to the list; the list's BACK to this menu. `--runner=walk --stage=<key>` opens the same walk
## (DebugMenuScene.stage_walk).
##
## Phase 05: GREEN ZONE (the first row): the Green Zone walk alone, as `?skip=game` plays it (WalkFlow.play), LEVEL_1.
##
## Phase 06: the title exists; the DEBUG menu opens over it (Flow.open_debug: a finger held on the logo for two
## seconds, or F2, automation/debug_gate.gd; and the story's rows, NEW GAME, CONTINUE, COUCH and GLOSSARY, until the
## story comes in phase 09), in debug builds only. It holds the flow it was opened from: Android Back and Escape close it
## (back to the title, WalkFlow.closeOverTitle; QUIT stays a row), GREEN ZONE plays the walk through the flow (its pause,
## Level End and Game Over are the flow's: their TITLE goes to the title), and OPTIONS' BACK after an ART change builds
## the title again (WalkFlow's). Made without a flow (a test's game), Back is QUIT and GREEN ZONE does nothing, as before
## the title.
##
## Phase 07: PLAY SCENE and STORY UI (after STAGES).
## - PLAY SCENE: the scripted sub-levels of the ported chapters (StoryFlow.story_ids, the TS's `__sv.storyIds()`; from
##   08 the Green Zone walk too: below) in a list (DebugListScene, "<id> <title>"); a pick plays it under a glitch as
##   `?story=X.Y` plays it (the flow's story's `debug_play`, StoryFlow since phase 09, a stand-in before: the stack
##   replaced by the scene, under the autopilot when the run has `--auto=1`); at its end and at its MENU (Escape,
##   Android Back), back to this menu over the title. No chapter is ported in 07 (ch1 comes in 08): the list has one row
##   saying so (NONE_PORTED), which does nothing, and BACK. Made without a flow (a test's game), a pick does nothing, as
##   GREEN ZONE.
## - STORY UI: the story's UI in turn (automation/story_ui_scene.gd, a short scripted sub-level run by the real story
##   engine: lines, a period word, the Professor, a choice, cards, notices, the showcase, the bucket's visor, the fog),
##   over this menu, its rows hidden under it; when its script ends, and on MENU (the HUD's button, Escape, Android
##   Back: the scene's on_menu), back to this menu under a glitch.
##
## Phase 08: level 1 is ported (content/campaign/chapters/ch1.gd), so PLAY SCENE lists 1.0 to 1.5 (`scene_ids`: every
## sub-level of the ported chapters, the Green Zone walk with them, where StoryFlow.story_ids, the TS's `storyIds`,
## leaves the walk out). A pick plays it through the story's `debug_play`, as `?story=X.Y` does: 1.0 (`greenZone: 1`)
## starts the Green Zone walk as the story plays it (StoryFlow.startSub: Flow.playGreenZone, the briefing then the walk,
## WalkFlow.play_with_briefing; since phase 09 its end goes on into 1.1 as the story's), 1.1 to 1.5 their script.
## NONE_PORTED stays for a build with no chapter (a test's). Phase 09: a scene played from here is the story's (the
## flow's StoryFlow): its end, MENU and the story's pause are StoryFlow's (the cards, the pause, QUIT TO TITLE), no
## longer a way back to this menu. Phase 10: levels 2 and 3 are ported (ch2.gd, ch3.gd), so PLAY SCENE lists 1.0 to 3.4.
##
## Phase 10: BAND (after STORY UI): the Wonders Book opened over this menu on the One-Dog Band's page, with every
## instrument found and the radiator struck (the finale: PLAY, the funk loop, the parts tapped in and out on the beat),
## on a campaign of its own never saved, so the loop can be heard on a phone before the levels that find the instruments
## are ported; the Book's CLOSE, Escape and Android Back come back to this menu.
##
## Phase 11: GAMES (after BAND): the mini-games of the levels in a list (DebugListScene): PARADE (4.1), SKIFF (4.2),
## ROWING (4.3), LADDERS (5.2), TUG ROW (7.1), BRIDGE (7.7, phase 12), TUG (7.7). A pick plays that game alone (automation/debug_games.gd: a
## `mini()` step in a StoryScene on its scene's stage, with the options and rewards its chapter gives it, on a campaign
## of its own never saved; its level's music, as PLAY SCENE starts it), over the list, the list hidden under it; its
## end, its MENU (the HUD's button, Escape) and Android Back (the scene's on_menu) come back to the list under a glitch,
## the music that played before put back; the list's BACK to this menu. So the boards can be tried on a phone before the
## levels that hold them (5.2 in phase 12, 7.1 and 7.7 in phase 13) are ported.
##
## `actions` (a Dictionary of Callables: "green_zone", "options", "controls", "confirm", "sprites", "sounds", "stages",
## "play_scene", "story_ui", "band", "games", "art", "quit") is what scripts call, as the TS lock captures call the
## title's (`window.__sv.top().actions.options()`): `Runner.sv().top().actions["options"].call()`.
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

## PLAY SCENE's one row while no chapter is ported (a development text, not game text).
const NONE_PORTED: String = "NONE PORTED YET"
## The longest PLAY SCENE row ("<id> <title>" cut there: 18 characters of 8 px inside the list's 160 px buttons).
const SCENE_LABEL_MAX: int = 18

var heading: PixelText = Overlay.big("DEBUG", Retro.C.yellow, 2)
var menu: Menu
## What the rows do, by name (scripts call them): "green_zone", "options", "controls", "confirm", "sprites", "sounds",
## "stages", "play_scene", "story_ui", "band", "games", "art", "quit".
var actions: Dictionary[String, Callable] = {}
## The flow it was opened from (phase 06: Flow.open_debug), or null.
var flow: WalkFlow = null
## The music before a GAMES pick started its level's (the track, and whether it was wanted), put back when it closes.
var _track_before: String = ""
var _music_before: bool = false


func _init(p_game: Game, p_flow: WalkFlow = null) -> void:
	# Opaque: the title under it does not show through.
	super(p_game, 1)
	kind = "DebugMenuScene"
	flow = p_flow
	actions = {
		"green_zone": play_green_zone,
		"options": open_options,
		"controls": open_controls,
		"confirm": open_confirm,
		"sprites": open_sprites,
		"sounds": open_sounds,
		"stages": open_stages,
		"play_scene": open_play_scene,
		"story_ui": open_story_ui,
		"band": open_band,
		"games": open_games,
		"art": toggle_art,
		"quit": quit,
	}
	var items: Array[Menu.MenuItem] = [
		Menu.item("GREEN ZONE", actions["green_zone"], Retro.C.green),
		Menu.item("OPTIONS", actions["options"], Retro.C.cyan),
		Menu.item("CONTROLS", actions["controls"], Retro.C.green),
		Menu.item("CONFIRM", actions["confirm"], Retro.C.yellow),
		Menu.item("SPRITES", actions["sprites"], Retro.C.orange),
		Menu.item("SOUNDS", actions["sounds"], Retro.C.orange),
		Menu.item("STAGES", actions["stages"], Retro.C.green),
		Menu.item("PLAY SCENE", actions["play_scene"], Retro.C.green),
		Menu.item("STORY UI", actions["story_ui"], Retro.C.yellow),
		Menu.item("BAND", actions["band"], Retro.C.orange),
		Menu.item("GAMES", actions["games"], Retro.C.green),
		Menu.item(func() -> String: return DebugMenuScene.art_label(), actions["art"], Retro.C.cyan),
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


## Android Back: back to the title (WalkFlow.closeOverTitle) when opened over it; QUIT otherwise (TitleScene.back).
func back() -> void:
	if flow != null:
		flow.close_over_title()
		return
	quit()


func update(dt: float) -> void:
	super.update(dt)
	# Covered by another screen: that one has the input (TitleScene.update).
	if game.scenes.top != self:
		return
	# Opened over the title: Escape does what Android Back does (back to the title), as on the other menus.
	if flow != null and game.input.consume("back"):
		back()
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


## GREEN ZONE: the walk alone (WalkFlow.play, as `?skip=game` plays it), LEVEL_1, the stack replaced by it at a
## glitch's midpoint (WalkFlow's `glitch`, as the edition title's PLAY starts the walk: src/core/flow/greenZoneFlow.ts);
## its pause, Level End and Game Over are the flow's. Nothing while a transition runs, or without a flow.
func play_green_zone() -> void:
	if game.transition.busy or flow == null:
		return
	var f: WalkFlow = flow
	f.glitch(func() -> void: f.play(float(Levels.LEVEL_1["number"])))


## OPTIONS, the full game's (WalkFlow.openOptions with Flow.moreOptions). ART reads and switches the art bank in use
## (the bank last asked for: the saved choice or `--art=`); BACK, when the bank changed while OPTIONS was open, has the
## bank loaded and builds this menu again under a glitch (WalkFlow's BACK builds the title again, whose backdrop is
## drawn in the bank of its time), unless another screen is on top by then.
func open_options() -> void:
	var s: Settings = game.settings
	# The bank when OPTIONS opened; BACK pressed once the bank changed (rule 7: lambdas share state through a Dictionary);
	# the scene itself held weakly (its actions hold this Dictionary: a strong hold would be a cycle never freed).
	var art_at_open: String = EnvironmentArt.wanted_art_bank()
	var st: Dictionary = {"leaving": false, "options": null}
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
		"new_art": func() -> bool: return EnvironmentArt.wanted_art_bank() == "new",
		# WalkFlow.toggleArt (this menu's ART row redrawn under OPTIONS too).
		"toggle_art": func() -> void:
			if not st["leaving"]:
				toggle_art(),
		"world_look": func() -> String: return game.world_look,
		"cycle_world": _cycle_world,
		"landscape": func() -> bool: return s.landscape,
		"toggle_landscape": func() -> void:
			game.update_settings(func(p: Settings) -> void: p.landscape = not p.landscape)
			game.audio.play("click"),
		"back": func() -> void:
			if EnvironmentArt.wanted_art_bank() == art_at_open:
				close_over_title()
				return
			if st["leaving"]:
				return
			st["leaving"] = true
			# The TS awaits the bank's decoding; here it loads at once.
			EnvironmentArt.preload_environment_art(EnvironmentArt.wanted_art_bank())
			if game.scenes.top == (st["options"] as WeakRef).get_ref():
				_glitch(to_title),
	})
	st["options"] = weakref(options)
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


## SPRITES: every character in a list (DebugListScene); a pick opens the sprite viewer, whose Back comes back to the
## list; the list's BACK to this menu.
func open_sprites() -> void:
	var keys: PackedStringArray = PackedStringArray(Manifest.CHARACTERS.keys())
	over_title(DebugListScene.new(game, "SPRITES", Retro.C.yellow, keys,
		func(i: int) -> String: return keys[i].to_upper(),
		func(i: int) -> void: open_sprite_viewer(keys[i]),
		close_over_title))


## The sprite viewer for `key` over the list (or this menu); its Back closes it.
func open_sprite_viewer(key: String) -> void:
	var viewer: SpriteViewerScene = DebugMenuScene.sprite_viewer(game, key)
	if viewer == null:
		return
	# (Not `remove(viewer)`: the viewer holding a Callable that holds it would be a cycle never freed.)
	viewer.on_back = func() -> void:
		if game.scenes.top is SpriteViewerScene:
			game.scenes.pop()
	game.scenes.push(viewer)


## The sprite viewer for `key` as `?debug=sprites&char=<key>` opens it (main.ts): the character's art made sure of
## first (Build.ensure_characters), then the viewer, not yet on the stack. A key the manifest lacks is an error (the TS
## fails on it: CHARACTERS[key] is undefined) and gives null.
static func sprite_viewer(p_game: Game, key: String) -> SpriteViewerScene:
	if not Manifest.CHARACTERS.has(key):
		push_error("[sprites] no character '%s'" % key)
		return null
	var keys: Array[String] = [key]
	Build.ensure_characters(keys)
	return SpriteViewerScene.new(p_game, key)


## STAGES: the Green Zone and every story stage in a list (DebugListScene; StageWalkScene.stage_keys: "greenzone",
## then StoryMaps.MAP_KEYS); a pick opens the stage's walk, whose Back comes back to the list; the list's BACK to this
## menu.
func open_stages() -> void:
	var keys: PackedStringArray = StageWalkScene.stage_keys()
	over_title(DebugListScene.new(game, "STAGES", Retro.C.yellow, keys,
		func(i: int) -> String: return DebugMenuScene.stage_label(keys[i]),
		func(i: int) -> void: open_stage(keys[i]),
		close_over_title))


## A STAGES row: GREEN ZONE, or the stage's key.
static func stage_label(key: String) -> String:
	return "GREEN ZONE" if key == StageWalkScene.GREEN_ZONE else key.to_upper()


## The walk of the stage `key` over the list (or this menu), the screen under it hidden (where a stage draws no ground,
## the shattered dream's holes, the game's background shows, as on a story stage); its Back closes it and shows that
## screen again.
func open_stage(key: String) -> void:
	var walk: StageWalkScene = DebugMenuScene.stage_walk(game, key)
	if walk == null:
		return
	var under: SvScene = game.scenes.top
	# (Not `remove(walk)`: the walk holding a Callable that holds it would be a cycle never freed.)
	walk.on_back = func() -> void:
		if game.scenes.top is StageWalkScene:
			game.scenes.pop()
		if under != null and game.scenes.top == under:
			under.root.visible = true
	if under != null:
		under.root.visible = false
	game.scenes.push(walk)


## The walk of the stage `key` (StageWalkScene: "greenzone" or a key of StoryMaps.STORY_MAPS), not yet on the stack, as
## `--runner=walk --stage=<key>` opens it. A key no stage has is an error and gives null.
static func stage_walk(p_game: Game, key: String) -> StageWalkScene:
	if not StageWalkScene.has_stage(key):
		push_error("[stages] no stage '%s'" % key)
		return null
	return StageWalkScene.new(p_game, key)


## PLAY SCENE: the ported sub-levels in a list (see the header); a pick plays it (`play_scene`), the list's BACK comes
## back to this menu.
func open_play_scene() -> void:
	var ids: PackedStringArray = PackedStringArray(DebugMenuScene.scene_ids())
	if ids.is_empty():
		over_title(DebugListScene.new(game, "PLAY SCENE", Retro.C.yellow, PackedStringArray([NONE_PORTED]),
			func(_i: int) -> String: return NONE_PORTED,
			func(_i: int) -> void: game.audio.play("click"),
			close_over_title))
		return
	over_title(DebugListScene.new(game, "PLAY SCENE", Retro.C.yellow, ids,
		func(i: int) -> String: return DebugMenuScene.scene_label(ids[i]),
		func(i: int) -> void: play_scene(ids[i]),
		close_over_title))


## PLAY SCENE's entries: the id of every sub-level of the ported chapters (Chapters.CHAPTERS), in story order, the Green
## Zone walk (1.0) included (StoryFlow.story_ids leaves it out, as the TS's `storyIds` does: the smoke and the trace
## play scripts; a pick of the walk starts it, `debug_play`).
static func scene_ids() -> Array[String]:
	var out: Array[String] = []
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for s: CampaignTypes.SubLevelDef in c.sub_levels:
			out.append(s.id)
	return out


## A PLAY SCENE row: the sub-level's id and title, cut to SCENE_LABEL_MAX characters.
static func scene_label(id: String) -> String:
	var found: Variant = Chapters.find_sub_level(id)
	var title: String = ""
	if found != null:
		var ch: CampaignTypes.ChapterDef = (found as Dictionary)["chapter"]
		title = ch.sub_levels[int((found as Dictionary)["index"])].title
	return ("%s %s" % [id, title]).strip_edges().left(SCENE_LABEL_MAX)


## A PLAY SCENE pick: the sub-level `id` played as `?story=X.Y` plays it (the story's `debug_play`), at a glitch's
## midpoint (WalkFlow's `glitch`). Nothing while a transition runs, or without a flow.
func play_scene(id: String) -> void:
	if game.transition.busy or flow == null:
		return
	var story: StoryFlow = _story()
	if story == null:
		return
	_glitch(func() -> void: story.debug_play(id))


## The story PLAY SCENE plays through: the flow's (`flow.story`, StoryFlow), or null when the flow is not the full
## game's.
func _story() -> StoryFlow:
	return (flow as Flow).story if flow is Flow else null


## STORY UI: the story's UI in turn (StoryUiScene, on a fresh campaign) over this menu, its rows hidden under it (where
## the stage draws no ground, the game's background shows, as on a story stage); its hooks (bound methods: a
## bound-method Callable holds no reference) bring this menu back. Nothing while a transition runs.
func open_story_ui() -> void:
	if game.transition.busy:
		return
	over_title(StoryUiScene.story_ui_scene(game, StoryUiScene.Hooks.new(close_story_ui, close_story_ui)))


## STORY UI's end and its MENU (the scene's on_finished and on_menu): back to this menu under a glitch (WalkFlow's
## `glitch`, as StoryFlow leaves a scene), the scene popped at its midpoint and the rows shown again. Nothing while a
## transition runs (MENU pressed twice).
func close_story_ui() -> void:
	if game.transition.busy:
		return
	_glitch(func() -> void:
		if game.scenes.top is StoryScene:
			close_over_title())


## BAND (see the header): a fresh campaign (never saved) whose band has every instrument found and the radiator struck,
## the Book pushed over this menu (its rows hidden) and turned to its last page, the band's; its close (CLOSE, Escape,
## Android Back: BookScene's on_close) brings this menu back. Nothing while a transition runs.
func open_band() -> void:
	if game.transition.busy:
		return
	var state: Dictionary = CampaignRules.new_campaign()
	var found: Array = []
	for id: String in CampaignBand.BAND_IDS:
		found.append(id)
	state["band"] = {"found": found, "radiator": true}
	var book: BookScene = BookScene.new(game, state, close_over_title)
	over_title(book)
	book._turn(book.spreads - 1)


## GAMES (see the header): the mini-games in a list (DebugListScene, DebugGames.KEYS in order, each row its label); a
## pick plays it (`play_game`), the list's BACK comes back to this menu.
func open_games() -> void:
	var keys: PackedStringArray = PackedStringArray(DebugGames.KEYS)
	over_title(DebugListScene.new(game, "GAMES", Retro.C.yellow, keys,
		func(i: int) -> String: return DebugGames.label(keys[i]),
		func(i: int) -> void: play_game(keys[i]),
		close_over_title))


## A GAMES pick: the game `key` alone (DebugGames.debug_game_scene: its scene's stage, then its `mini()`, on a fresh
## campaign never saved) pushed over the screen on top (the list, or this menu), that screen hidden under it. The story's
## sounds and music added as StoryFlow adds them (the beat games' notes, the level's track), and the level's track
## started as PLAY SCENE starts it (StoryFlow.debug_play), the music before it kept to put back. Its hooks (bound
## methods: a bound-method Callable holds no reference) bring that screen back. Nothing while a transition runs, or for a
## key no game has.
func play_game(key: String) -> void:
	if game.transition.busy or not DebugGames.DEBUG_GAMES.has(key):
		return
	game.audio.add_music(StoryMusic.STORY_MUSIC_FILES)
	game.audio.add_sounds(BandSounds.BAND_SOUNDS)
	game.audio.add_sounds(BeatSounds.BEAT_SOUNDS)
	_track_before = game.audio.current_track()
	_music_before = game.audio.wants_music()
	var scene: StoryScene = DebugGames.debug_game_scene(game, key, DebugGames.Hooks.new(close_game, close_game))
	var under: SvScene = game.scenes.top
	if under != null:
		under.root.visible = false
	game.audio.set_track(scene.chapter.music)
	game.audio.start_music()
	game.scenes.push(scene)


## A game's end and its MENU (the scene's on_finished and on_menu): back to the screen it was picked from under a glitch
## (WalkFlow's `glitch`, as StoryFlow leaves a scene), the scene popped at its midpoint, that screen shown again and the
## music before it put back. Nothing while a transition runs (MENU pressed twice).
func close_game() -> void:
	if game.transition.busy:
		return
	_glitch(func() -> void:
		if game.scenes.top is StoryScene:
			game.scenes.pop()
			var top: SvScene = game.scenes.top
			if top != null:
				top.root.visible = true
			_music_back())


## The music that played before a GAMES pick (its track; started or stopped as it was).
func _music_back() -> void:
	if _track_before != "":
		game.audio.set_track(_track_before)
	if _music_before:
		game.audio.start_music()
	else:
		game.audio.stop_music()


## The entry names of SOUNDS' tracks: "music:<track>" (a track may share an effect's name).
const TRACK_PREFIX: String = "music:"


## SOUNDS: every sound effect and every music track by name (the story's added first, as StoryFlow adds them: its
## music, then the One-Dog Band's sounds, then the beat games'); a pick plays the effect, or starts the track, or stops
## it when it is the one playing (its row says ON).
func open_sounds() -> void:
	game.audio.add_music(StoryMusic.STORY_MUSIC_FILES)
	game.audio.add_sounds(BandSounds.BAND_SOUNDS)
	game.audio.add_sounds(BeatSounds.BEAT_SOUNDS)
	var effects: PackedStringArray = game.audio.sound_names()
	var names: PackedStringArray = effects.duplicate()
	for track: String in game.audio.track_names():
		names.append(TRACK_PREFIX + track)
	over_title(DebugListScene.new(game, "SOUNDS", Retro.C.yellow, names,
		func(i: int) -> String: return _sound_label(names[i]),
		func(i: int) -> void: play_sound(names[i]),
		close_over_title))


## A SOUNDS row: the effect's name, or MUSIC and the track's (ON while it plays).
func _sound_label(entry: String) -> String:
	if not entry.begins_with(TRACK_PREFIX):
		return entry.to_upper()
	var track: String = entry.trim_prefix(TRACK_PREFIX)
	return "MUSIC %s%s" % [track.to_upper(), " ON" if _playing(track) else ""]


## A SOUNDS pick: plays the effect (`always`: each pick is heard, however quick, past the engine's 45 ms throttle of a
## name); starts the track (AudioEngine.play_track), or stops it when it is the one playing.
func play_sound(entry: String) -> void:
	if not entry.begins_with(TRACK_PREFIX):
		game.audio.play(entry, {"always": true})
		return
	var track: String = entry.trim_prefix(TRACK_PREFIX)
	if _playing(track):
		game.audio.stop_music()
	else:
		game.audio.play_track(track)


func _playing(track: String) -> bool:
	return game.audio.current_track() == track and game.audio.wants_music()


## ART: the other bank (WalkFlow.toggleArt), the row's label redrawn.
func toggle_art() -> void:
	_toggle_art()
	menu.refresh_labels()


## The ART row's label: the bank last asked for (OptionsScene's ART row).
static func art_label() -> String:
	return "ART: NEW (TEST)" if EnvironmentArt.wanted_art_bank() == "new" else "ART: CURRENT"


## After an ART change: the title built again (WalkFlow.toTitle); without a flow, this menu (the stack replaced by a new
## DEBUG menu).
func to_title() -> void:
	if flow != null:
		flow.to_title()
		return
	game.scenes.replace_all(DebugMenuScene.new(game))


## WalkFlow.glitch: the glitch sound and the transition, `mid` at its midpoint.
func _glitch(mid: Callable) -> void:
	game.audio.play("glitch")
	game.transition.play(mid)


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


## OPTIONS > ART (WalkFlow.toggleArt, a temporary testing option): the other environment art bank than the one shown
## (`--art=` included), saved, and loaded now; every stage built from then on is drawn in it.
func _toggle_art() -> void:
	var next: String = "current" if EnvironmentArt.wanted_art_bank() == "new" else "new"
	game.update_settings(func(st: Settings) -> void: st.new_art = next == "new")
	EnvironmentArt.preload_environment_art(next)
	game.audio.play("click")


## OPTIONS > WORLD (WalkFlow.cycleWorld): the next look (FLAT, CURVED, GLOBE), saved.
func _cycle_world() -> void:
	game.set_world_look(Settings.next_world_look(game.world_look))
	game.audio.play("click")
