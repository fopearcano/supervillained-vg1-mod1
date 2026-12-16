## Port of src/core/stage/camera.ts
## 2D camera in screen space. Follows a target with exponential smoothing (a slight lag, like
## the handheld camera in the video), adds a gentle sway and a decaying shake, and is clamped
## to the map's screen bounds (past their top by `top_reach`: a HUD's band and a margin).
##
## Godot: a plain class (RefCounted), as the TS's. The TS interface TopReach is the inner class `Camera.TopReach`; the
## module's `NO_TOP_REACH` and `clampAxis` are the static `Camera.NO_TOP_REACH` and `Camera.clamp_axis`. The TS
## `{ x, y }` results are SvProjection.Vec2, a Rect a Depth.Rect. Renamed (GDScript names): the method `clamp` is
## `clamp_point` (`clamp` is a GDScript global function), `clampAxis`'s parameters `min`, `max` are `min_value`,
## `max_value`; `setView`, `snapTo`, `viewOrigin`, `viewRect`, `prevX`... are snake_case. The shake's two
## Math.random draws per update are SvRandom.random(), in order.
class_name Camera
extends RefCounted

## How far (px) the view may go past the top of the camera's bounds, upright and sideways.
class TopReach extends RefCounted:
	var upright: float
	var sideways: float

	func _init(p_upright: float = 0.0, p_sideways: float = 0.0) -> void:
		upright = p_upright
		sideways = p_sideways

## No reach: the view stays inside the bounds (the Green Zone walk).
static var NO_TOP_REACH: TopReach = TopReach.new(0.0, 0.0)

var x: float = 0.0
var y: float = 0.0
var prev_x: float = 0.0
var prev_y: float = 0.0
var view_w: float = 216.0
var view_h: float = 400.0
## World-space screen bounds of the map; null = unbounded.
var bounds: Depth.Rect = null
## How far the view may go past the top of `bounds` (beyond CAMERA.BOUNDS_MARGIN), on a view
## upright or wider than tall: a story stage's is its HUD's band and a margin
## (CAMERA.STORY_TOP_REACH), so that what stands at the stage's top edge can be brought down below
## the band. The bottom and the sides keep the margin alone.
var top_reach: TopReach = NO_TOP_REACH
var _look_x: float = 0.0
var _look_y: float = 0.0
var _time: float = 0.0
var _shake_amp: float = 0.0
var shake_x: float = 0.0
var shake_y: float = 0.0
## Whether the map's bounds held the camera back on that axis at the last update or snap.
var clamped_x: bool = false
var clamped_y: bool = false

func set_view(w: float, h: float) -> void:
	view_w = w
	view_h = h

func snap_to(p_x: float, p_y: float) -> void:
	var ny: float = p_y + Config.CAMERA.BIAS_Y
	var c: SvProjection.Vec2 = clamp_point(p_x, ny)
	clamped_x = c.x != p_x
	clamped_y = c.y != ny
	prev_x = c.x
	x = c.x
	prev_y = c.y
	y = c.y
	_look_y = 0.0
	_look_x = 0.0

func shake(amount: float) -> void:
	_shake_amp = JsMath.max(_shake_amp, amount)

## `tx`, `ty`: target x/y (screen space, e.g. Zampanò's feet).
## `vx`, `vy`: velocity direction in screen space (unnormalized; used for look-ahead).
func update(dt: float, tx: float, ty: float, vx: float, vy: float) -> void:
	prev_x = x
	prev_y = y
	_time += dt

	var length: float = JsMath.hypot(vx, vy)  # `len` in the TS: a GDScript global
	# A view held sideways (wider than tall) leads further: CAMERA.LANDSCAPE_LOOK_AHEAD_*.
	var sideways: bool = view_w > view_h
	var ahead_x: float = Config.CAMERA.LANDSCAPE_LOOK_AHEAD_X if sideways else Config.CAMERA.LOOK_AHEAD_X
	var ahead_y: float = Config.CAMERA.LANDSCAPE_LOOK_AHEAD_Y if sideways else Config.CAMERA.LOOK_AHEAD_Y
	var lx: float = (vx / length) * ahead_x if length > 1e-6 else 0.0
	var ly: float = (vy / length) * ahead_y if length > 1e-6 else 0.0
	var lk: float = 1.0 - JsMath.exp(-Config.CAMERA.LOOK_AHEAD_RATE * dt)
	_look_x += (lx - _look_x) * lk
	_look_y += (ly - _look_y) * lk

	var sway_x: float = JsMath.sin(_time * Config.CAMERA.SWAY_SPEED * 2.1) * Config.CAMERA.SWAY_AMPLITUDE
	var sway_y: float = JsMath.sin(_time * Config.CAMERA.SWAY_SPEED * 1.3 + 1.7) * Config.CAMERA.SWAY_AMPLITUDE

	var goal_x: float = tx + _look_x + sway_x
	var goal_y: float = ty + _look_y + Config.CAMERA.BIAS_Y + sway_y
	var k: float = 1.0 - JsMath.exp(-Config.CAMERA.FOLLOW_RATE * dt)
	var nx: float = x + (goal_x - x) * k
	var ny: float = y + (goal_y - y) * k
	var c: SvProjection.Vec2 = clamp_point(nx, ny)
	clamped_x = c.x != nx
	clamped_y = c.y != ny
	x = c.x
	y = c.y

	_shake_amp *= JsMath.exp(-dt * Config.FX.SHAKE_DECAY)
	if _shake_amp < 0.05:
		_shake_amp = 0.0
	shake_x = (SvRandom.random() * 2.0 - 1.0) * _shake_amp
	shake_y = (SvRandom.random() * 2.0 - 1.0) * _shake_amp

## The TS `clamp(x, y)`.
func clamp_point(p_x: float, p_y: float) -> SvProjection.Vec2:
	var b: Depth.Rect = bounds
	if b == null:
		return SvProjection.Vec2.new(p_x, p_y)
	# The same rule as the look-ahead's: a view wider than tall is held sideways.
	var reach: float = top_reach.sideways if view_w > view_h else top_reach.upright
	return SvProjection.Vec2.new(
		Camera.clamp_axis(p_x, b.x - Config.CAMERA.BOUNDS_MARGIN, b.x + b.w + Config.CAMERA.BOUNDS_MARGIN, view_w),
		Camera.clamp_axis(p_y, b.y - Config.CAMERA.BOUNDS_MARGIN, b.y + b.h + Config.CAMERA.BOUNDS_MARGIN, view_h, reach))

## Interpolated top-left corner of the view, rounded to whole pixels.
##
## `anchor` is the unrounded screen point of the character the camera follows (where his sprite
## is drawn before rounding). Rounding the view on its own and the sprite on its own makes him
## jitter by a pixel on screen while both move; rounding the view relative to him keeps him
## still on screen (his offset from the view is what gets rounded). An axis the map's bounds
## hold back is rounded on its own, so the ground stays still there. (null: the TS's undefined.)
func view_origin(alpha: float, anchor: SvProjection.Vec2 = null) -> SvProjection.Vec2:
	var cx: float = prev_x + (x - prev_x) * alpha + shake_x
	var cy: float = prev_y + (y - prev_y) * alpha + shake_y
	var ox: float = cx - view_w / 2.0
	var oy: float = cy - view_h / 2.0
	return SvProjection.Vec2.new(
		JsMath.round(anchor.x) + JsMath.round(ox - anchor.x) if anchor != null and not clamped_x else JsMath.round(ox),
		JsMath.round(anchor.y) + JsMath.round(oy - anchor.y) if anchor != null and not clamped_y else JsMath.round(oy))

## Current view rectangle in world screen space (not interpolated).
func view_rect(margin: float = 0.0) -> Depth.Rect:
	return Depth.Rect.new(
		x - view_w / 2.0 - margin,
		y - view_h / 2.0 - margin,
		view_w + margin * 2.0,
		view_h + margin * 2.0)

## Clamps a camera center so that a view of size `view` stays within [min - reach, max] (`reach`:
## room past the low end, the top for y: Camera.top_reach). A span no longer than the view is
## centred, the reach included (a stage that fits shows below a HUD's band, not behind it).
static func clamp_axis(c: float, min_value: float, max_value: float, view: float, reach: float = 0.0) -> float:
	var lo: float = min_value - reach
	var span: float = max_value - lo
	if span <= view:
		return lo + span / 2.0
	return JsMath.min(max_value - view / 2.0, JsMath.max(lo + view / 2.0, c))
