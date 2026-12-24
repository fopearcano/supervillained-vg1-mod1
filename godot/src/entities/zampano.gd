## Port of src/entities/zampano.ts
class_name Zampano
extends Entity
## Zampanò: the player's dog. His movement (`update_movement`: velocity smoothed towards what the stick asks for,
## terrain, run and energy, knockback, collision, facing) and his drawing (`_update_animation`: the clip, the squash
## spring, the blink, the tint, the tremble, the saddle) as the TS splits them.
##
## Godot: a ZState and an AnimName are Strings; a Dir8 is a String. The TS getters (`mounted`, `controllable`,
## `moving`, `travel`, `strideSpeed`, `ahead`, `squashX`, `squashY`, `trembleX`, `canRun`) are read-only properties
## (`stride_speed`, `squash_x`, ...); `travel` is a `Stride.Travel`, `ahead` an `SvProjection.Vec2`. The private
## members are `_run_wanted`, `_squash`, `_squash_vel`, `_fetch_dir`, `_intent_x`, `_intent_y`, `_analog_intent`,
## `_idle_time`, `_action_clip`, `_body_scale_x`, `_body_scale_y`, `_body_shift_x`, `_steed`, `_terrain_factor`,
## `_update_animation`. `_run_wanted` holds what the TS's `boolean | 'scripted'` does: a bool, or the String
## "scripted". The TS's `undefined` action clip and `null` energy event are "". PIXI `alpha` of a sprite is its
## `modulate.a`, `tint` its `self_modulate`.

## Zampanò's action states. 'free' = controlled by the player.
## Some actions keep control (bark, eat), others lock movement for their duration.
## (The TS type ZState: "free", "pee", "poop", "bark", "eat", "sniff", "fetch", "hurt", "scared", "drink", "exit".)
const LOCKS_MOVEMENT: Dictionary[String, bool] = {
	"free": false,
	"bark": false,
	"eat": false,
	## Nose to a thing (the One-Dog Band's finds in the story).
	"sniff": false,
	"pee": true,
	"poop": true,
	"fetch": true,
	"hurt": true,
	## Frozen with fright (the band's ambush in the Green Zone).
	"scared": true,
	"drink": true,
	"exit": true,
}

const STATE_ANIM: Dictionary[String, String] = {
	"pee": "pee",
	"poop": "poop",
	"bark": "bark",
	"eat": "eat",
	"sniff": "sniff",
	"fetch": "fetch",
	"hurt": "hurt",
	"scared": "hurt",
	"drink": "eat",
}

## Terrain speed multipliers.
const TERRAIN_SPEED: Dictionary[int, float] = {
	Tiles.Ground.TALL_GRASS: 0.85,
	Tiles.Ground.WATER: 0.8,
}
const BUSH_SPEED: float = 0.7

var animator: Entity.CharacterAnimator
var shadow: Sprite2D
## Grid-space velocity (tiles/s): what the stick asks for (scripts read it).
var vx: float = 0.0
var vy: float = 0.0
## What he actually moved in the last step, per second (grid, tiles/s): see `travel`.
var motion_x: float = 0.0
var motion_y: float = 0.0
## A wall or a solid prop held him back in the last step.
var held_back: bool = false
var facing: String = "N"
var state: String = "free"
var state_time: float = 0.0
var state_duration: float = 0.0
var running: bool = false
## Extra velocity applied by the world this step (e.g. ball magnet), tiles/s.
var push_x: float = 0.0
var push_y: float = 0.0
## Knockback velocity, decays over time.
var knock_x: float = 0.0
var knock_y: float = 0.0
var invulnerable: float = 0.0
## Story: movement speed multiplier (bogs, thirst...).
var speed_mul: float = 1.0
## Story: walking pace only (nerve scenes).
var no_run: bool = false
## Running spends energy; empty = no running until it recovers (see ENERGY).
var energy: Needs.Energy = Needs.Energy.new()
## What the energy meter did this step ('empty' when he just got tired; "" for the TS's null).
var energy_event: String = ""
## RUN is held (true), or a script makes him run without spending energy ("scripted").
var _run_wanted: Variant = false
## Squash & stretch spring (positive = stretched tall).
var _squash: float = 0.0
var _squash_vel: float = 0.0
## Scripted run direction while fetching.
var _fetch_dir: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
var _intent_x: float = 0.0
var _intent_y: float = 0.0
## The intent comes from a thumb on the joystick: his facing gets hysteresis (PLAYER.FACING_HYSTERESIS).
var _analog_intent: bool = false
## Seconds at rest (for seated idle and sniffing).
var _idle_time: float = 0.0
## An AnimName, or "" (the TS's undefined).
var _action_clip: String = ""
## What the step last wrote to his body: its squash scale and its tremble offset (px).
var _body_scale_x: float = 1.0
var _body_scale_y: float = 1.0
var _body_shift_x: float = 0.0


## `skin`: a CharacterKey.
func _init(p_gx: float, p_gy: float, skin: String = "zampano") -> void:
	animator = Entity.CharacterAnimator.new(skin)
	shadow = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadow")))
	shadow.modulate.a = 0.9
	add_child(shadow)
	add_child(animator.sprite)
	set_grid_position(p_gx, p_gy)
	cull_box = Depth.Rect.new(-15, -32, 30, 35)

## The horse he rides (7.3, the charge), drawn under him; null on foot (everywhere else).
var _steed: Steed = null

## Puts him on a horse in these colours: it canters under him, he sits in the saddle. (`scheme`: a SteedScheme.)
func mount(scheme: String) -> void:
	if _steed != null:
		return
	_steed = Steed.new(scheme)
	add_child(_steed)
	move_child(_steed, shadow.get_index() + 1)
	shadow.visible = false
	cull_box = Depth.Rect.new(-26, -62, 52, 66)

## Off the horse, on his own feet again.
func dismount() -> void:
	if _steed == null:
		return
	# steed.destroy({ children: true }): out of his children now, freed at the end of the frame.
	remove_child(_steed)
	_steed.queue_free()
	_steed = null
	shadow.visible = true
	cull_box = Depth.Rect.new(-15, -32, 30, 35)
	animator.sprite.position.y = 0

var mounted: bool:
	get:
		return _steed != null

## Swaps the costume (plain, knight). (`skin`: a CharacterKey.)
func set_skin(skin: String) -> void:
	animator.key = skin
	animator.play(animator.anim, facing, true)
	animator.speed = 1.0
	animator.update(0)

## The shield is up (story fights): slower, no running, facing held (story/walk/combat.gd).
var guarding: bool = false

var controllable: bool:
	get:
		return not LOCKS_MOVEMENT[state]

var moving: bool:
	get:
		return JsMath.hypot(vx, vy) > Config.PLAYER.MOVING_SPEED

## The last step: velocity, actual motion, whether a wall held him back, knockback (systems/player/stride.gd).
var travel: Stride.Travel:
	get:
		return Stride.Travel.new(vx, vy, motion_x, motion_y, held_back, JsMath.hypot(knock_x, knock_y))

## The speed his legs show (tiles/s): pushed into a wall he does not walk on the spot.
var stride_speed: float:
	get:
		return Stride.stride_speed(travel)

## Where he is heading, for the camera's look-ahead (grid, not normalised).
var ahead: SvProjection.Vec2:
	get:
		return Stride.ahead_vector(travel)

## His body's horizontal squash scale, as the last step set it (the head gear follows it).
var squash_x: float:
	get:
		return _body_scale_x

## His body's vertical squash scale, as the last step set it.
var squash_y: float:
	get:
		return _body_scale_y

## His body's tremble offset in px (scared), as the last step set it.
var tremble_x: float:
	get:
		return _body_shift_x

## Movement intent from the joystick/keyboard, in SCREEN space (magnitude 0..1), and whether
## RUN is held. Scripted runs ("scripted") don't spend energy. `analog`: it comes from a thumb on
## the joystick (Input.moveAnalog), whose wobble his facing ignores. (`run`: a bool or "scripted".)
func set_intent(mx: float, my: float, run: Variant = false, analog: bool = false) -> void:
	_intent_x = mx
	_intent_y = my
	_run_wanted = run
	_analog_intent = analog

## RUN would work now: not a walking-pace scene and not tired.
var can_run: bool:
	get:
		return not no_run and (_steed != null or energy.can_run)

## `p_state`: a ZState; `clip`: an AnimName, or "" (the TS's undefined).
func start_action(p_state: String, duration: float, clip: String = "") -> void:
	state = p_state
	state_time = 0.0
	state_duration = duration
	_action_clip = clip if clip != "" and Manifest.CHARACTERS[animator.key].anims.has(clip) else ""
	var anim: String = _action_clip if _action_clip != "" else STATE_ANIM.get(p_state, "")
	if anim != "":
		animator.play(anim, facing, true)
	if p_state == "fetch":
		var g: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(facing)
		_fetch_dir = SvProjection.Vec2.new(g.x, g.y)

## Damped-spring squash: amount > 0 stretches, < 0 squashes.
func bump(amount: float) -> void:
	_squash_vel += amount * 30

func knockback(dx: float, dy: float, speed: float) -> void:
	# `Math.hypot(dx, dy) || 1`: 0 and NaN take 1.
	var length: float = JsMath.hypot(dx, dy)
	if length == 0.0 or is_nan(length):
		length = 1.0
	knock_x = (dx / length) * speed
	knock_y = (dy / length) * speed

## Bounced off something solid that is not on the map (someone standing in a gap): the motion
## into it stops and he is knocked back along (nx, ny), the way out, faster than he can run.
func bounce(nx: float, ny: float) -> void:
	var length: float = JsMath.hypot(nx, ny)
	if length == 0.0 or is_nan(length):
		length = 1.0
	var ux: float = nx / length
	var uy: float = ny / length
	var into: float = vx * ux + vy * uy
	if into < 0:
		vx -= into * ux
		vy -= into * uy
	knockback(ux, uy, Config.PLAYER.RUN_SPEED * Config.PLAYER.BOUNCE)

## `dir`: a Dir8.
func face(dir: String) -> void:
	facing = dir
	animator.dir = dir

func update_movement(dt: float, map: GameMap) -> void:
	state_time += dt
	if invulnerable > 0:
		invulnerable -= dt
	if state != "free" and state_time >= state_duration:
		state = "free"
		_action_clip = ""

	# Desired velocity
	var tx: float = 0.0
	var ty: float = 0.0
	running = false
	if controllable:
		var mag: float = JsMath.min(1.0, JsMath.hypot(_intent_x, _intent_y))
		if mag > 0.01:
			var dir: SvProjection.Vec2 = SvProjection.screen_dir_to_grid(_intent_x, _intent_y)
			# runWanted === 'scripted' || (runWanted && canRun): "scripted" is the only truthy value besides true.
			var scripted: bool = _run_wanted is String and _run_wanted == "scripted"
			running = not guarding and (scripted or (_run_wanted is bool and _run_wanted and can_run))
			var guard: float = Config.COMBAT.SHIELD.SPEED if guarding else 1.0
			var speed: float = (Config.PLAYER.RUN_SPEED if running else Config.PLAYER.WALK_SPEED * JsMath.min(1.0, mag / 0.55)) * speed_mul * guard
			var terrain: float = _terrain_factor(map)
			tx = dir.x * speed * terrain
			ty = dir.y * speed * terrain
	elif state == "fetch":
		# Run out and come back: direction flips halfway through.
		var half: float = 1.0 if state_time < state_duration * 0.5 else -1.0
		tx = _fetch_dir.x * Config.PLAYER.RUN_SPEED * 0.9 * half
		ty = _fetch_dir.y * Config.PLAYER.RUN_SPEED * 0.9 * half
		running = true
	# Ridden (7.3), the horse gathers and sheds its speed slowly.
	var gather: bool = JsMath.hypot(tx, ty) > JsMath.hypot(vx, vy)
	var rate: float
	if _steed != null:
		rate = Config.STORY.RIDE.ACCEL if gather else Config.STORY.RIDE.DECEL
	else:
		rate = Config.PLAYER.ACCEL if gather else Config.PLAYER.DECEL
	var k: float = 1 - JsMath.exp(-rate * dt)
	vx += (tx - vx) * k
	vy += (ty - vy) * k

	# Knockback decays
	var kd: float = JsMath.exp(-9 * dt)
	knock_x *= kd
	knock_y *= kd

	var mx: float = (vx + push_x + knock_x) * dt
	var my: float = (vy + push_y + knock_y) * dt
	push_x = 0.0
	push_y = 0.0
	var x0: float = gx
	var y0: float = gy
	held_back = false
	if mx != 0.0 or my != 0.0:
		# Push-out collision: he slides along walls and rounds the corners that jut out.
		var r: GameMap.MoveResult = map.slide_circle(gx, gy, mx, my, Config.PLAYER.RADIUS)
		gx = r.x
		gy = r.y
		held_back = r.blocked
	motion_x = (gx - x0) / dt if dt > 0 else 0.0
	motion_y = (gy - y0) / dt if dt > 0 else 0.0

	# Energy: spent only by running the player asked for; recovers otherwise.
	# Ridden, the horse does the running: no energy spent.
	var activity: String
	if not moving:
		activity = "idle"
	elif running and _run_wanted is bool and _run_wanted == true and _steed == null:
		activity = "run"
	else:
		activity = "walk"
	energy_event = energy.update(dt, activity)

	# Facing follows where he goes: the velocity, or the way a wall makes him slide (but not while
	# knocked back, nor behind a raised shield).
	if state != "hurt" and not guarding and (state == "fetch" or controllable):
		var f: SvProjection.Vec2 = Stride.facing_vector(travel)
		if f != null and _analog_intent and controllable:
			facing = SvProjection.dir_from_grid_vector_sticky(f.x, f.y, facing, Config.PLAYER.FACING_HYSTERESIS.BAND,
				Config.PLAYER.FACING_HYSTERESIS.EXACT_CLEAR)
		elif f != null:
			facing = SvProjection.dir_from_grid_vector(f.x, f.y, facing)

	_update_animation(dt)

## He sits down where he stands, now (left alone he would sit after IDLE_PHASE_TIME).
func sit_down() -> void:
	_idle_time = JsMath.max(_idle_time, Config.PLAYER.IDLE_PHASE_TIME)

func _terrain_factor(map: GameMap) -> float:
	var i: int = floori(gx)
	var j: int = floori(gy)
	var prop: GameMap.MapProp = map.prop_at(i, j)
	if prop != null and prop.kind == "bush":
		return BUSH_SPEED
	return TERRAIN_SPEED.get(map.ground_at(i, j), 1.0)

func _update_animation(dt: float) -> void:
	# The legs follow where he goes: pushed into a hedge he stands, sliding along it they slow down.
	var speed: float = stride_speed
	var clips: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS[animator.key].anims
	var has_seated_idle: bool = clips.has("sit")
	var anim: String
	var state_anim: String = _action_clip if _action_clip != "" else STATE_ANIM.get(state, "")
	if state_anim != "" and state != "free":
		anim = state_anim
		# Eating/barking while walking keeps the legs moving.
		if anim != "slash" and (state == "eat" or state == "bark" or state == "sniff") and speed > Config.PLAYER.ACTION_LEGS_SPEED and state_time > Config.PLAYER.ACTION_LEGS_AFTER:
			anim = "run" if running else "walk"
	elif speed > Config.PLAYER.WALK_SPEED * Config.PLAYER.RUN_ANIM_RATIO:
		anim = "run"
	elif speed > Config.PLAYER.MOVING_SPEED:
		anim = "walk"
	elif guarding and clips.has("guard"):
		anim = "guard"
	# Standing still while out of breath (energy emptied): panting.
	elif energy.exhausted:
		anim = "tired"
	else:
		var phase: float = floorf(_idle_time / Config.PLAYER.IDLE_PHASE_TIME)
		if has_seated_idle:
			anim = "idle" if phase == 0 else ("sit" if JsMath.rem(phase, 2.0) == 1 else "sniff")
		else:
			anim = "sniff" if JsMath.rem(phase, 2.0) == 1 else "idle"
	# Rest counts from the end of an action too (a pee, a bark): he stands, then sits. Pushing into a
	# wall is not rest (the velocity, not the stride): he stands there, he does not sit down.
	_idle_time = 0.0 if JsMath.hypot(vx, vy) > Config.PLAYER.MOVING_SPEED or state != "free" else _idle_time + dt
	var drawn: String = facing
	if _steed != null:
		# In the saddle: the horse canters as fast as he goes, turned the way he goes across the
		# screen; he sits facing the same side (and still barks).
		_steed.step(dt, speed, (motion_x - motion_y) * 16)
		drawn = "E" if _steed.facing_right else "W"
		if state != "bark":
			anim = "sit" if has_seated_idle else "idle"
	animator.play(anim, drawn)
	var def: Manifest.AnimDef = animator.definition
	# Fit the authored holds to the existing action timer, including the final standing pose.
	if anim == state_anim and not def.frame_durations_ms.is_empty() and state_duration > 0:
		animator.speed = AnimationTiming.animation_duration(def) / state_duration
	else:
		animator.speed = JsMath.max(Config.PLAYER.WALK_ANIM_MIN_RATE, speed / Config.PLAYER.WALK_SPEED) if anim == "walk" else 1.0
	animator.update(dt)

	# Squash & stretch spring
	var stiffness: float = 240
	var damping: float = 14
	_squash_vel += (-stiffness * _squash - damping * _squash_vel) * dt
	_squash += _squash_vel * dt
	var s: float = JsMath.max(-0.35, JsMath.min(0.35, _squash))
	_body_scale_x = 1 - s * 0.6
	_body_scale_y = 1 + s
	animator.sprite.scale = Vector2(_body_scale_x, _body_scale_y)
	# Hurt blink
	animator.sprite.modulate.a = 0.35 if invulnerable > 0 and JsMath.rem(floorf(invulnerable * 12), 2.0) == 0 else 1.0
	# Hurt: red. Scared: pale, and he trembles on the spot.
	animator.sprite.self_modulate = Color.hex(0xff8080ff) if state == "hurt" else (Color.hex(0xd4e0ffff) if state == "scared" else Color.hex(0xffffffff))
	_body_shift_x = (1.0 if JsMath.rem(floorf(state_time * 26), 2.0) == 0 else -1.0) if state == "scared" else 0.0
	animator.sprite.position.x = _body_shift_x
	if _steed != null:
		var seat: SvProjection.Vec2 = _steed.saddle
		animator.sprite.position.x += seat.x
		animator.sprite.position.y = seat.y
