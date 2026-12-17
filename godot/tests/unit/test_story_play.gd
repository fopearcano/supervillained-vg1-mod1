extends TestCase
## Godot-only (phase 07, step G: the story's automation has no TS test; its TS twins are main.ts's `?story=` and `?auto=`,
## StoryFlow's `debugPlay`, `debugReset`, `debugSkipCurrent` and `log`, `__sv.storyIds()`, and scripts/godot/ts_trace.mjs's
## story lines): godot/src/automation/story_play.gd (StoryPlay, the stand-in for StoryFlow until phase 09), Sv's story
## members (sv.gd), MainGame.autopilot_policy (main.ts's `?auto=1` policy), DEBUG > PLAY SCENE (debug_menu.gd) and the
## trace runner's story line (trace.gd), on a Game built headless outside the tree (Storage in a scratch folder, a 400 x
## 860 window, the campaign's clock the harness's), with a Flow beside the story as the full game's entry makes them.
## The chapters are a test's own while a test runs (Chapters.CHAPTERS holds level 1 since phase 08: put back after), with DEBUG > STORY
## UI's development sub-level ("UI") for a real script with a stage, a choice and cards:
## - story_ids lists the scripted sub-levels of the chapters in order (not the Green Zone walk); none in 07; Sv's the same,
##   none without a story;
## - debug_play: the sub-level on a fresh attempt of the story's campaign (a copy), replacing the stack, the chapter's
##   music, `play_as`; an id no chapter has is an error naming it, then the title with the DEBUG menu over it;
## - without the autopilot: its end commits the attempt (marked complete, saved at the clock's time; the level's end: the
##   intro music at once, a next sub-level of its level: at the glitch's midpoint) and goes back to the DEBUG menu under
##   a glitch; its MENU suspends the controls, ducks the music, keeps the time played
##   (saved), drops the rest, pauses the scene under a stand-in of the story's pause (nothing it does after MENU counts,
##   its script's end included), and goes back too;
## - under the autopilot: the sub-levels of a chapter chain at a glitch's midpoint, the Green Zone walk logged and
##   passed, each logged as StoryFlow logs it (the PlaytestEntry's keys in order), each scene's pilot seeded 1 + the
##   log's length with the policy's choice, skill and ending, the ending logged at the end; debug_skip_current gives up
##   (logged skipped) and goes on; debug_reset gives a fresh saved campaign and an empty log;
## - Sv: play_story gives the story scene on top; scene() is the top when the run has `--story=` (not the trace
##   runner's); no story, an error;
## - MainGame.autopilot_policy over main.ts's cases (skill clamped, not a number: the default, read as JS's Number:
##   hex, binary, an upper-case exponent; ending, choice);
## - PLAY SCENE: one row saying none is ported while no chapter is, which does nothing; the ported sub-levels' ids and
##   titles otherwise (from 08 level 1's 1.0 to 1.5, the Green Zone walk with them: DebugMenuScene.scene_ids), a pick
##   playing it at a glitch's midpoint and its MENU coming back, 1.0 starting the Green Zone walk with its briefing;
##   without a flow, nothing;
## - TraceRunner.story_line: ts_trace.mjs's keys in its order and its values (bits, minis as the report writes them).

const SCRATCH: String = "user://test-storage/story-play/"
## The figures and portraits DEBUG > STORY UI's sub-level shows.
const CAST: Array[String] = ["zampano", "watson", "confusione", "professor", "bagnaskizMarshal"]

var _bank_was: String = ""
## Every scene that was on the stack during the test (taken off inside glitches, their roots queued: freed in `_end`).
var _seen: Dictionary = {}
var _chapters_was: Array[CampaignTypes.ChapterDef] = []


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
	Build.ensure_characters(CAST)
	CampaignSave.clock = func() -> float: return Runner.FIXED_NOW
	_chapters_was = Chapters.CHAPTERS.duplicate()
	SvRandom.seed(1)
	var game: Game = Game.new()
	_seen = {}
	var was: Callable = game.scenes.on_change
	var seen: Dictionary = _seen
	game.scenes.on_change = func() -> void:
		if not was.is_null():
			was.call()
		for sc: SvScene in game.scenes.all:
			seen[sc] = true
	return game


func _end(game: Game) -> void:
	game.input.override = null
	while game.scenes.top != null:
		var s: SvScene = game.scenes.top
		game.scenes.pop()
		_seen[s] = true
	for s: SvScene in _seen:
		_free_scene(s)
	_seen = {}
	game.free()
	Chapters.CHAPTERS = _chapters_was
	CampaignSave.clock = Callable()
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


## A scene the test saw, freed with what its exit queues (the test runner never flushes the queue).
static func _free_scene(s: SvScene) -> void:
	if s is GameScene:
		var g: GameScene = s
		if is_instance_valid(g.world.root):
			g.world.root.free()
		if is_instance_valid(g.fx.popups):
			g.fx.popups.free()
		if is_instance_valid(g.fx.voices):
			g.fx.voices.free()
	if s is StoryScene:
		var st: StoryScene = s
		_free_queued(st.world_fx)
		_free_queued(st.particles)
		_free_queued(st.popups)
	if is_instance_valid(s.root):
		s.root.free()


static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## A test chapter: level 1's palette and music, sub-levels T.0 (the Green Zone walk, level 1) and T.1, T.2 waiting
## `first` and `second` seconds.
static func _test_chapter(first: float = 0.5, second: float = 0.25) -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 1
	ch.title = "TEST"
	ch.intro = ""
	ch.cast = ""
	ch.theme = "greenzone"
	ch.music = "greenzone"
	ch.professor = {"text": ""}
	var subs: Array[CampaignTypes.SubLevelDef] = [
		CampaignTypes.SubLevelDef.new("T.0", "THE WALK", "", "", Callable(), 1),
		CampaignTypes.SubLevelDef.new("T.1", "THE FIRST OF TWO TESTS", "", "",
			func() -> Array[Step]: return [S.wait(first)] as Array[Step]),
		CampaignTypes.SubLevelDef.new("T.2", "THE SECOND", "", "", func() -> Array[Step]: return [S.wait(second)] as Array[Step]),
	]
	ch.sub_levels = subs
	return ch


## The flow and its story, as main_game.gd makes them.
static func _story_of(game: Game) -> StoryPlay:
	return StoryPlay.new(game, Flow.new(game))


static func _story_on(game: Game) -> StoryScene:
	return game.scenes.top as StoryScene if game.scenes.top is StoryScene else null


## Whether the title is on the stack with the DEBUG menu over it (StoryPlay._leave in a debug build).
static func _back_on_debug_menu(game: Game) -> bool:
	var all: Array[SvScene] = game.scenes.all
	return game.scenes.top is DebugMenuScene and all.size() == 3 and all[1] is TitleScene


## Steps until `cond` holds (at most `max_steps`); whether it does.
static func _until(game: Game, cond: Callable, max_steps: int = 120) -> bool:
	for k: int in max_steps:
		if cond.call():
			return true
		game.loop.step_now(1)
	return cond.call()


## The scene's steps skipped until its script is done (at most `max_skips`).
static func _skip_to_end(game: Game, scene: StoryScene, max_skips: int = 60) -> void:
	for k: int in max_skips:
		if scene.debug_state()["finished"]:
			return
		game.loop.step_now(2)
		scene.debug_skip()


# ------------------------------------------------------------------ ids

func test_story_ids_list_the_scripted_sub_levels_of_the_chapters() -> void:
	var game: Game = _begin()
	check_eq(StoryPlay.story_ids(), ["1.1", "1.2", "1.3", "1.4", "1.5"] as Array[String],
		"level 1 ported in 08: its scripted sub-levels, not the walk (1.0)")
	Chapters.CHAPTERS = [_test_chapter()]
	check_eq(StoryPlay.story_ids(), ["T.1", "T.2"] as Array[String], "the chapters' sub-levels in order, not the walk")
	var story: StoryPlay = _story_of(game)
	var bridge: Node = _new_sv()
	check_eq(bridge.call("story_ids"), [] as Array[String], "Sv without a story (the edition): none")
	bridge.call("attach", game, Args.from_search(""), story.flow, story)
	check_eq(bridge.call("story_ids"), ["T.1", "T.2"] as Array[String], "Sv's: the story's")
	bridge.free()
	_end(game)


# ------------------------------------------------------------------ debug_play

func test_an_unknown_id_is_an_error_naming_it_then_the_debug_menu() -> void:
	var game: Game = _begin()
	var story: StoryPlay = _story_of(game)
	expect_errors(1, func() -> void: story.debug_play("9.9"))
	var msg: Array[String] = []
	var log_before: int = logged_errors.size()
	story.debug_play("2.1")
	for k: int in range(log_before, logged_errors.size()):
		msg.append(logged_errors[k])
	logged_errors.resize(log_before)
	check(msg.size() == 1 and msg[0].contains("[story] no sub-level '2.1' in the ported chapters (1.1 1.2 1.3 1.4 1.5)"),
		"the error names it and the ported ones (%s)" % str(msg))
	check(_back_on_debug_menu(game), "then the title with the DEBUG menu over it (%s)" % game.scenes.top.kind)
	_end(game)


func test_debug_play_plays_it_on_an_attempt_replacing_the_stack() -> void:
	var game: Game = _begin()
	var story: StoryPlay = _story_of(game)
	story.flow.to_title()
	story.play_as = "sbrimbrulon"
	story.debug_play("UI")
	var scene: StoryScene = _story_on(game)
	check(scene != null and game.scenes.all.size() == 1, "the story scene alone on the stack")
	check_eq(scene.sub.id, "UI", "the sub-level")
	check(scene.chapter == StoryUiScene.CHAPTER, "its chapter")
	check(not is_same(scene.state, story.state) and JsJson.stringify(scene.state) == JsJson.stringify(story.state),
		"an attempt: the campaign's copy")
	check_eq(scene.play_as, "sbrimbrulon", "played as the story's dog")
	check(not scene.restarted and scene.pilot == null, "not restarted, no autopilot")
	check_eq(game.audio.current_track(), "greenzone", "the chapter's music")
	# start_sub itself plays it (debug_play only sets it first).
	game.audio.play_track("intro")
	story.start_sub(StoryUiScene.CHAPTER, StoryUiScene.SUB)
	check_eq(game.audio.current_track(), "greenzone", "start_sub: the chapter's music")
	_end(game)


# ------------------------------------------------------------------ without the autopilot

func test_its_end_commits_the_attempt_and_goes_back_to_the_debug_menu() -> void:
	var game: Game = _begin()
	var story: StoryPlay = _story_of(game)
	story.debug_play("UI")
	var scene: StoryScene = _story_on(game)
	scene.apply({"supervillained": 3.0})
	_skip_to_end(game, scene)
	check(scene.debug_state()["finished"], "the script ran to its end")
	check(is_same(story.state, scene.state), "the attempt is the campaign now")
	check(CampaignRules.is_complete(story.state, "UI"), "marked complete")
	var saved: Variant = Storage.get_value(CampaignSave.KEY, null)
	check(saved is Dictionary and ((saved as Dictionary)["completed"] as Array) == ["UI"]
		and JsJson.stringify(saved) == JsJson.stringify(story.state), "saved (%s)" % JsJson.stringify(saved))
	check_eq(float(story.state["meters"]["supervillained"]), 16.0, "with what the scene did (its +3 and the script's)")
	check_bits(float((saved as Dictionary)["savedAt"]), Runner.FIXED_NOW, "at the clock's time")
	check(game.transition.busy and _story_on(game) == scene, "a glitch, the scene still on top")
	check_eq(game.audio.current_track(), "intro", "the level's end: the intro music at once")
	game.loop.step_now(60)
	check(_back_on_debug_menu(game), "back to the DEBUG menu over the title (%s)" % game.scenes.top.kind)
	check(story.play_log.is_empty(), "nothing logged without the autopilot")
	_end(game)


func test_its_end_with_a_next_sub_level_in_its_level_goes_to_its_cards() -> void:
	var game: Game = _begin()
	Chapters.CHAPTERS = [_test_chapter()]
	var story: StoryPlay = _story_of(game)
	story.debug_play("T.1")
	var scene: StoryScene = _story_on(game)
	_skip_to_end(game, scene)
	check(CampaignRules.is_complete(story.state, "T.1") and not CampaignRules.is_complete(story.state, "T.2"),
		"T.1 complete, T.2 next")
	# StoryFlow glitches into T.2's card (showSub), whose intro music starts at the midpoint, not at once.
	check(game.transition.busy and game.audio.current_track() == "greenzone", "a glitch, the level's music still on")
	game.loop.step_now(60)
	check(_back_on_debug_menu(game) and game.audio.current_track() == "intro",
		"at its midpoint the cards' intro music, then the DEBUG menu (%s)" % game.scenes.top.kind)
	_end(game)


func test_its_menu_keeps_the_time_drops_the_rest_and_goes_back() -> void:
	var game: Game = _begin()
	var story: StoryPlay = _story_of(game)
	story.debug_play("UI")
	var scene: StoryScene = _story_on(game)
	scene.apply({"supervillained": 3.0})
	game.loop.step_now(120)
	var played: float = float(scene.state["playTime"])
	game.input.trigger("menu")
	game.loop.step_now(1)
	check(game.transition.busy, "a glitch")
	check(game.scenes.top is StoryPlay.PauseStandIn and game.scenes.top.kind == "StoryPauseStandIn"
		and game.scenes.top.pauses_below and game.scenes.all[0] == scene, "the pause's stand-in over the scene")
	var menu_button: InputTypes.VirtualButton = game.input.buttons.get("menu")
	check(menu_button != null and not menu_button.enabled and not scene.controls.root.visible, "the controls suspended")
	check_eq(game.audio._duck, 0.4, "the music ducked")
	check_bits(float(story.state["playTime"]), played + 1.0 / 60.0, "the time played kept")
	check_eq(float(story.state["meters"]["supervillained"]), 10.0, "the rest dropped")
	check(not CampaignRules.is_complete(story.state, "UI"), "not complete")
	var saved: Variant = Storage.get_value(CampaignSave.KEY, null)
	check(saved is Dictionary and float((saved as Dictionary)["playTime"]) == played + 1.0 / 60.0, "saved with it")
	# MENU again during the glitch: nothing more (the scene is paused under the stand-in).
	game.input.trigger("menu")
	game.loop.step_now(1)
	check_bits(float(scene.state["playTime"]), played + 1.0 / 60.0, "the scene paused")
	game.loop.step_now(60)
	check(_back_on_debug_menu(game), "back to the DEBUG menu over the title (%s)" % game.scenes.top.kind)
	check_eq(game.audio._duck, 1.0, "the title's music lifts the ducking")
	_end(game)


func test_after_its_menu_its_end_during_the_glitch_commits_nothing() -> void:
	var game: Game = _begin()
	Chapters.CHAPTERS = [_test_chapter(0.6)]
	var story: StoryPlay = _story_of(game)
	story.debug_play("T.1")
	var scene: StoryScene = _story_on(game)
	game.loop.step_now(30)
	game.input.trigger("menu")
	game.loop.step_now(1)
	var at_menu: float = scene.time
	# The wait would end 0.6 s in, before the glitch's midpoint (0.25 s after MENU).
	game.loop.step_now(60)
	check_bits(scene.time, at_menu, "the scene was not updated after MENU")
	check(not scene.debug_state()["finished"], "its script did not end")
	check(not CampaignRules.is_complete(story.state, "T.1"), "not complete")
	var saved: Variant = Storage.get_value(CampaignSave.KEY, null)
	check(saved is Dictionary and ((saved as Dictionary)["completed"] as Array).is_empty(), "nothing committed in the save")
	check(_back_on_debug_menu(game), "back to the DEBUG menu over the title (%s)" % game.scenes.top.kind)
	_end(game)


# ------------------------------------------------------------------ under the autopilot

func test_the_autopilot_chains_a_chapters_sub_levels_and_logs_them() -> void:
	var game: Game = _begin()
	Chapters.CHAPTERS = [_test_chapter()]
	var story: StoryPlay = _story_of(game)
	story.autopilot = Autopilot.PilotPolicy.new("last", 0.4, "alpha")
	story.debug_play("T.0")
	# The Green Zone walk: logged and passed, on into T.1 at the glitch's midpoint.
	check_eq(story.play_log.size(), 1, "the walk logged")
	check_eq(JsJson.stringify(story.play_log[0]),
		'{"id":"T.0","time":0,"metrics":null,"meters":{"sentiment":20,"supervillained":10,"grace":70,"standing":50},"greenZone":true}',
		"as StoryFlow logs it")
	check(CampaignRules.is_complete(story.state, "T.0"), "marked complete")
	check(game.transition.busy, "a glitch")
	check(_until(game, func() -> bool: return _story_on(game) != null and _story_on(game).sub.id == "T.1"),
		"T.1 at the midpoint (%s)" % game.scenes.top.kind)
	var one: StoryScene = _story_on(game)
	check(one.pilot != null and one.pilot.policy.choice == "last" and one.pilot.policy.skill == 0.4
		and one.pilot.policy.ending == "alpha" and one.pilot.policy.seed_value == 2.0, "its pilot: the policy, seed 1 + 1")
	check(_until(game, func() -> bool: return story.play_log.size() == 2), "T.1 logged at its end")
	var entry: Dictionary = story.play_log[1].duplicate()
	check(float(entry["time"]) >= 0.5 and float(entry["time"]) < 0.55, "at its time (%s)" % entry["time"])
	entry["time"] = 0.0
	check_eq(JsJson.stringify(entry), '{"id":"T.1","time":0,"metrics":{"restarts":0,"caught":0,"nerveBroken":0,"ran":0,'
		+ '"minis":[],"choices":[],"walkTime":0,"miniTime":0},"meters":{"sentiment":20,"supervillained":10,"grace":70,'
		+ '"standing":50},"skipped":false,"forage":{"treats":0,"poops":0,"shooed":0,"kit":0}}', "as StoryFlow logs it")
	check(_until(game, func() -> bool: return _story_on(game) != null and _story_on(game).sub.id == "T.2"), "T.2 next")
	check(_story_on(game).pilot.policy.seed_value == 3.0, "seed 1 + 2")
	check(_until(game, func() -> bool: return story.play_log.size() == 4), "T.2 logged, then the ending")
	check_eq(story.play_log[2]["id"], "T.2", "T.2")
	check_eq(JsJson.stringify(story.play_log[3]), ('{"id":"ending","time":0,"metrics":null,"meters":{"sentiment":20,'
		+ '"supervillained":10,"grace":70,"standing":50},"ending":"%s"}') % CampaignRules.ending(story.state), "logged so")
	check_eq(game.audio.current_track(), "intro", "the intro music")
	check(_back_on_debug_menu(game), "and the DEBUG menu (the ending card is phase 09's: %s)" % game.scenes.top.kind)
	check_eq(story.state["completed"], ["T.0", "T.1", "T.2"], "all three complete")
	_end(game)


func test_debug_skip_current_gives_up_and_goes_on_and_debug_reset_starts_afresh() -> void:
	var game: Game = _begin()
	Chapters.CHAPTERS = [_test_chapter(100.0)]
	var story: StoryPlay = _story_of(game)
	story.autopilot = Autopilot.PilotPolicy.new()
	story.debug_play("T.1")
	var one: StoryScene = _story_on(game)
	check(one.pilot.policy.seed_value == 1.0, "the first scene's pilot: seed 1")
	game.loop.step_now(90)
	story.debug_skip_current()
	check_eq(story.play_log.size(), 1, "logged")
	check(story.play_log[0]["skipped"] == true and float(story.play_log[0]["time"]) == one.time, "skipped, at its time")
	check(CampaignRules.is_complete(story.state, "T.1"), "counted as complete")
	check(_until(game, func() -> bool: return _story_on(game) != null and _story_on(game).sub.id == "T.2"), "on into T.2")
	story.debug_reset()
	check(story.play_log.is_empty(), "the log emptied")
	check_eq(JsJson.stringify(story.state), JsJson.stringify(_fresh_saved()), "a fresh campaign")
	check_eq(JsJson.stringify(Storage.get_value(CampaignSave.KEY, null)), JsJson.stringify(story.state), "saved")
	_end(game)


static func _fresh_saved() -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	s["savedAt"] = Runner.FIXED_NOW
	return s


# ------------------------------------------------------------------ Sv

## A bridge of the test's own (the autoload's script: the test runner has no /root/Sv); freed by the test.
static func _new_sv() -> Node:
	return (load("res://src/automation/sv.gd") as GDScript).new()


func test_sv_plays_a_story_and_its_scene_is_the_top_with_story() -> void:
	var game: Game = _begin()
	var story: StoryPlay = _story_of(game)
	var bridge: Node = _new_sv()
	bridge.call("attach", game, Args.from_search("?story=UI"), story.flow)
	var none: Array = [null]
	expect_errors(1, func() -> void: none[0] = bridge.call("play_story", "UI"), "no story: an error")
	check(none[0] == null, "and nothing")
	bridge.call("attach", game, Args.from_search("?story=UI"), story.flow, story)
	var got: SvScene = bridge.call("play_story", "UI")
	check(got is StoryScene and got == game.scenes.top, "the story scene on top")
	check(bridge.call("scene") == got, "scene(): the top with --story")
	var d: Dictionary = (got as StoryScene).debug_state()
	check_eq(d["sub"], "UI", "debug_state")
	(got as StoryScene).debug_skip()
	check(bridge.call("top") == got, "debug_skip keeps it on top")
	var unknown: Array = [got]
	expect_errors(1, func() -> void: unknown[0] = bridge.call("play_story", "9.9"), "an unknown id: an error")
	check(unknown[0] == null, "and no story scene (%s)" % game.scenes.top.kind)
	# Without --story, scene() is the flow's current (the title's park) or the top.
	bridge.call("attach", game, Args.from_search(""), story.flow, story)
	check(bridge.call("scene") == story.flow.current and story.flow.current != null, "scene() without --story: the park")
	# The trace runner's --story is not the page's (ts_trace.mjs opens it without story=): as without.
	bridge.call("attach", game, Args.from_search("?runner=trace&story=UI"), story.flow, story)
	check(bridge.call("scene") == story.flow.current, "scene() under the trace runner: as without --story")
	bridge.free()
	_end(game)


# ------------------------------------------------------------------ main.ts's ?auto=1

func test_the_autopilot_policy_reads_the_query_as_main_ts() -> void:
	var cases: Array = [
		# [query, choice, skill, ending]
		["?auto=1", "first", 0.7, "knight"],
		["?auto=1&skill=0.4&ending=alpha&choice=random", "random", 0.4, "alpha"],
		["?auto=1&skill=2&choice=last&ending=knight", "last", 1.0, "knight"],
		["?auto=1&skill=-3&choice=LAST&ending=ALPHA", "first", 0.0, "knight"],
		["?auto=1&skill=abc", "first", 0.7, "knight"],
		["?auto=1&skill=", "first", 0.0, "knight"],
		["?auto=1&skill=%201e-1%20", "first", 0.1, "knight"],
		# JS's Number(): an upper-case exponent, a bare point, hex and binary (no sign), Infinity; "1e" is no number.
		["?auto=1&skill=1E-1", "first", 0.1, "knight"],
		["?auto=1&skill=.5", "first", 0.5, "knight"],
		["?auto=1&skill=0x1", "first", 1.0, "knight"],
		["?auto=1&skill=0b0", "first", 0.0, "knight"],
		["?auto=1&skill=-0x1", "first", 0.7, "knight"],
		["?auto=1&skill=1e", "first", 0.7, "knight"],
		["?auto=1&skill=Infinity", "first", 0.7, "knight"],
	]
	for c: Array in cases:
		var p: Autopilot.PilotPolicy = MainGame.autopilot_policy(Args.from_search(c[0]))
		check_eq([p.choice, p.ending, p.seed_value], [c[1], c[3], null], c[0])
		check_bits(p.skill, c[2], c[0])
	# -0 clamps to +0 (Math.max(0, -0)).
	check_bits(MainGame.autopilot_policy(Args.from_search("?skill=-0")).skill, 0.0, "-0")


# ------------------------------------------------------------------ DEBUG > PLAY SCENE

func test_play_scene_lists_the_ported_sub_levels_and_plays_a_pick() -> void:
	var game: Game = _begin()
	var story: StoryPlay = _story_of(game)
	var flow: Flow = story.flow as Flow
	flow.to_title()
	# The title's glitch in, over (a pick waits for no transition).
	game.loop.step_now(60)
	flow.open_debug()
	var menu: DebugMenuScene = game.scenes.top as DebugMenuScene
	check(menu != null, "the DEBUG menu over the title")
	# Level 1 ported (phase 08): its sub-levels, the Green Zone walk (1.0) first, titles cut to 18 characters.
	check_eq(DebugMenuScene.scene_ids(), ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5"] as Array[String], "scene_ids")
	menu.actions["play_scene"].call()
	var level1: DebugListScene = game.scenes.top as DebugListScene
	check(level1 != null and Array(level1.names) == ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5"], "level 1's sub-levels")
	check_eq(Runner.row_labels(level1.menu), PackedStringArray(["1.0 The Green Zone", "1.1 A bucket on hi",
		"1.2 What a knight ", "1.3 The toll at th", "1.4 Santina's ball", "1.5 His own bed", "BACK"]), "their rows")
	level1.back()
	check(game.scenes.top == menu, "BACK: the DEBUG menu")
	# None ported (as in phase 07): one row saying so, which does nothing; BACK.
	Chapters.CHAPTERS = []
	menu.actions["play_scene"].call()
	var list: DebugListScene = game.scenes.top as DebugListScene
	check(list != null and Array(list.names) == [DebugMenuScene.NONE_PORTED], "one entry")
	check_eq(Runner.row_labels(list.menu), PackedStringArray([DebugMenuScene.NONE_PORTED, "BACK"]), "its rows")
	list.pick(DebugMenuScene.NONE_PORTED)
	check(game.scenes.top == list, "its pick does nothing")
	list.back()
	check(game.scenes.top == menu and menu.root.visible, "BACK: the DEBUG menu")
	# A chapter ported: its sub-levels' ids and titles (cut to 18 characters), its walk with them; a pick plays it at a
	# glitch's midpoint.
	Chapters.CHAPTERS = [_test_chapter(100.0)]
	menu.actions["play_scene"].call()
	list = game.scenes.top as DebugListScene
	check(Array(list.names) == ["T.0", "T.1", "T.2"], "the ported sub-levels (%s)" % str(list.names))
	check_eq(Runner.row_labels(list.menu),
		PackedStringArray(["T.0 THE WALK", "T.1 THE FIRST OF T", "T.2 THE SECOND", "BACK"]), "their rows")
	check(not game.transition.busy, "no transition running")
	list.pick("T.2")
	check(game.transition.busy, "a glitch")
	game.loop.step_now(30)
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.sub.id == "T.2" and game.scenes.all.size() == 1, "T.2 played, the stack replaced")
	# Its MENU: back to the DEBUG menu over the title.
	game.input.trigger("menu")
	game.loop.step_now(60)
	check(_back_on_debug_menu(game), "MENU: back to the DEBUG menu (%s)" % game.scenes.top.kind)
	menu = game.scenes.top as DebugMenuScene
	# Level 1's 1.0 (`greenZone: 1`): the Green Zone walk as the story plays it (StoryFlow.startSub:
	# Flow.playGreenZone, WalkFlow.play_with_briefing), the stack replaced at the glitch's midpoint by the walk, not yet
	# active, with its briefing over it.
	Chapters.CHAPTERS = _chapters_was.duplicate()
	menu.actions["play_scene"].call()
	list = game.scenes.top as DebugListScene
	list.pick("1.0")
	check(game.transition.busy, "1.0: a glitch")
	game.loop.step_now(30)
	var all: Array[SvScene] = game.scenes.all
	check(all.size() == 2 and all[0] is GameScene and all[1] is BriefingScene, "1.0: the briefing over the walk (%s)"
		% game.scenes.top.kind)
	if all.size() == 2 and all[0] is GameScene:
		var walk: GameScene = all[0]
		check(not walk.active and float(walk.level_def["number"]) == 1.0,
			"the Green Zone walk, LEVEL_1, waiting for the briefing")
	check(_story_on(game) == null and story.play_log.is_empty(), "no story scene, nothing logged")
	# Made without a flow: a pick does nothing.
	var alone: DebugMenuScene = DebugMenuScene.new(game)
	var top_was: SvScene = game.scenes.top
	alone.play_scene("T.1")
	game.loop.step_now(30)
	check(game.scenes.top == top_was, "without a flow: nothing (%s)" % game.scenes.top.kind)
	_end(game)


# ------------------------------------------------------------------ the trace's story line

func test_the_trace_line_of_a_story_scene_is_ts_traces() -> void:
	var game: Game = _begin()
	var story: StoryPlay = _story_of(game)
	story.debug_play("UI")
	var scene: StoryScene = _story_on(game)
	game.loop.step_now(3)
	var line: Dictionary = TraceRunner.story_line(scene, {"step": 3, "scene": scene.kind, "draws": 7})
	check_eq(line.keys(), ["step", "scene", "draws", "kind", "sub", "gx", "gy", "time", "meters", "flags", "metrics", "minis",
		"finished"], "ts_trace.mjs's keys, in its order")
	check_eq([line["step"], line["scene"], line["draws"], line["kind"], line["sub"], line["finished"]],
		[3, "StoryScene", 7, "SayStep", "UI", false], "the discrete fields")
	check_eq([line["gx"], line["gy"], line["time"]], [JsNumber.bits(scene.player.gx), JsNumber.bits(scene.player.gy),
		JsNumber.bits(scene.time)], "the continuous ones as bits")
	check_eq(JsJson.stringify(line["metrics"]),
		'{"restarts":0,"caught":0,"nerveBroken":0,"ran":0,"walkTime":"d:0000000000000000","miniTime":"d:0000000000000000"}',
		"metrics")
	check_eq(JsJson.stringify(line["meters"]), '{"sentiment":20,"supervillained":10,"grace":70,"standing":50}', "meters")
	check(not is_same(line["meters"], scene.state["meters"]), "a copy")
	# minis as the playtest report writes them: the first "Game" taken out.
	scene.metrics["minis"] = ["BoatGame:won", "LaddersGame:won(rough)", "GameGame:lost"]
	line = TraceRunner.story_line(scene, {})
	check_eq(line["minis"], ["Boat:won", "Ladders:won(rough)", "Game:lost"], "minis")
	check_eq(TraceRunner.bits(NAN), "d:7ff8000000000000", "every NaN the canonical one")
	check_eq(TraceRunner.bits(JsNumber.from_bits("d:fff8000000000001")), "d:7ff8000000000000", "even one of other bits")
	# Under a cut-in, the running step is the ResumeStep.
	scene.interrupt([S.wait(1)] as Array[Step])
	scene.interrupt([S.wait(1)] as Array[Step])
	game.loop.step_now(61)
	check_eq(TraceRunner.story_line(scene, {})["kind"], "ResumeStep", "a step resumed after a cut-in")
	_end(game)
