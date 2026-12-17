## STUB until phase 10
## Port of src/ui/story/band/bandPage.ts (docs/godot-port/FILES.md, "Stubs"): the Wonders Book's last page
## (BookScene, book_scene.gd) until phase 10 ports the One-Dog Band's page whole. What it has, ported exactly:
## - `PaperButton` (inner class), the TS class whole: a button on the paper, a box and a word, hit-tested by the page;
## - `PAPER`, bandPad.ts's object (phase 10 moves it to band_pad.gd with BandPad);
## - the page's heading THE ONE-DOG BAND and its two PaperButtons < BACK and CLOSE, placed as the TS's `layout(w, h,
##   wide)` places them, with their focus drawn as `showFocus` draws it (the focus starts on the first pad, so neither is
##   focused until a tap presses one);
## - `update(dt, input)`: a tap on < BACK or CLOSE focuses it and presses it as the TS does ("prev", "close"; the last
##   one pressed wins); Space / Enter press the button a tap focused, as the TS's `consumeContinue` presses the focused
##   item. The arrows are read (consumed, as the TS reads them) and move nothing: the pads they move between are phase
##   10's. `stop()` does nothing (no loop plays).
## What it leaves out (a temporary deviation, STATUS.md): the six pads and the drummer, PLAY / STOP and the funk loop,
## the status and the caption; a tap on a pad focuses nothing and plays nothing.
##
## Names: the TS `draw()` of PaperButton is `paint()` (CanvasItem has a `draw` signal), its private `fit`, `drawn` are
## `_fit`, `_drawn`; its `box` and `word` (private in the TS) are readable (tests read them). PIXI's `position.set(x, y)`
## of a PaperButton is `place(x, y)`, which keeps the doubles `pos_x`, `pos_y` (the TS's `this.x`, `this.y`, read back by
## `contains`) and sets the node's position. `prevButton`, `closeButton` are `prev_button`, `close_button`.
class_name BandPage
extends Node2D

## bandPad.ts's PAPER: the page's inks (CSS strings) and the pads' and buttons' fills (0xRRGGBB, as the TS numbers).
const PAPER: Dictionary = {
	"ink": "#3a2410",
	"head": "#8a2a10",
	"faint": "#a07840",
	"pad": 0xe8d0a0,
	"padOn": 0xd4e4a8,
	"padOut": 0xdcc8a0,
	"edge": 0xa07840,
	"focus": 0x8a2a10,
}


## A button on the paper: a box, a word, hit-tested by the page.
class PaperButton:
	extends Node2D

	var w: float = 40
	var h: float = 14
	var box: SvGraphics = SvGraphics.new()
	var word: PixelText
	var focused: bool = false
	var _drawn: String = ""
	## The TS's `this.x`, `this.y` (PIXI's position, doubles): set by `place`.
	var pos_x: float = 0.0
	var pos_y: float = 0.0

	func _init(text: String) -> void:
		word = PixelText.new(text, {"color": PAPER["head"]}).set_origin(0.5)
		add_child(box)
		add_child(word)
		_fit()

	## PIXI's `position.set(x, y)`.
	func place(x: float, y: float) -> void:
		pos_x = x
		pos_y = y
		position = Vector2(x, y)

	func set_word(text: String) -> void:
		word.set_text(text)
		_fit()

	func _fit() -> void:
		w = JsMath.round(word.text_width) + 10
		h = 14
		word.position = Vector2(JsMath.round(w / 2), 7)
		_drawn = ""
		paint()

	func contains(x: float, y: float) -> bool:
		return visible and x >= pos_x - 3 and x < pos_x + w + 3 and y >= pos_y - 4 and y < pos_y + h + 4

	func paint() -> void:
		var key: String = "%s|%s" % [JsJson.number_text(w), "true" if focused else "false"]
		if key == _drawn:
			return
		_drawn = key
		var g: SvGraphics = box.clear()
		g.rect(0, 0, w, h).fill(float(PAPER["pad"]))
		var c: float = float(PAPER["focus"]) if focused else float(PAPER["edge"])
		var k: float = 2 if focused else 1
		g.rect(0, 0, w, k).fill(c).rect(0, h - k, w, k).fill(c).rect(0, 0, k, h).fill(c).rect(w - k, 0, k, h).fill(c)


var heading: PixelText = PixelText.new("THE ONE-DOG BAND", {"color": PAPER["head"]}).set_origin(0.5, 0)
var prev_button: PaperButton = PaperButton.new("< BACK")
var close_button: PaperButton = PaperButton.new("CLOSE")
var _game: Game
var _band: Dictionary
## The focused button; null: the first pad, where the TS's focus starts (index 0).
var _focus: PaperButton = null
## Laid out sideways (the open book).
var _wide: bool = false


func _init(game: Game, band: Dictionary) -> void:
	_game = game
	_band = band
	add_child(heading)
	add_child(prev_button)
	add_child(close_button)


## Lays the page out in (x0, top) .. (x0 + w, bottom) as the TS does, the heading and the two buttons only: upright, the
## heading centred over the page, < BACK bottom left, CLOSE bottom right; sideways (`wide`, the open book), the heading
## over the left page, the buttons at the right page's foot.
func layout(w: float, h: float, wide: bool) -> void:
	_wide = wide
	if wide:
		var page: float = JsMath.round(w / 2)
		var top: float = 30
		heading.position = Vector2(JsMath.round(page / 2), top)
		var rx: float = page + 12
		var rw: float = page - 24
		prev_button.place(rx, h - 24)
		close_button.place(rx + rw - close_button.w, h - 24)
	else:
		var top: float = 30
		heading.position = Vector2(JsMath.round(w / 2), top)
		prev_button.place(8, h - 22)
		close_button.place(w - 8 - close_button.w, h - 22)
	_show_focus()


func _show_focus() -> void:
	prev_button.focused = _focus == prev_button
	prev_button.paint()
	close_button.focused = _focus == close_button
	close_button.paint()


func _set_focus(f: PaperButton) -> void:
	if f == _focus:
		return
	_focus = f
	_show_focus()


## A button pressed: what the page asks the Book to do.
func _press(f: PaperButton) -> Variant:
	if f == prev_button:
		return "prev"
	if f == close_button:
		return "close"
	return null


## The Book left (or the app backgrounded and the Book closed): no loop plays in the stub.
func stop() -> void:
	pass


## "prev" | "close" | null (the TS's BandPageAction).
func update(_dt: float, input: SvInput) -> Variant:
	var action: Variant = null
	var items: Array[PaperButton] = [prev_button, close_button]
	# Taps: on a button, or nowhere (nothing happens: no page turned).
	for t: InputTypes.Tap in input.consume_taps():
		var i: int = -1
		for k: int in items.size():
			if items[k].contains(t.x, t.y):
				i = k
				break
		if i < 0:
			continue
		_set_focus(items[i])
		var pressed: Variant = _press(items[i])
		action = pressed if pressed != null else action
	for dir: String in ["up", "down", "left", "right"]:
		input.consume(dir)
	if input.consume_continue():
		var pressed: Variant = _press(_focus) if _focus != null else null
		action = pressed if pressed != null else action
	return action
