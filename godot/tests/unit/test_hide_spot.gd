## Port of tests/hideSpot.test.ts
extends TestCase
## HideSpot.nearest_hide_spot (godot/src/systems/green_zone/hide_spot.gd): every it() of "where to hide the poop (the
## digestion warning ring)" as a test_* method, then the fixtures of scripts/godot/dump/hide_spot.dump.ts, computed by
## the TS over LEVEL_1 and compared exactly (only + - * /, floor, ceil and Math.hypot, which JsMath.hypot ports
## exactly, make them):
## - `hide_spot/spots`: nearestHideSpot at 312 points (the start, the exit, the TS test's spots, random points on and
##   round the map, near hiding tiles, on the half grid where tile centres tie, on hiding tiles, off the map) with 8 max
##   distances each, HIDE_SEARCH included;
## - `hide_spot/edges`: maxDist exactly the nearest hiding tile's distance (found), and the double just below (none).

## toBeCloseTo(x, 9): |got - x| < 10^-9 / 2.
const CLOSE_9: float = 5e-10

var _map: GameMap = null
var _low: Array[SvProjection.Vec2] = []

func _the_map() -> GameMap:
	if _map == null:
		_map = GameMap.new(Level.load_level(Levels.LEVEL_1))
		_low = _low_tiles(_map)
	return _map

## Every tile where the poop would hide, the slow way.
func _low_tiles(map: GameMap) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for j: int in map.height:
		for i: int in map.width:
			if (map.is_walkable(i, j) and map.exit_distance[map.index(i, j)] >= 0
					and map.poop_surface_at(i + 0.5, j + 0.5) == "low"):
				out.push_back(SvProjection.Vec2.new(i + 0.5, j + 0.5))
	return out

## `Math.min(...low.map((t) => Math.hypot(t.x - x, t.y - y)))`.
func _nearest(x: float, y: float) -> float:
	var best: float = INF
	for t: SvProjection.Vec2 in _low:
		best = JsMath.min(best, JsMath.hypot(t.x - x, t.y - y))
	return best

func test_is_the_nearest_bush_or_tall_grass_he_can_stand_on_within_the_search_radius() -> void:
	var map: GameMap = _the_map()
	check(_low.size() > 0, "hiding tiles exist")
	var found: int = 0
	# Along the walk: the start, and every tenth walkable tile of the park.
	var spots: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(map.start.x, map.start.y)]
	for j: int in range(0, map.height, 10):
		for i: int in range(0, map.width, 10):
			if map.is_walkable(i, j):
				spots.push_back(SvProjection.Vec2.new(i + 0.3, j + 0.7))
	for p: SvProjection.Vec2 in spots:
		if map.poop_surface_at(p.x, p.y) == "low":
			continue
		var s: SvProjection.Vec2 = HideSpot.nearest_hide_spot(map, p.x, p.y, Config.DIGESTION.HIDE_SEARCH)
		var nearest: float = _nearest(p.x, p.y)
		var at: String = "(%s, %s)" % [p.x, p.y]
		if nearest > Config.DIGESTION.HIDE_SEARCH:
			check(s == null, at + ": none that near")
			continue
		found += 1
		check(s != null, at + ": one found")
		if s == null:
			continue
		check_eq(map.poop_surface_at(s.x, s.y), "low", at)
		check_eq(map.is_walkable(floori(s.x), floori(s.y)), true, at)
		var got: float = JsMath.hypot(s.x - p.x, s.y - p.y)
		check(absf(got - nearest) < CLOSE_9, "%s: %s close to %s" % [at, got, nearest])
	check(found > 10, "found %d > 10" % found)

func test_is_none_when_he_already_stands_in_cover_or_none_is_near_enough() -> void:
	var map: GameMap = _the_map()
	var t: SvProjection.Vec2 = _low[0]
	check(HideSpot.nearest_hide_spot(map, t.x, t.y, Config.DIGESTION.HIDE_SEARCH) == null, "in cover: none")
	var p: SvProjection.Vec2 = SvProjection.Vec2.new(map.start.x, map.start.y)
	var nearest: float = _nearest(p.x, p.y)
	check(HideSpot.nearest_hide_spot(map, p.x, p.y, nearest - 0.01) == null, "just out of reach: none")
	check(HideSpot.nearest_hide_spot(map, p.x, p.y, nearest) != null, "at the nearest's distance: found")

# --- Not in the TS test: the fixtures --------------------------------------------------------------------------------

## Rows [x, y, maxDist, result (null or [x, y])] compared exactly; the count of rows failing (the first 10 printed).
func _check_rows(name: String, expected_rows: int) -> Array[int]:
	var map: GameMap = _the_map()
	var rows: Array = Fixtures.load(name)
	check_eq(rows.size(), expected_rows, name)
	var found: int = 0
	var bad: int = 0
	for k: int in rows.size():
		var row: Array = rows[k]
		var x: float = Fixtures.num(row[0])
		var y: float = Fixtures.num(row[1])
		var m: float = Fixtures.num(row[2])
		var s: SvProjection.Vec2 = HideSpot.nearest_hide_spot(map, x, y, m)
		var want: Variant = row[3]
		var ok: bool
		if want == null:
			ok = s == null
		else:
			var w: Array = want
			ok = (s != null and JsNumber.raw(s.x) == JsNumber.raw(Fixtures.num(w[0]))
					and JsNumber.raw(s.y) == JsNumber.raw(Fixtures.num(w[1])))
			found += 1
		if not ok:
			bad += 1
			if bad <= 10:
				check(false, "%s row %d: nearest_hide_spot(%s, %s, %s) gave %s, expected %s" % [name, k, x, y, m,
					"null" if s == null else "(%s, %s)" % [s.x, s.y], var_to_str(want)])
	check_eq(bad, 0, name + ": rows that differ")
	return [rows.size(), found]

func test_fixture_spots_over_level_1() -> void:
	var counts: Array[int] = _check_rows("hide_spot/spots", 312 * 8)
	check(counts[1] > 500, "spots found: %d" % counts[1])

func test_fixture_edges_at_the_nearest_distance_exactly() -> void:
	var counts: Array[int] = _check_rows("hide_spot/edges", 82)
	# Half the rows (maxDist exactly the nearest distance) find one; the other half (the double below) find none.
	check_eq(counts[1], 41)
