## Port of src/systems/greenZone/ambush.ts
## Bagnaskiz's band in the Green Zone walk (story 1.0). Out of sight until the middle of the walk:
## from a quarter of the way their voices come from off-screen, from the sides they will come from,
## more and more often; when Zampanò reaches the middle a big NOW! and, at that very moment, they
## rush in from outside the view, from the sides, frighten him, poop around him and run off. The
## sequence is AmbushDirector (pure); where they come in from, AmbushEntry (pure); this makes the
## actors, freezes him and drops the piles (Rules.drop_poop: they pollute like his, are cleaned by
## his pee, and are not counted as his). Effects and sounds react to the events. He can bark back
## (Threats calls bark_back): those in reach are pushed off and flinch, and the fright runs shorter.
##
## (`class_name Ambush`, the class the TS file exports; it is the TS's BarkedBand (Threats.band: an Ambush or null; GDScript
## has no interfaces). The TS interface `Member` is the inner class `Ambush.Member` (`bark_in`, `poop_in`, `poops_left`,
## `squat_left`). A WorldAccess is any Object with `map`, `player` (a Zampano), `events` (an Emitter) and
## `add_entity(e)`, `remove_entity(e)` (the GameScene, or a test's fake), typed Object and read into typed locals. The
## TS's `ViewSize` (`() => { w, h }`) is a Callable returning a Dictionary {"w": .., "h": ..}. AmbushSettings is the
## level's Dictionary (Level: "warnFrom", "at", "until", "band", "voices", "now"). A Point is an SvProjection.Vec2, an
## Entry an AmbushEntry.Entry. The private members are `_world`, `_rules`, `_view`, `_rng`; the private methods
## `_handle`, `_rush_in`, `_beyond_view`, `_nearby`, `_scare_step`, `_poop`, `_ring_point`, `_distance`. The getters are
## read-only properties: `holds_attack`, `frightening`, `revealed`. The constructor's `seed` is `seed_value` (a GDScript
## global); `seed ^ 0x2c1b3c6d` is JS's ToInt32 of the seed (`JsMath.i32`) xor'd with the constant.)
class_name Ambush
extends RefCounted

## A band member on the stage (the TS interface Member).
class Member extends RefCounted:
	## readonly: a CharacterKey.
	var key: String
	## readonly
	var actor: Actor
	## Where it came in from: outside the view (or, failing that, the farthest clear spot inside). (readonly)
	var entry: AmbushEntry.Entry
	## Their place around Zampanò while they circle him (radians).
	var angle: float
	## Seconds to the next bark / the next poop while they scare him.
	var bark_in: float
	var poop_in: float
	var poops_left: float
	## Seconds left of a squat: it keeps its place on the circle meanwhile.
	var squat_left: float

	func _init(p_key: String, p_actor: Actor, p_entry: AmbushEntry.Entry, p_angle: float, p_bark_in: float,
			p_poop_in: float, p_poops_left: float, p_squat_left: float) -> void:
		key = p_key
		actor = p_actor
		entry = p_entry
		angle = p_angle
		bark_in = p_bark_in
		poop_in = p_poop_in
		poops_left = p_poops_left
		squat_left = p_squat_left

## readonly
var director: AmbushDirector
## readonly
var band: Array[Member] = []
var _rng: Rng

## readonly: a WorldAccess (see the top).
var _world: Object
## readonly: the walk's Rules (only `drop_poop(x, y)` is called).
var _rules: Rules
## readonly: AmbushSettings.
var settings: Dictionary
## readonly: a ViewSize, the logical size of the view (px), for "outside the view".
var _view: Callable

func _init(world: Object, rules: Rules, p_settings: Dictionary, seed_value: float, view: Callable) -> void:
	_world = world
	_rules = rules
	settings = p_settings
	_view = view
	_rng = Rng.new(float(JsMath.i32(seed_value) ^ 0x2c1b3c6d))
	var voices: Array = p_settings["voices"]
	director = AmbushDirector.new(
		AmbushDirector.AmbushTiming.new(p_settings["warnFrom"], p_settings["at"], p_settings["until"], voices.size()),
		_rng,
	)

## Bagnaskiz's usual attack must wait (he is with his band, or they have only just left).
var holds_attack: bool:
	get:
		return director.holds_attack

## They are circling him, frightening him (his bark aims at the nearest of them).
var frightening: bool:
	get:
		return director.phase == "scare"

## Where they stand while a bark can reach them (the rush and the fright), or none.
func targets() -> Array[SvProjection.Vec2]:
	var phase: String = director.phase
	if phase != "jump" and phase != "scare":
		return []
	var out: Array[SvProjection.Vec2] = []
	for m: Member in band:
		out.push_back(SvProjection.Vec2.new(m.actor.gx, m.actor.gy))
	return out

## Zampanò barks back from (x, y) along (fx, fy), in the rush or the fright: each member in reach
## (AMBUSH.BARK_BACK_RANGE, BARK_BACK_HALF_ANGLE) is pushed off, flinches (no bark from it
## meanwhile) and holds its next pile; if any was reached, the fright runs shorter
## (AmbushDirector.bark_back). Returns how many were reached (a count: an int).
func bark_back(x: float, y: float, fx: float, fy: float) -> int:
	var phase: String = director.phase
	if phase != "jump" and phase != "scare":
		return 0
	var reached: int = 0
	for m: Member in band:
		var a: Actor = m.actor
		if not ThreatLogic.in_bark_cone(x, y, fx, fy, a.gx, a.gy, Config.AMBUSH.BARK_BACK_RANGE, Config.AMBUSH.BARK_BACK_HALF_ANGLE):
			continue
		var dx: float = a.gx - x
		var dy: float = a.gy - y
		var d: float = JsMath.hypot(dx, dy)
		# Touching (no way out from him): pushed the way he barks.
		var ux: float = dx / d if d > 1e-3 else fx / _or_one(JsMath.hypot(fx, fy))
		var uy: float = dy / d if d > 1e-3 else fy / _or_one(JsMath.hypot(fx, fy))
		a.knock(ux * Config.AMBUSH.BARK_BACK_KNOCK, uy * Config.AMBUSH.BARK_BACK_KNOCK)
		a.emote("hurt", Config.AMBUSH.BARK_BACK_FLINCH)
		a.flash(Config.AMBUSH.BARK_BACK_FLINCH * 0.5)
		# A squat it was in is cut short (its pile already lies there): it goes on round.
		m.squat_left = 0.0
		m.bark_in = JsMath.max(m.bark_in, Config.AMBUSH.BARK_BACK_FLINCH)
		m.poop_in = JsMath.max(0.0, m.poop_in) + Config.AMBUSH.BARK_BACK_HOLD
		var events: Emitter = _world.events
		events.emit("bandFlinch", {"x": a.gx, "y": a.gy, "who": m.key})
		reached += 1
	if reached > 0:
		director.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	return reached

## They have shown themselves (for the radar).
var revealed: bool:
	get:
		return band.size() > 0

func update(dt: float) -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var progress: float = map.progress_at(player.gx, player.gy)
	# this.band.every((m) => m.actor.arrived || this.distance(m.actor) <= AMBUSH.RING + 0.5)
	var arrived: bool = band.size() > 0
	if arrived:
		for m: Member in band:
			if not (m.actor.arrived or _distance(m.actor) <= Config.AMBUSH.RING + 0.5):
				arrived = false
				break
	for s: AmbushDirector.AmbushSignal in director.update(dt, progress, arrived):
		_handle(s)
	var phase: String = director.phase
	# They run at where he is now, not where he stood at the shout, and faster than he goes: one
	# coming from behind a running Zampanò still catches him before the fright.
	if phase == "jump":
		var chase: float = Config.AMBUSH.JUMP_SPEED + JsMath.hypot(player.vx, player.vy)
		for m: Member in band:
			m.actor.set_behavior({"kind": "goto", "to": _ring_point(m.angle), "speed": chase, "run": true})
	if phase == "scare":
		_scare_step(dt)
	if phase == "leave":
		# They vanish in the second half of their run.
		var t: float = director.phase_time / Config.AMBUSH.LEAVE_TIME
		for m: Member in band:
			m.actor.fade = JsMath.max(0.0, JsMath.min(1.0, (1 - t) / 0.55))
	for m: Member in band:
		m.actor.step(dt, map, player)

## Debug / automation (screenshot scenarios that jump around the park): no ambush.
func skip() -> void:
	for s: AmbushDirector.AmbushSignal in director.update(0.0, INF, false):
		_handle(s)

func _handle(s: AmbushDirector.AmbushSignal) -> void:
	var player: Zampano = _world.player
	var events: Emitter = _world.events
	match s.kind:
		"voice":
			# From off-screen, on the side the speaker will come from (the view keeps the text in).
			var voices: Array = settings["voices"]
			var line: Dictionary = voices[s.line]
			var band_keys: Array = settings["band"]
			var k: int = maxi(0, band_keys.find(line["who"]))
			var p: SvProjection.Vec2 = _beyond_view(k)
			events.emit("ambushVoice", {"x": p.x, "y": p.y, "text": line["text"], "who": line["who"], "loud": s.loud})
		"now":
			var band_keys: Array = settings["band"]
			var lead: String = band_keys[0] if band_keys.size() > 0 and band_keys[0] != null else "bagnaskiz"
			events.emit("ambushNow", {"x": player.gx, "y": player.gy, "text": settings["now"], "who": lead})
		"jump":
			_rush_in()
			events.emit("ambushJump", {"x": player.gx, "y": player.gy})
		"scare":
			# SCARE_TIME, less what his bark-backs in the rush have cut (none: as it always was).
			player.start_action("scared", director.scare_length)
			var lead: Member = band[0] if band.size() > 0 else null
			if lead != null:
				player.knockback(player.gx - lead.actor.gx, player.gy - lead.actor.gy, Config.AMBUSH.SCARE_KNOCK)
			var every: float = (Config.AMBUSH.SCARE_TIME - 0.5) / JsMath.max(1.0, Config.AMBUSH.POOPS_EACH)
			# this.band.forEach((m, k) => ...)
			for k: int in band.size():
				var m: Member = band[k]
				m.bark_in = k * 0.17
				m.poops_left = Config.AMBUSH.POOPS_EACH
				m.poop_in = 0.3 + k * 0.22 + _rng.range(0.0, every * 0.4)
			events.emit("ambushScare", {"x": player.gx, "y": player.gy})
		"leave":
			for m: Member in band:
				m.actor.set_behavior({"kind": "flee", "speed": Config.AMBUSH.LEAVE_SPEED, "radius": 99.0})
			events.emit("ambushLeave", {"x": player.gx, "y": player.gy})
		"done", "skipped":
			for m: Member in band:
				_world.remove_entity(m.actor)
			band.clear()

## NOW!: the band appears just outside the view, each from its side (AMBUSH.ENTRY_DIRS), and
## runs straight at him, barking. Each one lands on the circle around him on the side it came from.
func _rush_in() -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var size: Dictionary = _view.call()
	var w: float = size["w"]
	var h: float = size["h"]
	var here: SvProjection.Vec2 = SvProjection.Vec2.new(player.gx, player.gy)
	# this.settings.band.forEach((key, k) => ...)
	var band_keys: Array = settings["band"]
	for k: int in band_keys.size():
		var key: String = band_keys[k]
		var dir: Array = Config.AMBUSH.ENTRY_DIRS[k % Config.AMBUSH.ENTRY_DIRS.size()]
		var sx: float = dir[0]
		var sy: float = dir[1]
		var entry: AmbushEntry.Entry = AmbushEntry.offscreen_entry(map, here, sx, sy, w / 2, h / 2)
		if entry == null:
			# Nowhere clear on any line in (a pocket of hedges): close by, wherever there is room.
			entry = _nearby(here)
		if entry == null:
			entry = AmbushEntry.Entry.new(here.x, here.y, false)
		var actor: Actor = Actor.new("band-%s" % key, key, entry.x, entry.y)
		var angle: float = JsMath.atan2(entry.y - here.y, entry.x - here.x)
		actor.face_toward(here.x, here.y)
		actor.set_behavior({"kind": "goto", "to": _ring_point(angle), "speed": Config.AMBUSH.JUMP_SPEED, "run": true})
		actor.emote("bark", 0.5)
		_world.add_entity(actor)
		band.push_back(Member.new(key, actor, entry, angle, 0.0, 0.0, 0.0, 0.0))

## A point well outside the view in band member k's direction (the voices' place; no ground check).
func _beyond_view(k: int) -> SvProjection.Vec2:
	var player: Zampano = _world.player
	var size: Dictionary = _view.call()
	var w: float = size["w"]
	var h: float = size["h"]
	var dir: Array = Config.AMBUSH.ENTRY_DIRS[k % Config.AMBUSH.ENTRY_DIRS.size()]
	var sx: float = dir[0]
	var sy: float = dir[1]
	var length: float = _or_one(JsMath.hypot(sx, sy))  # `len` in the TS: a GDScript global
	var ux: float = sx / length
	var uy: float = sy / length
	var d: float = JsMath.min(w / 2 / absf(ux) if absf(ux) > 1e-6 else INF, h / 2 / absf(uy) if absf(uy) > 1e-6 else INF) + Config.AMBUSH.ENTRY_MARGIN
	var g: SvProjection.Vec2 = SvProjection.screen_to_grid(ux * d, uy * d)
	return SvProjection.Vec2.new(player.gx + g.x, player.gy + g.y)

func _nearby(here: SvProjection.Vec2) -> AmbushEntry.Entry:
	var map: GameMap = _world.map
	for k: int in 6:
		var s: SvProjection.Vec2 = Placement.random_spot_near(map, here.x, here.y, 2, 4, _rng)
		if s != null and AmbushEntry.stands_at(map, s.x, s.y):
			return AmbushEntry.Entry.new(s.x, s.y, false)
	return null

## They circle him, barking, and each poops on the way round.
func _scare_step(dt: float) -> void:
	var events: Emitter = _world.events
	var every: float = (Config.AMBUSH.SCARE_TIME - 0.5) / JsMath.max(1.0, Config.AMBUSH.POOPS_EACH)
	# Wider and wider round him: the piles end up everywhere, not in one neat ring.
	var u: float = JsMath.min(1.0, director.phase_time / Config.AMBUSH.SCARE_TIME)
	var radius: float = Config.AMBUSH.RING + (Config.AMBUSH.RING_WIDEN_TO - Config.AMBUSH.RING) * u
	for m: Member in band:
		# Squatting, it stays where it is on the circle; then it goes on round from there (if its
		# place kept moving, it would cut across the circle afterwards, dropping the next pile close
		# to him).
		if m.squat_left > 0:
			m.squat_left -= dt
		else:
			m.angle += (Config.AMBUSH.CIRCLE_SPEED / radius) * dt
		m.actor.set_behavior({"kind": "goto", "to": _ring_point(m.angle, radius), "speed": Config.AMBUSH.CIRCLE_SPEED * 1.8})
		m.bark_in -= dt
		if m.bark_in <= 0:
			m.bark_in = Config.AMBUSH.BARK_EVERY * _rng.range(0.8, 1.2)
			m.actor.emote("bark", 0.35)
			events.emit("ambushBark", {"x": m.actor.gx, "y": m.actor.gy, "who": m.key})
		m.poop_in -= dt
		if m.poops_left > 0 and m.poop_in <= 0:
			m.poops_left -= 1
			m.poop_in = every * _rng.range(0.85, 1.15)
			_poop(m)

## Where they stand: on solid ground near them (never in the pond).
func _poop(m: Member) -> void:
	var a: Actor = m.actor
	var x: float = a.gx
	var y: float = a.gy
	var map: GameMap = _world.map
	if not AmbushEntry.stands_at(map, x, y, 0.0):
		var s: SvProjection.Vec2 = Placement.random_spot_near(map, x, y, 0.3, 1.5, _rng)
		if s == null:
			return
		x = s.x
		y = s.y
	_rules.drop_poop(x, y)
	# The squat (all three have it drawn): the whole clip, sped up to fit, and no bark until it is
	# over. A band member without a `poop` clip would just drop the pile.
	var def: Manifest.CharacterDef = Manifest.CHARACTERS.get(m.key)
	var clip: Manifest.AnimDef = def.anims.get("poop") if def != null else null
	if clip != null and a.animator != null:
		a.play_action("poop", Config.AMBUSH.POOP_SQUAT)
		a.animator.speed = AnimationTiming.animation_duration(clip) / Config.AMBUSH.POOP_SQUAT
		m.bark_in = JsMath.max(m.bark_in, Config.AMBUSH.POOP_SQUAT + 0.05)
		m.squat_left = Config.AMBUSH.POOP_SQUAT
	var events: Emitter = _world.events
	events.emit("bandPoop", {"x": x, "y": y, "who": m.key})

func _ring_point(angle: float, radius: float = Config.AMBUSH.RING) -> SvProjection.Vec2:
	var player: Zampano = _world.player
	return SvProjection.Vec2.new(player.gx + JsMath.cos(angle) * radius, player.gy + JsMath.sin(angle) * radius)

func _distance(a: Actor) -> float:
	var player: Zampano = _world.player
	return JsMath.hypot(a.gx - player.gx, a.gy - player.gy)

## `x || 1` on a number (0 and NaN give 1).
static func _or_one(x: float) -> float:
	return x if x != 0.0 and not is_nan(x) else 1.0
