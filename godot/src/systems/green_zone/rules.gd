## Port of src/systems/greenZone/rules.ts
class_name Rules
extends RefCounted
## Core gameplay rules: hunger, treats, digestion & poops, bladder & pees, drinking,
## pollution/cleaning, lives, scoring, exit. Threats (cats, balls, Bagnaskiz) plug in via hooks.
##
## (What the rules need from the scene, the TS interface `WorldAccess`, is any Object with `map` (a GameMap), `player`
## (a Zampano), `events` (an Emitter: the Green Zone's events, systems/green_zone/events.gd, Dictionary payloads) and
## `add_entity(e)`, `remove_entity(e)`: the GameScene, or a test's fake; it is typed Object and its members are read
## into typed locals. The TS `ActivePee` is the inner class `Rules.ActivePee`; a RunState is a String ("playing",
## "complete", "gameover"). The TS getters `health`, `stars`, `endedFor`, `poopWarning` are read-only properties
## (`ended_for`, `poop_warning`). The private members are `_world`, `_pees`, `_marked` (the TS Set: a Dictionary of
## prop id -> true), `_in_water`, `_exit_time`, `_do_poop`, `_check_drink`, `_check_treats`. score's `label` left
## undefined by the TS is "" (events.gd). `update` takes the game's SvInput.)

## A pee in progress: the cleaned area spreads outward like paint.
class ActivePee extends RefCounted:
	var x: float
	var y: float
	var radius: float
	var elapsed: float
	var duration: float

	func _init(p_x: float, p_y: float, p_radius: float, p_elapsed: float, p_duration: float) -> void:
		x = p_x
		y = p_y
		radius = p_radius
		elapsed = p_elapsed
		duration = p_duration


var stats: Scoring.LevelStats
var hunger: Needs.Hunger = Needs.Hunger.new()
var digestion: Needs.Digestion = Needs.Digestion.new()
var bladder: Needs.Bladder = Needs.Bladder.new()
var treats: Array[Items.Treat] = []
var poops: Array[Items.PoopPile] = []
var _pees: Array[ActivePee] = []
## Props already marked: the marking bonus is paid once per tree/pole/bush.
var _marked: Dictionary[int, bool] = {}
## Was Zampanò standing in water on the previous step (for the splash event).
var _in_water: bool = false
## "playing" | "complete" | "gameover".
var state: String = "playing"
## Extra per-step hooks (threat systems): Callables taking dt.
var hooks: Array[Callable] = []
## Seconds since the level ended.
var _exit_time: float = 0.0

## The WorldAccess (see the header).
var _world: Object
## The LevelDef (a Dictionary).
var level: Dictionary

## `start_lives`: lives at the start (the title's counter; LIVES.START by default).
func _init(world: Object, p_level: Dictionary, start_lives: float = Config.LIVES.START) -> void:
	_world = world
	level = p_level
	stats = Scoring.new_stats(start_lives)
	var map: GameMap = world.map
	var spawns: Dictionary = p_level["spawns"]
	for p: SvProjection.Vec2 in Placement.place_treats(map, spawns["treats"], p_level["seed"]):
		var t: Items.Treat = Items.Treat.new(p.x, p.y)
		treats.push_back(t)
		world.add_entity(t)

var health: float:
	get:
		var map: GameMap = _world.map
		return map.health()

var stars: float:
	get:
		return Scoring.stars_from_health(health)

## `label` "" is the TS's undefined.
func add_score(amount: float, x: float, y: float, label: String = "") -> void:
	stats.score += amount
	var events: Emitter = _world.events
	events.emit("score", {"x": x, "y": y, "amount": amount, "label": label})

func update(dt: float, input: SvInput) -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var events: Emitter = _world.events
	if state != "playing":
		_exit_time += dt
		player.set_intent(0, 0)
		player.update_movement(dt, map)
		return
	stats.time += dt

	if input.consume("pee"):
		try_pee()

	player.energy.recovery = Config.ENERGY.HUNGRY_RECOVERY if hunger.value <= Config.HUNGER.LOW_WARNING else 1.0
	player.set_intent(input.move.x, input.move.y, input.run_held, input.move_analog)
	player.update_movement(dt, map)
	if player.energy_event == "empty":
		events.emit("tired", {"x": player.gx, "y": player.gy})

	# Needs
	# An Activity: "idle" | "walk" | "run".
	var activity: String = "idle" if not player.moving else ("run" if player.running else "walk")
	if hunger.update(dt, activity):
		lose_life()

	# When the warning expires the poop is due; it happens as soon as Zampanò is free. The
	# warning waits while he cannot move (scared, fetching, peeing, drinking or hurt): its seconds
	# are for finding a bush.
	digestion.update(dt if player.controllable else 0.0)
	if digestion.due and player.state == "free":
		_do_poop()

	bladder.update(dt)
	_check_drink()
	_check_treats()

	# Pees spread, poops spread, poops get neutralized.
	for k: int in range(_pees.size() - 1, -1, -1):
		var p: ActivePee = _pees[k]
		p.elapsed += dt
		var t: float = JsMath.min(1, p.elapsed / p.duration)
		var r: float = p.radius * (1 - (1 - t) * (1 - t))
		map.clean(p.x, p.y, r)
		for poop: Items.PoopPile in poops:
			if not poop.cleaned and JsMath.hypot(poop.gx - p.x, poop.gy - p.y) <= r:
				poop.cleaned = true
				add_score(Config.POOP.CLEAN_SCORE, poop.gx, poop.gy, "CLEAN!")
				events.emit("poopCleaned", {"x": poop.gx, "y": poop.gy, "score": Config.POOP.CLEAN_SCORE})
		if t >= 1:
			_pees.remove_at(k)
	for k: int in range(poops.size() - 1, -1, -1):
		var poop: Items.PoopPile = poops[k]
		if not poop.step(dt, map):
			poops.remove_at(k)
			_world.remove_entity(poop)

	# `for (const h of this.hooks)`: JS's array iterator reads the length at each step (a hook pushed meanwhile runs).
	var h: int = 0
	while h < hooks.size():
		hooks[h].call(dt)
		h += 1

	# Exit
	if JsMath.hypot(player.gx - map.exit.x, player.gy - map.exit.y) < 0.8:
		state = "complete"
		player.start_action("exit", 999)
		events.emit("levelComplete", {"x": player.gx, "y": player.gy})

func try_pee() -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var events: Emitter = _world.events
	if not player.controllable or player.state == "bark":
		return
	if not bladder.use():
		events.emit("peeEmpty", {"x": player.gx, "y": player.gy})
		return
	var target: GameMap.MapProp = map.nearest_prop(player.gx, player.gy, Config.PLAYER.MARK_DISTANCE,
		func(p: GameMap.MapProp) -> bool: return p.info.vertical)
	var marking: bool = target != null
	if target != null:
		# Lift the leg toward the object: face it sideways.
		player.face(SvProjection.dir_from_grid_vector(target.x - player.gx, target.y - player.gy, player.facing))
	var radius: float = Config.BLADDER.MARK_RADIUS if marking else Config.BLADDER.RADIUS
	var duration: float = Config.BLADDER.MARK_TIME if marking else Config.BLADDER.PEE_TIME
	player.start_action("pee", duration)
	stats.pees += 1
	var cx: float = (player.gx + target.x) / 2 if target != null else player.gx
	var cy: float = (player.gy + target.y) / 2 if target != null else player.gy
	_pees.push_back(ActivePee.new(cx, cy, radius, 0, duration))
	var first_mark: bool = target != null and not _marked.has(target.id)
	if target != null:
		_marked[target.id] = true
	var score: float = Config.BLADDER.MARK_SCORE if first_mark else Config.BLADDER.SCORE
	if marking:
		stats.marks += 1
	add_score(score, player.gx, player.gy, "MARKING!" if first_mark else "")
	events.emit("pee", {"x": cx, "y": cy, "marking": marking, "radius": radius, "score": score})

## A poop pile on the ground: it pollutes at once, spreads, shows on the radar and is cleaned by
## a pee. Zampanò's own (_do_poop) also count in his POOPS; the band's (systems/green_zone/ambush.gd) do not.
func drop_poop(x: float, y: float) -> Items.PoopPile:
	var pile: Items.PoopPile = Items.drop_pile(_world, x, y)
	poops.push_back(pile)
	return pile

func _do_poop() -> void:
	var player: Zampano = _world.player
	var events: Emitter = _world.events
	# Drop it just behind Zampanò.
	var v: SvProjection.Vec2 = Needs.poop_offset(player.vx, player.vy)
	var pile: Items.PoopPile = drop_poop(player.gx + v.x, player.gy + v.y)
	var surface: String = pile.surface
	player.start_action("poop", Config.DIGESTION.SQUAT_TIME)
	player.bump(Config.DIGESTION.SQUAT_BUMP)
	stats.poops += 1
	var next: String = digestion.done()
	events.emit("poop", {"x": pile.gx, "y": pile.gy, "surface": surface})
	if next == "warning":
		events.emit("digestWarning", {"x": player.gx, "y": player.gy})

func _check_drink() -> void:
	var player: Zampano = _world.player
	var map: GameMap = _world.map
	var events: Emitter = _world.events
	var on_water: bool = map.is_water_at(player.gx, player.gy)
	if on_water and not _in_water:
		events.emit("splash", {"x": player.gx, "y": player.gy})
	_in_water = on_water
	if not player.controllable or not bladder.can_drink:
		return
	var fountain: GameMap.MapProp = null
	if not on_water:
		fountain = map.nearest_prop(player.gx, player.gy, Config.PLAYER.DRINK_DISTANCE,
			func(p: GameMap.MapProp) -> bool: return p.kind == "fountain")
	if not on_water and fountain == null:
		return
	if bladder.drink():
		if fountain != null:
			player.face(SvProjection.dir_from_grid_vector(fountain.x - player.gx, fountain.y - player.gy, player.facing))
		player.start_action("drink", Config.BLADDER.DRINK_TIME)
		events.emit("drink", {"x": player.gx, "y": player.gy})

func _check_treats() -> void:
	var player: Zampano = _world.player
	var events: Emitter = _world.events
	for k: int in range(treats.size() - 1, -1, -1):
		var t: Items.Treat = treats[k]
		if JsMath.hypot(t.gx - player.gx, t.gy - player.gy) > Config.TREAT.PICKUP_RADIUS:
			continue
		treats.remove_at(k)
		_world.remove_entity(t)
		hunger.feed(Config.TREAT.HUNGER)
		stats.treats += 1
		add_score(Config.TREAT.SCORE, t.gx, t.gy)
		if player.state == "free":
			player.start_action("eat", Config.TREAT.EAT_TIME)
		player.bump(Config.TREAT.EAT_BUMP)
		events.emit("treat", {"x": t.gx, "y": t.gy, "score": Config.TREAT.SCORE})
		if digestion.add(Config.TREAT.DIGESTION) == "warning":
			events.emit("digestWarning", {"x": player.gx, "y": player.gy})

func lose_life() -> void:
	var player: Zampano = _world.player
	var events: Emitter = _world.events
	if state != "playing":
		return
	stats.lives -= 1
	events.emit("lifeLost", {"x": player.gx, "y": player.gy, "lives": stats.lives})
	if stats.lives <= 0:
		stats.lives = 0.0
		state = "gameover"
		player.start_action("hurt", 999)
		events.emit("gameOver", {"x": player.gx, "y": player.gy})
		return
	hunger.value = Config.HUNGER.REFILL_ON_LIFE_LOST
	# Frozen with fright (the band's ambush) he stays frozen: the flinch would let him walk off.
	if player.state != "scared":
		player.start_action("hurt", 0.6)
	player.invulnerable = Config.PLAYER.HURT_INVULN

## Seconds since the level ended (for end-of-level timing).
var ended_for: float:
	get:
		return _exit_time

## Remaining warning time (for the HUD bubble), or -1.
var poop_warning: float:
	get:
		return digestion.warning_left if digestion.warning else (0.0 if digestion.due else -1.0)
