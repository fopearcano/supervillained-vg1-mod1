## Port of src/entities/markers/combatMarkers.ts
## The fight's marks, shown in two layers: the foes' rings on the ground (decal layer) and the
## blows, the shield and the pips over everything (fx layer). A plain controller holding the two
## Containers; story/walk/combat.ts draws into them every step.
##
## (The TS module exports three classes: `CombatMarkers` is the class_name, `FoeRings` and `FightMarks` its inner
## classes `CombatMarkers.FoeRings` and `CombatMarkers.FightMarks` (Node2D, each owning its graphics, the private `g`
## as `_g`). PIXI's Graphics `ellipse` is `RingLayer.EllipseGraphics`'s (an SvGraphics with PIXI's `ellipse`), as the
## rings and the magnet rings use it; `fill({ color, alpha })` is `fill(color, alpha)`, `stroke({ width, color, alpha
## })` `stroke(width, color, alpha)`, `poly(points)` takes a PackedFloat64Array. The methods are snake_case
## (`draw_windup`, `draw_stun`, `draw_lane`, `draw_trick`, `draw_toll`, `draw_pile`, `draw_sword_arc`,
## `draw_bark_ring`, `draw_shield`, `draw_pips`); a `Vec2` and a `Point` are `SvProjection.Vec2`s, a `Lane` a
## `CutOff.Lane`, a `Foe` a `CombatRules.Foe`; drawShield's `{ gx, gy, facing }` (Zampano) is typed Object, read with
## `get`. drawLane's local `len` is `length` (a GDScript global), its closures `at` and `strip` local lambdas.
## A PIXI `destroy()` is `remove_child` now plus `queue_free()`; the controller, made with the walk's Combat when the
## script is built, frees the two nodes itself if no parent holds them when it goes (a walk built and never started:
## JS's collector took them).)
class_name CombatMarkers
extends RefCounted


## Under each fighting foe in a story fight (story/walk/combat.ts): the swing's ring filling (red),
## stagger stars (yellow), a cut-off's lane (red, filling toward its end), a dirty trick's spot and
## the piles left (orange). One Graphics, in the world's decal layer.
class FoeRings extends Node2D:
	var _g: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()

	func _init() -> void:
		add_child(_g)

	func clear() -> void:
		_g.clear()

	## A swing coming: the ring fills (`k` from 0 to 1) under the foe at screen point `s`.
	func draw_windup(s: SvProjection.Vec2, k: float) -> void:
		var r: RingLayer.EllipseGraphics = _g
		r.ellipse(s.x, s.y, 13, 6.5).stroke(1, 0xff3b3b, 0.9)
		r.ellipse(s.x, s.y, 13 * k, 6.5 * k).fill(0xff3b3b, 0.45)

	## Staggered.
	func draw_stun(s: SvProjection.Vec2) -> void:
		var r: RingLayer.EllipseGraphics = _g
		r.ellipse(s.x, s.y, 11, 5.5).stroke(1, 0xffe23a, 0.7)

	## A cut-off coming (systems/combat/cutOff.ts): the lane on the ground, CUT_OFF.CONTACT tiles
	## each side of the line, outlined; its fill runs from his feet toward the end as `k` goes from
	## 0 to 1 (the run-up), and chevrons point the way. `running`: the dash itself, brighter.
	func draw_lane(lane: CutOff.Lane, k: float, running: bool) -> void:
		var r: RingLayer.EllipseGraphics = _g
		var dx: float = lane.to.x - lane.from.x
		var dy: float = lane.to.y - lane.from.y
		var length: float = JsMath.hypot(dx, dy)
		if length < 1e-3:
			return
		var ux: float = dx / length
		var uy: float = dy / length
		var w: float = Config.COMBAT.CUT_OFF.CONTACT
		var nx: float = -uy * w
		var ny: float = ux * w
		var at: Callable = func(t: float, side: float) -> SvProjection.Vec2:
			return SvProjection.grid_to_screen(lane.from.x + ux * t + nx * side, lane.from.y + uy * t + ny * side)
		var strip: Callable = func(t0: float, t1: float) -> PackedFloat64Array:
			var a: SvProjection.Vec2 = at.call(t0, 1.0)
			var b: SvProjection.Vec2 = at.call(t1, 1.0)
			var c: SvProjection.Vec2 = at.call(t1, -1.0)
			var d: SvProjection.Vec2 = at.call(t0, -1.0)
			return PackedFloat64Array([a.x, a.y, b.x, b.y, c.x, c.y, d.x, d.y])
		var fill: float = JsMath.max(0, JsMath.min(1, k)) * length
		if fill > 0:
			r.poly(strip.call(0.0, fill)).fill(0xff3b3b, 0.5 if running else 0.3)
		r.poly(strip.call(0.0, length)).stroke(1, 0xff3b3b, 1.0 if running else 0.85)
		# Chevrons along the way, one a tile, pointing where he will run.
		var t: float = 1
		while t < length - 0.3:
			var l: SvProjection.Vec2 = at.call(t - 0.35, 0.55)
			var m: SvProjection.Vec2 = at.call(t, 0.0)
			var rr: SvProjection.Vec2 = at.call(t - 0.35, -0.55)
			r.move_to(l.x, l.y).line_to(m.x, m.y).line_to(rr.x, rr.y).stroke(1, 0xffd0d0, 0.95 if t <= fill else 0.5)
			t += 1

	## A dirty trick coming (systems/combat/dirtyTrick.ts): an orange ring at the spot (screen point
	## `s`) where he will squat, filling (`k` from 0 to 1) while he squats.
	func draw_trick(s: SvProjection.Vec2, k: float) -> void:
		var r: RingLayer.EllipseGraphics = _g
		r.ellipse(s.x, s.y, 13, 6.5).stroke(1, 0xff9a1f, 0.9)
		if k > 0:
			r.ellipse(s.x, s.y, 13 * k, 6.5 * k).fill(0xff9a1f, 0.45)

	## Bagnaskiz's toll (screen point `s`: the store): a violet ring exactly where taking it counts
	## (STORY.PICKUP_RADIUS), with a darker outline under it for pale ground, filling as he takes it
	## (`k` 0..1); on his way (`feet`), a dotted tether from his feet to it.
	func draw_toll(s: SvProjection.Vec2, feet: SvProjection.Vec2, k: float) -> void:
		var r: RingLayer.EllipseGraphics = _g
		var c: float = Config.STORY.PICKUP_RADIUS * JsMath.SQRT2
		r.ellipse(s.x, s.y, c * 16 + 1, c * 8 + 1).stroke(1, 0x5a3aa8, 0.7)
		r.ellipse(s.x, s.y, c * 16, c * 8).stroke(1, 0xa77bff, 0.9)
		if k > 0:
			r.ellipse(s.x, s.y, c * 16 * k, c * 8 * k).fill(0xa77bff, 0.45)
		if feet == null:
			return
		var dx: float = s.x - feet.x
		var dy: float = s.y - feet.y
		var n: float = floorf(JsMath.hypot(dx, dy) / 3)
		var i: float = 1
		while i < n:
			r.rect(JsMath.round(feet.x + (dx * i) / n), JsMath.round(feet.y + (dy * i) / n), 1, 1).fill(0xa77bff, 0.9)
			i += 1

	## A pile he left (screen point `s`): a faint orange ring exactly where stepping in counts (TRICK.CONTACT).
	func draw_pile(s: SvProjection.Vec2) -> void:
		var c: float = Config.COMBAT.TRICK.CONTACT * JsMath.SQRT2
		_g.ellipse(s.x, s.y, c * 16, c * 8).stroke(1, 0xff9a1f, 0.6)

	## Destroyed with no options, as the bare Graphics was: it frees its own context, as before. (PIXI's destroy: out
	## of its parent now, freed with its graphics at the end of the frame.)
	func destroy() -> void:
		var parent: Node = get_parent()
		if parent != null:
			parent.remove_child(self)
		queue_free()


## Over the fight (story/walk/combat.ts): the sword's arc, the bark's ring, the raised shield and the
## foes' HP pips. One Graphics, in the world's fx layer.
class FightMarks extends Node2D:
	var _g: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()

	func _init() -> void:
		add_child(_g)

	func clear() -> void:
		_g.clear()

	## A crescent sweeping across the front (`ps`: his screen point), fading with `swing`.
	func draw_sword_arc(ps: SvProjection.Vec2, swing_angle: float, swing: float) -> void:
		var g: RingLayer.EllipseGraphics = _g
		var a0: float = swing_angle - 1.1
		var sweep: float = 2.2 * JsMath.min(1, (1 - swing) * 2.2 + 0.25)
		var cx: float = ps.x
		var cy: float = ps.y - 10
		var pts: PackedFloat64Array = PackedFloat64Array()
		var n: float = 10
		var k: float = 0
		while k <= n:
			var a: float = a0 + (sweep * k) / n
			var r: float = 14 + 11 * JsMath.sin((PI * k) / n)
			pts.append(cx + JsMath.cos(a) * r)
			pts.append(cy + JsMath.sin(a) * r * 0.75)
			k += 1
		k = n
		while k >= 0:
			var a: float = a0 + (sweep * k) / n
			pts.append(cx + JsMath.cos(a) * 13)
			pts.append(cy + JsMath.sin(a) * 13 * 0.75)
			k -= 1
		g.poly(pts).fill(0xffffff, 0.75 * swing)
		g.poly(pts).stroke(1, 0x9ad8ff, swing)

	## The bark's ring around his screen point `ps`, widening as `barkRing` falls to 0.
	func draw_bark_ring(ps: SvProjection.Vec2, bark_ring: float) -> void:
		var g: RingLayer.EllipseGraphics = _g
		var r: float = (1 - bark_ring) * Config.COMBAT.BARK.RADIUS * 22
		g.ellipse(ps.x, ps.y, r, r * 0.5).stroke(2, 0x3ff0ff, bark_ring)

	## The raised shield: a kite in front of him, `drop` px lower (the curved world). (`p`: gx, gy and a Dir8 facing,
	## read with `get`.)
	func draw_shield(p: Object, drop: float = 0) -> void:
		var g: RingLayer.EllipseGraphics = _g
		var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(str(p.get("facing")))
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(float(p.get("gx")) + f.x * 0.42, float(p.get("gy")) + f.y * 0.42)
		var x: float = s.x
		var y: float = s.y - 14 + drop
		g.poly(PackedFloat64Array([x - 6, y - 8, x + 6, y - 8, x + 6, y + 1, x, y + 8, x - 6, y + 1])).fill(0x3050c0, 0.85) \
			.stroke(1, 0xffc23a)
		g.rect(x - 0.5, y - 7, 1.5, 12).fill(0xffffff)
		g.rect(x - 4, y - 4, 8, 1.5).fill(0xffffff)

	## HP pips over the head of the foe at screen point `s`; `top`: his head's height over his feet (px).
	func draw_pips(s: SvProjection.Vec2, f: CombatRules.Foe, top: float = 32) -> void:
		var g: RingLayer.EllipseGraphics = _g
		var k: float = 0
		while k < ceilf(f.max_hp):
			var left: float = f.hp - k
			var color: float = 0xff4a4a if left >= 1 else (0xff9a6a if left > 0 else 0x3a2a2a)
			g.rect(JsMath.round(s.x - ceilf(f.max_hp) * 2.5 + k * 5), JsMath.round(s.y - JsMath.max(40, top + 8)), 4, 2) \
				.fill(color)
			k += 1

	## Destroyed with no options, as the bare Graphics was: it frees its own context, as before. (PIXI's destroy: out
	## of its parent now, freed with its graphics at the end of the frame.)
	func destroy() -> void:
		var parent: Node = get_parent()
		if parent != null:
			parent.remove_child(self)
		queue_free()


var marks: FightMarks = FightMarks.new()
var rings: FoeRings = FoeRings.new()


## The rings at the end of the decal layer, the marks at the end of the fx layer.
func attach(decal_layer: Node2D, fx_layer: Node2D) -> void:
	decal_layer.add_child(rings)
	fx_layer.add_child(marks)


func destroy() -> void:
	marks.destroy()
	rings.destroy()


## Godot-only: the two nodes, made with the controller (with the walk's Combat, when a script is built), are freed with
## it when no parent holds them and nothing queued them (a walk built and never started; JS's collector took them).
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for n: Variant in [marks, rings]:
		if is_instance_valid(n) and (n as Node).get_parent() == null and not (n as Node).is_queued_for_deletion():
			(n as Node).free()
