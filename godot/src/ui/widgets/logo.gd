## Port of src/ui/widgets/logo.ts
## The SUPERVILLAINED logo: a bold, narrow 6×7 pixel lettering in the spirit of the game font, so
## the 14-letter title fits on ONE line at double size on a ~200-px-wide phone (186 px), and at
## triple size on wider screens. Drawn once per scale into a canvas texture (crisp, nearest).
##
## The canvas is a Canvas2D (godot/src/port/canvas2d.gd: Chromium's fillRect with globalAlpha to the byte), the texture
## an ImageTexture of its pixels (getImageData's). `LogoStyle` is a Dictionary `{"colors": [top, middle, bottom],
## "outline", "shadow", "glow"}` (CSS strings), in that key order (the cache key joins its values in order, as
## `Object.values` does). The texture holds getImageData's pixels (not premultiplied) drawn with straight alpha, where
## PIXI uploads the premultiplied canvas: the glow's translucent pixels may blend less than one level apart on screen
## (as PixelText's).
##
## Renamed (GDScript names): `logoWidth`, `logoTexture` are `logo_width`, `logo_texture`; the module's `cache` is the
## static `_cache`; the closure `fill` is `_fill`. Added: `logo_image` (the canvas's pixels that `logo_texture` shows,
## not cached: the texture's image is not readable back on every renderer, so the tests read this).
class_name Logo
extends RefCounted

const GLYPHS: Dictionary = {
	"S": [".#####", "##....", "##....", ".####.", "....##", "....##", "#####."],
	"U": ["##..##", "##..##", "##..##", "##..##", "##..##", "##..##", ".####."],
	"P": ["#####.", "##..##", "##..##", "#####.", "##....", "##....", "##...."],
	"E": ["######", "##....", "##....", "#####.", "##....", "##....", "######"],
	"R": ["#####.", "##..##", "##..##", "#####.", "##.##.", "##..##", "##..##"],
	"V": ["##..##", "##..##", "##..##", "##..##", ".####.", ".####.", "..##.."],
	"I": ["####", ".##.", ".##.", ".##.", ".##.", ".##.", "####"],
	"L": ["##....", "##....", "##....", "##....", "##....", "##....", "######"],
	"A": [".####.", "##..##", "##..##", "######", "##..##", "##..##", "##..##"],
	"N": ["##..##", "###.##", "######", "##.###", "##..##", "##..##", "##..##"],
	"D": ["#####.", "##..##", "##..##", "##..##", "##..##", "##..##", "#####."],
	" ": ["...", "...", "...", "...", "...", "...", "..."],
}
const ROWS: int = 7
const GAP: float = 1

## A lit font pixel as a logical-pixel rectangle's corner (the TS `{ x, y, row }`).
class Lit:
	var x: float
	var y: float
	var row: int

	func _init(p_x: float, p_y: float, p_row: int) -> void:
		x = p_x
		y = p_y
		row = p_row

## Width of `text` in font pixels (before scaling).
static func logo_width(text: String) -> float:
	var w: float = 0
	for ch: String in text:
		w += ((GLYPHS[ch] as Array)[0] as String).length() + GAP if GLYPHS.has(ch) else 6 + GAP
	return maxf(0, w - GAP)

static var _cache: Dictionary[String, Texture2D] = {}

## A crisp texture of `text` at an integer `scale`, with outline, drop shadow and soft glow.
static func logo_texture(text: String, scale: float, style: Dictionary) -> Texture2D:
	var parts: PackedStringArray = PackedStringArray()
	for v: Variant in style.values():
		parts.append(",".join(PackedStringArray(v as Array)) if v is Array else str(v))
	var key: String = "%s|%s|%s" % [text, JsNumber.to_str(scale), ",".join(parts)]
	var hit: Texture2D = _cache.get(key)
	if hit != null:
		return hit
	var tex: Texture2D = ImageTexture.create_from_image(Logo.logo_image(text, scale, style))
	_cache[key] = tex
	return tex

## The canvas `logo_texture` draws, as getImageData gives it.
static func logo_image(text: String, scale: float, style: Dictionary) -> Image:
	var pad: float = 3
	var w: float = Logo.logo_width(text) * scale + pad * 2
	var h: float = ROWS * scale + pad * 2 + scale
	var canvas: Canvas2D = Canvas2D.new(int(w), int(h))
	# Collect the lit font pixels as logical-pixel rectangles.
	var rects: Array[Lit] = []
	var cx: float = 0
	for ch: String in text:
		var g: Array = GLYPHS[ch] if GLYPHS.has(ch) else GLYPHS[" "]
		for row: int in g.size():
			var line: String = g[row]
			for col: int in line.length():
				if line[col] == "#":
					rects.push_back(Lit.new(pad + (cx + col) * scale, pad + row * scale, row))
		cx += (g[0] as String).length() + GAP
	var colors: Array = style["colors"]
	Logo._fill(canvas, rects, scale, str(style["glow"]), 2, 0, 0, 0.25)
	Logo._fill(canvas, rects, scale, str(style["shadow"]), 1, 0, scale, 1)
	Logo._fill(canvas, rects, scale, str(style["outline"]), 1, 0, 0, 1)
	canvas.global_alpha = 1
	for r: Lit in rects:
		canvas.fill_style = str(colors[0]) if r.row <= 1 else str(colors[2]) if r.row == ROWS - 1 else str(colors[1])
		canvas.fill_rect(r.x, r.y, scale, scale)
	return canvas.to_image()

static func _fill(canvas: Canvas2D, rects: Array[Lit], scale: float, color: String, grow: float, dx: float, dy: float,
		alpha: float = 1) -> void:
	canvas.global_alpha = alpha
	canvas.fill_style = color
	for r: Lit in rects:
		canvas.fill_rect(r.x - grow + dx, r.y - grow + dy, scale + grow * 2, scale + grow * 2)
