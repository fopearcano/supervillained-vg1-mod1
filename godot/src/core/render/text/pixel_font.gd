## Port of src/core/render/text/pixelFont.ts
## Bitmap font built from the bundled Press Start 2P (OFL). Each glyph is rendered once at 8px and thresholded to pure
## 1-bit alpha, so text stays perfectly crisp at integer scales.
##
## The TS builds the atlas at run time in the browser (`build`: the woff2 rendered with the 2D canvas, thresholded at
## alpha 110, the schwa turned from the "e"). Here that rasterisation is baked once from the TS
## (scripts/godot/bake_art.mjs of the port, frozen since the switch-over): godot/art-baked/font/pixel_font.png is the booted game's atlas,
## pixel_font.json its metrics (advance, cellH, loaded, the ASCII cells first..last, the atlas size, the borrowed
## characters and the extra glyphs with their atlas x), read by path at run time (godot/CLAUDE.md, rule 10). So the
## module's tables (FIRST, LAST, BORROWED, EXTRA) come from the bake: this file keeps no table of its own.
##
## Renamed (GDScript names): `cellH`, `glyphX`, `loadPixelFont`, `pixelFont` are `cell_h`, `glyph_x`,
## `load_pixel_font`, `pixel_font`; the module's `current` is the static `_current`. `atlas` is an `Image` (RGBA8, white
## on transparent) in place of the TS canvas. `load` reads the bake (no font file is loaded: the TS's fallback to
## monospace when Press Start 2P cannot load has no twin; a missing or broken bake logs an error and gives a blank
## font of the TS's fallback metrics, 8 x 8). `pixel_font()` loads the font on first use where the TS throws "Pixel font
## not loaded yet" (the brief: the boot and the tests need no order).
class_name PixelFont
extends RefCounted

const FONT_FAMILY: String = "PressStart2P"
## The bake: the atlas (imported by Godot: lossless, nearest, no mipmaps) and its metrics.
const ATLAS_PATH: String = "res://art-baked/font/pixel_font.png"
const METRICS_PATH: String = "res://art-baked/font/pixel_font.json"

## Advance per glyph (monospace) in px at scale 1.
var advance: float
## Glyph cell height in px at scale 1.
var cell_h: float
## Atlas image: one cell per glyph, in a single row (RGBA8, white on transparent).
var atlas: Image
var loaded: bool
## The TS module's FIRST and LAST (the ASCII cells), from the bake.
var first: int = 32
var last: int = 126
## The TS module's BORROWED (a character drawn with an ASCII glyph) and EXTRA (glyphs past the ASCII cells, in atlas
## order), from the bake.
var borrowed: Dictionary[String, String] = {}
var extra: Array[String] = []

func _init(p_atlas: Image, p_advance: float, p_cell_h: float, p_loaded: bool) -> void:
	atlas = p_atlas
	advance = p_advance
	cell_h = p_cell_h
	loaded = p_loaded

## The baked font (the TS `load` + `build`).
static func load() -> PixelFont:
	var tex: Texture2D = ResourceLoader.load(ATLAS_PATH) as Texture2D
	var text: String = FileAccess.get_file_as_string(METRICS_PATH)
	var parsed: Variant = JsJson.parse(text)
	if tex == null or not parsed is Dictionary:
		push_error("PixelFont: the baked font is missing or unreadable (%s, %s): restore godot/art-baked/font/ from git" % [ATLAS_PATH, METRICS_PATH])
		var blank: Image = Image.create_empty(8 * 96, 8, false, Image.FORMAT_RGBA8)
		return PixelFont.new(blank, 8.0, 8.0, false)
	var m: Dictionary = parsed
	var img: Image = tex.get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var font: PixelFont = PixelFont.new(img, float(m["advance"]), float(m["cellH"]), bool(m["loaded"]))
	font.first = int(m["first"])
	font.last = int(m["last"])
	var b: Dictionary = m["borrowed"]
	for ch: Variant in b:
		font.borrowed[str(ch)] = str(b[ch])
	for e: Variant in m["extra"]:
		font.extra.append(str((e as Dictionary)["ch"]))
	if img.get_width() != int(m["width"]) or img.get_height() != int(m["height"]):
		push_error("PixelFont: the atlas is %dx%d, its metrics say %dx%d: restore godot/art-baked/font/ from git" % [img.get_width(),
			img.get_height(), int(m["width"]), int(m["height"])])
	return font

## The atlas's pixels, 1 where a glyph is inked (read once, for `inked`).
var _ink: PackedByteArray = PackedByteArray()
var _ink_read: bool = false

## Whether a character's glyph inks pixel (x, y) of its cell (advance x cell_h): for drawing text into a
## software-rasterised texture (the buildings' labelled blocks, core/assets/placeholders/building_art.gd).
func inked(ch: String, x: float, y: float) -> bool:
	if x < 0 or y < 0 or x >= advance or y >= cell_h:
		return false
	var w: int = atlas.get_width()
	if not _ink_read:
		var d: PackedByteArray = atlas.get_data()
		_ink.resize(w * int(cell_h))
		for k: int in _ink.size():
			_ink[k] = 1 if d[k * 4 + 3] > 0 else 0
		_ink_read = true
	# The TS index y * w + glyphX(ch) + x of a Uint8Array: undefined (not 1) for a fractional or out-of-range one.
	var at: float = y * w + glyph_x(ch) + x
	if at != floorf(at) or at < 0 or at >= _ink.size():
		return false
	return _ink[int(at)] == 1

## The first and the last column of a character's cell with ink in them; the whole cell for a blank.
func ink_columns(ch: String) -> PackedInt32Array:
	var lo: int = -1
	var hi: int = -1
	for x: int in int(advance):
		for y: int in int(cell_h):
			if inked(ch, x, y):
				lo = x if lo < 0 else lo
				hi = x
	return PackedInt32Array([0, int(advance) - 1]) if lo < 0 else PackedInt32Array([lo, hi])

var _steps: Dictionary[String, float] = {}

## How far apart (px) the cells of two letters start, drawn at scale `s` and set close (PixelText's `snug`): as near as they go with 1 px clear
## between any inked pixel of the one and of the other, in a row or corner to corner. A blank keeps its whole cell.
func snug_step(a: String, b: String, s: float) -> float:
	var key: String = "%s%s%d" % [a, b, int(s)]
	if not _steps.has(key):
		var step: float = -1.0
		for y: int in int(cell_h):
			for x: int in int(advance):
				if not inked(a, x, y):
					continue
				for y2: int in range(y - 1, y + 2):
					for x2: int in int(advance):
						if inked(b, x2, y2):
							step = JsMath.max(step, (x + 1 - x2) * s + 1.0)
		_steps[key] = step if step > 0.0 else advance * s
	return _steps[key]

## Atlas x of a character (unknown characters map to '?').
func glyph_x(ch: String) -> float:
	var extra_at: int = extra.find(ch)
	if extra_at >= 0:
		return (last - first + 1 + extra_at) * advance
	var b: String = borrowed.get(ch, ch)
	# charCodeAt(0) of an empty string is NaN, which no comparison catches: the x is NaN.
	if b.is_empty():
		return NAN
	# charCodeAt(0): the first UTF-16 unit (a character past the BMP gives its high surrogate, which is not ASCII,
	# as its code point here is not).
	var code: int = b.unicode_at(0)
	if code < first or code > last:
		code = 63
	return (code - first) * advance

static var _current: PixelFont = null

static func load_pixel_font() -> PixelFont:
	_current = PixelFont.load()
	return _current

static func pixel_font() -> PixelFont:
	if _current == null:
		return load_pixel_font()
	return _current
