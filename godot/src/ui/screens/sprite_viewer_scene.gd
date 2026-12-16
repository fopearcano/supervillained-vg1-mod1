## Port of src/ui/screens/spriteViewerScene.ts
## Debug page: every action playing in all eight facing directions (the owner's first look at the art).
##
## The TS module's `SPRITE_VIEW_DIRS` and `spriteViewerLayout` are the static `SpriteViewerScene.SPRITE_VIEW_DIRS` and
## `sprite_viewer_layout` (pure, tested), the layout's object the inner class `SpriteViewerScene.Layout` (`margin`,
## `label_width`, `top`, `column_width`, `row_height`, `scale`). Renamed (GDScript names): the private `background`,
## `title`, `labels`, `headings`, `cells`, `time` are `_background`, `_title`, `_labels`, `_headings`, `_cells`, `_time`;
## a cell (the TS's `{ sprite, anim, dir, row, col }`) is the inner class `Cell`.
##
## Godot: a PIXI Sprite is a `Sprite2D` with `centered = false` and its anchor as `offset` (godot/CLAUDE.md, rule 9).
## PIXI's Sprite takes its anchor from the first texture's default anchor (a fraction of the texture's size) and keeps
## that fraction when its texture changes, so a cell keeps the fraction of its frame 0 (`Cell.anchor_fx`, `anchor_fy`)
## and puts each new frame's offset at that fraction of the new frame's size. `roundPixels = true` is the logical
## view's own pixel snap (project.godot's `rendering/2d/snap/*`). PIXI's `texture.frame.width` of a PixelText is its
## `canvas_width`, a sprite's `width` (`|scale.x|` times its texture's width) is `absf(<the scale set>) * canvas_width`:
## the double the TS set, not the node's scale read back (a Node2D's scale is float32; PIXI keeps the double).
##
## Godot-only: `on_back`, what Android Back (and Escape) do on the viewer when it is opened from the DEBUG menu's
## SPRITES list (automation/debug_menu.gd: back to the list). The TS viewer has no `back` (Back does nothing on it, as on
## any scene without one) and reads no input: with `on_back` empty, as `?debug=sprites&char=` (--debug=sprites
## --char=<key>) opens it, it behaves so.
class_name SpriteViewerScene
extends SvScene

## Show every runtime facing, clockwise from the back view, including the four diagonals.
const SPRITE_VIEW_DIRS: Array[String] = SvProjection.DIRS8


## What spriteViewerLayout returns (the TS object literal).
class Layout:
	extends RefCounted
	var margin: float
	var label_width: float
	var top: float
	var column_width: float
	var row_height: float
	var scale: float

	func _init(p_margin: float, p_label_width: float, p_top: float, p_column_width: float, p_row_height: float,
			p_scale: float) -> void:
		margin = p_margin
		label_width = p_label_width
		top = p_top
		column_width = p_column_width
		row_height = p_row_height
		scale = p_scale


## One frame on the page: its sprite, the action and facing it plays, its row and column (the TS's cell object), and
## the anchor fraction PIXI's Sprite kept from its first texture.
class Cell:
	extends RefCounted
	var sprite: Sprite2D
	var anim: String
	var dir: String
	var row: int
	var col: int
	var anchor_fx: float
	var anchor_fy: float

	func _init(p_sprite: Sprite2D, p_anim: String, p_dir: String, p_row: int, p_col: int, p_anchor_fx: float,
			p_anchor_fy: float) -> void:
		sprite = p_sprite
		anim = p_anim
		dir = p_dir
		row = p_row
		col = p_col
		anchor_fx = p_anchor_fx
		anchor_fy = p_anchor_fy

	## The TS `sprite.texture = tex`: the frame, drawn with the kept anchor fraction of its size.
	func show_frame(tex: Textures.Tex) -> void:
		sprite.texture = tex.texture
		sprite.offset = Vector2(-anchor_fx * tex.width(), -anchor_fy * tex.height())


## Fit complete frames into a portrait table without overlapping adjacent rows.
static func sprite_viewer_layout(width: float, height: float, rows: float, frame_w: float, frame_h: float) -> Layout:
	var margin: float = 2
	var label_width: float = 44
	var top: float = 28
	var column_width: float = JsMath.max(1.0, (width - margin * 2 - label_width) / SPRITE_VIEW_DIRS.size())
	var row_height: float = JsMath.max(1.0, (height - top - margin) / JsMath.max(1.0, rows))
	# Math.min(1, a, b): JsMath.min twice (JS's min is associative: NaN wins, -0 under +0).
	var scale: float = JsMath.max(0.01, JsMath.min(JsMath.min(1.0, (column_width - 4) / frame_w), (row_height - 2) / frame_h))
	return Layout.new(margin, label_width, top, column_width, row_height, scale)


var game: Game
var key: String
var _background: SvGraphics = SvGraphics.new()
var _title: PixelText
var _labels: Array[PixelText] = []
var _headings: Array[PixelText] = []
var _cells: Array[Cell] = []
var _time: float = 0.0
## Godot-only: Android Back and Escape (see the top); empty: Back does nothing, as in the TS.
var on_back: Callable = Callable()


func _init(p_game: Game, p_key: String) -> void:
	root = Node2D.new()
	pauses_below = true
	kind = "SpriteViewerScene"
	game = p_game
	key = p_key
	var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
	root.add_child(_background)
	_title = PixelText.new(key.to_upper(), {"color": "#ffe23a", "outline": "#000000"})
	root.add_child(_title)
	for dir: String in SPRITE_VIEW_DIRS:
		var heading: PixelText = PixelText.new(dir, {"color": "#ffffff", "outline": "#000000"})
		root.add_child(heading)
		_headings.push_back(heading)
	var row: int = 0
	for anim: String in def.anims:
		var label: PixelText = PixelText.new(anim.to_upper(), {"color": "#ffffff", "outline": "#000000"})
		root.add_child(label)
		_labels.push_back(label)
		var col: int = 0
		for dir: String in SPRITE_VIEW_DIRS:
			var tex: Textures.Tex = Textures.textures.get_tex(Manifest.texture_name(key, anim, dir, 0))
			# new Sprite(texture): its anchor is the texture's default anchor, a fraction of its size (see the top).
			var cell: Cell = Cell.new(Sprite2D.new(), anim, dir, row, col, tex.anchor_x / tex.width(), tex.anchor_y / tex.height())
			cell.sprite.centered = false
			cell.show_frame(tex)
			# sprite.roundPixels = true: the logical view snaps (see the top).
			root.add_child(cell.sprite)
			_cells.push_back(cell)
			col += 1
		row += 1
	resize(game.width, game.height)


func resize(width: float, height: float) -> void:
	var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
	var layout: Layout = SpriteViewerScene.sprite_viewer_layout(width, height, _labels.size(), def.frame_w, def.frame_h)
	var margin: float = layout.margin
	var label_width: float = layout.label_width
	var top: float = layout.top
	var column_width: float = layout.column_width
	var row_height: float = layout.row_height
	var scale: float = layout.scale
	_background.clear().rect(0, 0, width, height).fill(0x3fcf1f)
	var title_scale: float = JsMath.min(1.0, (width - margin * 2) / _title.canvas_width)
	_title.scale = Vector2(title_scale, title_scale)
	_title.position = Vector2(margin, margin)
	for col: int in _headings.size():
		var heading: PixelText = _headings[col]
		# Two-letter diagonal labels still fit the narrowest portrait columns.
		var heading_scale: float = JsMath.min(1.0, (column_width - 2) / heading.canvas_width)
		heading.scale = Vector2(heading_scale, heading_scale)
		var center_x: float = margin + label_width + (col + 0.5) * column_width
		# heading.width: |scale.x| times its texture's width, the scale as the TS set it (the node's scale is float32).
		heading.position = Vector2(JsMath.round(center_x - absf(heading_scale) * heading.canvas_width / 2), 16)
	for row: int in _labels.size():
		var label: PixelText = _labels[row]
		label.position = Vector2(margin, JsMath.round(top + row * row_height + (row_height - absf(label.scale.y) * label.canvas_height) / 2))
	for c: Cell in _cells:
		var left: float = margin + label_width + c.col * column_width + (column_width - def.frame_w * scale) / 2
		var y: float = top + c.row * row_height + (row_height - def.frame_h * scale) / 2
		c.sprite.scale = Vector2(scale, scale)
		c.sprite.position = Vector2(JsMath.round(left + def.anchor_x * scale), JsMath.round(y + def.anchor_y * scale))


func update(dt: float) -> void:
	# Godot-only: Escape does what Android Back does, when the viewer has a way back (see the top).
	if not on_back.is_null() and game.input.consume("back"):
		back()
		return
	_time += dt
	var anims: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS[key].anims
	for c: Cell in _cells:
		var frame: int = AnimationTiming.animation_frame(anims[c.anim], _time, true)
		c.show_frame(Textures.textures.get_tex(Manifest.texture_name(key, c.anim, c.dir, frame)))


## Godot-only: Android Back (see the top).
func back() -> void:
	if not on_back.is_null():
		on_back.call()
