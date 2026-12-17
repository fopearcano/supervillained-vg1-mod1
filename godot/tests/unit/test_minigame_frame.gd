extends TestCase
## Port of tests/minigameFrame.test.ts: the frame every mini-game runs in (MiniGame.MiniGameStep, `MiniGame.mini`,
## `S.mini`: godot/src/story/minigames/mini_game.gd, godot/src/story/steps/s.gd), the end's banner (ResultBanner), the
## rough grade (MiniGrade), TRY AGAIN / GO ON (RetryChoice) and their layout (Sideways.retry_layout).
##
## The TS test runs the step on a fake scene (pixi.js and PixelText mocked: every text 80 x 8); here the scene is a real
## StoryScene over a Game built headless (`FrameScene`, made, laid out, never entered: what the fake gives), which
## writes down what the fake records: `apply`, `hush_music`, `set_controls` (with `fake`, it only records them, as the
## fake does) and the HUD's objective (`LogHud`, swapped in for the scene's StoryHud); the sounds through `SoundLog`;
## the notices' bottom set as the fake sets it (NoticeStack's `_shown_bottom`: the scene is not updated); the stage's
## Zampanò a real stage's (`road`) for the cases that read him. The texts are real PixelTexts: one line is 8 px tall as
## the mock says, the rough banner's two sub-lines 18 px (the mock's 8: the asked heights follow the real measures). The
## TS's Probe is `Probe` (its `pilot` counts the calls the TS test counts through `g.pilot = ...`).
##
## Godot-only, the fixture runs (area `minigame_frame`, scripts/godot/dump/minigame_frame.dump.ts): MiniGameStep in a
## real StoryScene of the booted TS (`stage('road')`, `mini(probe, opts)`, `card`), the probe made of the run's spec,
## each step stepped as the dump steps it (the events first: keys, taps, presses and lifts at the retry buttons'
## middles, usingTouch, resizes, notices, SKIP's settle, the runner's stop; then input.update, scene.update,
## scene.render), compared as a trace (README, section 6): the discrete channels exactly (the draws, the running step's
## kind, the step's phase, tries, pending and the input it worded for, the game's counts, notices bottom, size, its own
## draw, the banner tops asked and the barks it heard, every game made, the banner's tone, texts, rect and places, the
## choice's buttons, highlight and show, the game layer's children, metrics.minis, the effects applied, the meters, the
## sounds, the HUD objective's settings and text, set_controls, hush_music, the stage shown, the player off stage, the
## notices, the input, the scene's size), the `clock` channel within 1e-6 (the hold's outroT, the choice's t, the game's
## time); then once more after `runner.stop()`, the hooks fired and the autopilot's next random number.
##
## Godot-only cases: the hold ending exactly as its seconds run out, TRY AGAIN dropping a key pressed with the pick, a
## game with no objective wording none, each update fitting the board first (a width or a height alone) and the game
## playing knowing its clock and its input (the edges a mutation check found the runs missing), the base's defaults and
## its board freed with it, S.mini's record while a script is recorded and `mini_options_of`.

const SCRATCH: String = "user://test-storage/minigame-frame/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const DT: float = 1.0 / 60.0
## The view the fake scene and the dump lay their scenes out for.
const W: float = 216
const H: float = 400
const CAST: Array[String] = ["zampano"]
## The discrete record's channels (the dump's CHANNELS), and those compared within EPS (NEAR).
const CHANNELS: Array[String] = ["draws", "kind", "step", "game", "made", "banner", "choice", "layer", "minis", "applied",
	"meters", "sounds", "objectives", "hud", "controls", "hushes", "stage", "offStage", "notices", "input", "size"]
const NEAR: Array[String] = ["clock"]

var _bank_was: String = ""
## The Game of the running test (`_begin`), its audio as it was, the scenes made over it, and the nodes the step
## queued (freed at the end: the test runner never flushes the queue).
var _game: Game = null
var _audio_was: AudioEngine = null
var _sounds: SoundLog = null
var _scenes: Array[FrameScene] = []
var _queued: Array = []


## The AudioEngine with its `play` calls written down (the TS fake's `audio.play`; the dump wraps it the same way).
class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


## The story HUD with its objective's settings written down (the TS fake's `hud.setObjective`).
class LogHud extends StoryHud:
	var objectives: Array[String] = []

	func _init(p_input: SvInput) -> void:
		super(p_input)

	func set_objective(text: String) -> void:
		objectives.append(text)
		super.set_objective(text)


## A StoryScene whose calls from the frame are written down: `apply` (the effects), `hush_music` (the seconds),
## `set_controls` (`on`, in `controls_set`: StoryScene owns `controls`) and, through its LogHud, the HUD's objective.
## With `fake` the first three only record (the TS test's fake scene); without, they are passed on (the dump's
## wrappers).
class FrameScene extends StoryScene:
	var fake: bool
	var applied: Array = []
	var hushes: Array = []
	var controls_set: Array = []
	var log_hud: LogHud
	var _old_hud: StoryHud

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks, p_fake: bool) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)
		fake = p_fake
		# The HUD swapped for one that writes its objectives down, at the old one's place (the old one is kept: the
		# showcase's view reads its bottom).
		_old_hud = hud
		log_hud = LogHud.new(p_game.input)
		var at: int = _old_hud.get_index()
		ui_layer.remove_child(_old_hud)
		ui_layer.add_child(log_hud)
		ui_layer.move_child(log_hud, at)
		_notices._hud = log_hud
		hud = log_hud
		log_hud.set_title(p_sub.id, p_sub.title)

	func apply(fx: Dictionary) -> void:
		applied.append(fx)
		if not fake:
			super.apply(fx)

	func hush_music(seconds: float = Config.STORY.BAND.HUSH_SECONDS) -> void:
		hushes.append(seconds)
		if not fake:
			super.hush_music(seconds)

	func set_controls(on: bool, action: String = "BARK", run: bool = true, opts: Dictionary = {}) -> void:
		controls_set.append(on)
		if not fake:
			super.set_controls(on, action, run, opts)

	## The TS fake's `controlsOff()`: how often the controls were turned off.
	func controls_off() -> int:
		return controls_set.count(false)

	## The TS fake's `notices(bottom)`: the bottom of the story's notices over the board (the scene is not updated).
	func set_notices(bottom: float) -> void:
		_notices._shown_bottom = bottom

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(_old_hud) and _old_hud.get_parent() == null:
			_old_hud.free()


## Hooks writing their names into `fired`.
class Hooks extends StoryHooks:
	var fired: Array

	func _init(p_fired: Array) -> void:
		fired = p_fired

	func on_finished(_scene: StoryScene) -> void:
		fired.append("finished")

	func on_menu(_scene: StoryScene) -> void:
		fired.append("menu")


## A game that does what the test says: its result, what it saw, and the hooks the frame calls (the TS test's Probe;
## with `ends`, the dump's: its result from its spec, its own random numbers drawn at its start and each update).
class Probe extends MiniGame:
	var result: String = "running"
	var updates: int = 0
	var redraws: int = 0
	var ended: int = 0
	var starts: int = 0
	## What tally() answers (null: it measures nothing).
	var measure: MiniGrade.MiniTally = null
	var tallies: int = 0
	## The pilot calls (the TS test's `g.pilot = () => void piloted++`).
	var piloted: int = 0
	## The notices' bottom it saw at each update.
	var seen: Array[float] = []
	## The banner heights it was asked where its end stands for (the TS test's Placed), and what it answers.
	var asked: Array[float] = []
	var top: Variant = null
	## The dump's probe: which try it is, its ends ([try, update, result]; null: the TS test's probe), its last own draw.
	var index: int = 0
	var ends: Variant = null
	var drawn: float = 0
	## The dump's probe: the barks it heard (a key left pending when it starts would be one).
	var heard: int = 0
	## Godot-only: its layouts (`on_layout`), what it read at each update ([w, h, time, touch]) and the frame's calls in
	## their order ("layout", "start", "redraw", "update", "end").
	var layouts: int = 0
	var saw: Array = []
	var calls: Array[String] = []

	func _init() -> void:
		kind = "Probe"
		objective = "TAP TO ROW"
		key_objective = "SPACE TO ROW"
		ending["won"] = "ALONGSIDE!"
		ending["lost"] = "SWAMPED"

	func tally() -> MiniGrade.MiniTally:
		tallies += 1
		return measure

	func banner_top(banner_h: float) -> Variant:
		asked.append(banner_h)
		return top

	func start(_ctx: StoryScene) -> void:
		starts += 1
		calls.append("start")
		if ends != null:
			drawn = rng()

	func update(_dt: float, ctx: StoryScene) -> String:
		updates += 1
		calls.append("update")
		saw.append([w, h, time, touch])
		if ends != null:
			drawn = rng()
		seen.append(notices_bottom)
		if ends == null:
			return result
		if ctx.game.input.consume("bark"):
			heard += 1
		for e: Variant in ends:
			if int(e[0]) == index and updates >= int(e[1]):
				return str(e[2])
		return "running"

	func on_layout() -> void:
		layouts += 1
		calls.append("layout")

	func redraw() -> void:
		redraws += 1
		calls.append("redraw")

	func end(_ctx: StoryScene) -> void:
		ended += 1
		calls.append("end")

	func pilot(_dt: float, _ctx: StoryScene, _p: Autopilot) -> void:
		piloted += 1

	func draw_n(n: int) -> Array[float]:
		var out: Array[float] = []
		for k: int in n:
			out.append(rng())
		return out

	func size() -> Array[float]:
		return [w, h]


## A game that overrides nothing it may leave (the TS's `new Probe().bannerTop(20)`: the base's answer).
class Plain extends MiniGame:
	func start(_ctx: StoryScene) -> void:
		pass

	func update(_dt: float, _ctx: StoryScene) -> String:
		return "running"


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
	_game = Game.new()
	_audio_was = _game.audio
	_sounds = SoundLog.new(_game.settings)
	_game.audio = _sounds
	_scenes = []
	_queued = []
	return _game


func _end() -> void:
	for s: FrameScene in _scenes:
		_free_scene(s)
	_scenes = []
	for n: Variant in _queued:
		_free_queued(n)
	_queued = []
	_game.audio = _audio_was
	_sounds.free()
	_game.input.override = null
	_game.input.clear_pending()
	_game.free()
	_game = null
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


## The dump's test chapter (level `number`) and its one sub-level, whose script is `script`.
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


## The TS test's `scene(w, h)`: the little of a StoryScene the frame uses, here a real one (fake: it records `apply`,
## `hush_music`, `set_controls` and the HUD's objective, and passes none of the first three on), with a fresh input.
func _scene(w: float = W, h: float = H) -> FrameScene:
	var no_script: Callable = func() -> Array: return []
	var chapter: CampaignTypes.ChapterDef = _chapter_of(1, no_script)
	var s: FrameScene = FrameScene.new(_game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new([]), true)
	s.resize(w, h)
	_game.input.clear_pending()
	_game.input.override = null
	_game.input.using_touch = false
	_sounds.played.clear()
	_scenes.append(s)
	return s


## The stage's Zampanò for a fake scene (the TS fake's `world: { player }`): the road built under it.
static func _staged(s: FrameScene) -> Zampano:
	s.set_stage("road", {"skin": "plain", "at": "S"})
	return s.world.player


## One update of the step, its banner and buttons noted (to free them once taken down).
func _u(step: Step, s: StoryScene) -> String:
	var r: String = step.update(DT, s)
	_note(step)
	return r


func _note(step: Step) -> void:
	var m: MiniGame.MiniGameStep = step
	for n: Variant in [m.banner, m.choice.view if m.choice != null else null, m.game.root if m.game != null else null]:
		if n != null and not _queued.has(n):
			_queued.append(n)


## The middle of a button (where a finger taps it).
static func _middle(b: ButtonList.ListButton) -> Array[float]:
	return [b.x + b.w / 2, b.y + b.h / 2]


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


static func _ids(buttons: Array[ButtonList.ListButton]) -> Array[String]:
	var out: Array[String] = []
	for b: ButtonList.ListButton in buttons:
		out.append(b.id)
	return out


## A factory always giving `g` (the TS's `() => g`).
static func _always(g: MiniGame) -> Callable:
	return func() -> MiniGame: return g


# ------------------------------------------------------------------ MiniGameStep: what every mini-game gets from mini()

func test_turns_the_walk_controls_off_words_the_objective_for_the_input_in_use_draws_a_first_frame() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g))
	step.start(s)
	_note(step)
	check_eq(s.controls_off(), 1, "controls off")
	check_eq(s.log_hud.objectives, ["SPACE TO ROW"] as Array[String], "worded for the keys")
	check_eq(g.starts, 1, "started")
	check_eq(g.redraws, 1, "a first frame")
	# Godot-only: laid out, started, then drawn (its first frame shows what its start set up).
	check_eq(g.calls, ["layout", "start", "redraw"] as Array[String], "in that order")
	# A keyboard player touches the screen: the objective speaks to touch from then on.
	_game.input.using_touch = true
	_u(step, s)
	check_eq(s.log_hud.objectives, ["SPACE TO ROW", "TAP TO ROW"] as Array[String], "worded for touch")
	check(g.touch, "the game told it is touch")
	_u(step, s)
	check_eq(s.log_hud.objectives.size(), 2, "not worded again")
	# Godot-only: the step's kind and play, and S.mini makes the same step.
	check_eq(step.kind, "MiniGameStep", "kind")
	check_eq(step.play, "mini", "play")
	var by_s: Step = S.mini(_always(Probe.new()))
	check(by_s is MiniGame.MiniGameStep, "S.mini makes a MiniGameStep")
	check_eq((by_s as MiniGame.MiniGameStep).options, {}, "S.mini's default options")
	_end()


## Godot-only (a mutation check's edge): a game with no objective words none (`if (text)`), the HUD's own left as it is.
func test_a_game_with_no_objective_words_none() -> void:
	_begin()
	var s: FrameScene = _scene()
	var step: Step = MiniGame.mini(func() -> MiniGame: return Plain.new())
	step.start(s)
	_note(step)
	_u(step, s)
	check_eq(s.log_hud.objectives, [] as Array[String], "nothing worded")
	step.stop(s)
	check_eq(s.log_hud.objectives, [""] as Array[String], "cleared at the stop")
	_end()


func test_an_objective_that_names_no_input_is_the_same_for_both() -> void:
	var a: Plain = Plain.new()
	a.objective = "PUT THE NEWS IN ORDER"
	a.key_objective = ""
	check_eq(MiniGame.objective_for(a, false), "PUT THE NEWS IN ORDER")
	var b: Plain = Plain.new()
	b.objective = "TAP"
	b.key_objective = "SPACE"
	check_eq(MiniGame.objective_for(b, true), "TAP")
	check_eq(MiniGame.objective_for(b, false), "SPACE")


func test_holds_the_board_for_the_outro_then_applies_what_the_result_earned() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g), {"won": {"sentiment": 4.0}, "lost": {"sentiment": 1.0}})
	step.start(s)
	g.result = "won"
	check_eq(_u(step, s), "running", "the end held")
	check_eq(s.applied, [], "nothing applied yet")
	check_eq(s.metrics["minis"], ["Probe:won"], "reported")
	check(_sounds.played.has("star"), "the star")
	var updates: int = g.updates
	var frames: int = 1
	while _u(step, s) == "running":
		frames += 1
		if s.applied != []:
			check(false, "applied during the hold")
			break
		if frames > 1000:
			break
	# Held OUTRO s, the game not updated meanwhile, the effects applied once, as the hold ends.
	check(absf(frames * DT - Config.STORY.MINI.OUTRO) < 0.05, "held OUTRO s (%d frames)" % frames)
	check_eq(g.updates, updates, "not updated during the hold")
	check_eq(s.applied, [{"sentiment": 4.0}], "applied as the hold ends")
	# The runner stops the step: nothing applied a second time.
	step.stop(s)
	check_eq(s.applied, [{"sentiment": 4.0}], "once")
	_end()


func test_a_game_with_no_outro_ends_at_once() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	g.outro = 0
	var step: Step = MiniGame.mini(_always(g), {"won": {"grace": 4.0}})
	step.start(s)
	g.result = "won"
	check_eq(_u(step, s), "done", "done at once")
	check_eq(s.applied, [{"grace": 4.0}], "paid at once")
	_end()


func test_a_lost_game_with_no_retry_ends_lost_its_lost_effects_as_the_hold_ends() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: MiniGame.MiniGameStep = MiniGame.mini(_always(g), {"won": {"sentiment": 4.0}, "lost": {"sentiment": 1.0}})
	step.start(s)
	g.result = "lost"
	check_eq(_u(step, s), "running", "held")
	check(_sounds.played.has("empty"), "the empty sound")
	check(step.choice == null, "no choice")
	check_eq(step.banner.tone, "lost", "the lost tone")
	check_eq(s.applied, [], "nothing yet")
	var n: int = 0
	while _u(step, s) == "running" and n < 1000:
		n += 1
	check_eq(s.applied, [{"sentiment": 1.0}], "the lost effects")
	check_eq(s.metrics["minis"], ["Probe:lost"], "reported")
	_end()


func test_stopped_during_the_hold_the_step_applies_what_was_held_back_first_once() -> void:
	_begin()
	for how: String in ["stop", "settle"]:
		var s: FrameScene = _scene()
		var g: Probe = Probe.new()
		var step: Step = MiniGame.mini(_always(g), {"won": {"sentiment": 4.0}})
		step.start(s)
		g.result = "won"
		_u(step, s)
		_u(step, s)
		check_eq(s.applied, [], how)
		# SKIP SCENE settles the scene before it is committed (StoryScene.settle); the scene's end stops the step.
		if how == "settle":
			step.settle(s)
			check_eq(s.applied, [{"sentiment": 4.0}], how)
		step.stop(s)
		check_eq(s.applied, [{"sentiment": 4.0}], how)
		check_eq(g.ended, 1, how)
	_end()


func test_the_autopilot_is_idle_during_the_outro() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g))
	step.start(s)
	var p: Autopilot = Autopilot.new()
	step.pilot(DT, s, p)
	check_eq(g.piloted, 1, "piloted while it plays")
	g.result = "won"
	_u(step, s)
	step.pilot(DT, s, p)
	check_eq(g.piloted, 1, "idle during the outro")
	_end()


func test_a_resize_lays_the_board_out_again_and_redraws_it_even_when_it_is_not_updated() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g))
	step.start(s)
	var redraws: int = g.redraws
	step.resize(430, 200, s)
	check_eq(g.size(), [430.0, 200.0] as Array[float], "laid out")
	check_eq(g.redraws, redraws + 1, "redrawn")
	# Godot-only: the same size again is no new layout (fit), but a redraw.
	step.resize(430, 200, s)
	check_eq(g.redraws, redraws + 2, "redrawn again")
	_end()


## Godot-only (a mutation check's edge): with steps that sum exactly (0.25 s), a hold of 1.5 s ends on its sixth step,
## when outroT reaches 0 exactly (the hold goes on while `outroT > 0`).
func test_the_hold_ends_as_its_seconds_run_out_exactly() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	g.outro = 1.5
	var step: Step = MiniGame.mini(_always(g), {"won": {"sentiment": 4.0}})
	step.start(s)
	g.result = "won"
	check_eq(step.update(0.25, s), "running", "won: the hold begins")
	for k: int in 5:
		check_eq(step.update(0.25, s), "running", "held, %s s left" % (1.25 - 0.25 * k))
	check_eq(step.update(0.25, s), "done", "0 s left: over")
	check_eq(s.applied, [{"sentiment": 4.0}], "paid as it ends")
	_note(step)
	_end()


## Godot-only (a mutation check's edges): every update first fits the board to the scene's size (`g.fit(ctx.w, ctx.h)`:
## a size the step was not told of, as here, where the scene turns with no current step; a width or a height alone is a
## change), and the game plays knowing its clock (advanced before it plays) and the input in use.
func test_each_update_fits_the_board_first_and_the_game_plays_knowing_its_clock_and_its_input() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g))
	step.start(s)
	_note(step)
	check_eq(g.layouts, 1, "laid out at its start")
	s.resize(430, 200)
	check_eq(g.size(), [216.0, 400.0] as Array[float], "the step not told")
	_game.input.using_touch = true
	_u(step, s)
	check_eq(g.layouts, 2, "fitted")
	check_eq(g.saw.back(), [430.0, 200.0, DT, true], "it plays at the new size, its clock advanced, by touch")
	check_bits(float(g.saw.back()[2]), DT, "its clock")
	_u(step, s)
	check_eq(g.layouts, 2, "the same size: no layout")
	check_bits(float(g.saw.back()[2]), DT + DT, "its clock again")
	s.resize(430, 300)
	_u(step, s)
	check_eq(g.layouts, 3, "a new height alone")
	check_eq([g.saw.back()[0], g.saw.back()[1]], [430.0, 300.0], "the new height")
	s.resize(216, 300)
	_u(step, s)
	check_eq(g.layouts, 4, "a new width alone")
	check_eq([g.saw.back()[0], g.saw.back()[1]], [216.0, 300.0], "the new width")
	_game.input.using_touch = false
	_u(step, s)
	check_eq(g.saw.back()[3], false, "by the keys")
	_end()


## Godot-only: a game is made as the TS class declares it (the base's defaults), and its board (a node) goes with it
## when nothing else holds the board (the TS's collector): never parented, freed with the game; in a parent or
## destroyed (queued), left to them.
func test_a_game_starts_as_the_ts_declares_it_and_its_board_goes_with_it() -> void:
	var g: Plain = Plain.new()
	check_eq([g.kind, g.w, g.h, g.time, g.objective, g.key_objective, g.ending, g.outro, g.retry, g.hides_stage,
		g.hides_player, g.notices_bottom, g.hush_music, g.touch],
		["MiniGame", 216.0, 400.0, 0.0, "", "", {"won": "", "lost": ""}, Config.STORY.MINI.OUTRO, false, false, false, 0.0,
		false, false], "the defaults")
	check_eq(g.ending.keys(), ["won", "lost"], "no rough line unless set")
	check(g.tally() == null, "no tally: every win is clean")
	check(g.banner_top(20) == null, "across the middle")
	var root: Node2D = g.root
	check(root.get_parent() == null, "unparented")
	g = null
	check(not is_instance_valid(root), "freed with its game")
	var holder: Node2D = Node2D.new()
	var kept: Plain = Plain.new()
	holder.add_child(kept.root)
	var held: Node2D = kept.root
	kept = null
	check(is_instance_valid(held), "a board in a parent is left to it")
	holder.free()
	var gone: Plain = Plain.new()
	var queued: Node2D = gone.root
	gone.destroy()
	gone.destroy()
	gone = null
	check(is_instance_valid(queued) and queued.is_queued_for_deletion(), "a destroyed board is left to the queue")
	if is_instance_valid(queued):
		queued.free()


func test_stop_puts_the_stage_back_and_lets_the_game_undo_what_it_changed() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	g.hides_stage = true
	var step: Step = MiniGame.mini(_always(g))
	step.start(s)
	_note(step)
	check(not s.stage_layer.visible, "the stage hidden")
	check_eq(g.root.get_parent(), s.game_layer, "the board in the game layer")
	step.stop(s)
	check(s.stage_layer.visible, "the stage back")
	check_eq(g.ended, 1, "ended")
	check(g.root.is_queued_for_deletion() and g.root.get_parent() == null, "the board destroyed")
	check(is_same((step as MiniGame.MiniGameStep).game, null), "no game")
	_end()


func test_clears_the_games_objective_from_the_hud_when_it_ends_the_next_steps_own_replaces_it() -> void:
	_begin()
	var s: FrameScene = _scene()
	var step: Step = MiniGame.mini(func() -> MiniGame: return Probe.new())
	step.start(s)
	_note(step)
	check_eq(s.log_hud.objectives, ["SPACE TO ROW"] as Array[String])
	step.stop(s)
	check_eq(s.log_hud.objectives.back(), "")
	# A mini-game after it words its own again.
	var next: Step = MiniGame.mini(func() -> MiniGame: return Probe.new())
	next.start(s)
	_note(next)
	check_eq(s.log_hud.objectives, ["SPACE TO ROW", "", "SPACE TO ROW"] as Array[String])
	_end()


func test_a_beat_game_holds_the_music_down_while_it_runs() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	g.hush_music = true
	var step: Step = MiniGame.mini(_always(g))
	step.start(s)
	_u(step, s)
	_u(step, s)
	check_eq(s.hushes.size(), 2, "hushed at each step")
	check_eq(s.hushes, [Config.STORY.MINI.HUSH_HOLD, Config.STORY.MINI.HUSH_HOLD], "for HUSH_HOLD s")
	_end()


func test_tells_the_game_where_the_notices_end_before_every_step_in_the_hold_redraws_only_when_they_change() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g))
	s.set_notices(90)
	step.start(s)
	check_eq(g.notices_bottom, 90.0)
	s.set_notices(100)
	_u(step, s)
	s.set_notices(0)
	_u(step, s)
	check_eq(g.seen, [100.0, 0.0] as Array[float])
	g.result = "won"
	_u(step, s)
	# The hold: nothing updated, the board drawn again once a change, never otherwise.
	var redraws: int = g.redraws
	_u(step, s)
	check_eq(g.redraws, redraws)
	s.set_notices(96)
	_u(step, s)
	check_eq(g.notices_bottom, 96.0)
	check_eq(g.redraws, redraws + 1)
	_u(step, s)
	check_eq(g.redraws, redraws + 1)
	s.set_notices(0)
	_u(step, s)
	check_eq(g.redraws, redraws + 2)
	check_eq(g.seen, [100.0, 0.0, 0.0] as Array[float])
	_end()


func test_keeps_the_stages_player_off_its_drawing_while_a_game_with_hides_player_runs_and_puts_him_back() -> void:
	_begin()
	# To its end.
	if true:
		var s: FrameScene = _scene()
		var player: Zampano = _staged(s)
		var g: Probe = Probe.new()
		g.hides_player = true
		var step: Step = MiniGame.mini(_always(g))
		step.start(s)
		check(player.off_stage, "off while it plays")
		g.result = "won"
		var n: int = 0
		while _u(step, s) == "running" and n < 1000:
			n += 1
			if not player.off_stage:
				check(false, "back during the hold")
				break
		step.stop(s)
		check(not player.off_stage, "back at the stop")
	# Stopped mid-game (the pause's RESTART, SKIP, QUIT).
	if true:
		var s: FrameScene = _scene()
		var player: Zampano = _staged(s)
		var g: Probe = Probe.new()
		g.hides_player = true
		var step: Step = MiniGame.mini(_always(g))
		step.start(s)
		_u(step, s)
		step.stop(s)
		check(not player.off_stage, "back after a stop mid-game")
	# A game without it leaves him be; a stage with no world (a card) takes no harm.
	if true:
		var s: FrameScene = _scene()
		var player: Zampano = _staged(s)
		var step: Step = MiniGame.mini(func() -> MiniGame: return Probe.new())
		step.start(s)
		_note(step)
		check(not player.off_stage, "left be")
		step.stop(s)
		check(not player.off_stage, "left be at the stop")
		var bare: FrameScene = _scene()
		check(bare.world == null, "no world")
		var g: Probe = Probe.new()
		g.hides_player = true
		var lone: Step = MiniGame.mini(_always(g))
		lone.start(bare)
		_note(lone)
		lone.stop(bare)
	_end()


func test_seeds_the_game_once_from_math_random_the_scene_takes_one_draw_whatever_the_game_draws() -> void:
	_begin()
	var s: FrameScene = _scene()
	SvRandom.seed(77)
	var first: float = SvRandom.random()
	SvRandom.seed(77)
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g))
	step.start(s)
	_note(step)
	var calls: int = SvRandom.draws
	var drawn: Array[float] = g.draw_n(5)
	check_eq(SvRandom.draws, calls, "the game's draws are its own")
	check_eq(calls, 1, "one draw")
	var again: Probe = Probe.new()
	again.seed(floorf(first * 4294967296.0))
	var want: Array[float] = again.draw_n(5)
	for k: int in 5:
		check_bits(drawn[k], want[k], "draw %d" % k)
	# Godot-only: unseeded, a game draws the scene's numbers (the TS's `rng = Math.random`).
	var loose: Probe = Probe.new()
	SvRandom.seed(78)
	var x: float = loose.rng()
	SvRandom.seed(78)
	check_bits(x, SvRandom.random(), "unseeded: Math.random")
	_end()


# ------------------------------------------------------------------ the end banner

func test_the_end_banner_sits_across_the_middle_inside_its_sides_under_the_hud_band_sideways() -> void:
	for wh: Array in [[192, 310], [216, 400], [430, 200], [341, 211], [320, 198], [523, 235]]:
		var w: float = wh[0]
		var h: float = wh[1]
		var r: Depth.Rect = ResultBanner.banner_rect(w, h, ResultBanner.banner_text_width(w), 20)
		var at: String = "%s x %s" % [w, h]
		check(r.x >= 0, at)
		check(r.x + r.w <= w, at)
		check(r.y + r.h <= h, at)
		check(r.y >= (Sideways.SIDEWAYS_TOP if w > h else 60.0), at)


func test_the_end_banner_stands_where_the_game_asks_kept_on_the_screen() -> void:
	var text_h: float = 8
	var bh: float = ResultBanner.banner_height(text_h)
	check_eq(ResultBanner.banner_rect(216, 400, 100, text_h, 300.0).y, 300.0)
	check_eq(ResultBanner.banner_rect(216, 400, 100, text_h, 398.0).y, 400 - bh)
	check_eq(ResultBanner.banner_rect(216, 400, 100, text_h, -5.0).y, 0.0)
	check_eq(ResultBanner.banner_rect(430, 200, 100, text_h, 10.0).y, Sideways.SIDEWAYS_TOP)
	var a: Depth.Rect = ResultBanner.banner_rect(216, 400, 100, text_h, null)
	var b: Depth.Rect = ResultBanner.banner_rect(216, 400, 100, text_h)
	check_eq([a.x, a.y, a.w, a.h], [b.x, b.y, b.w, b.h])


func test_asks_the_game_where_its_end_stands_with_the_banners_height_when_it_shows_and_when_the_screen_turns() -> void:
	_begin()
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	g.top = 250.0
	var step: MiniGame.MiniGameStep = MiniGame.mini(_always(g))
	step.start(s)
	_u(step, s)
	check_eq(g.asked, [] as Array[float])
	g.result = "won"
	_u(step, s)
	# One line of the real font is 8 px tall, as the TS's mock: the banner is that plus its padding.
	check_eq(step.banner.line.text_height, 8.0, "one line")
	check_eq(g.asked, [ResultBanner.banner_height(8)] as Array[float])
	check_eq(step.banner.rect.y, 250.0, "where the game asked")
	step.resize(430, 200, s)
	check_eq(g.asked, [ResultBanner.banner_height(8), ResultBanner.banner_height(8)] as Array[float])
	check(Plain.new().banner_top(20) == null, "the base asks for the middle")
	_end()


# ------------------------------------------------------------------ the rough grade

func test_grades_pays_and_answers_the_retry_by_pure_rules() -> void:
	check_eq(MiniGrade.mini_grade(null), "clean")
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(1, 1, "")), "clean")
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(0, 0, "")), "clean")
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(2, 1, "")), "rough")
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(1, 0, "")), "rough")
	var o: Dictionary = {"won": "W", "rough": "R", "lost": "L"}
	check_eq(MiniGrade.mini_reward(o, "won", "clean"), "W")
	check_eq(MiniGrade.mini_reward(o, "won", "rough"), "R")
	check_eq(MiniGrade.mini_reward({"won": "W"}, "won", "rough"), "W")
	check_eq(MiniGrade.mini_reward(o, "lost", "clean"), "L")
	check(MiniGrade.mini_reward({"won": "W"}, "lost", "clean") == null, "undefined")
	check_eq(MiniGrade.retry_pick(1, 1), "retry")
	check_eq(MiniGrade.retry_pick(2, 1), "on")
	check_eq(MiniGrade.retry_pick(1, 0), "on")


## The TS's `play(mistakes, opts)`: a won game whose tally has `mistakes` against 1, played to its end.
func _play_rough(mistakes: float, opts: Dictionary) -> Array:
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	g.measure = MiniGrade.MiniTally.new(mistakes, 1, "TWO SLIPS")
	var step: Step = MiniGame.mini(_always(g), opts)
	step.start(s)
	g.result = "won"
	var n: int = 0
	while _u(step, s) == "running" and n < 1000:
		n += 1
	check_eq(g.tallies, 1, "asked once")
	return [s.applied, s.metrics["minis"]]


func test_a_rough_win_earns_rough_and_the_report_says_so_a_clean_one_or_no_rough_earns_won() -> void:
	_begin()
	var opts: Dictionary = {"won": {"sentiment": 4.0}, "rough": {"sentiment": 2.0}}
	check_eq(_play_rough(2, opts), [[{"sentiment": 2.0}], ["Probe:won(rough)"]])
	check_eq(_play_rough(1, opts), [[{"sentiment": 4.0}], ["Probe:won"]])
	check_eq(_play_rough(2, {"won": {"sentiment": 4.0}}), [[{"sentiment": 4.0}], ["Probe:won(rough)"]])
	# A lost game is never asked its tally.
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	var step: Step = MiniGame.mini(_always(g), opts)
	step.start(s)
	g.result = "lost"
	_u(step, s)
	check_eq(g.tallies, 0, "a lost game is not asked")
	_end()


## The TS's `end(measure, result, own?)`: the banner of a game that ends `result` with that tally (its own rough line
## when given): [tone, sub, the line's text, the heights asked, the sub-line's height].
func _end_banner(measure: MiniGrade.MiniTally, result: String, own: String = "") -> Array:
	var s: FrameScene = _scene()
	var g: Probe = Probe.new()
	g.measure = measure
	if own != "":
		g.ending["rough"] = own
	var step: MiniGame.MiniGameStep = MiniGame.mini(_always(g), {"won": {"sentiment": 4.0}, "rough": {"sentiment": 2.0}})
	step.start(s)
	g.result = result
	_u(step, s)
	var b: ResultBanner = step.banner
	return [b.tone, b.sub_text, _text_of(b.line), g.asked, b.sub.text_height]


func test_a_rough_ends_banner_what_went_wrong_and_a_smaller_reward_under_the_line_unless_the_game_words_it() -> void:
	_begin()
	var slips: MiniGrade.MiniTally = MiniGrade.MiniTally.new(2, 1, "TWO SLIPS")
	var rough: Array = _end_banner(slips, "won")
	check_eq(rough[0], "rough")
	check_eq(rough[2], "ALONGSIDE!")
	check_eq(rough[1], "TWO SLIPS\n%s" % MiniGame.ROUGH_NOTE)
	check_eq(MiniGame.ROUGH_NOTE, "A SMALLER REWARD")
	# The real font: the line 8 px, the gap 3, the two sub-lines 18 (the TS's mock: 8 whatever the text).
	check_eq(rough[4], 18.0, "two sub-lines")
	check_eq(rough[3], [ResultBanner.banner_height(8 + 3 + 18)] as Array[float])
	var plain: Array = _end_banner(null, "won")
	var one_line: Array[float] = [ResultBanner.banner_height(8)]
	check_eq([plain[0], plain[1], plain[2], plain[3]], ["won", "", "ALONGSIDE!", one_line])
	var one: Array = _end_banner(MiniGrade.MiniTally.new(1, 1, "TWO SLIPS"), "won")
	check_eq([one[0], one[1]], ["won", ""])
	var lost: Array = _end_banner(slips, "lost")
	check_eq([lost[0], lost[1], lost[2]], ["lost", "", "SWAMPED"])
	# The game's own rough line, alone on the yellow plate.
	var own: Array = _end_banner(slips, "won", "IN ORDER, AT LAST")
	check_eq([own[0], own[1], own[2], own[3]], ["rough", "", "IN ORDER, AT LAST", one_line])
	var own_clean: Array = _end_banner(null, "won", "IN ORDER, AT LAST")
	check_eq([own_clean[0], own_clean[2]], ["won", "ALONGSIDE!"])
	_end()


func test_a_sub_line_adds_its_gap_and_height_to_the_block_as_wide_as_the_wider_of_the_two() -> void:
	var a: ResultBanner.Block = ResultBanner.banner_block(ResultBanner.Block.new(80, 8), null)
	check_eq([a.w, a.h], [80.0, 8.0])
	var b: ResultBanner.Block = ResultBanner.banner_block(ResultBanner.Block.new(80, 8), ResultBanner.Block.new(128, 18))
	check_eq([b.w, b.h], [128.0, 8.0 + 3 + 18])
	var c: ResultBanner.Block = ResultBanner.banner_block(ResultBanner.Block.new(160, 18), ResultBanner.Block.new(128, 18))
	check_eq([c.w, c.h], [160.0, 18.0 + 3 + 18])


# ------------------------------------------------------------------ TRY AGAIN / GO ON: a lost game with a retry

## The TS's `losing(opts, w, h)`: a step whose game (a new Probe from the factory each time) is lost at its first
## update: [scene, step, made].
func _losing(opts: Variant = null, w: float = W, h: float = H) -> Array:
	var s: FrameScene = _scene(w, h)
	var made: Array = []
	var factory: Callable = func() -> MiniGame:
		var g: Probe = Probe.new()
		g.retry = true
		g.result = "lost"
		made.append(g)
		return g
	var o: Dictionary = opts if opts != null else {"won": {"sentiment": 4.0}, "lost": {"sentiment": 1.0}}
	var step: MiniGame.MiniGameStep = MiniGame.mini(factory, o)
	step.start(s)
	_note(step)
	return [s, step, made]


## Steps until the buttons take a pick (RETRY_DELAY s after the loss).
func _to_live(s: FrameScene, step: MiniGame.MiniGameStep) -> void:
	var n: int = 0
	while not step.choice.live and n < 1000:
		check_eq(_u(step, s), "running", "waiting")
		n += 1


func test_lost_it_applies_nothing_and_waits_the_banner_alone_every_key_and_tap_dropped_for_retry_delay() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	var made: Array = t[2]
	check_eq(_u(step, s), "running")
	check_eq(s.applied, [])
	check_eq(s.metrics["minis"], ["Probe:lost"])
	check(_sounds.played.has("empty"), "the empty sound")
	check_eq(step.banner.tone, "lost")
	var c: RetryChoice = step.choice
	check(c != null, "a choice")
	check_eq(_ids(c.buttons), ["retry", "on"] as Array[String])
	check_eq([_text_of(c.buttons[0].t), _text_of(c.buttons[1].t)],
		[RetryChoice.RETRY_LABELS["retry"], RetryChoice.RETRY_LABELS["on"]])
	check_eq(RetryChoice.RETRY_LABELS, {"retry": "TRY AGAIN", "on": "GO ON"})
	var xy: Array[float] = _middle(c.buttons[0])
	var oxy: Array[float] = _middle(c.buttons[1])
	var k: int = 1
	while k * DT < Config.STORY.MINI.RETRY_DELAY - 1e-9:
		_game.input.trigger("confirm")
		var at: Array[float] = xy if k % 2 == 1 else oxy
		_game.input.push_tap(at[0], at[1])
		check_eq(_u(step, s), "running", "step %d" % k)
		check(not c.view.visible, "hidden at %d" % k)
		check_eq(c.picker.cursor.current(2), -1, "nothing lit at %d" % k)
		k += 1
	check_eq(made.size(), 1)
	check_eq(s.applied, [])
	# Once the buttons show, nothing pressed during the wait is left over.
	check_eq(_u(step, s), "running")
	check(c.live, "live")
	check(c.view.visible, "shown")
	check_eq(c.picker.cursor.current(2), -1, "nothing lit")
	_end()


func test_try_again_by_the_keys_the_first_confirm_only_lights_it_the_second_plays_a_fresh_game() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	var made: Array = t[2]
	_u(step, s)
	_to_live(s, step)
	_game.input.trigger("confirm")
	check_eq(_u(step, s), "running")
	check_eq(step.choice.picker.cursor.current(2), 0, "lit")
	check_eq(made.size(), 1)
	var old: Probe = made[0]
	old.result = "running"
	var draws: int = SvRandom.draws
	_game.input.trigger("confirm")
	check_eq(_u(step, s), "running")
	# One more draw: the fresh game's seed.
	check_eq(SvRandom.draws - draws, 1, "one draw")
	check_eq(made.size(), 2)
	var fresh: Probe = made[1]
	check(old.root.is_queued_for_deletion() and old.root.get_parent() == null, "the old board destroyed")
	check_eq(old.ended, 1)
	check_eq(fresh.starts, 1)
	check_eq(fresh.redraws, 1)
	# Godot-only: the old game told to undo what it changed; the fresh one laid out, started, drawn.
	check_eq(old.calls, ["layout", "start", "redraw", "update", "end"] as Array[String], "the old game's calls")
	check_eq(fresh.calls, ["layout", "start", "redraw"] as Array[String], "the fresh game's calls")
	check(step.choice == null, "no choice")
	check(step.banner == null, "no banner")
	check(is_same(step.game, fresh), "the fresh game")
	check_eq(s.log_hud.objectives, ["SPACE TO ROW", "SPACE TO ROW"] as Array[String])
	check(_sounds.played.has("click"), "the click")
	check_eq(s.applied, [])
	fresh.result = "running"
	_u(step, s)
	check_eq(fresh.updates, 1)
	check_eq(old.updates, 1)
	_end()


## Godot-only (a mutation check's edge): what is pressed with the pick of TRY AGAIN is dropped before the fresh game
## starts (input.clear_pending): a bark pressed with the confirm is not the fresh game's.
func test_try_again_drops_what_was_pressed_with_the_pick() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	var made: Array = t[2]
	_u(step, s)
	_to_live(s, step)
	_game.input.trigger("confirm")
	_u(step, s)
	_game.input.trigger("confirm")
	_game.input.trigger("bark")
	_u(step, s)
	check_eq(made.size(), 2, "a fresh game")
	check(not _game.input.consume("bark"), "the bark dropped")
	_end()


func test_keeps_the_stages_player_off_through_the_choice_and_the_fresh_game_and_puts_him_back() -> void:
	_begin()
	var s: FrameScene = _scene()
	var player: Zampano = _staged(s)
	var made: Array = []
	var factory: Callable = func() -> MiniGame:
		var g: Probe = Probe.new()
		g.retry = true
		g.result = "lost"
		g.hides_player = true
		made.append(g)
		return g
	var step: MiniGame.MiniGameStep = MiniGame.mini(factory)
	step.start(s)
	_u(step, s)
	_to_live(s, step)
	check(player.off_stage, "off through the choice")
	# TRY AGAIN.
	_game.input.trigger("confirm")
	_u(step, s)
	_game.input.trigger("confirm")
	_u(step, s)
	check_eq(made.size(), 2)
	check(player.off_stage, "off through the fresh game")
	# Lost again, GO ON.
	_u(step, s)
	_to_live(s, step)
	var xy: Array[float] = _middle(step.choice.buttons[1])
	_game.input.push_tap(xy[0], xy[1])
	check_eq(_u(step, s), "done")
	step.stop(s)
	check(not player.off_stage, "back")
	_end()


func test_go_on_by_a_tap_the_lost_effects_once_and_the_scene_goes_on() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	var made: Array = t[2]
	_u(step, s)
	_to_live(s, step)
	var xy: Array[float] = _middle(step.choice.buttons[1])
	_game.input.push_tap(xy[0], xy[1])
	check_eq(_u(step, s), "done")
	check_eq(s.applied, [{"sentiment": 1.0}])
	check(_sounds.played.has("click"), "the click")
	step.stop(s)
	check_eq(s.applied, [{"sentiment": 1.0}], "once")
	check_eq(made.size(), 1)
	_end()


func test_go_on_by_the_keys_an_arrow_shows_the_highlight_on_try_again_the_next_moves_it_a_confirm_picks() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	_u(step, s)
	_to_live(s, step)
	var c: RetryChoice = step.choice
	_game.input.trigger("right")
	_u(step, s)
	check_eq(c.picker.cursor.current(2), 0)
	_game.input.trigger("right")
	_u(step, s)
	check_eq(c.picker.cursor.current(2), 1)
	_game.input.trigger("up")
	_u(step, s)
	check_eq(c.picker.cursor.current(2), 0)
	_game.input.trigger("down")
	_u(step, s)
	check_eq(c.picker.cursor.current(2), 1)
	_game.input.trigger("action")
	check_eq(_u(step, s), "done")
	check_eq(s.applied, [{"sentiment": 1.0}])
	_end()


func test_a_finger_put_down_before_the_buttons_show_picks_nothing_when_it_lifts_one_put_down_after_does() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	_u(step, s)
	var c: RetryChoice = step.choice
	var xy: Array[float] = _middle(c.buttons[1])
	# Down during the wait (dropped with the rest), lifted once the buttons show.
	_game.input.push_press(xy[0], xy[1])
	_u(step, s)
	_to_live(s, step)
	_game.input.push_release(xy[0], xy[1])
	check_eq(_u(step, s), "running")
	_game.input.push_release(xy[0], xy[1])
	check_eq(_u(step, s), "running")
	# Down after they showed, lifted steps later: it picks.
	_game.input.push_press(xy[0], xy[1])
	check_eq(_u(step, s), "running")
	_u(step, s)
	_game.input.push_release(xy[0], xy[1])
	check_eq(_u(step, s), "done")
	check_eq(s.applied, [{"sentiment": 1.0}])
	_end()


func test_as_many_tries_as_the_player_likes_both_buttons_every_time_never_anything_applied_on_try_again() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	var made: Array = t[2]
	for k: int in 3:
		_u(step, s)
		_to_live(s, step)
		check_eq(_ids(step.choice.buttons), ["retry", "on"] as Array[String])
		var xy: Array[float] = _middle(step.choice.buttons[0])
		_game.input.push_tap(xy[0], xy[1])
		check_eq(_u(step, s), "running")
	check_eq(made.size(), 4)
	check_eq(s.metrics["minis"], ["Probe:lost", "Probe:lost", "Probe:lost"])
	check_eq(s.applied, [])
	_end()


func test_stopped_while_it_waits_the_loss_stands_as_go_on_once() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	var made: Array = t[2]
	_u(step, s)
	step.settle(s)
	check_eq(s.applied, [{"sentiment": 1.0}])
	step.stop(s)
	check_eq(s.applied, [{"sentiment": 1.0}], "once")
	check_eq((made[0] as Probe).ended, 1)
	_end()


func test_the_music_stays_down_on_every_step_of_the_choice() -> void:
	_begin()
	var s: FrameScene = _scene()
	var factory: Callable = func() -> MiniGame:
		var g: Probe = Probe.new()
		g.retry = true
		g.hush_music = true
		g.result = "lost"
		return g
	var step: Step = MiniGame.mini(factory)
	step.start(s)
	_u(step, s)
	var before: int = s.hushes.size()
	for k: int in 120:
		_u(step, s)
	check_eq(s.hushes.size(), before + 120)
	_end()


func test_the_screen_turned_during_the_choice_the_buttons_under_the_banner_on_the_screen_under_the_hud_band() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	_u(step, s)
	step.resize(430, 200, s)
	var plate: Depth.Rect = step.banner.rect
	var a: ButtonList.ListButton = step.choice.buttons[0]
	var b: ButtonList.ListButton = step.choice.buttons[1]
	for r: ButtonList.ListButton in [a, b]:
		check(r.y >= plate.y + plate.h, "under the plate")
		check(r.y >= Sideways.SIDEWAYS_TOP, "under the HUD band")
		check(r.x >= 0, "on the screen")
		check(r.x + r.w <= 430, "on the screen")
		check(r.y + r.h <= 200, "on the screen")
	# Side by side sideways.
	check_eq(a.y, b.y)
	check(a.x + a.w < b.x, "apart")
	_end()


func test_the_autopilot_tries_again_after_its_first_loss_and_goes_on_after_the_next() -> void:
	_begin()
	var t: Array = _losing()
	var s: FrameScene = t[0]
	var step: MiniGame.MiniGameStep = t[1]
	var made: Array = t[2]
	var p: Autopilot = Autopilot.new(Autopilot.DEFAULT_POLICY)
	var twin: Autopilot = Autopilot.new(Autopilot.DEFAULT_POLICY)
	var run: Callable = func() -> String:
		p.begin_step(DT, s)
		step.pilot(DT, s, p)
		return _u(step, s)
	# First loss.
	run.call()
	var steps: int = 0
	while made.size() == 1:
		steps += 1
		var r: String = run.call()
		if r != "running" or steps >= 500:
			check(false, "running before the retry (%s at %d)" % [r, steps])
			break
	var at: float = steps * DT
	check(at >= Config.STORY.MINI.RETRY_DELAY + Config.STORY.PILOT.RETRY_READ - 1e-9, "not before the read (%s)" % at)
	check(at <= Config.STORY.MINI.RETRY_DELAY + Config.STORY.PILOT.RETRY_READ + 2 * DT + 1e-9, "soon after (%s)" % at)
	# Second loss: GO ON.
	run.call()
	var status: String = "running"
	steps = 0
	while status == "running" and steps < 500:
		status = run.call()
		steps += 1
	check_eq(status, "done")
	check_eq(made.size(), 2)
	check_eq(s.metrics["minis"], ["Probe:lost", "Probe:lost"])
	check_eq(s.applied, [{"sentiment": 1.0}])
	# It drew nothing from its random numbers for the choice.
	check_bits(p.random(), twin.random(), "no draw")
	_game.input.override = null
	_end()


# ------------------------------------------------------------------ TRY AGAIN / GO ON laid out (Sideways.retry_layout)

const _RETRY_SIZES: Array = [[430, 200], [480, 216], [523, 235], [341, 211], [320, 198], [480, 270], [642, 270], [192, 310],
	[200, 430], [216, 400], [270, 437], [270, 643], [180, 291], [187, 302]]


static func _overlap(a: Depth.Rect, b: Depth.Rect) -> bool:
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h


func test_retry_buttons_stand_under_the_end_banner_on_the_screen_apart_16_px_tall_try_again_on_one_line() -> void:
	for wh: Array in _RETRY_SIZES:
		var w: float = wh[0]
		var h: float = wh[1]
		var top: float = Sideways.SIDEWAYS_TOP if w > h else 0.0
		for text_h: float in [8.0, 18.0, 28.0]:
			var banner: Depth.Rect = ResultBanner.banner_rect(w, h, JsMath.min(232, ResultBanner.banner_text_width(w)), text_h)
			var ab: Array[Depth.Rect] = Sideways.retry_layout(w, h, banner)
			for r: Depth.Rect in ab:
				var at: String = "%s x %s, %s" % [w, h, text_h]
				check(r.x >= 0, at)
				check(r.x + r.w <= w, at)
				check(r.y >= top, at)
				check(r.y + r.h <= h - Sideways.RETRY.EDGE, at)
				check_eq(r.h, 16.0, at)
				check(not _overlap(r, banner), at)
				# ButtonList.add wraps a label at w - 8: TRY AGAIN, 9 letters of 8 px.
				check(r.w - 8 >= 8 * "TRY AGAIN".length(), at)
				# Under the plate (the room above it is never needed at these sizes).
				check(r.y >= banner.y + banner.h + Sideways.RETRY.GAP, at)
			check(not _overlap(ab[0], ab[1]), "%s x %s" % [w, h])


func test_retry_buttons_stand_above_the_banner_where_the_screen_has_no_room_under_it() -> void:
	var up: Array[Depth.Rect] = Sideways.retry_layout(216, 400, Depth.Rect.new(20, 340, 176, 40))
	check_eq(up[1].y + up[1].h + Sideways.RETRY.GAP, 340.0)
	var side: Array[Depth.Rect] = Sideways.retry_layout(430, 200, Depth.Rect.new(20, 160, 390, 30))
	check_eq(side[0].y + side[0].h + Sideways.RETRY.GAP, 160.0)
	check_eq(side[0].y, side[1].y)


# ------------------------------------------------------------------ Godot-only: S.mini, mini_options_of

func test_s_mini_records_its_call_while_a_script_is_recorded_and_mini_options_of_reads_the_options() -> void:
	var opts: Dictionary = {"won": {"sentiment": 8.0, "marvel": "THE FLEET LEAVING VENICE"}, "lost": {"sentiment": 2.0}}
	var factory: Callable = func() -> MiniGame: return Probe.new()
	S.begin_recording()
	var token: Step = S.mini(factory, opts)
	S.mini(factory)
	var records: Array = S.end_recording()
	check(token is S.Token, "a token while recording")
	check_eq(records, [{"t": 0, "f": "mini", "a": ["<fn>", opts]}, {"t": 1, "f": "mini", "a": ["<fn>", {}]}])
	var step: Step = S.mini(factory, opts)
	check(step is MiniGame.MiniGameStep, "a MiniGameStep in play")
	check(is_same(MiniGame.mini_options_of(step), opts), "its options")
	check(MiniGame.mini_options_of(S.wait(1)) == null, "another step's: null")


# ------------------------------------------------------------------ the fixture runs (minigame_frame/run_*)

func test_won_with_notices_and_a_touch_as_the_ts() -> void:
	_run("won")


func test_rough_as_the_ts() -> void:
	_run("rough")


func test_rough_in_its_own_words_where_the_game_asks_turned_as_the_ts() -> void:
	_run("rough_own")


func test_rough_with_no_rough_option_as_the_ts() -> void:
	_run("rough_won_only")


func test_a_tally_within_its_clean_count_as_the_ts() -> void:
	_run("clean_tally")


func test_lost_with_no_retry_the_stage_hidden_as_the_ts() -> void:
	_run("lost_final")


func test_try_again_by_keys_the_player_off_the_music_down_as_the_ts() -> void:
	_run("retry_keys")


func test_try_again_twice_by_taps_then_go_on_as_the_ts() -> void:
	_run("retry_taps")


func test_go_on_by_the_arrows_and_a_confirm_as_the_ts() -> void:
	_run("goon_keys")


func test_a_finger_down_before_the_buttons_show_as_the_ts() -> void:
	_run("finger_down")


func test_skip_scenes_settle_during_the_hold_as_the_ts() -> void:
	_run("settle_hold")


func test_skip_scenes_settle_during_the_choice_as_the_ts() -> void:
	_run("settle_choice")


func test_stopped_mid_game_as_the_ts() -> void:
	_run("stop_play")


func test_resized_during_the_play_and_the_hold_as_the_ts() -> void:
	_run("resize_play")


func test_resized_during_the_wait_and_the_choice_as_the_ts() -> void:
	_run("resize_choice")


func test_the_autopilot_tries_again_then_goes_on_as_the_ts() -> void:
	_run("pilot")


func test_no_outro_as_the_ts() -> void:
	_run("no_outro")


func test_no_lines_as_the_ts() -> void:
	_run("no_line")


func test_level_4_the_fade_notice_and_a_touch_player_on_the_keys_as_the_ts() -> void:
	_run("level4")


## The dump's probe of a run's spec, try `index`.
static func _probe_of(spec: Dictionary, index: int) -> Probe:
	var g: Probe = Probe.new()
	g.index = index
	g.ends = spec["ends"]
	if spec.has("won"):
		g.ending["won"] = str(spec["won"])
	if spec.has("lost"):
		g.ending["lost"] = str(spec["lost"])
	if spec.has("rough"):
		g.ending["rough"] = str(spec["rough"])
	g.retry = bool(spec.get("retry", false))
	g.hides_stage = bool(spec.get("hidesStage", false))
	g.hides_player = bool(spec.get("hidesPlayer", false))
	g.hush_music = bool(spec.get("hushMusic", false))
	if spec.has("outro"):
		g.outro = float(spec["outro"])
	var m: Variant = spec.get("measure")
	if m != null:
		g.measure = MiniGrade.MiniTally.new(float(m[0]), float(m[1]), str(m[2]))
	g.top = spec.get("top")
	return g


func _run(run_name: String) -> void:
	var fx: Dictionary = Fixtures.load("minigame_frame/run_" + run_name)
	var game: Game = _begin(str(fx["bank"]))
	SvRandom.seed(int(fx["seed"]))
	var made: Array = []
	var steps: Array = []
	var spec: Dictionary = fx["probe"]
	var opts: Dictionary = fx["opts"]
	var factory: Callable = func() -> MiniGame:
		var g: Probe = _probe_of(spec, made.size() + 1)
		made.append(g)
		return g
	var script: Callable = func() -> Array:
		var m: Step = S.mini(factory, opts)
		steps.append(m)
		return [S.stage("road", [], {"skin": "plain", "at": "S"}), m, S.card("OVER", "THE GAME IS OVER", {"seconds": 0.5})]
	var chapter: CampaignTypes.ChapterDef = _chapter_of(int(fx["level"]), script)
	var fired: Array = []
	var scene: FrameScene = FrameScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new(fired),
		false)
	scene.resize(W, H)
	_scenes.append(scene)
	var pilot: Autopilot = Autopilot.new(Autopilot.DEFAULT_POLICY) if fx["pilot"] else null
	game.input.clear_pending()
	game.input.override = null
	game.input.using_touch = bool(fx["touch"])
	scene.pilot = pilot
	scene.enter()
	check_eq(steps.size(), 1, "one mini step")
	if steps.size() != 1:
		_end()
		return
	var step: MiniGame.MiniGameStep = steps[0]
	var events: Array = fx["events"]
	var ev_ptr: int = 0
	var n_steps: int = int(fx["steps"])
	var t: RunTrace = RunTrace.new(fx["channels"])
	var diff: String = _compare(t, _row(scene, step, made), 0)
	for k: int in range(1, n_steps + 1):
		if diff != "":
			break
		while ev_ptr < events.size() and int(events[ev_ptr][0]) == k:
			_event(scene, events[ev_ptr])
			ev_ptr += 1
		game.input.update(DT)
		scene.update(DT)
		scene.render(1, DT)
		_note(step)
		diff = _compare(t, _row(scene, step, made), k)
	if diff == "":
		# What StoryScene.exit does first (`runner.stop()`): the step running stops, recorded as STEPS + 1.
		scene._runner.stop()
		_note(step)
		diff = _compare(t, _row(scene, step, made), n_steps + 1)
	if diff != "":
		failures.append("%s: %s" % [current, diff])
	else:
		check_eq(ev_ptr, events.size(), "every event applied")
		_deep_check(fired, fx["fired"], "the hooks")
		if fx["pilotNext"] != null:
			check_bits(pilot.random(), float(fx["pilotNext"]), "the autopilot drew nothing for the choice")
	check_eq((fx["errors"] as Array).size(), 0, "the TS logged no error")
	scene.exit()
	for g: Variant in made:
		_queued.append((g as Probe).root)
	_end()


## A recorded event applied before its step (the dump's, buttons resolved to coordinates).
func _event(scene: FrameScene, ev: Array) -> void:
	var input: SvInput = scene.game.input
	match str(ev[1]):
		"key":
			input.trigger(str(ev[2]))
		"tap":
			input.push_tap(float(ev[2]), float(ev[3]))
		"press":
			input.push_press(float(ev[2]), float(ev[3]))
		"release":
			input.push_release(float(ev[2]), float(ev[3]))
		"touch":
			input.using_touch = bool(ev[2])
		"resize":
			scene.resize(float(ev[2]), float(ev[3]))
		"notice":
			scene.notice(str(ev[2]))
		"settle":
			scene.settle()
		"stop":
			scene._runner.stop()
		_:
			check(false, "an unknown event %s" % str(ev))


## Step k's record, as the dump's `record` writes it.
func _row(scene: FrameScene, step: MiniGame.MiniGameStep, made: Array) -> Dictionary:
	var cur: Step = scene.current
	var g: Probe = step.game as Probe
	var b: ResultBanner = step.banner
	var ch: RetryChoice = step.choice
	var world: World = scene.world
	var layer: Array = []
	for n: Node in scene.game_layer.get_children():
		var label: String = "other"
		for p: int in made.size():
			if is_same((made[p] as Probe).root, n):
				label = "probe%d" % (p + 1)
		if label == "other" and b != null and is_same(n, b):
			label = "banner"
		if label == "other" and ch != null and is_same(n, ch.view):
			label = "choice"
		layer.append(label)
	var made_rows: Array = []
	for q: Variant in made:
		var p: Probe = q
		made_rows.append([float(p.updates), float(p.ended), p.root.is_queued_for_deletion()])
	var banner_row: Variant = null
	if b != null:
		banner_row = [b.tone, b.sub_text, _text_of(b.line), _text_of(b.sub), b.sub.visible,
			{"x": b.rect.x, "y": b.rect.y, "w": b.rect.w, "h": b.rect.h}, [b.line.position.x, b.line.position.y],
			[b.sub.position.x, b.sub.position.y]]
	var choice_row: Variant = null
	if ch != null:
		var buttons: Array = []
		for q: ButtonList.ListButton in ch.buttons:
			buttons.append([q.id, q.x, q.y, q.w, q.h, _text_of(q.t)])
		choice_row = [ch.live, ch.view.visible, buttons, float(ch.picker.cursor.current(2))]
	var game_row: Variant = null
	if g != null:
		var sz: Array[float] = g.size()
		game_row = [float(g.index), float(g.updates), float(g.redraws), float(g.starts), float(g.ended), float(g.tallies),
			float(g.piloted), g.touch, g.notices_bottom, g.seen.back() if not g.seen.is_empty() else 0.0, sz[0], sz[1], g.drawn,
			g.asked.duplicate(), float(g.heard)]
	var words: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		words.append(n.words)
	var row: Dictionary = {
		"draws": float(SvRandom.draws),
		"kind": cur.kind if cur != null else null,
		"step": [step._phase, float(step._tries), step._pending, step._worded_for],
		"game": game_row,
		"made": made_rows,
		"banner": banner_row,
		"choice": choice_row,
		"layer": layer,
		"minis": (scene.metrics["minis"] as Array).duplicate(),
		"applied": scene.applied.duplicate(),
		"meters": (scene.state["meters"] as Dictionary).duplicate(),
		"sounds": Array(_sounds.played.duplicate()),
		"objectives": Array(scene.log_hud.objectives.duplicate()),
		"hud": _text_of(scene.log_hud._objective),
		"controls": scene.controls_set.duplicate(),
		"hushes": scene.hushes.duplicate(),
		"stage": scene.stage_layer.visible,
		"offStage": world.player.off_stage if world != null else null,
		"notices": [scene.notices_bottom, words],
		"input": scene.game.input.using_touch,
		"size": [scene.w, scene.h],
		"clock": [step._outro_t, ch.t if ch != null else null, g.time if g != null else null],
	}
	scene.applied.clear()
	_sounds.played.clear()
	scene.log_hud.objectives.clear()
	scene.controls_set.clear()
	scene.hushes.clear()
	return row


## A run's expected record: the channels as they change ([step, value] each), and what each holds now.
class RunTrace extends RefCounted:
	var channels: Dictionary
	var ptr: Dictionary = {}
	var want: Dictionary = {}

	func _init(p_channels: Dictionary) -> void:
		channels = p_channels


## Step `k`'s record against the dump's: "" when they agree, else the first difference.
static func _compare(t: RunTrace, row: Dictionary, k: int) -> String:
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
	return ""


func _deep_check(got: Variant, want: Variant, msg: String) -> void:
	var d: String = _diff(got, want, msg)
	if d != "":
		failures.append("%s: %s" % [current, d])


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
