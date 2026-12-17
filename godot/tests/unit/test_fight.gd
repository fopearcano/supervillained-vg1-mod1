extends TestCase
## Godot-only (no TS test covers src/story/walk/combat.ts: the fight rules' tests are phase 08's): the fights inside a
## walk (Combat, godot/src/story/walk/combat.gd, drawn by CombatMarkers, godot/src/entities/markers/combat_markers.gd,
## driven by the walk and its autopilot) against the TS's, fixtures of area `fight`
## (scripts/godot/dump/fight.dump.ts: a StoryScene over the booted game with a test chapter of the run's level, resized
## 216 x 400 and entered by hand, its script built from a spec with the real factories; Math.random counted from the
## run's seed, as SvRandom counts it here). Each run's script is built here from the fixture's spec with the Godot
## factories (S.stage, S.walk, S.card), the campaign given the `knight` ability for a knight's run, the game's
## difficulty set for it, each step stepped as the dump steps it (the recorded inputs first: the move, RUN and the
## shield as the input's override, the presses as triggers; then input.update, scene.update, scene.render), and
## compared as a trace (README, section 6): the discrete channels exactly (the draws, the running step's kind, the walk's
## count, his state, clip, facing and shield, the fight's hearts, routed, need, won, shield, tolls, the next cut-off
## line, its tricks and tolls, what has been told (in order), the waiting line, the piles' flags and depth, each foe's label,
## hostility, behaviour, tint, clip and its rate and his fight state (HP, max, wind-up time, routed, the rush's phase
## and blow, the trick's phase and piles left, the toll's phase), each foe's facing as the Dir8 it is drawn in, the notices, the sounds, the says and notices with
## their colours, the card, the HUD's objective and mode, the metrics, the meters, the markers' instruction counts),
## the `near` channels within 1e-6 (each foe's lane, spot and target, or target and stand, the swing's angle, the
## particles' bursts of the step: where and how many), the
## continuous values within 1e-6 (his place, the camera's place and shake, the fight's swing, bark ring,
## invulnerability, cooldowns, shield pulse and the trick lines' wait, each foe's place, stun, cooldown, wind-up and his
## move's timer, the piles' places, the sums of the markers' instructions), and every SNAP steps the markers'
## Graphics whole (as test_walk_markers.gd compares them: an ellipse as `ellipse_points` of the fixture's, within
## check_near's tolerance). The runs (fight/run_*): bark2 (2.3's first fight, not knighted: the SWORD and SHIELD
## notices, a knockdown, barked off), parry (2.3's second: squires who parry, a knockdown, blocks, a tap and a hold of
## the shield, the bash, parried blows), cutoff (Jack: a run down, a run dodged and winded, a tap of the shield kept up
## by the run coming, blocked), trick (Watson: a pile, a yuck and his line after the gap, a trick stopped, one foiled,
## barked off; level 4: SWORD and SHIELD say nothing), toll (Bagnaskiz: stopped, foiled, taken twice, struck off with
## his own line), keep (`keepRouted` over a knockdown), squire (SQUIRE: more hearts, slower swings, the knockdown
## forgiven), cost (`swordCost` and its text once), pilot_parry and pilot_cutoff (the Autopilot); and the edges a mutation
## check found missing: edge (the bark's radius exactly and a hair past it, its cooldown, the sword's aim), cutoff_two (a
## run through him while he is just hit), toll_closed (the quota met during a toll), and in trick a pile entered while
## just hit, the yuck's line held by the gap alone, the foiled line dropped by the rout; and those the review's mutation
## check found missing: cutoff_down (not knighted, no rout lines: the default line, a knockdown by runs with the lane's
## card, the routed lad back without keepRouted, the cut-off lines past their end, a run's knockdown while the lad
## swings), cutoff_down_knight (the knight's lane card), leash and radius (a cutter and a toll-taker past the fight's
## leash, a cutter out of its radius: no run-up, no toll), mixed_trick and mixed_toll (a cutter with a trickster or a
## toll-taker: one bully move at a time, the knight's trick notice, ending mid-squat and mid-take). After its last step every
## run is compared once more after `runner.stop()` (what StoryScene.exit does first: Combat.stop). The edges no input of
## the runs reaches exactly are direct cases on a real scene: a swing due before, with or after a run (the shield turns
## to the first), a run coming close by (the shield turns to it), a pile met while he is down (not stepped), where a
## blow lands, a trot out of time ('abort'), a toll whose store is gone (foiled), a pile entered at its very middle
## (pushed back the way he came), a run-up held back by a toll alone, a squat and a take ended by a knockdown, a run's
## knockdown stopping the step, the stop ending a red flash and lowering the shield, the bash's reach, a run-up turning
## him down the lane, a waiting line dropped by a knockdown, a swing's bounce.
## Also: `markers` (each drawing alone, its edges: lanes empty and past their fill's bounds, tethers too short for a
## dot, pips with half hearts, shields round the compass) and the TS's throws (a foe that cuts across and tricks, a
## toll and another move, two tolls).

const SCRATCH: String = "user://test-storage/fight/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const DT: float = 1.0 / 60.0
## The view the dump lays its scenes out for.
const W: float = 216
const H: float = 400
## A run's Graphics compared whole every SNAP steps (the dump's).
const SNAP: int = 30
const CAST: Array[String] = ["zampano", "zampanoKnight", "jack", "pilgrim", "knight", "watson", "bagnaskiz"]
## The discrete record's channels (the dump's CHANNELS), and those compared within EPS (NEAR).
const CHANNELS: Array[String] = ["draws", "kind", "walk", "player", "fight", "foes", "faces", "notices", "sounds", "calls",
	"card", "hud", "metrics", "meters", "gfx"]
const NEAR: Array[String] = ["geo", "bursts"]

var _bank_was: String = ""


## The AudioEngine with its `play` calls written down (the dump wraps `game.audio.play` the same way).
class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


## The particles with their bursts written down (the dump wraps `scene.particles.burst`): [x, y, count].
class LogParticles extends Particles:
	var bursts: Array = []

	func burst(x: float, y: float, o: Dictionary) -> void:
		bursts.append([x, y, float(o["count"])])
		super.burst(x, y, o)


## A scene whose says, notices and particles' bursts are written down (the dump wraps them).
class LogScene extends StoryScene:
	var calls: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)
		# (No stage yet: the particles are put in the world's fx layer by the first one.)
		var old: Particles = particles
		particles = LogParticles.new()
		old.free()

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		calls.append(["say", text, color])
		super.say(text, at, color)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		calls.append(["notice", text, color, delay])
		super.notice(text, color, delay)


## Hooks writing their names into `fired`.
class Hooks extends StoryHooks:
	var fired: Array

	func _init(p_fired: Array) -> void:
		fired = p_fired

	func on_finished(_scene: StoryScene) -> void:
		fired.append("finished")

	func on_menu(_scene: StoryScene) -> void:
		fired.append("menu")


## drawShield's stand-in (Zampano: gx, gy and a Dir8 facing).
class ShieldStandIn extends RefCounted:
	var gx: float
	var gy: float
	var facing: String

	func _init(p_gx: float, p_gy: float, p_facing: String) -> void:
		gx = p_gx
		gy = p_gy
		facing = p_facing


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin(bank: String = "") -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(bank if bank != "" else _bank_was)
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


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here, with the scene's world.
static func _free_scene(scene: StoryScene) -> void:
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## `got` against `want` (a decoded fixture value): numbers within `eps` (exactly when 0), the rest equal, arrays and
## dictionaries walked (keys in the same order). The first difference ("" when none).
static func _diff(got: Variant, want: Variant, at: String, eps: float = 0.0) -> String:
	if want is float or want is int:
		if not (got is float or got is int):
			return "%s: expected the number %s, got %s" % [at, str(want), str(got)]
		var a: float = float(got)
		var b: float = float(want)
		var same: bool = (is_nan(a) and is_nan(b)) or (JsNumber.raw(a) == JsNumber.raw(b) if eps == 0.0 else absf(a - b) <= eps or a == b)
		return "" if same else "%s: expected %s (%s), got %s (%s)" % [at, String.num(b, 17), JsNumber.bits(b), String.num(a, 17),
			JsNumber.bits(a)]
	if want is Array:
		if not (got is Array) or (got as Array).size() != (want as Array).size():
			return "%s: expected %s, got %s" % [at, str(want), str(got)]
		for k: int in (want as Array).size():
			var d: String = _diff(got[k], want[k], "%s[%d]" % [at, k], eps)
			if d != "":
				return d
		return ""
	if want is Dictionary:
		if not (got is Dictionary) or (got as Dictionary).keys() != (want as Dictionary).keys():
			return "%s: expected the keys %s, got %s" % [at, str((want as Dictionary).keys()),
				str((got as Dictionary).keys()) if got is Dictionary else str(got)]
		for key: Variant in want:
			var d: String = _diff(got[key], want[key], "%s.%s" % [at, key], eps)
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: expected %s, got %s" % [at, str(want), str(got)]
	return ""


## A fixture's value with every {x, y} as a Vec2 (dictionaries and arrays copied, key order kept).
static func _points(v: Variant) -> Variant:
	if v is Dictionary:
		var dct: Dictionary = v
		if dct.size() == 2 and dct.has("x") and dct.has("y"):
			return SvProjection.Vec2.new(float(dct["x"]), float(dct["y"]))
		var out: Dictionary = {}
		for key: Variant in dct:
			out[key] = _points(dct[key])
		return out
	if v is Array:
		var arr: Array = []
		for x: Variant in v:
			arr.append(_points(x))
		return arr
	return v


## Builds a step from its spec with the Godot factories; a walk is noted in `walks`.
static func _build(spec: Array, walks: Array) -> Step:
	var a: Array = spec.slice(1)
	match str(spec[0]):
		"stage":
			return S.stage(a[0], _points(a[1]) if a.size() > 1 else [], _points(a[2]) if a.size() > 2 else {})
		"card":
			return S.card(a[0], a[1], a[2])
		"walk":
			var s: Step = S.walk(_points(a[0]))
			walks.append(s)
			return s
	push_error("no step %s" % str(spec[0]))
	return null


## The dump's test chapter (level `number`, no bullies at the treats) and its one sub-level, whose script is `script`.
static func _chapter_of(number: int, script: Callable) -> CampaignTypes.ChapterDef:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION", script)
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = number
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	chapter.raiders = []
	return chapter


# ------------------------------------------------------------------ the runs

func test_the_first_fight_of_2_3_barked_off_after_a_knockdown_as_the_ts() -> void:
	_run("bark2")


func test_the_squires_who_parry_blocks_and_a_knockdown_as_the_ts() -> void:
	_run("parry")


func test_jack_cutting_across_run_down_dodged_and_blocked_as_the_ts() -> void:
	_run("cutoff")


func test_watsons_dirty_trick_a_pile_a_yuck_stopped_and_foiled_as_the_ts() -> void:
	_run("trick")


func test_bagnaskizs_toll_stopped_foiled_and_taken_twice_as_the_ts() -> void:
	_run("toll")


func test_keep_routed_over_a_knockdown_as_the_ts() -> void:
	_run("keep")


func test_squire_forgives_the_knockdown_as_the_ts() -> void:
	_run("squire")


func test_the_sword_cost_and_its_text_once_as_the_ts() -> void:
	_run("cost")


func test_the_autopilot_through_the_parry_fight_as_the_ts() -> void:
	_run("pilot_parry")


func test_the_autopilot_through_a_cut_off_without_a_shield_as_the_ts() -> void:
	_run("pilot_cutoff")


## The edges a mutation check found the runs missing: standing foes exactly at the bark's radius (hit) and a hair past it
## (not), one in the sword's aim but out of its reach (he turns to it), barks pressed while it cools down (refused).
func test_the_bark_s_radius_and_cooldown_and_the_sword_s_aim_at_their_edges_as_the_ts() -> void:
	_run("edge")


## A second run reaching him while he is just hit goes through him: a miss (winded), not a blow.
func test_a_run_through_him_while_he_is_just_hit_is_a_miss_as_the_ts() -> void:
	_run("cutoff_two")


## A toll under way when he meets the quota: the store is no longer spare, it closes, he gives up.
func test_a_toll_closed_by_the_quota_met_as_the_ts() -> void:
	_run("toll_closed")


## The review's edges. Not knighted, no rout lines, one heart: a lad barked off (the default line), runs stood in to
## knockdowns (the lane's card), the routed lad back (no keepRouted), the cut-off lines past their end.
func test_run_down_to_a_knockdown_and_everyone_back_as_the_ts() -> void:
	_run("cutoff_down")


## A knight run down to a knockdown: the lane's card with the shield.
func test_a_knight_run_down_to_a_knockdown_as_the_ts() -> void:
	_run("cutoff_down_knight")


## Past the fight's leash from their homes (7.9's toll has one): no run-up, no toll.
func test_no_run_up_and_no_toll_past_the_leash_as_the_ts() -> void:
	_run("leash")


## Out of the fight's radius: no run-up.
func test_no_run_up_out_of_the_radius_as_the_ts() -> void:
	_run("radius")


## A cutter and a trickster (a knight, level 4): the trick waits for a run, a run-up for the trick, the knight's trick
## notice; it ends mid-squat (the stop ends the squat).
func test_a_run_and_a_trick_one_at_a_time_as_the_ts() -> void:
	_run("mixed_trick")


## A cutter and a toll-taker: the toll waits for a run; it ends mid-take (the stop ends the take).
func test_a_run_and_a_toll_one_at_a_time_as_the_ts() -> void:
	_run("mixed_toll")


func _run(run_name: String) -> void:
	var fx: Dictionary = Fixtures.load("fight/run_" + run_name)
	var lay: Dictionary = Fixtures.load("fight/run_%s_cont" % run_name)
	var bin: PackedFloat64Array = Fixtures.doubles("fight/run_%s_cont.bin" % run_name)
	check_eq(bin.size(), int(lay["moves"]) + int(lay["values"]), "the binary's doubles")
	var game: Game = _begin(str(fx["bank"]))
	game.difficulty = str(fx["difficulty"])
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	SvRandom.seed(int(fx["seed"]))
	var walks: Array = []
	var fired: Array = []
	var state: Dictionary = CampaignRules.new_campaign()
	if fx["knight"]:
		(state["abilities"] as Array).append("knight")
	var spec: Array = fx["script"]
	var script: Callable = func() -> Array:
		var out: Array = []
		for s: Array in spec:
			out.append(_build(s, walks))
		return out
	var chapter: CampaignTypes.ChapterDef = _chapter_of(int(fx["level"]), script)
	var scene: LogScene = LogScene.new(game, state, chapter, chapter.sub_levels[0], Hooks.new(fired))
	scene.resize(W, H)
	var pilot: Autopilot = null
	if fx["pilot"] != null:
		var pp: Dictionary = fx["pilot"]
		pilot = Autopilot.new(Autopilot.PilotPolicy.new(pp["choice"], float(pp["skill"]), "knight", float(pp["seed"])))
	game.input.clear_pending()
	game.input.override = null
	scene.pilot = pilot
	scene.enter()
	check_eq(walks.size(), 1, "one walk")
	var walk: WalkStep = walks[0]
	var steps: int = int(fx["steps"])
	var runs: Array = fx["runs"]
	var guards: Array = fx["guards"]
	var presses: Array = fx["presses"]
	var snaps: Array = fx["snaps"]
	var t: RunTrace = RunTrace.new(fx["channels"], fx["counts"], int(lay["moves"]))
	var diff: String = _compare(t, _row(scene, walk, sounds), _values(scene, walk), bin, 0)
	var snap: SnapPtr = SnapPtr.new(snaps)
	if diff == "":
		diff = _snap(snap, scene, walk, 0)
	var run_ptr: int = 0
	var run_now: bool = false
	var guard_ptr: int = 0
	var guard_now: bool = false
	var press_ptr: int = 0
	var scripted: bool = fx["pilot"] == null
	for k: int in range(1, steps + 1):
		if diff != "":
			break
		if scripted:
			while run_ptr < runs.size() and int(runs[run_ptr][0]) <= k:
				run_now = runs[run_ptr][1]
				run_ptr += 1
			while guard_ptr < guards.size() and int(guards[guard_ptr][0]) <= k:
				guard_now = guards[guard_ptr][1]
				guard_ptr += 1
			game.input.override = SvInput.Override.new(bin[(k - 1) * 2], bin[(k - 1) * 2 + 1], run_now, guard_now)
			while press_ptr < presses.size() and int(presses[press_ptr][0]) == k:
				game.input.trigger(presses[press_ptr][1])
				press_ptr += 1
		game.input.update(DT)
		scene.update(DT)
		scene.render(1, DT)
		diff = _compare(t, _row(scene, walk, sounds), _values(scene, walk), bin, k)
		if diff == "":
			diff = _snap(snap, scene, walk, k)
	if diff == "":
		# What StoryScene.exit does first (`runner.stop()`): the step running stops (a walk: Combat.stop), recorded as
		# step STEPS + 1 (the dump's).
		scene._runner.stop()
		diff = _compare(t, _row(scene, walk, sounds), _values(scene, walk), bin, steps + 1)
	if diff != "":
		failures.append("%s: %s" % [current, diff])
	else:
		check_eq(t.off, bin.size(), "every continuous value read")
		check_eq(press_ptr, presses.size(), "every press applied")
		check_eq(snap.at, snaps.size(), "every snap compared")
	scene.exit()
	_deep_check(fired, fx["fired"], "the hooks")
	check_eq((fx["errors"] as Array).size(), 0, "the TS logged no error")
	game.audio = audio_was
	sounds.free()
	game.input.clear_pending()
	_free_scene(scene)
	_end(game)


func _deep_check(got: Variant, want: Variant, msg: String) -> void:
	var d: String = _diff(got, want, msg)
	if d != "":
		failures.append("%s: %s" % [current, d])


## The snaps of a run (the dump's `snaps`) and the next one to compare.
class SnapPtr extends RefCounted:
	var snaps: Array
	var at: int = 0

	func _init(p_snaps: Array) -> void:
		snaps = p_snaps


## Every SNAP steps while the walk runs: the markers' Graphics whole against the dump's ("" when they agree).
func _snap(sp: SnapPtr, scene: StoryScene, walk: WalkStep, k: int) -> String:
	if k % SNAP != 0 or not _walking(scene):
		return ""
	if sp.at >= sp.snaps.size() or int(sp.snaps[sp.at][0]) != k:
		return "step %d: a snap the dump did not take" % k
	var sn: Array = sp.snaps[sp.at]
	sp.at += 1
	var c: Combat = walk._combat
	if not _gfx(c._markers.rings._g, sn[1], "step %d rings" % k) or not _gfx(c._markers.marks._g, sn[2], "step %d marks" % k):
		return "step %d: the markers differ (above)" % k
	return ""


## A run's expected record: the discrete channels as they change ([step, value] each), the continuous values' counts
## ([step, n]) and the offset of the next continuous value in the binary (after the moves).
class RunTrace extends RefCounted:
	var channels: Dictionary
	var ptr: Dictionary = {}
	var want: Dictionary = {}
	var counts: Array
	var count_ptr: int = 0
	var count: int = 0
	var off: int

	func _init(p_channels: Dictionary, p_counts: Array, p_off: int) -> void:
		channels = p_channels
		counts = p_counts
		off = p_off


## Step `k`'s record (`row`, `values`) against the dump's: "" when they agree, else the first difference.
static func _compare(t: RunTrace, row: Dictionary, values: Array, bin: PackedFloat64Array, k: int) -> String:
	for n: String in CHANNELS + NEAR:
		var list: Array = t.channels[n]
		var at: int = int(t.ptr.get(n, 0))
		while at < list.size() and int(list[at][0]) <= k:
			t.want[n] = list[at][1]
			at += 1
		t.ptr[n] = at
		var d: String = _diff(row[n], t.want.get(n), "step %d %s" % [k, n], EPS if NEAR.has(n) else 0.0)
		if d != "":
			return d
	while t.count_ptr < t.counts.size() and int(t.counts[t.count_ptr][0]) <= k:
		t.count = int(t.counts[t.count_ptr][1])
		t.count_ptr += 1
	if values.size() != t.count:
		return "step %d: %d continuous values, expected %d" % [k, values.size(), t.count]
	var want_values: Array = Array(bin.slice(t.off, t.off + t.count))
	t.off += t.count
	return _diff(values, want_values, "step %d continuous" % k, EPS)


## The walk runs (or runs on, resumed after a cut-in).
static func _walking(scene: StoryScene) -> bool:
	var cur: Step = scene.current
	if cur == null:
		return false
	var inner: Step = (cur as Step.ResumeStep).inner if cur is Step.ResumeStep else cur
	return inner is WalkStep


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The instructions with a shape.
static func _shaped(g: SvGraphics) -> Array[SvGraphics.Instruction]:
	var out: Array[SvGraphics.Instruction] = []
	for ins: SvGraphics.Instruction in g.instructions:
		if not ins.shapes.is_empty():
			out.append(ins)
	return out


## The sum of a Graphics' numbers (the dump's gfxSum): each instruction's colour, alpha and width, every point of its
## shapes (an ellipse's polygon is PIXI's buildCircle's points), a rect's x, y, w, h.
static func _gfx_sum(g: SvGraphics) -> float:
	var sum: float = 0.0
	for ins: SvGraphics.Instruction in _shaped(g):
		sum += ins.color + ins.alpha
		if ins is SvGraphics.Stroke:
			sum += (ins as SvGraphics.Stroke).width
		for s: SvGraphics.Shape in ins.shapes:
			if s is SvGraphics.PolyShape:
				for v: float in (s as SvGraphics.PolyShape).points:
					sum += v
			elif s is SvGraphics.RectShape:
				var r: SvGraphics.RectShape = s
				sum += r.x + r.y + r.w + r.h
	return sum


## A foe's move's timer (0 without one).
static func _move_t(f: CombatRules.Foe) -> float:
	if f.rush != null:
		return f.rush.t
	if f.trick != null:
		return f.trick.t
	if f.toll != null:
		return f.toll.t
	return 0.0


## A foe's move's points (lane, spot and target, target and stand), or null without one.
static func _move_geo(f: CombatRules.Foe) -> Variant:
	if f == null:
		return null
	if f.rush != null:
		return [f.rush.lane.from.x, f.rush.lane.from.y, f.rush.lane.to.x, f.rush.lane.to.y]
	if f.trick != null:
		return [f.trick.spot.x, f.trick.spot.y, f.trick.target.x, f.trick.target.y]
	if f.toll != null:
		return [f.toll.target.x, f.toll.target.y, f.toll.stand.x, f.toll.stand.y]
	return null


## A sprite's tint as PIXI's number (0xRRGGBB).
static func _tint(sp: Sprite2D) -> float:
	return float(sp.self_modulate.to_rgba32() >> 8)


## The discrete record of the step (the dump's `row`), channel by channel.
static func _row(scene: LogScene, walk: WalkStep, sounds: SoundLog) -> Dictionary:
	var cur: Step = scene.current
	var c: Combat = walk._combat
	var world: World = scene.world
	var pl: Zampano = world.player if world != null else null
	var mode: StoryHud.Mode = scene.hud._mode
	var drawn: bool = _walking(scene)
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append(n.words)
	var played: Array = sounds.played.duplicate()
	sounds.played.clear()
	var calls: Array = scene.calls.duplicate(true)
	scene.calls.clear()
	var told: Array = []
	for key: Variant in c._told:
		told.append(str(key))
	var inside: Array = []
	for q: Combat.Pile in c._piles:
		inside.append([q.inside, q.e.depth_bias])
	var foes: Array = []
	var geo: Array = []
	var faces: Array = []
	for a: Actor in c.foes:
		var f: CombatRules.Foe = a.foe
		var fs: Variant = null
		if f != null:
			fs = [f.hp, f.max_hp, f.windup_time, f.routed, [f.rush.phase, f.rush.landed] if f.rush != null else null,
				[f.trick.phase, f.trick.left] if f.trick != null else null, [f.toll.phase] if f.toll != null else null]
		foes.append([a.label, a.hostile, a.behavior["kind"], _tint(a.sprite), a.animator.anim if a.animator != null else null,
			a.animator.speed if a.animator != null else null, fs])
		geo.append(_move_geo(f))
		faces.append(SvProjection.dir_from_grid_vector(a.facing.x, a.facing.y))
	geo.append(c._swing_angle)
	var log_particles: LogParticles = scene.particles
	var bursts: Array = log_particles.bursts.duplicate(true)
	log_particles.bursts.clear()
	return {
		"draws": float(SvRandom.draws),
		"kind": cur.kind if cur != null else null,
		"walk": [walk.w.collected, walk.w.complete, float(walk._pickups.size())],
		"player": [pl.state, pl.animator.anim, pl.facing, pl.guarding] if pl != null else null,
		"fight": [c.health, c.max_health, c.routed, c.need, c.won, c.guarding, c.tolls_taken, float(c._cut_off_line),
			c._has_tricks, c._has_tolls, told, c._trick_line.text if c._trick_line != null else null, inside],
		"foes": foes,
		"notices": notices,
		"sounds": played,
		"calls": calls,
		"card": [scene.cards.visible, scene.cards._shown],
		"hud": [_text_of(scene.hud._objective), [mode.label, mode.value, mode.color] if mode != null else null],
		"metrics": [scene.metrics["restarts"], scene.metrics["caught"]],
		"meters": scene.state["meters"],
		"gfx": [float(_shaped(c._markers.rings._g).size()), float(_shaped(c._markers.marks._g).size())] if drawn else null,
		"geo": geo,
		"bursts": bursts,
		"faces": faces,
	}


## The continuous record of the step (the dump's `values`).
static func _values(scene: StoryScene, walk: WalkStep) -> Array:
	var c: Combat = walk._combat
	var world: World = scene.world
	var pl: Zampano = world.player if world != null else null
	var out: Array = [pl.gx if pl != null else 0.0, pl.gy if pl != null else 0.0]
	if world != null:
		out.append_array([world.camera.x, world.camera.y, world.camera.shake_x])
	out.append_array([c._swing, c._bark_ring, c._invuln, c._strike_cd, c._bark_cd, c._guard_pulse, c._trick_voice])
	for a: Actor in c.foes:
		var f: CombatRules.Foe = a.foe
		if f != null:
			out.append_array([a.gx, a.gy, f.stun, f.cooldown, f.windup, _move_t(f)])
		else:
			out.append_array([a.gx, a.gy, 0.0, 0.0, 0.0, 0.0])
	for q: Combat.Pile in c._piles:
		out.append_array([q.at.x, q.at.y])
	if _walking(scene):
		out.append_array([_gfx_sum(c._markers.rings._g), _gfx_sum(c._markers.marks._g)])
	return out


# ------------------------------------------------------------------ the Graphics (test_walk_markers.gd's comparison)

func _gfx_points(got: PackedFloat64Array, want: PackedFloat64Array, what: String) -> bool:
	if got.size() != want.size():
		check_eq(got.size(), want.size(), what + ": points")
		return false
	for k: int in got.size():
		if not TestCase.near(got[k], want[k]):
			check_near(got[k], want[k], "%s: point %d" % [what, k])
			return false
	return true


static func _doubles(a: Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for v: Variant in a:
		out.append(Fixtures.num(v))
	return out


func _shape(got: SvGraphics.Shape, want: Array, what: String) -> bool:
	if want[0] == "rect":
		if not got is SvGraphics.RectShape:
			check(false, "%s: not a rect" % what)
			return false
		var r: SvGraphics.RectShape = got
		return _gfx_points(PackedFloat64Array([r.x, r.y, r.w, r.h]), _doubles(want.slice(1)), what + " (a rect)")
	if not got is SvGraphics.PolyShape:
		check(false, "%s: not a polygon" % what)
		return false
	var poly: SvGraphics.PolyShape = got
	if want[0] == "poly":
		if poly.closed != want[1]:
			check_eq(poly.closed, want[1], what + ": closed")
			return false
		return _gfx_points(poly.points, _doubles(want[2]), what)
	if want[0] != "ellipse":
		check(false, "%s: a %s shape" % [what, want[0]])
		return false
	if not poly.closed:
		check(false, what + ": an open ellipse")
		return false
	var pts: PackedFloat64Array = RingLayer.EllipseGraphics.ellipse_points(Fixtures.num(want[1]), Fixtures.num(want[2]),
		Fixtures.num(want[3]), Fixtures.num(want[4]))
	return _gfx_points(poly.points, pts, what + " (an ellipse)")


## An SvGraphics' instructions against PIXI's GraphicsContext as the fixture writes it (the dump's gfxOf).
func _gfx(g: SvGraphics, want: Array, what: String) -> bool:
	var got: Array[SvGraphics.Instruction] = _shaped(g)
	if got.size() != want.size():
		check_eq(got.size(), want.size(), "%s: instructions" % what)
		return false
	for k: int in got.size():
		var ins: SvGraphics.Instruction = got[k]
		var w: Array = want[k]
		var at: String = "%s: instruction %d" % [what, k]
		var action: String = "stroke" if ins is SvGraphics.Stroke else "fill"
		if action != w[0]:
			check_eq(action, w[0], at)
			return false
		if JsNumber.raw(ins.color) != JsNumber.raw(Fixtures.num(w[1])):
			check_bits(ins.color, Fixtures.num(w[1]), at + " color")
			return false
		if not TestCase.near(ins.alpha, Fixtures.num(w[2])):
			check_near(ins.alpha, Fixtures.num(w[2]), at + " alpha")
			return false
		if ins is SvGraphics.Stroke:
			if JsNumber.raw((ins as SvGraphics.Stroke).width) != JsNumber.raw(Fixtures.num(w[3])):
				check_bits((ins as SvGraphics.Stroke).width, Fixtures.num(w[3]), at + " width")
				return false
			# PIXI's default alignment (0.5): stroked on the middle, as SvGraphics strokes.
			if Fixtures.num(w[5]) != 0.5:
				check(false, "%s: alignment %s" % [at, w[5]])
				return false
		elif w[3] != null or w[5] != null:
			check(false, at + ": a fill with a width or an alignment")
			return false
		var shapes: Array = w[4]
		if ins.shapes.size() != shapes.size():
			check_eq(ins.shapes.size(), shapes.size(), at + " shapes")
			return false
		for s: int in shapes.size():
			if not _shape(ins.shapes[s], shapes[s], "%s shape %d" % [at, s]):
				return false
	return true


# ------------------------------------------------------------------ the markers alone

## Each drawing of FoeRings and FightMarks alone, after every call, against PIXI's (fight/markers).
func test_the_markers_draw_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("fight/markers")
	var ops: Array = fx["ops"]
	var states: Array = fx["states"]
	check_eq(ops.size(), states.size(), "a state per op")
	var rings: CombatMarkers.FoeRings = CombatMarkers.FoeRings.new()
	var marks: CombatMarkers.FightMarks = CombatMarkers.FightMarks.new()
	for k: int in ops.size():
		var op: Array = ops[k]
		var a: Array = op.slice(2)
		var what: String = "op %d %s.%s" % [k, op[0], op[1]]
		if op[0] == "rings":
			match str(op[1]):
				"clear":
					rings.clear()
				"lane":
					var l: Dictionary = a[0]
					rings.draw_lane(CutOff.Lane.new(_vec(l["from"]), _vec(l["to"])), Fixtures.num(a[1]), a[2])
				"trick":
					rings.draw_trick(_vec(a[0]), Fixtures.num(a[1]))
				"windup":
					rings.draw_windup(_vec(a[0]), Fixtures.num(a[1]))
				"stun":
					rings.draw_stun(_vec(a[0]))
				"pile":
					rings.draw_pile(_vec(a[0]))
				"toll":
					rings.draw_toll(_vec(a[0]), _vec(a[1]) if a[1] != null else null, Fixtures.num(a[2]))
				_:
					check(false, "no rings op " + str(op[1]))
			if not _gfx(rings._g, states[k], what):
				break
		else:
			match str(op[1]):
				"clear":
					marks.clear()
				"arc":
					marks.draw_sword_arc(_vec(a[0]), Fixtures.num(a[1]), Fixtures.num(a[2]))
				"bark":
					marks.draw_bark_ring(_vec(a[0]), Fixtures.num(a[1]))
				"shield":
					var p: Dictionary = a[0]
					var stand_in: ShieldStandIn = ShieldStandIn.new(Fixtures.num(p["gx"]), Fixtures.num(p["gy"]), p["facing"])
					if a[1] == null:
						marks.draw_shield(stand_in)
					else:
						marks.draw_shield(stand_in, Fixtures.num(a[1]))
				"pips":
					var f: CombatRules.Foe = CombatRules.new_foe(Fixtures.num(a[2]))
					f.hp = Fixtures.num(a[1])
					if a[3] == null:
						marks.draw_pips(_vec(a[0]), f)
					else:
						marks.draw_pips(_vec(a[0]), f, Fixtures.num(a[3]))
				_:
					check(false, "no marks op " + str(op[1]))
			if not _gfx(marks._g, states[k], what):
				break
	rings.free()
	marks.free()


## `fn` logs one error per text of `want`, in order, each holding it (test_story_scene.gd's); they are taken off the log.
func _check_errors(fn: Callable, want: Array, msg: String) -> void:
	var before: int = logged_errors.size()
	fn.call()
	var got: Array = logged_errors.slice(before)
	logged_errors.resize(before)
	var ok: bool = got.size() == want.size()
	for k: int in mini(got.size(), want.size()):
		ok = ok and str(got[k]).contains(str(want[k]))
	check(ok, "%s: expected the errors %s, got %s" % [msg, str(want), str(got)])


static func _vec(v: Dictionary) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(Fixtures.num(v["x"]), Fixtures.num(v["y"]))


## CombatMarkers: the rings at the end of the decal layer, the marks at the end of the fx layer; destroy takes them out
## (queued); a controller never attached frees its nodes when it goes.
func test_combat_markers_attach_and_destroy() -> void:
	var decal: Node2D = Node2D.new()
	var fx_layer: Node2D = Node2D.new()
	decal.add_child(Node2D.new())
	var m: CombatMarkers = CombatMarkers.new()
	m.attach(decal, fx_layer)
	check(m.rings.get_parent() == decal and m.rings.get_index() == 1, "the rings last in the decal layer")
	check(m.marks.get_parent() == fx_layer and m.marks.get_index() == 0, "the marks in the fx layer")
	var rings: CombatMarkers.FoeRings = m.rings
	var marks: CombatMarkers.FightMarks = m.marks
	m.destroy()
	check(rings.get_parent() == null and rings.is_queued_for_deletion(), "the rings out and queued")
	check(marks.get_parent() == null and marks.is_queued_for_deletion(), "the marks out and queued")
	m = null
	check(is_instance_valid(rings) and is_instance_valid(marks), "queued ones are left to the queue")
	rings.free()
	marks.free()
	var lone: CombatMarkers = CombatMarkers.new()
	var lone_rings: CombatMarkers.FoeRings = lone.rings
	var lone_marks: CombatMarkers.FightMarks = lone.marks
	lone = null
	check(not is_instance_valid(lone_rings) and not is_instance_valid(lone_marks), "never attached: freed with it")
	decal.free()
	fx_layer.free()


# ------------------------------------------------------------------ edges no game input reaches exactly

## A scene on the tourney with the foes `foes` ([name, who, x, y]) and him at (x, y), knighted or not, kept running.
func _fight_scene(game: Game, foes: Array, x: float, y: float, knight: bool) -> LogScene:
	var actors: Array = []
	for f: Array in foes:
		actors.append({"name": f[0], "who": f[1], "at": {"x": f[2], "y": f[3]}})
	var opts: Dictionary = {"skinKey": "zampanoKnight", "at": {"x": x, "y": y}, "face": "N"} if knight else {"skin": "plain",
		"at": {"x": x, "y": y}, "face": "N"}
	var stage_spec: Array = ["stage", "tourney", actors, opts]
	var script: Callable = func() -> Array:
		return [_build(stage_spec, []), S.wait(10)]
	var chapter: CampaignTypes.ChapterDef = _chapter_of(2, script)
	var state: Dictionary = CampaignRules.new_campaign()
	if knight:
		(state["abilities"] as Array).append("knight")
	var scene: LogScene = LogScene.new(game, state, chapter, chapter.sub_levels[0], Hooks.new([]))
	scene.resize(W, H)
	scene.enter()
	return scene


## Behind the shield he turns to the blow that comes first (`swing.due <= threat.due`): a swing due before the run, or
## exactly with it (the TS's tie goes to the swing), turns him to the swing; one due after the run, to the run; a foe
## beside him with no swing raised (`windup <= 0`) is no swing coming: to the run.
func test_a_swing_due_with_a_run_wins_the_shields_turn() -> void:
	for cs: Array in [[-0.05, true, "before"], [0.0, true, "with"], [0.05, false, "after"], [null, false, "none raised"]]:
		var game: Game = _begin()
		var scene: LogScene = _fight_scene(game, [["j", "jack", 20.5, 22.5], ["k", "pilgrim", 21.5, 25.5]], 20.5, 25.5, true)
		var c: Combat = Combat.new({"foes": ["j", "k"], "cutOff": ["j"]})
		c.start(scene)
		var p: Zampano = scene.player
		var j: Actor = scene.actor("j")
		var k: Actor = scene.actor("k")
		var r: CutOff.Rush = j.foe.rush
		r.phase = "windup"
		r.t = 0.25
		r.lane = CutOff.Lane.new(SvProjection.Vec2.new(20.5, 22.5), SvProjection.Vec2.new(20.5, 28.5))
		var due: float = CutOff.rush_due(r, p.gx, p.gy, SvProjection.Vec2.new(j.gx, j.gy))
		check(due > 0.5, "the run due in its run-up and its dash")
		k.foe.windup = due + float(cs[0]) if cs[0] != null else 0.0
		c.update(DT, scene, true)
		var to_swing: String = SvProjection.dir_from_grid_vector(k.gx - p.gx, k.gy - p.gy, "N")
		var to_run: String = SvProjection.dir_from_grid_vector(j.gx - p.gx, j.gy - p.gy, "N")
		check(to_swing != to_run, "the swing and the run come from two ways")
		check_eq(p.facing, to_swing if cs[1] else to_run, "a swing %s" % cs[2])
		c.stop(scene)
		scene.exit()
		_free_scene(scene)
		_end(game)


## Behind the shield with no run that can reach him and no swing, a run coming close by (its lane within
## CUT_OFF.GUARD_MARGIN past CONTACT) turns him to it, however far the runner is (`near && !swing`); without it he would
## turn only to a foe within 2.6 tiles.
func test_a_run_coming_close_by_turns_the_shield_to_it() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["j", "jack", 19.75, 21.5]], 20.5, 25.5, true)
	var c: Combat = Combat.new({"foes": ["j"], "cutOff": ["j"]})
	c.start(scene)
	var p: Zampano = scene.player
	var j: Actor = scene.actor("j")
	var r: CutOff.Rush = j.foe.rush
	r.phase = "windup"
	r.t = 0.5
	# His lane 0.75 tiles beside him: past CONTACT (0.6), within CONTACT + GUARD_MARGIN (0.9).
	r.lane = CutOff.Lane.new(SvProjection.Vec2.new(19.75, 21.5), SvProjection.Vec2.new(19.75, 28.5))
	var at: SvProjection.Vec2 = SvProjection.Vec2.new(j.gx, j.gy)
	check(not CutOff.in_lane(r, p.gx, p.gy, at, 0.0), "not in the lane")
	check(CutOff.in_lane(r, p.gx, p.gy, at, Config.COMBAT.CUT_OFF.GUARD_MARGIN), "within the margin")
	check(JsMath.hypot(j.gx - p.gx, j.gy - p.gy) > 2.6, "the runner farther than the nearest foe's turn")
	var to_run: String = SvProjection.dir_from_grid_vector(j.gx - p.gx, j.gy - p.gy, "N")
	check(to_run != "N", "the run comes from another way than he faces")
	c.update(DT, scene, true)
	check(c.guarding, "the shield up")
	check_eq(p.facing, to_run, "turned to the run coming close by")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## A trick's trot that runs out of time before he gets there ('abort') sends him back to the fight (the TS's `case
## 'abort': this.chase(s)`): no line, the trick's cooldown. No input of the runs reaches a trot's end exactly.
func test_a_trot_out_of_time_goes_back_to_the_fight() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["w", "watson", 17.5, 22.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["w"], "trick": ["w"], "trickLines": {"go": "GO.", "drop": "DROP.",
		"stopped": "STOPPED.", "foiled": "FOILED.", "yuck": "YUCK."}})
	var store: SvProjection.Vec2 = SvProjection.Vec2.new(17.5, 27.5)
	c.pickup_spots = func() -> Array[SvProjection.Vec2]:
		return [SvProjection.Vec2.new(store.x, store.y)] as Array[SvProjection.Vec2]
	c.start(scene)
	var w: Actor = scene.actor("w")
	var k: DirtyTrick.Trick = w.foe.trick
	var spot: SvProjection.Vec2 = SvProjection.Vec2.new(16.5, 26.5)
	k.phase = "go"
	k.t = DT / 2
	k.spot = SvProjection.Vec2.new(spot.x, spot.y)
	k.target = SvProjection.Vec2.new(store.x, store.y)
	w.set_behavior({"kind": "goto", "to": spot, "speed": Config.COMBAT.TRICK.SPEED, "run": true})
	check(not w.arrived, "on his way")
	scene.calls.clear()
	c.update(DT, scene, false)
	check_eq(k.phase, "ready", "the trick over")
	check_bits(k.t, Config.COMBAT.TRICK.COOLDOWN, "its cooldown")
	check_eq(w.behavior["kind"], "chase", "back to the fight")
	check_eq(scene.calls, [], "nothing said")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## A toll whose store no longer lies there ('gone': the walk's `lies` says no) is foiled, as when Zampanò takes it: his
## foiled line, the toll's cooldown (not 'closed': no line, AGAIN). The walk's stores never go any other way in the runs.
func test_a_toll_whose_store_is_gone_is_foiled() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["b", "bagnaskiz", 17.5, 22.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["b"], "toll": ["b"], "tollLines": {"go": "GO.", "take": "TAKE.", "again": "AGAIN.",
		"stopped": "STOPPED.", "foiled": "FOILED.", "routed": "ROUTED."}})
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(17.5, 27.5)
	var stores: Array = [target]
	var spare: Callable = func() -> Array[SvProjection.Vec2]:
		return [] as Array[SvProjection.Vec2]
	var lies: Callable = func(_q: SvProjection.Vec2) -> bool:
		return not stores.is_empty()
	var take: Callable = func(_q: SvProjection.Vec2) -> bool:
		return false
	c.toll_stores = Combat.TollStores.new(spare, lies, take)
	c.start(scene)
	var b: Actor = scene.actor("b")
	var k: Toll.TollState = b.foe.toll
	k.phase = "go"
	k.t = 1.0
	k.target = SvProjection.Vec2.new(target.x, target.y)
	k.stand = SvProjection.Vec2.new(target.x, target.y - 0.6)
	b.set_behavior({"kind": "goto", "to": k.stand, "speed": Config.COMBAT.TOLL.SPEED, "run": true})
	stores.clear()
	scene.calls.clear()
	c.update(DT, scene, false)
	check_eq(k.phase, "ready", "the toll over")
	check_bits(k.t, Config.COMBAT.TOLL.COOLDOWN, "the toll's cooldown")
	check_eq(scene.calls, [["say", "FOILED.", Config.C.violet]], "his foiled line")
	check_eq(b.behavior["kind"], "chase", "back to the fight")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## Stepped into a pile right at its middle (no way out of it to push him along), he is pushed back the way he came
## (`-ahead`); standing still there, not pushed at all. No input of the runs lands him on a pile's middle.
func test_a_pile_entered_at_its_middle_pushes_him_back_the_way_he_came() -> void:
	for cs: Array in [[2.0, 1.0], [0.0, 0.0]]:
		var game: Game = _begin()
		var scene: LogScene = _fight_scene(game, [["a", "pilgrim", 30.5, 30.5]], 20.5, 25.5, false)
		var c: Combat = Combat.new({"foes": ["a"], "trick": ["a"]})
		c.start(scene)
		var p: Zampano = scene.player
		c._drop(scene, SvProjection.Vec2.new(p.gx, p.gy))
		check_eq(c._piles[0].inside, true, "dropped under him: in it already (no yuck for that)")
		c._piles[0].inside = false
		p.vx = float(cs[0])
		p.vy = float(cs[1])
		var ahead: SvProjection.Vec2 = p.ahead
		check_eq([ahead.x, ahead.y], cs, "heading")
		c.update(DT, scene, false)
		check_eq(p.state, "hurt", "yuck")
		var l: float = JsMath.hypot(ahead.x, ahead.y)
		var want: Array = [0.0, 0.0] if l == 0.0 else [-ahead.x / l * Config.COMBAT.TRICK.YUCK_KNOCK,
			-ahead.y / l * Config.COMBAT.TRICK.YUCK_KNOCK]
		check_eq([p.knock_x, p.knock_y], want, "pushed back the way he came (%s, %s)" % cs)
		c.stop(scene)
		scene.exit()
		_free_scene(scene)
		_end(game)


## Knocked down (no hearts left), the piles are not stepped: one he stands in is not entered that step (TS:
## `this.piles.length && this.health > 0`); with a heart, it is (and, free, a yuck).
func test_the_piles_wait_while_he_is_down() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["a", "pilgrim", 30.5, 30.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["a"], "trick": ["a"]})
	c.start(scene)
	var p: Zampano = scene.player
	c._drop(scene, SvProjection.Vec2.new(21.5, 25.5))
	check_eq(c._piles[0].inside, false, "dropped away from him")
	p.set_grid_position(21.5, 25.5)
	c.health = 0
	c.update(DT, scene, false)
	check_eq(c._piles[0].inside, false, "down: not stepped")
	check_eq(p.state, "free", "down: no yuck")
	c.health = 1
	c.update(DT, scene, false)
	check_eq(c._piles[0].inside, true, "up: stepped")
	check_eq(p.state, "hurt", "up and free: yuck")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## Where a blow lands (the sparks): a man's middle, never under 14 px over the feet (`Math.max(14, Math.round(-cullBox.y *
## 0.45))`): every foe the runs fight is a 32 px dog or taller; a short figure and a tall one here.
func test_a_blow_lands_at_his_middle_never_under_14_px() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["a", "pilgrim", 22.5, 25.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["a"]})
	c.start(scene)
	var a: Actor = scene.actor("a")
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
	var bursts: Array = (scene.particles as LogParticles).bursts
	for cs: Array in [[-20.0, 14.0], [-32.0, 14.0], [-100.0, 45.0], [-33.0, 15.0]]:
		bursts.clear()
		a.cull_box = Depth.Rect.new(-15, cs[0], 30, 3 - float(cs[0]))
		c._land(scene, a, "hit")
		check_eq(bursts, [[s.x, s.y - float(cs[1]), 6.0]], "a cull box %s high" % cs[0])
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## A run-up waits while another foe's toll is under way (`(hasTricks || hasTolls) && othersBusy(...)`: a toll-taker
## alone holds it back too); once the toll is over, the run-up comes.
func test_a_toll_under_way_holds_a_run_up_back() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["j", "jack", 20.5, 22.0], ["b", "bagnaskiz", 17.5, 22.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["j", "b"], "cutOff": ["j"], "toll": ["b"]})
	c.start(scene)
	var r: CutOff.Rush = scene.actor("j").foe.rush
	var k: Toll.TollState = scene.actor("b").foe.toll
	r.t = 0
	k.phase = "go"
	k.t = 1.0
	c.update(DT, scene, false)
	check_eq(r.phase, "ready", "held back by the toll")
	check_eq(k.phase, "ready", "the toll over (no stores: closed)")
	c.update(DT, scene, false)
	check_eq(r.phase, "windup", "the run-up once the toll is over")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## Knocked down mid-squat or mid-take, the squat and the take end with it (`endSquats`, `endTolls`: the clip's rate
## back to 1), not played on at their start; a foe whose move is not under way keeps his clip.
func test_a_knockdown_ends_a_squat_and_a_take() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["w", "watson", 17.5, 22.5], ["b", "bagnaskiz", 23.5, 22.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["w", "b"], "trick": ["w"], "toll": ["b"]})
	c.start(scene)
	var w: Actor = scene.actor("w")
	var b: Actor = scene.actor("b")
	for cs: Array in [[w, "poop", "squat"], [b, "eat", "take"]]:
		var a: Actor = cs[0]
		a.play_action(cs[1], 1.5)
		a.animator.speed = 0.5
		if a == w:
			w.foe.trick.phase = cs[2]
		else:
			b.foe.toll.phase = cs[2]
	c.reset(scene)
	check_bits(w.animator.speed, 1.0, "the squat ended")
	check_bits(b.animator.speed, 1.0, "the take ended")
	w.play_action("poop", 1.5)
	w.animator.speed = 0.5
	w.foe.trick.phase = "go"
	c.reset(scene)
	check_bits(w.animator.speed, 0.5, "on his way: his clip kept")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## Knocked down by a run (`updateRush` true), the fight's step stops there (`return`): a foe after the runner, mid-swing,
## is not stepped (his wind-up left as it was).
func test_a_run_s_knockdown_stops_the_fight_s_step() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["j", "jack", 20.5, 25.0], ["k", "pilgrim", 21.3, 25.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["j", "k"], "health": 1, "cutOff": ["j"]})
	c.start(scene)
	var j: Actor = scene.actor("j")
	var k: Actor = scene.actor("k")
	var r: CutOff.Rush = j.foe.rush
	r.phase = "run"
	r.t = 1.0
	r.lane = CutOff.Lane.new(SvProjection.Vec2.new(20.5, 22.5), SvProjection.Vec2.new(20.5, 28.5))
	j.set_behavior({"kind": "goto", "to": r.lane.to, "speed": Config.COMBAT.CUT_OFF.SPEED, "run": true})
	k.foe.windup = 0.3
	k.foe.cooldown = 0.2
	c.update(DT, scene, false)
	check(r.landed, "the run reached him")
	check_eq(c.health, 0.0, "knocked down")
	check_bits(k.foe.windup, 0.3, "the swing after him not stepped")
	check_bits(k.foe.cooldown, 0.2, "nor its cooldown")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## The stop gives every foe his own colour back (`a.sprite.tint = 0xffffff`): one flashing red from a blow too.
func test_the_stop_ends_a_foe_s_red_flash() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["a", "pilgrim", 22.5, 25.5], ["b", "pilgrim", 18.5, 25.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["a", "b"]})
	c.start(scene)
	var a: Actor = scene.actor("a")
	a.flash()
	a.step(DT, scene.world.map, scene.player)
	check_eq(_tint(a.sprite), float(0xff8080), "flashing red")
	c.stop(scene)
	check_eq(_tint(a.sprite), float(0xffffff), "his own colour")
	check_eq(_tint(scene.actor("b").sprite), float(0xffffff), "the other's too")
	scene.exit()
	_free_scene(scene)
	_end(game)


## Raising the shield shoves whoever stands right in front (within SHIELD.BASH_RANGE, in its arc), not one a little
## farther; the stop lowers it (`ctx.player.guarding = false`).
func test_the_shield_s_bash_reaches_right_in_front_and_the_stop_lowers_it() -> void:
	var game: Game = _begin()
	# Both straight ahead of him (N, the grid's (-1, -1)): one 0.99 tiles off, one 1.5.
	var scene: LogScene = _fight_scene(game, [["n", "pilgrim", 19.8, 24.8], ["f", "pilgrim", 19.44, 24.44]], 20.5, 25.5,
		true)
	var c: Combat = Combat.new({"foes": ["n", "f"]})
	c.start(scene)
	var p: Zampano = scene.player
	var n: Actor = scene.actor("n")
	var f: Actor = scene.actor("f")
	c.update(DT, scene, true)
	check(p.guarding, "the shield up")
	check_eq(p.facing, "N", "facing them")
	check(n._knock_x < 0.0 and n._knock_y < 0.0, "the near one shoved back")
	check_eq([f._knock_x, f._knock_y], [0.0, 0.0], "the farther one not")
	c.stop(scene)
	check(not p.guarding, "the stop lowers it")
	scene.exit()
	_free_scene(scene)
	_end(game)


## His run-up turns him down the lane (`faceToward(lane.to)`), whichever way he faced.
func test_a_run_up_turns_him_down_the_lane() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["j", "jack", 20.5, 22.0]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["j"], "cutOff": ["j"]})
	c.start(scene)
	var j: Actor = scene.actor("j")
	var r: CutOff.Rush = j.foe.rush
	r.t = 0
	j.facing = SvProjection.Vec2.new(1, 0)
	c.update(DT, scene, false)
	check_eq(r.phase, "windup", "the run-up")
	var dx: float = r.lane.to.x - j.gx
	var dy: float = r.lane.to.y - j.gy
	var l: float = JsMath.hypot(dx, dy)
	check_eq([j.facing.x, j.facing.y], [dx / l, dy / l], "turned down the lane")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## A knockdown drops a tricking foe's waiting line (the reset clears the wait and the line): never said after it.
func test_a_knockdown_drops_a_waiting_trick_line() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["w", "watson", 17.5, 22.5]], 20.5, 25.5, false)
	var c: Combat = Combat.new({"foes": ["w"], "trick": ["w"]})
	c.start(scene)
	var w: Actor = scene.actor("w")
	c._trick_say(scene, w, "FIRST.")
	c._trick_say(scene, w, "WAITING.")
	check_eq(scene.calls.back(), ["say", "FIRST.", Config.C.orange], "the first line said, the second waits")
	c.reset(scene)
	scene.calls.clear()
	for k: int in 90:
		c.update(DT, scene, false)
	check_eq(scene.calls, [], "the waiting line never said")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


## A swing gives him a little bounce (`p.bump(0.25)`: his squash's spring), a fight or not.
func test_a_swing_bounces_him() -> void:
	var game: Game = _begin()
	var scene: LogScene = _fight_scene(game, [["a", "pilgrim", 30.5, 30.5]], 20.5, 25.5, true)
	var c: Combat = Combat.new(null)
	c.start(scene)
	var p: Zampano = scene.player
	var was: float = p._squash_vel
	check(c.strike(scene), "a swing")
	check_bits(p._squash_vel - was, 0.25 * 30, "the bounce")
	c.stop(scene)
	scene.exit()
	_free_scene(scene)
	_end(game)


# ------------------------------------------------------------------ the TS's throws

## `fight: X cannot both cut across and play a dirty trick`, `... cannot take a toll and make another move`, `only one
## foe can take a toll`: the TS throws in start; the port logs the TS message and stops arming.
func test_the_fight_defs_the_ts_refuses() -> void:
	var cases: Array = [
		[{"foes": ["a", "b"], "cutOff": ["a"], "trick": ["a"]}, "fight: a cannot both cut across and play a dirty trick", 0],
		[{"foes": ["a", "b"], "toll": ["b"], "cutOff": ["b"]}, "fight: b cannot take a toll and make another move", 1],
		[{"foes": ["a", "b"], "toll": ["b"], "trick": ["b"]}, "fight: b cannot take a toll and make another move", 1],
		[{"foes": ["a", "b"], "toll": ["a", "b"]}, "fight: only one foe can take a toll", 2],
	]
	for cs: Array in cases:
		var game: Game = _begin()
		var stage_spec: Array = ["stage", "tourney", [{"name": "a", "who": "pilgrim", "at": {"x": 18.5, "y": 20.5}},
			{"name": "b", "who": "jack", "at": {"x": 22.5, "y": 20.5}}], {"skin": "plain", "at": {"x": 20.5, "y": 25.5}}]
		var script: Callable = func() -> Array:
			return [_build(stage_spec, []), S.wait(10)]
		var chapter: CampaignTypes.ChapterDef = _chapter_of(2, script)
		var scene: LogScene = LogScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new([]))
		scene.resize(W, H)
		scene.enter()
		var c: Combat = Combat.new(cs[0])
		_check_errors(func() -> void: c.start(scene), [cs[1]], "the TS message")
		check_eq(c.foes.size(), int(cs[2]), "the foes taken before the throw: " + str(cs[1]))
		check_eq(c.health, Config.COMBAT.HEALTH, "hearts set before the foes")
		check(scene.actor("a").foe == null and scene.actor("b").foe == null, "nobody armed: " + str(cs[1]))
		c.stop(scene)
		scene.exit()
		_free_scene(scene)
		_end(game)
