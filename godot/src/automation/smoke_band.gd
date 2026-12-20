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
## Every level is ported (since phase 14), and both groups play every check as the TS plays it, on the TS's own
## sub-levels: 4.1's trumpeter since phase 11, 5.5's chalk stub since phase 12, 7.3's cook's pot and 7.7's mail rings by
## both routes since phase 13 (in place of 3.1's squeaking pulley that stood for them), 8.2's radiator, the finale on
## its band's page and its save with the drummer since phase 14 (phases 10 to 13 opened the finale's page on 3.1 with a
## saved whole band, and checked the save on 7.3's pot, in place of 8.2's).
##
## Godot-only checks, beside the TS's (phase 14's review: mutations of ch8.gd's radiator, story/band.gd's knock_radiator
## and band_played, and StoryFlow._finish_sub's replay branch that no TS check caught): the group's two first checks (the
## flow, the counting engine); in 8.2, after the TS's knock check, the hint said over the radiator, the knock's words
## said over it and its shake, the three knocks a little uneven, its note gone; then, before "no page errors", 8.2
## replayed (`_replayed_study`: the note before the walk, the knock by itself and its walk, the drummer merged into the
## save on the replay) and 8.2 with the drummer saved (`_drummer_kept`: no note, no knock by itself). Each says so where
## it is written.
class_name SmokeBand
extends RefCounted

var r: Smoke


func _init(p_runner: Smoke) -> void:
	r = p_runner


# --- the band (story-smoke.mjs `bandChecks`) ------------------------------------------------------------------------

## The six instruments (the TS's ALL: systems/campaign/band.gd's BAND_IDS).
const ALL: Array[String] = ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "campaign-pot", "mail-rings"]

## The TS's instrument cases (`cases`), in its order and with its fields: the sub-level (`sub`), the walk's objective
## (`walk`, the TS's regex: a plain text the objective holds), the instrument (`id`) and its sound (`sound`); an
## instrument a person carries is played beside `actor` (4.1's trumpeter, KeyB, its bark heard `also`; 7.7's Aleaume,
## `conf`), the others are things on the stage with a note; `flags` are set on the fresh campaign (7.7's two routes by
## the comradeship flag, named by `route`).
const CASES: Array[Dictionary] = [
	{"sub": "5.5", "walk": "LOOK AT THE STUB", "id": "last-chalk", "sound": "bandChalk"},
	{"sub": "7.3", "walk": "LOOK AT THE POT", "id": "campaign-pot", "sound": "bandPot"},
	{"sub": "4.1", "walk": "THE STERN", "id": "silver-trumpet", "sound": "bandTrumpet", "actor": "trumpeter",
		"also": "bark"},
	{"sub": "7.7", "walk": "ALEAUME'S SLEEVE", "id": "mail-rings", "sound": "bandRings", "actor": "conf",
		"flags": {"comradeship": true}, "route": "his voice kept"},
	{"sub": "7.7", "walk": "ALEAUME'S SLEEVE", "id": "mail-rings", "sound": "bandRings", "actor": "conf",
		"flags": {"comradeship": false}, "route": "the mail rattled"},
]
## 4.1's trumpeter on the deck, his silver trumpet answering a bark (KeyB): the bark heard as far as the bell is lowered.
const TRUMPET_SUB: String = "4.1"
const STERN: String = "THE STERN"
const TRUMPET: String = "silver-trumpet"
const TRUMPET_SOUND: String = "bandTrumpet"
const TRUMPETER: String = "trumpeter"
## 5.5's last stub of chalk by the account board in the winter camp (ch5.gd): played, then the walk left at once.
const CHALK_SUB: String = "5.5"
const CHALK_STUB: String = "LOOK AT THE STUB"
## 7.3's cook's pot, set down after the ride (ch7.gd): walked past without a press.
const POT_SUB: String = "7.3"
const POT_WALK: String = "LOOK AT THE POT"
const POT: String = "campaign-pot"
## 8.2's radiator in the Professor's study (ch8.gd): started with every instrument found and the radiator not knocked,
## the walk LOOK AROUND THE STUDY; knocked, it knocks back three times (bandRadiator) and is the drummer; the finale on
## the band's page; the scene finished saves the drummer.
const STUDY_SUB: String = "8.2"
const STUDY: String = "LOOK AROUND THE STUDY"
const RADIATOR_SOUND: String = "bandRadiator"
## Godot only (the checks after the TS's, below): the radiator's band spot's hint (said in pink over it when he first
## comes near), its knock's words (said over it), and the walk 8.2 inserts when the study was looked round without a
## knock (the radiator knocking by itself), as ch8.ts writes them.
const RADIATOR_HINT: String = "THE RADIATOR KNOCKS"
const RADIATOR_WORDS: String = "TONK-TONK. TONK."
const RADIATOR_WORDS_COLOR: String = "#e8dcc0"
const KNOCK_WALK: String = "KNOCK ON THE RADIATOR"


## story-smoke.mjs's wrapped `audio.play` (`window.__played`, `window.__voices`): every sound asked for, and how many
## voices really started (none when muted). A Godot method cannot be wrapped: an engine of this class stands in for the
## game's while the group plays (Smoke._stand_in; Smoke._audio_back puts the game's back), made unlocked as group_sounds
## makes one (the runners lock theirs, AudioEngine.locked, where the TS page's engine unlocks at the first key the smoke
## presses: locked, nothing would sound and the band's loop would keep the frame's time instead of the audio clock).
class BandLog extends AudioEngine:
	var played: Array[String] = []
	## Godot only: each sound asked for with the rate and delay it was asked with ({name, rate, delay}; null for an
	## option not given), alongside `played` (the radiator's three knocks, a little uneven).
	var asked: Array[Dictionary] = []
	var voices: int = 0

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		asked.append({"name": sound_name, "rate": opts.get("rate"), "delay": opts.get("delay")})
		var v: Voice = super.play(sound_name, opts)
		if v != null:
			voices += 1
		return v


## The engine standing in while the band group plays.
var _log: BandLog = null


func _check(ok: bool, what: String, group: String = "band") -> bool:
	return r.check(ok, "%s: %s" % [group, what])


## story-smoke.mjs's `bandChecks`, every check on the TS's own sub-levels. Each instrument (CASES, the TS's cases: 4.1
## since phase 11, 5.5 since phase 12, 7.3 and 7.7 by both routes since phase 13): the walk; a thing on the stage
## stands with its note (a person, 4.1's trumpeter and 7.7's Aleaume, is waited for until he arrives); a press far from
## it finds nothing; beside it it plays (with the bark for the trumpet) and is found, a thing's note gone; set at the
## walk's goal, the goal goes on. Then a bark 1.9 tiles from the trumpeter, with the bell lowered, gets the BAH; 5.5
## played and the walk left at once, the close-up still shows; 7.3's pot walked past without a press, nothing found.
## Then 8.2 (since phase 14), started with all six found and the radiator not knocked: the walk around the study; the
## radiator stands with its note; knocked beside it, it knocks back three times and is the drummer; the band's page
## from the story pause's WONDERS BOOK and BAND > as the TS opens it: PLAY shows, the band plays with the radiator
## keeping time, a part tapped drops out on the beat and comes back, Enter does the same, STOP, Escape closes the Book
## and stops the loop, one loop at a time, to the background stops it, SOUND OFF the pads move and nothing sounds,
## < BACK stops it with no burst coming back, a resize keeps the page; out of the Book and the pause, 8.2 skipped to
## its end is saved with the drummer. The Godot-only checks (the header) come after the TS's knock check and before
## "no page errors".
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

	# Each instrument: a press far from it finds nothing, beside it plays and finds it, the goal goes on.
	for c: Dictionary in CASES:
		_instrument_case(c)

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

	# Walking past without a press finds nothing.
	_start(POT_SUB, [], false)
	# (The TS reads the walk's thing without a check: no walk, no thing, and its `pot.x` throws: a page error; its
	# `toGoal` throws too with no walk with a goal running. Here the walk, its thing and its goal are part of the check.)
	var reached: bool = _to_walk(POT_WALK) != ""
	var pot: Dictionary = _spot()
	_place(float(pot.get("x", NAN)) + 0.9, float(pot.get("y", NAN)) + 0.5)
	r.wait_ms(900)
	var sent_past: bool = _to_walk_goal()
	r.wait_ms(700)
	var after_past: Dictionary = _band_now()
	_check(reached and not pot.is_empty() and sent_past and not after_past.is_empty() and not _found(after_past, POT),
		"%s: walked past without a press, nothing found" % POT_SUB)

	# 8.2: every instrument found, the radiator knocked: the drummer, and the finale.
	_start(STUDY_SUB, ALL, false)
	_check(_to_walk(STUDY) != "", "%s: the walk around the study" % STUDY_SUB)
	r.wait_ms(300)
	var rad: Dictionary = _spot()
	_check(not rad.is_empty() and rad["cue"] == true, "%s: the radiator stands with its note (%s)" % [STUDY_SUB,
		JsJson.stringify(rad) if not rad.is_empty() else "null"])
	# (The TS reads the radiator without a check: none, and its `rad.x` throws, a page error. Here a missing radiator
	# fails the check above and the knock's below.)
	if not rad.is_empty():
		_place(float(rad["x"]) + 0.5, float(rad["y"]) + 0.9)
	r.wait_ms(200)
	# (Godot only, read here and checked after the TS's knock check: the hint said over it once he came near.)
	var hint: Popups.PopupEntry = _said(RADIATOR_HINT, Config.C.pink)
	_played()
	r.key("KeyJ", 0)
	# (The TS's 900 ms as 100 + 800, the same steps: at 100 ms, Godot only, the knock's words and the shake read.)
	r.wait_ms(100)
	var tonk: Popups.PopupEntry = _said(RADIATOR_WORDS, RADIATOR_WORDS_COLOR)
	var struck: BandThing = _thing()
	var shook: bool = struck != null and struck._struck > 0
	r.wait_ms(800)
	var asked: Array[Dictionary] = []
	if _log != null:
		asked.assign(_log.asked)
	var p: Array[String] = _played()
	_check(p.count(RADIATOR_SOUND) == 3 and _band_now().get("radiator") == true,
		"%s: knocked, it knocks back three times and is the drummer (%s)" % [STUDY_SUB, ",".join(p)])
	# Godot only (no TS twin; mutation checks of phase 14 found these unguarded): the hint said over the radiator when
	# he came near (pink, at its place on the screen), the knock's words said over it and the radiator shaking
	# (BandThing.strike), the three knocks a little uneven (STORY.BAND.KNOCK_RATES, KNOCK_GAPS apart: knockRadiator's
	# rate and delay), and its note gone once knocked (as the instruments' cases check theirs).
	var at_x: float = SvProjection.grid_to_screen(float(rad["x"]), float(rad["y"])).x if not rad.is_empty() else NAN
	_check(hint != null and hint.x == at_x, "%s: coming near, %s said over it" % [STUDY_SUB, RADIATOR_HINT])
	_check(tonk != null and tonk.x == at_x and shook, "%s: knocked, %s said over it, and it shakes" % [STUDY_SUB,
		RADIATOR_WORDS])
	var knocks: Dictionary = SmokeBand._knocks(asked)
	var want: Dictionary = SmokeBand._knocks_wanted()
	_check(knocks["rates"] == want["rates"] and knocks["delays"] == want["delays"],
		"%s: the three knocks a little uneven (rates %s at %s s)" % [STUDY_SUB, SmokeBand._numbers(knocks["rates"]),
		SmokeBand._numbers(knocks["delays"])])
	var knocked: Dictionary = _spot()
	_check(not knocked.is_empty() and knocked["cue"] == false, "%s: its note is gone" % STUDY_SUB)
	r.wait_ms(3300)
	_check(_band_page(), "%s: the band's page from the pause menu" % STUDY_SUB)
	var page: BandPage = _page()
	_check(page != null and page._play.visible, "the finale: PLAY shows")
	_played()
	_tap_band("play")
	r.wait_ms(2400)
	var l: Dictionary = _loop()
	p = _band_notes(_played())
	_check(l.get("playing", false) and l.get("current", false) and p.has(RADIATOR_SOUND) and _unique(p).size() >= 4,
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
	# 8.2 skipped to its end (300 skips at most, 50 ms apart, while it is on top and not finished): its attempt saved,
	# the drummer with it.
	_skip_out(STUDY_SUB)
	r.wait_ms(1500)
	var saved: Dictionary = r._saved()
	var saved_band: Variant = saved.get("band")
	# (`JSON.stringify(saved?.band)`: "undefined" when nothing is saved or the save has no band.)
	_check(SmokeBand._drummer_saved(saved), "%s finished: saved with the drummer (%s)" % [STUDY_SUB,
		JsJson.stringify(saved_band) if saved.has("band") else "undefined"])
	_replayed_study(s)
	_drummer_kept()

	var logged: PackedStringArray = PackedStringArray(Runner._counter.errors.slice(errors_before))
	_check(logged.is_empty(), "no page errors (%s)" % (" | ".join(logged) if not logged.is_empty() else "none"))
	# The game's engine back, a fresh campaign and page (the TS's `audio.play` put back and `localStorage.clear()`).
	_log = null
	r._leave(f, s)
	return true


## The TS's skip loop at 8.2's end: the sub-level `sub` skipped step by step (300 skips at most, 50 ms apart) while its
## scene is on top and not finished.
func _skip_out(sub: String) -> void:
	var skips: int = 0
	while skips < 300:
		var on: StoryScene = r.story_on_top(sub)
		if on == null or bool(on.debug_state()["finished"]):
			break
		on.debug_skip()
		r.wait_ms(50)
		skips += 1


## `saved?.band?.radiator === true && saved.band.found.length === 6`: a save (r._saved(), {} for none) with the drummer
## and all six instruments.
static func _drummer_saved(saved: Dictionary) -> bool:
	var band: Variant = saved.get("band")
	var found: Variant = (band as Dictionary).get("found") if band is Dictionary else null
	return band is Dictionary and (band as Dictionary).get("radiator") == true and found is Array \
		and (found as Array).size() == 6


## Godot only (no TS twin: the TS plays 8.2 once, as a first play; the radiator's save on a replay is StoryFlow's
## `finishSub` replay branch, its `radiator`, which no TS check reaches): a campaign that has finished 8.2 with every
## instrument found and the radiator never knocked, 8.2 played again as the level's list plays a finished sub-level
## (`_replaying` is whether it is complete). Before the walk (the card under the desk, 300 ms in) the radiator stands
## with its note; the study looked round without a knock (skipped as `toWalk` skips), the radiator knocks by itself,
## three times, and the walk KNOCK ON THE RADIATOR, OR SIT DOWN TO TELL IT waits; knocked back in it, the drummer; 8.2
## skipped to its end as the TS skips it, the replay's drummer is added to the save and the flow goes back to the
## level's list (a first play would go on to 8.3: the save's check alone could not tell the branches apart).
func _replayed_study(s: StoryFlow) -> void:
	Runner._clear_dir(Storage.dir)
	s.debug_reset()
	var list: Array = []
	for id: String in ALL:
		list.append(id)
	s.state["band"] = {"found": list, "radiator": false}
	CampaignRules.mark_complete(s.state, STUDY_SUB)
	Storage.set_value(CampaignSave.KEY, s.state)
	s._replaying = CampaignRules.is_complete(s.state, STUDY_SUB)
	s.debug_play(STUDY_SUB)
	var k: int = 0
	while k < 80 and r.story_on_top(STUDY_SUB) == null:
		r.wait_ms(100)
		k += 1
	r.wait_ms(300)
	var before: Dictionary = _spot()
	_check(SmokeBand._walk_objective(_current()) == "" and not before.is_empty() and before["cue"] == true,
		"%s replayed: before the walk, the radiator stands with its note (%s)" % [STUDY_SUB, SmokeBand._json(before)])
	_played()
	var waits: String = _to_walk(KNOCK_WALK)
	var by_itself: Array[String] = _played()
	_check(waits != "" and by_itself.count(RADIATOR_SOUND) == 3 and _band_now().get("radiator") == false,
		"%s replayed, the study looked round without a knock: it knocks by itself, three times, and waits (%s; %s)" % [
		STUDY_SUB, waits if waits != "" else "null", ",".join(by_itself)])
	var rad: Dictionary = _spot()
	if not rad.is_empty():
		_place(float(rad["x"]) + 0.5, float(rad["y"]) + 0.9)
	r.wait_ms(200)
	_played()
	r.key("KeyJ", 0)
	r.wait_ms(900)
	var p: Array[String] = _played()
	_check(not rad.is_empty() and p.count(RADIATOR_SOUND) == 3 and _band_now().get("radiator") == true,
		"%s replayed: knocked back in that walk, the drummer (%s)" % [STUDY_SUB, ",".join(p)])
	_skip_out(STUDY_SUB)
	r.wait_ms(1500)
	var saved: Dictionary = r._saved()
	var completed: Variant = saved.get("completed")
	_check(SmokeBand._drummer_saved(saved) and completed is Array and (completed as Array).has(STUDY_SUB)
		and r.top_kind() == "StoryChapterScene", "%s replayed and finished: the drummer added to the save, back on the level's list (%s; %s)" % [
		STUDY_SUB, JsJson.stringify(saved.get("band")) if saved.has("band") else "undefined", r.top_kind()])
	# (Whatever happened: no replay left pending for what follows.)
	s._replaying = false


## Godot only (no TS twin): 8.2 started with every instrument found and the drummer already saved (the TS's `start`
## with the radiator struck). Before the walk the radiator stands without its note (the stage's `cue`); the scene
## skipped to its end as `toWalk` skips (the study looked round without a knock), the radiator does not knock by itself
## and no walk to knock on it comes (ch8's `if (bandPlayed(ctx, 'radiator')) return`).
func _drummer_kept() -> void:
	_start(STUDY_SUB, ALL, true)
	r.wait_ms(300)
	var quiet: Dictionary = _spot()
	_check(SmokeBand._walk_objective(_current()) == "" and not quiet.is_empty() and quiet["cue"] == false,
		"%s with the drummer saved: before the walk, the radiator stands without its note (%s)" % [STUDY_SUB,
		SmokeBand._json(quiet)])
	_played()
	var none: String = _to_walk(KNOCK_WALK)
	var p: Array[String] = _played()
	var on: StoryScene = r.story_on_top(STUDY_SUB)
	var ended: bool = on == null or bool(on.debug_state()["finished"])
	_check(none == "" and ended and p.count(RADIATOR_SOUND) == 0,
		"%s with the drummer saved, told to its end: it knocks not by itself, no walk to knock on it (%s; %s)" % [
		STUDY_SUB, none if none != "" else "null", ",".join(SmokeBand._band_notes(p))])


## A Dictionary as JSON, "null" for none (`JSON.stringify` of a missing spot).
static func _json(d: Dictionary) -> String:
	return JsJson.stringify(d) if not d.is_empty() else "null"


## The radiator's knocks among the sounds asked for ({name, rate, delay}): their rates and delays, in order.
static func _knocks(asked: Array[Dictionary]) -> Dictionary:
	var rates: Array = []
	var delays: Array = []
	for a: Dictionary in asked:
		if a["name"] == RADIATOR_SOUND:
			rates.append(a["rate"])
			delays.append(a["delay"])
	return {"rates": rates, "delays": delays}


## The knocks a little uneven as the story tunes them: STORY.BAND.KNOCK_RATES, each after the one before by the next of
## STORY.BAND.KNOCK_GAPS (in turn), the first at once.
static func _knocks_wanted() -> Dictionary:
	var rates: Array = []
	var delays: Array = []
	var gaps: Array = Config.STORY.BAND.KNOCK_GAPS
	var at: float = 0.0
	var k: int = 0
	for rate: float in Config.STORY.BAND.KNOCK_RATES:
		if k > 0:
			at += float(gaps[(k - 1) % gaps.size()])
		rates.append(rate)
		delays.append(at)
		k += 1
	return {"rates": rates, "delays": delays}


## Numbers as JS writes them, joined by commas (a missing one "undefined").
static func _numbers(values: Variant) -> String:
	var out: PackedStringArray = PackedStringArray()
	for v: Variant in values as Array:
		out.append(JsJson.number_text(float(v)) if v is float or v is int else "undefined")
	return ",".join(out)


## The live text popup of the story scene on top saying `words` in `color` (a `say`: StoryEffects.say's popup, its key
## the words and the colour first), null when none.
func _said(words: String, color: String) -> Popups.PopupEntry:
	var t: SvScene = r.top()
	if not t is StoryScene:
		return null
	for p: Popups.PopupEntry in (t as StoryScene).popups._live:
		if p.text != null and p.key.begins_with("%s|%s|" % [words, color]):
			return p
	return null


## The TS's instrument case `c` (a row of CASES), as the TS plays it: a fresh campaign with no instrument found and
## the case's flags, the sub-level, its walk whose objective holds `c.walk`; a person (`c.actor`) waited for until he
## arrives (40 looks, 150 ms apart), then 300 ms; a thing on the stage stands with its note; a press (KeyB for the
## trumpet, KeyJ for the rest) four tiles from it finds nothing; beside it (0.9, 0.5 off) its sound is heard (and
## `c.also`) and `c.id` is found, a thing's note gone; set at the walk's goal (`toGoal`), the goal goes on. The case's
## name is the sub-level's, with its route in brackets.
func _instrument_case(c: Dictionary) -> void:
	var sub: String = c["sub"]
	var walk_text: String = c["walk"]
	var id: String = c["id"]
	var sound: String = c["sound"]
	var actor: String = str(c.get("actor", ""))
	var case_name: String = sub + (" (%s)" % c["route"] if c.has("route") else "")
	var press: String = "KeyB" if sound == "bandTrumpet" else "KeyJ"
	_start(sub, [], false, c.get("flags", {}))
	var o: String = _to_walk(walk_text)
	_check(o != "", "%s: the walk \"%s\"" % [case_name, o if o != "" else "null"])
	if o == "":
		return
	if actor != "":
		_wait_arrived(actor)
	r.wait_ms(300)
	var at: Dictionary = _spot_actor(actor) if actor != "" else _spot()
	if actor == "":
		_check(not at.is_empty() and at["cue"] == true, "%s: it stands on the stage with its note" % case_name)
	if at.is_empty():
		# (The TS's `at.x` throws there: a page error that ends the run. Here the case ends on a failed check.)
		if actor != "":
			_check(false, "%s: no %s on the stage (the TS's `at.x` throws there: a page error)" % [case_name, actor])
		return
	_place(float(at["x"]) + 4, float(at["y"]))
	r.key(press, 0)
	r.wait_ms(500)
	var far: Dictionary = _band_now()
	_check(not far.is_empty() and not _found(far, id), "%s: a press far from it finds nothing" % case_name)
	_place(float(at["x"]) + 0.9, float(at["y"]) + 0.5)
	r.wait_ms(200)
	_played()
	r.key(press, 0)
	r.wait_ms(900)
	var p: Array[String] = _played()
	_check(_found(_band_now(), id) and p.has(sound) and (not c.has("also") or p.has(str(c["also"]))),
		"%s: beside it, %s played and found (%s)" % [case_name, id, ",".join(p)])
	if actor == "":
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


## story-smoke.mjs `start`: a fresh campaign with this band and these flags (`Object.assign(story.state.flags, flags)`:
## 7.7's routes), saved, then the sub-level, until its scene is on top (at most 80 x 100 ms).
func _start(sub: String, found: Array[String], radiator: bool, flags: Dictionary = {}) -> void:
	Runner._clear_dir(Storage.dir)
	var s: StoryFlow = r.story()
	s.debug_reset()
	var list: Array = []
	for id: String in found:
		list.append(id)
	s.state["band"] = {"found": list, "radiator": radiator}
	(s.state["flags"] as Dictionary).merge(flags, true)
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
	var e: BandThing = _thing()
	return {"x": e.gx, "y": e.gy, "cue": e.cue} if e != null else {}


## The thing `spot()` reads (`world.entities.find(...)`: the first BandThing on the stage that is not Zara's board),
## null when no story scene with a stage is on top or it has none.
func _thing() -> BandThing:
	var t: SvScene = r.top()
	var w: World = (t as StoryScene).world if t is StoryScene else null
	if w == null:
		return null
	for e: Entity in w.entities:
		if e is BandThing and (e as BandThing).kind != "board":
			return e as BandThing
	return null


## story-smoke.mjs `place`: Zampano set at (x, y) (`world.player.setPosition`).
func _place(x: float, y: float) -> void:
	var t: SvScene = r.top()
	if t is StoryScene and (t as StoryScene).world != null:
		(t as StoryScene).world.player.set_grid_position(x, y)


## `__sv.top().debugState().band`, {} when no story scene is on top (the TS would throw there).
func _band_now() -> Dictionary:
	var t: SvScene = r.top()
	return (t as StoryScene).debug_state()["band"] if t is StoryScene else {}


static func _found(b: Dictionary, id: String) -> bool:
	var found: Variant = b.get("found")
	return found is Array and (found as Array).has(id)


## story-smoke.mjs `played()`: the sounds asked for since the last call (`__played.splice(0)`; the Godot-only `asked`
## with them).
func _played() -> Array[String]:
	var out: Array[String] = []
	if _log == null:
		return out
	out.assign(_log.played)
	_log.played.clear()
	_log.asked.clear()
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
