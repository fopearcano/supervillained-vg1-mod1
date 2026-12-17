## Port of src/ui/minigames/buttonList.ts
## The word games' tappable buttons: their labels and their rects. The labels are this list's
## children, so it sits after the view's texts; the boxes are painted into the view's backdrop
## Graphics, under those texts.
##
## Godot (a Node2D, the TS Container): the TS interface `Button` is the inner class `ButtonList.ListButton` (Godot owns
## `Button`): `x`, `y`, `w`, `h`, `t` (its label, a PixelText), `id`, and the read-only `box_x`, `box_y`, `box_w`,
## `box_h` (its rect as PickList.tap_hit reads a button: the TS maps the buttons to `{ boxX, boxY, boxW, boxH }`). The
## TS interface `ButtonCursor` is any object with `current(count: int) -> int` (ButtonPicker.KeyCursor; a test's
## cursor), called by name. The module's `drawHighlight` is the static `draw_highlight`; `addRow` is `add_row`. A
## label's PIXI `destroy()` is out of its parent now and `queue_free()`; `t.position.set(x, y)` sets the node's position
## (float32: the doubles stay in the button's `x`, `y`, `w`, `h`, which the TS reads back).
class_name ButtonList
extends Node2D

const C := Config.C


## A word game's button (or a lost beat game's TRY AGAIN / GO ON): its hit rect, its label and the id the game reads
## (scripts read `id`). (The TS interface Button.)
class ListButton:
	extends RefCounted
	var x: float
	var y: float
	var w: float
	var h: float
	var t: PixelText
	var id: String
	## Its rect as PickList.tap_hit reads it (the TS's `{ boxX: b.x, boxY: b.y, boxW: b.w, boxH: b.h }`).
	var box_x: float:
		get:
			return x
	var box_y: float:
		get:
			return y
	var box_w: float:
		get:
			return w
	var box_h: float:
		get:
			return h

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_w: float = 0.0, p_h: float = 0.0, p_t: PixelText = null,
			p_id: String = "") -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h
		t = p_t
		id = p_id


var buttons: Array[ListButton] = []


## Destroys the labels and empties the list.
func clear() -> void:
	for b: ListButton in buttons:
		ButtonList._destroy(b.t)
	buttons = []


## A button `w` wide at (x, y), at least 16 px tall (the rumour's pieces). `even` (the letter's
## column, sideways): its label kept a glyph clear of both edges and, when it takes two lines,
## wrapped into lines of even length (no word left alone under the rest).
func add(id: String, label: String, x: float, y: float, w: float, color: String = C.cyan, even: bool = false) -> void:
	var max_width: float = w - 8
	if even:
		var glyph: float = PixelFont.pixel_font().advance
		max_width = Format.balanced_chars(label, floorf((w - 2 * glyph) / glyph)) * glyph
	var t: PixelText = PixelText.new(label, {"color": color, "shadow": "#000000", "max_width": max_width,
		"align": "center"}).set_origin(0.5)
	var h: float = JsMath.max(16.0, t.text_height + 8)
	t.position = Vector2(JsMath.round(x + w / 2), JsMath.round(y + h / 2))
	add_child(t)
	buttons.push_back(ListButton.new(x, y, w, h, t, id))


## Moves button `b` to `y` and makes it `h` tall, its label kept in the middle (a row of a grid, sideways).
func place(b: ListButton, y: float, h: float) -> void:
	b.y = y
	b.h = h
	b.t.position = Vector2(JsMath.round(b.x + b.w / 2), JsMath.round(y + h / 2))


## A row across a screen `w` wide, 16 px in, as tall as its text (the letter's lines); returns its height.
func add_row(id: String, label: String, y: float, color: String, w: float) -> float:
	var t: PixelText = PixelText.new(label, {"color": color, "shadow": "#000000", "max_width": w - 40,
		"align": "center"}).set_origin(0.5)
	var h: float = t.text_height + 8
	t.position = Vector2(JsMath.round(w / 2), JsMath.round(y + h / 2))
	add_child(t)
	buttons.push_back(ListButton.new(16, y, w - 32, h, t, id))
	return h


## The highlight (as ui/widgets/menu.gd draws its selection), over the button's box and under its label. `cursor`: any
## object with `current(count: int) -> int` (the TS's ButtonCursor).
static func draw_highlight(g: SvGraphics, list: Array[ListButton], cursor: Object, time: float) -> void:
	var lit: int = int(cursor.call("current", list.size()))
	if lit < 0:
		return
	var b: ListButton = list[lit]
	var blink: bool = JsMath.rem(floorf(time * 4), 2.0) == 0
	g.rect(b.x, b.y, b.w, b.h).fill(0x3a1050, 0.75)
	Retro.frame_rect(g, b.x, b.y, b.w, b.h, ColorUtil.hex(C.red))
	Retro.frame_rect(g, b.x + 1, b.y + 1, b.w - 1, b.h - 1, ColorUtil.hex(C.white if blink else C.yellow), 0.9)


## A label's PIXI destroy(): out of its parent now, freed at the end of the frame. (A Variant: a label freed already
## must not reach a typed parameter.)
static func _destroy(t: Variant) -> void:
	if t == null or not is_instance_valid(t):
		return
	var label: Node = t
	var parent: Node = label.get_parent()
	if parent != null:
		parent.remove_child(label)
	label.queue_free()
