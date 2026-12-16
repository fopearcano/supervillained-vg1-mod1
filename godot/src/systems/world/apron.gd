## Port of src/systems/world/apron.ts
## The apron: the ground drawn around a map, outside it, so the view never shows the empty space
## beyond its edges (the rectangle of the screen around the diamond of the map). It is drawing only:
## nothing outside the map is walkable, collides, holds pollution or a marker, and the camera keeps
## the bounds it always had. Only the tiles a view needs are drawn (`MapRenderer.cover`).
##
## Its ground continues the map's own border: the tile of the map's edge nearest to it (the edge
## tile in its row or column; the corner tile beyond a corner) when that one is solid (forest,
## walls, deep water), the map's fill (`fill`) where the edge is open ground, so an open edge never
## looks walkable past the map.
##
## Godot: a Ground travels as an int (Tiles.Ground). The TS interface ApronMap (`{ width, height, ground }`) is any
## Object holding those three (a Level.LevelData, a GameMap), read as Level.ground_at reads it. The callbacks are
## Callables: `walkable` (i: int, j: int) -> bool, `hash_fn` (i: int, j: int, seed: int) -> float (the TS `hash`, a
## global function's name in GDScript: pass `func(a: int, b: int, s: int) -> float: return Rng.hash2(a, b, s)`),
## `ground_at` (i: int, j: int) -> int, the empty Callable standing for the TS's undefined. The interfaces ApronDecor
## and TileRange are inner classes; a TS null result is null.
## Renamed (GDScript names): `apronGround`, `apronDecor`, `tilesInRect` are `apron_ground`, `apron_decor`,
## `tiles_in_rect`; apronDecor's parameters `hash`, `groundAt` are `hash_fn`, `ground_at`, and its closure
## `nearWithin` is the static `_near_within` (the same loops, given what it read from the closure).
class_name Apron
extends RefCounted

## The ground drawn outside the map at (i, j) (inside the map: its own ground).
static func apron_ground(map: Object, i: int, j: int, fill: int) -> int:
	var width: int = map.get("width")
	var height: int = map.get("height")
	var ci: int = maxi(0, mini(width - 1, i))
	var cj: int = maxi(0, mini(height - 1, j))
	var ground: PackedByteArray = map.get("ground")
	var g: int = ground[cj * width + ci]
	if ci == i and cj == j:
		return g
	return fill if g == Tiles.Ground.VOID or Tiles.is_ground_walkable(g) else g

## A decoration standing on an apron tile (a sprite of the manifest and its variant).
class ApronDecor extends RefCounted:
	## 'forestTree' | 'wallBlock' | 'galley'.
	var key: String
	var variant: int

	func _init(p_key: String, p_variant: int) -> void:
		key = p_key
		variant = p_variant

## How near (tiles) the map's walkable ground must be for the dense border (as `World.spawnForest`).
const APRON_NEAR: int = 2

## How far round a galley the apron must be deep water (tiles): open sea, not a canal run out of the map.
const APRON_OPEN_SEA: int = 3

## How far round a galley no other is drawn (tiles, either axis): closer, two hulls are drawn into each other.
const APRON_GALLEY_GAP: int = 3

## The decoration on an apron tile, by the rules the map's own border follows (`World.spawnForest`,
## `World.spawnWallBlocks`): forest trees, dense near the walkable ground and sparse beyond; wall
## blocks only next to it; now and then a galley out on deep water, well away from the map and, given
## the ground drawn round it (`ground_at`: the map's, then the apron's), on open sea only: deep water
## all round it for APRON_OPEN_SEA tiles, never in a canal or a strait run out past the map's edge
## (Venice's rii). `hash_fn` is `hash2` (pure: the same tile always gets the same thing); `walkable`
## the map's own test.
static func apron_decor(ground: int, i: int, j: int, walkable: Callable, hash_fn: Callable, forest: bool,
		ground_at: Callable = Callable()) -> ApronDecor:
	match ground:
		Tiles.Ground.FOREST:
			if not forest:
				return null
			var h: float = hash_fn.call(i, j, 21)
			var near: bool = _near_within(walkable, i, j, APRON_NEAR)
			if (near and h < 0.42) or (not near and h < 0.05):
				return ApronDecor.new("forestTree", 0 if float(hash_fn.call(i, j, 22)) < 0.5 else 1)
			return null
		Tiles.Ground.WALL:
			if _near_within(walkable, i, j, APRON_NEAR):
				return ApronDecor.new("wallBlock", floori(float(hash_fn.call(i, j, 5)) * 2))
			return null
		Tiles.Ground.DEEP:
			# Clear of the map's edge by a galley's length, and few: a sail on the horizon.
			var h: float = hash_fn.call(i, j, 23)
			if h >= 0.008 or _near_within(walkable, i, j, 4):
				return null
			# One in a stretch of sea: of the tiles drawn within the gap, the one with the least hash.
			var g: int = APRON_GALLEY_GAP
			for b: int in range(-g, g + 1):
				for a: int in range(-g, g + 1):
					if a == 0 and b == 0:
						continue
					var o: float = hash_fn.call(i + a, j + b, 23)
					if o < h or (o == h and (b < 0 or (b == 0 and a < 0))):
						return null
			if ground_at.is_valid():
				var r: int = APRON_OPEN_SEA
				for b: int in range(-r, r + 1):
					for a: int in range(-r, r + 1):
						if int(ground_at.call(i + a, j + b)) != Tiles.Ground.DEEP:
							return null
			return ApronDecor.new("galley", 0 if float(hash_fn.call(i, j, 24)) < 0.5 else 1)
		_:
			return null

## apronDecor's `nearWithin(r)`: the map's walkable ground within `r` tiles of (i, j), either axis.
static func _near_within(walkable: Callable, i: int, j: int, r: int) -> bool:
	for b: int in range(-r, r + 1):
		for a: int in range(-r, r + 1):
			if walkable.call(i + a, j + b):
				return true
	return false

## Inclusive range of grid tiles.
class TileRange extends RefCounted:
	var i0: int
	var i1: int
	var j0: int
	var j1: int

	func _init(p_i0: int, p_i1: int, p_j0: int, p_j1: int) -> void:
		i0 = p_i0
		i1 = p_i1
		j0 = p_j0
		j1 = p_j1

## The tiles whose diamonds can show in a screen rectangle (world px), with `pad` px more on every
## side (and `below` px more under it, for the tall things standing on tiles under the view).
static func tiles_in_rect(r: Depth.Rect, pad: float = 0.0, below: float = 0.0) -> TileRange:
	var x0: float = r.x - pad
	var x1: float = r.x + r.w + pad
	var y0: float = r.y - pad
	var y1: float = r.y + r.h + pad + below
	var corners: Array[SvProjection.Vec2] = [SvProjection.screen_to_grid(x0, y0), SvProjection.screen_to_grid(x1, y0),
		SvProjection.screen_to_grid(x0, y1), SvProjection.screen_to_grid(x1, y1)]
	# Math.min(...corners.map((c) => c.x)) and the like.
	var min_x: float = corners[0].x
	var max_x: float = corners[0].x
	var min_y: float = corners[0].y
	var max_y: float = corners[0].y
	for k: int in range(1, 4):
		min_x = JsMath.min(min_x, corners[k].x)
		max_x = JsMath.max(max_x, corners[k].x)
		min_y = JsMath.min(min_y, corners[k].y)
		max_y = JsMath.max(max_y, corners[k].y)
	return TileRange.new(floori(min_x) - 1, ceili(max_x) + 1, floori(min_y) - 1, ceili(max_y) + 1)
