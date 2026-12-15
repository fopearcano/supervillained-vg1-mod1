## Port of src/core/math/keptPlace.ts
## Where a popup kept in view goes held sideways (entities/effects/popups.gd, `keep` with
## `keep_clear`), pure (tested in godot/tests/unit/test_kept_place.gd). Upright the popups keep their own clamp.
##
## A popup's origin is its bottom-centre (x, y) and it is `w` x `h`. It stays inside `area` (its
## sides, its top: the HUD's band above it, its bottom) and out of the `avoid` rects (the thumbs'
## corners, a HUD box) and of the kept popups already placed this step (`placed`, oldest first):
## two lines clamped to the same place must not print over each other. Where it would cross one, it goes to
## the nearest free place: its own x or just beside a rect, its own y or just above or below a
## rect, or the area's top. A move up or down costs half a move sideways: a voice stays on the side
## it comes from. With no free place it stays where the area puts it.
class_name KeptPlace
extends RefCounted

## Room kept between two boxes (px): their outline and glow, and one clear pixel.
const KEPT_GAP: float = 3.0

static func _overlaps(x: float, y: float, w: float, h: float, r: Depth.Rect, gap: float) -> bool:
	return x - w / 2.0 < r.x + r.w + gap and x + w / 2.0 > r.x - gap and y - h < r.y + r.h + gap and y > r.y - gap

## The TS's local `free`: no rect of `rects` overlaps the popup at (cx, cy).
static func _free(cx: float, cy: float, w: float, h: float, rects: Array[Depth.Rect], gap: float) -> bool:
	for r: Depth.Rect in rects:
		if _overlaps(cx, cy, w, h, r, gap):
			return false
	return true

static func kept_place(x: float, y: float, w: float, h: float, area: Depth.Rect, avoid: Array[Depth.Rect],
		placed: Array[Depth.Rect], gap: float = KEPT_GAP) -> SvProjection.Vec2:
	# Inside the sides (centred when wider than the area), below the top and above the bottom.
	var half: float = w / 2.0
	var wide: bool = w >= area.w
	var x0: float = area.x + area.w / 2.0 if wide else JsMath.min(JsMath.max(x, area.x + half), area.x + area.w - half)
	var y0: float = JsMath.min(JsMath.max(y, area.y + h), area.y + area.h)
	var rects: Array[Depth.Rect] = []
	rects.append_array(avoid)
	rects.append_array(placed)
	if _free(x0, y0, w, h, rects, gap):
		return SvProjection.Vec2.new(x0, y0)
	var xs: PackedFloat64Array = PackedFloat64Array([x0])
	var ys: PackedFloat64Array = PackedFloat64Array([y0, area.y + h])
	for r: Depth.Rect in rects:
		if not wide:
			xs.append(r.x - gap - half)
			xs.append(r.x + r.w + gap + half)
		ys.append(r.y - gap)
		ys.append(r.y + r.h + gap + h)
	var best: SvProjection.Vec2 = null
	var cost: float = INF
	for cx: float in xs:
		if not wide and (cx - half < area.x or cx + half > area.x + area.w):
			continue
		for cy: float in ys:
			if cy - h < area.y or cy > area.y + area.h:
				continue
			var c: float = 2.0 * absf(cx - x0) + absf(cy - y0)
			if c < cost and _free(cx, cy, w, h, rects, gap):
				best = SvProjection.Vec2.new(cx, cy)
				cost = c
	return best if best != null else SvProjection.Vec2.new(x0, y0)
