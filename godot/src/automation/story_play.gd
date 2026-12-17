## New, no TS twin of its own (docs/godot-port/phases/07-story-engine.md, step G): the part of src/core/flow/storyFlow.ts
## (StoryFlow) that the debug URLs and the automation reach, `window.__sv.flow.story` (`?story=X.Y` and `?auto=1` in
## main.ts; scripts/playtest.mjs, story-smoke.mjs and godot/ts_trace.mjs: `debugReset`, `debugPlay`, `debugSkipCurrent`,
## `log`, `state`), standing for StoryFlow until phase 09 ports it: then main_game.gd hands Sv the flow's StoryFlow and
## this file goes. The full game's entry makes one at boot, as the TS's Flow makes its StoryFlow (main_game.gd), and the
## autoload Sv holds it (`Sv.story`).
##
## Ported from StoryFlow statement for statement where it is the same: the fields (`state` loaded when it is made,
## `autopilot`, `playAs`, `log`), the constructor (the story's music, the One-Dog Band's and the beat games' sounds added
## to the engine), `active`, `glitch`, `showSub` and `startSub`, `finishSub` (the autopilot's path whole: the playtest's
## log entry, markComplete, the save, on into the next unfinished sub-level at a glitch's midpoint, the ending logged at
## the end), `showEnding`, `keepTime`, `debugSkipCurrent`, `debugReset`, `debugPlay`. What StoryFlow shows between
## sub-levels and over them is phase 09's (the level's and the sub-level's cards, the "You've been supervillained" snap,
## the Professor's aside, the ending card, the story's pause menu, the story's menu): where StoryFlow shows one of those,
## this goes back to the DEBUG menu over the title in a debug build, to the title otherwise (`_leave`, under a glitch
## where StoryFlow glitches). So a scene played without the autopilot (DEBUG > PLAY SCENE, `--story=X.Y`) ends, at its
## end or at its MENU (Escape, Android Back), on the DEBUG menu; under the autopilot the sub-levels chain as the
## playtest's do. Not here: replays (the story's menu opens them, phase 09: `replaying` stays false) and the Green Zone
## walk's `done` (the walk played for the story, 1.0, without the autopilot: WalkFlow.play_with_briefing, as
## Flow.playGreenZone starts it; its end into 1.1 is the flow's in 09).
##
## Godot-only: `debug_play("UI")` plays DEBUG > STORY UI's development sub-level (automation/story_ui_scene.gd) as a
## sub-level, so the runners (the story smoke, the trace) have a scripted sub-level to prove themselves on even where no
## chapter is ported (Chapters.CHAPTERS was empty in 07; level 1 since 08); `story_ids()` never lists it. An id no
## ported chapter has is an error naming it (StoryFlow opens the story's menu, phase 09), then `_leave`. Phase 08:
## `debug_play("1.0")` starts the Green Zone walk (startSub's `greenZone` path), which DEBUG > PLAY SCENE lists
## (DebugMenuScene.scene_ids); `story_ids()` leaves it out, as the TS's `storyIds` does.
##
## (Names: `log` is `play_log` (GDScript's global `log`), `playAs` `play_as`, `debugPlay` `debug_play`, `debugReset`
## `debug_reset`, `debugSkipCurrent` `debug_skip_current`, the private `startSub`, `showSub`, `finishSub`, `showEnding`,
## `pause`, `keepTime`, `glitch` are `start_sub` (public: the smoke's STORY UI group starts the development sub-level
## with it), `_show_sub`, `_finish_sub`, `_show_ending`, `_pause`, `_keep_time`, `_glitch`. A PlaytestEntry is a
## Dictionary with the TS's keys in the TS's order (`id`, `time`, `metrics`, `meters`, then `skipped` and `forage`, or
## `greenZone`, or `ending`); numbers are floats. The scene's hooks are the inner class `StoryPlay.Hooks` (the TS's
## object literal of two arrow functions); `StoryPlay.PauseStandIn` (kind "StoryPauseStandIn") is pushed where StoryFlow
## pushes its StoryPauseScene, pausing the scene under it while MENU leaves.)
class_name StoryPlay
extends RefCounted

## The id of DEBUG > STORY UI's sub-level (StoryUiScene.SUB.id), which `debug_play` plays too (see the header).
const STORY_UI_ID: String = "UI"


## A story scene's hooks (startSub's object literal): its end commits the attempt and moves on (finishSub), its MENU
## opens the story's pause (phase 09: `_pause`).
class Hooks extends StoryHooks:
	var _play: StoryPlay
	var _chapter: CampaignTypes.ChapterDef
	var _sub: CampaignTypes.SubLevelDef

	func _init(p_play: StoryPlay, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef) -> void:
		_play = p_play
		_chapter = p_chapter
		_sub = p_sub

	func on_finished(scene: StoryScene) -> void:
		_play._finish_sub(_chapter, _sub, {"attempt": scene.state})

	func on_menu(_scene: StoryScene) -> void:
		_play._pause(_chapter, _sub)


## Where StoryFlow's pause pushes its menu (StoryPauseScene, phase 09, an overlay that pauses the scenes under it): an
## empty scene pausing the story scene under it until the glitch's midpoint leaves, so nothing the scene does after its
## MENU (its script's end committing the attempt, the autopilot or the player moving on) happens, as under the TS's
## pause.
class PauseStandIn extends SvScene:
	func _init() -> void:
		kind = "StoryPauseStandIn"
		pauses_below = true
		root = Node2D.new()


var game: Game
## The flow it stands beside (the TS's StoryFlow is made by Flow, with `backToTitle` and `playGreenZone`): its title,
## its walk, and the DEBUG menu over the title (Flow.open_debug).
var flow: WalkFlow
var state: Dictionary = CampaignSave.load_campaign()
## Automated playtest: when set, every sub-level is played by an Autopilot and they chain without cards.
var autopilot: Autopilot.PilotPolicy = null
## Who the player controls in the story scenes (`?as=sbrimbrulon|bagnaskiz`; Zampanò otherwise).
var play_as: String = "zampano"
## One entry per finished sub-level while the autopilot is on (the TS's `log`).
var play_log: Array[Dictionary] = []


func _init(p_game: Game, p_flow: WalkFlow) -> void:
	game = p_game
	flow = p_flow
	# The story's own music (levels 2 to 8): only a build with the story ships these files.
	game.audio.add_music(StoryMusic.STORY_MUSIC_FILES)
	# The One-Dog Band's sounds (the story's alone, like its music).
	game.audio.add_sounds(BandSounds.BAND_SOUNDS)
	# The beat games' accompaniment (4.1, 4.3): RhythmGame plays them, so they must be here first.
	game.audio.add_sounds(BeatSounds.BEAT_SOUNDS)


## The ids of the scripted sub-levels of the ported chapters (main.ts's `storyIds`: the 1.0 Green Zone walk is covered by
## the walk's own scenarios).
static func story_ids() -> Array[String]:
	var out: Array[String] = []
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for s: CampaignTypes.SubLevelDef in c.sub_levels:
			if s.green_zone == 0:
				out.append(s.id)
	return out


## The story scene on top of the stack, or null.
var active: StoryScene:
	get:
		var top: SvScene = game.scenes.top
		return top as StoryScene if top is StoryScene else null


func _glitch(mid: Callable) -> void:
	game.audio.play("glitch")
	game.transition.play(mid, 0.5, 0.6)


## Where StoryFlow shows one of phase 09's screens (a card, the snap, the Professor's aside, the ending card, the pause,
## the story's menu): the title, and the DEBUG menu over it in a debug build (Flow.open_debug).
func _leave() -> void:
	flow.to_title()
	if OS.is_debug_build() and flow is Flow:
		(flow as Flow).open_debug()


func _show_sub(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef) -> void:
	if autopilot != null:
		start_sub(ch, sub)
		return
	# Intro music while the player reads the cards (phase 09); the level's own music plays in the scene.
	game.audio.play_track("intro")
	_leave()


func start_sub(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef, restart: bool = false) -> void:
	if sub.green_zone != 0:
		# The Green Zone walk is played by the walk's own scenes; the autopilot does not play it.
		if autopilot != null:
			play_log.append({"id": sub.id, "time": 0.0, "metrics": null, "meters": (state["meters"] as Dictionary).duplicate(),
				"greenZone": true})
			_finish_sub(ch, sub, {"logged": true})
			return
		# Flow.playGreenZone (its `done`, into 1.1, comes with the flow's story in 09).
		flow.play_with_briefing(float(sub.green_zone))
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


## A sub-level is over: its attempt (if it was a story scene) becomes the campaign, it is marked complete and saved, and
## the story moves on (`opts`: "attempt" (the scene's state), "skipped", "logged"; a key left out is the TS's
## undefined). StoryFlow's replay path is not here (see the header).
func _finish_sub(ch: CampaignTypes.ChapterDef, sub: CampaignTypes.SubLevelDef, opts: Dictionary = {}) -> void:
	if opts.get("attempt") != null:
		state = opts["attempt"]
	if autopilot != null and not opts.get("logged", false):
		var s: StoryScene = active
		var b: Dictionary = state["belly"]
		var forage: Dictionary = {"treats": b["treats"], "poops": b["poops"], "shooed": b["shooed"],
			"kit": float(((state["kit"] as Dictionary)["found"] as Array).size())}
		play_log.append({"id": sub.id, "time": s.time if s != null else 0.0,
			"metrics": s.metrics.duplicate(true) if s != null else null, "meters": (state["meters"] as Dictionary).duplicate(),
			"skipped": opts.get("skipped", false), "forage": forage})
	CampaignRules.mark_complete(state, sub.id)
	CampaignSave.save_campaign(state)
	# On to the next unfinished scene: a migrated save's finished scenes are not played again.
	var next: Variant = Progression.next_unfinished(state, Chapters.CHAPTERS, sub.id)
	if next != null and (next as Dictionary)["chapter"] == ch:
		var next_sub: CampaignTypes.SubLevelDef = (next as Dictionary)["sub"]
		_glitch(func() -> void: _show_sub(ch, next_sub))
		return
	var go_on: Callable = func() -> void:
		if next != null:
			_show_sub((next as Dictionary)["chapter"], (next as Dictionary)["sub"])
		else:
			_show_ending()
	if autopilot != null:
		_glitch(go_on)
		return
	# End of the level: "You've been supervillained" snaps in, then the Professor's aside (phase 09).
	game.audio.play_track("intro")
	_glitch(_leave)


func _show_ending() -> void:
	game.audio.play_track("intro")
	var e: String = CampaignRules.ending(state)
	if autopilot != null:
		play_log.append({"id": "ending", "time": 0.0, "metrics": null, "meters": (state["meters"] as Dictionary).duplicate(),
			"ending": e})
	# The ending's card, then the story's menu (phase 09).
	_leave()


## The story's pause menu (phase 09: RESUME, RESTART SCENE, SKIP SCENE, the Book, QUIT TO TITLE...): until then MENU
## leaves the scene as QUIT TO TITLE does (the time played kept), under a glitch. StoryFlow's first statements as they
## are (the controls suspended, the click, the music ducked: the title's music lifts it, the time kept), then where it
## pushes the pause, the stand-in that pauses the scene (PauseStandIn: so a second MENU finds no story scene on top).
func _pause(_ch: CampaignTypes.ChapterDef, _sub: CampaignTypes.SubLevelDef) -> void:
	var scene: StoryScene = active
	if scene == null:
		return
	scene.suspend_controls()
	game.audio.play("click")
	game.audio.set_duck(0.4)
	# The time played so far is saved now; the scene's other changes are dropped (QUIT TO TITLE).
	_keep_time(scene)
	game.scenes.push(PauseStandIn.new())
	_glitch(_leave)


## An attempt that may be abandoned: the campaign keeps its play time (saved; not for replays).
func _keep_time(scene: StoryScene) -> void:
	CampaignSave.keep_attempt_time(state, scene.state)
	CampaignSave.save_campaign(state)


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


## Debug / automation: `?story=3.2` jumps straight into a sub-level (see the header for "UI" and an unknown id).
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
	# StoryFlow opens the story's menu (phase 09).
	var ids: Array[String] = StoryPlay.story_ids()
	push_error("[story] no sub-level '%s' in the ported chapters (%s)" % [id,
		" ".join(ids) if not ids.is_empty() else "none ported yet"])
	_leave()
