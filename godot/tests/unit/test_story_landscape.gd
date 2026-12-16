## Port of tests/storyLandscape.test.ts
extends TestCase
## The describes "the dialogue box held sideways", "the choices held sideways go two by two" and "the cards held
## sideways" of tests/storyLandscape.test.ts, whole (StoryLayout, godot/src/ui/story/story_layout.gd), and, Godot-only,
## every function of story_layout.gd over grids against the TS (fixtures story_layout/views, story_layout, fns, consts;
## scripts/godot/dump/story_layout.dump.ts): + - * /, floor, Math.round, min and max make these numbers, so every one is
## exact (check_bits).
## And the describe "the visor held sideways", whole (VisorOverlay.visor_cover, godot/src/ui/effects/visor_overlay.gd,
## with VisorSlit): its three it()s; visorCover over grids against the TS is test_story_hud.gd's (fixture
## story_hud/cover).

const D := StoryLayout.SIDEWAYS_DIALOGUE

func _check_box(b: StoryLayout.SidewaysBox, x: float, w: float, msg: String = "") -> void:
	check_bits(b.x, x, "x " + msg)
	check_bits(b.w, w, "w " + msg)

static func _cells(cells: Array[StoryLayout.ChoiceCell]) -> Array:
	var out: Array = []
	for c: StoryLayout.ChoiceCell in cells:
		out.append([c.x, c.w, c.row])
	return out

# describe('the dialogue box held sideways')

func test_is_centred_and_at_most_max_w_wide_3_px_off_the_sides_of_a_narrower_view() -> void:
	# The screenshots' phone (430 x 200), a Pixel 7 (480 x 216), a long phone (523 x 235), a 4:3 tablet (341 x 211).
	_check_box(StoryLayout.sideways_box(430), 15, 400, "430")
	_check_box(StoryLayout.sideways_box(480), 40, 400, "480")
	_check_box(StoryLayout.sideways_box(523), 62, 400, "523")
	_check_box(StoryLayout.sideways_box(341), 3, 335, "341")
	for w: float in [341.0, 430.0, 480.0, 523.0]:
		var b: StoryLayout.SidewaysBox = StoryLayout.sideways_box(w)
		check(b.x >= 3, "%s: left" % w)
		check(b.x + b.w <= w - 3, "%s: right" % w)
		check(absf(b.x - (w - b.x - b.w)) <= 1, "%s: centred" % w)

func test_keeps_to_the_bottom_quarter_of_a_200_px_view_for_a_line_of_up_to_two_rows() -> void:
	# One row of the pixel font is 8 px, rows 3 px apart.
	check_bits(StoryLayout.sideways_box_height(8), D.MIN_H)
	check_bits(StoryLayout.sideways_box_height(19), D.MIN_H)
	check(D.MIN_H + D.BOTTOM <= 200.0 / 4 + 2, "the bottom quarter")
	# Longer lines grow it upwards, a row at a time.
	check_bits(StoryLayout.sideways_box_height(30), 30 + D.PAD)
	check_bits(StoryLayout.sideways_box_height(41), 41 + D.PAD)
	# Upright the box was at least STORY.DIALOGUE_BOX.MIN_H (74) and 18 px off the bottom.
	check(D.MIN_H < Config.STORY.DIALOGUE_BOX.MIN_H, "smaller than upright")

# describe('the choices held sideways go two by two')

func test_puts_two_choices_side_by_side_across_the_whole_box() -> void:
	var cells: Array[StoryLayout.ChoiceCell] = StoryLayout.choice_cells(2, 2, 15, 400, D.CHOICE_GAP)
	check_eq(_cells(cells), [[15.0, 198.0, 0.0], [217.0, 198.0, 0.0]])

func test_fills_the_rows_in_reading_order_a_last_choice_alone_spans_its_row() -> void:
	var gap: float = D.CHOICE_GAP
	check_eq(_cells(StoryLayout.choice_cells(3, 2, 15, 400, gap)), [[15.0, 198.0, 0.0], [217.0, 198.0, 0.0], [15.0, 400.0, 1.0]])
	check_eq(_cells(StoryLayout.choice_cells(4, 2, 3, 335, gap)), [
		[3.0, 165.0, 0.0],
		[172.0, 166.0, 0.0],
		[3.0, 165.0, 1.0],
		[172.0, 166.0, 1.0],
	])
	# One choice: the whole width.
	check_eq(_cells(StoryLayout.choice_cells(1, 2, 15, 400, gap)), [[15.0, 400.0, 0.0]])

func test_keeps_every_cell_inside_the_box_never_overlapping_its_neighbour() -> void:
	var gap: float = D.CHOICE_GAP
	for xw: Array in [[15.0, 400.0], [3.0, 335.0], [62.0, 399.0]]:
		var x: float = xw[0]
		var w: float = xw[1]
		for n: int in range(1, 6):
			var cells: Array[StoryLayout.ChoiceCell] = StoryLayout.choice_cells(n, 2, x, w, gap)
			for c: StoryLayout.ChoiceCell in cells:
				check(c.x >= x, "%s %s n %d: left" % [x, w, n])
				check(c.x + c.w <= x + w, "%s %s n %d: right" % [x, w, n])
			for k: int in range(1, cells.size()):
				var a: StoryLayout.ChoiceCell = cells[k - 1]
				var b: StoryLayout.ChoiceCell = cells[k]
				if a.row == b.row:
					check_bits(b.x - (a.x + a.w), gap, "%s %s n %d k %d" % [x, w, n, k])

func test_lets_the_arrows_move_through_the_grid_and_reach_every_choice() -> void:
	# a b / c d
	check_bits(StoryLayout.grid_step(0, 4, 2, "right"), 1)
	check_bits(StoryLayout.grid_step(1, 4, 2, "right"), 2)
	check_bits(StoryLayout.grid_step(3, 4, 2, "right"), 0)
	check_bits(StoryLayout.grid_step(0, 4, 2, "left"), 3)
	check_bits(StoryLayout.grid_step(0, 4, 2, "down"), 2)
	check_bits(StoryLayout.grid_step(3, 4, 2, "down"), 1)
	check_bits(StoryLayout.grid_step(1, 4, 2, "up"), 3)
	check_bits(StoryLayout.grid_step(2, 4, 2, "up"), 0)
	# a b / c (c spans the row): down from either goes to c, and back up to a.
	check_bits(StoryLayout.grid_step(0, 3, 2, "down"), 2)
	check_bits(StoryLayout.grid_step(1, 3, 2, "down"), 2)
	check_bits(StoryLayout.grid_step(2, 3, 2, "down"), 0)
	check_bits(StoryLayout.grid_step(2, 3, 2, "up"), 0)
	check_bits(StoryLayout.grid_step(1, 3, 2, "up"), 2)
	# Every choice is reached by each arrow alone, or by up and down with left and right.
	for n: int in range(1, 6):
		for dir: String in ["left", "right"]:
			var seen: Dictionary = {}
			var k: float = 0
			for _i: int in n:
				k = StoryLayout.grid_step(k, n, 2, dir)
				seen[k] = true
			check_eq(seen.size(), n, "n %d %s" % [n, dir])
		for k: int in n:
			for dir: String in ["up", "down"]:
				var next: float = StoryLayout.grid_step(k, n, 2, dir)
				check(next >= 0 and next < n, "n %d k %d %s: %s" % [n, k, dir, next])

# describe('the cards held sideways')

func test_keep_the_upright_rule_for_the_big_text_double_only_for_12_glyphs_or_fewer_a_line() -> void:
	check_bits(StoryLayout.card_big_scale(12, 216, 400), 2)
	check_bits(StoryLayout.card_big_scale(13, 216, 400), 1)
	check_bits(StoryLayout.card_big_scale(12, 200, 430), 2)
	check_bits(StoryLayout.card_big_scale(25, 270, 480), 1)

func test_double_the_big_text_sideways_whenever_its_lines_fit_the_width() -> void:
	# 430 px: 26 glyphs of 16 px in 418.
	check_bits(StoryLayout.card_big_scale(11, 430, 200), 2)
	check_bits(StoryLayout.card_big_scale(25, 430, 200), 2)
	check_bits(StoryLayout.card_big_scale(26, 430, 200), 2)
	check_bits(StoryLayout.card_big_scale(27, 430, 200), 1)
	# A 4:3 tablet (341 px): 20 glyphs.
	check_bits(StoryLayout.card_big_scale(20, 341, 211), 2)
	check_bits(StoryLayout.card_big_scale(21, 341, 211), 1)

func test_sit_in_the_middle_of_the_view_tap_below_them() -> void:
	check(StoryLayout.SIDEWAYS_CARD.CENTRE > 0.42, "below the middle")
	check(StoryLayout.SIDEWAYS_CARD.TAP > StoryLayout.SIDEWAYS_CARD.CENTRE, "TAP below")
	check(StoryLayout.SIDEWAYS_CARD.TAP * 200 + 8 <= 200, "TAP on the view")

# describe('the visor held sideways')

const V := Config.STORY.VISOR_SLIT
const MAX: float = Config.STORY.VISOR.MAX

func test_keeps_its_share_upright() -> void:
	check_bits(VisorOverlay.visor_cover(V.COVER, MAX, 216, 400), V.COVER)
	check_bits(VisorOverlay.visor_cover(V.COVER, MAX, 200, 430), V.COVER)
	check_bits(VisorOverlay.visor_cover(V.COVER, MAX, 300, 300), V.COVER)

func test_leaves_a_slit_as_many_px_high_as_the_same_screen_held_upright() -> void:
	for v: Array in [[430.0, 200.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0]]:
		var w: float = v[0]
		var h: float = v[1]
		var sideways: float = VisorOverlay.visor_cover(V.COVER, MAX, w, h)
		check(sideways < V.COVER, "%s x %s: less than upright" % [w, h])
		check(sideways > 0.0, "%s x %s: more than none" % [w, h])
		# Upright the view is h wide and w high: the bands leave (1 - COVER x MAX) of w.
		var upright_slit: float = w * (1.0 - V.COVER * MAX)
		# Vitest's toBeCloseTo(uprightSlit, 6): |expected - received| < 10^-6 / 2.
		check(absf(upright_slit - h * (1.0 - sideways * MAX)) < 5.0e-7, "%s x %s: the slit's height" % [w, h])
		# The slit drawn round him in the middle of the view, the visor all the way down.
		var shape: VisorSlit.SlitShape = VisorSlit.SlitShape.new(sideways, V.FOCUS, V.ABOVE, V.BELOW)
		var s: VisorSlit.Slit = VisorSlit.visor_slit(h, JsMath.round(h * 0.55), MAX, MAX, shape)
		check(s.bottom - s.top >= floorf(upright_slit) - 1.0, "%s x %s: as high as upright" % [w, h])
		check(s.top > 0.0, "%s x %s: a top band" % [w, h])
		check(s.bottom < h, "%s x %s: a bottom band" % [w, h])

func test_closes_in_gradually_as_the_visor_slides_down() -> void:
	var sideways: float = VisorOverlay.visor_cover(V.COVER, MAX, 430, 200)
	var shape: VisorSlit.SlitShape = VisorSlit.SlitShape.new(sideways, V.FOCUS, V.ABOVE, V.BELOW)
	var last: float = 200.0
	for v: float in [0.2, 0.4, 0.6, MAX]:
		var s: VisorSlit.Slit = VisorSlit.visor_slit(200, 110, v, MAX, shape)
		check(s.bottom - s.top <= last, "visor %s: closes in" % v)
		last = s.bottom - s.top
	check(last < 200.0, "a slit at the end")

# --- Godot-only: every function over grids, against the TS ------------------------------------------------------------

func test_the_constants_are_the_ts_ones() -> void:
	var f: Dictionary = Fixtures.load("story_layout/consts")
	var dialogue: Dictionary = f["SIDEWAYS_DIALOGUE"]
	var mine: Dictionary = {"MAX_W": D.MAX_W, "BOTTOM": D.BOTTOM, "MIN_H": D.MIN_H, "NAME_TOP": D.NAME_TOP,
		"PORTRAIT_TOP": D.PORTRAIT_TOP, "TEXT_TOP": D.TEXT_TOP, "PAD": D.PAD, "CHOICE_GAP": D.CHOICE_GAP,
		"CHOICE_COLUMNS": D.CHOICE_COLUMNS}
	check_eq(mine.keys(), dialogue.keys())
	for k: String in dialogue:
		check_bits(mine[k], dialogue[k], k)
	var card: Dictionary = f["SIDEWAYS_CARD"]
	check_bits(StoryLayout.SIDEWAYS_CARD.SMALL_MAX_W, card["SMALL_MAX_W"])
	check_bits(StoryLayout.SIDEWAYS_CARD.CENTRE, card["CENTRE"])
	check_bits(StoryLayout.SIDEWAYS_CARD.TAP, card["TAP"])
	check_eq(card.size(), 3)

func test_sideways_box_and_card_big_scale_over_the_views_against_the_ts() -> void:
	var views: Array = Fixtures.load("story_layout/views")
	var rows: Array = Fixtures.load("story_layout/story_layout")
	check_eq(rows.size(), views.size())
	var bad: Array[String] = []
	for v: int in views.size():
		var w: float = views[v][0]
		var h: float = views[v][1]
		var row: Array = rows[v]
		var b: StoryLayout.SidewaysBox = StoryLayout.sideways_box(w)
		if JsNumber.raw(b.x) != JsNumber.raw(row[0]) or JsNumber.raw(b.w) != JsNumber.raw(row[1]):
			bad.append("%s x %s box: got %s %s, want %s %s" % [w, h, b.x, b.w, row[0], row[1]])
		var scales: String = ""
		for longest: int in 41:
			scales += str(int(StoryLayout.card_big_scale(longest, w, h)))
		if scales != row[2]:
			bad.append("%s x %s scales: got %s, want %s" % [w, h, scales, row[2]])
	check(views.size() > 1900, "%d views" % views.size())
	check(bad.is_empty(), "%d differ: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])

func test_box_height_choice_cells_and_grid_step_over_grids_against_the_ts() -> void:
	var f: Dictionary = Fixtures.load("story_layout/fns")
	var bad: Array[String] = []
	for r: Array in f["box_height"]:
		var got: float = StoryLayout.sideways_box_height(r[0])
		if not _same(got, r[1]):
			bad.append("box height %s: got %s, want %s" % [r[0], got, r[1]])
	for r: Array in f["choice_cells"]:
		var flat: Array = []
		for c: StoryLayout.ChoiceCell in StoryLayout.choice_cells(r[0], r[1], r[2], r[3], r[4]):
			flat.append_array([c.x, c.w, c.row])
		if not _same_list(flat, r[5]):
			bad.append("choice cells %s: got %s" % [r, flat])
	for r: Array in f["grid_step"]:
		var got: float = StoryLayout.grid_step(r[0], r[1], r[2], r[3])
		if not _same(got, r[4]):
			bad.append("grid step %s: got %s" % [r, got])
	check((f["grid_step"] as Array).size() > 500, "grid steps")
	check(bad.is_empty(), "%d differ: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])

## The same double (any NaN for any NaN; -0 is not 0), as check_bits compares.
static func _same(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)

static func _same_list(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		if not _same(a[k], b[k]):
			return false
	return true
