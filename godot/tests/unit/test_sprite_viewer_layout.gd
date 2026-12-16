extends TestCase
## Port of tests/spriteViewerLayout.test.ts: the portrait sprite viewer's frame layout (SpriteViewerScene.
## sprite_viewer_layout, godot/src/ui/screens/sprite_viewer_scene.gd). Each it() as a test_* method (the it.each's three
## views in one method).
##
## Godot-only, against the TS (fixtures viewer/*, scripts/godot/dump/viewer.dump.ts): the layout over a grid of views,
## rows and frame sizes; and the scene itself built on a Game headless (as test_screens.gd does), for six characters
## (Zampano, the first 120 px man, the blind Doge, Bagnaskiz, the cat, the Professor), resized through upright and
## sideways views (and two of a fractional width, where a heading placed from its scale read back as a float32 lands a
## pixel off): the background, the title, the eight headings, the action labels and every cell placed and scaled as
## the TS places them, each text's words, colour and outline as the TS writes them, and, with the characters' art
## registered (Build.ensure_characters, as main.ts calls it before it opens the viewer), every cell's anchor and the
## frame it shows after updates of 1/60 s.

const COLS: int = 8
const SCRATCH: String = "user://test-storage/sprite-viewer/"
const DT: float = 1.0 / 60.0

# --- describe('portrait sprite viewer frame layout') ----------------------------------------------------------------

## it.each([[192, 312], [216, 400], [270, 600]])('fits twelve complete 40px rows and all eight headings at %s × %s')
func test_fits_twelve_complete_40px_rows_and_all_eight_headings() -> void:
	for size: Array in [[192, 312], [216, 400], [270, 600]]:
		var width: float = size[0]
		var height: float = size[1]
		var at: String = "at %s x %s" % [JsNumber.to_str(width), JsNumber.to_str(height)]
		var layout: SpriteViewerScene.Layout = SpriteViewerScene.sprite_viewer_layout(width, height, 12, 40, 40)
		var margin: float = layout.margin
		var label_width: float = layout.label_width
		var top: float = layout.top
		var column_width: float = layout.column_width
		var row_height: float = layout.row_height
		var scale: float = layout.scale
		# boxes: [left, top, right, bottom] of each frame.
		var boxes: Array[PackedFloat64Array] = []
		for row: int in 12:
			for col: int in COLS:
				var x: float = margin + label_width + col * column_width + (column_width - 40 * scale) / 2
				var y: float = top + row * row_height + (row_height - 40 * scale) / 2
				var left: float = JsMath.round(x + 20 * scale) - 20 * scale
				var frame_top: float = JsMath.round(y + 36 * scale) - 36 * scale
				var box: PackedFloat64Array = [left, frame_top, left + 40 * scale, frame_top + 40 * scale]
				var where: String = "%s, row %d, col %d" % [at, row, col]
				check(box[0] >= margin + label_width, "%s: left %s" % [where, JsNumber.to_str(box[0])])
				check(box[1] >= top, "%s: top %s" % [where, JsNumber.to_str(box[1])])
				check(box[2] <= width - margin, "%s: right %s" % [where, JsNumber.to_str(box[2])])
				check(box[3] <= height - margin, "%s: bottom %s" % [where, JsNumber.to_str(box[3])])
				if col:
					check(box[0] > boxes[boxes.size() - 1][2], "%s: clear of the frame on its left" % where)
				if row:
					check(box[1] > boxes[(row - 1) * COLS + col][3], "%s: clear of the frame above" % where)
				boxes.push_back(box)
		check_eq(COLS, SpriteViewerScene.SPRITE_VIEW_DIRS.size(), "eight facings")
		check_eq(COLS, 8)
		check_eq(boxes.size(), 12 * COLS, "%s: every frame" % at)


func test_recomputes_frame_scale_when_the_game_viewport_changes() -> void:
	var compact: SpriteViewerScene.Layout = SpriteViewerScene.sprite_viewer_layout(192, 312, 12, 40, 40)
	var tall: SpriteViewerScene.Layout = SpriteViewerScene.sprite_viewer_layout(216, 500, 12, 40, 40)
	check(tall.scale > compact.scale, "scale %s > %s" % [JsNumber.to_str(tall.scale), JsNumber.to_str(compact.scale)])
	check(tall.row_height > compact.row_height, "row height %s > %s" % [JsNumber.to_str(tall.row_height),
		JsNumber.to_str(compact.row_height)])

# --- Godot-only: against the TS ---------------------------------------------------------------------------------------

## The facings are DIRS8's, clockwise from the back view.
func test_the_facings_are_the_eight_directions_in_order() -> void:
	check_eq(SpriteViewerScene.SPRITE_VIEW_DIRS, SvProjection.DIRS8)
	check_eq(SpriteViewerScene.SPRITE_VIEW_DIRS, ["N", "NE", "E", "SE", "S", "SW", "W", "NW"] as Array[String])


## spriteViewerLayout over views from 0 x 0 to 1000 x 2000, 0 to 12 rows and three frame sizes, bit for bit.
func test_the_layout_over_a_grid_as_the_ts() -> void:
	var f: Dictionary = Fixtures.load("viewer/layout_grid")
	var widths: Array = f["widths"]
	var heights: Array = f["heights"]
	var n: int = 0
	for c: Array in f["cases"]:
		var rows: float = c[0]
		var frame_w: float = c[1]
		var frame_h: float = c[2]
		var want: Array = c[3]
		var k: int = 0
		for w: float in widths:
			for h: float in heights:
				var l: SpriteViewerScene.Layout = SpriteViewerScene.sprite_viewer_layout(w, h, rows, frame_w, frame_h)
				var what: String = "%s x %s, %s rows of %s x %s" % [JsNumber.to_str(w), JsNumber.to_str(h), JsNumber.to_str(rows),
					JsNumber.to_str(frame_w), JsNumber.to_str(frame_h)]
				check_bits(l.margin, f["margin"], "%s: margin" % what)
				check_bits(l.label_width, f["labelWidth"], "%s: label width" % what)
				check_bits(l.top, f["top"], "%s: top" % what)
				check_bits(l.column_width, want[k][0], "%s: column width" % what)
				check_bits(l.row_height, want[k][1], "%s: row height" % what)
				check_bits(l.scale, want[k][2], "%s: scale" % what)
				k += 1
				n += 1
		check_eq(k, want.size(), "every view of the case")
	check(n >= 2000, "only %d layouts" % n)


## A Game built headless outside the tree, its storage in a scratch folder (as test_screens.gd's).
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


## The scene built on a Game, as the TS builds it: its kind and flags, its pieces in the TS's order (the title, the
## eight headings, then each action's label followed by its eight cells), and each view of the fixture laid out as the
## TS lays it out (positions, scales and the texts' sizes bit for bit).
func test_the_scene_laid_out_as_the_ts_lays_it_out() -> void:
	var game: Game = _begin()
	var cases: Array = Fixtures.load("viewer/scenes")
	check(cases.size() >= 4, "only %d characters" % cases.size())
	var frames: int = 0
	for c: Dictionary in cases:
		var key: String = c["key"]
		check(Manifest.CHARACTERS.has(key), "%s is a character" % key)
		if not Manifest.CHARACTERS.has(key):
			continue
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		# As main.ts opens the viewer: the character's art first.
		Build.ensure_characters([key])
		var anims: Array = c["anims"]
		check_eq(def.anims.keys(), anims, "%s: the actions in the TS's order" % key)
		check_bits(def.frame_w, c["frameW"], "%s: frame width" % key)
		check_bits(def.frame_h, c["frameH"], "%s: frame height" % key)
		check_bits(def.anchor_x, c["anchorX"], "%s: anchor x" % key)
		check_bits(def.anchor_y, c["anchorY"], "%s: anchor y" % key)
		var scene: SpriteViewerScene = SpriteViewerScene.new(game, key)
		check_eq(scene.kind, "SpriteViewerScene")
		check(scene.pauses_below, "%s: pauses what is below" % key)
		check_eq(scene._labels.size(), anims.size(), "%s: a label per action" % key)
		check_eq(scene._headings.size(), 8, "%s: eight headings" % key)
		check_eq(scene._cells.size(), anims.size() * 8, "%s: a cell per action and facing" % key)
		# The display tree in the TS's order: background, title, headings, then each label and its row of cells.
		var order: Array[Node] = [scene._background, scene._title]
		order.append_array(scene._headings)
		for row: int in scene._labels.size():
			order.append(scene._labels[row])
			for col: int in 8:
				var cell: SpriteViewerScene.Cell = scene._cells[row * 8 + col]
				check_eq([cell.anim, cell.dir, cell.row, cell.col], [anims[row], SvProjection.DIRS8[col], row, col],
					"%s: cell %d" % [key, row * 8 + col])
				order.append(cell.sprite)
		check_eq(scene.root.get_children(), order, "%s: the display tree" % key)
		check_eq(scene._title.content, [{"text": key.to_upper()}], "%s: the title" % key)
		# What each text says, in what colour and outline, as the TS writes it.
		var texts: Dictionary = c["texts"]
		check_eq(_text_of(scene._title), texts["title"], "%s: the title's text" % key)
		var heading_texts: Array = texts["headings"]
		check_eq(scene._headings.size(), heading_texts.size(), "%s: the headings' texts" % key)
		for col: int in mini(heading_texts.size(), scene._headings.size()):
			check_eq(_text_of(scene._headings[col]), heading_texts[col], "%s: heading %d's text" % [key, col])
		var label_texts: Array = texts["labels"]
		check_eq(scene._labels.size(), label_texts.size(), "%s: the labels' texts" % key)
		for row: int in mini(label_texts.size(), scene._labels.size()):
			check_eq(_text_of(scene._labels[row]), label_texts[row], "%s: label %d's text" % [key, row])
		for f: Dictionary in c["frames"]:
			scene.resize(f["w"], f["h"])
			_check_frame(scene, f)
			frames += 1
		scene.root.free()
	check(frames >= 40, "only %d views" % frames)
	_end(game)


## A PixelText as the fixture writes it: [what it says (its spans' text, joined), its colour, its outline].
static func _text_of(p: PixelText) -> Array:
	var said: String = ""
	for span: Dictionary in p.content:
		said += str(span["text"])
	return [said, p.style["color"], p.style["outline"]]


func _check_frame(scene: SpriteViewerScene, f: Dictionary) -> void:
	var what: String = "%s at %s x %s" % [scene.key, JsNumber.to_str(f["w"]), JsNumber.to_str(f["h"])]
	var l: Array = f["layout"]
	var layout: SpriteViewerScene.Layout = SpriteViewerScene.sprite_viewer_layout(f["w"], f["h"], scene._labels.size(),
		Manifest.CHARACTERS[scene.key].frame_w, Manifest.CHARACTERS[scene.key].frame_h)
	check_eq([layout.margin, layout.label_width, layout.top, layout.column_width, layout.row_height, layout.scale], l,
		"%s: layout" % what)
	# The background: one fill of the whole view.
	var fills: Array = f["background"]
	check_eq(scene._background.fills.size(), fills.size(), "%s: background fills" % what)
	for k: int in mini(fills.size(), scene._background.fills.size()):
		var got: SvGraphics.Fill = scene._background.fills[k]
		var want: Array = fills[k]
		check_bits(got.color, want[0], "%s: background colour" % what)
		check_bits(got.alpha, want[1], "%s: background alpha" % what)
		var rects: Array = []
		for s: SvGraphics.RectShape in got.shapes:
			rects.append([s.x, s.y, s.w, s.h])
		check_eq(rects, want[2], "%s: background rects" % what)
	# A node's position and scale are float32 (Godot's Vector2): the TS's doubles as they land there (JsMath.fround);
	# the positions are whole pixels, the scales the layout's (compared bit for bit above).
	var t: Array = f["title"]
	check_eq([scene._title.position.x, scene._title.position.y, scene._title.scale.x, scene._title.scale.y,
		scene._title.canvas_width], [t[0], t[1], JsMath.fround(t[2]), JsMath.fround(t[3]), t[4]], "%s: title" % what)
	var headings: Array = f["headings"]
	for col: int in headings.size():
		var p: PixelText = scene._headings[col]
		var hw: Array = headings[col]
		check_eq([p.position.x, p.position.y, p.scale.x, p.canvas_width], [hw[0], hw[1], JsMath.fround(hw[2]), hw[3]],
			"%s: heading %d" % [what, col])
		check_bits(p.scale.y, p.scale.x, "%s: heading %d scaled evenly" % [what, col])
	var labels: Array = f["labels"]
	for row: int in labels.size():
		var p: PixelText = scene._labels[row]
		check_eq([p.position.x, p.position.y, p.canvas_height], labels[row], "%s: label %d" % [what, row])
	var cells: Array = f["cells"]
	check_eq(cells.size(), scene._cells.size(), "%s: cells" % what)
	for k: int in mini(cells.size(), scene._cells.size()):
		var s: Sprite2D = scene._cells[k].sprite
		var cw: Array = cells[k]
		check_eq([s.position.x, s.position.y, s.scale.x], [cw[0], cw[1], JsMath.fround(cw[2])], "%s: cell %d" % [what, k])
		check_bits(s.scale.y, s.scale.x, "%s: cell %d scaled evenly" % [what, k])
		check(not s.centered, "%s: cell %d drawn from its top-left, less the anchor" % [what, k])


## With the characters' art registered (Build.ensure_characters, as main.ts calls it): every cell's anchor (PIXI's
## anchor times its texture's size: the Sprite2D's offset, negated) and the frame each shows after updates of 1/60 s
## (the fixture's counts, cumulative), as the TS shows them.
func test_every_cell_shows_the_ts_frame_and_anchor() -> void:
	var game: Game = _begin()
	var cases: Array = Fixtures.load("viewer/scenes")
	var checked: int = 0
	for c: Dictionary in cases:
		var key: String = c["key"]
		if not Manifest.CHARACTERS.has(key):
			check(false, "%s is a character" % key)
			continue
		Build.ensure_characters([key])
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		var first: String = Manifest.texture_name(key, def.anims.keys()[0], "N", 0)
		check(Textures.textures.has(first), "%s's art registered (%s; npm run godot:prepare copies the art)" % [key, first])
		if not Textures.textures.has(first):
			continue
		var scene: SpriteViewerScene = SpriteViewerScene.new(game, key)
		var anchors: Array = c["anchors"]
		check_eq(anchors.size(), scene._cells.size(), "%s: anchors" % key)
		for k: int in mini(anchors.size(), scene._cells.size()):
			var s: Sprite2D = scene._cells[k].sprite
			check_eq([-s.offset.x, -s.offset.y], anchors[k], "%s: cell %d's anchor" % [key, k])
		for st: Array in c["steps"]:
			var n: int = int(st[0])
			for k: int in n:
				scene.update(DT)
			var want: Array = st[1]
			var shown: Array = []
			for cell: SpriteViewerScene.Cell in scene._cells:
				shown.append(float(_frame_shown(key, cell)))
			check_eq(shown, want, "%s: the frames shown after %d more steps" % [key, n])
		scene.root.free()
		checked += 1
	check_eq(checked, cases.size(), "every character's frames and anchors compared")
	_end(game)


## The frame index whose registered texture the cell's sprite shows (-1: none).
static func _frame_shown(key: String, cell: SpriteViewerScene.Cell) -> int:
	var def: Manifest.AnimDef = Manifest.CHARACTERS[key].anims[cell.anim]
	for f: int in def.frames:
		var name: String = Manifest.texture_name(key, cell.anim, cell.dir, f)
		if Textures.textures.has(name) and cell.sprite.texture == Textures.textures.get_tex(name).texture:
			return f
	return -1


## Android Back and Escape: nothing without `on_back` (the TS viewer has no back and reads no input), `on_back` with
## it (the DEBUG menu's SPRITES list).
func test_back_does_nothing_unless_the_viewer_has_a_way_back() -> void:
	var game: Game = _begin()
	var scene: SpriteViewerScene = SpriteViewerScene.new(game, "cat")
	scene.back()
	game.input.trigger("back")
	scene.update(DT)
	check_bits(scene._time, DT, "the clock ran: Escape is not read")
	var backs: Array[int] = [0]
	scene.on_back = func() -> void: backs[0] += 1
	scene.back()
	check_eq(backs[0], 1, "Back calls on_back")
	game.input.update(DT)
	game.input.trigger("back")
	scene.update(DT)
	check_eq(backs[0], 2, "Escape too")
	check_bits(scene._time, DT, "and the clock does not run on that step")
	scene.root.free()
	_end(game)
