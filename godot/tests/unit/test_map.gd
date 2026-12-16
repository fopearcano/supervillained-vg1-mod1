## Port of tests/map.test.ts
extends TestCase
## GameMap (godot/src/systems/world/map.gd): every it() of "collision", "player collision (slideCircle: push-out)" and
## "pollution and zone health" as a test_* method, then the fixtures of scripts/godot/dump/map.dump.ts (the TS map in
## the harness's Chromium over LEVEL_1, `city` and `venice`), compared exactly: only + - * /, floor, max, min, hypot
## (V8's, ported exactly) and sqrt (correctly rounded) make them.
## - `map/collision`: 10,000 calls of circleBlocked, lineClear, moveCircle and slideCircle per map, their inputs made
##   here by the dump's generator (`Gen`, `_radius`, `_delta` below: the same Rng draws in the same order);
## - `map/queries`: isWalkable and propAt over each map and 2 tiles round it, nearestProp, poopSurfaceAt, isWaterAt and
##   progressAt at 2,000 points;
## - `map/bfs`: bfs from the start and 3 walkable tiles of every map of godot/data/maps/ (exitDistance itself is
##   test_level.gd's `world/parsed_maps`);
## - `map/dirt`: 400 calls of stampDirt / clean / update on LEVEL_1 and venice: what each returns, cleanCount, health(),
##   the fresh map's entries and the changed set after each; the dirt field and dirtAt at the end.

const ROWS: Array = ["##########", "#S.......#", "#........#", "#...T....#", "#........#", "#=====...#", "#,,,B...E#", "##########"]

const CALLS: int = 10000
const QUERIES: int = 2000
const CHUNK: int = 500
const POOP_LETTER: Dictionary[String, String] = {"low": "l", "medium": "m", "heavy": "h"}

func _map_of(rows: Array) -> GameMap:
	return GameMap.new(Level.parse_ascii_map(rows))

# --- tests/map.test.ts, "collision" --------------------------------------------------------------------------------

func test_blocks_the_forest_border() -> void:
	var m: GameMap = _map_of(ROWS)
	check_eq(m.circle_blocked(1.1, 1.5, 0.25), true)
	check_eq(m.circle_blocked(1.5, 1.5, 0.25), false)

func test_slides_along_walls_instead_of_stopping() -> void:
	var m: GameMap = _map_of(ROWS)
	# Moving diagonally into the top wall keeps the x motion.
	var r: GameMap.MoveResult = m.move_circle(3.5, 1.3, 0.1, -0.1, 0.25)
	check(r.x > 3.5, "x %s > 3.5" % r.x)
	check(r.y >= 1.25, "y %s >= 1.25" % r.y)

func test_pushes_out_of_tree_trunks() -> void:
	var m: GameMap = _map_of(ROWS)
	var r: GameMap.MoveResult = m.move_circle(4.5, 2.95, 0.0, 0.3, 0.25)
	check(JsMath.hypot(r.x - 4.5, r.y - 3.5) >= 0.25 + 0.32 - 1e-6, "out of the trunk")

func test_bushes_are_walkable() -> void:
	var m: GameMap = _map_of(ROWS)
	check_eq(m.is_walkable(4, 6), true)
	check_eq(m.is_walkable(4, 3), false)

# --- "player collision (slideCircle: push-out)" ------------------------------------------------------------------------

const LONE: Array = ["############", "#S.........#", "#..........#", "#..........#", "#..........#", "#....#.....#", "#..........#",
	"#..........#", "#..........#", "#.........E#", "############"]

func test_rounds_a_corner_that_juts_out() -> void:
	var big_r: float = Config.PLAYER.RADIUS
	var step: float = Config.PLAYER.WALK_SPEED / 60.0
	var m: GameMap = _map_of(LONE)
	check_eq(m.is_blocked_tile(5, 5), true)
	# Touching the tile's corner (5, 5) diagonally from the outside, pushed along its top face (+x).
	var off: float = (big_r + 0.01) * (JsMath.SQRT2 / 2.0)
	var run: Callable = func(slide: bool) -> float:
		var x: float = 5 - off
		var y: float = 5 - off
		for k: int in 30:
			var r: GameMap.MoveResult = m.slide_circle(x, y, step, 0.0, big_r) if slide else m.move_circle(x, y, step, 0.0, big_r)
			x = r.x
			y = r.y
		return JsMath.hypot(x - (5 - off), y - (5 - off))
	var moved: float = run.call(false)
	check(moved < 0.01, "moveCircle stops dead (%s)" % moved)
	var slid: float = run.call(true)
	check(slid > 0.5, "slideCircle rounds it (%s)" % slid)

func test_slides_along_a_flat_wall_at_the_tangential_speed() -> void:
	var big_r: float = Config.PLAYER.RADIUS
	var m: GameMap = _map_of(LONE)
	# Against the top border (row 0), pushing diagonally into it.
	var x: float = 3.5
	var y: float = 1 + big_r + 0.001
	for k: int in 20:
		var r: GameMap.MoveResult = m.slide_circle(x, y, 0.05, -0.05, big_r)
		check_eq(r.blocked, true, "step %d" % k)
		x = r.x
		y = r.y
	# toBeCloseTo(v, 9): within 5e-10.
	check(absf(x - (3.5 + 20 * 0.05)) < 5e-10, "x %s" % x)
	check(y >= 1 + big_r, "y %s >= 1 + R" % y)
	check(y < 1 + big_r + 0.001, "y %s < 1 + R + 0.001" % y)
	# Free ground: moves the whole step, not blocked.
	var free: GameMap.MoveResult = m.slide_circle(6.5, 3.5, 0.05, 0.05, big_r)
	check_bits(free.x, 6.5 + 0.05)
	check_bits(free.y, 3.5 + 0.05)
	check_eq(free.blocked, false)

func test_slides_around_solid_props_like_move_circle() -> void:
	var m: GameMap = _map_of(ROWS)
	var r: GameMap.MoveResult = m.slide_circle(4.5, 2.95, 0.0, 0.3, 0.25)
	check(JsMath.hypot(r.x - 4.5, r.y - 3.5) >= 0.25 + 0.32 - 1e-6, "out of the trunk")
	check_eq(m.circle_blocked(r.x, r.y, 0.25), false)

func test_never_ends_inside_a_blocked_tile() -> void:
	var big_r: float = Config.PLAYER.RADIUS
	# Corners, a one-tile gap, a diagonal pinch, a nook and a tree.
	var m: GameMap = _map_of(["##########", "#S.......#", "#.##.#...#", "#.#..#.#.#", "#...#..T.#", "#.#...#..#", "#..##....#",
		"#.......E#", "##########"])
	var rng: Rng = Rng.new(7)
	var x: float = 1.5
	var y: float = 1.5
	var dir: float = 0.0
	var inside: int = 0
	for k: int in 1000:
		if rng.chance(0.1):
			dir = rng.range(0.0, PI * 2)
		var length: float = rng.range(0.0, Config.PLAYER.RUN_SPEED / 60.0)
		var r: GameMap.MoveResult = m.slide_circle(x, y, JsMath.cos(dir) * length, JsMath.sin(dir) * length, big_r)
		if m.circle_blocked(r.x, r.y, big_r):
			inside += 1
		x = r.x
		y = r.y
	check_eq(inside, 0, "steps ending inside")

# --- "pollution and zone health" -----------------------------------------------------------------------------------

func test_starts_fully_clean() -> void:
	var m: GameMap = _map_of(ROWS)
	check_bits(m.health(), 1.0)
	check(m.playable_count > 30, "playableCount %d" % m.playable_count)

func test_stamping_pollutes_tiles_and_lowers_health_cleaning_restores_it() -> void:
	var m: GameMap = _map_of(ROWS)
	var n: int = m.stamp_dirt(3.5, 2.5, 1.6, 1.0)
	check(n > 3, "newly polluted %d" % n)
	# toBeCloseTo(v, 9): within 5e-10.
	check(absf(m.health() - float(m.playable_count - n) / float(m.playable_count)) < 5e-10, "health")
	check(m.dirt_at(3.5, 2.5) >= Config.POLLUTION.CLEAN_THRESHOLD, "polluted at the centre")
	var cleaned: int = m.clean(3.5, 2.5, 2.2)
	check_eq(cleaned, n)
	check_bits(m.health(), 1.0)
	check(m.fresh.size() > 0, "fresh tiles")

func test_never_counts_a_tile_twice() -> void:
	var m: GameMap = _map_of(ROWS)
	var a: int = m.stamp_dirt(3.5, 2.5, 1.6, 1.0)
	var b: int = m.stamp_dirt(3.5, 2.5, 1.6, 1.0)
	check_eq(b, 0)
	check_eq(m.clean_count, m.playable_count - a)

func test_classifies_poop_surfaces() -> void:
	var m: GameMap = _map_of(ROWS)
	check_eq(m.poop_surface_at(2.5, 5.5), "heavy")
	check_eq(m.poop_surface_at(1.5, 6.5), "low")
	check_eq(m.poop_surface_at(4.5, 6.5), "low")
	check_eq(m.poop_surface_at(6.5, 2.5), "medium")
	# poopFootprint: the config's own footprints.
	check(m.poop_footprint("low") == Config.POOP.LOW and m.poop_footprint("heavy") == Config.POOP.HEAVY \
		and m.poop_footprint("medium") == Config.POOP.MEDIUM, "poopFootprint")

# --- The fixtures' generator (map.dump.ts) ------------------------------------------------------------------------------

## Bytes appended little-endian (map.dump.ts `Bytes`), hashed with FNV-1a.
class Bytes extends RefCounted:
	var buf: PackedByteArray = PackedByteArray()
	var n: int = 0

	func _room(k: int) -> void:
		if n + k > buf.size():
			buf.resize(maxi(buf.size() * 2, n + k + 4096))

	func u8(x: int) -> void:
		_room(1)
		buf[n] = x & 255
		n += 1

	func i32(x: int) -> void:
		_room(4)
		buf.encode_s32(n, x)
		n += 4

	func f32(x: float) -> void:
		_room(4)
		buf.encode_float(n, x)
		n += 4

	func f64(x: float) -> void:
		_room(8)
		buf.encode_double(n, x)
		n += 8

	## _lib.ts fnv1a over the bytes appended.
	func fnv() -> int:
		var h: int = 0x811c9dc5
		for k: int in n:
			h = ((h ^ buf[k]) * 0x01000193) & 0xFFFFFFFF
		return h

	func clear() -> void:
		n = 0

## _lib.ts fnv1a over bytes.
static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## The dump's `Gen`: the map's blocked tiles next to open ground and its solid props, and points near them.
class Gen extends RefCounted:
	var m: GameMap
	var edges: PackedInt32Array = PackedInt32Array()
	var solids: Array[GameMap.MapProp] = []

	func _init(p_m: GameMap) -> void:
		m = p_m
		for j: int in m.height:
			for i: int in m.width:
				if not m.is_blocked_tile(i, j):
					continue
				var nbs: Array[Vector2i] = [Vector2i(i + 1, j), Vector2i(i - 1, j), Vector2i(i, j + 1), Vector2i(i, j - 1)]
				for nb: Vector2i in nbs:
					if m.in_bounds(nb.x, nb.y) and not m.is_blocked_tile(nb.x, nb.y):
						edges.append(m.index(i, j))
						break
		for p: GameMap.MapProp in m.props:
			if p.info.solid:
				solids.append(p)

	func point(rng: Rng) -> PackedFloat64Array:
		var c: float = rng.next()
		if c < 0.25 or edges.is_empty():
			var x: float = -1.5 + rng.next() * float(m.width + 3)
			var y: float = -1.5 + rng.next() * float(m.height + 3)
			return PackedFloat64Array([x, y])
		if c < 0.7 or solids.is_empty():
			var t: int = edges[floori(rng.next() * edges.size())]
			var ti: int = t % m.width
			var tj: int = floori(float(t - ti) / float(m.width))
			var k: float = rng.next()
			if k < 0.2:
				var x: float = float(ti + floori(rng.next() * 2))
				var y: float = float(tj + floori(rng.next() * 2))
				return PackedFloat64Array([x, y])
			if k < 0.4:
				var side: int = floori(rng.next() * 2)
				var x: float = float(ti + side) + (rng.next() - 0.5) * 0.02
				var y: float = float(tj) - 0.5 + rng.next() * 2
				return PackedFloat64Array([x, y])
			var x: float = float(ti) - 0.75 + rng.next() * 2.5
			var y: float = float(tj) - 0.75 + rng.next() * 2.5
			return PackedFloat64Array([x, y])
		var p: GameMap.MapProp = solids[floori(rng.next() * solids.size())]
		var x: float = p.x - 1.2 + rng.next() * 2.4
		var y: float = p.y - 1.2 + rng.next() * 2.4
		return PackedFloat64Array([x, y])

static func _radius(rng: Rng) -> float:
	if rng.next() < 0.4:
		return Config.PLAYER.RADIUS
	return 0.05 + rng.next() * 0.6

static func _delta(rng: Rng) -> PackedFloat64Array:
	var c: float = rng.next()
	if c < 0.05:
		return PackedFloat64Array([0.0, 0.0])
	var s: float
	if c < 0.5:
		s = Config.PLAYER.WALK_SPEED / 60.0
	elif c < 0.75:
		s = Config.PLAYER.RUN_SPEED / 60.0
	else:
		s = rng.next() * 0.6
	var dx: float = (rng.next() * 2 - 1) * s
	var dy: float = (rng.next() * 2 - 1) * s
	return PackedFloat64Array([dx, dy])

## The dump's three maps by key: LEVEL_1 loaded, a story stage parsed as stage.ts parses it.
static func _level(key: String) -> Level.LevelData:
	if key == "greenzone":
		return Level.load_level(Levels.LEVEL_1)
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	return Level.parse_ascii_map(def.rows, def.base, false)

## The first index where two strings differ, -1 when equal.
static func _first_difference(a: String, b: String) -> int:
	for k: int in mini(a.length(), b.length()):
		if a[k] != b[k]:
			return k
	return -1 if a.length() == b.length() else mini(a.length(), b.length())

func _check_string(got: String, want: String, label: String) -> void:
	var at: int = _first_difference(got, want)
	check(at < 0, "%s: first difference at %d (got %s, want %s)" % [label, at, got.substr(at, 1), want.substr(at, 1)])

# --- Fixtures ------------------------------------------------------------------------------------------------------

func test_collision_fixtures_circle_blocked_and_line_clear() -> void:
	var cases: Array = Fixtures.load("map/collision")
	check_eq(cases.size(), 3, "three maps")
	for c: Dictionary in cases:
		var key: String = c["key"]
		var m: GameMap = GameMap.new(_level(key))
		var gen: Gen = Gen.new(m)
		check_eq(gen.edges.size(), int(c["edges"]), key + ": edges")
		check_eq(gen.solids.size(), int(c["solids"]), key + ": solids")
		# circleBlocked
		var spec: Dictionary = c["circleBlocked"]
		var rng: Rng = Rng.new(spec["seed"])
		var ins: Bytes = Bytes.new()
		var out: PackedByteArray = PackedByteArray()
		out.resize(CALLS)
		for n: int in CALLS:
			var p: PackedFloat64Array = gen.point(rng)
			var r: float = _radius(rng)
			ins.f64(p[0])
			ins.f64(p[1])
			ins.f64(r)
			out[n] = 49 if m.circle_blocked(p[0], p[1], r) else 48
		check_eq(ins.fnv(), int(spec["inputs"]), key + ": circleBlocked's inputs")
		_check_string(out.get_string_from_ascii(), spec["out"], key + ": circleBlocked")
		# lineClear
		spec = c["lineClear"]
		rng = Rng.new(spec["seed"])
		ins.clear()
		for n: int in CALLS:
			var p: PackedFloat64Array = gen.point(rng)
			var length: float = rng.next() * 3
			var x1: float = p[0] + (rng.next() * 2 - 1) * length
			var y1: float = p[1] + (rng.next() * 2 - 1) * length
			var r: float = _radius(rng)
			var default_step: bool = rng.next() < 0.75
			var step: float = -1.0
			if not default_step:
				step = 0.1 + rng.next() * 0.4
			for v: float in [p[0], p[1], x1, y1, r, step]:
				ins.f64(v)
			var clear: bool = m.line_clear(p[0], p[1], x1, y1, r) if default_step else m.line_clear(p[0], p[1], x1, y1, r, step)
			out[n] = 49 if clear else 48
		check_eq(ins.fnv(), int(spec["inputs"]), key + ": lineClear's inputs")
		_check_string(out.get_string_from_ascii(), spec["out"], key + ": lineClear")

func _moves(c: Dictionary, fn: String, slide: bool) -> void:
	var key: String = c["key"]
	var m: GameMap = GameMap.new(_level(key))
	var gen: Gen = Gen.new(m)
	var spec: Dictionary = c[fn]
	var rng: Rng = Rng.new(spec["seed"])
	var ins: Bytes = Bytes.new()
	var out: Bytes = Bytes.new()
	var chunks: Array[int] = []
	var blocked: int = 0
	var first: Array = spec["first"]
	for n: int in CALLS:
		var p: PackedFloat64Array = gen.point(rng)
		var dl: PackedFloat64Array = _delta(rng)
		var r: float = _radius(rng)
		for v: float in [p[0], p[1], dl[0], dl[1], r]:
			ins.f64(v)
		var res: GameMap.MoveResult = m.slide_circle(p[0], p[1], dl[0], dl[1], r) if slide \
			else m.move_circle(p[0], p[1], dl[0], dl[1], r)
		out.f64(res.x)
		out.f64(res.y)
		out.u8(1 if res.blocked else 0)
		if res.blocked:
			blocked += 1
		if n < first.size():
			var want_in: Array = first[n][0]
			var want_out: Array = first[n][1]
			var label: String = "%s %s call %d" % [key, fn, n]
			check_bits(p[0], Fixtures.num(want_in[0]), label + " x")
			check_bits(p[1], Fixtures.num(want_in[1]), label + " y")
			check_bits(dl[0], Fixtures.num(want_in[2]), label + " dx")
			check_bits(dl[1], Fixtures.num(want_in[3]), label + " dy")
			check_bits(r, Fixtures.num(want_in[4]), label + " r")
			check_bits(res.x, Fixtures.num(want_out[0]), label + " -> x")
			check_bits(res.y, Fixtures.num(want_out[1]), label + " -> y")
			check_eq(res.blocked, bool(want_out[2]), label + " -> blocked")
		if (n + 1) % CHUNK == 0:
			chunks.append(out.fnv())
			out.clear()
	check_eq(ins.fnv(), int(spec["inputs"]), "%s: %s's inputs" % [key, fn])
	check_eq(blocked, int(spec["blocked"]), "%s: %s blocked" % [key, fn])
	var want: Array = spec["chunks"]
	check_eq(chunks.size(), want.size(), "%s: %s chunks" % [key, fn])
	for k: int in mini(chunks.size(), want.size()):
		if chunks[k] != int(want[k]):
			check(false, "%s: %s differs in calls %d to %d" % [key, fn, k * CHUNK, (k + 1) * CHUNK - 1])
			break

func test_collision_fixtures_move_circle() -> void:
	for c: Dictionary in Fixtures.load("map/collision"):
		_moves(c, "moveCircle", false)

func test_collision_fixtures_slide_circle() -> void:
	for c: Dictionary in Fixtures.load("map/collision"):
		_moves(c, "slideCircle", true)

func test_query_fixtures() -> void:
	var cases: Array = Fixtures.load("map/queries")
	check_eq(cases.size(), 3, "three maps")
	for c: Dictionary in cases:
		var key: String = c["key"]
		var m: GameMap = GameMap.new(_level(key))
		var gen: Gen = Gen.new(m)
		var walkable: PackedByteArray = PackedByteArray()
		var props: Bytes = Bytes.new()
		var prop_count: int = 0
		for j: int in range(-2, m.height + 2):
			for i: int in range(-2, m.width + 2):
				walkable.append(49 if m.is_walkable(i, j) else 48)
				var p: GameMap.MapProp = m.prop_at(i, j)
				props.i32(p.id if p != null else -1)
				if p != null:
					prop_count += 1
		_check_string(walkable.get_string_from_ascii(), c["walkable"], key + ": isWalkable")
		check_eq(props.fnv(), int(c["props"]), key + ": propAt")
		check_eq(prop_count, int(c["propCount"]), key + ": propAt's props")
		var seed_value: int = int(c["seed"])
		var rng: Rng = Rng.new(seed_value)
		var preds: Array[Callable] = [
			func(_p: GameMap.MapProp) -> bool: return true,
			func(p: GameMap.MapProp) -> bool: return p.info.solid,
			func(p: GameMap.MapProp) -> bool: return not p.info.solid,
		]
		var nearest: Array = c["nearest"]
		var wrong: int = -1
		for n: int in QUERIES:
			var pt: PackedFloat64Array = gen.point(rng)
			var max_dist: float = rng.next() * 4
			var pred: Callable = preds[floori(rng.next() * 3)]
			var got: GameMap.MapProp = m.nearest_prop(pt[0], pt[1], max_dist, pred)
			if (got.id if got != null else -1) != int(nearest[n]) and wrong < 0:
				wrong = n
		check(wrong < 0, "%s: nearestProp differs at query %d" % [key, wrong])
		rng = Rng.new(seed_value + 1)
		var poop: String = ""
		for n: int in QUERIES:
			var pt: PackedFloat64Array = gen.point(rng)
			poop += POOP_LETTER[m.poop_surface_at(pt[0], pt[1])]
		_check_string(poop, c["poop"], key + ": poopSurfaceAt")
		rng = Rng.new(seed_value + 2)
		var water: String = ""
		for n: int in QUERIES:
			var pt: PackedFloat64Array = gen.point(rng)
			water += "1" if m.is_water_at(pt[0], pt[1]) else "0"
		_check_string(water, c["water"], key + ": isWaterAt")
		rng = Rng.new(seed_value + 3)
		var progress: Bytes = Bytes.new()
		var first: Array = c["progressFirst"]
		for n: int in QUERIES:
			var pt: PackedFloat64Array = gen.point(rng)
			var p: float = m.progress_at(pt[0], pt[1])
			progress.f64(p)
			if n < first.size():
				check_bits(pt[0], Fixtures.num(first[n][0]), "%s progressAt %d x" % [key, n])
				check_bits(pt[1], Fixtures.num(first[n][1]), "%s progressAt %d y" % [key, n])
				check_bits(p, Fixtures.num(first[n][2]), "%s progressAt %d" % [key, n])
		check_eq(progress.fnv(), int(c["progress"]), key + ": progressAt")

func test_bfs_fixtures() -> void:
	var cases: Array = Fixtures.load("map/bfs")
	check(cases.size() >= 34, "every map (%d)" % cases.size())
	for mi: int in cases.size():
		var c: Dictionary = cases[mi]
		var key: String = c["key"]
		var level: Level.LevelData = _level(key)
		var m: GameMap = GameMap.new(level)
		var walk: PackedInt32Array = PackedInt32Array()
		for j: int in m.height:
			for i: int in m.width:
				if m.is_walkable(i, j):
					walk.append(m.index(i, j))
		check_eq(walk.size(), int(c["walkable"]), key + ": walkable tiles")
		var rng: Rng = Rng.new(7301 + mi)
		var starts: Array[Vector2i] = [Vector2i(level.start.i, level.start.j)]
		for n: int in 3:
			var k: int = walk[floori(rng.next() * walk.size())]
			var i: int = k % m.width
			starts.append(Vector2i(i, floori(float(k - i) / float(m.width))))
		var runs: Array = c["runs"]
		for n: int in starts.size():
			var s: Vector2i = starts[n]
			var dist: PackedInt32Array = m.bfs(s.x, s.y)
			var reachable: int = 0
			for x: int in dist:
				if x >= 0:
					reachable += 1
			var want: Array = runs[n]
			check_eq([s.x, s.y], [int(want[0]), int(want[1])], "%s bfs %d: from" % [key, n])
			check_eq(fnv1a(dist.to_byte_array()), int(want[2]), "%s bfs %d from (%d, %d)" % [key, n, s.x, s.y])
			check_eq(reachable, int(want[3]), "%s bfs %d: reachable" % [key, n])

func test_dirt_fixtures() -> void:
	var cases: Array = Fixtures.load("map/dirt")
	check_eq(cases.size(), 2, "LEVEL_1 and venice")
	for mi: int in cases.size():
		var c: Dictionary = cases[mi]
		var key: String = c["key"]
		var m: GameMap = GameMap.new(_level(key))
		var gen: Gen = Gen.new(m)
		var walk: PackedInt32Array = PackedInt32Array()
		for j: int in m.height:
			for i: int in m.width:
				if m.is_walkable(i, j):
					walk.append(m.index(i, j))
		var start: Dictionary = c["start"]
		check_eq(m.playable_count, int(start["playableCount"]), key + ": playableCount")
		check_eq(m.clean_count, int(start["cleanCount"]), key + ": cleanCount")
		check_bits(m.health(), Fixtures.num(start["health"]), key + ": health")
		check_eq(m.fresh.size(), int(start["fresh"]), key + ": fresh")
		check_eq(m.changed.size(), int(start["changed"]), key + ": changed")
		var rng: Rng = Rng.new(7401 + mi)
		var fresh: Bytes = Bytes.new()
		var changed: Bytes = Bytes.new()
		var f: int = walk[floori(rng.next() * walk.size())]
		var steps: Array = c["steps"]
		for n: int in 400:
			var fi: int = f % m.width
			var fj: int = floori(float(f - fi) / float(m.width))
			var cc: float = rng.next()
			var op: String
			var returned: Variant = null
			if cc < 0.75:
				var cx: float = fi + 0.5 + (rng.next() * 2 - 1) * 4
				var cy: float = fj + 0.5 + (rng.next() * 2 - 1) * 4
				if cc < 0.45:
					var r: float = 0.5 + rng.next() * 3
					var strength: float = rng.next() * 1.1
					op = "s"
					returned = m.stamp_dirt(cx, cy, r, strength)
				else:
					var r: float = 0.5 + rng.next() * 3
					op = "c"
					returned = m.clean(cx, cy, r)
			else:
				var dt: float
				if rng.next() < 0.6:
					dt = 1.0 / 60.0
				else:
					dt = rng.next() * 0.8
				m.update(dt)
				op = "u"
			fresh.clear()
			for k: int in m.fresh:
				fresh.i32(k)
				fresh.f64(m.fresh[k])
			changed.clear()
			for k: int in m.changed:
				changed.i32(k)
				changed.f32(m.dirt[k])
			var want: Array = steps[n]
			var got: Array = [op, returned, m.clean_count, m.fresh.size(), fresh.fnv(), m.changed.size(), changed.fnv()]
			var expected: Array = [want[0], null if want[1] == null else int(want[1]), int(want[2]), int(want[4]), int(want[5]),
				int(want[6]), int(want[7])]
			var health_ok: bool = JsNumber.raw(m.health()) == JsNumber.raw(Fixtures.num(want[3]))
			m.changed.clear()
			if got != expected or not health_ok:
				check(false, "%s: call %d (%s) differs: got %s health %s, want %s health %s" % [key, n, op, str(got),
					JsNumber.bits(m.health()), str(expected), JsNumber.bits(Fixtures.num(want[3]))])
				break
			if op == "u" and rng.next() < 0.2:
				f = walk[floori(rng.next() * walk.size())]
		check_eq(fnv1a(m.dirt.to_byte_array()), int(c["dirt"]), key + ": the dirt field")
		var prng: Rng = Rng.new(7451 + mi)
		var at: Array = c["dirtAt"]
		for n: int in 200:
			var pt: PackedFloat64Array = gen.point(prng)
			check_bits(m.dirt_at(pt[0], pt[1]), Fixtures.num(at[n]), "%s dirtAt %d" % [key, n])
