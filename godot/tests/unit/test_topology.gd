## Port of tests/topology.test.ts
extends TestCase
## The shipped maps' topology (godot/src/systems/world/map.gd over the data of godot/data/maps/ and levels/, read by
## StoryMaps and Levels): every it() of "shipped map topology" as a test_* method. `buildGreenZoneRows()` is
## Levels.build_green_zone_rows() (the rows the TS made, exported: the generator stays a TS check).

class Reach extends RefCounted:
	var map: GameMap
	var distance: PackedInt32Array

static func _reachable_tiles(level: Level.LevelData) -> Reach:
	var out: Reach = Reach.new()
	out.map = GameMap.new(level)
	out.distance = out.map.bfs(level.start.i, level.start.j)
	return out

static func _walkable_materials(level: Level.LevelData) -> Dictionary[int, bool]:
	var materials: Dictionary[int, bool] = {}
	var map: GameMap = GameMap.new(level)
	for j: int in map.height:
		for i: int in map.width:
			if map.is_walkable(i, j):
				materials[map.ground_at(i, j)] = true
	return materials

func test_keeps_player_path_story_markers_reachable_and_intentional_enclaves_explicit() -> void:
	var unreachable: Array[String] = []
	for key: String in StoryMaps.STORY_MAPS:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var level: Level.LevelData = Level.parse_ascii_map(def.rows, def.base, false)
		var r: Reach = _reachable_tiles(level)
		check_eq(r.map.is_walkable(level.start.i, level.start.j), true, "%s: start" % key)
		for marker: String in level.markers:
			var point: Level.TilePoint = level.markers[marker]
			check_eq(r.map.is_walkable(point.i, point.j), true, "%s: marker %s is blocked" % [key, marker])
			if r.distance[r.map.index(point.i, point.j)] < 0:
				unreachable.append("%s:%s" % [key, marker])
	# These markers deliberately represent actors or destinations in gated/off-deck enclaves;
	# scripts place them directly rather than asking the player to walk there. plain (7.3): the
	# emperor's side, beyond the great canal (Clari 48), where nobody rides.
	var want: Array[String] = ["ship:5", "ship:6", "neighborhood:0", "neighborhood:9", "plain:0", "plain:7", "plain:8", "plain:9"]
	check_eq(unreachable, want)

func test_uses_multiple_playable_materials_in_maps_whose_mechanics_cross_distinct_terrain() -> void:
	var layered_maps: Array[String] = ["lawn", "darkwood", "venice", "lido", "island", "road", "city", "shattered", "neighborhood"]
	for key: String in layered_maps:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var level: Level.LevelData = Level.parse_ascii_map(def.rows, def.base, false)
		var n: int = _walkable_materials(level).size()
		check(n >= 2, "%s: %d materials" % [key, n])

func test_keeps_the_green_zone_long_connected_varied_and_wider_than_a_single_corridor() -> void:
	var generated: PackedStringArray = Levels.build_green_zone_rows()
	check_eq(generated, Levels.build_green_zone_rows())
	check(generated.size() >= 80, "%d rows" % generated.size())
	var lengths: Dictionary[int, bool] = {}
	for row: String in generated:
		lengths[row.length()] = true
	var want_lengths: Dictionary[int, bool] = {generated.size(): true}
	check_eq(lengths, want_lengths, "every row as long as the map is tall")

	var level: Level.LevelData = Level.load_level(Levels.LEVEL_1)
	var map: GameMap = GameMap.new(level)
	var distance_from_start: PackedInt32Array = map.bfs(level.start.i, level.start.j)
	var shortest: int = map.exit_distance[map.index(level.start.i, level.start.j)]
	check(shortest > 100, "shortest %d" % shortest)

	var reachable: int = 0
	var walkable: int = 0
	var off_route: int = 0
	var materials: Dictionary[int, bool] = {}
	for j: int in map.height:
		for i: int in map.width:
			if map.is_walkable(i, j):
				walkable += 1
			var k: int = map.index(i, j)
			var from_start: int = distance_from_start[k]
			var to_exit: int = map.exit_distance[k]
			if from_start < 0 or to_exit < 0:
				continue
			reachable += 1
			materials[map.ground_at(i, j)] = true
			# Tiles this far from every shortest route represent optional spaces and alternate loops,
			# rather than merely a two-tile-wide rendering of the main corridor.
			if from_start + to_exit >= shortest + 10:
				off_route += 1

	check_eq(reachable, walkable)
	check(materials.size() >= 4, "%d materials" % materials.size())
	check(off_route > 60, "%d off route" % off_route)
	var fountains: int = 0
	for prop: GameMap.MapProp in map.props:
		if prop.kind == "fountain":
			fountains += 1
	check(fountains >= 3, "%d fountains" % fountains)
