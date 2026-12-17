extends TestCase
## Port of tests/wordGames.test.ts: the word games (godot/src/story/minigames/words.gd, WordGames: LetterGame, 5.4;
## RumourGame, 6.2), their keyboard highlight (ButtonPicker.KeyCursor) and taps (ButtonPicker, PickList.tap_hit).
##
## The TS test plays the games on a fake scene (pixi.js and PixelText mocked: every text one 8-px line); here the scene
## is a real StoryScene over a Game built headless (`WordScene`, made, laid out, never entered), which writes down what
## the fake records: `apply` (each effect kept, its flags assigned into `flags`, nothing passed on) and `notice` (the
## words, nothing shown). The texts are real PixelTexts (the 8-px pixel font, wrapping at their widths: a label longer
## than its button is two lines, where the mock said one; every case below holds either way). The TS's
## `vi.spyOn(Math, 'random')` that fixes the rumour's shuffle (`order(...)`: the unseeded game draws Math.random) is a
## game whose `rng()` answers those values (`Ordered`); the TS's spy on Math.random is SvRandom's draw count, its spy on
## the autopilot's `random` the autopilot's random state. The test that reads the source for OPTIONS > DIFFICULTY reads
## the Godot files' text.
##
## Then (Godot) the fixtures of area `word_games` (scripts/godot/dump/word_games.dump.ts): the letter and the rumour as
## `mini()` steps (MiniGame.MiniGameStep, through `S.mini`) in a real StoryScene with a test chapter of 5.4's or 6.2's
## level (`RunScene`: its `apply` and `notice` written down and done; the sounds through `SoundLog`; the games' update
## results through `LetterProbe` and `RumourProbe`), the run's recorded events replayed before their steps (keys, taps
## and finger presses at the coordinates the dump resolved, the input switched, resizes), each step compared with the
## TS's as a trace (README, section 6): every channel exactly (SvRandom's draws, the running step's kind, the mini
## step's phase, tries, pending effects and wording, the game's kind, touch and size, its state, the blinking piece, the
## guard, the keys' highlight, the buttons' ids, rects, labels and the labels' colours, the view's texts, papers and
## what it shows, the board's drawing in short (each fill's colour and alpha: what the game's redraw handed the view:
## the time of the blinks, the highlight, the slip, done), banner_top(20), the update's results, the sounds with their
## options, the effects applied, the flags, the meters, the end's banner, metrics.minis, the HUD's objective, the
## notices, the stage shown, the autopilot's random state and timers' keys), and the clock (the game's time, guard_t,
## the hold's outro_t, the rumour's arrive_t, the blink's t, the autopilot's timers: + and - only, so exactly) on the
## steps the dump wrote it; then the hooks fired, the done step, every event applied. The runs hold an input on the last
## step of a guard (its seconds a hair over 0: still dropped). And: 5.4's and 6.2's games as the real chapters make them
## and LETTER_SLOTS (`scenes`); each pilot called once on crafted states (`pilot_cases`: the letter's every pick of the
## table under each choice, its ties, the guard, its timer, on a guard's last step; the rumour's random number fixed at
## its threshold and around it, the next piece with others, alone, not yet, none); the letter's rewards carrying flags
## of their own and the bare letter's payment for each reading, the blink run out exactly (`edges`: what the mutation
## check found the runs missing).

const SCRATCH: String = "user://test-storage/word_games/"
const DT: float = 1.0 / 60.0

var _bank_was: String = ""
## The Game of the running test (`_begin`) and the scenes made over it.
var _game: Game = null
var _scenes: Array[StoryScene] = []


## The little of a StoryScene the word games use (the TS's `scene()`): input, sounds, effects (each one kept, and the
## flags they set), notices. A real StoryScene whose `apply` and `notice` only record.
class WordScene extends StoryScene:
	var flags: Dictionary = {}
	var notices: Array[String] = []
	var applied: Array[Dictionary] = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func apply(fx: Dictionary) -> void:
		applied.append(fx)
		# Object.assign(flags, fx.flags)
		var f: Variant = fx.get("flags")
		if f is Dictionary:
			flags.merge(f, true)

	func notice(text: String, _color: String = Config.C.yellow, _delay: float = 0.0) -> void:
		notices.append(text)


## Hooks that do nothing.
class Hooks extends StoryHooks:
	func on_finished(_scene: StoryScene) -> void:
		pass

	func on_menu(_scene: StoryScene) -> void:
		pass


## A rumour whose unseeded random numbers are `values` (the TS's `order(...)`: Math.random mocked, one value per swap,
## the last one repeated).
class Ordered extends WordGames.RumourGame:
	var values: Array[float] = []
	var _k: int = 0

	func _init(p_values: Array[float]) -> void:
		super()
		values = p_values

	func rng() -> float:
		var v: float = values[mini(_k, values.size() - 1)]
		_k += 1
		return v


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	_game = Game.new()
	_scenes = []
	return _game


func _end() -> void:
	for s: StoryScene in _scenes:
		_free_scene(s)
	_scenes = []
	_game.input.override = null
	_game.input.clear_pending()
	_game.free()
	_game = null
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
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


## The TS's `scene()`: a WordScene with no stage, its input emptied (the TS makes a fresh Input for each).
func _scene() -> WordScene:
	var no_script: Callable = func() -> Array: return []
	var chapter: CampaignTypes.ChapterDef = _chapter_of(5, "T.1", "Test scene", no_script)
	var sc: WordScene = WordScene.new(_game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], Hooks.new())
	sc.resize(216, 400)
	_game.input.clear_pending()
	_game.input.override = null
	_game.input.using_touch = false
	_scenes.append(sc)
	return sc


static func _begin_game(game: MiniGame, ctx: StoryScene, w: float = 216, h: float = 400) -> MiniGame:
	game.layout(w, h)
	game.start(ctx)
	return game


## One logic step, as MiniGameStep runs it.
static func _step(game: MiniGame, ctx: StoryScene) -> String:
	game.time += DT
	return game.update(DT, ctx)


## A key press (its actions, as SvInput queues them), then one step.
static func _press(game: MiniGame, ctx: StoryScene, actions: Array) -> String:
	for a: String in actions:
		ctx.game.input.trigger(a)
	return _step(game, ctx)


## Steps until the guard after a start or a phase change is over (STORY.CHOICE_GUARD).
func _settle(game: WordGames.WordGame, ctx: StoryScene) -> void:
	var k: int = 0
	while k < 60 and game.guard_t > 0:
		_step(game, ctx)
		k += 1
	check_bits(game.guard_t, 0.0, "settled")


static func _ids(game: WordGames.WordGame) -> Array[String]:
	var out: Array[String] = []
	for b: ButtonList.ListButton in game.buttons:
		out.append(b.id)
	return out


## The button lit by the keys, or null.
static func _lit(game: WordGames.WordGame) -> Variant:
	var bs: Array[ButtonList.ListButton] = game.buttons
	var k: int = game.picker.cursor.current(bs.size())
	return bs[k].id if k >= 0 else null


static func _button(game: WordGames.WordGame, id: String) -> ButtonList.ListButton:
	for b: ButtonList.ListButton in game.buttons:
		if b.id == id:
			return b
	return null


## A tap on button `id` (`dx`: px from its left edge; its middle when null), then one step.
static func _tap_on(game: WordGames.WordGame, ctx: StoryScene, id: String, dx: Variant = null) -> String:
	var b: ButtonList.ListButton = _button(game, id)
	ctx.game.input.push_tap(b.x + (float(dx) if dx != null else b.w / 2), b.y + b.h / 2)
	return _step(game, ctx)


static func _floats(a: Array) -> Array[float]:
	var out: Array[float] = []
	for x: Variant in a:
		out.append(float(x))
	return out


# --- describe('the keyboard highlight of the word games') ---------------------------------------------------------------

func test_stays_hidden_until_a_direction_key_is_used_and_the_first_key_only_shows_it() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	check_eq(c.shown, false)
	check_eq(c.current(4), -1)
	c.move("down", 4)
	check_eq(c.shown, true)
	check_eq(c.current(4), 0)
	c.move("down", 4)
	check_eq(c.current(4), 1)


func test_wraps_around_a_column_both_ways_left_and_right_do_not_move_it_there() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	c.move("up", 3)
	check_eq(c.current(3), 0)
	c.move("up", 3)
	check_eq(c.current(3), 2)
	c.move("down", 3)
	check_eq(c.current(3), 0)
	c.move("right", 3)
	c.move("left", 3)
	check_eq(c.current(3), 0)


func test_follows_the_grid_it_is_given_the_rumour_sideways_two_pieces_a_row() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	var grid: Callable = func(k: float, n: float, dir: String) -> float: return StoryLayout.grid_step(k, n, 2.0, dir)
	c.move("down", 5, grid)
	check_eq(c.current(5), 0)
	c.move("down", 5, grid)
	check_eq(c.current(5), 2)
	c.move("right", 5, grid)
	check_eq(c.current(5), 3)
	c.move("down", 5, grid) # the last row has one piece, in the first column
	check_eq(c.current(5), 4)
	c.move("up", 5, grid)
	check_eq(c.current(5), 2)
	c.move("left", 5, grid)
	check_eq(c.current(5), 1)


func test_stays_on_the_last_button_when_the_list_shrinks_and_moves_on_from_there() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	c.move("down", 4)
	c.move("up", 4)
	check_eq(c.current(4), 3)
	check_eq(c.current(2), 1)
	c.move("up", 2)
	check_eq(c.current(2), 0)
	check_eq(c.current(0), -1)
	c.move("down", 0)
	check_eq(c.current(1), 0)


func test_does_not_jump_by_itself_when_the_list_shrinks_and_then_grows_again_clamp() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	c.move("down", 4)
	c.move("up", 4)
	check_eq(c.current(4), 3)
	c.clamp(2) # the rumour placed two pieces: two buttons left
	check_eq(c.current(2), 1)
	check_eq(c.current(4), 1) # two new pieces arrive: still on the same button


func test_can_be_shown_where_it_is_without_moving_the_first_confirm_press() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	c.select(2)
	c.show(4)
	check_eq(c.current(4), 2)
	var empty: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	empty.show(0)
	check_eq(empty.shown, false)


func test_follows_a_tap_without_showing_itself() -> void:
	var c: ButtonPicker.KeyCursor = ButtonPicker.KeyCursor.new()
	c.select(2)
	check_eq(c.current(4), -1)
	c.move("down", 4)
	check_eq(c.current(4), 2)


# --- describe("the word games take taps by the menus' rule (tapHit, INPUT.TAP_MARGIN)") --------------------------------

## Where a tap lands among `buttons` (one tap, one pick, a fresh picker).
static func _tap_at(buttons: Array[ButtonList.ListButton], x: float, y: float) -> Variant:
	var input: SvInput = SvInput.new()
	input.push_tap(x, y)
	var p: ButtonPicker.Picked = ButtonPicker.new().pick(input, buttons)
	return p.id if p != null else null


func test_the_letters_rows_4_px_apart_up_to_4_px_beside_a_row_or_3_above_and_below_it_picks_it_between_two_the_nearer() -> void:
	_begin()
	var mx: float = Config.INPUT.TAP_MARGIN.X
	var my: float = Config.INPUT.TAP_MARGIN.Y
	var ctx: WordScene = _scene()
	var game: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new(), ctx) as WordGames.LetterGame
	var bs: Array[ButtonList.ListButton] = game.buttons
	check_eq(_ids(game), ["slot0", "slot1", "slot2", "send"] as Array[String])
	for b: ButtonList.ListButton in bs:
		var mid: float = b.y + b.h / 2
		check_eq(_tap_at(bs, b.x - mx, mid), b.id, "left of %s" % b.id)
		check_eq(_tap_at(bs, b.x + b.w + mx, mid), b.id, "right of %s" % b.id)
		check_eq(_tap_at(bs, b.x - mx - 1, mid), null, "beyond the left of %s" % b.id)
	var a: ButtonList.ListButton = bs[0]
	var b1: ButtonList.ListButton = bs[1]
	check_eq(b1.y - (a.y + a.h), 4.0)
	check_eq(_tap_at(bs, 60, a.y - my), "slot0")
	check_eq(_tap_at(bs, 60, a.y - my - 1), null)
	check_eq(_tap_at(bs, 60, a.y + a.h + 1), "slot0")
	check_eq(_tap_at(bs, 60, a.y + a.h + 3), "slot1")
	# Every point around them lands where the shared rule puts it.
	var bad: int = 0
	var y: float = a.y - 6
	while y <= bs[3].y + bs[3].h + 6:
		var x: float = -2
		while x <= 218:
			var k: int = PickList.tap_hit(bs, InputTypes.Tap.new(x, y))
			var want: Variant = bs[k].id if k >= 0 else null
			var got: Variant = _tap_at(bs, x, y)
			if got != want:
				bad += 1
				if bad < 5:
					check(false, "%s, %s: %s against %s" % [x, y, str(got), str(want)])
			x += 2
		y += 1
	check_eq(bad, 0, "every point as tap_hit")
	_end()


func test_the_rumours_pieces_sideways_two_columns_6_px_apart_the_nearer_column() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.RumourGame = _begin_game(WordGames.RumourGame.new(), ctx, 430, 200) as WordGames.RumourGame
	var k: int = 0
	while k < 60 * 3 and _ids(game).size() < 2:
		_step(game, ctx)
		k += 1
	var bs: Array[ButtonList.ListButton] = game.buttons
	var a: ButtonList.ListButton = bs[0]
	var b: ButtonList.ListButton = bs[1]
	check_eq(b.y, a.y)
	var right: float = a.x + a.w
	check_eq(b.x - right, 6.0)
	var mid: float = a.y + a.h / 2
	check_eq(_tap_at(bs, right + 2, mid), a.id)
	check_eq(_tap_at(bs, right + 4, mid), b.id)
	_end()


# --- describe('5.4 the letter') -----------------------------------------------------------------------------------------

func test_reaches_every_button_from_the_keyboard_change_a_word_both_ways_send_write_it_again_and_name_the_debt() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new(), ctx) as WordGames.LetterGame
	_settle(game, ctx)
	check_eq(_lit(game), null)
	_press(game, ctx, ["down"])
	check_eq(_lit(game), "slot0")
	_press(game, ctx, ["up"])
	check_eq(_lit(game), "send")
	_press(game, ctx, ["confirm"])
	check_eq(_ids(game), ["again", "accept"] as Array[String])
	check_eq(_lit(game), "accept")
	_settle(game, ctx)
	_press(game, ctx, ["up"])
	check_eq(_lit(game), "again")
	_press(game, ctx, ["action"]) # J / X
	check_eq(_ids(game), ["slot0", "slot1", "slot2", "send"] as Array[String])
	_settle(game, ctx)
	_press(game, ctx, ["down"])
	check_eq(_lit(game), "slot1")
	# On a word, > steps it on and < back (the highlight stays on it); Space steps it on too.
	_press(game, ctx, ["right"])
	check_eq(game.picks, [0.0, 1.0, 0.0] as Array[float])
	check_eq(_lit(game), "slot1")
	_press(game, ctx, ["left"])
	_press(game, ctx, ["left"])
	check_eq(game.picks, [0.0, 3.0, 0.0] as Array[float])
	_press(game, ctx, ["right"])
	_press(game, ctx, ["pee", "confirm"]) # Space
	check_eq(game.picks, [0.0, 1.0, 0.0] as Array[float])
	# < > on SEND do nothing.
	_press(game, ctx, ["down"])
	_press(game, ctx, ["down"])
	check_eq(_lit(game), "send")
	_press(game, ctx, ["left"])
	check_eq(_lit(game), "send")
	check(_ids(game).has("send"), "send still there")
	_press(game, ctx, ["confirm"])
	check_eq(_lit(game), "accept")
	_settle(game, ctx)
	check_eq(_press(game, ctx, ["confirm"]), "won")
	check_eq(ctx.flags.get("letter"), "named")
	# WERE COMPELLED, OUR DEBT TO VENICE, PENITENT: the cause and the penance owned, the deed excused.
	check_eq(ctx.flags.get("letterTone"), "mixed")
	_end()


func test_with_no_highlight_a_confirm_key_only_lights_the_default_button_send_then_hear_the_answer_out() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new(), ctx) as WordGames.LetterGame
	_settle(game, ctx)
	check_eq(_press(game, ctx, ["confirm"]), "running")
	check(_ids(game).has("send"), "send there")
	check_eq(_lit(game), "send")
	check_eq(_press(game, ctx, ["confirm"]), "running")
	check_eq(_ids(game), ["again", "accept"] as Array[String])
	check_eq(_lit(game), "accept")
	_settle(game, ctx)
	check_eq(_press(game, ctx, ["confirm"]), "won")
	check_eq(ctx.flags.get("letter"), "necessity")
	# Sent by a tap (no highlight): the first confirm key lights HEAR THE ANSWER OUT.
	var o: WordScene = _scene()
	var other: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new(), o) as WordGames.LetterGame
	_settle(other, o)
	_tap_on(other, o, "send")
	_settle(other, o)
	check_eq(_lit(other), null)
	check_eq(_press(other, o, ["confirm"]), "running")
	check_eq(_lit(other), "accept")
	_end()


func test_drops_taps_and_confirm_keys_for_choice_guard_after_the_start_and_after_each_change_of_phase_the_arrows_still_move() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new(), ctx) as WordGames.LetterGame
	check_bits(game.guard_t, Config.STORY.CHOICE_GUARD)
	_press(game, ctx, ["confirm"])
	check_eq(_lit(game), null)
	_tap_on(game, ctx, "send")
	check(_ids(game).has("send"), "still writing")
	_press(game, ctx, ["down"])
	check_eq(_lit(game), "slot0")
	_settle(game, ctx)
	_tap_on(game, ctx, "send")
	check_eq(_ids(game), ["again", "accept"] as Array[String])
	# A double tap: its second half lands on the answer's buttons and is dropped.
	check_eq(_tap_on(game, ctx, "accept"), "running")
	check_eq(_press(game, ctx, ["confirm"]), "running")
	_settle(game, ctx)
	check_eq(_tap_on(game, ctx, "accept"), "won")
	check_eq(ctx.flags.get("letter"), "necessity")
	_end()


func test_a_tap_changes_a_word_on_its_left_third_back_one_leaves_the_highlight_hidden_and_reaches_every_button() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new(), ctx) as WordGames.LetterGame
	_settle(game, ctx)
	_tap_on(game, ctx, "slot1", 4)
	check_eq(game.picks, [0.0, 3.0, 0.0] as Array[float])
	_tap_on(game, ctx, "slot1")
	_tap_on(game, ctx, "slot1")
	check_eq(game.picks, [0.0, 1.0, 0.0] as Array[float])
	_tap_on(game, ctx, "send")
	_settle(game, ctx)
	_tap_on(game, ctx, "again")
	_settle(game, ctx)
	_tap_on(game, ctx, "send")
	_settle(game, ctx)
	check_eq(_lit(game), null)
	check_eq(_tap_on(game, ctx, "accept"), "won")
	check_eq(ctx.flags.get("letter"), "named")
	_end()


func test_ends_at_once_when_the_answer_is_heard_out_no_outro_its_objective_worded_for_keys_and_for_touch() -> void:
	var game: WordGames.LetterGame = WordGames.LetterGame.new()
	check_bits(game.outro, 0.0)
	check(game.objective.contains("TAP"), game.objective)
	check(game.key_objective.contains("< >"), game.key_objective)
	check_eq(game.kind, "LetterGame")


## ch5.ts's LETTER_REWARDS (the scene's level data), as the tests pay them.
const REWARDS: Dictionary = {
	"honest": {"grace": 4.0, "standing": -2.0},
	"mixed": {"grace": 2.0},
	"excusing": {"grace": 1.0, "standing": 2.0},
}


## Writes `picks` by taps (a word's left third steps it back), sends it and hears the answer out: [picks, fx, flags].
func _write(taps: Array, opts: Dictionary = {}) -> Array:
	var o: WordScene = _scene()
	var game: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new(opts), o) as WordGames.LetterGame
	_settle(game, o)
	for t: Array in taps:
		_tap_on(game, o, t[0], 4.0 if t[1] else null)
	var picks: Array[float] = game.picks.duplicate()
	_tap_on(game, o, "send")
	_settle(game, o)
	check_eq(_tap_on(game, o, "accept"), "won")
	check_eq(o.applied.size(), 1)
	return [picks, o.applied[0] if o.applied.size() > 0 else {}, o.flags]


## `got` holds every key of `want` with its value (toMatchObject, numbers exactly).
func _match_object(got: Dictionary, want: Dictionary, msg: String) -> void:
	for k: Variant in want:
		check(got.has(k), "%s: %s missing in %s" % [msg, k, str(got)])
		if got.has(k):
			check_bits(float(got[k]), float(want[k]), "%s: %s" % [msg, k])


## Exactly `want`, its keys in its order (toEqual, the order kept).
func _equal_dict(got: Dictionary, want: Dictionary, msg: String) -> void:
	check_eq(got, want, msg)
	check_eq(got.keys(), want.keys(), msg + " (key order)")


func test_pays_what_the_letter_as_written_is_worth_and_sets_both_flags_letter_the_second_word_letter_tone_the_whole() -> void:
	_begin()
	# TOOK THE CITY, BY OUR DEBT TO VENICE. WE ARE PENITENT: honest.
	var w: Array = _write([["slot0", false], ["slot1", false]], {"rewards": REWARDS})
	check_eq(w[0], [1.0, 1.0, 0.0] as Array[float])
	_match_object(w[1], {"grace": 4.0, "standing": -2.0}, "honest")
	_equal_dict(w[2], {"letter": "named", "letterTone": "honest"}, "honest flags")
	# The barons' own draft, sent as it lies on the table: half-honest.
	w = _write([], {"rewards": REWARDS})
	check_eq(w[0], [0.0, 0.0, 0.0] as Array[float])
	_match_object(w[1], {"grace": 2.0}, "the draft")
	check(not (w[1] as Dictionary).has("standing"), "no standing")
	_equal_dict(w[2], {"letter": "necessity", "letterTone": "mixed"}, "the draft's flags")
	# The debt named, but STILL PILGRIMS: half-honest too.
	w = _write([["slot1", false], ["slot2", true]], {"rewards": REWARDS})
	check_eq(w[0], [0.0, 1.0, 3.0] as Array[float])
	_match_object(w[1], {"grace": 2.0}, "named, still pilgrims")
	_equal_dict(w[2], {"letter": "named", "letterTone": "mixed"}, "named, still pilgrims: flags")
	# WERE COMPELLED, BY NECESSITY. WE ARE STILL PILGRIMS: a letter of excuses.
	w = _write([["slot2", true]], {"rewards": REWARDS})
	check_eq(w[0], [0.0, 0.0, 3.0] as Array[float])
	_match_object(w[1], {"grace": 1.0, "standing": 2.0}, "excuses")
	_equal_dict(w[2], {"letter": "necessity", "letterTone": "excusing"}, "excuses: flags")
	# With no rewards given (a bare LetterGame), only the flags.
	w = _write([["slot0", false], ["slot1", false]])
	_equal_dict(w[1], {"flags": {"letter": "named", "letterTone": "honest"}}, "a bare letter")
	_end()


func test_of_the_64_letters_the_table_can_write_2_are_honest_44_half_honest_and_18_excuses_the_draft_is_half_honest() -> void:
	var counts: Dictionary = {"honest": 0, "mixed": 0, "excusing": 0}
	var sizes: Array[int] = []
	for sl: Dictionary in WordGames.LETTER_SLOTS:
		sizes.append((sl["options"] as Array).size())
	for i: int in sizes[0]:
		for j: int in sizes[1]:
			for k: int in sizes[2]:
				var tone: String = Letter.letter_tone(WordGames.LETTER_SLOTS, [float(i), float(j), float(k)])
				counts[tone] += 1
	check_eq(counts, {"honest": 2, "mixed": 44, "excusing": 18})
	check_eq(Letter.letter_tone(WordGames.LETTER_SLOTS, [0.0, 0.0, 0.0]), "mixed")
	# Every slot owns by at least one word and excuses by at least one.
	for sl: Dictionary in WordGames.LETTER_SLOTS:
		var owns: Variant = sl.get("owns")
		check(owns is Array and (owns as Array).size() > 0, "owns by one word at least")
		if owns is Array:
			check((owns as Array).size() < (sl["options"] as Array).size(), "excuses by one at least")


## The autopilot's letter for each --choice: honest, half-honest (today's taps), excuses: [choice, picks, outcome, tone,
## taps].
const POLICIES: Array = [
	["first", [1.0, 1.0, 0.0], "named", "honest", 4],
	["random", [1.0, 0.0, 0.0], "necessity", "mixed", 3],
	["last", [0.0, 0.0, 3.0], "necessity", "excusing", 3],
]


func _autopilot_writes(row: Array) -> void:
	_begin()
	var choice: String = row[0]
	var tone: String = row[3]
	var ctx: WordScene = _scene()
	var game: WordGames.LetterGame = _begin_game(WordGames.LetterGame.new({"rewards": REWARDS}), ctx) as WordGames.LetterGame
	var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new(choice, Autopilot.DEFAULT_POLICY.skill,
		Autopilot.DEFAULT_POLICY.ending))
	var state_was: int = p._rng_state
	var r: String = "running"
	var k: int = 0
	while k < 60 * 20 and r == "running":
		p.begin_step(DT, ctx)
		game.pilot(DT, ctx, p)
		r = _step(game, ctx)
		k += 1
	check_eq(r, "won", choice)
	check_eq(game.picks, _floats(row[1]), choice)
	_equal_dict(ctx.flags, {"letter": row[2], "letterTone": tone}, choice)
	_match_object(ctx.applied[0] if ctx.applied.size() > 0 else {}, REWARDS[tone], choice)
	check_eq(p._rng_state, state_was, "%s: the autopilot drew no random number" % choice)
	# Its words, the letter sent, the answer heard out: `taps` buttons, STORY.PILOT.LETTER_EVERY apart, after the guard.
	check(k * DT < Config.STORY.CHOICE_GUARD + (int(row[4]) - 1) * Config.STORY.PILOT.LETTER_EVERY + 0.1,
		"%s: %d steps" % [choice, k])
	_end()


func test_the_autopilot_writes_the_honest_letter_with_taps_under_choice_first_with_no_random_draw() -> void:
	_autopilot_writes(POLICIES[0])


func test_the_autopilot_writes_the_mixed_letter_with_taps_under_choice_random_with_no_random_draw() -> void:
	_autopilot_writes(POLICIES[1])


func test_the_autopilot_writes_the_excusing_letter_with_taps_under_choice_last_with_no_random_draw() -> void:
	_autopilot_writes(POLICIES[2])


# --- describe('6.2 the rumour') -----------------------------------------------------------------------------------------

## The TS's `order(...values)`: a rumour drawing `values` (one per swap, last index first; the last repeated).
static func _ordered(values: Array) -> Ordered:
	return Ordered.new(_floats(values))


func test_can_be_finished_with_the_arrows_and_the_confirm_keys_only_a_piece_out_of_turn_blinks_in_the_view_no_notice() -> void:
	_begin()
	var ctx: WordScene = _scene()
	# pieces arrive 1, 2, 3, 4, 5, 0: the first to place comes last, so a wrong pick is tried
	var game: Ordered = _begin_game(_ordered([0]), ctx) as Ordered
	_settle(game, ctx)
	check_eq(_lit(game), null)
	var keys: Array[String] = ["confirm", "action", "pee"]
	var r: String = "running"
	var wrong: bool = false
	var k: int = 0
	while k < 60 * 30 and r == "running":
		var list: Array[String] = _ids(game)
		var placed: int = game.placed.size()
		var target: int = list.find(str(placed))
		var at: Variant = _lit(game)
		# Once, pick a piece that came later: it blinks, nothing placed.
		if not wrong and at != null and at != str(placed):
			wrong = true
			var before: int = placed
			r = _press(game, ctx, ["confirm"])
			check_eq(game.placed.size(), before, "nothing placed")
			check_eq(game._wrong.id if game._wrong != null else null, at, "it blinks")
			check_eq(ctx.notices, [] as Array[String])
		elif target < 0:
			r = _step(game, ctx)
		elif at == null:
			r = _press(game, ctx, ["down"])
		elif list.find(at) != target:
			r = _press(game, ctx, ["down" if list.find(at) < target else "up"])
		else:
			r = _press(game, ctx, [keys[placed % keys.size()]])
		k += 1
	check_eq(r, "won")
	check_eq(wrong, true)
	check_eq(ctx.notices, [] as Array[String])
	_end()


func test_a_piece_picked_out_of_turn_blinks_for_story_rumour_mistake_s_and_stops_at_once_when_the_right_one_is_placed() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: Ordered = _begin_game(_ordered([0]), ctx) as Ordered # 1, 2, 3, 4, 5, 0
	_settle(game, ctx)
	_tap_on(game, ctx, "1")
	check_eq(game._wrong.id if game._wrong != null else null, "1")
	for k: int in int(ceilf(Config.STORY.RUMOUR.MISTAKE / DT)) + 1:
		_step(game, ctx)
	check(game._wrong == null, "stopped blinking")
	var n: int = 0
	while n < 60 * 10 and not _ids(game).has("0"):
		_step(game, ctx)
		n += 1
	_tap_on(game, ctx, "2")
	check_eq(game._wrong.id if game._wrong != null else null, "2")
	_tap_on(game, ctx, "0")
	check_eq(game.placed, [0.0] as Array[float])
	check(game._wrong == null, "no more blinking")
	_end()


func test_the_highlight_stays_put_when_a_piece_is_placed_from_the_end_of_the_list_and_another_arrives() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: Ordered = _begin_game(_ordered([0.99, 0.99, 0.99, 0.99, 0]), ctx) as Ordered # pieces arrive 1, 0, 2, 3, 4, 5
	var k: int = 0
	while k < 60 * 5 and _ids(game).size() < 2:
		_step(game, ctx)
		k += 1
	check_eq(_ids(game), ["1", "0"] as Array[String])
	_press(game, ctx, ["down"]) # shows the highlight on '1'
	_press(game, ctx, ["down"]) # '0', the last of the list
	check_eq(_lit(game), "0")
	# Place it on the step right before the next piece arrives (no key read in between).
	k = 0
	while k < 60 * 5 and game._s.arrive_t > 2 * DT:
		_step(game, ctx)
		k += 1
	check(game._s.arrive_t > DT, "the next piece not here yet: %s" % game._s.arrive_t)
	_press(game, ctx, ["confirm"]) # placed: the list is just '1'
	check_eq(_ids(game), ["1"] as Array[String])
	_step(game, ctx) # '2' arrives
	check_eq(_ids(game), ["1", "2"] as Array[String])
	check_eq(_lit(game), "1") # not '2', the piece that just arrived
	_end()


func test_sideways_the_arrows_follow_the_grid_of_pieces_down_the_piece_under_it_upright_the_column() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.RumourGame = _begin_game(WordGames.RumourGame.new(), ctx, 430, 200) as WordGames.RumourGame
	var k: int = 0
	while k < 60 * 10 and _ids(game).size() < 4:
		_step(game, ctx)
		k += 1
	var list: Array[String] = _ids(game)
	_press(game, ctx, ["down"]) # shows it on the first piece
	_press(game, ctx, ["down"])
	check_eq(_lit(game), list[2])
	_press(game, ctx, ["right"])
	check_eq(_lit(game), list[3])
	# Turned upright: one column, down is the next piece.
	game.fit(216, 400)
	_press(game, ctx, ["up"])
	check_eq(_lit(game), _ids(game)[2])
	_press(game, ctx, ["right"])
	check_eq(_lit(game), _ids(game)[2])
	_end()


func test_a_confirm_press_with_no_highlight_shows_it_and_picks_nothing() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.RumourGame = _begin_game(WordGames.RumourGame.new(), ctx) as WordGames.RumourGame
	_settle(game, ctx)
	check(_ids(game).size() > 0, "a piece there")
	check_eq(_lit(game), null)
	_press(game, ctx, ["action"])
	check_eq(game.placed, [] as Array[float])
	check(_lit(game) != null, "lit")
	_end()


func test_the_empty_paper_says_how_to_start_for_the_input_in_use_and_says_it_again_when_that_changes() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: WordGames.RumourGame = _begin_game(WordGames.RumourGame.new(), ctx) as WordGames.RumourGame
	check(game._notes().begins_with("ARROWS, SPACE"), game._notes())
	game.touch = true
	_step(game, ctx)
	check_eq(game._worded_for, true)
	check(game._notes().begins_with("TAP "), game._notes())
	check_eq(game.key_objective, "")
	_end()


func test_is_won_the_step_the_sixth_piece_is_placed_its_whole_offer_left_on_the_paper_for_the_outro() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: Ordered = _begin_game(_ordered([0.99]), ctx) as Ordered # 0, 1, 2, 3, 4, 5
	var k: int = 0
	while k < 60 * 10 and _ids(game).size() < 6:
		_step(game, ctx)
		k += 1
	var r: String = "running"
	for n: int in 6:
		_settle(game, ctx) # each placement holds taps for CHOICE_GUARD while the list reflows
		r = _tap_on(game, ctx, str(n))
	check_eq(r, "won")
	check_eq(game._notes().split("\n").size(), 6)
	check_eq(game.ending["won"], "THE WHOLE OFFER")
	check_bits(game.outro, Config.STORY.MINI.OUTRO)
	# The end's banner stands in the heading's place, 6 px above the notes' first line, never over
	# the offer: upright y 58 (the notes at 84); sideways the frame keeps it under the HUD's band
	# (test_minigames_sideways.gd plays the end in the frame at every size).
	var view: WordsView.RumourView = game.view as WordsView.RumourView
	for wh: Array in [[216, 400], [430, 200], [523, 235], [341, 211], [320, 198], [192, 310], [180, 291]]:
		var w: float = wh[0]
		var h: float = wh[1]
		game.layout(w, h)
		game.redraw()
		var at: String = "%d x %d" % [w, h]
		check_bits(view.notes_top, view.paper.y + 8, at)
		check_bits(float(game.banner_top(20)), view.notes_top - 26, at)
		if h > w:
			check_bits(float(game.banner_top(20)), 58.0, at)
	_end()


## A rumour with its pieces arriving 1, 2, 3, 4, 5, 0; `slips`: the pieces tapped out of turn while 0 is next.
func _play_slips(slips: Array[String]) -> Ordered:
	var ctx: WordScene = _scene()
	var game: Ordered = _begin_game(_ordered([0]), ctx) as Ordered
	var k: int = 0
	while k < 60 * 10 and _ids(game).size() < 6:
		_step(game, ctx)
		k += 1
	for id: String in slips:
		_tap_on(game, ctx, id)
		_tap_on(game, ctx, id) # again, as it blinks: no second slip
	var r: String = "running"
	for n: int in 6:
		_settle(game, ctx)
		r = _tap_on(game, ctx, str(n))
	check_eq(r, "won")
	return game


func test_counts_its_slips_a_piece_out_of_turn_once_while_the_same_piece_is_next_its_end_says_whether_it_was_clean() -> void:
	_begin()
	var clean: Ordered = _play_slips(["1"])
	check_bits(clean._s.mistakes, 1.0)
	var t: MiniGrade.MiniTally = clean.tally()
	check_bits(t.mistakes, 1.0)
	check_bits(t.clean, Config.STORY.RUMOUR.CLEAN)
	check_eq(t.line, "1 SLIPS")
	check_eq(MiniGrade.mini_grade(clean.tally()), "clean")
	var rough: Ordered = _play_slips(["1", "2"])
	check_bits(rough._s.mistakes, 2.0)
	check_eq(MiniGrade.mini_grade(rough.tally()), "rough")
	# Its lines never change: the frame shows `rough` alone on a rough win (one line, as `won`).
	for g: Ordered in [clean, rough]:
		check_eq(g.ending["won"], "THE WHOLE OFFER")
		check_eq(g.ending["rough"], "IN ORDER, AT LAST")
	# The boundary is STORY.RUMOUR.CLEAN itself.
	check_bits(Config.STORY.RUMOUR.CLEAN, 1.0)
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(Config.STORY.RUMOUR.CLEAN, Config.STORY.RUMOUR.CLEAN, "")), "clean")
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(Config.STORY.RUMOUR.CLEAN + 1, Config.STORY.RUMOUR.CLEAN, "")),
		"rough")
	# Its tally's line fits one line of the banner (18 letters) for any count a game reaches.
	check((JsJson.number_text(99) + " SLIPS").length() <= 18, "99 SLIPS fits")
	_end()


func test_a_double_tap_on_the_right_piece_is_no_slip_the_list_reflows_under_the_finger_and_taps_wait_choice_guard() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var game: Ordered = _begin_game(_ordered([0]), ctx) as Ordered # arriving 1, 2, 3, 4, 5, 0
	var k: int = 0
	while k < 60 * 10 and _ids(game).size() < 6:
		_step(game, ctx)
		k += 1
	var r: String = "running"
	for n: int in 6:
		_settle(game, ctx)
		var b: ButtonList.ListButton = _button(game, str(n))
		var x: float = b.x + b.w / 2
		var y: float = b.y + b.h / 2
		ctx.game.input.push_tap(x, y)
		r = _step(game, ctx)
		# Its second tap, 8 steps (about 0.13 s) later at the same point: over another piece now, or none.
		for j: int in 7:
			_step(game, ctx)
		ctx.game.input.push_tap(x, y)
		if r != "won":
			r = _step(game, ctx)
		check_eq(game.placed.size(), n + 1)
		check(game._wrong == null, "no slip")
	check_eq(r, "won")
	check_bits(game._s.mistakes, 0.0)
	check_eq(MiniGrade.mini_grade(game.tally()), "clean")
	_end()


func test_draws_its_order_from_the_games_own_random_numbers_once_mini_has_seeded_them_never_from_math_random() -> void:
	_begin()
	var draws_was: int = SvRandom.draws
	var a: Array[float] = _order_of(7)
	check_eq(_order_of(7), a)
	var sorted: Array[float] = a.duplicate()
	sorted.sort()
	check_eq(sorted, [0.0, 1.0, 2.0, 3.0, 4.0, 5.0] as Array[float])
	check_eq(SvRandom.draws, draws_was, "never SvRandom")
	_end()


func _order_of(seed_value: float) -> Array[float]:
	var game: WordGames.RumourGame = WordGames.RumourGame.new()
	game.seed(seed_value)
	_begin_game(game, _scene())
	return game._s.order.duplicate()


func test_the_autopilot_still_wins_it_at_the_playtest_skill_and_at_skill_0_within_a_minute() -> void:
	_begin()
	for skill: float in [Autopilot.DEFAULT_POLICY.skill, 0.0]:
		var ctx: WordScene = _scene()
		var game: WordGames.RumourGame = WordGames.RumourGame.new()
		game.seed(1)
		_begin_game(game, ctx)
		var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new(Autopilot.DEFAULT_POLICY.choice, skill,
			Autopilot.DEFAULT_POLICY.ending, 1.0))
		var r: String = "running"
		var k: int = 0
		while k < 60 * 60 and r == "running":
			p.begin_step(DT, ctx)
			game.pilot(DT, ctx, p)
			r = _step(game, ctx)
			k += 1
		check_eq(r, "won", "skill %s" % skill)
	_end()


# --- describe('the word games ignore OPTIONS > DIFFICULTY (difficulty scales timing and fights, never reading)') --------

func test_neither_the_letter_nor_the_rumour_nor_their_rules_reads_it() -> void:
	var re: RegEx = RegEx.create_from_string("\\bDIFFICULTY\\b|\\.difficulty\\b|config/difficulty")
	for f: String in ["res://src/story/minigames/words.gd", "res://src/systems/story/letter.gd",
			"res://src/systems/story/rumour.gd"]:
		var src: String = FileAccess.get_file_as_string(f)
		check(src.length() > 0, "%s read" % f)
		check(re.search(src) == null, "%s reads the difficulty" % f)


# --- describe('the word games word their objective for the input in use') -----------------------------------------------

## How many lines `text` takes at `max_chars` letters a line (the pixel font's word wrap).
static func _lines(text: String, max_chars: int) -> int:
	var n: int = 1
	var line: String = ""
	for word: String in text.split(" "):
		var next: String = (line + " " + word) if line != "" else word
		if next.length() > max_chars and line != "":
			n += 1
			line = word
		else:
			line = next
	return n


func test_the_rumours_empty_paper_the_keys_line_takes_no_more_lines_than_the_touch_one_at_any_width() -> void:
	var notes: Callable = func(touch: bool) -> String:
		var game: WordGames.RumourGame = WordGames.RumourGame.new()
		game.touch = touch
		return game._notes()
	var keys: String = notes.call(false)
	var touch: String = notes.call(true)
	check(keys.begins_with("ARROWS, SPACE"), keys)
	check(touch.begins_with("TAP "), touch)
	# The paper's text wraps at w - 32 (ui/minigames/words_view.gd), 8 px a letter: every upright
	# width computeViewport gives (192 to 270; from 180, narrower than any screen gives) and the sideways ones.
	var widths: Array[int] = []
	for k: int in 91:
		widths.append(180 + k)
	widths.append_array([341, 430, 480, 523])
	for w: int in widths:
		var max_chars: int = floori((w - 32) / 8.0)
		check(_lines(keys, max_chars) <= _lines(touch, max_chars), "%s at %d" % [keys, w])


func test_the_keyboards_wording_takes_no_more_lines_than_the_touch_one_in_the_hud_upright_and_sideways() -> void:
	# The HUD wraps the objective at w - 78 (ui/story/story_hud.gd), 8 px a letter.
	var widths: Array[int] = [192, 194, 198, 200, 211, 216, 223, 341, 430, 480, 523]
	for game: MiniGame in [WordGames.LetterGame.new(), WordGames.RumourGame.new()]:
		check(game.objective != "", "an objective")
		if game.key_objective == "":
			continue
		for w: int in widths:
			var max_chars: int = floori((w - 78) / 8.0)
			check(_lines(game.key_objective, max_chars) <= _lines(game.objective, max_chars), "%s at %d" % [game.key_objective, w])


# --- Godot-only: the games as the scenes play them, against the TS (fixtures word_games) --------------------------------

## The discrete record's channels (the dump's CHANNELS).
const CHANNELS: Array[String] = ["draws", "kind", "step", "game", "s", "wrong", "guard", "cursor", "buttons", "view", "paint",
	"top", "result", "sounds", "applied", "flags", "meters", "banner", "minis", "hud", "notices", "stage", "pilot"]
const CAST: Array[String] = ["zampano", "zampanoKnight"]


## What the games' updates returned (the dump wraps `update`).
class Rec extends RefCounted:
	var results: Array = []


## The letter, its update's results written down.
class LetterProbe extends WordGames.LetterGame:
	var rec: Rec

	func _init(o: Dictionary, p_rec: Rec) -> void:
		super(o)
		rec = p_rec

	func update(dt: float, ctx: StoryScene) -> String:
		var r: String = super.update(dt, ctx)
		rec.results.append(r)
		return r


## The rumour, its update's results written down.
class RumourProbe extends WordGames.RumourGame:
	var rec: Rec

	func _init(p_rec: Rec) -> void:
		super()
		rec = p_rec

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


## A scene whose effects applied and notices are written down, and done (the dump wraps `apply` and `notice`).
class RunScene extends StoryScene:
	var applied: Array = []
	var notices: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func apply(fx: Dictionary) -> void:
		applied.append(fx.duplicate(true))
		super.apply(fx)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		notices.append([text, color, delay])
		super.notice(text, color, delay)


## Hooks writing their names into `fired`.
class RunHooks extends StoryHooks:
	var fired: Array

	func _init(p_fired: Array) -> void:
		fired = p_fired

	func on_finished(_scene: StoryScene) -> void:
		fired.append("finished")

	func on_menu(_scene: StoryScene) -> void:
		fired.append("menu")


## A run's expected record: the channels as they change ([step, value] each), and what each holds now.
class RunTrace extends RefCounted:
	var channels: Dictionary
	var ptr: Dictionary = {}
	var want: Dictionary = {}

	func _init(p_channels: Dictionary) -> void:
		channels = p_channels


## A Game for a run: the art bank the dump ran with, the cast built, the audio written down.
func _begin_run(bank: String) -> SoundLog:
	_begin()
	EnvironmentArt.preload_environment_art(bank)
	Build.ensure_characters(CAST)
	var log_audio: SoundLog = SoundLog.new(_game.settings)
	log_audio.set_meta("was", _game.audio)
	_game.audio = log_audio
	return log_audio


func _end_run() -> void:
	var log_audio: AudioEngine = _game.audio
	_game.audio = log_audio.get_meta("was")
	log_audio.free()
	_end()
	EnvironmentArt.preload_environment_art(_bank_was)


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


static func _rect(r: Depth.Rect) -> Dictionary:
	return {"x": r.x, "y": r.y, "w": r.w, "h": r.h}


## The board's drawing in short, as the dump's `paintOf`: each instruction of the view's Graphics with shapes,
## `<colour in hex>:<round(alpha * 1000)>` (a stroke `s` first), the same ones in a row written once with `x<count>`,
## joined by `|`: the colours and alphas the game's redraw gave (the blink, the highlight, the slip), button by button.
static func _paint_of(g: SvGraphics) -> String:
	var out: PackedStringArray = []
	var last: String = ""
	var n: int = 0
	for ins: SvGraphics.Instruction in g.instructions:
		if ins.shapes.is_empty():
			continue
		var tok: String = ("s" if ins is SvGraphics.Stroke else "") + ("%x" % int(ins.color)) + ":" \
			+ JsJson.number_text(JsMath.round(ins.alpha * 1000.0))
		if tok == last:
			n += 1
			continue
		if n > 0:
			out.append(last + "x" + str(n) if n > 1 else last)
		last = tok
		n = 1
	if n > 0:
		out.append(last + "x" + str(n) if n > 1 else last)
	return "|".join(out)


## Step k's record, as the dump's `record` writes it; the clock's values in `clock`.
func _row(scene: RunScene, step: MiniGame.MiniGameStep, rec: Rec, sounds: SoundLog, pilot: Autopilot, clock: Array) -> Dictionary:
	var cur: Step = scene.current
	var g: MiniGame = step.game
	var wg: WordGames.WordGame = g as WordGames.WordGame
	var s: Variant = null
	var wrong: Variant = null
	var view: Variant = null
	var arrive_t: Variant = null
	var wrong_t: Variant = null
	if g is WordGames.LetterGame:
		var lg: WordGames.LetterGame = g
		var lv: WordsView.LetterView = lg.view as WordsView.LetterView
		var papers: Array = []
		for p: Depth.Rect in lv._papers:
			papers.append(_rect(p))
		s = [Array(lg._s.picks), lg._s.phase, lg._s.sent]
		view = [_text_of(lv.text), lv.text.visible, _text_of(lv.answer), lv.answer.visible, papers]
	elif g is WordGames.RumourGame:
		var rg: WordGames.RumourGame = g
		var rv: WordsView.RumourView = rg.view as WordsView.RumourView
		s = [Array(rg._s.order), Array(rg._s.placed), rg._s.arrived, rg._s.mistakes, Array(rg._s.tried), rg._worded_for]
		wrong = rg._wrong.id if rg._wrong != null else null
		view = [_text_of(rv.head), rv.head.visible, rv.wrong_line.visible, _text_of(rv.body), _rect(rv.paper), rv.notes_top]
		arrive_t = rg._s.arrive_t
		wrong_t = rg._wrong.t if rg._wrong != null else null
	var buttons: Variant = null
	if wg != null:
		var bs: Array = []
		for q: ButtonList.ListButton in wg.buttons:
			bs.append([q.id, q.x, q.y, q.w, q.h, _text_of(q.t), q.t.style["color"]])
		buttons = bs
	var b: ResultBanner = step.banner
	var pilot_row: Variant = null
	if pilot != null:
		pilot_row = [float(pilot._rng_state), Array(pilot._timers.keys())]
	var row: Dictionary = {
		"draws": float(SvRandom.draws),
		"kind": cur.kind if cur != null else null,
		"step": [step._phase, float(step._tries), step._pending, step._worded_for],
		"game": [g.kind, g.touch, g.w, g.h] if g != null else null,
		"s": s,
		"wrong": wrong,
		"guard": wg.guard_t > 0 if wg != null else null,
		"cursor": [wg.picker.cursor.shown, float(wg.picker.cursor.current(wg.buttons.size()))] if wg != null else null,
		"buttons": buttons,
		"view": view,
		"paint": _paint_of(wg.view.get("g") as SvGraphics) if wg != null else null,
		"top": g.banner_top(20) if g != null else null,
		"result": rec.results.duplicate() if not rec.results.is_empty() else null,
		"sounds": sounds.played.duplicate(true),
		"applied": scene.applied.duplicate(true),
		"flags": (scene.state["flags"] as Dictionary).duplicate(true),
		"meters": (scene.state["meters"] as Dictionary).duplicate(true),
		"banner": [b.tone, b.sub_text, _text_of(b.line), _rect(b.rect)] if b != null else null,
		"minis": (scene.metrics["minis"] as Array).duplicate(),
		"hud": _text_of(scene.hud._objective),
		"notices": scene.notices.duplicate(true),
		"stage": scene.stage_layer.visible,
		"pilot": pilot_row,
	}
	rec.results.clear()
	sounds.played.clear()
	scene.applied.clear()
	scene.notices.clear()
	clock.clear()
	clock.append_array([g.time if g != null else 0.0, wg.guard_t if wg != null else 0.0, step._outro_t, arrive_t, wrong_t])
	if pilot != null:
		clock.append_array(Array(pilot._timers.values()))
	return row


## Step `k`'s record against the dump's: "" when they agree, else the first difference.
static func _compare(t: RunTrace, row: Dictionary, k: int) -> String:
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
	return ""


## `got` against `want` (a decoded fixture value): numbers exactly (any NaN for any NaN), the rest equal, arrays and
## dictionaries walked (keys in the same order). The first difference ("" when none).
static func _diff(got: Variant, want: Variant, at: String) -> String:
	if want is float or want is int:
		if not (got is float or got is int):
			return "%s: expected the number %s, got %s" % [at, str(want), str(got)]
		var a: float = float(got)
		var b: float = float(want)
		var same: bool = (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)
		return "" if same else "%s: expected %s (%s), got %s (%s)" % [at, String.num(b, 17), JsNumber.bits(b), String.num(a, 17),
			JsNumber.bits(a)]
	if want is Array:
		if not (got is Array) or (got as Array).size() != (want as Array).size():
			return "%s: expected %s, got %s" % [at, str(want), str(got)]
		for k: int in (want as Array).size():
			var d: String = _diff(got[k], want[k], "%s[%d]" % [at, k])
			if d != "":
				return d
		return ""
	if want is Dictionary:
		if not (got is Dictionary) or (got as Dictionary).keys() != (want as Dictionary).keys():
			return "%s: expected the keys %s, got %s" % [at, str((want as Dictionary).keys()),
				str((got as Dictionary).keys()) if got is Dictionary else str(got)]
		for key: Variant in want:
			var d: String = _diff(got[key], want[key], "%s.%s" % [at, key])
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: expected %s, got %s" % [at, str(want), str(got)]
	return ""


## A recorded event applied before its step (the dump's, buttons resolved to coordinates).
func _event(scene: RunScene, ev: Array) -> void:
	var input: SvInput = scene.game.input
	match str(ev[1]):
		"key":
			input.trigger(str(ev[2]))
		"tap":
			input.push_tap(float(ev[2]), float(ev[3]))
		"press":
			input.push_press(float(ev[2]), float(ev[3]))
		"touch":
			input.using_touch = bool(ev[2])
		"resize":
			scene.resize(float(ev[2]), float(ev[3]))
		_:
			check(false, "an unknown event %s" % str(ev))


## A run of the dump replayed: the same scene, game and events, each step's record against the TS's.
func _replay(run_name: String) -> void:
	var fx: Dictionary = Fixtures.load("word_games/run_" + run_name)
	var spec: Dictionary = fx["spec"]
	var sounds: SoundLog = _begin_run(str(fx["bank"]))
	SvRandom.seed(float(spec["seed"]))
	var rec: Rec = Rec.new()
	var made: Array = []
	var o: Dictionary = fx["o"]
	var opts: Dictionary = fx["opts"]
	var letter: bool = spec["game"] == "letter"
	var games: Array = []
	var factory: Callable = func() -> MiniGame:
		var g: MiniGame = LetterProbe.new(o, rec) if letter else RumourProbe.new(rec)
		games.append(g)
		return g
	var stage_key: Variant = spec["stage"]
	var script: Callable = func() -> Array:
		var m: Step = S.mini(factory, opts)
		made.append(m)
		var out: Array = []
		if stage_key != null:
			out.append(S.stage(str(stage_key), [], {}))
		out.append(m)
		out.append(S.card("OVER", "THE GAME IS OVER", {"seconds": 0.5}))
		return out
	var chapter: CampaignTypes.ChapterDef = _chapter_of(int(spec["number"]), str(spec["id"]), str(spec["title"]), script)
	var fired: Array = []
	var scene: RunScene = RunScene.new(_game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], RunHooks.new(fired))
	_scenes.append(scene)
	scene.resize(float(spec["w"]), float(spec["h"]))
	var pilot: Autopilot = null
	if spec["pilot"] != null:
		var ps: Dictionary = spec["pilot"]
		pilot = Autopilot.new(Autopilot.PilotPolicy.new(str(ps["choice"]), float(ps["skill"]), "knight", float(ps["seed"])))
	_game.input.clear_pending()
	_game.input.override = null
	_game.input.using_touch = bool(spec["touch"])
	scene.pilot = pilot
	scene.enter()
	check_eq(made.size(), 1, "one mini step")
	if made.size() != 1:
		_end_run()
		return
	var step: MiniGame.MiniGameStep = made[0]
	var events: Array = fx["events"]
	var ev_ptr: int = 0
	var clocks: Array = fx["clock"]
	var clock_ptr: int = 0
	var n_steps: int = int(fx["steps"])
	var t: RunTrace = RunTrace.new(fx["channels"])
	var clock: Array = []
	var diff: String = _compare(t, _row(scene, step, rec, sounds, pilot, clock), 0)
	var done_at: int = -1
	# The nodes the step queues as it takes its board down (the test runner never flushes the queue).
	var queued: Array = []
	var k: int = 0
	while diff == "" and k <= n_steps + 1:
		if step.banner != null and not queued.has(step.banner):
			queued.append(step.banner)
		if k > 0 and k <= n_steps:
			while ev_ptr < events.size() and int(events[ev_ptr][0]) == k:
				_event(scene, events[ev_ptr])
				ev_ptr += 1
			_game.input.update(DT)
			scene.update(DT)
			scene.render(1, DT)
			if done_at < 0 and scene.current != step:
				done_at = k
			diff = _compare(t, _row(scene, step, rec, sounds, pilot, clock), k)
		elif k == n_steps + 1:
			# What StoryScene.exit does first (`runner.stop()`): the step running stops, recorded as STEPS + 1.
			scene._runner.stop()
			diff = _compare(t, _row(scene, step, rec, sounds, pilot, clock), k)
		if diff == "" and clock_ptr < clocks.size() and int(clocks[clock_ptr][0]) == k:
			diff = _diff(clock, clocks[clock_ptr][1], "step %d clock" % k)
			clock_ptr += 1
		k += 1
	if diff != "":
		failures.append("%s: %s: %s" % [current, run_name, diff])
	else:
		check_eq(clock_ptr, clocks.size(), "%s: every clock row met" % run_name)
		check_eq(ev_ptr, events.size(), "%s: every event applied" % run_name)
		check_eq(done_at, int(fx["doneAt"]), "%s: done at" % run_name)
		check_eq(fired, fx["fired"], "%s: the hooks" % run_name)
	check_eq((fx["errors"] as Array).size(), 0, "%s: the TS logged no error" % run_name)
	scene.exit()
	for g: Variant in games:
		queued.append((g as MiniGame).root)
	for n: Variant in queued:
		_free_queued(n)
	_end_run()


func test_the_letter_by_the_keys_upright_as_the_ts() -> void:
	_replay("letter_keys")


func test_the_letter_by_taps_on_and_around_its_buttons_as_the_ts() -> void:
	_replay("letter_taps")


func test_the_letter_sideways_turned_while_writing_and_during_the_answer_as_the_ts() -> void:
	_replay("letter_sideways")


func test_the_letter_on_a_16_10_tablet_as_the_ts() -> void:
	_replay("letter_tablet")


func test_the_rumour_by_taps_with_slips_blinks_and_double_taps_as_the_ts() -> void:
	_replay("rumour_taps")


func test_the_rumour_by_the_keys_sideways_turned_and_the_input_switched_as_the_ts() -> void:
	_replay("rumour_keys")


func test_the_rumour_rough_its_banner_turned_during_the_hold_as_the_ts() -> void:
	_replay("rumour_rough")


func test_the_rumour_on_a_16_10_tablet_the_last_piece_across_as_the_ts() -> void:
	_replay("rumour_tablet")


func test_the_autopilot_writes_each_choices_letter_as_the_ts() -> void:
	for choice: String in ["first", "random", "last"]:
		_replay("pilot_letter_" + choice)


func test_the_autopilot_pieces_the_rumour_together_at_skills_0_7_and_0_as_the_ts() -> void:
	for run_name: String in ["pilot_rumour_07_1", "pilot_rumour_07_2", "pilot_rumour_0_3", "pilot_rumour_0_4"]:
		_replay(run_name)


func test_the_games_of_5_4_and_6_2_are_made_as_the_ts_and_the_letter_slots_are_the_ts_ones() -> void:
	var fx: Dictionary = Fixtures.load("word_games/scenes")
	check_eq(_diff(WordGames.LETTER_SLOTS, fx["slots"], "LETTER_SLOTS"), "")
	for sc: Dictionary in fx["scenes"]:
		var g: MiniGame = WordGames.LetterGame.new(sc["o"]) if sc["kind"] == "LetterGame" else WordGames.RumourGame.new()
		var at: String = str(sc["id"])
		check_eq(g.kind, sc["kind"], at)
		check_eq(g.objective, sc["objective"], at)
		check_eq(g.key_objective, sc["keyObjective"], at)
		check_eq(_diff(g.ending, sc["ending"], at + " ending"), "")
		check_eq(g.retry, sc["retry"], at)
		check_bits(g.outro, float(sc["outro"]), at)
		check_eq(g.hides_stage, sc["hidesStage"], at)
		check_eq(g.hides_player, sc["hidesPlayer"], at)
		check_eq(g.hush_music, sc["hushMusic"], at)
		check_eq(g.touch, sc["touch"], at)
		check_eq(_diff(g.banner_top(20), sc["top"], at + " top"), "")
		var tops: Array = []
		for bh: float in [0.0, 8.0, 20.0, 37.5, -8.0]:
			tops.append(g.banner_top(bh))
		check_eq(_diff(tops, sc["tops"], at + " tops"), "")
		# The board on the game's root (its only child).
		var board: Node2D = (g as WordGames.WordGame).view
		check_eq(_diff([board.get_parent() == g.root, float(g.root.get_child_count()), float(g.root.get_children().find(board))],
			sc["board"], at + " board"), "")
		var t: MiniGrade.MiniTally = g.tally()
		check_eq(_diff([t.mistakes, t.clean, t.line] if t != null else null, sc["tally"], at + " tally"), "")
		if g is WordGames.LetterGame:
			check_eq(_diff((g as WordGames.LetterGame)._rewards, (sc["o"] as Dictionary)["rewards"], at + " rewards"), "")


## An autopilot whose random number is fixed once `fixed` is set (the dump's `p.random = () => value`; its warm-up
## draws are its own), counting the draws.
class FixedPilot extends Autopilot:
	var fixed: bool = false
	var value: float = 0.0
	var drawn: int = 0

	func _init(p_policy: Autopilot.PilotPolicy) -> void:
		super(p_policy)

	func random() -> float:
		if not fixed:
			return super.random()
		drawn += 1
		return value


## What a pilot call left, as the dump writes it: the taps queued (consumed), the random state, the draws, the timers.
func _pilot_out(p: Autopilot, drawn: int) -> Dictionary:
	var taps: Array = []
	for t: InputTypes.Tap in _game.input.consume_taps():
		taps.append([t.x, t.y])
	var timers: Array = []
	for k: String in p._timers:
		timers.append([k, p._timers[k]])
	return {"taps": taps, "rng": float(p._rng_state), "drawn": float(drawn), "timers": timers}


func test_each_pilot_called_on_crafted_states_taps_draws_and_ticks_as_the_ts() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var fx: Dictionary = Fixtures.load("word_games/pilot_cases")
	var bad: int = 0
	for c: Dictionary in fx["letter"]:
		var g: WordGames.LetterGame = WordGames.LetterGame.new()
		g.layout(216, 400)
		g.start(ctx)
		g._s.picks = _floats(c["picks"])
		g._s.phase = str(c["phase"])
		g.rebuild()
		g.guard_t = float(c["guard"])
		var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new(str(c["choice"]), 0.7, "knight", 3.0))
		if c["timer"] != null:
			p._timers["letter"] = float(c["timer"])
		g.pilot(DT, ctx, p)
		var d: String = _diff(_pilot_out(p, 0), c["out"], "letter %s %s %s" % [c["choice"], str(c["picks"]), c["phase"]])
		if d != "":
			bad += 1
			if bad < 6:
				check(false, d)
	for c: Dictionary in fx["rumour"]:
		var g: WordGames.RumourGame = WordGames.RumourGame.new()
		g.layout(float(c["w"]), float(c["h"]))
		g.seed(1)
		g.start(ctx)
		g._s.order = _floats(c["order"])
		g._s.arrived = float(c["arrived"])
		g._s.placed = _floats(c["placed"])
		g.rebuild()
		g.guard_t = 0
		var p: FixedPilot = FixedPilot.new(Autopilot.PilotPolicy.new("first", float(c["skill"]), "knight", 3.0))
		p.fixed = true
		p.value = float(c["value"])
		if c["timer"] != null:
			p._timers["rumour"] = float(c["timer"])
		g.pilot(DT, ctx, p)
		var d: String = _diff(_pilot_out(p, p.drawn), c["out"], "rumour %s x %s skill %s value %s arrived %s placed %s" % [c["w"],
			c["h"], c["skill"], c["value"], c["arrived"], str(c["placed"])])
		if d != "":
			bad += 1
			if bad < 6:
				check(false, d)
	check_eq(bad, 0, "every pilot case as the TS")
	_end()


func test_the_letters_rewards_with_flags_of_their_own_and_the_bare_letters_payment_for_each_reading_as_the_ts() -> void:
	_begin()
	var fx: Dictionary = Fixtures.load("word_games/edges")
	for c: Dictionary in fx["letters"]:
		var ctx: WordScene = _scene()
		var g: WordGames.LetterGame = WordGames.LetterGame.new({"rewards": c["rewards"]} if c["rewards"] != null else {})
		g.layout(216, 400)
		g.start(ctx)
		g._s.picks = _floats(c["picks"])
		g._s.phase = "answer"
		g.rebuild()
		g.guard_t = 0
		var b: ButtonList.ListButton = _button(g, "accept")
		check_eq(_diff([b.x + b.w / 2, b.y + b.h / 2], c["tap"], "the tap"), "")
		ctx.game.input.push_tap(b.x + b.w / 2, b.y + b.h / 2)
		var r: String = _step(g, ctx)
		var at: String = "%s %s" % [c["tone"], "rewards" if c["rewards"] != null else "bare"]
		check_eq(r, c["result"], at)
		check_eq(_diff(Array(ctx.applied), c["applied"], at), "")
	_end()


func test_the_rumours_blink_runs_out_as_its_seconds_reach_0_exactly_as_the_ts() -> void:
	_begin()
	var ctx: WordScene = _scene()
	var fx: Dictionary = Fixtures.load("word_games/edges")
	for c: Dictionary in fx["blinks"]:
		var g: WordGames.RumourGame = WordGames.RumourGame.new()
		g.layout(216, 400)
		g.seed(1)
		g.start(ctx)
		g._s.order = _floats(c["order"])
		g._s.arrived = 6
		g._s.arrive_t = 99
		g.rebuild()
		g.guard_t = 0
		g._wrong = WordGames.Wrong.new("3", Config.STORY.RUMOUR.MISTAKE)
		var dt: float = c["dt"]
		var seen: Array = []
		for k: int in 4:
			g.time += dt
			g.update(dt, ctx)
			seen.append([g._wrong.id, g._wrong.t] if g._wrong != null else null)
		check_eq(_diff(seen, c["seen"], "dt %s" % dt), "")
	_end()
