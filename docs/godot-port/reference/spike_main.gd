extends Node2D
## Spike scene: an isometric patch of grass from the Green Zone atlas, a tree and a house,
## Zampano and Jack (first frame of their 40x40 sheets), a flash shader on Jack, a pixel-font
## label. User args after `--`: `shot=<path>` saves a screenshot after 10 frames and quits.

const ATLAS := preload("res://art/ch01_greenzone.png")
const FONT := preload("res://fonts/PressStart2P.woff2")
const FLASH := preload("res://shaders/flash.gdshader")
const GRASS := [Rect2(273, 423, 32, 16), Rect2(307, 423, 32, 16), Rect2(341, 423, 32, 16), Rect2(375, 423, 32, 16)]

var _frames := 0
var _shot := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.substr(5)
	var origin := Vector2(108, 120)
	for gy in 7:
		for gx in 7:
			var t := Sprite2D.new()
			var at := AtlasTexture.new()
			at.atlas = ATLAS
			at.region = GRASS[(gx * 7 + gy * 3) % 4]
			t.texture = at
			t.centered = false
			t.position = origin + IsoMath.grid_to_screen(gx, gy) - Vector2(16, 0)
			add_child(t)
	var things := Node2D.new()
	things.y_sort_enabled = true
	add_child(things)
	_add_frame(things, ATLAS, Rect2(215, 1, 40, 60), Vector2(20, 56), origin + IsoMath.grid_to_screen(1.5, 1.5))
	_add_frame(things, ATLAS, Rect2(341, 1, 40, 58), Vector2(20, 48), origin + IsoMath.grid_to_screen(5.5, 1.5))
	_add_frame(things, load("res://art/zampano.png"), Rect2(0, 0, 40, 40), Vector2(20, 36), origin + IsoMath.grid_to_screen(3.5, 3.5))
	var jack := _add_frame(things, load("res://art/jack.png"), Rect2(0, 0, 40, 40), Vector2(20, 36), origin + IsoMath.grid_to_screen(4.5, 5.5))
	var mat := ShaderMaterial.new()
	mat.shader = FLASH
	jack.material = mat
	var font: FontFile = FONT
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var label := Label.new()
	label.text = "SUPERVILLAINED\nGODOT 4.8 SPIKE"
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color("ffd84a"))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.position = Vector2(8, 8)
	add_child(label)
	var info := Label.new()
	info.text = "%s %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_current_rendering_method()]
	info.add_theme_font_override("font", font)
	info.add_theme_font_size_override("font_size", 8)
	info.position = Vector2(8, 360)
	add_child(info)

func _add_frame(parent: Node2D, tex: Texture2D, region: Rect2, anchor: Vector2, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.region_enabled = true
	s.region_rect = region
	s.centered = false
	s.offset = -anchor
	s.position = at
	parent.add_child(s)
	return s

func _process(_delta: float) -> void:
	_frames += 1
	if _shot != "" and _frames == 10:
		if DisplayServer.get_name() == "headless":
			# The dummy renderer never draws: frame_post_draw never comes, the texture is empty.
			var none := get_viewport().get_texture().get_image()
			printerr("headless: no screenshot (image: %s)" % [none])
			get_tree().quit(3)
			return
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png(_shot)
		print("screenshot %s %dx%d err=%d" % [_shot, img.get_width(), img.get_height(), err])
		get_tree().quit(0 if err == OK else 1)
