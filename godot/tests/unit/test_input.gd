extends TestCase
## Port of tests/input.test.ts (SvInput, KeyboardDevice, PointerDevice: godot/src/core/input/): each it() as a test_*
## method, the same event sequences through the explicit-parameter API. The TS test's stand-ins for the page (the
## listeners `attach` registers) are the devices' own methods here: a keydown is `input._keyboard.on_key(code, true,
## false)`, a pointerdown `input._pointer.on_pointer_down(pointerId, pointerType, clientX, clientY, timeStamp / 1000)`.
##
## describe('menus take the continue keys') builds a Menu (godot/src/ui/widgets/menu.gd), freed at the end of its test.
##
## Then cases the TS test does not have: joystick_vector, joystick_push and the keyboard vector against the TS over
## grids (fixtures input/joystick and input/keyboard, scripts/godot/dump/input.dump.ts), the Godot adapter
## `handle_event` (keys by physical_keycode, echo, touches, the mouse as one pointer, the wheel), the key code table,
## the buttons' hit order, release_all.

## A stand-in PointerHost (the TS test's stub host object): the zones and switches given, the presses and the taps
## (releases) recorded as [x, y] pairs; trigger, press_run_button and fire_gesture do nothing.
class StubHost extends RefCounted:
	var using_touch: bool = false
	var buttons: Dictionary[String, InputTypes.VirtualButton] = {}
	var joystick: InputTypes.JoystickState = InputTypes.JoystickState.new(false, 0.0, 0.0, 0.0, 0.0)
	var joystick_zone: InputTypes.Zone
	var joystick_enabled: bool
	var gesture_zone: InputTypes.Zone
	var gestures_enabled: bool
	var presses: Array = []
	var releases: Array = []

	func _init(p_joystick_zone: InputTypes.Zone, p_joystick_enabled: bool, p_gesture_zone: InputTypes.Zone,
			p_gestures_enabled: bool) -> void:
		joystick_zone = p_joystick_zone
		joystick_enabled = p_joystick_enabled
		gesture_zone = p_gesture_zone
		gestures_enabled = p_gestures_enabled

	func trigger(_action: String) -> void:
		pass

	func press_run_button() -> void:
		pass

	func fire_gesture(_kind: String, _x: float, _y: float) -> void:
		pass

	func push_press(x: float, y: float) -> void:
		presses.append([x, y])

	func push_release(x: float, y: float) -> void:
		releases.append([x, y])

## The TS test's `ev(type, x, y)`: one finger (`id`) on a PointerDevice, each event 16 ms after the last from 1000 ms.
class Finger extends RefCounted:
	var pointer: PointerDevice
	var id: int
	var t: float = 1000.0

	func _init(p_pointer: PointerDevice, p_id: int) -> void:
		pointer = p_pointer
		id = p_id

	func ev(type: String, x: float, y: float) -> void:
		t += 16.0
		var at: float = t / 1000.0
		if type == "down":
			pointer.on_pointer_down(id, "touch", x, y, at)
		elif type == "move":
			pointer.on_pointer_move(id, x, y, at)
		else:
			pointer.on_pointer_up(id, at, false)

## The TS test's `keyboard()`: an Input attached with the identity mapping.
func _keyboard_input() -> SvInput:
	var input: SvInput = SvInput.new()
	input.attach(func(x: float, y: float) -> SvProjection.Vec2: return SvProjection.Vec2.new(x, y))
	return input

## The TS test's `press(code)`: a keydown then a keyup.
func _press(input: SvInput, code: String) -> void:
	input._keyboard.on_key(code, true, false)
	input._keyboard.on_key(code, false, false)

## `Object.assign(input.joystick, { active, baseX, baseY, knobX, knobY })`.
func _set_joystick(j: InputTypes.JoystickState, active: bool, base_x: float, base_y: float, knob_x: float,
		knob_y: float) -> void:
	j.active = active
	j.base_x = base_x
	j.base_y = base_y
	j.knob_x = knob_x
	j.knob_y = knob_y

## Taps as [x, y] pairs (the TS `toEqual([{ x, y }])`).
func _pairs(taps: Array[InputTypes.Tap]) -> Array:
	var out: Array = []
	for t: InputTypes.Tap in taps:
		out.append([t.x, t.y])
	return out

# --- describe('continue / confirm / pick (Input.consumeContinue)') ---------------------------------------------------

func test_space_enter_j_and_x_all_continue_once_per_press() -> void:
	for code: String in ["Space", "Enter", "NumpadEnter", "KeyJ", "KeyX"]:
		var input: SvInput = _keyboard_input()
		_press(input, code)
		check(input.consume_continue(), code)
		check(not input.consume_continue(), "%s again" % code)

func test_one_space_counts_once_it_queues_both_pee_and_confirm() -> void:
	var input: SvInput = _keyboard_input()
	_press(input, "Space")
	check(input.consume_continue(), "continues")
	check(not input.consume("pee"), "pee consumed too")
	check(not input.consume("confirm"), "confirm consumed too")

func test_the_pee_and_the_action_buttons_continue_too() -> void:
	var input: SvInput = _keyboard_input()
	input.trigger("pee")
	check(input.consume_continue(), "pee")
	input.trigger("action")
	check(input.consume_continue(), "action")

func test_other_keys_do_not_continue_and_escape_keeps_its_back_for_the_screen() -> void:
	var input: SvInput = _keyboard_input()
	for code: String in ["Escape", "KeyP", "KeyB", "KeyU", "KeyI", "KeyQ", "Tab", "ArrowDown", "KeyW"]:
		_press(input, code)
	check(not input.consume_continue(), "no continue")
	check(input.consume("back"), "back kept")

func test_a_press_too_old_is_forgotten() -> void:
	var input: SvInput = _keyboard_input()
	_press(input, "KeyJ")
	input.update(Config.INPUT.ACTION_TTL + 0.05)
	check(not input.consume_continue(), "forgotten")

# --- describe('menus take the continue keys') ------------------------------------------------------------------------

func test_j_picks_the_selected_item_as_enter_does() -> void:
	for code: String in ["KeyJ", "KeyX", "Enter"]:
		var input: SvInput = _keyboard_input()
		var picked: Array[String] = []
		var items: Array[Menu.MenuItem] = [
			Menu.item("RESUME", func() -> void: picked.push_back("resume")),
			Menu.item("QUIT", func() -> void: picked.push_back("quit")),
		]
		var menu: Menu = Menu.new(items)
		menu.layout(100, 100)
		_press(input, "ArrowDown")
		_press(input, code)
		menu.update(1.0 / 60.0, input)
		check_eq(picked, ["quit"] as Array[String], code)
		menu.free()

# --- describe('which hints a player gets (Input.usingTouch)') --------------------------------------------------------

func test_a_finger_or_a_stylus_means_touch_hints_a_mouse_does_not() -> void:
	for pair: Array in [["touch", true], ["pen", true], ["mouse", false]]:
		var kind: String = pair[0]
		var touch: bool = pair[1]
		var input: SvInput = _keyboard_input()
		check(not input.using_touch, "%s: not before" % kind)
		# The TS `down(pointerType)`: pointer 1, a down then an up at client (100, 100), timeStamp 1000 ms.
		input._pointer.on_pointer_down(1, kind, 100.0, 100.0, 1000.0 / 1000.0)
		input._pointer.on_pointer_up(1, 1000.0 / 1000.0, false)
		check_eq(input.using_touch, touch, kind)

# --- describe('a thumb held through a cut-in drives him again (PointerDevice.resumeHeld)') ---------------------------

## The TS `device()`: a PointerDevice over a stub host, the joystick zone the left half of a 200 x 400 screen; finger 7.
func _thumb_host() -> StubHost:
	return StubHost.new(InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0), true, InputTypes.Zone.new(100.0, 0.0, 100.0, 400.0),
		false)

func test_a_thumb_pushing_on_the_joystick_switched_off_by_a_card_pushes_again_at_once() -> void:
	var host: StubHost = _thumb_host()
	var pointer: PointerDevice = PointerDevice.new(host)
	var f: Finger = Finger.new(pointer, 7)
	f.ev("down", 50.0, 300.0)
	f.ev("move", 50.0, 285.0)
	check(host.joystick.active, "active")
	# A cut-in (a card, a line) switches the joystick off; the thumb stays down.
	host.joystick.active = false
	pointer.resume_held()
	check(host.joystick.active, "active again")
	check_bits(host.joystick.knob_y - host.joystick.base_y, -15.0)
	check_bits(host.joystick.knob_x - host.joystick.base_x, 0.0)

func test_the_knob_follows_the_thumb_while_the_joystick_is_off() -> void:
	var host: StubHost = _thumb_host()
	var pointer: PointerDevice = PointerDevice.new(host)
	var f: Finger = Finger.new(pointer, 7)
	f.ev("down", 50.0, 300.0)
	f.ev("move", 50.0, 285.0)
	host.joystick.active = false
	f.ev("move", 62.0, 288.0)
	pointer.resume_held()
	check(host.joystick.active, "active again")
	check_bits(host.joystick.knob_x - host.joystick.base_x, 12.0)
	check_bits(host.joystick.knob_y - host.joystick.base_y, -12.0)

func test_a_thumb_lifted_is_not_held_nothing_comes_back() -> void:
	var host: StubHost = _thumb_host()
	var pointer: PointerDevice = PointerDevice.new(host)
	var f: Finger = Finger.new(pointer, 7)
	f.ev("down", 50.0, 300.0)
	f.ev("move", 50.0, 285.0)
	host.joystick.active = false
	f.ev("up", 50.0, 285.0)
	pointer.resume_held()
	check(not host.joystick.active, "stays off")

func test_while_the_controls_are_off_the_joystick_stays_off() -> void:
	var host: StubHost = _thumb_host()
	var pointer: PointerDevice = PointerDevice.new(host)
	var f: Finger = Finger.new(pointer, 7)
	f.ev("down", 50.0, 300.0)
	f.ev("move", 50.0, 285.0)
	host.joystick.active = false
	host.joystick_enabled = false
	pointer.resume_held()
	check(not host.joystick.active, "stays off")

func test_the_window_losing_the_focus_lets_go_of_the_thumb() -> void:
	var host: StubHost = _thumb_host()
	var pointer: PointerDevice = PointerDevice.new(host)
	var f: Finger = Finger.new(pointer, 7)
	f.ev("down", 50.0, 300.0)
	f.ev("move", 50.0, 285.0)
	pointer.release()
	pointer.resume_held()
	check(not host.joystick.active, "let go")

func test_input_the_held_thumb_moves_him_again_on_the_first_step_after_the_controls_come_back() -> void:
	var input: SvInput = _keyboard_input()
	input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0)
	input.joystick_enabled = true
	# The TS `e(y, t)`: pointer 3, client (50, y), timeStamp t ms.
	input._pointer.on_pointer_down(3, "touch", 50.0, 300.0, 1000.0 / 1000.0)
	input._pointer.on_pointer_move(3, 50.0, 278.0, 1016.0 / 1000.0)
	input.update(1.0 / 60.0)
	check(input.move.y < -0.9, "moves up")
	# The card: controls off, joystick off (StoryControls.setControls(false)).
	input.joystick_enabled = false
	input.joystick.active = false
	input.update(1.0 / 60.0)
	check_bits(input.move.y, 0.0)
	# The walk hands the controls back: the thumb, still down, drives him.
	input.joystick_enabled = true
	input.update(1.0 / 60.0)
	check(input.joystick.active, "active again")
	check(input.move.y < -0.9, "moves up again")
	# The autopilot's override still wins and never wakes the joystick.
	input.joystick.active = false
	input.override = SvInput.Override.new(0.0, 0.0)
	input.update(1.0 / 60.0)
	check(not input.joystick.active, "the override does not wake it")

# --- describe('where the movement came from (Input.moveAnalog)') -----------------------------------------------------

func test_the_joystick_is_analog_the_keys_and_the_autopilot_are_not() -> void:
	var input: SvInput = _keyboard_input()
	_set_joystick(input.joystick, true, 50.0, 300.0, 62.0, 290.0)
	input.update(1.0 / 60.0)
	check(input.move_analog, "the joystick")
	input.override = SvInput.Override.new(0.5, -0.5)
	input.update(1.0 / 60.0)
	check(not input.move_analog, "the autopilot")
	input.override = null
	input.joystick.active = false
	input.update(1.0 / 60.0)
	check(not input.move_analog, "nothing")

func test_a_key_held_while_the_thumb_is_down_wins_and_is_not_analog() -> void:
	var input: SvInput = _keyboard_input()
	_set_joystick(input.joystick, true, 50.0, 300.0, 62.0, 290.0)
	input._keyboard.on_key("ArrowUp", true, false)
	input.update(1.0 / 60.0)
	check(input.move.y < 0.0, "up")
	check(not input.move_analog, "not analog")

# --- describe('RUN by the stick (CONTROLS > RUN: PUSH STICK, the default)') ------------------------------------------

const R: float = Config.INPUT.JOYSTICK_RADIUS

## The thumb `frac` of the joystick's radius from its base, up on screen; one update.
func _push(input: SvInput, frac: float) -> void:
	_set_joystick(input.joystick, true, 50.0, 300.0, 50.0, 300.0 - frac * R)
	input.update(1.0 / 60.0)

## The default gestures, and this RUN mode.
func _with_run(input: SvInput, run: String) -> void:
	var c: Settings.ControlSettings = Settings.ControlSettings.new()
	c.swipe_up = "sword"
	c.swipe_down = "run"
	c.double_tap = "bark"
	c.run = run
	c.switcher = true
	c.hand = "right"
	input.apply_controls(c)

func test_how_far_the_thumb_pushes_a_fraction_of_the_radius_1_at_the_rim_and_beyond_0_when_off() -> void:
	# toBeCloseTo (2 digits): within 0.005.
	check_abs(PointerDevice.joystick_push(InputTypes.JoystickState.new(true, 0.0, 0.0, R / 2.0, 0.0)), 0.5, 0.005)
	check_bits(PointerDevice.joystick_push(InputTypes.JoystickState.new(true, 0.0, 0.0, 3.0 * R, 4.0 * R)), 1.0)
	check_bits(PointerDevice.joystick_push(InputTypes.JoystickState.new(false, 0.0, 0.0, R, 0.0)), 0.0)

func test_a_new_input_runs_by_the_stick_as_the_default_controls_say() -> void:
	check_eq(SvInput.new().run_mode, "stick")

func test_a_light_push_walks_a_full_push_runs_with_no_run_button() -> void:
	var input: SvInput = _keyboard_input()
	_with_run(input, "stick")
	_push(input, 0.5)
	check(not input.run_held, "a light push walks")
	# Full walking speed (from about 0.63 of the radius) is still a walk.
	_push(input, Config.INPUT.STICK_RUN_AT - 0.05)
	check(JsMath.hypot(input.move.x, input.move.y) > 0.55, "full walking speed")
	check(not input.run_held, "still a walk")
	_push(input, Config.INPUT.STICK_RUN_AT)
	check(input.run_held, "runs from STICK_RUN_AT")
	_push(input, 1.0)
	check(input.run_held, "runs at the rim")
	# The thumb lifted: no running.
	input.joystick.active = false
	input.update(1.0 / 60.0)
	check(not input.run_held, "lifted")

func test_only_in_that_mode_with_hold_or_tap_on_off_a_full_push_walks() -> void:
	for run: String in ["hold", "toggle"]:
		var input: SvInput = _keyboard_input()
		_with_run(input, run)
		_push(input, 1.0)
		check(not input.run_held, run)

func test_a_key_held_while_the_thumb_pushes_wins_the_stick_does_not_run_him() -> void:
	var input: SvInput = _keyboard_input()
	_with_run(input, "stick")
	input._keyboard.on_key("ArrowUp", true, false)
	_push(input, 1.0)
	check(not input.run_held, "the key wins")

func test_shift_and_k_run_in_every_mode_the_autopilot_override_decides_alone() -> void:
	for run: String in ["stick", "hold", "toggle"]:
		var input: SvInput = _keyboard_input()
		_with_run(input, run)
		for code: String in ["ShiftLeft", "KeyK"]:
			input._keyboard.on_key(code, true, false)
			input.update(1.0 / 60.0)
			check(input.run_held, "%s %s" % [run, code])
			input._keyboard.on_key(code, false, false)
			input.update(1.0 / 60.0)
			check(not input.run_held, "%s %s up" % [run, code])
	var input: SvInput = _keyboard_input()
	_with_run(input, "stick")
	_push(input, 1.0)
	input.override = SvInput.Override.new(0.0, -1.0)
	input.update(1.0 / 60.0)
	check(not input.run_held, "the override without run")
	input.override = SvInput.Override.new(0.0, -1.0, true)
	check(input.run_held, "the override with run")

func test_a_gesture_bound_to_run_does_nothing_with_the_stick_switching_to_the_stick_drops_a_run_switched_on() -> void:
	var input: SvInput = _keyboard_input()
	_with_run(input, "stick")
	input.fire_gesture("swipeDown", 150.0, 300.0)
	check(not input.run_on, "stick: no latch")
	check(not input.run_held, "stick: no run")
	_with_run(input, "toggle")
	input.fire_gesture("swipeDown", 150.0, 300.0)
	check(input.run_on, "toggle: latched")
	_with_run(input, "stick")
	check(not input.run_on, "back to the stick: dropped")
	check(not input.run_held, "back to the stick: no run")

# --- describe('presses: a finger is read where it goes down, a tap where it lifts (Input.consumePresses)') -----------

## The TS `device()`: a PointerDevice over a stub host with nothing on screen: every finger is a plain tap pointer;
## finger 3.
func _bare_host() -> StubHost:
	return StubHost.new(InputTypes.Zone.new(0.0, 0.0, 0.0, 0.0), false, InputTypes.Zone.new(0.0, 0.0, 0.0, 0.0), false)

func test_a_finger_is_a_press_when_it_goes_down_and_a_tap_only_when_it_lifts() -> void:
	var host: StubHost = _bare_host()
	var f: Finger = Finger.new(PointerDevice.new(host), 3)
	f.ev("down", 40.0, 60.0)
	check_eq(host.presses, [[40.0, 60.0]])
	check_eq(host.releases, [])
	f.ev("up", 40.0, 60.0)
	check_eq(host.releases, [[40.0, 60.0]])

func test_a_finger_that_slides_away_is_still_a_press_but_no_tap() -> void:
	var host: StubHost = _bare_host()
	var f: Finger = Finger.new(PointerDevice.new(host), 3)
	f.ev("down", 40.0, 60.0)
	f.ev("move", 90.0, 60.0)
	f.ev("up", 90.0, 60.0)
	check_eq(host.presses, [[40.0, 60.0]])
	check_eq(host.releases, [])

func test_input_automation_taps_are_a_press_and_a_tap_reading_the_presses_drops_the_taps_of_the_same_fingers() -> void:
	var input: SvInput = SvInput.new()
	input.push_tap(10.0, 20.0)
	check_eq(_pairs(input.peek_taps()), [[10.0, 20.0]])
	check_eq(_pairs(input.consume_presses()), [[10.0, 20.0]])
	check_eq(_pairs(input.consume_taps()), [])
	check_eq(_pairs(input.consume_presses()), [])
	input.push_press(5.0, 6.0)
	input.clear_pending()
	check_eq(_pairs(input.consume_presses()), [])

# --- The TS's results over grids (fixtures input/joystick and input/keyboard, scripts/godot/dump/input.dump.ts) ------

## joystick_vector and joystick_push over the dump's knobs: [active, base_x, base_y, knob_x, knob_y, push, returned,
## move.x, move.y] (`move` starting at (7, -7)), every double to the bit.
func test_joystick_vector_and_push_match_the_ts_over_the_fixture() -> void:
	var cases: Array = Fixtures.load("input/joystick")
	check(cases.size() > 3000, "the fixture's cases")
	var bad: int = 0
	for c: Array in cases:
		var j: InputTypes.JoystickState = InputTypes.JoystickState.new(bool(c[0]), Fixtures.num(c[1]), Fixtures.num(c[2]),
			Fixtures.num(c[3]), Fixtures.num(c[4]))
		var move: SvProjection.Vec2 = SvProjection.Vec2.new(7.0, -7.0)
		var push: float = PointerDevice.joystick_push(j)
		var returned: bool = PointerDevice.joystick_vector(j, move)
		var same: bool = JsNumber.raw(push) == JsNumber.raw(Fixtures.num(c[5])) and returned == bool(c[6]) and \
			JsNumber.raw(move.x) == JsNumber.raw(Fixtures.num(c[7])) and JsNumber.raw(move.y) == JsNumber.raw(Fixtures.num(c[8]))
		if not same:
			bad += 1
			if bad <= 5:
				var at: String = "knob (%s, %s) base (%s, %s)" % [c[3], c[4], c[1], c[2]]
				check_bits(push, Fixtures.num(c[5]), "push, " + at)
				check_eq(returned, bool(c[6]), "returned, " + at)
				check_bits(move.x, Fixtures.num(c[7]), "move.x, " + at)
				check_bits(move.y, Fixtures.num(c[8]), "move.y, " + at)
	check_eq(bad, 0, "cases that differ")

## KeyboardDevice.vector for every set of direction keys, with and without Shift: [codes held, returned, move.x,
## move.y] (`move` starting at (7, -7)), every double to the bit.
func test_keyboard_vector_matches_the_ts_over_the_fixture() -> void:
	var cases: Array = Fixtures.load("input/keyboard")
	check_eq(cases.size(), 768, "the fixture's cases")
	var bad: int = 0
	for c: Array in cases:
		var input: SvInput = SvInput.new()
		for code: String in c[0]:
			input._keyboard.on_key(code, true, false)
		var move: SvProjection.Vec2 = SvProjection.Vec2.new(7.0, -7.0)
		var returned: bool = input._keyboard.vector(move)
		var same: bool = returned == bool(c[1]) and JsNumber.raw(move.x) == JsNumber.raw(Fixtures.num(c[2])) and \
			JsNumber.raw(move.y) == JsNumber.raw(Fixtures.num(c[3]))
		if not same:
			bad += 1
			if bad <= 5:
				check_eq(returned, bool(c[1]), "returned, %s" % [c[0]])
				check_bits(move.x, Fixtures.num(c[2]), "move.x, %s" % [c[0]])
				check_bits(move.y, Fixtures.num(c[3]), "move.y, %s" % [c[0]])
	check_eq(bad, 0, "cases that differ")

# --- Godot only: the adapter handle_event, the key code table, the buttons, release_all ------------------------------

func _key(physical_keycode: int, pressed: bool, echo: bool = false) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = physical_keycode as Key
	e.pressed = pressed
	e.echo = echo
	return e

func test_godot_a_space_key_event_queues_pee_and_confirm() -> void:
	var input: SvInput = _keyboard_input()
	input.handle_event(_key(KEY_SPACE, true), 1.0)
	check(input.is_key_down("Space"), "Space down")
	check(input.consume("pee"), "pee")
	check(input.consume("confirm"), "confirm")
	input.handle_event(_key(KEY_SPACE, false), 1.1)
	check(not input.is_key_down("Space"), "Space up")
	# A synthetic event with only `keycode` set is read by it.
	var e: InputEventKey = InputEventKey.new()
	e.keycode = KEY_ENTER
	e.pressed = true
	input.handle_event(e, 1.2)
	check(input.consume("confirm"), "Enter by keycode")
	# Shift on the right is ShiftRight, and runs.
	var shift: InputEventKey = _key(KEY_SHIFT, true)
	shift.location = KEY_LOCATION_RIGHT
	input.handle_event(shift, 1.3)
	check(input.is_key_down("ShiftRight"), "ShiftRight")
	check(input.run_held, "Shift runs")

func test_godot_an_echo_does_not_queue_again() -> void:
	var input: SvInput = _keyboard_input()
	input.handle_event(_key(KEY_J, true), 1.0)
	check(input.consume_continue(), "the press")
	input.handle_event(_key(KEY_J, true, true), 1.03)
	check(not input.consume_continue(), "the echo")
	check(input.is_key_down("KeyJ"), "still down")
	check(input.action_held, "J held")
	input.handle_event(_key(KEY_J, false), 1.1)
	check(not input.action_held, "J up")

func test_godot_a_touch_down_and_up_is_a_press_and_a_tap_through_to_logical() -> void:
	var input: SvInput = SvInput.new()
	input.attach(func(x: float, y: float) -> SvProjection.Vec2: return SvProjection.Vec2.new(x / 2.0, y / 2.0))
	var down: InputEventScreenTouch = InputEventScreenTouch.new()
	down.index = 0
	down.position = Vector2(200.0, 100.0)
	down.pressed = true
	input.handle_event(down, 1.0)
	check(input.using_touch, "a finger: touch hints")
	check_eq(_pairs(input.peek_presses()), [[100.0, 50.0]])
	check_eq(_pairs(input.peek_taps()), [])
	var up: InputEventScreenTouch = InputEventScreenTouch.new()
	up.index = 0
	up.position = Vector2(200.0, 100.0)
	up.pressed = false
	input.handle_event(up, 1.1)
	check_eq(_pairs(input.peek_taps()), [[100.0, 50.0]])
	# A cancelled touch (the TS pointercancel) is a press but no tap.
	input.clear_pending()
	input.handle_event(down, 2.0)
	var cancel: InputEventScreenTouch = InputEventScreenTouch.new()
	cancel.index = 0
	cancel.canceled = true
	input.handle_event(cancel, 2.1)
	check_eq(_pairs(input.peek_presses()), [[100.0, 50.0]])
	check_eq(_pairs(input.peek_taps()), [])

func test_godot_a_finger_dragged_drives_the_joystick() -> void:
	var input: SvInput = SvInput.new()
	input.attach(func(x: float, y: float) -> SvProjection.Vec2: return SvProjection.Vec2.new(x / 2.0, y / 2.0))
	input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0)
	input.joystick_enabled = true
	var down: InputEventScreenTouch = InputEventScreenTouch.new()
	down.index = 1
	down.position = Vector2(100.0, 600.0)
	down.pressed = true
	input.handle_event(down, 1.0)
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(100.0, 556.0)
	input.handle_event(drag, 1.016)
	input.update(1.0 / 60.0)
	check(input.joystick.active, "active")
	check_bits(input.joystick.base_y, 300.0)
	check_bits(input.joystick.knob_y, 278.0)
	check_bits(input.move.y, -1.0)
	check(input.move_analog, "analog")
	var up: InputEventScreenTouch = InputEventScreenTouch.new()
	up.index = 1
	up.position = Vector2(100.0, 556.0)
	input.handle_event(up, 1.1)
	check(not input.joystick.active, "lifted")
	check_eq(_pairs(input.peek_presses()), [], "a joystick finger is no press")

## A finger's touch event as Android sends it.
func _touch(index: int, pressed: bool, x: float, y: float, long_press: bool = false) -> InputEventScreenTouch:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.pressed = pressed
	e.long_press = long_press
	e.position = Vector2(x, y)
	return e

func _drag(index: int, x: float, y: float) -> InputEventScreenDrag:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = index
	e.position = Vector2(x, y)
	return e

## Godot 4.8 on Android: a finger that rests still for about half a second is sent again, pressed, with `long_press` set
## and no release between. It is no second press: the joystick stayed with the first one for good, and nothing moved him
## again, scene after scene, until the app lost the focus (frozen by the band's fright, a player rests his thumb).
func test_godot_a_thumb_resting_through_androids_long_press_still_drives_him_and_so_does_the_next_one() -> void:
	var input: SvInput = _keyboard_input()
	input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0)
	input.joystick_enabled = true
	input.handle_event(_touch(0, true, 50.0, 300.0), 1.0)
	input.handle_event(_touch(0, true, 50.0, 300.0, true), 1.5)
	check_eq(_pairs(input.peek_presses()), [], "a joystick finger is no press")
	# The same thumb pushes up: it drives him.
	input.handle_event(_drag(0, 50.0, 278.0), 1.6)
	input.update(1.0 / 60.0)
	check_bits(input.move.y, -1.0, "the thumb still drives him")
	# Its release carries the flag too: it is heard.
	input.handle_event(_touch(0, false, 50.0, 278.0, true), 1.7)
	input.update(1.0 / 60.0)
	check(not input.joystick.active, "lifted")
	check_bits(input.move.y, 0.0, "he stops")
	# The next thumb takes the joystick.
	input.handle_event(_touch(0, true, 40.0, 200.0), 2.0)
	input.handle_event(_drag(0, 62.0, 200.0), 2.1)
	input.update(1.0 / 60.0)
	check_bits(input.move.x, 1.0, "the next thumb drives him")
	check_bits(input.joystick.base_x, 40.0, "from where it went down")

## The same long press on a button and on the bare screen: one press each (a beat, an oar's stroke, RUN's tap on / off).
func test_godot_androids_long_press_is_no_second_press_of_a_button_nor_of_the_screen() -> void:
	var input: SvInput = _keyboard_input()
	_with_run(input, "toggle")
	input.set_button("run", "run", 150.0, 300.0, 15.0, true)
	input.handle_event(_touch(0, true, 150.0, 300.0), 1.0)
	check(input.run_on, "RUN tapped on")
	input.handle_event(_touch(0, true, 150.0, 300.0, true), 1.5)
	check(input.run_on, "still on while the finger rests")
	check(input.buttons["run"].pressed, "held")
	input.handle_event(_touch(0, false, 150.0, 300.0, true), 1.7)
	check(not input.buttons["run"].pressed, "lifted")
	input.handle_event(_touch(0, true, 40.0, 60.0), 2.0)
	input.handle_event(_touch(0, true, 40.0, 60.0, true), 2.5)
	check_eq(_pairs(input.peek_presses()), [[40.0, 60.0]], "one press")
	input.handle_event(_touch(0, false, 40.0, 60.0, true), 2.6)
	check_eq(_pairs(input.peek_taps()), [[40.0, 60.0]], "one tap")

## A finger going down again whose release was never heard (whatever lost it): the old press is let go of first, so the
## joystick and the buttons never stay with a finger that is gone.
func test_godot_a_finger_down_again_without_its_release_lets_go_of_the_old_press() -> void:
	var input: SvInput = _keyboard_input()
	input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0)
	input.joystick_enabled = true
	input.set_button("bark", "action", 150.0, 300.0, 15.0, true)
	input.handle_event(_touch(0, true, 50.0, 300.0), 1.0)
	input.handle_event(_drag(0, 50.0, 278.0), 1.1)
	# The joystick's thumb down again, on the joystick: a new base, its moves heard.
	input.handle_event(_touch(0, true, 30.0, 200.0), 2.0)
	input.update(1.0 / 60.0)
	check_bits(input.move.y, 0.0, "the old push is over")
	input.handle_event(_drag(0, 52.0, 200.0), 2.1)
	input.update(1.0 / 60.0)
	check_bits(input.move.x, 1.0, "the new thumb drives him")
	# Down again on a button: the joystick is off, the button held; then the button is let go of the same way.
	input.handle_event(_touch(0, true, 150.0, 300.0), 3.0)
	check(not input.joystick.active, "the joystick is off")
	check(input.buttons["bark"].pressed, "BARK held")
	input.handle_event(_touch(0, true, 50.0, 300.0), 4.0)
	check(not input.buttons["bark"].pressed, "BARK let go")
	check(input.joystick.active, "the joystick again")
	input.handle_event(_touch(0, false, 50.0, 300.0), 4.1)
	check(not input.joystick.active, "lifted")
	check_eq(_pairs(input.peek_taps()), [], "no tap made up on the way")

## A thumb put down where the joystick is while a card, a line or a mini-game's end is up (the joystick off): it drives him
## as soon as the controls are back, from where it went down. (A finger that went down there stayed a tap until it lifted:
## he stood still however far it pushed.)
func test_godot_a_thumb_put_down_while_a_card_is_up_drives_him_once_the_controls_are_back() -> void:
	var input: SvInput = _keyboard_input()
	input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0)
	input.joystick_enabled = false
	input.handle_event(_touch(0, true, 50.0, 300.0), 1.0)
	check_eq(_pairs(input.peek_presses()), [[50.0, 300.0]], "a press all the same: the card may read it")
	input.update(1.0 / 60.0)
	check(not input.joystick.active and input.move.x == 0.0 and input.move.y == 0.0, "nothing while the card is up")
	# The card goes; the thumb rests: no push yet, nor for a hair's drift inside the dead zone.
	input.joystick_enabled = true
	input.update(1.0 / 60.0)
	var hair: float = Config.INPUT.JOYSTICK_DEADZONE * Config.INPUT.JOYSTICK_RADIUS - 0.5
	input.handle_event(_drag(0, 50.0, 300.0 - hair), 1.4)
	input.update(1.0 / 60.0)
	check(not input.joystick.active and input.move.y == 0.0, "a thumb that rests takes nothing")
	input.handle_event(_drag(0, 50.0, 278.0), 1.5)
	input.update(1.0 / 60.0)
	check(input.joystick.active, "the joystick is the thumb's")
	check_bits(input.move.y, -1.0, "it drives him")
	check_bits(input.joystick.base_y, 300.0, "from where it went down")
	input.clear_pending()
	input.handle_event(_touch(0, false, 50.0, 278.0), 1.6)
	input.update(1.0 / 60.0)
	check(not input.joystick.active and input.move.y == 0.0, "lifted: he stops")
	check_eq(_pairs(input.peek_taps()), [], "and no tap comes of it")
	# One that moved during the card pushes at once where it is, its base in reach (as a thumb dragged beyond the radius).
	input.joystick_enabled = false
	input.handle_event(_touch(0, true, 50.0, 300.0), 2.0)
	input.handle_event(_drag(0, 50.0, 240.0), 2.1)
	input.joystick_enabled = true
	input.update(1.0 / 60.0)
	check_bits(input.move.y, -1.0, "it pushes at once")
	check_bits(input.joystick.base_y, 240.0 + Config.INPUT.JOYSTICK_RADIUS, "the base followed")
	check_bits(input.joystick.knob_y, 240.0)

## Upright the joystick's side reaches past the middle of the screen, where the other thumb taps the lines away: one that still
## rests there as the card goes must not hold the joystick. The thumb that pushes has it, whether it came down after the card or
## during it, before the resting one or after.
func test_godot_a_finger_that_rests_when_a_card_goes_leaves_the_joystick_to_the_thumb_that_pushes() -> void:
	for case: String in ["after the card", "during it, first", "during it, second"]:
		var input: SvInput = _keyboard_input()
		input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 124.0, 400.0)
		input.joystick_enabled = false
		if case == "during it, first":
			input.handle_event(_touch(1, true, 40.0, 340.0), 0.9)
		input.handle_event(_touch(0, true, 115.0, 330.0), 1.0)
		if case == "during it, second":
			input.handle_event(_touch(1, true, 40.0, 340.0), 1.1)
		input.joystick_enabled = true
		input.update(1.0 / 60.0)
		if case == "after the card":
			input.handle_event(_touch(1, true, 40.0, 340.0), 1.2)
		input.handle_event(_drag(1, 40.0, 318.0), 1.3)
		input.update(1.0 / 60.0)
		check_bits(input.move.y, -1.0, "%s: the thumb that pushes drives him" % case)
		# The resting one drifts, the other lifts: he stops, and does not walk after the drift.
		input.handle_event(_drag(0, 115.0, 322.0), 1.4)
		input.handle_event(_touch(1, false, 40.0, 318.0), 1.5)
		input.update(1.0 / 60.0)
		check(not input.joystick.active and input.move.x == 0.0 and input.move.y == 0.0, "%s: he stops" % case)
		# And the next thumb finds the joystick free.
		input.handle_event(_touch(1, true, 40.0, 340.0), 1.6)
		input.handle_event(_drag(1, 62.0, 340.0), 1.7)
		input.update(1.0 / 60.0)
		check_bits(input.move.x, 1.0, "%s: and goes on with the next push" % case)

## The web's cancelled touch (Game._page_cancel): that finger alone is let go of, and the lift that Godot sends after it is no
## tap; the thumb on the joystick goes on.
func test_godot_a_cancelled_touch_lets_go_of_that_finger_alone_and_makes_no_tap() -> void:
	var input: SvInput = _keyboard_input()
	input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0)
	input.joystick_enabled = true
	input.set_button("bark", "action", 150.0, 300.0, 15.0, true)
	input.handle_event(_touch(0, true, 50.0, 300.0), 1.0)
	input.handle_event(_drag(0, 50.0, 278.0), 1.1)
	input.handle_event(_touch(1, true, 150.0, 300.0), 1.2)
	input.handle_event(_touch(2, true, 150.0, 60.0), 1.3)
	input.cancel_touch(1, 1.4)
	input.cancel_touch(2, 1.4)
	input.cancel_touch(7, 1.4)
	check(not input.buttons["bark"].pressed, "the button let go of")
	input.handle_event(_touch(1, false, 150.0, 300.0), 1.4)
	input.handle_event(_touch(2, false, 150.0, 60.0), 1.4)
	check_eq(_pairs(input.peek_taps()), [], "no tap")
	input.update(1.0 / 60.0)
	check_bits(input.move.y, -1.0, "the thumb still drives him")

## Only that thumb: a finger outside the joystick's side, one that went down with the joystick on (the second beside the
## thumb that drives), and one put down beside a thumb that kept the joystick through the card stay taps for good.
func test_godot_no_other_finger_takes_the_joystick_when_a_card_goes() -> void:
	var input: SvInput = _keyboard_input()
	input.joystick_zone = InputTypes.Zone.new(0.0, 0.0, 100.0, 400.0)
	input.joystick_enabled = false
	input.handle_event(_touch(0, true, 150.0, 300.0), 1.0)
	input.joystick_enabled = true
	input.handle_event(_drag(0, 128.0, 300.0), 1.1)
	input.update(1.0 / 60.0)
	check(not input.joystick.active, "a finger that pushes on the other side")
	input.handle_event(_touch(1, true, 50.0, 300.0), 2.0)
	input.handle_event(_touch(2, true, 60.0, 200.0), 2.1)
	input.handle_event(_touch(1, false, 50.0, 300.0), 2.2)
	input.handle_event(_drag(2, 82.0, 200.0), 2.3)
	input.update(1.0 / 60.0)
	check(not input.joystick.active, "the second finger, pushing once the first lifts")
	input.handle_event(_touch(2, false, 60.0, 200.0), 2.3)
	# The thumb on the joystick through the card keeps it; the one put down beside it meanwhile never takes it.
	input.handle_event(_touch(1, true, 50.0, 300.0), 3.0)
	input.joystick_enabled = false
	input.joystick.active = false
	input.handle_event(_touch(2, true, 60.0, 200.0), 3.1)
	input.joystick_enabled = true
	input.update(1.0 / 60.0)
	input.handle_event(_drag(2, 90.0, 200.0), 3.2)
	input.handle_event(_drag(1, 50.0, 278.0), 3.2)
	input.update(1.0 / 60.0)
	check(input.move.x == 0.0 and input.move.y == -1.0, "the first thumb drives him")
	input.handle_event(_touch(1, false, 50.0, 278.0), 3.3)
	input.update(1.0 / 60.0)
	check(not input.joystick.active, "lifted: nobody drives him")

func _mouse(button: MouseButton, pressed: bool, x: float, y: float) -> InputEventMouseButton:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = Vector2(x, y)
	return e

func test_godot_the_mouse_is_one_pointer_down_with_its_first_button_up_with_its_last() -> void:
	var input: SvInput = _keyboard_input()
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, true, 40.0, 60.0), 1.0)
	check(not input.using_touch, "a mouse: no touch hints")
	check_eq(_pairs(input.peek_presses()), [[40.0, 60.0]])
	# A second button while the first is held: no second press (one pointer); the first coming up: no tap yet.
	input.handle_event(_mouse(MOUSE_BUTTON_RIGHT, true, 41.0, 60.0), 1.05)
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, false, 42.0, 60.0), 1.1)
	check_eq(_pairs(input.peek_presses()), [[40.0, 60.0]])
	check_eq(_pairs(input.peek_taps()), [])
	# The last button up: the tap, where the pointer was last seen.
	input.handle_event(_mouse(MOUSE_BUTTON_RIGHT, false, 43.0, 60.0), 1.15)
	check_eq(_pairs(input.peek_taps()), [[42.0, 60.0]])
	# A move with no button held does nothing (no pointer down).
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = Vector2(80.0, 80.0)
	input.handle_event(motion, 1.2)
	check_eq(_pairs(input.peek_taps()), [[42.0, 60.0]])
	# A mouse drag past the slop is no tap.
	input.clear_pending()
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, true, 40.0, 60.0), 2.0)
	motion.position = Vector2(90.0, 60.0)
	input.handle_event(motion, 2.05)
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, false, 90.0, 60.0), 2.1)
	check_eq(_pairs(input.peek_presses()), [[40.0, 60.0]])
	check_eq(_pairs(input.peek_taps()), [])

func test_godot_the_wheel_does_nothing() -> void:
	var input: SvInput = _keyboard_input()
	input.handle_event(_mouse(MOUSE_BUTTON_WHEEL_UP, true, 40.0, 60.0), 1.0)
	input.handle_event(_mouse(MOUSE_BUTTON_WHEEL_UP, false, 40.0, 60.0), 1.0)
	input.handle_event(_mouse(MOUSE_BUTTON_WHEEL_DOWN, true, 40.0, 60.0), 1.1)
	check_eq(_pairs(input.peek_presses()), [])
	check_eq(_pairs(input.peek_taps()), [])
	# The wheel between a button's down and up changes nothing either.
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, true, 40.0, 60.0), 2.0)
	input.handle_event(_mouse(MOUSE_BUTTON_WHEEL_DOWN, true, 40.0, 60.0), 2.05)
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, false, 40.0, 60.0), 2.1)
	check_eq(_pairs(input.peek_presses()), [[40.0, 60.0]])
	check_eq(_pairs(input.peek_taps()), [[40.0, 60.0]])

## The TS hears a pointerdown only on the canvas: a finger or a click going down off it (the black bars, the notch)
## starts nothing, and that pointer's moves and up find nothing either.
func test_godot_a_pointer_going_down_off_the_canvas_starts_nothing() -> void:
	var input: SvInput = SvInput.new()
	input.attach(func(x: float, y: float) -> SvProjection.Vec2: return SvProjection.Vec2.new(x - 10.0, y),
		func(cx: float, _cy: float) -> bool: return cx >= 10.0 and cx < 210.0)
	input.joystick_zone = InputTypes.Zone.new(-100.0, 0.0, 400.0, 400.0)
	input.joystick_enabled = true
	var down: InputEventScreenTouch = InputEventScreenTouch.new()
	down.index = 0
	down.position = Vector2(5.0, 100.0)
	down.pressed = true
	input.handle_event(down, 1.0)
	check(not input.using_touch, "off the canvas: not seen")
	check(not input.joystick.active, "off the canvas: no joystick")
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(50.0, 100.0)
	input.handle_event(drag, 1.05)
	var up: InputEventScreenTouch = InputEventScreenTouch.new()
	up.index = 0
	up.position = Vector2(50.0, 100.0)
	input.handle_event(up, 1.1)
	check(not input.joystick.active, "its drag and up: nothing")
	check_eq(_pairs(input.peek_presses()), [])
	check_eq(_pairs(input.peek_taps()), [])
	# The mouse: its first button off the canvas, a second one on it (a chord: no down), both up: nothing.
	input.joystick_enabled = false
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, true, 215.0, 60.0), 2.0)
	input.handle_event(_mouse(MOUSE_BUTTON_RIGHT, true, 100.0, 60.0), 2.05)
	input.handle_event(_mouse(MOUSE_BUTTON_RIGHT, false, 100.0, 60.0), 2.1)
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, false, 100.0, 60.0), 2.15)
	check_eq(_pairs(input.peek_presses()), [])
	check_eq(_pairs(input.peek_taps()), [])
	# On the canvas (its left edge in, its right edge out): a press and a tap, mapped.
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, true, 10.0, 60.0), 3.0)
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, false, 10.0, 60.0), 3.1)
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, true, 210.0, 60.0), 3.2)
	input.handle_event(_mouse(MOUSE_BUTTON_LEFT, false, 210.0, 60.0), 3.3)
	check_eq(_pairs(input.peek_presses()), [[0.0, 60.0]])
	check_eq(_pairs(input.peek_taps()), [[0.0, 60.0]])

func test_godot_the_key_code_table() -> void:
	var cases: Array = [
		[KEY_SPACE, "Space"], [KEY_ENTER, "Enter"], [KEY_KP_ENTER, "NumpadEnter"], [KEY_J, "KeyJ"], [KEY_X, "KeyX"],
		[KEY_B, "KeyB"], [KEY_U, "KeyU"], [KEY_I, "KeyI"], [KEY_Q, "KeyQ"], [KEY_TAB, "Tab"], [KEY_K, "KeyK"],
		[KEY_ESCAPE, "Escape"], [KEY_P, "KeyP"], [KEY_UP, "ArrowUp"], [KEY_W, "KeyW"], [KEY_DOWN, "ArrowDown"],
		[KEY_S, "KeyS"], [KEY_LEFT, "ArrowLeft"], [KEY_A, "KeyA"], [KEY_RIGHT, "ArrowRight"], [KEY_D, "KeyD"],
		[KEY_Z, "KeyZ"], [KEY_0, "Digit0"], [KEY_9, "Digit9"], [KEY_KP_0, "Numpad0"], [KEY_KP_9, "Numpad9"],
		[KEY_F1, "F1"], [KEY_F12, "F12"], [KEY_F13, "F13"], [KEY_F24, "F24"], [KEY_BACKSPACE, "Backspace"],
		[KEY_APOSTROPHE, "Quote"], [KEY_QUOTELEFT, "Backquote"], [KEY_KP_PERIOD, "NumpadDecimal"], [KEY_NONE, ""],
	]
	var seen: Dictionary[String, bool] = {}
	for c: Array in cases:
		var code: String = KeyboardDevice.code_of(c[0], KEY_LOCATION_UNSPECIFIED)
		check_eq(code, c[1], "key %d" % c[0])
		seen[code] = true
	for code: String in KeyboardDevice.KEY_ACTIONS.keys():
		check(seen.has(code), "%s comes from a Godot key" % code)
	check_eq(KeyboardDevice.code_of(KEY_SHIFT, KEY_LOCATION_LEFT), "ShiftLeft")
	check_eq(KeyboardDevice.code_of(KEY_SHIFT, KEY_LOCATION_RIGHT), "ShiftRight")
	check_eq(KeyboardDevice.code_of(KEY_SHIFT, KEY_LOCATION_UNSPECIFIED), "ShiftLeft")
	check_eq(KeyboardDevice.code_of(KEY_CTRL, KEY_LOCATION_RIGHT), "ControlRight")
	check_eq(KeyboardDevice.code_of(KEY_ALT, KEY_LOCATION_LEFT), "AltLeft")
	check_eq(KeyboardDevice.code_of(KEY_META, KEY_LOCATION_RIGHT), "MetaRight")
	# The letters and the keypad's other keys never take the side.
	check_eq(KeyboardDevice.code_of(KEY_A, KEY_LOCATION_RIGHT), "KeyA")

func test_godot_buttons_are_hit_in_their_insertion_order_and_keep_their_place_and_state_when_set_again() -> void:
	var input: SvInput = _keyboard_input()
	input.set_button("pee", "pee", 50.0, 50.0, 20.0, true)
	input.set_button("bark", "action", 60.0, 50.0, 20.0, true)
	input._pointer.on_pointer_down(5, "touch", 58.0, 50.0, 1.0)
	check(input.buttons["pee"].pressed, "the first one under the finger")
	check(not input.buttons["bark"].pressed, "not the second")
	check(input.consume("pee"), "its action")
	# Set again (moved, a new object): still first, still pressed; lifting the finger releases the new one.
	var before: InputTypes.VirtualButton = input.buttons["pee"]
	input.set_button("pee", "pee", 52.0, 50.0, 20.0, true)
	check(input.buttons["pee"] != before, "a new object")
	check(input.buttons["pee"].pressed, "the pressed state kept")
	check_eq(input.buttons.keys(), ["pee", "bark"])
	input._pointer.on_pointer_up(5, 1.1, false)
	check(not input.buttons["pee"].pressed, "released")
	check_eq(_pairs(input.peek_taps()), [], "a button is no tap")
	# A disabled button lets the finger through.
	input.set_button("pee", "pee", 52.0, 50.0, 20.0, false)
	input._pointer.on_pointer_down(6, "touch", 52.0, 50.0, 2.0)
	check(not input.buttons["pee"].pressed, "disabled")
	check(input.buttons["bark"].pressed, "the next one")
	check(input.action_held, "the action button held")
	# The RUN button in TAP ON/OFF switches running on, and the focus lost lets go of everything.
	_with_run(input, "toggle")
	input.set_button("run", "run", 200.0, 200.0, 10.0, true)
	input._pointer.on_pointer_down(7, "touch", 200.0, 200.0, 2.1)
	check(input.run_on, "RUN latched")
	check(input.consume("run"), "the run action")
	input._keyboard.on_key("KeyI", true, false)
	check(input.guard_held, "I held")
	input.release_all()
	check(not input.guard_held, "keys let go")
	check(not input.buttons["bark"].pressed and not input.buttons["run"].pressed, "buttons let go")
	check(input.run_on, "the latch stays (the TS releaseAll leaves it)")
