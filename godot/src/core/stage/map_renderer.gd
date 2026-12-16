## Port of src/core/stage/mapRenderer.ts
## Draws the ground: chunked tile sprites (culled per chunk), pollution overlays and the
## "re-greened" highlight. Reads `map.changed` every frame to update only what changed. Around the
## map, the apron (systems/world/apron.gd): the border's ground drawn outside the map, chunk by
## chunk as the view first needs it (`cover`), behind the map's own tiles.
##
## Godot: a plain class (RefCounted) holding `root` (a Node2D, the TS Container), as the TS's. A chunk (the TS interface
## Chunk: its container and its overlays container) is the inner class `MapRenderer.Chunk`, a Node2D that draws its
## tiles in `_draw()` in PIXI's display-list order: each tile's sprite, then its terrain details (`sprites`, in the
## order the TS adds them to the container), then the overlays (`overlays`: dirt and fresh, in creation order). What it
## draws is kept as data, `MapRenderer.TileSprite` records (the TS PIXI Sprite: the registry name of its texture, the
## texture, x, y, tint, alpha), which `_draw()` paints from; a chunk is redrawn (`queue_redraw`) only when one of its
## records changes (an animated tile's frame, a tint, an overlay). PIXI's `new Sprite(texture)` takes the texture's
## default anchor as a fraction of its size and keeps that fraction when the texture changes (an animated tile's
## frames share one size): a record keeps its first texture's fraction. A record's tint is PIXI's (a colour multiply,
## 0xrrggbb), its alpha `modulate.a`'s. The TS interfaces TileOverlay, AnimatedTile and ApronTile are inner classes. A
## TS `undefined` frame name is "" here; `floorDesign` and `environment` absent are null and "".
## Renamed (GDScript names): `groundAround` is the method `ground_around` and `edgeGround` the method `_edge_ground`
## (passed as Callables to TerrainArt and Apron); the TS's private members are `_`-prefixed snake_case. Godot-only:
## `_animate` (one tick of the animated tiles, each frame's texture asked once: speed, the same result).
class_name MapRenderer
extends RefCounted

const CHUNK: int = 8

## One sprite of a chunk (the TS PIXI Sprite of a tile, a terrain detail or an overlay), as data the chunk draws.
class TileSprite extends RefCounted:
	## The registry name its texture was asked by (Textures.textures.get_tex).
	var name: String
	var tex: Textures.Tex
	## Its position (world px): the tile's screen point.
	var x: float
	var y: float
	## PIXI's tint (0xrrggbb, a colour multiply) and alpha.
	var tint: int = 0xffffff
	var alpha: float = 1.0
	## Its first texture's anchor as a fraction of that texture's size (PIXI keeps it across texture changes).
	var anchor_fx: float
	var anchor_fy: float
	## The chunk drawing it (null until added).
	var chunk: Chunk = null

	func _init(p_name: String, p_tex: Textures.Tex, p_x: float, p_y: float) -> void:
		name = p_name
		tex = p_tex
		x = p_x
		y = p_y
		anchor_fx = p_tex.anchor_x / p_tex.width()
		anchor_fy = p_tex.anchor_y / p_tex.height()

	## The TS `sprite.texture = texture`.
	func set_texture(p_name: String, p_tex: Textures.Tex) -> void:
		name = p_name
		tex = p_tex
		if chunk != null:
			chunk.queue_redraw()

	## The TS `sprite.tint = value` (a redraw only when it changes: what is drawn is the same).
	func set_tint(value: int) -> void:
		if value == tint:
			return
		tint = value
		if chunk != null:
			chunk.queue_redraw()

	## The TS `sprite.alpha = value`.
	func set_alpha(value: float) -> void:
		if value == alpha:
			return
		alpha = value
		if chunk != null:
			chunk.queue_redraw()

	## Draws it on `canvas` as PIXI would: the texture's cell at the position minus the kept anchor, tinted.
	func paint(canvas: CanvasItem) -> void:
		var w: float = tex.width()
		var h: float = tex.height()
		var c: Color = Color.hex(tint * 256 + 0xff)
		c.a = alpha
		canvas.draw_texture(tex.texture, Vector2(x - anchor_fx * w, y - anchor_fy * h), c)

	## As the tests and fixtures read a draw: [name, x, y, tint, alpha].
	func record() -> Array:
		return [name, x, y, tint, alpha]


## A chunk of 8 x 8 tiles (the TS interface Chunk): the node is its container; `sprites` the container's sprites (each
## tile's sprite then its terrain details), `overlays` the overlays container's (drawn after them). An apron chunk has
## no overlays (the TS gives it its own container as `overlays`: nothing is ever added there).
class Chunk extends Node2D:
	var sprites: Array[TileSprite] = []
	var overlays: Array[TileSprite] = []
	var bounds: Depth.Rect = null

	## The TS `container.addChild(sprite)`.
	func add_sprite(s: TileSprite) -> void:
		s.chunk = self
		sprites.append(s)
		queue_redraw()

	## The TS `chunk.overlays.addChild(sprite)`.
	func add_overlay(s: TileSprite) -> void:
		s.chunk = self
		overlays.append(s)
		queue_redraw()

	## The TS `sprite.destroy()` of an overlay.
	func remove_overlay(s: TileSprite) -> void:
		overlays.erase(s)
		s.chunk = null
		queue_redraw()

	## Every draw in order, as data: the sprites, then the overlays ([name, x, y, tint, alpha] each).
	func records() -> Array:
		var out: Array = []
		for s: TileSprite in sprites:
			out.append(s.record())
		for s: TileSprite in overlays:
			out.append(s.record())
		return out

	func _draw() -> void:
		for s: TileSprite in sprites:
			s.paint(self)
		for s: TileSprite in overlays:
			s.paint(self)


class TileOverlay extends RefCounted:
	var dirt: TileSprite = null
	var fresh: TileSprite = null

class AnimatedTile extends RefCounted:
	var sprite: TileSprite
	## Deterministic local offset: neighboring tiles do not flash in lockstep.
	var phase: int

	func _init(p_sprite: TileSprite, p_phase: int) -> void:
		sprite = p_sprite
		phase = p_phase

const GRASS_WIND: Array[int] = [0, 1, 2, 1]

## A tile of the apron just drawn (World stands its decoration on it).
class ApronTile extends RefCounted:
	var i: int
	var j: int
	## A Ground.
	var ground: int

	func _init(p_i: int, p_j: int, p_ground: int) -> void:
		i = p_i
		j = p_j
		ground = p_ground


var root: Node2D = Node2D.new()
## The apron's chunks, under the map's.
var _apron_layer: Node2D = Node2D.new()
## Apron chunks already built (or found to hold no tile outside the map), by `cx,cy`.
var _apron_built: Dictionary[String, bool] = {}
## The screen rect (world px) the apron already covers.
var _covered: Depth.Rect = null
var _chunks: Array[Chunk] = []
var _chunk_of: PackedInt32Array
var _base: Array[TileSprite] = []
var _overlays: Dictionary[int, TileOverlay] = {}
var _tall_grass: Array[AnimatedTile] = []
var _water: Array[AnimatedTile] = []
var _deep: Array[AnimatedTile] = []
var _water_time: float = 0.0
var _wind_tick: int = -1
var _water_tick: int = -1
var _deep_tick: int = -1
## Map bounds in screen space.
var bounds: Depth.Rect

var _map: GameMap
var _floor_design: EnvironmentArt.FloorDesign
## The apron's ground where the map's edge is open (systems/world/apron.gd).
var _apron_fill: int
## The Color Ink zone whose floor materials and terrain details it draws (core/assets/terrain_art.gd); "" for none.
var _environment: String
## The zone's terrain atlas is loaded: shore, quay, masonry and woodland edges, local details.
var _terrain: bool
## The map's tiles (indexes) under a building bigger than a tile: the design may floor them.
var _under_building: Dictionary[int, bool]


func _init(map: GameMap, floor_design: EnvironmentArt.FloorDesign = null, apron_fill: int = Tiles.Ground.FOREST,
		environment: String = "", terrain: bool = false, under_building: Dictionary[int, bool] = {}) -> void:
	_map = map
	_floor_design = floor_design
	_apron_fill = apron_fill
	_environment = environment
	_terrain = terrain
	_under_building = under_building
	root.add_child(_apron_layer)
	var n: int = map.width * map.height
	_chunk_of = PackedInt32Array()
	_chunk_of.resize(n)
	_chunk_of.fill(-1)
	_base.resize(n)
	var cw: int = ceili(map.width / float(CHUNK))
	var ch: int = ceili(map.height / float(CHUNK))
	# Chunks in back-to-front order (by cx + cy).
	var order: Array = []
	for cy: int in ch:
		for cx: int in cw:
			order.append([cx, cy])
	StableSort.sort(order, func(a: Array, b: Array) -> float:
		var d: float = (int(a[0]) + int(a[1])) - (int(b[0]) + int(b[1]))
		return d if d != 0.0 else float(int(a[0]) - int(b[0])))
	var min_x: float = INF
	var min_y: float = INF
	var max_x: float = -INF
	var max_y: float = -INF
	for pair: Array in order:
		var cx: int = pair[0]
		var cy: int = pair[1]
		var container: Chunk = Chunk.new()
		var tiles: Array = []
		for j: int in range(cy * CHUNK, mini(map.height, (cy + 1) * CHUNK)):
			for i: int in range(cx * CHUNK, mini(map.width, (cx + 1) * CHUNK)):
				tiles.append([i, j])
		StableSort.sort(tiles, func(a: Array, b: Array) -> float:
			return float((int(a[0]) + int(a[1])) - (int(b[0]) + int(b[1]))))
		var bx0: float = INF
		var by0: float = INF
		var bx1: float = -INF
		var by1: float = -INF
		for t: Array in tiles:
			var i: int = t[0]
			var j: int = t[1]
			var sprite: TileSprite = _make_tile(i, j)
			if sprite == null:
				continue
			container.add_sprite(sprite)
			_add_terrain(container, sprite, i, j)
			var k: int = map.index(i, j)
			_base[k] = sprite
			_chunk_of[k] = _chunks.size()
			var top: SvProjection.Vec2 = SvProjection.grid_to_screen(i, j)
			bx0 = JsMath.min(bx0, top.x - SvProjection.TW / 2.0)
			bx1 = JsMath.max(bx1, top.x + SvProjection.TW / 2.0)
			by0 = JsMath.min(by0, top.y - 6.0)
			by1 = JsMath.max(by1, top.y + SvProjection.TH)
		# container.addChild(overlays): the overlays are the chunk's own list, drawn last.
		if container.sprites.size() > 0:
			root.add_child(container)
			container.bounds = Depth.Rect.new(bx0, by0, bx1 - bx0, by1 - by0)
			_chunks.append(container)
			min_x = JsMath.min(min_x, bx0)
			min_y = JsMath.min(min_y, by0)
			max_x = JsMath.max(max_x, bx1)
			max_y = JsMath.max(max_y, by1)
		else:
			container.free()
	bounds = Depth.Rect.new(min_x, min_y, max_x - min_x, max_y - min_y)

## The ground drawn at (i, j): the map's, or the apron's beyond its edge.
func ground_around(i: int, j: int) -> int:
	return _map.ground_at(i, j) if _map.in_bounds(i, j) else Apron.apron_ground(_map, i, j, _apron_fill)

## The floor design's frame on the map's tile (i, j) of ground `g` (a building's footprint included); "" for none.
func _designed(i: int, j: int, g: int) -> String:
	if not _map.in_bounds(i, j):
		return ""
	var k: int = _map.index(i, j)
	return EnvironmentArt.floor_frame_for_ground(_floor_design, k, g, _under_building.has(k))

## The ground the terrain's edges read: a building's footprint the design floors (with a frame the
## atlas has) reads as paving, so no masonry rims the floor showing under an open building.
func _edge_ground(i: int, j: int) -> int:
	var g: int = ground_around(i, j)
	if g != Tiles.Ground.WALL:
		return g
	var f: String = _designed(i, j, g)
	return Tiles.Ground.STONE if f != "" and Textures.textures.has(f) else g

## The zone's terrain details over a tile (core/assets/terrain_art.gd): its shore, quay, masonry
## and woodland edges and a local detail, read from the ground drawn around it, the apron's
## included, so they carry on past the map's edge.
func _add_terrain(container: Chunk, sprite: TileSprite, i: int, j: int) -> void:
	if not _terrain:
		return
	var names: Array[String] = TerrainArt.terrain_edge_frames(_map, i, j, _edge_ground)
	# The floor design's frame drawn here (as tile_sprite draws it): a detail only on its own kind of floor.
	var designed: String = _designed(i, j, _map.ground_at(i, j) if _map.in_bounds(i, j) else Tiles.Ground.VOID)
	var surface: String = TerrainArt.terrain_surface_frame(_map, i, j, _environment, ground_around,
		designed if designed != "" and Textures.textures.has(designed) else "")
	if surface != "":
		names.append(surface)
	for name: String in names:
		var detail: TileSprite = TileSprite.new(name, Textures.textures.get_tex(name), sprite.x, sprite.y)
		container.add_sprite(detail)

func _make_tile(i: int, j: int) -> TileSprite:
	return _tile_sprite(i, j, _map.ground_at(i, j), true)

## The sprite of ground `g` at (i, j); `in_map`: the map's own tile (floor design, path edges).
func _tile_sprite(i: int, j: int, g: int, in_map: bool) -> TileSprite:
	var h: float = Rng.hash2(i, j, 1)
	var name: String
	var tv: Dictionary[String, int] = Manifest.TILE_VARIANTS
	match g:
		Tiles.Ground.VOID:
			return null
		Tiles.Ground.GRASS:
			name = "grass_%d" % (3 if h < 0.1 else floori(Rng.hash2(j, i, 2) * 3))
		Tiles.Ground.TALL_GRASS:
			name = "tallGrass_%d" % floori(h * tv["tallGrass"])
		Tiles.Ground.PATH:
			var mask: int = (1 if _not_path(i, j - 1) else 0) | (2 if _not_path(i + 1, j) else 0) \
				| (4 if _not_path(i, j + 1) else 0) | (8 if _not_path(i - 1, j) else 0)
			name = "path_%d_%d" % [mask, floori(h * tv["path"])]
		Tiles.Ground.WATER:
			name = "water_0"
		Tiles.Ground.FOREST:
			name = "forest_%d" % floori(h * tv["forest"])
		Tiles.Ground.FLOOR:
			name = "floor_%d" % floori(h * 3)
		Tiles.Ground.STONE:
			name = "stone_%d" % floori(h * 3)
		Tiles.Ground.SAND:
			name = "sand_%d" % floori(h * 3)
		Tiles.Ground.SNOW:
			name = "snow_%d" % floori(h * 3)
		Tiles.Ground.DEEP:
			name = "deep_0"
		Tiles.Ground.DOCK:
			name = "dock_%d" % floori(h * 3)
		Tiles.Ground.CARPET:
			name = "carpet_%d" % floori(h * 3)
		Tiles.Ground.WALL:
			name = "wallBase_0"
		_:
			return null
	# The floor design's frame (the map's own tiles), else the zone's material for the ground.
	var authored: String = _designed(i, j, g) if in_map else ""
	if authored == "":
		authored = TerrainArt.material_floor_frame(_map, i, j, _environment, ground_around)
	if authored != "" and Textures.textures.has(authored):
		name = authored
	var p: SvProjection.Vec2 = SvProjection.grid_to_screen(i, j)
	var s: TileSprite = TileSprite.new(name, Textures.textures.get_tex(name), p.x, p.y)
	if g == Tiles.Ground.TALL_GRASS:
		_tall_grass.append(AnimatedTile.new(s, floori(Rng.hash2(i, j, 72) * GRASS_WIND.size())))
	if g == Tiles.Ground.WATER:
		_water.append(AnimatedTile.new(s, floori(Rng.hash2(i, j, 73) * tv["water"])))
	if g == Tiles.Ground.DEEP:
		_deep.append(AnimatedTile.new(s, floori(Rng.hash2(i, j, 74) * 2)))
	return s

## tileSprite's `notPath(a, b)` (a closure in the TS).
func _not_path(a: int, b: int) -> bool:
	return _map.ground_at(a, b) != Tiles.Ground.PATH

## Draws the apron's chunks that `view` (world px) shows and are not drawn yet; returns their
## tiles (none once the view stays inside what is already covered). A chunk is drawn whole, so a
## view that moves a little needs nothing new.
func cover(view: Depth.Rect) -> Array[ApronTile]:
	var c: Depth.Rect = _covered
	if c != null and view.x >= c.x and view.y >= c.y and view.x + view.w <= c.x + c.w and view.y + view.h <= c.y + c.h:
		return []
	# A tile row more on each side, and the tall things (trees, galleys) standing below the view.
	var r: Apron.TileRange = Apron.tiles_in_rect(view, SvProjection.TW, 64)
	var added: Array[ApronTile] = []
	var m: GameMap = _map
	for cy: int in range(floori(r.j0 / float(CHUNK)), floori(r.j1 / float(CHUNK)) + 1):
		for cx: int in range(floori(r.i0 / float(CHUNK)), floori(r.i1 / float(CHUNK)) + 1):
			var key: String = "%d,%d" % [cx, cy]
			if _apron_built.has(key):
				continue
			_apron_built[key] = true
			var container: Chunk = Chunk.new()
			var bx0: float = INF
			var by0: float = INF
			var bx1: float = -INF
			var by1: float = -INF
			for j: int in range(cy * CHUNK, (cy + 1) * CHUNK):
				for i: int in range(cx * CHUNK, (cx + 1) * CHUNK):
					if m.in_bounds(i, j):
						continue
					var g: int = Apron.apron_ground(m, i, j, _apron_fill)
					var sprite: TileSprite = _tile_sprite(i, j, g, false)
					if sprite == null:
						continue
					container.add_sprite(sprite)
					_add_terrain(container, sprite, i, j)
					added.append(ApronTile.new(i, j, g))
					var top: SvProjection.Vec2 = SvProjection.grid_to_screen(i, j)
					bx0 = JsMath.min(bx0, top.x - SvProjection.TW / 2.0)
					bx1 = JsMath.max(bx1, top.x + SvProjection.TW / 2.0)
					by0 = JsMath.min(by0, top.y - 6.0)
					by1 = JsMath.max(by1, top.y + SvProjection.TH)
			if container.sprites.is_empty():
				container.free()
				continue
			_apron_layer.add_child(container)
			container.bounds = Depth.Rect.new(bx0, by0, bx1 - bx0, by1 - by0)
			_chunks.append(container)
	# Covered for sure: the view and the tile's width around it (chunks are drawn whole).
	_covered = Depth.Rect.new(view.x - SvProjection.TW, view.y - SvProjection.TW, view.w + SvProjection.TW * 2.0,
		view.h + SvProjection.TW * 2.0)
	return added

## Culls chunks outside the view and applies pollution changes.
func update(dt: float, view: Depth.Rect) -> void:
	for c: Chunk in _chunks:
		var b: Depth.Rect = c.bounds
		c.visible = b.x < view.x + view.w and b.x + b.w > view.x and b.y < view.y + view.h and b.y + b.h > view.y
	_water_time += dt
	# Godot (speed, the same names, textures and decisions): the TS asks the registry for each tile's frame by name; the
	# few names a tick can give (one per phase) are made once here and each asked once, when a tile first needs it
	# (MapRenderer._animate). The city's deep water (987 tiles in the map, more in its sea apron) took about 5 ms at
	# every deep tick, a frame of the city past 8 ms headless every 0.72 s (phase 04, step F).
	var wind_tick: int = floori(_water_time / 0.24)
	if wind_tick != _wind_tick:
		_wind_tick = wind_tick
		var wind_names: PackedStringArray = PackedStringArray()
		for k: int in GRASS_WIND.size():
			wind_names.append("tallGrass_%d" % GRASS_WIND[(wind_tick + k) % GRASS_WIND.size()])
		MapRenderer._animate(_tall_grass, wind_names)
	var water_tick: int = floori(_water_time / 0.55)
	if water_tick != _water_tick:
		_water_tick = water_tick
		var variants: int = Manifest.TILE_VARIANTS["water"]
		var water_names: PackedStringArray = PackedStringArray()
		for k: int in variants:
			water_names.append("water_%d" % ((water_tick + k) % variants))
		MapRenderer._animate(_water, water_names)
	var deep_tick: int = floori(_water_time / 0.72)
	if deep_tick != _deep_tick:
		_deep_tick = deep_tick
		var deep_names: PackedStringArray = PackedStringArray()
		for k: int in 2:
			deep_names.append("deep_%d" % ((deep_tick + k) % 2))
		MapRenderer._animate(_deep, deep_names)

	if _map.changed.size() > 0:
		for k: int in _map.changed:
			_refresh_tile(k)
		_map.changed.clear()

## One tick of animated tiles: each tile shows the frame `names[tile.phase]` (the TS's name for its phase at this
## tick), its texture asked of the registry once per name, when the first tile that needs it comes; a tile whose
## texture is already that one is left alone (the TS `if (tile.sprite.texture !== texture)`).
static func _animate(tiles: Array[AnimatedTile], names: PackedStringArray) -> void:
	var texs: Array[Textures.Tex] = []
	texs.resize(names.size())
	for tile: AnimatedTile in tiles:
		var texture: Textures.Tex = texs[tile.phase]
		if texture == null:
			texture = Textures.textures.get_tex(names[tile.phase])
			texs[tile.phase] = texture
		if tile.sprite.tex != texture:
			tile.sprite.set_texture(names[tile.phase], texture)

func _refresh_tile(k: int) -> void:
	var chunk_idx: int = _chunk_of[k]
	var base_sprite: TileSprite = _base[k]
	if chunk_idx < 0 or base_sprite == null:
		return
	var chunk: Chunk = _chunks[chunk_idx]
	var dirt: float = _map.dirt[k]
	var fresh_t: float = _map.fresh.get(k, 0.0)
	var ov: TileOverlay = _overlays.get(k)
	if ov == null:
		ov = TileOverlay.new()
		_overlays[k] = ov
	# Dead-grass tint on the base tile + blotchy brown overlay.
	var t: float = JsMath.min(1.0, dirt * 1.3)
	base_sprite.set_tint(ColorUtil.lerp_color(0xffffff, 0xb0784a, t))
	if dirt > Config.POLLUTION.VISIBLE:
		if ov.dirt == null:
			var i: int = k % _map.width
			var j: int = floori(float(k - i) / float(_map.width))
			var name: String = "dirt_%d" % floori(Rng.hash2(i, j, 9) * Manifest.TILE_VARIANTS["dirt"])
			ov.dirt = TileSprite.new(name, Textures.textures.get_tex(name), base_sprite.x, base_sprite.y)
			chunk.add_overlay(ov.dirt)
		ov.dirt.set_alpha(Config.POLLUTION.OVERLAY_MIN_ALPHA
			+ (Config.POLLUTION.OVERLAY_MAX_ALPHA - Config.POLLUTION.OVERLAY_MIN_ALPHA) * dirt)
	elif ov.dirt != null:
		chunk.remove_overlay(ov.dirt)
		ov.dirt = null
	if fresh_t > 0.0:
		if ov.fresh == null:
			ov.fresh = TileSprite.new("fresh_0", Textures.textures.get_tex("fresh_0"), base_sprite.x, base_sprite.y)
			chunk.add_overlay(ov.fresh)
		ov.fresh.set_alpha(0.85 * JsMath.pow(JsMath.min(1.0, fresh_t / Config.POLLUTION.FRESH_TIME), 1.5))
	elif ov.fresh != null:
		chunk.remove_overlay(ov.fresh)
		ov.fresh = null
	if ov.dirt == null and ov.fresh == null:
		_overlays.erase(k)
