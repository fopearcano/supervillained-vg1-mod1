extends TestCase
## Port of tests/actionGamesInput.test.ts: the action games (godot/src/story/minigames/action.gd, ActionGames: LaddersGame,
## TugGame, BoatGame) read a finger where it goes down (SvInput.consume_presses) and the keys, and draw through their
## views. The TS stands its views in with mocks (what they are made with and the frames they are given); here the games
## run on a real StoryScene of the booted game (no stage: its world null, as the TS's fake scene; chapter 4, the dog
## played set on the scene) and their views are the real ones, swapped after start() for subclasses that write each
## frame down (`LaddersLog`, `BoatLog`, `TugLog`, made with what the game made its view with) through the probe games
## (`LaddersProbe`, `TugProbe`, `BoatProbe`: the games themselves, their start() swapping the view, their update()
## writing its result down); the autopilot's games of the TS test, whose frames nothing reads, hand theirs to views that
## neither draw nor write down (`_mocked`: the TS's mocks draw nothing). The TS fake HUD ends at 40; the real one, with
## no objective, ends above the meters' column too, so the band's foot is the same (checked).
##
## Then (Godot) the fixture runs of area `action_games` (scripts/godot/dump/action_games.dump.ts): the ladders (5.2's
## options), the boat (4.2's) and the tugs (7.1's and 7.7's) as `mini()` steps (MiniGame.mini: the MiniGameStep) in a
## real StoryScene with a test chapter of their level, by press schedules (presses and taps at x positions across the
## width, keys, the input switched, turned sideways and back, the palette's swatches taken out) and by the Autopilot
## at each difficulty and at skills 0 and 1, upright and sideways (the views handed their frames without drawing them;
## the scripted runs draw), compared as traces (README, section 6): the discrete
## channels exactly (SvRandom's draws, the running step's kind, the mini step's phase, tries, pending effects, banner
## and choice, the game's kind, touch and view, what its view was made with, its discrete state, its update's results,
## each frame handed to the view (its discrete part and its view part: size, touch, the ladders' layout and wall), the
## sounds with their options, the notices with their colours and delays, the HUD's objective, the minis, the meters,
## the stage shown, the tally, the autopilot's timers) and the continuous values within 1e-6 (the game's time, the hold,
## the scene's mini time, the game's continuous state, each frame's continuous part, the autopilot's random state and
## timers: what the games draw from it and tick even where no press follows) on the steps the dump recorded them. And
## each game's pilot called once on crafted states (fixture `action_games/pilot_cases`): the ladders' threat at its
## thresholds (a stone's warning exactly over, its height exactly his or his plus the reach), the edges, every ladder
## taken, a slide, the timers; the boat's draw with its timer out and running; the tug's.

const SCRATCH: String = "user://test-storage/action_games_input/"
const DT: float = 1.0 / 60.0
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const CAST: Array[String] = ["zampano", "zampanoKnight", "sbrimbrulon", "sbrimbrulonKnight", "watson", "watsonKnight",
	"prince", "confusioneKnight"]
## The discrete record's channels (the dump's CHANNELS).
const CHANNELS: Array[String] = ["draws", "kind", "step", "game", "made", "s", "result", "paints", "view", "sounds",
	"notices", "hud", "minis", "meters", "stage", "tally", "pilot"]

const LADDERS: Dictionary = {"rungs": 99.0, "objective": "CLIMB THE LADDER, AVOID THE STONES", "won": "UP AND OVER!"}
const TUG: Dictionary = {"objective": "HOLD HIM", "label": {"touch": "MASH!", "keys": "SPACE!"}, "lost": "HE WRIGGLES FREE",
	"friend": "confusioneKnight"}
const BOAT: Dictionary = {"objective": "EASE THE SKIFF ALONGSIDE", "won": "ALONGSIDE!", "mate": "watson"}

var _bank_was: String = ""


## What the views were handed (the TS mocks' `seen`), and the results of the games' updates.
class Rec extends RefCounted:
	## Each frame as handed: a LaddersFrame, a BoatFrame, or the tug's [w, h, pos, time, since_pull, touch].
	var frames: Array = []
	## Each frame's record as the dump writes it when it is handed: {disc, view, cont}.
	var paints: Array = []
	var results: Array = []
	## The views' own drawing skipped (the TS's mocks draw nothing): the autopilot's long runs, where only the frames
	## handed to the view count.
	var quiet: bool = false
	## Nothing written down either (the autopilot's games of the TS test, whose frames nothing reads).
	var mute: bool = false


## A ladders' layout as the dump writes it: [base, step, cover, warnY, [bar], zones or null].
static func _layout_of(L: Sideways.LaddersLayout) -> Array:
	var zones: Variant = null
	if L is Sideways.LaddersSideways:
		var zs: Array = []
		for z: Depth.Rect in (L as Sideways.LaddersSideways).zones:
			zs.append([z.x, z.y, z.w, z.h])
		zones = zs
	return [L.base, L.step, L.cover, L.warn_y, [L.bar.x, L.bar.y, L.bar.w, L.bar.h], zones]


class LaddersLog extends LaddersView:
	var rec: Rec

	func _init(skin: String, p_rec: Rec) -> void:
		super(skin)
		rec = p_rec

	func paint(s: LaddersView.LaddersFrame) -> void:
		if rec.mute:
			return
		rec.frames.append(s)
		var zones: Variant = null
		if s.layout is Sideways.LaddersSideways:
			var zs: Array = []
			for z: Depth.Rect in (s.layout as Sideways.LaddersSideways).zones:
				zs.append([z.x, z.y, z.w, z.h])
			zones = zs
		var L: Sideways.LaddersLayout = s.layout
		rec.paints.append({
			"disc": [s.rung, s.rungs, s.lane, float(s.stones.size())],
			"view": [s.w, s.h, s.touch, [L.base, L.step, L.cover, L.warn_y, [L.bar.x, L.bar.y, L.bar.w, L.bar.h], zones],
				s.wall.duplicate()],
			"cont": [s.height, s.hit_t, s.time],
		})
		if not rec.quiet:
			super.paint(s)


class BoatLog extends BoatView:
	var rec: Rec

	func _init(skin: String, mate: Variant, p_rec: Rec) -> void:
		super(skin, mate)
		rec = p_rec

	func paint(f: BoatView.BoatFrame) -> void:
		if rec.mute:
			return
		rec.frames.append(f)
		rec.paints.append({"disc": [f.bailing, f.ready], "view": [f.w, f.h, f.touch],
			"cont": [f.progress, f.water, f.since_stroke, f.time]})
		if not rec.quiet:
			super.paint(f)


class TugLog extends TugView:
	var rec: Rec

	func _init(skin: String, labels: Dictionary, friend_key: String, p_rec: Rec) -> void:
		super(skin, labels, friend_key)
		rec = p_rec

	func paint(w: float, h: float, pos: float, time: float, since_pull: float, touch: bool) -> void:
		if rec.mute:
			return
		rec.frames.append([w, h, pos, time, since_pull, touch])
		rec.paints.append({"disc": [], "view": [w, h, touch], "cont": [pos, time, since_pull]})
		if not rec.quiet:
			super.paint(w, h, pos, time, since_pull, touch)


## The ladders, their view swapped for a LaddersLog made as start() made it, their results written down.
class LaddersProbe extends ActionGames.LaddersGame:
	var rec: Rec

	func _init(o: Dictionary, p_rec: Rec) -> void:
		super(o)
		rec = p_rec

	func start(ctx: StoryScene) -> void:
		super.start(ctx)
		var old: LaddersView = _view
		var log_view: LaddersLog = LaddersLog.new(old._skin, rec)
		root.remove_child(old)
		old.free()
		root.add_child(log_view)
		_view = log_view

	func update(dt: float, ctx: StoryScene) -> String:
		var r: String = super.update(dt, ctx)
		rec.results.append(r)
		return r


class TugProbe extends ActionGames.TugGame:
	var rec: Rec

	func _init(o: Dictionary, p_rec: Rec) -> void:
		super(o)
		rec = p_rec

	func start(ctx: StoryScene) -> void:
		super.start(ctx)
		var old: TugView = _view
		var log_view: TugLog = TugLog.new(old._skin, old._labels, old._friend_key, rec)
		root.remove_child(old)
		old.free()
		root.add_child(log_view)
		_view = log_view

	func update(dt: float, ctx: StoryScene) -> String:
		var r: String = super.update(dt, ctx)
		rec.results.append(r)
		return r


class BoatProbe extends ActionGames.BoatGame:
	var rec: Rec

	func _init(o: Dictionary, p_rec: Rec) -> void:
		super(o)
		rec = p_rec

	func start(ctx: StoryScene) -> void:
		super.start(ctx)
		var old: BoatView = _view
		var log_view: BoatLog = BoatLog.new(old._skin, old._mate_key if old._mate_key != "" else null, rec)
		root.remove_child(old)
		old.free()
		root.add_child(log_view)
		_view = log_view

	func update(dt: float, ctx: StoryScene) -> String:
		var r: String = super.update(dt, ctx)
		rec.results.append(r)
		return r


## The AudioEngine with its `play` calls written down ([name, options]; the dump wraps `game.audio.play`).
class SoundLog extends AudioEngine:
	var played: Array = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append([sound_name, opts.duplicate(true)])
		return super.play(sound_name, opts)


## A scene whose notices are written down ([text, colour, delay]; the dump wraps `scene.notice`).
class LogScene extends StoryScene:
	var notices: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		notices.append([text, color, delay])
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


## The little of a StoryScene the action games use (the TS's `scene()`): a scene of chapter 4 with no stage (its world
## null), the dog played (`play_as`: the TS's `played` is his knight's costume), laid out 216 x 400. The game's input,
## audio and difficulty are the booted game's.
func _scene(game: Game, played: String = "zampano") -> LogScene:
	var chapter: CampaignTypes.ChapterDef = _chapter_of(4, "T.1", "Test scene", func() -> Array: return [])
	var sc: LogScene = LogScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new([]))
	sc.play_as = played
	sc.resize(216, 400)
	return sc


## The TS's `play`: laid out, seeded, started, drawn.
static func _play(g: MiniGame, w: float, h: float, ctx: StoryScene) -> MiniGame:
	g.layout(w, h)
	g.seed(1)
	g.start(ctx)
	g.redraw()
	return g


## One step, as MiniGameStep runs it.
static func _step(g: MiniGame, ctx: StoryScene, input: SvInput) -> void:
	input.update(DT)
	g.time += DT
	g.update(DT, ctx)


# --- describe('the ladders by touch and by keys') -----------------------------------------------------------------------

func _press_middle_and_sides(w: float, h: float) -> void:
	var game: Game = _begin()
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	var g: LaddersProbe = _play(LaddersProbe.new(LADDERS, Rec.new()), w, h, sc) as LaddersProbe
	var at: String = "%d x %d" % [w, h]
	input.push_press(w / 2.0, h - 20.0)
	_step(g, sc, input)
	check_eq(g._s.rung, 1.0, at)
	check_eq(g._s.lane, 1.0, at)
	input.push_press(w * Sideways.LADDER_SIDE - 4.0, h - 20.0)
	_step(g, sc, input)
	check_eq(g._s.lane, 0.0, at)
	# An automation tap is a press too (the autopilot, the scripts).
	input.push_tap(w * (1.0 - Sideways.LADDER_SIDE) + 4.0, h - 20.0)
	_step(g, sc, input)
	check_eq(g._s.lane, 1.0, at)
	input.push_press(w - 2.0, 10.0)
	_step(g, sc, input)
	check_eq(g._s.lane, 2.0, at)
	check_eq(g._s.rung, 1.0, at)
	if w > h:
		# Sideways the bar's zones are where the presses land: the middle one climbs.
		var mid: Depth.Rect = Sideways.ladders_sideways(w, h).zones[1]
		for k: int in 10:
			_step(g, sc, input)
		input.push_press(mid.x + 2.0, mid.y + 2.0)
		_step(g, sc, input)
		check_eq(g._s.rung, 2.0, at)
	g = null
	sc = null
	_end(game)


func test_a_press_in_the_middle_climbs_on_either_side_it_changes_ladder_at_216_x_400() -> void:
	_press_middle_and_sides(216, 400)


func test_a_press_in_the_middle_climbs_on_either_side_it_changes_ladder_at_430_x_200() -> void:
	_press_middle_and_sides(430, 200)


func test_a_press_in_the_middle_climbs_on_either_side_it_changes_ladder_at_341_x_211() -> void:
	_press_middle_and_sides(341, 211)


func test_a_press_in_the_middle_climbs_on_either_side_it_changes_ladder_at_320_x_198() -> void:
	_press_middle_and_sides(320, 198)


func test_space_and_up_pressed_in_the_same_step_climb_one_rung_and_nothing_is_left_queued() -> void:
	var game: Game = _begin()
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	var g: LaddersProbe = _play(LaddersProbe.new(LADDERS, Rec.new()), 216, 400, sc) as LaddersProbe
	input.trigger("confirm")
	input.trigger("pee")
	input.trigger("up")
	_step(g, sc, input)
	check_eq(g._s.rung, 1.0)
	for left: String in ["confirm", "pee", "up", "action"]:
		check_eq(input.consume(left), false, left)
	for k: int in int(ceilf(Config.STORY.LADDERS.CLIMB_GAP / DT)) + 4:
		_step(g, sc, input)
	check_eq(g._s.rung, 1.0)
	input.trigger("left")
	_step(g, sc, input)
	check_eq(g._s.lane, 0.0)
	input.trigger("right")
	input.trigger("right")
	_step(g, sc, input)
	check_eq(g._s.lane, 1.0)
	g = null
	sc = null
	_end(game)


## Every field of two ladders' frames ("" when they agree, else the first that differs).
static func _frame_diff(a: LaddersView.LaddersFrame, b: LaddersView.LaddersFrame) -> String:
	var fields: Array = [["w", a.w, b.w], ["h", a.h, b.h], ["layout", _layout_of(a.layout), _layout_of(b.layout)],
		["wall", a.wall, b.wall], ["rung", a.rung, b.rung], ["rungs", a.rungs, b.rungs], ["height", a.height, b.height],
		["lane", a.lane, b.lane], ["hit_t", a.hit_t, b.hit_t], ["stones", a.stones, b.stones], ["touch", a.touch, b.touch],
		["time", a.time, b.time]]
	for f: Array in fields:
		if str(f[1]) != str(f[2]):
			return "%s: %s against %s" % [f[0], str(f[1]), str(f[2])]
	return ""


func test_draws_its_first_frame_at_once_from_its_state_alone_worded_for_the_input_in_use_the_band_under_the_hud_upright() -> void:
	var game: Game = _begin()
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	var rec: Rec = Rec.new()
	var g: LaddersProbe = _play(LaddersProbe.new(LADDERS, rec), 216, 400, sc) as LaddersProbe
	check_eq(rec.frames.size(), 1)
	var first: LaddersView.LaddersFrame = rec.frames[0]
	check_eq(first.touch, false)
	# The HUD ends at 40 in the TS's fake scene, above the meters' column on the right: the band clears the meters.
	# (The real one, with no objective, ends above them too: the same band.)
	var meters: float = StoryHudLayout.SIDEWAYS_HUD.METERS_BOTTOM
	check(sc.hud.bottom <= meters, "the HUD (%s) ends above the meters (%s)" % [sc.hud.bottom, meters])
	var under: float = JsMath.max(40.0, meters)
	check_eq(first.layout.cover, under + 8.0)
	check_eq(first.layout.warn_y, under + 2.0)
	# He stands at most LADDER_ROOM rungs under the band (256 here, not h - 70).
	check_eq(first.layout.base, JsMath.min(400.0 - 70.0, under + 8.0 + Sideways.LADDER_ROOM * Sideways.LADDER_STEP))
	check_eq(first.layout.base, 256.0)
	g.touch = true
	g.redraw()
	g.redraw()
	var last: LaddersView.LaddersFrame = rec.frames[rec.frames.size() - 1]
	check_eq(last.touch, true)
	var same: LaddersView.LaddersFrame = LaddersView.LaddersFrame.new(last.w, last.h, last.layout, last.wall, last.rung,
		last.rungs, last.height, last.lane, last.hit_t, last.stones, false, last.time)
	check_eq(_frame_diff(same, first), "")
	_step(g, sc, input)
	check_eq(rec.frames.size(), 4)
	g = null
	sc = null
	_end(game)


# --- describe('the tug and the boat by touch and by keys') --------------------------------------------------------------

func test_the_tug_a_press_anywhere_pulls_back_and_so_does_space_or_up_once_a_step() -> void:
	var game: Game = _begin()
	var rec: Rec = Rec.new()
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	var pulled: TugProbe = _play(TugProbe.new(TUG, rec), 216, 400, sc) as TugProbe
	var idle: TugProbe = _play(TugProbe.new(TUG, rec), 216, 400, _scene(game)) as TugProbe
	# (The TS steps the idle game with a quiet scene of its own input; here the input is the game's, which the pulled
	# game has emptied by then.)
	var quiet: LogScene = _scene(game)
	input.push_press(30, 300)
	input.push_press(180, 40)
	_step(pulled, sc, input)
	_step(idle, quiet, input)
	# toBeCloseTo(x, 9): within 5e-10.
	check_abs(idle._s.pos - pulled._s.pos, 2.0 * Config.STORY.TUG.PULL, 5e-10)
	input.trigger("up")
	input.trigger("confirm")
	_step(pulled, sc, input)
	_step(idle, quiet, input)
	check_abs(idle._s.pos - pulled._s.pos, 3.0 * Config.STORY.TUG.PULL, 5e-10)
	# The caption is worded for the input in use.
	check_eq((rec.frames[rec.frames.size() - 1] as Array)[5], false)
	pulled.touch = true
	pulled.redraw()
	check_eq((rec.frames[rec.frames.size() - 1] as Array)[5], true)
	pulled = null
	idle = null
	sc = null
	quiet = null
	_end(game)


func test_the_boat_a_press_anywhere_is_a_stroke_a_second_one_too_soon_puts_water_in_up_strokes_too() -> void:
	var game: Game = _begin()
	var rec: Rec = Rec.new()
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	var g: BoatProbe = _play(BoatProbe.new(BOAT, rec), 430, 200, sc) as BoatProbe
	input.push_press(100, 100)
	_step(g, sc, input)
	check_abs(g._s.progress, Config.STORY.BOAT.STROKE, 5e-10)
	input.push_tap(300, 150)
	_step(g, sc, input)
	check(g._s.water > 0.0, "water in")
	var said: Array = []
	for n: Array in sc.notices:
		said.append(n[0])
	check(said.has("TOO FAST: WATER IN THE BOAT"), "the notice: %s" % str(said))
	for k: int in int(ceilf(Config.STORY.BOAT.MIN_GAP / DT)) + 1:
		_step(g, sc, input)
	check_eq((rec.frames[rec.frames.size() - 1] as BoatView.BoatFrame).ready, true)
	input.trigger("up")
	_step(g, sc, input)
	check_abs(g._s.progress, 2.0 * Config.STORY.BOAT.STROKE, 5e-10)
	check_eq((rec.frames[rec.frames.size() - 1] as BoatView.BoatFrame).ready, false)
	g = null
	sc = null
	_end(game)


func test_every_board_is_dressed_as_the_dog_played_and_the_boat_takes_its_mate_as_the_stage_dresses_him() -> void:
	var game: Game = _begin()
	var sc: LogScene = _scene(game, "sbrimbrulon")
	var ladders: ActionGames.LaddersGame = _play(ActionGames.LaddersGame.new(LADDERS), 216, 400, sc) as ActionGames.LaddersGame
	var tug: ActionGames.TugGame = _play(ActionGames.TugGame.new(TUG), 216, 400, sc) as ActionGames.TugGame
	var boat: ActionGames.BoatGame = _play(ActionGames.BoatGame.new(BOAT), 216, 400, sc) as ActionGames.BoatGame
	check_eq([ladders._view._skin, tug._view._skin, boat._view._skin],
		["sbrimbrulonKnight", "sbrimbrulonKnight", "sbrimbrulonKnight"])
	check_eq(boat._view._mate_key, "watsonKnight")
	# (Godot) The tug's view takes its options' caption and friend; a boat with no mate has nobody in its bow (the TS's
	# `mate ? ctx.dress(mate) : null`).
	check_eq(tug._view._labels, TUG["label"])
	check_eq(tug._view._friend_key, "confusioneKnight")
	var alone: ActionGames.BoatGame = _play(ActionGames.BoatGame.new({"objective": "", "won": ""}), 216, 400, sc) \
		as ActionGames.BoatGame
	check_eq(alone._view._mate_key, "")
	check(alone._view._mate == null, "no mate's sprite")
	var empty: ActionGames.BoatGame = _play(ActionGames.BoatGame.new({"objective": "", "won": "", "mate": ""}), 216, 400,
		sc) as ActionGames.BoatGame
	check_eq(empty._view._mate_key, "")
	ladders = null
	tug = null
	boat = null
	alone = null
	empty = null
	sc = null
	_end(game)


# --- describe('the autopilot plays them as the playtest needs') ---------------------------------------------------------

## A frame log that neither draws nor writes down (the TS test's mocked views, for its autopilot's games).
static func _mocked() -> Rec:
	var rec: Rec = Rec.new()
	rec.quiet = true
	rec.mute = true
	return rec


## Plays `g` with the autopilot (as StoryScene: the pilot presses, then the step runs): the result and the seconds it
## took.
func _autoplay(game: Game, g: MiniGame, w: float, h: float, skill: float, difficulty: String) -> Array:
	game.difficulty = difficulty
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	_play(g, w, h, sc)
	var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", skill, "knight", 3.0))
	var out: Array = ["running", 90.0]
	for k: int in range(1, 60 * 90):
		p.begin_step(DT, sc)
		g.pilot(DT, sc, p)
		input.update(DT)
		g.time += DT
		var r: String = g.update(DT, sc)
		if r != "running":
			out = [r, k * DT]
			break
	input.override = null
	input.clear_pending()
	return out


func test_wins_the_ladders_and_the_boat_and_loses_the_tug_upright_and_sideways_at_every_difficulty_and_skill() -> void:
	var game: Game = _begin()
	for d: String in Config.DIFFICULTIES:
		for skill: float in [0.0, 1.0]:
			for wh: Array in [[200.0, 430.0], [430.0, 200.0]]:
				var w: float = wh[0]
				var h: float = wh[1]
				var at: String = "%s %s %d x %d" % [d, skill, w, h]
				var ladders: Array = _autoplay(game, LaddersProbe.new(LADDERS, _mocked()), w, h, skill, d)
				check_eq(ladders[0], "won", at)
				check(float(ladders[1]) < 60.0, "%s: %s s" % [at, ladders[1]])
				check_eq(_autoplay(game, BoatProbe.new(BOAT, _mocked()), w, h, skill, d)[0], "won", at)
				var tug: Array = _autoplay(game, TugProbe.new(TUG, _mocked()), w, h, skill, d)
				check_eq(tug[0], "lost", at)
				check(float(tug[1]) < 20.0, "%s: %s s" % [at, tug[1]])
	_end(game)


func test_5_2_is_a_real_climb_99_rungs_at_five_a_second_at_the_most_about_20_to_35_s() -> void:
	var game: Game = _begin()
	for skill: float in [0.4, 0.7, 1.0]:
		var got: Array = _autoplay(game, LaddersProbe.new(LADDERS, _mocked()), 200, 430, skill, "knight")
		var seconds: float = got[1]
		check_eq(got[0], "won", str(skill))
		# Never under 98 gaps of CLIMB_GAP (whole steps) and the first press.
		check(seconds >= (98.0 * ceilf(Config.STORY.LADDERS.CLIMB_GAP / DT - 1e-9) + 1.0) * DT - 1e-9, "%s: %s s" % [skill, seconds])
		check(seconds > 15.0, "%s: %s s" % [skill, seconds])
		check(seconds < 35.0, "%s: %s s" % [skill, seconds])
	_end(game)


# --- Godot: the fixture runs (area action_games) ------------------------------------------------------------------------

func test_the_ladders_by_taps_keys_and_on_no_stage_as_the_ts() -> void:
	for n: String in ["ladders_taps", "ladders_keys", "ladders_plain"]:
		_trace(n)


func test_the_boat_by_taps_and_by_keys_as_the_ts() -> void:
	for n: String in ["boat_taps", "boat_keys"]:
		_trace(n)


func test_the_tugs_by_taps_and_by_keys_as_the_ts() -> void:
	for n: String in ["row_taps", "foot_keys"]:
		_trace(n)


func test_the_autopilot_climbs_the_ladders_at_each_difficulty_and_skill_as_the_ts() -> void:
	for d: String in Config.DIFFICULTIES:
		for skill: int in [0, 1]:
			_trace("pilot_ladders_%s_%d" % [d, skill])


func test_the_autopilot_rows_the_boat_alongside_at_each_difficulty_and_skill_as_the_ts() -> void:
	for d: String in Config.DIFFICULTIES:
		for skill: int in [0, 1]:
			_trace("pilot_boat_%s_%d" % [d, skill])


func test_the_autopilot_loses_the_tugs_at_each_difficulty_and_skill_as_the_ts() -> void:
	for d: String in Config.DIFFICULTIES:
		for skill: int in [0, 1]:
			_trace("pilot_tug_%s_%d" % [d, skill])


# --- Godot: the pilots at their thresholds (fixture action_games/pilot_cases) -----------------------------------------

## What a pilot call left (the dump's pilotResult): the actions it pressed (each consumed, then the input emptied), the
## autopilot's random state and its timers in their order.
static func _pilot_result(p: Autopilot, input: SvInput) -> Dictionary:
	var pressed: Array = []
	for a: String in ["left", "right", "up", "confirm"]:
		pressed.append(input.consume(a))
	input.clear_pending()
	var timers: Array = []
	for key: String in p._timers:
		timers.append([key, p._timers[key]])
	return {"pressed": pressed, "rng": float(p._rng_state), "timers": timers}


## Each pilot called once on the dump's crafted states (a fresh Autopilot, its timers set first where the case says):
## the ladders' threat at its thresholds (a stone's warning exactly over: warn 0; its height exactly his, or his plus the
## reach; a hair inside each), the edges, every ladder taken (no move, no timer), a slide, the timers; the boat's (its
## draw, with its timer out and running: it draws either way) and the tug's: what each pressed, the autopilot's random
## state and timers, exactly.
func test_the_pilots_decide_at_their_thresholds_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("action_games/pilot_cases")
	var game: Game = _begin()
	var sc: LogScene = _scene(game)
	var input: SvInput = game.input
	input.clear_pending()
	check_eq(_diff(Config.STORY.PILOT.LADDER_LOOKAHEAD / Sideways.LADDER_STEP, fx["look"], "the reach"), "")
	var spawn: float = float((Config.DIFFICULTY.LEVELS["knight"] as Dictionary)["LADDERS_SPAWN"])
	check_eq((fx["ladders"] as Array).size(), 72, "the ladders' cases")
	for c: Dictionary in fx["ladders"]:
		var g: ActionGames.LaddersGame = ActionGames.LaddersGame.new({"rungs": 99.0, "objective": "", "won": ""})
		var cfg: Dictionary = Ladders.ladders_config(Ladders.tuned(), spawn)
		var s: Ladders.LaddersState = Ladders.new_ladders(99.0, cfg)
		s.lane = float(c["lane"])
		s.rung = float(c["rung"])
		s.slide = float(c["slide"])
		s.slide_from = float(c["slideFrom"])
		var stones: Array[Ladders.Stone] = []
		for f: Array in c["stones"]:
			stones.append(Ladders.Stone.new(float(f[0]), float(f[1]), float(f[2])))
		s.stones = stones
		g._cfg = cfg
		g._s = s
		var at: String = "%s, skill %s" % [c["name"], c["skill"]]
		check_eq(_diff(Ladders.ladders_height(s, cfg), c["height"], at + ": his height"), "")
		var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", float(c["skill"]), "knight", 3.0))
		for t: Array in c["timers"]:
			p._timers[str(t[0])] = float(t[1])
		g.pilot(DT, sc, p)
		check_eq(_diff(_pilot_result(p, input), c["out"], at), "")
	check_eq((fx["boat"] as Array).size(), 32, "the boat's cases")
	for c: Dictionary in fx["boat"]:
		var g: ActionGames.BoatGame = ActionGames.BoatGame.new({"objective": "", "won": ""})
		g._cfg = Boat.boat_config(Boat.tuned(), float((Config.DIFFICULTY.LEVELS["knight"] as Dictionary)["BOAT_SPLASH"]))
		g._s = Boat.new_boat()
		var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", float(c["skill"]), "knight", float(c["seed"])))
		g.pilot(DT, sc, p)
		var first: Dictionary = _pilot_result(p, input)
		g.pilot(DT, sc, p)
		check_eq(_diff([first, _pilot_result(p, input)], c["out"], "the boat, skill %s, seed %s" % [c["skill"], c["seed"]]), "")
	check_eq((fx["tug"] as Array).size(), 2, "the tug's cases")
	for c: Dictionary in fx["tug"]:
		var g: ActionGames.TugGame = ActionGames.TugGame.new({"objective": "", "label": {"touch": "", "keys": ""}, "lost": "",
			"friend": "prince"})
		g._s = Tug.new_tug()
		var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", float(c["skill"]), "knight", 3.0))
		g.pilot(DT, sc, p)
		var first: Dictionary = _pilot_result(p, input)
		g.pilot(DT, sc, p)
		check_eq(_diff([first, _pilot_result(p, input)], c["out"], "the tug, skill %s" % c["skill"]), "")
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


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The game of a run, as its factory makes it (a probe writing its frames and results into `rec`).
static func _probe(game_name: String, o: Dictionary, rec: Rec) -> MiniGame:
	if game_name == "ladders":
		return LaddersProbe.new(o, rec)
	if game_name == "boat":
		return BoatProbe.new(o, rec)
	return TugProbe.new(o, rec)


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
	var g: MiniGame = ms.game
	var s: Variant = null
	var made: Variant = null
	var cont_state: Array = []
	if g is ActionGames.LaddersGame:
		var lg: ActionGames.LaddersGame = g
		var lanes: Array = []
		for f: Ladders.Stone in lg._s.stones:
			lanes.append(f.lane)
		s = [lg._s.rungs, lg._s.lane, lg._s.rung, lg._s.queued, lg._s.hits, lanes]
		made = [lg._view._skin] if lg._view != null else null
		cont_state = [lg._s.slide, lg._s.slide_from, lg._s.hit_t, lg._s.climb_t, lg._s.spawn_t]
		for f: Ladders.Stone in lg._s.stones:
			cont_state.append_array([f.r, f.warn])
	elif g is ActionGames.BoatGame:
		var bg: ActionGames.BoatGame = g
		s = [bg._s.swamps]
		made = [bg._view._skin, bg._view._mate_key if bg._view._mate_key != "" else null] if bg._view != null else null
		cont_state = [bg._s.t, bg._s.progress, bg._s.water, bg._s.last_stroke, bg._s.swamped_t]
	elif g is ActionGames.TugGame:
		var tg: ActionGames.TugGame = g
		s = []
		made = [tg._view._skin, tg._view._labels, tg._view._friend_key] if tg._view != null else null
		cont_state = [tg._s.t, tg._s.pos, tg._s.last_pull]
	var t: MiniGrade.MiniTally = g.tally() if g != null else null
	var shown: Array = rec.paints.duplicate()
	rec.paints.clear()
	rec.frames.clear()
	var ran: Array = rec.results.duplicate()
	rec.results.clear()
	var disc: Array = []
	var views: Array = []
	var cont_paints: Array = []
	for p: Dictionary in shown:
		disc.append(p["disc"])
		views.append(p["view"])
		cont_paints.append_array(p["cont"])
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
		"made": made,
		"s": s,
		"result": ran if not ran.is_empty() else null,
		"paints": disc,
		"view": views,
		"sounds": played,
		"notices": notices,
		"hud": _text_of(scene.hud._objective),
		"minis": (scene.metrics["minis"] as Array).duplicate(),
		"meters": scene.state["meters"],
		"stage": scene.stage_layer.visible,
		"tally": [t.mistakes, t.clean, t.line] if t != null else null,
		"pilot": _timer_keys(pilot) if pilot != null else null,
	}
	var cont: Array = [g.time if g != null else 0.0, ms._outro_t, float(scene.metrics["miniTime"])]
	cont.append_array(cont_state)
	cont.append_array(cont_paints)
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
	var fx: Dictionary = Fixtures.load("action_games/run_" + run_name)
	var lay: Dictionary = Fixtures.load("action_games/run_%s_cont" % run_name)
	var bin: PackedFloat64Array = Fixtures.doubles("action_games/run_%s_cont.bin" % run_name)
	check_eq(bin.size(), int(lay["values"]), "%s: the binary's doubles" % run_name)
	var spec: Dictionary = fx["spec"]
	var game: Game = _begin(str(fx["bank"]))
	game.difficulty = str(spec["difficulty"])
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	SvRandom.seed(int(spec["seed"]))
	var rec: Rec = Rec.new()
	# The autopilot's long runs hand the views their frames without the views drawing them (the scripted runs draw).
	rec.quiet = spec["pilot"] != null
	var built: Array = []
	var fired: Array = []
	var game_name: String = spec["game"]
	var o: Dictionary = fx["o"]
	var opts: Dictionary = fx["opts"]
	var stage_key: Variant = spec["stage"]
	var script: Callable = func() -> Array:
		var m: Step = MiniGame.mini(func() -> MiniGame: return _probe(game_name, o, rec), opts)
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
	scene.pilot = pilot
	scene.enter()
	check_eq(built.size(), 1, "%s: one mini step" % run_name)
	var ms: MiniGame.MiniGameStep = built[0]
	var steps: int = int(fx["steps"])
	var every: int = int(fx["every"])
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
				"key":
					game.input.trigger(str(op[2]))
				"touch":
					game.input.using_touch = op[2]
				"resize":
					scene.resize(float(op[2]), float(op[3]))
				"palette":
					var wd: World = scene.world
					var copy: Dictionary = wd.palette.duplicate()
					if op[3] == null:
						copy.erase(op[2])
					else:
						copy[op[2]] = op[3]
					wd.palette = copy
				_:
					diff = "op %s" % str(op)
			ptr += 1
		game.input.update(DT)
		scene.update(DT)
		scene.render(1, DT)
		if done_at < 0 and scene.current != ms:
			done_at = k
		if diff == "":
			diff = _compare(t, _record(scene, ms, rec, sounds), bin, k, k % every == 0 or k == steps)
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
	scene.exit()
	check_eq(fired, fx["fired"], "%s: the hooks" % run_name)
	check_eq((fx["errors"] as Array).size(), 0, "%s: the TS logged no error" % run_name)
	game.audio = audio_was
	sounds.free()
	game.input.clear_pending()
	game.input.using_touch = false
	_free_scene(scene)
	_end(game)
