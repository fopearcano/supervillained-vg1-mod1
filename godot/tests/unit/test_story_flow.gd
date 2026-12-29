extends TestCase
## Godot-only (phase 09; phase 07's test of the stand-in, test_story_play.gd, rewritten for the real flow): the TS has no
## test of src/core/flow/storyFlow.ts, so its behaviour is checked here statement by statement against the TS, end to end
## on the real screens: godot/src/core/flow/story_flow.gd (StoryFlow) made by a Flow (flow.gd) as the full game's entry
## makes them, on a Game built headless outside the tree (Storage in a scratch folder, a 400 x 860 window, the campaign's
## clock the harness's, the audio engine a SoundLog that writes down the sounds and the tracks asked for). With it the
## story's automation (the TS's `?story=` and `?auto=` of main.ts, StoryFlow's `debugPlay`, `debugReset`,
## `debugSkipCurrent` and `log`, `__sv.storyIds()`, scripts/godot/ts_trace.mjs's story lines): Sv's story members
## (sv.gd), MainGame.autopilot_policy, DEBUG > PLAY SCENE (debug_menu.gd) and the trace runner's story line (trace.gd).
## The chapters are a test's own while it runs (put back after): small test levels whose sub-levels wait a moment (and
## apply an effect, find an instrument, the radiator and a kit piece), the TS's eight levels without scripts
## (StoryChaptersFixture) where only cards and menus are shown, levels 1 to 7 as ported where the TS's ids matter, and DEBUG >
## STORY UI's development sub-level ("UI").
## - the constructor: the story's music, the band's and the beat games' sounds added to the audio engine;
## - every card's tap and the snap's end: StoryFlow's glitch (its sound, half a second, flash 0.6), the card or the snap
##   on top until its midpoint;
## - has_progress and next_label read the save (the title's CONTINUE label from them); the title's COUCH and GLOSSARY
##   (a click, over the title); OPTIONS' DIFFICULTY (this visit's), TEXT and WONDERS BOOK (Flow.moreOptions);
## - new_game: a fresh campaign, saved; the Green Zone walk's card (one page: its level and the walk); its tap's glitch;
##   the walk through Flow.play_green_zone (the briefing over the frozen walk); its SKIP SCENE: every loop stopped, a
##   click, coins and time to the story (add_walk), 1.0 complete, 1.1's card at the next glitch's midpoint;
## - continue_game: a version-1 and a version-2 save's notice (one card, cleared and saved, the old save kept aside),
##   then the next unfinished sub-level; everything done: the menu; the level's first: its level card, then its card;
## - open_menu: the save reloaded, StoryMenuScene with the TS's rows (CONTINUE once something is played; a level open when
##   it is level 1 or the previous one is complete); its rows: a locked level ("empty"), a level's screen, CONTINUE, the
##   Book, BACK and Android Back (the title); a notice first when the save has one;
## - a level's screen: a finished sub-level is a replay (its card says REPLAY, its attempt never committed: only new band
##   instruments, the radiator and kit pieces are merged and saved, nothing saved when nothing is new; back to the level's
##   screen); the next one is no replay; a replay of the Green Zone walk keeps nothing of it (add_walk); a replay's
##   pause keeps no time, its QUIT TO TITLE nothing, and CONTINUE, NEW GAME and the menu's CONTINUE after it are no
##   replays;
## - start_sub: an attempt (a copy), the level's music, restarted, play_as, the pilot seeded the policy's seed (1 when
##   none) + the log's length; cards in order (level card, card, scene); the autopilot sees no cards;
## - the end of a sub-level: committed, marked complete, saved; the next one of its level at a glitch's midpoint; the end
##   of a level: the intro music at once, the "You've been supervillained" snap over the frozen scene (menus over it
##   closed first), the Professor's card, the next level's card; after the last ported sub-level the development card NOT
##   PORTED YET (a debug build), then the menu; where every level is ported (eight test levels), the ending's card, then
##   the menu;
## - the pause: controls suspended, a click, the music ducked, the time kept and saved, the scene frozen; RESUME, Android
##   Back, Escape and MENU resume; RESTART SCENE, SKIP SCENE, QUIT TO TITLE ask first (NO selected; NO and Back close the
##   question); YES restarts (restarted, the time kept, the attempt dropped), skips (the running step settled, then
##   committed), quits to the title (the time kept, the rest dropped); SOUND, TEXT, CONTROLS; the Book over the pause
##   with the attempt's state;
## - add_walk: coins (not NaN or 0) and play time (never less), saved; nothing during a replay;
## - the autopilot: no cards, the sub-levels chained at a glitch's midpoint, each logged with the TS's keys in order (the
##   Green Zone walk logged and passed), each pilot seeded 1 + the log's length, the forage after the scene and a copy
##   of the meters; after the last sub-level the ending logged and its card (since phase 14 on any chapter list, as the
##   TS); debug_skip_current settles the running step, gives up (logged skipped) and goes on; debug_reset
##   gives a fresh saved campaign and an empty log;
## - debug_play: the level's music, an attempt replacing the stack, "UI"; an unknown id: the menu, a warning naming it;
## - story_ids, Sv (play_story, scene()), MainGame.autopilot_policy (main.ts's cases), DEBUG > PLAY SCENE (the ported
##   sub-levels, a pick played at a glitch's midpoint, its MENU the story's pause, 1.0 the walk with its briefing), the
##   trace's story line (ts_trace.mjs's keys and values).

const SCRATCH: String = "user://test-storage/story-flow/"
## The figures and portraits DEBUG > STORY UI's sub-level shows.
const CAST: Array[String] = ["zampano", "watson", "confusione", "professor", "bagnaskizMarshal"]
## (The Book is told by its kind, "BookScene": story_flow.gd loads book_scene.gd by path, its TEMP.)
## Level 1's sub-levels (the ported ones and the TS's).
const LEVEL_1: Array[String] = ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5"]


## The audio engine with what it is asked to play written down: the sounds by name, the tracks of play_track.
class SoundLog extends AudioEngine:
	var sounds: Array[String] = []
	var tracks: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		sounds.append(sound_name)
		return super.play(sound_name, opts)

	func play_track(track: String) -> void:
		tracks.append(track)
		super.play_track(track)


## The warnings logged while it is added (OS.add_logger): the test runner prints warnings and counts none.
class WarningLog extends Logger:
	var warnings: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			warnings.append(code + rationale)

	func _log_message(_message: String, _error: bool) -> void:
		pass


## A step that runs until something ends it and, settled (SKIP SCENE, debug_skip_current: StoryScene.settle), gives
## Grace +5, as a mini-game applies the result it holds back until its end.
class SettleStep extends Step:
	func update(_dt: float, _ctx: StoryScene) -> String:
		return "running"

	func settle(ctx: StoryScene) -> void:
		ctx.apply({"grace": 5.0})


var _bank_was: String = ""
## Every scene that was on the stack during the test (taken off inside glitches, their roots queued: freed in `_end`).
var _seen: Dictionary = {}
var _chapters_was: Array[CampaignTypes.ChapterDef] = []
## The flow and its story, as main_game.gd makes them (the story: `_flow.story`).
var _flow: Flow = null
var _sounds: SoundLog = null
var _audio_was: AudioEngine = null


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


## A Game, its Flow and the Flow's StoryFlow, with `chapters` in Chapters.CHAPTERS while the test runs (none given: level
## 1 as ported).
func _begin(chapters: Array[CampaignTypes.ChapterDef] = []) -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
	Build.ensure_characters(CAST)
	CampaignSave.clock = func() -> float: return Runner.FIXED_NOW
	_chapters_was = Chapters.CHAPTERS
	if not chapters.is_empty():
		Chapters.CHAPTERS = chapters
	SvRandom.seed(1)
	var game: Game = Game.new()
	_audio_was = game.audio
	_sounds = SoundLog.new(game.settings)
	game.audio = _sounds
	_seen = {}
	var was: Callable = game.scenes.on_change
	var seen: Dictionary = _seen
	game.scenes.on_change = func() -> void:
		if not was.is_null():
			was.call()
		for sc: SvScene in game.scenes.all:
			seen[sc] = true
	_flow = Flow.new(game)
	return game


func _end(game: Game) -> void:
	game.input.override = null
	while game.scenes.top != null:
		var s: SvScene = game.scenes.top
		game.scenes.pop()
		_seen[s] = true
	_free_seen()
	game.audio = _audio_was
	_sounds.free()
	_sounds = null
	_audio_was = null
	game.free()
	_flow = null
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


## The scenes seen, freed (in a function of its own: a loop's variable holds its last value until the function returns).
func _free_seen() -> void:
	for s: SvScene in _seen:
		_free_scene(s)
	_seen = {}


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
	if s is StoryCardScene:
		for c: Node in (s as StoryCardScene).page_root.get_children():
			if c.is_queued_for_deletion():
				c.free()
	if is_instance_valid(s.root):
		s.root.free()


static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


# ------------------------------------------------------------------ chapters

## A test sub-level whose script runs `extra` first (when given), then waits `seconds`.
static func _sub(id: String, title: String, seconds: float, extra: Callable = Callable()) -> CampaignTypes.SubLevelDef:
	var script_fn: Callable = func() -> Array[Step]:
		var steps: Array[Step] = []
		if extra.is_valid():
			steps.append(S.call_fn(extra))
		steps.append(S.wait(seconds))
		return steps
	return CampaignTypes.SubLevelDef.new(id, title, "WHAT HAPPENS IN %s." % id, "", script_fn)


## The Green Zone walk as a sub-level (`greenZone: 1`).
static func _walk_sub(id: String) -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(id, "THE WALK", "THE WALK IN THE PARK.", "", Callable(), 1)


## A test level: `number`, its sub-levels; level 1's palette, level 1's music for level 1, `levelN`'s for the others.
static func _chapter(number: int, subs: Array[CampaignTypes.SubLevelDef]) -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = number
	ch.title = "TEST %d" % number
	ch.intro = "THE TEST LEVEL %d." % number
	ch.cast = ""
	ch.theme = "greenzone"
	ch.music = "greenzone" if number == 1 else "level%d" % number
	ch.professor = {"text": "THE PROFESSOR AFTER LEVEL %d." % number}
	ch.sub_levels = subs
	return ch


## Phase 07's test level: T.0 (the Green Zone walk), T.1 and T.2 waiting `first` and `second` seconds.
static func _test_chapter(first: float = 0.5, second: float = 0.25) -> CampaignTypes.ChapterDef:
	var subs: Array[CampaignTypes.SubLevelDef] = [_walk_sub("T.0"), _sub("T.1", "THE FIRST OF TWO TESTS", first),
		_sub("T.2", "THE SECOND", second)]
	return _chapter(1, subs)


## What 1.1 of `_two_levels` does: Supervillained +3, the echo bucket, the radiator and the pennon found.
static func _finds(ctx: StoryScene) -> void:
	ctx.apply({"supervillained": 3.0})
	CampaignBand.find_instrument(ctx.state, "echo-bucket")
	(ctx.state["band"] as Dictionary)["radiator"] = true
	Kit.find_piece(ctx.state, "pennon")


## Two test levels: 1.1 (`_finds`, then `wait` seconds), 1.2; 2.1, 2.2 (each `wait` seconds).
static func _two_levels(wait: float = 0.1) -> Array[CampaignTypes.ChapterDef]:
	var finds: Callable = func(ctx: StoryScene) -> void: _finds(ctx)
	var one: Array[CampaignTypes.SubLevelDef] = [_sub("1.1", "THE FINDS", wait, finds), _sub("1.2", "THE WAIT", wait)]
	var two: Array[CampaignTypes.SubLevelDef] = [_sub("2.1", "THE NEXT LEVEL", wait), _sub("2.2", "ITS SECOND", wait)]
	var out: Array[CampaignTypes.ChapterDef] = [_chapter(1, one), _chapter(2, two)]
	return out


## Eight test levels (as many as the game's), one sub-level each, N.1, waiting `wait` seconds.
static func _eight_levels(wait: float = 0.1) -> Array[CampaignTypes.ChapterDef]:
	var out: Array[CampaignTypes.ChapterDef] = []
	for n: int in range(1, 9):
		var subs: Array[CampaignTypes.SubLevelDef] = [_sub("%d.1" % n, "SCENE %d" % n, wait)]
		out.append(_chapter(n, subs))
	return out


## Every sub-level id of the chapters in Chapters.CHAPTERS, in order.
static func _all_ids() -> Array:
	var out: Array = []
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for s: CampaignTypes.SubLevelDef in ch.sub_levels:
			out.append(s.id)
	return out


## The chapter of `id` and the sub-level, as [chapter, sub].
static func _find(id: String) -> Array:
	var found: Variant = Chapters.find_sub_level(id)
	var ch: CampaignTypes.ChapterDef = (found as Dictionary)["chapter"]
	return [ch, ch.sub_levels[int((found as Dictionary)["index"])]]


# ------------------------------------------------------------------ saves

## A campaign with `completed` and the keys of `over`, saved (at the clock's time); returned.
static func _save(completed: Array, over: Dictionary = {}) -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	s["completed"] = completed.duplicate()
	s.merge(over, true)
	CampaignSave.save_campaign(s)
	return s


static func _saved() -> Variant:
	return Storage.get_value(CampaignSave.KEY, null)


static func _fresh_saved() -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	s["savedAt"] = Runner.FIXED_NOW
	return s


## A version-1 save (the anthology dream) as the game wrote it (tests/campaign.test.ts's v1Save).
static func _v1_save() -> Dictionary:
	return {
		"version": 1.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "2.5", "3.1", "6.4", "7.8"],
		"meters": {"commozione": 55.0, "supervillain": 70.0, "grace": 30.0, "standing": 80.0},
		"flags": {"pawOffered": true, "longWay": false, "santinaBall": "kept", "reenacted": true, "oath": "enforced",
			"blackHole24": true},
		"book": {
			"marvels": ["THE DROMONS", "THE HERMIT"],
			"items": ["A RELIC"],
			"values": ["Forms matter"],
			"remembered": ["THERE WAS A GATE, AND IT WAS A CHIHUAHUA.", "THERE WAS A FALCON, AND IT WAS A KING."],
			"shards": ["A FLEET BOUGHT ON CREDIT", "A SHARD OF HATTIN"],
		},
		"abilities": ["cross", "knight", "sermon"],
		"coins": 17.0,
		"playTime": 3600.0,
		"savedAt": 1700000000000.0,
	}


## A version-2 save (the Fourth Crusade dream, before Level 1 was rewritten), in level 4 (tests/campaign.test.ts's
## v2Save).
static func _v2_save() -> Dictionary:
	return {
		"version": 2.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "3.4", "4.1"],
		"meters": {"commozione": 33.0, "supervillain": 41.0, "grace": 64.0, "standing": 47.0},
		"flags": {"pawOffered": true, "longWay": true, "santinaBall": "performed", "comradeship": true, "oath": "enforced"},
		"book": {
			"marvels": ["THE GALLEYS"],
			"items": ["MERAVIGLIA, THE BOOK OF MARVELS", "A SWORD"],
			"values": ["Comradeship"],
			"remembered": ["THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.", "AND A DOG DREAMS LECTURES.",
				"THERE WAS A GATE, AND IT WAS A CHIHUAHUA.", "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.",
				"THERE WAS A GATE, AND I WAS MAGNIFICENT AT IT.", "THERE WAS A RAG, AND IT WAS A CROSS, AND NOBODY LOOKED.",
				"THERE WERE SHIPS, AND THEY WERE OWED."],
			"shards": ["A FLEET BOUGHT ON CREDIT", "A KNIGHT WHO KEPT WALKING", "A CITY SEEN FROM ITS WALLS"],
		},
		"abilities": ["cross", "knight"],
		"coins": 21.0,
		"playTime": 5400.0,
		"savedAt": 1750000000000.0,
		"notice": null,
	}


# ------------------------------------------------------------------ stepping

static func _story_on(game: Game) -> StoryScene:
	return game.scenes.top as StoryScene if game.scenes.top is StoryScene else null


static func _card_on(game: Game) -> StoryCardScene:
	return game.scenes.top as StoryCardScene if game.scenes.top is StoryCardScene else null


static func _kind_on(game: Game) -> String:
	return game.scenes.top.kind if game.scenes.top != null else "nothing"


## Steps until `cond` holds (at most `max_steps`); whether it does.
static func _until(game: Game, cond: Callable, max_steps: int = 120) -> bool:
	for k: int in max_steps:
		if cond.call():
			return true
		game.loop.step_now(1)
	return cond.call()


## Steps until no glitch has a midpoint pending (its midpoint, and any glitch it starts there, run).
static func _to_midpoint(game: Game) -> void:
	_until(game, func() -> bool: return not game.transition.swapping)


## The scene's steps skipped until its script is done (at most `max_skips`).
static func _skip_to_end(game: Game, scene: StoryScene, max_skips: int = 60) -> void:
	for k: int in max_skips:
		if scene.debug_state()["finished"]:
			return
		game.loop.step_now(2)
		scene.debug_skip()


## The card on top read to its end: a tap once it takes taps (0.6 s in, no glitch swapping, a page turned 0.25 s ago),
## page after page, until its `on_done` runs or it leaves the top. Every card StoryFlow shows ends in the story's
## glitch (the level card, a sub-level's, the notice, the Professor's, the ending): checked.
func _tap_card(game: Game) -> void:
	var card: StoryCardScene = _card_on(game)
	if card == null:
		check(false, "a card on top to tap (%s)" % _kind_on(game))
		return
	var ready: Callable = func() -> bool:
		return not game.transition.swapping and card.time > 0.6 and card.time - card.turned_at >= 0.25
	for turn: int in 12:
		_until(game, ready)
		game.input.push_tap(108, 200)
		game.loop.step_now(1)
		if game.transition.busy or game.scenes.top != card:
			_check_story_glitch(game, card, "the card's tap")
			return
	check(false, "the card never ended")


## StoryFlow's `glitch` running (a glitch sound, half a second, flash 0.6), its midpoint still to come, `scene` on top
## until then.
func _check_story_glitch(game: Game, scene: SvScene, msg: String) -> void:
	check(game.transition.swapping and game.scenes.top == scene, "%s: a glitch, %s on top until its midpoint (%s)"
		% [msg, scene.kind, _kind_on(game)])
	check_bits(game.transition._dur, 0.5, "%s: the story's glitch lasts half a second" % msg)
	check_bits(game.transition._flash_amount, 0.6, "%s: its flash" % msg)
	check(not _sounds.sounds.is_empty() and _sounds.sounds.back() == "glitch", "%s: its sound" % msg)


## The card on top: its colour and lines (the JSON text of both compared).
func _check_card(game: Game, bg: int, want: Array, msg: String) -> void:
	var card: StoryCardScene = _card_on(game)
	check(card != null and game.scenes.all.size() == 1, "%s: a card alone on the stack (%s)" % [msg, _kind_on(game)])
	if card == null:
		return
	check_bits(card.bg_color, float(bg), "%s: its colour" % msg)
	check_eq(JsJson.stringify(card.lines), JsJson.stringify(want), "%s: its lines" % msg)


## The action of the row labelled `label` of `menu` (an empty Callable when there is none).
static func _row(menu: Menu, label: String) -> Callable:
	var k: int = Runner.row_index(menu, label)
	return menu.rows[k].item.action if k >= 0 else Callable()


## Presses the row labelled `label` (its action, as a tap or Enter on it runs it).
func _press(menu: Menu, label: String) -> void:
	var a: Callable = _row(menu, label)
	check(a.is_valid(), "a row %s (%s)" % [label, ", ".join(Runner.row_labels(menu))])
	if a.is_valid():
		a.call()


## The text a PixelText shows (its spans joined).
static func _text(t: PixelText) -> String:
	var out: String = ""
	for span: Variant in t.content:
		if span is Dictionary:
			out += str((span as Dictionary).get("text", ""))
	return out


## MENU in the running story scene: the story's pause on top (one step).
func _open_pause(game: Game) -> StoryPauseScene:
	game.input.trigger("menu")
	game.loop.step_now(1)
	var pause: StoryPauseScene = game.scenes.top as StoryPauseScene
	check(pause != null, "MENU: the story's pause (%s)" % _kind_on(game))
	return pause


## Plays sub-level `id` as its card's tap does (start_sub); the story scene on top.
func _play(game: Game, id: String) -> StoryScene:
	var cs: Array = _find(id)
	_flow.story.start_sub(cs[0], cs[1])
	return _story_on(game)


## Steps until the "You've been supervillained" snap is done (its end: the story's glitch, the snap on top until the
## midpoint) and that midpoint has run.
func _through_snap(game: Game) -> void:
	var snap: SvScene = game.scenes.top
	check(snap is SupervillainedScene, "the snap on top (%s)" % _kind_on(game))
	check(_until(game, func() -> bool: return game.transition.swapping or game.scenes.top != snap, 600), "the snap ends")
	_check_story_glitch(game, snap, "the snap's end")
	_to_midpoint(game)


# ------------------------------------------------------------------ the constructor

func test_the_story_adds_its_music_and_the_bands_and_the_beat_games_sounds() -> void:
	var game: Game = _begin()
	# The engine the game was made with (the title's and the walk's sounds and tracks alone) beside the one the flow's
	# story was given (StoryFlow's constructor adds to it).
	var tracks_before: PackedStringArray = _audio_was.track_names()
	var sounds_before: PackedStringArray = _audio_was.sound_names()
	var tracks: PackedStringArray = _sounds.track_names()
	var sounds: PackedStringArray = _sounds.sound_names()
	for t: String in StoryMusic.STORY_MUSIC_FILES:
		check(tracks.has(t) and not tracks_before.has(t), "the story's track %s added" % t)
	for n: String in BandSounds.BAND_SOUNDS:
		check(sounds.has(n) and not sounds_before.has(n), "the band's sound %s added" % n)
	for n: String in BeatSounds.BEAT_SOUNDS:
		check(sounds.has(n) and not sounds_before.has(n), "the beat games' sound %s added" % n)
	check_eq(tracks.size(), tracks_before.size() + StoryMusic.STORY_MUSIC_FILES.size(), "no other track")
	check_eq(sounds.size(), sounds_before.size() + BandSounds.BAND_SOUNDS.size() + BeatSounds.BEAT_SOUNDS.size(),
		"no other sound")
	_end(game)


# ------------------------------------------------------------------ has_progress, next_label, the title's CONTINUE

func test_has_progress_and_next_label_read_the_save() -> void:
	var game: Game = _begin(StoryChaptersFixture.chapters())
	var story: StoryFlow = _flow.story
	check(not story.has_progress(), "nothing saved: no progress")
	check_eq(story.next_label(), "LEVEL 1: 1.0 THE GREEN ZONE", "nothing saved: the first sub-level")
	# The save is read, not the story's state.
	story.state["completed"] = ["1.0", "1.1"]
	check(not story.has_progress() and story.next_label() == "LEVEL 1: 1.0 THE GREEN ZONE", "the save, not the state")
	_save(["1.0", "1.2"])
	check(story.has_progress(), "one finished: progress")
	check_eq(story.next_label(), "LEVEL 1: 1.1 A BUCKET ON HIS HEAD", "the first unfinished in story order")
	_save(["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "3.1"])
	check_eq(story.next_label(), "LEVEL 3: 3.2 THE PRICE OF PASSAGE", "the TS's own example")
	_save(_all_ids())
	check(story.next_label() == null and story.has_progress(), "everything done: null")
	_end(game)


func test_the_titles_continue_label() -> void:
	var game: Game = _begin(StoryChaptersFixture.chapters())
	check(_flow._title_rows()["continue_label"] == null, "no saved story: no label (CONTINUE starts it)")
	_save(["1.0", "1.1"])
	_flow.to_title()
	var title: TitleScene = game.scenes.top as TitleScene
	check(title != null, "the title (%s)" % _kind_on(game))
	if title != null:
		check_eq(title.actions["continue_label"], "LEVEL 1: 1.2 WHAT A KNIGHT IS MADE OF", "where CONTINUE goes")
		check_eq(Runner.row_labels(title.menu),
			PackedStringArray(["NEW GAME", "CONTINUE", "COUCH", "OPTIONS", "GLOSSARY", "QUIT"]), "the full game's rows")
		check_eq(title.menu.selected, 1.0, "CONTINUE selected")
	_save(_all_ids())
	check_eq(_flow._title_rows()["continue_label"], "THE STORY IS FINISHED: REPLAY ANY LEVEL", "everything done")
	_end(game)


## Flow's COUCH and GLOSSARY rows: a click, the screen pushed over the title, its close pops it (the lifecycle test
## checks Back and Escape on them).
func test_the_titles_couch_and_glossary_click_and_open_over_it() -> void:
	var game: Game = _begin()
	_flow.to_title()
	game.loop.step_now(60)
	var title: TitleScene = game.scenes.top as TitleScene
	for row: Array in [["couch", "CouchScene"], ["glossary", "GlossaryScene"]]:
		_sounds.sounds.clear()
		(title.actions[row[0]] as Callable).call()
		check_eq(_sounds.sounds, ["click"] as Array[String], "%s: a click" % row[1])
		check(_kind_on(game) == row[1] and game.scenes.all.size() == 3 and game.scenes.all[1] == title,
			"%s over the title (%s)" % [row[1], _kind_on(game)])
		game.scenes.top.back()
		check(game.scenes.top == title and game.scenes.all.size() == 2, "%s: its close, the title (%s)" % [row[1],
			_kind_on(game)])
	title = null
	_end(game)


## Flow's moreOptions: OPTIONS' DIFFICULTY (this visit's, `?difficulty=`, shown and cycled through Game.set_difficulty),
## TEXT (the next speed, saved) and the WONDERS BOOK (the story's campaign, over OPTIONS); LEVELS (REPLAY) is the
## lifecycle test's.
func test_the_full_games_options_difficulty_text_and_the_wonders_book() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	_save(["1.0"], {"coins": 4.0})
	story.state = CampaignSave.load_campaign()
	_flow.to_title()
	game.loop.step_now(60)
	# This visit's difficulty, not the saved one (KNIGHT).
	game.difficulty = "squire"
	(game.scenes.top as TitleScene).actions["options"].call()
	var options: OptionsScene = game.scenes.top as OptionsScene
	check(options != null, "OPTIONS (%s)" % _kind_on(game))
	if options == null:
		_end(game)
		return
	var labels: PackedStringArray = Runner.row_labels(options.menu)
	check(labels.has("SQUIRE (EASY)") and labels.has("TEXT: NORMAL") and labels.has("LEVELS (REPLAY)")
		and labels.has("WONDERS BOOK"), "the story's rows (%s)" % ", ".join(labels))
	_press(options.menu, "SQUIRE (EASY)")
	check(game.difficulty == "knight" and Settings.load_settings().difficulty == "knight", "DIFFICULTY: the next, saved")
	check(Runner.row_labels(options.menu).has("KNIGHT (MEDIUM)"), "its row says so (%s)"
		% ", ".join(Runner.row_labels(options.menu)))
	_press(options.menu, "TEXT: NORMAL")
	check(game.settings.text_speed == "fast" and Settings.load_settings().text_speed == "fast", "TEXT: the next, saved")
	check(Runner.row_labels(options.menu).has("TEXT: FAST"), "its row says so")
	_press(options.menu, "WONDERS BOOK")
	var all: Array[SvScene] = game.scenes.all
	check(_kind_on(game) == "BookScene" and all[all.size() - 2] == options, "the Book over OPTIONS (%s)" % _kind_on(game))
	check(is_same(game.scenes.top.get("state"), story.state), "the story's campaign")
	game.input.trigger("back")
	game.loop.step_now(1)
	check(game.scenes.top == options, "its close: OPTIONS (%s)" % _kind_on(game))
	_end(game)


# ------------------------------------------------------------------ new_game

func test_new_game_a_fresh_campaign_from_the_green_zone_walks_card_to_the_walk() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	_save(["1.0", "1.1"], {"coins": 9.0})
	story.state["coins"] = 3.0
	story.new_game()
	check_eq(JsJson.stringify(story.state), JsJson.stringify(_fresh_saved()), "a fresh campaign")
	check_eq(JsJson.stringify(_saved()), JsJson.stringify(_fresh_saved()), "saved")
	# The Green Zone walk (1.0, the level's first): one page, the level and what the walk is, on the level card's colour.
	_check_card(game, 0x140a24, StoryCards.sub_level_card(ch, ch.sub_levels[0], false), "the Green Zone's card")
	check_eq(_sounds.tracks, ["intro"] as Array[String], "the intro music while reading")
	check(not game.transition.busy, "no glitch of its own")
	_tap_card(game)
	check(game.transition.busy and _sounds.sounds.back() == "glitch", "its tap: a glitch")
	_to_midpoint(game)
	# start_sub: the walk through Flow.play_green_zone: the briefing over the frozen walk, LEVEL_1.
	var all: Array[SvScene] = game.scenes.all
	check(all.size() == 2 and all[0] is GameScene and all[1] is BriefingScene, "the briefing over the walk (%s)"
		% _kind_on(game))
	if all.size() == 2 and all[0] is GameScene:
		var walk: GameScene = all[0]
		check(_flow.current == walk and not walk.active, "the flow's walk, waiting for the briefing")
		check_eq(float(walk.level_def["number"]), 1.0, "LEVEL_1")
	check(_flow.skip_scene() != null, "SKIP SCENE in its pause: the walk is the story's 1.0")
	check(_story_on(game) == null and story.play_log.is_empty(), "no story scene, nothing logged")
	_end(game)


func test_the_walks_skip_scene_gives_the_story_its_coins_and_time_then_1_1s_card() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	story.new_game()
	_tap_card(game)
	_to_midpoint(game)
	_flow.start_playing()
	var walk: GameScene = _flow.current
	walk.rules.stats.coins = 4
	walk.rules.stats.time = 12.5
	_flow.pause()
	var pause: PauseScene = game.scenes.top as PauseScene
	check(pause != null, "the walk's pause (%s)" % _kind_on(game))
	if pause == null:
		_end(game)
		return
	# A looping sound of the walk's (the pause stops the siren alone).
	game.audio.loop("rain")
	_press(pause.menu, "SKIP SCENE")
	var ask: ConfirmScene = game.scenes.top as ConfirmScene
	check(ask != null and _text(ask.heading) == "SKIP SCENE?", "asks first")
	_sounds.sounds.clear()
	ask.menu.rows[0].item.action.call()
	# Every loop stopped at once, a click, then the glitch into the story (the walk's).
	check(_sounds._loops.is_empty(), "every loop stopped (%s)" % str(_sounds._loops.keys()))
	check_eq(_sounds.sounds, ["click", "glitch"] as Array[String], "a click, then the glitch")
	# add_walk: the coins to the story's purse, the time to the play time, saved.
	check_bits(float(story.state["coins"]), 4.0, "the walk's coins")
	check_bits(float(story.state["playTime"]), 12.5, "its time")
	check(float((_saved() as Dictionary)["coins"]) == 4.0 and float((_saved() as Dictionary)["playTime"]) == 12.5, "saved")
	check(not CampaignRules.is_complete(story.state, "1.0"), "1.0 not complete before the glitch's midpoint")
	check(_until(game, func() -> bool: return CampaignRules.is_complete(story.state, "1.0")), "then 1.0 complete")
	check(((_saved() as Dictionary)["completed"] as Array) == ["1.0"], "and saved")
	check(_flow.current == null, "the flow let go of the walk")
	check(_flow.skip_scene() == null and not _flow.walk_sequel().is_valid(), "the story's walk over: no SKIP SCENE, "
		+ "no CONTINUE into 1.1 left")
	check(game.transition.busy and game.transition.swapping, "1.1 at the next glitch's midpoint")
	_to_midpoint(game)
	# 1.1: not the level's first, its card alone.
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false), "1.1's card")
	check_eq(_sounds.tracks.back(), "intro", "the intro music")
	_end(game)


# ------------------------------------------------------------------ continue_game

func test_continue_shows_a_version_1_saves_notice_once_then_the_next_scene() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	Storage.set_value(CampaignSave.KEY, _v1_save())
	story.continue_game()
	_check_card(game, 0x0a0a14, StoryCards.notice_card("dream-rewritten"), "the notice's card")
	check(story.state["notice"] == null, "the notice cleared")
	var saved: Variant = _saved()
	check(saved is Dictionary and (saved as Dictionary)["notice"] == null
		and float((saved as Dictionary)["version"]) == CampaignModel.STORY_VERSION, "for good: saved")
	check(Storage.get_value(CampaignSave.V1_BACKUP_KEY, null) is Dictionary, "the old save kept aside")
	check_eq(_sounds.tracks.back(), "intro", "the intro music")
	_tap_card(game)
	_to_midpoint(game)
	# Then CONTINUE goes on: 1.1, the first unfinished (not the level's first): its card alone.
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false), "then 1.1's card")
	# Once: CONTINUE again shows no notice.
	story.continue_game()
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false), "no notice the second time")
	_end(game)


func test_continue_shows_a_version_2_saves_notice_once_then_the_next_scene() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	Storage.set_value(CampaignSave.KEY, _v2_save())
	story.continue_game()
	_check_card(game, 0x0a0a14, StoryCards.notice_card("level1-rewritten"), "the notice's card")
	var saved: Variant = _saved()
	check(story.state["notice"] == null and saved is Dictionary and (saved as Dictionary)["notice"] == null,
		"cleared and saved")
	check(Storage.get_value(CampaignSave.V2_BACKUP_KEY, null) is Dictionary, "the old save kept aside")
	_tap_card(game)
	_to_midpoint(game)
	# 1.2, rewritten, is played again: the first unfinished.
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[2], false), "then 1.2's card")
	_end(game)


func test_continue_with_everything_done_opens_the_menu() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	# Everything the chapters hold (all eight levels since phase 14; 1 to 7 in 13, 1 to 6 in 12, 1 to 4 in 11, 1 to 3 in
	# 10; level 1's LEVEL_1 before).
	_save(_all_ids())
	story.continue_game()
	check(game.scenes.top is StoryMenuScene and game.scenes.all.size() == 1, "the story's menu (%s)" % _kind_on(game))
	check_eq(_sounds.tracks.back(), "intro", "the intro music")
	check(not game.transition.busy, "at once")
	_end(game)


func test_a_migration_gap_keeps_the_menu_title_couch_and_next_card_in_story_order() -> void:
	var game: Game = _begin(_eight_levels())
	var story: StoryFlow = _flow.story
	var chapters: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	_save(["2.1"])
	story.open_menu()
	check(not story.unlocked(chapters[2]), "a completed level 2 cannot bypass a gap in level 1")
	check_eq(story.next_label(), "LEVEL 1: 1.1 SCENE 1")
	check_eq(Progression.progress_summary(story.state, chapters)["next"]["id"], "1.1")
	_end(game)

	game = _begin(_two_levels())
	story = _flow.story
	var two: CampaignTypes.ChapterDef = Chapters.CHAPTERS[1]
	_save(["1.1", "2.1"])
	story.continue_game()
	_tap_card(game)
	_to_midpoint(game)
	_skip_to_end(game, _story_on(game))
	_through_snap(game)
	_tap_card(game)
	_to_midpoint(game)
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(two, two.sub_levels[1], false),
		"2.1 is already complete, so 2.2 opens without repeating the chapter introduction")
	check_eq(story.next_label(), "LEVEL 2: 2.2 ITS SECOND")
	check_eq(Progression.progress_summary(story.state, Chapters.CHAPTERS)["next"]["id"], "2.2")
	_end(game)


func test_continue_goes_to_the_next_unfinished_with_its_level_card_when_it_is_the_levels_first() -> void:
	var game: Game = _begin(StoryChaptersFixture.chapters())
	var story: StoryFlow = _flow.story
	var two: CampaignTypes.ChapterDef = Chapters.CHAPTERS[1]
	_save(LEVEL_1)
	# The story's state is the save's (continue loads it).
	story.state = CampaignRules.new_campaign()
	story.continue_game()
	check(CampaignRules.is_complete(story.state, "1.5"), "the save loaded")
	# SV-Bowl prompt 13: one card, the level's opening over 2.1's cue, on the level card's colour.
	_check_card(game, 0x140a24, StoryCards.sub_level_card(two, two.sub_levels[0], false, true),
		"2.1 is level 2's first: one card, the level over its cue")
	# (Its tap glitches into the scene itself: the two-level tests below play it on.)
	# In the middle of a level: the card alone.
	_save(["1.0", "1.1"])
	story.continue_game()
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(Chapters.CHAPTERS[0], Chapters.CHAPTERS[0].sub_levels[2],
		false), "1.2's card alone")
	_end(game)


## SV-Bowl prompt 13 (FRAMING.md, "Entry flow"), on the game's own chapters: CONTINUE into each level's first scene shows
## one card, the level's opening over that scene's cue, and nothing else before the scene; CONTINUE in the middle of a
## level shows the scene's card alone (no opening that was never shown there); the level's screen gives the same single
## card for its first scene played fresh, and the scene's card with the replay note (no opening) once it is finished.
func test_every_level_entered_fresh_is_one_card_and_a_level_resumed_midway_shows_no_opening() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var before: Array = []
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		if ch.number > 1:
			_save(before)
			story.continue_game()
			_check_card(game, 0x140a24, StoryCards.sub_level_card(ch, ch.sub_levels[0], false, true),
				"level %d: its opening over %s's cue" % [ch.number, ch.sub_levels[0].id])
			check(not game.transition.busy, "level %d: no glitch before it" % ch.number)
		var mid: Array = before.duplicate()
		mid.append(ch.sub_levels[0].id)
		_save(mid)
		story.continue_game()
		_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false),
			"level %d resumed at %s: its card alone" % [ch.number, ch.sub_levels[1].id])
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			before.append(sub.id)
	# The level's screen: 3.1 fresh (one card with the opening), then finished (a replay: the note, no opening).
	var three: CampaignTypes.ChapterDef = Chapters.CHAPTERS[2]
	for finished: bool in [false, true]:
		var done: Array = ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3"]
		if finished:
			done.append("3.1")
		_save(done)
		story.open_menu()
		_press((game.scenes.top as StoryMenuScene).menu, Runner.row_labels((game.scenes.top as StoryMenuScene).menu)[3])
		_to_midpoint(game)
		var screen: StoryChapterScene = game.scenes.top as StoryChapterScene
		check(screen != null, "level 3's screen (%s)" % _kind_on(game))
		if screen == null:
			break
		_press(screen.menu, "3.1 %s" % three.sub_levels[0].title.to_upper())
		_to_midpoint(game)
		if finished:
			_check_card(game, 0x0a0a14, StoryCards.sub_level_card(three, three.sub_levels[0], true),
				"3.1 replayed: the note, no opening")
		else:
			_check_card(game, 0x140a24, StoryCards.sub_level_card(three, three.sub_levels[0], false, true),
				"3.1 from the level's screen: its opening over the cue")
	_end(game)


## SV-Bowl prompt 13: the end of the story as the player meets it, on the real 8.4 (its long way round ended by hand): the
## next dog drinks at the bowl, then CUT., then the logo snaps in over the frozen gate with the dog still at the rim and
## the bowl, Zampano and Santina still on the view; then the Professor's last aside, then the ending's card (its title by
## the oath alone: THE KNIGHT for `enforced`, THE WITNESS otherwise), then the menu. No card or line comes between the
## drink and the logo.
func test_after_8_4_the_last_drink_stays_on_the_frozen_gate_under_the_logo_then_the_professor_then_the_ending() -> void:
	for oath: String in ["enforced", "silent"]:
		var game: Game = _begin()
		Build.ensure_characters(["bagnaskiz", "sbrimbrulon", "jack", "santina", "gomona", "menomale", "crowdA", "crowdB",
			"crowdC", "hound"])
		var story: StoryFlow = _flow.story
		var eight: CampaignTypes.ChapterDef = Chapters.CHAPTERS[7]
		var done: Array = _all_ids()
		done.erase("8.4")
		var st: Dictionary = _save(done)
		(st["flags"] as Dictionary).merge({"oath": oath, "lawnHeld": true, "vanguard": true}, true)
		CampaignSave.save_campaign(st)
		story.state = CampaignSave.load_campaign()
		story.debug_play("8.4")
		var scene: StoryScene = _story_on(game)
		check(scene != null and scene.sub.id == "8.4", "%s: 8.4 (%s)" % [oath, _kind_on(game)])
		if scene == null:
			_end(game)
			continue
		scene.pilot = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, "knight", 1.0))
		var sip: bool = false
		var cut_after_sip: bool = false
		var lines_after_sip: Array[String] = []
		for k: int in 20000:
			game.loop.step_now(1)
			if game.scenes.top != scene:
				break
			var cur: Step = scene.current
			if cur is Step.ResumeStep:
				cur = (cur as Step.ResumeStep).inner
			if cur is WalkStep and str((cur as WalkStep)._def.get("objective")) == "EAT TREATS. BARK OFF STRAYS AND CATS.":
				(cur as WalkStep).w.complete = true
			if scene.actors.has("dog") and str(scene.actor("dog")._emote_anim) == "eat":
				sip = true
			if sip and cur is DialogueSteps.SayStep and not lines_after_sip.has(str(cur.get("_text"))):
				lines_after_sip.append(str(cur.get("_text")))
			if cur is CardSteps.CardStep and str(cur.get("_big")) == "CUT.":
				cut_after_sip = sip
		check(sip and cut_after_sip, "%s: the dog drinks, then CUT." % oath)
		check_eq(lines_after_sip, [] as Array[String], "%s: no line after the drink" % oath)
		var all: Array[SvScene] = game.scenes.all
		check(all.size() == 2 and all[0] == scene and all[1] is SupervillainedScene, "%s: the logo over the frozen gate (%s)"
			% [oath, _kind_on(game)])
		if scene.actors.has("dog"):
			var dog: Actor = scene.actor("dog")
			check(JsMath.hypot(dog.gx - Home.sip_at().x, dog.gy - Home.sip_at().y) < 0.25, oath + ": the dog still at the rim")
			var v: Depth.Rect = scene.world.camera.view_rect()
			for who: Array in [["the dog", dog.gx, dog.gy], ["Zampano", scene.player.gx, scene.player.gy],
					["Santina", scene.actor("santina").gx, scene.actor("santina").gy]]:
				var at: SvProjection.Vec2 = SvProjection.grid_to_screen(float(who[1]), float(who[2]))
				check(at.x >= v.x and at.x <= v.x + v.w and at.y >= v.y and at.y <= v.y + v.h,
					"%s: %s on the frozen view under the logo" % [oath, who[0]])
		# (The save's play time is read back by Godot's float parser, not correctly rounded: the completion and the flags are
		# compared, not the JSON text.)
		var saved: Variant = _saved()
		check(CampaignRules.is_complete(story.state, "8.4") and saved is Dictionary
			and (saved as Dictionary)["completed"] == story.state["completed"]
			and JsJson.stringify((saved as Dictionary)["flags"]) == JsJson.stringify(story.state["flags"])
			and str(((saved as Dictionary)["flags"] as Dictionary).get("oath")) == oath,
			oath + ": 8.4 committed and saved before the logo and the Professor")
		_through_snap(game)
		_check_card(game, 0x1a1206, StoryCards.professor_card(eight), oath + ": the Professor's last aside")
		_tap_card(game)
		_to_midpoint(game)
		_check_card(game, 0x000000, StoryCards.ending_card(story.state), oath + ": the ending's card")
		var card: StoryCardScene = _card_on(game)
		if card != null:
			check_eq(str((card.lines[0] as Dictionary)["text"]), "THE KNIGHT" if oath == "enforced" else "THE WITNESS",
				oath + ": its title")
		_tap_card(game)
		_to_midpoint(game)
		check(game.scenes.top is StoryMenuScene, "%s: then the menu (%s)" % [oath, _kind_on(game)])
		_end(game)


# ------------------------------------------------------------------ open_menu

func test_open_menu_lists_the_levels_and_opens_them_in_order() -> void:
	var game: Game = _begin(StoryChaptersFixture.chapters())
	var story: StoryFlow = _flow.story
	var chs: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	check(story.unlocked(chs[0]) and not story.unlocked(chs[1]), "nothing played: level 1 open, level 2 not")
	story.open_menu()
	var menu: StoryMenuScene = game.scenes.top as StoryMenuScene
	check(menu != null and game.scenes.all.size() == 1, "the story's menu alone (%s)" % _kind_on(game))
	check_eq(_sounds.tracks, ["intro"] as Array[String], "the intro music")
	check_eq(Runner.row_labels(menu.menu), PackedStringArray(["1 THE GREENZONE 0/6", "2 ? ? ?", "3 ? ? ?", "4 ? ? ?",
		"5 ? ? ?", "6 ? ? ?", "7 ? ? ?", "8 ? ? ?", "WONDERS BOOK", "BACK"]), "no CONTINUE before anything is played")
	var done: Array = LEVEL_1.duplicate()
	done.append("2.1")
	_save(done)
	story.state = CampaignRules.new_campaign()
	story.open_menu()
	check(CampaignRules.is_complete(story.state, "2.1"), "the save reloaded")
	menu = game.scenes.top as StoryMenuScene
	check_eq(Runner.row_labels(menu.menu), PackedStringArray(["CONTINUE", "1 THE GREENZONE 6/6", "2 EDGE OF DREAMS 1/3",
		"3 ? ? ?", "4 ? ? ?", "5 ? ? ?", "6 ? ? ?", "7 ? ? ?", "8 ? ? ?", "WONDERS BOOK", "BACK"]), "level 2 opened")
	var colors: Array = []
	for r: SvMenuButton in menu.menu.rows:
		colors.append(r.item.color)
	check_eq(colors.slice(0, 4), [Retro.C.green, Retro.C.cyan, Retro.C.yellow, "#5a5a6a"], "done, open, locked")
	check(story.unlocked(chs[0]) and story.unlocked(chs[1]) and not story.unlocked(chs[2]), "unlocked: 1, 2, not 3")
	# A level whose previous one is not in the list: closed.
	var alone: Array[CampaignTypes.ChapterDef] = [chs[0], chs[2]]
	Chapters.CHAPTERS = alone
	check(not story.unlocked(chs[2]), "no previous level: closed")
	_end(game)


func test_the_menus_rows_a_locked_level_a_level_continue_and_back() -> void:
	var game: Game = _begin(StoryChaptersFixture.chapters())
	var story: StoryFlow = _flow.story
	var two: CampaignTypes.ChapterDef = Chapters.CHAPTERS[1]
	var done: Array = LEVEL_1.duplicate()
	done.append("2.1")
	_save(done)
	story.open_menu()
	var menu: StoryMenuScene = game.scenes.top as StoryMenuScene
	# A locked level: "empty", nothing else.
	_sounds.sounds.clear()
	_press(menu.menu, "3 ? ? ?")
	check(Array(_sounds.sounds) == ["empty"] and not game.transition.busy and game.scenes.top == menu,
		"a locked level: 'empty' (%s)" % str(_sounds.sounds))
	# An open one: its sub-levels at a glitch's midpoint.
	_press(menu.menu, "2 EDGE OF DREAMS 1/3")
	check(game.transition.busy and _sounds.sounds.back() == "glitch", "a level: a glitch")
	_to_midpoint(game)
	var screen: StoryChapterScene = game.scenes.top as StoryChapterScene
	check(screen != null and game.scenes.all.size() == 1, "its screen alone (%s)" % _kind_on(game))
	if screen != null:
		check_eq(Runner.row_labels(screen.menu), PackedStringArray(["2.1 ONE STEP FROM..", "2.2 NAMES ON A LIST",
			"2.3 ? ? ?", "BACK"]), "its sub-levels: the finished, the next, the closed")
		# Its BACK: the menu at a glitch's midpoint.
		_press(screen.menu, "BACK")
		check(game.transition.busy, "BACK: a glitch")
		_to_midpoint(game)
	menu = game.scenes.top as StoryMenuScene
	check(menu != null, "BACK: the menu (%s)" % _kind_on(game))
	# CONTINUE: the next unfinished sub-level (2.2, not its level's first: its card alone).
	_press(menu.menu, "CONTINUE")
	check(game.transition.busy, "CONTINUE: a glitch")
	_to_midpoint(game)
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(two, two.sub_levels[1], false), "CONTINUE: 2.2's card")
	# BACK: the title at a glitch's midpoint (the flow's backToTitle).
	story.open_menu()
	menu = game.scenes.top as StoryMenuScene
	_press(menu.menu, "BACK")
	check(game.transition.busy, "BACK: a glitch")
	_to_midpoint(game)
	check(game.scenes.top is TitleScene and game.scenes.all[0] is GameScene, "BACK: the title over the park (%s)"
		% _kind_on(game))
	# Android Back and Escape: as BACK.
	story.open_menu()
	(game.scenes.top as StoryMenuScene).back()
	_to_midpoint(game)
	check(game.scenes.top is TitleScene, "Android Back: the title (%s)" % _kind_on(game))
	story.open_menu()
	game.input.trigger("back")
	game.loop.step_now(1)
	_to_midpoint(game)
	check(game.scenes.top is TitleScene, "Escape: the title (%s)" % _kind_on(game))
	_end(game)


func test_the_menus_wonders_book_shows_the_campaign() -> void:
	var game: Game = _begin(StoryChaptersFixture.chapters())
	var story: StoryFlow = _flow.story
	_save(["1.0"])
	story.open_menu()
	var menu: StoryMenuScene = game.scenes.top as StoryMenuScene
	_press(menu.menu, "WONDERS BOOK")
	check(game.scenes.all.size() == 2 and game.scenes.all[0] == menu and _kind_on(game) == "BookScene",
		"the Book over the menu (%s)" % _kind_on(game))
	check(is_same(game.scenes.top.get("state"), story.state), "the campaign's book")
	# Its close: the menu again.
	game.input.trigger("back")
	game.loop.step_now(1)
	check(game.scenes.top == menu and game.scenes.all.size() == 1, "closed (%s)" % _kind_on(game))
	_end(game)


func test_open_menu_shows_a_saves_notice_first() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	Storage.set_value(CampaignSave.KEY, _v2_save())
	story.open_menu()
	_check_card(game, 0x0a0a14, StoryCards.notice_card("level1-rewritten"), "the notice's card")
	check((_saved() as Dictionary)["notice"] == null, "cleared and saved")
	_tap_card(game)
	_to_midpoint(game)
	check(game.scenes.top is StoryMenuScene and game.scenes.all.size() == 1, "then the menu (%s)" % _kind_on(game))
	_end(game)


# ------------------------------------------------------------------ a level's screen: replays

func test_a_finished_scene_is_a_replay_whose_attempt_is_never_committed() -> void:
	var game: Game = _begin(_two_levels())
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	_save(["1.1"])
	story.open_menu()
	_press((game.scenes.top as StoryMenuScene).menu, "1 TEST 1 1/2")
	_to_midpoint(game)
	var screen: StoryChapterScene = game.scenes.top as StoryChapterScene
	check(screen != null, "the level's screen (%s)" % _kind_on(game))
	if screen == null:
		_end(game)
		return
	check_eq(Runner.row_labels(screen.menu), PackedStringArray(["1.1 THE FINDS", "1.2 THE WAIT", "BACK"]), "its rows")
	check_eq([screen.menu.rows[0].item.color, screen.menu.rows[1].item.color], [Retro.C.cyan, Retro.C.yellow],
		"finished, next")
	# 1.1, finished: a replay. Its card says so (the level's first, but no level card).
	_press(screen.menu, "1.1 THE FINDS")
	_to_midpoint(game)
	var want: Array = StoryCards.sub_level_card(ch, ch.sub_levels[0], true)
	_check_card(game, 0x0a0a14, want, "the replay's card")
	check_eq(str((want.back() as Dictionary)["text"]), "REPLAY: THE CAMPAIGN WILL NOT CHANGE", "the note")
	_tap_card(game)
	_to_midpoint(game)
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.sub.id == "1.1" and not is_same(scene.state, story.state), "played on an attempt")
	game.loop.step_now(30)
	_skip_to_end(game, scene)
	# Only the band (the echo bucket, the radiator) and the kit (the pennon) are kept, saved.
	var saved: Dictionary = _saved()
	check(not is_same(story.state, scene.state), "the attempt is not the campaign")
	check_eq(float(story.state["meters"]["supervillained"]), 10.0, "its meters dropped")
	check_eq(story.state["completed"], ["1.1"], "nothing more complete")
	check_eq(float(story.state["playTime"]), 0.0, "its time not counted")
	check(story.state["band"]["found"] == ["echo-bucket"] and story.state["band"]["radiator"] == true
		and story.state["kit"]["found"] == ["pennon"], "the instrument, the radiator and the piece kept")
	check_eq(JsJson.stringify(saved), JsJson.stringify(story.state), "saved")
	check(game.transition.busy, "a glitch")
	_to_midpoint(game)
	screen = game.scenes.top as StoryChapterScene
	check(screen != null and game.scenes.all.size() == 1, "back to the level's screen (%s)" % _kind_on(game))
	check_eq(_sounds.tracks.back(), "intro", "the menu's music")
	# Saved when anything is new, each alone: a kit piece, an instrument, the radiator; nothing new, nothing saved.
	check(_replay_saves(game, {"found": ["echo-bucket"], "radiator": true}, {"found": []}), "a new kit piece alone: saved")
	check(_replay_saves(game, {"found": [], "radiator": true}, {"found": ["pennon"]}), "a new instrument alone: saved")
	check(_replay_saves(game, {"found": ["echo-bucket"], "radiator": false}, {"found": ["pennon"]}),
		"the radiator alone: saved")
	check(not _replay_saves(game, {"found": ["echo-bucket"], "radiator": true}, {"found": ["pennon"]}),
		"nothing new: nothing saved")
	check(game.scenes.top is StoryChapterScene, "each time back to the level's screen (%s)" % _kind_on(game))
	# 1.2: the next one, no replay: its card without the note, its end committed.
	_press((game.scenes.top as StoryChapterScene).menu, "1.2 THE WAIT")
	_to_midpoint(game)
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false), "1.2's card")
	_tap_card(game)
	_to_midpoint(game)
	scene = _story_on(game)
	_skip_to_end(game, scene)
	check(is_same(story.state, scene.state) and CampaignRules.is_complete(story.state, "1.2"), "1.2 committed")
	check_eq(JsJson.stringify(_saved()), JsJson.stringify(story.state), "saved")
	_end(game)


## Replays 1.1 of `_two_levels` (it finds the echo bucket, the radiator and the pennon) from the menu, over a save of
## 1.1 finished whose band and kit are `band` and `kit`, saved at 5 ms: whether its end saved the campaign.
func _replay_saves(game: Game, band: Dictionary, kit: Dictionary) -> bool:
	var s: Dictionary = CampaignRules.new_campaign()
	s["completed"] = ["1.1"]
	s["band"] = band
	s["kit"] = kit
	s["savedAt"] = 5.0
	Storage.set_value(CampaignSave.KEY, s)
	_flow.story.open_menu()
	_press((game.scenes.top as StoryMenuScene).menu, "1 TEST 1 1/2")
	_to_midpoint(game)
	if not game.scenes.top is StoryChapterScene:
		check(false, "the level's screen (%s)" % _kind_on(game))
		return false
	_press((game.scenes.top as StoryChapterScene).menu, "1.1 THE FINDS")
	_to_midpoint(game)
	_tap_card(game)
	_to_midpoint(game)
	var scene: StoryScene = _story_on(game)
	if scene == null:
		check(false, "the replay (%s)" % _kind_on(game))
		return false
	_skip_to_end(game, scene)
	_to_midpoint(game)
	return float((_saved() as Dictionary)["savedAt"]) != 5.0


## A replay's pause keeps no time (keepTime: not for replays) and its QUIT TO TITLE keeps nothing; the replay is over
## for the title's CONTINUE (continueGame), NEW GAME (newGame) and the menu's CONTINUE (openMenu): their scene's card
## has no REPLAY note.
func test_a_replay_keeps_no_time_and_quitting_it_leaves_no_replay_behind() -> void:
	var game: Game = _begin(_two_levels(100.0))
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	# 1.1 finished, saved at 5 ms (a save shows in savedAt).
	var s: Dictionary = CampaignRules.new_campaign()
	s["completed"] = ["1.1"]
	s["savedAt"] = 5.0
	Storage.set_value(CampaignSave.KEY, s)
	story.open_menu()
	_press((game.scenes.top as StoryMenuScene).menu, "1 TEST 1 1/2")
	_to_midpoint(game)
	if not game.scenes.top is StoryChapterScene:
		check(false, "the level's screen (%s)" % _kind_on(game))
		_end(game)
		return
	_press((game.scenes.top as StoryChapterScene).menu, "1.1 THE FINDS")
	_to_midpoint(game)
	_tap_card(game)
	_to_midpoint(game)
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.sub.id == "1.1", "the replay (%s)" % _kind_on(game))
	if scene == null:
		_end(game)
		return
	game.loop.step_now(120)
	var pause: StoryPauseScene = _open_pause(game)
	if pause == null:
		_end(game)
		return
	check(float(scene.state["playTime"]) > 0.0 and float(story.state["playTime"]) == 0.0, "its pause: no time kept")
	check_bits(float((_saved() as Dictionary)["savedAt"]), 5.0, "nothing saved")
	_press(pause.menu, "QUIT TO TITLE")
	(game.scenes.top as ConfirmScene).menu.rows[0].item.action.call()
	_to_midpoint(game)
	check(game.scenes.top is TitleScene, "QUIT TO TITLE: the title (%s)" % _kind_on(game))
	check(float(story.state["playTime"]) == 0.0 and float((_saved() as Dictionary)["savedAt"]) == 5.0,
		"no time kept, nothing saved")
	# The title's CONTINUE: 1.2, no replay.
	story.continue_game()
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false), "CONTINUE: 1.2, no replay")
	# NEW GAME and the story's menu after a replay left so (`_replaying` as its QUIT TO TITLE leaves it): no replay.
	story._replaying = true
	story.new_game()
	_check_card(game, 0x140a24, StoryCards.sub_level_card(ch, ch.sub_levels[0], false, true),
		"NEW GAME: the level over 1.1's cue, no replay")
	_save(["1.1"])
	story._replaying = true
	story.open_menu()
	_press((game.scenes.top as StoryMenuScene).menu, "CONTINUE")
	_to_midpoint(game)
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false), "the menu's CONTINUE: no replay")
	_end(game)


func test_a_replay_of_the_green_zone_walk_keeps_nothing_of_it() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	_save(["1.0"])
	story.open_menu()
	var menu: StoryMenuScene = game.scenes.top as StoryMenuScene
	_press(menu.menu, Runner.row_labels(menu.menu)[1])
	_to_midpoint(game)
	var screen: StoryChapterScene = game.scenes.top as StoryChapterScene
	check(screen != null, "level 1's screen (%s)" % _kind_on(game))
	if screen == null:
		_end(game)
		return
	_press(screen.menu, "1.0 THE GREEN ZONE")
	_to_midpoint(game)
	_check_card(game, 0x140a24, StoryCards.sub_level_card(ch, ch.sub_levels[0], true), "the walk's card with the note")
	_tap_card(game)
	_to_midpoint(game)
	_flow.start_playing()
	var walk: GameScene = _flow.current
	walk.rules.stats.coins = 6
	walk.rules.stats.time = 30.0
	_flow.pause()
	_press((game.scenes.top as PauseScene).menu, "SKIP SCENE")
	(game.scenes.top as ConfirmScene).menu.rows[0].item.action.call()
	check(float(story.state["coins"]) == 0.0 and float(story.state["playTime"]) == 0.0, "add_walk: nothing in a replay")
	_to_midpoint(game)
	check(game.scenes.top is StoryChapterScene, "back to the level's screen (%s)" % _kind_on(game))
	check_eq(story.state["completed"], ["1.0"], "nothing more complete")
	_end(game)


# ------------------------------------------------------------------ cards, start_sub, the end of a sub-level

func test_cards_in_order_then_the_scene_on_an_attempt_and_its_end_on_into_its_level() -> void:
	var game: Game = _begin(_two_levels())
	var story: StoryFlow = _flow.story
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	story.play_as = "sbrimbrulon"
	story.continue_game()
	_check_card(game, 0x140a24, StoryCards.sub_level_card(ch, ch.sub_levels[0], false, true),
		"1.1 is the level's first: one card, the level over its cue")
	_tap_card(game)
	_to_midpoint(game)
	var scene: StoryScene = _story_on(game)
	check(scene != null and game.scenes.all.size() == 1 and scene.sub.id == "1.1", "then the scene alone")
	if scene == null:
		_end(game)
		return
	check(scene.chapter == ch, "its level")
	# (Its first step, `_finds`, ran when it entered: what it did stays in the attempt.)
	check(not is_same(scene.state, story.state) and float(scene.state["meters"]["supervillained"]) == 13.0
		and float(story.state["meters"]["supervillained"]) == 10.0 and (story.state["kit"]["found"] as Array).is_empty(),
		"an attempt: a copy of the campaign")
	check(not scene.restarted and scene.pilot == null, "not restarted, no autopilot")
	check_eq(scene.play_as, "sbrimbrulon", "played as the story's dog")
	check_eq(_sounds.tracks.back(), "greenzone", "its level's music")
	_skip_to_end(game, scene)
	check(is_same(story.state, scene.state), "its end: the attempt is the campaign")
	check(CampaignRules.is_complete(story.state, "1.1"), "marked complete")
	check_eq(float(story.state["meters"]["supervillained"]), 13.0, "with what it did")
	var saved: Variant = _saved()
	check(saved is Dictionary and JsJson.stringify(saved) == JsJson.stringify(story.state), "saved")
	check_bits(float((saved as Dictionary)["savedAt"]), Runner.FIXED_NOW, "at the clock's time")
	# The next sub-level of its level at a glitch's midpoint: no snap, no Professor, its card alone.
	check(game.transition.swapping and _story_on(game) == scene, "a glitch, the scene still on top")
	check_eq(_sounds.tracks.back(), "greenzone", "the music not changed yet")
	_to_midpoint(game)
	_check_card(game, 0x0a0a14, StoryCards.sub_level_card(ch, ch.sub_levels[1], false), "1.2's card")
	check_eq(_sounds.tracks.back(), "intro", "the cards' intro music")
	_end(game)


func test_start_sub_restarted_and_the_pilots_seed() -> void:
	var game: Game = _begin(_two_levels(100.0))
	var story: StoryFlow = _flow.story
	var cs: Array = _find("2.1")
	story.start_sub(cs[0], cs[1], true)
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.restarted, "restarted")
	check_eq(_sounds.tracks.back(), "level2", "its level's music")
	# The pilot: the policy's choice, skill and ending, seeded the policy's seed (1 without one) + the log's length.
	story.autopilot = Autopilot.PilotPolicy.new("random", 0.5, "alpha", 7.0)
	story.play_log.append({"id": "x"})
	story.play_log.append({"id": "y"})
	story.start_sub(cs[0], cs[1])
	scene = _story_on(game)
	check(scene.pilot != null and scene.pilot.policy.choice == "random" and scene.pilot.policy.skill == 0.5
		and scene.pilot.policy.ending == "alpha", "the policy")
	check_eq(scene.pilot.policy.seed_value, 9.0, "seed 7 + 2")
	check(not is_same(scene.pilot.policy, story.autopilot), "a policy of its own")
	story.autopilot = Autopilot.PilotPolicy.new()
	story.start_sub(cs[0], cs[1])
	check_eq(_story_on(game).pilot.policy.seed_value, 3.0, "no seed: 1 + 2")
	_end(game)


func test_the_end_of_a_level_snaps_then_the_professor_then_the_next_levels_card() -> void:
	var game: Game = _begin(_two_levels())
	var story: StoryFlow = _flow.story
	var one: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	var two: CampaignTypes.ChapterDef = Chapters.CHAPTERS[1]
	_save(["1.1"])
	story.continue_game()
	_tap_card(game)
	_to_midpoint(game)
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.sub.id == "1.2", "1.2, the level's last")
	_skip_to_end(game, scene)
	check(CampaignRules.is_complete(story.state, "1.2") and JsJson.stringify(_saved()) == JsJson.stringify(story.state),
		"committed, saved")
	# The intro music at once, the snap over the frozen scene, no glitch.
	check_eq(_sounds.tracks.back(), "intro", "the intro music at once")
	var all: Array[SvScene] = game.scenes.all
	check(all.size() == 2 and all[0] == scene and all[1] is SupervillainedScene, "the snap over the scene (%s)"
		% _kind_on(game))
	check(not game.transition.swapping, "no glitch yet")
	var frozen: float = scene.time
	game.loop.step_now(10)
	check_bits(scene.time, frozen, "the scene frozen under it")
	_through_snap(game)
	_check_card(game, 0x1a1206, StoryCards.professor_card(one), "then the Professor's card")
	_tap_card(game)
	_to_midpoint(game)
	_check_card(game, 0x140a24, StoryCards.sub_level_card(two, two.sub_levels[0], false, true),
		"then the next level's card: its opening over its first's cue")
	_tap_card(game)
	_to_midpoint(game)
	check(_story_on(game) != null and _story_on(game).sub.id == "2.1", "then its first scene (%s)" % _kind_on(game))
	_end(game)


## After the last sub-level of the chapters, whatever their number (two here), the ending (the TS's showEnding; until
## phase 14 the port showed the development card NOT PORTED YET there while levels were missing).
func test_after_the_last_level_the_ending_then_the_menu() -> void:
	var game: Game = _begin(_two_levels())
	var story: StoryFlow = _flow.story
	_save(["1.1", "1.2", "2.1"])
	story.continue_game()
	_tap_card(game)
	_to_midpoint(game)
	var scene: StoryScene = _story_on(game)
	_skip_to_end(game, scene)
	_through_snap(game)
	_check_card(game, 0x1a1206, StoryCards.professor_card(Chapters.CHAPTERS[1]), "the Professor's card")
	_sounds.tracks.clear()
	_tap_card(game)
	_to_midpoint(game)
	# Every sub-level complete: the ending's card over black.
	_check_card(game, 0x000000, StoryCards.ending_card(story.state), "the ending's card")
	check_eq(_sounds.tracks, ["intro"] as Array[String], "the intro music")
	check(story.play_log.is_empty(), "nothing logged without the autopilot")
	_tap_card(game)
	_to_midpoint(game)
	check(game.scenes.top is StoryMenuScene and game.scenes.all.size() == 1, "then the menu (%s)" % _kind_on(game))
	# The menu's CONTINUE with everything done: the ending again (the TS's continueStory).
	_press((game.scenes.top as StoryMenuScene).menu, "CONTINUE")
	_to_midpoint(game)
	_check_card(game, 0x000000, StoryCards.ending_card(story.state), "CONTINUE: the ending's card")
	_end(game)


func test_where_every_level_is_ported_the_ending_then_the_menu() -> void:
	var game: Game = _begin(_eight_levels())
	var story: StoryFlow = _flow.story
	var eight: CampaignTypes.ChapterDef = Chapters.CHAPTERS[7]
	_save(["1.1", "2.1", "3.1", "4.1", "5.1", "6.1", "7.1"])
	story.continue_game()
	_check_card(game, 0x140a24, StoryCards.sub_level_card(eight, eight.sub_levels[0], false, true),
		"level 8's card over 8.1's cue")
	_tap_card(game)
	_to_midpoint(game)
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.sub.id == "8.1", "8.1")
	check_eq(_sounds.tracks.back(), "level8", "its music")
	_skip_to_end(game, scene)
	_through_snap(game)
	_check_card(game, 0x1a1206, StoryCards.professor_card(eight), "the Professor")
	_sounds.tracks.clear()
	_tap_card(game)
	_to_midpoint(game)
	_check_card(game, 0x000000, StoryCards.ending_card(story.state), "the ending's card")
	check_eq(_sounds.tracks, ["intro"] as Array[String], "the intro music")
	check(story.play_log.is_empty(), "nothing logged without the autopilot")
	_tap_card(game)
	_to_midpoint(game)
	check(game.scenes.top is StoryMenuScene and game.scenes.all.size() == 1, "then the menu (%s)" % _kind_on(game))
	_end(game)


# ------------------------------------------------------------------ the pause

func test_the_pause_suspends_ducks_keeps_the_time_and_resumes() -> void:
	var game: Game = _begin(_two_levels(100.0))
	var story: StoryFlow = _flow.story
	var scene: StoryScene = _play(game, "1.1")
	game.loop.step_now(120)
	_sounds.sounds.clear()
	var pause: StoryPauseScene = _open_pause(game)
	if pause == null:
		_end(game)
		return
	check(game.scenes.all.size() == 2 and game.scenes.all[0] == scene and pause.pauses_below, "the pause over the scene")
	var menu_button: InputTypes.VirtualButton = game.input.buttons.get("menu")
	check(menu_button != null and not menu_button.enabled, "the controls suspended")
	check_eq(_sounds.sounds, ["click"] as Array[String], "a click")
	check_eq(game.audio._duck, 0.4, "the music ducked")
	var played: float = float(scene.state["playTime"])
	check_bits(float(story.state["playTime"]), played, "the time played kept")
	check_bits(float((_saved() as Dictionary)["playTime"]), played, "saved")
	check_eq(float(story.state["meters"]["supervillained"]), 10.0, "the rest waits for the scene's end")
	check(not CampaignRules.is_complete(story.state, "1.1"), "not complete")
	check_eq(Runner.row_labels(pause.menu), PackedStringArray(["RESUME", "RESTART SCENE", "SKIP SCENE", "WONDERS BOOK",
		"SOUND: ON", "TEXT: NORMAL", "CONTROLS", "QUIT TO TITLE"]), "its rows")
	# The scene frozen under it.
	var t: float = scene.time
	game.loop.step_now(30)
	check_bits(scene.time, t, "the scene frozen")
	# RESUME: the scene alone, the music up, the controls back.
	_press(pause.menu, "RESUME")
	check(game.scenes.all.size() == 1 and game.scenes.top == scene, "RESUME: the scene")
	check_eq(game.audio._duck, 1.0, "the music up")
	check(menu_button.enabled, "the controls back")
	game.loop.step_now(1)
	check(scene.time > t, "the scene runs")
	# Android Back, Escape and MENU on the pause: RESUME.
	pause = _open_pause(game)
	pause.back()
	check(game.scenes.top == scene and game.audio._duck == 1.0, "Android Back resumes")
	for action: String in ["back", "menu"]:
		_open_pause(game)
		game.input.trigger(action)
		game.loop.step_now(1)
		check(game.scenes.top == scene and game.audio._duck == 1.0, "%s on the pause resumes" % action)
	_end(game)


func test_restart_scene_asks_first_then_starts_it_over_with_the_time_kept() -> void:
	var game: Game = _begin(_two_levels(100.0))
	var story: StoryFlow = _flow.story
	var scene: StoryScene = _play(game, "1.1")
	game.loop.step_now(120)
	var pause: StoryPauseScene = _open_pause(game)
	if pause == null:
		_end(game)
		return
	_sounds.sounds.clear()
	_press(pause.menu, "RESTART SCENE")
	var ask: ConfirmScene = game.scenes.top as ConfirmScene
	check(ask != null and not pause.root.visible, "asks first, the pause hidden")
	check(ask != null and _text(ask.heading) == "RESTART SCENE?"
		and _text(ask.text) == "THE SCENE STARTS OVER. WHAT YOU DID IN IT IS LOST.", "the question")
	check(ask != null and ask.menu.selected == 1.0, "NO selected")
	check_eq(_sounds.sounds, ["click"] as Array[String], "a click")
	# NO, then Back: the pause again.
	ask.menu.rows[1].item.action.call()
	check(game.scenes.top == pause and pause.root.visible, "NO: the pause again")
	_press(pause.menu, "RESTART SCENE")
	game.scenes.top.back()
	check(game.scenes.top == pause and pause.root.visible, "Back says no")
	# YES: at a glitch's midpoint, the scene over on a new attempt, the time kept, the rest dropped.
	_press(pause.menu, "RESTART SCENE")
	var played: float = float(scene.state["playTime"])
	(game.scenes.top as ConfirmScene).menu.rows[0].item.action.call()
	check(game.transition.swapping and game.scenes.top is ConfirmScene, "YES: a glitch")
	_to_midpoint(game)
	var again: StoryScene = _story_on(game)
	check(again != null and again != scene and game.scenes.all.size() == 1 and again.sub.id == "1.1",
		"the scene over, alone (%s)" % _kind_on(game))
	if again == null:
		_end(game)
		return
	check(again.restarted, "restarted")
	check_bits(float(story.state["playTime"]), played, "the time kept")
	check_bits(float((_saved() as Dictionary)["playTime"]), played, "saved")
	check_eq(float(story.state["meters"]["supervillained"]), 10.0, "the attempt dropped")
	# (Its first step, `_finds`, ran again when it entered.)
	check(not is_same(again.state, story.state) and float(again.state["meters"]["supervillained"]) == 13.0,
		"a new attempt")
	check_bits(float(again.state["playTime"]), played, "from the campaign, its time kept")
	check_eq(_sounds.tracks.back(), "greenzone", "its music")
	_end(game)


func test_skip_scene_asks_first_then_commits_what_it_did_and_closes_the_menus_at_the_levels_end() -> void:
	var game: Game = _begin(_two_levels(100.0))
	var story: StoryFlow = _flow.story
	_save(["1.1"])
	story.state = CampaignSave.load_campaign()
	var scene: StoryScene = _play(game, "1.2")
	scene.apply({"supervillained": 3.0})
	game.loop.step_now(30)
	var pause: StoryPauseScene = _open_pause(game)
	if pause == null:
		_end(game)
		return
	_press(pause.menu, "SKIP SCENE")
	var ask: ConfirmScene = game.scenes.top as ConfirmScene
	check(ask != null and _text(ask.heading) == "SKIP SCENE?"
		and _text(ask.text) == "THE SCENE COUNTS AS PLAYED, WITH WHAT YOU DID IN IT SO FAR." and ask.menu.selected == 1.0,
		"asks first, NO selected")
	ask.menu.rows[0].item.action.call()
	check(game.transition.swapping, "YES: a glitch")
	_to_midpoint(game)
	check(is_same(story.state, scene.state) and CampaignRules.is_complete(story.state, "1.2"), "committed, complete")
	check_eq(float(story.state["meters"]["supervillained"]), 13.0, "with what it did")
	check_eq(JsJson.stringify(_saved()), JsJson.stringify(story.state), "saved")
	check(story.play_log.is_empty(), "nothing logged without the autopilot")
	# The level's end: the menus over the scene closed first, the snap over it.
	var all: Array[SvScene] = game.scenes.all
	check(all.size() == 2 and all[0] == scene and all[1] is SupervillainedScene, "the pause and the question closed, "
		+ "the snap over the scene (%s)" % _kind_on(game))
	_end(game)


## Taps the middle of the row `label` of the menu on top twice, `gap` steps from the first lift to the second press.
func _double_tap(game: Game, label: String, gap: int) -> void:
	var menu: Menu = game.scenes.top.get("menu")
	var r: Depth.Rect = menu.row_rect(Runner.row_index(menu, label))
	for k: int in 2:
		game.input.push_press(r.x + r.w / 2, r.y + r.h / 2)
		game.loop.step_now(3)
		game.input.push_release(r.x + r.w / 2, r.y + r.h / 2)
		game.loop.step_now(gap if k == 0 else 40)


## On a 20:9 phone YES lies under SKIP SCENE, and SOUND or TEXT under NO: a double tap on the first left the question
## unseen and the scene skipped, on the other it changed the setting.
func test_a_double_tap_in_the_storys_pause_skips_nothing_and_changes_no_setting() -> void:
	for gap: int in [2, 12, 18]:
		var game: Game = _begin(_two_levels(100.0))
		Game.window_override = Vector2i(1080, 2400)
		game.resize()
		_save(["1.1"])
		_flow.story.state = CampaignSave.load_campaign()
		_play(game, "1.2")
		game.loop.step_now(30)
		if _open_pause(game) == null:
			_end(game)
			return
		game.loop.step_now(40)
		var was: String = JsJson.stringify(game.settings.to_json())
		for label: String in ["SKIP SCENE", "RESTART SCENE", "QUIT TO TITLE"]:
			_double_tap(game, label, gap)
			check(game.scenes.top is ConfirmScene, "%d steps apart, %s: the question (%s)" % [gap, label, _kind_on(game)])
			_double_tap(game, "NO", gap)
			check(game.scenes.top is StoryPauseScene, "%d steps apart, %s, NO: the pause (%s)" % [gap, label, _kind_on(game)])
		check_eq(JsJson.stringify(game.settings.to_json()), was, "%d steps apart: no setting changed" % gap)
		check(not CampaignRules.is_complete(_flow.story.state, "1.2"), "%d steps apart: 1.2 not skipped" % gap)
		_end(game)


func test_quit_to_title_asks_first_then_keeps_only_the_time() -> void:
	var game: Game = _begin(_two_levels(100.0))
	var story: StoryFlow = _flow.story
	var scene: StoryScene = _play(game, "1.1")
	game.loop.step_now(120)
	var pause: StoryPauseScene = _open_pause(game)
	if pause == null:
		_end(game)
		return
	_press(pause.menu, "QUIT TO TITLE")
	var ask: ConfirmScene = game.scenes.top as ConfirmScene
	check(ask != null and _text(ask.heading) == "QUIT TO TITLE?"
		and _text(ask.text) == "WHAT YOU DID IN THIS SCENE IS LOST. THE STORY BEFORE IT IS SAVED." and ask.menu.selected == 1.0,
		"asks first, NO selected")
	var played: float = float(scene.state["playTime"])
	ask.menu.rows[0].item.action.call()
	# keepTime at once, then the flow's backToTitle: a glitch.
	check_bits(float(story.state["playTime"]), played, "the time kept")
	check_bits(float((_saved() as Dictionary)["playTime"]), played, "saved")
	check(game.transition.swapping, "a glitch")
	_to_midpoint(game)
	check(game.scenes.top is TitleScene and game.scenes.all[0] is GameScene, "the title (%s)" % _kind_on(game))
	check_eq(float(story.state["meters"]["supervillained"]), 10.0, "the rest dropped")
	check(not CampaignRules.is_complete(story.state, "1.1"), "not complete")
	_end(game)


func test_the_pauses_sound_text_controls_and_book() -> void:
	var game: Game = _begin(_two_levels(100.0))
	var scene: StoryScene = _play(game, "1.1")
	game.loop.step_now(30)
	var pause: StoryPauseScene = _open_pause(game)
	if pause == null:
		_end(game)
		return
	_press(pause.menu, "SOUND: ON")
	check(game.settings.muted and Runner.row_labels(pause.menu)[4] == "SOUND: OFF", "SOUND: off")
	_press(pause.menu, "SOUND: OFF")
	check(not game.settings.muted and Runner.row_labels(pause.menu)[4] == "SOUND: ON", "SOUND: on again")
	_press(pause.menu, "TEXT: NORMAL")
	check(game.settings.text_speed == "fast" and Runner.row_labels(pause.menu)[5] == "TEXT: FAST", "TEXT: the next speed")
	check(Settings.load_settings().text_speed == "fast", "saved")
	_press(pause.menu, "CONTROLS")
	var controls: ControlsScene = game.scenes.top as ControlsScene
	check(controls != null and game.scenes.all.size() == 3 and controls._scope == "story", "CONTROLS over the pause, "
		+ "every control (%s)" % _kind_on(game))
	if controls != null:
		controls.back()
	check(game.scenes.top == pause, "its BACK: the pause")
	_press(pause.menu, "WONDERS BOOK")
	check(game.scenes.all.size() == 3 and _kind_on(game) == "BookScene", "the Book over the pause (%s)" % _kind_on(game))
	check(is_same(game.scenes.top.get("state"), scene.state), "the book as this attempt has it")
	game.input.trigger("back")
	game.loop.step_now(1)
	check(game.scenes.top == pause, "its close: the pause (%s)" % _kind_on(game))
	_end(game)


# ------------------------------------------------------------------ add_walk

func test_add_walk_gives_the_story_the_walks_coins_and_time_not_in_a_replay() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	story.add_walk(3.0, 12.5)
	check(float(story.state["coins"]) == 3.0 and float(story.state["playTime"]) == 12.5, "coins and time")
	check_eq(JsJson.stringify(_saved()), JsJson.stringify(story.state), "saved")
	story.add_walk(0.0, -4.0)
	check(float(story.state["coins"]) == 3.0 and float(story.state["playTime"]) == 12.5, "no coins, never less time")
	story.add_walk(NAN, 1.0)
	check(float(story.state["coins"]) == 3.0 and float(story.state["playTime"]) == 13.5, "NaN coins: none")
	check_eq(JsJson.stringify(_saved()), JsJson.stringify(story.state), "saved")
	story._replaying = true
	story.add_walk(7.0, 9.0)
	check(float(story.state["coins"]) == 3.0 and float(story.state["playTime"]) == 13.5, "a replay: nothing")
	check(float((_saved() as Dictionary)["playTime"]) == 13.5, "nothing saved")
	_end(game)


# ------------------------------------------------------------------ the autopilot

func test_the_autopilot_sees_no_cards_chains_the_sub_levels_and_logs_them() -> void:
	var game: Game = _begin([_test_chapter()] as Array[CampaignTypes.ChapterDef])
	var story: StoryFlow = _flow.story
	story.autopilot = Autopilot.PilotPolicy.new("last", 0.4, "alpha")
	story.new_game()
	# The Green Zone walk: no card, logged and passed, on into T.1 at the glitch's midpoint.
	check_eq(story.play_log.size(), 1, "the walk logged")
	check_eq(JsJson.stringify(story.play_log[0]),
		'{"id":"T.0","time":0,"metrics":null,"meters":{"sentiment":20,"supervillained":10,"grace":70,"standing":50},"greenZone":true}',
		"as StoryFlow logs it")
	check(CampaignRules.is_complete(story.state, "T.0"), "marked complete")
	check(not is_same(story.play_log[0]["meters"], story.state["meters"]), "its meters a copy")
	check(game.transition.busy and _card_on(game) == null, "a glitch, no card")
	check(_until(game, func() -> bool: return _story_on(game) != null and _story_on(game).sub.id == "T.1"),
		"T.1 at the midpoint, no card (%s)" % _kind_on(game))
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
	check(not is_same(story.play_log[1]["metrics"], one.metrics), "the metrics copied")
	check(_until(game, func() -> bool: return _story_on(game) != null and _story_on(game).sub.id == "T.2"), "T.2 next")
	check(_story_on(game).pilot.policy.seed_value == 3.0, "seed 1 + 2")
	check(_until(game, func() -> bool: return story.play_log.size() == 3), "T.2 logged")
	check_eq(story.play_log[2]["id"], "T.2", "T.2")
	# The last sub-level: the ending at the glitch's midpoint, logged with the TS's keys (since phase 14, as the TS; until
	# then the port opened the menu after the last ported level, nothing logged).
	check(_until(game, func() -> bool: return _card_on(game) != null), "then the ending's card (%s)" % _kind_on(game))
	check_eq(story.play_log.size(), 4, "the ending logged")
	if story.play_log.size() == 4:
		check_eq(JsJson.stringify(story.play_log[3]), ('{"id":"ending","time":0,"metrics":null,"meters":%s,"ending":"%s"}'
			% [JsJson.stringify(story.state["meters"]), CampaignRules.ending(story.state)]), "logged so")
	_check_card(game, 0x000000, StoryCards.ending_card(story.state), "the ending's card")
	check_eq(story.state["completed"], ["T.0", "T.1", "T.2"], "all three complete")
	_end(game)


func test_the_autopilot_logs_the_ending_where_every_level_is_ported() -> void:
	var game: Game = _begin(_eight_levels())
	var story: StoryFlow = _flow.story
	_save(["1.1", "2.1", "3.1", "4.1", "5.1", "6.1", "7.1"])
	story.autopilot = Autopilot.PilotPolicy.new()
	story.continue_game()
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.sub.id == "8.1" and scene.pilot.policy.seed_value == 1.0, "8.1 at once, seed 1 + 0")
	check(_until(game, func() -> bool: return story.play_log.size() == 2), "8.1 and the ending logged")
	if story.play_log.size() == 2:
		check_eq(story.play_log[0]["id"], "8.1", "8.1")
		check_eq(JsJson.stringify(story.play_log[1]), ('{"id":"ending","time":0,"metrics":null,"meters":{"sentiment":20,'
			+ '"supervillained":10,"grace":70,"standing":50},"ending":"%s"}') % CampaignRules.ending(story.state), "logged so")
		check(not is_same(story.play_log[1]["meters"], story.state["meters"]), "its meters a copy")
	_check_card(game, 0x000000, StoryCards.ending_card(story.state), "the ending's card")
	_end(game)


func test_debug_skip_current_gives_up_and_goes_on_and_debug_reset_starts_afresh() -> void:
	var game: Game = _begin([_test_chapter(100.0)] as Array[CampaignTypes.ChapterDef])
	var story: StoryFlow = _flow.story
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
	check_eq(JsJson.stringify(_saved()), JsJson.stringify(story.state), "saved")
	# Nothing running: nothing.
	story.open_menu()
	story.debug_skip_current()
	check(story.play_log.is_empty() and game.scenes.top is StoryMenuScene, "no story scene: nothing")
	_end(game)


## A test sub-level whose one step is a SettleStep.
static func _settle_sub(id: String) -> CampaignTypes.SubLevelDef:
	var script_fn: Callable = func() -> Array[Step]:
		var steps: Array[Step] = [SettleStep.new()]
		return steps
	return CampaignTypes.SubLevelDef.new(id, "THE HELD RESULT", "WHAT HAPPENS IN %s." % id, "", script_fn)


func test_skip_scene_and_debug_skip_current_settle_the_running_step_before_the_commit() -> void:
	var subs: Array[CampaignTypes.SubLevelDef] = [_settle_sub("1.1"), _settle_sub("1.2"), _settle_sub("1.3")]
	var game: Game = _begin([_chapter(1, subs)] as Array[CampaignTypes.ChapterDef])
	var story: StoryFlow = _flow.story
	var scene: StoryScene = _play(game, "1.1")
	game.loop.step_now(30)
	check(scene != null and float(scene.state["meters"]["grace"]) == 70.0, "nothing given while it runs")
	var pause: StoryPauseScene = _open_pause(game)
	if pause == null:
		_end(game)
		return
	_press(pause.menu, "SKIP SCENE")
	(game.scenes.top as ConfirmScene).menu.rows[0].item.action.call()
	_to_midpoint(game)
	check(CampaignRules.is_complete(story.state, "1.1"), "SKIP SCENE: 1.1 complete")
	check_eq(float(story.state["meters"]["grace"]), 75.0, "SKIP SCENE: the step settled, then committed")
	check_eq(float(((_saved() as Dictionary)["meters"] as Dictionary)["grace"]), 75.0, "saved so")
	# debug_skip_current (the playtest's time cap): the same, logged as skipped.
	story.autopilot = Autopilot.PilotPolicy.new()
	scene = _play(game, "1.2")
	game.loop.step_now(30)
	story.debug_skip_current()
	check_eq(float(story.state["meters"]["grace"]), 80.0, "debug_skip_current: settled, then committed")
	check(story.play_log.size() == 1 and story.play_log[0]["skipped"] == true
		and float((story.play_log[0]["meters"] as Dictionary)["grace"]) == 80.0, "logged skipped, with what it gave")
	_end(game)


func test_the_autopilots_log_holds_the_forage_after_the_scene_and_a_copy_of_the_meters() -> void:
	var forage: Callable = func(ctx: StoryScene) -> void:
		var b: Dictionary = ctx.state["belly"]
		b["treats"] = 4.0
		b["poops"] = 2.0
		b["shooed"] = 1.0
		Kit.find_piece(ctx.state, "pennon")
		ctx.apply({"grace": 5.0})
	var subs: Array[CampaignTypes.SubLevelDef] = [_sub("1.1", "THE FORAGE", 0.1, forage), _sub("1.2", "THE WAIT", 0.1)]
	var game: Game = _begin([_chapter(1, subs)] as Array[CampaignTypes.ChapterDef])
	var story: StoryFlow = _flow.story
	story.autopilot = Autopilot.PilotPolicy.new()
	story.debug_play("1.1")
	check(_until(game, func() -> bool: return story.play_log.size() == 1), "1.1 logged")
	if story.play_log.size() != 1:
		_end(game)
		return
	var entry: Dictionary = story.play_log[0]
	check_eq(JsJson.stringify(entry["forage"]), '{"treats":4,"poops":2,"shooed":1,"kit":1}', "the forage after it")
	check_eq(JsJson.stringify(entry["meters"]), '{"sentiment":20,"supervillained":10,"grace":75,"standing":50}',
		"its meters")
	check(not is_same(entry["meters"], story.state["meters"]), "a copy of the campaign's meters")
	_end(game)


# ------------------------------------------------------------------ debug_play, story_ids, Sv

func test_debug_play_plays_it_on_an_attempt_replacing_the_stack() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	_flow.to_title()
	story.play_as = "sbrimbrulon"
	game.audio.set_track("intro")
	story.debug_play("UI")
	var scene: StoryScene = _story_on(game)
	check(scene != null and game.scenes.all.size() == 1, "the story scene alone on the stack")
	check_eq(scene.sub.id, "UI", "the sub-level")
	check(scene.chapter == StoryUiScene.CHAPTER, "its chapter")
	check(not is_same(scene.state, story.state) and JsJson.stringify(scene.state) == JsJson.stringify(story.state),
		"an attempt: the campaign's copy")
	check_eq(scene.play_as, "sbrimbrulon", "played as the story's dog")
	check(not scene.restarted and scene.pilot == null, "not restarted, no autopilot")
	check(game.audio.current_track() == "greenzone" and game.audio.wants_music(), "the chapter's music, started")
	_end(game)


func test_debug_play_an_unknown_id_opens_the_menu_with_a_warning_naming_it() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var warned: WarningLog = WarningLog.new()
	OS.add_logger(warned)
	# 9.1: no level 9 (until phase 14 the first sub-level of a level not ported yet: 8.1, 7.1 before 13, 5.1 before 12,
	# 4.1 before 11, 2.1 before 10).
	story.debug_play("9.1")
	OS.remove_logger(warned)
	check(warned.warnings.size() == 1 and warned.warnings[0].contains(
		"[story] no sub-level '9.1' in the chapters (1.1 1.2 1.3 1.4 1.5 2.1 2.2 2.3 3.1 3.2 3.3 3.4 4.1 4.2 4.3 "
		+ "5.1 5.2 5.3 5.4 5.5 6.1 6.2 6.3 7.1 7.2 7.3 7.4 7.5 7.6 7.7 7.8 7.9 8.1 8.2 8.3 8.4): the story's menu"),
		"a warning naming it and the chapters' ones (%s)" % str(warned.warnings))
	check(game.scenes.top is StoryMenuScene and game.scenes.all.size() == 1, "the story's menu (%s)" % _kind_on(game))
	var none: Array[CampaignTypes.ChapterDef] = []
	Chapters.CHAPTERS = none
	warned = WarningLog.new()
	OS.add_logger(warned)
	story.debug_play("1.1")
	OS.remove_logger(warned)
	check(warned.warnings.size() == 1 and warned.warnings[0].contains("in the chapters (none)"),
		"no chapter (%s)" % str(warned.warnings))
	_end(game)


func test_story_ids_list_the_scripted_sub_levels_of_the_chapters() -> void:
	var game: Game = _begin()
	check_eq(StoryFlow.story_ids(), ["1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "3.1", "3.2", "3.3",
		"3.4", "4.1", "4.2", "4.3", "5.1", "5.2", "5.3", "5.4", "5.5", "6.1", "6.2", "6.3", "7.1", "7.2", "7.3", "7.4", "7.5",
		"7.6", "7.7", "7.8", "7.9", "8.1", "8.2", "8.3", "8.4"] as Array[String],
		"the eight levels (ported in 08, 10, 11, 12, 13, 14): their scripted sub-levels, not the walk (1.0)")
	var test: Array[CampaignTypes.ChapterDef] = [_test_chapter()]
	Chapters.CHAPTERS = test
	check_eq(StoryFlow.story_ids(), ["T.1", "T.2"] as Array[String], "the chapters' sub-levels in order, not the walk")
	var bridge: Node = _new_sv()
	check_eq(bridge.call("story_ids"), [] as Array[String], "Sv without a story (the edition): none")
	bridge.call("attach", game, Args.from_search(""), _flow, _flow.story)
	check_eq(bridge.call("story_ids"), ["T.1", "T.2"] as Array[String], "Sv's: the story's")
	bridge.free()
	_end(game)


## A bridge of the test's own (the autoload's script: the test runner has no /root/Sv); freed by the test.
static func _new_sv() -> Node:
	return (load("res://src/automation/sv.gd") as GDScript).new()


func test_sv_plays_a_story_and_its_scene_is_the_top_with_story() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
	var bridge: Node = _new_sv()
	bridge.call("attach", game, Args.from_search("?story=UI"), _flow)
	var none: Array = [null]
	expect_errors(1, func() -> void: none[0] = bridge.call("play_story", "UI"), "no story: an error")
	check(none[0] == null, "and nothing")
	bridge.call("attach", game, Args.from_search("?story=UI"), _flow, story)
	var got: SvScene = bridge.call("play_story", "UI")
	check(got is StoryScene and got == game.scenes.top, "the story scene on top")
	check(bridge.call("scene") == got, "scene(): the top with --story")
	var d: Dictionary = (got as StoryScene).debug_state()
	check_eq(d["sub"], "UI", "debug_state")
	(got as StoryScene).debug_skip()
	check(bridge.call("top") == got, "debug_skip keeps it on top")
	# An unknown id: the story's menu (a warning), no story scene.
	var unknown: SvScene = bridge.call("play_story", "9.9")
	check(unknown == null and game.scenes.top is StoryMenuScene, "an unknown id: null, the menu (%s)" % _kind_on(game))
	# Without --story, scene() is the flow's current (the title's park) or the top.
	_flow.to_title()
	bridge.call("attach", game, Args.from_search(""), _flow, story)
	check(bridge.call("scene") == _flow.current and _flow.current != null, "scene() without --story: the park")
	# The trace runner's --story is not the page's (ts_trace.mjs opens it without story=): as without.
	bridge.call("attach", game, Args.from_search("?runner=trace&story=UI"), _flow, story)
	check(bridge.call("scene") == _flow.current, "scene() under the trace runner: as without --story")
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
	var flow: Flow = _flow
	flow.to_title()
	# The title's glitch in, over (a pick waits for no transition).
	game.loop.step_now(60)
	flow.open_debug()
	var menu: DebugMenuScene = game.scenes.top as DebugMenuScene
	check(menu != null, "the DEBUG menu over the title")
	# The eight levels (ported in phases 08, 10, 11, 12, 13 and 14): their sub-levels, the Green Zone walk (1.0) first,
	# titles cut to 18 characters.
	var ported: Array[String] = ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "3.1", "3.2", "3.3", "3.4",
		"4.1", "4.2", "4.3", "5.1", "5.2", "5.3", "5.4", "5.5", "6.1", "6.2", "6.3", "7.1", "7.2", "7.3", "7.4", "7.5", "7.6",
		"7.7", "7.8", "7.9", "8.1", "8.2", "8.3", "8.4"]
	check_eq(DebugMenuScene.scene_ids(), ported, "scene_ids")
	menu.actions["play_scene"].call()
	var level1: DebugListScene = game.scenes.top as DebugListScene
	check(level1 != null and Array(level1.names) == Array(ported), "the eight levels' sub-levels")
	# Three pages since phase 14 (two in 12 and 13; 17 entries a page in the 400 x 860 window): the page row turns to the
	# next.
	check_eq(Runner.row_labels(level1.menu), PackedStringArray(["1.0 The Green Zone", "1.1 A bucket on hi",
		"1.2 What a knight ", "1.3 The toll at th", "1.4 Santina's ball", "1.5 His own bed", "2.1 One step from ",
		"2.2 Names on a lis", "2.3 A coat of mail", "3.1 Look at those ", "3.2 The price of p", "3.3 The art of wee",
		"3.4 Nobody leaves ", "4.1 Veni Creator", "4.2 Horses below d", "4.3 Rumours on dec", "5.1 A small favour",
		"PAGE 1/3", "BACK"]), "their rows")
	level1._next_page()
	check_eq(Runner.row_labels(level1.menu), PackedStringArray(["5.2 A cross above ", "5.3 Whose orders?",
		"5.4 A letter for R", "5.5 Winter at Zara", "6.1 Short rations", "6.2 A prince on cr", "6.3 On their knees",
		"7.1 Looking both w", "7.2 The Doge's ban", "7.3 Stay beside Pi", "7.4 A city to visi", "7.5 Unpaid promise",
		"7.6 A third Alexio", "7.7 The hole in th", "7.8 Whose street w", "7.9 The common pil", "8.1 Falling to pie",
		"PAGE 2/3", "BACK"]), "the second page's rows")
	level1._next_page()
	check_eq(Runner.row_labels(level1.menu), PackedStringArray(["8.2 What he can te", "8.3 The vanguard o",
		"8.4 At Santina's g", "PAGE 3/3", "BACK"]), "the third page's rows")
	level1.back()
	check(game.scenes.top == menu, "BACK: the DEBUG menu")
	# None ported (as in phase 07): one row saying so, which does nothing; BACK.
	var none: Array[CampaignTypes.ChapterDef] = []
	Chapters.CHAPTERS = none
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
	var test: Array[CampaignTypes.ChapterDef] = [_test_chapter(100.0)]
	Chapters.CHAPTERS = test
	menu.actions["play_scene"].call()
	list = game.scenes.top as DebugListScene
	check(Array(list.names) == ["T.0", "T.1", "T.2"], "the ported sub-levels (%s)" % str(list.names))
	check_eq(Runner.row_labels(list.menu),
		PackedStringArray(["T.0 THE WALK", "T.1 THE FIRST OF T", "T.2 THE SECOND", "BACK"]), "their rows")
	check(not game.transition.busy, "no transition running")
	list.pick("T.1")
	check(game.transition.busy, "a glitch")
	game.loop.step_now(30)
	var scene: StoryScene = _story_on(game)
	check(scene != null and scene.sub.id == "T.1" and game.scenes.all.size() == 1, "T.1 played, the stack replaced")
	# Its MENU: the story's pause (the story's own, since phase 09).
	_open_pause(game)
	check(game.scenes.all.size() == 2 and game.scenes.all[0] == scene, "its MENU: the story's pause over it")
	# Level 1's 1.0 (`greenZone: 1`): the Green Zone walk as the story plays it (StoryFlow.startSub:
	# Flow.playGreenZone, WalkFlow.play_with_briefing), the stack replaced at the glitch's midpoint by the walk, not yet
	# active, with its briefing over it.
	Chapters.CHAPTERS = _chapters_was
	flow.to_title()
	game.loop.step_now(60)
	flow.open_debug()
	menu = game.scenes.top as DebugMenuScene
	menu.actions["play_scene"].call()
	list = game.scenes.top as DebugListScene
	list.pick("1.0")
	check(game.transition.busy, "1.0: a glitch")
	game.loop.step_now(30)
	var all: Array[SvScene] = game.scenes.all
	check(all.size() == 2 and all[0] is GameScene and all[1] is BriefingScene, "1.0: the briefing over the walk (%s)"
		% _kind_on(game))
	if all.size() == 2 and all[0] is GameScene:
		var walk: GameScene = all[0]
		check(not walk.active and float(walk.level_def["number"]) == 1.0,
			"the Green Zone walk, LEVEL_1, waiting for the briefing")
	check(_story_on(game) == null and _flow.story.play_log.is_empty(), "no story scene, nothing logged")
	# Made without a flow: a pick does nothing.
	var alone: DebugMenuScene = DebugMenuScene.new(game)
	var top_was: SvScene = game.scenes.top
	alone.play_scene("T.1")
	game.loop.step_now(30)
	check(game.scenes.top == top_was, "without a flow: nothing (%s)" % _kind_on(game))
	_end(game)


# ------------------------------------------------------------------ the trace's story line

func test_the_trace_line_of_a_story_scene_is_ts_traces() -> void:
	var game: Game = _begin()
	var story: StoryFlow = _flow.story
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
