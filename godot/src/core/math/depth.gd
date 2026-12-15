## Port of src/core/math/depth.ts
## Painter's-algorithm ordering for isometric objects.
##
## Objects are sorted by the depth of their contact point (gx + gy). Ties are broken by
## a per-object layer bias (e.g. flat decals before standing objects), then by gx, then
## by a stable id so the order never flickers between frames.
class_name Depth
extends RefCounted

## The TS interface Sortable, as a plain holder (the tests and dumps use it). `compare_depth` reads `gx`, `gy`,
## `depth_bias` and `id` of any object, so the entities of later phases (Node2D subclasses with those members) sort too.
class Sortable extends RefCounted:
	## Contact point in grid space (feet / base of the object).
	var gx: float
	var gy: float
	## Small bias added to the depth (flat things < 0 < things on top).
	var depth_bias: float
	## Stable unique id.
	var id: int

	func _init(p_gx: float = 0.0, p_gy: float = 0.0, p_depth_bias: float = 0.0, p_id: int = 0) -> void:
		gx = p_gx
		gy = p_gy
		depth_bias = p_depth_bias
		id = p_id

const EPS: float = 1e-6

## `a` and `b`: any objects with `gx`, `gy`, `depth_bias` (floats) and `id` (int), read dynamically (the TS Sortable).
static func compare_depth(a: Object, b: Object) -> float:
	var da: float = a.gx + a.gy + a.depth_bias
	var db: float = b.gx + b.gy + b.depth_bias
	if absf(da - db) > EPS:
		return da - db
	if absf(a.gx - b.gx) > EPS:
		return a.gx - b.gx
	return float(a.id - b.id)

## Sorts in place (back to front) and returns the same array.
static func sort_by_depth(items: Array) -> Array:
	return StableSort.sort(items, compare_depth)

## Screen-space axis-aligned rectangle (the TS interface Rect).
class Rect extends RefCounted:
	var x: float
	var y: float
	var w: float
	var h: float

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_w: float = 0.0, p_h: float = 0.0) -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h

static func rects_overlap(a: Rect, b: Rect) -> bool:
	return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y

## How many screen px of `b`'s width `a` overlaps (0 when they do not overlap side by side).
static func overlap_width(a: Rect, b: Rect) -> float:
	return JsMath.max(0.0, JsMath.min(a.x + a.w, b.x + b.w) - JsMath.max(a.x, b.x))

## True when `front` (a tall object) should be faded because it hides `subject`:
## it is drawn after the subject and their screen rectangles overlap.
static func occludes(front: Object, front_rect: Rect, subject: Object, subject_rect: Rect) -> bool:
	return compare_depth(front, subject) > 0.0 and rects_overlap(front_rect, subject_rect)
