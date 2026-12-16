## Port of src/ui/screens/title/menuShine.ts
## A slow glint crossing one of the title's buttons now and then (masked to that button), over the
## menu. It stays at (0, 0) and draws in the menu's coordinates.
##
## Godot: PIXI's mask (`shine.mask = shineMask`: the mask Graphics is not drawn, the shine is clipped to what it fills)
## is CanvasItem's clip_children: `_shine_mask` draws the button's rect with CLIP_CHILDREN_ONLY (its own drawing is
## not shown, only used to clip) and `_shine` is its child, clipped to it (the mask is opaque white, so the clip keeps
## the shine's alpha as it is). The TS children order (shine, then its mask) becomes the mask holding the shine. The
## closure `rnd` is the static `_rnd`. Renamed (GDScript names): the private `shine`, `shineMask`, `shineButton`,
## `shineTime`, `nextShine`, `lastShine` are `_shine`, `_shine_mask`, `_shine_button`, `_shine_time`, `_next_shine`,
## `_last_shine`.
class_name MenuShine
extends Node2D

var _shine: SvGraphics = SvGraphics.new()
var _shine_mask: SvGraphics = SvGraphics.new()
var _shine_button: int = -1
var _shine_time: float = 0.0
var _next_shine: float = 1.2
var _last_shine: int = -1


func _init() -> void:
	_shine_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(_shine_mask)
	_shine_mask.add_child(_shine)


## The TS closure `rnd`: a draw in [r[0], r[1]).
static func _rnd(r: Array[float]) -> float:
	return r[0] + SvRandom.random() * (r[1] - r[0])


## Now and then a slow light band crosses one of the buttons (never the same one twice in a row).
func update(dt: float, menu: Menu) -> void:
	var g: SvGraphics = _shine.clear()
	if not menu.root.visible:
		return
	if _shine_button < 0:
		_next_shine -= dt
		if _next_shine > 0:
			return
		var n: int = menu.count
		var pick: int = floori(SvRandom.random() * n)
		if pick == _last_shine and n > 1:
			pick = (pick + 1) % n
		_last_shine = pick
		_shine_button = pick
		_shine_time = 0
		var mr: Depth.Rect = menu.row_rect(pick)
		_shine_mask.clear().rect(mr.x + 1, mr.y + 1, mr.w - 2, mr.h - 2).fill(0xffffff)
	_shine_time += dt
	var p: float = _shine_time / Config.TITLE.SHINE_TIME
	if p >= 1:
		_shine_button = -1
		_next_shine = MenuShine._rnd(Config.TITLE.SHINE_EVERY)
		return
	# Eased so it lingers a little in the middle; brightest there.
	var e: float = 0.5 - 0.5 * JsMath.cos(p * PI)
	var r: Depth.Rect = menu.row_rect(_shine_button)
	var bw: float = Config.TITLE.SHINE_WIDTH
	var sl: float = Config.TITLE.SHINE_SLANT
	var x: float = JsMath.round(r.x - bw - sl + (r.w + bw + 2 * sl) * e)
	var alpha: float = Config.TITLE.SHINE_ALPHA * JsMath.sin(p * PI)
	g.poly(PackedFloat64Array([x + sl, r.y, x + sl + bw, r.y, x + bw, r.y + r.h, x, r.y + r.h])).fill(0xffffff, alpha)
	# A thinner second streak just behind it.
	g.poly(PackedFloat64Array([x + sl - 5, r.y, x + sl - 3, r.y, x - 3, r.y + r.h, x - 5, r.y + r.h])).fill(0xffffff,
		alpha * 0.6)
