## Port of src/ui/hud/attackBanner.ts
## "GREEN ZONE / UNDER ATTACK": a big flashing title when the attack starts, then a small
## blinking reminder with a hint, and "ZONE SAVED!" when it ends. Outside an attack its hint line
## shows the walk's one-time tips (`tip`): in turn, each for FX.TIP_TIME, never while the attack
## has the line (from its title to ZONE SAVED!).
##
## (The TS "extends Container" is a Node2D; its `root` getter returns the banner itself, `root.visible` is the node's
## `visible`. The texts are PixelTexts. `update`'s `hint` is a String or null (the TS `string | null`), `title_boxes()`
## an `Array[Depth.Rect]` or null (upright). Renamed (GDScript names): `titleBoxes` is `title_boxes`; the private
## `line1`, `line2`, `small`, `hint`, `saved`, `t`, `savedT`, `active`, `w`, `sidewaysTitle`, `tips` are `_line1`,
## `_line2`, `_small`, `_hint`, `_saved`, `_t`, `_saved_t`, `_active`, `_w`, `_sideways_title`, `_tips`; layout's closure
## `size` is a `GreenZoneHudLayout.TextSize` built inline. The jitter's two Math.random draws are SvRandom's, in the step
## (`update`), at the TS's place.)
class_name AttackBanner
extends Node2D

## It is its own root (callers read `.root`).
var root: AttackBanner:
	get:
		return self
var _line1: PixelText = PixelText.new("GREEN ZONE", {"color": Config.C.orange, "scale": 2.0, "outline": "#2a0a00",
	"glow": "self", "glow_alpha": 0.4}).set_origin(0.5)
var _line2: PixelText = PixelText.new("UNDER ATTACK", {"color": Config.C.yellow, "scale": 2.0, "outline": "#2a0a00",
	"glow": "self", "glow_alpha": 0.4}).set_origin(0.5)
var _small: PixelText = PixelText.new("UNDER ATTACK!", {"color": Config.C.red, "outline": "#000000", "glow": "self",
	"glow_alpha": 0.4}).set_origin(0.5, 0)
var _hint: PixelText = PixelText.new("", {"color": Config.C.white, "shadow": "#000000"}).set_origin(0.5, 0)
var _saved: PixelText = PixelText.new("ZONE SAVED!", {"color": Config.C.green, "scale": 2.0, "outline": "#002a08",
	"glow": "self", "glow_alpha": 0.4}).set_origin(0.5)
var _t: float = 0.0
var _saved_t: float = -1.0
var _active: bool = false
var _w: float = 216.0
## Held sideways: the big lines' boxes (banner_title_boxes, an Array[Depth.Rect]); null upright.
var _sideways_title: Variant = null
## The tips waiting for the hint line, and the one on it.
var _tips: TipQueue = TipQueue.new(Config.FX.TIP_TIME, Config.FX.TIP_GAP)

func _init() -> void:
	root.add_child(_line1)
	root.add_child(_line2)
	root.add_child(_small)
	root.add_child(_hint)
	root.add_child(_saved)
	root.visible = false

func layout(w: float, h: float) -> void:
	_w = w
	_sideways_title = null
	if Display.is_landscape(w, h):
		# Held sideways: under the HUD's top band, above Zampanò (green_zone_hud_layout.gd).
		var cx: float = JsMath.round(w / 2.0)
		_line1.position = Vector2(cx, GreenZoneHudLayout.BANNER_LANDSCAPE.LINE1)
		_line2.position = Vector2(cx, GreenZoneHudLayout.BANNER_LANDSCAPE.LINE2)
		_small.position = Vector2(cx, GreenZoneHudLayout.BANNER_LANDSCAPE.SMALL)
		_hint.position = Vector2(cx, GreenZoneHudLayout.BANNER_LANDSCAPE.HINT)
		_saved.position = Vector2(cx, GreenZoneHudLayout.BANNER_LANDSCAPE.SAVED)
		_sideways_title = GreenZoneHudLayout.banner_title_boxes(w,
			GreenZoneHudLayout.TextSize.new(_line1.text_width, _line1.text_height),
			GreenZoneHudLayout.TextSize.new(_line2.text_width, _line2.text_height))
		return
	_line1.position = Vector2(JsMath.round(w / 2.0), JsMath.round(h * 0.36))
	_line2.position = Vector2(JsMath.round(w / 2.0), JsMath.round(h * 0.36 + 20.0))
	_small.position = Vector2(JsMath.round(w / 2.0), 58)
	_hint.position = Vector2(JsMath.round(w / 2.0), 70)
	_saved.position = Vector2(JsMath.round(w / 2.0), JsMath.round(h * 0.4))

func start() -> void:
	_active = true
	_t = 0.0
	_saved_t = -1.0

func end() -> void:
	_active = false
	_saved_t = 0.0

## Held sideways, while GREEN ZONE / UNDER ATTACK show (the attack's first ATTACK.TITLE_TIME
## seconds, in their flashes too): their boxes (an Array[Depth.Rect]), which the kept popups keep out of; else null.
func title_boxes() -> Variant:
	return _sideways_title if _active and _t < Config.ATTACK.TITLE_TIME else null

## Queues `text` for the hint line: it shows after the tips before it, once no attack has the line.
func tip(text: String) -> void:
	_tips.push(text)

## `hint`: a String, or null for none.
func update(dt: float, hint: Variant) -> void:
	_t += dt
	if _saved_t >= 0:
		_saved_t += dt
	var show_saved: bool = _saved_t >= 0 and _saved_t < 2
	var tip_now: Variant = _tips.update(dt, _active or show_saved)
	var tipping: bool = tip_now != null
	root.visible = _active or show_saved or tipping
	_saved.visible = show_saved and JsMath.rem(floorf(_saved_t * 6.0), 2.0) == 0.0
	var big: bool = _active and _t < Config.ATTACK.TITLE_TIME
	var flash: bool = JsMath.rem(floorf(_t * 7.0), 2.0) == 0.0
	_line1.visible = big and flash
	_line2.visible = big and (flash or _t > Config.ATTACK.TITLE_TIME * 0.5)
	# Jitter like a broken signal.
	# (The TS's conditional expression: the test's draw first, the jitter's only when it passes.)
	var j: float = 0.0
	if big and SvRandom.random() < 0.25:
		j = JsMath.round((SvRandom.random() * 2.0 - 1.0) * GreenZoneHudLayout.BANNER_JITTER)
	_line1.position.x = JsMath.round(_w / 2.0) + j
	_line2.position.x = JsMath.round(_w / 2.0) - j
	_small.visible = _active and not big and JsMath.rem(floorf(_t * 3.0), 2.0) == 0.0
	_hint.visible = (_active and not big and hint != null) or tipping
	if tip_now != null:
		_hint.set_text(tip_now)
	elif hint != null:
		_hint.set_text(hint)
