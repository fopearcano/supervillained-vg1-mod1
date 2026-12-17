## Port of src/ui/story/band/focus.ts
## Keyboard focus on a page of buttons laid out freely (pure, tested).
##
## Godot: the module is `BandFocus` (a global named `Focus` would be too generic); the TS interface FocusRect is the inner
## class `BandFocus.FocusRect` (the band page builds one per focusable from its `pos_x`, `pos_y`, `w`, `h`); the TS type
## FocusDir is a String ("up", "down", "left", "right"); `nextFocus` is `next_focus`.
class_name BandFocus
extends RefCounted


## A rectangle to move between (the TS interface FocusRect).
class FocusRect:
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


## The item an arrow key moves to from `from`: the nearest whose centre lies that way (within
## about 60 degrees of it), a sideways step counting twice a straight one; none that way: it stays.
## (`rects[from]` undefined in the TS, out of range here or null: 0.)
static func next_focus(rects: Array[FocusRect], from: int, dir: String) -> int:
	var a: FocusRect = rects[from] if from >= 0 and from < rects.size() else null
	if a == null:
		return 0
	var ax: float = a.x + a.w / 2
	var ay: float = a.y + a.h / 2
	var dx: float = -1.0 if dir == "left" else (1.0 if dir == "right" else 0.0)
	var dy: float = 0.0 if dir == "left" or dir == "right" else (-1.0 if dir == "up" else 1.0)
	var best: int = from
	var best_cost: float = INF
	for i: int in rects.size():
		var r: FocusRect = rects[i]
		if i == from:
			continue
		var ex: float = r.x + r.w / 2 - ax
		var ey: float = r.y + r.h / 2 - ay
		var along: float = ex * dx + ey * dy
		if along <= 1:
			continue
		var across: float = absf(ex * dy - ey * dx)
		# Only what lies that way (within about 60 degrees either side), not just a pixel past it.
		if across > along * 2:
			continue
		var cost: float = along + across * 2
		if cost < best_cost:
			best_cost = cost
			best = i
	return best
