## Port of src/core/render/text/pixelText.ts
## Crisp pixel text with retro effects (outline, glow, drop shadow, per-span colors, justify).
## The text is baked into a small canvas texture and only re-rendered when it changes.
##
## The TS bakes into an HTML canvas shown by a PIXI Sprite; here the canvas is a Canvas2D (godot/src/port/canvas2d.gd:
## Chromium's compositing to the byte), its pixels (getImageData's, not premultiplied) an ImageTexture drawn in
## `_draw()` at minus the pivot. The node's position is the TS sprite's position; `pivot_x`, `pivot_y` are the TS
## sprite's pivot (PIXI's `pivot`: the local point drawn at the position, scaled and rotated about). The texture is the
## whole canvas (the TS texture follows the canvas's size: `dynamic`), so what PIXI calls the sprite's width and height
## is `canvas_width` x `canvas_height` times the node's scale. Redrawn (`queue_redraw`) only when the text, the style
## or the origin changes.
##
## Style: a Dictionary with the TS PixelTextStyle's keys in snake_case (`color, scale, outline, outline_width, glow,
## glow_alpha, shadow, align, max_width, line_gap, letter_spacing, justify_last`, and `snug`, not the TS's); colours are the TS CSS strings, null
## for none, `glow` may be "self". An unknown key logs an error (a TS type error). Content: a String or an Array of
## span Dictionaries `{"text": String, "color": String}` (`color` absent or null: the style's colour).
##
## Renamed (GDScript names): `setText`, `setStyle`, `setOrigin`, `layoutLines`, `textWidth`, `textHeight`,
## `DEFAULT_TEXT_STYLE` are `set_text`, `set_style`, `set_origin`, `layout_lines`, `text_width`, `text_height`,
## `DEFAULT_TEXT_STYLE`; the private `st`, `originX`, `originY`, `redraw`, `updatePivot` are `_st`, `_origin_x`,
## `_origin_y`, `_redraw`, `_update_pivot`; the private `pad` is the read-only `pad`; `content` is public (the brief:
## scripts read `menu.rows[k].text.content`). The module's `tintCache`, `tintedGlyph`, `toSpans`, `sameSpans` are the
## statics `_tint_cache`, `_tinted_glyph`, `_to_spans`, `_same_spans`; the redraw's closure `draw` is `_paint_pass`
## (CanvasItem has `_draw`). PIXI's `pivot` is `pivot_x`, `pivot_y`; the TS's `canvas` is `canvas` (a Canvas2D), its
## size `canvas_width`, `canvas_height`; `source.resize` is `_resize_source`; `destroy` is the owner's `queue_free`.
## `setOrigin(ox, oy = ox)`: `oy` NAN stands for the omitted argument.
class_name PixelText
extends Node2D

## The TS DEFAULT_TEXT_STYLE (PixelTextStyle's fields, in its order).
const DEFAULT_TEXT_STYLE: Dictionary = {
	"color": "#ffffff",
	## Integer upscale of the 8px font.
	"scale": 1.0,
	"outline": null,
	"outline_width": 1.0,
	## Glow color (null = none).
	"glow": null,
	"glow_alpha": 0.35,
	"shadow": null,
	"align": "left",
	## Wrap width in px (0 = no wrap).
	"max_width": 0.0,
	"line_gap": 2.0,
	"letter_spacing": 0.0,
	## With align 'justify': also stretch the last line of each paragraph (the video does).
	"justify_last": false,
	## Not the TS's: the letters set close, by their shapes (PixelFont.snug_step), for a word too wide for its room at its size. Left or centred.
	"snug": false,
}

## A character and its colour (the TS `Glyph`).
class Glyph:
	var ch: String
	var color: String

	func _init(p_ch: String, p_color: String) -> void:
		ch = p_ch
		color = p_color

## One laid-out line (the TS `{ line, last }`).
class Line:
	var line: Array[Glyph]
	var last: bool

	func _init(p_line: Array[Glyph], p_last: bool) -> void:
		line = p_line
		last = p_last

## A glyph placed on the canvas (the redraw's `{ g, x, y }`).
class Placed:
	var g: Glyph
	var x: float
	var y: float

	func _init(p_g: Glyph, p_x: float, p_y: float) -> void:
		g = p_g
		x = p_x
		y = p_y

static var _tint_cache: Dictionary[String, Canvas2D] = {}

static func _tinted_glyph(ch: String, color: String, glyph_scale: float) -> Canvas2D:
	var key: String = "%s|%s|%s" % [ch, color, JsNumber.to_str(glyph_scale)]
	var hit: Canvas2D = _tint_cache.get(key)
	if hit != null:
		return hit
	var font: PixelFont = PixelFont.pixel_font()
	# A canvas of advance * scale x cellH * scale: the atlas cell drawn scaled (smoothing off), then a source-in fill.
	var c: Canvas2D = Canvas2D.tinted_mask(font.atlas, font.glyph_x(ch), 0, font.advance, font.cell_h, glyph_scale, color)
	if _tint_cache.size() > 2000:
		_tint_cache.clear()
	_tint_cache[key] = c
	return c

## Splits text into lines of glyphs, honoring '\n' and greedy word wrap.
static func layout_lines(glyphs: Array[Glyph], max_chars: float) -> Array[Line]:
	var out: Array[Line] = []
	var first_para: Array[Glyph] = []
	var paragraphs: Array = [first_para]
	for g: Glyph in glyphs:
		if g.ch == "\n":
			var para_new: Array[Glyph] = []
			paragraphs.push_back(para_new)
		else:
			var tail: Array[Glyph] = paragraphs[paragraphs.size() - 1]
			tail.push_back(g)
	for p: Variant in paragraphs:
		var para: Array[Glyph] = p
		if max_chars <= 0:
			out.push_back(Line.new(para, true))
			continue
		# Words with their glyphs.
		var words: Array = []
		var cur: Array[Glyph] = []
		for g: Glyph in para:
			if g.ch == " ":
				if cur.size():
					words.push_back(cur)
				cur = []
			else:
				cur.push_back(g)
		if cur.size():
			words.push_back(cur)
		var line: Array[Glyph] = []
		var lines: Array = []
		for wv: Variant in words:
			var w: Array[Glyph] = wv
			var needed: float = w.size() if line.size() == 0 else line.size() + 1 + w.size()
			if needed > max_chars and line.size() > 0:
				lines.push_back(line)
				line = []
			if line.size() > 0:
				line.push_back(Glyph.new(" ", w[0].color))
			line.append_array(w)
		lines.push_back(line)
		for k: int in lines.size():
			var l: Array[Glyph] = lines[k]
			out.push_back(Line.new(l, k == lines.size() - 1))
	return out

## The canvas (the TS's HTMLCanvasElement).
var canvas: Canvas2D = Canvas2D.new(1, 1)
## The spans shown (the TS's private `content`).
var content: Array = []
var _st: Dictionary
## The effects' padding around the text body (read-only outside).
var pad: float:
	get:
		return _pad
var _pad: float = 0.0
## Size of the text body (without effect padding).
var text_width: float = 0.0
var text_height: float = 0.0
var _origin_x: float = 0.0
var _origin_y: float = 0.0
## PIXI's pivot: the canvas point drawn at the node's position.
var pivot_x: float = 0.0
var pivot_y: float = 0.0
## The TextureSource's size (pixels: resolution 1), which the canvas follows.
var _source_w: float = 1.0
var _source_h: float = 1.0
## What the canvas holds, as an Image (getImageData's pixels) and the texture drawn.
var baked: Image = null
var _texture: ImageTexture = null

func _init(p_content: Variant = "", p_style: Dictionary = {}) -> void:
	# The TS texture is `dynamic` (the sprite's quad follows the canvas's size): here the texture is remade from the
	# canvas whenever its size changes (`_redraw`).
	_st = PixelText._merged(DEFAULT_TEXT_STYLE, p_style)
	# The TS's `roundPixels = true`: the logical view snaps 2D transforms and vertices to whole pixels
	# (godot/project.godot `rendering/2d/snap/*`, the SubViewport of core/app/game.gd).
	content = PixelText._to_spans(p_content)
	_redraw()

## The style (read-only: set_style makes a new one).
var style: Dictionary:
	get:
		return _st

## The canvas's size in pixels (the texture's).
var canvas_width: float:
	get:
		return canvas.width
var canvas_height: float:
	get:
		return canvas.height

func set_text(p_content: Variant) -> PixelText:
	var spans: Array = PixelText._to_spans(p_content)
	if PixelText._same_spans(spans, content):
		return self
	content = spans
	_redraw()
	return self

func set_style(partial: Dictionary) -> PixelText:
	_st = PixelText._merged(_st, partial)
	_redraw()
	return self

## Where (x, y) sits on the text body: 0,0 = top-left; 0.5,0.5 = center; 1,1 = bottom-right.
func set_origin(ox: float, oy: float = NAN) -> PixelText:
	_origin_x = ox
	_origin_y = ox if is_nan(oy) else oy
	_update_pivot()
	return self

## A `snug` line's letters at scale `s`: where each one's cell starts, the first one's ink at 0, then the line's width (its ink).
static func snug_xs(line: Array[Glyph], s: float) -> Array[float]:
	var font: PixelFont = PixelFont.pixel_font()
	var out: Array[float] = []
	var x: float = -font.ink_columns(line[0].ch)[0] * s if line.size() > 0 else 0.0
	for k: int in line.size():
		out.push_back(x)
		x += font.snug_step(line[k].ch, line[k + 1].ch, s) if k + 1 < line.size() else (font.ink_columns(line[k].ch)[1] + 1) * s
	out.push_back(x)
	return out


func _update_pivot() -> void:
	pivot_x = JsMath.round(_pad + text_width * _origin_x)
	pivot_y = JsMath.round(_pad + text_height * _origin_y)
	queue_redraw()

func _redraw() -> void:
	var font: PixelFont = PixelFont.pixel_font()
	var st: Dictionary = _st
	var s: float = JsMath.max(1.0, JsMath.round(float(st["scale"])))
	var letter_spacing: float = float(st["letter_spacing"])
	var max_width: float = float(st["max_width"])
	var line_gap: float = float(st["line_gap"])
	var align: String = st["align"]
	var adv: float = font.advance * s + letter_spacing
	var line_h: float = font.cell_h * s
	var glyphs: Array[Glyph] = []
	for sp: Variant in content:
		var span: Dictionary = sp
		var span_color: Variant = span.get("color")
		var color: String = span_color if span_color != null else st["color"]
		for ch: String in str(span["text"]):
			glyphs.push_back(Glyph.new(ch, color))
	var max_chars: float = JsMath.max(1.0, floorf((max_width + letter_spacing) / adv)) if max_width > 0 else 0.0
	var lines: Array[Line] = PixelText.layout_lines(glyphs, max_chars)
	# Math.max(0, ...widths)
	var natural_w: float = 0.0
	var snug: bool = st["snug"]
	for l: Line in lines:
		natural_w = JsMath.max(natural_w, PixelText.snug_xs(l.line, s)[-1] if snug else l.line.size() * adv - (letter_spacing if l.line.size() else 0.0))
	var body_w: float = JsMath.max(natural_w, max_width) if align == "justify" and max_width > 0 else natural_w
	var body_h: float = lines.size() * line_h + JsMath.max(0.0, lines.size() - 1) * line_gap
	var glow_r: float = 1.0 if PixelText._truthy(st["glow"]) else 0.0
	var pad_now: float = JsMath.max(float(st["outline_width"]) if PixelText._truthy(st["outline"]) else 0.0, glow_r) \
		+ (1.0 if PixelText._truthy(st["shadow"]) else 0.0)
	_pad = pad_now
	text_width = body_w
	text_height = body_h
	# Canvas sizes are rounded up so growing text (typewriter) rarely reallocates the texture.
	var w: float = JsMath.max(16.0, ceilf((body_w + pad_now * 2) / 16) * 16)
	var h: float = JsMath.max(8.0, ceilf((body_h + pad_now * 2) / 8) * 8)

	# PixiJS uploads on the 'resize' event, before CanvasSource resizes the canvas element. A
	# resize that grows one side and shrinks the other would upload the stale canvas into a
	# smaller texture (GL "offset overflows texture dimensions"), so grow first, then shrink.
	var cw: float = canvas.width
	var chh: float = canvas.height
	if cw < w or chh < h:
		_resize_source(JsMath.max(cw, w), JsMath.max(chh, h))
	if canvas.width > w * 2 or canvas.height > h * 2:
		_resize_source(w, h)
	canvas.clear_rect(0, 0, canvas.width, canvas.height)

	# Glyph positions.
	var placed: Array[Placed] = []
	for li: int in lines.size():
		var line: Array[Glyph] = lines[li].line
		var last: bool = lines[li].last
		var xs: Array[float] = PixelText.snug_xs(line, s) if snug else ([] as Array[float])
		var line_w: float = xs[-1] if snug else line.size() * adv - (letter_spacing if line.size() else 0.0)
		var x: float = 0.0
		var extra_per_gap: Array[float] = []
		if align == "center":
			x = floorf((body_w - line_w) / 2)
		elif align == "right":
			x = body_w - line_w
		elif align == "justify" and (not last or bool(st["justify_last"])):
			var gaps: int = 0
			for g: Glyph in line:
				gaps += 1 if g.ch == " " else 0
			var extra: float = body_w - line_w
			if gaps > 0 and extra > 0:
				for k: int in gaps:
					extra_per_gap.push_back(floorf((extra * (k + 1)) / gaps) - floorf((extra * k) / gaps))
		var gap: int = 0
		var y: float = li * (line_h + line_gap)
		if snug:
			for k: int in line.size():
				if line[k].ch != " ":
					placed.push_back(Placed.new(line[k], pad_now + x + xs[k], pad_now + y))
			continue
		for g: Glyph in line:
			if g.ch != " ":
				placed.push_back(Placed.new(g, pad_now + x, pad_now + y))
			x += adv
			if g.ch == " " and extra_per_gap.size():
				x += extra_per_gap[gap] if gap < extra_per_gap.size() else 0.0
				gap += 1

	if PixelText._truthy(st["glow"]):
		# Soft pixel glow: orthogonal neighbors stronger than diagonals, 1px radius only
		# (a wider glow smears 8px text).
		var glow_color: Variant = null if st["glow"] == "self" else st["glow"]
		var glow_alpha: float = float(st["glow_alpha"])
		for d: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			_paint_pass(placed, s, glow_color, d[0], d[1], glow_alpha * 0.35)
		for d: Array in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
			_paint_pass(placed, s, glow_color, d[0], d[1], glow_alpha * 0.6)
	if PixelText._truthy(st["shadow"]):
		_paint_pass(placed, s, st["shadow"], 1, 1)
	if PixelText._truthy(st["outline"]):
		var ow: float = float(st["outline_width"])
		var dy: float = -ow
		while dy <= ow:
			var dx: float = -ow
			while dx <= ow:
				if dx != 0 or dy != 0:
					_paint_pass(placed, s, st["outline"], dx, dy)
				dx += 1
			dy += 1
	_paint_pass(placed, s, null, 0, 0)
	canvas.global_alpha = 1
	# source.update(): the texture shows the canvas.
	baked = canvas.to_image()
	if _texture != null and _texture.get_width() == baked.get_width() and _texture.get_height() == baked.get_height():
		_texture.update(baked)
	else:
		_texture = ImageTexture.create_from_image(baked)
	_update_pivot()

## The redraw's `draw(color, dx, dy, alpha = 1)`: every placed glyph in `color` (null: its own), offset, at `alpha`.
func _paint_pass(placed: Array[Placed], s: float, color: Variant, dx: float, dy: float, alpha: float = 1.0) -> void:
	canvas.global_alpha = alpha
	for p: Placed in placed:
		canvas.draw_canvas(PixelText._tinted_glyph(p.g.ch, str(color) if color != null else p.g.color, s), p.x + dx, p.y + dy)

## CanvasSource.resize(width, height) at resolution 1 (TextureSource.resize: `width ||= this.width`, the size rounded;
## the canvas element set only when the size changes).
func _resize_source(width_in: float, height_in: float) -> void:
	var nw: float = width_in if width_in != 0 and not is_nan(width_in) else _source_w
	var nh: float = height_in if height_in != 0 and not is_nan(height_in) else _source_h
	var pw: float = JsMath.round(nw)
	var ph: float = JsMath.round(nh)
	_source_w = pw
	_source_h = ph
	if pw == canvas.width and ph == canvas.height:
		return
	canvas.set_size(int(pw), int(ph))

func _draw() -> void:
	if _texture != null:
		draw_texture(_texture, Vector2(-pivot_x, -pivot_y))

## The TS's `{ ...a, ...b }` for styles: a new read-only Dictionary; an unknown key logs an error.
static func _merged(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate()
	for k: Variant in b:
		if not DEFAULT_TEXT_STYLE.has(k):
			push_error("PixelText: unknown style key %s" % str(k))
			continue
		out[k] = b[k]
	out.make_read_only()
	return out

## JS truthiness of a style colour (null and "" are false).
static func _truthy(v: Variant) -> bool:
	return v != null and str(v) != ""

static func _to_spans(c: Variant) -> Array:
	if c is String or c is StringName:
		return [{"text": str(c)}]
	return c

static func _same_spans(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		var x: Dictionary = a[k]
		var y: Dictionary = b[k]
		if str(x["text"]) != str(y["text"]) or x.get("color") != y.get("color"):
			return false
	return true
