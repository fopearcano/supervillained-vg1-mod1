## Port of src/entities/carriedLabel.ts
## Something Zampanò carries from one place to another (the scrap of red cloth, the collecting
## bowl, a message, the rolled sail, a crate of biscuit): a label that rides above his head.
##
## (The TS interface CarriedLabelHost is any object with `player` (a Zampano): the StoryScene is one, a test gives a
## stand-in. It is held through a WeakRef (the scene holds the world that holds this entity) and read as a Variant.
## The caption is a PixelText; PIXI's `caption.y = -34` is its node's position. The TS's `update()` takes no
## argument; Entity's takes the step's `dt` (ignored). The private `caption` and `host` are `_caption` and `_host`.)
class_name CarriedLabel
extends Entity

var _caption: PixelText
var _host_ref: WeakRef


func _init(p_host: Object, text: String) -> void:
	_host_ref = weakref(p_host)
	_caption = PixelText.new(text, {"color": "#ffe23a", "outline": "#120818", "align": "center"}).set_origin(0.5, 1)
	_caption.position = Vector2(0.0, -34.0)
	add_child(_caption)
	depth_bias = 0.6
	var p: Zampano = _host.player
	set_grid_position(p.gx, p.gy)


## The host (the story scene, or a test's stand-in).
var _host: Variant:
	get:
		return _host_ref.get_ref()


func update(_dt: float) -> void:
	var p: Zampano = _host.player
	gx = p.gx
	gy = p.gy


## Godot-only (tests): the caption shown.
var caption: PixelText:
	get:
		return _caption
