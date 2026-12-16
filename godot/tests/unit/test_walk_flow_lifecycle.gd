extends TestCase
## Port of tests/walkFlowLifecycle.test.ts, the walk's part (phase 06; the story's part, NEW GAME, CONTINUE, LEVELS, the
## story's 1.0 and SKIP SCENE letting go of the walk, comes with the story in phase 09): the flow keeps the walk scene it
## plays and lets the old one go (RESTART, QUIT TO TITLE), and the title's filters (the backdrop's glitch goes with the
## park, the blur every title shares stays). The TS stubs the screens; here they are the real ones on a Game built
## headless (Storage in a scratch folder, a 400 x 860 window), and the flow is checked end to end (Godot-only cases):
## the title over the frozen park, OPTIONS and QUIT over it, the briefing, the walk, the pause and its guard, Level End
## after the snap, Game Over, Back, the background pause, and no reference cycle (the flow and its scenes freed with the
## game).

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
	if is_instance_valid(s.root):
		s.root.free()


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
