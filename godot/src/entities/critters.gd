## Port of src/entities/critters.ts
class_name Critters
extends RefCounted
## The Green Zone's critters: the cats, the tennis balls and Bagnaskiz, the bully pug.
##
## (The TS module's classes are the inner classes `Critters.Cat`, `Critters.Ball`, `Critters.Bagnaskiz`, each an
## Entity. The string unions are Strings: a cat's state "idle", "flee", "startled" or "leave"; Bagnaskiz's "roam",
## "stunned", "flee" or "gone"; an AnimName and a Dir8 as in Entity.CharacterAnimator. The TS `{ x, y }` objects are
## `SvProjection.Vec2`s; `fleeDirection`'s `Math.random` is a lambda drawing from `SvRandom`. The private
## members are `_dir`, `_think`, `_state_time` (Cat), `_t` (Ball), `_retarget`, `_trail`, `_state_time`, `_kx`, `_ky`,
## `_bump_cooldown`, `_last_dir` (Bagnaskiz). Bagnaskiz's getter `active` is a read-only property; his `step` returns
## "bump" or "" (the TS's null); his `hits` is a float (a game number, as the stats are). PIXI `tint` is the sprite's
## `self_modulate`, `alpha` its `modulate.a`; `sprite.y` is the sprite's `position.y`.)


## PIXI's `tint = 0xRRGGBB`: the colour the sprite is multiplied by.
static func _tint(rgb: float) -> Color:
	return Color.hex((int(rgb) << 8) | 0xff)

## JS truthiness of a number (`x || ...`, `if (x)`): 0, -0 and NaN are false.
static func _truthy(x: float) -> bool:
	return x != 0.0 and not is_nan(x)


## A cat: sits until Zampanò gets close, then flees around obstacles. Touch it for coins.
class Cat extends Entity:
	var animator: Entity.CharacterAnimator = Entity.CharacterAnimator.new("cat")
	## "idle" | "flee" | "startled" | "leave".
	var state: String = "idle"
	var age: float = 0.0
	var _dir: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	var _think: float = 0.0
	var _state_time: float = 0.0
	var caught: bool = false

	func _init(p_gx: float, p_gy: float, variant_tint: float) -> void:
		var shadow: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowSmall")))
		add_child(shadow)
		add_child(animator.sprite)
		animator.sprite.self_modulate = Critters._tint(variant_tint)
		set_grid_position(p_gx, p_gy)
		cull_box = Depth.Rect.new(-12, -24, 24, 26)

	func startle() -> void:
		if state == "leave":
			return
		state = "startled"
		_state_time = 0.0

	func step(dt: float, map: GameMap, px: float, py: float) -> bool:
		age += dt
		_state_time += dt
		var d: float = JsMath.hypot(px - gx, py - gy)
		if state != "leave" and age > Config.CAT.LIFETIME:
			state = "leave"
			_state_time = 0.0
		var speed: float = 0.0
		if state == "idle":
			if d < Config.CAT.ALERT_DISTANCE:
				state = "flee"
		elif state == "startled":
			if _state_time > 0.8:
				state = "flee"
		else:
			_think -= dt
			if _think <= 0:
				_think = Config.CAT.THINK_INTERVAL
				_dir = ThreatLogic.flee_direction(map, gx, gy, px, py, _dir, Config.CAT.RADIUS, func() -> float: return SvRandom.random())
			# Relax when far away.
			speed = Config.CAT.SPEED if state == "leave" else (Config.CAT.SPEED if d < Config.CAT.ALERT_DISTANCE * 1.4 else Config.CAT.SPEED * 0.4)
		if speed > 0 and (Critters._truthy(_dir.x) or Critters._truthy(_dir.y)):
			var r: GameMap.MoveResult = map.move_circle(gx, gy, _dir.x * speed * dt, _dir.y * speed * dt, Config.CAT.RADIUS)
			gx = r.x
			gy = r.y
			animator.play("run" if speed > Config.CAT.SPEED * 0.6 else "walk", SvProjection.dir_from_grid_vector(_dir.x, _dir.y, animator.dir))
		else:
			animator.play("idle", SvProjection.dir_from_grid_vector(px - gx, py - gy) if state == "idle" else animator.dir)
		animator.update(dt)
		# Startled: little hop.
		z = JsMath.max(0, JsMath.sin(JsMath.min(1, _state_time / 0.3) * PI) * 5) if state == "startled" else 0.0
		if state == "leave":
			fade = JsMath.max(0, 1 - _state_time / 1.2)
			return _state_time < 1.2
		return true


## A tennis ball: pulls Zampanò in like a magnet.
class Ball extends Entity:
	var sprite: Sprite2D
	var age: float = 0.0
	var taken: bool = false
	var _t: float = 0.0

	func _init(p_gx: float, p_gy: float) -> void:
		var shadow: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowSmall")))
		sprite = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("ball")))
		add_child(shadow)
		add_child(sprite)
		set_grid_position(p_gx, p_gy)
		cull_box = Depth.Rect.new(-5, -14, 10, 16)

	func step(dt: float) -> bool:
		age += dt
		_t += dt
		# Bouncing in place.
		sprite.position.y = -JsMath.round(absf(JsMath.sin(_t * 4)) * 6)
		if age > Config.BALL.LIFETIME:
			fade = JsMath.max(0, 1 - (age - Config.BALL.LIFETIME) / 0.8)
			return age < Config.BALL.LIFETIME + 0.8
		return not taken


## Bagnaskiz, the bully pug: goes for the greenest spots and leaves a trail of pollution.
class Bagnaskiz extends Entity:
	var animator: Entity.CharacterAnimator = Entity.CharacterAnimator.new("bagnaskiz")
	## "roam" | "stunned" | "flee" | "gone".
	var state: String = "roam"
	var hits: float = 0.0
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	var _retarget: float = 0.0
	var _trail: float = 0.0
	var _state_time: float = 0.0
	var _kx: float = 0.0
	var _ky: float = 0.0
	var _bump_cooldown: float = 0.0
	var _last_dir: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)

	func _init(p_gx: float, p_gy: float) -> void:
		var shadow: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadow")))
		add_child(shadow)
		add_child(animator.sprite)
		set_grid_position(p_gx, p_gy)
		cull_box = Depth.Rect.new(-15, -32, 30, 35)

	var active: bool:
		get:
			return state == "roam" or state == "stunned"

	func hit(from_x: float, from_y: float) -> void:
		if not active:
			return
		hits += 1
		var dx: float = gx - from_x
		var dy: float = gy - from_y
		# `Math.hypot(dx, dy) || 1`: 0 and NaN take 1.
		var length: float = JsMath.hypot(dx, dy)
		if not Critters._truthy(length):
			length = 1.0
		_kx = (dx / length) * Config.BAGNASKIZ.KNOCKBACK_SPEED
		_ky = (dy / length) * Config.BAGNASKIZ.KNOCKBACK_SPEED
		_state_time = 0.0
		state = "flee" if hits >= Config.BAGNASKIZ.HITS_TO_FLEE else "stunned"
		animator.play("hurt", animator.dir, true)

	## Returns "bump" when he runs into Zampanò this step ("" for the TS's null). `pick_target` returns an
	## `SvProjection.Vec2`.
	func step(dt: float, map: GameMap, px: float, py: float, pick_target: Callable) -> String:
		_state_time += dt
		if _bump_cooldown > 0:
			_bump_cooldown -= dt
		var vx: float = 0.0
		var vy: float = 0.0
		# "walk" | "run" | "hurt" | "idle".
		var anim: String = "walk"
		if state == "roam":
			_retarget -= dt
			var td: float = JsMath.hypot(target.x - gx, target.y - gy)
			if _retarget <= 0 or td < 0.5:
				_retarget = Config.BAGNASKIZ.RETARGET
				target = pick_target.call()
			var dx: float = target.x - gx
			var dy: float = target.y - gy
			var length: float = JsMath.hypot(dx, dy)
			if length > 0.1:
				vx = (dx / length) * Config.BAGNASKIZ.SPEED
				vy = (dy / length) * Config.BAGNASKIZ.SPEED
			_trail -= dt
			if _trail <= 0:
				_trail = Config.BAGNASKIZ.TRAIL_INTERVAL
				map.stamp_dirt(gx, gy, Config.BAGNASKIZ.TRAIL_RADIUS, Config.BAGNASKIZ.TRAIL_STRENGTH)
		elif state == "stunned":
			anim = "hurt"
			if _state_time > Config.BAGNASKIZ.STUN_TIME:
				state = "roam"
		elif state == "flee":
			anim = "hurt" if _state_time < 0.4 else "run"
			if _state_time >= 0.4:
				var dx: float = gx - px
				var dy: float = gy - py
				var dir: SvProjection.Vec2 = ThreatLogic.flee_direction(map, gx, gy, px, py, _last_dir, Config.BAGNASKIZ.RADIUS, func() -> float: return SvRandom.random())
				# `Math.hypot(dx, dy) || 1`: 0 and NaN take 1.
				var length: float = JsMath.hypot(dx, dy)
				if not Critters._truthy(length):
					length = 1.0
				var fx: float = dir.x if Critters._truthy(dir.x) else dx / length
				var fy: float = dir.y if Critters._truthy(dir.y) else dy / length
				vx = fx * Config.BAGNASKIZ.FLEE_SPEED
				vy = fy * Config.BAGNASKIZ.FLEE_SPEED
				fade = JsMath.max(0, 1 - JsMath.max(0, _state_time - 2.2) / 0.8)
				if _state_time > 3:
					state = "gone"
		# Knockback
		var kd: float = JsMath.exp(-Config.BAGNASKIZ.KNOCKBACK_DECAY * dt)
		_kx *= kd
		_ky *= kd
		var mx: float = (vx + _kx) * dt
		var my: float = (vy + _ky) * dt
		if Critters._truthy(mx) or Critters._truthy(my):
			var r: GameMap.MoveResult = map.move_circle(gx, gy, mx, my, Config.BAGNASKIZ.RADIUS)
			gx = r.x
			gy = r.y
		if JsMath.hypot(vx, vy) > 0.1:
			_last_dir = SvProjection.Vec2.new(vx / JsMath.hypot(vx, vy), vy / JsMath.hypot(vx, vy))
		if anim != "hurt" and JsMath.hypot(vx, vy) < 0.1:
			anim = "idle"
		var face: String = SvProjection.dir_from_grid_vector(vx, vy, animator.dir) if JsMath.hypot(vx, vy) > 0.1 else animator.dir
		animator.play(anim, face)
		animator.update(dt)
		animator.sprite.self_modulate = Critters._tint(0xff9090) if state == "stunned" and JsMath.rem(floorf(_state_time * 16), 2) == 0 else Critters._tint(0xffffff)

		if state == "roam" and _bump_cooldown <= 0 and JsMath.hypot(px - gx, py - gy) < Config.BAGNASKIZ.RADIUS + 0.35:
			_bump_cooldown = Config.BAGNASKIZ.BUMP_COOLDOWN
			return "bump"
		return ""
