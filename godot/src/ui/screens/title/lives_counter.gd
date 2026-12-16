## Port of src/ui/screens/title/livesCounter.ts
## The lives counter right of INSERT BRAIN (tap, or LEFT/RIGHT): more lives, less speed. A box with
## the lives, then the dog's face. It stays at (0, 0); TitleScene places it next to INSERT BRAIN.
##
## Godot: the Graphics is an SvGraphics, the text a PixelText, the face a Sprite2D (PIXI's `new Sprite(texture)`: the
## texture drawn at minus its anchor; its width and height are the texture's, as PIXI's at scale 1). The tap rectangle
## is a Depth.Rect. Renamed (GDScript names): `tapRect`, `setLives`, `boxWidth`, `showCounter` are `tap_rect`,
## `set_lives`, `box_width`, `show_counter`; the private `livesBox`, `livesText`, `livesIcon`, `livesRect` are
## `lives_box`, `lives_text`, `lives_icon` (readable: tests read them) and `_lives_rect`.
class_name LivesCounter
extends Node2D

var lives_box: SvGraphics = SvGraphics.new()
var lives_text: PixelText = PixelText.new("", {"color": Retro.C.yellow, "shadow": "#000000"})
var lives_icon: Sprite2D = Sprite2D.new()
## The face's texture (its size: the TS `icon.width`, `icon.height`).
var _icon_tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("dogFace"))
var _lives_rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)


func _init() -> void:
	lives_icon.centered = false
	lives_icon.texture = _icon_tex.texture
	lives_icon.offset = Vector2(-_icon_tex.anchor_x, -_icon_tex.anchor_y)
	add_child(lives_box)
	add_child(lives_text)
	add_child(lives_icon)


## The box, where a tap changes the lives.
var tap_rect: Depth.Rect:
	get:
		return _lives_rect


## The counter's text: the lives, then the dog's face (as in the walk's HUD).
func set_lives(lives: float) -> void:
	lives_text.set_text("%sx" % JsNumber.to_str(Lives.clamp_lives(lives)))


## The box's width: the text and the face.
var box_width: float:
	get:
		return 4 + lives_text.text_width + 2 + JsMath.round(_icon_tex.width()) + 4


## The box at (bx, y), `box_w` by `row_h`, with the text and the face in it.
func place(bx: float, y: float, box_w: float, row_h: float) -> void:
	_lives_rect = Depth.Rect.new(bx, y, box_w, row_h)
	var g: SvGraphics = lives_box.clear()
	g.rect(bx, y, box_w, row_h).fill(0x000000, 0.45)
	Retro.frame_rect(g, bx, y, box_w, row_h, ColorUtil.hex(Retro.C.yellow), 0.9)
	lives_text.position = Vector2(bx + 4, y + JsMath.round((row_h - lives_text.text_height) / 2))
	lives_icon.position = Vector2(bx + 4 + lives_text.text_width + 2, y + JsMath.round((row_h - _icon_tex.height()) / 2))


## The counter itself stays visible once shown (it is a control).
func show_counter(on: bool) -> void:
	lives_box.visible = on
	lives_text.visible = on
	lives_icon.visible = on
