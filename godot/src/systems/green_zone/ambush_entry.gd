## Port of src/systems/greenZone/ambushEntry.ts
## Where the band comes in from at NOW!: a spot on open ground, and a straight run in to Zampanò.
##
## (`class_name AmbushEntry`, the module's name: the TS file exports no class. A `Point` is an `SvProjection.Vec2`; an
## `Entry` is the inner class `AmbushEntry.Entry` (a Vec2 with `offscreen`), built where the TS spreads a point into a
## new object (`{ ...p, offscreen: true }`). The module's private `at` is `_at`; `halfW`, `halfH` are `half_w`, `half_h`.)
class_name AmbushEntry
extends RefCounted

## A band member's way in: where it starts, and whether that is outside the view.
class Entry extends SvProjection.Vec2:
	var offscreen: bool

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_offscreen: bool = false) -> void:
		super(p_x, p_y)
		offscreen = p_offscreen

## A band member's body radius for placement checks (an Actor moves as a 0.25 circle).
const BAND_BODY: float = 0.3

## Solid dry ground, the body clear of hedges, trees and water.
static func stands_at(map: GameMap, x: float, y: float, r: float = BAND_BODY) -> bool:
	var i: int = floori(x)
	var j: int = floori(y)
	return map.is_walkable(i, j) and map.ground_at(i, j) != Tiles.Ground.WATER and not map.circle_blocked(x, y, r)

## A straight run from a to b stays on dry, open ground all the way (actors go in straight lines).
static func clear_run(map: GameMap, a: SvProjection.Vec2, b: SvProjection.Vec2, r: float = Config.AMBUSH.RUN_BODY) -> bool:
	var d: float = JsMath.hypot(b.x - a.x, b.y - a.y)
	var steps: float = JsMath.max(1.0, ceilf(d / 0.25))
	# for (let k = 0; k <= steps; k++): a float counter, as the TS's (NaN steps: no step).
	var k: float = 0.0
	while k <= steps:
		var t: float = k / steps
		if not stands_at(map, a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, r):
			return false
		k += 1.0
	return true

## Where a band member starts its run at NOW!: just outside the view, in screen direction
## (`sx`, `sy`: x right, y down) from Zampanò, on open ground with a straight run in to him.
## The view is `half_w` x `half_h` logical px around him. Nearby angles are tried when the exact one
## is blocked (a hedge, the pond, the park's edge); failing all, the farthest clear spot inside the
## view on those lines (offscreen false); null if there is none at all. Pure (tests/ambush.test.ts).
static func offscreen_entry(map: GameMap, from: SvProjection.Vec2, sx: float, sy: float, half_w: float, half_h: float) -> Entry:
	var base: float = JsMath.atan2(sy, sx)
	var margin: float = Config.AMBUSH.ENTRY_MARGIN
	var inside: Entry = null
	var inside_d: float = 0.0
	for deg: float in Config.AMBUSH.ENTRY_ANGLES:
		var a: float = base + (deg * PI) / 180.0
		var ux: float = JsMath.cos(a)
		var uy: float = JsMath.sin(a)
		# The screen distance at which a point in this direction leaves the view, plus the margin.
		var edge: float = JsMath.min(half_w / absf(ux) if absf(ux) > 1e-6 else INF, half_h / absf(uy) if absf(uy) > 1e-6 else INF)
		for extra: float in Config.AMBUSH.ENTRY_STEPS:
			var p: SvProjection.Vec2 = _at(from, ux, uy, edge + margin + extra)
			if stands_at(map, p.x, p.y) and clear_run(map, p, from):
				return Entry.new(p.x, p.y, true)
		# Inside the view on this line: the farthest clear spot, for when nothing outside works.
		var d: float = edge
		while d >= Config.AMBUSH.ENTRY_MIN_PX:
			if d <= inside_d:
				break
			var p: SvProjection.Vec2 = _at(from, ux, uy, d)
			if stands_at(map, p.x, p.y) and clear_run(map, p, from):
				inside = Entry.new(p.x, p.y, false)
				inside_d = d
				break
			d -= 8.0
	return inside

static func _at(from: SvProjection.Vec2, ux: float, uy: float, d: float) -> SvProjection.Vec2:
	var g: SvProjection.Vec2 = SvProjection.screen_to_grid(ux * d, uy * d)
	return SvProjection.Vec2.new(from.x + g.x, from.y + g.y)
