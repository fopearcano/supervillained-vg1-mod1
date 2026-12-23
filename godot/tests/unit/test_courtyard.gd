extends TestCase
## Godot-only (SV-Bowl prompt 09, the courtyard and the fire): scenes 7.4 to 7.6 as the player plays them, the real scripts on real stages with
## scripted input (the model is test_winter.gd: the stick through `input.override`, presses through `input.trigger`, the
## autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log quotes;
## the checks do not depend on them. SV_SPLIT=1 runs the autopilot's split measurement (SV_KNIGHT=1: armed, SV_ONLY=n one scene).
const SCRATCH: String = "user://test-storage/courtyard/"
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



# ------------------------------------------------------------------ helpers of this file

const ENTRY_CARD: String = "ALEXIOS III FLEES / ISAAC II IS RESTORED. HIS SON IS CROWNED ALEXIOS IV."
const EXPLORE: String = "EXPLORE THE CITY. LOOK AROUND."
const WATSON_CALL: String = "VISITORS NOW, MAN. DO NOT TOUCH."
const YOU_MAY_LOOK: String = "YOU MAY LOOK. YOUR PRINCE PROMISED THEM OUR MONEY. LOOK WHILE IT IS HERE."
const CUSHION_Z: String = "I HAVE A CUSHION LIKE THAT."
const CUSHION_N: String = "THEN YOU KNOW WHAT IT IS TO COME HOME TO ONE."
const CITY_MEMORY: String = "THERE WAS A CITY, AND IT LET ME IN TO LOOK."
## [label, text, the Book's key, Sentiment]: the palace, Hercules, the column, the courtyard (7.4's markers 8, 1, 5 and the courtyard's spot).
const SIGHTS: Array = [
	["THE PALACE OF THE LION'S MOUTH", "MORE ROOMS THAN THE CAMP HAS TENTS", "THE PALACE OF THE LION'S MOUTH", 3.0],
	["THE BRONZE HERCULES", "A BRONZE GIANT IN A LION SKIN, TIRED, LEANING ON NOTHING", "THE BRONZE HERCULES", 3.0],
	["THE CARVED COLUMN", "SHIPS, LADDERS, LITTLE MEN CLIMBING. NOBODY CAN SAY WHAT IT MEANS", "THE CARVED COLUMN", 3.0],
	["NIKETAS'S COURTYARD", "A LAMP, A FIG TREE, AND A PURPLE CUSHION EXACTLY LIKE THE ONE AT HOME", "A LAMP IN A COURTYARD", 4.0],
]

const CHEST_OBJ: String = "CARRY ALEXIOS IV'S FIRST PAYMENT OUT OF THE PALACE."
const DOGE_THREAT: String = "WE PULLED YOU OUT OF THE MUD, BOY. WE CAN PUT YOU BACK IN IT."
const MOSQUE: String = "THE MOSQUE / PILGRIMS TRY TO BURN IT. GREEK NEIGHBOURS DEFEND IT. THE FIRE LASTS TWO DAYS."
const WOMAN_ASKS: String = "I CANNOT SEE MY STREET. YOU WALKED IT. TAKE ME BACK TO THE COURTYARD."
const LEAD: String = "LEAD HER BACK TO THE COURTYARD."
const WOMAN_HOUSE: String = "THE HOUSE AND FIG TREE ARE GONE. THE LAMP IS HERE."
const WOMAN_GO: String = "GO WITH YOUR PEOPLE. DO NOT COME BACK."
const FIRE_MEMORY: String = "THERE WAS A CITY, AND IT WAS ON FIRE, AND I KNEW ONE STREET."
const EMPTY_CHEST: String = "THE LAST CHEST / EMPTY, WITH AN APOLOGY IN IT."

const WALK_IN: String = "WALK IN WITH THE ENVOYS. DO NOT RUN."
const WALK_OUT: String = "WALK OUT AT THE SAME PACE. DO NOT RUN."
const CHALLENGE: String = "YOU SWORE TO PAY. YOU HAVE NOT PAID. WE ARE NO LONGER YOUR FRIENDS."
const NIGHT: String = "NIGHT / THE VENETIANS TOW THE FIRE SHIPS CLEAR."
const JANUARY: String = "JANUARY 1204 / ALEXIOS IV IS STRANGLED. ISAAC II DIES. MOURTZOUPHLOS IS ALEXIOS V."
const DIFFERENT_CROWN: String = "A DIFFERENT CROWN, LITTLE KNIGHT. LEAVE MY LAND IN EIGHT DAYS."
const GATES: String = "THE GATES CLOSE / "
const THRONE_MEMORY: String = "THERE WAS A THRONE, AND I WALKED OUT OF IT AT A WALK."
const YOU_RAN: String = "YOU RAN / ENVOYS DO NOT RUN. AGAIN."


## The stick toward (x, y) with a full push (RUN by the stick) when `run`.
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


func _exit_landmarks(scene: StoryScene) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for e: Entity in scene.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "exitLandmark":
			out.append(SvProjection.Vec2.new(e.gx, e.gy))
	return out


## Distance from (x, y) to the polyline.
static func _to_line(x: float, y: float, line: Array) -> float:
	var best: float = 1e9
	for k: int in line.size() - 1:
		var a: Array = line[k]
		var b: Array = line[k + 1]
		var dx: float = float(b[0]) - float(a[0])
		var dy: float = float(b[1]) - float(a[1])
		var len2: float = dx * dx + dy * dy
		var u: float = clampf(((x - float(a[0])) * dx + (y - float(a[1])) * dy) / len2, 0.0, 1.0) if len2 > 0.0 else 0.0
		best = minf(best, JsMath.hypot(x - (float(a[0]) + u * dx), y - (float(a[1]) + u * dy)))
	return best


## The way the woman is led: from where the escort starts, along the Mese, down the Sphorakion street, to the door.
const ESCORT_WAY: Array = [[73.5, 40.5], [58.5, 43.5], [46.5, 43.5], [46.5, 49.5], [44.5, 49.5]]


# ------------------------------------------------------------------ 7.4

func test_7_4_opens_on_one_card_then_the_walk_and_watson_calls_on_the_first_steps_not_before_a_modal_line() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	var w: WalkStep = _to_walk(r, EXPLORE, 2000, [])
	check(w != null, "the walk begins")
	check_eq(_beats(scene), [ENTRY_CARD, EXPLORE] as Array[String], "one card, then the walk: no modal line between")
	check(not _has_shown(scene, "WE ARE VISITORS"), "the old modal warning is gone")
	check_eq(_count_of(_said(scene), WATSON_CALL), 0, "Watson has not called yet")
	for k: int in 30:
		_step(r)
	check_eq(_count_of(_said(scene), WATSON_CALL), 0, "not in the first half second")
	var called: bool = _drive(r, func() -> bool: return _count_of(_said(scene), WATSON_CALL) == 1, 200, [])
	check(called, "Watson calls on the first safe steps")
	if called:
		var at: Array = scene.said[scene.said.size() - 1]
		var wa: Actor = scene.actor("watson")
		check(JsMath.hypot(float(at[1]) - wa.gx, float(at[2]) - wa.gy) < 0.6, "over Watson himself")
	for k: int in 600:
		_step(r)
	check_eq(_count_of(_said(scene), WATSON_CALL), 1, "once")
	_end(r)


func test_7_4_the_household_and_the_door_are_there_on_the_first_visit() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	_to_walk(r, EXPLORE, 2000, [])
	check(scene.actors.has("woman") and scene.actors.has("niketas") and scene.actors.has("watson"), "Niketas, his household woman and Watson")
	var woman: Actor = scene.actor("woman")
	check(woman.gx > 40.0 and woman.gx < 44.0 and woman.gy > 47.0 and woman.gy < 51.0, "she stands in the courtyard (%.1f, %.1f)" % [woman.gx, woman.gy])
	var cushion: SvProjection.Vec2 = Ch7.CITY_SPOTS["courtyard"]
	check(JsMath.hypot(woman.gx - cushion.x, woman.gy - cushion.y) > 1.2, "not on the lamp's spot")
	var door: SvProjection.Vec2 = scene.marker(Ch7.DOORWAY)
	var marks: Array[SvProjection.Vec2] = _exit_landmarks(scene)
	check_eq(marks.size(), 2, "the courtyard's threshold is drawn (back and front)")
	for q: SvProjection.Vec2 in marks:
		check(JsMath.hypot(q.x - door.x, q.y - door.y) < 0.01, "at the door's marker")
	_end(r)


func test_7_4_the_four_sights_in_any_order_the_last_card_is_heard_and_the_cushion_exchange_plays_once_after_them() -> void:
	var orders: Array = [[3, 0, 1, 2], [0, 1, 2, 3], [1, 3, 2, 0], [2, 0, 3, 1]]
	for order: Array in orders:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 4)
		var before: float = _meter(scene, "sentiment")
		var w: WalkStep = _to_walk(r, EXPLORE, 2000, [])
		if w == null:
			check(false, "the walk begins")
			_end(r)
			continue
		var label: String = str(order)
		var spots: Array[SvProjection.Vec2] = _sight_spots(scene)
		for k: int in order.size():
			var n: int = order[k]
			_put(r, spots[n].x, spots[n].y, 2)
			var card: String = "%s / %s" % [SIGHTS[n][0], SIGHTS[n][1]]
			check(_drive(r, func() -> bool: return _has_shown(scene, card), 300, []), "%s: the card of %s is shown" % [label, SIGHTS[n][0]])
			if k < order.size() - 1:
				check(_tap_to_walk(r), "%s: the walk goes on after %s" % [label, SIGHTS[n][0]])
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _finished(r), 4000, []), "%s: the scene finishes" % label)
		check_eq(_meter(scene, "sentiment") - before, 13.0, "%s: +3 +3 +3 +4 Sentiment" % label)
		var marvels: Array = (scene.state["book"] as Dictionary)["marvels"]
		for s: Array in SIGHTS:
			check(marvels.has(s[2]), "%s: %s is in the Book" % [label, s[2]])
		var beats: Array[String] = _beats(scene)
		var talk: Array[String] = [YOU_MAY_LOOK, CUSHION_Z, CUSHION_N, CITY_MEMORY]
		check(_in_order(beats, talk), "%s: the exchange in order: %s" % [label, str(beats)])
		for s: String in talk:
			check_eq(_count_of(beats, s), 1, "%s: once: %s" % [label, s])
		var last_card: int = -1
		for s: Array in SIGHTS:
			last_card = maxi(last_card, beats.find("%s / %s" % [s[0], s[1]]))
		check(last_card >= 0 and last_card < beats.find(YOU_MAY_LOOK), "%s: after all four sights" % label)
		check_eq(_flag(scene, "visitedCity"), true, "%s: visitedCity" % label)
		check_eq(_count_of(_remembered_texts(scene), CITY_MEMORY), 1, "%s: remembered once" % label)
		_end(r)


func _remembered_texts(scene: StoryScene) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in _remembered(scene):
		out.append(str(v))
	return out


func test_7_4_the_treats_mark_the_corner_by_the_courtyard_and_the_ways_to_it_and_every_line_can_be_walked() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	var w: WalkStep = _to_walk(r, EXPLORE, 2000, [])
	check(w != null, "the walk begins")
	var forage: Forage = Forage.peek(scene)
	check(forage != null, "the treats are laid")
	if forage == null:
		_end(r)
		return
	var missing: Array[String] = []
	for q: SvProjection.Vec2 in Ch7.CORNER_ARCS + Ch7.VISIT_ARCS:
		if not _treat_at(forage, q):
			missing.append("(%.1f, %.1f)" % [q.x, q.y])
	check(missing.is_empty(), "every point of the lines is laid; not laid: %s" % str(missing))
	print("METRIC 7.4 treats lying: %d (lines %d)" % [forage._treats.size(), Ch7.CORNER_ARCS.size() + Ch7.VISIT_ARCS.size()])
	# The corner is by an existing prop: the last column of the Mese's colonnade.
	var prop: GameMap.MapProp = scene.world.map.prop_at(43, 43)
	check(prop != null and prop.kind == "column", "the colonnade's last column stands at (43, 43)")
	var nearest: float = 1e9
	for q: SvProjection.Vec2 in Ch7.CORNER_ARCS:
		nearest = minf(nearest, JsMath.hypot(q.x - 43.5, q.y - 43.5))
	check(nearest < 4.5, "a Treat of the line turns the corner within 4.5 tiles of that column (%.1f)" % nearest)
	# The corner's line lies on the way 7.5 leads the woman (the same courtyard route for the visit and the escort).
	for q: SvProjection.Vec2 in Ch7.CORNER_ARCS:
		check(_to_line(q.x, q.y, ESCORT_WAY) < 2.2, "(%.1f, %.1f) lies on the escort's way (%.1f)" % [q.x, q.y, _to_line(q.x, q.y, ESCORT_WAY)])
	# The line ends at the door, as 7.5's way does.
	var door: SvProjection.Vec2 = scene.marker(Ch7.DOORWAY)
	var last: SvProjection.Vec2 = Ch7.CORNER_ARCS[Ch7.CORNER_ARCS.size() - 1]
	check(JsMath.hypot(last.x - door.x, last.y - door.y) < 2.6, "ends at the courtyard's door")
	# Every line is a way: each hop between neighbours is clear ground for him, no gap, no prop in the road.
	var groups: Array = [
		Ch7.CORNER_ARCS.slice(0, 9),
		Ch7.VISIT_ARCS.slice(0, 7), Ch7.VISIT_ARCS.slice(7, 15), Ch7.VISIT_ARCS.slice(15, 21), Ch7.VISIT_ARCS.slice(21, 25),
		Ch7.VISIT_ARCS.slice(25, 39),
	]
	for g: Array in groups:
		for k: int in g.size() - 1:
			var a: SvProjection.Vec2 = g[k]
			var b: SvProjection.Vec2 = g[k + 1]
			check(scene.world.map.line_clear(a.x, a.y, b.x, b.y, 0.3), "(%.1f, %.1f) to (%.1f, %.1f) is clear" % [a.x, a.y, b.x, b.y])
	# The ways join: the Embolos' top to the corner's start, the south way's end to the corner's last stretch, the sights' ways off it.
	var joins: Array = [[67.5, 44.4, 64.5, 42.6], [46.5, 51.4, 45.8, 49.8], [47.0, 43.4, 43.5, 42.0], [64.5, 42.6, 71.0, 42.0], [43.5, 42.0, 36.0, 41.4]]
	for j: Array in joins:
		check(scene.world.map.line_clear(float(j[0]), float(j[1]), float(j[2]), float(j[3]), 0.3), "the join (%.1f, %.1f) to (%.1f, %.1f) is clear" % [j[0], j[1], j[2], j[3]])
	# Two ways from the landing: the Embolos and the south street, both reach the door.
	var embolos: int = 0
	var south: int = 0
	for q: SvProjection.Vec2 in Ch7.VISIT_ARCS:
		if absf(q.x - 67.5) < 0.1:
			embolos += 1
		if absf(q.y - 57.2) < 0.1:
			south += 1
	check(embolos >= 6 and south >= 5, "the Embolos way (%d) and the south street (%d)" % [embolos, south])
	# And each sight has a line leading to it: a Treat within 4 tiles of the end of each way, none on the sight.
	var spots0: Array[SvProjection.Vec2] = _sight_spots(scene)
	for s: SvProjection.Vec2 in spots0:
		var near: float = 1e9
		for q: SvProjection.Vec2 in Ch7.CORNER_ARCS + Ch7.VISIT_ARCS:
			near = minf(near, JsMath.hypot(q.x - s.x, q.y - s.y))
		check(near < 4.0, "a line leads to the sight at (%.1f, %.1f) (nearest Treat %.1f)" % [s.x, s.y, near])
	# Nothing lies on a sight itself.
	var spots: Array[SvProjection.Vec2] = _sight_spots(scene)
	for t: Items.Treat in forage._treats:
		for s: SvProjection.Vec2 in spots:
			check(JsMath.hypot(t.gx - s.x, t.gy - s.y) >= Config.STORY.FORAGE.PICKUP_CLEAR, "no Treat on a sight")
	_end(r)


func test_7_4_the_whole_scene_by_the_autopilot_in_order() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	check(_drive(r, func() -> bool: return _finished(r), 40000, []), "the scene finishes")
	var beats: Array[String] = _beats(scene)
	check(_in_order(beats, [ENTRY_CARD, EXPLORE, YOU_MAY_LOOK, CUSHION_Z, CUSHION_N, CITY_MEMORY] as Array[String]), "in order: %s" % str(beats))
	_metric("7.4", r, "treats eaten %d" % _eaten(scene))
	_end(r)


# ------------------------------------------------------------------ 7.5

func _to_escort(r: Run) -> WalkStep:
	var w: WalkStep = _to_walk(r, LEAD, 6000, [])
	check(w != null, "the escort begins")
	return w


func test_7_5_the_run_in_order_the_payer_named_once_on_the_objective_and_the_cut_lines_gone() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	check(_drive(r, func() -> bool: return _finished(r), 40000, []), "the scene finishes")
	var beats: Array[String] = _beats(scene)
	check(_in_order(beats, [CHEST_OBJ, EMPTY_CHEST, DOGE_THREAT, MOSQUE, WOMAN_ASKS, LEAD, WOMAN_HOUSE, WOMAN_GO, FIRE_MEMORY] as Array[String]), "in order: %s" % str(beats))
	check_eq(beats[0], CHEST_OBJ, "the walk opens the scene: the payer is named on the objective")
	for gone: String in ["THE FIRST PAYMENT", "FROM HIS GALLEY", "DIVISION", "AS THE MARSHAL WILL PUT IT", "SAILOR", "THE STREET YOU LEARNED"]:
		check(not _has_shown(scene, gone), "gone: %s" % gone)
	check(_has_shown(scene, "FULL. HALF OF IT IS ALREADY THE VENETIANS'."), "the full chest")
	check(_has_shown(scene, "HALF FULL."), "the half-full chest")
	check_eq(_count_of(_texts(scene), EMPTY_CHEST), 1, "the empty chest once")
	check_eq(_count_of(_remembered_texts(scene), FIRE_MEMORY), 1, "remembered once")
	_metric("7.5", r)
	_end(r)


## The three chests across the palace (DECISIONS.md, "The chests across the palace"), the far one first: the last is set down
## by the harbour only when the other two are in, so the empty one always comes last and the Doge stands by his galley.
func test_7_5_the_chests_in_the_other_order_the_empty_one_still_last_by_the_harbour() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	var w: WalkStep = _to_walk(r, CHEST_OBJ, 2000, [])
	check(w != null, "the chests walk begins")
	if w == null:
		_end(r)
		return
	var spots: Array[SvProjection.Vec2] = []
	for q: Variant in Ch7.CITY_SPOTS["chests"]:
		spots.append(scene.marker(q))
	check(_lie_at(w, [spots[0], spots[1]]), "two chests at the start, the last not yet: %s" % str(_coins(w).size()))
	for wp: Array in [[15.4, 11.0], [15.4, 27.5], [14.0, 29.0]]:
		check(_run_to(r, float(wp[0]), float(wp[1]), true, 1500, 0.8), "down the avenue to (%s, %s)" % wp)
	_run_to(r, spots[1].x, spots[1].y, false, 600, 0.4)
	check_eq(w.w.collected, 1.0, "the one in front of the gate house")
	_drive(r, func() -> bool: return _walk(scene) == w, 900, [])
	check(_lie_at(w, [spots[0]]), "the garden's still there and no other")
	for wp: Array in [[15.4, 27.5], [15.4, 16.0]]:
		check(_run_to(r, float(wp[0]), float(wp[1]), true, 1500, 0.8), "back up to (%s, %s)" % wp)
	_run_to(r, spots[0].x, spots[0].y, false, 900, 0.4)
	check_eq(w.w.collected, 2.0, "the garden's")
	check(_lie_at(w, [spots[2]]), "now the last, by the harbour")
	check_eq(_count_of(_texts(scene), EMPTY_CHEST), 0, "the apology not yet")
	_drive(r, func() -> bool: return _walk(scene) == w, 900, [])
	_run_to(r, 15.4, 11.0, true, 1500, 0.8)
	_run_to(r, spots[2].x, spots[2].y, false, 900, 0.4)
	check(_drive(r, func() -> bool: return scene.actors.has("doge"), 900, []), "the Doge comes")
	check_eq(_count_of(_texts(scene), EMPTY_CHEST), 1, "the apology heard, last")
	if scene.actors.has("doge"):
		var doge: Actor = scene.actor("doge")
		check(JsMath.hypot(doge.gx - 23.5, doge.gy - 4.5) < 8, "by his galley (%.1f, %.1f)" % [doge.gx, doge.gy])
	check(_has_shown(scene, "FULL. HALF OF IT IS ALREADY THE VENETIANS'."), "the full chest")
	check(_has_shown(scene, "HALF FULL."), "the half-full chest")
	_end(r)


## Whether the walk's things lie exactly at these places, in any order.
func _lie_at(w: WalkStep, places: Array) -> bool:
	var got: Array[SvProjection.Vec2] = _coins(w)
	if got.size() != places.size():
		return false
	for q: SvProjection.Vec2 in places:
		if not got.any(func(g: SvProjection.Vec2) -> bool: return g.x == q.x and g.y == q.y):
			return false
	return true


func test_7_5_the_treat_line_round_the_corner_lies_on_the_way_the_woman_is_led() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	var w: WalkStep = _to_walk(r, CHEST_OBJ, 2000, [])
	check(w != null, "the chests walk begins")
	var forage: Forage = Forage.peek(scene)
	check(forage != null, "the treats are laid by the first walk")
	if forage == null:
		_end(r)
		return
	var missing: Array[String] = []
	for q: SvProjection.Vec2 in Ch7.CORNER_ARCS:
		if not _treat_at(forage, q):
			missing.append("(%.1f, %.1f)" % [q.x, q.y])
		check(_to_line(q.x, q.y, ESCORT_WAY) < 2.2, "(%.1f, %.1f) lies on the way she is led (%.1f)" % [q.x, q.y, _to_line(q.x, q.y, ESCORT_WAY)])
	check(missing.is_empty(), "the corner's line is laid in 7.5 as in 7.4; not laid: %s" % str(missing))
	var before: int = forage._treats.size()
	scene.pilot = r.pilot_on
	_to_escort(r)
	check(Forage.peek(scene) == forage, "the escort goes on the same layer")
	check(forage._treats.size() <= before, "nothing is laid again")
	check_eq(scene.fog, Config.STORY.SMOKE, "in smoke")
	_end(r)


func test_7_5_who_starts_the_violence_is_on_the_screen_where_the_fire_starts_and_out_of_the_way() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	_to_walk(r, CHEST_OBJ, 2000, [])
	check(not scene.actors.has("mob1") and not scene.actors.has("defender"), "nobody there during the chests")
	scene.pilot = r.pilot_on
	var w: WalkStep = _to_escort(r)
	check(scene.actors.has("mob1") and scene.actors.has("mob2") and scene.actors.has("defender"), "two pilgrims and a neighbour in the Embolos")
	if w == null or not scene.actors.has("mob1"):
		_end(r)
		return
	var a: Actor = scene.actor("mob1")
	check(JsMath.hypot(a.gx - Ch7.MOB_AT[0].x, a.gy - Ch7.MOB_AT[0].y) < 0.01, "where the data puts them")
	for n: String in ["mob1", "mob2", "defender"]:
		var q: Actor = scene.actor(n)
		check(_to_line(q.gx, q.gy, ESCORT_WAY) > 2.5, "%s is clear of the way she is led (%.1f)" % [n, _to_line(q.gx, q.gy, ESCORT_WAY)])
		check(not q.hostile, "%s is no foe" % n)
	check(scene.actor("mob1").sprite != null, "the pilgrims have a body")
	check_eq(_count_of(_said(scene), "BURN IT!"), 0, "no cry yet")
	# The pilgrims' cry, once, as he comes by.
	var near: bool = _run_to(r, 67.5, 41.5, false, 1200, 0.8)
	check(near, "he comes by the Embolos")
	for k: int in 60:
		_step(r)
	check_eq(_count_of(_said(scene), "BURN IT!"), 1, "the cry, once")
	for k: int in 300:
		_step(r)
	check_eq(_count_of(_said(scene), "BURN IT!"), 1, "and not again")
	# Done: they are gone.
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 40000, []), "the scene finishes")
	check(not scene.actors.has("mob1") and not scene.actors.has("mob2") and not scene.actors.has("defender"), "they leave with the smoke")
	_end(r)


func test_7_5_he_outruns_her_in_the_smoke_the_pointer_turns_back_to_her_he_comes_back_and_leads_her_home() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	_to_walk(r, CHEST_OBJ, 2000, [])
	scene.pilot = r.pilot_on
	var w: WalkStep = _to_escort(r)
	if w == null:
		_end(r)
		return
	var gate: SvProjection.Vec2 = scene.marker(Ch7.DOORWAY)
	var woman: Actor = scene.actor("woman")
	check_eq(_count_of(_noticed(scene), "SHE CANNOT KEEP UP IN THE SMOKE. SLOW DOWN"), 0, "no hint at the start")
	# Run ahead, full push, along the Mese; on an empty belly (the Treats of the chests' walk through the garden would have him
	# squat on the way, and she catches up).
	Forage.peek(scene)._digestion = Needs.Digestion.new()
	var behind: bool = false
	var pointer: Callable = w._def["pointer"]
	for k: int in 900:
		_push(r, 50.5, 42.5, true)
		_step(r)
		if pointer.call(scene, w.w) != null:
			behind = true
			break
	check(behind, "far ahead, the pointer shows her")
	var q: Variant = pointer.call(scene, w.w)
	if q != null:
		check_eq((q as Dictionary)["label"], "SHE IS BEHIND", "named")
		check(JsMath.hypot((q as Dictionary)["at"].x - woman.gx, (q as Dictionary)["at"].y - woman.gy) < 0.001, "at her")
	for k: int in 6:
		_step(r)
	check_eq(_count_of(_noticed(scene), "SHE CANNOT KEEP UP IN THE SMOKE. SLOW DOWN"), 1, "told once")
	# The scene does not end while she is behind, even at the gate's side: nothing done while far.
	check(_walk(scene) == w, "the walk goes on")
	check(Ch7._woman_away(scene) > Config.STORY.LEAD_HOME.BEHIND, "she is behind (%.1f)" % Ch7._woman_away(scene))
	# Back to her: the pointer lets go.
	_run_to(r, woman.gx, woman.gy, false, 1500, 2.0)
	for k: int in 30:
		_step(r)
	check(pointer.call(scene, w.w) == null or Ch7._woman_away(scene) > Config.STORY.LEAD_HOME.BEHIND, "(within reach the pointer is off)")
	check(Ch7._woman_away(scene) <= Config.STORY.LEAD_HOME.BEHIND, "he has rejoined her (%.1f)" % Ch7._woman_away(scene))
	check_eq(scene.fog, Config.STORY.SMOKE, "still in smoke")
	# Lead her home at a walk by the way round (the learned street burns): the walk ends only with her at the gate.
	for wp: Array in [[54.0, 41.5]] + ROUND:
		_run_to(r, float(wp[0]), float(wp[1]), false, 2500, 0.5)
	_run_to(r, gate.x, gate.y, false, 1500, 0.8)
	var done: bool = _drive(r, func() -> bool: return _walk(scene) == null or _walk(scene) != w, 900, [])
	check(done, "the walk ends at the gate")
	check(Ch7._woman_away(scene) < Config.STORY.LEAD_HOME.WITH + 0.5, "with her beside him (%.1f)" % Ch7._woman_away(scene))
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 20000, []), "the scene finishes")
	check_eq(scene.fog, 0.0, "the smoke clears after")
	_end(r)


func test_7_5_waiting_at_the_gate_she_comes_out_of_the_smoke_beside_him_after_the_wait_and_not_before() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	_to_walk(r, CHEST_OBJ, 2000, [])
	scene.pilot = r.pilot_on
	var w: WalkStep = _to_escort(r)
	if w == null:
		_end(r)
		return
	var gate: SvProjection.Vec2 = scene.marker(Ch7.DOORWAY)
	var woman: Actor = scene.actor("woman")
	woman.set_behavior({"kind": "idle", "face": "player"})
	woman.set_grid_position(60.5, 43.5)
	scene.player.set_grid_position(gate.x, gate.y)
	_stand(r)
	for k: int in int(Config.STORY.LEAD_HOME.WAIT * 60.0) - 90:
		_step(r)
	check(_walk(scene) == w, "not before the wait")
	check(Ch7._woman_away(scene) > 5.0, "she is still out in the smoke")
	for k: int in 300:
		_step(r)
	check(_walk(scene) != w, "after it she has come and the walk is over")
	check(Ch7._woman_away(scene) < Config.STORY.LEAD_HOME.WITH + 0.5, "beside him")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 20000, []), "the scene finishes")
	check_eq(scene.fog, 0.0, "the smoke clears after she is there")
	_end(r)


## Steps the escort with `move` (what he does this step) until it ends or `limit`; how near a flame she and he ever stood on
## (tiles burning under them, counted), and the way he went.
class Escort extends RefCounted:
	var her_in_fire: int = 0
	var his_in_fire: int = 0
	var steps: int = 0
	var ended: bool = false
	var way: Array[SvProjection.Vec2] = []


func _escort_step(r: Run, w: WalkStep, e: Escort) -> bool:
	_step(r)
	if _walk(r.scene) != w and _inner(r.scene) != w:
		if not _inner(r.scene) is CardSteps.CardStep:
			e.ended = true
			return false
	var p: Zampano = r.scene.player
	var woman: Actor = r.scene.actor("woman")
	e.steps += 1
	if bool(w.w.burning.call(floori(woman.gx), floori(woman.gy))):
		e.her_in_fire += 1
	if bool(w.w.burning.call(floori(p.gx), floori(p.gy))):
		e.his_in_fire += 1
	if e.way.is_empty() or JsMath.hypot(p.gx - e.way[-1].x, p.gy - e.way[-1].y) > 2.0:
		e.way.append(SvProjection.Vec2.new(p.gx, p.gy))
	return true


## Along the points, at a walk; false if the walk ended first or a point was not reached.
func _escort_along(r: Run, w: WalkStep, e: Escort, points: Array, limit: int = 1200) -> bool:
	for q: Array in points:
		var there: bool = false
		for k: int in limit:
			var p: Zampano = r.scene.player
			if JsMath.hypot(float(q[0]) - p.gx, float(q[1]) - p.gy) < 0.5:
				there = true
				break
			_push(r, float(q[0]), float(q[1]), false)
			if not _escort_step(r, w, e):
				return false
		if not there:
			return false
	_stand(r)
	return true


func _escort_begun(r: Run) -> WalkStep:
	_scene(r, 5)
	_to_walk(r, CHEST_OBJ, 2000, [])
	r.scene.pilot = r.pilot_on
	var w: WalkStep = _to_escort(r)
	r.scene.pilot = null
	return w


func _wait_for_her(r: Run, w: WalkStep, e: Escort, limit: int = 1500) -> void:
	_stand(r)
	for k: int in limit:
		if not _escort_step(r, w, e):
			return


const NOT_THAT_WAY: String = "NOT THAT WAY! IT IS BURNING!"
const THIS_ONE_TOO: String = "THIS ONE TOO! ROUND BY THE WALLS!"
## From the Mese by the next street west, under the walls and up the Sphorakion, past the fires; to the gate.
const ROUND: Array = [[50.0, 39.0], [43.5, 39.0], [39.5, 42.0], [33.5, 44.0], [33.8, 53.5], [34.5, 56.6], [38.5, 56.6], [40.5, 57.5], [41.5, 58.5], [43.5, 58.5],
	[46.0, 56.5], [46.0, 51.0], [44.7, 49.5]]


func _burns(w: WalkStep, tiles: Array) -> int:
	var n: int = 0
	for q: Array in tiles:
		if bool(w.w.burning.call(int(q[0]), int(q[1]))):
			n += 1
	return n


func _pointer_label(r: Run, w: WalkStep) -> String:
	var q: Variant = (w._def["pointer"] as Callable).call(r.scene, w.w)
	return str((q as Dictionary)["label"]) if q != null else ""


func test_7_5_each_short_street_burns_as_he_comes_to_it_and_the_way_round_leads_home() -> void:
	for first: String in ["corner", "middle"]:
		var r: Run = _begin()
		var w: WalkStep = _escort_begun(r)
		var e: Escort = Escort.new()
		var other: String = "middle" if first == "corner" else "corner"
		var to_middle: Array = [[56.5, 43.5], [55.8, 46.2]]
		var to_corner: Array = [[56.5, 43.5], [52.4, 42.2]]
		check(_escort_along(r, w, e, [[60.5, 42.5], [57.0, 42.5]]), "along the Mese")
		check_eq(_burns(w, Ch7.STREET_FIRE["corner"] + Ch7.STREET_FIRE["middle"]), 0, "nothing burns ahead yet")
		check(_escort_along(r, w, e, to_corner if first == "corner" else to_middle), "%s: to it" % first)
		check_eq(_burns(w, Ch7.STREET_FIRE[first]), Ch7.STREET_FIRE[first].size(), "%s burns, side to side" % first)
		check_eq(_burns(w, Ch7.STREET_FIRE[other]), 0, "%s: the other does not yet" % first)
		check_eq(_count_of(_noticed(r.scene), NOT_THAT_WAY), 1, "%s: she says so, once" % first)
		check_eq(str(r.scene.hud._objective.content[0]["text"]),
			"THE STREET IS BURNING. FIND ANOTHER WAY.", "%s: the objective" % first)
		check_eq(_count_of(_noticed(r.scene), THIS_ONE_TOO), 0, "%s: only that one" % first)
		check(_escort_along(r, w, e, to_middle if first == "corner" else to_corner), "%s: then to the other" % first)
		check_eq(_burns(w, Ch7.STREET_FIRE[other]), Ch7.STREET_FIRE[other].size(), "%s: the other burns too" % first)
		check_eq(_count_of(_noticed(r.scene), THIS_ONE_TOO), 1, "%s: she says so, once" % first)
		check_eq(_pointer_label(r, w), "", "%s: no pointer over her words" % first)
		for k: int in 190:
			_escort_step(r, w, e)
		check_eq(_pointer_label(r, w), "THE NEXT STREET", "%s: the pointer shows the way round" % first)
		check(_escort_along(r, w, e, ([[55.5, 43.5]] if first == "corner" else []) + ROUND) or e.ended, "%s: round" % first)
		_wait_for_her(r, w, e)
		check(e.ended, "%s: and home, with her" % first)
		check(Ch7._woman_away(r.scene) < Config.STORY.LEAD_HOME.WITH + 0.5, "%s: she is beside him" % first)
		check_eq(e.her_in_fire, 0, "%s: she never stood in fire" % first)
		check_eq(e.his_in_fire, 0, "%s: nor he" % first)
		_metric("7.5 round (%s first)" % first, r, "%.1f s" % (e.steps * DT))
		_end(r)


func test_7_5_the_turns_of_the_way_round_are_pointed_out_one_at_a_time_and_the_courtyard_last() -> void:
	var r: Run = _begin()
	var w: WalkStep = _escort_begun(r)
	var got: Array[String] = []
	w.w.data["corner"] = true
	r.scene.actor("woman").set_behavior({"kind": "idle"})
	for q: Array in [[52.0, 42.0], [33.0, 43.0], [33.0, 46.0], [33.0, 55.6], [44.0, 57.0], [46.5, 56.4], [46.0, 50.0]]:
		r.scene.player.set_grid_position(float(q[0]), float(q[1]))
		r.scene.actor("woman").set_grid_position(float(q[0]), float(q[1]))
		if got.is_empty():
			check_eq(_pointer_label(r, w), "", "nothing while one street is still to be tried")
			w.w.data["middle"] = true
		got.append(_pointer_label(r, w))
	check_eq(got, ["THE NEXT STREET", "THE NEXT STREET", "UNDER THE WALLS", "HER STREET, FROM BELOW", "HER STREET, FROM BELOW", "", ""] as Array[String], "in turn")
	_end(r)


func test_7_5_the_autopilot_meets_the_fire_and_finds_the_way_round() -> void:
	var r: Run = _begin()
	var w: WalkStep = _escort_begun(r)
	var e: Escort = Escort.new()
	r.scene.pilot = r.pilot_on
	for k: int in 6000:
		if not _escort_step(r, w, e):
			break
	var way: Array[String] = []
	for q: SvProjection.Vec2 in e.way:
		way.append("%.0f,%.0f" % [q.x, q.y])
	check(e.ended, "home")
	check(w.w.data.has("corner") and w.w.data.has("middle"), "both streets burned before him")
	check_eq(e.her_in_fire, 0, "she never stood in fire")
	_metric("7.5 autopilot", r, "%.1f s, %s" % [e.steps * DT, " ".join(way)])
	_end(r)


func test_7_5_nobody_runs_through_a_burning_street_the_flames_throw_him_back_the_way_he_came() -> void:
	# [how he comes, where he pushes at a run, the first burning row on his way]
	for c: Array in [[[[54.0, 41.5], [50.0, 39.5], [47.0, 39.5]], [47.0, 49.0], 41.0], [[[56.0, 43.0]], [55.8, 50.0], 49.0]]:
		var r: Run = _begin()
		var w: WalkStep = _escort_begun(r)
		var e: Escort = Escort.new()
		_escort_along(r, w, e, c[0])
		var lowest: float = 0.0
		var hurt: int = 0
		for k: int in 900:
			_push(r, float(c[1][0]), float(c[1][1]), true)
			if not _escort_step(r, w, e):
				break
			lowest = maxf(lowest, r.scene.player.gy)
			if r.scene.player.state == "hurt":
				hurt += 1
		check(hurt > 0, "%s: the flames throw him back" % str(c[1]))
		check(lowest < float(c[2]) + 1.0, "%s: he never gets through (%.2f)" % [str(c[1]), lowest])
		check(not e.ended, "%s: not home" % str(c[1]))
		_end(r)


func test_7_5_wherever_the_fire_is_a_way_home_is_open_and_the_mese_never_burns() -> void:
	# However long he stands: a minute of the fire spreading, both streets burning.
	var r: Run = _begin()
	var w: WalkStep = _escort_begun(r)
	var e: Escort = Escort.new()
	_escort_along(r, w, e, [[60.5, 42.5], [56.5, 43.5], [55.8, 46.2], [56.5, 43.5], [52.4, 42.2]])
	_stand(r)
	for k: int in 3600:
		_escort_step(r, w, e)
	var map: GameMap = r.scene.world.map
	var seen: Dictionary = {}
	var queue: Array = [[floori(r.scene.player.gx), floori(r.scene.player.gy)]]
	var gate: SvProjection.Vec2 = r.scene.marker(Ch7.DOORWAY)
	var spread: int = 0
	while not queue.is_empty():
		var q: Array = queue.pop_front()
		var k: int = map.index(int(q[0]), int(q[1]))
		if seen.has(k) or not map.is_walkable(int(q[0]), int(q[1])) or bool(w.w.burning.call(int(q[0]), int(q[1]))):
			continue
		seen[k] = true
		for d: Array in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			queue.append([int(q[0]) + int(d[0]), int(q[1]) + int(d[1])])
	check(seen.has(map.index(floori(gate.x), floori(gate.y))), "the gate can still be reached")
	for i: int in 96:
		for j: int in 72:
			if not bool(w.w.burning.call(i, j)):
				continue
			if i >= int(Ch7.FIRE_WITHIN[0]) and j >= int(Ch7.FIRE_WITHIN[1]) and i <= int(Ch7.FIRE_WITHIN[2]) and j <= int(Ch7.FIRE_WITHIN[3]):
				spread += 1
			else:
				check((Ch7.STREET_FIRE["corner"] + Ch7.STREET_FIRE["middle"] + Ch7.ROUND_FIRE).has([i, j]), "(%d, %d) should not burn" % [i, j])
	check(spread > Ch7.FIRE_START.size() + 20, "the Embolos burns (%d tiles)" % spread)
	_end(r)


# ------------------------------------------------------------------ 7.6

func test_7_6_the_run_in_order_it_opens_on_the_walk_and_the_silence_and_the_three_rulers_come_in_turn() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 6)
	var rulers: Array = []
	check(_drive(r, func() -> bool:
		for n: String in ["alexios", "usurper"]:
			if scene.actors.has(n) and not rulers.has(n):
				rulers.append(n)
		return _finished(r), 40000, []), "the scene finishes")
	var beats: Array[String] = _beats(scene)
	check_eq(beats[0], WALK_IN, "the scene opens on the walk")
	check(_in_order(beats, [WALK_IN, CHALLENGE, "...", WALK_OUT, NIGHT, JANUARY, DIFFERENT_CROWN, GATES, THRONE_MEMORY] as Array[String]), "in order: %s" % str(beats))
	for gone: String in ["HE HAS NOT PAID. WE GO IN", "ALIVE", "THE DREAM RUNS OUT OF FACES", "FROM NOW ON", "SHIPS ON FIRE"]:
		check(not _has_shown(scene, gone), "gone: %s" % gone)
	check_eq(_count_of(beats, "..."), 1, "the prince's silence once")
	check_eq(_count_of(_remembered_texts(scene), THRONE_MEMORY), 1, "remembered once")
	check_eq(rulers, ["alexios", "usurper"], "the prince in his hall, then Alexios V in turn")
	_end(r)


func test_7_6_no_treat_lies_in_the_throne_room_and_nothing_turns_him_aside() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 6)
	var w: WalkStep = _to_walk(r, WALK_IN, 2000, [])
	check(w != null, "the first walk begins")
	var forage: Forage = Forage.peek(scene)
	check(forage == null or forage._treats.is_empty(), "no Treat in the hall")
	scene.pilot = r.pilot_on
	var w2: WalkStep = _to_walk(r, WALK_OUT, 4000, [])
	check(w2 != null, "the second walk begins")
	forage = Forage.peek(scene)
	check(forage == null or forage._treats.is_empty(), "none on the way out")
	check_eq(_eaten(scene), 0, "none eaten")
	_end(r)


func test_7_6_running_on_either_leg_puts_him_back_at_the_door_with_the_warning_and_a_walk_goes_through() -> void:
	for leg: int in [0, 1]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 6)
		var w: WalkStep = _to_walk(r, WALK_IN, 2000, [])
		if leg == 1:
			scene.pilot = r.pilot_on
			w = _to_walk(r, WALK_OUT, 6000, [])
		check(w != null, "leg %d: the walk begins" % leg)
		if w == null:
			_end(r)
			continue
		var start: SvProjection.Vec2 = scene.marker("S")
		var goal: SvProjection.Vec2 = scene.marker("4") if leg == 0 else start
		if leg == 1:
			_put(r, scene.marker("4").x, scene.marker("4").y, 5)
		# Run: the card, and back at S.
		var ran_before: float = float(scene.metrics["ran"])
		for k: int in 400:
			_push(r, goal.x, goal.y, true)
			_step(r)
			if float(scene.metrics["ran"]) > ran_before:
				break
		check(float(scene.metrics["ran"]) > ran_before, "leg %d: running is counted" % leg)
		_drive(r, func() -> bool: return _has_shown(scene, YOU_RAN), 200, [])
		check(_has_shown(scene, YOU_RAN), "leg %d: ENVOYS DO NOT RUN. AGAIN." % leg)
		_drive(r, func() -> bool: return _walk(scene) != null and JsMath.hypot(scene.player.gx - start.x, scene.player.gy - start.y) < 1.0, 400, [])
		check(JsMath.hypot(scene.player.gx - start.x, scene.player.gy - start.y) < 1.0, "leg %d: back at S" % leg)
		# At a walk it goes through.
		_stand(r)
		var went: bool = false
		for k: int in 2500:
			_push(r, goal.x, goal.y, false)
			_step(r)
			if _walk(scene) != w:
				went = true
				break
		check(went, "leg %d: at a walk it reaches the goal" % leg)
		_end(r)


func test_7_6_the_light_stick_hint_comes_once_per_walk_on_touch_with_a_stick_run_and_never_on_keys() -> void:
	for touch: bool in [true, false]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 6)
		r.game.input.using_touch = touch
		r.game.settings.controls.run = "stick"
		var w: WalkStep = _to_walk(r, WALK_IN, 2000, [])
		check(w != null, "the walk begins")
		for k: int in 20:
			_step(r)
		check_eq(_count_of(_noticed(scene), "PUSH LIGHTLY: A FULL PUSH RUNS"), 0, "not before 0.4 s")
		for k: int in 60:
			_step(r)
		check_eq(_count_of(_noticed(scene), "PUSH LIGHTLY: A FULL PUSH RUNS"), 1 if touch else 0, "touch %s: the hint %s" % [str(touch), "once" if touch else "never"])
		for k: int in 120:
			_step(r)
		check_eq(_count_of(_noticed(scene), "PUSH LIGHTLY: A FULL PUSH RUNS"), 1 if touch else 0, "and not again")
		_end(r)


func test_7_6_the_three_rulers_are_three_faces_the_prince_the_marshal_and_the_usurper_under_his_crown() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 6)
	_to_walk(r, WALK_IN, 2000, [])
	check(scene.actors.has("alexios") and scene.actors.has("envoy") and scene.actors.has("envoy2"), "the prince and the two envoys")
	check_eq(scene.actor("alexios").who, "prince", "Alexios IV is the prince")
	check_eq(scene.actor("envoy").who, "bagnaskizMarshal", "the Marshal is Bagnaskiz as the Marshal")
	check(not scene.actors.has("usurper"), "no usurper yet")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return scene.actors.has("usurper"), 40000, []), "the usurper comes after the exit")
	check_eq(scene.actor("usurper").who, "bagnaskizEmperor", "Alexios V wears the pug's face under another crown")
	check(scene.actor("usurper").who != scene.actor("alexios").who, "and is not the prince")
	check_eq(scene.actor("usurper").sprite.self_modulate, Color.hex(0xffd890ff), "tinted")
	_end(r)


# ------------------------------------------------------------------ fit

func test_the_new_cards_notices_and_objectives_of_the_three_scenes_fit_the_view_upright_and_sideways() -> void:
	var cards: Array = [
		["ALEXIOS III FLEES", "ISAAC II IS RESTORED. HIS SON IS CROWNED ALEXIOS IV."],
		["THE MOSQUE", "PILGRIMS TRY TO BURN IT. GREEK NEIGHBOURS DEFEND IT. THE FIRE LASTS TWO DAYS."],
		["NIGHT", "THE VENETIANS TOW THE FIRE SHIPS CLEAR."],
		["JANUARY 1204", "ALEXIOS IV IS STRANGLED. ISAAC II DIES. MOURTZOUPHLOS IS ALEXIOS V."],
		["THE GATES CLOSE", ""],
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
	var notices: Array[String] = [NOT_THAT_WAY, THIS_ONE_TOO, "SHE CANNOT KEEP UP IN THE SMOKE. SLOW DOWN", "PUSH LIGHTLY: A FULL PUSH RUNS"]
	for v: Array in VIEWS:
		for text: String in notices:
			var q: Run = _begin()
			var scene: LogScene = _scene(q, 5, {}, float(v[0]), float(v[1]))
			scene.notice(text, Config.C.yellow)
			for k: int in 3:
				_step(q)
			if float(v[0]) < float(v[1]):
				check(scene.notices_bottom < float(v[1]) * 0.5, "%dx%d: %s keeps the upper half (%.0f px)" % [int(v[0]), int(v[1]), text, scene.notices_bottom])
			_end(q)
	# The objectives, in the HUD's band.
	var objectives: Array = [[4, EXPLORE], [5, CHEST_OBJ], [5, LEAD], [6, WALK_IN], [6, WALK_OUT]]
	for v: Array in VIEWS:
		for o: Array in objectives:
			var q: Run = _begin()
			var scene: LogScene = _scene(q, int(o[0]), {}, float(v[0]), float(v[1]))
			var w: WalkStep = _to_walk(q, str(o[1]), 9000, [])
			if w != null:
				var band: float = scene.hud.text_band_bottom
				check(band < float(v[1]) * 0.45, "%dx%d: %s fits the band (%.0f)" % [int(v[0]), int(v[1]), o[1], band])
			_end(q)


# ------------------------------------------------------------------ the split


## One whole run of each of the three scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## mini-games' seconds, the seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and
## their words, the Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. Run only with SV_SPLIT=1 in the
## environment (SV_ONLY=n for one scene; SV_KNIGHT=1 for the campaign as level 7 has it, armed).
func test_the_split_of_each_scenes_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var only: String = OS.get_environment("SV_ONLY")
	for n: int in [4, 5, 6]:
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

