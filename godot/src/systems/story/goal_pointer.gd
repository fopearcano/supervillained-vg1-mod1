## Port of src/systems/story/goalPointer.ts
## Where a walk's goal pointer goes (ui/hud/offscreen_arrow.gd draws it), in view px. Pure (tested
## in godot/tests/unit/test_goal_pointer.gd); the numbers are STORY.GOAL_POINTER.
##
## A target is seen when it is inside the view's play area (below the HUD, above the bottom edge)
## and, while the visor is down, inside its slit. Otherwise an arrow points at it from the view's
## edge, kept under the HUD, above the thumb buttons and inside the slit: from the place of that
## edge nearest to the target (Godot-only, 2026-12-28; the TS put it where the target's direction
## from the middle, times the view's size, fell: up to 96 px over or under who stood just off the
## side). The goal's name sits
## above a target in view, or beside the arrow on the side toward the middle of the screen; held
## sideways, never on the thumb buttons or the resting joystick in the bottom corners.
##
## (A module with no class: `class_name GoalPointer`, its functions static. The interfaces PointerSlit and PointerPlace
## are the inner classes `GoalPointer.PointerSlit` and `GoalPointer.PointerPlace`; captionCentre's `{ x, y }` is a new
## `SvProjection.Vec2`; the private `limits`' `{ visibleTop, top, bottomClear }` is the inner class `GoalPointer.Limits`
## (`visible_top`, `top`, `bottom_clear`). Renamed (GDScript names): `goalPointer`, `captionCentre` are `goal_pointer`,
## `caption_centre`, their parameter `hudBottom` is `hud_bottom`; the private `clamp` and `limits` are `_clamp` and
## `_limits`; captionCentre's locals `cos` and `sin` are `cos_a` and `sin_a` (global functions). goalPointer's `slit`
## is typed Object, null when none: a PointerSlit or anything with `top` and `bottom` (the walk hands the visor
## overlay's `VisorSlit.Slit`, as the TS interface is structural), read with `get`.)
class_name GoalPointer
extends RefCounted

const P := Config.STORY.GOAL_POINTER


static func _clamp(v: float, lo: float, hi: float) -> float:
	return JsMath.max(lo, JsMath.min(hi, v))


## The private `limits`' result.
class Limits extends RefCounted:
	var visible_top: float
	var top: float
	var bottom_clear: float

	func _init(p_visible_top: float = 0.0, p_top: float = 0.0, p_bottom_clear: float = 0.0) -> void:
		visible_top = p_visible_top
		top = p_top
		bottom_clear = p_bottom_clear


## The play area's limits for a `w` x `h` view: upright, under the HUD and above the thumb buttons
## (TOP, BOTTOM_CLEAR); held sideways (wider than tall) the HUD's band is short and the buttons sit
## in the bottom corners, so the LANDSCAPE_ limits, or under `hud_bottom` (the HUD's lowest line,
## px) when a long objective and a mode bar take the band lower. Upright `hud_bottom` is not read here (goal_pointer
## keeps the arrow under it).
static func _limits(w: float, h: float, hud_bottom: float) -> Limits:
	return (
		Limits.new(
			JsMath.max(P.LANDSCAPE_VISIBLE_TOP, hud_bottom + 4),
			JsMath.max(P.LANDSCAPE_TOP, hud_bottom + P.SIZE + 2),
			P.LANDSCAPE_BOTTOM_CLEAR,
		)
		if w > h
		else Limits.new(P.VISIBLE_TOP, P.TOP, P.BOTTOM_CLEAR)
	)


## The visor's slit: what lies above `top` or below `bottom` is under a band.
class PointerSlit extends RefCounted:
	var top: float
	var bottom: float

	func _init(p_top: float = 0.0, p_bottom: float = 0.0) -> void:
		top = p_top
		bottom = p_bottom


class PointerPlace extends RefCounted:
	## The target is in sight: no arrow.
	var seen: bool
	## The arrow's centre (whole px) and the direction it points in (radians, screen space).
	var x: float
	var y: float
	var angle: float

	func _init(p_seen: bool = false, p_x: float = 0.0, p_y: float = 0.0, p_angle: float = 0.0) -> void:
		seen = p_seen
		x = p_x
		y = p_y
		angle = p_angle


## The pointer for a target at (`vx`, `vy`) on a `w` x `h` view; `slit` while the visor is down
## (null otherwise); `hud_bottom` the HUD's lowest line. The arrow stands under it upright too (Godot-only, 2026-12-28), so that
## the name beside it, now at its height, does not lie under a fight's HEALTH bar; what is seen reads it sideways only.
static func goal_pointer(vx: float, vy: float, w: float, h: float, slit: Object,
		hud_bottom: float = 0.0) -> PointerPlace:
	var lim: Limits = GoalPointer._limits(w, h, hud_bottom)
	var off_view: bool = vx < 0 or vy < lim.visible_top or vx > w or vy > h - P.VISIBLE_BOTTOM
	var under_band: bool = slit != null and (vy < float(slit.get("top")) or vy > float(slit.get("bottom")))
	if not off_view and not under_band:
		return PointerPlace.new(true, vx, vy, 0.0)
	var lo: float = JsMath.max(lim.top, hud_bottom + P.SIZE + 2)
	var hi: float = h - lim.bottom_clear
	if slit != null:
		var slit_top: float = float(slit.get("top"))
		var slit_bottom: float = float(slit.get("bottom"))
		lo = JsMath.max(lo, slit_top + P.SIZE)
		hi = JsMath.min(h - lim.bottom_clear, slit_bottom - P.SIZE)
		if hi < lo:
			hi = slit_top + P.SIZE
			lo = hi
	var x: float = GoalPointer._clamp(vx, P.EDGE, w - P.EDGE)
	var y: float = GoalPointer._clamp(vy, lo, hi)
	return PointerPlace.new(false, JsMath.round(x), JsMath.round(y), JsMath.atan2(vy - y, vx - x))


## Godot-only: how much of a figure's `box` (view px) lies in the play area of a `w` x `h` view, from 0 to 1: below the HUD
## (`hud_bottom` as in goal_pointer) and inside the view's edges.
static func share_in_play(box: Depth.Rect, w: float, h: float, hud_bottom: float = 0.0) -> float:
	var iw: float = JsMath.min(box.x + box.w, w) - JsMath.max(box.x, 0)
	var ih: float = JsMath.min(box.y + box.h, h) - JsMath.max(box.y, GoalPointer._limits(w, h, hud_bottom).visible_top)
	return (iw * ih) / (box.w * box.h) if iw > 0 and ih > 0 else 0.0


## The centre of the goal's name (`tw` x `th` px) for pointer `p`: CAPTION_LIFT px above a target
## in sight, or one text height over the top of a tall one (`top`: px it stands above its ground
## point, an exit landmark) if that is higher, not above TOP (LANDSCAPE_TOP sideways, or under
## `hud_bottom`); beside the arrow otherwise; whole px, kept 4 px inside the view. Held sideways, a
## name that would sit in a bottom corner (the thumb buttons, the resting joystick) goes up over it.
static func caption_centre(p: PointerPlace, tw: float, th: float, w: float, h: float, top: float = 0.0,
		hud_bottom: float = 0.0) -> SvProjection.Vec2:
	var x: float = p.x
	var y: float = JsMath.max(GoalPointer._limits(w, h, hud_bottom).top, p.y - JsMath.max(P.CAPTION_LIFT, top + th))
	if not p.seen:
		var cos_a: float = JsMath.cos(p.angle)
		var sin_a: float = JsMath.sin(p.angle)
		var gap: float = P.SIZE + 3 + (absf(cos_a) * tw) / 2 + (absf(sin_a) * th) / 2
		x = p.x - cos_a * gap
		y = p.y - sin_a * gap
	x = GoalPointer._clamp(x, 4 + tw / 2, w - 4 - tw / 2)
	y = GoalPointer._clamp(y, 4 + th / 2, h - 4 - th / 2)
	if w > h:
		# The corners' tops (CORNER_H up from the bottom) and inner edges (CORNER_W in from the sides).
		var in_corner: bool = x - tw / 2 < P.LANDSCAPE_CORNER_W or x + tw / 2 > w - P.LANDSCAPE_CORNER_W
		var corner_top: float = h - P.LANDSCAPE_CORNER_H
		if in_corner and y + th / 2 > corner_top:
			y = JsMath.max(4 + th / 2, corner_top - 2 - th / 2)
			# Godot-only: on a phone's low view that is where the arrow is kept too, and a name of two lines lay over it: it
			# goes beside the arrow, toward the middle.
			if not p.seen and absf(x - p.x) < P.SIZE + tw / 2 - 1 and absf(y - p.y) < P.SIZE + th / 2 - 1:
				x = p.x + (P.SIZE + 3 + tw / 2) * (1.0 if p.x < w / 2 else -1.0)
	return SvProjection.Vec2.new(JsMath.round(x), JsMath.round(y))
