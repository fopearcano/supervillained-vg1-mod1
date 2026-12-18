extends TestCase
## Port of tests/bridgeGame.test.ts: the flying bridge played (godot/src/story/minigames/bridge.gd, BridgeGame), every
## it() a test_* method (the autopilot's per-difficulty it()s as loops). The TS mocks its view (it keeps the frames it is
## given and who it was dressed as) and fakes the little of a StoryScene the game uses; here the game runs on a real
## StoryScene of the booted game (chapter 7, no stage: its world null, as the TS's fake scene; the dog played set on
## the scene, so `costume` is the real one: played as Sbrimbrulon, his knight for Zampano's), its notices written down
## (`LogScene`), its sounds written down (`SoundLog`, swapped in for the game's audio), and its view swapped, as it is
## made, for a subclass that writes down each frame and each skin it is dressed in (`BridgeLog`, through the probe game
## `BridgeProbe`, which also writes down its update's results and the events it tells); as the TS's mock, that view draws
## nothing (`Rec.paint_every` 0; and the sky's painting is not read back for it), and the autopilot's many games hand
## their frames to views that do not write them down either (`_mocked`). The TS fake's `noticesBottom` set by hand is the
## scene's notice stack's `_shown_bottom` set by hand.
##
## Then (Godot) the fixtures of area `bridge_game` (scripts/godot/dump/bridge_game.dump.ts): `made` (BRIDGE_NOTICES,
## bridge_rough_line over counts, the game as made, 7.7's mini() options against ch7.gd's 7.7 (its one bridge step,
## since phase 13) and DEBUG > GAMES' bridge row, which copies them as level data); `starts` (the game started on scenes of each kind: the breach's palette as it is, with a wall of
## its own, its wall taken out, its stone too, no stage; at each difficulty, as each dog: its config, its state, the skin worn, its first frame);
## `pilot_cases` (the pilot once on crafted states: a sweep of the sea, the aim's and the crest's thresholds exactly,
## the lock and the look timer at 0 and a hair over, no opening at all and one alone, held the needle at the hold's
## threshold and a hair under, the haul timer); `edges` (one update, a few for a gust, on crafted states and input: the guard exactly and a hair under, each
## drop's outcome on a still sea by each key, the streak's sounds, the wait running, the shouts by turns, the shout's and
## the lean's time running out exactly, the thirds' splits exactly and a hair outside at three widths, two on a side, one
## on each, every drop key held, each man over, a gust, a tear); and the runs, BridgeGame as a `mini()` step in a real StoryScene with a test chapter of level 7, by press
## schedules (taps and presses at x positions, a finger lifting, the keys, presses in the guard, turned sideways and
## back, the input switched) and by the Autopilot at each difficulty at skills 0.7 and 0, upright and sideways, touch
## and keys, compared as traces (README, section 6): the discrete channels exactly (SvRandom's draws, the running step's
## kind, the mini step's phase, tries, pending effects, banner and choice, the game's kind, touch and view, the skins
## worn, the state's discrete part, the glue's shout, shouts, lean and clear top, the update's results, the events told,
## each frame's discrete part, the sounds with their options, the notices with their colours and delays, the scene's
## notices' bottom, the HUD's objective, the minis, the meters, the stage shown, the tally, the autopilot's timers) and
## the continuous values within 1e-6 (the game's time, the hold, the scene's mini time, the state's continuous part, the
## glue's lean and shout timers, each frame's continuous part, the autopilot's random state and timers) on the steps the
## dump recorded them (the scripted runs' view draws one frame in 7, the autopilot's none); the end state and config of
## the run, whole.

const SCRATCH: String = "user://test-storage/bridge_game/"
const DT: float = 1.0 / 60.0
const W: float = 216
const H: float = 464
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const CAST: Array[String] = ["zampanoKnight", "sbrimbrulonKnight", "bagnaskizEmperor", "king", "varangian", "knight"]
## The discrete record's channels (the dump's CHANNELS).
const CHANNELS: Array[String] = ["draws", "kind", "step", "game", "worn", "s", "glue", "result", "told", "paints",
	"sounds", "notices", "nb", "hud", "minis", "meters", "stage", "tally", "pilot"]

var _bank_was: String = ""
## The game's own audio while a SoundLog stands in for it.
var _audio_was: AudioEngine = null


## What the view was handed (the TS mock's `frames` and `worn`), the results of the game's updates and the events it
## told.
class Rec extends RefCounted:
	var frames: Array[BridgeView.BridgeFrame] = []
	var worn: Array[String] = []
	var results: Array[String] = []
	var told: Array[String] = []
	## The view draws every so many frames it is handed (1: each; 0: none, as the TS's mock: the autopilot's long runs;
	## the scripted runs draw one in 7, so the view is drawn through their states without drawing each step).
	var paint_every: int = 1
	## Nothing written down either (the autopilot's many games of the TS test, whose frames nothing reads).
	var mute: bool = false
	## Frames handed so far.
	var handed: int = 0


class BridgeLog extends BridgeView:
	var rec: Rec = null

	func _init(p_rec: Rec) -> void:
		super()
		rec = p_rec
		# The sky's painting read back only for a view that draws (the base's constructor skipped it: `rec` unset).
		if rec.paint_every != 0 and not rec.mute:
			super._load_art()

	func _load_art() -> void:
		if rec != null:
			super._load_art()

	func wear(skin: String) -> void:
		if not rec.mute:
			rec.worn.append(skin)
		super.wear(skin)

	func paint(f: BridgeView.BridgeFrame) -> void:
		if rec.mute:
			return
		rec.frames.append(f)
		if rec.paint_every != 0 and rec.handed % rec.paint_every == 0:
			super.paint(f)
		rec.handed += 1


## The bridge, its view swapped for a BridgeLog as it is made, its results and the events it tells written down.
class BridgeProbe extends BridgeGame:
	var rec: Rec

	func _init(p_rec: Rec) -> void:
		super()
		rec = p_rec
		var old: BridgeView = _view
		root.remove_child(old)
		old.free()
		_view = BridgeLog.new(rec)
		root.add_child(_view)

	func update(dt: float, ctx: StoryScene) -> String:
		var r: String = super.update(dt, ctx)
		if not rec.mute:
			rec.results.append(r)
		return r

	func _tell(e: String, ctx: StoryScene) -> void:
		if not rec.mute:
			rec.told.append(e)
		super._tell(e, ctx)


## The AudioEngine with its `play` calls written down ([name, options]; the dump wraps `game.audio.play`).
class SoundLog extends AudioEngine:
	var played: Array = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append([sound_name, opts.duplicate(true)])
		return super.play(sound_name, opts)

	func names() -> Array:
		var out: Array = []
		for p: Array in played:
			out.append(p[0])
		return out


## A scene whose notices are written down ([text, colour, delay]; the dump wraps `scene.notice`).
class LogScene extends StoryScene:
	var notices: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		notices.append([text, color, delay])
		super.notice(text, color, delay)

	## The notices' words (the TS fake's `notices`).
	func said() -> Array:
		var out: Array = []
		for n: Array in notices:
			out.append(n[0])
		return out


## Hooks writing their names into `fired`.
class Hooks extends StoryHooks:
	var fired: Array

	func _init(p_fired: Array) -> void:
		fired = p_fired

	func on_finished(_scene: StoryScene) -> void:
		fired.append("finished")

	func on_menu(_scene: StoryScene) -> void:
		fired.append("menu")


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
	var game: Game = Game.new()
	_audio_was = game.audio
	game.audio = SoundLog.new(game.settings)
	return game


func _end(game: Game) -> void:
	game.input.override = null
	game.input.clear_pending()
	var sounds: AudioEngine = game.audio
	game.audio = _audio_was
	_audio_was = null
	sounds.free()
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


## A test chapter of level `number` and its one sub-level (`id`, `title`), whose script is `script`.
static func _chapter_of(number: int, id: String, title: String, script: Callable) -> CampaignTypes.ChapterDef:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(id, title, "A TEST.", "ADAPTATION", script)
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


## The little of a StoryScene the bridge uses (the TS's `scene()`): a scene of chapter 7 with no stage (its world null),
## the dog played (`played`: the TS's `costume`), at `difficulty`, its input emptied. Its notices and its game's sounds
## are written down (LogScene, SoundLog: emptied here).
func _scene(game: Game, difficulty: String = "knight", played: String = "zampano") -> LogScene:
	game.difficulty = difficulty
	game.input.override = null
	game.input.clear_pending()
	(game.audio as SoundLog).played.clear()
	var chapter: CampaignTypes.ChapterDef = _chapter_of(7, "7.7", "The hole in the wall", func() -> Array: return [])
	var sc: LogScene = LogScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new([]))
	sc.play_as = played
	sc.resize(W, H)
	return sc


## The TS's `begin`: made, seeded, laid out, started, drawn.
static func _start(g: BridgeGame, ctx: StoryScene, seed_value: float = 7) -> BridgeGame:
	g.seed(seed_value)
	g.layout(W, H)
	g.start(ctx)
	g.redraw()
	return g


## A probe game writing down into a fresh Rec, its view drawing nothing (the TS's mock; `paint_every` 0).
static func _probe() -> BridgeProbe:
	var rec: Rec = Rec.new()
	rec.paint_every = 0
	return BridgeProbe.new(rec)


## The TS's `step`: the game's clock, then its update (no input update: the TS test's neither).
static func _step(g: BridgeGame, ctx: StoryScene) -> String:
	g.time += DT
	return g.update(DT, ctx)


static func _last_frame(g: BridgeProbe) -> BridgeView.BridgeFrame:
	return g.rec.frames[g.rec.frames.size() - 1]


## Puts the sea one step before a moment a drop bites the left opening (the axe-man at the right one).
func _before_bite(g: BridgeGame) -> void:
	var s: FlyingBridge.BridgeState = g.s
	var cfg: Dictionary = g.cfg
	s.axe = 2
	s.axe_t = 99
	var t: float = 0.0
	while t < 60.0:
		var tip: FlyingBridge.Tip = FlyingBridge.tip_at(t + DT, cfg)
		if tip.at_tower and absf(tip.x - float((cfg["OPENINGS"] as Array)[0])) < float(cfg["BITE_X"]) * 0.5:
			s.t = t
			return
		t += DT
	failures.append("%s: no bite in a minute" % current)


## Held at the middle opening, no gust for a while.
static func _held(g: BridgeGame) -> FlyingBridge.BridgeState:
	var s: FlyingBridge.BridgeState = g.s
	s.phase = "hold"
	s.bit = 1
	s.needle = 0
	s.gust_t = 99
	return s


static func _sound_names(game: Game) -> Array:
	return (game.audio as SoundLog).names()


## Every field of a frame, in its order (the TS's toEqual of two frames).
static func _frame_all(f: BridgeView.BridgeFrame) -> Array:
	return [f.w, f.h, f.wall, f.skin, f.touch, f.phase, f.t, f.tip_x, f.lift, f.at_tower, f.openings, f.axe, f.bit, f.lock,
		f.cause, f.streak, f.lock_max, f.needle, f.needle_max, f.band, f.tear, f.crossed, f.crossers, f.crossing, f.lean,
		f.shout, f.shout_t, f.clear_top]


## Every field of a state, in the TS literal's order.
static func _state_all(s: FlyingBridge.BridgeState) -> Array:
	return [s.phase, s.t, s.lock, s.axe, s.axe_t, s.bit, s.needle, s.tear_t, s.cross_t, s.crossed, s.gust, s.gust_left,
		s.gust_t, s.misses, s.tears, s.streak, s.free_at, s.cause]


## The TS state's keys, in its literal's order (`_state_all`'s).
const STATE_KEYS: Array[String] = ["phase", "t", "lock", "axe", "axeT", "bit", "needle", "tearT", "crossT", "crossed", "gust",
	"gustLeft", "gustT", "misses", "tears", "streak", "freeAt", "cause"]


static func _state_dict(s: FlyingBridge.BridgeState) -> Dictionary:
	var out: Dictionary = {}
	var v: Array = _state_all(s)
	for k: int in STATE_KEYS.size():
		out[STATE_KEYS[k]] = v[k]
	return out


# --- describe('the flying bridge played (BridgeGame)') -------------------------------------------------------------------

func test_drops_where_the_finger_goes_down_judged_at_that_step_a_finger_lifting_drops_nothing() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var g: BridgeGame = _start(_probe(), a)
	_before_bite(g)
	game.input.push_press(W / 2, 300)
	_step(g, a)
	check_eq(g.s.phase, "hold")
	check(a.said().has("THE BRIDGE BITES! HOLD HER THERE"), "the bite's notice: %s" % str(a.said()))

	var b: LogScene = _scene(game)
	var h: BridgeGame = _start(_probe(), b)
	_before_bite(h)
	game.input.push_release(W / 2, 300)
	_step(h, b)
	check_eq(h.s.phase, "drop")
	check_bits(h.s.lock, 0)
	g = null
	h = null
	a = null
	b = null
	_end(game)


func test_drops_on_space_enter_j_x_action_or_up_all_at_once_counted_once() -> void:
	var game: Game = _begin()
	for action: String in ["confirm", "action", "pee", "up"]:
		var a: LogScene = _scene(game)
		var g: BridgeGame = _start(_probe(), a)
		_before_bite(g)
		game.input.trigger(action)
		_step(g, a)
		check_eq(g.s.phase, "hold", action)
	# Space (pee + confirm) and UP in one step: one drop, nothing left over for the next (past
	# the opening guard, in the trough: a miss).
	var a2: LogScene = _scene(game)
	var g2: BridgeGame = _start(_probe(), a2)
	g2.s.t = 0.5
	game.input.trigger("pee")
	game.input.trigger("confirm")
	game.input.trigger("up")
	_step(g2, a2)
	check_bits(g2.s.lock, Config.STORY.BRIDGE.RECOIL)
	check_bits(g2.s.misses, 1)
	for k: String in ["confirm", "pee", "up", "action"]:
		check_eq(game.input.consume(k), false, k)
	g2 = null
	a2 = null
	_end(game)


func test_presses_in_its_first_choice_guard_s_meant_for_the_card_before_it_drop_nothing_and_are_not_kept() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var g: BridgeGame = _start(_probe(), a)
	game.input.push_press(W / 2, 300)
	game.input.trigger("action")
	_step(g, a)
	check_eq([g.s.lock, g.s.misses], [0.0, 0.0])
	check_eq(game.input.consume("action"), false)
	check_eq(game.input.consume_presses().size(), 0)
	# To the end of the guard, a press drops nothing; past it, the same press is a drop.
	while g.s.t + DT < Config.STORY.CHOICE_GUARD:
		game.input.trigger("action")
		_step(g, a)
	check_bits(g.s.misses, 0)
	for k: int in 2:
		game.input.trigger("action")
		_step(g, a)
	check_bits(g.s.misses, 1)
	g = null
	a = null
	_end(game)


func test_a_miss_shows_on_the_board_why_and_its_wait_not_as_a_notice_a_miss_in_a_row_says_steady_with_a_dull_sound() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var g: BridgeProbe = _start(_probe(), a) as BridgeProbe
	g.s.t = 0.5
	game.input.trigger("action")
	_step(g, a)
	check_eq(a.said(), [])
	check_eq([_last_frame(g).cause, _last_frame(g).streak], ["air", 1.0])
	# toBeCloseTo(x, 9): within 5e-10.
	check_abs(_last_frame(g).lock_max, Config.STORY.BRIDGE.AXE_RECOIL + Config.STORY.BRIDGE.MASH_MAX, 5e-10)
	check_bits(_last_frame(g).lock, Config.STORY.BRIDGE.RECOIL)
	check(not _sound_names(game).has("empty"), "no dull sound yet")
	while g.s.lock > 0:
		_step(g, a)
	game.input.trigger("action")
	_step(g, a)
	check_bits(g.s.streak, 2)
	check_eq([_last_frame(g).cause, _last_frame(g).streak], ["air", 2.0])
	check_abs(g.s.lock, Config.STORY.BRIDGE.RECOIL + Config.STORY.BRIDGE.MASH_STEP, 5e-10)
	check(_sound_names(game).has("empty"), "the dull sound: %s" % str(_sound_names(game)))
	check_eq(a.said(), [])
	g = null
	a = null
	_end(game)


func test_a_tear_makes_no_notice_either_the_bar_says_torn_its_cause_with_the_hurt_sound() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var g: BridgeProbe = _start(_probe(), a) as BridgeProbe
	var s: FlyingBridge.BridgeState = _held(g)
	var k: int = 0
	while k < 200 and s.phase == "hold":
		s.needle = Config.STORY.BRIDGE.TEAR + 0.1
		_step(g, a)
		k += 1
	check_eq(s.phase, "drop")
	check_eq(a.said(), [])
	check(_sound_names(game).has("hurt"), "the hurt sound")
	check_eq([_last_frame(g).cause, _last_frame(g).lock], ["tore", Config.STORY.BRIDGE.RECOIL])
	check_bits(FlyingBridge.bridge_mistakes(s), 1)
	g = null
	a = null
	_end(game)


func test_its_measure_the_misses_and_the_tears_more_than_story_bridge_clean_of_them_is_rough() -> void:
	var game: Game = _begin()
	var g: BridgeGame = _start(_probe(), _scene(game))
	var s: FlyingBridge.BridgeState = g.s
	var t: MiniGrade.MiniTally = g.tally()
	check_eq([t.mistakes, t.clean, t.line], [0.0, Config.STORY.BRIDGE.CLEAN, BridgeGame.bridge_rough_line(0)])
	check_bits(Config.STORY.BRIDGE.CLEAN, 1)
	s.misses = 1
	check_eq(MiniGrade.mini_grade(g.tally()), "clean")
	s.tears = 1
	check_eq([g.tally().mistakes, g.tally().line], [2.0, "MISSED TWICE"])
	check_eq(MiniGrade.mini_grade(g.tally()), "rough")
	s.misses = 5
	check_eq(g.tally().line, "MISSED 6 TIMES")
	# One line of the end's banner at the narrowest view (MiniTally.line).
	for n: int in range(int(Config.STORY.BRIDGE.CLEAN) + 1, 100):
		check(BridgeGame.bridge_rough_line(n).length() <= 18, str(n))
	g = null
	s = null
	_end(game)


func test_before_the_drop_the_ropes_have_nothing_to_haul_the_arrows_and_the_sides_make_no_sound_and_move_nothing() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var g: BridgeProbe = _start(_probe(), a) as BridgeProbe
	game.input.trigger("left")
	game.input.trigger("right")
	_step(g, a)
	check(not _sound_names(game).has("click"), "no click")
	check_bits(_last_frame(g).lean, 0)
	# Not kept for later either: held next step, nothing hauls.
	_held(g)
	_step(g, a)
	check(not _sound_names(game).has("click"), "no click held")
	g = null
	a = null
	_end(game)


func test_held_a_finger_down_on_a_side_third_or_an_arrow_hauls_that_rope_with_a_click_and_a_turn_toward_it() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var g: BridgeProbe = _start(_probe(), a) as BridgeProbe
	var s: FlyingBridge.BridgeState = _held(g)
	s.t = 0
	game.input.push_press(10, 400)
	_step(g, a)
	var roll: float = Config.STORY.BRIDGE.ROLL * JsMath.sin(Config.STORY.BRIDGE.ROLL_RATE * DT) * DT
	# toBeCloseTo(x, 6): within 5e-7.
	check_abs(s.needle, -Config.STORY.BRIDGE.NUDGE + roll, 5e-7)
	check(_sound_names(game).has("click"), "a click")
	check_bits(_last_frame(g).lean, -1)
	# The middle third hauls nothing.
	var before: float = s.needle
	game.input.push_press(W / 2, 400)
	_step(g, a)
	check(absf(s.needle - before) < 0.02, "the middle hauls nothing")
	# He turns back once HAUL_LEAN is over.
	for k: int in int(ceilf(Config.STORY.BRIDGE.HAUL_LEAN / DT)) + 1:
		_step(g, a)
	check_bits(_last_frame(g).lean, 0)
	game.input.trigger("right")
	_step(g, a)
	check_bits(_last_frame(g).lean, 1)
	g = null
	a = null
	_end(game)


func test_dresses_the_one_at_the_ropes_in_zampano_s_dream_costume_for_whoever_is_played() -> void:
	var game: Game = _begin()
	var g: BridgeProbe = _start(_probe(), _scene(game, "knight", "sbrimbrulon")) as BridgeProbe
	check_eq(g.rec.worn, ["sbrimbrulonKnight"] as Array[String])
	check_eq(_last_frame(g).skin, "sbrimbrulonKnight")
	var z: BridgeProbe = _start(_probe(), _scene(game)) as BridgeProbe
	check_eq(_last_frame(z).skin, "zampanoKnight")
	g = null
	z = null
	_end(game)


func test_draws_a_first_frame_on_start_and_redraw_draws_the_same_state_again_without_reading_input_or_changing_it() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var g: BridgeProbe = _start(_probe(), a) as BridgeProbe
	check_eq(g.rec.frames.size(), 1)
	# (The TS fake's noticesBottom set to 130: the scene's notice stack's bottom, set by hand.)
	a._notices._shown_bottom = 130
	check_bits(a.notices_bottom, 130)
	g.touch = true
	_step(g, a)
	var f: BridgeView.BridgeFrame = _last_frame(g)
	check_bits(f.clear_top, 130)
	check_eq(f.touch, true)
	check_bits(f.needle_max, Config.STORY.BRIDGE.NEEDLE_MAX)
	var s: Array = _state_all(g.s)
	game.input.trigger("action")
	game.input.push_press(W / 2, 300)
	g.redraw()
	check_eq(_frame_all(_last_frame(g)), _frame_all(f))
	check_eq(_state_all(g.s), s)
	check_eq(game.input.consume("action"), true)
	check_eq(game.input.consume_presses().size(), 1)
	g = null
	a = null
	_end(game)


func test_cannot_be_lost_once_everyone_is_over_it_is_won_with_the_line_its_banner_shows() -> void:
	var game: Game = _begin()
	var g: BridgeGame = BridgeGame.new()
	check_eq(g.ending, {"won": "THE BRIDGE HOLDS", "lost": ""})
	check(str(g.ending["won"]).length() <= 24, "one line")
	check_eq(g.key_objective, "")
	var a: LogScene = _scene(game)
	var h: BridgeGame = _start(_probe(), a)
	var s: FlyingBridge.BridgeState = _held(h)
	s.crossed = Config.STORY.BRIDGE.CROSSERS - 1
	s.cross_t = Config.STORY.BRIDGE.CROSS_EACH - DT / 2
	(game.audio as SoundLog).played.clear()
	check_eq(_step(h, a), "won")
	check_eq(a.said()[a.said().size() - 1], "THEY LASH THE SHIP TO THE TOWER")
	# The last man over plays no coin: the end's star (MiniGameStep, the same step) is his sound.
	check(not _sound_names(game).has("coin"), "no coin")
	g = null
	h = null
	s = null
	a = null
	_end(game)


## A frame log that neither draws nor writes down (the TS test's mocked view, for its autopilot's games).
static func _mocked() -> BridgeProbe:
	var rec: Rec = Rec.new()
	rec.paint_every = 0
	rec.mute = true
	return BridgeProbe.new(rec)


## Plays a game with the autopilot as the TS test does (the pilot, then the step, at most 60 * 180 steps) on the scene
## `a` (one for the many games: the game reads only its difficulty, the costume and the notices' bottom from it): [result,
## the game's highest streak, its mistakes, its crossed].
func _autoplay(game: Game, a: LogScene, difficulty: String, game_seed: float, skill: float, pilot_seed: float) -> Array:
	game.difficulty = difficulty
	(game.audio as SoundLog).played.clear()
	a.notices.clear()
	var g: BridgeGame = _start(_mocked(), a, game_seed)
	var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", skill, "knight", pilot_seed))
	var r: String = "running"
	var max_streak: float = 0
	var k: int = 0
	while k < 60 * 180 and r == "running":
		p.begin_step(DT, a)
		g.pilot(DT, a, p)
		r = _step(g, a)
		max_streak = maxf(max_streak, g.s.streak)
		k += 1
	game.input.override = null
	game.input.clear_pending()
	return [r, max_streak, FlyingBridge.bridge_mistakes(g.s), g.s.crossed]


# (The TS's `for (const difficulty of DIFFICULTIES) for (const skill of [0.4, 1]) it(...)`: six it()s, one loop.)
func test_the_autopilot_gets_everyone_over_at_each_difficulty_and_skill() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	for d: String in Config.DIFFICULTIES:
		for skill: float in [0.4, 1.0]:
			var got: Array = _autoplay(game, a, d, 11, skill, 3)
			check_eq(got[0], "won", "%s, skill %s" % [d, skill])
			check_bits(got[3], Config.STORY.BRIDGE.CROSSERS, "%s, skill %s" % [d, skill])
	a = null
	_end(game)


func test_the_autopilot_never_mashes_the_drop_and_plays_a_clean_bridge_the_playtest_keeps_its_rewards() -> void:
	var game: Game = _begin()
	var a: LogScene = _scene(game)
	var games: int = 0
	var clean: int = 0
	var max_streak: float = 0
	for d: String in Config.DIFFICULTIES:
		for skill: float in [0.4, 0.7, 1.0]:
			for seed_value: int in range(1, 21):
				var got: Array = _autoplay(game, a, d, 100 + seed_value, skill, seed_value)
				max_streak = maxf(max_streak, got[1])
				check_eq(got[0], "won", "%s %s %d" % [d, skill, seed_value])
				games += 1
				if float(got[2]) <= Config.STORY.BRIDGE.CLEAN:
					clean += 1
	check(max_streak <= 1, "the highest streak: %s" % max_streak)
	check(float(clean) / games >= 0.95, "clean %d of %d" % [clean, games])
	a = null
	_end(game)


# --- Godot: what the game is made of (fixture bridge_game/made) ---------------------------------------------------------

func test_its_notices_its_rough_lines_and_the_game_as_made_are_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("bridge_game/made")
	check_eq(_diff(BridgeGame.BRIDGE_NOTICES, fx["notices"], "BRIDGE_NOTICES"), "")
	check_eq((fx["lines"] as Array).size(), 129, "the counts")
	for row: Array in fx["lines"]:
		check_eq(BridgeGame.bridge_rough_line(float(row[0])), row[1], "bridge_rough_line(%s)" % JsNumber.bits(float(row[0])))
	var want: Dictionary = fx["game"]
	var g: BridgeGame = BridgeGame.new()
	var t: MiniGrade.MiniTally = g.tally()
	var got: Dictionary = {
		"kind": g.kind,
		"objective": g.objective,
		"keyObjective": g.key_objective,
		"ending": g.ending,
		"retry": g.retry,
		"outro": g.outro,
		"hidesStage": g.hides_stage,
		"hidesPlayer": g.hides_player,
		"hushMusic": g.hush_music,
		"tally": [t.mistakes, t.clean, t.line],
		"s": _state_dict(g.s),
		"cfg": g.cfg,
		"skin": g._skin,
		"wall": g._wall,
		"glue": [g._shout, g._shout_t, g._shouts, g._lean, g._lean_t, g._clear_top],
	}
	check_eq(_diff(got, want, "the game as made"), "")
	# 7.7's bridge as the dump finds it (sceneOf): its sub-level in its chapter (ch7.gd since phase 13) and its one mini()
	# step whose factory makes a BridgeGame, the step's options the TS's.
	var sc: Dictionary = fx["scene"]
	check_eq([sc["id"], sc["number"], sc["title"]], ["7.7", 7.0, "The hole in the wall"])
	var found: Variant = Chapters.find_sub_level("7.7")
	check(found != null, "7.7 is ported")
	if found != null:
		var ch: CampaignTypes.ChapterDef = (found as Dictionary)["chapter"]
		var sub: CampaignTypes.SubLevelDef = ch.sub_levels[int((found as Dictionary)["index"])]
		check_eq([sub.id, float(ch.number), sub.title], [sc["id"], sc["number"], sc["title"]], "7.7's chapter")
		var hits: Array[MiniGame.MiniGameStep] = []
		var script_steps: Array[Step] = sub.script_fn.call()
		for st: Step in script_steps:
			if st.play != "mini" or not st is MiniGame.MiniGameStep or not (st as MiniGame.MiniGameStep)._factory.is_valid():
				continue
			var made_by: MiniGame = (st as MiniGame.MiniGameStep)._factory.call()
			if made_by is BridgeGame:
				hits.append(st as MiniGame.MiniGameStep)
		check_eq(hits.size(), 1, "7.7 plays one bridge")
		if hits.size() == 1:
			check_eq(_diff(MiniGame.mini_options_of(hits[0]), sc["opts"], "7.7's step's options"), "")
	# DEBUG > GAMES' bridge row copies the same options as level data (it plays the bridge alone).
	var row: Dictionary = DebugGames.DEBUG_GAMES["bridge"]
	check_eq([row["id"], float(row["chapter"]), row["title"]], [sc["id"], sc["number"], sc["title"]], "the GAMES row")
	var steps: Array[Step] = DebugGames.debug_game_script("bridge")
	check_eq(steps.size(), 2, "the stage, then the bridge")
	if steps.size() == 2:
		check_eq(_diff(MiniGame.mini_options_of(steps[1]), sc["opts"], "7.7's options"), "")
		var made: MiniGame = (steps[1] as MiniGame.MiniGameStep)._factory.call()
		check_eq(made.kind, "BridgeGame", "the GAMES row makes a bridge")
	g = null


# --- Godot: started on scenes of each kind (fixture bridge_game/starts) -------------------------------------------------

## The dump's OWN_WALL: a wall unlike any stone.
const OWN_WALL: Array = ["#102030", "#405060", "#708090"]


func test_a_game_started_reads_the_difficulty_the_dog_played_and_the_stage_s_masonry_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("bridge_game/starts")
	var rows: Array = fx["rows"]
	check_eq(rows.size(), 45, "the starts")
	var game: Game = _begin(str(fx["bank"]))
	# (The dump builds a scene for each row; here one for each palette, the difficulty and the dog played set on it for
	# each row: the game reads nothing else from it.)
	var scene: LogScene = null
	var palette: String = ""
	for row: Dictionary in rows:
		var at: String = "%s, %s, as %s" % [row["palette"], row["difficulty"], row["playAs"]]
		if row["palette"] != palette:
			if scene != null:
				scene.exit()
				_free_scene(scene)
			palette = row["palette"]
			scene = _staged(game, palette)
		game.difficulty = row["difficulty"]
		scene.play_as = row["playAs"]
		var g: BridgeProbe = _probe()
		g.layout(216, 400)
		g.start(scene)
		g.redraw()
		var f: BridgeView.BridgeFrame = _last_frame(g)
		var got: Dictionary = {
			"cfg": g.cfg, "s": _state_dict(g.s), "skin": g._skin, "wall": g._wall, "worn": g.rec.worn,
			"frame": [_frame_disc(f), _frame_cont(f)], "frames": float(g.rec.frames.size()),
		}
		var want: Dictionary = row.duplicate()
		for k: String in ["palette", "difficulty", "playAs"]:
			want.erase(k)
		check_eq(_diff(got, want, at), "")
		game.input.clear_pending()
	if scene != null:
		scene.exit()
		_free_scene(scene)
	_end(game)


## A scene of chapter 7 entered on the breach (its palette as it is, with a wall of its own, its wall taken out, its stone
## too) or on no stage, held on a card, as the dump's starts build it.
func _staged(game: Game, palette: String) -> LogScene:
	var staged: bool = palette != "no stage"
	var script: Callable = func() -> Array:
		var out: Array = []
		if staged:
			out.append(S.stage("breach", [], {}))
		out.append(S.card("WAIT", "A TEST", {"seconds": 99.0}))
		return out
	var chapter: CampaignTypes.ChapterDef = _chapter_of(7, "7.7", "The hole in the wall", script)
	var scene: LogScene = LogScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new([]))
	scene.resize(216, 400)
	scene.enter()
	if palette == "a wall of its own":
		# (The delivered breach's wall is its stone: a wall unlike any stone tells which the game reads first.)
		var own: Dictionary = scene.world.palette.duplicate()
		own["wall"] = OWN_WALL.duplicate()
		scene.world.palette = own
	if palette == "no wall" or palette == "no wall, no stone":
		var wd: World = scene.world
		var copy: Dictionary = wd.palette.duplicate()
		copy.erase("wall")
		if palette == "no wall, no stone":
			copy.erase("stone")
		wd.palette = copy
	return scene


# --- Godot: one step on crafted states (fixture bridge_game/edges) ------------------------------------------------------

## The TS glue's private fields, by the dump's names.
const GLUE_KEYS: Dictionary = {"shout": "_shout", "shoutT": "_shout_t", "shouts": "_shouts", "lean": "_lean", "leanT": "_lean_t"}


## Each crafted case of the dump played as it did (a game seeded 7, laid out, started on a scene of chapter 7 with no
## stage at KNIGHT; its config set to the case's (the tuned one, or a crafted one: a still sea), its state's fields and
## its glue set, the input pushed, then its updates): after each update its result, its state whole, the events told, the
## sounds, the notices, the frame handed to the view and the glue, exactly.
func test_one_step_on_crafted_states_the_guard_s_edge_the_thirds_splits_the_drops_the_sounds_and_the_notices_as_the_ts() -> void:
	var rows: Array = Fixtures.load("bridge_game/edges")
	check_eq(rows.size(), 95, "the cases")
	var game: Game = _begin()
	game.difficulty = "knight"
	var sounds: SoundLog = game.audio as SoundLog
	for row: Dictionary in rows:
		var at: String = str(row["name"])
		var sc: LogScene = _scene(game, "knight")
		sc.resize(float(row["w"]), float(row["h"]))
		game.input.using_touch = row["touch"]
		var g: BridgeProbe = _probe()
		g.seed(7)
		g.layout(float(row["w"]), float(row["h"]))
		g.start(sc)
		g.cfg = row["cfg"]
		var set: Dictionary = row["set"]
		for key: String in set:
			var k: int = STATE_KEYS.find(key)
			check(k >= 0, "%s: a state's field %s" % [at, key])
			g.s.set(_snake(key), set[key])
		var glue: Dictionary = row.get("glue", {})
		for key: String in glue:
			g.set(GLUE_KEYS[key], glue[key])
		g.touch = row["touch"]
		for op: Array in row["ops"]:
			match str(op[0]):
				"press":
					game.input.push_press(float(op[1]), float(op[2]))
				"tap":
					game.input.push_tap(float(op[1]), float(op[2]))
				"release":
					game.input.push_release(float(op[1]), float(op[2]))
				"key":
					game.input.trigger(str(op[1]))
				_:
					check(false, "%s: op %s" % [at, str(op)])
		g.rec.frames.clear()
		sounds.played.clear()
		sc.notices.clear()
		var want_steps: Array = row["steps"]
		for n: int in want_steps.size():
			g.time += DT
			var r: String = g.update(DT, sc)
			var f: BridgeView.BridgeFrame = _last_frame(g)
			var got: Array = [r, _state_dict(g.s), g.rec.told.duplicate(), sounds.played.duplicate(true), sc.notices.duplicate(true),
				_frame_disc(f), _frame_cont(f), [g._shout, g._shouts, g._lean, g._lean_t, g._shout_t, g._clear_top]]
			g.rec.told.clear()
			sounds.played.clear()
			sc.notices.clear()
			g.rec.frames.clear()
			check_eq(_diff(got, want_steps[n], "%s, update %d" % [at, n + 1]), "")
		game.input.clear_pending()
	game.input.using_touch = false
	_end(game)


## A state's field by the TS's name (camelCase) as the port names it (snake_case).
static func _snake(key: String) -> String:
	return key.to_snake_case()


# --- Godot: the pilot at its thresholds (fixture bridge_game/pilot_cases) -----------------------------------------------

## Each pilot call of the dump's crafted states (a fresh Autopilot, its timers set first where the case says; one game
## whose state and config are set for each, as the TS's fresh game's are): what it pressed, the autopilot's random state
## and timers, exactly.
func test_the_pilot_decides_at_its_thresholds_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("bridge_game/pilot_cases")
	var game: Game = _begin()
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	var cases: Array = fx["cases"]
	check_eq(cases.size(), 692, "the cases")
	var g: BridgeGame = BridgeGame.new()
	var pressed_any: int = 0
	for n: int in cases.size():
		var c: Array = cases[n]
		var cfg: Dictionary = (fx["cfgs"] as Array)[int(c[0])]
		g.cfg = cfg
		var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
		s.phase = c[1]
		s.t = float(c[2])
		s.axe = float(c[3])
		s.lock = float(c[4])
		s.needle = float(c[5])
		s.bit = 1.0 if c[1] == "hold" else -1.0
		g.s = s
		var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", float(c[6]), "knight", float(c[7])))
		for t: Array in c[8]:
			p._timers[str(t[0])] = float(t[1])
		g.pilot(DT, sc, p)
		var pressed: Array = []
		for a: String in ["action", "left", "right", "confirm"]:
			pressed.append(input.consume(a))
		input.clear_pending()
		if pressed.has(true):
			pressed_any += 1
		var timers: Array = []
		for key: String in p._timers:
			timers.append([key, p._timers[key]])
		var at: String = "case %d (%s, t %s, skill %s, seed %s)" % [n, c[1], JsNumber.to_str(float(c[2])),
			JsNumber.to_str(float(c[6])), c[7]]
		check_eq(_diff([pressed, float(p._rng_state), timers], c[9], at), "")
	check(pressed_any > 100, "presses among the cases (%d)" % pressed_any)
	g = null
	sc = null
	_end(game)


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


# --- Godot: the runs (fixtures bridge_game/run_*) -----------------------------------------------------------------------

func test_the_bridge_by_taps_by_keys_and_on_no_stage_as_the_ts() -> void:
	for n: String in ["taps_upright", "keys_sideways", "plain_upright"]:
		_trace(n)


func test_the_autopilot_gets_everyone_over_at_each_difficulty_at_skills_0_7_and_0_as_the_ts() -> void:
	for d: String in Config.DIFFICULTIES:
		for skill: int in [7, 0]:
			_trace("pilot_%s_%d" % [d, skill])


## A frame's discrete part (the dump's frameDisc).
static func _frame_disc(f: BridgeView.BridgeFrame) -> Array:
	return [f.w, f.h, f.wall.duplicate(), f.skin, f.touch, f.phase, f.at_tower, f.openings.duplicate(), f.axe, f.bit, f.cause,
		f.streak, f.lock_max, f.needle_max, f.band, f.tear, f.crossed, f.crossers, f.lean, f.shout, f.clear_top]


## A frame's continuous part (the dump's frameCont).
static func _frame_cont(f: BridgeView.BridgeFrame) -> Array:
	return [f.t, f.tip_x, f.lift, f.lock, f.needle, f.crossing, f.shout_t]


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The autopilot's timers' keys in their order (the TS Map's).
static func _timer_keys(p: Autopilot) -> Array:
	var keys: Array = []
	for key: String in p._timers:
		keys.append(key)
	return keys


## A step's record (the dump's `row` and its continuous values): {row, cont}.
static func _record(scene: LogScene, ms: MiniGame.MiniGameStep, rec: Rec, sounds: SoundLog) -> Dictionary:
	var cur: Step = scene.current
	var pilot: Autopilot = scene.pilot
	var g: BridgeGame = ms.game as BridgeGame
	var t: MiniGrade.MiniTally = g.tally() if g != null else null
	var frames: Array[BridgeView.BridgeFrame] = rec.frames.duplicate()
	rec.frames.clear()
	var paints: Array = []
	for f: BridgeView.BridgeFrame in frames:
		paints.append(_frame_disc(f))
	var ran: Array = rec.results.duplicate()
	rec.results.clear()
	var told: Array = rec.told.duplicate()
	rec.told.clear()
	var played: Array = sounds.played.duplicate(true)
	sounds.played.clear()
	var notices: Array = scene.notices.duplicate(true)
	scene.notices.clear()
	var row: Dictionary = {
		"draws": float(SvRandom.draws),
		"kind": cur.kind if cur != null else null,
		"step": [ms._phase, float(ms._tries), ms._pending, [ms.banner.tone, ms.banner.sub_text] if ms.banner != null else null,
			ms.choice != null],
		"game": [g.kind, g.touch, g.w, g.h] if g != null else null,
		"worn": rec.worn.duplicate(),
		"s": [g.s.phase, g.s.axe, g.s.bit, g.s.crossed, g.s.misses, g.s.tears, g.s.streak, g.s.cause] if g != null else null,
		"glue": [g._shout, g._shouts, g._lean, g._clear_top] if g != null else null,
		"result": ran if not ran.is_empty() else null,
		"told": told,
		"paints": paints,
		"sounds": played,
		"notices": notices,
		"nb": scene.notices_bottom,
		"hud": _text_of(scene.hud._objective),
		"minis": (scene.metrics["minis"] as Array).duplicate(),
		"meters": scene.state["meters"],
		"stage": scene.stage_layer.visible,
		"tally": [t.mistakes, t.clean, t.line] if t != null else null,
		"pilot": _timer_keys(pilot) if pilot != null else null,
	}
	var cont: Array = [g.time if g != null else 0.0, ms._outro_t, float(scene.metrics["miniTime"])]
	if g != null:
		var s: FlyingBridge.BridgeState = g.s
		cont.append_array([s.t, s.lock, s.axe_t, s.needle, s.tear_t, s.cross_t, s.gust, s.gust_left, s.gust_t, s.free_at,
			g._lean_t, g._shout_t])
	for f: BridgeView.BridgeFrame in frames:
		cont.append_array(_frame_cont(f))
	if pilot != null:
		# Its random state (an integer below 2^32: compared exactly within the tolerance) and its timers.
		cont.append(float(pilot._rng_state))
		for key: String in pilot._timers:
			cont.append(pilot._timers[key])
	return {"row": row, "cont": cont}


## A run's expected record: the discrete channels as they change ([step, value] each), the counts of the continuous
## values ([step, n]) and the offset of the next continuous value in the binary.
class RunTrace extends RefCounted:
	var channels: Dictionary
	var ptr: Dictionary = {}
	var want: Dictionary = {}
	var counts: Array
	var count_ptr: int = 0
	var count: int = 0
	var off: int = 0

	func _init(p_channels: Dictionary, p_counts: Array) -> void:
		channels = p_channels
		counts = p_counts


## Step `k`'s record against the dump's ("" when they agree, else the first difference); the continuous values only on
## a step the dump recorded them (`cont_too`).
static func _compare(t: RunTrace, got: Dictionary, bin: PackedFloat64Array, k: int, cont_too: bool) -> String:
	var row: Dictionary = got["row"]
	for n: String in CHANNELS:
		var list: Array = t.channels[n]
		var at: int = int(t.ptr.get(n, 0))
		while at < list.size() and int(list[at][0]) <= k:
			t.want[n] = list[at][1]
			at += 1
		t.ptr[n] = at
		var d: String = _diff(row[n], t.want.get(n), "step %d %s" % [k, n])
		if d != "":
			return d
	if not cont_too:
		return ""
	while t.count_ptr < t.counts.size() and int(t.counts[t.count_ptr][0]) <= k:
		t.count = int(t.counts[t.count_ptr][1])
		t.count_ptr += 1
	var values: Array = got["cont"]
	if values.size() != t.count:
		return "step %d: %d continuous values, expected %d" % [k, values.size(), t.count]
	var want_values: Array = Array(bin.slice(t.off, t.off + t.count))
	t.off += t.count
	return _diff(values, want_values, "step %d continuous" % k, EPS)


## A fixture run replayed: its scene built as the dump built it, its ops applied (or its autopilot), each step's
## record compared.
func _trace(run_name: String) -> void:
	var fx: Dictionary = Fixtures.load("bridge_game/run_" + run_name)
	var lay: Dictionary = Fixtures.load("bridge_game/run_%s_cont" % run_name)
	var bin: PackedFloat64Array = Fixtures.doubles("bridge_game/run_%s_cont.bin" % run_name)
	check_eq(bin.size(), int(lay["values"]), "%s: the binary's doubles" % run_name)
	var recorded: Dictionary = {}
	for k: Variant in lay["at"]:
		recorded[int(k)] = true
	var spec: Dictionary = fx["spec"]
	var game: Game = _begin(str(fx["bank"]))
	game.difficulty = str(spec["difficulty"])
	var sounds: SoundLog = game.audio as SoundLog
	SvRandom.seed(int(spec["seed"]))
	var rec: Rec = Rec.new()
	# The autopilot's long runs hand the view its frames without the view drawing them (the scripted runs draw one in 7).
	rec.paint_every = 0 if spec["pilot"] != null else 7
	var built: Array = []
	var fired: Array = []
	var opts: Dictionary = fx["opts"]
	var stage_key: Variant = spec["stage"]
	var script: Callable = func() -> Array:
		var m: Step = MiniGame.mini(func() -> MiniGame: return BridgeProbe.new(rec), opts)
		built.append(m)
		var out: Array = []
		if stage_key != null:
			out.append(S.stage(str(stage_key), [], {}))
		out.append(m)
		out.append(S.card("OVER", "THE GAME IS OVER", {"seconds": 0.5}))
		return out
	var chapter: CampaignTypes.ChapterDef = _chapter_of(int(spec["number"]), spec["id"], spec["title"], script)
	var scene: LogScene = LogScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new(fired))
	scene.play_as = spec["playAs"]
	scene.resize(float(spec["w"]), float(spec["h"]))
	var pilot: Autopilot = null
	if spec["pilot"] != null:
		var pp: Dictionary = spec["pilot"]
		pilot = Autopilot.new(Autopilot.PilotPolicy.new(pp["choice"], float(pp["skill"]), "knight", float(pp["seed"])))
	game.input.clear_pending()
	game.input.override = null
	game.input.using_touch = spec["touch"]
	sounds.played.clear()
	scene.pilot = pilot
	scene.enter()
	check_eq(built.size(), 1, "%s: one mini step" % run_name)
	var ms: MiniGame.MiniGameStep = built[0]
	var steps: int = int(fx["steps"])
	var ops: Array = spec["ops"]
	var t: RunTrace = RunTrace.new(fx["channels"], lay["counts"])
	var diff: String = _compare(t, _record(scene, ms, rec, sounds), bin, 0, true)
	var ptr: int = 0
	var done_at: int = -1
	for k: int in range(1, steps + 1):
		if diff != "":
			break
		while ptr < ops.size() and int(ops[ptr][0]) == k:
			var op: Array = ops[ptr]
			match str(op[1]):
				"press":
					game.input.push_press(float(op[2]), float(op[3]))
				"tap":
					game.input.push_tap(float(op[2]), float(op[3]))
				"release":
					game.input.push_release(float(op[2]), float(op[3]))
				"key":
					game.input.trigger(str(op[2]))
				"touch":
					game.input.using_touch = op[2]
				"resize":
					scene.resize(float(op[2]), float(op[3]))
				_:
					diff = "op %s" % str(op)
			ptr += 1
		game.input.update(DT)
		scene.update(DT)
		scene.render(1, DT)
		if done_at < 0 and scene.current != ms:
			done_at = k
		if diff == "":
			diff = _compare(t, _record(scene, ms, rec, sounds), bin, k, recorded.has(k))
	if diff == "":
		# What StoryScene.exit does first (`runner.stop()`): a mini step still running settles and clears; recorded as
		# step STEPS + 1 (the dump's).
		scene._runner.stop()
		diff = _compare(t, _record(scene, ms, rec, sounds), bin, steps + 1, true)
	if diff != "":
		failures.append("%s: %s: %s" % [current, run_name, diff])
	else:
		check_eq(t.off, bin.size(), "%s: every continuous value read" % run_name)
		check_eq(ptr, ops.size(), "%s: every op applied" % run_name)
		check_eq(done_at, int(fx["doneAt"]), "%s: the mini step done" % run_name)
		var g: BridgeGame = ms.game as BridgeGame
		if g != null:
			check_eq(_diff({"s": _state_dict(g.s), "cfg": g.cfg}, fx["end"], "%s: the end state" % run_name), "")
	scene.exit()
	check_eq(fired, fx["fired"], "%s: the hooks" % run_name)
	check_eq((fx["errors"] as Array).size(), 0, "%s: the TS logged no error" % run_name)
	game.input.clear_pending()
	game.input.using_touch = false
	_free_scene(scene)
	_end(game)
