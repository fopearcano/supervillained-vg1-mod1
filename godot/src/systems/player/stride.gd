## Port of src/systems/player/stride.ts
class_name Stride
extends RefCounted
## Where Zampanò actually goes, as against where the stick sends him. Pure logic.
##
## His velocity is what the stick (or a script) asks for; a wall can hold part of it back: pushed
## straight into a hedge he does not move, pressed into it at an angle he slides along it. His legs,
## his facing and the camera's look-ahead follow where he goes (entities/zampano.gd,
## core/stage/world.gd); the velocity itself is left as it is, because the scripts and the Green
## Zone read it.
##
## (The TS interface Travel is the inner class `Stride.Travel`; the `{ x, y }` results are `SvProjection.Vec2`.)


## The TS interface Travel (its members read-only in the TS: nothing changes one once made).
class Travel extends RefCounted:
	## Velocity (grid, tiles/s): what the stick asks for.
	var vx: float
	var vy: float
	## What he moved in the last step, per second (grid, tiles/s): velocity, pushes and knockback, less what walls held back.
	var motion_x: float
	var motion_y: float
	## A wall or a solid prop held him back in the last step.
	var held_back: bool
	## Knockback speed (tiles/s).
	var knock: float

	func _init(p_vx: float = 0.0, p_vy: float = 0.0, p_motion_x: float = 0.0, p_motion_y: float = 0.0,
			p_held_back: bool = false, p_knock: float = 0.0) -> void:
		vx = p_vx
		vy = p_vy
		motion_x = p_motion_x
		motion_y = p_motion_y
		held_back = p_held_back
		knock = p_knock


## The speed his legs show (tiles/s): his velocity, but no more than what a wall let through of it.
static func stride_speed(t: Travel) -> float:
	var v: float = JsMath.hypot(t.vx, t.vy)
	return JsMath.min(v, JsMath.hypot(t.motion_x, t.motion_y)) if t.held_back else v


## The vector his facing follows (grid), or null to keep his facing (under PLAYER.FACE_MIN_SPEED):
## his velocity, or, while a wall holds him back and he still slides along it (not knocked back),
## the way he slides. Pushed straight into a wall he keeps facing it.
static func facing_vector(t: Travel) -> SvProjection.Vec2:
	var slide: bool = t.held_back and t.knock < Config.PLAYER.FACE_SLIDE_MAX_KNOCK and JsMath.hypot(t.motion_x, t.motion_y) > Config.PLAYER.FACE_MIN_SPEED
	var x: float = t.motion_x if slide else t.vx
	var y: float = t.motion_y if slide else t.vy
	return SvProjection.Vec2.new(x, y) if JsMath.hypot(x, y) > Config.PLAYER.FACE_MIN_SPEED else null


## The way the camera looks ahead (grid, not normalised): his velocity, or, while a wall holds him
## back, what he does move (nothing under PLAYER.MOVING_SPEED, so the camera does not look into
## the wall).
static func ahead_vector(t: Travel) -> SvProjection.Vec2:
	if not t.held_back:
		return SvProjection.Vec2.new(t.vx, t.vy)
	return SvProjection.Vec2.new(t.motion_x, t.motion_y) if JsMath.hypot(t.motion_x, t.motion_y) > Config.PLAYER.MOVING_SPEED else SvProjection.Vec2.new(0.0, 0.0)
