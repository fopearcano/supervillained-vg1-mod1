## Port of tests/apron.test.ts
extends TestCase
## The apron (godot/src/systems/world/apron.gd): every it() of "apron" as a test_* method, then the fixtures of
## scripts/godot/dump/apron.dump.ts (the TS apron in the harness's Chromium), compared exactly (integer maths and
## hash2 only):
## - `apron/ring`: apronGround and apronDecor over the 12-tile ring round LEVEL_1, `city` and `venice`, for the stage's
##   own fill and the others (forest, wall, deep water), forest on and off, with the renderer's groundAt and without;
## - `apron/rect`: tilesInRect over 1,000 rectangles, pads and belows made here by the dump's generator (`_rect_inputs`:
##   the same Rng draws in the same order).

## hash2 as the Callable apronDecor takes (a static method passed as a value is unreliable: wrapped).
var hash2: Callable = func(a: int, b: int, s: int) -> float: return Rng.hash2(a, b, s)

# Walls behind (row 0), forest on the left and the front row, the sea on the right, open floor
# at the bottom right corner (a room's edge left open).
var level: Level.LevelData = Level.parse_ascii_map([
	"%%%%%%~~",
	"#.....~~",
	"#..S..~~",
	"#......_",
	"######__",
], ".", false)
var map: GameMap = GameMap.new(level)

# --- tests/apron.test.ts, "apron" --------------------------------------------------------------------------------------

func test_continues_a_solid_edge_outwards() -> void:
	check_eq(Apron.apron_ground(level, 3, -1, Tiles.Ground.FOREST), Tiles.Ground.WALL)
	check_eq(Apron.apron_ground(level, 3, -9, Tiles.Ground.FOREST), Tiles.Ground.WALL)
	check_eq(Apron.apron_ground(level, -1, 2, Tiles.Ground.WALL), Tiles.Ground.FOREST)
	check_eq(Apron.apron_ground(level, 9, 1, Tiles.Ground.FOREST), Tiles.Ground.DEEP)
	check_eq(Apron.apron_ground(level, 2, 7, Tiles.Ground.WALL), Tiles.Ground.FOREST)

func test_takes_the_corner_tile_beyond_a_corner() -> void:
	check_eq(Apron.apron_ground(level, -3, -3, Tiles.Ground.DEEP), Tiles.Ground.WALL)
	check_eq(Apron.apron_ground(level, 12, -2, Tiles.Ground.FOREST), Tiles.Ground.DEEP)

func test_never_continues_open_ground_the_fill_instead() -> void:
	check_eq(Apron.apron_ground(level, 8, 3, Tiles.Ground.WALL), Tiles.Ground.WALL)
	check_eq(Apron.apron_ground(level, 10, 6, Tiles.Ground.DEEP), Tiles.Ground.DEEP)
	check_eq(Apron.apron_ground(level, 7, 5, Tiles.Ground.FOREST), Tiles.Ground.FOREST)

func test_is_the_maps_own_ground_inside_it() -> void:
	check_eq(Apron.apron_ground(level, 1, 1, Tiles.Ground.WALL), Tiles.Ground.GRASS)
	check_eq(Apron.apron_ground(level, 7, 3, Tiles.Ground.WALL), Tiles.Ground.FLOOR)
	# The TS takes any ApronMap: a GameMap gives the same.
	check_eq(Apron.apron_ground(map, 7, 3, Tiles.Ground.WALL), Tiles.Ground.FLOOR)
	check_eq(Apron.apron_ground(map, 3, -9, Tiles.Ground.FOREST), Tiles.Ground.WALL)

func _same(a: Apron.ApronDecor, b: Apron.ApronDecor) -> bool:
	if a == null or b == null:
		return a == null and b == null
	return a.key == b.key and a.variant == b.variant

func test_stands_trees_wall_blocks_and_galleys_by_the_border_rules() -> void:
	var walkable: Callable = func(i: int, j: int) -> bool: return map.is_walkable(i, j)
	var near: Callable = func(i: int, j: int) -> bool:
		for b: int in range(-2, 3):
			for a: int in range(-2, 3):
				if walkable.call(i + a, j + b):
					return true
		return false
	var trees: int = 0
	var blocks: int = 0
	for j: int in range(-10, 15):
		for i: int in range(-10, 18):
			if map.in_bounds(i, j):
				continue
			var g: int = Apron.apron_ground(level, i, j, Tiles.Ground.WALL)
			var d: Apron.ApronDecor = Apron.apron_decor(g, i, j, walkable, hash2, true)
			if d == null:
				continue
			var at: String = "(%d, %d)" % [i, j]
			if d.key == "forestTree":
				check_eq(g, Tiles.Ground.FOREST, at)
				trees += 1
			if d.key == "wallBlock":
				check_eq(g, Tiles.Ground.WALL, at)
				check_eq(near.call(i, j), true, at)
				blocks += 1
			if d.key == "galley":
				check_eq(g, Tiles.Ground.DEEP, at)
				for b: int in range(-4, 5):
					for a: int in range(-4, 5):
						check_eq(walkable.call(i + a, j + b), false, at)
			# The same tile always gets the same thing.
			check(_same(Apron.apron_decor(g, i, j, walkable, hash2, true), d), at + ": the same again")
	check(trees > 0, "trees %d" % trees)
	check(blocks > 0, "blocks %d" % blocks)
	# No trees where the stage has none.
	check(Apron.apron_decor(Tiles.Ground.FOREST, -1, 2, walkable, func(_a: int, _b: int, _s: int) -> float: return 0.0, false) == null,
		"no trees")

func test_sails_a_galley_on_open_sea_only_never_up_a_canal_run_out_past_the_edge() -> void:
	# A city edge (row 0) cut by a canal two tiles wide (columns 4-5) down to the sea (rows 6-7).
	var venice: Level.LevelData = Level.parse_ascii_map(["%%%%~~%%%%", "%%%%~~%%%%", "..........", "....S.....", "..........",
		"..........", "~~~~~~~~~~", "~~~~~~~~~~"], ".", false)
	var vmap: GameMap = GameMap.new(venice)
	var walkable: Callable = func(i: int, j: int) -> bool: return vmap.is_walkable(i, j)
	var ground_at: Callable = func(i: int, j: int) -> int:
		return vmap.ground_at(i, j) if vmap.in_bounds(i, j) else Apron.apron_ground(venice, i, j, Tiles.Ground.WALL)
	var canal: int = 0
	var sea: int = 0
	for j: int in range(-60, 70):
		for i: int in range(-40, 50):
			if vmap.in_bounds(i, j) or int(ground_at.call(i, j)) != Tiles.Ground.DEEP:
				continue
			var d: Apron.ApronDecor = Apron.apron_decor(Tiles.Ground.DEEP, i, j, walkable, hash2, true, ground_at)
			var without: Apron.ApronDecor = Apron.apron_decor(Tiles.Ground.DEEP, i, j, walkable, hash2, true)
			var at: String = "(%d, %d)" % [i, j]
			if j < 0 and i >= 4 and i <= 5:
				# The canal run north out of the map: galleys without the rule, none with it.
				if without != null:
					canal += 1
				check(d == null, at)
			elif d != null:
				sea += 1
				for b: int in range(-3, 4):
					for a: int in range(-3, 4):
						check_eq(ground_at.call(i + a, j + b), Tiles.Ground.DEEP, at)
				check(_same(without, d), at + ": the same without the rule")
	check(canal > 0, "canal %d" % canal)
	check(sea > 0, "sea %d" % sea)

func test_draws_no_galley_within_apron_galley_gap_tiles_of_another() -> void:
	var walkable: Callable = func(_i: int, _j: int) -> bool: return false
	var deep: Callable = func(_i: int, _j: int) -> int: return Tiles.Ground.DEEP
	var galleys: Array[Vector2i] = []
	for j: int in 160:
		for i: int in 160:
			if Apron.apron_decor(Tiles.Ground.DEEP, i, j, walkable, hash2, true, deep) != null:
				galleys.append(Vector2i(i, j))
	check(galleys.size() > 20, "galleys %d" % galleys.size())
	for p: Vector2i in galleys:
		for q: Vector2i in galleys:
			if p != q:
				var gap: int = maxi(absi(p.x - q.x), absi(p.y - q.y))
				check(gap > Apron.APRON_GALLEY_GAP, "(%d, %d) (%d, %d)" % [p.x, p.y, q.x, q.y])

func test_finds_every_tile_a_screen_rectangle_shows() -> void:
	var view: Depth.Rect = Depth.Rect.new(-120, -40, 216, 400)
	var r: Apron.TileRange = Apron.tiles_in_rect(view)
	var missed: int = 0
	for j: int in range(r.j0 - 20, r.j1 + 21):
		for i: int in range(r.i0 - 20, r.i1 + 21):
			var top: SvProjection.Vec2 = SvProjection.grid_to_screen(i, j)
			# The tile's diamond: from its top vertex, 32 px wide and 16 px tall.
			var shows: bool = top.x + 16 > view.x and top.x - 16 < view.x + view.w and top.y + 16 > view.y \
				and top.y < view.y + view.h
			if shows and not (i >= r.i0 and i <= r.i1 and j >= r.j0 and j <= r.j1):
				missed += 1
	check_eq(missed, 0, "tiles shown outside the range")

# --- Fixtures ------------------------------------------------------------------------------------------------------

## _lib.ts fnv1a over bytes.
static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## story/engine/stage.ts apronFill (module-private there, ported with stage.ts later): a solid ground of the legend,
## forest otherwise.
static func _apron_fill(symbol: String) -> int:
	var e: Tiles.LegendEntry = Tiles.LEGEND.get(symbol)
	var g: int = e.ground if e != null else Tiles.BASE
	return g if g != Tiles.BASE and not Tiles.is_ground_walkable(g) and g != Tiles.Ground.VOID else Tiles.Ground.FOREST

## The dump's three maps: [key, parsed level, the stage's own fill].
static func _three_maps() -> Array:
	var out: Array = [["greenzone", Level.load_level(Levels.LEVEL_1), Tiles.Ground.FOREST]]
	for key: String in ["city", "venice"]:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var symbol: String = def.apron if def.apron != "" else StoryMaps.APRON_BY_THEME[def.theme]
		out.append([key, Level.parse_ascii_map(def.rows, def.base, false), _apron_fill(symbol)])
	return out

const LETTER: Dictionary[String, int] = {"forestTree": 116, "wallBlock": 119, "galley": 103}

static func _decor_char(dec: Apron.ApronDecor) -> String:
	return char(LETTER[dec.key] + dec.variant) if dec != null else "."

static func _counts(s: String) -> Dictionary:
	var out: Dictionary = {}
	for k: int in s.length():
		out[s[k]] = int(out.get(s[k], 0)) + 1
	return out

func _check_string(got: String, want: String, label: String) -> void:
	if got == want:
		return
	var at: int = 0
	while at < mini(got.length(), want.length()) and got[at] == want[at]:
		at += 1
	check(false, "%s: first difference at %d (got %s, want %s)" % [label, at, got.substr(at, 1), want.substr(at, 1)])

func test_ring_fixtures() -> void:
	var cases: Array = Fixtures.load("apron/ring")
	var maps: Array = _three_maps()
	check_eq(cases.size(), maps.size(), "three maps")
	for mi: int in cases.size():
		var c: Dictionary = cases[mi]
		var key: String = maps[mi][0]
		check_eq(str(c["key"]), key)
		var m: GameMap = GameMap.new(maps[mi][1])
		check_eq([m.width, m.height], [int(c["width"]), int(c["height"])], key)
		var walkable: Callable = func(i: int, j: int) -> bool: return m.is_walkable(i, j)
		var runs: Array = c["runs"]
		check_eq(int(runs[0]["fill"]), int(maps[mi][2]), key + ": the stage's own fill")
		for k: int in runs.size():
			var run: Dictionary = runs[k]
			var fill: int = int(run["fill"])
			var ground_at: Callable = func(i: int, j: int) -> int:
				return m.ground_at(i, j) if m.in_bounds(i, j) else Apron.apron_ground(m, i, j, fill)
			var ground: PackedByteArray = PackedByteArray()
			var decor: PackedByteArray = PackedByteArray()
			var bare: PackedByteArray = PackedByteArray()
			var loose: PackedByteArray = PackedByteArray()
			for j: int in range(-12, m.height + 12):
				for i: int in range(-12, m.width + 12):
					if m.in_bounds(i, j):
						continue
					var g: int = Apron.apron_ground(m, i, j, fill)
					ground.append(97 + g)
					decor.append(_decor_char(Apron.apron_decor(g, i, j, walkable, hash2, true, ground_at)).unicode_at(0))
					bare.append(_decor_char(Apron.apron_decor(g, i, j, walkable, hash2, false, ground_at)).unicode_at(0))
					loose.append(_decor_char(Apron.apron_decor(g, i, j, walkable, hash2, true)).unicode_at(0))
			var strings: Dictionary[String, PackedByteArray] = {"ground": ground, "decor": decor, "bare": bare, "loose": loose}
			for which: String in strings:
				var label: String = "%s fill %d %s" % [key, fill, which]
				var s: String = strings[which].get_string_from_ascii()
				if k == 0:
					_check_string(s, run[which], label)
				else:
					check_eq(fnv1a(strings[which]), int(run[which]["hash"]), label)
					var want: Dictionary = {}
					for ch: String in run[which]["counts"]:
						want[ch] = int(run[which]["counts"][ch])
					check_eq(_counts(s), want, label + " counts")

## The dump's rectangles (apron.dump.ts `rect`): [x, y, w, h, pad, below].
static func _rect_inputs(rng: Rng) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for span: Array in [[-3000.0, 6000.0], [-500.0, 4000.0], [0.0, 600.0], [0.0, 900.0]]:
		var whole: bool = rng.next() < 0.5
		var v: float = float(span[0]) + rng.next() * float(span[1])
		out.append(floorf(v) if whole else v)
	for choice: Array in [[0.0, 32.0, 48.0], [0.0, 64.0, 128.0]]:
		var k: int = floori(rng.next() * 3)
		out.append(float(choice[k]) if k < 2 else rng.next() * float(choice[2]))
	return out

func test_rect_fixtures() -> void:
	var c: Dictionary = Fixtures.load("apron/rect")
	var rng: Rng = Rng.new(c["seed"])
	var bytes: PackedByteArray = PackedByteArray()
	var out: Array = c["out"]
	var first: Array = c["first"]
	var wrong: int = -1
	for n: int in out.size():
		var v: PackedFloat64Array = _rect_inputs(rng)
		bytes.append_array(v.to_byte_array())
		if n < first.size():
			for k: int in 6:
				check_bits(v[k], Fixtures.num(first[n][k]), "rect %d input %d" % [n, k])
		var r: Apron.TileRange = Apron.tiles_in_rect(Depth.Rect.new(v[0], v[1], v[2], v[3]), v[4], v[5])
		var want: Array = out[n]
		if [r.i0, r.i1, r.j0, r.j1] != [int(want[0]), int(want[1]), int(want[2]), int(want[3])] and wrong < 0:
			wrong = n
	check_eq(fnv1a(bytes), int(c["inputs"]), "the inputs")
	check(wrong < 0, "tilesInRect differs at rectangle %d" % wrong)
	# The defaults (pad 0, below 0) are the TS's.
	var view: Depth.Rect = Depth.Rect.new(-120, -40, 216, 400)
	var a: Apron.TileRange = Apron.tiles_in_rect(view)
	var b: Apron.TileRange = Apron.tiles_in_rect(view, 0.0, 0.0)
	check_eq([a.i0, a.i1, a.j0, a.j1], [b.i0, b.i1, b.j0, b.j1], "the defaults")
