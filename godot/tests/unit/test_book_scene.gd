extends TestCase
## Godot-only (no TS test covers the Book): the Wonders Book (BookScene, godot/src/ui/screens/story/book_scene.gd) and
## its band page as the Book holds it (BandPage, godot/src/ui/story/band/band_page.gd: the heading, < BACK and CLOSE,
## PaperButton; the pads, the loop and the page's drawing are test_band_page.gd's) against the TS from the fixtures
## book/* (scripts/godot/dump/book.dump.ts, made in the harness's
## Chromium on the booted game: its pixel font and textures). The Book built over four campaign states (new; a rich one
## with items, marvels, values, lessons, remembered lines, kit pieces found out of order, treats, a half and a negative
## meter; a full one with supervillained 100 and the whole kit; one on the brink, 99.75) and resized through upright,
## sideways, odd and negative views in the dump's order: its rows, the pages (which rows on which page), every row's
## height, the background's fills, the title, the foot, the BAND > tab, the band page's heading and buttons; every page
## shown (each text: its row, content, colour, max width, position and size; each icon: its sprite, position, anchor);
## then a page picked and shown, which the next resize keeps as the reader's place; and each Book's look (the title's,
## the foot's, the band heading's and the three PaperButtons' words: text, pivot, size and whole style). The pages cut
## at every whole height from 60 px (the rich and the full Book, upright at two widths and sideways). PaperButton alone
## (its size, its word's place, its box focused or not, redrawn, reworded) and `contains` over a grid of points.
## Scripted runs: taps, continue and arrows before and after 0.3 s (BAND > at each update around it), BAND >, the band
## page's < BACK and CLOSE (the page's update), MENU, Escape, Back, turns of the phone, exit. Only + - * /, Math.round,
## ceil, floor, min and max make these numbers: every one is exact (bits).

const SCRATCH: String = "user://test-storage/book-scene/"
const DT: float = 1.0 / 60.0
## The one step of the runs whose log is not the TS's (2026-12-28), by run: a tap on CLOSE in the very update after BAND >
## turned the page. That is a double tap on the tab, whose second tap closed the Book; now it closes nothing.
const DOUBLE_TAPPED: Dictionary = {"rich": 58}
## Every icon the Book can draw (the dump's ICON_KEYS).
const ICON_KEYS: Array[String] = ["tear", "tri", "cross", "coin", "relic", "sparkle", "shard", "treat", "poop", "barkIcon",
	"thought"]


## The AudioEngine with its `play` calls written into a log (the dump's audio: "sound:<name>", nothing played).
class SoundLog extends AudioEngine:
	var log_to: Array

	func _init(s: Settings, p_log: Array) -> void:
		super(s)
		log_to = p_log

	func play(sound_name: String, _opts: Dictionary = {}) -> Voice:
		log_to.append("sound:" + sound_name)
		return null


## The band page with its stop() calls written into a log ("stop", as the dump's wrapped stop).
class StopLog extends BandPage:
	var log_to: Array

	func _init(game: Game, band: Dictionary, p_log: Array) -> void:
		super(game, band)
		log_to = p_log

	func stop() -> void:
		log_to.append("stop")
		super.stop()


var _sounds: SoundLog = null
var _audio_was: AudioEngine = null


func _init() -> void:
	# The icons the Book draws (the meters', the sections', the kit's).
	if not Textures.textures.has("tear_0") or not Textures.textures.has("kitHorn_0"):
		Build.build_global_textures("current")


func _begin(log_to: Array) -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	var game: Game = Game.new()
	_audio_was = game.audio
	_sounds = SoundLog.new(game.settings, log_to)
	game.audio = _sounds
	game.input = SvInput.new()
	return game


func _end(game: Game) -> void:
	game.audio = _audio_was
	_sounds.free()
	_sounds = null
	_audio_was = null
	game.free()
	Game.window_override = Vector2i.ZERO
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

# --- What the Book shows, as the dump writes it -----------------------------------------------------------------------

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


## The dump's buttonOf: [x, y, w, h, focused, word, fills] (the doubles PIXI's position holds: `place`'s).
func _button(b: BandPage.PaperButton) -> Array:
	check(b.position == Vector2(b.pos_x, b.pos_y), "a button's node sits where its doubles say")
	return [b.pos_x, b.pos_y, b.w, b.h, b.focused, _label(b.word), _fills(b.box)]


## The dump's buttonLook: [w, h, word x, word y, pivot x, pivot y, textWidth, fills].
static func _look(b: BandPage.PaperButton) -> Array:
	return [b.w, b.h, b.word.position.x, b.word.position.y, b.word.pivot_x, b.word.pivot_y, b.word.text_width,
		_fills(b.box)]


static func _heading(t: PixelText) -> Array:
	return [_label(t), t.position.x, t.position.y, t.pivot_x, t.pivot_y]


## The PixelText style's keys in the dump's STYLE_KEYS order (the TS's camelCase keys as the port writes them).
const STYLE_KEYS: Array[String] = ["color", "scale", "outline", "outline_width", "glow", "glow_alpha", "shadow", "align",
	"max_width", "line_gap", "letter_spacing", "justify_last"]


## The dump's textLook: [text, pivot x, pivot y, textWidth, textHeight, style].
static func _text_look(t: PixelText) -> Array:
	var style: Array = []
	for k: String in STYLE_KEYS:
		style.append(t.style.get(k))
	return [_label(t), t.pivot_x, t.pivot_y, t.text_width, t.text_height, style]


## The dump's lookOf.
static func _look_of(scene: BookScene) -> Dictionary:
	return {
		"title": _text_look(scene.title), "foot": _text_look(scene.foot), "heading": _text_look(scene.band.heading),
		"tab": _text_look(scene.band_tab.word), "prev": _text_look(scene.band.prev_button.word),
		"close": _text_look(scene.band.close_button.word),
	}


## The sprite name an icon shows (the one of ICON_KEYS and the kit's whose texture it is), "" for none or several.
static func _icon_name(s: Sprite2D) -> String:
	var keys: Array[String] = ICON_KEYS.duplicate()
	for k: Kit.KitPiece in Kit.KIT_PIECES:
		keys.append(k.sprite)
	var hits: Array[String] = []
	for k: String in keys:
		var n: String = Manifest.sprite_name(k)
		if Textures.textures.has(n) and Textures.textures.get_tex(n).texture == s.texture:
			hits.append(n)
	return hits[0] if hits.size() == 1 else ""


## The dump's childrenOf: the page root's children in order.
static func _children(scene: BookScene) -> Array:
	var out: Array = []
	for c: Node in scene.page_root.get_children():
		if c is PixelText:
			var t: PixelText = c
			var row: int = -1
			for r: Variant in scene.texts.keys():
				if scene.texts[r] == t:
					row = scene.rows.find(r)
			out.append(["t", row, _label(t), t.style["color"], float(t.style["max_width"]), t.position.x, t.position.y,
				t.text_width, t.text_height])
		else:
			var s: Sprite2D = c
			var n: String = _icon_name(s)
			var tex: Textures.Tex = Textures.textures.get_tex(n) if n != "" else Textures.white()
			out.append(["i", n, s.position.x, s.position.y, -s.offset.x / tex.width(), -s.offset.y / tex.height(),
				tex.width(), tex.height()])
	return out


static func _rows(scene: BookScene) -> Array:
	var out: Array = []
	for r: BookScene.BookRow in scene.rows:
		out.append([r.text, r.head, r.icon if r.icon != "" else null])
	return out


## Where `got` and `want` first differ ("" when they agree): Arrays item by item, Dictionaries key by key (the keys of
## `want`), numbers by their bits (any NaN equals any NaN), the rest exactly.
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
	if gt == TYPE_DICTIONARY and wt == TYPE_DICTIONARY:
		var gd: Dictionary = got
		var wd: Dictionary = want
		for k: Variant in wd.keys():
			if not gd.has(k):
				return "%s: no %s" % [path, str(k)]
			var d: String = _diff(gd[k], wd[k], "%s.%s" % [path, str(k)])
			if d != "":
				return d
		if gd.size() != wd.size():
			return "%s: %d keys, want %d" % [path, gd.size(), wd.size()]
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""

# --- The states, as the dump makes them -------------------------------------------------------------------------------

static func _strings(list: Variant) -> Array:
	var out: Array = []
	for v: Variant in list:
		out.append(str(v))
	return out


## `newCampaign()` with the fields of a dump state set.
static func _state(s: Dictionary) -> Dictionary:
	var state: Dictionary = CampaignRules.new_campaign()
	var m: Dictionary = state["meters"]
	var sm: Dictionary = s["meters"]
	m["sentiment"] = Fixtures.num(sm["sentiment"])
	m["supervillained"] = Fixtures.num(sm["supervillained"])
	m["grace"] = Fixtures.num(sm["grace"])
	m["standing"] = Fixtures.num(sm["standing"])
	var book: Dictionary = state["book"]
	book["items"] = _strings(s["items"])
	book["marvels"] = _strings(s["marvels"])
	book["values"] = _strings(s["values"])
	book["shards"] = _strings(s["shards"])
	book["remembered"] = _strings(s["remembered"])
	(state["kit"] as Dictionary)["found"] = _strings(s["kit"])
	var belly: Dictionary = state["belly"]
	var sb: Dictionary = s["belly"]
	belly["treats"] = Fixtures.num(sb["treats"])
	belly["poops"] = Fixtures.num(sb["poops"])
	belly["shooed"] = Fixtures.num(sb["shooed"])
	return state


static func _states() -> Dictionary:
	var out: Dictionary = {}
	for s: Dictionary in (Fixtures.load("book/book") as Dictionary)["states"]:
		out[s["name"]] = s
	return out

# --- The Book through the views ---------------------------------------------------------------------------------------

## The dump's frameOf: the Book resized to w x h, what it shows, every page shown, then the page `k` picks.
func _frame(scene: BookScene, w: float, h: float, k: int) -> Dictionary:
	scene.resize(w, h)
	var pages: Array = []
	for p: Variant in scene.pages:
		var idx: Array = []
		for r: BookScene.BookRow in (p as Array):
			idx.append(scene.rows.find(r))
		pages.append(idx)
	var heights: Array = []
	for r: BookScene.BookRow in scene.rows:
		heights.append(scene._row_height(r))
	var out: Dictionary = {
		"w": w, "h": h, "wide": scene.wide, "page": scene.page, "spreads": scene.spreads, "last": scene.last_spreads,
		"pages": pages, "heights": heights, "bg": _fills(scene.bg),
		"title": [scene.title.position.x, scene.title.position.y],
		"foot": [_label(scene.foot), scene.foot.position.x, scene.foot.position.y, scene.foot.pivot_x,
			scene.foot.pivot_y, scene.foot.visible],
		"tab": [scene.band_tab.pos_x, scene.band_tab.pos_y, scene.band_tab.w, scene.band_tab.h, scene.band_tab.visible],
		"band": [scene.band.visible, _heading(scene.band.heading), _button(scene.band.prev_button),
			_button(scene.band.close_button)],
	}
	var shown: Array = []
	for p: int in scene.spreads - 1:
		scene.page = p
		scene._show()
		shown.append([p, _label(scene.foot), _children(scene)])
	out["shown"] = shown
	var pick: int = (k * 7 + 3) % scene.spreads
	scene.page = pick
	scene._show()
	out["pick"] = pick
	out["after"] = [scene.band.visible, scene.band_tab.visible, scene.foot.visible, _label(scene.foot), _children(scene)]
	return out


func test_the_book_laid_out_and_paged_as_the_ts_does_it() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var f: Dictionary = Fixtures.load("book/book")
	var states: Dictionary = _states()
	var frames: int = 0
	var pages: int = 0
	var icons: int = 0
	var bad: int = 0
	for screen: Dictionary in f["screens"]:
		var closed: Array = []
		var scene: BookScene = BookScene.new(game, _state(states[screen["state"]]),
			func() -> void: closed.append("close"))
		check_eq(scene.kind, "BookScene")
		check(scene.pauses_below, "it pauses what is below it")
		var views: Array = f["views"] if screen["state"] == "rich" else f["short"]
		var wants: Array = screen["frames"]
		check_eq(wants.size(), views.size(), "%s: a frame a view" % screen["state"])
		for k: int in wants.size():
			var want: Dictionary = wants[k]
			var got: Dictionary = _frame(scene, float(views[k][0]), float(views[k][1]), k)
			frames += 1
			pages += (want["shown"] as Array).size()
			for sh: Array in want["shown"]:
				for c: Array in sh[2]:
					if c[0] == "i":
						icons += 1
			var d: String = _diff(got, want, "%s at %s x %s" % [screen["state"], JsNumber.to_str(want["w"]),
				JsNumber.to_str(want["h"])])
			if d != "":
				check(false, d)
				bad += 1
				if bad > 5:
					break
		check_eq(_diff(_rows(scene), screen["rows"], "%s: rows" % screen["state"]), "")
		check_eq(_diff(_look_of(scene), screen["look"], "%s: look" % screen["state"]), "")
		scene.exit()
		check_eq(scene.page_root.get_child_count(), 0, "exit empties the page")
		check_eq(scene.texts.size(), 0, "exit drops the texts")
		check_eq(closed, [], "nothing closed while laid out")
		scene.root.free()
	check(frames >= 40, "only %d frames" % frames)
	check(pages >= 250, "only %d pages shown" % pages)
	check(icons >= 300, "only %d icons" % icons)
	check_eq(log_to, [], "nothing played while laid out")
	_end(game)


func test_the_rows_name_the_meters_the_sections_and_the_kit_as_the_ts_does() -> void:
	# A few rows read as text (the fixture holds them all): the numbers' text, FULL from 100, the kit in its order.
	var f: Dictionary = Fixtures.load("book/book")
	var rows: Dictionary = {}
	for screen: Dictionary in f["screens"]:
		var texts: Array = []
		for r: Array in screen["rows"]:
			texts.append(r[0])
		rows[screen["state"]] = texts
	check((rows["rich"] as Array).has("GRACE 12.5"), "a half meter keeps its text")
	check((rows["rich"] as Array).has("STANDING -3"), "a negative one too")
	check((rows["full"] as Array).has("SUPERVILLAINED 100 (FULL)"), "FULL at 100")
	check((rows["brink"] as Array).has("SUPERVILLAINED 99.75"), "not FULL under 100")
	check((rows["new"] as Array).has("THE KNIGHT'S KIT 0/12"), "the kit's count")
	check((rows["rich"] as Array).has("\"AND A DOG DREAMS LECTURES.\""), "a remembered line, quoted and uppercase")


# --- Pagination over every height ---------------------------------------------------------------------------------------

func test_the_pages_cut_at_every_height_as_the_ts_cuts_them() -> void:
	# The dump's paginations: a Book resized to w x h0, `page` set to 1000, then `h` set and `_paginate()` run for every
	# whole h (the texts kept); each change of "page:first+count,..." against the TS's (an empty page, cut at a carried
	# heading on the lowest heights, is first -1, count 0).
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var states: Dictionary = _states()
	var sweeps: Array = Fixtures.load("book/paginate")
	check_eq(sweeps.size(), 6, "two Books, three widths")
	var scenes: Dictionary = {}
	var cuts: int = 0
	for sw: Dictionary in sweeps:
		var state_name: String = sw["state"]
		if not scenes.has(state_name):
			scenes[state_name] = BookScene.new(game, _state(states[state_name]), func() -> void: pass)
		var scene: BookScene = scenes[state_name]
		scene.resize(float(sw["w"]), float(sw["h0"]))
		scene.page = 1000
		var changes: Array = []
		var last: String = ""
		for h: int in range(int(sw["from"]), int(sw["to"]) + 1):
			scene.h = h
			scene._paginate()
			var parts: PackedStringArray = PackedStringArray()
			for p: Variant in scene.pages:
				var pa: Array = p
				parts.append("%d+%d" % [scene.rows.find(pa[0]) if pa.size() > 0 else -1, pa.size()])
			var text: String = "%d:%s" % [scene.page, ",".join(parts)]
			if text != last:
				changes.append([h, text])
			last = text
		cuts += changes.size()
		check_eq(_diff(changes, sw["changes"], "%s at w %s" % [state_name, JsNumber.to_str(float(sw["w"]))]), "")
	check(cuts >= 300, "only %d changes of the cut" % cuts)
	for scene: BookScene in scenes.values():
		scene.exit()
		scene.root.free()
	_end(game)

# --- PaperButton --------------------------------------------------------------------------------------------------------

func test_a_paper_button_sized_and_drawn_as_the_ts_does_it() -> void:
	var f: Dictionary = Fixtures.load("book/paper_button")
	var n: int = 0
	for want: Dictionary in f["words"]:
		var word: String = want["word"]
		var b: BandPage.PaperButton = BandPage.PaperButton.new(word)
		var got: Dictionary = {"word": word, "plain": _look(b)}
		b.focused = true
		b.paint()
		got["focused"] = _look(b)
		b.paint()
		got["again"] = _fills(b.box)
		b.set_word("OK")
		got["reworded"] = _look(b)
		b.focused = false
		b.paint()
		got["unfocused"] = _look(b)
		b.free()
		check_eq(_diff(got, want, "PaperButton '%s'" % word), "")
		n += 1
	check_eq(n, 9, "nine words")


func test_a_paper_button_takes_the_taps_the_ts_takes() -> void:
	var f: Dictionary = Fixtures.load("book/paper_button")
	var grids: int = 0
	for g: Dictionary in f["grids"]:
		var b: BandPage.PaperButton = BandPage.PaperButton.new(str(g["word"]))
		b.place(Fixtures.num(g["x"]), Fixtures.num(g["y"]))
		b.visible = g["visible"]
		check_bits(b.w, Fixtures.num(g["w"]), "w")
		check_bits(b.h, Fixtures.num(g["h"]), "h")
		var x0: float = Fixtures.num(g["x0"])
		var y0: float = Fixtures.num(g["y0"])
		var step: float = Fixtures.num(g["step"])
		var nx: int = int(g["nx"])
		var ny: int = int(g["ny"])
		var hits: PackedStringArray = PackedStringArray()
		for j: int in ny:
			for i: int in nx:
				hits.append("1" if b.contains(x0 + i * step, y0 + j * step) else "0")
		var got: String = "".join(hits)
		check_eq(got, str(g["hits"]), "contains('%s' at %s, %s, visible %s)" % [g["word"], JsNumber.to_str(Fixtures.num(
			g["x"])), JsNumber.to_str(Fixtures.num(g["y"])), str(g["visible"])])
		b.free()
		grids += 1
	check_eq(grids, 18, "three words, three places, shown or hidden")


# --- Scripted runs ------------------------------------------------------------------------------------------------------

func test_the_book_turned_by_taps_keys_and_the_band_tab_as_the_ts_turns_it() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var states: Dictionary = _states()
	var runs: Array = Fixtures.load("book/runs")
	check_eq(runs.size(), 4, "four runs")
	for run: Dictionary in runs:
		var state: Dictionary = _state(states[run["state"]])
		var scene: BookScene = BookScene.new(game, state, func() -> void: log_to.append("close"))
		# The band page swapped for one that logs its stop() calls, in its place among the root's children.
		var at: int = scene.band.get_index()
		scene.root.remove_child(scene.band)
		scene.band.free()
		scene.band = StopLog.new(game, state["band"], log_to)
		scene.root.add_child(scene.band)
		scene.root.move_child(scene.band, at)
		var ops: Array = run["ops"]
		var wants: Array = run["states"]
		for k: int in ops.size():
			var op: Array = ops[k]
			log_to.clear()
			match str(op[0]):
				"resize":
					scene.resize(Fixtures.num(op[1]), Fixtures.num(op[2]))
				"key":
					game.input.trigger(str(op[1]))
				"update":
					game.input.update(DT)
					scene.update(DT)
				"tap":
					game.input.push_tap(Fixtures.num(op[1]), Fixtures.num(op[2]))
				"back":
					scene.back()
				"exit":
					scene.exit()
				_:
					check(false, "op %s" % str(op[0]))
			var got: Array = [
				log_to.duplicate(), scene.page, scene.spreads, scene.on_band, _label(scene.foot), scene.foot.visible,
				scene.band_tab.visible, scene.band.visible, scene.band.prev_button.focused,
				scene.band.close_button.focused, scene.time, scene.page_root.get_child_count(), scene.texts.size(),
				scene.band_tab.pos_x, scene.band_tab.pos_y,
			]
			var want: Array = wants[k]
			if DOUBLE_TAPPED.get(run["state"]) == k:
				check_eq(want[0], ["close"], "the TS closed the Book here")
				want = want.duplicate()
				want[0] = []
			var d: String = _diff(got, want, "%s, op %d %s" % [run["state"], k, str(op)])
			if d != "":
				check(false, d)
				break
		scene.root.free()
	_end(game)


## CLOSE stands where BAND > was: the second tap of a double tap on the tab leaves the Book open on the band's page, whatever
## the view; < BACK answers at once, and CLOSE after that.
func test_a_double_tap_on_the_band_tab_does_not_close_the_book() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	for view: Array in [[200.0, 430.0], [216.0, 384.0], [480.0, 216.0]]:
		for gap: int in [1, 6, 12, 20, 34]:
			var at: String = "%dx%d, %d steps apart" % [view[0], view[1], gap]
			var scene: BookScene = BookScene.new(game, CampaignRules.new_campaign(), func() -> void: log_to.append("close"))
			scene.resize(view[0], view[1])
			_updates(scene, 30)
			var x: float = scene.band_tab.pos_x + scene.band_tab.w / 2
			var y: float = scene.band_tab.pos_y + 2
			check(scene.band.close_button.contains(x, y), "%s: CLOSE is where the tab was" % at)
			game.input.push_tap(x, y)
			_updates(scene, gap)
			check(scene.on_band, "%s: the band's page" % at)
			log_to.clear()
			game.input.push_tap(x, y)
			_updates(scene, 1)
			check(scene.on_band and not log_to.has("close"), "%s: still there (%s)" % [at, str(log_to)])
			_updates(scene, 40)
			game.input.push_tap(x, y)
			_updates(scene, 1)
			check(log_to.has("close"), "%s: CLOSE closes it once that is over" % at)
			scene.root.free()
	var other: BookScene = BookScene.new(game, CampaignRules.new_campaign(), func() -> void: log_to.append("close"))
	other.resize(200.0, 430.0)
	_updates(other, 30)
	game.input.push_tap(other.band_tab.pos_x + 2, other.band_tab.pos_y + 2)
	_updates(other, 1)
	game.input.push_tap(other.band.prev_button.pos_x + 2, other.band.prev_button.pos_y + 2)
	_updates(other, 1)
	check(not other.on_band, "< BACK answers at once")
	other.root.free()
	_end(game)


func _updates(scene: BookScene, n: int) -> void:
	for k: int in n:
		scene.update(DT)


# --- The band page as the Book holds it ------------------------------------------------------------------------------

func test_the_band_page_answers_prev_and_close_and_its_arrows_move_between_its_pads() -> void:
	# (Phase 09's stub had no pads: a tap on one focused nothing and the arrows moved nothing. The TS page: below.)
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var page: BandPage = BandPage.new(game, {"found": [], "radiator": false})
	page.layout(216, 400, false)
	check_eq(_label(page.heading), "THE ONE-DOG BAND")
	check_eq(page.heading.position, Vector2(108, 30), "the heading upright")
	check_eq(page.prev_button.position, Vector2(8, 378), "< BACK upright")
	check_eq(page.close_button.position, Vector2(216 - 8 - page.close_button.w, 378), "CLOSE upright")
	check_eq(page._pads.size(), 6, "six pads")
	check(not page._play.visible, "no PLAY: nothing found")
	check_eq(page.focusables.size(), 9, "the six pads, the drummer, < BACK and CLOSE")
	check_eq(page._focus, 0, "the focus starts on the first pad")
	var input: SvInput = SvInput.new()
	check_eq(page.update(DT, input), null, "nothing pressed")
	input.push_tap(page.prev_button.pos_x + 2, page.prev_button.pos_y + 2)
	check_eq(page.update(DT, input), "prev", "< BACK")
	check(page.prev_button.focused and not page.close_button.focused, "< BACK focused by the tap")
	input.trigger("confirm")
	check_eq(page.update(DT, input), "prev", "continue presses the focused button")
	input.push_tap(page.close_button.pos_x + 2, page.close_button.pos_y + 2)
	check_eq(page.update(DT, input), "close", "CLOSE")
	check(page.close_button.focused and not page.prev_button.focused, "CLOSE focused by the tap")
	# Both in one frame: the last one pressed wins, as the TS's `press(...) ?? action`.
	input.push_tap(page.close_button.pos_x + 2, page.close_button.pos_y + 2)
	input.push_tap(page.prev_button.pos_x + 2, page.prev_button.pos_y + 2)
	check_eq(page.update(DT, input), "prev", "the last tap's")
	# A tap on a locked pad (the first): it takes the focus and plays nothing.
	input.push_tap(100, 100)
	check_eq(page.update(DT, input), null, "a tap on a locked pad")
	check_eq(page._focus, 0, "the pad focused")
	check(not page.prev_button.focused and not page.close_button.focused, "the buttons not")
	check_eq(_label(page._caption), "NOT FOUND YET. SOMETHING IN LEVEL 1 MAKES A NOISE.")
	check_eq(log_to, [], "nothing played")
	# The arrows, in the page's order (up, down, left, right): up stays, down to the third pad, left stays, right to the
	# fourth.
	for dir: String in ["up", "down", "left", "right"]:
		input.trigger(dir)
	check_eq(page.update(DT, input), null, "the arrows press nothing")
	check_eq(page._focus, 3, "the arrows moved the focus")
	for dir: String in ["up", "down", "left", "right"]:
		check(not input.consume(dir), "%s read by the page" % dir)
	page.layout(430, 200, true)
	check_eq(page.heading.position, Vector2(108, 30), "the heading over the left page")
	check_eq(page.prev_button.position, Vector2(227, 176), "< BACK at the right page's foot")
	check_eq(page.close_button.position, Vector2(227 + 191 - page.close_button.w, 176), "CLOSE at its right")
	page.stop()
	page.free()
	_end(game)
