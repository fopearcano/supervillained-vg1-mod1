extends TestCase
## Godot-only (phase 10: levels 2 and 3 have no TS test of their own; their scripts are compared by
## test_chapter_scripts, their errands by test_errand and their play by the traces, `npm run trace --
## --story=2.1`, under the autopilot): levels 2 and 3's closures (godot/src/content/campaign/chapters/ch2.gd and
## ch3.gd: the walk hooks, the pilot hints, the lulls' `onGood`, the followed leaders' `onReach` and `onUpdate`, the band
## spot's `at`, `thing` and `play`, the run-time steps) driven as the TS dump drives src/content/campaign/chapters/ch2.ts
## and ch3.ts (the fixture `levels_2_3/hooks`, scripts/godot/dump/levels_2_3.dump.ts; test_ch1_hooks.gd is the model):
## the great helm still, walking and under a bark, the voice behind a door; the vow drowned, too far and heard three
## times; the armour's charge walked and run; Pierre followed to the road south; Pierre followed through Venice under
## the bell; the pulley squeaked; the island's calls and the lords' plate; the weeping heard once, then by the whole
## church; the council overheard from too far and from close.
## Each case: the sub-level's script built once (Ch2.script_2_N / Ch3.script_3_N: its closures share the script's
## state), the steps at the fixture's `picks` run in a StoryScene over a Game built headless (the dump's view, art bank
## and seed; a fresh campaign; entered by hand), then the dump's ops applied in turn (its `until` and `leadAll` written
## out as the `hooks` and `lead` ops they took) and each record compared: the draws, the popups' and the notices'
## words, the actors (place, behaviour key by key, facing, emote, sight), the band's things, the head gear, the visor,
## the music's duck, the HUD's mode, Zampanò (place, facing, state, speed factor, skin), the running step, the running
## walk's state, the pilot's hint, onPerform's answer and debug_state() (without `forage`): all exact.

const SCRATCH: String = "user://test-storage/ch2-ch3-hooks/"
const DT: float = 1.0 / 60.0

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


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here, its world's root too.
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


## A behaviour's value as the dump writes it: a point [x, y], a list of them, an entity by name ("player": Zampanò).
static func _value_of(scene: StoryScene, v: Variant) -> Variant:
	if v is int or v is float:
		return float(v)
	if v is SvProjection.Vec2:
		return [(v as SvProjection.Vec2).x, (v as SvProjection.Vec2).y]
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_value_of(scene, x))
		return out
	if v is Dictionary:
		var o: Dictionary = {}
		for k: Variant in v:
			o[k] = _value_of(scene, (v as Dictionary)[k])
		return o
	if v is Object:
		if v == scene.player:
			return "player"
		if v is Actor:
			return (v as Actor).label
	return v


## The record the dump writes after an op (its `record`).
static func _record(game: Game, scene: StoryScene, extra: Dictionary) -> Dictionary:
	var popups: Array = []
	for p: Popups.PopupEntry in scene.popups._live:
		popups.append(_text_of(p.text) if p.text != null else null)
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append(n.words)
	var actors: Array = []
	for a: Actor in scene.actors.values():
		var b: Dictionary = {}
		for k: Variant in a.behavior:
			b[k] = _value_of(scene, a.behavior[k])
		actors.append([a.label, a.gx, a.gy, b, [a.facing.x, a.facing.y], [a._emote_anim, a._emote_left],
			[a.sight.sight_range, a.sight.half_angle] if a.sight != null else null])
	var things: Array = []
	var gear: Array = []
	if scene.world != null:
		for e: Entity in scene.world.entities:
			if e is BandThing:
				var t: BandThing = e
				things.append([t.kind, t.gx, t.gy, t.cue, t._struck])
			elif e is HeadGear:
				gear.append([(e as HeadGear).kind, (e as HeadGear)._mode])
	var mode: StoryHud.Mode = scene.hud._mode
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
	var p: Zampano = scene.player if scene.world != null else null
	var out: Dictionary = {
		"draws": float(SvRandom.draws),
		"popups": popups,
		"notices": notices,
		"actors": actors,
		"things": things,
		"gear": [scene.visor_style, gear],
		"visor": scene.visor,
		"duck": game.audio._duck,
		"hud": [mode.label, mode.value, mode.color] if mode != null else null,
		"player": [p.gx, p.gy, p.facing, p.state, p.speed_mul, p.animator.key] if p != null else null,
		"step": step,
		"walk": [walk.w.complete, walk.w.data, walk.w.time] if walk != null else null,
		"debug": debug,
	}
	out.merge(extra, true)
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
	var chapter: CampaignTypes.ChapterDef = Ch2.CH2 if str(c["sub"]).begins_with("2.") else Ch3.CH3
	var sub: CampaignTypes.SubLevelDef = null
	for s: CampaignTypes.SubLevelDef in chapter.sub_levels:
		if s.id == str(c["sub"]):
			sub = s
	check(sub != null, "%s: sub-level %s" % [name_of, c["sub"]])
	if sub == null:
		_end(game)
		return
	var all: Array[Step] = sub.script_fn.call()
	var picked: Array[Step] = []
	for k: Variant in PICKS.get(name_of, c["picks"]):
		picked.append(all[int(k)])
	var mine: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(sub.id, sub.title, sub.happens, sub.source,
		func() -> Array[Step]: return picked)
	var scene: StoryScene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, mine, Hooks.new())
	scene.resize(float(fx["w"]), float(fx["h"]))
	scene.enter()
	var ops: Array = c["ops"]
	var records: Array = c["records"]
	check_eq(ops.size(), records.size(), "%s: a record per op" % name_of)
	for k: int in ops.size():
		var op: Array = ops[k]
		var walk: WalkStep = _walk_of(scene)
		var extra: Dictionary = {}
		var what: String = str(op[0])
		if walk == null and what in ["time", "action", "hook", "hooks", "pilot", "complete", "perform"]:
			failures.append("%s: op %d %s with no walk running" % [current, k, JSON.stringify(op)])
			break
		match what:
			"update":
				for s: int in int(op[1]):
					scene.update(DT)
			"at":
				scene.player.set_grid_position(float(op[1]), float(op[2]))
			"mark":
				var m: SvProjection.Vec2 = scene.marker(str(op[1]))
				scene.player.set_grid_position(m.x + float(op[2]), m.y + float(op[3]))
			"vel":
				scene.player.vx = float(op[1])
				scene.player.vy = float(op[2])
			"run":
				scene.player.running = float(op[1]) == 1.0
			"actor":
				scene.actor(str(op[1])).set_grid_position(float(op[2]), float(op[3]))
			"time":
				walk.w.time = float(op[1])
			"action":
				(walk._def["onAction"] as Callable).call(scene, walk.w)
			"hook":
				(walk._def["onUpdate"] as Callable).call(scene, walk.w, float(op[1]))
			"hooks":
				for s: int in int(op[1]):
					(walk._def["onUpdate"] as Callable).call(scene, walk.w, float(op[2]))
			"pilot":
				var h: Variant = (walk._def["pilot"] as Callable).call(scene, walk.w, null)
				var hint: Variant = null
				if h != null:
					var t: SvProjection.Vec2 = (h as Dictionary)["target"]
					hint = [t.x, t.y, (h as Dictionary).get("act"), (h as Dictionary).get("hold")]
				extra["hint"] = hint
			"perform":
				extra["performed"] = (walk._def["onPerform"] as Callable).call(scene, walk.w, str(op[1]))
			"complete":
				walk.w.complete = true
			"lead":
				for s: int in int(op[1]):
					var a: Actor = scene.actor(str(op[2]))
					scene.player.set_grid_position(a.gx, a.gy)
					scene.update(DT)
			_:
				failures.append("%s: unknown op %s" % [current, what])
		var got: Dictionary = _without_additions(_record(game, scene, extra))
		var d: String = _diff(got, _expected(records[k]), "%s op %d %s" % [name_of, k, JSON.stringify(op)])
		if d != "":
			failures.append("%s: %s" % [current, d])
			break
	scene.exit()
	_free_scene(scene)
	_end(game)


## SV-Bowl prompt 03 rewrote 2.1, 2.2 and 2.3 on purpose (dialogue, objectives, cards, a few steps fewer; 2.1's helm and gate). The
## fixture is the TS's, frozen, and stays as it is; the cases of 2.2 and 2.3 are held to what the TS recorded for everything the
## rewrite did not mean to move (the draws, the actors' places and behaviours, the crowd's turning, the visor and gear, the walks'
## state, the pilot's hints), with the differences made on purpose named here:
## - `PICKS`: the steps the case runs, as indices into the live script (the fixture's `picks` index the TS's);
## - `RENAMED`: the words that changed (an objective, a line a case's step records); applied to the fixture's expectation;
## - `ADDED_NOTICES`: the notices the rewrite adds (the third vow's A VOW., the counts' line), left out of the live record.
const PICKS: Dictionary = {
	"2.2-vow": [0, 3, 4, 5, 7, 9, 14],
	"2.3-armour": [0, 3, 6, 14, 15, 18, 22, 26, 27],
	# SV-Bowl prompt 04 (3.1 to 3.4): the steps of the live scripts that the TS's picks were.
	"3.1-pulley": [0, 2, 5],
	"3.2-island": [0, 7, 12, 15, 17],
	"3.4-council": [0, 2, 5, 9, 10, 13, 17],
}
const RENAMED: Dictionary = {
	"SHOUT YOUR VOW IN THE PAUSES BETWEEN HIS PHRASES": "SHOUT YOUR VOW IN THE PAUSES.",
	"PICK UP THE ALMS BEFORE THE CUTPURSES DO": "GET THE ALMS TO THE BOX BEFORE THE CUTPURSES DO.",
	"BARK JACK AND HIS LADS OFF THE ROAD": "BARK JACK AND HIS LADS OFF THE ROAD.",
	"TRY OUT THE CHARGE: RUN DOWN THE ROAD": "CHARGE! RUN DOWN THE ROAD.",
	"FALL IN BEHIND PIERRE. TO VENICE": "FOLLOW PIERRE TO VENICE.",
	"BRING BREAD AND WATER FOR PIERRE'S MEN": "BREAD FROM FARMS. WATER FROM THE STREAM.",
	"PICK UP THE SWORD, THE SHIELD AND THE BELT": "GET THE SWORD, BELT AND SHIELD.",
	"WALK THROUGH VENICE BEHIND PIERRE": "FOLLOW PIERRE.",
	"LOOK AT THE SHIPS": "LOOK AT THE SHIPS.",
	"COUNT THE EMPTY BERTHS": "COUNT THE EMPTY BERTHS.",
	"ROUND ONE: THE PILGRIMS PAY THEIR FARES": "TAKE THE BOWL ROUND SIX TENTS.",
	"SHOW THE MARSHAL THE BOWL": "SHOW THE MARSHAL THE BOWL.",
	"ROUND TWO: THE GREAT LORDS GIVE UP THEIR PLATE": "TAKE THE GREAT LORDS' PLATE.",
	"HAND THE BOWL TO THE MARSHAL": "HAND THE BOWL TO THE MARSHAL.",
	"TAKE HIS PLACE AT THE FRONT OF THE ENVOYS": "TAKE THE MARSHAL'S PLACE AT THE FRONT.",
	"KNEEL. WAIT UNTIL THE CHURCH FALLS QUIET, THEN WEEP": "KNEEL. WEEP WHEN THE CHURCH FALLS QUIET.",
	"BRING THE BOATS' FOOD FOR PIERRE'S MEN": "BRING THE BOATS' FOOD TO THE TENTS.",
	"FOLLOW THE BREAD SELLER TO THE COUNCIL AWNING": "FOLLOW THE BREAD SELLER. STAY HIDDEN.",
	"OVERHEAR THE COUNCIL (STAY CLOSE)": "STAY CLOSE TO HEAR THE COUNCIL.",
	"BACK TO THE GANGPLANK": "BACK TO THE GANGPLANK.",
}
const ADDED_NOTICES: Array[String] = ["A VOW. HE HAS SAID IT ALOUD.", "THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS.",
	"AGAIN. THE GREAT LORDS THIS TIME. TAKE THEIR PLATE.", "HIS BOATMEN UNLOAD IT ANYWAY. GET IT TO OUR TENTS."]
## 3.3's notice for the first Venetian's reaction is gone (the sob says it): taken out of the fixture's expectation.
const RETIRED_NOTICES: Array[String] = ["THE FIRST VENETIAN IS MOVED. HIS NEIGHBOUR LOOKS AT HIM"]
const ADDED_POPUPS: Array[String] = []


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


## The live record without what the rewrite adds (ADDED_NOTICES).
static func _without_additions(rec: Dictionary) -> Dictionary:
	var notices: Array = []
	for n: Variant in rec["notices"]:
		if not ADDED_NOTICES.has(str(n)):
			notices.append(n)
	rec["notices"] = notices
	var popups: Array = []
	for n: Variant in rec["popups"]:
		if not ADDED_POPUPS.has(str(n)):
			popups.append(n)
	rec["popups"] = popups
	return rec


## The fixture's expectation: the renames applied and the retired notices left out.
static func _expected(rec: Dictionary) -> Dictionary:
	var out: Dictionary = _renamed(rec)
	var notices: Array = []
	for n: Variant in out["notices"]:
		if not RETIRED_NOTICES.has(str(n)):
			notices.append(n)
	out["notices"] = notices
	return out


## Cases of the TS-recorded fixture whose scene was changed on purpose and is held by a test of its own now. The fixture is a
## frozen golden and stays as it is: "2.1-helmet" recorded the old 2.1 (the helm up at the start, the voice behind a door every
## 3.2 s as one long popup, no gate that moves): its replacement is test_vow_and_armour.gd (SV-Bowl prompt 03; DECISIONS.md, "The
## vow and the armour"), which holds what the case held of the helm's slipping and rising and the bark's JERUSALEM!.
##
## "3.1-venice" (SV-Bowl prompt 04) recorded the TS's walk behind Pierre: the bell's CLONG. over the player every BELL_EVERY, his three
## lines. The bell now rings the moment the campanile is first in the view and its caption stands over the tower, and the treats the
## scene reserves for the quay change what the player eats and so when Pierre waits: the case's clock and Pierre's places cannot hold.
## Its replacement is test_venice_debt.gd (the bell, its source in the view on three screen shapes, Pierre's lines at the campo, the
## Piazzetta and the Molo, the opt-in arcs).
const RETIRED: Array[String] = ["2.1-helmet", "3.1-venice"]


func _run(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("levels_2_3/hooks")
	for c: Dictionary in fx["cases"]:
		if c["name"] == name_of:
			_case(c, fx)
			return
	failures.append("%s: no case %s in the fixture" % [current, name_of])


func test_every_case_of_the_fixture_has_its_test() -> void:
	var names: Array = []
	for c: Dictionary in Fixtures.load("levels_2_3/hooks")["cases"]:
		if not RETIRED.has(str(c["name"])):
			names.append(c["name"])
	check_eq(names, ["2.2-vow", "2.3-armour", "3.1-pulley", "3.2-island", "3.3-weeping", "3.4-council"])


## 2.2: the field, Fulk and the crowd; a vow too far, then drowned, then heard in three lulls (once a lull), the crowd
## turning two at a time; the vow's effects, the counts, the clerk, the marshal, the tourney field.
func test_2_2_the_vow() -> void:
	_run("2.2-vow")


## 2.3: the road, Confusione following, Jack's lads come and gone; the armour slows a walk, not a run; at the charge's
## end Pierre beside him, the squires come and gone; Pierre followed down the road (his two lines, not the empty
## third), then the farms.
func test_2_3_the_armour_and_the_road() -> void:
	_run("2.3-armour")


## 3.1: the pulley on the pier: nothing far off or for a LOOK, the hint once near it, played by the scene's press and by
## a bark (its EE-YIK!, the strike, the instrument found), LOOK's OOOH., the ships looked at.
func test_3_1_the_pulley_and_the_ships() -> void:
	_run("3.1-pulley")


## 3.2: the landing and the marshal, San Nicolo's precinct, the landing again with Pierre; the lords' plate, each
## tent's label; the bowl handed over at S.
func test_3_2_the_island_and_the_lords() -> void:
	_run("3.2-island")


## 3.3: Saint Mark's; a sob drowned, then heard: the first Venetian moved, his sobs spreading (a draw each, every half
## second), then the whole church; too far.
func test_3_3_the_weeping() -> void:
	_run("3.3-weeping")


## 3.4: the landing, the market, the seller and the guard's beat with his sight, the council; the pilot's hold; the
## council overheard from too far and from close (a draw a step, the whispers by the time listened), done at five
## seconds; Saint Mark's with the Doge and the crowd.
func test_3_4_the_council() -> void:
	_run("3.4-council")
