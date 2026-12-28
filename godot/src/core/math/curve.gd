## Port of src/core/math/curve.ts
## The curved world (OPTIONS > WORLD): the ground drawn as a dome centred on the middle of the
## screen, flat there and sinking more and more towards the edges, for a sense of depth.
##
## A point drawn at (x, y) on the flat stage, relative to the view's centre in logical px, is
## shown `drop(x, y) = kx·x² + ky·y²` px lower; x is unchanged. That is the game's own camera
## (2:1, about 30° above the ground) looking at a dome z = -(u²/2Rx + v²/2Ry) under the screen,
## with u = x and v = 2y on the ground: kx = tilt / 2Rx, ky = 2·tilt / Ry.
##
## The same numbers bend the ground in the shader (`CurveFilter`, which needs the inverse:
## `unbend_y`) and place the upright things on it (`curve_drop`), so a character keeps his feet on
## his tile. Pure: no nodes, tested in godot/tests/unit/test_curve.gd.
##
## (`class_name SvCurve`: Godot owns `Curve`. The TS interface `Curve` is the inner class `Bend`. The TS interface
## `CurveShape` has no class: `curve_for` reads `RADIUS_X` and `RADIUS_Y` of any object, so the generated
## `Config.WORLD_CURVE.CURVED` / `GLOBE` (inner classes, their constants read as properties) and a test's own object
## both serve.)
class_name SvCurve
extends RefCounted

## The TS interface Curve.
class Bend extends RefCounted:
	## Drop per px² across the screen.
	var kx: float
	## Drop per px² up and down the screen.
	var ky: float

	func _init(p_kx: float = 0.0, p_ky: float = 0.0) -> void:
		kx = p_kx
		ky = p_ky

static var FLAT_CURVE: Bend = Bend.new(0.0, 0.0)

## The TS interface CurveShape, duck-typed (see the header):
##   RADIUS_X: dome radius across the screen, in ground px.
##   RADIUS_Y: dome radius into the distance (up and down the screen), in ground px.

## The curve for a dome shape on a view of `view_w` × `view_h` logical px. `tilt` is how much a
## sinking ground point drops on screen (the cosine of the camera's elevation). `horizon_limit`
## (0..1) keeps the view's top corners short of the dome's horizon, where the ground would fold
## away: on a very tall screen the dome is made flatter along the screen rather than showing a
## strip with no ground.
static func curve_for(shape: Object, tilt: float, horizon_limit: float, view_w: float, view_h: float) -> Bend:
	var kx: float = tilt / (2.0 * shape.RADIUS_X)
	var ky: float = (2.0 * tilt) / shape.RADIUS_Y
	# The top corner (-viewW/2, -viewH/2) inverts while 1 - 4·ky·(viewH/2 + kx·(viewW/2)²) > 0.
	var reach: float = view_h / 2.0 + kx * ((view_w / 2.0) * (view_w / 2.0))
	if reach > 0.0:
		ky = JsMath.min(ky, horizon_limit / (4.0 * reach))
	return Bend.new(kx, ky)

static func is_flat(c: Bend) -> bool:
	return c.kx == 0.0 and c.ky == 0.0

## How much lower the curve shows a point drawn at (x, y) from the view's centre. Past the dome's
## horizon (y < -1/2ky, far above the view) the drop stops growing: the dome would fold those
## points back down into view, so they stay up there, out of sight, instead.
static func curve_drop(c: Bend, x: float, y: float) -> float:
	var v: float = JsMath.max(y, -1.0 / (2.0 * c.ky)) if c.ky > 0.0 else y
	return c.kx * x * x + c.ky * v * v

## The inverse: the flat stage's y (from the view's centre) that the curve shows at (x, shown_y),
## or NaN above the horizon (nothing there). The shader in `CurveFilter` computes the same.
static func unbend_y(c: Bend, x: float, shown_y: float) -> float:
	var t: float = shown_y - c.kx * x * x
	if c.ky == 0.0:
		return t
	# ky·y² + y - t = 0, the root on the near side of the horizon.
	var disc: float = 1.0 + 4.0 * c.ky * t
	if disc < 0.0:
		return NAN
	return (2.0 * t) / (1.0 + JsMath.sqrt(disc))

## How many px above the view's top edge the ground shown in its top corners comes from: the
## stage must be drawn (not culled) that far above the view while the curve is on. `lift` is how
## much the whole drawing is raised (the stage's `WorldCurve` raises it by the followed
## character's own drop, so he stays put).
static func curve_reach(c: Bend, view_w: float, view_h: float, lift: float = 0.0) -> float:
	if is_flat(c):
		return 0.0
	var top: float = unbend_y(c, view_w / 2.0, -view_h / 2.0 + lift)
	# Number.isFinite(top)
	return JsMath.max(0.0, ceilf(-top - view_h / 2.0)) if not is_inf(top) and not is_nan(top) else view_h

## What the world's effects ask of the curve (the stage's `WorldCurve`): how many px lower than on
## the flat stage the point (x, y) (world px) is shown, so a popup, a spark or a ring drawn at a
## point stays with what is shown there. Always 0 while the world is flat.
## (The TS interface CurvedGround: an implementer overrides `drop_at`; this base is the flat stage's.)
class CurvedGround extends RefCounted:
	func drop_at(_x: float, _y: float) -> float:
		return 0.0

	## Godot-only: the drop to look for something by that may lie off a side of `view` (world px): its own between the sides, that
	## of the nearer side beyond it, where it would come in. The dome's own grows with the square of the distance sideways: what
	## lies twenty tiles off, up a street to the right, it put below the view's middle (GLOBE), where he never is. (Up the
	## screen it is the dome's own: what is drawn in the view's top corners comes from above its top edge.)
	func drop_near(x: float, y: float, view: Depth.Rect) -> float:
		return drop_at(JsMath.max(view.x, JsMath.min(view.x + view.w, x)), y)

## The flat stage: nothing moves.
static var FLAT_GROUND: CurvedGround = CurvedGround.new()

## The TS interface Standing has no class here (duck-typed: an object that `has_method("stand")`):
## something upright drawn in the ground's layers, not as an entity (the flames of a walk's fire):
## while the world is curved the stage moves it out of the bent ground (`World.add_standing`) and
## calls `stand(ground)` at every frame to move it down by the drop at its feet (`ground` a
## `CurvedGround`); `stand(null)` once the world is flat again, back where it was.
