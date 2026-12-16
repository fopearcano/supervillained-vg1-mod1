## Port of tests/landscapeWalkHud.test.ts
extends TestCase
## Phase 05 (ui/hud/green_zone_hud_layout.gd, with phase 04's ui/touch/touch_layout.gd): the describe "the Green Zone HUD
## held sideways: everything along the top, nothing on the thumbs", whole: its it()s made per view and hand (the TS loops
## make them: "430 x 200, right hand" ... "341 x 211, left hand"), per view ("430 x 200: the attack banner between the
## HUD and his head" ...), and "the Level box goes along the top where it fits, at the bottom middle on a 4:3 tablet".
## Each generated it() is a test_* method of its own calling the TS loop body (`_hud_case`, `_banner_case`).
## Also, their code there since phase 04 (ui/touch/touch_layout.gd, core/stage/camera.gd): the describe "the walks held
## upright keep their touch layout" (its one it()) and the describe "the camera held sideways" (its two it()s), whole.
##
## Coming with their phase (the rest of the TS file), phase 07 (ui/hud/notice_stack.gd, ui/minigames/sideways.gd): "the
## walks held sideways: thumbs at the outer parts, the middle his" (its 20 it()s per view, hand and walk: they read
## NOTICE_LANDSCAPE.FLOOR_UP of ui/hud/noticeStack) and "the story notices held sideways" (its six it()s).

## Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet.
const VIEWS: Array[Array] = [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0]]
const R: float = 17.0

## The TS test's `Rect` (a named rectangle).
class NamedRect extends RefCounted:
	var name: String
	var x: float
	var y: float
	var w: float
	var h: float

	func _init(p_name: String, p_x: float, p_y: float, p_w: float, p_h: float) -> void:
		name = p_name
		x = p_x
		y = p_y
		w = p_w
		h = p_h

## The TS test's `Circle`.
class NamedCircle extends RefCounted:
	var name: String
	var x: float
	var y: float
	var r: float

	func _init(p_name: String, p_x: float, p_y: float, p_r: float) -> void:
		name = p_name
		x = p_x
		y = p_y
		r = p_r

static func _named(name: String, b: Depth.Rect) -> NamedRect:
	return NamedRect.new(name, b.x, b.y, b.w, b.h)

static func apart(a: NamedRect, b: NamedRect, gap: float = 0.0) -> bool:
	return a.x + a.w + gap <= b.x or b.x + b.w + gap <= a.x or a.y + a.h + gap <= b.y or b.y + b.h + gap <= a.y

## Distance from a circle's centre to the nearest point of a rectangle.
static func reach(r: NamedRect, c: NamedCircle) -> float:
	return JsMath.hypot(JsMath.max(JsMath.max(r.x - c.x, 0.0), c.x - (r.x + r.w)),
		JsMath.max(JsMath.max(r.y - c.y, 0.0), c.y - (r.y + r.h)))

static func inside(r: NamedRect, w: float, h: float, m: float = 0.0) -> bool:
	return r.x >= m and r.y >= m and r.x + r.w <= w - m and r.y + r.h <= h - m

## A text of `n` letters of the pixel font (8 px each, times `scale`), by its anchor.
static func text(name: String, n: float, x: float, y: float, ox: float, oy: float, scale: float = 1.0) -> NamedRect:
	return NamedRect.new(name, x - n * 8.0 * scale * ox, y - 8.0 * scale * oy, n * 8.0 * scale, 8.0 * scale)

## Where Zampano stands on screen: the camera keeps his feet BIAS_Y below the middle; his head is about 30 px above them.
static func feet_y(h: float) -> float:
	return h / 2.0 - Config.CAMERA.BIAS_Y

## The round buttons the Green Zone shows, mirrored for the left hand: their circles as drawn with the outer ring (the
## TS shownButtons' `c`, story false).
static func shown_buttons(l: TouchControls.ButtonLayout, w: float, left: bool) -> Array[NamedCircle]:
	var mx: Callable = func(x: float) -> float: return w - x if left else x
	var out: Array[NamedCircle] = [
		NamedCircle.new("action", mx.call(l.bark_x), l.bark_y, l.bark_r + 1.0),
		NamedCircle.new("RUN", mx.call(l.run_x), l.run_y, l.run_r + 3.0),
		NamedCircle.new("PEE", mx.call(l.pee_x), l.pee_y, l.pee_r + 3.0),
	]
	return out

## Every piece of the HUD as a rectangle.
static func pieces(w: float, h: float, left: bool) -> Array[NamedRect]:
	var p: GreenZoneHudLayout.GreenZoneHudLandscape = GreenZoneHudLayout.green_zone_hud_landscape(w, h, left, R)
	var out: Array[NamedRect] = [
		_named("stats", p.stats),
		NamedRect.new("stars", p.stars.x, p.stars.y, 4.0 * GreenZoneHudLayout.STAR_STEP + 11.0, 11),
		_named("lives", p.lives),
		NamedRect.new("face", p.face.x, p.face.y, 17, 14),
		text("HUNGER", 6, p.hunger_label.x, p.hunger_label.y, 1, 0),
		_named("hunger bar", p.hunger),
		NamedRect.new("menu icon", p.menu_icon.x, p.menu_icon.y, 14, 7),
		text("MENU", 4, p.menu_label.x, p.menu_label.y, 1, 0),
		_named("time", p.time),
		text("SCORE: 0000", 11, p.score.x, p.score.y, 0, 0),
		_named("level", p.level),
		NamedRect.new("zone", p.zone.x - GreenZoneHudLayout.ZONE_TEXT_W, p.zone.y, GreenZoneHudLayout.ZONE_TEXT_W, 8),
		NamedRect.new("radar", p.radar.x - R, p.radar.y - R, 2.0 * R, 2.0 * R),
	]
	return out

# --- describe('the walks held upright keep their touch layout') --------------------------------------------------------

## The TS `toEqual` of a ButtonLayout, its fields in order (pee x y r, bark x y r, run x y r, switch x y r; a switch left
## out, the TS undefined, is NAN here: check_bits holds any NaN equal to any NaN).
func _check_buttons(b: TouchControls.ButtonLayout, want: Array, what: String) -> void:
	var got: Array = [b.pee_x, b.pee_y, b.pee_r, b.bark_x, b.bark_y, b.bark_r, b.run_x, b.run_y, b.run_r, b.switch_x,
		b.switch_y, b.switch_r]
	check_eq(got.size(), want.size(), what)
	for k: int in mini(got.size(), want.size()):
		check_bits(float(got[k]), float(want[k]), "%s [%d]" % [what, k])

## The TS `toEqual` of an `{ x, y, w, h }`.
func _check_zone(z: InputTypes.Zone, want: Array, what: String) -> void:
	var got: Array = [z.x, z.y, z.w, z.h]
	for k: int in 4:
		check_bits(float(got[k]), float(want[k]), "%s [%d]" % [what, k])

func test_the_green_zone_and_the_story_the_same_buttons_zones_resting_joystick_and_hints_as_always() -> void:
	for v: Array in [[192.0, 400.0], [216.0, 400.0], [270.0, 480.0]]:
		var w: float = v[0]
		var h: float = v[1]
		var where: String = "%s x %s" % [w, h]
		var gz: TouchLayout.Layout = TouchLayout.green_zone_touch_layout(w, h)
		_check_buttons(gz.buttons, [w - 60.0, h - 50.0, 15.0, w - 23.0, h - 60.0, 17.0, w - 42.0, h - 98.0, 15.0, NAN, NAN,
			NAN], where + ": the Green Zone's buttons")
		check_eq([gz.view.w, gz.view.h, gz.view.top], [w, h, 60.0], where + ": the Green Zone's view")
		var story: TouchLayout.Layout = TouchLayout.story_touch_layout(w, h)
		_check_buttons(story.buttons, [w - 60.0, h - 50.0, 15.0, w - 26.0, h - 40.0, 19.0, w - 45.0, h - 80.0, 15.0, w - 66.0,
			h - 30.0, 10.0], where + ": the story's buttons")
		check_eq([story.view.w, story.view.h, story.view.top], [w, h, 70.0], where + ": the story's view")
		var thumb_w: float = JsMath.round(w * Config.INPUT.JOYSTICK_ZONE)
		var right: TouchLayout.Zones = TouchLayout.thumb_zones(story.view, false)
		_check_zone(right.joystick, [0.0, 70.0, thumb_w, h - 70.0], where + ": the joystick's zone")
		_check_zone(right.gesture, [thumb_w, 70.0, w - thumb_w, h - 70.0], where + ": the gestures' zone")
		var mirrored: TouchLayout.Zones = TouchLayout.thumb_zones(story.view, true)
		_check_zone(mirrored.joystick, [w - thumb_w, 70.0, thumb_w, h - 70.0], where + ": the joystick's zone, left hand")
		_check_zone(mirrored.gesture, [0.0, 70.0, w - thumb_w, h - 70.0], where + ": the gestures' zone, left hand")
		var ghost: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, false)
		check_bits(ghost.x, Config.INPUT.GHOST_JOYSTICK.INSET_X, where + ": the resting joystick x")
		check_bits(ghost.y, h - Config.INPUT.GHOST_JOYSTICK.INSET_Y, where + ": the resting joystick y")
		var ghost_left: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, true)
		check_bits(ghost_left.x, w - Config.INPUT.GHOST_JOYSTICK.INSET_X, where + ": the resting joystick x, left hand")
		check_bits(ghost_left.y, h - Config.INPUT.GHOST_JOYSTICK.INSET_Y, where + ": the resting joystick y, left hand")
		var zone: InputTypes.Zone = right.gesture
		var hints: SvProjection.Vec2 = TouchLayout.gesture_hints_at(story.buttons, zone, story.view, false)
		check_bits(hints.x, JsMath.round(zone.x + 6.0), where + ": the hints x")
		check_bits(hints.y, h - 80.0 - 15.0 - 40.0, where + ": the hints y")

# --- describe('the Green Zone HUD held sideways: everything along the top, nothing on the thumbs') ---------------------

## The it() `${w} x ${h}, ${left ? 'left' : 'right'} hand`.
func _hud_case(w: float, h: float, left: bool) -> void:
	var where: String = "%s x %s, %s hand" % [w, h, "left" if left else "right"]
	var all: Array[NamedRect] = pieces(w, h, left)
	for r: NamedRect in all:
		check(inside(r, w, h, 2), "%s: %s off the screen" % [where, r.name])
	for k: int in all.size():
		for j: int in all.size():
			if j > k:
				check(apart(all[k], all[j], 2), "%s: %s on %s" % [where, all[k].name, all[j].name])
	# The buttons (RUN shown), PEE's droplets and the resting joystick keep clear of the HUD.
	var l: TouchControls.ButtonLayout = TouchLayout.green_zone_touch_layout(w, h).buttons
	var btns: Array[NamedCircle] = shown_buttons(l, w, left)
	var pee: NamedCircle = null
	for c: NamedCircle in btns:
		if c.name == "PEE":
			pee = c
	var drops: NamedCircle = NamedCircle.new("droplets", pee.x + (14.0 if left else -14.0), pee.y - 14.0, 18)
	var ghost: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, left)
	var circles: Array[NamedCircle] = []
	circles.append_array(btns)
	circles.append(drops)
	circles.append(NamedCircle.new("joystick", ghost.x, ghost.y, Config.INPUT.JOYSTICK_RADIUS + 1.0))
	for c: NamedCircle in circles:
		for r: NamedRect in all:
			check(reach(r, c) > c.r + 1.0, "%s: %s on %s" % [where, c.name, r.name])
	# His way ahead, up the middle of the screen, stays clear below the top band.
	var middle: NamedRect = NamedRect.new("middle", w / 2.0 - 16.0, 32, 32, h - 72.0)
	for r: NamedRect in all:
		check(apart(middle, r), "%s: %s in the middle" % [where, r.name])

## The it() `${w} x ${h}: the attack banner between the HUD and his head`.
func _banner_case(w: float, h: float) -> void:
	var cx: float = JsMath.round(w / 2.0)
	var lines: Array[NamedRect] = [
		text("GREEN ZONE", 10, cx, GreenZoneHudLayout.BANNER_LANDSCAPE.LINE1, 0.5, 0.5, 2),
		text("UNDER ATTACK", 12, cx, GreenZoneHudLayout.BANNER_LANDSCAPE.LINE2, 0.5, 0.5, 2),
		text("UNDER ATTACK!", 13, cx, GreenZoneHudLayout.BANNER_LANDSCAPE.SMALL, 0.5, 0),
		# The longest hint line: PEE (SPACE) TO CLEAN IT!
		text("hint", 24, cx, GreenZoneHudLayout.BANNER_LANDSCAPE.HINT, 0.5, 0),
		text("ZONE SAVED!", 11, cx, GreenZoneHudLayout.BANNER_LANDSCAPE.SAVED, 0.5, 0.5, 2),
	]
	for left: bool in [false, true]:
		for line: NamedRect in lines:
			for r: NamedRect in pieces(w, h, left):
				check(apart(line, r, 1), "%s x %s: %s on %s" % [w, h, line.name, r.name])
			check(line.y + line.h <= feet_y(h) - 30.0, "%s x %s: %s on his head" % [w, h, line.name])

func test_430_x_200_right_hand() -> void:
	_hud_case(430, 200, false)

func test_430_x_200_left_hand() -> void:
	_hud_case(430, 200, true)

func test_430_x_200_the_attack_banner_between_the_hud_and_his_head() -> void:
	_banner_case(430, 200)

func test_457_x_206_right_hand() -> void:
	_hud_case(457, 206, false)

func test_457_x_206_left_hand() -> void:
	_hud_case(457, 206, true)

func test_457_x_206_the_attack_banner_between_the_hud_and_his_head() -> void:
	_banner_case(457, 206)

func test_480_x_216_right_hand() -> void:
	_hud_case(480, 216, false)

func test_480_x_216_left_hand() -> void:
	_hud_case(480, 216, true)

func test_480_x_216_the_attack_banner_between_the_hud_and_his_head() -> void:
	_banner_case(480, 216)

func test_523_x_235_right_hand() -> void:
	_hud_case(523, 235, false)

func test_523_x_235_left_hand() -> void:
	_hud_case(523, 235, true)

func test_523_x_235_the_attack_banner_between_the_hud_and_his_head() -> void:
	_banner_case(523, 235)

func test_341_x_211_right_hand() -> void:
	_hud_case(341, 211, false)

func test_341_x_211_left_hand() -> void:
	_hud_case(341, 211, true)

func test_341_x_211_the_attack_banner_between_the_hud_and_his_head() -> void:
	_banner_case(341, 211)

## The generated it()s cover the TS's views, in its order.
func test_the_views_are_the_ts_tests() -> void:
	check_eq(VIEWS, [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0]])

func test_the_level_box_goes_along_the_top_where_it_fits_at_the_bottom_middle_on_a_4_3_tablet() -> void:
	check_eq(GreenZoneHudLayout.level_on_top(430), true)
	check_eq(GreenZoneHudLayout.level_on_top(457), true)
	check_eq(GreenZoneHudLayout.level_on_top(341), false)
	var p: GreenZoneHudLayout.GreenZoneHudLandscape = GreenZoneHudLayout.green_zone_hud_landscape(341, 211, false, R)
	check_bits(p.level.y + p.level.h, 211.0 - 3.0)
	check(absf(p.level.x + p.level.w / 2.0 - 341.0 / 2.0) <= 1.0, "the Level box in the middle")

# --- describe('the camera held sideways') -----------------------------------------------------------------------------

## Where the camera settles relative to a still target, moving one way, on a w x h view (sway averaged out).
static func lead(w: float, h: float, vx: float, vy: float) -> SvProjection.Vec2:
	var c: Camera = Camera.new()
	c.set_view(w, h)
	c.snap_to(0, 0)
	var sx: float = 0.0
	var sy: float = 0.0
	for k: int in 1200:
		c.update(1.0 / 60.0, 0, 0, vx, vy)
		if k >= 600:
			sx += c.x
			sy += c.y - Config.CAMERA.BIAS_Y
	return SvProjection.Vec2.new(sx / 600.0, sy / 600.0)

## Vitest's toBeCloseTo(expected, 0): |expected - received| < 10^0 / 2.
func _close_to_0(got: float, want: float, what: String) -> void:
	check(absf(want - got) < 0.5, "%s: %s not close to %s" % [what, got, want])

func test_leads_further_sideways_and_up_and_down_than_upright() -> void:
	check(Config.CAMERA.LANDSCAPE_LOOK_AHEAD_X > Config.CAMERA.LOOK_AHEAD_X, "LANDSCAPE_LOOK_AHEAD_X")
	check(Config.CAMERA.LANDSCAPE_LOOK_AHEAD_Y > Config.CAMERA.LOOK_AHEAD_Y, "LANDSCAPE_LOOK_AHEAD_Y")
	_close_to_0(lead(430, 200, 1, 0).x, Config.CAMERA.LANDSCAPE_LOOK_AHEAD_X, "430 x 200 moving right")
	_close_to_0(lead(430, 200, 0, 1).y, Config.CAMERA.LANDSCAPE_LOOK_AHEAD_Y, "430 x 200 moving down")
	_close_to_0(lead(216, 400, 1, 0).x, Config.CAMERA.LOOK_AHEAD_X, "216 x 400 moving right")
	_close_to_0(lead(216, 400, 0, 1).y, Config.CAMERA.LOOK_AHEAD_Y, "216 x 400 moving down")

func test_keeps_him_clear_of_the_thumbs_at_the_bottom_and_of_the_hud_at_the_top_walking_up_or_down() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		# Walking up the camera leads up: his feet drop below the middle; walking down, they rise.
		var up: float = h / 2.0 - lead(w, h, 0, -1).y - Config.CAMERA.BIAS_Y
		var down: float = h / 2.0 - lead(w, h, 0, 1).y - Config.CAMERA.BIAS_Y
		check(h - up >= 50.0, "%s x %s: his feet near the bottom" % [w, h])
		check(down - 30.0 >= 60.0, "%s x %s: his head under the top band" % [w, h])
