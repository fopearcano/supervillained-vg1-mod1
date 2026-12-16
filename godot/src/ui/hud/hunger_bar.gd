## Port of src/ui/hud/hungerBar.ts
## The Green Zone HUD's HUNGER bar: one Graphics, repainted only when the filled width or the
## low-hunger blink changes. It stays at 0, 0; its Graphics is placed by the HUD's layout.
##
## (The TS "extends Container" is a Node2D owning its SvGraphics (godot/src/port/sv_graphics.gd). Renamed (GDScript
## names): `draw` is `paint` (CanvasItem has a `draw` signal); the private `g`, `hungerW`, `lastHungerPx`,
## `lastHungerBlink` are `_g`, `_hunger_w`, `_last_hunger_px`, `_last_hunger_blink`.)
class_name HungerBar
extends Node2D

var _g: SvGraphics = SvGraphics.new()
var _hunger_w: float = 80.0
var _last_hunger_px: float = -1.0
var _last_hunger_blink: bool = false

func _init() -> void:
	add_child(_g)

## Places the bar (top-left at x, y; `w` px wide); the next paint repaints it.
func layout(x: float, y: float, w: float) -> void:
	_hunger_w = w
	_g.position = Vector2(x, y)
	_last_hunger_px = -1.0

## `f` is the hunger (0..1); `clock` is the HUD's clock (s).
func paint(f: float, clock: float) -> void:
	var inner: float = _hunger_w - 2.0
	var px: float = JsMath.round(JsMath.max(0.0, JsMath.min(1.0, f)) * inner)
	var blink: bool = f < Config.HUNGER.LOW_WARNING / Config.HUNGER.MAX and JsMath.rem(floorf(clock * 4.0), 2.0) == 0.0
	if px == _last_hunger_px and blink == _last_hunger_blink:
		return
	_last_hunger_px = px
	_last_hunger_blink = blink
	var g: SvGraphics = _g
	g.clear()
	g.rect(0, 0, _hunger_w, 7).fill(0x000000, 0.4)
	var x: float = 0.0
	while x < px:
		g.rect(1.0 + x, 1, 1, 5).fill(Retro.hunger_color(x / inner))
		x += 1.0
	# Highlight row
	if px > 0:
		g.rect(1, 1, px, 1).fill(0xffffff, 0.35)
	var border: float = float(0xffffff) if blink else ColorUtil.hex(Config.C.red)
	g.rect(0, 0, _hunger_w, 1).fill(border)
	g.rect(0, 6, _hunger_w, 1).fill(border)
	g.rect(0, 0, 1, 7).fill(border)
	g.rect(_hunger_w - 1.0, 0, 1, 7).fill(border)
