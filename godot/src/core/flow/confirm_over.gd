## Port of src/core/flow/confirmOver.ts
## What the walk's pause, its Level End and its Game Over ask before their RESTART, QUIT TO TITLE or RETRY.
##
## (`class_name ConfirmOver`: the module's function `confirmOver` is the static `ConfirmOver.confirm_over`; the TS
## interface `Question` is the inner class `ConfirmOver.Question`. The question's NO holds the question itself through
## a weakref: a strong hold would be a cycle (the scene, its actions, the Callable) Godot never frees.)
class_name ConfirmOver
extends RefCounted


## What a pause menu asks before one of its actions: the heading and one line on what happens.
class Question extends RefCounted:
	var title: String
	var text: String

	func _init(p_title: String, p_text: String) -> void:
		title = p_title
		text = p_text


## Asks before a menu's RESTART, RESTART SCENE, SKIP SCENE, QUIT TO TITLE or RETRY (the pause
## menus, Level End, Game Over) with the title's yes / no question (ConfirmScene: NO, the safe
## answer, is selected first). The menu is hidden while the
## question is open; NO, Back and Escape close it and show the menu again. YES runs `yes`, which
## changes the scene inside a glitch transition: presses during its first half are dropped
## (Game.step), so a double tap or a second Enter cannot run it twice.
static func confirm_over(game: Game, menu: SvScene, question: Question, yes: Callable) -> void:
	game.audio.play("click")
	menu.root.visible = false
	var held: Dictionary = {"ask": null}
	var ask: ConfirmScene = ConfirmScene.new(game, question.title, question.text, {
		"yes": yes,
		"no": func() -> void:
			var a: ConfirmScene = (held["ask"] as WeakRef).get_ref() as ConfirmScene
			if a != null:
				game.scenes.remove(a)
			menu.root.visible = true,
	})
	held["ask"] = weakref(ask)
	game.scenes.push(ask)
