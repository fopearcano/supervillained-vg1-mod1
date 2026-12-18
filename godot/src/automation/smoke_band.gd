## New, no TS twin: the smoke's band and kit groups (phase 10), the Godot side of scripts/story-smoke.mjs's
## `bandChecks` and `kitChecks`: called by Smoke's group_band and group_kit (automation/smoke.gd), with the runner's
## helpers.
##
## Played as the TS plays them, check for check, same wording (prefixed "band: " and "kit: " as the TS prints them): the
## TS's `localStorage` is the run's own storage (`Runner._clear_dir(Storage.dir)` its `clear()`, CampaignSave.KEY its
## 'supervillained:story'), `__sv.flow.story` the flow's StoryFlow (`r.story()`), `__sv.step(n)` `r.sv_step(n)`, a key
## pressed `r.key(code, 0)` (its actions through the smoke's own KeyboardDevice), its `wait(ms)` the steps they stand
## for (`r.wait_ms`), a finger's tap the touch events SvInput.handle_event takes (`r._touch_tap`, window px of a logical
## position, as the TS's `tap` maps it through the canvas's rectangle), the page turned sideways a window override
## (`Game.window_override` and `game.resize()`), the document hidden and shown again the app's
## NOTIFICATION_APPLICATION_PAUSED and _RESUMED sent down the Game (its `visibility_changed`, and the AudioEngine's
## `_visibility`: its `hidden_changed`, to which the band's LoopPlayer listens). Each group starts from a fresh page
## (`_fresh_page`: nothing saved, the default settings, the title) and ends on the title with nothing saved
## (`_leave`), as the phase 09 groups do.
##
## Levels 1 to 6 are ported (4.1's trumpeter is played as the TS plays it since phase 11, 5.5's chalk stub since phase
## 12): where a TS check plays a later level, a level 2-3 scene that plays the same code path stands for it (written
## beside the check, with the TS check it stands for); a check with no such stand-in is left out with the phase that
## brings it back (13: level 7; 14: level 8).
class_name SmokeBand
extends RefCounted

var r: Smoke


func _init(p_runner: Smoke) -> void:
	r = p_runner


# --- the band (story-smoke.mjs `bandChecks`) ------------------------------------------------------------------------

## The six instruments (the TS's ALL: systems/campaign/band.gd's BAND_IDS).
const ALL: Array[String] = ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "campaign-pot", "mail-rings"]

## The stand-in for the TS's instrument cases of level 7 (7.3's cook's pot, 7.7's mail rings: phase 13): 3.1's
## squeaking pulley on the tip of the last pier (BandSteps.band_spot, 'squeak-pulley'), played in its walk LOOK AT THE
## SHIPS as the TS's are in theirs (a thing on the stage with its note, as the pot; played by the action, KeyJ, its
## sound 'bandPulley'). (Its scene also carries the finale's page, the TS's 8.2: phase 14.)
const STAND_IN: String = "3.1"
const SHIPS: String = "LOOK AT THE SHIPS"
const PULLEY: String = "squeak-pulley"
const PULLEY_SOUND: String = "bandPulley"
## The TS's case of 5.5 (`{ sub: '5.5', walk: /CHALK STUB/, id: 'last-chalk', sound: 'bandChalk' }`): the last stub
## of chalk by the account board in the winter camp (ch5.gd), played by the action (KeyJ).
const CHALK_SUB: String = "5.5"
const CHALK_STUB: String = "CHALK STUB"
const CHALK: String = "last-chalk"
const CHALK_SOUND: String = "bandChalk"
## The TS's case of 4.1 (`{ sub: '4.1', walk: /THE STERN/, id: 'silver-trumpet', sound: 'bandTrumpet', actor:
## 'trumpeter', also: 'bark' }`): the trumpeter on the deck, his silver trumpet answering a bark (KeyB).
const TRUMPET_SUB: String = "4.1"
const STERN: String = "THE STERN"
const TRUMPET: String = "silver-trumpet"
const TRUMPET_SOUND: String = "bandTrumpet"
const TRUMPETER: String = "trumpeter"


## story-smoke.mjs's wrapped `audio.play` (`window.__played`, `window.__voices`): every sound asked for, and how many
## voices really started (none when muted). A Godot method cannot be wrapped: an engine of this class stands in for the
## game's while the group plays (Smoke._stand_in; Smoke._audio_back puts the game's back), made unlocked as group_sounds
## makes one (the runners lock theirs, AudioEngine.locked, where the TS page's engine unlocks at the first key the smoke
## presses: locked, nothing would sound and the band's loop would keep the frame's time instead of the audio clock).
class BandLog extends AudioEngine:
	var played: Array[String] = []
	var voices: int = 0

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		var v: Voice = super.play(sound_name, opts)
		if v != null:
			voices += 1
		return v


## The engine standing in while the band group plays.
var _log: BandLog = null


func _check(ok: bool, what: String, group: String = "band") -> bool:
	return r.check(ok, "%s: %s" % [group, what])


## story-smoke.mjs's `bandChecks`. Each instrument: 5.5's chalk stub is the TS's case (since phase 12): the walk, the
## stub with its note, a press far from it finds nothing, beside it it plays and is found, its note gone, the goal goes
## on. The TS's cases of level 7 (7.3, 7.7 twice: phase 13) are, here, 3.1's squeaking pulley (STAND_IN), pressed with
## KeyJ as the TS's cases press theirs, the same checks (3.1's walk has three ships to look at where the TS's have a
## goal to reach); the scene finished saves it (the pulley alone). 4.1's case is the TS's (since phase 11): the walk to
## the stern, the trumpeter, a bark far from him finds nothing, beside him the trumpet and the bark are heard and it is
## found, the goal goes on; then a bark 1.9 tiles away, with the bell lowered, gets the BAH. Then 5.5 played and the
## walk left at once, the close-up still shows (the TS's, since phase 12); (the TS's 7.3, phase 13: 3.1's pulley) walked
## past without a press, nothing found. The finale's page (the TS's 8.2, once the radiator is knocked) is opened on 3.1
## started with all six found and the radiator struck, from the story pause's WONDERS BOOK and BAND > as the TS opens
## it: PLAY shows, the band plays with the radiator keeping time, a part tapped drops out on the beat and comes back,
## Enter does the same, STOP, Escape closes the Book and stops the loop, one loop at a time, to the background stops it,
## SOUND OFF the pads move and nothing sounds, < BACK stops it with no burst coming back, a resize keeps the page. Left
## out: 7.7's two routes (phase 13: the flags' comradeship), 8.2's radiator knocked three times and its save with the
## drummer (phase 14).
func band() -> bool:
	var errors_before: int = Runner._counter.errors.size()
	var f: Flow = r.flow() as Flow
	var s: StoryFlow = r.story()
	if not _check(f != null and s != null, "the full game's flow and story"):
		return false
	r._fresh_page(f)
	r._settle()
	# Every sound asked for, and how many really started (none when muted): this group's engine (BandLog), with the
	# story's music and sounds added as StoryFlow adds them to the game's.
	var was_locked: bool = AudioEngine.locked
	AudioEngine.locked = false
	_log = BandLog.new(r.game.settings)
	AudioEngine.locked = was_locked
	_log.add_music(StoryMusic.STORY_MUSIC_FILES)
	_log.add_sounds(BandSounds.BAND_SOUNDS)
	_log.add_sounds(BeatSounds.BEAT_SOUNDS)
	r._stand_in(_log)
	_check(r.game.audio == _log and _log.is_ready(), "an unlocked engine counts the sounds (the TS's wrapped audio.play)")

	# Each instrument: a press far from it finds nothing, beside it plays and finds it, the goal goes on. (The TS's
	# cases: 5.5 CHALK STUB, 7.3 COOK'S POT, 4.1 THE STERN (the trumpeter, KeyB and its bark), 7.7 ALEAUME'S SLEEVE with
	# and without comradeship. 5.5 and 4.1 as the TS plays them; 7.3 and 7.7 (phase 13): 3.1's pulley stands for them,
	# pressed as the TS presses them: KeyJ (the pot's and the rings' key: bandSpot's 'scene' mode).)
	_thing_case(CHALK_SUB, CHALK_STUB, CHALK, CHALK_SOUND)
	_instrument_case("KeyJ", STAND_IN, true)
	_trumpet_case()

	# 4.1: the bark is heard as far as the bell is lowered (the hint asks for it there), not only up close.
	_start(TRUMPET_SUB, [], false)
	if _to_walk(STERN) != "":
		_wait_arrived(TRUMPETER)
		var tr: Dictionary = _spot_actor(TRUMPETER)
		# (The TS reads the trumpeter without a check: none, and its `tr.x` throws, a page error. Here a missing
		# trumpeter fails the check below.)
		if not tr.is_empty():
			_place(float(tr["x"]) + 1.6, float(tr["y"]) + 1)
		r.wait_ms(300)
		var lowered: Variant = _trumpet_lowered()
		_played()
		r.key("KeyB", 0)
		r.wait_ms(900)
		var q: Array[String] = _played()
		_check(not tr.is_empty() and lowered == true and q.has(TRUMPET_SOUND) and _found(_band_now(), TRUMPET),
			"4.1: a bark 1.9 tiles away, with the bell lowered, gets the BAH (%s)" % ",".join(q))
	else:
		_check(false, "4.1: the walk to the stern")

	# 5.5: played, then the walk left at once: the close-up still shows (it waits on the scene's clock).
	_start(CHALK_SUB, [], false)
	if _to_walk(CHALK_STUB) != "":
		var stub: Dictionary = _spot()
		# (The TS reads the stub without a check: none, and its `stub.x` throws, a page error. Here a missing stub
		# fails the check below.)
		_place(float(stub.get("x", NAN)) + 0.9, float(stub.get("y", NAN)) + 0.5)
		r.wait_ms(200)
		r.key("KeyJ", 0)
		r.wait_ms(100)
		# (`toGoal`: no walk with a goal there throws in the TS, a page error; here it fails the check below.)
		var sent: bool = _to_walk_goal()
		var shown: bool = false
		var k: int = 0
		while k < 30 and not shown:
			r.wait_ms(100)
			shown = r.top() is StoryScene and (r.top() as StoryScene).showcase.visible
			k += 1
		var left: String = _objective()
		_check(not stub.is_empty() and sent and shown and not left.contains(CHALK_STUB),
			"5.5: played and the walk left at once, the close-up still shows (%s)" % left)
	else:
		_check(false, "5.5: the walk to the chalk stub")

	# Walking past without a press finds nothing. (The TS's 7.3 and its cook's pot: phase 13; 3.1's pulley here.)
	_start(STAND_IN, [], false)
	# (The TS reads the walk's thing without a check: no walk, no thing, and its `pot.x` throws: a page error. Here the
	# walk and its thing are part of the check.)
	var reached: bool = _to_walk(SHIPS) != ""
	var walk: Step = _current()
	var pot: Dictionary = _spot()
	_place(float(pot.get("x", NAN)) + 0.9, float(pot.get("y", NAN)) + 0.5)
	r.wait_ms(900)
	_to_goal(walk)
	r.wait_ms(700)
	var after_past: Dictionary = _band_now()
	_check(reached and not pot.is_empty() and not after_past.is_empty() and not _found(after_past, PULLEY),
		"%s: walked past without a press, nothing found" % STAND_IN)

	# 8.2: every instrument found, the radiator knocked: the drummer, and the finale. (TS: "8.2: the walk around the
	# study", "8.2: the radiator stands with its note", "8.2: knocked, it knocks back three times and is the drummer":
	# phase 14, level 8.) The finale's page on a ported scene instead: 3.1, its saved band all six found and the radiator
	# struck, the page opened from its walk's pause.
	_start(STAND_IN, ALL, true)
	_check(_to_walk(SHIPS) != "", "%s, the band whole: the walk (the TS's 8.2: the walk around the study)" % STAND_IN)
	r.wait_ms(300)
	_check(_band_page(), "%s: the band's page from the pause menu" % STAND_IN)
	var page: BandPage = _page()
	_check(page != null and page._play.visible, "the finale: PLAY shows")
	_played()
	_tap_band("play")
	r.wait_ms(2400)
	var l: Dictionary = _loop()
	var p: Array[String] = _band_notes(_played())
	_check(l.get("playing", false) and l.get("current", false) and p.has("bandRadiator") and _unique(p).size() >= 4,
		"PLAY: the band plays, the radiator keeping time (%s)" % ",".join(_unique(p)))
	_tap_band(0)
	r.wait_ms(900)
	var out: bool = not _loop().get("bucketOn", true)
	_tap_band(0)
	r.wait_ms(900)
	_check(out and _loop().get("bucketOn", false) and _on_band(),
		"a part tapped drops out on the beat and comes back; the page does not turn")
	r.key("Enter", 0)  # the bucket has the focus: back out (keys work as taps)
	r.wait_ms(900)
	_check(not _loop().is_empty() and not _loop()["bucketOn"], "Enter on the focused part does the same")
	_tap_band("play")
	r.wait_ms(150)
	_played()
	r.wait_ms(800)
	_check(not _loop().is_empty() and not _loop()["playing"] and _band_notes(_played()).is_empty(),
		"STOP: nothing more is heard")
	_tap_band("play")
	r.wait_ms(600)
	# (`window.__bandPage`: its player, kept here: the Book's page goes with its scene, its player stays readable.)
	var first: BandPage = _page()
	var first_player: LoopPlayer = first._player if first != null else null
	r.key("Escape", 0)
	r.wait_ms(400)
	_played()
	r.wait_ms(1000)
	var closed: bool = first_player == null or first_player.playing
	_check(r.top_kind() == "StoryPauseScene" and not closed and _band_notes(_played()).is_empty(),
		"Escape closes the Book and stops the loop")
	r.key("Escape", 0)
	r.wait_ms(400)
	_band_page()
	_tap_band("play")
	r.wait_ms(400)
	l = _loop()
	_check(l.get("playing", false) and l.get("current", false) and first_player != null and not first_player.playing,
		"reopened: one loop at a time")
	# The page hidden (the app to the background), then shown again.
	_background(true)
	r.wait_ms(300)
	var bg: bool = _loop().get("playing", true)
	_background(false)
	r.wait_ms(400)
	_check(not bg and not _loop().is_empty() and not _loop()["playing"], "to the background: it stops, and stays stopped")
	r.game.update_settings(func(st: Settings) -> void: st.muted = true)
	_log.voices = 0
	_tap_band("play")
	var moved: bool = false
	var m: int = 0
	while m < 25 and not moved:
		r.wait_ms(100)
		moved = _pads_moved()
		m += 1
	_check(moved and _log.voices == 0, "SOUND OFF: the pads move, nothing sounds")
	_tap_band("play")
	r.game.update_settings(func(st: Settings) -> void: st.muted = false)
	# < BACK while it plays: it stops; coming back a while later plays no burst of missed notes.
	_tap_band("play")
	r.wait_ms(500)
	page = _page()
	if page != null:
		_tap(page.prev_button.pos_x + page.prev_button.w / 2, page.prev_button.pos_y + page.prev_button.h / 2)
	r.wait_ms(300)
	page = _page()
	var away_on_band: bool = _on_band()
	var away_playing: bool = page == null or page._player.playing
	r.wait_ms(1500)
	_played()
	var book: BookScene = r.top() as BookScene if r.top() is BookScene else null
	if book != null:
		_tap(book.band_tab.pos_x + book.band_tab.w / 2, book.band_tab.pos_y + book.band_tab.h / 2)
	r.wait_ms(500)
	var back: Array[String] = _band_notes(_played())
	_check(not away_on_band and not away_playing and _on_band() and not _loop().is_empty() and not _loop()["playing"]
		and back.is_empty(), "< BACK stops the loop; back on the page, no burst (%d notes)" % back.size())
	# A resize (the phone turned) on the band's page keeps it there.
	var was_window: Vector2i = Game.window_override
	var size: Vector2i = Game.window_size()
	Game.window_override = Vector2i(size.y, size.x)
	r.game.resize()
	r.wait_ms(700)
	var turned: bool = _on_band()
	Game.window_override = was_window
	r.game.resize()
	r.wait_ms(700)
	_check(turned and _on_band(), "a resize on the band's page keeps it there, both ways")
	r.key("Escape", 0)
	r.wait_ms(300)
	r.key("Escape", 0)
	r.wait_ms(300)
	# (TS: "8.2 finished: saved with the drummer": phase 14. Its path, the attempt's band saved when the scene ends, is
	# checked on 3.1's pulley above: "3.1 finished: saved with the pulley".)

	var logged: PackedStringArray = PackedStringArray(Runner._counter.errors.slice(errors_before))
	_check(logged.is_empty(), "no page errors (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	# The game's engine back, a fresh campaign and page (the TS's `audio.play` put back and `localStorage.clear()`).
	_log = null
	r._leave(f, s)
	return true


## The TS's instrument case of a thing on the stage (no actor: `c.actor` undefined; its key KeyJ, as the TS's for any
## sound but the trumpet's), as the TS plays it: a fresh campaign with no instrument found and the sub-level `sub`, its
## walk whose objective holds `walk_text`; the thing with its note; a press four tiles from it finds nothing; beside it
## (0.9, 0.5 off) its sound is heard and `id` is found, its note gone; set at the walk's goal (`toGoal`), the goal goes
## on. The case's name is the sub-level's (the TS's `name`, no route).
func _thing_case(sub: String, walk_text: String, id: String, sound: String) -> void:
	var case_name: String = sub
	_start(sub, [], false)
	var o: String = _to_walk(walk_text)
	_check(o != "", "%s: the walk \"%s\"" % [case_name, o if o != "" else "null"])
	if o == "":
		return
	r.wait_ms(300)
	var at: Dictionary = _spot()
	_check(not at.is_empty() and at["cue"] == true, "%s: it stands on the stage with its note" % case_name)
	if at.is_empty():
		# (The TS's `at.x` throws there: a page error that ends the run. Here the case ends on the failed check.)
		return
	_place(float(at["x"]) + 4, float(at["y"]))
	r.key("KeyJ", 0)
	r.wait_ms(500)
	var far: Dictionary = _band_now()
	_check(not far.is_empty() and not _found(far, id), "%s: a press far from it finds nothing" % case_name)
	_place(float(at["x"]) + 0.9, float(at["y"]) + 0.5)
	r.wait_ms(200)
	_played()
	r.key("KeyJ", 0)
	r.wait_ms(900)
	var p: Array[String] = _played()
	_check(_found(_band_now(), id) and p.has(sound), "%s: beside it, %s played and found (%s)" % [case_name, id, ",".join(p)])
	var now: Dictionary = _spot()
	_check(not now.is_empty() and now["cue"] == false, "%s: its note is gone" % case_name)
	# (The TS's `toGoal` reads `c.goal.x` of the running step: no walk with a goal there throws, a page error that ends
	# the run. Here that fails a check of its own and the case ends, as the TS's run did.)
	if not _to_walk_goal():
		_check(false, "%s: no walk with a goal to set him at (%s; the TS's `toGoal` throws there: a page error)" % [
			case_name, _objective()])
		return
	r.wait_ms(700)
	var after: String = _objective()
	_check(not after.contains(walk_text), "%s: the goal goes on (%s)" % [case_name, after])


## The TS's instrument case, on 3.1's pulley: the walk, its thing with its note, a press far from it (nothing), beside
## it (played and found, its note gone), the walk going on to its end; then, with `save` (Godot-only, the TS's 8.2
## save stands on it), the scene skipped to its end saves the pulley with the campaign. `press`: the key the TS's case
## presses (`c.sound === 'bandTrumpet' ? 'KeyB' : 'KeyJ'`); `case_name` the TS's `name`.
func _instrument_case(press: String, case_name: String, save: bool) -> void:
	_start(STAND_IN, [], false)
	var o: String = _to_walk(SHIPS)
	_check(o != "", "%s: the walk \"%s\"" % [case_name, o if o != "" else "null"])
	if o == "":
		return
	var walk: Step = _current()
	r.wait_ms(300)
	var at: Dictionary = _spot()
	_check(not at.is_empty() and at["cue"] == true, "%s: it stands on the stage with its note" % case_name)
	if at.is_empty():
		return
	_place(float(at["x"]) + 4, float(at["y"]))
	r.key(press, 0)
	r.wait_ms(500)
	var far: Dictionary = _band_now()
	_check(not far.is_empty() and not _found(far, PULLEY), "%s: a press far from it finds nothing" % case_name)
	_place(float(at["x"]) + 0.9, float(at["y"]) + 0.5)
	r.wait_ms(200)
	_played()
	r.key(press, 0)
	r.wait_ms(900)
	var p: Array[String] = _played()
	_check(_found(_band_now(), PULLEY) and p.has(PULLEY_SOUND), "%s: beside it, %s played and found (%s)" % [case_name, PULLEY,
		",".join(p)])
	var now: Dictionary = _spot()
	_check(not now.is_empty() and now["cue"] == false, "%s: its note is gone" % case_name)
	_to_goal(walk)
	r.wait_ms(700)
	var after: String = _objective()
	# (The TS's walk ends when he stands at its goal; this one when its ships are looked at, a card cutting in after
	# each: the walk itself must be over, not under a card whose kind the TS's test of the objective would also pass.)
	_check(_walk_gone(walk) and not after.contains(SHIPS), "%s: the goal goes on (%s)" % [case_name, after])
	if not save:
		return
	# The scene played to its end (skips, as the TS's 8.2 is): its attempt saved, the pulley with it.
	var k: int = 0
	while k < 300:
		var on: StoryScene = r.story_on_top(STAND_IN)
		if on == null or bool(on.debug_state()["finished"]):
			break
		on.debug_skip()
		r.wait_ms(50)
		k += 1
	r.wait_ms(1500)
	var saved: Dictionary = r._saved()
	var saved_band: Variant = saved.get("band")
	# (As exact as the TS's `radiator === true && found.length === 6`: the pulley alone, no drummer.)
	var saved_found: Variant = (saved_band as Dictionary).get("found") if saved_band is Dictionary else null
	_check(saved_found is Array and (saved_found as Array).size() == 1 and _found(saved_band, PULLEY)
		and (saved_band as Dictionary).get("radiator") == false,
		"%s finished: saved with the pulley (the TS's 8.2 saved with the drummer: phase 14) (%s)" % [case_name,
		JsJson.stringify(saved_band)])


## The TS's instrument case of 4.1 (TRUMPET_SUB, as the TS plays it): the walk to the stern; the trumpeter (an actor:
## the TS waits up to 40 x 150 ms for him to arrive, then 300 ms; an actor has no note to check); a bark (KeyB) four
## tiles from him finds nothing; beside him (0.9, 0.5 off) the trumpet ('bandTrumpet') and the bark ('bark') are heard
## and the silver trumpet is found; set at the walk's goal (`toGoal`), the goal goes on.
func _trumpet_case() -> void:
	var case_name: String = TRUMPET_SUB
	_start(TRUMPET_SUB, [], false)
	var o: String = _to_walk(STERN)
	_check(o != "", "%s: the walk \"%s\"" % [case_name, o if o != "" else "null"])
	if o == "":
		return
	_wait_arrived(TRUMPETER)
	r.wait_ms(300)
	var at: Dictionary = _spot_actor(TRUMPETER)
	if at.is_empty():
		_check(false, "%s: no trumpeter on the deck (the TS's `at.x` throws there: a page error)" % case_name)
		return
	_place(float(at["x"]) + 4, float(at["y"]))
	r.key("KeyB", 0)
	r.wait_ms(500)
	var far: Dictionary = _band_now()
	_check(not far.is_empty() and not _found(far, TRUMPET), "%s: a press far from it finds nothing" % case_name)
	_place(float(at["x"]) + 0.9, float(at["y"]) + 0.5)
	r.wait_ms(200)
	_played()
	r.key("KeyB", 0)
	r.wait_ms(900)
	var p: Array[String] = _played()
	_check(_found(_band_now(), TRUMPET) and p.has(TRUMPET_SOUND) and p.has("bark"),
		"%s: beside it, %s played and found (%s)" % [case_name, TRUMPET, ",".join(p)])
	# (The TS's `toGoal` reads `c.goal.x` of the running step: no walk with a goal there throws, a page error that ends
	# the run. Here that fails a check of its own and the case ends, as the TS's run did.)
	if not _to_walk_goal():
		_check(false, "%s: no walk with a goal to set him at (%s; the TS's `toGoal` throws there: a page error)" % [
			case_name, _objective()])
		return
	r.wait_ms(700)
	var after: String = _objective()
	_check(not after.contains(STERN), "%s: the goal goes on (%s)" % [case_name, after])


## The TS's wait for an actor of the scene on top to arrive (`for (k < 40 && !actor(n).arrived) wait(150)`): 40 looks
## at most, 150 ms apart (an idle actor never arrives: the whole 6 s, as in the TS).
func _wait_arrived(actor_name: String) -> void:
	var k: int = 0
	while k < 40 and not _arrived(actor_name):
		r.wait_ms(150)
		k += 1


func _arrived(actor_name: String) -> bool:
	var t: SvScene = r.top()
	var a: Actor = (t as StoryScene).actor(actor_name) if t is StoryScene else null
	return a != null and a.arrived


## story-smoke.mjs `spot(actor)`: the actor's place, {x, y} ({} when no story scene is on top or no such actor; an actor
## has no `cue`, the TS's undefined).
func _spot_actor(actor_name: String) -> Dictionary:
	var t: SvScene = r.top()
	var a: Actor = (t as StoryScene).actor(actor_name) if t is StoryScene else null
	return {"x": a.gx, "y": a.gy} if a != null else {}


## `world.entities.find((x) => x.kind === 'trumpet')?.lowered`: the trumpet's bell lowered (null when there is none).
func _trumpet_lowered() -> Variant:
	var t: SvScene = r.top()
	var w: World = (t as StoryScene).world if t is StoryScene else null
	if w == null:
		return null
	for e: Entity in w.entities:
		if e.get("kind") == "trumpet":
			return e.get("lowered")
	return null


## story-smoke.mjs `toGoal` for a walk with a goal: Zampano set at the running walk's goal (`c.goal`; the TS's
## `t.current?.inner ?? t.current`, a ResumeStep never wrapping another); the walk ends at its next frame, as in play.
## False, and nobody moved, when the running step is no walk with a goal (the TS's `c.goal.x` throws there).
func _to_walk_goal() -> bool:
	var c: Step = _current()
	var goal: Variant = c.get("_goal") if c != null and c.kind == "WalkStep" else null
	if not goal is SvProjection.Vec2:
		return false
	_place((goal as SvProjection.Vec2).x, (goal as SvProjection.Vec2).y)
	return true


## story-smoke.mjs `start`: a fresh campaign with this band (the TS's `flags`, 7.7's routes, wait for phase 13), saved,
## then the sub-level, until its scene is on top (at most 80 x 100 ms).
func _start(sub: String, found: Array[String], radiator: bool) -> void:
	Runner._clear_dir(Storage.dir)
	var s: StoryFlow = r.story()
	s.debug_reset()
	var list: Array = []
	for id: String in found:
		list.append(id)
	s.state["band"] = {"found": list, "radiator": radiator}
	Storage.set_value(CampaignSave.KEY, s.state)
	s.debug_play(sub)
	var k: int = 0
	while k < 80 and r.story_on_top(sub) == null:
		r.wait_ms(100)
		k += 1


## A step with its ResumeStep unwrapped (null stays null).
static func _unwrap(c: Step) -> Step:
	while c != null and c.kind == "ResumeStep":
		c = (c as Step.ResumeStep).inner
	return c


## The story scene's running step, unwrapped (null when no story scene is on top).
func _current() -> Step:
	var t: SvScene = r.top()
	return SmokeBand._unwrap((t as StoryScene).current) if t is StoryScene else null


## A walk's objective (`c.def.objective`), "" for another step.
static func _walk_objective(c: Step) -> String:
	var def: Variant = c.get("_def") if c != null and c.kind == "WalkStep" else null
	var o: Variant = (def as Dictionary).get("objective") if def is Dictionary else null
	return str(o) if o != null else ""


## story-smoke.mjs `toWalk`: skips to the walk whose objective holds `text`; a walk skipped on the way ends where its
## goal is, as in play. The objective, or "" (the TS's null) when the scene ended or none came in 300 skips.
func _to_walk(text: String) -> String:
	for k: int in 300:
		# Looked at and skipped in one go: the scene cannot move on to the wanted walk in between.
		var t: SvScene = r.top()
		if not t is StoryScene:
			return ""
		var sc: StoryScene = t
		if bool(sc.debug_state()["finished"]):
			return ""
		var c: Step = SmokeBand._unwrap(sc.current)
		var objective: String = SmokeBand._walk_objective(c)
		if objective != "" and objective.contains(text):
			return objective
		var goal: Variant = c.get("_goal") if c != null else null
		if goal is SvProjection.Vec2 and sc.world != null:
			sc.world.player.set_grid_position((goal as SvProjection.Vec2).x, (goal as SvProjection.Vec2).y)
		sc.debug_skip()
		r.wait_ms(60)
	return ""


## story-smoke.mjs `objective`: the running walk's objective, else the running step's kind, else the top scene's.
func _objective() -> String:
	var t: SvScene = r.top()
	if not t is StoryScene:
		return r.top_kind()
	var sc: StoryScene = t
	var c: Step = SmokeBand._unwrap(sc.current)
	var def: Variant = c.get("_def") if c != null and c.kind == "WalkStep" else null
	if def is Dictionary and (def as Dictionary).get("objective") != null:
		return str((def as Dictionary)["objective"])
	var st: Variant = sc.debug_state()["step"]
	return str(st) if st != null else sc.kind


## story-smoke.mjs `spot()`: the thing on the stage (a BandThing, not Zara's board): {x, y, cue}, {} when none.
func _spot() -> Dictionary:
	var t: SvScene = r.top()
	var w: World = (t as StoryScene).world if t is StoryScene else null
	if w == null:
		return {}
	for e: Entity in w.entities:
		if e is BandThing and (e as BandThing).kind != "board":
			return {"x": e.gx, "y": e.gy, "cue": (e as BandThing).cue}
	return {}


## story-smoke.mjs `place`: Zampano set at (x, y) (`world.player.setPosition`).
func _place(x: float, y: float) -> void:
	var t: SvScene = r.top()
	if t is StoryScene and (t as StoryScene).world != null:
		(t as StoryScene).world.player.set_grid_position(x, y)


## story-smoke.mjs `toGoal`, for 3.1's walk, which has no goal to reach: its three ships looked at as a player looks at
## them (he stands at each in turn, its card shown in between and read on: a marvel's card of more than
## STORY.CARD_READ.TAP_ABOVE seconds of reading waits for a tap, cardTiming, so Enter once its guard of 0.4 s is past,
## as `tapped` reads it: a press before that is consumed and lost), which ends the walk as reaching the goal ends the
## TS's; then until the walk is over (neither running nor waiting under a card). `walk`: the walk itself (unwrapped).
func _to_goal(walk: Step) -> void:
	if walk == null or walk.kind != "WalkStep":
		return
	var k: int = 0
	while k < 300:
		var t: SvScene = r.top()
		if not t is StoryScene or SmokeBand._walk_over(t as StoryScene, walk):
			return
		var pickups: Array = walk.get("_pickups")
		var cur: Step = SmokeBand._unwrap((t as StoryScene).current)
		if cur == walk and not pickups.is_empty():
			var e: Entity = pickups[0]
			_place(e.gx, e.gy)
		elif cur != null and cur.kind == "CardStep" and float(cur.get("_t")) > CARD_GUARD:
			r.key("Enter", 0)
		r.wait_ms(100)
		k += 1


## A card's guard (story/steps/dialogue.gd, DialogueSteps.tapped(ctx, 0.4, t): no press counts before), and a little
## (the autopilot's 0.45, CardStep.pilot).
const CARD_GUARD: float = 0.45


## The walk is no longer running nor queued to resume (the steps that cut in run before its ResumeStep).
static func _walk_over(sc: StoryScene, walk: Step) -> bool:
	var steps: Array[Step] = []
	if sc.current != null:
		steps.append(sc.current)
	steps.append_array(sc._runner.queue)
	for st: Step in steps:
		if SmokeBand._unwrap(st) == walk:
			return false
	return true


## The walk `walk` (unwrapped) is over in the story scene on top (no story scene on top: the scene is gone, and the
## walk with it); a null walk never was.
func _walk_gone(walk: Step) -> bool:
	if walk == null:
		return false
	var t: SvScene = r.top()
	return not t is StoryScene or SmokeBand._walk_over(t as StoryScene, walk)


## `__sv.top().debugState().band`, {} when no story scene is on top (the TS would throw there).
func _band_now() -> Dictionary:
	var t: SvScene = r.top()
	return (t as StoryScene).debug_state()["band"] if t is StoryScene else {}


static func _found(b: Dictionary, id: String) -> bool:
	var found: Variant = b.get("found")
	return found is Array and (found as Array).has(id)


## story-smoke.mjs `played()`: the sounds asked for since the last call (`__played.splice(0)`).
func _played() -> Array[String]:
	var out: Array[String] = []
	if _log == null:
		return out
	out.assign(_log.played)
	_log.played.clear()
	return out


## The band's notes among them (`/^band/`).
static func _band_notes(names: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for n: String in names:
		if n.begins_with("band"):
			out.append(n)
	return out


## `[...new Set(names)]`: each name once, in the order first asked for.
static func _unique(names: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for n: String in names:
		if not out.has(n):
			out.append(n)
	return out


## The Book's band page while the Book is on top (`__sv.top().band`), null otherwise.
func _page() -> BandPage:
	var t: SvScene = r.top()
	return (t as BookScene).band if t is BookScene else null


## `__sv.top().onBand === true`.
func _on_band() -> bool:
	var t: SvScene = r.top()
	return t is BookScene and (t as BookScene).on_band


## story-smoke.mjs `tap`: a finger's tap at a logical position (window px through the canvas's rectangle).
func _tap(x: float, y: float) -> void:
	r._touch_tap(r._window_x(x), r._window_y(y))


## story-smoke.mjs `tapBand`: a tap on PLAY ("play") or on a pad (its index), at its centre.
func _tap_band(what: Variant) -> void:
	var b: BandPage = _page()
	if b == null:
		return
	if what is String:
		_tap(b._play.pos_x + b._play.w / 2, b._play.pos_y + b._play.h / 2)
		return
	var pad: BandPad = b._pads[int(what)]
	_tap(pad.pos_x + pad.w / 2, pad.pos_y + pad.h / 2)


## story-smoke.mjs `bandPage`: the pause (Escape), WONDERS BOOK (the fourth row, by the keys), then BAND > (a tap):
## on the band's page.
func _band_page() -> bool:
	r.key("Escape", 0)
	r.wait_ms(400)
	for k: int in 3:
		r.key("ArrowDown", 0)
		r.wait_ms(80)
	r.key("Enter", 0)
	var n: int = 0
	while n < 30 and r.top_kind() != "BookScene":
		r.wait_ms(100)
		n += 1
	r.wait_ms(300)
	var t: SvScene = r.top()
	if t is BookScene:
		var tab: BandPage.PaperButton = (t as BookScene).band_tab
		_tap(tab.pos_x + tab.w / 2, tab.pos_y + tab.h / 2)
	r.wait_ms(400)
	return _on_band()


## story-smoke.mjs `loop`: the page's loop player, {playing, bucketOn, current}; {} when the Book is not on top (the
## TS would throw there).
func _loop() -> Dictionary:
	var b: BandPage = _page()
	if b == null:
		return {}
	var p: LoopPlayer = b._player
	return {"playing": p.playing, "bucketOn": p.is_on("echo-bucket"), "current": LoopPlayer.current == p}


## `[...band.pads, band.drummer].some((x) => x.anim > 0)`.
func _pads_moved() -> bool:
	var b: BandPage = _page()
	if b == null:
		return false
	for pad: BandPad in b._pads:
		if pad._anim > 0:
			return true
	return b._drummer._anim > 0


## The document hidden (the app to the background) or shown again: `document.hidden` and its 'visibilitychange' are the
## app's NOTIFICATION_APPLICATION_PAUSED and _RESUMED, which the SceneTree sends down every node: here down the Game (its
## `visibility_changed`, WalkFlow's auto-pause; the AudioEngine's `_visibility`, then its `hidden_changed`, the band's
## LoopPlayer's listener).
func _background(hidden: bool) -> void:
	r.game.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED if hidden else Node.NOTIFICATION_APPLICATION_RESUMED)


# --- the knight's kit (story-smoke.mjs `kitChecks`) -----------------------------------------------------------------

## The pieces the ported walks hide, and where (the TS's PIECES: 3.2's surcoat and 3.4's lance, both ported).
const PIECES: Array[Array] = [["3.2", "surcoat"], ["3.4", "lance"]]
## The places tried beside a piece (a tile short, on walkable ground), in the TS's order.
const BESIDE: Array[Array] = [[0.6, 0.0], [-0.6, 0.0], [0.0, 0.6], [0.0, -0.6], [0.4, 0.4], [-0.4, -0.4], [0.0, 0.0]]


## story-smoke.mjs's `kitChecks`: each piece's walk (skipped to the one whose forage hides it) hides it; set beside it on
## walkable ground, a few steps later it is his (in the kit, gone from the walk); no error logged.
func kit() -> bool:
	var errors_before: int = Runner._counter.errors.size()
	var f: Flow = r.flow() as Flow
	var s: StoryFlow = r.story()
	if not _check(f != null and s != null, "the full game's flow and story", "kit"):
		return false
	r._fresh_page(f)
	r._settle()
	Runner._clear_dir(Storage.dir)
	for piece_of: Array in PIECES:
		var id: String = piece_of[0]
		var piece: String = piece_of[1]
		s.debug_play(id)
		r.sv_step(30)
		var kit_at: Variant = null
		for k: int in 160:
			kit_at = _forage_kit(id)
			if kit_at != null:
				break
			var t: SvScene = r.top()
			if t is StoryScene:
				(t as StoryScene).debug_skip()
			r.sv_step(6)
		var shown: String = "none"
		if kit_at is Dictionary:
			var at: Dictionary = (kit_at as Dictionary)["at"]
			shown = "%s at %s, %s" % [(kit_at as Dictionary)["id"], JsMath.to_fixed(float(at["x"]), 1),
				JsMath.to_fixed(float(at["y"]), 1)]
		_check(kit_at is Dictionary and (kit_at as Dictionary)["id"] == piece, "%s: its walk hides the %s (%s)" % [id, piece,
			shown], "kit")
		if not kit_at is Dictionary:
			continue
		# Beside it, a tile short (on walkable ground), then a few steps: within reach, it is his.
		var spot: Dictionary = (kit_at as Dictionary)["at"]
		var placed: bool = false
		var w: World = (r.top() as StoryScene).world if r.top() is StoryScene else null
		if w != null:
			for off: Array in BESIDE:
				var x: float = float(spot["x"]) + float(off[0])
				var y: float = float(spot["y"]) + float(off[1])
				if not w.map.circle_blocked(x, y, 0.3):
					w.teleport(x, y)
					placed = true
					break
		_check(placed, "%s: walkable ground beside the %s" % [id, piece], "kit")
		r.sv_step(20)
		var st: Variant = null
		if r.top() is StoryScene:
			var dbg: Dictionary = (r.top() as StoryScene).debug_state()
			var forage: Variant = dbg["forage"]
			st = {"kit": dbg["kit"], "left": (forage as Dictionary).get("kit") if forage is Dictionary else null}
		_check(st is Dictionary and ((st as Dictionary)["kit"] as Array).has(piece) and (st as Dictionary)["left"] == null,
			"%s: the %s found (%s)" % [id, piece, JsJson.stringify(st)], "kit")
	var logged: PackedStringArray = PackedStringArray(Runner._counter.errors.slice(errors_before))
	_check(logged.is_empty(), "no page errors (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"), "kit")
	r._leave(f, s)
	return true


## The piece the walk of sub-level `id` hides (`debugState().forage.kit`: {id, at: {x, y}}), null when the story scene
## on top is another sub-level's, or its walk hides none.
func _forage_kit(id: String) -> Variant:
	var t: SvScene = r.top()
	if not t is StoryScene:
		return null
	var d: Dictionary = (t as StoryScene).debug_state()
	if d["sub"] != id:
		return null
	var forage: Variant = d["forage"]
	return (forage as Dictionary).get("kit") if forage is Dictionary else null
