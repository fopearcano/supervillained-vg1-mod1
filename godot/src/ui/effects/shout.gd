## Port of src/ui/effects/shout.ts
## A big sound word over the walk (the band's NOW!): just the word, in the pixel font at the
## largest whole scale that fits, black-edged with a yellow glow so it reads on any ground, with no
## balloon or flash behind it (the owner's call). It punches in from far too big, holds, shaking,
## and blows away. Screen space, over the world and under the HUD's buttons. Timings and sizes in
## AMBUSH (SHOUT_*).
##
## (The TS "extends Container" is a Node2D; its `root` getter returns the shout itself, `root.visible` is the node's
## `visible`; the inner Container `group` is a Node2D (`_group`: its `scale.set(s)` is `scale = Vector2(s, s)`, its
## `alpha` `modulate.a`). Renamed (GDScript names): `show` is `show_word` (CanvasItem has `show()`); the private `group`,
## `text`, `t`, `w`, `h`, `fit` are `_group`, `_text`, `_t`, `_w`, `_h`, `_fit`; the private `wordScale` is the public
## `word_scale` (read by the smoke: the NOW! must be big). update's `A` is `Config.AMBUSH`; fit's `scale` is
## `new_scale` (Node2D's `scale`).)
class_name Shout
extends Node2D

## It is its own root (callers read `.root`).
var root: Shout:
	get:
		return self
var _group: Node2D = Node2D.new()
var _text: PixelText = PixelText.new("", {"color": Config.C.red, "scale": 1.0, "outline": "#120818", "outline_width": 2.0,
	"glow": Config.C.yellow, "glow_alpha": 0.5}).set_origin(0.5)
var _t: float = -1.0
var _w: float = 216.0
var _h: float = 400.0
## The word's pixel scale (read by the smoke: the NOW! must be big).
var word_scale: float = 1.0

func _init() -> void:
	_group.add_child(_text)
	root.add_child(_group)
	root.visible = false

## Showing (from the punch-in to the end of the blow-away).
var active: bool:
	get:
		return _t >= 0

func show_word(word: String) -> void:
	_text.set_text(word)
	_fit()
	_t = 0.0
	root.visible = true

func layout(w: float, h: float) -> void:
	_w = w
	_h = h
	_group.position = Vector2(JsMath.round(w / 2.0), JsMath.round(h * 0.34))
	_fit()

func update(dt: float) -> void:
	if _t < 0:
		return
	_t += dt
	var t: float = _t
	var end: float = Config.AMBUSH.SHOUT_IN + Config.AMBUSH.SHOUT_HOLD + Config.AMBUSH.SHOUT_OUT
	if t >= end:
		_t = -1.0
		root.visible = false
		return
	# Punch in (far too big, a little too small, settled), hold, blow away (bigger, fading).
	var s: float
	var alpha: float = 1.0
	if t < Config.AMBUSH.SHOUT_IN:
		var u: float = t / Config.AMBUSH.SHOUT_IN
		s = Config.AMBUSH.SHOUT_FROM + (0.88 - Config.AMBUSH.SHOUT_FROM) * u * u
	elif t < Config.AMBUSH.SHOUT_IN + 0.08:
		s = 0.88 + 0.12 * ((t - Config.AMBUSH.SHOUT_IN) / 0.08)
	elif t < Config.AMBUSH.SHOUT_IN + Config.AMBUSH.SHOUT_HOLD:
		s = 1.0
	else:
		var u: float = (t - Config.AMBUSH.SHOUT_IN - Config.AMBUSH.SHOUT_HOLD) / Config.AMBUSH.SHOUT_OUT
		s = 1.0 + 0.35 * u
		alpha = 1.0 - u
	_group.scale = Vector2(s, s)
	_group.modulate.a = alpha
	# It shakes while it is loud: a new jitter every 0.05 s (deterministic).
	var k: float = floorf(t / 0.05)
	var jx: float = JsMath.round(JsMath.sin(k * 12.9898) * Config.AMBUSH.SHOUT_JITTER)
	var jy: float = JsMath.round(JsMath.sin(k * 78.233) * Config.AMBUSH.SHOUT_JITTER)
	_group.position = Vector2(JsMath.round(_w / 2.0) + jx, JsMath.round(_h * 0.34) + jy)

## The largest whole scale at which the word fits AMBUSH.SHOUT_WIDTH of the view: of its width,
## or sideways of its height (the width it has upright), so it does not fill the short view.
func _fit() -> void:
	var base: float = _text.text_width / word_scale
	if base <= 0:
		return
	var room: float = _h if Display.is_landscape(_w, _h) else _w
	var new_scale: float = JsMath.max(2.0, floorf((room * Config.AMBUSH.SHOUT_WIDTH) / base))
	if new_scale != word_scale:
		word_scale = new_scale
		_text.set_style({"scale": new_scale})
