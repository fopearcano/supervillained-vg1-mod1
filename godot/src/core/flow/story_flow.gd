## Port of src/core/flow/storyFlow.ts
## Story flow: menu → level card → sub-level card → sub-level → … → the Professor's aside →
## next level → … → the ending. Progress is saved after every sub-level.
##
## Every attempt at a sub-level plays on a copy of the campaign (`beginAttempt`): the copy becomes
## the campaign when the scene is finished or skipped; RESTART SCENE and QUIT TO TITLE drop it
## (only the time played is kept), so a scene's choices and meters never count twice. Replays of
## finished scenes are attempts that are never committed.
##
## (`class_name StoryFlow`. Names GDScript owns: the TS `log` is `play_log` (the global `log`), `playAs` `play_as`,
## `debugPlay` `debug_play`, `debugReset` `debug_reset`, `debugSkipCurrent` `debug_skip_current`, `hasProgress`
## `has_progress`, `nextLabel` `next_label`, `newGame` `new_game`, `continueGame` `continue_game`, `addWalk` `add_walk`,
## `openMenu` `open_menu`; the private `replaying`, `showNotice`, `glitch`, `continueStory`, `openChapter`, `showSub`,
## `finishSub`, `supervillained`, `showEnding`, `pause`, `keepTime`, `openBook` are `_replaying`, `_show_notice`,
## `_glitch`, `_continue_story`, `_open_chapter`, `_show_sub`, `_finish_sub`, `_supervillained`, `_show_ending`,
## `_pause`, `_keep_time`, `_open_book`; `startSub` is `start_sub` (public: the smoke's STORY UI group starts DEBUG >
## STORY UI's sub-level with it). The constructor's `backToTitle` and `playGreenZone` are Callables (the flow's bound
## methods: no reference cycle). A PlaytestEntry is a Dictionary with the TS's keys in the TS's order (`id`, `time`,
## `metrics`, `meters`, then `skipped` and `forage`, or `greenZone`, or `ending`); its numbers are floats. The scene's
## hooks are the inner class `StoryFlow.Hooks` (the TS's object literal of two arrow functions). `finishSub`'s `opts` is
## a Dictionary ("attempt", "skipped", "logged"; a key left out is the TS's undefined). The pause's actions hold the
## pause through a weakref (a strong hold would be a cycle never freed).
##
## Godot-only, until phase 14 (Chapters.CHAPTERS lists the ported levels only): where the TS goes on into a level the
## port has not yet (the ending, once every ported sub-level is complete), `_show_ending` shows the development card
## NOT PORTED YET in a debug build (the test APKs) and then the story's menu; a release build and the autopilot open
## the menu at once (Chapters.all_ported; a deviation in docs/godot-port/STATUS.md). `debug_play("UI")` plays DEBUG >
## STORY UI's development sub-level (automation/story_ui_scene.gd) as a sub-level (the runners' proof since phase 07),
## and `story_ids()` is main.ts's `__sv.storyIds()` (the scripted sub-levels of the ported chapters). An id no ported
## chapter has opens the story's menu as the TS's does, with a warning naming it (the TS's chapters have it).
class_name StoryFlow
extends RefCounted

## The id of DEBUG > STORY UI's sub-level (StoryUiScene.SUB.id), which `debug_play` plays too (see the header).
const STORY_UI_ID: String = "UI"

## The story's pause asks before these (confirmOver).
static var RESTART_SCENE: ConfirmOver.Question = ConfirmOver.Question.new("RESTART SCENE?",
	"THE SCENE STARTS OVER. WHAT YOU DID IN IT IS LOST.")
static var SKIP_SCENE: ConfirmOver.Question = ConfirmOver.Question.new("SKIP SCENE?",
	"THE SCENE COUNTS AS PLAYED, WITH WHAT YOU DID IN IT SO FAR.")
static var QUIT_SCENE: ConfirmOver.Question = ConfirmOver.Question.new("QUIT TO TITLE?",
	"WHAT YOU DID IN THIS SCENE IS LOST. THE STORY BEFORE IT IS SAVED.")

## Godot-only (see the header): the development card where the story goes on past the ported levels, in a debug build.
static var NOT_PORTED_CARD: Array = [
	{"text": "NOT PORTED YET", "color": Retro.C.yellow, "scale": 1.0, "gap": 14.0},
	{"text": "THE STORY GOES ON IN LEVELS THE GODOT PORT HAS NOT REACHED YET. THE STORY'S MENU FOLLOWS.",
		"color": Retro.C.white, "gap": 12.0},
	{"text": "DEBUG BUILD ONLY", "color": "#9aa4c0"},
]


## A story scene's hooks (startSub's object literal): its end commits the attempt and moves on (finishSub), its MENU
## opens the story's pause.
class Hooks extends StoryHooks:
	var _flow: StoryFlow
	var _chapter: CampaignTypes.ChapterDef
	var _sub: CampaignTypes.SubLevelDef

	func _init(p_flow: StoryFlow, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef) -> void:
		_flow = p_flow
		_chapter = p_chapter
		_sub = p_sub

	func on_finished(scene: StoryScene) -> void:
		_flow._finish_sub(_chapter, _sub, {"attempt": scene.state})

	func on_menu(_scene: StoryScene) -> void:
		_flow._pause(_chapter, _sub)


var game: Game
var state: Dictionary = CampaignSave.load_campaign()
## Automated playtest: when set, every sub-level is played by an Autopilot and they chain without cards.
var autopilot: Autopilot.PilotPolicy = null
## Who the player controls in the story scenes (`?as=sbrimbrulon|bagnaskiz`; Zampanò otherwise).
var play_as: String = "zampano"
## One entry per finished sub-level while the autopilot is on (the TS's `log`).
var play_log: Array[Dictionary] = []
## Replaying a finished sub-level: it plays on a copy of the campaign and nothing is saved.
var _replaying: bool = false
var _back_to_title: Callable
## Plays the Green Zone walk (1.0) and calls `done` when he reaches the exit.
var _play_green_zone: Callable


func _init(p_game: Game, back_to_title: Callable, play_green_zone: Callable) -> void:
	game = p_game
	_back_to_title = back_to_title
	_play_green_zone = play_green_zone
	# The story's own music (levels 2 to 8): only a build with the story ships these files.
	game.audio.add_music(StoryMusic.STORY_MUSIC_FILES)
	# The One-Dog Band's sounds (the story's alone, like its music).
	game.audio.add_sounds(BandSounds.BAND_SOUNDS)
	# The beat games' accompaniment (4.1, 4.3): RhythmGame plays them, so they must be here first.
	game.audio.add_sounds(BeatSounds.BEAT_SOUNDS)


## Godot-only: main.ts's `__sv.storyIds()`: the ids of the scripted sub-levels of the ported chapters (the 1.0 Green Zone
## walk is covered by the walk's own scenarios).
static func story_ids() -> Array[String]:
	var out: Array[String] = []
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for s: CampaignTypes.SubLevelDef in c.sub_levels:
			if s.green_zone == 0:
				out.append(s.id)
	return out


## A saved story to continue (at least one sub-level finished).
func has_progress() -> bool:
	return (CampaignSave.load_campaign()["completed"] as Array).size() > 0


## Where Continue goes ("LEVEL 3: 3.2 THE PRICE OF PASSAGE"), or null when all is done.
func next_label() -> Variant:
	var st: Dictionary = CampaignSave.load_campaign()
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			if not CampaignRules.is_complete(st, sub.id):
				return "LEVEL %d: %s %s" % [ch.number, sub.id, sub.title.to_upper()]
	return null


## New game: a fresh campaign from the Green Zone walk.
func new_game() -> void:
	_replaying = false
	state = CampaignSave.reset_campaign()
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	_show_sub(ch, ch.sub_levels[0], true)


## Continue: the next unfinished sub-level (the level select once everything is done).
func continue_game() -> void:
	_replaying = false
	state = CampaignSave.load_campaign()
	if _show_notice(continue_game):
		return
	if next_label() == null:
		open_menu()
		return
	_continue_story()


## A save from before a rewrite (core/state/campaign_save.gd: migrateV1, the Fourth Crusade dream;
## migrateV2, Level 1): one card says what was kept, then the notice is cleared for good and `next`
## runs. False when there is none.
func _show_notice(next: Callable) -> bool:
	var notice: Variant = state.get("notice")
	if not _truthy(notice):
		return false
	state["notice"] = null
	CampaignSave.save_campaign(state)
	game.audio.play_track("intro")
	game.scenes.replace_all(StoryCardScene.new(game, 0x0a0a14, StoryCards.notice_card(str(notice)),
		func() -> void: _glitch(next)))
	return true


## The Green Zone walk (1.0) is over: its coins go to the story's purse, its time to the play time.
func add_walk(coins: float, seconds: float) -> void:
	if _replaying:
		return
	if coins != 0.0 and not is_nan(coins):
		CampaignRules.apply_effects(state, {"coins": coins})
	state["playTime"] = float(state["playTime"]) + JsMath.max(0, seconds)
	CampaignSave.save_campaign(state)


## The story scene on top of the stack, or null.
var active: StoryScene:
	get:
		var top: SvScene = game.scenes.top
		return top as StoryScene if top is StoryScene else null


func _glitch(mid: Callable) -> void:
	game.audio.play("glitch")
	game.transition.play(mid, 0.5, 0.6)


func open_menu() -> void:
	_replaying = false
	state = CampaignSave.load_campaign()
	if _show_notice(open_menu):
		return
	game.audio.play_track("intro")
	game.scenes.replace_all(StoryMenuScene.new(game, state, Chapters.CHAPTERS, {
		"play": func(ch: CampaignTypes.ChapterDef) -> void: _glitch(func() -> void: _open_chapter(ch)),
		"cont": func() -> void: _glitch(_continue_story),
		"book": _open_book,
		"back": _back_to_title_now,
		"unlocked": unlocked,
	}))


## The menu's BACK (the TS's `back: () => this.backToTitle()`; a bound method: `_back_to_title` is a Callable field).
func _back_to_title_now() -> void:
	_back_to_title.call()


## Level 1 is always open; a later level opens when the previous one is complete.
func unlocked(ch: CampaignTypes.ChapterDef) -> bool:
	if ch.number == 1:
		return true
	var prev: CampaignTypes.ChapterDef = null
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		if c.number == ch.number - 1:
			prev = c
			break
	if prev == null:
		return false
	for s: CampaignTypes.SubLevelDef in prev.sub_levels:
		if not CampaignRules.is_complete(state, s.id):
			return false
	return true


func _continue_story() -> void:
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			if not CampaignRules.is_complete(state, sub.id):
				_show_sub(ch, sub, ch.sub_levels[0] == sub)
				return
	_show_ending()


## The level's sub-level list (replays and the next scene).
func _open_chapter(ch: CampaignTypes.ChapterDef) -> void:
	_replaying = false
	# The menu's music, not ducked (coming back from a replay: its level's music, maybe paused).
	game.audio.play_track("intro")
	game.scenes.replace_all(StoryChapterScene.new(game, state, ch, {
		"play": func(sub: CampaignTypes.SubLevelDef) -> void:
			_glitch(func() -> void:
				_replaying = CampaignRules.is_complete(state, sub.id)
				_show_sub(ch, sub, not _replaying and ch.sub_levels[0] == sub)),
		"back": func() -> void: _glitch(open_menu),
	}))


func _show_sub(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef, with_chapter_card: bool) -> void:
	if autopilot != null:
		start_sub(ch, sub)
		return
	# Intro music while the player reads the cards; the level's own music plays in the scene.
	game.audio.play_track("intro")
	var start: Callable = func() -> void: _glitch(func() -> void: start_sub(ch, sub))
	var card: Array = StoryCards.sub_level_card(ch, sub, _replaying)
	# The Green Zone walk (1.0): one page, the level and what the walk is.
	if sub.green_zone != 0:
		game.scenes.replace_all(StoryCardScene.new(game, 0x140a24, card, start))
		return
	var sub_card: Callable = func() -> void: game.scenes.replace_all(StoryCardScene.new(game, 0x0a0a14, card, start))
	if not with_chapter_card:
		sub_card.call()
		return
	game.scenes.replace_all(StoryCardScene.new(game, 0x140a24, StoryCards.level_card(ch),
		func() -> void: _glitch(sub_card)))


func start_sub(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef, restart: bool = false) -> void:
	if sub.green_zone != 0:
		# The Green Zone walk is played by the walk's own scenes; the autopilot does not play it.
		if autopilot != null:
			play_log.append({"id": sub.id, "time": 0.0, "metrics": null,
				"meters": (state["meters"] as Dictionary).duplicate(), "greenZone": true})
			_finish_sub(ch, sub, {"logged": true})
			return
		_play_green_zone.call(float(sub.green_zone), func() -> void: _finish_sub(ch, sub))
		return
	game.audio.play_track(ch.music)
	var scene: StoryScene = StoryScene.new(game, CampaignSave.begin_attempt(state), ch, sub, Hooks.new(self, ch, sub))
	scene.restarted = restart
	scene.play_as = play_as
	if autopilot != null:
		var seed_value: float = float(autopilot.seed_value) if autopilot.seed_value != null else 1.0
		scene.pilot = Autopilot.new(Autopilot.PilotPolicy.new(autopilot.choice, autopilot.skill, autopilot.ending,
			seed_value + play_log.size()))
	game.scenes.replace_all(scene)


## A sub-level is over: its attempt (if it was a story scene) becomes the campaign, it is marked
## complete and saved, and the story moves on. A replay changes nothing, except the One-Dog
## Band and the knight's kit: the instruments (and the radiator) and the pieces it newly found
## are added to the saved campaign.
func _finish_sub(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef, opts: Dictionary = {}) -> void:
	var attempt: Variant = opts.get("attempt")
	if _replaying:
		_replaying = false
		if attempt != null:
			var tried: Dictionary = attempt
			var radiator: bool = not (state["band"] as Dictionary)["radiator"] and (tried["band"] as Dictionary)["radiator"]
			var band: bool = CampaignBand.merge_band(state, tried["band"]).size() > 0 or radiator
			if Kit.merge_kit(state, tried["kit"]).size() > 0 or band:
				CampaignSave.save_campaign(state)
		_glitch(func() -> void: _open_chapter(ch))
		return
	if attempt != null:
		state = attempt
	if autopilot != null and not opts.get("logged", false):
		var s: StoryScene = active
		var b: Dictionary = state["belly"]
		var forage: Dictionary = {"treats": b["treats"], "poops": b["poops"], "shooed": b["shooed"],
			"kit": float(((state["kit"] as Dictionary)["found"] as Array).size())}
		play_log.append({"id": sub.id, "time": s.time if s != null else 0.0,
			"metrics": s.metrics.duplicate(true) if s != null else null,
			"meters": (state["meters"] as Dictionary).duplicate(), "skipped": opts.get("skipped", false),
			"forage": forage})
	CampaignRules.mark_complete(state, sub.id)
	CampaignSave.save_campaign(state)
	# On to the next unfinished scene: a migrated save's finished scenes are not played again.
	var next: Variant = Progression.next_unfinished(state, Chapters.CHAPTERS, sub.id)
	if next != null and (next as Dictionary)["chapter"] == ch:
		var next_sub: CampaignTypes.SubLevelDef = (next as Dictionary)["sub"]
		_glitch(func() -> void: _show_sub(ch, next_sub, false))
		return
	var go_on: Callable = func() -> void:
		if next != null:
			_show_sub((next as Dictionary)["chapter"], (next as Dictionary)["sub"], true)
		else:
			_show_ending()
	if autopilot != null:
		_glitch(go_on)
		return
	# End of the level: "You've been supervillained" snaps in, then the Professor's aside.
	game.audio.play_track("intro")
	_supervillained(func() -> void:
		game.scenes.replace_all(StoryCardScene.new(game, 0x1a1206, StoryCards.professor_card(ch),
			func() -> void: _glitch(go_on))))


## The end of a level: the "You've been supervillained" logo over the frozen last scene (menus
## opened over it are closed first), then a glitch into `next`.
func _supervillained(next: Callable) -> void:
	var scenes: SvScene.SceneManager = game.scenes
	while scenes.all.size() > 1 and not scenes.top is StoryScene:
		scenes.pop()
	scenes.push(SupervillainedScene.new(game, func() -> void: _glitch(next)))


func _show_ending() -> void:
	# Godot-only until phase 14: no ending before the last level is ported (see the header).
	if not Chapters.all_ported():
		_not_ported_yet()
		return
	game.audio.play_track("intro")
	var e: String = CampaignRules.ending(state)
	if autopilot != null:
		play_log.append({"id": "ending", "time": 0.0, "metrics": null,
			"meters": (state["meters"] as Dictionary).duplicate(), "ending": e})
	game.scenes.replace_all(StoryCardScene.new(game, 0x000000, StoryCards.ending_card(state),
		func() -> void: _glitch(open_menu)))


## Godot-only (see the header): where the story goes on past the ported levels: the development card NOT PORTED YET in a
## debug build, then the story's menu; a release build and the autopilot open the menu at once.
func _not_ported_yet() -> void:
	game.audio.play_track("intro")
	if autopilot != null or not OS.is_debug_build():
		open_menu()
		return
	game.scenes.replace_all(StoryCardScene.new(game, 0x0a0a14, NOT_PORTED_CARD, func() -> void: _glitch(open_menu)))


func _pause(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef) -> void:
	var scene: StoryScene = active
	if scene == null:
		return
	scene.suspend_controls()
	game.audio.play("click")
	game.audio.set_duck(0.4)
	# The time played so far is saved now (the app may be closed while paused); the scene's
	# other changes wait for its end.
	_keep_time(scene)
	var g: Game = game
	var resume: Callable = func() -> void:
		while g.scenes.top != scene and g.scenes.top != null:
			g.scenes.pop()
		g.audio.set_duck(1)
		scene.resume_after_pause()
	# RESTART SCENE, SKIP SCENE and QUIT TO TITLE ask first (NO selected); Back and Escape say no.
	# (The pause is held weakly by its own actions: see the header.)
	var held: Dictionary = {"pause": null}
	var ask: Callable = func(question: ConfirmOver.Question, yes: Callable) -> void:
		var p: StoryPauseScene = (held["pause"] as WeakRef).get_ref() as StoryPauseScene
		if p != null:
			ConfirmOver.confirm_over(g, p, question, yes)
	var actions: Dictionary = {
		"resume": resume,
		"restart": func() -> void:
			ask.call(RESTART_SCENE, func() -> void:
				_glitch(func() -> void:
					_keep_time(scene)
					start_sub(ch, sub, true))),
	}
	# SKIP SCENE keeps what was done in it so far. A development aid the owner removes for the
	# final release: DEV.SKIP_SCENE (config/dev.ts) false takes it out of every pause menu.
	if Config.DEV.SKIP_SCENE:
		actions["skip"] = func() -> void:
			ask.call(SKIP_SCENE, func() -> void:
				_glitch(func() -> void:
					scene.settle()
					_finish_sub(ch, sub, {"attempt": scene.state})))
	actions.merge({
		# The book as this attempt has it (what he found in this scene included).
		"book": func() -> void: g.scenes.push(BookScene.new(g, scene.state, func() -> void: g.scenes.pop())),
		"sound": func() -> void: g.update_settings(func(s: Settings) -> void: s.muted = not s.muted),
		"muted": func() -> bool: return g.settings.muted,
		"text_speed": func() -> void:
			g.update_settings(func(s: Settings) -> void: s.text_speed = Settings.next_text_speed(s.text_speed)),
		"text_speed_label": func() -> String: return g.settings.text_speed.to_upper(),
		"controls": func() -> void: g.scenes.push(ControlsScene.new(g, func() -> void: g.scenes.pop())),
		"menu": func() -> void:
			ask.call(QUIT_SCENE, func() -> void:
				_keep_time(scene)
				_back_to_title.call()),
	})
	var pause: StoryPauseScene = StoryPauseScene.new(game, actions)
	held["pause"] = weakref(pause)
	game.scenes.push(pause)


## An attempt that may be abandoned: the campaign keeps its play time (saved; not for replays).
func _keep_time(scene: StoryScene) -> void:
	if _replaying:
		return
	CampaignSave.keep_attempt_time(state, scene.state)
	CampaignSave.save_campaign(state)


func _open_book() -> void:
	var g: Game = game
	game.scenes.push(BookScene.new(game, state, func() -> void: g.scenes.pop()))


## Automation: give up on the running sub-level (counted as skipped) and move on.
func debug_skip_current() -> void:
	var s: StoryScene = active
	if s == null:
		return
	s.settle()
	_finish_sub(s.chapter, s.sub, {"attempt": s.state, "skipped": true})


## Automation: a fresh campaign.
func debug_reset() -> void:
	state = CampaignSave.reset_campaign()
	play_log.clear()


## Debug / automation: `?story=3.2` jumps straight into a sub-level (see the header for "UI" and an id no ported
## chapter has).
func debug_play(id: String) -> void:
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		var sub: CampaignTypes.SubLevelDef = null
		for s: CampaignTypes.SubLevelDef in ch.sub_levels:
			if s.id == id:
				sub = s
				break
		if sub == null:
			continue
		game.audio.set_track(ch.music)
		game.audio.start_music()
		start_sub(ch, sub)
		return
	if id == STORY_UI_ID:
		game.audio.set_track(StoryUiScene.CHAPTER.music)
		game.audio.start_music()
		start_sub(StoryUiScene.CHAPTER, StoryUiScene.SUB)
		return
	var ids: Array[String] = StoryFlow.story_ids()
	push_warning("[story] no sub-level '%s' in the ported chapters (%s): the story's menu" % [id,
		" ".join(ids) if not ids.is_empty() else "none"])
	open_menu()


## JS truthiness of a loaded value (a notice is a string or null).
static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is String:
		return v != ""
	if v is bool:
		return v
	if v is float or v is int:
		return v != 0 and not is_nan(float(v))
	return true

