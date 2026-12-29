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


## The bread seller's street (DECISIONS.md, "The bread seller's street"): a fifth sight off the way.
const SMELLS: String = "SMELL THAT, MAN? BREAD. UP THAT LANE."
const ASKS: String = "SIT, LITTLE ONE. IT IS STILL HOT."
const AFTER: String = "JUST LIKE THAT, MAN? FOR NOTHING?"
const BREAD_KEY: String = "BREAD NOBODY PAID FOR"
const BREAD_CARD: String = "BREAD NOBODY PAID FOR / STILL HOT. SHE DOES NOT ASK WHOSE MAN YOU ARE."


func _ring(scene: StoryScene) -> Variant:
	return (_walk(scene)._def["pointer"] as Callable).call(scene, _walk(scene).w)


func _loaves(scene: StoryScene) -> int:
	var n: int = 0
	for e: Entity in scene.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "loaf":
			n += 1
	return n


func _has_marvel(scene: StoryScene, key: String) -> bool:
	return ((scene.state["book"] as Dictionary)["marvels"] as Array).has(key)


func test_7_4_the_bread_seller_stands_in_the_open_up_a_lane_of_treats_and_is_the_neighbour_of_7_5() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	_to_walk(r, EXPLORE, 2000, [])
	var map: GameMap = scene.world.map
	var baker: Actor = scene.actor("baker")
	var sit: SvProjection.Vec2 = BreadSeller._vec(Ch7.BREAD["sit"])
	var lane: SvProjection.Vec2 = BreadSeller._vec(Ch7.BREAD["lane"])
	check(not map.circle_blocked(baker.gx, baker.gy, 0.35), "she stands on open ground")
	check(not map.circle_blocked(sit.x, sit.y, 1.0), "there is room where he sits")
	check(not scene.world.hides_spot(baker.gx, baker.gy, baker.cull_box, [baker]), "no house hides her")
	check(not scene.world.hides_spot(sit.x, sit.y, Depth.Rect.new(-12, -26, 24, 28)), "nor him, sitting")
	check(sit.x - sit.y < baker.gx - baker.gy - 1.0 and sit.x + sit.y > baker.gx + baker.gy, "he sits beside her on the view, not behind her")
	check(JsMath.hypot(sit.x - baker.gx, sit.y - baker.gy) + Config.STORY.BREAD.RING < Config.STORY.BREAD.ASK, "she has asked him before he can be in the ring")
	var stall: Array = Ch7.BREAD_STALL
	check(map.prop_at(stall[0], stall[1]) != null and map.prop_at(stall[0], stall[1]).kind == "stall", "her stall stands beside her")
	check(not "MXY".contains(str(StoryMaps.STORY_MAPS["city"].rows[stall[1]]).substr(stall[0], 1)), "the map file has none there")
	# Her lane goes on from the Embolos, and its Treats can all be walked, from the Mese to where he sits.
	var forage: Forage = Forage.peek(scene)
	var from: SvProjection.Vec2 = lane
	for q: SvProjection.Vec2 in Ch7.LANE_ARCS + ([sit] as Array[SvProjection.Vec2]):
		check(map.line_clear(from.x, from.y, q.x, q.y, 0.3), "(%.1f, %.1f) to (%.1f, %.1f) is clear" % [from.x, from.y, q.x, q.y])
		if q != sit:
			check(_treat_at(forage, q), "a Treat lies at (%.1f, %.1f)" % [q.x, q.y])
		from = q
	check(absf(lane.x - Ch7.MOB_AT[2].x) < 1.0 and Ch7.MOB_AT[2].y > lane.y, "the neighbour of 7.5 stands in the same street, below the lane")
	check_eq(baker.who, "greek", "her face")
	_end(r)
	var r2: Run = _begin()
	var next: LogScene = _scene(r2, 5)
	check(_drive(r2, func() -> bool: return next.actors.has("defender"), 20000, []), "7.5's neighbour comes")
	check_eq(next.actor("defender").who, "greek", "is the same")
	_end(r2)


func test_7_4_watson_smells_the_bread_once_as_he_comes_by_the_lane_and_nothing_else_happens_to_who_goes_by() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	_to_walk(r, EXPLORE, 2000, [])
	for k: int in 120:
		_step(r)
	check_eq(_count_of(_said(scene), SMELLS), 0, "not at the landing")
	_put(r, 67.5, 48.0, 30)
	check_eq(_count_of(_said(scene), SMELLS), 0, "nor half way up the Embolos")
	_put(r, 67.5, 46.0, 10)
	check_eq(_count_of(_said(scene), SMELLS), 1, "but as he comes to the top of it")
	var wa: Actor = scene.actor("watson")
	var at: Array = scene.said[scene.said.size() - 1]
	check(JsMath.hypot(float(at[1]) - wa.gx, float(at[2]) - wa.gy) < 3.0, "Watson says it")
	_put(r, 80.0, 42.0, 30)
	_put(r, 67.5, 41.0, 30)
	check_eq(_count_of(_said(scene), SMELLS), 1, "once")
	check_eq(_count_of(_said(scene), ASKS), 0, "she asks nothing of who goes by")
	check_eq(_ring(scene), null, "and no ring shows from there")
	_end(r)


func test_7_4_she_gives_a_loaf_only_to_who_lets_go_and_sits_in_the_ring_and_only_once() -> void:
	const B := Config.STORY.BREAD
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	_to_walk(r, EXPLORE, 2000, [])
	var sent: float = _meter(scene, "sentiment")
	var sit: SvProjection.Vec2 = BreadSeller._vec(Ch7.BREAD["sit"])
	_put(r, 67.5, 24.0, 5)
	check_eq(_count_of(_said(scene), ASKS), 0, "from the lane she has not seen him")
	check(_ring(scene) != null and _ring(scene)["open"] == false, "the ring shows, not lit")
	# He stands outside the ring: she asks, and that is all.
	_put(r, sit.x - B.RING - 0.4, sit.y, 240)
	check_eq(_count_of(_said(scene), ASKS), 1, "she asks him to sit, once")
	check(not _has_marvel(scene, BREAD_KEY) and _ring(scene)["open"] == false, "outside the ring he gets nothing")
	# To and fro in the ring without a stop.
	_put(r, sit.x, sit.y, 0)
	for k: int in 360:
		_push(r, sit.x + (0.9 if k % 60 < 30 else -0.9), sit.y, false)
		_step(r)
	check(not _has_marvel(scene, BREAD_KEY), "nor walking about in it")
	# He sits, but not long enough; then gets up; then sits again.
	_put(r, sit.x, sit.y, int(B.SIT * 60) - 8)
	check_eq(_ring(scene)["open"], true, "sitting, the ring is lit")
	check_eq(scene.player.animator.anim, "sit", "he sits down at once")
	check(not _has_marvel(scene, BREAD_KEY), "not yet")
	for k: int in 20:
		_push(r, sit.x - 1.0, sit.y, false)
		_step(r)
	_put(r, sit.x, sit.y, int(B.SIT * 60) - 8)
	check(not _has_marvel(scene, BREAD_KEY), "up and down again, it starts over")
	var eaten: int = _eaten(scene)
	var seen: float = _walk(scene).w.collected
	for k: int in 14:
		_step(r)
	check(_has_marvel(scene, BREAD_KEY), "then the page is his")
	check_eq(_meter(scene, "sentiment") - sent, 3.0, "+3 Sentiment, as any sight")
	check(_drive(r, func() -> bool: return _has_shown(scene, BREAD_CARD), 60, []), "its card")
	check_eq(_loaves(scene), 1, "the loaf lies before him while he reads")
	check(_tap_to_walk(r), "the walk goes on")
	check_eq(_walk(scene).w.collected, seen, "it is none of the sights the walk counts")
	check_eq(_eaten(scene), eaten, "not eaten yet")
	for k: int in int(B.EAT * 60) + 3:
		_step(r)
	check_eq([_loaves(scene), _eaten(scene) - eaten], [0, 1], "he eats it")
	check_eq(_count_of(_said(scene), AFTER), 0, "Watson waits")
	for k: int in int((B.AFTER - B.EAT) * 60) + 3:
		_step(r)
	check_eq(_count_of(_said(scene), AFTER), 1, "and has his word")
	_put(r, sit.x, sit.y, 300)
	check_eq([_meter(scene, "sentiment") - sent, _loaves(scene), _ring(scene), _count_of(_said(scene), AFTER)], [3.0, 0, null, 1], "one loaf, once")
	_end(r)


func test_7_4_the_four_sights_end_the_walk_with_or_without_the_bread_and_never_the_bread() -> void:
	for with_bread: bool in [true, false]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 4)
		var sent: float = _meter(scene, "sentiment")
		_to_walk(r, EXPLORE, 2000, [])
		var spots: Array[SvProjection.Vec2] = _sight_spots(scene)
		for n: int in 3:
			_put(r, spots[n].x, spots[n].y, 2)
			_tap_to_walk(r)
		if with_bread:
			var sit: SvProjection.Vec2 = BreadSeller._vec(Ch7.BREAD["sit"])
			_put(r, sit.x, sit.y, 100)
			_tap_to_walk(r)
			for k: int in 180:
				_step(r)
			check(_has_marvel(scene, BREAD_KEY), "the bread")
			check(_walk(scene) != null and not _has_shown(scene, YOU_MAY_LOOK), "three sights and the bread: the walk goes on")
		_put(r, spots[3].x, spots[3].y, 2)
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _finished(r), 4000, []), "the fourth ends it (bread %s)" % with_bread)
		check_eq(_meter(scene, "sentiment") - sent, 16.0 if with_bread else 13.0, "what it paid (bread %s)" % with_bread)
		check_eq(_has_marvel(scene, BREAD_KEY), with_bread, "in the Book or not")
		check_eq(_flag(scene, "visitedCity"), true, "visitedCity")
		check(_in_order(_beats(scene), [YOU_MAY_LOOK, CUSHION_Z, CUSHION_N, CITY_MEMORY] as Array[String]), "the same exchange")
		_end(r)


func test_7_4_the_autopilot_s_first_choice_keeps_to_the_four_sights_and_its_others_go_up_the_lane() -> void:
	for choice: String in ["first", "last", "random"]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 4)
		r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new(choice, 0.7, "knight", 1.0))
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _finished(r), 40000, []), "%s: the scene finishes" % choice)
		check_eq(_has_marvel(scene, BREAD_KEY), choice != "first", "%s: the bread" % choice)
		check_eq(_count_of(_said(scene), SMELLS), 1, "%s: Watson smells it either way" % choice)
		_metric("7.4 %s" % choice, r, "treats eaten %d" % _eaten(scene))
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


func _alight(r: Run, w: WalkStep) -> bool:
	return w._fire.has(r.scene.world.map.index(floori(r.scene.player.gx), floori(r.scene.player.gy)))


## DECISIONS.md, "The fire never closes on him": it may take his own tile and every tile round him.
func test_7_5_the_fire_that_closes_round_him_throws_him_out_of_it_even_if_he_does_nothing() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 5)
	var w: WalkStep = _to_escort(r)
	check(_drive(r, func() -> bool: return _walk(scene) == w and w._fire_on, 900, []), "the fire has started")
	var map: GameMap = scene.world.map
	var p: Zampano = scene.player
	# Clear ground with a ring of fire round it: he stays while he stands there, and pushing at the flames gets him over them.
	_put(r, 67.5, 46.5, 1)
	w._fire_t = 1e9
	for j: int in range(45, 48):
		for i: int in range(66, 69):
			if i != 67 or j != 46:
				w._ignite(scene, i, j)
	_stand(r)
	for k: int in 120:
		_step(r)
	check(_count_of(_noticed(scene), "HOT!") == 0 and floori(p.gx) == 67 and floori(p.gy) == 46, "nothing while he stands clear")
	var n: int = 0
	while n < 300 and (p.gy > 45.0 or _alight(r, w)):
		_steer(r, 67.5, 40.0, 1.0)
		_step(r)
		n += 1
	check(n < 300, "out over the ring (%.2f, %.2f)" % [p.gx, p.gy])
	check(p.gy < 45.0 and p.gx > 66.0 and p.gx < 69.0, "on the side he pushed to")
	# The whole of what may burn alight, he in the middle of it, the phone on the table.
	_put(r, 67.5, 49.5, 1)
	for j: int in range(int(Ch7.FIRE_WITHIN[1]), int(Ch7.FIRE_WITHIN[3]) + 1):
		for i: int in range(int(Ch7.FIRE_WITHIN[0]), int(Ch7.FIRE_WITHIN[2]) + 1):
			w._ignite(scene, i, j)
	check(_alight(r, w), "his own tile burns")
	_stand(r)
	n = 0
	while n < 900 and _alight(r, w):
		_step(r)
		n += 1
	check(n < 900, "out by himself (%.2f, %.2f after %.1f s)" % [p.gx, p.gy, n / 60.0])
	check_eq(FireWay.clear_from(map, w._fire.tiles(), map.index(floori(w._goal.x), floori(w._goal.y)))[map.index(floori(p.gx), floori(p.gy))], 1,
		"on ground that leads to the courtyard")
	check(p.gy < 45.0, "up to the Mese, not over the flames that close the street (%.2f, %.2f)" % [p.gx, p.gy])
	# And he goes on from there.
	var hot: int = _count_of(_noticed(scene), "HOT!")
	for k: int in 120:
		_step(r)
	check(not _alight(r, w) and _count_of(_noticed(scene), "HOT!") == hot, "and it is over")
	_end(r)


## However near the far side is: the flames laid across the Embolos (FIRE_START, and the marker the fire starts at) stay closed to him, also when
## the fire has shut him in before them.
func test_7_5_shut_in_before_the_flames_that_close_the_street_he_is_not_thrown_over_them() -> void:
	# [where he stands, what has caught fire round him, the way he pushes, the way out]
	for c: Array in [[65.4, 50.5, [[65, 49], [65, 51], [66, 50]], Vector2(-1, 0), Vector2(1, 0)], [67.5, 51.5, [[66, 51], [68, 51], [67, 50]], Vector2(0, 1), Vector2(0, -1)]]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 5)
		var w: WalkStep = _to_escort(r)
		check(_drive(r, func() -> bool: return _walk(scene) == w and w._fire_on, 900, []), "the fire has started")
		check(_drive(r, func() -> bool: return _walk(scene) == w, 900, []), "its card is read")
		scene.pilot = null
		w._fire_t = 1e9
		_put(r, c[0], c[1], 1)
		for q: Array in c[2]:
			w._ignite(scene, q[0], q[1])
		var p: Zampano = scene.player
		var push: Vector2 = c[3]
		for k: int in 300:
			_steer(r, p.gx + push.x * 4.0, p.gy + push.y * 4.0, 1.0)
			_step(r)
			check(p.gx > 64.0 and p.gy < 53.0, "not through (%.2f, %.2f)" % [p.gx, p.gy])
		check(_count_of(_noticed(scene), "HOT!") > 5, "it is hot")
		push = c[4]
		var n: int = 0
		while n < 180 and JsMath.hypot(p.gx - float(c[0]), p.gy - float(c[1])) < 2.0:
			_steer(r, p.gx + push.x * 4.0, p.gy + push.y * 4.0, 1.0)
			_step(r)
			n += 1
		check(n < 180 and not _alight(r, w), "the other way he gets out (%.2f, %.2f)" % [p.gx, p.gy])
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


## The walk out, just begun, the pilot off.
func _way_out(r: Run) -> WalkStep:
	var scene: LogScene = _scene(r, 6)
	_to_walk(r, WALK_IN, 2000, [])
	scene.pilot = r.pilot_on
	var w: WalkStep = _to_walk(r, WALK_OUT, 6000, [])
	scene.pilot = null
	check(w != null, "the walk out begins")
	return w


func _caught(r: Run) -> int:
	return int(r.scene.metrics["caught"])


## Walks along `way` (points) until it is walked, he is stopped or the walk ends; true when all of it was walked.
func _walk_along(r: Run, way: Array, limit: int = 1200) -> bool:
	var before: int = _caught(r)
	var w: WalkStep = _walk(r.scene)
	var leg: int = 0
	for k: int in limit:
		if leg == way.size():
			return true
		if _caught(r) > before or _walk(r.scene) != w:
			return false
		_push(r, float(way[leg][0]), float(way[leg][1]), false)
		_step(r)
		if JsMath.hypot(r.scene.player.gx - float(way[leg][0]), r.scene.player.gy - float(way[leg][1])) < 0.4:
			leg += 1
	return leg == way.size()


## A player who follows the pointer at a walk and turns away from whoever of the axe-men is within `sees` tiles, thinking again every `lag`
## steps: how often he was stopped before he was out (-1: never out).
func _player_out(r: Run, w: WalkStep, sees: float, lag: int) -> int:
	var scene: LogScene = r.scene
	_behind = 0.0
	var aim: Array[float] = [0.0, 0.0]
	for t: int in 6000:
		if _has_shown(scene, "NIGHT"):
			return _caught(r)
		if _walk(scene) != w:
			_step(r)
			continue
		var p: Zampano = scene.player
		_behind = maxf(_behind, _envoys_behind(scene))
		if t % lag == 0:
			var at: SvProjection.Vec2 = ((w._def["pointer"] as Callable).call(scene, w.w) as Dictionary)["at"]
			var l: float = JsMath.max(0.01, JsMath.hypot(at.x - p.gx, at.y - p.gy))
			aim = [(at.x - p.gx) / l, (at.y - p.gy) / l]
			for a: Actor in scene.actors.values():
				var d: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
				if a.hostile and d < sees:
					aim[0] -= (a.gx - p.gx) / d * 1.6 * (sees - d) / sees
					aim[1] -= (a.gy - p.gy) / d * 1.6 * (sees - d) / sees
		_push(r, p.gx + aim[0] * 3.0, p.gy + aim[1] * 3.0, false)
		_step(r)
	return -1


## How far from him the farther envoy is, and the most of it on the last `_player_out`.
var _behind: float = 0.0
func _envoys_behind(scene: LogScene) -> float:
	var far: float = 0.0
	for n: String in ["envoy", "envoy2"]:
		far = maxf(far, JsMath.hypot(scene.actor(n).gx - scene.player.gx, scene.actor(n).gy - scene.player.gy))
	return far


func _posts_kept(scene: LogScene) -> bool:
	for d: Dictionary in Ch7.WAY_OUT["bars"] + Ch7.WAY_OUT["posts"]:
		var post: SvProjection.Vec2 = AxeMen._post(d)
		var a: Actor = scene.actor(d["name"])
		if JsMath.hypot(a.gx - post.x, a.gy - post.y) > 0.6:
			return false
	return true


const LIBRARY: Array = [[14.4, 4.5], [15.3, 6.8]]
const GARDEN: Array = [[14.4, 4.5], [16.8, 7.4], [18.5, 10.6], [18.9, 12.9]]


func test_7_6_running_in_puts_him_back_at_the_door_and_running_out_at_the_last_doorway_never_at_the_door_he_makes_for() -> void:
	# [the walk, what he had walked, where he is put back]
	for c: Array in [["in", [], [7.5, 28.5]], ["out", [], [7.5, 8.5]], ["out", LIBRARY, [15.5, 4.5]], ["out", GARDEN, [18.5, 11.0]]]:
		var r: Run = _begin()
		var w: WalkStep = null
		if c[0] == "in":
			_scene(r, 6)
			w = _to_walk(r, WALK_IN, 2000, [])
		else:
			w = _way_out(r)
		var scene: LogScene = r.scene
		var what: String = "%s, %d legs on" % [c[0], (c[1] as Array).size()]
		check(_walk_along(r, c[1]), "%s: there" % what)
		for k: int in 90:
			_push(r, scene.player.gx, scene.player.gy - (3.0 if c[0] == "in" else -3.0), true)
			_step(r)
			if float(scene.metrics["ran"]) > 0.0:
				break
		check_eq(scene.metrics["ran"], 1.0, "%s: running is counted" % what)
		_stand(r)
		_drive(r, func() -> bool: return _walk(scene) == w, 400, [])
		check(_has_shown(scene, YOU_RAN), "%s: ENVOYS DO NOT RUN. AGAIN." % what)
		check(_walk(scene) == w and JsMath.hypot(scene.player.gx - float(c[2][0]), scene.player.gy - float(c[2][1])) < 0.5,
			"%s: back at %s (%.1f, %.1f)" % [what, str(c[2]), scene.player.gx, scene.player.gy])
		if c[0] == "in":
			for k: int in 900:
				_push(r, scene.marker("4").x, scene.marker("4").y, false)
				_step(r)
				if _walk(scene) != w:
					break
			check(_walk(scene) != w, "in: at a walk he goes through")
		else:
			check(_posts_kept(scene), "%s: the axe-men are at their posts again" % what)
			check(_player_out(r, w, 2.2, 18) >= 0, "%s: at a walk he goes through" % what)
		_end(r)


func test_7_6_the_axe_men_are_part_of_the_room_until_the_words_are_said_and_again_when_he_is_out() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 6)
	_to_walk(r, WALK_IN, 2000, [])
	var harmless: Callable = func() -> bool: return scene.actors.values().all(func(a: Actor) -> bool: return not a.hostile)
	scene.pilot = r.pilot_on
	var quiet: Array = [true]
	var w: Array = [null]
	_drive(r, func() -> bool:
		w[0] = _walk(scene)
		if w[0] != null and w[0]._def["objective"] == WALK_OUT:
			return true
		quiet[0] = quiet[0] and harmless.call()
		return false, 6000, [])
	check(quiet[0], "nobody stops him on the way in or during the words")
	# In plain sight, those of the rooms (the ones in the openings stand between the wall's blocks, which cover a part of them).
	var men: Array[Entity] = []
	for a: Actor in scene.actors.values():
		men.append(a)
	for n: String in ["b0", "b1", "b2", "a0", "a1", "a2", "a3", "a4"]:
		check(scene.actors.has(n), "%s stands there from the start" % n)
		var a: Actor = scene.actor(n)
		var post: SvProjection.Vec2 = AxeMen._post((Ch7.WAY_OUT["bars"] + Ch7.WAY_OUT["posts"]).filter(func(d: Dictionary) -> bool: return d["name"] == n)[0])
		check(not scene.world.map.circle_blocked(post.x, post.y, 0.2), "%s has room" % n)
		check(n.begins_with("b") or not scene.world.hides_spot(post.x, post.y, a.cull_box, men), "%s is in plain sight" % n)
	_drive(r, func() -> bool: return _has_shown(scene, "NIGHT"), 6000, [])
	check(harmless.call(), "nor once he is out")
	for a: Actor in scene.actors.values():
		if a.who == "varangian":
			check_eq(a.behavior.get("kind"), "idle", "they stand still behind him")
	for n: String in ["envoy", "envoy2"]:
		var a: Actor = scene.actor(n)
		check(JsMath.hypot(a.gx - scene.player.gx, a.gy - scene.player.gy) < 5.0, "%s came out with him" % n)
	_end(r)


func test_7_6_the_carpet_and_the_halls_side_openings_are_shut_to_a_walk() -> void:
	for x: float in [1.5, 4.0, 7.5, 10.0, 13.5]:
		var r: Run = _begin()
		_way_out(r)
		check(not _walk_along(r, [[x, 8.8], [x, 14.0]]) and _caught(r) == 1, "down the hall at %.1f: stopped" % x)
		check(r.scene.player.gy < 11.0, "before he is past them (%.1f)" % r.scene.player.gy)
		_end(r)
	# [the opening, where he stands before it, through it]
	for c: Array in [["b0", [15.4, 10.9], [12.8, 10.9]], ["b0", [15.4, 11.6], [12.8, 11.6]], ["b1", [15.4, 17.5], [12.8, 17.5]],
			["b1", [15.4, 18.6], [12.8, 18.6]], ["b2", [15.4, 24.5], [12.8, 24.5]], ["b2", [15.4, 25.6], [12.8, 25.6]]]:
		var r: Run = _begin()
		_way_out(r)
		# Only the one who bars it: the rooms' own are held at their posts by sending them off the way.
		for d: Dictionary in Ch7.WAY_OUT["posts"]:
			r.scene.actor(d["name"]).set_grid_position(2.0, 27.5)
		_put(r, float(c[1][0]), float(c[1][1]), 1)
		check(not _walk_along(r, [c[2]], 200) and _caught(r) == 1, "%s at %s: stopped" % [c[0], str(c[1])])
		check(r.scene.player.gx > 14.0 or _walk(r.scene) == null, "%s: not through" % c[0])
		_end(r)


func test_7_6_caught_while_running_costs_one_retry_at_the_last_safe_doorway() -> void:
	var r: Run = _begin()
	var w: WalkStep = _way_out(r)
	var scene: LogScene = r.scene
	_step(r)
	# Caught on the very step over the first threshold, before the next doorway has been earned.
	scene.player.set_grid_position(15.1, 4.5)
	scene.player.running = true
	scene.actor("a0").set_grid_position(15.1, 4.5)
	_step(r)
	check_eq(_caught(r), 1, "caught by the axe-man")
	check_eq(scene.metrics["ran"], 0.0, "the same step cannot fail twice")
	check(_drive(r, func() -> bool: return _walk(scene) == w, 400), "back to the walk")
	check(_has_shown(scene, "THE AXES CROSS") and not _has_shown(scene, YOU_RAN), "one failure card")
	check_eq(scene.metrics["restarts"], 1.0, "one reset")
	check(JsMath.hypot(scene.player.gx - 7.5, scene.player.gy - 8.5) < 0.5, "back before the threshold")
	_end(r)


func test_7_6_who_stays_is_stopped_and_starts_again_at_the_last_doorway_and_they_let_him_nearer_each_time() -> void:
	# [what he had walked, where he starts again, the most seconds he may stand]
	for c: Array in [[[], [7.5, 8.5], 20.0], [GARDEN, [18.5, 11.0], 6.0]]:
		var r: Run = _begin()
		var w: WalkStep = _way_out(r)
		var scene: LogScene = r.scene
		check(_walk_along(r, c[0]), "there")
		_stand(r)
		var t: int = 0
		while _caught(r) == 0 and t < 1500:
			_step(r)
			t += 1
		check_eq(_caught(r), 1, "he stood there: stopped")
		check(t / 60.0 > 1.0 and t / 60.0 < float(c[2]), "after %.1f s" % (t / 60.0))
		_drive(r, func() -> bool: return _walk(scene) == w, 400, [])
		check(_has_shown(scene, "THE AXES CROSS / BACK TO THE LAST DOORWAY. KEEP WALKING."), "the card: %s" % str(_shown(scene)))
		check(JsMath.hypot(scene.player.gx - float(c[1][0]), scene.player.gy - float(c[1][1])) < 0.5, "back at %s" % str(c[1]))
		check(_posts_kept(scene), "and they at their posts")
		for n: String in ["envoy", "envoy2"]:
			var a: Actor = scene.actor(n)
			check(JsMath.hypot(a.gx - scene.player.gx, a.gy - scene.player.gy) < 2.5, "%s beside him" % n)
		# They wait for him to come near again, whoever had left his post.
		for k: int in 60:
			_step(r)
		for d: Dictionary in Ch7.WAY_OUT["posts"]:
			if not d.has("late"):
				var a: Actor = scene.actor(d["name"])
				check(JsMath.hypot(a.gx - float(d["at"][0]), a.gy - float(d["at"][1])) < 0.1, "%s waits" % d["name"])
		_end(r)
	var guards: AxeMen = AxeMen.new(Ch7.WAY_OUT)
	var r: Run = _begin()
	_way_out(r)
	var was: float = guards._notice
	guards.back(r.scene)
	guards.back(r.scene)
	check_near(guards._notice, was * Config.STORY.AXE_MEN.EASE * Config.STORY.AXE_MEN.EASE, "nearer each time")
	check(Config.STORY.AXE_MEN.EASE < 1.0, "really nearer")
	_end(r)


func test_7_6_steering_round_them_goes_out_on_every_difficulty_and_only_following_the_arrow_does_not() -> void:
	for level: String in Config.DIFFICULTIES:
		check(Config.STORY.AXE_MEN.SPEED * float(Config.DIFFICULTY.LEVELS[level]["FOE_SPEED"]) < Config.PLAYER.WALK_SPEED * 0.7, "%s: slower than his walk" % level)
		for c: Array in [[3.0, 12], [2.2, 18]]:
			var r: Run = _begin()
			r.game.difficulty = level
			var w: WalkStep = _way_out(r)
			var stops: int = _player_out(r, w, c[0], c[1])
			check(stops >= 0 and stops <= 3, "%s, sees %.1f: out, stopped %d times" % [level, c[0], stops])
			check_eq(r.scene.metrics["ran"], 0.0, "%s: without running" % level)
			check(_behind < 5.0, "%s, sees %.1f: the envoys kept up (%.1f)" % [level, c[0], _behind])
			_end(r)
	var r2: Run = _begin()
	var w2: WalkStep = _way_out(r2)
	var blind: int = _player_out(r2, w2, 0.01, 12)
	check(blind >= 1, "who looks only at the arrow is stopped (%d)" % blind)
	_end(r2)


func test_7_6_the_pointer_names_the_rooms_and_the_pilot_walks_through_them_without_a_run() -> void:
	for level: String in Config.DIFFICULTIES:
		var r: Run = _begin()
		r.game.difficulty = level
		var w: WalkStep = _way_out(r)
		var scene: LogScene = r.scene
		scene.pilot = r.pilot_on
		var names: Array = []
		var rooms: Dictionary = {}
		var speeds: Dictionary = {}
		var behind: float = 0.0
		for k: int in 6000:
			if _has_shown(scene, "NIGHT"):
				break
			if _walk(scene) == w:
				var label: String = str(((w._def["pointer"] as Callable).call(scene, w.w) as Dictionary)["label"])
				if names.has(label) and names[-1] != label:
					# Again only when they had driven him well back into the room before.
					var left: float = (Ch7.WAY_OUT["ways"][names.find(label)] as Dictionary)["left_y"]
					check(scene.player.gy < left, "%s: %s again at (%.1f, %.1f)" % [level, label, scene.player.gx, scene.player.gy])
					names.resize(names.find(label) + 1)
				elif not names.has(label):
					names.append(label)
				for d: Dictionary in Ch7.WAY_OUT["posts"]:
					var b: Dictionary = scene.actor(d["name"]).behavior
					if b.get("kind") == "goto":
						speeds[b["speed"]] = true
				behind = maxf(behind, _envoys_behind(scene))
				if scene.player.gx > 14.8:
					rooms["library" if scene.player.gy < 10.0 else ("garden" if scene.player.gy > 13.0 and scene.player.gy < 20.0 else ("hall" if scene.player.gy > 21.0 else "between"))] = true
			_step(r)
		check(_has_shown(scene, "NIGHT"), "%s: the pilot is out" % level)
		check_eq(names, ["THE SIDE DOOR", "THE GARDEN", "THE FAR HALL", "THE DOOR"], "%s: the way, room by room" % level)
		for room: String in ["library", "garden", "hall"]:
			check(rooms.has(room), "%s: through the %s" % [level, room])
		check_eq(speeds.keys(), [Config.STORY.AXE_MEN.SPEED * float(Config.DIFFICULTY.LEVELS[level]["FOE_SPEED"])], "%s: they step at its pace" % level)
		check(behind < 5.0, "%s: the envoys come round the wall after him (%.1f)" % [level, behind])
		check_eq(scene.metrics["ran"], 0.0, "%s: it never runs" % level)
		check(_caught(r) <= 2, "%s: stopped %d times" % [level, _caught(r)])
		check_eq(_count_of(_noticed(scene), "THE CARPET IS SHUT. BY THE SIDE DOOR!"), 1, "%s: told once" % level)
		_end(r)


## What the arrow shows now: [its name, where].
func _arrow(r: Run, w: WalkStep) -> Array:
	var q: Dictionary = (w._def["pointer"] as Callable).call(r.scene, w.w)
	return [q["label"], [q["at"].x, q["at"].y]]


## DECISIONS.md, "The arrow goes by the room he is in: 7.6". The farthest he had come to stays where he starts again; the arrow does not.
func test_7_6_put_back_from_the_last_stretch_the_arrow_leads_round_again_and_out() -> void:
	# [how he is put back, how far a careful player sees, how slowly he thinks again]
	for c: Array in [["ran", 3.0, 12], ["stopped", 2.2, 18]]:
		var r: Run = _begin()
		var w: WalkStep = _way_out(r)
		var scene: LogScene = r.scene
		for q: Array in [[15.5, 4.5], [18.5, 13.0], [18.5, 21.0], [16.5, 27.6]]:
			_put(r, q[0], q[1], 2)
		check_eq(_arrow(r, w), ["THE DOOR", [7.5, 28.5]], "%s: on the last stretch, the door" % c[0])
		if c[0] == "stopped":
			scene.actor("b2").set_grid_position(scene.player.gx + 0.2, scene.player.gy)
		for k: int in 90:
			if c[0] == "ran":
				_push(r, scene.player.gx - 3.0, scene.player.gy, true)
			_step(r)
			if _walk(scene) != w:
				break
		check_eq([scene.metrics["ran"], _caught(r)], [1.0, 0] if c[0] == "ran" else [0.0, 1], "%s" % c[0])
		_stand(r)
		_drive(r, func() -> bool: return _walk(scene) == w, 600, [])
		check(JsMath.hypot(scene.player.gx - 18.5, scene.player.gy - 20.0) < 0.5, "%s: back at the last doorway" % c[0])
		check_eq(_arrow(r, w), ["THE DOOR", [16.0, 27.5]], "%s: and the arrow with him, round by the open end" % c[0])
		var had: int = _caught(r)
		var out: int = _player_out(r, w, c[1], c[2])
		check(out >= 0 and out - had <= 3, "%s: he follows it round them and out (stopped %d more times)" % [c[0], out - had])
		_end(r)


func test_7_6_wherever_he_turns_back_the_arrow_shows_the_way_on_from_there_and_never_an_opening_they_bar() -> void:
	var r: Run = _begin()
	var w: WalkStep = _way_out(r)
	var p: Zampano = r.scene.player
	check_eq(_arrow(r, w)[0], "THE SIDE DOOR", "on the carpet")
	for q: Array in [[15.5, 4.5], [18.5, 13.0], [18.5, 21.0], [16.5, 27.6]]:
		_put(r, q[0], q[1], 2)
	# He had come to the last stretch. [where he is, the way on]
	for c: Array in [[[7.5, 8.5], "THE SIDE DOOR"], [[13.5, 4.5], "THE SIDE DOOR"], [[13.5, 11.0], "THE SIDE DOOR"], [[15.5, 4.5], "THE GARDEN"], [[21.0, 10.0], "THE GARDEN"], [[18.5, 13.0], "THE FAR HALL"],
			[[15.2, 18.0], "THE FAR HALL"], [[18.5, 21.0], "THE DOOR"], [[15.2, 25.0], "THE DOOR"]]:
		p.set_grid_position(c[0][0], c[0][1])
		check_eq(_arrow(r, w)[0], c[1], "turned back to %s" % str(c[0]))
		check(_arrow(r, w)[1] != [7.5, 28.5], "%s: not straight to the door" % str(c[0]))
	for q: Array in [[16.0, 27.5], [14.5, 28.0], [12.0, 27.5], [12.0, 22.0], [3.0, 13.0]]:
		p.set_grid_position(q[0], q[1])
		check_eq(_arrow(r, w), ["THE DOOR", [7.5, 28.5]], "in the hall beyond the bars, or by its open end: the door (%s)" % str(q))
	# A step or two back over a doorway's line, round one of them: the arrow stays.
	for c: Array in [[[18.5, 11.2], "THE FAR HALL"], [[18.5, 19.4], "THE DOOR"]]:
		p.set_grid_position(c[0][0], c[0][1])
		check_eq(_arrow(r, w)[0], c[1], "still in the doorway at %s" % str(c[0]))
	p.set_grid_position(16.0, 26.3)
	check_eq(_arrow(r, w), ["THE DOOR", [7.5, 28.5]], "nor by the open end")
	# Straight along the arrow from anywhere in the side rooms: not through the hall's wall, but by its open end (slipping down the wall the last
	# bit, below the opening they bar).
	var map: GameMap = r.scene.world.map
	var tried: int = 0
	for j: int in map.height:
		for i: int in range(15, map.width):
			if not map.is_walkable(i, j):
				continue
			for d: Array in [[0.1, 0.1], [0.9, 0.1], [0.5, 0.5], [0.1, 0.9], [0.9, 0.9]]:
				p.set_grid_position(i + d[0], j + d[1])
				var at: Array = _arrow(r, w)[1]
				tried += 1
				if at[0] < 14.5:
					var y: float = p.gy + (at[1] - p.gy) * (p.gx - 14.5) / (p.gx - at[0])
					if y < 26.0:
						check(false, "from (%.1f, %.1f) the arrow leads through the wall at y %.1f" % [p.gx, p.gy, y])
	check(tried > 600, "%d places" % tried)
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
		# And on the way out, once more.
		r = _begin()
		r.game.settings.controls.run = "stick"
		_way_out(r)
		var before: int = _count_of(_noticed(r.scene), "PUSH LIGHTLY: A FULL PUSH RUNS")
		r.game.input.using_touch = touch
		for k: int in 80:
			_step(r)
		check_eq(_count_of(_noticed(r.scene), "PUSH LIGHTLY: A FULL PUSH RUNS") - before, 1 if touch else 0, "out, touch %s" % str(touch))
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
		["BREAD NOBODY PAID FOR", "STILL HOT. SHE DOES NOT ASK WHOSE MAN YOU ARE."],
		["THE MOSQUE", "PILGRIMS TRY TO BURN IT. GREEK NEIGHBOURS DEFEND IT. THE FIRE LASTS TWO DAYS."],
		["NIGHT", "THE VENETIANS TOW THE FIRE SHIPS CLEAR."],
		["JANUARY 1204", "ALEXIOS IV IS STRANGLED. ISAAC II DIES. MOURTZOUPHLOS IS ALEXIOS V."],
		["THE GATES CLOSE", ""],
		["YOU RAN", "ENVOYS DO NOT RUN. AGAIN."],
		["THE AXES CROSS", "BACK TO THE LAST DOORWAY. KEEP WALKING."],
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
	var notices: Array[String] = [NOT_THAT_WAY, THIS_ONE_TOO, "SHE CANNOT KEEP UP IN THE SMOKE. SLOW DOWN", "PUSH LIGHTLY: A FULL PUSH RUNS",
		"THE CARPET IS SHUT. BY THE SIDE DOOR!"]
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

