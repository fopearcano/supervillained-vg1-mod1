## Port of src/entities/actor.ts
class_name Actor
extends Entity
## A scripted character of the walks and the story's stages (the cast, the 120 px men, the special figures): its
## behaviour (idle, patrol, chase, flee, follow with or without a trail, wander, flail, goto, fly), moved in straight
## lines through GameMap.move_circle; its sight, knockback, red flash, emotes and actions (`play_action`), sitting
## after 3 s still, and the horse it may ride (7.3).
##
## Godot: the TS types `SpecialFigure`, `Who` and `Dir8` are Strings; a `Point` is an `SvProjection.Vec2`; `Sight` is
## the inner class `Actor.Sight` (its `range` is `sight_range`: `range` is a GDScript global). A `Behavior` is a
## Dictionary with the TS's keys, camelCase, as the TS's object literals hold them: `"kind"` (a String) and the kind's
## own (`"face"`, `"points"` an Array of Vec2, `"speed"`, `"pause"`, `"radius"`, `"home"`, `"leash"`, `"stopAt"`,
## `"target"` an Entity, `"distance"`, `"side"`, `"trail"`, `"center"`, `"to"`, `"run"`, `"keepAway"`, `"avoid"`); an optional
## key the TS leaves undefined is absent (or null), and is read as the TS reads it (`??`, truthiness). The behaviour is
## kept by reference, as in the TS (a script may change its `speed` while it runs). The constructor's `name` is the
## PIXI label (`label`, not Node's `name`). `foe` is a CombatRules.Foe (the stub of phase 05: no foe exists before 08).
##
## The private members are `_`-prefixed and snake_case (`_knock_x`, `_hit_flash`, `_patrol_index`, `_pause_left`,
## `_wander_target`, `_wander_held`, `_think`, `_flee_dir`, `_trail`, `_trail_via`, `_trail_look`, `_time`, `_special`,
## `_radius`, `_emote_left`, `_emote_anim`, `_action_locks_movement`, `_idle_seconds`, `_foot_shadow`, `_steed`,
## `_rider_mask`, `_foot_box`; the methods `_seat`, `_animate`, `_follow_trail`, `_wander_spot`, `_begin_action`); the
## getter `mounted` is a read-only property. The closure `toward` of `step`, which writes the step's `vx`, `vy`, is the
## method `_toward` writing into a Vec2 the step holds (godot/CLAUDE.md, rule 7).
##
## Drawing: a PIXI `tint` is `self_modulate`, `alpha` is `modulate.a`; a special figure's sprite keeps its first
## texture's anchor fraction when it changes frame (`_special_fx`, `_special_fy`). The rider's mask (the TS's Graphics
## rectangle (-80, -240, 160, 240) at (0, saddle y + MAN_THIGH), set as the sprite's mask) is the inner class
## `Actor.RiderMask` (its place only: no node), applied as a region of the sprite's texture (`_apply_rider_mask`): the
## rows (and columns) of the frame inside the rectangle, as PIXI's stencil shows them (the sprite, its place and the
## cut are whole pixels). The rectangle's left, top and right edges lie outside every man's frame on the horse (its
## bottom edge is the cut), so the region starts at the frame's top-left and the sprite's offset stays the animator's.
## PIXI applies a mask when it draws: the region is set again at each `sync` (and at once by `mount`, `dismount`), from
## the doubles `_seat` placed the sprite at (`_sprite_x`, `_sprite_y`: a node's position is float32). `screen_rect` is
## not overridden (World.render writes Entity's out).

## Figures that are not animals: drawn from single sprites (the TS's SPECIAL_FRAMES: frames per figure).
const SPECIAL_FRAMES: Dictionary[String, int] = {"fortune": 2, "falcon": 2, "stag": 1}

## A cast member's screen box (px from its feet) and its body's radius (tiles), the dogs' size. (The TS's
## `CAST_BOX ... as const`: never changed, copied where used.)
static var CAST_BOX: Depth.Rect = Depth.Rect.new(-15, -32, 30, 35)
const CAST_RADIUS: float = 0.25

## A sight cone (the TS interface Sight).
class Sight extends RefCounted:
	## The TS's `range` (tiles).
	var sight_range: float
	## Half-angle of the cone (radians).
	var half_angle: float

	func _init(p_sight_range: float = 0.0, p_half_angle: float = 0.0) -> void:
		sight_range = p_sight_range
		half_angle = p_half_angle

## A mounted man's mask (the TS's `new Graphics().rect(-80, -240, 160, 240).fill(0xffffff)`, a child of the actor):
## its rectangle, from its place (`x`, `y`: the TS's `riderMask.position`).
class RiderMask extends RefCounted:
	const RECT_X: float = -80
	const RECT_Y: float = -240
	const RECT_W: float = 160
	const RECT_H: float = 240
	var x: float = 0.0
	var y: float = 0.0


var animator: Entity.CharacterAnimator = null
var sprite: Sprite2D
## A Behavior (see the top): the TS's `{ kind: 'idle' }` by default.
var behavior: Dictionary = {"kind": "idle"}
## Grid-space facing (unit vector).
var facing: SvProjection.Vec2 = SvProjection.Vec2.new(0, 1)
var sight: Sight = null
## Touching Zampanò counts as being caught (stealth / evasion scenes).
var hostile: bool = false
## Detection level 0..1 (sight cones fill it).
var alert: float = 0.0
## In a fight (story/walk/combat.ts): HP, stagger, swing. Null for everyone else.
var foe: CombatRules.Foe = null
## Pushed back by a blow or a bark (tiles/s, decaying).
var _knock_x: float = 0.0
var _knock_y: float = 0.0
## Seconds left of the red flash of a blow.
var _hit_flash: float = 0.0
## Arrived at a 'goto' target.
var arrived: bool = false
var speed_scale: float = 1.0
var _patrol_index: int = 0
var _pause_left: float = 0.0
var _wander_target: SvProjection.Vec2 = null
## Seconds a wanderer has been held back on its way (STORY.WANDER.STUCK).
var _wander_held: float = 0.0
var _think: float = 0.0
var _flee_dir: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
## A trail follower's record of its target's last positions, oldest first, and where it heads.
var _trail: Array[SvProjection.Vec2] = []
var _trail_via: SvProjection.Vec2 = null
var _trail_look: float = 0.0
var _time: float = SvRandom.random() * 10
## A SpecialFigure, or "" (the TS's null).
var _special: String
var _radius: float = CAST_RADIUS
var _emote_left: float = 0.0
## An AnimName.
var _emote_anim: String = "bark"
var _action_locks_movement: bool = false
var _idle_seconds: float = 0.0
## His shadow on foot (the horse brings its own).
var _foot_shadow: Sprite2D
## The horse he rides (7.3), drawn under him; null on foot.
var _steed: Steed = null
## A mounted man's mask: what of him shows above the saddle.
var _rider_mask: RiderMask = null
## His box on foot, kept while he rides.
var _foot_box: Depth.Rect = null
## The PIXI label: its name in the scene (the constructor's `name`).
var label: String
## A Who: a CharacterKey or a SpecialFigure.
var who: String
## Godot-only: a special figure's anchor as a fraction of its first texture's size (PIXI keeps it so).
var _special_fx: float = 0.0
var _special_fy: float = 0.0
## Godot-only: the doubles `_seat` (and `dismount`) placed the sprite at (its node position is float32).
var _sprite_x: float = 0.0
var _sprite_y: float = 0.0


## `p_name`: its name in the scene; `p_who`: a Who.
func _init(p_name: String, p_who: String, p_gx: float, p_gy: float) -> void:
	who = p_who
	# Its name in the scene (the Container's label).
	label = p_name
	# A figure bigger than the cast (the Professor) brings its own box and step (CharacterDef.body).
	var body: Manifest.Body = null if p_who == "fortune" or p_who == "falcon" or p_who == "stag" else Manifest.CHARACTERS[p_who].body
	var shadow: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowBig" if p_who == "stag" or body != null else "shadow")))
	add_child(shadow)
	_foot_shadow = shadow
	if p_who == "fortune" or p_who == "falcon" or p_who == "stag":
		_special = p_who
		var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(p_who, 0))
		sprite = Entity.texture_sprite(tex)
		_special_fx = tex.anchor_x / tex.width()
		_special_fy = tex.anchor_y / tex.height()
		add_child(sprite)
		if p_who == "falcon":
			z = 26
			shadow.modulate.a = 0.5
		var h: float = 66.0 if p_who == "fortune" else (46.0 if p_who == "stag" else 12.0)
		cull_box = Depth.Rect.new(-16, -h, 32, h + 4)
		_radius = 0.3
	else:
		_special = ""
		var anim: Entity.CharacterAnimator = Entity.CharacterAnimator.new(p_who)
		animator = anim
		sprite = anim.sprite
		add_child(anim.sprite)
		cull_box = Depth.Rect.new(body.box.x, body.box.y, body.box.w, body.box.h) if body != null else Depth.Rect.new(CAST_BOX.x, CAST_BOX.y, CAST_BOX.w, CAST_BOX.h)
		if body != null:
			_radius = body.radius
			# A man three times the dog's height hides him like a tree: he fades while Zampanò is behind him.
			fadeable = true
	set_grid_position(p_gx, p_gy)

## Puts him on a horse in these colours (7.3): it canters under him; he sits in the saddle. A man
## three times the dog's height (CharacterDef.body) rides a horse his size, his legs hidden by
## its flank (only his body above the saddle shows). (`scheme`: a SteedScheme.)
func mount(scheme: String) -> void:
	if _steed != null or animator == null:
		return
	var man: bool = Manifest.CHARACTERS[animator.key].body != null
	_steed = Steed.new(scheme, Config.STORY.RIDE.MAN_STEED if man else 1.0)
	add_child(_steed)
	move_child(_steed, _foot_shadow.get_index() + 1)
	_foot_shadow.visible = false
	_foot_box = cull_box
	cull_box = Depth.Rect.new(-26 * Config.STORY.RIDE.MAN_STEED, -150, 52 * Config.STORY.RIDE.MAN_STEED, 154) if man else Depth.Rect.new(-26, -62, 52, 66)
	if man:
		# Everything of him above the saddle line (it moves with the saddle: seat()).
		_rider_mask = RiderMask.new()
	# An idle rider placed by a script faces where his behaviour says (it is applied only later).
	var b: Dictionary = behavior
	if b["kind"] == "idle" and _truthy_str(b.get("face")) and b["face"] != "player":
		face(b["face"])
	_steed.face_side(facing.x - facing.y >= 0)
	_seat()
	_apply_rider_mask()

## Off the horse: on his own feet again.
func dismount() -> void:
	if _steed == null:
		return
	# steed.destroy({ children: true }): out of his children now, freed at the end of the frame.
	remove_child(_steed)
	_steed.queue_free()
	_steed = null
	if _rider_mask != null:
		# sprite.mask = null; riderMask.destroy()
		_rider_mask = null
		_apply_rider_mask()
	_foot_shadow.visible = true
	if _foot_box != null:
		cull_box = _foot_box
	_sprite_x = 0.0
	_sprite_y = 0.0
	sprite.position = Vector2(0, 0)

var mounted: bool:
	get:
		return _steed != null

## In the saddle, facing the way the horse does.
func _seat() -> void:
	if _steed == null or animator == null:
		return
	var s: SvProjection.Vec2 = _steed.saddle
	if _rider_mask != null:
		# A man: his hips on the saddle, cut a few px below it.
		_place_sprite(s.x, s.y + Config.STORY.RIDE.MAN_HIP)
		_rider_mask.x = 0.0
		_rider_mask.y = s.y + Config.STORY.RIDE.MAN_THIGH
	else:
		_place_sprite(s.x, s.y)

## `d`: a Dir8.
func face(d: String) -> void:
	facing = SvProjection.dir_to_grid_vector(d)
	if animator != null:
		animator.dir = d

func face_toward(x: float, y: float) -> void:
	var dx: float = x - gx
	var dy: float = y - gy
	var length: float = JsMath.hypot(dx, dy)  # `len` in the TS: a GDScript global
	if length < 1e-3:
		return
	facing = SvProjection.Vec2.new(dx / length, dy / length)

## `b`: a Behavior (see the top).
func set_behavior(b: Dictionary) -> void:
	behavior = b
	arrived = false
	_patrol_index = 0
	_pause_left = 0.0
	_wander_held = 0.0
	_trail = []
	_trail_via = null
	_trail_look = 0.0

## A blow or a bark pushes them away (tiles/s along vx, vy, decaying).
func knock(vx: float, vy: float) -> void:
	_knock_x = vx
	_knock_y = vy

## A short red flash (hit).
func flash(seconds: float = 0.15) -> void:
	_hit_flash = seconds

## Logic step: moves according to the behavior.
func step(dt: float, map: GameMap, player: Entity) -> void:
	_time += dt
	if absf(_knock_x) + absf(_knock_y) > 0.05:
		var r: GameMap.MoveResult = map.move_circle(gx, gy, _knock_x * dt, _knock_y * dt, _radius)
		gx = r.x
		gy = r.y
		var k: float = JsMath.exp(-Config.COMBAT.FOE.KNOCK_DECAY * dt)
		_knock_x *= k
		_knock_y *= k
	if _hit_flash > 0:
		_hit_flash = JsMath.max(0.0, _hit_flash - dt)
		sprite.self_modulate = Color.hex(0xff8080ff) if _hit_flash > 0 else Color.hex(0xffffffff)
	# A fighter staggered or swinging stands its ground, turned to him.
	if foe != null and not foe.routed and (foe.stun > 0 or foe.windup > 0):
		if foe.windup > 0:
			face_toward(player.gx, player.gy)
		_animate(dt, false, false)
		return
	if _action_locks_movement and _emote_left > 0:
		_animate(dt, false, false)
		return
	var b: Dictionary = behavior
	# The TS's `let vx = 0; let vy = 0`, written by `toward` (rule 7: shared by reference).
	var v: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	var running: bool = false
	var dp: float = JsMath.hypot(player.gx - gx, player.gy - gy)
	match str(b["kind"]):
		"idle":
			if b.get("face") == "player":
				face_toward(player.gx, player.gy)
			elif _truthy_str(b.get("face")):
				face(b["face"])
		"patrol":
			if _pause_left > 0:
				_pause_left -= dt
				# Look around while pausing.
				var a: float = JsMath.atan2(facing.y, facing.x) + JsMath.sin(_time * 2) * dt * 1.5
				facing = SvProjection.Vec2.new(JsMath.cos(a), JsMath.sin(a))
			else:
				var points: Array = b["points"]
				var p: SvProjection.Vec2 = points[_patrol_index % points.size()]
				if _toward(v, p, b["speed"]):
					_patrol_index += 1
					_pause_left = _opt(b, "pause", 0.8)
		"chase":
			var home: SvProjection.Vec2 = b["home"] if b.get("home") != null else SvProjection.Vec2.new(gx, gy)
			var from_home: float = JsMath.hypot(player.gx - home.x, player.gy - home.y)
			if dp < b["radius"] and (b.get("leash") == null or from_home < b["leash"]):
				_toward(v, SvProjection.Vec2.new(player.gx, player.gy), b["speed"], _opt(b, "stopAt", 0.3))
				running = true
			else:
				_toward(v, home, b["speed"] * 0.6)
		"flee":
			if dp < b["radius"]:
				_think -= dt
				if _think <= 0:
					_think = 0.2
					_flee_dir = ThreatLogic.flee_direction(map, gx, gy, player.gx, player.gy, _flee_dir, _radius,
						func() -> float: return SvRandom.random())
				v.x = _flee_dir.x * b["speed"]
				v.y = _flee_dir.y * b["speed"]
				running = true
		"follow":
			var t: Entity = b["target"] if b.get("target") != null else player
			var dx: float = t.gx - gx
			var dy: float = t.gy - gy
			var d: float = JsMath.hypot(dx, dy)
			var via: SvProjection.Vec2 = _follow_trail(map, t, dt) if _truthy(b.get("trail")) else null
			var distance: float = b["distance"]
			if via != null and d > distance:
				_toward(v, via, b["speed"] * Config.STORY.TRAIL.CATCH_UP, 0.1)
				running = true
			elif d > distance:
				# Fall in beside the target (side offset perpendicular to the way to it).
				var side: float = _opt(b, "side", 0.0)
				var px: float = -dy / d if d > 0 else 0.0
				var py: float = dx / d if d > 0 else 0.0
				var d_or_1: float = d if _truthy(d) else 1.0
				_toward(v, SvProjection.Vec2.new(t.gx + px * side - (dx / d_or_1) * distance * 0.5, t.gy + py * side - (dy / d_or_1) * distance * 0.5), b["speed"] * JsMath.min(1.6, d / distance), 0.2)
				running = d > distance * 2
		"wander", "flail":
			var fast: bool = b["kind"] == "flail"
			if (_wander_target == null
					or JsMath.hypot(_wander_target.x - gx, _wander_target.y - gy) < 0.3
					or (fast and SvRandom.random() < dt * 1.5)
					or _wander_held > Config.STORY.WANDER.STUCK):
				_wander_target = _wander_spot(map, b["center"], b["radius"])
				_wander_held = 0.0
			if fast or SvRandom.random() > 0.002:
				_toward(v, _wander_target, b["speed"])
			running = fast
		"goto":
			arrived = _toward(v, b["to"], b["speed"])
			running = _truthy(b.get("run"))
		"fly":
			# Always just out of reach, circling its area.
			var away: SvProjection.Vec2 = SvProjection.Vec2.new(gx - player.gx, gy - player.gy)
			var d: float = JsMath.hypot(away.x, away.y)
			if not _truthy(d):
				d = 1.0
			var tx: float = gx
			var ty: float = gy
			if d < b["keepAway"]:
				tx += (away.x / d) * 2
				ty += (away.y / d) * 2
			else:
				tx += JsMath.cos(_time * 0.9) * 0.8
				ty += JsMath.sin(_time * 0.9) * 0.8
			var center: SvProjection.Vec2 = b["center"]
			var from_c: float = JsMath.hypot(tx - center.x, ty - center.y)
			if from_c > b["radius"]:
				tx = center.x + ((tx - center.x) / from_c) * b["radius"]
				ty = center.y + ((ty - center.y) / from_c) * b["radius"]
			var dx: float = tx - gx
			var dy: float = ty - gy
			var l: float = JsMath.hypot(dx, dy)
			if l > 0.05:
				gx += (dx / l) * JsMath.min(l, b["speed"] * dt)
				gy += (dy / l) * JsMath.min(l, b["speed"] * dt)
				facing = SvProjection.Vec2.new(dx / l, dy / l)
			z = 24 + JsMath.sin(_time * 5) * 3
	var vx: float = v.x * speed_scale
	var vy: float = v.y * speed_scale
	if b["kind"] != "fly" and (_truthy(vx) or _truthy(vy)):
		var r: GameMap.MoveResult = map.move_circle(gx, gy, vx * dt, vy * dt, _radius)
		if _truthy(b.get("avoid")):
			r = _step_clear(map, r, vx * dt, vy * dt, b["avoid"])
		var l: float = JsMath.hypot(vx, vy)
		# A wanderer pressed against something on its way (a house, a wall): another spot soon.
		if b["kind"] == "wander" or b["kind"] == "flail":
			var held: bool = JsMath.hypot(r.x - gx, r.y - gy) < l * dt * Config.STORY.WANDER.SLOW
			_wander_held = _wander_held + dt if held else 0.0
		gx = r.x
		gy = r.y
		facing = SvProjection.Vec2.new(vx / l, vy / l)
	_animate(dt, JsMath.hypot(vx, vy) > 0.1, running, vx, vy)

## The TS closure `toward(p, speed, stopAt = 0.15)`: heads for `p`, writing the step's velocity into `v`; true once
## within `stop_at` of it (the velocity then left as it was).
func _toward(v: SvProjection.Vec2, p: SvProjection.Vec2, speed: float, stop_at: float = 0.15) -> bool:
	var dx: float = p.x - gx
	var dy: float = p.y - gy
	var d: float = JsMath.hypot(dx, dy)
	if d <= stop_at:
		return true
	v.x = (dx / d) * speed
	v.y = (dy / d) * speed
	return false

func _animate(dt: float, moving: bool, running: bool, vx: float = 0.0, vy: float = 0.0) -> void:
	var dir: String = SvProjection.dir_from_grid_vector(facing.x, facing.y, animator.dir if animator != null else "S")
	if _steed != null:
		# The horse canters as fast as he goes, turned the way he goes across the screen; he sits
		# in the saddle facing the same side.
		_steed.step(dt, JsMath.hypot(vx, vy), (vx - vy) * 16)
		dir = "E" if _steed.facing_right else "W"
		_seat()
		if animator != null and _emote_left <= 0:
			var has_sit: bool = Manifest.CHARACTERS[animator.key].anims.has("sit")
			animator.speed = 1.0
			animator.play("sit" if has_sit else "idle", dir)
			animator.update(dt)
			return
	if animator != null:
		if _emote_left > 0:
			_emote_left = JsMath.max(0.0, _emote_left - dt)
			_idle_seconds = 0.0
			animator.play(_emote_anim, dir)
		else:
			_action_locks_movement = false
			# An action's own playback rate (the band's sped-up squat) ends with the action.
			animator.speed = 1.0
			_idle_seconds = 0.0 if moving else _idle_seconds + dt
			var has_sit: bool = Manifest.CHARACTERS[animator.key].anims.has("sit")
			animator.play(("run" if running else "walk") if moving else ("sit" if has_sit and _idle_seconds >= 3 else "idle"), dir)
		animator.update(dt)
		return
	var s: String = _special
	var frames: int = SPECIAL_FRAMES[s]
	var f: int = int(JsMath.rem(floorf(_time * (8.0 if s == "falcon" else 2.0)), float(frames)))
	_show_special(Textures.textures.get_tex(Manifest.sprite_name(s, f)))
	# Mirror figures that face left on screen.
	var sx: float = facing.x - facing.y
	if absf(sx) > 0.2:
		sprite.scale.x = -1.0 if sx < 0 else 1.0

## A trail follower: lays the target's trail (a point every STORY.TRAIL.STEP tiles) and, where the
## way straight to the target is not clear, returns the newest point of it reachable straight,
## chosen again every STORY.TRAIL.LOOK seconds or once reached; null where the way is clear or no
## point is reachable (it follows as any follower).
func _follow_trail(map: GameMap, t: Entity, dt: float) -> SvProjection.Vec2:
	var last: SvProjection.Vec2 = _trail[_trail.size() - 1] if not _trail.is_empty() else null
	if last == null or JsMath.hypot(t.gx - last.x, t.gy - last.y) >= Config.STORY.TRAIL.STEP:
		_trail.push_back(SvProjection.Vec2.new(t.gx, t.gy))
		if _trail.size() > Config.STORY.TRAIL.KEEP:
			_trail.pop_front()
	_trail_look -= dt
	var reached: bool = _trail_via != null and JsMath.hypot(_trail_via.x - gx, _trail_via.y - gy) < 0.2
	if reached:
		# Behind it now: the point it reached and the older ones (never sent back to them, as it
		# would be where no newer point is reachable straight for its body).
		var at: int = _trail.find(_trail_via)
		if at >= 0:
			_trail = _trail.slice(at + 1)
	if _trail_look > 0 and not reached:
		return _trail_via
	_trail_look = Config.STORY.TRAIL.LOOK
	_trail_via = null
	if _way_clear(map, t.gx, t.gy):
		return null
	for k: int in range(_trail.size() - 1, -1, -1):
		var p: SvProjection.Vec2 = _trail[k]
		if JsMath.hypot(p.x - gx, p.y - gy) < 0.2:
			continue
		if _way_clear(map, p.x, p.y):
			# What is behind the point it heads for is behind it too.
			_trail = _trail.slice(k)
			_trail_via = p
			return p
	# None reachable straight (it was knocked aside, or a point lies in a column he brushed past):
	# it follows as any follower, sliding round what is in the way.
	return null

## Is the straight way to (x, y) clear for its body, and of what its behaviour keeps out of (`avoid`: (i, j) -> bool, a
## tile it will not step on: 7.5's flames)?
func _way_clear(map: GameMap, x: float, y: float) -> bool:
	if not map.line_clear(gx, gy, x, y, _radius):
		return false
	var avoid: Variant = behavior.get("avoid")
	if not _truthy(avoid):
		return true
	var n: int = maxi(1, ceili(JsMath.hypot(x - gx, y - gy) / 0.25))
	for k: int in range(1, n + 1):
		var u: float = float(k) / float(n)
		if bool((avoid as Callable).call(floori(gx + (x - gx) * u), floori(gy + (y - gy) * u))):
			return false
	return true


## The step `r` kept out of the tiles its behaviour avoids: along one axis or the other instead, or not at all (it may
## always step off such a tile).
func _step_clear(map: GameMap, r: GameMap.MoveResult, dx: float, dy: float, avoid: Callable) -> GameMap.MoveResult:
	if not bool(avoid.call(floori(r.x), floori(r.y))) or bool(avoid.call(floori(gx), floori(gy))):
		return r
	for q: GameMap.MoveResult in [map.move_circle(gx, gy, dx, 0.0, _radius), map.move_circle(gx, gy, 0.0, dy, _radius)]:
		if not bool(avoid.call(floori(q.x), floori(q.y))):
			return q
	return GameMap.MoveResult.new(gx, gy, true)


## The next spot a wanderer heads for, in its disk round `center`: drawn again (STORY.WANDER.TRIES
## at most) while its body would not fit there, inside a house or a wall it could never reach;
## the last one drawn if none fits (it is given up once held back, STORY.WANDER.STUCK). The first
## draw is the one it has always made.
func _wander_spot(map: GameMap, center: SvProjection.Vec2, radius: float) -> SvProjection.Vec2:
	var p: SvProjection.Vec2 = center
	for k: int in int(Config.STORY.WANDER.TRIES):
		var a: float = SvRandom.random() * PI * 2
		var r: float = JsMath.sqrt(SvRandom.random()) * radius
		p = SvProjection.Vec2.new(center.x + JsMath.cos(a) * r, center.y + JsMath.sin(a) * r)
		if not map.circle_blocked(p.x, p.y, _radius):
			break
	return p

## Ends the action or gesture under way at once: its lock on movement and its playback rate too.
func end_action() -> void:
	_emote_left = 0.0
	_action_locks_movement = false
	if animator != null:
		animator.speed = 1.0

## Plays a bark/hurt gesture while allowing the actor's existing movement. (`anim`: "bark" or "hurt".)
func emote(anim: String, seconds: float = 0.6) -> void:
	_begin_action(anim, seconds, false)

## Plays an authored action in place, then resumes the actor's behavior.
## One-shots use their complete clip duration by default; loops play one cycle.
## (`anim`: an AnimName; `seconds`: a float, or null for the TS's undefined.)
func play_action(anim: String, seconds: Variant = null) -> void:
	if animator == null:
		return
	var clip: Manifest.AnimDef = Manifest.CHARACTERS[animator.key].anims.get(anim)
	if clip == null:
		return
	_begin_action(anim, float(seconds) if seconds != null else AnimationTiming.animation_duration(clip), true)

func _begin_action(anim: String, seconds: float, lock_movement: bool) -> void:
	if animator == null or not Manifest.CHARACTERS[animator.key].anims.has(anim):
		return
	if not is_finite(seconds) or seconds <= 0:
		return
	_emote_anim = anim
	_emote_left = seconds
	_action_locks_movement = lock_movement
	_idle_seconds = 0.0
	animator.speed = 1.0
	animator.play(anim, animator.dir, true)

## Places the view at the interpolated position; Godot: then the rider's mask (PIXI applies it as it draws).
func sync(alpha: float) -> void:
	super(alpha)
	_apply_rider_mask()

## Godot-only: the TS `sprite.position.set(x, y)`, keeping the doubles.
func _place_sprite(x: float, y: float) -> void:
	_sprite_x = x
	_sprite_y = y
	sprite.position = Vector2(x, y)

## Godot-only: the rider's mask as a region of the sprite's texture (see the top); none on foot.
func _apply_rider_mask() -> void:
	if _rider_mask == null:
		if sprite.region_enabled:
			sprite.region_enabled = false
		return
	var tex: Texture2D = sprite.texture
	if tex == null:
		return
	var w: float = tex.get_width()
	var h: float = tex.get_height()
	# The rectangle's right and bottom edges in the frame's pixels (the frame is drawn at the sprite's offset, whole
	# pixels: the anchor of a cast frame).
	var right: float = _rider_mask.x + RiderMask.RECT_X + RiderMask.RECT_W - _sprite_x - sprite.offset.x
	var bottom: float = _rider_mask.y + RiderMask.RECT_Y + RiderMask.RECT_H - _sprite_y - sprite.offset.y
	var region: Rect2 = Rect2(0, 0, clampf(right, 0, w), clampf(bottom, 0, h))
	if not sprite.region_enabled or sprite.region_rect != region:
		sprite.region_enabled = true
		sprite.region_rect = region

## Godot-only: the TS `sprite.texture = tex` of a special figure, drawn with its first texture's anchor fraction.
func _show_special(tex: Textures.Tex) -> void:
	sprite.texture = tex.texture
	sprite.offset = Vector2(-_special_fx * tex.width(), -_special_fy * tex.height())

## A number's truthiness in JS (0 and NaN are false; null and an absent value too).
static func _truthy(x: Variant) -> bool:
	if x == null:
		return false
	if x is bool:
		return x
	if x is float or x is int:
		return x != 0 and not is_nan(float(x))
	return true

## A string's truthiness in JS ("" and null are false).
static func _truthy_str(x: Variant) -> bool:
	return x != null and str(x) != ""

## `b[key] ?? fallback` (an absent key is the TS's undefined).
static func _opt(b: Dictionary, key: String, fallback: float) -> float:
	var x: Variant = b.get(key)
	return float(x) if x != null else fallback
