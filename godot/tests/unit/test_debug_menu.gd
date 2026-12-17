extends TestCase
## Godot-only (the DEBUG menu has no TS twin: docs/godot-port/README.md, D13): the rows phase 03 adds to it
## (godot/src/automation/debug_menu.gd, debug_list_scene.gd), on a Game built headless outside the tree (as
## test_screens.gd does; Storage in a scratch folder; the audio engine locked, as in every test):
## - SPRITES: every character in Manifest.CHARACTERS' order, a page at a time, each page's rows inside the view
##   (upright and sideways); a pick opens the sprite viewer for it; Back (Android's or Escape) closes the viewer, then
##   the list; the viewer as `--debug=sprites --char=<key>` opens it (DebugMenuScene.sprite_viewer), an unknown key an
##   error;
## - SOUNDS: every effect and track by name, the story's added as StoryFlow adds them; a track starts and stops;
## - ART: the bank in use switched (the setting saved, the bank loaded), from the row and from OPTIONS' ART, and OPTIONS'
##   BACK after a change builds the menu again under the glitch (WalkFlow's BACK builds the title again);
## - STAGES (phase 04): the Green Zone and every story stage in StoryMaps.MAP_KEYS' order; a tap or a pick opens the
##   stage's walk (StageWalkScene) over the list; Back (Android's or Escape) closes it back to the list, the world
##   destroyed and the controls off; the walk as `--runner=walk --stage=<key>` opens it (DebugMenuScene.stage_walk), an
##   unknown key an error; a walk opened alone closes to a new DEBUG menu.
## - GREEN ZONE (phase 05): the first row; the walk alone (the flow's `play`, WalkFlow.play) at the glitch's midpoint,
##   the menu and the title gone; its MENU (Escape) opens the walk's pause (phase 06: the flow's screens);
## - phase 06: the menu opened over the title (Flow.open_debug): the title hidden underneath; Back and Escape close it
##   and show the title again; without a flow GREEN ZONE does nothing and Back is QUIT.
## - phase 07: the rows PLAY SCENE and STORY UI (after STAGES); PLAY SCENE's list and picks are checked in
##   test_story_play.gd, STORY UI in test_story_ui_scene.gd;
## - phase 08: PLAY SCENE lists level 1, 1.0 (the Green Zone walk, with its briefing) to 1.5: test_story_play.gd too.
## - phase 10: BAND, the Wonders Book on the band's page with the whole band, never saved.
## - phase 11: GAMES (after BAND), the mini-games in a list; a pick plays one alone (automation/debug_games.gd) over the
##   list, on its scene's stage, with its chapter's options and rewards, never saved; its MENU, Android Back and its
##   end come back to the list under a glitch, the music before put back.

const SCRATCH: String = "user://test-storage/debug-menu/"
const DT: float = 1.0 / 60.0


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.reset_for_tests()
	return Game.new()


func _end(game: Game) -> void:
	while game.scenes.top != null:
		var s: SvScene = game.scenes.top
		game.scenes.pop()
		# The scene manager queues a root's freeing (queue_free), which the test runner never flushes: freed here.
		if s is GameScene:
			_free_green_zone(s as GameScene)
		elif is_instance_valid(s.root):
			s.root.free()
	game.free()
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.reset_for_tests()
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


static func _labels(menu: Menu) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for r: SvMenuButton in menu.rows:
		var label: String = ""
		for span: Dictionary in r.text.content:
			label += str(span["text"])
		out.append(label)
	return out


## Taps the middle of a menu's row k.
static func _tap_row(input: SvInput, menu: Menu, k: int) -> void:
	var r: Depth.Rect = menu.row_rect(k)
	input.push_tap(r.x + r.w / 2, r.y + r.h / 2)


## The DEBUG menu on the game's stack, past its guard.
static func _menu_on(game: Game) -> DebugMenuScene:
	var menu: DebugMenuScene = DebugMenuScene.new(game)
	game.scenes.push(menu)
	game.loop.step_now(30)
	return menu


func test_the_menu_has_sprites_sounds_stages_and_art() -> void:
	var game: Game = _begin()
	var menu: DebugMenuScene = _menu_on(game)
	check_eq(_labels(menu.menu), PackedStringArray(["GREEN ZONE", "OPTIONS", "CONTROLS", "CONFIRM", "SPRITES", "SOUNDS",
		"STAGES", "PLAY SCENE", "STORY UI", "BAND", "GAMES", "ART: CURRENT", "QUIT"]), "the rows")
	check_eq(menu.actions.keys(), ["green_zone", "options", "controls", "confirm", "sprites", "sounds", "stages",
		"play_scene", "story_ui", "band", "games", "art", "quit"], "the actions")
	_end(game)


## BAND (phase 10): the Wonders Book over the menu (its rows hidden), on its last page, the band's, with every
## instrument found and the radiator struck (the finale: PLAY shows), on a campaign of its own never saved; the Book's
## close (its Back) brings the menu back.
func test_band_opens_the_book_on_the_whole_band() -> void:
	var game: Game = _begin()
	var menu: DebugMenuScene = _menu_on(game)
	menu.actions["band"].call()
	game.loop.step_now(10)
	check(game.scenes.top is BookScene, "the Book on top (%s)" % game.scenes.top.kind)
	check(not menu.root.visible, "the menu's rows hidden under it")
	var book: BookScene = game.scenes.top as BookScene
	if book != null:
		check(book.on_band, "on the band's page")
		check_eq(book.band._finale, true, "every instrument found and the radiator: the finale")
		check(book.band._play.visible, "PLAY shows")
		check_eq(Storage.get_value(CampaignSave.KEY, null), null, "nothing saved")
		book.back()
		game.loop.step_now(5)
	check(game.scenes.top == menu and menu.root.visible, "the Book's close brings the menu back")
	_end(game)


## GAMES (phase 11), each game as the TS chapter gives it (godot/src/automation/debug_games.gd, its TS twin
## scripts/godot/debug_games.ts): key -> [the sub-level's id, its title, the level's number, its music, the stage the
## game is played on, the game's kind, what each result earns (the mini() options, as JSON)].
const GAMES: Dictionary[String, Array] = {
	"parade": ["4.1", "Veni Creator", 4, "level4", "ship", "RhythmGame",
		'{"won":{"sentiment":8,"marvel":"THE FLEET LEAVING VENICE"},"lost":{"sentiment":2,"marvel":"THE FLEET LEAVING VENICE"}}'],
	"skiff": ["4.2", "Horses below deck", 4, "level4", "ship", "BoatGame", '{"won":{"sentiment":4},"rough":{"sentiment":2}}'],
	"rowing": ["4.3", "Rumours on deck", 4, "level4", "deckToDeck", "RhythmGame", '{"won":{"sentiment":4},"lost":{"sentiment":1}}'],
	"ladders": ["5.2", "A cross above the wall", 5, "level5", "zara", "LaddersGame",
		'{"won":{"supervillained":4},"rough":{"supervillained":2}}'],
	"tug-row": ["7.1", "Looking both ways", 7, "level7", "city", "TugGame", '{"lost":{"sentiment":3}}'],
	"bridge": ["7.7", "The hole in the wall", 7, "level7", "breach", "BridgeGame",
		'{"won":{"supervillained":3},"rough":{"supervillained":2}}'],
	"tug": ["7.7", "The hole in the wall", 7, "level7", "breach", "TugGame", '{"lost":{"sentiment":6}}'],
}


## A story scene off the stack: its exit and the scene manager queue its nodes (queue_free), which the test runner never
## flushes: freed here, with the scene's root.
static func _free_story(scene: StoryScene) -> void:
	for n: Variant in [scene.world_fx, scene.particles, scene.popups, scene.root]:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()
	if is_instance_valid(scene.root):
		scene.root.free()


## The running step of a story scene, unwrapped from its ResumeStep ("" when none).
static func _step_kind(scene: StoryScene) -> String:
	var c: Variant = scene.current
	while c != null and (c as Step).kind == "ResumeStep":
		c = (c as Object).get("inner")
	return (c as Step).kind if c != null else ""


## How many things a board draws: graphics with instructions, sprites with a texture, texts with something to say (the
## visible ones under `n`).
static func _drawn(n: Node) -> int:
	var count: int = 0
	if n is CanvasItem and not (n as CanvasItem).visible:
		return 0
	if n is SvGraphics and not (n as SvGraphics).instructions.is_empty():
		count += 1
	elif n is Sprite2D and (n as Sprite2D).texture != null:
		count += 1
	elif n is PixelText and not (n as PixelText).content.is_empty():
		count += 1
	for c: Node in n.get_children():
		count += _drawn(c)
	return count


## GAMES (phase 11): the list (every game, then BACK); each pick plays that game alone over the list (hidden under it):
## a story scene on a fresh campaign with the sub-level's id and title and its level's number, the level's music
## started, the game's stage built, then its mini() step running with the options and rewards its chapter gives (the
## board drawn in the scene's game layer, the stage hidden when the game hides it; 7.1's bleach); MENU (Escape), Android
## Back and its end come back to the list under a glitch, the music before put back. Nothing is saved.
func test_games_plays_each_game_alone_and_comes_back() -> void:
	var game: Game = _begin()
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(EnvironmentArt.environment_art_bank())
	else:
		EnvironmentArt.preload_environment_art(EnvironmentArt.environment_art_bank())
	game.audio.set_track("intro")
	var menu: DebugMenuScene = _menu_on(game)
	menu.actions["games"].call()
	var list: DebugListScene = game.scenes.top as DebugListScene
	check(list != null, "GAMES opens the list (%s)" % game.scenes.top.kind)
	if list == null:
		_end(game)
		return
	check(not menu.root.visible, "the menu's rows hidden under it")
	check_eq(list.names, PackedStringArray(DebugGames.KEYS), "every game, in order")
	check_eq(", ".join(PackedStringArray(DebugGames.KEYS)), ", ".join(PackedStringArray(GAMES.keys())), "the games the test knows")
	list.resize(game.width, game.height)
	game.loop.step_now(30)
	check_eq(_labels(list.menu), PackedStringArray(["PARADE (4.1)", "SKIFF (4.2)", "ROWING (4.3)", "LADDERS (5.2)",
		"TUG ROW (7.1)", "BRIDGE (7.7)", "TUG (7.7)", "BACK"]), "the rows")
	var leave: int = 0
	for key: String in DebugGames.KEYS:
		var want: Array = GAMES[key]
		check(list.pick(key), "%s picked" % key)
		var scene: StoryScene = game.scenes.top as StoryScene
		check(scene != null, "%s: a story scene over the list (%s)" % [key, game.scenes.top.kind])
		if scene == null:
			continue
		check(not list.root.visible, "%s: the list hidden under it" % key)
		check_eq([scene.sub.id, scene.sub.title, scene.chapter.number], [want[0], want[1], want[2]], "%s: the sub-level" % key)
		check_eq(game.audio.current_track(), want[3], "%s: its level's music" % key)
		check(game.audio.wants_music(), "%s: the music wanted" % key)
		game.loop.step_now(3)
		check_eq(scene.map_key, want[4], "%s: its stage" % key)
		check_eq(_step_kind(scene), "MiniGameStep", "%s: the mini-game running" % key)
		var step: MiniGame.MiniGameStep = scene.current as MiniGame.MiniGameStep
		if step == null or step.game == null:
			_free_story(scene)
			continue
		check_eq(step.game.kind, want[5], "%s: the game" % key)
		check_eq(JsJson.stringify(MiniGame.mini_options_of(step)), want[6], "%s: what each result earns" % key)
		check(step.game.root.get_parent() == scene.game_layer, "%s: the board in the game layer" % key)
		check(_drawn(step.game.root) > 0, "%s: the board draws" % key)
		check_eq(scene.stage_layer.visible, not step.game.hides_stage, "%s: the stage hidden as the game wants" % key)
		if key == "tug-row":
			check_bits(scene.bleach, -0.6, "7.1's bleach")
		# Out: MENU (Escape), Android Back, then the end (the game skipped: the script is over).
		match leave % 3:
			0:
				game.input.trigger("menu")
			1:
				game.scenes.top.back()
			2:
				scene.debug_skip()
		game.loop.step_now(1)
		if leave % 3 == 2:
			check(bool(scene.debug_state()["finished"]), "%s: skipped to its end" % key)
		check(game.transition.busy, "%s: a glitch" % key)
		game.loop.step_now(120)
		check(game.scenes.top == list and list.root.visible, "%s: back to the list (%s)" % [key, game.scenes.top.kind])
		check_eq(game.audio.current_track(), "intro", "%s: the music before put back" % key)
		_free_story(scene)
		leave += 1
	check_eq(Storage.get_value(CampaignSave.KEY, null), null, "nothing saved")
	# Without a game of that key: nothing.
	menu.play_game("nowhere")
	check(game.scenes.top == list, "no game of that key")
	list.back()
	check(game.scenes.top == menu and menu.root.visible, "BACK closes the list (%s)" % game.scenes.top.kind)
	SvRandom.seed(1)
	_end(game)


## How many entries a page holds: what fits across and down, less the page row and BACK; the whole list when it fits
## with BACK alone; at least one.
func test_a_page_holds_what_the_view_holds() -> void:
	# Upright (200 x 430): one column of 19 rows (19 x 18 + 18 x 2 = 378 <= 392), 17 entries.
	check_eq(DebugListScene.page_size(53, 200, 430), 17)
	# Sideways (430 x 200): two columns of 8, 14 entries.
	check_eq(DebugListScene.page_size(53, 430, 200), 14)
	# 523 x 235: three columns of 9.
	check_eq(DebugListScene.page_size(53, 523, 235), 25)
	# A short list: all of it, BACK under it.
	check_eq(DebugListScene.page_size(5, 430, 200), 5)
	check_eq(DebugListScene.page_size(15, 430, 200), 15)
	check_eq(DebugListScene.page_size(16, 430, 200), 14)
	# A view too small for anything: one entry a page.
	check_eq(DebugListScene.page_size(53, 40, 40), 1)
	check_eq(DebugListScene.page_size(0, 200, 430), 1)


## Every character once, in the manifest's order, over the pages; every row inside the view; the page row turns the
## pages round, keeping the keyboard's selection on it.
func _check_pages(list: DebugListScene, w: float, h: float) -> void:
	var at: String = "%s x %s" % [JsNumber.to_str(w), JsNumber.to_str(h)]
	list.resize(w, h)
	var seen: PackedStringArray = PackedStringArray()
	var pages: int = list.pages()
	check(pages > 1, "%s: more than one page (%d)" % [at, pages])
	check_eq(list.page, 0, "%s: the first page first" % at)
	for p: int in pages:
		var labels: PackedStringArray = _labels(list.menu)
		check_eq(labels[labels.size() - 1], "BACK", "%s: BACK last" % at)
		check_eq(labels[labels.size() - 2], "PAGE %d/%d" % [p + 1, pages], "%s: the page row" % at)
		for k: int in labels.size() - 2:
			seen.append(labels[k])
		for k: int in list.menu.count:
			var r: Depth.Rect = list.menu.row_rect(k)
			check(r.x >= 0 and r.y >= DebugListScene.TOP and r.x + r.w <= w and r.y + r.h <= h,
				"%s: page %d row %d (%s) inside the view" % [at, p + 1, k, labels[k]])
		# The page row, by its action (as a pick does it).
		list.menu.rows[list.menu.count - 2].item.action.call()
		check_eq(list.page, (p + 1) % pages, "%s: the page row turns the page" % at)
		check_bits(list.menu.selected, float(list.page_count()), "%s: the selection stays on the page row" % at)
	var want: PackedStringArray = PackedStringArray()
	for key: String in Manifest.CHARACTERS:
		want.append(key.to_upper())
	check_eq(seen, want, "%s: every character once, in order" % at)


func test_sprites_lists_every_character_and_opens_the_viewer() -> void:
	var game: Game = _begin()
	var menu: DebugMenuScene = _menu_on(game)
	menu.actions["sprites"].call()
	var list: DebugListScene = game.scenes.top as DebugListScene
	check(list != null, "SPRITES opens the list (%s)" % game.scenes.top.kind)
	if list == null:
		_end(game)
		return
	check(not menu.root.visible, "the menu's rows hidden under it")
	_check_pages(list, 200, 430)
	_check_pages(list, 430, 200)
	_check_pages(list, 523, 235)
	list.resize(game.width, game.height)
	# A tap on an entry, past the guard: the viewer for it, over the list.
	game.loop.step_now(30)
	var k: int = Array(_labels(list.menu)).find("BAGNASKIZ")
	check(k >= 0, "BAGNASKIZ on the first page")
	_tap_row(game.input, list.menu, k)
	game.loop.step_now(1)
	var viewer: SpriteViewerScene = game.scenes.top as SpriteViewerScene
	check(viewer != null and viewer.key == "bagnaskiz", "a tap on BAGNASKIZ opens its viewer (%s)" % game.scenes.top.kind)
	# Android Back (the scene on top decides): the list again.
	game.scenes.top.back()
	check(game.scenes.top == list, "Back closes the viewer (%s)" % game.scenes.top.kind)
	# Escape in the viewer: the same.
	check(list.pick("cat"), "the list picks by name")
	check(game.scenes.top is SpriteViewerScene and (game.scenes.top as SpriteViewerScene).key == "cat", "CAT's viewer")
	game.input.trigger("back")
	game.loop.step_now(1)
	check(game.scenes.top == list, "Escape closes the viewer (%s)" % game.scenes.top.kind)
	# A pick on a later page turns to it.
	check(list.pick("venetian"), "VENETIAN picked")
	check_eq(list.page, list.pages() - 1, "its page shown")
	game.scenes.top.back()
	check(not list.pick("nobody"), "no such entry")
	# BACK: the menu, shown again.
	list.back()
	check(game.scenes.top == menu and menu.root.visible, "BACK closes the list (%s)" % game.scenes.top.kind)
	# Escape on the list too.
	menu.actions["sprites"].call()
	game.loop.step_now(30)
	game.input.trigger("back")
	game.loop.step_now(1)
	check(game.scenes.top == menu and menu.root.visible, "Escape closes the list (%s)" % game.scenes.top.kind)
	_end(game)


## The viewer as `?debug=sprites&char=<key>` opens it: a SpriteViewerScene for the key, not stacked, Back doing nothing
## (the TS viewer has none); a key the manifest lacks is an error and gives nothing.
func test_the_viewer_as_the_command_line_opens_it() -> void:
	var game: Game = _begin()
	var viewer: SpriteViewerScene = DebugMenuScene.sprite_viewer(game, "doge")
	check(viewer != null and viewer.key == "doge" and viewer.kind == "SpriteViewerScene", "the Doge's viewer")
	check(viewer.on_back.is_null(), "no way back, as in the TS")
	game.scenes.push(viewer)
	viewer.back()
	check(game.scenes.top == viewer, "Back does nothing on it")
	expect_errors(1, func() -> void:
		check(DebugMenuScene.sprite_viewer(game, "nobody") == null, "no viewer for an unknown key"))
	_end(game)


func test_sounds_lists_every_effect_and_track() -> void:
	var game: Game = _begin()
	var menu: DebugMenuScene = _menu_on(game)
	menu.actions["sounds"].call()
	var list: DebugListScene = game.scenes.top as DebugListScene
	check(list != null, "SOUNDS opens the list")
	if list == null:
		_end(game)
		return
	var want: PackedStringArray = PackedStringArray()
	for n: String in Patches.SOUNDS:
		want.append(n)
	for n: String in Files.SOUND_FILES:
		want.append(n)
	for n: String in BandSounds.BAND_SOUNDS:
		want.append(n)
	for n: String in BeatSounds.BEAT_SOUNDS:
		want.append(n)
	for n: String in Files.MUSIC_FILES:
		want.append(DebugMenuScene.TRACK_PREFIX + n)
	for n: String in StoryMusic.STORY_MUSIC_FILES:
		want.append(DebugMenuScene.TRACK_PREFIX + n)
	want.append(DebugMenuScene.TRACK_PREFIX + "medieval")
	check_eq(list.names, want, "every effect (the story's added), then every track")
	check_eq(list.label_of.call(list.names.find("click")), "CLICK")
	var intro: int = list.names.find("music:intro")
	check_eq(list.label_of.call(intro), "MUSIC INTRO")
	# An effect: played (the engine is locked here: nothing sounds, nothing fails).
	check(list.pick("click"), "CLICK picked")
	# A track: started, its row saying so; picked again, stopped.
	check(list.pick("music:level5"), "LEVEL5 picked")
	check(game.audio.current_track() == "level5" and game.audio.wants_music(), "level 5's track on")
	check_eq(list.label_of.call(list.names.find("music:level5")), "MUSIC LEVEL5 ON")
	check(list.pick("music:intro"), "INTRO picked")
	check(game.audio.current_track() == "intro" and game.audio.wants_music(), "the intro's on instead")
	check_eq(list.label_of.call(list.names.find("music:level5")), "MUSIC LEVEL5")
	check(list.pick("music:intro"), "INTRO picked again")
	check(not game.audio.wants_music(), "the music stopped")
	check_eq(list.label_of.call(intro), "MUSIC INTRO")
	# Opened again: the same list (the story's sounds and music added once).
	list.back()
	menu.actions["sounds"].call()
	check_eq((game.scenes.top as DebugListScene).names, want, "the same list the second time")
	_end(game)


## ART on the menu: the bank in use switched both ways, the setting saved, the label redrawn.
func test_art_switches_the_bank_in_use() -> void:
	var game: Game = _begin()
	var menu: DebugMenuScene = _menu_on(game)
	check_eq(EnvironmentArt.wanted_art_bank(), "current")
	menu.actions["art"].call()
	check_eq(EnvironmentArt.wanted_art_bank(), "new", "the bank asked for")
	check_eq(EnvironmentArt.environment_art_bank(), "new", "and in use (loaded at once)")
	check(game.settings.new_art, "the setting")
	var saved: Variant = Storage.get_value("settings", null)
	check(saved is Dictionary and (saved as Dictionary).get("newArt") == true, "saved")
	check(_labels(menu.menu).has("ART: NEW (TEST)"), "the row says so (%s)" % ", ".join(_labels(menu.menu)))
	menu.actions["art"].call()
	check_eq(EnvironmentArt.environment_art_bank(), "current", "back to the current bank")
	check(not game.settings.new_art, "the setting back")
	check(_labels(menu.menu).has("ART: CURRENT"), "the row says so")
	_end(game)


## OPTIONS' ART switches the bank in use too; BACK with the bank changed builds the menu again under the glitch;
## BACK with it unchanged only closes OPTIONS.
func test_options_art_switches_the_bank_and_back_builds_the_menu_again() -> void:
	var game: Game = _begin()
	var menu: DebugMenuScene = _menu_on(game)
	menu.actions["options"].call()
	var options: OptionsScene = game.scenes.top as OptionsScene
	check(options != null, "OPTIONS open")
	if options == null:
		_end(game)
		return
	var art_row: int = Array(_labels(options.menu)).find("ART: CURRENT")
	check(art_row >= 0, "OPTIONS shows the bank in use (%s)" % ", ".join(_labels(options.menu)))
	options.menu.rows[art_row].item.action.call()
	check_eq(EnvironmentArt.wanted_art_bank(), "new", "OPTIONS' ART switches the bank")
	check_eq(EnvironmentArt.environment_art_bank(), "new", "in use")
	check_eq(_labels(options.menu)[art_row], "ART: NEW (TEST)")
	options.back()
	check(game.scenes.top == options, "BACK waits for the glitch")
	check(game.transition.busy, "the glitch runs")
	# A second BACK meanwhile does nothing more; ART does nothing either.
	options.back()
	options.menu.rows[art_row].item.action.call()
	check_eq(EnvironmentArt.wanted_art_bank(), "new", "ART does nothing while leaving")
	game.loop.step_now(120)
	var again: SvScene = game.scenes.top
	check(again is DebugMenuScene and again != menu, "a new DEBUG menu (%s)" % again.kind)
	check_eq(game.scenes.all.size(), 1, "alone on the stack")
	check(again.root.visible, "shown")
	# Unchanged: BACK only closes.
	(again as DebugMenuScene).actions["options"].call()
	game.loop.step_now(30)
	game.scenes.top.back()
	check(game.scenes.top == again and again.root.visible, "BACK closes OPTIONS (%s)" % game.scenes.top.kind)
	check(not game.transition.busy, "no glitch")
	_end(game)


## A stage walk off the stack: World.destroy and the scene manager queue its nodes (queue_free), which the test runner
## never flushes: freed here.
static func _free_walk(walk: StageWalkScene) -> void:
	if is_instance_valid(walk.world.root):
		walk.world.root.free()
	if is_instance_valid(walk.root):
		walk.root.free()


func test_stages_lists_every_stage_and_opens_its_walk() -> void:
	var game: Game = _begin()
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(EnvironmentArt.environment_art_bank())
	else:
		# The globals an earlier suite built are kept, but _begin's reset_for_tests unloaded the bank: load it as the
		# boot does (a stage built on an unloaded bank gets a palette the bake has no drawings for).
		EnvironmentArt.preload_environment_art(EnvironmentArt.environment_art_bank())
	var menu: DebugMenuScene = _menu_on(game)
	menu.actions["stages"].call()
	var list: DebugListScene = game.scenes.top as DebugListScene
	check(list != null, "STAGES opens the list (%s)" % game.scenes.top.kind)
	if list == null:
		_end(game)
		return
	check(not menu.root.visible, "the menu's rows hidden under it")
	var want: PackedStringArray = PackedStringArray(["greenzone"])
	want.append_array(StoryMaps.MAP_KEYS)
	check_eq(list.names, want, "the Green Zone, then every story stage in MAP_KEYS' order")
	check_eq(DebugMenuScene.stage_label("greenzone"), "GREEN ZONE", "the Green Zone's row")
	check_eq(DebugMenuScene.stage_label("stMarks"), "STMARKS", "a stage's row: its key")
	list.resize(game.width, game.height)
	game.loop.step_now(30)
	var labels: PackedStringArray = _labels(list.menu)
	check(labels.size() > 2 and labels[0] == "GREEN ZONE" and labels[1] == "JERUSALEM", "the first rows (%s)" % ", ".join(labels))
	# A tap on GREEN ZONE: its walk over the list.
	_tap_row(game.input, list.menu, 0)
	game.loop.step_now(1)
	var walk: StageWalkScene = game.scenes.top as StageWalkScene
	check(walk != null and walk.key == "greenzone", "a tap on GREEN ZONE opens its walk (%s)" % game.scenes.top.kind)
	if walk != null:
		check(game.input.joystick_enabled and walk.controls.visible, "the walk's controls on")
		check(not list.root.visible, "the list hidden under the walk")
		# Android Back (the scene on top decides): the list again, the walk's world destroyed and its controls off.
		game.scenes.top.back()
		check(game.scenes.top == list and list.root.visible, "Back closes the walk, the list shown again (%s)"
			% game.scenes.top.kind)
		check(not walk.world.player.alive and not game.input.joystick_enabled, "its world destroyed, the controls off")
		_free_walk(walk)
	# A pick by name (a later page), then Escape.
	check(list.pick("city"), "CITY picked")
	walk = game.scenes.top as StageWalkScene
	check(walk != null and walk.key == "city" and walk.world.buildings.size() > 0, "the city's walk, with its buildings")
	game.loop.step_now(5)
	game.input.trigger("back")
	game.loop.step_now(1)
	check(game.scenes.top == list and list.root.visible, "Escape closes the walk (%s)" % game.scenes.top.kind)
	if walk != null:
		_free_walk(walk)
	check(not list.pick("nowhere"), "no such stage")
	list.back()
	check(game.scenes.top == menu and menu.root.visible, "BACK closes the list (%s)" % game.scenes.top.kind)
	# The walk as `--runner=walk --stage=<key>` opens it: not stacked; an unknown key an error.
	var alone: StageWalkScene = DebugMenuScene.stage_walk(game, "lido")
	check(alone != null and alone.key == "lido" and alone.kind == "StageWalkScene" and alone.on_back.is_null(), "lido's walk")
	game.scenes.replace_all(alone)
	alone.back()
	check(game.scenes.top is DebugMenuScene, "a walk opened alone closes to a new DEBUG menu (%s)" % game.scenes.top.kind)
	_free_walk(alone)
	expect_errors(1, func() -> void:
		check(DebugMenuScene.stage_walk(game, "nowhere") == null, "no walk for an unknown stage"))
	_end(game)


## A Green Zone walk off the stack: World.destroy, the scene manager and the attack glitch queue its nodes (queue_free),
## which the test runner never flushes: freed here.
static func _free_green_zone(walk: GameScene) -> void:
	if is_instance_valid(walk.world.root):
		walk.world.root.free()
	if is_instance_valid(walk.root):
		walk.root.free()


func test_green_zone_plays_the_walk_and_its_menu_comes_back() -> void:
	var game: Game = _begin()
	# The bank in use loaded, as the boot loads it (its palettes are the ones baked).
	EnvironmentArt.preload_environment_art(EnvironmentArt.wanted_art_bank())
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(EnvironmentArt.environment_art_bank())
	# Without a flow (a test's game): nothing.
	var alone: DebugMenuScene = _menu_on(game)
	alone.actions["green_zone"].call()
	check(not game.transition.busy, "no flow: GREEN ZONE does nothing")
	game.scenes.pop()
	# Over the full game's title (Flow.open_debug).
	var flow: Flow = Flow.new(game)
	flow.to_title()
	game.loop.step_now(60)
	var title: SvScene = game.scenes.top
	check(title is TitleScene, "the title (%s)" % title.kind)
	flow.open_debug()
	var menu: DebugMenuScene = game.scenes.top as DebugMenuScene
	check(menu != null and not title.root.visible, "the DEBUG menu over the hidden title")
	if menu == null:
		_end(game)
		return
	check(menu.flow == flow, "it holds the flow")
	# Back (Android's) and Escape close it: the title shown again.
	menu.back()
	check(game.scenes.top == title and title.root.visible, "Back closes it to the title")
	flow.open_debug()
	menu = game.scenes.top as DebugMenuScene
	game.loop.step_now(30)
	game.input.trigger("back")
	game.loop.step_now(1)
	check(game.scenes.top == title and title.root.visible, "Escape closes it to the title")
	flow.open_debug()
	menu = game.scenes.top as DebugMenuScene
	game.loop.step_now(30)
	menu.actions["green_zone"].call()
	check(game.transition.busy, "the glitch runs")
	check(game.scenes.top == menu, "the menu stays until the glitch's midpoint")
	# A second pick meanwhile does nothing more.
	menu.actions["green_zone"].call()
	game.loop.step_now(60)
	var walk: GameScene = game.scenes.top as GameScene
	check(walk != null, "GREEN ZONE plays the walk (%s)" % game.scenes.top.kind)
	if walk == null:
		_end(game)
		return
	check(walk == flow.current, "the flow's walk")
	check_eq(game.scenes.all.size(), 1, "alone on the stack")
	check(walk.active and walk.hud.root.visible and walk.controls.root.visible and game.input.joystick_enabled,
		"playing: active, the HUD and the controls shown and on")
	check_eq(walk.level_def["number"], Levels.LEVEL_1["number"], "LEVEL_1")
	# MENU (Escape's `menu`): the walk's pause (WalkFlow.pause).
	game.input.trigger("menu")
	game.loop.step_now(1)
	check(game.scenes.top is PauseScene, "MENU pauses the walk (%s)" % game.scenes.top.kind)
	check(not game.input.joystick_enabled, "the controls off")
	_end(game)
