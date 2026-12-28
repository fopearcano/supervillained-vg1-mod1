## Port of src/core/input/input.ts
## Unified input: keyboard + mouse + multi-touch.
## - Movement is a screen-space vector (x right, y down) with magnitude 0..1.
## - Discrete actions (pee, action, bark, strike, menu, confirm, ...) are queued until consumed.
## - RUN is held, not queued: `run_held` (Shift or K, and as CONTROLS > RUN says: the joystick
##   pushed to its rim, the RUN button held, or RUN latched on by a tap).
##   The shield is held too: `guard_held` (I, or the action button while it is in SHIELD mode).
## - Touch: a floating virtual joystick (appears under the thumb), on-screen buttons, and
##   gestures on the right-hand side over the buttons (swipe up, swipe down, double tap), bound
##   to actions by the CONTROLS settings (`gesture_actions`).
## The devices (`keyboard.gd`, `pointer.gd`) read the events; SvInput owns the queue, the state the
## scenes and the views read, and the automation hooks.
##
## (`class_name SvInput`: Godot owns `Input`. Actions and gestures are Strings (InputTypes); the TS getters `runHeld`,
## `runOn`, `guardHeld`, `actionHeld` are read-only properties. No DOM here: `attach(to_logical, on_canvas)` only sets
## the pointer device's mapping and the canvas's area, and `handle_event(event, now)` is the Godot adapter Game's
## `_input` feeds (the TS listeners attach registered); `release_all()` is public, Game calls it when the window loses
## the focus (the TS window 'blur'). `set_button` takes the TS object literal's fields as parameters.)
class_name SvInput
extends RefCounted

## Automation (story autopilot): replaces keyboard and joystick movement, RUN and the shield. (The TS
## `{ x: number; y: number; run?: boolean; guard?: boolean }`: a missing `run` or `guard` is false.)
class Override extends RefCounted:
	var x: float
	var y: float
	var run: bool
	var guard: bool

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_run: bool = false, p_guard: bool = false) -> void:
		x = p_x
		y = p_y
		run = p_run
		guard = p_guard

var move: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
## `move` came from the joystick (a thumb, analog) at the last update, not from keys or the autopilot.
var move_analog: bool = false
var joystick: InputTypes.JoystickState = InputTypes.JoystickState.new(false, 0.0, 0.0, 0.0, 0.0)
## Where the floating joystick may appear (logical px).
var joystick_zone: InputTypes.Zone = InputTypes.Zone.new(0.0, 0.0, 0.0, 0.0)
var joystick_enabled: bool = false
## True once a touch was seen: show touch controls.
var using_touch: bool = false
## id -> InputTypes.VirtualButton (the TS Map: insertion order is the hit order).
var buttons: Dictionary[String, InputTypes.VirtualButton] = {}
## Where the right-hand gestures are read (logical px), while `gestures_enabled`.
var gesture_zone: InputTypes.Zone = InputTypes.Zone.new(0.0, 0.0, 0.0, 0.0)
var gestures_enabled: bool = false
## What each gesture does (CONTROLS settings): gesture -> action, "runToggle" or "" (the TS null).
var gesture_actions: Dictionary[String, String] = {"swipeUp": "strike", "swipeDown": "guard", "doubleTap": "bark"}
## How he runs (CONTROLS > RUN): "stick", a full push of the joystick (no RUN button); "hold",
## the RUN button held; "toggle", RUN tapped on and off. Shift and K run in every mode.
var run_mode: String = "stick"
## The thumb pushes the joystick to its rim (INPUT.STICK_RUN_AT) in the "stick" mode, at the last update.
var stick_run: bool = false
## The last gesture (for its on-screen streak), or null.
var last_gesture: InputTypes.GestureEvent = null
## Buttons for the left hand: the layout is mirrored (joystick on the right).
var left_handed: bool = false
## The switcher button is wanted (CONTROLS).
var switcher_wanted: bool = true

## The keys held down, and the actions a key press queues.
var _keyboard: KeyboardDevice
var _pending: Dictionary[String, float] = {}
var _taps: Array[InputTypes.Tap] = []
## Fingers that went down (on no button, stick or gesture zone), queued until read: the action mini-games act on them.
var _presses: Array[InputTypes.Tap] = []
## The pointers down (buttons, gestures, the joystick, taps) and the last tap.
var _pointer: PointerDevice
var _now: float = 0.0
## RUN switched on (toggle mode, or a gesture bound to RUN; never in the "stick" mode).
var _run_latched: bool = false
var _gesture_seq: int = 0
## Godot only (handle_event): the mouse buttons held (left, right, middle), so the mouse is one pointer that goes down
## with its first button and up with its last, as a DOM mouse pointer does.
var _mouse_buttons: int = 0
## Godot only (handle_event): (cx: float, cy: float) -> bool, the window point is on the canvas (the TS `el`); invalid:
## every point is.
var _on_canvas: Callable = Callable()

func _init() -> void:
	_keyboard = KeyboardDevice.new(self)
	_pointer = PointerDevice.new(self)

## The TS attach(el, toLogical): the mapping from client (window) px to logical px. Game feeds the events
## (handle_event) and the focus loss (release_all) in place of the DOM listeners the TS registers here. `on_canvas`
## stands for `el`: the TS hears a pointerdown only on the canvas, so a finger or a click outside it (the black bars,
## the notch) starts nothing; Game passes whether a window point is inside the presented view.
func attach(to_logical: Callable, on_canvas: Callable = Callable()) -> void:
	_pointer.to_logical = to_logical
	_on_canvas = on_canvas

## Automation (story autopilot): when set, replaces keyboard and joystick movement, RUN and the shield.
var override: Override = null

## RUN is wanted: Shift or K, the joystick pushed to its rim ("stick"), the touch button held
## ("hold") or switched on ("toggle", or a gesture), or the autopilot asks for it. Whether he can
## run (not tired, not a walking-pace walk) is Zampano's to say.
var run_held: bool:
	get:
		if override != null:
			return override.run
		return (
			_run_latched or
			stick_run or
			_keyboard.keys.has("ShiftLeft") or
			_keyboard.keys.has("ShiftRight") or
			_keyboard.keys.has("KeyK") or
			(run_mode == "hold" and _button_pressed("run"))
		)

## RUN switched on by a tap (toggle mode) or a gesture.
var run_on: bool:
	get:
		return _run_latched

## Switch RUN off (controls hidden, scene change).
func clear_run_latch() -> void:
	_run_latched = false

## The shield is held up: I, or the autopilot. (The action button in SHIELD mode: `action_held`.)
var guard_held: bool:
	get:
		if override != null:
			return override.guard
		return _keyboard.keys.has("KeyI")

## The action button (or J / X) is being held down.
var action_held: bool:
	get:
		if override != null:
			return false
		return _keyboard.keys.has("KeyJ") or _keyboard.keys.has("KeyX") or _button_pressed("bark")

## The TS `this.buttons.get(id)?.pressed ?? false`.
func _button_pressed(id: String) -> bool:
	var b: InputTypes.VirtualButton = buttons.get(id)
	return b.pressed if b != null else false

## Called once per logic step.
func update(dt: float) -> void:
	_now += dt
	for a: String in _pending.keys():
		if _now - _pending[a] > Config.INPUT.ACTION_TTL:
			_pending.erase(a)
	move_analog = false
	stick_run = false
	if override != null:
		move.x = override.x
		move.y = override.y
		return
	# A thumb held through a cut-in drives him again once the controls are back.
	if joystick_enabled and not joystick.active:
		_pointer.resume_held()
	# Keyboard vector
	if _keyboard.vector(move):
		return
	# Joystick vector
	if PointerDevice.joystick_vector(joystick, move):
		move_analog = true
		stick_run = run_mode == "stick" and PointerDevice.joystick_push(joystick) >= Config.INPUT.STICK_RUN_AT
		return
	move.x = 0.0
	move.y = 0.0

## Returns true (once) if the action was triggered recently.
func consume(action: String) -> bool:
	if not _pending.has(action):
		return false
	_pending.erase(action)
	return true

## The queued taps, left in the queue.
func peek_taps() -> Array[InputTypes.Tap]:
	return _taps

## Returns and clears the taps (pointer press+release without much movement).
func consume_taps() -> Array[InputTypes.Tap]:
	var t: Array[InputTypes.Tap] = _taps
	_taps = []
	return t

## The queued presses, left in the queue (a lost game's TRY AGAIN / GO ON: a finger went down since they showed).
func peek_presses() -> Array[InputTypes.Tap]:
	return _presses

## Returns and clears the presses: where fingers went down, at the step they went down (the
## action mini-games: a beat, a stroke, a pull, a drop is played on the press, like a game
## button, not when the finger lifts). The taps those fingers make on lifting are dropped too, so
## a screen that reads presses never sees them a second time.
func consume_presses() -> Array[InputTypes.Tap]:
	var p: Array[InputTypes.Tap] = _presses
	_presses = []
	_taps = []
	return p

## Forget queued actions/taps (call on scene changes so a key press doesn't leak).
func clear_pending() -> void:
	_pending.clear()
	_taps = []
	_presses = []
	_pointer.forget_tap()

## Applies the CONTROLS settings.
func apply_controls(c: Settings.ControlSettings) -> void:
	gesture_actions = {"swipeUp": Gestures.binding_action(c.swipe_up), "swipeDown": Gestures.binding_action(c.swipe_down),
		"doubleTap": Gestures.binding_action(c.double_tap)}
	# Out of TAP ON/OFF running switched on by a tap stops; PUSH STICK has no latch at all.
	if (run_mode == "toggle" and c.run != "toggle") or c.run == "stick":
		_run_latched = false
	run_mode = c.run
	left_handed = c.hand == "left"
	switcher_wanted = c.switcher

## True (once) if any of the actions was triggered recently; consumes all of them.
func consume_any(actions: Array) -> bool:
	var hit: bool = false
	for a: String in actions:
		if consume(a):
			hit = true
	return hit

## The one rule for "continue / confirm / pick" on every screen (dialogue, cards, menus, the
## choice wheel, the book, the title's cards): Space, Enter, J / X, the PEE or the action button.
## True (once) if any was pressed recently; consumes all of them, so one Space (pee + confirm)
## counts once. Taps are read by each screen itself.
func consume_continue() -> bool:
	return consume_any(["confirm", "action", "pee"])

## A gesture was made: do what it is bound to, and remember it for its on-screen streak.
func fire_gesture(kind: String, x: float, y: float) -> void:
	var a: String = gesture_actions.get(kind, "")
	# PUSH STICK: the stick runs, a RUN gesture does nothing (its hint is not shown either).
	if a == "runToggle":
		_run_latched = run_mode != "stick" and not _run_latched
	elif a != "":
		trigger(a)
	_gesture_seq += 1
	last_gesture = InputTypes.GestureEvent.new(kind, x, y, _gesture_seq)

## The RUN button went down. Toggle mode: running switches on or off; hold mode: held (run_held), the latch off.
## (PUSH STICK has no RUN button.)
func press_run_button() -> void:
	_run_latched = (not _run_latched) if run_mode == "toggle" else false

func trigger(action: String) -> void:
	_pending[action] = _now

## A tap at a logical position, as if a finger pressed and released there in the same step
## (automation: the autopilot, the scripts): a press and a tap.
func push_tap(x: float, y: float) -> void:
	_presses.append(InputTypes.Tap.new(x, y))
	_taps.append(InputTypes.Tap.new(x, y))

## The pointer device: a finger went down (see consume_presses).
func push_press(x: float, y: float) -> void:
	_presses.append(InputTypes.Tap.new(x, y))

## The pointer device: a finger lifted without much movement (see consume_taps).
func push_release(x: float, y: float) -> void:
	_taps.append(InputTypes.Tap.new(x, y))

## The TS setButton(b: Omit<VirtualButton, 'pressed'>): a new button object with those fields, keeping the pressed
## state of the one it replaces (its place in `buttons` too, as a Map's set keeps a key's place).
func set_button(id: String, action: String, x: float, y: float, r: float, enabled: bool) -> void:
	var old: InputTypes.VirtualButton = buttons.get(id)
	buttons[id] = InputTypes.VirtualButton.new(id, action, x, y, r, enabled, old.pressed if old != null else false)

## The controls are back after a cut-in: the buttons a finger never left are held again (TouchControls.set_enabled).
func resume_buttons() -> void:
	_pointer.resume_buttons()

func is_key_down(code: String) -> bool:
	return _keyboard.keys.has(code)

## The TS private releaseAll (the window 'blur'): public here, Game calls it when the window loses the focus.
func release_all() -> void:
	_keyboard.release()
	_pointer.release()
	_mouse_buttons = 0

# --- Godot only: the events Game's _input feeds (the TS DOM listeners of attach) ------------------------------------

const _MOUSE_BITS: Dictionary[int, int] = {
	MOUSE_BUTTON_LEFT: MOUSE_BUTTON_MASK_LEFT,
	MOUSE_BUTTON_RIGHT: MOUSE_BUTTON_MASK_RIGHT,
	MOUSE_BUTTON_MIDDLE: MOUSE_BUTTON_MASK_MIDDLE,
}

## A finger the system took away (the web's `touchcancel`, which Godot passes on as a finger that lifts): let go of as a
## cancelled one, before that lift comes and makes a tap of it. `now` as handle_event's.
func cancel_touch(index: int, now: float) -> void:
	_pointer.on_pointer_up(index, now, true)

## One Godot input event to the devices, `now` its time in seconds (the TS event's timeStamp / 1000; Game passes
## Time.get_ticks_usec() / 1e6):
## - InputEventKey: the keyboard, by `physical_keycode` (its KeyboardEvent.code, KeyboardDevice.code_of; a synthetic
##   event with only `keycode` set is read by that), `echo` is the TS `repeat`.
## - InputEventScreenTouch / InputEventScreenDrag: the pointer device, type "touch", id = the finger's `index`; a
##   touch `canceled` is a cancelled up (the TS pointercancel). Android sends a finger that rests still for about half a
##   second again, pressed, with `long_press` set and no release between (Godot 4.8): the same finger, not a new press,
##   so it is dropped; its release may carry the flag too, and is heard.
## - InputEventMouseButton / InputEventMouseMotion: the mouse is one pointer, type "mouse", id -1: down when its first
##   button (left, right or middle) goes down, up when the last one comes up, a move in between (a DOM mouse sends a
##   pointermove when its buttons change); the wheel and the other buttons are ignored.
## Positions are window px, mapped by the `to_logical` attach set. A pointer that goes down off the canvas (`on_canvas`)
## is not followed: its moves and its up find no pointer, as in the TS, where that pointerdown never reaches `el`.
func handle_event(event: InputEvent, now: float) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		var key: int = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		_keyboard.on_key(KeyboardDevice.code_of(key, k.location), k.pressed, k.echo)
	elif event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed and t.long_press:
			return
		if t.pressed:
			if not _is_on_canvas(t.position.x, t.position.y):
				return
			_pointer.on_pointer_down(t.index, "touch", t.position.x, t.position.y, now)
		else:
			_pointer.on_pointer_up(t.index, now, t.canceled)
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		_pointer.on_pointer_move(d.index, d.position.x, d.position.y, now)
	elif event is InputEventMouseButton:
		var m: InputEventMouseButton = event
		if not _MOUSE_BITS.has(m.button_index):
			return
		var bit: int = _MOUSE_BITS[m.button_index]
		var before: int = _mouse_buttons
		if m.pressed:
			_mouse_buttons |= bit
		else:
			_mouse_buttons &= ~bit
		if _mouse_buttons == before:
			return
		if before == 0:
			if _is_on_canvas(m.position.x, m.position.y):
				_pointer.on_pointer_down(-1, "mouse", m.position.x, m.position.y, now)
		elif _mouse_buttons == 0:
			_pointer.on_pointer_up(-1, now, false)
		else:
			_pointer.on_pointer_move(-1, m.position.x, m.position.y, now)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_pointer.on_pointer_move(-1, mm.position.x, mm.position.y, now)

## Whether a pointer going down at window (cx, cy) reaches the canvas (`on_canvas`; every point when none was given).
func _is_on_canvas(cx: float, cy: float) -> bool:
	return not _on_canvas.is_valid() or bool(_on_canvas.call(cx, cy))
