## New, no TS twin: the story's scenes (level 1, level 7, the sacks, the period words, the story's menu, the band, a level's end) scenarios for the screens runner (phase 15; ScreensRunner.TS_SCENARIOS): each a method
## `scenario_<name>` playing the TS scenario of that name recipe for recipe in the ScreensPage vocabulary, its shots named
## as the TS's files. Loaded by its path only when one of its scenarios runs (no class_name).
##
## The TS's names here: `window.__sv.flow.story` is `_story()` (the flow's StoryFlow: `debugPlay` debug_play, `openMenu`
## open_menu, the private `openBook` _open_book), a scene's `debugState()` debug_state() (read through `_state`, which
## fails where the TS's call would throw: a top with no debugState), `debugSkip()` debug_skip(), `marker(m)` marker(m),
## `player.setPosition` set_grid_position, `player.speedMul` speed_mul, `actors` (a Map) the Dictionary `actors`,
## `dialogue.full` the DialogueBox's `_full`; the Book's private `turn` is BookScene._turn, its `band` the BandPage
## `band`, whose `press(play)` is `_press(_play)`; `localStorage.clear()` is the run's storage emptied
## (`_clear_storage`), `localStorage.setItem('supervillained:story', ...)` Storage.set_value(CampaignSave.KEY, ...).
## Where main.ts reads the page's `?auto=1` (the autopilot, set before the sub-level starts: StoryFlow.start_sub reads
## it), `_open` sets `flow.story.autopilot` from the query (MainGame.autopilot_policy) before ScreensPage.open_game
## plays it. A `console.log` of the TS is a `print` starting "screens: " (shot.sh shows those lines).
extends ScreensPage


# --- the page's story (window.__sv.flow.story, the page's `?auto=1`, its storage) ------------------------------------

## `window.__sv.flow.story`: the full game's StoryFlow (null in the edition, which has no story).
func _story() -> StoryFlow:
	var s: Variant = r.game_story()
	return s as StoryFlow if s is StoryFlow else null


## openGame(browser, q) (every page of these scenarios opens through it) with main.ts's `?auto=1`: the story's
## autopilot from the query (`params.get('auto')`: DEFAULT_POLICY with the query's skill, ending and choice) set before
## the page plays its sub-level, none when the query has no `auto` (a fresh page's, whatever the run was started with);
## then the page (ScreensPage.open_game).
func _open(q: String) -> bool:
	var story: StoryFlow = _story()
	if story == null:
		return r.fail("screens: %s needs the full game's story (flow.story)" % q)
	var a: Args = Args.from_search(q)
	story.autopilot = MainGame.autopilot_policy(a) if a.auto != "" else null
	return open_game(q)


## `page.evaluate(() => localStorage.clear())`: the page's storage emptied (Runner._clear_dir, the harness's clear()).
func _clear_storage() -> void:
	Runner._clear_dir(Storage.dir)


## The story scene on top (`window.__sv.top()` where the TS reads a story scene's members), or null.
func _scene() -> StoryScene:
	var t: SvScene = r.top()
	return t as StoryScene if t is StoryScene else null


## `window.__sv.top().debugState()`: the story scene's state, or null and a failure naming `what` when the top scene
## has none (the TS's call throws there, and the scenario stops).
func _state(what: String) -> Variant:
	var s: StoryScene = _scene()
	if s == null:
		r.fail("screens: %s: the top scene (%s) has no debugState() (the TS throws)" % [what, r.top_kind()])
		return null
	return s.debug_state()


## `window.__sv.top().debugSkip()` (a top with none: a failure naming `what`, as the TS throws).
func _debug_skip(what: String) -> bool:
	var s: StoryScene = _scene()
	if s == null:
		return r.fail("screens: %s: the top scene (%s) has no debugSkip() (the TS throws)" % [what, r.top_kind()])
	s.debug_skip()
	return true


# --- story7 ----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `story7` (C2): 7.3 the charge, ridden by the autopilot (Flanders's battalion turning back past
## the line, Flanders level again at the gallop, the halt on the hillock) and 8.3 "YOU HAVE BEEN SUPERVILLAINED": shots
## c7-vanguard, c7-gallop, c7-usurper-turns, c8-supervillained. (The skip loop at 8.3's end breaks on its last card, the
## autopilot plays on into 8.4's first card: the TS's page does the same. Its page's game clock lags the wall clock
## through the transition, about 0.96 s of game time in its 1300 ms, so its c8-supervillained falls inside the glitch
## into 8.4; stepped, 1300 ms are 1.3 s and the glitch is just over.)
func scenario_story7() -> bool:
	# The page at ?story=7.3&auto=1, its storage cleared.
	if not _open("?story=7.3&auto=1"):
		return false
	_clear_storage()
	# rideUntil(6): through the cards to the ride, until it has lasted 6 s (or is over).
	if not _ride_until(6):
		return false
	if not await shot("c7-vanguard"):
		return false
	# rideUntil(26).
	if not _ride_until(26):
		return false
	if not await shot("c7-gallop"):
		return false
	# rideUntil(999): to the ride's end, then 900 ms.
	if not _ride_until(999):
		return false
	wait(900)
	if not await shot("c7-usurper-turns"):
		return false
	# window.__sv.flow.story.debugPlay('8.3') on the same page (its autopilot still on), 400 ms, skipped to the walk.
	_story().debug_play("8.3")
	wait(400)
	skip_to("WalkStep")
	# Zampano put by marker 4 (one tile on in x and y), 600 ms.
	var s: StoryScene = _scene()
	if s == null:
		return r.fail("screens: 8.3: no story scene to place Zampano in (%s; the TS throws)" % r.top_kind())
	var m: SvProjection.Vec2 = s.marker("4")
	s.player.set_grid_position(m.x + 1, m.y + 1)
	wait(600)
	# Skip to the title card (the last card before the final line): at most 30 skips, 200 ms apart.
	for k: int in 30:
		var st: Variant = _state("8.3's title card")
		if st == null:
			return false
		if (st as Dictionary)["step"] == "CardStep" and (st as Dictionary)["queue"] == 1.0:
			break
		if not _debug_skip("8.3's title card"):
			return false
		wait(200)
	wait(1300)
	if not await shot("c8-supervillained"):
		return false
	close_page()
	return true


## 7.4's bread by an autopilot that takes the last choice: Watson smells it at the foot of the lane (c7-bread-smell), she asks him to sit
## (c7-bread-asks), he sits in the ring (c7-bread-sits), the loaf's card (c7-bread-loaf) and Watson's word (c7-bread-after).
func scenario_bread() -> bool:
	if not _open("?story=7.4&auto=1&skill=1&choice=last"):
		return false
	var scene: StoryScene = r.top() as StoryScene
	var said: Callable = func(words: String) -> bool:
		return scene.popups._live.any(func(p: Popups.PopupEntry) -> bool: return p.text != null and str(p.text.content).contains(words))
	for q: Array in [["c7-bread-smell", "UP THAT LANE", 500], ["c7-bread-asks", "STILL HOT", 700]]:
		if not until(func() -> bool: return said.call(q[1]), 90000, str(q[0])):
			return false
		wait(q[2])
		if not await shot(str(q[0])):
			return false
	var sits: Callable = func() -> bool:
		var cur: Step = (scene.current as Step.ResumeStep).inner if scene.current is Step.ResumeStep else scene.current
		var ring: Variant = ((cur as WalkStep)._def["pointer"] as Callable).call(scene, null) if cur is WalkStep else null
		return ring != null and ring["open"]
	if not until(sits, 20000, "he sits"):
		return false
	wait(900)
	if not await shot("c7-bread-sits"):
		return false
	if not until(func() -> bool: return scene.current is CardSteps.CardStep, 20000, "the loaf"):
		return false
	# (The autopilot taps cards away.)
	var pilot: Autopilot = scene.pilot
	scene.pilot = null
	wait(1400)
	if not await shot("c7-bread-loaf"):
		return false
	scene.pilot = pilot
	if not until(func() -> bool: return said.call("FOR NOTHING"), 20000, "Watson's word"):
		return false
	wait(400)
	if not await shot("c7-bread-after"):
		return false
	close_page()
	return true


## 7.8's streets by the stick, LOOK pressed at each place: the landing as the walk begins (c7-streets-landing), the sack where Watson stood
## (c7-streets-sack), the Embolos (c7-streets-embolos), the table (c7-streets-table), her lane (c7-streets-lane), the stall with nobody at it
## (c7-streets-stall) and the cross before the Hippodrome (c7-streets-cross).
func scenario_streets() -> bool:
	if not open_game("?story=7.8"):
		return false
	skip_to("WalkStep")
	wait(700)
	if not await shot("c7-streets-landing"):
		return false
	# [the way, whether he LOOKs at its end, the shot]
	for leg: Array in [
			[[[67.2, 62.7]], true, "c7-streets-sack"],
			[[[66.7, 60.6], [66.9, 57.0], [66.9, 51.4], [66.9, 48.4]], false, "c7-streets-embolos"],
			[[[66.8, 42.0], [65.7, 38.2]], true, "c7-streets-table"],
			[[[67.8, 37.0], [67.8, 31.0], [67.6, 28.2]], false, "c7-streets-lane"],
			[[[67.8, 22.6], [71.2, 20.5]], true, "c7-streets-stall"],
			[[[66.0, 20.8], [46.4, 20.8], [46.4, 30.0], [47.0, 35.8]], true, "c7-streets-cross"]]:
		for q: Array in leg[0]:
			joystick_walk(q, 9000, 0.7)
		if leg[1]:
			r.game.input.trigger("action")
			wait(600)
		if not await shot(str(leg[2])):
			return false
	close_page()
	return true


## 7.1's quay by the stick: the start, the knight at his word (c7-look-start) and looking up at the city (c7-look-arras); the great walls, the
## Venetian looking up by himself (c7-look-walls); the cook at his (c7-look-cook) and looking up (c7-look-soup); at the roofs the people come out behind
## the card (c7-look-out) and stare (c7-look-roofs); the pilgrim looks up at them (c7-look-pilgrim); by the gate to the domes, the city still looking (c7-look-gate).
func scenario_lookers() -> bool:
	if not open_game("?story=7.1"):
		return false
	skip_to("WalkStep")
	wait(1100)
	if not await shot("c7-look-start"):
		return false
	var scene: StoryScene = r.top() as StoryScene
	var walks: Callable = func() -> bool: return not scene.current is CardSteps.CardStep
	# [the way, whether he LOOKs at its end, how long after it (ms), the shot]
	for leg: Array in [
			[[], true, 1700, "c7-look-arras"],
			[[[72.0, 63.6], [57.8, 63.8], [55.4, 62.6]], false, 900, "c7-look-walls"],
			[[[49.6, 63.2]], false, 100, "c7-look-cook"],
			[[[47.6, 63.2]], true, 1700, "c7-look-soup"],
			[[[36.6, 63.5]], false, 1700, "c7-look-out"],
			[[], false, 2400, "c7-look-roofs"],
			[[[28.8, 63.4]], true, 1700, "c7-look-pilgrim"],
			[[[23.4, 63.0]], false, 400, "c7-look-gate"]]:
		for q: Array in leg[0]:
			joystick_walk(q, 12000, 0.7)
			if str(leg[3]) != "c7-look-out" and not until(walks, 9000, "the card"):
				return false
		if leg[1]:
			scene.game.input.trigger("action")
		wait(leg[2])
		if not await shot(str(leg[3])):
			return false
	close_page()
	return true


## 7.3's ride by the autopilot, by the row Pierre is on: the hold (c7-ride-hold), the first water on the right (c7-ride-water), at full
## speed out of that bend (c7-ride-speed), at a walk past the second water (c7-ride-walk), and up to the hillock (c7-ride-hillock).
func scenario_ride() -> bool:
	if not _open("?story=7.3&auto=1&skill=1"):
		return false
	var scene: StoryScene = r.top() as StoryScene
	if not until(func() -> bool: return scene.current is WalkStep, 60000, "the ride"):
		return false
	for q: Array in [["c7-ride-hold", 51.6, 9000], ["c7-ride-water", 42.5, 0], ["c7-ride-speed", 34.0, 0], ["c7-ride-walk", 26.0, 0], ["c7-ride-hillock", 18.0, 0]]:
		if not until(func() -> bool: return scene.actor("sbrim").gy < float(q[1]), 60000, str(q[0])):
			return false
		wait(q[2])
		if not await shot(str(q[0])):
			return false
	close_page()
	return true


## story7's `rideUntil(seconds)`: waits (100 ms at a time, at most 900 times) through the cards for the ride, then
## until it has lasted `seconds` (`metrics.walkTime`), or is over (the walk gone after it rode), or the scene is no
## longer 7.3. False (a failure) when the top has no debugState (the TS throws).
func _ride_until(seconds: float) -> bool:
	var rode: bool = false
	for k: int in 900:
		var st: Variant = _state("7.3's ride")
		if st == null:
			return false
		var d: Dictionary = st
		if d["sub"] != "7.3":
			return true
		if d["step"] == "WalkStep":
			rode = true
			if float((d["metrics"] as Dictionary)["walkTime"]) >= seconds:
				return true
		elif rode:
			return true
		wait(100)
	return true


# --- sacks -----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `sacks`: 7.9, the sacks in the burned quarter, played by the autopilot: a looter running for
## the ships with a sack over his head (c7-sack-runner), then Zampano carrying one to a post, slowed, the label
## "[A SACK]" over him (c7-sack-carried). A shot whose moment never comes is left out, as the TS leaves it out.
func scenario_sacks() -> bool:
	# The page at ?story=7.9&auto=1, its storage cleared.
	if not _open("?story=7.9&auto=1"):
		return false
	_clear_storage()
	# until((l) => l.runners > 0): a looter running with a sack; 700 ms on.
	var has_runner: Callable = func(l: Dictionary) -> bool: return int(l["runners"]) > 0
	if _sacks_until(has_runner) != null:
		wait(700)
		if not await shot("c7-sack-runner"):
			return false
	# until((l) => l.carrying): Zampano slowed under a sack; 400 ms on.
	var carrying: Callable = func(l: Dictionary) -> bool: return bool(l["carrying"])
	if _sacks_until(carrying) != null:
		wait(400)
		if not await shot("c7-sack-carried"):
			return false
	close_page()
	return true


## sacks' `look()`: the top scene's sub-level (`debugState?.().sub`, null when it has none), how many of its actors
## are named sackRunner..., and whether Zampano is slowed (`!!s.player && s.player.speedMul < 1`: carrying a sack).
func _sacks_look() -> Dictionary:
	var s: StoryScene = _scene()
	var sub: Variant = null
	var runners: int = 0
	var carrying: bool = false
	if s != null:
		sub = s.debug_state()["sub"]
		for n: String in s.actors:
			if n.begins_with("sackRunner"):
				runners += 1
		carrying = s.player != null and s.player.speed_mul < 1
	return {"sub": sub, "runners": runners, "carrying": carrying}


## sacks' `until(ok)`: look() every 100 ms, at most 900 times: the look once `ok` holds, null once the scene is not
## 7.9 (or never).
func _sacks_until(ok: Callable) -> Variant:
	for k: int in 900:
		var l: Dictionary = _sacks_look()
		if l["sub"] != "7.9":
			return null
		if ok.call(l):
			return l
		wait(100)
	return null


# --- storymenu -------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `storymenu` (C3): the choice wheel (8.2, the drawings he can leave: locked when he never saw
## it) and the story menu: shots c8-drawing, c-story-menu.
func scenario_storymenu() -> bool:
	# The page at ?story=8.2, its storage cleared; skipped to the question, 1500 ms.
	if not _open("?story=8.2"):
		return false
	_clear_storage()
	skip_to("AskStep")
	wait(1500)
	if not await shot("c8-drawing"):
		return false
	# window.__sv.flow.story.openMenu(), 900 ms.
	_story().open_menu()
	wait(900)
	if not await shot("c-story-menu"):
		return false
	close_page()
	return true


# --- band ------------------------------------------------------------------------------------------------------------

## band's `save(band)`'s finished scenes.
const BAND_COMPLETED: Array[String] = ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "3.1", "3.2",
	"3.3", "3.4", "4.1", "4.2", "4.3", "5.1", "5.2", "5.3", "5.4", "5.5"]


## scripts/screenshot.mjs `band` (BAND: Zampano's One-Dog Band): the 8.2 study with the radiator (its pink note), the
## Wonders Book's band page from the pause menu (three found, locked pads naming their level), then a campaign with
## every instrument and the radiator: the funk loop playing. Shots band-radiator, band-book, band-finale.
func scenario_band() -> bool:
	# The page at the title (`_open`: no `auto` in its query, no autopilot, as main.ts at '').
	if not _open(""):
		return false
	# load({ found: [echo-bucket, last-chalk, mail-rings], radiator: false }): the save written, the page reloaded.
	_band_load({"found": ["echo-bucket", "last-chalk", "mail-rings"], "radiator": false})
	# window.__sv.flow.story.openMenu(); debugPlay('8.2'); 600 ms; skipped to the walk, 1500 ms.
	_story().open_menu()
	_story().debug_play("8.2")
	wait(600)
	skip_to("WalkStep")
	wait(1500)
	if not await shot("band-radiator"):
		return false
	# Pause: RESUME, RESTART, SKIP, BOOK; then the band's page (the last spread).
	key_press("Escape")
	wait(500)
	for k: int in 3:
		key_press("ArrowDown")
		wait(80)
	key_press("Enter")
	wait(600)
	if not _turn_to_band("the pause's WONDERS BOOK"):
		return false
	wait(500)
	if not await shot("band-book"):
		return false
	# Every instrument and the radiator: PLAY.
	_band_load({"found": ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "campaign-pot", "mail-rings"],
		"radiator": true})
	# window.__sv.flow.story.openBook() (the private openBook), then the band's page.
	_story()._open_book()
	if not _turn_to_band("the story's openBook()"):
		return false
	wait(500)
	# The band's page pressed on PLAY (`p.press(p.play)`), 1300 ms.
	if not _press_play():
		return false
	wait(1300)
	if not await shot("band-finale"):
		return false
	# PLAY pressed again (STOP).
	if not _press_play():
		return false
	close_page()
	return true


## band's `save(band)`: a version 3 campaign finished to 5.5 with the One-Dog Band `band` (the TS literal's keys, in its
## order; numbers as a parsed save has them, floats).
static func _band_save(band: Dictionary) -> Dictionary:
	return {
		"version": 3.0,
		"completed": BAND_COMPLETED.duplicate(),
		"meters": {"sentiment": 40.0, "supervillained": 50.0, "grace": 70.0, "standing": 55.0},
		"flags": {},
		"book": {"marvels": ["THE GALLEYS", "THE GREAT SHIPS"], "items": ["THE WONDERS BOOK"], "values": [],
			"remembered": [], "shards": []},
		"band": band,
		"abilities": ["knight", "sermon"],
		"coins": 0.0,
		"playTime": 0.0,
		"savedAt": null,
		"notice": null,
	}


## band's `load(band)`: `localStorage.setItem('supervillained:story', JSON.stringify(save(band)))`, then
## `page.reload()` (`_reload_page`).
func _band_load(band: Dictionary) -> void:
	Storage.set_value(CampaignSave.KEY, _band_save(band))
	_reload_page()


## `page.reload()`, then the TS's waitForFunction(__sv.scene()) and 300 ms: the same page booted again over the storage
## it has (the save just written kept): a fresh StoryFlow's campaign (`state = loadCampaign()`: that save; no
## autopilot, no log, Zampano: main.ts at '' sets neither), the page's stream seeded again (a page of its own), the
## title (main.ts's `flow.toTitle()`). The settings stay as they are: the page's storage holds what the page had
## (nothing in the scenario changes a setting).
func _reload_page() -> void:
	pages += 1
	var story: StoryFlow = _story()
	story.state = CampaignSave.load_campaign()
	story.play_log.clear()
	story.autopilot = null
	story.play_as = "zampano"
	r.reseed()
	r.flow().to_title()
	r.step(1)
	wait(300)


## `const b = window.__sv.top(); b.turn(b.spreads - 1)`: the Book on top turned to its last spread (the band's page).
## False (a failure naming `what`) when the top is not the Book (the TS's call throws).
func _turn_to_band(what: String) -> bool:
	var t: SvScene = r.top()
	if not t is BookScene:
		return r.fail("screens: band: after %s the top scene is %s, not the Book (the TS throws)" % [what, r.top_kind()])
	var b: BookScene = t as BookScene
	b._turn(b.spreads - 1)
	return true


## `const p = window.__sv.top().band; p.press(p.play)`: PLAY (or STOP) on the Book's band page. False (a failure) when
## the top is not the Book.
func _press_play() -> bool:
	var t: SvScene = r.top()
	if not t is BookScene or (t as BookScene).band == null:
		return r.fail("screens: band: no band page on top (%s; the TS throws)" % r.top_kind())
	var p: BandPage = (t as BookScene).band
	p._press(p._play)
	return true


# --- story1 ----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `story1` (C1): Level 1 of the story (1.1 the bucket on his head, the walk to the ivy gate, the
## slap, under the gate): shots c1-bucket, c1-walk, c1-slap, c1-lawn, c1-gate.
func scenario_story1() -> bool:
	# The page at ?story=1.1, its storage cleared, 2600 ms.
	if not _open("?story=1.1"):
		return false
	_clear_storage()
	wait(2600)
	if not await shot("c1-bucket"):
		return false
	skip_to("WalkStep")
	# Part of the way: the ivy gate ahead, its name over it.
	# From the park by the sandpit: through the gap in the hedge, up the lawn's path, to the gate.
	joystick_walk([15.5, 12.5], 800)
	if not await shot("c1-walk"):
		return false
	joystick_walk([15.5, 12.5], 12000, 0.6)
	joystick_walk([12.5, 10.5], 6000, 0.6)
	joystick_walk("6", 12000)
	print("screens: story1: after walk %s" % JsJson.stringify(story_state()))
	# After the slap: Confusione's lines.
	wait(1200)
	if not await shot("c1-slap"):
		return false
	advance(2)
	wait(900)
	if not await shot("c1-lawn"):
		return false
	# "GO HOME": he goes through the ivy gate, under its arch (shot as he passes).
	for k: int in 40:
		var st: Variant = story_state()
		# (`st.sub`: undefined on a scene's name, a String.)
		if not st is Dictionary or (st as Dictionary)["sub"] != "1.1":
			break
		var p: Variant = (st as Dictionary)["player"]
		if p is Dictionary and float((p as Dictionary)["gy"]) < 6.85:
			break
		var kind: Variant = (st as Dictionary)["step"]
		if kind == "SayStep" or kind == "CardStep":
			advance(1, 250)
		else:
			wait(60)
	if not await shot("c1-gate"):
		return false
	print("screens: story1: end %s" % JsJson.stringify(story_state()))
	close_page()
	return true


# --- words -----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `words`: the period words coloured in the dialogue box (7.1: Niketas on the Romans):
## shot c7-period-words.
func scenario_words() -> bool:
	# The page at ?story=7.1, its storage cleared.
	if not _open("?story=7.1"):
		return false
	_clear_storage()
	# Skipped on (150 ms apart, at most 80 times) until the dialogue's line has a period word: Niketas's WE ROMANS (the TS's
	# THOSE OF THE WEST is no longer said: SV-Bowl prompt 08).
	for k: int in 80:
		var s: StoryScene = _scene()
		var line: String = s.dialogue._full if s != null and s.dialogue != null else ""
		if line.contains("WE ROMANS"):
			break
		if not _debug_skip("7.1's line on the Romans"):
			return false
		wait(150)
	wait(4500)
	if not await shot("c7-period-words"):
		return false
	close_page()
	return true


# --- levelend --------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `levelend`: the end of level 1 (1.5 skipped to its end): "You've been supervillained" over the
## frozen scene, then the Professor's card: shots c1-supervillained, c1-professor.
func scenario_levelend() -> bool:
	# The page at ?story=1.5 (no storage cleared here; `_open`: no autopilot, the query has no `auto`).
	if not _open("?story=1.5"):
		return false
	# The top skipped on (`debugSkip?.()`: a top with none left alone), 120 ms apart, at most 200 times, until the snap.
	for guard: int in 200:
		if r.top_kind() == "SupervillainedScene":
			break
		var t: SvScene = r.top()
		if t != null and t.has_method("debug_skip"):
			t.call("debug_skip")
		wait(120)
	wait(700)
	if not await shot("c1-supervillained"):
		return false
	# waitForFunction(the Professor's card, StoryCardScene, 15 s): a timeout throws.
	if not until(func() -> bool: return r.top_kind() == "StoryCardScene", 15000, "the Professor's card (StoryCardScene)"):
		return false
	wait(1200)
	if not await shot("c1-professor"):
		return false
	close_page()
	return true


# --- columns ----------------------------------------------------------------------------------------------------------

## 2.1's shorter way: the gap in the long wall seen from the road (c2-columns-gap), the first row from its mouth (c2-columns-row) and the same row a
## step aside as he comes up to it (c2-columns-step), the voices behind the court's door (c2-columns-door), into a column and the helmet drops
## (c2-columns-knock), the rows ahead when it is up again (c2-columns-on) and the way out by the hedge (c2-columns-hedge).
func scenario_columns() -> bool:
	if not open_game("?story=2.1"):
		return false
	skip_to("WalkStep")
	# [the way (reached within a tile: the stick's steps are longer than that), the shot at its end]
	var legs: Array[Array] = [
		[[[35.4, 32.6], [35.4, 30.2]], "c2-columns-gap"], [[[35.4, 28.4]], "c2-columns-row"], [[[34.6, 25.6]], "c2-columns-step"],
		[[[31.4, 22.0]], "c2-columns-door"], [[[30.0, 22.8]], "c2-columns-knock"], [[[28.8, 20.4]], "c2-columns-on"],
		[[[28.4, 18.8], [26.0, 17.4], [24.0, 15.6]], "c2-columns-hedge"],
	]
	for leg: Array in legs:
		for q: Array in leg[0]:
			joystick_walk(q, 4000, 1.0)
		if not await shot(str(leg[1])):
			return false
	close_page()
	return true


## The same lane before and after the dream. Capture the playable approaches on their
## actual cues so a change of walking speed cannot silently move a shot to the next beat.
func scenario_bowl() -> bool:
	if not _open("?story=1.3&auto=1"):
		return false
	var morning: StoryScene = _scene()
	var approach: WalkStep = morning.current as WalkStep
	if approach == null:
		return r.fail("1.3: expected the walk to the water")
	wait(500)
	if not await shot("c1-bowl-drink"):
		return false
	if not until(func() -> bool: return approach.w.data.has("covered"), 8000, "the first toll"):
		return false
	wait(300)
	if not await shot("c1-bowl-toll"):
		return false
	if not until(func() -> bool: return approach.w.data.has("clonged"), 5000, "Watson moves the bowl"):
		return false
	wait(150)
	if not await shot("c1-bowl-clong"):
		return false
	close_page()

	if not _open("?story=8.3&auto=1"):
		return false
	var home: StoryScene = _scene()
	var lane: WalkStep = home.current as WalkStep
	if lane == null:
		return r.fail("8.3: expected the walk back to the water")
	if not until(func() -> bool: return lane.w.data.has("demandT"), 15000, "the second toll"):
		return false
	wait(300)
	if not await shot("c8-bowl-toll"):
		return false
	if not until(func() -> bool: return home.player.state == "eat", 15000, "Zampano drinks"):
		return false
	wait(350)
	if not await shot("c8-bowl-drink"):
		return false
	wait(int(Ch8.DRINK_TIME * 1000))
	if not await shot("c8-bowl-open"):
		return false
	close_page()

	# Only the long errand is skipped. PUSH, the unanswered question and the next
	# dog's walk to the rim all play at their usual speed on the reloaded stage.
	if not _open("?story=8.4&auto=1"):
		return false
	var gate: StoryScene = _scene()
	if not until(func() -> bool: return gate.current is WalkStep, 10000, "the long way round"):
		return false
	gate.debug_skip()
	var drinking: Callable = func() -> bool:
		var dog: Actor = gate.actors.get("dog")
		return dog != null and dog._emote_anim == "eat" and dog._emote_left > 0
	if not until(drinking, 30000, "a second dog drinks at the gate"):
		return false
	wait(450)
	if not await shot("c8-bowl-next"):
		return false
	close_page()
	return true


## 2.2's vow, one place after the other (the autopilot on the way, the stick in the ring): the tents as Fulk speaks (c2-vow-tents), heard there
## (c2-vow-heard), the joust in his pause, the ring lit (c2-vow-joust), before Fulk (c2-vow-fulk) and the crowd turned (c2-vow-crowd).
func scenario_vow() -> bool:
	if not _open("?story=2.2&auto=1&skill=1"):
		return false
	var scene: StoryScene = r.top() as StoryScene
	if not until(func() -> bool: return scene.current is WalkStep, 60000, "the vow"):
		return false
	var walk: WalkStep = scene.current as WalkStep
	var pilot: Autopilot = scene.pilot
	# [the shot in the ring, in a pause or not, the one after the vow]
	var shots: Array[Array] = [["c2-vow-tents", false, "c2-vow-heard"], ["c2-vow-joust", true, ""], ["c2-vow-fulk", false, "c2-vow-crowd"]]
	for n: int in shots.size():
		var at: SvProjection.Vec2 = Ch2.VOW_PLACES[n]["at"]
		if not until(func() -> bool: return JsMath.hypot(at.x - scene.player.gx, at.y - scene.player.gy) < 4.5, 60000, str(shots[n][0])):
			return false
		# (Aside in the ring, off the pilot's hands.)
		scene.pilot = null
		scene.game.input.override = null
		joystick_walk([at.x, at.y], 4000, 1.2)
		if not until(func() -> bool: return walk.w.data["lull"] == shots[n][1], 8000, "his pause"):
			return false
		wait(200)
		if not await shot(str(shots[n][0])):
			return false
		scene.pilot = pilot
		var sent: float = float(scene.state["meters"]["sentiment"])
		if not until(func() -> bool: return float(scene.state["meters"]["sentiment"]) > sent, 12000, "the vow heard"):
			return false
		if str(shots[n][2]) != "":
			scene.pilot = null
			scene.game.input.override = SvInput.Override.new(0.0, 0.0)
			wait(1500 if n == 0 else 1400)
			if not await shot(str(shots[n][2])):
				return false
			scene.pilot = pilot
	close_page()
	return true


## The walks behind a leader who waits when he is left behind, Zampano out of his sight: [the shot, the sub-level, the walk's objective, the
## leader, how long the autopilot follows first (ms; -1: until he is behind the house of c3-follow-house), where Zampano is then]. The arrow
## and his name at the view's edge; and in Venice his name over the house he waits behind.
const FOLLOWS: Array[Array] = [
	["c1-follow", "1.2", "FOLLOW YOUR FATHER.", "prof", 0, [22.5, 12.5]],
	["c2-follow", "2.3", "FOLLOW PIERRE TO VENICE.", "pierre", 2500, [10.5, 28.5]],
	["c3-follow", "3.1", "FOLLOW PIERRE.", "sbrim", 3000, [21.5, 34.5]],
	["c3-follow-house", "3.1", "FOLLOW PIERRE.", "sbrim", -1, [4.0, 40.2]],
	["c3-follow-seller", "3.4", "FOLLOW THE BREAD SELLER. STAY HIDDEN.", "seller", 12000, [60.5, 32.5]],
	["c5-follow", "5.2", "FOLLOW THE RED CLOTH FROM THE HOUSE TO THE COMMON PILE.", "porter", 0, [2.5, 28.5]],
	["c7-follow", "7.2", "FOLLOW THE DOGE'S BANNER ASHORE.", "doge", 6000, [22.5, 30.5]],
]


func scenario_follow() -> bool:
	for f: Array in FOLLOWS:
		if not _open("?story=%s&auto=1&skill=1" % f[1]):
			return false
		var scene: StoryScene = r.top() as StoryScene
		var walks: Callable = func() -> bool:
			return scene.current is WalkStep and str((scene.current as WalkStep)._def.get("objective")) == str(f[2])
		if not until(walks, 200000, "%s's walk" % f[1]):
			return false
		var a: Actor = scene.actor(str(f[3]))
		if int(f[4]) >= 0:
			wait(int(f[4]))
		elif not until(func() -> bool: return a.gy > 44.0, 60000, "the house"):
			return false
		scene.pilot = null
		scene.game.input.override = SvInput.Override.new(0.0, 0.0)
		scene.player.set_grid_position(f[5][0], f[5][1])
		scene.world.snap_camera()
		wait(1700)
		if not await shot(str(f[0])):
			return false
	close_page()
	return true


## 6.3's walk behind Pierre, played by the autopilot: his men on the shore (c6-men-shore), one called (c6-men-called) and why they want to
## stay (c6-men-why), the line behind him along the lagoon (c6-men-line), one who turns back (c6-men-astray), the wood (c6-men-wood), two
## who turn back at once (c6-men-two), and the camp as the leaders kneel (c6-men-camp).
func scenario_stragglers() -> bool:
	if not _open("?story=6.3&auto=1&skill=1"):
		return false
	var scene: StoryScene = r.top() as StoryScene
	if not until(func() -> bool: return scene.actors.has("barefoot"), 60000, "Pierre's men"):
		return false
	var men: Stragglers = (scene.current as WalkStep).w.data["stragglers"]
	var pilot: Autopilot = scene.pilot
	# [the shot, what the game is at when it is taken, ms after it, the autopilot off meanwhile]
	var shots: Array[Array] = [
		["c6-men-shore", func() -> bool: return men.stop == 0, 2400, true],
		["c6-men-called", func() -> bool: return men.line.size() >= 1, 300, false],
		["c6-men-why", func() -> bool: return men.line.size() >= 3, 300, false],
		["c6-men-line", func() -> bool: return men.stop < 0 and scene.actor("pierre").gy < 18.0, 0, false],
		["c6-men-astray", func() -> bool: return men.astray() != null, 1500, true],
		["c6-men-wood", func() -> bool: return men.stop == 1 and men.line.size() == 5, 300, false],
		["c6-men-two", func() -> bool: return men.fetched == 2 and men.astray() != null, 1500, true],
		["c6-men-camp", func() -> bool: return scene.current is CardSteps.CardStep and scene.actors.has("l1"), 900, false],
	]
	for q: Array in shots:
		if not until(q[1], 60000, str(q[0])):
			return false
		if bool(q[3]):
			scene.pilot = null
			scene.game.input.override = SvInput.Override.new(0.0, 0.0)
		wait(int(q[2]))
		if not await shot(str(q[0])):
			return false
		scene.pilot = pilot
	close_page()
	return true
