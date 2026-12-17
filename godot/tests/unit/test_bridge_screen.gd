## Port of tests/bridgeScreen.test.ts
extends TestCase
## Every it() of tests/bridgeScreen.test.ts: the flying bridge's screen (godot/src/ui/minigames/bridge_view.gd, BridgeView):
## upright, from the narrowest and shortest view (192 x 310, DISPLAY.MIN_WIDTH at MAX_ASPECT) to the tallest (270 x
## 643), with the default capture (216 x 464) between; held sideways it is test_minigames_sideways.gd. The TS's
## `for (const [w, h] of UPRIGHT) it(...)` is one test going through the views (each message names its view). The
## fixtures `bridge_view/*` (scripts/godot/dump/bridge_view.dump.ts) are test_bridge_view.gd's.

const C := Config.C

const UPRIGHT: Array = [
	[192.0, 310.0],
	[216.0, 348.0],
	[216.0, 464.0],
	[270.0, 435.0],
	[270.0, 437.0],
	[270.0, 643.0],
]
const SIDEWAYS: Array = [
	[430.0, 200.0],
	[480.0, 216.0],
	[523.0, 235.0],
	[341.0, 211.0],
	[320.0, 198.0],
	[642.0, 270.0],
]
## The first notice under the HUD upright, two lines long, and the 4 px under it (NoticeStack).
const FIRST_NOTICE_BOTTOM: float = NoticeStack.UPRIGHT_NOTICE_TOP + 2.0 * 8.0 + 2.0 + 4.0
## The shout's text: one line of the 8-px font.
const SHOUT_H: float = 8.0


static func _inside(r: Depth.Rect, w: float, h: float) -> bool:
	return r.x >= 0.0 and r.y >= 0.0 and r.x + r.w <= w and r.y + r.h <= h


## A layout as plain numbers (the TS's toEqual compares them so).
static func _numbers(L: Sideways.BridgeLayout) -> Array:
	var out: Array = [L.open_y, L.storey_top, L.face_x0, L.face_x1, L.sea_y, L.cx, L.deck_y, L.mast_top_y, L.low_y,
		[L.bar.x, L.bar.y, L.bar.w, L.bar.h]]
	for z: Depth.Rect in L.zones:
		out.append([z.x, z.y, z.w, z.h])
	return out


static func _views(lists: Array) -> Array:
	var out: Array = []
	for list: Array in lists:
		out.append_array(list)
	return out

# --- the flying bridge upright --------------------------------------------------------------------------------------------

func test_keeps_mourtzouphlos_under_the_first_notice_the_tower_over_the_sea_and_the_ship_over_the_bar_at_each_view() -> void:
	for v: Array in UPRIGHT:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%d x %d" % [int(w), int(h)]
		var L: Sideways.BridgeLayout = BridgeView.bridge_upright(w, h)
		check_eq(_numbers(BridgeView.bridge_layout(w, h)), _numbers(L), at + ": the layout is the upright one")
		# His tents and his head stand under a first notice of two lines.
		check(L.storey_top - Sideways.BRIDGE_HILL_TOP.TENTS >= FIRST_NOTICE_BOTTOM, at + ": the tents under the notice")
		check(L.storey_top - Sideways.BRIDGE_HILL_TOP.EMPEROR >= FIRST_NOTICE_BOTTOM, at + ": his head under the notice")
		# The openings (their arches 11 px over the row) in the storey, masonry (16 px at least) to the sea.
		check(L.open_y - 11.0 > L.storey_top, at + ": the arches in the storey")
		check(L.sea_y - (L.open_y + 12.0) >= 16.0, at + ": masonry to the sea")
		# The bridge's end in the trough: under the openings, over the mast top, above his head.
		check(L.low_y > L.open_y + 6.0, at + ": the trough under the openings")
		check(L.low_y < L.mast_top_y, at + ": over the mast top")
		check(L.low_y < L.deck_y + 2.0 - 36.0, at + ": above his head")
		# The hull (16 px under the deck) over the bar; the bar's zones inside the view, on what they name.
		check(L.deck_y + 16.0 <= L.bar.y + 4.0, at + ": the hull over the bar")
		for z: Depth.Rect in L.zones:
			check(_inside(z, w, h), at + ": a zone inside the view")
		check(L.zones[0].x + L.zones[0].w < w * Sideways.LADDER_SIDE, at + ": the left zone")
		check(L.zones[2].x > w * (1.0 - Sideways.LADDER_SIDE), at + ": the right zone")
		check(L.face_x0 > 0.0, at + ": the face's left edge in the view")
		check(L.face_x1 < w, at + ": the face's right edge in the view")


func test_lays_a_tall_view_out_as_it_was_a_third_down_and_lowers_the_tower_only_where_the_notices_would_cover_the_hillock() -> void:
	check_eq(BridgeView.bridge_upright(216, 464).open_y, JsMath.round(464.0 * 0.33))
	check_eq(BridgeView.bridge_upright(270, 643).open_y, JsMath.round(643.0 * 0.33))
	check(BridgeView.bridge_upright(216, 348).open_y > JsMath.round(348.0 * 0.33), "lowered at 216 x 348")

# --- Mourtzouphlos's shout ------------------------------------------------------------------------------------------------

func test_upright_stands_over_his_hillock_with_no_notice_showing_and_under_the_notices_when_they_reach_it() -> void:
	for v: Array in UPRIGHT:
		var w: float = v[0]
		var h: float = v[1]
		var L: Sideways.BridgeLayout = BridgeView.bridge_upright(w, h)
		check_eq(BridgeView.bridge_shout_y(L, w, h, 0, SHOUT_H), L.storey_top - 18.0, "%d x %d" % [int(w), int(h)])
		for clear_top: float in [NoticeStack.UPRIGHT_NOTICE_TOP + 12.0, FIRST_NOTICE_BOTTOM, FIRST_NOTICE_BOTTOM + 22.0,
				FIRST_NOTICE_BOTTOM + 44.0]:
			var y: float = BridgeView.bridge_shout_y(L, w, h, clear_top, SHOUT_H)
			# Its text (over its lower edge) starts under the notices, and never higher than over the hillock.
			var at: String = "%d x %d under notices to %d" % [int(w), int(h), int(clear_top)]
			check(y - SHOUT_H >= clear_top, at)
			check(y >= L.storey_top - 18.0, at)


func test_held_sideways_stays_under_the_hud_band_whatever_the_notices_do_they_keep_beside_the_meters() -> void:
	for v: Array in SIDEWAYS:
		var w: float = v[0]
		var h: float = v[1]
		var L: Sideways.BridgeLayout = Sideways.bridge_sideways(w, h)
		for clear_top: float in [0.0, 120.0]:
			check(BridgeView.bridge_shout_y(L, w, h, clear_top, SHOUT_H) - SHOUT_H >= Sideways.SIDEWAYS_TOP,
				"%d x %d, notices to %d" % [int(w), int(h), int(clear_top)])


func test_over_his_hillock_while_there_is_room_pushed_down_onto_him_beside_it_on_the_left_never_over_his_face_or_his_tents() -> void:
	# 'COME HITHER!' (12 letters), the longer of his two shouts.
	var text_w: float = 12.0 * 8.0
	for v: Array in _views([UPRIGHT, SIDEWAYS]):
		var w: float = v[0]
		var h: float = v[1]
		var L: Sideways.BridgeLayout = BridgeView.bridge_layout(w, h)
		var hill_x: float = BridgeView.bridge_hill_x(L)
		for clear_top: float in [0.0, FIRST_NOTICE_BOTTOM, FIRST_NOTICE_BOTTOM + 22.0]:
			var y: float = BridgeView.bridge_shout_y(L, w, h, clear_top, SHOUT_H)
			var x: float = BridgeView.bridge_shout_x(L, w, y, text_w)
			var where: String = "%d x %d under notices to %d" % [int(w), int(h), int(clear_top)]
			# Inside the view.
			check(x - text_w / 2.0 >= 0.0, where)
			check(x + text_w / 2.0 <= w, where)
			if y <= L.storey_top - 18.0:
				check_eq(x, maxf(text_w / 2.0 + 2.0, minf(w - text_w / 2.0 - 2.0, hill_x)), where)
				continue
			# Its text reaches down past his head's top: it stands clear of the left tent's skirt (21 px left of the hill's middle).
			check(y - SHOUT_H < L.storey_top + 16.0, where)
			check(x + text_w / 2.0 < hill_x - 21.0, where)
	# Held sideways it is always beside him: under the HUD's band it cannot stand over his head.
	for v: Array in SIDEWAYS:
		var w: float = v[0]
		var h: float = v[1]
		var L: Sideways.BridgeLayout = Sideways.bridge_sideways(w, h)
		var at: String = "%d x %d" % [int(w), int(h)]
		check(BridgeView.bridge_shout_y(L, w, h, 0, SHOUT_H) > L.storey_top - Sideways.BRIDGE_HILL_TOP.EMPEROR, at)
		check(BridgeView.bridge_shout_x(L, w, BridgeView.bridge_shout_y(L, w, h, 0, SHOUT_H), text_w) + text_w / 2.0
			< BridgeView.bridge_hill_x(L) - 21.0, at)

# --- the flying bridge's bar ------------------------------------------------------------------------------------------------

func test_says_where_to_tap_or_names_the_keys_and_every_label_fits_its_zone_the_smallest_views_included() -> void:
	# 192 x 310 is the narrowest upright phone view (DISPLAY.MIN_WIDTH), 320 x 198 the smallest sideways (a 16:10 tablet).
	var crossers: float = Config.STORY.BRIDGE.CROSSERS
	for v: Array in _views([UPRIGHT, SIDEWAYS]):
		var w: float = v[0]
		var h: float = v[1]
		var L: Sideways.BridgeLayout = BridgeView.bridge_layout(w, h)
		for hold: bool in [false, true]:
			for touch: bool in [false, true]:
				for crossed: float in [0.0, crossers]:
					var labels: Array[String] = BridgeView.bridge_bar_labels(L, hold, touch, crossed, crossers)
					for k: int in labels.size():
						check(float(labels[k].length()) * 8.0 <= BridgeView.bar_room(L.zones[k]),
							"%s at %d x %d" % [labels[k], int(w), int(h)])


func test_before_the_drop_drop_on_every_zone_by_touch_by_keys_space_in_the_middle_and_nothing_on_the_sides() -> void:
	var L: Sideways.BridgeLayout = BridgeView.bridge_layout(216, 464)
	check_eq(BridgeView.bridge_bar_labels(L, false, true, 2, 6), ["DROP", "DROP 2/6", "DROP"])
	check_eq(BridgeView.bridge_bar_labels(L, false, false, 2, 6), ["", "SPACE 2/6", ""])
	# Too narrow for the count: the key alone.
	check_eq(BridgeView.bridge_bar_labels(BridgeView.bridge_layout(192, 310), false, false, 0, 6), ["", "SPACE", ""])


func test_held_the_sides_haul_their_arrows_read_as_the_keys_too_the_middle_counts_the_men_over() -> void:
	for touch: bool in [false, true]:
		check_eq(BridgeView.bridge_bar_labels(BridgeView.bridge_layout(192, 310), true, touch, 3, 6),
			["< HAUL", "OVER 3/6", "HAUL >"], "touch %s" % touch)


func test_a_missed_drop_s_wait_every_word_fits_the_middle_zone_the_sides_say_nothing_the_colour_says_whose_fault() -> void:
	# 180 x 291 and 187 x 302: narrower and shorter than any screen gives (DISPLAY.MIN_WIDTH), the narrowest known to fit.
	for v: Array in _views([UPRIGHT, SIDEWAYS, [[180.0, 291.0], [187.0, 302.0]]]):
		var w: float = v[0]
		var h: float = v[1]
		var room: float = BridgeView.bar_room(BridgeView.bridge_layout(w, h).zones[1])
		for word: String in BridgeView.BRIDGE_WAIT.values():
			check(float(word.length()) * 8.0 <= room, "%s at %d x %d" % [word, int(w), int(h)])
	var L: Sideways.BridgeLayout = BridgeView.bridge_layout(216, 464)
	for touch: bool in [false, true]:
		check_eq(BridgeView.bridge_bar_labels(L, false, touch, 0, 6, "STEADY!"), ["", "STEADY!", ""])
	# Held, the wait has no say (a tear's wait begins back at the drop).
	check_eq(BridgeView.bridge_bar_labels(L, true, true, 2, 6, "TORN!"), ["< HAUL", "OVER 2/6", "HAUL >"])
	check_eq(BridgeView.bridge_wait_label("", 0), null)
	check_eq(BridgeView.bridge_wait_label("air", 1), {"text": "TOO LOW", "color": C.orange})
	check_eq(BridgeView.bridge_wait_label("stone", 1), {"text": "ON STONE", "color": C.orange})
	check_eq(BridgeView.bridge_wait_label("axe", 1), {"text": "AXES!", "color": C.red})
	check_eq(BridgeView.bridge_wait_label("tore", 0), {"text": "TORN!", "color": C.red})
	for cause: String in ["air", "stone", "axe"]:
		check_eq(BridgeView.bridge_wait_label(cause, 2), {"text": "STEADY!", "color": C.red}, cause)
	check_eq(BridgeView.bridge_wait_label("tore", 3), {"text": "TORN!", "color": C.red})

# --- Mourtzouphlos on his hillock -------------------------------------------------------------------------------------------

func test_is_never_the_dog_at_the_ropes_the_crowned_bagnaskiz_or_the_crowned_king_when_bagnaskiz_is_played() -> void:
	check_eq(Manifest.PLAY_AS.size(), 3, "the three dogs")
	for play_as: String in Manifest.PLAY_AS:
		var skin: String = Manifest.costume_for(play_as, Costumes.dream_skin())
		var face: String = BridgeView.bridge_emperor(skin)
		check(face != skin, play_as)
		check_eq(face, "king" if play_as == "bagnaskiz" else BridgeView.BRIDGE_EMPEROR, play_as)
		# The same cell and anchor: his head as high over the hillock (BRIDGE_HILL_TOP.EMPEROR).
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[face]
		var emperor: Manifest.CharacterDef = Manifest.CHARACTERS[BridgeView.BRIDGE_EMPEROR]
		check_eq([float(def.frame_w), float(def.frame_h), def.anchor_y],
			[float(emperor.frame_w), float(emperor.frame_h), emperor.anchor_y], play_as)
		check(def.anims.has("idle"), play_as + ": an idle")

# --- the dawn sky ----------------------------------------------------------------------------------------------------------------

func test_reduced_to_the_size_it_is_drawn_at_it_covers_the_view_down_to_the_sea_centred_as_before() -> void:
	var art_w: float = 2172.0
	var art_h: float = 724.0
	for v: Array in _views([UPRIGHT, SIDEWAYS, [[180.0, 291.0]]]):
		var w: float = v[0]
		var h: float = v[1]
		var sea_y: float = BridgeView.bridge_layout(w, h).sea_y
		var sky: BridgeView.SkyFit = BridgeView.bridge_sky(w, sea_y, art_w, art_h)
		var at: String = "%d x %d" % [int(w), int(h)]
		check_eq([float(sky.win.w), float(sky.win.h)], [w, sea_y], at)
		check(sky.win.x >= 0, at)
		check(float(sky.win.x) <= sky.dw - w, at)
		check_eq(float(sky.win.y), sky.dh - sea_y, at)
		check(sky.win.y >= 0, at)
		# As the scaled sprite stood before: x = round(spare / 2), its bottom at the sea.
		var spare: float = -JsMath.round((w - sky.dw) / 2.0)
		check_eq(float(sky.win.x), 0.0 if spare == 0.0 or is_nan(spare) else spare, at)
		# The painting's proportions kept (to a pixel).
		check(absf(sky.dw / art_w - sky.dh / art_h) < 1.0 / art_h, at)
	# As measured: the sizes it is reduced to.
	var up: BridgeView.SkyFit = BridgeView.bridge_sky(216, BridgeView.bridge_layout(216, 464).sea_y, art_w, art_h)
	check_eq([up.dw, up.dh, up.win.x], [807.0, 269.0, 295])
	var side: BridgeView.SkyFit = BridgeView.bridge_sky(430, BridgeView.bridge_layout(430, 200).sea_y, art_w, art_h)
	check_eq([side.dw, side.dh, side.win.x, side.win.y], [430.0, 143.0, 0, 14])
