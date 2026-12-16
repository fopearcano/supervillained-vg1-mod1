## Godot-only (no TS twin): a smoke test of the band's ambush on the stage (godot/src/systems/green_zone/ambush.gd), with
## the real AmbushDirector, AmbushEntry, Placement.random_spot_near, Actor and Zampano over LEVEL_1's map, a fake world
## (map, player, events, add_entity, remove_entity) and fake rules (a Rules recording drop_poop): the whole sequence from waiting to done
## (the voices from off-screen, NOW! and the rush, the fright with its barks and piles, the leave, the band gone), the
## skip, and a bark-back. Step by step equality with the TS (tests/barkBack.test.ts's run) is test_bark_back.gd's.
extends TestCase

const DT: float = 1.0 / 60.0

## The view the ambush reads (the TS's ViewSize), the barkBack test's.
const VIEW: Dictionary = {"w": 216.0, "h": 400.0}

var _map: GameMap = null

## A WorldAccess: what Ambush reads and calls (the GameScene's members).
class FakeWorld extends RefCounted:
	var map: GameMap
	var player: Zampano
	var events: Emitter = Emitter.new()
	var entities: Array[Entity] = []
	## Actors added and removed (the band; the treats the rules lay are not counted).
	var added: int = 0
	var removed: int = 0

	func _init(p_map: GameMap, p_player: Zampano) -> void:
		map = p_map
		player = p_player

	func add_entity(e: Entity) -> void:
		entities.push_back(e)
		if e is Actor:
			added += 1

	func remove_entity(e: Entity) -> void:
		entities.erase(e)
		if e is Actor:
			removed += 1
		e.free()

	## Frees what is left (a failed run) and the player.
	func dispose() -> void:
		for e: Entity in entities:
			e.free()
		entities.clear()
		player.free()
		events.clear()

## The walk's Rules as the ambush uses them: the band's piles, recorded (the map is shared by the tests: nothing is
## stamped on it). The real constructor lays LEVEL_1's treats through the fake world.
class FakeRules extends Rules:
	var piles: Array[SvProjection.Vec2] = []

	func _init(world: FakeWorld) -> void:
		super(world, Levels.LEVEL_1)

	func drop_poop(x: float, y: float) -> Items.PoopPile:
		piles.push_back(SvProjection.Vec2.new(x, y))
		return null

func _init() -> void:
	# The band's frames (the actors' clips: the squat's length is read from the poop clip).
	if not Textures.textures.has("bagnaskiz_idle_S_0") and not Textures.textures.has("knight_idle_S_0"):
		Build.build_global_textures("current")

func _the_map() -> GameMap:
	if _map == null:
		_map = GameMap.new(Level.load_level(Levels.LEVEL_1))
	return _map

## The walkable tile centre whose route progress is nearest `target`.
func _spot_at(map: GameMap, target: float) -> SvProjection.Vec2:
	var best: SvProjection.Vec2 = null
	var best_d: float = INF
	for j: int in map.height:
		for i: int in map.width:
			if not map.is_walkable(i, j) or map.exit_distance[map.index(i, j)] < 0:
				continue
			if not AmbushEntry.stands_at(map, i + 0.5, j + 0.5):
				continue
			var d: float = absf(map.progress_at(i + 0.5, j + 0.5) - target)
			if d < best_d:
				best_d = d
				best = SvProjection.Vec2.new(i + 0.5, j + 0.5)
	return best

static func _view() -> Dictionary:
	return VIEW

func _ambush(world: FakeWorld, rules: FakeRules) -> Ambush:
	var settings: Dictionary = Levels.LEVEL_1["events"]["ambush"]
	return Ambush.new(world, rules, settings, float(Levels.LEVEL_1["seed"]), func() -> Dictionary: return _view())

## One step of the walk as the barkBack test makes it: his legs, then the band.
func _step(world: FakeWorld, ambush: Ambush) -> void:
	world.player.set_intent(0, 0)
	world.player.update_movement(DT, world.map)
	ambush.update(DT)

func test_waiting_to_done() -> void:
	var map: GameMap = _the_map()
	var settings: Dictionary = Levels.LEVEL_1["events"]["ambush"]
	var before: SvProjection.Vec2 = _spot_at(map, (float(settings["warnFrom"]) + float(settings["at"])) / 2)
	var past: SvProjection.Vec2 = _spot_at(map, float(settings["at"]) + 0.02)
	check(before != null and past != null, "spots on the route")
	if before == null or past == null:
		return
	var world: FakeWorld = FakeWorld.new(map, Zampano.new(before.x, before.y))
	var rules: FakeRules = FakeRules.new(world)
	var heard: Dictionary[String, int] = {}
	for k: String in ["ambushVoice", "ambushNow", "ambushJump", "ambushScare", "ambushBark", "bandPoop",
			"ambushLeave", "bandFlinch"]:
		heard[k] = 0
		world.events.on(k, func(_p: Variant) -> void: heard[k] += 1)
	var ambush: Ambush = _ambush(world, rules)
	check_eq(ambush.director.phase, "waiting")
	check(ambush.holds_attack, "the pug waits while the band lies in wait")
	check(not ambush.revealed, "out of sight")
	check_eq(ambush.targets().size(), 0, "no targets before the rush")
	check_eq(ambush.bark_back(world.player.gx, world.player.gy, 1, 0), 0, "no bark-back before the rush")
	# Between warnFrom and at: the voices from off-screen.
	for n: int in 600:
		_step(world, ambush)
	check_eq(ambush.director.phase, "voices")
	check(heard["ambushVoice"] > 1, "voices heard: %d" % heard["ambushVoice"])
	check_eq(world.added, 0, "nobody on the stage yet")
	# At the middle: NOW! and the rush, at once.
	world.player.set_grid_position(past.x, past.y)
	_step(world, ambush)
	check_eq(heard["ambushNow"], 1)
	check_eq(heard["ambushJump"], 1)
	check_eq(ambush.director.phase, "jump")
	var band: Array = settings["band"]
	check_eq(world.added, band.size(), "the band on the stage")
	check_eq(ambush.band.size(), band.size())
	check(ambush.revealed, "revealed")
	check_eq(ambush.targets().size(), band.size(), "targets in the rush")
	for k: int in ambush.band.size():
		var m: Ambush.Member = ambush.band[k]
		check_eq(m.key, band[k])
		check_eq(m.actor.label, "band-%s" % band[k])
		check_eq(m.actor.who, band[k])
	var steps: int = 0
	var scared: bool = false
	var barked_back: int = 0
	while ambush.director.phase != "done" and steps < 1200:
		_step(world, ambush)
		steps += 1
		if ambush.frightening and not scared:
			scared = true
			check_eq(world.player.state, "scared", "frozen with fright")
			# He barks back at the leader: it is reached, the fright runs shorter.
			var lead: Actor = ambush.band[0].actor
			barked_back = ambush.bark_back(world.player.gx, world.player.gy, lead.gx - world.player.gx,
				lead.gy - world.player.gy)
	check_eq(ambush.director.phase, "done", "done after %d steps" % steps)
	check(scared, "the fright came")
	check(barked_back >= 1, "the bark-back reached the leader")
	check_eq(heard["bandFlinch"], barked_back)
	check_bits(ambush.director.cut_by, Config.AMBUSH.BARK_BACK_CUT, "the fright cut once")
	check_eq(heard["ambushScare"], 1)
	check_eq(heard["ambushLeave"], 1)
	check(heard["ambushBark"] > 0, "barks round him")
	check(heard["bandPoop"] > 0, "piles dropped")
	check_eq(rules.piles.size(), heard["bandPoop"], "every pile through drop_poop")
	check_eq(world.removed, band.size(), "the band gone")
	check_eq(ambush.band.size(), 0)
	check(not ambush.revealed, "gone")
	check(ambush.holds_attack, "the grace after they leave")
	check(not ambush.director.was_skipped, "not skipped")
	# The grace runs out.
	for n: int in int(Config.AMBUSH.ATTACK_GRACE * 60) + 2:
		_step(world, ambush)
	check(not ambush.holds_attack, "the pug may attack again")
	world.dispose()

func test_skip() -> void:
	var map: GameMap = _the_map()
	var world: FakeWorld = FakeWorld.new(map, Zampano.new(map.start.x, map.start.y))
	var rules: FakeRules = FakeRules.new(world)
	var ambush: Ambush = _ambush(world, rules)
	ambush.skip()
	check_eq(ambush.director.phase, "done")
	check(ambush.director.was_skipped, "skipped")
	check_eq(world.added, 0, "nobody came")
	check_eq(rules.piles.size(), 0, "no piles")
	world.dispose()
