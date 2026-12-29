## Port of tests/venicePlan.test.ts
extends TestCase
## Level 3's stages (docs/VENICE.md, written by scripts/venice/): their buildings, the places the scenes of
## content/campaign/chapters/ch3.ts use, the lines scripted characters walk and who speaks where
## (content/maps/venicePlan.ts: godot/data/plans/venice.json, `StoryMaps.VENICE_PLAN`). Every it() of the TS test, in
## its order, over the Godot data and code: the building catalogue and buildingProblems (systems/world/buildings.gd),
## the stages' buildings as StoryMaps reads them, the labelled block and its label
## (core/assets/placeholders/building_art.gd), the maps (GameMap), World.hides_spot and World.walkable_bounds
## (core/stage/world.gd), the floor designs of both banks' manifests (godot/art/). The TS's
## `PLACES` are the objects ch3.ts imports (`LIDO_PLACES as L`, `ST_MARKS_PLACES as M`, `VENICE_PLACES`): here the
## tables ch3.gd reads them into (`Ch3.L`, `Ch3.M`, `Ch3.VENICE_PLACES`, points as SvProjection.Vec2), so the places the
## game's scripts use are the ones checked; the spots, lines and says are the plan's data as StoryMaps holds it. The last
## it() reads ch3.gd's text (the Godot chapter: its `S.say("name", "text"` and SubLevelDef.new's id), where the TS test
## read ch3.ts's; the TS's reading of ch3.ts is the fixture `venice_plan/said` (recorded during the port, frozen since the
## switch-over), which `test_fixture_said` and `test_ch3_gd_says_the_lines_ch3_ts_says` hold ch3.gd's lines to.
##
## The TS test calls `World.prototype.hidesSpot.call(fakeWorld, ...)` and `walkableBounds.call(fakeWorld, 4)` on plain
## objects; here a World of a one-tile stage stands in (`_stand_in()`), its `entities`, `player`, `map` and its
## renderer's `bounds` swapped for the test's while asked (both methods read nothing else), and the TS's thing objects
## are Entity subclasses answering their `screenRect()` (`TallThing`; `PlayerThing`, a Zampano, where a case needs the
## world's player). The labelled blocks are drawn once per kind (the TS draws them per placement: the same pixels).
##
## Then the fixtures of scripts/godot/dump/venice_plan.dump.ts (area venice_plan, the TS test's own functions run in
## the harness's Chromium; only + - * /, floor, min, max and abs make them: compared exactly): the labels seen on every
## placement and the readable rect of each stage, the places' walkability and BFS distance, every spot's room and
## hidesSpot answers, every segment's lineClear at four radii, hidesSpot at 240 points of each stage, the tableau tests'
## calls one by one, World.hidesSpot at its edges (a share of exactly STORY.SPOT_HIDDEN is hidden: `>=`, not `>`), and
## the lines said.

const STAGES: Array = ["venice", "stMarks", "lido"]
## The dump's extra radii (its ROOM and BODY) and its boxes' order.
const ROOM: Array = [-0.05, 0.0, 0.5, 1.5]
const BODY: Array = [0.0, 0.25, 0.75, 1.5]

## A stand-in for the game's pixel font (8 px a glyph, cells 8 high: core/render/text/pixel_font.gd): every glyph a
## 7 x 7 square, so a label's ink covers at least the boxes the real glyphs ink in.
class Squares extends BuildingArt.LabelFont:
	func _init() -> void:
		super(8.0, 8.0)

	func inked(ch: String, x: float, y: float) -> bool:
		return ch != " " and x < 7 and y < 7


## A stage as World builds it, without a renderer: its map (the TS's `Built`); its tall things for World.hides_spot are
## made while asked (`_things`: Nodes, freed after).
class Built extends RefCounted:
	var key: String
	var level: Level.LevelData
	var map: GameMap
	var buildings: Array[Buildings.BuildingPlacement]
	var reach: PackedInt32Array


## A tall thing: `{ gx, gy, depthBias: 0, id, fadeable: true, alive: true, screenRect }`.
class TallThing extends Entity:
	var rect: Depth.Rect

	func _init(p_gx: float, p_gy: float, p_id: int, p_rect: Depth.Rect) -> void:
		gx = p_gx
		gy = p_gy
		depth_bias = 0.0
		id = p_id
		fadeable = true
		alive = true
		rect = p_rect

	func screen_rect() -> Depth.Rect:
		return rect


## A boundary case's thing that is the world's player (World.player is a Zampano).
class PlayerThing extends Zampano:
	var rect: Depth.Rect

	func _init(p_gx: float, p_gy: float, p_rect: Depth.Rect) -> void:
		super(p_gx, p_gy)
		rect = p_rect

	func screen_rect() -> Depth.Rect:
		return rect


## A label's reach (`labelsSeen`'s answer, and its stage).
class Seen extends RefCounted:
	var p: Buildings.BuildingPlacement
	var text: Array[String]
	var ink: int = 0
	var seen: int = 0
	var shown: int = 0
	var stage: String = ""


## A placement as labelsSeen lays it out (`geo`).
class Geo extends RefCounted:
	var p: Buildings.BuildingPlacement
	var def: Buildings.BuildingDef
	var f: Buildings.BuildingFrame
	var x: float
	var y: float
	var bare: PixelBuffer
	var labelled: PixelBuffer


## A column of a placement's block (`{ ...pc, n, id: n * 100 + k }`).
class Piece extends RefCounted:
	var x0: float
	var x1: float
	var gx: float
	var gy: float
	var n: int
	var id: int


var _bank_was: String = ""
## The vibrant bank's drawings of the Venice zone's buildings (`delivered`) and the current bank's.
var _delivered: Dictionary = {}
var _other: Dictionary = {}
## Both banks' manifests (the TS's `banks`): [bank, manifest] pairs.
var _banks: Array = []
## The stages as `build()` makes them, by key (Built), the TS's `built`.
var _built: Dictionary = {}
## The labels seen (`all`), computed once as the TS's describe does (Seen), or null before.
var _all: Variant = null
## `HUMAN_CAST.venetian.body.box`, `HUMAN_CAST.knight.body.box`, and his body's radius.
var MAN: Array[Depth.Rect] = []
var MAN_RADIUS: float = 0.0
var GLYPHS: Squares = Squares.new()
var _vh: RegEx = RegEx.create_from_string("^vh[0-9]")


func _init() -> void:
	_bank_was = EnvironmentArt.active
	# The registered textures the stand-in World's Zampano shows (built as the game builds them).
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)
	for bank: String in ["current", "new"]:
		var m: Variant = JsJson.parse(FileAccess.get_file_as_string(EnvironmentArt.BANK_DIRS[bank] + "manifest.json"))
		_banks.append([bank, m])
	_delivered = _frames_of(_banks[1][1])
	_other = _frames_of(_banks[0][1])
	for key: String in STAGES:
		_built[key] = _build(key)
	MAN = [NativeCast.HUMAN_CAST["venetian"].body.box, NativeCast.HUMAN_CAST["knight"].body.box]
	MAN_RADIUS = NativeCast.HUMAN_CAST["venetian"].body.radius


## `manifest.zones[VENICE_ZONE].buildings?.frames ?? {}`.
static func _frames_of(manifest: Variant) -> Dictionary:
	var zone: Variant = ((manifest as Dictionary)["zones"] as Dictionary).get(Buildings.VENICE_ZONE)
	var buildings: Variant = (zone as Dictionary).get("buildings") if zone is Dictionary else null
	if buildings is Dictionary and (buildings as Dictionary).get("frames") is Dictionary:
		return buildings["frames"]
	return {}


## A building's drawing as the game draws it: the vibrant bank's, once delivered, else its labelled block: [w, h].
func _drawing(kind: String) -> Array[float]:
	if _delivered.has(kind):
		var f: Dictionary = _delivered[kind]
		return [float(f["w"]), float(f["h"])]
	var b: Buildings.BuildingFrame = Buildings.block_frame(Buildings.BUILDINGS[kind])
	return [b.w, b.h]


## A stage as World builds it, without a renderer (`build(key)`): its map and buildings.
static func _build(key: String) -> Built:
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	var b: Built = Built.new()
	b.key = key
	b.level = Level.parse_ascii_map(def.rows, def.base, false)
	b.map = GameMap.new(b.level)
	b.buildings = def.buildings
	b.reach = b.map.bfs(b.level.start.i, b.level.start.j)
	return b


## The stage's tall things for World.hides_spot (`build()`'s `things`): its map props that are tall, every column of its
## buildings at the size of its drawing, the wall blocks next to walkable ground off them. Free them with `_free_things`.
func _things(b: Built) -> Array[Entity]:
	var things: Array[Entity] = []
	var add: Callable = func(key: String, gx: float, gy: float) -> void:
		var s: Manifest.SpriteDef = Manifest.SPRITES[key]
		var at: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
		things.push_back(TallThing.new(gx, gy, things.size(), Depth.Rect.new(at.x - s.anchor_x, at.y - s.anchor_y, s.w, s.h)))
	var map: GameMap = b.map
	for p: GameMap.MapProp in map.props:
		if p.info.tall:
			add.call(Tiles.PROP_SPRITE[p.kind].key, p.x, p.y)
	var footprints: Dictionary[String, bool] = {}
	for pl: Buildings.BuildingPlacement in b.buildings:
		for t: Buildings.FootprintTile in Buildings.footprint_tiles(pl):
			footprints["%d,%d" % [int(t.i), int(t.j)]] = true
	for pl: Buildings.BuildingPlacement in b.buildings:
		var wh: Array[float] = _drawing(pl.kind)
		var h: float = wh[1]
		for piece: Buildings.BuildingPiece in Buildings.building_pieces(pl.i, pl.j, Buildings.BUILDINGS[pl.kind], wh[0], h):
			var at: SvProjection.Vec2 = SvProjection.grid_to_screen(piece.gx, piece.gy)
			var rect: Depth.Rect = Depth.Rect.new(at.x - piece.anchor_x, at.y - piece.anchor_y, piece.x1 - piece.x0, h)
			things.push_back(TallThing.new(piece.gx, piece.gy, things.size(), rect))
	for j: int in map.height:
		for i: int in map.width:
			if map.ground_at(i, j) != Tiles.Ground.WALL or footprints.has("%d,%d" % [i, j]):
				continue
			if _near_walkable(map, i, j):
				add.call("wallBlock", i + 0.5, j + 0.5)
	return things


static func _free_things(things: Array[Entity]) -> void:
	for t: Entity in things:
		t.free()


## World.spawnWallBlocks: a wall tile within two of walkable ground is drawn as a block.
static func _near_walkable(map: GameMap, i: int, j: int) -> bool:
	for b: int in range(-2, 3):
		for a: int in range(-2, 3):
			if map.is_walkable(i + a, j + b):
				return true
	return false


# ------------------------------------------------------------------ the stand-in World (the TS's fake worlds)

## A World of a one-tile stage: the object World.hides_spot and walkable_bounds are called on (see the header). Its
## bank loaded first, as test_clear_near.gd does (an earlier test of the suite may have reset EnvironmentArt: its stage
## would be built with no drawings, a warning for each).
func _stand_in() -> World:
	EnvironmentArt.preload_environment_art(_bank_was)
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["venice"]
	var level: Level.LevelData = Level.parse_ascii_map(["S"], ".", false)
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(3.0, def.theme, StoryMaps.THEMES[def.theme])
	return World.new(level, palette)


## `World.prototype.hidesSpot.call({ entities: things, player }, gx, gy, box, ignore)`.
static func _hides(w: World, things: Array[Entity], player: Zampano, gx: float, gy: float, box: Depth.Rect,
		ignore: Array[Entity] = []) -> bool:
	var entities_was: Array[Entity] = w.entities
	var player_was: Zampano = w.player
	w.entities = things
	w.player = player
	var hidden: bool = w.hides_spot(gx, gy, box, ignore)
	w.entities = entities_was
	w.player = player_was
	return hidden


static func _free_stand_in(w: World) -> void:
	w.destroy()
	w.root.free()


# ------------------------------------------------------------------ places

## `PLACES[stage]`: the stage's named places, as ch3.gd reads them (VENICE_PLACES, M: ST_MARKS_PLACES, L: LIDO_PLACES).
static func _places(stage: String) -> Dictionary:
	match stage:
		"venice":
			return Ch3.VENICE_PLACES
		"stMarks":
			return Ch3.M
		"lido":
			return Ch3.L
	return {}


## A point: a place of ch3.gd's tables (a Vec2, the TS's very object) or a point the plan's data writes `{ x, y }`.
static func _point(v: Variant) -> SvProjection.Vec2:
	if v is SvProjection.Vec2:
		return v
	var d: Dictionary = v
	return SvProjection.Vec2.new(float(d["x"]), float(d["y"]))


## A marker ('S' the start), a named place (NAME, or NAMEk of an array), or a point (`at(stage, ref)`); null (and a
## failure) for none, the TS's throw.
func _at(stage: String, ref: Variant) -> SvProjection.Vec2:
	if not ref is String:
		return _point(ref)
	var level: Level.LevelData = (_built[stage] as Built).level
	if ref == "S":
		return SvProjection.Vec2.new(level.start.i + 0.5, level.start.j + 0.5)
	var m: Level.TilePoint = level.markers.get(ref)
	if m != null:
		return SvProjection.Vec2.new(m.i + 0.5, m.j + 0.5)
	var places: Dictionary = _places(stage)
	if places.has(ref):
		return _point(places[ref])
	var k: RegExMatch = RegEx.create_from_string("^([A-Z_]+?)([0-9]+)\\z").search(ref)
	var list: Variant = places.get(k.get_string(1)) if k != null else null
	var n: int = int(k.get_string(2)) if k != null else -1
	if not list is Array or n >= (list as Array).size():
		check(false, "%s: no place %s" % [stage, ref])
		return null
	return _point(list[n])


## Every named place of a stage, arrays spread (NAME0, NAME1...): [name, point] pairs.
static func _places_of(stage: String) -> Array:
	var out: Array = []
	var places: Dictionary = _places(stage)
	for name: String in places:
		var v: Variant = places[name]
		if v is Array:
			for k: int in (v as Array).size():
				out.append(["%s%d" % [name, k], _point(v[k])])
		else:
			out.append([name, _point(v)])
	return out


static func _spots(stage: String) -> Array:
	return StoryMaps.VENICE_PLAN["LEVEL3_SPOTS"][stage]


static func _lines(stage: String) -> Array:
	return StoryMaps.VENICE_PLAN["LEVEL3_LINES"][stage]


static func _says(stage: String) -> Array:
	return StoryMaps.VENICE_PLAN["LEVEL3_SAYS"][stage]


## A spot's `scenes`, [] when it has none.
static func _scenes(s: Dictionary) -> Array:
	var v: Variant = s.get("scenes")
	return v if v is Array else []


# ---------------------------------------------- describe("level 3's stages: their buildings (systems/world/buildings.ts)")

func test_stands_every_building_on_its_own_footprint_in_the_zone_the_stages_are_drawn_with_houses_on_walls_ships_and_boats_on_open_water() -> void:
	for k: String in STAGES:
		check_eq(Buildings.building_problems(StoryMaps.STORY_MAPS[k].rows, (_built[k] as Built).buildings, Buildings.VENICE_ZONE),
			[] as Array[String], k)
	for k: String in STAGES:
		for b: Buildings.BuildingPlacement in (_built[k] as Built).buildings:
			check_eq(Buildings.BUILDINGS[b.kind].zone, Buildings.VENICE_ZONE, "%s %s" % [k, b.kind])
	var water: int = 0
	for b: Buildings.BuildingPlacement in (_built["venice"] as Built).buildings:
		if Buildings.BUILDINGS[b.kind].water:
			water += 1
	check(water >= 10, "venice: %d ships and boats" % water)


func test_leaves_no_bare_masonry_every_wall_tile_is_under_a_building_or_drawn_as_a_wall_block_beside_walkable_ground() -> void:
	for k: String in STAGES:
		var b: Built = _built[k]
		var under: Dictionary[String, bool] = {}
		for p: Buildings.BuildingPlacement in b.buildings:
			for t: Buildings.FootprintTile in Buildings.footprint_tiles(p):
				under["%d,%d" % [int(t.i), int(t.j)]] = true
		var bare: Array[String] = []
		for j: int in b.map.height:
			for i: int in b.map.width:
				if b.map.ground_at(i, j) == Tiles.Ground.WALL and not under.has("%d,%d" % [i, j]) \
						and not _near_walkable(b.map, i, j):
					bare.append("(%d, %d)" % [i, j])
		check_eq(bare, [] as Array[String], k)


## A drawn hull is wider than its footprint's beam, and a 'G' (a 72 px galley on one tile) about two tiles wide
## (scripts/venice/vplan.py ships_touching, the same rule).
func test_draws_no_ship_into_another_a_tile_of_water_between_two_ships_footprints_two_between_a_galley_at_anchor_and_any_ship() -> void:
	for k: String in STAGES:
		var b: Built = _built[k]
		# Each ship: [name, tiles ([i, j] pairs), gap].
		var ships: Array = []
		for p: Buildings.BuildingPlacement in b.buildings:
			if not Buildings.BUILDINGS[p.kind].water:
				continue
			var tiles: Array = []
			for t: Buildings.FootprintTile in Buildings.footprint_tiles(p):
				tiles.append([t.i, t.j])
			ships.append(["%s@%s,%s" % [p.kind, JsNumber.to_str(p.i), JsNumber.to_str(p.j)], tiles, 2.0])
		for p: GameMap.MapProp in b.map.props:
			if p.kind == "galley":
				ships.append(["G@%d,%d" % [p.i, p.j], [[float(p.i), float(p.j)]], 3.0])
		var touching: Array[String] = []
		for n: int in ships.size():
			var a: Array = ships[n]
			for m: int in range(n + 1, ships.size()):
				var c: Array = ships[m]
				var dist: float = INF
				for t: Array in a[1]:
					for u: Array in c[1]:
						dist = JsMath.min(dist, JsMath.max(absf(float(t[0]) - float(u[0])), absf(float(t[1]) - float(u[1]))))
				if dist < JsMath.max(float(a[2]), float(c[2])):
					touching.append("%s %s (%s)" % [a[0], c[0], JsNumber.to_str(dist)])
		check_eq(touching, [] as Array[String], k)


func test_keeps_every_kind_of_the_zone_small_enough_to_draw_and_tall_enough_to_read_a_plus_b_at_most_12_height_at_least_12() -> void:
	var kinds: Array[String] = []
	for kind: String in Buildings.BUILDINGS:
		if Buildings.BUILDINGS[kind].zone == Buildings.VENICE_ZONE:
			kinds.append(kind)
	check(kinds.size() > 40, "%d kinds" % kinds.size())
	for kind: String in kinds:
		var d: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		check(d.a + d.b <= 12, "%s: a + b %s" % [kind, JsNumber.to_str(d.a + d.b)])
		check(d.height >= 12, "%s: height %s" % [kind, JsNumber.to_str(d.height)])


func test_gives_each_stage_one_floor_design_the_same_in_both_banks_naming_only_frames_the_zone_has() -> void:
	for k: String in STAGES:
		var b: Built = _built[k]
		var designs: Array = []
		for pair: Array in _banks:
			var bank: String = pair[0]
			var manifest: Dictionary = pair[1]
			var dv: Variant = (manifest["floorDesigns"] as Dictionary).get("3:" + k)
			check(dv != null, "%s 3:%s" % [bank, k])
			if dv == null:
				designs.append(null)
				continue
			var d: Dictionary = dv
			check_eq(d["environment"], Buildings.VENICE_ZONE, "%s 3:%s: environment" % [bank, k])
			check_eq([d["width"], d["height"]], [float(b.map.width), float(b.map.height)], "%s 3:%s: size" % [bank, k])
			var frames: Dictionary = ((manifest["zones"] as Dictionary)[Buildings.VENICE_ZONE] as Dictionary)["frames"]
			var tiles: Dictionary = d["tiles"]
			var named: Dictionary = {}
			for f: Variant in tiles.values():
				named[f] = true
			for f: Variant in named:
				check(frames.has(f), "%s 3:%s %s" % [bank, k, str(f)])
			# The ground under every building is floored (it shows where a drawing leaves its footprint open:
			# core/assets/environment.ts floorFrameForGround), the floor round it.
			var width: int = b.map.width
			var bare: Array[String] = []
			for p: Buildings.BuildingPlacement in b.buildings:
				if Buildings.BUILDINGS[p.kind].water:
					continue
				for t: Buildings.FootprintTile in Buildings.footprint_tiles(p):
					if not tiles.has(str(int(t.j * width + t.i))):
						bare.append("%s (%s, %s)" % [p.kind, JsNumber.to_str(t.i), JsNumber.to_str(t.j)])
			check_eq(bare, [] as Array[String], "%s 3:%s" % [bank, k])
			designs.append(d)
		check(designs[0] == designs[1], "3:%s: the same design in both banks" % k)
	for pair: Array in _banks:
		for gone: String in ["3:lidoCamp", "3:lidoLanding"]:
			check(not ((pair[1] as Dictionary)["floorDesigns"] as Dictionary).has(gone), "%s: %s gone" % [pair[0], gone])


# ---------------------------------------------- the labels (core/assets/placeholders/buildingArt.ts)

## Where a stage's labels can be read (`readable(stage)`; see the TS's comment): what the camera can bring into view,
## World.walkableBounds(4) over the map's own bounds (those of its ground tiles), grown by CAMERA.BOUNDS_MARGIN and, at
## the top, by a story stage's reach past it (CAMERA.STORY_TOP_REACH), less the HUD's band along the top of the view
## (STORY.GOAL_POINTER.VISIBLE_TOP) and its strip along the bottom (VISIBLE_BOTTOM). Returns [ground, walkable,
## readable] (the first two the TS's intermediate values).
func _readable(w: World, stage: String) -> Array[Depth.Rect]:
	var map: GameMap = (_built[stage] as Built).map
	var x0: float = INF
	var y0: float = INF
	var x1: float = -INF
	var y1: float = -INF
	for j: int in map.height:
		for i: int in map.width:
			if map.ground_at(i, j) == Tiles.Ground.VOID:
				continue
			var top: SvProjection.Vec2 = SvProjection.grid_to_screen(i, j)
			x0 = JsMath.min(x0, top.x - 16)
			x1 = JsMath.max(x1, top.x + 16)
			y0 = JsMath.min(y0, top.y - 6)
			y1 = JsMath.max(y1, top.y + 16)
	var ground: Depth.Rect = Depth.Rect.new(x0, y0, x1 - x0, y1 - y0)
	# `World.prototype.walkableBounds.call({ map, mapRenderer: { bounds } }, 4)`.
	var map_was: GameMap = w.map
	var bounds_was: Depth.Rect = w.map_renderer.bounds
	w.map = map
	w.map_renderer.bounds = ground
	var b: Depth.Rect = w.walkable_bounds(4)
	w.map = map_was
	w.map_renderer.bounds = bounds_was
	var m: float = Config.CAMERA.BOUNDS_MARGIN
	var reach: float = Config.CAMERA.STORY_TOP_REACH
	var top_y: float = b.y - m - reach + Config.STORY.GOAL_POINTER.VISIBLE_TOP
	var view: Depth.Rect = Depth.Rect.new(b.x - m, top_y, b.w + 2 * m,
		b.y + b.h + m - Config.STORY.GOAL_POINTER.VISIBLE_BOTTOM - top_y)
	return [ground, b, view]


## How much of each labelled block's label shows on a stage (`labelsSeen`; see the TS's comment): the blocks drawn as the
## game draws them (each 16 px column sorted at its own front edge, back to front), each pixel of a label counted as seen
## when its own block is drawn last there and it lies where a label can be read. `shown`: the pixels inside `view`.
func _labels_seen(placements: Array[Buildings.BuildingPlacement], view: Depth.Rect, blocks: Dictionary) -> Array[Seen]:
	var geo: Array[Geo] = []
	for p: Buildings.BuildingPlacement in placements:
		var g: Geo = Geo.new()
		g.p = p
		g.def = Buildings.BUILDINGS[p.kind]
		g.f = Buildings.block_frame(g.def)
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(p.i + g.def.a, p.j + g.def.b)
		g.x = s.x - g.f.anchor_x
		g.y = s.y - g.f.anchor_y
		if not blocks.has(p.kind):
			blocks[p.kind] = [BuildingArt.draw_building_placeholder(p.kind, g.def),
				BuildingArt.draw_building_placeholder(p.kind, g.def, GLYPHS)]
		g.bare = blocks[p.kind][0]
		g.labelled = blocks[p.kind][1]
		geo.append(g)
	var pieces: Array[Piece] = []
	for n: int in geo.size():
		var g: Geo = geo[n]
		var list: Array[Buildings.BuildingPiece] = Buildings.building_pieces(g.p.i, g.p.j, g.def, g.f.w, g.f.h)
		for k: int in list.size():
			var pc: Piece = Piece.new()
			pc.x0 = list[k].x0
			pc.x1 = list[k].x1
			pc.gx = list[k].gx
			pc.gy = list[k].gy
			pc.n = n
			pc.id = n * 100 + k
			pieces.append(pc)
	StableSort.sort(pieces, func(a: Piece, b: Piece) -> float:
		if absf(a.gx + a.gy - b.gx - b.gy) > 1e-6:
			return a.gx + a.gy - b.gx - b.gy
		if absf(a.gx - b.gx) > 1e-6:
			return a.gx - b.gx
		return float(a.id - b.id))
	var x0: float = INF
	var y0: float = INF
	var right: float = -INF
	var bottom: float = -INF
	for g: Geo in geo:
		x0 = JsMath.min(x0, g.x)
		y0 = JsMath.min(y0, g.y)
		right = JsMath.max(right, g.x + g.f.w)
		bottom = JsMath.max(bottom, g.y + g.f.h)
	var W: int = int(right - x0)
	var H: int = int(bottom - y0)
	var owner: PackedInt32Array = PackedInt32Array()
	owner.resize(W * H)
	owner.fill(-1)
	for pc: Piece in pieces:
		var g: Geo = geo[pc.n]
		var fw: int = g.bare.w
		var base: int = int(g.x - x0)
		var row0: int = int(g.y - y0)
		for x: int in range(int(pc.x0), int(pc.x1)):
			for y: int in int(g.f.h):
				# `g.bare.get(x, y) >>> 24`: the pixel's alpha (the buffer's words, read directly).
				if (g.bare.data[y * fw + x] >> 24) & 0xFF != 0:
					owner[(row0 + y) * W + base + x] = pc.n
	var out: Array[Seen] = []
	for n: int in geo.size():
		var g: Geo = geo[n]
		var l: Seen = Seen.new()
		var fw: int = g.bare.w
		for y: int in int(g.f.h):
			for x: int in int(g.f.w):
				if g.labelled.data[y * fw + x] == g.bare.data[y * fw + x]:
					continue
				l.ink += 1
				var sx: float = g.x + x
				var sy: float = g.y + y
				if sx < view.x or sx >= view.x + view.w or sy < view.y or sy >= view.y + view.h:
					continue
				l.shown += 1
				if owner[int(sy - y0) * W + int(sx - x0)] == n:
					l.seen += 1
		l.p = g.p
		l.text = BuildingArt.layout_label(g.p.kind, g.def, GLYPHS).text
		out.append(l)
	return out


## `all`: every stage's labels seen, its stage noted (computed once, as the TS's describe does).
func _all_seen() -> Array[Seen]:
	if _all == null:
		var out: Array[Seen] = []
		var blocks: Dictionary = {}
		var w: World = _stand_in()
		for k: String in STAGES:
			for l: Seen in _labels_seen((_built[k] as Built).buildings, _readable(w, k)[2], blocks):
				l.stage = k
				out.append(l)
		_free_stand_in(w)
		_all = out
	var all: Array[Seen] = []
	all.assign(_all)
	return all


## A label shows only on a block: a kind with no delivered drawing (`delivered`, the vibrant bank's buildings supplement;
## both banks hold the same drawings). The first delivery (2026-12-15) drew every kind level 3 places, so none of its
## blocks shows today (docs/BACKLOG.md, 6.11): these checks hold for a kind a later plan places before its drawing
## comes, each block measured among all the stage's blocks (a drawing in front taken as its block's box).
func _blocks() -> Array[Seen]:
	var out: Array[Seen] = []
	for l: Seen in _all_seen():
		if not _delivered.has(l.p.kind):
			out.append(l)
	return out


func _named() -> Array[Seen]:
	var out: Array[Seen] = []
	for l: Seen in _blocks():
		if l.ink > 0 and _vh.search(l.p.kind) == null:
			out.append(l)
	return out


func _houses() -> Array[Seen]:
	var out: Array[Seen] = []
	for l: Seen in _blocks():
		if l.ink > 0 and _vh.search(l.p.kind) != null:
			out.append(l)
	return out


static func _seen_at(l: Seen) -> String:
	return "%s %s at (%s, %s) [%s]: %d of %d px" % [l.stage, l.p.kind, JsNumber.to_str(l.p.i), JsNumber.to_str(l.p.j),
		"/".join(PackedStringArray(l.text)), l.seen, l.ink]


func test_labels_a_block_only_where_no_drawing_is_delivered_both_banks_the_same_drawings() -> void:
	var inked: int = 0
	for l: Seen in _all_seen():
		if l.ink > 0:
			inked += 1
	check(inked > 80, "%d labelled blocks" % inked)
	var a: Array = _other.keys()
	var b: Array = _delivered.keys()
	a.sort()
	b.sort()
	check_eq(a, b)


func test_shows_every_name_whole_where_it_can_be_read_or_hides_it_whole_behind_a_block_in_front_or_the_hud_never_a_part_of_it() -> void:
	for l: Seen in _named():
		check(l.seen == l.ink or l.seen == 0, _seen_at(l))


## sanMarcoCanonica stands between the Basilica (+j) and the Doge's palace (+i), both taller: no wall of it shows, and
## only a strip of its roof.
func test_shows_every_named_kind_whole_at_one_place_at_least_but_the_canons_house() -> void:
	var hidden: Array[String] = ["sanMarcoCanonica"]
	var named: Array[Seen] = _named()
	var kinds: Dictionary = {}
	for l: Seen in named:
		kinds[l.p.kind] = true
	for kind: String in kinds:
		var whole: bool = false
		for l: Seen in named:
			if l.p.kind == kind and l.seen == l.ink:
				whole = true
		check_eq(whole, not hidden.has(kind), kind)


func test_shows_house_whole_on_most_houses_where_it_can_be_read_on_their_roofs_a_taller_house_or_a_landmark_in_front_hides_a_corner_of_a_few() -> void:
	var in_view: Array[Seen] = []
	for l: Seen in _houses():
		if l.shown == l.ink:
			in_view.append(l)
	var whole: int = 0
	var part: PackedStringArray = PackedStringArray()
	for l: Seen in in_view:
		if l.seen == l.ink:
			whole += 1
		else:
			part.append(_seen_at(l))
	check(whole >= ceili(in_view.size() * 0.8), "\n".join(part))


# ---------------------------------------------- the places its scenes use (content/campaign/chapters/ch3.ts)

## [name, point] of every marker and named place the first places test walks: S, the markers, the places.
func _all_places(k: String) -> Array:
	var level: Level.LevelData = (_built[k] as Built).level
	var all: Array = [["S", _at(k, "S")]]
	for m: String in level.markers:
		all.append([m, _at(k, m)])
	all.append_array(_places_of(k))
	return all


func test_has_every_marker_and_named_place_on_walkable_ground_the_start_reaches() -> void:
	for k: String in STAGES:
		var b: Built = _built[k]
		for pair: Array in _all_places(k):
			var p: SvProjection.Vec2 = pair[1]
			var i: int = floori(p.x)
			var j: int = floori(p.y)
			check(b.map.is_walkable(i, j), "%s %s" % [k, pair[0]])
			check(b.reach[b.map.index(i, j)] >= 0, "%s %s" % [k, pair[0]])


func test_lists_every_named_place_among_the_spots_it_checks() -> void:
	var lead: RegEx = RegEx.create_from_string("^LEAD[0-9]+\\z")
	for k: String in STAGES:
		var names: Dictionary = {}
		for s: Dictionary in _spots(k):
			names[s["name"]] = true
		for pair: Array in _places_of(k):
			var name: String = pair[0]
			check(names.has(name) or lead.search(name) != null, "%s %s" % [k, name])


func test_stands_everyone_where_his_body_has_room_and_no_building_wall_or_tall_thing_drawn_in_front_of_him_covers_him() -> void:
	var id_was: int = Entity._next_id
	var w: World = _stand_in()
	var wrong: Array[String] = []
	for k: String in STAGES:
		var b: Built = _built[k]
		var things: Array[Entity] = _things(b)
		for s: Dictionary in _spots(k):
			var p: SvProjection.Vec2 = _at(k, s["name"])
			var clear: float = s["clear"]
			if b.map.circle_blocked(p.x, p.y, clear - 0.05):
				wrong.append("%s %s (%s): less than %s tiles of room" % [k, s["name"], s["who"], JsNumber.to_str(clear)])
			var boxes: Array[Depth.Rect] = []
			if s["who"] == "man":
				boxes = MAN
			elif s["who"] == "dog":
				boxes = [Actor.CAST_BOX]
			for box: Depth.Rect in boxes:
				if _hides(w, things, null, p.x, p.y, box):
					wrong.append("%s %s (%s): hidden" % [k, s["name"], s["who"]])
		_free_things(things)
	check_eq(wrong, [] as Array[String])
	_free_stand_in(w)
	Entity._next_id = id_was


func test_walks_every_scripted_straight_line_on_open_ground_a_man_at_0_45_a_dog_at_0_25() -> void:
	for k: String in STAGES:
		for line: Dictionary in _lines(k):
			var r: float = MAN_RADIUS if line["who"] == "man" else Actor.CAST_RADIUS
			var points: Array = line["points"]
			var pts: Array[SvProjection.Vec2] = []
			for p: Variant in points:
				pts.append(_at(k, p))
			for n: int in range(1, pts.size()):
				var a: SvProjection.Vec2 = pts[n - 1]
				var b: SvProjection.Vec2 = pts[n]
				check((_built[k] as Built).map.line_clear(a.x, a.y, b.x, b.y, r),
					"%s %s: %s -> %s" % [k, line["name"], str(points[n - 1]), str(points[n])])


# ---------------------------------------------- describe('level 3: who speaks where (the tableau rule)')

## Zampano is in the middle of the view: a speaker within 5 tiles across (gx - gy, 80 px) and 192 px up or down of him
## is on the narrowest screen with him.
func test_keeps_every_speaker_on_the_screen_with_zampano_where_the_script_has_him() -> void:
	for k: String in STAGES:
		for s: Dictionary in _says(k):
			var a: SvProjection.Vec2 = _at(k, s["at"])
			var p: SvProjection.Vec2 = _at(k, s["player"])
			var dh: float = a.x - a.y - (p.x - p.y)
			var dsy: float = (a.x + a.y - (p.x + p.y)) * 8
			var label: String = "%s %s: %s" % [s["scene"], s["speaker"], s["text"]]
			check(absf(dh) <= 5, label)
			check(absf(dsy) <= 192, label)


## The tableau tests' first hidesSpot calls: [stage, man, box, scene, speaker, at, hidden] in the TS's order, and how many.
func _dog_calls() -> Array:
	var id_was: int = Entity._next_id
	var w: World = _stand_in()
	var calls: Array = []
	for k: String in STAGES:
		var dogs: Dictionary = {}
		for s: Dictionary in _spots(k):
			if s["who"] == "dog":
				dogs[s["name"]] = true
		for man: Dictionary in _spots(k):
			if man["who"] != "man" or _scenes(man).is_empty():
				continue
			var p: SvProjection.Vec2 = _at(k, man["name"])
			var s0: SvProjection.Vec2 = SvProjection.grid_to_screen(p.x, p.y)
			for bi: int in MAN.size():
				var box: Depth.Rect = MAN[bi]
				var entity: TallThing = TallThing.new(p.x, p.y, 0, Depth.Rect.new(s0.x + box.x, s0.y + box.y, box.w, box.h))
				var things: Array[Entity] = [entity]
				for say: Dictionary in _says(k):
					if not _scenes(man).has(say["scene"]) or not say["at"] is String or not dogs.has(say["at"]):
						continue
					var d: SvProjection.Vec2 = _at(k, say["at"])
					calls.append([k, man["name"], bi, say["scene"], say["speaker"], say["at"],
						_hides(w, things, null, d.x, d.y, Actor.CAST_BOX)])
				entity.free()
	_free_stand_in(w)
	Entity._next_id = id_was
	return calls


## A man (120 px, three times a dog's height) fades for Zampano only, like a house: one stood in front of a dog who
## speaks would hide him while he talks. Every man who stands on the stage in the scene (Level3Spot.scenes; not a point
## he only passes) counts, as a venetian and as a knight.
func test_stands_no_man_in_front_of_a_dog_who_speaks_in_his_scene_covering_him() -> void:
	var wrong: Dictionary = {}
	var calls: Array = _dog_calls()
	for c: Array in calls:
		if c[6]:
			wrong["%s %s at %s: hidden by the man at %s" % [c[3], c[4], c[5], c[1]]] = true
	check_eq(wrong.keys(), [])
	check(calls.size() > 20, "%d checked" % calls.size())


## The second tableau test's hidesSpot calls: [stage, back, front, fbox, bbox, hidden] in the TS's order, and the pairs.
func _man_calls() -> Array:
	var id_was: int = Entity._next_id
	var w: World = _stand_in()
	var calls: Array = []
	var pairs: int = 0
	for k: String in STAGES:
		var men: Array[Dictionary] = []
		for s: Dictionary in _spots(k):
			if s["who"] == "man" and not _scenes(s).is_empty():
				men.append(s)
		var same: Dictionary = {}
		for m: Dictionary in men:
			same[m["name"]] = m["name"]
		for line: Dictionary in _lines(k):
			var names: Array[String] = []
			for p: Variant in line["points"]:
				if p is String:
					names.append(p)
			for n: String in names:
				if not same.has(n):
					same[n] = n
			for n: String in names.slice(1):
				same[_root(same, n)] = _root(same, names[0])
		for back: Dictionary in men:
			for front: Dictionary in men:
				if is_same(back, front) or _root(same, back["name"]) == _root(same, front["name"]):
					continue
				var shared: bool = false
				for c: Variant in _scenes(back):
					if _scenes(front).has(c):
						shared = true
				if not shared:
					continue
				pairs += 1
				var p: SvProjection.Vec2 = _at(k, front["name"])
				var q: SvProjection.Vec2 = _at(k, back["name"])
				var s0: SvProjection.Vec2 = SvProjection.grid_to_screen(p.x, p.y)
				for fi: int in MAN.size():
					for bi: int in MAN.size():
						var fbox: Depth.Rect = MAN[fi]
						var entity: TallThing = TallThing.new(p.x, p.y, 0,
							Depth.Rect.new(s0.x + fbox.x, s0.y + fbox.y, fbox.w, fbox.h))
						var things: Array[Entity] = [entity]
						calls.append([k, back["name"], front["name"], fi, bi, _hides(w, things, null, q.x, q.y, MAN[bi])])
						entity.free()
	_free_stand_in(w)
	Entity._next_id = id_was
	return [calls, pairs]


## The TS's `root(n)`: the name `n`'s line's first name, through `same`.
static func _root(same: Dictionary, n: String) -> String:
	return n if same.get(n) == n or not same.has(n) else _root(same, same[n])


## Nor one man in front of another in the same scene: a crowd of 120 px men in a heap reads as one pile, the one who
## weeps or chants lost in it (3.3's first Venetian moved, its cantor). Two spots of one scripted man's lines (his
## patrol's two ends, the seller's way) are one man.
func test_stands_no_man_in_front_of_another_man_of_his_scene_covering_him_the_crowd_the_cantor() -> void:
	var got: Array = _man_calls()
	var wrong: Dictionary = {}
	for c: Array in got[0]:
		if c[5]:
			wrong["%s the man at %s hidden by the man at %s" % [c[0], c[1], c[2]]] = true
	check_eq(wrong.keys(), [])
	check(int(got[1]) > 40, "%d pairs" % int(got[1]))


## ch3.gd's text: the Godot chapter's (godot/src/content/campaign/chapters/ch3.gd).
static func _ch3_gd() -> String:
	return FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join(
		"src/content/campaign/chapters/ch3.gd"))


## The TS test's `said` (every line said in 3.1-3.4 by somebody but Zampano or the voice, "<scene> <speaker> <text>")
## read from ch3.gd's text: a sub-level's id is SubLevelDef.new's first argument, a line said `S.say("name",
## "text"` (the TS's `say('name', 'text'`), its text unescaped as GDScript writes it.
static func _said_gd(src: String) -> Array[String]:
	return _said_by(src, "\\bSubLevelDef\\.new\\(\\s*\"(3\\.[0-9])\"",
		"(?<![.\\w])S\\.say\\(\"(\\w+)\",\\s*\"((?:[^\"\\\\\\n\\r]|\\\\.)*)\"", 2)


## The source cut at each sub-level's id (`split` with its capture: [before, id, text, id, text...]), then every match
## of `say` in each sub-level's text but Zampano's and the voice's: "<id> <speaker> <the group `text` of the match>".
static func _said_by(src: String, id_pattern: String, say_pattern: String, text: int) -> Array[String]:
	var scenes: Array[String] = []
	var last: int = 0
	for m: RegExMatch in RegEx.create_from_string(id_pattern).search_all(src):
		scenes.append(src.substr(last, m.get_start() - last))
		scenes.append(m.get_string(1))
		last = m.get_end()
	scenes.append(src.substr(last))
	var say: RegEx = RegEx.create_from_string(say_pattern)
	var said: Array[String] = []
	var n: int = 1
	while n < scenes.size():
		for m: RegExMatch in say.search_all(scenes[n + 1]):
			if m.get_string(1) == "zampano" or m.get_string(1) == "voice":
				continue
			var line: String = m.get_string(text)
			said.append("%s %s %s" % [scenes[n], m.get_string(1), line.c_unescape() if text == 2 else line])
		n += 2
	return said


## The TS's `listed`: the lines LEVEL3_SAYS lists with a text, the crowd, the cantor and the council aside, "<scene>
## <speaker> <text up to its first '...'>" (JS's `trim()`: CardTiming._js_trim, the port's).
static func _listed() -> Array[String]:
	var listed: Array[String] = []
	var crowd: RegEx = RegEx.create_from_string("^(crowd|cantor|council)")
	for k: String in STAGES:
		for s: Dictionary in _says(k):
			var text: String = s["text"]
			if text == "" or crowd.search(s["speaker"]) != null:
				continue
			listed.append("%s %s %s" % [s["scene"], s["speaker"], CardTiming._js_trim(text.split("...")[0])])
	return listed


## The lines said, read from ch3.gd: the Godot chapter (the TS test reads ch3.ts; ch3.gd says the same lines in the same
## order: `test_ch3_gd_says_the_lines_ch3_ts_says`).
## The lines SV-Bowl prompt 04 cut or rewrote on purpose (the kit's copy for 3.1 to 3.4), as the TS's plan data and fixture hold them
## ("<scene> <speaker> <the line's start>"): the new line that takes the place of the old one in the same order, or "" for a line that
## is no longer said (a cut, or one that is now an objective or a notice). The plan data (`data/plans/venice.json`, written by
## scripts/venice/) and the fixture stay the TS's; the places where the lines are said, which the plan checks, are the same.
const CHANGED_LINES: Array = [
	["3.1 sbrimbrulon STAY BEHIND ME", ""],
	["3.2 marshal I SIGNED IT MYSELF", "3.2 marshal I SIGNED FOR 85,000 MARKS. WHERE IS MY ARMY?"],
	["3.2 marshal A MARK IS NOT A COIN", ""],
	["3.2 marshal THE WHOLE ARMY DID NOT COME", ""],
	["3.2 sbrimbrulon THE DOGE HAS MEN ON THE ISLAND", ""],
	["3.2 sbrimbrulon A FULL BOWL", ""],
	["3.2 marshal AGAIN. THIS TIME THE GREAT LORDS", ""],
	["3.2 marshal SIX TENTS", "3.2 marshal SIX TENTS? THE WHOLE ISLAND, LITTLE KNIGHT."],
	["3.2 marshal THEN ONE OF US IS WRONG", "3.2 marshal THEN ONE OF US IS WRONG, AND IT IS NOT THE ONE WHO SIGNED."],
	["3.3 marshal I WAS AT THE FRONT", "3.3 marshal NO MONEY. JUST A PLEA FOR JERUSALEM. TAKE MY PLACE."],
	["3.3 marshal THAT IS HOW IT WAS", "3.3 marshal THEY PROMISED THE SHIPS. WE PROMISED THE MONEY."],
	["3.4 doge YOU ORDERED SHIPS", ""],
	["3.4 doge AND UNTIL YOU PAY", "3.4 doge UNTIL YOU PAY, NOBODY LEAVES. NOT A LOAF CROSSES THE LAGOON."],
	["3.4 sbrimbrulon THE DOGE SAYS NO BREAD", ""],
	["3.4 sbrimbrulon HALF A LOAF TODAY", "3.4 sbrimbrulon HALF A LOAF FOR US. WHO'S THAT SELLER TAKING THE REST TO?"],
	["3.4 doge I AM OLD AND I CANNOT SEE", "3.4 doge I AM OLD AND BLIND. I WILL GO. SOMEBODY HAS TO STEER."],
]


## A TS list (the fixture's `said` or `listed`, the plan's `_listed()`) with CHANGED_LINES applied: a line that starts with a changed
## one is replaced by the new line, or dropped.
static func _changed(lines: Array) -> Array[String]:
	var out: Array[String] = []
	for l: Variant in lines:
		var line: String = str(l)
		var kept: bool = true
		for c: Array in CHANGED_LINES:
			if line.begins_with(str(c[0])):
				kept = false
				if str(c[1]) != "":
					out.append(str(c[1]))
				break
		if kept:
			out.append(line)
	return out


func test_lists_every_line_said_in_3_1_to_3_4_by_somebody_on_the_stage_and_only_those() -> void:
	var said: Array[String] = _said_gd(_ch3_gd())
	# Pierre follows him at 1.6 from the end of his walk in 3.1 (the call after it): said beside him.
	var beside: Array[String] = ["3.1 sbrimbrulon NOW TURN AROUND"]
	var listed: Array[String] = _changed(_listed())
	var prefixes: Array[String] = listed + beside
	var unlisted: Array[String] = []
	for l: String in said:
		var found: bool = false
		for p: String in prefixes:
			if l.begins_with(p):
				found = true
		if not found:
			unlisted.append(l)
	check_eq(unlisted, [] as Array[String])
	for p: String in listed:
		var count: int = 0
		for l: String in said:
			if l.begins_with(p):
				count += 1
		check(count >= 1, p)
	check_eq(said.size(), listed.size() + beside.size())


# ------------------------------------------------------------------ the fixtures (venice_plan.dump.ts)

static func _rect_row(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]


## Rows compared one by one (exactly: `==` on numbers is bit equality but for -0, which no row holds), the first few
## differences reported.
func _check_rows(got: Array, want: Array, label: String) -> void:
	check_eq(got.size(), want.size(), label + ": rows")
	var wrong: int = 0
	for n: int in mini(got.size(), want.size()):
		if str(got[n]) != str(want[n]) or got[n] != want[n]:
			wrong += 1
			if wrong <= 5:
				check_eq(got[n], want[n], "%s: row %d" % [label, n])
	check_eq(wrong, 0, label + ": rows that differ")


func test_fixture_labels() -> void:
	var fx: Dictionary = Fixtures.load("venice_plan/labels")
	var got_delivered: Array = _delivered.keys()
	got_delivered.sort()
	var got_other: Array = _other.keys()
	got_other.sort()
	check_eq(got_delivered, fx["delivered"], "the drawings delivered (vibrant)")
	check_eq(got_other, fx["other"], "the drawings delivered (current)")
	var w: World = _stand_in()
	var all: Array[Seen] = _all_seen()
	for k: String in STAGES:
		var want: Dictionary = fx["stages"][k]
		var r: Array[Depth.Rect] = _readable(w, k)
		check_eq(_rect_row(r[0]), want["ground"], k + ": the ground's bounds")
		check_eq(_rect_row(r[1]), want["walkable"], k + ": walkableBounds(4)")
		check_eq(_rect_row(r[2]), want["readable"], k + ": readable")
		var rows: Array = []
		for l: Seen in all:
			if l.stage == k:
				var text: Array = []
				text.assign(l.text)
				rows.append([l.p.kind, l.p.i, l.p.j, text, float(l.ink), float(l.seen), float(l.shown)])
		_check_rows(rows, want["rows"], k + ": labelsSeen")
	_free_stand_in(w)


func test_fixture_places_spots_and_lines() -> void:
	var fx: Dictionary = Fixtures.load("venice_plan/places")
	var id_was: int = Entity._next_id
	var w: World = _stand_in()
	var boxes: Array[Depth.Rect] = [MAN[0], MAN[1], Actor.CAST_BOX]
	for k: String in STAGES:
		var b: Built = _built[k]
		var want: Dictionary = fx[k]
		# The places: the markers in the fixture's order (Object.keys: '0'..'9' ascending; Godot keeps the rows' order).
		var level_names: Array = ["S"]
		var markers: Array = b.level.markers.keys()
		StableSort.sort(markers, func(x: String, y: String) -> float: return float(int(x) - int(y)))
		level_names.append_array(markers)
		var rows: Array = []
		var names: Array = level_names.duplicate()
		for pair: Array in _places_of(k):
			names.append(pair[0])
		for name: String in names:
			var p: SvProjection.Vec2 = _at(k, name)
			var i: int = floori(p.x)
			var j: int = floori(p.y)
			rows.append([name, p.x, p.y, 1.0 if b.map.is_walkable(i, j) else 0.0, float(b.reach[b.map.index(i, j)])])
		_check_rows(rows, want["places"], k + ": places")
		var things: Array[Entity] = _things(b)
		rows = []
		for s: Dictionary in _spots(k):
			var p: SvProjection.Vec2 = _at(k, s["name"])
			var row: Array = [s["name"], s["who"], s["clear"], p.x, p.y]
			for r: float in ROOM:
				row.append(1.0 if b.map.circle_blocked(p.x, p.y, float(s["clear"]) + r) else 0.0)
			for box: Depth.Rect in boxes:
				row.append(1.0 if _hides(w, things, null, p.x, p.y, box) else 0.0)
			rows.append(row)
		_check_rows(rows, want["spots"], k + ": spots")
		_free_things(things)
		rows = []
		for line: Dictionary in _lines(k):
			var r: float = MAN_RADIUS if line["who"] == "man" else Actor.CAST_RADIUS
			var points: Array = line["points"]
			for n: int in range(1, points.size()):
				var a: SvProjection.Vec2 = _at(k, points[n - 1])
				var c: SvProjection.Vec2 = _at(k, points[n])
				var row: Array = [line["name"], line["who"], str(points[n - 1]), str(points[n])]
				for e: float in BODY:
					row.append(1.0 if b.map.line_clear(a.x, a.y, c.x, c.y, r + e) else 0.0)
				rows.append(row)
		_check_rows(rows, want["lines"], k + ": lines")
	_free_stand_in(w)
	Entity._next_id = id_was


func test_fixture_hides_at_points_of_each_stage() -> void:
	var fx: Dictionary = Fixtures.load("venice_plan/hides")
	var id_was: int = Entity._next_id
	var w: World = _stand_in()
	var boxes: Array[Depth.Rect] = [MAN[0], MAN[1], Actor.CAST_BOX]
	for k: String in STAGES:
		var things: Array[Entity] = _things(_built[k])
		var rows: Array = []
		var want: Array = fx[k]
		var hidden: int = 0
		for row: Array in want:
			var x: float = row[0]
			var y: float = row[1]
			var got: Array = [x, y]
			for box: Depth.Rect in boxes:
				var h: bool = _hides(w, things, null, x, y, box)
				got.append(1.0 if h else 0.0)
				hidden += 1 if h else 0
			rows.append(got)
		_check_rows(rows, want, k + ": hidesSpot")
		check(hidden > 0 and hidden < want.size() * 3, "%s: both answers (%d hidden)" % [k, hidden])
		_free_things(things)
	_free_stand_in(w)
	Entity._next_id = id_was


func test_fixture_tableau_calls() -> void:
	var fx: Dictionary = Fixtures.load("venice_plan/tableau")
	var dogs: Array = []
	for c: Array in _dog_calls():
		dogs.append([c[0], c[1], float(c[2]), c[3], c[4], c[5], 1.0 if c[6] else 0.0])
	_check_rows(dogs, fx["dogs"], "the men in front of the dogs")
	check_eq(dogs.size(), int(fx["checked"]), "checked")
	var got: Array = _man_calls()
	var men: Array = []
	for c: Array in got[0]:
		men.append([c[0], c[1], c[2], float(c[3]), float(c[4]), 1.0 if c[5] else 0.0])
	_check_rows(men, fx["men"], "the men in front of the men")
	check_eq(got[1], int(fx["pairs"]), "pairs")


## World.hides_spot at its edges (the fixture's things rebuilt): a share of exactly STORY.SPOT_HIDDEN hides (`>=`), a
## hair under does not; the box's own w and h; depth ties broken by gx within Depth.EPS and by the subject's id
## (Number.MAX_SAFE_INTEGER: last); a depth bias; touching rects; things not fadeable, not alive, the player, ignored;
## any one thing of several.
func test_fixture_hides_spot_at_its_edges() -> void:
	var cases: Array = Fixtures.load("venice_plan/boundary")
	check(cases.size() >= 30, "%d cases" % cases.size())
	var id_was: int = Entity._next_id
	var w: World = _stand_in()
	var answers: Dictionary = {}
	for c: Dictionary in cases:
		var sub: Array = c["subject"]
		var things: Array[Entity] = []
		var ignore: Array[Entity] = []
		var player: Zampano = null
		for t: Array in c["things"]:
			var rect: Depth.Rect = Depth.Rect.new(t[8], t[9], t[10], t[11])
			var e: Entity
			if t[6] == 1.0:
				player = PlayerThing.new(t[0], t[1], rect)
				e = player
			else:
				e = TallThing.new(t[0], t[1], 0, rect)
			e.depth_bias = t[2]
			e.id = int(t[3])
			e.fadeable = t[4] == 1.0
			e.alive = t[5] == 1.0
			things.append(e)
			if t[7] == 1.0:
				ignore.append(e)
		var hidden: bool = _hides(w, things, player, sub[0], sub[1], Depth.Rect.new(sub[2], sub[3], sub[4], sub[5]), ignore)
		check_eq(hidden, c["hidden"] == 1.0, c["name"])
		answers[c["name"]] = hidden
		_free_things(things)
	# The rule's edge, said here too: a quarter exactly hides, a hair under does not.
	check_eq(answers.get("a quarter exactly"), true, "a quarter exactly")
	check_eq(answers.get("a hair under a quarter"), false, "a hair under a quarter")
	check_eq(answers.get("CAST_BOX: a quarter exactly (7.5 wide)"), true, "CAST_BOX: a quarter exactly")
	_free_stand_in(w)
	Entity._next_id = id_was


func test_fixture_said() -> void:
	var fx: Dictionary = Fixtures.load("venice_plan/said")
	var said: Array = []
	# The fixture holds the TS test's reading of ch3.ts (tag web-ts-final); since the switch-over ch3.gd is read.
	said.assign(_said_gd(_ch3_gd()))
	var listed: Array = []
	listed.assign(_listed())
	check_eq(said, _changed(fx["said"]), "said")
	check_eq(listed, fx["listed"], "listed")


## Godot-only: ch3.gd says the lines ch3.ts said, sub-level by sub-level, in the same order (the fixture's list: the TS
## test's reading of ch3.ts, recorded during the port).
func test_ch3_gd_says_the_lines_ch3_ts_says() -> void:
	var gd: Array[String] = _said_gd(_ch3_gd())
	check(gd.size() > 0, "ch3.gd: lines said")
	var fx: Array = Fixtures.load("venice_plan/said")["said"]
	var want: Array[String] = _changed(fx)
	check_eq(gd, want)
