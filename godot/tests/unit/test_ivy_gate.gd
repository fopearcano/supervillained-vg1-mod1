## Port of tests/ivyGate.test.ts: the ivy threshold at the end of 1.1 (EnvironmentLandmarks, the neighbourhood's map,
## the painter's sort). The TS draws the two pieces with LEVEL_1.palette (drawExitLandmark), which the port does not
## draw: the drawings are baked (Build.baked `exitLandmark_<v>`, in the palettes the game builds: both banks' Green
## Zone palettes, BakedPixels), as in test_exit_landmark_art.gd. So the first two it()s check:
## - the TS's own measures of LEVEL_1.palette's ivy pieces (the fixture `exit_landmark/level1`, environmentLandmarks.ts
##   in the harness's Chromium: [v, w, h, opaque pixels, FNV-1a of the alpha bytes], and whether back and front differ),
##   by the TS test's rules;
## - the baked pieces themselves, whose alpha is byte for byte LEVEL_1.palette's (their size, opaque count and alpha hash
##   equal the fixture's), by the same rules: the passage's rule reads alpha only, so it holds for the TS's drawing
##   exactly when it holds for the baked one.
## The map and the sort are ported as they are.
extends TestCase

var FRAME: EnvironmentLandmarks.LandmarkFrame = EnvironmentLandmarks.EXIT_LANDMARK_FRAME


## _lib.ts fnv1a over bytes.
static func _fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h


## [w, h, opaque pixels, FNV-1a of the alpha bytes row by row] (exit_landmark.dump.ts `shape`).
static func _shape(image: Image) -> Array[int]:
	var rgba: PackedByteArray = image.get_data()
	var alpha: PackedByteArray = PackedByteArray()
	alpha.resize(image.get_width() * image.get_height())
	var opaque: int = 0
	for k: int in alpha.size():
		alpha[k] = rgba[k * 4 + 3]
		if alpha[k] > 0:
			opaque += 1
	return [image.get_width(), image.get_height(), opaque, _fnv1a(alpha)]


## The fixture's row of variant v: [w, h, opaque, alpha hash].
static func _fixture_shape(v: int) -> Array[int]:
	var out: Array[int] = []
	for row: Array in Fixtures.load("exit_landmark/level1")["variants"]:
		if int(row[0]) == v:
			for x: Variant in row.slice(1):
				out.append(int(x))
	return out


## The baked piece of the ivy threshold facing NE, `part` ("back" or "front"), in palette `pal`.
static func _ivy(pal: Dictionary, part: String) -> Image:
	var v: int = EnvironmentLandmarks.exit_landmark_variant("ivy", "NE", part)
	return BakedPixels.image(Build.baked(Manifest.sprite_name("exitLandmark", v), pal))


static func _opaque(image: Image) -> int:
	var n: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if BakedPixels.alpha(image, x, y) > 0:
				n += 1
	return n


func test_uses_the_shared_final_art_geometry_as_two_visible_distinct_pieces() -> void:
	# LEVEL_1.palette's drawings, measured by the TS (the fixture).
	var back: Array[int] = _fixture_shape(EnvironmentLandmarks.exit_landmark_variant("ivy", "NE", "back"))
	var front: Array[int] = _fixture_shape(EnvironmentLandmarks.exit_landmark_variant("ivy", "NE", "front"))
	check_eq([back[0], back[1]], [FRAME.w, FRAME.h], "back: the frame")
	check_eq([front[0], front[1]], [FRAME.w, FRAME.h], "front: the frame")
	check(back[2] > 50, "back: %d opaque px" % back[2])
	check(front[2] > 100, "front: %d opaque px" % front[2])
	var distinct: Variant = null
	for row: Array in Fixtures.load("exit_landmark/level1")["distinct"]:
		if row[0] == "ivy" and row[1] == "NE":
			distinct = row[2]
	check_eq(distinct, true, "back and front differ")
	# The baked pieces the port shows: LEVEL_1.palette's alpha exactly, and the same rules.
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		var where: String = "palette %s" % Build.palette_key(pal)
		var b: Image = _ivy(pal, "back")
		var f: Image = _ivy(pal, "front")
		check_eq(_shape(b), back, where + ": back as the TS's")
		check_eq(_shape(f), front, where + ": front as the TS's")
		check_eq([b.get_width(), b.get_height()], [FRAME.w, FRAME.h], where + ": back")
		check_eq([f.get_width(), f.get_height()], [FRAME.w, FRAME.h], where + ": front")
		check(_opaque(b) > 50, "%s: back %d opaque px" % [where, _opaque(b)])
		check(_opaque(f) > 100, "%s: front %d opaque px" % [where, _opaque(f)])
		check(b.get_data() != f.get_data(), where + ": back and front differ")


func test_leaves_the_passage_open_nothing_hangs_over_the_middle_of_the_gap_down_to_his_eyes() -> void:
	# Zampanò's eyes are 21 px over his feet at most (HEAD_FITS): the ivy may brush the top of his
	# head, no lower. The posts and their ivy stay at the sides.
	var anchor_x: int = FRAME.anchor_x
	var anchor_y: int = FRAME.anchor_y
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		for part: String in ["back", "front"]:
			var pb: Image = _ivy(pal, part)
			var n: int = 0
			for y: int in range(anchor_y - 26, anchor_y + 1):
				for x: int in range(anchor_x - 2, anchor_x + 3):
					if BakedPixels.alpha(pb, x, y) > 0:
						n += 1
			check_eq(n, 0, "%s: %s" % [Build.palette_key(pal), part])


func test_leaves_the_scripted_hedge_gap_walkable_because_the_art_never_enters_map_collision() -> void:
	var m: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["neighborhood"]
	var level: Level.LevelData = Level.parse_ascii_map(Array(m.rows), m.base, false)
	var map: GameMap = GameMap.new(level)
	check(level.markers.has("6"), "marker 6")
	var gap: Level.TilePoint = level.markers.get("6")
	check_eq(map.is_walkable(gap.i, gap.j), true, "the gap")
	for i: int in [gap.i - 1, gap.i + 1]:
		check_eq(map.is_walkable(i, gap.j), false, "beside the gap: %d" % i)
	check(map.prop_at(gap.i, gap.j) == null, "no prop in the gap")


static func _at(gx: float, gy: float, depth_bias: float = 0.0, id: int = 0) -> Depth.Sortable:
	return Depth.Sortable.new(gx, gy, depth_bias, id)


static func _dog(gy: float) -> Depth.Sortable:
	return _at(12.5, gy, 0.0, 3)


func test_sorts_the_player_between_the_back_and_front_pieces_while_crossing() -> void:
	var back: Depth.Sortable = _at(12.5, 6.5, -EnvironmentLandmarks.EXIT_LANDMARK_DEPTH_BIAS, 1)
	var front: Depth.Sortable = _at(12.5, 6.5, EnvironmentLandmarks.EXIT_LANDMARK_DEPTH_BIAS, 2)
	check(Depth.compare_depth(_dog(7.5), back) > 0, "at 7.5: in front of the back piece")
	check(Depth.compare_depth(_dog(6.5), back) > 0, "at 6.5: in front of the back piece")
	check(Depth.compare_depth(_dog(6.5), front) < 0, "at 6.5: behind the front piece")
	check(Depth.compare_depth(_dog(5.5), front) < 0, "at 5.5: behind the front piece")
