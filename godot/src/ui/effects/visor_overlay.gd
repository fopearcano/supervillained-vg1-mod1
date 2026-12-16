## Port of src/ui/effects/visorOverlay.ts
## The visor overlay: two bands that close in toward Zampanò, leaving a slit centred on him
## (systems/story/visor_slit.gd). Its one child, the bands' Graphics, is redrawn only when the slit,
## the view or the style changes.
##
## (The TS "extends Container" is a Node2D; the bands' Graphics an SvGraphics. The module's `visorCover` is the static
## `VisorOverlay.visor_cover` (its parameter `max` is `max_visor`: `max` is a global function); its private `COLORS`,
## `RIM`, `SHADE`, `RIB_EVERY`, `RIVET_EVERY` are `_COLORS` (a Dictionary by style, each a Dictionary of 0xRRGGBB
## numbers), `_RIM`, `_SHADE`, `_RIB_EVERY`, `_RIVET_EVERY`; the private `g`, `lastSlit`, `shape`, `drawnTop`,
## `drawnBottom`, `drawnW`, `drawnH`, `drawnStyle`, `band` are `_g`, `_last_slit`, `_shape`, `_drawn_top`, `_drawn_bottom`,
## `_drawn_w`, `_drawn_h`, `_drawn_style` (a String, or null), `_band`. A VisorStyle is a String, "bucket" or "helmet".)
class_name VisorOverlay
extends Node2D

## Colours of the bands: the inside of the red plastic bucket (its colour darkened, a lighter
## ribbed rim along the slit) or the helm's dark steel (a bevel and a row of rivets).
const _COLORS: Dictionary = {
	"bucket": {"band": 0x3c0c12, "shade": 0x56141c, "rim": 0xc8303a, "rib": 0x8c1822, "edge": 0xff8a78},
	"helmet": {"band": 0x14161c, "shade": 0x1e222a, "rim": 0x3a404c, "rib": 0x8a94a8, "edge": 0x8a94a8},
}
## Rim height, the shaded strip behind it, rib spacing (px).
const _RIM: float = 4.0
const _SHADE: float = 6.0
const _RIB_EVERY: float = 6.0
const _RIVET_EVERY: float = 18.0


## The bands' share of the view per unit of visor (`SlitShape.cover`) on a view `w` × `h`: upright,
## `cover` itself; sideways (wider than tall) less, so the slit at the visor's `max_visor` is as many px
## high as it is with the screen held upright (its height then this view's width): the short view
## would otherwise keep only the dog in sight. Pure (godot/tests/unit/test_story_landscape.gd).
static func visor_cover(cover: float, max_visor: float, w: float, h: float) -> float:
	if not Display.is_landscape(w, h):
		return cover
	var upright: float = JsMath.min(1.0, cover * max_visor)
	if upright <= 0.0:
		return cover
	var sideways: float = 1.0 - (w / h) * (1.0 - upright)
	return cover * JsMath.max(0.0, sideways / upright)


var _g: SvGraphics = SvGraphics.new()
## The slit computed by the last update (written in place).
var _last_slit: VisorSlit.Slit = VisorSlit.Slit.new(0.0, 0.0)
var _shape: VisorSlit.SlitShape = VisorSlit.SlitShape.new(
	Config.STORY.VISOR_SLIT.COVER,
	Config.STORY.VISOR_SLIT.FOCUS,
	Config.STORY.VISOR_SLIT.ABOVE,
	Config.STORY.VISOR_SLIT.BELOW,
)
var _drawn_top: float = 0.0
var _drawn_bottom: float = 0.0
var _drawn_w: float = 0.0
var _drawn_h: float = 0.0
## A VisorStyle, or null.
var _drawn_style: Variant = null


func _init() -> void:
	add_child(_g)


## The slit as last computed (uiLayer px; top 0 and bottom h while the visor is up).
var slit: VisorSlit.Slit:
	get:
		return _last_slit


## `player_y`: his feet on the screen (uiLayer px); `visor` 0..Config.STORY.VISOR.MAX.
func update(w: float, h: float, player_y: float, visor: float, style: String) -> void:
	_shape.cover = VisorOverlay.visor_cover(Config.STORY.VISOR_SLIT.COVER, Config.STORY.VISOR.MAX, w, h)
	var s: VisorSlit.Slit = VisorSlit.visor_slit(h, player_y, visor if visor > 0.01 else 0.0, Config.STORY.VISOR.MAX,
		_shape, _last_slit)
	var empty: bool = s.top <= 0.0 and s.bottom >= h
	if empty and _drawn_style == null:
		return
	if (not empty and s.top == _drawn_top and s.bottom == _drawn_bottom and w == _drawn_w and h == _drawn_h
			and _drawn_style is String and style == _drawn_style):
		return
	_g.clear()
	if empty:
		_drawn_style = null
		return
	_drawn_top = s.top
	_drawn_bottom = s.bottom
	_drawn_w = w
	_drawn_h = h
	_drawn_style = style
	_band(w, 0.0, s.top, style, true)
	_band(w, s.bottom, h, style, false)


## One band from y0 to y1; its rim is on the slit's side (the bottom of the top band).
func _band(w: float, y0: float, y1: float, style: String, top: bool) -> void:
	var g: SvGraphics = _g
	var c: Dictionary = _COLORS[style]
	var hgt: float = y1 - y0
	if hgt <= 0.0:
		return
	g.rect(0, y0, w, hgt).fill(float(c["band"]))
	# y of the rim's slit-side row, and the direction away from the slit.
	var edge_y: float = y1 - 1.0 if top else y0
	var away: float = -1.0 if top else 1.0
	var rim_h: float = JsMath.min(_RIM, hgt)
	var rim_y: float = y1 - rim_h if top else y0
	var shade_h: float = JsMath.min(_SHADE, hgt - rim_h)
	if shade_h > 0.0:
		g.rect(0, rim_y - shade_h if top else y0 + rim_h, w, shade_h).fill(float(c["shade"]))
	if style == "bucket":
		# The rolled plastic rim, ribbed, its lit edge along the slit.
		g.rect(0, rim_y, w, rim_h).fill(float(c["rim"]))
		var x: float = 2.0
		while x < w:
			g.rect(x, rim_y, 2, rim_h).fill(float(c["rib"]))
			x += _RIB_EVERY
		g.rect(0, edge_y, w, 1).fill(float(c["edge"]))
	else:
		# A bevel on the steel's edge, and a row of rivets behind it.
		g.rect(0, rim_y, w, rim_h).fill(float(c["rim"]))
		g.rect(0, edge_y, w, 1).fill(float(c["edge"]))
		if rim_h > 2.0:
			g.rect(0, edge_y + away, w, 1).fill(float(c["edge"]))
		var ry: float = edge_y + away * (_RIM + 3.0)
		if (ry - 1.0 >= y0) if top else (ry + 2.0 <= y1):
			var x: float = _RIVET_EVERY / 2.0
			while x < w:
				g.rect(x, ry - 1.0 if top else ry, 2, 2).fill(float(c["rib"]))
				x += _RIVET_EVERY
