## Port of src/entities/effects/hideMarker.ts
## Where to hide the coming poop (GameFx.hideSpot, the nearest bush or tall grass): a ring pulsing
## on it every DIGESTION.HIDE_PULSE s while the digestion warning lasts, growing to
## DIGESTION.HIDE_RADIUS tiles. In GameFx.above (the world's fx layer), over the props and the
## characters, so the bush itself or Zampanò does not hide it; in the palette's hot pink, which the
## park's greens do not have, with a black shadow a pixel below so it also reads on the pale paths.
##
## (The TS interface `Pulse` is the inner class `HideMarker.Pulse`; the private `g`, `pulses`, `timer` are `_g`,
## `_pulses`, `_timer`; the Graphics is a `RingLayer.EllipseGraphics` (PIXI's `ellipse`). The spot is an
## `SvProjection.Vec2` or null. The colours `C.black`, `C.hotPink` are the TS's CSS strings, given to the stroke as
## the numbers PIXI reads from them (`ColorUtil.hex`).)
class_name HideMarker
extends Node2D

## A pulse (the TS interface Pulse).
class Pulse extends RefCounted:
	var x: float
	var y: float
	var t: float

	func _init(p_x: float, p_y: float, p_t: float) -> void:
		x = p_x
		y = p_y
		t = p_t

var _g: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()
var _pulses: Array[Pulse] = []
var _timer: float = 0.0
## The curved world (World.curve): each ring is drawn lower by its spot's drop.
var ground: SvCurve.CurvedGround = SvCurve.FLAT_GROUND

func _init() -> void:
	add_child(_g)

## Steps the rings: a new one on `spot` (grid) every HIDE_PULSE s while `on`; the ones started
## finish growing after it.
func update(dt: float, spot: SvProjection.Vec2, on: bool) -> void:
	if spot != null and on:
		_timer -= dt
		if _timer <= 0:
			_timer = Config.DIGESTION.HIDE_PULSE
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(spot.x, spot.y)
			_pulses.push_back(Pulse.new(JsMath.round(s.x), JsMath.round(s.y), 0))
	else:
		_timer = 0
	var g: RingLayer.EllipseGraphics = _g
	g.clear()
	var w: float = Config.DIGESTION.HIDE_RING_WIDTH
	for k: int in range(_pulses.size() - 1, -1, -1):
		var p: Pulse = _pulses[k]
		p.t += dt
		if p.t >= Config.DIGESTION.HIDE_RING_TIME:
			_pulses.remove_at(k)
			continue
		# An iso ellipse growing fast, then slowly (a grid circle seen on the screen).
		var u: float = p.t / Config.DIGESTION.HIDE_RING_TIME
		var e: float = 1 - (1 - u) * (1 - u)
		var rx: float = JsMath.max(1, Config.DIGESTION.HIDE_RADIUS * 16 * JsMath.SQRT2 * e)
		var ry: float = JsMath.max(1, Config.DIGESTION.HIDE_RADIUS * 8 * JsMath.SQRT2 * e)
		var alpha: float = 1 - u * u * u
		var y: float = p.y + JsMath.round(ground.drop_at(p.x, p.y))
		g.ellipse(p.x, y + 1, rx, ry).stroke(w, ColorUtil.hex(Config.C.black), alpha * alpha * 0.5)
		g.ellipse(p.x, y, rx, ry).stroke(w, ColorUtil.hex(Config.C.hotPink), alpha)
