## Port of src/entities/markers/goalMarkers.ts
## The rings on the ground in a walk (story/walk/walk_step.gd): the mirage's lake, the spots and the goal.
## One Graphics, second in the walk's ground decorations, cleared and redrawn by the walk's
## drawGoal every step.
##
## (The private `g` is `_g`, a `RingLayer.EllipseGraphics` (PIXI's `ellipse`); `drawMirage`, `drawSpot`,
## `drawGoalRing` are `draw_mirage`, `draw_spot`, `draw_goal_ring`. A `Point` and a `Vec2` are `SvProjection.Vec2`s;
## drawSpot's `{ readonly gx; readonly gy }` (the walk's PickupEntity) is typed Object, read with `get`.)
class_name GoalMarkers
extends Node2D

var _g: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()


func _init() -> void:
	add_child(_g)


func clear() -> void:
	_g.clear()


## The lake that is always one hill away (thirst walks).
func draw_mirage(mirage: SvProjection.Vec2, time: float) -> void:
	var r: RingLayer.EllipseGraphics = _g
	var m: SvProjection.Vec2 = SvProjection.grid_to_screen(mirage.x, mirage.y)
	r.ellipse(m.x, m.y, 40, 16).fill(0x5ac8ff, 0.35 + 0.1 * JsMath.sin(time * 3))
	r.ellipse(m.x - 6, m.y - 3, 18, 5).fill(0xd8f4ff, 0.4)


## A spot (a person to hear, a horse to feed, an empty berth, a thing to pick up).
func draw_spot(e: Object, time: float) -> void:
	var r: RingLayer.EllipseGraphics = _g
	var gx: float = e.get("gx")
	var gy: float = e.get("gy")
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	var pulse: float = 7 + JsMath.sin(time * 5 + gx) * 1.5
	r.ellipse(s.x, s.y, pulse * 1.6, pulse * 0.8).stroke(1, 0xfff36a, 0.85)
	r.ellipse(s.x, s.y, pulse * 0.9, pulse * 0.45).fill(0xfff36a, 0.18)


## The goal's ring, at its screen point `s`.
func draw_goal_ring(s: SvProjection.Vec2, time: float) -> void:
	var r: RingLayer.EllipseGraphics = _g
	var pulse: float = 10 + JsMath.sin(time * 5) * 2
	r.ellipse(s.x, s.y, pulse * 1.6, pulse * 0.8).stroke(1, 0xfff36a, 0.9)


## How far round screen point `s` he is heard (`tiles`), filled while someone listens (`open`).
func draw_reach(s: SvProjection.Vec2, tiles: float, open: bool) -> void:
	var rx: float = tiles * JsMath.SQRT2 * 16
	if open:
		_g.ellipse(s.x, s.y, rx, rx / 2).fill(0x5ac8ff, 0.3)
	_g.ellipse(s.x, s.y, rx, rx / 2).stroke(1, 0xfff36a, 1.0 if open else 0.75)
