extends TestCase
## Godot-only (phase 11, the mini-games' frame UI; the TS tests that touch these files are test_minigame_frame.gd's,
## test_action_games.gd's and the word games' of phase 12, whose pure cases are checked here too): ResultBanner
## (godot/src/ui/minigames/result_banner.gd), ButtonList (button_list.gd), RetryView (retry_view.gd), ActionHints
## (action_hints.gd), ButtonPicker (godot/src/story/minigames/button_picker.gd) and RetryChoice (retry_choice.gd) against
## the TS from the fixtures minigame_ui/* (scripts/godot/dump/minigame_ui.dump.ts, made in the harness's Chromium on the
## booted game: its pixel font):
## - `banner/geometry`: banner_height, banner_text_width, banner_block and banner_rect over upright, sideways, odd, tiny,
##   zero, negative and NaN views, line widths and heights, and every kind of `at` (null, negative, halves, past the
##   bottom, NaN), by their bits;
## - `banner/runs/*`: a ResultBanner shown in each tone with one, two and three wrapped lines, with and without sub-lines,
##   with place callbacks (the heights they are asked), laid out again at other views: its rect, tone, sub-text and whole
##   drawing (every PixelText's content, colour, scale, wrap width, line gap, align, shadow, place, pivot, size, alpha and
##   visibility; the plate's fills; the containers) after every op;
## - `list/runs`: a ButtonList through add (with and without `even`, odd, tiny, zero and negative widths), add_row,
##   place, clear, and draw_highlight with the blink on and off;
## - `retry_view`: a RetryView laid out under banners of one, two and three lines at upright, sideways, odd and negative
##   views and painted with a hidden and a shown cursor;
## - `picker/cursor`, `picker/runs`, `picker/taps`: KeyCursor's moves (columns, the toggle, grids), ButtonPicker's picks
##   over scripted taps, presses, releases and keys (first, guard, steps, a shrinking list), and a tap at every place
##   around the boxes where the answer can change (INPUT.TAP_MARGIN, the nearer of two, the left third);
## - `retry/*`: RetryChoice stepped at 1/60: RETRY_DELAY with every press dropped, the armed rule, TRY AGAIN and GO ON by
##   keys and taps, the autopilot's tap (a fake autopilot whose tap logs and pushes it), the screen turned: every step's
##   result, t, live, the view's visibility, armed, tapped, the cursor, what the input still holds and the view's drawing;
## - `hints`: ActionHints' texts over their inputs (every count to 99/99, both inputs, odd numbers).
## A node's position and alpha are float32 in Godot: compared with the TS double rounded to float32, by value; every
## other number by its bits.

const DT: float = 1.0 / 60.0
const C := Config.C


## A cursor that answers a fixed index (the TS dump's `{ current: () => k }`).
class FixedCursor extends RefCounted:
	var k: int

	func _init(p_k: int) -> void:
		k = p_k

	func current(_count: int) -> int:
		return k


## The dump's fake autopilot: its tap logs [x, y] and pushes a tap into the run's input.
class FakePilot extends Autopilot:
	var _in: SvInput
	var _log_to: Array

	func _init(p_in: SvInput, p_log: Array) -> void:
		super()
		_in = p_in
		_log_to = p_log

	func tap(_ctx: StoryScene, x: float, y: float) -> void:
		_log_to.append([x, y])
		_in.push_tap(x, y)

# --- The drawing, as the dump writes it -------------------------------------------------------------------------------

static func _label(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


static func _fills(g: SvGraphics) -> Array:
	var out: Array = []
	for f: SvGraphics.Fill in g.fills:
		var rects: Array = []
		for s: SvGraphics.Shape in f.shapes:
			var r: SvGraphics.RectShape = s
			rects.append([r.x, r.y, r.w, r.h])
		out.append([f.color, f.alpha, rects])
	return out


## The dump's `flat`: the display tree under `n` (itself first), depth first, a record a node.
static func _flat(n: Node, out: Array) -> Array:
	if n is PixelText:
		var t: PixelText = n
		out.append(["t", _label(t), t.style["color"], t.style["scale"], t.style["max_width"], t.style["line_gap"],
			t.style["align"], t.style["shadow"], t.position.x, t.position.y, t.pivot_x, t.pivot_y, t.text_width,
			t.text_height, t.modulate.a, t.visible])
		return out
	if n is SvGraphics:
		var g: SvGraphics = n
		out.append(["g", g.position.x, g.position.y, g.modulate.a, g.visible, _fills(g)])
		return out
	var c: Node2D = n
	out.append(["c", c.position.x, c.position.y, c.scale.x, c.scale.y, c.rotation, c.modulate.a, c.visible,
		c.get_child_count()])
	for k: Node in c.get_children():
		_flat(k, out)
	return out


## What each field of a record is: "n" a node's float32 value (against the TS double rounded to float32, by value),
## "e" exact (numbers by their bits, any NaN for any NaN; fills, texts, flags).
const KINDS: Dictionary = {
	"t": ["e", "e", "e", "e", "e", "e", "e", "e", "n", "n", "e", "e", "e", "e", "n", "e"],
	"g": ["e", "n", "n", "n", "e", "e"],
	"c": ["e", "n", "n", "n", "n", "n", "n", "e", "e"],
}


## Where a record differs from the TS's ("" when it agrees).
static func _record_diff(got: Array, want: Variant, path: String) -> String:
	if not want is Array:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	var wa: Array = want
	if got.is_empty() or wa.is_empty() or got[0] != wa[0] or got.size() != wa.size():
		return "%s: %s, want %s" % [path, str(got), str(wa)]
	var kinds: Array = KINDS[got[0]]
	for k: int in got.size():
		if kinds[k] == "n":
			var a: float = float(got[k])
			var b: float = JsMath.fround(float(wa[k]))
			if not ((is_nan(a) and is_nan(b)) or a == b):
				return "%s[%d]: %s, want %s (%s)" % [path, k, JsNumber.to_str(a), JsNumber.to_str(b), str(wa)]
		else:
			var d: String = _diff(got[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
	return ""


## Where `got` and `want` first differ ("" when they agree): Arrays item by item, numbers by their bits (any NaN equals
## any NaN), the rest exactly.
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s, want %s" % [path, JsNumber.to_str(a), JsNumber.to_str(b)]
	if gt == TYPE_ARRAY and wt == TYPE_ARRAY:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga), str(wa)]
		for k: int in ga.size():
			var d: String = _diff(ga[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


## The trees compared record by record: the first difference.
static func _tree_diff(got: Array, want: Array, path: String) -> String:
	if got.size() != want.size():
		return "%s: %d nodes, want %d (%s, want %s)" % [path, got.size(), want.size(), str(got), str(want)]
	for k: int in got.size():
		var d: String = _record_diff(got[k], want[k], "%s, node %d" % [path, k])
		if d != "":
			return d
	return ""


## The dump's tree changes ([length, [[index, record]]]) applied to the TS tree as it stood.
static func _patch(tree: Array, ch: Array) -> void:
	tree.resize(int(ch[0]))
	for e: Array in ch[1]:
		tree[int(e[0])] = e[1]


## Nodes queued for freeing (remove_child plus queue_free: the test runner never flushes the queue), freed now.
static func _free_queued(nodes: Array) -> void:
	for n: Variant in nodes:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()


## The labels of a list's buttons (to free them once a clear queued them).
static func _labels(list: Array[ButtonList.ListButton]) -> Array:
	var out: Array = []
	for b: ButtonList.ListButton in list:
		out.append(b.t)
	return out


static func _rect(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]

# --- The banner's geometry --------------------------------------------------------------------------------------------

func test_the_banner_geometry_is_the_ts_s() -> void:
	var f: Dictionary = Fixtures.load("minigame_ui/banner/geometry")
	for row: Array in f["heights"]:
		check_bits(ResultBanner.banner_height(row[0]), row[1], "banner_height(%s)" % str(row[0]))
	for row: Array in f["widths"]:
		check_bits(ResultBanner.banner_text_width(row[0]), row[1], "banner_text_width(%s)" % str(row[0]))
	var blocks: int = 0
	for row: Array in f["blocks"]:
		var line_size: ResultBanner.Block = ResultBanner.Block.new(row[0], row[1])
		var sub_size: ResultBanner.Block = null if row[2] == null else ResultBanner.Block.new(row[2][0], row[2][1])
		var b: ResultBanner.Block = ResultBanner.banner_block(line_size, sub_size)
		check_eq(_diff([b.w, b.h], [row[3], row[4]], "banner_block%s" % str(row.slice(0, 3))), "")
		blocks += 1
	check_eq(blocks, 72, "the blocks")
	var rects: int = 0
	for v: Dictionary in f["views"]:
		var w: float = v["w"]
		var h: float = v["h"]
		var bad: int = 0
		for row: Array in v["byText"]:
			var d: String = _diff(_rect(ResultBanner.banner_rect(w, h, row[0], 8.0)), row.slice(1),
				"banner_rect(%s, %s, %s, 8)" % [str(w), str(h), str(row[0])])
			check_eq(d, "")
			bad += 1 if d != "" else 0
			rects += 1
		for row: Array in v["byAt"]:
			var r: Depth.Rect = ResultBanner.banner_rect(w, h, 100.0, row[0]) if row[1] == null \
				else ResultBanner.banner_rect(w, h, 100.0, row[0], row[1])
			var d: String = _diff(_rect(r), row.slice(2), "banner_rect(%s, %s, 100, %s, %s)" % [str(w), str(h), str(row[0]),
				str(row[1])])
			check_eq(d, "")
			bad += 1 if d != "" else 0
			rects += 1
		if bad > 3:
			break
	check(rects >= 2500, "only %d rects" % rects)


## tests/minigameFrame.test.ts, "the end banner" (the pure cases; the frame's are test_minigame_frame.gd's).
func test_the_banner_sits_across_the_board_and_where_the_game_asks() -> void:
	for v: Array in [[192.0, 310.0], [216.0, 400.0], [430.0, 200.0], [341.0, 211.0], [320.0, 198.0], [523.0, 235.0]]:
		var w: float = v[0]
		var h: float = v[1]
		var r: Depth.Rect = ResultBanner.banner_rect(w, h, ResultBanner.banner_text_width(w), 20)
		check(r.x >= 0 and r.x + r.w <= w and r.y + r.h <= h, "on the screen at %s" % str(v))
		check(r.y >= (Sideways.SIDEWAYS_TOP if w > h else 60.0), "under the HUD at %s" % str(v))
	var bh: float = ResultBanner.banner_height(8)
	check_bits(ResultBanner.banner_rect(216, 400, 100, 8, 300.0).y, 300)
	check_bits(ResultBanner.banner_rect(216, 400, 100, 8, 398.0).y, 400 - bh)
	check_bits(ResultBanner.banner_rect(216, 400, 100, 8, -5.0).y, 0)
	check_bits(ResultBanner.banner_rect(430, 200, 100, 8, 10.0).y, Sideways.SIDEWAYS_TOP)
	check_eq(_rect(ResultBanner.banner_rect(216, 400, 100, 8, null)), _rect(ResultBanner.banner_rect(216, 400, 100, 8)))
	var a: ResultBanner.Block = ResultBanner.banner_block(ResultBanner.Block.new(80, 8), null)
	check_eq([a.w, a.h], [80.0, 8.0])
	var b: ResultBanner.Block = ResultBanner.banner_block(ResultBanner.Block.new(80, 8), ResultBanner.Block.new(128, 18))
	check_eq([b.w, b.h], [128.0, 8.0 + 3 + 18])
	var c: ResultBanner.Block = ResultBanner.banner_block(ResultBanner.Block.new(160, 18), ResultBanner.Block.new(128, 18))
	check_eq([c.w, c.h], [160.0, 18.0 + 3 + 18])

# --- The banner drawn -------------------------------------------------------------------------------------------------

func test_the_banner_drawn_as_the_ts_draws_it() -> void:
	var ops_done: int = 0
	var shapes: Dictionary = {}
	for run_name: String in ["upright", "narrow", "sideways", "tablet", "odd", "tiny", "negative"]:
		var f: Dictionary = Fixtures.load("minigame_ui/banner/runs/" + run_name)
		var banner: ResultBanner = ResultBanner.new()
		var asked: Array = []
		var places: Dictionary = {
			"p250": func(bh: float) -> Variant:
				asked.append(bh)
				return 250.0,
			"pnull": func(bh: float) -> Variant:
				asked.append(bh)
				return null,
			"pneg": func(bh: float) -> Variant:
				asked.append(bh)
				return -5.0,
			"phalf": func(bh: float) -> Variant:
				asked.append(bh)
				return 123.5,
			"pbig": func(bh: float) -> Variant:
				asked.append(bh)
				return 1000000.0,
		}
		var want: Array = []
		var ops: Array = f["ops"]
		var bad: int = 0
		for k: int in ops.size():
			var op: Array = ops[k]
			asked.clear()
			if op[0] == "show":
				var place: Callable = Callable() if op[5] == null else places[op[5]]
				if op[6] == null:
					banner.show_result(op[1], op[2], op[3], op[4], place)
				else:
					banner.show_result(op[1], op[2], op[3], op[4], place, op[6])
			else:
				banner.layout(op[1], op[2])
			var o: Array = f["out"][k]
			var at: String = "%s op %d %s" % [run_name, k, str(op)]
			var d: String = _diff(_rect(banner.rect), o[0], at + ": rect")
			if d == "":
				d = _diff([banner.tone, banner.sub_text], [o[1], o[2]], at + ": tone, sub")
			if d == "":
				d = _diff(asked, o[3], at + ": asked")
			if d == "":
				_patch(want, o[4])
				d = _tree_diff(_flat(banner, []), want, at)
			check_eq(d, "")
			if d != "":
				bad += 1
				if bad > 3:
					break
			ops_done += 1
			# The shapes met upright: one, two and three lines, without and with sub-lines.
			if run_name == "upright":
				shapes["%d/%s" % [int(banner.line.text_height), str(banner.sub.visible)]] = true
		banner.free()
	check_eq(ops_done, 7 * 19, "every op")
	for s: String in ["8/false", "18/false", "28/false", "8/true", "18/true", "28/true"]:
		check(shapes.has(s), "a banner of shape %s: %s" % [s, str(shapes.keys())])


func test_the_banner_keeps_its_place_and_asks_again_at_every_layout() -> void:
	var banner: ResultBanner = ResultBanner.new()
	var asked: Array = []
	var place: Callable = func(bh: float) -> Variant:
		asked.append(bh)
		return 250.0
	banner.show_result("WON", "won", 216, 400, place)
	check_eq(asked, [ResultBanner.banner_height(8)])
	check_bits(banner.rect.y, 250)
	banner.layout(430, 200)
	check_eq(asked.size(), 2, "asked again when the screen turns")
	# A later show with no place keeps the one given.
	banner.show_result("LOST", "lost", 216, 400)
	check_eq(asked.size(), 3, "the place kept")
	check_bits(banner.rect.y, 250)
	check(not banner.sub.visible, "no sub-line")
	banner.show_result("WON", "rough", 216, 400, Callable(), "TWO SLIPS\n" + MiniGame.ROUGH_NOTE)
	check(banner.sub.visible, "the sub-line shows")
	check_eq(asked[asked.size() - 1], ResultBanner.banner_height(8 + 3 + 18))
	check_eq(banner.plate.fills[1].color, ColorUtil.hex(C.yellow), "a rough banner's frame is yellow")
	banner.free()

# --- The button list --------------------------------------------------------------------------------------------------

func test_the_button_list_as_the_ts() -> void:
	var f: Dictionary = Fixtures.load("minigame_ui/list/runs")
	var list: ButtonList = ButtonList.new()
	var want: Array = []
	var ops: Array = f["ops"]
	var lit: int = 0
	var blinks: Dictionary = {}
	for k: int in ops.size():
		var op: Array = ops[k]
		var row: Variant = null
		var hl: Variant = null
		match str(op[0]):
			"add":
				list.add(op[1], op[2], op[3], op[4], op[5], C.cyan if op[6] == null else str(op[6]),
					false if op[7] == null else bool(op[7]))
			"row":
				row = list.add_row(op[1], op[2], op[3], op[4], op[5])
			"place":
				list.place(list.buttons[int(op[1])], op[2], op[3])
			"clear":
				var old: Array = _labels(list.buttons)
				list.clear()
				for t: Variant in old:
					check((t as Node).get_parent() == null and (t as Node).is_queued_for_deletion(), "a label out and queued")
				_free_queued(old)
			"hl":
				var g: SvGraphics = SvGraphics.new()
				ButtonList.draw_highlight(g, list.buttons, FixedCursor.new(int(op[1])), op[2])
				hl = _fills(g)
				if not (hl as Array).is_empty():
					lit += 1
					blinks[(hl as Array)[5][0]] = true
				g.free()
		var o: Array = f["out"][k]
		var got: Array = []
		for b: ButtonList.ListButton in list.buttons:
			got.append([b.id, b.x, b.y, b.w, b.h])
		var at: String = "op %d %s" % [k, str(op)]
		var d: String = _diff(got, o[0], at + ": buttons")
		if d == "":
			d = _diff(row, o[1], at + ": the row's height")
		if d == "":
			d = _diff(hl, o[2], at + ": the highlight")
		if d == "":
			_patch(want, o[3])
			d = _tree_diff(_flat(list, []), want, at)
		check_eq(d, "")
	check(lit >= 12, "only %d highlights drawn" % lit)
	check(blinks.has(ColorUtil.hex(C.white)) and blinks.has(ColorUtil.hex(C.yellow)), "the blink both ways")
	list.free()

# --- The retry view ---------------------------------------------------------------------------------------------------

func test_the_retry_view_laid_out_and_painted_as_the_ts() -> void:
	var cases: Array = Fixtures.load("minigame_ui/retry_view")
	var paints: int = 0
	var bad: int = 0
	for c: Dictionary in cases:
		var w: float = c["w"]
		var h: float = c["h"]
		var text_h: float = c["textH"]
		var banner: Depth.Rect = ResultBanner.banner_rect(w, h, JsMath.min(232, ResultBanner.banner_text_width(w)), text_h)
		var at: String = "%s x %s, %s" % [str(w), str(h), str(text_h)]
		check_eq(_diff(_rect(banner), c["banner"], at + ": the banner"), "")
		var view: RetryView = RetryView.new()
		view.layout(w, h, banner, c["labels"])
		var want: Array = []
		for p: Array in c["paints"]:
			var cursor: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
			if int(p[0]) >= 0:
				cursor.select(int(p[0]))
				cursor.show(2)
			view.paint(cursor, p[1])
			_patch(want, p[2])
			var d: String = _tree_diff(_flat(view, []), want, "%s, cursor %s at %s" % [at, str(p[0]), str(p[1])])
			check_eq(d, "")
			if d != "":
				bad += 1
			paints += 1
		view.free()
		if bad > 3:
			break
	check_eq(paints, 19 * 3 * 6, "every paint")

# --- The key cursor ---------------------------------------------------------------------------------------------------

## A step by the dump's name (null: the default, an empty Callable).
static func _step(step_name: Variant) -> Callable:
	if step_name == null:
		return Callable()
	match str(step_name):
		"column":
			return func(k: float, n: float, dir: String) -> float: return PickList.column_step(k, n, dir)
		"toggle":
			return RetryChoice._TOGGLE
		"grid2":
			return func(k: float, n: float, dir: String) -> float: return StoryLayout.grid_step(k, n, 2, dir)
		"grid3":
			return func(k: float, n: float, dir: String) -> float: return StoryLayout.grid_step(k, n, 3, dir)
	return Callable()


static func _cursor_state(c: ButtonPicker.KeyCursor) -> Array:
	var cur: Array = []
	for n: int in range(-1, 7):
		cur.append(c.current(n))
	return [c.shown, c._index, cur]


func test_the_key_cursor_moves_as_the_ts() -> void:
	var runs: Array = Fixtures.load("minigame_ui/picker/cursor")
	var ops_done: int = 0
	for r: Dictionary in runs:
		var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
		var ops: Array = r["ops"]
		for k: int in ops.size():
			var op: Array = ops[k]
			match str(op[0]):
				"move":
					if op[3] == null:
						c.move(op[1], int(op[2]))
					else:
						c.move(op[1], int(op[2]), _step(op[3]))
				"select":
					c.select(int(op[1]))
				"clamp":
					c.clamp(int(op[1]))
				"show":
					c.show(int(op[1]))
			check_eq(_diff(_cursor_state(c), r["out"][k], "%s op %d %s" % [r["name"], k, str(op)]), "")
			ops_done += 1
	check_eq(ops_done, 186, "every op")


## tests/wordGames.test.ts, "the keyboard highlight of the word games" (the word games themselves come in phase 12).
func test_the_key_cursor_as_the_word_games_tests_say() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	check(not c.shown and c.current(4) == -1, "hidden at first")
	c.move("down", 4)
	check(c.shown and c.current(4) == 0, "the first key only shows it")
	c.move("down", 4)
	check_eq(c.current(4), 1)
	var w: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	w.move("up", 3)
	check_eq(w.current(3), 0)
	w.move("up", 3)
	check_eq(w.current(3), 2, "wraps up")
	w.move("down", 3)
	check_eq(w.current(3), 0, "wraps down")
	w.move("right", 3)
	w.move("left", 3)
	check_eq(w.current(3), 0, "left and right do not move a column")
	var g: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	var grid: Callable = _step("grid2")
	g.move("down", 5, grid)
	check_eq(g.current(5), 0)
	g.move("down", 5, grid)
	check_eq(g.current(5), 2)
	g.move("right", 5, grid)
	check_eq(g.current(5), 3)
	g.move("down", 5, grid)
	check_eq(g.current(5), 4)
	g.move("up", 5, grid)
	check_eq(g.current(5), 2)
	g.move("left", 5, grid)
	check_eq(g.current(5), 1)
	var s: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	s.move("down", 4)
	s.move("up", 4)
	check_eq(s.current(4), 3)
	check_eq(s.current(2), 1, "the list shrank")
	s.move("up", 2)
	check_eq(s.current(2), 0)
	check_eq(s.current(0), -1)
	s.move("down", 0)
	check_eq(s.current(1), 0)
	var k: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	k.move("down", 4)
	k.move("up", 4)
	check_eq(k.current(4), 3)
	k.clamp(2)
	check_eq(k.current(2), 1)
	check_eq(k.current(4), 1, "no jump when the list grows again")
	var sh: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	sh.select(2)
	sh.show(4)
	check_eq(sh.current(4), 2, "shown where it is")
	var empty: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	empty.show(0)
	check(not empty.shown, "nothing to show")
	var t: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	t.select(2)
	check_eq(t.current(4), -1, "a tap does not show it")
	t.move("down", 4)
	check_eq(t.current(4), 2, "the first key shows it on the tapped one")

# --- The picker -------------------------------------------------------------------------------------------------------

static func _buttons(spec: Array) -> Array[ButtonList.ListButton]:
	var out: Array[ButtonList.ListButton] = []
	for b: Array in spec:
		out.append(ButtonList.ListButton.new(b[1], b[2], b[3], b[4], null, b[0]))
	return out


## The dump's PickSpec as PickOptions.
static func _options(spec: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	if spec.has("first"):
		o["first"] = spec["first"]
	if spec.has("guard"):
		o["guard"] = spec["guard"]
	if spec.has("steps"):
		var ids: Array = spec["steps"]
		o["steps"] = func(id: String) -> bool: return ids.has(id)
	return o


func test_the_picker_runs_as_the_ts() -> void:
	var runs: Array = Fixtures.load("minigame_ui/picker/runs")
	var picks: int = 0
	var picked_ids: Dictionary = {}
	for r: Dictionary in runs:
		var picker: ButtonPicker = ButtonPicker.new()
		var input: SvInput = SvInput.new()
		var buttons: Array[ButtonList.ListButton] = []
		var ops: Array = r["ops"]
		for k: int in ops.size():
			var op: Array = ops[k]
			var got: Variant = null
			match str(op[0]):
				"buttons":
					buttons = _buttons(op[1])
				"arrows":
					var s: Callable = _step(op[1])
					picker.arrows = s if s.is_valid() else _step("column")
				"tap":
					input.push_tap(op[1], op[2])
				"press":
					input.push_press(op[1], op[2])
				"release":
					input.push_release(op[1], op[2])
				"key":
					input.trigger(op[1])
				"update":
					input.update(DT)
				"pick":
					var p: ButtonPicker.Picked = picker.pick(input, buttons, _options(op[1]))
					got = [null if p == null else [p.id, p.back], picker.cursor.shown, picker.cursor._index,
						input.peek_taps().size(), input.peek_presses().size(), input._pending.keys()]
					picks += 1
					if p != null:
						picked_ids["%s/%s" % [p.id, str(p.back)]] = true
			check_eq(_diff(got, r["out"][k], "%s op %d %s" % [r["name"], k, str(op)]), "")
	check_eq(picks, 94, "every pick")
	for id: String in ["slot0/false", "slot1/true", "slot1/false", "send/false", "retry/false", "on/false"]:
		check(picked_ids.has(id), "a pick of %s" % id)


func test_the_picker_taps_land_as_the_ts() -> void:
	var sets: Array = Fixtures.load("minigame_ui/picker/taps")
	var input: SvInput = SvInput.new()
	var points: int = 0
	var seen: Dictionary = {"miss": 0, "land": 0, "back": 0}
	for s: Dictionary in sets:
		var list: Array[ButtonList.ListButton] = _buttons(s["buttons"])
		var o: Dictionary = _options({"steps": s["steps"]})
		var xs: Array = s["xs"]
		var ys: Array = s["ys"]
		var bad: int = 0
		for iy: int in ys.size():
			var row: Array = s["hits"][iy]
			for ix: int in xs.size():
				input.push_tap(xs[ix], ys[iy])
				var p: ButtonPicker.Picked = ButtonPicker.new().pick(input, list, o)
				var got: int = -1
				if p != null:
					for k: int in list.size():
						if list[k].id == p.id:
							got = k + (100 if p.back else 0)
							break
				if got != int(row[ix]):
					check(false, "%s: a tap at %s, %s picks %d, want %d" % [s["name"], str(xs[ix]), str(ys[iy]), got,
						int(row[ix])])
					bad += 1
				var kind: String = "miss" if int(row[ix]) < 0 else ("back" if int(row[ix]) >= 100 else "land")
				seen[kind] = int(seen[kind]) + 1
				points += 1
			if bad > 3:
				break
	check(points >= 20000, "only %d taps" % points)
	check(int(seen["miss"]) > 1000 and int(seen["land"]) > 1000 and int(seen["back"]) > 100, "taps that miss, land and step back: %s" % str(seen))

# --- TRY AGAIN / GO ON ------------------------------------------------------------------------------------------------

static func _lay(c: RetryChoice, w: float, h: float, text_h: float) -> void:
	var old: Array = _labels(c.buttons)
	c.layout(w, h, ResultBanner.banner_rect(w, h, JsMath.min(232, ResultBanner.banner_text_width(w)), text_h))
	_free_queued(old)


func test_the_retry_choice_runs_as_the_ts() -> void:
	var results: Dictionary = {}
	var steps: int = 0
	var pilot_taps: int = 0
	for run_name: String in ["wait-then-retry-keys", "on-keys", "on-tap", "retry-tap", "between-taps", "between-taps-2",
			"armed", "armed-edge", "armed-elsewhere", "pilot-retry", "pilot-on", "pilot-unknown", "relayout"]:
		var f: Dictionary = Fixtures.load("minigame_ui/retry/" + run_name)
		var input: SvInput = SvInput.new()
		var c: RetryChoice = RetryChoice.new()
		var taps_log: Array = []
		var fake: FakePilot = FakePilot.new(input, taps_log)
		var v: Array = f["view"]
		_lay(c, v[0], v[1], v[2])
		var want: Array = f["start"].duplicate()
		check_eq(_tree_diff(_flat(c.view, []), want, run_name + ": laid out"), "")
		# The updates up to the one that shows the buttons.
		var t: float = 0.0
		var wait: int = 0
		while true:
			t += DT
			wait += 1
			if t >= Config.STORY.MINI.RETRY_DELAY - 1e-9:
				break
		check_eq(wait, int(f["wait"]), "the wait")
		var ops: Array = f["ops"]
		var bad: int = 0
		for k: int in ops.size():
			var op: Array = ops[k]
			taps_log.clear()
			var result: Variant = null
			match str(op[0]):
				"layout":
					_lay(c, op[1], op[2], op[3])
				"update":
					input.update(DT)
					result = c.update(DT, input)
				"tap":
					input.push_tap(op[1], op[2])
				"press":
					input.push_press(op[1], op[2])
				"release":
					input.push_release(op[1], op[2])
				"key":
					input.trigger(op[1])
				"pilot":
					c.pilot(null, fake, op[1])
			var o: Array = f["out"][k]
			var cur: ButtonPicker.KeyCursor = c.picker.cursor
			var got: Array = [result, c.t, c.live, c.view.visible, c._armed, c._tapped, cur.shown, cur._index, cur.current(2),
				input.peek_taps().size(), input.peek_presses().size(), input._pending.keys(), taps_log.duplicate()]
			var at: String = "%s op %d %s" % [run_name, k, str(op)]
			var d: String = _diff(got, o.slice(0, 13), at)
			if d == "":
				_patch(want, o[13])
				d = _tree_diff(_flat(c.view, []), want, at)
			check_eq(d, "")
			if d != "":
				bad += 1
				if bad > 3:
					break
			if result != null:
				results["%s/%s" % [run_name, str(result)]] = true
			pilot_taps += taps_log.size()
			steps += 1
		var view: RetryView = c.view
		var labels: Array = _labels(c.buttons)
		var holder: Node2D = Node2D.new()
		holder.add_child(view)
		c.destroy()
		check(view.get_parent() == null and view.is_queued_for_deletion(), run_name + ": destroy() takes the view out")
		_free_queued([view])
		check(not is_instance_valid(view), "the view freed")
		for t2: Variant in labels:
			check(not is_instance_valid(t2), "its labels with it")
		holder.free()
	check(steps >= 1000, "only %d steps" % steps)
	check_eq(pilot_taps, 3, "the autopilot tapped once in each of its three runs that find their button")
	for r: String in ["wait-then-retry-keys/retry", "on-keys/on", "on-tap/on", "retry-tap/retry", "between-taps/retry",
			"between-taps-2/on", "armed/on", "armed-edge/retry", "armed-elsewhere/retry", "pilot-retry/retry",
			"pilot-on/on", "pilot-unknown/retry", "relayout/on"]:
		check(results.has(r), "a pick in " + r)


func test_the_retry_choice_reads_as_the_ts_says() -> void:
	check_eq(RetryChoice.RETRY_LABELS, {"retry": "TRY AGAIN", "on": "GO ON"})
	var c: RetryChoice = RetryChoice.new()
	check(not c.view.visible and not c.live, "hidden at first")
	c.layout(216, 400, ResultBanner.banner_rect(216, 400, 180, 8))
	var ids: Array = []
	var texts: Array = []
	for b: ButtonList.ListButton in c.buttons:
		ids.append(b.id)
		texts.append(_label(b.t))
	check_eq(ids, ["retry", "on"])
	check_eq(texts, ["TRY AGAIN", "GO ON"])
	# The toggle: any arrow moves to the other of two.
	for dir: String in ["up", "down", "left", "right"]:
		check_bits(RetryChoice._TOGGLE.call(0.0, 2.0, dir), 1)
		check_bits(RetryChoice._TOGGLE.call(1.0, 2.0, dir), 0)
	check_bits(RetryChoice._TOGGLE.call(0.0, 3.0, "up"), 2)
	check_bits(RetryChoice._TOGGLE.call(2.0, 3.0, "down"), 0)
	# Dropped without destroy(): its view (never parented) goes with it.
	var view: RetryView = c.view
	c = null
	check(not is_instance_valid(view), "a dropped choice frees its view")

## `live` and the autopilot's tap at their thresholds exactly and an ulp either side (the steps' sums of the runs never
## land on them).
func test_the_retry_choice_thresholds_as_the_ts() -> void:
	var f: Dictionary = Fixtures.load("minigame_ui/retry/thresholds")
	var n: int = 0
	for row: Array in f["live"]:
		var c: RetryChoice = RetryChoice.new()
		c.t = row[0]
		check_eq(c.live, row[1], "live at t = %s" % JsNumber.to_str(c.t))
		n += 1
	var input: SvInput = SvInput.new()
	for row: Array in f["pilot"]:
		var c: RetryChoice = RetryChoice.new()
		c.layout(216, 400, ResultBanner.banner_rect(216, 400, JsMath.min(232, ResultBanner.banner_text_width(216)), 8))
		c.t = row[0]
		var taps_log: Array = []
		c.pilot(null, FakePilot.new(input, taps_log), "on")
		check_eq(_diff(taps_log, row[1], "the pilot at t = %s" % JsNumber.to_str(c.t)), "")
		n += 1
	check_eq(n, 11, "every row")
	check((f["pilot"][0][1] as Array).is_empty() and (f["pilot"][1][1] as Array).size() == 1, "the pilot's threshold is exact")
	check(not f["live"][0][1] and f["live"][1][1], "live's threshold is exact")

# --- The action boards' words -----------------------------------------------------------------------------------------

func test_the_action_hints_are_the_ts_texts() -> void:
	var f: Dictionary = Fixtures.load("minigame_ui/hints")
	var n: int = 0
	for row: Array in f["info"]:
		check_eq(ActionHints.ladders_info(row[0], row[1], row[2], row[3]), row[4], "ladders_info%s" % str(row.slice(0, 4)))
		n += 1
	for row: Array in f["zone"]:
		check_eq(ActionHints.ladders_climb_zone(row[0], row[1], row[2]), row[3], "ladders_climb_zone%s" % str(row.slice(0, 3)))
		n += 1
	for row: Array in f["boat"]:
		check_eq(ActionHints.boat_caption(row[0], row[1], row[2], row[3]), row[4], "boat_caption%s" % str(row.slice(0, 4)))
		n += 1
	check(n >= 2400, "only %d texts" % n)
	check_eq(_diff(ActionHints.LADDER_ZONE_NAMES, f["ladderNames"], "the ladder's zones"), "")
	check_eq(_diff(ActionHints.BOAT_BAR_NAMES, f["boatNames"], "the boat's bars"), "")
	# tests/actionGames.test.ts's pure cases (the boards' fits are test_action_games.gd's).
	check_eq(ActionHints.ladders_info(true, 3, 16, floorf((216.0 - 16.0) / 8.0)), "3/16 TAP MIDDLE: CLIMB\nSIDES: LADDER")
	check(ActionHints.ladders_info(true, 3, 16, 25).contains("TAP"), "touch: TAP")
	check(ActionHints.ladders_info(false, 3, 16, 25).contains("SPACE"), "keys: SPACE")
	check(not ActionHints.ladders_info(false, 3, 16, 25).contains("TAP"), "keys: no TAP")
	check(ActionHints.boat_caption(true, false, false, 0).contains("TAP"), "the boat by touch")
	check(ActionHints.boat_caption(false, false, false, 0).contains("SPACE"), "the boat by keys")
	check(ActionHints.boat_caption(false, true, false, 0).contains("SPACE"), "the boat by keys, sideways")
