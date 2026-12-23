extends TestCase
## Godot-only (phase 12: levels 5 and 6 have no TS test of their own; their scripts are compared by
## test_chapter_scripts, their errands by test_errand, their games by the word and action game tests and their play by
## the traces, `npm run trace -- --story=5.1`, under the autopilot): levels 5 and 6's closures
## (godot/src/content/campaign/chapters/ch5.gd and ch6.gd: the run-time steps, the walk hooks and pilot hints, the band
## spot of 5.5, 6.2's trail) driven as the TS dump drives src/content/campaign/chapters/ch5.ts and ch6.ts (the fixture
## `levels_5_6/hooks`, scripts/godot/dump/levels_5_6.dump.ts; test_ch4_hooks.gd and test_ch2_ch3_hooks.gd are the
## models): 5.1's marshal moved; 5.2's steady walk (the gauge, a wobble exactly at 0.3, one under it on both axes and one
## over it, one warning, the walk ended standing still), the cloth porter's line (at once, exactly at 0, then followed to the pile), the walls; 5.3's
## brawl lines (a Math.random draw each, exactly at 0), the brawl spilling into his street, the fight, the next
## morning; 5.4's notice and the envoy's line for each tone and for none (the TS's `?? 'mixed'`), the notice in its
## delay; 5.5's board, the chalk's pilot hint (far, exactly 1.2 away, closer) and CHALK (too far, exactly at 1.5), the stub's band walk (SCENE, LOOK,
## BARK, near and far); 6.1's camp, the dice (Aleaume walks off) and the half loaf shared (its cost); 6.2's trail (each
## pickup spawning the next, none after the fourth); 6.3's prince, Pierre followed, the leaders kneeling and Corfu. And
## levels 5 and 6's `mini()` steps: the game each factory makes and what each result earns (the fixture
## `levels_5_6/games`).
## Each case: the sub-level's script built once (Ch5.script_5_N, Ch6.script_6_N: their closures share the script's `sc`),
## the steps at the fixture's `picks` run in a StoryScene over a Game built headless (the dump's view, art bank and seed;
## a fresh campaign; entered by hand), then the dump's ops applied in turn and each record compared: the draws, the
## popups' words, the notices (words, life and colour), the actors (place, behaviour key by key, facing, emote, sight), the
## band's things (place, height, cue, struck, lowered, mirrored), the objects a script put on the stage (kind, variant,
## place), the scene's says (text, place, colour) and the sounds asked for since the last record, the head gear, the
## visor, the music's duck, the HUD's mode, Zampanò (place, facing, state, speed factor, skin), the running step, the
## running walk's state and live pickups (label, text, place), the pilot's hint, onPerform's answer and debug_state()
## (without `forage`): all exact. The dump writes a key's value only where it changed since the case's previous record
## ("=" where it did not; `draws` always): the test writes its own records the same way and compares those.

const SCRATCH: String = "user://test-storage/ch5-6-hooks/"
const DT: float = 1.0 / 60.0
## What a record's key holds where its value has not changed since the case's previous record (the dump's).
const SAME: String = "="

var _bank_was: String = ""


## The TS dump's hooks (`{ onFinished: () => {}, onMenu: () => {} }`).
class Hooks extends StoryHooks:
	pass


## The AudioEngine with its `play` calls written down (the dump wraps `game.audio.play` the same way).
class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


## A scene whose says are written down (the dump wraps `scene.say`): [text, x, y, colour].
class LogScene extends StoryScene:
	var says: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		says.append([text, at.x, at.y, color])
		super.say(text, at, color)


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


## The variant a prop's sprite shows (its texture is the registry's `<kind>_<v>`), or -1.
static func _variant_of(e: PropEntity) -> float:
	var n: int = Manifest.SPRITES[e.kind].variants
	for v: int in n:
		var t: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(e.kind, v))
		if t.texture == e.sprite.texture:
			return float(v)
	return -1.0


## The record the dump writes after an op (its `record`), every value written.
static func _record(game: Game, scene: LogScene, sounds: SoundLog, extra: Dictionary) -> Dictionary:
	var popups: Array = []
	for p: Popups.PopupEntry in scene.popups._live:
		popups.append(_text_of(p.text) if p.text != null else null)
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append([n.words, n.life, n.color])
	var actors: Array = []
	for a: Actor in scene.actors.values():
		var b: Dictionary = {}
		for k: Variant in a.behavior:
			b[k] = _value_of(scene, a.behavior[k])
		actors.append([a.label, a.gx, a.gy, b, [a.facing.x, a.facing.y], [a._emote_anim, a._emote_left],
			[a.sight.sight_range, a.sight.half_angle] if a.sight != null else null])
	var things: Array = []
	var props: Array = []
	var gear: Array = []
	if scene.world != null:
		for e: Entity in scene.world.entities:
			if e is BandThing:
				var t: BandThing = e
				things.append([t.kind, t.gx, t.gy, t.z, t.cue, t._struck, t.lowered, t.mirrored])
			elif e is PropEntity and (e as PropEntity).map_prop == null:
				var pe: PropEntity = e
				props.append([pe.kind, _variant_of(pe), pe.gx, pe.gy])
			elif e is HeadGear:
				gear.append([(e as HeadGear).kind, (e as HeadGear)._mode])
	var mode: StoryHud.Mode = scene.hud._mode
	var step: Variant = null
	var cur: Step = scene.current
	var walk: WalkStep = _walk_of(scene)
	var pickups: Variant = null
	if walk != null:
		var goal: Variant = walk._def.get("goal")
		var reach: Variant = (goal as Dictionary).get("reach") if goal != null else null
		step = [cur.kind, walk._def["objective"], reach if reach == null or reach is String
			else [(reach as SvProjection.Vec2).x, (reach as SvProjection.Vec2).y]]
		var live: Array = []
		for e: WalkStep.PickupEntity in walk._pickups:
			live.append([e.def.get("label"), e.def.get("text"), e.gx, e.gy])
		pickups = live
	elif cur != null:
		var text: Variant = cur.get("_text")
		step = [cur.kind, text if text is String else null]
	var debug: Dictionary = scene.debug_state()
	debug.erase("forage")
	var p: Zampano = scene.player if scene.world != null else null
	var says: Array = scene.says.duplicate()
	scene.says.clear()
	var played: Array = []
	for n: String in sounds.played:
		played.append(n)
	sounds.played.clear()
	var out: Dictionary = {
		"draws": float(SvRandom.draws),
		"popups": popups,
		"notices": notices,
		"actors": actors,
		"things": things,
		"props": props,
		"says": says,
		"sounds": played,
		"gear": [scene.visor_style, gear],
		"visor": scene.visor,
		"duck": game.audio._duck,
		"hud": [mode.label, mode.value, mode.color] if mode != null else null,
		"player": [p.gx, p.gy, p.facing, p.state, p.speed_mul, p.animator.key] if p != null else null,
		"step": step,
		"walk": [walk.w.complete, walk.w.data, walk.w.time] if walk != null else null,
		"pickups": pickups,
		"debug": debug,
	}
	out.merge(extra, true)
	return out


## The record as the dump writes it: a key whose value is the same as the case's previous record's (`last`, every key
## written so far) is "=", `draws` always written; `last` takes the new values.
static func _changes(full: Dictionary, last: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in full:
		out[k] = SAME if str(k) != "draws" and last.has(k) and _same(full[k], last[k]) else full[k]
		last[k] = full[k]
	return out


## `_diff`'s equality, with no message written (a value that changed is no failure here).
static func _same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b) or (is_nan(float(a)) and is_nan(float(b)))
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for k: int in (a as Array).size():
			if not _same(a[k], b[k]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k: Variant in a:
			if not (b as Dictionary).has(k) or not _same(a[k], b[k]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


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


## SV-Bowl prompt 06 rewrote 5.1 to 5.5 on purpose (cards and lines cut, objectives shortened, the marshal walks into earshot, the
## spent-bolt order a notice, the stub moved off the board's doorstep). The fixture is the TS's, frozen, and stays as it is; the
## cases are held to what the TS recorded for everything the rewrite did not mean to move, with the differences named:
## - `PICKS`: the steps a case runs, as indices into the live script (the fixture's `picks` index the TS's);
## - `RENAMED`: the words that changed (objectives, the abbot's claim, the envoy's three answers); applied to the expectation;
## - `ADDED_NOTICES`: the order a notice carries (5.2's field), left out of the live record;
## - `STUB_MOVED`: where the last chalk lies now (10.4, 7.2 in the TS), applied to the expectation;
## - `STOP_AT`: "5.5-chalk" runs the board and the chalk (ops 0 to 14) and stops where the TS's player stands at the board and the hint
##   of the stub shows (op 15): the stub no longer lies on the board's doorstep, so that hint and the ops that stand beside the stub's old
##   place are retired for test_zara.gd (the press beside the stub, the walk past it);
##   "6.3-follow" (the owner's "Rework 6.3") holds the stage and the walk's first steps: Pierre goes another way now (test_winter.gd);
## - `RETIRED`: "5.1-marshal" recorded the marshal set down beside the group at once; he now walks over while the answer is
##   carried (test_zara.gd holds that walk).
## SV-Bowl prompt 07 rewrote 6.1 to 6.3 on purpose (cards and lines cut, Pierre's order a notice, the half loaf over his head, the first
## rumour at the cook's feet, the council tent's clue heard, the question that names the prince and his father, the kneeling card, the
## load order the objective); the same tables hold what still can be held to the TS's recording: `PICKS` (6.3's stage change is step 13 of
## the live script), `RENAMED` (the objectives of 6.2 and 6.3), `ADDED_NOTICES` (Pierre's order), and `RETIRED`: "6.1-dice" and "6.1-share"
## (the half loaf is put down in each answer, the dice's cut line is a wait, the shared bread's lines are shorter), "6.2-trail" (its first
## rumour is at the cook's feet, a step from the start, and the council tent's card is heard): test_winter.gd holds all three.
const PICKS: Dictionary = {
	"6.3-follow": [0, 4, 6, 7, 13],
	"5.2-walls": [10],
	"5.3-brawl": [0, 1, 2, 4, 6, 8],
	"5.5-chalk": [0, 5, 6, 8, 9],
}
const RENAMED: Dictionary = {
	"STEADY THE LADDER: STAND STILL": "HOLD THE LADDER. STAND STILL.",
	"KEEP THE BOLT OF CLOTH IN VIEW, FROM THE HOUSE TO THE PILE": "FOLLOW THE RED CLOTH FROM THE HOUSE TO THE COMMON PILE.",
	"HEAR THE ABBOT, THE MARSHAL AND THE VENETIAN": "HEAR THE ABBOT, MARSHAL AND VENETIAN.",
	"GET BACK TO YOUR QUARTERS THROUGH THE BRAWL": "GET HOME THROUGH THE BRAWL. SWORD HITS COST GRACE.",
	"\"YOU WERE FORBIDDEN. YOU OWE THE POPE AN APOLOGY, AND THE PEOPLE OF THIS CITY MORE.\"": "\"YOU OWE THE POPE AN APOLOGY. YOU OWE THIS CITY MORE.\"",
	"THE BARONS WINCED AT EVERY WORD. ROME WILL KNOW WHAT WE DID, AND WHY.": "THE BARONS WINCED AT EVERY WORD.",
	"THE BARONS NODDED AT HALF OF IT. ROME WILL READ ALL OF IT.": "THE BARONS NODDED AT HALF. ROME WILL READ IT ALL.",
	"THE BARONS NODDED AT EVERY WORD. IN THIS LETTER, NOBODY DID ANYTHING.": "THE BARONS NODDED. NOBODY DID ANYTHING.",
	"LOOK AT THE CHALK STUB, OR GO ON TO THE CAMP": "LOOK AT THE STUB OR RETURN TO CAMP.",
	"CHALK THE UNPAID BALANCE ON THE ACCOUNT BOARD": "CHALK THE DEBT ON THE BOARD.",
	"FOLLOW PIERRE TO THE CAMP OF THOSE WHO WANT TO STAY": "FOLLOW PIERRE TO THE DISSENTERS' CAMP.",
}
const ADDED_NOTICES: Array[String] = ["FETCH THE SPENT BOLTS. WE CANNOT AFFORD NEW ONES.", "BRING IT IN BEFORE DARK. IT IS DARK EARLY NOW."]
const STUB_MOVED: Dictionary = {"was": [10.4, 7.2], "now": [5.2, 11.8]}
const STOP_AT: Dictionary = {"5.5-chalk": 15, "6.3-follow": 2}
const RETIRED: Array[String] = ["5.1-marshal", "6.1-dice", "6.1-share", "6.2-trail"]


## The expectation with the changed words in place and the last chalk where it lies now.
static func _expected(v: Variant) -> Variant:
	if v is String:
		return RENAMED.get(v, v)
	if v is Array:
		var a: Array = v
		var out: Array = []
		var k: int = 0
		while k < a.size():
			if k + 1 < a.size() and typeof(a[k]) == TYPE_FLOAT and typeof(a[k + 1]) == TYPE_FLOAT:
				if a[k] == STUB_MOVED["was"][0] and a[k + 1] == STUB_MOVED["was"][1]:
					out.append(float(STUB_MOVED["now"][0]))
					out.append(float(STUB_MOVED["now"][1]))
					k += 2
					continue
			out.append(_expected(a[k]))
			k += 1
		return out
	if v is Dictionary:
		var d: Dictionary = {}
		for key: Variant in v:
			d[key] = _expected(v[key])
		return d
	return v


## The live record without what the rewrite adds (ADDED_NOTICES).
static func _without_additions(rec: Dictionary) -> Dictionary:
	var notices: Array = []
	for n: Variant in rec["notices"]:
		if not ADDED_NOTICES.has(str((n as Array)[0])):
			notices.append(n)
	rec["notices"] = notices
	return rec


## The ported chapter of a sub-level id (5.x: Ch5, 6.x: Ch6).
static func _chapter_of(id: String) -> CampaignTypes.ChapterDef:
	return Ch5.CH5 if id.begins_with("5.") else Ch6.CH6


func _case(c: Dictionary, fx: Dictionary) -> void:
	var name_of: String = c["name"]
	if RETIRED.has(name_of):
		return
	var game: Game = _begin(str(fx["bank"]))
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	SvRandom.seed(float(fx["seed"]))
	var chapter: CampaignTypes.ChapterDef = _chapter_of(str(c["sub"]))
	var sub: CampaignTypes.SubLevelDef = null
	for s: CampaignTypes.SubLevelDef in chapter.sub_levels:
		if s.id == str(c["sub"]):
			sub = s
	check(sub != null, "%s: sub-level %s" % [name_of, c["sub"]])
	if sub == null:
		game.audio = audio_was
		sounds.free()
		_end(game)
		return
	var all: Array[Step] = sub.script_fn.call()
	var picked: Array[Step] = []
	for k: Variant in PICKS.get(name_of, c["picks"]):
		picked.append(all[int(k)])
	var mine: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(sub.id, sub.title, sub.happens, sub.source,
		func() -> Array[Step]: return picked)
	var scene: LogScene = LogScene.new(game, CampaignRules.new_campaign(), chapter, mine, Hooks.new())
	scene.resize(float(fx["w"]), float(fx["h"]))
	scene.enter()
	var ops: Array = c["ops"]
	var records: Array = c["records"]
	check_eq(ops.size(), records.size(), "%s: a record per op" % name_of)
	var last: Dictionary = {}
	for k: int in int(STOP_AT.get(name_of, ops.size())):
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
				if h == null:
					extra["hint"] = null
				else:
					var target: SvProjection.Vec2 = (h as Dictionary)["target"]
					extra["hint"] = [target.x, target.y, (h as Dictionary).get("act"), (h as Dictionary).get("hold")]
			"complete":
				walk.w.complete = true
			"perform":
				extra["performed"] = (walk._def["onPerform"] as Callable).call(scene, walk.w, str(op[1]))
			"skip":
				scene.debug_skip()
			"flag":
				(scene.state["flags"] as Dictionary)[str(op[1])] = str(op[2])
			"force":
				if not scene.current is DialogueSteps.AskStep:
					failures.append("%s: op %d %s with no choice running" % [current, k, JSON.stringify(op)])
					break
				(scene.current as DialogueSteps.AskStep)._forced = int(op[1])
			"lead":
				for s: int in int(op[1]):
					var a: Actor = scene.actor(str(op[2]))
					scene.player.set_grid_position(a.gx, a.gy)
					scene.update(DT)
			_:
				failures.append("%s: unknown op %s" % [current, what])
		var got: Dictionary = _changes(_without_additions(_record(game, scene, sounds, extra)), last)
		var d: String = _diff(got, _expected(records[k]), "%s op %d %s" % [name_of, k, JSON.stringify(op)])
		if d != "":
			failures.append("%s: %s" % [current, d])
			break
	scene.exit()
	_free_scene(scene)
	game.audio = audio_was
	sounds.free()
	_end(game)


func _run(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("levels_5_6/hooks")
	for c: Dictionary in fx["cases"]:
		if c["name"] == name_of:
			_case(c, fx)
			return
	failures.append("%s: no case %s in the fixture" % [current, name_of])


func test_every_case_of_the_fixture_has_its_test() -> void:
	var names: Array = []
	for c: Dictionary in Fixtures.load("levels_5_6/hooks")["cases"]:
		names.append(c["name"])
	check_eq(names, ["5.1-marshal", "5.2-steady", "5.2-cloth", "5.2-walls", "5.3-brawl", "5.4-honest", "5.4-mixed",
		"5.4-excusing", "5.4-unset", "5.5-chalk", "6.1-camp", "6.1-dice", "6.1-share", "6.2-trail", "6.3-follow", "6.3-kneel"])


## The test's own "=": a value the same as before is "=", one that changed is written, `draws` always; a key first met
## is written (the first record of a case writes every value).
func test_a_record_writes_only_what_changed() -> void:
	var last: Dictionary = {}
	check_eq(_changes({"draws": 1.0, "a": [1.0], "b": null}, last), {"draws": 1.0, "a": [1.0], "b": null}, "the first")
	check_eq(_changes({"draws": 1.0, "a": [1.0], "b": 2.0}, last), {"draws": 1.0, "a": SAME, "b": 2.0}, "one changed")
	check_eq(_changes({"draws": 3.0, "a": [2.0], "b": 2.0, "c": false}, last), {"draws": 3.0, "a": [2.0], "b": SAME, "c": false},
		"another, and a key first met")


## 5.1: the marshal moved to 7, facing W (retired, RETIRED above: he walks over now; test_zara.gd holds the walk).
func test_5_1_the_marshal_moves() -> void:
	_run("5.1-marshal")


## 5.2: Pierre on the wall; the steady walk's pilot (hold at the ladder), its gauge (min(1, time / 3)), a wobble exactly at
## 0.3 (none), one of 0.2 on both axes (Math.hypot: 0.28, none) and one over it (the time back to 0, IT WOBBLES once, in
## orange), the gauge full past 3 s, the walk ended standing still.
func test_5_2_steady_the_ladder() -> void:
	_run("5.2-steady")


## 5.2: the porter's line over him at once, then not until his 1.4 s are down to exactly 0; followed to the pile.
func test_5_2_the_bolt_of_cloth() -> void:
	_run("5.2-cloth")


## 5.2: below the walls, Pierre at 1 and Aleaume at 2, facing him.
func test_5_2_below_the_walls() -> void:
	_run("5.2-walls")


## 5.3: Aleaume following, the brawlers flailing; the brawl's lines (a draw each) at once, exactly at 0, every 1.5 s; b3
## and THE BRAWL SPILLS INTO YOUR STREET; the fight; the next morning's streets and Aleaume.
func test_5_3_the_brawl() -> void:
	_run("5.3-brawl")


## 5.4: the letter's notice (after the meters', in its delay, in yellow) and the envoy's line, for each tone and for none
## (mixed).
func test_5_4_an_honest_letter() -> void:
	_run("5.4-honest")


func test_5_4_a_half_honest_letter() -> void:
	_run("5.4-mixed")


func test_5_4_a_letter_of_excuses() -> void:
	_run("5.4-excusing")


func test_5_4_no_tone_written_reads_as_mixed() -> void:
	_run("5.4-unset")


## 5.5: the board (no cue); the chalk's pilot hint (no act exactly 1.2 away: Math.hypot of 0.72 and 0.96), CHALK too far
## and exactly at 1.5; the stub placed, its band walk:
## SCENE far, the hint near, LOOK, SCENE (SKRITCH-KA. over the stub, struck, found; his sniff for 0.6 s), BARK; the camp
## ends the walk.
func test_5_5_the_chalk_and_the_stub() -> void:
	_run("5.5-chalk")


## 6.1: the winter camp and Pierre.
func test_6_1_the_winter_camp() -> void:
	_run("6.1-camp")


## 6.1: the dice: +4 STANDING, Aleaume walks off to 6.
func test_6_1_the_dice() -> void:
	_run("6.1-dice")


## 6.1: the half loaf shared: its cost (-8 SENTIMENT), its effects, the move beside Aleaume.
func test_6_1_the_half_loaf_shared() -> void:
	_run("6.1-share")


## 6.2: each "BONIFACE" picked up spawns the next (the cook, a tent, another, the council tent), none after the fourth.
func test_6_2_the_trail() -> void:
	_run("6.2-trail")


## 6.3: the prince and the marquis; Pierre beside the start, followed to the other camp; the leaders kneel; Corfu.
func test_6_3_pierre_followed() -> void:
	_run("6.3-follow")


## 6.3: the leaders kneeling beside the prince and the marquis, weeping for 1.2 s.
func test_6_3_the_leaders_kneel() -> void:
	_run("6.3-kneel")


## One `mini()` step as the dump writes it: the game its factory makes (none started; its root freed with it) and what
## the step's results earn.
static func _game_record(id: String, k: int, st: MiniGame.MiniGameStep) -> Dictionary:
	var g: MiniGame = st._factory.call()
	var o: Variant = g.get("_o")
	var rewards: Variant = g.get("_rewards")
	return {"sub": id, "k": float(k), "kind": g.kind, "objective": g.objective, "keyObjective": g.key_objective,
		"ending": g.ending.duplicate(), "outro": g.outro, "retry": g.retry, "hidesStage": g.hides_stage,
		"hidesPlayer": g.hides_player, "hushMusic": g.hush_music, "o": o, "rewards": rewards, "options": st.options}


## Every `mini()` step of levels 5 and 6 at its place in the script: the ladders (5.2), the letter (5.4) and the rumour
## (6.2), each game's class, objective, ending, outro, retry, what it hides, the music held, its options and rewards, and
## what each result earns, as the TS's.
func test_levels_5_and_6_s_mini_steps_make_the_ts_games() -> void:
	var want: Array = Fixtures.load("levels_5_6/games")["games"]
	# The rumour sits one step earlier since the cook's second telling is cut (SV-Bowl prompt 07): the fixture's index is the TS's.
	for g: Dictionary in want:
		if str(g["sub"]) == "6.2" and int(g["k"]) == 3:
			g["k"] = 2.0
	var got: Array = []
	for ch: CampaignTypes.ChapterDef in [Ch5.CH5, Ch6.CH6]:
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			var steps: Array[Step] = sub.script_fn.call()
			for k: int in steps.size():
				if steps[k] is MiniGame.MiniGameStep:
					got.append(_game_record(sub.id, k, steps[k] as MiniGame.MiniGameStep))
	var d: String = _diff(got, want, "games")
	check(d == "", d)
	check_eq(got.size(), 3, "the ladders, the letter and the rumour")
