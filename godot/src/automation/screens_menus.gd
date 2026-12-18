## New, no TS twin: the menus and the saved story (progress, COUCH, the save migrations, GLOSSARY, CONTROLS) scenarios for the screens runner (phase 15; ScreensRunner.TS_SCENARIOS): each a method
## `scenario_<name>` playing the TS scenario of that name recipe for recipe in the ScreensPage vocabulary, its shots named
## as the TS's files. Loaded by its path only when one of its scenarios runs (no class_name).
##
## The TS writes its saves into localStorage after the page has opened (`page.evaluate(... localStorage.setItem ...)`),
## then calls `__sv.flow.toTitle()`: here Storage.set_value on the run's storage (the keys without the TS's
## "supervillained:" prefix: CampaignSave.KEY "story", "records"), then Flow.to_title. `localStorage.clear()` empties the
## run's storage folder. The TS's own `Date.now()` (Node's clock, for a save's `savedAt`) is the campaign's clock here
## (CampaignSave.date_now: the harness's FIXED_NOW under every runner), the one COUCH reads.
extends ScreensPage


# --- progress -----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs's `progress` (P: a campaign in progress: the sub-level picker, the book with icons, a costly
## choice, the pause menu): shots p-title, p-options, p-story-menu, p-chapter, p-costly-choice, p-pause, p-book,
## p-book-2, p-ending.
func scenario_progress() -> bool:
	var state: Dictionary = {
		"version": 3.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "3.1", "3.2", "3.3", "3.4", "4.1", "4.2",
			"4.3"],
		"meters": {"sentiment": 6.0, "supervillained": 30.0, "grace": 75.0, "standing": 50.0},
		"flags": {},
		"book": {
			"marvels": ["THE HORSE TRANSPORTS", "THE GALLEYS", "THE GREAT SHIPS", "THE FLEET LEAVING VENICE"],
			"items": ["THE WONDERS BOOK"],
			"values": [],
			"remembered": ["THERE WAS A SHIP, AND IT WAS SINGING."],
			"shards": ["COURAGE: GO ON, EVEN TREMBLING", "WISDOM: ASK IF IT IS PRUDENT"],
		},
		"abilities": ["knight", "sermon"],
		"coins": 0.0,
		"playTime": 0.0,
		"savedAt": null,
		"notice": null,
		# The knight's kit found in the errands so far (one missed, 3.2's surcoat) and the treats.
		"kit": {"found": ["pennon", "spurs", "lance", "saddle", "coif"]},
		"belly": {"treats": 212.0, "poops": 7.0, "shooed": 3.0, "digestion": 40.0},
	}
	if not open_game(""):
		return false
	# localStorage.setItem('supervillained:story', JSON.stringify(st)).
	Storage.set_value(CampaignSave.KEY, state)
	# The title with a saved story: CONTINUE shows where it goes; then OPTIONS.
	var f: Flow = _full_flow()
	if f == null:
		return false
	f.to_title()
	wait(1600)
	if not await shot("p-title"):
		return false
	# CONTINUE is selected; OPTIONS is two rows down (COUCH between them).
	for k: int in 2:
		key_press("ArrowDown")
		wait(80)
	key_press("Enter")
	wait(700)
	if not await shot("p-options"):
		return false
	var story: StoryFlow = _story()
	if story == null:
		return false
	story.open_menu()
	wait(700)
	if not await shot("p-story-menu"):
		return false
	# Story menu → level 5 (CONTINUE, 1, 2, 3, 4, 5): the sub-level picker.
	for k: int in 5:
		key_press("ArrowDown")
		wait(80)
	key_press("Enter")
	wait(1400)
	if not await shot("p-chapter"):
		return false
	# 5.1 with little Sentiment: speaking up is locked.
	story.debug_play("5.1")
	wait(300)
	skip_to("AskStep")
	wait(1500)
	if not await shot("p-costly-choice"):
		return false
	key_press("Escape")
	wait(500)
	if not await shot("p-pause"):
		return false
	# Pause: RESUME, RESTART, SKIP, BOOK.
	for k: int in 3:
		key_press("ArrowDown")
		wait(80)
	key_press("Enter")
	wait(600)
	if not await shot("p-book"):
		return false
	key_press("Enter")
	wait(400)
	if not await shot("p-book-2"):
		return false
	# The ending card with the Grace and Standing lines (StoryFlow's private `showEnding`, called by the page as the TS
	# page calls it).
	story._show_ending()
	wait(800)
	if not await shot("p-ending"):
		return false
	close_page()
	return true


# --- couch --------------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs's `couch`: COUCH over the title, once with a saved story and a Green Zone record (p-couch),
## once on an empty storage (p-couch-new), each on a page of its own.
func scenario_couch() -> bool:
	var ids: Array = ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "3.1", "3.2", "3.3", "3.4", "4.1", "4.2",
		"4.3"]
	var story: Dictionary = {
		"version": 3.0,
		"completed": ids,
		"meters": {"sentiment": 45.0, "supervillained": 64.0, "grace": 59.0, "standing": 55.0},
		"flags": {},
		"book": {"marvels": ["a", "b", "c", "d", "e"], "items": ["x", "y"], "values": ["v1", "v2", "v3"], "remembered": [],
			"shards": ["s"]},
		"abilities": ["knight"],
		"coins": 120.0,
		"playTime": 3905.0,
		# Date.now() - 3600e3: an hour before the campaign's clock.
		"savedAt": CampaignSave.date_now() - 3600000.0,
		"notice": null,
	}
	for page: Array in [["p-couch", story], ["p-couch-new", null]]:
		var shot_name: String = page[0]
		var save: Variant = page[1]
		if not open_game(""):
			return false
		if save != null:
			Storage.set_value(CampaignSave.KEY, save)
			Storage.set_value("records", {"level1": {"score": 4280.0, "stars": 5.0, "time": 41.0}})
		else:
			# localStorage.clear().
			Runner._clear_dir(Storage.dir)
		var f: Flow = _full_flow()
		if f == null:
			return false
		f.to_title()
		wait(1200)
		# window.__sv.top().actions.couch().
		var open_couch: Callable = r.top_action("couch")
		if not open_couch.is_valid():
			return r.fail("the title (%s) has no actions.couch" % r.top_kind())
		open_couch.call()
		wait(500)
		if not await shot(shot_name):
			return false
		close_page()
	return true


# --- migration ----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs's `migration`: a save from before the Fourth Crusade rewrite (version 1): CONTINUE shows the
## one-time notice, then the story resumes. Shots p-migrated-title, p-migrated-notice, p-migrated-continue; the save
## and its backup as the migration left them printed (`migrated:`), and the scene after the notice (`after notice:`).
func scenario_migration() -> bool:
	var v1: Dictionary = {
		"version": 1.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "2.5", "3.1"],
		"meters": {"commozione": 45.0, "supervillain": 60.0, "grace": 50.0, "standing": 55.0},
		"flags": {"pawOffered": true},
		"book": {"marvels": ["THE DROMONS"], "items": ["A RELIC"], "values": ["Forms matter"], "remembered": [],
			"shards": ["A FLEET BOUGHT ON CREDIT"]},
		"abilities": ["cross", "knight", "sermon"],
		"coins": 40.0,
		"playTime": 2400.0,
		# Date.now() - 86400e3: a day before the campaign's clock.
		"savedAt": CampaignSave.date_now() - 86400000.0,
	}
	if not open_game(""):
		return false
	# localStorage.clear(), the old save set, then the title (in one evaluate).
	Runner._clear_dir(Storage.dir)
	Storage.set_value(CampaignSave.KEY, v1)
	var f: Flow = _full_flow()
	if f == null:
		return false
	f.to_title()
	wait(1400)
	if not await shot("p-migrated-title"):
		return false
	var story: StoryFlow = _story()
	if story == null:
		return false
	story.continue_game()
	wait(1400)
	if not await shot("p-migrated-notice"):
		return false
	var saved_story: Variant = Storage.get_value(CampaignSave.KEY, null)
	var saved_backup: Variant = Storage.get_value(CampaignSave.V1_BACKUP_KEY, null)
	if not saved_story is Dictionary:
		# The TS reads `saved.story.version` of what it parsed: a missing save throws there.
		return r.fail("no saved story after the migration (%s)" % JsJson.stringify(saved_story))
	var st: Dictionary = saved_story
	var report: Dictionary = _picked(st, ["version", "completed", "notice", "abilities"])
	# `saved.backup?.version`: left out of the JSON when there is no backup (undefined).
	if saved_backup is Dictionary and (saved_backup as Dictionary).has("version"):
		report["backupVersion"] = (saved_backup as Dictionary)["version"]
	print("migrated: " + JsJson.stringify(report))
	key_press("Enter")
	wait(1600)
	print("after notice: " + r.top_kind())
	if not await shot("p-migrated-continue"):
		return false
	close_page()
	return true


# --- migration2 ---------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs's `migration2`: a save from before Level 1 was rewritten (version 2): the one-time notice,
## then 1.2 to replay. Shot p-migrated2-notice; the save as the migration left it printed (`migrated v2:`).
func scenario_migration2() -> bool:
	var v2: Dictionary = {
		"version": 2.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "3.1"],
		"meters": {"commozione": 33.0, "supervillain": 41.0, "grace": 64.0, "standing": 47.0},
		"flags": {"pawOffered": true, "santinaBall": "performed"},
		"book": {"marvels": ["THE GALLEYS"], "items": ["MERAVIGLIA, THE BOOK OF MARVELS"], "values": [],
			"remembered": ["AND A DOG DREAMS LECTURES."], "shards": ["A FLEET BOUGHT ON CREDIT"]},
		"abilities": ["cross", "knight"],
		"coins": 21.0,
		"playTime": 5400.0,
		# Date.now() - 86400e3: a day before the campaign's clock.
		"savedAt": CampaignSave.date_now() - 86400000.0,
		"notice": null,
	}
	if not open_game(""):
		return false
	# localStorage.clear(), the old save set, then the title (in one evaluate).
	Runner._clear_dir(Storage.dir)
	Storage.set_value(CampaignSave.KEY, v2)
	var f: Flow = _full_flow()
	if f == null:
		return false
	f.to_title()
	wait(1400)
	var story: StoryFlow = _story()
	if story == null:
		return false
	story.continue_game()
	wait(1400)
	if not await shot("p-migrated2-notice"):
		return false
	var saved: Variant = Storage.get_value(CampaignSave.KEY, null)
	if not saved is Dictionary or not (saved as Dictionary).get("book") is Dictionary:
		# The TS reads `saved.version` and `saved.book.items` of what it parsed: a missing save throws there.
		return r.fail("no saved story after the migration (%s)" % JsJson.stringify(saved))
	var st: Dictionary = saved
	var report: Dictionary = _picked(st, ["version", "completed", "meters", "abilities"])
	var book: Dictionary = st["book"]
	if book.has("items"):
		report["items"] = book["items"]
	print("migrated v2: " + JsJson.stringify(report))
	close_page()
	return true


# --- glossary -----------------------------------------------------------------------------------------------------------

## The glossary's pages the TS turns to and shoots: [the key, the shot's word (p-glossary-<word>) or "" for none].
const GLOSSARY_KEYS: Array[Array] = [["ArrowRight", "crusader"], ["ArrowRight", "knight"], ["ArrowRight", "journey"],
	["ArrowRight", "courage"], ["ArrowLeft", ""], ["ArrowLeft", ""], ["ArrowLeft", ""], ["ArrowLeft", ""],
	["ArrowLeft", "seeing"]]


## scripts/screenshot.mjs's `glossary`: the title's GLOSSARY card (the ring around the verb drawn), and the publisher
## link. Shots p-glossary, p-glossary-crusader, -knight, -journey, -courage, -seeing; then the card closed and the
## title's SUPERVOID.CODE tapped, the scene on top and the links opened printed (`top: ... opened: [...]`).
## The TS stubs `window.open` (Native.openUrl's call in a browser) to record the link instead of opening it: here the
## title's `actions.publisher` (WalkFlow._publisher: a click, then Native.open_url, which would start the system's
## browser) is swapped for the same click and the link recorded.
func scenario_glossary() -> bool:
	if not open_game(""):
		return false
	var opened: Array[String] = []
	var title: TitleScene = r.top() as TitleScene
	if title == null:
		return r.fail("the page did not open on the title (%s)" % r.top_kind())
	var g: Game = game
	title.actions["publisher"] = func() -> void:
		g.audio.play("click")
		opened.append(Config.TITLE.PUBLISHER_URL)
	wait(1500)
	# window.__sv.top().actions.glossary().
	var open_glossary: Callable = r.top_action("glossary")
	if not open_glossary.is_valid():
		return r.fail("the title (%s) has no actions.glossary" % r.top_kind())
	open_glossary.call()
	wait(1400)
	if not await shot("p-glossary"):
		return false
	# The crusade's three words (after Barbero), then the first and the last words about bullying.
	for kn: Array in GLOSSARY_KEYS:
		var key: String = kn[0]
		var word: String = kn[1]
		key_press(key)
		wait(1100 if word != "" else 120)
		if word != "" and not await shot("p-glossary-" + word):
			return false
	key_press("Enter")  # closes it
	wait(400)
	# The footer, wherever the canvas sits in the window (letterboxed on a 4:3 window held sideways): its logical place
	# (the doubles the title set, `footer.x`, `footer.y`) in window px.
	var top_title: TitleScene = r.top() as TitleScene
	if top_title == null:
		# The TS reads `__sv.top().footer.x`: another scene on top throws there.
		return r.fail("the glossary did not close onto the title (%s)" % r.top_kind())
	tap(window_x(top_title._footer_x), window_y(top_title._footer_y - 3))
	wait(300)
	print("top: %s opened: %s" % [r.top_kind(), JsJson.stringify(opened)])
	close_page()
	return true


# --- controls -----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs's `controls`: OPTIONS from the title (p-options), then CONTROLS by its row (p-controls); the
## scene on top printed (`top:`).
func scenario_controls() -> bool:
	if not open_game(""):
		return false
	# localStorage.clear().
	Runner._clear_dir(Storage.dir)
	wait(1200)
	# window.__sv.top().actions.options().
	var open_options: Callable = r.top_action("options")
	if not open_options.is_valid():
		return r.fail("the title (%s) has no actions.options" % r.top_kind())
	open_options.call()
	wait(500)
	if not await shot("p-options"):
		return false
	# menu.rows.find((r) => r.text.text === 'CONTROLS' || String(r.item.label) === 'CONTROLS').item.action(): the TS's
	# PixelText has no `text` member (undefined), so the row is the one whose item's label is the text CONTROLS.
	var row: SvMenuButton = _row_labelled(r.top_menu(), "CONTROLS")
	if row == null:
		# The TS reads `.item` of undefined there: a TypeError.
		return r.fail("OPTIONS (%s) has no CONTROLS row (%s)" % [r.top_kind(), ", ".join(Runner.row_labels(r.top_menu()))])
	row.item.action.call()
	wait(600)
	if not await shot("p-controls"):
		return false
	print("top: " + r.top_kind())
	close_page()
	return true


# --- helpers ------------------------------------------------------------------------------------------------------------

## `__sv.flow` as the full game's Flow (toTitle), or null and a failure.
func _full_flow() -> Flow:
	var f: Flow = r.flow() as Flow
	if f == null:
		r.fail("no full game's flow (%s): these scenarios are the full game's" % r.top_kind())
	return f


## `__sv.flow.story` (StoryFlow), or null and a failure.
func _story() -> StoryFlow:
	var s: StoryFlow = r.game_story() as StoryFlow
	if s == null:
		r.fail("no story flow (__sv.flow.story)")
	return s


## `{ k1: d.k1, k2: d.k2, ... }` as JSON.stringify writes it: the keys `keys` of `d` in that order, a key `d` lacks
## (undefined in the TS) left out, one holding null kept.
static func _picked(d: Dictionary, keys: Array[String]) -> Dictionary:
	var out: Dictionary = {}
	for k: String in keys:
		if d.has(k):
			out[k] = d[k]
	return out


## The first row of `menu` (a Menu) whose item's label is the text `label` (`String(r.item.label) === label`: a label
## given as a function is its source text in the TS, never a menu label), or null.
static func _row_labelled(menu: Object, label: String) -> SvMenuButton:
	var m: Menu = menu as Menu
	if m == null:
		return null
	for row: SvMenuButton in m.rows:
		if row.item.label is String and row.item.label == label:
			return row
	return null
