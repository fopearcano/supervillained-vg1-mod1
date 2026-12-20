extends TestCase
## Godot-only (phase 11: level 4 has no TS test of its own; its script is compared by test_chapter_scripts, its errands
## by test_errand, its games by the mini-game tests and its play by the traces, `npm run trace -- --story=4.1`,
## under the autopilot): level 4's closures (godot/src/content/campaign/chapters/ch4.gd: the run-time steps, the band
## spot's `at`, `thing`, `play` and its answer, the band walk's `onUpdate`) driven as the TS dump drives
## src/content/campaign/chapters/ch4.ts (the fixture `level_4/hooks`, scripts/godot/dump/level_4.dump.ts;
## test_ch2_ch3_hooks.gd is the model): the quays and Watson; the trumpet put in the trumpeter's hand, the bell lowered
## within LOWER_RADIUS and turned to the side Zampanò is on, a bark too far, LOOK, a bark heard (the BAH! over the
## trumpet), the bell raised after the walk; the bell's edges (exactly LOWER_RADIUS away; gx - gy equal to his); no
## trumpet (the BAH! over Zampanò); 4.2's horses, the walk, the bowl and its CLONG.; 4.3's deck-to-deck and the marshal.
## The autopilot never barks at the trumpeter: only these cases and the smoke's band group reach the answer. And level
## 4's `mini()` steps: the game each factory makes and what each result earns (the fixture `level_4/games`).
## Each case: the sub-level's script built once (Ch4.script_4_N: its closures share the script's `sc`), the steps at
## the fixture's `picks` run in a StoryScene over a Game built headless (the dump's view, art bank and seed; a fresh
## campaign; entered by hand), then the dump's ops applied in turn and each record compared: the draws, the popups' and
## the notices' words, the actors (place, behaviour key by key, facing, emote, sight), the band's things (place, height,
## cue, struck, lowered, mirrored), the objects a script put on the stage (kind, variant, place), the scene's says (text,
## place, colour) and the sounds asked for since the last record, the head gear, the visor, the music's duck, the HUD's
## mode, Zampanò (place, facing, state, speed factor, skin), the running step, the running walk's state, onPerform's
## answer and debug_state() (without `forage`): all exact.

const SCRATCH: String = "user://test-storage/ch4-hooks/"
const DT: float = 1.0 / 60.0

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


## The record the dump writes after an op (its `record`).
static func _record(game: Game, scene: LogScene, sounds: SoundLog, extra: Dictionary) -> Dictionary:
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
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	SvRandom.seed(float(fx["seed"]))
	var sub: CampaignTypes.SubLevelDef = null
	for s: CampaignTypes.SubLevelDef in Ch4.CH4.sub_levels:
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
	var scene: LogScene = LogScene.new(game, CampaignRules.new_campaign(), Ch4.CH4, mine, Hooks.new())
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
		if walk == null and what in ["hook", "perform"]:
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
			"actor":
				scene.actor(str(op[1])).set_grid_position(float(op[2]), float(op[3]))
			"hook":
				(walk._def["onUpdate"] as Callable).call(scene, walk.w, float(op[1]))
			"perform":
				extra["performed"] = (walk._def["onPerform"] as Callable).call(scene, walk.w, str(op[1]))
			"skip":
				scene.debug_skip()
			_:
				failures.append("%s: unknown op %s" % [current, what])
		var got: Dictionary = _record(game, scene, sounds, extra)
		var d: String = _diff(_without_additions(got), _renamed(records[k]), "%s op %d %s" % [name_of, k, JSON.stringify(op)])
		if d != "":
			failures.append("%s: %s" % [current, d])
			break
	scene.exit()
	_free_scene(scene)
	game.audio = audio_was
	sounds.free()
	_end(game)


## SV-Bowl prompt 05 rewrote 4.1, 4.2 and 4.3 on purpose (cards and lines cut, objectives shortened, Watson's and the marshal's orders said over
## them, the bucket's slide). The fixture is the TS's, frozen, and stays as it is; the cases are held to what the TS recorded for everything the
## rewrite did not mean to move (the draws, the actors, the band's things, the trumpeter's bell, the walks' state), with the differences named:
## - `PICKS`: the steps a case runs, as indices into the live script (the fixture's `picks` index the TS's: four steps fewer in 4.1);
## - `RENAMED`: the words that changed (an objective); applied to the fixture's expectation;
## - `ADDED_POPUPS`: the two orders said over Watson and the marshal as the scene's first step runs (the popup and the say), left out of the live record.
const PICKS: Dictionary = {
	"4.1-trumpet": [3, 4, 8, 9, 10],
	"4.1-bell-edges": [3, 4, 8, 9, 10],
	"4.1-no-trumpet": [3, 8, 9, 10],
}
const RENAMED: Dictionary = {
	"WALK THE LENGTH OF THE DECK": "WALK TO THE BOW.",
	"GO TO THE STERN AND WATCH VENICE GO": "GO TO THE STERN. WATCH VENICE GO.",
}
const ADDED_POPUPS: Array[String] = ["BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN.", "BRING BACK BISCUIT, ROPE AND WATER SKINS."]
## "4.2-horses" recorded the TS's last beat: Watson in his boat at marker 5 all through, the bucket put 0.8 and 0.4 beside him and moved
## 1.6 and 0.8 at once, "(HE DRAGS THE BUCKET JUST OUT OF REACH.) OOPS, MAN.". Watson now comes aboard after the skiff and keeps by him,
## and the bucket slides as the bowl did: its replacement is test_sea.gd (every last stall after a clean and a rough crossing).
const RETIRED: Array[String] = ["4.2-horses"]
## Where each `mini()` step sits in the live script (its index in the TS's script is the fixture's `k`).
const GAME_AT: Dictionary = {"4.1": [11, 7], "4.3": [14, 12]}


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


## The live record without what the rewrite adds (ADDED_POPUPS).
static func _without_additions(rec: Dictionary) -> Dictionary:
	var popups: Array = []
	for n: Variant in rec["popups"]:
		if not ADDED_POPUPS.has(str(n)):
			popups.append(n)
	rec["popups"] = popups
	var says: Array = []
	for s: Variant in rec["says"]:
		if not ADDED_POPUPS.has(str((s as Array)[0])):
			says.append(s)
	rec["says"] = says
	return rec


func _run(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("level_4/hooks")
	for c: Dictionary in fx["cases"]:
		if c["name"] == name_of:
			_case(c, fx)
			return
	failures.append("%s: no case %s in the fixture" % [current, name_of])


func test_every_case_of_the_fixture_has_its_test() -> void:
	var names: Array = []
	for c: Dictionary in Fixtures.load("level_4/hooks")["cases"]:
		if not RETIRED.has(str(c["name"])):
			names.append(c["name"])
	check_eq(names, ["4.1-quays", "4.1-trumpet", "4.1-bell-edges", "4.1-no-trumpet", "4.3-deck-to-deck"])


## 4.1: the quays and Watson waiting at 1, idle, facing Zampanò.
func test_4_1_the_quays() -> void:
	_run("4.1-quays")


## 4.1 on the ship: Watson following, the trumpet in the trumpeter's hand (its note hidden until the walk shows it);
## the bell lowered near him (the hint once), turned to the side Zampanò is on; a bark too far and a LOOK do nothing; a
## bark beside him plays, and after ANSWER_DELAY the BAH! over the trumpet, struck, found; SCENE plays it again; far, the
## bell raised; the stern ends the walk and the bell is raised.
func test_4_1_the_trumpeter() -> void:
	_run("4.1-trumpet")


## 4.1: exactly LOWER_RADIUS from the trumpeter the bell stays up (the hint is said: within HINT_RADIUS inclusive); a
## step closer it comes down; gx - gy equal to his: not turned; either side: turned or not.
func test_4_1_the_bell_s_edges() -> void:
	_run("4.1-bell-edges")


## 4.1 with no trumpet placed: the walk's rule leaves things alone, the BAH! is said over Zampanò.
func test_4_1_no_trumpet() -> void:
	_run("4.1-no-trumpet")


## 4.2's "4.2-horses" is retired (RETIRED above): test_sea.gd holds the horses and the bucket.


## 4.3: deck to deck, Zampanò at S facing N, the marshal at 1, idle, facing him.
func test_4_3_deck_to_deck() -> void:
	_run("4.3-deck-to-deck")


## One `mini()` step as the dump writes it: the game its factory makes (none started; its root freed with it) and what
## the step's results earn.
static func _game_record(id: String, k: int, st: MiniGame.MiniGameStep) -> Dictionary:
	var g: MiniGame = st._factory.call()
	var src: Dictionary = g.get("_o")
	var o: Dictionary = {}
	for key: Variant in src:
		o[key] = float((src[key] as Array).size()) if str(key) == "score" else src[key]
	return {"sub": id, "k": float(k), "kind": g.kind, "objective": g.objective, "keyObjective": g.key_objective,
		"ending": g.ending.duplicate(), "outro": g.outro, "retry": g.retry, "hidesStage": g.hides_stage,
		"hidesPlayer": g.hides_player, "hushMusic": g.hush_music, "o": o, "options": st.options}


## Every `mini()` step of 4.1, 4.2 and 4.3 at its place in the script: the parade, the skiff and the rowing, each game's
## class, objective, ending, outro, retry, what it hides, the music held and its options (the score as its number of
## notes), and what each result earns, as the TS's. (test_rhythm.gd takes PARADE_RHYTHM and ROWING_RHYTHM directly:
## nothing else reads which game a scene's factory makes.)
func test_level_4_s_mini_steps_make_the_ts_games() -> void:
	var want: Array = Fixtures.load("level_4/games")["games"]
	# The steps before a game moved (SV-Bowl prompt 05: GAME_AT): the fixture's index is the TS's.
	for g: Dictionary in want:
		var at: Variant = GAME_AT.get(str(g["sub"]))
		if at != null and int(g["k"]) == int(at[0]):
			g["k"] = float(at[1])
	var got: Array = []
	for sub: CampaignTypes.SubLevelDef in Ch4.CH4.sub_levels:
		var steps: Array[Step] = sub.script_fn.call()
		for k: int in steps.size():
			if steps[k] is MiniGame.MiniGameStep:
				got.append(_game_record(sub.id, k, steps[k] as MiniGame.MiniGameStep))
	var d: String = _diff(got, want, "games")
	check(d == "", d)
	check_eq(got.size(), 3, "the parade, the skiff and the rowing")
