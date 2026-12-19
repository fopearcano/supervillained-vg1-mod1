extends TestCase
## Godot-only (phase 08, step D: level 1 has no TS test of its own; its scripts are compared by test_chapter_scripts and
## its play by the trace, `npm run trace -- --story=1.1`, under the autopilot): level 1's closures
## (godot/src/content/campaign/chapters/ch1.gd: the walk hooks, the pilot hints, the run-time steps) driven as the TS
## dump drives src/content/campaign/chapters/ch1.ts (the fixture `level_1/hooks`, scripts/godot/dump/level_1.dump.ts),
## on the paths the autopilot never takes: the bucket's visor still and walking and two barks under it, the dark
## corner's creaks, the race lost and won, Jack's gate barked open, bumped fourteen times and turned back from, Jack's
## cut-off and the jokes from the lower lane, the bullies barked off near and far (nearest first, a tie kept in order),
## the ball picked up where Gomona dropped it, the yawn.
## Each case: the sub-level's script built once (Ch1.script_1_N: its closures share the script's state), the steps at
## the fixture's `picks` run in a StoryScene over a Game built headless (the dump's view, art bank and seed; a fresh
## campaign; entered by hand), then the dump's ops applied in turn and each record compared: the draws, the popups' and
## the notices' words, the actors (place and behaviour), the bowl, ball and dog bed, the visor, the music's duck,
## Zampanò's place, the running step (a say's text, a walk's objective and goal), the running walk's state, the pilot's
## hint and debug_state() (without `forage`): all exact (the ops set places and times; the hooks add and compare).

const SCRATCH: String = "user://test-storage/ch1-hooks/"
const DT: float = 1.0 / 60.0
## The props the records list.
const PROPS: Array[String] = ["bowl", "ball", "dogBed"]
## The characters level 1 shows.
const CAST: Array[String] = ["zampano", "watson", "confusione", "professor", "jack", "crowdA", "crowdB", "crowdC",
	"bagnaskiz", "sbrimbrulon", "santina", "gomona", "menomale"]

var _bank_was: String = ""


## The TS dump's hooks (`{ onFinished: () => {}, onMenu: () => {} }`).
class Hooks extends StoryHooks:
	pass


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin(bank: String) -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(bank)
	Build.ensure_characters(CAST)
	return Game.new()


func _end(game: Game) -> void:
	game.input.override = null
	game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here.
static func _free_scene(scene: StoryScene) -> void:
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## The running walk (a resumed one's inner step), or null.
static func _walk_of(scene: StoryScene) -> WalkStep:
	var cur: Step = scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return cur as WalkStep if cur is WalkStep else null


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## A number as the fixture holds it (Godot's JSON reads every number as a float).
static func _num(x: Variant) -> Variant:
	return float(x) if x is int or x is float else x


## The record the dump writes after an op (its `record`).
static func _record(game: Game, scene: StoryScene, hint: Variant, with_hint: bool) -> Dictionary:
	var popups: Array = []
	for p: Popups.PopupEntry in scene.popups._live:
		popups.append(_text_of(p.text) if p.text != null else null)
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append(n.words)
	var actors: Array = []
	for a: Actor in scene.actors.values():
		var b: Dictionary = a.behavior
		var to: Variant = b.get("to")
		actors.append([a.label, a.gx, a.gy, b["kind"], [(to as SvProjection.Vec2).x, (to as SvProjection.Vec2).y] if to != null else null,
			_num(b.get("speed")), b.get("run")])
	var props: Array = []
	if scene.world != null:
		for e: Entity in scene.world.entities:
			if e is PropEntity and PROPS.has((e as PropEntity).kind):
				props.append([(e as PropEntity).kind, e.gx, e.gy])
	var step: Variant = null
	var cur: Step = scene.current
	var walk: WalkStep = _walk_of(scene)
	if walk != null:
		var goal: Variant = walk._def.get("goal")
		var reach: Variant = (goal as Dictionary).get("reach") if goal != null else null
		step = [cur.kind, walk._def["objective"], reach if reach == null or reach is String
			else [(reach as SvProjection.Vec2).x, (reach as SvProjection.Vec2).y]]
	elif cur != null:
		var text: Variant = cur.get("_text")
		step = [cur.kind, text if text is String else null]
	var debug: Dictionary = scene.debug_state()
	debug.erase("forage")
	var out: Dictionary = {
		"draws": float(SvRandom.draws),
		"popups": popups,
		"notices": notices,
		"actors": actors,
		"props": props,
		"visor": scene.visor,
		"duck": game.audio._duck,
		"player": [scene.player.gx, scene.player.gy] if scene.world != null else null,
		"step": step,
		"walk": [walk.w.complete, walk.w.data, walk.w.time] if walk != null else null,
		"debug": debug,
	}
	if with_hint:
		out["hint"] = hint
	return out


## Deep equality as the fixture reads: numbers as floats, exactly (any NaN equals any NaN); dictionaries by their keys
## whatever the order; the rest with ==. The path of the first difference, or "".
static func _diff(got: Variant, want: Variant, path: String) -> String:
	if (got is int or got is float) and (want is int or want is float):
		var g: float = float(got)
		var w: float = float(want)
		return "" if g == w or (is_nan(g) and is_nan(w)) else "%s: %s, want %s" % [path, JsNumber.to_str(g), JsNumber.to_str(w)]
	if got is Array and want is Array:
		if (got as Array).size() != (want as Array).size():
			return "%s: %s, want %s" % [path, JSON.stringify(got), JSON.stringify(want)]
		for k: int in (got as Array).size():
			var d: String = _diff(got[k], want[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if got is Dictionary and want is Dictionary:
		var gk: Array = (got as Dictionary).keys()
		var wk: Array = (want as Dictionary).keys()
		gk.sort()
		wk.sort()
		if gk != wk:
			return "%s: keys %s, want %s" % [path, str(gk), str(wk)]
		for k: Variant in wk:
			var d: String = _diff(got[k], want[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


func _case(c: Dictionary, fx: Dictionary) -> void:
	var name_of: String = c["name"]
	var game: Game = _begin(str(fx["bank"]))
	SvRandom.seed(float(fx["seed"]))
	var found: Variant = Chapters.find_sub_level(str(c["sub"]))
	check(found != null, "%s: sub-level %s" % [name_of, c["sub"]])
	if found == null:
		_end(game)
		return
	var sub: CampaignTypes.SubLevelDef = Ch1.CH1.sub_levels[int((found as Dictionary)["index"])]
	var all: Array[Step] = sub.script_fn.call()
	var picked: Array[Step] = []
	for k: Variant in PICKS.get(name_of, c["picks"]):
		picked.append(all[int(k)])
	var mine: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(sub.id, sub.title, sub.happens, sub.source,
		func() -> Array[Step]: return picked)
	var scene: StoryScene = StoryScene.new(game, CampaignRules.new_campaign(), Ch1.CH1, mine, Hooks.new())
	scene.resize(float(fx["w"]), float(fx["h"]))
	scene.enter()
	if str(c["sub"]) == "1.4":
		for who: String in TS_RANGES:
			var r: Dictionary = TS_RANGES[who]
			var b: Dictionary = (scene.actor(who) as Actor).behavior.duplicate()
			b["center"] = SvProjection.Vec2.new(float(r["center"][0]), float(r["center"][1]))
			b["radius"] = float(r["radius"])
			(scene.actor(who) as Actor).set_behavior(b)
	var ops: Array = c["ops"]
	var records: Array = c["records"]
	check_eq(ops.size(), records.size(), "%s: a record per op" % name_of)
	for k: int in ops.size():
		var op: Array = ops[k]
		var walk: WalkStep = _walk_of(scene)
		var hint: Variant = null
		var with_hint: bool = false
		var what: String = str(op[0])
		if walk == null and what in ["time", "action", "hook", "pilot", "complete"]:
			failures.append("%s: op %d %s with no walk running" % [current, k, JSON.stringify(op)])
			break
		match what:
			"update":
				for s: int in int(op[1]):
					scene.update(DT)
			"at":
				scene.player.set_grid_position(float(op[1]), float(op[2]))
			"vel":
				scene.player.vx = float(op[1])
				scene.player.vy = float(op[2])
			"actor":
				scene.actor(str(op[1])).set_grid_position(float(op[2]), float(op[3]))
			"clock":
				scene.time = float(op[1])
			"time":
				walk.w.time = float(op[1])
			"action":
				(walk._def["onAction"] as Callable).call(scene, walk.w)
			"hook":
				(walk._def["onUpdate"] as Callable).call(scene, walk.w, float(op[1]))
			"pilot":
				var h: Variant = (walk._def["pilot"] as Callable).call(scene, walk.w, null)
				with_hint = true
				if h != null:
					var t: SvProjection.Vec2 = (h as Dictionary)["target"]
					hint = [t.x, t.y, (h as Dictionary).get("act"), (h as Dictionary).get("hold")]
			"complete":
				walk.w.complete = true
			_:
				failures.append("%s: unknown op %s" % [current, what])
		var got: Dictionary = _without_additions(_record(game, scene, hint, with_hint))
		var d: String = _diff(got, _renamed(records[k]), "%s op %d %s" % [name_of, k, JSON.stringify(op)])
		if d != "":
			failures.append("%s: %s" % [current, d])
			break
	scene.exit()
	_free_scene(scene)
	_end(game)


func _run(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("level_1/hooks")
	for c: Dictionary in fx["cases"]:
		if c["name"] == name_of:
			_case(c, fx)
			return
	failures.append("%s: no case %s in the fixture" % [current, name_of])


## SV-Bowl prompt 02 rewrote 1.1, 1.2, 1.4 and 1.5 on purpose (dialogue, objectives, cards, a few steps fewer). The fixture is
## the TS's, frozen, and stays as it is; its cases are held to what the TS recorded for everything the rewrite did not mean to
## move (the draws, the actors' places and behaviours, the bowl, ball and bed, the visor, the music's duck, the walks' state,
## the pilot's hints), with the differences made on purpose named here:
## - `PICKS`: the steps the case runs, as indices into the live script (the fixture's `picks` index the TS's);
## - `RENAMED`: the words that changed (an objective, a line a case's step records); applied to the fixture's expectation;
## - `ADDED_DATA`: keys the rewrite adds to a walk's `data` (the in-motion cue of 1.2's dark corner, the banter of 1.4's walk),
##   and `ADDED_POPUPS`: the bubbles those say, left out of the live record before it is compared.
const PICKS: Dictionary = {
	"1.1-bucket": [0, 1, 5, 8], "1.1-slap": [0, 5, 9, 14],
	"1.2-courage": [0, 5], "1.2-race-lost": [0, 11, 12, 13, 14], "1.2-race-won": [0, 11, 12, 13, 14],
	"1.2-gate-bark": [28, 36], "1.2-gate-push": [28, 36],
	"1.4-bullies": [0, 3, 5, 6, 7], "1.4-gomona-first": [0, 3, 5, 6],
	"1.5-bed": [0, 4, 6],
}
const RENAMED: Dictionary = {
	"WALK HOME TO THE IVY GATE. KEEP YOUR HEAD UP": "WALK TO THE IVY GATE. KEEP YOUR HEAD UP.",
	"GO TO THE DARK CORNER. TREMBLE IF YOU MUST. DO NOT STOP, DO NOT CHARGE": "DARK CORNER. WALK WITHOUT STOPPING OR CHARGING.",
	"SECOND ASHORE. STILL ASHORE. THE DOGE WOULD HAVE WAITED FOR YOU.": "SECOND ASHORE. STILL ASHORE.",
	"GET THROUGH THE GARDEN GATES TO THE BOWL. DO NOT TURN BACK": "GET PAST JACK. DO NOT TURN BACK.",
	"BARK GOMONA AND MENOMALE AWAY FROM THE BALL": "BARK GOMONA AND MENOMALE OFF THE BALL.",
	"FIND YOUR DOG BED": "FIND YOUR BED.",
}
## - `TS_RANGES`: 1.4's pair range over more ground now (room to separate round the ball: Gomona's wander radius 0.9 -> 1.3 and
##   centre, Menomale's flail 1.1 -> 1.5); the cases put them back on the TS's ranges after the scene is entered, so what they
##   hold (the ball at her paws, the bark counts, the order, the flight) is compared against the TS record as it was.
const TS_RANGES: Dictionary = {
	"gomona": {"kind": "wander", "center": [16.2, 3.5], "radius": 0.9},
	"menomale": {"kind": "flail", "center": [15.4, 3.8], "radius": 1.1},
}
const ADDED_DATA: Array[String] = ["cued", "asked", "answered"]
const ADDED_POPUPS: Array[String] = ["BEHIND THE ARMCHAIR, SIR KNIGHT.", "AM I BEING MEAN ENOUGH?", "BARELY, MENOMALE."]


## The fixture's expectation with the deliberate renames applied (strings anywhere in it).
static func _renamed(v: Variant) -> Variant:
	if v is String:
		return RENAMED.get(v, v)
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_renamed(x))
		return out
	if v is Dictionary:
		var d: Dictionary = {}
		for k: Variant in v:
			d[k] = _renamed(v[k])
		return d
	return v


## The live record without what the rewrite adds (ADDED_DATA, ADDED_POPUPS).
static func _without_additions(rec: Dictionary) -> Dictionary:
	var popups: Array = []
	for p: Variant in rec["popups"]:
		if not ADDED_POPUPS.has(str(p)):
			popups.append(p)
	rec["popups"] = popups
	var walk: Variant = rec.get("walk")
	if walk is Array:
		var data: Dictionary = (walk as Array)[1]
		for k: String in ADDED_DATA:
			data.erase(k)
	return rec


## Cases of the TS-recorded fixture whose scene was changed on purpose and is held by a test of its own now. The fixture
## is a frozen golden and stays as it is: "1.3-lane" recorded the old 1.3 (the bowl dragged off under a spoken OOPS, MAN.,
## the jokes heard below the lane): its replacement is test_bowl_pilot.gd (SV-Bowl prompt 01; DECISIONS.md, "The bowl
## pilot"), which also holds what the case held of Jack's cut-off and the pilot's way round.
const RETIRED: Array[String] = ["1.3-lane"]


func test_every_case_of_the_fixture_has_its_test() -> void:
	var names: Array = []
	for c: Dictionary in Fixtures.load("level_1/hooks")["cases"]:
		if not RETIRED.has(str(c["name"])):
			names.append(c["name"])
	check_eq(names, ["1.1-bucket", "1.1-slap", "1.2-courage", "1.2-race-lost", "1.2-race-won", "1.2-gate-bark",
		"1.2-gate-push", "1.4-bullies", "1.4-gomona-first", "1.5-bed"])


## 1.1: the bucket slides down while he stands or barks and rides up as he walks; a bark is the bucket's (hushed the
## first time, the echo bucket found once); the notice after 0.6 s, once.
func test_1_1_the_bucket_on_his_head() -> void:
	_run("1.1-bucket")


## 1.1: the paw comes in beside him and slaps the bucket off.
func test_1_1_the_slap() -> void:
	_run("1.1-slap")


## 1.2: the dark corner creaks every CREAK_EVERY seconds.
func test_1_2_the_dark_corner_creaks() -> void:
	_run("1.2-courage")


## 1.2: Confusione reaches the desk first: a smaller lesson, "SECOND ASHORE".
func test_1_2_the_race_lost() -> void:
	_run("1.2-race-lost")


## 1.2: he reaches it first: the whole lesson, "ASHORE FIRST".
func test_1_2_the_race_won() -> void:
	_run("1.2-race-won")


## 1.2: the pilot's hint at Jack's gate; barks out of reach are only barks; three within reach: the echoes, the heads at
## the fences, the window's creak, the walk over.
func test_1_2_jack_barked_out_of_the_gate() -> void:
	_run("1.2-gate-bark")


## 1.2: walking away from the gate (told once); pushing into it from either side, a NOPE a bump (none too soon after
## another), the notices at the 3rd and 8th, through at the 14th.
func test_1_2_jack_pushed_and_turned_back_from() -> void:
	_run("1.2-gate-push")


## 1.4: the ball at Gomona's paws; the told notice; barks out of reach; nearest first (a tie in the list's order);
## Menomale panics at one bark, Gomona at three; the ball picked up where she dropped it, then taken.
func test_1_4_the_bullies_barked_off() -> void:
	_run("1.4-bullies")


## 1.4: Gomona first, Menomale out of reach, then him.
func test_1_4_gomona_first() -> void:
	_run("1.4-gomona-first")


## 1.5: a yawn after 1.2 s on the way, once; the ball put in the bed.
func test_1_5_the_yawn_and_the_bed() -> void:
	_run("1.5-bed")
