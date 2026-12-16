## Godot-only (no TS twin): the Green Zone's effects (godot/src/entities/effects/: Particles, Popups, RingLayer,
## BarkWaves, DigestionBubble, HideMarker, MagnetRings, ExitMarker, ForageFx) replayed against the TS from the fixtures
## of scripts/godot/dump/effects.dump.ts (area "effects": the real effects in the booted TS game). Each case is a script
## of ops replayed here as the dump made it, compared with what showed after each op (README, section 6: a scripted
## replay is a trace): discrete fields (draws, counts, the children's order, states, rounded positions, tints,
## textures, alphas that are steps, the Graphics' instructions) exactly, continuous ones (positions and speeds that
## went through Math.exp, cos, sin) within 1e-6. Node values are float32: an alpha or a scale read from a node is
## compared with the fixture's double rounded to float32 (`f`), a scale PIXI keeps is the double the port keeps
## (`PopupEntry.obj_scale`). A Graphics' ellipse (PIXI's `ellipse`, `RingLayer.EllipseGraphics`) is compared as the
## closed polygon of `ellipse_points` of the fixture's ellipse, exactly; `ellipse_points` itself against PIXI's
## buildCircle within the tolerance (`effects/ellipse`). Rounded values that flip because their raw input sat within
## 1e-6 of a half after continuous values within tolerance are accepted and listed in `flips` (printed): none so far.
## The Math.random draws (Particles' five a particle) are SvRandom's, seeded with the case's seed and counted exactly.
extends TestCase

const DT: float = 1.0 / 60.0
const EPS: float = 1e-6
const PARTICLE_KEYS: Array[String] = ["tri", "cross", "ring", "pixel", "sparkle", "coin"]
const ICON_KEYS: Array[String] = ["treat", "poop", "rainbow", "ball"]
const PARTICLE_FIELDS: Array[String] = ["x", "y", "vx", "vy", "gravity", "drag", "life", "maxLife", "fade", "spin",
	"position x", "position y", "alpha", "visible", "tint", "texture", "raw x", "raw y"]
const PARTICLE_KINDS: String = "cccceeeeeerrfeeecc"
const PARTICLE_RAW: Dictionary[int, int] = {10: 16, 11: 17}
const POPUP_FIELDS: Array[String] = ["what", "x", "y", "vy", "life", "maxLife", "scale", "pop", "keep", "sx", "sy",
	"gy", "tag", "position x", "position y", "scale x", "visible", "alpha", "width", "height", "size w", "size h"]
const POPUP_KINDS: String = "eecceeeeecceerreefeeee"
const WAVE_FIELDS: Array[String] = ["t", "life", "ox", "oy", "dx", "dy", "visible", "position x", "position y",
	"scale x", "alpha", "tint", "variant"]
const WAVE_KINDS: String = "eeeeeeerrefee"

## The rounded values accepted because their raw input sat on a half within the tolerance (see the header).
var flips: Array[String] = []

## The dump's curved ground: x * x / 1024 + y * y / 512 (exact: the same operations).
class TestCurve extends SvCurve.CurvedGround:
	func drop_at(x: float, y: float) -> float:
		return x * x / 1024 + y * y / 512

## ExitMarker's host (the TS ExitMarkerHost): `world` with its layers and curve, `map`, `add_entity`.
class FakeWorld extends RefCounted:
	var decal_layer: Node2D = Node2D.new()
	var fx_layer: Node2D = Node2D.new()
	var curve: SvCurve.CurvedGround

class FakeHost extends RefCounted:
	var world: FakeWorld = FakeWorld.new()
	var map: GameMap
	var added: Array[Entity] = []

	func add_entity(e: Entity) -> void:
		added.append(e)

func _init() -> void:
	# The textures the effects show (icons, sparks, waves, the bubble, the exit's ring and gate).
	if not Textures.textures.has("wave_0") or not Textures.textures.has("thought_0"):
		Build.build_global_textures("current")
	# The exit's ring and gate: the level's textures, in the Green Zone's palette (the booted TS game shows the park).
	if not Textures.textures.has("exitRing_0") or not Textures.textures.has("exitLandmark_2"):
		EnvironmentArt.preload_environment_art("current")
		Build.build_level_textures(StageCases.green_zone().palette)

static func _ground(name: String) -> SvCurve.CurvedGround:
	return TestCurve.new() if name == "curve" else SvCurve.FLAT_GROUND

static func _is_num(v: Variant) -> bool:
	return v is float or v is int

## PIXI's `sprite.tint` (0xRRGGBB) of a sprite whose tint is its self_modulate.
static func _tint_of(s: Node2D) -> int:
	return (s.self_modulate.to_rgba32() >> 8) & 0xffffff

static func _tex_key(s: Sprite2D, keys: Array[String]) -> String:
	for k: String in keys:
		if Textures.textures.get_tex(Manifest.sprite_name(k)).texture == s.texture:
			return k
	return "?"

## Whether `got` differs from `want` for a field of kind "c" (continuous: within EPS), "e" (exact: a number by its
## bits, anything else by type and value), "r" (a rounded number, a position: by its value, -0 equal to 0: PIXI's
## ObservablePoint keeps 0 when -0 is set on it, `0 !== -0` being false, and a node keeps the -0: the same pixels) or
## "f" (a node's float32: the double rounded to float32, exactly).
static func _differs(got: Variant, want: Variant, kind: String) -> bool:
	if _is_num(got) and _is_num(want):
		var a: float = float(got)
		var b: float = float(want)
		if is_nan(a) and is_nan(b):
			return false
		if kind == "c":
			return not (absf(a - b) <= EPS)
		if kind == "f":
			return JsNumber.raw(a) != JsNumber.raw(JsMath.fround(b))
		if kind == "r":
			return a != b
		return JsNumber.raw(a) != JsNumber.raw(b)
	if typeof(got) != typeof(want):
		return true
	return got != want

## Compares one row; a rounded field ("r") whose raw (`raw_of`: field -> the row's raw field) sits within EPS of a
## half is accepted and listed. On the first other field that differs, reports it and returns false.
func _row(got: Array, want: Array, kinds: String, fields: Array[String], what: String,
		raw_of: Dictionary[int, int] = {}) -> bool:
	check_eq(got.size(), want.size(), "%s: fields" % what)
	for f: int in mini(got.size(), want.size()):
		if not _differs(got[f], want[f], kinds[f]):
			continue
		if kinds[f] == "r" and raw_of.has(f):
			var raw: float = float(want[raw_of[f]])
			if absf(absf(raw - floorf(raw)) - 0.5) <= EPS:
				flips.append("%s: %s %s for %s (raw %s)" % [what, fields[f], got[f], want[f], raw])
				continue
		var g: Variant = got[f]
		var w: Variant = want[f]
		if _is_num(g) and _is_num(w) and kinds[f] == "c":
			check_abs(float(g), float(w), EPS, "%s: %s" % [what, fields[f]])
		elif _is_num(g) and _is_num(w) and kinds[f] == "r":
			check_eq(float(g), float(w), "%s: %s" % [what, fields[f]])
		elif _is_num(g) and _is_num(w) and kinds[f] == "f":
			check_bits(float(g), JsMath.fround(float(w)), "%s: %s (float32)" % [what, fields[f]])
		elif _is_num(g) and _is_num(w):
			check_bits(float(g), float(w), "%s: %s" % [what, fields[f]])
		else:
			check_eq(g, w, "%s: %s" % [what, fields[f]])
		return false
	return true

## Two arrays of numbers (or of anything) equal element by element (numbers by value).
func _same_list(got: Array, want: Array, what: String) -> bool:
	var same: bool = got.size() == want.size()
	if same:
		for k: int in got.size():
			if _is_num(got[k]) and _is_num(want[k]):
				if float(got[k]) != float(want[k]):
					same = false
			elif typeof(got[k]) != typeof(want[k]) or got[k] != want[k]:
				same = false
	if not same:
		check_eq(got, want, what)
	return same

## A list of rows compared row by row (`kinds`, `fields` as `_row`).
func _rows(got: Array, want: Array, kinds: String, fields: Array[String], what: String,
		raw_of: Dictionary[int, int] = {}) -> bool:
	if got.size() != want.size():
		check_eq(got.size(), want.size(), "%s: how many" % what)
		return false
	for k: int in got.size():
		if not _row(got[k], want[k], kinds, fields, "%s [%d]" % [what, k], raw_of):
			return false
	return true

# --- Graphics ----------------------------------------------------------------------------------------------------------

## A Graphics' instructions against the fixture's (see the header): each [action, color, alpha, width or null,
## shapes], an ellipse as the closed polygon of its points.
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
		var ok: bool = JsNumber.raw(ins.color) == JsNumber.raw(float(w[1])) and JsNumber.raw(ins.alpha) == JsNumber.raw(float(w[2]))
		if ins is SvGraphics.Stroke:
			ok = ok and JsNumber.raw((ins as SvGraphics.Stroke).width) == JsNumber.raw(float(w[3]))
		if not ok:
			check_bits(ins.color, float(w[1]), at + " color")
			check_bits(ins.alpha, float(w[2]), at + " alpha")
			if ins is SvGraphics.Stroke:
				check_bits((ins as SvGraphics.Stroke).width, float(w[3]), at + " width")
			return false
		var shapes: Array = w[4]
		if ins.shapes.size() != shapes.size():
			check_eq(ins.shapes.size(), shapes.size(), at + " shapes")
			return false
		for s: int in shapes.size():
			if not _shape(ins.shapes[s], shapes[s], "%s shape %d" % [at, s]):
				return false
	return true

func _shape(got: SvGraphics.Shape, want: Array, what: String) -> bool:
	if want[0] != "ellipse":
		check(false, "%s: a %s shape (the effects draw ellipses only)" % [what, want[0]])
		return false
	if not got is SvGraphics.PolyShape:
		check(false, "%s: not a polygon" % what)
		return false
	var poly: SvGraphics.PolyShape = got
	var pts: PackedFloat64Array = RingLayer.EllipseGraphics.ellipse_points(float(want[1]), float(want[2]),
		float(want[3]), float(want[4]))
	if not poly.closed or poly.points.size() != pts.size():
		check(false, "%s: the ellipse (%s, %s, %s, %s): %d points, closed %s; expected %d" % [what, want[1], want[2],
			want[3], want[4], poly.points.size(), poly.closed, pts.size()])
		return false
	for k: int in pts.size():
		if JsNumber.raw(poly.points[k]) != JsNumber.raw(pts[k]):
			check_bits(poly.points[k], pts[k], "%s: point %d" % [what, k])
			return false
	return true

## PIXI's buildCircle for an Ellipse against `ellipse_points`.
func test_ellipse_points_are_pixi_build_circle_s() -> void:
	var cases: Array = Fixtures.load("effects/ellipse")
	check(cases.size() >= 20, "the cases")
	for c: Array in cases:
		var pts: PackedFloat64Array = RingLayer.EllipseGraphics.ellipse_points(c[0], c[1], c[2], c[3])
		var want: Array = c[5]
		var what: String = "ellipse (%s, %s, %s, %s)" % [c[0], c[1], c[2], c[3]]
		check_eq(not pts.is_empty(), c[4], what + ": built")
		check_eq(pts.size(), want.size(), what + ": points")
		if pts.size() != want.size():
			continue
		for k: int in pts.size():
			check_near(pts[k], float(want[k]), "%s: point %d" % [what, k])

## An ellipse in a path: a closed shape after a stroke's move, as PIXI's; zero radii keep a shape with no point.
func test_ellipse_graphics_records_the_ellipse_as_pixi_does() -> void:
	var g: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()
	g.ellipse(10, 20, 3, 2).stroke(1, 0xffffff, 0.5)
	g.ellipse(-4, 5, 0, 2).stroke(2, 0x123456)
	g.move_to(1, 1).line_to(5, 5).ellipse(0, 0, 1, 1).fill(0xff0000)
	check_eq(g.instructions.size(), 3, "three instructions")
	var first: SvGraphics.PolyShape = g.instructions[0].shapes[0]
	check(first.closed, "closed")
	check_eq(first.points, RingLayer.EllipseGraphics.ellipse_points(10, 20, 3, 2), "its points")
	var empty: SvGraphics.PolyShape = g.instructions[1].shapes[0]
	check_eq(empty.points.size(), 0, "a zero radius: a shape with no point")
	# The polyline in progress is ended by the ellipse (two shapes: the line, then the ellipse).
	check_eq(g.instructions[2].shapes.size(), 2, "the line, then the ellipse")
	check(not (g.instructions[2].shapes[0] as SvGraphics.PolyShape).closed, "the line stays open")
	g.free()

# --- Particles ---------------------------------------------------------------------------------------------------------

func _particles_state(p: Particles) -> Array:
	var rows: Array = []
	for q: Particles.Particle in p._live:
		rows.append([q.x, q.y, q.vx, q.vy, q.gravity, q.drag, q.life, q.max_life, q.fade, q.spin,
			q.sprite.position.x, q.sprite.position.y, q.sprite.modulate.a, q.sprite.visible, _tint_of(q.sprite),
			_tex_key(q.sprite, PARTICLE_KEYS), q.x, q.y + p.ground.drop_at(q.x, q.y)])
	var order: Array = []
	for c: Node in p.get_children():
		var idx: int = -1
		for i: int in p._live.size():
			if p._live[i].sprite == c:
				idx = i
				break
		order.append(idx)
	return [SvRandom.draws, p.get_child_count(), p._pool.size(), order, rows]

func _particles_same(got: Array, want: Array, what: String) -> bool:
	if not _same_list([got[0], got[1], got[2]], [want[0], want[1], want[2]], what + ": draws, children, pooled"):
		return false
	if not _same_list(got[3], want[3], what + ": the children's order"):
		return false
	return _rows(got[4], want[4], PARTICLE_KINDS, PARTICLE_FIELDS, what, PARTICLE_RAW)

## Particles' bursts (the five draws a particle, in place), their steps, the pool and clear().
func test_particles_replay_the_ts_bursts() -> void:
	var cases: Array = Fixtures.load("effects/particles")
	check_eq(cases.size(), 5, "the cases")
	for c: Dictionary in cases:
		SvRandom.seed(c["seed"])
		var p: Particles = Particles.new()
		p.ground = _ground(c["ground"])
		var ops: Array = c["ops"]
		var states: Array = c["states"]
		for k: int in ops.size():
			var op: Array = ops[k]
			match str(op[0]):
				"burst":
					p.burst(op[1], op[2], op[3])
				"update":
					p.update(op[1])
				"clear":
					p.clear()
			if not _particles_same(_particles_state(p), states[k], "%s, op %d (%s)" % [c["name"], k, op[0]]):
				break
		p.free()
	if not flips.is_empty():
		print("  flips accepted: ", flips)

## The pooled sprites and the anchor: a sprite reused keeps no other offset than its new texture's half.
func test_particles_anchor_their_sprites_at_the_middle() -> void:
	SvRandom.seed(9)
	var p: Particles = Particles.new()
	p.burst(0, 0, {"count": 2, "textures": ["coin", "pixel"], "colors": [0xffffff], "speed": [1, 1], "life": [0.1, 0.1]})
	for q: Particles.Particle in p._live:
		var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(_tex_key(q.sprite, PARTICLE_KEYS)))
		check_eq(q.sprite.offset, Vector2(-0.5 * tex.width(), -0.5 * tex.height()), "anchor 0.5")
		check(not q.sprite.centered, "not centered")
	check_eq(SvRandom.draws, 10, "five draws a particle")
	p.free()

# --- Popups ------------------------------------------------------------------------------------------------------------

static func _what(q: Popups.PopupEntry) -> String:
	if q.text != null:
		var out: String = ""
		for s: Dictionary in q.text.content:
			out += str(s["text"])
		return out
	return _tex_key(q.obj as Sprite2D, ICON_KEYS)

func _popups_state(p: Popups) -> Array:
	var rows: Array = []
	for q: Popups.PopupEntry in p._live:
		var sz: Popups.Size = q.size()
		rows.append([_what(q), q.x, q.y, q.vy, q.life, q.max_life, q.scale, q.pop, q.keep, q.sx, q.sy, q.gy, q.tag,
			q.obj.position.x, q.obj.position.y, q.obj_scale, q.obj.visible, q.obj.modulate.a, q.width(), q.height(),
			sz.w, sz.h])
		check_eq(q.obj.scale, Vector2(q.obj_scale, q.obj_scale), "the node's scale is the one kept")
	var order: Array = []
	for c: Node in p.get_children():
		var idx: int = -1
		for i: int in p._live.size():
			if p._live[i].obj == c:
				idx = i
				break
		order.append(idx)
	var placed: Array = []
	for r: Depth.Rect in p._placed:
		placed.append([r.x, r.y, r.w, r.h])
	var pools: Array = []
	for key: String in p._text_pool:
		pools.append([key, p._text_pool[key].size()])
	return [p.get_child_count(), order, rows, placed, pools]

func _popups_same(got: Array, want: Array, what: String) -> bool:
	if not _same_list([got[0]], [want[0]], what + ": children"):
		return false
	if not _same_list(got[1], want[1], what + ": the children's order"):
		return false
	if not _rows(got[2], want[2], POPUP_KINDS, POPUP_FIELDS, what):
		return false
	if not _rows(got[3], want[3], "cccc", ["x", "y", "w", "h"] as Array[String], what + ": placed"):
		return false
	var gp: Array = got[4]
	var wp: Array = want[4]
	var same: bool = gp.size() == wp.size()
	for k: int in mini(gp.size(), wp.size()):
		same = same and gp[k][0] == wp[k][0] and float(gp[k][1]) == float(wp[k][1])
	if not same:
		check_eq(gp, wp, what + ": the text pools")
	return same

## A TS PixelTextStyle (camelCase keys) as PixelText's Dictionary (snake_case keys).
static func _style(ts: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in ts:
		out[k.to_snake_case()] = ts[k]
	return out

static func _rect(v: Variant) -> Depth.Rect:
	var a: Array = v
	return Depth.Rect.new(a[0], a[1], a[2], a[3])

static func _popups_op(a: Popups, b: Popups, op: Array) -> void:
	var p: Popups = a if op[1] == "a" else b
	match str(op[0]):
		"icon":
			p.icon(op[2], op[3], op[4], op[5], op[6], op[7], "" if op[8] == null else str(op[8]),
				NAN if op[9] == null else float(op[9]), op[10])
		"text":
			p.text(op[2], op[3], op[4], _style(op[5]), op[6], op[7], op[8], NAN if op[9] == null else float(op[9]))
		"update":
			p.update(op[2])
		"keepIn":
			p.keep_in = null if op[2] == null else _rect(op[2])
		"keepClear":
			if op[2] == null:
				p.keep_clear = null
			else:
				var list: Array[Depth.Rect] = []
				for r: Variant in op[2]:
					list.append(_rect(r))
				p.keep_clear = list
		"clear":
			p.clear()

## Popups' icons (tags, the pop-in), texts (pooled: four a key), upright and sideways keeping, keep_clear_of.
func test_popups_replay_the_ts_sequences() -> void:
	var cases: Array = Fixtures.load("effects/popups")
	check_eq(cases.size(), 4, "the cases")
	for c: Dictionary in cases:
		var a: Popups = Popups.new()
		var b: Popups = Popups.new()
		b.keep_clear_of = a
		a.ground = _ground(c["ground"])
		b.ground = _ground(c["ground"])
		var ops: Array = c["ops"]
		var states: Array = c["states"]
		for k: int in ops.size():
			var op: Array = ops[k]
			_popups_op(a, b, op)
			var what: String = "%s, op %d (%s %s)" % [c["name"], k, op[0], op[1]]
			var want: Array = states[k]
			if not _popups_same(_popups_state(a), want[0], what + ", a") \
					or not _popups_same(_popups_state(b), want[1], what + ", b"):
				break
		a.free()
		b.free()

## A text's pool key is the TS template's text (undefined, null, numbers as JS writes them).
func test_popups_pool_keys_are_the_ts_template_text() -> void:
	var p: Popups = Popups.new()
	p.text("A", 0, 0, {"color": "#fff", "glow": "self", "glow_alpha": 0.3}, 0.01)
	p.text("B", 0, 0, {"color": "#fff", "scale": 2, "outline": null}, 0.01)
	p.text("C", 0, 0, {}, 0.01)
	# Released last first (the update walks the live list backwards): the Map's keys come in that order.
	p.update(0.02)
	check_eq(p._text_pool.keys(), ["C|undefined|1|undefined|", "B|#fff|2|null|", "A|#fff|1|undefined|0.3"], "keys")
	p.free()

# --- RingLayer ---------------------------------------------------------------------------------------------------------

func test_ring_layer_replays_the_ts_rings() -> void:
	var cases: Array = Fixtures.load("effects/rings")
	check_eq(cases.size(), 2, "the cases")
	for c: Dictionary in cases:
		var layer: RingLayer = RingLayer.new()
		var ops: Array = c["ops"]
		var states: Array = c["states"]
		for k: int in ops.size():
			var op: Array = ops[k]
			if op[0] == "add":
				layer.add(RingLayer.Ring.new(op[1], op[2], op[3], op[4], op[5], op[6]))
			else:
				layer.update(op[1])
			var what: String = "%s, op %d" % [c["name"], k]
			var ts: Array = []
			for r: RingLayer.Ring in layer._rings:
				ts.append(r.t)
			var want: Array = states[k]
			var same: bool = ts.size() == (want[0] as Array).size()
			for i: int in mini(ts.size(), (want[0] as Array).size()):
				same = same and JsNumber.raw(ts[i]) == JsNumber.raw(float(want[0][i]))
			if not same:
				check_eq(ts, want[0], what + ": the rings' clocks")
				break
			if not _gfx(layer._ring_g, want[1], what):
				break
		layer.free()

# --- BarkWaves ---------------------------------------------------------------------------------------------------------

static func _wave_variant(s: Sprite2D) -> int:
	for v: int in 8:
		if Textures.textures.get_tex(Manifest.sprite_name("wave", v)).texture == s.texture:
			return v
	return -1

func test_bark_waves_replay_the_ts_waves() -> void:
	var cases: Array = Fixtures.load("effects/waves")
	check_eq(cases.size(), 9, "the cases")
	for c: Dictionary in cases:
		var w: BarkWaves = BarkWaves.new()
		w.ground = _ground(c["ground"])
		var ops: Array = c["ops"]
		var states: Array = c["states"]
		for k: int in ops.size():
			var op: Array = ops[k]
			if op[0] == "spawn":
				w.spawn(op[1], SvProjection.Vec2.new(op[2], op[3]), SvProjection.Vec2.new(op[4], op[5]))
			else:
				w.update(op[1])
			var rows: Array = []
			for v: BarkWaves.Wave in w._waves:
				rows.append([v.t, v.life, v.ox, v.oy, v.dx, v.dy, v.sprite.visible, v.sprite.position.x,
					v.sprite.position.y, v.sprite.scale.x, v.sprite.modulate.a, _tint_of(v.sprite), _wave_variant(v.sprite)])
			var want: Array = states[k]
			var what: String = "%s, op %d" % [c["name"], k]
			if not _same_list([w.get_child_count()], [want[0]], what + ": children") \
					or not _rows(rows, want[1], WAVE_KINDS, WAVE_FIELDS, what):
				break
		w.free()

# --- DigestionBubble ---------------------------------------------------------------------------------------------------

func test_digestion_bubble_replays_the_ts_bubble() -> void:
	var cases: Array = Fixtures.load("effects/bubble")
	check_eq(cases.size(), 2, "the cases")
	var player: Zampano = Zampano.new(0, 0)
	for c: Dictionary in cases:
		var b: DigestionBubble = DigestionBubble.new()
		b.ground = _ground(c["ground"])
		var steps: Array = c["steps"]
		var states: Array = c["states"]
		for k: int in steps.size():
			var s: Array = steps[k]
			player.gx = s[1]
			player.gy = s[2]
			b.update(s[0], player, s[3])
			var got: Array = [b._bubble.visible, b._bubble.position.x, b._bubble.position.y, b._bubble.scale.x]
			# The raw y (|sin| went through the platform's sin): a flip within the tolerance is listed.
			var f: SvProjection.Vec2 = SvProjection.grid_to_screen(s[1], s[2])
			var raw_y: float = f.y + b.ground.drop_at(f.x, f.y) - 34 - absf(JsMath.sin(float(s[3]) * 6)) * 2
			var want: Array = states[k]
			var row: Array = [got[0], got[1], got[2], got[3], raw_y]
			var want_row: Array = [want[0], want[1], want[2], want[3], raw_y]
			if not _row(row, want_row, "errfe", ["visible", "x", "y", "scale", "raw y"] as Array[String],
					"%s, step %d" % [c["name"], k], {2: 4} as Dictionary[int, int]):
				break
		b.free()
	player.free()

# --- HideMarker --------------------------------------------------------------------------------------------------------

func test_hide_marker_replays_the_ts_rings() -> void:
	var cases: Array = Fixtures.load("effects/hide")
	check_eq(cases.size(), 2, "the cases")
	for c: Dictionary in cases:
		var m: HideMarker = HideMarker.new()
		m.ground = _ground(c["ground"])
		var steps: Array = c["steps"]
		var states: Array = c["states"]
		for k: int in steps.size():
			var s: Array = steps[k]
			var spot: SvProjection.Vec2 = null if s[1] == null else SvProjection.Vec2.new(s[1][0], s[1][1])
			m.update(s[0], spot, s[2])
			var want: Array = states[k]
			var what: String = "%s, step %d" % [c["name"], k]
			var pulses: Array = []
			for p: HideMarker.Pulse in m._pulses:
				pulses.append([p.x, p.y, p.t])
			if not _row([m._timer], [want[0]], "e", ["timer"] as Array[String], what) \
					or not _rows(pulses, want[1], "eee", ["x", "y", "t"] as Array[String], what + ": pulses") \
					or not _gfx(m._g, want[2], what):
				break
		m.free()

# --- MagnetRings -------------------------------------------------------------------------------------------------------

func test_magnet_rings_replay_the_ts_rings() -> void:
	var cases: Array = Fixtures.load("effects/magnet")
	check_eq(cases.size(), 3, "the cases")
	for c: Dictionary in cases:
		var rings: MagnetRings = MagnetRings.new()
		var balls: Array[Critters.Ball] = []
		for bv: Array in c["balls"]:
			var b: Critters.Ball = Critters.Ball.new(bv[0], bv[1])
			b.age = bv[2]
			balls.append(b)
		var player: Zampano = Zampano.new(c["player"][0], c["player"][1])
		var times: Array = c["times"]
		var gfx: Array = c["gfx"]
		for k: int in times.size():
			rings.paint(balls, player, times[k])
			if not _gfx(rings._magnet_g, gfx[k], "%s, time %s" % [c["name"], times[k]]):
				break
		for b: Critters.Ball in balls:
			b.free()
		player.free()
		rings.free()

# --- ExitMarker --------------------------------------------------------------------------------------------------------

func test_exit_marker_replays_the_ts_marker() -> void:
	var cases: Array = Fixtures.load("effects/exit")
	check_eq(cases.size(), 2, "the cases")
	for c: Dictionary in cases:
		var host: FakeHost = FakeHost.new()
		host.map = GameMap.new(Level.load_level(Levels.LEVEL_1))
		host.world.curve = _ground(c["ground"])
		host.world.decal_layer.add_child(Node2D.new())
		host.world.fx_layer.add_child(Node2D.new())
		host.world.fx_layer.add_child(Node2D.new())
		var marker: ExitMarker = ExitMarker.new(host)
		var name: String = c["name"]
		var ring: Array = c["ring"]
		_row([marker.ring._ring.position.x, marker.ring._ring.position.y, marker.ring.get_index(),
			marker.label.get_index()], ring, "eeee", ["x", "y", "decal index", "fx index"] as Array[String],
			name + ": the ring")
		check(marker.ring._ring.texture == Textures.textures.get_tex("exitRing_0").texture, name + ": the ring's texture")
		check(marker.ring.get_parent() == host.world.decal_layer, name + ": the ring in the decal layer")
		check(marker.label.get_parent() == host.world.fx_layer, name + ": the label in the fx layer")
		var landmark: Array = c["landmark"]
		check_eq(marker.landmark.size(), 2, name + ": two pieces")
		for k: int in mini(2, marker.landmark.size()):
			var p: PropEntity = marker.landmark[k]
			var w: Array = landmark[k]
			var v: int = int(w[0])
			check(p.sprite.texture == Textures.textures.get_tex(Manifest.sprite_name("exitLandmark", v)).texture,
				"%s: piece %d's variant %d" % [name, k, v])
			_row([v, p.gx, p.gy, p.depth_bias, p.fadeable, p.pos_x, p.pos_y, host.added.find(p)], w, "eeeeeeee",
				["variant", "gx", "gy", "depthBias", "fadeable", "x", "y", "added"] as Array[String],
				"%s: piece %d" % [name, k])
		var text: PixelText = marker.label._text
		var content: String = ""
		for s: Dictionary in text.content:
			content += str(s["text"])
		_row([content, text.style["color"], text.style["outline"], text.style["glow"], text.pivot_x, text.pivot_y],
			c["label"], "eeeeee", ["text", "color", "outline", "glow", "pivot x", "pivot y"] as Array[String],
			name + ": the label")
		var frames: Array = c["frames"]
		for fr: Array in frames:
			var t: float = fr[0]
			marker.render(t)
			var lp: SvProjection.Vec2 = SvProjection.grid_to_screen(host.map.exit.x, host.map.exit.y)
			var raw_y: float = lp.y + host.world.curve.drop_at(lp.x, lp.y) - 44 + JsMath.sin(t * 3) * 2
			if not _row([marker.ring._ring.modulate.a, text.position.x, text.position.y, raw_y],
					[fr[1], fr[2], fr[3], raw_y], "cerc", ["ring alpha", "label x", "label y", "raw y"] as Array[String],
					"%s, time %s" % [name, t], {2: 3} as Dictionary[int, int]):
				break
		for e: Entity in host.added:
			e.free()
		host.world.decal_layer.free()
		host.world.fx_layer.free()

# --- forageFx ----------------------------------------------------------------------------------------------------------

func test_forage_fx_replays_the_ts_treats_and_poops() -> void:
	var cases: Array = Fixtures.load("effects/forage")
	check_eq(cases.size(), 2, "the cases")
	for c: Dictionary in cases:
		SvRandom.seed(c["seed"])
		var popups: Popups = Popups.new()
		var particles: Particles = Particles.new()
		var ops: Array = c["ops"]
		var states: Array = c["states"]
		for k: int in ops.size():
			var op: Array = ops[k]
			match str(op[0]):
				"treat":
					ForageFx.treat_fx(popups, particles, op[1], op[2])
				"poop":
					ForageFx.poop_fx(popups, particles, op[1], op[2], op[3])
				"update":
					particles.update(op[1])
					popups.update(op[1])
			var want: Array = states[k]
			var what: String = "%s, op %d (%s)" % [c["name"], k, op[0]]
			if not _same_list([SvRandom.draws], [want[0]], what + ": draws") \
					or not _particles_same(_particles_state(particles), want[1], what + ", particles") \
					or not _popups_same(_popups_state(popups), want[2], what + ", popups"):
				break
		popups.free()
		particles.free()
