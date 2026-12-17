## Port of src/entities/markers/sightCone.ts
## The watchers' sight cones in a walk (story/walk/walk_step.gd): one Graphics, first in the walk's ground
## decorations, cleared and redrawn by the walk's detection every step.
##
## (The private `g` is `_g`, an SvGraphics; `drawCone` is `draw_cone`. The sight's `range` is `Actor.Sight`'s
## `sight_range`.)
class_name SightCones
extends Node2D

var _g: SvGraphics = SvGraphics.new()


func _init() -> void:
	add_child(_g)


func clear() -> void:
	_g.clear()


func draw_cone(a: Actor) -> void:
	var s: Actor.Sight = a.sight
	var g: SvGraphics = _g
	var base: float = JsMath.atan2(a.facing.y, a.facing.x)
	var pts: PackedFloat64Array = PackedFloat64Array()
	var c0: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
	pts.append(c0.x)
	pts.append(c0.y)
	for k: int in range(0, 11):
		var ang: float = base - s.half_angle + (2 * s.half_angle * k) / 10
		var q: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx + JsMath.cos(ang) * s.sight_range,
			a.gy + JsMath.sin(ang) * s.sight_range)
		pts.append(q.x)
		pts.append(q.y)
	var color: float = 0xff3030 if a.alert > 0.05 else 0xfff060
	g.poly(pts).fill(color, 0.12 + a.alert * 0.25)
