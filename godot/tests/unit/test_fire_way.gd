extends TestCase
## The way out of a spreading fire (systems/story/fire_way.gd), on small stages: `#` a wall, `.` ground, `*` ground alight.


## [map, burning] of the rows.
func _stage(rows: Array) -> Array:
	var burning: Dictionary = {}
	var plain: Array = []
	for j: int in rows.size():
		var row: String = rows[j]
		for i: int in row.length():
			if row[i] == "*":
				burning[j * row.length() + i] = true
		plain.append(row.replace("*", "."))
	return [GameMap.new(Level.parse_ascii_map(plain, ".", false)), burning]


## The next tile's middle on the way out from (i, j), the goal at (gi, gj); [] for null.
func _next(rows: Array, gi: int, gj: int, i: int, j: int) -> Array:
	var st: Array = _stage(rows)
	var map: GameMap = st[0]
	var at: SvProjection.Vec2 = FireWay.next(map, FireWay.clear_from(map, st[1], map.index(gi, gj)), {}, i, j)
	return [] if at == null else [at.x, at.y]


func test_the_ground_that_leads_to_the_goal_stops_at_walls_and_flames() -> void:
	var st: Array = _stage(["S......", "..#*#..", "..#.#..", "..#.#..", "..#*#..", "......."])
	var map: GameMap = st[0]
	check(not map.is_walkable(2, 2) and map.is_walkable(3, 2) and map.is_walkable(3, 1), "the stage: a lane between walls")
	var open: PackedByteArray = FireWay.clear_from(map, st[1], map.index(6, 5))
	for q: Array in [[6, 5, 1], [0, 0, 1], [3, 0, 1], [3, 5, 1], [0, 5, 1], [3, 1, 0], [3, 4, 0], [3, 2, 0], [3, 3, 0], [2, 2, 0]]:
		check_eq(open[map.index(q[0], q[1])], q[2], "(%d, %d)" % [q[0], q[1]])
	check_eq(open.count(1), 7 * 6 - 12, "all the ground but the lane")
	# With one end clear the lane leads there.
	(st[1] as Dictionary).erase(map.index(3, 4))
	check_eq(FireWay.clear_from(map, st[1], map.index(6, 5)).count(1), 7 * 6 - 9, "the lane too, up to its flame")


func test_the_way_out_is_the_nearest_through_the_flames_never_through_a_wall() -> void:
	# In the band: by the nearer side, whichever leads to the goal.
	var band: Array = ["S....", "*****", "*****", "*****", "....."]
	check_eq(_next(band, 4, 4, 2, 3), [2.5, 4.5], "down, to the goal's side")
	check_eq(_next(band, 4, 4, 2, 1), [2.5, 2.5], "from the top row too: above it is shut off from the goal")
	check_eq(_next(band, 0, 0, 2, 3), [2.5, 2.5], "the goal above: up")
	# Shut in on clear ground: the shortest way over the ring.
	var ring: Array = ["S.....", ".****.", ".*..*.", ".****.", "......"]
	check_eq(_next(ring, 0, 0, 2, 2), [1.5, 2.5], "out by the left")
	check_eq(_next(ring, 0, 0, 3, 2), [4.5, 2.5], "and by the right")
	# Round a wall, though the goal is just behind it.
	var wall: Array = ["S.#...", "**#*..", "**#**.", "**.**."]
	check_eq(_next(wall, 5, 0, 1, 2), [1.5, 3.5], "a wall between: round its end")


func test_who_stands_where_the_goal_can_be_reached_needs_no_way_out_and_without_one_there_is_none() -> void:
	check_eq(_next(["S....", ".***.", "....."], 4, 2, 0, 1), [], "he is out")
	check_eq(_next(["S.#..", "**#..", "..#.."], 4, 2, 0, 1), [], "walled off from the goal: nothing to say")


## back() on the rows, `L` ground the scene set alight: [] for the place he came from (tile `came`).
func _back(rows: Array, goal: Vector2i, came: Vector2i, here: Vector2i) -> Array:
	var laid: Dictionary = {}
	var plain: Array = []
	for j: int in rows.size():
		var row: String = rows[j]
		for i: int in row.length():
			if row[i] == "L":
				laid[j * row.length() + i] = true
		plain.append(row.replace("L", "*"))
	var st: Array = _stage(plain)
	var map: GameMap = st[0]
	var at: SvProjection.Vec2 = FireWay.back(map, FireWay.clear_from(map, st[1], map.index(goal.x, goal.y)), laid, came.x, came.y, here.x, here.y)
	return [] if at == null else [at.x, at.y]


func test_the_flames_the_scene_laid_across_a_street_are_not_the_way_out() -> void:
	# A street down from the open top, closed at the left by the scene's flames; behind them, the goal. The fire has shut him in at (3, 2).
	var goal: Vector2i = Vector2i(0, 2)
	var shut: Array = ["S.....", ".##*#.", "..L.*.", ".#.*#.", ".#.#.."]
	check_eq(_back(["S.....", ".#...#", "..L..#", ".#...#", ".#.#.#"], goal, Vector2i(3, 2), Vector2i(2, 2)), [], "from the open side: back")
	check_eq(_back(shut, goal, Vector2i(3, 2), Vector2i(2, 2)), [], "shut in, he runs into them: back, not over")
	check_eq(_back(shut, goal, Vector2i(3, 2), Vector2i(3, 1)), [3.5, 0.5], "up, over the flames that spread: out")
	check_eq(_back(shut, goal, Vector2i(3, 2), Vector2i(4, 2)), [5.5, 2.5], "and on the right")
	# The place he came from burns too: still not over the scene's.
	var lit: Array = ["S.....", ".#.*##", "..L**#", ".#.*##", ".#.#.."]
	check_eq(_back(lit, goal, Vector2i(3, 2), Vector2i(2, 2)), [], "back")
	check_eq(_back(lit, goal, Vector2i(3, 2), Vector2i(3, 2)), [3.5, 1.5], "and from there up")
	# Shut in by them alone, or standing on them as they are lit: over them.
	check_eq(_back(["S.....", ".#L#..", "..L.L.", ".##L#."], goal, Vector2i(3, 2), Vector2i(2, 2)), [1.5, 2.5], "no other way")
	check_eq(_back(["S....", "LLLLL", "LLLLL", "....."], Vector2i(4, 3), Vector2i(2, 2), Vector2i(2, 2)), [2.5, 3.5], "7.2's road, its lower row")
	check_eq(_back(["S....", "LLLLL", "LLLLL", "LLLLL", "....."], Vector2i(4, 4), Vector2i(2, 2), Vector2i(2, 2)), [2.5, 3.5], "the middle of a wider one")
	check_eq(_back(["S...#", "LLLL#", "LLLL.", "....."], Vector2i(4, 3), Vector2i(2, 1), Vector2i(2, 2)), [2.5, 3.5], "and thrown from row to row")
	# He came from a rock's corner: it never burns, and the ground beyond the rock is no way from there.
	check_eq(_back(["S....", "LLLLL", "L#LLL", "....."], Vector2i(4, 3), Vector2i(1, 2), Vector2i(0, 2)), [0.5, 3.5], "from beside a rock, on")
