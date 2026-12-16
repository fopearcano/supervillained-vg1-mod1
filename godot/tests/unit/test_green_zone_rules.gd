## Godot-only (no TS twin): a smoke test of the Green Zone's controllers, Rules (godot/src/systems/green_zone/rules.gd)
## and Threats (threats.gd), built on LEVEL_1 with a fake WorldAccess (map, player, events, add_entity, remove_entity)
## and stepped as the GameScene steps them (Rules, then Threats while playing): a scripted stick round the start for
## 30 seconds of play (the cats' and the balls' first spawns fall inside), presses of PEE and BARK, no error logged;
## then the rules one at a time: a treat eaten, the exit reached, the lives lost, a bark reaching the pug.
## Step-by-step equality with the TS (tests/barkBack.test.ts's run, the event log, the dirt) is test_bark_back.gd's.
extends TestCase

const DT: float = 1.0 / 60.0

## A WorldAccess: what Rules and Threats read and call (the GameScene's members).
class FakeWorld extends RefCounted:
	var map: GameMap
	var player: Zampano
	var events: Emitter = Emitter.new()
	var entities: Array[Entity] = []
	## Removed entities, freed at the end: the rules read a treat's place after removing it, as the TS does (the World's
	## `destroy` queues the free).
	var removed: Array[Entity] = []

	func _init(p_map: GameMap, p_player: Zampano) -> void:
		map = p_map
		player = p_player

	func add_entity(e: Entity) -> void:
		entities.push_back(e)

	func remove_entity(e: Entity) -> void:
		entities.erase(e)
		removed.push_back(e)

	func dispose() -> void:
		for e: Entity in entities:
			e.free()
		for e: Entity in removed:
			e.free()
		entities.clear()
		removed.clear()
		player.free()
		events.clear()

## The world, the controllers, the input and what was heard (every event of events.gd counted).
class Walk extends RefCounted:
	var world: FakeWorld
	var rules: Rules
	var threats: Threats
	var input: SvInput = SvInput.new()
	var heard: Dictionary[String, int] = {}
	## The events in the order heard.
	var order: Array[String] = []

	## The GameScene's step while active: Rules, then Threats while playing.
	func step(n: int = 1) -> void:
		for k: int in n:
			rules.update(DT, input)
			if rules.state == "playing":
				threats.update(DT, input)

func _init() -> void:
	# The textures the walk's entities show (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("zampano_idle_S_0") or not Textures.textures.has("cat_idle_S_0"):
		Build.build_global_textures("current")

## A fresh map each walk: the rules stamp and clean its dirt.
func _walk(at: SvProjection.Vec2 = null) -> Walk:
	var map: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var spot: SvProjection.Vec2 = at if at != null else map.start
	var w: Walk = Walk.new()
	w.world = FakeWorld.new(map, Zampano.new(spot.x, spot.y))
	for type: String in Events.PAYLOAD_KEYS:
		w.heard[type] = 0
		var heard: Dictionary[String, int] = w.heard
		var order: Array[String] = w.order
		var count: Callable = func(_p: Variant) -> void:
			heard[type] += 1
			order.push_back(type)
		w.world.events.on(type, count)
	w.rules = Rules.new(w.world, Levels.LEVEL_1)
	w.threats = Threats.new(w.world, w.rules, Levels.LEVEL_1)
	return w

func test_thirty_seconds_of_a_scripted_stick_round_the_start_run_without_error() -> void:
	var w: Walk = _walk()
	var laid: int = w.rules.treats.size()
	check_eq(laid, int(Levels.LEVEL_1["spawns"]["treats"]["count"]), "the level's treats laid")
	check_eq(w.world.entities.size(), laid, "every treat added to the world")
	# The stick: the eight directions in turn, 0.75 s each, a stop now and then; PEE and BARK pressed on the way.
	var dirs: Array[SvProjection.Vec2] = [
		SvProjection.Vec2.new(0, -1), SvProjection.Vec2.new(-0.7, -0.7), SvProjection.Vec2.new(-1, 0),
		SvProjection.Vec2.new(-0.7, 0.7), SvProjection.Vec2.new(0, 1), SvProjection.Vec2.new(0.7, 0.7),
		SvProjection.Vec2.new(1, 0), SvProjection.Vec2.new(0.7, -0.7), SvProjection.Vec2.new(0, 0),
	]
	var time: float = 0.0
	for k: int in 1800:
		var d: SvProjection.Vec2 = dirs[int(k / 45.0) % dirs.size()]
		w.input.move.x = d.x
		w.input.move.y = d.y
		if k % 240 == 30:
			w.input.trigger("pee")
		if k % 150 == 90:
			w.input.trigger("bark")
		w.step()
		if w.rules.state == "playing":
			time += DT
	check_eq(w.rules.state, "playing")
	check_abs(w.rules.stats.time, time + _fetch_penalties(w), 1e-9, "the play time, penalties included")
	check_eq(w.rules.treats.size() + int(w.rules.stats.treats), laid, "eaten and left add up")
	check(w.heard["bark"] >= 1, "he barked")
	check(w.heard["pee"] + w.heard["peeEmpty"] >= 1, "he peed (or tried)")
	check_eq(w.heard["treat"], int(w.rules.stats.treats))
	check_eq(int(w.rules.stats.pees), w.heard["pee"])
	check_eq(int(w.rules.stats.poops), w.heard["poop"])
	check(w.threats.cats.size() <= int(Levels.LEVEL_1["spawns"]["cats"]["max"]), "at most the level's cats")
	check(w.threats.balls.size() <= int(Levels.LEVEL_1["spawns"]["balls"]["max"]), "at most the level's balls")
	check(w.rules.health > 0 and w.rules.health <= 1, "health in (0, 1]")
	w.world.dispose()

## The time the balls fetched added (BALL.TIME_PENALTY each).
func _fetch_penalties(w: Walk) -> float:
	return w.heard["fetch"] * Config.BALL.TIME_PENALTY

func test_a_treat_under_him_is_eaten() -> void:
	var w: Walk = _walk()
	var t: Items.Treat = w.rules.treats[0]
	var before: int = w.rules.treats.size()
	w.world.player.set_grid_position(t.gx, t.gy)
	w.step()
	check_eq(w.rules.treats.size(), before - 1)
	check(not w.rules.treats.has(t), "that treat is gone")
	check(w.world.removed.has(t), "removed from the world")
	check_bits(w.rules.stats.treats, 1)
	check_bits(w.rules.stats.score, Config.TREAT.SCORE)
	check_eq(w.heard["treat"], 1)
	check_eq(w.heard["score"], 1)
	check_eq(w.world.player.state, "eat")
	check_bits(w.rules.hunger.value, Config.HUNGER.MAX, "fed (full again)")
	w.world.dispose()

func test_at_the_exit_the_level_is_complete_and_the_clock_stops() -> void:
	var probe: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var w: Walk = _walk(probe.exit)
	w.step()
	check_eq(w.rules.state, "complete")
	check_eq(w.heard["levelComplete"], 1)
	check_eq(w.world.player.state, "exit")
	var played: float = w.rules.stats.time
	w.step(30)
	check_bits(w.rules.stats.time, played, "the clock stopped")
	check_near(w.rules.ended_for, 30 * DT)
	check_eq(w.heard["levelComplete"], 1, "once")
	w.world.dispose()

func test_two_lives_lost_is_the_game_over() -> void:
	var w: Walk = _walk()
	check_bits(w.rules.stats.lives, Config.LIVES.START)
	w.rules.lose_life()
	check_bits(w.rules.stats.lives, Config.LIVES.START - 1)
	check_eq(w.heard["lifeLost"], 1)
	check_bits(w.rules.hunger.value, Config.HUNGER.REFILL_ON_LIFE_LOST)
	check_eq(w.world.player.state, "hurt")
	check_bits(w.world.player.invulnerable, Config.PLAYER.HURT_INVULN)
	w.rules.lose_life()
	check_bits(w.rules.stats.lives, 0)
	check_eq(w.rules.state, "gameover")
	check_eq(w.heard["gameOver"], 1)
	w.rules.lose_life()
	check_eq(w.heard["lifeLost"], 2, "no life lost once it is over")
	w.world.dispose()

func test_a_pee_beside_a_tree_marks_it_once() -> void:
	# The first vertical prop the map has, and a walkable spot beside it.
	var probe: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var spot: SvProjection.Vec2 = null
	for p: GameMap.MapProp in probe.props:
		if not p.info.vertical:
			continue
		for o: SvProjection.Vec2 in [SvProjection.Vec2.new(0.9, 0), SvProjection.Vec2.new(-0.9, 0), SvProjection.Vec2.new(0, 0.9),
				SvProjection.Vec2.new(0, -0.9)]:
			if not probe.circle_blocked(p.x + o.x, p.y + o.y, Config.PLAYER.RADIUS):
				spot = SvProjection.Vec2.new(p.x + o.x, p.y + o.y)
				break
		if spot != null:
			break
	check(spot != null, "a tree to mark")
	var w: Walk = _walk(spot)
	w.rules.try_pee()
	check_eq(w.heard["pee"], 1)
	check_bits(w.rules.stats.marks, 1)
	check_bits(w.rules.stats.score, Config.BLADDER.MARK_SCORE, "the marking bonus")
	check_eq(w.world.player.state, "pee")
	# The pee spreads: steps until it is over; the pee clock is the rules'.
	w.step(int(ceilf(Config.BLADDER.MARK_TIME / DT)) + 2)
	check_eq(w.world.player.state, "free", "the pee over")
	w.rules.bladder.charges = w.rules.bladder.max_charges
	w.rules.try_pee()
	check_bits(w.rules.stats.marks, 2)
	check_bits(w.rules.stats.score, Config.BLADDER.MARK_SCORE + Config.BLADDER.SCORE, "the bonus paid once")
	w.world.dispose()

func test_a_bark_at_the_pug_in_front_reaches_him() -> void:
	var w: Walk = _walk()
	var player: Zampano = w.world.player
	player.face("N")
	var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector("N")
	var pug: Critters.Bagnaskiz = Critters.Bagnaskiz.new(player.gx + f.x * 2, player.gy + f.y * 2)
	pug.target = SvProjection.Vec2.new(pug.gx, pug.gy)
	w.threats.pug = pug
	w.world.add_entity(pug)
	check_bits(w.threats.bark_readiness, 1)
	w.input.trigger("bark")
	w.step()
	check_eq(w.heard["bark"], 1)
	check_eq(player.state, "bark")
	check(w.threats.bark_readiness < 1, "the cooldown runs")
	w.step(20)
	check_eq(w.heard["barkHit"], 1)
	check_bits(pug.hits, 1)
	check_bits(w.rules.stats.bark_hits, 1)
	w.world.dispose()

func test_the_scripted_attack_starts_at_its_progress_and_brings_the_pug() -> void:
	# The walkable tile nearest the level's scripted progress, a little past it.
	var probe: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var target: float = float(Levels.LEVEL_1["events"]["underAttack"]["scriptedProgress"]) + 0.02
	var best: SvProjection.Vec2 = null
	var best_d: float = INF
	for j: int in probe.height:
		for i: int in probe.width:
			if not probe.is_walkable(i, j) or probe.exit_distance[probe.index(i, j)] < 0:
				continue
			if probe.circle_blocked(i + 0.5, j + 0.5, Config.PLAYER.RADIUS):
				continue
			var d: float = absf(probe.progress_at(i + 0.5, j + 0.5) - target)
			if d < best_d:
				best_d = d
				best = SvProjection.Vec2.new(i + 0.5, j + 0.5)
	var w: Walk = _walk(best)
	w.step()
	check_eq(w.heard["attackStart"], 1)
	check_eq(w.threats.director.state, "attack")
	check(w.threats.pug != null, "the pug came")
	check(w.world.entities.has(w.threats.pug), "in the world")
	check(w.heard["pollutionSurge"] >= 1, "the waves behind that progress broke out at once")
	w.step(120)
	check_eq(w.heard["attackStart"], 1, "once")
	w.world.dispose()
