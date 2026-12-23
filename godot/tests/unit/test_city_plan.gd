## Port of tests/cityPlan.test.ts
extends TestCase
## The big Constantinople (the `city` stage, DECISIONS.md "The big Constantinople"): its buildings against its rows, the
## places its scenes name (cityPlan.ts, ch7.ts) and its drawings: labelled blocks of the catalogue
## (systems/world/buildings.ts) until a bank delivers them. Every it() of the TS test, in its order, over the Godot data
## and code: the stage as StoryMaps builds it (`StoryMaps.STORY_MAPS["city"]`, godot/data/maps/city.json: its rows, base
## and buildings), parsed by `Level.parse_ascii_map` (no exit required) and walked by `GameMap` (`bfs`, `index`,
## `circle_blocked`, `line_clear`, `is_walkable`) with `Actor.CAST_RADIUS`; `CITY_BUILDINGS` and `CITY_SPOTS` as
## `StoryMaps.CITY_PLAN` holds them (godot/data/plans/city.json, cityPlan.ts's exports; the spots' keys in the data's
## order, which is the TS's: `spots()` walks them so); the catalogue (`Buildings`: BUILDINGS, CITY_ZONE, block_frame,
## building_frame, building_problems, footprint_tiles, is_building_kind); both banks' manifests (godot/art/<bank>/
## manifest.json, in godot/art/). No fixture: every value is computed here from the data
## the TS reads.
##
## The cases (what earlier phases already cover in brackets):
## - test_stands_every_building_...: the stage's buildings are CITY_BUILDINGS (by value: see the test), building_problems
##   over the city's rows in the city zone finds nothing, every kind is the catalogue's. (Phase 04: test_buildings.gd,
##   test_fixture_problems, compares building_problems over these rows and placements, moved and not, with the TS's.)
## - test_has_the_landmarks_...: ten landmarks placed once each, no pedestal placed, the pedestal on the Hercules's
##   footprint. (test_world.gd swaps the two on the city: World.replace_building, 7.9.)
## - test_draws_many_kinds_of_house: more than 300 houses (not landmarks), of 30 kinds or more.
## - test_leaves_the_looked_at_landmarks_...: eight landmarks with walkable ground along their front faces (+i, +j).
## - test_has_every_marker_...: S and the markers 0 to 9 where a body fits (CAST_RADIUS), reached from S (4-connected BFS).
## - test_stands_everyone_...: every point of CITY_SPOTS (spots(): 21) where a body fits and the start reaches; more than
##   20 of them.
## - test_opens_niketas_s_gate_...: the gate '9' in a wall along j, open along i; the courtyard (CITY_SPOTS.courtyard)
##   cut off from S when the gate is walled up.
## - test_keeps_the_7_8_tableau_...: CITY_SPOTS.oath and the gate within 5 of the player's gx - gy (the narrowest view);
##   p1 and p2 by the houses (a disk of 1.2 partly blocked). (test_wander_actor.gd wanders the pilgrims there.)
## - test_walks_every_scripted_straight_line_of_7_8_...: the four lines of 7.8 clear at CAST_RADIUS.
## - test_keeps_the_7_5_doge_...: the last chest within 7 of the Boukoleon harbour (23.5, 4.5). (test_clear_near.gd has
##   the city cases of clearNear: the Doge, the woman, Aleaume at CITY_SPOTS.lamp.conf.)
## - test_draws_a_delivered_atlas_...: a bank's city atlas (the zone's `buildings` entry) only on the city's own kinds,
##   each frame as building_frame makes it, the same shapes in both banks. Neither bank delivers one yet: the loop finds
##   no frames and both shapes are null (the TS's undefined), as in the TS.
## - test_stands_every_building_as_tall_...: six kinds' heights and two block frames' (251, 100).
##
## Godot-only, for the mutation checks (godot/CLAUDE.md, "Fixtures that bite"): the environment variable SCRATCH_ENV may
## name a folder whose copies stand in for the data, each one where present: `maps/city.json` (godot/data/maps/),
## `plans/city.json` (godot/data/plans/) and `<bank>/manifest.json` (godot/art/<bank>/). Unset (always, in the suite):
## the game's own data, as StoryMaps reads it.

const SCRATCH_ENV: String = "SV_CITY_PLAN_DATA"
## The banks the TS read (`public/<dir>/manifest.json`; here godot/art/<dir>/manifest.json), in its order (`{ ink, vibrant }`).
const BANKS: Array[String] = ["environment-ink", "environment-ink-vibrant"]

## The stage and its map as the TS's module scope builds them (`def`, `level`, `map`, `fromStart`), with the plan.
class City extends RefCounted:
	## `def` (STORY_MAPS.city).
	var def: StoryMaps.StoryMap
	## CITY_BUILDINGS and CITY_SPOTS (the plan's data: points are Dictionaries {x, y}).
	var buildings: Array[Buildings.BuildingPlacement]
	var spots: Dictionary
	var level: Level.LevelData
	var map: GameMap
	var from_start: PackedInt32Array

var _city: City = null

## The copy of `rel` in the scratch folder SCRATCH_ENV names, or "" (none: the game's own).
static func _scratch(rel: String) -> String:
	var dir: String = OS.get_environment(SCRATCH_ENV)
	if dir == "":
		return ""
	var path: String = dir.path_join(rel)
	return path if FileAccess.file_exists(path) else ""

## Built at the first test (not in _init: an error logged there would be counted by no test).
func _c() -> City:
	if _city != null:
		return _city
	var c: City = City.new()
	var stage: String = _scratch("maps/city.json")
	c.def = StoryMaps.map_from_data(JsData.load(stage)) if stage != "" else StoryMaps.STORY_MAPS["city"]
	var plan_file: String = _scratch("plans/city.json")
	var plan: Dictionary = JsData.load(plan_file) if plan_file != "" else StoryMaps.CITY_PLAN
	c.buildings = StoryMaps.placements(plan["CITY_BUILDINGS"])
	c.spots = plan["CITY_SPOTS"]
	c.level = Level.parse_ascii_map(c.def.rows, c.def.base, false)
	c.map = GameMap.new(c.level)
	c.from_start = c.map.bfs(c.level.start.i, c.level.start.j)
	_city = c
	return c

static func _pt(p: Dictionary) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(float(p["x"]), float(p["y"]))

## `reachable(p)`: the start reaches p's tile.
func _reachable(p: SvProjection.Vec2) -> bool:
	var c: City = _c()
	var k: int = c.map.index(floori(p.x), floori(p.y))
	# The TS reads `fromStart[k]!`: past either end of the array, undefined, and `undefined >= 0` is false.
	return k >= 0 and k < c.from_start.size() and c.from_start[k] >= 0

## `marker(m)`: the marker tile's centre; null (and a failure: the TS's `level.markers[m]!` throws) when it is missing.
func _marker(m: String) -> SvProjection.Vec2:
	var t: Level.TilePoint = _c().level.markers.get(m)
	if t == null:
		check(false, "no marker '%s' on the city" % m)
		return null
	return SvProjection.Vec2.new(t.i + 0.5, t.j + 0.5)

## Every named point of CITY_SPOTS, flattened: 'oath.p1', 'chests.0'... ([name, Vec2] pairs, in the data's order: the
## TS's Object.entries).
func _spots() -> Array:
	var out: Array = []
	var all: Dictionary = _c().spots
	for k: String in all:
		var v: Variant = all[k]
		if v is Array:
			var list: Array = v
			for n: int in list.size():
				out.append(["%s.%d" % [k, n], _pt(list[n])])
		elif (v as Dictionary).has("x"):
			out.append([k, _pt(v)])
		else:
			var inner: Dictionary = v
			for kk: String in inner:
				out.append(["%s.%s" % [k, kk], _pt(inner[kk])])
	return out

## The first placement of a kind (the TS's `CITY_BUILDINGS.find(...)!`), or null (and a failure: the TS throws).
func _first(kind: String) -> Buildings.BuildingPlacement:
	for b: Buildings.BuildingPlacement in _c().buildings:
		if b.kind == kind:
			return b
	check(false, "no %s in CITY_BUILDINGS" % kind)
	return null

func _count(kind: String) -> int:
	var n: int = 0
	for b: Buildings.BuildingPlacement in _c().buildings:
		if b.kind == kind:
			n += 1
	return n

# describe('the big Constantinople: its buildings')

func test_stands_every_building_on_its_own_rectangle_of_wall_tiles_inside_the_map() -> void:
	var c: City = _c()
	# The TS's `toBe(CITY_BUILDINGS)` is identity: the stage holds cityPlan.ts's array itself. Here the stage's
	# buildings (read from godot/data/maps/city.json by StoryMaps.map_from_data) and CITY_BUILDINGS (from
	# godot/data/plans/city.json) are two lists of two files the exporter wrote from that one array: compared by value,
	# in order (kind, i, j of each placement; godot/CLAUDE.md, phase 10: identity holds only inside one script).
	var stage: Array[Buildings.BuildingPlacement] = c.def.buildings
	check_eq(stage.size(), c.buildings.size(), "the stage's buildings are CITY_BUILDINGS: as many")
	for n: int in mini(stage.size(), c.buildings.size()):
		var a: Buildings.BuildingPlacement = stage[n]
		var b: Buildings.BuildingPlacement = c.buildings[n]
		if a.kind != b.kind or JsNumber.raw(a.i) != JsNumber.raw(b.i) or JsNumber.raw(a.j) != JsNumber.raw(b.j):
			check(false, "the stage's building #%d is %s at (%s, %s), CITY_BUILDINGS's %s at (%s, %s)" % [n, a.kind,
				JsNumber.to_str(a.i), JsNumber.to_str(a.j), b.kind, JsNumber.to_str(b.i), JsNumber.to_str(b.j)])
			break
	var problems: Array[String] = Buildings.building_problems(c.def.rows, c.buildings, Buildings.CITY_ZONE)
	check(problems.is_empty(), "building problems: %s" % "; ".join(PackedStringArray(problems.slice(0, 5))))
	for b: Buildings.BuildingPlacement in c.buildings:
		check(Buildings.is_building_kind(b.kind), b.kind)

func test_has_the_landmarks_the_scenes_look_at_once_each_and_a_pedestal_the_hercules_fits() -> void:
	for k: String in ["hagiaSophia", "hagiaEirene", "boukoleon", "hercules", "carvedColumn", "niketasHouse",
			"quadrigaGate", "porphyryColumn", "pharos", "mosque"]:
		check_eq(_count(k), 1, k)
	check_eq(_count("pedestal"), 0, "pedestal")
	var pedestal: Buildings.BuildingDef = Buildings.BUILDINGS["pedestal"]
	var hercules: Buildings.BuildingDef = Buildings.BUILDINGS["hercules"]
	check_eq([pedestal.a, pedestal.b], [hercules.a, hercules.b], "the pedestal's footprint is the Hercules's")

func test_draws_many_kinds_of_house() -> void:
	var houses: Array[Buildings.BuildingPlacement] = []
	for b: Buildings.BuildingPlacement in _c().buildings:
		if not Buildings.BUILDINGS[b.kind].landmark:
			houses.append(b)
	check(houses.size() > 300, "%d houses" % houses.size())
	var kinds: Dictionary[String, bool] = {}
	for b: Buildings.BuildingPlacement in houses:
		kinds[b.kind] = true
	check(kinds.size() >= 30, "%d kinds of house" % kinds.size())

func test_leaves_the_looked_at_landmarks_a_square_or_a_street_in_front_of_them() -> void:
	# Each has walkable ground along its front (lit, +j, or shaded, +i) face: the player sees it whole.
	var map: GameMap = _c().map
	for k: String in ["hagiaSophia", "hagiaEirene", "boukoleon", "hercules", "carvedColumn", "porphyryColumn",
			"justinianColumn", "quadrigaGate"]:
		var b: Buildings.BuildingPlacement = _first(k)
		if b == null:
			continue
		var d: Buildings.BuildingDef = Buildings.BUILDINGS[b.kind]
		var front: Array[Buildings.FootprintTile] = []
		for t: Buildings.FootprintTile in Buildings.footprint_tiles(b):
			if t.i == b.i + d.a - 1 or t.j == b.j + d.b - 1:
				front.append(t)
		var open: int = 0
		for t: Buildings.FootprintTile in front:
			if map.is_walkable(int(t.i) + 1, int(t.j)) or map.is_walkable(int(t.i), int(t.j) + 1):
				open += 1
		check(float(open) >= minf(d.a, d.b), "%s: %d front tiles open, fewer than %s" % [k, open,
			JsNumber.to_str(minf(d.a, d.b))])

# describe('the big Constantinople: the places its scenes use')

func test_has_every_marker_on_open_ground_the_start_reaches() -> void:
	var c: City = _c()
	for m: String in ["S", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]:
		var p: SvProjection.Vec2 = SvProjection.Vec2.new(c.level.start.i + 0.5, c.level.start.j + 0.5) if m == "S" \
			else _marker(m)
		if p == null:
			continue
		check(not c.map.circle_blocked(p.x, p.y, Actor.CAST_RADIUS), "%s: a body does not fit" % m)
		check(_reachable(p), "%s: the start does not reach it" % m)

func test_stands_everyone_its_scenes_place_where_a_body_fits_on_ground_the_start_reaches() -> void:
	var map: GameMap = _c().map
	var wrong: Array[String] = []
	var all: Array = _spots()
	for s: Array in all:
		var p: SvProjection.Vec2 = s[1]
		if map.circle_blocked(p.x, p.y, Actor.CAST_RADIUS) or not _reachable(p):
			wrong.append(s[0])
	check_eq(", ".join(PackedStringArray(wrong)), "", "spots where a body does not fit or the start does not reach")
	check(all.size() > 20, "%d spots" % all.size())

func test_opens_niketas_s_gate_9_in_a_wall_along_j_the_courtyard_behind_it_at_minus_i_the_street_at_plus_i() -> void:
	# The courtyard landmark of 7.5 (orientation NW) stands its posts at '9' + (0, -1.1) and
	# '9' + (-0.25, 0.9).
	var c: City = _c()
	var g: Level.TilePoint = c.level.markers.get("9")
	if g == null:
		check(false, "no marker '9' on the city")
		return
	check_eq(c.map.is_walkable(g.i, g.j - 1), false, "(i, j - 1)")
	check_eq(c.map.is_walkable(g.i, g.j + 1), false, "(i, j + 1)")
	check_eq(c.map.is_walkable(g.i - 1, g.j), true, "(i - 1, j)")
	check_eq(c.map.is_walkable(g.i + 1, g.j), true, "(i + 1, j)")
	# The courtyard is inside: the 7.4 look is there, and the only way in is the gate.
	var court: SvProjection.Vec2 = _pt(c.spots["courtyard"])
	var rows: PackedStringArray = PackedStringArray()
	for j: int in c.def.rows.size():
		var r: String = c.def.rows[j]
		rows.append(r.substr(0, g.i) + "%" + r.substr(g.i + 1) if j == g.j else r)
	var walls: GameMap = GameMap.new(Level.parse_ascii_map(rows, c.def.base, false))
	var dist: PackedInt32Array = walls.bfs(c.level.start.i, c.level.start.j)
	var k: int = walls.index(floori(court.x), floori(court.y))
	# Past the array the TS reads undefined, which is not -1.
	var got: Variant = dist[k] if k >= 0 and k < dist.size() else null
	check_eq(got, -1, "the courtyard from the start, the gate walled up")

func test_keeps_the_7_8_tableau_inside_the_narrowest_view_round_the_player() -> void:
	var c: City = _c()
	var o: Dictionary = c.spots["oath"]
	var at: float = _h(_pt(o["player"]))
	# `{ ...o, niketas: marker('9') }`: o's keys in its order, then niketas.
	var all: Dictionary = {}
	for k: String in o:
		all[k] = _pt(o[k])
	var gate: SvProjection.Vec2 = _marker("9")
	if gate != null:
		all["niketas"] = gate
	for k: String in all:
		var d: float = absf(_h(all[k]) - at)
		check(d <= 5, "%s: %s from the player's gx - gy" % [k, JsNumber.to_str(d)])
	# The pilgrims wander by the houses (part of each disk blocked: tests/wanderActor.test.ts).
	for k: String in ["p1", "p2"]:
		var p: SvProjection.Vec2 = all[k]
		check_eq(c.map.circle_blocked(p.x, p.y, 1.2), true, k)

## `h(p)`: p.x - p.y (where p stands across the screen).
static func _h(p: SvProjection.Vec2) -> float:
	return p.x - p.y

func test_walks_every_scripted_straight_line_of_7_8_on_open_ground() -> void:
	var c: City = _c()
	var o: Dictionary = c.spots["oath"]
	var lines: Array = [
		["jack to the house", o["jack"], o["jackTo"]],
		["the girl behind him", o["girl"], o["jackTo"]],
		["the girl back to her family", o["jackTo"], o["girlBack"]],
		["the girl back, from where she started", o["girl"], o["girlBack"]],
	]
	for line: Array in lines:
		var a: SvProjection.Vec2 = _pt(line[1])
		var b: SvProjection.Vec2 = _pt(line[2])
		check_eq(c.map.line_clear(a.x, a.y, b.x, b.y, Actor.CAST_RADIUS), true, line[0])

func test_keeps_the_7_5_doge_within_sight_of_his_galley_the_last_chest_by_the_boukoleon_harbour() -> void:
	var last: SvProjection.Vec2 = _pt((_c().spots["chests"] as Array)[2])
	var d: float = JsMath.hypot(last.x - 23.5, last.y - 4.5)
	check(d < 7, "the last chest %s from the harbour" % JsNumber.to_str(d))

## Godot-only: 7.5's chests lie apart across the palace (DECISIONS.md, "The chests across the palace"): in the garden, out in
## front of the gate house, by the harbour; none near where he starts nor near another, so that the payment is a walk.
func test_7_5_the_chests_lie_apart_across_the_palace() -> void:
	var at: Array[SvProjection.Vec2] = [_marker("8")]
	for q: Dictionary in _c().spots["chests"]:
		at.append(_pt(q))
	check_eq(at.size(), 4, "three chests")
	for a: int in at.size():
		for b: int in range(a + 1, at.size()):
			var d: float = JsMath.hypot(at[a].x - at[b].x, at[a].y - at[b].y)
			check(d > 6, "%d and %d are %s apart" % [a, b, JsNumber.to_str(d)])
	check(at[1].y > 12 and at[1].y < 25, "the first in the garden")
	check(at[2].y > 27, "the second out in front of the gate house")

# describe('the big Constantinople: its drawings (labelled blocks until the art is delivered)')

## `bank(dir)`: the manifest's `zones.ch07_constantinople.buildings` ({ image, frames }), or null (the TS's
## undefined) when the zone has none. A missing zone is a failure (the TS's read of it throws).
func _bank(dir: String) -> Variant:
	var path: String = _scratch(dir + "/manifest.json")
	if path == "":
		path = "res://art/%s/manifest.json" % dir
	var manifest: Variant = JsJson.parse(FileAccess.get_file_as_string(path))
	if not (manifest is Dictionary):
		check(false, "%s: no manifest" % path)
		return null
	var zone: Variant = ((manifest as Dictionary).get("zones", {}) as Dictionary).get(Buildings.CITY_ZONE)
	if not (zone is Dictionary):
		check(false, "%s: no zone %s" % [path, Buildings.CITY_ZONE])
		return null
	return (zone as Dictionary).get("buildings")

## `shape(b)`: each frame's [w, h, anchorX, anchorY] by kind, or null for a bank with no city atlas.
static func _shape(b: Variant) -> Variant:
	if b == null:
		return null
	var out: Dictionary = {}
	var frames: Dictionary = (b as Dictionary)["frames"]
	for k: String in frames:
		var f: Dictionary = frames[k]
		out[k] = [f.get("w"), f.get("h"), f.get("anchorX"), f.get("anchorY")]
	return out

## The TS's `toEqual` of two shapes: the same kinds (in any order), each with the same four numbers; null only with null.
static func _same_shape(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == null and b == null
	var x: Dictionary = a
	var y: Dictionary = b
	if x.size() != y.size():
		return false
	for k: String in x:
		if not y.has(k) or x[k] != y[k]:
			return false
	return true

func test_draws_a_delivered_atlas_none_yet_only_on_the_catalogue_footprints_in_both_banks_alike() -> void:
	# A bank's city atlas comes back through the zone's `buildings` entry (DECISIONS.md, "Art from
	# ChatGPT, maps by Claude"): the frame contract, the same shapes in both banks.
	var banks: Array = [["ink", _bank(BANKS[0])], ["vibrant", _bank(BANKS[1])]]
	for pair: Array in banks:
		var label: String = pair[0]
		if pair[1] == null:
			continue
		var frames: Dictionary = (pair[1] as Dictionary)["frames"]
		for k: String in frames:
			var f: Dictionary = frames[k]
			# The city's own kinds only (each zone's supplement draws its own: systems/world/buildings.ts).
			var ours: bool = Buildings.is_building_kind(k) and Buildings.BUILDINGS[k].zone == Buildings.CITY_ZONE
			check(ours, "%s %s" % [label, k])
			if not Buildings.is_building_kind(k):
				continue  # the TS's BUILDINGS[k] is undefined there, and its buildingFrame throws: failed above
			var d: Buildings.BuildingDef = Buildings.BUILDINGS[k]
			var h: Variant = f.get("h")
			var want: Buildings.BuildingFrame = Buildings.building_frame(d, float(h) if h is float else NAN)
			var got: Array = [f.get("w"), f.get("anchorX"), f.get("anchorY")]
			check(got == [want.w, want.anchor_x, h], "%s %s: {w, anchorX, anchorY} %s, building_frame's %s" % [label, k,
				str(got), str([want.w, want.anchor_x, h])])
	check(_same_shape(_shape(banks[0][1]), _shape(banks[1][1])), "the city atlas's shapes differ between the banks")

func test_stands_every_building_as_tall_as_its_drawing_stood_so_the_scenes_see_what_they_saw() -> void:
	# The heights of the city atlas's drawings (a frame's height less its footprint's diamond), kept
	# in the catalogue when the atlas went: the blocks hide, fade and leave in sight what they did.
	var tall: Array = []
	for k: String in ["hagiaSophia", "justinianColumn", "palaceHall", "h11c", "low11e", "yard22"]:
		tall.append(Buildings.BUILDINGS[k].height)
	check_eq(tall, [155.0, 182.0, 44.0, 80.0, 17.0, 58.0], "the heights")
	# The frames they stood in: the Great Church 251 px, the palace halls held to 100.
	check_eq([Buildings.block_frame(Buildings.BUILDINGS["hagiaSophia"]).h,
		Buildings.block_frame(Buildings.BUILDINGS["palaceHall"]).h], [251.0, 100.0], "the block frames")
