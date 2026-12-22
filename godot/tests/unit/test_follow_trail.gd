extends TestCase
## Port of tests/followTrail.test.ts (entities/actor.gd's `follow` with `trail`, STORY.TRAIL, on the city's stage). Each
## it() is a test_* method. The TS leaves Math.random as it is (the follower's draws, its clock only, move nothing it
## does); SvRandom is seeded here so a run is the same.

const DT: float = 1.0 / 60.0

func _init() -> void:
	# The cast's textures (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("knight_idle_S_0") or not Textures.textures.has("householdWoman_idle_S_0"):
		Build.build_global_textures("current")

var _level: Level.LevelData = null
var _map: GameMap = null

func _city() -> GameMap:
	if _map == null:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["city"]
		_level = Level.parse_ascii_map(def.rows, def.base, false)
		_map = GameMap.new(_level)
	return _map

static func _p(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)

## Zampanò walks `path` at `speed` (tiles/s), then stands; the follower (7.5's woman: distance 1,
## speed 3) comes after him from `from`. Returns how far from him it is `after` seconds after he
## stopped, and the longest it went on held back.
func _follow(from: SvProjection.Vec2, path: Array[SvProjection.Vec2], trail: bool, after: float = 6, speed: float = 4) -> float:
	var map: GameMap = _city()
	var player: Entity = Entity.new()
	player.gx = path[0].x
	player.gy = path[0].y
	var a: Actor = Actor.new("householdWoman", "householdWoman", from.x, from.y)
	a.set_behavior({"kind": "follow", "target": player, "distance": 1.0, "speed": 3.0, "side": 0.5, "trail": trail})
	var leg: int = 1
	var stood: float = 0.0
	while stood < after:
		var to: SvProjection.Vec2 = path[leg] if leg < path.size() else null
		if to != null:
			var dx: float = to.x - player.gx
			var dy: float = to.y - player.gy
			var d: float = JsMath.hypot(dx, dy)
			var s: float = speed * DT
			if d <= s:
				player.gx = to.x
				player.gy = to.y
				leg += 1
			else:
				player.gx += (dx / d) * s
				player.gy += (dy / d) * s
		else:
			stood += DT
		a.step(DT, map, player)
	var out: float = JsMath.hypot(a.gx - player.gx, a.gy - player.gy)
	a.free()
	player.free()
	return out

# describe('a follower that walks his trail (follow with trail, STORY.TRAIL)')

## Up the Sphorakion street and in at Niketas's gate ('9', 44.5 49.5), to the far side of the
## courtyard: the low wall stands between the street and the courtyard all the way.
const GATE: Array[float] = [44.5, 49.5]

func _path() -> Array[SvProjection.Vec2]:
	return [_p(46.5, 56.5), _p(46.5, 49.5), _p(GATE[0], GATE[1]), _p(42.5, 49.5), _p(40.6, 47.6)]

func _from() -> SvProjection.Vec2:
	return _p(47.2, 57.5)

func test_walks_round_the_corners_after_him_and_comes_up_beside_him() -> void:
	SvRandom.seed(1)
	var map: GameMap = _city()
	var path: Array[SvProjection.Vec2] = _path()
	# A way he can walk: every leg of it clear for his body.
	for k: int in range(1, path.size()):
		check_eq(map.line_clear(path[k - 1].x, path[k - 1].y, path[k].x, path[k].y, 0.3), true, "leg %d" % k)
	var d: float = _follow(_from(), path, true)
	check(d < 1.6, "distance %s" % str(d))

func test_where_a_follower_going_straight_at_him_stays_pressed_against_the_wall() -> void:
	SvRandom.seed(1)
	var d: float = _follow(_from(), _path(), false)
	check(d > 3, "distance %s" % str(d))

func test_follows_as_before_where_the_way_straight_to_him_is_clear_the_mese() -> void:
	SvRandom.seed(1)
	var mese: Array[SvProjection.Vec2] = [_p(60.5, 40.5), _p(75.5, 40.5)]
	check_eq(_city().line_clear(60.5, 40.5, 75.5, 40.5, 0.25), true)
	var with_trail: float = _follow(_p(59.5, 40.2), mese, true)
	var without: float = _follow(_p(59.5, 40.2), mese, false)
	# toBeCloseTo(x, 6): within 0.5e-6.
	check(absf(with_trail - without) < 0.5e-6, "%s and %s" % [str(with_trail), str(without)])

func test_keeps_no_more_of_his_trail_than_story_trail_keep_points() -> void:
	SvRandom.seed(1)
	var map: GameMap = _city()
	# A long walk (over KEEP * STEP tiles) leaves it no longer, and it still comes up.
	# Up the street beside the portico's columns (at 46.5 and 49.5 on row 43), then west along the
	# Mese's open middle (row 41) to the Forum of Theodosius.
	var long: Array[SvProjection.Vec2] = [_p(46.5, 56.5), _p(47.5, 55.5), _p(47.5, 41.5), _p(90.5, 41.5)]
	for k: int in range(1, long.size()):
		check_eq(map.line_clear(long[k - 1].x, long[k - 1].y, long[k].x, long[k].y, 0.3), true, "leg %d" % k)
	check(Config.STORY.TRAIL.KEEP * Config.STORY.TRAIL.STEP < 14 + 43, "KEEP * STEP")
	var d: float = _follow(_from(), long, true, 12)
	check(d < 1.6, "distance %s" % str(d))

func test_leads_the_woman_home_whatever_way_he_takes_to_the_gate_7_5_never_sent_back_along_the_trail() -> void:
	SvRandom.seed(1)
	var map: GameMap = _city()
	# He slides along walls as the player does (PLAYER.RADIUS); she has a wider body. Each route
	# used to pin her where no newer point of his trail was reachable straight for her.
	var m3: Level.TilePoint = _level.markers["3"]
	var three: SvProjection.Vec2 = _p(m3.i + 0.5, m3.j + 0.5)
	var from: SvProjection.Vec2 = _p(three.x - 0.4, three.y + 0.8)
	var gate: SvProjection.Vec2 = _p(44.2, 49.45)
	var routes: Dictionary[String, Array] = {
		"straight at the gate from the street head": [three, _p(47.5, 42.5), gate],
		"hugging the street's west wall": [three, _p(49.0, 43.3), _p(45.26, 44.3), _p(45.26, 49.4), _p(44.6, 49.5)],
	}
	for name: String in routes:
		var path: Array = routes[name]
		for speed: float in [4.4, 7.5]:
			var player: Entity = Entity.new()
			player.gx = (path[0] as SvProjection.Vec2).x
			player.gy = (path[0] as SvProjection.Vec2).y
			var a: Actor = Actor.new("woman", "householdWoman", from.x, from.y)
			a.set_behavior({"kind": "follow", "target": player, "distance": 1.0, "speed": 3.0, "side": 0.5, "trail": true})
			var leg: int = 1
			var stood: float = 0.0
			while (stood < 12 and JsMath.hypot(a.gx - player.gx, a.gy - player.gy) >= Config.STORY.LEAD_HOME.WITH) or leg < path.size():
				var to: SvProjection.Vec2 = path[leg] if leg < path.size() else null
				if to != null:
					var dx: float = to.x - player.gx
					var dy: float = to.y - player.gy
					var d: float = JsMath.hypot(dx, dy)
					var s: float = speed * DT
					if d <= s:
						player.gx = to.x
						player.gy = to.y
						leg += 1
					else:
						var r: GameMap.MoveResult = map.slide_circle(player.gx, player.gy, (dx / d) * s, (dy / d) * s, Config.PLAYER.RADIUS)
						player.gx = r.x
						player.gy = r.y
				else:
					stood += DT
				a.step(DT, map, player)
			var got: float = JsMath.hypot(a.gx - player.gx, a.gy - player.gy)
			check(got < Config.STORY.LEAD_HOME.WITH, "%s at %s: %s" % [name, str(speed), str(got)])
			a.free()
			player.free()


## 7.5's flames (`avoid`): he ran round them, ahead of her, and stands straight behind them; she comes by his way, and steps on none.
func test_comes_round_what_it_keeps_out_of_by_his_way_and_never_steps_on_it() -> void:
	SvRandom.seed(1)
	var map: GameMap = _city()
	var player: Entity = Entity.new()
	var way: Array[SvProjection.Vec2] = [_p(65.5, 42.5), _p(65.5, 38.5), _p(60.5, 38.5), _p(60.5, 42.5)]
	for k: int in range(1, way.size()):
		check(map.line_clear(way[k - 1].x, way[k - 1].y, way[k].x, way[k].y, 0.3), "leg %d" % k)
	check(map.line_clear(69.5, 42.5, 60.5, 42.5, 0.3), "straight, only the flames are between them")
	player.gx = way[0].x
	player.gy = way[0].y
	var a: Actor = Actor.new("householdWoman", "householdWoman", 69.5, 42.5)
	var burning: Callable = func(i: int, j: int) -> bool: return i == 63 and j >= 40 and j <= 43
	a.set_behavior({"kind": "follow", "target": player, "distance": 1.0, "speed": 3.0, "side": 0.5, "trail": true, "avoid": burning})
	var leg: int = 1
	var in_fire: int = 0
	# His way first, with her held where she stands: only his trail tells her the way round.
	a.behavior["speed"] = 0.0
	for k: int in 900:
		if leg < way.size():
			var d: float = JsMath.hypot(way[leg].x - player.gx, way[leg].y - player.gy)
			if d <= 8.0 * DT:
				player.gx = way[leg].x
				player.gy = way[leg].y
				leg += 1
			else:
				player.gx += (way[leg].x - player.gx) / d * 8.0 * DT
				player.gy += (way[leg].y - player.gy) / d * 8.0 * DT
		else:
			a.behavior["speed"] = 3.0
		a.step(DT, map, player)
		if bool(burning.call(floori(a.gx), floori(a.gy))):
			in_fire += 1
	check_eq(in_fire, 0, "never on a flame")
	var away: float = JsMath.hypot(a.gx - player.gx, a.gy - player.gy)
	check(away < 1.6, "beside him (%.2f)" % away)
	a.free()
	player.free()
