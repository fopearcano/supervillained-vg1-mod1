class_name Canvas2D
extends RefCounted
## The part of the browser's 2D canvas (an HTMLCanvasElement with its CanvasRenderingContext2D) that PixelText
## (core/render/text/pixel_text.gd) and the logo (ui/widgets/logo.gd) draw with, compositing to the byte as Chromium's
## software canvas does: `clear_rect`, `fill_rect` (fillStyle, globalAlpha), `draw_canvas` (drawImage of another canvas
## at its own size, globalAlpha), `tinted_mask` (what PixelText's tintedGlyph makes: a 1-bit mask drawn scaled with
## nearest sampling, then a source-in fillRect of a colour) and `to_image` (getImageData). Godot-only (no TS twin).
##
## Storage: 8-bit premultiplied RGBA, as Chromium's. The arithmetic was measured in the harness's Chromium (phase 02:
## probes drawing every source alpha 1..254 over destinations made by both draw kinds, read back premultiplied over
## opaque black and unpremultiplied with getImageData) and is Skia's legacy 32-bit blitters':
## - the paint's alpha byte A = floor(f32(f32(globalAlpha) * 255) + 0.5) (SkPaint::getAlpha, float32); A = 0 draws
##   nothing (SkPaint::nothingToDraw);
## - fillRect of a colour (r, g, b, a8): its premultiplied bytes at alpha A8 = floor(a8 * globalAlpha + 0.5)
##   (`_premul`: round(c * A8 / 255), SkMulDiv255Round) composited source-over as s + ((d * (256 - sA)) >> 8)
##   (SkPMSrcOver);
## - drawImage at A = 255: SkPMSrcOver per pixel (a source pixel that is opaque or clear is copied or skipped: done
##   natively with Image.blit_rect_mask); at A < 255: SkBlendARGB32, (s * (A + 1) + d * inv) >> 8 per channel with
##   inv = SkAlphaMulInv256(sA, A + 1);
## - getImageData: a = 0 gives 0, 0, 0, 0; other pixels are unpremultiplied in float32 as Skia's raster pipeline does
##   (c / 255 and a / 255 as products with f32(1 / 255), times f32(1 / a), clamped to 1, times 255, rounded half to
##   even): `_unpremul_row`.
## Exact for every case measured (fillRect over fillRect and drawImage of opaque pixels over both, every alpha 1..254
## over destinations of every alpha, every premultiplied value through getImageData) and for every pixel of the
## PixelText and logo references (godot/tests/unit/test_pixel_text.gd, test_logo.gd). A partly transparent source
## pixel drawn with drawImage follows Skia's formulas above but was not measured (the glyphs are opaque or clear).
##
## Not covered (neither the text nor the logo does it): fractional rectangles and positions (Chromium antialiases them;
## here an edge or a position is snapped to the nearest pixel, a half up), composite operations other than
## source-over (tinted_mask's source-in aside), colours other than #rgb, #rgba, #rrggbb and #rrggbbaa (a fillStyle the
## canvas cannot parse is ignored, as the canvas does), transforms, paths and text.
##
## Two stores kept in step lazily: an Image (for the native copy of opaque glyphs) and a PackedByteArray (for the
## per-pixel blends): `_where` says which holds the current pixels.

## Width and height in pixels (set with set_size, as the canvas's width and height attributes).
var width: int = 0
var height: int = 0
## The context's globalAlpha: a value outside [0, 1] or not finite is ignored, as the canvas does.
var global_alpha: float = 1.0:
	set(v):
		if is_finite(v) and v >= 0.0 and v <= 1.0:
			global_alpha = v
## The context's fillStyle (a CSS colour string): one the canvas cannot parse is ignored.
var fill_style: String = "#000000":
	set(v):
		var c: PackedInt32Array = Canvas2D.parse_color(v)
		if not c.is_empty():
			fill_style = v
			_fill = c

var _fill: PackedInt32Array = PackedInt32Array([0, 0, 0, 255])
var _img: Image = null
var _bytes: PackedByteArray = PackedByteArray()
## Which store is current: 0 both, 1 the image, 2 the bytes.
var _where: int = 0
## Whether a pixel may be partly transparent (alpha other than 0 and 255): to_image unpremultiplies only then, and a
## draw of this canvas takes the per-pixel path.
var _partial: bool = false

func _init(w: int = 300, h: int = 150) -> void:
	set_size(w, h)

## canvas.width = w; canvas.height = h: the pixels cleared to transparent black and the context's state reset.
func set_size(w: int, h: int) -> void:
	width = maxi(0, w)
	height = maxi(0, h)
	global_alpha = 1.0
	fill_style = "#000000"
	_bytes = PackedByteArray()
	_bytes.resize(width * height * 4)
	_img = null
	_where = 2
	_partial = false

## clearRect: the rectangle back to transparent black.
func clear_rect(x: float, y: float, w: float, h: float) -> void:
	var r: Rect2i = _clip(x, y, w, h)
	if r.size.x <= 0 or r.size.y <= 0:
		return
	if r.position == Vector2i.ZERO and r.size == Vector2i(width, height):
		_bytes = PackedByteArray()
		_bytes.resize(width * height * 4)
		_where = 2
		_partial = false
		return
	_need_bytes()
	var d: PackedByteArray = _take_bytes()
	for yy: int in range(r.position.y, r.end.y):
		var at: int = (yy * width + r.position.x) * 4
		for k: int in r.size.x * 4:
			d[at + k] = 0
	_bytes = d
	_where = 2

## fillRect with fill_style at global_alpha.
func fill_rect(x: float, y: float, w: float, h: float) -> void:
	var a8: int = Canvas2D.alpha_byte(global_alpha * _fill[3] / 255.0)
	if a8 == 0:
		return
	var r: Rect2i = _clip(x, y, w, h)
	if r.size.x <= 0 or r.size.y <= 0:
		return
	var p: PackedInt32Array = PackedInt32Array([_premul(_fill[0], a8), _premul(_fill[1], a8), _premul(_fill[2], a8), a8])
	var keep: int = 256 - a8
	_need_bytes()
	var d: PackedByteArray = _take_bytes()
	for yy: int in range(r.position.y, r.end.y):
		var at: int = (yy * width + r.position.x) * 4
		for xx: int in r.size.x:
			if a8 == 255:
				d[at] = p[0]
				d[at + 1] = p[1]
				d[at + 2] = p[2]
				d[at + 3] = 255
			else:
				d[at] = p[0] + ((d[at] * keep) >> 8)
				d[at + 1] = p[1] + ((d[at + 1] * keep) >> 8)
				d[at + 2] = p[2] + ((d[at + 2] * keep) >> 8)
				d[at + 3] = a8 + ((d[at + 3] * keep) >> 8)
			at += 4
	_bytes = d
	_where = 2
	if a8 < 255:
		_partial = true

## drawImage(src, dx, dy): another canvas at its own size, at global_alpha, source-over.
func draw_canvas(src: Canvas2D, dx: float, dy: float) -> void:
	var a: int = Canvas2D.alpha_byte(global_alpha)
	if a == 0 or src.width == 0 or src.height == 0 or width == 0 or height == 0:
		return
	var x0: int = Canvas2D._snap(dx)
	var y0: int = Canvas2D._snap(dy)
	var sx0: int = maxi(0, -x0)
	var sy0: int = maxi(0, -y0)
	var sx1: int = mini(src.width, width - x0)
	var sy1: int = mini(src.height, height - y0)
	if sx0 >= sx1 or sy0 >= sy1:
		return
	if a == 255 and not src._partial:
		# Opaque pixels are copied, clear ones leave the destination: s + ((d * (256 - sA)) >> 8) with sA 255 or 0.
		_need_image()
		var simg: Image = src._image_now()
		_img.blit_rect_mask(simg, simg, Rect2i(sx0, sy0, sx1 - sx0, sy1 - sy0), Vector2i(x0 + sx0, y0 + sy0))
		_where = 1
		return
	var s: PackedByteArray = src._bytes_now()
	_need_bytes()
	var d: PackedByteArray = _take_bytes()
	var scale: int = a + 1
	for yy: int in range(sy0, sy1):
		var si: int = (yy * src.width + sx0) * 4
		var di: int = ((y0 + yy) * width + x0 + sx0) * 4
		for xx: int in sx1 - sx0:
			var sa: int = s[si + 3]
			if sa != 0:
				if a == 255:
					var keep: int = 256 - sa
					d[di] = s[si] + ((d[di] * keep) >> 8)
					d[di + 1] = s[si + 1] + ((d[di + 1] * keep) >> 8)
					d[di + 2] = s[si + 2] + ((d[di + 2] * keep) >> 8)
					d[di + 3] = sa + ((d[di + 3] * keep) >> 8)
				else:
					var prod: int = 0xFFFF - sa * scale
					var inv: int = (prod + (prod >> 8)) >> 8
					d[di] = (s[si] * scale + d[di] * inv) >> 8
					d[di + 1] = (s[si + 1] * scale + d[di + 1] * inv) >> 8
					d[di + 2] = (s[si + 2] * scale + d[di + 2] * inv) >> 8
					d[di + 3] = (sa * scale + d[di + 3] * inv) >> 8
			si += 4
			di += 4
	_bytes = d
	_where = 2
	if a < 255 or src._partial:
		_partial = true

## What `drawImage(mask, sx, sy, sw, sh, 0, 0, sw * scale, sh * scale)` with image smoothing off and then
## `globalCompositeOperation = 'source-in'; fillStyle = color; fillRect(...)` leave on a fresh canvas of
## sw * scale x sh * scale (PixelText's tintedGlyph): the colour where the mask is inked. `mask` is RGBA8, not
## premultiplied (the font's atlas: white, alpha 0 or 255; a partial alpha is scaled as Skia's lowp source-in does,
## (c * a + 255) >> 8, which no measured case covers).
static func tinted_mask(mask: Image, sx: float, sy: float, sw: float, sh: float, scale: float, color: String) -> Canvas2D:
	var w: int = int(sw * scale)
	var h: int = int(sh * scale)
	var c: Canvas2D = Canvas2D.new(w, h)
	c.fill_style = color
	var p: PackedInt32Array = PackedInt32Array([_premul(c._fill[0], c._fill[3]), _premul(c._fill[1], c._fill[3]),
		_premul(c._fill[2], c._fill[3]), c._fill[3]])
	var m: PackedByteArray = mask.get_data()
	var mw: int = mask.get_width()
	var mh: int = mask.get_height()
	var d: PackedByteArray = c._take_bytes()
	var partial: bool = p[3] != 255
	for y: int in h:
		var my: int = floori(sy + (y + 0.5) * sh / h)
		for x: int in w:
			var mx: int = floori(sx + (x + 0.5) * sw / w)
			if mx < 0 or my < 0 or mx >= mw or my >= mh:
				continue
			var ma: int = m[(my * mw + mx) * 4 + 3]
			if ma == 0:
				continue
			var at: int = (y * w + x) * 4
			if ma == 255:
				d[at] = p[0]
				d[at + 1] = p[1]
				d[at + 2] = p[2]
				d[at + 3] = p[3]
			else:
				partial = true
				for k: int in 4:
					d[at + k] = (p[k] * ma + 255) >> 8
	c._bytes = d
	c._where = 2
	c._partial = partial
	return c

## getImageData(0, 0, width, height) as an Image (RGBA8, not premultiplied); an empty Image for a 0-sized canvas.
func to_image() -> Image:
	if width == 0 or height == 0:
		return Image.new()
	if not _partial:
		return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, _bytes_now())
	var d: PackedByteArray = _bytes_now().duplicate()
	for at: int in range(0, d.size(), 4):
		var a: int = d[at + 3]
		if a == 255:
			continue
		if a == 0:
			d[at] = 0
			d[at + 1] = 0
			d[at + 2] = 0
			continue
		if _unpremul_done.is_empty() or _unpremul_done[a] == 0:
			Canvas2D._unpremul_row(a)
		var row: int = a * 256
		d[at] = _unpremul[row + d[at]]
		d[at + 1] = _unpremul[row + d[at + 1]]
		d[at + 2] = _unpremul[row + d[at + 2]]
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, d)

## A CSS colour as [r, g, b, a] bytes ('#rgb', '#rgba', '#rrggbb', '#rrggbbaa', any case); empty when it is not one.
static func parse_color(css: String) -> PackedInt32Array:
	var s: String = css.strip_edges()
	if not s.begins_with("#"):
		return PackedInt32Array()
	var h: String = s.substr(1)
	if not (h.length() in [3, 4, 6, 8]):
		return PackedInt32Array()
	for k: int in h.length():
		if not "0123456789abcdefABCDEF".contains(h[k]):
			return PackedInt32Array()
	var out: PackedInt32Array = PackedInt32Array()
	if h.length() <= 4:
		for k: int in h.length():
			out.append(h.substr(k, 1).hex_to_int() * 17)
	else:
		for k: int in range(0, h.length(), 2):
			out.append(h.substr(k, 2).hex_to_int())
	if out.size() == 3:
		out.append(255)
	return out

## The paint's alpha byte for an alpha in [0, 1]: Skia's float32 floor(a * 255 + 0.5).
static func alpha_byte(alpha: float) -> int:
	var x: float = JsMath.fround(JsMath.fround(JsMath.fround(alpha) * 255.0) + 0.5)
	return clampi(floori(x), 0, 255)

## SkMulDiv255Round(c, a): round(c * a / 255) in integers.
static func _premul(c: int, a: int) -> int:
	var prod: int = c * a + 128
	return (prod + (prod >> 8)) >> 8

static func _snap(v: float) -> int:
	return floori(v + 0.5)

## The canvas's pixels a rectangle covers, clipped (edges snapped to whole pixels; a negative size counts back).
func _clip(x: float, y: float, w: float, h: float) -> Rect2i:
	if not (is_finite(x) and is_finite(y) and is_finite(w) and is_finite(h)):
		return Rect2i()
	var x0: int = Canvas2D._snap(minf(x, x + w))
	var x1: int = Canvas2D._snap(maxf(x, x + w))
	var y0: int = Canvas2D._snap(minf(y, y + h))
	var y1: int = Canvas2D._snap(maxf(y, y + h))
	x0 = clampi(x0, 0, width)
	x1 = clampi(x1, 0, width)
	y0 = clampi(y0, 0, height)
	y1 = clampi(y1, 0, height)
	return Rect2i(x0, y0, x1 - x0, y1 - y0)

func _need_bytes() -> void:
	if _where == 1:
		_bytes = _img.get_data()
		_where = 0

func _need_image() -> void:
	if _where == 2:
		if _img == null:
			_img = Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, _bytes)
		else:
			_img.set_data(width, height, false, Image.FORMAT_RGBA8, _bytes)
		_where = 0

## The bytes, current (for reading).
func _bytes_now() -> PackedByteArray:
	_need_bytes()
	return _bytes

## The image, current (for reading).
func _image_now() -> Image:
	_need_image()
	return _img

## The byte store taken out of the member so that writes to it do not copy it (one reference); put it back after.
func _take_bytes() -> PackedByteArray:
	var d: PackedByteArray = _bytes
	_bytes = PackedByteArray()
	return d

## Unpremultiplied bytes by alpha row: _unpremul[a * 256 + c], a row computed on first use.
static var _unpremul: PackedByteArray = PackedByteArray()
static var _unpremul_done: PackedByteArray = PackedByteArray()

static func _unpremul_row(a: int) -> void:
	if _unpremul.is_empty():
		_unpremul.resize(256 * 256)
		_unpremul_done.resize(256)
	var inv255: float = JsMath.fround(1.0 / 255.0)
	var scale: float = JsMath.fround(1.0 / JsMath.fround(a * inv255))
	for c: int in 256:
		var v: float = minf(JsMath.fround(JsMath.fround(c * inv255) * scale), 1.0)
		var x: float = JsMath.fround(v * 255.0)
		# Round half to even (the raster pipeline's float-to-int).
		var r: float = floorf(x)
		var frac: float = x - r
		if frac > 0.5 or (frac == 0.5 and fmod(r, 2.0) == 1.0):
			r += 1.0
		_unpremul[a * 256 + c] = int(r)
	_unpremul_done[a] = 1
