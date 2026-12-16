## Port of src/systems/greenZone/threats.ts
class_name Threats
extends RefCounted
## Threats & bonuses: cats (coins), magnet balls (distraction), the "under attack" event with
## Bagnaskiz, and Zampanò's BARK.
##
## (The world is the TS `WorldAccess` (systems/green_zone/rules.gd: any Object with `map`, `player`, `events`,
## `add_entity`, `remove_entity`), typed Object, its members read into typed locals. `rules` is a Rules, as in the TS
## (tests/barkBack.test.ts's structural fake is a subclass of Rules in godot/tests/unit/test_bark_back.gd, as Ambush
## needs one too). What the bark needs from Bagnaskiz's band, the TS interface `BarkedBand` (`frightening`, `targets()`,
## `barkBack`), is the Ambush (systems/green_zone/ambush.gd), its one implementation (GDScript has no interfaces):
## `band`, an Ambush, null when the walk has none. The TS
## `PendingHit` is the inner class `Threats.PendingHit`; a PollutionWaveSettings is the level's Dictionary; the
## AttackDirector's signal is a String ("start", "end", "" for null), held in `attack_signal` (`signal` is a GDScript
## keyword). `attackHeld` is `attack_held`, a Callable returning a bool. The TS getter `barkReadiness` is the read-only
## property `bark_readiness`. The private members are `_world`, `_rules`, `_level`, `_bark_cooldown`, `_cat_timer`,
## `_ball_timer`, `_rng`, `_pending_hits`, `_try_bark`, `_bullies`, `_spawn`, `_start_attack`, `_start_pollution_wave`,
## `_pick_green_target`. `update` takes the game's SvInput.)

const CAT_TINTS: Array[float] = [0xffffff, 0xd8d8d8, 0xfff0c0]

class PendingHit extends RefCounted:
	var delay: float
	var from_x: float
	var from_y: float

	func _init(p_delay: float, p_from_x: float, p_from_y: float) -> void:
		delay = p_delay
		from_x = p_from_x
		from_y = p_from_y


var cats: Array[Critters.Cat] = []
var balls: Array[Critters.Ball] = []
var pug: Critters.Bagnaskiz = null
var director: ThreatLogic.AttackDirector
var pollution_director: ThreatLogic.PollutionWaveDirector
var _bark_cooldown: float = 0.0
var _cat_timer: float
var _ball_timer: float
var _rng: Rng
var _pending_hits: Array[PendingHit] = []
## True while Bagnaskiz is busy elsewhere (with his band, waiting to ambush Zampanò: see
## systems/green_zone/ambush.gd): his usual attack does not start then.
var attack_held: Callable = func() -> bool: return false
## Bagnaskiz's band, when the walk has one: a bark reaches them too (he barks back). The TS's BarkedBand: an Ambush (see
## the header), or null.
var band: Ambush = null

## The WorldAccess, the Rules (see the header) and the LevelDef.
var _world: Object
var _rules: Rules
var _level: Dictionary

func _init(world: Object, rules: Rules, level: Dictionary) -> void:
	_world = world
	_rules = rules
	_level = level
	var events_def: Dictionary = level["events"]
	var ev: Dictionary = events_def["underAttack"]
	director = ThreatLogic.AttackDirector.new(ev.get("threshold"), ev.get("scriptedProgress"))
	# `new PollutionWaveDirector(level.events.pollutionWaves)`: undefined takes the default, [].
	var waves: Variant = events_def.get("pollutionWaves")
	pollution_director = ThreatLogic.PollutionWaveDirector.new() if waves == null else ThreatLogic.PollutionWaveDirector.new(waves)
	var spawns: Dictionary = level["spawns"]
	_cat_timer = spawns["cats"]["first"]
	_ball_timer = spawns["balls"]["first"]
	# `level.seed ^ 0x5bd1e995`: both through ToInt32, an int32 result.
	_rng = Rng.new(JsMath.i32(level["seed"]) ^ 0x5bd1e995)

## The BARK button's ring: the cooldown, or nothing while a pee, a squat, a drink or a fetch holds the bark.
var bark_readiness: float:
	get:
		var p: Zampano = _world.player
		return ThreatLogic.bark_readiness(p.state, p.controllable, _bark_cooldown, Config.BARK.COOLDOWN)

func update(dt: float, input: SvInput) -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var events: Emitter = _world.events
	if _bark_cooldown > 0:
		_bark_cooldown -= dt
	# The action button (labelled BARK here) or a bark gesture / B. Held by a bully (the pug's
	# bump, the band's fright) he still barks; a press he cannot bark with yet (the cooldown, a
	# pee...) is left in Input, which keeps it INPUT.ACTION_TTL s: it barks as soon as it can.
	if ThreatLogic.bark_allowed(player.state, player.controllable, _bark_cooldown) and input.consume_any(["action", "bark"]):
		_try_bark()

	# Delayed bark hits (the sound wave travels).
	for k: int in range(_pending_hits.size() - 1, -1, -1):
		var h: PendingHit = _pending_hits[k]
		h.delay -= dt
		if h.delay > 0:
			continue
		_pending_hits.remove_at(k)
		var hit_pug: Critters.Bagnaskiz = pug
		if hit_pug == null or not hit_pug.active:
			continue
		hit_pug.hit(h.from_x, h.from_y)
		_rules.stats.bark_hits += 1
		events.emit("barkHit", {"x": hit_pug.gx, "y": hit_pug.gy, "hits": hit_pug.hits})
		if hit_pug.state == "flee":
			_rules.add_score(Config.BAGNASKIZ.FLEE_SCORE, hit_pug.gx, hit_pug.gy, "BYE PUG!")
			events.emit("bagnaskizFled", {"x": hit_pug.gx, "y": hit_pug.gy, "score": Config.BAGNASKIZ.FLEE_SCORE})

	_spawn(dt)

	# Cats
	for k: int in range(cats.size() - 1, -1, -1):
		var cat: Critters.Cat = cats[k]
		var alive: bool = cat.step(dt, map, player.gx, player.gy)
		if alive and cat.state != "leave" and JsMath.hypot(cat.gx - player.gx, cat.gy - player.gy) < Config.CAT.TOUCH_RADIUS:
			_rules.stats.coins += Config.CAT.COINS
			_rules.add_score(Config.CAT.SCORE, cat.gx, cat.gy, "MEOW!")
			events.emit("cat", {"x": cat.gx, "y": cat.gy, "coins": Config.CAT.COINS, "score": Config.CAT.SCORE})
			cats.remove_at(k)
			_world.remove_entity(cat)
			player.bump(0.2)
			continue
		if not alive:
			cats.remove_at(k)
			_world.remove_entity(cat)

	# Balls: magnet pull, grab -> fetch.
	for k: int in range(balls.size() - 1, -1, -1):
		var ball: Critters.Ball = balls[k]
		var alive: bool = ball.step(dt)
		if not alive:
			balls.remove_at(k)
			_world.remove_entity(ball)
			continue
		if ball.age > Config.BALL.LIFETIME or not player.controllable:
			continue
		var dx: float = ball.gx - player.gx
		var dy: float = ball.gy - player.gy
		var d: float = JsMath.hypot(dx, dy)
		if d < Config.BALL.GRAB_RADIUS:
			ball.taken = true
			player.start_action("fetch", Config.BALL.FETCH_TIME)
			if _rules.hunger.lose(Config.BALL.FETCH_HUNGER):
				_rules.lose_life()
			_rules.stats.time += Config.BALL.TIME_PENALTY
			events.emit("fetch", {"x": ball.gx, "y": ball.gy, "penalty": Config.BALL.TIME_PENALTY})
			continue
		var pull: float = ThreatLogic.magnet_pull(d, Config.BALL.MAGNET_RADIUS, Config.BALL.MAGNET_STRENGTH)
		if pull > 0:
			player.push_x += (dx / d) * pull
			player.push_y += (dy / d) * pull

	# Entering a new park district can open several pollution hotspots around the route. The
	# outbreaks are deterministic and placed ahead where possible, so the player can see and
	# react to them instead of being punished for ground already left behind.
	var progress: float = map.progress_at(player.gx, player.gy)
	for wave: Dictionary in pollution_director.update(progress):
		_start_pollution_wave(wave)
	var health: float = map.health()
	var held: bool = director.state == "calm" and attack_held.call()
	var attack_signal: String = "" if held else director.update(dt, health, progress, pug == null or pug.state == "gone")
	if attack_signal == "start":
		_start_attack()
	elif attack_signal == "end":
		events.emit("attackEnd", {})

	var roaming: Critters.Bagnaskiz = pug
	if roaming != null:
		var r: String = roaming.step(dt, map, player.gx, player.gy, _pick_green_target)
		if r == "bump" and player.invulnerable <= 0 and player.state != "exit":
			player.knockback(player.gx - roaming.gx, player.gy - roaming.gy, 6)
			player.start_action("hurt", 0.35)
			events.emit("bump", {"x": player.gx, "y": player.gy})
			if _rules.hunger.lose(Config.BAGNASKIZ.BUMP_HUNGER):
				_rules.lose_life()
		if roaming.state == "gone":
			_world.remove_entity(roaming)
			pug = null

## A bark (update has checked bark_allowed): it replaces a bully's hold, so he can move again at once.
func _try_bark() -> void:
	var player: Zampano = _world.player
	var events: Emitter = _world.events
	_bark_cooldown = Config.BARK.COOLDOWN
	# Bumped from behind, or frightened with them all round: he turns to the nearest bully in reach.
	# (`this.band?.frightening ?? false`.)
	var fright_on: bool = band.frightening if band != null else false
	if ThreatLogic.bark_aims(player.state, fright_on):
		var target: ThreatLogic.BullySpot = ThreatLogic.nearest_bully(player.gx, player.gy, _bullies()) as ThreatLogic.BullySpot
		if target != null:
			player.face(SvProjection.dir_from_grid_vector(target.x - player.gx, target.y - player.gy, player.facing))
	player.start_action("bark", Config.BARK.ANIM_TIME)
	player.bump(0.18)
	var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(player.facing)
	events.emit("bark", {"x": player.gx, "y": player.gy, "dir": player.facing})
	var barked: Critters.Bagnaskiz = pug
	if barked != null and barked.active and ThreatLogic.in_bark_cone(player.gx, player.gy, f.x, f.y, barked.gx, barked.gy,
			Config.BARK.RANGE, Config.BARK.HALF_ANGLE):
		var d: float = JsMath.hypot(barked.gx - player.gx, barked.gy - player.gy)
		_pending_hits.push_back(PendingHit.new(d / Config.BARK.WAVE_SPEED, player.gx, player.gy))
	for cat: Critters.Cat in cats:
		if ThreatLogic.in_bark_cone(player.gx, player.gy, f.x, f.y, cat.gx, cat.gy, Config.BARK.RANGE * 1.3,
				Config.BARK.HALF_ANGLE * 1.3):
			cat.startle()
	if band != null:
		band.bark_back(player.gx, player.gy, f.x, f.y)

## The bullies a bark can answer, each with its reach: the roaming pug, the band in its rush or fright.
func _bullies() -> Array[ThreatLogic.BullySpot]:
	var out: Array[ThreatLogic.BullySpot] = []
	var roaming: Critters.Bagnaskiz = pug
	if roaming != null and roaming.active:
		out.push_back(ThreatLogic.BullySpot.new(roaming.gx, roaming.gy, Config.BARK.RANGE))
	# `this.band?.targets() ?? []`.
	var targets: Array = band.targets() if band != null else []
	for t: SvProjection.Vec2 in targets:
		out.push_back(ThreatLogic.BullySpot.new(t.x, t.y, Config.AMBUSH.BARK_BACK_RANGE))
	return out

func _spawn(dt: float) -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var sp: Dictionary = _level["spawns"]
	# `map.exitDistance[map.index(Math.floor(player.gx), Math.floor(player.gy))] ?? -1`: an index outside the array
	# reads undefined.
	var at: int = map.index(floori(player.gx), floori(player.gy))
	var here: int = map.exit_distance[at] if at >= 0 and at < map.exit_distance.size() else -1
	# Prefer spots ahead of Zampanò (closer to the exit).
	var ahead: Callable = func(i: int, j: int) -> bool:
		var d: int = map.exit_distance[map.index(i, j)]
		return here < 0 or (d >= 0 and d <= here + 1)
	var cats_def: Dictionary = sp["cats"]
	var balls_def: Dictionary = sp["balls"]
	_cat_timer -= dt
	if _cat_timer <= 0:
		_cat_timer = _rng.range(cats_def["interval"][0], cats_def["interval"][1])
		if cats.size() < float(cats_def["max"]):
			var spot: SvProjection.Vec2 = Placement.random_spot_near(map, player.gx, player.gy, Config.CAT.SPAWN_MIN_DISTANCE,
				Config.CAT.SPAWN_MAX_DISTANCE, _rng, ahead)
			if spot != null:
				var tint: float = _rng.pick(CAT_TINTS)
				var cat: Critters.Cat = Critters.Cat.new(spot.x, spot.y, tint)
				cats.push_back(cat)
				_world.add_entity(cat)
	_ball_timer -= dt
	if _ball_timer <= 0:
		_ball_timer = _rng.range(balls_def["interval"][0], balls_def["interval"][1])
		if balls.size() < float(balls_def["max"]):
			var spot: SvProjection.Vec2 = Placement.random_spot_near(map, player.gx, player.gy, Config.BALL.SPAWN_MIN_DISTANCE,
				Config.BALL.SPAWN_MAX_DISTANCE, _rng, ahead)
			if spot != null:
				var ball: Critters.Ball = Critters.Ball.new(spot.x, spot.y)
				balls.push_back(ball)
				_world.add_entity(ball)
				var events: Emitter = _world.events
				events.emit("ballSpawn", {"x": spot.x, "y": spot.y})

func _start_attack() -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var events: Emitter = _world.events
	if pug == null:
		var spot: SvProjection.Vec2 = Placement.random_spot_near(map, player.gx, player.gy, Config.BAGNASKIZ.SPAWN_DISTANCE - 2,
			Config.BAGNASKIZ.SPAWN_DISTANCE, _rng)
		if spot == null:
			spot = Placement.random_spot_near(map, player.gx, player.gy, 3, 6, _rng)
		if spot != null:
			pug = Critters.Bagnaskiz.new(spot.x, spot.y)
			pug.target = SvProjection.Vec2.new(player.gx, player.gy)
			_world.add_entity(pug)
	events.emit("attackStart", {"intensity": director.intensity(map.health())})

## `wave`: a PollutionWaveSettings (progress, count, radius, strength, distance).
func _start_pollution_wave(wave: Dictionary) -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var events: Emitter = _world.events
	var pi: int = floori(player.gx)
	var pj: int = floori(player.gy)
	var here: int = map.exit_distance[map.index(pi, pj)] if map.in_bounds(pi, pj) else -1
	var centers: Array[SvProjection.Vec2] = []
	var tiles: int = 0
	var radius: float = wave["radius"]
	var distance: Array = wave["distance"]
	var accepts: Callable = func(i: int, j: int) -> bool:
		var d: int = map.exit_distance[map.index(i, j)]
		if not (d >= 0 and (here < 0 or d <= here + 2)):
			return false
		# `centers.every(...)`.
		for p: SvProjection.Vec2 in centers:
			if not (JsMath.hypot(p.x - i - 0.5, p.y - j - 0.5) >= radius * 1.4):
				return false
		return true
	# The fallback's test (the TS writes it inline in the second call).
	var apart: Callable = func(i: int, j: int) -> bool:
		for p: SvProjection.Vec2 in centers:
			if not (JsMath.hypot(p.x - i - 0.5, p.y - j - 0.5) >= radius):
				return false
		return true
	# `for (let k = 0; k < wave.count; k++)`.
	var k: float = 0.0
	while k < float(wave["count"]):
		var spot: SvProjection.Vec2 = Placement.random_spot_near(map, player.gx, player.gy, distance[0], distance[1], _rng, accepts)
		if spot == null:
			spot = Placement.random_spot_near(map, player.gx, player.gy, distance[0], distance[1], _rng, apart)
		if spot == null:
			k += 1
			continue
		centers.push_back(spot)
		tiles += map.stamp_dirt(spot.x, spot.y, radius, wave["strength"])
		k += 1
	# One global cue per encounter; individual patches still appear through the dirt overlay.
	if tiles > 0 and centers.size() > 0:
		events.emit("pollutionSurge", {"x": centers[0].x, "y": centers[0].y, "radius": radius, "tiles": tiles})

## The greenest spot near Zampanò: where Bagnaskiz wants to go next.
func _pick_green_target() -> SvProjection.Vec2:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var roaming: Critters.Bagnaskiz = pug
	var best: SvProjection.Vec2 = SvProjection.Vec2.new(player.gx, player.gy)
	var best_score: float = -INF
	# The TS's `let clean` the callback counts into (godot/CLAUDE.md, rule 7).
	var acc: Dictionary = {"clean": 0.0}
	var count_clean: Callable = func(idx: int, _d: float, _i: int, _j: int) -> void:
		if map.playable[idx] != 0 and map.dirt[idx] < Config.POLLUTION.CLEAN_THRESHOLD:
			acc["clean"] += 1
	for _k: int in 14:
		var spot: SvProjection.Vec2 = Placement.random_spot_near(map, player.gx, player.gy, 1, 6, _rng)
		if spot == null:
			continue
		acc["clean"] = 0.0
		map.for_tiles_in_radius(spot.x, spot.y, 1.6, count_clean)
		var score: float = float(acc["clean"]) - 0.15 * JsMath.hypot(spot.x - roaming.gx, spot.y - roaming.gy)
		if score > best_score:
			best_score = score
			best = spot
	return best
