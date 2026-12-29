## Port of tests/projection.test.ts
extends TestCase
## Every it() of tests/projection.test.ts, then the projection fixtures (scripts/godot/dump/projection.dump.ts, computed
## in the harness's Chromium): grid <-> screen, screenDirToGrid, gridVecToScreen, tileCenterScreen and depthKey bit for
## bit (+ - * / and JS's hypot only); dirFromScreenVector and dirFromGridVector over the sector edges (vectors exactly on
## an edge and an ulp either side) and random vectors; dirFromGridVectorSticky for every current direction over the TS
## test's stick angles, a sweep every 0.25 degree and each band's two ends, with a NaN band and an infinite one too
## (Math.min's NaN rule: JsMath.min, never minf); dirToScreenVector and dirToGridVector within check_near (they went
## through cos and sin); insideDiamond over the tile. The tables end with IEEE's specials (infinities, NaN where the TS
## gives a Dir8 for it, the extremes of the doubles).
##
## The directions go through atan2 (and the sticky one through sin and cos too), which may differ from Chromium's by
## an ulp (README, D8). A direction that differs from the TS's must sit on a boundary within that tolerance (the TS's
## atan2 and ours within check_near, rounding to two sectors; or the hysteresis's `past` within 1e-12 of its limit)
## and be listed in BOUNDARY_FLIPS below with the reason; any other difference fails (a port bug).

const DEG: float = PI / 180.0

## The fixture cases whose direction comes out on the other side of a boundary on this platform (Linux, Godot 4.8's
## atan2, sin and cos: glibc), by table and case index (for `sticky`: "case/band/current direction"). Each is a
## vector built on purpose on an edge (the dump's edgeVectors, the bands' ends), where one ulp of atan2 decides.
## Measured: dir_screen's atan2 is bit-exact in all its cases; dir_grid's differs by 1 ulp in 12 of them, 4 of which
## sit on an edge; sticky has no flip.
const BOUNDARY_FLIPS: Dictionary[String, Array] = {
	"dir_screen": [],
	"dir_grid": [
		# The S|SW edge of the ground plane (the grid angle 0.5 * 45 degrees, scaled 1, 3 and 16, dgx 3 ulps up and dgy
		# 2 up): the TS's atan2 / (PI / 4) is exactly 2.5, rounded up to SW; Godot's atan2 is 1 ulp lower, its quotient
		# 2.4999999999999996, S.
		1572, 1621, 1670,
		# The SW|W edge (the grid angle 1.5 * 45 degrees, scaled 100, the same nudges): the TS's quotient is
		# 3.4999999999999996, SW; Godot's atan2 is 1 ulp higher, exactly 3.5, W.
		1964,
	],
	"sticky": [],
}

## Measured on Godot 4.8 Windows x86-64. The grid edges agree with Chromium here.
## Three vectors sitting on the SE hysteresis boundary flip in two test bands.
## _sticky_margin still checks the error against 1e-12 for each individual vector.
const WINDOWS_BOUNDARY_FLIPS: Dictionary[String, Array] = {
	"dir_screen": [],
	"dir_grid": [],
	"sticky": ["1505/1/SE", "1505/3/SE", "1666/1/SE", "1666/3/SE", "1986/1/SE", "1986/3/SE"],
}

## The sector edges on the stick: N|NE at 50.4 degrees, NE|E at 11.7 (ground-plane sectors).
var nne: float = JsMath.atan(JsMath.tan(67.5 * DEG) / 2.0) / DEG
var nee: float = JsMath.atan(JsMath.tan(22.5 * DEG) / 2.0) / DEG

## The grid vector a stick at `a` degrees above the screen's horizontal sends him along.
static func stick(a: float) -> SvProjection.Vec2:
	return SvProjection.screen_dir_to_grid(JsMath.cos(a * DEG), -JsMath.sin(a * DEG))

static func sticky(a: float, current: String, band: float = 6.0 * DEG, clear: float = 1.0 * DEG) -> String:
	var g: SvProjection.Vec2 = stick(a)
	return SvProjection.dir_from_grid_vector_sticky(g.x, g.y, current, band, clear)

func _check_vec(v: SvProjection.Vec2, x: float, y: float, msg: String = "") -> void:
	check_bits(v.x, x, "x " + msg)
	check_bits(v.y, y, "y " + msg)

# --- describe('grid <-> screen projection') --------------------------------------------------------------------------

func test_projects_the_tile_corners_of_a_2_1_diamond() -> void:
	const TW: float = SvProjection.TW
	const TH: float = SvProjection.TH
	_check_vec(SvProjection.grid_to_screen(0, 0), 0, 0, "(0, 0)")
	_check_vec(SvProjection.grid_to_screen(1, 0), TW / 2.0, TH / 2.0, "(1, 0)")
	_check_vec(SvProjection.grid_to_screen(0, 1), -TW / 2.0, TH / 2.0, "(0, 1)")
	_check_vec(SvProjection.grid_to_screen(1, 1), 0, TH, "(1, 1)")

func test_round_trips_grid_screen_grid() -> void:
	for p: Array in [[0.0, 0.0], [3.25, 7.5], [-2.0, 5.0], [71.9, 0.1], [12.345, 67.89]]:
		var gx: float = p[0]
		var gy: float = p[1]
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
		var g: SvProjection.Vec2 = SvProjection.screen_to_grid(s.x, s.y)
		# toBeCloseTo(x, 9): |a - b| < 5e-10.
		check_abs(g.x, gx, 5e-10, "gx of %s" % [p])
		check_abs(g.y, gy, 5e-10, "gy of %s" % [p])

func test_round_trips_screen_grid_screen() -> void:
	for p: Array in [[0.0, 0.0], [100.0, 37.0], [-64.0, 250.5], [3.0, -9.0]]:
		var sx: float = p[0]
		var sy: float = p[1]
		var g: SvProjection.Vec2 = SvProjection.screen_to_grid(sx, sy)
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(g.x, g.y)
		check_abs(s.x, sx, 5e-10, "sx of %s" % [p])
		check_abs(s.y, sy, 5e-10, "sy of %s" % [p])

# --- describe('screen-space joystick to grid direction') -------------------------------------------------------------

const CASES: Array = [[1.0, 0.0], [0.0, -1.0], [-1.0, 0.0], [0.0, 1.0], [0.6, -0.8], [-0.3, 0.95]]

func test_moves_in_the_same_screen_direction_as_the_stick() -> void:
	for c: Array in CASES:
		var dx: float = c[0]
		var dy: float = c[1]
		var g: SvProjection.Vec2 = SvProjection.screen_dir_to_grid(dx, dy)
		var s: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(g.x, g.y)
		# On-screen motion is parallel to the stick (up = up on screen, right = right).
		var ang_stick: float = JsMath.atan2(dy, dx)
		var ang_move: float = JsMath.atan2(s.y, s.x)
		check(JsMath.cos(ang_stick - ang_move) > 0.999, "parallel for %s" % [c])

func test_returns_unit_vectors_in_grid_space() -> void:
	for c: Array in CASES:
		var g: SvProjection.Vec2 = SvProjection.screen_dir_to_grid(c[0], c[1])
		check_abs(JsMath.hypot(g.x, g.y), 1.0, 5e-10, "length for %s" % [c])

func test_up_on_screen_means_decreasing_gx_and_gy() -> void:
	var g: SvProjection.Vec2 = SvProjection.screen_dir_to_grid(0, -1)
	check(g.x < 0.0, "g.x < 0")
	check(g.y < 0.0, "g.y < 0")
	check_abs(g.x, g.y, 5e-10, "g.x close to g.y")

func test_handles_the_null_vector() -> void:
	_check_vec(SvProjection.screen_dir_to_grid(0, 0), 0, 0)

# --- describe('8-direction facing') ----------------------------------------------------------------------------------

func test_classifies_screen_vectors() -> void:
	check_eq(SvProjection.dir_from_screen_vector(1, 0), "E")
	check_eq(SvProjection.dir_from_screen_vector(0, -1), "N")
	check_eq(SvProjection.dir_from_screen_vector(-1, 1), "SW")
	check_eq(SvProjection.dir_from_screen_vector(1, -1), "NE")
	check_eq(SvProjection.dir_from_screen_vector(0, 0, "W"), "W")

func test_round_trips_every_direction_through_grid_space() -> void:
	for d: String in SvProjection.DIRS8:
		var g: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(d)
		check_eq(SvProjection.dir_from_grid_vector(g.x, g.y), d)

func test_mirrors_east_west() -> void:
	check_eq(SvProjection.mirror_dir("NE"), "NW")
	check_eq(SvProjection.mirror_dir("SW"), "SE")
	check_eq(SvProjection.mirror_dir("N"), "N")

# --- describe('diamond rasterization') -------------------------------------------------------------------------------

func test_tiles_tessellate_each_pixel_row_of_the_plane_is_covered_exactly_once() -> void:
	const TW: float = SvProjection.TW
	const TH: float = SvProjection.TH
	# Sample a region covered by a 4x4 block of tiles and count coverage per pixel.
	var cover: Dictionary[String, int] = {}
	for j: int in 4:
		for i: int in 4:
			var top: SvProjection.Vec2 = SvProjection.grid_to_screen(i, j)
			for y: int in int(TH):
				for x: int in int(TW):
					if not SvProjection.inside_diamond(x, y):
						continue
					var key: String = "%d,%d" % [int(top.x - TW / 2.0 + x), int(top.y + y)]
					cover[key] = cover.get(key, 0) + 1
	# Inner region (center of the block) must be covered exactly once.
	for y: int in range(24, 40):
		for x: int in range(-8, 8):
			check_eq(cover.get("%d,%d" % [x, y]), 1, "pixel (%d, %d)" % [x, y])

func test_depth_key_grows_toward_the_viewer() -> void:
	check(SvProjection.depth_key(2, 3) > SvProjection.depth_key(1, 3), "depthKey(2, 3) > depthKey(1, 3)")

# --- describe('facing hysteresis for the thumb (dirFromGridVectorSticky)') ------------------------------------------

func test_the_edges_are_where_dir_from_grid_vector_puts_them() -> void:
	check_abs(nne, 50.36, 0.005, "NNE toBeCloseTo(50.36, 2)")
	check_abs(nee, 11.7, 0.05, "NEE toBeCloseTo(11.7, 1)")
	check_eq(SvProjection.dir_from_grid_vector(stick(nne + 0.1).x, stick(nne + 0.1).y), "N")
	check_eq(SvProjection.dir_from_grid_vector(stick(nne - 0.1).x, stick(nne - 0.1).y), "NE")

func test_keeps_the_facing_a_few_degrees_past_an_edge_switches_beyond_the_band() -> void:
	# From NE, the thumb drifts past the N|NE edge toward N: held for 6 degrees.
	check_eq(sticky(nne + 2, "NE"), "NE")
	check_eq(sticky(nne + 5.5, "NE"), "NE")
	check_eq(sticky(nne + 7, "NE"), "N")
	# From E, past the NE|E edge toward NE (no exact direction on that side within the band).
	check_eq(sticky(nee + 5.5, "E"), "E")
	check_eq(sticky(nee + 7, "E"), "NE")
	# From NE toward E.
	check_eq(sticky(nee - 5.5, "NE"), "NE")
	check_eq(sticky(nee - 7, "NE"), "E")
	# The same in the other quadrants (down-left: from SW past the S|SW edge toward S), and back.
	check_eq(sticky(-(180 - nne) + 2, "SW"), "SW")
	check_eq(sticky(-(180 - nne) + 7, "SW"), "S")
	check_eq(sticky(-(180 - nne) - 3, "S"), "S")
	check_eq(sticky(-(180 - nne) - 5, "S"), "SW")

func test_inside_a_sector_it_is_the_plain_facing() -> void:
	for d: String in SvProjection.DIRS8:
		var g: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(d)
		for cur: String in SvProjection.DIRS8:
			check_eq(SvProjection.dir_from_grid_vector_sticky(g.x, g.y, cur, 6 * DEG, 1 * DEG), d, "from " + cur)

func test_an_exact_diagonal_or_axis_of_the_stick_the_keyboards_is_never_held_however_wide_the_band() -> void:
	for k: int in 8:
		var a: float = k * 45
		var g: SvProjection.Vec2 = stick(a)
		var plain: String = SvProjection.dir_from_grid_vector(g.x, g.y)
		for cur: String in SvProjection.DIRS8:
			check_eq(SvProjection.dir_from_grid_vector_sticky(g.x, g.y, cur, 30 * DEG, 1 * DEG), plain, "%s from %s" % [a, cur])
	# Up+right from N: the band toward NE stops 1 degree short of 45 (4.4 degrees, not 6).
	check_eq(sticky(46.5, "N"), "N")
	check_eq(sticky(45.5, "N"), "NE")

func test_a_turn_by_more_than_one_direction_a_zero_vector_and_no_band_are_plain() -> void:
	check_eq(sticky(nne - 2, "E"), "NE")
	check_eq(sticky(-90, "N"), "S")
	check_eq(SvProjection.dir_from_grid_vector_sticky(0, 0, "W", 6 * DEG), "W")
	check_eq(sticky(nne + 2, "NE", 0), "N")

# --- The fixtures ----------------------------------------------------------------------------------------------------

func _rows(name: String) -> Array:
	var rows: Variant = Fixtures.load("projection/" + name)
	check(rows is Array and (rows as Array).size() > 0, "fixture projection/%s" % name)
	return rows if rows is Array else []

func _n(v: Variant) -> float:
	return Fixtures.num(v)

## A direction that differs from the TS's only because its angle sat on a sector edge: the TS's atan2 and ours within
## check_near's tolerance, their quotients by PI / 4 rounding to two sectors.
static func _edge_flip(a_godot: float, a_ts: float) -> bool:
	return near(a_godot, a_ts) and JsMath.round(a_godot / (PI / 4.0)) != JsMath.round(a_ts / (PI / 4.0))

## The angle dir_from_grid_vector classifies (the screen vector with its 2:1 squash undone).
static func _ground_angle(dgx: float, dgy: float) -> float:
	var s: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(dgx, dgy)
	return JsMath.atan2(s.y * 2.0, s.x)

## dir_from_grid_vector_sticky's own `past - limit` (its lines, for a turn by one direction): where it is within 1e-12
## of 0 the hysteresis's comparison sits on its boundary.
static func _sticky_margin(dgx: float, dgy: float, current: String, band: float, exact_clear: float) -> float:
	var plain: String = SvProjection.dir_from_grid_vector(dgx, dgy, current)
	var ci: int = SvProjection.DIRS_BY_ANGLE.find(current)
	var turn: int = (SvProjection.DIRS_BY_ANGLE.find(plain) - ci + 8) % 8
	var side: float = 1.0 if turn == 1 else -1.0
	var g: float = (ci + side * 0.5) * (PI / 4.0)
	var edge: float = JsMath.atan2(JsMath.sin(g), 2.0 * JsMath.cos(g))
	var s: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(dgx, dgy)
	var a: float = JsMath.atan2(s.y, s.x) - edge
	var past: float = side * (a - 2.0 * PI * floorf((a + PI) / (2.0 * PI)))
	var q: float = PI / 4.0
	var exact: float = (ceilf(edge / q) if side > 0.0 else floorf(edge / q)) * q
	return past - JsMath.min(band, absf(exact - edge) - exact_clear)

## The flips seen equal the ones listed in BOUNDARY_FLIPS.
func _check_listed(table: String, flips: Array) -> void:
	var expected: Dictionary = WINDOWS_BOUNDARY_FLIPS if OS.has_feature("windows") else BOUNDARY_FLIPS
	check_eq(flips, expected[table], "boundary flips of %s (list them in BOUNDARY_FLIPS with the reason)" % table)

func test_fixture_grid() -> void:
	for c: Array in _rows("grid"):
		var gx: float = _n(c[0])
		var gy: float = _n(c[1])
		var at: String = "(%s, %s)" % [JsNumber.bits(gx), JsNumber.bits(gy)]
		_check_vec(SvProjection.grid_to_screen(gx, gy), _n(c[2]), _n(c[3]), "grid_to_screen" + at)
		_check_vec(SvProjection.screen_to_grid(gx, gy), _n(c[4]), _n(c[5]), "screen_to_grid" + at)
		_check_vec(SvProjection.grid_vec_to_screen(gx, gy), _n(c[6]), _n(c[7]), "grid_vec_to_screen" + at)
		_check_vec(SvProjection.tile_center_screen(gx, gy), _n(c[8]), _n(c[9]), "tile_center_screen" + at)
		check_bits(SvProjection.depth_key(gx, gy), _n(c[10]), "depth_key" + at)

func test_fixture_screen_dir() -> void:
	for c: Array in _rows("screen_dir"):
		var dx: float = _n(c[0])
		var dy: float = _n(c[1])
		_check_vec(SvProjection.screen_dir_to_grid(dx, dy), _n(c[2]), _n(c[3]),
			"screen_dir_to_grid(%s, %s)" % [JsNumber.bits(dx), JsNumber.bits(dy)])

func test_fixture_dir_from_screen_vector() -> void:
	var rows: Array = _rows("dir_screen")
	var flips: Array = []
	var exact: int = 0
	for k: int in rows.size():
		var c: Array = rows[k]
		var dx: float = _n(c[0])
		var dy: float = _n(c[1])
		var a_ts: float = _n(c[3])
		var at: String = "case %d (%s, %s)" % [k, JsNumber.bits(dx), JsNumber.bits(dy)]
		var a: float = JsMath.atan2(dy, dx)
		check_near(a, a_ts, "atan2, " + at)
		if JsNumber.raw(a) == JsNumber.raw(a_ts):
			exact += 1
		var got: String = SvProjection.dir_from_screen_vector(dx, dy, c[2])
		if got != c[4]:
			flips.append(k)
			check(_edge_flip(a, a_ts), "%s: %s, the TS gives %s, off any edge" % [at, got, c[4]])
	_check_listed("dir_screen", flips)
	print("    dir_screen: %d cases, atan2 bit-exact in %d, %d boundary flips" % [rows.size(), exact, flips.size()])

func test_fixture_dir_from_grid_vector() -> void:
	var rows: Array = _rows("dir_grid")
	var flips: Array = []
	for k: int in rows.size():
		var c: Array = rows[k]
		var dgx: float = _n(c[0])
		var dgy: float = _n(c[1])
		var a_ts: float = _n(c[3])
		var at: String = "case %d (%s, %s)" % [k, JsNumber.bits(dgx), JsNumber.bits(dgy)]
		var a: float = _ground_angle(dgx, dgy)
		check_near(a, a_ts, "ground-plane atan2, " + at)
		var got: String = SvProjection.dir_from_grid_vector(dgx, dgy, c[2])
		if got != c[4]:
			flips.append(k)
			check(_edge_flip(a, a_ts), "%s: %s, the TS gives %s, off any edge" % [at, got, c[4]])
	_check_listed("dir_grid", flips)
	print("    dir_grid: %d cases, %d boundary flips" % [rows.size(), flips.size()])

func test_fixture_dir_from_grid_vector_sticky() -> void:
	var bands: Array = _rows("sticky_bands")
	var rows: Array = _rows("sticky")
	check_bits(_n(bands[0][0]), Config.PLAYER.FACING_HYSTERESIS.BAND, "the config's band")
	check_bits(_n(bands[0][1]), Config.PLAYER.FACING_HYSTERESIS.EXACT_CLEAR, "the config's exactClear")
	var flips: Array = []
	var held: int = 0
	for k: int in rows.size():
		var c: Array = rows[k]
		var dgx: float = _n(c[0])
		var dgy: float = _n(c[1])
		var a_ts: float = _n(c[4])
		var at: String = "case %d %s (%s, %s)" % [k, c[2], JsNumber.bits(dgx), JsNumber.bits(dgy)]
		var a: float = _ground_angle(dgx, dgy)
		check_near(a, a_ts, "ground-plane atan2, " + at)
		var plain: String = SvProjection.dir_from_grid_vector(dgx, dgy)
		var plain_flip: bool = plain != c[3]
		if plain_flip:
			check(_edge_flip(a, a_ts), "%s: plain %s, the TS gives %s, off any edge" % [at, plain, c[3]])
		for b: int in bands.size():
			var band: float = _n(bands[b][0])
			var clear: float = _n(bands[b][1])
			var want: String = c[5 + b]
			for i: int in 8:
				var cur: String = SvProjection.DIRS8[i]
				var got: String = SvProjection.dir_from_grid_vector_sticky(dgx, dgy, cur, band, clear)
				var w: String = SvProjection.DIRS8[int(want[i])]
				if w == cur and w != c[3]:
					held += 1
				if got == w:
					continue
				flips.append("%d/%d/%s" % [k, b, cur])
				var margin: float = _sticky_margin(dgx, dgy, cur, band, clear)
				check(plain_flip or absf(margin) <= 1e-12,
					"%s, band %d, from %s: %s, the TS gives %s, past - limit = %s" % [at, b, cur, got, w, margin])
	_check_listed("sticky", flips)
	check(held > 0, "the table holds held facings")
	print("    sticky: %d vectors x %d bands x 8, %d held, %d boundary flips" % [rows.size(), bands.size(), held, flips.size()])

func test_fixture_dir_vectors_and_mirror() -> void:
	var v: Variant = Fixtures.load("projection/vectors")
	check(v is Dictionary, "fixture projection/vectors")
	if not v is Dictionary:
		return
	var f: Dictionary = v
	check_bits(SvProjection.TW, _n(f["tw"]), "TW")
	check_bits(SvProjection.TH, _n(f["th"]), "TH")
	var dirs: Array = f["dirs"]
	check_eq(dirs.size(), SvProjection.DIRS8.size(), "every direction")
	for k: int in dirs.size():
		var c: Array = dirs[k]
		var d: String = c[0]
		check_eq(d, SvProjection.DIRS8[k], "DIRS8 order")
		var s: SvProjection.Vec2 = SvProjection.dir_to_screen_vector(d)
		check_near(s.x, _n(c[1]), "dir_to_screen_vector(%s).x" % d)
		check_near(s.y, _n(c[2]), "dir_to_screen_vector(%s).y" % d)
		var g: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(d)
		check_near(g.x, _n(c[3]), "dir_to_grid_vector(%s).x" % d)
		check_near(g.y, _n(c[4]), "dir_to_grid_vector(%s).y" % d)
		check_eq(SvProjection.mirror_dir(d), c[5], "mirror_dir(%s)" % d)
	# One object per direction, built once (the TS's DIR_VECTORS).
	check(SvProjection.dir_to_screen_vector("N") == SvProjection.dir_to_screen_vector("N"), "the same vector each call")

func test_fixture_inside_diamond() -> void:
	for c: Array in _rows("diamond"):
		var defaults: bool = typeof(c[0]) == TYPE_NIL
		var w: float = SvProjection.TW if defaults else _n(c[0])
		var h: float = SvProjection.TH if defaults else _n(c[1])
		var rows: Array = c[2]
		for r: int in rows.size():
			var py: int = r - 2
			var row: String = ""
			for px: int in range(-2, int(w) + 2):
				var inside: bool = SvProjection.inside_diamond(px, py) if defaults else SvProjection.inside_diamond(px, py, w, h)
				row += "1" if inside else "0"
			check_eq(row, rows[r], "%s x %s, py = %d" % [w, h, py])
