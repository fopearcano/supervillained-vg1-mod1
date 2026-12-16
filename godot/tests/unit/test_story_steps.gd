extends TestCase
## Godot-only (the TS has no test of the script vocabulary on a real scene): the steps (godot/src/story/steps/*.gd and
## S, s.gd) on a Game built headless outside the tree (Storage in a scratch folder, the dump's art bank),
## against the TS's (scripts/godot/dump/story_steps.dump.ts: a StoryScene made over the booted game with a test chapter
## and sub-level, resized and entered by hand, its script built from a spec with the real factories; every run's draws
## counted from its seed, as SvRandom counts them here):
## - option_view over options (none, locked, cost 0, 5, 10, 30, locked with a cost, an empty lock, 2.5, NaN, -5) at
##   Sentiment levels (story_steps/option_view);
## - runs (story_steps/run_*), the script built here from the fixture's spec with the Godot factories, the inputs (taps,
##   taps on a choice, continue keys and arrows, an interrupt, the text speeds) applied before the step they name, each
##   step as the loop gives it (input.update, scene.update, scene.render), compared as a trace (README, section 6: the
##   discrete record exactly, the continuous one within 1e-6): say (the guard, a tap finishing the typing, the next
##   closing, `remembered`, `fx`, the text speeds), ask (a press during the typing and during CHOICE_GUARD eaten, a pick
##   by keys and by tap, a locked choice's notice, the cost spent and its notice, metrics.choices, the follow-up say
##   inserted, `saysInstead`, `then`, every option locked opening the costly ones, resume after an interrupt), card
##   (untimed, timed, lengthened, TAP shown, the flash and the sound, the colour, dim and above; a press inside the
##   guard; seconds 0, an empty sound and dim 0, which `??` and `if (sound)` tell apart), wait, branch (both arms, the
##   default empty arm), fx, objective, sound, shake (the camera's shake read back), flash, stage (actors with and
##   without a behaviour, options), actor, behave, remove, move (an actor, Zampanò walking and running: a scripted run
##   spends no energy; both waiting out the 8 s limit against a wall), move_async, face (an idle actor, Zampanò), skin,
##   emote (an actor, Zampanò's bark and hurt), carry / drop_carried / set_carried with the mouth (carrying, mouth_full)
##   and before any stage, put_on_head_gear / take_off_head_gear (knock, lift, from nowhere, before any stage, a second
##   gear over the first), the stage changed under them; and two runs played by an Autopilot (its timers, the ask's
##   forced pick, the choice policies first and random, a prompt seen again);
## - DialogueSteps.tapped (its guard is exclusive), the steps' guards and thresholds at their exact values (a press at
##   the guard eaten, the choices' CHOICE_GUARD, the card's pilot), the factories' defaults through S (s.gd),
##   the steps' kinds.

const SCRATCH: String = "user://test-storage/story-steps/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const DT: float = 1.0 / 60.0
## The view the dump lays its scenes out for.
const W: float = 216
const H: float = 400
const CAST: Array[String] = ["zampano", "zampanoKnight", "jack", "jackKnight", "watson", "santina", "cat", "bishop",
	"professor", "bagnaskizMarshal"]
const RUNS: Array[String] = ["say", "ask", "ask_unmoved", "card", "stage", "move_limit", "pilot_first", "pilot_random"]

var _bank_was: String = ""


## The AudioEngine with its `play` calls written down (the dump wraps `game.audio.play` the same way).
class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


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
	return chapter


## A scene over `game`: made and laid out W x H (not pushed, not entered).
static func _scene_of(game: Game, state: Dictionary, number: int, script: Callable, fired: Array) -> StoryScene:
	var chapter: CampaignTypes.ChapterDef = _chapter_of(number, script)
	var scene: StoryScene = StoryScene.new(game, state, chapter, chapter.sub_levels[0], Hooks.new(fired))
	scene.resize(W, H)
	return scene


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
## dictionaries walked (keys in the same order). The first difference is written into `out` (empty: none).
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


# ------------------------------------------------------------------ the spec (the dump's `build`)

## The branches' conditions, by name (the dump's CONDS).
static func _cond(cond_name: String) -> Callable:
	match cond_name:
		"sentiment>=20":
			return func(s: Dictionary) -> bool: return float((s["meters"] as Dictionary)["sentiment"]) >= 20
		"sentiment>=100":
			return func(s: Dictionary) -> bool: return float((s["meters"] as Dictionary)["sentiment"]) >= 100
	push_error("no condition %s" % cond_name)
	return func(_s: Dictionary) -> bool: return false


## A fixture's point ({x, y}) as a Vec2; anything else as it is.
static func _pt(v: Variant) -> Variant:
	if v is Dictionary and (v as Dictionary).has("x"):
		return SvProjection.Vec2.new(float(v["x"]), float(v["y"]))
	return v


## A fixture's Behavior with its points as Vec2s.
static func _behavior(b: Variant) -> Variant:
	if b == null:
		return null
	var out: Dictionary = {}
	for key: Variant in b:
		var v: Variant = b[key]
		if key == "points":
			var pts: Array = []
			for q: Variant in v:
				pts.append(_pt(q))
			out[key] = pts
		else:
			out[key] = _pt(v)
	return out


## Builds a list of steps from their specs (paths `<at>/<k>`).
static func _list(specs: Array, at: String, ids: Dictionary) -> Array[Step]:
	var out: Array[Step] = []
	for k: int in specs.size():
		out.append(_build(specs[k], "%s/%d" % [at, k], ids))
	return out


## Builds a step from its spec with the Godot factories, noting its id (`path`) in `ids` (Step -> String).
static func _build(spec: Array, path: String, ids: Dictionary) -> Step:
	var f: String = spec[0]
	var a: Array = spec.slice(1)
	var s: Step = null
	match f:
		"say":
			s = DialogueSteps.say(a[0], a[1], a[2]) if a.size() > 2 else DialogueSteps.say(a[0], a[1])
		"prof":
			s = DialogueSteps.prof(a[0])
		"ask":
			var options: Array = []
			for k: int in (a[2] as Array).size():
				var o: Dictionary = (a[2][k] as Dictionary).duplicate()
				if o.has("then"):
					o["then"] = _list(o["then"], "%s/%d/then" % [path, k], ids)
				options.append(o)
			s = DialogueSteps.ask(a[0], a[1], options)
		"card":
			if a.size() > 2:
				s = CardSteps.card(a[0], a[1], a[2])
			elif a.size() > 1:
				s = CardSteps.card(a[0], a[1])
			else:
				s = CardSteps.card(a[0])
		"wait":
			s = ControlSteps.wait(float(a[0]))
		"branch":
			if a.size() > 2:
				s = ControlSteps.branch(_cond(a[0]), _list(a[1], path + "/yes", ids), _list(a[2], path + "/no", ids))
			else:
				s = ControlSteps.branch(_cond(a[0]), _list(a[1], path + "/yes", ids))
		"fx":
			s = ControlSteps.fx(a[0])
		"objective":
			s = ControlSteps.objective(a[0])
		"sound":
			s = EffectSteps.sound(a[0])
		"shake":
			s = EffectSteps.shake(float(a[0])) if a.size() else EffectSteps.shake()
		"flash":
			s = EffectSteps.flash(float(a[0])) if a.size() else EffectSteps.flash()
		"stage":
			var actors: Array = []
			for x: Dictionary in (a[1] if a.size() > 1 else []):
				var e: Dictionary = x.duplicate()
				e["at"] = _pt(e["at"])
				if e.has("behavior"):
					e["behavior"] = _behavior(e["behavior"])
				actors.append(e)
			s = StageSteps.stage(a[0], actors, a[2] if a.size() > 2 else {})
		"actor":
			s = StageSteps.actor(a[0], a[1], _pt(a[2]), _behavior(a[3]) if a.size() > 3 else null, a[4] if a.size() > 4 else null)
		"behave":
			s = StageSteps.behave(a[0], _behavior(a[1]))
		"remove":
			s = StageSteps.remove(a[0])
		"move":
			if a.size() > 3:
				s = StageSteps.move(a[0], _pt(a[1]), float(a[2]), bool(a[3]))
			elif a.size() > 2:
				s = StageSteps.move(a[0], _pt(a[1]), float(a[2]))
			else:
				s = StageSteps.move(a[0], _pt(a[1]))
		"moveAsync":
			if a.size() > 3:
				s = StageSteps.move_async(a[0], _pt(a[1]), float(a[2]), bool(a[3]))
			elif a.size() > 2:
				s = StageSteps.move_async(a[0], _pt(a[1]), float(a[2]))
			else:
				s = StageSteps.move_async(a[0], _pt(a[1]))
		"face":
			s = StageSteps.face(a[0], a[1])
		"skin":
			s = StageSteps.skin(a[0])
		"emote":
			s = StageSteps.emote(a[0], a[1]) if a.size() > 1 else StageSteps.emote(a[0])
		"carry":
			s = CarrySteps.carry(a[0])
		"dropCarried":
			s = CarrySteps.drop_carried()
		"setCarried":
			var text: Variant = a[0]
			var mouth: bool = a[1]
			s = ControlSteps.call_fn(func(ctx: StoryScene) -> void: CarrySteps.set_carried(ctx, text, mouth))
		"gearOn":
			var style: String = a[0]
			s = ControlSteps.call_fn(func(ctx: StoryScene) -> void: HeadGearSteps.put_on_head_gear(ctx, style))
		"gearOff":
			var how: String = a[0]
			var from: Variant = _pt(a[1]) if a.size() > 1 else null
			s = ControlSteps.call_fn(func(ctx: StoryScene) -> void: HeadGearSteps.take_off_head_gear(ctx, how, from))
		"visor":
			var v: float = a[0]
			s = ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.visor = v)
		_:
			push_error("no step %s" % f)
			return null
	ids[s] = path
	return s


# ------------------------------------------------------------------ option_view

func test_option_view_over_options_and_sentiment_as_the_ts() -> void:
	var cases: Array = Fixtures.load("story_steps/option_view")
	check(cases.size() == 110, "the cases (%d)" % cases.size())
	for c: Dictionary in cases:
		var state: Dictionary = CampaignRules.new_campaign()
		(state["meters"] as Dictionary)["sentiment"] = float(c["sentiment"])
		var got: Dictionary = DialogueSteps.option_view(c["option"], state)
		var d: String = _diff(got, c["view"], "%s at %s" % [str(c["option"]), str(c["sentiment"])])
		if d != "":
			failures.append("%s: %s" % [current, d])


# ------------------------------------------------------------------ runs

func test_say_lines_as_the_ts() -> void:
	_run("say")


func test_ask_choices_as_the_ts() -> void:
	_run("ask")


func test_ask_with_every_option_out_of_reach_as_the_ts() -> void:
	_run("ask_unmoved")


func test_cards_and_the_small_steps_as_the_ts() -> void:
	_run("card")


func test_the_stage_steps_carrying_and_the_head_gear_as_the_ts() -> void:
	_run("stage")


func test_moves_waiting_out_their_time_limit_and_the_calls_before_a_stage_as_the_ts() -> void:
	_run("move_limit")


func test_the_autopilot_playing_lines_choices_and_cards_first_as_the_ts() -> void:
	_run("pilot_first")


func test_the_autopilot_picking_at_random_through_an_interrupt_as_the_ts() -> void:
	_run("pilot_random")


func _run(run_name: String) -> void:
	var fx: Dictionary = Fixtures.load("story_steps/run_" + run_name)
	var game: Game = _begin(str(fx["bank"]))
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	var speed_was: String = game.settings.text_speed
	game.settings.text_speed = fx["speed"]
	SvRandom.seed(int(fx["seed"]))
	var ids: Dictionary = {}
	var fired: Array = []
	var state: Dictionary = CampaignRules.new_campaign()
	(state["meters"] as Dictionary)["sentiment"] = float(fx["sentiment"])
	var spec: Array = fx["script"]
	var script: Callable = func() -> Array:
		var out: Array = []
		for k: int in spec.size():
			out.append(_build(spec[k], str(k), ids))
		return out
	var scene: StoryScene = _scene_of(game, state, int(fx["level"]), script, fired)
	var pilot: Autopilot = null
	if fx["pilot"] != null:
		var pp: Dictionary = fx["pilot"]
		pilot = Autopilot.new(Autopilot.PilotPolicy.new(pp["choice"], float(pp["skill"]), "knight", float(pp["seed"])))
	game.input.clear_pending()
	scene.pilot = pilot
	scene.enter()
	var discrete: Array = fx["discrete"]
	var continuous: Array = fx["continuous"]
	var steps: int = int(fx["steps"])
	check_eq(discrete.size(), steps + 1, "the discrete records")
	check_eq(continuous.size(), steps + 1, "the continuous records")
	var diff: String = _compare(scene, sounds, ids, pilot, false, discrete[0], continuous[0], 0)
	for step: int in range(1, steps + 1):
		if diff != "":
			break
		for e: Array in fx["events"]:
			if int(e[0]) != step:
				continue
			match str(e[1]):
				"tap":
					game.input.push_tap(float(e[2]), float(e[3]))
				"tapChoice":
					var b: DialogueBox.ChoiceButton = scene.dialogue._choice_list.buttons[int(e[2])]
					game.input.push_tap(b.box_x + b.box_w / 2, b.box_y + b.box_h / 2)
				"key":
					game.input.trigger(e[2])
				"interrupt":
					scene.interrupt(_list(e[2], "i%d" % step, ids).duplicate())
				"speed":
					game.settings.text_speed = e[2]
				_:
					failures.append("%s: unknown event %s" % [current, str(e)])
		game.input.update(DT)
		var before: Step = scene.current
		scene.update(DT)
		scene.render(1, DT)
		diff = _compare(scene, sounds, ids, pilot, scene.current != before, discrete[step], continuous[step], step)
	if diff != "":
		failures.append("%s: %s" % [current, diff])
	scene.exit()
	_deep_check(fired, fx["fired"], "the hooks")
	_deep_check(sounds.played, fx["sounds"], "the sounds after the run")
	check_eq((fx["errors"] as Array).size(), 0, "the TS logged no error")
	game.audio = audio_was
	sounds.free()
	game.settings.text_speed = speed_was
	game.input.clear_pending()
	_free_scene(scene)
	_end(game)


func _deep_check(got: Variant, want: Variant, msg: String) -> void:
	var d: String = _diff(got, want, msg)
	if d != "":
		failures.append("%s: %s" % [current, d])


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The running step's id (the dump's `idOf`).
static func _id_of(s: Step, ids: Dictionary) -> Variant:
	if s == null:
		return null
	if s is Step.ResumeStep:
		return "resume:%s" % ids.get((s as Step.ResumeStep).inner, "new")
	return ids.get(s, "new")


## The step's records against the fixture's: "" when they agree, else the first difference.
func _compare(scene: StoryScene, sounds: SoundLog, ids: Dictionary, pilot: Autopilot, ended: bool, want_d: Array,
		want_c: Array, step: int) -> String:
	var cur: Step = scene.current
	var box: DialogueBox = scene.dialogue
	var cards: CardLayer = scene.cards
	var w: World = scene.world
	var pl: Zampano = w.player if w != null else null
	var actors: Array = scene.actors.values()
	var inner: Step = (cur as Step.ResumeStep).inner if cur is Step.ResumeStep else cur
	var forced: Variant = (inner as DialogueSteps.AskStep)._forced if inner is DialogueSteps.AskStep else null
	var buttons: Array = []
	for b: DialogueBox.ChoiceButton in box._choice_list.buttons:
		buttons.append([_text_of(b._text), b.locked])
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append(n.words)
	var m: Dictionary = scene.state["meters"]
	var book: Dictionary = scene.state["book"]
	var labels: Variant = null
	var gears: Variant = null
	if w != null:
		var n_labels: int = 0
		var g_list: Array = []
		for e: Entity in w.entities:
			if e is CarriedLabel:
				n_labels += 1
			if e is HeadGear:
				var g: HeadGear = e
				g_list.append([g.kind, g.worn, g._mode, g.alive])
		labels = float(n_labels)
		gears = g_list
	var actor_rows: Array = []
	var actor_pos: Array = []
	for a: Actor in actors:
		actor_rows.append([a.label, a.animator.key if a.animator != null else null, a.animator.anim if a.animator != null else null,
			a.animator.dir if a.animator != null else null, a.behavior["kind"], a.arrived])
		actor_pos.append_array([a.gx, a.gy])
	var timer_keys: Array = []
	var timer_values: Array = []
	if pilot != null:
		for k: String in pilot._timers:
			timer_keys.append(k)
			timer_values.append(pilot._timers[k])
	var played: Array = sounds.played.duplicate()
	sounds.played.clear()
	var got_d: Array = [
		float(SvRandom.draws),
		_id_of(cur, ids),
		cur.kind if cur != null else null,
		ended,
		float(scene._runner.queue.size()),
		scene._runner.finished,
		[box.visible, _text_of(box._speaker_text), _text_of(box._text), box.typing, buttons, box._choice_list.selected,
			box._choice_list.keyboard],
		[cards.visible, cards._shown, cards.show_tap],
		notices,
		_text_of(scene.hud._objective),
		[[m["sentiment"], m["supervillained"], m["grace"], m["standing"]], scene.state["coins"],
			(book["marvels"] as Array).duplicate(), (book["remembered"] as Array).duplicate(),
			(scene.metrics["choices"] as Array).duplicate()],
		played,
		[CarrySteps.carrying(scene), CarrySteps.mouth_full(scene), labels],
		[gears, scene.visor_style],
		scene.screen_overlay._flash_color,
		[pl.animator.key, pl.animator.anim, pl.facing, pl.state] if pl != null else null,
		actor_rows,
		timer_keys,
		forced,
	]
	var got_c: Array = [box._shown, scene.screen_overlay._flash_alpha, scene.visor]
	if w != null:
		got_c.append_array([w.camera.shake_x, w.camera.shake_y])
	if pl != null:
		got_c.append_array([pl.gx, pl.gy, pl.energy.fraction])
	got_c.append_array(actor_pos)
	got_c.append_array(timer_values)
	var d: String = _diff(got_d, want_d, "step %d discrete" % step)
	if d != "":
		return d
	return _diff(got_c, want_c, "step %d continuous" % step, EPS)


# ------------------------------------------------------------------ the parts the runs leave implicit

func test_tapped_reads_taps_and_continue_keys_and_eats_them_during_the_guard() -> void:
	var game: Game = _begin()
	var fired: Array = []
	var empty: Callable = func() -> Array: return []
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 1, empty, fired)
	game.input.push_tap(10, 10)
	game.input.trigger("confirm")
	check_eq(DialogueSteps.tapped(scene, 0.15, 0.1), false, "within the guard")
	check_eq(game.input.peek_taps().size(), 0, "the tap eaten")
	check_eq(game.input.consume("confirm"), false, "the key eaten")
	game.input.trigger("pee")
	check_eq(DialogueSteps.tapped(scene, 0.15, 0.2), true, "a continue key after the guard")
	game.input.push_tap(10, 10)
	check_eq(DialogueSteps.tapped(scene, 0.15, 0.2), true, "a tap after the guard")
	check_eq(DialogueSteps.tapped(scene, 0.15, 0.2), false, "nothing pressed")
	game.input.trigger("action")
	game.input.push_tap(10, 10)
	check_eq(DialogueSteps.tapped(scene, 0.15, 0.15), false, "a press at the guard itself (t > guard)")
	check_eq([game.input.peek_taps().size(), game.input.consume("action")], [0, false], "the press at the guard eaten")
	game.input.trigger("confirm")
	check_eq(DialogueSteps.tapped(scene, 0.0, 0.0), false, "a guard of 0 at t 0")
	_free_scene(scene)
	_end(game)


## The steps' own thresholds at their exact values (dialogue.ts, card.ts): a press at a guard is eaten, one just after
## it counts; the ask shows its choices only past 0.3 s and picks only once CHOICE_GUARD has gone by (`<`); a timed card
## closes at its time (`>=`); the card's pilot presses only past 0.45 s. The step's clock is set, then `update(0)`.
func test_the_steps_guards_and_thresholds_at_their_exact_values() -> void:
	var game: Game = _begin()
	var fired: Array = []
	var empty: Callable = func() -> Array: return []
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 1, empty, fired)
	var input: SvInput = game.input
	var tiny: float = 1.0 / 1024.0
	# SayStep: guard 0.15.
	var say: DialogueSteps.SayStep = DialogueSteps.say("jack", "A LINE LONG ENOUGH TO STILL BE TYPING.")
	say.start(scene)
	say._t = 0.15
	input.trigger("confirm")
	check_eq([say.update(0.0, scene), scene.dialogue.typing, input.consume("confirm")], ["running", true, false],
		"say: a press at 0.15 s eaten, the line still typing")
	input.trigger("confirm")
	check_eq([say.update(tiny, scene), scene.dialogue.typing], ["running", false], "say: just past 0.15 s it finishes the typing")
	input.push_tap(100, 200)
	check_eq(say.update(0.0, scene), "done", "say: the next press closes it")
	say.stop(scene)
	# AskStep: the typing guard 0.15, the choices past 0.3 s, CHOICE_GUARD.
	var ask: DialogueSteps.AskStep = DialogueSteps.ask("jack", "A PROMPT LONG ENOUGH TO STILL BE TYPING?",
		[{"label": "A."}, {"label": "B."}])
	ask.start(scene)
	ask._t = 0.15
	input.trigger("confirm")
	check_eq([ask.update(0.0, scene), scene.dialogue.typing, input.consume("confirm")], ["running", true, false],
		"ask: a press at 0.15 s eaten, the prompt still typing")
	input.trigger("confirm")
	check_eq([ask.update(tiny, scene), scene.dialogue.typing, ask._phase], ["running", false, "typing"],
		"ask: just past 0.15 s it finishes the typing; no choices before 0.3 s")
	ask._t = 0.3
	check_eq([ask.update(0.0, scene), ask._phase, scene.dialogue.has_choices], ["running", "typing", false], "ask: at 0.3 s still the prompt")
	check_eq([ask.update(tiny, scene), ask._phase, scene.dialogue.has_choices], ["running", "choosing", true], "ask: past 0.3 s the choices")
	ask._shown_at = 0.0
	ask._t = Config.STORY.CHOICE_GUARD - tiny
	input.trigger("confirm")
	check_eq([ask.update(0.0, scene), input.consume("confirm")], ["running", false], "ask: a press within CHOICE_GUARD eaten")
	ask._t = Config.STORY.CHOICE_GUARD
	input.trigger("confirm")
	check_eq(ask.update(0.0, scene), "done", "ask: at CHOICE_GUARD the press picks")
	check_eq([scene._runner.queue.size(), scene.metrics["choices"]], [1, ["A."]], "ask: the pick's follow-up say and the choice")
	ask.stop(scene)
	# CardStep: guard 0.4, untimed and timed; a timed card closes at its time.
	var untimed: CardSteps.CardStep = CardSteps.card("BIG")
	untimed.start(scene)
	untimed._t = 0.4
	input.trigger("confirm")
	check_eq([untimed.update(0.0, scene), input.consume("confirm")], ["running", false], "untimed card: a press at 0.4 s eaten")
	input.trigger("confirm")
	check_eq(untimed.update(tiny, scene), "done", "untimed card: a press just past 0.4 s closes it")
	untimed.stop(scene)
	var timed: CardSteps.CardStep = CardSteps.card("BIG", "", {"seconds": 5})
	timed.start(scene)
	check_eq([timed._timing.seconds, timed._timing.show_tap], [5.0, false], "timed card: its timing")
	timed._t = 0.4
	input.push_tap(100, 200)
	check_eq([timed.update(0.0, scene), input.peek_taps().size()], ["running", 0], "timed card: a tap at 0.4 s eaten")
	input.push_tap(100, 200)
	check_eq(timed.update(tiny, scene), "done", "timed card: a tap just past 0.4 s closes it")
	timed._t = 5.0 - tiny
	check_eq(timed.update(0.0, scene), "running", "timed card: before its time")
	check_eq(timed.update(tiny, scene), "done", "timed card: at its time (>=)")
	# The card's pilot: past 0.45 s only.
	var pilot: Autopilot = Autopilot.new()
	timed._t = 0.45
	timed.pilot(DT, scene, pilot)
	check_eq([pilot._timers.has("card"), input.consume("confirm")], [false, false], "card pilot: nothing at 0.45 s")
	timed._t = 0.45 + tiny
	timed.pilot(DT, scene, pilot)
	check_eq([pilot._timers.has("card"), input.consume("confirm")], [true, true], "card pilot: a confirm past 0.45 s")
	timed.stop(scene)
	input.clear_pending()
	_free_scene(scene)
	_end(game)


func test_the_factories_kinds_and_defaults_through_story_steps() -> void:
	var say: Step = S.say("jack", "HI.")
	check(say is DialogueSteps.SayStep and say.kind == "SayStep", "say")
	check_eq((say as DialogueSteps.SayStep)._opts, {}, "say's options")
	var pr: DialogueSteps.SayStep = S.prof("ASIDE.")
	check_eq([pr._speaker, pr._text, pr.kind], ["professor", "ASIDE.", "SayStep"], "prof")
	var ask: Step = S.ask("jack", "Q?", [{"label": "A."}])
	check(ask is DialogueSteps.AskStep and ask.kind == "AskStep", "ask")
	var c: CardSteps.CardStep = S.card("BIG")
	check_eq([c._big, c._small, c._opts, c.kind], ["BIG", "", {}, "CardStep"], "card's defaults")
	var mv: StageSteps.MoveStep = S.move("jack", "1")
	check_eq([mv.actor_name, mv.to, mv.speed, mv.run, mv.kind], ["jack", "1", 2.4, false, "Object"], "move's defaults")
	var wt: ControlSteps.WaitStep = S.wait(0.5)
	check_eq([wt.seconds, wt.kind], [0.5, "Object"], "wait")
	var nothing: Callable = func(_ctx: StoryScene) -> void: pass
	var yes: Callable = func(_s: Dictionary) -> bool: return true
	var no: Callable = func(_s: Dictionary) -> bool: return false
	for s: Step in [S.call_fn(nothing), S.fx({}), S.branch(yes, [] as Array[Step]), S.objective("X"),
			S.sound("bark"), S.shake(), S.flash(), S.stage("study"),
			S.actor("a", "jack", "1"), S.behave("a", {"kind": "idle"}), S.remove("a"),
			S.move_async("a", "1"), S.face("a", "N"), S.skin("zampano"), S.emote("a"),
			S.carry("X"), S.drop_carried()]:
		check(s is ControlSteps.CallStep and s.kind == "Object" and s.play == "", "a call step (%s)" % s.kind)
	# The defaults reach the scene: shake 4, a white flash at 0.9, an empty else-arm.
	var game: Game = _begin()
	var fired: Array = []
	var empty: Callable = func() -> Array: return []
	var scene: StoryScene = _scene_of(game, CampaignRules.new_campaign(), 1, empty, fired)
	var fl: Step = S.flash()
	fl.start(scene)
	check_eq([scene.screen_overlay._flash_color, scene.screen_overlay._flash_alpha], [float(0xffffff), 0.9], "flash's defaults")
	var br: Step = S.branch(no, [S.wait(1)] as Array[Step])
	br.start(scene)
	check_eq(scene._runner.queue.size(), 0, "the empty else-arm inserts nothing")
	check_eq(br.update(DT, scene), "done", "a call is done at its first update")
	_free_scene(scene)
	_end(game)
