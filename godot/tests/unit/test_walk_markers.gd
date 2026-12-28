## Godot-only (no TS twin): the walk's drawings, godot/src/entities/markers/sight_cone.gd (SightCones), goal_markers.gd
## (GoalMarkers), flames.gd (Flames) and godot/src/ui/hud/offscreen_arrow.gd (OffscreenArrow), against the TS's,
## fixtures of area `walk_markers` (scripts/godot/dump/walk_markers.dump.ts, computed in the harness's Chromium with
## src/entities/markers/sightCone.ts, goalMarkers.ts, flames.ts and src/ui/hud/offscreenArrow.ts on the booted game:
## real PIXI, its textures and pixel font):
## - `cones`: a SightCones run (facings round the compass, unnormalized, zero and signed zeros; alerts on both sides of
##   0.05; ranges and half angles from 0 up; cones over cones, clears): the Graphics after every call;
## - `goal`: a GoalMarkers run (mirages, spots, goal rings at times and places, negative ones among them): the Graphics
##   after every call;
## - `flames`: Flames runs (flames lit right and left of the map's centre line, on fractional tiles, stood on a curved
##   ground and back, lit while it stands, a ground sinking and rising by halves (Math.round's negative halves),
##   animated over times whose remainder is negative, a whole number, a hair past one or a hair below 0): the burning
##   tiles in order, each flame's place, frame and index among the children, `has` over probes, after every call;
##   flame_0's size and the anchor a sprite of it gets;
## - `arrow`: an OffscreenArrow run (views upright, sideways and square; cameras; targets in view, round it and far off;
##   slits; next to him; tall targets; HUD lines; captions long, empty, null, repeated, changed; a new arrow): the
##   Graphics, the caption (text, visibility, place, size, wrap width, pivot, style) and the children (in order) after
##   every call,
##   and what the renderer builds for each Graphics' strokes, against what the arrow paints (`outer_geometry`);
## - `outer`: strokes outside a rect, a circle (empty ones among them) and polygons open and closed, as the renderer
##   builds them, against `outer_geometry`;
## - `lines`: PIXI's buildLine as the renderer builds a stroke (the arrow's triangles round the circle, both ways round,
##   at every alignment; squares closed and open; a spike past the miter limit; points in a line; a path closed on its
##   first point; short sides under a wide stroke; two points): `OuterStrokeGraphics.build_line`'s strip and triangles.
## A Graphics' instruction is compared exactly in its colour, width and kind, its alpha and points within check_near's
## tolerance (cos, sin, atan2 are the platform's); a stroke's alignment 0 is a stroke the arrow's OuterStrokeGraphics
## notes as outer (0.5: not). An ellipse (PIXI's `ellipse`, RingLayer.EllipseGraphics) is the closed polygon of
## `ellipse_points` of the fixture's ellipse, within the tolerance. Node values are float32: a node's place is
## compared with the fixture's double through JsMath.fround.
extends TestCase

## The curved ground of the flames' runs: effects.dump.ts's (exact: the same expression in the TS).
class TestCurve extends SvCurve.CurvedGround:
	func drop_at(x: float, y: float) -> float:
		return (x * x) / 1024 + (y * y) / 512

## A ground that sinks and rises by halves: the dump's DIP (exact).
class TestDip extends SvCurve.CurvedGround:
	func drop_at(x: float, y: float) -> float:
		return (x - y) / 8

## drawSpot's stand-in (the walk's PickupEntity: gx, gy).
class Spot extends RefCounted:
	var gx: float
	var gy: float

	func _init(p_gx: float, p_gy: float) -> void:
		gx = p_gx
		gy = p_gy

func _init() -> void:
	# The flames' frames, the actors' shadows; the caption's font.
	if not Textures.textures.has("flame_0") or not Textures.textures.has("stag_0"):
		Build.build_global_textures("current")

# --- Graphics ---------------------------------------------------------------------------------------------------------

func _points(got: PackedFloat64Array, want: PackedFloat64Array, what: String) -> bool:
	if got.size() != want.size():
		check_eq(got.size(), want.size(), what + ": points")
		return false
	for k: int in got.size():
		if not TestCase.near(got[k], want[k]):
			check_near(got[k], want[k], "%s: point %d" % [what, k])
			return false
	return true

static func _doubles(a: Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for v: Variant in a:
		out.append(Fixtures.num(v))
	return out

func _shape(got: SvGraphics.Shape, want: Array, what: String) -> bool:
	if not got is SvGraphics.PolyShape:
		check(false, "%s: not a polygon" % what)
		return false
	var poly: SvGraphics.PolyShape = got
	if want[0] == "poly":
		if poly.closed != want[1]:
			check_eq(poly.closed, want[1], what + ": closed")
			return false
		return _points(poly.points, _doubles(want[2]), what)
	if want[0] != "ellipse":
		check(false, "%s: a %s shape" % [what, want[0]])
		return false
	if not poly.closed:
		check(false, what + ": an open ellipse")
		return false
	var pts: PackedFloat64Array = RingLayer.EllipseGraphics.ellipse_points(Fixtures.num(want[1]), Fixtures.num(want[2]),
		Fixtures.num(want[3]), Fixtures.num(want[4]))
	return _points(poly.points, pts, what + " (an ellipse)")

## An SvGraphics' instructions against PIXI's GraphicsContext as the fixture writes it (see the header).
func _gfx(g: SvGraphics, want: Array, what: String) -> bool:
	var got: Array[SvGraphics.Instruction] = g.instructions
	if got.size() != want.size():
		check_eq(got.size(), want.size(), "%s: instructions" % what)
		return false
	for k: int in got.size():
		var ins: SvGraphics.Instruction = got[k]
		var w: Array = want[k]
		var at: String = "%s: instruction %d" % [what, k]
		var action: String = "stroke" if ins is SvGraphics.Stroke else "fill"
		if action != w[0]:
			check_eq(action, w[0], at)
			return false
		if JsNumber.raw(ins.color) != JsNumber.raw(Fixtures.num(w[1])):
			check_bits(ins.color, Fixtures.num(w[1]), at + " color")
			return false
		if not TestCase.near(ins.alpha, Fixtures.num(w[2])):
			check_near(ins.alpha, Fixtures.num(w[2]), at + " alpha")
			return false
		if ins is SvGraphics.Stroke:
			if JsNumber.raw((ins as SvGraphics.Stroke).width) != JsNumber.raw(Fixtures.num(w[3])):
				check_bits((ins as SvGraphics.Stroke).width, Fixtures.num(w[3]), at + " width")
				return false
			var outer: bool = g is OffscreenArrow.OuterStrokeGraphics and (g as OffscreenArrow.OuterStrokeGraphics).is_outer(ins)
			var alignment: float = Fixtures.num(w[5])
			if alignment != (0.0 if outer else 0.5):
				check(false, "%s: alignment %s, stroked %s" % [at, alignment, "outside" if outer else "on the middle"])
				return false
		elif w[3] != null or w[5] != null:
			check(false, at + ": a fill with a width or an alignment")
			return false
		var shapes: Array = w[4]
		if ins.shapes.size() != shapes.size():
			check_eq(ins.shapes.size(), shapes.size(), at + " shapes")
			return false
		for s: int in shapes.size():
			if not _shape(ins.shapes[s], shapes[s], "%s shape %d" % [at, s]):
				return false
	return true

## The strokes outside their shapes as the Graphics paints them (`OuterStrokeGraphics.outer_geometry`, a shape the
## builder refuses giving no point) against the renderer's batches: per stroke instruction, [vertices, indices] per shape
## the builder takes.
func _strokes(g: OffscreenArrow.OuterStrokeGraphics, want: Array, what: String) -> bool:
	var got: Array[SvGraphics.Stroke] = g.strokes
	if got.size() != want.size():
		check_eq(got.size(), want.size(), what + ": strokes")
		return false
	for k: int in got.size():
		if not g.is_outer(got[k]):
			check(false, "%s: stroke %d not outside its shapes" % [what, k])
			return false
		var built: Array[OffscreenArrow.StrokeGeometry] = []
		for geo: OffscreenArrow.StrokeGeometry in OffscreenArrow.OuterStrokeGraphics.outer_geometry(got[k]):
			if geo.vertices.size() > 0:
				built.append(geo)
		var batches: Array = want[k]
		if built.size() != batches.size():
			check_eq(built.size(), batches.size(), "%s: stroke %d's batches" % [what, k])
			return false
		for b: int in built.size():
			var at: String = "%s: stroke %d batch %d" % [what, k, b]
			if not _points(built[b].vertices, _doubles(batches[b][0]), at + " vertices"):
				return false
			var indices: Array = batches[b][1]
			var ok: bool = built[b].indices.size() == indices.size()
			for i: int in mini(built[b].indices.size(), indices.size()):
				ok = ok and built[b].indices[i] == int(indices[i])
			if not ok:
				check_eq(Array(built[b].indices), indices, at + " indices")
				return false
	return true

# --- Sight cones ------------------------------------------------------------------------------------------------------

func test_fixture_cones() -> void:
	var f: Dictionary = Fixtures.load("walk_markers/cones")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	var cones: SightCones = SightCones.new()
	var a: Actor = Actor.new("watcher", "stag", 0, 0)
	var compared: int = 0
	for k: int in ops.size():
		var op: Array = ops[k]
		if op[0] == "clear":
			cones.clear()
		else:
			a.gx = Fixtures.num(op[1])
			a.gy = Fixtures.num(op[2])
			a.facing = SvProjection.Vec2.new(Fixtures.num(op[3]), Fixtures.num(op[4]))
			a.alert = Fixtures.num(op[5])
			a.sight = Actor.Sight.new(Fixtures.num(op[6]), Fixtures.num(op[7]))
			cones.draw_cone(a)
		if not _gfx(cones._g, gfx[int(states[k])], "op %d %s" % [k, op]):
			break
		compared += 1
	check(compared == ops.size() and compared > 40, "states compared (%d of %d)" % [compared, ops.size()])
	check_eq(cones.get_child_count(), 1, "one Graphics")
	cones.free()
	a.free()

# --- Goal markers -----------------------------------------------------------------------------------------------------

func test_fixture_goal_markers() -> void:
	var f: Dictionary = Fixtures.load("walk_markers/goal")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	var markers: GoalMarkers = GoalMarkers.new()
	var compared: int = 0
	var kinds: Dictionary[String, int] = {}
	for k: int in ops.size():
		var op: Array = ops[k]
		var kind: String = op[0]
		kinds[kind] = kinds.get(kind, 0) + 1
		if kind == "clear":
			markers.clear()
		else:
			var x: float = Fixtures.num(op[1])
			var y: float = Fixtures.num(op[2])
			var t: float = Fixtures.num(op[3])
			match kind:
				"mirage":
					markers.draw_mirage(SvProjection.Vec2.new(x, y), t)
				"spot":
					markers.draw_spot(Spot.new(x, y), t)
				_:
					markers.draw_goal_ring(SvProjection.Vec2.new(x, y), t)
		if not _gfx(markers._g, gfx[int(states[k])], "op %d %s" % [k, op]):
			break
		compared += 1
	check(compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	check(kinds.get("mirage", 0) >= 3 and kinds.get("spot", 0) >= 10 and kinds.get("ring", 0) >= 10, "every drawing")
	markers.free()

# --- Flames -----------------------------------------------------------------------------------------------------------

func test_fixture_flames() -> void:
	var f: Dictionary = Fixtures.load("walk_markers/flames")
	var frame: Array = f["frame"]
	var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("flame", 0))
	check_bits(tex.width(), Fixtures.num(frame[0]), "flame_0's width")
	check_bits(tex.height(), Fixtures.num(frame[1]), "flame_0's height")
	check_bits(tex.anchor_x, Fixtures.num(frame[2]), "flame_0's anchor x")
	check_bits(tex.anchor_y, Fixtures.num(frame[3]), "flame_0's anchor y")
	var anchor: Array = f["anchor"]
	var offset: Vector2 = Vector2(-Fixtures.num(anchor[0]) * tex.width(), -Fixtures.num(anchor[1]) * tex.height())
	var probes: Array = f["probes"]
	var curve: TestCurve = TestCurve.new()
	var dip: TestDip = TestDip.new()
	var frames: Array[Texture2D] = []
	for v: int in 3:
		frames.append(Textures.textures.get_tex(Manifest.sprite_name("flame", v)).texture)
	var compared: int = 0
	var total: int = 0
	var seen: Dictionary[int, bool] = {}
	for run: Dictionary in f["runs"]:
		var fl: Flames = Flames.new()
		var ops: Array = run["ops"]
		var states: Array = run["states"]
		total += ops.size()
		for k: int in ops.size():
			var op: Array = ops[k]
			match str(op[0]):
				"light":
					fl.light(int(op[1]), Fixtures.num(op[2]), Fixtures.num(op[3]))
				"stand":
					fl.stand(curve if op[1] == "curve" else (dip if op[1] == "dip" else null))
				_:
					fl.animate(Fixtures.num(op[1]))
			if not _flames_state(fl, states[k], probes, frames, offset, "op %d %s" % [k, op], seen):
				break
			compared += 1
		fl.free()
	check(compared == total and total > 60, "states compared (%d of %d)" % [compared, total])
	check(seen.size() == 3, "every frame shown (%s)" % [seen.keys()])

func _flames_state(fl: Flames, want: Array, probes: Array, frames: Array[Texture2D], offset: Vector2, what: String,
		seen: Dictionary[int, bool]) -> bool:
	var keys: Array[int] = fl.keys()
	var want_keys: Array = want[0]
	if keys.size() != want_keys.size():
		check_eq(keys.size(), want_keys.size(), what + ": keys")
		return false
	for k: int in keys.size():
		if keys[k] != int(want_keys[k]):
			check_eq(keys, want_keys, what + ": keys")
			return false
	var rows: Array = want[1]
	for k: int in keys.size():
		var row: Array = rows[k]
		var s: Sprite2D = fl._fire[keys[k]]
		var at: String = "%s: flame %d" % [what, keys[k]]
		if int(row[0]) != keys[k]:
			check_eq(keys[k], row[0], at)
			return false
		if JsNumber.raw(fl._x[s]) != JsNumber.raw(Fixtures.num(row[1])):
			check_bits(fl._x[s], Fixtures.num(row[1]), at + ": x")
			return false
		if s.position.x != JsMath.fround(Fixtures.num(row[1])) or s.position.y != JsMath.fround(Fixtures.num(row[2])):
			check(false, "%s: at %s, expected (%s, %s)" % [at, s.position, Fixtures.num(row[1]), Fixtures.num(row[2])])
			return false
		var variant: int = frames.find(s.texture)
		if variant != int(row[3]):
			check_eq(variant, row[3], at + ": frame")
			return false
		seen[variant] = true
		if s.get_index() != int(row[4]) or s.get_parent() != fl:
			check_eq(s.get_index(), row[4], at + ": index among the children")
			return false
		if s.offset != offset or s.centered:
			check(false, "%s: offset %s, centered %s (expected %s)" % [at, s.offset, s.centered, offset])
			return false
	var has: Array = want[2]
	for k: int in probes.size():
		if fl.has(int(probes[k])) != has[k]:
			check_eq(fl.has(int(probes[k])), has[k], "%s: has(%d)" % [what, probes[k]])
			return false
	return true

## PIXI keeps a sprite's anchor as a fraction of its first texture: a flame shows a frame of another size with
## flame_0's fraction of that frame's size (the delivered frames are one size and flame_0's anchor x is a half, so the
## fixture cannot tell). Frames of other sizes stand in for the run, the registry's put back after it.
func test_flames_keep_flame_0_s_anchor_fraction() -> void:
	var saved: Array[Textures.Tex] = []
	var sizes: Array[PackedFloat64Array] = [PackedFloat64Array([10, 20, 3, 15]), PackedFloat64Array([30, 8, 1, 1]),
		PackedFloat64Array([12, 12, 6, 6])]
	for v: int in 3:
		saved.append(Textures.textures.get_tex(Manifest.sprite_name("flame", v)))
		var img: Image = Image.create(int(sizes[v][0]), int(sizes[v][1]), false, Image.FORMAT_RGBA8)
		Textures.textures.set_tex(Manifest.sprite_name("flame", v), Textures.Tex.new(
			Textures.Region.whole(ImageTexture.create_from_image(img)), sizes[v][2], sizes[v][3]))
	var fl: Flames = Flames.new()
	fl.light(1, 0, 0)
	var s: Sprite2D = fl._fire[1]
	check_eq(s.offset, Vector2(-3, -15), "flame_0: its own anchor")
	# x = 0: frame floor(time * 8) % 3.
	for t: float in [0.125, 0.25, 0.375]:
		fl.animate(t)
		var v: int = floori(t * 8) % 3
		var want: Vector2 = Vector2(-0.3 * sizes[v][0], -0.75 * sizes[v][1])
		check(s.texture == Textures.textures.get_tex(Manifest.sprite_name("flame", v)).texture, "time %s: flame_%d" % [t, v])
		check(s.offset.is_equal_approx(want), "time %s: offset %s, expected %s" % [t, s.offset, want])
	fl.free()
	for v: int in 3:
		Textures.textures.set_tex(Manifest.sprite_name("flame", v), saved[v])

## Flames stand as the World asks of a Standing thing (duck-typed: `stand`), and keys() is a copy.
func test_flames_are_standing_and_keys_are_a_copy() -> void:
	var fl: Flames = Flames.new()
	check(fl.has_method("stand"), "a Standing thing")
	fl.light(3, 1, 2)
	var keys: Array[int] = fl.keys()
	keys.append(9)
	check_eq(fl.keys(), [3] as Array[int], "keys() is a copy")
	check(not fl.has(9), "not burning")
	fl.free()

# --- The arrow --------------------------------------------------------------------------------------------------------

static func _content(t: PixelText) -> String:
	var out: String = ""
	for sp: Dictionary in t.content:
		out += str(sp["text"])
	return out

func _caption(a: OffscreenArrow, want: Variant, what: String) -> bool:
	var t: PixelText = a._caption
	if want == null:
		if t != null:
			check(false, what + ": a caption made")
			return false
		return true
	if t == null:
		check(false, what + ": no caption")
		return false
	var w: Array = want
	var ok: bool = _content(t) == w[0] and t.visible == w[1]
	ok = ok and t.position.x == JsMath.fround(Fixtures.num(w[2])) and t.position.y == JsMath.fround(Fixtures.num(w[3]))
	ok = ok and JsNumber.raw(t.text_width) == JsNumber.raw(Fixtures.num(w[4]))
	ok = ok and JsNumber.raw(t.text_height) == JsNumber.raw(Fixtures.num(w[5]))
	ok = ok and JsNumber.raw(float(t.style["max_width"])) == JsNumber.raw(Fixtures.num(w[6]))
	ok = ok and JsNumber.raw(t.pivot_x) == JsNumber.raw(Fixtures.num(w[7]))
	ok = ok and JsNumber.raw(t.pivot_y) == JsNumber.raw(Fixtures.num(w[8]))
	ok = ok and t.style["align"] == w[9] and t.style["color"] == w[10] and t.style["outline"] == w[11]
	if not ok:
		check(false, "%s: caption [%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s], expected %s" % [what, _content(t),
			t.visible, t.position.x, t.position.y, t.text_width, t.text_height, t.style["max_width"], t.pivot_x, t.pivot_y,
			t.style["align"], t.style["color"], t.style["outline"], w])
	return ok

## The names the TS lifted over their own arrow, held sideways (2026-12-28: beside it now, GoalPointer.caption_centre), by the
## operation that placed them: the name's x then and now. It stays there until the next one places it.
const BESIDE: Dictionary = {61: [65.0, 81.0], 63: [357.0, 349.0], 81: [281.0, 260.0]}

## Drawn at the TS's own places (TsArrow), as the game's arrow stands elsewhere now.
func test_fixture_arrow() -> void:
	var f: Dictionary = Fixtures.load("walk_markers/arrow")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	var geometry: Array = f["geometry"]
	check_eq(geometry.size(), gfx.size(), "the strokes' geometry of every Graphics")
	var a: OffscreenArrow = TsArrow.new()
	var compared: int = 0
	var arrows: int = 0
	var shown: int = 0
	var built: int = 0
	var beside: Variant = null
	for k: int in ops.size():
		var op: Array = ops[k]
		match str(op[0]):
			"new":
				a.free()
				a = TsArrow.new()
			"caption":
				a.set_caption(op[1])
			"clear":
				a.clear()
			_:
				var slit: GoalPointer.PointerSlit = null
				if op[7] != null:
					slit = GoalPointer.PointerSlit.new(Fixtures.num(op[7][0]), Fixtures.num(op[7][1]))
				a.point_at(SvProjection.Vec2.new(Fixtures.num(op[1]), Fixtures.num(op[2])),
					SvProjection.Vec2.new(Fixtures.num(op[3]), Fixtures.num(op[4])), Fixtures.num(op[5]), Fixtures.num(op[6]),
					slit, op[8], Fixtures.num(op[9]), Fixtures.num(op[10]))
		var want: Array = states[k]
		var what: String = "op %d %s" % [k, op]
		if str(op[0]) not in ["caption", "clear"]:
			beside = BESIDE.get(k)
		if beside != null and want[1] != null:
			check_bits(want[1][2], beside[0], what + ": the TS's x")
			want = want.duplicate(true)
			want[1][2] = beside[1]
		if not _gfx(a._g, gfx[int(want[0])], what) or not _caption(a, want[1], what):
			break
		if not _strokes(a._g, geometry[int(want[0])], what):
			break
		built += a._g.strokes.size()
		var children: Array = want[2]
		var got: Array = [float(a._g.get_index()), float(a._caption.get_index() if a._caption != null else -1),
			float(a.get_child_count())]
		if got != children or a._g.get_parent() != a:
			check_eq(got, children, what + ": children (the Graphics' index, the caption's, how many)")
			break
		arrows += a._g.instructions.size()
		if a._caption != null and a._caption.visible:
			shown += 1
		compared += 1
	check(compared == ops.size() and compared > 100, "states compared (%d of %d)" % [compared, ops.size()])
	check(arrows > 100 and shown > 30 and built > 40, "arrows (%d), captions shown (%d), outlines built (%d)" % [arrows,
		shown, built])
	a.free()

## The corners of the arrow drawn ([] for none).
static func _tips(a: OffscreenArrow) -> Array:
	return Array(((a._g.instructions[0] as SvGraphics.Fill).shapes[0] as SvGraphics.PolyShape).points) if not a._g.instructions.is_empty() else []

## point_at is the place GoalPointer gives for a target of the world, drawn; lies_over says whether the arrow or the name covers a box.
func test_the_arrow_points_from_the_place_the_rule_gives_and_says_what_it_lies_over() -> void:
	var a: OffscreenArrow = OffscreenArrow.new()
	var b: OffscreenArrow = OffscreenArrow.new()
	for q: OffscreenArrow in [a, b]:
		q.set_caption("THE ARMOURY")
	var all: Depth.Rect = Depth.Rect.new(0, 0, 200, 430)
	check(not a.lies_over(all), "a name set, nothing shown")
	var cam: SvProjection.Vec2 = SvProjection.Vec2.new(500, 900)
	for t: Array in [[620.0, 850.0, "off the right"], [500.0, 620.0, "over the top"], [500.0, 900.0, "in the view: its name"]]:
		a.clear()
		b.clear()
		a.point_at(SvProjection.Vec2.new(t[0], t[1]), cam, 200, 430, null, false)
		b.show_at(GoalPointer.goal_pointer(t[0] - 400, t[1] - 685, 200, 430, null), 200, 430, false)
		check_eq(a._caption.position, b._caption.position, "%s: the name" % t[2])
		check_eq(_tips(a), _tips(b), "%s: the arrow" % t[2])
		check(a.lies_over(all), "%s: up" % t[2])
	# Behind the visor's slit, under a long HUD (upright and sideways), a tall target in view: all of it handed on.
	for t: Array in [[500.0, 990.0, 216, 400, GoalPointer.PointerSlit.new(120, 260), 0, 0, "under the slit"], [530.0, 640.0, 216, 400, null, 95, 0, "over the top, a long HUD"],
			[530.0, 640.0, 430, 200, null, 85, 0, "the same sideways"], [560.0, 830.0, 430, 200, null, 85, 0, "under that HUD"], [500.0, 900.0, 200, 430, null, 0, 40, "a tall one in view"],
			[500.0, 895.0, 430, 200, null, 85, 0, "one seen just under a long HUD"]]:
		a.clear()
		b.clear()
		var place: GoalPointer.PointerPlace = GoalPointer.goal_pointer(t[0] - (500 - t[2] / 2.0), t[1] - (900 - t[3] / 2.0), t[2], t[3], t[4], t[5])
		a.point_at(SvProjection.Vec2.new(t[0], t[1]), cam, t[2], t[3], t[4], false, t[6], t[5])
		b.show_at(place, t[2], t[3], false, t[6], t[5])
		check_eq(a._caption.position, b._caption.position, "%s: the name" % t[7])
		check_eq(_tips(a), _tips(b), "%s: the arrow" % t[7])
	# Off the right at y 165: the arrow at (186, 165), the name (88 x 8) to its left.
	a.clear()
	a.point_at(SvProjection.Vec2.new(620, 850), cam, 200, 430, null, false)
	var c: Vector2 = a._caption.position
	var hw: float = a._caption.text_width / 2
	for q: Array in [[186.0 - 8 - 5, 165.0 - 5, true, "the arrow's left"], [186.0 + 7, 165.0, true, "its right"], [186.0 + 8, 165.0, false, "beside it"], [186.0, 165.0 + 8, false, "under it"],
			[186.0, 165.0 - 8 - 10, false, "over it"], [c.x - hw - 9, c.y, true, "the name's left end"], [c.x - hw - 10, c.y, false, "beside the name"], [c.x, c.y + 4, false, "under the name"], [c.x, c.y - 13, true, "its top"]]:
		check_eq(a.lies_over(Depth.Rect.new(q[0], q[1], 10, 10)), q[2], q[3])
	a.clear()
	check(not a.lies_over(all), "cleared")
	a.point_at(cam, cam, 200, 430, null, true)
	check(not a.lies_over(all), "beside a target in the view: nothing")
	a.set_caption(null)
	a.point_at(SvProjection.Vec2.new(620, 850), cam, 200, 430, null, false)
	check(a.lies_over(all), "an arrow with no name")
	a.free()
	b.free()

## The walk destroys the arrow: out of its parent at once, freed with its children at the end of the frame.
func test_arrow_destroy() -> void:
	var parent: Node2D = Node2D.new()
	var a: OffscreenArrow = OffscreenArrow.new()
	parent.add_child(a)
	a.set_caption("THE ARMOURY")
	check_eq(a.get_child_count(), 2, "the Graphics and the caption")
	a.destroy()
	check(a.get_parent() == null, "out of its parent")
	check(a.is_queued_for_deletion(), "queued")
	a.free()
	parent.free()

## Strokes outside a rect, a circle and polygons, as the renderer builds them (the arrow strokes only its triangle).
func test_fixture_outer() -> void:
	var cases: Array = Fixtures.load("walk_markers/outer")
	var compared: int = 0
	var refused: int = 0
	for c: Array in cases:
		var shape: Array = c[0]
		var g: OffscreenArrow.OuterStrokeGraphics = OffscreenArrow.OuterStrokeGraphics.new()
		match str(shape[0]):
			"rect":
				g.rect(Fixtures.num(shape[1]), Fixtures.num(shape[2]), Fixtures.num(shape[3]), Fixtures.num(shape[4]))
			"circle":
				g.circle(Fixtures.num(shape[1]), Fixtures.num(shape[2]), Fixtures.num(shape[3]))
			_:
				g.poly(_doubles(shape[2]), shape[1])
		g.stroke_outer(Fixtures.num(c[1]), 0x120818)
		var strokes: Array = c[2]
		if _strokes(g, strokes, "outer %s width %s" % [shape, c[1]]):
			compared += 1
			if (strokes[0] as Array).is_empty():
				refused += 1
		g.free()
	check(compared == cases.size() and compared >= 10 and refused >= 3, "shapes compared (%d of %d, %d refused)" % [
		compared, cases.size(), refused])

# --- PIXI's buildLine -------------------------------------------------------------------------------------------------

func test_build_line_is_pixi_s() -> void:
	var cases: Array = Fixtures.load("walk_markers/lines")
	var compared: int = 0
	for c: Array in cases:
		var pts: PackedFloat64Array = _doubles(c[0])
		var what: String = "line %s closed %s width %s alignment %s" % [pts, c[1], c[2], c[3]]
		var geo: OffscreenArrow.StrokeGeometry = OffscreenArrow.OuterStrokeGraphics.build_line(pts, Fixtures.num(c[2]),
			Fixtures.num(c[3]), c[1])
		if not _points(geo.vertices, _doubles(c[4]), what + ": vertices"):
			continue
		var want: Array = c[5]
		var ok: bool = geo.indices.size() == want.size()
		for k: int in mini(geo.indices.size(), want.size()):
			ok = ok and geo.indices[k] == int(want[k])
		if not ok:
			check_eq(Array(geo.indices), want, what + ": indices")
			continue
		compared += 1
	check(compared == cases.size() and compared > 90, "lines compared (%d of %d)" % [compared, cases.size()])

## The arrow's strokes are PIXI's outer ones: the strip runs from the outline out by the width, never inside it.
func test_the_arrow_s_stroke_lies_outside_its_triangle() -> void:
	var a: OffscreenArrow = OffscreenArrow.new()
	a.point_at(SvProjection.Vec2.new(-500, 200), SvProjection.Vec2.new(108, 200), 216, 400, null, false)
	check_eq(a._g.instructions.size(), 2, "a fill and its stroke")
	var stroke: SvGraphics.Instruction = a._g.instructions[1]
	check(stroke is SvGraphics.Stroke and a._g.is_outer(stroke), "an outer stroke")
	check(not a._g.is_outer(a._g.instructions[0]), "the fill is not")
	var tri: SvGraphics.PolyShape = stroke.shapes[0]
	var geo: OffscreenArrow.StrokeGeometry = OffscreenArrow.OuterStrokeGraphics.build_line(tri.points, 1, 0, true)
	var poly: PackedVector2Array = PackedVector2Array()
	for k: int in range(0, tri.points.size(), 2):
		poly.append(Vector2(tri.points[k], tri.points[k + 1]))
	for k: int in range(0, geo.vertices.size(), 2):
		var v: Vector2 = Vector2(geo.vertices[k], geo.vertices[k + 1])
		# On the outline (within float32) or outside the triangle.
		var on_edge: bool = false
		for e: int in 3:
			var p0: Vector2 = poly[e]
			var p1: Vector2 = poly[(e + 1) % 3]
			if Geometry2D.get_closest_point_to_segment(v, p0, p1).distance_to(v) < 1e-4:
				on_edge = true
		check(on_edge or not Geometry2D.is_point_in_polygon(v, poly), "vertex %d (%s) outside" % [k >> 1, v])
	a._g.clear()
	check(not a._g.is_outer(stroke), "clear forgets the outer strokes")
	a.free()
