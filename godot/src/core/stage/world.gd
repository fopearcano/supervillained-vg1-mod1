## Port of src/core/stage/world.ts
## A playable isometric world: map + ground renderer + depth-sorted entities + camera.
## Shared by the arcade level (GameScene) and every story sub-level (StoryScene).
##
## Godot: a plain class (RefCounted) holding `root` (a Node2D, the TS Container), as the TS's. The TS interface
## WorldOptions is the inner class `World.WorldOptions` (its absent members are its defaults: `curve` an empty Callable
## for flat, `apron` -1 for the TS's undefined, which is Ground.FOREST, `top_reach` null for NO_TOP_REACH). The backdrop
## (the TS TilingSprite) is the inner class `World.Backdrop`. The painter's sort runs every render
## (StableSort.sort(visible, Depth.compare_depth)) and is applied as the object layer's child order (the TS sets
## `zIndex` with `sortableChildren` on): the visible entities take the first places in sorted order, moved only where
## their index differs; z_index is never used (global across layers, and capped). The TS's `Standing` things are any
## Node2D with a `stand(ground)` method (core/math/curve.gd); `standing` maps each to its home (`StandHome`). A node's
## position is float32: `sync` keeps the doubles it placed an entity at (`pos_x`, `pos_y`), and the curved drop moves
## them (`pos_y += drop`, then the node), never reading the node back. PIXI's `destroyed` is a freed or queued node.
## The TS throws of `spawnBuildings` and `replaceBuilding` are push_error and a return (godot/CLAUDE.md, rule 6).
## Renamed (GDScript names): the TS's camelCase members are snake_case; the private ones `_`-prefixed.
class_name World
extends RefCounted

class WorldOptions extends RefCounted:
	## Optional visual floor composition; never changes runtime ground or collision.
	var floor_design: EnvironmentArt.FloorDesign = null
	## Decorative trees on forest border tiles.
	var forest: bool = true
	## Player-ready dog skin; the campaign currently selects Zampanò's costumes. (A PlayableCharacterKey.)
	var player_skin: String = "zampano"
	## OPTIONS > WORLD: the dome the stage is drawn on (read at every frame), null for flat
	## (`Game.world_curve`). Without it (an empty Callable) the stage is flat.
	var curve: Callable = Callable()
	## The apron's ground where the map's edge is open (systems/world/apron.gd; forest by default):
	## what is drawn outside the map, so the view never shows the empty space beyond it. -1: the TS's undefined.
	var apron: int = -1
	## Buildings bigger than a tile, each on a rectangle of '%' tiles of the map (StoryMap.buildings,
	## systems/world/buildings.gd): drawn in depth-sorted columns, with no wall blocks under them.
	var buildings: Array[Buildings.BuildingPlacement] = []
	## How far the camera may go past the top of its bounds (Camera.top_reach): a story stage's is its
	## HUD's band and a margin (CAMERA.STORY_TOP_REACH); none by default (the Green Zone walk). null: the TS's undefined.
	var top_reach: Camera.TopReach = null


## The zone's backdrop (the TS TilingSprite of TERRAIN_BACKDROP): its texture repeated over `area_w` x `area_h` px from
## its top-left, the texture's origin at (`tile_x`, `tile_y`) of it (PIXI's tilePosition), drawn in `_draw()`.
class Backdrop extends Node2D:
	var tex: Textures.Tex
	var area_w: float
	var area_h: float
	var tile_x: float = 0.0
	var tile_y: float = 0.0

	func _init(p_tex: Textures.Tex) -> void:
		tex = p_tex
		# A TilingSprite is its texture's size until told otherwise.
		area_w = p_tex.width()
		area_h = p_tex.height()

	## The TS `width`, `height` and `tilePosition.set(tx, ty)`; a redraw only when one changes.
	func set_tiling(w: float, h: float, tx: float, ty: float) -> void:
		if w == area_w and h == area_h and tx == tile_x and ty == tile_y:
			return
		area_w = w
		area_h = h
		tile_x = tx
		tile_y = ty
		queue_redraw()

	func _draw() -> void:
		var r: Textures.Region = tex.region
		var tw: float = r.w
		var th: float = r.h
		if tw <= 0.0 or th <= 0.0:
			return
		var y: float = tile_y - th * ceilf(tile_y / th)
		while y < area_h:
			var y0: float = maxf(y, 0.0)
			var y1: float = minf(y + th, area_h)
			var x: float = tile_x - tw * ceilf(tile_x / tw)
			while x < area_w:
				var x0: float = maxf(x, 0.0)
				var x1: float = minf(x + tw, area_w)
				if x1 > x0 and y1 > y0:
					draw_texture_rect_region(r.texture, Rect2(x0, y0, x1 - x0, y1 - y0),
						Rect2(r.x + (x0 - x), r.y + (y0 - y), x1 - x0, y1 - y0))
				x += tw
			y += th


## Where a `Standing` thing was in the ground (its home) before the curve took it.
class StandHome extends RefCounted:
	var parent: Node
	var index: int

	func _init(p_parent: Node, p_index: int) -> void:
		parent = p_parent
		index = p_index


var root: Node2D = Node2D.new()
var _backdrop: Backdrop = null
## The ground: the map's tiles and the decal layer (what the curved world bends).
var ground_layer: Node2D = Node2D.new()
var decal_layer: Node2D = Node2D.new()
## Upright things of the ground's layers (`Standing`), held here, unbent, while the world is
## curved; empty while it is flat.
var stand_layer: Node2D = Node2D.new()
var object_layer: Node2D = Node2D.new()
var fx_layer: Node2D = Node2D.new()
var map: GameMap
var map_renderer: MapRenderer
var camera: Camera = Camera.new()
## The curved world (OPTIONS > WORLD): what the effects ask (`drop_at`); flat unless chosen.
var curve: WorldCurve
var entities: Array[Entity] = []
## The `Standing` things and where each was in the ground (its home) before the curve took it.
var _standing: Dictionary[Node2D, StandHome] = {}
var player: Zampano
## Entity the camera follows (default: Zampanò).
var camera_target: Entity = null
## Extra vertical camera offset (px).
var camera_lift: float = 10.0
## Forest trees on the forest (the map's border and the apron's).
var _forest: bool
## The map's buildings bigger than a tile (each a group of columns that fade together).
var buildings: Array[BuildingColumn.BuildingGroup] = []
## The tiles under a building ("i,j"): no wall block is drawn there.
var _footprints: Dictionary[String, bool] = {}
var level: Level.LevelData
## A Palette.
var palette: Dictionary

## Depth.compare_depth as a value (StableSort's comparator).
static var _BY_DEPTH: Callable = func(a: Object, b: Object) -> float: return Depth.compare_depth(a, b)
## hash2 as apron_decor's `hash_fn`.
static var _HASH2: Callable = func(a: int, b: int, s: int) -> float: return Rng.hash2(a, b, s)


func _init(p_level: Level.LevelData, p_palette: Dictionary, opts: WorldOptions = null) -> void:
	level = p_level
	palette = p_palette
	if opts == null:
		opts = WorldOptions.new()
	Build.build_level_textures(palette)
	map = GameMap.new(level)
	var terrain: bool = EnvironmentArt.environment_terrain(palette).size() > 0
	var env_id: Variant = palette.get("environment")
	var environment: String = str(env_id) if EnvironmentArt.has_environment_art(env_id) else ""
	# The tiles under a building: the floor design may floor them (the ground an open drawing shows).
	var under_building: Dictionary[int, bool] = {}
	for p: Buildings.BuildingPlacement in opts.buildings:
		if not Buildings.BUILDINGS.has(p.kind):
			continue
		for t: Buildings.FootprintTile in Buildings.footprint_tiles(p):
			under_building[map.index(int(t.i), int(t.j))] = true
	map_renderer = MapRenderer.new(map, opts.floor_design, opts.apron if opts.apron >= 0 else Tiles.Ground.FOREST,
		environment, terrain, under_building)
	_forest = opts.forest != false
	# The zone's backdrop, behind everything: it shows only where neither the map nor its apron
	# draws ground (the holes of the shattered dream).
	_backdrop = Backdrop.new(Textures.textures.get_tex(TerrainArt.TERRAIN_BACKDROP)) if terrain else null
	if _backdrop != null:
		root.add_child(_backdrop)
	# objectLayer.sortableChildren = true: render applies the sorted order (see the header).
	var shape: Callable = opts.curve if opts.curve.is_valid() else func() -> Variant: return null
	curve = WorldCurve.new(shape)
	ground_layer.add_child(map_renderer.root)
	ground_layer.add_child(decal_layer)
	root.add_child(ground_layer)
	root.add_child(stand_layer)
	root.add_child(object_layer)
	root.add_child(fx_layer)

	for p: GameMap.MapProp in map.props:
		var sprite: Tiles.PropSprite = Tiles.PROP_SPRITE[p.kind]
		var v: int = floori(Rng.hash2(p.i, p.j, 3) * sprite.variants)
		var e: PropEntity = PropEntity.new(sprite.key, v, p.x, p.y, p, p.info.tall)
		if p.kind == "bush" or p.kind == "vine":
			e.depth_bias = 0.1
		add_entity(e)
	if opts.buildings.size() > 0:
		_spawn_buildings(opts.buildings)
	_spawn_wall_blocks()
	if _forest:
		_spawn_forest()

	player = Zampano.new(map.start.x, map.start.y, opts.player_skin)
	player.face("N")
	add_entity(player)
	camera.bounds = walkable_bounds(4)
	camera.top_reach = opts.top_reach if opts.top_reach != null else Camera.NO_TOP_REACH

## True when something tall drawn after a figure standing at (gx, gy) with this screen `box` (px
## from its feet) covers STORY.SPOT_HIDDEN of it or more: a house, a gate, a tree, a wall block,
## one of the men. Those fade for the player only, so whoever else stands there is hidden.
## `ignore`: things not to count (people who will have moved on by the time anyone stands there).
func hides_spot(gx: float, gy: float, box: Depth.Rect, ignore: Array[Entity] = []) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	var rect: Depth.Rect = Depth.Rect.new(s.x + box.x, s.y + box.y, box.w, box.h)
	var subject: Depth.Sortable = Depth.Sortable.new(gx, gy, 0.0, 9007199254740991)  # Number.MAX_SAFE_INTEGER
	for e: Entity in entities:
		if not e.fadeable or not e.alive or e == player or ignore.has(e):
			continue
		var r: Depth.Rect = e.screen_rect()
		if not Depth.occludes(e, r, subject, rect):
			continue
		var w: float = JsMath.min(r.x + r.w, rect.x + rect.w) - JsMath.max(r.x, rect.x)
		var h: float = JsMath.min(r.y + r.h, rect.y + rect.h) - JsMath.max(r.y, rect.y)
		if w * h >= Config.STORY.SPOT_HIDDEN * rect.w * rect.h:
			return true
	return false

func add_entity(e: Entity) -> void:
	entities.append(e)
	object_layer.add_child(e)

func remove_entity(e: Entity) -> void:
	var i: int = entities.find(e)
	if i >= 0:
		entities.remove_at(i)
	e.destroy()

## `s` (in the ground's layers) stands upright when the world is curved: moved out of the bent
## ground into `stand_layer` and placed by `s.stand` at every frame; back home when flat.
func add_standing(s: Node2D) -> void:
	if not _standing.has(s):
		_standing[s] = StandHome.new(null, 0)

## Stops standing `s` up, putting it back home first (its owner destroys it with its home).
func remove_standing(s: Node2D) -> void:
	if _standing.has(s) and not World._destroyed(s) and s.get_parent() == stand_layer:
		_send_home(s)
	_standing.erase(s)

func _send_home(s: Node2D) -> void:
	var home: StandHome = _standing.get(s)
	if home != null and home.parent != null and not World._destroyed(home.parent):
		# PIXI's addChildAt(s, Math.min(home.index, home.parent.children.length)): out of its parent first.
		var from: Node = s.get_parent()
		if from != null:
			from.remove_child(s)
		var at: int = mini(home.index, home.parent.get_child_count())
		home.parent.add_child(s)
		home.parent.move_child(s, at)
	elif s.get_parent() == stand_layer:
		stand_layer.remove_child(s)
	s.call("stand", null)

## PIXI's `destroyed`: freed, or queued to be (a PIXI destroy() is a removal plus queue_free here).
static func _destroyed(n: Node) -> bool:
	return not is_instance_valid(n) or n.is_queued_for_deletion()

## Screen-space bounds of the walkable area, grown by `margin_tiles`.
func walkable_bounds(margin_tiles: float) -> Depth.Rect:
	var x0: float = INF
	var y0: float = INF
	var x1: float = -INF
	var y1: float = -INF
	var m: GameMap = map
	for j: int in m.height:
		for i: int in m.width:
			if not m.is_walkable(i, j):
				continue
			var c: SvProjection.Vec2 = SvProjection.grid_to_screen(i + 0.5, j + 0.5)
			x0 = JsMath.min(x0, c.x)
			x1 = JsMath.max(x1, c.x)
			y0 = JsMath.min(y0, c.y)
			y1 = JsMath.max(y1, c.y)
	var mx: float = margin_tiles * 16.0
	var my: float = margin_tiles * 8.0
	var b: Depth.Rect = map_renderer.bounds
	var x: float = JsMath.max(b.x, x0 - mx)
	var y: float = JsMath.max(b.y, y0 - my - 40.0)
	return Depth.Rect.new(x, y, JsMath.min(b.x + b.w, x1 + mx) - x, JsMath.min(b.y + b.h, y1 + my + 40.0) - y)

## Decorative trees on forest tiles near the playable area (and a few deeper ones).
func _spawn_forest() -> void:
	var m: GameMap = map
	for j: int in m.height:
		for i: int in m.width:
			if m.ground_at(i, j) != Tiles.Ground.FOREST:
				continue
			var near: bool = false
			var b: int = -2
			while b <= 2 and not near:
				var a: int = -2
				while a <= 2 and not near:
					if m.is_walkable(i + a, j + b):
						near = true
					a += 1
				b += 1
			var h: float = Rng.hash2(i, j, 21)
			if (near and h < 0.42) or (not near and h < 0.05):
				add_entity(PropEntity.new("forestTree", 0 if Rng.hash2(i, j, 22) < 0.5 else 1, i + 0.5, j + 0.5, null, true))

## Draws the apron the view shows (the ground outside the map: systems/world/apron.gd) and stands
## its decoration up, as the map's own border has it: trees, wall blocks, a galley out at sea.
func _cover_apron(view: Depth.Rect) -> void:
	var m: GameMap = map
	var walkable: Callable = m.is_walkable
	for t: MapRenderer.ApronTile in map_renderer.cover(view):
		var d: Apron.ApronDecor = Apron.apron_decor(t.ground, t.i, t.j, walkable, _HASH2, _forest, map_renderer.ground_around)
		if d != null:
			add_entity(PropEntity.new(d.key, d.variant, t.i + 0.5, t.j + 0.5, null, true))

## The map's buildings, column by column (their footprints are '%' tiles, a ship's or a boat's
## open water, '~': checked here).
func _spawn_buildings(placements: Array[Buildings.BuildingPlacement]) -> void:
	var rows: PackedStringArray = PackedStringArray()
	for j: int in map.height:
		var row: String = ""
		for i: int in map.width:
			var g: int = map.ground_at(i, j)
			row += "%" if g == Tiles.Ground.WALL else ("~" if g == Tiles.Ground.DEEP and map.prop_at(i, j) == null else ".")
		rows.append(row)
	var problems: Array[String] = Buildings.building_problems(rows, placements)
	if problems.size() > 0:
		push_error("buildings: %s" % "; ".join(problems))
		return
	var kinds: Array = []
	for p: Buildings.BuildingPlacement in placements:
		kinds.append(p.kind)
	Build.build_building_textures(palette, kinds)
	for p: Buildings.BuildingPlacement in placements:
		for t: Buildings.FootprintTile in Buildings.footprint_tiles(p):
			_footprints["%s,%s" % [JsNumber.to_str(t.i), JsNumber.to_str(t.j)]] = true
		_place_building(p)

func _place_building(p: Buildings.BuildingPlacement) -> BuildingColumn.BuildingGroup:
	var columns: Array[BuildingColumn] = BuildingColumn.building_columns(p)
	if columns.is_empty():
		# The TS threw in buildingColumns (Buildings.building_pieces logged the error).
		return null
	for c: BuildingColumn in columns:
		add_entity(c)
	var group: BuildingColumn.BuildingGroup = columns[0].group
	buildings.append(group)
	return group

## Draws every building of kind `from` as `to` (same footprint): the Hercules gone from his
## pedestal (7.9). Drawing only; the footprint stays a wall. (`from`, `to`: BuildingKinds.)
func replace_building(from: String, to: String) -> void:
	var a: Buildings.BuildingDef = Buildings.BUILDINGS[from]
	var b: Buildings.BuildingDef = Buildings.BUILDINGS[to]
	if a.a != b.a or a.b != b.b:
		push_error("replaceBuilding: %s and %s differ in footprint" % [from, to])
		return
	var old: Array[BuildingColumn.BuildingGroup] = []
	for g: BuildingColumn.BuildingGroup in buildings:
		if g.kind() == from:
			old.append(g)
	if old.is_empty():
		return
	var kinds: Array = []
	for g: BuildingColumn.BuildingGroup in buildings:
		if g.kind() != from:
			kinds.append(g.kind())
	kinds.append(to)
	Build.build_building_textures(palette, kinds)
	for g: BuildingColumn.BuildingGroup in old:
		buildings.remove_at(buildings.find(g))
		for c: BuildingColumn in g.pieces:
			remove_entity(c)
		_place_building(Buildings.BuildingPlacement.new(to, g.placement.i, g.placement.j))

## Wall tiles are drawn as depth-sorted blocks (only those next to walkable ground, none under a building).
func _spawn_wall_blocks() -> void:
	var m: GameMap = map
	for j: int in m.height:
		for i: int in m.width:
			if m.ground_at(i, j) != Tiles.Ground.WALL or _footprints.has("%d,%d" % [i, j]):
				continue
			var near: bool = false
			var b: int = -2
			while b <= 2 and not near:
				var a: int = -2
				while a <= 2 and not near:
					if m.is_walkable(i + a, j + b):
						near = true
					a += 1
				b += 1
			if not near:
				continue
			var e: PropEntity = PropEntity.new("wallBlock", floori(Rng.hash2(i, j, 5) * 2), i + 0.5, j + 0.5, null, true)
			add_entity(e)

func snap_camera() -> void:
	var t: Entity = camera_target if camera_target != null else player
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(t.gx, t.gy)
	camera.snap_to(s.x, s.y - camera_lift)

## Call at the start of every logic step.
func begin_step() -> void:
	for e: Entity in entities:
		e.save_prev()

## Updates non-player entities, the pollution field and the camera.
func end_step(dt: float) -> void:
	# for (const e of this.entities): JS reads the array's length at every step (an entity added or removed by an
	# update is seen as JS sees it).
	var k: int = 0
	while k < entities.size():
		var e: Entity = entities[k]
		if e != player:
			e.update(dt)
		k += 1
	map.update(dt)
	var t: Entity = camera_target if camera_target != null else player
	var ps: SvProjection.Vec2 = SvProjection.grid_to_screen(t.gx, t.gy)
	# The look-ahead follows where he goes (not into a wall he pushes against).
	var ahead: SvProjection.Vec2 = player.ahead if t == player else null
	var vs: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(ahead.x, ahead.y) if ahead != null else SvProjection.Vec2.new(0.0, 0.0)
	camera.update(dt, ps.x, ps.y - camera_lift, vs.x, vs.y)

## Positions the world, culls, depth-sorts and fades occluders; with the curved world on, also
## moves the entities down onto the dome and bends the ground. Returns the view rect.
func render(alpha: float, frame_dt: float) -> Depth.Rect:
	var target: Entity = camera_target if camera_target != null else player
	var anchor: SvProjection.Vec2 = target.screen_point(alpha)
	# Rounded relative to the followed character, so he does not jitter on screen while he walks.
	var origin: SvProjection.Vec2 = camera.view_origin(alpha, anchor)
	root.position = Vector2(-origin.x, -origin.y)
	var view: Depth.Rect = Depth.Rect.new(origin.x, origin.y, camera.view_w, camera.view_h)
	if _backdrop != null:
		_backdrop.position = Vector2(view.x, view.y)
		_backdrop.set_tiling(view.w, view.h, -JsMath.round(view.x / 5.0), -JsMath.round(view.y / 5.0))
	# The curved world pulls the ground into view from `reach` px above it (0 while flat). Held
	# at his feet as `sync` will place them, so he stays put.
	var reach: float = curve.begin(view, SvProjection.Vec2.new(JsMath.round(anchor.x), JsMath.round(anchor.y) + target.z))
	var ground: Depth.Rect = Depth.Rect.new(view.x, view.y - reach, view.w, view.h + reach) if reach != 0.0 else view
	_cover_apron(ground)
	map_renderer.update(frame_dt, ground)
	var cull_view: Depth.Rect = Depth.Rect.new(view.x - 24.0, view.y - 24.0 - reach, view.w + 48.0, view.h + 72.0 + reach)
	var visible: Array[Entity] = []
	var player_rect: Depth.Rect = player.screen_rect()
	for g: BuildingColumn.BuildingGroup in buildings:
		g.hides = false
	# Godot (speed, the same doubles and decisions): `e.screen_rect()` and `rects_overlap(r, cull_view)` written out, so
	# the loop over every entity (2,500 in the city) allocates nothing: Entity.screen_rect's arithmetic (no entity
	# overrides it), the rectangle made only for a visible fadeable one; `visible` set only when it changes.
	var cx0: float = cull_view.x
	var cx1: float = cull_view.x + cull_view.w
	var cy0: float = cull_view.y
	var cy1: float = cull_view.y + cull_view.h
	for e: Entity in entities:
		var cb: Depth.Rect = e.cull_box
		var rx: float = (e.gx - e.gy) * SvProjection.HALF_W + cb.x
		var ry: float = (e.gx + e.gy) * SvProjection.HALF_H - e.z + cb.y
		var shown: bool = not e.off_stage and rx < cx1 and rx + cb.w > cx0 and ry < cy1 and ry + cb.h > cy0
		if e.visible != shown:
			e.visible = shown
		if not shown:
			continue
		visible.append(e)
		if e.fadeable:
			var r: Depth.Rect = Depth.Rect.new(rx, ry, cb.w, cb.h)
			# Nothing fades for a player kept off the stage (a mini-game's board draws him).
			var hides: bool = not player.off_stage and Depth.occludes(e, r, player, player_rect)
			if e is BuildingColumn:
				# A column never fades alone (no clear stripe through a building): its building fades
				# whole when a column covers a good part of him, not a sliver at his edge.
				e.fade_target = 1.0
				if hides and Depth.overlap_width(r, player_rect) >= Config.OCCLUSION.BUILDING_MIN_COVER:
					(e as BuildingColumn).group.hides = true
			else:
				e.fade_target = Config.OCCLUSION.FADED_ALPHA if hides else 1.0
	for e: Entity in visible:
		if e.fadeable:
			# A building fades whole when any of its columns hides him (no clear stripe through it).
			if e is BuildingColumn and (e as BuildingColumn).group.hides:
				e.fade_target = Config.OCCLUSION.FADED_ALPHA
			e.fade += (e.fade_target - e.fade) * JsMath.min(1.0, frame_dt * Config.OCCLUSION.FADE_RATE)
		e.sync(alpha)
	StableSort.sort(visible, _BY_DEPTH)
	# v.zIndex = k: the visible entities take the object layer's first places, in sorted order.
	for k: int in visible.size():
		var v: Entity = visible[k]
		if v.get_index() != k:
			object_layer.move_child(v, k)
	if curve.on:
		# Upright and crisp: each one moved down by the dome's drop at its feet (its anchor, below z);
		# a building's columns all by the drop at its footprint's middle, so it moves down whole (a
		# drop per column would cut its drawing into steps).
		var drops: Dictionary[BuildingColumn.BuildingGroup, float] = {}
		for e: Entity in visible:
			if e is BuildingColumn:
				var group: BuildingColumn.BuildingGroup = (e as BuildingColumn).group
				var drop: float
				if drops.has(group):
					drop = drops[group]
				else:
					drop = JsMath.round(curve.drop_at(group.centre.x, group.centre.y))
					drops[group] = drop
				e.pos_y += drop
			else:
				e.pos_y += JsMath.round(curve.drop_at(e.pos_x, e.pos_y + e.z))
			e.position = Vector2(e.pos_x, e.pos_y)
		curve.bend(ground_layer, view, reach, SvProjection.Vec2.new(view.x + view.w / 2.0, view.y + view.h / 2.0))
	else:
		curve.bend(ground_layer, view, 0.0, SvProjection.Vec2.new(view.x, view.y))
	_stand_up()
	return view

## The `Standing` things: out of the bent ground and placed while curved, home while flat.
func _stand_up() -> void:
	# A Map iterated while its current entry is deleted: over a copy of its keys.
	for key: Variant in _standing.keys():
		var home: StandHome = _standing[key]
		if not is_instance_valid(key) or World._destroyed(key):
			_standing.erase(key)
			continue
		var s: Node2D = key
		if curve.on:
			if s.get_parent() != stand_layer:
				var parent: Node = s.get_parent()
				home.parent = parent
				home.index = s.get_index() if parent != null else 0
				if parent != null:
					parent.remove_child(s)
				stand_layer.add_child(s)
			s.call("stand", curve)
		elif s.get_parent() == stand_layer:
			_send_home(s)

func teleport(gx: float, gy: float) -> void:
	player.set_grid_position(gx, gy)
	snap_camera()

## Prop sprite key of a prop kind (re-exported for convenience).
static func sprite_of(kind: String) -> String:
	return Tiles.PROP_SPRITE[kind].key

func destroy() -> void:
	for e: Entity in entities:
		e.alive = false
	# this.root.destroy({ children: true }): out of its parent now, freed with its children at the end of the frame.
	var parent: Node = root.get_parent()
	if parent != null:
		parent.remove_child(root)
	root.queue_free()
	curve.destroy()
