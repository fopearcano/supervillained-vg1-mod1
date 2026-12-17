extends TestCase
## Godot-only (no TS test covers the boards alone: tests/wordGames.test.ts and minigamesSideways.test.ts play them through
## the games, test_word_games.gd and test_minigames_sideways.gd): the word games' layouts and boards
## (godot/src/ui/minigames/words_layout.gd, words_view.gd) against the TS from the fixtures word_view/*
## (scripts/godot/dump/word_view.dump.ts, made in the harness's Chromium on the booted game: its pixel font):
## - `word_view/layout/letter`, `layout/rumour`: letter_upright and rumour_upright over a sweep of heights (every
##   whole h from 170 to 460, negative, zero, halves, NaN, the infinities) for made-up texts and columns on upright, odd,
##   negative and NaN widths, every field by its bits;
## - `word_view/views/*`: a LetterView and a RumourView made, laid out, built and painted through scripted ops at every
##   view (upright, sideways, odd, negative), before any layout, and at the edges of the sideways fallbacks (the answer
##   in the column or across the table; a lone last piece in its column or across the width), painted before anything,
##   with columns of none, one and two rows (`letter_rows`: a lone row is also the last), and the slip blinking at the
##   times around its edges (`rumour_blink`: past half a sixth, negative times, -0, NaN, Infinity): after each op the
##   buttons' ids and rects and the papers (the letter's papers; the rumour's paper and notes_top) by their bits, and
##   the whole drawing node by node (every PixelText's content, colour, scale, wrap width, line gap, align, shadow, place,
##   pivot, size, alpha and visibility; every Graphics' fills, rect by rect; every container's place, scale, rotation,
##   alpha, visibility and children). A node's position and alpha are float32 in Godot: compared with the TS double
##   rounded to float32, by value; every other number by its bits.
## Then the views' own rules as the TS comments state them: the letter's paper 116 px and its buttons at y 200 on a tall
## screen (the pixel lock story-5.4), the answer in the letter's place upright, the right-hand column sideways and the
## short screen's fallback across the table, the rumour's heading just above its paper, a lone last piece across the
## width, the slip blinking and the heading's place, and the base WordView both views are.

const C := Config.C

# --- The drawing, as the dump writes it (test_action_views.gd's records: containers, Graphics, PixelTexts) -------------

static func _label(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


## A Graphics' instructions as the dump writes them: a fill of one rect at alpha 1 as [color, x, y, w, h], else
## [action, color, alpha, width or null, shapes].
static func _instrs(g: SvGraphics) -> Array:
	var out: Array = []
	for ins: SvGraphics.Instruction in g.instructions:
		var shapes: Array = []
		for s: SvGraphics.Shape in ins.shapes:
			if s is SvGraphics.RectShape:
				var r: SvGraphics.RectShape = s
				shapes.append(["rect", r.x, r.y, r.w, r.h])
			else:
				shapes.append(["?"])
		if shapes.is_empty():
			continue
		var stroke: bool = ins is SvGraphics.Stroke
		if not stroke and shapes.size() == 1 and ins.alpha == 1.0:
			out.append([ins.color, shapes[0][1], shapes[0][2], shapes[0][3], shapes[0][4]])
		else:
			out.append(["stroke" if stroke else "fill", ins.color, ins.alpha, (ins as SvGraphics.Stroke).width if stroke else null,
				shapes])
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
		out.append(["g", g.position.x, g.position.y, g.modulate.a, g.visible, _instrs(g)])
		return out
	var c: Node2D = n
	out.append(["c", c.position.x, c.position.y, c.scale.x, c.scale.y, c.rotation, c.modulate.a, c.visible,
		c.get_child_count()])
	for k: Node in c.get_children():
		_flat(k, out)
	return out


## What each field of a record is: "n" a node's float32 value (against the TS double rounded to float32, by value), "e"
## exact (numbers by their bits, any NaN for any NaN; instructions, texts, flags).
const KINDS: Dictionary = {
	"t": ["e", "e", "e", "e", "e", "e", "e", "e", "n", "n", "e", "e", "e", "e", "n", "e"],
	"g": ["e", "n", "n", "n", "e", "e"],
	"c": ["e", "n", "n", "n", "n", "n", "n", "e", "e"],
}


## Where a record differs from the TS's ("" when it agrees).
static func _record_diff(got: Array, want: Variant, path: String) -> String:
	if not want is Array or got.is_empty() or (want as Array).is_empty() or got[0] != want[0] \
			or got.size() != (want as Array).size():
		return "%s: %s, want %s" % [path, str(got).left(300), str(want).left(300)]
	var kinds: Array = KINDS[got[0]]
	for k: int in got.size():
		if kinds[k] == "n":
			var a: float = float(got[k])
			var b: float = JsMath.fround(float(want[k]))
			if not ((is_nan(a) and is_nan(b)) or a == b):
				return "%s[%d]: %s, want %s (%s)" % [path, k, JsNumber.to_str(a), JsNumber.to_str(b), str(want).left(300)]
		else:
			var d: String = _diff(got[k], want[k], "%s[%d]" % [path, k])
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
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga).left(300), str(wa).left(300)]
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
		return "%s: %d nodes, want %d" % [path, got.size(), want.size()]
	for k: int in got.size():
		var d: String = _record_diff(got[k], want[k], "%s, node %d" % [path, k])
		if d != "":
			return d
	return ""


## A tree's changes applied to the TS's tree as it stood: [length, [[index, record]]], a Graphics' ["G", x, y, alpha,
## visible, count, [[i, instruction]]] patching the instructions it had.
static func _apply(want: Array, change: Array) -> void:
	want.resize(int(change[0]))
	for e: Array in change[1]:
		var i: int = int(e[0])
		var rec: Array = e[1]
		if rec[0] == "G":
			var ins: Array = ((want[i] as Array)[5] as Array).duplicate()
			ins.resize(int(rec[5]))
			for p: Array in rec[6]:
				ins[int(p[0])] = p[1]
			want[i] = ["g", rec[1], rec[2], rec[3], rec[4], ins]
		else:
			want[i] = rec

# --- The views' runs -------------------------------------------------------------------------------------------------------

## A KeyCursor shown on `k`, or hidden (k < 0).
static func _cursor(k: float) -> ButtonPicker.KeyCursor:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	if k >= 0.0:
		c.shown = true
		c.select(int(k))
	return c


static func _buttons_of(view: WordsView.WordView) -> Array:
	var out: Array = []
	for b: ButtonList.ListButton in view.buttons:
		out.append([b.id, b.x, b.y, b.w, b.h])
	return out


static func _rect(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]


## The letter's papers, or the rumour's paper and notes_top (the dump's `papersOf`).
static func _papers_of(view: WordsView.WordView) -> Array:
	if view is WordsView.LetterView:
		var out: Array = []
		for p: Depth.Rect in (view as WordsView.LetterView)._papers:
			out.append(_rect(p))
		return out
	var r: WordsView.RumourView = view
	return [_rect(r.paper), r.notes_top]


static func _list_of(view: WordsView.WordView) -> ButtonList:
	return view.get("list")


## The labels a build dropped (queued, the TS's destroy()): freed here, the runner never flushes the queue.
static func _free_queued(nodes: Array[Node]) -> void:
	for n: Node in nodes:
		if is_instance_valid(n) and n.is_queued_for_deletion() and n.get_parent() == null:
			n.free()


static func _letter_rows(rows: Array) -> Array:
	var out: Array = []
	for r: Array in rows:
		out.append({"id": r[0], "label": r[1], "color": r[2]})
	return out


static func _pieces(pieces: Array) -> Array:
	var out: Array = []
	for p: Array in pieces:
		out.append({"id": p[0], "label": p[1]})
	return out


static func _op(view: WordsView.WordView, op: Array) -> void:
	var letter: bool = view is WordsView.LetterView
	match str(op[0]):
		"layout":
			view.layout(float(op[1]), float(op[2]))
		"build":
			if letter:
				(view as WordsView.LetterView).build(_letter_rows(op[1]), str(op[2]), op[3])
			else:
				(view as WordsView.RumourView).build(str(op[1]), str(op[2]), str(op[3]), _pieces(op[4]))
		"paint":
			if letter:
				(view as WordsView.LetterView).paint(_cursor(float(op[1])), float(op[2]))
			else:
				(view as WordsView.RumourView).paint(_cursor(float(op[1])), float(op[2]), op[3], bool(op[4]))


## One fixture's run: the view made, its tree, buttons and papers, then each op and what it left, against the TS's.
## Returns the number of ops compared.
func _run(fixture: String) -> int:
	var f: Dictionary = Fixtures.load("word_view/views/" + fixture)
	var view: WordsView.WordView = WordsView.LetterView.new() if f["board"] == "letter" else WordsView.RumourView.new()
	var want: Array = (f["start"] as Array).duplicate(true)
	check_eq(_tree_diff(_flat(view, []), want, fixture + ": made"), "")
	var want_buttons: Array = f["startButtons"]
	var want_papers: Array = f["startPapers"]
	check_eq(_diff(_buttons_of(view), want_buttons, fixture + ": made, buttons"), "")
	check_eq(_diff(_papers_of(view), want_papers, fixture + ": made, papers"), "")
	var ops: Array = f["ops"]
	var outs: Array = f["out"]
	var bad: int = 0
	for k: int in ops.size():
		var op: Array = ops[k]
		var old: Array[Node] = _list_of(view).get_children()
		_op(view, op)
		_free_queued(old)
		var o: Array = outs[k]
		if o[0] != null:
			want_buttons = o[0]
		if o[1] != null:
			want_papers = o[1]
		_apply(want, o[2])
		var at: String = "%s: op %d %s" % [fixture, k, str(op).left(120)]
		var d: String = _diff(_buttons_of(view), want_buttons, at + ", buttons")
		if d == "":
			d = _diff(_papers_of(view), want_papers, at + ", papers")
		if d == "":
			d = _tree_diff(_flat(view, []), want, at)
		if d != "":
			check(false, d)
			bad += 1
			if bad > 3:
				break
	view.free()
	return ops.size()


func test_the_letter_drawn_as_the_ts_draws_it() -> void:
	var ops: int = 0
	for name: String in ["letter_views", "letter_unlaid", "letter_edge", "letter_rows"]:
		ops += _run(name)
	check(ops >= 300, "only %d ops" % ops)


func test_the_rumour_drawn_as_the_ts_draws_it() -> void:
	var ops: int = 0
	for name: String in ["rumour_views", "rumour_unlaid", "rumour_edge", "rumour_blink"]:
		ops += _run(name)
	check(ops >= 300, "only %d ops" % ops)

# --- The layouts ----------------------------------------------------------------------------------------------------------

static func _floats(a: Array) -> Array[float]:
	var out: Array[float] = []
	for v: Variant in a:
		out.append(float(v))
	return out


func test_letter_upright_as_the_ts_lays_it_out() -> void:
	var cases: Array = Fixtures.load("word_view/layout/letter")
	var rows: int = 0
	var bad: int = 0
	for c: Dictionary in cases:
		var w: float = c["w"]
		var text_h: float = c["textH"]
		var heights: Array[float] = _floats(c["heights"])
		var lead: bool = c["lead"]
		for row: Array in c["rows"]:
			rows += 1
			var h: float = row[0]
			var L: WordsLayout.LetterUpright = WordsLayout.letter_upright(w, h, text_h, heights, lead)
			var got: Array = [L.paper.x, L.paper.y, L.paper.w, L.text_x, L.text_y, L.paper.h]
			got.append_array(L.rows)
			var want: Array = (c["paper"] as Array) + [c["textX"], c["textY"], row[1]] + row.slice(2)
			var d: String = _diff(got, want, "letter_upright(%s, %s, %s, %s, %s)" % [JsNumber.to_str(w), JsNumber.to_str(h),
				JsNumber.to_str(text_h), str(heights), str(lead)])
			if d != "":
				check(false, d)
				bad += 1
				if bad > 5:
					return
	check(rows >= 3000, "only %d rows" % rows)


func test_rumour_upright_as_the_ts_lays_it_out() -> void:
	var cases: Array = Fixtures.load("word_view/layout/rumour")
	var rows: int = 0
	var bad: int = 0
	for c: Dictionary in cases:
		var w: float = c["w"]
		var body_h: float = c["bodyH"]
		var heights: Array[float] = _floats(c["heights"])
		for row: Array in c["rows"]:
			rows += 1
			var h: float = row[0]
			var L: WordsLayout.RumourUpright = WordsLayout.rumour_upright(w, h, body_h, heights)
			var got: Array = [_rect(L.paper), L.body_x, L.body_y]
			got.append_array(L.pieces)
			var want: Array = [c["paper"], c["bodyX"], c["bodyY"]] + row.slice(1)
			var d: String = _diff(got, want, "rumour_upright(%s, %s, %s, %s)" % [JsNumber.to_str(w), JsNumber.to_str(h),
				JsNumber.to_str(body_h), str(heights)])
			if d != "":
				check(false, d)
				bad += 1
				if bad > 5:
					return
	check(rows >= 3000, "only %d rows" % rows)


func test_the_layouts_constants() -> void:
	check_bits(WordsLayout.WORDS_PAPER_TOP, 76.0, "the paper under the HUD")
	check_bits(WordsLayout._PAD, 8.0)
	check_bits(WordsLayout._EDGE, 4.0)
	check_bits(WordsLayout._LETTER_PAPER_H, 116.0)
	check_eq(WordsLayout._GAPS.size(), 2)
	check_eq([WordsLayout._GAPS[0].below, WordsLayout._GAPS[0].between, WordsLayout._GAPS[0].lead], [8.0, 4.0, 6.0])
	check_eq([WordsLayout._GAPS[1].below, WordsLayout._GAPS[1].between, WordsLayout._GAPS[1].lead], [4.0, 2.0, 0.0])

# --- The views' own rules -------------------------------------------------------------------------------------------------

## The letter's rows while writing (words.gd LetterGame.rebuild), for picks [0, 0, 0]; or the answer's two.
static func _rows(answered: bool) -> Array:
	if answered:
		return [{"id": "again", "label": "WRITE IT AGAIN", "color": C.cyan},
			{"id": "accept", "label": "HEAR THE ANSWER OUT", "color": C.green}]
	return [{"id": "slot0", "label": "< WERE COMPELLED >", "color": C.cyan},
		{"id": "slot1", "label": "< NECESSITY >", "color": C.cyan},
		{"id": "slot2", "label": "< PENITENT >", "color": C.cyan},
		{"id": "send", "label": "READ IT ALOUD AND SEND IT", "color": C.yellow}]


const LETTER: String = "HOLY FATHER, AT ZARA WE WERE COMPELLED, BY NECESSITY. WE ARE PENITENT."
const ANSWER: String = "LETTER 1. THE ENVOYS COME BACK FROM ROME. THE MARSHAL SAYS THE POPE HAS ABSOLVED THE PILGRIMS. THE CAMP SAYS THE LETTERS ABSOLVE EVERYONE, THE VENETIANS TOO. ZAMPANO HEARS BOTH ON THE SAME DAY."


func _letter(w: float, h: float, answered: bool) -> WordsView.LetterView:
	var v: WordsView.LetterView = WordsView.LetterView.new()
	v.layout(w, h)
	v.build(_rows(false), LETTER, null)
	if answered:
		var old: Array[Node] = v.list.get_children()
		v.build(_rows(true), LETTER, ANSWER)
		_free_queued(old)
	return v


func test_the_letter_keeps_its_116_px_paper_and_its_buttons_at_y_200_on_a_tall_screen() -> void:
	# The pixel lock story-5.4 (the harness's 200 x 430): as tests/minigamesSideways.test.ts states it.
	var v: WordsView.LetterView = _letter(200, 430, false)
	check_eq(_papers_of(v), [[8.0, 76.0, 184.0, 116.0]], "the paper")
	check_eq(_buttons_of(v), [["slot0", 16.0, 200.0, 168.0, 16.0], ["slot1", 16.0, 220.0, 168.0, 16.0],
		["slot2", 16.0, 240.0, 168.0, 16.0], ["send", 16.0, 266.0, 168.0, 26.0]], "the buttons")
	check_eq([v.text.position.x, v.text.position.y], [16.0, 84.0], "the letter 8 px inside its paper")
	check(v.text.visible and not v.answer.visible, "the letter shows, not the answer")
	v.free()
	# On any screen with room for them: the same paper and the same y.
	for wh: Array in [[216.0, 400.0], [270.0, 480.0], [192.0, 420.0]]:
		var t: WordsView.LetterView = _letter(wh[0], wh[1], false)
		check_bits(t._papers[0].h, 116.0, "%s: the paper" % str(wh))
		check_bits(t.buttons[0].y, 200.0, "%s: the first button" % str(wh))
		t.free()


func test_upright_the_answer_takes_the_letters_place() -> void:
	for wh: Array in [[200.0, 430.0], [216.0, 400.0], [183.0, 300.0], [192.0, 310.0]]:
		var v: WordsView.LetterView = _letter(wh[0], wh[1], true)
		var at: String = str(wh)
		check(v.answer.visible and not v.text.visible, at + ": the answer in the letter's place")
		check_eq(v._papers.size(), 1, at + ": one paper")
		var p: Depth.Rect = v._papers[0]
		check_eq([p.x, p.y, p.w], [8.0, 76.0, float(wh[0]) - 16.0], at + ": across the screen under the HUD")
		check(p.h >= v.answer.text_height + 16.0, at + ": the answer on its paper")
		check_eq([v.answer.position.x, v.answer.position.y], [v.text.position.x, v.text.position.y], at + ": at the letter's place")
		check_eq(_buttons_of(v).map(func(b: Array) -> String: return b[0]), ["again", "accept"], at)
		check_bits(v.buttons[0].y, p.y + p.h + 8.0, at + ": the buttons 8 px under it")
		check(v.buttons[1].y + v.buttons[1].h <= float(wh[1]) - 4.0, at + ": the last 4 px above the bottom or higher")
		# Written again: the letter back.
		var old: Array[Node] = v.list.get_children()
		v.build(_rows(false), LETTER, null)
		_free_queued(old)
		check(v.text.visible and not v.answer.visible, at + ": the letter back")
		v.free()


func test_sideways_the_buttons_and_the_answer_go_in_the_right_hand_column() -> void:
	for wh: Array in [[430.0, 200.0], [523.0, 235.0], [341.0, 211.0]]:
		var w: float = wh[0]
		var h: float = wh[1]
		var at: String = str(wh)
		var s: Sideways.LetterSideways = Sideways.letter_sideways(w, h)
		var col: Depth.Rect = s.col
		var v: WordsView.LetterView = _letter(w, h, false)
		check_eq(_papers_of(v), [_rect(s.paper)], at + ": the letter on its paper on the left")
		check_eq([v.text.position.x, v.text.position.y], [s.text_x, s.text_y], at + ": its text")
		check_bits(float(v.text.style["max_width"]), s.text_w, at + ": its width")
		var y: float = col.y
		for k: int in v.buttons.size():
			var b: ButtonList.ListButton = v.buttons[k]
			if k == v.buttons.size() - 1:
				y += 6.0
			check_eq([b.x, b.y, b.w], [col.x, y, col.w], "%s: button %d down the column" % [at, k])
			y += b.h + 4.0
		v.free()
		# The answer on a paper of its own in the column, over its two buttons (8 px under it), the letter staying.
		var a: WordsView.LetterView = _letter(w, h, true)
		check_eq(a._papers.size(), 2, at + ": the answer's own paper")
		check_eq(_rect(a._papers[0]), _rect(s.paper), at + ": the letter's paper stays")
		var p: Depth.Rect = a._papers[1]
		check_eq([p.x, p.y, p.w, p.h], [col.x, col.y, col.w, a.answer.text_height + 8.0], at + ": the answer's paper")
		check_eq([a.answer.position.x, a.answer.position.y], [col.x + 4.0, col.y + 4.0], at + ": the answer 4 px in")
		check_bits(float(a.answer.style["max_width"]), col.w - 8.0, at + ": the answer's width")
		check_bits(float(a.answer.style["line_gap"]), 2.0, at + ": closer lines")
		check(a.text.visible and a.answer.visible, at + ": both show")
		check_bits(a.buttons[0].y, p.y + p.h + 8.0, at + ": its buttons 8 px under it")
		check_bits(a.buttons[1].y, a.buttons[0].y + a.buttons[0].h + 4.0, at + ": 4 px apart")
		check(a.buttons[1].y + a.buttons[1].h <= h - 4.0, at + ": on the screen")
		a.free()


func test_sideways_a_short_screen_puts_the_answer_across_the_table() -> void:
	# A 16:10 tablet (320 x 198): the answer and its buttons would run off the screen in the column.
	var v: WordsView.LetterView = _letter(320, 198, true)
	check_eq(v._papers.size(), 1, "the letter's paper gone")
	var p: Depth.Rect = v._papers[0]
	check_eq([p.x, p.y, p.w, p.h], [8.0, Sideways.SIDEWAYS_TOP, 304.0, v.answer.text_height + 8.0], "across the table")
	check(not v.text.visible and v.answer.visible, "the answer in the letter's place")
	check_bits(float(v.answer.style["max_width"]), 304.0 - 8.0, "the answer's width")
	for b: ButtonList.ListButton in v.buttons:
		check_eq([b.x, b.w], [8.0, 304.0], b.id + ": across the width")
		check(b.y > p.y + p.h, b.id + ": under the answer")
	check(v.buttons[1].y + v.buttons[1].h <= 198.0 - 4.0, "on the screen")
	# WRITE IT AGAIN: the letter back on its paper, the buttons in the column.
	var old: Array[Node] = v.list.get_children()
	v.build(_rows(false), LETTER, null)
	_free_queued(old)
	check_eq(_papers_of(v), [_rect(Sideways.letter_sideways(320, 198).paper)], "the letter back")
	check(v.text.visible and not v.answer.visible, "its text back")
	for b: ButtonList.ListButton in v.buttons:
		check_bits(b.x, Sideways.letter_sideways(320, 198).col.x, b.id + ": in the column")
	v.free()


func test_sideways_the_answer_stays_in_the_column_while_it_ends_4_px_above_the_bottom() -> void:
	for w: float in [430.0, 523.0, 642.0]:
		# Where its last button ends in the column (the column's top and widths do not depend on the height).
		var probe: WordsView.LetterView = _letter(w, w - 1.0, true)
		check_eq(probe._papers.size(), 2, "%s: in the column" % w)
		var last: ButtonList.ListButton = probe.buttons[probe.buttons.size() - 1]
		var edge: float = last.y + last.h + 4.0
		probe.free()
		var at: WordsView.LetterView = _letter(w, edge, true)
		check_eq(at._papers.size(), 2, "%s x %s: ending exactly 4 px above the bottom, in the column" % [w, edge])
		at.free()
		var under: WordsView.LetterView = _letter(w, edge - 1.0, true)
		check_eq(under._papers.size(), 1, "%s x %s: a pixel short, across the table" % [w, edge - 1.0])
		under.free()


func test_the_letters_board_paints_its_papers_and_its_buttons() -> void:
	var v: WordsView.LetterView = _letter(216, 400, false)
	v.paint(_cursor(-1), 0.1)
	var ins: Array = _instrs(v.g)
	check_eq(ins[0], [float(0x1a0e06), 0.0, 0.0, 216.0, 400.0], "the table")
	check_eq(ins[1], [float(WordsView._PAPER), 8.0, 76.0, 200.0, 116.0], "the paper")
	# Each button: its box (0.65 black) and a red frame of four rects; no highlight while the cursor hides.
	check_eq(ins.size(), 2 + 4 * 5, "the boxes and frames, no highlight")
	check_eq(ins[2], ["fill", 0.0, 0.65, null, [["rect", 16.0, 200.0, 184.0, 16.0]]], "a box")
	v.paint(_cursor(1), 0.1)
	check_eq(_instrs(v.g).size(), 2 + 4 * 5 + 1 + 8, "the highlight on a button")
	v.free()


func test_the_rumours_heading_stands_just_above_its_paper() -> void:
	var v: WordsView.RumourView = WordsView.RumourView.new()
	v.layout(216, 400)
	v.build("ALEXIOS'S PROMISE, AS IT REACHED HIM", "GARBLED: THAT CAME LATER", "TAP THE PIECES IN THE ORDER THEY HAPPENED...",
		[{"id": "3", "label": "...TWO HUNDRED... THOUSAND?"}, {"id": "0", "label": "ALEXIOS... ISAAC... DEPOSED?"}])
	check_eq([v.head.position.x, v.head.position.y], [108.0, 76.0 - 2.0 - v.head.text_height], "the heading")
	check_eq([v.wrong_line.position.x, v.wrong_line.position.y], [108.0, 76.0 - 2.0 - v.wrong_line.text_height],
		"the red line in its place")
	check_eq(_rect(v.paper), [8.0, 76.0, 200.0, v.body.text_height + 16.0], "the paper as tall as its notes")
	check_bits(v.notes_top, 84.0, "the notes 8 px in")
	check_eq([v.body.position.x, v.body.position.y], [16.0, 84.0], "the notes")
	check_eq(_buttons_of(v).map(func(b: Array) -> Array: return [b[0], b[1], b[3]]), [["3", 10.0, 196.0], ["0", 10.0, 196.0]],
		"the pieces in the order they arrived, 10 px in")
	check_bits(v.buttons[0].y, v.paper.y + v.paper.h + 4.0, "right under the paper")
	check_bits(v.buttons[1].y, v.buttons[0].y + v.buttons[0].h + 4.0, "4 px apart")
	# A slip: the red line in the heading's place, the piece blinking; the offer done: both gone.
	v.paint(_cursor(-1), 0.0, null)
	check(v.head.visible and not v.wrong_line.visible, "the heading")
	var b0: ButtonList.ListButton = v.buttons[0]
	var b1: ButtonList.ListButton = v.buttons[1]
	var red: float = float(ColorUtil.hex(C.red))
	var yellow: float = float(ColorUtil.hex(C.yellow))
	check_eq(_instrs(v.g)[2], ["fill", 0.0, 0.6, null, [["rect", b0.x, b0.y, b0.w, b0.h]]], "a piece's box")
	check_eq(_instrs(v.g)[7], ["fill", yellow, 0.9, null, [["rect", b0.x + 1.0, b0.y + 1.0, b0.w - 1.0, 1.0]]],
		"its inner frame yellow")
	v.paint(_cursor(-1), 0.0, "0")
	check(not v.head.visible and v.wrong_line.visible, "the red line while it blinks")
	var lit: Array = _instrs(v.g)
	check_eq(lit[2], ["fill", 0.0, 0.6, null, [["rect", b0.x, b0.y, b0.w, b0.h]]], "the other piece as it was")
	check_eq(lit[11], ["fill", red, 0.6, null, [["rect", b1.x, b1.y, b1.w, b1.h]]], "the slip lit red")
	check_eq(lit[16], ["fill", red, 0.9, null, [["rect", b1.x + 1.0, b1.y + 1.0, b1.w - 1.0, 1.0]]], "its inner frame red")
	v.paint(_cursor(-1), 1.0 / 6.0 + 0.01, "0")
	var dim: Array = _instrs(v.g)
	check_eq(dim[11], ["fill", red, 0.35, null, [["rect", b1.x, b1.y, b1.w, b1.h]]], "blinking dim")
	check_eq(dim[16], ["fill", yellow, 0.9, null, [["rect", b1.x + 1.0, b1.y + 1.0, b1.w - 1.0, 1.0]]], "its frame yellow")
	v.paint(_cursor(-1), 2.0 / 6.0 + 0.01, "0")
	check_eq(_instrs(v.g)[11], ["fill", red, 0.6, null, [["rect", b1.x, b1.y, b1.w, b1.h]]], "lit again (6 times a second)")
	# Lit while the sixths are even, counted down (Math.floor, never rounded): 0.1 (0.6 of a sixth: 0) and -0.25 (-1.5:
	# -2, whose remainder is -0) lit, 0.25 (1.5: 1) dim.
	for tw: Array in [[0.1, 0.6], [-0.25, 0.6], [0.25, 0.35]]:
		v.paint(_cursor(-1), tw[0], "0")
		check_eq(_instrs(v.g)[11], ["fill", red, tw[1], null, [["rect", b1.x, b1.y, b1.w, b1.h]]], "at %s" % tw[0])
	v.paint(_cursor(-1), 0.0, null, true)
	check(not v.head.visible and not v.wrong_line.visible, "the offer whole: the end's banner in their place")
	v.paint(_cursor(-1), 0.0, "3", true)
	check(not v.head.visible and not v.wrong_line.visible, "done, even with a slip blinking")
	v.free()


func _rumour(w: float, h: float, placed: int, waiting: Array) -> WordsView.RumourView:
	var rumour: Array[String] = ['YOUNG ALEXIOS, SON OF THE DEPOSED EMPEROR ISAAC II', '"HELP ME PUT MY FATHER BACK ON HIS THRONE"',
		'"THE GREEK CHURCH WILL OBEY ROME"', '"TWO HUNDRED THOUSAND MARKS"', '"FOOD FOR THE WHOLE HOST FOR A YEAR"',
		'"TEN THOUSAND MEN FOR EGYPT, FIVE HUNDRED KNIGHTS FOR LIFE"']
	var garble: Array[String] = ["ALEXIOS... ISAAC... DEPOSED?", "...FATHER... THRONE... HELP?", "...GREEKS... CHURCH... ROME?",
		"...TWO HUNDRED... THOUSAND?", "...FOOD... A WHOLE YEAR?", "...MEN... EGYPT... KNIGHTS?"]
	var lines: Array[String] = []
	for n: int in placed:
		lines.append("%d. %s" % [n + 1, rumour[n]])
	var pieces: Array = []
	for k: int in waiting:
		pieces.append({"id": str(k), "label": garble[k]})
	var v: WordsView.RumourView = WordsView.RumourView.new()
	v.layout(w, h)
	v.build("ALEXIOS'S PROMISE, AS IT REACHED HIM", "GARBLED: THAT CAME LATER", "\n".join(lines), pieces)
	return v


func test_sideways_a_lone_last_piece_takes_the_whole_width() -> void:
	# The last piece, under the five notes, on a 16:10 tablet a little shorter than 320 x 198 (the TS comment names
	# 320 x 198, where the TS keeps it in its column: it ends 6 px above the bottom there): in its column its label
	# wraps to two and would end less than 4 px above the bottom; alone, it takes the whole width in one line.
	var s: Sideways.RumourSideways = Sideways.rumour_sideways(320, 195)
	var v: WordsView.RumourView = _rumour(320, 195, 5, [5])
	check_eq(_buttons_of(v), [["5", 8.0, 166.0, 304.0, 16.0]], "across the width, one line")
	check(v.buttons[0].y + v.buttons[0].h <= 195.0 - 4.0, "on the screen")
	check_eq(_rect(v.paper), [8.0, s.paper_top, 304.0, v.body.text_height + s.pad * 2.0], "the paper as tall as the notes")
	check_bits(v.notes_top, s.paper_top + s.pad)
	check_eq([v.head.position.x, v.head.position.y], [160.0, s.head_y], "the heading under the HUD")
	v.free()
	# A pixel taller, it ends exactly 4 px above the bottom in its column: it stays there.
	var at: WordsView.RumourView = _rumour(320, 196, 5, [5])
	check_eq(_buttons_of(at), [["5", 8.0, 166.0, s.cols[0].w, 26.0]], "in its column, two lines")
	check_bits(at.buttons[0].y + at.buttons[0].h, 196.0 - 4.0, "ending exactly 4 px above the bottom")
	at.free()
	# Two that do not fit stay in their columns (more can join them: never moved under the finger).
	var s2: Sideways.RumourSideways = Sideways.rumour_sideways(320, 150)
	var two: WordsView.RumourView = _rumour(320, 150, 4, [5, 4])
	check_eq(_buttons_of(two).map(func(b: Array) -> Array: return [b[1], b[3]]),
		[[s2.cols[0].x, s2.cols[0].w], [s2.cols[1].x, s2.cols[1].w]], "two in their columns")
	check(two.buttons[0].y + two.buttons[0].h > 150.0 - 4.0, "(they do not fit)")
	two.free()
	# A lone piece with room stays in its column.
	var room: WordsView.RumourView = _rumour(642, 270, 5, [5])
	var cols: Array[Sideways.Column] = Sideways.rumour_sideways(642, 270).cols
	check_eq(_buttons_of(room).map(func(b: Array) -> Array: return [b[1], b[3]]), [[cols[0].x, cols[0].w]], "in its column")
	check(room.buttons[0].y + room.buttons[0].h <= 270.0 - 4.0, "(it fits)")
	room.free()
	# Sideways the pieces stand two by two, a row as tall as its taller piece.
	var all: WordsView.RumourView = _rumour(523, 235, 0, [3, 0, 5, 1])
	var c2: Array[Sideways.Column] = Sideways.rumour_sideways(523, 235).cols
	var bs: Array[ButtonList.ListButton] = all.buttons
	check_eq([bs[0].x, bs[1].x, bs[2].x, bs[3].x], [c2[0].x, c2[1].x, c2[0].x, c2[1].x], "two by two")
	check_eq([bs[0].y, bs[0].h], [bs[1].y, bs[1].h], "a row as tall as its taller piece")
	check_bits(bs[2].y, bs[0].y + bs[0].h + 4.0, "the next row 4 px under")
	all.free()


func test_word_view_is_the_base_of_both_boards() -> void:
	var views: Array[WordsView.WordView] = [WordsView.LetterView.new(), WordsView.RumourView.new()]
	for v: WordsView.WordView in views:
		check(v is Node2D, "a node")
		check_eq(v.buttons.size(), 0, "no buttons yet")
		v.layout(430, 200)
		check(v.get("side") != null, "laid out sideways through the base")
		v.layout(216, 400)
		check(v.get("side") == null, "and upright")
	var letter: WordsView.LetterView = views[0]
	letter.build(_rows(false), LETTER, null)
	check(is_same(views[0].buttons, letter.list.buttons), "the letter's buttons are its list's (the same array)")
	check_eq(views[0].buttons.size(), 4)
	var rumour: WordsView.RumourView = views[1]
	rumour.build("H", "W", "B", [{"id": "2", "label": "X"}])
	check(is_same(views[1].buttons, rumour.list.buttons), "the rumour's buttons are its list's (the same array)")
	# The children in the TS's order.
	check_eq(letter.get_children(), [letter.g, letter.text, letter.answer, letter.list] as Array[Node], "the letter's")
	check_eq(rumour.get_children(), [rumour.g, rumour.head, rumour.wrong_line, rumour.body, rumour.list] as Array[Node],
		"the rumour's")
	for v: WordsView.WordView in views:
		v.free()


func test_a_new_rumour_board_hides_its_red_line_and_starts_at_the_paper() -> void:
	var v: WordsView.RumourView = WordsView.RumourView.new()
	check(not v.wrong_line.visible, "the red line hidden")
	check(v.head.visible, "the heading shown")
	check_eq(_rect(v.paper), [8.0, 76.0, 200.0, 16.0], "the paper before any build")
	check_bits(v.notes_top, 84.0)
	check_eq([v._w, v._h], [216.0, 400.0], "a phone's view until laid out")
	v.free()
	var l: WordsView.LetterView = WordsView.LetterView.new()
	check_eq([l._w, l._h], [216.0, 400.0], "a phone's view until laid out")
	check_eq(l._papers.size(), 0, "no paper before any build")
	check(l.side == null, "upright")
	l.free()
