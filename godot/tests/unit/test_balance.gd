## Port of tests/balance.test.ts
extends TestCase
## Level 1 balance (bot): every it() of describe('level 1 balance (bot)') as a test_* method, in its order, on the
## Godot park (Placement.place_treats, godot/src/systems/green_zone/placement.gd), Needs.Hunger and Needs.Digestion.
## `toBe` of a number is check_bits / check_eq.
## Godot-only, for speed and output-neutral: the bot's two distance tests (`Math.hypot(...) < greed` and
## `< TREAT.PICKUP_RADIUS`) first skip a treat whose |dx| or |dy| is already at least the bound: JsMath.hypot (V8's,
## exact) is never below max(|dx|, |dy|), so those can never pass, and the same treats are picked as in the TS.

## The road's corners in world units (its tile coordinates name tile centres).
static func _road() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for p: SvProjection.Vec2 in Levels.GREEN_ZONE_ROAD:
		out.append(SvProjection.Vec2.new(p.x + 0.5, p.y + 0.5))
	return out

## The bot's result: `{ time, eaten, minHunger, walked, fast, poops }`.
class Result extends RefCounted:
	var time: float
	var eaten: float
	var min_hunger: float
	var walked: float
	var fast: float
	var poops: float

## Balancing sanity check: a simple bot walks Level 1 from S to E at walking speed, detouring to
## treats within `greed` tiles. The 'spine' bot follows the BFS gradient to the exit (west first,
## so it takes the gravel spine along the park's west and south edges); the 'road' bot follows
## the main road, the diagonal a player holding "up" walks. `fast` is the longest walk (tiles)
## between two treats eaten.
func _simulate(greed: float, walker: String = "spine") -> Result:
	var road: Array[SvProjection.Vec2] = _road()
	var map: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var treats: Array[SvProjection.Vec2] = Placement.place_treats(map, Levels.LEVEL_1["spawns"]["treats"],
		float(Levels.LEVEL_1["seed"]))
	var hunger: Needs.Hunger = Needs.Hunger.new()
	var x: float = map.start.x
	var y: float = map.start.y
	var t: float = 0.0
	var eaten: float = 0.0
	var min_hunger: float = Config.HUNGER.MAX
	var corner: int = 1
	var walked: float = 0.0
	var since_food: float = 0.0
	var fast: float = 0.0
	var dt: float = 0.05
	while t < 400:
		if JsMath.hypot(x - map.exit.x, y - map.exit.y) < 0.8:
			break
		var tx: float
		var ty: float
		var near_ones: Array[SvProjection.Vec2] = []
		for p: SvProjection.Vec2 in treats:
			if absf(p.x - x) >= greed or absf(p.y - y) >= greed:
				continue
			if JsMath.hypot(p.x - x, p.y - y) < greed:
				near_ones.append(p)
		var by_distance: Callable = func(a: SvProjection.Vec2, b: SvProjection.Vec2) -> float:
			return JsMath.hypot(a.x - x, a.y - y) - JsMath.hypot(b.x - x, b.y - y)
		StableSort.sort(near_ones, by_distance)
		var near: SvProjection.Vec2 = near_ones[0] if near_ones.size() > 0 else null
		if near != null:
			tx = near.x
			ty = near.y
		elif walker == "road":
			while corner < road.size() - 1 and JsMath.hypot(road[corner].x - x, road[corner].y - y) < 0.3:
				corner += 1
			tx = road[corner].x
			ty = road[corner].y
		else:
			var i: int = floori(x)
			var j: int = floori(y)
			var here: int = map.exit_distance[map.index(i, j)]
			var best_i: int = i
			var best_j: int = j
			var best_d: float = INF if here < 0 else float(here)
			for ab: PackedInt32Array in [PackedInt32Array([1, 0]), PackedInt32Array([-1, 0]), PackedInt32Array([0, 1]),
					PackedInt32Array([0, -1])]:
				var a: int = ab[0]
				var b: int = ab[1]
				if not map.is_walkable(i + a, j + b):
					continue
				var d: int = map.exit_distance[map.index(i + a, j + b)]
				if d >= 0 and d < best_d:
					best_i = i + a
					best_j = j + b
					best_d = d
			tx = best_i + 0.5
			ty = best_j + 0.5
		var dx: float = tx - x
		var dy: float = ty - y
		var length: float = JsMath.hypot(dx, dy)
		var step: float = JsMath.min(length, Config.PLAYER.WALK_SPEED * dt)
		if length > 1e-6:
			x += (dx / length) * step
			y += (dy / length) * step
		walked += step
		since_food += step
		var k: int = treats.size() - 1
		while k >= 0:
			var q: SvProjection.Vec2 = treats[k]
			if absf(q.x - x) < Config.TREAT.PICKUP_RADIUS and absf(q.y - y) < Config.TREAT.PICKUP_RADIUS \
					and JsMath.hypot(q.x - x, q.y - y) < Config.TREAT.PICKUP_RADIUS:
				treats.remove_at(k)
				hunger.feed(Config.TREAT.HUNGER)
				eaten += 1
				fast = JsMath.max(fast, since_food)
				since_food = 0.0
			k -= 1
		hunger.update(dt, "walk")
		min_hunger = JsMath.min(min_hunger, hunger.value)
		t += dt
	fast = JsMath.max(fast, since_food)
	var r: Result = Result.new()
	r.time = t
	r.eaten = eaten
	r.min_hunger = min_hunger
	r.walked = walked
	r.fast = fast
	r.poops = floorf((eaten * Config.TREAT.DIGESTION) / Config.DIGESTION.MAX)
	return r

# --- describe('level 1 balance (bot)') ----------------------------------------------------------------------------------

func test_the_shortest_walk_is_long_not_eating_at_all_leaves_him_hungry_and_a_real_walk_without_food_starves_him() -> void:
	var r: Result = _simulate(0)
	# A long walk in tiles (its time depends on PLAYER.WALK_SPEED).
	check(r.time * Config.PLAYER.WALK_SPEED > 150, "a long walk: %s tiles" % (r.time * Config.PLAYER.WALK_SPEED))
	check(r.time < 110, "time %s < 110" % r.time)
	# The owner's 40 s from full to starving (walking or running) is longer than the shortest walks
	# (it was 19.4 s from 70, and not eating at all lost a life even on the road). Measured,
	# eating nothing: the spine (155 tiles, 35.3 s) ends at 12 hunger, hungry (LOW_WARNING 50); the
	# road a player walks straight (122 tiles, 27.8 s) at 31, hungry too. A dog going for the groups
	# he sees (the road bot at 5 tiles of greed: 254 tiles, 57.7 s) would starve on the way without
	# the food he eats there.
	var end: float = Config.HUNGER.START - Config.HUNGER.DRAIN_WALK * r.time
	check(end < Config.HUNGER.LOW_WARNING, "end %s < LOW_WARNING" % end)
	check(end > 0, "end %s > 0" % end)
	check(Config.HUNGER.START - Config.HUNGER.DRAIN_WALK * _simulate(0, "road").time < Config.HUNGER.LOW_WARNING, "road")
	# Walking for the whole par time (240 s) without food loses lives: it burns six full bars
	# (600), a life lost at 40 s and every 20 s after it (each refills him halfway).
	check(Config.HUNGER.START - Config.HUNGER.DRAIN_WALK * float(Levels.LEVEL_1["parTime"]) < 0, "par time")

func test_eating_treats_along_the_way_keeps_zampano_out_of_the_hungry_band_with_few_poops_to_clean() -> void:
	# "Alive" is too easy a bound on walks this short: the bound is the hungry line (LOW_WARNING,
	# 50). Measured with the 160 treats in groups, S trails among them, none stacked up the
	# screen (TREAT.MIN_SCREEN_GAP): at 2.5 tiles of greed the spine bot eats 31 (43.0 s, 1 poop,
	# hunger never below 65), the road bot 70 (38.0 s, 2 poops: 70 x 3.5 / 100; never below 89);
	# before 7 groups turned where they lay for the gap, 26 and 65 (0 and 2 poops, never below 64
	# and 86). Without the food the spine walk would starve him and the road one end at 11. With
	# the old 88 treats and 26 digestion it was 21 and 48 eaten, 5 and 12 poops.
	for walker: String in ["spine", "road"]:
		var r: Result = _simulate(2.5, walker)
		check(r.min_hunger > Config.HUNGER.LOW_WARNING, "%s: min hunger %s" % [walker, r.min_hunger])
		check(r.eaten >= 10, "%s: eaten %s" % [walker, r.eaten])
		check(r.poops <= 2, "%s: poops %s" % [walker, r.poops])
		check(r.time < float(Levels.LEVEL_1["parTime"]), "%s: time %s" % [walker, r.time])
	# Eating still costs poops: the dog that eats what he meets on the road poops on the way.
	check(_simulate(2.5, "road").poops >= 1, "the road bot poops")

func test_a_dog_meets_a_group_every_so_often_never_a_long_stretch_without_food() -> void:
	# `fast`, the longest walk between two treats eaten. Measured: the road bot 18.9 tiles at 2.5
	# tiles of greed; a dog going for any group within 5 tiles (on screen) 29.9 on the spine and
	# 35.2 on the road, eating 77 and 88 of the 160 (2 and 3 poops): the road bot's 35 go from a
	# treat at 0.91 of the walk back to a bend of the road the S trail at 0.83 drew it past, and
	# on again to the arc of 5 at 0.97, 6.4 tiles from that treat (just beyond its 5): not a gap
	# between groups (no player walks back). The spine bot at 2.5 tiles goes 61 tiles without
	# food along the hedges (the groups keep to the open) and is still never below 65 hunger.
	# Before 7 groups turned where they lay for TREAT.MIN_SCREEN_GAP (that arc among them, then
	# 5.4 tiles from the treat): 24.9; 29.9 and 34.1, eating 71 and 88. Before the S trails: 25.7;
	# 32.3 and 18.5, eating 49 and 89; 82 tiles.
	var road_fast: float = _simulate(2.5, "road").fast
	check(road_fast <= 30, "road fast %s" % road_fast)
	for walker: String in ["spine", "road"]:
		var r: Result = _simulate(5, walker)
		check(r.fast <= 36, "%s: fast %s" % [walker, r.fast])
		check(r.eaten >= 40, "%s: eaten %s" % [walker, r.eaten])
		check(r.poops <= 3, "%s: poops %s" % [walker, r.poops])

func test_eating_every_treat_of_the_walk_makes_about_5_poops_not_22() -> void:
	var map: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var n: int = Placement.place_treats(map, Levels.LEVEL_1["spawns"]["treats"], float(Levels.LEVEL_1["seed"])).size()
	# 160 x 3.5 = 560: 5 poops and a meter at 60 (88 x 26 = 2288 made 22 before).
	var poops: float = floorf((n * Config.TREAT.DIGESTION) / Config.DIGESTION.MAX)
	check(poops >= 5, "poops %s >= 5" % poops)
	check(poops <= 6, "poops %s <= 6" % poops)
	# The same through the real meter, one treat at a time, each poop done as soon as it is due.
	var d: Needs.Digestion = Needs.Digestion.new()
	var made: float = 0.0
	for k: int in n:
		d.add(Config.TREAT.DIGESTION)
		while d.warning or d.due:
			if d.update(Config.DIGESTION.WARNING_TIME) == "poop" or d.due:
				made += 1
				d.done()
	check_bits(made, poops)

func test_still_offers_more_food_than_a_walk_at_par_time_burns() -> void:
	# 6 hunger per treat: 160 treats offer 960, while walking for the whole par time (240 s)
	# burns 400 (1.67 a second; 864 at the 3.6 it was). It was 16 a treat (2560 offered), and
	# hunger never mattered.
	var map: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var offer: float = Placement.place_treats(map, Levels.LEVEL_1["spawns"]["treats"],
		float(Levels.LEVEL_1["seed"])).size() * Config.TREAT.HUNGER
	check(offer > Config.HUNGER.DRAIN_WALK * float(Levels.LEVEL_1["parTime"]), "offer %s" % offer)
