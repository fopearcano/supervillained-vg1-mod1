## Port of tests/storyHudSideways.test.ts
extends TestCase
## Every it() of tests/storyHudSideways.test.ts (StoryHudLayout, godot/src/ui/story/story_hud_layout.gd, with
## StoryLayout and Sideways.SIDEWAYS_TOP; "keep the flying bridge's notices (7.7) to one line there" reads
## BridgeGame.BRIDGE_NOTICES, story/minigames/bridge.gd, since phase 12), and, Godot-only, every function and constant of
## story_hud_layout.gd over grids against the TS (fixtures story_layout/views, story_hud_layout, fns, consts;
## scripts/godot/dump/story_layout.dump.ts): + - * /, Math.round, min and max make these numbers, so every one is exact
## (check_bits).

const N := StoryHudLayout.NOTICE_LANDSCAPE
const H := StoryHudLayout.SIDEWAYS_HUD

## Views held sideways: the screenshot default, a 412 px phone, a Pixel 7, a wide phone, a 4:3 tablet.
const VIEWS: Array[Array] = [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0]]

static func overlap(a: Depth.Rect, b: Depth.Rect) -> bool:
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h

## The widest a line of the 8-px font can be within `max_width`.
static func fit(max_width: float) -> float:
	return floorf(max_width / 8) * 8

## The HUD's text plates at their widest (story_hud.gd: the title at (4, 4) wraps at w - 70, the objective at w - 78).
static func text_plates(w: float, objective_lines: int) -> Array[Depth.Rect]:
	var title: Depth.Rect = StoryHudLayout.text_plate(4, 4, fit(w - 70), 8)
	var obj_h: float = objective_lines * 8 + (objective_lines - 1) * 2
	var obj: Depth.Rect = StoryHudLayout.text_plate(4, 18, fit(w - 78), obj_h)
	title.h = obj.y - title.y
	var out: Array[Depth.Rect] = [title, obj]
	return out

static func _rect(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]

# describe('the story HUD held sideways')

func test_puts_menu_and_the_meters_on_two_plates_that_touch_inside_the_view_clear_of_the_text_plates() -> void:
	const C := StoryHudLayout.HUD_COLUMN
	for v: Array in VIEWS:
		var w: float = v[0]
		var at: String = "%d x %d" % [int(w), int(v[1])]
		var plates: Array[Depth.Rect] = StoryHudLayout.sideways_column_plates(w, true)
		var menu: Depth.Rect = plates[0]
		var meters: Depth.Rect = plates[1]
		check_bits(menu.y + menu.h, meters.y, at)
		check_bits(menu.x + menu.w, meters.x + meters.w, at)
		check(meters.x + meters.w <= w, at)
		check_bits(meters.y + meters.h, H.METERS_BOTTOM + H.PAD, at)
		# Round what StoryHud draws there (HUD_COLUMN): the icons (centred, 9 px wide) and the bars.
		check(meters.x <= w - C.ICON_X - C.ICON_HALF - H.PAD, at)
		check(meters.x + meters.w >= w - C.BAR_X + C.BAR_W + H.PAD, at)
		check(meters.y <= C.ICON_Y - C.ICON_HALF, at)
		check(meters.y + meters.h >= C.BAR_Y + 2 * C.ROW + C.BAR_H + H.PAD, at)
		# MENU's plate: round the hamburger and the label (its shadow too) up to the meters' plate.
		check(menu.x <= w - C.LABEL_RIGHT - C.LABEL_W - H.PAD, at)
		check(menu.x <= w - C.MENU_ICON_X - H.PAD, at)
		check(menu.y <= C.MENU_ICON_Y - H.PAD, at)
		check(menu.y + menu.h >= C.LABEL_Y + 8 + 1, at)
		for t: Depth.Rect in text_plates(w, 2):
			check(not overlap(t, menu), "%s: text and MENU" % at)
			check(not overlap(t, meters), "%s: text and meters" % at)
		# Without MENU (under the pause menu) only the meters keep a plate.
		var alone: Array[Depth.Rect] = StoryHudLayout.sideways_column_plates(w, false)
		check_eq(alone.size(), 1, at)
		check_eq(_rect(alone[0]), _rect(meters), at)

func test_steps_the_title_and_objective_plates_without_a_gap_or_an_overlap() -> void:
	var plates: Array[Depth.Rect] = text_plates(430, 1)
	var title: Depth.Rect = plates[0]
	var obj: Depth.Rect = plates[1]
	check_bits(title.y + title.h, obj.y)
	check_bits(obj.y + obj.h, 18 + 8 + 1 + H.PAD)

# describe('the story notices held sideways')

## A notice's plate of `lines` lines at its widest, its text's top at `y`, in `band`.
static func plates_at(band: StoryHudLayout.NoticeBand, y: float, lines: int) -> Depth.Rect:
	var tw: float = fit(band.max_width)
	return Depth.Rect.new(band.cx - tw / 2 - N.PAD, y - N.PAD_Y, tw + N.PAD * 2, lines * 8 + (lines - 1) * 2 + N.PAD_Y * 2)

func test_start_right_under_a_short_hud_beside_the_meters_their_plates_ending_above_a_mini_game_board() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		# A title and an objective of one or two lines (the tablet's beat games): their plates end at 29 or 39.
		for lines: int in [1, 2]:
			var at: String = "%d x %d, %d line(s)" % [int(w), int(h), lines]
			var text_bottom: float = 29.0 if lines == 1 else 39.0
			var band: StoryHudLayout.NoticeBand = StoryHudLayout.sideways_notice_bands(w, h, text_bottom).beside
			check(band != null, at)
			if band == null:
				continue
			check_bits(band.top, text_bottom + N.PAD_Y, at)
			# A notice of one line, on its plate, ends by the board's top border (SIDEWAYS_TOP).
			check_bits(band.bottom, Sideways.SIDEWAYS_TOP, at)
			var plate: Depth.Rect = plates_at(band, band.top, 1)
			check_bits(plate.y, text_bottom, at)
			check(plate.y + plate.h <= Sideways.SIDEWAYS_TOP, at)
			# Its plate, at its widest, keeps out of the meters' column and the HUD's text.
			check(plate.x >= 0, at)
			for c: Depth.Rect in StoryHudLayout.sideways_column_plates(w, true):
				check(not overlap(plate, c), at)
			for t: Depth.Rect in text_plates(w, lines):
				check(not overlap(plate, t), at)
		# With the title alone, three notices of one line fit there; under one line of objective, one.
		var alone: StoryHudLayout.NoticeBand = StoryHudLayout.sideways_notice_bands(w, h, 15).beside
		check(alone.top + 3 * (8 + 2 * N.PAD_Y) - N.PAD_Y <= Sideways.SIDEWAYS_TOP, "%d: three" % int(w))
		var one: StoryHudLayout.NoticeBand = StoryHudLayout.sideways_notice_bands(w, h, 29).beside
		check(one.top + 2 * (8 + 2 * N.PAD_Y) - N.PAD_Y > Sideways.SIDEWAYS_TOP, "%d: one" % int(w))
		# A long notice keeps to one line on every phone (about 44 letters), 32 on the tablet.
		check(fit(StoryHudLayout.sideways_notice_bands(w, h, 29).beside.max_width) / 8 >= (32 if w < 400 else 43),
			"%d: a long notice" % int(w))

func test_keep_the_flying_bridge_s_notices_7_7_to_one_line_there_under_its_objective_of_two_lines() -> void:
	# Over a board a notice that wraps is held, and every one behind it (NoticeStack.place_sideways).
	# (Object.values(BRIDGE_NOTICES).flat(): the values in their keys' order, `over`'s lines in its place.)
	var texts: Array[String] = []
	for v: Variant in BridgeGame.BRIDGE_NOTICES.values():
		if v is Array:
			for x: Variant in v:
				texts.append(str(x))
		else:
			texts.append(str(v))
	check_eq(texts.size(), 5, "the bridge's notices")
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var band: StoryHudLayout.NoticeBand = StoryHudLayout.sideways_notice_bands(w, h, 39).beside
		check(band != null, "%d x %d" % [int(w), int(h)])
		if band == null:
			continue
		for t: String in texts:
			check(t.length() * 8 <= fit(band.max_width), "%s at %d x %d" % [t, int(w), int(h)])

func test_have_no_room_beside_the_meters_when_a_notice_of_one_line_would_cross_the_board_and_go_under_the_whole_hud() -> void:
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		# A mode meter under a one-line objective (its plate ends at 49), or under two lines (57); a
		# text ending at 41 leaves a line of notice ending 1 px over the board.
		for text_bottom: float in [41.0, 49.0, 57.0]:
			var at: String = "%d x %d at %d" % [int(w), int(h), int(text_bottom)]
			var bands: StoryHudLayout.NoticeBands = StoryHudLayout.sideways_notice_bands(w, h, text_bottom)
			check(bands.beside == null, at)
			check_bits(bands.under.cx, JsMath.round(w / 2), at)
			check_bits(bands.under.max_width, w - 16, at)
			check_bits(bands.under.top - N.PAD_Y, JsMath.max(H.METERS_BOTTOM + H.PAD, text_bottom), at)
		# Under the HUD, they reach no lower than the floor over the walks' gesture hints
		# (test_landscape_walk_hud.gd), with room for four lines at least.
		var under: StoryHudLayout.NoticeBand = StoryHudLayout.sideways_notice_bands(w, h, 57).under
		check_bits(under.bottom, h - N.FLOOR_UP)
		check(under.top + 4 * (8 + 2 * N.PAD_Y) - N.PAD_Y <= under.bottom, "%d x %d: four lines" % [int(w), int(h)])

func test_join_a_notice_of_the_same_words_or_of_the_same_meter_counted_while_it_waits() -> void:
	check_eq(StoryHudLayout.merge_notice_text("+1 SENTIMENT", "+1 SENTIMENT"), "+2 SENTIMENT")
	check_eq(StoryHudLayout.merge_notice_text("+2 SENTIMENT", "+1 SENTIMENT"), "+3 SENTIMENT")
	check_eq(StoryHudLayout.merge_notice_text("-2 SENTIMENT", "-10 SENTIMENT"), "-12 SENTIMENT")
	check_eq(StoryHudLayout.merge_notice_text("STONE!", "STONE!"), "STONE!")
	check_eq(StoryHudLayout.merge_notice_text("-2 SENTIMENT: THE FEELING FADES", "-2 SENTIMENT: THE FEELING FADES"),
		"-4 SENTIMENT: THE FEELING FADES")
	# Apart: other words, another meter, the other way.
	check_eq(StoryHudLayout.merge_notice_text("STONE!", "PITCH!"), null)
	check_eq(StoryHudLayout.merge_notice_text("+1 SENTIMENT", "+1 GRACE"), null)
	check_eq(StoryHudLayout.merge_notice_text("+1 SENTIMENT", "-1 SENTIMENT"), null)
	check_eq(StoryHudLayout.merge_notice_text("-2 SENTIMENT", "-2 SENTIMENT: THE FEELING FADES"), null)

# describe('the story pause panel held sideways')

func test_keeps_above_the_dialogue_box_and_its_speaker_for_a_line_of_up_to_three_rows() -> void:
	# Two columns of four rows (story_pause_scene.gd): 32 + 4 x 16 + 3 x 4 + 12.
	var panel_h: float = 120
	for v: Array in VIEWS:
		var h: float = v[1]
		var at: String = "%d x %d" % [int(v[0]), int(h)]
		var top: float = StoryHudLayout.sideways_pause_top(h, panel_h)
		check(top >= StoryHudLayout.SIDEWAYS_PAUSE.MARGIN, at)
		var box_top: float = h - StoryLayout.SIDEWAYS_DIALOGUE.BOTTOM - StoryLayout.sideways_box_height(3 * 8 + 2 * 3)
		check(top + panel_h <= box_top - StoryHudLayout.SIDEWAYS_PAUSE.GAP, at)
		# No higher than it has to be: centred when there is room.
		check(top <= JsMath.round(h / 2 - panel_h / 2), at)
	# A tall view (or a short panel) keeps it centred.
	check_bits(StoryHudLayout.sideways_pause_top(400, 120), 140)

# --- Godot-only: every function and constant over grids, against the TS ---------------------------------------------

func test_the_constants_are_the_ts_ones() -> void:
	var f: Dictionary = Fixtures.load("story_layout/consts")
	const C := StoryHudLayout.HUD_COLUMN
	_check_table({"ICON_X": C.ICON_X, "ICON_Y": C.ICON_Y, "ICON_HALF": C.ICON_HALF, "BAR_X": C.BAR_X, "BAR_Y": C.BAR_Y,
		"BAR_W": C.BAR_W, "BAR_H": C.BAR_H, "ROW": C.ROW, "MENU_ICON_X": C.MENU_ICON_X, "MENU_ICON_Y": C.MENU_ICON_Y,
		"MENU_ICON_W": C.MENU_ICON_W, "LABEL_RIGHT": C.LABEL_RIGHT, "LABEL_Y": C.LABEL_Y, "LABEL_W": C.LABEL_W},
		f["HUD_COLUMN"], "HUD_COLUMN")
	_check_table({"PAD": H.PAD, "PLATE": H.PLATE, "PLATE_ALPHA": H.PLATE_ALPHA, "COLUMN_W": H.COLUMN_W, "MENU_W": H.MENU_W,
		"MENU_TOP": H.MENU_TOP, "METERS_TOP": H.METERS_TOP, "METERS_BOTTOM": H.METERS_BOTTOM, "GAP": H.GAP},
		f["SIDEWAYS_HUD"], "SIDEWAYS_HUD")
	_check_table({"PAD": N.PAD, "PAD_Y": N.PAD_Y, "LINE": N.LINE, "EDGE": N.EDGE, "FLOOR_UP": N.FLOOR_UP},
		f["NOTICE_LANDSCAPE"], "NOTICE_LANDSCAPE")
	const P := StoryHudLayout.SIDEWAYS_PAUSE
	_check_table({"ALPHA": P.ALPHA, "CLEAR_ROWS": P.CLEAR_ROWS, "GAP": P.GAP, "MARGIN": P.MARGIN}, f["SIDEWAYS_PAUSE"],
		"SIDEWAYS_PAUSE")

func _check_table(mine: Dictionary, want: Dictionary, what: String) -> void:
	check_eq(mine.keys(), want.keys(), what)
	for k: String in want:
		check_bits(float(mine.get(k, NAN)), float(want[k]), "%s.%s" % [what, k])

## The text bottoms and panel heights the dump used (story_layout.dump.ts: TEXT_BOTTOMS, PANELS).
const TEXT_BOTTOMS: Array[float] = [0.0, 15.0, 29.0, 39.0, 41.0, 49.0, 57.0, 29.5, -4.5]
const PANELS: Array[float] = [0.0, 60.0, 120.0, 151.5, 300.0]

func test_column_plates_notice_bands_and_the_pause_top_over_the_views_against_the_ts() -> void:
	var views: Array = Fixtures.load("story_layout/views")
	var rows: Array = Fixtures.load("story_layout/story_hud_layout")
	check_eq(rows.size(), views.size())
	var bad: Array[String] = []
	for v: int in views.size():
		var w: float = views[v][0]
		var h: float = views[v][1]
		var got: Array = []
		for r: Depth.Rect in StoryHudLayout.sideways_column_plates(w, true):
			got.append_array(_rect(r))
		for r: Depth.Rect in StoryHudLayout.sideways_column_plates(w, false):
			got.append_array(_rect(r))
		for tb: float in TEXT_BOTTOMS:
			var bands: StoryHudLayout.NoticeBands = StoryHudLayout.sideways_notice_bands(w, h, tb)
			if bands.beside != null:
				got.append_array([bands.beside.top, bands.beside.cx, bands.beside.max_width, bands.beside.bottom])
			else:
				got.append(null)
			got.append_array([bands.under.top, bands.under.cx, bands.under.max_width, bands.under.bottom])
		for p: float in PANELS:
			got.append(StoryHudLayout.sideways_pause_top(h, p))
		if not _same_list(got, rows[v]):
			bad.append("%s x %s: got %s, want %s" % [w, h, got, rows[v]])
	check(views.size() > 1900, "%d views" % views.size())
	check(bad.is_empty(), "%d differ: %s" % [bad.size(), "; ".join(bad.slice(0, 3))])

func test_text_plate_and_merge_notice_text_against_the_ts() -> void:
	var f: Dictionary = Fixtures.load("story_layout/fns")
	for r: Array in f["text_plate"]:
		var got: Array = _rect(StoryHudLayout.text_plate(r[0], r[1], r[2], r[3]))
		check(_same_list(got, r[4]), "textPlate %s: got %s" % [r, got])
	var merges: Array = f["merge"]
	for r: Array in merges:
		check_eq(StoryHudLayout.merge_notice_text(r[0], r[1]), r[2], "merge '%s' '%s'" % [str(r[0]).c_escape(),
			str(r[1]).c_escape()])
	check(merges.size() == 576, "%d merges" % merges.size())

## The same double (any NaN for any NaN; -0 is not 0), as check_bits compares; nulls equal.
static func _same(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == null and b == null
	var x: float = a
	var y: float = b
	return (is_nan(x) and is_nan(y)) or JsNumber.raw(x) == JsNumber.raw(y)

static func _same_list(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		if not _same(a[k], b[k]):
			return false
	return true
