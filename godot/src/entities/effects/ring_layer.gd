## Port of src/entities/effects/ringLayer.ts
## The Green Zone's ground rings (pee, marking, pollution surge): iso ellipses expanding to the
## cleaned radius, all drawn into one Graphics, redrawn every step. First child of GameFx.below.
##
## (The TS interface `Ring` is the inner class `RingLayer.Ring`; the private `rings`, `ringG` are `_rings`, `_ring_g`.
## PIXI's Graphics `ellipse(x, y, rx, ry)`, which SvGraphics (godot/src/port/sv_graphics.gd) does not have yet, is
## the inner class `RingLayer.EllipseGraphics` (an SvGraphics with `ellipse`), used here and by HideMarker and
## MagnetRings.)
class_name RingLayer
extends Node2D

## An SvGraphics with PIXI 8's `ellipse(x, y, radiusX, radiusY)`: the ellipse goes into the current path as a closed
## polygon of the points PIXI's buildCircle builds for an Ellipse (`ellipse_points`), which is what PIXI fills and
## strokes (buildLine over those points, closed). Like any shape it ends the polyline in progress (SvGraphics's
## `_shapes_of` makes a closed PolyShape of an action it does not name). An ellipse with a radius of 0 or less is a
## shape with no point: kept, painting nothing, as PIXI keeps it. After it a fill or a stroke starts the next path at
## (0, 0), as PIXI's getLastPoint gives for an ellipse.
class EllipseGraphics extends SvGraphics:
	## Adds an ellipse (centre x, y, half-width rx, half-height ry) to the current path.
	func ellipse(x: float, y: float, rx: float, ry: float) -> EllipseGraphics:
		_tick += 1
		_path.append(SvGraphics.PathOp.new("ellipse", EllipseGraphics.ellipse_points(x, y, rx, ry), true))
		return self

	## PIXI's buildCircle for an Ellipse: the outline's points, x0, y0, x1, y1, ... (4 n of them,
	## n = ceil(2.3 sqrt(rx + ry))); empty for a radius of 0 or less.
	static func ellipse_points(x: float, y: float, rx: float, ry: float) -> PackedFloat64Array:
		var points: PackedFloat64Array = PackedFloat64Array()
		if rx <= 0.0 or ry <= 0.0:
			return points
		var n: int = int(ceilf(2.3 * JsMath.sqrt(rx + ry)))
		var m: int = n * 8
		points.resize(m)
		var j1: int = 0
		var j2: int = n * 4 + 2
		var j3: int = j2
		var j4: int = m
		# dx, dy: 0 for an ellipse (x0 = dx + rx, y0 = dy).
		var x1: float = x + rx
		var x2: float = x - rx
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
			var x0: float = JsMath.cos(a) * rx
			var y0: float = JsMath.sin(a) * ry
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
		# x0 = dx, y0 = dy + ry.
		points[j1] = x + 0.0
		points[j1 + 1] = y + ry
		j4 -= 1
		points[j4] = y - ry
		j4 -= 1
		points[j4] = x + 0.0
		return points

## A ring (the TS interface Ring).
class Ring extends RefCounted:
	var x: float
	var y: float
	var radius: float
	var t: float
	var dur: float
	var color: float

	func _init(p_x: float, p_y: float, p_radius: float, p_t: float, p_dur: float, p_color: float) -> void:
		x = p_x
		y = p_y
		radius = p_radius
		t = p_t
		dur = p_dur
		color = p_color

var _rings: Array[Ring] = []
var _ring_g: EllipseGraphics = EllipseGraphics.new()

func _init() -> void:
	add_child(_ring_g)

## Starts a ring at screen (x, y); `t` below 0 delays it.
func add(ring: Ring) -> void:
	_rings.push_back(ring)

func update(dt: float) -> void:
	# Rings: iso ellipses expanding to the cleaned radius (grid circle -> screen ellipse).
	var g: EllipseGraphics = _ring_g
	g.clear()
	for k: int in range(_rings.size() - 1, -1, -1):
		var r: Ring = _rings[k]
		r.t += dt
		if r.t >= r.dur:
			_rings.remove_at(k)
			continue
		if r.t < 0:
			continue
		var u: float = r.t / r.dur
		var e: float = 1 - (1 - u) * (1 - u)
		var rx: float = r.radius * 16 * JsMath.SQRT2 * e
		var ry: float = r.radius * 8 * JsMath.SQRT2 * e
		g.ellipse(JsMath.round(r.x), JsMath.round(r.y), JsMath.max(1, rx), JsMath.max(1, ry)).stroke(1, r.color, 1 - u)
