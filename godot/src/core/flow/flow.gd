## Port of src/core/flow/flow.ts
## In progress (docs/godot-port/FILES.md: the walk half in phase 06, the story in phase 09). One game. Title (NEW GAME /
## CONTINUE / COUCH / OPTIONS / GLOSSARY / QUIT) → the story, whose first scene (1.0) is the Green Zone walk:
## Briefing → Game ⇄ Pause → Level End (CONTINUE into 1.1) / Game Over; or the pause's SKIP SCENE (a development aid,
## DEV.SKIP_SCENE) straight into 1.1. The walk and its screens are WalkFlow's (shared with the Green Zone test edition,
## GreenZoneFlow); this adds the story to them.
##
## Phase 06 (the walk half): the title with the full game's rows, OPTIONS with the story's rows (storyOptions: DIFFICULTY,
## TEXT, LEVELS (REPLAY), WONDERS BOOK), CONTROLS' story scope, and `?skip=game` (WalkFlow.play). The story itself
## (StoryFlow, the cards, COUCH, GLOSSARY, the Book) comes in phase 09; until then:
## - NEW GAME, CONTINUE, COUCH and GLOSSARY click and open the DEBUG menu over the title in a debug build (the test
##   APKs and every run from the editor; README D13: its GREEN ZONE row plays the walk, STAGES the stages), and only
##   click in a release build (none is exported before phase 17); CONTINUE's line is the TS's for a game with no saved
##   story (none: `continueLabel` null);
## - LEVELS (REPLAY) and the WONDERS BOOK do nothing;
## - the story's hooks hold no story: `storyDone` is never set (no SKIP SCENE, no CONTINUE: WalkFlow's), and
##   `savedCoins` gives a new campaign's coins, 0 (the TS's `story.state.coins` with no saved story), so Level End shows
##   the story's total beside the run's as the TS's `?skip=game` does on a fresh install;
## - `autoPause` has no story to ask: WalkFlow's.
## Godot-only: `open_debug`, the DEBUG menu over the title (README D13: a finger held on the logo for two seconds, or F2:
## automation/debug_gate.gd, debug builds only).
class_name Flow
extends WalkFlow


func _init(p_game: Game) -> void:
	super(p_game)


## Title card over the (blurred, frozen) Green Zone.
func to_title() -> void:
	show_title(_title_rows)


## The rows `toTitle` gives (the TS's arrow function): the story's, stand-ins until phase 09 (see the header).
func _title_rows() -> Dictionary:
	return {
		"new_game": _story_stand_in,
		# No saved story yet: CONTINUE starts it from the beginning.
		"cont": _story_stand_in,
		"couch": _story_stand_in,
		"glossary": _story_stand_in,
		"continue_label": null,
	}


## Until phase 09: what the story's rows do (see the header).
func _story_stand_in() -> void:
	game.audio.play("click")
	if OS.is_debug_build():
		open_debug()


## OPTIONS adds the story's DIFFICULTY, TEXT speed, LEVELS (REPLAY) and the WONDERS BOOK.
func more_options() -> Dictionary:
	var g: Game = game
	return StoryOptions.story_options({
		"cycle_difficulty": func() -> void: g.set_difficulty(Settings.next_difficulty(g.difficulty)),
		"difficulty": func() -> String: return g.difficulty,
		"cycle_text_speed": func() -> void:
			g.update_settings(func(st: Settings) -> void: st.text_speed = Settings.next_text_speed(st.text_speed)),
		"text_speed": func() -> String: return g.settings.text_speed.to_upper(),
		# The story's menu (phase 09) and the WONDERS BOOK (phase 09): nothing yet.
		"levels": func() -> void: pass,
		"book": func() -> void: pass,
	})


## Level End shows the story's coins beside the run's (a new campaign's 0 until the story: see the header).
func saved_coins() -> Variant:
	return 0.0


## CONTROLS shows every control: the knight's SWORD and SHIELD and the switcher come with the story.
func controls_scope() -> String:
	return "story"


## Godot-only (README D13): the DEBUG menu over the title, its rows hidden underneath (WalkFlow.overTitle); its Back
## closes it. Nothing unless the title is on top (a menu over it has the input).
func open_debug() -> void:
	if not game.scenes.top is TitleScene:
		return
	over_title(DebugMenuScene.new(game, self))
