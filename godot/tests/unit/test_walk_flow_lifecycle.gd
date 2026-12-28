extends TestCase
## Port of tests/walkFlowLifecycle.test.ts: the walk's part (phase 06) and the story's part (phase 09). The flow keeps the
## walk scene it plays and lets the old one go (RESTART, QUIT TO TITLE); the title's filters (the backdrop's glitch goes
## with the park, the blur every title shares stays); and the flow lets go of the Green Zone scene when the story takes
## over (NEW GAME and CONTINUE on the title, OPTIONS > LEVELS, Level End's CONTINUE into 1.1, the walk's SKIP SCENE),
## while the story's walk's own ways out (RESTART, QUIT TO TITLE) still hold the next walk scene. The TS stubs the
## screens and the story (its `takeOver` notes the walk scene the flow still held when the story got there, then
## replaces the stack); here they are the real ones on a Game built headless (Storage in a scratch folder, a 400 x 860
## window), the story a StoryFlow that writes down the same (SpyStory) before doing what StoryFlow does. Godot-only
## cases check the flow end to end: the title over the frozen park, OPTIONS and QUIT over it, the briefing, the walk, the
## pause and its guard, Level End after the snap, Game Over, Back, the background pause, and the full game's Flow: NEW
## GAME over a saved story asks first, COUCH and GLOSSARY over the title, the story's coins, CONTROLS and OPTIONS rows,
## the background pause asking the story scene's menu or the walk's pause; and no reference cycle (the flow, its story
## and their scenes freed with the game).

const SCRATCH: String = "user://test-storage/walk-flow/"

var _bank_was: String = ""
## Every scene that was on the stack during the test (the flow takes scenes off inside its glitches: their roots are
## queued for freeing, which the test runner never flushes; `_end` frees them).
var _seen: Dictionary = {}


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art("new")
	SvRandom.seed(1)
	var game: Game = Game.new()
	_seen = {}
	var was: Callable = game.scenes.on_change
	var seen: Dictionary = _seen
	game.scenes.on_change = func() -> void:
		if not was.is_null():
			was.call()
		for sc: SvScene in game.scenes.all:
			seen[sc] = true
	return game


## Everything off the stack and freed (the scene manager queues roots, which the test runner never flushes), and every
## scene taken off during the test.
func _end(game: Game) -> void:
	while game.scenes.top != null:
		var s: SvScene = game.scenes.top
		game.scenes.pop()
		_seen[s] = true
	for s: SvScene in _seen:
		_free_scene(s)
	_seen = {}
	game.free()
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


## The scenes the flow took off the stack, freed now (in a function of its own: a loop's variable holds its last value
## until the function that runs the loop returns).
func _free_dropped(game: Game) -> void:
	for sc: SvScene in _seen.keys():
		if not game.scenes.all.has(sc):
			_free_scene(sc)
			_seen.erase(sc)


static func _free_scene(s: SvScene) -> void:
	if s is GameScene:
		var g: GameScene = s
		if is_instance_valid(g.world.root):
			g.world.root.free()
		if is_instance_valid(g.fx.popups):
			g.fx.popups.free()
		if is_instance_valid(g.fx.voices):
			g.fx.voices.free()
	if s is StoryScene:
		var st: StoryScene = s
		_free_queued(st.world_fx)
		_free_queued(st.particles)
		_free_queued(st.popups)
	if is_instance_valid(s.root):
		s.root.free()


## A node the scene's exit queued (the test runner never flushes the queue), freed now.
static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## n steps of the game's loop (the transition's midpoints run in them).
static func _steps(game: Game, n: int) -> void:
	game.loop.step_now(n)


## Steps until `cond` holds (at most `max_steps`); whether it does.
static func _until(game: Game, cond: Callable, max_steps: int = 120) -> bool:
	for k: int in max_steps:
		if cond.call():
			return true
		game.loop.step_now(1)
	return cond.call()


static func _kind_on(game: Game) -> String:
	return game.scenes.top.kind if game.scenes.top != null else "nothing"


# --- describe('the walk's own ways out still hold the next walk scene') ---------------------------------------------

func test_restart_then_quit_to_title_hold_the_next_walk_scene() -> void:
	var game: Game = _begin()
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	flow.play_with_briefing(1)
	var walk: GameScene = flow.current
	check(walk != null and game.scenes.top is BriefingScene, "the briefing over the walk")
	# The briefing's go (BriefingScene's onGo is the flow's startPlaying).
	flow.start_playing()
	check(walk.active and game.scenes.top == walk, "the walk plays")
	var exited: WeakRef = weakref(walk)
	flow.restart()
	_steps(game, 60)
	var again: GameScene = flow.current
	check(again != null and again != walk, "RESTART: a new walk scene")
	check(not walk.world.player.alive, "the old one exited")
	_free_scene(walk)
	_seen.erase(walk)
	walk = null
	check(exited.get_ref() == null, "the old walk freed once let go")
	flow.quit_to_title()
	_steps(game, 60)
	check(flow.current != null and flow.current != again, "QUIT TO TITLE: the title's park is the next walk scene")
	check(game.scenes.top is TitleScene, "the title on top")
	check(not again.world.player.alive, "the walk exited")
	_end(game)


# --- describe("the title's filters") ------------------------------------------------------------------------------

func test_the_backdrop_glitch_goes_with_the_park_and_the_blur_stays() -> void:
	var game: Game = _begin()
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	flow.to_title()
	var park: GameScene = flow.current
	var filters: Array = park.world_filters.filters
	check(filters.size() == 2 and filters[0] is BlurFilter and filters[1] is TitleGlitchFilter, "[blur, glitch] on the park")
	var blur: BlurFilter = filters[0]
	var glitch: WeakRef = weakref(filters[1])
	filters = []
	check(park.world_filters.holds(park.world_root, [blur, glitch.get_ref()]), "the park's root drawn through them")
	check(game.scenes.top is TitleScene and (game.scenes.top as TitleScene).actions["glitch"] == glitch.get_ref(),
		"the title animates the backdrop's glitch")
	var title_ref: WeakRef = weakref(game.scenes.top)
	# PLAY: the walk replaces the stack (title and park) at the glitch's midpoint.
	(game.scenes.top as TitleScene).actions["play"].call()
	_steps(game, 60)
	check(game.scenes.top is BriefingScene, "PLAY: the briefing")
	# The park and the title off the stack (their roots queued: freed here, as the frame's end frees them).
	_free_dropped(game)
	var park_ref: WeakRef = weakref(park)
	park = null
	check(park_ref.get_ref() == null and title_ref.get_ref() == null, "the park and the title freed")
	check(glitch.get_ref() == null, "the backdrop's glitch freed with the park and the title")
	# The next title: the same blur, a new glitch.
	flow.quit_to_title()
	_steps(game, 60)
	var next: Array = flow.current.world_filters.filters
	check(next.size() == 2 and next[0] == blur, "the same blur")
	check(next[1] is TitleGlitchFilter, "a new glitch")
	_end(game)


## The TS's own case: the full game's NEW GAME (the story replaces the stack, the park and the title with it).
func test_the_backdrop_glitch_goes_with_the_park_on_new_game_and_the_blur_stays() -> void:
	var game: Game = _begin()
	var flow: Flow = Flow.new(game)
	flow.to_title()
	var park: GameScene = flow.current
	var filters: Array = park.world_filters.filters
	check(filters.size() == 2 and filters[0] is BlurFilter and filters[1] is TitleGlitchFilter, "[blur, glitch] on the park")
	var blur: BlurFilter = filters[0]
	var glitch: WeakRef = weakref(filters[1])
	filters = []
	var title_ref: WeakRef = weakref(game.scenes.top)
	(game.scenes.top as TitleScene).actions["new_game"].call()
	_steps(game, 60)
	check(game.scenes.top is StoryCardScene and game.scenes.all.size() == 1, "NEW GAME: the story's first card (%s)"
		% _kind_on(game))
	_free_dropped(game)
	var park_ref: WeakRef = weakref(park)
	park = null
	check(park_ref.get_ref() == null and title_ref.get_ref() == null, "the park and the title freed")
	check(glitch.get_ref() == null, "the backdrop's glitch freed with the park")
	# The next title: the same blur, a new glitch.
	flow.to_title()
	var next: Array = flow.current.world_filters.filters
	check(next.size() == 2 and next[0] == blur, "the same blur")
	check(next[1] is TitleGlitchFilter, "a new glitch")
	next = []
	_end(game)


# --- Godot-only: the flow end to end ------------------------------------------------------------------------------

func test_the_title_over_the_frozen_blurred_park() -> void:
	var game: Game = _begin()
	game.audio.loop("siren")
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	flow.to_title()
	var park: GameScene = flow.current
	check(game.scenes.all.size() == 2 and game.scenes.all[0] == park and game.scenes.top is TitleScene, "the title over the park")
	check(not park.active and not park.hud.root.visible and not park.controls.root.visible, "the park frozen, no HUD, no controls")
	check(not game.input.joystick_enabled, "the controls off")
	check(not game.audio._loops.has("siren"), "a new run never inherits the siren")
	check_eq(game.audio.current_track(), "intro", "the intro music")
	check(game.transition.busy, "the glitch in")
	var title: TitleScene = game.scenes.top
	var rows: PackedStringArray = Runner.row_labels(title.menu)
	check_eq(rows, PackedStringArray(["PLAY", "OPTIONS", "QUIT"]), "the edition's rows")
	check(title.actions.has("publisher") and title.actions.has("glitch"), "the publisher's link and the backdrop's glitch")
	# OPTIONS over the title hides its buttons; BACK shows them again.
	title.actions["options"].call()
	check(game.scenes.top is OptionsScene and not title.root.visible, "OPTIONS over the hidden title")
	(game.scenes.top as OptionsScene).actions["back"].call()
	check(game.scenes.top == title and title.root.visible, "BACK: the title again")
	# QUIT: a goodbye (a desktop cannot close the app); its Back closes it. Android Back on the title is QUIT.
	title.actions["quit"].call()
	check(game.scenes.top is GoodbyeScene and not title.root.visible, "QUIT says goodbye")
	flow.back()
	check(game.scenes.top == title and title.root.visible, "Back closes the goodbye")
	flow.back()
	check(game.scenes.top is GoodbyeScene, "Android Back on the title: QUIT")
	_end(game)


func test_the_briefing_the_walk_the_pause_and_back() -> void:
	var game: Game = _begin()
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	flow.play_with_briefing(1)
	var walk: GameScene = flow.current
	check(game.scenes.top is BriefingScene and not walk.active, "the briefing over the frozen walk")
	check_eq(game.audio.current_track(), "intro", "reading the rules: the intro music")
	# The briefing's tap (after half a second) starts the walk.
	_steps(game, 40)
	game.input.push_tap(100, 250)
	_steps(game, 1)
	check(game.scenes.top == walk and walk.active, "the walk starts")
	check(walk.hud.root.visible and walk.controls.root.visible and game.input.joystick_enabled, "HUD and controls on")
	check(walk.world_filters.filters.is_empty(), "no filter on the world")
	check_eq(game.audio.current_track(), "greenzone", "the Green Zone's music")
	# MENU: the pause, ducked; RESUME: back, the duck lifted.
	game.input.trigger("menu")
	_steps(game, 1)
	check(game.scenes.top is PauseScene, "MENU pauses")
	check(not game.input.joystick_enabled, "the controls off")
	check_near(game.audio.duck_amount(), 0.4, "the music ducked")
	var pause_rows: PackedStringArray = Runner.row_labels((game.scenes.top as PauseScene).menu)
	check(not pause_rows.has("SKIP SCENE"), "no SKIP SCENE outside the story (%s)" % ", ".join(pause_rows))
	# A second pause while paused: nothing (the walk is not on top).
	flow.pause()
	check(game.scenes.all.size() == 2, "the pause's guard")
	flow.back()
	check(game.scenes.top == walk and game.input.joystick_enabled, "Back resumes")
	check_near(game.audio.duck_amount(), 1.0, "the duck lifted")
	# The app to the background pauses (Game's signals: the TS's visibilitychange and blur).
	game.visibility_changed.emit(true)
	check(game.scenes.top is PauseScene, "hidden: paused")
	flow.resume()
	game.window_blur.emit()
	check(game.scenes.top is PauseScene, "blur: paused")
	flow.resume()
	# Back is ignored while a transition is swapping scenes.
	flow.restart()
	var swapped: bool = false
	for k: int in 40:
		if game.transition.swapping:
			swapped = true
			flow.back()
			check(not game.scenes.top is PauseScene, "Back ignored while swapping")
			break
		_steps(game, 1)
	check(swapped, "the restart's glitch swaps")
	_steps(game, 60)
	_end(game)


func test_the_exit_snaps_then_level_end_and_the_record() -> void:
	var game: Game = _begin()
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	flow.play(1)
	var walk: GameScene = flow.current
	walk.rules.stats.coins = 7
	walk.teleport(walk.map.exit.x + 0.5, walk.map.exit.y)
	_steps(game, 1)
	check_eq(walk.rules.state, "complete", "the exit reached")
	_steps(game, 70)
	check(game.scenes.top is SupervillainedScene, "the snap first (%s)" % game.scenes.top.kind)
	check(not game.input.joystick_enabled, "the controls off")
	check_eq(game.audio.current_track(), "intro", "reading the score: the intro music")
	var snap: SupervillainedScene = game.scenes.top
	var steps: int = 0
	while game.scenes.top is SupervillainedScene and steps < 600:
		_steps(game, 1)
		steps += 1
	check(game.scenes.top is LevelEndScene, "then Level End (%s, %d steps)" % [game.scenes.top.kind, steps])
	check(not game.scenes.all.has(snap), "the snap taken off")
	var end: LevelEndScene = game.scenes.top
	check(end._r.coins_total == null, "no coins kept outside the story: no total")
	check(not end._r.has_next, "no CONTINUE outside the story")
	check(end.on_star.is_valid(), "the stars' sound hooked")
	var rec: Variant = Records.best_for(String(Levels.LEVEL_1["id"]))
	check(rec is Dictionary and float(rec["score"]) == end._r.total, "the record saved (%s)" % [rec])
	_end(game)


func test_the_full_game_counts_the_story_coins_at_level_end() -> void:
	var game: Game = _begin()
	var flow: Flow = Flow.new(game)
	flow.play(1)
	var walk: GameScene = flow.current
	walk.rules.stats.coins = 7
	walk.teleport(walk.map.exit.x + 0.5, walk.map.exit.y)
	var steps: int = 0
	while not game.scenes.top is LevelEndScene and steps < 900:
		_steps(game, 1)
		steps += 1
	var end: LevelEndScene = game.scenes.top as LevelEndScene
	check(end != null, "Level End (%s)" % game.scenes.top.kind)
	if end != null:
		check_eq(end._r.coins_total, 7.0, "the story's coins (a new campaign's 0) beside the run's")
	check_eq(flow.controls_scope(), "story", "the full game's CONTROLS")
	check(flow.more_options().has("settings") and flow.more_options().has("screens"), "the story's OPTIONS rows")
	_end(game)


func test_game_over_then_retry_asks_first() -> void:
	var game: Game = _begin()
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	flow.play(1)
	var walk: GameScene = flow.current
	for k: int in 3:
		walk.player.invulnerable = 0
		walk.rules.hunger.value = 0.01
		_steps(game, 60)
		if game.scenes.top is GameOverScene:
			break
	var steps: int = 0
	while not game.scenes.top is GameOverScene and steps < 600:
		_steps(game, 1)
		steps += 1
	check(game.scenes.top is GameOverScene, "Game Over (%s)" % game.scenes.top.kind)
	var over: GameOverScene = game.scenes.top as GameOverScene
	if over == null:
		_end(game)
		return
	check_eq(Runner.row_labels(over.menu), PackedStringArray(["RETRY", "QUIT TO TITLE"]), "its rows")
	_steps(game, 60)
	over.menu.rows[0].item.action.call()
	check(game.scenes.top is ConfirmScene and not over.root.visible, "RETRY asks first, the menu hidden")
	game.scenes.top.back()
	check(game.scenes.top == over and over.root.visible, "Back says no")
	_end(game)


func test_no_reference_cycle_the_flow_freed_with_the_game() -> void:
	var game: Game = _begin()
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	flow.to_title()
	_steps(game, 60)
	(game.scenes.top as TitleScene).actions["play"].call()
	_steps(game, 60)
	var watch: WeakRef = weakref(flow)
	var walk_ref: WeakRef = weakref(flow.current)
	flow = null
	_end(game)
	check(watch.get_ref() == null, "the flow freed with the game")
	check(walk_ref.get_ref() == null, "its walk freed")


# --- describe('the flow lets go of the Green Zone scene when the story takes over') ----------------------------------

## The story as the TS test's stub sees it, on the real StoryFlow: what the flow handed over (`seen`: how, and the walk
## scene the flow still held then), then what StoryFlow does. The flow is held weakly (it holds this story).
class SpyStory extends StoryFlow:
	var seen: Array = []
	var _flow_ref: WeakRef

	func _init(p_game: Game, flow: Flow) -> void:
		super(p_game, flow._glitch_to_title, flow.play_green_zone)
		_flow_ref = weakref(flow)

	func _held() -> Variant:
		var f: Flow = _flow_ref.get_ref() as Flow
		return f.current if f != null else null

	func new_game() -> void:
		seen.append(["newGame", _held()])
		super.new_game()

	func continue_game() -> void:
		seen.append(["continueGame", _held()])
		super.continue_game()

	func open_menu() -> void:
		seen.append(["openMenu", _held()])
		super.open_menu()


## The full game's flow with a SpyStory for its story.
static func _spied(game: Game) -> Flow:
	var flow: Flow = Flow.new(game)
	flow.story = SpyStory.new(game, flow)
	return flow


## The 1.0 walk played for the story (Flow.play_green_zone), past its briefing; its `done` (into 1.1) writes the walk
## scene the flow holds then into `seen` and replaces the stack, as the story does (the TS's `takeOver('1.1')`).
static func _story_walk(game: Game, flow: Flow, seen: Array) -> GameScene:
	var held: WeakRef = weakref(flow)
	var done: Callable = func() -> void:
		var f: Flow = held.get_ref() as Flow
		seen.append(["1.1", f.current if f != null else null])
		game.scenes.replace_all(StoryCardScene.new(game, 0x0a0a14, [{"text": "1.1"}], Callable()))
	flow.play_green_zone(1, done)
	var walk: GameScene = flow.current
	# The briefing's go (BriefingScene's on_go is the flow's start_playing).
	flow.start_playing()
	return walk


func test_new_game_on_the_title_lets_go_of_the_park_before_the_story_replaces_it() -> void:
	var game: Game = _begin()
	var flow: Flow = _spied(game)
	flow.to_title()
	var park: GameScene = flow.current
	check(park != null, "the title's park")
	(game.scenes.top as TitleScene).actions["new_game"].call()
	_steps(game, 60)
	check_eq((flow.story as SpyStory).seen, [["newGame", null]], "the story found the park let go of")
	check(flow.current == null, "none held after")
	check(not park.world.player.alive, "the park exited")
	check(game.scenes.top is StoryCardScene and not game.scenes.all.has(park), "the story replaced it (%s)" % _kind_on(game))
	_end(game)


func test_continue_on_the_title_with_no_saved_story_starts_it_the_same_way() -> void:
	var game: Game = _begin()
	var flow: Flow = _spied(game)
	flow.to_title()
	var park: GameScene = flow.current
	(game.scenes.top as TitleScene).actions["cont"].call()
	_steps(game, 60)
	check_eq((flow.story as SpyStory).seen, [["newGame", null]], "no saved story yet: CONTINUE starts it")
	check(flow.current == null, "none held after")
	check(not park.world.player.alive, "the park exited")
	_end(game)


func test_options_levels_on_the_title_the_same_into_the_story_menu() -> void:
	var game: Game = _begin()
	var flow: Flow = _spied(game)
	flow.to_title()
	(game.scenes.top as TitleScene).actions["options"].call()
	check(game.scenes.top is OptionsScene, "OPTIONS (%s)" % _kind_on(game))
	if game.scenes.top is OptionsScene:
		_press(game, (game.scenes.top as OptionsScene).menu, "LEVELS (REPLAY)")
	_steps(game, 60)
	check_eq((flow.story as SpyStory).seen, [["openMenu", null]], "LEVELS: the story's menu, the park let go of")
	check(flow.current == null, "none held after")
	check(game.scenes.top is StoryMenuScene, "the story's menu (%s)" % _kind_on(game))
	_end(game)


func test_the_story_walks_level_end_continue_lets_go_of_the_walk_then_goes_on_into_1_1() -> void:
	var game: Game = _begin()
	var flow: Flow = _spied(game)
	var seen: Array = []
	var walk: GameScene = _story_walk(game, flow, seen)
	check(flow.current == walk and walk.active, "the story's walk plays")
	walk.rules.stats.coins = 7
	walk.teleport(walk.map.exit.x + 0.5, walk.map.exit.y)
	check(_until(game, func() -> bool: return game.scenes.top is LevelEndScene, 900), "the snap, then Level End (%s)"
		% _kind_on(game))
	if game.scenes.top is LevelEndScene:
		var menu: Menu = (game.scenes.top as LevelEndScene).menu
		check(Runner.row_index(menu, "CONTINUE") == 0, "CONTINUE first (%s)" % ", ".join(Runner.row_labels(menu)))
		_press(game, menu, "CONTINUE")
	_steps(game, 60)
	check_eq(seen, [["1.1", null]], "the walk let go of before 1.1")
	check(flow.current == null, "none held after")
	check(not walk.world.player.alive, "the walk exited")
	check(flow.skip_scene() == null and not flow.walk_sequel().is_valid(), "the story's walk over: no SKIP SCENE, no "
		+ "CONTINUE into 1.1 left")
	# Godot-only: its CONTINUE gave the story the run's coins and time (StoryFlow.addWalk), saved.
	var time: float = walk.rules.stats.time
	check(time > 0.0, "the run took time (%s)" % time)
	check_bits(float(flow.story.state["coins"]), 7.0, "the run's coins to the story's purse")
	check_bits(float(flow.story.state["playTime"]), time, "its time to the play time")
	var saved: Dictionary = CampaignSave.load_campaign()
	# (The time read back within an ulp: 1/60 s steps are past the exact digits of JsJson.parse, README D8.)
	check_bits(float(saved["coins"]), 7.0, "saved: the coins")
	check_near(float(saved["playTime"]), time, "saved: the time")
	_end(game)


func test_the_story_walks_skip_scene_lets_go_of_the_walk_then_goes_on_into_1_1() -> void:
	check(Config.DEV.SKIP_SCENE, "DEV.SKIP_SCENE (the TS skips this case without it)")
	var game: Game = _begin()
	var flow: Flow = _spied(game)
	var seen: Array = []
	var walk: GameScene = _story_walk(game, flow, seen)
	flow.pause()
	var pause: PauseScene = game.scenes.top as PauseScene
	check(pause != null and pause.actions.has("skip"), "the walk's pause with SKIP SCENE (%s)" % _kind_on(game))
	if pause != null and pause.actions.has("skip"):
		(pause.actions["skip"] as Callable).call()
		var ask: ConfirmScene = game.scenes.top as ConfirmScene
		check(ask != null, "asks first")
		if ask != null:
			ask.menu.rows[0].item.action.call()
	pause = null
	_steps(game, 60)
	check_eq(seen, [["1.1", null]], "the walk let go of before 1.1")
	check(flow.current == null, "none held after")
	check(not walk.world.player.alive, "the walk exited")
	_end(game)


func test_the_story_walks_restart_then_quit_to_title_hold_the_next_walk_scene() -> void:
	var game: Game = _begin()
	var flow: Flow = _spied(game)
	var walk: GameScene = _story_walk(game, flow, [])
	flow.restart()
	_steps(game, 60)
	var again: GameScene = flow.current
	check(again != null and again != walk, "RESTART: a new walk scene")
	check(not walk.world.player.alive, "the old one exited")
	# Godot-only: RESTART is still the story's 1.0 (play keeps the story's `done`); the title is not.
	check(flow.skip_scene() != null, "still the story's walk: SKIP SCENE")
	flow.quit_to_title()
	_steps(game, 60)
	check(flow.current != null and flow.current != again, "QUIT TO TITLE: the title's park is the next walk scene")
	check(game.scenes.top is TitleScene, "the title on top")
	check(not again.world.player.alive, "the walk exited")
	check(flow.skip_scene() == null, "the title's park: no longer the story's walk")
	_end(game)


# --- Godot-only: the full game's Flow ------------------------------------------------------------------------------

func test_new_game_over_a_saved_story_asks_first() -> void:
	var game: Game = _begin()
	var saved: Dictionary = CampaignRules.new_campaign()
	saved["completed"] = ["1.0"]
	CampaignSave.save_campaign(saved)
	var flow: Flow = Flow.new(game)
	flow.to_title()
	var title: TitleScene = game.scenes.top as TitleScene
	title.actions["new_game"].call()
	var ask: ConfirmScene = game.scenes.top as ConfirmScene
	check(ask != null and not title.root.visible, "a question over the title, its rows hidden (%s)" % _kind_on(game))
	if ask == null:
		_end(game)
		return
	check(_text(ask.heading) == "NEW GAME?" and _text(ask.text) == "THE SAVED STORY WILL BE LOST.", "what it asks")
	check_eq(ask.menu.selected, 1.0, "NO selected")
	# NO, then Back: the title again, the story kept.
	ask.menu.rows[1].item.action.call()
	check(game.scenes.top == title and title.root.visible, "NO: the title")
	title.actions["new_game"].call()
	game.scenes.top.back()
	check(game.scenes.top == title and title.root.visible, "Back says no")
	check(CampaignSave.load_campaign()["completed"] == ["1.0"], "the story kept")
	# YES: the story from its beginning at the glitch's midpoint.
	title.actions["new_game"].call()
	(game.scenes.top as ConfirmScene).menu.rows[0].item.action.call()
	ask = null
	title = null
	check(game.transition.swapping, "YES: a glitch")
	_steps(game, 60)
	check(game.scenes.top is StoryCardScene and game.scenes.all.size() == 1, "the Green Zone's card (%s)" % _kind_on(game))
	check((CampaignSave.load_campaign()["completed"] as Array).is_empty(), "a new story, saved")
	check(flow.current == null, "the park let go of")
	_end(game)


## A finger on the glass at a logical point of the view, down then up `held` steps later, through the game's own input.
func _finger(game: Game, x: float, y: float, held: int) -> void:
	var r: Rect2 = Rect2(game.present.position, game.present.size)
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.position = Vector2(r.position.x + x * r.size.x / game.width, r.position.y + y * r.size.y / game.height)
	e.pressed = true
	game._input(e)
	_steps(game, held)
	e = e.duplicate()
	e.pressed = false
	game._input(e)


## A double tap on NEW GAME, on views where YES comes to lie under it: the question stays, the saved story too (it was
## answered before it was seen, and the story wiped). The slowest is a double tap's own limit (INPUT.DOUBLE_TAP_TIME, 0.32 s).
func test_a_double_tap_on_new_game_never_wipes_the_saved_story() -> void:
	for window: Vector2i in [Vector2i(1600, 2560), Vector2i(1440, 2560), Vector2i(1080, 1860)]:
		for gap: int in [2, 12, 18]:
			var game: Game = _begin()
			Game.window_override = window
			game.resize()
			var saved: Dictionary = CampaignRules.new_campaign()
			saved["completed"] = ["1.0", "1.1", "1.2"]
			CampaignSave.save_campaign(saved)
			var flow: Flow = Flow.new(game)
			flow.to_title()
			_steps(game, 90)
			var title: TitleScene = game.scenes.top as TitleScene
			var row: Depth.Rect = title.menu.row_rect(Runner.row_index(title.menu, "NEW GAME"))
			_finger(game, row.x + row.w / 2, row.y + row.h / 2, 3)
			_steps(game, 1)
			var at: String = "%dx%d, %d steps apart" % [window.x, window.y, gap]
			check(game.scenes.top is ConfirmScene, "%s: the question (%s)" % [at, _kind_on(game)])
			_steps(game, gap)
			_finger(game, row.x + row.w / 2, row.y + row.h / 2, 3)
			_steps(game, 60)
			check(game.scenes.top is ConfirmScene, "%s: still the question (%s)" % [at, _kind_on(game)])
			check_eq(CampaignSave.load_campaign()["completed"], ["1.0", "1.1", "1.2"], "%s: the story kept" % at)
			title = null
			_end(game)


## Taps the middle of the row `label` of the menu on top twice, `gap` steps from the first lift to the second press.
func _double_tap(game: Game, label: String, gap: int) -> void:
	var menu: Menu = game.scenes.top.get("menu")
	var row: Depth.Rect = menu.row_rect(Runner.row_index(menu, label))
	_finger(game, row.x + row.w / 2, row.y + row.h / 2, 3)
	_steps(game, gap)
	_finger(game, row.x + row.w / 2, row.y + row.h / 2, 3)
	_steps(game, 40)


## The same in the walk's pause: SKIP SCENE stays a question (on a 20:9 phone YES lies under it); NO, and CONTROLS' BACK,
## give the menu under them back, and the second tap changes no setting there (MUSIC lies under NO).
func test_a_double_tap_in_the_pause_skips_nothing_and_changes_no_setting() -> void:
	for gap: int in [2, 12, 18]:
		var at: String = "%d steps apart" % gap
		var game: Game = _begin()
		Game.window_override = Vector2i(1080, 2400)
		game.resize()
		var flow: Flow = _spied(game)
		_story_walk(game, flow, [])
		flow.pause()
		_steps(game, 30)
		var was: String = JsJson.stringify(game.settings.to_json())
		for label: String in ["RESTART", "SKIP SCENE", "QUIT TO TITLE"]:
			_double_tap(game, label, gap)
			check(game.scenes.top is ConfirmScene, "%s, %s: the question (%s)" % [at, label, _kind_on(game)])
			_double_tap(game, "NO", gap)
			check(game.scenes.top is PauseScene, "%s, %s: NO, the pause again (%s)" % [at, label, _kind_on(game)])
			check_eq(JsJson.stringify(game.settings.to_json()), was, "%s, %s, NO: no setting changed" % [at, label])
		_double_tap(game, "CONTROLS", gap)
		check(game.scenes.top is ControlsScene, "%s: CONTROLS (%s)" % [at, _kind_on(game)])
		_double_tap(game, "BACK", gap)
		check(game.scenes.top is PauseScene, "%s: BACK, the pause again (%s)" % [at, _kind_on(game)])
		check_eq(JsJson.stringify(game.settings.to_json()), was, "%s, BACK: no setting changed" % at)
		_end(game)


## OPTIONS comes back from under CONTROLS with the rows where they were: a double tap on BACK changed DIFFICULTY, and saved it.
func test_a_double_tap_on_controls_back_changes_nothing_in_options() -> void:
	for gap: int in [2, 12, 18]:
		var game: Game = _begin()
		Game.window_override = Vector2i(1080, 2400)
		game.resize()
		var flow: Flow = Flow.new(game)
		flow.to_title()
		_steps(game, 90)
		_double_tap(game, "OPTIONS", gap)
		check(game.scenes.top is OptionsScene, "%d steps apart: OPTIONS (%s)" % [gap, _kind_on(game)])
		var was: String = JsJson.stringify(game.settings.to_json())
		_double_tap(game, "CONTROLS", gap)
		check(game.scenes.top is ControlsScene, "%d steps apart: CONTROLS (%s)" % [gap, _kind_on(game)])
		_double_tap(game, "BACK", gap)
		check(game.scenes.top is OptionsScene, "%d steps apart: BACK, OPTIONS again (%s)" % [gap, _kind_on(game)])
		check_eq(JsJson.stringify(game.settings.to_json()), was, "%d steps apart: no setting changed" % gap)
		_end(game)


## Presses the row labelled `label` of `menu` (its action, as a tap or Enter on it runs it), in a function of its own:
## the action's Callable, a temporary of the caller's expression, would hold what it captures (the scene, the story)
## until the caller returns (as a loop's variable does), and a test checking they are freed would see them alive.
func _press(game: Game, menu: Menu, label: String) -> void:
	var k: int = Runner.row_index(menu, label)
	check(k >= 0, "a row %s (%s, on %s)" % [label, ", ".join(Runner.row_labels(menu)), _kind_on(game)])
	if k >= 0:
		menu.rows[k].item.action.call()


## The text a PixelText shows (its spans joined).
static func _text(t: PixelText) -> String:
	var out: String = ""
	for span: Variant in t.content:
		if span is Dictionary:
			out += str((span as Dictionary).get("text", ""))
	return out


## COUCH and GLOSSARY (pushed over the title, which keeps its rows and goes on animating: neither pauses what is
## below), closed by Android Back and by Escape. (Their screens are told by kind: the flow loads them by path, flow.gd's TEMP.)
func test_couch_and_glossary_open_over_the_title_and_close() -> void:
	var game: Game = _begin()
	var flow: Flow = Flow.new(game)
	flow.to_title()
	_steps(game, 60)
	var title: TitleScene = game.scenes.top as TitleScene
	for row: Array in [["couch", "CouchScene"], ["glossary", "GlossaryScene"]]:
		(title.actions[row[0]] as Callable).call()
		check(_kind_on(game) == row[1] and game.scenes.all.size() == 3 and game.scenes.all[1] == title,
			"%s over the title (%s)" % [row[1], _kind_on(game)])
		check(title.root.visible and not game.scenes.top.pauses_below, "%s: the title still shown and animated" % row[1])
		# Android Back closes it, and Escape (the title under it takes no input while covered).
		flow.back()
		check(game.scenes.top == title and game.scenes.all.size() == 2, "%s: Back closes it (%s)" % [row[1], _kind_on(game)])
		(title.actions[row[0]] as Callable).call()
		game.input.trigger("back")
		_steps(game, 1)
		check(game.scenes.top == title and game.scenes.all.size() == 2 and title.root.visible,
			"%s: Escape closes it, the title stays (%s)" % [row[1], _kind_on(game)])
		_free_dropped(game)
	title = null
	_end(game)


func test_the_full_games_hooks_the_storys_coins_controls_and_no_story_rows_outside_its_walk() -> void:
	var game: Game = _begin()
	var flow: Flow = Flow.new(game)
	flow.story.state["coins"] = 5.0
	check_eq(flow.saved_coins(), 5.0, "Level End's saved coins: the story's")
	# A replay of 1.0 adds none (StoryFlow.add_walk): Level End shows the run's alone.
	flow.story._replaying = true
	check_eq(flow.saved_coins(), null, "a replay: no total")
	flow.story._replaying = false
	check_eq(flow.controls_scope(), "story", "CONTROLS: every control")
	var more: Dictionary = flow.more_options()
	check(more.has("settings") and more.has("screens"), "OPTIONS: the story's rows")
	# The walk outside the story (`?skip=game`): no SKIP SCENE, no CONTINUE at its end.
	flow.play(1)
	check(flow.skip_scene() == null and not flow.walk_sequel().is_valid(), "?skip=game: no story rows")
	_end(game)


func test_the_background_pause_asks_the_story_scenes_menu_or_the_walks_pause() -> void:
	var game: Game = _begin()
	Build.ensure_characters(["zampano", "professor"])
	var flow: Flow = Flow.new(game)
	# The walk: its pause.
	flow.play(1)
	game.visibility_changed.emit(true)
	check(game.scenes.top is PauseScene, "the walk: its pause (%s)" % _kind_on(game))
	# A story scene: its MENU, the story's pause.
	flow.story.start_sub(_wait_chapter(), _wait_chapter().sub_levels[0])
	check(game.scenes.top is StoryScene, "a story scene (%s)" % _kind_on(game))
	game.visibility_changed.emit(true)
	check(game.scenes.top is StoryPauseScene and game.scenes.all.size() == 2, "the story's pause (%s)" % _kind_on(game))
	# Paused already: nothing more (window blur).
	game.window_blur.emit()
	check(game.scenes.top is StoryPauseScene and game.scenes.all.size() == 2, "paused: nothing more")
	_end(game)


## A test level of one sub-level, 1.1, waiting 100 s.
static func _wait_chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 1
	ch.title = "TEST"
	ch.theme = "greenzone"
	ch.music = "greenzone"
	ch.professor = {"text": ""}
	var script_fn: Callable = func() -> Array[Step]: return [S.wait(100.0)] as Array[Step]
	var subs: Array[CampaignTypes.SubLevelDef] = [CampaignTypes.SubLevelDef.new("1.1", "THE WAIT", "", "", script_fn)]
	ch.sub_levels = subs
	return ch


func test_no_reference_cycle_the_flow_its_story_and_their_scenes_freed_with_the_game() -> void:
	var game: Game = _begin()
	Build.ensure_characters(["zampano", "professor"])
	var flow: Flow = Flow.new(game)
	flow.to_title()
	_steps(game, 60)
	# NEW GAME: the Green Zone's card, then the walk as the story's 1.0.
	(game.scenes.top as TitleScene).actions["new_game"].call()
	_steps(game, 60)
	var card: WeakRef = weakref(game.scenes.top)
	check(game.scenes.top is StoryCardScene, "the Green Zone's card (%s)" % _kind_on(game))
	game.input.push_tap(100, 200)
	_steps(game, 1)
	_steps(game, 60)
	var walk: WeakRef = weakref(flow.current)
	check(walk.get_ref() != null, "the story's walk")
	# A story scene, its pause and a question over it.
	var ch: CampaignTypes.ChapterDef = _wait_chapter()
	flow.story.start_sub(ch, ch.sub_levels[0])
	var scene: WeakRef = weakref(game.scenes.top)
	game.input.trigger("menu")
	_steps(game, 1)
	var pause: WeakRef = weakref(game.scenes.top)
	check(game.scenes.top is StoryPauseScene, "the story's pause (%s)" % _kind_on(game))
	if game.scenes.top is StoryPauseScene:
		_press(game, (game.scenes.top as StoryPauseScene).menu, "RESTART SCENE")
	var ask: WeakRef = weakref(game.scenes.top)
	check(game.scenes.top is ConfirmScene, "its question (%s)" % _kind_on(game))
	var story: WeakRef = weakref(flow.story)
	var watch: WeakRef = weakref(flow)
	ch = null
	flow = null
	_end(game)
	check(watch.get_ref() == null, "the flow freed with the game")
	check(story.get_ref() == null, "its story freed")
	check(card.get_ref() == null and walk.get_ref() == null, "the card and the walk freed")
	check(scene.get_ref() == null and pause.get_ref() == null and ask.get_ref() == null,
		"the story scene, its pause and its question freed")
