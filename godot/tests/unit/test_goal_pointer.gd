## Port of tests/goalPointer.test.ts
extends TestCase
## Every it() of tests/goalPointer.test.ts (GoalPointer, godot/src/systems/story/goal_pointer.gd) as a test_* method,
## then the fixtures of scripts/godot/dump/goal_pointer.dump.ts, computed by the TS over views upright (192..270 x
## 310..600) and sideways (320..642 x 198..270, and a short 300 x 140 whose corner names stop at the top margin), odd
## sizes among them, targets all round them (negative coordinates, far away, on the limits), visor slits and HUD bands:
## - `goal_pointer/pointer`: goalPointer: whether it is seen, and the place of what is seen, exact. Where an arrow stands and
##   points is the game's own since 2026-12-28 (the place of its edge nearest to the target): checked by that rule, row by row;
## - `goal_pointer/caption`: captionCentre of each of those places, with text sizes and tops in turn.
## An unseen pointer's caption goes through Math.cos and Math.sin before Math.round: a whole px that
## differs only because the TS's value before Math.round (the fixtures' `raw`) lies within check_near's tolerance of a
## half is a flip at a boundary (README, section 6), counted and listed; none occur in these fixtures (the tests check
## that count is 0, so a new one shows up).

const P := Config.STORY.GOAL_POINTER
## The harness's phone view (400 x 860 at scale 2) and a shorter one.
const VIEWS: Array[Array] = [[200.0, 430.0], [216.0, 390.0]]
## toBeCloseTo(x, 6): |got - x| < 10^-6 / 2.
const CLOSE_6: float = 5e-7

static func _slit(top: float, bottom: float) -> GoalPointer.PointerSlit:
	return GoalPointer.PointerSlit.new(top, bottom)

static func _same(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)

## toEqual of two places (Object.is on each number).
static func _same_place(a: GoalPointer.PointerPlace, b: GoalPointer.PointerPlace) -> bool:
	return a.seen == b.seen and _same(a.x, b.x) and _same(a.y, b.y) and _same(a.angle, b.angle)

static func _same_vec(a: SvProjection.Vec2, b: SvProjection.Vec2) -> bool:
	return _same(a.x, b.x) and _same(a.y, b.y)

static func _place_text(p: GoalPointer.PointerPlace) -> String:
	return "{seen %s, x %s, y %s, angle %s}" % [p.seen, p.x, p.y, p.angle]

# --- describe('the goal pointer (STORY.GOAL_POINTER)') ---------------------------------------------------------------

func test_a_target_in_view_is_seen_no_arrow() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		check(GoalPointer.goal_pointer(w / 2, h / 2, w, h, null).seen, "%sx%s: the middle" % [w, h])
		check(GoalPointer.goal_pointer(1, P.VISIBLE_TOP, w, h, null).seen, "%sx%s: the top" % [w, h])
		check(GoalPointer.goal_pointer(w, h - P.VISIBLE_BOTTOM, w, h, null).seen, "%sx%s: the bottom" % [w, h])

func test_a_target_off_the_view_or_under_the_hud_or_at_the_very_bottom_gets_an_arrow() -> void:
	var w: float = VIEWS[0][0]
	var h: float = VIEWS[0][1]
	check(not GoalPointer.goal_pointer(-1, h / 2, w, h, null).seen, "left")
	check(not GoalPointer.goal_pointer(w + 1, h / 2, w, h, null).seen, "right")
	check(not GoalPointer.goal_pointer(w / 2, P.VISIBLE_TOP - 1, w, h, null).seen, "under the HUD")
	check(not GoalPointer.goal_pointer(w / 2, h - P.VISIBLE_BOTTOM + 1, w, h, null).seen, "at the very bottom")

func test_the_arrow_points_at_the_target_from_the_edge_right_up() -> void:
	var w: float = VIEWS[0][0]
	var h: float = VIEWS[0][1]
	var right: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w + 200, h / 2, w, h, null)
	check_eq(right.seen, false, "right: seen")
	check_bits(right.x, w - P.EDGE, "right: x")
	check_bits(right.y, JsMath.round(h / 2), "right: y")
	check(absf(right.angle - 0) < CLOSE_6, "right: angle %s" % right.angle)
	var up: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w / 2, -300, w, h, null)
	check_bits(up.x, w / 2, "up: x")
	check_bits(up.y, P.TOP, "up: y")
	check(absf(up.angle - -PI / 2) < CLOSE_6, "up: angle %s" % up.angle)

## Godot-only (2026-12-28): the arrow stands at the place of its edge nearest to the target and points straight at it from there:
## level with who is just off the side, under who is just off the top (it stood up to 96 px from there).
func test_the_arrow_stands_level_with_who_is_just_off_the_side_and_points_straight_at_him() -> void:
	for v: Array in [[200.0, 430.0], [216.0, 400.0], [430.0, 200.0], [480.0, 216.0]]:
		var w: float = v[0]
		var h: float = v[1]
		var lo: float = P.LANDSCAPE_TOP if w > h else P.TOP
		var hi: float = h - (P.LANDSCAPE_BOTTOM_CLEAR if w > h else P.BOTTOM_CLEAR)
		var at: String = "%.0fx%.0f" % [w, h]
		for off: float in [1.0, 12.0, 60.0]:
			for vy: float in [lo, lo + 17, (lo + hi) / 2, hi]:
				var left: GoalPointer.PointerPlace = GoalPointer.goal_pointer(-off, vy, w, h, null)
				var right: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w + off, vy, w, h, null)
				check(not left.seen and left.x == P.EDGE and left.y == JsMath.round(vy) and absf(absf(left.angle) - PI) < CLOSE_6, "%s: %.0f off the left at %.0f: %s" % [at, off, vy, _place_text(left)])
				check(not right.seen and right.x == w - P.EDGE and right.y == JsMath.round(vy) and absf(right.angle) < CLOSE_6, "%s: %.0f off the right at %.0f: %s" % [at, off, vy, _place_text(right)])
			for vx: float in [P.EDGE, w * 0.3, w - P.EDGE]:
				var up: GoalPointer.PointerPlace = GoalPointer.goal_pointer(vx, -off, w, h, null)
				check(up.x == JsMath.round(vx) and up.y == lo and absf(up.angle + PI / 2) < CLOSE_6, "%s: %.0f over the top at %.0f: %s" % [at, off, vx, _place_text(up)])
		# From a corner it points on at him, not as he lies from the middle.
		var far: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w + 300, lo - 100, w, h, null)
		check(far.x == w - P.EDGE and far.y == lo and absf(far.angle - JsMath.atan2(-100, 300 + P.EDGE)) < CLOSE_6, "%s: from the corner: %s" % [at, _place_text(far)])

func test_the_arrow_never_goes_under_the_hud_nor_down_among_the_thumb_buttons_run_at_h_80() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		for k: int in 72:
			var a: float = (float(k) / 72) * PI * 2
			for r: float in [h * 0.6, h, h * 3]:
				var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w / 2 + JsMath.cos(a) * r,
					h / 2 + JsMath.sin(a) * r, w, h, null)
				if p.seen:
					continue
				var at: String = "%sx%s k %d r %s: %s" % [w, h, k, r, _place_text(p)]
				check(p.y >= P.TOP, at + " under the HUD")
				check(p.y <= h - P.BOTTOM_CLEAR, at + " among the buttons")
				check(p.x >= P.EDGE, at + " left edge")
				check(p.x <= w - P.EDGE, at + " right edge")
				# Clear of RUN (radius 15) and of the gesture hint rows.
				check(p.y + P.SIZE < h - 80 - 15, at + " clear of RUN")

func test_under_the_visor_a_target_on_the_screen_but_behind_a_band_gets_an_arrow_at_the_slit_edge_2_1() -> void:
	var w: float = VIEWS[0][0]
	var h: float = VIEWS[0][1]
	var slit: GoalPointer.PointerSlit = _slit(257, 363)
	# In the play area, above the top band.
	var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(99, 159, w, h, slit)
	check_eq(p.seen, false, "seen")
	check_bits(p.y, slit.top + P.SIZE, "y")
	check(p.angle < 0, "points up: %s" % p.angle)
	# Inside the slit: seen.
	check(GoalPointer.goal_pointer(99, 300, w, h, slit).seen, "inside the slit")

func test_under_the_visor_the_arrow_stays_inside_the_slit_and_above_the_thumb_buttons() -> void:
	var w: float = VIEWS[0][0]
	var h: float = VIEWS[0][1]
	var slit: GoalPointer.PointerSlit = _slit(112, 207)
	for k: int in 72:
		var a: float = (float(k) / 72) * PI * 2
		var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w / 2 + JsMath.cos(a) * h, h / 2 + JsMath.sin(a) * h, w, h,
			slit)
		check_eq(p.seen, false, "k %d: seen" % k)
		check(p.y >= slit.top + P.SIZE, "k %d: y %s above the slit" % [k, p.y])
		check(p.y <= slit.bottom - P.SIZE, "k %d: y %s below the slit" % [k, p.y])
	# A slit reaching low on the screen: not down among the buttons.
	var low: GoalPointer.PointerSlit = _slit(200, 420)
	check_bits(GoalPointer.goal_pointer(w + 50, 400, w, h, low).y, h - P.BOTTOM_CLEAR, "low")
	# A slit wholly below that line (he stands among the buttons): at its top edge, in sight.
	var lower: GoalPointer.PointerSlit = _slit(300, 420)
	check_bits(GoalPointer.goal_pointer(w + 50, 400, w, h, lower).y, lower.top + P.SIZE, "lower")
	# A slit too thin for the arrow: at its top edge.
	var thin: GoalPointer.PointerSlit = _slit(100, 110)
	check_bits(GoalPointer.goal_pointer(w + 50, 105, w, h, thin).y, thin.top + P.SIZE, "thin")

func test_the_name_sits_above_a_target_in_view_not_under_the_hud_and_inside_the_view() -> void:
	var w: float = VIEWS[0][0]
	var h: float = VIEWS[0][1]
	var seen: GoalPointer.PointerPlace = GoalPointer.goal_pointer(100, 300, w, h, null)
	check(_same_vec(GoalPointer.caption_centre(seen, 72, 18, w, h), SvProjection.Vec2.new(100, 300 - P.CAPTION_LIFT)),
		"above the target")
	check_bits(GoalPointer.caption_centre(GoalPointer.goal_pointer(100, 75, w, h, null), 72, 18, w, h).y, P.TOP,
		"not under the HUD")
	check_bits(GoalPointer.caption_centre(GoalPointer.goal_pointer(w - 2, 300, w, h, null), 72, 18, w, h).x, w - 4 - 36,
		"inside the view")

func test_the_name_of_a_tall_goal_1_1s_ivy_gate_sits_one_text_height_over_its_top_not_across_it() -> void:
	var w: float = VIEWS[0][0]
	var h: float = VIEWS[0][1]
	var seen: GoalPointer.PointerPlace = GoalPointer.goal_pointer(100, 300, w, h, null)
	# 50 px tall: the name's box (18 px high) ends 9 px over the top.
	check(_same_vec(GoalPointer.caption_centre(seen, 72, 18, w, h, 50), SvProjection.Vec2.new(100, 300 - 50 - 18)),
		"over the top")
	# A goal too low for that keeps the usual place; under the HUD it still stops at TOP.
	check_bits(GoalPointer.caption_centre(seen, 72, 8, w, h, 4).y, 300 - P.CAPTION_LIFT, "a low goal")
	check_bits(GoalPointer.caption_centre(GoalPointer.goal_pointer(100, 120, w, h, null), 72, 18, w, h, 50).y, P.TOP,
		"under the HUD")
	# Off the view the name stays beside the arrow, however tall the goal.
	var off: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w + 200, 214, w, h, null)
	check(_same_vec(GoalPointer.caption_centre(off, 72, 18, w, h, 50), GoalPointer.caption_centre(off, 72, 18, w, h)),
		"off the view")

func test_the_name_sits_beside_the_arrow_toward_the_middle_of_the_screen_without_covering_it() -> void:
	var w: float = VIEWS[0][0]
	var h: float = VIEWS[0][1]
	var tw: float = 72
	var th: float = 18
	var right: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w + 200, 214, w, h, null)
	var c: SvProjection.Vec2 = GoalPointer.caption_centre(right, tw, th, w, h)
	check(c.x + tw / 2 <= right.x - P.SIZE, "left of the arrow")
	check_bits(c.y, right.y, "level with it")
	var up: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w / 2, -300, w, h, null)
	var cu: SvProjection.Vec2 = GoalPointer.caption_centre(up, tw, th, w, h)
	check(cu.y - th / 2 >= up.y + P.SIZE, "under the arrow")
	for k: int in 72:
		var a: float = (float(k) / 72) * PI * 2
		var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w / 2 + JsMath.cos(a) * h, h / 2 + JsMath.sin(a) * h, w, h,
			null)
		var cc: SvProjection.Vec2 = GoalPointer.caption_centre(p, tw, th, w, h)
		check(cc.x - tw / 2 >= 4, "k %d: left" % k)
		check(cc.x + tw / 2 <= w - 4, "k %d: right" % k)
		check(cc.y - th / 2 >= 4, "k %d: top" % k)
		check(cc.y + th / 2 <= h - 4, "k %d: bottom" % k)

func test_a_name_as_wide_as_caption_max_w_the_ivy_gate_santinas_gate_the_chair_leg_on_one_line_stays_in_view_off_the_arrow() -> void:
	# The pixel font is 8 px a character (monospace): a line holds CAPTION_MAX_W / 8 of them.
	for name: String in ["THE IVY GATE", "SANTINA'S GATE", "THE CHAIR LEG"]:
		check(name.length() <= floori(P.CAPTION_MAX_W / 8), name)
	var tw: float = P.CAPTION_MAX_W
	var th: float = 8
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		for k: int in 72:
			var a: float = (float(k) / 72) * PI * 2
			var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(w / 2 + JsMath.cos(a) * h, h / 2 + JsMath.sin(a) * h,
				w, h, null)
			var c: SvProjection.Vec2 = GoalPointer.caption_centre(p, tw, th, w, h)
			check(c.x - tw / 2 >= 4, "%sx%s k %d: left" % [w, h, k])
			check(c.x + tw / 2 <= w - 4, "%sx%s k %d: right" % [w, h, k])
			# The arrow (SIZE px round its point) and the name's box do not meet.
			var dx: float = JsMath.max(0, absf(p.x - c.x) - tw / 2)
			var dy: float = JsMath.max(0, absf(p.y - c.y) - th / 2)
			check(JsMath.hypot(dx, dy) > P.SIZE, "%sx%s k %d: off the arrow" % [w, h, k])

# --- describe('the goal pointer held sideways (OPTIONS > LANDSCAPE)') ------------------------------------------------

const SW: float = 430
const SH: float = 200

func test_keeps_the_arrow_between_the_short_hud_band_and_the_bottom_at_the_edges() -> void:
	for t: Array in [[-200.0, -300.0], [900.0, -50.0], [900.0, 400.0], [-100.0, 500.0], [215.0, -400.0], [215.0, 900.0]]:
		var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(t[0], t[1], SW, SH, null)
		var at: String = "(%s, %s): %s" % [t[0], t[1], _place_text(p)]
		check_eq(p.seen, false, at)
		check(p.y >= P.LANDSCAPE_TOP, at + " under the band")
		check(p.y <= SH - P.LANDSCAPE_BOTTOM_CLEAR, at + " above the bottom")
		check(p.x >= P.EDGE, at + " left edge")
		check(p.x <= SW - P.EDGE, at + " right edge")

func test_sees_a_target_just_under_the_hud_band_which_upright_would_still_be_under_the_hud() -> void:
	check_eq(GoalPointer.goal_pointer(215, 60, SW, SH, null).seen, true, "sideways")
	check_eq(GoalPointer.goal_pointer(108, 60, 216, 400, null).seen, false, "upright")

func test_lifts_the_name_of_a_target_in_sight_no_higher_than_the_band() -> void:
	var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(215, 62, SW, SH, null)
	check(GoalPointer.caption_centre(p, 60, 8, SW, SH).y >= P.LANDSCAPE_TOP, "under the band")

func test_stays_inside_the_visor_slit() -> void:
	var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(900, -100, SW, SH, _slit(60, 150))
	check(p.y >= 60 + P.SIZE, "y %s below the slit's top" % p.y)
	check(p.y <= 150 - P.SIZE, "y %s above the slit's bottom" % p.y)

static func _circle_hits_box(cx: float, cy: float, r: float, x: float, y: float, bw: float, bh: float) -> bool:
	var nx: float = JsMath.max(x, JsMath.min(cx, x + bw))
	var ny: float = JsMath.max(y, JsMath.min(cy, y + bh))
	return JsMath.hypot(cx - nx, cy - ny) < r

## Godot-only (2026-12-28): how much of a figure is in the play area.
func test_the_share_of_a_figure_in_the_play_area() -> void:
	var box: Callable = func(x: float, y: float) -> Depth.Rect: return Depth.Rect.new(x, y, 40, 100)
	check_bits(GoalPointer.share_in_play(box.call(80, 150), 216, 400), 1, "whole")
	check_bits(GoalPointer.share_in_play(box.call(-20, 150), 216, 400), 0.5, "half off the left")
	check_bits(GoalPointer.share_in_play(box.call(206, 150), 216, 400), 0.25, "a quarter left on the right")
	check_bits(GoalPointer.share_in_play(box.call(80, 350), 216, 400), 0.5, "half under the bottom edge")
	check_bits(GoalPointer.share_in_play(box.call(80, P.VISIBLE_TOP - 75), 216, 400), 0.25, "under the HUD")
	check_bits(GoalPointer.share_in_play(box.call(-20, 350), 216, 400), 0.25, "in a corner")
	check_bits(GoalPointer.share_in_play(box.call(-41, 150), 216, 400), 0, "off it")
	check_bits(GoalPointer.share_in_play(box.call(80, 401), 216, 400), 0, "below it")
	check_bits(GoalPointer.share_in_play(box.call(80, P.LANDSCAPE_VISIBLE_TOP - 50), 430, 200), 0.5, "sideways: the short band")
	check_bits(GoalPointer.share_in_play(box.call(80, 50), 430, 200, 96), 0.5, "or the HUD's own, when it is lower")

## The name's box over the arrow's (its three corners lie SIZE px round its centre).
static func _over_arrow(p: GoalPointer.PointerPlace, x: float, y: float, tw: float, th: float) -> bool:
	return not p.seen and absf(x - p.x) < P.SIZE + tw / 2 and absf(y - p.y) < P.SIZE + th / 2

## Godot-only (2026-12-28): on a phone's low view the corner that lifts a name off the thumb buttons put it over its own arrow, a
## name of two lines whole: then it goes beside the arrow, in the view.
func test_held_sideways_no_name_lies_over_its_own_arrow() -> void:
	for v: Array in [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0], [320.0, 198.0]]:
		var vw: float = v[0]
		var vh: float = v[1]
		for size: Array in [[96.0, 8.0], [P.CAPTION_MAX_W, 8.0], [80.0, 18.0], [96.0, 18.0], [P.CAPTION_MAX_W, 18.0]]:
			for deg: int in range(0, 360, 3):
				var r: float = (deg * PI) / 180
				for hud: float in [50.0, 58.0]:
					var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(vw / 2 + JsMath.cos(r) * vw * 2, vh / 2 + JsMath.sin(r) * vw * 2,
						vw, vh, null, hud)
					var c: SvProjection.Vec2 = GoalPointer.caption_centre(p, size[0], size[1], vw, vh, 0, hud)
					var at: String = "%.0fx%.0f, %.0f x %.0f px, %d degrees" % [vw, vh, size[0], size[1], deg]
					if _over_arrow(p, c.x, c.y, size[0] - 6, size[1] - 6):
						check(false, "%s: the name at (%.0f, %.0f) over the arrow at (%.0f, %.0f)" % [at, c.x, c.y, p.x, p.y])
					if c.x - size[0] / 2 < 0 or c.x + size[0] / 2 > vw or c.y - size[1] / 2 < 0 or c.y + size[1] / 2 > vh:
						check(false, "%s: off the view" % at)

func test_keeps_the_name_off_the_thumb_buttons_and_the_resting_joystick_at_every_sideways_size_either_hand() -> void:
	for v: Array in [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0]]:
		var vw: float = v[0]
		var vh: float = v[1]
		var b: TouchControls.ButtonLayout = TouchLayout.story_touch_layout(vw, vh).buttons
		for mirrored: bool in [false, true]:
			var mx: Callable = func(x: float) -> float: return vw - x if mirrored else x
			var ghost: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(vw, vh, mirrored)
			var round_things: Array = [
				[mx.call(b.bark_x), b.bark_y, b.bark_r],
				[mx.call(b.run_x), b.run_y, b.run_r],
				[mx.call(b.switch_x), b.switch_y, b.switch_r],
				[ghost.x, ghost.y, Config.INPUT.JOYSTICK_RADIUS],
			]
			var targets: Array[Array] = []
			var deg: int = 0
			while deg < 360:
				var r: float = (deg * PI) / 180
				targets.push_back([vw / 2 + JsMath.cos(r) * vw, vh / 2 + JsMath.sin(r) * vh])
				deg += 5
			# In sight near the bottom corners.
			for tx: float in [20.0, 60.0, 100.0, vw - 100, vw - 60, vw - 20]:
				targets.push_back([tx, vh - 24])
			for size: Array in [[24.0, 8.0], [64.0, 8.0], [P.CAPTION_MAX_W, 8.0], [96.0, 18.0]]:
				var tw: float = size[0]
				var th: float = size[1]
				for t: Array in targets:
					var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(t[0], t[1], vw, vh, null, 50)
					var c: SvProjection.Vec2 = GoalPointer.caption_centre(p, tw, th, vw, vh, 0, 50)
					for k: Array in round_things:
						if _circle_hits_box(k[0], k[1], k[2], c.x - tw / 2, c.y - th / 2, tw, th):
							check(false, "%sx%s %s hand, name %s px for (%s, %s) at (%s, %s)" % [vw, vh,
								"left" if mirrored else "right", tw, JsMath.round(t[0]), JsMath.round(t[1]), c.x, c.y])

func test_keeps_under_the_hud_band_when_a_long_objective_and_a_mode_bar_take_it_lower() -> void:
	var tw: float = 341
	var th: float = 211
	# 1.2's courage walk on a 4:3 tablet: the objective wraps to three lines, the NERVE bar under it.
	var band: float = 65
	var up: GoalPointer.PointerPlace = GoalPointer.goal_pointer(170, -300, tw, th, null, band)
	check_eq(up.seen, false, "up: seen")
	check(up.y - P.SIZE >= band, "up: under the band")
	check_eq(GoalPointer.goal_pointer(170, 58, tw, th, null, band).seen, false, "in the band")
	var seen: GoalPointer.PointerPlace = GoalPointer.goal_pointer(170, band + 8, tw, th, null, band)
	check_eq(seen.seen, true, "under the band: seen")
	check(GoalPointer.caption_centre(seen, 60, 8, tw, th, 0, band).y - 4 >= band, "the name under the band")
	# A short band changes nothing.
	check(_same_place(GoalPointer.goal_pointer(170, -300, tw, th, null, 50), GoalPointer.goal_pointer(170, -300, tw, th,
		null)), "a short band")

## Godot-only (2026-12-28): upright too the arrow, and the name beside it, stay under the HUD's lowest line (a fight's HEALTH bar at
## 95 with a long objective): STILL STANDING level with a foe just off the side lay under the bar.
func test_upright_the_arrow_and_its_name_stay_under_a_long_hud() -> void:
	for hud: float in [55.0, 70.0, 85.0, 95.0]:
		for size: Array in [[112.0, 8.0], [80.0, 18.0], [96.0, 8.0]]:
			for k: int in 180:
				for r: float in [130.0, 250.0, 500.0]:
					var a: float = k * PI / 90
					var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(100 + JsMath.cos(a) * r, 215 + JsMath.sin(a) * r, 200, 430, null, hud)
					if p.seen:
						continue
					var c: SvProjection.Vec2 = GoalPointer.caption_centre(p, size[0], size[1], 200, 430, 0, hud)
					if p.y - P.SIZE < hud or p.y < P.TOP or c.y - size[1] / 2 < hud:
						check(false, "hud %s, %s, %d deg at %s: %s, its name at %s" % [hud, size, k * 2, r, _place_text(p), c.y])
						return
	var level: GoalPointer.PointerPlace = GoalPointer.goal_pointer(-30, 88, 200, 430, null, 95)
	check(level.y == 105 and level.angle < 0, "at the bar's height: under it, pointing up a little (%s)" % _place_text(level))
	# The visor just coming down: its slit still reaches over the bar.
	check_eq(GoalPointer.goal_pointer(100, -300, 200, 430, _slit(60, 400), 95).y, 105.0, "in a slit that starts over the bar")
	check_eq(GoalPointer.goal_pointer(100, -300, 200, 430, _slit(120, 260), 95).y, 128.0, "in one that starts under it")

func test_upright_ignores_the_hud_band_every_place_as_it_always_was() -> void:
	for t: Array in [[900.0, 400.0], [100.0, 75.0]]:
		check(_same_place(GoalPointer.goal_pointer(t[0], t[1], 216, 430, null, 120),
			GoalPointer.goal_pointer(t[0], t[1], 216, 430, null)), "(%s, %s): the place" % [t[0], t[1]])
		var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(t[0], t[1], 216, 430, null)
		check(_same_vec(GoalPointer.caption_centre(p, 64, 8, 216, 430, 0, 120), GoalPointer.caption_centre(p, 64, 8, 216,
			430)), "(%s, %s): the name" % [t[0], t[1]])

# --- Not in the TS test: the fixtures --------------------------------------------------------------------------------

## A whole px `got` against the TS's `want`, whose value before Math.round was `raw`: "" when the same, "flip" when it
## differs only because `raw` lies within check_near's tolerance of a half, else "differs".
static func _px(got: float, want: float, raw: float) -> String:
	if _same(got, want):
		return ""
	var half: float = floorf(raw) + 0.5
	return "flip" if TestCase.near(raw, half) and absf(got - want) == 1 else "differs"

## What is seen is the TS's, row by row; where an arrow stands and points is not (2026-12-28): each is checked by the rule itself, the
## place of the arrow's edge nearest to the target.
func test_fixture_pointer_over_views_targets_slits_and_bands() -> void:
	var rows: Array = Fixtures.load("goal_pointer/pointer")
	check(rows.size() > 1500, "rows: %d" % rows.size())
	var bad: int = 0
	var seen: int = 0
	var slits: int = 0
	var moved: int = 0
	for row: Array in rows:
		var w: float = Fixtures.num(row[0])
		var h: float = Fixtures.num(row[1])
		var vx: float = Fixtures.num(row[2])
		var vy: float = Fixtures.num(row[3])
		var slit: GoalPointer.PointerSlit = null
		if row[4] != null:
			slit = _slit(Fixtures.num(row[4][0]), Fixtures.num(row[4][1]))
			slits += 1
		var hud: float = Fixtures.num(row[5])
		var want: Array = row[6]
		var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(vx, vy, w, h, slit, hud)
		var why: PackedStringArray = []
		if p.seen != bool(want[0]):
			why.append("seen %s" % p.seen)
		elif p.seen:
			seen += 1
			if not (_same(p.x, Fixtures.num(want[1])) and _same(p.y, Fixtures.num(want[2]))
					and _same(p.angle, Fixtures.num(want[3]))):
				why.append("seen place")
		else:
			var lo: float = JsMath.max(P.LANDSCAPE_TOP if w > h else P.TOP, hud + P.SIZE + 2)
			var hi: float = h - (P.LANDSCAPE_BOTTOM_CLEAR if w > h else P.BOTTOM_CLEAR)
			if slit != null:
				lo = JsMath.max(lo, slit.top + P.SIZE)
				hi = JsMath.min(hi, slit.bottom - P.SIZE)
				if hi < lo:
					lo = slit.top + P.SIZE
					hi = lo
			var x: float = P.EDGE if vx < P.EDGE else (w - P.EDGE if vx > w - P.EDGE else vx)
			var y: float = lo if vy < lo else (hi if vy > hi else vy)
			if not (_same(p.x, JsMath.round(x)) and _same(p.y, JsMath.round(y)) and TestCase.near(p.angle, JsMath.atan2(vy - y, vx - x))):
				why.append("%s, not the nearest place (%s, %s)" % [_place_text(p), x, y])
			if not (_same(p.x, Fixtures.num(want[1])) and _same(p.y, Fixtures.num(want[2]))):
				moved += 1
		if not why.is_empty():
			bad += 1
			if bad <= 10:
				check(false, "%sx%s (%s, %s) slit %s hud %s: %s" % [w, h, vx, vy, var_to_str(row[4]), hud, ", ".join(why)])
	check_eq(bad, 0, "rows that differ")
	check(seen > 200 and seen < rows.size() - 200, "seen both ways: %d" % seen)
	check(moved > 200, "arrows that stood elsewhere in the TS: %d" % moved)
	check(slits > 300, "under a slit: %d" % slits)

func test_fixture_caption_of_every_pointer() -> void:
	var rows: Array = Fixtures.load("goal_pointer/caption")
	check(rows.size() > 1500, "rows: %d" % rows.size())
	var bad: int = 0
	var flips: PackedStringArray = []
	# Sideways names held at the view's top margin by a corner too tall for the view (captionCentre's
	# `Math.max(4 + th / 2, ...)`, met only in the short 300 x 140 view).
	var floors: int = 0
	# Sideways names the TS lifted over their own arrow: beside it now (test_held_sideways_no_name_lies_over_its_own_arrow).
	var beside: int = 0
	for row: Array in rows:
		var w: float = Fixtures.num(row[0])
		var h: float = Fixtures.num(row[1])
		var pw: Array = row[2]
		var p: GoalPointer.PointerPlace = GoalPointer.PointerPlace.new(bool(pw[0]), Fixtures.num(pw[1]), Fixtures.num(pw[2]),
			Fixtures.num(pw[3]))
		var tw: float = Fixtures.num(row[3])
		var th: float = Fixtures.num(row[4])
		var top: float = Fixtures.num(row[5])
		var hud: float = Fixtures.num(row[6])
		var want: Array = row[7]
		var c: SvProjection.Vec2 = GoalPointer.caption_centre(p, tw, th, w, h, top, hud)
		if (w > h and h - P.LANDSCAPE_CORNER_H - 2 - th / 2 < 4 + th / 2
				and _same(Fixtures.num(want[1]), JsMath.round(4 + th / 2))):
			floors += 1
		if w > h and _over_arrow(p, Fixtures.num(want[0]), Fixtures.num(want[1]), tw, th) and not _same(c.x, Fixtures.num(want[0])):
			beside += 1
			check(_same(c.y, Fixtures.num(want[1])) and not _over_arrow(p, c.x, c.y, tw, th), "%sx%s %s: beside the arrow" % [w, h, _place_text(p)])
			continue
		var why: PackedStringArray = []
		for k: int in 2:
			var got: float = c.x if k == 0 else c.y
			# A seen place goes through no cos or sin: exact (no raw).
			var px: String = ("" if _same(got, Fixtures.num(want[k])) else "differs") if row[8] == null \
				else _px(got, Fixtures.num(want[k]), Fixtures.num(row[8][k]))
			if px == "flip":
				flips.append("%sx%s %s: %s" % [w, h, "xy"[k], got])
			elif px != "":
				why.append("%s %s vs %s" % ["xy"[k], got, Fixtures.num(want[k])])
		if not why.is_empty():
			bad += 1
			if bad <= 10:
				check(false, "%sx%s %s tw %s th %s top %s hud %s: %s" % [w, h, _place_text(p), tw, th, top, hud, ", ".join(why)])
	check_eq(bad, 0, "rows that differ")
	check_eq(flips.size(), 0, "flips at a half: %s" % ", ".join(flips))
	check(floors > 20, "corner names at the top margin: %d" % floors)
	check(beside > 0 and beside < rows.size() / 20.0, "names beside their arrow: %d of %d" % [beside, rows.size()])
