## Port of src/ui/hud/radar.ts
## The Green Zone HUD's radar (bottom-left): Zampanò in the centre, the dots around him, the exit
## (on the rim when out of range) and a sweep line. One Graphics, cleared and redrawn on every HUD
## update, in the HUD's coordinates (the radar stays at 0, 0).
##
## (The TS "extends Container" is a Node2D owning its SvGraphics (godot/src/port/sv_graphics.gd). Renamed (GDScript
## names): `setCenter` is `set_center`; `draw` is `paint` (CanvasItem has a `draw` signal); the private `g` and `center`
## are `_g` and `_center`; the module's private `RADAR_RANGE` is `_RADAR_RANGE`; draw's `len` is `length` (GDScript's
## `len`). The HudState and its dots are `Hud.HudState` and `Hud.RadarDot` (green_zone_hud.gd); a dot's `size ?? 2`
## reads its `size` (null: left out).)
class_name Radar
extends Node2D

## The radar's radius (px).
const RADAR_R: float = 17.0
## Screen px covered by the radar radius.
const _RADAR_RANGE: float = 230.0

var _g: SvGraphics = SvGraphics.new()
var _center: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)

func _init() -> void:
	add_child(_g)

## Where the radar's centre is (the HUD's layout).
func set_center(x: float, y: float) -> void:
	_center = SvProjection.Vec2.new(x, y)

## Clears and redraws it; `clock` is the HUD's clock (s).
func paint(s: Hud.HudState, clock: float) -> void:
	var g: SvGraphics = _g
	var cx: float = _center.x
	var cy: float = _center.y
	g.clear()
	g.circle(cx, cy, RADAR_R).fill(0x2bd12b, 0.45)
	g.circle(cx, cy, RADAR_R).stroke(1, ColorUtil.hex(Config.C.yellow), 0.95)
	g.circle(cx, cy, RADAR_R * 0.5).stroke(1, 0x9dff7a, 0.35)
	# Sweep line
	var a: float = clock * 2.4
	g.move_to(cx, cy) \
		.line_to(cx + JsMath.cos(a) * (RADAR_R - 1.0), cy + JsMath.sin(a) * (RADAR_R - 1.0)) \
		.stroke(1, 0xd8ffb0, 0.5)
	var k: float = RADAR_R / _RADAR_RANGE
	for d: Hud.RadarDot in s.radar:
		if d.blink and JsMath.rem(floorf(clock * 6.0), 2.0) == 0.0:
			continue
		var x: float = d.dx * k
		var y: float = d.dy * k
		var length: float = JsMath.hypot(x, y)
		if length > RADAR_R - 2.0:
			continue
		x = JsMath.round(cx + x)
		y = JsMath.round(cy + y)
		var sz: float = float(d.size) if d.size != null else 2.0
		g.rect(x - float(JsMath.shr(sz, 1)), y - float(JsMath.shr(sz, 1)), sz, sz).fill(d.color)
	# Exit: on the rim if out of range.
	var ex: float = s.exit.dx * k
	var ey: float = s.exit.dy * k
	var el: float = JsMath.hypot(ex, ey)
	if el > RADAR_R - 2.0:
		ex = (ex / el) * (RADAR_R - 2.0)
		ey = (ey / el) * (RADAR_R - 2.0)
	if JsMath.rem(floorf(clock * 3.0), 3.0) != 0.0:
		g.rect(JsMath.round(cx + ex) - 1.0, JsMath.round(cy + ey) - 1.0, 3, 3).fill(0xffffff)
	# Zampanò in the center
	g.rect(cx - 1.0, cy - 1.0, 2, 2).fill(0xffffff)
