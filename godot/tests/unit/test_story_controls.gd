extends TestCase
## Port of tests/storyControls.test.ts: StoryControls (godot/src/story/engine/controls.gd) over a stand-in scene, as
## the TS's: what it asks of the touch controls is recorded. Godot-only after them (the TS tests stop at setControls and
## a switcher with one mode): the switcher over several modes (the wrap, the click, the J: notice without the touch
## buttons), set_action_mode's labels and refusals, set_controls(false), and the pause (suspend_controls,
## resume_after_pause keeping the mode), each read off controls.ts. Last, what the game does otherwise than the TS: the mode kept over a card.


## The stand-in's touch controls: `configure`, `set_action_mode` and `set_enabled` recorded (the index only by the
## Godot-only tests).
class FakeTouch extends RefCounted:
	var configured: Array[Dictionary] = []
	var shown: Array[Dictionary] = []
	var indices: Array[float] = []
	var enabled: Array[bool] = []

	func configure(pee: bool, action: String, run: Variant = null, story: Variant = null, knight: Variant = null) -> void:
		configured.push_back({"pee": pee, "action": action, "run": run, "story": story, "knight": knight})

	func set_action_mode(mode: String, label: String, index: float, count: float) -> void:
		shown.push_back({"mode": mode, "label": label, "count": count})
		indices.push_back(index)

	func set_enabled(on: bool) -> void:
		enabled.push_back(on)


class FakeJoystick extends RefCounted:
	var active: bool = false


class FakeInput extends RefCounted:
	var joystick: FakeJoystick = FakeJoystick.new()
	var using_touch: bool = true
	var cleared: int = 0

	func clear_pending() -> void:
		cleared += 1


class FakeAudio extends RefCounted:
	var played: Array[String] = []

	func play(sound: String) -> void:
		played.push_back(sound)


## The HUD's MENU button (suspend_controls and resume_after_pause turn it off and on).
class FakeHud extends RefCounted:
	var menu: Array[bool] = []

	func set_menu_enabled(on: bool) -> void:
		menu.push_back(on)


class FakeGame extends RefCounted:
	var input: FakeInput = FakeInput.new()
	var audio: FakeAudio = FakeAudio.new()


## The TS's `scene` object: `knighted`, `controls`, `game`, `world: null`, `notice` (recorded), and the `hud` the
## Godot-only tests add.
class FakeScene extends RefCounted:
	var knighted: bool
	var controls: FakeTouch = FakeTouch.new()
	var game: FakeGame = FakeGame.new()
	var world: Variant = null
	var hud: FakeHud = FakeHud.new()
	var notices: Array = []

	func _init(p_knighted: bool) -> void:
		knighted = p_knighted

	func notice(text: String, color: String) -> void:
		notices.push_back([text, color])


## A StoryControls over a stand-in (kept in `scenes`: the controls hold it through a weakref).
var _scenes: Array[FakeScene] = []


func _controls_for(knighted: bool) -> StoryControls:
	var scene: FakeScene = FakeScene.new(knighted)
	_scenes.push_back(scene)
	return StoryControls.new(scene)


func _scene_of(sc: StoryControls) -> FakeScene:
	return sc._scene_ref.get_ref()


func test_a_scene_whose_own_action_is_a_bark_has_that_one_mode() -> void:
	var sc: StoryControls = _controls_for(false)
	sc.set_controls(true, "BARK", false, {"own": true})
	check_eq(sc.action_modes, ["scene"] as Array[String])
	check_eq(sc.action_mode, "scene")
	check_eq(_scene_of(sc).controls.shown.back(), {"mode": "scene", "label": "BARK", "count": 1.0})


func test_an_own_action_with_another_name_keeps_bark_as_a_second_mode() -> void:
	var sc: StoryControls = _controls_for(false)
	sc.set_controls(true, "DRINK", true, {"own": true})
	check_eq(sc.action_modes, ["scene", "bark"] as Array[String])
	check_eq(sc.action_mode, "scene")


func test_no_own_action_bark_a_knight_adds_the_sword_and_the_shield() -> void:
	check_eq(_controls_for(false).action_modes, ["bark"] as Array[String])
	var plain: StoryControls = _controls_for(false)
	plain.set_controls(true, "BARK", true, {})
	check_eq(plain.action_modes, ["bark"] as Array[String])
	var knight: StoryControls = _controls_for(true)
	knight.set_controls(true, "BARK", true, {})
	check_eq(knight.action_modes, ["bark", "sword", "shield"] as Array[String])
	knight.set_controls(true, "LOOK", true, {"own": true})
	check_eq(knight.action_modes, ["scene", "bark", "sword", "shield"] as Array[String])
	knight.set_controls(true, "BARK", true, {"own": true})
	check_eq(knight.action_modes, ["scene", "sword", "shield"] as Array[String])


func test_a_fight_starts_on_the_sword_else_on_bark_or_on_the_own_bark() -> void:
	var knight: StoryControls = _controls_for(true)
	knight.set_controls(true, "BARK", true, {"fight": true})
	check_eq(knight.action_mode, "sword")
	var plain: StoryControls = _controls_for(false)
	plain.set_controls(true, "BARK", true, {"fight": true})
	check_eq(plain.action_mode, "bark")
	plain.set_controls(true, "BARK", true, {"fight": true, "own": true})
	check_eq(plain.action_mode, "scene")


func test_tells_the_touch_controls_whether_he_is_a_knight() -> void:
	var plain: StoryControls = _controls_for(false)
	plain.set_controls(true, "BARK", true, {})
	check_eq(_scene_of(plain).controls.configured.back()["knight"], false)
	var knight: StoryControls = _controls_for(true)
	knight.set_controls(true, "BARK", true, {})
	check_eq(_scene_of(knight).controls.configured.back()["knight"], true)


func test_the_switcher_does_nothing_with_one_mode() -> void:
	var sc: StoryControls = _controls_for(false)
	sc.set_controls(true, "BARK", false, {"own": true})
	var shown: Array[Dictionary] = _scene_of(sc).controls.shown
	var before: int = shown.size()
	sc.cycle_action_mode()
	check_eq(sc.action_mode, "scene")
	check_eq(shown.size(), before)


# ------------------------------------------------------------------ Godot-only (read off controls.ts)

func test_the_switcher_cycles_every_mode_and_wraps_with_a_click() -> void:
	var sc: StoryControls = _controls_for(true)
	var scene: FakeScene = _scene_of(sc)
	sc.set_controls(true, "LOOK", true, {"own": true})
	check_eq(sc.action_modes, ["scene", "bark", "sword", "shield"] as Array[String])
	check_eq(scene.controls.shown.back(), {"mode": "scene", "label": "LOOK", "count": 4.0}, "the own action's label")
	var modes: Array = []
	for k: int in 4:
		sc.cycle_action_mode()
		modes.append(sc.action_mode)
	check_eq(modes, ["bark", "sword", "shield", "scene"], "round the modes, back to the first")
	var labels: Array = []
	for e: Dictionary in scene.controls.shown.slice(-4):
		labels.append(e["label"])
	check_eq(labels, ["BARK", "SWORD", "SHIELD", "LOOK"], "each mode's label (the scene's is its action)")
	check_eq(scene.controls.indices.slice(-4), [1.0, 2.0, 3.0, 0.0] as Array[float], "each mode's place")
	check_eq(scene.game.audio.played, ["click", "click", "click", "click"] as Array[String], "a click each time")
	check_eq(scene.notices, [], "the touch buttons show it: no notice")


func test_without_the_touch_buttons_the_switcher_says_the_mode() -> void:
	var sc: StoryControls = _controls_for(true)
	var scene: FakeScene = _scene_of(sc)
	scene.game.input.using_touch = false
	sc.set_controls(true, "VOW", true, {"own": true})
	for k: int in 4:
		sc.cycle_action_mode()
	check_eq(scene.notices, [["J: BARK", "#9ad8ff"], ["J: SWORD", "#9ad8ff"], ["J: SHIELD", "#9ad8ff"], ["J: VOW", "#9ad8ff"]])


func test_a_mode_this_walk_lacks_is_refused() -> void:
	var sc: StoryControls = _controls_for(false)
	var scene: FakeScene = _scene_of(sc)
	sc.set_controls(true, "BARK", true, {})
	var before: int = scene.controls.shown.size()
	sc.set_action_mode("sword")
	sc.set_action_mode("scene")
	check_eq(sc.action_mode, "bark")
	check_eq(scene.controls.shown.size(), before, "nothing shown")


func test_controls_off_let_the_joystick_go() -> void:
	var sc: StoryControls = _controls_for(false)
	var scene: FakeScene = _scene_of(sc)
	sc.set_controls(true, "BARK", true, {})
	scene.game.input.joystick.active = true
	check(sc.controls_wanted and scene.controls.enabled.back(), "on")
	check(scene.game.input.joystick.active, "on: the joystick left as it is")
	sc.set_controls(false, "BARK", true, {})
	check(not sc.controls_wanted and not scene.controls.enabled.back(), "off")
	check(not scene.game.input.joystick.active, "off: the joystick let go")


func test_the_pause_freezes_the_controls_and_gives_back_the_mode_it_had() -> void:
	var sc: StoryControls = _controls_for(false)
	var scene: FakeScene = _scene_of(sc)
	var opts: Dictionary = {"own": true}
	sc.set_controls(true, "DRINK", false, opts)
	sc.cycle_action_mode()
	check_eq(sc.action_mode, "bark")
	scene.game.input.joystick.active = true
	sc.suspend_controls()
	check(scene.controls.enabled.back() == false and not scene.game.input.joystick.active, "frozen")
	check_eq(scene.hud.menu, [false] as Array[bool], "the MENU button off")
	check(sc.controls_wanted, "what the step wanted is kept")
	var configured: int = scene.controls.configured.size()
	sc.resume_after_pause()
	check_eq(scene.game.input.cleared, 1, "the input cleared")
	check_eq(scene.hud.menu, [false, true] as Array[bool], "the MENU button on")
	check_eq(scene.controls.configured.size(), configured + 1, "the controls set again")
	check_eq(scene.controls.configured.back(), {"pee": false, "action": "DRINK", "run": false, "story": true, "knight": false})
	check(scene.controls.enabled.back(), "on again")
	check_eq(sc.action_mode, "bark", "the mode it had (keepMode)")
	check_eq(opts, {"own": true}, "the step's options left as they were")
	check_eq(sc._controls_opts, {"own": true, "keepMode": true}, "the options kept: the step's and keepMode")


func test_after_a_pause_with_the_controls_off_they_stay_off() -> void:
	var sc: StoryControls = _controls_for(false)
	var scene: FakeScene = _scene_of(sc)
	sc.set_controls(false, "BARK", true, {})
	var configured: int = scene.controls.configured.size()
	sc.suspend_controls()
	sc.resume_after_pause()
	check_eq(scene.controls.configured.size(), configured, "not set again")
	check(not sc.controls_wanted and not scene.controls.enabled.back(), "still off")
	check_eq(scene.hud.menu, [false, true] as Array[bool])


func test_keep_mode_gives_way_when_the_mode_is_gone() -> void:
	var sc: StoryControls = _controls_for(false)
	sc.set_controls(true, "LOOK", true, {"own": true})
	sc.cycle_action_mode()
	check_eq(sc.action_mode, "bark")
	sc.set_controls(true, "BARK", true, {"own": true, "keepMode": true})
	check_eq(sc.action_modes, ["scene"] as Array[String])
	check_eq(sc.action_mode, "scene", "no BARK mode left: the first")
	var knight: StoryControls = _controls_for(true)
	knight.set_controls(true, "BARK", true, {"fight": true})
	knight.cycle_action_mode()
	check_eq(knight.action_mode, "shield")
	knight.set_controls(true, "BARK", true, {"fight": true, "keepMode": true})
	check_eq(knight.action_mode, "shield", "kept over the fight's SWORD")


## DECISIONS.md, "The round button keeps the scene's action": a card or a line cuts in (StoryRunner.interrupt: the controls off, no action of
## their own), and the walk that goes on has the mode it had: its own action, or whatever he had switched to.
func test_after_a_card_the_walk_has_the_mode_it_had() -> void:
	var walk: Dictionary = {"own": true, "keepMode": true}
	for knighted: bool in [false, true]:
		var sc: StoryControls = _controls_for(knighted)
		var scene: FakeScene = _scene_of(sc)
		sc.set_controls(true, "LOOK", true, {"own": true})
		var modes: Array[String] = sc.action_modes.duplicate()
		for mode: String in modes:
			check_eq(sc.action_mode, mode)
			sc.set_controls(false, "BARK", true, {})
			check_eq(sc.action_mode, "bark", "%s: no action of its own while the card is up" % mode)
			# A second card in the same step (two things picked up at once) does not make it forget.
			sc.set_controls(false, "BARK", true, {})
			sc.set_controls(true, "LOOK", true, walk)
			check_eq(sc.action_mode, mode, "%s: given back" % mode)
			check_eq(scene.controls.shown.back(), {"mode": mode, "label": "LOOK" if mode == "scene" else mode.to_upper(), "count": float(modes.size())},
				"%s: and shown" % mode)
			sc.cycle_action_mode()


func test_a_fight_goes_on_with_the_weapon_he_held() -> void:
	var knight: StoryControls = _controls_for(true)
	knight.set_controls(true, "BARK", true, {"fight": true})
	knight.set_controls(false, "BARK", true, {})
	knight.set_controls(true, "BARK", true, {"fight": true, "keepMode": true})
	check_eq(knight.action_mode, "sword", "the sword it started on")
	knight.cycle_action_mode()
	knight.set_controls(false, "BARK", true, {})
	knight.set_controls(true, "BARK", true, {"fight": true, "keepMode": true})
	check_eq(knight.action_mode, "shield", "the shield he had switched to")


func test_the_next_walk_starts_on_its_own_first_mode() -> void:
	var sc: StoryControls = _controls_for(true)
	sc.set_controls(true, "LOOK", true, {"own": true})
	sc.set_action_mode("shield")
	sc.set_controls(false, "BARK", true, {})
	sc.set_controls(true, "CALL", true, {"own": true})
	check_eq(sc.action_mode, "scene", "a new walk: its own action, not the last walk's shield")
	check_eq(_scene_of(sc).controls.shown.back()["label"], "CALL")
	# And a card in a walk without his own action gives back a mode that walk has.
	sc.set_controls(false, "BARK", true, {})
	sc.set_controls(true, "BARK", true, {"keepMode": true})
	check_eq(sc.action_mode, "bark", "LOOK is gone: the first mode")
