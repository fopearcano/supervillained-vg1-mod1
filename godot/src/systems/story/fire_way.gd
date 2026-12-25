## The way out of a spreading fire, pure (story/walk/walk_step.gd, a walk whose scene lays the fire itself: 7.2's road, 7.5's
## streets). The flames throw him back the way he came. But the place he came from may be burning by now, or shut in: then he is
## thrown toward the nearest clear ground from which the walk's end can still be reached, through the flames if there is no other
## way, a tile at a time. So the fire can close a street to him (the flames the scene lays across it: `back`), and never closes on him.
## Tiles are map indices; `burning` holds those alight (its keys).
class_name FireWay
extends RefCounted


## The tiles a walker reaches from tile `from` without crossing a flame (1: reached), by the map's own steps (4-connected). `from`
## itself is taken as clear (the walk's goal never burns).
static func clear_from(map: GameMap, burning: Dictionary, from: int) -> PackedByteArray:
	var w: int = map.width
	var h: int = map.height
	var out: PackedByteArray = PackedByteArray()
	out.resize(w * h)
	var queue: PackedInt32Array = PackedInt32Array([from])
	out[from] = 1
	var head: int = 0
	while head < queue.size():
		var k: int = queue[head]
		head += 1
		var i: int = k % w
		var j: int = floori(float(k - i) / float(w))
		for q: int in 4:
			var a: int = i + 1 if q == 0 else (i - 1 if q == 1 else i)
			var b: int = j if q < 2 else (j + 1 if q == 2 else j - 1)
			if a < 0 or b < 0 or a >= w or b >= h:
				continue
			var n: int = b * w + a
			if out[n] == 1 or burning.has(n) or not map.is_walkable(a, b):
				continue
			out[n] = 1
			queue.push_back(n)
	return out


## The middle of the next tile on the shortest way over walkable ground, alight or not, from tile (i, j) to the nearest tile of `open`
## (clear_from's), never by a tile of `barred` (its keys; the one he is on aside); null when there is none, or he is on one of `open`.
static func next(map: GameMap, open: PackedByteArray, barred: Dictionary, i: int, j: int) -> SvProjection.Vec2:
	var w: int = map.width
	var from: int = j * w + i
	if open[from] == 1:
		return null
	# From him outward: each tile's `via` is the first step toward it.
	var via: Dictionary[int, int] = {from: from}
	var queue: PackedInt32Array = PackedInt32Array([from])
	var head: int = 0
	while head < queue.size():
		var k: int = queue[head]
		head += 1
		var x: int = k % w
		var y: int = floori(float(k - x) / float(w))
		for q: int in 4:
			var a: int = x + 1 if q == 0 else (x - 1 if q == 1 else x)
			var b: int = y if q < 2 else (y + 1 if q == 2 else y - 1)
			var n: int = b * w + a
			if a < 0 or b < 0 or a >= w or b >= map.height or via.has(n) or barred.has(n) or not map.is_walkable(a, b):
				continue
			via[n] = n if k == from else via[k]
			if open[n] == 1:
				var step: int = via[n]
				var sx: int = step % w
				return SvProjection.Vec2.new(sx + 0.5, floori(float(step - sx) / float(w)) + 0.5)
			queue.push_back(n)
	return null


## Where the flames throw him from tile (i, j), alight: a point, or null for back to the place he came from (his last clear one, tile (came_i, came_j)).
## `laid` are the tiles the scene itself set alight, to close a street: he is not thrown over them, however near the far side is, while there
## is another way out (from where he came, if he has just run into them). Only shut in by them (7.2's road lit under him) does he cross one.
static func back(map: GameMap, open: PackedByteArray, laid: Dictionary, came_i: int, came_j: int, i: int, j: int) -> SvProjection.Vec2:
	if open[map.index(came_i, came_j)] == 1:
		return null
	# (He may have stood in the corner of a rock's tile: from there the ground beyond the rock is no way.)
	if (came_i != i or came_j != j) and map.is_walkable(came_i, came_j) and laid.has(map.index(i, j)) and next(map, open, laid, came_i, came_j) != null:
		return null
	var way: SvProjection.Vec2 = next(map, open, laid, i, j)
	return way if way != null else next(map, open, {}, i, j)
