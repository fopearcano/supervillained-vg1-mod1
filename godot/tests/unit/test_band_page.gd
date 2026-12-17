extends TestCase
## Godot-only (no TS test covers the page; tests/funkLoop.test.ts's it()s are test_funk_loop.gd's): the One-Dog Band's
## page (BandPage, godot/src/ui/story/band/band_page.gd), its pads (BandPad, band_pad.gd), the loop player (LoopPlayer,
## loop_player.gd) and the focus (BandFocus, focus.gd) against the TS from the fixtures band/* (scripts/godot/dump/
## band.dump.ts, made in the harness's Chromium on the booted game: its pixel font and the band's drawings):
## - `band/page/<band>`: the page over five bands (nothing found, four found, all six, all six and the radiator: PLAY,
##   the radiator and three) laid out through upright, sideways, odd and negative views: its whole drawing after each
##   layout, node by node (every PixelText's content, colour, scale, wrap width, line gap, place, pivot, size, alpha and
##   visibility; every Graphics' fills; every sprite's drawing, place, scale, rotation, alpha and anchor; every container's
##   place, scale, rotation, alpha and visibility);
## - `band/focus`: the arrows over the page's real focusables, upright and sideways at every view, with and without PLAY,
##   from every item (and the one before and after them), and over the TS test's rects;
## - `band/runs/*`: scripted runs played op by op (taps, keys, updates, turns, the clock moved, stalled, stopped under the
##   loop, the app to the background and back, stop()): the action, the audio's calls (a pad struck plays its sound once;
##   the loop's notes with their delay, rate and volume; the voices stopped), the page's and the player's state, each pad's
##   (anim, loop, pulse, focus, drawn key) and the whole drawing after every op.
## And the page in the real Book (BookScene, opened as test_book_scene.gd opens it): played by taps and keys; the clock
## run again on a real AudioEngine stepped by hand (the notes handed to `play` as the TS hands them, the voices stopped
## by STOP and by the app going to the background through the Godot-only `hidden_changed`); the Book left stops the loop.
## A node's position, scale, rotation and alpha are float32 in Godot: compared with the TS double rounded to float32, by
## value (PIXI keeps +0 where a Godot node keeps -0: godot/CLAUDE.md, phase 05); every other number by its bits.

const SCRATCH: String = "user://test-storage/band-page/"
const DT: float = 1.0 / 60.0


## The AudioEngine with its `play` calls written into a log (the dump's audio: ["play", sound, delay, always, rate,
## volume], the options as given, null when absent). `voices`: it hands out voices that log their stop ("stop", id);
## `real`: it plays them as the engine does (an unlocked engine, stepped by hand) and keeps what it handed out.
class SoundLog extends AudioEngine:
	var log_to: Array
	var voices: bool
	var real: bool
	var next_id: int = 0
	var handed: Array[AudioEngine.Voice] = []

	func _init(s: Settings, p_log: Array, p_voices: bool = false, p_real: bool = false) -> void:
		super(s)
		log_to = p_log
		voices = p_voices
		real = p_real

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		log_to.append(["play", sound_name, opts.get("delay"), opts.get("always"), opts.get("rate"), opts.get("volume")])
		if real:
			var v: Voice = super.play(sound_name, opts)
			if v != null:
				handed.append(v)
			return v
		if not voices:
			return null
		var lv: LogVoice = LogVoice.new(self, log_to, next_id)
		next_id += 1
		return lv


## A voice that logs its stop() (the dump's voices).
class LogVoice extends AudioEngine.Voice:
	var log_to: Array
	var id: int

	func _init(engine: AudioEngine, p_log: Array, p_id: int) -> void:
		super(engine, null, null, 0.0, 0.0)
		log_to = p_log
		id = p_id

	func stop() -> void:
		log_to.append(["stop", id])


var _sounds: SoundLog = null
var _audio_was: AudioEngine = null


func _init() -> void:
	# The icons the Book draws (the meters', the sections', the kit's), for the tests that open the Book.
	if not Textures.textures.has("tear_0") or not Textures.textures.has("kitHorn_0"):
		Build.build_global_textures("current")


func _begin(audio: SoundLog) -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	var game: Game = Game.new()
	_audio_was = game.audio
	_sounds = audio
	game.audio = audio
	game.input = SvInput.new()
	return game


func _end(game: Game) -> void:
	check(LoopPlayer.current == null, "no loop left playing")
	if LoopPlayer.current != null:
		LoopPlayer.current.stop()
	game.audio = _audio_was
	_sounds.free()
	_sounds = null
	_audio_was = null
	game.free()
	Game.window_override = Vector2i.ZERO
	AudioEngine.locked = true
	for bus: String in ["Master", "Music", "SFX"]:
		var i: int = AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_linear(i, 1.0)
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

# --- The drawing, as the dump writes it -------------------------------------------------------------------------------

static func _label(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


static func _fills(g: SvGraphics) -> Array:
	var out: Array = []
	for f: SvGraphics.Fill in g.fills:
		var rects: Array = []
		for s: SvGraphics.Shape in f.shapes:
			var r: SvGraphics.RectShape = s
			rects.append([r.x, r.y, r.w, r.h])
		out.append([f.color, f.alpha, rects])
	return out


## The drawings a pad can show, by the dump's names.
static func _art() -> Array:
	return [
		["bucket", BandArt.band_art("bucket")], ["pulley0", BandArt.band_art("pulley", 0)],
		["pulley1", BandArt.band_art("pulley", 1)], ["pulley2", BandArt.band_art("pulley", 2)],
		["pulley3", BandArt.band_art("pulley", 3)], ["trumpet", BandArt.band_art("trumpet")],
		["board", BandArt.band_art("board")], ["stub", BandArt.band_art("stub")], ["pot", BandArt.band_art("pot")],
		["pestle", BandArt.band_art("pestle")], ["mail0", BandArt.band_art("mail", 0)], ["mail1", BandArt.band_art("mail", 1)],
		["radiator", BandArt.band_art("radiator")],
	]


static func _art_name(t: Textures.Tex) -> String:
	var hits: Array = []
	for a: Array in _art():
		if a[1] == t:
			hits.append(a[0])
	return hits[0] if hits.size() == 1 else "?%d" % hits.size()


## The dump's `flat`: the display tree under `n` (itself first), depth first, a record a node.
static func _flat(n: Node, out: Array) -> Array:
	if n is PixelText:
		var t: PixelText = n
		out.append(["t", _label(t), t.style["color"], t.style["scale"], t.style["max_width"], t.style["line_gap"],
			t.position.x, t.position.y, t.pivot_x, t.pivot_y, t.text_width, t.text_height, t.modulate.a, t.visible])
		return out
	if n is SvGraphics:
		var g: SvGraphics = n
		out.append(["g", g.position.x, g.position.y, g.modulate.a, g.visible, _fills(g)])
		return out
	if n is BandPad.PadSprite:
		var s: BandPad.PadSprite = n
		out.append(["s", _art_name(s.tex), s.position.x, s.position.y, s.scale.x, s.scale.y, s.rotation, s.modulate.a,
			s.visible, -s.offset.x / s.tex.width(), -s.offset.y / s.tex.height()])
		return out
	var c: Node2D = n
	out.append(["c", c.position.x, c.position.y, c.scale.x, c.scale.y, c.rotation, c.modulate.a, c.visible,
		c.get_child_count()])
	for k: Node in c.get_children():
		_flat(k, out)
	return out


## What each field of a record is: "n" a node's float32 value (against the TS double rounded to float32, by value),
## "e" exact (numbers by their bits, any NaN for any NaN; fills, texts, flags).
const KINDS: Dictionary = {
	"t": ["e", "e", "e", "e", "e", "e", "n", "n", "e", "e", "e", "e", "n", "e"],
	"g": ["e", "n", "n", "n", "e", "e"],
	"s": ["e", "e", "n", "n", "n", "n", "n", "n", "e", "e", "e"],
	"c": ["e", "n", "n", "n", "n", "n", "n", "e", "e"],
}


## Where a record differs from the TS's ("" when it agrees).
static func _record_diff(got: Array, want: Array, path: String) -> String:
	if got.is_empty() or want.is_empty() or got[0] != want[0] or got.size() != want.size():
		return "%s: %s, want %s" % [path, str(got), str(want)]
	var kinds: Array = KINDS[got[0]]
	for k: int in got.size():
		if kinds[k] == "n":
			var a: float = float(got[k])
			var b: float = JsMath.fround(float(want[k]))
			if not ((is_nan(a) and is_nan(b)) or a == b):
				return "%s[%d]: %s, want %s (%s)" % [path, k, JsNumber.to_str(a), JsNumber.to_str(b), str(want)]
		else:
			var d: String = _diff(got[k], want[k], "%s[%d]" % [path, k])
			if d != "":
				return d
	return ""


## Where `got` and `want` first differ ("" when they agree): Arrays item by item, numbers by their bits (any NaN equals
## any NaN), the rest exactly.
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s, want %s" % [path, JsNumber.to_str(a), JsNumber.to_str(b)]
	if gt == TYPE_ARRAY and wt == TYPE_ARRAY:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga), str(wa)]
		for k: int in ga.size():
			var d: String = _diff(ga[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


## The trees compared record by record: the first difference.
static func _tree_diff(got: Array, want: Array, path: String) -> String:
	if got.size() != want.size():
		return "%s: %d nodes, want %d" % [path, got.size(), want.size()]
	for k: int in got.size():
		var d: String = _record_diff(got[k], want[k], "%s, node %d" % [path, k])
		if d != "":
			return d
	return ""


static func _band(b: Dictionary) -> Dictionary:
	var found: Array = []
	for id: Variant in b["found"]:
		found.append(str(id))
	return {"found": found, "radiator": b["radiator"] == true}

# --- The page through the views ---------------------------------------------------------------------------------------

func test_the_page_drawn_through_the_views_as_the_ts_draws_it() -> void:
	var game: Game = _begin(SoundLog.new(Settings.new(), []))
	var frames: int = 0
	var nodes: int = 0
	var sprites: int = 0
	for band_name: String in ["none", "some", "six", "finale", "drummer"]:
		var f: Dictionary = Fixtures.load("band/page/" + band_name)
		var page: BandPage = BandPage.new(game, _band(f["band"]))
		var bad: int = 0
		for fr: Dictionary in f["frames"]:
			var w: float = Fixtures.num(fr["w"])
			var h: float = Fixtures.num(fr["h"])
			var wide: bool = fr["wide"]
			check_eq(wide, Display.is_landscape(w, h), "the Book's wide")
			page.layout(w, h, wide)
			var got: Array = _flat(page, [])
			var d: String = _tree_diff(got, fr["tree"], "%s at %s x %s" % [band_name, JsNumber.to_str(w), JsNumber.to_str(h)])
			if d != "":
				check(false, d)
				bad += 1
				if bad > 3:
					break
			frames += 1
			nodes += got.size()
			for r: Array in got:
				if r[0] == "s":
					sprites += 1
		page.stop()
		page.free()
	check(frames >= 50, "only %d frames" % frames)
	check(nodes >= 3000, "only %d nodes" % nodes)
	check(sprites >= 500, "only %d sprites" % sprites)
	_end(game)


func test_the_page_names_what_the_ts_names() -> void:
	# A few texts read as text (the fixture holds them all): the heading, the status by band, a locked pad's level.
	var texts: Dictionary = {}
	for band_name: String in ["none", "some", "six", "finale", "drummer"]:
		var f: Dictionary = Fixtures.load("band/page/" + band_name)
		var list: Array = []
		for r: Array in (f["frames"][0] as Dictionary)["tree"]:
			if r[0] == "t" and r[13]:
				list.append(r[1])
		texts[band_name] = list
	check((texts["none"] as Array).has("THE ONE-DOG BAND"), "the heading")
	check((texts["none"] as Array).has("FOUND 0 OF 6"), "nothing found")
	check((texts["some"] as Array).has("FOUND 4 OF 6"), "four found")
	check((texts["six"] as Array).has("ALL SIX FOUND. NO DRUMMER YET."), "all six")
	check((texts["finale"] as Array).has("THE FUNK LOOP"), "the finale")
	check((texts["finale"] as Array).has("PLAY"), "PLAY")
	check(not (texts["six"] as Array).has("THE FUNK LOOP"), "no loop before the radiator")
	check((texts["none"] as Array).has("LEVEL 3"), "a locked pad's level")
	check((texts["drummer"] as Array).has("RADIATOR"), "the drummer's name")

# --- Focus ------------------------------------------------------------------------------------------------------------

func test_the_arrows_move_over_the_page_as_the_ts_moves() -> void:
	var game: Game = _begin(SoundLog.new(Settings.new(), []))
	var f: Dictionary = Fixtures.load("band/focus")
	# The TS test's rects.
	var rects: Array[BandFocus.FocusRect] = []
	for r: Array in f["tests"]["rects"]:
		rects.append(BandFocus.FocusRect.new(r[0], r[1], r[2], r[3]))
	check_eq(_diff(_moves(rects), f["tests"]["moves"], "the TS test's rects"), "")
	# Made-up rects: centres within a pixel (one pixel along is not "that way"), the cone's edge, ties, negative sizes, odd
	# sizes whose half-pixel centres decide the cone's edge.
	var sets: int = 0
	for c: Dictionary in f["sets"]:
		var set: Array[BandFocus.FocusRect] = []
		for r: Array in c["rects"]:
			set.append(BandFocus.FocusRect.new(Fixtures.num(r[0]), Fixtures.num(r[1]), Fixtures.num(r[2]), Fixtures.num(r[3])))
		check_eq(_diff(_moves(set), c["moves"], "made-up rects %d" % sets), "")
		sets += 1
	check_eq(sets, 5, "five made-up sets")
	var pages: Dictionary = {}
	var checked: int = 0
	for c: Dictionary in f["pages"]:
		var finale: bool = c["finale"]
		if not pages.has(finale):
			pages[finale] = BandPage.new(game, {"found": CampaignBand.BAND_IDS.duplicate(), "radiator": true} if finale \
				else {"found": ["echo-bucket", "squeak-pulley", "last-chalk", "campaign-pot"], "radiator": false})
		var page: BandPage = pages[finale]
		page.layout(Fixtures.num(c["w"]), Fixtures.num(c["h"]), c["wide"])
		var got: Array[BandFocus.FocusRect] = BandPage._rects(page.focusables)
		var flat: Array = []
		for r: BandFocus.FocusRect in got:
			flat.append([r.x, r.y, r.w, r.h])
		var where: String = "%s x %s wide %s finale %s" % [JsNumber.to_str(Fixtures.num(c["w"])),
			JsNumber.to_str(Fixtures.num(c["h"])), str(c["wide"]), str(finale)]
		check_eq(_diff(flat, c["rects"], where + ": rects"), "")
		check_eq(_diff(_moves(got), c["moves"], where + ": moves"), "")
		checked += 1
	check(checked >= 90, "only %d layouts" % checked)
	for page: BandPage in pages.values():
		page.stop()
		page.free()
	_end(game)


## The dump's movesOf: [dir, [nextFocus(rects, from, dir) for from in -1 .. n]] for each direction.
static func _moves(rects: Array[BandFocus.FocusRect]) -> Array:
	var out: Array = []
	for dir: String in ["up", "down", "left", "right"]:
		var row: Array = []
		for from: int in range(-1, rects.size() + 1):
			row.append(BandFocus.next_focus(rects, from, dir))
		out.append([dir, row])
	return out

# --- Scripted runs ----------------------------------------------------------------------------------------------------

## The dump's padsOf.
static func _pads(page: BandPage) -> Array:
	var out: Array = []
	var all: Array[BandPad] = page._pads.duplicate()
	all.append(page._drummer)
	for p: BandPad in all:
		out.append([p._anim, [p.loop.on, p.loop.asked] if p.loop != null else null, p.pulse, p.focused, p._drawn])
	return out


## The dump's stateOf.
static func _state(page: BandPage) -> Array:
	var pl: LoopPlayer = page._player
	var beat: LoopPlayer.Beat = pl.beat
	return [page._focus, _label(page._caption), _label(page._status), _label(page._play.word), pl.playing, beat.n,
		beat.phase, page._was_playing, pl._t, pl._origin, pl._voices.size(), pl._ahead.size()]


## A run's op on a page (or on the Book holding it: `book`), the audio stepped as the dump steps its clock. Returns the
## page's action of an update (else null).
func _op(op: Array, page: BandPage, book: BookScene, game: Game, audio: SoundLog) -> Variant:
	var action: Variant = null
	match str(op[0]):
		"layout":
			if book != null:
				book.resize(Fixtures.num(op[1]), Fixtures.num(op[2]))
			else:
				page.layout(Fixtures.num(op[1]), Fixtures.num(op[2]), op[3])
		"tap":
			game.input.push_tap(Fixtures.num(op[1]), Fixtures.num(op[2]))
		"key":
			game.input.trigger(str(op[1]))
		"update":
			# (Game._step: the audio's clock, the input, then the scenes.)
			audio.update(DT)
			game.input.update(DT)
			if book != null:
				book.update(DT)
			else:
				action = page.update(DT, game.input)
		"jump":
			audio.update(Fixtures.num(op[1]))
		"clock":
			audio._ctx.current_time = Fixtures.num(op[1])
		"tick":
			# (An update with the clock left where the op before set it.)
			game.input.update(DT)
			if book != null:
				book.update(DT)
			else:
				action = page.update(DT, game.input)
		"suspend":
			if audio._ctx != null:
				audio._ctx.state = "suspended"
		"resume":
			if audio._ctx != null:
				audio._ctx.state = "running"
		"hidden":
			audio._visibility(op[1])
		"stop":
			if book != null:
				book.exit()
			else:
				page.stop()
		_:
			check(false, "op %s" % str(op[0]))
	return action


## Plays a run of the fixture on a page over `audio` and compares every op; returns the ops played.
func _play_run(run_name: String) -> int:
	var run: Dictionary = Fixtures.load("band/runs/" + run_name)
	var log_to: Array = []
	var audio: SoundLog = SoundLog.new(Settings.new(), log_to, run["voices"])
	if run["clock"] != null:
		audio._ctx = AudioEngine.Ctx.new()
		audio._ctx.current_time = Fixtures.num(run["clock"])
	var game: Game = _begin(audio)
	var page: BandPage = BandPage.new(game, _band(run["band"]))
	var view: Array = run["view"]
	page.layout(Fixtures.num(view[0]), Fixtures.num(view[1]), view[2])
	var ops: Array = run["ops"]
	var outs: Array = run["out"]
	var want_pads: Array = []
	var want_tree: Array = []
	var played: int = 0
	for k: int in ops.size():
		var op: Array = ops[k]
		log_to.clear()
		var action: Variant = _op(op, page, null, game, audio)
		var want: Array = outs[k]
		var where: String = "%s, op %d %s" % [run_name, k, str(op)]
		var d: String = _diff([action, log_to.duplicate(), _state(page)], [want[0], want[1], want[2]], where)
		var pads_want: Array = want[3]
		# (A pad unchanged since the op before is 0.)
		if want_pads.size() < pads_want.size():
			want_pads.resize(pads_want.size())
		for i: int in pads_want.size():
			if pads_want[i] is Array:
				want_pads[i] = pads_want[i]
		if d == "":
			d = _diff(_pads(page), want_pads, where + ": pads")
		for change: Array in want[4]:
			var idx: int = int(change[0])
			if want_tree.size() <= idx:
				want_tree.resize(idx + 1)
			want_tree[idx] = change[1]
		if d == "":
			d = _tree_diff(_flat(page, []), want_tree, where + ": drawing")
		if d != "":
			check(false, d)
			break
		played += 1
	check_eq(played, ops.size(), "%s: every op" % run_name)
	page.stop()
	page.free()
	_end(game)
	return played


func test_pads_struck_by_taps_and_keys_as_the_ts_strikes_them() -> void:
	# Four found: the bucket, the pulley, the chalk and the pot struck (each part's movement played through), a locked
	# pad, the drummer locked, a tap on nothing, the arrows, < BACK and CLOSE by keys and taps, two taps in a frame,
	# sideways.
	check(_play_run("struck") >= 250, "the struck run")


func test_the_loop_on_the_frame_time_as_the_ts_plays_it() -> void:
	# The finale with no audio clock: PLAY, the pads hit on the beat, parts out and back in on the beat, STOP, PLAY, the
	# app to the background (the loop stops: PLAY again), stop().
	check(_play_run("finale") >= 400, "the finale run")


func test_the_loop_at_its_exact_edges_as_the_ts_plays_it() -> void:
	# The clock set so that the loop's time is exactly a note's (reached: the pads strike), then exactly a second past the
	# first beat's notes (their voices let go: `v.time > t - 1`), then exactly LOOKAHEAD past a note not yet handed (still
	# played, at once; the ones before it let go).
	check(_play_run("edges") >= 14, "the edges run")


func test_the_loop_on_the_audio_clock_as_the_ts_schedules_it() -> void:
	# On the audio clock (from 3.25 s): the notes handed ahead with their delay, rate and volume; a stall; the audio
	# stopped under the loop; the app to the background: the voices stopped, by id, in the TS's order.
	check(_play_run("clock") >= 200, "the clock run")

# --- The page in the real Book ----------------------------------------------------------------------------------------

## A Book over a campaign with `band`, laid out at w x h and turned to the band's page by its BAND > tab (the log cleared).
func _book_on_band(game: Game, band: Dictionary, w: float, h: float, closed: Array) -> BookScene:
	var state: Dictionary = CampaignRules.new_campaign()
	state["band"] = band
	var scene: BookScene = BookScene.new(game, state, func() -> void: closed.append("close"))
	scene.resize(w, h)
	for i: int in 19:
		game.input.update(DT)
		scene.update(DT)
	game.input.push_tap(scene.band_tab.pos_x + scene.band_tab.w / 2, scene.band_tab.pos_y + scene.band_tab.h / 2)
	game.input.update(DT)
	scene.update(DT)
	check(scene.on_band, "on the band's page")
	return scene


func _step_book(game: Game, scene: BookScene, n: int = 1) -> void:
	for i: int in n:
		game.audio.update(DT)
		game.input.update(DT)
		scene.update(DT)


func test_the_band_page_in_the_book_plays_a_pad_once_by_tap_and_key() -> void:
	var log_to: Array = []
	var game: Game = _begin(SoundLog.new(Settings.new(), log_to))
	var closed: Array = []
	var scene: BookScene = _book_on_band(game, {"found": ["echo-bucket", "last-chalk"], "radiator": false}, 216, 400,
		closed)
	var page: BandPage = scene.band
	log_to.clear()
	# A tap on the bucket: its sound once, the pad moves; the page stays.
	var bucket: BandPad = page._pads[0]
	game.input.push_tap(bucket.pos_x + 10, bucket.pos_y + 10)
	_step_book(game, scene)
	check_eq(log_to, [["play", "bandBucket", null, true, null, null]], "the bucket once, always")
	check(bucket._anim > 0, "the bucket moves")
	check(scene.on_band, "still on the band's page")
	log_to.clear()
	_step_book(game, scene, 5)
	check_eq(log_to, [], "once only")
	# The arrows to the chalk (below the pulley), then Enter: its sound once.
	game.input.trigger("right")
	_step_book(game, scene)
	game.input.trigger("down")
	_step_book(game, scene)
	check_eq(page._focus, 3, "the chalk focused by the arrows")
	check_eq(_label(page._caption), "THE LAST PIECE OF CHALK: SKRITCH-KA. THEY RAN OUT OF CHALK FIRST.")
	game.input.trigger("confirm")
	_step_book(game, scene)
	check_eq(log_to, [["play", "bandChalk", null, true, null, null]], "the chalk once")
	log_to.clear()
	# A locked pad: nothing played, its caption.
	game.input.push_tap(page._pads[2].pos_x + 3, page._pads[2].pos_y + 3)
	_step_book(game, scene)
	check_eq(log_to, [], "a locked pad plays nothing")
	check_eq(_label(page._caption), "NOT FOUND YET. SOMETHING IN LEVEL 4 MAKES A NOISE.")
	check(not page._play.visible, "no PLAY before the finale")
	# < BACK turns the page back (the Book's click), CLOSE closes the Book.
	game.input.push_tap(page.prev_button.pos_x + 2, page.prev_button.pos_y + 2)
	_step_book(game, scene)
	check(not scene.on_band, "< BACK: the page before")
	check_eq(log_to, [["play", "click", null, null, null, null]], "the Book's click")
	check_eq(closed, [], "not closed")
	scene.exit()
	scene.root.free()
	_end(game)


func test_the_loop_in_the_book_hits_the_pads_on_the_beat_and_stops_with_the_book() -> void:
	# The audio locked (no clock): the loop keeps the frame's time, the pads move on its notes.
	var log_to: Array = []
	var game: Game = _begin(SoundLog.new(Settings.new(), log_to))
	var closed: Array = []
	var scene: BookScene = _book_on_band(game, {"found": CampaignBand.BAND_IDS.duplicate(), "radiator": true}, 216, 400,
		closed)
	var page: BandPage = scene.band
	log_to.clear()
	game.input.push_tap(page._play.pos_x + 2, page._play.pos_y + 2)
	_step_book(game, scene)
	check(page._player.playing, "PLAY: the loop plays")
	check(LoopPlayer.current == page._player, "the one loop")
	check_eq(_label(page._play.word), "STOP")
	# The first notes (the radiator and the bucket on the one) handed ahead by the lookahead, delay LEAD + 1/60 later.
	check_eq(log_to.size(), 2, "the one's two notes")
	if log_to.size() == 2:
		check_eq(log_to[0][1], "bandRadiator")
		check_eq(log_to[1][1], "bandBucket")
		check_bits(log_to[0][2], Config.STORY.BAND.LEAD - DT, "their delay: the lead less the frame")
	# The bucket strikes when its note comes (the frame after the lead).
	var bucket: BandPad = page._pads[0]
	check_eq(bucket._anim, 0.0, "not yet")
	_step_book(game, scene, 3)
	check_bits(bucket._anim, Config.STORY.BAND.PAD_ANIM - DT, "struck on its note, the frame before this one")
	check(page._drummer.pulse > 0, "the drummer pulses")
	# The Godot-only hidden signal (the app to the background) stops it: PLAY again.
	game.audio._visibility(true)
	check(not page._player.playing, "hidden: stopped")
	check(LoopPlayer.current == null, "no loop")
	_step_book(game, scene)
	check_eq(_label(page._play.word), "PLAY", "PLAY again")
	game.audio._visibility(false)
	_step_book(game, scene)
	check(not page._player.playing, "shown again: still stopped")
	# Again, then the Book left: exit() stops it.
	game.input.trigger("confirm")
	_step_book(game, scene)
	check(page._player.playing, "playing again (Enter on PLAY, still focused)")
	scene.exit()
	check(not page._player.playing, "the Book left: stopped")
	check(LoopPlayer.current == null, "no loop left")
	scene.root.free()
	_end(game)


func test_the_clock_run_on_a_real_engine_in_the_book() -> void:
	# The clock run again, its page in the real Book over a real AudioEngine (unlocked outside the scene tree, so
	# nothing sounds) stepped by hand from the run's clock: every note handed to `play` as the TS hands it (delay, rate,
	# volume), the state as the TS's; the voices handed out are scheduled on the engine's clock, and those still waiting
	# when the app goes to the background (hidden_changed) or when STOP is pressed never start.
	var run: Dictionary = Fixtures.load("band/runs/clock")
	var log_to: Array = []
	AudioEngine.locked = false
	var audio: SoundLog = SoundLog.new(Settings.new(), log_to, false, true)
	AudioEngine.locked = true
	check(audio.is_ready(), "unlocked")
	audio.add_sounds(BandSounds.BAND_SOUNDS)
	var game: Game = _begin(audio)
	var closed: Array = []
	var view: Array = run["view"]
	var scene: BookScene = _book_on_band(game, _band(run["band"]), Fixtures.num(view[0]), Fixtures.num(view[1]), closed)
	check_eq(scene.wide, view[2], "the Book lays the page out as the run")
	var page: BandPage = scene.band
	audio._ctx.current_time = Fixtures.num(run["clock"])
	audio.handed.clear()
	var ops: Array = run["ops"]
	var outs: Array = run["out"]
	var played: int = 0
	var pending_at_stop: int = 0
	for k: int in ops.size():
		var op: Array = ops[k]
		var stopping: bool = (op[0] == "hidden" and op[1] == true)
		var pending: Array[AudioEngine.Voice] = []
		if stopping or op[0] == "update":
			for v: AudioEngine.Voice in audio.handed:
				if not v.done and not v.started:
					pending.append(v)
		log_to.clear()
		_op(op, page, scene, game, audio)
		var want: Array = outs[k]
		var plays: Array = []
		for e: Array in want[1]:
			if e[0] == "play":
				plays.append(e)
		var where: String = "clock in the Book, op %d %s" % [k, str(op)]
		var d: String = _diff([log_to.duplicate(), _state(page)], [plays, want[2]], where)
		if d != "":
			check(false, d)
			break
		# Stopped (the app hidden, STOP, the audio gone): every voice waiting is dropped, none starts.
		var stops: int = 0
		for e: Array in want[1]:
			if e[0] == "stop":
				stops += 1
		if stops > 0:
			for v: AudioEngine.Voice in pending:
				check(v.done and not v.started, "%s: a waiting voice dropped" % where)
			pending_at_stop += pending.size()
			check(audio._scheduled.is_empty(), "%s: nothing left scheduled" % where)
		played += 1
	check_eq(played, ops.size(), "every op")
	check(audio.handed.size() >= 20, "only %d voices handed out" % audio.handed.size())
	check(pending_at_stop >= 2, "only %d voices waiting when it stopped" % pending_at_stop)
	scene.exit()
	scene.root.free()
	_end(game)

# --- A pad alone ------------------------------------------------------------------------------------------------------

func test_a_pad_laid_out_and_struck_as_the_ts_draws_it() -> void:
	# Each part's pad, found and not, at sizes the page never gives (the drawing's 2x clamp, tiny, halves, negative, its
	# name exactly as wide as the pad allows and wider, NaN and the infinities: the redraw key writes them by name), then
	# struck and stepped with a fine dt through its movement (every threshold of each part's animation between two frames
	# of the page), its loop states, focus and pulse; its `anim` after every op.
	var cases: Array = Fixtures.load("band/pads")
	check_eq(cases.size(), 14, "seven parts, found and not")
	var steps: int = 0
	for c: Dictionary in cases:
		var pad: BandPad = BandPad.new(str(c["kind"]), c["unlocked"], str(c["short"]), str(c["label"]))
		var what: String = "%s %s" % [c["kind"], "found" if c["unlocked"] else "locked"]
		var bad: bool = false
		for sz: Array in c["sizes"]:
			pad.layout(Fixtures.num(sz[0]), Fixtures.num(sz[1]))
			var d: String = _tree_diff(_flat(pad, []), sz[2], "%s at %s x %s" % [what, JsNumber.to_str(Fixtures.num(sz[0])),
				JsNumber.to_str(Fixtures.num(sz[1]))])
			if d != "":
				check(false, d)
				bad = true
				break
		var want_tree: Array = []
		var ops: Array = c["ops"]
		var outs: Array = c["out"]
		var anims: Array = c["anims"]
		for k: int in ops.size():
			if bad:
				break
			var op: Array = ops[k]
			match str(op[0]):
				"layout":
					pad.layout(Fixtures.num(op[1]), Fixtures.num(op[2]))
				"hit":
					pad.hit()
				"update":
					pad.update(Fixtures.num(op[1]))
				"loop":
					pad.loop = null if op[1] == null else BandPad.PadLoop.new(op[1], op[2])
				"focus":
					pad.focused = op[1]
				"pulse":
					pad.pulse = Fixtures.num(op[1])
			for change: Array in outs[k]:
				var idx: int = int(change[0])
				if want_tree.size() <= idx:
					want_tree.resize(idx + 1)
				want_tree[idx] = change[1]
			var d: String = _tree_diff(_flat(pad, []), want_tree, "%s, op %d %s" % [what, k, str(op)])
			if d == "":
				# (Its `anim` too: a locked pad struck never moves, and its anim stays 0.)
				d = _diff(pad._anim, anims[k], "%s, op %d %s: anim" % [what, k, str(op)])
			if d != "":
				check(false, d)
				bad = true
			steps += 1
		pad.free()
	check(steps >= 1000, "only %d steps" % steps)

# --- Godot-only: the player and the pads --------------------------------------------------------------------------------

func test_a_sound_is_a_sentence_as_the_ts_regex_makes_it() -> void:
	# bandPage.ts's `sentence`: /[.!?]$/ (no m flag: the end of the text only) tested, else a full stop added. (No
	# instrument's sound ends with "?" or is empty: the page never shows these.)
	check_eq(BandPage._sentence("TONK"), "TONK.")
	check_eq(BandPage._sentence("BAH!"), "BAH!")
	check_eq(BandPage._sentence("WHO?"), "WHO?")
	check_eq(BandPage._sentence("SO."), "SO.")
	check_eq(BandPage._sentence(""), ".")
	check_eq(BandPage._sentence("BAH!\n"), "BAH!\n.", "a final line break is no end")
	check_eq(BandPage._sentence("A.B"), "A.B.")


func test_one_loop_at_a_time_and_the_hidden_signal_only_while_it_plays() -> void:
	var audio: SoundLog = SoundLog.new(Settings.new(), [])
	var a: LoopPlayer = LoopPlayer.new(audio)
	var b: LoopPlayer = LoopPlayer.new(audio)
	check(not a.playing and a.beat.n == -1.0 and a.beat.phase == 0.0, "stopped: beat -1")
	check(not a.is_on("radiator") and not a.is_asked("radiator"), "stopped: nothing on")
	a.toggle("radiator")
	a.start()
	check(LoopPlayer.current == a and a.playing, "a plays")
	check(audio.hidden_changed.is_connected(a._on_visibility), "a listens")
	check_bits(a._t, -Config.STORY.BAND.LEAD, "from the lead")
	check_eq(a._origin, null, "no clock: the frame's time")
	check(a.is_on("radiator"), "the toggle before start was lost")
	b.start()
	check(LoopPlayer.current == b and b.playing and not a.playing, "b stopped a")
	check(not audio.hidden_changed.is_connected(a._on_visibility), "a no longer listens")
	a.stop()
	check(LoopPlayer.current == b, "a stopped again leaves b")
	b.start()
	check(LoopPlayer.current == b and b.playing, "b again")
	audio.hidden_changed.emit(false)
	check(b.playing, "shown: plays on")
	audio.hidden_changed.emit(true)
	check(not b.playing and LoopPlayer.current == null, "hidden: stopped")
	check(not audio.hidden_changed.is_connected(b._on_visibility), "b no longer listens")
	audio.free()


func test_a_pad_sprite_keeps_its_centre_when_its_drawing_changes() -> void:
	var p: BandPad = BandPad.new("squeak-pulley", true, "PULLEY", "LEVEL 3")
	p.layout(98, 74)
	for f: int in 8:
		var t: Textures.Tex = BandArt.band_art("pulley", f)
		p._main.show_tex(t)
		check(p._main.tex == t, "frame %d shown" % f)
		check_eq(p._main.offset, Vector2(-0.5 * t.width(), -0.5 * t.height()), "anchored at its centre")
		check(not p._main.centered, "PIXI's anchor, not Godot's centring")
	check(not p.contains(-0.5, 0), "left of it")
	p.place(10, 20)
	check(p.contains(10, 20) and p.contains(107.5, 93.5) and not p.contains(108, 50) and not p.contains(50, 94),
		"inside its w x h from its place")
	p.free()
