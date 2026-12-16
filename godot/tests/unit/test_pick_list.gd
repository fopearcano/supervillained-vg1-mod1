extends TestCase
## Port of tests/pickList.test.ts: where a tap lands (PickList.tap_hit), the arrows (PickList.column_step,
## Menu.menu_step) and a list of buttons picked with keys and taps (PickList, godot/src/ui/widgets/pick_list.gd). Each
## it() as a test_* method. The TS test's Input stand-in (`frame`: the arrows and continue keys pressed this frame, and
## the taps) is a real SvInput here: the arrows `trigger`ed, a continue key as "confirm", the taps pushed with
## `push_tap`; `consume`, `consume_continue` and `consume_taps` read them as the stand-in's do. The same functions over
## grids against the TS are in test_screens_layout.gd (fixtures layout/*).

## The TS `ButtonBox` (box) and the recording buttons of `buttons(n)` (a ListButton that notes how it was last painted).
class Box:
	extends RefCounted
	var box_x: float
	var box_y: float
	var box_w: float
	var box_h: float
	var sel: bool = false
	var blink: bool = false
	var draws: int = 0

	func _init(x: float, y: float, w: float, h: float) -> void:
		box_x = x
		box_y = y
		box_w = w
		box_h = h

	func paint(p_sel: bool, p_blink: bool) -> void:
		sel = p_sel
		blink = p_blink
		draws += 1


static func _tap(x: float, y: float) -> InputTypes.Tap:
	return InputTypes.Tap.new(x, y)


## The menus' old hit test (menu.ts before PickList): the first row within 4 px across and 3 up or down.
static func _old_menu_hit(rows: Array, x: float, y: float) -> int:
	for k: int in rows.size():
		var r: Box = rows[k]
		if x >= r.box_x - 4 and x <= r.box_x + r.box_w + 4 and y >= r.box_y - 3 and y <= r.box_y + r.box_h + 3:
			return k
	return -1


## A column of `n` rows `h` high and `gap` apart, from (x, y).
static func _column(n: int, x: float, y: float, w: float, h: float, gap: float) -> Array:
	var out: Array = []
	for k: int in n:
		out.append(Box.new(x, y + k * (h + gap), w, h))
	return out

# --- describe('where a tap lands (tapHit)') ---------------------------------------------------------------------------

func _rows() -> Array:
	return _column(3, 50, 100, 120, 18, 6)


func test_on_a_button_or_within_the_margin_round_it_edges_included() -> void:
	var rows: Array = _rows()
	var mx: float = Config.INPUT.TAP_MARGIN.X
	var my: float = Config.INPUT.TAP_MARGIN.Y
	check_bits(mx, 4)
	check_bits(my, 3)
	check_eq(PickList.tap_hit(rows, _tap(60, 105)), 0)
	check_eq(PickList.tap_hit(rows, _tap(50 - mx, 105)), 0)
	check_eq(PickList.tap_hit(rows, _tap(170 + mx, 130)), 1)
	check_eq(PickList.tap_hit(rows, _tap(60, 100 - my)), 0)
	check_eq(PickList.tap_hit(rows, _tap(60, 166 + my)), 2)


func test_nowhere_beyond_the_margin_nor_on_a_corner_farther_than_both_margins() -> void:
	var rows: Array = _rows()
	var mx: float = Config.INPUT.TAP_MARGIN.X
	var my: float = Config.INPUT.TAP_MARGIN.Y
	check_eq(PickList.tap_hit(rows, _tap(50 - mx - 0.5, 105)), -1)
	check_eq(PickList.tap_hit(rows, _tap(60, 100 - my - 0.5)), -1)
	check_eq(PickList.tap_hit(rows, _tap(60, 166 + my + 0.5)), -1)
	check_eq(PickList.tap_hit(rows, _tap(50 - mx - 1, 100 - my - 1)), -1)
	check_eq(PickList.tap_hit([], _tap(0, 0)), -1)


func test_where_two_margins_overlap_on_the_nearer_button_half_way_on_the_first() -> void:
	# Rows 2 px apart (a menu squeezed onto a short screen): the gap splits in the middle.
	var tight: Array = _column(2, 0, 0, 100, 18, 2)
	check_eq(PickList.tap_hit(tight, _tap(50, 18.5)), 0)
	check_eq(PickList.tap_hit(tight, _tap(50, 19)), 0)
	check_eq(PickList.tap_hit(tight, _tap(50, 19.5)), 1)
	# Inside a button is always that button, though the one above reaches 3 px into it.
	check_eq(PickList.tap_hit(tight, _tap(50, 20.5)), 1)
	# Side by side, 4 px apart (the choices held sideways).
	var pair: Array = [Box.new(0, 0, 100, 16), Box.new(104, 0, 100, 16)]
	check_eq(PickList.tap_hit(pair, _tap(101, 8)), 0)
	check_eq(PickList.tap_hit(pair, _tap(102, 8)), 0)
	check_eq(PickList.tap_hit(pair, _tap(103, 8)), 1)


func test_is_the_menus_old_hit_test_wherever_their_rows_were_never_closer_than_the_margins() -> void:
	var two: Array = _column(5, 10, 20, 120, 18, 6)
	two.append_array(_column(5, 138, 20, 120, 18, 6))
	var cases: Array = [_column(6, 48, 60, 120, 18, 6), two, _column(4, 30, 40, 160, 14, 6)]
	var bad: int = 0
	for rows: Array in cases:
		var right: float = -INF
		var bottom: float = -INF
		for r: Box in rows:
			right = maxf(right, r.box_x + r.box_w)
			bottom = maxf(bottom, r.box_y + r.box_h)
		right += 8
		bottom += 8
		# y and x from 0 by 0.5 (exact: halves), as the TS's `y += 0.5`.
		var y: float = 0
		while y <= bottom:
			var x: float = 0
			while x <= right:
				var got: int = PickList.tap_hit(rows, _tap(x, y))
				var want: int = _old_menu_hit(rows, x, y)
				if got != want:
					bad += 1
					if bad <= 5:
						check_eq(got, want, "%s, %s" % [JsNumber.to_str(x), JsNumber.to_str(y)])
				x += 0.5
			y += 0.5
	check_eq(bad, 0, "taps that differ from the old hit test")


func test_rows_under_6_px_apart_from_half_way_down_the_gap_to_3_px_under_the_upper_row_now_goes_to_the_row_below() -> void:
	# The menus built with 3 to 5 px gaps (the story menu and a level's scenes 3, the story pause
	# and CONTROLS 4, LEVEL END 5) and a menu squeezed to 2 px: everything else is as before.
	for gap: float in [2.0, 3.0, 4.0, 5.0]:
		var rows: Array = _column(3, 0, 0, 120, 16, gap)
		var changed: Array[float] = []
		var y: float = -4
		while y <= 3 * 16 + 2 * gap + 4:
			if PickList.tap_hit(rows, _tap(60, y)) != _old_menu_hit(rows, 60, y):
				changed.append(y)
			y += 0.25
		var want: Array[float] = []
		for b: float in [16.0, 32 + gap]:
			var yy: float = b + gap / 2 + 0.25
			while yy <= b + 3:
				want.append(yy)
				yy += 0.25
		check_eq(changed, want, "%d px" % int(gap))


func test_squeezed_2_px_gaps_a_tap_on_the_top_of_a_row_picks_that_row_not_the_one_above_as_the_old_test_did() -> void:
	var rows: Array = _column(4, 0, 0, 120, 18, 2)
	# The second row's top line: the old test gave it to the first row (its margin reaches 3 px below).
	check_eq(_old_menu_hit(rows, 60, 20), 0)
	check_eq(PickList.tap_hit(rows, _tap(60, 20)), 1)
	# Every tap goes to a row that holds it in its margin, and to the nearest of them.
	# The column runs from 0 to 78: with the margins, from -3 to 81.
	var y: float = -3
	while y <= 81:
		var k: int = PickList.tap_hit(rows, _tap(60, y))
		var dist: Array[float] = []
		var nearest: float = INF
		for r: Box in rows:
			var d: float = JsMath.max(JsMath.max(r.box_y - y, 0.0), y - (r.box_y + r.box_h))
			dist.append(d)
			nearest = JsMath.min(nearest, d)
		check(k >= 0, "%s: a row" % JsNumber.to_str(y))
		if k >= 0:
			check_bits(dist[k], nearest, "%s: the nearest" % JsNumber.to_str(y))
		y += 0.25

# --- describe('the arrows') -------------------------------------------------------------------------------------------

func test_up_and_down_wrap_round_a_column_left_and_right_do_nothing_there() -> void:
	var down: Array[float] = []
	var up: Array[float] = []
	for k: float in [0.0, 1.0, 2.0]:
		down.append(PickList.column_step(k, 3, "down"))
		up.append(PickList.column_step(k, 3, "up"))
	check_eq(down, [1.0, 2.0, 0.0] as Array[float])
	check_eq(up, [2.0, 0.0, 1.0] as Array[float])
	check_bits(PickList.column_step(1, 3, "left"), 1)


## The menu's old arrows (menu.ts before PickList).
static func _old(k: float, n: float, per: float, dir: String) -> float:
	if dir == "up":
		return JsMath.rem(k + n - 1, n)
	if dir == "down":
		return JsMath.rem(k + 1, n)
	var cols: float = ceilf(n / per)
	var col: float = JsMath.rem(floorf(k / per) + (-1.0 if dir == "left" else 1.0) + cols, cols)
	return JsMath.min(n - 1, col * per + JsMath.rem(k, per))


func test_a_menu_in_columns_menu_step_moves_as_it_always_did() -> void:
	# The menu's old arrows, for every size, column height and button.
	for n: int in range(1, 14):
		for per: int in range(1, n + 1):
			for k: int in n:
				for dir: String in ["up", "down", "left", "right"]:
					check_bits(Menu.menu_step(k, n, per, dir), _old(k, n, per, dir),
						"%d of %d, %d a column, %s" % [k, n, per, dir])

# --- describe('a list of buttons picked with keys and taps (PickList)') ---------------------------------------------

## The TS `frame(opts)`: an input with the arrows, the continue key and the taps of this frame.
static func _frame(keys: Array[String] = [], go: bool = false, taps: Array = []) -> SvInput:
	var input: SvInput = SvInput.new()
	for k: String in keys:
		input.trigger(k)
	if go:
		input.trigger("confirm")
	for t: Array in taps:
		input.push_tap(t[0], t[1])
	return input


static func _nav() -> PickList.ListNav:
	return PickList.ListNav.new(["up", "down"], func(k: float, n: float, dir: String) -> float:
		return PickList.column_step(k, n, dir))


static func _buttons(n: int) -> Array:
	return _column(n, 0, 0, 100, 16, 4)


func test_the_arrows_move_the_selection_and_show_it_the_arrows_it_does_not_answer_stay_for_the_screen() -> void:
	var list: PickList = PickList.new(_buttons(3))
	var input: SvInput = _frame(["down", "left"])
	check_bits(list.pick(input, _nav(), 0), -1)
	check_bits(list.selected, 1)
	check(list.keyboard, "the keyboard is in use")
	check(input.consume("left"), "left stays for the screen")
	var sels: Array[bool] = []
	for b: Box in list.buttons:
		sels.append(b.sel)
	check_eq(sels, [false, true, false] as Array[bool])


func test_a_continue_key_picks_the_selection_a_locked_one_too_and_paints_nothing() -> void:
	var list: PickList = PickList.new(_buttons(3))
	list.selected = 2
	check_bits(list.pick(_frame([], true), _nav(), 0), 2)
	var draws: Array[int] = []
	for b: Box in list.buttons:
		draws.append(b.draws)
	check_eq(draws, [0, 0, 0] as Array[int])


func test_a_tap_picks_the_button_it_lands_on_and_selects_it_a_tap_on_nothing_picks_nothing() -> void:
	var list: PickList = PickList.new(_buttons(3))
	check_bits(list.pick(_frame([], false, [[50.0, 300.0]]), _nav(), 0), -1)
	# 3 px right of the second button (at 0-100, 20-36) and 1 px under it: in its margin, nearer it than the third (at 40).
	check_bits(list.pick(_frame([], false, [[50.0, 300.0], [103.0, 37.0]]), _nav(), 0), 1)
	check_bits(list.selected, 1)
	# Not shown (the keyboard is not in use): the selection marks a button only for the keys.
	var any: bool = false
	for b: Box in list.buttons:
		any = any or b.sel
	check(not any, "no button marked")


func test_the_selection_blinks_four_times_a_second() -> void:
	var list: PickList = PickList.new(_buttons(2))
	list.keyboard = true
	list.paint_all(0.1)
	check((list.buttons[0] as Box).blink, "blinks at 0.1")
	list.paint_all(0.3)
	check(not (list.buttons[0] as Box).blink, "dark at 0.3")
