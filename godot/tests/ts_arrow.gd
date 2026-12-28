class_name TsArrow
extends OffscreenArrow
## New, no TS twin: the walks' arrow at the place where the TS put it (its direction from the middle of the view, times the view's
## size, kept in), so that the walks and the drawings recorded from the TS are still compared with it, field by field. The game's
## own arrow stands elsewhere since 2026-12-28: the place of its edge nearest to the target (GoalPointer.goal_pointer, checked by
## test_goal_pointer.gd; drawn there: test_walk_markers.gd).


static func place(vx: float, vy: float, w: float, h: float, slit: Object, hud_bottom: float) -> GoalPointer.PointerPlace:
	const P := Config.STORY.GOAL_POINTER
	var p: GoalPointer.PointerPlace = GoalPointer.goal_pointer(vx, vy, w, h, slit, hud_bottom)
	if p.seen:
		return p
	var angle: float = JsMath.atan2(vy - h / 2, vx - w / 2)
	var lo: float = JsMath.max(P.LANDSCAPE_TOP, hud_bottom + P.SIZE + 2) if w > h else P.TOP
	var hi: float = h - (P.LANDSCAPE_BOTTOM_CLEAR if w > h else P.BOTTOM_CLEAR)
	if slit != null:
		lo = JsMath.max(lo, float(slit.get("top")) + P.SIZE)
		hi = JsMath.min(hi, float(slit.get("bottom")) - P.SIZE)
		if hi < lo:
			hi = float(slit.get("top")) + P.SIZE
			lo = hi
	return GoalPointer.PointerPlace.new(false, JsMath.round(JsMath.max(P.EDGE, JsMath.min(w - P.EDGE, w / 2 + JsMath.cos(angle) * w))),
		JsMath.round(JsMath.max(lo, JsMath.min(hi, h / 2 + JsMath.sin(angle) * h))), angle)


func point_at(s: SvProjection.Vec2, cam: Object, w: float, h: float, slit: Object, near: bool, top: float = 0.0,
		hud_bottom: float = 0.0) -> void:
	var cam_x: float = cam.get("x")
	var cam_y: float = cam.get("y")
	show_at(TsArrow.place(s.x - (cam_x - w / 2), s.y - (cam_y - h / 2), w, h, slit, hud_bottom), w, h, near, top, hud_bottom)
