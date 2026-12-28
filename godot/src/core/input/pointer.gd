## Port of src/core/input/pointer.ts
## Mouse and multi-touch: a press goes to the first enabled button under it (in the order of
## `buttons`), else to the gesture zone, else to the joystick zone (the floating joystick), else it
## may become a tap.
##
## The DOM PointerEvents are explicit parameters here: `on_pointer_down(id, pointer_type, cx, cy, at)`,
## `on_pointer_move(id, cx, cy, at)`, `on_pointer_up(id, at, cancelled)`, where `id` is the TS `pointerId`, `cx, cy`
## its `clientX, clientY` (window px, mapped by `to_logical`) and `at` its `timeStamp / 1000` (seconds, event clock).
## SvInput.handle_event makes them from Godot's touch and mouse events. (The TS's preventDefault and setPointerCapture
## have no Godot twin: no page to scroll, and Godot keeps sending a held mouse's motion.)
##
## What the pointer device reads and drives on SvInput (SvInput satisfies it): the TS interface PointerHost, duck-typed:
## any Object with `using_touch: bool` (set once a finger or a stylus is seen), `buttons` (a Dictionary id ->
## InputTypes.VirtualButton; its insertion order is the hit priority), `joystick: InputTypes.JoystickState`,
## `joystick_zone: InputTypes.Zone`, `joystick_enabled: bool`, `gesture_zone: InputTypes.Zone`,
## `gestures_enabled: bool` (the zones the scene's touch layout sets, the joystick state the views read), and the
## action queue, the gestures, the RUN latch and the taps: `trigger(action)`, `press_run_button()` (the RUN button went
## down), `fire_gesture(kind, x, y)`, `push_press(x, y)` (a finger went down on no button, stick or gesture zone: a
## press, the action mini-games act on it), `push_release(x, y)` (that finger came up without much movement: a tap,
## menus, dialogue, the word games pick on it). Held through a WeakRef: SvInput owns its PointerDevice, and a strong
## reference back would be a cycle Godot's reference counting never frees.
class_name PointerDevice
extends RefCounted

## The TS interface PointerTrack.
class PointerTrack extends RefCounted:
	## "button", "joystick", "tap" or "gesture".
	var kind: String
	## "" for the TS undefined.
	var button_id: String
	var start_x: float
	var start_y: float
	var x: float
	var y: float
	## Seconds (event clock) when it went down.
	var start_at: float
	## A gesture pointer that already fired (a swipe, or the second tap of a double tap).
	var fired: bool
	## Godot-only: a "tap" pointer that went down where the joystick is while the joystick was off (a card, a line, a
	## mini-game's end): once the controls are back it takes the joystick as soon as it pushes (resume_held).
	var waits: bool = false

	func _init(p_kind: String, p_button_id: String, p_start_x: float, p_start_y: float, p_x: float, p_y: float,
			p_start_at: float, p_fired: bool = false) -> void:
		kind = p_kind
		button_id = p_button_id
		start_x = p_start_x
		start_y = p_start_y
		x = p_x
		y = p_y
		start_at = p_start_at
		fired = p_fired

## Client px (the window) to logical px: a Callable (cx: float, cy: float) -> SvProjection.Vec2; set by SvInput.attach.
var to_logical: Callable = func(x: float, y: float) -> SvProjection.Vec2: return SvProjection.Vec2.new(x, y)

var _host_ref: WeakRef
## The TS `host` (private).
var _host: Object:
	get:
		return _host_ref.get_ref()
var _pointers: Dictionary[int, PointerTrack] = {}
## The TS `number | null`.
var _joystick_pointer: Variant = null
## The last tap in the gesture zone (for the double tap), event clock.
var _last_tap: Gestures.TapAt = null

func _init(p_host: Object) -> void:
	_host_ref = weakref(p_host)

## Forget the last tap, so the next one cannot complete a double tap (scene changes).
func forget_tap() -> void:
	_last_tap = null

func _in_gesture_zone(x: float, y: float) -> bool:
	var z: InputTypes.Zone = _host.gesture_zone
	return _host.gestures_enabled and x >= z.x and x <= z.x + z.w and y >= z.y and y <= z.y + z.h

func on_pointer_down(id: int, pointer_type: String, cx: float, cy: float, at: float) -> void:
	# A stylus on a phone plays with the on-screen buttons too: touch hints for it as well.
	if pointer_type == "touch" or pointer_type == "pen":
		_host.using_touch = true
	# Godot-only: this finger is already down (its release was never heard): the old press is let go of first, or the
	# joystick would stay with it for good, deaf to every new thumb.
	if _pointers.has(id):
		on_pointer_up(id, at, true)
	var p: SvProjection.Vec2 = to_logical.call(cx, cy)
	for b: InputTypes.VirtualButton in _host.buttons.values():
		if not b.enabled:
			continue
		if JsMath.hypot(p.x - b.x, p.y - b.y) <= b.r:
			b.pressed = true
			# Toggle mode: a tap on RUN switches running on or off; hold mode: held (run_held). (No RUN button in the stick
			# mode.)
			if b.action == "run":
				_host.press_run_button()
			_host.trigger(b.action)
			_pointers[id] = PointerTrack.new("button", b.id, p.x, p.y, p.x, p.y, at)
			return
	# Right-hand side, over the buttons: gestures (the second tap of a double tap fires on press).
	if _in_gesture_zone(p.x, p.y):
		var second: bool = Gestures.is_double_tap(_last_tap, p.x, p.y, at)
		if second:
			_last_tap = null
			_host.fire_gesture("doubleTap", p.x, p.y)
		_pointers[id] = PointerTrack.new("gesture", "", p.x, p.y, p.x, p.y, at, second)
		return
	var z: InputTypes.Zone = _host.joystick_zone
	var on_stick: bool = p.x >= z.x and p.x <= z.x + z.w and p.y >= z.y and p.y <= z.y + z.h
	if _host.joystick_enabled and _joystick_pointer == null and on_stick:
		_joystick_pointer = id
		_nobody_waits()
		var j: InputTypes.JoystickState = _host.joystick
		j.active = true
		j.base_x = p.x
		j.base_y = p.y
		j.knob_x = p.x
		j.knob_y = p.y
		_pointers[id] = PointerTrack.new("joystick", "", p.x, p.y, p.x, p.y, at)
		return
	var tap: PointerTrack = PointerTrack.new("tap", "", p.x, p.y, p.x, p.y, at)
	tap.waits = on_stick and not _host.joystick_enabled
	_pointers[id] = tap
	_host.push_press(p.x, p.y)

func on_pointer_move(id: int, cx: float, cy: float, at: float) -> void:
	var t: PointerTrack = _pointers.get(id)
	if t == null:
		return
	var p: SvProjection.Vec2 = to_logical.call(cx, cy)
	t.x = p.x
	t.y = p.y
	if t.kind == "gesture" and not t.fired:
		# A swipe fires as soon as it is one (no waiting for the finger to lift).
		var swipe: String = Gestures.classify_swipe(p.x - t.start_x, p.y - t.start_y, at - t.start_at)
		if swipe != "":
			t.fired = true
			_last_tap = null
			_host.fire_gesture(swipe, t.start_x, t.start_y)
		return
	if t.kind == "joystick":
		_push_to(p.x, p.y)

## The joystick's knob under the thumb.
func _push_to(x: float, y: float) -> void:
	var j: InputTypes.JoystickState = _host.joystick
	j.knob_x = x
	j.knob_y = y
	# The base follows the thumb when dragged beyond the radius.
	var dx: float = j.knob_x - j.base_x
	var dy: float = j.knob_y - j.base_y
	var length: float = JsMath.hypot(dx, dy)  # `len` in the TS: a GDScript global
	var R: float = Config.INPUT.JOYSTICK_RADIUS
	if length > R:
		j.base_x = j.knob_x - (dx / length) * R
		j.base_y = j.knob_y - (dy / length) * R

func on_pointer_up(id: int, at: float, cancelled: bool) -> void:
	var t: PointerTrack = _pointers.get(id)
	if t == null:
		return
	_pointers.erase(id)
	if t.kind == "button" and t.button_id != "":
		var b: InputTypes.VirtualButton = _host.buttons.get(t.button_id)
		if b != null:
			b.pressed = false
	elif t.kind == "joystick":
		_joystick_pointer = null
		_host.joystick.active = false
	elif t.kind == "gesture":
		if cancelled or t.fired:
			return
		if JsMath.hypot(t.x - t.start_x, t.y - t.start_y) <= Config.INPUT.TAP_SLOP:
			# A plain tap: still a tap (dialogue, menus), and maybe the first of a double tap.
			_host.push_release(t.x, t.y)
			_last_tap = Gestures.TapAt.new(t.x, t.y, at) if at - t.start_at <= Config.INPUT.TAP_MAX_TIME else null
	elif not cancelled and JsMath.hypot(t.x - t.start_x, t.y - t.start_y) <= Config.INPUT.TAP_SLOP:
		_host.push_release(t.x, t.y)

## A thumb still held on the joystick after the joystick was switched off (a card or a line cut
## in, then the walk handed the controls back): it drives again at once. The base and the knob
## kept following the thumb meanwhile (on_pointer_move), so the push carries on where it is.
## Godot-only: so does a thumb that went down there meanwhile (`waits`), from the place where it went down, as soon as it
## pushes past the dead zone: the TS left it a tap until it lifted, and he stood still however far it pushed. (One that only
## rests takes nothing: upright the joystick's side reaches past the middle, where the other thumb taps the lines away, and
## the thumb that comes down to walk must find the joystick free.)
func resume_held() -> void:
	if not _host.joystick_enabled:
		return
	for id: int in _pointers:
		var t: PointerTrack = _pointers[id]
		var pushed: float = JsMath.hypot(t.x - t.start_x, t.y - t.start_y) / Config.INPUT.JOYSTICK_RADIUS
		if _joystick_pointer == null and t.waits and pushed >= Config.INPUT.JOYSTICK_DEADZONE:
			t.kind = "joystick"
			_joystick_pointer = id
			var j: InputTypes.JoystickState = _host.joystick
			j.base_x = t.start_x
			j.base_y = t.start_y
			_push_to(t.x, t.y)
	if _joystick_pointer != null:
		_nobody_waits()
		_host.joystick.active = true

## A thumb has the joystick: the fingers that rested on its side stay taps until they lift.
func _nobody_waits() -> void:
	for t: PointerTrack in _pointers.values():
		t.waits = false

## Godot-only: the twin of resume_held for the buttons: a finger still held on RUN (RUN: HOLD) or on the round button (a
## shield up) when the controls went off holds it again once they are back. Nothing is triggered again.
func resume_buttons() -> void:
	for t: PointerTrack in _pointers.values():
		if t.kind != "button":
			continue
		var b: InputTypes.VirtualButton = _host.buttons.get(t.button_id)
		if b != null and b.enabled:
			b.pressed = true

## Every pointer lifted (the window lost the focus): the joystick off, no button pressed.
func release() -> void:
	_pointers.clear()
	_last_tap = null
	_joystick_pointer = null
	_host.joystick.active = false
	for b: InputTypes.VirtualButton in _host.buttons.values():
		b.pressed = false

## The joystick's movement vector into `move` (dead zone remapped); false (and `move` untouched) when it is not active.
static func joystick_vector(joystick: InputTypes.JoystickState, move: SvProjection.Vec2) -> bool:
	if joystick.active:
		var dx: float = joystick.knob_x - joystick.base_x
		var dy: float = joystick.knob_y - joystick.base_y
		var length: float = JsMath.hypot(dx, dy)  # `len` in the TS: a GDScript global
		var mag: float = JsMath.min(1.0, length / Config.INPUT.JOYSTICK_RADIUS)
		mag = (0.0 if mag < Config.INPUT.JOYSTICK_DEADZONE
			else (mag - Config.INPUT.JOYSTICK_DEADZONE) / (1.0 - Config.INPUT.JOYSTICK_DEADZONE))
		move.x = (dx / length) * mag if length > 0.0 else 0.0
		move.y = (dy / length) * mag if length > 0.0 else 0.0
		return true
	return false

## How far the thumb pushes the joystick, as a fraction of its radius (0..1, before the dead zone):
## the RUN mode PUSH STICK runs from INPUT.STICK_RUN_AT. 0 when it is not active. Pure (tested).
static func joystick_push(joystick: InputTypes.JoystickState) -> float:
	if not joystick.active:
		return 0.0
	return JsMath.min(1.0, JsMath.hypot(joystick.knob_x - joystick.base_x, joystick.knob_y - joystick.base_y)
		/ Config.INPUT.JOYSTICK_RADIUS)
