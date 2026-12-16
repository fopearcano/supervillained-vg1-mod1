## Tests of godot/src/systems/world/buildings.gd (Buildings), godot/src/core/assets/placeholders/building_art.gd
## (BuildingArt) and godot/src/core/assets/pixel_buffer.gd (PixelBuffer): the port of tests/buildings.test.ts, every
## it() as a test_* method in its order, then the fixtures of scripts/godot/dump/buildings.dump.ts (computed in the
## harness's Chromium with the TS modules and the pixel font the booted game built): the catalogue, buildingPieces for
## every kind, buildingProblems over the city, venice, stMarks and lido rows, every kind's label and layout in the pixel
## font, the labelled block of every kind of CITY_KINDS and VENICE_KINDS (size and FNV-1a of its RGBA bytes; 15 of
## them whole), wrapLabel, and PixelBuffer's other drawing calls. Only integer and dyadic arithmetic, floor and
## Math.round make these results: every number and every pixel must be exact (check_bits, check_eq).
extends TestCase

## Zampano's screen box (entities/zampano.ts) and his body (PLAYER.RADIUS).
var DOG: Depth.Rect = Depth.Rect.new(-15, -32, 30, 35)
const RADIUS: float = 0.26

## A stand-in for the game's pixel font (core/render/text/pixel_font.gd: 8 px a glyph, cells 8 high in Press Start
## 2P): every glyph a 7 x 7 square with its spacing column and row, the space blank.
class Squares extends BuildingArt.LabelFont:
	func _init() -> void:
		super(8.0, 8.0)

	func inked(ch: String, x: float, y: float) -> bool:
		return ch != " " and x < 7 and y < 7

var SQUARES: Squares = Squares.new()

## A test's own BuildingDef (the TS's `{ a, b, height, zone: 'test' }`).
static func _def(a: float, b: float, height: float) -> Buildings.BuildingDef:
	return Buildings.BuildingDef.new(a, b, height, "test")

static func _kinds() -> Array[String]:
	var out: Array[String] = []
	out.assign(Buildings.BUILDINGS.keys())
	return out

static func _placement(kind: String, i: float, j: float) -> Array[Buildings.BuildingPlacement]:
	return [Buildings.BuildingPlacement.new(kind, i, j)]

static func _joined(list: Array[String]) -> String:
	return ",".join(PackedStringArray(list))

# --- describe('buildings bigger than a tile') ---------------------------------------------------------------------

func test_cuts_a_drawing_into_a_plus_b_columns_that_tile_it_each_sorted_on_a_whole_screen_pixel() -> void:
	for kind: String in _kinds():
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var f: Buildings.BuildingFrame = Buildings.building_frame(def, def.height + 40)
		var pieces: Array[Buildings.BuildingPiece] = Buildings.building_pieces(10, 20, def, f.w, f.h)
		check_eq(pieces.size(), int(def.a + def.b), kind)
		if pieces.is_empty():
			continue
		check_bits(pieces[0].x0, 0.0, kind)
		check_bits(pieces[pieces.size() - 1].x1, f.w, kind)
		for k: int in range(1, pieces.size()):
			check_bits(pieces[k].x0, pieces[k - 1].x1, kind)
		var front: SvProjection.Vec2 = SvProjection.grid_to_screen(10 + def.a, 20 + def.b)
		for p: Buildings.BuildingPiece in pieces:
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(p.gx, p.gy)
			check(s.x - front.x == floorf(s.x - front.x), "%s: x on a whole px" % kind)
			check(s.y - front.y == floorf(s.y - front.y), "%s: y on a whole px" % kind)
			# The piece's anchor puts its pixels where the whole drawing would be.
			check_bits(s.x - p.anchor_x + 0.0, front.x - f.anchor_x + p.x0, kind)
			check_bits(s.y - p.anchor_y, front.y - f.anchor_y, kind)

func test_draws_the_dog_in_front_of_a_building_or_behind_it_rightly_wherever_that_is_clear() -> void:
	var shapes: Array = [[1, 1], [2, 1], [1, 2], [2, 2], [3, 2], [2, 4], [4, 2], [6, 6], [7, 3]]
	for shape: Array in shapes:
		var a: float = shape[0]
		var b: float = shape[1]
		var def: Buildings.BuildingDef = _def(a, b, 120)
		var i0: float = 20.0
		var j0: float = 20.0
		var f: Buildings.BuildingFrame = Buildings.building_frame(def, 180)
		var pieces: Array[Buildings.BuildingPiece] = Buildings.building_pieces(i0, j0, def, f.w, f.h)
		var front: SvProjection.Vec2 = SvProjection.grid_to_screen(i0 + a, j0 + b)
		var spots: int = 0
		var wrong: int = 0
		var gy: float = j0 - 3
		while gy <= j0 + b + 3:
			var gx: float = i0 - 3
			while gx <= i0 + a + 3:
				# Outside the footprint, with room for his body.
				if gx > i0 - RADIUS and gx < i0 + a + RADIUS and gy > j0 - RADIUS and gy < j0 + b + RADIUS:
					gx += 0.125
					continue
				var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
				var dog_rect: Depth.Rect = Depth.Rect.new(s.x + DOG.x, s.y + DOG.y, DOG.w, DOG.h)
				var dog: Depth.Sortable = Depth.Sortable.new(gx, gy, 0, 1)
				var bad: float = 0.0
				var touching: bool = false
				for p: Buildings.BuildingPiece in pieces:
					var rect: Depth.Rect = Depth.Rect.new(front.x - f.anchor_x + p.x0, front.y - f.anchor_y, p.x1 - p.x0, f.h)
					if not Depth.rects_overlap(rect, dog_rect):
						continue
					# Truth, where it is clear: he is behind every part of the column's footprint (the column must
					# be drawn over him), or in front of every part (drawn under him).
					var dx0: float = maxf(-16 * a, p.x0 - 16 * a)
					var dx1: float = minf(16 * b, p.x1 - 16 * a)
					var middle: float = i0 + j0 if dx0 < 16 * (b - a) and dx1 > 16 * (b - a) else INF
					var min_back: float = minf(minf(_back_depth(dx0, a, b, i0, j0), _back_depth(dx1, a, b, i0, j0)), middle)
					var corner: float = i0 + a + j0 + b if dx0 < 0 and dx1 > 0 else -INF
					var max_front: float = maxf(maxf(_front_depth(dx0, a, b, i0, j0), _front_depth(dx1, a, b, i0, j0)), corner)
					var depth: float = gx + gy
					if depth >= min_back and depth <= max_front:
						continue
					touching = true
					var drawn_over: bool = Depth.compare_depth(Depth.Sortable.new(p.gx, p.gy, 0, 2), dog) > 0
					if drawn_over != (depth < min_back):
						bad += minf(rect.x + rect.w, dog_rect.x + dog_rect.w) - maxf(rect.x, dog_rect.x)
				if touching:
					spots += 1
					if bad > 0:
						wrong += 1
				gx += 0.125
			gy += 0.125
		check(spots > 100, "%dx%d: %d spots" % [a, b, spots])
		check_eq(wrong, 0, "%dx%d: %d of %d spots wrong" % [a, b, wrong, spots])

static func _front_depth(dx: float, a: float, b: float, i0: float, j0: float) -> float:
	return i0 + a + j0 + b - absf(dx) / 16

static func _back_depth(dx: float, a: float, b: float, i0: float, j0: float) -> float:
	var t: float = (dx + 16 * a) / 16
	return i0 + j0 + b - t if t < b else i0 + j0 + t - b

## World.render: a building fades whole when a column drawn after him covers enough of his width.
func _fades(pieces: Array[Buildings.BuildingPiece], f: Buildings.BuildingFrame, front: SvProjection.Vec2, gx: float,
		gy: float) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	var dog_rect: Depth.Rect = Depth.Rect.new(s.x + DOG.x, s.y + DOG.y, DOG.w, DOG.h)
	var dog: Depth.Sortable = Depth.Sortable.new(gx, gy, 0, 1)
	for p: Buildings.BuildingPiece in pieces:
		var rect: Depth.Rect = Depth.Rect.new(front.x - f.anchor_x + p.x0, front.y - f.anchor_y, p.x1 - p.x0, f.h)
		if (Depth.compare_depth(Depth.Sortable.new(p.gx, p.gy, 0, 2), dog) > 0
				and Depth.overlap_width(rect, dog_rect) >= Config.OCCLUSION.BUILDING_MIN_COVER):
			return true
	return false

func test_does_not_fade_a_building_he_walks_along_pressed_against_its_faces() -> void:
	for shape: Array in [[6, 6], [3, 2], [2, 3], [7, 3], [2, 2]]:
		var a: float = shape[0]
		var b: float = shape[1]
		var def: Buildings.BuildingDef = _def(a, b, 120)
		var f: Buildings.BuildingFrame = Buildings.building_frame(def, 200)
		var pieces: Array[Buildings.BuildingPiece] = Buildings.building_pieces(20, 20, def, f.w, f.h)
		var front: SvProjection.Vec2 = SvProjection.grid_to_screen(20 + a, 20 + b)
		var r: float = Config.PLAYER.RADIUS + 1e-4
		# Along the lit (+j) face and the shaded (+i) face, as close as his body lets him.
		var t: float = -r
		while t <= a + r:
			check(not _fades(pieces, f, front, 20 + t, 20 + b + r), "%dx%d +j at %s" % [a, b, JsMath.to_fixed(t, 2)])
			t += 0.01
		t = -r
		while t <= b + r:
			check(not _fades(pieces, f, front, 20 + a + r, 20 + t), "%dx%d +i at %s" % [a, b, JsMath.to_fixed(t, 2)])
			t += 0.01
		# Behind it, he is hidden: it fades.
		check(_fades(pieces, f, front, 20 + a / 2, 20 - r), "%dx%d behind" % [a, b])
		check(_fades(pieces, f, front, 20 - r, 20 + b / 2), "%dx%d behind, the other side" % [a, b])

func test_finds_buildings_off_their_walls_outside_the_map_unknown_or_overlapping() -> void:
	var rows: PackedStringArray = ["%%%:", "%%%:", "::::"]
	var two: Array[Buildings.BuildingPlacement] = [Buildings.BuildingPlacement.new("h21a", 0, 0),
		Buildings.BuildingPlacement.new("h11a", 2, 1)]
	check_eq(Buildings.building_problems(rows, two), [] as Array[String])
	check(_joined(Buildings.building_problems(rows, _placement("h22a", 2, 0))).contains("is ':'"), "a tile off its wall")
	var outside: String = _joined(Buildings.building_problems(rows, _placement("h22a", 0, 2)))
	check(outside.contains("outside") or outside.contains("is ':'"), "outside the map: " + outside)
	var overlap: Array[Buildings.BuildingPlacement] = [Buildings.BuildingPlacement.new("h21a", 0, 0),
		Buildings.BuildingPlacement.new("h11a", 1, 0)]
	check(_joined(Buildings.building_problems(rows, overlap)).contains("overlaps"), "overlapping")
	check(_joined(Buildings.building_problems(rows, _placement("nope", 0, 0))).contains("unknown"), "unknown")
	check_eq(Buildings.footprint_tiles(Buildings.BuildingPlacement.new("h23a", 4, 5)).size(), 6)

func test_stands_a_ship_or_a_boat_on_open_water_only_and_a_stages_buildings_in_its_own_zone_only() -> void:
	# vBargeI: a water kind 3 x 1 (Venice); vl2x1a: a low Venetian house 2 x 1.
	var rows: PackedStringArray = ["~~~%%", ":::%%"]
	check_eq(Buildings.BUILDINGS["vBargeI"].water, true)
	var both: Array[Buildings.BuildingPlacement] = [Buildings.BuildingPlacement.new("vBargeI", 0, 0),
		Buildings.BuildingPlacement.new("vl2x1a", 3, 0)]
	check_eq(Buildings.building_problems(rows, both), [] as Array[String])
	# A ship on walkable ground or on a wall, a house on the water: refused.
	check(_joined(Buildings.building_problems(rows, _placement("vBargeI", 0, 1))).contains("is ':', not '~'"), "on ground")
	check(_joined(Buildings.building_problems(rows, _placement("vBargeI", 2, 0))).contains("is '%', not '~'"), "on a wall")
	check(_joined(Buildings.building_problems(rows, _placement("vl2x1a", 0, 0))).contains("is '~', not '%'"), "on water")
	# The zone: each kind belongs to one, and a stage of another zone refuses it.
	check_eq(Buildings.building_problems(rows, _placement("vl2x1a", 3, 0), "ch03_venice"), [] as Array[String])
	check(_joined(Buildings.building_problems(rows, _placement("vl2x1a", 3, 0), "ch07_constantinople")).contains(
		"a ch03_venice building on a ch07_constantinople stage"), "the other zone")
	check(_joined(Buildings.building_problems(rows, _placement("h21a", 3, 0), "ch03_venice")).contains(
		"a ch07_constantinople building"), "the city's on a Venice stage")

func test_keeps_every_kind_in_one_zone_its_key_unique_across_the_zones() -> void:
	var city: Array = Buildings.CITY_KINDS.keys()
	var venice: Array = Buildings.VENICE_KINDS.keys()
	check_eq(city.filter(func(k: String) -> bool: return venice.has(k)), [])
	var all: Array = Buildings.BUILDINGS.keys()
	all.sort()
	var both: Array = city + venice
	both.sort()
	check_eq(all, both)
	for k: String in city:
		check_eq(Buildings.BUILDINGS[k].zone, Buildings.CITY_ZONE, k)
	for k: String in venice:
		check_eq(Buildings.BUILDINGS[k].zone, Buildings.VENICE_ZONE, k)
	# Only ships and boats float.
	check_eq(city.filter(func(k: String) -> bool: return Buildings.BUILDINGS[k].water), [])

# --- describe('a building not yet drawn: its labelled block') ------------------------------------------------------

func test_fills_the_frame_contract_at_the_catalogue_height() -> void:
	for kind: String in _kinds():
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var f: Buildings.BuildingFrame = Buildings.block_frame(def)
		var g: Buildings.BuildingFrame = Buildings.building_frame(def, def.height + 8 * (def.a + def.b))
		check_eq([f.w, f.h, f.anchor_x, f.anchor_y], [g.w, g.h, g.anchor_x, g.anchor_y], kind)
		var pb: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def, SQUARES)
		check_eq([float(pb.w), float(pb.h)], [f.w, f.h], kind)
		# Its top reaches the frame's top (the back vertex `height` px up), nothing above the frame.
		var top: float = INF
		for x: int in int(f.w):
			top = minf(top, BuildingArt.block_column(def, x).top)
		check_bits(top, 0.0, kind)

func test_rises_from_the_footprint_at_every_column_opaque_from_its_top_to_the_front_edge() -> void:
	for kind: String in _kinds():
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var a: float = def.a
		var b: float = def.b
		var pb: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def, SQUARES)
		var h: float = pb.h
		var bad: int = 0
		for x: int in pb.w:
			var c: float = x + 0.5
			# The footprint's front edge under the column's middle (the front vertex at (16a, h)).
			var edge: float = h - 8 * a + c / 2 if c <= 16 * a else h - (c - 16 * a) / 2
			var first: int = -1
			var last: int = -1
			var gap: bool = false
			for y: int in pb.h:
				if ColorUtil.alpha_of(pb.get_px(x, y)) > 0:
					if first < 0:
						first = y
					elif last != y - 1:
						gap = true
					last = y
			if absf(last + 0.5 - edge) > 0.25 or gap or not (last - first + 1 > def.height):
				bad += 1
				if bad <= 3:
					check(false, "%s column %d: its foot %d, the edge at %s, a gap %s, %d rows" % [kind, x, last,
						JsNumber.to_str(edge), gap, last - first + 1])
		# The whole footprint diamond is under it.
		var corners: Array = [[16 * b, h - 8 * (a + b)], [16 * (a + b), h - 8 * b], [16 * a, h], [0.0, h - 8 * a]]
		var holes: int = 0
		for y: int in range(int(h - 8 * (a + b)), int(h)):
			for x: int in pb.w:
				if _inside(corners, x + 0.5, y + 0.5) and not ColorUtil.alpha_of(pb.get_px(x, y)) > 0:
					holes += 1
		check_eq(holes, 0, "%s: holes in the footprint" % kind)

static func _inside(corners: Array, x: float, y: float) -> bool:
	for n: int in 4:
		var p1: Array = corners[n]
		var p2: Array = corners[(n + 1) % 4]
		var x1: float = p1[0]
		var y1: float = p1[1]
		if not ((float(p2[0]) - x1) * (y - y1) - (float(p2[1]) - y1) * (x - x1) >= 0):
			return false
	return true

## The colours a PixelBuffer uses (its opaque pixels'), sorted.
static func _used(pb: PixelBuffer) -> Array:
	var used: Dictionary = {}
	for y: int in pb.h:
		for x: int in pb.w:
			if ColorUtil.alpha_of(pb.get_px(x, y)) > 0:
				used[pb.get_px(x, y)] = true
	var out: Array = used.keys()
	out.sort()
	return out

static func _hex_byte(hex: String, at: int) -> int:
	return hex.substr(at, 2).hex_to_int()

static func _lum(hex: String) -> int:
	return _hex_byte(hex, 1) + _hex_byte(hex, 3) + _hex_byte(hex, 5)

func test_is_flat_a_light_top_a_mid_left_face_a_darker_right_face_an_outline() -> void:
	for kind: String in ["hagiaSophia", "h22a", "vGalleyI", "vRoundShipJ"]:
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var tint: BuildingArt.BlockTint = BuildingArt.BLOCK_TINTS["ship"] if def.water else (
			BuildingArt.BLOCK_TINTS["landmark"] if def.landmark else BuildingArt.BLOCK_TINTS["house"])
		check(is_same(BuildingArt.block_tint(def), tint), kind)
		var pb: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def)
		var want: Array = [ColorUtil.rgba(tint.top), ColorUtil.rgba(tint.left), ColorUtil.rgba(tint.right),
			ColorUtil.rgba(tint.ink)]
		want.sort()
		check_eq(_used(pb), want, kind)
		# The left face at its middle, the right face at its middle, the top at the back corner.
		var lx: float = 8 * def.a
		var rx: float = 16 * def.a + 8 * def.b
		var lc: BuildingArt.BlockColumn = BuildingArt.block_column(def, lx)
		var rc: BuildingArt.BlockColumn = BuildingArt.block_column(def, rx)
		check_eq(pb.get_px(lx, JsMath.round((lc.eaves + lc.foot) / 2)), ColorUtil.rgba(tint.left), kind)
		check_eq(pb.get_px(rx, JsMath.round((rc.eaves + rc.foot) / 2)), ColorUtil.rgba(tint.right), kind)
		check_eq(pb.get_px(16 * def.b, 2), ColorUtil.rgba(tint.top), kind)
		check_eq(pb.get_px(0, BuildingArt.block_column(def, 0).foot), ColorUtil.rgba(tint.ink), kind)
	for t: BuildingArt.BlockTint in BuildingArt.BLOCK_TINTS.values():
		check(_lum(t.top) > _lum(t.left) and _lum(t.left) > _lum(t.right) and _lum(t.right) > _lum(t.ink), t.top)
	check(_hex_byte(BuildingArt.BLOCK_TINTS["landmark"].left, 1) - _hex_byte(BuildingArt.BLOCK_TINTS["landmark"].left, 5) > 0,
		"the landmark warm")
	check(_hex_byte(BuildingArt.BLOCK_TINTS["house"].left, 1) - _hex_byte(BuildingArt.BLOCK_TINTS["house"].left, 5) < 0,
		"the house cool")
	# Every ship and boat in the ochre, nothing else in it.
	for kind: String in _kinds():
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		check_eq(is_same(BuildingArt.block_tint(def, kind), BuildingArt.BLOCK_TINTS["ship"]), def.water, kind)
	# No two tints share a face's colour.
	for face: String in ["top", "left", "right"]:
		var seen: Dictionary = {}
		for t: BuildingArt.BlockTint in BuildingArt.BLOCK_TINTS.values():
			seen[t.get(face)] = true
		check_eq(seen.size(), BuildingArt.BLOCK_TINTS.size(), face)

func test_draws_the_lido_camps_banners_each_in_its_pennants_colour_every_other_kind_in_its_classs() -> void:
	var own: Dictionary[String, BuildingArt.BlockTint] = {
		"vBannerRed": BuildingArt.BLOCK_TINTS["bannerRed"],
		"vBannerBlue": BuildingArt.BLOCK_TINTS["bannerBlue"],
		"vBannerGreen": BuildingArt.BLOCK_TINTS["bannerGreen"],
	}
	for kind: String in own:
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		check(is_same(BuildingArt.block_tint(def, kind), own[kind]), kind)
		var pb: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def)
		check_eq(pb.get_px(8, BuildingArt.block_column(def, 8).foot - 4), ColorUtil.rgba(own[kind].left), kind)
	# The hue of each: red, blue, green the strongest channel of its faces.
	var strongest: Array = []
	for t: String in ["bannerRed", "bannerBlue", "bannerGreen"]:
		var hex: String = BuildingArt.BLOCK_TINTS[t].left
		var channels: Array = [_hex_byte(hex, 1), _hex_byte(hex, 3), _hex_byte(hex, 5)]
		var m: int = 0
		for i: int in 3:
			if channels[i] > channels[m]:
				m = i
		strongest.append(m)
	check_eq(strongest, [0, 2, 1])
	# The city keeps its classes' tints, whatever its kinds are called.
	for kind: String in _kinds():
		if not own.has(kind):
			var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
			check(is_same(BuildingArt.block_tint(def, kind), BuildingArt.block_tint(def)), kind)

## A BlockLabel as the TS test's toEqual reads it: words, whole, and the place (on, cols, stack) or null.
static func _label_text(label: BuildingArt.BlockLabel) -> String:
	var at: String = "null"
	if label.at != null:
		at = "{on: %s, cols: %s, stack: %s}" % [label.at.on, str(label.at.cols), label.at.stack]
	return "{words: %s, whole: %s, at: %s}" % [str(label.words), label.whole, at]

func _words(kind: String) -> BuildingArt.BlockLabel:
	return BuildingArt.block_label(kind, Buildings.BUILDINGS[kind])

func test_labels_level_3s_blocks_by_name_not_code_in_whole_words() -> void:
	check_eq(_label_text(_words("vGalleyI")), "{words: [\"GALLEY\"], whole: true, at: null}")
	check_eq(_words("vGalleyIDressed").words, ["GALLEY", "DRESSED"] as Array[String])
	check_eq(_words("vDogeGalleyJ").words, ["DOGE", "GALLEY"] as Array[String])
	check_eq(_words("vPavilionA").words, ["TENT"] as Array[String])
	check_eq(_label_text(_words("vBannerGreen")), "{words: [\"FLAG\"], whole: true, at: {on: wall, cols: [], stack: true}}")
	check_eq(_words("sanNicolo").words, ["ABBEY"] as Array[String])
	check_eq(_label_text(_words("sanMarco")),
		"{words: [\"SAN\", \"MARCO\"], whole: true, at: {on: wall, cols: [0.0, 4.0], stack: false}}")
	check_eq(_label_text(_words("vh2x4a")).get_slice("at: ", 1), "{on: roof, cols: [], stack: false}}")
	check(_words("vGalleyI").at == null, "vGalleyI: no place")
	# A place's lines: on the Basilica's front left of its bell tower (columns 0 to 4), on a house's roof.
	var basilica: Array[BuildingArt.LabelLine] = BuildingArt.label_lines(Buildings.BUILDINGS["sanMarco"], SQUARES,
		BuildingArt.LabelPlace.new("wall", [0.0, 4.0]))
	for l: BuildingArt.LabelLine in basilica:
		check_eq([l.x0 >= 2, l.x1 <= 62], [true, true], JsNumber.to_str(l.y))
	var house: Array[BuildingArt.LabelLine] = BuildingArt.roof_lines(Buildings.BUILDINGS["vh2x4a"], SQUARES, 1)
	check(house.size() > 0 and house[0].fits >= "HOUSE".length(), "a house's roof holds HOUSE")
	check_eq(BuildingArt.roof_lines(Buildings.BUILDINGS["vl1x1a"], SQUARES, 2).size(), 0)
	check_eq(_words("arsenaleGate").words, ["ARSENALE", "GATE"] as Array[String])
	# The apse at the top of stMarks: under its eaves round the front corner, as most blocks (the camera goes past
	# the stage's top by the HUD's band and a margin, CAMERA.STORY_TOP_REACH).
	check_eq(_label_text(_words("smApse")), "{words: [\"APSE\"], whole: true, at: null}")
	var apse: BuildingArt.LabelLayout = BuildingArt.layout_label("smApse", Buildings.BUILDINGS["smApse"], SQUARES)
	check_eq(apse.text, ["APSE"] as Array[String])
	check_bits(apse.lines[0].y, BuildingArt.label_lines(Buildings.BUILDINGS["smApse"], SQUARES)[0].y)
	check_eq(_words("vHullOnStocks").words, ["HULL", "ON", "STOCKS"] as Array[String])
	check_eq(_words("sanMarcoCanonica").words, ["SAN", "MARCO", "CANONICA"] as Array[String])
	check_eq(_words("smWallN").words, ["WALL"] as Array[String])
	check_eq(_words("smCutW3").words, [] as Array[String])
	check_eq(_words("sanMarcoCampanile").words, ["SAN", "MARCO", "BELL", "TOWER"] as Array[String])
	check_eq(_words("vPavilionB").words, ["TENT"] as Array[String])
	check_eq(_label_text(_words("vh3x3b")), "{words: [\"HOUSE\"], whole: true, at: {on: roof, cols: [], stack: false}}")
	check_eq(_words("vl1x2a").words, [] as Array[String])
	# The big city's keep their names as they were.
	check_eq(_label_text(_words("hagiaSophia")), "{words: [\"HAGIA\", \"SOPHIA\"], whole: false, at: null}")
	check_eq(_label_text(_words("h11a")), "{words: [\"H11A\"], whole: false, at: null}")
	check_eq(BuildingArt.wrap_label(["SAN", "MARCO", "CAMPANILE"], [9.0, 9.0], true), ["SAN MARCO", "CAMPANILE"] as Array[String])
	check_eq(BuildingArt.wrap_label(["SAN", "MARCO", "CAMPANILE"], [6.0, 6.0], true), ["SAN", "MARCO"] as Array[String])
	check_eq(BuildingArt.wrap_label(["CAMPANILE"], [6.0], true), ["CAMPA."] as Array[String])
	check_eq(BuildingArt.wrap_label(["BANNER"], [3.0, 3.0, 3.0], true), [] as Array[String])
	check_eq(BuildingArt.wrap_label(["OSPIZIO", "ORSEOLO"], [2.0, 8.0, 8.0], true), ["", "OSPIZIO", "ORSEOLO"] as Array[String])
	# No Venetian block shows a zone prefix, a variant letter or a word broken in two (a banner's word down its pole
	# one glyph a line, whole).
	var code: RegEx = RegEx.create_from_string("^(V|SM)[A-Z]|^[A-Z]\\d*$")
	for kind: String in _kinds():
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		if def.zone != Buildings.VENICE_ZONE:
			continue
		var label: BuildingArt.BlockLabel = BuildingArt.block_label(kind, def)
		var text: Array[String] = BuildingArt.layout_label(kind, def, SQUARES).text
		if label.at != null and label.at.stack:
			check(text.all(func(t: String) -> bool: return t.length() == 1), kind)
			check_eq("".join(PackedStringArray(text)), " ".join(PackedStringArray(label.words)), kind)
			continue
		var tokens: Array[String] = []
		for t: String in " ".join(PackedStringArray(text)).split(" "):
			if t != "":
				tokens.append(t)
		for n: int in tokens.size():
			var t: String = tokens[n]
			var word: String = label.words[n] if n < label.words.size() else ""
			var ok: bool = (word.begins_with(t.left(-1)) and t.length() >= 6) if t.ends_with(".") else t == word
			check(ok, "%s: %s" % [kind, "/".join(PackedStringArray(text))])
		for w: String in label.words:
			check(code.search(w) == null, "%s: %s" % [kind, w])

func test_writes_the_kinds_name_on_its_front_in_words_as_much_as_fits() -> void:
	check_eq(BuildingArt.label_words("hagiaSophia"), ["HAGIA", "SOPHIA"] as Array[String])
	check_eq(BuildingArt.label_words("curtainI"), ["CURTAIN", "I"] as Array[String])
	check_eq(BuildingArt.label_words("h11a"), ["H11A"] as Array[String])
	check_eq(BuildingArt.label_words("church2"), ["CHURCH2"] as Array[String])
	check_eq(BuildingArt.wrap_label(["HAGIA", "SOPHIA"], [23.0]), ["HAGIA SOPHIA"] as Array[String])
	check_eq(BuildingArt.wrap_label(["JUSTINIAN", "COLUMN"], [11.0, 11.0, 11.0]), ["JUSTINIAN", "COLUMN"] as Array[String])
	check_eq(BuildingArt.wrap_label(["H11A"], [3.0, 3.0, 3.0]), ["H11", "A"] as Array[String])
	check_eq(BuildingArt.wrap_label(["CURTAIN", "I"], [5.0, 5.0, 5.0]), ["CURTA", "IN", "I"] as Array[String])
	check_eq(BuildingArt.wrap_label(["STAND", "ARCADE"], [4.0, 4.0, 4.0, 4.0]), ["STAN", "D", "ARCA", "DE"] as Array[String])
	check_eq(BuildingArt.wrap_label(["LOW11E"], [3.0]), ["LOW"] as Array[String])
	check_eq(BuildingArt.wrap_label(["A", "B"], [0.0, 3.0]), ["", "A B"] as Array[String])
	# In the game's 8 px glyphs: the Great Church's whole name on one line, a 1 x 1 house's in two.
	check_eq(BuildingArt.wrap_label(BuildingArt.label_words("hagiaSophia"),
		BuildingArt._fits(BuildingArt.label_lines(Buildings.BUILDINGS["hagiaSophia"], SQUARES))), ["HAGIA SOPHIA"] as Array[String])
	check_eq(BuildingArt.wrap_label(BuildingArt.label_words("h11a"),
		BuildingArt._fits(BuildingArt.label_lines(Buildings.BUILDINGS["h11a"], SQUARES))), ["H11", "A"] as Array[String])
	for kind: String in _kinds():
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var label: BuildingArt.BlockLabel = BuildingArt.block_label(kind, def)
		var roof: bool = label.at != null and label.at.on == "roof"
		var laid: BuildingArt.LabelLayout = BuildingArt.layout_label(kind, def, SQUARES)
		if not roof:
			check(laid.lines.size() > 0, "%s: no line" % kind)
		# Every glyph's pixels on the walls (on the roof for a label written there), clear of the outline and the
		# other faces by a blank px, and inside the columns its place keeps to.
		var c0: float = 0.0
		var c1: float = def.a + def.b
		if label.at != null and not label.at.cols.is_empty():
			c0 = label.at.cols[0]
			c1 = label.at.cols[1]
		var bare: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def)
		var pb: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def, SQUARES)
		var written: int = 0
		var stray: int = 0
		for y: int in pb.h:
			for x: int in pb.w:
				if pb.get_px(x, y) == bare.get_px(x, y):
					continue
				written += 1
				var c: BuildingArt.BlockColumn = BuildingArt.block_column(def, x)
				var on_face: bool = (y >= c.top + 2 and y <= c.eaves - 2) if roof else (y >= c.eaves + 2 and y <= c.foot - 2)
				if not (x >= 2 and x <= pb.w - 3 and x >= 16 * c0 + 1 and x <= 16 * c1 - 2 and on_face):
					stray += 1
					if stray <= 3:
						check(false, "%s: a glyph at (%d, %d)" % [kind, x, y])
		# At least the start of the name (a glyph is 49 px of ink here, its own colour on a face); nothing on a
		# Venetian block whose label is none (a yard wall, a shed) or too small to hold three glyphs of a whole word
		# (a barge).
		var text: String = "".join(PackedStringArray(laid.text)).replace(" ", "").replace(".", "")
		if not label.whole:
			check(text.length() > 0, "%s: no text" % kind)
		if text == "":
			check_eq(written, 0, kind)
			continue
		check(written >= 49, "%s: %d px written" % [kind, written])
		if not label.whole:
			check("".join(PackedStringArray(label.words)).begins_with(text), kind)

# --- The fixtures (scripts/godot/dump/buildings.dump.ts) -----------------------------------------------------------

## FNV-1a (32 bits) over bytes: _lib.ts's `fnv1a`.
static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## The RGBA bytes a run-length coded fixture image holds (`rle` of the dump).
static func _unrle(pixels: Dictionary) -> PackedByteArray:
	var palette: Array[PackedByteArray] = []
	for p: Variant in pixels["palette"]:
		palette.append(str(p).hex_decode())
	var out: PackedByteArray = PackedByteArray()
	var runs: Array = pixels["runs"]
	for k: int in range(0, runs.size(), 2):
		var px: PackedByteArray = palette[int(runs[k])]
		for n: int in int(runs[k + 1]):
			out.append_array(px)
	return out

## "" when `got` equals `want` (RGBA bytes of a w-wide image), else the first pixel that differs and how many do.
static func _diff(got: PackedByteArray, want: PackedByteArray, w: int) -> String:
	if got.size() != want.size():
		return "%d bytes, expected %d" % [got.size(), want.size()]
	var differ: int = 0
	var first: String = ""
	for at: int in range(0, want.size(), 4):
		if got.slice(at, at + 4) != want.slice(at, at + 4):
			differ += 1
			if first == "":
				var px: int = at >> 2
				first = "(%d, %d): %s, expected %s" % [px % w, floori(px / float(w)), got.slice(at, at + 4).hex_encode(),
					want.slice(at, at + 4).hex_encode()]
	return "" if differ == 0 else "%d px differ, first %s" % [differ, first]

func _cases(fixture_name: String) -> Variant:
	var c: Variant = Fixtures.load("buildings/" + fixture_name)
	check(c != null, "fixture buildings/%s" % fixture_name)
	return c

func test_fixture_catalogue() -> void:
	var rows: Array = _cases("catalogue")
	if rows.is_empty():
		return
	check_eq(rows[0], [Buildings.CITY_ZONE, Buildings.VENICE_ZONE])
	var kinds: Array[String] = []
	var city: Array[String] = []
	var venice: Array[String] = []
	for k: int in range(1, rows.size()):
		var r: Array = rows[k]
		var kind: String = r[0]
		kinds.append(kind)
		if r[7] == "city":
			city.append(kind)
		elif r[7] == "venice":
			venice.append(kind)
		else:
			check(false, "%s: in %s" % [kind, r[7]])
		if not Buildings.is_building_kind(kind):
			check(false, "%s: not in BUILDINGS" % kind)
			continue
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		check_bits(def.a, r[1], kind + " a")
		check_bits(def.b, r[2], kind + " b")
		check_bits(def.height, r[3], kind + " height")
		check_eq(def.landmark, r[4], kind + " landmark")
		check_eq(def.zone, r[5], kind + " zone")
		check_eq(def.water, r[6], kind + " water")
		check_eq(Buildings.building_texture(kind), r[8], kind + " texture")
	check_eq(_kinds(), kinds, "BUILDINGS' kinds in order")
	var have_city: Array[String] = []
	have_city.assign(Buildings.CITY_KINDS.keys())
	var have_venice: Array[String] = []
	have_venice.assign(Buildings.VENICE_KINDS.keys())
	check_eq(have_city, city, "CITY_KINDS in order")
	check_eq(have_venice, venice, "VENICE_KINDS in order")
	for kind: String in kinds:
		check(is_same(Buildings.BUILDINGS[kind], Buildings.CITY_KINDS.get(kind, Buildings.VENICE_KINDS.get(kind))),
			"%s: BUILDINGS shares its table's def" % kind)

func test_fixture_pieces() -> void:
	var cases: Array = _cases("pieces")
	var n: int = 0
	var throws: int = 0
	for c: Array in cases:
		var kind: String = c[0]
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var at: String = "%s at (%s, %s), %s x %s" % [kind, JsNumber.to_str(c[1]), JsNumber.to_str(c[2]),
			JsNumber.to_str(c[3]), JsNumber.to_str(c[4])]
		if c[5] is String:
			check_eq(c[5], "throw: building drawing narrower than its footprint", at)
			var got: Array = []
			expect_errors(1, func() -> void: got.append(Buildings.building_pieces(c[1], c[2], def, c[3], c[4])), at)
			check(got.size() == 1 and (got[0] as Array).is_empty(), "%s: no piece" % at)
			throws += 1
			continue
		var pieces: Array[Buildings.BuildingPiece] = Buildings.building_pieces(c[1], c[2], def, c[3], c[4])
		var want: Array = c[5]
		check_eq(pieces.size(), want.size(), at)
		for k: int in mini(pieces.size(), want.size()):
			var p: Buildings.BuildingPiece = pieces[k]
			var w: Array = want[k]
			var got: Array = [p.x0, p.x1, p.gx, p.gy, p.anchor_x, p.anchor_y]
			for m: int in 6:
				if JsNumber.raw(got[m]) != JsNumber.raw(float(w[m])):
					check_bits(got[m], w[m], "%s, piece %d field %d" % [at, k, m])
		n += 1
	check(n > 600 and throws == 2, "pieces cases: %d, throws: %d" % [n, throws])

func test_fixture_problems() -> void:
	for stage: String in ["city", "venice", "st_marks", "lido"]:
		var f: Variant = _cases("problems_" + stage)
		if f == null:
			continue
		var fx: Dictionary = f
		var rows: PackedStringArray = PackedStringArray(fx["rows"])
		var cases: Array = fx["cases"]
		check(cases.size() == 9, "%s: %d cases" % [stage, cases.size()])
		for c: Dictionary in cases:
			var list: Array[Buildings.BuildingPlacement] = []
			for p: Array in fx["placements"]:
				list.append(Buildings.BuildingPlacement.new(p[0], float(p[1]) + float(c["di"]), float(p[2]) + float(c["dj"])))
			if c["extra"]:
				for p: Array in fx["extra"]:
					list.append(Buildings.BuildingPlacement.new(p[0], p[1], p[2]))
			var found: Array[String] = Buildings.building_problems(rows, list, c["zone"])
			var label: String = "%s, %s" % [stage, c["label"]]
			check_eq(found.size(), int(c["count"]), label)
			check_eq(fnv1a("\n".join(PackedStringArray(found)).to_utf8_buffer()), int(c["hash"]), label)
			var first: Array = c["first"]
			for k: int in mini(first.size(), found.size()):
				if found[k] != first[k]:
					check_eq(found[k], first[k], "%s, problem %d" % [label, k])
					break
		# As placed, in its own zone: nothing wrong (tests/cityPlan.test.ts, tests/venicePlan.test.ts).
		check_eq(int((cases[0] as Dictionary)["count"]), 0, "%s as placed" % stage)

func test_fixture_labels() -> void:
	var f: Variant = _cases("labels")
	if f == null:
		return
	var fx: Dictionary = f
	var font: PixelFont = PixelFont.pixel_font()
	check_bits(font.advance, fx["font"]["advance"], "the font's advance")
	check_bits(font.cell_h, fx["font"]["cellH"], "the font's cellH")
	var n: int = 0
	for kind: String in _kinds():
		if not fx.has(kind):
			check(false, "%s: not in the fixture" % kind)
			continue
		var want: Dictionary = fx[kind]
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var label: BuildingArt.BlockLabel = BuildingArt.block_label(kind, def)
		var want_words: Array[String] = []
		want_words.assign(want["words"])
		check_eq(label.words, want_words, kind + " words")
		check_eq(label.whole, want["whole"], kind + " whole")
		var want_at: Variant = want["at"]
		if want_at == null:
			check(label.at == null, kind + ": no place")
		elif label.at == null:
			check(false, kind + ": a place expected")
		else:
			var wa: Dictionary = want_at
			check_eq(label.at.on, wa["on"], kind + " at.on")
			var cols: Array[float] = []
			if wa["cols"] != null:
				cols.assign(wa["cols"])
			check_eq(label.at.cols, cols, kind + " at.cols")
			check_eq(label.at.stack, wa["stack"], kind + " at.stack")
		var lw: Array[String] = []
		lw.assign(want["labelWords"])
		check_eq(BuildingArt.label_words(kind), lw, kind + " labelWords")
		var laid: BuildingArt.LabelLayout = BuildingArt.layout_label(kind, def, font)
		var text: Array[String] = []
		text.assign(want["text"])
		check_eq(laid.text, text, kind + " text")
		var lines: Array = want["lines"]
		check_eq(laid.lines.size(), lines.size(), kind + " lines")
		for k: int in mini(laid.lines.size(), lines.size()):
			var l: BuildingArt.LabelLine = laid.lines[k]
			check_eq([l.y, l.x0, l.x1, l.fits], lines[k], "%s line %d" % [kind, k])
		n += 1
	check_eq(n, Buildings.BUILDINGS.size(), "kinds")
	check_eq(fx.size(), Buildings.BUILDINGS.size() + 1, "the fixture's kinds")

func test_fixture_blocks_every_kind_drawn_as_the_ts_draws_it() -> void:
	var cases: Array = _cases("blocks")
	var font: PixelFont = PixelFont.pixel_font()
	var order: Array[String] = []
	order.assign(Buildings.CITY_KINDS.keys() + Buildings.VENICE_KINDS.keys())
	var kinds: Array[String] = []
	for c: Array in cases:
		var kind: String = c[0]
		kinds.append(kind)
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[kind]
		var pb: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def, font)
		check_eq([pb.w, pb.h], [int(c[1]), int(c[2])], kind + " size")
		check_eq(fnv1a(pb.data.to_byte_array()), int(c[3]), kind + " pixels (labelled)")
		var bare: PixelBuffer = BuildingArt.draw_building_placeholder(kind, def)
		check_eq(fnv1a(bare.data.to_byte_array()), int(c[4]), kind + " pixels (bare)")
	check_eq(kinds, order, "every kind of CITY_KINDS and VENICE_KINDS")

func test_fixture_block_pixels_whole() -> void:
	var cases: Array = _cases("block_pixels")
	var font: PixelFont = PixelFont.pixel_font()
	check(cases.size() >= 12, "whole blocks: %d" % cases.size())
	for c: Dictionary in cases:
		var kind: String = c["kind"]
		var pb: PixelBuffer = BuildingArt.draw_building_placeholder(kind, Buildings.BUILDINGS[kind], font)
		check_eq([pb.w, pb.h], [int(c["w"]), int(c["h"])], kind)
		var img: Image = pb.to_image()
		check(img.get_format() == Image.FORMAT_RGBA8 and img.get_width() == pb.w and img.get_height() == pb.h, kind)
		check(img.get_data() == pb.data.to_byte_array(), "%s: to_image keeps the bytes" % kind)
		var diff: String = _diff(img.get_data(), _unrle(c["pixels"]), pb.w)
		check(diff == "", "%s: %s" % [kind, diff])

func test_fixture_wrap() -> void:
	var cases: Array = _cases("wrap")
	for c: Array in cases:
		var words: Array[String] = []
		words.assign(c[0])
		var fits: Array[float] = []
		fits.assign(c[1])
		var want: Array[String] = []
		want.assign(c[3])
		check_eq(BuildingArt.wrap_label(words, fits, c[2]), want, "wrapLabel(%s, %s, %s)" % [str(c[0]), str(c[1]), c[2]])
	check(cases.size() == 600, "wrap cases: %d" % cases.size())

func test_fixture_pixel_buffer() -> void:
	var cases: Array = _cases("pixel_buffer")
	var made: Array[PixelBuffer] = []
	for n: int in cases.size():
		var c: Dictionary = cases[n]
		var pb: PixelBuffer = PixelBuffer.new(int(c["w"]), int(c["h"]))
		for op: Array in c["ops"]:
			match str(op[0]):
				"set":
					pb.set_px(op[1], op[2], op[3])
				"setIfOpaque":
					pb.set_if_opaque(op[1], op[2], op[3])
				"rect":
					pb.rect(op[1], op[2], op[3], op[4], op[5])
				"disc":
					pb.disc(op[1], op[2], op[3], op[4])
				"ellipse":
					pb.ellipse(op[1], op[2], op[3], op[4], op[5])
				"line":
					pb.line(op[1], op[2], op[3], op[4], op[5])
				"outline":
					pb.outline(op[1], op[2])
				"blit":
					pb.blit(made[int(op[1])], op[2], op[3], op[4])
				"flippedX":
					pb = pb.flipped_x()
				"silhouette":
					pb = pb.silhouette(op[1])
				_:
					check(false, "program %d: unknown op %s" % [n, op[0]])
		made.append(pb)
		for p: Array in c["probes"]:
			# get() of a fractional index is undefined in the TS (null here), which every caller reads as 0.
			var want: int = 0 if p[2] == null else int(p[2])
			check_eq(pb.get_px(p[0], p[1]), want, "program %d: get(%s, %s)" % [n, JsNumber.to_str(p[0]), JsNumber.to_str(p[1])])
		var out: Dictionary = c["out"]
		check_eq([pb.w, pb.h], [int(out["w"]), int(out["h"])], "program %d size" % n)
		check_eq(fnv1a(pb.data.to_byte_array()), int(out["hash"]), "program %d hash" % n)
		var diff: String = _diff(pb.data.to_byte_array(), _unrle(out["pixels"]), pb.w)
		check(diff == "", "program %d: %s" % [n, diff])
	check(cases.size() == 7, "programs: %d" % cases.size())

## toCanvas of a buffer with no pixel throws in the TS (Chromium's createImageData: IndexSizeError, "The source width
## is zero or not a number."): one logged error and null here (godot/CLAUDE.md rule 6).
func test_to_image_of_a_buffer_with_no_pixel() -> void:
	for size: Array in [[0, 4], [3, 0], [0, 0]]:
		var got: Array = []
		var before: int = logged_errors.size()
		expect_errors(1, func() -> void:
			got.append(PixelBuffer.new(size[0], size[1]).to_image())
			if logged_errors.size() > before:
				got.append(logged_errors[before]), str(size))
		check(got.size() == 2 and got[0] == null, "%s: null" % str(size))
		if got.size() == 2:
			var side: String = "width" if size[0] == 0 else "height"
			check(str(got[1]).contains("The source %s is zero or not a number." % side), "%s: %s" % [str(size), got[1]])
	check_eq(PixelBuffer.new(1, 1).to_image().get_size(), Vector2i(1, 1))
