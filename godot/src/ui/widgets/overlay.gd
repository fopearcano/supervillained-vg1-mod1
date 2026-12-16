## Port of src/ui/widgets/overlay.ts
## A full-screen overlay scene over the game (the title's and the walk's menus) and its big title text.
##
## Renamed (GDScript names): `pausesBelow`, `dimAlpha` are `pauses_below` (SvScene's), `dim_alpha`; the module's `big`
## is the static `Overlay.big`, its `scale` `text_scale` and its `extra` a Dictionary of PixelText style keys (snake
## case). `layout()` is a virtual no-op here (the TS's abstract method): every screen overrides it.
class_name Overlay
extends SvScene

## Shared bits for the menu-like overlays.
var dim: SvGraphics = SvGraphics.new()
var w: float = 216
var h: float = 400
var time: float = 0.0
var game: Game
var dim_alpha: float


func _init(p_game: Game, p_dim_alpha: float) -> void:
	root = Node2D.new()
	pauses_below = true
	game = p_game
	dim_alpha = p_dim_alpha
	root.add_child(dim)


func resize(width: float, height: float) -> void:
	w = width
	h = height
	dim.clear().rect(0, 0, width, height).fill(0x000000, dim_alpha)
	layout()


func layout() -> void:
	pass


func update(dt: float) -> void:
	time += dt


static func big(text: String, color: String, text_scale: float, extra: Dictionary = {}) -> PixelText:
	var style: Dictionary = {"color": color, "scale": text_scale, "outline": "#120818", "glow": "self", "glow_alpha": 0.3}
	style.merge(extra, true)
	return PixelText.new(text, style).set_origin(0.5, 0.5)
