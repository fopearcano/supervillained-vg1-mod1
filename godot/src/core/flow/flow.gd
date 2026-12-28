## Port of src/core/flow/flow.ts
## One game. Title (NEW GAME / CONTINUE / COUCH / OPTIONS / GLOSSARY / QUIT) → the story, whose
## first scene (1.0) is the Green Zone walk: Briefing → Game ⇄ Pause → Level End (CONTINUE into
## 1.1) / Game Over; or the pause's SKIP SCENE (a development aid, DEV.SKIP_SCENE) straight into
## 1.1. The walk and its screens are WalkFlow's (shared with the Green Zone test edition,
## GreenZoneFlow); this adds the story to them.
##
## (`class_name Flow`. The TS's `toStory`, `newGame`, `skipWalk` are `_to_story`, `_new_game`, `_skip_walk`; `storyDone`
## is `_story_done`, a Callable (empty: the TS null). `toTitle`'s arrow function of rows is the bound method `_title_rows`
## (WalkFlow.show_title calls it once the backdrop is built); the StoryFlow's `backToTitle` is the bound method
## `_glitch_to_title` and its `playGreenZone` the bound method `play_green_zone` (a bound-method Callable holds no
## reference: the StoryFlow the flow holds keeps none back).
## Godot-only: `open_debug`, the DEBUG menu over the title (README D13: a finger held on the logo for two seconds, or F2:
## automation/debug_gate.gd, debug builds only).)
class_name Flow
extends WalkFlow

## The walk's pause asks before this (confirmOver).
static var SKIP_WALK: ConfirmOver.Question = ConfirmOver.Question.new("SKIP SCENE?",
	"THE WALK ENDS HERE, WITHOUT A SCORE, AND THE STORY GOES ON.")

var story: StoryFlow
## While the walk is played as the story's 1.0: called when he reaches the exit (empty: none).
var _story_done: Callable = Callable()


func _init(p_game: Game) -> void:
	super(p_game)
	story = StoryFlow.new(p_game, _glitch_to_title, play_green_zone)


## The StoryFlow's `backToTitle` (the TS's `() => this.glitch(() => this.toTitle())`).
func _glitch_to_title() -> void:
	glitch(to_title)


## Title card over the (blurred, frozen) Green Zone.
func to_title() -> void:
	_story_done = Callable()
	show_title(_title_rows)


## The rows `toTitle` gives (the TS's arrow function, called once the backdrop is built).
func _title_rows() -> Dictionary:
	var label: Variant = null
	if story.has_progress():
		var next: Variant = story.next_label()
		label = next if next != null else "THE STORY IS FINISHED: REPLAY ANY LEVEL"
	return {
		"new_game": _new_game,
		# No saved story yet: CONTINUE starts it from the beginning.
		"cont": _continue,
		"couch": _open_couch,
		"glossary": _open_glossary,
		"continue_label": label,
	}


## The title's CONTINUE (the TS's arrow: the story's continueGame, or newGame when nothing is saved).
func _continue() -> void:
	_to_story(_continue_or_begin)


func _continue_or_begin() -> void:
	if story.has_progress():
		story.continue_game()
	else:
		story.new_game()


## The title's COUCH.
func _open_couch() -> void:
	game.audio.play("click")
	var g: Game = game
	game.scenes.push(CouchScene.new(game, func() -> void: g.scenes.pop()))


## The title's GLOSSARY.
func _open_glossary() -> void:
	game.audio.play("click")
	var g: Game = game
	game.scenes.push(GlossaryScene.new(game, func() -> void: g.scenes.pop()))


## Into the story (from the title, or from the walk played as its 1.0) at the glitch's midpoint.
## The story replaces the whole stack there or at a glitch of its own, the walk's scene with it:
## the flow lets go of that scene first (releaseWalk).
func _to_story(run: Callable) -> void:
	glitch(func() -> void:
		release_walk()
		run.call())


## NEW GAME: over a saved story, ask first.
func _new_game() -> void:
	if not story.has_progress():
		_start_new_game()
		return
	over_title(ConfirmScene.new(game, "NEW GAME?", "THE SAVED STORY WILL BE LOST.", {
		"yes": _start_new_game,
		"no": close_over_title,
	}))


## NEW GAME's `start` (the TS's local arrow).
func _start_new_game() -> void:
	_to_story(story.new_game)


## OPTIONS adds the story's DIFFICULTY, TEXT speed, LEVELS (REPLAY) and the WONDERS BOOK.
func more_options() -> Dictionary:
	var g: Game = game
	var s: StoryFlow = story
	return StoryOptions.story_options({
		"cycle_difficulty": func() -> void: g.set_difficulty(Settings.next_difficulty(g.difficulty)),
		"difficulty": func() -> String: return g.difficulty,
		"cycle_text_speed": func() -> void:
			g.update_settings(func(st: Settings) -> void: st.text_speed = Settings.next_text_speed(st.text_speed)),
		"text_speed": func() -> String: return g.settings.text_speed.to_upper(),
		"levels": _open_levels,
		"book": func() -> void: g.scenes.push(BookScene.new(g, s.state, func() -> void: g.scenes.pop())),
	})


## OPTIONS > LEVELS (REPLAY): the story's menu.
func _open_levels() -> void:
	_to_story(story.open_menu)


## The story's 1.0: the Green Zone walk, then `done` (into 1.1).
func play_green_zone(level_number: float, done: Callable) -> void:
	_story_done = done
	play_with_briefing(level_number)


## SKIP SCENE only when the walk is the story's 1.0 (not `?skip=game`). A development aid the
## owner removes for the final release: DEV.SKIP_SCENE (config/dev.ts).
func skip_scene() -> AskedRow:
	return AskedRow.new(SKIP_WALK, _skip_walk) if Config.DEV.SKIP_SCENE and _story_done.is_valid() else null


## SKIP SCENE (a development aid, DEV.SKIP_SCENE): the walk ends as the story's 1.0 the way
## reaching the exit does (its coins and time go to the story, 1.0 is complete, on into 1.1),
## without the level end's score and without a record.
func _skip_walk() -> void:
	var scene: GameScene = current
	var done: Callable = _story_done
	if scene == null or not done.is_valid():
		return
	_story_done = Callable()
	game.audio.stop_all_loops()
	story.add_walk(scene.rules.stats.coins, scene.rules.stats.time)
	game.audio.play("click")
	_to_story(done)


## At the exit of the story's 1.0, Level End's CONTINUE: the run's coins and time go to the story, on into 1.1.
func walk_sequel() -> Callable:
	var done: Callable = _story_done
	if not done.is_valid():
		return Callable()
	return func(st: Scoring.LevelStats) -> void:
		_story_done = Callable()
		story.add_walk(st.coins, st.time)
		_to_story(done)


## Level End shows the story's coins beside the run's; null in a replay of 1.0, which adds none (StoryFlow.add_walk): the
## run's alone, as in the edition.
func saved_coins() -> Variant:
	return null if story.replaying else float(story.state["coins"])


## CONTROLS shows every control: the knight's SWORD and SHIELD and the switcher come with the story.
func controls_scope() -> String:
	return "story"


## Called when the app goes to the background: the story's menu, or the walk's pause.
func auto_pause() -> void:
	var s: StoryScene = story.active
	if s != null:
		s.request_menu()
		return
	super.auto_pause()


## Godot-only (README D13): the DEBUG menu over the title, its rows hidden underneath (WalkFlow.overTitle); its Back
## closes it. Nothing unless the title is on top (a menu over it has the input).
func open_debug() -> void:
	if not game.scenes.top is TitleScene:
		return
	over_title(DebugMenuScene.new(game, self))
