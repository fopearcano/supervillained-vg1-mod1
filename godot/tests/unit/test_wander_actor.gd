extends TestCase
## Port of tests/wanderActor.test.ts (entities/actor.gd's wander and flail on the story's stages, GameMap). Each it()
## is a test_* method; the TS's `seeded(seed)` (mulberry32 from `seed`, Math.random mocked) is SvRandom seeded with it
## (the harness's stream: the same draws for these seeds).

const DT: float = 1.0 / 60.0

func _init() -> void:
	# The cast's textures (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("knight_idle_S_0") or not Textures.textures.has("householdWoman_idle_S_0"):
		Build.build_global_textures("current")

var _maps: Dictionary[String, GameMap] = {}

func _stage(key: String) -> GameMap:
	if not _maps.has(key):
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		_maps[key] = GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))
	return _maps[key]

func _city() -> GameMap:
	return _stage("city")

## CITY_SPOTS.oath's `p1`, `p2`.
static func _oath(spot: String) -> SvProjection.Vec2:
	var p: Dictionary = StoryMaps.CITY_PLAN["CITY_SPOTS"]["oath"][spot]
	return SvProjection.Vec2.new(float(p["x"]), float(p["y"]))

## The share of a wanderer's disk (sampled every 0.1 tile) where its body would not fit.
static func _blocked_share(map: GameMap, at: SvProjection.Vec2, radius: float, body: float) -> float:
	var blocked: int = 0
	var n: int = 0
	var dx: float = -radius
	while dx <= radius:
		var dy: float = -radius
		while dy <= radius:
			if dx * dx + dy * dy <= radius * radius:
				n += 1
				if map.circle_blocked(at.x + dx, at.y + dy, body):
					blocked += 1
			dy += 0.1
		dx += 0.1
	return float(blocked) / float(n)

## Over `seconds` of wandering (or flailing): the longest time (s) the actor went on held back
## (moving at under STORY.WANDER.SLOW of its speed: pressed against something, legs going), and how
## often it stood quite still for a second or more. ([longest, stops].)
static func _wander(map: GameMap, who: String, kind: String, at: SvProjection.Vec2, center: SvProjection.Vec2,
		radius: float, speed: float, seconds: float) -> Array[float]:
	var a: Actor = Actor.new(who, who, at.x, at.y)
	a.set_behavior({"kind": kind, "center": center, "radius": radius, "speed": speed})
	# Zampanò far off: wandering does not look at him.
	var player: Entity = Entity.new()
	player.gx = center.x + 20
	player.gy = center.y
	var held: float = 0.0
	var longest: float = 0.0
	var still: float = 0.0
	var stops: int = 0
	for k: int in int(seconds * 60):
		var x: float = a.gx
		var y: float = a.gy
		a.step(DT, map, player)
		var moved: float = JsMath.hypot(a.gx - x, a.gy - y)
		held = held + DT if moved < speed * DT * Config.STORY.WANDER.SLOW else 0.0
		longest = JsMath.max(longest, held)
		if moved < 0.001:
			still += DT
			if absf(still - 1) < 1e-9:
				stops += 1
		else:
			still = 0.0
	a.free()
	player.free()
	return [longest, float(stops)]

# describe('wandering characters (Actor wander and flail) never walk on the spot against a house')

## 7.8's pilgrims by the houses at the Sphorakion crossroads (CITY_SPOTS.oath): part of each one's
## disk is where a 120 px man (0.45) cannot stand, and he used to walk at such a spot until the
## scene ended. 5.3's brawlers flail round (11, 11.5) on
## Zara, half a tile from a tent: they spent almost half the time pressed against it.
## (it.each: '%s keeps moving for a minute (seeds 1 to 40)'.)
func _keeps_moving(what: String, map_key: String, who: String, kind: String, at: SvProjection.Vec2,
		center: SvProjection.Vec2, radius: float, speed: float) -> void:
	var map: GameMap = _stage(map_key)
	check(_blocked_share(map, center, radius, 0.45) > 0.1, "%s: blocked share" % what)
	for s: int in range(1, 41):
		SvRandom.seed(s)
		var r: Array[float] = _wander(map, who, kind, at, center, radius, speed, 60)
		# Held back at most STORY.WANDER.STUCK before it heads elsewhere (a wanderer's one-frame
		# pauses aside).
		check(r[0] < Config.STORY.WANDER.STUCK + 3.0 / 60.0, "%s: seed %d: held %s" % [what, s, str(r[0])])
		check_eq(int(r[1]), 0, "%s: seed %d" % [what, s])

func test_7_8_the_pilgrim_keeps_moving_for_a_minute_seeds_1_to_40() -> void:
	_keeps_moving("7.8: the pilgrim", "city", "pilgrim", "wander", _oath("p1"), _oath("p1"), 1, 0.8)

func test_7_8_the_knight_keeps_moving_for_a_minute_seeds_1_to_40() -> void:
	_keeps_moving("7.8: the knight", "city", "knight", "wander", _oath("p2"), _oath("p2"), 1, 0.8)

func test_5_3_the_venetian_brawler_keeps_moving_for_a_minute_seeds_1_to_40() -> void:
	_keeps_moving("5.3: the Venetian brawler", "zara", "venetian", "flail", SvProjection.Vec2.new(10.6, 12.4),
		SvProjection.Vec2.new(11, 11.5), 1.2, 1.4)

func test_5_3_the_knight_brawler_keeps_moving_for_a_minute_seeds_1_to_40() -> void:
	_keeps_moving("5.3: the knight brawler", "zara", "knight", "flail", SvProjection.Vec2.new(11.5, 11.5),
		SvProjection.Vec2.new(11, 11.5), 1.2, 1.4)

func test_draws_the_spot_it_heads_for_as_it_always_has_when_its_body_fits_there() -> void:
	# In the open (nothing within 1.6 tiles of (11.5, 13.5) on the city map): the spots are the
	# same draws as before the rule, two per spot.
	var map: GameMap = _city()
	var at: SvProjection.Vec2 = SvProjection.Vec2.new(11.5, 13.5)
	check_eq(map.circle_blocked(at.x, at.y, 1.6), false)
	# The draws the TS records as Math.random is called: the stream of seed 7, the actor's own (its clock) first.
	SvRandom.seed(7)
	var stream: Array[float] = []
	for k: int in 4:
		stream.append(SvRandom.random())
	SvRandom.seed(7)
	var a: Actor = Actor.new("pilgrim", "pilgrim", at.x, at.y)
	a.set_behavior({"kind": "wander", "center": at, "radius": 1.0, "speed": 0.8})
	var n: int = SvRandom.draws
	var player: Entity = Entity.new()
	player.gx = 40
	player.gy = 13.5
	a.step(1.0 / 60.0, map, player)
	# The spot (two draws) and the step's pause check (one).
	check_eq(SvRandom.draws - n, 3)
	var u: float = stream[n]
	var v: float = stream[n + 1]
	var want: SvProjection.Vec2 = SvProjection.Vec2.new(at.x + JsMath.cos(u * PI * 2) * JsMath.sqrt(v),
		at.y + JsMath.sin(u * PI * 2) * JsMath.sqrt(v))
	# It walks straight at it.
	var heading: float = JsMath.atan2(a.gy - at.y, a.gx - at.x)
	check(absf(heading - JsMath.atan2(want.y - at.y, want.x - at.x)) < 1e-6, "heading")
	a.free()
	player.free()
