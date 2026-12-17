extends TestCase
## Godot-only (tests/bridgeScreen.test.ts is test_bridge_screen.gd; tests/bridgeGame.test.ts mocks the board): the flying
## bridge's board (BridgeView, godot/src/ui/minigames/bridge_view.gd) against the TS from the fixtures bridge_view/*
## (scripts/godot/dump/bridge_view.dump.ts, made in the harness's Chromium on the booted game: its pixel font, the
## cast's sheets and the delivered dawn sky):
## - `bridge_view/functions`: bridge_upright and bridge_layout over a grid of views (upright and sideways, odd, zero and
##   negative ones, NaN and infinite ones: JS's Math.max over a NaN), bridge_hill_x and bar_room on each; bridge_shout_y
##   over notices' bottoms and text heights (NaN too),
##   bridge_shout_x over text widths at the shout's heights and at the edge where it stops standing over the hillock;
##   bridge_wait_label over every cause and streaks (NaN and the infinity too); bridge_bar_labels over both phases,
##   touch and keys, counts (halves, NaN, infinities) and the wait's words, and the keys' label at every width from 150
##   to 270 (where the count stops fitting); bridge_emperor over skins; bridge_sky over widths, seas and art sizes; the
##   constants BRIDGE_WAIT and BRIDGE_EMPEROR. Every number by its bits.
## - `bridge_view/run/*`: the board painted through scripted BridgeFrames (the drawn sky over every kind of view with
##   the three dogs and three palettes; a game upright by touch and sideways by keys: misses of each cause and their
##   waits running out, a mashed streak, a tear, the bite at each opening, the needle to the tear marks and past, the men
##   going over, the lean, the shout under no notice and under notices, openings named by no index; the delivered sky
##   reduced per view and kept while the view and the sea stay; the drawn sky until the load lands; Bagnaskiz played,
##   Mourtzouphlos hidden while the king's face is out of the registry: ops ["drop", name] and ["put", name]),
##   its whole drawing after every op, node by node (every PixelText's spans and colours, style, place, pivot, size,
##   alpha and visibility; every Graphics' fills and strokes, shape by shape, the hillock's ellipse as the closed
##   polygon of RingLayer.EllipseGraphics.ellipse_points of the TS's ellipse; every sprite's texture, place, scale,
##   rotation, alpha, visibility and anchor; the containers), and the reduced sky's pixels (its size and the FNV-1a of
##   its RGBA, in its texture's name: exact, the TS reduces with Resample's double arithmetic from the PNG's opaque
##   pixels). A node's position, scale and alpha are float32 in Godot: compared with the TS double rounded to float32,
##   by value; an anchor (worked out here from the sprite's offset and texture: (0.5, 0.9) for the four figures before
##   they show a texture, (0, 0) for the sky) by value; every other number by its bits.
## The TS's sky lands after its constructor (tryLoadTexture is asynchronous); the port reads it at once in
## `_load_art()`, which a test subclass holds back (`land()` runs it) to stand for the TS's frames before the load lands,
## and for a sky the 2D context refused to read back (never landed: the drawn sky throughout).
## Godot-only: the sheets the board and wear() make sure of (the TS's `void ensureCharacters(...)` lands later, so its
## page cannot show them).

const C := Config.C


## The board with its sky held back until `land()`.
class BridgeLate extends BridgeView:
	func _load_art() -> void:
		pass

	func land() -> void:
		super._load_art()


## The registry reversed: each registered texture's first name, by what a sprite shows; the reduced skies' names.
var _names: Dictionary = {}
var _sky_names: Dictionary = {}


func _registry_names() -> void:
	_names = {}
	for name: String in Textures.textures.map:
		var t: Texture2D = Textures.textures.map[name].texture
		if not _names.has(t):
			_names[t] = name

# --- The pure functions --------------------------------------------------------------------------------------------------

static func _layout(L: Sideways.BridgeLayout) -> Array:
	var zones: Array = []
	for z: Depth.Rect in L.zones:
		zones.append([z.x, z.y, z.w, z.h])
	return [L.open_y, L.storey_top, L.face_x0, L.face_x1, L.sea_y, L.cx, L.deck_y, L.mast_top_y, L.low_y,
		[L.bar.x, L.bar.y, L.bar.w, L.bar.h], zones]


func test_the_layouts_as_the_ts_lays_them_out() -> void:
	var rows: Array = Fixtures.load("bridge_view/functions")["layouts"]
	check(rows.size() >= 240, "the views")
	var bad: int = 0
	for r: Array in rows:
		var w: float = r[0]
		var h: float = r[1]
		var L: Sideways.BridgeLayout = BridgeView.bridge_layout(w, h)
		var rooms: Array = []
		for z: Depth.Rect in L.zones:
			rooms.append(BridgeView.bar_room(z))
		var got: Array = [_layout(BridgeView.bridge_upright(w, h)), _layout(L), BridgeView.bridge_hill_x(L), rooms]
		var d: String = _diff(got, r.slice(2), "%s x %s" % [JsNumber.to_str(w), JsNumber.to_str(h)])
		if d != "":
			check(false, d)
			bad += 1
			if bad > 5:
				return


func test_the_shout_stands_where_the_ts_puts_it() -> void:
	var f: Dictionary = Fixtures.load("bridge_view/functions")
	var ys: Array = f["shoutY"]
	var xs: Array = f["shoutX"]
	check(ys.size() >= 400 and xs.size() >= 1000, "the cases")
	var bad: int = 0
	for r: Array in ys:
		var L: Sideways.BridgeLayout = BridgeView.bridge_layout(r[0], r[1])
		var got: float = BridgeView.bridge_shout_y(L, r[0], r[1], r[2], r[3])
		var d: String = _diff(got, r[4], "shout y %s" % str(r))
		if d != "":
			check(false, d)
			bad += 1
	for r: Array in xs:
		var L: Sideways.BridgeLayout = BridgeView.bridge_layout(r[0], r[1])
		var got: float = BridgeView.bridge_shout_x(L, r[0], r[2], r[3])
		var d: String = _diff(got, r[4], "shout x %s" % str(r))
		if d != "":
			check(false, d)
			bad += 1
		if bad > 8:
			return


func test_the_wait_s_words_and_the_bar_s_labels_as_the_ts_says_them() -> void:
	var f: Dictionary = Fixtures.load("bridge_view/functions")
	for r: Array in f["waits"]:
		check_eq(BridgeView.bridge_wait_label(r[0], r[1]), r[2], "wait %s %s" % [r[0], JsNumber.to_str(float(r[1]))])
	var rows: Array = f["labels"]
	check(rows.size() >= 1000, "the labels' cases")
	var bad: int = 0
	for r: Array in rows:
		var L: Sideways.BridgeLayout = BridgeView.bridge_layout(r[0], r[1])
		var got: Array = Array(BridgeView.bridge_bar_labels(L, r[2], r[3], r[4], r[5], r[6]))
		if got != r[7]:
			check_eq(got, r[7], "labels %s" % str(r.slice(0, 7)))
			bad += 1
			if bad > 8:
				return
	for r: Array in f["emperors"]:
		check_eq(BridgeView.bridge_emperor(r[0]), r[1], "the emperor for " + str(r[0]))
	var constants: Dictionary = f["constants"]
	check_eq(BridgeView.BRIDGE_EMPEROR, constants["BRIDGE_EMPEROR"])
	check_eq(BridgeView.BRIDGE_WAIT.keys(), (constants["BRIDGE_WAIT"] as Dictionary).keys(), "BRIDGE_WAIT's keys, in order")
	check_eq(BridgeView.BRIDGE_WAIT, constants["BRIDGE_WAIT"])


func test_the_sky_s_size_and_window_as_the_ts_works_them_out() -> void:
	var rows: Array = Fixtures.load("bridge_view/functions")["skies"]
	check(rows.size() >= 500, "the cases")
	var bad: int = 0
	for r: Array in rows:
		var s: BridgeView.SkyFit = BridgeView.bridge_sky(r[0], r[1], r[2], r[3])
		var got: Array = [s.dw, s.dh, [float(s.win.x), float(s.win.y), float(s.win.w), float(s.win.h)]]
		var d: String = _diff(got, r.slice(4), "sky %s" % str(r.slice(0, 4)))
		if d != "":
			check(false, d)
			bad += 1
			if bad > 5:
				return

# --- The drawing, as the dump writes it ----------------------------------------------------------------------------------

static func _spans(t: PixelText) -> Array:
	var out: Array = []
	for span: Dictionary in t.content:
		out.append([span["text"], span.get("color")])
	return out


## A Graphics' instructions as the dump writes them: a fill of one rect at alpha 1 as [color, x, y, w, h], else
## [action, color, alpha, width or null, shapes].
static func _instrs(g: SvGraphics) -> Array:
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
		if not stroke and shapes.size() == 1 and shapes[0][0] == "rect" and ins.alpha == 1.0:
			out.append([ins.color, shapes[0][1], shapes[0][2], shapes[0][3], shapes[0][4]])
		else:
			out.append(["stroke" if stroke else "fill", ins.color, ins.alpha, (ins as SvGraphics.Stroke).width if stroke else null,
				shapes])
	return out


## The TS's instructions with each ellipse as the closed polygon RingLayer.EllipseGraphics records for it.
static func _with_ellipses(instrs: Array) -> Array:
	var out: Array = []
	for ins: Variant in instrs:
		if not ins is Array or (ins as Array).size() != 5 or not (ins as Array)[4] is Array:
			out.append(ins)
			continue
		var shapes: Array = []
		for s: Variant in (ins as Array)[4]:
			if s is Array and (s as Array)[0] == "ellipse":
				var e: Array = s
				shapes.append(["poly", true, Array(RingLayer.EllipseGraphics.ellipse_points(e[1], e[2], e[3], e[4]))])
			else:
				shapes.append(s)
		var copy: Array = (ins as Array).duplicate()
		copy[4] = shapes
		out.append(copy)
	return out


static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xffffffff
	return h


func _tex_name(t: Texture2D, view: BridgeView) -> String:
	if t == null:
		return "EMPTY"
	if t == Textures.white().texture:
		return "WHITE"
	if _names.has(t):
		return _names[t]
	if view._sky_tex != null and view._sky_tex.texture == t:
		if not _sky_names.has(t):
			var img: Image = view._sky_tex.region.image()
			_sky_names[t] = "sky:%dx%d:%d" % [img.get_width(), img.get_height(), fnv1a(img.get_data())]
		return _sky_names[t]
	return "?"


## The dump's `flat`: the display tree under `n` (itself first), depth first, a record a node.
func _flat(n: Node, view: BridgeView, out: Array) -> Array:
	if n is PixelText:
		var t: PixelText = n
		out.append(["t", _spans(t), t.style["color"], t.style["scale"], t.style["max_width"], t.style["line_gap"],
			t.style["align"], t.style["shadow"], t.position.x, t.position.y, t.pivot_x, t.pivot_y, t.text_width,
			t.text_height, t.modulate.a, t.visible])
		return out
	if n is SvGraphics:
		var g: SvGraphics = n
		out.append(["g", g.position.x, g.position.y, g.modulate.a, g.visible, _instrs(g)])
		return out
	if n is Sprite2D:
		var s: Sprite2D = n
		var tw: float = float(s.texture.get_width()) if s.texture != null else 0.0
		var th: float = float(s.texture.get_height()) if s.texture != null else 0.0
		# The anchor as drawn: a centered Sprite2D draws its texture's middle at its place, plus its offset. With no
		# texture (PIXI's EMPTY), the anchor the TS set: (0.5, 0.9) for the figures, (0, 0) for the sky.
		var ax: float = (0.0 if s == view._sky else 0.5) if tw == 0.0 else ((0.5 * tw if s.centered else 0.0) - s.offset.x) / tw
		var ay: float = (0.0 if s == view._sky else 0.9) if th == 0.0 else ((0.5 * th if s.centered else 0.0) - s.offset.y) / th
		out.append(["s", _tex_name(s.texture, view), s.position.x, s.position.y, s.scale.x, s.scale.y, s.rotation,
			s.modulate.a, s.visible, ax, ay])
		return out
	var c: Node2D = n
	out.append(["c", c.position.x, c.position.y, c.scale.x, c.scale.y, c.rotation, c.modulate.a, c.visible,
		c.get_child_count()])
	for k: Node in c.get_children():
		_flat(k, view, out)
	return out


## What each field of a record is: "n" a node's float32 value (against the TS double rounded to float32, by value), "v"
## a double by value (-0 is 0), "e" exact (numbers by their bits, any NaN for any NaN; instructions, texts, flags).
const KINDS: Dictionary = {
	"t": ["e", "e", "e", "e", "e", "e", "e", "e", "n", "n", "e", "e", "e", "e", "n", "e"],
	"g": ["e", "n", "n", "n", "e", "e"],
	"s": ["e", "e", "n", "n", "n", "n", "n", "n", "e", "v", "v"],
	"c": ["e", "n", "n", "n", "n", "n", "n", "e", "e"],
}


## Where a record differs from the TS's ("" when it agrees).
static func _record_diff(got: Array, want: Variant, path: String) -> String:
	if not want is Array or got.is_empty() or (want as Array).is_empty() or got[0] != want[0] \
			or got.size() != (want as Array).size():
		return "%s: %s, want %s" % [path, str(got).left(300), str(want).left(300)]
	var kinds: Array = KINDS[got[0]]
	for k: int in got.size():
		if kinds[k] == "n" or kinds[k] == "v":
			var a: float = float(got[k])
			var b: float = JsMath.fround(float(want[k])) if kinds[k] == "n" else float(want[k])
			if not ((is_nan(a) and is_nan(b)) or a == b):
				return "%s[%d]: %s, want %s (%s)" % [path, k, JsNumber.to_str(a), JsNumber.to_str(b), str(want).left(300)]
		else:
			var wk: Variant = want[k]
			if got[0] == "g" and k == 5:
				wk = _with_ellipses(wk)
			var d: String = _diff(got[k], wk, "%s[%d]" % [path, k])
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
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga).left(300), str(wa).left(300)]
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


## A tree's changes applied to the TS's tree as it stood: [length, [[index, record]]], a Graphics' ["G", x, y, alpha,
## visible, count, [[i, instruction]]] patching the instructions it had.
static func _apply(want: Array, change: Array) -> void:
	want.resize(int(change[0]))
	for e: Array in change[1]:
		var i: int = int(e[0])
		var rec: Array = e[1]
		if rec[0] == "G":
			var ins: Array = ((want[i] as Array)[5] as Array).duplicate()
			ins.resize(int(rec[5]))
			for p: Array in rec[6]:
				ins[int(p[0])] = p[1]
			want[i] = ["g", rec[1], rec[2], rec[3], rec[4], ins]
		else:
			want[i] = rec

# --- The runs ----------------------------------------------------------------------------------------------------------

## The TS interface BridgeFrame's keys, in its order (the fixture's frames hold them so).
const FRAME_KEYS: Array[String] = ["w", "h", "wall", "skin", "touch", "phase", "t", "tipX", "lift", "atTower", "openings",
	"axe", "bit", "lock", "cause", "streak", "lockMax", "needle", "needleMax", "band", "tear", "crossed", "crossers",
	"crossing", "lean", "shout", "shoutT", "clearTop"]


static func _frame(f: Dictionary) -> BridgeView.BridgeFrame:
	return BridgeView.BridgeFrame.new(f["w"], f["h"], f["wall"], f["skin"], f["touch"], f["phase"], f["t"], f["tipX"],
		f["lift"], f["atTower"], f["openings"], f["axe"], f["bit"], f["lock"], f["cause"], f["streak"], f["lockMax"],
		f["needle"], f["needleMax"], f["band"], f["tear"], f["crossed"], f["crossers"], f["crossing"], f["lean"], f["shout"],
		f["shoutT"], f["clearTop"])


## One fixture's run: the view made (its sky landed, late or never), worn, its tree, then each op and the tree after it,
## against the TS's. Returns the number of ops compared.
func _run(fixture: String) -> int:
	var f: Dictionary = Fixtures.load("bridge_view/run/" + fixture)
	var art: String = f["art"]
	var skin: String = f["skin"]
	var ops: Array = f["ops"]
	# The sheets the dump made sure of before making the view (the registry is shared, as the TS page's).
	var keys: Array = ["varangian", "knight", BridgeView.BRIDGE_EMPEROR, "king", skin]
	for op: Array in ops:
		if op[0] == "paint" and not keys.has((op[1] as Dictionary)["skin"]):
			keys.append((op[1] as Dictionary)["skin"])
	Build.ensure_characters(keys)
	_registry_names()
	var view: BridgeView = BridgeView.new() if art == "landed" else BridgeLate.new()
	view.wear(skin)
	_registry_names()
	_sky_names = {}
	var want: Array = (f["start"] as Array).duplicate(true)
	check_eq(_tree_diff(_flat(view, view, []), want, fixture + ": made"), "")
	var outs: Array = f["out"]
	var bad: int = 0
	var dropped: Dictionary[String, Textures.Tex] = {}
	for k: int in ops.size():
		var op: Array = ops[k]
		if op[0] == "load":
			(view as BridgeLate).land()
		elif op[0] == "drop":
			dropped[op[1]] = Textures.textures.map[op[1]]
			Textures.textures.map.erase(op[1])
		elif op[0] == "put":
			Textures.textures.map[op[1]] = dropped[op[1]]
			dropped.erase(op[1])
		else:
			check_eq((op[1] as Dictionary).keys(), FRAME_KEYS, "the frame's keys")
			view.paint(_frame(op[1]))
		_apply(want, outs[k])
		var d: String = _tree_diff(_flat(view, view, []), want, "%s: op %d %s" % [fixture, k, str(op).left(160)])
		if d != "":
			check(false, d)
			bad += 1
			if bad > 3:
				break
	# A run cut short leaves nothing out of the shared registry.
	for name: String in dropped:
		Textures.textures.map[name] = dropped[name]
	view.free()
	return ops.size()


func test_the_board_over_every_kind_of_view_drawn_as_the_ts_draws_it() -> void:
	check(_run("views") >= 14, "the views")


func test_a_game_upright_by_touch_and_sideways_by_keys_drawn_as_the_ts_draws_it() -> void:
	check(_run("game") >= 120, "the game's frames")


func test_the_dawn_sky_reduced_per_view_and_kept_while_the_view_and_the_sea_stay() -> void:
	check(_run("sky") >= 6, "the sky's frames")
	check(_run("late") >= 5, "the late sky's frames")


func test_bagnaskiz_played_mourtzouphlos_wears_the_king_s_face() -> void:
	check(_run("as") >= 8, "the frames")


func test_the_sky_is_reduced_only_when_the_view_or_the_sea_changes_and_goes_with_the_view() -> void:
	var view: BridgeView = BridgeView.new()
	check(view._sky_art != null, "the sky read back at once")
	check(not view._sky.visible, "hidden until painted")
	var frame: BridgeView.BridgeFrame = BridgeView.BridgeFrame.new(192, 310, ["#8a7660", "#4b3630", "#c8ad88"],
		"zampanoKnight", true, "drop", 1.0, 0.0, 0.0, false, [-0.6, 0.0, 0.6], 1.0, -1.0, 0.0, "", 0.0, 3.7, 0.0, 1.2,
		0.38, 0.9, 0.0, 6.0, 0.0, 0.0, "", 0.0, 0.0)
	view.wear("zampanoKnight")
	view.paint(frame)
	var first: Textures.Tex = view._sky_tex
	check(first != null and view._sky.visible, "reduced and shown")
	check_eq(view._sky_for, "192x180", "its key")
	check_eq([first.width(), first.height()], [192.0, 180.0], "the view's width down to the sea")
	frame.t = 1.5
	frame.phase = "hold"
	view.paint(frame)
	check(view._sky_tex == first, "the same view and sea: kept")
	# Another height whose sea is the same (round(311 * 0.58) is 180 too): kept.
	frame.h = 311
	view.paint(frame)
	check(view._sky_tex == first, "the same width and sea: kept")
	frame.h = 348
	view.paint(frame)
	check(view._sky_tex != first, "another sea: reduced again")
	check_eq(view._sky_for, "192x202", "its new key")
	var sky: Sprite2D = view._sky
	view.free()
	check(not is_instance_valid(sky), "the sky goes with the view")


## Godot-only (the TS's `void ensureCharacters(...)` lands after the call): the board makes sure of the axe-man's, the
## crosser's and Mourtzouphlos's sheets when it is made; wear() of the dog's at the ropes and of his face for him (the
## king's when Bagnaskiz is played). The registry and the list of built sheets are put back as they were.
func test_the_board_and_wear_make_sure_of_their_sheets() -> void:
	var built: Dictionary[String, bool] = Build.built_characters.duplicate()
	var map: Dictionary[String, Textures.Tex] = Textures.textures.map.duplicate()
	for key: String in ["varangian", "knight", BridgeView.BRIDGE_EMPEROR, "king", "zampanoKnight"]:
		Build.built_characters.erase(key)
	var view: BridgeView = BridgeView.new()
	for key: String in ["varangian", "knight", BridgeView.BRIDGE_EMPEROR]:
		check(Build.built_characters.has(key), "made: " + key)
	check(not Build.built_characters.has("king") and not Build.built_characters.has("zampanoKnight"), "made: no one else")
	view.wear("zampanoKnight")
	check(Build.built_characters.has("zampanoKnight"), "worn: the dog at the ropes")
	check(not Build.built_characters.has("king"), "worn: his face is Bagnaskiz's")
	view.wear(BridgeView.BRIDGE_EMPEROR)
	check(Build.built_characters.has("king"), "Bagnaskiz worn: the king's face")
	view.free()
	Build.built_characters.clear()
	Build.built_characters.merge(built)
	Textures.textures.map.clear()
	Textures.textures.map.merge(map)
