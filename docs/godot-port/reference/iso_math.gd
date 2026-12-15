class_name IsoMath
extends RefCounted
## Grid <-> screen for the 2:1 isometric grid (the TS game's core/math/projection.ts).

const HALF_W := 16.0
const HALF_H := 8.0

static func grid_to_screen(gx: float, gy: float) -> Vector2:
	return Vector2((gx - gy) * HALF_W, (gx + gy) * HALF_H)

static func screen_to_grid(sx: float, sy: float) -> Vector2:
	return Vector2(sx / (2.0 * HALF_W) + sy / (2.0 * HALF_H), sy / (2.0 * HALF_H) - sx / (2.0 * HALF_W))

## A painter's sort key: further back (smaller gx + gy) draws first.
static func depth_key(gx: float, gy: float) -> float:
	return gx + gy
