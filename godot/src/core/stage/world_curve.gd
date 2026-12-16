## Port of src/core/stage/worldCurve.ts
## The curved world on one stage (OPTIONS > WORLD; the math is core/math/curve.gd). World.render
## drives it at every frame:
## - `begin`: the dome for this view, centred on the middle of the screen and raised by the
##   followed character's own drop, so he stays exactly where the flat stage puts him; returns how
##   far above the view the ground must be drawn (it is pulled down into view);
## - the entities (upright, crisp) are moved down by `drop_at` their feet, the effects by `drop_at`
##   their point (popups, particles, labels: `CurvedGround`);
## - `bend`: the ground layer (tiles and decals) gets the `CurveFilter`.
## While the world is flat nothing is set, drawn or moved: the stage renders as it always did.
## Only the drawing changes; the game (positions, collisions, culling of logic) stays flat.
##
## Godot: extends SvCurve.CurvedGround (the TS `implements CurvedGround`). `shape` is a Callable returning the dome's
## shape (any object with RADIUS_X and RADIUS_Y: Game.world_curve's value) or null for flat. The TS's filter area (a
## PIXI Rectangle reused every frame) is `_area`, a Depth.Rect; `bend`'s `centre` is the view's middle in the ground's
## own px (world px; the TS's on screen: see CurveFilter). The getters `on` and `wanted` are read-only properties.
class_name WorldCurve
extends SvCurve.CurvedGround

var _curve: SvCurve.Bend = SvCurve.FLAT_CURVE
## The dome's centre (the middle of the view), world px.
var _cx: float = 0.0
var _cy: float = 0.0
## The followed character's own drop, taken off everything.
var _lift: float = 0.0
var _filter: CurveFilter = null
## The ground layer's filter area (its local px = world px), reused every frame.
var _area: Depth.Rect = Depth.Rect.new()
## The dome to draw (read every frame: OPTIONS can change it); its result null when flat.
var _shape: Callable


## `shape`: the dome to draw (read every frame: OPTIONS can change it), null when flat.
func _init(shape: Callable) -> void:
	_shape = shape

## Curved at the last frame.
var on: bool:
	get:
		return not SvCurve.is_flat(_curve)

## Curved from now on (the option; before any frame).
var wanted: bool:
	get:
		return _shape.call() != null

## The dome for `view` (world px), holding the ground point `anchor` (world px: the followed
## character's feet) still. Returns how far above the view the ground must be drawn (0 flat).
func begin(view: Depth.Rect, anchor: SvProjection.Vec2) -> float:
	var shape: Variant = _shape.call()
	_curve = SvCurve.curve_for(shape, Config.WORLD_CURVE.TILT, Config.WORLD_CURVE.HORIZON_LIMIT, view.w, view.h) \
		if shape != null else SvCurve.FLAT_CURVE
	_cx = view.x + view.w / 2.0
	_cy = view.y + view.h / 2.0
	_lift = 0.0
	if SvCurve.is_flat(_curve):
		return 0.0
	_lift = SvCurve.curve_drop(_curve, anchor.x - _cx, anchor.y - _cy)
	return SvCurve.curve_reach(_curve, view.w, view.h, _lift)

func drop_at(x: float, y: float) -> float:
	if SvCurve.is_flat(_curve):
		return 0.0
	return SvCurve.curve_drop(_curve, x - _cx, y - _cy) - _lift

## Bends `ground` (its local px are world px) for `view`, pulling the ground from `reach` px
## above it; `centre` is the view's middle (the ground's px; the TS's on screen, logical px). Flat: takes the filter off.
func bend(ground: Node2D, view: Depth.Rect, reach: float, centre: SvProjection.Vec2) -> void:
	if SvCurve.is_flat(_curve):
		if _filter != null and _filter.is_set():
			_filter.remove_from(ground)
		return
	if _filter == null:
		_filter = CurveFilter.new()
	var f: CurveFilter = _filter
	f.set_dome(centre.x, centre.y, _curve.kx, _curve.ky, _lift)
	_area.x = view.x
	_area.y = view.y - reach
	_area.w = view.w
	_area.h = view.h + reach
	f.set_area(_area)
	if not f.is_on(ground):
		f.apply_to(ground)

func destroy() -> void:
	if _filter != null:
		_filter.destroy()
	_filter = null
