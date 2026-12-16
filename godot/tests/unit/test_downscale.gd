## New, no TS twin (the TS has no test of src/core/assets/downscale.ts; its pure half, resample.ts, is
## tests/unit/test_resample.gd's): Downscale (godot/src/core/assets/downscale.gd) reads a loaded texture's whole image
## and makes Resample.area_downscale's window a texture to draw 1:1.
extends TestCase

func _icon() -> Textures.Tex:
	var t: Texture2D = Textures.try_load_texture(Manifest.RUN_ICON)
	check(t != null, Manifest.RUN_ICON)
	# A frame of it: read_pixels reads the whole image (the TS's `tex.source`), not the frame.
	return Textures.sub_texture(t, 1, 1, 2, 2, 0, 0)

func test_read_pixels_gives_the_whole_image_as_its_file_holds_it() -> void:
	var p: Downscale.Pixels = Downscale.read_pixels(_icon())
	var file: Image = PngPixels.decode(Manifest.RUN_ICON)
	check_eq([p.width, p.height], [file.get_width(), file.get_height()])
	check(p.data == file.get_data(), "the file's RGBA")

func test_reduced_texture_is_the_area_downscale_window_drawn_1_to_1() -> void:
	var p: Downscale.Pixels = Downscale.read_pixels(_icon())
	var dw: int = maxi(1, floori(float(p.width) / 3.0))
	var dh: int = maxi(1, floori(float(p.height) / 3.0))
	var win: Resample.PixelWindow = Resample.PixelWindow.new(0, 0, dw, dh)
	var tex: Textures.Tex = Downscale.reduced_texture(p, dw, dh, win)
	check(tex != null, "made")
	check_eq([tex.width(), tex.height(), tex.anchor_x, tex.anchor_y], [float(dw), float(dh), 0.0, 0.0])
	check(tex.region.image().get_data() == Resample.area_downscale(p.data, p.width, p.height, dw, dh, win), "its pixels")
	# A part of it.
	if dw >= 2:
		var part: Resample.PixelWindow = Resample.PixelWindow.new(1, 0, dw - 1, dh)
		var piece: Textures.Tex = Downscale.reduced_texture(p, dw, dh, part)
		check(piece.region.image().get_data() == Resample.area_downscale(p.data, p.width, p.height, dw, dh, part), "a window")

func test_a_window_outside_the_reduced_image_is_refused() -> void:
	var p: Downscale.Pixels = Downscale.read_pixels(_icon())
	expect_errors(1, func() -> void:
		check(Downscale.reduced_texture(p, 4, 4, Resample.PixelWindow.new(2, 2, 4, 4)) == null, "refused"))
