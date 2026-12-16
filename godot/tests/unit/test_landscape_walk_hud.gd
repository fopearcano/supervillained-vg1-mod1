## Port of tests/landscapeWalkHud.test.ts
extends TestCase
## Phase 05 (ui/hud/green_zone_hud_layout.gd, with phase 04's ui/touch/touch_layout.gd): the describe "the Green Zone HUD
## held sideways: everything along the top, nothing on the thumbs", whole: its it()s made per view and hand (the TS loops
## make them: "430 x 200, right hand" ... "341 x 211, left hand"), per view ("430 x 200: the attack banner between the
## HUD and his head" ...), and "the Level box goes along the top where it fits, at the bottom middle on a 4:3 tablet".
## Each generated it() is a test_* method of its own calling the TS loop body (`_hud_case`, `_banner_case`).
## Also, their code there since phase 04 (ui/touch/touch_layout.gd, core/stage/camera.gd): the describe "the walks held
## upright keep their touch layout" (its one it()) and the describe "the camera held sideways" (its two it()s), whole.
## Phase 07 (ui/hud/notice_stack.gd, ui/minigames/sideways.gd): "the walks held sideways: thumbs at the outer parts, the
## middle his" (its 20 it()s per view, hand and walk, `_walk_case`: they read NOTICE_LANDSCAPE.FLOOR_UP of
## ui/hud/notice_stack.gd) and "the story notices held sideways" (its six it()s), whole: the file is complete.
## The TS mocks PIXI and PixelText for the notices (a stand-in text 8 px a glyph, wrapped at its width by letters, and a
## plate that draws nothing); here the notices are real (the baked pixel font, wrapped by words): every text these
## it()s push wraps to the same number of lines either way, and the it()s read the stand-in's place, wrap width and
## height, which the real text has alike. The TS's `texts.at(-1)` (the text made last) is the last notice's `_text`.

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

## A round button shown: its circle as drawn with its outer ring and its hit radius (the TS `{ c, hit }`).
class ShownButton extends RefCounted:
	var c: NamedCircle
	var hit: float

	func _init(p_c: NamedCircle, p_hit: float) -> void:
		c = p_c
		hit = p_hit

## The round buttons a walk shows, mirrored for the left hand: [circle as drawn with its outer ring, hit radius].
static func shown_buttons(l: TouchControls.ButtonLayout, w: float, left: bool, story: bool) -> Array[ShownButton]:
	var mx: Callable = func(x: float) -> float: return w - x if left else x
	var out: Array[ShownButton] = [
		ShownButton.new(NamedCircle.new("action", mx.call(l.bark_x), l.bark_y, l.bark_r + 1.0), l.bark_r + 4.0),
		ShownButton.new(NamedCircle.new("RUN", mx.call(l.run_x), l.run_y, l.run_r + 3.0), l.run_r + 4.0),
	]
	if story:
		out.push_back(ShownButton.new(NamedCircle.new("switch", mx.call(l.switch_x), l.switch_y, l.switch_r + 1.0),
			l.switch_r + 3.0))
	else:
		out.push_back(ShownButton.new(NamedCircle.new("PEE", mx.call(l.pee_x), l.pee_y, l.pee_r + 3.0), l.pee_r + 4.0))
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

# --- describe('the walks held sideways: thumbs at the outer parts, the middle his') -------------------------------------

## The it() `${w} x ${h}, ${story ? 'a story walk' : 'the Green Zone'}, ${left ? 'left' : 'right'} hand`.
func _walk_case(w: float, h: float, left: bool, story: bool) -> void:
	var where: String = "%s x %s, %s, %s hand" % [w, h, "a story walk" if story else "the Green Zone",
		"left" if left else "right"]
	var lay: TouchLayout.Layout = TouchLayout.story_touch_layout(w, h) if story else TouchLayout.green_zone_touch_layout(w, h)
	var l: TouchControls.ButtonLayout = lay.buttons
	var view: TouchLayout.TouchView = lay.view
	var zones: TouchLayout.Zones = TouchLayout.thumb_zones(view, left)
	var btns: Array[ShownButton] = shown_buttons(l, w, left, story)
	for sb: ShownButton in btns:
		var c: NamedCircle = sb.c
		# In from the screen's edges (a thumb, a phone's rounded corners), below the HUD's band.
		check(c.x - c.r >= 12.0, "%s: %s near the side" % [where, c.name])
		check(c.x + c.r <= w - 12.0, "%s: %s near the side" % [where, c.name])
		check(c.y + c.r <= h - 12.0, "%s: %s near the bottom" % [where, c.name])
		check(c.y - c.r >= view.top + 4.0, "%s: %s under the HUD" % [where, c.name])
		# On the buttons' side, where the gestures are read.
		var g: InputTypes.Zone = zones.gesture
		check(c.x >= g.x and c.x <= g.x + g.w, "%s: %s on the buttons' side" % [where, c.name])
	for k: int in btns.size():
		for j: int in btns.size():
			if j > k:
				var a: ShownButton = btns[k]
				var b: ShownButton = btns[j]
				check(JsMath.hypot(a.c.x - b.c.x, a.c.y - b.c.y) > a.hit + b.hit,
					"%s: %s and %s too close" % [where, a.c.name, b.c.name])
	# The zones: apart, the outer parts, and he (in the middle) in neither.
	var jz: NamedRect = NamedRect.new("joystick", zones.joystick.x, zones.joystick.y, zones.joystick.w, zones.joystick.h)
	var gz: NamedRect = NamedRect.new("gestures", zones.gesture.x, zones.gesture.y, zones.gesture.w, zones.gesture.h)
	check(apart(jz, gz, 16), where)
	check_bits(jz.x + jz.w if left else jz.x, w if left else 0.0, where)
	check_bits(gz.x if left else gz.x + gz.w, 0.0 if left else w, where)
	var him: NamedRect = NamedRect.new("Zampano", w / 2.0 - 10.0, feet_y(h) - 30.0, 20, 30)
	check(apart(him, jz) and apart(him, gz), "%s: a zone under him" % where)
	# The resting joystick: in its zone, on the screen, clear of the buttons.
	var ghost: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, left)
	var radius: float = Config.INPUT.JOYSTICK_RADIUS + 1.0
	check(ghost.x - radius >= jz.x and ghost.x + radius <= jz.x + jz.w and ghost.y - radius >= jz.y
		and ghost.y + radius <= h, "%s: the resting joystick" % where)
	# The gesture hints (up to three rows): along the bottom, under his feet (not beside the
	# fight), on the screen, clear of every button and of the joystick's zone; in the gesture
	# zone on a phone, moved in toward the middle where a tablet's PEE or switcher is nearer.
	# As TouchControls places them: the buttons on the screen, mirrored for the left hand (a switch left out, NAN, stays
	# left out: the TS undefined).
	var placed: TouchControls.ButtonLayout = (TouchControls.ButtonLayout.new(w - l.pee_x, l.pee_y, l.pee_r,
			w - l.bark_x, l.bark_y, l.bark_r, w - l.run_x, l.run_y, l.run_r, w - l.switch_x, l.switch_y, l.switch_r)
		if left else l)
	var at: SvProjection.Vec2 = TouchLayout.gesture_hints_at(placed, zones.gesture, view, left)
	var hints: NamedRect = NamedRect.new("hints", at.x, at.y - 5.0, TouchLayout.HINT_W, TouchLayout.HINTS_H)
	check(hints.x >= 0.0 and hints.x + hints.w <= w and hints.y + hints.h <= h, "%s: hints off the screen" % where)
	check(apart(hints, jz, 8), "%s: hints in the joystick's zone" % where)
	if w >= 430.0:
		check(hints.x >= gz.x and hints.x + hints.w <= gz.x + gz.w and hints.y >= gz.y,
			"%s: hints out of the gesture zone" % where)
	for sb: ShownButton in btns:
		check(reach(hints, sb.c) > sb.c.r + 2.0, "%s: hints on %s" % [where, sb.c.name])
	check(hints.y >= feet_y(h) + 30.0, "%s: hints beside the fight" % where)
	# Below every notice of the story's (they end over the bottom band, under the HUD; above the board's line beside it).
	check(hints.y >= h - NoticeStack.NOTICE_LANDSCAPE.FLOOR_UP, "%s: hints where the notices go" % where)
	check_bits(hints.y + hints.h, h - TouchLayout.HINTS_SIDEWAYS_BOTTOM, where)

func test_430_x_200_the_green_zone_right_hand() -> void:
	_walk_case(430, 200, false, false)

func test_430_x_200_a_story_walk_right_hand() -> void:
	_walk_case(430, 200, false, true)

func test_430_x_200_the_green_zone_left_hand() -> void:
	_walk_case(430, 200, true, false)

func test_430_x_200_a_story_walk_left_hand() -> void:
	_walk_case(430, 200, true, true)

func test_457_x_206_the_green_zone_right_hand() -> void:
	_walk_case(457, 206, false, false)

func test_457_x_206_a_story_walk_right_hand() -> void:
	_walk_case(457, 206, false, true)

func test_457_x_206_the_green_zone_left_hand() -> void:
	_walk_case(457, 206, true, false)

func test_457_x_206_a_story_walk_left_hand() -> void:
	_walk_case(457, 206, true, true)

func test_480_x_216_the_green_zone_right_hand() -> void:
	_walk_case(480, 216, false, false)

func test_480_x_216_a_story_walk_right_hand() -> void:
	_walk_case(480, 216, false, true)

func test_480_x_216_the_green_zone_left_hand() -> void:
	_walk_case(480, 216, true, false)

func test_480_x_216_a_story_walk_left_hand() -> void:
	_walk_case(480, 216, true, true)

func test_523_x_235_the_green_zone_right_hand() -> void:
	_walk_case(523, 235, false, false)

func test_523_x_235_a_story_walk_right_hand() -> void:
	_walk_case(523, 235, false, true)

func test_523_x_235_the_green_zone_left_hand() -> void:
	_walk_case(523, 235, true, false)

func test_523_x_235_a_story_walk_left_hand() -> void:
	_walk_case(523, 235, true, true)

func test_341_x_211_the_green_zone_right_hand() -> void:
	_walk_case(341, 211, false, false)

func test_341_x_211_a_story_walk_right_hand() -> void:
	_walk_case(341, 211, false, true)

func test_341_x_211_the_green_zone_left_hand() -> void:
	_walk_case(341, 211, true, false)

func test_341_x_211_a_story_walk_left_hand() -> void:
	_walk_case(341, 211, true, true)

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
	var btns: Array[NamedCircle] = []
	for b: ShownButton in shown_buttons(l, w, left, false):
		btns.append(b.c)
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

# --- describe('the story notices held sideways') ----------------------------------------------------------------------

const N := NoticeStack.NOTICE_LANDSCAPE

## The layers of the notices' stacks a test made, and every notice pushed (freed at its end: the runner never flushes
## the queue of queue_free, and nodes outside the tree are not freed by reference counting).
var _nodes: Array[Node] = []

## A layer that keeps what is added to it, and a stack over a HUD whose lines can change.
func _stack_on(hud: NoticeStack.NoticeHud) -> NoticeStack:
	var layer: Node2D = Node2D.new()
	_nodes.append(layer)
	return NoticeStack.new(layer, hud)

## `stack.push(...)`, the notice it makes (if any) kept for `_free_nodes`.
func _push(stack: NoticeStack, words: String, color: String, w: float, delay: float) -> void:
	stack.push(words, color, w, delay)
	for n: NoticeStack.Notice in stack.items:
		if not _nodes.has(n):
			_nodes.append(n)

func _free_nodes() -> void:
	for n: Node in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes = []

func test_start_just_under_the_hud_and_wrap_between_its_side_columns_upright_as_always() -> void:
	# A title and a one-line objective: their plates end at 29, the meters' column at 52.
	var sideways: NoticeStack = _stack_on(NoticeStack.NoticeHud.new(50, 29))
	sideways.layout(430, 200)
	_push(sideways, "A NOTICE", "#fff", 430, 0)
	sideways.update(0.01)
	var a: PixelText = sideways.items[sideways.items.size() - 1]._text
	# Beside the meters: centred in the room left of them, right under the text's plates.
	check_bits(float(a.style["max_width"]), 430.0 - 78.0)
	check_bits(a.position.x, 181)
	check_bits(JsMath.round(a.position.y), 29.0 + N.PAD_Y)
	var upright: NoticeStack = _stack_on(NoticeStack.NoticeHud.new(26, 26))
	upright.layout(216, 400)
	_push(upright, "A NOTICE", "#fff", 216, 0)
	upright.update(0.01)
	var b: PixelText = upright.items[upright.items.size() - 1]._text
	check_bits(float(b.style["max_width"]), 216.0 - 16.0)
	check_bits(JsMath.round(b.position.y), 84)
	check_bits(upright.clear_below, 0)
	_free_nodes()

func test_go_under_the_whole_hud_as_wide_as_upright_when_a_mode_meter_takes_the_room_beside_the_meters() -> void:
	# The tablet (341 x 211) in a fight: the mode meter's plate ends at 57, under the meters' column.
	var hud: NoticeStack.NoticeHud = NoticeStack.NoticeHud.new(55, 57)
	var stack: NoticeStack = _stack_on(hud)
	stack.layout(341, 211)
	_push(stack, "HE PARRIES: BLOCK HIS BLOW, OR CATCH HIM MID-SWING, THEN STRIKE", "#9ad8ff", 341, 0)
	_push(stack, "FLANDERS COMES ROUND AND REJOINS THEM", "#fff", 341, 0)
	stack.update(0.01)
	var tip: PixelText = stack.items[0]._text
	var next: PixelText = stack.items[1]._text
	check_bits(float(tip.style["max_width"]), 341.0 - N.EDGE * 2.0)
	check_bits(tip.position.x, 171)
	check_bits(tip.position.y, 57.0 + N.PAD_Y)
	# Two lines on the tablet (three when it kept clear of the meters' column the whole way down).
	check_bits(tip.text_height, 18)
	# The next notice's plate starts where the tip's ends.
	check_bits(next.position.y - N.PAD_Y, tip.position.y + tip.text_height + N.PAD_Y)
	# Speech keeps under them, and comes back up gently once they are gone.
	var low: float = next.position.y + next.text_height + N.PAD_Y
	check_bits(stack.clear_below, low)
	# Both end over the gesture hints (the tip covered SWORD and SHIELD there on the tablet).
	check(low <= 211.0 - N.FLOOR_UP, "above the hints: %s" % low)
	stack.update(1.5)
	check_bits(stack.clear_below, low)
	stack.update(0.5)
	check_bits(stack.clear_below, JsMath.round(low - Config.STORY.SAY_INSET.LANDSCAPE_CLEAR_RETURN * 0.5))
	_free_nodes()

func test_turn_with_the_phone_a_sideways_notice_turned_upright_loses_its_plate_and_is_centred_as_upright_and_back() -> void:
	# A title and a one-line objective sideways (430 x 200), then upright (216 x 400).
	var hud: NoticeStack.NoticeHud = NoticeStack.NoticeHud.new(50, 29)
	var stack: NoticeStack = _stack_on(hud)
	stack.layout(430, 200)
	_push(stack, "+1 SENTIMENT", "#5aff5a", 430, 0)
	stack.update(0.01)
	var n: NoticeStack.Notice = stack.items[0]
	var t: PixelText = n._text
	check_eq(n.plated, true)
	_numbers([t.position.x, t.style["max_width"], t.position.y], [181, 352, 29.0 + N.PAD_Y], "sideways")
	check_bits(stack.clear_below, 29.0 + 8.0 + N.PAD_Y * 2.0)
	# Turned upright while it shows: no plate, back to x w / 2 and w - 16 as one pushed upright, rising under the HUD.
	hud.bottom = 26
	hud.text_band_bottom = 26
	stack.layout(216, 400)
	stack.update(0.01)
	check_eq(n.plated, false)
	check_eq(t.visible, true)
	_numbers([t.position.x, t.style["max_width"]], [108, 200], "upright")
	check_bits(t.position.y, JsMath.round(84.0 - (2.0 - n.life) * 3.0))
	check_bits(n.lower_edge, 0)
	check_bits(stack.clear_below, 0)

	# The other way: pushed upright, then turned sideways: on its plate, beside the meters, still.
	var up: NoticeStack = _stack_on(hud)
	up.layout(216, 400)
	_push(up, "-2 SENTIMENT", "#ff3030", 216, 0)
	up.update(0.01)
	var m: NoticeStack.Notice = up.items[0]
	var u: PixelText = m._text
	check_eq(m.plated, false)
	_numbers([u.position.x, u.style["max_width"]], [108, 200], "pushed upright")
	hud.bottom = 50
	hud.text_band_bottom = 29
	up.layout(430, 200)
	up.update(0.5)
	check_eq(m.plated, true)
	_numbers([u.position.x, u.style["max_width"], u.position.y], [181, 352, 29.0 + N.PAD_Y], "turned sideways")
	check_bits(m.lower_edge, 29.0 + 8.0 + N.PAD_Y * 2.0)
	check_bits(up.clear_below, m.lower_edge)
	_free_nodes()

func test_over_a_mini_game_board_wait_beside_the_meters_for_room_their_life_not_running_rather_than_cover_the_board() -> void:
	# 3.3 on the tablet: a two-line objective (its plate ends at 39) over the beat game's board.
	var stack: NoticeStack = _stack_on(NoticeStack.NoticeHud.new(50, 39))
	stack.layout(341, 211)
	stack.board = true
	_push(stack, "-2 SENTIMENT: THE FEELING FADES", "#9aa4c0", 341, 0)
	_push(stack, "+1 SENTIMENT", "#5aff5a", 341, 0)
	stack.update(0.01)
	var fades: NoticeStack.Notice = stack.items[0]
	var hit: NoticeStack.Notice = stack.items[1]
	check_eq(fades.plated, true)
	# One line on its plate ends by the board's top border; the next has no room and waits.
	check(fades.lower_edge <= Sideways.SIDEWAYS_TOP, "by the board's top: %s" % fades.lower_edge)
	check_eq(hit.held, true)
	check_eq(hit.plated, false)
	var life: float = hit.life
	stack.update(1)
	check_bits(hit.life, life)
	# Two more hits while it waits join it: no pile of notices after the game.
	_push(stack, "+1 SENTIMENT", "#5aff5a", 341, 0)
	_push(stack, "+1 SENTIMENT", "#5aff5a", 341, 0)
	check_eq(stack.items.size(), 2)
	check_eq(hit.words, "+3 SENTIMENT")
	# Another colour or other words wait apart, after it.
	_push(stack, "GARBLED: THAT CAME LATER", "#ff3030", 341, 0)
	check_eq(stack.items.size(), 3)
	# Once the first is gone, the next shows in its place, with its 2 s whole.
	stack.update(1)
	check(stack.items[0] == hit, "the hit first")
	check_eq(hit.held, false)
	check_eq(hit.plated, true)
	check(hit.lower_edge <= Sideways.SIDEWAYS_TOP, "by the board's top: %s" % hit.lower_edge)
	check_bits(hit.life, life)
	check_eq(stack.items[1].held, true)
	_free_nodes()

func test_over_a_mini_game_board_even_the_first_notice_waits_when_it_would_wrap_past_the_board_s_line() -> void:
	# The tablet, a two-line objective (its plate ends at 39): one line beside the meters ends by the board's top.
	var stack: NoticeStack = _stack_on(NoticeStack.NoticeHud.new(50, 39))
	stack.layout(341, 211)
	stack.board = true
	_push(stack, "THE DOGE HEARS THEM OUT AND SAYS NOTHING AT ALL", "#ffffff", 341, 0)
	stack.update(0.01)
	var long: NoticeStack.Notice = stack.items[0]
	check_eq(long.held, true)
	check_eq(long.plated, false)
	var life: float = long.life
	stack.update(1)
	check_bits(long.life, life)
	# The board gone: it shows, with its 2 s whole.
	stack.board = false
	stack.update(0.01)
	check_eq(long.held, false)
	check_eq(long.plated, true)
	check_bits(long.life, life)
	_free_nodes()

func test_in_a_walk_go_on_under_the_whole_hud_when_there_is_no_more_room_beside_the_meters() -> void:
	var stack: NoticeStack = _stack_on(NoticeStack.NoticeHud.new(50, 29))
	stack.layout(430, 200)
	_push(stack, "-2 SENTIMENT: THE FEELING FADES", "#9aa4c0", 430, 0)
	stack.update(1)
	_push(stack, "THE CONTROLS SCRAMBLE", "#b070ff", 430, 0)
	stack.update(0.01)
	var a: NoticeStack.Notice = stack.items[0]
	var b: NoticeStack.Notice = stack.items[1]
	var ta: PixelText = a._text
	var tb: PixelText = b._text
	check_eq(a.plated and b.plated, true)
	check_eq(b.held, false)
	check_bits(ta.position.x, 181)
	# Under the meters' column (it ends at 52), centred and as wide as upright.
	_numbers([tb.position.x, tb.style["max_width"], tb.position.y], [215, 414, 52.0 + N.PAD_Y], "under the HUD")
	# It stays there while it shows, even once the room beside the meters is free again.
	stack.update(1)
	check(stack.items.size() == 1 and stack.items[0] == b, "only the second left")
	check_eq(b.plated, true)
	_numbers([tb.position.x, tb.position.y], [215, 52.0 + N.PAD_Y], "still under the HUD")
	# Upright, notices never wait or join.
	var up: NoticeStack = _stack_on(NoticeStack.NoticeHud.new(26, 26))
	up.layout(216, 400)
	_push(up, "+1 SENTIMENT", "#5aff5a", 216, 0)
	up.update(0.01)
	_push(up, "+1 SENTIMENT", "#5aff5a", 216, 0)
	up.update(0.01)
	check_eq(up.items.size(), 2)
	var all_shown: bool = true
	for n: NoticeStack.Notice in up.items:
		all_shown = all_shown and not n.held and n.words == "+1 SENTIMENT"
	check_eq(all_shown, true)
	_free_nodes()

## The TS `toEqual` of a list of numbers.
func _numbers(got: Array, want: Array, what: String) -> void:
	check_eq(got.size(), want.size(), what + ": count")
	for k: int in mini(got.size(), want.size()):
		check_bits(float(got[k]), float(want[k]), "%s [%d]" % [what, k])
