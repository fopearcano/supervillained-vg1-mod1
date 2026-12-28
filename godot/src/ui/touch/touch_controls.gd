## Port of src/ui/touch/touchControls.ts
## Floating virtual joystick + PEE / action / RUN buttons, with the pee-charge droplets and the
## energy ring around RUN (held, or switched on, to run; dimmed while Zampanò is tired). With
## CONTROLS > RUN: PUSH STICK there is no RUN button: a full push of the joystick runs, and the
## energy ring goes around the joystick (its knob lit green while he runs). In the story: the
## action button's mode switcher, and the right-hand gesture hints with a streak where a gesture
## was made. The layout is mirrored for the left hand (CONTROLS).
##
## The interface ButtonLayout is the inner class `TouchControls.ButtonLayout`: its optional `switchX`, `switchY`,
## `switchR` left out (the TS undefined) are NAN (`is_nan` stands for `=== undefined`, and `x ?? y` is
## `y if is_nan(x) else x`); `{ ...given }` is `given.copy()`. The type ActionMode is a String ("scene", "bark",
## "sword", "shield"), a GestureAction a String with "" for the TS null. configure's `opts` are parameters:
## `configure(pee, action, run, story, knight)`, the optional ones null when left out (the TS undefined). The TS `root`
## getter returns the controls themselves; `root.visible` is the node's `visible`, a container's `alpha` its
## `modulate.a`.
## Renamed (GDScript names): `setLayout`, `setEnabled`, `setActionMode`, `setPeeCharges` (its `max` is `max_count`:
## GDScript's `max`), `setEnergy`, `setBarkReady`, `streakText`, `hintWords` are `set_layout`, `set_enabled`,
## `set_action_mode`, `set_pee_charges`, `set_energy`, `set_bark_ready`, `streak_text`, `hint_words`; the private
## `input` is `_sv_input` (Node has `_input`), `joy`, `peeBtn`, `barkBtn`, `runBtn`, `switchBtn`, `hints`, `streak`,
## `layout`, `given`, `view`, `mirrored`, `charges`, `maxCharges`, `regenFrac`, `barkReady`, `peeVisible`, `runAllowed`,
## `runModeShown` ("" for its null: a RUN mode is never empty), `energy`, `canRun`, `mode`, `modeIndex`, `modeCount`,
## `storyExtras`, `knight`, `usable` (a method, passed as a Callable), `runShown`, `applyRun`, `switchShown`, `applyMode`,
## `redrawButtons`, `lastPressed`, `touchDevice`, `ghostAt`, `updateHints` are `_joy`, `_pee_btn`, `_bark_btn`,
## `_run_btn`, `_switch_btn`, `_hints`, `_streak`, `_layout`, `_given`, `_view`, `_mirrored`, `_charges`,
## `_max_charges`, `_regen_frac`, `_bark_ready`, `_pee_visible`, `_run_allowed`, `_run_mode_shown`, `_energy`,
## `_can_run`, `_mode`, `_mode_index`, `_mode_count`, `_story_extras`, `_knight`, `_usable`, `_run_shown`, `_apply_run`,
## `_switch_shown`, `_apply_mode`, `_redraw_buttons`, `_last_pressed`, `_touch_device`, `_ghost_at`, `_update_hints`;
## the module's `MODE_STYLE` is `_MODE_STYLE`; updateHints' `show` is `show_hints` (CanvasItem has `show`). The touch
## device (the TS `matchMedia('(pointer: coarse)')`) is `Display.touch_screen()`. Godot-only: `_pressed_of` (the TS
## `input.buttons.get(id)?.pressed ?? false`).
class_name TouchControls
extends Node2D

## Button positions for the right hand (TouchControls mirrors them for the left hand).
class ButtonLayout extends RefCounted:
	var pee_x: float
	var pee_y: float
	var pee_r: float
	var bark_x: float
	var bark_y: float
	var bark_r: float
	var run_x: float
	var run_y: float
	var run_r: float
	## The action button's mode switcher (story walks); NAN: left out (the TS undefined).
	var switch_x: float = NAN
	var switch_y: float = NAN
	var switch_r: float = NAN

	func _init(p_pee_x: float = 0.0, p_pee_y: float = 0.0, p_pee_r: float = 0.0, p_bark_x: float = 0.0,
			p_bark_y: float = 0.0, p_bark_r: float = 0.0, p_run_x: float = 0.0, p_run_y: float = 0.0, p_run_r: float = 0.0,
			p_switch_x: float = NAN, p_switch_y: float = NAN, p_switch_r: float = NAN) -> void:
		pee_x = p_pee_x
		pee_y = p_pee_y
		pee_r = p_pee_r
		bark_x = p_bark_x
		bark_y = p_bark_y
		bark_r = p_bark_r
		run_x = p_run_x
		run_y = p_run_y
		run_r = p_run_r
		switch_x = p_switch_x
		switch_y = p_switch_y
		switch_r = p_switch_r

	## `{ ...this }`.
	func copy() -> ButtonLayout:
		return ButtonLayout.new(pee_x, pee_y, pee_r, bark_x, bark_y, bark_r, run_x, run_y, run_r, switch_x, switch_y,
			switch_r)

## What the round action button does now: the scene's own action (LOOK, VOW, CALL...), BARK, or,
## once he is a knight, the SWORD or the SHIELD. The switcher button (or Q / Tab, or a gesture)
## cycles through the modes the scene allows. (The TS type ActionMode: a String.)

const _MODE_STYLE: Dictionary[String, Dictionary] = {
	"scene": {"ring": 0x3ff0ff, "ring2": 0xb040ff, "text": "#3ff0ff"},
	"bark": {"ring": 0x3ff0ff, "ring2": 0xb040ff, "text": "#3ff0ff"},
	"sword": {"ring": 0xe8f0ff, "ring2": 0xff3b3b, "text": "#e8f0ff"},
	"shield": {"ring": 0xffc23a, "ring2": 0x3050c0, "text": "#ffc23a"},
}

## It is its own root (callers read `.root`).
var root: TouchControls:
	get:
		return self
var _joy: TouchButtons.Joystick = TouchButtons.Joystick.new()
var _pee_btn: TouchButtons.TouchButton = TouchButtons.TouchButton.new("pee")
var _bark_btn: TouchButtons.TouchButton = TouchButtons.TouchButton.new("action")
var _run_btn: TouchButtons.TouchButton = TouchButtons.TouchButton.new("run")
var _switch_btn: TouchButtons.TouchButton = TouchButtons.TouchButton.new("switch")
## Gesture hints (over the buttons) and the streak of the last gesture.
var _hints: GestureHints = GestureHints.new()
var _streak: GestureHints.GestureStreak
var _layout: ButtonLayout = ButtonLayout.new(0, 0, 15, 0, 0, 17, 0, 0, 15)
## The layout as given (right hand) and the view it was made for: re-applied when the hand changes.
var _given: ButtonLayout = null
var _view: TouchLayout.TouchView = TouchLayout.TouchView.new(216, 400, 60)
var _mirrored: bool = false
var _charges: float = 0.0
var _max_charges: float = Config.BLADDER.MAX_CHARGES
var _regen_frac: float = 0.0
var _bark_ready: float = 1.0
var _pee_visible: bool = true
## Running is allowed here (not a walking-pace walk): the RUN button, or the joystick's run cue.
var _run_allowed: bool = true
## The RUN mode the button's visibility was last set for (CONTROLS can change it mid-walk); "" for the TS null.
var _run_mode_shown: String = ""
var _energy: float = 1.0
var _can_run: bool = true
var _mode: String = "bark"
var _mode_index: float = 0.0
var _mode_count: float = 1.0
## Show the switcher and the gesture hints (story walks), not the Green Zone.
var _story_extras: bool = false
## He is a knight (armour and arms): the SWORD and SHIELD gestures do something.
var _knight: bool = false
var _sv_input: SvInput

## Whether a gesture's action does something now: hints and streaks only for those.
func _usable(a: String) -> bool:
	return (a != "" and ((a != "strike" and a != "guard") or _knight) and (a != "switch" or _switch_shown)
		and (a != "runToggle" or _run_shown))

func _init(p_input: SvInput) -> void:
	_sv_input = p_input
	# Input keeps the last gesture across scenes: the streak draws only gestures made after these controls.
	_streak = GestureHints.GestureStreak.new(p_input)
	_switch_btn.visible = false
	root.add_child(_joy)
	root.add_child(_hints)
	root.add_child(_pee_btn)
	root.add_child(_bark_btn)
	root.add_child(_run_btn)
	root.add_child(_switch_btn)
	root.add_child(_streak)

## The gesture streak's word: whether it shows now (read by tests/touchControls.test.ts).
var streak_text: PixelText:
	get:
		return _streak.streak_text

## The gesture hints' words shown now, top to bottom (read by tests/touchControls.test.ts).
var hint_words: Array[String]:
	get:
		if _hints.visible:
			return _hints.words
		var none: Array[String] = []
		return none

## Places the buttons (given for the right hand; mirrored for the left), the joystick zone
## (the thumb side, below `top`) and the gesture zone (the button side, below `top`): see
## touch_layout.gd, which also gives the scenes their layouts, upright and sideways.
func set_layout(given: ButtonLayout, view: TouchLayout.TouchView) -> void:
	_given = given
	_view = view
	_mirrored = _sv_input.left_handed
	var w: float = view.w
	var h: float = view.h
	var top: float = view.top
	var mirrored: bool = _mirrored
	var mx: Callable = func(x: float) -> float: return w - x if mirrored else x
	var l: ButtonLayout = given.copy()
	l.pee_x = mx.call(given.pee_x)
	l.bark_x = mx.call(given.bark_x)
	l.run_x = mx.call(given.run_x)
	l.switch_x = mx.call(given.bark_x - 36.0 if is_nan(given.switch_x) else given.switch_x)
	l.switch_y = given.bark_y + 10.0 if is_nan(given.switch_y) else given.switch_y
	l.switch_r = 10.0 if is_nan(given.switch_r) else given.switch_r
	_layout = l
	# Upright: the joystick on the thumb's side, the gestures over the rest; sideways: the outer parts (touch_layout.gd).
	var zones: TouchLayout.Zones = TouchLayout.thumb_zones(TouchLayout.TouchView.new(w, h, top), _mirrored)
	_sv_input.joystick_zone = zones.joystick
	_sv_input.gesture_zone = zones.gesture
	_pee_btn.position = Vector2(l.pee_x, l.pee_y)
	_bark_btn.position = Vector2(l.bark_x, l.bark_y)
	_sv_input.set_button("pee", "pee", l.pee_x, l.pee_y, l.pee_r + 4.0, root.visible and _pee_visible)
	_sv_input.set_button("bark", "action", l.bark_x, l.bark_y, l.bark_r + 4.0, root.visible)
	_run_btn.position = Vector2(l.run_x, l.run_y)
	_sv_input.set_button("run", "run", l.run_x, l.run_y, l.run_r + 4.0, root.visible and _run_shown)
	_switch_btn.position = Vector2(l.switch_x, l.switch_y)
	_sv_input.set_button("switch", "switch", l.switch_x, l.switch_y, l.switch_r + 3.0, root.visible and _switch_shown)
	# Charge droplets on an arc above-left of the PEE button (above-right when mirrored).
	_pee_btn.place_drops(l.pee_r, _mirrored)
	_hints.invalidate()
	_redraw_buttons()

## The RUN button is shown: running is allowed here and there is a button to press (not PUSH STICK).
var _run_shown: bool:
	get:
		return _run_allowed and _sv_input.run_mode != "stick"

## Shows or hides the RUN button (and its touch target) for what is allowed and the RUN mode now.
func _apply_run() -> void:
	_run_mode_shown = _sv_input.run_mode
	_run_btn.visible = _run_shown
	var r: InputTypes.VirtualButton = _sv_input.buttons.get("run")
	if r != null:
		r.enabled = _run_shown and root.visible
		if not r.enabled:
			r.pressed = false

## The switcher is shown: story walks with more than one mode, if wanted (CONTROLS).
var _switch_shown: bool:
	get:
		return _story_extras and _mode_count > 1.0 and _sv_input.switcher_wanted

func set_enabled(on: bool) -> void:
	root.visible = on
	for id: String in ["pee", "bark", "run", "switch"]:
		var b: InputTypes.VirtualButton = _sv_input.buttons.get(id)
		if b != null:
			b.enabled = (on and (id != "pee" or _pee_visible) and (id != "run" or _run_shown)
				and (id != "switch" or _switch_shown))
		if b != null and not b.enabled:
			b.pressed = false
	_sv_input.joystick_enabled = on
	_sv_input.gestures_enabled = on
	if on:
		_sv_input.resume_buttons()
	else:
		_sv_input.clear_run_latch()
	_switch_btn.visible = _switch_shown

## Story mode: hide PEE, relabel the action button (BARK / TALK / SERMON / LOOK...), no running
## in walking-pace scenes (RUN hidden, no run cue on the joystick). `knight`: the SWORD and the
## SHIELD are his (their gestures show). `run`, `story`, `knight`: a bool, or null for the TS undefined.
func configure(pee: bool, action: String, run: Variant = null, story: Variant = null, knight: Variant = null) -> void:
	_knight = bool(knight) if knight != null else false
	_pee_visible = pee
	_pee_btn.visible = pee
	_story_extras = bool(story) if story != null else not pee
	var b: InputTypes.VirtualButton = _sv_input.buttons.get("pee")
	if b != null:
		b.enabled = pee and root.visible
	_run_allowed = bool(run) if run != null else true
	_apply_run()
	if not _run_allowed:
		_sv_input.clear_run_latch()
	_mode = "scene"
	_mode_index = 0.0
	_mode_count = 1.0
	_bark_btn.set_caption(action)
	_pee_btn.set_caption("PEE")
	_apply_mode()

## The action button's mode (label, colours, icon) and the switcher's dots (index of count).
func set_action_mode(mode: String, label: String, index: float, count: float) -> void:
	_mode = mode
	_mode_index = index
	_mode_count = count
	_bark_btn.set_caption(label)
	_apply_mode()

func _apply_mode() -> void:
	var st: Dictionary = _MODE_STYLE[_mode]
	_bark_btn.set_caption_color(st["text"])
	_bark_btn.show_icon(_mode == "scene" or _mode == "bark")
	_bark_btn.draw_mode_icon(_mode)
	_switch_btn.visible = _switch_shown
	var sw: InputTypes.VirtualButton = _sv_input.buttons.get("switch")
	if sw != null:
		sw.enabled = root.visible and _switch_shown
	_redraw_buttons()

func set_pee_charges(charges: float, max_count: float, regen_frac: float) -> void:
	if charges == _charges and max_count == _max_charges and absf(regen_frac - _regen_frac) < 0.02:
		return
	_charges = charges
	_max_charges = max_count
	_regen_frac = regen_frac
	_pee_btn.set_drops(charges, max_count)
	_redraw_buttons()

## Energy left (0..1) and whether RUN works now (false while tired).
func set_energy(frac: float, can_run: bool) -> void:
	if absf(frac - _energy) < 0.01 and can_run == _can_run:
		return
	_energy = frac
	_can_run = can_run
	_redraw_buttons()

func set_bark_ready(frac: float) -> void:
	if absf(frac - _bark_ready) < 0.05:
		return
	_bark_ready = frac
	_redraw_buttons()

func _redraw_buttons() -> void:
	var l: ButtonLayout = _layout
	var pressed_pee: bool = TouchControls._pressed_of(_sv_input, "pee")
	var pressed_bark: bool = TouchControls._pressed_of(_sv_input, "bark")
	var pressed_run: bool = TouchControls._pressed_of(_sv_input, "run") or _sv_input.run_on
	var pressed_switch: bool = TouchControls._pressed_of(_sv_input, "switch")
	var st: Dictionary = _MODE_STYLE[_mode]
	var ring: float = st["ring"]
	var ring2: float = st["ring2"]
	_pee_btn.draw_ring(l.pee_r, 0xffe23a, 0xff3b3b, pressed_pee, 1.0 if _charges > 0.0 else 0.35)
	_bark_btn.draw_ring(l.bark_r, ring, ring2, pressed_bark, 0.4 + 0.6 * _bark_ready)
	_run_btn.draw_ring(l.run_r, 0x4dff5a, 0x3ff0ff, pressed_run and _can_run, 1.0 if _can_run else 0.35)
	_run_btn.modulate.a = 1.0 if _can_run else 0.6
	# Energy ring: full circle = full energy; orange while tired (recovering).
	_run_btn.draw_energy(l.run_r, _energy, _can_run)
	_pee_btn.draw_regen(l.pee_r, _charges, _max_charges, _regen_frac)
	# Switcher: two arrows, and one dot per mode (the current one lit).
	var sr: float = 10.0 if is_nan(l.switch_r) else l.switch_r
	_switch_btn.draw_ring(sr, 0xffffff, ring, pressed_switch, 0.9)
	_switch_btn.draw_switcher(ring, _mode_count, _mode_index)

var _last_pressed: String = ""

## A phone or tablet (a coarse pointer), known from the start, before the first touch.
var _touch_device: bool = Display.touch_screen()

## Where the resting joystick shows: on a touch device, while the joystick is enabled.
func _ghost_at() -> SvProjection.Vec2:
	if not (_touch_device or _sv_input.using_touch) or not _sv_input.joystick_enabled:
		return null
	return TouchLayout.ghost_joystick_at(_view.w, _view.h, _mirrored)

## Called once per frame.
func update(dt: float = 1.0 / 60.0) -> void:
	if _given != null and _mirrored != _sv_input.left_handed:
		set_layout(_given, _view)
	if _run_mode_shown != _sv_input.run_mode:
		_apply_run()
	var j: InputTypes.JoystickState = _sv_input.joystick
	# PUSH STICK: the energy ring around the joystick, its knob green while the push runs.
	var stick: bool = _run_allowed and _sv_input.run_mode == "stick"
	_joy.paint(j, TouchButtons.StickRunCue.new(_energy, _can_run, _sv_input.stick_run and _can_run) if stick else null,
		_ghost_at())
	# The TS joins each button's `pressed` ("true", "false", or "" where the button is missing) with "|".
	var parts: PackedStringArray = PackedStringArray()
	for id: String in ["pee", "bark", "run", "switch"]:
		var b: InputTypes.VirtualButton = _sv_input.buttons.get(id)
		parts.append("" if b == null else ("true" if b.pressed else "false"))
	var pressed: String = "|".join(parts) + ("R" if _sv_input.run_on else "")
	if pressed != _last_pressed:
		_last_pressed = pressed
		_redraw_buttons()
	_update_hints()
	_streak.update(dt, _usable)

## Gesture hints over the buttons (touch only, story walks): what each gesture does now.
func _update_hints() -> void:
	var show_hints: bool = _story_extras and _sv_input.using_touch and _sv_input.gestures_enabled
	_hints.visible = show_hints
	if not show_hints:
		return
	_hints.update(_sv_input, _mirrored, TouchLayout.gesture_hints_at(_layout, _sv_input.gesture_zone, _view, _mirrored),
		_usable)

## Godot-only: the TS `input.buttons.get(id)?.pressed ?? false`.
static func _pressed_of(input: SvInput, id: String) -> bool:
	var b: InputTypes.VirtualButton = input.buttons.get(id)
	return b.pressed if b != null else false
