## Port of src/systems/story/visorSlit.ts
## The slit left between the two bands of the visor overlay (1.1's bucket, 2.1's great helm), in
## screen px. Pure (tested in godot/tests/unit/test_visor_slit.gd).
##
## The bands close in from the top and bottom edges toward his head, each in proportion to its
## distance from it, so together they cover `cover × visor` of the view (the old full-width bands'
## share). The slit always keeps the dog in view: from `above` px over his feet (his head and what
## is on it) down to `below` px under them, whatever the view's height and wherever he is in it.
##
## (A module with no class: `class_name VisorSlit`, its functions static. The type VisorStyle is a String, "bucket" or
## "helmet"; the interfaces SlitShape and Slit are the inner classes `VisorSlit.SlitShape` and `VisorSlit.Slit`.
## Renamed (GDScript names): `visorSlit` is the static `VisorSlit.visor_slit`, its parameters `viewH`, `playerY`, `max`
## are `view_h`, `player_y`, `max_visor` (`max` is a global function); the module's private `clamp` is `_clamp`. The
## default `out` (a fresh `{ top: 0, bottom: 0 }`) is a null argument.)
class_name VisorSlit
extends RefCounted

## (VisorStyle: what has slid over his eyes: 1.1's sand bucket or 2.1's great helm, "bucket" or "helmet".)

## The TS interface SlitShape.
class SlitShape extends RefCounted:
	## Share of the view the two bands cover together per unit of visor (0.5 + 0.41 before).
	var cover: float
	## Px above his feet the bands close toward (his head, inside the bucket).
	var focus: float
	## Px above his feet that always stay in view (the dog and the gear on his head, a margin).
	var above: float
	## Px below his feet that always stay in view (his shadow, a margin).
	var below: float

	func _init(p_cover: float = 0.0, p_focus: float = 0.0, p_above: float = 0.0, p_below: float = 0.0) -> void:
		cover = p_cover
		focus = p_focus
		above = p_above
		below = p_below


## The TS interface Slit.
class Slit extends RefCounted:
	## Lower edge of the top band (0 = no top band).
	var top: float
	## Upper edge of the bottom band (viewH = no bottom band).
	var bottom: float

	func _init(p_top: float = 0.0, p_bottom: float = 0.0) -> void:
		top = p_top
		bottom = p_bottom


static func _clamp(v: float, lo: float, hi: float) -> float:
	return JsMath.max(lo, JsMath.min(hi, v))


## `view_h`: the view's height; `player_y`: his feet on the screen (may lie outside the view);
## `visor` in 0..`max_visor` (more is taken as `max_visor`). Writes into `out` when given (no allocation).
static func visor_slit(view_h: float, player_y: float, visor: float, max_visor: float, shape: SlitShape,
		out: Slit = null) -> Slit:
	if out == null:
		out = Slit.new(0.0, 0.0)
	var v: float = VisorSlit._clamp(visor, 0.0, max_visor)
	if v <= 0.0 or view_h <= 0.0:
		out.top = 0.0
		out.bottom = JsMath.max(0.0, view_h)
		return out
	var t: float = VisorSlit._clamp(v * shape.cover, 0.0, 1.0)
	var focus: float = VisorSlit._clamp(player_y - shape.focus, 0.0, view_h)
	# Never over him: the bands stop where the protected strip begins.
	var top: float = JsMath.min(focus * t, player_y - shape.above)
	var bottom: float = JsMath.max(view_h - (view_h - focus) * t, player_y + shape.below)
	top = VisorSlit._clamp(floorf(top), 0.0, view_h)
	bottom = VisorSlit._clamp(ceilf(bottom), top, view_h)
	out.top = top
	out.bottom = bottom
	return out
