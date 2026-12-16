class_name PngPixels
extends RefCounted
## New, no TS twin: the tests' reading of the delivered PNGs, as tests/pngPixels.ts (and the copies of its decoder in
## castAnimations, bagnaskizAnimations, eightDirections) reads them in public/: here the copies in res://art/
## (scripts/godot/sync_art.py), read as files (not through the import, which may change the colour of see-through
## pixels). A `path` is the TS's, relative to public/ ("sprites/jack.png").
##
## The TS decoders take only non-interlaced 8-bit RGBA PNGs (IHDR bit depth 8, colour type 6, interlace 0) and throw
## otherwise; here such a file logs an error (which fails the test) and still decodes. Godot's PNG decoder gives those
## files' bytes as they are (FORMAT_RGBA8).
##
## The TS `visibleCell` copies a frame's pixels with alpha at least 128 and zeroes the rest; here a sheet is thresholded
## once (`visible`, cached) and a frame cut from it (`cell`), so the checks run in Godot's C++ (`get_used_rect`: the
## pixels with alpha above 0) rather than pixel by pixel in GDScript.

const ART: String = "res://art/"

static var _raw: Dictionary[String, Image] = {}
static var _visible: Dictionary[String, Image] = {}


## The res:// path of a public-relative path.
static func res(path: String) -> String:
	return ART + path


## The file's bytes; logs an error and gives none when it is missing or not a PNG (the TS's checks of the signature).
static func _bytes(path: String) -> PackedByteArray:
	var p: String = res(path)
	if not FileAccess.file_exists(p):
		push_error("PngPixels: no %s (npm run godot:prepare)" % p)
		return PackedByteArray()
	var b: PackedByteArray = FileAccess.get_file_as_bytes(p)
	if b.size() < 33 or b.slice(0, 8) != PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10]):
		push_error("PngPixels: %s: not a PNG" % path)
		return PackedByteArray()
	return b


## Width and height from a PNG's IHDR (the TS `pngSize`); (-1, -1) when it cannot be read.
static func png_size(path: String) -> Vector2i:
	var b: PackedByteArray = _bytes(path)
	if b.is_empty():
		return Vector2i(-1, -1)
	return Vector2i(_u32be(b, 16), _u32be(b, 20))


## IHDR's bit depth, colour type and interlace method ([8, 6, 0] for what the deliveries use).
static func png_format(path: String) -> Array[int]:
	var b: PackedByteArray = _bytes(path)
	if b.is_empty():
		return []
	return [b[24], b[25], b[28]]


static func _u32be(b: PackedByteArray, at: int) -> int:
	return (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3]


## The decoded pixels (the TS `decodePng`, cached per path): an RGBA8 image.
static func decode(path: String) -> Image:
	if _raw.has(path):
		return _raw[path]
	var b: PackedByteArray = _bytes(path)
	var img: Image = Image.new()
	if b.is_empty():
		img = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	else:
		if [b[24], b[25], b[28]] != [8, 6, 0]:
			push_error("PngPixels: %s: not a non-interlaced 8-bit RGBA PNG" % path)
		if img.load_png_from_buffer(b) != OK:
			push_error("PngPixels: %s: cannot decode" % path)
			img = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		elif img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
	_raw[path] = img
	return img


## The sheet with only its visible pixels: every pixel with alpha under 128 zeroed whole (cached per path).
static func visible(path: String) -> Image:
	if _visible.has(path):
		return _visible[path]
	var src: Image = decode(path)
	var data: PackedByteArray = src.get_data()
	var n: int = data.size()
	var i: int = 3
	while i < n:
		if data[i] < 128:
			data[i - 3] = 0
			data[i - 2] = 0
			data[i - 1] = 0
			data[i] = 0
		i += 4
	var img: Image = Image.create_from_data(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8, data)
	_visible[path] = img
	return img


## One `size` x `size` frame of an image at (row, column) (the TS `visibleCell` when `image` is `visible(path)`).
static func cell(image: Image, row: int, column: int, size: int = 40) -> Image:
	return image.get_region(Rect2i(column * size, row * size, size, size))


## The lowest row of a cell with a pixel of alpha above 0, or -1 for an empty cell (the TS `lowestRow`).
static func lowest_row(c: Image) -> int:
	var used: Rect2i = c.get_used_rect()
	return used.end.y - 1 if used.has_area() else -1


## Whether any pixel of the cell has alpha above 0.
static func drawn(c: Image) -> bool:
	return c.get_used_rect().has_area()


## Whether every pixel of the cell's edges (first and last row and column) has alpha 0.
static func clear_edges(c: Image) -> bool:
	var used: Rect2i = c.get_used_rect()
	if not used.has_area():
		return true
	return used.position.x > 0 and used.position.y > 0 and used.end.x < c.get_width() and used.end.y < c.get_height()


## A cell's bytes as text (for sets of distinct views).
static func signature(c: Image) -> String:
	return Marshalls.raw_to_base64(c.get_data())


## How many pixels of the cell have alpha above 0.
static func count_drawn(c: Image) -> int:
	var data: PackedByteArray = c.get_data()
	var count: int = 0
	var i: int = 3
	while i < data.size():
		if data[i] > 0:
			count += 1
		i += 4
	return count
