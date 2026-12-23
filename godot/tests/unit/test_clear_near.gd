## Port of tests/clearNear.test.ts
extends TestCase
## Every it() of tests/clearNear.test.ts (Helpers.clear_near and Helpers.in_sight_near,
## godot/src/content/campaign/chapters/helpers.gd; World.hides_spot; the city's plan godot/data/plans/city.json and the
## building catalogue, systems/world/buildings.gd; the labelled block, core/assets/placeholders/building_art.gd; ch7.gd's
## DOGE_BESIDE since phase 13):
## - clearNear: "is that place when someone can stand there", "is the nearest walkable tile when the place is inside
##   something (the Virgin of the Pharos at (6, 7))";
## - 7.5, the Doge beside Zampano (inSightNear with Ch7.DOGE_BESIDE): "stands where his body fits and no gate, house or
##   wall drawn in front of him covers him", "takes another place where his first is behind a building (the Marmara quay
##   street, under the houses)", "keeps the place he has always had where it is clear (the last chest, from the west)";
## - 7.9: "stands where no building drawn in front of him covers him (the blocks' own pixels), and the lamp shows from
##   the start".
## Then (Godot) the fixture `clear_near/doge_beside` (scripts/godot/dump/clear_near.vitest.dump.ts: the TS test's own
## stand-ins in Node): DOGE_BESIDE as ch7.ts has it, the TS test's places Zampano stands at by the chests and where
## inSightNear puts the Doge from each (fed the TS's places: the cosines may differ by an ulp), the quay's and the last
## chest's, and a sweep of the city's tile centres where the first offset does not fit (the other offsets' order: every
## place by the chests takes the first), each compared bit for bit.
##
## The TS's `ctx(gx, gy)` stand-in (`{ world: { map, hidesSpot }, player: { gx, gy } }`) is a real StoryScene here
## (`ctx: StoryScene` is typed): a headless Game, the city set as the stage (its world's map is the test's `map`, made
## from the same rows: checked), the player put at (gx, gy). The TS's `fakeWorld` (the city's tall things as World
## builds them, for `World.prototype.hidesSpot.call(fakeWorld, ...)`) is that scene's World with its `entities` and
## `player` swapped for the tall things (Entity subclasses answering their `screenRect()`) and null while asked.

const SCRATCH: String = "user://test-storage/clear-near/"

var _bank_was: String = ""
## `STORY_MAPS.city` and the test's map of it (`new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit:
## false }))`).
var _def: StoryMaps.StoryMap = null
var _map: GameMap = null
## The vibrant bank's drawings of the city's buildings (`cityFrames`: the manifest's
## zones.ch07_constantinople.buildings?.frames ?? {}).
var _city_frames: Dictionary = {}


## A tall thing of `cityTallThings()`: `{ gx, gy, depthBias: 0, id, fadeable: true, alive: true, screenRect }`.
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


class Hooks extends StoryHooks:
	func on_finished(_scene: StoryScene) -> void:
		pass

	func on_menu(_scene: StoryScene) -> void:
		pass


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)
	_def = StoryMaps.STORY_MAPS["city"]
	_map = GameMap.new(Level.parse_ascii_map(_def.rows, _def.base, false))
	var manifest: Variant = JsJson.parse(FileAccess.get_file_as_string(EnvironmentArt.BANK_DIRS["new"] + "manifest.json"))
	var zone: Variant = (manifest["zones"] as Dictionary).get("ch07_constantinople")
	var buildings: Variant = (zone as Dictionary).get("buildings") if zone is Dictionary else null
	if buildings is Dictionary and (buildings as Dictionary).get("frames") is Dictionary:
		_city_frames = buildings["frames"]


# ------------------------------------------------------------------ the scene (the TS's ctx)

func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
	return Game.new()


func _end(game: Game) -> void:
	game.input.override = null
	game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## A scene of a test chapter with the city as its stage (never entered).
static func _city_scene(game: Game) -> StoryScene:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION",
		func() -> Array: return [])
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = 7
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	var scene: StoryScene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, sub, Hooks.new())
	scene.resize(216, 400)
	scene.set_stage("city")
	return scene


static func _free_scene(scene: StoryScene) -> void:
	var w: World = scene.world
	scene.exit()
	if w != null and is_instance_valid(w.root):
		var parent: Node = w.root.get_parent()
		if parent != null:
			parent.remove_child(w.root)
		w.root.free()
	for n: Variant in [scene.world_fx, scene.particles, scene.popups, scene.root]:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()
	if is_instance_valid(scene.root):
		scene.root.free()


## The TS's `ctx(gx, gy)`: the scene, the player at (gx, gy).
static func _ctx(scene: StoryScene, gx: float, gy: float) -> StoryScene:
	scene.player.set_grid_position(gx, gy)
	return scene


## The scene's map is the test's (the same rows, parsed as the stage parses them).
func _check_same_map(scene: StoryScene) -> void:
	var m: GameMap = scene.world.map
	check_eq([m.width, m.height], [_map.width, _map.height], "the stage's map: its size")
	var same: bool = true
	for j: int in _map.height:
		for i: int in _map.width:
			if m.ground_at(i, j) != _map.ground_at(i, j) or m.is_walkable(i, j) != _map.is_walkable(i, j):
				same = false
	check(same, "the stage's map: its ground")


# ------------------------------------------------------------------ the city's tall things (the TS's fakeWorld)

## A building's drawing as the game starts: its labelled block (the catalogue's height), or the vibrant bank's drawing
## of it once one is delivered (`drawing(kind)`): [w, h].
func _drawing(kind: String) -> Array[float]:
	if _city_frames.has(kind):
		var f: Dictionary = _city_frames[kind]
		return [float(f["w"]), float(f["h"])]
	var b: Buildings.BuildingFrame = Buildings.block_frame(Buildings.BUILDINGS[kind])
	return [b.w, b.h]


## The city's tall things as World builds them (its map props that are tall, the columns of its buildings, and the wall
## blocks next to walkable ground off them), for World.hides_spot without a renderer (`cityTallThings()`).
func _city_tall_things() -> Array[Entity]:
	var things: Array[Entity] = []
	var add: Callable = func(key: String, gx: float, gy: float) -> void:
		var s: Manifest.SpriteDef = Manifest.SPRITES[key]
		var at: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
		things.push_back(TallThing.new(gx, gy, things.size(), Depth.Rect.new(at.x - s.anchor_x, at.y - s.anchor_y, s.w, s.h)))
	for p: GameMap.MapProp in _map.props:
		if p.info.tall:
			add.call(Tiles.PROP_SPRITE[p.kind].key, p.x, p.y)
	var placements: Array[Buildings.BuildingPlacement] = StoryMaps.placements(StoryMaps.CITY_PLAN["CITY_BUILDINGS"])
	var footprints: Dictionary[String, bool] = {}
	for b: Buildings.BuildingPlacement in placements:
		for t: Buildings.FootprintTile in Buildings.footprint_tiles(b):
			footprints["%d,%d" % [int(t.i), int(t.j)]] = true
	for b: Buildings.BuildingPlacement in placements:
		var wh: Array[float] = _drawing(b.kind)
		var h: float = wh[1]
		for piece: Buildings.BuildingPiece in Buildings.building_pieces(b.i, b.j, Buildings.BUILDINGS[b.kind], wh[0], h):
			var at: SvProjection.Vec2 = SvProjection.grid_to_screen(piece.gx, piece.gy)
			var rect: Depth.Rect = Depth.Rect.new(at.x - piece.anchor_x, at.y - piece.anchor_y, piece.x1 - piece.x0, h)
			things.push_back(TallThing.new(piece.gx, piece.gy, things.size(), rect))
	for j: int in _map.height:
		for i: int in _map.width:
			if _map.ground_at(i, j) != Tiles.Ground.WALL or footprints.has("%d,%d" % [i, j]):
				continue
			var near: bool = false
			for b: int in range(-2, 3):
				for a: int in range(-2, 3):
					if _map.is_walkable(i + a, j + b):
						near = true
			if near:
				add.call("wallBlock", i + 0.5, j + 0.5)
	return things


## The scene's world standing in for the TS's fakeWorld while `fn` runs: its entities the tall things. Its player stays
## (the scene's `player` is the world's: the TS's ctx hands `player: { gx, gy }` beside the fake world): hides_spot
## skips only the player among its entities, and he is none of the tall things, as the fake world's null player.
func _with_fake_world(scene: StoryScene, fn: Callable) -> void:
	var id_was: int = Entity._next_id
	var things: Array[Entity] = _city_tall_things()
	var w: World = scene.world
	var entities_was: Array[Entity] = w.entities
	w.entities = things
	fn.call(w)
	w.entities = entities_was
	for t: Entity in things:
		t.free()
	Entity._next_id = id_was


# ------------------------------------------------------------------ clearNear

func test_is_that_place_when_someone_can_stand_there() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _city_scene(game)
	_check_same_map(scene)
	var p: SvProjection.Vec2 = SvProjection.Vec2.new(11.2, 13.7)
	check_eq(_map.circle_blocked(p.x, p.y, Config.STORY.SPOT_ROOM), false, "free ground")
	check(Helpers.clear_near(_ctx(scene, 12.4, 14.5), p) == p, "the place itself (the same object)")
	_free_scene(scene)
	_end(game)


func test_is_the_nearest_walkable_tile_when_the_place_is_inside_something_the_virgin_of_the_pharos() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _city_scene(game)
	var want: SvProjection.Vec2 = SvProjection.Vec2.new(7.6, 8.4)
	check_eq(_map.circle_blocked(want.x, want.y, Config.STORY.SPOT_ROOM), true, "inside something")
	var p: SvProjection.Vec2 = Helpers.clear_near(_ctx(scene, 8.8, 8.6), want)
	check_eq(_map.circle_blocked(p.x, p.y, Config.STORY.SPOT_ROOM), false, "free ground")
	check(JsMath.hypot(p.x - want.x, p.y - want.y) < 1.5, "near the place (%s, %s)" % [p.x, p.y])
	_free_scene(scene)
	_end(game)


# ------------------------------------------------------------------ 7.5: the Doge beside Zampano (inSightNear)

## Where the TS's three chests lay, in the Boukoleon's forecourt (spread across the palace since: DECISIONS.md, "The chests
## across the palace"): the fixture's places are by these, today's places are checked beside them.
const TS_CHESTS: Array[Dictionary] = [{"x": 12.5, "y": 9.5}, {"x": 15.5, "y": 10.5}, {"x": 19.5, "y": 9.5}]


## Every place Zampano can stand as he picks up a chest of `chests` (the pickup radius, 0.7, and a little slide past it), from every
## side (the TS's `ends`): [chest index, x, y], the ones where his body fits (PLAYER.RADIUS).
func _ends(chests: Array) -> Array:
	var out: Array = []
	for ci: int in chests.size():
		var cx: float = float(chests[ci]["x"])
		var cy: float = float(chests[ci]["y"])
		for k: int in 72:
			var deg: float = k * 5
			for dist: float in [0.45, 0.55, 0.65, 0.75, 0.9]:
				var x: float = cx + JsMath.cos((deg * PI) / 180) * dist
				var y: float = cy + JsMath.sin((deg * PI) / 180) * dist
				if not _map.circle_blocked(x, y, Config.PLAYER.RADIUS):
					out.append([ci, x, y])
	return out


## The index of the offset of DOGE_BESIDE whose place `p` is from `z` (-1: none, another place).
static func _took(z: SvProjection.Vec2, p: SvProjection.Vec2) -> int:
	for k: int in Ch7.DOGE_BESIDE.size():
		var o: SvProjection.Vec2 = Ch7.DOGE_BESIDE[k]
		if z.x + o.x == p.x and z.y + o.y == p.y:
			return k
	return -1


## The TS's `Zampano at (x, y)` of a wrong place (toFixed(2)).
static func _zampano_at(z: SvProjection.Vec2) -> String:
	return "Zampano at (%s, %s)" % [JsMath.to_fixed(z.x, 2), JsMath.to_fixed(z.y, 2)]


func test_7_5_stands_where_his_body_fits_and_no_gate_house_or_wall_drawn_in_front_of_him_covers_him() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _city_scene(game)
	var ends: Array = _ends(StoryMaps.CITY_PLAN["CITY_SPOTS"]["chests"])
	check(ends.size() > 500, "the places by the chests (%d)" % ends.size())
	var wrong: Array[String] = []
	var run: Callable = func(w: World) -> void:
		for z: Array in ends:
			var at: SvProjection.Vec2 = SvProjection.Vec2.new(z[1], z[2])
			var p: SvProjection.Vec2 = Helpers.in_sight_near(_ctx(scene, at.x, at.y), at, Ch7.DOGE_BESIDE)
			var there: String = "(%s, %s)" % [JsJson.number_text(p.x), JsJson.number_text(p.y)]
			if _map.circle_blocked(p.x, p.y, Actor.CAST_RADIUS):
				wrong.append("%s: the Doge in something at %s" % [_zampano_at(at), there])
			elif w.hides_spot(p.x, p.y, Actor.CAST_BOX):
				wrong.append("%s: the Doge hidden at %s" % [_zampano_at(at), there])
			elif JsMath.hypot(p.x - at.x, p.y - at.y) > 2.5:
				wrong.append("%s: the Doge far off at %s" % [_zampano_at(at), there])
	_with_fake_world(scene, run)
	check_eq(wrong, [] as Array[String])
	_free_scene(scene)
	_end(game)


## Godot-only: no gate house, tree or range drawn in front of a chest covers it (its coin's box over the place it lies at).
func test_7_5_no_chest_lies_hidden() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _city_scene(game)
	var hidden: Array[String] = []
	var run: Callable = func(w: World) -> void:
		for q: Dictionary in StoryMaps.CITY_PLAN["CITY_SPOTS"]["chests"]:
			if w.hides_spot(float(q["x"]), float(q["y"]), Depth.Rect.new(-8, -16, 16, 16)):
				hidden.append(str(q))
		check(w.hides_spot(10.5, 21.5, Depth.Rect.new(-8, -16, 16, 16)), "the garden's south end is behind the gate house")
	_with_fake_world(scene, run)
	check_eq(hidden, [] as Array[String])
	_free_scene(scene)
	_end(game)


func test_7_5_takes_another_place_where_his_first_is_behind_a_building_the_marmara_quay_street_under_the_houses() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _city_scene(game)
	# Up and to the left of Zampano at (62.5, 5.5) is the street's edge, behind the houses south of it.
	check_eq(_map.circle_blocked(62.5 - 1.2, 5.5 - 0.8, Actor.CAST_RADIUS), false, "free ground")
	var got: Array = [null, null, null]
	var run: Callable = func(w: World) -> void:
		got[0] = w.hides_spot(62.5 - 1.2, 5.5 - 0.8, Actor.CAST_BOX)
		var p: SvProjection.Vec2 = Helpers.in_sight_near(_ctx(scene, 62.5, 5.5), SvProjection.Vec2.new(62.5, 5.5), Ch7.DOGE_BESIDE)
		got[1] = p
		got[2] = w.hides_spot(p.x, p.y, Actor.CAST_BOX)
	_with_fake_world(scene, run)
	check_eq(got[0], true, "hidden behind the houses")
	var p: SvProjection.Vec2 = got[1]
	check_eq(_map.circle_blocked(p.x, p.y, Actor.CAST_RADIUS), false, "the Doge fits")
	check_eq(got[2], false, "the Doge in sight")
	# (Godot) The place the TS gives (fixture clear_near/doge_beside).
	var quay: Dictionary = Fixtures.load("clear_near/doge_beside")["quay"]
	check_bits(p.x, quay["p"]["x"], "the quay: x")
	check_bits(p.y, quay["p"]["y"], "the quay: y")
	check_eq(_took(SvProjection.Vec2.new(62.5, 5.5), p), int(quay["p"]["k"]), "the quay: no offset fits")
	_free_scene(scene)
	_end(game)


func test_7_5_keeps_the_place_he_has_always_had_where_it_is_clear_the_last_chest_from_the_west() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _city_scene(game)
	var last: Dictionary = StoryMaps.CITY_PLAN["CITY_SPOTS"]["chests"][2]
	var z: SvProjection.Vec2 = SvProjection.Vec2.new(float(last["x"]) - 0.65, float(last["y"]))
	var got: Array = [null]
	_with_fake_world(scene, func(_w: World) -> void: got[0] = Helpers.in_sight_near(_ctx(scene, z.x, z.y), z, Ch7.DOGE_BESIDE))
	var p: SvProjection.Vec2 = got[0]
	check_bits(p.x, z.x - 1.2, "x")
	check_bits(p.y, z.y - 0.8, "y")
	# (Godot) The TS's.
	var want: Dictionary = Fixtures.load("clear_near/doge_beside")["last"]
	check_bits(z.x, want["z"]["x"], "his place: x")
	check_bits(p.x, want["p"]["x"], "the TS's: x")
	check_bits(p.y, want["p"]["y"], "the TS's: y")
	_free_scene(scene)
	_end(game)


## Godot-only: DOGE_BESIDE is ch7.ts's, and in_sight_near puts the Doge where the TS does: from each of the TS test's
## places by the chests (the TS's own: Godot's cosines may differ by an ulp, so its places are compared within 1e-12
## and the TS's are fed), and from the sweep's tile centres, where the first offset does not fit (the others' order).
func test_7_5_the_doge_s_places_are_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("clear_near/doge_beside")
	var offsets: Array = fx["offsets"]
	check_eq(Ch7.DOGE_BESIDE.size(), offsets.size(), "DOGE_BESIDE: its size")
	for k: int in mini(Ch7.DOGE_BESIDE.size(), offsets.size()):
		check_bits(Ch7.DOGE_BESIDE[k].x, float(offsets[k]["x"]), "DOGE_BESIDE[%d].x" % k)
		check_bits(Ch7.DOGE_BESIDE[k].y, float(offsets[k]["y"]), "DOGE_BESIDE[%d].y" % k)
	var game: Game = _begin()
	var scene: StoryScene = _city_scene(game)
	var ends: Array = _ends(TS_CHESTS)
	var want: Array = fx["ends"]
	check_eq(ends.size(), want.size(), "the places by the chests: how many")
	var wrong: Array[String] = []
	var run: Callable = func(_w: World) -> void:
		for n: int in want.size():
			var e: Array = want[n]
			var z: SvProjection.Vec2 = SvProjection.Vec2.new(e[3], e[4])
			if n < ends.size():
				var mine: Array = ends[n]
				if int(mine[0]) != int(e[0]) or absf(float(mine[1]) - z.x) > 1e-12 or absf(float(mine[2]) - z.y) > 1e-12:
					wrong.append("end %d: Godot's (%s, %s), the TS's (%s, %s)" % [n, mine[1], mine[2], z.x, z.y])
			var p: SvProjection.Vec2 = Helpers.in_sight_near(_ctx(scene, z.x, z.y), z, Ch7.DOGE_BESIDE)
			if JsNumber.bits(p.x) != JsNumber.bits(float(e[5])) or JsNumber.bits(p.y) != JsNumber.bits(float(e[6])) \
					or _took(z, p) != int(e[7]):
				wrong.append("end %d %s: (%s, %s) offset %d, the TS's (%s, %s) offset %d" % [n, _zampano_at(z),
					JsJson.number_text(p.x), JsJson.number_text(p.y), _took(z, p), JsJson.number_text(float(e[5])),
					JsJson.number_text(float(e[6])), int(e[7])])
		for e: Array in fx["sweep"]:
			var z: SvProjection.Vec2 = SvProjection.Vec2.new(e[0], e[1])
			var p: SvProjection.Vec2 = Helpers.in_sight_near(_ctx(scene, z.x, z.y), z, Ch7.DOGE_BESIDE)
			if JsNumber.bits(p.x) != JsNumber.bits(float(e[2])) or JsNumber.bits(p.y) != JsNumber.bits(float(e[3])) \
					or _took(z, p) != int(e[4]):
				wrong.append("sweep %s: (%s, %s) offset %d, the TS's (%s, %s) offset %d" % [_zampano_at(z),
					JsJson.number_text(p.x), JsJson.number_text(p.y), _took(z, p), JsJson.number_text(float(e[2])),
					JsJson.number_text(float(e[3])), int(e[4])])
	_with_fake_world(scene, run)
	check_eq(wrong, [] as Array[String])
	var taken: Dictionary = {}
	for e: Array in fx["sweep"]:
		taken[int(e[4])] = true
	check_eq(taken.size(), 7, "the sweep takes each offset, and none (%s)" % str(taken.keys()))
	_free_scene(scene)
	_end(game)


# ------------------------------------------------------------------ 7.9: Aleaume and the lamp, in sight

## The share of a figure of box `at` standing at `p` that a building's block drawn in front of it covers (the blocks'
## own pixels: `covered(p, at)`). A building whose block cannot reach the box is skipped before its pixels are read
## (the TS reads them all: the same pixels count).
func _covered(p: SvProjection.Vec2, at: Depth.Rect, blocks: Dictionary) -> float:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(p.x, p.y)
	var box: Depth.Rect = Depth.Rect.new(floorf(s.x + at.x), floorf(s.y + at.y), at.w, at.h)
	var hit: Dictionary[int, bool] = {}
	for b: Buildings.BuildingPlacement in StoryMaps.placements(StoryMaps.CITY_PLAN["CITY_BUILDINGS"]):
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[b.kind]
		var frame: Buildings.BuildingFrame = Buildings.block_frame(def)
		var anchor_x: float = 16 * def.a
		var front: SvProjection.Vec2 = SvProjection.grid_to_screen(b.i + def.a, b.j + def.b)
		var left: float = front.x - anchor_x
		var top: float = front.y - frame.h
		if box.x + box.w <= left or box.x >= left + frame.w or box.y + box.h <= top or box.y >= top + frame.h:
			continue
		if not blocks.has(b.kind):
			blocks[b.kind] = BuildingArt.draw_building_placeholder(b.kind, def)
		var f: PixelBuffer = blocks[b.kind]
		for piece: Buildings.BuildingPiece in Buildings.building_pieces(b.i, b.j, def, f.w, f.h):
			if piece.gx + piece.gy <= p.x + p.y:
				continue
			for y: int in int(box.h):
				for x: int in int(box.w):
					var fx: float = box.x + x - (front.x - anchor_x)
					var fy: float = box.y + y - (front.y - f.h)
					if fx < piece.x0 or fx >= piece.x1 or fy < 0 or fy >= f.h:
						continue
					if ColorUtil.alpha_of(f.get_px(fx, fy)) > 0:
						hit[y * int(box.w) + x] = true
	return hit.size() / (box.w * box.h)


func test_aleaume_stands_where_no_building_drawn_in_front_of_him_covers_him_and_the_lamp_shows_from_the_start() -> void:
	# Each building's labelled block, as the game draws it (as tall as the city atlas's drawings stood); his box at his
	# feet (CAST_BOX). When a bank delivers the city's drawings, measure their pixels instead (the game draws them, not
	# the blocks) and look at 7.9's start again.
	check_eq(_city_frames.keys(), [], "the city's drawings: none delivered")
	var blocks: Dictionary = {}
	var lamp_spots: Dictionary = StoryMaps.CITY_PLAN["CITY_SPOTS"]["lamp"]
	var conf: SvProjection.Vec2 = SvProjection.Vec2.new(float(lamp_spots["conf"]["x"]), float(lamp_spots["conf"]["y"]))
	var lamp_at: SvProjection.Vec2 = SvProjection.Vec2.new(float(lamp_spots["lamp"]["x"]), float(lamp_spots["lamp"]["y"]))
	var cast: Depth.Rect = Actor.CAST_BOX
	var c: float = _covered(conf, cast, blocks)
	check(c < 0.1, "Aleaume at CITY_SPOTS.lamp.conf in sight (%s covered)" % c)
	# Where he stood first: behind the lane's tall house, wholly covered; and where he stood with the drawings, the
	# yard's and the 3 x 2 house's blocks up to his waist (their flat roofs).
	c = _covered(SvProjection.Vec2.new(50.5, 51.4), cast, blocks)
	check(c > 0.9, "where he stood first: covered (%s)" % c)
	c = _covered(SvProjection.Vec2.new(47.3, 48.4), cast, blocks)
	check(c > 0.25, "where he stood with the drawings: up to his waist (%s)" % c)
	# The lamp the scene opens on, lying in the street at the mouth of Niketas's gate: nothing in front of it. Where it
	# lay with the drawings, the yard's block (as tall as the yard's tree) hides it whole.
	var lamp: Manifest.SpriteDef = Manifest.SPRITES["lamp"]
	var lamp_box: Depth.Rect = Depth.Rect.new(-lamp.anchor_x, -lamp.anchor_y, lamp.w, lamp.h)
	c = _covered(lamp_at, lamp_box, blocks)
	check(c < 0.1, "the lamp in sight (%s covered)" % c)
	c = _covered(SvProjection.Vec2.new(46.5, 49.5), lamp_box, blocks)
	check(c > 0.9, "where the lamp lay with the drawings: hidden (%s)" % c)
