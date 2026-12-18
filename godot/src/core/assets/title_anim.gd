## Port of src/core/assets/titleAnim.ts
class_name TitleAnim
extends RefCounted
## The title page's animated portrait of Zampanò (assets/starting-page-images/
## Zampano-Samemala-4.gif, 110 frames, about 4 s). The GIF is large (1024 x 1536 per frame), so its
## frames are decoded one after another by the browser (WebCodecs `ImageDecoder`, in Chromium and
## the Android WebView) and each is shown as soon as it is ready: decoding runs faster than the GIF
## plays, so the animation starts at once instead of after the whole file (`TitlePlayer` holds a
## frame in the rare case it catches up with the decoder). Every frame is cropped to the same box
## (the first frame's dog plus a margin, TITLE.DOG_CROP_MARGIN), scaled to the title's width with
## the browser's fast resize and given crisp edges. Where `ImageDecoder` is missing (Safari, a page
## served over plain http on the LAN) the portrait is the GIF's first frame alone.
## (Zampano-Samemala-4.gif converted to a lossless animated WebP: same 110 frames and delays, 3.0 MB instead of 7.5 MB;
## the GIF is kept beside it as the source.)
##
## Godot: Godot cannot decode the animated WebP. Its frames are committed art (made with Pillow by
## scripts/art/title_frames.py from the archived art-archive/title/Zampano-Samemala-4.webp; by scripts/godot/sync_art.py
## on every clone until the switch-over): res://art/title/frames/NNN.png, every frame cropped to the box cropBox finds (ported
## there, in Python: the first frame's dog on a PROBE_WIDTH-wide probe, alpha at least ALPHA_CUT, plus
## TITLE.DOG_CROP_MARGIN) and drawn at twice the largest width the upright title asks, round(DISPLAY.MAX_WIDTH *
## TITLE.DOG_WIDTH) = 124 (makeFrame's `fw * 2` intermediate for that width); res://art/title/frames.json, the box, the
## stored size and each frame's duration as ImageDecoder gives it (microseconds). makeFrame then draws each width's
## frames from those (`_make_frame`). A wider ask (the sideways title on a large view may ask more than 124; boot's
## call when the game starts sideways, round(game.width * TITLE.DOG_WIDTH), up to about 295) is drawn up from the
## stored frames, softer than the TS's, which samples the 908 px wide original.
## - Loading is synchronous: title_frames(width) returns the frames all made (`done`), where the TS returns at once and
##   fills them while the WebP decodes; nothing else changes what a frame shows (TitlePlayer's "hold the last decoded
##   frame" path stays: a TitleFrames filled by hand, as the test does, still plays so).
## - No "missing ImageDecoder" fallback (the first frame alone): the frames are always there. frames.json missing or a
##   frame missing is the TS's failed decode: a warning "[title anim] ...", the frames so far, done.
## - The browser's smoothed resizes (createImageBitmap's resizeQuality 'high', drawImage's imageSmoothingQuality 'high')
##   are Godot's bilinear resize of the premultiplied pixels (Image.premultiply_alpha, Image.resize with
##   INTERPOLATE_BILINEAR: each output pixel's centre sampled from the 2 x 2 source pixels around it, which is what the
##   harness's Chromium did, measured: test_title_anim.gd), and getImageData's division by the alpha is `_crisp`'s; not
##   bit-exact (Skia's arithmetic), compared with the TS's frames within a tolerance (test_title_anim.gd).
## - A frame is a Texture2D (an ImageTexture), the TS's `Texture.from(canvas)`, its anchor PIXI's default (0, 0).
##
## Renamed (GDScript names): `titleFrames` is `title_frames`; the private `makeFrame`, `decodeInto`, `canvas` are
## `_make_frame`, `_decode_into`, `_canvas_size` (it gives the canvas's size, not a canvas); TitlePlayer's private
## `index`, `time`, `f` are `_index`, `_time`, `_f`. `smooth2d` (the canvas's smoothing settings) and `cropBox` (in
## scripts/art/title_frames.py) have no GDScript twin.

## The frames of one width. A TS interface: an inner class.
class TitleFrames:
	extends RefCounted
	## Frames decoded so far, in order (filled while the GIF decodes).
	var frames: Array[Texture2D] = []
	## Seconds each decoded frame stays.
	var durations: Array[float] = []
	## Frames in the GIF (0 until known).
	var count: int = 0
	## All frames are decoded (or decoding stopped).
	var done: bool = false
	## Frame size, logical px (0 until the first frame).
	var width: float = 0.0
	var height: float = 0.0


## The TS's `TITLE_GIF_URL` (the WebP) is not shipped: the frames made of it are (art-archive/title/ keeps the WebP).
## What scripts/art/title_frames.py made of it: the frames' list, box, size and durations.
const FRAMES_JSON: String = "res://art/title/frames.json"

## Alpha at or above this becomes opaque, below it transparent (crisp edges, like the pixel art).
const ALPHA_CUT: int = 110
## The first frame is measured at this width to find the dog (by scripts/art/title_frames.py, which test_title_anim.gd checks).
const PROBE_WIDTH: int = 256

static var _cache: Dictionary[float, TitleFrames] = {}


## The portrait's frames for this width: returned at once, filled while the GIF decodes (here: all made before it
## returns).
static func title_frames(width: float) -> TitleFrames:
	var f: TitleFrames = _cache.get(width)
	if f == null:
		f = TitleFrames.new()
		_cache[width] = f
		var store: TitleFrames = f
		var err: String = _decode_into(store, width)
		if err != "":
			push_warning("[title anim] Error: %s" % err)
			store.done = true
	return f


## Plays the frames in order with the GIF's delays; until the decoding is done it never runs ahead
## of it (it holds the last decoded frame), then it loops.
class TitlePlayer:
	extends RefCounted
	var _index: int = 0
	var _time: float = 0.0
	var _f: TitleFrames

	func _init(p_f: TitleFrames) -> void:
		_f = p_f

	## Advances by `dt` seconds; returns the frame to show (null before the first one).
	func update(dt: float) -> Texture2D:
		var f: TitleFrames = _f
		if f.frames.is_empty():
			return null
		_time += dt
		for _guard: int in range(f.frames.size() + 1):
			# `f.durations[this.index] ?? 0.1`: past the durations' end the TS reads undefined.
			var d: float = f.durations[_index] if _index < f.durations.size() else 0.1
			if _time < d:
				break
			var next: int = _index + 1
			if next < f.frames.size():
				_index = next
			elif f.done:
				_index = 0
			else:
				# Waiting for the decoder: hold this frame.
				_time = d
				break
			_time -= d
		return f.frames[_index]


## The TS `canvas(w, h)` gives a canvas of max(1, round(w)) x max(1, round(h)) px: that size, per side.
static func _canvas_size(v: float) -> int:
	return int(maxf(1.0, JsMath.round(v)))


## One frame: cropped, scaled to fw x fh (via a 2x intermediate), crisp alpha. `img` is the frame title_frames.py stored:
## the crop box already drawn at twice the largest title width.
static func _make_frame(img: Image, fw: float, fh: float) -> Texture2D:
	var out_w: int = _canvas_size(fw)
	var out_h: int = _canvas_size(fh)
	var bitmap: Image = img.duplicate() as Image
	if bitmap.get_format() != Image.FORMAT_RGBA8:
		bitmap.convert(Image.FORMAT_RGBA8)
	# The canvas holds premultiplied pixels (a smoothed resize then never bleeds a transparent pixel's colour).
	bitmap.premultiply_alpha()
	# createImageBitmap(img, box.x, box.y, box.w, box.h, { resizeWidth: fw * 2, resizeHeight: fh * 2, resizeQuality:
	# 'high' }): the stored frame is the box at the largest width's 2x size; another width is drawn from it the same way
	# (resizeWidth is an unsigned long: the double truncated).
	var bw: int = int(fw * 2.0)
	var bh: int = int(fh * 2.0)
	if bw < 1 or bh < 1:
		# A zero resize makes createImageBitmap reject, and the TS's catch draws the box straight into the canvas at fw x
		# fh (a width under 0.5 px: less than one pixel covered). Not reached (the title asks 24 px at least): here an
		# untouched canvas, transparent.
		var empty: Image = Image.create_empty(out_w, out_h, false, Image.FORMAT_RGBA8)
		return ImageTexture.create_from_image(empty)
	if bitmap.get_width() != bw or bitmap.get_height() != bh:
		bitmap.resize(bw, bh, Image.INTERPOLATE_BILINEAR)
	# g.drawImage(bitmap, 0, 0, fw, fh): half the size, smoothed (bilinear at exactly 2:1 is the mean of the 2 x 2 under
	# each pixel).
	bitmap.resize(out_w, out_h, Image.INTERPOLATE_BILINEAR)
	# getImageData, the crisp alpha, putImageData.
	var data: PackedByteArray = bitmap.get_data()
	_crisp(data)
	return ImageTexture.create_from_image(Image.create_from_data(out_w, out_h, false, Image.FORMAT_RGBA8, data))


## getImageData (the colour divided by the alpha again), then `data[k] = data[k] >= ALPHA_CUT ? 255 : 0` for every
## alpha byte, then putImageData, in place, on premultiplied pixels: a pixel kept has its colour divided by its alpha
## and becomes opaque; a pixel made transparent becomes (0, 0, 0, 0), as the canvas stores it (premultiplied) and the
## TS's texture and getImageData then give it. A pixel already opaque, or already (0, 0, 0, 0) (a transparent pixel of
## premultiplied art), is left as it is.
static func _crisp(data: PackedByteArray) -> void:
	var n: int = data.size()
	var k: int = 3
	while k < n:
		var a: int = data[k]
		if a >= ALPHA_CUT:
			if a < 255:
				var inv: float = 255.0 / float(a)
				data[k - 3] = mini(255, int(float(data[k - 3]) * inv + 0.5))
				data[k - 2] = mini(255, int(float(data[k - 2]) * inv + 0.5))
				data[k - 1] = mini(255, int(float(data[k - 1]) * inv + 0.5))
				data[k] = 255
		elif a != 0:
			data[k - 3] = 0
			data[k - 2] = 0
			data[k - 1] = 0
			data[k] = 0
		k += 4


## The decoder's `decode({ frameIndex: i })`: frame i as title_frames.py stored it (null when it is missing).
static func _frame_image(entries: Array, i: int) -> Image:
	if i >= entries.size() or not entries[i] is Dictionary:
		return null
	var tex: Texture2D = Textures.try_load_texture("title/" + str((entries[i] as Dictionary).get("file", "")))
	return null if tex == null else tex.get_image()


## Makes the frames of `width` into `f`; returns "" or, where the TS's decoding rejects, the error's text (f.done is then
## set by the caller, as the TS's catch does; the TS's `finally` sets it too).
static func _decode_into(f: TitleFrames, width: float) -> String:
	if not FileAccess.file_exists(FRAMES_JSON):
		f.done = true
		return "could not load %s (committed art: restore godot/art/title/ from git, or make it with scripts/art/title_frames.py)" % FRAMES_JSON
	var meta: Variant = JsData.load(FRAMES_JSON)
	if not meta is Dictionary:
		f.done = true
		return "%s is not the frames' list" % FRAMES_JSON
	var m: Dictionary = meta
	# The track list first (selectedTrack is null until then), then the whole file.
	f.count = int(m.get("count", 0))
	var entries: Array = m.get("frames", [])
	var durations: Array = m.get("durations", [])
	var box: Variant = null
	for i: int in range(f.count):
		var image: Image = _frame_image(entries, i)
		if image == null:
			f.done = true
			return "could not decode frame %d of %s" % [i, FRAMES_JSON]
		if box == null:
			# cropBox(image, ...): the box title_frames.py found on the first frame.
			box = m.get("box")
			if not box is Dictionary:
				f.done = true
				return "%s has no crop box" % FRAMES_JSON
			f.width = width
			f.height = maxf(1.0, JsMath.round((float(box["h"]) * width) / float(box["w"])))
		var tex: Texture2D = _make_frame(image, f.width, f.height)
		# `image.duration ?? 100_000` (microseconds).
		var us: Variant = durations[i] if i < durations.size() else null
		f.durations.append(maxf(0.02, (float(us) if us != null else 100000.0) / 1e6))
		f.frames.append(tex)
	f.done = true
	return ""
