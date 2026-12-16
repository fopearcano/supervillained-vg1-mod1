## Port of src/entities/effects/barkWaves.ts
## Bark sound waves `)))`: three new sprites per bark travelling in the facing direction,
## destroyed at the end of their life. In GameFx.above, after the digestion bubble.
##
## (The TS interface `Wave` is the inner class `BarkWaves.Wave`; the private `waves` is `_waves`. A Dir8 is a String;
## `start` and `end` are any `{ x, y }`: an `SvProjection.Vec2`. A sprite is a Sprite2D at its texture's anchor
## (`Entity.texture_sprite`): `tint` is its `self_modulate`, `alpha` its `modulate.a`; `destroy()` takes it out of the
## layer now and queues it to be freed.)
class_name BarkWaves
extends Node2D

## A wave (the TS interface Wave).
class Wave extends RefCounted:
	var sprite: Sprite2D
	var ox: float
	var oy: float
	var dx: float
	var dy: float
	var t: float
	var life: float

var _waves: Array[Wave] = []
## The curved world (World.curve): each wave is shown lower by its drop.
var ground: SvCurve.CurvedGround = SvCurve.FLAT_GROUND

## Three waves from `start` to `end` (screen px), 0.07 s apart, shown from their first update.
func spawn(dir: String, start: SvProjection.Vec2, end: SvProjection.Vec2) -> void:
	var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("wave", SvProjection.DIRS8.find(dir)))
	for k: int in 3:
		var sprite: Sprite2D = Entity.texture_sprite(tex)
		sprite.self_modulate = Color.hex(0x3ff0ffff) if k == 1 else Color.hex(0xffffffff)
		sprite.visible = false
		add_child(sprite)
		var w: Wave = Wave.new()
		w.sprite = sprite
		w.ox = start.x
		w.oy = start.y
		w.dx = end.x - start.x
		w.dy = end.y - start.y
		# -k * 0.07: -0 for the first.
		w.t = -float(k) * 0.07
		w.life = Config.BARK.RANGE / Config.BARK.WAVE_SPEED + 0.12
		_waves.push_back(w)

func update(dt: float) -> void:
	# Bark sound waves `)))` travelling in the facing direction.
	for k: int in range(_waves.size() - 1, -1, -1):
		var w: Wave = _waves[k]
		w.t += dt
		if w.t >= w.life:
			# w.sprite.destroy()
			remove_child(w.sprite)
			w.sprite.queue_free()
			_waves.remove_at(k)
			continue
		if w.t < 0:
			continue
		var u: float = w.t / w.life
		w.sprite.visible = true
		var x: float = w.ox + w.dx * u
		var y: float = w.oy + w.dy * u
		w.sprite.position = Vector2(JsMath.round(x), JsMath.round(y + ground.drop_at(x, y)))
		var s: float = 1.0 if u < 0.5 else 2.0
		w.sprite.scale = Vector2(s, s)
		w.sprite.modulate.a = 1.0 if u < 0.75 else 0.5
