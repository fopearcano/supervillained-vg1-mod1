## The marks of a volley (content/campaign/chapters/volleys.gd), in two layers: on the ground (decal layer) the banner's cover, the rings
## where the bolts will fall and the bolts that have fallen; over everything (fx layer) the bolts coming down. Drawn afresh every step.
class_name VolleyMarks
extends RefCounted

var ground: Node2D = Node2D.new()
var air: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()
var _bolts: Node2D = Node2D.new()
var _rings: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()


func _init() -> void:
	ground.add_child(_bolts)
	ground.add_child(_rings)


func attach(world: World) -> void:
	world.decal_layer.add_child(ground)
	world.fx_layer.add_child(air)


## `k` (0..1): how much of the warning is over; `left`: the seconds before they land; `cover`: the banner's place (null: none here).
func paint(rings: Array[SvProjection.Vec2], k: float, left: float, cover: SvProjection.Vec2, curve: WorldCurve) -> void:
	const V := Config.STORY.VOLLEY
	_rings.clear()
	air.clear()
	if cover != null:
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(cover.x, cover.y)
		var c: float = V.COVER * JsMath.SQRT2
		if not rings.is_empty():
			_rings.ellipse(s.x, s.y, c * 16, c * 8).fill(0xffe23a, 0.22)
		_rings.ellipse(s.x, s.y, c * 16, c * 8).stroke(1, 0xffe23a, 0.55 if rings.is_empty() else 1.0)
	var r: float = V.RADIUS * JsMath.SQRT2
	for q: SvProjection.Vec2 in rings:
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(q.x, q.y)
		_rings.ellipse(s.x, s.y, r * 16, r * 8).stroke(1, 0xff3b3b, 0.9)
		_rings.ellipse(s.x, s.y, r * 16 * k, r * 8 * k).fill(0xff3b3b, 0.45)
		if left >= V.FALL:
			continue
		# Down from the wall's side (up on the screen, a little from the right).
		var up: float = left / V.FALL
		var y: float = s.y + JsMath.round(curve.drop_at(s.x, s.y))
		for d: Array in [[-7.0, 0.0], [1.0, 3.0], [8.0, -2.0]]:
			var x1: float = s.x + float(d[0]) + up * 30
			var y1: float = y + float(d[1]) - up * 90
			air.move_to(x1, y1).line_to(x1 + 4, y1 - 12).stroke(2, 0x2a1a12, 0.95)


## The bolts of a volley stick where they fell: BOLTS a ring, the oldest gone past KEEP.
func stick(rings: Array[SvProjection.Vec2]) -> void:
	const V := Config.STORY.VOLLEY
	for q: SvProjection.Vec2 in rings:
		for k: int in int(V.BOLTS):
			var turn: float = SvRandom.random() * 2 * PI
			var far: float = SvRandom.random() * V.RADIUS * 0.8
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(q.x + JsMath.cos(turn) * far, q.y + JsMath.sin(turn) * far)
			var b: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("bolt")))
			b.position = Vector2(JsMath.round(s.x), JsMath.round(s.y))
			if k % 2 == 1:
				b.scale.x = -1
			_bolts.add_child(b)
	while _bolts.get_child_count() > int(V.KEEP):
		var old: Node = _bolts.get_child(0)
		_bolts.remove_child(old)
		old.queue_free()


## The rings gone, the fallen bolts left lying.
func clear() -> void:
	_rings.clear()
	air.clear()


## The two nodes go with their stage; here only if no stage ever held them.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for n: Variant in [ground, air]:
		if is_instance_valid(n) and (n as Node).get_parent() == null and not (n as Node).is_queued_for_deletion():
			(n as Node).free()
