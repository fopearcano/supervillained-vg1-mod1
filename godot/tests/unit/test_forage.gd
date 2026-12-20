## Port of tests/forage.test.ts
extends TestCase
## The knight's kit (godot/src/systems/campaign/kit.gd), the belly (belly.gd), their place in saves
## (core/state/campaign_save.gd) and the story's forage rules (godot/src/systems/story/forage.gd, ForageRules) with the
## Green Zone's placement and digestion: every it() of tests/forage.test.ts whose code exists as a test_* method, then
## the fixtures of scripts/godot/dump/forage_rules.dump.ts, computed by the TS over the real stages and compared exactly
## (only + - * /, floor, ceil, round, max/min, Math.imul and `>>> 0`, Math.hypot (JsMath.hypot ports it exactly) and
## mulberry32 make them):
## - `forage_rules/seeds`: forageSeed over every sub-level id x every stage key, and odd texts (empty, a '|' inside,
##   non-ASCII, characters past U+FFFF, which hash by their lead surrogate alone, control characters, a long text);
## - `forage_rules/counts`: treatCount over 0 .. 5000 and round the rounding's edges (n + 0.5 tiles' worth, three
##   doubles either side), -0, negatives rounding to -0 (Math.max(0, -0) is +0), NaN, the infinities, huge values;
## - `forage_rules/stages`: over every stage (STORY_MAPS), from its start, two random reachable tiles and a blocked
##   tile beside reachable ground: reachableTiles; coverAt over every tile and the ring round the map; kitHideout with
##   several seeds (an int32 from forageSeed ^ (k + 1), 7, 0, past 2^32) and avoid lists (none, where he stands, an
##   errand's things, the farthest ground's candidates, points exactly CLEAR from a hideout, every tile on small
##   stages: null); raiderTarget over treat lists with equal distances (ties kept in order, forty of them on five rings,
##   shuffled), near omitted or given, and tries 1, 3, 0, -1, 2.5, 12, 13, 40;
## - `forage_rules/small`: the same over maps made for boundaries the stages never meet: the farthest ground water
##   (walkable, never a hideout), the TS test's two maps, an open room (ties at the farthest share's edge), a map with
##   no border, two rooms where the 12 treats nearest Zampano are behind a wall and the 13th is not (tries 12, 13,
##   12.9, 13.1, -1, -12, -13, the infinities, NaN, 1e300, -0.5; and from inside the right room, where the nearest are
##   clear, -0.5, -11.5, -12.5 and 0.5: `slice` cuts a fraction toward zero, a floor would keep one more).
##
## The errand cases (phase 10; errand.gd and the chapters' scripts): "each piece is hidden by exactly one errand, the
## one its own scene plays", "hides each kit piece on its errand stage, far off, clear of where he starts and of the
## errand's things" and "hides level 3's two pieces far apart on the one island (3.2 from San Nicolo, 3.4 from the
## market)". The TS's errandsByScene builds every chapter's scripts; here every chapter's scripts are built with S
## recording (their `errand` notes: ErrandCases.errands_by_scene, godot/tests/errand_cases.gd), and they must be the
## fixture errand/calls' scenes (scripts/godot/dump/errand.vitest.dump.ts: the TS's own errands, recorded by scene as the
## TS test's mock records them). Phases 10 to 13 stood the levels not ported yet in from that fixture; since phase 14
## (level 8: 8.1's scraps, the horn, and 8.4's treats) none is left.
## The stage each piece's errand runs on and where he stands are the TS test's ERRAND_STAGE (kept by hand there, ported
## below: '8.1' on dreamScraps from its start), checked against the fixture's calls; `errandPickups` runs on a real
## StoryScene of that stage (ErrandCases.scene_on), and each hideout is also compared with the TS's, bit for bit.
## None needs the story walk's Forage glue (step B of phase 08): that glue (godot/src/story/walk/forage.gd, class Forage)
## is tested on real StoryScenes in test_forage_walk.gd, against the TS's scripted runs (fixtures forage_walk). "the
## dream levels name their bullies at the treats; the real world has none" runs over the eight levels of CHAPTERS.

## The TS test's ERRAND_STAGE: the stage each kit piece's errand runs on and where he stands as it starts (`at`: absent,
## the stage's start; 3.2 and 3.4 at LIDO_PLACES' NICOLO and MARKET, content/maps/venicePlan.ts), in its order.
static func _errand_stage() -> Dictionary:
	var lido: Dictionary = StoryMaps.VENICE_PLAN["LIDO_PLACES"]
	return {
		"2.2": {"stage": "tourney"},
		"2.3": {"stage": "farms"},
		"3.2": {"stage": "lido", "at": _pt(lido["NICOLO"])},
		"3.4": {"stage": "lido", "at": _pt(lido["MARKET"])},
		"4.1": {"stage": "sailingQuays"},
		"4.3": {"stage": "deckToDeck"},
		"5.2": {"stage": "zarawalls"},
		"5.3": {"stage": "zarastreets"},
		"6.1": {"stage": "wintercamp"},
		"6.3": {"stage": "corfu"},
		"7.9": {"stage": "burnedQuarter"},
		"8.1": {"stage": "dreamScraps"},
	}

## A plan's place `{x, y}` as a point.
static func _pt(d: Variant) -> SvProjection.Vec2:
	var p: Dictionary = d
	return SvProjection.Vec2.new(float(p["x"]), float(p["y"]))

## Each stage's map, built once (`_story_map`), and the small maps' (`_map_of`, by name).
var _maps: Dictionary[String, GameMap] = {}
## The `stages` and `small` fixtures, read once.
var _stages: Array = []

static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)

## The stage `key` as story/engine/stage.gd parses it (the TS test's `storyMap`).
func _story_map(key: String) -> GameMap:
	if not _maps.has(key):
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		_maps[key] = GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))
	return _maps[key]

## The cases of `stages` then `small`: a stage's has its `key`, a small map's its `name`, `rows` and `base`.
func _the_stages() -> Array:
	if _stages.is_empty():
		_stages = Fixtures.load("forage_rules/stages")
		_stages.append_array(Fixtures.load("forage_rules/small"))
	return _stages

## A case's name: the stage's key or the small map's name.
static func _name_of(c: Dictionary) -> String:
	return str(c["key"]) if c.has("key") else "small " + str(c["name"])

## A case's map: the stage, or the small map's rows parsed as the dump parses them.
func _map_of(c: Dictionary) -> GameMap:
	if c.has("key"):
		return _story_map(c["key"])
	var key: String = _name_of(c)
	if not _maps.has(key):
		_maps[key] = GameMap.new(Level.parse_ascii_map(c["rows"], c["base"], false))
	return _maps[key]

static func _vec_text(p: SvProjection.Vec2) -> String:
	return "null" if p == null else "(%s, %s)" % [p.x, p.y]

static func _points(list: Array) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for p: Array in list:
		out.push_back(_v(float(p[0]), float(p[1])))
	return out

# --- the knight's kit ------------------------------------------------------------------------------------------------

func test_has_twelve_pieces_with_stable_ids_one_per_dream_errand_in_the_order_the_story_meets_them() -> void:
	check_eq(Kit.KIT_IDS, ["pennon", "spurs", "surcoat", "lance", "saddle", "coif", "mittens", "bridle", "whetstone",
		"seal", "horseshoe", "horn"] as Array[String])
	var ids: Array[String] = []
	var scenes: Array[String] = []
	for p: Kit.KitPiece in Kit.KIT_PIECES:
		ids.append(p.id)
		scenes.append(p.scene)
	check_eq(ids, Kit.KIT_IDS)
	check_eq(scenes, Array(_errand_stage().keys()))
	check_eq(Kit.is_kit_id("lance"), true)
	check_eq(Kit.is_kit_id("LANCE"), false)
	check_eq(Kit.is_kit_id(3.0), false)

func test_every_piece_is_drawn_a_story_item_sprite_and_written_in_capitals() -> void:
	for p: Kit.KitPiece in Kit.KIT_PIECES:
		check(Manifest.SPRITES.has(p.sprite), "%s: a sprite" % p.sprite)
		check(Manifest.STORY_ITEM_KEYS.has(p.sprite), "%s: a story item" % p.sprite)
		# The Book's icons are at most 20 px wide (ui/screens/story/book_scene.gd).
		if Manifest.SPRITES.has(p.sprite):
			check(Manifest.SPRITES[p.sprite].w <= 20, "%s: %d px wide" % [p.sprite, Manifest.SPRITES[p.sprite].w])
		check_eq(p.name, p.name.to_upper())
		check_eq(p.line, p.line.to_upper())

## The TS's errandsByScene: each scene's errand defs, in the chapters' order, from every chapter's scripts (S recording).
## They are the TS's own: the fixture errand/calls' scenes, as many a scene (8.4's, with no kit piece, among them).
func _errands_by_scene() -> Dictionary:
	var out: Dictionary = ErrandCases.errands_by_scene()
	var counts: Dictionary = {}
	for c: Dictionary in Fixtures.load("errand/calls"):
		counts[c["scene"]] = int(counts.get(c["scene"], 0)) + 1
	check_eq(out.keys(), counts.keys(), "the TS's errands' scenes")
	for id: String in out:
		check_eq((out[id] as Array).size(), counts.get(id, 0), "%s: the TS's errands" % id)
	return out

func test_each_piece_is_hidden_by_exactly_one_errand_the_one_its_own_scene_plays() -> void:
	var found: Dictionary = {}
	var errands: Dictionary = _errands_by_scene()
	for scene: String in errands:
		for def: Dictionary in errands[scene]:
			if not WalkStep._truthy(def.get("kit")):
				continue
			check(not found.has(def["kit"]), str(def["kit"]))
			found[def["kit"]] = scene
	var want: Dictionary = {}
	for p: Kit.KitPiece in Kit.KIT_PIECES:
		want[p.id] = p.scene
	check_eq(found, want)
	var keys: Array = found.keys()
	keys.sort()
	var ids: Array = Array(Kit.KIT_IDS).duplicate()
	ids.sort()
	check_eq(keys, ids)

func test_a_find_counts_once_in_the_book_order_a_replay_adds_only_what_is_new() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	check_eq(s["kit"], Kit.new_kit())
	check_eq(Kit.find_piece(s, "seal"), true)
	check_eq(Kit.find_piece(s, "pennon"), true)
	check_eq(Kit.find_piece(s, "seal"), false)
	check_eq(s["kit"]["found"], ["pennon", "seal"])
	check_eq(Kit.has_piece(s, "seal"), true)
	check_eq(Kit.has_piece(s, "horn"), false)
	var saved: Dictionary = CampaignRules.new_campaign()
	Kit.find_piece(saved, "seal")
	check_eq(Kit.merge_kit(saved, s["kit"]), ["pennon"])
	check_eq(saved["kit"]["found"], ["pennon", "seal"])
	check_eq(Kit.merge_kit(saved, s["kit"]), [])
	check_eq(Kit.kit_complete(saved["kit"]), false)
	for id: String in Kit.KIT_IDS:
		Kit.find_piece(saved, id)
	check_eq(Kit.kit_complete(saved["kit"]), true)

func test_touches_nothing_of_the_story_meters_flags_the_book_the_band() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	var before: Dictionary = s.duplicate(true)
	Kit.find_piece(s, "horn")
	var after: Dictionary = s.duplicate(true)
	after["kit"] = before["kit"]
	check_eq(CampaignCases.diff(after, before, "state", true), "")
	check_eq(s["kit"]["found"], ["horn"])

func test_a_damaged_kit_loads_clean_known_ids_once_in_order() -> void:
	check_eq(Kit.clean_kit(null), {"found": []})
	check_eq(Kit.clean_kit({"found": "lance"}), {"found": []})
	check_eq(Kit.clean_kit({"found": ["horn", "lance", "lance", "excalibur", 7.0]}), {"found": ["lance", "horn"]})

# --- the belly (treats in the story) ---------------------------------------------------------------------------------

func test_starts_empty_and_loads_clean() -> void:
	check_eq(CampaignRules.new_campaign()["belly"], Belly.new_belly())
	check_eq(Belly.new_belly(), {"treats": 0.0, "poops": 0.0, "shooed": 0.0, "digestion": 0.0})
	check_eq(Belly.clean_belly(null), Belly.new_belly())
	check_eq(Belly.clean_belly({"treats": 12.7, "poops": -3.0, "shooed": "2", "digestion": 1e9}),
		{"treats": 12.0, "poops": 0.0, "shooed": 0.0, "digestion": Config.DIGESTION.MAX * 2})
	check_eq(Belly.clean_belly({"treats": 5.0, "poops": 1.0, "shooed": 2.0, "digestion": 42.5}),
		{"treats": 5.0, "poops": 1.0, "shooed": 2.0, "digestion": 42.5})
	check_bits(Belly.clean_belly({"digestion": NAN})["digestion"], 0.0)

# --- the kit and the belly in saves ----------------------------------------------------------------------------------

func test_a_version_3_save_from_before_them_opens_with_an_empty_kit_and_belly_and_keeps_its_progress() -> void:
	CampaignCases.begin()
	var old: Dictionary = CampaignRules.new_campaign()
	old.erase("kit")
	old.erase("belly")
	old.merge({"completed": ["1.0", "1.1", "2.1"], "coins": 4.0, "savedAt": 1700000000000.0}, true)
	CampaignCases.put("story", JsJson.stringify(old))
	var s: Dictionary = CampaignSave.load_campaign()
	check_eq(s["kit"], {"found": []})
	check_eq(s["belly"], Belly.new_belly())
	check_eq(s["completed"], ["1.0", "1.1", "2.1"])
	check_bits(s["coins"], 4.0)
	CampaignCases.end()

func test_round_trips_them_damaged_values_in_storage_load_clean() -> void:
	CampaignCases.begin()
	var s: Dictionary = CampaignRules.new_campaign()
	Kit.find_piece(s, "coif")
	s["belly"] = {"treats": 40.0, "poops": 1.0, "shooed": 3.0, "digestion": 40.0}
	CampaignSave.save_campaign(s)
	var back: Dictionary = CampaignSave.load_campaign()
	check_eq(back["kit"], {"found": ["coif"]})
	check_eq(back["belly"], {"treats": 40.0, "poops": 1.0, "shooed": 3.0, "digestion": 40.0})
	var raw: Dictionary = CampaignCases.parsed("story")
	raw["kit"] = {"found": ["coif", "coif", "grail"]}
	raw["belly"] = "full"
	CampaignCases.put("story", JsJson.stringify(raw))
	check_eq(CampaignSave.load_campaign()["kit"], {"found": ["coif"]})
	check_eq(CampaignSave.load_campaign()["belly"], Belly.new_belly())
	CampaignCases.end()

# --- foraging on the story stages (pure) -----------------------------------------------------------------------------

func test_a_stage_seed_is_stable_and_differs_by_scene_and_by_stage() -> void:
	check_bits(ForageRules.forage_seed("2.3", "farms"), ForageRules.forage_seed("2.3", "farms"))
	check(ForageRules.forage_seed("2.3", "farms") != ForageRules.forage_seed("2.3", "road"), "differs by stage")
	check(ForageRules.forage_seed("2.3", "farms") != ForageRules.forage_seed("2.2", "farms"), "differs by scene")
	var s: float = ForageRules.forage_seed("7.9", "city")
	check(is_finite(s) and s == floorf(s), "an integer: %s" % s)

func test_treats_come_at_the_green_zone_s_density_at_most_max() -> void:
	check_bits(ForageRules.treat_count(0.0), 0.0)
	check_bits(ForageRules.treat_count(3379.0), JsMath.min(Config.STORY.FORAGE.MAX,
		JsMath.round(3379.0 * Config.STORY.FORAGE.DENSITY)))
	check_bits(ForageRules.treat_count(1000.0), 47.0)
	check_bits(ForageRules.treat_count(1e6), Config.STORY.FORAGE.MAX)

func test_lays_the_treats_from_where_he_stands_off_the_walk_ends_and_its_things_on_ground_he_can_reach() -> void:
	var map: GameMap = _story_map("farms")
	var from: Level.TilePoint = map.start_tile
	var here: SvProjection.Vec2 = _v(from.i + 0.5, from.j + 0.5)
	var goal: SvProjection.Vec2 = _v(30.5, 30.5)
	var things: Array[SvProjection.Vec2] = [_v(20.5, 12.5), _v(40.5, 44.5)]
	var count: float = ForageRules.treat_count(ForageRules.reachable_tiles(map, from.i, from.j))
	check(count > 80.0, "count %s > 80" % count)
	var seed_value: float = ForageRules.forage_seed("2.3", "farms")
	var ends: Array[SvProjection.Vec2] = [here, goal]
	var pts: Array[SvProjection.Vec2] = Placement.place_treats(map, {"count": count}, seed_value,
		Placement.TreatRoute.new(from, ends, things, Config.STORY.FORAGE.PICKUP_CLEAR))
	check(pts.size() > count * 0.8, "%d > %s" % [pts.size(), count * 0.8])
	check(pts.size() <= count, "%d <= %s" % [pts.size(), count])
	var again: Array[SvProjection.Vec2] = Placement.place_treats(map, {"count": count}, seed_value,
		Placement.TreatRoute.new(from, ends, things, Config.STORY.FORAGE.PICKUP_CLEAR))
	check_eq(again.size(), pts.size(), "laid again: as many")
	for k: int in mini(again.size(), pts.size()):
		check(again[k].x == pts[k].x and again[k].y == pts[k].y, "laid again: %d the same" % k)
	var reach: PackedInt32Array = map.bfs(from.i, from.j)
	for p: SvProjection.Vec2 in pts:
		check(reach[map.index(floori(p.x), floori(p.y))] >= 0, "%s reachable" % _vec_text(p))
		for e: SvProjection.Vec2 in [here, goal]:
			check(JsMath.hypot(p.x - e.x, p.y - e.y) >= Config.TREAT.ROUTE_END_GAP, "%s off the ends" % _vec_text(p))
		for t: SvProjection.Vec2 in things:
			check(JsMath.hypot(p.x - t.x, p.y - t.y) >= Config.STORY.FORAGE.PICKUP_CLEAR,
				"%s off the things" % _vec_text(p))

## Where Forage.hide_kit hides a piece (the TS test's hideoutOf): on its errand's stage (ERRAND_STAGE: the stage, and
## where he stands, its start when absent), from where he stands, clear of him and of the errand's things
## (`errand_pickups` on the real stage); {map, from, things, avoid, seed, at, ts}, `ts` the TS's hideout (errand/calls,
## whose stage and place must be ERRAND_STAGE's).
func _hideout_of(game: Game, piece: Kit.KitPiece, k: int, def: Dictionary) -> Dictionary:
	var call: Dictionary = {}
	for c: Dictionary in Fixtures.load("errand/calls"):
		if c["scene"] == piece.scene and str(c["def"].get("kit")) == piece.id:
			call = c
	var where: Dictionary = _errand_stage()[piece.scene]
	var stage: String = where["stage"]
	var start: Variant = where.get("at", "S")
	check_eq(call.get("stage"), stage, piece.scene + ": the fixture's stage")
	check_eq(ErrandCases.value_text(ErrandCases.def_from(call.get("at"))), ErrandCases.value_text(start),
		piece.scene + ": the fixture's place")
	var scene: StoryScene = ErrandCases.scene_on(game, piece.scene, stage, start)
	var map: GameMap = scene.world.map
	var from: Level.TilePoint = Level.TilePoint.new(floori(scene.player.gx), floori(scene.player.gy))
	var here: SvProjection.Vec2 = _v(scene.player.gx, scene.player.gy)
	var things: Array[SvProjection.Vec2] = []
	for q: Dictionary in Errand.errand_pickups(scene, def):
		things.append(scene.marker(q["at"]))
	# What it avoids is what the TS's errand laid (the fixture's pickups, the TS's own run of this errand).
	var laid: Array[String] = []
	for q: Dictionary in call.get("pickups", []):
		laid.append(ErrandCases.value_text(scene.marker(ErrandCases.def_from(q["at"]))))
	var got: Array[String] = []
	for t: SvProjection.Vec2 in things:
		got.append(ErrandCases.value_text(t))
	# (2.2's alms lie in pockets since SV-Bowl prompt 03: the pennon's avoid list is the new layout, held by the rules below.)
	if not CHANGED_ON_PURPOSE.has(piece.id):
		check_eq(got, laid, piece.id + ": the errand's things, as the TS lays them")
	var avoid: Array[SvProjection.Vec2] = [here]
	avoid.append_array(things)
	var seed_value: float = float(JsMath.i32(ForageRules.forage_seed(piece.scene, stage)) ^ (k + 1))
	var out: Dictionary = {"map": map, "from": from, "things": things, "avoid": avoid, "seed": seed_value,
		"at": ForageRules.kit_hideout(map, from, avoid, seed_value), "ts": call["hideout"]}
	ErrandCases.free_scene(scene)
	return out

## The def of `piece`'s errand among its scene's.
static func _def_of(errands: Dictionary, piece: Kit.KitPiece) -> Dictionary:
	for def: Dictionary in errands.get(piece.scene, []):
		if def.get("kit") == piece.id:
			return def
	return {}

## Kit pieces whose hideout changed on purpose with their errand's things (the fixture is the TS's, frozen).
## SV-Bowl prompt 05: the saddle's too (4.1's water skins moved into the south square, which moves what its hideout keeps clear of).
## SV-Bowl prompt 06: the mittens' (5.2's bolts) and the bridle's (5.3's crosses) too: their errands' things moved.
## SV-Bowl prompt 07: the whetstone's (6.1's loaves: two put in the pug's yard, the rest scattered again).
const CHANGED_ON_PURPOSE: Array[String] = ["pennon", "saddle", "mittens", "bridle", "whetstone"]

func test_hides_each_kit_piece_on_its_errand_stage_far_off_clear_of_where_he_starts_and_of_the_errand_s_things() -> void:
	var errands: Dictionary = _errands_by_scene()
	var game: Game = ErrandCases.begin()
	for k: int in Kit.KIT_PIECES.size():
		var piece: Kit.KitPiece = Kit.KIT_PIECES[k]
		# What Forage.hide_kit avoids: where he stands, and the errand's things laid by its seed.
		var def: Dictionary = _def_of(errands, piece)
		check(not def.is_empty(), piece.id + ": its errand")
		if def.is_empty():
			continue
		var h: Dictionary = _hideout_of(game, piece, k, def)
		var map: GameMap = h["map"]
		var at: SvProjection.Vec2 = h["at"]
		check((h["things"] as Array).size() > 0, piece.id)
		check(at != null, piece.id)
		if at == null:
			continue
		var again: SvProjection.Vec2 = ForageRules.kit_hideout(map, h["from"], h["avoid"], h["seed"])
		check(again != null and again.x == at.x and again.y == at.y, piece.id + ": the same again")
		var ts: Dictionary = h["ts"]
		# SV-Bowl prompt 03 moved 2.2's alms into six pockets (the pennon's hideout keeps clear of the errand's things, so it moved
		# too): that one is held to the rules below, not to the TS's place; every other piece is exactly the TS's.
		if not CHANGED_ON_PURPOSE.has(piece.id):
			check(JsNumber.raw(at.x) == JsNumber.raw(float(ts["x"])) and JsNumber.raw(at.y) == JsNumber.raw(float(ts["y"])),
				"%s: %s, the TS %s" % [piece.id, _vec_text(at), str(ts)])
		for q: SvProjection.Vec2 in h["avoid"]:
			check(JsMath.hypot(at.x - q.x, at.y - q.y) >= Config.STORY.KIT.CLEAR, piece.id)
		var i: int = floori(at.x)
		var j: int = floori(at.y)
		check(map.is_walkable(i, j), piece.id + ": walkable")
		check(map.prop_at(i, j) == null, piece.id + ": no prop")
		var from: Level.TilePoint = h["from"]
		var reach: PackedInt32Array = map.bfs(from.i, from.j)
		var d: int = reach[map.index(i, j)]
		check(d >= 0, piece.id + ": reached")
		# Among the farthest of the reachable ground.
		var farther: int = 0
		var all: int = 0
		for q: int in reach.size():
			if reach[q] < 0:
				continue
			all += 1
			if reach[q] > d:
				farther += 1
		check(float(farther) / float(all) <= Config.STORY.KIT.FAR_SHARE, "%s: %d of %d farther" % [piece.id, farther, all])
	ErrandCases.end(game)

func test_hides_level_3_s_two_pieces_far_apart_on_the_one_island_3_2_from_san_nicolo_3_4_from_the_market() -> void:
	var errands: Dictionary = _errands_by_scene()
	var game: Game = ErrandCases.begin()
	var at: Array[SvProjection.Vec2] = []
	for id: String in ["surcoat", "lance"]:
		var k: int = Kit.KIT_IDS.find(id)
		var piece: Kit.KitPiece = Kit.KIT_PIECES[k]
		at.append(_hideout_of(game, piece, k, _def_of(errands, piece))["at"])
	check(at[0] != null and at[1] != null, "both hidden")
	if at[0] != null and at[1] != null:
		check(JsMath.hypot(at[0].x - at[1].x, at[0].y - at[1].y) >= 20, "%s and %s" % [_vec_text(at[0]), _vec_text(at[1])])
	ErrandCases.end(game)

func test_a_hideout_prefers_cover_a_wall_or_a_thing_beside_it() -> void:
	var map: GameMap = GameMap.new(Level.parse_ascii_map([
		"#########",
		"#S......#",
		"#.......#",
		"#.......#",
		"#########",
	], ".", false))
	var at: SvProjection.Vec2 = ForageRules.kit_hideout(map, map.start_tile, [] as Array[SvProjection.Vec2], 7.0)
	check(at != null and at.x == 7.5 and at.y == 3.5, "at (7.5, 3.5): %s" % _vec_text(at))
	check_bits(ForageRules.cover_at(map, 7, 3), 5.0)
	var other: SvProjection.Vec2 = ForageRules.kit_hideout(map, map.start_tile,
		[_v(7.5, 3.5), _v(7.5, 2.5), _v(6.5, 3.5), _v(7.5, 1.5), _v(5.5, 3.5)] as Array[SvProjection.Vec2], 7.0)
	check(other == null or other.x != 7.5 or other.y != 3.5, "not (7.5, 3.5) again: %s" % _vec_text(other))

func test_a_bully_goes_for_the_treat_nearest_zampano_that_he_can_walk_to_straight_else_his_own_nearest() -> void:
	var map: GameMap = GameMap.new(Level.parse_ascii_map([
		"###########",
		"#S........#",
		"#....#....#",
		"#....#....#",
		"###########",
	], ".", false))
	var at: SvProjection.Vec2 = _v(3.5, 2.5)
	var behind_wall: SvProjection.Vec2 = _v(6.5, 3.0)
	var open: SvProjection.Vec2 = _v(1.5, 3.5)
	check_eq(CutOff.clear_way(map, at, behind_wall), false)
	check_eq(ForageRules.raider_target(map, at, [behind_wall, open] as Array[SvProjection.Vec2]), 1)
	check_eq(ForageRules.raider_target(map, at, [behind_wall] as Array[SvProjection.Vec2]), -1)
	check_eq(ForageRules.raider_target(map, at, [] as Array[SvProjection.Vec2]), -1)
	# A bully on the open top row, Zampano at its far end: the treat by Zampano wins over the
	# bully's own nearest...
	var bully: SvProjection.Vec2 = _v(2.5, 1.5)
	var zampano: SvProjection.Vec2 = _v(9.5, 1.5)
	var by_him: SvProjection.Vec2 = _v(8.5, 1.5)
	check_eq(ForageRules.raider_target(map, bully, [open, by_him] as Array[SvProjection.Vec2]), 0)
	check_eq(ForageRules.raider_target(map, bully, [open, by_him] as Array[SvProjection.Vec2], zampano), 1)
	# ...but only one he can walk to straight: behind the wall it is not his.
	var by_him_behind: SvProjection.Vec2 = _v(8.5, 3.5)
	check_eq(CutOff.clear_way(map, bully, by_him_behind), false)
	check_eq(ForageRules.raider_target(map, bully, [open, by_him_behind] as Array[SvProjection.Vec2], zampano), 0)
	# Of the `tries` nearest Zampano only: none of them straight, none at all.
	check_eq(ForageRules.raider_target(map, bully, [open, by_him_behind] as Array[SvProjection.Vec2], zampano, 1.0), -1)

func test_a_poop_lands_just_behind_him_as_in_the_green_zone() -> void:
	var a: SvProjection.Vec2 = Needs.poop_offset(1.0, 0.0)
	check_bits(a.x, -Config.DIGESTION.BEHIND)
	check_bits(a.y, -Config.DIGESTION.BEHIND)
	var b: SvProjection.Vec2 = Needs.poop_offset(-2.0, 3.0)
	check_bits(b.x, Config.DIGESTION.BEHIND)
	check_bits(b.y, -Config.DIGESTION.BEHIND)

func test_a_full_meter_carried_to_another_stage_or_scene_starts_its_warning_again_only_the_meter_is_saved() -> void:
	var d: Needs.Digestion = Needs.Digestion.new()
	d.meter = Config.DIGESTION.MAX - 1
	check_eq(d.resume(), "")
	check_eq(d.warning, false)
	d.meter = Config.DIGESTION.MAX + 20
	check_eq(d.resume(), "warning")
	check_eq(d.warning, true)
	check_bits(d.warning_left, Config.DIGESTION.WARNING_TIME)
	# Once running (or due), nothing more starts.
	check_eq(d.resume(), "")
	d.update(Config.DIGESTION.WARNING_TIME)
	check_eq(d.due, true)
	check_eq(d.resume(), "")
	d.done()
	check_bits(d.meter, 20.0)
	check_eq(d.warning, false)

func test_the_dream_levels_name_their_bullies_at_the_treats_the_real_world_has_none() -> void:
	check_eq(Chapters.CHAPTERS.size(), 8, "the eight levels")
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		var dream: bool = ch.number >= 2 and ch.number <= 7
		var raiders: Array = ch.raiders if ch.raiders != null else []
		check_eq(raiders.size() > 0, dream, "level %d" % ch.number)
		for r: CampaignTypes.RaiderDef in raiders:
			check(["jack", "watson", "bagnaskizEmperor"].has(r.who), "level %d: %s" % [ch.number, r.who])
			check(r.lines.size() > 0, "level %d: %s has lines" % [ch.number, r.who])
			for l: String in r.lines:
				check_eq(l, l.to_upper())

# --- Not in the TS test: the fixtures --------------------------------------------------------------------------------

func test_forage_seed_matches_the_fixture() -> void:
	var data: Dictionary = Fixtures.load("forage_rules/seeds")
	var scenes: Array = data["scenes"]
	var stages: Array = data["stages"]
	check_eq(PackedStringArray(stages), StoryMaps.MAP_KEYS, "the stages are STORY_MAPS's")
	check_eq(scenes.size(), 37, "36 sub-levels and the 1.0 walk")
	var bad: int = 0
	for a: int in scenes.size():
		var row: Array = data["seeds"][a]
		for b: int in stages.size():
			var got: float = ForageRules.forage_seed(scenes[a], stages[b])
			if JsNumber.raw(got) != JsNumber.raw(float(row[b])):
				bad += 1
				if bad <= 10:
					check_bits(got, row[b], "forageSeed(%s, %s)" % [scenes[a], stages[b]])
	check_eq(bad, 0, "seeds that differ")
	for row: Array in data["odd"]:
		var sa: String = row[0]
		var sb: String = row[1]
		check_bits(ForageRules.forage_seed(sa, sb), row[2], "forageSeed(%s, %s)" % [sa.c_escape(), sb.c_escape()])

func test_treat_count_matches_the_fixture() -> void:
	var data: Dictionary = Fixtures.load("forage_rules/counts")
	var up_to: Array = data["upTo"]
	var bad: int = 0
	for n: int in up_to.size():
		var got: float = ForageRules.treat_count(float(n))
		if JsNumber.raw(got) != JsNumber.raw(float(up_to[n])):
			bad += 1
			if bad <= 10:
				check_bits(got, up_to[n], "treatCount(%d)" % n)
	check_eq(bad, 0, "counts that differ")
	for row: Array in data["edges"]:
		check_bits(ForageRules.treat_count(row[0]), row[1], "treatCount(%s %s)" % [row[0], JsNumber.bits(row[0])])

func test_reachable_tiles_and_cover_match_the_fixture() -> void:
	for c: Dictionary in _the_stages():
		var key: String = _name_of(c)
		var map: GameMap = _map_of(c)
		check_eq(map.width, int(c["width"]), key + " width")
		check_eq(map.height, int(c["height"]), key + " height")
		var froms: Array = c["froms"]
		for f: int in froms.size():
			var t: Array = froms[f]
			check_bits(ForageRules.reachable_tiles(map, int(t[0]), int(t[1])), c["reach"][f],
				"%s: reachableTiles(%d, %d)" % [key, int(t[0]), int(t[1])])
		var cover: String = c["cover"]
		var k: int = 0
		var bad: int = 0
		for j: int in range(-1, map.height + 1):
			for i: int in range(-1, map.width + 1):
				var got: float = ForageRules.cover_at(map, i, j)
				if got != float(cover.unicode_at(k) - 48):
					bad += 1
					if bad <= 5:
						check(false, "%s: coverAt(%d, %d) %s, the TS %s" % [key, i, j, got, cover[k]])
				k += 1
		check_eq(k, cover.length(), key + ": every tile")

func test_kit_hideout_matches_the_fixture() -> void:
	var n: int = 0
	var nulls: int = 0
	for c: Dictionary in _the_stages():
		var key: String = _name_of(c)
		var map: GameMap = _map_of(c)
		var froms: Array = c["froms"]
		var avoids: Array = c["avoids"]
		for row: Array in c["kits"]:
			var t: Array = froms[int(row[0])]
			var from: Level.TilePoint = Level.TilePoint.new(int(t[0]), int(t[1]))
			var avoid: Array[SvProjection.Vec2] = _points(avoids[int(row[2])])
			var got: SvProjection.Vec2 = ForageRules.kit_hideout(map, from, avoid, row[1])
			var want: Variant = row[3]
			n += 1
			if want == null:
				nulls += 1
			var same: bool = (got == null and want == null) or (got != null and want != null
				and JsNumber.raw(got.x) == JsNumber.raw(float(want[0]))
				and JsNumber.raw(got.y) == JsNumber.raw(float(want[1])))
			check(same, "%s: kitHideout from (%d, %d), seed %s, avoid %d: %s, the TS %s" % [key, from.i, from.j,
				row[1], int(row[2]), _vec_text(got), str(want)])
	check(n > 500, "%d hideouts" % n)
	check(nulls > 0, "%d with none" % nulls)

func test_raider_target_matches_the_fixture() -> void:
	var n: int = 0
	var found: int = 0
	for c: Dictionary in _the_stages():
		var key: String = _name_of(c)
		var map: GameMap = _map_of(c)
		var lists: Array[Array] = []
		for l: Array in c["treats"]:
			lists.push_back(_points(l))
		for row: Array in c["raids"]:
			var at: SvProjection.Vec2 = _v(row[0], row[1])
			var treats: Array[SvProjection.Vec2] = lists[int(row[2])]
			var got: int
			if row[3] == null and row[4] == null:
				got = ForageRules.raider_target(map, at, treats)
			elif row[4] == null:
				got = ForageRules.raider_target(map, at, treats, _v(row[3][0], row[3][1]))
			else:
				var near: SvProjection.Vec2 = null if row[3] == null else _v(row[3][0], row[3][1])
				got = ForageRules.raider_target(map, at, treats, near, row[4])
			n += 1
			if got >= 0:
				found += 1
			check_eq(got, int(row[5]), "%s: raiderTarget at %s, list %d, near %s, tries %s" % [key, _vec_text(at),
				int(row[2]), str(row[3]), str(row[4])])
	check(n > 800, "%d raids" % n)
	check(found > 300, "%d found a treat" % found)
