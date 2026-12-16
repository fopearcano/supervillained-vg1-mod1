extends TestCase
## Godot-only (no TS test lays the screens out): the menus' and the first screens' layout against the TS, from the
## fixtures layout/* (scripts/godot/dump/layout.dump.ts, made in the harness's Chromium): Menu.rows_per_column,
## Menu.menu_step and PickList.column_step over grids (NaN and -0 where the TS gives them), PickList.tap_hit over
## half-px grids and random taps with four margins, the menus' width_within, height_within and layout as the screens
## build them, OptionsLayout.options_place over a grid of views for the full game's OPTIONS (12 rows) and the
## edition's (8), and the real screens (OPTIONS with the story's rows, CONTROLS in both scopes, the confirm, the goodbye
## card) built on a Game and resized through the same views in the same order: every row's rectangle, label, colour and
## label position, the heading's position and visibility, the help's (or the question's) position, text and size; and
## what retro.gd and paper_card.gd paint into an SvGraphics against the fill instructions PIXI's Graphics records
## (colour, alpha, rects), with hungerColor over a grid; and SvGraphics' own path rules and colours. Only + - * /,
## floor, ceil, Math.round, Math.max/min, % and the bit operators make these numbers: every one is exact (check_bits).
## A Game is built headless outside the tree (as test_game.gd does), its Storage in a scratch folder (the default
## settings, as the dump's page has them); the game, the scenes' roots and the menus are freed at the end.

const SCRATCH: String = "user://test-storage/screens-layout/"

## A ButtonBox (the dump's `box`).
class Box:
	extends RefCounted
	var box_x: float
	var box_y: float
	var box_w: float
	var box_h: float

	func _init(x: float, y: float, w: float, h: float) -> void:
		box_x = x
		box_y = y
		box_w = w
		box_h = h

# --- Pure functions over grids ---------------------------------------------------------------------------------------

func test_rows_per_column_over_a_grid() -> void:
	var f: Dictionary = Fixtures.load("layout/rows_per_column")
	var rooms: Array = f["rooms"]
	var bad: int = 0
	var count: int = 0
	for c: Array in f["cases"]:
		var n: float = c[0]
		var item_h: float = c[1]
		var want: Array = c[2]
		for k: int in rooms.size():
			count += 1
			var got: float = Menu.rows_per_column(n, item_h, rooms[k])
			if JsNumber.raw(got) != JsNumber.raw(float(want[k])):
				bad += 1
				if bad <= 5:
					check_bits(got, want[k], "n %s, itemH %s, room %s" % [n, item_h, rooms[k]])
	check_eq(bad, 0, "of %d" % count)
	check(count > 20000, "only %d cases" % count)


func test_menu_step_and_column_step_over_a_grid() -> void:
	var cases: Array = Fixtures.load("layout/steps")
	var bad: int = 0
	var nans: int = 0
	var negative_zeros: int = 0
	for c: Array in cases:
		var k: float = c[0]
		var n: float = c[1]
		var per: float = c[2]
		var dir: String = c[3]
		var want_menu: float = c[4]
		var want_column: float = c[5]
		var got_menu: float = Menu.menu_step(k, n, per, dir)
		var got_column: float = PickList.column_step(k, n, dir)
		nans += 1 if is_nan(want_menu) else 0
		negative_zeros += 1 if want_column == 0 and JsMath.signbit_of(want_column) else 0
		var same_menu: bool = (is_nan(got_menu) and is_nan(want_menu)) or JsNumber.raw(got_menu) == JsNumber.raw(want_menu)
		var same_column: bool = (is_nan(got_column) and is_nan(want_column)) or JsNumber.raw(got_column) == JsNumber.raw(want_column)
		if not same_menu or not same_column:
			bad += 1
			if bad <= 5:
				check_bits(got_menu, want_menu, "menuStep(%s, %s, %s, %s)" % [k, n, per, dir])
				check_bits(got_column, want_column, "columnStep(%s, %s, %s)" % [k, n, dir])
	check_eq(bad, 0, "of %d" % cases.size())
	check(nans > 0, "the grid reaches the TS's NaN (per Infinity sideways, no buttons)")
	check(negative_zeros > 0, "the grid reaches the TS's -0 (-1 % 1)")


static func _boxes(raw: Array) -> Array:
	var out: Array = []
	for b: Array in raw:
		out.append(Box.new(b[0], b[1], b[2], b[3]))
	return out


func test_tap_hit_over_half_px_grids() -> void:
	var layouts: Array = Fixtures.load("layout/tap_grid")
	var total: int = 0
	for li: int in layouts.size():
		var l: Dictionary = layouts[li]
		var boxes: Array = _boxes(l["boxes"])
		var hits: String = l["hits"]
		var step: float = l["step"]
		var got: PackedStringArray = PackedStringArray()
		# The dump's loops: y then x, from the floors by `step` (halves: exact).
		var y: float = l["y0"]
		while y <= float(l["y1"]):
			var x: float = l["x0"]
			while x <= float(l["x1"]):
				got.append(String.chr(48 + PickList.tap_hit(boxes, InputTypes.Tap.new(x, y)) + 1))
				x += step
			y += step
		var text: String = "".join(got)
		total += text.length()
		check_eq(text.length(), hits.length(), "layout %d: taps" % li)
		if text != hits:
			var first: int = 0
			while first < mini(text.length(), hits.length()) and text[first] == hits[first]:
				first += 1
			check(false, "layout %d: tap %d differs (%s, want %s)" % [li, first, text.substr(first, 1), hits.substr(first, 1)])
	check(total > 50000, "only %d taps" % total)


func test_tap_hit_random_taps_and_margins() -> void:
	var layouts: Array = Fixtures.load("layout/tap_grid")
	var cases: Array = Fixtures.load("layout/tap_random")
	var all: Array = []
	for l: Dictionary in layouts:
		all.append(_boxes(l["boxes"]))
	var bad: int = 0
	for c: Array in cases:
		var got: int = PickList.tap_hit(all[int(c[0])], InputTypes.Tap.new(c[3], c[4]), c[1], c[2])
		if got != int(c[5]):
			bad += 1
			if bad <= 5:
				check_eq(got, int(c[5]), "layout %d, margin %s x %s, tap %s, %s" % [int(c[0]), c[1], c[2], c[3], c[4]])
	check_eq(bad, 0, "of %d" % cases.size())
	check(cases.size() >= 2000, "only %d taps" % cases.size())

# --- Menus -------------------------------------------------------------------------------------------------------------

static func _items(n: int) -> Array[Menu.MenuItem]:
	var out: Array[Menu.MenuItem] = []
	for k: int in n:
		out.append(Menu.item("ROW %d" % k, func() -> void: pass))
	return out


func _check_rows(menu: Menu, want: Array, what: String) -> void:
	check_eq(menu.rows.size(), want.size(), "%s: rows" % what)
	for k: int in mini(menu.rows.size(), want.size()):
		var r: SvMenuButton = menu.rows[k]
		var w: Array = want[k]
		check_bits(r.box_x, w[0], "%s: row %d boxX" % [what, k])
		check_bits(r.box_y, w[1], "%s: row %d boxY" % [what, k])
		check_bits(r.text.position.x, w[2], "%s: row %d text x" % [what, k])
		check_bits(r.text.position.y, w[3], "%s: row %d text y" % [what, k])


func test_menus_width_within_height_within_and_layout() -> void:
	var cases: Array = Fixtures.load("layout/menu_within")
	for c: Dictionary in cases:
		var n: int = int(c["n"])
		var menu: Menu = Menu.new(_items(n), c["itemWidth"], c["itemH"], c["gap"])
		var what: String = "%d rows of %s x %s, gap %s" % [n, c["itemWidth"], c["itemH"], c["gap"]]
		var bad: int = 0
		for r: Array in c["rooms"]:
			var ww: float = menu.width_within(r[0])
			var hw: float = menu.height_within(r[0])
			if JsNumber.raw(ww) != JsNumber.raw(float(r[1])) or JsNumber.raw(hw) != JsNumber.raw(float(r[2])):
				bad += 1
				if bad <= 3:
					check_bits(ww, r[1], "%s: widthWithin(%s)" % [what, r[0]])
					check_bits(hw, r[2], "%s: heightWithin(%s)" % [what, r[0]])
		check_eq(bad, 0, "%s: rooms" % what)
		for l: Array in c["layouts"]:
			menu.layout(l[0], l[1], l[2])
			var at: String = "%s, layout(%s, %s, %s)" % [what, l[0], l[1], l[2]]
			check_eq(menu.columns, l[3], "%s: columns" % at)
			_check_rows(menu, l[4], at)
		menu.free()


func test_options_place_over_a_grid_of_views() -> void:
	var cases: Array = Fixtures.load("layout/options_place")
	for c: Dictionary in cases:
		var n: int = int(c["n"])
		var menu: Menu = Menu.new(_items(n), 160, 18, 6)
		var widths: Array = c["widths"]
		var heights: Array = c["heights"]
		var places: Array = c["places"]
		var width_within: Callable = func(room: float) -> float: return menu.width_within(room)
		var height_within: Callable = func(room: float) -> float: return menu.height_within(room)
		var i: int = 0
		var bad: int = 0
		var hidden: int = 0
		for w: float in widths:
			for h: float in heights:
				var p: OptionsLayout.OptionsPlace = OptionsLayout.options_place(w, h, width_within, height_within)
				var want: Array = places[i]
				i += 1
				hidden += 1 if want[2] == null else 0
				var same: bool = JsNumber.raw(p.top) == JsNumber.raw(float(want[0])) \
					and JsNumber.raw(p.room) == JsNumber.raw(float(want[1])) \
					and ((p.heading_y == null and want[2] == null) or (p.heading_y != null and want[2] != null \
						and JsNumber.raw(float(p.heading_y)) == JsNumber.raw(float(want[2]))))
				if not same:
					bad += 1
					if bad <= 5:
						check(false, "%d rows in %s x %s: got [%s, %s, %s], want %s" % [n, w, h, p.top, p.room, p.heading_y, want])
		check_eq(i, places.size(), "%d rows: views" % n)
		check_eq(bad, 0, "%d rows: of %d views" % [n, places.size()])
		if n == 12:
			check(hidden > 0, "the grid reaches the views where the heading makes way")
		menu.free()

# --- What the widgets paint (an SvGraphics' fills against PIXI's Graphics' fill instructions) --------------------------

func _check_fills(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.fills.size(), want.size(), "%s: fills" % what)
	for k: int in mini(g.fills.size(), want.size()):
		var f: SvGraphics.Fill = g.fills[k]
		var w: Array = want[k]
		check_bits(f.color, w[0], "%s: fill %d colour" % [what, k])
		check_bits(f.alpha, w[1], "%s: fill %d alpha" % [what, k])
		var rects: Array = w[2]
		check_eq(f.shapes.size(), rects.size(), "%s: fill %d rects" % [what, k])
		for j: int in mini(f.shapes.size(), rects.size()):
			var r: SvGraphics.RectShape = f.shapes[j]
			var rw: Array = rects[j]
			var got: Array[float] = [r.x, r.y, r.w, r.h]
			for i: int in 4:
				check_bits(got[i], rw[i], "%s: fill %d rect %d [%d]" % [what, k, j, i])


func test_retro_and_paper_card_paint_what_pixi_records() -> void:
	var f: Dictionary = Fixtures.load("layout/paint")
	var cases: Array = f["cases"]
	for c: Array in cases:
		var call: String = c[0]
		var a: Array = c[1]
		var g: SvGraphics = SvGraphics.new()
		var what: String = "%s%s" % [call, str(a)]
		match call:
			"paint_button":
				# An earlier fill, which paint_button clears first.
				g.rect(1, 1, 1, 1).fill(0x123456)
				Retro.paint_button(g, a[0], a[1], a[2], a[3], a[4], a[5], a[6])
			"frame_rect":
				Retro.frame_rect(g, a[0], a[1], a[2], a[3], a[4], a[5])
			"retro_box":
				if a.size() == 4:
					Retro.retro_box(g, a[0], a[1], a[2], a[3])
				else:
					Retro.retro_box(g, a[0], a[1], a[2], a[3], a[4], a[5], a[6])
			"draw_paper_card":
				g.rect(1, 1, 1, 1).fill(0x123456)
				PaperCard.draw_paper_card(g, a[0], a[1], a[2], a[3], a[4], a[5])
			_:
				check(false, "unknown call %s" % call)
		_check_fills(g, c[2], what)
		g.free()
	check(cases.size() >= 50, "only %d cases" % cases.size())
	for b: Array in f["buttons"]:
		var button: PaperCard.CardButton = PaperCard.CardButton.new(b[0], "#1c1626")
		var size: Dictionary = button.place(b[1], b[2], Retro.C.orange, "#8a3a00")
		var what: String = "CardButton %s" % b[0]
		check_bits(button.caption_width, b[3], "%s: caption width" % what)
		check_bits(size["w"], b[4], "%s: w" % what)
		check_bits(size["h"], b[5], "%s: h" % what)
		var caption: PixelText = button.get_child(1)
		check_bits(caption.position.x, b[6], "%s: caption x" % what)
		check_bits(caption.position.y, b[7], "%s: caption y" % what)
		_check_fills(button.get_child(0) as SvGraphics, b[8], what)
		button.free()


## SvGraphics' own path rules (PIXI 8's GraphicsContext): a fill paints only the rects added since the last fill, rects
## never filled are not drawn, a fill of an empty path paints nothing, clear empties everything; and the colour a fill
## is drawn with (_draw, which headless never calls): the number's bits 16, 8 and 0, the fill's alpha as the byte PIXI's
## batcher packs (the product cut).
func test_sv_graphics_paths_and_colours() -> void:
	var g: SvGraphics = SvGraphics.new()
	g.rect(0, 0, 4, 4).rect(1, 1, 2, 2).fill(0x3a1050, 0.55)
	g.fill(0xffffff)
	g.rect(5, 5, 1, 1)
	check_eq(g.fills.size(), 1, "one fill: the empty path's paints nothing")
	check_eq(g.fills[0].shapes.size(), 2, "both rects of the path")
	g.fill(0x00ff00)
	check_eq(g.fills.size(), 2, "the rect waiting for its fill")
	check_eq(g.fills[1].shapes.size(), 1, "only the rect added since the last fill")
	check_bits(g.fills[1].shapes[0].x, 5)
	g.clear()
	check_eq(g.fills.size(), 0, "clear empties the fills")
	g.rect(0, 0, 1, 1).clear().fill(0xff0000)
	check_eq(g.fills.size(), 0, "and the current path")
	var c: Color = SvGraphics.to_color(0x3a1050, 0.55)
	check_eq([c.r8, c.g8, c.b8], [0x3a, 0x10, 0x50], "red, green, blue")
	# PIXI's batcher packs the alpha as a byte, the product cut (0.55 * 255 = 140.25 -> 140; 0.9 -> 229, not 230).
	check_eq(c.a8, 140, "alpha: PIXI's byte")
	check_eq(SvGraphics.to_color(0, 0.9).a8, 229, "alpha 0.9: 229")
	check_eq(SvGraphics.to_color(0, 0.94).a8, 239, "alpha 0.94: 239")
	var paper: Color = SvGraphics.to_color(PaperCard.PAPER, 1.0)
	check_eq([paper.r8, paper.g8, paper.b8, paper.a8], [0xf3, 0xec, 0xd8, 255], "PAPER")
	g.free()


func test_hunger_color_over_a_grid() -> void:
	var cases: Array = Fixtures.load("layout/paint")["hunger"]
	for c: Array in cases:
		check_bits(Retro.hunger_color(c[0]), c[1], "hungerColor(%s)" % JsNumber.to_str(c[0]))
	check(cases.size() > 200, "only %d cases" % cases.size())


func test_text_w_and_text_h_measure_a_pixel_text_and_a_bold_text() -> void:
	var t: PixelText = PixelText.new("COUCH", {"scale": 2})
	var bold: PaperCard.BoldText = PaperCard.BoldText.new("COUCH", PaperCard.INK, 2)
	check_bits(PaperCard.text_w(t), t.text_width)
	check_bits(PaperCard.text_h(t), t.text_height)
	check_bits(PaperCard.text_w(bold), t.text_width + 1, "the text and its copy 1 px right")
	check_bits(PaperCard.text_h(bold), t.text_height)
	check_eq(bold.get_child_count(), 2)
	check_bits((bold.get_child(1) as PixelText).position.x, 1)
	t.free()
	bold.free()

# --- The screens on a Game ---------------------------------------------------------------------------------------------

func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	return Game.new()


func _end(game: Game) -> void:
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


## OPTIONS as the full game builds it (the dump's actions; the story's rows of src/ui/screens/story/storyOptions.ts:
## DIFFICULTY and TEXT under the sound rows, LEVELS (REPLAY) and WONDERS BOOK under CONTROLS).
static func full_options_actions() -> Dictionary:
	var noop: Callable = func() -> void: pass
	var settings: Array[Menu.MenuItem] = [
		Menu.item(func() -> String: return "KNIGHT (MEDIUM)", noop, Retro.C.orange),
		Menu.item(func() -> String: return "TEXT: %s" % "NORMAL", noop, Retro.C.cyan),
	]
	var screens: Array[Menu.MenuItem] = [
		Menu.item("LEVELS (REPLAY)", noop, Retro.C.yellow),
		Menu.item("WONDERS BOOK", noop, Retro.C.pink),
	]
	return {
		"toggle_sound": noop,
		"muted": func() -> bool: return false,
		"music": func() -> float: return 0.7,
		"cycle_music": noop,
		"sounds": func() -> float: return 0.7,
		"cycle_sounds": noop,
		"controls": noop,
		"new_art": func() -> bool: return true,
		"toggle_art": noop,
		"world_look": func() -> String: return "flat",
		"cycle_world": noop,
		"landscape": func() -> bool: return true,
		"toggle_landscape": noop,
		"back": noop,
		"settings": settings,
		"screens": screens,
	}


static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


func _check_frame(name: String, menu: Menu, heading: PixelText, text: PixelText, want: Dictionary) -> void:
	var at: String = "%s at %s x %s" % [name, want["w"], want["h"]]
	var rows: Array = want["rows"]
	if menu == null:
		check_eq(rows.size(), 0, "%s: no rows" % at)
	else:
		check_eq(menu.rows.size(), rows.size(), "%s: rows" % at)
		for k: int in mini(menu.rows.size(), rows.size()):
			var r: SvMenuButton = menu.rows[k]
			var w: Array = rows[k]
			var row: String = "%s, row %d" % [at, k]
			check_bits(r.box_x, w[0], "%s: boxX" % row)
			check_bits(r.box_y, w[1], "%s: boxY" % row)
			check_bits(r.box_w, w[2], "%s: boxW" % row)
			check_bits(r.box_h, w[3], "%s: boxH" % row)
			check_eq(_text_of(r.text), w[4], "%s: label" % row)
			check_eq(r.text.style["color"], w[5], "%s: colour" % row)
			check_bits(r.text.position.x, w[6], "%s: label x" % row)
			check_bits(r.text.position.y, w[7], "%s: label y" % row)
	var hw: Array = want["heading"]
	check_bits(heading.position.x, hw[0], "%s: heading x" % at)
	check_bits(heading.position.y, hw[1], "%s: heading y" % at)
	check_eq(heading.visible, hw[2], "%s: heading visible" % at)
	var tw: Variant = want["text"]
	if tw == null:
		check(text == null, "%s: no text" % at)
		return
	var t: Array = tw
	check_bits(text.position.x, t[0], "%s: text x" % at)
	check_bits(text.position.y, t[1], "%s: text y" % at)
	check_eq(_text_of(text), t[2], "%s: text" % at)
	check_bits(text.text_width, t[3], "%s: text width" % at)
	check_bits(text.text_height, t[4], "%s: text height" % at)


func test_the_screens_laid_out_as_the_ts_lays_them_out() -> void:
	var game: Game = _begin()
	var cases: Array = Fixtures.load("layout/screens")
	var noop: Callable = func() -> void: pass
	var options: OptionsScene = OptionsScene.new(game, full_options_actions())
	var story: ControlsScene = ControlsScene.new(game, noop, "story")
	var walk: ControlsScene = ControlsScene.new(game, noop, "walk")
	var confirm: ConfirmScene = ConfirmScene.new(game, "QUIT TO TITLE?", "YOUR PROGRESS IN THIS SCENE IS LOST.",
		{"yes": noop, "no": noop})
	var goodbye: GoodbyeScene = GoodbyeScene.new(game, noop)
	var built: Dictionary[String, Overlay] = {"options": options, "controls-story": story, "controls-walk": walk,
		"confirm": confirm, "goodbye": goodbye}
	check_eq(cases.size(), built.size(), "screens in the fixture")
	var frames: int = 0
	for c: Dictionary in cases:
		var name: String = c["name"]
		var scene: Overlay = built.get(name)
		check(scene != null, "a screen named %s" % name)
		if scene == null:
			continue
		for f: Dictionary in c["frames"]:
			scene.resize(f["w"], f["h"])
			frames += 1
			match name:
				"options":
					_check_frame(name, options.menu, options.heading, null, f)
				"controls-story", "controls-walk":
					var cs: ControlsScene = scene
					_check_frame(name, cs.menu, cs.heading, cs.help, f)
				"confirm":
					_check_frame(name, confirm.menu, confirm.heading, confirm.text, f)
				"goodbye":
					_check_frame(name, null, goodbye.heading, goodbye.text, f)
	check(frames >= 60, "only %d frames" % frames)
	for s: Overlay in built.values():
		s.root.free()
	_end(game)
