## Port of src/entities/effects/magnetRings.ts
## Pulsing rings converging on the magnet balls near Zampanò (the pull area), all in one
## Graphics redrawn from GameScene.render. In the world's decal layer, after GameFx.below.
##
## (The private `magnetG` is `_magnet_g`, a `RingLayer.EllipseGraphics` (PIXI's `ellipse`); the TS `draw` is `paint`
## (CanvasItem has a `draw` signal).)
class_name MagnetRings
extends Node2D

var _magnet_g: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()

func _init() -> void:
	add_child(_magnet_g)

## Pulsing rings converging on nearby balls: shows the magnet pull area.
func paint(balls: Array[Critters.Ball], player: Zampano, time: float) -> void:
	var g: RingLayer.EllipseGraphics = _magnet_g
	g.clear()
	for b: Critters.Ball in balls:
		var d: float = JsMath.hypot(b.gx - player.gx, b.gy - player.gy)
		if d > Config.BALL.MAGNET_RADIUS * 1.8 or b.age > Config.BALL.LIFETIME:
			continue
		var c: SvProjection.Vec2 = SvProjection.grid_to_screen(b.gx, b.gy)
		for k: int in 2:
			var u: float = 1 - JsMath.rem(time * 0.8 + k * 0.5, 1)
			var r: float = Config.BALL.MAGNET_RADIUS * u
			g.ellipse(JsMath.round(c.x), JsMath.round(c.y), r * 16 * JsMath.SQRT2, r * 8 * JsMath.SQRT2).stroke(
				1, 0xdcf23a, 0.55 * (1 - u) + 0.1)
