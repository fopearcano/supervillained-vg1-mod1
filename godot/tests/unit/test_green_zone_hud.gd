## Godot-only (no TS twin): the Green Zone HUD (godot/src/ui/hud/green_zone_hud_layout.gd, radar.gd, hunger_bar.gd,
## attack_banner.gd, green_zone_hud.gd) and the shout (godot/src/ui/effects/shout.gd) against the TS's, fixtures of area
## `hud` (scripts/godot/dump/hud.dump.ts, computed in the harness's Chromium with src/ui/hud/ and src/ui/effects/shout.ts
## on the booted game: real PIXI, its pixel font):
## - `consts`: the layout module's constants and RADAR_R;
## - `layouts`, `level`, `title`: every layout function over a grid of views upright and sideways, both hands, the radar's
##   radius and 0 (exact: + - * /, Math.round, Math.floor, Math.min, Math.max);
## - `banner`: two scripted AttackBanner runs (layouts upright and sideways, attacks started and ended, tips queued,
##   hints, stepped) with Math.random seeded: every line's text, visibility, place and size and the title boxes after
##   every call, and the draw after the run (the jitter's draws counted);
## - `shout`: scripted Shout runs (shown, stepped, laid out mid-shout, words of every length): visibility, the word's
##   scale, the group's place, scale and alpha (the jitter's Math.sin within the tolerance, a rounding on a .5 boundary
##   listed: none);
## - `hunger`: scripted HungerBar runs (fractions around the low warning, out of range, NaN, widths, clocks): the bar's
##   place and its Graphics' contents after every call;
## - `hud`: a scripted Hud run (layouts upright and sideways, the hand changed mid-walk, MENU enabled and pressed, a walk's
##   numbers changing, radar dots of every kind, the exit coming into range): every text's spans, visibility and place,
##   the stars (place, visibility, texture), the face, MENU's alpha, the Input's menu button, and the Graphics' contents
##   (boxes, MENU, the hunger bar, the radar: its sweep line's points within the tolerance) after every call.
## Node values are float32: a node's place, scale and alpha are compared with the fixture's double through JsMath.fround.
extends TestCase

const K := Config.AMBUSH.VOICE_INSET

## Nodes a test made (freed at its end: nodes outside the tree are not freed by reference counting).
var _made: Array[Node] = []

func _init() -> void:
	# The textures the HUD shows (the stars, the dog's face), built as the game builds them.
	if not Textures.textures.has("star_0") or not Textures.textures.has("dogFace_0"):
		Build.build_global_textures("current")

func _free_made() -> void:
	for n: Node in _made:
		n.free()
	_made = []

func _numbers(got: Array, want: Array, what: String) -> void:
	check_eq(got.size(), want.size(), what + ": count")
	for k: int in mini(got.size(), want.size()):
		check_bits(float(got[k]), Fixtures.num(want[k]), "%s [%d]" % [what, k])

static func _rect_numbers(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]

func _rects(got: Array[Depth.Rect], want: Array, what: String) -> void:
	check_eq(got.size(), want.size(), what + ": rects")
	for k: int in mini(got.size(), want.size()):
		_numbers(_rect_numbers(got[k]), want[k], "%s rect %d" % [what, k])

## greenZoneHudLandscape's 43 numbers, in the dump's order.
static func _landscape_numbers(p: GreenZoneHudLayout.GreenZoneHudLandscape) -> Array:
	var out: Array = []
	out.append_array(_rect_numbers(p.stats))
	out.append_array([p.stars.x, p.stars.y])
	out.append_array(_rect_numbers(p.lives))
	out.append_array([p.face.x, p.face.y, p.hunger_label.x, p.hunger_label.y])
	out.append_array(_rect_numbers(p.hunger))
	out.append_array([p.menu_icon.x, p.menu_icon.y, p.menu_label.x, p.menu_label.y])
	out.append_array([p.menu_button.x, p.menu_button.y, p.menu_button.r])
	out.append_array(_rect_numbers(p.time))
	out.append_array([p.score.x, p.score.y])
	out.append_array(_rect_numbers(p.level))
	out.append_array([p.zone.x, p.zone.y, p.radar.x, p.radar.y])
	return out

# --- The layout functions -------------------------------------------------------------------------------------------

func test_consts() -> void:
	var c: Dictionary = Fixtures.load("hud/consts")
	check_bits(GreenZoneHudLayout.STAR_STEP, c["STAR_STEP"])
	check_bits(GreenZoneHudLayout.ZONE_TEXT_W, c["ZONE_TEXT_W"])
	check_bits(GreenZoneHudLayout.BAND_BOTTOM, c["BAND_BOTTOM"])
	check_bits(GreenZoneHudLayout.COVER_INSET, c["COVER_INSET"])
	check_bits(GreenZoneHudLayout.BANNER_JITTER, c["BANNER_JITTER"])
	check_bits(Radar.RADAR_R, c["RADAR_R"])
	var b: Dictionary = c["BANNER_LANDSCAPE"]
	check_eq(b.keys(), ["LINE1", "LINE2", "SMALL", "HINT", "SAVED"])
	check_bits(GreenZoneHudLayout.BANNER_LANDSCAPE.LINE1, b["LINE1"])
	check_bits(GreenZoneHudLayout.BANNER_LANDSCAPE.LINE2, b["LINE2"])
	check_bits(GreenZoneHudLayout.BANNER_LANDSCAPE.SMALL, b["SMALL"])
	check_bits(GreenZoneHudLayout.BANNER_LANDSCAPE.HINT, b["HINT"])
	check_bits(GreenZoneHudLayout.BANNER_LANDSCAPE.SAVED, b["SAVED"])

func test_fixture_layouts() -> void:
	var f: Dictionary = Fixtures.load("hud/layouts")
	var views: Array = f["views"]
	var cases: Array = f["cases"]
	check_eq(views.size(), cases.size())
	check(views.size() > 300, "the views (%d)" % views.size())
	for i: int in mini(views.size(), cases.size()):
		var w: float = views[i][0]
		var h: float = views[i][1]
		var c: Array = cases[i]
		var at: String = "%sx%s" % [w, h]
		var before: int = failures.size()
		check_bits(GreenZoneHudLayout.hunger_width(w), Fixtures.num(c[0]), at + ": hungerWidth")
		check_eq(GreenZoneHudLayout.level_on_top(w), c[1], at + ": levelOnTop")
		for hand: int in 2:
			var left: bool = hand == 1
			var want: Array = c[2][hand]
			var where: String = "%s %s hand" % [at, "left" if left else "right"]
			_numbers(_landscape_numbers(GreenZoneHudLayout.green_zone_hud_landscape(w, h, left, Radar.RADAR_R)), want[0],
				where + ": greenZoneHudLandscape")
			_rects(GreenZoneHudLayout.landscape_keep_out(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_H, left,
				Radar.RADAR_R), want[1], where + ": landscapeKeepOut")
			_rects(GreenZoneHudLayout.landscape_keep_out(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_RUN_H,
				left, Radar.RADAR_R), want[2], where + ": landscapeKeepOut (RUN)")
			_numbers(_landscape_numbers(GreenZoneHudLayout.green_zone_hud_landscape(w, h, left, 0)), want[3],
				where + ": greenZoneHudLandscape (radar 0)")
		if failures.size() > before:
			break

func test_fixture_level() -> void:
	var rows: Array = Fixtures.load("hud/level")
	check(rows.size() > 700, "the widths (%d)" % rows.size())
	for r: Array in rows:
		var w: float = Fixtures.num(r[0])
		check_bits(GreenZoneHudLayout.hunger_width(w), Fixtures.num(r[1]), "hungerWidth(%s)" % w)
		check_eq(GreenZoneHudLayout.level_on_top(w), r[2], "levelOnTop(%s)" % w)

func test_fixture_title() -> void:
	var rows: Array = Fixtures.load("hud/title")
	check(rows.size() > 700, "the cases (%d)" % rows.size())
	for r: Array in rows:
		var w: float = Fixtures.num(r[0])
		var l1: GreenZoneHudLayout.TextSize = GreenZoneHudLayout.TextSize.new(Fixtures.num(r[1][0]), Fixtures.num(r[1][1]))
		var l2: GreenZoneHudLayout.TextSize = GreenZoneHudLayout.TextSize.new(Fixtures.num(r[2][0]), Fixtures.num(r[2][1]))
		_rects(GreenZoneHudLayout.banner_title_boxes(w, l1, l2), r[3], "bannerTitleBoxes(%s)" % w)

## The banner's lines as AttackBanner measures them: the first rows of `title` used them.
func test_banner_lines_are_the_dumps() -> void:
	var rows: Array = Fixtures.load("hud/title")
	var b: AttackBanner = AttackBanner.new()
	_made.append(b)
	check_bits(b._line1.text_width, Fixtures.num(rows[0][1][0]))
	check_bits(b._line1.text_height, Fixtures.num(rows[0][1][1]))
	check_bits(b._line2.text_width, Fixtures.num(rows[0][2][0]))
	check_bits(b._line2.text_height, Fixtures.num(rows[0][2][1]))
	# Upright: no title boxes; sideways during the title only.
	b.layout(216, 400)
	b.start()
	check(b.title_boxes() == null, "upright: null")
	b.layout(430, 200)
	var boxes: Variant = b.title_boxes()
	check(boxes is Array and (boxes as Array).size() == 2, "sideways during the title: two boxes")
	b.end()
	check(b.title_boxes() == null, "ended: null")
	_free_made()

# --- AttackBanner ---------------------------------------------------------------------------------------------------

func _check_text(t: PixelText, want: Array, what: String) -> void:
	var text: String = ""
	for sp: Dictionary in t.content:
		text += str(sp["text"])
	check_eq(text, want[0], what + ": text")
	check_eq(t.visible, want[1], what + ": visible")
	check_bits(t.position.x, JsMath.fround(Fixtures.num(want[2])), what + ": x")
	check_bits(t.position.y, JsMath.fround(Fixtures.num(want[3])), what + ": y")
	check_bits(t.text_width, Fixtures.num(want[4]), what + ": textWidth")
	check_bits(t.text_height, Fixtures.num(want[5]), what + ": textHeight")

func test_fixture_banner() -> void:
	var f: Dictionary = Fixtures.load("hud/banner")
	var runs: Array = f["runs"]
	check_eq(runs.size(), 2)
	for run: Dictionary in runs:
		var ops: Array = run["ops"]
		var states: Array = run["states"]
		check_eq(ops.size(), states.size())
		SvRandom.seed(run["seed"])
		var b: AttackBanner = AttackBanner.new()
		_made.append(b)
		var compared: int = 0
		for k: int in mini(ops.size(), states.size()):
			var op: Array = ops[k]
			match str(op[0]):
				"layout":
					b.layout(op[1], op[2])
				"start":
					b.start()
				"end":
					b.end()
				"tip":
					b.tip(op[1])
				"update":
					b.update(op[1], op[2])
				_:
					check(false, "unknown op %s" % str(op))
			var want: Array = states[k]
			var at: String = "seed %s op %d %s" % [run["seed"], k, str(op)]
			var before: int = failures.size()
			check_eq(b.root.visible, want[0], at + ": visible")
			var lines: Array[PixelText] = [b._line1, b._line2, b._small, b._hint, b._saved]
			for i: int in lines.size():
				_check_text(lines[i], want[i + 1], "%s: text %d" % [at, i])
			var boxes: Variant = b.title_boxes()
			if want[6] == null:
				check(boxes == null, at + ": no title boxes")
			else:
				check(boxes is Array, at + ": title boxes")
				if boxes is Array:
					var typed: Array[Depth.Rect] = []
					typed.assign(boxes)
					_rects(typed, want[6], at + ": title boxes")
			if failures.size() > before:
				break
			compared += 1
		check(compared > 1000 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
		# The jitter's draws: as many as the TS's.
		check_bits(SvRandom.random(), run["next"], "the draw after the run")
	_free_made()

# --- Shout ----------------------------------------------------------------------------------------------------------

func test_fixture_shout() -> void:
	var f: Dictionary = Fixtures.load("hud/shout")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var raw: Array = f["raw"]
	check_eq(ops.size(), states.size())
	var s: Shout = null
	var on_edge: Array[String] = []
	var compared: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		match str(op[0]):
			"new":
				s = Shout.new()
				_made.append(s)
			"layout":
				s.layout(op[1], op[2])
			"show":
				s.show_word(op[1])
			"update":
				s.update(op[1])
			_:
				check(false, "unknown op %s" % str(op))
		var at: String = "op %d %s" % [k, str(op)]
		if raw[k] != null:
			# The jitter: Math.sin within the tolerance, and no rounding on a .5 boundary within it.
			var kk: float = floorf(s._t / 0.05)
			var rx: float = Fixtures.num(raw[k][0])
			var ry: float = Fixtures.num(raw[k][1])
			check_near(JsMath.sin(kk * 12.9898) * Config.AMBUSH.SHOUT_JITTER, rx, at + ": jitter x")
			check_near(JsMath.sin(kk * 78.233) * Config.AMBUSH.SHOUT_JITTER, ry, at + ": jitter y")
			for v: float in [rx, ry]:
				if absf(absf(v - floorf(v)) - 0.5) < 1e-9:
					on_edge.append("%s: %s" % [at, v])
		var want: Array = states[k]
		var before: int = failures.size()
		check_eq(s.root.visible, want[0], at + ": visible")
		check_eq(s.active, want[1], at + ": active")
		check_bits(s.word_scale, Fixtures.num(want[2]), at + ": wordScale")
		check_bits(s._group.position.x, JsMath.fround(Fixtures.num(want[3])), at + ": group x")
		check_bits(s._group.position.y, JsMath.fround(Fixtures.num(want[4])), at + ": group y")
		check_bits(s._group.scale.x, JsMath.fround(Fixtures.num(want[5])), at + ": scale x")
		check_bits(s._group.scale.y, JsMath.fround(Fixtures.num(want[6])), at + ": scale y")
		check_bits(s._group.modulate.a, JsMath.fround(Fixtures.num(want[7])), at + ": alpha")
		var text: String = ""
		for sp: Dictionary in s._text.content:
			text += str(sp["text"])
		check_eq(text, want[8], at + ": word")
		check_bits(s._text.text_width, Fixtures.num(want[9]), at + ": textWidth")
		check_bits(s._text.text_height, Fixtures.num(want[10]), at + ": textHeight")
		check_bits(float(s._text.style["scale"]), Fixtures.num(want[11]), at + ": the text's scale")
		if failures.size() > before:
			break
		compared += 1
	check(compared > 300 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	# None so far; a value listed here rounds on a boundary within the tolerance.
	check(on_edge.is_empty(), "jitter values on a rounding boundary: %s" % str(on_edge))
	_free_made()

# --- Graphics contents ----------------------------------------------------------------------------------------------

## An SvGraphics' instructions against PIXI's GraphicsContext as the fixture writes it (as test_touch_controls.gd).
func _check_gfx(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.instructions.size(), want.size(), what + ": instructions")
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
		var shapes: Array = w[4]
		check_eq(ins.shapes.size(), shapes.size(), wh + " shapes")
		for j: int in mini(ins.shapes.size(), shapes.size()):
			var s: SvGraphics.Shape = ins.shapes[j]
			var ws: Array = shapes[j]
			var sh: String = "%s shape %d" % [wh, j]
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
						var pts: Array = ws[2]
						check_eq(ps.points.size(), pts.size(), sh + ": points")
						# The radar's sweep line went through Math.cos / Math.sin: within the tolerance.
						for i: int in mini(ps.points.size(), pts.size()):
							check_near(ps.points[i], Fixtures.num(pts[i]), "%s point [%d]" % [sh, i])
				_:
					check(false, sh + ": unknown shape %s" % str(ws[0]))

# --- HungerBar ------------------------------------------------------------------------------------------------------

func test_fixture_hunger() -> void:
	var f: Dictionary = Fixtures.load("hud/hunger")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	var bar: HungerBar = null
	var compared: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		match str(op[0]):
			"new":
				bar = HungerBar.new()
				_made.append(bar)
			"layout":
				bar.layout(op[1], op[2], op[3])
			"draw":
				bar.paint(Fixtures.num(op[1]), op[2])
			_:
				check(false, "unknown op %s" % str(op))
		var want: Array = states[k]
		var at: String = "op %d %s" % [k, str(op)]
		var before: int = failures.size()
		check_bits(bar._g.position.x, JsMath.fround(Fixtures.num(want[0])), at + ": x")
		check_bits(bar._g.position.y, JsMath.fround(Fixtures.num(want[1])), at + ": y")
		_check_gfx(bar._g, gfx[int(want[2])], at)
		if failures.size() > before:
			break
		compared += 1
	check(compared > 150 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	_free_made()

# --- Hud ------------------------------------------------------------------------------------------------------------

## A HudState from the dump's row: [pees, poops, treats, stars, lives, hunger, score, time, zoneName, level, radar,
## exit].
static func _state(v: Array) -> Hud.HudState:
	var s: Hud.HudState = Hud.HudState.new()
	s.pees = Fixtures.num(v[0])
	s.poops = Fixtures.num(v[1])
	s.treats = Fixtures.num(v[2])
	s.stars = Fixtures.num(v[3])
	s.lives = Fixtures.num(v[4])
	s.hunger = Fixtures.num(v[5])
	s.score = Fixtures.num(v[6])
	s.time = Fixtures.num(v[7])
	s.zone_name = v[8]
	s.level = Fixtures.num(v[9])
	for r: Array in v[10]:
		s.radar.append(Hud.RadarDot.new(Fixtures.num(r[0]), Fixtures.num(r[1]), Fixtures.num(r[2]),
			null if r[3] == null else Fixtures.num(r[3]), r[4] == true))
	s.exit = Hud.Offset.new(Fixtures.num(v[11][0]), Fixtures.num(v[11][1]))
	return s

func _check_spans(t: PixelText, want: Array, what: String) -> void:
	var spans: Array = want[0]
	check_eq(t.content.size(), spans.size(), what + ": spans")
	for k: int in mini(t.content.size(), spans.size()):
		var sp: Dictionary = t.content[k]
		check_eq(str(sp["text"]), spans[k][0], "%s: span %d text" % [what, k])
		check_eq(sp.get("color"), spans[k][1], "%s: span %d color" % [what, k])
	check_eq(t.visible, want[1], what + ": visible")
	check_bits(t.position.x, JsMath.fround(Fixtures.num(want[2])), what + ": x")
	check_bits(t.position.y, JsMath.fround(Fixtures.num(want[3])), what + ": y")

func test_fixture_hud() -> void:
	var f: Dictionary = Fixtures.load("hud/hud")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	var star_tex: Array[Texture2D] = []
	for v: int in 3:
		star_tex.append(Textures.textures.get_tex(Manifest.sprite_name("star", v)).texture)
	var input: SvInput = SvInput.new()
	var hud: Hud = null
	var compared: int = 0
	for k: int in mini(ops.size(), states.size()):
		var op: Array = ops[k]
		match str(op[0]):
			"new":
				# On the same Input: its menu button is shared by every HUD.
				hud = Hud.new(input)
				_made.append(hud)
			"hand":
				input.left_handed = op[1]
			"layout":
				hud.layout(op[1], op[2])
			"menu":
				hud.set_menu_enabled(op[1])
			"press":
				input.buttons["menu"].pressed = op[1]
			"update":
				hud.update(_state(op[1]), op[2])
			_:
				check(false, "unknown op %s" % str(op))
		var want: Dictionary = states[k]
		var at: String = "op %d %s" % [k, str(op[0])]
		var before: int = failures.size()
		var texts: Array[PixelText] = [hud._pees, hud._poops, hud._treats, hud._lives, hud._hunger_label, hud._menu_label,
			hud._score, hud._zone, hud._time, hud._level]
		var wt: Array = want["texts"]
		check_eq(wt.size(), texts.size(), at + ": texts")
		for i: int in mini(wt.size(), texts.size()):
			_check_spans(texts[i], wt[i], "%s: text %d" % [at, i])
		var ws: Array = want["stars"]
		check_eq(ws.size(), hud._stars.size(), at + ": stars")
		for i: int in mini(ws.size(), hud._stars.size()):
			var sp: Sprite2D = hud._stars[i]
			var w: Array = ws[i]
			check_bits(sp.position.x, JsMath.fround(Fixtures.num(w[0])), "%s: star %d x" % [at, i])
			check_bits(sp.position.y, JsMath.fround(Fixtures.num(w[1])), "%s: star %d y" % [at, i])
			check_eq(sp.visible, w[2], "%s: star %d visible" % [at, i])
			check_eq(float(star_tex.find(sp.texture)), Fixtures.num(w[3]), "%s: star %d texture" % [at, i])
		var wf: Array = want["face"]
		check_bits(hud._face.position.x, JsMath.fround(Fixtures.num(wf[0])), at + ": face x")
		check_bits(hud._face.position.y, JsMath.fround(Fixtures.num(wf[1])), at + ": face y")
		check_eq(hud._face.visible, wf[2], at + ": face visible")
		check_bits(hud._menu.modulate.a, JsMath.fround(Fixtures.num(want["menuAlpha"])), at + ": MENU's alpha")
		var wb: Array = want["bar"]
		check_bits(hud._hunger_bar._g.position.x, JsMath.fround(Fixtures.num(wb[0])), at + ": bar x")
		check_bits(hud._hunger_bar._g.position.y, JsMath.fround(Fixtures.num(wb[1])), at + ": bar y")
		var wg: Dictionary = want["gfx"]
		_check_gfx(hud._boxes, gfx[int(wg["boxes"])], at + ": boxes")
		_check_gfx(hud._menu, gfx[int(wg["menu"])], at + ": menu")
		_check_gfx(hud._hunger_bar._g, gfx[int(wg["hunger"])], at + ": hunger")
		_check_gfx(hud._radar._g, gfx[int(wg["radar"])], at + ": radar")
		var btn: InputTypes.VirtualButton = input.buttons.get("menu")
		var wbtn: Variant = want["button"]
		if wbtn == null:
			check(btn == null, at + ": no menu button")
		else:
			var b: Array = wbtn
			check(btn != null, at + ": the menu button")
			if btn != null:
				check_eq([btn.id, btn.action], [b[0], b[1]], at + ": button id, action")
				check_bits(btn.x, Fixtures.num(b[2]), at + ": button x")
				check_bits(btn.y, Fixtures.num(b[3]), at + ": button y")
				check_bits(btn.r, Fixtures.num(b[4]), at + ": button r")
				check_eq([btn.enabled, btn.pressed], [b[5], b[6]], at + ": button enabled, pressed")
		if failures.size() > before:
			break
		compared += 1
	check(compared > 300 and compared == ops.size(), "states compared (%d of %d)" % [compared, ops.size()])
	_free_made()

## A radar dot whose size is left out is 2 px; a blinking one hides on the clock's even sixths.
func test_radar_dot_defaults() -> void:
	var r: Radar = Radar.new()
	_made.append(r)
	r.set_center(30, 40)
	var s: Hud.HudState = Hud.HudState.new()
	s.radar.append(Hud.RadarDot.new(0, 0, 0x123456))
	s.radar.append(Hud.RadarDot.new(0, 0, 0x654321, 4.0, true))
	r.paint(s, 0.0)
	var fills: Array[SvGraphics.Fill] = r._g.fills
	# The disc, the dot (the blinking one hidden at clock 0), Zampanò (the exit hidden at clock 0).
	check_eq(fills.size(), 3)
	var dot: SvGraphics.RectShape = fills[1].shapes[0]
	check_eq([dot.x, dot.y, dot.w, dot.h], [29.0, 39.0, 2.0, 2.0])
	check_bits(fills[1].color, 0x123456)
	r.paint(s, 0.5)
	fills = r._g.fills
	check_eq(fills.size(), 5, "the blinking dot and the exit shown")
	var big: SvGraphics.RectShape = fills[2].shapes[0]
	check_eq([big.x, big.y, big.w, big.h], [28.0, 38.0, 4.0, 4.0])
	_free_made()
