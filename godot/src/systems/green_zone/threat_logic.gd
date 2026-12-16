## Port of src/systems/greenZone/threatLogic.ts
class_name ThreatLogic
extends RefCounted
## Pure helpers for the threats & bonuses (no rendering), unit-tested.
##
## (The TS module's functions are static functions here; its classes are the inner classes
## `ThreatLogic.PollutionWaveDirector` and `ThreatLogic.AttackDirector`, its interface `BullySpot` the inner class
## `ThreatLogic.BullySpot` (x, y, reach). An AttackSignal is a String: "start", "end" or "" (the TS's null); the
## AttackDirector's state is a String, "calm" or "attack". A PollutionWaveSettings is the level's Dictionary
## (Level: progress, count, radius, strength, distance). `fleeDirection`'s `random` is a Callable returning a float (the
## TS callers pass Math.random, the ports a lambda returning SvRandom's next draw); its `{x, y}` are
## `SvProjection.Vec2`s. Renamed: the private members get a leading underscore (`_next`, `_waves`, `_cooldown`,
## `_scripted_done`); inBarkCone's parameter `range` is `bark_range` and its local `cos` is `cos_a` (GDScript global
## functions). The AttackDirector's scriptedProgress null is NAN in `scripted_progress`.)


## True if `target` is inside the bark cone (range + half-angle around the facing direction).
static func in_bark_cone(px: float, py: float, facing_x: float, facing_y: float, tx: float, ty: float, bark_range: float,
		half_angle: float) -> bool:
	var dx: float = tx - px
	var dy: float = ty - py
	var d: float = JsMath.hypot(dx, dy)
	if d > bark_range:
		return false
	if d < 0.35:
		return true # touching: always hit
	var hf: float = JsMath.hypot(facing_x, facing_y)
	var fl: float = hf if hf != 0.0 and not is_nan(hf) else 1.0
	var cos_a: float = (dx * facing_x + dy * facing_y) / (d * fl)
	return cos_a >= JsMath.cos(half_angle)


## The holds a bully puts on Zampanò in the Green Zone: the pug's bump (and a life lost to its
## cost: `hurt`) and the band's fright (`scared`). They stop his legs, not his bark (the owner:
## bullied, he can still try to bark back). Peeing, squatting, drinking, fetching a ball and
## leaving by the exit still hold the bark (entities/zampano.gd, ZState).
const BULLIED: Dictionary[String, bool] = {"hurt": true, "scared": true}


## He is held by a bully now (the pug's bump, the band's fright). `hurt` also follows a life lost to
## hunger alone (Rules.loseLife's flinch); barking it off there is harmless, so it is not told apart.
static func held_by_bully(state: String) -> bool:
	return BULLIED.has(state)


## Can a bark go out now: off its cooldown, and free to act or only flinching or frightened (`hurt`, `scared`). `state` and
## `controllable` are Zampanò's (Zampano.state, Zampano.controllable).
static func bark_allowed(state: String, controllable: bool, cooldown: float) -> bool:
	return cooldown <= 0 and (controllable or BULLIED.has(state))


## How ready the BARK button shows (0..1): the cooldown run down, or 0 while something other than a
## bully holds him (a pee, a squat, a drink, a fetch: a press then would not bark).
static func bark_readiness(state: String, controllable: bool, cooldown: float, full_cooldown: float) -> float:
	if not controllable and not BULLIED.has(state):
		return 0.0
	return 1 - JsMath.max(0.0, JsMath.min(full_cooldown, cooldown)) / full_cooldown


## The bark turns him to the nearest bully in reach (aim help for thumbs, as the story's fights
## have): while a bully holds him (a bump from behind is answered) or the band's fright is on.
static func bark_aims(state: String, fright_on: bool) -> bool:
	return fright_on or BULLIED.has(state)


## A bully a bark can answer: where it stands and how far a bark reaches it (tiles).
class BullySpot extends RefCounted:
	var x: float
	var y: float
	var reach: float

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_reach: float = 0.0) -> void:
		x = p_x
		y = p_y
		reach = p_reach


## The nearest bully within its reach of (px, py), or null (the first one listed on a tie). `bullies` holds
## BullySpots (or objects extending it); the one returned is one of them.
static func nearest_bully(px: float, py: float, bullies: Array) -> Object:
	var best: BullySpot = null
	var best_d: float = INF
	for b: BullySpot in bullies:
		var d: float = JsMath.hypot(b.x - px, b.y - py)
		if d > b.reach or d >= best_d:
			continue
		best = b
		best_d = d
	return best


## Ball magnet: pull speed (tiles/s) toward the ball at distance d.
## Zero outside the radius, strongest at the ball.
static func magnet_pull(d: float, radius: float, strength: float) -> float:
	if d >= radius:
		return 0.0
	var t: float = 1 - d / radius
	return strength * JsMath.pow(t, 0.6)


## Picks a flee direction for a critter at (x, y) running from (from_x, from_y): samples 16
## directions, prefers moving away, keeps momentum and avoids blocked tiles a bit ahead.
## Returns a unit grid vector, or {0,0} if cornered.
static func flee_direction(map: GameMap, x: float, y: float, from_x: float, from_y: float, current: SvProjection.Vec2,
		radius: float, random: Callable) -> SvProjection.Vec2:
	var best: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	var best_score: float = -INF
	var d0: float = JsMath.hypot(x - from_x, y - from_y)
	for k: int in 16:
		var a: float = float(k) / 16.0 * PI * 2.0
		var dx: float = JsMath.cos(a)
		var dy: float = JsMath.sin(a)
		if map.circle_blocked(x + dx * 0.6, y + dy * 0.6, radius) or map.circle_blocked(x + dx * 1.3, y + dy * 1.3, radius):
			continue
		var far: float = JsMath.hypot(x + dx * 2.0 - from_x, y + dy * 2.0 - from_y) - d0
		var momentum: float = dx * current.x + dy * current.y
		# Look further ahead: open space is better than a dead end.
		var open: float = -0.8 if map.circle_blocked(x + dx * 2.4, y + dy * 2.4, radius) else 0.0
		var r: float = random.call()
		var score: float = far + momentum * 0.6 + open + r * 0.4
		if score > best_score:
			best_score = score
			best = SvProjection.Vec2.new(dx, dy)
	return best


## Turns progress milestones into one-shot encounters. A progress jump can cross several
## milestones (teleports and low frame rates are both valid), so update returns every due wave.
class PollutionWaveDirector extends RefCounted:
	var _next: int = 0
	## The level's PollutionWaveSettings (Dictionaries), sorted by progress.
	var _waves: Array[Dictionary] = []

	func _init(waves: Array = []) -> void:
		var sorted: Array = waves.duplicate()
		StableSort.sort(sorted, func(a: Dictionary, b: Dictionary) -> float: return float(a["progress"]) - float(b["progress"]))
		_waves.assign(sorted)

	func update(progress: float) -> Array[Dictionary]:
		var due: Array[Dictionary] = []
		while _next < _waves.size() and progress >= float(_waves[_next]["progress"]):
			due.append(_waves[_next])
			_next += 1
		return due

	var remaining: int:
		get:
			return _waves.size() - _next


## Decides when the "GREEN ZONE UNDER ATTACK" event starts and ends.
## Starts when zone health drops below the threshold, or once at a scripted progress point.
## Ends when Bagnaskiz has fled AND health is back above the threshold (with hysteresis).
class AttackDirector extends RefCounted:
	## "calm" or "attack".
	var state: String = "calm"
	var _cooldown: float = 0.0
	var _scripted_done: bool = false
	## Seconds since the attack started.
	var elapsed: float = 0.0

	var threshold: float
	## The scripted progress point, or NAN (the TS's null).
	var scripted_progress: float

	## `p_threshold` null (the TS's undefined: the level's `underAttack` has none) is the default,
	## ATTACK.HEALTH_THRESHOLD; `p_scripted_progress` null (the TS's null or undefined) is none.
	func _init(p_threshold: Variant = Config.ATTACK.HEALTH_THRESHOLD, p_scripted_progress: Variant = null) -> void:
		threshold = Config.ATTACK.HEALTH_THRESHOLD if p_threshold == null else float(p_threshold)
		scripted_progress = NAN if p_scripted_progress == null else float(p_scripted_progress)

	## "start", "end" or "" (the TS's null).
	func update(dt: float, health: float, progress: float, pug_gone: bool) -> String:
		if state == "calm":
			if _cooldown > 0:
				_cooldown -= dt
			var scripted: bool = not is_nan(scripted_progress) and not _scripted_done and progress >= scripted_progress
			var unhealthy: bool = health < threshold and _cooldown <= 0
			if scripted or unhealthy:
				if scripted:
					_scripted_done = true
				state = "attack"
				elapsed = 0.0
				return "start"
			return ""
		elapsed += dt
		if pug_gone and health >= threshold + Config.ATTACK.HYSTERESIS:
			state = "calm"
			_cooldown = Config.ATTACK.COOLDOWN
			return "end"
		return ""

	## 0..1 strength of the visual effects for a given health.
	func intensity(health: float) -> float:
		if state != "attack":
			return 0.0
		var deficit: float = JsMath.max(0.0, threshold - health) / Config.ATTACK.FULL_INTENSITY_DEFICIT
		return JsMath.min(1.0, Config.ATTACK.BASE_INTENSITY + (1 - Config.ATTACK.BASE_INTENSITY) * deficit)
