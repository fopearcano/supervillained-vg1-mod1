extends TestCase
## Godot-only (the TS has no test of src/story/band.ts nor of src/story/bandThing.ts): the One-Dog Band in the scenes,
## godot/src/story/band.gd (BandSteps) on a real StoryScene over a stage (a Game built headless outside the tree, as
## test_story_steps.gd builds one; the scene a subclass writing down its `notice`, `say`, `hush_music` and `later` calls
## and passing them on, the AudioEngine one writing down its `play` calls), its expectations read off the TS line by line:
## - discover_instrument and discover_radiator: told once (a second find tells nothing), their notices, colours and
##   delays (`after`, + 0.5, + 1), the first find's PLAY IT IN THE WONDERS BOOK (PAUSE) (before the finale's test), the
##   finale with the band complete and the radiator struck, the radiator's missing count (6, 5, 2, ONE MORE, none) and
##   THE BAND IS IN THE WONDERS BOOK (PAUSE) only with none found; band_played; show_instrument's close-up and line;
## - play_instrument and knock_radiator: the sounds, their options in the TS's key order (always, rate, delay), the
##   knock's rates and delays (STORY.BAND.KNOCK_RATES, KNOCK_GAPS in turn), the thing struck (or none);
## - band_spot: only the modes 'scene' and 'bark' play (nothing read or done for another), the radius (a custom one
##   at its exact distance and the double below, the default INSPECT_RADIUS, 0 kept as 0: `??` not `||`), the face
##   turned towards it (the facing kept on the spot itself), the music hushed only while it has not been played, the
##   find's notices after SHOW_DELAY + SHOWCASE.SECONDS and the close-up's `later`, every playing played; the close-up
##   shown only for the last playing (two playings 0.3 s apart: none at the first's time, one at the second's); the
##   answer's `later`, its single flight (a second bark meanwhile plays but sends no second answer), its find after
##   it, and a new flight once it came; on_update: the thing's cue (`not played`, every update, a thing absent or null),
##   the hint said once over the spot within hintRadius (at its exact distance, not the double below; the default
##   HINT_RADIUS; 0 kept as 0), never once it has been played, `at` not read once hinted or played;
## - band_walk: its options (keys objective, goal, noRun, speed, forage, action, onAction, onPerform, onUpdate in that
##   order, the absent ones null), LOOK by default and its "..." over him, BARK's onAction null, an empty action kept,
##   onUpdate the spot's then the walk's own with the same arguments; its recording (S's recording mode): the notes
##   bandSpot and bandWalk and the walk's record and token, against 4.1's skeleton (campaign/skeleton/4.1, the TS's);
## - place_thing: a BandThing of that kind on the stage, at its place and lift (0 by default);
## - BandArt's and BandWorldArt's drawings by frame against the TS's (band_thing/art): which baked drawing a key and a
##   frame give (its size; the same texture where the TS gives the same, a baked region of its own where it gives
##   another), asked in the TS's order and afresh in the reverse one (a frame past the wrap first), the close-ups;
## - BandThing (godot/src/story/band_thing.gd) against the TS's (band_thing/runs, scripts/godot/dump/band_thing.dump.ts:
##   every WorldThing made at three places, then run through strikes, exact dts that leave the strike at its edges,
##   lowered, mirrored and cue switched): the cull box and place, each frame's size, and after every call the body's
##   frame, x and scale x, the note's visibility, frame and place, the clocks `time` and `struck`, all exact; the
##   sprites' offsets are the anchors' fractions of the frame's size (PIXI's anchor kept when the texture changes).
##   The place is compared as a number: PIXI's ObservablePoint keeps +0 where Math.round gives -0 from 0 (Entity.sync
##   keeps the -0: drawing only).

const SCRATCH: String = "user://test-storage/band-steps/"
const DT: float = 1.0 / 60.0
## The view the scenes are laid out for.
const W: float = 216
const H: float = 400
const CAST: Array[String] = ["zampano"]
const STAGE: String = "neighborhood"
## 1.25's double below (0x3ff3ffffffffffff).
const BELOW_1_25: String = "d:3ff3ffffffffffff"

var _bank_was: String = ""


## The scene with its notices, lines, hushes and timers written down (then passed on).
class LogScene extends StoryScene:
	var calls: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		calls.append(["notice", text, color, delay])
		super.notice(text, color, delay)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		calls.append(["say", text, at, color])
		super.say(text, at, color)

	func hush_music(seconds: float = Config.STORY.BAND.HUSH_SECONDS) -> void:
		calls.append(["hush", seconds])
		super.hush_music(seconds)

	func later(seconds: float, run: Callable) -> void:
		calls.append(["later", seconds])
		super.later(seconds, run)


## The AudioEngine with its `play` calls written down: [name, options].
class SoundLog extends AudioEngine:
	var played: Array = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append([sound_name, opts.duplicate()])
		return super.play(sound_name, opts)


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
	return Game.new()


func _end(game: Game, scene: LogScene) -> void:
	scene.exit()
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()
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


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## A scene of a test level 1 (no Sentiment fades), entered, its script one long wait, its stage STAGE set: the calls
## the setting made forgotten.
func _scene(game: Game) -> LogScene:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION",
		func() -> Array: return [S.wait(1000.0)])
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = 1
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	var scene: LogScene = LogScene.new(game, CampaignRules.new_campaign(), chapter, sub, StoryHooks.new())
	scene.resize(W, H)
	game.input.clear_pending()
	scene.enter()
	scene.set_stage(STAGE)
	scene.calls.clear()
	return scene


## The scene's calls since the last look against `want` (strings and bools equal, numbers exactly, a Vec2 by its x
## and y, or the same object when `want` holds it), then forgotten.
func _calls(scene: LogScene, want: Array, msg: String) -> void:
	var got: Array = scene.calls.duplicate()
	scene.calls.clear()
	if got.size() != want.size():
		failures.append("%s: %s: expected the calls %s, got %s" % [current, msg, _show_calls(want), _show_calls(got)])
		return
	for k: int in want.size():
		var g: Array = got[k]
		var e: Array = want[k]
		var same: bool = g.size() == e.size()
		for i: int in mini(g.size(), e.size()):
			if e[i] is float or e[i] is int:
				same = same and (g[i] is float or g[i] is int) and JsNumber.raw(float(g[i])) == JsNumber.raw(float(e[i]))
			elif e[i] is SvProjection.Vec2:
				same = same and g[i] is SvProjection.Vec2 and JsNumber.raw(g[i].x) == JsNumber.raw(e[i].x) \
					and JsNumber.raw(g[i].y) == JsNumber.raw(e[i].y)
			else:
				same = same and typeof(g[i]) == typeof(e[i]) and g[i] == e[i]
		if not same:
			failures.append("%s: %s: call %d: expected %s, got %s" % [current, msg, k, _show_calls([e]), _show_calls([g])])


static func _show_calls(calls: Array) -> String:
	var out: PackedStringArray = []
	for c: Array in calls:
		var parts: PackedStringArray = []
		for v: Variant in c:
			if v is SvProjection.Vec2:
				parts.append("(%s, %s)" % [String.num(v.x, 17), String.num(v.y, 17)])
			elif v is float:
				parts.append(String.num(v, 17))
			else:
				parts.append(str(v))
		out.append("[%s]" % ", ".join(parts))
	return "[%s]" % ", ".join(out)


## The player's place on the stage, as a fresh Vec2.
static func _at_player(scene: StoryScene) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(scene.player.gx, scene.player.gy)


## A spot's `at`: `p0` moved by (dx, dy), a fresh Vec2 each call, counted in `sc["at"]`.
static func _at(sc: Dictionary, p0: SvProjection.Vec2, dx: float, dy: float) -> Callable:
	return func(_ctx: StoryScene) -> SvProjection.Vec2:
		sc["at"] = int(sc["at"]) + 1
		return SvProjection.Vec2.new(p0.x + dx, p0.y + dy)


## A spot's `play`, counted in `sc["plays"]`.
static func _play(sc: Dictionary) -> Callable:
	return func(_ctx: StoryScene) -> void: sc["plays"] = int(sc["plays"]) + 1


## The band's state: `found` (in the book's order) and the radiator.
static func _band(scene: StoryScene, found: Array, radiator: bool) -> void:
	scene.state["band"] = {"found": [], "radiator": radiator}
	for id: Variant in found:
		CampaignBand.find_instrument(scene.state, str(id))


## Steps the scene by DT until `done` (a Callable of no argument) holds, at most `max_steps`; the steps taken.
static func _step_until(scene: StoryScene, done: Callable, max_steps: int) -> int:
	var n: int = 0
	while n < max_steps and not done.call():
		scene.update(DT)
		n += 1
	return n


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


# ------------------------------------------------------------------ the finds

func test_an_instrument_found_is_told_once_with_where_to_play_it_and_the_finale() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var pink: String = Config.C.pink
	check(BandSteps.discover_instrument(scene, "echo-bucket"), "the first find")
	_calls(scene, [["notice", "ONE-DOG BAND: ECHO BUCKET", pink, 0.0],
		["notice", "PLAY IT IN THE WONDERS BOOK (PAUSE)", pink, 0.5]], "the first find: where to play it, 0.5 s after")
	check_eq(scene.state["band"]["found"], ["echo-bucket"], "found")
	check(not BandSteps.discover_instrument(scene, "echo-bucket", 2.0), "found again")
	_calls(scene, [], "found again: nothing told")
	check(BandSteps.discover_instrument(scene, "silver-trumpet", 3.3), "the second")
	_calls(scene, [["notice", "ONE-DOG BAND: SILVER TRUMPET", pink, 3.3]], "the second: its name only, after 3.3 s")
	for id: String in ["squeak-pulley", "last-chalk", "campaign-pot"]:
		BandSteps.discover_instrument(scene, id)
	scene.calls.clear()
	check(BandSteps.discover_instrument(scene, "mail-rings", 1.0), "the sixth")
	_calls(scene, [["notice", "ONE-DOG BAND: ALEAUME'S MAIL RINGS", pink, 1.0]], "the sixth, no radiator: no finale")
	check_eq(scene.state["band"]["found"], ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "campaign-pot",
		"mail-rings"], "found in the book's order")
	# The band complete with the radiator struck: the whole band.
	_band(scene, ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "mail-rings"], true)
	check(BandSteps.discover_instrument(scene, "campaign-pot", 0.25), "the last with the radiator struck")
	_calls(scene, [["notice", "ONE-DOG BAND: THE COOK'S CAMPAIGN POT", pink, 0.25],
		["notice", "THE WHOLE BAND PLAYS IN THE WONDERS BOOK", pink, 0.25 + 0.5]], "the finale")
	# The radiator struck first, then a first find: where to play it (the finale is not reached).
	_band(scene, [], true)
	check(BandSteps.discover_instrument(scene, "last-chalk", 7.0), "a first find after the radiator")
	_calls(scene, [["notice", "ONE-DOG BAND: THE LAST PIECE OF CHALK", pink, 7.0],
		["notice", "PLAY IT IN THE WONDERS BOOK (PAUSE)", pink, 7.5]], "a first find after the radiator")
	_end(game, scene)


func test_the_radiator_is_told_once_with_the_instruments_still_missing() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var pink: String = Config.C.pink
	check(BandSteps.discover_radiator(scene, 1.5), "struck")
	_calls(scene, [["notice", "ONE-DOG BAND: A DRUMMER", pink, 1.5],
		["notice", "6 MORE INSTRUMENTS AND THE BAND PLAYS", pink, 2.0],
		["notice", "THE BAND IS IN THE WONDERS BOOK (PAUSE)", pink, 2.5]], "none found: six missing, where the band is")
	check_eq(scene.state["band"]["radiator"], true, "the radiator struck")
	check(not BandSteps.discover_radiator(scene, 1.5), "struck again")
	_calls(scene, [], "struck again: nothing told")
	_band(scene, ["silver-trumpet"], false)
	check(BandSteps.discover_radiator(scene), "one found")
	_calls(scene, [["notice", "ONE-DOG BAND: A DRUMMER", pink, 0.0],
		["notice", "5 MORE INSTRUMENTS AND THE BAND PLAYS", pink, 0.5]], "one found: five missing, no PAUSE line")
	_band(scene, ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk"], false)
	check(BandSteps.discover_radiator(scene, 0.1), "four found")
	_calls(scene, [["notice", "ONE-DOG BAND: A DRUMMER", pink, 0.1],
		["notice", "2 MORE INSTRUMENTS AND THE BAND PLAYS", pink, 0.1 + 0.5]], "four found: two missing")
	_band(scene, ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "mail-rings"], false)
	check(BandSteps.discover_radiator(scene, 3.0), "five found")
	_calls(scene, [["notice", "ONE-DOG BAND: A DRUMMER", pink, 3.0],
		["notice", "ONE MORE INSTRUMENT AND THE BAND PLAYS", pink, 3.5]], "five found: one more")
	_band(scene, CampaignBand.BAND_IDS, false)
	check(BandSteps.discover_radiator(scene, 2.0), "six found")
	_calls(scene, [["notice", "ONE-DOG BAND: A DRUMMER", pink, 2.0],
		["notice", "THE WHOLE BAND PLAYS IN THE WONDERS BOOK", pink, 2.5]], "all six: the whole band")
	_end(game, scene)


func test_band_played_reads_the_attempt_and_show_instrument_shows_the_close_up() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	check(not BandSteps.band_played(scene, "radiator"), "the radiator not struck")
	check(not BandSteps.band_played(scene, "mail-rings"), "the rings not found")
	_band(scene, ["mail-rings"], false)
	check(BandSteps.band_played(scene, "mail-rings"), "the rings found")
	check(not BandSteps.band_played(scene, "radiator"), "the radiator is not an instrument")
	_band(scene, [], true)
	check(BandSteps.band_played(scene, "radiator"), "the radiator struck")
	check(not BandSteps.band_played(scene, "mail-rings"), "an instrument is not the radiator")
	check(not scene.showcase.visible, "no close-up yet")
	BandSteps.show_instrument(scene, "campaign-pot")
	check(scene.showcase.visible, "the pot's close-up")
	check(scene.showcase._picture_tex == BandArt.close_up_art("campaign-pot"), "the pot with its pestle")
	check_eq(_text_of(scene.showcase._caption), "THE DENT IS WHERE THE PESTLE GOES.", "its line")
	scene.showcase.hide_showcase()
	_step_until(scene, func() -> bool: return not scene.showcase.visible, 600)
	BandSteps.show_instrument(scene, "radiator")
	check(scene.showcase._picture_tex == BandArt.close_up_art("radiator"), "the radiator's close-up")
	check_eq(_text_of(scene.showcase._caption), "IT KEEPS TIME. NOBODY ASKED IT TO.", "the radiator's line")
	_end(game, scene)


func test_the_instruments_sound_and_the_radiators_knock() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	BandSteps.play_instrument(scene, "mail-rings")
	BandSteps.play_instrument(scene, "squeak-pulley", 0.5, 2.25)
	check_eq(sounds.played, [["bandRings", {"always": true, "rate": 1.0, "delay": 0.0}],
		["bandPulley", {"always": true, "rate": 0.5, "delay": 2.25}]], "the sounds, every time")
	check_eq((sounds.played[0][1] as Dictionary).keys(), ["always", "rate", "delay"], "the options' order")
	sounds.played.clear()
	var thing: BandThing = BandSteps.place_thing(scene, "radiator", _at_player(scene))
	BandSteps.knock_radiator(scene, thing)
	# radiatorKnock: a strike per rate, the gaps in turn.
	var rates: Array = Config.STORY.BAND.KNOCK_RATES
	var gaps: Array = Config.STORY.BAND.KNOCK_GAPS
	check_eq(rates.size(), 3, "three strikes")
	var want: Array = []
	var at: float = 0.0
	for k: int in rates.size():
		if k > 0:
			at += float(gaps[(k - 1) % gaps.size()])
		want.append(["bandRadiator", {"always": true, "rate": float(rates[k]), "delay": at}])
	check_eq(sounds.played.size(), want.size(), "the knock's strikes")
	for k: int in mini(sounds.played.size(), want.size()):
		check_eq(sounds.played[k][0], "bandRadiator", "strike %d" % k)
		var o: Dictionary = sounds.played[k][1]
		check_eq(o.keys(), ["always", "rate", "delay"], "strike %d's options" % k)
		check_eq(o["always"], true, "strike %d always" % k)
		check_bits(float(o["rate"]), float(want[k][1]["rate"]), "strike %d's rate" % k)
		check_bits(float(o["delay"]), float(want[k][1]["delay"]), "strike %d's delay" % k)
	check_bits(float(sounds.played[1][1]["delay"]), 0.21, "the second 0.21 s after the first")
	check_bits(thing._struck, Config.STORY.BAND.THING_ANIM, "the radiator shakes")
	sounds.played.clear()
	BandSteps.knock_radiator(scene, null)
	check_eq(sounds.played.size(), 3, "no thing: the knock all the same")
	game.audio = audio_was
	sounds.free()
	_end(game, scene)


func test_place_thing_stands_an_instrument_on_the_stage() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var p0: SvProjection.Vec2 = _at_player(scene)
	var at: SvProjection.Vec2 = SvProjection.Vec2.new(p0.x + 1.25, p0.y - 0.5)
	var pot: BandThing = BandSteps.place_thing(scene, "pot", at, 2.0)
	check(scene.world.entities.has(pot), "on the stage")
	check_eq(pot.kind, "pot", "a pot")
	check_bits(pot.gx, at.x, "gx")
	check_bits(pot.gy, at.y, "gy")
	check_bits(pot.z, 2.0, "lifted")
	check(pot.cue, "its note shows")
	var board: BandThing = BandSteps.place_thing(scene, "board", p0)
	check_bits(board.z, 0.0, "z 0 by default")
	check_eq(board.kind, "board", "a board")
	check(scene.world.entities.has(board), "the board on the stage too")
	_end(game, scene)


# ------------------------------------------------------------------ a spot

func test_a_spot_plays_only_for_the_action_and_the_bark_within_its_radius() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var w: WalkStep.WalkState = WalkStep.WalkState.new()
	var p0: SvProjection.Vec2 = _at_player(scene)
	var sc: Dictionary = {"at": 0, "plays": 0}
	var spot: Dictionary = BandSteps.band_spot({"id": "squeak-pulley", "at": _at(sc, p0, 0.75, 1.0), "radius": 1.25,
		"hint": "SQUEAK", "play": _play(sc)})
	check_eq(spot.keys(), ["onPerform", "onUpdate"], "the hooks")
	var perform: Callable = spot["onPerform"]
	scene.player.face("N")
	for mode: String in ["sword", "shield", "", "SCENE", "BARK"]:
		check(not perform.call(scene, w, mode), "'%s' does not play" % mode)
	check_eq([sc["at"], sc["plays"]], [0, 0], "nothing read nor played for another mode")
	_calls(scene, [], "nothing done for another mode")
	check_eq(scene.player.facing, "N", "not turned")
	# 'scene', at the radius's exact distance (hypot(0.75, 1) = 1.25): it plays, turned towards it.
	check(perform.call(scene, w, "scene"), "the action within reach")
	check_eq(sc["plays"], 1, "played")
	check_eq(scene.player.facing, SvProjection.dir_from_grid_vector(0.75, 1.0, "N"), "turned towards it")
	check_eq(scene.player.facing, "S", "towards it: S")
	var after: float = Config.STORY.BAND.SHOW_DELAY + Config.STORY.SHOWCASE.SECONDS
	var pink: String = Config.C.pink
	_calls(scene, [["hush", Config.STORY.BAND.HUSH_SECONDS],
		["notice", "ONE-DOG BAND: SQUEAKING PULLEY", pink, after],
		["notice", "PLAY IT IN THE WONDERS BOOK (PAUSE)", pink, after + 0.5],
		["later", Config.STORY.BAND.SHOW_DELAY]], "the music hushed, the find told after the close-up, the close-up later")
	check_eq(scene.state["band"]["found"], ["squeak-pulley"], "found for the attempt")
	# Played again ('bark'): played, the music not hushed, nothing told, the close-up again.
	scene.player.face("N")
	check(perform.call(scene, w, "bark"), "the bark within reach")
	check_eq(sc["plays"], 2, "played again")
	_calls(scene, [["later", Config.STORY.BAND.SHOW_DELAY]], "played again: no hush, nothing told")
	# The double below the distance: out of reach.
	var sc2: Dictionary = {"at": 0, "plays": 0}
	var near: Callable = BandSteps.band_spot({"id": "squeak-pulley", "at": _at(sc2, p0, 0.75, 1.0),
		"radius": JsNumber.from_bits(BELOW_1_25), "hint": "SQUEAK", "play": _play(sc2)})["onPerform"]
	check(not near.call(scene, w, "scene"), "a hair out of reach")
	check(not near.call(scene, w, "bark"), "a hair out of reach (bark)")
	check_eq([sc2["at"], sc2["plays"]], [2, 0], "read, not played")
	_calls(scene, [], "out of reach: nothing")
	# The default radius, INSPECT_RADIUS (1.6): 1.5 away plays, 1.75 away does not (HINT_RADIUS would).
	var sc3: Dictionary = {"at": 0, "plays": 0}
	check(BandSteps.band_spot({"id": "mail-rings", "at": _at(sc3, p0, 1.5, 0.0), "hint": "H", "play": _play(sc3)})[
		"onPerform"].call(scene, w, "scene"), "1.5 away: within INSPECT_RADIUS")
	check_eq(scene.player.facing, SvProjection.dir_from_grid_vector(1.5, 0.0, "S"), "turned towards it")
	check(not BandSteps.band_spot({"id": "mail-rings", "at": _at(sc3, p0, 1.75, 0.0), "hint": "H", "play": _play(sc3)})[
		"onPerform"].call(scene, w, "scene"), "1.75 away: out of INSPECT_RADIUS")
	check_eq(sc3["plays"], 1, "the near one played")
	scene.calls.clear()
	# A radius of 0 is 0 (`??`, not `||`): on the spot it plays, the facing kept; half a tile away it does not.
	var sc4: Dictionary = {"at": 0, "plays": 0}
	scene.player.face("W")
	check(BandSteps.band_spot({"id": "last-chalk", "at": _at(sc4, p0, 0.0, 0.0), "radius": 0.0, "hint": "H",
		"play": _play(sc4)})["onPerform"].call(scene, w, "scene"), "on the spot, radius 0")
	check_eq(scene.player.facing, "W", "on the spot: the facing kept")
	check(not BandSteps.band_spot({"id": "last-chalk", "at": _at(sc4, p0, 0.5, 0.0), "radius": 0.0, "hint": "H",
		"play": _play(sc4)})["onPerform"].call(scene, w, "scene"), "half a tile away, radius 0")
	check_eq(sc4["plays"], 1, "only on the spot")
	_end(game, scene)


func test_the_close_up_shows_only_for_the_last_playing() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var w: WalkStep.WalkState = WalkStep.WalkState.new()
	var p0: SvProjection.Vec2 = _at_player(scene)
	var sc: Dictionary = {"at": 0, "plays": 0}
	var perform: Callable = BandSteps.band_spot({"id": "squeak-pulley", "at": _at(sc, p0, 0.0, 0.0), "hint": "H",
		"play": _play(sc)})["onPerform"]
	var delay: float = Config.STORY.BAND.SHOW_DELAY
	# One playing: its close-up at SHOW_DELAY.
	var t0: float = scene.time
	perform.call(scene, w, "scene")
	_step_until(scene, func() -> bool: return scene.showcase.visible, 600)
	check(scene.showcase.visible, "shown")
	check(scene.time >= t0 + delay and scene.time - DT < t0 + delay, "at SHOW_DELAY (%s after %s)" % [scene.time, t0])
	check(scene.showcase._picture_tex == BandArt.close_up_art("squeak-pulley"), "the pulley's close-up")
	check_eq(_text_of(scene.showcase._caption), "HE SNIFFED IT. NO ANIMAL INSIDE.", "its line")
	scene.showcase.hide_showcase()
	_step_until(scene, func() -> bool: return not scene.showcase.visible, 600)
	# Two playings 0.3 s apart: none at the first's time, the second's at its own.
	var t1: float = scene.time
	perform.call(scene, w, "scene")
	_step_until(scene, func() -> bool: return scene.time >= t1 + 0.3, 600)
	var t2: float = scene.time
	perform.call(scene, w, "bark")
	_step_until(scene, func() -> bool: return scene.showcase.visible or scene.time >= t1 + delay + 4 * DT, 600)
	check(not scene.showcase.visible, "none at the first playing's time")
	_step_until(scene, func() -> bool: return scene.showcase.visible, 600)
	check(scene.showcase.visible, "the last playing's")
	check(scene.time >= t2 + delay and scene.time - DT < t2 + delay, "at the second's SHOW_DELAY")
	check_eq(sc["plays"], 3, "every playing played")
	_end(game, scene)


func test_an_answer_comes_once_after_its_delay_and_finds_it() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var w: WalkStep.WalkState = WalkStep.WalkState.new()
	var p0: SvProjection.Vec2 = _at_player(scene)
	var sc: Dictionary = {"at": 0, "plays": 0, "answers": 0, "ctx": null}
	var answer_after: float = Config.STORY.BAND.ANSWER_DELAY
	var perform: Callable = BandSteps.band_spot({"id": "silver-trumpet", "at": _at(sc, p0, 1.5, 2.0),
		"radius": Config.STORY.BAND.LOWER_RADIUS, "hintRadius": Config.STORY.BAND.LOWER_RADIUS, "hint": "BARK?",
		"play": _play(sc), "answer": {"after": answer_after, "play": func(ctx: StoryScene) -> void:
			sc["answers"] = int(sc["answers"]) + 1
			sc["ctx"] = ctx
			(ctx as LogScene).calls.append(["answer"])}})["onPerform"]
	var pink: String = Config.C.pink
	var t0: float = scene.time
	check(perform.call(scene, w, "bark"), "a bark within LOWER_RADIUS")
	check_eq([sc["plays"], sc["answers"]], [1, 0], "played, not answered yet")
	_calls(scene, [["hush", Config.STORY.BAND.HUSH_SECONDS], ["later", answer_after]], "the answer on its way: nothing found")
	_step_until(scene, func() -> bool: return scene.time >= t0 + 0.1, 600)
	check(perform.call(scene, w, "bark"), "a second bark meanwhile")
	check_eq([sc["plays"], sc["answers"]], [2, 0], "played again, no answer yet")
	_calls(scene, [["hush", Config.STORY.BAND.HUSH_SECONDS]], "not played yet: hushed again; no second answer")
	var n: int = _step_until(scene, func() -> bool: return int(sc["answers"]) > 0, 600)
	check(n > 0 and scene.time >= t0 + answer_after and scene.time - DT < t0 + answer_after, "at ANSWER_DELAY")
	check_eq(sc["answers"], 1, "one answer")
	check(sc["ctx"] == scene, "the answer plays on the scene")
	var after: float = Config.STORY.BAND.SHOW_DELAY + Config.STORY.SHOWCASE.SECONDS
	_calls(scene, [["answer"], ["notice", "ONE-DOG BAND: SILVER TRUMPET", pink, after],
		["notice", "PLAY IT IN THE WONDERS BOOK (PAUSE)", pink, after + 0.5],
		["later", Config.STORY.BAND.SHOW_DELAY]], "the answer, then the find")
	_step_until(scene, func() -> bool: return scene.time >= t0 + 2.0, 600)
	check_eq(sc["answers"], 1, "still one answer")
	scene.calls.clear()
	# The answer came: a new bark sends a new one (played now: no hush, nothing told).
	var t1: float = scene.time
	check(perform.call(scene, w, "scene"), "the action")
	_calls(scene, [["later", answer_after]], "a new answer on its way")
	_step_until(scene, func() -> bool: return int(sc["answers"]) > 1, 600)
	check(scene.time >= t1 + answer_after, "after ANSWER_DELAY")
	_calls(scene, [["answer"], ["later", Config.STORY.BAND.SHOW_DELAY]], "the second answer: found already, the close-up again")
	check_eq(sc["plays"], 3, "three playings")
	_end(game, scene)


func test_a_spots_update_sets_the_cue_and_says_the_hint_once() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var w: WalkStep.WalkState = WalkStep.WalkState.new()
	var p0: SvProjection.Vec2 = _at_player(scene)
	var pink: String = Config.C.pink
	var thing: BandThing = BandSteps.place_thing(scene, "pulley", SvProjection.Vec2.new(p0.x + 0.75, p0.y + 1.0))
	var sc: Dictionary = {"at": 0, "plays": 0, "thing": 0}
	var spot: Dictionary = BandSteps.band_spot({"id": "squeak-pulley", "at": _at(sc, p0, 0.75, 1.0), "hintRadius": 1.25,
		"hint": "SOMETHING ON THE PIER SQUEAKS", "thing": func(_ctx: StoryScene) -> BandThing:
			sc["thing"] = int(sc["thing"]) + 1
			return thing, "play": _play(sc)})
	var update: Callable = spot["onUpdate"]
	scene.player.set_grid_position(p0.x + 5, p0.y)
	thing.cue = false
	update.call(scene, w, DT)
	check(thing.cue, "not played: the note shows")
	check_eq([sc["at"], sc["thing"]], [1, 1], "where it is read")
	_calls(scene, [], "far: no hint")
	thing.cue = false
	scene.player.set_grid_position(p0.x, p0.y)
	update.call(scene, w, DT)
	check(thing.cue, "the note again")
	check_eq(scene.calls.size(), 1, "one hint")
	if scene.calls.size() == 1:
		check(scene.calls[0][2] is SvProjection.Vec2, "said over the spot")
		var p: SvProjection.Vec2 = scene.calls[0][2]
		check(p.x == p0.x + 0.75 and p.y == p0.y + 1.0, "over the spot itself")
	_calls(scene, [["say", "SOMETHING ON THE PIER SQUEAKS", SvProjection.Vec2.new(p0.x + 0.75, p0.y + 1.0), pink]],
		"the hint at the hint radius's exact distance, in pink")
	check_eq(sc["at"], 2, "read")
	update.call(scene, w, DT)
	update.call(scene, w, DT)
	_calls(scene, [], "said once")
	check_eq([sc["at"], sc["thing"]], [2, 4], "hinted: where it is not read again; the thing every time")
	thing.cue = false
	update.call(scene, w, DT)
	check(thing.cue, "the cue kept up after the hint")
	CampaignBand.find_instrument(scene.state, "squeak-pulley")
	update.call(scene, w, DT)
	check(not thing.cue, "played: the note goes")
	# The double below the distance: no hint.
	var sc2: Dictionary = {"at": 0, "plays": 0}
	var below: Callable = BandSteps.band_spot({"id": "last-chalk", "at": _at(sc2, p0, 0.75, 1.0),
		"hintRadius": JsNumber.from_bits(BELOW_1_25), "hint": "CHALK", "play": _play(sc2)})["onUpdate"]
	below.call(scene, w, DT)
	_calls(scene, [], "a hair out of the hint radius")
	# The default, HINT_RADIUS (2.8): 2.5 away hints (INSPECT_RADIUS would not), 3.75 away does not.
	var sc3: Dictionary = {"at": 0, "plays": 0}
	BandSteps.band_spot({"id": "last-chalk", "at": _at(sc3, p0, 2.25, 3.0), "hint": "FAR", "play": _play(sc3)})[
		"onUpdate"].call(scene, w, DT)
	_calls(scene, [], "3.75 away: out of HINT_RADIUS")
	BandSteps.band_spot({"id": "last-chalk", "at": _at(sc3, p0, 1.5, 2.0), "hint": "NEAR", "play": _play(sc3)})[
		"onUpdate"].call(scene, w, DT)
	_calls(scene, [["say", "NEAR", SvProjection.Vec2.new(p0.x + 1.5, p0.y + 2.0), pink]], "2.5 away: within HINT_RADIUS")
	# A hint radius of 0 is 0: on the spot it hints, half a tile away not.
	var sc4: Dictionary = {"at": 0, "plays": 0}
	BandSteps.band_spot({"id": "last-chalk", "at": _at(sc4, p0, 0.5, 0.0), "hintRadius": 0.0, "hint": "OFF",
		"play": _play(sc4)})["onUpdate"].call(scene, w, DT)
	_calls(scene, [], "half a tile away, hint radius 0")
	BandSteps.band_spot({"id": "last-chalk", "at": _at(sc4, p0, 0.0, 0.0), "hintRadius": 0.0, "hint": "ON",
		"play": _play(sc4)})["onUpdate"].call(scene, w, DT)
	_calls(scene, [["say", "ON", p0, pink]], "on the spot, hint radius 0")
	# Played before he comes near: never a hint, where it is never read; no thing, or none yet: nothing to cue.
	var sc5: Dictionary = {"at": 0, "plays": 0}
	var played: Callable = BandSteps.band_spot({"id": "squeak-pulley", "at": _at(sc5, p0, 0.0, 0.0), "hint": "NO",
		"play": _play(sc5)})["onUpdate"]
	played.call(scene, w, DT)
	played.call(scene, w, DT)
	_calls(scene, [], "played already: no hint")
	check_eq(sc5["at"], 0, "played already: not read")
	var none: Callable = BandSteps.band_spot({"id": "radiator", "at": _at(sc5, p0, 9.0, 0.0), "hint": "NO",
		"thing": func(_ctx: StoryScene) -> BandThing: return null, "play": _play(sc5)})["onUpdate"]
	none.call(scene, w, DT)
	_calls(scene, [], "a thing not placed yet")
	_end(game, scene)


# ------------------------------------------------------------------ a calm walk

func test_band_walk_gives_the_walk_its_options_in_order() -> void:
	var game: Game = _begin()
	var scene: LogScene = _scene(game)
	var w: WalkStep.WalkState = WalkStep.WalkState.new()
	var p0: SvProjection.Vec2 = _at_player(scene)
	var sc: Dictionary = {"at": 0, "plays": 0}
	var spot: Dictionary = BandSteps.band_spot({"id": "squeak-pulley", "at": _at(sc, p0, 0.0, 0.0), "hint": "THE HINT",
		"play": _play(sc)})
	var goal: Dictionary = {"reach": "1", "label": "THE PIER"}
	var step: Step = BandSteps.band_walk(spot, {"objective": "LOOK AT IT, OR GO ON", "goal": goal})
	check(step is WalkStep, "a walk")
	var d: Dictionary = (step as WalkStep)._def
	check_eq(d.keys(), ["objective", "goal", "noRun", "speed", "forage", "action", "onAction", "onPerform", "onUpdate"],
		"the options' keys, in the TS literal's order")
	check_eq(d["objective"], "LOOK AT IT, OR GO ON", "objective")
	check(is_same(d["goal"], goal), "the goal as given")
	check_eq([d["noRun"], d["speed"], d["forage"]], [null, null, null], "absent: null (the TS's undefined)")
	check_eq(d["action"], "LOOK", "LOOK by default")
	check(d["onAction"] is Callable and (d["onAction"] as Callable).is_valid(), "LOOK: an action of its own")
	check(d["onPerform"] == spot["onPerform"], "the spot's onPerform")
	check(d["onUpdate"] is Callable and d["onUpdate"] != spot["onUpdate"], "onUpdate: the spot's and the walk's")
	# LOOK at nothing: "..." over him, in white.
	scene.player.set_grid_position(p0.x + 0.5, p0.y)
	(d["onAction"] as Callable).call(scene, w)
	_calls(scene, [["say", "...", SvProjection.Vec2.new(p0.x + 0.5, p0.y), Config.C.white]], "the LOOK's ...")
	# The walk's update is the spot's (no own one here): the hint over the spot.
	(d["onUpdate"] as Callable).call(scene, w, DT)
	_calls(scene, [["say", "THE HINT", p0, Config.C.pink]], "the spot's update")
	# BARK: his plain bark (no onAction); every option passed on; the walk's own onUpdate after the spot's.
	var sc2: Dictionary = {"at": 0, "plays": 0}
	var spot2: Dictionary = BandSteps.band_spot({"id": "silver-trumpet", "at": _at(sc2, p0, 0.0, 0.0), "hint": "BARK?",
		"play": _play(sc2)})
	var own: Array = []
	var bark: Dictionary = (BandSteps.band_walk(spot2, {"objective": "GO TO THE STERN", "action": "BARK", "goal": goal,
		"noRun": true, "speed": 0.5, "forage": false, "onUpdate": func(ctx: StoryScene, ws: WalkStep.WalkState, dt: float) -> void:
			own.append([ctx, ws, dt])
			scene.calls.append(["own"])}) as WalkStep)._def
	check_eq(bark.keys(), ["objective", "goal", "noRun", "speed", "forage", "action", "onAction", "onPerform", "onUpdate"],
		"the same keys")
	check_eq([bark["objective"], bark["noRun"], bark["speed"], bark["forage"], bark["action"]],
		["GO TO THE STERN", true, 0.5, false, "BARK"], "passed on")
	check(bark["onAction"] == null, "BARK: no action of its own")
	check(bark["onPerform"] == spot2["onPerform"], "its spot's onPerform")
	(bark["onUpdate"] as Callable).call(scene, w, 0.25)
	_calls(scene, [["say", "BARK?", p0, Config.C.pink], ["own"]], "the spot's update, then the walk's own")
	check_eq(own.size(), 1, "the walk's own once")
	if own.size() == 1:
		check(own[0][0] == scene and own[0][1] == w, "with the same scene and state")
		check_bits(float(own[0][2]), 0.25, "and dt")
	# An empty action is kept (`??`), with the LOOK's "...".
	var empty: Dictionary = (BandSteps.band_walk(spot, {"objective": "O", "action": "", "goal": goal}) as WalkStep)._def
	check_eq(empty["action"], "", "an empty action kept")
	check(empty["onAction"] is Callable, "not BARK: the ...")
	_end(game, scene)


func test_band_spot_and_band_walk_record_as_the_ts() -> void:
	# 4.1's trumpeter (src/content/campaign/chapters/ch4.ts), built in S's recording mode.
	var answer_play: Callable = func(_ctx: StoryScene) -> void: pass
	var def: Dictionary = {
		"id": "silver-trumpet",
		"at": func(_ctx: StoryScene) -> SvProjection.Vec2: return SvProjection.Vec2.new(0, 0),
		"radius": Config.STORY.BAND.LOWER_RADIUS,
		"hintRadius": Config.STORY.BAND.LOWER_RADIUS,
		"hint": "HIS TRUMPET IS STILL OUT. BARK?",
		"thing": func(_ctx: StoryScene) -> BandThing: return null,
		"play": func(_ctx: StoryScene) -> void: pass,
		"answer": {"after": Config.STORY.BAND.ANSWER_DELAY, "play": answer_play},
	}
	S.begin_recording()
	var spot: Dictionary = BandSteps.band_spot(def)
	var token: Step = BandSteps.band_walk(spot, {
		"objective": "GO TO THE STERN AND WATCH VENICE GO",
		"action": "BARK",
		"goal": {"reach": "4", "label": "THE STERN"},
		"onUpdate": func(_ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void: pass,
	})
	var recs: Array = S.end_recording()
	check(token is S.Token and (token as S.Token).t == 0, "the walk's token")
	var want: Array = []
	for r: Variant in Fixtures.load("campaign/skeleton/4.1"):
		var rd: Dictionary = r
		if rd.get("h") == "bandSpot" or rd.get("h") == "bandWalk" or (not want.is_empty() and rd.get("f") == "walk"
				and want.size() == 2):
			want.append(rd)
	check_eq(want.size(), 3, "the TS's bandSpot, bandWalk and walk records")
	check_eq(recs.size(), 3, "the notes and the walk")
	for k: int in mini(recs.size(), want.size()):
		var got: Dictionary = recs[k]
		var rec: Dictionary = want[k]
		if rec.has("h"):
			check_eq(got.keys(), ["h", "a"], "record %d: a note" % k)
			check_eq(got.get("h"), rec["h"], "record %d's helper" % k)
		else:
			check_eq(got.keys(), ["t", "f", "a"], "record %d: a factory's" % k)
			check_eq(got.get("f"), "walk", "record %d: walk" % k)
			check_eq(got.get("t"), 0.0, "record %d: the first token" % k)
		var diff: String = _record_diff(got.get("a"), rec["a"], "record %d.a" % k)
		check(diff == "", diff)


## A record's encoded value against the TS's (decoded by Fixtures.load): the TS's "<undefined>" for the port's null,
## numbers exactly, the rest equal, dictionaries with their keys in the same order. "" when they agree.
static func _record_diff(got: Variant, want: Variant, at: String) -> String:
	if want is String and want == "<undefined>":
		return "" if got == null else "%s: expected undefined, got %s" % [at, str(got)]
	if want is float or want is int:
		# S.encode writes a double that is no safe integer as its bits ("d:..."), which Fixtures.load decodes.
		var g: Variant = JsNumber.from_bits(got) if got is String and (got as String).begins_with("d:") else got
		var same: bool = (g is float or g is int) and JsNumber.raw(float(g)) == JsNumber.raw(float(want))
		return "" if same else "%s: expected %s, got %s" % [at, str(want), str(got)]
	if want is Array:
		if not (got is Array) or (got as Array).size() != (want as Array).size():
			return "%s: expected %s, got %s" % [at, str(want), str(got)]
		for k: int in (want as Array).size():
			var d: String = _record_diff(got[k], want[k], "%s[%d]" % [at, k])
			if d != "":
				return d
		return ""
	if want is Dictionary:
		if not (got is Dictionary) or (got as Dictionary).keys() != (want as Dictionary).keys():
			return "%s: expected the keys %s, got %s" % [at, str((want as Dictionary).keys()),
				str((got as Dictionary).keys()) if got is Dictionary else str(got)]
		for key: Variant in want:
			var d: String = _record_diff(got[key], want[key], "%s.%s" % [at, key])
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: expected %s, got %s" % [at, str(want), str(got)]
	return ""


# ------------------------------------------------------------------ the drawings by frame, against the TS

func test_the_drawings_by_frame_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("band_thing/art")
	var band: Array = fx["band"]
	var world: Array = fx["world"]
	check_eq(band.size(), 88, "eleven keys, eight frames")
	check_eq(world.size(), 77, "six things and the note, frames -3 to 7")
	# Asked in the TS's order, then afresh in the reverse order (a frame past the wrap asked first: its own drawing).
	for reverse: bool in [false, true]:
		BandArt.reset_for_tests()
		BandWorldArt.reset_for_tests()
		var rows: Array = band.duplicate()
		if reverse:
			rows.reverse()
		_drawings(rows, func(key: String, f: int) -> Textures.Tex: return BandArt.band_art(key, f), "BAND_ART", reverse)
		rows = world.duplicate()
		if reverse:
			rows.reverse()
		_drawings(rows, func(kind: String, f: int) -> Textures.Tex: return BandWorldArt.world_art(kind, f), "worldArt",
			reverse)
	for row: Variant in fx["closeUps"]:
		var r: Array = row
		var t: Textures.Tex = BandArt.close_up_art(str(r[0]))
		check_eq([t.width(), t.height()], [float(r[1]), float(r[2])], "closeUpArt(%s): its size" % r[0])
		check(t == BandArt.band_art(str(r[3]), int(r[4])), "closeUpArt(%s): BAND_ART.%s(%d)" % [r[0], r[3], int(r[4])])
	BandArt.reset_for_tests()
	BandWorldArt.reset_for_tests()


## The drawings of `rows` ([key, frame, width, height, the first frame giving the same texture, the texture's number])
## asked of `art` (key, frame) in that order: each a baked drawing (not the white stand-in) of the TS's size, the same
## texture where the TS gives the same one for the key, and the same baked region exactly where the TS gives the same
## texture (over every key: a key that took another's drawing, or a frame another frame's, shows).
func _drawings(rows: Array, art: Callable, what: String, reverse: bool) -> void:
	var white: Textures.Tex = Textures.white()
	var region_of: Dictionary = {}
	var number_of: Dictionary = {}
	for row: Variant in rows:
		var r: Array = row
		var key: String = r[0]
		var f: int = int(r[1])
		var t: Textures.Tex = art.call(key, f)
		var at: String = "%s %s(%d)%s" % [what, key, f, " (reverse)" if reverse else ""]
		check(t != white, "%s: a drawing" % at)
		check_eq([t.width(), t.height()], [float(r[2]), float(r[3])], "%s: its size" % at)
		var same: int = int(r[4])
		if same != f:
			check(t == art.call(key, same), "%s: frame %d's texture" % [at, same])
		var g: Textures.Region = t.region
		var place: String = "%s|%d|%d|%d|%d" % [g.texture.resource_path if g.texture.resource_path != ""
			else str(g.texture.get_instance_id()), g.x, g.y, g.w, g.h]
		var n: int = int(r[5])
		if region_of.has(n):
			check_eq(place, region_of[n], "%s: texture %d's drawing" % [at, n])
		else:
			region_of[n] = place
			if number_of.has(place):
				failures.append("%s: %s: texture %d drawn as texture %d (%s)" % [current, at, n, int(number_of[place]), place])
			number_of[place] = n


# ------------------------------------------------------------------ BandThing against the TS

func test_a_band_thing_frames_shakes_and_cues_as_the_ts() -> void:
	var runs: Array = Fixtures.load("band_thing/runs")
	check_eq(runs.size(), 18, "three runs of each thing")
	for run: Variant in runs:
		_thing_run(run)


func _thing_run(run: Dictionary) -> void:
	var kind: String = run["kind"]
	var what: String = "%s at (%s, %s)" % [kind, str(run["gx"]), str(run["gy"])]
	var thing: BandThing = BandThing.new(kind, float(run["gx"]), float(run["gy"]), float(run["z"]))
	var init: Dictionary = run["init"]
	var cull: Array = init["cull"]
	check_eq([thing.cull_box.x, thing.cull_box.y, thing.cull_box.w, thing.cull_box.h],
		[float(cull[0]), float(cull[1]), float(cull[2]), float(cull[3])], "%s: the cull box" % what)
	var pos: Array = init["pos"]
	check(thing.pos_x == float(pos[0]) and thing.pos_y == float(pos[1]),
		"%s: placed at %s, got (%s, %s)" % [what, str(pos), thing.pos_x, thing.pos_y])
	var frames: Array = init["frames"]
	check_eq(frames.size(), int(BandWorldArt.WORLD_FRAMES[kind]), "%s: the frames" % what)
	for f: int in frames.size():
		var t: Textures.Tex = BandWorldArt.world_art(kind, f)
		check_eq([t.width(), t.height()], [float(frames[f][0]), float(frames[f][1])], "%s: frame %d's size" % [what, f])
	for f: int in 2:
		var t: Textures.Tex = BandWorldArt.world_art("note", f)
		check_eq([t.width(), t.height()], [float(init["note"][f][0]), float(init["note"][f][1])], "%s: note %d" % [what, f])
	var anchor: Dictionary = BandWorldArt.WORLD_ANCHOR[kind]
	check_bits(float(anchor["x"]), float(init["anchor"][0]), "%s: the anchor's x" % what)
	check_bits(float(anchor["y"]), float(init["anchor"][1]), "%s: the anchor's y" % what)
	var ops: Array = run["ops"]
	var states: Array = run["states"]
	check_eq(states.size(), ops.size() + 1, "%s: the states" % what)
	var diff: String = _thing_state(thing, states[0], "%s, made" % what)
	for k: int in ops.size():
		if diff != "":
			break
		var op: Array = ops[k]
		match str(op[0]):
			"update":
				thing.update(float(op[1]))
			"strike":
				thing.strike()
			"set":
				thing.set(str(op[1]), bool(op[2]))
			_:
				diff = "%s: unknown op %s" % [what, str(op)]
		if diff == "":
			diff = _thing_state(thing, states[k + 1], "%s, after op %d %s" % [what, k, str(op)])
	check(diff == "", diff)
	thing.free()


## The thing's state against the fixture's [body frame, body x, body scale x, note visible, note frame, note x, note y,
## time, struck]: "" when they agree. The sprites' offsets are the anchors' fractions of their frames' sizes.
static func _thing_state(thing: BandThing, want: Array, at: String) -> String:
	var got: Array = [
		_frame_of(thing.kind, thing._body.texture),
		float(thing._body.position.x),
		float(thing._body.scale.x),
		1.0 if thing._note.visible else 0.0,
		_frame_of("note", thing._note.texture),
		float(thing._note.position.x),
		float(thing._note.position.y),
		thing._time,
		thing._struck,
	]
	for k: int in want.size():
		var a: Variant = got[k]
		var b: Variant = want[k]
		var same: bool = a == b if b is String else (a is float and JsNumber.raw(a) == JsNumber.raw(float(b)))
		if not same:
			return "%s: field %d: expected %s, got %s (all: %s against %s)" % [at, k, str(b), str(a), str(got), str(want)]
	var anchor: Dictionary = BandWorldArt.WORLD_ANCHOR[thing.kind]
	var body: Textures.Tex = BandWorldArt.world_art(thing.kind, int(str(got[0]).trim_prefix(thing.kind)))
	var want_body: Vector2 = Vector2(-body.width() * float(anchor["x"]), -body.height() * float(anchor["y"]))
	if thing._body.offset != want_body:
		return "%s: the body's offset %s, not %s" % [at, thing._body.offset, want_body]
	var note: Textures.Tex = BandWorldArt.world_art("note", int(str(got[4]).trim_prefix("note")))
	var want_note: Vector2 = Vector2(-note.width() * 0.5, -note.height() * 1.0)
	if thing._note.offset != want_note:
		return "%s: the note's offset %s, not %s" % [at, thing._note.offset, want_note]
	return ""


## Which of `kind`'s frames a sprite's texture is ("<kind><f>"), or "?".
static func _frame_of(kind: String, t: Texture2D) -> String:
	for f: int in int(BandWorldArt.WORLD_FRAMES[kind]):
		if BandWorldArt.world_art(kind, f).texture == t:
			return "%s%d" % [kind, f]
	return "?"
