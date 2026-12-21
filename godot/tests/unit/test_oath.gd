extends TestCase
## Godot-only (SV-Bowl prompt 10, the breach and the oath): scenes 7.7 and 7.8 as the player plays them, the real scripts on real stages
## with scripted input (the model is test_courtyard.gd: the stick through `input.override`, presses through `input.trigger`, the
## autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log quotes;
## the checks do not depend on them. SV_SPLIT=1 runs ONLY the autopilot's split measurement (every other test returns at once) (SV_KNIGHT=1: armed, SV_ONLY=n one scene).
const SCRATCH: String = "user://test-storage/oath/"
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
	## Who said each line (its words -> the speaker's key), as the dialogue box was shown.
	var speakers: Dictionary = {}


## Whether this test is left out: the split runs only the measurements (SV_SPLIT=1); SV_TEST=<part of a name> runs only the tests whose
## name holds it (the mutation checks run the one test that must catch each mutation).
func _skip() -> bool:
	if OS.get_environment("SV_SPLIT") != "":
		return true
	var only: String = OS.get_environment("SV_TEST")
	return only != "" and not str(get_stack()[1]["function"]).contains(only)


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


## Scene 7.`n` (4 to 6), made and entered (the campaign as `state`, or a new one); the autopilot attached.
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
			if cur is DialogueSteps.SayStep:
				r.speakers[str(cur.get("_text"))] = str(cur.get("_speaker"))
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




func _push(r: Run, x: float, y: float, run: bool) -> void:
	var p: Zampano = r.scene.player
	var dx: float = x - p.gx
	var dy: float = y - p.gy
	var sx: float = dx - dy
	var sy: float = (dx + dy) * 0.5
	var length: float = JsMath.hypot(sx, sy)
	if length < 0.05:
		r.game.input.override = SvInput.Override.new(0.0, 0.0)
		return
	var mag: float = 1.0 if run else 0.6
	r.game.input.override = SvInput.Override.new(sx / length * mag, sy / length * mag, run)


## Pushes toward (x, y) until within `near` or `limit` steps; whether it got there.
func _run_to(r: Run, x: float, y: float, run: bool, limit: int = 900, near: float = 0.6) -> bool:
	for k: int in limit:
		var p: Zampano = r.scene.player
		if JsMath.hypot(x - p.gx, y - p.gy) < near:
			_stand(r)
			return true
		_push(r, x, y, run)
		_step(r)
	_stand(r)
	return false


## Taps through whatever card or line is up (a person's thumb) until the walk is the current step, or the steps run out.
func _tap_to_walk(r: Run, limit: int = 900) -> bool:
	for k: int in limit:
		if _walk(r.scene) != null:
			return true
		if k % 12 == 6:
			r.game.input.push_tap(100.0, 100.0)
		_step(r)
	return _walk(r.scene) != null


func _sight_spots(scene: StoryScene) -> Array[SvProjection.Vec2]:
	return [scene.marker("8"), scene.marker("1"), scene.marker("5"), Ch7.CITY_SPOTS["courtyard"]]


func _remembered_texts(scene: StoryScene) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in _remembered(scene):
		out.append(str(v))
	return out



## A campaign for 7.7 and 7.8: `comrade` (the half loaf shared in 6.1: `comradeship`), `armed` (the knight's abilities as level 7 has them).
func _state(comrade: bool = false, armed: bool = false) -> Dictionary:
	var state: Dictionary = _knight_state() if armed else CampaignRules.new_campaign()
	if comrade:
		(state["flags"] as Dictionary)["comradeship"] = true
	return state


## Scene 7.`n` with the autopilot of `ending` ("knight": calls in the lull; "alpha": stands silent).
func _scene_as(r: Run, n: int, state: Dictionary, ending: String = "knight") -> LogScene:
	var scene: LogScene = _scene(r, n, state)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, ending, 1.0))
	scene.pilot = r.pilot_on
	return scene


# ------------------------------------------------------------------ the words of both scenes

const OATH_WORDS: String = "BRING IN EVERYTHING YOU TAKE, AND DECLARE IT. NO HAND ON A WOMAN, A PRIEST OR A NUN. SWEAR ON THE SAINTS."
const JACK_SWEARS: String = "SO HELP ME GOD. (FINGERS CROSSED.)"
const FRIDAY: String = "FRIDAY FAILS / \"WOOF! WOOF!\" FROM THE WALLS. HE HAS HEARD THAT BEFORE. SUNDAY: THE BISHOPS ABSOLVE THEM."
const MONDAY: String = "MONDAY, 12 APRIL 1204 / THE SHIPS GO IN SIDE BY SIDE."
const EMPEROR: String = "GO THITHER! COME HITHER! YOU, LITTLE DOG, AT THE ROPES: SIT."
const TOWER: String = "THE TOWER IS TAKEN / THEY CUT THE SHIP ADRIFT."
const BELOW: String = "BELOW THE WALL / PIERRE'S MEN CUT A HOLE IN THE GATE. NOBODY GOES IN."
const I_DARE: String = "I DARE. ON HANDS AND FEET."
const HAD_HIS_FOOT: String = "I HAD HIS FOOT. I HAD IT."
const VOICE_CALL: String = "BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE."
const RATTLE_ONLY: String = "ONLY THE RATTLE OF MAIL."
const INSIDE: String = "INSIDE / ALEAUME WAITS. THE GATE BREAKS OPEN."
const SLEEVE: String = "HALF THE WALL IS IN MY SLEEVE."
const FOLLOW_VOICE: String = "FOLLOW HIS VOICE IN."
const FOLLOW_RATTLE: String = "FOLLOW THE RATTLE OF HIS MAIL."
const SLEEVE_OBJ: String = "LOOK AT ALEAUME'S SLEEVE OR GO TO THE GATE."
const THAT_NIGHT: String = "THAT NIGHT / MOURTZOUPHLOS FLEES THE CITY"
const HOLE_MEMORY: String = "THERE WAS A HOLE, AND MY BROTHER WAS IN IT. HE IS NOT MY BROTHER."
const CLOTH_NOTICE: String = "EVERYTHING BROUGHT IN: LIKE THE BOLT OF CLOTH AT ZARA"

const CITY_FALLS: String = "THE CITY FALLS / CLARI WRITES \"NO HARM WAS DONE TO POOR OR RICH.\""
const LOOK_OBJ: String = "LOOK AT THE CHURCH AND THE HIPPODROME."
const TURN_PAGE: String = "TURN THE PAGE / NIKETAS WRITES: THE GREAT ALTAR BROKEN UP. NO ONE WITHOUT A SHARE IN THE GRIEF."
const HOUSEHOLD: String = "NIKETAS'S HOUSEHOLD FLEES WITH THE LAMP. JACK, ONE OF OUR KNIGHTS, DRAGS A GIRL FROM THE GROUP."
const CALL_OBJ: String = "CALL THEM TO THEIR OATH IN A LULL OR STAND SILENT."
const YOUR_CALL: String = "NO HAND ON A WOMAN! YOU SWORE!"
const NIKETAS_CALL: String = "YOU SWORE AN OATH! LET HER GO!"
const PILGRIM_HEARD_HIM: String = "HE IS RIGHT. WE SWORE. LET HER GO, JACK."
const PILGRIM_HEARD_GREEK: String = "THE GREEK IS RIGHT. WE SWORE. LET HER GO, JACK."
const JACK_GIVES_WAY: String = "ALL RIGHT! ALL RIGHT! I WAS ONLY... CARRYING HER. FOR SAFETY."
const HEARD_EVERY_WORD: String = "ZAMPANO HEARD EVERY WORD NIKETAS SAID."
const NIKETAS_WRITES: String = "SHE IS BACK. OUR HOUSE IS GONE. THE WEST DID THIS TO FELLOW CHRISTIANS. I WILL WRITE DOWN WHO MADE THEM LISTEN."
const DOORWAY_MEMORY: String = "THERE WAS A DOORWAY, AND IT WAS SOMEBODY ELSE'S."
const OWN_WORDS_MEMORY: String = "NO HAND ON A WOMAN! YOU SWORE! (IN HIS OWN WORDS)"
const NIKETAS_MEMORY: String = "\"YOU SWORE AN OATH! LET HER GO!\" (NIKETAS, OVERHEARD)"
const DROWNED: String = "NOBODY HEARS HIM OVER THE LOOTING. WAIT FOR A LULL"
const POOR: String = "IT TAKES ALL HE HAS LEFT"


## The beats of a scene, with its mini-games as "MiniGame".
func _run_scene(r: Run, scene: LogScene, picks: Array = [0, 0]) -> void:
	check(_drive(r, func() -> bool: return _finished(r), 60000, picks), "7.x finishes")


## Drives to the 7.8's lull walk and hands the controls over.
func _to_call(r: Run, state: Dictionary, ending: String = "knight") -> WalkStep:
	_street_scene(r, state, ending)
	return _to_walk(r, CALL_OBJ, 3000, [])


## 7.8's street alone: the real script from the household's flight on (its flag, its stage, the staging step and everything after it),
## without the look and the page turn (the whole scene is played by the run in order, the bare street, the 8.2 retelling and the split).
func _street_scene(r: Run, state: Dictionary, ending: String = "knight") -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[6]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[7]
	check_eq(sub.id, "7.8", "the sub-level")
	var all: Array[Step] = sub.script_fn.call()
	var from: int = -1
	for k: int in all.size():
		if all[k] is DialogueSteps.SayStep and str(all[k].get("_text")) == HOUSEHOLD:
			from = k
	check(from > 1, "the household's line is in the script")
	var picked: Array[Step] = [all[0], all[1]]
	for k: int in range(from - 1, all.size()):
		picked.append(all[k])
	var mine: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(sub.id, sub.title, sub.happens, sub.source,
		func() -> Array[Step]: return picked)
	r.scene = LogScene.new(r.game, state if not state.is_empty() else CampaignRules.new_campaign(), chapter, mine, Hooks.new())
	r.scene.resize(216.0, 400.0)
	r.scene.enter()
	r.game.input.override = SvInput.Override.new(0.0, 0.0)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, ending, 1.0))
	r.scene.pilot = r.pilot_on
	return r.scene


## Steps until the walk's `data["lull"]` is `want` (a lull, or the noise), at most `limit`.
func _until_lull(r: Run, want: bool, limit: int = 1200) -> bool:
	for k: int in limit:
		var w: WalkStep = _walk(r.scene)
		if w == null:
			return false
		if bool(w.w.data.get("lull", false)) == want:
			return true
		_step(r)
	return false


func _oath_now(scene: StoryScene) -> Variant:
	return _flag(scene, "oath")


# ------------------------------------------------------------------ 7.7

func test_7_7_the_run_in_order_the_oath_in_one_speech_jack_crosses_his_fingers_and_the_cut_cards_are_gone() -> void:
	if _skip():
		return
	for comrade: bool in [true, false]:
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, 7, _state(comrade))
		_run_scene(r, scene)
		var beats: Array[String] = _beats(scene)
		var label: String = "comrade" if comrade else "no half loaf"
		var guide: String = FOLLOW_VOICE if comrade else FOLLOW_RATTLE
		var lead: String = VOICE_CALL if comrade else RATTLE_ONLY
		check(_in_order(beats, [OATH_WORDS, "SWEAR.", JACK_SWEARS, FRIDAY, MONDAY, EMPEROR, "MiniGame", TOWER, BELOW, I_DARE, "MiniGame",
			HAD_HIS_FOOT, lead, guide, INSIDE, SLEEVE, SLEEVE_OBJ, THAT_NIGHT, HOLE_MEMORY] as Array[String]), "%s: in order: %s" % [label, str(beats)])
		for gone: String in ["SUNDAY /", "SOISSONS", "FROM INSIDE THE WALL", "HE IS CROSSING HIS FINGERS", "THE FRIDAY ASSAULT FAILS", "WITHIN THE WALL",
				"HIS TRUMPETS SOUNDING", "HE IS GONE INTO THE DARK"]:
			check(not _has_shown(scene, gone), "%s: gone: %s" % [label, gone])
		check_eq(_flag(scene, "sworn"), true, "%s: sworn" % label)
		check_eq(_flag(scene, "followed"), true, "%s: followed" % label)
		check_eq(_count_of(_remembered_texts(scene), HOLE_MEMORY), 1, "%s: the hole remembered once" % label)
		check_eq(r.speakers.get(OATH_WORDS), "bishop", "%s: the bishop swears them" % label)
		check_eq(r.speakers.get(JACK_SWEARS), "jack", "%s: Jack crosses his fingers" % label)
		check_eq(r.speakers.get(EMPEROR), "emperor", "%s: the emperor on his hillock" % label)
		check_eq(r.speakers.get(lead), "confusione" if comrade else "voice", "%s: the guide's own voice" % label)
		# The foot is lost by design for Sentiment; both paths grant Comradeship; the mail rings are never forced.
		var sentiment6: bool = false
		var comradeship: bool = false
		for fx: Dictionary in scene.applied:
			if fx.has("sentiment") and is_equal_approx(float(fx["sentiment"]), 6.0):
				sentiment6 = true
			if fx.get("value") == "Comradeship" and is_equal_approx(float(fx.get("supervillained", 0.0)), 10.0):
				comradeship = true
		check(sentiment6, "%s: the lost foot costs +6 Sentiment" % label)
		check(comradeship, "%s: Comradeship +10 Supervillained on either path" % label)
		check_eq(_count(scene.said, "CHIK-A-CHIK."), 0, "%s: the mail rings are never forced (the autopilot walks to the gate)" % label)
		_end(r)


func test_7_7_the_oath_holds_every_term_the_later_scenes_hold_him_to() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _scene_as(r, 7, _state(false))
	_drive(r, func() -> bool: return _has_shown(scene, JACK_SWEARS), 3000, [0])
	for term: String in ["BRING IN EVERYTHING YOU TAKE", "DECLARE IT", "NO HAND ON A WOMAN", "A PRIEST OR A NUN", "SWEAR ON THE SAINTS"]:
		check(OATH_WORDS.contains(term), "the oath says %s" % term)
	# 7.8's call and its pilgrims quote the oath's own words; 7.9's sworn pile says the other term.
	check(OATH_WORDS.contains(YOUR_CALL.split("!")[0]), "7.8's call is the oath's words")
	check(Ch7.script_7_9.call().size() > 0, "7.9 builds")
	check_eq(_flag(scene, "sworn"), true, "sworn")
	check_near(_meter(scene, "grace"), float(CampaignRules.new_campaign()["meters"]["grace"]) + 5.0, "+5 Grace")
	_end(r)


func test_7_7_the_cloth_reminder_comes_only_with_the_cloth_route_and_once() -> void:
	if _skip():
		return
	for cloth: bool in [true, false]:
		var r: Run = _begin()
		var state: Dictionary = _state(false)
		(state["flags"] as Dictionary)["clothRoute"] = cloth
		var scene: LogScene = _scene_as(r, 7, state)
		_drive(r, func() -> bool: return _has_shown(scene, FRIDAY), 4000, [0])
		for k: int in 90:
			_step(r)
		check_eq(_count_of(_noticed(scene), CLOTH_NOTICE), 1 if cloth else 0, "cloth route %s: the reminder" % str(cloth))
		_end(r)


func test_7_7_the_two_guides_the_voice_only_with_the_shared_bread_and_the_rattle_hides_the_goal_and_neither_has_a_treat() -> void:
	if _skip():
		return
	for comrade: bool in [true, false]:
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, 7, _state(comrade))
		var guide: String = FOLLOW_VOICE if comrade else FOLLOW_RATTLE
		var w: WalkStep = _to_walk(r, guide, 20000, [0])
		check(w != null, "the guide's walk begins")
		var label: String = "voice" if comrade else "rattle"
		check_eq(bool((w._def["goal"] as Dictionary).get("hidden", false)), not comrade, "%s: the goal %s" % [label, "shown" if comrade else "hidden"])
		var forage: Forage = Forage.peek(scene)
		check(forage == null or forage._treats.is_empty(), "%s: no Treat on the stage (no trail to a hidden path)" % label)
		check_eq(_count_of(_shown(scene), VOICE_CALL), 1 if comrade else 0, "%s: the half loaf line only on the voice route" % label)
		check_eq(_count_of(_shown(scene), RATTLE_ONLY), 0 if comrade else 1, "%s: the rattle line only on the rattle route" % label)
		# Hold still: the rattle sounds from where he is (hidden path), the voice route has no rattle popups.
		for k: int in 200:
			_step(r)
		var rattles: int = _count(scene.said, "...RATTLE...")
		check(rattles > 0 if not comrade else rattles == 0, "%s: rattle popups %d" % [label, rattles])
		scene.pilot = r.pilot_on
		var gate: WalkStep = _to_walk(r, SLEEVE_OBJ, 20000, [0])
		check(gate != null, "%s: the last walk begins" % label)
		forage = Forage.peek(scene)
		check(forage == null or forage._treats.is_empty(), "%s: none on the last walk either" % label)
		check_eq(_eaten(scene), 0, "%s: no Treat eaten on the way" % label)
		_end(r)


func test_7_7_the_mail_rings_play_once_by_a_deliberate_press_beside_aleaume() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _scene_as(r, 7, _state(true))
	var w: WalkStep = _to_walk(r, SLEEVE_OBJ, 30000, [0])
	check(w != null, "the last walk begins")
	scene.pilot = null
	var c: Actor = scene.actor("conf")
	for k: int in 240:
		_step(r)
	_put(r, c.gx + 0.8, c.gy + 0.4)
	r.game.input.trigger("action")
	for k: int in 30:
		_step(r)
	check_eq(_count(scene.said, "CHIK-A-CHIK."), 1, "the rings play once beside him")
	check(_walk(scene) != null, "and the walk goes on to the gate")
	_end(r)


# ------------------------------------------------------------------ 7.8

func test_7_8_the_run_in_order_two_accounts_across_the_page_jack_named_before_the_call_and_no_modal_line_in_the_window() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _scene_as(r, 8, _state(), "knight")
	_run_scene(r, scene)
	var beats: Array[String] = _beats(scene)
	check(_in_order(beats, [CITY_FALLS, LOOK_OBJ, TURN_PAGE, HOUSEHOLD, CALL_OBJ, PILGRIM_HEARD_HIM, JACK_GIVES_WAY, NIKETAS_WRITES, DOORWAY_MEMORY] as Array[String]),
		"in order: %s" % str(beats))
	# Clari's claim and Niketas's account are on opposite sides of the page turn, each under its own writer's name.
	var clari: int = beats.find(CITY_FALLS)
	var page: int = beats.find(TURN_PAGE)
	check(clari >= 0 and page > clari + 1, "the look lies between the two accounts")
	check(CITY_FALLS.contains("CLARI") and not CITY_FALLS.contains("NIKETAS"), "Clari's side names only Clari")
	check(TURN_PAGE.contains("NIKETAS WRITES") and not TURN_PAGE.contains("CLARI"), "Niketas's side names only Niketas")
	# Jack is named as one of ours before the call is playable, and wears the knight's arms of the breach.
	check(beats.find(HOUSEHOLD) >= 0 and beats.find(HOUSEHOLD) < beats.find(CALL_OBJ), "Jack is named before the call")
	check(HOUSEHOLD.contains("JACK, ONE OF OUR KNIGHTS"), "as one of our knights")
	# Nothing is said between the household line and the call's walk, and no pickup lies in the window.
	check_eq(beats.find(CALL_OBJ) - beats.find(HOUSEHOLD), 1, "the call's walk follows the household line at once")
	for gone: String in ["FILL THE WONDERS BOOK", "THE CITY IS TAKEN", "THE SAME STREETS", "ZAMPANO SAID NOTHING", "(THE PILGRIMS)", "WHO SPOKE, AND WHO DID NOT"]:
		check(not _has_shown(scene, gone), "gone: %s" % gone)
	_end(r)


func test_7_8_jack_is_in_our_ranks_in_both_scenes_and_the_pilgrims_answer_in_their_own_voice() -> void:
	if _skip():
		return
	var q: Run = _begin()
	var w: WalkStep = _to_call(q, _state())
	check(w != null, "the call's walk begins")
	var jack: Actor = q.scene.actor("jack")
	check_eq(jack.who, "jackKnight", "Jack is in the knight's arms of the breach")
	var family: Actor = q.scene.actor("family")
	check_eq(family.who, "householdWoman", "the woman of the courtyard stands with her people")
	check_eq(q.scene.actor("girl").who, "householdWoman", "the girl Jack drags")
	check_eq(q.scene.actor("p1").who, "pilgrim", "the pilgrim he calls to")
	check(q.scene.actors.has("niketas") and q.scene.actors.has("venetian"), "Niketas at his doorway and the Venetian friend")
	_end(q)


func test_7_8_the_street_is_bare_ground_for_the_decision_and_the_look_keeps_its_treats() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _scene_as(r, 8, _state())
	var look: WalkStep = _to_walk(r, LOOK_OBJ, 4000, [])
	check(look != null, "the look begins")
	var forage: Forage = Forage.peek(scene)
	check(forage != null and forage._treats.size() > 40, "the look lies in Treats as it did (%d)" % (forage._treats.size() if forage != null else -1))
	# A player who did not take the line past the crossroads leaves its Treats lying: plant some round where he will stand, at and past the
	# clearing's edge (the autopilot eats the ones the generator laid there on its way).
	var stand: SvProjection.Vec2 = Ch7.OATH_STREET["stand"]
	var planted_near: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(stand.x - 2.5, stand.y + 0.5), SvProjection.Vec2.new(stand.x + 5.5, stand.y - 3.5),
		SvProjection.Vec2.new(stand.x - 11.0, stand.y + 8.0)]
	for q: SvProjection.Vec2 in planted_near:
		forage._add_treat(q.x, q.y, 0.0)
	check(_treat_at(forage, planted_near[0]) and _treat_at(forage, planted_near[2]), "the planted Treats lie before the page")
	scene.pilot = r.pilot_on
	var call: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(call != null, "the call's walk begins")
	forage = Forage.peek(scene)
	var near: int = 0
	for t: Items.Treat in forage._treats:
		if JsMath.hypot(t.gx - stand.x, t.gy - stand.y) < Ch7.OATH_BARE:
			near += 1
	check_eq(near, 0, "no Treat within %s tiles of where he stands to call" % str(Ch7.OATH_BARE))
	check(forage._treats.size() > 40, "the city's other Treats are left alone (%d)" % forage._treats.size())
	check(forage._raider == null, "no bully comes for a Treat in the window")
	var eaten: int = _eaten(scene)
	for k: int in 1200:
		_stand(r)
		_step(r)
		if _flag(scene, "oath") != "undecided":
			break
	check_eq(_eaten(scene), eaten, "nothing eaten while he waits")
	_end(r)


func test_7_8_the_clock_starts_with_real_control_not_during_the_household_line() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _street_scene(r, _state())
	_drive(r, func() -> bool:
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.SayStep and str(cur.get("_text")) == HOUSEHOLD, 30000, [])
	r.scene.pilot = null
	_stand(r)
	check(_walk(scene) == null, "the household line is up and no walk runs")
	for k: int in 240:
		_step(r)
	check(_walk(scene) == null, "four seconds of the line are not four seconds of the clock")
	# Tap it away; the walk begins and its clock counts from there.
	check(_tap_to_walk(r, 400), "the walk begins after the tap")
	var w: WalkStep = _walk(scene)
	check(w.w.time <= 2.0 * DT + 1e-9, "the clock was %.4f s at the first step of control" % w.w.time)
	# Control is live: the stick moves him on the next steps.
	var x0: float = scene.player.gx
	var y0: float = scene.player.gy
	r.game.input.override = SvInput.Override.new(0.0, -0.8)
	for k: int in 12:
		_step(r)
	check(JsMath.hypot(scene.player.gx - x0, scene.player.gy - y0) > 0.05, "the stick moves him at once")
	_stand(r)
	_end(r)


func test_7_8_a_call_in_a_lull_is_heard_and_he_is_credited_once() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var state: Dictionary = _state()
	var scene: LogScene = _street_scene(r, state)
	var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(w != null, "the walk begins")
	var sentiment: float = _meter(scene, "sentiment")
	var sup: float = _meter(scene, "supervillained")
	var grace: float = _meter(scene, "grace")
	var standing: float = _meter(scene, "standing")
	check(_until_lull(r, true), "a lull comes")
	r.game.input.trigger("action")
	_step(r)
	check_eq(_oath_now(scene), "enforced", "the oath is enforced")
	check_near(_meter(scene, "sentiment"), sentiment - float(Config.STORY.COST.OATH_BARK), "the bark costs Sentiment")
	check_near(_meter(scene, "supervillained"), minf(99.0, sup + 15.0), "+15 Supervillained")
	check_near(_meter(scene, "grace"), grace + 5.0, "+5 Grace")
	check_near(_meter(scene, "standing"), standing - 6.0, "-6 Standing")
	check_eq(_count_of(_remembered_texts(scene), OWN_WORDS_MEMORY), 1, "his own words, remembered once")
	check_eq(_count_of(_remembered_texts(scene), NIKETAS_MEMORY), 0, "Niketas's not")
	check_eq(_count(scene.said, YOUR_CALL), 1, "he called once")
	check_eq(_count(scene.said, NIKETAS_CALL), 0, "Niketas never calls")
	# A second press in the same lull does nothing more.
	r.game.input.trigger("action")
	_step(r)
	check_near(_meter(scene, "supervillained"), minf(99.0, sup + 15.0), "no second +15")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 20000, []), "the scene ends")
	var beats: Array[String] = _beats(scene)
	check(_in_order(beats, [PILGRIM_HEARD_HIM, JACK_GIVES_WAY, NIKETAS_WRITES, DOORWAY_MEMORY] as Array[String]), "the pilgrims, Jack, Niketas: %s" % str(beats))
	check(not _has_shown(scene, HEARD_EVERY_WORD) and not _has_shown(scene, PILGRIM_HEARD_GREEK), "none of the other branch's lines")
	check_eq(_count_of(_remembered_texts(scene), DOORWAY_MEMORY), 1, "the doorway line remembered once")
	check_eq(r.speakers.get(PILGRIM_HEARD_HIM), "pilgrim", "a pilgrim answers him")
	check_eq(r.speakers.get(JACK_GIVES_WAY), "jack", "Jack gives way")
	check_eq(r.speakers.get(NIKETAS_WRITES), "niketas", "Niketas writes")
	check_eq(r.speakers.get(HOUSEHOLD), "voice", "the household line is a voice, naming Jack")
	check_eq(CampaignRules.ending(scene.state), "knight", "THE KNIGHT")
	check_eq(_remembered_texts(scene).size(), 2, "only his own words and the doorway line are stored: %s" % str(_remembered_texts(scene)))
	_end(r)


func test_7_8_the_girl_is_back_with_her_family_and_jack_runs_on_either_branch() -> void:
	if _skip():
		return
	for call: bool in [true, false]:
		var r: Run = _begin()
		var scene: LogScene = _street_scene(r, _state(), "knight" if call else "alpha")
		var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
		check(w != null, "the walk begins")
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _finished(r), 30000, []), "the scene ends")
		var girl: Actor = scene.actor("girl")
		var home: SvProjection.Vec2 = Ch7.OATH_STREET["girlBack"]
		check(JsMath.hypot(girl.gx - home.x, girl.gy - home.y) < 1.5, "%s: the girl is back with her family" % ("called" if call else "silent"))
		var jack: Actor = scene.actor("jack")
		var start: SvProjection.Vec2 = Ch7.OATH_STREET["jack"]
		check(JsMath.hypot(jack.gx - start.x, jack.gy - start.y) > 1.0 or str(jack.behavior.get("kind")) == "flee", "%s: Jack has fled" % ("called" if call else "silent"))
		check_eq(CampaignRules.ending(scene.state), "knight" if call else "alpha", "the ending")
		_end(r)


func test_7_8_noisy_attempts_only_are_unheard_niketas_calls_at_the_clock_and_the_scene_never_says_he_made_no_attempt() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _street_scene(r, _state(), "alpha")
	var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(w != null, "the walk begins")
	var sentiment: float = _meter(scene, "sentiment")
	var attempts: int = 0
	var called_at: float = -1.0
	for k: int in 2400:
		# Presses only while the street is loud.
		if _flag(scene, "oath") != "undecided":
			break
		var live: WalkStep = _walk(scene)
		if live != null and not bool(live.w.data.get("lull", false)) and k % 20 == 0 and attempts < 6:
			r.game.input.trigger("action")
			attempts += 1
		_step(r)
		if _flag(scene, "oath") != "undecided" and called_at < 0.0:
			called_at = w.w.time
	check(attempts >= 3, "he tried %d times in the noise" % attempts)
	check_eq(_flag(scene, "oath"), "silent", "unheard: silent")
	check(called_at > 16.0 and called_at <= 16.0 + 2.0 * DT, "Niketas calls past 16 s, at the clock (%.4f)" % called_at)
	check_eq(_count_of(_noticed(scene), DROWNED), attempts, "each unheard try says it was drowned")
	check_near(_meter(scene, "sentiment"), sentiment, "a drowned call costs nothing")
	check_eq(_count(scene.said, NIKETAS_CALL), 1, "Niketas calls once")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 20000, []), "the scene ends")
	check_eq(_count_of(_remembered_texts(scene), NIKETAS_MEMORY), 1, "Niketas's words remembered once")
	check_eq(_count_of(_remembered_texts(scene), OWN_WORDS_MEMORY), 0, "not credited with his own")
	check_eq(_remembered_texts(scene).size(), 2, "only Niketas's words and the doorway line: %s" % str(_remembered_texts(scene)))
	var beats: Array[String] = _beats(scene)
	check(_in_order(beats, [PILGRIM_HEARD_GREEK, HEARD_EVERY_WORD, NIKETAS_WRITES, DOORWAY_MEMORY] as Array[String]), "the pilgrims answer the Greek: %s" % str(beats))
	check(not _has_shown(scene, "SAID NOTHING"), "never says he said nothing on a path that may include an attempt")
	check_eq(r.speakers.get(PILGRIM_HEARD_GREEK), "pilgrim", "a pilgrim answers the Greek")
	# SV-Bowl prompt 12: and 8.2, told after these drowned attempts, gives the words back to Niketas, never "I SAID NOTHING".
	var after: Dictionary = (scene.state as Dictionary).duplicate(true)
	(after["completed"] as Array).append_array(["7.7", "7.8"])
	_free_scene(r.scene)
	r.scene = null
	var home: LogScene = _scene(r, 2, after, 216.0, 400.0, 8)
	check(_drive(r, func() -> bool: return _finished(r), 60000, [0, 0]), "8.2 finishes after the drowned attempts")
	var told: Array[String] = _texts(home)
	check(_in_order(told, ["\"YOU SWORE AN OATH! LET HER GO!\"", "...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS."] as Array[String]),
		"8.2 after drowned attempts: Niketas's words: %s" % str(told))
	check(not _has_shown(home, "SAID NOTHING"), "8.2 after drowned attempts: never says he said nothing")
	check(not _has_shown(home, "IN MY OWN WORDS"), "8.2 after drowned attempts: not credited with his own")
	check_eq(r.speakers.get(HEARD_EVERY_WORD), "voice", "the narrator credits the words he heard")
	check_eq(CampaignRules.ending(scene.state), "alpha", "THE WITNESS")
	_end(r)


func test_7_8_complete_silence_ends_the_same_way_as_an_unheard_call() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _street_scene(r, _state(), "alpha")
	var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(w != null, "the walk begins")
	var called_at: float = -1.0
	var raiders: int = 0
	for k: int in 2400:
		_stand(r)
		_step(r)
		# The bullies of level 7 come for a Treat 10 s into a walk (STORY.RAIDER.AFTER): none may come into the silence.
		if scene.actors.has("forage-raider") or (Forage.peek(scene) != null and Forage.peek(scene)._raider != null):
			raiders += 1
		if _flag(scene, "oath") != "undecided":
			called_at = w.w.time
			break
	check_eq(raiders, 0, "no bully comes for a Treat while he stands silent")
	check_eq(_flag(scene, "oath"), "silent", "silent")
	check(called_at > 16.0 and called_at <= 16.0 + 2.0 * DT, "past 16 s, at the clock (%.4f)" % called_at)
	check_eq(_count(scene.noticed, DROWNED), 0, "no attempt, no drowned notice")
	check_eq(_count(scene.said, NIKETAS_CALL), 1, "Niketas calls once")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 20000, []), "the scene ends")
	check_eq(_remembered_texts(scene).size(), 2, "only Niketas's words and the doorway line")
	check_eq(CampaignRules.ending(scene.state), "alpha", "THE WITNESS")
	_end(r)


func test_7_8_the_timeout_boundary_exactly_16_seconds_waits_and_a_call_in_the_last_step_wins() -> void:
	if _skip():
		return
	# At exactly 16 s nothing happens; one step past it Niketas calls.
	var r: Run = _begin()
	var scene: LogScene = _street_scene(r, _state(), "alpha")
	var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(w != null, "the walk begins")
	_stand(r)
	w.w.time = 16.0 - DT
	_step(r)
	check(w.w.time <= 16.0 + 1e-9, "the clock is at %.6f" % w.w.time)
	check_eq(_flag(scene, "oath"), "undecided", "nothing at 16 s")
	_step(r)
	check_eq(_flag(scene, "oath"), "silent", "past it Niketas calls")
	_end(r)
	# A call made in a lull one step before the clock runs out wins: the press is handled before the clock is read.
	var q: Run = _begin()
	var scene2: LogScene = _street_scene(q, _state(), "alpha")
	var w2: WalkStep = _to_walk(q, CALL_OBJ, 30000, [])
	check(w2 != null, "the second walk begins")
	_stand(q)
	check(_until_lull(q, true), "a lull comes")
	w2.w.time = 16.0 - 0.5 * DT
	q.game.input.trigger("action")
	_step(q)
	check(w2.w.time > 16.0, "the same step carries the clock past 16 (%.6f)" % w2.w.time)
	check_eq(_flag(scene2, "oath"), "enforced", "the call wins")
	check_eq(_count(scene2.said, NIKETAS_CALL), 0, "Niketas does not call")
	_end(q)


func test_7_8_a_call_with_low_sentiment_still_counts_and_never_drives_the_meter_below_nothing() -> void:
	if _skip():
		return
	for low: float in [0.0, 4.0]:
		var r: Run = _begin()
		var scene: LogScene = _street_scene(r, _state())
		var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
		check(w != null, "the walk begins")
		# The look has paid its Sentiment by now: the reserve is set at the doorway.
		(scene.state["meters"] as Dictionary)["sentiment"] = low
		check_near(_meter(scene, "sentiment"), low, "the reserve at the start")
		check(_until_lull(r, true), "a lull comes")
		r.game.input.trigger("action")
		_step(r)
		check_eq(_oath_now(scene), "enforced", "%s: the call counts" % str(low))
		check_near(_meter(scene, "sentiment"), low, "%s: the reserve is untouched" % str(low))
		check_eq(_count_of(_noticed(scene), POOR), 1, "%s: IT TAKES ALL HE HAS LEFT" % str(low))
		check_eq(_count_of(_remembered_texts(scene), OWN_WORDS_MEMORY), 1, "%s: his words" % str(low))
		_end(r)


func test_7_8_a_call_too_far_from_the_pilgrim_is_not_heard() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _street_scene(r, _state())
	var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(w != null, "the walk begins")
	var p1: Actor = scene.actor("p1")
	_put(r, p1.gx + 9.0, p1.gy + 9.0)
	check(_until_lull(r, true), "a lull comes")
	r.game.input.trigger("action")
	_step(r)
	check_eq(_oath_now(scene), "undecided", "too far: nothing heard")
	check_eq(_count_of(_noticed(scene), "TOO FAR: NOBODY HEARS HIM"), 1, "the notice")
	_end(r)


## Neither a toll result nor the Treats eaten select the ending: only the oath does.
func test_the_ending_follows_the_oath_alone_whatever_the_tolls_and_the_treats() -> void:
	if _skip():
		return
	for oath: String in ["enforced", "silent", "undecided"]:
		for noise: Array in [[0.0, {}], [250.0, {"tollsLost": 9.0, "tollTaken": true, "coins": 0.0}], [3.0, {"tollsLost": 0.0, "tollTaken": false, "coins": 40.0}]]:
			var state: Dictionary = CampaignRules.new_campaign()
			(state["belly"] as Dictionary)["treats"] = noise[0]
			for k: String in (noise[1] as Dictionary):
				(state["flags"] as Dictionary)[k] = (noise[1] as Dictionary)[k]
			(state["flags"] as Dictionary)["oath"] = oath
			check_eq(CampaignRules.ending(state), "knight" if oath == "enforced" else "alpha", "%s with %s" % [oath, str(noise)])
	# And the scene's own script never reads the belly or a toll: the same call with 0 and 400 Treats eaten ends the same.
	for eaten: float in [0.0, 400.0]:
		var r: Run = _begin()
		var state: Dictionary = _state()
		(state["belly"] as Dictionary)["treats"] = eaten
		var scene: LogScene = _street_scene(r, state, "alpha")
		_run_scene(r, scene)
		check_eq(CampaignRules.ending(scene.state), "alpha", "silent with %s eaten" % str(eaten))
		_end(r)


# ------------------------------------------------------------------ 8.2 retells what was heard (not edited here)

func test_8_2_gives_back_the_words_that_were_heard_on_each_branch() -> void:
	if _skip():
		return
	for oath: String in ["enforced", "silent"]:
		var r: Run = _begin()
		var state: Dictionary = _state()
		(state["flags"] as Dictionary)["oath"] = oath
		(state["completed"] as Array).append_array(["7.7", "7.8"])
		var scene: LogScene = _scene(r, 2, state, 216.0, 400.0, 8)
		check(_drive(r, func() -> bool: return _finished(r), 60000, [0, 0]), "8.2 finishes (%s)" % oath)
		var said: Array[String] = _texts(scene)
		if oath == "enforced":
			check(_in_order(said, ["\"NO HAND ON A WOMAN! YOU SWORE!\"", "I SAID THAT. IN THE LULL. IN MY OWN WORDS.", "I HEARD YOU. YOU BARK IN YOUR SLEEP."] as Array[String]), "enforced: his own words: %s" % str(said))
			check(YOUR_CALL == "NO HAND ON A WOMAN! YOU SWORE!", "7.8's call is the words 8.2 quotes")
		else:
			# SV-Bowl prompt 12: the words heard are credited to the one who said them (8.2·08), never "I SAID NOTHING", which a
			# drowned attempt on this branch would make a lie.
			check(_in_order(said, ["\"YOU SWORE AN OATH! LET HER GO!\"", "...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS.",
				"THEN THAT IS THE STORY. TELL IT THAT WAY."] as Array[String]), "silent: Niketas's: %s" % str(said))
			check(not _has_shown(scene, "SAID NOTHING"), "silent: never says he said nothing")
			check(NIKETAS_CALL == "YOU SWORE AN OATH! LET HER GO!", "7.8's Niketas is the words 8.2 quotes")
		_end(r)


# ------------------------------------------------------------------ the window of the call

const NOISE: Array[String] = ["LOOT!", "THIS WAY!", "GOLD!", "WHO HAS A SACK?"]


func test_7_8_the_decision_window_holds_only_the_street_s_noise_the_call_and_niketas() -> void:
	if _skip():
		return
	for ending: String in ["alpha", "knight"]:
		var r: Run = _begin()
		var scene: LogScene = _street_scene(r, _state(), ending)
		var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
		check(w != null, "the walk begins")
		var before: int = scene.said.size()
		var lines: int = scene.ran.size()
		check(w._pickups.is_empty(), "%s: nothing to pick up in the window" % ending)
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _walk(scene) == null or _flag(scene, "oath") != "undecided", 3000, []), "%s: the window ends" % ending)
		var said: Array[String] = []
		for k: int in range(before, scene.said.size()):
			said.append(str((scene.said[k] as Array)[0]))
		for t: String in said:
			check(NOISE.has(t) or t == YOUR_CALL or t == NIKETAS_CALL, "%s: only the noise, the call and Niketas speak: %s" % [ending, t])
		check_eq(scene.ran.size() - lines <= 1, true, "%s: no modal line inside the window" % ending)
		check(Forage.peek(scene) == null or Forage.peek(scene)._raider == null, "%s: no bully in the window" % ending)
		_end(r)


func test_7_8_everyone_in_the_street_is_on_the_view_when_the_call_begins_upright_and_sideways() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _street_scene(r, _state())
	var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(w != null, "the walk begins")
	for v: Array in VIEWS:
		scene.resize(float(v[0]), float(v[1]))
		for k: int in 8:
			_step(r)
		scene.world.snap_camera()
		for name: String in ["jack", "girl", "family", "p1", "niketas", "venetian"]:
			var a: Actor = scene.actor(name)
			check(_in_view(scene, a.gx, a.gy), "%dx%d: %s is in view" % [int(v[0]), int(v[1]), name])
	_end(r)


## What the call is about shows as long as it can be made (SV-Bowl prompt 14: the houses and the big figures hid all three): Jack in front
## of the girl he drags, down the street towards Zampano, she and Zampano clear of the rest, Niketas at his gate. The silent street, 16 s.
func test_7_8_jack_the_girl_zampano_and_niketas_are_seen_from_the_call_s_first_step_to_niketas_s_words() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _street_scene(r, _state(), "alpha")
	var w: WalkStep = _to_walk(r, CALL_OBJ, 30000, [])
	check(w != null, "the walk begins")
	scene.pilot = r.pilot_on
	var girl: Actor = scene.actor("girl")
	var jack: Actor = scene.actor("jack")
	var family: Actor = scene.actor("family")
	var worst: Dictionary = {"zampano": 0.0, "jack": 0.0, "niketas": 0.0, "girl": 0.0}
	var before: float = JsMath.hypot(girl.gx - family.gx, girl.gy - family.gy)
	for k: int in 16 * 60:
		_step(r)
		if _flag(scene, "oath") != "undecided":
			break
		if k % 20 != 0:
			continue
		# Heads and bodies: a dog's 20 x 24 px, the girl's 36 x 70 (Jack at her skirt is the scene).
		worst["zampano"] = JsMath.max(worst["zampano"], _covered(scene, scene.player, 20.0, 24.0, []))
		worst["jack"] = JsMath.max(worst["jack"], _covered(scene, jack, 20.0, 24.0, []))
		worst["niketas"] = JsMath.max(worst["niketas"], _covered(scene, scene.actor("niketas"), 20.0, 30.0, []))
		worst["girl"] = JsMath.max(worst["girl"], _covered(scene, girl, 36.0, 70.0, [jack]))
	for name: String in worst:
		check(worst[name] <= 0.4, "%s is seen all along (%.2f covered at the worst)" % [name, worst[name]])
	check(JsMath.hypot(girl.gx - family.gx, girl.gy - family.gy) > before + 0.8, "she is dragged away from her people")
	check(JsMath.hypot(jack.gx - scene.player.gx, jack.gy - scene.player.gy) < 3.5, "to where Zampano stands")
	_end(r)


## The part of an entity's body (w x h px over its feet) behind whatever stands in front of it, but `ignore`.
func _covered(scene: LogScene, e: Entity, w: float, h: float, ignore: Array[Entity]) -> float:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(e.gx, e.gy)
	var rect: Depth.Rect = Depth.Rect.new(s.x - w / 2.0, s.y - h, w, h)
	var subject: Depth.Sortable = Depth.Sortable.new(e.gx, e.gy, 0.0, 9007199254740991)
	var front: Array[Depth.Rect] = []
	for o: Entity in scene.world.entities:
		if o == e or ignore.has(o) or not o.alive or not (o is Actor or o is BuildingColumn or o is PropEntity or o == scene.player):
			continue
		var box: Depth.Rect = o.screen_rect()
		if not Depth.occludes(o, box, subject, rect):
			continue
		# A big figure's sheet is about twice as wide as he is.
		front.append(Depth.Rect.new(box.x + box.w / 4.0, box.y, box.w / 2.0, box.h) if o is Actor else box)
	var hit: float = 0.0
	for i: int in 10:
		for j: int in 10:
			var x: float = rect.x + (i + 0.5) * w / 10.0
			var y: float = rect.y + (j + 0.5) * h / 10.0
			for f: Depth.Rect in front:
				if x >= f.x and x < f.x + f.w and y >= f.y and y < f.y + f.h:
					hit += 1.0
					break
	return hit / 100.0


# ------------------------------------------------------------------ fit

func test_the_new_cards_and_objectives_of_both_scenes_fit_the_view_upright_and_sideways() -> void:
	if _skip():
		return
	var cards: Array = [
		["FRIDAY FAILS", "\"WOOF! WOOF!\" FROM THE WALLS. HE HAS HEARD THAT BEFORE. SUNDAY: THE BISHOPS ABSOLVE THEM."],
		["MONDAY, 12 APRIL 1204", "THE SHIPS GO IN SIDE BY SIDE."],
		["THE TOWER IS TAKEN", "THEY CUT THE SHIP ADRIFT."],
		["BELOW THE WALL", "PIERRE'S MEN CUT A HOLE IN THE GATE. NOBODY GOES IN."],
		["INSIDE", "ALEAUME WAITS. THE GATE BREAKS OPEN."],
		["THE CITY FALLS", "CLARI WRITES \"NO HARM WAS DONE TO POOR OR RICH.\""],
		["TURN THE PAGE", "NIKETAS WRITES: THE GREAT ALTAR BROKEN UP. NO ONE WITHOUT A SHARE IN THE GRIEF."],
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
			var bottom: float = layer.small.position.y + layer.small.text_height
			check(bottom < float(v[1]), "%s: inside the view (%.0f of %.0f)" % [label, bottom, float(v[1])])
			check(bottom < layer.tap.position.y, "%s: above the TAP line (%.0f < %.0f)" % [label, bottom, layer.tap.position.y])
			layer.root.free()
	_end(r)
	# The objectives, in the HUD's band, on the real walks (the scene laid out again for each view).
	for o: Array in [[7, true, FOLLOW_VOICE], [7, false, FOLLOW_RATTLE], [7, true, SLEEVE_OBJ], [8, false, LOOK_OBJ], [8, false, CALL_OBJ]]:
		var q: Run = _begin()
		var scene: LogScene = _scene_as(q, int(o[0]), _state(bool(o[1])))
		var w: WalkStep = _to_walk(q, str(o[2]), 30000, [0])
		check(w != null, "%s begins" % o[2])
		if w != null:
			for v: Array in VIEWS:
				scene.resize(float(v[0]), float(v[1]))
				for k: int in 6:
					_step(q)
				var band: float = scene.hud.text_band_bottom
				check(band < float(v[1]) * 0.45, "%dx%d: %s fits the band (%.0f)" % [int(v[0]), int(v[1]), o[2], band])
		_end(q)


# ------------------------------------------------------------------ the split

## One whole run of each scene by the autopilot ("first" answers): the walk's seconds (the player in control), the mini-games'
## seconds, the seconds on a card or a line (reading), the rest, the lines, cards and questions shown and their words, the Treats
## eaten. Printed as `SPLIT ...`. Run only with SV_SPLIT=1 (SV_KNIGHT=1: armed; SV_ONLY=7|8 one scene).
func test_the_split_of_each_scenes_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var only: String = OS.get_environment("SV_ONLY")
	var armed: bool = OS.get_environment("SV_KNIGHT") != ""
	for variant: Array in [[7, true, "knight"], [7, false, "knight"], [8, false, "knight"], [8, false, "alpha"]]:
		var n: int = variant[0]
		if only != "" and only != str(n):
			continue
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, n, _state(variant[1], armed), variant[2])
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
		print("SPLIT 7.%d (%s, %s): walk %.1f s, games %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d | notices %d, popups %d" % [
			n, "comrade" if variant[1] else "no half loaf", variant[2], r.active * DT, r.played * DT, r.reading * DT, r.other * DT, says, cards, asks, words,
			_eaten(scene), scene.noticed.size(), scene.said.size()])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 7.%d: %s" % [n, " | ".join(parts)])
		_end(r)


## What the baseline lays in the two scenes (printed): the Treats lying at each walk's start. SV_SPLIT=1 only.
func test_what_lies_on_the_two_stages_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	for variant: Array in [[7, true], [7, false], [8, false]]:
		var n: int = variant[0]
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, n, _state(variant[1]))
		var seen: Dictionary = {}
		_drive(r, func() -> bool:
			var w: WalkStep = _walk(scene)
			if w != null:
				var obj: String = str(w._def.get("objective"))
				if not seen.has(obj):
					var f: Forage = Forage.peek(scene)
					seen[obj] = -1 if f == null else f._treats.size()
			return _finished(r), 60000, [0, 0])
		print("LYING 7.%d (%s): %s" % [n, "comrade" if variant[1] else "no half loaf", str(seen)])
		_end(r)
