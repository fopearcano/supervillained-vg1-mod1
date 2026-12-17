extends TestCase
## Godot-only (no TS test covers the boards: tests/actionGames.test.ts and actionGamesInput.test.ts mock them): the
## action games' boards (BoatView, godot/src/ui/minigames/boat_view.gd; LaddersView, ladders_view.gd; TugView,
## tug_view.gd) against the TS from the fixtures action_view/* (scripts/godot/dump/action_view.dump.ts, made in the
## harness's Chromium on the booted game: its pixel font, the cast's sheets and the painted backdrops):
## - `action_view/boat/*`: the boat with Watson in the bow (through every view of layout.dump.ts's SIZES, odd and
##   negative ones, then a crossing scripted upright and sideways: strokes, the oar's swing, splashes, a swamp bailed
##   out, alongside, the clamps past 0 and 1), alone (drawn before its skiff's art lands, then loaded), and as another
##   dog with a mate whose sheet has no `sit` (he stands);
## - `action_view/ladders/*`: the climb (every view; rungs climbed, ladders changed, stones warning on the parapet,
##   falling under the band and in view, a hit and its slide), a short wall (the parapet, the top), the wall drawn while
##   the masonry has not loaded, then loaded;
## - `action_view/tug/*`: the breach (Confusione) and the golden horn (the prince, masked by the seat, the skiff), each
##   through every view and scripted pulls, before their art lands, and where the layer cannot be read back (drawn at
##   ART_SCALE from the art itself); the reduced layer's and run's pixels (FNV-1a of their RGBA, exact: the TS reduces
##   with Resample's double arithmetic from the PNG's opaque pixels).
## Each run's whole drawing after every op, node by node (every PixelText's content, colour, scale, wrap width, line
## gap, align, shadow, place, pivot, size, alpha and visibility; every Graphics' fills and strokes, shape by shape;
## every sprite's texture, place, scale, rotation, alpha, visibility and anchor; the masonry's tiling; every container's
## place, scale, rotation, alpha, visibility and children). A node's position, scale, rotation and alpha are float32 in
## Godot: compared with the TS double rounded to float32, by value; an anchor (worked out here from the sprite's offset
## and texture) by value; every other number by its bits.
## The TS's art lands after its constructor (tryLoadTexture is asynchronous); the port loads at once in `_load_art()`,
## which a test subclass holds back (`land()` runs it) to stand for the TS's frames before the load lands.

## The boat with its art held back until `land()`.
class BoatLate extends BoatView:
	func _init(skin: String, mate_key: Variant = null) -> void:
		super(skin, mate_key)

	func _load_art() -> void:
		pass

	func land() -> void:
		super._load_art()


class LaddersLate extends LaddersView:
	func _init(skin: String) -> void:
		super(skin)

	func _load_art() -> void:
		pass

	func land() -> void:
		super._load_art()


class TugLate extends TugView:
	func _init(skin: String, labels: Dictionary, friend_key: String) -> void:
		super(skin, labels, friend_key)

	func _load_art() -> void:
		pass

	func land() -> void:
		super._load_art()


## The tug whose layer cannot be read back (the TS's readPixels giving null: no 2D context).
class TugNoRead extends TugView:
	func _init(skin: String, labels: Dictionary, friend_key: String) -> void:
		super(skin, labels, friend_key)

	func _reduce(_art: Textures.Tex, _run: Dictionary) -> bool:
		return false


## The registry reversed: each registered texture's first name, by what a sprite shows.
var _names: Dictionary = {}


func _registry_names() -> void:
	_names = {}
	for name: String in Textures.textures.map:
		var t: Texture2D = Textures.textures.map[name].texture
		if not _names.has(t):
			_names[t] = name

# --- The drawing, as the dump writes it -------------------------------------------------------------------------------

static func _label(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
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


func _tex_name(t: Texture2D, view: Node) -> String:
	if t == null:
		return "EMPTY"
	if t == Textures.white().texture:
		return "WHITE"
	if _names.has(t):
		return _names[t]
	if view is TugView:
		var reduced: Array[Textures.Tex] = (view as TugView)._reduced
		if reduced.size() > 0 and reduced[0].texture == t:
			return "reduced:layer"
		if reduced.size() > 1 and reduced[1].texture == t:
			return "reduced:piece"
	if t.resource_path.begins_with("res://art/minigame-art/"):
		return "art:" + t.resource_path.trim_prefix("res://art/")
	if t is AtlasTexture and (t as AtlasTexture).atlas != null \
			and (t as AtlasTexture).atlas.resource_path.begins_with("res://art/minigame-art/"):
		var a: AtlasTexture = t
		return "frame:%s:%d,%d,%d,%d" % [a.atlas.resource_path.trim_prefix("res://art/"), int(a.region.position.x),
			int(a.region.position.y), int(a.region.size.x), int(a.region.size.y)]
	return "?"


## A node's children in the TS's order: the tug rowing the prince holds the friend inside the seat (his mask), in the
## friend's place; the TS holds the friend there and the seat last.
static func _ts_children(n: Node) -> Array[Node]:
	var out: Array[Node] = []
	for k: Node in n.get_children():
		out.append(k)
	if n is TugView:
		var seat: SvGraphics = (n as TugView)._seat
		var at: int = out.find(seat)
		if at >= 0:
			out[at] = (n as TugView)._friend
			out.append(seat)
	return out


## The dump's `flat`: the display tree under `n` (itself first), depth first, a record a node.
func _flat(n: Node, view: Node, out: Array) -> Array:
	if n is PixelText:
		var t: PixelText = n
		out.append(["t", _label(t), t.style["color"], t.style["scale"], t.style["max_width"], t.style["line_gap"],
			t.style["align"], t.style["shadow"], t.position.x, t.position.y, t.pivot_x, t.pivot_y, t.text_width,
			t.text_height, t.modulate.a, t.visible])
		return out
	if n is SvGraphics:
		var g: SvGraphics = n
		out.append(["g", g.position.x, g.position.y, g.modulate.a, g.visible, _instrs(g)])
		return out
	if n is LaddersView.Masonry:
		var m: LaddersView.Masonry = n
		out.append(["m", _tex_name(m.tex.texture if m.tex != null else null, view), m.position.x, m.position.y, m.area_w,
			m.area_h, m.tile_x, m.tile_y, m.modulate.a, m.visible])
		return out
	if n is Sprite2D:
		var s: Sprite2D = n
		var tw: float = float(s.texture.get_width()) if s.texture != null else 0.0
		var th: float = float(s.texture.get_height()) if s.texture != null else 0.0
		# The anchor as drawn: a centered Sprite2D draws its texture's middle at its place, plus its offset.
		var cx: float = 0.5 * tw if s.centered else 0.0
		var cy: float = 0.5 * th if s.centered else 0.0
		out.append(["s", _tex_name(s.texture, view), s.position.x, s.position.y, s.scale.x, s.scale.y, s.rotation,
			s.modulate.a, s.visible, (cx - s.offset.x) / tw if tw > 0.0 else 0.0, (cy - s.offset.y) / th if th > 0.0 else 0.0])
		return out
	var c: Node2D = n
	var kids: Array[Node] = _ts_children(c)
	out.append(["c", c.position.x, c.position.y, c.scale.x, c.scale.y, c.rotation, c.modulate.a, c.visible, kids.size()])
	for k: Node in kids:
		_flat(k, view, out)
	return out


## What each field of a record is: "n" a node's float32 value (against the TS double rounded to float32, by value), "v"
## a double by value (-0 is 0), "e" exact (numbers by their bits, any NaN for any NaN; instructions, texts, flags).
const KINDS: Dictionary = {
	"t": ["e", "e", "e", "e", "e", "e", "e", "e", "n", "n", "e", "e", "e", "e", "n", "e"],
	"g": ["e", "n", "n", "n", "e", "e"],
	"m": ["e", "e", "n", "n", "e", "e", "e", "e", "n", "e"],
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

# --- The runs ---------------------------------------------------------------------------------------------------------

func _make(f: Dictionary) -> Node2D:
	var args: Array = f["args"]
	var late: bool = f["late"]
	match str(f["board"]):
		"boat":
			return BoatLate.new(str(args[0]), args[1]) if late else BoatView.new(str(args[0]), args[1])
		"ladders":
			return LaddersLate.new(str(args[0])) if late else LaddersView.new(str(args[0]))
	var labels: Dictionary = args[1]
	if f.get("noread", false) == true:
		return TugNoRead.new(str(args[0]), labels, str(args[2]))
	return TugLate.new(str(args[0]), labels, str(args[2])) if late else TugView.new(str(args[0]), labels, str(args[2]))


func _paint(view: Node2D, f: Dictionary, op: Array) -> void:
	var w: float = op[1]
	var h: float = op[2]
	match str(f["board"]):
		"boat":
			(view as BoatView).paint(BoatView.BoatFrame.new(w, h, op[3], op[4], op[5], op[6], op[7], op[8], op[9]))
		"ladders":
			var layout: Sideways.LaddersLayout = Sideways.ladders_sideways(w, h) if op[3] == null \
				else Sideways.ladders_upright(w, h, float(op[3]))
			var stones: Array[Ladders.Stone] = []
			for s: Array in op[10]:
				stones.append(Ladders.Stone.new(s[0], s[1], s[2]))
			(view as LaddersView).paint(LaddersView.LaddersFrame.new(w, h, layout, (f["walls"] as Array)[int(op[4])],
				op[5], op[6], op[7], op[8], op[9], stones, op[11], op[12]))
		"tug":
			var tug: TugView = view
			# The pieces of the run a new layout drops are queued (the TS's destroy()): freed here, the runner never
			# flushes the queue.
			var old: Array[Node] = tug._fill.get_children()
			tug.paint(w, h, op[3], op[4], op[5], op[6])
			_free_queued(old)


static func _free_queued(nodes: Array[Node]) -> void:
	for n: Node in nodes:
		if is_instance_valid(n) and n.is_queued_for_deletion() and n.get_parent() == null:
			n.free()


## One fixture's run: the view made, its tree, then each op and the tree after it, against the TS's. Returns the
## number of ops compared.
func _run(fixture: String) -> int:
	var f: Dictionary = Fixtures.load("action_view/" + fixture)
	var view: Node2D = _make(f)
	_registry_names()
	var want: Array = (f["start"] as Array).duplicate(true)
	check_eq(_tree_diff(_flat(view, view, []), want, fixture + ": made"), "")
	var ops: Array = f["ops"]
	var outs: Array = f["out"]
	var bad: int = 0
	for k: int in ops.size():
		var op: Array = ops[k]
		if op[0] == "load":
			view.call("land")
		else:
			_paint(view, f, op)
		_apply(want, outs[k])
		var d: String = _tree_diff(_flat(view, view, []), want, "%s: op %d %s" % [fixture, k, str(op).left(120)])
		if d != "":
			check(false, d)
			bad += 1
			if bad > 3:
				break
	view.free()
	return ops.size()


func test_the_boat_drawn_as_the_ts_draws_it() -> void:
	var ops: int = 0
	for name: String in ["mate", "alone", "as"]:
		ops += _run("boat/" + name)
	check(ops >= 180, "only %d ops" % ops)


func test_the_ladders_drawn_as_the_ts_draws_them() -> void:
	var ops: int = 0
	for name: String in ["climb", "top", "late"]:
		ops += _run("ladders/" + name)
	check(ops >= 160, "only %d ops" % ops)


func test_the_tug_drawn_as_the_ts_draws_it() -> void:
	var ops: int = 0
	for name: String in ["breach", "horn", "breach_late", "horn_late", "breach_noread", "horn_noread"]:
		ops += _run("tug/" + name)
	check(ops >= 200, "only %d ops" % ops)


static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xffffffff
	return h


func test_the_tug_reduces_its_layers_as_the_ts() -> void:
	for name: String in ["breach", "horn", "breach_noread", "horn_noread"]:
		var f: Dictionary = Fixtures.load("action_view/tug/" + name)
		var view: TugView = _make(f) as TugView
		var want: Dictionary = f["pixels"]
		var red: Array[Textures.Tex] = view._reduced
		if want["layer"] == null:
			check(red.is_empty(), name + ": not reduced")
			check_eq(view._art_scale, 0.5, name + ": drawn at ART_SCALE")
		else:
			check_eq(red.size(), 2, name + ": the layer and its run")
			for k: int in mini(red.size(), 2):
				var w: Array = want["layer" if k == 0 else "piece"]
				var img: Image = red[k].region.image()
				var got: Array = [float(img.get_width()), float(img.get_height()), float(fnv1a(img.get_data()))]
				check_eq(got, [float(w[0]), float(w[1]), float(w[2])], "%s: %s" % [name, "layer" if k == 0 else "piece"])
			check_eq(view._art_scale, 1.0, name + ": drawn 1:1")
		view.free()


func test_the_seat_masks_the_prince_and_goes_with_the_view() -> void:
	var labels: Dictionary = {"touch": "ROW! (TAP)", "keys": "ROW! (SPACE)"}
	var horn: TugView = TugView.new("zampanoKnight", labels, "prince")
	# The seat in the friend's place (after Zampanò, before the caption), drawn only as his mask, the friend inside it.
	check(horn._seat.get_parent() == horn, "the seat is the prince's view's")
	check_eq(horn._seat.get_index(), horn._hero.get_index() + 1, "the seat in the friend's place")
	check_eq(horn._caption.get_index(), horn._seat.get_index() + 1, "the caption after it")
	check_eq(horn._seat.clip_children, CanvasItem.CLIP_CHILDREN_ONLY, "a mask, never drawn itself")
	check(horn._friend.get_parent() == horn._seat, "the friend inside his mask")
	check_eq(horn._friend.scale, Vector2(0.55, 0.55), "the prince at 0.55")
	horn.paint(216, 400, 0.5, 1.0, 0.1, true)
	check_eq(_instrs(horn._seat), [[float(0xffffff), 0.0, 0.0, 216.0, 213.0]], "the mask over the seat's line")
	horn.free()
	var breach: TugView = TugView.new("zampanoKnight", {"touch": "A", "keys": "B"}, "confusioneKnight")
	var seat: SvGraphics = breach._seat
	var seat_id: int = seat.get_instance_id()
	check(seat.get_parent() == null, "no seat for Confusione")
	check(breach._friend.get_parent() == breach, "Confusione unmasked")
	breach.paint(430, 200, 0.2, 0.5, 0.0, false)
	var old: Array[Node] = breach._fill.get_children()
	check(old.size() > 0, "the run laid out")
	breach.paint(216, 400, 0.2, 0.5, 0.0, false)
	check(old.all(func(n: Node) -> bool: return n.get_parent() == null and n.is_queued_for_deletion()), "the old run dropped")
	_free_queued(old)
	check(breach._fill.get_child_count() > 0, "the run laid out again")
	breach.free()
	seat = null
	check(not is_instance_id_valid(seat_id), "the unused seat goes with the view")


func test_the_boards_name_what_the_ts_names() -> void:
	# A few texts read as text (the fixtures hold them all).
	var texts: Dictionary = {}
	for name: String in ["boat/mate", "boat/alone", "ladders/climb", "ladders/top", "tug/breach", "tug/horn"]:
		var f: Dictionary = Fixtures.load("action_view/" + name)
		var seen: Dictionary = {}
		var tree: Array = (f["start"] as Array).duplicate(true)
		for change: Array in f["out"]:
			_apply(tree, change)
			for r: Variant in tree:
				if r is Array and (r as Array)[0] == "t" and (r as Array)[15] == true:
					seen[(r as Array)[1]] = true
		texts[name] = seen
	check((texts["boat/mate"] as Dictionary).has("TAP SLOWLY TO ROW"), "the boat's touch caption")
	check((texts["boat/mate"] as Dictionary).has("SPACE, SLOWLY: ONE STROKE AT A TIME"), "the boat's keys, sideways")
	check((texts["boat/mate"] as Dictionary).has("BAILING OUT..."), "bailing")
	check((texts["boat/mate"] as Dictionary).has("ALMOST ALONGSIDE..."), "almost there")
	check((texts["boat/mate"] as Dictionary).has("WATER IN THE BOAT"), "a bar's name")
	check((texts["ladders/climb"] as Dictionary).has("< LADDER"), "a side zone")
	check((texts["ladders/climb"] as Dictionary).has("UP: CLIMB 41/99"), "the climb zone for the keys")
	check((texts["ladders/top"] as Dictionary).has("CLIMB 16/16"), "the top")
	check((texts["tug/breach"] as Dictionary).has("SPACE! HOLD HIM BACK!"), "the breach's keys")
	check((texts["tug/horn"] as Dictionary).has("ROW! (TAP)"), "the golden horn's touch")
