## Port of tests/errand.test.ts
extends TestCase
## The errands (godot/src/content/campaign/chapters/errand.gd, class Errand): each it() of tests/errand.test.ts as a
## test_* method (every one since phase 13: below), on real StoryScenes (godot/tests/errand_cases.gd: `errand_pickups` takes a
## StoryScene where the TS test hands a stand-in holding the stage's map, where he stands and the markers; the TS's
## `walkOf` stand-in, recording `addActor` and `insert`, is `RecScene` below, a StoryScene with those two (and `dress`,
## the plain cast) written over). Then the fixtures of scripts/godot/dump/errand.vitest.dump.ts, compared exactly:
## - `errand/calls`: every errand call of the TS's chapters (13: levels 2 to 8), its def rebuilt from the fixture and
##   `errand_pickups` run on the real stage with him where the scene's setStage puts him, in its real chapter: every
##   pickup, its keys in order and its tile bit for bit; and for every one the def the scene's script notes (S
##   recording) equals the fixture's (levels 2 and 3 since phase 10, 4 since 11, 5 and 6 since 12: 5.2's quarrels,
##   5.3's crosses, 6.1's rations and 6.3's stores; 7 since 13: 7.9's ashes; 8 since 14: 8.1's scraps and 8.4's
##   treats, read from Ch8's scripts as the TS test reads its chapters: no stand-in is left), the calls a level as the
##   TS's chapters make them;
## - `errand/stages`: every errand stage's walkable tiles and those reached from its start;
## - `errand/bread`: the TS test's BREAD on farms, its seed 24 and its things by marker;
## - `errand/edges`: defs no chapter has, on farms (a crowded area whose rounds find every candidate taken, an errand's
##   area beside a thing's own, a thing with no count and an empty area) and on a stage with free ground on its last
##   column and row (the whole map);
## - `errand/sacks` (since phase 13): ch7.ts's ASHES_SACKS as the TS has it (Ch7.ASHES_SACKS compared key by key, its
##   points by their bits), and what the TS's describe "7.9, the sacks in the burned quarter" measures of it (each
##   path's door reached and length, each post's place).
## Godot-only beside them: the TS's throw for a thing with no free tile, the walk's keys as the spreads make them, and
## the clips the checks read (a stand-in character with only one of the two clips: every character drawn has both).
##
## Every it() of the TS test runs: the five scenes of "an errand's foe who takes a toll" (REAL: 2.2 ALMS, 3.2 FARES,
## 5.2 QUARRELS, 6.1 RATIONS and, since phase 13, 7.9 ASHES, Ch7.ASHES_ERRAND); 'comes back in five errands of the
## dream...' over every file of the chapters' folder as the TS reads its own (ch1.gd none, ch2.gd, ch3.gd, ch5.gd,
## ch6.gd and ch7.gd one each, ch4.gd and ch8.gd none, the others none: the total of five); 'the five scenes still fit
## their cards' (2.2, 3.2, 5.2, 6.1 and 7.9); the describe "7.9, the sacks in the burned quarter (ASHES_SACKS)" (since
## phase 13: Ch7.ASHES_SACKS on the burned quarter, a real StoryScene of 7.9 standing in for the TS's sceneOn as above).

## The TS test's BREAD (no foes, no need).
static var BREAD: Dictionary = {
	"objective": "BRING BREAD",
	"counter": "FOOD",
	"seed": 23,
	"things": [
		{"sprite": "loaf", "label": "A LOAF", "count": 30},
		{"sprite": "waterskin", "label": "A WATER SKIN", "count": 14, "area": {"x": 32, "y": 1, "w": 14, "h": 54}},
	],
}


## The TS's walkOf stand-in: a StoryScene whose `addActor` and `insert` are recorded (no actor placed, no step
## inserted), and whose `dress` is the plain cast where the TS's stand-in has one (`plain`).
class RecScene extends StoryScene:
	var added: Array[String] = []
	var inserted: Array[Step] = []
	var plain: bool = false
	## Godot-only: the scene's own `addActor` too (the actors placed, as in play), and `dress` the scene's.
	var real: bool = false

	func _init(p_game: Game, p_plain: bool, id: String = "2.3") -> void:
		var chapter: CampaignTypes.ChapterDef = ErrandCases.chapter_of(id)
		super(p_game, CampaignRules.new_campaign(), chapter, ErrandCases.sub_of(chapter, id), StoryHooks.new())
		plain = p_plain

	func add_actor(actor_name: String, who: String, at: Variant, behavior: Variant = null, face: String = "") -> Actor:
		added.append(actor_name)
		return super.add_actor(actor_name, who, at, behavior, face) if real else null

	func insert(steps: Array[Step]) -> void:
		inserted.append_array(steps)

	func dress(who: String) -> String:
		return who if plain else super.dress(who)


## `{...a, ...b}`.
static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	return a.merged(b, true)


static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)


## The TS's walkOf: the errand's first step run on farms; the walk it inserts (its WalkDef: WalkStep's `_def`), or null
## when it inserted nothing (a throw). Checks that every foe was added first, as the TS does after the walk is made.
func _walk_of(game: Game, def: Dictionary, plain: bool) -> Variant:
	var scene: RecScene = RecScene.new(game, plain)
	ErrandCases.scene_on(game, "2.3", "farms", "S", scene)
	Errand.errand(def).start(scene)
	var out: Variant = null
	if not scene.inserted.is_empty():
		var foes: Variant = def.get("foes")
		check_eq(scene.added.size(), (foes as Array).size() if foes != null else 0, "every foe added")
		out = (scene.inserted[0] as WalkStep)._def
	else:
		check(scene.added.is_empty(), "a rejected errand leaves no foes behind")
	scene.inserted.clear()
	ErrandCases.free_scene(scene)
	return out


## The TS's `toBe(CUT_OFF_LINES)` (and the trick's, the toll's): the default lines. Godot gives every script that names
## another's const a copy of its own (measured: `is_same` holds inside errand.gd, not from here), so they are compared by
## value, keys in order (a fight's own lines, a test's object, are compared by identity as the TS does).
func _check_lines(got: Variant, want: Variant) -> void:
	check_eq(got, want, "the default lines")
	if want is Dictionary:
		check_eq((got as Dictionary).keys(), (want as Dictionary).keys(), "in the TS's key order")


## The pickups as comparable lines (keys in order, numbers by their bits).
static func _texts(list: Array) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in list:
		out.append(ErrandCases.pickup_text(p))
	return out


# --- the errands ------------------------------------------------------------------------------------------------------

func test_scatter_the_same_things_in_the_same_places_every_time_the_seed() -> void:
	var game: Game = ErrandCases.begin()
	var scene: StoryScene = ErrandCases.scene_on(game, "2.3", "farms", "S")
	var a: Array = Errand.errand_pickups(scene, BREAD)
	var b: Array = Errand.errand_pickups(scene, BREAD)
	check_eq(_texts(a), _texts(b), "the same pickups")
	check_eq(a.size(), 44)
	var other: Array = Errand.errand_pickups(scene, _with(BREAD, {"seed": 24}))
	check(_texts(other) != _texts(a), "another seed, other places")
	# The TS's own (errand/bread: seed 23, seed 24).
	var bread: Array = Fixtures.load("errand/bread")
	check_eq(_texts(a), _texts(bread[0]["pickups"]), "seed 23 as the TS places them")
	check_eq(_texts(other), _texts(bread[1]["pickups"]), "seed 24 as the TS places them")
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


func test_put_each_thing_on_a_free_tile_he_can_reach_in_its_area_away_from_where_he_starts() -> void:
	var game: Game = ErrandCases.begin()
	var scene: StoryScene = ErrandCases.scene_on(game, "2.3", "farms", "S")
	var map: GameMap = scene.world.map
	var p: Zampano = scene.player
	var reach: PackedInt32Array = map.bfs(floori(p.gx), floori(p.gy))
	var seen: Dictionary = {}
	for q: Dictionary in Errand.errand_pickups(scene, BREAD):
		var at: SvProjection.Vec2 = q["at"]
		var i: int = floori(at.x)
		var j: int = floori(at.y)
		check(map.is_walkable(i, j) and map.prop_at(i, j) == null and reach[map.index(i, j)] >= 0, "%s at %d,%d" % [q["label"], i, j])
		check(JsMath.hypot(at.x - p.gx, at.y - p.gy) >= Config.STORY.ERRAND.START_CLEAR, "clear of where he starts")
		if q["sprite"] == "waterskin":
			check(i >= 32 and i < 46, "a water skin in its area (%d)" % i)
		check_eq(q["bob"], true)
		seen["%d,%d" % [i, j]] = true
	# Spread: no two on the same tile.
	check_eq(seen.size(), 44)
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


func test_put_things_given_by_marker_exactly_there() -> void:
	var game: Game = ErrandCases.begin()
	var scene: StoryScene = ErrandCases.scene_on(game, "2.3", "farms", "S")
	var out: Array = Errand.errand_pickups(scene, _with(BREAD, {"things": [{"sprite": "loaf", "label": "A LOAF", "at": ["1", _v(10.5, 10.5)]}]}))
	var at: Array[String] = []
	for q: Dictionary in out:
		at.append(ErrandCases.value_text(q["at"]))
	check_eq(at, [ErrandCases.value_text(scene.marker("1")), ErrandCases.value_text(_v(10.5, 10.5))] as Array[String])
	check_eq(_texts(out), _texts(Fixtures.load("errand/bread")[2]["pickups"]), "as the TS places them")
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


func test_every_errand_stage_has_a_start_and_is_one_walkable_piece_around_it() -> void:
	var stages: Array = Fixtures.load("errand/stages")
	check_eq(stages.size(), 12, "every errand stage (ERRAND_MAPS)")
	for c: Dictionary in stages:
		var key: String = c["key"]
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var level: Level.LevelData = Level.parse_ascii_map(def.rows, def.base, false)
		var map: GameMap = GameMap.new(level)
		var reach: PackedInt32Array = map.bfs(level.start.i, level.start.j)
		var open: int = 0
		var reached: int = 0
		for j: int in map.height:
			for i: int in map.width:
				if not map.is_walkable(i, j):
					continue
				open += 1
				if reach[map.index(i, j)] >= 0:
					reached += 1
		# Almost all of it (a tile boxed in by props is allowed, not a cut-off district).
		check(float(reached) / float(open) > 0.97, "%s: %d of %d" % [key, reached, open])
		check_eq([open, reached], [int(c["open"]), int(c["reached"])], key + ": as the TS counts them")


# --- an errand's foes who cut across (Jack) -----------------------------------------------------------------------------

func test_name_only_the_flagged_foes_in_the_fight_with_the_default_lines_and_keep_the_errand_rules() -> void:
	var game: Game = ErrandCases.begin()
	var w: Dictionary = _walk_of(game, _with(BREAD, {"need": 40, "foes": [{"who": "jack", "at": _v(27.5, 27.5), "cutOff": true}, {"who": "knight", "at": _v(20.5, 20.5)}], "fight": {"hp": 2}}), false)
	check_eq(w["restartHere"], true)
	check_eq(w["need"], 40.0)
	check(not w.has("complete"), "no complete")
	var fight: Dictionary = w["fight"]
	check_eq(fight["foes"], ["errand23-0", "errand23-1"])
	check_eq(fight["cutOff"], ["errand23-0"])
	_check_lines(fight["cutOffLines"], Errand.CUT_OFF_LINES)
	check_eq(fight["keepRouted"], true)
	check_eq(fight["hp"], 2)
	ErrandCases.end(game)


func test_leave_a_fight_without_one_as_it_was() -> void:
	var game: Game = ErrandCases.begin()
	var w: Dictionary = _walk_of(game, _with(BREAD, {"foes": [{"who": "knight", "at": _v(20.5, 20.5)}], "fight": {"hp": 1}}), false)
	check_eq(w["fight"], {"hp": 1, "foes": ["errand23-0"], "keepRouted": true})
	check_eq((w["fight"] as Dictionary).keys(), ["hp", "foes", "keepRouted"], "in the TS's key order")
	check_eq(w["restartHere"], true)
	ErrandCases.end(game)


# --- an errand's foes who play a dirty trick (Watson) -------------------------------------------------------------------

func test_name_the_tricking_foes_in_the_fight_with_the_default_lines_next_to_a_cut_off_and_keep_the_errand_rules() -> void:
	var game: Game = ErrandCases.begin()
	var w: Dictionary = _walk_of(game, _with(BREAD, {
		"need": 40,
		"foes": [{"who": "jack", "at": _v(27.5, 27.5), "cutOff": true}, {"who": "knight", "at": _v(20.5, 20.5)}, {"who": "watson", "at": _v(22.5, 20.5), "trick": true}],
		"fight": {"hp": 2},
	}), true)
	check_eq(w["restartHere"], true)
	check_eq(w["need"], 40.0)
	check(not w.has("complete"), "no complete")
	var fight: Dictionary = w["fight"]
	check_eq(fight["foes"], ["errand23-0", "errand23-1", "errand23-2"])
	check_eq(fight["cutOff"], ["errand23-0"])
	check_eq(fight["trick"], ["errand23-2"])
	_check_lines(fight["trickLines"], Errand.TRICK_LINES)
	check_eq(fight["keepRouted"], true)
	ErrandCases.end(game)


func test_keep_a_fight_s_own_lines() -> void:
	var game: Game = ErrandCases.begin()
	var own: Dictionary = _with(Errand.TRICK_LINES, {"yuck": "MIND THE DECK, MAN."})
	var w: Dictionary = _walk_of(game, _with(BREAD, {"foes": [{"who": "watson", "at": _v(22.5, 20.5), "trick": true}], "fight": {"hp": 1, "trickLines": own}}), true)
	check_eq(w["fight"]["trick"], ["errand23-0"])
	check(is_same(w["fight"]["trickLines"], own), "its own lines, the same object")
	check(not (w["fight"] as Dictionary).has("cutOff"), "no cut-off")
	ErrandCases.end(game)


## Godot-only (as the trick's and the toll's own lines): a fight's own cut-off lines are kept, the same object.
func test_keeps_a_fight_s_own_cut_off_lines() -> void:
	var game: Game = ErrandCases.begin()
	var own: Array[String] = ["NOT THIS BRIDGE, SIGNOR!"]
	var w: Dictionary = _walk_of(game, _with(BREAD, {"foes": [{"who": "jack", "at": _v(27.5, 27.5), "cutOff": true}], "fight": {"hp": 1, "cutOffLines": own}}), false)
	check_eq(w["fight"]["cutOff"], ["errand23-0"])
	check(is_same(w["fight"]["cutOffLines"], own), "its own lines, the same object")
	ErrandCases.end(game)


func test_refuse_a_foe_with_both_moves_and_one_with_no_squat_drawn() -> void:
	var game: Game = ErrandCases.begin()
	expect_errors(1, func() -> void:
		check_eq(_walk_of(game, _with(BREAD, {"foes": [{"who": "watson", "at": _v(22.5, 20.5), "trick": true, "cutOff": true}]}), true), null)
		check(logged_errors.back().contains("both"), logged_errors.back()))
	expect_errors(1, func() -> void:
		check_eq(_walk_of(game, _with(BREAD, {"foes": [{"who": "hound", "at": _v(22.5, 20.5), "trick": true}]}), true), null)
		check(logged_errors.back().contains("poop clip"), logged_errors.back()))
	ErrandCases.end(game)


# --- an errand's foe who takes a toll (Bagnaskiz) -----------------------------------------------------------------------

func test_names_him_in_the_fight_with_the_default_lines_and_keeps_the_errand_rules() -> void:
	var game: Game = ErrandCases.begin()
	var w: Dictionary = _walk_of(game, _with(BREAD, {"need": 40, "foes": [{"who": "bagnaskiz", "at": _v(22.5, 20.5), "toll": true}], "fight": {"hp": 2}}), true)
	check_eq(w["restartHere"], true)
	check_eq(w["need"], 40.0)
	check(not w.has("complete"), "no complete")
	var fight: Dictionary = w["fight"]
	check_eq(fight["toll"], ["errand23-0"])
	_check_lines(fight["tollLines"], Errand.TOLL_LINES)
	check_eq(fight["keepRouted"], true)
	check(not fight.has("cutOff"), "no cut-off")
	check(not fight.has("trick"), "no trick")
	ErrandCases.end(game)


func test_keeps_a_fight_s_own_lines() -> void:
	var game: Game = ErrandCases.begin()
	var own: Dictionary = _with(Errand.TOLL_LINES, {"stopped": "A DIFFERENT CROWN, THEN."})
	var w: Dictionary = _walk_of(game, _with(BREAD, {"need": 40, "foes": [{"who": "bagnaskizEmperor", "at": _v(22.5, 20.5), "toll": true}], "fight": {"hp": 1, "tollLines": own}}), true)
	check(is_same(w["fight"]["tollLines"], own), "its own lines, the same object")
	ErrandCases.end(game)


func test_refuses_a_second_move_a_face_with_no_eat_clip_two_toll_foes_and_a_quota_with_no_spare_over_keep() -> void:
	var game: Game = ErrandCases.begin()
	var at: SvProjection.Vec2 = _v(22.5, 20.5)
	var cases: Array = [
		[_with(BREAD, {"need": 40, "foes": [{"who": "bagnaskiz", "at": at, "toll": true, "cutOff": true}]}), "another move"],
		[_with(BREAD, {"need": 40, "foes": [{"who": "bagnaskiz", "at": at, "toll": true, "trick": true}]}), "another move"],
		[_with(BREAD, {"need": 40, "foes": [{"who": "hound", "at": at, "toll": true}]}), "eat clip"],
		[_with(BREAD, {"need": 40, "foes": [{"who": "bagnaskizMarshal", "at": at, "toll": true}]}), "eat clip"],
		[_with(BREAD, {"need": 43, "foes": [{"who": "bagnaskiz", "at": at, "toll": true}]}), "quota plus KEEP"],
		[_with(BREAD, {"need": 40, "foes": [{"who": "bagnaskiz", "at": at, "toll": true}, {"who": "bagnaskizEmperor", "at": _v(24.5, 20.5), "toll": true}]}), "one foe"],
	]
	for c: Array in cases:
		expect_errors(1, func() -> void:
			check_eq(_walk_of(game, c[0], true), null, c[1])
			check(logged_errors.back().contains(c[1]), "%s: %s" % [c[1], logged_errors.back()]))
	# The TS's messages, whole (the throws' texts; the logger writes the engine's place before them).
	expect_errors(1, func() -> void:
		_walk_of(game, cases[4][0], true)
		check(str(logged_errors.back()).contains("errand 23: a toll needs more stores than the quota plus KEEP (44 for 43)"), str(logged_errors.back())))
	expect_errors(1, func() -> void:
		_walk_of(game, cases[2][0], true)
		check(str(logged_errors.back()).contains("errand 23: hound (hound) has no eat clip for a toll"), str(logged_errors.back())))
	expect_errors(1, func() -> void:
		_walk_of(game, cases[0][0], true)
		check(str(logged_errors.back()).contains("errand 23: bagnaskiz cannot take a toll and make another move"), str(logged_errors.back())))
	expect_errors(1, func() -> void:
		_walk_of(game, cases[5][0], true)
		check(str(logged_errors.back()).contains("errand 23: only one foe can take a toll"), str(logged_errors.back())))
	ErrandCases.end(game)


## Godot-only: the checks look at every foe, not only the first (the TS's loops over `def.foes`; its tests put the
## refused foe first): a refused foe behind a plain one.
func test_the_checks_look_at_every_foe_not_only_the_first() -> void:
	var game: Game = ErrandCases.begin()
	var at: SvProjection.Vec2 = _v(22.5, 20.5)
	var plain: Dictionary = {"who": "knight", "at": _v(20.5, 20.5)}
	var cases: Array = [
		[_with(BREAD, {"need": 40, "foes": [plain, {"who": "bagnaskiz", "at": at, "toll": true, "cutOff": true}]}),
			"errand 23: bagnaskiz cannot take a toll and make another move"],
		[_with(BREAD, {"need": 40, "foes": [plain, {"who": "hound", "at": at, "toll": true}]}),
			"errand 23: hound (hound) has no eat clip for a toll"],
		[_with(BREAD, {"foes": [plain, {"who": "watson", "at": at, "trick": true, "cutOff": true}]}),
			"errand 23: watson cannot both cut across and play a dirty trick"],
		[_with(BREAD, {"foes": [plain, {"who": "hound", "at": at, "trick": true}]}),
			"errand 23: hound (hound) has no poop clip for a dirty trick"],
	]
	for c: Array in cases:
		expect_errors(1, func() -> void:
			check_eq(_walk_of(game, c[0], true), null, c[1])
			check(str(logged_errors.back()).contains(c[1]), "%s: %s" % [c[1], logged_errors.back()]))
	ErrandCases.end(game)


## `at`: where he stands as the errand starts, when it is not the stage's start. Levels 2, 3, 5, 6 and 7.
static func _real() -> Array:
	return [
		{"name": "2.2 ALMS", "def": Ch2.ALMS_ERRAND, "stage": "tourney", "at": "S", "who": "bagnaskiz", "index": 1, "home": _v(21.5, 17.5), "foes": 4},
		{"name": "3.2 FARES", "def": Ch3.FARES_ERRAND, "stage": "lido", "at": Ch3.L["NICOLO"], "who": "bagnaskiz", "index": 1, "home": _v(59.5, 16.5), "foes": 6},
		{"name": "5.2 QUARRELS", "def": Ch5.QUARRELS_ERRAND, "stage": "zarawalls", "at": "S", "who": "bagnaskiz", "index": 2, "home": _v(23.5, 18.5), "foes": 6},
		{"name": "6.1 RATIONS", "def": Ch6.RATIONS_ERRAND, "stage": "wintercamp", "at": "S", "who": "bagnaskiz", "index": 0, "home": _v(11.5, 14.5), "foes": 6},
		{"name": "7.9 ASHES", "def": Ch7.ASHES_ERRAND, "stage": "burnedQuarter", "at": "S", "who": "bagnaskizEmperor", "index": 5, "home": _v(21.5, 34.5), "foes": 7},
	]


func test_one_toll_foe_in_the_place_of_another_the_foe_count_kept() -> void:
	for r: Dictionary in _real():
		var def: Dictionary = r["def"]
		var toll: Array = []
		var foes: Array = def["foes"]
		for k: int in foes.size():
			if WalkStep._truthy((foes[k] as Dictionary).get("toll")):
				toll.append([foes[k], k])
		check_eq(toll.size(), 1, r["name"])
		if toll.size() != 1:
			continue
		check_eq(toll[0][1], r["index"], r["name"])
		check_eq(toll[0][0]["who"], r["who"], r["name"])
		check_eq(ErrandCases.value_text(toll[0][0]["at"]), ErrandCases.value_text(r["home"]), r["name"])
		check_eq(foes.size(), r["foes"], r["name"])


const NEAR_HOME_ON_PURPOSE: Dictionary = {"5.2": 2}


func test_stores_to_take_near_his_home_all_plain_spare_over_keep_and_one_he_can_set_off_for() -> void:
	var game: Game = ErrandCases.begin()
	for r: Dictionary in _real():
		var name: String = r["name"]
		var def: Dictionary = r["def"]
		var home: SvProjection.Vec2 = r["home"]
		var scene: StoryScene = ErrandCases.scene_on(game, name.get_slice(" ", 0), r["stage"], r["at"])
		var map: GameMap = scene.world.map
		var pickups: Array = Errand.errand_pickups(scene, def)
		var stores: Array[SvProjection.Vec2] = []
		for p: Dictionary in pickups:
			stores.append(p["at"])
			check(not p.has("text"), "%s: %s has no text" % [name, p["label"]])
			check(not p.has("effects"), "%s: %s has no effects" % [name, p["label"]])
			check(p["kind"] == "coin" or p["kind"] == "relic", "%s: %s" % [name, p["kind"]])
		var near: int = 0
		for q: SvProjection.Vec2 in stores:
			if JsMath.hypot(q.x - home.x, q.y - home.y) <= 5.5:
				near += 1
		# 5.2's field keeps two bolts in the pug's yard (SV-Bowl prompt 06): the 24 the walk needs lie beyond his range, so that a
		# wide route never meets his toll; the two are the spare ones he may take (the check below still finds a store to set off for).
		check(near >= int(NEAR_HOME_ON_PURPOSE.get(name.get_slice(" ", 0), 3)), "%s: %d near his home" % [name, near])
		var need: float = minf(float(def["need"]) if def.get("need") != null else float(pickups.size()), float(pickups.size()))
		check(pickups.size() - need > Config.COMBAT.TOLL.KEEP, "%s: spare over KEEP" % name)
		# Somewhere Zampanò can stand, between MIN and RANGE of his home, he has a store to go for.
		var found: bool = false
		for j: int in map.height:
			if found:
				break
			for i: int in map.width:
				if not map.is_walkable(i, j):
					continue
				var p: SvProjection.Vec2 = _v(i + 0.5, j + 0.5)
				var d: float = JsMath.hypot(p.x - home.x, p.y - home.y)
				if d < Config.COMBAT.TOLL.MIN or d > Config.COMBAT.TOLL.RANGE:
					continue
				if Toll.toll_target(map, home, p, stores) != null:
					found = true
					break
		check(found, "%s: a store to set off for" % name)
		ErrandCases.free_scene(scene)
	ErrandCases.end(game)


## Every file of the chapters' folder (the TS's readdirSync of src/content/campaign/chapters/; here the port's .gd files,
## the `.uid`s left out): `"toll": true` counted in each (the TS's /toll: true/g), ch1 to ch8 as the TS's
## `toMatchObject`, five in all.
func test_comes_back_in_five_errands_of_the_dream_levels_2_3_5_6_and_7_never_on_the_lawn_1_at_zara_under_watson_4_or_on_the_return_8() -> void:
	var want: Dictionary = {"ch1.gd": 0, "ch2.gd": 1, "ch3.gd": 1, "ch4.gd": 0, "ch5.gd": 1, "ch6.gd": 1, "ch7.gd": 1, "ch8.gd": 0}
	var dir: String = "res://src/content/campaign/chapters/"
	var count: Dictionary = {}
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var src: String = FileAccess.get_file_as_string(dir + f)
		check(src.length() > 0, f + " read")
		count[f] = src.count("\"toll\": true")
	var total: int = 0
	for f: String in count:
		total += int(count[f])
	for f: String in want:
		check(count.has(f), f + " is in the folder")
		check_eq(count.get(f), want[f], f)
	check_eq(total, 5, "five in all")


func test_the_five_scenes_still_fit_their_cards() -> void:
	var re: RegEx = RegEx.create_from_string("BAGNASKIZ AND HIS TOLL IN THE ERRAND( ARE ADAPTATION)?\\.")
	var ran: int = 0
	for id: String in ["2.2", "3.2", "5.2", "6.1", "7.9"]:
		var found: Variant = Chapters.find_sub_level(id)
		if found == null:
			continue
		var sub: CampaignTypes.SubLevelDef = (found["chapter"] as CampaignTypes.ChapterDef).sub_levels[int(found["index"])]
		# SV-Bowl prompt 13: the card is the scene's entry cue (FRAMING.md: no plot preview); the TS's named the pug and
		# his toll, which stays conditional and is met in play. The source still owns the adaptation.
		check(sub.happens.length() <= int(StoryCardScene.LONG_TEXT), id + ": its card the one short cue")
		check(re.search(sub.source) != null, id)
		check(sub.source.contains("ADAPTATION"), id)
		ran += 1
	check_eq(ran, 5, "2.2, 3.2, 5.2, 6.1 and 7.9")


# --- the fixtures -------------------------------------------------------------------------------------------------------

## Every errand call of the TS's chapters: its def rebuilt from the fixture, `errand_pickups` on the real stage with him
## where the scene's setStage puts him, the scene in its real chapter (no stand-in level since phase 14); every pickup as
## the TS gives it.
func test_every_errand_call_places_its_things_as_the_ts_does() -> void:
	var calls: Array = Fixtures.load("errand/calls")
	check_eq(calls.size(), 13, "the 13 errand calls")
	var game: Game = ErrandCases.begin()
	for c: Dictionary in calls:
		var id: String = c["scene"]
		var found: Variant = Chapters.find_sub_level(id)
		check(found != null and is_same(ErrandCases.chapter_of(id), (found as Dictionary)["chapter"]),
			id + ": its real chapter")
		var at: Variant = ErrandCases.def_from(c["at"])
		var scene: StoryScene = ErrandCases.scene_on(game, id, c["stage"], at)
		check_eq(ErrandCases.value_text(ErrandCases.def_from(c["player"])), ErrandCases.value_text(_v(scene.player.gx, scene.player.gy)),
			id + ": where he stands")
		var def: Dictionary = ErrandCases.def_from(c["def"])
		var got: Array[String] = _texts(Errand.errand_pickups(scene, def))
		var want: Array[String] = _texts(c["pickups"])
		check_eq(got.size(), want.size(), id + ": how many")
		for k: int in mini(got.size(), want.size()):
			if got[k] != want[k]:
				failures.append("%s: %s: pickup %d: expected %s, got %s" % [current, id, k, want[k], got[k]])
				break
		ErrandCases.free_scene(scene)
	ErrandCases.end(game)


## ch8.ts's `scrapOf(col, row)` (8.1's errand stage, `dreamScraps`: one of its nine floating scraps of place).
static func _scrap(col: int, row: int) -> Dictionary:
	return {"x": 2 + 14 * col, "y": 2 + 14 * row, "w": 12, "h": 12}


## 8.1's errand as ch8.ts writes it (SCRAPS: its keys in the literal's order, the fight's too).
static func _scraps() -> Dictionary:
	return {
		"objective": "PICK UP THE SCRAPS OF THE DREAM BEFORE THE STRAYS DO",
		"counter": "SCRAPS",
		"seed": 81,
		"kit": "horn",
		"things": [
			{"sprite": "shard", "label": "A SCRAP OF THE TOURNEY", "count": 3, "area": _scrap(0, 0)},
			{"sprite": "shard", "label": "A SCRAP OF VENICE", "count": 3, "area": _scrap(1, 0)},
			{"sprite": "shard", "label": "A SCRAP OF SAIL", "count": 3, "area": _scrap(2, 0)},
			{"sprite": "shard", "label": "A SCRAP OF ZARA", "count": 3, "area": _scrap(0, 1)},
			{"sprite": "shard", "label": "A SCRAP OF SNOW", "count": 3, "area": _scrap(2, 1)},
			{"sprite": "shard", "label": "A SCRAP OF THE PLAIN", "count": 3, "area": _scrap(0, 2)},
			{"sprite": "shard", "label": "A SCRAP OF ROOF", "count": 3, "area": _scrap(1, 2)},
			{"sprite": "shard", "label": "A SCRAP OF GOLD", "count": 3, "area": _scrap(2, 2)},
		],
		"need": 16,
		"foes": [
			{"who": "hound", "at": _v(7.5, 6.5)},
			{"who": "hound", "at": _v(35.5, 7.5)},
			{"who": "hound", "at": _v(7.5, 33.5)},
			{"who": "hound", "at": _v(35.5, 37.5)},
		],
		"fight": {"hp": 1, "speed": 1.2, "routLines": ["YIP! YIP!", "KEEP YOUR SCRAPS!", "IT WAS ONLY A DREAM ANYWAY!"]},
	}


## 8.4's errand as ch8.ts writes it (TREATS: no kit piece, the walk's own `forage: false`, a fight with a heart more).
static func _treats() -> Dictionary:
	return {
		"objective": "EAT THE TREATS ON THE WAY. BARK OFF THE STRAYS AND THE CATS",
		"counter": "TREATS",
		"seed": 84,
		"things": [{"sprite": "treat", "label": "A TREAT", "count": 34}],
		"need": 27,
		"walk": {"forage": false},
		"foes": [
			{"who": "cat", "at": _v(20.5, 46.5)},
			{"who": "hound", "at": _v(10.5, 36.5)},
			{"who": "hound", "at": _v(16.5, 14.5)},
			{"who": "hound", "at": _v(40.5, 40.5)},
			{"who": "cat", "at": _v(34.5, 9.5)},
			{"who": "hound", "at": _v(45.5, 14.5)},
			{"who": "hound", "at": _v(46.5, 21.5)},
		],
		"fight": {
			"hp": 1,
			"speed": 1.2,
			"health": 6,
			"routLines": ["YIP! YIP!", "KEEP YOUR TREATS!", "ALL RIGHT! ALL RIGHT!", "NOT WORTH IT!"],
			"knockedText": "UP AGAIN. NO SHIELD ON THE LAWN: BARK BEFORE THEY COME TOO CLOSE.",
		},
	}


## SV-Bowl prompt 03 changed these keys of the TS's errands on purpose (the fixture is the TS's, frozen; test_vow_and_armour.gd
## holds the new values): 2.2's objective (the sheet's wording) and its alms by six pockets round the field, 2.3's objective.
## SV-Bowl prompt 04 (test_venice_debt.gd holds the new values): 3.2's and 3.4's objectives (the sheet's wording).
## SV-Bowl prompt 05 (test_sea.gd holds the new values): 4.1's objective and its water skins (in the south square behind Jack's lane mouths), 4.3's objective.
## SV-Bowl prompt 06 (test_zara.gd holds the new values): 5.2's objective and its bolts (two in the pug's yard, the 24 the walk needs
## beyond his range in the strip, the two fields and the two hounds' corners), 5.3's objective and its crosses (six along two sides
## of the fight in the north-east).
## SV-Bowl prompt 07 (test_winter.gd holds the new values): 6.1's objective (BRING IN BREAD, WATER AND FIREWOOD.) and its loaves (two in the pug's
## yard, six scattered instead of eight: still 44 stores, 40 to find), 6.3's objective (the sheet's wording).
## SV-Bowl prompt 11 (test_lamp.gd holds the new value): 7.9's objective (GATHER TREASURE IN THE ASHES.; its 16 things, 12 to find, as the TS's).
## SV-Bowl prompt 12 (test_homecoming.gd holds the new values): 8.1's objective (the sheet's wording; its 24 scraps, 16 to find, as the
## TS's), 8.4's objective and its treats (twelve of the 34 on two forks of the north half, `Ch8.LONG_WAY_FORKS`, 22 scattered; 27 to eat).
const CHANGED_ON_PURPOSE: Dictionary = {"2.2": ["objective", "things"], "2.3": ["objective"], "3.2": ["objective"], "3.4": ["objective"],
	"4.1": ["objective", "things"], "4.3": ["objective"], "5.2": ["objective", "things"], "5.3": ["objective", "things"],
	"6.1": ["objective", "things"], "6.3": ["objective"], "7.9": ["objective"], "8.1": ["objective"], "8.4": ["objective", "things"]}


## Every errand of the chapters, as their scripts note them (S recording), equals the fixture's def (what errandPickups
## reads and the rest but the fight and the walk's options), keys in the TS's order, and the calls a level are the TS's
## (the fixture's: two a level, one in level 7); ALMS_ERRAND, FARES_ERRAND, QUARRELS_ERRAND, RATIONS_ERRAND and
## ASHES_ERRAND are 2.2's, 3.2's, 5.2's, 6.1's and 7.9's (7.9's with the race's walk: `{ ...ASHES_ERRAND, walk: {
## ...ASHES_ERRAND.walk, ...race.walk() } }`); level 8's two, inline in ch8.ts's scripts, are 8.1's SCRAPS and 8.4's
## TREATS whole (their fight and 8.4's walk included), read from Ch8's scripts as the TS test reads its chapters.
func test_the_ported_errands_are_the_ts_ones() -> void:
	var calls: Array = Fixtures.load("errand/calls")
	var by_scene: Dictionary = ErrandCases.errands_by_scene()
	var scenes: Array[String] = []
	var per_level: Dictionary = {}
	for c: Dictionary in calls:
		var id: String = c["scene"]
		check(ErrandCases.ported(id), id + ": its level is in CHAPTERS")
		scenes.append(id)
		var level: int = int(id.get_slice(".", 0))
		per_level[level] = int(per_level.get(level, 0)) + 1
		check(by_scene.has(id), id + ": its script builds an errand")
		if not by_scene.has(id) or int(c["k"]) >= (by_scene[id] as Array).size():
			continue
		var got: Dictionary = by_scene[id][int(c["k"])]
		var want: Dictionary = ErrandCases.def_from(c["def"])
		for key: String in want:
			if (CHANGED_ON_PURPOSE.get(id, []) as Array).has(key):
				continue
			check_eq(ErrandCases.value_text(got.get(key)), ErrandCases.value_text(want[key]), "%s: %s" % [id, key])
		var noted: Array = []
		for key: String in got:
			if key != "fight" and key != "walk":
				noted.append(key)
		check_eq(noted, want.keys(), id + ": the keys in the TS's order")
	var every: Array[String] = ["2.2", "2.3", "3.2", "3.4", "4.1", "4.3", "5.2", "5.3", "6.1", "6.3", "7.9", "8.1", "8.4"]
	check_eq(scenes, every, "the TS's errands, levels 2 to 8")
	check_eq(by_scene.keys(), Array(every), "and no other in the chapters")
	# The errand calls a level: the fixture's, and the chapters' scripts'.
	var noted_per_level: Dictionary = {}
	for id: String in by_scene:
		var level: int = int(id.get_slice(".", 0))
		noted_per_level[level] = int(noted_per_level.get(level, 0)) + (by_scene[id] as Array).size()
	check_eq(per_level, {2: 2, 3: 2, 4: 2, 5: 2, 6: 2, 7: 1, 8: 2}, "the TS's calls a level")
	check_eq(noted_per_level, per_level, "the scripts' calls a level")
	check_eq(ErrandCases.value_text(ErrandCases.def_from(S.encode(Ch2.ALMS_ERRAND))["things"]),
		ErrandCases.value_text(by_scene["2.2"][0]["things"]), "2.2 runs ALMS_ERRAND")
	check_eq(ErrandCases.value_text(ErrandCases.def_from(S.encode(Ch3.FARES_ERRAND))["foes"]),
		ErrandCases.value_text(by_scene["3.2"][0]["foes"]), "3.2 runs FARES_ERRAND")
	check_eq(ErrandCases.value_text(ErrandCases.def_from(S.encode(Ch5.QUARRELS_ERRAND))),
		ErrandCases.value_text(by_scene["5.2"][0]), "5.2 runs QUARRELS_ERRAND")
	check_eq(ErrandCases.value_text(ErrandCases.def_from(S.encode(Ch6.RATIONS_ERRAND))),
		ErrandCases.value_text(by_scene["6.1"][0]), "6.1 runs RATIONS_ERRAND")
	# 7.9: ASHES_ERRAND and the race's walk, appended last (its hooks noted as functions, in the TS's order).
	var ashes: Dictionary = (by_scene["7.9"][0] as Dictionary).duplicate()
	check_eq(ashes.keys().back(), "walk", "7.9: the walk last")
	# (SV-Bowl prompt 11: the walk also lays the scene's Treat arcs, `treatArcs`, after the race's hooks; its onUpdate is the race's,
	# then the crowned Bagnaskiz's presence: test_lamp.gd.)
	check_eq((ashes.get("walk", {}) as Dictionary).keys(), ["onUpdate", "onPerform", "onBlow", "onKnockedDown", "doneWhen",
		"pointer", "pilot", "treatArcs"], "7.9: the race's hooks")
	ashes.erase("walk")
	check_eq(ErrandCases.value_text(ErrandCases.def_from(S.encode(Ch7.ASHES_ERRAND))), ErrandCases.value_text(ashes),
		"7.9 runs ASHES_ERRAND")
	# Level 8: 8.1's SCRAPS and 8.4's TREATS, whole, keys in ch8.ts's order (one errand each; a scene with none fails
	# here, not with a script error).
	for level_8: Array in [["8.1", _scraps(), "SCRAPS"], ["8.4", _treats(), "TREATS"]]:
		var scene_id: String = level_8[0]
		var want_def: Dictionary = level_8[1]
		var defs: Array = by_scene.get(scene_id, [])
		check_eq(defs.size(), 1, scene_id + ": one errand")
		if defs.is_empty():
			continue
		check_eq((defs[0] as Dictionary).keys(), want_def.keys(), scene_id + ": the keys in ch8.ts's order")
		# The keys changed on purpose are the live ones (their values: test_homecoming.gd); the rest are ch8.ts's.
		var as_ts: Dictionary = ErrandCases.def_from(S.encode(want_def))
		for key: String in CHANGED_ON_PURPOSE.get(scene_id, []):
			check(ErrandCases.value_text((defs[0] as Dictionary).get(key)) != ErrandCases.value_text(as_ts.get(key)),
				"%s: %s changed on purpose" % [scene_id, key])
			as_ts[key] = (defs[0] as Dictionary).get(key)
		check_eq(ErrandCases.value_text(defs[0]), ErrandCases.value_text(as_ts), "%s runs %s" % [scene_id, level_8[2]])
	# ch8.ts's scrapOf, the nine scraps of dreamScraps.
	for row: int in 3:
		for col: int in 3:
			check_eq(ErrandCases.value_text(Ch8._scrap_of(col, row)), ErrandCases.value_text(_scrap(col, row)),
				"scrapOf(%d, %d)" % [col, row])


## The defs no chapter has (errand/edges), each on its stage from its start: every pickup as the TS gives it.
func test_the_edges_place_their_things_as_the_ts_does() -> void:
	var edges: Array = Fixtures.load("errand/edges")
	check_eq(edges.size(), 9, "six crowded, own areas, no count, the whole map")
	var game: Game = ErrandCases.begin()
	for c: Dictionary in edges:
		var scene: StoryScene = ErrandCases.scene_on(game, "2.3", c["stage"], "S")
		check_eq(_texts(Errand.errand_pickups(scene, ErrandCases.def_from(c["def"]))), _texts(c["pickups"]),
			"%s (%s)" % [c["name"], c["stage"]])
		ErrandCases.free_scene(scene)
	ErrandCases.end(game)


## Godot-only: the trick's check reads the squat (`poop`), the toll's the paw (`eat`): stand-in characters with only one
## of the two (every character drawn has both or neither, so no real face tells them apart) put in the manifest for the
## test, with the plain cast's `dress`.
func test_the_clips_checked_are_the_squat_for_a_trick_and_the_paw_for_a_toll() -> void:
	var game: Game = ErrandCases.begin()
	var watson: Manifest.CharacterDef = Manifest.CHARACTERS["watson"]
	var eats: Manifest.CharacterDef = Manifest.CharacterDef.new()
	eats.key = "zzEatsOnly"
	eats.anims = {"eat": watson.anims["eat"]}
	var squats: Manifest.CharacterDef = Manifest.CharacterDef.new()
	squats.key = "zzSquatsOnly"
	squats.anims = {"poop": watson.anims["poop"]}
	Manifest.CHARACTERS["zzEatsOnly"] = eats
	Manifest.CHARACTERS["zzSquatsOnly"] = squats
	var at: SvProjection.Vec2 = _v(22.5, 20.5)
	expect_errors(1, func() -> void:
		check_eq(_walk_of(game, _with(BREAD, {"foes": [{"who": "zzEatsOnly", "at": at, "trick": true}]}), true), null)
		check(str(logged_errors.back()).contains("errand 23: zzEatsOnly (zzEatsOnly) has no poop clip for a dirty trick"),
			str(logged_errors.back())))
	expect_errors(1, func() -> void:
		check_eq(_walk_of(game, _with(BREAD, {"need": 40, "foes": [{"who": "zzSquatsOnly", "at": at, "toll": true}]}), true), null)
		check(str(logged_errors.back()).contains("errand 23: zzSquatsOnly (zzSquatsOnly) has no eat clip for a toll"),
			str(logged_errors.back())))
	var w: Dictionary = _walk_of(game, _with(BREAD, {"foes": [{"who": "zzSquatsOnly", "at": at, "trick": true}]}), true)
	check_eq(w["fight"]["trick"], ["errand23-0"], "a squat is all a trick needs")
	w = _walk_of(game, _with(BREAD, {"need": 40, "foes": [{"who": "zzEatsOnly", "at": at, "toll": true}]}), true)
	check_eq(w["fight"]["toll"], ["errand23-0"], "a paw is all a toll needs")
	Manifest.CHARACTERS.erase("zzEatsOnly")
	Manifest.CHARACTERS.erase("zzSquatsOnly")
	ErrandCases.end(game)


## Godot-only: every errand of the chapters (levels 2 to 8) started as its scene starts it (the scene's real chapter and
## stage, him where its setStage puts him, the scene's own addActor and dress): no error, each foe placed where the def
## says in the level's costume, the walk and the foes' leaving inserted, the fight naming them with the toll's, the
## cut-off's or the trick's lines (level 8's strays and cats with their rout lines, 8.4's walk with no forage and a heart
## more); then the leaving step takes them off the stage. A def with no kit piece (8.4's) gives a walk with none: the TS
## reads `def.kit` and `w.kit` as undefined, here `get("kit")` is null on both sides.
func test_the_ported_errands_start_on_their_stages() -> void:
	var calls: Array = Fixtures.load("errand/calls")
	var by_scene: Dictionary = ErrandCases.errands_by_scene()
	var game: Game = ErrandCases.begin()
	var ran: int = 0
	for c: Dictionary in calls:
		var id: String = c["scene"]
		check(ErrandCases.ported(id), id + ": its level is in CHAPTERS")
		var def: Dictionary = by_scene[id][int(c["k"])]
		# 7.9: the race's walk, as the script builds it (the note holds its hooks as names; the race lives while its
		# hooks, bound methods of it, are used).
		var race: SackRace = null
		if id == "7.9":
			race = SackRace.new(Ch7.ASHES_SACKS)
			def = Ch7.ASHES_ERRAND.merged({"walk": race.walk()}, true)
		var scene: RecScene = RecScene.new(game, false, id)
		scene.real = true
		ErrandCases.scene_on(game, id, c["stage"], ErrandCases.def_from(c["at"]), scene)
		Errand.errand(def).start(scene)
		var foes: Array = def["foes"]
		check_eq(scene.added.size(), foes.size(), id + ": every foe")
		for k: int in foes.size():
			var f: Dictionary = foes[k]
			var a: Actor = scene.actors.get("errand%d-%d" % [int(def["seed"]), k])
			check(a != null, "%s: foe %d placed" % [id, k])
			if a == null:
				continue
			check(a.gx == (f["at"] as SvProjection.Vec2).x and a.gy == (f["at"] as SvProjection.Vec2).y, "%s: foe %d at its place" % [id, k])
			check_eq(a.animator.key, scene.dress(f["who"]), "%s: foe %d in the level's costume" % [id, k])
			check_eq(a.behavior, {"kind": "idle", "face": "player"}, "%s: foe %d waits, facing him" % [id, k])
		check_eq(scene.inserted.size(), 2, id + ": the walk and the leaving")
		if scene.inserted.size() == 2:
			var w: Dictionary = (scene.inserted[0] as WalkStep)._def
			check_eq((w["pickups"] as Array).size(), (c["pickups"] as Array).size(), id + ": its pickups")
			check_eq(w["need"], minf(float(def["need"]), float((c["pickups"] as Array).size())), id + ": its need")
			check_eq(w.get("kit"), def.get("kit"), id + ": its kit piece")
			check_eq(w.has("kit"), id != "8.4", id + ": a kit piece but in 8.4")
			var fight: Dictionary = w["fight"]
			check_eq((fight["foes"] as Array).size(), foes.size(), id + ": the fight's foes")
			check_eq(fight.has("tollLines"), id in ["2.2", "3.2", "5.2", "6.1", "7.9"],
				id + ": a toll in 2.2, 3.2, 5.2, 6.1 and 7.9")
			check_eq(fight.has("cutOffLines"), id in ["2.3", "4.1", "4.3", "5.3", "6.3", "7.9"],
				id + ": Jack cuts across in 2.3, 4.1, 4.3, 5.3, 6.3 and 7.9")
			check_eq(fight.has("trickLines"), id in ["4.3", "6.3"], id + ": Watson's dirty trick in 4.3 and 6.3")
			if id == "6.3":
				check_eq(fight["trickLines"], Errand.TRICK_LINES, "6.3: the trick's default lines")
			if id == "5.3":
				check_eq(fight["swordCost"], {"grace": -1.0}, "5.3: a sword on a Christian costs Grace")
			if id == "4.3":
				check_eq(fight["trickLines"], Errand.TRICK_LINES.merged({"yuck": "MIND THE DECK, MAN."}, true),
					"4.3: the trick's lines, its own yuck")
				check_eq((fight["trickLines"] as Dictionary).keys(), Errand.TRICK_LINES.keys(), "4.3: in the TS's order")
			if id == "7.9":
				check_eq(fight["tollLines"], Errand.TOLL_LINES.merged({"stopped": "A DIFFERENT CROWN, THEN.",
					"foiled": "EVERYONE WILL PAY, LATER."}, true), "7.9: the crowned toll's lines")
				check_eq((fight["tollLines"] as Dictionary).keys(), Errand.TOLL_LINES.keys(), "7.9: in the TS's order")
				# The race's hooks first (`...def.walk`), then the errand's keys.
				check_eq(w.keys().slice(0, 7), ["onUpdate", "onPerform", "onBlow", "onKnockedDown", "doneWhen", "pointer",
					"pilot"], "7.9: the race's walk first")
			if id == "8.1":
				check_eq(fight, {"hp": 1.0, "speed": 1.2, "routLines": ["YIP! YIP!", "KEEP YOUR SCRAPS!",
					"IT WAS ONLY A DREAM ANYWAY!"], "foes": ["errand81-0", "errand81-1", "errand81-2", "errand81-3"],
					"keepRouted": true}, "8.1: the strays' fight")
				check_eq(fight.keys(), ["hp", "speed", "routLines", "foes", "keepRouted"], "8.1: in the TS's order")
				check_eq(w.get("kit"), "horn", "8.1: the horn")
				check_eq(w["need"], 16.0, "8.1: sixteen scraps of 24")
			if id == "8.4":
				check_eq(fight, {"hp": 1.0, "speed": 1.2, "health": 6.0, "routLines": ["YIP! YIP!", "KEEP YOUR TREATS!",
					"ALL RIGHT! ALL RIGHT!", "NOT WORTH IT!"], "knockedText":
					"UP AGAIN. NO SHIELD ON THE LAWN: BARK BEFORE THEY COME TOO CLOSE.", "foes": ["errand84-0", "errand84-1",
					"errand84-2", "errand84-3", "errand84-4", "errand84-5", "errand84-6"], "keepRouted": true},
					"8.4: the strays' and the cats' fight")
				check_eq(fight.keys(), ["hp", "speed", "health", "routLines", "knockedText", "foes", "keepRouted"],
					"8.4: in the TS's order")
				# The walk's own options first (`...def.walk`): no treats laid besides the errand's.
				check_eq(w.keys()[0], "forage", "8.4: the walk's own option first")
				check_eq(w.get("forage"), false, "8.4: no forage")
				check_eq(w["need"], 27.0, "8.4: 27 treats of 34")
			scene.inserted[1].start(scene)
			check_eq(scene.actors.size(), 0, id + ": the foes gone after the walk")
		scene.inserted.clear()
		ErrandCases.free_scene(scene)
		ran += 1
	check_eq(ran, 13, "2.2, 2.3, 3.2, 3.4, 4.1, 4.3, 5.2, 5.3, 6.1, 6.3, 7.9, 8.1 and 8.4")
	ErrandCases.end(game)


## Godot-only: the TS's throw when a thing has no free tile (its area all wall, or all too near him): the message, and
## the errand's closure inserting nothing.
func test_a_thing_with_no_free_tile_is_an_error() -> void:
	var game: Game = ErrandCases.begin()
	var scene: StoryScene = ErrandCases.scene_on(game, "2.3", "farms", "S")
	var p: Zampano = scene.player
	# Every tile of this area is within START_CLEAR of where he stands.
	var near: Dictionary = {"x": floori(p.gx), "y": floori(p.gy), "w": 1, "h": 1}
	var def: Dictionary = _with(BREAD, {"things": [
		{"sprite": "waterskin", "label": "WATER", "at": ["1"]},
		{"sprite": "loaf", "label": "A LOAF", "count": 2, "area": near},
	]})
	expect_errors(1, func() -> void:
		check_eq(Errand.errand_pickups(scene, def), [], "a failed placement returns no partial list")
		check(str(logged_errors.back()).contains("errand 23: no free tile for A LOAF"), str(logged_errors.back())))
	expect_errors(1, func() -> void:
		check_eq(_walk_of(game, _with(BREAD, {"things": []}), false), null, "an empty errand cannot trap the player"))
	check_eq(Errand.errand_pickups(scene, BREAD).size(), 44, "the next placement is independent")
	ErrandCases.free_scene(scene)
	expect_errors(1, func() -> void: check_eq(_walk_of(game, _with(def, {"foes": [{"who": "knight", "at": _v(20.5, 20.5)}]}), false), null, "nothing inserted"))
	ErrandCases.end(game)


## Godot-only: what the TS's spreads give, key by key: the walk's own options first (`...def.walk`), then the errand's
## keys, `kit` when given, `fight` only with foes; a thing's `effects` and `detail` kept in its pickups, `kind` 'relic'
## by default; `need` at most the pickups' count; the foes' leaving after the walk.
func test_the_walk_it_inserts_is_the_ts_s_def() -> void:
	var game: Game = ErrandCases.begin()
	var on_update: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void: pass
	var def: Dictionary = _with(BREAD, {"need": 99, "kit": "spurs", "walk": {"noRun": true, "onUpdate": on_update},
		"things": [{"sprite": "shard", "label": "A SCRAP", "count": 2, "effects": {"sentiment": 1.0}, "detail": "samiteDetail"}]})
	var scene: RecScene = RecScene.new(game, false)
	ErrandCases.scene_on(game, "2.3", "farms", "S", scene)
	Errand.errand(def).start(scene)
	check_eq(scene.inserted.size(), 2, "the walk, then the foes' leaving")
	var w: Dictionary = (scene.inserted[0] as WalkStep)._def
	check_eq(w.keys(), ["noRun", "onUpdate", "objective", "counter", "pickups", "need", "restartHere", "kit"], "no fight without foes")
	check_eq(w["need"], 2.0, "at most the pickups")
	check(is_same(w["onUpdate"], on_update) or w["onUpdate"] == on_update, "the walk's own hook")
	var p: Dictionary = w["pickups"][0]
	check_eq(p.keys(), ["kind", "label", "sprite", "bob", "effects", "detail", "at"], "a pickup's keys")
	check_eq(p["kind"], "relic")
	check_eq(p["effects"], {"sentiment": 1.0})
	check_eq(p["detail"], "samiteDetail")
	check_eq(scene.inserted[1].kind, "Object", "a call")
	scene.inserted.clear()
	ErrandCases.free_scene(scene)
	# No kit, no walk's options, foes: no `kit` key, `fight` last.
	var plain: Dictionary = _walk_of(game, _with(BREAD, {"foes": [{"who": "knight", "at": _v(20.5, 20.5)}]}), false)
	check_eq(plain.keys(), ["objective", "counter", "pickups", "need", "restartHere", "fight"], "no kit without one")
	# The errand notes itself while a script is built, and makes the call step the TS returns.
	S.begin_recording()
	var token: Step = Errand.errand(BREAD)
	var recs: Array = S.end_recording()
	check_eq(recs.size(), 2)
	check_eq(recs[0].get("h"), "errand", "the note first")
	check_eq(recs[1].get("f"), "call", "then the call")
	check_eq((token as S.Token).t, 0, "its token")
	ErrandCases.end(game)


# --- 7.9, the sacks in the burned quarter (ASHES_SACKS) -----------------------------------------------------------------
# The TS's describe: sceneOn('burnedQuarter') (its map, where he stands: its start, its markers) is a real StoryScene of
# 7.9 on that stage (ErrandCases.scene_on, 'S'); Ch7.ASHES_SACKS, Ch7.ASHES_ERRAND.

## The TS's `clear(a, b)`: walkable under a runner's body all along a straight segment (a step of a tenth, his width
## either side). (A zero leg divides 0 by 0, as the TS's: JS's isWalkable of a NaN tile is false, so is this.)
static func _clear(map: GameMap, a: SvProjection.Vec2, b: SvProjection.Vec2) -> bool:
	var n: float = ceilf(JsMath.hypot(b.x - a.x, b.y - a.y) * 10)
	for k: int in int(n) + 1:
		var x: float = a.x + ((b.x - a.x) * k) / n
		var y: float = a.y + ((b.y - a.y) * k) / n
		for dd: Array in [[0.0, 0.0], [0.3, 0.0], [-0.3, 0.0], [0.0, 0.3], [0.0, -0.3]]:
			var px: float = x + float(dd[0])
			var py: float = y + float(dd[1])
			if is_nan(px) or is_nan(py) or not map.is_walkable(floori(px), floori(py)):
				return false
	return true


## The burned quarter as 7.9 sets it (he stands at its start) and the BFS distances from where he stands.
static func _burned_quarter(game: Game) -> Array:
	var scene: StoryScene = ErrandCases.scene_on(game, "7.9", "burnedQuarter", "S")
	var map: GameMap = scene.world.map
	return [scene, map.bfs(floori(scene.player.gx), floori(scene.player.gy))]


func test_7_9_every_runner_runs_from_a_door_he_can_be_reached_at_down_open_streets_to_the_quay() -> void:
	var game: Game = ErrandCases.begin()
	var bq: Array = _burned_quarter(game)
	var scene: StoryScene = bq[0]
	var reach: PackedInt32Array = bq[1]
	var map: GameMap = scene.world.map
	var rows: PackedStringArray = StoryMaps.STORY_MAPS["burnedQuarter"].rows
	var paths: Array = Ch7.ASHES_SACKS["paths"]
	check(paths.size() >= Config.STORY.SACKS.AT_ONCE + 2, "%d paths" % paths.size())
	# (Godot) What the TS measures of each (errand/sacks): the door's distance from him, the length.
	var want: Array = Fixtures.load("errand/sacks")["paths"]
	check_eq(paths.size(), want.size(), "the TS's paths")
	for k: int in paths.size():
		var path: Array = paths[k]
		check(path.size() >= 2, "path %d" % k)
		var a: SvProjection.Vec2 = path[0]
		var door: int = reach[map.index(floori(a.x), floori(a.y))]
		check(door >= 0, "path %d door" % k)
		for n: int in range(1, path.size()):
			check(_clear(map, path[n - 1], path[n]), "path %d, leg %d" % [k, n])
		var end: SvProjection.Vec2 = path.back()
		check_eq(rows[floori(end.y)][floori(end.x)], "^", "path %d ends on the quay" % k)
		# A long way: time to catch him.
		var length: float = 0.0
		for n: int in range(1, path.size()):
			var p: SvProjection.Vec2 = path[n]
			var q: SvProjection.Vec2 = path[n - 1]
			length += JsMath.hypot(p.x - q.x, p.y - q.y)
		check(length / Config.STORY.SACKS.SPEED > 6, "path %d" % k)
		if k < want.size():
			check_eq(door, int(want[k]["door"]), "path %d: its door's distance, the TS's" % k)
			check_bits(length, float(want[k]["length"]), "path %d: its length, the TS's" % k)
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


func test_7_9_the_pile_and_the_posts_stand_on_open_ground_he_can_reach_their_guards_are_plain_figures() -> void:
	var game: Game = ErrandCases.begin()
	var bq: Array = _burned_quarter(game)
	var scene: StoryScene = bq[0]
	var reach: PackedInt32Array = bq[1]
	var map: GameMap = scene.world.map
	var posts: Array = Ch7.ASHES_SACKS["posts"]
	# (Godot) Where the TS puts each (errand/sacks), and him where the TS's sceneOn does.
	var fx: Dictionary = Fixtures.load("errand/sacks")
	check_eq(ErrandCases.value_text(_v(scene.player.gx, scene.player.gy)), ErrandCases.value_text(fx["player"]),
		"he stands at the stage's start")
	var want: Array = fx["posts"]
	check_eq(posts.size(), want.size(), "the TS's posts")
	for k: int in posts.size():
		var p: Dictionary = posts[k]
		var at: SvProjection.Vec2 = scene.marker(p["at"])
		var label: String = p["label"]
		check(map.is_walkable(floori(at.x), floori(at.y)), label)
		check(reach[map.index(floori(at.x), floori(at.y))] >= 0, label)
		if k < want.size():
			check_eq(ErrandCases.value_text(at), ErrandCases.value_text(_v(float(want[k]["x"]), float(want[k]["y"]))),
				"post %d: its place, the TS's" % k)
			check_eq(reach[map.index(floori(at.x), floori(at.y))], int(want[k]["reach"]), "post %d: its distance" % k)
	check_eq(ErrandCases.value_text(scene.marker(posts[0]["at"])), ErrandCases.value_text(scene.marker("0")), "the pile at '0'")
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


func test_7_9_who_runs_what_they_say_and_watson_once() -> void:
	check((Ch7.ASHES_SACKS["runners"] as Array).size() > 0, "runners")
	check((Ch7.ASHES_SACKS["lines"] as Array).size() > 0, "lines")
	# toMatchObject({ who: 'watson', line: 'OOPS, MAN.' }).
	var special: Variant = Ch7.ASHES_SACKS.get("special")
	check(special is Dictionary, "a special run")
	if special is Dictionary:
		check_eq((special as Dictionary).get("who"), "watson")
		check_eq((special as Dictionary).get("line"), "OOPS, MAN.")
		check(float(special["run"]) < Config.STORY.SACKS.RUNS, str(special["run"]))


func test_7_9_the_errand_beside_it_is_shorter_fewer_things_and_still_spare_ones_for_the_toll() -> void:
	var game: Game = ErrandCases.begin()
	var bq: Array = _burned_quarter(game)
	var scene: StoryScene = bq[0]
	check_eq(Errand.errand_pickups(scene, Ch7.ASHES_ERRAND).size(), 16)
	check_eq(float(Ch7.ASHES_ERRAND["need"]), 12.0)
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


## Godot-only: ASHES_SACKS is ch7.ts's (errand/sacks: every key in the TS's order, every point by its bits, every text).
func test_7_9_ashes_sacks_is_the_ts_s() -> void:
	var want: Dictionary = Fixtures.load("errand/sacks")["def"]
	check_eq(Ch7.ASHES_SACKS.keys(), want.keys(), "its keys in the TS's order")
	for key: String in want:
		check_eq(ErrandCases.value_text(Ch7.ASHES_SACKS.get(key)), ErrandCases.value_text(ErrandCases.def_from(want[key])), key)
