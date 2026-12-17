## Port of src/ui/minigames/wordsView.ts
## The word games' boards: the barons' letter (5.4) and the rumour (6.2), laid out for the screen
## (upright: words_layout.gd; sideways: sideways.gd) and painted from the games' state
## (story/minigames/words.gd).
##
## Godot: the module's classes are inner classes of `WordsView` (a RefCounted holding the module's constants): the TS
## type `WordView` (a Container with `buttons` and `layout`) is the inner class `WordsView.WordView` (a Node2D: the
## base of both views; its read-only `buttons` calls `_view_buttons()`, which each view overrides, as a TS getter over
## a field becomes in Godot), `LetterView` and `RumourView` extend it. The interface LetterRow is a Dictionary
## {"id", "label", "color"}; a rumour's piece a Dictionary {"id", "label"}. A Rect is `Depth.Rect`; a Button
## `ButtonList.ListButton`; a ButtonCursor any object with `current(count: int) -> int`. Renamed (GDScript names): the
## module's private `PAPER`, `INK`, `RED_INK`, `ANSWER_PAD` are `_PAPER`, `_INK`, `_RED_INK`, `_ANSWER_PAD`; the TS's
## `draw(...)` is `paint(...)` (CanvasItem has a `draw` signal); the views' private `w`, `h`, `papers`, `buildSideways`,
## `placeAnswer`, `placeSideways`, `placePieces` are `_w`, `_h`, `_papers`, `_build_sideways`, `_place_answer`,
## `_place_sideways`, `_place_pieces`; `wrongLine` is `wrong_line`, `notesTop` `notes_top`; the other privates keep
## their names (`g`, `text`, `answer`, `list`, `side`, `head`, `body`: the tests read them). Parameters named like a
## member are `p_answer` (build's `answer`), `p_wrong_line`, `p_body` (build's `wrongLine`, `body`). PIXI's
## `position.set(x, y)` sets the node's position (float32: nothing reads it back); `frameRect` is `Retro.frame_rect`,
## `hex` `ColorUtil.hex`, `drawHighlight` `ButtonList.draw_highlight`.
class_name WordsView
extends RefCounted

const C := Config.C

## The paper the word games write on, and the ink.
const _PAPER: int = 0xf0dcb0
const _INK: String = "#3a2410"
## The answer from Rome: red ink, on the paper.
const _RED_INK: String = "#8a1a10"
## Sideways, the answer's paper: its margin around the text.
const _ANSWER_PAD: float = 4


## What a word game's view gives its game (story/minigames/words.gd WordGame): its buttons, laid out for the screen.
## (The TS type `Container & { buttons, layout }`: the base of both views.)
class WordView extends Node2D:
	var buttons: Array[ButtonList.ListButton]:
		get:
			return _view_buttons()

	## The buttons (each view's own list's).
	func _view_buttons() -> Array[ButtonList.ListButton]:
		var none: Array[ButtonList.ListButton] = []
		return none

	## The screen's size: text widths are set here, not every frame (set_style redraws the text).
	func layout(_w_in: float, _h_in: float) -> void:
		pass


## 5.4, the barons' letter (story/minigames/words.gd LetterGame): the writing table, the paper and
## the buttons. Upright the paper takes the letter as it stands, or the answer from Rome in its
## place, with the buttons in a column under it (words_layout.gd letter_upright); sideways the letter
## stays on its paper on the left, and the buttons, or the answer on a paper of its own over its
## two buttons, go in the right-hand column (sideways.gd letter_sideways), or, where the answer and
## its buttons would run off a short screen (a 16:10 tablet, 320 x 198), across the table in the
## letter's place, as upright. Laid out by `build` (when the letter or the phase changes, or the
## screen turns), painted by `paint`.
class LetterView extends WordView:
	var g: SvGraphics = SvGraphics.new()
	var text: PixelText = PixelText.new("", {"color": _INK, "line_gap": 4.0})
	var answer: PixelText = PixelText.new("", {"color": _RED_INK, "line_gap": 4.0})
	var list: ButtonList = ButtonList.new()
	## Sideways (ui/minigames/sideways.gd), else null: upright.
	var side: Sideways.LetterSideways = null
	var _w: float = 216
	var _h: float = 400
	## The papers on the table: the letter's (or the answer's, upright), and sideways the answer's.
	var _papers: Array[Depth.Rect] = []

	func _init() -> void:
		add_child(g)
		add_child(text)
		add_child(answer)
		add_child(list)

	func _view_buttons() -> Array[ButtonList.ListButton]:
		return list.buttons

	func layout(w: float, h: float) -> void:
		_w = w
		_h = h
		side = Sideways.letter_sideways(w, h) if Display.is_landscape(w, h) else null
		text.set_style({"max_width": side.text_w if side != null else w - 32})
		# Sideways the answer is set to its width by `build` (in the column, or across a short screen),
		# in closer lines that keep its buttons on the screen.
		if side == null:
			answer.set_style({"max_width": w - 32, "line_gap": 4.0})

	## The letter `letter`, its answer (null while writing) and the buttons `rows`, top to bottom (the
	## last one, while writing, READ IT ALOUD AND SEND IT, a little apart). (`p_answer`: a String or null.)
	func build(rows: Array, letter: String, p_answer: Variant) -> void:
		text.set_text(letter)
		answer.set_text(p_answer if p_answer != null else "")
		answer.visible = p_answer != null
		list.clear()
		if side != null:
			_build_sideways(side, rows, p_answer != null)
			return
		# Upright the answer takes the letter's place on the paper.
		text.visible = p_answer == null
		var made: Array[ButtonList.ListButton] = []
		for row: Variant in rows:
			var r: Dictionary = row
			list.add_row(str(r["id"]), str(r["label"]), 0.0, str(r["color"]), _w)
			made.push_back(list.buttons[list.buttons.size() - 1])
		var text_h: float = answer.text_height if p_answer != null else text.text_height
		var heights: Array[float] = []
		for b: ButtonList.ListButton in made:
			heights.push_back(b.h)
		var L: WordsLayout.LetterUpright = WordsLayout.letter_upright(_w, _h, text_h, heights, p_answer == null)
		for k: int in made.size():
			var b: ButtonList.ListButton = made[k]
			list.place(b, L.rows[k], b.h)
		_papers = [L.paper]
		text.position = Vector2(L.text_x, L.text_y)
		answer.position = Vector2(L.text_x, L.text_y)

	## Sideways: the buttons down the right-hand column; once the answer came, the answer on a paper
	## of its own there over its buttons, or across the table in the letter's place where the last
	## button would end off the screen (the answer is set to each width here: `build` runs only when
	## the phase changes or the screen turns).
	func _build_sideways(s: Sideways.LetterSideways, rows: Array, answered: bool) -> void:
		var col: Depth.Rect = s.col
		text.visible = true
		text.position = Vector2(s.text_x, s.text_y)
		_papers = [s.paper]
		if answered:
			answer.set_style({"max_width": col.w - _ANSWER_PAD * 2, "line_gap": 2.0})
			if _place_answer(rows, col.x, col.y, col.w):
				return
			list.clear()
			text.visible = false
			_papers = []
			answer.set_style({"max_width": _w - 16 - _ANSWER_PAD * 2, "line_gap": 2.0})
			_place_answer(rows, 8.0, col.y, _w - 16)
			return
		var y: float = col.y
		for k: int in rows.size():
			var r: Dictionary = rows[k]
			if k == rows.size() - 1:
				y += 6
			list.add(str(r["id"]), str(r["label"]), col.x, y, col.w, str(r["color"]), true)
			y += list.buttons[list.buttons.size() - 1].h + 4

	## The answer on a paper `w` wide at x, y, its buttons 8 px under it: whether the last ends 4 px above the bottom or higher.
	func _place_answer(rows: Array, x: float, y: float, w: float) -> bool:
		var paper: Depth.Rect = Depth.Rect.new(x, y, w, answer.text_height + _ANSWER_PAD * 2)
		_papers.push_back(paper)
		answer.position = Vector2(x + _ANSWER_PAD, y + _ANSWER_PAD)
		var by: float = y + paper.h + 8
		for row: Variant in rows:
			var r: Dictionary = row
			list.add(str(r["id"]), str(r["label"]), x, by, w, str(r["color"]), true)
			by += list.buttons[list.buttons.size() - 1].h + 4
		return by - 4 <= _h - 4

	## Paints the table, the papers, the buttons and the keyboard's highlight (texts and places come from `build`).
	## (The TS's `draw(cursor, time)`.)
	func paint(cursor: Object, time: float) -> void:
		var gr: SvGraphics = g
		gr.clear()
		gr.rect(0, 0, _w, _h).fill(0x1a0e06)
		for p: Depth.Rect in _papers:
			gr.rect(p.x, p.y, p.w, p.h).fill(_PAPER)
		for b: ButtonList.ListButton in buttons:
			gr.rect(b.x, b.y, b.w, b.h).fill(0x000000, 0.65)
			Retro.frame_rect(gr, b.x, b.y, b.w, b.h, ColorUtil.hex(C.red))
		ButtonList.draw_highlight(gr, buttons, cursor, time)


## 6.2, the rumour (story/minigames/words.gd RumourGame): the heading, the paper with the pieces
## placed so far (as tall as its notes) and, under it, the pieces still to place: in a column
## upright (words_layout.gd rumour_upright), two side by side sideways (sideways.gd rumour_sideways).
## A piece picked out of turn blinks red, and a red line takes the heading's place while it does.
## Once the offer is whole the heading goes: the end's banner stands in its place.
class RumourView extends WordView:
	var g: SvGraphics = SvGraphics.new()
	var head: PixelText = PixelText.new("", {"color": C.yellow, "shadow": "#000000", "align": "center",
		"line_gap": 3.0}).set_origin(0.5, 0.0)
	## In the heading's place while a piece picked out of turn blinks.
	var wrong_line: PixelText = PixelText.new("", {"color": C.red, "shadow": "#000000", "align": "center",
		"line_gap": 3.0}).set_origin(0.5, 0.0)
	var body: PixelText = PixelText.new("", {"color": _INK, "line_gap": 2.0})
	var list: ButtonList = ButtonList.new()
	## Sideways (ui/minigames/sideways.gd), else null: upright.
	var side: Sideways.RumourSideways = null
	var _w: float = 216
	var _h: float = 400
	## The paper, as tall as its notes (the tests read it).
	var paper: Depth.Rect = Depth.Rect.new(8.0, WordsLayout.WORDS_PAPER_TOP, 200.0, 16.0)
	## Where the notes' first line starts (the end's banner stands above it: RumourGame.banner_top).
	var notes_top: float = WordsLayout.WORDS_PAPER_TOP + 8

	func _init() -> void:
		wrong_line.visible = false
		add_child(g)
		add_child(head)
		add_child(wrong_line)
		add_child(body)
		add_child(list)

	func _view_buttons() -> Array[ButtonList.ListButton]:
		return list.buttons

	func layout(w: float, h: float) -> void:
		_w = w
		_h = h
		side = Sideways.rumour_sideways(w, h) if Display.is_landscape(w, h) else null
		# Wrapped to the screen (the heading is wider than a phone's 216 px).
		head.set_style({"max_width": w - 16})
		wrong_line.set_style({"max_width": w - 16})
		body.set_style({"max_width": w - 32})

	## The heading, the notes on the paper (`p_body`) and the pieces still to place, in the order they arrived (each
	## a Dictionary {"id", "label"}).
	func build(heading: String, p_wrong_line: String, p_body: String, pieces: Array) -> void:
		head.set_text(heading)
		wrong_line.set_text(p_wrong_line)
		body.set_text(p_body)
		list.clear()
		if side != null:
			_place_sideways(side, pieces)
			return
		# Each piece made at its width (its label wraps there: that is its height), then placed.
		var made: Array[ButtonList.ListButton] = []
		for piece: Variant in pieces:
			var p: Dictionary = piece
			list.add(str(p["id"]), str(p["label"]), 10.0, 0.0, _w - 20)
			made.push_back(list.buttons[list.buttons.size() - 1])
		var heights: Array[float] = []
		for b: ButtonList.ListButton in made:
			heights.push_back(b.h)
		var L: WordsLayout.RumourUpright = WordsLayout.rumour_upright(_w, _h, body.text_height, heights)
		for k: int in made.size():
			var b: ButtonList.ListButton = made[k]
			list.place(b, L.pieces[k], b.h)
		paper = L.paper
		body.position = Vector2(L.body_x, L.body_y)
		notes_top = L.body_y
		# Just above the paper.
		head.position = Vector2(JsMath.round(_w / 2), WordsLayout.WORDS_PAPER_TOP - 2 - head.text_height)
		wrong_line.position = Vector2(JsMath.round(_w / 2), WordsLayout.WORDS_PAPER_TOP - 2 - wrong_line.text_height)

	## Sideways: the heading under the HUD, the paper as tall as its notes, then the pieces two side by
	## side in reading order (a row as tall as its taller piece).
	func _place_sideways(s: Sideways.RumourSideways, pieces: Array) -> void:
		paper = Depth.Rect.new(8.0, s.paper_top, _w - 16, body.text_height + s.pad * 2)
		body.position = Vector2(16, s.paper_top + s.pad)
		notes_top = s.paper_top + s.pad
		head.position = Vector2(JsMath.round(_w / 2), s.head_y)
		wrong_line.position = Vector2(JsMath.round(_w / 2), s.head_y)
		# A piece alone that would end off the screen in its column takes the whole width, in one
		# line: the last piece, under the five notes, on a 16:10 tablet (320 x 198), where its label
		# wraps to two in a column. Never a piece that more can join (the first, or one the player
		# keeps up with): it would jump to a column under the finger when the next arrives.
		if not _place_pieces(s, pieces, s.cols) and pieces.size() == 1:
			list.clear()
			var whole: Array[Sideways.Column] = [Sideways.Column.new(8.0, _w - 16)]
			_place_pieces(s, pieces, whole)

	## The pieces in `cols` (Sideways.Column), in reading order, under the paper; whether the last ends on the screen.
	func _place_pieces(s: Sideways.RumourSideways, pieces: Array, cols: Array[Sideways.Column]) -> bool:
		var made: Array[ButtonList.ListButton] = []
		for k: int in pieces.size():
			var p: Dictionary = pieces[k]
			var c: Sideways.Column = cols[k % cols.size()]
			list.add(str(p["id"]), str(p["label"]), c.x, 0.0, c.w)
			made.push_back(list.buttons[list.buttons.size() - 1])
		var heights: Array[float] = []
		for b: ButtonList.ListButton in made:
			heights.push_back(b.h)
		var rows: Array[Sideways.Row] = Sideways.grid_rows(
			heights,
			float(cols.size()),
			s.paper_top + body.text_height + s.pad * 2 + s.gap + 2,
			s.gap,
		)
		for k: int in made.size():
			list.place(made[k], rows[k].y, rows[k].h)
		var last: ButtonList.ListButton = made[made.size() - 1] if made.size() > 0 else null
		return last == null or last.y + last.h <= _h - 4

	## Paints the board, the paper, the pieces and the keyboard's highlight; `wrong`: the piece picked
	## out of turn, blinking red (a String, or null); `done`: the offer is whole, the heading gone (the end's banner, 82%
	## opaque, stands in its place: nothing shows through it). (The TS's `draw(cursor, time, wrong, done)`.)
	func paint(cursor: Object, time: float, wrong: Variant, done: bool = false) -> void:
		var gr: SvGraphics = g
		gr.clear()
		gr.rect(0, 0, _w, _h).fill(0x0e1420)
		var p: Depth.Rect = paper
		gr.rect(p.x, p.y, p.w, p.h).fill(_PAPER)
		var blink: bool = JsMath.rem(floorf(time * 6), 2.0) == 0
		for b: ButtonList.ListButton in buttons:
			var out: bool = wrong is String and b.id == wrong
			if out:
				gr.rect(b.x, b.y, b.w, b.h).fill(ColorUtil.hex(C.red), 0.6 if blink else 0.35)
			else:
				gr.rect(b.x, b.y, b.w, b.h).fill(0x000000, 0.6)
			Retro.frame_rect(gr, b.x, b.y, b.w, b.h, ColorUtil.hex(C.red))
			Retro.frame_rect(gr, b.x + 1, b.y + 1, b.w - 1, b.h - 1, ColorUtil.hex(C.red if out and blink else C.yellow), 0.9)
		ButtonList.draw_highlight(gr, buttons, cursor, time)
		head.visible = not done and wrong == null
		wrong_line.visible = not done and wrong != null
