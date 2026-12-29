## Port of src/systems/greenZone/placement.ts
## The Green Zone's treats, laid in small groups like the rings of a Sonic level (`place_treats`, `treat_groups`), the
## shapes of those groups (`group_shape`, `group_turns`, `clear_turns`), and a random walkable spot near a point
## (`random_spot_near`, the cats', balls' and band's spawns).
##
## A TreatShape is a String: "row", "arc", "circle", "diamond", "s" (the shapes of TREAT.GROUPS) or "lone". A point
## `{x, y}` is an `SvProjection.Vec2`; a turn `{k, mirror}` a `Turn`; the S trails' `[x, y]` pairs are Vec2s too. The
## TS's closures inside `layGroups` share its locals: they are the methods of `Laying`, the locals they read its members
## (godot/CLAUDE.md, rule 7). A TS `null` result is `null` (a `Variant` return); every sort goes through `StableSort`
## with the TS comparator, every Math function through `JsMath` (`Math.min`/`max` are `minf`/`maxf` only in the hot
## loops of `edgeDistance` and the park's distances, where no NaN and no signed zero can reach them: squares, distances
## and tile coordinates).
class_name Placement
extends RefCounted

## A group laid: its shape and its points (the TS interface TreatGroup).
class TreatGroup extends RefCounted:
	var shape: String
	var points: Array[SvProjection.Vec2]

	func _init(p_shape: String, p_points: Array[SvProjection.Vec2]) -> void:
		shape = p_shape
		points = p_points

## One turn a group is tried at (`{ k, mirror }`): k x 45 degrees (grid space), and whether an S lies mirrored there.
class Turn extends RefCounted:
	var k: int
	var mirror: bool

	func _init(p_k: int, p_mirror: bool) -> void:
		k = p_k
		mirror = p_mirror

## The points of one group around (0, 0): `n` treats TREAT.GROUP_SPACING apart (an S trail
## TREAT.S_SPACING), turned by `angle` (radians, grid space); `mirror` lays an S the other way
## round (the other shapes are their own mirror images). Shapes lie on the ground, so a circle
## reads as a flat ring on screen and a square on the grid as a diamond.
## (An unknown shape gives an empty array, where the TS's switch falls through to undefined.)
static func group_shape(shape: String, n: int, angle: float, mirror: bool = false) -> Array[SvProjection.Vec2]:
	var s: float = Config.TREAT.GROUP_SPACING
	var cos_a: float = JsMath.cos(angle)
	var sin_a: float = JsMath.sin(angle)
	var out: Array[SvProjection.Vec2] = []
	match shape:
		"row":
			for k: int in n:
				out.append(_turn((k - (n - 1) / 2.0) * s, 0.0, cos_a, sin_a))
			return out
		"arc":
			# On a circle of ARC_RADIUS, neighbours one spacing apart, the middle of the arc at (0, 0).
			var r: float = Config.TREAT.ARC_RADIUS
			var step: float = 2.0 * JsMath.asin(JsMath.min(1.0, s / (2.0 * r)))
			for k: int in n:
				var a: float = (k - (n - 1) / 2.0) * step
				out.append(_turn(r * JsMath.cos(a) - r, r * JsMath.sin(a), cos_a, sin_a))
			return out
		"circle":
			# A lone treat has no chord. Dividing by sin(PI) would put it trillions
			# of tiles outside the map, at a different distance on each platform.
			if n <= 1:
				if n == 1:
					out.append(SvProjection.Vec2.new(0.0, 0.0))
				return out
			var r: float = s / (2.0 * JsMath.sin(PI / n))
			for k: int in n:
				out.append(_turn(r * JsMath.cos((2.0 * PI * k) / n), r * JsMath.sin((2.0 * PI * k) / n), cos_a, sin_a))
			return out
		"diamond":
			# The outline of a square (8), or its four corners round a middle treat (5).
			if n >= 8:
				var ring: Array[PackedFloat64Array] = [PackedFloat64Array([-1, -1]), PackedFloat64Array([0, -1]),
					PackedFloat64Array([1, -1]), PackedFloat64Array([1, 0]), PackedFloat64Array([1, 1]),
					PackedFloat64Array([0, 1]), PackedFloat64Array([-1, 1]), PackedFloat64Array([-1, 0])]
				for ab: PackedFloat64Array in ring:
					out.append(_turn(ab[0] * s, ab[1] * s, cos_a, sin_a))
				return out
			var c: float = s / JsMath.SQRT2
			var five: Array[PackedFloat64Array] = [PackedFloat64Array([0, 0]), PackedFloat64Array([-c, -c]),
				PackedFloat64Array([c, -c]), PackedFloat64Array([c, c]), PackedFloat64Array([-c, c])]
			for ab: PackedFloat64Array in five:
				out.append(_turn(ab[0], ab[1], cos_a, sin_a))
			return out
		"s":
			var step: float = Config.TREAT.S_SPACING
			for p: SvProjection.Vec2 in _s_trail(n):
				out.append(_turn(p.x * step, (-p.y if mirror else p.y) * step, cos_a, sin_a))
			return out
		"lone":
			out.append(SvProjection.Vec2.new(0.0, 0.0))
			return out
	return out

## groupShape's `turn`: (x, y) turned by the angle whose cosine and sine these are.
static func _turn(x: float, y: float, cos_a: float, sin_a: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x * cos_a - y * sin_a, x * sin_a + y * cos_a)

## The turns a group of this shape is tried at, in order from the drawn turn `k0`: k x 45 degrees
## (grid space), and whether an S lies mirrored there. On screen a step along the grid's diagonal
## (1, 1) runs straight up and is half as long as one across (0.9 tiles is only 10 px): a row that
## way would stack its bobbing bones into each other, so it never goes up the screen. An S is the
## other way round: it only ever stands upright on screen (turns 1 and 5), along the walk, where
## its swing across is doubled and its length halved, the proportions of the letter, and
## TREAT.S_SPACING keeps its bones apart. Laid along a grid axis it would lean like a lying S, and
## along the screen's horizontal it would be a shallow wave, squashed to half its height. Turned
## half round an S is the same S, so turn 5 lays its mirror image: both ways round show. Arcs,
## circles and the diamond of 5 can still stack two bones at some of these turns: `clear_turns`.
static func group_turns(shape: String, k0: float) -> Array[Turn]:
	var all: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
	var ks: Array[int]
	if shape == "diamond" or shape == "lone":
		ks = [0]  # square to the grid; nothing to turn
	elif shape == "row":
		ks = _turns_from(all.filter(func(k: int) -> bool: return k % 4 != 1), k0)
	elif shape == "s":
		ks = _turns_from([1, 5], k0)
	else:
		ks = _turns_from(all, k0)
	var out: Array[Turn] = []
	for k: int in ks:
		out.append(Turn.new(k, shape == "s" and k >= 4))
	return out

## groupTurns' `from`: every turn in `ks`, in the order they come round from k0 (a stable sort on
## `(((k - k0) % 8) + 8) % 8`).
static func _turns_from(ks: Array, k0: float) -> Array[int]:
	var items: Array[Dictionary] = []
	for k: int in ks:
		items.append({"k": k, "r": JsMath.rem(JsMath.rem(k - k0, 8.0) + 8.0, 8.0)})
	StableSort.sort(items, func(a: Dictionary, b: Dictionary) -> float: return float(a["r"]) - float(b["r"]))
	var out: Array[int] = []
	for it: Dictionary in items:
		out.append(int(it["k"]))
	return out

## The turns of `group_turns` where no two of a group of `n` treats are less than
## TREAT.MIN_SCREEN_GAP apart on screen, bones one above the other bobbing into each other. Rows
## and S trails keep every turn; an arc or a circle keeps those where none of its steps runs
## nearly up the screen (a circle of 7 has none: one of its 7 steps always does). A diamond may
## also lie an eighth round (a quarter turn lays the same diamond), and the diamond of 5, whose
## middle sits straight under a corner square to the grid, only lies that way: the five of a die,
## flat on the lawn.
static func clear_turns(shape: String, n: int, k0: float) -> Array[Turn]:
	var turns: Array[Turn] = []
	if shape == "diamond":
		for k: int in [0, 1]:
			turns.append(Turn.new(k, false))
	else:
		turns = group_turns(shape, k0)
	var out: Array[Turn] = []
	for t: Turn in turns:
		if _screen_gap(group_shape(shape, n, (t.k * PI) / 4.0, t.mirror)) >= Config.TREAT.MIN_SCREEN_GAP:
			out.append(t)
	return out

## The shortest distance on screen (px) between two of these points (grid space); INF for one.
static func _screen_gap(points: Array[SvProjection.Vec2]) -> float:
	var best: float = INF
	for a: int in points.size():
		for b: int in range(a + 1, points.size()):
			var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(points[b].x - points[a].x, points[b].y - points[a].y)
			best = JsMath.min(best, JsMath.hypot(d.x, d.y))
	return best

## The S trails worked out so far, by size (see `_s_trail`).
static var _s_trails: Dictionary[int, Array] = {}

## An S trail of `n` points along x, centred on (0, 0), each exactly 1 (one spacing) from the
## next: one wave of a sine, as steep as TREAT.S_SLOPE at its middle and at its ends, stretched so
## its end points land on the ends of the wave. Each step is a chord of the curve, like the arc's,
## so neighbours are exactly one spacing apart on the ground and evenly spread along it; and every
## size is the same S, only bigger. (The TS's `[x, y]` pairs are Vec2s; the closures are lambdas: none reassigns an
## outer variable.)
static func _s_trail(n: int) -> Array[SvProjection.Vec2]:
	if _s_trails.has(n):
		return _s_trails[n]
	# One wavelength of the wave, x from -1/2 to 1/2: y = a sin(2 pi x), its steepest slope tan(S_SLOPE).
	var a: float = JsMath.tan((Config.TREAT.S_SLOPE * PI) / 180.0) / (2.0 * PI)
	var wave: Callable = func(x: float) -> float: return a * JsMath.sin(2.0 * PI * x)
	# Halving: the x in [lo, hi] where `far(x)` turns true (it must only turn once).
	var halve: Callable = func(lo: float, hi: float, far: Callable) -> float:
		for k: int in 60:
			var mid: float = (lo + hi) / 2.0
			if far.call(mid):
				hi = mid
			else:
				lo = mid
		return (lo + hi) / 2.0
	# No steeper than 45 degrees, the distance from a point only grows as x moves on, and it is at
	# least the gap in x: the next point `c` ahead is within `c` in x.
	var ahead: Callable = func(x0: float, c: float) -> float:
		var far: Callable = func(x: float) -> bool:
			var wx: float = wave.call(x)
			var wx0: float = wave.call(x0)
			return JsMath.hypot(x - x0, wx - wx0) >= c
		return halve.call(x0, x0 + c, far)
	var half: int = floori(n / 2.0)
	# The points on one side of the middle for steps `c` long: from the middle itself (odd n), or
	# from the point c/2 off it, whose twin through the middle is `c` away (even n).
	var side: Callable = func(c: float) -> PackedFloat64Array:
		var xs: PackedFloat64Array = PackedFloat64Array()
		var x: float = 0.0
		if n % 2 == 0 and half > 0:
			var far: Callable = func(t: float) -> bool:
				var wt: float = wave.call(t)
				return JsMath.hypot(t, wt) >= c / 2.0
			x = halve.call(0.0, c / 2.0, far)
			xs.append(x)
		while xs.size() < half:
			x = ahead.call(x, c)
			xs.append(x)
		return xs
	# The step that puts the last point on the end of the wave, x = 1/2; then scaled so it is 1.
	var c: float = 1.0
	if half > 0:
		var reaches: Callable = func(t: float) -> bool:
			var xs: PackedFloat64Array = side.call(t)
			return xs[half - 1] >= 0.5
		c = halve.call(0.0, 1.0, reaches)
	var one: Array[SvProjection.Vec2] = []
	var xs_c: PackedFloat64Array = side.call(c)
	for x: float in xs_c:
		var wx: float = wave.call(x)
		one.append(SvProjection.Vec2.new(x / c, wx / c))
	# The wave is odd: the other side is this one turned half round (0, 0).
	var points: Array[SvProjection.Vec2] = []
	for k: int in range(one.size() - 1, -1, -1):
		points.append(SvProjection.Vec2.new(-one[k].x, -one[k].y))
	if n % 2 != 0:
		points.append(SvProjection.Vec2.new(0.0, 0.0))
	points.append_array(one)
	_s_trails[n] = points
	return points

## Where the treats are laid from, when not the map's own start and exit (a story walk: the stage
## is laid from where he stands, story/walk/forage.ts): `from`, the tile the ground must be
## reachable from; `ends`, the points no treat comes within TREAT.ROUTE_END_GAP of; `clear`, points
## no treat comes within `clear_radius` tiles of (the things a walk has him pick up). `clear` and `clear_radius` are
## optional in the TS: left out, they are an empty array and 0 (the TS's `?? []` and `?? 0`).
class TreatRoute extends RefCounted:
	var from: Level.TilePoint
	var ends: Array[SvProjection.Vec2]
	var clear: Array[SvProjection.Vec2] = []
	var clear_radius: float = 0.0

	func _init(p_from: Level.TilePoint, p_ends: Array[SvProjection.Vec2], p_clear: Array[SvProjection.Vec2] = [],
			p_clear_radius: float = 0.0) -> void:
		from = p_from
		ends = p_ends
		clear = p_clear
		clear_radius = p_clear_radius

## The Green Zone's route: the ground reachable from the map's start, the start and the exit kept clear.
static func _map_route(map: GameMap) -> TreatRoute:
	var ends: Array[SvProjection.Vec2] = [map.start, map.exit]
	return TreatRoute.new(map.start_tile, ends)

## Deterministic treat placement, like the rings of a Sonic level: `count` treats in small groups
## (TREAT.GROUPS) scattered over all the ground reachable from the start, lawns, gravel and lanes,
## so the dog meets a group, then open ground, then another group somewhere else: not a trail.
## `route`: laid from elsewhere than the map's start (a story stage); the Green Zone's by default (null).
## `settings` is a SpawnSettings' `treats` (`{"count": n}`).
static func place_treats(map: GameMap, settings: Dictionary, seed_value: float,
		route: TreatRoute = null) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for g: TreatGroup in treat_groups(map, settings, seed_value, route):
		out.append_array(g.points)
	return out

## The groups behind `place_treats`. Each group goes round a spot drawn among those farthest from
## every treat placed so far (within TREAT.CENTRE_SLACK of the farthest): the whole park is
## covered evenly, without lining the groups up on a lattice. A shape that does not fit there (a
## hedge, a trunk, the pond) is turned, shifted, then shrunk, down to one treat alone: the spot is
## never left empty. The last TREAT.LONE treats go alone into the widest gaps. Treats stay off
## water and props, clear of hedges and trunks, away from the start and the exit, and at least
## TREAT.GROUP_GAP from any other group.
##
## No group has two bones stacked up the screen (TREAT.MIN_SCREEN_GAP). The park is laid at the
## turns of `group_turns` (never a shape without a clear turn, a circle of 7), then a group that
## stacks two is turned where it lies, at its first turn of `clear_turns` that fits there. Turned
## as it is laid, it would move every spot drawn after it, and so the rest of the park: this way
## the rest stays where it was (a circle of 7 drawn is laid as a 6 at once, which does move the
## spots after it in some parks: not in the Green Zone's). A park where one has no room to turn
## (3 of seeds 1 to 40, not the Green Zone's) is laid again at the turns of `clear_turns` alone.
## (`route` null is the TS's default parameter, `mapRoute(map)`.)
static func treat_groups(map: GameMap, settings: Dictionary, seed_value: float, route: TreatRoute = null) -> Array[TreatGroup]:
	if route == null:
		route = _map_route(map)
	# At the clear turns alone no group stacks two bones: that park is never null.
	var groups: Variant = Laying.new().lay_groups(map, settings, seed_value, false, route)
	if groups == null:
		groups = Laying.new().lay_groups(map, settings, seed_value, true, route)
	var out: Array[TreatGroup] = []
	for g: LaidGroup in groups:
		out.append(TreatGroup.new(g.shape, g.points))
	return out

## A group as `lay_groups` lays it, with the spot and the turn drawn for it (to turn it again).
class LaidGroup extends TreatGroup:
	var at: SvProjection.Vec2
	var turn0: float

	func _init(p_shape: String, p_points: Array[SvProjection.Vec2], p_at: SvProjection.Vec2, p_turn0: float) -> void:
		super(p_shape, p_points)
		at = p_at
		turn0 = p_turn0

## The TS's `layGroups(map, settings, seed, clearOnly, route)` (`lay_groups`), its closures (`tile_ok`, `point_ok`,
## `far_from_groups`, `draw_kind`, `place_at`, `fit`) as methods and the locals they read as members, set in the
## TS's order.
class Laying extends RefCounted:
	var map: GameMap
	var route: TreatRoute
	var clear_only: bool
	var rng: Rng
	var dry: PackedByteArray = PackedByteArray()
	var c: float
	var end2: float
	var clear2: float
	## Every treat placed so far, flat (x, y, x, y...), for the distance to the other groups.
	var placed_xy: PackedFloat64Array = PackedFloat64Array()
	var gap2: float
	var rows: Array = []
	var total_weight: float
	var shifts: Array[SvProjection.Vec2] = []

	## The park of `treat_groups`, laid at the turns of `group_turns` (or, `p_clear_only`, of `clear_turns`);
	## null if a group with two bones stacked up the screen has no room to turn where it lies.
	func lay_groups(p_map: GameMap, settings: Dictionary, seed_value: float, p_clear_only: bool,
			p_route: TreatRoute) -> Variant:
		map = p_map
		route = p_route
		clear_only = p_clear_only
		rng = Rng.new(seed_value)
		var width: int = map.width
		var height: int = map.height
		var reach: PackedInt32Array = map.bfs(route.from.i, route.from.j)
		# Dry ground without a prop, that the dog can reach from the start; and the park's edge.
		dry.resize(width * height)
		var blocked: PackedByteArray = PackedByteArray()
		blocked.resize(width * height)
		for j: int in height:
			for i: int in width:
				var k: int = map.index(i, j)
				dry[k] = 1 if (map.is_walkable(i, j) and map.ground_at(i, j) != Tiles.Ground.WATER
					and map.prop_at(i, j) == null and reach[k] >= 0) else 0
				blocked[k] = 1 if map.is_blocked_tile(i, j) else 0
		c = Config.TREAT.CLEARANCE
		end2 = Config.TREAT.ROUTE_END_GAP * Config.TREAT.ROUTE_END_GAP
		clear2 = route.clear_radius * route.clear_radius

		var groups: Array[LaidGroup] = []
		gap2 = Config.TREAT.GROUP_GAP * Config.TREAT.GROUP_GAP

		# Candidate spots: every tile centre that could hold a treat, with its (squared) distance to
		# the nearest treat placed so far. The park's edge counts as a treat seen in a mirror
		# (TREAT.EDGE_WEIGHT times the distance to the hedge), or the farthest spots would all be
		# against the hedges.
		var sx: PackedFloat64Array = PackedFloat64Array()
		var sy: PackedFloat64Array = PackedFloat64Array()
		# Godot-only (speed): each tile's candidate (its index in sx and sy), -1 where none.
		var cand: PackedInt32Array = PackedInt32Array()
		cand.resize(width * height)
		cand.fill(-1)
		for j: int in height:
			for i: int in width:
				if not point_ok(i + 0.5, j + 0.5):
					continue
				cand[j * width + i] = sx.size()
				sx.append(i + 0.5)
				sy.append(j + 0.5)
		var edge: float = Config.TREAT.EDGE_WEIGHT
		var near2: PackedFloat64Array = PackedFloat64Array()
		near2.resize(sx.size())
		for k: int in sx.size():
			if edge > 0.0:
				var e: float = edge * Placement._edge_distance(blocked, width, height, sx[k], sy[k], Config.TREAT.EDGE_SCAN)
				near2[k] = e * e
			else:
				near2[k] = INF

		rows = []
		for g: Dictionary in Config.TREAT.GROUPS:
			if g["shape"] == "row":
				rows = g["sizes"]
				break
		total_weight = 0.0
		for g: Dictionary in Config.TREAT.GROUPS:
			total_weight = total_weight + float(g["weight"])
		shifts = [SvProjection.Vec2.new(0.0, 0.0)]
		for d: float in Config.TREAT.FIT_SHIFTS:
			for k: int in 8:
				shifts.append(SvProjection.Vec2.new(JsMath.cos((k * PI) / 4.0) * d, JsMath.sin((k * PI) / 4.0) * d))

		# settings.count
		var count: float = settings["count"]
		var total: float = 0.0
		var lone: float = JsMath.min(Config.TREAT.LONE, count)
		while total < count and sx.size() > 0:
			var best2: float = 0.0
			for g: float in near2:
				best2 = maxf(best2, g)
			if best2 < gap2:
				break  # the park is full
			# Groups first, then the last few treats alone, each into the widest gap left.
			var budget: float = count - lone - total
			var bar2: float = (JsMath.max(gap2, best2 * Config.TREAT.CENTRE_SLACK * Config.TREAT.CENTRE_SLACK)
				if budget > 0.0 else best2)
			var pool: Array[int] = []
			for k: int in sx.size():
				if near2[k] >= bar2:
					pool.append(k)
			var pick: int = rng.pick(pool)
			var at: SvProjection.Vec2 = SvProjection.Vec2.new(sx[pick], sy[pick])
			var group: LaidGroup
			if budget > 0.0:
				group = fit(at, budget)
			else:
				var alone: Array[SvProjection.Vec2] = [at]
				group = LaidGroup.new("lone", alone, at, 0.0)
			groups.append(group)
			total += group.points.size()
			# Godot-only (speed, the same values): a candidate's near2 is at most best2 (the largest of them, before
			# this group), and minf keeps it when the new distance is not below it: only the candidates nearer than
			# sqrt(best2) to a point can change, found by their tile (`cand`). With no finite bound, all of them.
			var reach_r: float = JsMath.sqrt(best2)
			for p: SvProjection.Vec2 in group.points:
				placed_xy.append(p.x)
				placed_xy.append(p.y)
				if is_inf(reach_r) or is_nan(reach_r) or reach_r > float(width + height):
					for k: int in sx.size():
						var dx: float = p.x - sx[k]
						var dy: float = p.y - sy[k]
						near2[k] = minf(near2[k], dx * dx + dy * dy)
					continue
				var i0: int = maxi(0, floori(p.x - reach_r) - 1)
				var i1: int = mini(width - 1, floori(p.x + reach_r) + 1)
				var j0: int = maxi(0, floori(p.y - reach_r) - 1)
				var j1: int = mini(height - 1, floori(p.y + reach_r) + 1)
				for j: int in range(j0, j1 + 1):
					for i: int in range(i0, i1 + 1):
						var k: int = cand[j * width + i]
						if k < 0:
							continue
						var dx: float = p.x - sx[k]
						var dy: float = p.y - sy[k]
						near2[k] = minf(near2[k], dx * dx + dy * dy)

		# Then a group with two bones stacked up the screen turns where it lies, clear of every other.
		for g: LaidGroup in groups:
			if Placement._screen_gap(g.points) >= Config.TREAT.MIN_SCREEN_GAP:
				continue
			var others: Array[SvProjection.Vec2] = []
			for h: LaidGroup in groups:
				if h != g:
					others.append_array(h.points)
			var clear: Callable = func(x: float, y: float) -> bool:
				for p: SvProjection.Vec2 in others:
					var dx: float = p.x - x
					var dy: float = p.y - y
					if not (dx * dx + dy * dy >= gap2):
						return false
				return true
			var points: Variant = place_at(g.shape, g.points.size(), g.at,
				Placement.clear_turns(g.shape, g.points.size(), g.turn0), clear)
			if points == null:
				return null
			g.points = points
		return groups

	func tile_ok(i: int, j: int) -> bool:
		return map.in_bounds(i, j) and dry[map.index(i, j)] == 1

	func point_ok(x: float, y: float) -> bool:
		for e: SvProjection.Vec2 in route.ends:
			var ex: float = x - e.x
			var ey: float = y - e.y
			if ex * ex + ey * ey < end2:
				return false
		for e: SvProjection.Vec2 in route.clear:
			var ex: float = x - e.x
			var ey: float = y - e.y
			if ex * ex + ey * ey < clear2:
				return false
		# The tile under it and the ground a clearance around it: never hanging over a pond or a bush.
		if not tile_ok(floori(x), floori(y)) or not tile_ok(floori(x + c), floori(y)):
			return false
		if not tile_ok(floori(x - c), floori(y)) or not tile_ok(floori(x), floori(y + c)):
			return false
		if not tile_ok(floori(x), floori(y - c)):
			return false
		return not map.circle_blocked(x, y, c)

	func far_from_groups(x: float, y: float) -> bool:
		var k: int = 0
		while k < placed_xy.size():
			var dx: float = placed_xy[k] - x
			var dy: float = placed_xy[k + 1] - y
			if dx * dx + dy * dy < gap2:
				return false
			k += 2
		return true

	func draw_kind() -> Dictionary:
		var w: float = rng.range(0.0, total_weight)
		for g: Dictionary in Config.TREAT.GROUPS:
			w -= float(g["weight"])
			if w < 0.0:
				return g
		return Config.TREAT.GROUPS[Config.TREAT.GROUPS.size() - 1]

	## A group's points round `at`: its first turn in `turns` where, at one of the shifts, every
	## treat is on open ground and `clear` of the other groups; null if none fits.
	func place_at(shape: String, n: int, at: SvProjection.Vec2, turns: Array[Turn], clear: Callable) -> Variant:
		for t: Turn in turns:
			var pts: Array[SvProjection.Vec2] = Placement.group_shape(shape, n, (t.k * PI) / 4.0, t.mirror)
			for shift: SvProjection.Vec2 in shifts:
				var dx: float = shift.x
				var dy: float = shift.y
				var every: bool = true
				for p: SvProjection.Vec2 in pts:
					if not (point_ok(at.x + p.x + dx, at.y + p.y + dy) and clear.call(at.x + p.x + dx, at.y + p.y + dy)):
						every = false
						break
				if every:
					var out: Array[SvProjection.Vec2] = []
					for p: SvProjection.Vec2 in pts:
						out.append(SvProjection.Vec2.new(at.x + p.x + dx, at.y + p.y + dy))
					return out
		return null

	func fit(at: SvProjection.Vec2, left: float) -> LaidGroup:
		var kind: Dictionary = draw_kind()
		var size: float = rng.pick(kind["sizes"])
		# The drawn shape at its size, then smaller; then a short row; then one treat alone.
		var tries: Array[Array] = []
		var desc: Callable = func(a: float, b: float) -> float: return b - a
		for n: float in StableSort.sort((kind["sizes"] as Array).duplicate(), desc):
			if n <= size and n <= left:
				tries.append([kind["shape"], n])
		if kind["shape"] != "row":
			for n: float in StableSort.sort(rows.duplicate(), desc):
				if n <= left:
					tries.append(["row", n])
		tries.append(["lone", 1.0])
		var turn0: float = rng.int_in(0, 7)
		for t: Array in tries:
			var shape: String = t[0]
			var n: int = int(t[1])
			# Never a row straight up the screen, where its bones would stack; an S only upright; never
			# a shape that stacks two bones at every turn (a circle of 7).
			var clear_ones: Array[Turn] = Placement.clear_turns(shape, n, turn0)
			if clear_ones.is_empty():
				continue
			var points: Variant = place_at(shape, n, at, clear_ones if clear_only else Placement.group_turns(shape, turn0),
				far_from_groups)
			if points != null:
				return LaidGroup.new(shape, points, at, turn0)
		# Not reached: the spot itself holds a treat and is far enough from every group.
		var alone: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(at.x, at.y)]
		return LaidGroup.new("lone", alone, at, turn0)

## Distance from (x, y) to the nearest blocked tile (hedge, forest, outside the map), up to `max_dist`.
static func _edge_distance(blocked: PackedByteArray, width: int, height: int, x: float, y: float, max_dist: float) -> float:
	var best2: float = max_dist * max_dist
	var r: int = ceili(max_dist)
	var ci: int = floori(x)
	var cj: int = floori(y)
	# Godot-only (speed, the same minimum): the TS's square of tiles walked ring by ring outward (k: the ring's
	# Chebyshev distance from (ci, cj)), stopping at the first ring none of whose tiles can be nearer than best2: a tile
	# k rings out is at least k - 1 tiles from (x, y) (x in [ci, ci + 1)) on one axis. A min does not depend on the
	# order of its terms.
	for k: int in range(0, r + 1):
		if k >= 2 and float((k - 1) * (k - 1)) >= best2:
			break
		for j: int in range(cj - k, cj + k + 1):
			var edge_row: bool = j == cj - k or j == cj + k
			var step: int = 1 if edge_row else 2 * k
			var i: int = ci - k
			while i <= ci + k:
				if not (i >= 0 and j >= 0 and i < width and j < height and blocked[j * width + i] == 0):
					var dx: float = x - maxf(i, minf(x, i + 1))
					var dy: float = y - maxf(j, minf(y, j + 1))
					best2 = minf(best2, dx * dx + dy * dy)
				if step == 0:
					break
				i += step
	return JsMath.sqrt(best2)

## Random walkable spot at a distance in [min_d, max_d] from (x, y), or null. `accept(i, j)` (a Callable returning a
## bool) may refuse a tile; an empty Callable (the default) accepts every one, the TS's `() => true`.
static func random_spot_near(map: GameMap, x: float, y: float, min_d: float, max_d: float, rng: Rng,
		accept: Callable = Callable()) -> SvProjection.Vec2:
	for attempt: int in 40:
		var a: float = rng.range(0.0, PI * 2.0)
		var d: float = rng.range(min_d, max_d)
		var px: float = x + JsMath.cos(a) * d
		var py: float = y + JsMath.sin(a) * d
		var i: int = floori(px)
		var j: int = floori(py)
		if not map.is_walkable(i, j) or not (accept.is_null() or accept.call(i, j)):
			continue
		if map.ground_at(i, j) == Tiles.Ground.WATER:
			continue
		return SvProjection.Vec2.new(i + 0.5, j + 0.5)
	return null
