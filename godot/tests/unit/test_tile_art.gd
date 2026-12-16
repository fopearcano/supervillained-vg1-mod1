## Port of tests/tileArt.test.ts. The TS test draws the procedural ground art (placeholders/tiles.ts, storyArt.ts) in a
## palette of its own; the port draws none of it: those drawings are baked (godot/art-baked/placeholders/, read by
## Build.baked), for the palettes the game builds. So each it() checks its rules on the baked drawings of the Green
## Zone's palette in each bank (BakedPixels: what the Green Zone builds from LEVEL_1.palette), the colours compared
## with that palette's swatches. The fingerprint of a drawing (the TS's FNV-1a over its words) is its RGBA bytes. Only
## the variants the game builds are baked: `wallBase` has variant 0 alone and `deep` 0 and 1 (the TS test also draws
## wallBase 1 and deep 2, which no build makes).
extends TestCase

func _tile(pal: Dictionary, name: String) -> Image:
	return BakedPixels.image(Build.baked(name, pal))

func _opaque_colors(img: Image) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for y: int in img.get_height():
		for x: int in img.get_width():
			if BakedPixels.alpha(img, x, y) > 0:
				out[BakedPixels.word(img, x, y)] = true
	return out

func _fingerprint(img: Image) -> String:
	return "%dx%d:%s" % [img.get_width(), img.get_height(), Marshalls.raw_to_base64(img.get_data())]

func test_keeps_every_story_surface_inside_the_tessellating_isometric_diamond() -> void:
	var tw: int = int(SvProjection.TW)
	var th: int = int(SvProjection.TH)
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		for kind: String in ["floor", "stone", "sand", "snow", "deep", "dock", "carpet", "wallBase"]:
			var tile: Image = _tile(pal, "%s_%d" % [kind, 0 if kind == "wallBase" else 1])
			check_eq(tile.get_width(), tw, kind)
			check_eq(tile.get_height(), th, kind)
			check(_opaque_colors(tile).size() >= 3, "%s: %d colours" % [kind, _opaque_colors(tile).size()])
			for y: int in th:
				for x: int in tw:
					if not SvProjection.inside_diamond(x, y):
						check_eq(BakedPixels.alpha(tile, x, y), 0, "%s leaked at %d,%d" % [kind, x, y])

func test_builds_distinct_material_variants_instead_of_recoloring_one_flat_tile() -> void:
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		for kind: String in ["floor", "stone", "sand", "snow", "deep", "dock", "carpet"]:
			var frames: Dictionary[String, bool] = {}
			for variant: int in (2 if kind == "deep" else 3):
				frames[_fingerprint(_tile(pal, "%s_%d" % [kind, variant]))] = true
			check(frames.size() > 1, kind)
		check(_fingerprint(_tile(pal, "grass_0")) != _fingerprint(_tile(pal, "grass_1")), "grass")
		check(_fingerprint(_tile(pal, "water_0")) != _fingerprint(_tile(pal, "water_1")), "water")

func test_preserves_authored_path_edges_and_gives_tall_grass_three_wind_poses() -> void:
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		check(_fingerprint(_tile(pal, "path_0_0")) != _fingerprint(_tile(pal, "path_15_0")), "path edges")
		var wind: Dictionary[String, bool] = {}
		for variant: int in 3:
			wind[_fingerprint(_tile(pal, "tallGrass_%d" % variant))] = true
		check_eq(wind.size(), 3)

func test_does_not_outline_water_diamonds_inside_continuous_ponds_and_seas() -> void:
	var tw: int = int(SvProjection.TW)
	var th: int = int(SvProjection.TH)
	var boundary: Callable = func(tile: Image) -> Array[int]:
		var colors: Array[int] = []
		for y: int in th:
			for x: int in tw:
				if not SvProjection.inside_diamond(x, y):
					continue
				if not SvProjection.inside_diamond(x - 1, y) or not SvProjection.inside_diamond(x + 1, y) \
						or not SvProjection.inside_diamond(x, y - 1) or not SvProjection.inside_diamond(x, y + 1):
					colors.append(BakedPixels.word(tile, x, y))
		return colors
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		for variant: int in [0, 1]:
			var pond_edge: Array[int] = boundary.call(_tile(pal, "water_%d" % variant))
			var sea_edge: Array[int] = boundary.call(_tile(pal, "deep_%d" % variant))
			var water: int = ColorUtil.rgba(pal["water"][1])
			var deep: int = ColorUtil.rgba(pal["deep"][1])
			check(pond_edge.filter(func(c: int) -> bool: return c == water).size() < pond_edge.size() / 2.0, "pond %d" % variant)
			check(sea_edge.filter(func(c: int) -> bool: return c == deep).size() < sea_edge.size() / 2.0, "sea %d" % variant)
