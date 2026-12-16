## Port of tests/choiceTaps.test.ts
extends TestCase
## The dialogue's choices take taps as the menus do (DialogueBox, godot/src/ui/story/dialogue_box.gd, its choices a
## PickList), and a menu takes taps by the same rule (Menu, godot/src/ui/widgets/menu.gd): every it() of the two
## describe blocks as a test_* method. The TS mocks PIXI and PixelText (6 px a glyph, 8 px a line, 2 px between lines:
## enough to wrap a long label); here the real nodes and PixelText (the baked font: 8 px a glyph), so a long label
## wraps on more lines and the rows are taller: every check reads the rectangles the box made, as the TS's do, and
## none depends on the mock's metrics. The TS's Input stand-in (`frame`: the arrows and continue keys pressed this
## frame, and the taps) is a real SvInput (as test_pick_list.gd: the arrows `trigger`ed, a continue key as "confirm",
## the taps pushed with `push_tap`). The sweeps reuse one SvInput per sweep, emptied before each tap (`clear_pending`:
## one tap a frame, nothing else pending, as the TS's fresh frame). The TS sweeps every pixel of the area round the
## buttons (and every half pixel down a menu); a tap there costs a repaint of every button (about 60 us each through
## SvGraphics), which took 45 s here, so the sweeps take every place where tap_hit's answer can change instead
## (`_samples`: on each axis each box's edges, one pixel either side, its middle, the margin's edges and one beyond,
## the middle of each gap and half a pixel and a pixel either side of it, the sweep's ends; then every pair of them),
## where a box or the rule taken from elsewhere would differ. The spy on ChoiceButton.draw (a turn of the screen)
## reads the buttons' boxes instead: the selection is painted purple (Retro.paint_button). The fixtures of the box's
## layout over many views are test_story_ui.gd's.

const M_X: float = Config.INPUT.TAP_MARGIN.X
const M_Y: float = Config.INPUT.TAP_MARGIN.Y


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


## A rectangle as the TS test takes it from a button: {boxX, boxY, boxW, boxH} (a Depth.Rect here).
class Box:
	extends RefCounted
	var box_x: float
	var box_y: float
	var box_w: float
	var box_h: float

	func _init(x: float, y: float, w: float, h: float) -> void:
		box_x = x
		box_y = y
		box_w = w
		box_h = h


## The TS `choices(w, h, options)`: a dialogue box on a `w` x `h` view with these choices shown, and their rectangles.
class Choices:
	extends RefCounted
	var box: DialogueBox
	var rects: Array[Box] = []
	var _input: SvInput = SvInput.new()

	func _init(w: float, h: float, options: Array) -> void:
		box = DialogueBox.new()
		box.layout(w, h)
		box.set_choices(options)
		for b: DialogueBox.ChoiceButton in box._choice_list.buttons:
			rects.append(Box.new(b.box_x, b.box_y, b.box_w, b.box_h))

	## A tap at (x, y), alone in its frame: the index picked, or -1.
	func tap(x: float, y: float) -> int:
		_input.clear_pending()
		_input.push_tap(x, y)
		return int(box.update_choices(_input))

	func free_box() -> void:
		box.free()


static func _opt(label: String, locked: String = "") -> Dictionary:
	return {"label": label} if locked == "" else {"label": label, "locked": locked}


static func _three() -> Array:
	return [_opt("TAKE THE CROSS"), _opt("STAY HOME"), _opt("ASK THE PROFESSOR")]


static func _tap_hit(rects: Array[Box], x: float, y: float) -> int:
	return PickList.tap_hit(rects, InputTypes.Tap.new(x, y))

# --- describe("the dialogue's choices take taps as a menu's rows do") -------------------------------------------------

func test_upright_a_tap_up_to_4_px_beside_a_choice_or_3_px_above_or_below_it_picks_it() -> void:
	# (the old list took none beside, 2 above and below)
	var c: Choices = Choices.new(216, 400, _three())
	check_eq(c.rects.size(), 3)
	for k: int in c.rects.size():
		var r: Box = c.rects[k]
		var mid: float = r.box_y + r.box_h / 2
		check_eq(c.tap(r.box_x - M_X, mid), k, "left of %d" % k)
		check_eq(c.tap(r.box_x + r.box_w + M_X, mid), k, "right of %d" % k)
		check_eq(c.tap(r.box_x - M_X - 1, mid), -1, "beyond the left of %d" % k)
	var first: Box = c.rects[0]
	var last: Box = c.rects[2]
	check_eq(c.tap(first.box_x + 20, first.box_y - M_Y), 0)
	check_eq(c.tap(last.box_x + 20, last.box_y + last.box_h + M_Y), 2)
	check_eq(c.tap(last.box_x + 20, last.box_y + last.box_h + M_Y + 1), -1)
	c.free_box()


func test_between_two_choices_4_px_apart_the_nearer_one_half_way_the_upper_one() -> void:
	var c: Choices = Choices.new(216, 400, _three())
	var a: Box = c.rects[0]
	var b: Box = c.rects[1]
	var gap: float = b.box_y - (a.box_y + a.box_h)
	check_bits(gap, 4)
	check_eq(c.tap(60, a.box_y + a.box_h + 1), 0)
	check_eq(c.tap(60, a.box_y + a.box_h + 2), 0)
	check_eq(c.tap(60, a.box_y + a.box_h + 3), 1)
	c.free_box()


## The coordinates a sweep from `from` to `to` takes on one axis, sorted, each once: for every box's span [a, b] (its
## edges on that axis) a, b, one pixel either side of each, the middle, and the margin `m`'s edges and one beyond
## (a - m, a - m - 1, b + m, b + m + 1); for every gap between two spans that follow each other, its middle and half a
## pixel and a pixel either side; `from` and `to`. Only those within [from, to].
static func _samples(spans: Array[Array], m: float, from: float, to: float) -> Array[float]:
	var raw: Array[float] = [from, to]
	for sp: Array in spans:
		var a: float = sp[0]
		var b: float = sp[1]
		raw.append_array([a - m - 1, a - m, a - 1, a, a + 1, (a + b) / 2, b - 1, b, b + 1, b + m, b + m + 1])
	var sorted: Array[Array] = spans.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	for k: int in range(1, sorted.size()):
		var g0: float = sorted[k - 1][1]
		var g1: float = sorted[k][0]
		if g1 > g0:
			var mid: float = (g0 + g1) / 2
			raw.append_array([mid - 1, mid - 0.5, mid, mid + 0.5, mid + 1])
	var seen: Dictionary[float, bool] = {}
	var out: Array[float] = []
	for v: float in raw:
		if v >= from and v <= to and not seen.has(v):
			seen[v] = true
			out.append(v)
	out.sort()
	return out


## The boxes' spans across (x) or down (y).
static func _spans(rects: Array[Box], across: bool) -> Array[Array]:
	var out: Array[Array] = []
	for r: Box in rects:
		out.append([r.box_x, r.box_x + r.box_w] if across else [r.box_y, r.box_y + r.box_h])
	return out


func test_every_tap_lands_where_the_shared_rule_tap_hit_puts_it_upright_and_sideways_with_long_labels_too() -> void:
	var views: Array[Array] = [[216.0, 400.0], [192.0, 310.0], [480.0, 216.0], [341.0, 211.0]]
	var sets: Array[Array] = [_three(), [_opt("YES"), _opt("NO")],
		[_opt("A VERY LONG ANSWER THAT WRAPS ON TWO LINES AT LEAST, EVEN ON A WIDE VIEW"), _opt("SHORT", "TOO UNMOVED"),
			_opt("THIRD")]]
	var taps: int = 0
	for v: Array in views:
		var w: float = v[0]
		var h: float = v[1]
		for opts: Array in sets:
			var c: Choices = Choices.new(w, h, opts)
			var top: float = INF
			var bottom: float = -INF
			for r: Box in c.rects:
				top = minf(top, r.box_y)
				bottom = maxf(bottom, r.box_y + r.box_h)
			top -= 6
			bottom += 6
			var xs: Array[float] = _samples(_spans(c.rects, true), M_X, -2, w + 2)
			var ys: Array[float] = _samples(_spans(c.rects, false), M_Y, top, bottom)
			var bad: int = 0
			for y: float in ys:
				for x: float in xs:
					taps += 1
					var got: int = c.tap(x, y)
					var want: int = _tap_hit(c.rects, x, y)
					if got != want:
						bad += 1
						if bad <= 5:
							check_eq(got, want, "%s x %s: %s, %s" % [JsNumber.to_str(w), JsNumber.to_str(h),
								JsNumber.to_str(x), JsNumber.to_str(y)])
			check_eq(bad, 0, "%s x %s, %d choices: taps elsewhere than tap_hit" % [JsNumber.to_str(w), JsNumber.to_str(h),
				opts.size()])
			c.free_box()
	check(taps > 1000, "the sweeps tapped %d times" % taps)


func test_sideways_two_by_two_between_the_columns_4_px_apart_the_nearer_choice() -> void:
	var c: Choices = Choices.new(480, 216, [_opt("ONE"), _opt("TWO"), _opt("THREE"), _opt("FOUR")])
	var a: Box = c.rects[0]
	var b: Box = c.rects[1]
	check_bits(b.box_y, a.box_y)
	var right: float = a.box_x + a.box_w
	check_bits(b.box_x - right, 4)
	var mid: float = a.box_y + a.box_h / 2
	check_eq(c.tap(right + 1, mid), 0)
	check_eq(c.tap(right + 3, mid), 1)
	c.free_box()


func test_a_locked_choice_tapped_is_picked_and_selected_a_continue_key_then_repeats_it_never_another_choice() -> void:
	# (the caller says why it does not work)
	var c: Choices = Choices.new(216, 400, [_opt("GO"), _opt("FIGHT", "TOO UNMOVED"), _opt("WAIT")])
	var r: Box = c.rects[1]
	check_eq(c.tap(r.box_x + 10, r.box_y + 4), 1)
	check_bits(c.box.update_choices(_frame([], true)), 1)
	c.free_box()


func test_the_keys_as_before_the_first_open_choice_selected_the_arrows_wrap_round_a_column_in_the_grid_sideways() -> void:
	var upright: Choices = Choices.new(216, 400, [_opt("X", "NO"), _opt("GO"), _opt("WAIT")])
	check_bits(upright.box.update_choices(_frame([], true)), 1)
	check_bits(upright.box.update_choices(_frame(["down"])), -1)
	check_bits(upright.box.update_choices(_frame(["down"], true)), 0)
	# Left and right do nothing in a column.
	check_bits(upright.box.update_choices(_frame(["right"], true)), 0)
	var sideways: Choices = Choices.new(480, 216, [_opt("ONE"), _opt("TWO"), _opt("THREE"), _opt("FOUR")])
	check_bits(sideways.box.update_choices(_frame(["right"], true)), 1)
	check_bits(sideways.box.update_choices(_frame(["down"], true)), 3)
	check_bits(sideways.box.update_choices(_frame(["up", "left"], true)), 0)
	upright.free_box()
	sideways.free_box()


## Whether a choice button's box was last painted as the keyboard's selection (paint_button's fill: purple).
static func _painted_selected(b: DialogueBox.ChoiceButton) -> bool:
	var fills: Array[SvGraphics.Fill] = b._box.fills
	return not fills.is_empty() and int(fills[0].color) == 0x3a1050


func test_a_turn_of_the_screen_keeps_the_selection_and_the_keyboard_marker() -> void:
	var c: Choices = Choices.new(216, 400, _three())
	c.box.update_choices(_frame(["down"]))
	c.box.update_choices(_frame(["down"]))
	c.box.layout(480, 216)
	# The new buttons, drawn as they are placed: the marker on the third.
	var sel: Array[bool] = []
	for b: DialogueBox.ChoiceButton in c.box._choice_list.buttons:
		sel.append(_painted_selected(b))
	check_eq(sel, [false, false, true] as Array[bool])
	check_bits(c.box.update_choices(_frame([], true)), 2)
	c.free_box()


func test_no_choices_nothing_picked_the_frame_left_alone() -> void:
	var box: DialogueBox = DialogueBox.new()
	box.layout(216, 400)
	var input: SvInput = _frame([], true)
	check_bits(box.update_choices(input), -1)
	check(input.consume_continue(), "the continue key is still there")
	box.free()

# --- describe('a menu takes taps by the same rule') -------------------------------------------------------------------

## The TS `menu(n, maxHeight)`: a menu of `n` rows laid out at (108, 60) in `max_height`, the rows' rectangles, and
## `tap`: the row a tap picks (its action run), or -1.
class Rows:
	extends RefCounted
	var m: Menu
	var rects: Array[Box] = []
	var picked: Array[int] = []
	var _input: SvInput = SvInput.new()

	func _init(n: int, max_height: float = INF, w: float = NAN, h: float = NAN, gap: float = NAN) -> void:
		var items: Array[Menu.MenuItem] = []
		var picks: Array[int] = picked
		for k: int in n:
			items.append(Menu.item("ROW %d" % k, func() -> void: picks.push_back(k)))
		m = Menu.new(items) if is_nan(w) else Menu.new(items, w, h, gap)
		m.layout(108, 60, max_height)
		for k: int in n:
			var r: Depth.Rect = m.row_rect(k)
			rects.append(Box.new(r.x, r.y, r.w, r.h))

	func tap(x: float, y: float) -> int:
		picked.clear()
		_input.clear_pending()
		_input.push_tap(x, y)
		m.update(1.0 / 60.0, _input)
		return picked[0] if picked.size() else -1

	func free_menu() -> void:
		m.free()


func test_wherever_it_is_tapped_at_its_full_height_squeezed_and_in_columns() -> void:
	# 12 rows: at full height (6 px gaps), squeezed to 2 px gaps, and in two columns.
	for max_height: float in [INF, 12.0 * 18 + 11 * 2, 150.0]:
		var rows: Rows = Rows.new(12, max_height)
		check_eq(rows.m.columns, max_height == 150.0, "%s: columns" % JsNumber.to_str(max_height))
		var top: float = INF
		var bottom: float = -INF
		var left: float = INF
		var right: float = -INF
		for r: Box in rows.rects:
			top = minf(top, r.box_y)
			bottom = maxf(bottom, r.box_y + r.box_h)
			left = minf(left, r.box_x)
			right = maxf(right, r.box_x + r.box_w)
		top -= 5
		bottom += 5
		left -= 6
		right += 6
		var xs: Array[float] = _samples(_spans(rows.rects, true), M_X, left, right)
		var ys: Array[float] = _samples(_spans(rows.rects, false), M_Y, top, bottom)
		var bad: int = 0
		for y: float in ys:
			for x: float in xs:
				var got: int = rows.tap(x, y)
				var want: int = _tap_hit(rows.rects, x, y)
				if got != want:
					bad += 1
					if bad <= 5:
						check_eq(got, want, "%s: %s, %s" % [JsNumber.to_str(max_height), JsNumber.to_str(x), JsNumber.to_str(y)])
		check_eq(bad, 0, "%s: taps elsewhere than tap_hit" % JsNumber.to_str(max_height))
		rows.free_menu()


func test_the_menus_built_with_rows_under_6_px_apart_at_their_own_sizes_every_tap_by_the_shared_rule() -> void:
	# A row's top edge is that row.
	var tight: Array[Array] = [
		["the story menu", 10, 200.0, 14.0, 3.0],
		["a level's scenes", 7, 200.0, 14.0, 3.0],
		["the story pause", 8, 140.0, 16.0, 4.0],
		["CONTROLS", 8, 176.0, 16.0, 4.0],
		["LEVEL END", 3, 120.0, 16.0, 5.0],
	]
	for t: Array in tight:
		var label: String = t[0]
		var n: int = t[1]
		var h: float = t[3]
		var gap: float = t[4]
		var rows: Rows = Rows.new(n, INF, t[2], h, gap)
		check_bits(rows.rects[1].box_y - (rows.rects[0].box_y + rows.rects[0].box_h), gap, label)
		var y: float = 55
		while y <= rows.rects[n - 1].box_y + h + 5:
			check_eq(rows.tap(108, y), _tap_hit(rows.rects, 108, y), "%s: y %s" % [label, JsNumber.to_str(y)])
			y += 0.5
		check_eq(rows.tap(108, rows.rects[1].box_y), 1, "%s: the second row's top edge" % label)
		rows.free_menu()


func test_squeezed_the_top_line_of_a_row_is_that_row_it_went_to_the_row_above() -> void:
	var rows: Rows = Rows.new(12, 12.0 * 18 + 11 * 2)
	var r: Box = rows.rects[5]
	check_bits(r.box_y - (rows.rects[4].box_y + rows.rects[4].box_h), 2)
	check_eq(rows.tap(r.box_x + 30, r.box_y), 5)
	rows.free_menu()


func test_in_columns_left_and_right_step_across_them_and_up_and_down_through_them_all() -> void:
	# 12 rows in 150 px: two columns of 6.
	var rows: Rows = Rows.new(12, 150)
	var picks: Array[float] = []
	for key: String in ["right", "down", "left", "up", "up"]:
		rows.m.update(1.0 / 60.0, _frame([key]))
		picks.push_back(rows.m.selected)
	check_eq(picks, [6.0, 7.0, 1.0, 0.0, 11.0] as Array[float])
	rows.free_menu()
