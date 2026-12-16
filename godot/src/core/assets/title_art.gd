## Port of src/core/assets/titleArt.ts
class_name TitleArt
extends RefCounted
## Art from assets/starting-page-images: the "You've been supervillained" logo shown at the end of
## every level (SupervillainedScene). The source PNG is large; it is scaled down here to the exact
## size needed on this screen (the game draws at a low logical resolution), so a replaced file
## needs no other step. (The title's animated portrait is core/assets/title_anim.gd.)
##
## Godot: this class is also the TS interface `TitleArt` (its one member, `logo`). The logo is the PNG sync_art.py copies
## to res://art/title/, loaded as Godot imported it (a Texture2D: get_width()/get_height() are the TS's
## naturalWidth/naturalHeight, resource_path its src). Loading is synchronous: load_title_art() returns the TitleArt, or
## null when the file is missing (with the TS's warning), where the TS returns a Promise of it.
## The canvas's smoothed drawImage (imageSmoothingQuality 'high') is Godot's bilinear resize of the premultiplied
## pixels (Image.premultiply_alpha, Image.resize with INTERPOLATE_BILINEAR: what the harness's Chromium did, measured),
## and getImageData's division by the alpha is `_crisp`'s; not bit-exact (Skia's arithmetic), compared with the TS's
## logo within a tolerance (test_title_anim.gd).
##
## Renamed (GDScript names): `loadTitleArt` is `load_title_art`, `titleTexture` is `title_texture`; the private
## `loading`, `cache`, `loadImage` are `_loading` (with `_loading_set`: the TS's `??=` found it set), `_cache`,
## `_load_image`.

## The logo.
var logo: Texture2D


func _init(p_logo: Texture2D) -> void:
	logo = p_logo


## The TS's `logoUrl` (assets/starting-page-images/Youve_Been_Supervillained_Logo.png): its copy in godot/art/.
const LOGO_URL: String = "res://art/title/Youve_Been_Supervillained_Logo.png"

## Alpha at or above this becomes opaque, below it transparent (the TS writes 110 in the loop).
const _ALPHA_CUT: int = 110

static var _loading: TitleArt = null
static var _loading_set: bool = false


## The TS loadImage(url): the image, or null where the TS's promise rejects (`could not load <url>`).
static func _load_image(url: String) -> Texture2D:
	return Textures.try_load_texture(url)


## Loads the image once (null if it is missing: the level end then goes straight on).
static func load_title_art() -> TitleArt:
	if not _loading_set:
		_loading_set = true
		var img: Texture2D = _load_image(LOGO_URL)
		if img == null:
			push_warning("[title art] Error: could not load %s" % LOGO_URL)
			_loading = null
		else:
			_loading = TitleArt.new(img)
	return _loading


static var _cache: Dictionary[String, Texture2D] = {}


## The image scaled to `width` logical px: halved step by step (smooth, sharp result), then the
## edge made crisp (alpha 0 or 255) so it sits with the pixel art.
static func title_texture(img: Texture2D, width: float) -> Texture2D:
	var key: String = "%s@%s" % [img.resource_path, JsNumber.to_str(width)]
	var hit: Texture2D = _cache.get(key)
	if hit != null:
		return hit
	# `src`: the image drawn so far (the canvas pipeline's premultiplied pixels).
	var src: Image = img.get_image().duplicate() as Image
	if src.get_format() != Image.FORMAT_RGBA8:
		src.convert(Image.FORMAT_RGBA8)
	src.premultiply_alpha()
	var sw: float = float(img.get_width())
	var sh: float = float(img.get_height())
	var height: float = maxf(1.0, JsMath.round((sh * width) / sw))
	while sw / 2.0 >= width:
		# A canvas of round(sw / 2) x round(sh / 2) and drawImage(src, 0, 0, c.width, c.height), smoothed.
		var cw: float = JsMath.round(sw / 2.0)
		var ch: float = JsMath.round(sh / 2.0)
		src.resize(int(cw), int(ch), Image.INTERPOLATE_BILINEAR)
		sw = cw
		sh = ch
	# The out canvas (width x height: a canvas's size is an unsigned long, the double truncated) and drawImage(src, 0,
	# 0, width, height), smoothed.
	var out_w: int = int(width)
	var out_h: int = int(height)
	src.resize(out_w, out_h, Image.INTERPOLATE_BILINEAR)
	var data: PackedByteArray = src.get_data()
	_crisp(data)
	var tex: Texture2D = ImageTexture.create_from_image(Image.create_from_data(out_w, out_h, false, Image.FORMAT_RGBA8, data))
	_cache[key] = tex
	return tex


## getImageData (the colour divided by the alpha again), then `data[k] = data[k] >= 110 ? 255 : 0` for every alpha
## byte, then putImageData, in place, on premultiplied pixels: a pixel kept has its colour divided by its alpha and
## becomes opaque; a pixel made transparent becomes (0, 0, 0, 0), as the canvas stores it (premultiplied) and the TS's
## texture and getImageData then give it. A pixel already opaque, or already (0, 0, 0, 0) (a transparent pixel of
## premultiplied art), is left as it is.
static func _crisp(data: PackedByteArray) -> void:
	var n: int = data.size()
	var k: int = 3
	while k < n:
		var a: int = data[k]
		if a >= _ALPHA_CUT:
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
