## Port of src/core/flow/greenZoneFlow.ts
## The Green Zone test edition (main_green_zone.gd: the presets "Web Green Zone" and "Android Green Zone", or
## `--edition=greenzone`): the walk alone, without the story. Title (PLAY / OPTIONS / QUIT) → Briefing → Game ⇄ Pause →
## Level End (RETRY, TITLE) / Game Over, as `?skip=game` plays it in the full game: no SKIP SCENE, no CONTINUE into
## 1.1, OPTIONS without the story's rows. Everything else is WalkFlow's, the same as the full game.
class_name GreenZoneFlow
extends WalkFlow


func _init(p_game: Game) -> void:
	super(p_game)


## Title card over the (blurred, frozen) Green Zone: PLAY, OPTIONS, QUIT and the test tag.
func to_title() -> void:
	show_title(_title_rows)


## The rows `toTitle` gives (the TS's arrow function).
func _title_rows() -> Dictionary:
	return {
		"play": func() -> void: glitch(func() -> void: play_with_briefing(float(Levels.LEVELS[0]["number"]))),
		"tag": GreenZoneEdition.EDITION_TAGS,
	}
