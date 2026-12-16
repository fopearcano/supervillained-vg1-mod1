## Port of src/core/assets/pixelBuffer.ts
## Tiny software rasterizer used to generate the placeholder pixel art at runtime.
## Works on a Uint32Array view of an ImageData (ABGR little-endian), so it is fast even on phones.
##
## Godot: in the port it draws only the labelled building block (core/assets/placeholders/building_art.gd); the other
## placeholders are baked PNGs (godot/art-baked/, DECISIONS.md "Art from ChatGPT, maps by Claude"). `data` is a
## PackedInt32Array holding each of the TS's Uint32Array words as the int32 with the same 32 bits (Godot has no
## unsigned packed array), so `data.to_byte_array()` is the ImageData's RGBA bytes (little-endian, as every platform
## Godot runs on). A store is ToUint32 of the value (`_word`); a read (`get_px`, and `data` read here) gives the word
## unsigned again, in [0, 2^32), as the TS's Uint32Array does. A Color (core/util/color.gd's int, what `rgba` gives)
## comes in as a float parameter: any number the TS may store (NaN, -1, 1.5, 2^32 + 5) is ToUint32'd as the TS's store.
## `x |= 0` is JsMath.i32 (ToInt32), with the common case, a number in the int32 range, done inline (`_i32`: the same
## result, without the call: the block is drawn pixel by pixel at run time).
##
## Renamed (GDScript names): `set` and `get` are `set_px` and `get_px` (Object's own `set` and `get`), `setIfOpaque`
## is `set_if_opaque`, `flippedX` is `flipped_x`; `toCanvas` is `to_image` (an RGBA8 Image of the same bytes, for an
## ImageTexture: the TS puts them in a canvas, whose premultiplied store could change a translucent pixel's colour; the
## block has none; a buffer 0 wide or 0 high throws in the TS, createImageData's IndexSizeError: here it logs that error
## and gives null, rule 6). `w` and `h` are ints (the TS's Uint32Array length needs whole numbers).
class_name PixelBuffer
extends RefCounted

const _M32: int = 0xFFFFFFFF

var w: int
var h: int
var data: PackedInt32Array

func _init(p_w: int, p_h: int) -> void:
	w = p_w
	h = p_h
	data = PackedInt32Array()
	data.resize(p_w * p_h)

## The TS `set(x, y, c)`.
func set_px(x: float, y: float, c: float) -> void:
	var xi: int = _i32(x)
	var yi: int = _i32(y)
	if xi < 0 or yi < 0 or xi >= w or yi >= h:
		return
	data[yi * w + xi] = _word(c)

## The TS `get(x, y)`: the word at (x, y), unsigned; 0 outside. A fractional position reads `data[<fraction>]`, which
## is undefined in the TS: 0 here, as every caller reads undefined (alphaOf of it is 0).
func get_px(x: float, y: float) -> int:
	if x < 0 or y < 0 or x >= w or y >= h:
		return 0
	var at: float = y * w + x
	if at != floorf(at) or at >= data.size():
		return 0
	return data[int(at)] & _M32

## Sets only where the destination is already opaque (paint "inside" a shape).
func set_if_opaque(x: float, y: float, c: float) -> void:
	if ColorUtil.alpha_of(get_px(_i32(x), _i32(y))) > 0:
		set_px(x, y, c)

func rect(x: float, y: float, rw: float, rh: float, c: float) -> void:
	var j: float = 0.0
	while j < rh:
		var i: float = 0.0
		while i < rw:
			set_px(x + i, y + j, c)
			i += 1
		j += 1

## Filled circle sampled at pixel centers; (cx, cy) may be fractional.
func disc(cx: float, cy: float, r: float, c: float) -> void:
	ellipse(cx, cy, r, r, c)

func ellipse(cx: float, cy: float, rx: float, ry: float, c: float) -> void:
	var x0: float = floorf(cx - rx - 1)
	var x1: float = ceilf(cx + rx + 1)
	var y0: float = floorf(cy - ry - 1)
	var y1: float = ceilf(cy + ry + 1)
	var y: float = y0
	while y <= y1:
		var x: float = x0
		while x <= x1:
			var dx: float = (x + 0.5 - cx) / rx
			var dy: float = (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1:
				set_px(x, y, c)
			x += 1
		y += 1

func line(fx0: float, fy0: float, fx1: float, fy1: float, c: float) -> void:
	var x0: int = _i32(fx0)
	var y0: int = _i32(fy0)
	var x1: int = _i32(fx1)
	var y1: int = _i32(fy1)
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		set_px(x0, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy

## Adds a 1px outline around opaque pixels (4-neighborhood, or 8 with `diagonal`).
func outline(c: float, diagonal: bool = false) -> void:
	var src: PackedInt32Array = data.duplicate()
	var word: int = _word(c)
	for y: int in h:
		for x: int in w:
			if _opaque(src, x, y):
				continue
			var n: bool = _opaque(src, x + 1, y) or _opaque(src, x - 1, y) or _opaque(src, x, y + 1) or _opaque(src, x, y - 1)
			if not n and diagonal:
				n = (_opaque(src, x + 1, y + 1) or _opaque(src, x - 1, y - 1) or _opaque(src, x + 1, y - 1)
					or _opaque(src, x - 1, y + 1))
			if n:
				data[y * w + x] = word

## outline's `opaque(x, y)` over its copy of the pixels.
func _opaque(src: PackedInt32Array, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and ColorUtil.alpha_of(src[y * w + x] & _M32) > 0

## Copies another buffer on top (opaque pixels only), optionally mirrored horizontally.
func blit(src: PixelBuffer, dx: float, dy: float, flip_x: bool = false) -> void:
	for y: int in src.h:
		for x: int in src.w:
			var c: int = src.data[y * src.w + (src.w - 1 - x if flip_x else x)] & _M32
			if ColorUtil.alpha_of(c) > 0:
				set_px(dx + x, dy + y, c)

func flipped_x() -> PixelBuffer:
	var out: PixelBuffer = PixelBuffer.new(w, h)
	out.blit(self, 0, 0, true)
	return out

## Replaces every opaque pixel's color, keeping alpha (used for tinted silhouettes).
func silhouette(c: float) -> PixelBuffer:
	var out: PixelBuffer = PixelBuffer.new(w, h)
	var word: int = _word(c)
	for k: int in data.size():
		if ColorUtil.alpha_of(data[k] & _M32) > 0:
			out.data[k] = word
	return out

## The TS `toCanvas()`: the pixels as an RGBA8 Image. A buffer with no pixel (0 wide or 0 high) throws in the TS
## (`createImageData(0, h)`: Chromium's IndexSizeError, its message here): it logs that error and gives null (rule 6).
func to_image() -> Image:
	if w <= 0 or h <= 0:
		push_error(("Failed to execute 'createImageData' on 'CanvasRenderingContext2D': "
			+ "The source %s is zero or not a number.") % ("width" if w <= 0 else "height"))
		return null
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data.to_byte_array())

## `x |= 0`: JsMath.i32 (ToInt32), done inline for a number in the int32 range (int() truncates toward zero, as
## ToInt32 does there; NaN fails both comparisons and goes to JsMath.i32, which gives 0).
static func _i32(x: float) -> int:
	if x > -2147483649.0 and x < 2147483648.0:
		return int(x)
	return JsMath.i32(x)

## A store into the Uint32Array (ToUint32 of c), as the int32 with the same bits (the PackedInt32Array's word).
static func _word(c: float) -> int:
	if c >= 0.0 and c < 4294967296.0 and c == floorf(c):
		var u: int = int(c)
		return u - 0x100000000 if u >= 0x80000000 else u
	return JsMath.i32(c)
