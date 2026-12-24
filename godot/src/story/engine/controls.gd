## Port of src/story/engine/controls.ts
## What the joystick and the buttons do in the story: on or off, the action button's label and
## modes (the switcher cycles them), and what a step wanted, kept through the pause menu
## (StoryScene delegates to it; the touch buttons themselves are the scene's `controls`).
##
## (The scene is held through a WeakRef (docs/godot-port design note of phase 07, section 4) and read as a Variant: the
## StoryScene, or a stand-in with the members used here (`knighted`, `controls`, `game`, `world`, `notice`, `hud`), as
## tests/storyControls.test.ts gives one. An ActionMode is a String ('scene' | 'bark' | 'sword' | 'shield'). The TS's
## `opts` (`{ own?, fight?, keepMode? }`) is a Dictionary with those keys, a key left out being false. The touch
## controls' `configure({ pee, action, run, story, knight })` is TouchControls.configure(pee, action, run, story,
## knight). The TS's private `controlsAction`, `controlsRun`, `controlsOpts` are `_controls_action`, `_controls_run`,
## `_controls_opts`.)
class_name StoryControls
extends RefCounted

## What the last setControls asked for: on or off (read by the playtest every frame).
var controls_wanted: bool = false
var _controls_action: String = "BARK"
var _controls_run: bool = true
var _controls_opts: Dictionary = {}
## What the action button can do in this walk, and what it does now (the switcher cycles).
var action_modes: Array[String] = ["bark"]
var action_mode: String = "bark"
## The mode it had when the controls were last on: what `keepMode` gives back after a card or a line, which turns them off
## with no action of their own (so BARK) for as long as it is up.
var _kept_mode: String = "bark"
var _scene_ref: WeakRef


func _init(p_scene: Object) -> void:
	_scene_ref = weakref(p_scene)


## The scene (or the test's stand-in).
var _scene: Variant:
	get:
		return _scene_ref.get_ref()


## Lets the joystick / action button (and RUN, unless walking pace only) drive Zampanò.
## `own`: the scene has its own action (LOOK, VOW...), first among the action button's modes;
## an own action labelled BARK (1.1's bucket, 2.1's helm) is the only bark: no second BARK mode.
## `fight`: start on the SWORD (knights) or BARK. `keepMode`: the mode it had when the controls were last on, if this walk has it.
func set_controls(on: bool, action: String, run: bool, opts: Dictionary) -> void:
	if controls_wanted:
		_kept_mode = action_mode
	controls_wanted = on
	_controls_action = action
	_controls_run = run
	_controls_opts = opts
	var scene: Variant = _scene
	var knighted: bool = scene.knighted
	scene.controls.configure(false, action, run, true, knighted)
	var own: bool = StoryControls._flag(opts, "own")
	var own_bark: bool = own and action == "BARK"
	var modes: Array[String] = []
	if own or action != "BARK":
		modes.push_back("scene")
	if not own_bark:
		modes.push_back("bark")
	if knighted:
		modes.push_back("sword")
		modes.push_back("shield")
	action_modes = modes
	var keep: bool = StoryControls._flag(opts, "keepMode") and modes.has(_kept_mode)
	var fight_mode: String = "sword" if knighted else ("scene" if own_bark else "bark")
	set_action_mode(_kept_mode if keep else (fight_mode if StoryControls._flag(opts, "fight") else modes[0]))
	scene.controls.set_enabled(on)
	if not on:
		scene.game.input.joystick.active = false
		if scene.world != null:
			scene.world.player.set_intent(0, 0)


func set_action_mode(mode: String) -> void:
	if not action_modes.has(mode):
		return
	action_mode = mode
	var label: String = _controls_action if mode == "scene" else ("BARK" if mode == "bark" else ("SWORD" if mode == "sword" else "SHIELD"))
	_scene.controls.set_action_mode(mode, label, float(action_modes.find(mode)), float(action_modes.size()))


## The switcher (button, Q / Tab, or a gesture): the action button's next mode.
func cycle_action_mode() -> void:
	var m: Array[String] = action_modes
	if m.size() < 2:
		return
	set_action_mode(m[(m.find(action_mode) + 1) % m.size()])
	var scene: Variant = _scene
	scene.game.audio.play("click")
	# Without the touch buttons on screen, say it.
	if not scene.game.input.using_touch:
		var label: String = _controls_action if action_mode == "scene" else action_mode.to_upper()
		scene.notice("J: %s" % label, "#9ad8ff")


## Pause menu opened: freeze input without forgetting what the step wanted.
func suspend_controls() -> void:
	var scene: Variant = _scene
	scene.controls.set_enabled(false)
	scene.game.input.joystick.active = false
	if scene.world != null:
		scene.world.player.set_intent(0, 0)
	scene.hud.set_menu_enabled(false)


func resume_after_pause() -> void:
	var scene: Variant = _scene
	scene.game.input.clear_pending()
	scene.hud.set_menu_enabled(true)
	if controls_wanted:
		var opts: Dictionary = _controls_opts.duplicate()
		opts["keepMode"] = true
		set_controls(true, _controls_action, _controls_run, opts)


## The TS `!!opts[key]` of a `{ own?, fight?, keepMode? }` (booleans; a key left out is false).
static func _flag(opts: Dictionary, key: String) -> bool:
	var v: Variant = opts.get(key)
	return v != null and bool(v)
