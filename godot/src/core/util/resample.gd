## Port of src/core/util/resample.ts
## Reducing a painting to the size it is drawn at (pure: godot/tests/unit/test_resample.gd, tests/resample.test.ts).
## The canvas glue that reads a texture back and makes the result a texture is core/assets/downscale.ts; the
## flying bridge's dawn sky (ui/minigames/bridgeView.ts) and the tug's painted layers
## (ui/minigames/tugView.ts) are its users.
##
## Bit-exact with the TS: only + - * / on doubles; the TS's Float32Array is a PackedFloat32Array (its stores round
## to float32 as JS's do, its reads are those float32 values as doubles), its Uint8ClampedArray a PackedByteArray
## stored through JsMath.u8_clamp (NaN 0, clamped, a tie to even). A TS RangeError is push_error with the TS message
## and an empty PackedByteArray (callers check `is_empty()`).
##
## Renamed (GDScript names): the private `spans` is `_spans`; `areaDownscale` is `area_downscale`, `cropRGBA` is
## `crop_rgba`. The image sizes and windows are ints (pixel counts; the TS callers pass integers).
class_name Resample
extends RefCounted

## A part of an image: its top-left corner and size (px).
class PixelWindow extends RefCounted:
	var x: int
	var y: int
	var w: int
	var h: int

	func _init(p_x: int = 0, p_y: int = 0, p_w: int = 0, p_h: int = 0) -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h

## For each output pixel along one axis, the source pixels under it and their weights (start[k] .. start[k + 1]).
class Spans extends RefCounted:
	var idx: PackedInt32Array
	var w: PackedFloat64Array
	var start: PackedInt32Array

	func _init(p_idx: PackedInt32Array, p_w: PackedFloat64Array, p_start: PackedInt32Array) -> void:
		idx = p_idx
		w = p_w
		start = p_start

## The source pixels under each of `d` output pixels taken from `s`: reducing, every source pixel
## the output pixel covers, weighted by how much of it it covers (the weights add up to 1);
## keeping or enlarging, the one under its middle (nearest).
## (The TS pushes into number[] and copies them with Int32Array.from / Float64Array.from: the same values appended
## here to the packed arrays; the weights are doubles.)
static func _spans(s: int, d: int) -> Spans:
	var idx: PackedInt32Array = PackedInt32Array()
	var w: PackedFloat64Array = PackedFloat64Array()
	var start: PackedInt32Array = PackedInt32Array()
	start.resize(d + 1)
	for k: int in range(d):
		start[k] = idx.size()
		if d >= s:
			idx.append(mini(s - 1, floori(((float(k) + 0.5) * float(s)) / float(d))))
			w.append(1.0)
			continue
		var a: float = (float(k) * float(s)) / float(d)
		var b: float = (float(k + 1) * float(s)) / float(d)
		var end: int = mini(s, ceili(b))
		for i: int in range(floori(a), end):
			# Math.min / Math.max of non-negative values: no NaN, no -0, so minf / maxf.
			var v: float = ((minf(b, float(i + 1)) - maxf(a, float(i))) * float(d)) / float(s)
			if v > 1e-9:
				idx.append(i)
				w.append(v)
	start[d] = idx.size()
	return Spans.new(idx, w, start)

## src[p] as the TS reads it: the byte, or undefined (NaN in a sum) outside the array (a negative index included).
static func _src_at(src: PackedByteArray, p: int) -> float:
	return float(src[p]) if p >= 0 and p < src.size() else NAN

## The `win` part (default all: null) of an RGBA image reduced from sw x sh to dw x dh by area: each
## output pixel is the exact coverage-weighted mean of the source pixels under it (separable box
## filter, alpha-weighted, so transparent colour never bleeds). Upscaling degrades to nearest.
## Only the source rows the window needs are read. Returns win.w x win.h RGBA pixels (empty, with an error logged,
## where the TS throws its RangeError).
static func area_downscale(src: PackedByteArray, sw: int, sh: int, dw: int, dh: int, win: PixelWindow = null) -> PackedByteArray:
	if win == null:
		win = PixelWindow.new(0, 0, dw, dh)
	if src.size() < sw * sh * 4:
		push_error("areaDownscale: %d bytes for %d x %d" % [src.size(), sw, sh])
		return PackedByteArray()
	if not (dw >= 1 and dh >= 1 and win.w >= 1 and win.h >= 1 and win.x >= 0 and win.y >= 0 and win.x + win.w <= dw and win.y + win.h <= dh):
		push_error("areaDownscale: window %d,%d %d x %d outside %d x %d" % [win.x, win.y, win.w, win.h, dw, dh])
		return PackedByteArray()
	var H: Spans = _spans(sw, dw)
	var V: Spans = _spans(sh, dh)
	# The spans' arrays held once (reads only; the same values the TS reads through H. and V.).
	var h_idx: PackedInt32Array = H.idx
	var h_w: PackedFloat64Array = H.w
	var h_start: PackedInt32Array = H.start
	var v_idx: PackedInt32Array = V.idx
	var v_w: PackedFloat64Array = V.w
	var v_start: PackedInt32Array = V.start
	# The source rows under the window's rows.
	var y0: int = v_idx[v_start[win.y]]
	var y1: int = v_idx[v_start[win.y + win.h] - 1] + 1
	var rows: int = y1 - y0
	# (Every source index the loop below makes lies inside `src` when both sizes are at least 1: the sizes checked
	# above. With a size of 0 or below, it may not: the TS's typed array reads undefined there, NaN in the sums, where
	# a PackedByteArray would count from its end or log an error; `_src_at` reads as the TS does.)
	var inside: bool = sw >= 1 and sh >= 1
	# Across: each needed source row reduced to the window's columns (colour premultiplied by alpha, and the alpha).
	var across: PackedFloat32Array = PackedFloat32Array()
	across.resize(win.w * rows * 4)
	for y: int in range(y0, y1):
		var srow: int = y * sw * 4
		var orow: int = (y - y0) * win.w * 4
		for x: int in range(win.w):
			var k: int = win.x + x
			var r: float = 0.0
			var g: float = 0.0
			var b: float = 0.0
			var a: float = 0.0
			for j: int in range(h_start[k], h_start[k + 1]):
				var p: int = srow + h_idx[j] * 4
				if inside:
					var wa: float = h_w[j] * src[p + 3]
					r += wa * src[p]
					g += wa * src[p + 1]
					b += wa * src[p + 2]
					a += wa
				else:
					var wa: float = h_w[j] * _src_at(src, p + 3)
					r += wa * _src_at(src, p)
					g += wa * _src_at(src, p + 1)
					b += wa * _src_at(src, p + 2)
					a += wa
			var o: int = orow + x * 4
			# Float32Array stores: rounded to float32, as JS's.
			across[o] = r
			across[o + 1] = g
			across[o + 2] = b
			across[o + 3] = a
	# Down: the window's rows from those, the colour divided by the alpha again.
	var out: PackedByteArray = PackedByteArray()
	out.resize(win.w * win.h * 4)
	out.fill(0)
	for y: int in range(win.h):
		var k: int = win.y + y
		for x: int in range(win.w):
			var r: float = 0.0
			var g: float = 0.0
			var b: float = 0.0
			var a: float = 0.0
			for j: int in range(v_start[k], v_start[k + 1]):
				var p: int = ((v_idx[j] - y0) * win.w + x) * 4
				var wv: float = v_w[j]
				r += wv * across[p]
				g += wv * across[p + 1]
				b += wv * across[p + 2]
				a += wv * across[p + 3]
			var o: int = (y * win.w + x) * 4
			# Uint8ClampedArray stores: JsMath.u8_clamp.
			if a > 0.0:
				out[o] = JsMath.u8_clamp(r / a)
				out[o + 1] = JsMath.u8_clamp(g / a)
				out[o + 2] = JsMath.u8_clamp(b / a)
			out[o + 3] = JsMath.u8_clamp(a)
	return out

## The `win` part of an RGBA image `sw` px wide, as its own win.w x win.h RGBA pixels (empty, with an error logged,
## where the TS throws its RangeError).
static func crop_rgba(src: PackedByteArray, sw: int, win: PixelWindow) -> PackedByteArray:
	# A double, as the TS's: sw = 0 gives Infinity (or NaN for no bytes), which the window check then refuses.
	var sh: float = floorf(float(src.size()) / float(sw * 4))
	if not (win.w >= 1 and win.h >= 1 and win.x >= 0 and win.y >= 0 and win.x + win.w <= sw and float(win.y + win.h) <= sh):
		push_error("cropRGBA: window %d,%d %d x %d outside %d x %s" % [win.x, win.y, win.w, win.h, sw, JsNumber.to_str(sh)])
		return PackedByteArray()
	var out: PackedByteArray = PackedByteArray()
	for y: int in range(win.h):
		var from: int = ((win.y + y) * sw + win.x) * 4
		# out.set(src.subarray(from, from + win.w * 4), y * win.w * 4): the rows come in order, each right after the
		# last, so appending them fills the same win.w * win.h * 4 bytes.
		out.append_array(src.slice(from, from + win.w * 4))
	return out
