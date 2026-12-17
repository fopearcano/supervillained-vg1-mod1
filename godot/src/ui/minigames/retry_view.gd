## Port of src/ui/minigames/retryView.ts
## A lost beat game's TRY AGAIN and GO ON (story/minigames/retry_choice.gd), under its end's banner
## (Sideways.retry_layout): two buttons boxed as the word games' are, with the keyboard's highlight.
##
## Godot (a Node2D, the TS Container): the TS's `draw(cursor, time)` is `paint(cursor, time)` (CanvasItem has a `draw`
## signal); `cursor` any object with `current(count: int) -> int` (the TS's ButtonCursor); the privates `g`, `list`
## keep their names; `labels` is a Dictionary {"retry", "on"} (RetryChoice.RETRY_LABELS).
class_name RetryView
extends Node2D

const C := Config.C

var g: SvGraphics = SvGraphics.new()
var list: ButtonList = ButtonList.new()


func _init() -> void:
	add_child(g)
	add_child(list)


## The two buttons, TRY AGAIN first (ids "retry" and "on").
var buttons: Array[ButtonList.ListButton]:
	get:
		return list.buttons


## Lays the buttons out under (or above) `banner`, the end's plate as laid out.
func layout(w: float, h: float, banner: Depth.Rect, labels: Dictionary) -> void:
	list.clear()
	var ab: Array[Depth.Rect] = Sideways.retry_layout(w, h, banner)
	var a: Depth.Rect = ab[0]
	var b: Depth.Rect = ab[1]
	list.add("retry", str(labels["retry"]), a.x, a.y, a.w, C.yellow)
	list.add("on", str(labels["on"]), b.x, b.y, b.w, C.cyan)


## The TS's `draw(cursor, time)`.
func paint(cursor: Object, time: float) -> void:
	g.clear()
	for b: ButtonList.ListButton in list.buttons:
		g.rect(b.x, b.y, b.w, b.h).fill(0x000000, 0.82)
		Retro.frame_rect(g, b.x, b.y, b.w, b.h, ColorUtil.hex(C.red))
	ButtonList.draw_highlight(g, list.buttons, cursor, time)
