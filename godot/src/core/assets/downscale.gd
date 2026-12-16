## Port of src/core/assets/downscale.ts
## A painting drawn smaller than it was delivered, reduced on the CPU to exactly the size it is
## drawn at and drawn 1:1 (the GPU's nearest sampling, with no mipmaps, would pick one pixel of
## every few and speckle it). The pure reduction is core/util/resample.gd; the flying bridge's dawn
## sky (ui/minigames/bridge_view.gd) is its user.
##
## Godot: a texture is a `Textures.Tex` (the TS PIXI Texture). `read_pixels` reads its whole image (the TS's
## `tex.source`, not its frame) from the loaded texture: the PNG's own straight RGBA (the TS draws it on a 2D canvas,
## which keeps premultiplied pixels and gives a translucent pixel back within a rounding step); null where the image
## cannot be read (the TS's "no 2D context"). `reduced_texture` makes the reduction an ImageTexture (nearest sampling is
## the project's default filter), as a Tex anchored at its top-left as PIXI's `new Texture` is; null where
## Resample.area_downscale refuses its window (it logs the TS's RangeError, which the TS throws from here).
## Renamed (GDScript names): `readPixels`, `reducedTexture` are `read_pixels`, `reduced_texture`.
class_name Downscale
extends RefCounted

## An image's RGBA pixels, row by row.
class Pixels extends RefCounted:
	var data: PackedByteArray
	var width: int
	var height: int

	func _init(p_data: PackedByteArray, p_width: int, p_height: int) -> void:
		data = p_data
		width = p_width
		height = p_height


## A loaded texture's whole image read back once; null where it cannot be read.
static func read_pixels(tex: Textures.Tex) -> Pixels:
	var source: Texture2D = tex.region.texture
	if source == null:
		return null
	var image: Image = source.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		image.decompress()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return Pixels.new(image.get_data(), image.get_width(), image.get_height())


## Resample.area_downscale's window (the image reduced to dw x dh, the part `win` of it) as a nearest-sampled
## texture to draw 1:1: an ImageTexture of its own (freed with its last reference). null where the window is refused.
static func reduced_texture(p: Pixels, dw: int, dh: int, win: Resample.PixelWindow) -> Textures.Tex:
	var data: PackedByteArray = Resample.area_downscale(p.data, p.width, p.height, dw, dh, win)
	if data.size() != win.w * win.h * 4 or data.is_empty():
		return null
	var img: Image = Image.create_from_data(win.w, win.h, false, Image.FORMAT_RGBA8, data)
	return Textures.Tex.new(Textures.Region.whole(ImageTexture.create_from_image(img)), 0.0, 0.0)
