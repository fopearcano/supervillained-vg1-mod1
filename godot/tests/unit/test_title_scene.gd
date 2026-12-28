extends TestCase
## Godot-only (no TS twin): the title (godot/src/ui/screens/title/title_scene.gd, title_logo.gd, title_portrait.gd,
## menu_shine.gd, lives_counter.gd) on a Game built headless outside the tree (as test_debug_menu.gd does; Storage in
## a scratch folder; the audio engine locked, as in every test), against fixtures of area `title_scene`
## (scripts/godot/dump/title_scene.dump.ts, computed in the harness's Chromium with src/ui/screens/title/ on the booted
## game: real PIXI, its pixel font, the title's frames):
## - `scale_for`: TitleLogo.scale_for over widths and maxima;
## - `logo_clips`: the lettering alone, partly off small screens, CRUSADER shown or hidden: its filter frame (clipped to
##   the screen, then grown) against the one PIXI's FilterSystem computed;
## - `layouts`: the full game's title (with and without a saved story) and the edition's (PLAY, OPTIONS, QUIT and the
##   tag), each resized through upright, short and sideways views: the rows, the selection, and every piece's place,
##   texture, anchor, text and spacing (exact; node positions are float32: compared by value with the double through
##   JsMath.fround), and the frames PIXI's FilterSystem gave the lettering's glitch and the footer's blur (the scene's
##   root drawn on a screen of the view's size): the logo's SubViewport and the glow's chain put on them;
## - `updates`: two seeded runs of update() (the full game's with the backdrop's glitch, the edition's sideways): the
##   draws counted, the entrance's jitter, the blinking, the portrait's frame, the alphas, both glitches' uniforms, the
##   shine's button, its Graphics and its mask, the lights' beat, the lettering's filter frame after every step.
## And, Godot-only: the filters' nodes (the lettering's glitch and the footer's blur drawn where those frames are, the
## frame clipped to the screen), the tag fitting its room, the taps (SUPERVOID.CODE, the lives counter) and LEFT /
## RIGHT, Back, and the scene leaving the stack with its materials and nodes (exit lets go of the blur's passes; the
## lettering's glitch and the lights' material go with the root; no orphan node left).

const SCRATCH: String = "user://test-storage/title-scene/"
const DT: float = 1.0 / 60.0
## The full game's title on the lowest view (a 16:10 tablet on its side) is not the TS's: there OPTIONS, GLOSSARY and QUIT ran
## off the right edge, in a second column (2026-12-28). What moved: the six rows in one column (`x`, the first one's `top` and
## their `step`), and INSERT BRAIN, its lives and LIFE FOR SPEED under them (`down` px lower); the rest is the TS's.
const LOWEST: Dictionary = {"w": 320.0, "h": 198.0, "x": 160.0, "top": 41.0, "step": 20.0, "down": 27.0}
const EDITION_TAGS: Array[String] = ["TEST: THE GREEN ZONE", "TEST: GREEN ZONE"]

func _init() -> void:
	# The textures the title shows (the dog's face), built as the game builds them.
	if not Textures.textures.has("dogFace_0"):
		Build.build_global_textures("current")

func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	return Game.new()

func _end(game: Game) -> void:
	while game.scenes.top != null:
		var root: Node2D = game.scenes.top.root
		game.scenes.pop()
		root.free()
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

## The actions of a title as the flows give them (`game`: a saved story; `fresh`: none; `edition`: the test edition),
## each Callable counting its calls in `calls`.
static func _actions(name: String, calls: Dictionary, glitch: TitleGlitchFilter = null) -> Dictionary:
	var count: Callable = func(key: String) -> Callable:
		return func() -> void: calls[key] = int(calls.get(key, 0)) + 1
	var a: Dictionary = {"options": count.call("options"), "quit": count.call("quit"), "publisher": count.call("publisher")}
	if glitch != null:
		a["glitch"] = glitch
	if name == "edition":
		a["play"] = count.call("play")
		a["tag"] = EDITION_TAGS
		return a
	a["new_game"] = count.call("new_game")
	a["cont"] = count.call("cont")
	a["couch"] = count.call("couch")
	a["glossary"] = count.call("glossary")
	a["continue_label"] = "LEVEL 3: 3.2 THE CROSSING" if name == "game" else null
	return a

static func _labels(menu: Menu) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for r: SvMenuButton in menu.rows:
		out.append(_text(r.text))
	return out

static func _text(t: PixelText) -> String:
	var s: String = ""
	for span: Dictionary in t.content:
		s += str(span["text"])
	return s

## A node's place (float32) against the fixture's doubles, by value.
func _pos(at: Vector2, x: float, y: float, what: String) -> void:
	check(float(at.x) == JsMath.fround(x) and float(at.y) == JsMath.fround(y), "%s: at %s, expected (%s, %s)" % [what,
		str(at), x, y])

## A PixelText against [text, x, y, visible, pivot x, pivot y, canvas w, canvas h, letterSpacing].
func _check_text(t: PixelText, want: Array, what: String) -> void:
	check_eq(_text(t), want[0], what + ": text")
	_pos(t.position, want[1], want[2], what)
	check_eq(t.visible, want[3], what + ": visible")
	check_bits(t.pivot_x, want[4], what + ": pivot x")
	check_bits(t.pivot_y, want[5], what + ": pivot y")
	check_eq(t.canvas_width, float(want[6]), what + ": canvas width")
	check_eq(t.canvas_height, float(want[7]), what + ": canvas height")
	check_bits(float(t.style["letter_spacing"]), want[8], what + ": letter spacing")

# --- scale_for ----------------------------------------------------------------------------------------------------

func test_fixture_scale_for() -> void:
	var cases: Array = Fixtures.load("title_scene/scale_for")
	check(cases.size() > 400, "cases")
	for c: Array in cases:
		check_bits(TitleLogo.scale_for(c[0], c[1]), c[2], "scaleFor(%s, %s)" % [c[0], c[1]])

# --- logo_clips ---------------------------------------------------------------------------------------------------

## The lettering's filter frame where it overflows the screen: clipped to the screen, then grown, as PIXI's
## FilterSystem does (a frame PIXI skips, the lettering wholly off the screen, has no Godot twin: the logo keeps a
## pixel; no layout makes one).
func test_fixture_logo_clips() -> void:
	var cases: Array = Fixtures.load("title_scene/logo_clips")
	var compared: int = 0
	for c: Array in cases:
		if c[8] == null:
			continue
		var logo: TitleLogo = TitleLogo.new()
		logo.set_view(c[0], c[1])
		logo.fit_width(c[2], c[3])
		logo.edition.visible = c[7]
		logo.place(c[4], c[5], c[6])
		_check_logo_frame(logo, c[8], "view %sx%s, fit %s (at most %s), at (%s, %s, %s), CRUSADER %s" % [c[0], c[1], c[2],
			c[3], c[4], c[5], c[6], "shown" if c[7] else "hidden"])
		logo.free()
		compared += 1
	check(compared >= 100, "frames compared: %d of %d" % [compared, cases.size()])

# --- layouts ------------------------------------------------------------------------------------------------------

func test_fixture_layouts() -> void:
	var game: Game = _begin()
	var cases: Array = Fixtures.load("title_scene/layouts")
	check_eq(cases.size(), 3, "the titles")
	var frames_compared: int = 0
	for c: Dictionary in cases:
		game.settings.lives = c["lives"]
		var scene: TitleScene = TitleScene.new(game, _actions(c["name"], {}))
		check_eq(scene.kind, "TitleScene")
		check_eq(_labels(scene.menu), PackedStringArray(c["labels"]), "%s: the rows" % c["name"])
		check_bits(scene.menu.selected, c["selected"], "%s: the selection" % c["name"])
		for fr: Dictionary in c["frames"]:
			scene.resize(fr["w"], fr["h"])
			var want: Dictionary = fr
			if str(c["name"]) != "edition" and float(fr["w"]) == LOWEST["w"] and float(fr["h"]) == LOWEST["h"]:
				want = _lowest(fr)
			_check_frame(scene, want, "%s %sx%s" % [c["name"], fr["w"], fr["h"]])
			frames_compared += 1
		scene.exit()
		scene.root.free()
	check(frames_compared >= 36, "frames compared: %d" % frames_compared)
	_end(game)


## The TS's frame of the lowest view with what LOWEST moves.
static func _lowest(fr: Dictionary) -> Dictionary:
	var out: Dictionary = fr.duplicate(true)
	for at: Array in [["best", 2], ["speed", 2], ["lives", 1], ["livesText", 2], ["icon", 1]]:
		out[at[0]][at[1]] = float(out[at[0]][at[1]]) + float(LOWEST["down"])
	for k: int in (out["rows"] as Array).size():
		out["rows"][k][0] = LOWEST["x"]
		out["rows"][k][1] = float(LOWEST["top"]) + k * float(LOWEST["step"])
	out["columns"] = false
	return out


## The rows, INSERT BRAIN and LIFE FOR SPEED on the views where the lettering goes across the top (from the lowest up): one
## column under CRUSADER, on the glass, nothing over anything.
func test_under_the_lettering_the_rows_are_one_column_on_the_glass() -> void:
	var game: Game = _begin()
	for c: Dictionary in Fixtures.load("title_scene/layouts"):
		game.settings.lives = c["lives"]
		var scene: TitleScene = TitleScene.new(game, _actions(c["name"], {}))
		for view: Array in [[320.0, 198.0], [322.0, 199.0], [333.0, 200.0], [341.0, 211.0], [373.0, 198.0]]:
			var at: String = "%s %dx%d" % [c["name"], view[0], view[1]]
			scene.resize(view[0], view[1])
			# CRUSADER is centred on its place.
			var bottom: float = scene.logo.edition.position.y + scene.logo.edition.text_height / 2
			for k: int in scene.menu.rows.size():
				var r: Depth.Rect = scene.menu.row_rect(k)
				check(r.x >= 0.0 and r.x + r.w <= view[0] and r.y >= bottom, "%s: row %d at %.0f, %.0f" % [at, k, r.x, r.y])
				check_eq(r.x, scene.menu.row_rect(0).x, "%s: one column" % at)
				bottom = r.y + r.h
			for t: PixelText in [scene.best, scene.speed_text]:
				check(t.position.y >= bottom, "%s: a line under them at %.0f, from %.0f" % [at, t.position.y, bottom])
				bottom = t.position.y + t.text_height
			check(bottom <= view[1], "%s: LIFE FOR SPEED on the glass (%.0f)" % [at, bottom])
		scene.exit()
		scene.root.free()
	_end(game)

func _check_frame(scene: TitleScene, fr: Dictionary, at: String) -> void:
	check_bits(scene._logo_cx, fr["logoCx"], at + ": logoCx")
	var title: Array = fr["title"]
	_pos(scene.logo.title.position, title[0], title[1], at + ": the logo")
	check_bits(scene.logo._title_x, title[0], at + ": the logo's x")
	check_bits(scene.logo._title_y, title[1], at + ": the logo's y")
	check_eq(scene.logo.title.texture.get_width(), int(title[2]), at + ": the logo's width")
	check_eq(scene.logo.title.texture.get_height(), int(title[3]), at + ": the logo's height")
	# PIXI's anchor 0.5: drawn from minus half its texture.
	check_eq(scene.logo.title.offset, Vector2(-0.5 * float(title[2]), -0.5 * float(title[3])), at + ": the logo's anchor")
	_check_text(scene.logo.edition, fr["edition"], at + ": CRUSADER")
	if fr["tag"] == null:
		check(scene.tag == null, at + ": no tag")
	else:
		check(scene.tag != null, at + ": a tag")
		if scene.tag != null:
			_check_text(scene.tag, fr["tag"], at + ": the tag")
	var dog: Array = fr["dog"]
	_pos(scene.portrait.dog.position, dog[0], dog[1], at + ": the portrait")
	check_bits(scene.portrait._frames.width, dog[2], at + ": the frames' width")
	check_bits(scene.portrait._frames.height, dog[3], at + ": the frames' height")
	check_eq(scene.portrait.dog.visible, dog[4], at + ": the portrait shown")
	check(scene.portrait.dog.texture == scene.portrait._frames.frames[0], at + ": the first frame")
	# PIXI's anchor (0.5, 0): drawn from minus half the frame's width (the frames are made `frames.width` wide).
	check_eq(scene.portrait.dog.texture.get_width(), int(dog[2]), at + ": the frame's width")
	check_eq(scene.portrait.dog.offset, Vector2(-0.5 * float(dog[2]), 0), at + ": the portrait's anchor")
	_check_text(scene.best, fr["best"], at + ": INSERT BRAIN")
	_check_text(scene.speed_text, fr["speed"], at + ": LIFE FOR SPEED")
	_check_text(scene.footer, fr["footer"], at + ": the footer")
	_check_text(scene.footer_glow, fr["glow"], at + ": the footer's glow")
	var lives: Array = fr["lives"]
	var r: Depth.Rect = scene.lives_counter.tap_rect
	check(r.x == lives[0] and r.y == lives[1] and r.w == lives[2] and r.h == lives[3], "%s: the lives box %s" % [at,
		str([r.x, r.y, r.w, r.h])])
	_check_text(scene.lives_counter.lives_text, fr["livesText"], at + ": the lives")
	var icon: Array = fr["icon"]
	_pos(scene.lives_counter.lives_icon.position, icon[0], icon[1], at + ": the dog's face")
	var rows: Array = fr["rows"]
	check_eq(scene.menu.count, rows.size(), at + ": rows")
	for k: int in mini(scene.menu.count, rows.size()):
		var rr: Depth.Rect = scene.menu.row_rect(k)
		var want: Array = rows[k]
		check(rr.x == want[0] and rr.y == want[1] and rr.w == want[2] and rr.h == want[3], "%s: row %d %s, expected %s" % [
			at, k, str([rr.x, rr.y, rr.w, rr.h]), str(want)])
	check_eq(scene.menu.columns, fr["columns"], at + ": columns")
	var lights: Array = fr["lights"]
	check(scene.lights._w == lights[0] and scene.lights._h == lights[1], at + ": the lights' view")
	var filters: Dictionary = fr["filters"]
	_check_logo_frame(scene.logo, filters["logo"], at)
	# The footer's glow: the chain on the blur's frame, the glow at its own place in it.
	var glow: Array = filters["glow"]
	var chain: BlurFilter.Chain = scene._footer_glow_chain
	check_eq(chain.position, Vector2(float(glow[0]), float(glow[1])), at + ": the glow's frame's corner")
	check_eq(chain.source.size, Vector2i(int(glow[2]) - int(glow[0]), int(glow[3]) - int(glow[1])),
		at + ": the glow's frame")
	check_eq(scene._footer_glow_holder.position, Vector2(-float(glow[0]), -float(glow[1])), at + ": the glow in its frame")

## The lettering's filter frame (TitleLogo: frame_x, frame_y, frame_w, frame_h, its SubViewport, the holder and the
## display on it) against the bounds PIXI's FilterSystem computed for the TextGlitchFilter ([minX, minY, maxX, maxY]).
func _check_logo_frame(logo: TitleLogo, want: Variant, at: String) -> void:
	check(want != null, at + ": PIXI drew the lettering's filter")
	if want == null:
		return
	var b: Array = want
	check(logo.frame_x == b[0] and logo.frame_y == b[1] and logo.frame_x + logo.frame_w == b[2] \
		and logo.frame_y + logo.frame_h == b[3], "%s: the lettering's frame %s, expected %s" % [at, str([logo.frame_x,
		logo.frame_y, logo.frame_x + logo.frame_w, logo.frame_y + logo.frame_h]), str(b)])
	check_eq(logo._viewport.size, Vector2i(int(b[2]) - int(b[0]), int(b[3]) - int(b[1])), at + ": the lettering's texture")
	check_eq(logo._display.position, Vector2(float(b[0]), float(b[1])), at + ": the lettering drawn at the frame's corner")
	check_eq(logo._holder.position, Vector2(-float(b[0]), -float(b[1])), at + ": the lettering at its place in it")

# --- updates ------------------------------------------------------------------------------------------------------

func test_fixture_updates() -> void:
	var game: Game = _begin()
	var cases: Array = Fixtures.load("title_scene/updates")
	check_eq(cases.size(), 2, "the runs")
	var compared: int = 0
	for c: Dictionary in cases:
		game.settings.lives = 3
		var glitch: TitleGlitchFilter = TitleGlitchFilter.new() if c["name"] == "game" else null
		var scene: TitleScene = TitleScene.new(game, _actions(c["name"], {}, glitch))
		scene.resize(c["w"], c["h"])
		SvRandom.seed(c["seed"])
		var steps: Array = c["steps"]
		for k: int in steps.size():
			scene.update(DT)
			var at: String = "%s step %d" % [c["name"], k]
			if not _check_step(scene, glitch, steps[k], at):
				break
			compared += 1
		scene.exit()
		scene.root.free()
	check_eq(compared, 720, "steps compared")
	_end(game)

## One step's state against the fixture's row (see the header); false at the first difference (the rest would follow).
func _check_step(scene: TitleScene, glitch: TitleGlitchFilter, want: Array, at: String) -> bool:
	var before: int = failures.size()
	check_eq(SvRandom.draws, int(want[0]), at + ": draws")
	check_bits(scene.logo._title_x, want[1], at + ": the logo's x")
	_pos(scene.logo.title.position, want[1], scene.logo._title_y, at + ": the logo")
	check_bits(scene.logo._edition_x, want[2], at + ": CRUSADER's x")
	check_eq(float(scene.logo.edition.position.x), JsMath.fround(want[2]), at + ": CRUSADER")
	check_eq(scene.logo.edition.visible, want[3], at + ": CRUSADER shown")
	if want[4] == null:
		check(scene.tag == null, at + ": no tag")
	else:
		check(scene.tag != null, at + ": a tag")
		if scene.tag != null:
			check_eq(scene.tag.visible, want[4], at + ": the tag shown")
	check_eq(scene.portrait.dog.visible, want[5], at + ": the portrait shown")
	check_eq(scene.portrait._frames.frames.find(scene.portrait.dog.texture), int(want[6]), at + ": the frame")
	check_eq(scene.menu.visible, want[7], at + ": the menu shown")
	check_eq(scene.best.visible, want[8], at + ": INSERT BRAIN shown")
	check_eq(scene.speed_text.visible, want[9], at + ": LIFE FOR SPEED shown")
	check_eq(scene.lives_counter.lives_text.visible, want[10], at + ": the counter shown")
	check_eq(float(scene.footer.modulate.a), JsMath.fround(want[11]), at + ": the footer's alpha")
	check_abs(scene.footer_glow.modulate.a, want[12], 1e-6, at + ": the glow's alpha")
	var lg: Array = want[13]
	var tg: TextGlitchFilter = scene.logo.title_glitch
	check_bits(tg.time, lg[0], at + ": the lettering's glitch time")
	check_bits(tg.burst, lg[1], at + ": the lettering's glitch burst")
	check_bits(tg.idle, lg[2], at + ": the lettering's glitch idle")
	if want[14] == null:
		check(glitch == null, at + ": no backdrop glitch")
	else:
		var bg: Array = want[14]
		check_bits(glitch.time, bg[0], at + ": the backdrop's glitch time")
		check_bits(glitch.burst, bg[1], at + ": the backdrop's glitch burst")
		check_bits(glitch.idle, bg[2], at + ": the backdrop's glitch idle")
	check_eq(scene.menu_shine._shine_button, int(want[15]), at + ": the shine's button")
	_check_gfx(scene.menu_shine._shine, want[16], at + ": the shine")
	_check_gfx(scene.menu_shine._shine_mask, want[17], at + ": the shine's mask")
	check_bits(scene.lights._beat_pos, want[18], at + ": the lights' beat")
	_check_logo_frame(scene.logo, want[19], at)
	return failures.size() == before

## An SvGraphics' instructions against PIXI's GraphicsContext as the fixture writes it: colours and rects exact, the
## alphas and the polygons' points within the tolerance (Math.sin, Math.cos went into them).
func _check_gfx(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.instructions.size(), want.size(), what + ": instructions")
	for k: int in mini(g.instructions.size(), want.size()):
		var ins: SvGraphics.Instruction = g.instructions[k]
		var w: Array = want[k]
		var wh: String = "%s: instruction %d" % [what, k]
		check_eq("stroke" if ins is SvGraphics.Stroke else "fill", w[0], wh)
		check_bits(ins.color, w[1], wh + " color")
		check_near(ins.alpha, w[2], wh + " alpha")
		var shapes: Array = w[4]
		check_eq(ins.shapes.size(), shapes.size(), wh + " shapes")
		for j: int in mini(ins.shapes.size(), shapes.size()):
			var s: SvGraphics.Shape = ins.shapes[j]
			var ws: Array = shapes[j]
			var sh: String = "%s shape %d" % [wh, j]
			if ws[0] == "rect" and s is SvGraphics.RectShape:
				var rs: SvGraphics.RectShape = s
				var got: Array[float] = [rs.x, rs.y, rs.w, rs.h]
				for i: int in 4:
					check_bits(got[i], ws[i + 1], "%s [%d]" % [sh, i])
			elif ws[0] == "poly" and s is SvGraphics.PolyShape:
				var ps: SvGraphics.PolyShape = s
				check_eq(ps.closed, ws[1], sh + ": closed")
				var pts: Array = ws[2]
				check_eq(ps.points.size(), pts.size(), sh + ": points")
				for i: int in mini(ps.points.size(), pts.size()):
					check_near(ps.points[i], pts[i], "%s point [%d]" % [sh, i])
			else:
				check(false, "%s: a %s, expected %s" % [sh, s.get_class(), ws[0]])

# --- Godot-only ---------------------------------------------------------------------------------------------------

## The rows of the full game and of the edition, the edition's tag fitting its room upright and sideways.
func test_rows_and_the_edition_s_tag() -> void:
	var game: Game = _begin()
	var full: TitleScene = TitleScene.new(game, _actions("game", {}))
	check_eq(_labels(full.menu), PackedStringArray(["NEW GAME", "CONTINUE", "COUCH", "OPTIONS", "GLOSSARY", "QUIT"]),
		"the full game's rows")
	check_eq(full.menu.selected, 1.0, "CONTINUE selected (a saved story)")
	check(full.tag == null, "no tag in the full game")
	full.root.free()
	var fresh: TitleScene = TitleScene.new(game, _actions("fresh", {}))
	check_eq(fresh.menu.selected, 0.0, "NEW GAME selected (no saved story)")
	fresh.root.free()
	var ed: TitleScene = TitleScene.new(game, _actions("edition", {}))
	check_eq(_labels(ed.menu), PackedStringArray(["PLAY", "OPTIONS", "QUIT"]), "the edition's rows")
	check(ed.tag != null, "the edition's tag")
	# Upright: the room is the width less 2 px each side; sideways, the left side's (or the width less the margins
	# when the lettering goes across the top).
	for view: Array in [[216.0, 400.0], [200.0, 430.0], [164.0, 258.0], [430.0, 200.0], [341.0, 211.0]]:
		var w: float = view[0]
		var h: float = view[1]
		ed.resize(w, h)
		var room: float = w - 4
		if Display.is_landscape(w, h):
			var left_w: float = w - 150 - 30
			var banner: bool = TitleLogo.scale_for(left_w) < 2 and TitleLogo.scale_for(w - 20) >= 2
			room = (w - 20 if banner else left_w) - 4
		check(ed.tag.text_width <= room, "%sx%s: the tag %s (%s px) in %s px" % [w, h, _text(ed.tag), ed.tag.text_width,
			room])
		check(_text(ed.tag) in EDITION_TAGS, "%sx%s: one of the tags" % [w, h])
	ed.resize(216, 400)
	check_eq(_text(ed.tag), "TEST: THE GREEN ZONE", "the long tag on a phone")
	check_eq(float(ed.tag.style["letter_spacing"]), 1.0, "spaced on a phone")
	ed.root.free()
	_end(game)

## The lettering drawn through its glitch and the footer's glow through its blur where PIXI's FilterSystem draws them
## (on a phone, 216 x 400: the nodes that carry the frames, the frames worked out step by step; the fixtures `layouts`,
## `updates` and `logo_clips` hold the frames PIXI computed, checked in their tests).
func test_the_filters_frames() -> void:
	var game: Game = _begin()
	var scene: TitleScene = TitleScene.new(game, _actions("game", {}))
	scene.resize(216, 400)
	# The logo (192 x 22 at (108, 39), anchor 0.5: 12..204 x 28..50) and CRUSADER (pivot (54, 5), canvas 112 x 16 at
	# (108, 60): 54..166 x 55..71), grown by 14 px.
	var logo: TitleLogo = scene.logo
	check(logo.frame_x == -2 and logo.frame_y == 14 and logo.frame_w == 220 and logo.frame_h == 71, "the logo's frame %s" %
		str([logo.frame_x, logo.frame_y, logo.frame_w, logo.frame_h]))
	check_eq(logo._viewport.size, Vector2i(220, 71), "its texture")
	check_eq(logo._display.position, Vector2(-2, 14), "drawn at the frame's corner")
	check_eq(logo._holder.position, Vector2(2, -14), "the lettering at its own place in it")
	check(logo._display.material == logo.title_glitch.material, "through the glitch")
	check(logo.title.get_parent() == logo._holder and logo.edition.get_parent() == logo._holder, "both pieces inside")
	# CRUSADER hidden (the entrance hides it for its first 0.25 s): the frame is the logo's alone.
	logo.edition.visible = false
	logo.place(108, 39, 60)
	check(logo.frame_y == 14 and logo.frame_h == 50, "the logo alone %s" % str([logo.frame_y, logo.frame_h]))
	# The jitter pushing the logo past the left edge: the frame is clipped to the screen, then grown.
	logo.place(100.5, 39, 60)
	check_eq(logo.frame_x, 4.0 - 14.0, "x: floor(100.5 - 96) - 14")
	logo.fit_width(400)
	logo.set_view(150, 400)
	check_eq(logo.frame_x, -14.0, "clipped on the left")
	check_eq(logo.frame_x + logo.frame_w, 164.0, "and on the right")
	# The glow (pivot (65, 10), canvas 144 x 16 at (108, 394): 43..187 x 384..400) grown by the blur's padding, 6 px.
	var chain: BlurFilter.Chain = scene._footer_glow_chain
	check_eq(chain.position, Vector2(37, 378), "the glow's frame's corner")
	check_eq(chain.source.size, Vector2i(156, 28), "its size")
	check_eq(scene._footer_glow_holder.position, Vector2(-37, -378), "the glow at its own place in it")
	check(scene.footer_glow.get_parent() == scene._footer_glow_holder, "the glow inside the chain")
	check_eq(chain.get_index(), scene.footer.get_index() - 1, "under the footer")
	check_eq(scene.root.get_child(1), scene.lights, "the lights right over the dim")
	scene.root.free()
	_end(game)

## SUPERVOID.CODE and the lives counter take taps once the title has settled; LEFT / RIGHT change the lives; Back quits.
func test_taps_keys_and_back() -> void:
	var game: Game = _begin()
	game.update_settings(func(s: Settings) -> void: s.lives = 2)
	var calls: Dictionary = {}
	var scene: TitleScene = TitleScene.new(game, _actions("edition", calls))
	game.scenes.push(scene)
	var input: SvInput = game.input
	# Too early: the taps are left for later.
	input.push_tap(scene._footer_x, scene._footer_y - 2)
	scene.update(DT)
	check_eq(calls.get("publisher", 0), 0, "no link before 0.6 s")
	input.consume_taps()
	for k: int in 40:
		scene.update(DT)
	input.push_tap(scene._footer_x + 20, scene._footer_y - 3)
	scene.update(DT)
	check_eq(calls.get("publisher", 0), 1, "SUPERVOID.CODE opens the site")
	check(input.peek_taps().is_empty(), "the tap taken")
	scene.update(DT)
	check_eq(float(scene.footer.modulate.a), JsMath.fround(0.55), "the footer flashes")
	var r: Depth.Rect = scene.lives_counter.tap_rect
	input.push_tap(r.x + r.w / 2, r.y + r.h / 2)
	scene.update(DT)
	check_eq(game.settings.lives, 3.0, "a tap adds a life")
	check_eq(_text(scene.lives_counter.lives_text), "3x", "and shows it")
	input.trigger("left")
	scene.update(DT)
	input.trigger("left")
	scene.update(DT)
	check_eq(game.settings.lives, Config.LIVES.MAX, "LEFT: one less, round to the most after the fewest")
	input.trigger("right")
	scene.update(DT)
	check_eq(game.settings.lives, Config.LIVES.START, "RIGHT: one more, round to the fewest after the most")
	check_eq(_text(scene.lives_counter.lives_text), "%sx" % JsNumber.to_str(Config.LIVES.START), "shown")
	scene.back()
	check_eq(calls.get("quit", 0), 1, "Back quits")
	# Covered (the glossary's card over it): it animates but takes no input.
	var cover: SvScene = SvScene.new()
	cover.root = Node2D.new()
	game.scenes.push(cover)
	input.push_tap(scene._footer_x, scene._footer_y - 2)
	scene.update(DT)
	check_eq(calls.get("publisher", 0), 1, "no tap through a card")
	_end(game)

## Off the stack: exit lets go of the footer's blur (its passes live on in the chain until the root goes); the root's
## freeing takes every node (the viewports of the lettering and of the blur included) and every material.
func test_exit_and_freeing_leave_no_orphan_and_no_material() -> void:
	var game: Game = _begin()
	var orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var scene: TitleScene = TitleScene.new(game, _actions("game", {}, TitleGlitchFilter.new()))
	game.scenes.push(scene)
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) > orphans + 50, "the title's nodes are counted")
	for k: int in 30:
		scene.update(DT)
	var refs: Array[WeakRef] = [weakref(scene.logo.title_glitch), weakref(scene.logo.title_glitch.material),
		weakref(scene.lights._beams.material)]
	refs.append_array(_weak_all(scene._footer_blur.materials))
	check_eq(refs.size(), 9, "the lettering's glitch and its material, the lights' material, the blur's six passes")
	var blur: BlurFilter = scene._footer_blur
	game.scenes.pop()
	check(blur.materials.is_empty(), "exit destroyed the blur (destroy_blur)")
	var root: Node2D = scene.root
	check(root.is_queued_for_deletion() and root.get_parent() == null, "the root queued and off the layer")
	scene = null
	blur = null
	check_eq(_alive(refs), 9, "alive while the root is")
	root.free()
	check_eq(_alive(refs), 0, "every material freed with the root")
	check_eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orphans, "no orphan node left")
	_end(game)

## WeakRefs to materials, made in a function of its own: a GDScript `for` keeps the array it walks in a hidden slot of
## the function until it ends, which would keep the materials alive in the test (test_scene_filters.gd).
func _weak_all(materials: Array[ShaderMaterial]) -> Array[WeakRef]:
	var out: Array[WeakRef] = []
	for m: ShaderMaterial in materials:
		out.append(weakref(m))
	return out

func _alive(refs: Array[WeakRef]) -> int:
	var n: int = 0
	for r: WeakRef in refs:
		if r.get_ref() != null:
			n += 1
	return n

## tests/sceneFilters.test.ts, "the title's lettering: its glitch goes with it": the TS TitleLogo destroys its
## TextGlitchFilter by hand (PIXI leaves a container's filters alone); here the filter and its material go with the node.
func test_the_lettering_s_glitch_goes_with_it() -> void:
	var logo: TitleLogo = TitleLogo.new()
	var refs: Array[WeakRef] = [weakref(logo.title_glitch), weakref(logo.title_glitch.material)]
	check_eq(_alive(refs), 2, "alive with the logo")
	logo.free()
	check_eq(_alive(refs), 0, "gone with it")
