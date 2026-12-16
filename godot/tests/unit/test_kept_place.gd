## Port of tests/keptPlace.test.ts
extends TestCase
## The pure part, phase 01. keptPlace (godot/src/core/math/kept_place.gd) replays every call the TS test's it()s make
## (scripts/godot/dump/kept_place.dump.ts, computed in the harness's Chromium with the real layout functions) and a
## random table, bit for bit (keptPlace is + - * / and comparisons only); and the it()s that call keptPlace are ported
## whole.
##
## Phase 04 (ui/touch/touch_layout.gd): "the corners hold the Green Zone's buttons and the resting joystick, either hand
## (RUN in the taller ones)" ported whole on the real greenZoneTouchLayout and ghostJoystickAt.
##
## Phase 05 (ui/hud/green_zone_hud_layout.gd, ui/hud/radar.gd): the it()s use the real landscapeKeepOut and
## bannerTitleBoxes (GreenZoneHudLayout.landscape_keep_out, banner_title_boxes; until then they read them from the views
## fixture), and the HUD layout cases join: "cover each line where it shows, centred at its row, as far as its jitter
## moves it" (bannerTitleBoxes); "the two bottom corners, the thumbs', at every size"; "the radar under the band, on the
## joystick's side for either hand"; "MENU's icon and label at the right of the band, either hand"; "and the Level box
## with the zone's name where they are at the bottom middle (a tablet)". The views fixture's rects (computed by the TS
## functions) are compared with the ported ones (test_fixture_views_are_the_layouts); the fixture replays (calls, sweep,
## random) keep their inputs from the fixtures. Every it() of the TS file is ported now.

## Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet.
const VIEWS: Array[Array] = [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0]]
const K := Config.AMBUSH.VOICE_INSET
const W0: float = 16.0 * 8.0
const H0: float = 8.0

# --- Helpers (the TS test's) ----------------------------------------------------------------------------------------

## The Green Zone's kept area on a `w` x `h` view (greenZoneScene: under the band, inside the sides).
static func area_of(w: float, h: float) -> Depth.Rect:
	return Depth.Rect.new(K.SIDE, K.LANDSCAPE_TOP, w - K.SIDE * 2.0, h - K.LANDSCAPE_TOP)

## landscapeKeepOut with the Green Zone's corners (the TS test's `keepOut`).
static func keep_out(w: float, h: float, left: bool = false) -> Array[Depth.Rect]:
	return GreenZoneHudLayout.landscape_keep_out(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_H, left, Radar.RADAR_R)

## GREEN ZONE and UNDER ATTACK at double size: 8-px glyphs, 16 px a letter (the TS test's LINE1, LINE2).
static func line1() -> GreenZoneHudLayout.TextSize:
	return GreenZoneHudLayout.TextSize.new(10.0 * 16.0, 16.0)

static func line2() -> GreenZoneHudLayout.TextSize:
	return GreenZoneHudLayout.TextSize.new(12.0 * 16.0, 16.0)

## The box of a popup placed at (x, y) (bottom-centre).
static func box(p: SvProjection.Vec2, w: float, h: float) -> Depth.Rect:
	return Depth.Rect.new(p.x - w / 2.0, p.y - h, w, h)

static func apart(a: Depth.Rect, b: Depth.Rect, gap: float = KeptPlace.KEPT_GAP) -> bool:
	return a.x >= b.x + b.w + gap or b.x >= a.x + a.w + gap or a.y >= b.y + b.h + gap or b.y >= a.y + a.h + gap

static func inside(a: Depth.Rect, r: Depth.Rect) -> bool:
	return a.x >= r.x - 1e-9 and a.x + a.w <= r.x + r.w + 1e-9 and a.y >= r.y - 1e-9 and a.y + a.h <= r.y + r.h + 1e-9

static func _rect(v: Array) -> Depth.Rect:
	return Depth.Rect.new(Fixtures.num(v[0]), Fixtures.num(v[1]), Fixtures.num(v[2]), Fixtures.num(v[3]))

static func _rects(v: Array) -> Array[Depth.Rect]:
	var out: Array[Depth.Rect] = []
	for r: Array in v:
		out.append(_rect(r))
	return out

static func _str(r: Depth.Rect) -> String:
	return "{x: %s, y: %s, w: %s, h: %s}" % [JsNumber.to_str(r.x), JsNumber.to_str(r.y), JsNumber.to_str(r.w), JsNumber.to_str(r.h)]

static func _none() -> Array[Depth.Rect]:
	var out: Array[Depth.Rect] = []
	return out

func _rows(name: String) -> Array:
	var rows: Variant = Fixtures.load("kept_place/" + name)
	check(rows is Array and (rows as Array).size() > 0, "fixture kept_place/%s" % name)
	return rows if rows is Array else []

## The views held sideways, from the fixture: {w, h, area, keep_out, keep_out_run, title} (rects as Depth.Rect).
func _views() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Dictionary in _rows("views"):
		out.append({
			"w": Fixtures.num(v["w"]), "h": Fixtures.num(v["h"]), "area": _rect(v["area"]),
			"keep_out": _rects(v["keep_out"]), "keep_out_run": _rects(v["keep_out_run"]), "title": _rects(v["title"]),
		})
	return out

## keepOut(430, 200): the thumbs' corners, the radar, MENU (the TS test's `corners`).
func _corners() -> Array[Depth.Rect]:
	return keep_out(430, 200)

func _check_place(p: SvProjection.Vec2, x: float, y: float, msg: String = "") -> void:
	check_bits(p.x, x, "x " + msg)
	check_bits(p.y, y, "y " + msg)

# --- describe('a popup kept in view held sideways (core/math/keptPlace.ts)') ---------------------------------------

func test_stays_where_it_is_when_that_place_is_free_only_inside_the_sides_and_under_the_top() -> void:
	var area: Depth.Rect = area_of(430, 200)
	var corners: Array[Depth.Rect] = _corners()
	_check_place(KeptPlace.kept_place(200, 120, 80, 8, area, corners, _none()), 200, 120)
	# Above the band in the middle: pulled under it, as the upright clamp does.
	_check_place(KeptPlace.kept_place(200, 10, 80, 8, area, corners, _none()), 200, K.LANDSCAPE_TOP + 8.0)
	# Past the right side: pulled in, and clear of MENU's label (the band's lowest line).
	var menu: Depth.Rect = corners[3]
	check_bits(menu.y + menu.h, K.LANDSCAPE_TOP)
	_check_place(KeptPlace.kept_place(500, 10, 80, 8, area, corners, _none()), 430.0 - K.SIDE - 40.0,
		K.LANDSCAPE_TOP + KeptPlace.KEPT_GAP + 8.0)
	# At the top left the radar hangs under the band: just under it, still at the left.
	var radar: Depth.Rect = corners[2]
	_check_place(KeptPlace.kept_place(-50, 10, 80, 8, area, corners, _none()), K.SIDE + 40.0,
		radar.y + radar.h + KeptPlace.KEPT_GAP + 8.0)
	# Wider than the area: in its middle.
	check_bits(KeptPlace.kept_place(30, 120, 500, 8, area, _none(), _none()).x, 215.0)

func test_does_not_print_over_one_already_placed_two_clamped_to_the_same_line_go_one_under_the_other() -> void:
	var area: Depth.Rect = area_of(430, 200)
	var corners: Array[Depth.Rect] = _corners()
	var w: float = 128.0
	var h: float = 8.0
	var first: SvProjection.Vec2 = KeptPlace.kept_place(200, 40, w, h, area, corners, _none())
	var placed: Array[Depth.Rect] = [box(first, w, h)]
	var second: SvProjection.Vec2 = KeptPlace.kept_place(220, 30, w, h, area, corners, placed)
	_check_place(first, 200, K.LANDSCAPE_TOP + h)
	check(apart(box(first, w, h), box(second, w, h)), "first and second apart")
	_check_place(second, 220, first.y + h + KeptPlace.KEPT_GAP)
	var placed2: Array[Depth.Rect] = [box(first, w, h), box(second, w, h)]
	var third: SvProjection.Vec2 = KeptPlace.kept_place(210, 20, w, h, area, corners, placed2)
	_check_place(third, 210, second.y + h + KeptPlace.KEPT_GAP)

func test_keeps_out_of_the_thumbs_corners_a_voice_from_the_bottom_right_goes_up_over_them_on_its_side() -> void:
	var area: Depth.Rect = area_of(430, 200)
	var corners: Array[Depth.Rect] = _corners()
	# GET READY! (80 x 8) at the bottom right, under PEE and BARK.
	var p: SvProjection.Vec2 = KeptPlace.kept_place(380, 190, 80, 8, area, corners, _none())
	var b: Depth.Rect = box(p, 80, 8)
	for c: Depth.Rect in corners:
		check(apart(b, c), "apart from %s" % _str(c))
	check_bits(p.x, 380.0)
	check_bits(p.y, 200.0 - K.LANDSCAPE_CORNER_H - KeptPlace.KEPT_GAP)

func test_moves_sideways_instead_when_that_is_much_the_shorter_way_an_icon_just_inside_a_corner() -> void:
	var area: Depth.Rect = area_of(430, 200)
	var corners: Array[Depth.Rect] = _corners()
	var right: Depth.Rect = corners[1]
	var p: SvProjection.Vec2 = KeptPlace.kept_place(right.x + 4.0, 180, 30, 30, area, corners, _none())
	check_bits(p.y, 180.0)
	check_bits(p.x, right.x - KeptPlace.KEPT_GAP - 15.0)

func test_stays_where_the_area_puts_it_when_there_is_no_free_place() -> void:
	var area: Depth.Rect = area_of(430, 200)
	var all: Array[Depth.Rect] = [Depth.Rect.new(0, 0, 430, 200)]
	_check_place(KeptPlace.kept_place(200, 120, 80, 8, area, all, _none()), 200, 120)

func test_finds_a_free_place_at_every_size_wherever_it_starts_for_voices_the_surge_and_the_fetch() -> void:
	var n: int = 0
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var a: Depth.Rect = area_of(w, h)
		var out: Array[Depth.Rect] = keep_out(w, h)
		for size: Array in [[80.0, 8.0], [128.0, 8.0], [150.0, 17.0], [30.0, 30.0]]:
			var bw: float = size[0]
			var bh: float = size[1]
			var x: float = -40.0
			while x <= w + 40.0:
				var y: float = 0.0
				while y <= h + 20.0:
					var b: Depth.Rect = box(KeptPlace.kept_place(x, y, bw, bh, a, out, _none()), bw, bh)
					var where: String = "%sx%s %sx%s at %s,%s" % [w, h, bw, bh, x, y]
					check(inside(b, a), where)
					for r: Depth.Rect in out:
						check(apart(b, r), where)
					n += 1
					y += 17.0
				x += 23.0
	check(n > 5000, "the sweep ran (%d places)" % n)

# --- describe('the attack banner\'s big lines held sideways (bannerTitleBoxes)') -----------------------------------

func test_cover_each_line_where_it_shows_centred_at_its_row_as_far_as_its_jitter_moves_it() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var boxes: Array[Depth.Rect] = GreenZoneHudLayout.banner_title_boxes(w, line1(), line2())
		var cx: float = JsMath.round(w / 2.0)
		var rows: Array[Array] = [[boxes[0], line1(), GreenZoneHudLayout.BANNER_LANDSCAPE.LINE1],
			[boxes[1], line2(), GreenZoneHudLayout.BANNER_LANDSCAPE.LINE2]]
		for row: Array in rows:
			var b: Depth.Rect = row[0]
			var t: GreenZoneHudLayout.TextSize = row[1]
			var y: float = row[2]
			for j: float in [-GreenZoneHudLayout.BANNER_JITTER, 0.0, GreenZoneHudLayout.BANNER_JITTER]:
				# The text body as PixelText draws it with its origin in the middle, moved j px.
				check(inside(Depth.Rect.new(cx + j - t.w / 2.0, y - t.h / 2.0, t.w, t.h), b), "%s" % w)
			check_bits(b.h, t.h)

func test_while_they_show_two_surges_clamped_to_the_top_go_under_under_attack_off_each_other_at_every_size() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var a: Depth.Rect = area_of(w, h)
		var title: Array[Depth.Rect] = GreenZoneHudLayout.banner_title_boxes(w, line1(), line2())
		var out: Array[Depth.Rect] = []
		out.append_array(keep_out(w, h))
		out.append_array(title)
		var where: String = "%sx%s" % [w, h]
		# Both spawned above the band, about the middle (the polluted tiles), as at the attack's start.
		var first: SvProjection.Vec2 = KeptPlace.kept_place(w / 2.0 - 20.0, 20, W0, H0, a, out, _none())
		var placed: Array[Depth.Rect] = [box(first, W0, H0)]
		var second: SvProjection.Vec2 = KeptPlace.kept_place(w / 2.0 + 10.0, 10, W0, H0, a, out, placed)
		for p: SvProjection.Vec2 in [first, second]:
			var b: Depth.Rect = box(p, W0, H0)
			check(inside(b, a), where)
			for r: Depth.Rect in out:
				check(apart(b, r), "%s: %s" % [where, _str(r)])
			# Under the banner, not beside it: the view has no room for a surge beside UNDER ATTACK.
			check(b.y >= title[1].y + title[1].h + KeptPlace.KEPT_GAP, where)
		check(apart(box(first, W0, H0), box(second, W0, H0)), where)

# --- describe('what the kept popups keep out of held sideways (landscapeKeepOut)') ------------------------------------

func test_the_two_bottom_corners_the_thumbs_at_every_size() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		for ch: float in [K.LANDSCAPE_CORNER_H, K.LANDSCAPE_CORNER_RUN_H]:
			var out: Array[Depth.Rect] = GreenZoneHudLayout.landscape_keep_out(w, h, K.LANDSCAPE_CORNER_W, ch, false,
				Radar.RADAR_R)
			check_eq(_str(out[0]), _str(Depth.Rect.new(0, h - ch, K.LANDSCAPE_CORNER_W, ch)), "%sx%s left" % [w, h])
			check_eq(_str(out[1]), _str(Depth.Rect.new(w - K.LANDSCAPE_CORNER_W, h - ch, K.LANDSCAPE_CORNER_W, ch)),
				"%sx%s right" % [w, h])

func test_the_corners_hold_the_green_zones_buttons_and_the_resting_joystick_either_hand_run_in_the_taller_ones() -> void:
	var circle: Callable = func(x: float, y: float, r: float) -> Depth.Rect: return Depth.Rect.new(x - r, y - r, r * 2.0, r * 2.0)
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var where: String = "%sx%s" % [w, h]
		var b: TouchControls.ButtonLayout = TouchLayout.green_zone_touch_layout(w, h).buttons
		var ghost: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, false)
		# PEE with its droplets above-left (to 114 px in), BARK with its ring, RUN; the joystick's ring.
		var right: Array[Depth.Rect] = [circle.call(b.pee_x, b.pee_y, b.pee_r), Depth.Rect.new(w - 114.0, b.pee_y - 26.0, 30, 26),
			circle.call(b.bark_x, b.bark_y, b.bark_r + 2.0)]
		var run: Depth.Rect = circle.call(b.run_x, b.run_y, b.run_r + 2.0)
		var joy: Depth.Rect = circle.call(ghost.x, ghost.y, Config.INPUT.JOYSTICK_RADIUS)
		var out: Array[Depth.Rect] = keep_out(w, h)
		var l: Depth.Rect = out[0]
		var r: Depth.Rect = out[1]
		for c: Depth.Rect in right:
			check(inside(c, r), where)
		check(inside(joy, l), where)
		check(not inside(run, r), where)
		var taller: Array[Depth.Rect] = GreenZoneHudLayout.landscape_keep_out(w, h, K.LANDSCAPE_CORNER_W,
			K.LANDSCAPE_CORNER_RUN_H, false, Radar.RADAR_R)
		check(inside(run, taller[1]), where)
		# The left hand mirrors all of it: the corners are the same width and height.
		check_bits(l.w, r.w)
		check_bits(l.h, r.h)

func test_the_radar_under_the_band_on_the_joysticks_side_for_either_hand() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		for left: bool in [false, true]:
			var c: SvProjection.Vec2 = GreenZoneHudLayout.green_zone_hud_landscape(w, h, left, Radar.RADAR_R).radar
			var r: Depth.Rect = keep_out(w, h, left)[2]
			var where: String = "%sx%s left %s" % [w, h, left]
			check(inside(Depth.Rect.new(c.x - Radar.RADAR_R, c.y - Radar.RADAR_R, Radar.RADAR_R * 2.0, Radar.RADAR_R * 2.0),
				r), where)
			check_eq(r.x < w / 2.0, not left, where)

func test_menus_icon_and_label_at_the_right_of_the_band_either_hand() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		for left: bool in [false, true]:
			var hud: GreenZoneHudLayout.GreenZoneHudLandscape = GreenZoneHudLayout.green_zone_hud_landscape(w, h, left,
				Radar.RADAR_R)
			var r: Depth.Rect = keep_out(w, h, left)[3]
			var where: String = "%sx%s left %s" % [w, h, left]
			# The label: right-aligned at menu_label.x, its top at menu_label.y, "MENU" 32 x 8; the icon 14 x 8 over it.
			check(inside(Depth.Rect.new(hud.menu_label.x - 32.0, hud.menu_label.y, 32, 8), r), where)
			check(inside(Depth.Rect.new(hud.menu_icon.x, hud.menu_icon.y, 14, 8), r), where)
			check(r.x + r.w <= w, where)

func test_and_the_level_box_with_the_zones_name_where_they_are_at_the_bottom_middle_a_tablet() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var out: Array[Depth.Rect] = keep_out(w, h)
		if GreenZoneHudLayout.level_on_top(w):
			check_eq(out.size(), 4, "%sx%s" % [w, h])
			continue
		check_eq(out.size(), 5, "%sx%s" % [w, h])
		var hud: GreenZoneHudLayout.GreenZoneHudLandscape = GreenZoneHudLayout.green_zone_hud_landscape(w, h, false, 0)
		var r: Depth.Rect = out[4]
		check(inside(hud.level, r), "%sx%s: the Level box" % [w, h])
		# The zone's name: right-aligned at zone.x, 8 px tall, as wide as "Green Zone".
		check(inside(Depth.Rect.new(hud.zone.x - 80.0, hud.zone.y, 80, 8), r), "%sx%s: the zone's name" % [w, h])
	check_eq(GreenZoneHudLayout.level_on_top(341), false)

# --- The fixtures ---------------------------------------------------------------------------------------------------

## The views fixture's rects (computed in the page by the TS landscapeKeepOut and bannerTitleBoxes, the replays' inputs)
## are the ported functions' to the bit.
func test_fixture_views_are_the_layouts() -> void:
	var views: Array[Dictionary] = _views()
	check_eq(views.size(), VIEWS.size(), "the five views held sideways")
	for k: int in mini(views.size(), VIEWS.size()):
		var v: Dictionary = views[k]
		var w: float = v["w"]
		var h: float = v["h"]
		check_eq([w, h], VIEWS[k])
		var pairs: Array[Array] = [
			[keep_out(w, h), v["keep_out"]],
			[GreenZoneHudLayout.landscape_keep_out(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_RUN_H, false,
				Radar.RADAR_R), v["keep_out_run"]],
			[GreenZoneHudLayout.banner_title_boxes(w, line1(), line2()), v["title"]],
		]
		for pair: Array in pairs:
			var got: Array[Depth.Rect] = pair[0]
			var want: Array[Depth.Rect] = pair[1]
			check_eq(got.size(), want.size(), "%sx%s" % [w, h])
			for i: int in mini(got.size(), want.size()):
				check_eq(_str(got[i]), _str(want[i]), "%sx%s rect %d" % [w, h, i])
				check_bits(got[i].x, want[i].x)
				check_bits(got[i].y, want[i].y)
				check_bits(got[i].w, want[i].w)
				check_bits(got[i].h, want[i].h)

func test_kept_gap() -> void:
	check_bits(KeptPlace.KEPT_GAP, 3.0)

func test_fixture_areas_are_the_green_zones() -> void:
	# The views' areas the dump computed (areaOf) equal area_of here (Config.AMBUSH.VOICE_INSET).
	for v: Dictionary in _views():
		var a: Depth.Rect = area_of(v["w"], v["h"])
		var want: Depth.Rect = v["area"]
		check_eq(_str(a), _str(want))
		check_bits(a.x, want.x)
		check_bits(a.y, want.y)
		check_bits(a.w, want.w)
		check_bits(a.h, want.h)

func test_fixture_calls_of_the_its() -> void:
	var n: int = 0
	for c: Array in _rows("calls"):
		var p: SvProjection.Vec2 = KeptPlace.kept_place(Fixtures.num(c[1]), Fixtures.num(c[2]), Fixtures.num(c[3]),
			Fixtures.num(c[4]), _rect(c[5]), _rects(c[6]), _rects(c[7]))
		var at: String = "%s: keptPlace(%s)" % [c[0], str(c.slice(1, 8))]
		_check_place(p, Fixtures.num(c[8][0]), Fixtures.num(c[8][1]), at)
		n += 1
	check(n >= 20, "the it()s' calls (%d)" % n)

func test_fixture_sweep() -> void:
	var views: Array[Dictionary] = _views()
	var n: int = 0
	for c: Array in _rows("sweep"):
		var v: Dictionary = views[int(c[0])]
		var x: float = Fixtures.num(c[1])
		var y: float = Fixtures.num(c[2])
		var bw: float = Fixtures.num(c[3])
		var bh: float = Fixtures.num(c[4])
		var p: SvProjection.Vec2 = KeptPlace.kept_place(x, y, bw, bh, v["area"], v["keep_out"], _none())
		_check_place(p, Fixtures.num(c[5][0]), Fixtures.num(c[5][1]), "%sx%s %sx%s at %s,%s" % [v["w"], v["h"], bw, bh, x, y])
		n += 1
	print("    kept_place/sweep: %d places" % n)

func test_fixture_random() -> void:
	var n: int = 0
	for c: Array in _rows("random"):
		var gap: float = Fixtures.num(c[7])
		var p: SvProjection.Vec2 = KeptPlace.kept_place(Fixtures.num(c[0]), Fixtures.num(c[1]), Fixtures.num(c[2]),
			Fixtures.num(c[3]), _rect(c[4]), _rects(c[5]), _rects(c[6]), gap)
		_check_place(p, Fixtures.num(c[8][0]), Fixtures.num(c[8][1]), "case %d" % n)
		n += 1
	print("    kept_place/random: %d cases" % n)
