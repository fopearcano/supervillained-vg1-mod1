## Godot-only (no TS twin): the story HUD (godot/src/ui/story/story_hud.gd), its notices (godot/src/ui/hud/
## notice_stack.gd) and the screen overlay (godot/src/ui/effects/screen_overlay.gd, visor_overlay.gd) against the TS's,
## fixtures of area `story_hud` (scripts/godot/dump/story_hud.dump.ts, computed in the harness's Chromium with
## src/ui/hud/noticeStack.ts, src/ui/story/storyHud.ts, src/ui/effects/screenOverlay.ts and visorOverlay.ts on the booted
## game: real PIXI, its pixel font):
## - `consts`: UPRIGHT_NOTICE_TOP, NOTICE_LANDSCAPE, METERS_BOTTOM;
## - `cover`: visorCover over views, covers and maxima (exact: + - * /, min, max);
## - `visor`: a scripted VisorOverlay run (the visor coming down and up, both styles, views upright and sideways, the
##   player high, low and off the view, tiny views): the slit and the bands' Graphics after every call;
## - `overlay`: a scripted ScreenOverlay run in a tree like the story scene's (the containers moved: his place on the
##   screen through every parent): the slit, the visor's Graphics, the fog and flash Graphics (the fog's hole: PIXI's
##   `cut`), whether the overlay shows and the flash's alpha, after every call;
## - `fog`: the fog over views, his places and fog values, and `cuts`: Graphics cut with PIXI's `cut()` (holes inside,
##   left of, above, below and on the edges of rects and polygons either way round, two cuts, the loop of two, a stroke
##   cut): the instructions and holes, and the geometry PIXI's renderer builds (buildContextBatches, earcut): whether
##   earcut keeps each hole (`CutGraphics.hole_bridged`) and the area painted (`cut_polygons`), equal wherever the hole
##   lies inside its shape. Where a hole earcut keeps crosses the shape's edge, earcut's triangles over the self-crossing
##   ring are its own (sampled: a few pixel centres to most of the view differ from the shape minus the hole): not
##   reproduced (the port paints the shape minus the hole), and the test checks that only such rows differ;
## - `notices`: scripted NoticeStack runs (upright and sideways, delays, a board, waiting and joined notices, notices
##   under the whole HUD, the phone turned, speech's clear line coming back up): every notice's words, colour, life,
##   state, place in the layer, text (content, visibility, place, alpha, wrap width, size) and plate (visibility, place,
##   alpha, Graphics), the clear line, the upright bottom and the layer's children, after every call;
## - `hud`: scripted StoryHud runs (the title before the layout, objectives of one to three lines and none, MENU off and
##   on, the meters (Supervillained full: its frame's blink), mode meters in and out of range and NaN, views upright,
##   sideways and fractional, a second HUD on the same Input): the texts, the icons, MENU, bottom and textBandBottom, the
##   Graphics (plates, meters, MENU, the mode bar) and the Input's menu button, after every call.
## Also Godot-only checks with no fixture: the overlay with no parent logs the TS's TypeError, the StoryHud read as the
## notices' NoticeHud (through `get`), and the fog's hole as painted (CutGraphics.cut_polygons: the rect minus the
## circle's polygon where earcut bridges it, in pieces with no hole; the pixels themselves are the screenshots').
## Node values are float32: a node's place and alpha are compared with the fixture's double through JsMath.fround.
extends TestCase

## Nodes a test made (freed at its end: nodes outside the tree are not freed by reference counting, and the runner
## never flushes the queue of queue_free).
var _made: Array[Node] = []

func _init() -> void:
	# The HUD's icons, built as the game builds them.
	if not Textures.textures.has("hudTear_0"):
		Build.build_global_textures("current")

func _free_made() -> void:
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made = []

static func _content(t: PixelText) -> String:
	var out: String = ""
	for sp: Dictionary in t.content:
		out += str(sp["text"])
	return out

func _numbers(got: Array, want: Array, what: String) -> void:
	check_eq(got.size(), want.size(), what + ": count")
	for k: int in mini(got.size(), want.size()):
		check_bits(float(got[k]), Fixtures.num(want[k]), "%s [%d]" % [what, k])

## A node value (float32) against the fixture's double.
func _f32(got: float, want: Variant, what: String) -> void:
	check_bits(got, JsMath.fround(Fixtures.num(want)), what)

# --- Graphics contents (test_green_zone_hud.gd's, with holes) -------------------------------------------------------

func _shapes(got: Array, want: Array, what: String) -> void:
	check_eq(got.size(), want.size(), what + ": shapes")
	for j: int in mini(got.size(), want.size()):
		var s: SvGraphics.Shape = got[j]
		var ws: Array = want[j]
		var sh: String = "%s shape %d" % [what, j]
		match str(ws[0]):
			"rect":
				check(s is SvGraphics.RectShape, sh + ": a rect")
				if s is SvGraphics.RectShape:
					var rs: SvGraphics.RectShape = s
					_numbers([rs.x, rs.y, rs.w, rs.h], ws.slice(1), sh)
			"circle":
				check(s is SvGraphics.CircleShape, sh + ": a circle")
				if s is SvGraphics.CircleShape:
					var cs: SvGraphics.CircleShape = s
					_numbers([cs.x, cs.y, cs.r], ws.slice(1), sh)
			"poly":
				check(s is SvGraphics.PolyShape, sh + ": a polygon")
				if s is SvGraphics.PolyShape:
					var ps: SvGraphics.PolyShape = s
					check_eq(ps.closed, ws[1], sh + ": closed")
					_numbers(Array(ps.points), ws[2], sh + ": points")
			_:
				check(false, sh + ": unknown shape %s" % str(ws[0]))

## An SvGraphics' instructions (and a CutGraphics' holes) against PIXI's GraphicsContext as the fixture writes it.
func _check_gfx(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.instructions.size(), want.size(), what + ": instructions")
	var holes: Dictionary = (g as ScreenOverlay.CutGraphics).holes if g is ScreenOverlay.CutGraphics else {}
	for k: int in mini(g.instructions.size(), want.size()):
		var ins: SvGraphics.Instruction = g.instructions[k]
		var w: Array = want[k]
		var wh: String = "%s: instruction %d" % [what, k]
		check_eq("stroke" if ins is SvGraphics.Stroke else "fill", w[0], wh)
		check_bits(ins.color, Fixtures.num(w[1]), wh + " color")
		check_bits(ins.alpha, Fixtures.num(w[2]), wh + " alpha")
		if ins is SvGraphics.Stroke:
			check_bits((ins as SvGraphics.Stroke).width, Fixtures.num(w[3]), wh + " width")
		else:
			check(w[3] == null, wh + ": a fill has no width")
		_shapes(ins.shapes, w[4], wh)
		if w[5] == null:
			check(not holes.has(ins), wh + ": no hole")
		else:
			check(holes.has(ins), wh + ": a hole")
			if holes.has(ins):
				_shapes(holes[ins], w[5], wh + " hole")

# --- Constants and visorCover ----------------------------------------------------------------------------------------

func test_consts() -> void:
	var c: Dictionary = Fixtures.load("story_hud/consts")
	check_bits(NoticeStack.UPRIGHT_NOTICE_TOP, Fixtures.num(c["UPRIGHT_NOTICE_TOP"]), "UPRIGHT_NOTICE_TOP")
	var n: Dictionary = c["NOTICE_LANDSCAPE"]
	var mine: Dictionary = {"PAD": NoticeStack.NOTICE_LANDSCAPE.PAD, "PAD_Y": NoticeStack.NOTICE_LANDSCAPE.PAD_Y,
		"LINE": NoticeStack.NOTICE_LANDSCAPE.LINE, "EDGE": NoticeStack.NOTICE_LANDSCAPE.EDGE,
		"FLOOR_UP": NoticeStack.NOTICE_LANDSCAPE.FLOOR_UP}
	check_eq(mine.keys(), n.keys(), "NOTICE_LANDSCAPE's keys")
	for k: String in n:
		check_bits(mine[k], Fixtures.num(n[k]), "NOTICE_LANDSCAPE." + k)
	check_bits(StoryHud._METERS_BOTTOM, Fixtures.num(c["METERS_BOTTOM"]), "METERS_BOTTOM")

func test_visor_cover_against_the_ts() -> void:
	var rows: Array = Fixtures.load("story_hud/cover")
	var bad: Array[String] = []
	for r: Array in rows:
		var got: float = VisorOverlay.visor_cover(Fixtures.num(r[2]), Fixtures.num(r[3]), Fixtures.num(r[0]),
			Fixtures.num(r[1]))
		var want: float = Fixtures.num(r[4])
		if not ((is_nan(got) and is_nan(want)) or JsNumber.raw(got) == JsNumber.raw(want)):
			bad.append("visorCover(%s, %s, %s, %s): got %s, want %s" % [r[2], r[3], r[0], r[1], got, want])
	check(rows.size() > 5000, "%d rows" % rows.size())
	check(bad.is_empty(), "%d differ: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])

# --- VisorOverlay ----------------------------------------------------------------------------------------------------

func test_fixture_visor() -> void:
	var f: Dictionary = Fixtures.load("story_hud/visor")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	var o: VisorOverlay = null
	var compared: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		if str(op[0]) == "new":
			o = VisorOverlay.new()
			_made.append(o)
		else:
			o.update(Fixtures.num(op[1]), Fixtures.num(op[2]), Fixtures.num(op[3]), Fixtures.num(op[4]), op[5])
		var want: Array = states[k]
		var at: String = "op %d %s" % [k, str(op)]
		var before: int = failures.size()
		check_bits(o.slit.top, Fixtures.num(want[0]), at + ": slit top")
		check_bits(o.slit.bottom, Fixtures.num(want[1]), at + ": slit bottom")
		_check_gfx(o._g, gfx[int(want[2])], at + ": bands")
		if failures.size() > before:
			break
		compared += 1
	check(compared > 100 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	_free_made()

# --- ScreenOverlay ---------------------------------------------------------------------------------------------------

func test_fixture_overlay() -> void:
	var f: Dictionary = Fixtures.load("story_hud/overlay")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	var o: ScreenOverlay = null
	var nodes: Dictionary[String, Node2D] = {}
	var compared: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		match str(op[0]):
			"new":
				o = ScreenOverlay.new()
				nodes = {}
				for key: String in ["root", "stage", "world", "layer", "player", "ui"]:
					nodes[key] = Node2D.new()
				nodes["root"].add_child(nodes["stage"])
				nodes["root"].add_child(nodes["ui"])
				nodes["stage"].add_child(nodes["world"])
				nodes["world"].add_child(nodes["layer"])
				nodes["layer"].add_child(nodes["player"])
				nodes["ui"].add_child(o)
				_made.append(nodes["root"])
			"place":
				nodes[str(op[1])].position = Vector2(Fixtures.num(op[2]), Fixtures.num(op[3]))
			"visor":
				o.visor = Fixtures.num(op[1])
			"style":
				o.visor_style = op[1]
			"fog":
				o.fog = Fixtures.num(op[1])
			"flash":
				o.flash(Fixtures.num(op[1]), Fixtures.num(op[2]))
			"update":
				o.update(Fixtures.num(op[1]))
			"draw":
				o.paint(Fixtures.num(op[1]), Fixtures.num(op[2]), nodes["player"] if op[3] == true else null)
				_veil_as_the_ts(o._overlay_g, Fixtures.num(op[1]), Fixtures.num(op[2]), "op %d" % k)
			_:
				check(false, "unknown op %s" % str(op))
		var want: Array = states[k]
		var at: String = "op %d %s" % [k, str(op)]
		var before: int = failures.size()
		check_bits(o.slit.top, Fixtures.num(want[0]), at + ": slit top")
		check_bits(o.slit.bottom, Fixtures.num(want[1]), at + ": slit bottom")
		_check_gfx(o._visor_overlay._g, gfx[int(want[2])], at + ": the visor")
		_check_gfx(o._overlay_g, gfx[int(want[3])], at + ": the fog and flash")
		check_eq(o._overlay_shown, want[4], at + ": shown")
		check_bits(o._flash_alpha, Fixtures.num(want[5]), at + ": the flash's alpha")
		if failures.size() > before:
			break
		compared += 1
	check(compared > 80 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	_free_made()

func test_the_overlay_logs_the_ts_error_without_a_parent() -> void:
	var o: ScreenOverlay = ScreenOverlay.new()
	var player: Node2D = Node2D.new()
	player.position = Vector2(10, 300)
	o.visor = 0.5
	expect_errors(1, func() -> void: o.paint(216, 400, player), "no parent")
	o.free()
	player.free()

## The area a fill of a CutGraphics paints (CutGraphics.fill_polygons: its shapes before the last whole, the last
## minus the holes earcut bridges, as buildContextBatches gives the holes to the last shape).
static func _fill_area(ins: SvGraphics.Instruction, hole_shapes: Array) -> float:
	var total: float = 0.0
	for p: PackedVector2Array in ScreenOverlay.CutGraphics.fill_polygons(ins.shapes, hole_shapes):
		total += absf(_area(p))
	return total

## Whether the hole `hole` lies inside the shape `shape` (both as PIXI's builders give them): their common area is the
## hole's.
static func _hole_inside(shape: SvGraphics.Shape, hole: SvGraphics.Shape) -> bool:
	var outer: PackedVector2Array = ScreenOverlay.CutGraphics._vectors(ScreenOverlay.CutGraphics.built_points(shape))
	var h: PackedVector2Array = ScreenOverlay.CutGraphics._vectors(ScreenOverlay.CutGraphics.built_points(hole))
	if outer.size() < 3 or h.size() < 3:
		return true
	var common: float = 0.0
	for q: PackedVector2Array in Geometry2D.intersect_polygons(outer, h):
		common += absf(_area(q))
	return absf(common - absf(_area(h))) < 0.01

## A fill's geometry against PIXI's (`geometryOf`): whether earcut keeps each hole, and the area painted wherever every
## hole kept lies inside the shape. Returns whether a kept hole crosses the shape's edge (the area not compared).
func _check_fill_geometry(g: ScreenOverlay.CutGraphics, ins: SvGraphics.Instruction, want: Array, what: String) -> bool:
	var hole_shapes: Array = g.holes[ins] if g.holes.has(ins) else []
	var wk: Variant = want[1]
	check_eq(wk == null, not g.holes.has(ins), what + ": a hole")
	var crossing: bool = false
	if wk is Array and g.holes.has(ins):
		var kept: Array = wk
		check_eq(hole_shapes.size(), kept.size(), what + ": holes")
		var outer: PackedFloat64Array = ScreenOverlay.CutGraphics.built_points(ins.shapes[ins.shapes.size() - 1])
		for k: int in mini(hole_shapes.size(), kept.size()):
			var hp: PackedFloat64Array = ScreenOverlay.CutGraphics.built_points(hole_shapes[k])
			var bridged: bool = hp.size() >= 6 and ScreenOverlay.CutGraphics.hole_bridged(outer, hp)
			check_eq(bridged, kept[k], "%s: hole %d kept" % [what, k])
			if bridged and not _hole_inside(ins.shapes[ins.shapes.size() - 1], hole_shapes[k]):
				crossing = true
	if not crossing:
		check_abs(_fill_area(ins, hole_shapes), Fixtures.num(want[0]), 0.1, what + ": the area painted")
	return crossing

## The veil goes past the view wherever the clear circle does (since 7.5's streets burn, DECISIONS.md; the TS's was the view, and
## a circle past its edge was left out whole). Checks it, then puts the TS's rect back, so the rest compares as recorded.
func _veil_as_the_ts(g: ScreenOverlay.CutGraphics, w: float, h: float, what: String) -> void:
	if g.instructions.is_empty() or not g.holes.has(g.instructions[0]):
		return
	var veil: SvGraphics.RectShape = g.instructions[0].shapes[0]
	var c: SvGraphics.CircleShape = (g.holes[g.instructions[0]] as Array)[0]
	check(veil.x <= 0.0 and veil.y <= 0.0 and veil.x + veil.w >= w and veil.y + veil.h >= h, what + ": the veil covers the view")
	if c.r > 0.0:
		check(ScreenOverlay.CutGraphics.hole_bridged(ScreenOverlay.CutGraphics.built_points(veil), ScreenOverlay.CutGraphics.built_points(c)),
			what + ": the clear circle shows")
		check_abs(_fill_area(g.instructions[0], [c]), veil.w * veil.h - _circle_area(c), 1.0, what + ": and is the whole circle")
	veil.x = 0.0
	veil.y = 0.0
	veil.w = w
	veil.h = h


func _circle_area(c: SvGraphics.CircleShape) -> float:
	return absf(_area(ScreenOverlay.CutGraphics._vectors(ScreenOverlay.CutGraphics.built_points(c))))


func test_fixture_fog() -> void:
	var rows: Array = Fixtures.load("story_hud/fog")
	var compared: int = 0
	var crossing_rows: int = 0
	var differing_rows: int = 0
	for r: Array in rows:
		var w: float = Fixtures.num(r[0])
		var h: float = Fixtures.num(r[1])
		var root: Node2D = Node2D.new()
		var layer: Node2D = Node2D.new()
		var ui: Node2D = Node2D.new()
		var player: Node2D = Node2D.new()
		var o: ScreenOverlay = ScreenOverlay.new()
		root.add_child(layer)
		root.add_child(ui)
		layer.add_child(player)
		ui.add_child(o)
		player.position = Vector2(Fixtures.num(r[2]), Fixtures.num(r[3]))
		o.fog = Fixtures.num(r[4])
		o.paint(w, h, player)
		var at: String = "%s x %s, him at (%s, %s), fog %s" % [w, h, Fixtures.num(r[2]), Fixtures.num(r[3]),
			Fixtures.num(r[4])]
		var before: int = failures.size()
		var geometry: Array = r[5]
		var g: ScreenOverlay.CutGraphics = o._overlay_g
		_veil_as_the_ts(g, w, h, at)
		check_eq(g.instructions.size(), geometry.size(), at + ": instructions")
		var crossing: bool = false
		if g.instructions.size() == 1 and geometry.size() == 1:
			crossing = _check_fill_geometry(g, g.instructions[0], geometry[0], at)
		# Earcut's own triangles differ from the view minus the hole only where a hole it keeps crosses the view's edge.
		var sampled: Variant = r[6]
		if crossing:
			crossing_rows += 1
			var hole: SvGraphics.Shape = (g.holes[g.instructions[0]] as Array)[0]
			var rect: PackedVector2Array = ScreenOverlay.CutGraphics._vectors(ScreenOverlay.CutGraphics.built_points(
				g.instructions[0].shapes[0]))
			var taken: float = 0.0
			for q: PackedVector2Array in Geometry2D.intersect_polygons(rect, ScreenOverlay.CutGraphics._vectors(
					ScreenOverlay.CutGraphics.built_points(hole))):
				taken += absf(_area(q))
			check_abs(_fill_area(g.instructions[0], [hole]), w * h - taken, 0.1, at + ": the view minus the hole")
		if sampled is Array and float((sampled as Array)[1]) > 0.0:
			differing_rows += 1
			check(crossing, at + ": earcut differs from the view minus the hole where the hole lies inside it")
		root.free()
		if failures.size() > before:
			break
		compared += 1
	check(compared == rows.size() and compared > 700, "rows compared (%d of %d)" % [compared, rows.size()])
	check(crossing_rows >= differing_rows and differing_rows > 0, "%d rows crossing, %d differing" % [crossing_rows,
		differing_rows])

func test_fixture_cuts() -> void:
	var cases: Array = Fixtures.load("story_hud/cuts")
	var crossing: int = 0
	for k: int in cases.size():
		var c: Dictionary = cases[k]
		var g: ScreenOverlay.CutGraphics = ScreenOverlay.CutGraphics.new()
		for op: Array in c["ops"]:
			match str(op[0]):
				"rect":
					g.rect(Fixtures.num(op[1]), Fixtures.num(op[2]), Fixtures.num(op[3]), Fixtures.num(op[4]))
				"circle":
					g.circle(Fixtures.num(op[1]), Fixtures.num(op[2]), Fixtures.num(op[3]))
				"poly":
					var pts: PackedFloat64Array = PackedFloat64Array()
					for v: Variant in op[1]:
						pts.append(Fixtures.num(v))
					g.poly(pts)
				"fill":
					g.fill(Fixtures.num(op[1]), Fixtures.num(op[2]))
				"stroke":
					g.stroke(Fixtures.num(op[1]), Fixtures.num(op[2]), Fixtures.num(op[3]))
				"cut":
					g.cut()
				_:
					check(false, "unknown op %s" % str(op))
		var at: String = "cuts %d %s" % [k, str(c["ops"])]
		_check_gfx(g, c["gfx"], at)
		var geometry: Array = c["geometry"]
		check_eq(g.instructions.size(), geometry.size(), at + ": geometry")
		for i: int in mini(g.instructions.size(), geometry.size()):
			var ins: SvGraphics.Instruction = g.instructions[i]
			if ins is SvGraphics.Stroke:
				check(geometry[i] == null, at + ": a stroke")
			elif _check_fill_geometry(g, ins, geometry[i], "%s: instruction %d" % [at, i]):
				crossing += 1
		g.free()
	check(cases.size() >= 20, "%d cases" % cases.size())
	# The holes kept across their shape's edge: on the rect's lower edge, beside the loop of two's small rect, on the
	# triangle's slanted edge.
	check_eq(crossing, 3, "fills with a hole kept across their shape's edge")

# --- NoticeStack -----------------------------------------------------------------------------------------------------

func test_fixture_notices() -> void:
	var f: Dictionary = Fixtures.load("story_hud/notices")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	var stack: NoticeStack = null
	var layer: Node2D = null
	var hud: NoticeStack.NoticeHud = null
	var compared: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		match str(op[0]):
			"new":
				layer = Node2D.new()
				_made.append(layer)
				hud = NoticeStack.NoticeHud.new(Fixtures.num(op[1]), Fixtures.num(op[2]))
				stack = NoticeStack.new(layer, hud)
			"hud":
				hud.bottom = Fixtures.num(op[1])
				hud.text_band_bottom = Fixtures.num(op[2])
			"layout":
				stack.layout(Fixtures.num(op[1]), Fixtures.num(op[2]))
			"board":
				stack.board = op[1]
			"push":
				stack.push(op[1], op[2], Fixtures.num(op[3]), Fixtures.num(op[4]))
			"update":
				stack.update(Fixtures.num(op[1]))
			_:
				check(false, "unknown op %s" % str(op))
		for n: NoticeStack.Notice in stack.items:
			if not _made.has(n):
				_made.append(n)
		var want: Dictionary = states[k]
		var at: String = "op %d %s" % [k, str(op)]
		var before: int = failures.size()
		var wi: Array = want["items"]
		check_eq(stack.items.size(), wi.size(), at + ": notices")
		for i: int in mini(stack.items.size(), wi.size()):
			var n: NoticeStack.Notice = stack.items[i]
			var w: Array = wi[i]
			var nt: String = "%s: notice %d" % [at, i]
			check_eq(n.words, w[0], nt + " words")
			check_eq(n.color, w[1], nt + " color")
			check_bits(n.life, Fixtures.num(w[2]), nt + " life")
			check_eq(n.held, w[3], nt + " held")
			check_eq(n.band, w[4], nt + " band")
			check_eq(n.plated, w[5], nt + " plated")
			check_bits(n.lower_edge, Fixtures.num(w[6]), nt + " lowerEdge")
			check_eq(float(layer.get_children().find(n)), Fixtures.num(w[7]), nt + " in the layer")
			var wt: Array = w[8]
			var t: PixelText = n._text
			check_eq(_content(t), wt[0], nt + " text")
			check_eq(t.visible, wt[1], nt + " text visible")
			_f32(t.position.x, wt[2], nt + " text x")
			_f32(t.position.y, wt[3], nt + " text y")
			_f32(t.modulate.a, wt[4], nt + " text alpha")
			check_bits(float(t.style["max_width"]), Fixtures.num(wt[5]), nt + " maxWidth")
			check_bits(t.text_width, Fixtures.num(wt[6]), nt + " textWidth")
			check_bits(t.text_height, Fixtures.num(wt[7]), nt + " textHeight")
			var wp: Array = w[9]
			var p: SvGraphics = n._plate
			check_eq(p.visible, wp[0], nt + " plate visible")
			_f32(p.position.x, wp[1], nt + " plate x")
			_f32(p.position.y, wp[2], nt + " plate y")
			_f32(p.modulate.a, wp[3], nt + " plate alpha")
			_check_gfx(p, gfx[int(wp[4])], nt + " plate")
		check_bits(stack.clear_below, Fixtures.num(want["clearBelow"]), at + ": clearBelow")
		check_bits(stack.upright_bottom, Fixtures.num(want["uprightBottom"]), at + ": uprightBottom")
		check_eq(float(layer.get_child_count()), Fixtures.num(want["children"]), at + ": the layer's children")
		if failures.size() > before:
			break
		compared += 1
	check(compared > 1000 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	_free_made()

# --- StoryHud --------------------------------------------------------------------------------------------------------

func _check_text(t: PixelText, want: Array, what: String) -> void:
	check_eq(_content(t), want[0], what + ": text")
	check_eq(t.visible, want[1], what + ": visible")
	_f32(t.position.x, want[2], what + ": x")
	_f32(t.position.y, want[3], what + ": y")
	check_bits(t.text_width, Fixtures.num(want[4]), what + ": textWidth")
	check_bits(t.text_height, Fixtures.num(want[5]), what + ": textHeight")
	check_bits(float(t.style["max_width"]), Fixtures.num(want[6]), what + ": maxWidth")

func test_fixture_hud() -> void:
	var f: Dictionary = Fixtures.load("story_hud/hud")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	var input: SvInput = SvInput.new()
	var hud: StoryHud = null
	var compared: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		match str(op[0]):
			"new":
				# On the same Input: its menu button is shared by every HUD.
				hud = StoryHud.new(input)
				_made.append(hud)
			"layout":
				hud.layout(Fixtures.num(op[1]), Fixtures.num(op[2]))
			"title":
				hud.set_title(op[1], op[2])
			"objective":
				hud.set_objective(op[1])
			"menu":
				hud.set_menu_enabled(op[1])
			"mode":
				var m: Variant = op[1]
				hud.set_mode(null if m == null else StoryHud.Mode.new(m[0], Fixtures.num(m[1]), Fixtures.num(m[2])))
			"update":
				var v: Array = op[2]
				var state: Dictionary = {"meters": {"sentiment": Fixtures.num(v[0]), "supervillained": Fixtures.num(v[1]),
					"grace": Fixtures.num(v[2]), "standing": 0.0}}
				hud.update(Fixtures.num(op[1]), state)
			_:
				check(false, "unknown op %s" % str(op))
		var want: Dictionary = states[k]
		var at: String = "op %d %s" % [k, str(op)]
		var before: int = failures.size()
		_check_text(hud._title, want["title"], at + ": title")
		_check_text(hud._objective, want["objective"], at + ": objective")
		var ml: Array = want["menuLabel"]
		_f32(hud._menu_label.position.x, ml[0], at + ": MENU x")
		_f32(hud._menu_label.position.y, ml[1], at + ": MENU y")
		check_eq(hud._menu_label.visible, ml[2], at + ": MENU visible")
		var md: Array = want["modeLabel"]
		check_eq(_content(hud._mode_label), md[0], at + ": mode label")
		check_eq(hud._mode_label.visible, md[1], at + ": mode label visible")
		_f32(hud._mode_label.position.x, md[2], at + ": mode label x")
		_f32(hud._mode_label.position.y, md[3], at + ": mode label y")
		check_bits(hud._mode_label.text_width, Fixtures.num(md[4]), at + ": mode label width")
		var icons: Array = want["icons"]
		check_eq(hud._icons.size(), icons.size(), at + ": icons")
		for i: int in mini(hud._icons.size(), icons.size()):
			_f32(hud._icons[i].position.x, icons[i][0], "%s: icon %d x" % [at, i])
			_f32(hud._icons[i].position.y, icons[i][1], "%s: icon %d y" % [at, i])
		check_eq(hud._menu.visible, want["menuVisible"], at + ": MENU's lines visible")
		check_bits(hud.bottom, Fixtures.num(want["bottom"]), at + ": bottom")
		check_bits(hud.text_band_bottom, Fixtures.num(want["textBandBottom"]), at + ": textBandBottom")
		var wg: Dictionary = want["gfx"]
		_check_gfx(hud._plates, gfx[int(wg["plates"])], at + ": plates")
		_check_gfx(hud._meters, gfx[int(wg["meters"])], at + ": meters")
		_check_gfx(hud._menu, gfx[int(wg["menu"])], at + ": menu")
		_check_gfx(hud._mode_bar, gfx[int(wg["mode"])], at + ": mode bar")
		var btn: InputTypes.VirtualButton = input.buttons.get("menu")
		var wbtn: Variant = want["button"]
		if wbtn == null:
			check(btn == null, at + ": no menu button")
		else:
			var b: Array = wbtn
			check(btn != null, at + ": the menu button")
			if btn != null:
				check_eq([btn.id, btn.action], [b[0], b[1]], at + ": button id, action")
				_numbers([btn.x, btn.y, btn.r], b.slice(2, 5), at + ": button x, y, r")
				check_eq([btn.enabled, btn.pressed], [b[5], b[6]], at + ": button enabled, pressed")
		if failures.size() > before:
			break
		compared += 1
	check(compared > 100 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	_free_made()

## Godot-only: the StoryHud is the notices' NoticeHud (read through `get`, its getters included), upright and sideways.
func test_the_story_hud_is_the_notices_hud() -> void:
	var input: SvInput = SvInput.new()
	var hud: StoryHud = StoryHud.new(input)
	var layer: Node2D = Node2D.new()
	var stack: NoticeStack = NoticeStack.new(layer, hud)
	hud.set_title("3.3", "The Beat")
	for v: Array in [[216.0, 400.0], [430.0, 200.0], [341.0, 211.0]]:
		hud.layout(v[0], v[1])
		for objective: String in ["", "KEEP THE BEAT", "KEEP THE BEAT WITH THE DRUM AND THE BELLS, AND DO NOT MISS A STROKE"]:
			hud.set_objective(objective)
			for mode: StoryHud.Mode in [null, StoryHud.Mode.new("NERVE", 0.5, 0xff7a1f)]:
				hud.set_mode(mode)
				var at: String = "%s x %s, objective %d, mode %s" % [v[0], v[1], objective.length(), mode != null]
				check_bits(stack._hud_bottom(), hud.bottom, at + ": bottom")
				check_bits(stack._hud_text_band_bottom(), hud.text_band_bottom, at + ": textBandBottom")
	layer.free()
	hud.free()

## The area of a polygon (the shoelace formula; its sign gives the winding).
static func _area(p: PackedVector2Array) -> float:
	var a: float = 0.0
	for k: int in p.size():
		var q: Vector2 = p[(k + 1) % p.size()]
		a += float(p[k].x) * float(q.y) - float(q.x) * float(p[k].y)
	return a / 2.0

## Godot-only: the fog's hole as painted (CutGraphics.cut_polygons, the region PIXI's earcut fills): pieces with no hole
## covering the rect minus the circle's outline (buildCircle's polygon) where earcut bridges the hole (its leftmost
## point on the rect: not left of it, not above or below it), the whole rect where it does not, wherever the circle is.
func test_the_fog_s_hole_covers_the_rect_minus_the_circle() -> void:
	var rect: SvGraphics.RectShape = SvGraphics.RectShape.new(0, 0, 216, 400)
	for c: Array in [[114.0, 215.0, 34.0, true], [114.0, 215.0, 114.0, true], [114.0, 215.0, 114.5, false],
			[114.0, 215.0, 150.5, false], [-20.0, 30.0, 60.0, false], [200.0, 390.0, 34.0, true],
			[108.0, 200.0, 600.0, false], [114.0, 215.0, 0.0, false], [114.0, 215.0, -12.0, false],
			[400.0, 900.0, 34.0, false], [100.0, 400.0, 20.0, true], [100.0, 0.0, 20.0, true],
			[100.0, -0.5, 20.0, false], [100.0, 400.5, 20.0, false]]:
		var circle: SvGraphics.CircleShape = SvGraphics.CircleShape.new(c[0], c[1], c[2])
		var holes: Array[SvGraphics.Shape] = [circle]
		var hole_points: PackedFloat64Array = ScreenOverlay.CutGraphics.built_points(circle)
		var bridged: bool = hole_points.size() >= 6 and ScreenOverlay.CutGraphics.hole_bridged(
			ScreenOverlay.CutGraphics.built_points(rect), hole_points)
		check_eq(bridged, c[3], "circle %s: bridged" % str(c))
		var pieces: Array[PackedVector2Array] = ScreenOverlay.CutGraphics.cut_polygons(rect, holes)
		var covered: float = 0.0
		for p: PackedVector2Array in pieces:
			covered += absf(_area(p))
		# The circle's polygon clipped to the rect (what the hole takes away, when bridged).
		var taken: float = 0.0
		var outline: PackedVector2Array = SvGraphics.outline_of(circle)
		if bridged:
			for q: PackedVector2Array in Geometry2D.intersect_polygons(SvGraphics.outline_of(rect), outline):
				taken += absf(_area(q))
		check_abs(covered, 216.0 * 400.0 - taken, 0.05, "circle %s" % str(c))
		# Every piece within the rect (none is the hole itself, enclosed).
		for p: PackedVector2Array in pieces:
			for q: Vector2 in p:
				check(q.x >= -0.01 and q.x <= 216.01 and q.y >= -0.01 and q.y <= 400.01,
					"circle %s: a point %s off the rect" % [str(c), q])
	# A rect PIXI's builder refuses (no width or height) paints nothing, hole or not.
	for r: Array in [[0.0, 0.0, 0.0, 400.0], [0.0, 0.0, 216.0, -1.0]]:
		var flat: SvGraphics.RectShape = SvGraphics.RectShape.new(r[0], r[1], r[2], r[3])
		var none: Array[SvGraphics.Shape] = []
		check(ScreenOverlay.CutGraphics.cut_polygons(flat, none).is_empty(), "rect %s: nothing" % str(r))
