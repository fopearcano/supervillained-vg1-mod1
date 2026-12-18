## Port of src/systems/world/map.ts
## Runtime map: ground, props, collision queries and the per-tile pollution ("dirt") field that
## drives zone health.
## The TS typed arrays are packed arrays (Godot's copy-on-write values: read them through the map, never keep one
## across a change); the `changed` Set is a Dictionary of tile index -> true, the `fresh` Map a Dictionary (both keep
## the insertion order, as JS does).
class_name GameMap
extends RefCounted

class MapProp extends RefCounted:
	var id: int
	## A PropKind (Tiles).
	var kind: String
	var i: int
	var j: int
	## Grid-space center of the tile.
	var x: float
	var y: float
	var info: Tiles.PropInfo

	func _init(p_id: int, p_kind: String, p_i: int, p_j: int, p_x: float, p_y: float, p_info: Tiles.PropInfo) -> void:
		id = p_id
		kind = p_kind
		i = p_i
		j = p_j
		x = p_x
		y = p_y
		info = p_info

class MoveResult extends RefCounted:
	var x: float
	var y: float
	var blocked: bool

	func _init(p_x: float, p_y: float, p_blocked: bool) -> void:
		x = p_x
		y = p_y
		blocked = p_blocked

## What pushOutOfProps gives: `{ x, y, moved }`.
class PushResult extends RefCounted:
	var x: float
	var y: float
	var moved: bool

	func _init(p_x: float, p_y: float, p_moved: bool) -> void:
		x = p_x
		y = p_y
		moved = p_moved

var width: int
var height: int
var ground: PackedByteArray
var props: Array[MapProp] = []
## Tile index -> prop index, or -1.
var prop_index: PackedInt32Array
## Pollution per tile, 0 (clean) .. 1 (fully polluted).
var dirt: PackedFloat32Array
## 1 if the tile counts towards zone health.
var playable: PackedByteArray
var playable_count: int = 0
var clean_count: int = 0
## Tiles whose dirt changed since the renderer last looked (tile indices).
var changed: Dictionary[int, bool] = {}
## Tiles showing the "re-greened" highlight: tile index -> remaining seconds.
var fresh: Dictionary[int, float] = {}
## Steps (4-connected) from each tile to the exit; -1 if unreachable.
var exit_distance: PackedInt32Array
var start: SvProjection.Vec2
var exit: SvProjection.Vec2
var start_tile: Level.TilePoint
var exit_tile: Level.TilePoint

func _init(level: Level.LevelData) -> void:
	width = level.width
	height = level.height
	ground = level.ground.duplicate()
	var n: int = width * height
	prop_index = PackedInt32Array()
	prop_index.resize(n)
	prop_index.fill(-1)
	dirt = PackedFloat32Array()
	dirt.resize(n)
	dirt.fill(0.0)
	playable = PackedByteArray()
	playable.resize(n)
	playable.fill(0)
	for id: int in level.props.size():
		var p: Level.PropPlacement = level.props[id]
		var prop: MapProp = MapProp.new(id, p.kind, p.i, p.j, p.i + 0.5, p.j + 0.5, Tiles.PROP_INFO[p.kind])
		props.append(prop)
		prop_index[p.j * width + p.i] = id
	for k: int in n:
		var g: int = ground[k]
		var pi: int = prop_index[k]
		var solid_prop: bool = pi >= 0 and props[pi].info.solid
		if Tiles.is_ground_walkable(g) and g != Tiles.Ground.WATER and not solid_prop:
			playable[k] = 1
			playable_count += 1
	clean_count = playable_count
	start_tile = level.start.copy()
	exit_tile = level.exit.copy()
	start = SvProjection.Vec2.new(level.start.i + 0.5, level.start.j + 0.5)
	exit = SvProjection.Vec2.new(level.exit.i + 0.5, level.exit.j + 0.5)
	exit_distance = bfs(level.exit.i, level.exit.j)

func in_bounds(i: int, j: int) -> bool:
	return i >= 0 and j >= 0 and i < width and j < height

func index(i: int, j: int) -> int:
	return j * width + i

func ground_at(i: int, j: int) -> int:
	if not in_bounds(i, j):
		return Tiles.Ground.VOID
	return ground[j * width + i]

func prop_at(i: int, j: int) -> MapProp:
	if not in_bounds(i, j):
		return null
	var pi: int = prop_index[j * width + i]
	return props[pi] if pi >= 0 else null

## Ground blocks movement (forest border, void, outside the map).
func is_blocked_tile(i: int, j: int) -> bool:
	return not Tiles.is_ground_walkable(ground_at(i, j))

## A character can stand on the tile center.
func is_walkable(i: int, j: int) -> bool:
	if is_blocked_tile(i, j):
		return false
	var p: MapProp = prop_at(i, j)
	return not (p != null and p.info.solid)

## True if a circle overlaps a blocked tile square or a solid prop.
func circle_blocked(x: float, y: float, r: float) -> bool:
	var i0: int = floori(x - r - 1)
	var i1: int = floori(x + r + 1)
	var j0: int = floori(y - r - 1)
	var j1: int = floori(y + r + 1)
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			# Godot-only (speed, the same test): is_blocked_tile(i, j) written out (ground_at: VOID outside the map).
			var inside: bool = i >= 0 and j >= 0 and i < width and j < height
			var g: int = ground[j * width + i] if inside else Tiles.Ground.VOID
			if g == Tiles.Ground.VOID or g == Tiles.Ground.FOREST or g == Tiles.Ground.DEEP or g == Tiles.Ground.WALL:
				var cx: float = JsMath.max(i, JsMath.min(x, i + 1))
				var cy: float = JsMath.max(j, JsMath.min(y, j + 1))
				var dx: float = x - cx
				var dy: float = y - cy
				if dx * dx + dy * dy < r * r:
					return true
			else:
				var p: MapProp = prop_at(i, j)
				if p != null and p.info.solid:
					var rr: float = r + p.info.radius
					var dx: float = x - p.x
					var dy: float = y - p.y
					if dx * dx + dy * dy < rr * rr:
						return true
	return false

## A circle of radius r can go straight from (x0, y0) to (x1, y1): clear at every `step` tiles
## along the way (the start itself is not checked).
func line_clear(x0: float, y0: float, x1: float, y1: float, r: float, step: float = 0.25) -> bool:
	var n: int = maxi(1, ceili(JsMath.hypot(x1 - x0, y1 - y0) / step))
	for k: int in range(1, n + 1):
		var t: float = float(k) / float(n)
		if circle_blocked(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r):
			return false
	return true

## Moves a circle by (dx, dy) with sliding: blocked tile squares stop the motion per axis and
## solid props (trunks, poles) push the circle out radially so it slides around them.
func move_circle(x: float, y: float, dx: float, dy: float, r: float) -> MoveResult:
	var blocked: bool = false
	var nx: float = x + dx
	var ny: float = y + dy
	# Radial push-out from solid props first (smooth sliding around round obstacles).
	var pushed: PushResult = _push_out_of_props(nx, ny, r)
	if not circle_blocked(pushed.x, pushed.y, r):
		return MoveResult.new(pushed.x, pushed.y, pushed.moved)
	# Fall back to per-axis movement against tile squares.
	nx = x + dx
	if circle_blocked(nx, y, r):
		nx = x
		blocked = true
	ny = y + dy
	if circle_blocked(nx, ny, r):
		ny = y
		blocked = true
	return MoveResult.new(nx, ny, blocked)

## Moves the player's circle by (dx, dy), then pushes it out of what it overlaps along the
## contact normal: away from the closest point of each blocked tile square (so a corner that
## juts out is rounded instead of stopping him dead, and a flat wall keeps the motion along it)
## and radially out of solid props. Up to PLAYER.COLLISION_PASSES passes, until one moves
## nothing. A circle still inside something (its centre in a square, or wedged between
## obstacles) falls back to moveCircle. Scripted characters keep moveCircle, so their
## choreographed paths do not change.
func slide_circle(x: float, y: float, dx: float, dy: float, r: float) -> MoveResult:
	var pt: SvProjection.Vec2 = SvProjection.Vec2.new(x + dx, y + dy)
	var blocked: bool = false
	var pass_n: float = 0.0
	while pass_n < Config.PLAYER.COLLISION_PASSES:
		var moved: bool = false
		var i0: int = floori(pt.x - r - 1)
		var i1: int = floori(pt.x + r + 1)
		var j0: int = floori(pt.y - r - 1)
		var j1: int = floori(pt.y + r + 1)
		for j: int in range(j0, j1 + 1):
			for i: int in range(i0, i1 + 1):
				if is_blocked_tile(i, j):
					var cx: float = JsMath.max(i, JsMath.min(pt.x, i + 1))
					var cy: float = JsMath.max(j, JsMath.min(pt.y, j + 1))
					# Beyond a side that faces another blocked square: that neighbour is at least as close
					# and pushes along the wall's true normal (no sideways bump where two squares meet).
					if cx != pt.x and is_blocked_tile(i - 1 if cx == i else i + 1, j):
						continue
					if cy != pt.y and is_blocked_tile(i, j - 1 if cy == j else j + 1):
						continue
					var ex: float = pt.x - cx
					var ey: float = pt.y - cy
					var d2: float = ex * ex + ey * ey
					# d = 0: the centre is inside the square; no normal to push along (the fallback's case).
					if d2 > 0 and d2 < r * r:
						var d: float = JsMath.sqrt(d2)
						pt.x = cx + (ex / d) * (r + 1e-4)
						pt.y = cy + (ey / d) * (r + 1e-4)
						moved = true
				else:
					var p: MapProp = prop_at(i, j)
					if p != null and p.info.solid and _push_out_of_prop(p, pt, r):
						moved = true
		if not moved:
			break
		blocked = true
		pass_n += 1.0
	if circle_blocked(pt.x, pt.y, r):
		return move_circle(x, y, dx, dy, r)
	return MoveResult.new(pt.x, pt.y, blocked)

func _push_out_of_props(x: float, y: float, r: float) -> PushResult:
	var moved: bool = false
	var pt: SvProjection.Vec2 = SvProjection.Vec2.new(x, y)
	var i0: int = floori(x - r - 1)
	var i1: int = floori(x + r + 1)
	var j0: int = floori(y - r - 1)
	var j1: int = floori(y + r + 1)
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var p: MapProp = prop_at(i, j)
			if p != null and p.info.solid and _push_out_of_prop(p, pt, r):
				moved = true
	return PushResult.new(pt.x, pt.y, moved)

## How bad a poop is at a position: bushes/tall grass = low, path = heavy, grass = medium.
## A PoopSurface: 'low' | 'medium' | 'heavy'.
func poop_surface_at(x: float, y: float) -> String:
	var i: int = floori(x)
	var j: int = floori(y)
	var p: MapProp = prop_at(i, j)
	if p != null and p.kind == "bush":
		return "low"
	var g: int = ground_at(i, j)
	if g == Tiles.Ground.TALL_GRASS:
		return "low"
	if g == Tiles.Ground.PATH:
		return "heavy"
	return "medium"

## `{ radius, strength }`: the config's own Dictionary (Config.POOP), not a copy.
func poop_footprint(surface: String) -> Dictionary:
	return Config.POOP.LOW if surface == "low" else (Config.POOP.HEAVY if surface == "heavy" else Config.POOP.MEDIUM)

func is_water_at(x: float, y: float) -> bool:
	return ground_at(floori(x), floori(y)) == Tiles.Ground.WATER

## Nearest prop matching the predicate within maxDist (center to position). `pred` takes a MapProp.
func nearest_prop(x: float, y: float, max_dist: float, pred: Callable) -> MapProp:
	var best: MapProp = null
	var best_d: float = max_dist
	var r: int = ceili(max_dist) + 1
	var ci: int = floori(x)
	var cj: int = floori(y)
	for j: int in range(cj - r, cj + r + 1):
		for i: int in range(ci - r, ci + r + 1):
			var p: MapProp = prop_at(i, j)
			if p == null or not pred.call(p):
				continue
			var d: float = JsMath.hypot(p.x - x, p.y - y) - p.info.radius
			if d <= best_d:
				best_d = d
				best = p
	return best

## Stamps pollution around (cx, cy). Dirt never decreases here (max blend).
## Returns the number of tiles that went from clean to polluted.
func stamp_dirt(cx: float, cy: float, radius: float, strength: float) -> int:
	var acc: Dictionary = {"newly_polluted": 0}
	for_tiles_in_radius(cx, cy, radius, func(k: int, d: float, _i: int, _j: int) -> void:
		if playable[k] == 0:
			return
		var t: float = d / radius
		var amount: float = strength * (1.0 - 0.55 * t * t)
		var old: float = dirt[k]
		if amount <= old:
			return
		dirt[k] = amount
		changed[k] = true
		if old < Config.POLLUTION.CLEAN_THRESHOLD and amount >= Config.POLLUTION.CLEAN_THRESHOLD:
			clean_count -= 1
			acc["newly_polluted"] += 1
	)
	return acc["newly_polluted"]

## Cleans and re-greens every tile within the radius.
## Returns the number of tiles that went from polluted to clean.
func clean(cx: float, cy: float, radius: float) -> int:
	var acc: Dictionary = {"cleaned": 0}
	for_tiles_in_radius(cx, cy, radius, func(k: int, _d: float, _i: int, _j: int) -> void:
		if playable[k] == 0:
			return
		var old: float = dirt[k]
		if old > 0:
			if old >= Config.POLLUTION.CLEAN_THRESHOLD:
				clean_count += 1
				acc["cleaned"] += 1
			dirt[k] = 0.0
			changed[k] = true
		fresh[k] = Config.POLLUTION.FRESH_TIME
		changed[k] = true
	)
	return acc["cleaned"]

## Fraction of playable tiles that are clean (0..1).
func health() -> float:
	return float(clean_count) / float(playable_count) if playable_count > 0 else 1.0

func dirt_at(x: float, y: float) -> float:
	var i: int = floori(x)
	var j: int = floori(y)
	return dirt[index(i, j)] if in_bounds(i, j) else 0.0

## Advances visual timers (fresh highlight).
func update(dt: float) -> void:
	for k: int in fresh.keys():
		var t: float = fresh[k]
		var nt: float = t - dt
		if nt <= 0:
			fresh.erase(k)
		else:
			fresh[k] = nt
		changed[k] = true

## Calls `fn(k, d, i, j)` (it takes all four) for every tile whose centre is within the radius.
func for_tiles_in_radius(cx: float, cy: float, radius: float, fn: Callable) -> void:
	var i0: int = maxi(0, floori(cx - radius))
	var i1: int = mini(width - 1, floori(cx + radius))
	var j0: int = maxi(0, floori(cy - radius))
	var j1: int = mini(height - 1, floori(cy + radius))
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var d: float = JsMath.hypot(i + 0.5 - cx, j + 0.5 - cy)
			if d <= radius:
				fn.call(j * width + i, d, i, j)

## Level progress 0 (start) .. 1 (exit) based on walking distance to the exit.
func progress_at(x: float, y: float) -> float:
	var i: int = floori(x)
	var j: int = floori(y)
	if not in_bounds(i, j):
		return 0.0
	var d: int = exit_distance[index(i, j)]
	var d0: int = exit_distance[index(start_tile.i, start_tile.j)]
	if d < 0 or d0 <= 0:
		return 0.0
	return maxf(0.0, minf(1.0, 1.0 - float(d) / float(d0)))

## 4-connected BFS distances over walkable tiles.
func bfs(si: int, sj: int) -> PackedInt32Array:
	var n: int = width * height
	var dist: PackedInt32Array = PackedInt32Array()
	dist.resize(n)
	dist.fill(-1)
	var queue: PackedInt32Array = PackedInt32Array()
	queue.resize(n)
	var head: int = 0
	var tail: int = 0
	# Godot-only (speed, the same answers): is_walkable of every tile read once into `open` (1: walkable).
	var open: PackedByteArray = PackedByteArray()
	open.resize(n)
	for jj: int in height:
		for ii: int in width:
			open[jj * width + ii] = 1 if is_walkable(ii, jj) else 0
	var s: int = index(si, sj)
	dist[s] = 0
	queue[tail] = s
	tail += 1
	while head < tail:
		var k: int = queue[head]
		head += 1
		var i: int = k % width
		# (k - i) / width: a whole number.
		var j: int = floori(float(k - i) / float(width))
		var nd: int = dist[k] + 1
		# The four neighbours in the TS's order (i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1). Godot-only (speed, the
		# same distances): written out, without a new array per tile.
		for q: int in 4:
			var a: int = i + 1 if q == 0 else (i - 1 if q == 1 else i)
			var b: int = j if q < 2 else (j + 1 if q == 2 else j - 1)
			if a < 0 or b < 0 or a >= width or b >= height:
				continue  # is_walkable: outside the map is blocked
			var nk: int = b * width + a
			if open[nk] == 0:
				continue
			if dist[nk] != -1:
				continue
			dist[nk] = nd
			queue[tail] = nk
			tail += 1
	return dist

## Pushes a circle at `pt` (moved in place) radially out of a solid prop it overlaps.
static func _push_out_of_prop(p: MapProp, pt: SvProjection.Vec2, r: float) -> bool:
	var rr: float = r + p.info.radius
	var dx: float = pt.x - p.x
	var dy: float = pt.y - p.y
	var d2: float = dx * dx + dy * dy
	if not (d2 < rr * rr):
		return false
	# `Math.sqrt(d2) || 1e-4`: 0 (and NaN) give 1e-4.
	var d: float = JsMath.sqrt(d2)
	if d == 0.0 or is_nan(d):
		d = 1e-4
	pt.x = p.x + (dx / d) * (rr + 1e-4)
	pt.y = p.y + (dy / d) * (rr + 1e-4)
	return true
