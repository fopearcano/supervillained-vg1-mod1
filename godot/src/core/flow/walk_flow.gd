## Port of src/core/flow/walkFlow.ts
## The Green Zone walk and the screens around it, shared by the full game (Flow, which adds the
## story) and the Green Zone test edition (GreenZoneFlow, the walk alone): the title over the
## frozen park, OPTIONS, QUIT, Briefing → Game ⇄ Pause → Level End / Game Over, the glitch
## transitions, Android Back and the pause when the app goes to the background.
## The walk's game scene stays at the bottom of the stack; the others are overlays on top of it.
## What the story adds comes through the protected hooks below (none of them does anything here).
##
## (`class_name WalkFlow`, a RefCounted standing for the TS abstract class: `to_title` logs an error here, every subclass
## overrides it. The module's questions are constants built once (`ConfirmOver.Question`s); the TS interface `AskedRow`
## is the inner class `WalkFlow.AskedRow`. The TS private `gameScene` is `_game_scene` (read through `current`), `level`
## is `_level` (a LevelDef Dictionary), `blur` is `_blur`. Hooks: `walk_sequel` returns a Callable (empty: the TS null),
## `saved_coins` a float or null, `skip_scene` an AskedRow or null, `more_options` a Dictionary (OptionsScene's
## `settings` and `screens`), `controls_scope` a String. The DOM listeners of the constructor are Game's signals
## `visibility_changed` and `window_blur`.
## Godot-only: the walk scene's hooks are this flow's bound methods (a bound method holds no reference: a lambda over
## `self` held by the scene the flow holds would be a cycle Godot never frees); the world root's filters are the scene's
## FilterStack (`world_filters.set_filters(root, [...])` for the TS `worldRoot.filters = [...]`); PIXI's 'destroyed'
## event that destroyed the backdrop's glitch with the park is not needed: the glitch's material goes with its last
## holder (the park's FilterStack and the title's actions); `open_debug` (the DEBUG menu over the title, README D13) is
## Flow's.)
class_name WalkFlow
extends RefCounted

## A pause menu row that asks first (SKIP SCENE): what it asks, and what YES does.
class AskedRow extends RefCounted:
	var question: ConfirmOver.Question
	var run: Callable

	func _init(p_question: ConfirmOver.Question, p_run: Callable) -> void:
		question = p_question
		run = p_run


## The walk's pause, its Level End and its Game Over ask before these (confirmOver).
static var RESTART_WALK: ConfirmOver.Question = ConfirmOver.Question.new("RESTART?",
	"THE WALK STARTS OVER. WHAT YOU SCORED IN THIS RUN IS LOST.")
static var QUIT_WALK: ConfirmOver.Question = ConfirmOver.Question.new("QUIT TO TITLE?",
	"THE WALK STOPS HERE. WHAT YOU SCORED IN THIS RUN IS LOST.")
static var RETRY_DONE: ConfirmOver.Question = ConfirmOver.Question.new("RETRY?",
	"THE WALK STARTS OVER. THIS SCORE STAYS IN THE RECORDS; ITS COINS ARE NOT KEPT.")
static var QUIT_DONE: ConfirmOver.Question = ConfirmOver.Question.new("QUIT TO TITLE?",
	"THIS SCORE STAYS IN THE RECORDS; ITS COINS ARE NOT KEPT.")
## The same without a story, where no coins are kept anywhere (the test edition).
static var RETRY_DONE_ALONE: ConfirmOver.Question = ConfirmOver.Question.new("RETRY?",
	"THE WALK STARTS OVER. THIS SCORE STAYS IN THE RECORDS.")
static var QUIT_DONE_ALONE: ConfirmOver.Question = ConfirmOver.Question.new("QUIT TO TITLE?",
	"THIS SCORE STAYS IN THE RECORDS.")
static var RETRY_OVER: ConfirmOver.Question = ConfirmOver.Question.new("RETRY?", "THE WALK STARTS OVER FROM THE BEGINNING.")
static var QUIT_OVER: ConfirmOver.Question = ConfirmOver.Question.new("QUIT TO TITLE?", "THE WALK STARTS OVER NEXT TIME.")

var game: Game
## The walk's scene (the title's frozen park too); null once the story has taken over through the
## flow's own menus (releaseWalk). Automation that opens the story straight from the title
## (`__sv.flow.story.newGame()` and the like) leaves the destroyed park named, as before: every
## use is guarded.
var _game_scene: GameScene = null
var _level: Dictionary = Levels.LEVELS[0]
## The title's blur: one for every title's backdrop, kept as long as the flow (never destroyed).
var _blur: BlurFilter = BlurFilter.new(3.0, 2)


func _init(p_game: Game) -> void:
	game = p_game
	# document 'visibilitychange' (hidden) and window 'blur' (Game's signals; bound methods: no cycle).
	game.visibility_changed.connect(_on_visibility)
	game.window_blur.connect(auto_pause)


func _on_visibility(hidden: bool) -> void:
	if hidden:
		auto_pause()


var current: GameScene:
	get:
		return _game_scene


## The story takes over (Flow, at a glitch's midpoint): it replaces the whole stack, the walk's
## scene with it, so the flow lets go of that scene first (the walk's uses of it are guarded).
func release_walk() -> void:
	_game_scene = null


## The title card over the (blurred, frozen) Green Zone.
func to_title() -> void:
	push_error("WalkFlow.to_title is abstract: %s must override it" % (get_script() as Script).resource_path)


## Hook: where the walk goes on from its Level End (the story's CONTINUE into 1.1), given the
## run's stats; an empty Callable (the TS null): Level End offers RETRY and TITLE only.
func walk_sequel() -> Callable:
	return Callable()


## Hook: the coins saved before this run (the story's), shown at Level End beside the run's;
## null: nothing keeps coins (no total at Level End, and its questions do not mention them).
func saved_coins() -> Variant:
	return null


## Hook: SKIP SCENE in the walk's pause (the story's 1.0 only); null: no row.
func skip_scene() -> AskedRow:
	return null


## Hook: the rows OPTIONS adds for the story (TEXT, LEVELS, WONDERS BOOK); none here.
func more_options() -> Dictionary:
	return {}


## Hook: which controls CONTROLS shows: the walk's alone here (no knight, no switcher); the story's all.
func controls_scope() -> String:
	return "walk"


## CONTROLS (from OPTIONS or the walk's pause); BACK comes back to the screen it opened over.
func _open_controls() -> void:
	var g: Game = game
	g.scenes.push(ControlsScene.new(g, func() -> void: g.scenes.pop(), controls_scope()))


## The title over the frozen, blurred, glitching park: the rows `rows` gives (called once the
## backdrop is built), with OPTIONS, QUIT and the publisher's link that every title has.
func show_title(rows: Callable) -> void:
	_level = Levels.LEVELS[0]
	var scene: GameScene = _new_game_scene()
	scene.active = false
	# (The TS's local `glitch`: `film` here, the flow's method being `glitch`.)
	var film: TitleGlitchFilter = TitleGlitchFilter.new()
	scene.world_filters.set_filters(scene.world_root, [_blur, film])
	# The glitch is this backdrop's alone: destroyed with the park (PIXI leaves a container's
	# filters alone), whoever replaces the stack, after the TitleScene that animates it. The blur stays.
	# (Godot: the glitch's material goes with its last holder, the park's FilterStack and the title's actions.)
	scene.hud.root.visible = false
	game.scenes.replace_all(scene)
	scene.set_controls_enabled(false)
	scene.controls.root.visible = false
	# Intro music on the title screen (in a browser it starts with the first tap: autoplay rules).
	game.audio.play_track("intro")
	var actions: Dictionary = rows.call()
	actions["options"] = _open_options
	actions["quit"] = _quit
	actions["publisher"] = _publisher
	actions["glitch"] = film
	game.scenes.push(TitleScene.new(game, actions))
	glitch(Callable(), 0.7, 1)


## The title's SUPERVOID.CODE: a click, then the publisher's site.
func _publisher() -> void:
	game.audio.play("click")
	Native.open_url(Config.TITLE.PUBLISHER_URL)


## Opens a menu over the title, hiding the title's own buttons underneath.
func over_title(scene: SvScene) -> void:
	var title: SvScene = game.scenes.top
	if title is TitleScene:
		title.root.visible = false
	game.scenes.push(scene)


## Closes the menu opened over the title.
func close_over_title() -> void:
	game.scenes.pop()
	var top: SvScene = game.scenes.top
	if top is TitleScene:
		top.root.visible = true


func _open_options() -> void:
	var s: Settings = game.settings
	var g: Game = game
	# The title's Green Zone backdrop is drawn in the art bank of its time: when ART changes, the
	# title is built again on the way out, once the other bank is decoded.
	var art_at_open: String = EnvironmentArt.wanted_art_bank()
	# (Rule 7: the lambdas share `leaving` through a Dictionary; the scene itself held weakly: its actions hold this
	# Dictionary, a strong hold would be a cycle never freed.)
	var st: Dictionary = {"leaving": false, "options": null}
	var actions: Dictionary = {
		"toggle_sound": _toggle_sound,
		"muted": func() -> bool: return s.muted,
		"cycle_music": _cycle_music,
		"music": func() -> float: return s.music,
		"cycle_sounds": _cycle_sounds,
		"sounds": func() -> float: return s.sounds,
	}
	actions.merge(more_options(), true)
	actions.merge({
		"controls": _open_controls,
		"new_art": func() -> bool: return EnvironmentArt.wanted_art_bank() == "new",
		"toggle_art": func() -> void:
			if not st["leaving"]:
				_toggle_art(),
		"world_look": func() -> String: return g.world_look,
		"cycle_world": _cycle_world,
		"landscape": func() -> bool: return s.landscape,
		"toggle_landscape": func() -> void:
			g.update_settings(func(p: Settings) -> void: p.landscape = not p.landscape)
			g.audio.play("click"),
		"back": func() -> void:
			if EnvironmentArt.wanted_art_bank() == art_at_open:
				close_over_title()
				return
			if st["leaving"]:
				return
			st["leaving"] = true
			# The TS waits for the other bank's decoding (preloadEnvironmentArt's promise); here it loads at once.
			EnvironmentArt.preload_environment_art(EnvironmentArt.wanted_art_bank())
			if g.scenes.top == (st["options"] as WeakRef).get_ref():
				glitch(to_title),
	}, true)
	var options: OptionsScene = OptionsScene.new(game, actions)
	st["options"] = weakref(options)
	over_title(options)


## OPTIONS > ART (a temporary testing option): the other environment art bank than the one shown
## (`?art=` included), saved, and decoded now; every stage built from then on is drawn in it.
func _toggle_art() -> void:
	var next: String = "current" if EnvironmentArt.wanted_art_bank() == "new" else "new"
	game.update_settings(func(st: Settings) -> void: st.new_art = next == "new")
	EnvironmentArt.preload_environment_art(next)
	game.audio.play("click")


## OPTIONS > WORLD (a trial): the next look (FLAT, CURVED, GLOBE), saved. The stages read it at
## every frame (the title's park behind OPTIONS too), so nothing is built again.
func _cycle_world() -> void:
	game.set_world_look(Settings.next_world_look(game.world_look))
	game.audio.play("click")


## QUIT: closes the app on Android; a browser tab or an iOS app cannot close itself, so it says goodbye.
func _quit() -> void:
	game.audio.play("click")
	if Native.quit_app():
		return
	over_title(GoodbyeScene.new(game, close_over_title))


## The walk with its briefing first (the rules, over the frozen park, on the intro music).
func play_with_briefing(level_number: float) -> void:
	var found: Variant = Levels.level_by_number(level_number)
	_level = found if found != null else Levels.LEVELS[0]
	var scene: GameScene = _new_game_scene()
	scene.active = false
	game.scenes.replace_all(scene)
	scene.set_controls_enabled(false)
	# Reading the rules: intro music. The Green Zone music starts with the walk (startPlaying).
	game.audio.play_track("intro")
	game.scenes.push(BriefingScene.new(game, start_playing))


func start_playing() -> void:
	var scene: GameScene = _game_scene
	if scene == null:
		return
	_pop_overlays()
	scene.world_filters.set_filters(scene.world_root, [])
	scene.hud.root.visible = true
	scene.active = true
	scene.controls.root.visible = true
	scene.set_controls_enabled(true)
	game.audio.play_track("greenzone")


## Glitch transition with its sound.
func glitch(mid: Callable, duration: float = Config.FX.TRANSITION_TIME, flash: float = 0.6) -> void:
	game.audio.play("glitch")
	game.transition.play(mid, duration, flash)


## Straight into the walk (Retry / Restart; `?skip=game` for tests, outside the story).
func play(level_number: float = NAN) -> void:
	var n: float = float(_level["number"]) if is_nan(level_number) else level_number
	var found: Variant = Levels.level_by_number(n)
	_level = found if found != null else Levels.LEVELS[0]
	var scene: GameScene = _new_game_scene()
	game.scenes.replace_all(scene)
	start_playing()


func restart() -> void:
	game.audio.play("click")
	glitch(func() -> void: play(float(_level["number"])))


func quit_to_title() -> void:
	game.audio.play("click")
	glitch(to_title)


func pause() -> void:
	var scene: GameScene = _game_scene
	if scene == null or game.scenes.top != scene or not scene.active or scene.rules.state != "playing":
		return
	scene.set_controls_enabled(false)
	game.input.joystick.active = false
	game.audio.play("click")
	game.audio.set_duck(0.4)
	game.audio.stop_loop("siren")
	# RESTART, SKIP SCENE and QUIT TO TITLE ask first (NO selected); Back and Escape say no.
	var skip: AskedRow = skip_scene()
	var g: Game = game
	var held: Dictionary = {"pause": null}
	var ask: Callable = func(question: ConfirmOver.Question, yes: Callable) -> void:
		var p: PauseScene = (held["pause"] as WeakRef).get_ref() as PauseScene
		if p != null:
			ConfirmOver.confirm_over(g, p, question, yes)
	var actions: Dictionary = {
		"resume": resume,
		"restart": func() -> void: ask.call(RESTART_WALK, restart),
		# The CONTROLS screen of OPTIONS and the story's pause; BACK comes back to this pause.
		"controls": _open_controls,
		"quit": func() -> void: ask.call(QUIT_WALK, quit_to_title),
		"toggle_sound": _toggle_sound,
		"muted": func() -> bool: return g.settings.muted,
		"music": func() -> float: return g.settings.music,
		"cycle_music": _cycle_music,
		"sounds": func() -> float: return g.settings.sounds,
		"cycle_sounds": _cycle_sounds,
	}
	if skip != null:
		actions["skip"] = func() -> void: ask.call(skip.question, skip.run)
	var pause_scene: PauseScene = PauseScene.new(game, actions)
	held["pause"] = weakref(pause_scene)
	game.scenes.push(pause_scene)


## SOUND: ON / OFF (OPTIONS and the walk's pause menu).
func _toggle_sound() -> void:
	game.update_settings(func(s: Settings) -> void: s.muted = not s.muted)


## MUSIC: the next level. No click: the music itself is heard at the new level.
func _cycle_music() -> void:
	game.update_settings(func(s: Settings) -> void: s.music = Settings.next_level(s.music))


## SOUNDS: the next level, with a click at the new level to hear it.
func _cycle_sounds() -> void:
	game.update_settings(func(s: Settings) -> void: s.sounds = Settings.next_level(s.sounds))
	game.audio.play("click", {"delay": Config.AUDIO.LEVEL_CLICK_DELAY})


func resume() -> void:
	var scene: GameScene = _game_scene
	if scene == null:
		return
	_pop_overlays()
	scene.set_controls_enabled(true)
	game.audio.play("click")
	var attack: bool = scene.threats.director.state == "attack"
	game.audio.set_duck(0.45 if attack else 1.0)
	if attack:
		game.audio.loop("siren", {"volume": Config.AUDIO.SIREN_VOLUME})


## Android Back button: the scene on top decides (`Scene.back`: pause or resume the walk and the
## story, close menus and cards, QUIT on the title); scenes without it ignore Back. Ignored
## while a transition is changing the scene.
func back() -> void:
	if game.transition.swapping:
		return
	var top: SvScene = game.scenes.top
	if top != null:
		top.back()


## Called when the app goes to the background.
func auto_pause() -> void:
	pause()


func _level_complete(scene: GameScene) -> void:
	var st: Scoring.LevelStats = scene.rules.stats
	var health: float = Scoring.final_health(scene.map.health(), st.pees, st.poops)
	var stars: float = Scoring.stars_from_health(health)
	var tb: float = Scoring.time_bonus(st.time, float(_level["parTime"]))
	var sb: float = Scoring.star_bonus(stars)
	var total: float = st.score + tb + sb
	var new_best: bool = Records.save_record(String(_level["id"]), {"score": total, "stars": stars, "time": st.time})
	var next: Callable = walk_sequel()
	var saved: Variant = saved_coins()
	var result: LevelEndScene.LevelResult = LevelEndScene.LevelResult.new()
	result.stats = st
	result.health = health
	result.stars = stars
	result.time_bonus = tb
	result.star_bonus = sb
	result.total = total
	result.new_best = new_best
	result.coins_total = null if saved == null else float(saved) + st.coins
	result.has_next = next.is_valid()
	result.next_label = "CONTINUE"
	scene.set_controls_enabled(false)
	# Reading the score: intro music.
	game.audio.play_track("intro")
	# RETRY and TITLE ask first (NO selected): the run's coins go to the story only by CONTINUE.
	var retry_ask: ConfirmOver.Question = RETRY_DONE_ALONE if saved == null else RETRY_DONE
	var quit_ask: ConfirmOver.Question = QUIT_DONE_ALONE if saved == null else QUIT_DONE
	var g: Game = game
	var held: Dictionary = {"end": null, "sv": null}
	var ask: Callable = func(question: ConfirmOver.Question, yes: Callable) -> void:
		var e: LevelEndScene = (held["end"] as WeakRef).get_ref() as LevelEndScene
		if e != null:
			ConfirmOver.confirm_over(g, e, question, yes)
	var end: LevelEndScene = LevelEndScene.new(game, _level, result, {
		"next": func() -> void:
			if next.is_valid():
				next.call(st),
		"retry": func() -> void: ask.call(retry_ask, restart),
		"quit": func() -> void: ask.call(quit_ask, quit_to_title),
	})
	held["end"] = weakref(end)
	end.on_star = func(k: float) -> void: g.audio.play("star", {"rate": 1 + k * 0.12})
	# "You've been supervillained" snaps in first, then the score.
	var sv: SupervillainedScene = SupervillainedScene.new(game, func() -> void:
		var snap: SupervillainedScene = (held["sv"] as WeakRef).get_ref() as SupervillainedScene
		if snap != null:
			g.scenes.remove(snap)
		g.scenes.push(end))
	held["sv"] = weakref(sv)
	game.scenes.push(sv)


func _game_over(scene: GameScene) -> void:
	scene.set_controls_enabled(false)
	# RETRY and QUIT TO TITLE ask first (NO selected); Back and Escape say no.
	var g: Game = game
	var held: Dictionary = {"over": null}
	var ask: Callable = func(question: ConfirmOver.Question, yes: Callable) -> void:
		var o: GameOverScene = (held["over"] as WeakRef).get_ref() as GameOverScene
		if o != null:
			ConfirmOver.confirm_over(g, o, question, yes)
	var over: GameOverScene = GameOverScene.new(game, scene.rules.stats, {
		"retry": func() -> void: ask.call(RETRY_OVER, restart),
		"quit": func() -> void: ask.call(QUIT_OVER, quit_to_title),
	})
	held["over"] = weakref(over)
	game.scenes.push(over)


func _new_game_scene() -> GameScene:
	# A new run (title, retry, restart) never inherits the previous run's siren.
	game.audio.stop_all_loops()
	var scene: GameScene = GameScene.new(game, _level)
	GreenZoneAudio.bind_game_audio(scene.events, game.audio)
	scene.hooks.on_menu = pause
	scene.hooks.on_complete = _level_complete
	scene.hooks.on_game_over = _game_over
	_game_scene = scene
	return scene


func _pop_overlays() -> void:
	while game.scenes.top != null and game.scenes.top != _game_scene:
		game.scenes.pop()
