## Port of src/core/math/projection.ts
## Isometric (2:1 diamond) projection.
##
## Grid space: continuous (gx, gy); tile (i, j) covers [i, i+1) x [j, j+1).
## Screen space: logical pixels, y down. The grid origin (0,0) projects to screen (0,0),
## which is the TOP vertex of tile (0,0).
##
##   sx = (gx - gy) * TW/2
##   sy = (gx + gy) * TH/2
##
## (`class_name SvProjection`: Godot owns `Projection`. Results that are `{x, y}` objects in the TS are `Vec2`, two
## doubles, never a Vector2. A `Dir8` is a String: "N", "NE", "E", "SE", "S", "SW", "W", "NW".)
class_name SvProjection
extends RefCounted

const TW: float = Config.ISO.TILE_W
const TH: float = Config.ISO.TILE_H
const HALF_W: float = TW / 2.0
const HALF_H: float = TH / 2.0

## A point or vector in grid or screen space (the TS interface Vec2): two doubles, never a Vector2 (float32).
class Vec2 extends RefCounted:
	var x: float
	var y: float

	func _init(p_x: float = 0.0, p_y: float = 0.0) -> void:
		x = p_x
		y = p_y

static func grid_to_screen(gx: float, gy: float) -> Vec2:
	return Vec2.new((gx - gy) * HALF_W, (gx + gy) * HALF_H)

static func screen_to_grid(sx: float, sy: float) -> Vec2:
	return Vec2.new(sy / TH + sx / TW, sy / TH - sx / TW)

## Screen-space position of the center of tile (i, j).
static func tile_center_screen(i: float, j: float) -> Vec2:
	return grid_to_screen(i + 0.5, j + 0.5)

## Converts a direction expressed in screen space (e.g. a joystick: up = up on screen)
## into a unit direction in grid space. Returns {0,0} for a null vector.
static func screen_dir_to_grid(dx: float, dy: float) -> Vec2:
	# Linear part of screen_to_grid, with TW = 2*TH folded in up to a positive scale.
	var gx: float = dy + dx * (TH / TW)
	var gy: float = dy - dx * (TH / TW)
	var length: float = JsMath.hypot(gx, gy)  # `len` in the TS: a GDScript global
	if length < 1e-9:
		return Vec2.new(0.0, 0.0)
	return Vec2.new(gx / length, gy / length)

## Converts a grid-space vector to the screen-space vector it projects to (not normalized).
static func grid_vec_to_screen(dgx: float, dgy: float) -> Vec2:
	return Vec2.new((dgx - dgy) * HALF_W, (dgx + dgy) * HALF_H)

## Eight facing directions, expressed in SCREEN space (N = up on screen): the TS type Dir8, here a String.

## Clockwise from East, matching atan2 with y pointing down.
const DIRS_BY_ANGLE: Array[String] = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]

const DIRS8: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

## Built once, as the TS's immediately invoked function.
static var DIR_VECTORS: Dictionary[String, Vec2] = _dir_vectors()

static func _dir_vectors() -> Dictionary[String, Vec2]:
	var out: Dictionary[String, Vec2] = {}
	for i: int in DIRS_BY_ANGLE.size():
		var a: float = (i * PI) / 4.0
		out[DIRS_BY_ANGLE[i]] = Vec2.new(JsMath.cos(a), JsMath.sin(a))
	return out

## Nearest of the 8 screen directions for a screen-space vector.
static func dir_from_screen_vector(dx: float, dy: float, fallback: String = "S") -> String:
	if absf(dx) < 1e-9 and absf(dy) < 1e-9:
		return fallback
	var a: float = JsMath.atan2(dy, dx)
	var idx: float = JsMath.rem(JsMath.rem(JsMath.round(a / (PI / 4.0)), 8.0) + 8.0, 8.0)
	return DIRS_BY_ANGLE[int(idx)]

## Nearest of the 8 screen directions for a grid-space vector.
static func dir_from_grid_vector(dgx: float, dgy: float, fallback: String = "S") -> String:
	var s: Vec2 = grid_vec_to_screen(dgx, dgy)
	# Undo the 2:1 squash so that the angle classification is made on the "ground plane".
	return dir_from_screen_vector(s.x, s.y * 2.0, fallback)

## dir_from_grid_vector with hysteresis, for a thumb on the joystick: near the edge between `current`
## and a neighbouring direction, `current` is kept until the vector is more than `band` radians past
## the edge, measured on the screen (the stick's own angle: a thumb wobbles the same few degrees
## whichever way it points). On the far side of the edge the band stops `exact_clear` short of the
## nearest exact direction of the stick (a multiple of 45 degrees: the keyboard's diagonals and
## axes), so a vector held there always gets the facing dir_from_grid_vector gives it. Turning by more
## than one direction, or from a zero vector, is never held.
static func dir_from_grid_vector_sticky(dgx: float, dgy: float, current: String, band: float,
		exact_clear: float = 0.0) -> String:
	var plain: String = dir_from_grid_vector(dgx, dgy, current)
	if plain == current or band <= 0.0:
		return plain
	var ci: int = DIRS_BY_ANGLE.find(current)
	var turn: int = (DIRS_BY_ANGLE.find(plain) - ci + 8) % 8
	if turn != 1 and turn != 7:
		return plain
	var side: float = 1.0 if turn == 1 else -1.0
	# The edge between the two: halfway on the ground plane, seen as an angle on the screen.
	var g: float = (ci + side * 0.5) * (PI / 4.0)
	var edge: float = JsMath.atan2(JsMath.sin(g), 2.0 * JsMath.cos(g))
	var s: Vec2 = grid_vec_to_screen(dgx, dgy)
	var past: float = side * _wrap_angle(JsMath.atan2(s.y, s.x) - edge)
	var q: float = PI / 4.0
	var exact: float = (ceilf(edge / q) if side > 0.0 else floorf(edge / q)) * q
	return plain if past > JsMath.min(band, absf(exact - edge) - exact_clear) else current

## An angle brought into [-PI, PI) (the TS's module-private wrapAngle).
static func _wrap_angle(a: float) -> float:
	return a - 2.0 * PI * floorf((a + PI) / (2.0 * PI))

## Unit screen-space vector of a facing direction.
static func dir_to_screen_vector(d: String) -> Vec2:
	return DIR_VECTORS[d]

## Unit grid-space vector of a facing direction (as seen on the ground plane).
static func dir_to_grid_vector(d: String) -> Vec2:
	var v: Vec2 = DIR_VECTORS[d]
	return screen_dir_to_grid(v.x, v.y)

## Mirror of a direction across the vertical screen axis (E <-> W).
static func mirror_dir(d: String) -> String:
	match d:
		"E":
			return "W"
		"W":
			return "E"
		"NE":
			return "NW"
		"NW":
			return "NE"
		"SE":
			return "SW"
		"SW":
			return "SE"
		_:
			return d

## Depth key for painter's sorting: larger = drawn later (in front).
## Uses the contact point (feet / base) in grid space.
static func depth_key(gx: float, gy: float) -> float:
	return gx + gy

## True if the pixel (px, py) of a TW x TH tile texture lies inside the diamond
## (sampled at pixel centers). Tiles rasterized this way tessellate without gaps or overlaps.
static func inside_diamond(px: float, py: float, w: float = TW, h: float = TH) -> bool:
	var cx: float = w / 2.0
	var cy: float = h / 2.0
	return absf(px + 0.5 - cx) / cx + absf(py + 0.5 - cy) / cy <= 1.0
