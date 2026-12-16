class_name BakedPixels
extends RefCounted
## New, no TS twin: the tests' reading of the baked placeholder drawings (godot/art-baked/placeholders/, Build.baked),
## where the TS tests call the drawing code itself (drawExitLandmark, drawStoryTile, drawGrass...). A drawing's pixels
## are read from the page's PNG file (not through the import, whose alpha-border fix may change the colour of
## see-through pixels), as PngPixels reads the delivered art. The palettes are those the game builds: a bank's Green
## Zone palette (`paletteForChapter(1, 'greenzone', LEVEL_1.palette)`), read from the registry index the bake wrote
## (godot/tests/fixtures/assets/registry_index.json: each palette's canonical JSON and its uses).

static var _pages: Dictionary[String, Image] = {}


## The drawing's pixels (RGBA8), from its page's file.
static func image(r: Textures.Region) -> Image:
	var path: String = r.texture.resource_path
	if not _pages.has(path):
		var img: Image = Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			push_error("BakedPixels: cannot read %s" % path)
			img = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		elif img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		_pages[path] = img
	return _pages[path].get_region(Rect2i(r.x, r.y, r.w, r.h))


## The pixel's alpha (the TS's alphaOf(pb.get(x, y)): 0 outside the image).
static func alpha(img: Image, x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return 0
	return img.get_pixel(x, y).a8


## The pixel as the TS's PixelBuffer word (ABGR little-endian: r | g << 8 | b << 16 | a << 24), 0 outside.
static func word(img: Image, x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return 0
	var c: Color = img.get_pixel(x, y)
	return c.r8 | (c.g8 << 8) | (c.b8 << 16) | (c.a8 << 24)


## A palette the game builds, by one of its uses in the registry index ("current 1:greenzone (LEVEL_1)"): the
## canonical JSON parsed (its key is the same: Build.palette_key).
static func palette(use: String) -> Dictionary:
	var palettes: Dictionary = Fixtures.load("assets/registry_index")["palettes"]
	for key: String in palettes:
		if (palettes[key]["uses"] as Array).has(use):
			return JsJson.parse(palettes[key]["palette"])
	push_error("BakedPixels: no palette used as '%s'" % use)
	return {}


## The Green Zone's palettes of both banks (what the Green Zone builds: the TS tests draw with LEVEL_1.palette).
static func green_zone_palettes() -> Array[Dictionary]:
	var out: Array[Dictionary] = [palette("current 1:greenzone (LEVEL_1)"), palette("new 1:greenzone (LEVEL_1)")]
	return out
