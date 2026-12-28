## Port of tests/touchControls.test.ts
extends TestCase
## Every it() of tests/touchControls.test.ts, on the real nodes (the TS test mocks PIXI and PixelText; here the
## controls are built whole, with the registered textures and the baked font), and the fixtures of area `touch`
## (scripts/godot/dump/touch.dump.ts, computed in the harness's Chromium with real PIXI): the layouts over a grid of views
## (exact), the PEE droplets' places (Math.round of Math.cos / Math.sin values), and a scripted TouchControls run whose
## observable state after every call (buttons, the Input's button table and zones, captions, droplets, hints, the streak,
## and every Graphics' contents against PIXI's GraphicsContext) is compared call by call; the RUN button's drawn chevrons
## (no RUN icon, a branch the run never reaches) and the buttons' sprites (place, drawn offset, size) as PIXI has them.
## The briefing's touch hint (BriefingScene.touch_hint, godot/src/ui/screens/briefing_scene.gd) came with its screen in
## phase 06.

## Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet.
const LANDSCAPE_VIEWS: Array[Array] = [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0]]

## Nodes a test made (freed at its end: nodes outside the tree are not freed by reference counting).
var _made: Array[Node] = []

func _init() -> void:
	# The textures the buttons show (peeIcon, barkIcon, drop, the RUN icon), built as the game builds them.
	if not Textures.textures.has("drop_0") or not Textures.textures.has("runIcon_0"):
		Build.build_global_textures("current")

func _free_made() -> void:
	for n: Node in _made:
		n.free()
	_made = []

func _controls(input: SvInput) -> TouchControls:
	var c: TouchControls = TouchControls.new(input)
	_made.append(c)
	return c

## A ControlSettings (the TS object literal).
static func _settings(swipe_up: String, swipe_down: String, double_tap: String, run: String, switcher: bool,
		hand: String) -> Settings.ControlSettings:
	var c: Settings.ControlSettings = Settings.ControlSettings.new()
	c.swipe_up = swipe_up
	c.swipe_down = swipe_down
	c.double_tap = double_tap
	c.run = run
	c.switcher = switcher
	c.hand = hand
	return c

## Gestures bound to the switcher (swipe up), RUN (swipe down) and BARK (double tap): `{ ...SWITCH_RUN_BARK, run,
## switcher, hand }`.
static func _switch_run_bark(run: String = "hold", switcher: bool = true, hand: String = "right") -> Settings.ControlSettings:
	return _settings("switch", "run", "bark", run, switcher, hand)

## A gesture made on the touch screen, through Input's own path (bound action + streak).
static func _gesture(input: SvInput, kind: String, x: float = 180.0, y: float = 300.0) -> void:
	input.fire_gesture(kind, x, y)

static func _swipe_up(input: SvInput, x: float = 180.0, y: float = 300.0) -> void:
	_gesture(input, "swipeUp", x, y)

## Whether the controls show a gesture's streak and its word now.
static func _streak_shown(controls: TouchControls) -> bool:
	return controls.streak_text.visible

## A story walk's controls on a phone: touch seen, the controls on, as StoryControls.setControls leaves them. `knight`
## null: left out.
func _story_controls(knight: Variant = null, run: bool = true, modes: float = 1.0) -> Array:
	var input: SvInput = SvInput.new()
	input.using_touch = true
	var controls: TouchControls = _controls(input)
	controls.set_layout(TouchControls.ButtonLayout.new(140, 380, 15, 174, 390, 19, 155, 350, 15),
		TouchLayout.TouchView.new(200, 430, 70))
	controls.configure(false, "BARK", run, true, knight)
	controls.set_action_mode("bark", "BARK", 0, modes)
	controls.set_enabled(true)
	return [input, controls]

func _words(controls: TouchControls) -> Array:
	var out: Array = []
	out.assign(controls.hint_words)
	return out

# --- describe('the streak of a gesture') -----------------------------------------------------------------------------

func test_is_drawn_where_a_gesture_is_made() -> void:
	var s: Array = _story_controls(true)
	var input: SvInput = s[0]
	var controls: TouchControls = s[1]
	controls.update()
	check_eq(_streak_shown(controls), false)
	_swipe_up(input)
	controls.update()
	check_eq(_streak_shown(controls), true)
	_free_made()

func test_is_not_drawn_again_by_the_next_scenes_controls() -> void:
	var s: Array = _story_controls(true)
	var input: SvInput = s[0]
	var before: TouchControls = s[1]
	_swipe_up(input)
	before.update()
	check_eq(_streak_shown(before), true)
	# The scene changes: its controls are made anew over the same Input.
	var after: TouchControls = _controls(input)
	after.configure(false, "BARK", null, true, true)
	after.update()
	check_eq(_streak_shown(after), false)
	# A gesture made in the new scene still shows.
	_swipe_up(input, 170, 320)
	after.update()
	check_eq(_streak_shown(after), true)
	_free_made()

# --- describe('phone controls offer only what works') ----------------------------------------------------------------

func test_before_the_armour_no_sword_or_shield_hint_and_a_swipe_up_leaves_no_streak() -> void:
	var s: Array = _story_controls()
	var input: SvInput = s[0]
	var controls: TouchControls = s[1]
	controls.update()
	check_eq(_words(controls), ["BARK"])
	_swipe_up(input)
	controls.update()
	check_eq(_streak_shown(controls), false)
	# The action still fires: the walk decides what it does (in Level 2 it says where the sword is).
	check_eq(input.consume("strike"), true)
	# The double tap barks, and shows it.
	_gesture(input, "doubleTap")
	controls.update()
	check_eq(_streak_shown(controls), true)
	_free_made()

func test_a_knight_sword_shield_and_bark_and_the_swipe_up_shows() -> void:
	var s: Array = _story_controls(true)
	var input: SvInput = s[0]
	var controls: TouchControls = s[1]
	controls.update()
	check_eq(_words(controls), ["SWORD", "SHIELD", "BARK"])
	_swipe_up(input)
	controls.update()
	check_eq(_streak_shown(controls), true)
	_free_made()

func test_the_hints_follow_the_armour_configured_again_as_a_knight_the_rows_come_back() -> void:
	var s: Array = _story_controls()
	var controls: TouchControls = s[1]
	controls.update()
	check_eq(_words(controls), ["BARK"])
	controls.configure(false, "BARK", null, true, true)
	controls.set_action_mode("bark", "BARK", 0, 3)
	controls.update()
	check_eq(_words(controls), ["SWORD", "SHIELD", "BARK"])
	_free_made()

func test_switch_only_with_a_switcher_on_screen_run_only_where_run_is_shown() -> void:
	var one: Array = _story_controls(true, true, 1)
	(one[0] as SvInput).apply_controls(_switch_run_bark())
	(one[1] as TouchControls).update()
	check_eq(_words(one[1]), ["RUN", "BARK"])
	var many: Array = _story_controls(true, false, 3)
	(many[0] as SvInput).apply_controls(_switch_run_bark())
	(many[1] as TouchControls).update()
	check_eq(_words(many[1]), ["SWITCH", "BARK"])
	# The switcher switched off in CONTROLS: no SWITCH either.
	(many[0] as SvInput).apply_controls(_switch_run_bark("hold", false))
	(many[1] as TouchControls).update()
	check_eq(_words(many[1]), ["BARK"])
	_free_made()

func test_the_green_zone_no_hints_a_swipe_up_sword_leaves_no_streak_the_double_tap_bark_does() -> void:
	var input: SvInput = SvInput.new()
	input.using_touch = true
	var controls: TouchControls = _controls(input)
	controls.set_enabled(true)
	controls.update()
	check_eq(_words(controls), [])
	_swipe_up(input)
	controls.update()
	check_eq(_streak_shown(controls), false)
	_gesture(input, "doubleTap")
	controls.update()
	check_eq(_streak_shown(controls), true)
	_free_made()

# --- describe('RUN: PUSH STICK (the default) has no RUN button') -----------------------------------------------------

## The RUN button: drawn, and live under a finger.
static func _run_button(input: SvInput, controls: TouchControls) -> Dictionary:
	var b: InputTypes.VirtualButton = input.buttons.get("run")
	return {"shown": controls._run_btn.visible, "live": b != null and b.enabled}

func test_a_walk_where_he_may_run_no_run_button_no_run_gesture_hint_or_streak() -> void:
	var s: Array = _story_controls(true, true, 1)
	var input: SvInput = s[0]
	var controls: TouchControls = s[1]
	input.apply_controls(_switch_run_bark("stick"))
	controls.update()
	check_eq(_run_button(input, controls), {"shown": false, "live": false})
	check_eq(_words(controls), ["BARK"])
	_gesture(input, "swipeDown")
	controls.update()
	check_eq(_streak_shown(controls), false)
	check_eq(input.run_on, false)
	_free_made()

func test_controls_changed_mid_walk_the_pause_menu_hold_brings_the_button_back_push_stick_takes_it_away() -> void:
	var s: Array = _story_controls(true, true, 1)
	var input: SvInput = s[0]
	var controls: TouchControls = s[1]
	controls.update()
	check_eq(_run_button(input, controls), {"shown": false, "live": false})
	input.apply_controls(_switch_run_bark())
	controls.update()
	check_eq(_run_button(input, controls), {"shown": true, "live": true})
	check_eq(_words(controls), ["RUN", "BARK"])
	input.apply_controls(_switch_run_bark("stick"))
	controls.update()
	check_eq(_run_button(input, controls), {"shown": false, "live": false})
	check_eq(_words(controls), ["BARK"])
	_free_made()

## Godot-only: RUN held (RUN: HOLD), or the round button (a shield up), through a card or a line: held again once the
## controls are back, as the thumb on the joystick drives him again; nothing is triggered a second time.
func test_godot_a_button_held_through_a_card_is_held_again_once_the_controls_are_back() -> void:
	var s: Array = _story_controls(true, true, 3)
	var input: SvInput = s[0]
	var controls: TouchControls = s[1]
	input.apply_controls(_switch_run_bark("hold"))
	controls.update()
	for id: String in ["run", "bark"]:
		var b: InputTypes.VirtualButton = input.buttons[id]
		input._pointer.on_pointer_down(3, "touch", b.x, b.y, 1.0)
		check(b.pressed, "%s held" % id)
		input.consume_any(["run", "action"])
		controls.set_enabled(false)
		check(not b.pressed, "%s: not while the card is up" % id)
		controls.set_enabled(true)
		check(b.pressed, "%s: held again" % id)
		check(not input.consume_any(["run", "action"]), "%s: not a second press" % id)
		check(input.run_held if id == "run" else input.action_held, "%s: he runs, or holds the shield" % id)
		input._pointer.on_pointer_up(3, 1.5, false)
		check(not b.pressed, "%s lifted" % id)
		controls.set_enabled(false)
		controls.set_enabled(true)
		check(not b.pressed, "%s: lifted, not held by the next card's end" % id)
		# Lifted while the card was up: not held.
		input._pointer.on_pointer_down(3, "touch", b.x, b.y, 2.0)
		controls.set_enabled(false)
		input._pointer.on_pointer_up(3, 2.5, false)
		controls.set_enabled(true)
		check(not b.pressed, "%s: lifted during the card" % id)
	# Taken away meanwhile (PUSH STICK chosen in the pause): not held.
	var run: InputTypes.VirtualButton = input.buttons["run"]
	input._pointer.on_pointer_down(3, "touch", run.x, run.y, 3.0)
	controls.set_enabled(false)
	input.apply_controls(_switch_run_bark("stick"))
	controls.update()
	controls.set_enabled(true)
	check(not input.buttons["run"].pressed and not input.run_held, "no RUN button any more")
	_free_made()

func test_a_walking_pace_walk_keeps_run_hidden_in_every_mode_the_controls_off_take_it_away_too() -> void:
	for run: String in ["stick", "hold", "toggle"]:
		var w: Array = _story_controls(null, false)
		(w[0] as SvInput).apply_controls(_switch_run_bark(run))
		(w[1] as TouchControls).update()
		check_eq(_run_button(w[0], w[1]), {"shown": false, "live": false}, run)
	var s: Array = _story_controls()
	var input: SvInput = s[0]
	var controls: TouchControls = s[1]
	input.apply_controls(_switch_run_bark())
	controls.update()
	controls.set_enabled(false)
	check_eq(_run_button(input, controls)["live"], false)
	controls.set_enabled(true)
	check_eq(_run_button(input, controls)["live"], true)
	input.apply_controls(_switch_run_bark("stick"))
	controls.update()
	controls.set_enabled(false)
	controls.set_enabled(true)
	check_eq(_run_button(input, controls)["live"], false)
	_free_made()

func test_the_briefing_s_touch_hint_says_how_run_works_now_in_lines_that_fit_the_narrowest_screen() -> void:
	check_eq(BriefingScene.touch_hint(false, "stick"), "LEFT: DRAG TO MOVE\nDRAG FAR TO RUN\nBUTTONS: PEE, BARK")
	check_eq(BriefingScene.touch_hint(true, "stick"), "RIGHT: DRAG TO MOVE\nDRAG FAR TO RUN\nBUTTONS: PEE, BARK")
	check_eq(BriefingScene.touch_hint(false, "hold"), "LEFT: DRAG TO MOVE\nBUTTONS: PEE, BARK, RUN\nHOLD RUN TO RUN")
	check_eq(BriefingScene.touch_hint(false, "toggle"), "LEFT: DRAG TO MOVE\nBUTTONS: PEE, BARK, RUN\nTAP RUN: ON / OFF")
	for hand: bool in [false, true]:
		for run: String in ["stick", "hold", "toggle"]:
			for line: String in BriefingScene.touch_hint(hand, run).split("\n"):
				check(line.length() <= 23, line)

# --- describe("the PEE button's droplets") ---------------------------------------------------------------------------

## A droplet's box on screen (its sprite, by its anchor), the PEE button being at (x, y): [x0, y0, x1, y1].
static func _box(d: Sprite2D, x: float, y: float) -> PackedFloat64Array:
	var drop: Manifest.SpriteDef = Manifest.SPRITES["drop"]
	var x0: float = x + d.position.x - drop.anchor_x
	var y0: float = y + d.position.y - drop.anchor_y
	return PackedFloat64Array([x0, y0, x0 + drop.w, y0 + drop.h])

## Distance from a circle's centre to the nearest point of a box.
static func _reach(b: PackedFloat64Array, cx: float, cy: float) -> float:
	return JsMath.hypot(JsMath.max(JsMath.max(b[0] - cx, 0.0), cx - b[2]), JsMath.max(JsMath.max(b[1] - cy, 0.0), cy - b[3]))

## The droplets of the Green Zone's layout on a `w` x `h` view (RUN shown: the hold mode, with its
## energy ring): one for each pee he holds, clear of each other, of every button and of the edge.
func _check_drops(w: float, h: float, hand: String) -> void:
	var input: SvInput = SvInput.new()
	input.apply_controls(_switch_run_bark("hold", false, hand))
	var controls: TouchControls = _controls(input)
	# The Green Zone's layout (GameScene.resize): upright as always, sideways in from the edges.
	var touch: TouchLayout.Layout = TouchLayout.green_zone_touch_layout(w, h)
	controls.set_layout(touch.buttons, touch.view)
	controls.configure(true, "BARK", null, false)
	controls.set_pee_charges(Config.BLADDER.MAX_CHARGES, Config.BLADDER.MAX_CHARGES, 0)
	var pee: Vector2 = controls._pee_btn.position
	var drops: Array[PackedFloat64Array] = []
	for d: Sprite2D in controls._pee_btn._drops:
		drops.append(_box(d, pee.x, pee.y))
	var where: String = "%s x %s px, %s hand" % [w, h, hand]
	check_eq(drops.size(), 5, where)
	# On the joystick's side of the button.
	for d: PackedFloat64Array in drops:
		check(d[0] < pee.x if hand == "right" else d[2] > pee.x, where)
	for k: int in drops.size():
		for j: int in range(k + 1, drops.size()):
			var a: PackedFloat64Array = drops[k]
			var b: PackedFloat64Array = drops[j]
			check(a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1], "%s: droplets %d and %d overlap" % [where, k, j])
	# Clear of each ring: PEE's regen arc (r + 2.5), BARK's ring (r + 0.5), RUN's energy ring (r + 3).
	var rings: Array[Array] = [
		["PEE", pee.x, pee.y, 15.0 + 2.5],
		["BARK", controls._bark_btn.position.x, controls._bark_btn.position.y, 17.0 + 0.5],
		["RUN", controls._run_btn.position.x, controls._run_btn.position.y, 15.0 + 3.0],
	]
	for d: PackedFloat64Array in drops:
		for r: Array in rings:
			check(_reach(d, r[1], r[2]) > float(r[3]), "%s: a droplet touches %s" % [where, r[0]])
		check(d[0] >= 1.0 and d[2] <= w - 1.0 and d[3] <= h - 1.0, "%s: a droplet off the screen" % where)

func test_one_for_each_pee_he_holds_clear_of_each_other_of_every_button_and_of_the_screen_edge_right_and_left_handed() -> void:
	for w: float in [192.0, 216.0, 270.0]:
		for hand: String in ["right", "left"]:
			_check_drops(w, 400, hand)
	_free_made()

func test_the_same_on_a_phone_or_a_tablet_held_sideways() -> void:
	for v: Array in LANDSCAPE_VIEWS:
		for hand: String in ["right", "left"]:
			_check_drops(v[0], v[1], hand)
	_free_made()

# --- The fixtures: the layouts -----------------------------------------------------------------------------------------

func _check_buttons(b: TouchControls.ButtonLayout, want: Array, what: String) -> void:
	var got: Array[float] = [b.pee_x, b.pee_y, b.pee_r, b.bark_x, b.bark_y, b.bark_r, b.run_x, b.run_y, b.run_r]
	if want.size() > 9:
		got.append_array([b.switch_x, b.switch_y, b.switch_r])
	else:
		check(is_nan(b.switch_x) and is_nan(b.switch_y) and is_nan(b.switch_r), "%s: no switcher" % what)
	check_eq(got.size(), want.size(), what)
	for k: int in mini(got.size(), want.size()):
		check_bits(got[k], Fixtures.num(want[k]), "%s [%d]" % [what, k])

func _check_numbers(got: Array, want: Array, what: String) -> void:
	check_eq(got.size(), want.size(), what)
	for k: int in mini(got.size(), want.size()):
		check_bits(float(got[k]), Fixtures.num(want[k]), "%s [%d]" % [what, k])

static func _zone_numbers(z: InputTypes.Zone) -> Array[float]:
	return [z.x, z.y, z.w, z.h]

func test_fixture_layouts() -> void:
	var f: Dictionary = Fixtures.load("touch/layouts")
	var views: Array = f["views"]
	var cases: Array = f["cases"]
	check_eq(views.size(), cases.size())
	check(views.size() > 400, "the grid of views (%d)" % views.size())
	var inputs: Array[SvInput] = []
	var hands: Array[TouchControls] = []
	for hand: String in ["right", "left"]:
		var input: SvInput = SvInput.new()
		input.apply_controls(_settings("sword", "shield", "bark", "stick", true, hand))
		inputs.append(input)
		hands.append(_controls(input))
	for k: int in mini(views.size(), cases.size()):
		var w: float = Fixtures.num(views[k][0])
		var h: float = Fixtures.num(views[k][1])
		var c: Array = cases[k]
		var at: String = "%s x %s" % [w, h]
		var gz: TouchLayout.Layout = TouchLayout.green_zone_touch_layout(w, h)
		var story: TouchLayout.Layout = TouchLayout.story_touch_layout(w, h)
		check(gz.view.w == w and gz.view.h == h and gz.view.top == 60.0, "%s: the Green Zone's view" % at)
		check(story.view.w == w and story.view.h == h and story.view.top == 70.0, "%s: the story's view" % at)
		_check_buttons(gz.buttons, c[0], "%s: greenZoneTouchLayout" % at)
		_check_buttons(story.buttons, c[1], "%s: storyTouchLayout" % at)
		var gr: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, false)
		var gl: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, true)
		_check_numbers([gr.x, gr.y], c[2], "%s: ghostJoystickAt right" % at)
		_check_numbers([gl.x, gl.y], c[3], "%s: ghostJoystickAt left" % at)
		var placed: Array = c[4]
		var n: int = 0
		for t: TouchLayout.Layout in [gz, story]:
			for hk: int in 2:
				var input: SvInput = inputs[hk]
				var controls: TouchControls = hands[hk]
				controls.set_layout(t.buttons, t.view)
				var zones: TouchLayout.Zones = TouchLayout.thumb_zones(t.view, hk == 1)
				var p: SvProjection.Vec2 = TouchLayout.gesture_hints_at(controls._layout, input.gesture_zone, t.view, hk == 1)
				var got: Array[float] = []
				got.append_array(_zone_numbers(input.joystick_zone))
				got.append_array(_zone_numbers(input.gesture_zone))
				got.append_array([p.x, p.y])
				_check_numbers(got, placed[n], "%s: %s, %s hand" % [at, "gz" if n < 2 else "story", "left" if hk == 1 else "right"])
				var direct: Array[float] = []
				direct.append_array(_zone_numbers(zones.joystick))
				direct.append_array(_zone_numbers(zones.gesture))
				check_eq(direct, got.slice(0, 8), "%s: thumbZones as set_layout set them" % at)
				n += 1
		var zr: InputTypes.Zone = TouchLayout.thumb_zones(gz.view, false).gesture
		var zl: InputTypes.Zone = TouchLayout.thumb_zones(gz.view, true).gesture
		var r0: SvProjection.Vec2 = TouchLayout.gesture_hints_at(gz.buttons, zr, gz.view, false)
		var r1: SvProjection.Vec2 = TouchLayout.gesture_hints_at(gz.buttons, zl, gz.view, true)
		_check_numbers([r0.x, r0.y, r1.x, r1.y], c[5], "%s: gestureHintsAt, no switcher" % at)
	_free_made()

func test_hint_constants() -> void:
	check_bits(TouchLayout.HINT_W, 58.0)
	check_bits(TouchLayout.HINTS_H, 32.0)
	check_bits(TouchLayout.HINTS_SIDEWAYS_BOTTOM, 8.0)

# --- The fixtures: the droplets ---------------------------------------------------------------------------------------

func test_fixture_drops() -> void:
	var cases: Array = Fixtures.load("touch/drops")
	check(cases.size() > 100, "radii (%d)" % cases.size())
	var b: TouchButtons.TouchButton = TouchButtons.TouchButton.new("pee")
	var drops: Array[Sprite2D] = b._drops
	check_eq(drops.size(), 5)
	var on_edge: Array[String] = []
	for c: Array in cases:
		var r: float = Fixtures.num(c[0])
		var raw: Array = c[3]
		var steps: float = JsMath.max(1.0, float(drops.size() - 1))
		for mirrored: bool in [false, true]:
			b.place_drops(r, mirrored)
			var want: Array = c[2] if mirrored else c[1]
			for k: int in drops.size():
				var a: float = PI * (1.0 + (0.52 * float(k)) / steps)
				var vx: float = JsMath.cos(a) * (r + 8.0)
				var vy: float = JsMath.sin(a) * (r + 8.0)
				var wx: float = Fixtures.num(raw[k * 2])
				var wy: float = Fixtures.num(raw[k * 2 + 1])
				check_near(vx, wx, "r %s droplet %d: cos" % [r, k])
				check_near(vy, wy, "r %s droplet %d: sin" % [r, k])
				var got: Array[float] = [drops[k].position.x, drops[k].position.y]
				var raws: Array[float] = [wx, wy]
				var mine: Array[float] = [vx, vy]
				for i: int in 2:
					# A value that differs from the TS's (within the tolerance) and sits within it of a .5 boundary may
					# round the other way (README, section 6): listed, not compared. The same bits round the same (the
					# first droplet's cos(PI) is -1 on both sides: r + 8 halves are real ties, rounded up on both).
					var half: float = floorf(raws[i]) + 0.5
					if JsNumber.raw(mine[i]) != JsNumber.raw(raws[i]) and TestCase.near(raws[i], half):
						on_edge.append("r %s droplet %d [%d]: %s" % [r, k, i, raws[i]])
						continue
					check_bits(got[i], Fixtures.num(want[k * 2 + i]), "r %s droplet %d [%d], mirrored %s" % [r, k, i, mirrored])
	# None so far; a value listed here rounds on a boundary within the tolerance and was not compared exactly.
	check(on_edge.is_empty(), "droplet values on a rounding boundary: %s" % str(on_edge))
	b.free()

# --- The fixtures: the scripted run ------------------------------------------------------------------------------------

func test_fixture_run() -> void:
	var f: Dictionary = Fixtures.load("touch/run")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	check(ops.size() > 150, "the script's calls (%d)" % ops.size())
	var saved: int = Display.touch_override
	var device: bool = f["touchDevice"]
	var input: SvInput = SvInput.new()
	var controls: TouchControls = null
	var shown: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		var consumed: Variant = null
		match str(op[0]):
			"touch":
				device = op[1]
				controls = null
			"new":
				input = SvInput.new()
				input.using_touch = op[1]
				controls = null
			"controls":
				Display.touch_override = 1 if device else 0
				controls = _controls(input)
				Display.touch_override = saved
			"layout":
				var t: TouchLayout.Layout = (TouchLayout.green_zone_touch_layout(op[2], op[3]) if op[1] == "gz"
					else TouchLayout.story_touch_layout(op[2], op[3]))
				controls.set_layout(t.buttons, t.view)
			"layoutRaw":
				var bs: Array = op[1]
				var v: Array = op[2]
				var l: TouchControls.ButtonLayout = TouchControls.ButtonLayout.new(bs[0], bs[1], bs[2], bs[3], bs[4], bs[5],
					bs[6], bs[7], bs[8])
				if bs.size() > 9:
					l.switch_x = bs[9]
					l.switch_y = bs[10]
					l.switch_r = bs[11]
				controls.set_layout(l, TouchLayout.TouchView.new(v[0], v[1], v[2]))
			"configure":
				controls.configure(op[1], op[2], op[3], op[4], op[5])
			"mode":
				controls.set_action_mode(op[1], op[2], op[3], op[4])
			"enabled":
				controls.set_enabled(op[1])
			"pee":
				controls.set_pee_charges(op[1], op[2], op[3])
			"energy":
				controls.set_energy(op[1], op[2])
			"barkReady":
				controls.set_bark_ready(op[1])
			"settings":
				input.apply_controls(_settings(op[1], op[2], op[3], op[4], op[5], op[6]))
			"gesture":
				input.fire_gesture(op[1], op[2], op[3])
			"update":
				if op[1] == null:
					controls.update()
				else:
					controls.update(op[1])
			"joystick":
				input.joystick.active = op[1]
				input.joystick.base_x = op[2]
				input.joystick.base_y = op[3]
				input.joystick.knob_x = op[4]
				input.joystick.knob_y = op[5]
			"inputUpdate":
				input.update(op[1])
			"press":
				input.buttons[op[1]].pressed = op[2]
			"pressRun":
				input.press_run_button()
			"usingTouch":
				input.using_touch = op[1]
			"consume":
				consumed = input.consume(op[1])
			_:
				check(false, "unknown op %s" % str(op))
		var want: Variant = states[k]
		if want == null:
			check(controls == null, "op %d: no controls in the TS" % k)
			continue
		var before: int = failures.size()
		_check_state("op %d %s" % [k, str(op)], want, controls, input, consumed, gfx)
		if failures.size() > before:
			break
		shown += 1
	Display.touch_override = saved
	check(shown > 150, "states compared (%d)" % shown)
	_free_made()

## The RUN button with no RUN icon (Build.run_icon_texture() null): the drawn chevrons, as the TS draws them. The
## registry's "runIcon_0" is taken out while the button is made, then the registry is rebuilt in its own order.
func test_fixture_chevrons() -> void:
	var f: Dictionary = Fixtures.load("touch/chevrons")
	var map: Dictionary[String, Textures.Tex] = Textures.textures.map
	var keys: Array[String] = map.keys()
	var values: Array[Textures.Tex] = map.values()
	map.erase("runIcon_0")
	var b: TouchButtons.TouchButton = TouchButtons.TouchButton.new("run")
	map.clear()
	for k: int in keys.size():
		map[keys[k]] = values[k]
	check(b._icon is SvGraphics, "the RUN icon is drawn")
	if b._icon is SvGraphics:
		_check_numbers([b._icon.position.x, b._icon.position.y], f["icon"], "the chevrons' place")
		_check_gfx(b._icon as SvGraphics, f["gfx"], "the chevrons")
	check(Build.run_icon_texture() != null, "the registry holds the RUN icon again")
	b.free()

## The round buttons' sprites (icons, droplets) placed and drawn as PIXI draws them: each Sprite2D child in order (the
## caption is a PixelText), its position, its offset (PIXI's -anchor x orig) and its texture's size; the PEE button's
## again after place_drops(15, false) and set_drops(2, 5) (a new texture keeps the first one's anchor fraction).
func test_fixture_sprites() -> void:
	var f: Dictionary = Fixtures.load("touch/sprites")
	var pee: TouchButtons.TouchButton = TouchButtons.TouchButton.new("pee")
	var action: TouchButtons.TouchButton = TouchButtons.TouchButton.new("action")
	var run: TouchButtons.TouchButton = TouchButtons.TouchButton.new("run")
	_check_sprites(pee, f["pee"], "pee")
	_check_sprites(action, f["action"], "action")
	_check_sprites(run, f["run"], "run")
	pee.place_drops(15, false)
	pee.set_drops(2, 5)
	_check_sprites(pee, f["peeAfter"], "pee after set_drops")
	for b: TouchButtons.TouchButton in [pee, action, run]:
		b.free()

func _check_sprites(b: TouchButtons.TouchButton, want: Array, what: String) -> void:
	var got: Array[Sprite2D] = []
	for c: Node in b.get_children():
		if c is Sprite2D:
			got.append(c)
	check_eq(got.size(), want.size(), what + ": sprites")
	for k: int in mini(got.size(), want.size()):
		var s: Sprite2D = got[k]
		var w: Array = want[k]
		var tex: Vector2 = s.texture.get_size()
		_check_numbers([s.position.x, s.position.y, s.offset.x, s.offset.y, tex.x, tex.y],
			[JsMath.fround(w[0]), JsMath.fround(w[1]), JsMath.fround(w[2]), JsMath.fround(w[3]), w[4], w[5]],
			"%s: sprite %d [x, y, offset x, offset y, w, h]" % [what, k])

## A PixelText as the fixture writes it: [text, color, visible, alpha, x, y].
func _check_text(t: PixelText, want: Array, what: String) -> void:
	var text: String = ""
	for span: Dictionary in t.content:
		text += str(span["text"])
	check_eq(text, want[0], what + ": text")
	check_eq(t.style["color"], want[1], what + ": color")
	check_eq(t.visible, want[2], what + ": visible")
	check_bits(t.modulate.a, JsMath.fround(want[3]), what + ": alpha")
	check_bits(t.position.x, JsMath.fround(want[4]), what + ": x")
	check_bits(t.position.y, JsMath.fround(want[5]), what + ": y")

func _check_state(at: String, want: Dictionary, c: TouchControls, input: SvInput, consumed: Variant, gfx: Array) -> void:
	check_eq(c.visible, want["visible"], at + ": visible")
	var btns: Array[TouchButtons.TouchButton] = [c._pee_btn, c._bark_btn, c._run_btn, c._switch_btn]
	for k: int in 4:
		var b: TouchButtons.TouchButton = btns[k]
		var w: Array = want["buttons"][k]
		var what: String = "%s: button %d" % [at, k]
		check_bits(b.position.x, JsMath.fround(w[0]), what + " x")
		check_bits(b.position.y, JsMath.fround(w[1]), what + " y")
		check_eq(b.visible, w[2], what + " visible")
		check_bits(b.modulate.a, JsMath.fround(w[3]), what + " alpha")
	for k: int in 3:
		_check_text(btns[k]._caption, want["captions"][k], "%s: caption %d" % [at, k])
		var icon: Array = want["icons"][k]
		check_eq(btns[k]._icon.visible, icon[0], "%s: icon %d visible" % [at, k])
		check_bits(btns[k]._icon.position.x, JsMath.fround(icon[1]), "%s: icon %d x" % [at, k])
		check_bits(btns[k]._icon.position.y, JsMath.fround(icon[2]), "%s: icon %d y" % [at, k])
	var full: Texture2D = Textures.textures.get_tex("drop_0").texture
	var empty: Texture2D = Textures.textures.get_tex("drop_1").texture
	var drops: Array = want["drops"]
	check_eq(c._pee_btn._drops.size(), drops.size(), at + ": droplets")
	for k: int in mini(drops.size(), c._pee_btn._drops.size()):
		var d: Sprite2D = c._pee_btn._drops[k]
		var w: Array = drops[k]
		check_bits(d.position.x, JsMath.fround(w[0]), "%s: droplet %d x" % [at, k])
		check_bits(d.position.y, JsMath.fround(w[1]), "%s: droplet %d y" % [at, k])
		check_eq(d.visible, w[2], "%s: droplet %d visible" % [at, k])
		check_eq(0.0 if d.texture == full else (1.0 if d.texture == empty else -1.0), w[3], "%s: droplet %d texture" % [at, k])
	var wi: Dictionary = want["input"]
	var table: Array = wi["buttons"]
	var ids: Array = input.buttons.keys()
	check_eq(ids.size(), table.size(), at + ": the Input's buttons")
	for k: int in mini(ids.size(), table.size()):
		var b: InputTypes.VirtualButton = input.buttons[ids[k]]
		var w: Array = table[k]
		var what: String = "%s: input button %s" % [at, ids[k]]
		check_eq([b.id, b.action], [w[0], w[1]], what)
		check_bits(b.x, w[2], what + " x")
		check_bits(b.y, w[3], what + " y")
		check_bits(b.r, w[4], what + " r")
		check_eq([b.enabled, b.pressed], [w[5], w[6]], what + " enabled, pressed")
	_check_numbers(_zone_numbers(input.joystick_zone), wi["joystickZone"], at + ": joystick zone")
	_check_numbers(_zone_numbers(input.gesture_zone), wi["gestureZone"], at + ": gesture zone")
	check_eq([input.joystick_enabled, input.gestures_enabled, input.run_on, input.stick_run, input.run_mode],
		[wi["joystickEnabled"], wi["gesturesEnabled"], wi["runOn"], wi["stickRun"], wi["runMode"]], at + ": the Input's flags")
	check_eq(consumed, want["consumed"], at + ": consume")
	var hints: Array = want["hints"]
	check_eq(c._hints.visible, hints[0], at + ": hints visible")
	check_bits(c._hints.modulate.a, JsMath.fround(hints[1]), at + ": hints alpha")
	for k: int in 3:
		_check_text(c._hints._hint_texts[k], hints[2][k], "%s: hint row %d" % [at, k])
	check_eq(_words(c), want["hintWords"], at + ": hintWords")
	_check_text(c._streak._word, want["streak"], at + ": streak")
	var gs: Dictionary = want["gfx"]
	var graphics: Dictionary[String, SvGraphics] = {
		"joy": c._joy._joy, "peeRing": c._pee_btn._ring, "regen": c._pee_btn._regen, "barkRing": c._bark_btn._ring,
		"modeIcon": c._bark_btn._mode_icon, "runRing": c._run_btn._ring,
		"runIcon": c._run_btn._icon as SvGraphics if c._run_btn._icon is SvGraphics else null,
		"energy": c._run_btn._energy_ring, "switchRing": c._switch_btn._ring, "hints": c._hints._hint_g,
		"streak": c._streak._streak,
	}
	check_eq(graphics.size(), gs.size(), at + ": graphics")
	for key: String in graphics:
		var idx: int = int(gs[key])
		var g: SvGraphics = graphics[key]
		if idx < 0:
			check(g == null, "%s: %s: no Graphics" % [at, key])
			continue
		if g == null:
			check(false, "%s: %s: a Graphics expected" % [at, key])
			continue
		_check_gfx(g, gfx[idx], "%s: %s" % [at, key])

## An SvGraphics' instructions against PIXI's GraphicsContext as the fixture writes it.
func _check_gfx(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.instructions.size(), want.size(), what + ": instructions")
	for k: int in mini(g.instructions.size(), want.size()):
		var ins: SvGraphics.Instruction = g.instructions[k]
		var w: Array = want[k]
		var wh: String = "%s: instruction %d" % [what, k]
		check_eq("stroke" if ins is SvGraphics.Stroke else "fill", w[0], wh)
		check_bits(ins.color, w[1], wh + " color")
		check_bits(ins.alpha, w[2], wh + " alpha")
		if ins is SvGraphics.Stroke:
			check_bits((ins as SvGraphics.Stroke).width, w[3], wh + " width")
		else:
			check(w[3] == null, wh + ": a fill has no width")
		var shapes: Array = w[4]
		check_eq(ins.shapes.size(), shapes.size(), wh + " shapes")
		for j: int in mini(ins.shapes.size(), shapes.size()):
			var s: SvGraphics.Shape = ins.shapes[j]
			var ws: Array = shapes[j]
			var sh: String = "%s shape %d" % [wh, j]
			match str(ws[0]):
				"rect":
					check(s is SvGraphics.RectShape, sh + ": a rect")
					if s is SvGraphics.RectShape:
						var rs: SvGraphics.RectShape = s
						_check_numbers([rs.x, rs.y, rs.w, rs.h], ws.slice(1), sh)
				"circle":
					check(s is SvGraphics.CircleShape, sh + ": a circle")
					if s is SvGraphics.CircleShape:
						var cs: SvGraphics.CircleShape = s
						_check_numbers([cs.x, cs.y, cs.r], ws.slice(1), sh)
				"poly":
					check(s is SvGraphics.PolyShape, sh + ": a polygon")
					if s is SvGraphics.PolyShape:
						var ps: SvGraphics.PolyShape = s
						check_eq(ps.closed, ws[1], sh + ": closed")
						var pts: Array = ws[2]
						check_eq(ps.points.size(), pts.size(), sh + ": points")
						# An arc's points went through Math.cos / Math.sin: within the tolerance (the others are exact).
						for i: int in mini(ps.points.size(), pts.size()):
							check_near(ps.points[i], Fixtures.num(pts[i]), "%s point [%d]" % [sh, i])
				_:
					check(false, sh + ": unknown shape %s" % str(ws[0]))

# --- SvGraphics: PIXI's path rules --------------------------------------------------------------------------------------

## The path rules the touch controls reach (PIXI 8.23's GraphicsContext and ShapePath): a stroke right after a fill
## strokes the fill's shapes; a fill right after a stroke fills the stroke's; the new path after a fill starts at the
## old one's last point, so an arc stroked with no move joins it with a line (the TS comment's stray stroke); a move
## first starts the polyline at the arc; a polyline of one point is dropped; buildCircle's points.
func test_sv_graphics_path_rules() -> void:
	var g: SvGraphics = SvGraphics.new()
	g.circle(0, 0, 5).fill(0x000000, 0.28).stroke(1, 0xffffff, 0.5)
	check_eq(g.instructions.size(), 2)
	check(g.instructions[1].shapes == g.instructions[0].shapes, "the stroke paints the fill's shapes")
	g.clear()
	g.move_to(3, 4).line_to(3, 30).stroke(2, 0xffffff)
	g.poly(PackedFloat64Array([0, 0, 1, 0, 0, 1])).fill(0xffffff)
	check_eq(g.instructions.size(), 2)
	var line: SvGraphics.PolyShape = g.instructions[0].shapes[0]
	check_eq(line.points, PackedFloat64Array([3, 4, 3, 30]))
	check_eq(line.closed, false, "a polyline is stroked open")
	check_eq(g.instructions[1].shapes.size(), 1, "the lone move to (3, 30) is dropped")
	check_eq((g.instructions[1].shapes[0] as SvGraphics.PolyShape).closed, true, "a poly is closed")
	# After a fill the path starts at the old one's last point: a line then joins it to the arc (no move first).
	g.clear()
	g.move_to(10, 10).line_to(20, 10).stroke(1, 0xffffff)
	g.arc(0, 0, 5, 0, PI).stroke(1, 0xffffff)
	var stray: SvGraphics.PolyShape = g.instructions[1].shapes[0]
	check_eq([stray.points[0], stray.points[1]], [20.0, 10.0], "the arc's polyline starts at the pen")
	g.clear()
	g.move_to(10, 10).line_to(20, 10).stroke(1, 0xffffff)
	g.move_to(5, 0).arc(0, 0, 5, 0, PI).stroke(1, 0xffffff)
	var clean: SvGraphics.PolyShape = g.instructions[1].shapes[0]
	check_eq([clean.points[0], clean.points[1]], [5.0, 0.0], "with a move first, at the move")
	# A fill right after a stroke fills the stroke's shapes.
	g.clear()
	g.rect(1, 2, 3, 4).stroke(1, 0xff0000).fill(0x00ff00)
	check(g.instructions[1].shapes == g.instructions[0].shapes, "the fill paints the stroke's shapes")
	check_eq(g.fills.size(), 1)
	check_eq(g.strokes.size(), 1)
	# buildCircle: 8 n numbers, n = ceil(2.3 sqrt(2 r)); the first point at angle 0, the quarter points exact.
	var pts: PackedFloat64Array = SvGraphics.circle_points(10, 20, 8)
	var n: int = int(ceilf(2.3 * JsMath.sqrt(16.0)))
	check_eq(pts.size(), n * 8)
	check_eq([pts[0], pts[1]], [18.0, 20.0])
	check_eq([pts[n * 2], pts[n * 2 + 1]], [10.0, 28.0])
	check_eq([pts[n * 4], pts[n * 4 + 1]], [2.0, 20.0])
	check_eq([pts[n * 6], pts[n * 6 + 1]], [10.0, 12.0])
	check_eq(SvGraphics.circle_points(0, 0, 0).size(), 0)
	g.free()
