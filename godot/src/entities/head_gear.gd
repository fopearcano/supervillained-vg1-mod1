## Port of src/entities/headGear.ts
## The bucket (1.1) or the great helm (2.1) on Zampanò's head: an entity of its own, right after
## him in the depth order, that slides down over his eyes as the visor rises (host.visor), rattles
## while he walks, and comes off at the end: knocked away to tumble across the lane and lie there
## (the bucket), or lifted off to fade (the helm).
##
## (The TS interface HeadGearHost is any object with `player` (a Zampano), `visor` (0..STORY.VISOR.MAX) and `world`
## (an object with `map`, a GameMap, or null): the StoryScene is one, a test gives a stand-in. It is held through a
## WeakRef (the scene holds the world that holds this entity: a reference back would be a cycle Godot never frees) and
## read as a Variant. `kind` is a VisorStyle ("bucket" | "helmet"); a Point a SvProjection.Vec2 (null: the TS null);
## the TS Mode a String. The sprite and the shadow are Sprite2Ds (PIXI's `new Sprite(texture)`:
## `Entity.texture_sprite`). A node's position, rotation and alpha are float32 and the TS reads its own back (`fromX =
## sprite.x`, `spinFrom = sprite.rotation`): the doubles set are kept, `_sprite_x`, `_sprite_y`, `_sprite_rotation`,
## `_sprite_alpha`, `_shadow_alpha` (Godot-only), and PIXI's `sprite.texture.frame.width` is the frame of the texture
## shown (`_sprite_tex.region.w`). Renamed (GDScript names): `liftOff` is `lift_off`; the private `sprite`, `shadow`,
## `rest`, `mode`, `t`, `clock`, `dirX`, `dirY`, `fromX`, `fromY`, `spinFrom`, `spinTo`, `pose`, `input`, `host`,
## `wear`, `lyingY`, `slide`, `tumble`, `roll`, `lift` are `_sprite`, `_shadow`, `_rest`, `_mode`, `_t`, `_clock`,
## `_dir_x`, `_dir_y`, `_from_x`, `_from_y`, `_spin_from`, `_spin_to`, `_pose`, `_input`, `_host`, `_wear`, `_lying_y`,
## `_slide`, `_tumble`, `_roll`, `_lift`; the module's SPRITE_OF is the constant `SPRITE_OF`.)
class_name HeadGear
extends Entity

const SPRITE_OF: Dictionary[String, String] = {"bucket": "sandBucket", "helmet": "bigHelm"}

var _sprite: Sprite2D
var _shadow: Sprite2D
var _rest: float
var _mode: String = "worn"
var _t: float = 0.0
## Walking clock for the rattle.
var _clock: float = 0.0
## Which way it flies (a unit vector on the grid).
var _dir_x: float = 0.0
var _dir_y: float = 0.0
var _from_x: float = 0.0
var _from_y: float = 0.0
## The tumble turns the sprite from spin_from to spin_to (radians; not Container.angle, in degrees).
var _spin_from: float = 0.0
var _spin_to: float = 0.0
var _pose: HeadGearPose.GearPose = HeadGearPose.GearPose.new(0.0, 0.0, 0.0)
var _input: HeadGearPose.WornInput
var _host_ref: WeakRef
## A VisorStyle. (readonly)
var kind: String
## Godot-only: the texture the sprite shows, and the doubles set on the sprite and the shadow (see the header).
var _sprite_tex: Textures.Tex
var _sprite_x: float = 0.0
var _sprite_y: float = 0.0
var _sprite_rotation: float = 0.0
var _sprite_alpha: float = 1.0
var _shadow_alpha: float = 1.0


func _init(p_host: Object, p_kind: String) -> void:
	_host_ref = weakref(p_host)
	kind = p_kind
	var key: String = SPRITE_OF[p_kind]
	_rest = Manifest.GEAR_FIT[key].rest
	_shadow = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowSmall")))
	_shadow.visible = false
	_sprite_tex = Textures.textures.get_tex(Manifest.sprite_name(key))
	_sprite = Entity.texture_sprite(_sprite_tex)
	# sprite.roundPixels = true: the logical view snaps.
	add_child(_shadow)
	add_child(_sprite)
	# Just after him in the depth order: over his head, under whatever stands in front of him.
	depth_bias = 0.001
	cull_box = Depth.Rect.new(-20, -54, 40, 58)
	var p: Zampano = _host.player
	set_grid_position(p.gx, p.gy)
	_input = HeadGearPose.WornInput.new(Manifest.head_fit(p.animator.key), "S", false, _rest, 0.0, 1.0, 1.0, 0.0, 0.0)
	_wear(0)


## The host (the story scene, or a test's stand-in).
var _host: Variant:
	get:
		return _host_ref.get_ref()


var worn: bool:
	get:
		return _mode == "worn"


func update(dt: float) -> void:
	if _mode == "worn":
		_wear(dt)
	elif _mode == "tumble":
		_tumble(dt)
	elif _mode == "roll":
		_roll(dt)
	elif _mode == "lift":
		_lift(dt)


func _wear(dt: float) -> void:
	var host: Variant = _host
	var p: Zampano = host.player
	gx = p.gx
	gy = p.gy
	z = p.z
	var a: Entity.CharacterAnimator = p.animator
	var walking: float = JsMath.min(1, p.stride_speed / Config.PLAYER.WALK_SPEED)
	_clock += dt * walking
	const G := Config.STORY.HEAD_GEAR
	var i: HeadGearPose.WornInput = _input
	i.fit = Manifest.head_fit(a.key)
	i.dir = a.dir
	i.sniffing = a.anim == "sniff"
	i.down = float(host.visor) / Config.STORY.VISOR.MAX
	i.scale_x = p.squash_x
	i.scale_y = p.squash_y
	i.offset_x = p.tremble_x
	i.rattle = JsMath.sin(_clock * G.JIGGLE_RATE) * G.JIGGLE * walking
	var pose: HeadGearPose.GearPose = HeadGearPose.worn_pose(i, _pose)
	_set_sprite_position(pose.x, pose.y)
	_set_sprite_rotation(pose.rotation)


## Knocked off: flies away from `from` (or to his left on the screen), spinning.
func knock(from: SvProjection.Vec2) -> void:
	var dx: float = gx - from.x if from != null else -1.0
	var dy: float = gy - from.y if from != null else 1.0
	var length: float = JsMath.hypot(dx, dy)
	if length == 0.0 or is_nan(length):
		length = 1.0
	_dir_x = dx / length
	_dir_y = dy / length
	_from_x = _sprite_x
	_from_y = _sprite_y
	# It spins the way it flies on the screen and lands on its side.
	var side: float = 1.0 if SvProjection.grid_vec_to_screen(dx, dy).x >= 0 else -1.0
	_spin_from = _sprite_rotation
	_spin_to = side * (Config.STORY.HEAD_GEAR.TUMBLE.TURNS * 2 * PI + PI / 2)
	_shadow.visible = true
	_mode = "tumble"
	_t = 0


## Lifted off: rises and fades away.
func lift_off() -> void:
	_from_y = _sprite_y
	_mode = "lift"
	_t = 0


## Px above the ground of the sprite's anchor while it lies on its side.
var _lying_y: float:
	get:
		return -floorf(_sprite_tex.region.w / 2.0) + 1


## Moves it along its way at `speed` tiles/s; hedges and walls stop it.
func _slide(dt: float, speed: float) -> void:
	var w: Variant = _host.world
	var map: GameMap = w.map if w != null else null
	if map == null or speed <= 0:
		return
	var r: GameMap.MoveResult = map.move_circle(gx, gy, _dir_x * speed * dt, _dir_y * speed * dt,
		Config.STORY.HEAD_GEAR.TUMBLE.RADIUS)
	gx = r.x
	gy = r.y


func _tumble(dt: float) -> void:
	const T := Config.STORY.HEAD_GEAR.TUMBLE
	_t += dt
	var f: float = JsMath.min(1, _t / T.FLIGHT)
	_slide(dt, T.DIST / T.FLIGHT)
	# From his head down to the ground along an arc, the shadow under it.
	_set_sprite_position(JsMath.round(_from_x * (1 - f)),
		JsMath.round(_from_y + (_lying_y - _from_y) * f - T.HEIGHT * 4 * f * (1 - f)))
	# Spin angles snap to steps (pixel art keeps its pixels).
	var a: float = _spin_from + (_spin_to - _spin_from) * f
	_set_sprite_rotation(JsMath.round(a / T.SPIN_STEP) * T.SPIN_STEP)
	_shadow_alpha = 0.4 + 0.5 * f
	_shadow.modulate.a = _shadow_alpha
	if f >= 1:
		_mode = "roll"
		_t = 0


func _roll(dt: float) -> void:
	const T := Config.STORY.HEAD_GEAR.TUMBLE
	_t += dt
	var f: float = JsMath.min(1, _t / T.ROLL_TIME)
	# On its side it rolls on, slowing down, rocking less and less.
	_slide(dt, ((2 * T.ROLL) / T.ROLL_TIME) * (1 - f))
	var rock: float = JsMath.sin(_t * T.ROCK_RATE) * T.ROCK * (1 - f)
	_set_sprite_rotation(_spin_to + JsMath.round(rock / Config.STORY.HEAD_GEAR.TILT_STEP) * Config.STORY.HEAD_GEAR.TILT_STEP)
	if f >= 1:
		_set_sprite_rotation(_spin_to)
		_mode = "lying"


func _lift(dt: float) -> void:
	const L := Config.STORY.HEAD_GEAR.LIFT
	_t += dt
	var f: float = JsMath.min(1, _t / L.TIME)
	_set_sprite_position(_sprite_x, JsMath.round(_from_y - L.HEIGHT * f * (2 - f)))
	_sprite_alpha = 1 - f
	_sprite.modulate.a = _sprite_alpha
	if f >= 1:
		_sprite.visible = false
		_mode = "gone"


## Godot-only: PIXI's `sprite.position.set(x, y)` (the doubles kept).
func _set_sprite_position(x: float, y: float) -> void:
	_sprite_x = x
	_sprite_y = y
	_sprite.position = Vector2(x, y)


## Godot-only: PIXI's `sprite.rotation = r` (the double kept).
func _set_sprite_rotation(r: float) -> void:
	_sprite_rotation = r
	_sprite.rotation = r


## Godot-only (tests, traces): the sprite's place, turn and alpha, the shadow's shown and alpha, the mode, as set.
func debug_pose() -> Dictionary:
	return {"mode": _mode, "x": _sprite_x, "y": _sprite_y, "rotation": _sprite_rotation, "alpha": _sprite_alpha,
		"visible": _sprite.visible, "shadow": _shadow.visible, "shadowAlpha": _shadow_alpha}
