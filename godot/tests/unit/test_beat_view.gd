extends TestCase
## Godot-only (tests/rhythm.test.ts's it()s about the board are test_rhythm.gd's): the beat games' board (RhythmView,
## godot/src/ui/minigames/rhythm_view.gd) and Zampanò on it (BeatFigure, beat_figure.gd) against the TS from the
## fixtures beat_view/* (scripts/godot/dump/beat_view.dump.ts, made in the harness's Chromium on the booted game: its
## pixel font, the delivered sheets and the banner strip):
## - `beat_view/tables`: poseClock, oarStroke (through sin: check_near), marchFrame over each skin's walk and made-up
##   sheets (no holds, odd frames, too few frames, holds short of the frames), rhythmScore, RHYTHM_HINT, OAR_STROKE;
## - `beat_view/views/*`: a view made for each game (the parade's VENI CREATOR / RAISE, the rowing's INTO THE HARBOUR /
##   ROW) laid out through upright, sideways, odd and negative views, a frame painted after each, the figure set before
##   the first layout and again later in another skin;
## - `beat_view/runs/*`: scripted games (the frames the game draws from the rules stepped with press schedules at each
##   difficulty: the count-in, beats struck, let go, early, late, one too many, statuses, fingers and keys, notices over
##   the title, the figure changed half way) and hand-made frames at the boundaries (the pulse's window, the count-in's
##   first beat and the last, a cue entering the track and fading in, a banner's life and the pool of four, halves
##   rounded on negative views): after every op the whole drawing, node by node (every PixelText's content, style,
##   place, pivot, size, alpha and visibility; every Graphics' fills and strokes with their shapes; every sprite's
##   texture, place, anchor, alpha and visibility; every container's place, scale, rotation, alpha, visibility and
##   children).
## A node's position and alpha are float32 in Godot: compared with the TS double rounded to float32, by value (PIXI
## keeps +0 where a Godot node keeps -0: godot/CLAUDE.md, phase 05); every other number by its bits.

## A number in a message (any double: JsNumber.to_str writes no exponent).
static func _n(x: float) -> String:
	return String.num_scientific(x)


## A texture's registry name by the Texture2D it shows (built once the art is in).
var _names: Dictionary = {}


func _init() -> void:
	if not Textures.textures.has("banner_0") or not Textures.textures.has("zampanoKnight_walk_E_0"):
		Build.build_global_textures("current")
	Build.ensure_characters(["zampano", "zampanoKnight"])
	for n: String in Textures.textures.map:
		var t: Textures.Tex = Textures.textures.map[n]
		_names[t.texture] = "?dup" if _names.has(t.texture) else n
	_names[Textures.white().texture] = "<white>"

# --- The drawing, as the dump writes it -------------------------------------------------------------------------------

static func _label(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


static func _gfx(g: SvGraphics) -> Array:
	var out: Array = []
	for ins: SvGraphics.Instruction in g.instructions:
		var shapes: Array = []
		for s: SvGraphics.Shape in ins.shapes:
			if s is SvGraphics.RectShape:
				var r: SvGraphics.RectShape = s
				shapes.append(["rect", r.x, r.y, r.w, r.h])
			elif s is SvGraphics.PolyShape:
				var p: SvGraphics.PolyShape = s
				shapes.append(["poly", p.closed, Array(p.points)])
			else:
				shapes.append(["?"])
		var stroke: bool = ins is SvGraphics.Stroke
		out.append(["stroke" if stroke else "fill", ins.color, ins.alpha, (ins as SvGraphics.Stroke).width if stroke else null,
			shapes])
	return out


## The name of what a sprite shows, and its Tex.
func _tex_name(s: Sprite2D) -> String:
	return str(_names.get(s.texture, "?unknown"))


func _tex_of(texture_name: String) -> Textures.Tex:
	return Textures.white() if texture_name == "<white>" else Textures.textures.map.get(texture_name)


## The dump's `flat`: the display tree under `n` (itself first), depth first, a record a node.
func _flat(n: Node, out: Array) -> Array:
	if n is PixelText:
		var t: PixelText = n
		var st: Dictionary = t.style
		out.append(["t", _label(t), st["color"], st["scale"], st["outline"], st["glow"], st["glow_alpha"], st["shadow"],
			st["align"], st["max_width"], st["line_gap"], t.position.x, t.position.y, t.pivot_x, t.pivot_y, t.text_width,
			t.text_height, t.modulate.a, t.visible])
		return out
	if n is SvGraphics:
		var g: SvGraphics = n
		out.append(["g", g.position.x, g.position.y, g.modulate.a, g.visible, _gfx(g)])
		return out
	if n is Sprite2D:
		var s: Sprite2D = n
		var tname: String = _tex_name(s)
		var tex: Textures.Tex = _tex_of(tname)
		var ax: float = -s.offset.x / tex.width() + 0.0 if tex != null else NAN
		var ay: float = -s.offset.y / tex.height() + 0.0 if tex != null else NAN
		out.append(["s", tname, s.position.x, s.position.y, ax, ay, s.modulate.a, s.visible])
		return out
	var c: Node2D = n
	out.append(["c", c.position.x, c.position.y, c.scale.x, c.scale.y, c.rotation, c.modulate.a, c.visible,
		c.get_child_count()])
	for k: Node in c.get_children():
		_flat(k, out)
	return out


## What each field of a record is: "n" a node's float32 value (against the TS double rounded to float32, by value),
## "e" exact (numbers by their bits, any NaN for any NaN; instructions, texts, flags).
const KINDS: Dictionary = {
	"t": ["e", "e", "e", "e", "e", "e", "e", "e", "e", "e", "e", "n", "n", "e", "e", "e", "e", "n", "e"],
	"g": ["e", "n", "n", "n", "e", "e"],
	"s": ["e", "e", "n", "n", "e", "e", "n", "e"],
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
				return "%s[%d]: %s, want %s (%s)" % [path, k, _n(a), _n(b), str(want)]
		else:
			var d: String = _diff(got[k], want[k], "%s[%d]" % [path, k])
			if d != "":
				return d + " (in %s)" % str(want).left(400)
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
		return "%s: %s, want %s" % [path, _n(a), _n(b)]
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


## A paint op's frame: ["paint", time, interval, countIn, need, hits, marks ("h", "m", "." a beat), hitAt, status,
## touch, noticesBottom].
static func _frame(op: Array) -> RhythmView.RhythmFrame:
	var marks: Array = []
	for ch: String in str(op[6]):
		marks.append("hit" if ch == "h" else ("miss" if ch == "m" else null))
	var hit_at: Array[float] = []
	for x: Variant in op[7]:
		hit_at.append(float(x))
	return RhythmView.RhythmFrame.new(float(op[1]), float(op[2]), float(op[3]), float(op[4]), float(op[5]), marks, hit_at,
		str(op[8]), bool(op[9]), float(op[10]))


## A view made as the fixture made it, driven by its ops, its whole drawing compared with the TS's after every op (the
## TS's tree rebuilt from its changes). Returns [ops, nodes compared, sprite records, stroke instructions seen].
func _drive(fixture_name: String) -> Array:
	var f: Dictionary = Fixtures.load("beat_view/" + fixture_name)
	var view: RhythmView = RhythmView.new(str(f["title"]), float(f["beats"]), str(f["cue"]))
	var want: Array = (f["start"] as Array).duplicate()
	var bad: int = 0
	var d0: String = _tree_diff(_flat(view, []), want, "%s, as made" % fixture_name)
	if d0 != "":
		check(false, d0)
		bad += 1
	var ops: Array = f["ops"]
	var out: Array = f["out"]
	check_eq(ops.size(), out.size(), fixture_name + ": ops and outs")
	var old: Array = []
	var nodes: int = 0
	var sprites: int = 0
	var strokes: int = 0
	for k: int in ops.size():
		var op: Array = ops[k]
		match str(op[0]):
			"layout":
				view.layout(float(op[1]), float(op[2]))
			"figure":
				if view.figure != null:
					old.append(view.figure)
				view.set_figure(str(op[1]), str(op[2]))
			"paint":
				view.paint(_frame(op))
			_:
				check(false, "%s: an op %s" % [fixture_name, str(op)])
		var ch: Array = out[k]
		var n: int = int(ch[0])
		if n != want.size():
			want = []
			want.resize(n)
		for e: Array in ch[1]:
			want[int(e[0])] = e[1]
		var got: Array = _flat(view, [])
		var d: String = _tree_diff(got, want, "%s, op %d %s" % [fixture_name, k, str(op).left(160)])
		if d != "":
			check(false, d)
			bad += 1
			if bad > 3:
				break
		nodes += got.size()
		for r: Array in got:
			if r[0] == "s":
				sprites += 1
			elif r[0] == "g":
				for ins: Array in r[5]:
					if ins[0] == "stroke":
						strokes += 1
	for o: Variant in old:
		check(is_instance_valid(o) and (o as Node).get_parent() == null and (o as Node).is_queued_for_deletion(),
			fixture_name + ": a figure replaced is out of the view and queued")
		if is_instance_valid(o):
			(o as Node).free()
	view.free()
	return [ops.size(), nodes, sprites, strokes]

# --- The pure functions -----------------------------------------------------------------------------------------------

func test_the_pose_clock_the_oar_s_swing_the_march_s_frames_and_the_score_as_the_ts() -> void:
	var f: Dictionary = Fixtures.load("beat_view/tables")
	check_bits(BeatFigure.OAR_STROKE, float(f["oarStrokeConst"]), "OAR_STROKE")
	check_eq(RhythmView.RHYTHM_HINT, f["hint"], "RHYTHM_HINT")
	for r: Array in f["pose"]:
		check_bits(BeatFigure.pose_clock(float(r[0])), float(r[1]), "poseClock(%s)" % _n(float(r[0])))
	var oars: int = 0
	for r: Array in f["oar"]:
		check_near(BeatFigure.oar_stroke(float(r[0])), float(r[1]), "oarStroke(%s)" % _n(float(r[0])))
		oars += 1
	check(oars > 100, "only %d oar cases" % oars)
	var cells: int = 0
	for a: Dictionary in f["march"]:
		var holds: PackedFloat64Array = PackedFloat64Array()
		if a["holds"] != null:
			for x: Variant in a["holds"]:
				holds.append(float(x))
		var def: Manifest.AnimDef = Manifest.AnimDef.new(int(a["frames"]), float(a["fps"]), true, holds)
		var since: Array = a["since"]
		var hits: Array = a["hits"]
		for hi: int in hits.size():
			for si: int in since.size():
				var want: Variant = (a["out"][hi] as Array)[si]
				var got: Variant = BeatFigure.march_frame(def, float(since[si]), float(hits[hi]))
				var at: String = "marchFrame(%s, %s, %s)" % [a["name"], _n(float(since[si])), _n(float(hits[hi]))]
				if want == null:
					check(got == null, "%s: %s, want null" % [at, str(got)])
				else:
					check(got is int and float(got) == float(want), "%s: %s, want %s" % [at, str(got), str(want)])
				cells += 1
	check(cells > 1000, "only %d marchFrame cases" % cells)
	for r: Array in f["score"]:
		check_eq(RhythmView.rhythm_score(float(r[0]), float(r[1]), float(r[2])), str(r[3]), "rhythmScore")


## tests/rhythm.test.ts's describe "Zampanò's poses on the board" (its four it()s; test_rhythm.gd, the rhythm game
## package's, may hold them too): the standing poses through the count-in, the walk's holds, the oar, his room sideways.
func test_the_figure_marches_half_a_cycle_a_beat_and_pulls_the_oar_through_a_stroke() -> void:
	check_bits(BeatFigure.pose_clock(-Config.STORY.RHYTHM.START_DELAY), 0.0, "poseClock(-START_DELAY)")
	check_near(BeatFigure.pose_clock(0.0), Config.STORY.RHYTHM.START_DELAY, "poseClock(0)")
	# He stands and breathes through the count-in: the standing poses loop on the seconds since the start.
	for key: String in ["zampanoKnight", "sbrimbrulonKnight", "bagnaskizEmperor"]:
		for anim: String in ["idle", "sit"]:
			var a: Manifest.AnimDef = (Manifest.CHARACTERS[key] as Manifest.CharacterDef).anims[anim]
			var frames: Dictionary = {}
			var t: float = -Config.STORY.RHYTHM.START_DELAY
			while t < 0.0:
				frames[AnimationTiming.animation_frame(a, BeatFigure.pose_clock(t))] = true
				t += 0.05
			check(frames.size() > 1, "%s %s: %d frames through the count-in" % [key, anim, frames.size()])
	# The oar through a stroke stays within [0, 1].
	var ts: float = 0.0
	while ts < BeatFigure.OAR_STROKE:
		var s: float = BeatFigure.oar_stroke(ts)
		check(s >= 0.0 and s <= 1.0, "oarStroke(%s) = %s" % [_n(ts), _n(s)])
		ts += 0.01
	# His room sideways: the hit frame and the track never come near him.
	var widest: float = 0.0
	for level: Variant in Config.DIFFICULTY.LEVELS.values():
		widest = maxf(widest, float((level as Dictionary)["RHYTHM_WINDOW"]))
	var max_past: float = Config.STORY.RHYTHM.WINDOW * widest * Config.STORY.RHYTHM.CUE_SPEED
	for wh: Array in [[430.0, 200.0], [320.0, 198.0]]:
		var r: Sideways.RhythmLayout = Sideways.rhythm_sideways(float(wh[0]), float(wh[1]))
		check(r.figure_x + Sideways.RHYTHM_FIGURE.REACH + 2.0 + Sideways.RHYTHM_PAST + Sideways.RHYTHM_CUE_HALF <= r.hit_x,
			"%s: the track clear of him" % str(wh))
	check(Sideways.RHYTHM_PAST >= max_past, "RHYTHM_PAST covers the widest window")
	var walk: Manifest.AnimDef = Manifest.CHARACTERS["zampano"].anims["walk"]
	var got: Array = []
	for t: float in [0.0, 0.1, 0.18, 0.3]:
		got.append(BeatFigure.march_frame(walk, t, 1.0))
	check_eq(got, [0, 1, 2, 3], "the first beat's step")
	check(BeatFigure.march_frame(walk, 0.37, 1.0) == null, "the step is over")
	got = []
	for t: float in [0.0, 0.1, 0.18, 0.3]:
		got.append(BeatFigure.march_frame(walk, t, 2.0))
	check_eq(got, [4, 5, 6, 7], "the second beat's step")
	check_eq(BeatFigure.march_frame(walk, 0.1, 3.0), 1, "the third, a left step again")
	check(BeatFigure.march_frame(walk, 0.0, 0.0) == null, "no beat struck")
	check(BeatFigure.march_frame(walk, -0.01, 1.0) == null, "before the beat")
	check_eq(BeatFigure.march_frame(Manifest.AnimDef.new(4, 9.0, true), 0.12, 2.0), 3, "no holds: 1/9 s a frame")
	check(BeatFigure.march_frame(walk, 60.0 / Config.STORY.PARADE.BPM - 0.01, 1.0) == null, "over before the next beat")
	check_bits(BeatFigure.oar_stroke(-0.1), 0.0, "before")
	check_bits(BeatFigure.oar_stroke(0.0), 0.0, "at the start")
	check_bits(BeatFigure.oar_stroke(BeatFigure.OAR_STROKE), 0.0, "at the end")
	check_bits(BeatFigure.oar_stroke(BeatFigure.OAR_STROKE + 0.1), 0.0, "after")
	check_near(BeatFigure.oar_stroke(BeatFigure.OAR_STROKE / 2.0), 1.0, "the middle")
	check(BeatFigure.OAR_STROKE < 60.0 / Config.STORY.ROWING.BPM, "a stroke is over before the next beat")

# --- The board as the TS draws it -------------------------------------------------------------------------------------

func test_the_board_laid_out_through_the_views_as_the_ts_draws_it() -> void:
	for game_name: String in ["parade", "rowing"]:
		var r: Array = _drive("views/" + game_name)
		check(int(r[0]) >= 40, "%s: only %d ops" % [game_name, int(r[0])])
		check(int(r[2]) >= 200, "%s: only %d sprite records" % [game_name, int(r[2])])
		# The rowing's oar is drawn (a stroke) at every view; the parade draws none.
		if game_name == "rowing":
			check(int(r[3]) >= 20, "only %d oar strokes" % int(r[3]))
		else:
			check_eq(int(r[3]), 0, "no oar in the parade")


## A view painted as made (the game's layout comes first, but the view stands alone): before any layout, its default
## one; before any figure, the cues and the banners drawn all the same; its very first frame a win, the score green
## from the start; then short of the need (yellow) and won again, the figure set, an odd sideways view; then a view half
## a pixel tall, a banner held at its floor (rounded after the clamp, as the TS).
func test_a_board_painted_as_made_before_its_layout_and_its_figure_as_the_ts_draws_it() -> void:
	var r: Array = _drive("views/fresh")
	check_eq(int(r[0]), 10, "the ops")
	var f: Dictionary = Fixtures.load("beat_view/views/fresh")
	var first: Array = (f["out"] as Array)[0]
	var green: bool = false
	var banners: int = 0
	for e: Array in first[1]:
		var rec: Array = e[1]
		if rec[0] == "t" and str(rec[1]) == "8/12  NEED 8":
			green = rec[2] == Config.C.green
		elif rec[0] == "s" and str(rec[1]).begins_with("banner") and rec[7]:
			banners += 1
	check(green, "the first frame's score is drawn green")
	check(banners >= 2, "banners shown with no figure (%d)" % banners)


func test_the_games_played_frame_by_frame_as_the_ts_draws_them() -> void:
	var ops: int = 0
	var strokes: int = 0
	for run_name: String in ["parade-upright", "rowing-sideways", "parade-sideways", "rowing-upright"]:
		var r: Array = _drive("runs/" + run_name)
		ops += int(r[0])
		strokes += int(r[3])
	check(ops >= 400, "only %d ops" % ops)
	check(strokes >= 100, "only %d oar strokes" % strokes)


func test_the_board_at_its_boundaries_as_the_ts_draws_it() -> void:
	var r: Array = _drive("runs/edges")
	check(int(r[0]) >= 150, "only %d ops" % int(r[0]))


## What the fixtures say in words: the game's lines reach the board (a few read as text; the fixtures hold them all).
func test_the_board_says_what_the_ts_says() -> void:
	var texts: Dictionary = {}
	for run_name: String in ["parade-upright", "rowing-sideways"]:
		var f: Dictionary = Fixtures.load("beat_view/runs/" + run_name)
		for ch: Array in f["out"]:
			for e: Array in ch[1]:
				var rec: Array = e[1]
				if rec[0] == "t" and rec[18]:
					texts[rec[1]] = true
	for t: String in ["VENI CREATOR", "INTO THE HARBOUR", "TAP ON THE BEAT", "SPACE ON THE BEAT", "ON THE BEAT!",
			"RIGHTED BY A SAILOR", "STROKE!", "OUT OF TIME", "TOO EARLY", "ONE PRESS A BEAT", "7/12  NEED 8", "RAISE", "ROW"]:
		check(texts.has(t), "the runs show %s" % t)

# --- The figure on the board ------------------------------------------------------------------------------------------

func test_the_figure_stands_over_the_lane_and_under_the_banners_and_follows_the_layout() -> void:
	var view: RhythmView = RhythmView.new("VENI CREATOR", 12.0, "RAISE")
	check_eq(view.get_child_count(), 22, "the veil, the lane, four banners, twelve cues, four texts")
	check(view.figure == null, "no figure until the game sets him")
	var up: Sideways.RhythmLayout = Sideways.rhythm_upright(216, 400)
	view.set_figure("zampano", "march")
	var first: BeatFigure = view.figure
	check_eq(view.get_child(2), first, "over the veil and the lane")
	check_eq(view.get_child_count(), 23, "one figure")
	check_eq(first.position, Vector2(up.figure_x, up.figure_y), "placed on the default layout")
	view.layout(430, 200)
	var side: Sideways.RhythmLayout = Sideways.rhythm_sideways(430, 200)
	check_eq(first.position, Vector2(side.figure_x, side.figure_y), "moved with the layout")
	view.set_figure("zampanoKnight", "row")
	check(first.get_parent() == null and first.is_queued_for_deletion(), "the old one out of the view, queued")
	check_eq(view.get_child_count(), 23, "still one figure")
	check_eq(view.get_child(2), view.figure, "the new one in its place")
	check_eq(view.figure.position, Vector2(side.figure_x, side.figure_y), "placed on the layout in force")
	check_eq(view.figure.pose, "row", "rowing")
	check_eq(view.figure.skin, "zampanoKnight", "in armour")
	first.free()
	# A frame with nothing struck: he sits, the oar held ready (no splash); a frame mid-stroke: the splash.
	var frame: RhythmView.RhythmFrame = RhythmView.RhythmFrame.new(0.5, 60.0 / 64.0, 2.0, 8.0, 0.0,
		[null, null, null, null, null, null, null, null, null, null, null, null], [] as Array[float], "", true, 0.0)
	view.paint(frame)
	check_eq(view.figure.oar.fills.size(), 4, "the plank, the sea, the blade")
	check_eq(view.figure.oar.strokes.size(), 1, "the shaft")
	frame.hits = 1.0
	frame.marks[0] = "hit"
	frame.hit_at = [0.5 - BeatFigure.OAR_STROKE / 2.0] as Array[float]
	view.paint(frame)
	check_eq(view.figure.oar.fills.size(), 6, "the splash either side of the blade")
	view.free()
