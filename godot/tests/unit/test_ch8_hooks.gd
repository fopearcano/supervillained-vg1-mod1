extends TestCase
## Godot-only (phase 14: level 8 has no TS test of its own; its scripts are compared by test_chapter_scripts, its
## errands by test_errand and its play by the traces, `npm run trace -- --story=8.1`, under the autopilot): level
## 8's closures (godot/src/content/campaign/chapters/ch8.gd: the run-time steps, the walk hooks and pilot hints, the
## radiator's band spot and band walk, the branches, the drawing's choice, the telling's card) driven as the TS dump
## drives src/content/campaign/chapters/ch8.ts (the fixture `level_8/hooks`, scripts/godot/dump/level_8.dump.ts;
## test_ch7_hooks.gd is the model): 8.1's set-up and the scraps' errand (the stage, the strays placed, the scraps laid,
## the strays gone after); the shattered walk's onUpdate (the knock at marker 4 with his gy exactly 18 and at marker 2
## past it, every 1.3 s: exactly at 0, not just before; the smell's burst every 0.5 s at marker 5; JERUSALEM every 1.6
## s, exactly at 0 and not just before; moved when he comes under 2.2 (exactly 2.2: not), to 5.5 with his gx exactly 8,
## to 10.5 under it, its y `max(4.5, gy - 4)` on both sides; moved and said in one hook: moved first, said where it
## went); 8.2's set-up (the bed, the ball, the radiator's note with and without the radiator in the save), the study's
## pickups with no marvel seen, two and all four, the radiator's band spot (no hint 2.81 away, the hint exactly 2.8 away
## and once, SCENE out of reach at 2.8 and 1.61, LOOK at 1.6, SCENE exactly at 1.6: played and found; a bark: played
## again), its own knock and the band walk to the rug when not played (the hint, LOOK at nothing, a bark exactly 1.6
## below it), nothing when played; the branches (enforced and kept, silent and declared, undecided); the drawing's
## options locked and unlocked for every marvel set (none, a ship, a city marvel, the pedestal, all), one chosen; the
## telling's card for high (exactly 70: the burst), mid (exactly 40) and low; the cat's goto; 8.3's set-up, the flinch
## (0.25 exactly: none; vx -0.3 exactly: none; along gy at vy -0.31: none, each held past 0.6 s; vx under -0.3: a
## flinch; flinchT exactly 0.6: no wait, over: the wait and the notice; still flinching: nothing; walking on: following
## again; stopped: the wait again), the friends' notice at gx 7.5 exactly (not) and past it (once), Bagnaskiz's goto,
## the DRINK walk's pilot (far, exactly 1.4: no act, under: act) and action (past 1.6: nothing, exactly 1.6: he
## drinks), the fx; 8.4's set-up, the carried ball, the errand's foes and treats, the ball dropped; the gate (Santina,
## the ball, the walk up to her), the PUSH walk's pilot (exactly 1.2: no act, under: act) and action (past 1.4: the
## pose, exactly 1.4: the push), the ball rolled on; the branches (vanguard, santinaBall, bulliesRouted: the bullies in
## at WANDER_SPEED and away at FLEE_SPEED; none; values they do not take: false, another ball), the dog and the bark,
## the fx, the remembered line.
## Each action's time (the sniff, the drink, the push, the bark) is bracketed by two records.
## Each case: the sub-level's script built once (Ch8.script_8_N: their closures share the script's `sc`), the steps at
## the fixture's `picks` run in a StoryScene over a Game built headless (the dump's view, art bank and seed; a fresh
## campaign given the case's `before` ops; entered by hand), then the dump's ops applied in turn and each record
## compared whole: the fixture's records are expanded first (a "=" is the case's previous value; a list or a table
## written element by element has "=" for each element the same), then compared with the record Godot makes: the draws,
## the popups' words, the notices (words, life and colour), the actors (who plays him, place, behaviour key by key,
## facing, emote, sight, steed, tint), the band's things, the objects a script or a walk put on the stage (with their
## tint), the scene's says, the sounds and the particle bursts asked for since the last record (with their options), the
## head gear, the visor, the music's duck, the HUD's mode, Zampanò (place, facing, state, speed factor, skin, push,
## running, noRun, steed), the running step (a card's texts and options; a choice's prompt, options and the views
## shown), the running walk's state and live pickups, debug_state() (without `forage`), the campaign's flags and Wonders
## Book, the label he carries, the showcase, the stage's map key and the answers of the pilot and onPerform: all exact.

const SCRATCH: String = "user://test-storage/ch8-hooks/"
const DT: float = 1.0 / 60.0
## What a record's key (or a list's element, or a table's value) holds where it has not changed (the dump's).
const SAME: String = "="

## SV-Bowl prompt 12 rewrote 8.1 to 8.4 on purpose (cards and lines cut, objectives shortened, 8.3 staged as 1.3's bowl and played
## through, 8.4's gate with the bowl and the last dog's drink, twelve of 8.4's treats on two forks). The fixture is the TS's, frozen,
## and stays as it is; the cases are held to what the TS recorded for everything the rewrite did not mean to move, with the
## differences named (test_ch7_hooks.gd is the model):
## - `PICKS`: the steps a case runs, as indices into the live script (the fixture's `picks` index the TS's);
## - `RENAMED`: the words that changed (objectives, lines, the drawing's question); applied to the expectation;
## - `ADDED_PROPS`: what the rewrite put on the stage that the TS did not, by case (prop kinds): the bowl at Santina's gate;
## - `STOP_AT`: a case runs its first ops and stops where the rewrite moved on purpose: "8.4-told" (op 5, as the bullies' branch is
##   reached: their lines are popups over them as they come and run, with a wait each, no longer two lines to tap through), "8.4-untold"
##   and "8.4-other-values" (op 3: the last dog is Sbrimbrulon walking up to the bowl and drinking, no longer the crowd's dog sent at it
##   under a voice line); test_homecoming.gd holds both;
## - `RETIRED`: "8.3-flinch" and "8.3-drink" (the lawn is staged as 1.3 left it: the bowl where Watson dragged it, the pug over it, Jack
##   where he sprang from; the approach ends when the pug has stepped aside, not at a goal, and the DRINK walk follows at once), and
##   "8.4-way" (twelve of the treats lie on two forks): test_homecoming.gd holds the flinch and the friends, the demand, the yield, the
##   DRINK far and near and its effects, and the errand's treats.
const PICKS: Dictionary = {
	"8.1-scraps": [0, 4], "8.1-shattered": [6, 9],
	"8.2-look-none": [0, 2, 3], "8.2-look-all": [0, 2, 3], "8.2-look-some": [0, 2, 3], "8.2-knocks": [0, 2, 3],
	"8.2-enforced-kept": [0, 6, 7, 8], "8.2-silent-declared": [0, 6, 7, 8], "8.2-undecided": [0, 6, 7, 8],
	"8.2-drawing-none": [0, 9], "8.2-drawing-ship": [0, 9], "8.2-drawing-city": [0, 9], "8.2-drawing-pedestal": [0, 9],
	"8.2-drawing-all": [0, 9], "8.2-grace-high": [0, 11, 12], "8.2-grace-mid": [0, 11, 12], "8.2-grace-low": [0, 11, 12],
	"8.4-gate": [6, 7, 12, 13, 14, 15],
	"8.4-told": [6, 9, 18, 19, 21, 26, 28], "8.4-untold": [6, 9, 18, 19, 21, 26, 28], "8.4-other-values": [6, 9, 18, 19, 21, 26, 28],
}
const RENAMED: Dictionary = {
	"PICK UP THE SCRAPS OF THE DREAM BEFORE THE STRAYS DO": "GET THE DREAM SCRAPS BEFORE THE STRAYS.",
	"FOLLOW THE KNOCKING AND THE SMELL OF YOUR BED": "FOLLOW THE KNOCKING AND THE SCENT OF YOUR BED.",
	"...THAT WAS NIKETAS. IT WAS HIS DOORWAY. I SAID NOTHING.": "...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS.",
	"I KEPT A LAMP UNDER MY CLOAK. IT IS NOT HERE. IT WAS NEVER MINE.": "I KEPT THE LAMP. IT IS NOT HERE. IT WAS NEVER MINE.",
	"I CARRIED A LAMP TO A PILE. I DO NOT KNOW WHOSE HOUSE IT IS IN NOW.": "I DECLARED THE LAMP. WHOSE HOUSE IS IT IN NOW?",
	"AND WHAT GOES UNDER THE DESK, FOR TOMORROW?": "WHAT GOES UNDER THE DESK FOR TOMORROW?",
	"PUSH THE BALL THROUGH THE BARS": "PUSH THE BALL THROUGH THE BARS.",
	"THERE WERE A LOT OF THEM, AND THEY WERE SHOUTING. AND WE WENT ON. AT A WALK.": "THEY WERE SHOUTING. WE WENT ON. AT A WALK.",
}
const ADDED_PROPS: Dictionary = {"8.4-gate": ["bowl"], "8.4-told": ["bowl"], "8.4-untold": ["bowl"], "8.4-other-values": ["bowl"]}
## What 8.2's walk round the study keeps in its data that the TS did not: the last card held (`Ch4.hold_last_card`, 2026-12-28).
const ADDED_DATA: Array[String] = ["cardQueued"]
const STOP_AT: Dictionary = {"8.4-told": 5, "8.4-untold": 3, "8.4-other-values": 3}
const RETIRED: Array[String] = ["8.3-flinch", "8.3-drink", "8.4-way"]

var _bank_was: String = ""


## The TS dump's hooks (`{ onFinished: () => {}, onMenu: () => {} }`).
class Hooks extends StoryHooks:
	pass


## The AudioEngine with its `play` calls written down (the dump wraps `game.audio.play` the same way): [name, options
## or null].
class SoundLog extends AudioEngine:
	var played: Array = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append([sound_name, null if opts.is_empty() else opts.duplicate(true)])
		return super.play(sound_name, opts)


## The scene's particles with their bursts written down (the dump wraps `scene.particles.burst`): [x, y, options].
class BurstLog extends Particles:
	var bursts: Array = []

	func burst(x: float, y: float, o: Dictionary) -> void:
		bursts.append([x, y, o.duplicate(true)])
		super.burst(x, y, o)


## A scene whose says and particle bursts are written down (the dump wraps `scene.say` and `scene.particles.burst`):
## [text, x, y, colour], [x, y, options].
class LogScene extends StoryScene:
	var says: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)
		# Nothing holds the scene's own particles yet (the stage parents them): swapped for the logging ones.
		particles.free()
		particles = BurstLog.new()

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


## PIXI's `tint` of a sprite (0xRRGGBB) from its self_modulate.
static func _tint_of(s: Sprite2D) -> float:
	var c: Color = s.self_modulate
	return float((c.r8 << 16) | (c.g8 << 8) | c.b8)


## The running step as the dump writes it: a walk [kind, objective, reach], a card [kind, big, small, options], a choice
## [kind, prompt, options as [label, locked, effects, cost], views as [label, locked]], any other [kind, its text or
## null]; null with none.
static func _step_of(scene: StoryScene) -> Variant:
	var cur: Step = scene.current
	if cur == null:
		return null
	var walk: WalkStep = _walk_of(scene)
	if walk != null:
		var goal: Variant = walk._def.get("goal")
		var reach: Variant = (goal as Dictionary).get("reach") if goal != null else null
		return [cur.kind, walk._def["objective"], reach if reach == null or reach is String
			else [(reach as SvProjection.Vec2).x, (reach as SvProjection.Vec2).y]]
	if cur is CardSteps.CardStep:
		var card: CardSteps.CardStep = cur
		return [cur.kind, card._big, card._small, card._opts]
	if cur is DialogueSteps.AskStep:
		var ask: DialogueSteps.AskStep = cur
		var options: Array = []
		for o: Dictionary in ask._options:
			options.append([o["label"], o.get("locked"), o.get("effects"), o.get("cost")])
		var views: Array = []
		for v: Dictionary in ask._views:
			views.append([v["label"], v.get("locked")])
		return [cur.kind, ask._prompt, options, views]
	var text: Variant = cur.get("_text")
	return [cur.kind, text if text is String else null]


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
		actors.append([a.label, a.who, a.gx, a.gy, b, [a.facing.x, a.facing.y], [a._emote_anim, a._emote_left],
			[a.sight.sight_range, a.sight.half_angle] if a.sight != null else null,
			a._steed.scheme if a._steed != null else null, _tint_of(a.sprite)])
	var things: Array = []
	var props: Array = []
	var gear: Array = []
	if scene.world != null:
		for e: Entity in scene.world.entities:
			if e is BandThing:
				var t: BandThing = e
				things.append([t.kind, t.gx, t.gy, t.z, t.cue, t._struck, t.lowered, t.mirrored])
			elif e is PropEntity and (e as PropEntity).map_prop == null and not e.fadeable:
				var pe: PropEntity = e
				props.append([pe.kind, _variant_of(pe), pe.gx, pe.gy, _tint_of(pe.sprite)])
			elif e is HeadGear:
				gear.append([(e as HeadGear).kind, (e as HeadGear)._mode])
	var mode: StoryHud.Mode = scene.hud._mode
	var walk: WalkStep = _walk_of(scene)
	var pickups: Variant = null
	if walk != null:
		var live: Array = []
		for e: WalkStep.PickupEntity in walk._pickups:
			live.append([e.def.get("label"), e.def.get("text"), e.gx, e.gy])
		pickups = live
	var debug: Dictionary = scene.debug_state()
	debug.erase("forage")
	var p: Zampano = scene.player if scene.world != null else null
	var says: Array = scene.says.duplicate()
	scene.says.clear()
	var played: Array = sounds.played.duplicate()
	sounds.played.clear()
	var burst_log: BurstLog = scene.particles
	var bursts: Array = burst_log.bursts.duplicate()
	burst_log.bursts.clear()
	var show: Showcase = scene.showcase
	var out: Dictionary = {
		"draws": float(SvRandom.draws),
		"popups": popups,
		"notices": notices,
		"actors": actors,
		"things": things,
		"props": props,
		"says": says,
		"sounds": played,
		"bursts": bursts,
		"gear": [scene.visor_style, gear],
		"visor": scene.visor,
		"duck": game.audio._duck,
		"hud": [mode.label, mode.value, mode.color] if mode != null else null,
		"player": [p.gx, p.gy, p.facing, p.state, p.speed_mul, p.animator.key, p.push_x, p.push_y, p.running, p.no_run,
			p._steed.scheme if p._steed != null else null] if p != null else null,
		"step": _step_of(scene),
		"walk": [walk.w.complete, walk.w.data, walk.w.time] if walk != null else null,
		"pickups": pickups,
		"debug": debug,
		"flags": scene.state["flags"],
		"book": scene.state["book"],
		"carried": CarrySteps.carrying(scene) if scene.world != null else null,
		"showcase": [show.visible, _text_of(show._caption), show._hold],
		"stage": scene.map_key if scene.map_key != "" else null,
	}
	out.merge(extra, true)
	return out


## The fixture's record expanded against the case's previous one (`last`, every key so far): a "=" is the previous
## value; a list of the previous one's length element by element, a table with the previous one's keys in the same
## order key by key ("=" for each one the same); `last` takes the new values. `draws` and a key first met as written.
static func _expand(rec: Dictionary, last: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in rec:
		var v: Variant = rec[k]
		if str(k) != "draws" and last.has(k):
			v = _expand_value(last[k], v)
		out[k] = v
		last[k] = v
	return out


static func _expand_value(was: Variant, v: Variant) -> Variant:
	if v is String and v == SAME:
		return was
	if was is Array and v is Array and (was as Array).size() == (v as Array).size():
		var out: Array = []
		for k: int in (v as Array).size():
			out.append(was[k] if v[k] is String and v[k] == SAME else v[k])
		return out
	if was is Dictionary and v is Dictionary and (was as Dictionary).keys() == (v as Dictionary).keys():
		var o: Dictionary = {}
		for k: Variant in v:
			o[k] = was[k] if v[k] is String and v[k] == SAME else v[k]
		return o
	return v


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


## A `before` op of the fixture applied to the fresh campaign (the dump's `applyBefore`); false for an unknown one.
static func _apply_before(state: Dictionary, op: Array) -> bool:
	match str(op[0]):
		"flag":
			(state["flags"] as Dictionary)[str(op[1])] = op[2]
		"meter":
			(state["meters"] as Dictionary)[str(op[1])] = float(op[2])
		"marvels":
			var marvels: Array = []
			for k: int in range(1, op.size()):
				marvels.append(str(op[k]))
			(state["book"] as Dictionary)["marvels"] = marvels
		"radiator":
			(state["band"] as Dictionary)["radiator"] = bool(op[1])
		_:
			return false
	return true


## The expectation with the changed words in place.
static func _expected(v: Variant) -> Variant:
	if v is String:
		return RENAMED.get(v, v)
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_expected(x))
		return out
	if v is Dictionary:
		var d: Dictionary = {}
		for key: Variant in v:
			d[key] = _expected(v[key])
		return d
	return v


## The live record without what the rewrite put on the stage that the TS did not (ADDED_PROPS), nor in a walk's data
## (ADDED_DATA).
static func _without_additions(rec: Dictionary, name_of: String) -> Dictionary:
	if rec["walk"] is Array:
		var data: Dictionary = ((rec["walk"] as Array)[1] as Dictionary).duplicate()
		for k: String in ADDED_DATA:
			data.erase(k)
		(rec["walk"] as Array)[1] = data
	var props: Array = []
	for e: Variant in rec["props"]:
		if not (ADDED_PROPS.get(name_of, []) as Array).has((e as Array)[0]):
			props.append(e)
	rec["props"] = props
	return rec


func _case(c: Dictionary, fx: Dictionary) -> void:
	var name_of: String = c["name"]
	if RETIRED.has(name_of):
		return
	var game: Game = _begin(str(fx["bank"]))
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	SvRandom.seed(float(fx["seed"]))
	var sub: CampaignTypes.SubLevelDef = null
	for s: CampaignTypes.SubLevelDef in Ch8.CH8.sub_levels:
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
	var state: Dictionary = CampaignRules.new_campaign()
	for op: Array in c["before"]:
		if not _apply_before(state, op):
			failures.append("%s: %s unknown before op %s" % [current, name_of, JSON.stringify(op)])
	var scene: LogScene = LogScene.new(game, state, Ch8.CH8, mine, Hooks.new())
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
		if walk == null and what in ["action", "hook", "pilot", "complete", "perform", "pickup"]:
			failures.append("%s: %s op %d %s with no walk running" % [current, name_of, k, JSON.stringify(op)])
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
			"vel":
				scene.player.vx = float(op[1])
				scene.player.vy = float(op[2])
			"action":
				(walk._def["onAction"] as Callable).call(scene, walk.w)
			"hook":
				(walk._def["onUpdate"] as Callable).call(scene, walk.w, float(op[1]))
			"pilot":
				var h: Variant = (walk._def["pilot"] as Callable).call(scene, walk.w, null)
				if h == null:
					extra["hint"] = null
				else:
					var target: SvProjection.Vec2 = (h as Dictionary)["target"]
					extra["hint"] = [target.x, target.y, (h as Dictionary).get("act"), (h as Dictionary).get("hold"),
						(h as Dictionary).get("run")]
			"complete":
				walk.w.complete = true
			"perform":
				extra["performed"] = (walk._def["onPerform"] as Callable).call(scene, walk.w, str(op[1]))
			"pickup":
				var e: WalkStep.PickupEntity = walk._pickups[int(op[1])]
				scene.player.set_grid_position(e.gx, e.gy)
			"skip":
				scene.debug_skip()
			"flag":
				(scene.state["flags"] as Dictionary)[str(op[1])] = op[2]
			"force":
				if not scene.current is DialogueSteps.AskStep:
					failures.append("%s: %s op %d %s with no choice running" % [current, name_of, k, JSON.stringify(op)])
					break
				(scene.current as DialogueSteps.AskStep)._forced = int(op[1])
			_:
				failures.append("%s: unknown op %s" % [current, what])
		var want: Dictionary = _expected(_expand(records[k], last))
		var d: String = _diff(_without_additions(_record(game, scene, sounds, extra), name_of), want,
			"%s op %d %s" % [name_of, k, JSON.stringify(op)])
		if d != "":
			failures.append("%s: %s" % [current, d])
			break
	scene.exit()
	_free_scene(scene)
	game.audio = audio_was
	sounds.free()
	_end(game)


func _run(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("level_8/hooks")
	for c: Dictionary in fx["cases"]:
		if c["name"] == name_of:
			_case(c, fx)
			return
	failures.append("%s: no case %s in the fixture" % [current, name_of])


func test_every_case_of_the_fixture_has_its_test() -> void:
	var names: Array = []
	for c: Dictionary in Fixtures.load("level_8/hooks")["cases"]:
		names.append(c["name"])
	check_eq(names, ["8.1-scraps", "8.1-shattered", "8.2-look-none", "8.2-look-all", "8.2-look-some", "8.2-knocks",
		"8.2-enforced-kept",
		"8.2-silent-declared", "8.2-undecided", "8.2-drawing-none", "8.2-drawing-ship", "8.2-drawing-city",
		"8.2-drawing-pedestal", "8.2-drawing-all", "8.2-grace-high", "8.2-grace-mid", "8.2-grace-low", "8.3-flinch",
		"8.3-drink", "8.4-way", "8.4-gate", "8.4-told", "8.4-untold", "8.4-other-values"])


## The expansion of the dump's records: "=" the previous value, a list of the same length and a table with the same keys
## element by element, anything else as written; `draws` and a key first met as written.
func test_a_record_is_expanded_from_the_previous_one() -> void:
	var last: Dictionary = {}
	check_eq(_expand({"draws": 1.0, "a": [1.0, 2.0], "b": {"x": 1.0, "y": 2.0}, "c": null}, last),
		{"draws": 1.0, "a": [1.0, 2.0], "b": {"x": 1.0, "y": 2.0}, "c": null}, "the first")
	check_eq(_expand({"draws": 1.0, "a": SAME, "b": {"x": SAME, "y": 3.0}, "c": [5.0]}, last),
		{"draws": 1.0, "a": [1.0, 2.0], "b": {"x": 1.0, "y": 3.0}, "c": [5.0]}, "the same, a value of a table, a whole new one")
	check_eq(_expand({"draws": 2.0, "a": [SAME, 4.0], "b": {"y": 3.0}, "c": [5.0, 6.0], "d": SAME}, last),
		{"draws": 2.0, "a": [1.0, 4.0], "b": {"y": 3.0}, "c": [5.0, 6.0], "d": SAME},
		"an element of a list, a table of other keys, a list of another length, a key first met")


## The `before` ops on a fresh campaign: a flag, a meter, the marvels replaced (none too), the radiator.
func test_the_before_ops_set_the_campaign() -> void:
	var state: Dictionary = CampaignRules.new_campaign()
	check(_apply_before(state, ["flag", "oath", "enforced"]), "flag")
	check(_apply_before(state, ["meter", "grace", 40]), "meter")
	check(_apply_before(state, ["marvels", "THE GALLEYS", "THE HIPPODROME"]), "marvels")
	check(_apply_before(state, ["radiator", true]), "radiator")
	check_eq(state["flags"], {"oath": "enforced"}, "the flag")
	check_bits(float(state["meters"]["grace"]), 40.0, "the meter")
	check_eq(state["book"]["marvels"], ["THE GALLEYS", "THE HIPPODROME"], "the marvels")
	check_eq(state["band"]["radiator"], true, "the radiator")
	check(_apply_before(state, ["marvels"]), "no marvels")
	check_eq(state["book"]["marvels"], [], "none")
	check(not _apply_before(state, ["coins", 3]), "an unknown op")


## 8.1: the dark (dreamScraps, at S facing SE): the four strays placed idle facing him, then chasing in the walk; the
## eight places' scraps laid by the errand's seed; the walk ended: the strays gone.
func test_8_1_the_scraps_errand() -> void:
	_run("8.1-scraps")


## 8.1: the shattered walk's hook: KNOCK. at marker 4 with his gy exactly 18, the smell's burst at marker 5, JERUSALEM at
## (7.5, 24.5); the smell exactly 0.5 s later; past 18 the knock just before 1.3 s (none) and exactly at it (marker 2);
## JERUSALEM just before 1.6 s (none) and exactly at it; Jerusalem exactly 2.2 away (stays), his gx exactly 8 (to 5.5,
## y gy - 4), exactly 2.2 again (stays), under 8 (to 10.5), past 8 (to 5.5), gy - 4 under 4.5 (to 4.5); said there;
## 2.1 from it in the hook that takes its clock to exactly 0: moved first (to (5.5, 4.5)), then said where it went.
func test_8_1_the_shattered_walk() -> void:
	_run("8.1-shattered")


## 8.2: no marvel seen, the radiator never knocked: the bed, the ball (tinted), the radiator's note; the plain pickups;
## no hint 2.81 away, the hint exactly 2.8 away, once; SCENE 2.8 and 1.61 away (out of reach), LOOK at 1.6 (no), SCENE
## exactly 1.6 away (the sniff, the knock's three sounds, TONK-TONK. TONK., the music hushed, the drummer found, the
## note gone, the close-up); a bark (again, found no more); LOOK at nothing; the chair leg; nothing knocks after.
func test_8_2_the_study_and_the_radiator() -> void:
	_run("8.2-look-none")


## 8.2: all four marvels seen and the radiator knocked in the save: no note, no hint; the marvels' labels and their
## home objects' texts; two picked up; nothing knocks after the walk.
func test_8_2_the_study_with_every_marvel() -> void:
	_run("8.2-look-all")


## 8.2: two marvels seen, one of them the lampshade's: that pickup named by its marvel, the others plain.
func test_8_2_the_study_with_some_marvels() -> void:
	_run("8.2-look-some")


## 8.2: the walk ended without a knock: the radiator knocks by itself (three sounds, TONK-TONK. TONK.), the walk to the
## rug; its hint; LOOK at nothing ("..."); a bark exactly 1.6 below it: played; the rug ends the walk.
func test_8_2_the_radiator_knocks_by_itself() -> void:
	_run("8.2-knocks")


## 8.2: the oath enforced (his own words) and the lamp kept.
func test_8_2_the_oath_enforced_and_the_lamp_kept() -> void:
	_run("8.2-enforced-kept")


## 8.2: the oath silent (Niketas's words) and the lamp declared.
func test_8_2_the_oath_silent_and_the_lamp_declared() -> void:
	_run("8.2-silent-declared")


## 8.2: the oath undecided (Niketas's words), no lamp.
func test_8_2_the_oath_undecided() -> void:
	_run("8.2-undecided")


## 8.2: no marvel: the ships, the city and the pedestal locked, the bowl chosen.
func test_8_2_the_drawing_with_no_marvel() -> void:
	_run("8.2-drawing-none")


## 8.2: a ship seen (the last of SHIP_MARVELS): the ships open, chosen.
func test_8_2_the_drawing_of_the_ships() -> void:
	_run("8.2-drawing-ship")


## 8.2: a city marvel seen (the last of CITY_MARVELS): the city open, chosen.
func test_8_2_the_drawing_of_the_city() -> void:
	_run("8.2-drawing-city")


## 8.2: the empty pedestal seen: the pedestal open, chosen.
func test_8_2_the_drawing_of_the_pedestal() -> void:
	_run("8.2-drawing-pedestal")


## 8.2: all of them: every drawing open, the ships chosen.
func test_8_2_the_drawing_with_every_marvel() -> void:
	_run("8.2-drawing-all")


## 8.2: grace exactly 70: HE TELLS IT STRAIGHT (yellow), the sparkles' burst at marker 4; the cat goes to the door.
func test_8_2_the_telling_high() -> void:
	_run("8.2-grace-high")


## 8.2: grace exactly 40: HE TELLS IT MOSTLY STRAIGHT, no burst.
func test_8_2_the_telling_mid() -> void:
	_run("8.2-grace-mid")


## 8.2: grace 39.99: HE TELLS IT BEAUTIFULLY.
func test_8_2_the_telling_low() -> void:
	_run("8.2-grace-low")


## 8.3: the friends follow at his sides; the flinch: none at 0.25, at vx -0.3 or along gy at vy -0.31 (his speed is vx
## and vy's; each held past 0.6 s), under vx -0.3 for exactly 0.6 s (no wait), then the wait and the notice; still
## flinching (nothing more); walking on (following again); stopped (the wait again); the friends' notice at gx 7.5
## exactly (not), past it (once).
func test_8_3_the_flinch_and_the_friends() -> void:
	_run("8.3-flinch")


## 8.3: Bagnaskiz steps aside; the DRINK walk's pilot far, exactly 1.4 (no act) and under it (act); the action past 1.6
## (nothing) and exactly 1.6 (he drinks, the bowl back on the lane); the fx (Resistance, lawnHeld).
func test_8_3_the_bowl() -> void:
	_run("8.3-drink")


## 8.4: the long way round: the ball carried, the strays and cats placed, the treats laid; ended: the foes gone, the
## ball set down.
func test_8_4_the_long_way_round() -> void:
	_run("8.4-way")


## 8.4: the gate: Santina, the ball (tinted); the walk up to her; the PUSH walk's pilot exactly 1.2 away (no act), under
## it (act); the action past 1.4 (the pose), exactly 1.4 (the push); the ball rolled on.
func test_8_4_the_gate_and_the_ball() -> void:
	_run("8.4-gate")


## 8.4: every branch told: the vanguard, the ball he ran off with, the bullies (in at WANDER_SPEED, away at FLEE_SPEED);
## the dog, his bark, the fx, the remembered line.
func test_8_4_everything_told() -> void:
	_run("8.4-told")


## 8.4: no branch: the dog, his bark, the fx, the remembered line.
func test_8_4_nothing_told() -> void:
	_run("8.4-untold")


## 8.4: values the branches do not take (`=== true`, `=== 'ranOff'`): the vanguard and the bullies false, the ball
## another value: no lines, no bullies, as with none.
func test_8_4_values_the_branches_do_not_take() -> void:
	_run("8.4-other-values")
