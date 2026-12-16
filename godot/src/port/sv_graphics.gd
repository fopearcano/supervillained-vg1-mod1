class_name SvGraphics
extends Node2D
## PIXI 8's `Graphics` as the game uses it, the subset reached so far: `clear()`, the shapes `rect(x, y, w, h)`,
## `circle(x, y, r)`, `poly(points)`, the pen `move_to(x, y)`, `line_to(x, y)`, `arc(x, y, r, start, end)`, and
## `fill(color, alpha)`, `stroke(width, color, alpha)`, chained as in the TS
## (`g.circle(0, 0, r).fill({ color: 0x000000, alpha: 0.28 }).stroke({ width: 1, color: ring })`).
## A recording Node2D (godot/CLAUDE.md, rule 9): the calls build a list of instructions (fills and strokes, in order),
## painted in `_draw()` from that list only, and every change asks for a redraw (`queue_redraw`).
##
## PIXI's path model (8.23: GraphicsContext, GraphicsPath, ShapePath), kept exactly:
## - The calls add to the current path (GraphicsPath's instructions). `fill` and `stroke` paint the current path's
##   shapes, then start a new path that holds only a move to the last point of the old one (`_initNextPathLocation`:
##   GraphicsPath.getLastPoint, (0, 0) after a shape, and the arc's `data[5], data[6]`, its `counterclockwise` and
##   nothing, NaN here). A path's shapes left unfilled and unstroked are never drawn; `clear` empties everything.
## - A `fill` right after a `stroke`, with no call in between (PIXI's `_tick`, which counts the path calls since the last
##   fill or stroke and which `clear` does not reset), paints the stroke's path; a `stroke` right after a `fill` the
##   fill's (`circle(...).fill(...).stroke(...)` fills and strokes the same circle).
## - The shapes of a path are ShapePath's: `rect`, `circle`, `poly` are shapes of their own (each ends the polyline in
##   progress); `move_to` starts a polyline (the one in progress ended), `line_to` adds a point (not a repeat of the last;
##   with no polyline, one is started at the last shape's x, y or (0, 0)), `arc` adds its points (buildArc's) to the
##   polyline in progress, or to a new empty one; a polyline of one point is dropped. A polyline is stroked open
##   (endPoly's `closePath` false), a circle, a rect and a `poly` closed (`closePath ?? true`).
## - A move right after a fill or a stroke replaces the path's move (GraphicsContext.moveTo on a path of one move).
## An instruction whose path has no shape paints nothing and is not recorded (PIXI records it; `instructions` and
## `fills` list only what paints), but it still counts as the last instruction for the rule above.
##
## Painting (`_draw`): each shape on its own, alpha-blended over what lies below (two overlapping shapes of one
## instruction blend twice, as PIXI's triangles do), no antialiasing. A rect is Godot's `draw_rect`; a circle is
## buildCircle's polygon (`circle_points`: the same vertices as PIXI's) filled with `draw_colored_polygon`; a poly and a
## polyline their points. A stroke is `draw_polyline` of the shape's outline (closed: back to its first point) at the
## stroke's width, centred on the outline (PIXI's default alignment 0.5); PIXI's miter joins are Godot's polyline
## joints (the pixels may differ at the corners; tier 4). The colour is the TS number 0xRRGGBB (`ColorUtil.hex` gives a
## float: any double, read as PIXI's Color reads a number, its low 24 bits through ToInt32).
##
## The TS `fill({ color, alpha })` is `fill(color, alpha)` (alpha 1 when the TS gives none); `stroke({ width, color,
## alpha })` is `stroke(width, color, alpha)`; `poly(points)` takes a PackedFloat64Array, its `close` omitted is the TS
## undefined (closed when stroked); `arc`'s `counterclockwise` omitted is the TS undefined (false).

## A shape of a path: PIXI's shapes all have an x and a y (a rect's top-left, a circle's centre, a polygon's last point:
## what ShapePath._ensurePoly reads).
class Shape:
	extends RefCounted
	var x: float
	var y: float

## One rectangle of a path (the TS `rect`'s arguments).
class RectShape:
	extends Shape
	var w: float
	var h: float

	func _init(p_x: float, p_y: float, p_w: float, p_h: float) -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h

## A circle of a path (the TS `circle`'s arguments).
class CircleShape:
	extends Shape
	var r: float

	func _init(p_x: float, p_y: float, p_r: float) -> void:
		x = p_x
		y = p_y
		r = p_r

## A polygon of a path: a `poly`'s points, or a polyline's (moveTo, lineTo, arc). `closed`: stroked back to its first
## point (PIXI's `closePath ?? true`).
class PolyShape:
	extends Shape
	var points: PackedFloat64Array
	var closed: bool

	func _init(p_points: PackedFloat64Array, p_closed: bool) -> void:
		points = p_points
		closed = p_closed
		var n: int = points.size()
		x = points[n - 2] if n >= 2 else NAN
		y = points[n - 1] if n >= 2 else NAN

## A path painted: its shapes, the colour (0xRRGGBB, as the TS number) and the alpha.
class Instruction:
	extends RefCounted
	var shapes: Array[Shape]
	var color: float
	var alpha: float

## A path filled.
class Fill:
	extends Instruction

	func _init(p_shapes: Array[Shape], p_color: float, p_alpha: float) -> void:
		shapes = p_shapes
		color = p_color
		alpha = p_alpha

## A path stroked, `width` px wide.
class Stroke:
	extends Instruction
	var width: float

	func _init(p_shapes: Array[Shape], p_width: float, p_color: float, p_alpha: float) -> void:
		shapes = p_shapes
		width = p_width
		color = p_color
		alpha = p_alpha

## One call of the current path (GraphicsPath's instructions): "moveTo", "lineTo", "arc", "rect", "circle", "poly";
## `data` its numbers (an arc's: x, y, radius, start, end, counterclockwise as 0 or 1; a poly's: its points), `close`
## a poly's.
class PathOp:
	extends RefCounted
	var action: String
	var data: PackedFloat64Array
	var close: bool

	func _init(p_action: String, p_data: PackedFloat64Array, p_close: bool = true) -> void:
		action = p_action
		data = p_data
		close = p_close

## What is painted, in the order the calls were made (read-only outside: the tests and the screenshots read it).
var instructions: Array[Instruction] = []
## The fills of `instructions`, in order (read-only).
var fills: Array[Fill]:
	get:
		var out: Array[Fill] = []
		for ins: Instruction in instructions:
			if ins is Fill:
				out.append(ins)
		return out
## The strokes of `instructions`, in order (read-only).
var strokes: Array[Stroke]:
	get:
		var out: Array[Stroke] = []
		for ins: Instruction in instructions:
			if ins is Stroke:
				out.append(ins)
		return out
## The current path (GraphicsPath's instructions).
var _path: Array[PathOp] = []
## PIXI's `_tick`: path calls since the last fill or stroke (not reset by clear).
var _tick: int = 0
## The last instruction PIXI holds ("fill", "stroke", or "" after a clear) and its shapes, recorded or not.
var _last_action: String = ""
var _last_shapes: Array[Shape] = []


## Empties the graphics (the instructions and the current path).
func clear() -> SvGraphics:
	instructions = []
	_path = []
	_last_action = ""
	_last_shapes = []
	queue_redraw()
	return self


## Adds a rectangle to the current path.
func rect(x: float, y: float, w: float, h: float) -> SvGraphics:
	_tick += 1
	_path.append(PathOp.new("rect", PackedFloat64Array([x, y, w, h])))
	return self


## Adds a circle (centre x, y, radius r) to the current path.
func circle(x: float, y: float, r: float) -> SvGraphics:
	_tick += 1
	_path.append(PathOp.new("circle", PackedFloat64Array([x, y, r])))
	return self


## Adds a polygon (x0, y0, x1, y1, ...) to the current path; `close` false strokes it open.
func poly(points: PackedFloat64Array, close: bool = true) -> SvGraphics:
	_tick += 1
	_path.append(PathOp.new("poly", points.duplicate(), close))
	return self


## Starts a polyline at (x, y).
func move_to(x: float, y: float) -> SvGraphics:
	_tick += 1
	if _path.size() == 1 and _path[0].action == "moveTo":
		_path[0].data = PackedFloat64Array([x, y])
		return self
	_path.append(PathOp.new("moveTo", PackedFloat64Array([x, y])))
	return self


## Adds a straight line to (x, y) to the polyline.
func line_to(x: float, y: float) -> SvGraphics:
	_tick += 1
	_path.append(PathOp.new("lineTo", PackedFloat64Array([x, y])))
	return self


## Adds an arc (centre x, y, radius r, from angle `start` to `end`, radians, clockwise on screen unless
## `counterclockwise`) to the polyline.
func arc(x: float, y: float, r: float, start: float, end: float, counterclockwise: bool = false) -> SvGraphics:
	_tick += 1
	_path.append(PathOp.new("arc", PackedFloat64Array([x, y, r, start, end, 1.0 if counterclockwise else 0.0])))
	return self


## Fills the current path's shapes with `color` (0xRRGGBB) at `alpha` (after a stroke with no call between: the stroke's
## shapes), then starts a new path.
func fill(color: float, alpha: float = 1.0) -> SvGraphics:
	var shapes: Array[Shape] = _last_shapes if _tick == 0 and _last_action == "stroke" else SvGraphics._shapes_of(_path)
	if not shapes.is_empty():
		instructions.append(Fill.new(shapes, color, alpha))
		queue_redraw()
	_last_action = "fill"
	_last_shapes = shapes
	_init_next_path_location()
	_tick = 0
	return self


## Strokes the current path's shapes `width` px wide with `color` (0xRRGGBB) at `alpha` (after a fill with no call
## between: the fill's shapes), then starts a new path.
func stroke(width: float, color: float, alpha: float = 1.0) -> SvGraphics:
	var shapes: Array[Shape] = _last_shapes if _tick == 0 and _last_action == "fill" else SvGraphics._shapes_of(_path)
	if not shapes.is_empty():
		instructions.append(Stroke.new(shapes, width, color, alpha))
		queue_redraw()
	_last_action = "stroke"
	_last_shapes = shapes
	_init_next_path_location()
	_tick = 0
	return self


## PIXI's `_initNextPathLocation`: the new path holds only a move to the old one's last point.
func _init_next_path_location() -> void:
	var lx: float = 0.0
	var ly: float = 0.0
	if not _path.is_empty():
		var last: PathOp = _path[_path.size() - 1]
		if last.action == "moveTo" or last.action == "lineTo":
			lx = last.data[0]
			ly = last.data[1]
		elif last.action == "arc":
			# GraphicsPath.getLastPoint reads an arc's data[5] and data[6]: its counterclockwise (undefined: the TS calls
			# give none) and nothing.
			lx = NAN
			ly = NAN
	_path = [PathOp.new("moveTo", PackedFloat64Array([lx, ly]))]


## ShapePath: the shapes a path's calls make (see the header).
static func _shapes_of(path: Array[PathOp]) -> Array[Shape]:
	var shapes: Array[Shape] = []
	var current: PackedFloat64Array = PackedFloat64Array()
	var has_current: bool = false
	for op: PathOp in path:
		match op.action:
			"moveTo":
				if has_current and current.size() > 2:
					shapes.append(PolyShape.new(current, false))
				current = PackedFloat64Array([op.data[0], op.data[1]])
				has_current = true
			"lineTo":
				if not has_current:
					current = PackedFloat64Array()
					has_current = true
					if not shapes.is_empty():
						var last: Shape = shapes[shapes.size() - 1]
						current.append(last.x)
						current.append(last.y)
					else:
						current.append(0.0)
						current.append(0.0)
				var n: int = current.size()
				if current[n - 2] != op.data[0] or current[n - 1] != op.data[1]:
					current.append(op.data[0])
					current.append(op.data[1])
			"arc":
				if not has_current:
					current = PackedFloat64Array()
					has_current = true
				SvGraphics.build_arc(current, op.data[0], op.data[1], op.data[2], op.data[3], op.data[4], op.data[5] != 0.0)
			_:
				if has_current and current.size() > 2:
					shapes.append(PolyShape.new(current, false))
				has_current = false
				current = PackedFloat64Array()
				if op.action == "rect":
					shapes.append(RectShape.new(op.data[0], op.data[1], op.data[2], op.data[3]))
				elif op.action == "circle":
					shapes.append(CircleShape.new(op.data[0], op.data[1], op.data[2]))
				else:
					shapes.append(PolyShape.new(op.data, op.close))
	if has_current and current.size() > 2:
		shapes.append(PolyShape.new(current, false))
	return shapes


## PIXI's buildArc: the arc's points appended to `points` (steps from the radius and the angle swept).
static func build_arc(points: PackedFloat64Array, x: float, y: float, radius: float, start: float, end: float,
		clockwise: bool) -> void:
	var dist: float = absf(start - end)
	if not clockwise and start > end:
		dist = 2.0 * PI - dist
	elif clockwise and end > start:
		dist = 2.0 * PI - dist
	var steps: float = JsMath.max(6.0, floorf(6.0 * JsMath.pow(radius, 1.0 / 3.0) * (dist / PI)))
	steps = JsMath.max(steps, 3.0)
	var f: float = dist / steps
	var t: float = start
	f *= -1.0 if clockwise else 1.0
	var i: int = 0
	while float(i) < steps + 1.0:
		var cs: float = JsMath.cos(t)
		var sn: float = JsMath.sin(t)
		points.append(x + cs * radius)
		points.append(y + sn * radius)
		t += f
		i += 1


## PIXI's buildCircle for a circle: the outline's points, x0, y0, x1, y1, ... (4 n of them, n = ceil(2.3 sqrt(2 r)));
## empty for a radius of 0 or less.
static func circle_points(x: float, y: float, r: float) -> PackedFloat64Array:
	var points: PackedFloat64Array = PackedFloat64Array()
	if r <= 0.0:
		return points
	var n: int = int(ceilf(2.3 * JsMath.sqrt(r + r)))
	var m: int = n * 8
	points.resize(m)
	var j1: int = 0
	var j2: int = n * 4 + 2
	var j3: int = j2
	var j4: int = m
	# dx, dy: 0 for a circle (x0 = dx + r, y0 = dy).
	var x1: float = x + r
	var x2: float = x - r
	var y1: float = y + 0.0
	points[j1] = x1
	points[j1 + 1] = y1
	j1 += 2
	j2 -= 1
	points[j2] = y1
	j2 -= 1
	points[j2] = x2
	for i: int in range(1, n):
		var a: float = PI / 2.0 * (float(i) / float(n))
		var x0: float = JsMath.cos(a) * r
		var y0: float = JsMath.sin(a) * r
		var x12: float = x + x0
		var x22: float = x - x0
		var y12: float = y + y0
		var y22: float = y - y0
		points[j1] = x12
		points[j1 + 1] = y12
		j1 += 2
		j2 -= 1
		points[j2] = y12
		j2 -= 1
		points[j2] = x22
		points[j3] = x22
		points[j3 + 1] = y22
		j3 += 2
		j4 -= 1
		points[j4] = y22
		j4 -= 1
		points[j4] = x12
	# x0 = dx, y0 = dy + r.
	points[j1] = x + 0.0
	points[j1 + 1] = y + r
	j4 -= 1
	points[j4] = y - r
	j4 -= 1
	points[j4] = x + 0.0
	return points


## A colour number as PIXI's Color reads it: red, green and blue from bits 16, 8 and 0 (ToInt32 of the double). The
## alpha is the byte PIXI's batcher packs into the vertex colour (AbstractBatchableGraphics' `color`: `alpha * 255 << 24`,
## the product cut to an integer), so a fill at 0.9 blends at 229/255 as in the TS (Godot's float 0.9 gives 230 over
## black where the TS's canvas has 229); a stroke's alike. PIXI multiplies the container's own alpha in before cutting;
## a Node2D's modulate is applied after (equal while every parent's alpha is 1).
static func to_color(color: float, alpha: float) -> Color:
	var c: int = JsMath.i32(color)
	return Color(((c >> 16) & 255) / 255.0, ((c >> 8) & 255) / 255.0, (c & 255) / 255.0,
		(JsMath.i32(alpha * 255.0) & 255) / 255.0)


## A shape's outline as screen points (a rect's corners in PIXI's order; a circle's buildCircle points; a polygon's).
static func outline_of(s: Shape) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var pts: PackedFloat64Array
	if s is RectShape:
		var rs: RectShape = s
		pts = PackedFloat64Array([rs.x, rs.y, rs.x + rs.w, rs.y, rs.x + rs.w, rs.y + rs.h, rs.x, rs.y + rs.h])
	elif s is CircleShape:
		var cs: CircleShape = s
		pts = SvGraphics.circle_points(cs.x, cs.y, cs.r)
	else:
		pts = (s as PolyShape).points
	for k: int in range(0, pts.size() - 1, 2):
		out.append(Vector2(pts[k], pts[k + 1]))
	return out


func _draw() -> void:
	for ins: Instruction in instructions:
		var c: Color = SvGraphics.to_color(ins.color, ins.alpha)
		if ins is Stroke:
			var w: float = (ins as Stroke).width
			for s: Shape in ins.shapes:
				var pts: PackedVector2Array = SvGraphics.outline_of(s)
				if pts.size() < 2:
					continue
				var closed: bool = not (s is PolyShape) or (s as PolyShape).closed
				if closed:
					pts.append(pts[0])
				draw_polyline(pts, c, w, false)
			continue
		for s: Shape in ins.shapes:
			if s is RectShape:
				var rs: RectShape = s
				draw_rect(Rect2(rs.x, rs.y, rs.w, rs.h).abs(), c, true)
				continue
			var poly_pts: PackedVector2Array = SvGraphics.outline_of(s)
			if poly_pts.size() >= 3 and not Geometry2D.triangulate_polygon(poly_pts).is_empty():
				draw_colored_polygon(poly_pts, c)
