## Port of src/systems/greenZone/hideSpot.ts
## Where to hide the coming poop (the digestion warning ring of the Green Zone walk and the story's walks).
##
## (The TS module's function is the static `HideSpot.nearest_hide_spot`; its `{x, y}` is an `SvProjection.Vec2`, null
## when none.)
class_name HideSpot
extends RefCounted

## Where to hide the coming poop: the centre of the nearest tile, within `max_dist` tiles of
## (x, y), where a poop does little harm (a bush or tall grass: `poop_surface_at` is "low") and
## Zampanò can stand (walkable, joined to the exit). Null when he already stands on one, or when
## none is that near. Ties go to the first tile in row order.
static func nearest_hide_spot(map: GameMap, x: float, y: float, max_dist: float) -> SvProjection.Vec2:
	if map.poop_surface_at(x, y) == "low":
		return null
	var r: int = ceili(max_dist)
	var ci: int = floori(x)
	var cj: int = floori(y)
	var best: SvProjection.Vec2 = null
	var best_d: float = max_dist
	for j: int in range(cj - r, cj + r + 1):
		for i: int in range(ci - r, ci + r + 1):
			var cx: float = i + 0.5
			var cy: float = j + 0.5
			var d: float = JsMath.hypot(cx - x, cy - y)
			if d > best_d or (best != null and d == best_d):
				continue
			if not map.is_walkable(i, j) or map.exit_distance[map.index(i, j)] < 0:
				continue
			if map.poop_surface_at(cx, cy) != "low":
				continue
			best = SvProjection.Vec2.new(cx, cy)
			best_d = d
	return best
