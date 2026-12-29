extends TestCase
## Godot-only (SV-Bowl prompt 08, Pierre and the city): scenes 7.1 to 7.3 as the player plays them, the real scripts on real stages with
## scripted input (the model is test_winter.gd: the stick through `input.override`, presses through `input.trigger`, the
## autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log quotes;
## the checks do not depend on them. SV_SLOW=1 runs the whole-scene checks, SV_SPLIT=1 the autopilot's split measurement.
const SCRATCH: String = "user://test-storage/pierre/"
const DT: float = 1.0 / 60.0
const CAST: Array[String] = ["zampano", "bagnaskiz", "sbrimbrulon", "jack", "watson", "confusione", "professor", "crowdA",
	"crowdB", "crowdC", "santina", "gomona", "menomale", "fulk", "pilgrim", "clerk", "marquis", "knight", "hound", "bagnaskizMarshal",
	"sbrimbrulonKnight", "zampanoKnight", "venetian", "doge", "watson", "niketas", "varangian", "bagnaskizEmperor", "jackKnight",
	"cook", "greek", "prince"]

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

	func say_over(a: Actor, text: String, color: String = Config.C.white) -> void:
		said.append([text, a.gx, a.gy, color])
		super.say_over(a, text, color)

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


## Scene 7.`n` (1 to 3), made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0, level: int = 7) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[level - 1]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[n - 1]
	check_eq(sub.id, "%d.%d" % [level, n], "the sub-level")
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



func _knight_state() -> Dictionary:
	var state: Dictionary = CampaignRules.new_campaign()
	(state["abilities"] as Array).append("knight")
	return state



# ------------------------------------------------------------------ 7.1

const LOOK: String = "LOOK AT WALLS, ROOFS AND DOMES."
const NIKETAS_CARD: String = "NIKETAS CHONIATES / THE CITY'S HISTORIAN"
const FAIR: String = "FROM OUR ROOFS THEY LOOK LIKE A FAIR THAT HAS LOST ITS WAY."
const BRINGING: String = "WHO ARE THEY BRINGING US?"
const ROW: String = "ROW THE YOUNG ALEXIOS ALONG THE WALLS"
const BOY: String = "WHO IS THAT BOY? WE ROMANS HAVE AN EMPEROR."
const PRINCE_MEMORY: String = "THERE WAS A PRINCE, AND NOBODY HAD EVER SEEN HIM."
const MARVELS: Array = [
	["THE GREAT WALLS", "TOWER AFTER TOWER, AS FAR AS THE SEA"],
	["THE CITY OF ROOFS", "EVERY ROOF IS FULL OF PEOPLE STARING BACK"],
	["THE GOLDEN DOMES", "THEY SHINE EVEN WHEN THE SUN DOES NOT"],
]


## Where the three marvels of 7.1 are (grid), in MARVELS' order.
func _marvel_spots(scene: StoryScene) -> Array[SvProjection.Vec2]:
	return [Ch7.CITY_SPOTS["walls71"], Ch7.CITY_SPOTS["roofs71"], scene.marker("4")]


func test_7_1_opens_on_the_camp_view_at_once_and_the_cut_cards_and_lines_are_gone() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	r.scene.pilot = null
	for k: int in 3:
		_step(r)
	var w: WalkStep = _walk(scene)
	check(w != null, "the first step the player meets is the walk")
	if w != null:
		check_eq(str(w._def.get("objective")), LOOK, "the cue is the objective")
		check_eq(str(w._def.get("action")), "LOOK", "the button says LOOK")
	check_eq(scene.ran.size(), 1, "nothing was shown before it")
	r.scene.pilot = r.pilot_on
	var done: bool = _drive(r, func() -> bool: return _finished(r), 30000, [])
	check(done, "7.1 finishes")
	var beats: Array[String] = _beats(scene)
	var wants: Array[String] = [LOOK, MARVELS[0][0] + " / " + MARVELS[0][1], NIKETAS_CARD, FAIR, BRINGING, "MiniGame", BOY, PRINCE_MEMORY]
	check(_in_order(beats, wants), "the scene in order: %s" % str(beats))
	for gone: String in ["CONSTANTINOPLE", "THE CITY FILLS THE SCREEN", "NOBODY KNOWS HIM", "NO AMOUNT OF ROWING", "HIS SUBJECTS WILL RECOGNISE HIM",
			"THE BEGINNING OF JULY", "SHAVEN CHEEKS", "OFFICIAL OF THE EMPIRE", "NOBODY FROM THE LAWN"]:
		check(not _has_shown(scene, gone), "%s is not shown" % gone)
	check_eq(_count_of(_said(scene), "OOOH."), 0, "no look was asked for")
	_end(r)


func test_7_1_the_three_marvels_register_in_every_order_and_the_last_card_is_heard() -> void:
	var orders: Array = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	for order: Array in orders:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1)
		var before: float = _meter(scene, "sentiment")
		var w: WalkStep = _to_walk(r, LOOK, 2000, [])
		check(w != null, "the walk begins")
		if w == null:
			_end(r)
			continue
		var spots: Array[SvProjection.Vec2] = _marvel_spots(scene)
		var label: String = str(order)
		for n: int in order:
			_put(r, spots[n].x, spots[n].y, 2)
			var card: String = MARVELS[n][0] + " / " + MARVELS[n][1]
			var ok: bool = _drive(r, func() -> bool: return _has_shown(scene, card), 200, [])
			check(ok, "%s: the card of %s is shown" % [label, MARVELS[n][0]])
			# The card plays out, then the walk goes on (the last one: the scene goes on to Niketas).
			_drive(r, func() -> bool: return _walk(scene) != null or _has_shown(scene, NIKETAS_CARD), 900, [])
			# (The man at the walls has his say: the walk's end must be held by the card alone.)
			if n != order[2]:
				_drive(r, func() -> bool: return false, 200, [])
		check_eq(_meter(scene, "sentiment") - before, 9.0, "%s: +3 Sentiment each" % label)
		var marvels: Array = (scene.state["book"] as Dictionary)["marvels"]
		check_eq(marvels.size(), 3, "%s: three marvels in the Book" % label)
		check(marvels.has("THE GOLDEN DOMES"), "%s: THE GOLDEN DOMES is kept for 8.2" % label)
		var shown: Array[String] = _texts(scene)
		var last_card: String = MARVELS[order[2]][0] + " / " + MARVELS[order[2]][1]
		check(shown.has(last_card), "%s: the card of the marvel that ends the walk is heard" % label)
		check(_drive(r, func() -> bool: return _has_shown(scene, NIKETAS_CARD), 1200, []), "%s: then Niketas is introduced" % label)
		_end(r)


func test_7_1_the_rowing_is_lost_once_for_three_sentiment_and_niketas_answers_his_own_question() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _to_walk(r, LOOK, 2000, [])
	check(w != null, "the walk begins")
	var spots: Array[SvProjection.Vec2] = _marvel_spots(scene)
	# The roofs last, then row as fast as a person can.
	for n: int in [0, 2, 1]:
		_put(r, spots[n].x, spots[n].y, 2)
		_drive(r, func() -> bool: return _has_shown(scene, MARVELS[n][1]), 200, [])
		_drive(r, func() -> bool: return _walk(scene) != null or _has_shown(scene, NIKETAS_CARD), 900, [])
	var before: float = _meter(scene, "sentiment")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 20000, []), "the scene finishes")
	var beats: Array[String] = _beats(scene)
	check_eq(_count_of(beats, "MiniGame"), 1, "the boat is rowed once and sent back once: no retry")
	check_eq(r.asks, 0, "no question was asked: no TRY AGAIN")
	check_eq(_meter(scene, "sentiment") - before, 3.0, "the rowing loses for +3 Sentiment")
	var at: int = beats.find("MiniGame")
	check(at >= 0 and beats[at - 1] == BRINGING and beats[at + 1] == BOY, "his question goes straight to the rowing and the answer follows it: %s" % str(beats))
	check(_remembered(scene).has(PRINCE_MEMORY), "the unseen prince is remembered")
	var played: Array = scene.metrics["minis"]
	check_eq(played.size(), 1, "one game on record")
	_end(r)


## The walk's helper (its data keeps it from its first step on).
func _lookers(r: Run) -> Lookers:
	return _walk(r.scene).w.data["lookers"]


## 7.1's walk begun, the controls in hand, its first step done.
func _look_walk(r: Run, w: float = 216.0, h: float = 400.0) -> Lookers:
	_scene(r, 1, {}, w, h)
	check(_to_walk(r, LOOK, 2000, []) != null, "the walk begins")
	_step(r)
	return _lookers(r)


const MEN: Array = [
	["arras", "I HAVE SEEN\nARRAS.", "I HAVE SEEN\nNOTHING."],
	["oars", "THIRTY-NINE OARS.\nFORTY.", "FORTY TOWERS.\nNO. MORE."],
	["soup", "SOUP FOR\nNINE HUNDRED.", "WHO COOKS FOR\nALL OF THAT?"],
	["far", "IS IT FAR NOW?", "THAT IS NOT\nJERUSALEM."],
]


## Beside man `n` (on the quay, `away` tiles from him), the notices of the scene's start gone.
func _beside(r: Run, n: int, away: float = 1.8) -> void:
	var a: Actor = r.scene.actor(MEN[n][0])
	_drive(r, func() -> bool: return r.scene.time > 5.0, 400)
	_put(r, a.gx + away * 0.6, a.gy + away * 0.8, 1)


func _press(r: Run) -> void:
	r.game.input.trigger("action")
	_step(r)


## A sight's card played out, the walk going on (or over).
func _take(r: Run, at: SvProjection.Vec2, card: String) -> void:
	_put(r, at.x, at.y, 2)
	check(_drive(r, func() -> bool: return _has_shown(r.scene, card), 200), "the card of %s" % card)
	_drive(r, func() -> bool: return _walk(r.scene) != null or _has_shown(r.scene, NIKETAS_CARD), 900)


func test_7_1_the_sights_lie_along_the_whole_quay_and_the_way_is_one() -> void:
	var r: Run = _begin()
	_look_walk(r)
	var spots: Array[SvProjection.Vec2] = _marvel_spots(r.scene)
	var start: SvProjection.Vec2 = Ch7.CITY_SPOTS["start71"]
	check(start.x > spots[0].x + 30.0 and spots[0].x > spots[1].x + 15.0 and spots[1].x > spots[2].x + 20.0, "walls, roofs, domes, one after the other from the west end")
	for q: SvProjection.Vec2 in [start, spots[0], spots[1]]:
		check(q.y > 61.0 and q.y < 65.0, "on the quay, outside the wall")
	_end(r)


func test_7_1_our_men_stand_busy_on_the_open_quay_each_in_plain_sight() -> void:
	var r: Run = _begin()
	var l: Lookers = _look_walk(r)
	var map: GameMap = r.scene.world.map
	var reach: PackedInt32Array = map.bfs(floori(r.scene.player.gx), floori(r.scene.player.gy))
	check_eq(l.men.size(), 4, "four men")
	for n: int in MEN.size():
		var a: Actor = r.scene.actor(MEN[n][0])
		check(not map.circle_blocked(a.gx, a.gy, a._radius), "%s has room" % MEN[n][0])
		check(reach[map.index(floori(a.gx), floori(a.gy))] >= 0, "%s can be reached" % MEN[n][0])
		check(not r.scene.world.hides_spot(a.gx, a.gy, a.cull_box, [a] as Array[Entity]), "%s is hidden by nothing" % MEN[n][0])
		check_eq(a.behavior["face"], "SW", "%s minds his work, turned to the water" % MEN[n][0])
		for m: int in n:
			check(JsMath.hypot(a.gx - r.scene.actor(MEN[m][0]).gx, a.gy - r.scene.actor(MEN[m][0]).gy) > Config.STORY.LOOKERS.NEAR * 2.0, "LOOK never finds two")
		# Beside the wall, not between the eye and the dog on his way.
		check(a.gy < 63.0, "%s stands on the wall's side" % MEN[n][0])
	# None on a sight, nor a Treat under one of them.
	for q: SvProjection.Vec2 in _marvel_spots(r.scene):
		for at: SvProjection.Vec2 in l.spots():
			check(JsMath.hypot(q.x - at.x, q.y - at.y) > 1.5, "no man on a sight")
	check_eq(l.spots().map(func(q: SvProjection.Vec2) -> Array: return [q.x, q.y]), MEN.map(func(m: Array) -> Array: return [r.scene.actor(m[0]).gx, r.scene.actor(m[0]).gy]), "where they stand")
	check_eq((_walk(r.scene)._def["treatClear"]["at"] as Array).size(), 4, "kept clear of Treats")
	for t: Items.Treat in Forage.peek(r.scene)._treats:
		for at: SvProjection.Vec2 in l.spots():
			check(JsMath.hypot(t.gx - at.x, t.gy - at.y) >= Config.STORY.LOOKERS.CLEAR, "no Treat under a man")
	_end(r)


func test_7_1_each_man_has_a_word_as_he_comes_by_once_and_goes_on_with_his_work() -> void:
	for n: int in MEN.size():
		var r: Run = _begin()
		var l: Lookers = _look_walk(r)
		var hear: float = l.men[n].def["hear"]
		var a: Actor = r.scene.actor(MEN[n][0])
		# Far from everybody, the start's own word over; the others have had theirs.
		_put(r, 12.5, 63.5, 1)
		_drive(r, func() -> bool: return r.scene.time > 5.0, 400)
		for m: Lookers.Man in l.men:
			m.heard = m != l.men[n]
		var said: int = r.scene.said.size()
		_put(r, a.gx + hear + 0.05, a.gy, 1)
		_step(r)
		check_eq(r.scene.said.size(), said, "%s: not from that far" % MEN[n][0])
		_put(r, a.gx + hear - 0.05, a.gy, 1)
		_step(r)
		check_eq(r.scene.said.size(), said + 1, "%s: heard" % MEN[n][0])
		check_eq([r.scene.said[-1][0], r.scene.said[-1][1], r.scene.said[-1][2]], [MEN[n][1], a.gx, a.gy], "his word, over him")
		_drive(r, func() -> bool: return false, 300)
		_beside(r, n)
		_drive(r, func() -> bool: return false, 60)
		check_eq(r.scene.said.size(), said + 1, "%s: once, and nobody looks up by himself" % MEN[n][0])
		check_eq(a.behavior["face"], "SW", "still at his work")
		_end(r)


func test_7_1_a_look_beside_a_man_is_caught_he_turns_to_the_city_and_says_what_he_sees() -> void:
	for n: int in MEN.size():
		var r: Run = _begin()
		var l: Lookers = _look_walk(r)
		_beside(r, n)
		var a: Actor = r.scene.actor(MEN[n][0])
		var p: Zampano = r.scene.player
		_press(r)
		var oooh: Array = r.scene.said.filter(func(q: Array) -> bool: return q[0] == "OOOH.")
		check_eq(oooh, [["OOOH.", p.gx, p.gy, Config.C.yellow]], "his own word, over him, in yellow")
		check_eq(a.behavior["face"], "SW", "a beat")
		_drive(r, func() -> bool: return a.behavior["face"] == "NE", 60)
		check_eq(a.behavior["face"], "NE", "%s turns to the city" % MEN[n][0])
		check_eq(_count_of(_said(r.scene), MEN[n][2]), 0, "and then speaks")
		check(_drive(r, func() -> bool: return _count_of(_said(r.scene), MEN[n][2]) == 1, 60), "%s: %s" % [MEN[n][0], MEN[n][2]])
		check_abs(r.scene.popups.last.max_life, Lookers.reading(MEN[n][2]), 1e-9, "for as long as it takes to read")
		# Again: his word alone.
		_drive(r, func() -> bool: return false, 180)
		_press(r)
		_drive(r, func() -> bool: return false, 90)
		check_eq(_count_of(_said(r.scene), MEN[n][2]), 1, "once")
		check_eq(_count_of(_said(r.scene), "OOOH."), 2, "OOOH. each time")
		check_eq(l.men.filter(func(m: Lookers.Man) -> bool: return m.looks).size(), 1, "nobody else")
		_end(r)


func test_7_1_who_looks_up_has_no_more_to_say_about_his_work() -> void:
	var r: Run = _begin()
	var l: Lookers = _look_walk(r)
	var a: Actor = r.scene.actor("soup")
	r.scene.player.set_grid_position(a.gx + 1.5, a.gy + 1.0)
	l.look(r.scene)
	_drive(r, func() -> bool: return false, 400)
	check_eq(_count_of(_said(r.scene), MEN[2][2]), 1, "what he sees")
	check_eq(_count_of(_said(r.scene), MEN[2][1]), 0, "not what he was busy with")
	_end(r)


func test_7_1_a_look_is_caught_from_beside_only() -> void:
	var near: float = Config.STORY.LOOKERS.NEAR
	for away: Array in [[near - 0.05, true], [near + 0.05, false], [near, false]]:
		var r: Run = _begin()
		var l: Lookers = _look_walk(r)
		# (From 0 on, so that the distance is exactly the one written.)
		l.men[1].def = l.men[1].def.merged({"at": [away[0], 62.0]}, true)
		r.scene.player.set_grid_position(0.0, 62.0)
		l.look(r.scene)
		check_eq(l.men[1].looks, away[1], "at %.2f tiles" % away[0])
		_end(r)


func test_7_1_a_man_s_last_words_give_way_to_his_next_and_another_begins_after_a_while() -> void:
	var r: Run = _begin()
	var l: Lookers = _look_walk(r)
	_drive(r, func() -> bool: return r.scene.time > 5.0, 400)
	var oars: Actor = r.scene.actor("oars")
	var soup: Actor = r.scene.actor("soup")
	_put(r, soup.gx + 2.0, soup.gy + 1.0, 0)
	_step(r)
	# Both are within hearing: the first in the row speaks, the other waits for GIVE.
	check_eq(r.scene.said[-1][0], MEN[1][1], "one at a time")
	var first: Popups.PopupEntry = l._word
	var began: float = r.scene.time
	check(_drive(r, func() -> bool: return r.scene.said[-1][0] == MEN[2][1], 200), "then the other")
	check_abs(r.scene.time - began, Config.STORY.LOOKERS.GIVE, 2.5 * DT, "after GIVE")
	check(first.life > 0.5, "the first one's words stand on")
	var last: Popups.PopupEntry = l._word
	_press(r)
	check(_drive(r, func() -> bool: return r.scene.said[-1][0] == MEN[2][2], 90), "he looks up")
	check(last.life <= 0.0, "his first words are gone")
	check(l._word.life > 1.0 and l._word != last, "his next ones stand")
	check(oars.behavior["face"] == "SW", "the other is not asked")
	_end(r)
	# While one is about to answer nobody else begins.
	r = _begin()
	l = _look_walk(r)
	_beside(r, 2)
	_drive(r, func() -> bool: return false, 200)
	l.men[1].heard = false
	_press(r)
	check(_drive(r, func() -> bool: return r.scene.said[-1][0] == MEN[2][2], 90), "the cook answers")
	check_eq(r.scene.said[-2][0], "OOOH.", "straight after the asking")
	_end(r)


func test_7_1_upright_the_words_stand_under_a_notice_and_sideways_beside_the_man() -> void:
	# Upright: a notice shows where a man's words would be; they are said all the same, below it.
	var r: Run = _begin()
	_look_walk(r, 200.0, 430.0)
	for n: int in [2, 3]:
		var a: Actor = r.scene.actor(MEN[n][0])
		_put(r, a.gx + 1.5, a.gy + 1.0, 0)
		r.scene.world.snap_camera()
		r.scene.notice("A NOTICE THAT TAKES TWO ROWS")
		_press(r)
		check(_drive(r, func() -> bool: return _count_of(_said(r.scene), MEN[n][2]) == 1, 80), "%s answers at once" % MEN[n][0])
		_step(r)
		check(r.scene.notices_bottom > 90.0, "the notice is up")
		var p: Popups.PopupEntry = r.scene.popups.last
		var top: float = p.obj.position.y - p.text.text_height - r.scene.world.camera.view_rect().y
		check(top >= r.scene.notices_bottom, "%s: his words below it (%.0f, %.0f)" % [MEN[n][0], top, r.scene.notices_bottom])
	_end(r)
	for view: Array in [[430.0, 200.0], [341.0, 211.0], [320.0, 198.0]]:
		for n: int in MEN.size():
			r = _begin()
			_look_walk(r, view[0], view[1])
			_beside(r, n)
			r.scene.world.snap_camera()
			_press(r)
			_drive(r, func() -> bool: return _count_of(_said(r.scene), MEN[n][2]) == 1, 200)
			_drive(r, func() -> bool: return false, 10)
			var t: PixelText = r.scene.popups.last.text
			check_eq(str(r.scene.said[-1][0]), MEN[n][2], "his words")
			var m: Actor = r.scene.actor(MEN[n][0])
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(m.gx, m.gy)
			var half: float = t.text_width / 2.0
			var left: float = float(t.position.x) - half
			check(left + half * 2.0 <= s.x - 8.0 or left >= s.x + 8.0, "%s at %dx%d: beside him, not over him (%.0f to %.0f, he %.0f)" % [MEN[n][0], view[0], view[1], left, left + half * 2.0, s.x])
			var v: Depth.Rect = r.scene.world.camera.view_rect()
			check(left >= v.x and left + half * 2.0 <= v.x + v.w, "%s at %dx%d: whole" % [MEN[n][0], view[0], view[1]])
			_end(r)
	# A man at the view's left edge: on his other side.
	r = _begin()
	_look_walk(r, 341.0, 211.0)
	_drive(r, func() -> bool: return r.scene.time > 5.0, 400)
	var far_man: Actor = r.scene.actor("far")
	_put(r, far_man.gx + 5.5, far_man.gy + 1.4, 0)
	r.scene.world.snap_camera()
	_step(r)
	_step(r)
	check_eq(r.scene.said[-1][0], MEN[3][1], "the pilgrim's word")
	var w: PixelText = r.scene.popups.last.text
	check(float(w.position.x) - w.text_width / 2.0 >= SvProjection.grid_to_screen(far_man.gx, far_man.gy).x + 8.0, "to his right, where there is room")
	_end(r)


func test_7_1_at_the_great_walls_the_man_there_looks_up_by_himself_after_the_card() -> void:
	var r: Run = _begin()
	_look_walk(r)
	_drive(r, func() -> bool: return r.scene.time > 5.0, 400)
	var spots: Array[SvProjection.Vec2] = _marvel_spots(r.scene)
	_put(r, spots[0].x, spots[0].y, 2)
	check_eq(r.scene.actor("oars").behavior["face"], "NE", "he turns as the card comes")
	_drive(r, func() -> bool: return _walk(r.scene) != null, 900)
	check_eq(_count_of(_said(r.scene), MEN[1][2]), 0, "not under the card")
	check(_drive(r, func() -> bool: return _count_of(_said(r.scene), MEN[1][2]) == 1, 40), "then he says what he sees")
	check_eq(_count_of(_said(r.scene), "OOOH."), 0, "nobody asked him")
	for n: int in [0, 2, 3]:
		check_eq(r.scene.actor(MEN[n][0]).behavior["face"], "SW", "the others mind their work")
	_end(r)
	# Asked before: nothing more at the walls.
	r = _begin()
	_look_walk(r)
	_beside(r, 1)
	_press(r)
	_drive(r, func() -> bool: return _count_of(_said(r.scene), MEN[1][2]) == 1, 90)
	_take(r, _marvel_spots(r.scene)[0], MARVELS[0][1])
	_drive(r, func() -> bool: return false, 60)
	check_eq(_count_of(_said(r.scene), MEN[1][2]), 1, "once")
	_end(r)


func test_7_1_the_great_walls_seen_last_the_walk_waits_for_the_man_s_words() -> void:
	var r: Run = _begin()
	_look_walk(r)
	var spots: Array[SvProjection.Vec2] = _marvel_spots(r.scene)
	for n: int in [1, 2, 0]:
		_take(r, spots[n], MARVELS[n][1])
	check(not _has_shown(r.scene, NIKETAS_CARD), "the walk goes on")
	check(_drive(r, func() -> bool: return _count_of(_said(r.scene), MEN[1][2]) == 1, 40), "he says what he sees")
	var said: float = r.scene.time
	check(_drive(r, func() -> bool: return _has_shown(r.scene, NIKETAS_CARD), 300), "then Niketas is introduced")
	check_abs(r.scene.time - said, Lookers.reading(MEN[1][2]), 3.0 * DT, "once his words are read")
	_end(r)
	# Nothing to wait for otherwise.
	r = _begin()
	_look_walk(r)
	for n: int in [0, 1, 2]:
		_take(r, spots[n], MARVELS[n][1])
		_drive(r, func() -> bool: return false, 200 if n < 2 else 3)
	check(_has_shown(r.scene, NIKETAS_CARD), "the domes last: straight on")
	_end(r)


## Who taps the cards away at once and runs on: the notices of what he got are still up.
func test_7_1_who_taps_the_card_away_and_runs_still_hears_the_men_from_near() -> void:
	var r: Run = _begin()
	_look_walk(r, 200.0, 430.0)
	_drive(r, func() -> bool: return r.scene.time > 5.0, 400)
	var p: Zampano = r.scene.player
	_put(r, 60.0, 63.6, 1)
	var heard: Dictionary = {}
	var count: int = r.scene.said.size()
	for k: int in 900:
		if _walk(r.scene) == null:
			r.game.input.trigger("confirm")
			_stand(r)
		else:
			_steer(r, 55.6 if p.gx > 56.2 else 38.0, 62.7 if p.gx > 56.2 else 63.4, 1.0)
			r.game.input.override.run = true
		_step(r)
		while r.scene.said.size() > count:
			heard[r.scene.said[count][0]] = absf(float(r.scene.said[count][1]) - p.gx)
			count += 1
		if p.gx < 38.6:
			break
	check(heard.get(MEN[1][2], 99.0) < 5.0, "the man at the walls, while he is there (%.1f tiles)" % heard.get(MEN[1][2], 99.0))
	check(heard.get(MEN[2][1], 99.0) < 6.0, "and the cook (%.1f tiles)" % heard.get(MEN[2][1], 99.0))
	_end(r)


func test_7_1_the_city_looks_back_at_the_roofs_and_not_before() -> void:
	for q: Array in Ch7.LOOKERS["people"]:
		if not CAST.has(q[0]):
			Build.built_characters.erase(q[0])
	var r: Run = _begin()
	var l: Lookers = _look_walk(r)
	var spots: Array[SvProjection.Vec2] = _marvel_spots(r.scene)
	_take(r, spots[0], MARVELS[0][1])
	check(l.people.is_empty(), "nobody on the walls yet")
	for q: Array in Ch7.LOOKERS["people"]:
		check(Build.built_characters.has(q[0]), "%s is drawn beforehand, not as the card comes" % q[0])
	var before: int = r.scene.world.entities.size()
	_drive(r, func() -> bool: return false, 200)
	var said: int = r.scene.said.size()
	_put(r, spots[1].x, spots[1].y, 2)
	check_eq(l.people.size(), (Ch7.LOOKERS["people"] as Array).size(), "the city's people")
	check(l.people.size() >= 24, "many")
	check(r.scene.world.entities.size() >= before + l.people.size() - 1, "on the stage")
	# One after the other, the nearest first, while the card is up; at first they look at the ships, then at him.
	var out: Callable = func() -> int: return l.people.filter(func(e: RoofWatcher) -> bool: return e._since > 0).size()
	_drive(r, func() -> bool: return false, 12)
	var early: int = out.call()
	check(early > 0 and early < l.people.size(), "the nearest first (%d)" % early)
	for e: RoofWatcher in l.people:
		if e._since > 0:
			for q: RoofWatcher in l.people:
				check(q._since > 0 or JsMath.hypot(q.gx - r.scene.player.gx, q.gy - r.scene.player.gy) > JsMath.hypot(e.gx - r.scene.player.gx, e.gy - r.scene.player.gy) - 0.3,
					"in the order of their distance")
			check_eq(e.animator.dir, "SW", "%s looks at the ships" % e.who)
	check(_walk(r.scene) == null, "the card is still up")
	_drive(r, func() -> bool: return _walk(r.scene) != null, 900)
	for e: RoofWatcher in l.people:
		if JsMath.hypot(e.gx - r.scene.player.gx, e.gy - r.scene.player.gy) < 20.0:
			check(e.turned and e.fade == 1.0, "%s is out" % e.who)
			check_eq(e.animator.dir, SvProjection.dir_from_grid_vector(r.scene.player.gx - e.gx, r.scene.player.gy - e.gy), "%s looks at him" % e.who)
	# (The farthest, at the other end of the quay, come last.)
	_drive(r, func() -> bool: return l.people.all(func(e: RoofWatcher) -> bool: return e.turned), 200)
	# Wherever he goes; and they never say a word.
	for at: Array in [[20.5, 57.0], [47.0, 63.5]]:
		_put(r, at[0], at[1], 3)
		for e: RoofWatcher in l.people:
			check_eq(e.animator.dir, SvProjection.dir_from_grid_vector(r.scene.player.gx - e.gx, r.scene.player.gy - e.gy), "%s still does" % e.who)
	for e: Array in r.scene.said.slice(said):
		check(e[0] == MARVELS[1][0] or MEN.any(func(m: Array) -> bool: return m.has(e[0])), "only our own men speak: %s" % e[0])
	for e: RoofWatcher in l.people:
		check(not ["burgher", "stranger", "clerkA", "cellarer", "preacher", "crowdA"].has(e.who), "none has a face of Pierre's men (6.3): %s" % e.who)
	check(not r.scene.actors.values().any(func(a: Actor) -> bool: return a.who == "niketas"), "nobody on the walls takes part in the lines after the walk")
	_end(r)


func test_7_1_the_people_stand_on_the_walls_and_the_roofs_as_high_as_the_catalogue_says_and_nothing_hides_them() -> void:
	var r: Run = _begin()
	var l: Lookers = _look_walk(r)
	var spots: Array[SvProjection.Vec2] = _marvel_spots(r.scene)
	_take(r, spots[1], MARVELS[1][1])
	var world: World = r.scene.world
	for e: RoofWatcher in l.people:
		var on: BuildingColumn.BuildingGroup = e.on
		var at: String = "%s at %.1f, %.1f" % [e.who, e.gx, e.gy]
		check_eq(e.z, Buildings.BUILDINGS[on.kind()].height, at + ": on the roof")
		check(world.map.is_blocked_tile(floori(e.gx), floori(e.gy)), at + ": where nobody walks")
		var d: float = e.gx + e.gy + e.depth_bias
		for c: BuildingColumn in on.pieces:
			check(d > c.gx + c.gy + c.depth_bias, at + ": drawn over his own building")
		var b: Buildings.BuildingDef = Buildings.BUILDINGS[on.kind()]
		check(d < on.placement.i + b.a + on.placement.j + b.b + 0.1, at + ": and under what stands before it")
		# (hides_spot reads the ground's place: his box lifted, his depth as he is drawn.)
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(e.gx, e.gy)
		var box: Depth.Rect = Depth.Rect.new(s.x - 9.0, s.y - e.z - 30.0, 18.0, 30.0)
		for g: BuildingColumn.BuildingGroup in world.buildings:
			for c: BuildingColumn in g.pieces:
				var q: Depth.Rect = c.screen_rect()
				var top: float = q.y + q.h - 8.0 - Buildings.BUILDINGS[g.kind()].height - 8.0 * (Buildings.BUILDINGS[g.kind()].a + Buildings.BUILDINGS[g.kind()].b)
				if c.gx + c.gy + c.depth_bias > d and q.x < box.x + box.w and q.x + q.w > box.x:
					check(top > box.y + 14.0 or q.y > box.y + 14.0, at + ": his head and shoulders show over " + g.kind())
	check_eq(r.scene.actor("oars").behavior["face"], "SW", "(the man at the walls waits for the walls)")
	# At the roofs he sees them, on a phone upright and held sideways, below the HUD's band.
	for view: Array in [[200.0, 430.0, 6], [430.0, 200.0, 5], [341.0, 211.0, 4]]:
		r.scene.resize(view[0], view[1])
		_put(r, spots[1].x, spots[1].y, 2)
		world.snap_camera()
		_step(r)
		var v: Depth.Rect = world.camera.view_rect()
		var n: int = 0
		var niketas: bool = false
		for e: RoofWatcher in l.people:
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(e.gx, e.gy)
			if s.x > v.x + 9 and s.x < v.x + v.w - 9 and s.y - e.z - 30 > v.y + (58 if view[1] > view[0] else 27) and s.y - e.z < v.y + v.h:
				n += 1
				niketas = niketas or e.who == "niketas"
		check(n >= int(view[2]), "%d of them in view at %dx%d" % [n, view[0], view[1]])
		check(niketas, "the man the card names is one of them, at %dx%d" % [view[0], view[1]])
	_end(r)


func test_7_1_a_watcher_fades_with_the_building_under_him() -> void:
	var r: Run = _begin()
	var l: Lookers = _look_walk(r)
	_take(r, _marvel_spots(r.scene)[1], MARVELS[1][1])
	var e: RoofWatcher = l.people[0]
	check_eq(e.fade, 1.0, "solid")
	for k: int in 60:
		e.on.hides = true
		e.update(DT)
	check_near(e.fade, Config.OCCLUSION.FADED_ALPHA + (1.0 - Config.OCCLUSION.FADED_ALPHA) * JsMath.pow(1.0 - DT * Config.OCCLUSION.FADE_RATE, 60.0), "as the building he stands on")
	e.on.hides = false
	for k: int in 120:
		e.update(DT)
	check(e.fade > 0.99, "and back")
	_end(r)


func test_7_1_on_the_curved_world_a_watcher_goes_down_with_his_building() -> void:
	var r: Run = _begin()
	r.game.world_look = "globe"
	var l: Lookers = _look_walk(r)
	_take(r, _marvel_spots(r.scene)[1], MARVELS[1][1])
	r.scene.render(1, DT)
	check(r.scene.world.curve.on, "the world is curved")
	var n: int = 0
	for e: RoofWatcher in l.people:
		var c: BuildingColumn = e.on.pieces[0]
		if not e.visible or not c.visible:
			continue
		n += 1
		var flat: SvProjection.Vec2 = SvProjection.grid_to_screen(e.gx, e.gy)
		check_abs(e.pos_y - JsMath.round(flat.y - e.z), c.pos_y - JsMath.round(SvProjection.grid_to_screen(c.gx, c.gy).y), 1e-9, "%s: the same drop" % e.who)
	check(n > 5, "%d of them in view" % n)
	_end(r)


func test_7_1_nothing_is_counted_and_nothing_can_be_failed() -> void:
	var ends: Array = []
	for asks: bool in [false, true]:
		var r: Run = _begin()
		var l: Lookers = _look_walk(r)
		if asks:
			for n: int in MEN.size():
				_beside(r, n)
				_press(r)
				_drive(r, func() -> bool: return _count_of(_said(r.scene), MEN[n][2]) == 1, 200)
		check_eq(l.men.filter(func(m: Lookers.Man) -> bool: return m.looks).size(), 4 if asks else 0, "asked or not")
		var spots: Array[SvProjection.Vec2] = _marvel_spots(r.scene)
		# (Put from sight to sight: no Treat is eaten on the way.)
		for n: int in 3:
			_take(r, spots[n], MARVELS[n][1])
		check(_drive(r, func() -> bool: return _has_shown(r.scene, NIKETAS_CARD), 1200), "the walk ends with its three sights")
		for a: Actor in r.scene.actors.values():
			check(not a.hostile and a.foe == null and a.sight == null, "no foe")
		check_eq(float(r.scene.metrics["restarts"]) + float(r.scene.metrics["caught"]), 0.0, "nothing failed")
		var state: Dictionary = r.scene.state.duplicate(true)
		state.erase("playTime")
		ends.append(JsJson.stringify(state))
		_end(r)
	check_eq(ends[0], ends[1], "the same campaign, whoever looked up")


## What the walk's own pointer says from (x, y): [x, y], or null (the walk's arrow, straight at the nearest sight).
func _arrow_from(r: Run, x: float, y: float) -> Variant:
	var w: WalkStep = _walk(r.scene)
	r.scene.player.set_grid_position(x, y)
	var q: Variant = (w._def["pointer"] as Callable).call(r.scene, w.w)
	return [q["at"].x, q["at"].y] if q != null else null


func test_7_1_the_arrow_leads_along_the_quay_and_by_the_domes_own_gate() -> void:
	var r: Run = _begin()
	var l: Lookers = _look_walk(r)
	var at: Callable = func(x: float, y: float) -> Variant: return _arrow_from(r, x, y)
	check_eq(at.call(90.5, 63.5), [36.0, 63.8], "past the mosque")
	check_eq(at.call(57.6, 63.5), [36.0, 63.8], "to its corner")
	check_eq(at.call(57.5, 63.5), null, "then the sight itself")
	check_eq(at.call(38.0, 63.5), null, "the walk's own arrow: the roofs")
	check_eq(at.call(24.5, 50.0), [13.0, 57.2], "nearer the domes than the roofs: round the garden's wall, whatever else is left")
	l.seen.append("THE CITY OF ROOFS")
	check_eq(at.call(90.5, 63.5), [36.0, 63.8], "the walls still, from the west end")
	l.seen.append("THE GREAT WALLS")
	check_eq(at.call(90.5, 63.5), [6.0, 63.6], "both seen: the domes, along the quay")
	check_eq(at.call(24.6, 62.0), [6.0, 63.6], "past the gates that come too early")
	check_eq(at.call(24.5, 62.0), null, "by the last one, the domes")
	check_eq(at.call(38.5, 67.0), [6.0, 63.6], "from a pier too")
	check_eq(at.call(60.0, 69.0), null, "not beyond the quay's room")
	check_eq(at.call(95.0, 63.0), null, "nor past its end")
	check_eq(at.call(34.0, 57.5), [13.0, 57.2], "in by another gate: along the wall's street")
	check_eq(at.call(26.0, 48.0), [13.0, 57.2], "from behind the garden's wall")
	check_eq(at.call(21.9, 57.5), null, "past the garden's wall, the domes")
	check_eq(at.call(12.5, 52.0), null, "in the garden, the domes")
	l.seen.append("THE GOLDEN DOMES")
	check_eq(at.call(36.5, 63.5), null, "nothing left")
	_end(r)
	# The arrow never goes out on the way: what it points at is out of view until the sight itself is its target.
	for view: Array in [[200.0, 430.0], [430.0, 200.0], [642.0, 270.0]]:
		r = _begin()
		l = _look_walk(r, view[0], view[1])
		for leg: Array in [[[], 88.0, 58.0], [["THE GREAT WALLS", "THE CITY OF ROOFS"], 36.0, 25.0]]:
			l.seen.assign(leg[0])
			var x: float = leg[1]
			while x > float(leg[2]):
				var q: Array = _arrow_from(r, x, 63.5)
				r.scene.world.snap_camera()
				check(not _in_view(r.scene, q[0], q[1]), "%dx%d: an arrow at x %.0f" % [view[0], view[1], x])
				x -= 1.0
		_end(r)


## The stick held straight where the arrow points, pushing on whatever he meets (no step aside): the walls of the city's own ground slide him along.
func test_7_1_who_holds_the_stick_where_the_arrow_points_is_never_caught_in_a_corner() -> void:
	# [the sights already seen, from where]
	for c: Array in [[[], 90.5, 63.5], [["THE GREAT WALLS", "THE CITY OF ROOFS"], 37.2, 63.5], [["THE GREAT WALLS", "THE CITY OF ROOFS"], 54.9, 62.6],
			[["THE CITY OF ROOFS"], 31.0, 57.5], [["THE GREAT WALLS"], 26.0, 48.0], [["THE GREAT WALLS", "THE CITY OF ROOFS"], 32.0, 50.0]]:
		var r: Run = _begin()
		var l: Lookers = _look_walk(r)
		var w: WalkStep = _walk(r.scene)
		var p: Zampano = r.scene.player
		l.seen.assign(c[0])
		for e: WalkStep.PickupEntity in w._pickups.duplicate():
			if l.seen.has(e.def["label"]):
				w._pickups.erase(e)
				r.scene.world.remove_entity(e)
		p.set_grid_position(c[1], c[2])
		var left: int = w._pickups.size()
		for k: int in 60 * 25:
			if w._pickups.size() < left:
				break
			var own: Variant = (w._def["pointer"] as Callable).call(r.scene, w.w)
			var to: SvProjection.Vec2 = own["at"] if own != null else null
			if to == null:
				for e: WalkStep.PickupEntity in w._pickups:
					if to == null or JsMath.hypot(e.gx - p.gx, e.gy - p.gy) < JsMath.hypot(to.x - p.gx, to.y - p.gy):
						to = SvProjection.Vec2.new(e.gx, e.gy)
			_steer(r, to.x, to.y, 0.7)
			_step(r)
		check(w._pickups.size() < left, "from (%.1f, %.1f), seen %s: he gets to a sight (%.1f, %.1f)" % [c[1], c[2], str(c[0]), p.gx, p.gy])
		_end(r)


## A made-up player who knows nothing of the scene: the stick where the arrow points, straight, at a walk; blocked, he pushes on for a third of a
## second and steps aside for half a one, to one side and then the other. He never LOOKs.
func test_7_1_who_only_follows_the_arrow_crosses_the_city_and_meets_what_is_new() -> void:
	for view: Array in [[200.0, 430.0], [430.0, 200.0]]:
		var r: Run = _begin()
		var l: Lookers = _look_walk(r, view[0], view[1])
		var p: Zampano = r.scene.player
		var tiles: float = 0.0
		var stuck: float = 0.0
		var aside: float = 0.0
		var turn: float = 1.0
		var watched: float = 0.0
		while not _has_shown(r.scene, NIKETAS_CARD) and r.steps < 60 * 90:
			var w: WalkStep = _walk(r.scene)
			if w == null or w._pickups.is_empty():
				_stand(r)
				_step(r)
				continue
			var own: Variant = (w._def["pointer"] as Callable).call(r.scene, w.w)
			var to: SvProjection.Vec2 = own["at"] if own != null else null
			if to == null:
				for e: WalkStep.PickupEntity in w._pickups:
					if to == null or JsMath.hypot(e.gx - p.gx, e.gy - p.gy) < JsMath.hypot(to.x - p.gx, to.y - p.gy):
						to = SvProjection.Vec2.new(e.gx, e.gy)
			var dx: float = to.x - p.gx
			var dy: float = to.y - p.gy
			if stuck > 0.35:
				stuck = 0.0
				aside = 0.5
				turn = -turn
			if aside > 0:
				aside -= DT
				_steer(r, p.gx - dy * turn, p.gy + dx * turn, 0.7)
			else:
				_steer(r, to.x, to.y, 0.7)
			var x: float = p.gx
			var y: float = p.gy
			_step(r)
			var moved: float = JsMath.hypot(p.gx - x, p.gy - y)
			tiles += moved
			stuck = stuck + DT if moved < 0.4 * DT else 0.0
			watched += DT if not l.people.is_empty() else 0.0
		check(_has_shown(r.scene, NIKETAS_CARD), "he gets to the end (%dx%d)" % view)
		check(tiles > 80.0 and tiles < 100.0, "across the whole edge of the city: %.0f tiles" % tiles)
		for n: int in MEN.size():
			check_eq(_count_of(_said(r.scene), MEN[n][1]), 1, "he hears %s" % MEN[n][0])
		check_eq(_count_of(_said(r.scene), MEN[1][2]), 1, "and sees one look up")
		check(watched > 6.0, "looked at from the walls for %.1f s" % watched)
		_metric("7.1 the arrow alone %dx%d" % view, r, ", %.0f tiles, watched %.1f s" % [tiles, watched])
		_end(r)


func test_7_1_the_autopilot_s_first_choice_goes_by_and_the_others_look_beside_each_man() -> void:
	for choice: String in ["first", "last"]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1)
		var l: Lookers = null
		r.pilot_on.policy.choice = choice
		for k: int in 6000:
			_step(r)
			if l == null and _walk(scene) != null and _walk(scene).w.data.has("lookers"):
				l = _lookers(r)
			if _has_shown(scene, NIKETAS_CARD):
				break
		check(_has_shown(scene, NIKETAS_CARD), "%s: through the walk" % choice)
		check_eq(l.men.filter(func(m: Lookers.Man) -> bool: return m.looks).size(), 1 if choice == "first" else 4, "%s: who looked up" % choice)
		check_eq(l.seen, ["THE GREAT WALLS", "THE CITY OF ROOFS", "THE GOLDEN DOMES"] as Array[String], "%s: the sights in the order he comes to them" % choice)
		_metric("7.1 autopilot, %s" % choice, r)
		_end(r)


func test_7_1_the_treat_lines_lead_along_the_quay_and_to_the_domes_and_none_leads_to_the_roofs() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _to_walk(r, LOOK, 2000, [])
	check(w != null, "the walk begins")
	var forage: Forage = Forage.peek(scene)
	check(forage != null, "the treats are laid")
	var laid: int = 0
	var quay: int = 0
	var gate: int = 0
	for q: SvProjection.Vec2 in Ch7.LOOK_ARCS:
		if forage != null and _treat_at(forage, q):
			laid += 1
			quay += 1 if q.x > 56.0 else 0
			gate += 1 if q.x < 27.0 else 0
		if q.y > 58.5 and q.y < 61.5:
			check(q.x > 15.0 and q.x < 18.0, "in by the gate the arrow points to")
	check(laid >= Ch7.LOOK_ARCS.size() - 1, "the arcs are laid (%d of %d)" % [laid, Ch7.LOOK_ARCS.size()])
	check(quay >= 8 and gate >= 8, "both the quay to the walls (%d) and the way in to the domes (%d) are laid" % [quay, gate])
	var spots: Array[SvProjection.Vec2] = _marvel_spots(scene)
	for q: SvProjection.Vec2 in Ch7.LOOK_ARCS:
		check(JsMath.hypot(q.x - spots[1].x, q.y - spots[1].y) > 8.0, "no arc point near the roofs (%.1f, %.1f)" % [q.x, q.y])
	# The last point ends short of the domes' own spot and clear of it.
	var last: SvProjection.Vec2 = Ch7.LOOK_ARCS[-1]
	check(JsMath.hypot(last.x - spots[2].x, last.y - spots[2].y) > Config.STORY.FORAGE.PICKUP_CLEAR, "the line stops clear of the domes")
	_end(r)


func test_7_1_a_line_stands_as_long_as_it_takes_to_read() -> void:
	check_eq(Lookers.reading("NO."), Config.STORY.LOOKERS.READ, "never less than READ")
	check_near(Lookers.reading("WHO COOKS FOR\nALL OF THAT?"), 0.8 + 26.0 / 17.0, "by its length, as a card's")


# ------------------------------------------------------------------ 7.2

const FOLLOW: String = "FOLLOW THE DOGE'S BANNER ASHORE."
const HOLD: String = "HOLD BY THE BANNER. SHIELD UP."
const CARRY: String = "CARRY WORD TO THE LANDWARD CAMP."
const DOGE_LINE: String = "I AM OLD AND BLIND. GIVE ME THE BANNER OF SAINT MARK. PUT ME ASHORE."
const SHIELD_CARD: String = "HOLD THE BANNER / STAND BY IT. SHIELD UP UNTIL THE TOWERS ARE OURS."
const MARSHAL: String = "I DID NOT SEE THE BANNER ON THE TOWER MYSELF. MORE THAN FORTY PEOPLE TOLD ME."
const DOGE_ORDER: String = "TELL THE LAND CAMP. WATCH THE GATE."
const CAMP_CARD: String = "THE LAND CAMP / ALEXIOS III HAS RIDDEN OUT."
const BANNER_MEMORY: String = "THERE WAS A BANNER, AND A BLIND MAN WAS CARRYING IT."
const PARAPET: String = "AXE-MEN ON THE PARAPET"


func test_7_2_the_run_in_order_the_shield_cue_at_the_banner_and_the_cut_lines_gone() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, _knight_state())
	check(_drive(r, func() -> bool: return _finished(r), 40000, []), "7.2 finishes")
	var beats: Array[String] = _beats(scene)
	var wants: Array[String] = ["17 JULY 1203 / THE SEA WALLS", DOGE_LINE, FOLLOW, SHIELD_CARD, HOLD, MARSHAL, CARRY, CAMP_CARD, BANNER_MEMORY]
	check(_in_order(beats, wants), "the scene in order: %s" % str(beats))
	for gone: String in ["THE TOWERS / THE VENETIANS", "THE AXES COME DOWN", "(LATER, IN THE MARSHAL'S BOOK)", "GO. TELL THE CAMP ON THE LAND SIDE", "NOT SMALL",
			"DANES AND ENGLISH", "A MUCH LARGER FORCE", "HUNDRED THOUSAND HORSEMEN"]:
		check(not _has_shown(scene, gone), "%s is not shown" % gone)
	check_eq(_count_of(_noticed(scene), PARAPET), 1, "the axe-men are announced once, in three words")
	check_eq(_count_of(_noticed(scene), DOGE_ORDER), 1, "the Doge's order is a notice, once")
	# The shield is asked for twice, both times where he can read it: the card as they come down, the objective all through the stand.
	check(_remembered(scene).has(BANNER_MEMORY), "the blind man's landing is remembered")
	_end(r)


func test_7_2_the_guards_come_at_the_second_waypoint_and_when_the_landing_is_skipped() -> void:
	# Played: the notice and the three axe-men at the parapet, facing the player, when the stand begins.
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, _knight_state())
	var w: WalkStep = _to_walk(r, HOLD, 20000, [])
	check(w != null, "the stand begins")
	for n: String in ["v0", "v1", "v2"]:
		check(scene.actors.has(n), "%s stands at the parapet" % n)
	check_eq(_count_of(_noticed(scene), PARAPET), 1, "announced once, at the second waypoint")
	var doge: Actor = scene.actor("doge")
	var banner: PropEntity = null
	for e: Entity in scene.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "banner":
			banner = e
	check(banner != null and JsMath.hypot(banner.gx - (doge.gx + 0.3), banner.gy - (doge.gy - 0.1)) < 0.4, "the banner is at the Doge's side")
	_end(r)
	# Skipped: the landing walk skipped from the start, all three are there all the same.
	var q: Run = _begin()
	var skipped: LogScene = _scene(q, 2, _knight_state())
	var follow: WalkStep = _to_walk(q, FOLLOW, 3000, [])
	check(follow != null, "the landing begins")
	check(not skipped.actors.has("v0"), "nothing has come to the parapet yet")
	skipped.debug_skip()
	var hold: WalkStep = null
	for k: int in 3000:
		_step(q)
		hold = _walk(skipped)
		if hold != null and str(hold._def.get("objective")) == HOLD:
			break
	check(hold != null and str(hold._def.get("objective")) == HOLD, "the stand begins all the same")
	var marks: Array = ["8", "9", "7"]
	for k: int in 3:
		var a: Actor = skipped.actors.get("v%d" % k)
		check(a != null, "v%d appears" % k)
		if a != null:
			var m: SvProjection.Vec2 = skipped.marker(marks[k])
			check(JsMath.hypot(a.gx - m.x, a.gy - m.y) < 1.5, "v%d stands at marker %s" % [k, marks[k]])
	_end(q)


func test_7_2_the_stand_holds_for_18_seconds_without_a_rout_and_the_word_is_cleared_only_at_the_camp() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, _knight_state())
	var hold: WalkStep = _to_walk(r, HOLD, 20000, [])
	check(hold != null, "the stand begins")
	if hold == null:
		_end(r)
		return
	check(not _has_shown(scene, "THE VENETIANS TAKE TOWERS"), "no caption of a retreat")
	var began: int = r.steps
	# Shield up, nobody struck, nothing else done: he is knocked down and gets up as the walk's own rules have it.
	r.game.input.override = SvInput.Override.new(0.0, 0.0, false, true)
	var ended: bool = false
	for k: int in 2400:
		var cur: WalkStep = _walk(scene)
		if cur == null or str(cur._def.get("objective")) != HOLD:
			ended = true
			break
		r.game.input.override = SvInput.Override.new(0.0, 0.0, false, true)
		_step(r)
	check(ended, "the stand ends")
	var seconds: float = (r.steps - began) * DT
	check(seconds >= 17.9, "the clock runs the whole 18 s with no one routed (%.1f s)" % seconds)
	check(seconds < 40.0, "and it ends (%.1f s)" % seconds)
	check_eq(hold._combat.routed, 0.0, "nobody was routed")
	_stand(r)
	# The word: the marshal's admission is read, the Doge's order is noticed, the word is carried until the camp.
	var carry: WalkStep = _next_walk(r, CARRY, 6000)
	check(carry != null, "the walk to the camp begins")
	check(_has_shown(scene, MARSHAL), "the marshal's admission was heard")
	check_eq(_carried(scene), "WORD FOR THE CAMP", "he carries the word")
	var camp: SvProjection.Vec2 = scene.marker("2")
	_put(r, camp.x + 7.0, camp.y - 7.0, 30)
	check(_walk(scene) != null and str(_walk(scene)._def.get("objective")) == CARRY, "half way, the walk goes on")
	check_eq(_carried(scene), "WORD FOR THE CAMP", "and he still carries it")
	_put(r, camp.x, camp.y, 5)
	_drive(r, func() -> bool: return _has_shown(scene, CAMP_CARD), 300, [])
	check_eq(_carried(scene), "", "at the camp the word is given")
	check(_has_shown(scene, CAMP_CARD), "and the camp's card follows")
	_end(r)


func test_7_2_the_banner_clock_pauses_away_from_the_parapet_and_resumes_on_return() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, _knight_state())
	var hold: WalkStep = _to_walk(r, HOLD, 20000, [])
	var at: SvProjection.Vec2 = scene.marker("1")
	_put(r, at.x, at.y, 30)
	var held: float = hold.w.time
	check(held > 0.4, "the stand has started")
	_put(r, 8.5, 21.5, 1100)
	check(_walk(scene) == hold, "a full 18 seconds on the road cannot win the stand")
	check_near(hold.w.time, held, "time already defended is kept")
	check_eq(hold.w.objective, "BACK TO THE BANNER. HOLD PAUSED.", "the pause is visible")
	var pointer: Dictionary = (hold._def["pointer"] as Callable).call(scene, hold.w)
	var target: SvProjection.Vec2 = pointer["at"]
	check_near(JsMath.hypot(target.x - at.x, target.y - at.y), 0.0, "the arrow points back to the banner")
	_put(r, at.x, at.y, 6)
	check(hold.w.time > held, "the clock resumes at the banner")
	check_eq(hold.w.objective, "", "the shield order is restored")
	_end(r)


func test_7_2_the_treats_lie_beside_the_banners_road_and_through_the_tents_and_one_is_eaten_with_the_word_in_his_mouth_label() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, _knight_state())
	var follow: WalkStep = _to_walk(r, FOLLOW, 3000, [])
	check(follow != null, "the landing begins")
	var forage: Forage = Forage.peek(scene)
	check(forage != null, "the treats are laid")
	var laid: Array[SvProjection.Vec2] = []
	for q: SvProjection.Vec2 in Ch7.RETURN_ARCS:
		if forage != null and _treat_at(forage, q):
			laid.append(q)
	check(laid.size() >= Ch7.RETURN_ARCS.size() - 1, "the arcs are laid (%d of %d)" % [laid.size(), Ch7.RETURN_ARCS.size()])
	var banner: SvProjection.Vec2 = scene.marker("1")
	var camp: SvProjection.Vec2 = scene.marker("2")
	var beside: int = 0
	var tents: int = 0
	for q: SvProjection.Vec2 in laid:
		check(JsMath.hypot(q.x - banner.x, q.y - banner.y) > 6.0, "clear of the fight at the banner (%.1f, %.1f)" % [q.x, q.y])
		if q.x < 15.0 and q.y < 21.0:
			beside += 1
			check(absf(q.x - 8.5) > Config.STORY.VOLLEY.COVER, "out of the banner's cover as it goes up (%.1f, %.1f)" % [q.x, q.y])
		if q.x > 15.0:
			tents += 1
	check(beside >= 5 and tents >= 5, "beside the road %d, through the tents %d" % [beside, tents])
	var end: SvProjection.Vec2 = Ch7.RETURN_ARCS[Ch7.RETURN_ARCS.size() - 1]
	check(JsMath.hypot(end.x - camp.x, end.y - camp.y) < 4.6, "the way ends at the camp (%.1f, %.1f)" % [end.x, end.y])
	# With the word carried (a label, not the mouth) a treat of the tents' way is eaten all the same.
	r.scene.pilot = r.pilot_on
	var carry: WalkStep = _to_walk(r, CARRY, 20000, [])
	check(carry != null, "the walk to the camp begins")
	check_eq(_carried(scene), "WORD FOR THE CAMP", "he carries the word")
	forage = Forage.peek(scene)
	var spot: SvProjection.Vec2 = null
	for q: SvProjection.Vec2 in laid:
		if forage != null and q.x > 15.0 and q.y > 16.0 and _treat_at(forage, q):
			spot = q
			break
	check(spot != null, "a treat among the tents is still lying")
	if spot != null:
		var count: int = forage._treats.size()
		_put(r, spot.x, spot.y, 3)
		check_eq(forage._treats.size(), count - 1, "it is eaten with the word carried")
	_end(r)


static func _volleys(w: WalkStep) -> Volleys:
	return w.w.data.get("volleys") as Volleys


## The landing (level `level`), up to where the Doge is at `gy`, the player close behind him; the walk.
func _landing_at(r: Run, level: String, gy: float) -> WalkStep:
	r.game.difficulty = level
	var scene: LogScene = _scene(r, 2, _knight_state())
	var follow: WalkStep = _to_walk(r, FOLLOW, 3000, [])
	scene.pilot = null
	_behind(r, follow, gy)
	return follow


## Close behind the banner until it is at `gy`, or the landing is over (at most `limit` steps).
func _behind(r: Run, follow: WalkStep, gy: float, limit: int = 3000) -> void:
	var doge: Actor = r.scene.actor("doge")
	for k: int in limit:
		if _walk(r.scene) != follow or doge.gy <= gy:
			return
		if JsMath.hypot(doge.gx + 0.2 - r.scene.player.gx, doge.gy + 1.1 - r.scene.player.gy) > 0.25:
			_steer(r, doge.gx + 0.2, doge.gy + 1.1)
		else:
			_stand(r)
		_step(r)


## The next volley's rings (true), the player at (x, y) all the while when `at` is given.
func _next_rings(r: Run, v: Volleys, at: SvProjection.Vec2 = null, limit: int = 600) -> bool:
	for k: int in limit:
		if not v.rings.is_empty():
			return true
		if at != null:
			r.scene.player.set_grid_position(at.x, at.y)
		_step(r)
	return false


## Until the volley in the air has fallen; the shield up or down.
func _until_fallen(r: Run, v: Volleys, shield: bool = false) -> void:
	var n: int = v.fallen
	for k: int in 300:
		if v.fallen > n:
			return
		r.game.input.override = SvInput.Override.new(0.0, 0.0, false, shield)
		_step(r)


func test_7_2_close_behind_the_banner_no_bolt_touches_him_on_any_difficulty() -> void:
	for level: String in ["squire", "knight", "crusader"]:
		var r: Run = _begin()
		var follow: WalkStep = _landing_at(r, level, 20.0)
		var v: Volleys = _volleys(follow)
		check(v != null and v.fallen >= 2, "%s: volleys fell on the way up" % level)
		_behind(r, follow, 8.0)
		check(v != null and v.fallen >= 4, "%s: and went on falling (%d)" % [level, v.fallen if v != null else 0])
		check_eq(float(r.scene.metrics["caught"]), 0.0, "%s: not one hit under the banner" % level)
		check_eq(_count_of(_noticed(r.scene), Ch7.LANDING_BOLTS["notice"]), 1, "%s: what to do is said once" % level)
		check(r.sounds.played.has("clang"), "%s: the shields round the banner ring" % level)
		_end(r)


func test_7_2_out_of_the_cover_a_bolt_costs_a_heart_and_the_shield_or_a_step_out_of_the_ring_saves_it() -> void:
	var r: Run = _begin()
	var follow: WalkStep = _landing_at(r, "knight", 21.0)
	var v: Volleys = _volleys(follow)
	var doge: Actor = r.scene.actor("doge")
	var p: Zampano = r.scene.player
	# Three tiles beside the banner (near enough for the Doge to go on), standing: a ring lies on him.
	_until_fallen(r, v) if not v.rings.is_empty() else null
	check(_next_rings(r, v, SvProjection.Vec2.new(doge.gx + 3.0, doge.gy)), "rings")
	check(Volleys.near(v.rings, p.gx, p.gy) < Config.STORY.VOLLEY.RADIUS, "one ring lies where he stands")
	var before: float = v.hearts
	_until_fallen(r, v)
	check_eq(v.hearts, before - 1.0, "a heart is gone")
	check_eq(p.state, "hurt", "he is thrown back")
	check(p.knock_x < 0.0, "towards the banner")
	# The same with the shield up.
	check(_next_rings(r, v, SvProjection.Vec2.new(doge.gx + 3.0, doge.gy)), "rings again")
	_until_fallen(r, v, true)
	check_eq(v.hearts, before - 1.0, "the shield takes it")
	# The same, one step out of the rings before they are full.
	_stand(r)
	check(_next_rings(r, v, SvProjection.Vec2.new(doge.gx + 3.0, doge.gy)), "rings once more")
	var free: SvProjection.Vec2 = null
	for k: int in 24:
		var q: SvProjection.Vec2 = SvProjection.Vec2.new(p.gx + JsMath.cos(k * PI / 12) * 1.1, p.gy + JsMath.sin(k * PI / 12) * 1.1)
		if free == null and Volleys.near(v.rings, q.x, q.y) > Config.STORY.VOLLEY.RADIUS + 0.1:
			free = q
	check(free != null, "there is room to step out")
	if free != null:
		check(_go(r, free.x, free.y, 60, 0.15), "he gets there while they fill")
	check(not v.rings.is_empty(), "before they fall")
	_until_fallen(r, v)
	check_eq(v.hearts, before - 1.0, "and nothing hits him")
	_end(r)


func test_7_2_the_doge_stands_while_the_bolts_are_in_the_air_and_walks_on_when_they_have_fallen() -> void:
	var r: Run = _begin()
	var follow: WalkStep = _landing_at(r, "knight", 24.0)
	var v: Volleys = _volleys(follow)
	var doge: Actor = r.scene.actor("doge")
	if not v.rings.is_empty():
		_until_fallen(r, v)
	r.scene.player.set_grid_position(doge.gx, doge.gy + 1.0)
	check(_next_rings(r, v), "a volley")
	_step(r)
	var y: float = doge.gy
	_until_fallen(r, v)
	check_near(doge.gy, y, "he has not moved")
	for k: int in 40:
		_step(r)
	check(doge.gy < y - 0.5, "he goes on (%.2f from %.2f)" % [doge.gy, y])
	# The scene leaves the landing in the middle of a volley: he is not left standing, and no ring is left.
	for k: int in 600:
		if not v.rings.is_empty():
			break
		_behind(r, follow, 0.0, 1)
	check(not v.rings.is_empty(), "another volley")
	_step(r)
	check_eq(doge.behavior.get("kind"), "idle", "he stands")
	r.scene.debug_skip()
	for k: int in 3:
		_step(r)
	check(v.rings.is_empty(), "no ring is left")
	check_eq(doge.behavior.get("kind"), "goto", "the Doge has his own way again")
	_end(r)


func test_7_2_out_of_hearts_he_gets_up_beside_the_banner_and_at_squire_where_he_fell() -> void:
	for level: String in ["knight", "squire"]:
		var r: Run = _begin()
		var follow: WalkStep = _landing_at(r, level, 21.0)
		var v: Volleys = _volleys(follow)
		var doge: Actor = r.scene.actor("doge")
		if not v.rings.is_empty():
			_until_fallen(r, v)
		var full: float = v.max_hearts
		check_eq(full, 3.0 if level == "knight" else 5.0, "%s: his hearts" % level)
		for k: int in int(full):
			check(_next_rings(r, v, SvProjection.Vec2.new(doge.gx + 3.0, doge.gy)), "%s: rings %d" % [level, k])
			_until_fallen(r, v)
		check(_drive(r, func() -> bool: return _has_shown(r.scene, "KNOCKED DOWN / %s" % Ch7.LANDING_BOLTS["knocked"]), 30, []), "%s: the card" % level)
		check(_drive(r, func() -> bool: return _walk(r.scene) == follow, 600, []), "%s: the landing goes on" % level)
		check_eq(v.hearts, full, "%s: whole again" % level)
		check_eq(float(r.scene.metrics["restarts"]), 1.0, "%s: one restart" % level)
		var away: float = JsMath.hypot(r.scene.player.gx - doge.gx, r.scene.player.gy - doge.gy)
		check((away <= Config.STORY.VOLLEY.COVER) == (level == "knight"), "%s: %.1f from the banner" % [level, away])
		_end(r)


func test_7_2_where_a_volley_falls() -> void:
	const V := Config.STORY.VOLLEY
	var r: Run = _begin()
	_scene(r, 2, _knight_state())
	check(_to_walk(r, FOLLOW, 3000, []) != null, "the field")
	var map: GameMap = r.scene.world.map
	var cover: SvProjection.Vec2 = SvProjection.Vec2.new(8.5, 16.5)
	for k: int in 40:
		# Out of the cover and running: one on him, one on his way; always apart, on open ground, clear of the banner's cover.
		var him: SvProjection.Vec2 = SvProjection.Vec2.new(12.0, 12.5 + k * 0.1)
		var ahead: SvProjection.Vec2 = SvProjection.Vec2.new(12.0, him.y - 4.0)
		var out: Array[SvProjection.Vec2] = Volleys.places(map, him, ahead, cover)
		check(out.size() >= 5 and out.size() <= int(V.COUNT), "a volley of %d" % out.size())
		check(Volleys.near(out, him.x, him.y) < 1e-9, "one on him")
		check(Volleys.near(out, ahead.x, ahead.y) < 1e-9 or not map.is_walkable(floori(ahead.x), floori(ahead.y)), "one on his way")
		# Under the banner: none on him.
		var under: Array[SvProjection.Vec2] = Volleys.places(map, SvProjection.Vec2.new(8.7, 17.8), SvProjection.Vec2.new(8.7, 17.8), cover)
		check(Volleys.near(under, 8.7, 17.8) > V.RADIUS, "under the banner, none on him")
		for at: Array[SvProjection.Vec2] in [out, under]:
			for i: int in at.size():
				check(map.is_walkable(floori(at[i].x), floori(at[i].y)), "on open ground")
				check(JsMath.hypot(at[i].x - cover.x, at[i].y - cover.y) >= V.COVER + V.RADIUS - 1e-6, "clear of the cover")
				for j: int in i:
					check(JsMath.hypot(at[i].x - at[j].x, at[i].y - at[j].y) >= V.GAP, "a dog's room between two")
	# Just out of the cover: his ring is pushed off the banner's edge, and still reaches him.
	var near: Array[SvProjection.Vec2] = Volleys.places(map, SvProjection.Vec2.new(8.5 + V.COVER + 0.1, 16.5), SvProjection.Vec2.new(8.5 + V.COVER + 0.1, 16.5), cover)
	check(Volleys.near(near, 8.5 + V.COVER + 0.1, 16.5) < V.RADIUS, "the edge of the cover is no hiding place outside it")
	_end(r)


func test_7_2_the_road_back_burns_and_the_way_is_by_the_tents() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, _knight_state())
	var carry: WalkStep = _to_walk(r, CARRY, 20000, [])
	check(carry != null, "the walk to the camp begins")
	_step(r)
	_step(r)
	var map: GameMap = scene.world.map
	# From wall to wall, wherever there is ground: no way through it, none round it but by the tents.
	for j: int in range(Ch7.ROAD_FIRE[1], Ch7.ROAD_FIRE[3] + 1):
		check(not map.is_walkable(Ch7.ROAD_FIRE[0] - 1, j) and not map.is_walkable(Ch7.ROAD_FIRE[2] + 1, j), "row %d: a wall at each end" % j)
		for i: int in range(Ch7.ROAD_FIRE[0], Ch7.ROAD_FIRE[2] + 1):
			check(carry._fire.has(map.index(i, j)) == map.is_walkable(i, j), "(%d, %d) burns" % [i, j])
	var burning: int = carry._fire.keys().size()
	check(not _has_shown(scene, "FIRE! /"), "without 7.5's card")
	# Straight at it: thrown back, never through. (The bolts leave him alone here: his hearts are kept full.)
	var v: Volleys = _volleys(carry)
	scene.pilot = null
	_put(r, 5.5, 19.5, 1)
	for k: int in 240:
		v.hearts = 3.0
		_steer(r, 5.5, 26.0, 1.0)
		_step(r)
		check(scene.player.gy < 22.0, "not through the fire (%.2f)" % scene.player.gy)
	check(_count_of(_noticed(scene), "HOT!") > 0, "it is hot")
	check_eq(carry._fire.keys().size(), burning, "and it does not spread")
	# What the arrow says, place by place; below the camp's wall the goal itself.
	for q: Array in [[7.5, 7.5, "THE TENTS"], [14.0, 18.0, "THE TENTS"], [16.5, 12.0, "THE TENTS"], [19.4, 17.6, "THE LOWER ROAD"], [17.0, 23.0, "THE LOWER ROAD"]]:
		_put(r, q[0], q[1], 1)
		var way: Variant = Ch7._camp_way(scene.player)
		check(way != null and (way as Dictionary)["label"] == q[2], "at (%.1f, %.1f) the arrow says %s" % q)
	for q: Array in [[18.6, 25.0], [6.0, 24.5]]:
		_put(r, q[0], q[1], 1)
		check(Ch7._camp_way(scene.player) == null, "at (%.1f, %.1f) it shows the camp" % q)
	_end(r)


## Start the next walk on the tile under test. The banner must be defended at the parapet before moving him here.
func _start_road(r: Run, x: float, y: float) -> WalkStep:
	check(_drive(r, func() -> bool: return _has_shown(r.scene, MARSHAL), 20000, []), "the stand is won")
	_put(r, x, y, 0)
	return _to_walk(r, CARRY, 6000, [])


## DECISIONS.md, "The fire never closes on him": cover even a start on the road's last rows.
func test_7_2_the_road_lit_under_him_throws_him_clear_and_so_after_a_knock_down() -> void:
	for y: float in [21.3, 21.9, 22.1, 22.7]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 2, _knight_state())
		var carry: WalkStep = _start_road(r, 8.5, y)
		check(floori(scene.player.gy) == floori(y), "y %.1f: the way back begins where he stands" % y)
		var map: GameMap = scene.world.map
		var alight: Callable = func() -> bool: return carry._fire.has(map.index(floori(scene.player.gx), floori(scene.player.gy)))
		_step(r)
		_step(r)
		check(alight.call(), "y %.1f: the road burns under him" % y)
		var n: int = 0
		while n < 240 and alight.call():
			_step(r)
			n += 1
		check(n < 240, "y %.1f: clear of it by himself (%.2f after %.1f s)" % [y, scene.player.gy, n / 60.0])
		check((scene.player.gy < 21.0) == (y < 22.0), "y %.1f: by the nearer side (%.2f)" % [y, scene.player.gy])
		if y == 22.1:
			# Far off by now, he is knocked down and put back where the walk began, alight: out again, not toward where he was.
			_put(r, 19.4, 17.6, 2)
			carry._reset(scene)
			check(alight.call(), "back on the burning road")
			_stand(r)
			n = 0
			while n < 240 and alight.call():
				_step(r)
				n += 1
			check(n < 240 and scene.player.gy > 23.0 and absf(scene.player.gx - 8.5) < 0.5, "straight out (%.2f, %.2f)" % [scene.player.gx, scene.player.gy])
		_end(r)


## A corner of a rock's tile: he fits in it, it never burns, and all round it does. It is not a place to be thrown back to.
func test_7_2_who_stands_in_a_rock_s_corner_as_the_road_is_lit_gets_out_too() -> void:
	# [where he stands, the way he pushes, the row he comes out on]
	for c: Array in [[4.07, 22.07, 0.0, -1.0, 20], [11.93, 22.07, 1.0, 0.0, 23]]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 2, _knight_state())
		var carry: WalkStep = _start_road(r, c[0], c[1])
		_step(r)
		_step(r)
		var map: GameMap = scene.world.map
		var p: Zampano = scene.player
		check(floori(p.gx) == floori(c[0]) and floori(p.gy) == 22 and not map.is_walkable(floori(p.gx), 22), "in the rock's tile (%.2f, %.2f)" % [p.gx, p.gy])
		check(carry._fire.has(map.index(floori(p.gx), 21)), "and the road burns")
		var n: int = 0
		while n < 300 and p.gy >= 21.0 and p.gy < 23.0:
			_steer(r, p.gx + float(c[2]) * 4.0, p.gy + float(c[3]) * 4.0, 1.0)
			_step(r)
			n += 1
		check(n < 300, "pushing out of (%.2f, %.2f) he is out (%.2f, %.2f after %.1f s)" % [c[0], c[1], p.gx, p.gy, n / 60.0])
		# Up from the camp's side into the rock's lower corner: the way he came is still the open ground below.
		_put(r, 4.3, 23.4, 2)
		_put(r, 4.07, 22.95, 2)
		check(floori(p.gy) == 22 and carry._fire_safe != null and floori(carry._fire_safe.y) == 23, "he came from below (%.2f, %.2f)" % [carry._fire_safe.x, carry._fire_safe.y])
		_end(r)


func test_7_2_the_bolts_reach_to_the_tents_and_no_further_and_the_pilot_runs_through_them_to_the_camp() -> void:
	# Among the tents nothing falls; above them it does.
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, _knight_state())
	var carry: WalkStep = _to_walk(r, CARRY, 20000, [])
	scene.pilot = null
	_step(r)
	var v: Volleys = _volleys(carry)
	check(not _next_rings(r, v, SvProjection.Vec2.new(19.4, 17.6), 300), "none among the tents")
	check(_next_rings(r, v, SvProjection.Vec2.new(17.5, 11.5), 120), "but over the top of the camp")
	check_eq(_count_of(_noticed(scene), Ch7.ROAD_BOLTS["notice"]), 1, "where to run is said once")
	_end(r)
	# The pilot, at the worst: by the tents, and home.
	for skill: float in [0.0, 1.0]:
		var q: Run = _begin()
		q.game.difficulty = "crusader"
		var again: LogScene = _scene(q, 2, _knight_state())
		var pilot: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", skill, "knight", 1.0))
		again.pilot = pilot
		check(_to_walk(q, CARRY, 20000, []) != null, "skill %.0f: the way back" % skill)
		again.pilot = pilot
		var sc: Dictionary = {"east": 0.0}
		check(_drive(q, func() -> bool:
			sc["east"] = JsMath.max(float(sc["east"]), again.player.gx)
			return _has_shown(again, CAMP_CARD), 6000, []), "skill %.0f: he is home" % skill)
		check(float(sc["east"]) > 16.0, "skill %.0f: by the tents (%.1f)" % [skill, sc["east"]])
		_end(q)


# ------------------------------------------------------------------ 7.3

const UNCLE_CARD: String = "BAGNASKIZ / ALEXIOS III, THE PRINCE'S UNCLE"
const EMPEROR_LINE: String = "I RIDE OUT. ALL OF YOU. AT THEM."
const PIERRE_ORDER_73: String = "STAY AT MY SHOULDER. RIDE WHEN I RIDE. STOP WHEN I STOP."
const RIDE: String = "RIDE LEVEL WITH PIERRE, AT HIS CALL."
const TURNS_CARD: String = "THE EMPEROR TURNS BACK / NOBODY STRIKES A BLOW."
const WENT_ON: String = "WE WENT ON. AT A WALK, AND THEN NOT AT A WALK."
const ANGELS: String = "THE LADIES ON THE WALLS THOUGHT WE LOOKED LIKE ANGELS. ESPECIALLY ONE OF US."
const WHO_TOLD: String = "WHO TOLD YOU THAT?"
const COULD_TELL: String = "I COULD TELL."
const POT: String = "LOOK AT THE POT OR RIDE TO THE CANAL."
const WIND_MEMORY: String = "THERE WAS A WINDOW, AND THE WIND TOOK WHAT SHE SAID."
const LINE: Array[String] = ["emperor", "v1", "v2", "g1", "g2", "g3"]
const BENDS: String = "THE LINE BENDS ROUND THE WATER. KEEP YOUR PLACE."
const BOTH_BOOKS: String = "ONE BOOK SAYS AT A WALK. ANOTHER, AT FULL SPEED. THE DREAM RIDES BOTH."


func _label(scene: StoryScene) -> String:
	var m: StoryHud.Mode = scene.hud._mode
	return m.label if m != null else ""


func _nerve(scene: StoryScene) -> float:
	var m: StoryHud.Mode = scene.hud._mode
	return m.value if m != null else -1.0


func _line_at(scene: StoryScene) -> Array:
	var out: Array = []
	for n: String in LINE:
		var a: Actor = scene.actor(n)
		out.append([a.gx, a.gy])
	return out


## The largest distance any of the line across the canal has moved from `was` (a `_line_at`).
func _line_moved(scene: StoryScene, was: Array) -> float:
	var most: float = 0.0
	for k: int in LINE.size():
		var a: Actor = scene.actor(LINE[k])
		most = JsMath.max(most, JsMath.hypot(a.gx - float(was[k][0]), a.gy - float(was[k][1])))
	return most


func test_7_3_the_ride_in_order_with_the_cut_cards_and_lines_gone_and_the_reward_once() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	var before: float = _meter(scene, "supervillained")
	check(_drive(r, func() -> bool: return _finished(r), 40000, []), "7.3 finishes")
	var beats: Array[String] = _beats(scene)
	var wants: Array[String] = [UNCLE_CARD, EMPEROR_LINE, PIERRE_ORDER_73, RIDE, TURNS_CARD, WENT_ON, ANGELS, WHO_TOLD, COULD_TELL, POT, WIND_MEMORY]
	check(_in_order(beats, wants), "the scene in order: %s" % str(beats))
	for gone: String in ["A FAMILIAR FACE", "EVERY HORSE IN ITS HOUSINGS", "TWO COMMANDERS TO EACH BATTALION", "FLANDERS HAS THE VANGUARD",
			"THERE WERE A LOT OF THEM", "LET THEM SHOUT", "NOBODY RIDES BEFORE ANOTHER.", "THE EMPEROR TURNS FOR THE CITY"]:
		check(not _has_shown(scene, gone), "%s is not shown" % gone)
	var named: int = 0
	for t: String in _texts(scene):
		if t.contains("ALEXIOS III"):
			named += 1
	check_eq(named, 1, "the prince's uncle is named once")
	check_eq(_count_of(_said(scene), "FLANDERS FIRST!"), 1, "Flanders is called once, in the crowd's chatter")
	for call: String in ["HOLD! WE DO NOT TURN BACK!", "RIDE ON, IN GOD'S NAME! AT A WALK!", "AT A WALK!", "HALT! HERE, ON THE HILLOCK."]:
		check_eq(_count_of(_said(scene), call), 1, "Pierre calls %s once" % call)
	check_eq(_count_of(_said(scene), "AT FULL SPEED!"), 2, "and full speed twice")
	check_eq(_count(_noticed(scene), BENDS), 1, "the bends are told once")
	check_eq(_count(_noticed(scene), BOTH_BOOKS), 1, "both books, once")
	var scraps: int = 0
	for t: String in _said(scene):
		if t.begins_with("(..."):
			scraps += 1
	check(scraps >= 2, "the wind takes her words: scraps heard (%d)" % scraps)
	check_eq(_meter(scene, "supervillained") - before, 15.0, "+15 Supervillained, once")
	check_eq(_flag(scene, "vanguard"), true, "the vanguard is kept")
	var values: Array = (scene.state["book"] as Dictionary)["values"]
	check_eq(_count(values, "Physical courage"), 1, "Physical courage, once")
	check_eq(_count_of(_remembered(scene), WIND_MEMORY) if false else _count(_remembered(scene), WIND_MEMORY), 1, "the wind's line is remembered once")
	for n: String in _noticed(scene):
		if n.begins_with("NONE RIDES") or n.begins_with("BACK INTO") or n.begins_with("HE WANTS") or n.begins_with("YOU DROP"):
			continue
		check(n.length() <= 70, "a crowd notice stays short: %s" % n)
	_end(r)


func test_7_3_the_line_across_the_canal_turns_back_as_the_halt_is_held_before_anyone_speaks_and_nobody_is_struck() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	check(_drive(r, func() -> bool: return _label(scene) == "NERVE - HALT", 30000, []), "he rides up to the halt")
	var halt_at: int = r.steps
	var was: Array = _line_at(scene)
	var moved_at: int = -1
	var walk_ended: int = -1
	var card_at: int = -1
	var struck: bool = false
	for k: int in 2400:
		_step(r)
		if r.scene.player.state != "free":
			struck = true
		if moved_at < 0 and _line_moved(scene, was) > 0.2:
			moved_at = r.steps
		var w: WalkStep = _walk(scene)
		if walk_ended < 0 and (w == null or str(w._def.get("objective")) != RIDE):
			walk_ended = r.steps
		if card_at < 0 and _has_shown(scene, TURNS_CARD):
			card_at = r.steps
			break
	check(moved_at > 0, "the line turns")
	var since: float = (moved_at - halt_at) * DT
	check(since >= 0.9 and since <= 1.6, "after the halt has been held for a second (%.2f s)" % since)
	check(walk_ended > moved_at, "it moves first, the ride ends after it")
	check(walk_ended - moved_at >= 60, "and the ride ends over a second later (%.2f s), the halt's 2.5 s" % ((walk_ended - moved_at) * DT))
	check((card_at - walk_ended) * DT >= 0.95, "the card waits a second after the ride (%.2f s)" % ((card_at - walk_ended) * DT))
	check(_line_moved(scene, was) >= 1.5, "and by the card they are well on their way (%.1f tiles)" % _line_moved(scene, was))
	for k: int in [3, 4, 5]:
		var rider: Actor = scene.actor(LINE[k])
		var gone: float = JsMath.hypot(rider.gx - float(was[k][0]), rider.gy - float(was[k][1]))
		check(gone > 2.0 and gone < 3.6, "%s rides off about three tiles and stops (%.2f)" % [LINE[k], gone])
	check(not struck, "no blow: he is never knocked, hurt or caught")
	check_eq(scene.metrics["caught"], 0.0, "nobody caught him")
	check_eq(scene.metrics["nerveBroken"], 0.0, "his nerve held")
	for n: String in LINE:
		var a: Actor = scene.actor(n)
		check(a.hostile == false or a.foe == null, "%s is no foe" % n)
	_end(r)


## Drives on with the autopilot until the HUD says `label`; the lowest nerve seen on the way.
func _ride_to(r: Run, label: String, limit: int = 30000) -> float:
	var low: float = 1.0
	for k: int in limit:
		if _label(r.scene) == label:
			break
		_step(r)
		if _nerve(r.scene) >= 0.0:
			low = JsMath.min(low, _nerve(r.scene))
	return low


func test_7_3_a_player_who_hesitates_and_falls_back_recovers_without_losing_the_ride() -> void:
	# He hesitates at the hold for 40 and for 80 steps (two thirds of a second and a second and a third) and rides back.
	for steps: int in [40, 80]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 3, _knight_state())
		var before: float = _meter(scene, "supervillained")
		_ride_to(r, "NERVE - HOLD")
		check_eq(_label(scene), "NERVE - HOLD", "Pierre calls the hold")
		var sb: Actor = scene.actor("sbrim")
		var camp: SvProjection.Vec2 = scene.marker("2")
		# He falls back the herd's way, toward the camp, out of the line.
		scene.pilot = null
		var low: float = 1.0
		for k: int in steps:
			_steer(r, camp.x, camp.y)
			_step(r)
			low = JsMath.min(low, _nerve(scene))
		var gap: float = JsMath.hypot(scene.player.gx - sb.gx, scene.player.gy - sb.gy)
		check(gap > Config.STORY.CHARGE.BAND, "%d steps: he has fallen out of the line (%.1f tiles from Pierre)" % [steps, gap])
		# He comes back: the autopilot rides to Pierre's shoulder.
		scene.pilot = r.pilot_on
		low = JsMath.min(low, _ride_to(r, "NERVE - HALT"))
		check(low > 0.0, "%d steps: his nerve never ran out (%.2f at the lowest)" % [steps, low])
		print("METRIC hesitation %d steps: %.1f tiles from Pierre, the lowest nerve %.2f" % [steps, gap, low])
		check_eq(scene.metrics["nerveBroken"], 0.0, "%d steps: no break" % steps)
		check(not _has_shown(scene, "OUT OF THE LINE"), "%d steps: no card sent him back" % steps)
		check(_drive(r, func() -> bool: return _finished(r), 20000, []), "%d steps: the ride is finished" % steps)
		check_eq(_meter(scene, "supervillained") - before, 15.0, "%d steps: the ride pays once" % steps)
		_end(r)


func test_7_3_a_broken_line_is_rejoined_beside_pierre_and_the_final_halt_still_pays_once() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	var before: float = _meter(scene, "supervillained")
	_ride_to(r, "NERVE - HOLD")
	var camp: SvProjection.Vec2 = scene.marker("2")
	scene.pilot = null
	for k: int in 1800:
		if _has_shown(scene, "OUT OF THE LINE"):
			break
		_steer(r, camp.x, camp.y)
		_step(r)
	check(_has_shown(scene, "OUT OF THE LINE / BACK BESIDE PIERRE: RIDE AT HIS CALL"), "the line breaks and says so")
	check_eq(scene.metrics["nerveBroken"], 1.0, "one break")
	# The card is over, he is put beside Pierre with his nerve back.
	_stand(r)
	for k: int in 600:
		var w: WalkStep = _walk(scene)
		if w != null and str(w._def.get("objective")) == RIDE:
			break
		_step(r)
	_step(r)
	var sb: Actor = scene.actor("sbrim")
	check(JsMath.hypot(scene.player.gx - sb.gx, scene.player.gy - sb.gy) < 2.5, "he is beside Pierre again")
	check_eq(scene.metrics["restarts"], 1.0, "one restart")
	check(_nerve(scene) > 0.9, "with his nerve back (%.2f)" % _nerve(scene))
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 30000, []), "the ride is finished")
	check_eq(_meter(scene, "supervillained") - before, 15.0, "the ride pays once")
	check_eq(_flag(scene, "vanguard"), true, "the vanguard is kept")
	_end(r)


## The ride's own pointer: his place in the line, and whether he is level.
func _place(r: Run) -> Dictionary:
	return (_walk(r.scene)._def["pointer"] as Callable).call(r.scene, _walk(r.scene).w)


func _riding(r: Run) -> bool:
	var w: WalkStep = _walk(r.scene)
	return w != null and str(w._def.get("objective")) == RIDE


func test_7_3_two_waters_lie_on_the_way_the_line_goes_round_them_and_the_map_is_as_it_was() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	_to_walk(r, RIDE)
	var map: GameMap = scene.world.map
	var rows: Array = StoryMaps.STORY_MAPS["plain"].rows
	for q: Array in Ch7.RIDE_WATER:
		for i: int in range(q[1], q[2] + 1):
			check(not str(rows[q[0]]).substr(i, 1).contains("~"), "(%d, %d) is dry in the map file" % [i, q[0]])
			check(map.circle_blocked(i + 0.5, q[0] + 0.5, 0.2), "(%d, %d) is water in the scene" % [i, q[0]])
	# Every place in the line is on open ground from the start to the hillock, Zampano's with room round it.
	var y: float = scene.marker("S").y
	var ahead_wet: bool = false
	while y >= Ch7.RIDE_LINE.back()[0]:
		var at: SvProjection.Vec2 = SvProjection.Vec2.new(Charge.line_x(Ch7.RIDE_LINE, y), y)
		var way: SvProjection.Vec2 = Charge.line_way(Ch7.RIDE_LINE, y)
		check(not map.circle_blocked(at.x, at.y, 0.35), "Pierre's way is open at row %.1f" % y)
		var mine: SvProjection.Vec2 = Charge.beside(at, way, Config.STORY.CHARGE.PLACE)
		check(not map.circle_blocked(mine.x, mine.y, 0.9), "Zampano's place is open at row %.1f" % y)
		if y <= Ch7.RIDE_LINE[0][0] - 3:
			for n: String in Ch7.RIDE_PLACES:
				var his: SvProjection.Vec2 = Charge.beside(at, way, Ch7.RIDE_PLACES[n][0], Ch7.RIDE_PLACES[n][1])
				check(not map.circle_blocked(his.x, his.y, 0.35), "%s's place is open at row %.1f" % [n, y])
		# Straight on from where he holds there is water.
		if map.circle_blocked(scene.marker("4").x - 1 + Config.STORY.CHARGE.PLACE, y, 0.3):
			ahead_wet = true
		y -= 0.25
	check(ahead_wet, "straight on from the hold his place is under water")
	check(absf(Ch7.RIDE_LINE[0][0] - scene.marker("4").y) < 0.01 and absf(Ch7.RIDE_LINE[0][1] - (scene.marker("1").x - 1)) < 0.01, "the line bends from marker 4 on")
	check(absf(Ch7.RIDE_LINE.back()[0] - (scene.marker("1").y + 1)) < 0.01 and Ch7.RIDE_LINE.back()[1] == Ch7.RIDE_LINE[0][1], "to the hillock, as before")
	_end(r)


func test_7_3_pierre_keeps_to_the_line_and_calls_a_walk_full_speed_a_walk_full_speed_each_on_a_bend() -> void:
	const R := Config.STORY.CHARGE
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	check(_drive(r, func() -> bool: return _label(scene) == "NERVE - HOLD", 20000), "he holds")
	check(_drive(r, func() -> bool: return _label(scene) != "NERVE - HOLD", 20000), "he rides on")
	var sb: Actor = scene.actor("sbrim")
	var calls: Array[String] = []
	var rows: Array[float] = []
	var off: float = 0.0
	var leg: int = 0
	var x0: float = sb.gx
	var y0: float = sb.gy
	for _k: int in 4000:
		if not _riding(r):
			break
		if calls.is_empty() or calls.back() != _label(scene):
			calls.append(_label(scene))
			rows.append(sb.gy)
			leg = 0
		x0 = sb.gx
		y0 = sb.gy
		_step(r)
		leg += 1
		off = JsMath.max(off, absf(sb.gx - Charge.line_x(Ch7.RIDE_LINE, sb.gy)))
		if leg == 30 and _riding(r):
			var pace: float = JsMath.hypot(sb.gx - x0, sb.gy - y0) / DT
			check(absf(pace - (R.WALK if calls.back().contains("WALK") else R.GALLOP if calls.back().contains("SPEED") else 0.0)) < 0.02,
				"%s: his pace (%.2f)" % [calls.back(), pace])
	check(not _riding(r), "the ride ends")
	check_eq(calls, ["NERVE - AT A WALK", "NERVE - AT FULL SPEED", "NERVE - AT A WALK", "NERVE - AT FULL SPEED", "NERVE - HALT"] as Array[String], "his calls")
	check(off < 0.2, "he keeps to the line (%.2f off it at most)" % off)
	for k: int in Ch7.RIDE_CALLS.size():
		check(absf(rows[k + 1] - float(Ch7.RIDE_CALLS[k][0])) < 0.1, "the call at row %.1f (%.2f)" % [Ch7.RIDE_CALLS[k][0], rows[k + 1]])
	check_eq(scene.metrics["nerveBroken"], 0.0, "the autopilot keeps the line")
	check(JsMath.hypot(sb.gx - Ch7.RIDE_LINE.back()[1], sb.gy - Ch7.RIDE_LINE.back()[0]) < 0.2, "and halts on the hillock")
	_end(r)


func test_7_3_his_place_is_at_pierre_s_right_shoulder_turns_with_the_line_and_is_lit_while_he_is_level() -> void:
	const R := Config.STORY.CHARGE
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	var sb: Actor = null
	var last_x: float = 0.0
	# Out on the straight, on the first bend (the line to the left) and on the second (to the right).
	for q: Array in [[57.0, 0], [45.5, -1], [33.0, 1]]:
		check(_drive(r, func() -> bool: return _riding(r) and scene.actor("sbrim").gy < float(q[0]), 30000), "Pierre is past row %s" % q[0])
		sb = scene.actor("sbrim")
		var way: SvProjection.Vec2 = Charge.line_way(Ch7.RIDE_LINE, sb.gy)
		check(signf(way.x) == float(q[1]) if q[1] != 0 else way.x == 0.0, "row %s: the way the line leans" % q[0])
		var at: SvProjection.Vec2 = _place(r)["at"]
		check_abs(JsMath.hypot(at.x - sb.gx, at.y - sb.gy), R.PLACE, 1e-6, "row %s: his place is %.1f from Pierre" % [q[0], R.PLACE])
		check(at.x > sb.gx and (at.y - sb.gy) * q[1] >= 0, "row %s: on his right, turned with the line" % q[0])
		check_eq(_place(r)["reach"], R.BAND, "the ring is as wide as he may be ahead or behind")
		# [across from his place, ahead of it, level?]
		for t: Array in [[0.0, 0.0, true], [-1.6, 0.0, true], [-1.95, 0.0, true], [-3.0, 0.0, false], [1.9, 0.0, true], [2.2, 0.0, false],
				[0.0, 1.3, true], [0.0, 1.6, false], [0.0, -1.3, true], [0.0, -1.6, false]]:
			var here: SvProjection.Vec2 = Charge.beside(_place(r)["at"], way, t[0], -float(t[1]))
			scene.player.set_grid_position(here.x, here.y)
			(_walk(scene)._def["onUpdate"] as Callable).call(scene, _walk(scene).w, 0.0)
			check_eq(_place(r)["open"], t[2], "row %s, %s across and %s ahead" % [q[0], t[0], t[1]])
		var back: SvProjection.Vec2 = _place(r)["at"]
		scene.player.set_grid_position(back.x, back.y)
		last_x = way.x
	check(last_x > 0, "the last was the second bend")
	_end(r)


## A rider who sees everything `lag` s late: to his place in the line, or (`straight`) only ever up the plain, matching the calls. Returns
## [breaks, the lowest nerve, seconds].
func _rider(straight: bool, lag: float) -> Array:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	_drive(r, func() -> bool: return _riding(r), 6000)
	scene.pilot = null
	var seen: Array = []
	var low: float = 1.0
	var ride: int = 0
	for k: int in 6000:
		var w: WalkStep = _walk(scene)
		if w != null and not _riding(r):
			break
		if w == null:
			_stand(r)
			_step(r)
			continue
		ride += 1
		var p: Zampano = scene.player
		var at: SvProjection.Vec2 = _place(r)["at"]
		seen.append([at.x, at.y, _label(scene)])
		var now: Array = seen[maxi(0, seen.size() - 1 - int(lag * 60))]
		var was: Array = seen[maxi(0, seen.size() - 13 - int(lag * 60))]
		var vx: float = (float(now[0]) - float(was[0])) * 5
		var vy: float = (float(now[1]) - float(was[1])) * 5
		var sp: float = JsMath.hypot(vx, vy)
		var dx: float = float(now[0]) - p.gx
		var dy: float = float(now[1]) - p.gy
		var behind: float = -dy if straight else ((dx * vx + dy * vy) / sp if sp > 0.3 else JsMath.hypot(dx, dy))
		if behind < (-0.6 if sp > 0.3 else 0.6):
			_stand(r)
		else:
			_steer(r, p.gx + (0.0 if straight else dx + vx * 0.6), p.gy + (-1.0 if straight else dy + vy * 0.6))
			r.game.input.override.run = str(now[2]).contains("SPEED") or behind > 0.9
		_step(r)
		if _nerve(scene) >= 0:
			low = JsMath.min(low, _nerve(scene))
	var out: Array = [scene.metrics["nerveBroken"], low, ride * DT]
	_end(r)
	return out


func test_7_3_who_steers_to_his_place_keeps_the_line_and_who_only_rides_straight_on_breaks_it() -> void:
	var quick: Array = _rider(false, 0.2)
	var slow: Array = _rider(false, 0.5)
	var straight: Array = _rider(true, 0.2)
	print("METRIC 7.3 rider quick %s slow %s straight %s" % [quick, slow, straight])
	check(quick[0] == 0.0 and quick[1] > 0.9, "a quick rider loses nothing (%s)" % str(quick))
	check(slow[0] == 0.0 and slow[1] > 0.3, "half a second late he still keeps the line (%s)" % str(slow))
	check(straight[0] >= 1.0, "straight on, he breaks it (%s)" % str(straight))
	check(straight[0] <= 4.0, "and still gets there (%s)" % str(straight))
	check(quick[2] > 34.0 and quick[2] < 42.0, "the ride lasts %.1f s" % quick[2])


func test_7_3_the_riders_keep_their_places_on_the_bends_and_nobody_hides_him_once_they_ride_on() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	check(_drive(r, func() -> bool: return _label(scene) == "NERVE - AT A WALK" and scene.actors["sbrim"].gy < 49.0, 30000), "they ride on")
	var worst: Dictionary = {}
	var level: bool = false
	var hidden: Dictionary = {}
	for _k: int in 4000:
		if not _riding(r):
			break
		_step(r)
		var sb: Actor = scene.actor("sbrim")
		var way: SvProjection.Vec2 = Charge.line_way(Ch7.RIDE_LINE, sb.gy)
		level = level or _noticed(scene).has("FLANDERS RIDES BESIDE THEM.")
		for n: String in Ch7.RIDE_PLACES:
			if n == "stpol" or level:
				var his: SvProjection.Vec2 = Charge.beside(SvProjection.Vec2.new(sb.gx, sb.gy), way, Ch7.RIDE_PLACES[n][0], Ch7.RIDE_PLACES[n][1])
				worst[n] = JsMath.max(worst.get(n, 0.0), JsMath.hypot(scene.actor(n).gx - his.x, scene.actor(n).gy - his.y))
		var p: Zampano = scene.player
		var mine: Depth.Rect = p.screen_rect()
		for n: String in scene.actors:
			var a: Actor = scene.actor(n)
			var o: Depth.Rect = a.screen_rect()
			if a.gx + a.gy > p.gx + p.gy and o.x < mine.x + mine.w * 0.7 and o.x + o.w > mine.x + mine.w * 0.3 and o.y < mine.y + mine.h * 0.7 and o.y + o.h > mine.y + mine.h * 0.3:
				hidden[n] = int(hidden.get(n, 0)) + 1
	check(level, "Flanders comes level")
	check_eq(worst.size(), 4, "every rider seen in his place")
	for n: String in worst:
		check(worst[n] < 1.2, "%s keeps his place (%.2f off it at most)" % [n, worst[n]])
	check(hidden.is_empty(), "nobody rides or walks in front of him (steps: %s)" % str(hidden))
	for n: String in ["cook1", "cook2"]:
		var sb: Actor = scene.actor("sbrim")
		check(JsMath.hypot(scene.actor(n).gx - sb.gx, scene.actor(n).gy - sb.gy) < 9, "%s has come along" % n)
	_end(r)


func test_7_3_the_hold_the_envoys_and_jack_flanders_home_and_back_and_the_window_quiet_over_the_notices() -> void:
	const R := Config.STORY.CHARGE
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	_drive(r, func() -> bool: return _riding(r), 6000)
	var at: Dictionary = {}
	var ride_from: int = r.steps
	var said: int = _said(scene).size()
	var noticed: int = _noticed(scene).size()
	var window: Array[float] = []
	var home: bool = false
	for _k: int in 4000:
		if not _riding(r):
			break
		_step(r)
		var t: float = (r.steps - ride_from) * DT
		var camp: SvProjection.Vec2 = scene.marker("2")
		if not home and at.has("HOLD! WE DO NOT TURN BACK!") and not at.has("TURN BACK, FOR GOD'S SAKE! DO NOT SHAME HIM!"):
			home = ["flanders", "f1", "f2"].all(func(n: String) -> bool: return absf(scene.actor(n).gy - camp.y) < 0.6)
		for k: int in range(said, _said(scene).size()):
			var what: String = _said(scene)[k]
			if what.begins_with("(..."):
				window.append(t)
			if at.has(what):
				what += " (2)"
			at[what] = t
		said = _said(scene).size()
		for k: int in range(noticed, _noticed(scene).size()):
			if not at.has(_noticed(scene)[k]):
				at[_noticed(scene)[k]] = t
		noticed = _noticed(scene).size()
	var hold: float = at["HOLD! WE DO NOT TURN BACK!"]
	var envoy: float = at["TURN BACK, FOR GOD'S SAKE! DO NOT SHAME HIM!"]
	var on: float = at["RIDE ON, IN GOD'S NAME! AT A WALK!"]
	check_abs(float(at["LORD, NOT SO FAR FROM THE HOST! BACK TO THE CAMP!"]), hold, 0.05, "Flanders turns back and Pierre holds")
	check(home, "his battalion is home before his envoys speak")
	check_abs(float(at["WE WILL NOT TURN BACK ONE STEP."]), envoy, 0.05, "they are answered at once")
	check_abs(float(at["EVERYONE'S GOING BACK, LITTLE KNIGHT. LAST ONE HOME IS PIERRE'S LAPDOG!"]) - envoy, 1.2, 0.05, "Jack has his say after the envoy's")
	check(on - hold >= R.HOLD and on - envoy >= 2.6, "they ride on when the hold is over and the envoys are gone (%.1f, %.1f s)" % [on - hold, on - envoy])
	check_abs(float(at["FLANDERS SPURS AFTER THEM."]) - on, 3.0, 0.1, "Flanders spurs after them three seconds on")
	check(float(at["FLANDERS RIDES BESIDE THEM."]) > on + 3.0 and float(at["FLANDERS RIDES BESIDE THEM."]) < on + 10.0, "and comes level (%.1f s on)" % (float(at["FLANDERS RIDES BESIDE THEM."]) - on))
	var full: float = at["AT FULL SPEED!"]
	check(at.has("AT FULL SPEED! (2)"), "the second full speed")
	var halt: float = at["HALT! HERE, ON THE HILLOCK."]
	check_abs((r.steps - ride_from) * DT - halt, R.HALT, 0.1, "the halt is held 2.5 s")
	check(window.size() >= 4, "the window is heard (%d)" % window.size())
	for t: float in window:
		check(not (t > on - 0.1 and t < on + 5.0) and not (t > full - 0.1 and t < full + 3.8) and t < halt - 0.1, "her words are not over the notices nor the halt (%.1f s)" % t)
	_end(r)


func test_7_3_the_herd_pulls_him_toward_the_camp_in_the_hold_and_harder_while_jack_speaks() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	var drift: Dictionary = {}
	for part: String in ["back", "home", "jack"]:
		var until: Callable = {"back": func() -> bool: return _label(scene) == "NERVE - HOLD",
			"home": func() -> bool: return scene.actors.has("e1") and scene.actor("e1").gy < scene.marker("2").y - 2,
			"jack": func() -> bool: return _count_of(_said(scene), "EVERYONE'S GOING BACK, LITTLE KNIGHT. LAST ONE HOME IS PIERRE'S LAPDOG!") > 0}[part]
		scene.pilot = r.pilot_on
		check(_drive(r, until, 20000), "%s: the moment comes" % part)
		scene.pilot = null
		_stand(r)
		var place: SvProjection.Vec2 = _place(r)["at"]
		scene.player.set_grid_position(place.x, place.y)
		scene.player.vx = 0.0
		scene.player.vy = 0.0
		for k: int in 45:
			_step(r)
		drift[part] = scene.player.gy - place.y
	print("METRIC 7.3 drift in 0.75 s: %s" % str(drift))
	check(drift["home"] > 0.2, "he is pulled toward the camp in the hold")
	check(drift["back"] > drift["home"] * 1.5, "harder while the battalion streams back")
	check(drift["jack"] > drift["back"] * 1.1, "and harder still while Jack speaks")
	_end(r)


func test_7_3_a_line_broken_on_a_bend_is_rejoined_at_his_place_there() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, _knight_state())
	check(_drive(r, func() -> bool: return _riding(r) and scene.actor("sbrim").gy < 30.5, 30000), "on the second bend")
	scene.pilot = null
	_stand(r)
	for k: int in 1200:
		if _has_shown(scene, "OUT OF THE LINE"):
			break
		_step(r)
	check(_has_shown(scene, "OUT OF THE LINE"), "left behind, he breaks the line")
	for k: int in 600:
		if _riding(r):
			break
		_step(r)
	var sb: Actor = scene.actor("sbrim")
	var at: SvProjection.Vec2 = Charge.beside(SvProjection.Vec2.new(sb.gx, sb.gy), Charge.line_way(Ch7.RIDE_LINE, sb.gy), Config.STORY.CHARGE.PLACE)
	check(JsMath.hypot(scene.player.gx - at.x, scene.player.gy - at.y) < 0.3, "back at his place (%.2f off)" % JsMath.hypot(scene.player.gx - at.x, scene.player.gy - at.y))
	check(not scene.world.map.circle_blocked(scene.player.gx, scene.player.gy, 0.3), "on open ground")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 30000, []), "and the ride is finished")
	_end(r)


## The scene as far as the pot's walk begins (the ride paid); the controls handed over.
func _at_pot(r: Run) -> WalkStep:
	return _to_walk(r, POT, 40000, [])


func test_7_3_with_or_without_the_pot_the_ride_pays_the_same_and_the_pot_is_only_a_look() -> void:
	var results: Array = []
	for play: bool in [false, true]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 3, _knight_state())
		var before: float = _meter(scene, "supervillained")
		var w: WalkStep = _at_pot(r)
		check(w != null, "the pot's walk begins")
		var pot: BandThing = null
		for e: Entity in scene.world.entities:
			if e is BandThing and (e as BandThing).kind == "pot":
				pot = e
		check(pot != null, "the cook's pot is set down")
		check_eq(_flag(scene, "vanguard"), true, "the ride has paid when the pot's walk begins")
		if play and pot != null:
			_put(r, pot.gx + 0.6, pot.gy + 0.6, 10)
			r.game.input.trigger("action")
			for k: int in 30:
				_step(r)
			check(_count_of(_said(scene), "KLANG.") >= 1, "the pot answers: KLANG.")
		var goal: SvProjection.Vec2 = SvProjection.Vec2.new(11.5, 12.5)
		_put(r, goal.x, goal.y, 5)
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _finished(r), 3000, []), "the scene finishes")
		results.append([_meter(scene, "supervillained") - before, _flag(scene, "vanguard"), _count((scene.state["book"] as Dictionary)["values"], "Physical courage"),
			_count(_remembered(scene), WIND_MEMORY)])
		_end(r)
	check_eq(results[0], results[1], "the same reward on both routes")
	check_eq(results[0], [15.0, true, 1, 1], "+15, the vanguard, Physical courage once, the wind's line once")


func test_the_new_cards_and_notices_of_the_three_scenes_fit_the_view_upright_and_sideways() -> void:
	var cards: Array = [
		["NIKETAS CHONIATES", "THE CITY'S HISTORIAN"],
		["HOLD THE BANNER", "STAND BY IT. SHIELD UP UNTIL THE TOWERS ARE OURS."],
		["THE LAND CAMP", "ALEXIOS III HAS RIDDEN OUT."],
		["BAGNASKIZ", "ALEXIOS III, THE PRINCE'S UNCLE"],
		["THE EMPEROR TURNS BACK", "NOBODY STRIKES A BLOW."],
	]
	var notices: Array[String] = [PARAPET, DOGE_ORDER, "FLANDERS TURNS BACK. HIS HORSES STREAM PAST.", "THE COOKS COME TOO, WITH POTS AND PESTLES.",
		"ONE BOOK SAYS AT A WALK. ANOTHER, AT FULL SPEED. THE DREAM RIDES BOTH.", "THE GREAT CANAL LIES BETWEEN THEM.", "FLANDERS SPURS AFTER THEM.",
		"FLANDERS RIDES BESIDE THEM.", BENDS]
	var r: Run = _begin()
	for v: Array in VIEWS:
		for c: Array in cards:
			var layer: CardLayer = CardLayer.new()
			layer.layout(float(v[0]), float(v[1]))
			layer.show_card(str(c[0]), str(c[1]))
			var label: String = "%dx%d %s" % [int(v[0]), int(v[1]), str(c[0])]
			var top: float = layer.big.position.y - layer.big.text_height / 2.0
			check(top >= 0.0, "%s: not over the top (%.0f)" % [label, top])
			var bottom: float = layer.small.position.y + layer.small.text_height
			check(bottom < float(v[1]), "%s: inside the view (%.0f of %.0f)" % [label, bottom, float(v[1])])
			check(bottom < layer.tap.position.y, "%s: above the TAP line (%.0f < %.0f)" % [label, bottom, layer.tap.position.y])
			layer.root.free()
	_end(r)
	for v: Array in VIEWS:
		for text: String in notices:
			var q: Run = _begin()
			var scene: LogScene = _scene(q, 3, {}, float(v[0]), float(v[1]))
			scene.notice(text, Config.C.yellow)
			for k: int in 3:
				_step(q)
			var tall: float = scene.notices_bottom
			if float(v[0]) < float(v[1]):
				check(tall < float(v[1]) * 0.5, "%dx%d: %s keeps the upper half (%.0f px)" % [int(v[0]), int(v[1]), text, tall])
			_end(q)


## The framing and movement of 7.3's halt, for prompt 12 (8.3's mirror): printed as `CUE ...` with SV_CUES=1 in the environment.
func test_the_framing_of_the_halt_is_measured_for_prompt_12() -> void:
	if OS.get_environment("SV_CUES") == "":
		return
	var views: Array = [[216.0, 400.0], [270.0, 480.0], [430.0, 200.0], [341.0, 211.0], [642.0, 270.0]]
	for v: Array in views:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 3, _knight_state(), float(v[0]), float(v[1]))
		check(_drive(r, func() -> bool: return _label(scene) == "NERVE - HALT", 30000, []), "he rides up to the halt")
		var halt_at: int = r.steps
		var was: Array = _line_at(scene)
		var sb: Actor = scene.actor("sbrim")
		var view: Depth.Rect = scene.world.camera.view_rect()
		var p: Zampano = scene.player
		var shown: Array[String] = []
		for n: String in LINE:
			var a: Actor = scene.actor(n)
			if _in_view(scene, a.gx, a.gy):
				shown.append(n)
		print("CUE view %dx%d: camera rect (%.0f, %.0f, %.0f, %.0f); at the halt player (%.2f, %.2f), Pierre (%.2f, %.2f), %.2f tiles apart; the line in view: %s" % [
			int(v[0]), int(v[1]), view.x, view.y, view.w, view.h, p.gx, p.gy, sb.gx, sb.gy, JsMath.hypot(p.gx - sb.gx, p.gy - sb.gy), ", ".join(shown)])
		if int(v[0]) == 216:
			for n: String in LINE:
				var a: Actor = scene.actor(n)
				var s0: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
				print("CUE line %s: (%.1f, %.1f) %.1f tiles from the player, screen (%.0f, %.0f)" % [n, a.gx, a.gy, JsMath.hypot(a.gx - p.gx, a.gy - p.gy), s0.x, s0.y])
			var next_mark: float = 0.0
			for k: int in 600:
				_step(r)
				var t: float = (r.steps - halt_at) * DT
				if t >= next_mark:
					next_mark += 0.5
					var e: Actor = scene.actor("emperor")
					print("CUE t=%.2f s: line moved %.2f tiles, emperor (%.2f, %.2f) facing (%.2f, %.2f), nerve %.2f, step %s" % [t, _line_moved(scene, was), e.gx, e.gy, e.facing.x, e.facing.y, _nerve(scene), str(_kind_text(_inner(scene)))])
				if _has_shown(scene, TURNS_CARD):
					print("CUE t=%.2f s: the card THE EMPEROR TURNS BACK is up" % t)
					break
		_end(r)

# ------------------------------------------------------------------ the split


## One whole run of each of the three scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## mini-games' seconds, the seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and
## their words, the Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. Run only with SV_SPLIT=1 in the
## environment (SV_ONLY=n for one scene; SV_KNIGHT=1 for the campaign as level 7 has it, armed).
func test_the_split_of_each_scenes_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var only: String = OS.get_environment("SV_ONLY")
	for n: int in [1, 2, 3]:
		if only != "" and only != str(n):
			continue
		var r: Run = _begin()
		var scene: LogScene = _scene(r, n, _knight_state() if OS.get_environment("SV_KNIGHT") != "" else {})
		var done: bool = _drive(r, func() -> bool: return _finished(r), 60000, [0, 0])
		check(done, "7.%d finishes" % n)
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
		print("SPLIT 7.%d: walk %.1f s, games %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d | notices %d, popups %d" % [
			n, r.active * DT, r.played * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene), scene.noticed.size(), scene.said.size()])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 7.%d: %s" % [n, " | ".join(parts)])
		_end(r)
