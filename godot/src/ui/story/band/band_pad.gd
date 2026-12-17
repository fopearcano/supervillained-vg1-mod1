## Port of src/ui/story/band/bandPad.ts
## One instrument on the band's page: its drawing, which moves when it is struck (sound or none),
## and its short name; locked, a question mark and the level it waits in. The page lays it out,
## hit-tests it and strikes it.
##
## Godot (a Node2D, the TS Container): `PAPER` lives here (bandPad.ts's; band_page.gd's PaperButton reads
## `BandPad.PAPER`). The TS type PadLoop (`{ on, asked } | null`) is the inner class `PadLoop` or null; LoopPart a
## String. PIXI's `position.set(x, y)` of the pad is `place(x, y)`, which keeps the doubles `pos_x`, `pos_y` (the TS's
## `this.x`, `this.y`, read back by `contains`) and sets the node's position. The private `draw` is `paint` (CanvasItem
## has a `draw` signal); the other privates are `_`-prefixed (`_frame`, `_art`, `_streak`, `_main`, `_part`,
## `_name_text`, `_lock_mark`, `_tag`, `_anim`, `_time`, `_art_scale`, `_drawn`, `_main_texture`, `_make_part`,
## `_place_parts`); the redraw key's `${...}` of a size is `_template` (NaN and the infinities by name, as JS writes
## them). A sprite (PIXI's Sprite with `anchor.set(0.5)`) is the inner `PadSprite`: a Sprite2D showing a
## `Textures.Tex` with its centre at the node's position (`show_tex`: the anchor fraction kept when the texture
## changes, as PIXI keeps it). `BAND_ART.x(frame)` is `BandArt.band_art("x", frame)`. A container's `alpha` is
## `modulate.a`; PIXI's `scale.set(s)` both axes.
class_name BandPad
extends Node2D

## The Book's paper colours (ui/screens/story/book_scene.gd): inks as CSS strings, fills as the TS numbers 0xRRGGBB.
const PAPER: Dictionary = {
	"ink": "#3a2410",
	"head": "#8a2a10",
	"faint": "#a07840",
	"pad": 0xe8d0a0,
	"padOn": 0xd4e4a8,
	"padOut": 0xdcc8a0,
	"edge": 0xa07840,
	"focus": 0x8a2a10,
}


## A pad's state in the funk loop: not playing, playing, dropped out; `asked`: changing on the next beat. (The TS type
## PadLoop's object; null is its `null`.)
class PadLoop:
	extends RefCounted
	var on: bool
	var asked: bool

	func _init(p_on: bool, p_asked: bool) -> void:
		on = p_on
		asked = p_asked


## A PIXI Sprite with `anchor.set(0.5)`: the texture's centre at the node's position, whatever texture it shows.
class PadSprite:
	extends Sprite2D
	## The texture shown (the TS's `sprite.texture`).
	var tex: Textures.Tex

	func _init(t: Textures.Tex) -> void:
		centered = false
		show_tex(t)

	## The TS `sprite.texture = t`: the anchor stays at half the new texture's size.
	func show_tex(t: Textures.Tex) -> void:
		tex = t
		texture = t.texture
		offset = Vector2(-0.5 * t.width(), -0.5 * t.height())


## Size (logical px), set by layout.
var w: float = 60
var h: float = 60
var _frame: SvGraphics = SvGraphics.new()
var _art: Node2D = Node2D.new()
var _streak: SvGraphics = SvGraphics.new()
var _main: PadSprite
## The moving part: the pulley's wheel frames, the pestle, the chalk stub, the rings' frames.
var _part: PadSprite
var _name_text: PixelText
var _lock_mark: PixelText = PixelText.new("?", {"color": PAPER["faint"], "scale": 2.0}).set_origin(0.5)
var _tag: PixelText = PixelText.new("", {"color": PAPER["head"]}).set_origin(0, 0)
var _anim: float = 0.0
var _time: float = 0.0
var _art_scale: float = 1
var focused: bool = false
var loop: PadLoop = null
## The radiator's beat pulse (0-1), set by the page while the loop plays.
var pulse: float = 0.0
var kind: String
var unlocked: bool
## The TS's `this.x`, `this.y` (PIXI's position, doubles): set by `place`.
var pos_x: float = 0.0
var pos_y: float = 0.0


## `locked_label`: the locked pad's line ("LEVEL 3").
func _init(p_kind: String, p_unlocked: bool, short: String, locked_label: String) -> void:
	kind = p_kind
	unlocked = p_unlocked
	_name_text = PixelText.new(short if unlocked else locked_label, {"color": PAPER["ink"] if unlocked else PAPER["faint"]}) \
		.set_origin(0.5, 0)
	_main = PadSprite.new(_main_texture())
	_part = _make_part() if unlocked else null
	_art.add_child(_streak)
	_art.add_child(_main)
	if _part != null:
		_art.add_child(_part)
	add_child(_frame)
	add_child(_art)
	add_child(_lock_mark)
	add_child(_name_text)
	add_child(_tag)
	_art.visible = unlocked
	_lock_mark.visible = not unlocked


## PIXI's `position.set(x, y)`.
func place(x: float, y: float) -> void:
	pos_x = x
	pos_y = y
	position = Vector2(x, y)


func _main_texture() -> Textures.Tex:
	match kind:
		"echo-bucket":
			return BandArt.band_art("bucket")
		"squeak-pulley":
			return BandArt.band_art("pulley", 0)
		"silver-trumpet":
			return BandArt.band_art("trumpet")
		"last-chalk":
			return BandArt.band_art("board")
		"campaign-pot":
			return BandArt.band_art("pot")
		"mail-rings":
			return BandArt.band_art("mail", 0)
		"radiator":
			return BandArt.band_art("radiator")
	# (LoopPart is a closed union in the TS: no other kind reaches here.)
	return Textures.white()


func _make_part() -> PadSprite:
	var tex: Textures.Tex = BandArt.band_art("stub") if kind == "last-chalk" else (BandArt.band_art("pestle") \
		if kind == "campaign-pot" else null)
	if tex == null:
		return null
	var s: PadSprite = PadSprite.new(tex)
	return s


## Lays the pad out at its size: the drawing as big as it fits (1x or 2x), the name under it.
func layout(p_w: float, p_h: float) -> void:
	w = JsMath.round(p_w)
	h = JsMath.round(p_h)
	var label_h: float = 10
	var area_w: float = w - 6
	var area_h: float = h - label_h - 6
	var tw: float = _main.tex.width()
	var th: float = _main.tex.height()
	_art_scale = JsMath.max(1.0, JsMath.min(2.0, floorf(JsMath.min(area_w / tw, area_h / th))))
	_art.scale = Vector2(_art_scale, _art_scale)
	_art.position = Vector2(JsMath.round(w / 2), JsMath.round(3 + area_h / 2))
	_lock_mark.position = Vector2(JsMath.round(w / 2), JsMath.round(3 + area_h / 2))
	_name_text.position = Vector2(JsMath.round(w / 2), h - label_h)
	# A name too wide for the pad is left to the page's caption.
	_name_text.visible = _name_text.text_width <= w - 4
	_tag.position = Vector2(3, 3)
	_place_parts(0)
	paint()


## Inside the pad (the page's coordinates).
func contains(x: float, y: float) -> bool:
	return x >= pos_x and x < pos_x + w and y >= pos_y and y < pos_y + h


## Struck: it moves (even with the sound off).
func hit() -> void:
	if not unlocked:
		return
	_anim = Config.STORY.BAND.PAD_ANIM


var _drawn: String = ""


## The frame, the loop's colour and tag: redrawn only when they change.
func paint() -> void:
	var l: PadLoop = loop
	var blink: bool = l != null and l.asked and JsMath.rem(floorf(_time * 6), 2) == 0
	var key: String = "%sx%s|%s|%s|%s" % [BandPad._template(w), BandPad._template(h), "true" if focused else "false",
		("%s%s" % ["true" if l.on else "false", "true" if l.asked else "false"]) if l != null else "-",
		"true" if blink else "false"]
	if key == _drawn:
		return
	_drawn = key
	var g: SvGraphics = _frame.clear()
	var fill: float = (float(PAPER["padOn"]) if l.on else float(PAPER["padOut"])) if l != null else float(PAPER["pad"])
	g.rect(0, 0, w, h).fill(fill)
	var edge: float = float(PAPER["focus"]) if focused or blink else float(PAPER["edge"])
	var width: float = 2 if focused else 1
	g.rect(0, 0, w, width).fill(edge)
	g.rect(0, h - width, w, width).fill(edge)
	g.rect(0, 0, width, h).fill(edge)
	g.rect(w - width, 0, width, h).fill(edge)
	_art.modulate.a = 0.35 if l != null and not l.on else 1.0
	_tag.set_text(("ON" if l.on else "OUT") if l != null and unlocked else "")


## A number in a template literal (`${x}`) as JS writes it: NaN and the infinities by name (JsJson.number_text writes
## them "null"), any other number as JSON does.
static func _template(x: float) -> String:
	return JsNumber.to_str(x) if is_nan(x) or is_inf(x) else JsJson.number_text(x)


## `Math.floor(x) % 2` as a JS condition (non-zero and not NaN).
static func _odd(x: float) -> bool:
	var r: float = JsMath.rem(floorf(x), 2)
	return r != 0.0 and not is_nan(r)


## The moving parts at progress `p` (0 rest, 0-1 struck).
func _place_parts(p: float) -> void:
	var s: float = JsMath.sin(PI * JsMath.min(1.0, p))
	_main.position = Vector2(0, 0)
	_main.scale = Vector2(1, 1)
	_main.rotation = 0.0
	_streak.clear()
	match kind:
		"echo-bucket":
			# It jumps, and squashes as it lands.
			_main.position.y = -JsMath.round(6 * s)
			var land: float = (p - 0.75) / 0.25 if p > 0.75 else 0.0
			_main.scale = Vector2(1 + 0.12 * JsMath.sin(PI * land), 1 - 0.14 * JsMath.sin(PI * land))
		"squeak-pulley":
			_main.show_tex(BandArt.band_art("pulley", floori(p * 8) if p > 0 else 0))
		"silver-trumpet":
			# The bell comes up and flares.
			_main.rotation = -0.18 * s
			_main.scale = Vector2(1 + 0.1 * s, 1 + 0.1 * s)
		"last-chalk":
			# The stub scrapes across the board and leaves a stroke.
			var x0: float = float(BandArt.PART_REST["last-chalk"]["x"])
			var x: float = JsMath.round(x0 + 12 * JsMath.min(1.0, p * 1.6))
			if _part != null:
				_part.position = Vector2(x, float(BandArt.PART_REST["last-chalk"]["y"]) - (1.0 if p > 0.62 else 0.0))
			if p > 0:
				_streak.rect(x0 - 3, 7, x - x0 + 2, 1).fill(0xe8e4d8, 1 - p * 0.6)
		"campaign-pot":
			# The pestle comes down on the dent; the pot shudders.
			var down: float = p / 0.3 if p > 0 and p < 0.3 else (JsMath.max(0.0, 1 - (p - 0.3) / 0.5) if p >= 0.3 else 0.0)
			if _part != null:
				var rest: Dictionary = BandArt.PART_REST["campaign-pot"]
				_part.position = Vector2(float(rest["x"]) - JsMath.round(4 * down), float(rest["y"]) + JsMath.round(10 * down))
				_part.rotation = 0.5 * down
			_main.position.x = ((1.0 if BandPad._odd(_time * 30) else -1.0)) if p > 0.25 and p < 0.9 else 0.0
		"mail-rings":
			_main.show_tex(BandArt.band_art("mail", int(JsMath.rem(floorf(p * 10), 2)) if p > 0 else 0))
			_main.position.x = (1.0 if BandPad._odd(p * 10) else -1.0) if p > 0 else 0.0
		"radiator":
			_main.position.x = (1.0 if BandPad._odd(p * 16) else -1.0) if p > 0 and p < 0.5 else 0.0
			_main.scale = Vector2(1 + 0.04 * pulse, 1 + 0.04 * pulse)


func update(dt: float) -> void:
	_time += dt
	if _anim > 0:
		_anim = JsMath.max(0.0, _anim - dt)
	var p: float = 1 - _anim / Config.STORY.BAND.PAD_ANIM if _anim > 0 else 0.0
	if unlocked:
		_place_parts(p)
	paint()
