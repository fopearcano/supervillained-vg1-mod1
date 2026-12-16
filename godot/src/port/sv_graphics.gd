class_name SvGraphics
extends Node2D
## PIXI 8's `Graphics` as the game uses it, the subset reached so far: `clear()`, `rect(x, y, w, h)` and
## `fill(color, alpha)`, chained as in the TS (`g.clear().rect(0, 0, w, h).fill({ color: 0x000000, alpha: 0.9 })`).
## A recording Node2D (godot/CLAUDE.md, rule 9): the calls build a list of fills, painted in `_draw()` from that list
## only, and every change asks for a redraw (`queue_redraw`). Later phases add circle, poly and stroke.
##
## PIXI's path model: `rect` adds a shape to the current path; `fill` paints the current path's shapes with its style
## and starts a new path (a path's shapes left unfilled are never drawn); `clear` empties everything. A rect is filled
## with alpha blending over what lies below, each shape on its own (two overlapping rects of one fill blend twice, as
## PIXI's triangles do): Godot's `draw_rect` with `Color(r, g, b, alpha)`, filled, no antialiasing. The colour is the
## TS number 0xRRGGBB (`ColorUtil.hex` gives a float: any double, read as PIXI's Color reads a number, its low 24 bits
## through ToInt32).
##
## The TS `fill({ color, alpha })` is `fill(color, alpha)` (alpha 1 when the TS gives none).

## One rectangle of a path (the TS `rect`'s arguments).
class RectShape:
	extends RefCounted
	var x: float
	var y: float
	var w: float
	var h: float

	func _init(p_x: float, p_y: float, p_w: float, p_h: float) -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h

## A path filled: its shapes, the colour (0xRRGGBB, as the TS number) and the alpha.
class Fill:
	extends RefCounted
	var shapes: Array[RectShape]
	var color: float
	var alpha: float

	func _init(p_shapes: Array[RectShape], p_color: float, p_alpha: float) -> void:
		shapes = p_shapes
		color = p_color
		alpha = p_alpha

## What is painted, in the order the fills were made (read-only outside: the tests and the screenshots read it).
var fills: Array[Fill] = []
## The current path: shapes waiting for their fill.
var _path: Array[RectShape] = []


## Empties the graphics (fills and the current path).
func clear() -> SvGraphics:
	fills = []
	_path = []
	queue_redraw()
	return self


## Adds a rectangle to the current path.
func rect(x: float, y: float, w: float, h: float) -> SvGraphics:
	_path.append(RectShape.new(x, y, w, h))
	return self


## Fills the current path's shapes with `color` (0xRRGGBB) at `alpha`, then starts a new path.
func fill(color: float, alpha: float = 1.0) -> SvGraphics:
	if not _path.is_empty():
		fills.append(Fill.new(_path, color, alpha))
		queue_redraw()
	_path = []
	return self


## A colour number as PIXI's Color reads it: red, green and blue from bits 16, 8 and 0 (ToInt32 of the double). The
## alpha is the byte PIXI's batcher packs into the vertex colour (AbstractBatchableGraphics' `color`: `alpha * 255 << 24`,
## the product cut to an integer), so a fill at 0.9 blends at 229/255 as in the TS (Godot's float 0.9 gives 230 over
## black where the TS's canvas has 229). PIXI multiplies the container's own alpha in before cutting; a Node2D's
## modulate is applied after (equal while every parent's alpha is 1, as so far).
static func to_color(color: float, alpha: float) -> Color:
	var c: int = JsMath.i32(color)
	return Color(((c >> 16) & 255) / 255.0, ((c >> 8) & 255) / 255.0, (c & 255) / 255.0,
		(JsMath.i32(alpha * 255.0) & 255) / 255.0)


func _draw() -> void:
	for f: Fill in fills:
		var c: Color = SvGraphics.to_color(f.color, f.alpha)
		for s: RectShape in f.shapes:
			draw_rect(Rect2(s.x, s.y, s.w, s.h).abs(), c, true)
