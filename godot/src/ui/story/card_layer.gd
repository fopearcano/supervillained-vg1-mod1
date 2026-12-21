## Port of src/ui/story/cardLayer.ts
## Big centered text (titles, SLAP!, YOU HAVE BEEN SUPERVILLAINED) and the Professor's box.
## Sideways (a view wider than tall) the block sits in the middle of the view, under the HUD, its
## big text doubles whenever it fits the width and its small text keeps to SIDEWAYS_CARD.SMALL_MAX_W.
##
## (The TS "extends Container" is a Node2D; its `root` getter returns the layer itself, `root.visible` is the node's
## `visible`. The dim is an SvGraphics; the texts are PixelTexts. What is shown (`shown`) is a Dictionary with the TS
## keys `big`, `small`, `color`, `dim`, `above`, or null. Renamed (GDScript names): `show` and `hide` are `show_card`
## and `hide_card` (CanvasItem has `show()` and `hide()`); `showTap` is `show_tap`; the private `dim`, `w`, `h`,
## `time`, `shown`, `place` are `_dim`, `_w`, `_h`, `_time`, `_shown`, `_place`; place's parameters `big`, `small`,
## `above` are `big_text`, `small_text`, `above_text` (the members' names). The TS's optional `above` (undefined from
## a card without one) is "" here, its default.)
class_name CardLayer
extends Node2D

const C := Config.C

## It is its own root (callers read `.root`).
var root: CardLayer:
	get:
		return self
var _dim: SvGraphics = SvGraphics.new()
var big: PixelText = PixelText.new("", {"scale": 2.0, "outline": "#120818", "glow": "self", "glow_alpha": 0.35,
	"align": "center"}).set_origin(0.5)
var small: PixelText = PixelText.new("", {"color": C.white, "shadow": "#000000", "align": "center",
	"line_gap": 4.0}).set_origin(0.5, 0.0)
## Optional small line above the big text ("YOU HAVE BEEN").
var above: PixelText = PixelText.new("", {"color": C.white, "shadow": "#000000", "align": "center"}).set_origin(0.5, 0.0)
var tap: PixelText = PixelText.new("TAP", {"color": C.yellow, "shadow": "#000000"}).set_origin(0.5)
var _w: float = 216.0
var _h: float = 400.0
var _time: float = 0.0
var show_tap: bool = false
## What is shown (kept so a turn of the screen can lay it out again): {big, small, color, dim, above}, or null.
var _shown: Variant = null


func _init() -> void:
	root.add_child(_dim)
	root.add_child(above)
	root.add_child(big)
	root.add_child(small)
	root.add_child(tap)
	root.visible = false


func layout(w: float, h: float) -> void:
	_w = w
	_h = h
	big.set_style({"max_width": w - 12})
	# Its whole width: on a view narrower than 216 px a long line (5.5's, 27 letters) goes on over two lines, not off the sides.
	above.set_style({"max_width": w})
	small.set_style({"max_width": JsMath.min(w - 20, StoryLayout.SIDEWAYS_CARD.SMALL_MAX_W) if Display.is_landscape(w, h)
		else w - 20})
	# The screen turned (or resized) while a card showed: lay it out for the new view.
	var s: Variant = _shown
	if s != null and root.visible:
		var sd: Dictionary = s
		_place(sd["big"], sd["small"], sd["color"], sd["dim"], sd["above"])


func show_card(big_text: String, small_text: String = "", color: String = C.yellow, dim: float = 0.55,
		above_text: String = "") -> void:
	root.visible = true
	_shown = {"big": big_text, "small": small_text, "color": color, "dim": dim, "above": above_text}
	_place(big_text, small_text, color, dim, above_text)
	_time = 0.0


func _place(big_text: String, small_text: String, color: String, dim: float, above_text: String) -> void:
	var sideways: bool = Display.is_landscape(_w, _h)
	# Double size only when every (explicit) line fits: 12 glyphs at 16 px on a 216-px screen
	# (sideways: the view's width).
	# Math.max(...big.split('\n').map((l) => l.length)): the lengths are counts (no NaN, no -0).
	var longest: float = -INF
	for l: String in big_text.split("\n"):
		longest = maxf(longest, l.length())
	big.set_style({"color": color, "scale": StoryLayout.card_big_scale(longest, _w, _h)})
	big.set_text(big_text)
	small.set_text(small_text)
	above.set_text(above_text)
	_dim.clear().rect(0, 0, _w, _h).fill(0x000000, dim)
	var above_h: float = above.text_height + 10 if above_text != "" else 0.0
	var total: float = above_h + big.text_height + (small.text_height + 12 if small_text != "" else 0.0)
	var top: float = JsMath.round(_h * (StoryLayout.SIDEWAYS_CARD.CENTRE if sideways else 0.42) - total / 2)
	above.position = Vector2(JsMath.round(_w / 2), top)
	big.position = Vector2(JsMath.round(_w / 2), top + above_h + JsMath.round(big.text_height / 2))
	small.position = Vector2(JsMath.round(_w / 2), top + above_h + big.text_height + 12)
	tap.position = Vector2(JsMath.round(_w / 2), JsMath.round(_h * (StoryLayout.SIDEWAYS_CARD.TAP if sideways else 0.82)))


func hide_card() -> void:
	root.visible = false
	_shown = null


func update(dt: float) -> void:
	_time += dt
	tap.visible = show_tap and _time > 0.6 and JsMath.rem(floorf(_time * 2.5), 2.0) == 0
