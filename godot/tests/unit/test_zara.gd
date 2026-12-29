extends TestCase
## Godot-only (SV-Bowl prompt 06, Zara): scenes 5.1 to 5.5 as the player plays them, the real scripts on real stages with
## scripted input (the model is test_vow_and_armour.gd: the stick through `input.override`, presses through `input.trigger`, the
## autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log quotes;
## the checks do not depend on them. SV_SLOW=1 runs the whole-scene checks, SV_SPLIT=1 the autopilot's split measurement.

const SCRATCH: String = "user://test-storage/zara/"
const DT: float = 1.0 / 60.0
const CAST: Array[String] = ["zampano", "bagnaskiz", "sbrimbrulon", "jack", "watson", "confusione", "professor", "crowdA",
	"crowdB", "crowdC", "santina", "gomona", "menomale", "fulk", "pilgrim", "clerk", "marquis", "knight", "hound", "bagnaskizMarshal",
	"sbrimbrulonKnight", "zampanoKnight", "venetian", "doge", "watson"]

var _bank_was: String = ""


class LogScene extends StoryScene:
	## [text, x, y, color]
	var said: Array = []
	var noticed: Array = []
	var applied: Array = []
	## [kind, text] of every step that ran, in order (each once).
	var ran: Array = []
	var _last: Step = null

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		said.append([text, at.x, at.y, color])
		super.say(text, at, color)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		noticed.append(text)
		super.notice(text, color, delay)

	func apply(fx: Dictionary) -> void:
		applied.append(fx)
		super.apply(fx)


class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


class Hooks extends StoryHooks:
	func on_finished(_scene: StoryScene) -> void:
		pass

	func on_menu(_scene: StoryScene) -> void:
		pass


class Run extends RefCounted:
	var game: Game
	var sounds: SoundLog
	var audio_was: AudioEngine
	var scene: LogScene
	var steps: int = 0
	## Steps by what the scene was doing: a walk (the player in control), a card or line to read, anything else (a wait).
	var active: int = 0
	var reading: int = 0
	var other: int = 0
	## Steps in a mini-game (the parade, the skiff, the rowing).
	var played: int = 0
	var asks: int = 0
	var ask_step: Step = null
	var pilot_on: Autopilot = null
	var race_done: bool = false
	## Steps of each walk, by its objective.
	var by_walk: Dictionary = {}


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Run:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
	Build.ensure_characters(CAST)
	var r: Run = Run.new()
	r.game = Game.new()
	r.audio_was = r.game.audio
	r.sounds = SoundLog.new(r.game.settings)
	r.game.audio = r.sounds
	r.game.input.clear_pending()
	SvRandom.seed(1)
	return r


func _end(r: Run) -> void:
	if r.scene != null:
		_free_scene(r.scene)
	r.game.audio = r.audio_was
	r.sounds.free()
	r.game.input.override = null
	r.game.input.clear_pending()
	r.game.free()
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


static func _free_scene(scene: StoryScene) -> void:
	var w: World = scene.world
	scene.exit()
	if w != null and is_instance_valid(w.root):
		var parent: Node = w.root.get_parent()
		if parent != null:
			parent.remove_child(w.root)
		w.root.free()
	for n: Variant in [scene.world_fx, scene.particles, scene.popups, scene.root]:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()
	if is_instance_valid(scene.root):
		scene.root.free()


## Scene 5.`n` (1 to 5), made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[4]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[n - 1]
	check_eq(sub.id, "5.%d" % n, "the sub-level")
	r.scene = LogScene.new(r.game, state if not state.is_empty() else CampaignRules.new_campaign(), chapter, sub, Hooks.new())
	r.scene.resize(w, h)
	r.scene.enter()
	r.game.input.override = SvInput.Override.new(0.0, 0.0)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, "knight", 1.0))
	r.scene.pilot = r.pilot_on
	return r.scene


static func _inner(scene: StoryScene) -> Step:
	var cur: Step = scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return cur


static func _walk(scene: StoryScene) -> WalkStep:
	var cur: Step = _inner(scene)
	return cur as WalkStep if cur is WalkStep else null


static func _kind_text(cur: Step) -> Array:
	if cur is WalkStep:
		return ["WalkStep", str((cur as WalkStep)._def.get("objective"))]
	if cur is DialogueSteps.SayStep:
		return ["SayStep", str(cur.get("_text"))]
	if cur is DialogueSteps.AskStep:
		return ["AskStep", str(cur.get("_prompt"))]
	if cur is CardSteps.CardStep:
		return ["CardStep", "%s / %s" % [str(cur.get("_big")), str(cur.get("_small"))]]
	return [cur.kind, ""]


func _step(r: Run) -> void:
	r.steps += 1
	r.game.input.update(DT)
	r.scene.update(DT)
	r.scene.render(1, DT)
	var cur: Step = _inner(r.scene)
	if cur != null:
		if cur != r.scene._last:
			r.scene._last = cur
			r.scene.ran.append(_kind_text(cur))
		if cur.play == "mini":
			r.played += 1
		elif cur is WalkStep:
			r.active += 1
			var obj: String = str((cur as WalkStep)._def.get("objective"))
			r.by_walk[obj] = int(r.by_walk.get(obj, 0)) + 1
		elif cur is DialogueSteps.SayStep or cur is DialogueSteps.AskStep or cur is CardSteps.CardStep:
			r.reading += 1
		else:
			r.other += 1


## The stick toward grid point (x, y) from where he stands (the screen's vector of the grid one).
func _steer(r: Run, x: float, y: float, mag: float = 0.8) -> void:
	var p: Zampano = r.scene.player
	var dx: float = x - p.gx
	var dy: float = y - p.gy
	var sx: float = dx - dy
	var sy: float = (dx + dy) * 0.5
	var length: float = JsMath.hypot(sx, sy)
	if length < 0.05:
		r.game.input.override = SvInput.Override.new(0.0, 0.0)
		return
	r.game.input.override = SvInput.Override.new(sx / length * mag, sy / length * mag)


func _stand(r: Run) -> void:
	r.game.input.override = SvInput.Override.new(0.0, 0.0)


## Walks to (x, y) (a step limit), steering each step.
func _go(r: Run, x: float, y: float, limit: int = 900, near: float = 0.35) -> bool:
	for k: int in limit:
		var p: Zampano = r.scene.player
		if JsMath.hypot(x - p.gx, y - p.gy) < near:
			_stand(r)
			return true
		_steer(r, x, y)
		_step(r)
	_stand(r)
	return false


func _go_all(r: Run, route: Array, near: float = 0.35) -> bool:
	for wp: Array in route:
		if not _go(r, wp[0], wp[1], 1500, near):
			return false
	return true



## Steps until `until` holds, at most `limit`; whether it did. `picks` answer the scene's questions in turn (an index each).
func _drive(r: Run, until: Callable, limit: int, picks: Array = []) -> bool:
	var scene: LogScene = r.scene
	for k: int in limit:
		if until.call():
			return true
		var cur: Step = _inner(scene)
		if cur is DialogueSteps.AskStep and cur != r.ask_step and str(cur.get("_phase")) == "choosing":
			r.ask_step = cur
			var pick: int = int(picks[r.asks]) if r.asks < picks.size() else 0
			r.asks += 1
			cur.set("_forced", pick)
		_step(r)
	return until.call()


func _finished(r: Run) -> bool:
	return bool(r.scene.debug_state()["finished"])


static func _words(s: String) -> int:
	var n: int = 0
	for w: String in s.split(" ", false):
		if w.strip_edges() != "":
			n += 1
	return n


func _eaten(scene: StoryScene) -> int:
	return int((scene.state["belly"] as Dictionary)["treats"])


func _meter(scene: StoryScene, key: String) -> float:
	return float((scene.state["meters"] as Dictionary)[key])



const VIEWS: Array = [[216.0, 400.0], [430.0, 200.0], [341.0, 211.0]]


func _count(arr: Array, text: String) -> int:
	var n: int = 0
	for s: Variant in arr:
		if (s is Array and (s as Array)[0] == text) or (s is String and s == text):
			n += 1
	return n


func _metric(label: String, r: Run, extra: String = "") -> void:
	print("METRIC %s: walk %.1f s, reading %.1f s, other %.1f s (steps at 60/s)%s" % [label, r.active * DT, r.reading * DT,
		r.other * DT, " " + extra if extra != "" else ""])


func _kinds(scene: LogScene) -> Array:
	return scene.ran


## The texts of what the ordinary path showed (cards joined, lines, questions), in order.
func _shown(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		out.append(str(e[1]))
	return out


func _has_shown(scene: LogScene, part: String) -> bool:
	for t: String in _shown(scene):
		if t.contains(part):
			return true
	return false


func _said_texts(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.said:
		out.append(str(e[0]))
	return out


func _remembered(scene: StoryScene) -> Array:
	return (scene.state["book"] as Dictionary)["remembered"]


## Drives scene 2.1 to the walk (the autopilot reads the Professor's line), then takes the controls: no pilot, the stick still.



## Whether the grid point is inside the view, as the camera has it (the screen point of the ground).
func _in_view(scene: StoryScene, gx: float, gy: float) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	var v: Depth.Rect = scene.world.camera.view_rect()
	return s.x >= v.x and s.x <= v.x + v.w and s.y >= v.y and s.y <= v.y + v.h



## Drives to the walk of `objective` and hands the controls over (no pilot, the stick still).
func _to_walk(r: Run, objective: String, limit: int = 6000, picks: Array = [0, 0]) -> WalkStep:
	var ok: bool = _drive(r, func() -> bool:
		var w: WalkStep = _walk(r.scene)
		return w != null and str(w._def.get("objective")) == objective, limit, picks)
	check(ok, "the walk %s begins" % objective)
	r.scene.pilot = null
	_stand(r)
	return _walk(r.scene)




# ------------------------------------------------------------------ helpers

func _put(r: Run, x: float, y: float, settle: int = 20) -> void:
	r.scene.player.set_grid_position(x, y)
	_stand(r)
	for k: int in settle:
		_step(r)


## The things lying now (grid points), in the walk's order.
func _coins(w: WalkStep) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for e: WalkStep.PickupEntity in w._pickups:
		out.append(SvProjection.Vec2.new(e.gx, e.gy))
	return out



func _texts(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		out.append(str(e[1]))
	return out


## What the player met, in order: a walk's objective, a line, a card as its words; one for each run of a step.
func _beats(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		var b: String = ""
		if e[0] == "WalkStep" or e[0] == "SayStep" or e[0] == "AskStep" or e[0] == "CardStep":
			b = str(e[1])
		elif str(e[0]).contains("Game") or str(e[0]) == "MiniGameStep":
			b = "MiniGame"
		if b != "" and (out.is_empty() or out[out.size() - 1] != b):
			out.append(b)
	return out


func _noticed(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for t: Variant in scene.noticed:
		out.append(str(t))
	return out


func _said(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.said:
		out.append(str(e[0]))
	return out


func _count_of(list: Array[String], text: String) -> int:
	var n: int = 0
	for t: String in list:
		if t == text:
			n += 1
	return n


## Whether `wants` appear in `got` in that order (others between them allowed).
func _in_order(got: Array[String], wants: Array[String]) -> bool:
	var k: int = 0
	for t: String in got:
		if k < wants.size() and t == wants[k]:
			k += 1
	return k == wants.size()


func _flag(scene: StoryScene, key: String) -> Variant:
	return (scene.state["flags"] as Dictionary).get(key)


## What he carries (its text), or "".
func _carried(scene: StoryScene) -> String:
	var c: Variant = CarrySteps._entry(scene)
	return str((c as Dictionary)["text"]) if c != null else ""


## Drives on (the autopilot back on) to the walk of `objective`, then hands the controls over (no pilot, the stick still).
func _next_walk(r: Run, objective: String, limit: int = 6000) -> WalkStep:
	r.scene.pilot = r.pilot_on
	return _to_walk(r, objective, limit, [])


## The treats lying within `tol` of grid point `q`.
func _treat_at(forage: Forage, q: SvProjection.Vec2, tol: float = 1e-6) -> bool:
	for t: Items.Treat in forage._treats:
		if JsMath.hypot(t.gx - q.x, t.gy - q.y) < tol:
			return true
	return false


# ------------------------------------------------------------------ 5.1

const CROSSES: String = "CROSSES ON THE CHURCH TOWERS."
const ABBOT: String = "IN THE POPE'S NAME I FORBID THIS ATTACK. THESE PEOPLE ARE CHRISTIANS."
const DOGE: String = "THIS CITY WAS MINE. I WANT IT BACK."
const KNIGHT: String = "WE SWORE TO GO TO JERUSALEM. NOT TO SACK A CHRISTIAN CITY."
const MARSHAL: String = "NO ZARA, NO SHIPS, NO JERUSALEM."
const WELL: String = "WELL, LITTLE KNIGHT? SAY IT OUT LOUD."
const MESSAGE_LINE: String = "THERE WAS A MESSAGE, AND IT WAS HEAVIER EACH WAY."
const FIRST_GROUP: String = "HEAR THE FIRST GROUP."
const TO_MARSHAL: String = "TAKE THEIR MESSAGE TO THE MARSHAL."
const ANSWER_BACK: String = "CARRY HIS ANSWER BACK."
const DISSENT: String = "WE TOOK THE CROSS TO GO TO JERUSALEM."
const HOST: String = "THE HOST FALLS APART UNLESS WE HELP THE DOGE."
## The marshal's two spots: marker 9 (where he stands) and marker 7 (where he comes to hear the answer).
const MARSHAL_AT: Array[float] = [15.5, 9.5]
const EARSHOT: Array[float] = [9.5, 9.5]


func test_5_1_the_ordinary_run_hears_both_sides_then_asks_and_the_cut_lines_are_gone() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_drive(r, func() -> bool: return _finished(r), 6000, [1]), "5.1 finishes")
	var got: Array[String] = _beats(scene)
	check(_in_order(got, [CROSSES, ABBOT, DOGE, FIRST_GROUP, KNIGHT, TO_MARSHAL, MARSHAL, ANSWER_BACK, WELL,
		"A SMALL FAVOUR FOR VENICE. THEN JERUSALEM.", "THE SIEGE BEGINS / SOME LORDS CAMP APART.", MESSAGE_LINE]),
		"the crosses, both arguments, the two walks, the question, the card and the memory, in order: %s" % str(got))
	for gone: String in ["NOW BOTH GROUPS ARE LISTENING TO THE DOG.", "ABOVE THE WALLS: CHURCH TOWERS, AND CROSSES ON THEM.",
			"TWO GROUPS ON THE QUAY. NEITHER WILL WALK OVER TO THE OTHER. A SMALL DOG CAN."]:
		check(not got.has(gone), "cut: " + gone)
	var remembered: Array[String] = []
	for x: Variant in _remembered(scene):
		remembered.append(str(x))
	check_eq(_count_of(remembered, MESSAGE_LINE), 1, "the memory is told once")
	# The first thing met after the three lines is the walk: nothing between the doge and the first group.
	var at_doge: int = got.find(DOGE)
	check_eq(got[at_doge + 1], FIRST_GROUP, "the walk follows the doge at once")
	_end(r)


func test_5_1_both_messages_are_carried_across_and_the_marshal_walks_into_earshot() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _to_walk(r, FIRST_GROUP, 3000, [])
	check(w != null, "the first walk")
	check_eq(_carried(scene), "", "nothing carried yet")
	var marshal: Actor = scene.actor("marshal")
	check(JsMath.hypot(marshal.gx - MARSHAL_AT[0], marshal.gy - MARSHAL_AT[1]) < 0.6, "the marshal stands at his group")
	check(_go(r, 4.5, 8.5, 3000, 1.2), "to the first group")
	w = _next_walk(r, TO_MARSHAL)
	check_eq(_carried(scene), "THE MESSAGE", "the objection is carried")
	check(_go(r, MARSHAL_AT[0], MARSHAL_AT[1], 3000, 1.2), "across the quay to the marshal")
	w = _next_walk(r, ANSWER_BACK)
	check_eq(_carried(scene), "THE ANSWER", "the answer is carried")
	# He sets off as the answer goes back: not set down beside the group at once.
	for k: int in 30:
		_step(r)
	marshal = scene.actor("marshal")
	check(marshal.gx < MARSHAL_AT[0] - 0.4, "the marshal is on his way (x %.2f)" % marshal.gx)
	check(marshal.gx > EARSHOT[0] + 0.8, "and not there yet (x %.2f)" % marshal.gx)
	check(_go(r, 4.5, 8.5, 3000, 1.2), "back to the first group")
	r.scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.AskStep, 3000, []), "the question is asked")
	check_eq(_carried(scene), "", "nothing is carried at the question")
	marshal = scene.actor("marshal")
	check(JsMath.hypot(marshal.gx - EARSHOT[0], marshal.gy - EARSHOT[1]) < 0.5, "the marshal has come into earshot (%.2f, %.2f)" % [marshal.gx, marshal.gy])
	check(marshal.facing.x < 0.0 or marshal.facing.y < 0.0, "facing west")
	_end(r)


## The ask's views as the question shows them with `sentiment`; the pick forced; the state before and after.
func _ask_with(sentiment: float, pick: int) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var out: Dictionary = {}
	check(_drive(r, func() -> bool:
		(scene.state["meters"] as Dictionary)["sentiment"] = sentiment
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.AskStep and str(cur.get("_phase")) == "choosing", 6000, []), "the question is shown")
	var ask: Step = _inner(scene)
	out["views"] = (ask.get("_views") as Array).duplicate(true)
	var before: Dictionary = {"sentiment": _meter(scene, "sentiment"), "standing": _meter(scene, "standing"),
		"grace": _meter(scene, "grace"), "supervillained": _meter(scene, "supervillained")}
	out["before"] = before
	r.scene.pilot = null
	_stand(r)
	ask.set("_forced", pick)
	for k: int in 120:
		_step(r)
		if _inner(scene) != ask:
			break
	out["still_asking"] = _inner(scene) == ask
	out["after"] = {"sentiment": _meter(scene, "sentiment"), "standing": _meter(scene, "standing"), "grace": _meter(scene, "grace"),
		"supervillained": _meter(scene, "supervillained")}
	out["dissent"] = _flag(scene, "dissent")
	out["noticed"] = scene.noticed.duplicate()
	r.scene.pilot = r.pilot_on
	_drive(r, func() -> bool: return _finished(r), 3000, [])
	out["said"] = _texts(scene)
	out["finished"] = _finished(r)
	_end(r)
	return out


func test_5_1_speaking_costs_ten_sentiment_and_a_locked_try_leaves_the_decision_usable() -> void:
	var cost: float = Config.STORY.COST.SPEAK_UP
	check_eq(cost, 10.0, "the cost of speaking up")
	# Exactly at the cost: open, charged once, the dissent's effects, the marshal's answer.
	var at_cost: Dictionary = _ask_with(cost, 0)
	var v0: Dictionary = (at_cost["views"] as Array)[0]
	check(not v0.has("locked"), "open at exactly the cost")
	check(str(v0["label"]).contains("(-10 SENTIMENT)"), "the cost is in the choice view: %s" % str(v0["label"]))
	check_eq((at_cost["after"] as Dictionary)["sentiment"], 0.0, "ten spent, once")
	check_eq((at_cost["after"] as Dictionary)["standing"] - (at_cost["before"] as Dictionary)["standing"], -12.0, "-12 Standing")
	check_eq((at_cost["after"] as Dictionary)["grace"] - (at_cost["before"] as Dictionary)["grace"], 4.0, "+4 Grace")
	check_eq((at_cost["after"] as Dictionary)["supervillained"] - (at_cost["before"] as Dictionary)["supervillained"], 5.0, "+5 Supervillained")
	check_eq(at_cost["dissent"], true, "the dissent flag")
	check((at_cost["said"] as Array).has("I WILL REMEMBER WHO SAID THAT."), "the marshal remembers")
	check(not (at_cost["said"] as Array).has("GOOD DOG."), "and does not praise")
	# One short: locked, with its reason; picking it changes nothing and the question stays; the other answer is usable.
	var short: Dictionary = _ask_with(cost - 1.0, 0)
	var v1: Dictionary = (short["views"] as Array)[0]
	check_eq(str(v1.get("locked", "")), "TOO UNMOVED: NEEDS 10 SENTIMENT", "locked with its reason")
	check(not (short["views"] as Array)[1].has("locked"), "the other answer is open")
	check(short["still_asking"], "a locked pick leaves the question on")
	check(not str(short["after"]).is_empty() and (short["after"] as Dictionary)["sentiment"] == cost - 1.0, "and spends nothing")
	check_eq(short["dissent"], null, "and sets nothing")
	check((short["noticed"] as Array).has("TOO UNMOVED: NEEDS 10 SENTIMENT"), "and says why")
	# The other answer: +5 Standing, GOOD DOG., no dissent.
	var host: Dictionary = _ask_with(cost - 1.0, 1)
	check_eq((host["after"] as Dictionary)["standing"] - (host["before"] as Dictionary)["standing"], 5.0, "+5 Standing")
	check_eq((host["after"] as Dictionary)["sentiment"], cost - 1.0, "no Sentiment spent")
	check((host["said"] as Array).has("GOOD DOG."), "GOOD DOG.")
	check_eq(host["dissent"], null, "no dissent")


func test_5_1_the_edge_of_the_camp_is_laid_with_treats_and_the_lawn_stays_the_short_way() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _to_walk(r, FIRST_GROUP, 3000, [])
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch5.QUAY_ARCS:
		if _treat_at(forage, q):
			laid += 1
	print("METRIC 5.1 arcs: %d of %d laid, the stage holds %d treats" % [laid, Ch5.QUAY_ARCS.size(), forage._treats.size()])
	check(laid >= 6, "at least six of the seven arc points are laid (%d)" % laid)
	# The short way over the lawn is open (a straight line a body can walk) and the edge is longer than it by a third.
	var map: GameMap = scene.world.map
	var from: SvProjection.Vec2 = SvProjection.Vec2.new(15.5, 16.5)
	var group: SvProjection.Vec2 = SvProjection.Vec2.new(4.5, 8.5)
	var arc_len: float = 0.0
	var prev: SvProjection.Vec2 = from
	for q: SvProjection.Vec2 in Ch5.QUAY_ARCS:
		arc_len += JsMath.hypot(q.x - prev.x, q.y - prev.y)
		prev = q
	arc_len += JsMath.hypot(group.x - prev.x, group.y - prev.y)
	var straight: float = JsMath.hypot(group.x - from.x, group.y - from.y)
	# (two bends round the tents at (10, 11) and (7, 10): three straight runs a body can walk, not much longer than the straight line)
	var bends: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(9.5, 12.5), SvProjection.Vec2.new(5.5, 12.0)]
	var lawn: float = 0.0
	var at: SvProjection.Vec2 = from
	var route: Array[SvProjection.Vec2] = []
	route.append_array(bends)
	route.append(group)
	for b: SvProjection.Vec2 in route:
		check(CutOff.clear_way(map, at, b), "the lawn is clear from (%.1f, %.1f) to (%.1f, %.1f)" % [at.x, at.y, b.x, b.y])
		lawn += JsMath.hypot(b.x - at.x, b.y - at.y)
		at = b
	check(lawn < straight * 1.2, "the lawn (%.1f) is about the straight line (%.1f)" % [lawn, straight])
	check(arc_len > lawn * 1.15, "and the edge (%.1f) is longer than the lawn" % arc_len)
	check(w != null, "the walk runs")
	_end(r)


# ------------------------------------------------------------------ 5.2

const HOLD: String = "HOLD THE LADDER. STAND STILL."
const CLOTH: String = "FOLLOW THE RED CLOTH FROM THE HOUSE TO THE COMMON PILE."
const FIELD: String = "GATHER SPENT BOLTS BELOW THE WALLS."
const PUG_AT: Array[float] = [23.5, 18.5]
const SAFE: Array[float] = [10.5, 22.5]


func _pug(r: Run) -> Actor:
	return r.scene.actor("errand52-2")


func _toll(r: Run) -> Toll.TollState:
	return _pug(r).foe.toll


## Waits out the toll's first countdown far from the pug, then looks for somewhere to stand where he sets off at once for a bolt
## in his yard: one within his reach, TARGET_MIN to SEEN from the dog and in the view, the dog between MIN and RANGE of him. Whether
## one was found (the toll has started, he stands there).
func _stage_toll(r: Run, w: WalkStep) -> bool:
	for k: int in int(Config.COMBAT.TOLL.FIRST / DT) + 20:
		_stand(r)
		_step(r)
	var map: GameMap = r.scene.world.map
	var pug_at: SvProjection.Vec2 = SvProjection.Vec2.new(_pug(r).gx, _pug(r).gy)
	var spare: Array[SvProjection.Vec2] = w._toll_spare()
	var view: Depth.Rect = r.scene.world.camera.view_rect()
	for q: SvProjection.Vec2 in spare:
		if JsMath.hypot(q.x - pug_at.x, q.y - pug_at.y) > Config.COMBAT.TOLL.REACH:
			continue
		for radius: float in [3.0, 3.6, 4.2]:
			for a: int in 16:
				var ang: float = a * PI / 8.0
				var x: float = q.x + JsMath.cos(ang) * radius
				var y: float = q.y + JsMath.sin(ang) * radius
				var d: float = JsMath.hypot(x - pug_at.x, y - pug_at.y)
				if d < Config.COMBAT.TOLL.MIN + 0.3 or d > Config.COMBAT.TOLL.RANGE - 0.2 or not map.is_walkable(floori(x), floori(y)):
					continue
				if map.circle_blocked(x, y, 0.4):
					continue
				var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
				var there: Depth.Rect = Depth.Rect.new(s.x - view.w / 2.0, s.y - view.h / 2.0, view.w, view.h)
				if Toll.toll_target(map, pug_at, SvProjection.Vec2.new(x, y), Toll.stores_in_view(spare, there)) == null:
					continue
				_put(r, x, y, 1)
				for k: int in 30:
					if _toll(r).phase != "ready":
						return true
					_step(r)
				_put(r, SAFE[0], SAFE[1], 60)
				pug_at = SvProjection.Vec2.new(_pug(r).gx, _pug(r).gy)
	return false


## Drives to the field's walk, the controls handed over.
func _at_field(r: Run) -> WalkStep:
	return _to_walk(r, FIELD, 14000, [])


func test_5_2_the_ladder_the_hold_and_the_cloth_run_with_no_foe_and_the_pile_is_the_objective() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, HOLD, 14000, [])
	check(w != null, "the hold begins")
	check(not w._def.has("fight"), "no foe in the hold: no toll over the ladder")
	for k: int in 60:
		_step(r)
	check(w.w.time > 0.8 and w.w.time < 1.2, "a second held still (%.2f)" % w.w.time)
	# Moving resets the timer; the warning comes once.
	for k: int in 12:
		_steer(r, scene.player.gx + 1.0, scene.player.gy, 0.9)
		_step(r)
	_stand(r)
	check(w.w.time < 0.3, "moving put the hold back (%.2f)" % w.w.time)
	for k: int in 12:
		_steer(r, scene.player.gx, scene.player.gy + 1.0, 0.9)
		_step(r)
	_stand(r)
	check_eq(_count_of(_noticed(scene), "IT WOBBLES! STAND STILL"), 1, "the wobble is told once")
	# Stopping elsewhere used to count as holding the ladder for the next climber.
	_put(r, 13.5, 5.5, 210)
	check(_walk(scene) == w, "standing away from the ladder for over three seconds does not clear the hold")
	check_near(w.w.time, 0.0, "the hold is empty away from the ladder")
	var pointer: Dictionary = (w._def["pointer"] as Callable).call(scene, w.w)
	var ladder: SvProjection.Vec2 = pointer["at"]
	check_near(ladder.x, 9.5, "back to the ladder (x)")
	check_near(ladder.y, 5.5, "back to the ladder (y)")
	_put(r, ladder.x, ladder.y, 1)
	check((w._def["pointer"] as Callable).call(scene, w.w) == null, "the return marker clears at the ladder")
	var held: int = 0
	for k: int in 400:
		_step(r)
		held += 1
		if _walk(scene) != w:
			break
	check(_walk(scene) != w, "three still seconds finish the hold")
	check(held >= int(2.9 / DT), "and not sooner (%d steps)" % held)
	var coins: float = float(scene.state["coins"])
	w = _next_walk(r, CLOTH)
	check(w != null, "the cloth walk begins")
	check(not w._def.has("fight"), "no foe on the cloth's way: no toll over the household cloth")
	for e: Array in scene.ran:
		check(not (e[0] == "CardStep" and str(e[1]).begins_with("THE COMMON PILE")), "no pile card")
	r.scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _walk(scene) != w, 6000, []), "the cloth walk ends")
	check(_said(scene).has("[A BOLT OF RED CLOTH]"), "the porter's red label was in view")
	check_eq(_flag(scene, "clothRoute"), true, "clothRoute")
	check_near(float(scene.state["coins"]) - coins, 5.0, "five coins at the pile")
	var got: Array[String] = _beats(scene)
	check(_in_order(got, ["HIS CROSS SNAGS / \"GET A MOVE ON!\"", "MiniGame", "HOLD STEADY. THE NEXT ONE IS SMALLER THAN YOU.", HOLD,
		"ZARA SURRENDERS / ", CLOTH]), "the ladder, the hold, the surrender, the cloth: %s" % str(got))
	_end(r)


func test_5_2_the_field_holds_26_bolts_24_beyond_the_pug_s_range_and_two_in_his_yard() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _at_field(r)
	check(w != null, "the field's walk begins")
	check(not (w._def["fight"] as Dictionary).has("swordCost"), "a sword on a stray costs no Grace")
	var lying: Array[SvProjection.Vec2] = _coins(w)
	check_eq(lying.size(), 26, "26 bolts lie")
	check_eq(float(w._def["need"]), 24.0, "24 to find")
	var pug: Actor = _pug(r)
	check(JsMath.hypot(pug.gx - PUG_AT[0], pug.gy - PUG_AT[1]) < 0.01, "the pug stands at the crossing")
	var yard: int = 0
	var outside: int = 0
	var sw: int = 0
	var se: int = 0
	var nearest: float = 99.0
	for q: SvProjection.Vec2 in lying:
		var d: float = JsMath.hypot(q.x - pug.gx, q.y - pug.gy)
		if d <= Config.COMBAT.TOLL.REACH:
			yard += 1
		else:
			outside += 1
			nearest = minf(nearest, d)
		if JsMath.hypot(q.x - 9.5, q.y - 30.5) < 9.0:
			sw += 1
		if JsMath.hypot(q.x - 44.5, q.y - 38.5) < 9.0:
			se += 1
	check_eq(yard, 2, "two bolts in his yard")
	check_eq(outside, 24, "the other 24 beyond it")
	check(nearest > Config.COMBAT.TOLL.RANGE + 0.5, "none of them within his range (nearest %.1f)" % nearest)
	check(sw >= 4 and se >= 4, "four lie by each hound that stands in a south corner (%d, %d)" % [sw, se])
	for q: Array in Ch5.YARD_BOLTS:
		var found: bool = false
		for b: SvProjection.Vec2 in lying:
			if JsMath.hypot(b.x - float(q[0]), b.y - float(q[1])) < 1e-6:
				found = true
		check(found, "the yard bolt (%.1f, %.1f) lies" % [float(q[0]), float(q[1])])
	# The safe bend: treats along the roads, none within his range, most of them laid.
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch5.FIELD_ARCS:
		if _treat_at(forage, q):
			laid += 1
			check(JsMath.hypot(q.x - pug.gx, q.y - pug.gy) > Config.COMBAT.TOLL.RANGE, "the arc point (%.1f, %.1f) is outside his range" % [q.x, q.y])
	print("METRIC 5.2 arcs: %d of %d laid, the stage holds %d treats" % [laid, Ch5.FIELD_ARCS.size(), forage._treats.size()])
	check(laid >= 8, "at least eight of the ten arc points are laid (%d)" % laid)
	# Each yard bolt can be gone for: from at least three of eight sides, a clear stand and a clear way for him.
	var map: GameMap = scene.world.map
	var pug_at: SvProjection.Vec2 = SvProjection.Vec2.new(pug.gx, pug.gy)
	for q: Array in Ch5.YARD_BOLTS:
		var bolt: SvProjection.Vec2 = SvProjection.Vec2.new(float(q[0]), float(q[1]))
		var sides: int = 0
		for a: int in 8:
			var ang: float = a * PI / 4.0
			var from: SvProjection.Vec2 = SvProjection.Vec2.new(bolt.x + JsMath.cos(ang) * 3.5, bolt.y + JsMath.sin(ang) * 3.5)
			if not map.is_walkable(floori(from.x), floori(from.y)):
				continue
			if Toll.toll_target(map, pug_at, from, [bolt] as Array[SvProjection.Vec2]) != null:
				sides += 1
		check(sides >= 3, "the yard bolt (%.1f, %.1f) can be gone for from %d of 8 sides" % [bolt.x, bolt.y, sides])
	_end(r)


func test_5_2_the_toll_stopped_by_a_bark_foiled_by_the_player_and_allowed_once() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _at_field(r)
	if w == null:
		_end(r)
		return
	var coins: float = float(scene.state["coins"])
	check_eq(_coins(w).size(), 26, "26 lie")
	# 1. a bark stops it.
	check(_stage_toll(r, w), "a place with a bolt to be gone for")
	var bait: SvProjection.Vec2 = SvProjection.Vec2.new(_toll(r).target.x, _toll(r).target.y)
	check_eq(_toll(r).phase, "go", "he trots to it")
	check(_said(scene).has(Errand.TOLL_LINES["go"]), "his demand is said: %s" % Errand.TOLL_LINES["go"])
	var stopped: bool = false
	for k: int in 400:
		var pug: Actor = _pug(r)
		if JsMath.hypot(pug.gx - scene.player.gx, pug.gy - scene.player.gy) > Config.COMBAT.BARK.RADIUS - 0.3:
			_steer(r, pug.gx, pug.gy)
		else:
			_stand(r)
			r.game.input.trigger("bark")
		_step(r)
		if _toll(r).phase == "ready" and _toll(r).t >= Config.COMBAT.TOLL.COOLDOWN - 0.5:
			stopped = true
			break
	check(stopped, "a bark stopped it")
	check_eq(w._combat.tolls_taken, 0.0, "no toll taken")
	check(w._toll_lies(bait), "the bolt he was gone for still lies: nothing lost")
	# 2. the player first: run to it.
	_put(r, SAFE[0], SAFE[1], 60 * 9)
	check(_stage_toll(r, w), "a second toll starts")
	var lying1: int = _coins(w).size()
	var col1: float = w.w.collected
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(_toll(r).target.x, _toll(r).target.y)
	var first: bool = false
	for k: int in 400:
		_steer(r, target.x, target.y)
		_step(r)
		if _toll(r).phase == "ready":
			first = true
			break
	check(first, "he is beaten to it: the toll ends")
	check_eq(w._combat.tolls_taken, 0.0, "no toll taken")
	check(w.w.collected >= col1 + 1.0, "the bolt is his, counted")
	check(not w._toll_lies(target), "and no longer lying")
	check_eq(_coins(w).size(), lying1 - int(w.w.collected - col1), "fewer lying, only because they were picked up")
	# 3. allowed: the second yard bolt, the one left, is taken and not counted for him.
	_put(r, SAFE[0], SAFE[1], 60 * 9)
	check(_stage_toll(r, w), "a third toll starts")
	var lying2: int = _coins(w).size()
	var col2: float = w.w.collected
	for k: int in 900:
		_stand(r)
		_step(r)
		if w._combat.tolls_taken > 0:
			break
	check_eq(w._combat.tolls_taken, 1.0, "the toll is taken")
	check_eq(_coins(w).size(), lying2 - 1, "one lost")
	check_near(w.w.collected, col2, "and nothing counted for him")
	check(_said(scene).has(Errand.TOLL_LINES["take"]), "THE USUAL APOLOGY.")
	# 4. the quota's arithmetic: what lies is enough, and he may take no more (the spare is down to KEEP).
	check(float(_coins(w).size()) >= 24.0 - w.w.collected, "the quota is still within reach: %d lie, %d to find" % [_coins(w).size(), int(24.0 - w.w.collected)])
	check(not Toll.toll_allowed(Toll.spare_for(float(_coins(w).size()), 24.0, w.w.collected), 1.0), "no second toll")
	# The purse and the Treats were never in his reach.
	check_near(float(scene.state["coins"]), coins, "the purse is as it was")
	# 5. the last legal pickup completes the walk.
	var got: int = 0
	for q: SvProjection.Vec2 in _coins(w):
		if w.w.collected >= 24.0 or _walk(scene) != w:
			break
		_put(r, q.x, q.y, 3)
		got += 1
	check(w.w.collected >= 24.0 or _walk(scene) != w, "the quota is reached from what is left (%d picked)" % got)
	_end(r)


## The wide route: every bolt beyond his range, the yard left alone, and the pug never starts a toll; the walk is done.
func test_5_2_a_wide_route_meets_no_toll_and_completes_the_walk() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _at_field(r)
	if w == null:
		_end(r)
		return
	var pug: Actor = _pug(r)
	var wide: Array[SvProjection.Vec2] = []
	for q: SvProjection.Vec2 in _coins(w):
		if JsMath.hypot(q.x - pug.gx, q.y - pug.gy) > Config.COMBAT.TOLL.REACH:
			wide.append(q)
	check_eq(wide.size(), 24, "24 bolts outside the yard")
	for k: int in int(Config.COMBAT.TOLL.FIRST / DT) + 20:
		_stand(r)
		_step(r)
	var started: bool = false
	for q: SvProjection.Vec2 in wide:
		if _walk(scene) != w:
			break
		_put(r, q.x, q.y, 3)
		if _toll(r).phase != "ready":
			started = true
	check(not started, "no toll started on the wide route")
	check_eq(w._combat.tolls_taken, 0.0, "none taken")
	check(w.w.collected >= 24.0 or _walk(scene) != w, "the 24 are enough: the walk is done (%d)" % int(w.w.collected))
	_end(r)


func test_5_2_the_field_is_entered_with_one_line_one_notice_and_the_toll_lines_are_the_errands() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	check(_drive(r, func() -> bool: return _finished(r), 30000, []), "5.2 finishes")
	var got: Array[String] = _beats(scene)
	check(_in_order(got, [CLOTH, "BARK OR USE THE SWORD. THE POPE SAID NOTHING ABOUT DOGS.", FIELD,
		"WE SHOOT THEM AGAIN. AT WHOMEVER THE DOGE NAMES.", "THERE WAS A CLOTH, AND I WATCHED IT ALL THE WAY."]),
		"the cloth, Confusione, the field, Pierre's last line and the memory, in order: %s" % str(got))
	check(scene.noticed.has("FETCH THE SPENT BOLTS. WE CANNOT AFFORD NEW ONES."), "the order is read in motion")
	for gone: String in ["THE COMMON PILE / ONE BOLT OF CLOTH, FROM A HOUSE TO THE PILE", "BELOW THE WALLS / THE SIEGE HAS LEFT THE GROUND BRISTLING WITH QUARRELS",
			"AMONG THE STRAYS, THE PUG FROM THE LAWN. THE POPE SAID NOTHING ABOUT HIM EITHER."]:
		check(not got.has(gone), "cut: " + gone)
	# The dream's demand: mock politeness; the lawn's short one is the lawn's (VOICE.md). Nothing shared changed.
	check_eq(Errand.TOLL_LINES["go"], "SIGNOR VILLANO. YOU KNOW THE TOLL.", "the errands' demand")
	_end(r)


# ------------------------------------------------------------------ 5.3

const CLAIMS: String = "HEAR THE ABBOT, MARSHAL AND VENETIAN."
const OWE: String = "SO, BROTHER. WHO DO WE OWE?"
const BRAWL: String = "GET HOME THROUGH THE BRAWL. SWORD HITS COST GRACE."
const TORN: String = "BRING BACK THE CROSSES. SWORD HITS COST GRACE."
const CLAIM_SPOTS: Array = [[13.5, 13.5], [6.5, 9.5], [9.5, 7.5]]
const CLAIM_CARDS: Array[String] = [
	"THE ABBOT / \"YOU OWE THE POPE AN APOLOGY. YOU OWE THIS CITY MORE.\"",
	"THE MARSHAL / \"YOU OWE THE HOST. IF WE SCATTER, NOBODY GETS ANYWHERE.\"",
	"A VENETIAN / \"YOU OWE US THIRTY-SIX THOUSAND MARKS. THE REST IS SERMONS.\"",
]
const JACK_PLAZA: Array[float] = [25.5, 29.5]


func _knight_state() -> Dictionary:
	var state: Dictionary = CampaignRules.new_campaign()
	(state["abilities"] as Array).append("knight")
	return state


## The question `prompt` as it shows with `pick` forced: the meters before and after.
func _pick_at(n: int, prompt: String, pick: int, state: Dictionary = {}) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, n, state)
	var out: Dictionary = {}
	check(_drive(r, func() -> bool:
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.AskStep and str(cur.get("_prompt")) == prompt and str(cur.get("_phase")) == "choosing", 9000, []), "the question is shown")
	var ask: Step = _inner(scene)
	var names: Array[String] = ["sentiment", "standing", "grace", "supervillained"]
	var before: Dictionary = {}
	for k: String in names:
		before[k] = _meter(scene, k)
	r.scene.pilot = null
	_stand(r)
	ask.set("_forced", pick)
	for k: int in 60:
		_step(r)
		if _inner(scene) != ask:
			break
	var after: Dictionary = {}
	for k: String in names:
		after[k] = _meter(scene, k)
	out["delta"] = {}
	for k: String in names:
		out["delta"][k] = float(after[k]) - float(before[k])
	out["flags"] = (scene.state["flags"] as Dictionary).duplicate()
	r.scene.pilot = r.pilot_on
	for k: int in 200:
		_step(r)
	out["said"] = _texts(scene)
	_end(r)
	return out


func test_5_3_every_claim_is_heard_whichever_is_last_and_before_the_question() -> void:
	for first: int in 3:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 3)
		var w: WalkStep = _to_walk(r, CLAIMS, 4000, [])
		check(w != null, "the claims' walk begins (first %d)" % first)
		_put(r, float(CLAIM_SPOTS[first][0]), float(CLAIM_SPOTS[first][1]), 3)
		r.scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _inner(scene) is DialogueSteps.AskStep, 6000, []), "the question comes (first %d)" % first)
		var at_ask: int = scene.ran.size()
		var cards: Array[String] = []
		for e: Array in scene.ran:
			if e[0] == "CardStep":
				cards.append(str(e[1]))
		for c: String in CLAIM_CARDS:
			check(cards.has(c), "first %d: heard %s" % [first, c])
		var asked: int = _texts(scene).find(OWE)
		check(asked >= 0 and asked == at_ask - 1, "first %d: the question follows the last claim" % first)
		_end(r)


func test_5_3_each_answer_pays_what_it_paid_and_sets_who_is_owed() -> void:
	var pope: Dictionary = _pick_at(3, OWE, 0)
	check_eq(pope["delta"]["grace"], 5.0, "pope: +5 Grace")
	check_eq(pope["delta"]["standing"], -3.0, "pope: -3 Standing")
	check_eq(pope["flags"].get("zaraOwe"), "pope", "pope: the flag")
	check((pope["said"] as Array).has("THEN WE HAVE ALREADY FAILED TO PAY. GOOD TO KNOW."), "pope: her answer")
	var host: Dictionary = _pick_at(3, OWE, 1)
	check_eq(host["delta"]["standing"], 4.0, "host: +4 Standing")
	check_eq(host["delta"]["grace"], 0.0, "host: Grace unchanged")
	check_eq(host["flags"].get("zaraOwe"), "host", "host: the flag")
	check((host["said"] as Array).has("THE MARSHAL WILL BE PLEASED."), "host: her answer, short")
	var debt: Dictionary = _pick_at(3, OWE, 2)
	check_eq(debt["delta"]["supervillained"], 2.0, "debt: +2 Supervillained")
	check_eq(debt["delta"]["grace"], -3.0, "debt: -3 Grace")
	check_eq(debt["flags"].get("zaraOwe"), "debt", "debt: the flag")
	check((debt["said"] as Array).has("AT LEAST MONEY CAN BE COUNTED."), "debt: her answer")


func test_5_3_a_landed_sword_costs_one_grace_in_both_fights_and_a_bark_none() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	var w: WalkStep = _to_walk(r, BRAWL, 14000, [0])
	check(w != null, "the brawl's walk begins")
	check(scene.knighted, "he is knighted: the sword and the shield are his")
	check(JsMath.hypot(0.0, 0.0) == 0.0 and (w._def["fight"] as Dictionary)["swordCost"] == {"grace": -1.0}, "the fight's price is one Grace a blow")
	# The warning is on the objective and said before the walk: the fight's first strike comes after both.
	check(_texts(scene).has("BARK OR SHIELD. EVERY SWORD HIT COSTS GRACE."), "Confusione's warning came first")
	var b1: Actor = scene.actor("b1")
	var g0: float = _meter(scene, "grace")
	scene.player.set_grid_position(b1.gx - 0.9, b1.gy)
	check(w._combat.bark(scene), "a bark")
	check_near(_meter(scene, "grace"), g0, "a bark costs no Grace")
	for k: int in 80:
		_stand(r)
		_step(r)
	scene.player.set_grid_position(b1.gx - 0.9, b1.gy)
	var g1: float = _meter(scene, "grace")
	check(w._combat.strike(scene), "a sword swing")
	check_near(_meter(scene, "grace"), g1 - 1.0, "a landed blow costs one Grace in the brawl")
	# The crosses' walk: the same price.
	w = _next_walk(r, TORN, 14000)
	check(w != null, "the crosses' walk begins")
	check_eq(((w._def["fight"] as Dictionary)["swordCost"] as Dictionary), {"grace": -1.0}, "its price is one Grace a blow too")
	var venetian: Actor = scene.actor("errand53-1")
	var g2: float = _meter(scene, "grace")
	scene.player.set_grid_position(venetian.gx - 0.9, venetian.gy)
	check(w._combat.bark(scene), "a bark")
	check_near(_meter(scene, "grace"), g2, "a bark costs no Grace")
	for k: int in 80:
		_stand(r)
		_step(r)
	scene.player.set_grid_position(venetian.gx - 0.9, venetian.gy)
	var g3: float = _meter(scene, "grace")
	check(w._combat.strike(scene), "a sword swing")
	check_near(_meter(scene, "grace"), g3 - 1.0, "a landed blow costs one Grace at dawn too")
	check(_texts(scene).has("TORN CROSSES, BROTHER. EVERY ONE OF THEM WAS A VOW."), "the vow line came before the walk")
	check(scene.noticed.has("BRING THEM BACK TO SEW. SWORD HITS STILL COST GRACE."), "and the order in motion")
	_end(r)


func test_5_3_the_dawn_crosses_lie_along_two_sides_of_the_fight_with_a_treat_way_round() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	var w: WalkStep = _to_walk(r, TORN, 20000, [0])
	check(w != null, "the crosses' walk begins")
	var lying: Array[SvProjection.Vec2] = _coins(w)
	check_eq(lying.size(), 34, "34 crosses lie")
	check_eq(float(w._def["need"]), 30.0, "30 to find")
	var map: GameMap = scene.world.map
	var reach: PackedInt32Array = map.bfs(floori(scene.player.gx), floori(scene.player.gy))
	var authored: Array[SvProjection.Vec2] = []
	for q: Array in Ch5.SQUARE_CROSSES:
		var at: SvProjection.Vec2 = SvProjection.Vec2.new(float(q[0]), float(q[1]))
		authored.append(at)
		var found: bool = false
		for b: SvProjection.Vec2 in lying:
			if JsMath.hypot(b.x - at.x, b.y - at.y) < 1e-6:
				found = true
		check(found, "the cross at (%.1f, %.1f) lies" % [at.x, at.y])
		check(reach[map.index(floori(at.x), floori(at.y))] >= 0, "and can be reached from where he stands")
		check(map.is_walkable(floori(at.x), floori(at.y)) and map.prop_at(floori(at.x), floori(at.y)) == null, "on open ground")
		# Along the north avenue (rows 10 and 11) or the east one (columns 43 and 44).
		check((floori(at.y) == 10 or floori(at.y) == 11) or (floori(at.x) == 43 or floori(at.x) == 44), "on one of the two avenues")
	var least: float = 99.0
	for a: int in authored.size():
		for b: int in range(a + 1, authored.size()):
			least = minf(least, JsMath.hypot(authored[a].x - authored[b].x, authored[a].y - authored[b].y))
	check(least >= 3.9, "spread, not a heap: the nearest two are %.2f apart" % least)
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch5.STREET_ARCS:
		if _treat_at(forage, q):
			laid += 1
			check(JsMath.hypot(q.x - JACK_PLAZA[0], q.y - JACK_PLAZA[1]) > Config.COMBAT.CUT_OFF.MAX + 0.5, "the arc point (%.1f, %.1f) is outside Jack's run" % [q.x, q.y])
	print("METRIC 5.3 arcs: %d of %d laid, the stage holds %d treats" % [laid, Ch5.STREET_ARCS.size(), forage._treats.size()])
	check(laid >= 8, "at least eight of the ten arc points are laid (%d)" % laid)
	_end(r)


func test_5_3_the_ordinary_run_in_order_with_the_cut_lines_gone() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	check(_drive(r, func() -> bool: return _finished(r), 30000, [0]), "5.3 finishes")
	var got: Array[String] = _beats(scene)
	check(_in_order(got, [CLAIMS, OWE, "THEN WE HAVE ALREADY FAILED TO PAY. GOOD TO KNOW.", "BARK OR SHIELD. EVERY SWORD HIT COSTS GRACE.", BRAWL,
		"DAWN / ", "TORN CROSSES, BROTHER. EVERY ONE OF THEM WAS A VOW.", TORN, "(SEWING) THIRTY CROSSES. WHO KNOWS WHOSE BACKS?",
		"A WEEK LATER / PEACE IN THE STREETS. NONE WITH THE DEBT.", "THERE WERE THREE DEBTS, AND I COULD ONLY PAY ONE."]),
		"the claims, the question, the warning, the brawl, dawn, the vow, the crosses, the sewing, the week, the memory: %s" % str(got))
	for gone: String in ["BROTHER, THE VENETIANS AND OUR PEOPLE ARE FIGHTING IN THE STREETS. AND EVERYONE HAS AN OPINION ABOUT WHAT WE OWE.",
			"THE POPE FORBADE US TO DRAW ON CHRISTIANS, BROTHER. A BARK, A SHIELD. NOT THE SWORD."]:
		check(not got.has(gone), "cut: " + gone)
	# The first thing met is the walk among the three.
	check_eq(got[0], CLAIMS, "no line before the walk")
	_end(r)


# ------------------------------------------------------------------ 5.4

const LETTER_LINE: String = "THERE WAS A LETTER, AND IT SAID WHAT I READ. THE ANSWER SAID TWO THINGS."
const ENVOY: String = "READ IT ALOUD. YOUR VOICE IS THE BIGGEST THING ABOUT YOU."
const BARONS: Dictionary = {
	"honest": "THE BARONS WINCED AT EVERY WORD.",
	"mixed": "THE BARONS NODDED AT HALF. ROME WILL READ IT ALL.",
	"excusing": "THE BARONS NODDED. NOBODY DID ANYTHING.",
}


func _button(game: WordGames.WordGame, id: String) -> ButtonList.ListButton:
	for b: ButtonList.ListButton in game.buttons:
		if b.id == id:
			return b
	return null


## A tap on the button `id` of the letter (waiting out the guard), then a few steps.
func _tap_button(r: Run, game: WordGames.LetterGame, id: String) -> void:
	for k: int in 200:
		if game.guard_t <= 0.0:
			break
		_step(r)
	var b: ButtonList.ListButton = _button(game, id)
	check(b != null, "the button " + id)
	if b == null:
		return
	r.game.input.push_tap(b.x + b.w / 2.0, b.y + b.h / 2.0)
	for k: int in 6:
		_step(r)


func _letter_game(scene: StoryScene) -> WordGames.LetterGame:
	var cur: Step = _inner(scene)
	if cur is MiniGame.MiniGameStep and (cur as MiniGame.MiniGameStep).game is WordGames.LetterGame:
		return (cur as MiniGame.MiniGameStep).game as WordGames.LetterGame
	return null


## 5.4 played with the letter `picks` written at the table (one send, or `revise` first: a draft sent, written again with these words,
## sent again), the meters before and after.
func _write_letter(picks: Array, sentiment: float = -1.0, revise: bool = false) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	check(_drive(r, func() -> bool: return _letter_game(scene) != null, 3000, []), "the table opens")
	var game: WordGames.LetterGame = _letter_game(scene)
	r.scene.pilot = null
	_stand(r)
	if sentiment >= 0.0:
		(scene.state["meters"] as Dictionary)["sentiment"] = sentiment
	var before: Dictionary = {"grace": _meter(scene, "grace"), "standing": _meter(scene, "standing"), "sentiment": _meter(scene, "sentiment")}
	if revise:
		# The first draft goes out and comes back; the words are changed; then it is accepted once.
		_tap_button(r, game, "send")
		check_eq(game._s.phase, "answer", "the draft is sent")
		_tap_button(r, game, "again")
		check_eq(game._s.phase, "write", "and written again")
	for k: int in picks.size():
		game._s.picks[k] = float(picks[k])
	game.rebuild()
	_tap_button(r, game, "send")
	check_eq(game._s.phase, "answer", "the letter is sent")
	check(game._answer().contains("THE MARSHAL SAYS THE POPE HAS ABSOLVED THE PILGRIMS. THE CAMP SAYS THE LETTERS ABSOLVE EVERYONE, THE VENETIANS TOO."),
		"the answer from Rome names both accounts")
	var sent: float = game._s.sent
	_tap_button(r, game, "accept")
	for k: int in 30:
		_step(r)
	var out: Dictionary = {"sent": sent, "letter": _flag(scene, "letter"), "tone": _flag(scene, "letterTone"),
		"grace": _meter(scene, "grace") - float(before["grace"]), "standing": _meter(scene, "standing") - float(before["standing"]),
		"noticed": _noticed(scene)}
	r.scene.pilot = r.pilot_on
	_drive(r, func() -> bool: return _finished(r), 3000, [])
	out["texts"] = _texts(scene)
	out["finished"] = _finished(r)
	_end(r)
	return out


func test_5_4_the_table_has_every_word_and_each_letter_pays_its_tone_and_names_its_cause() -> void:
	# Every selectable word is kept.
	var words: Array = []
	for slot: Dictionary in WordGames.LETTER_SLOTS:
		words.append([slot["before"], slot["options"]])
	check_eq(words, [["HOLY FATHER, AT ZARA WE ", ["WERE COMPELLED", "TOOK THE CITY", "CORRECTED THE CITY", "STAYED A WHILE"]],
		[", BY ", ["NECESSITY", "OUR DEBT TO VENICE", "THE WINTER", "A MISUNDERSTANDING"]],
		[". WE ARE ", ["PENITENT", "DEEPLY SORRY", "AVAILABLE FOR PENANCE", "STILL PILGRIMS"]]], "the table's words")
	# honest: all three own what was done; the cause named.
	var honest: Dictionary = _write_letter([1, 1, 0])
	check_eq(honest["tone"], "honest", "honest: the tone")
	check_eq(honest["letter"], "named", "honest: the debt named")
	check_near(float(honest["grace"]), 4.0, "honest: +4 Grace")
	check_near(float(honest["standing"]), -2.0, "honest: -2 Standing")
	check(honest["noticed"].has("AN HONEST LETTER"), "honest: its notice")
	# The cause alone sets `letter`: the debt named in a letter that is only mixed...
	var named_mixed: Dictionary = _write_letter([0, 1, 3])
	check_eq(named_mixed["letter"], "named", "named, mixed: the cause owns it")
	check_eq(named_mixed["tone"], "mixed", "named, mixed: the tone is the whole letter's")
	check_near(float(named_mixed["grace"]), 2.0, "mixed: +2 Grace")
	check_near(float(named_mixed["standing"]), 0.0, "mixed: Standing unchanged")
	# ...and necessity pleaded in a letter that is mixed too: the two flags move apart.
	var necessity_mixed: Dictionary = _write_letter([1, 0, 0])
	check_eq(necessity_mixed["letter"], "necessity", "necessity, mixed: the cause excuses it")
	check_eq(necessity_mixed["tone"], "mixed", "necessity, mixed: the tone")
	var excusing: Dictionary = _write_letter([0, 0, 3])
	check_eq(excusing["tone"], "excusing", "excusing: no word owns it")
	check_eq(excusing["letter"], "necessity", "excusing: necessity")
	check_near(float(excusing["grace"]), 1.0, "excusing: +1 Grace")
	check_near(float(excusing["standing"]), 2.0, "excusing: +2 Standing")
	# After the reading: one reaction for the tone, then the two incompatible reports, then the memory.
	for pair: Array in [[honest, "honest"], [named_mixed, "mixed"], [necessity_mixed, "mixed"], [excusing, "excusing"]]:
		var texts: Array = (pair[0] as Dictionary)["texts"]
		var tone: String = str(pair[1])
		check(texts.has(BARONS[tone]), "%s: the envoy's reaction" % tone)
		for other: String in BARONS:
			if other != tone:
				check(not texts.has(BARONS[other]), "%s: not %s's" % [tone, other])
		var at: int = texts.find(BARONS[tone])
		check_eq(texts.slice(at + 1, at + 5), ["THE POPE ABSOLVED THE PILGRIMS.", "EVERYONE IS ABSOLVED. EVEN THE VENETIANS, THEY SAY.", "WE CAN WAIT.",
			LETTER_LINE], "%s: both absolutions, the Doge, the memory" % tone)
		check_eq(texts[0], ENVOY, "%s: the envoy's one invitation opens the table" % tone)
		check((pair[0] as Dictionary)["finished"], "%s: the scene ends" % tone)


func test_5_4_a_draft_sent_back_and_rewritten_pays_once_and_low_sentiment_changes_nothing() -> void:
	var revised: Dictionary = _write_letter([1, 1, 1], -1.0, true)
	check_eq(revised["sent"], 2.0, "two letters sent")
	check_eq(revised["tone"], "honest", "the second draft is the letter")
	check_near(float(revised["grace"]), 4.0, "paid once, for the letter sent last")
	var broke: Dictionary = _write_letter([1, 1, 0], 0.0)
	check_eq(broke["tone"], "honest", "no Sentiment: the same letter")
	check_near(float(broke["grace"]), 4.0, "and the same pay")
	check(broke["finished"], "and the scene ends")


# ------------------------------------------------------------------ 5.5

const SAIL: String = "TAKE THE SAIL TO THE STOREHOUSE."
const CHALK: String = "CHALK THE DEBT ON THE BOARD."
const STUB_WALK: String = "LOOK AT THE STUB OR RETURN TO CAMP."
const BOARD_CARD: String = "JERUSALEM / 36,000 OWED. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA."
const BOARD_LINE: String = "THERE WAS A BOARD, AND JERUSALEM WAS AT THE TOP OF IT."
const BOARD_AT: Array[float] = [9.5, 7.5]


func _dist_to_segment(p: SvProjection.Vec2, a: SvProjection.Vec2, b: SvProjection.Vec2) -> float:
	var dx: float = b.x - a.x
	var dy: float = b.y - a.y
	var t: float = clampf(((p.x - a.x) * dx + (p.y - a.y) * dy) / (dx * dx + dy * dy), 0.0, 1.0)
	return JsMath.hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))


func test_5_5_the_sail_is_in_hand_the_board_is_named_only_at_the_chalk_and_the_stub_is_off_the_way() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	var w: WalkStep = _to_walk(r, SAIL, 2000, [])
	check(w != null, "the sail's walk is the first thing")
	check_eq(_carried(scene), "THE LAST ROLLED SAIL", "the sail is in hand from the first step")
	check(_said(scene).has("NOBODY SAILS IN WINTER."), "the sailmaker says his winter line over him")
	check(not _texts(scene).has("THE LAST SAIL. NOBODY SAILS IN WINTER. TAKE IT TO THE STOREHOUSE."), "and not as a line to read first")
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	var stub: SvProjection.Vec2 = SvProjection.Vec2.new(float(Ch5.STUB_AT[0]), float(Ch5.STUB_AT[1]))
	for q: SvProjection.Vec2 in Ch5.CAMP_ARCS:
		if _treat_at(forage, q):
			laid += 1
			check(JsMath.hypot(q.x - stub.x, q.y - stub.y) < 5.0, "the arc point (%.1f, %.1f) bends towards the stub" % [q.x, q.y])
	print("METRIC 5.5 arcs: %d of %d laid, the stage holds %d treats" % [laid, Ch5.CAMP_ARCS.size(), forage._treats.size()])
	check(laid >= 4, "at least four of the five arc points are laid (%d)" % laid)
	r.scene.pilot = r.pilot_on
	w = _next_walk(r, CHALK, 6000)
	check(w != null, "the board is the next objective")
	check(not w._def.has("survive"), "the board is an action, with no survival timer")
	check_eq(_carried(scene), "", "the sail is dropped")
	for e: Array in scene.ran:
		check(e[0] != "CardStep", "no card yet: the board's heading is not shown")
	# Walking up to the board and away, a press from afar: nothing advances.
	_put(r, BOARD_AT[0], BOARD_AT[1] + 1.0, 30)
	check(_walk(scene) == w, "standing by the board does not end the walk")
	_put(r, BOARD_AT[0], BOARD_AT[1] + 4.0, 10)
	r.game.input.trigger("action")
	for k: int in 20:
		_step(r)
	check(_walk(scene) == w, "CHALK from a distance does nothing")
	check(not _has_shown(scene, "JERUSALEM"), "and the heading is not shown")
	# Beside it: the chalk, then the heading.
	_put(r, BOARD_AT[0], BOARD_AT[1] + 1.0, 5)
	r.game.input.trigger("action")
	check(_drive(r, func() -> bool: return _inner(scene) is CardSteps.CardStep, 300, []), "CHALK beside the board shows the heading")
	var card: Step = _inner(scene)
	check_eq(str(card.get("_big")), "JERUSALEM", "JERUSALEM")
	check_eq(str((card.get("_opts") as Dictionary).get("above")), "SOMEONE HAS ALREADY WRITTEN", "under the caption the board already carried")
	_end(r)


func test_5_5_the_stub_lies_off_both_required_legs_and_is_played_by_a_press_not_a_stop() -> void:
	var stub: SvProjection.Vec2 = SvProjection.Vec2.new(float(Ch5.STUB_AT[0]), float(Ch5.STUB_AT[1]))
	var board: SvProjection.Vec2 = SvProjection.Vec2.new(BOARD_AT[0], BOARD_AT[1])
	var storehouse: SvProjection.Vec2 = SvProjection.Vec2.new(12.5, 10.5)
	var camp: SvProjection.Vec2 = SvProjection.Vec2.new(9.5, 13.5)
	check(_dist_to_segment(stub, storehouse, board) >= 3.0, "the stub is 3 tiles from the way storehouse -> board (%.1f)" % _dist_to_segment(stub, storehouse, board))
	check(_dist_to_segment(stub, board, camp) >= 3.0, "and from the way board -> camp (%.1f)" % _dist_to_segment(stub, board, camp))
	# Walked past: the scene ends at camp, the stub unplayed.
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	var w: WalkStep = _to_walk(r, STUB_WALK, 9000, [])
	check(w != null, "the stub's walk begins after the chalk")
	check(JsMath.hypot(scene.player.gx - board.x, scene.player.gy - board.y) < 3.0, "he is at the board")
	var map: GameMap = scene.world.map
	check(map.is_walkable(floori(stub.x), floori(stub.y)) and map.prop_at(floori(stub.x), floori(stub.y)) == null, "the stub lies on open ground")
	var bend: SvProjection.Vec2 = SvProjection.Vec2.new(6.0, 9.5)
	check(CutOff.clear_way(map, board, bend) and CutOff.clear_way(map, bend, stub), "and can be walked to from the board (one bend round the tree)")
	var played_far: bool = (w._def["onPerform"] as Callable).call(scene, w.w, "scene")
	check(not played_far, "a press at the board plays nothing")
	_put(r, stub.x + 0.5, stub.y, 3)
	check((w._def["onPerform"] as Callable).call(scene, w.w, "scene"), "a press beside it plays the chalk")
	check(((scene.state["band"] as Dictionary)["found"] as Array).has("last-chalk"), "the last chalk is found")
	check(_walk(scene) == w, "and the walk goes on")
	_end(r)
	# The camp ends it, with no stop at the stub.
	var q: Run = _begin()
	var s2: LogScene = _scene(q, 5)
	var w2: WalkStep = _to_walk(q, STUB_WALK, 9000, [])
	check(w2 != null, "again: the stub's walk begins")
	_put(q, camp.x, camp.y, 3)
	q.scene.pilot = q.pilot_on
	check(_drive(q, func() -> bool: return _finished(q), 900, []), "reaching camp ends the scene")
	check(not ((s2.state["band"] as Dictionary)["found"] as Array).has("last-chalk"), "the stub unplayed, nothing lost")
	check(_texts(s2).has(BOARD_LINE), "and the board is remembered")
	_end(q)


func test_5_5_the_ordinary_run_in_order() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	check(_drive(r, func() -> bool: return _finished(r), 12000, []), "5.5 finishes")
	var got: Array[String] = _beats(scene)
	check_eq(got, [SAIL, CHALK, BOARD_CARD, STUB_WALK, BOARD_LINE], "the sail, the board, the heading, the way back, the memory: %s" % str(got))
	for gone: String in ["THE WINTER CAMP / THE STREET WHERE THE GOODS WERE COUNTED"]:
		check(not got.has(gone), "cut: " + gone)
	_end(r)


# ------------------------------------------------------------------ text fit

func test_the_new_cards_and_notices_fit_the_view_upright_and_sideways() -> void:
	var cards: Array = [
		["HIS CROSS SNAGS", "\"GET A MOVE ON!\""],
		["ZARA SURRENDERS", ""],
		["THE SIEGE BEGINS", "SOME LORDS CAMP APART."],
		["DAWN", ""],
		["A WEEK LATER", "PEACE IN THE STREETS. NONE WITH THE DEBT."],
		["JERUSALEM", "36,000 OWED. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA."],
	]
	var r: Run = _begin()
	for v: Array in VIEWS:
		for c: Array in cards:
			var layer: CardLayer = CardLayer.new()
			layer.layout(float(v[0]), float(v[1]))
			layer.show_card(str(c[0]), str(c[1]))
			var label: String = "%dx%d %s" % [int(v[0]), int(v[1]), str(c[0])]
			var top: float = layer.big.position.y - layer.big.text_height / 2.0
			check(top >= 0.0, "%s: not over the top (%.0f)" % [label, top])
			var bottom: float = layer.big.position.y + layer.big.text_height / 2.0
			if str(c[1]) != "":
				bottom = layer.small.position.y + layer.small.text_height
			check(bottom < float(v[1]), "%s: inside the view (%.0f of %.0f)" % [label, bottom, float(v[1])])
			check(bottom < layer.tap.position.y, "%s: above the TAP line (%.0f < %.0f)" % [label, bottom, layer.tap.position.y])
			layer.root.free()
	_end(r)
	for v: Array in VIEWS:
		var q: Run = _begin()
		var scene: LogScene = _scene(q, 2, {}, float(v[0]), float(v[1]))
		for text: String in ["FETCH THE SPENT BOLTS. WE CANNOT AFFORD NEW ONES.", "BRING THEM BACK TO SEW. SWORD HITS STILL COST GRACE."]:
			scene.notice(text, Config.C.yellow)
			for k: int in 3:
				_step(q)
			var tall: float = scene.notices_bottom
			if float(v[0]) < float(v[1]):
				check(tall < float(v[1]) * 0.5, "%dx%d: %s keeps the upper half (%.0f px)" % [int(v[0]), int(v[1]), text, tall])
		_end(q)


# ------------------------------------------------------------------ the split


## One whole run of each of the five scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## mini-games' seconds, the seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and
## their words, the Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. Run only with SV_SPLIT=1 in the
## environment (SV_ONLY=n for one scene).
func test_the_split_of_each_scenes_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var only: String = OS.get_environment("SV_ONLY")
	for n: int in [1, 2, 3, 4, 5]:
		if only != "" and only != str(n):
			continue
		var r: Run = _begin()
		# SV_KNIGHT=1: the campaign as the whole run has it by level 5 (armed: the sword and the shield are his), as the playtest plays.
		var scene: LogScene = _scene(r, n, _knight_state() if OS.get_environment("SV_KNIGHT") != "" else {})
		var done: bool = _drive(r, func() -> bool: return _finished(r), 60000, [0, 0])
		check(done, "5.%d finishes" % n)
		var says: int = 0
		var cards: int = 0
		var asks: int = 0
		var words: int = 0
		for e: Array in scene.ran:
			if e[0] == "SayStep":
				says += 1
				words += _words(str(e[1]))
			elif e[0] == "CardStep":
				cards += 1
				words += _words(str(e[1]).replace(" / ", " "))
			elif e[0] == "AskStep":
				asks += 1
				words += _words(str(e[1]))
		print("SPLIT 5.%d: walk %.1f s, games %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d" % [
			n, r.active * DT, r.played * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene)])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 5.%d: %s" % [n, " | ".join(parts)])
		_end(r)
