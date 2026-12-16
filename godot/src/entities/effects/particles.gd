## Port of src/entities/effects/particles.ts
## Pooled screen-space particles living in a world-space container (positions in px).
## Cheap: plain sprites, tint, no rotation (keeps the pixel look).
##
## (The TS interface `Particle` is the inner class `Particles.Particle`; `BurstOptions` is a Dictionary with the TS's
## keys, as the callers write the object literal: `count`, `textures` (SpriteKeys), `colors` (0xRRGGBB numbers),
## `speed` and `life` ([min, max]), and the optional `gravity`, `drag`, `angle` ([min, max] radians), `spread`, `fade`;
## a key left out is the TS's undefined (its default). The private `live`, `pool` are `_live`, `_pool`. A sprite is a
## Sprite2D: PIXI's `anchor.set(0.5)` is its offset at minus half its texture's size, `tint` its `self_modulate`,
## `alpha` its `modulate.a`. Godot-only: the pooled sprites, out of the tree, are freed with the node
## (NOTIFICATION_PREDELETE); the TS's collector frees them.)
class_name Particles
extends Node2D

## One particle (the TS interface Particle).
class Particle extends RefCounted:
	var sprite: Sprite2D
	var x: float
	var y: float
	var vx: float
	var vy: float
	var gravity: float
	var drag: float
	var life: float
	var max_life: float
	var fade: bool
	## Texture frames to blink through (optional).
	var spin: float

## It is its own root (callers read `.root`).
var root: Particles:
	get:
		return self
var _live: Array[Particle] = []
var _pool: Array[Sprite2D] = []
## The curved world (World.curve): each particle is shown lower by its drop.
var ground: SvCurve.CurvedGround = SvCurve.FLAT_GROUND

## `o`: the TS BurstOptions (see the header).
func burst(x: float, y: float, o: Dictionary) -> void:
	var count: int = int(o["count"])
	var textures: Array = o["textures"]
	var colors: Array = o["colors"]
	var speed: Array = o["speed"]
	var life_range: Array = o["life"]
	var angle: Variant = o.get("angle")
	for k: int in count:
		var a: float
		if angle != null:
			var ar: Array = angle
			a = float(ar[0]) + SvRandom.random() * (float(ar[1]) - float(ar[0]))
		else:
			a = SvRandom.random() * PI * 2
		var sp: float = float(speed[0]) + SvRandom.random() * (float(speed[1]) - float(speed[0]))
		var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(str(textures[k % textures.size()])))
		var sprite: Sprite2D = _pool.pop_back() if not _pool.is_empty() else Sprite2D.new()
		sprite.centered = false
		sprite.texture = tex.texture
		# sprite.anchor.set(0.5)
		sprite.offset = Vector2(-0.5 * tex.width(), -0.5 * tex.height())
		sprite.self_modulate = Particles._tint(float(colors[k % colors.size()]))
		sprite.modulate.a = 1
		sprite.visible = true
		root.add_child(sprite)
		var life: float = float(life_range[0]) + SvRandom.random() * (float(life_range[1]) - float(life_range[0]))
		var spread: float = Particles._or(o, "spread", 0.0)
		var p: Particle = Particle.new()
		p.sprite = sprite
		p.x = x + (SvRandom.random() * 2 - 1) * spread
		p.y = y + (SvRandom.random() * 2 - 1) * spread * 0.5
		p.vx = JsMath.cos(a) * sp
		p.vy = JsMath.sin(a) * sp
		p.gravity = Particles._or(o, "gravity", 0.0)
		p.drag = Particles._or(o, "drag", 1.5)
		p.life = life
		p.max_life = life
		var fade: Variant = o.get("fade")
		p.fade = true if fade == null else bool(fade)
		p.spin = 0
		_live.push_back(p)

func update(dt: float) -> void:
	for k: int in range(_live.size() - 1, -1, -1):
		var p: Particle = _live[k]
		p.life -= dt
		if p.life <= 0:
			p.sprite.visible = false
			root.remove_child(p.sprite)
			_pool.push_back(p.sprite)
			_live.remove_at(k)
			continue
		var d: float = JsMath.exp(-p.drag * dt)
		p.vx *= d
		p.vy = p.vy * d + p.gravity * dt
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.sprite.position = Vector2(JsMath.round(p.x), JsMath.round(p.y + ground.drop_at(p.x, p.y)))
		if p.fade:
			var t: float = p.life / p.max_life
			# Pixel-style flicker at the end instead of a smooth fade.
			p.sprite.modulate.a = 1.0 if t > 0.3 else (1.0 if Particles._truthy(JsMath.rem(floorf(p.life * 30), 2)) else 0.2)

func clear() -> void:
	for p: Particle in _live:
		root.remove_child(p.sprite)
		_pool.push_back(p.sprite)
	_live.clear()

## The TS `o.<key> ?? fallback` of a number.
static func _or(o: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = o.get(key)
	return fallback if v == null else float(v)

## JS truthiness of a number (the flicker's `... % 2 ? 1 : 0.2`): 0, -0 and NaN are false.
static func _truthy(x: float) -> bool:
	return x != 0.0 and not is_nan(x)

## PIXI's `tint` (0xRRGGBB) as a self_modulate.
static func _tint(rgb: float) -> Color:
	return Color.hex((int(rgb) << 8) | 0xff)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for s: Sprite2D in _pool:
			if is_instance_valid(s) and s.get_parent() == null:
				s.free()
		_pool.clear()
