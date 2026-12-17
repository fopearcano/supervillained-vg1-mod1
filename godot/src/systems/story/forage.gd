## Port of src/systems/story/forage.ts
## The dog's foraging on the story's stages (pure, tested): how many treats a stage gets and its
## seed, where a piece of the knight's kit hides, which treat a bully goes for. The walk's glue is
## story/walk/forage.gd; the treats are laid by the Green Zone's own placement
## (systems/green_zone/placement.gd), the digestion is systems/player/needs.gd.
##
## (A module with no class: `class_name ForageRules` (the walk's glue is `Forage`), its functions static. The TS
## `Point` is an `SvProjection.Vec2`, kitHideout's `from` (`{ i, j }`) a `Level.TilePoint`; kitHideout's spots
## (`{ i, j, d }`) and raiderTarget's order (`{ k, d }`) are Dictionaries with those keys (object literals). Renamed
## (GDScript names): `forageSeed`, `treatCount`, `reachableTiles`, `coverAt`, `kitHideout`, `raiderTarget` are
## `forage_seed`, `treat_count`, `reachable_tiles`, `cover_at`, `kit_hideout`, `raider_target`; the private `freeTile`
## is `_free_tile`; kitHideout's `seed` is `seed_value` (a GDScript global function). Numbers the TS keeps as numbers
## are floats (the seed, a whole number in [0, 2^32); the counts); raiderTarget's result is an index (an int, -1 for
## none). raiderTarget's `near` defaults to `at` (null stands for the TS's undefined) and its `tries` to 12, cut as
## `slice(0, tries)` cuts.)
class_name ForageRules
extends RefCounted

## A stage's seed, from the scene and the stage (FNV-1a): the same scene and stage, the same treats.
##
## (`for (const ch of ...)` walks the text by code points and `ch.charCodeAt(0)` reads each one's first UTF-16 unit: a
## character past U+FFFF counts by its lead surrogate alone. A Godot String holds code points, never a surrogate (Godot
## puts U+FFFD for one), so each character is hashed by the unit JS reads: itself, or its lead surrogate past U+FFFF.)
static func forage_seed(scene: String, stage: String) -> float:
	var h: int = 0x811c9dc5
	var text: String = "%s|%s" % [scene, stage]
	for k: int in text.length():
		var cp: int = text.unicode_at(k)
		var unit: int = 0xD800 + ((cp - 0x10000) >> 10) if cp > 0xFFFF else cp
		# h ^= ch.charCodeAt(0);
		var x: int = JsMath.i32(h) ^ unit
		# h = Math.imul(h, 0x01000193) >>> 0;
		h = JsMath.u32(JsMath.imul(x, 0x01000193))
	return float(h)

## Treats a stage gets when he can reach `tiles` of it: the Green Zone's density, at most STORY.FORAGE.MAX.
static func treat_count(tiles: float) -> float:
	return JsMath.max(0.0, JsMath.min(Config.STORY.FORAGE.MAX, JsMath.round(tiles * Config.STORY.FORAGE.DENSITY)))

## Tiles reachable (walking, 4-connected) from tile (i, j).
static func reachable_tiles(map: GameMap, i: int, j: int) -> float:
	var reach: PackedInt32Array = map.bfs(i, j)
	var n: float = 0.0
	for k: int in reach.size():
		if reach[k] >= 0:
			n += 1.0
	return n

## A tile a thing can lie on: walkable dry ground without a prop, clear of anything solid.
static func _free_tile(map: GameMap, i: int, j: int) -> bool:
	return (map.is_walkable(i, j) and map.ground_at(i, j) != Tiles.Ground.WATER and map.prop_at(i, j) == null
		and not map.circle_blocked(i + 0.5, j + 0.5, Config.TREAT.CLEARANCE))

## Cover round a tile: how many of its 8 neighbours are a wall, the map's edge or a thing standing there.
static func cover_at(map: GameMap, i: int, j: int) -> float:
	var n: float = 0.0
	for dj: int in range(-1, 2):
		for di: int in range(-1, 2):
			if di == 0 and dj == 0:
				continue
			var a: int = i + di
			var b: int = j + dj
			if not map.in_bounds(a, b) or map.is_blocked_tile(a, b) or map.prop_at(a, b) != null:
				n += 1.0
	return n

## Where a piece of the knight's kit hides on a stage, off the beaten path: a free tile reachable
## from tile `from`, at least STORY.KIT.CLEAR tiles from each of `avoid` (the errand's things, its
## goal); among the farthest STORY.KIT.FAR_SHARE of them by steps, those with the most cover (a wall,
## a thing beside it), one drawn by `seed`. Null when there is no such tile.
static func kit_hideout(map: GameMap, from: Level.TilePoint, avoid: Array[SvProjection.Vec2],
		seed_value: float) -> SvProjection.Vec2:
	const K := Config.STORY.KIT
	var reach: PackedInt32Array = map.bfs(from.i, from.j)
	var clear2: float = K.CLEAR * K.CLEAR
	var spots: Array[Dictionary] = []
	for j: int in map.height:
		for i: int in map.width:
			var d: int = reach[map.index(i, j)]
			if d < 0 or not _free_tile(map, i, j):
				continue
			if _near_any(avoid, i, j, clear2):
				continue
			spots.push_back({"i": i, "j": j, "d": d})
	if spots.is_empty():
		return null
	# Farthest first; the same distance in row order (the sort is stable).
	StableSort.sort(spots, func(a: Dictionary, b: Dictionary) -> float: return float(int(b["d"]) - int(a["d"])))
	var far: Array[Dictionary] = spots.slice(0, int(maxf(1.0, ceilf(spots.size() * K.FAR_SHARE))))
	var best: float = -1.0
	for s: Dictionary in far:
		best = maxf(best, cover_at(map, s["i"], s["j"]))
	var hidden: Array[Dictionary] = []
	for s: Dictionary in far:
		if cover_at(map, s["i"], s["j"]) == best:
			hidden.push_back(s)
	var pick: Dictionary = Rng.new(seed_value).pick(hidden)
	return SvProjection.Vec2.new(int(pick["i"]) + 0.5, int(pick["j"]) + 0.5)

## `avoid.some((p) => (p.x - i - 0.5) ** 2 + (p.y - j - 0.5) ** 2 < clear2)`.
static func _near_any(avoid: Array[SvProjection.Vec2], i: int, j: int, clear2: float) -> bool:
	for p: SvProjection.Vec2 in avoid:
		var dx: float = p.x - i - 0.5
		var dy: float = p.y - j - 0.5
		if dx * dx + dy * dy < clear2:
			return true
	return false

## The treat a bully standing at `at` goes for: of the `tries` treats nearest to `near` (Zampano:
## the bully steals the treats under his nose; without it, the nearest to the bully himself), the
## first he can walk to in a straight line (scripted characters do not find their way round
## things); -1 when none of them is.
static func raider_target(map: GameMap, at: SvProjection.Vec2, treats: Array[SvProjection.Vec2],
		near: SvProjection.Vec2 = null, tries: float = 12.0) -> int:
	if near == null:
		near = at
	var order: Array[Dictionary] = []
	for k: int in treats.size():
		var t: SvProjection.Vec2 = treats[k]
		var dx: float = t.x - near.x
		var dy: float = t.y - near.y
		order.push_back({"k": k, "d": dx * dx + dy * dy})
	StableSort.sort(order, func(a: Dictionary, b: Dictionary) -> float: return float(a["d"]) - float(b["d"]))
	for n: int in _slice_end(tries, order.size()):
		var k: int = order[n]["k"]
		if CutOff.clear_way(map, at, treats[k]):
			return k
	return -1

## How many elements `slice(0, end)` keeps of `length`: `end` cut to an integer (ToIntegerOrInfinity: NaN is 0), a
## negative one counted from the end, at most `length`.
static func _slice_end(end: float, length: int) -> int:
	if is_nan(end):
		return 0
	var rel: float = floorf(end) if end >= 0.0 else ceilf(end)
	if rel < 0.0:
		return int(maxf(float(length) + rel, 0.0))
	return int(minf(rel, float(length)))
