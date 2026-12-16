## Port of src/ui/widgets/retro.ts
## Retro HUD drawing helpers over an SvGraphics (godot/src/port/sv_graphics.gd, the PIXI Graphics subset).
##
## Colours are the TS numbers 0xRRGGBB (`ColorUtil.hex` of the palette's strings). Renamed (GDScript names):
## `paintButton`, `frameRect`, `retroBox`, `hungerColor` are `paint_button`, `frame_rect`, `retro_box`,
## `hunger_color`; paintButton's `look` is a Dictionary `{"alpha", "sel_alpha"?, "locked"?}` (the TS
## `{ alpha, selAlpha?, locked? }`); retroBox's `fillAlpha` is `fill_alpha`.
class_name Retro
extends RefCounted

## Retro HUD colors (saturated neon, as in the video): they live in config/colors.ts (the TS re-export of `C`).
const C := Config.C


## A button's box (a menu row, a dialogue choice): a dark fill, purple on the keyboard's selection
## (`sel`), with its alpha (`sel_alpha` when selected, if given); a red frame and a yellow one just
## inside it, white on the selection's `blink`; both frames grey when `locked`. Clears `g` first.
static func paint_button(g: SvGraphics, x: float, y: float, w: float, h: float, sel: bool, blink: bool,
		look: Dictionary) -> void:
	var alpha: float = look["alpha"]
	# look.selAlpha ?? look.alpha
	var sel_alpha: Variant = look.get("sel_alpha")
	var locked: bool = look.get("locked", false) == true
	g.clear()
	g.rect(x, y, w, h).fill(0x3a1050 if sel else 0x000000, (float(sel_alpha) if sel_alpha != null else alpha) if sel else alpha)
	Retro.frame_rect(g, x, y, w, h, ColorUtil.hex("#4a4a5a" if locked else C.red))
	Retro.frame_rect(g, x + 1, y + 1, w - 1, h - 1, ColorUtil.hex("#5a5a6a" if locked else (C.white if sel and blink else C.yellow)), 0.9)


## 1px rectangle outline drawn with filled rects (always crisp).
static func frame_rect(g: SvGraphics, x: float, y: float, w: float, h: float, color: float, alpha: float = 1.0) -> void:
	g.rect(x, y, w, 1).fill(color, alpha)
	g.rect(x, y + h - 1, w, 1).fill(color, alpha)
	g.rect(x, y + 1, 1, h - 2).fill(color, alpha)
	g.rect(x + w - 1, y + 1, 1, h - 2).fill(color, alpha)


## The HUD box look from the video: dark translucent fill, an outer colored border and a second
## border in another color just inside it (a "misregistered" double line).
static func retro_box(g: SvGraphics, x: float, y: float, w: float, h: float, outer: String = C.red,
		inner: String = C.yellow, fill_alpha: float = 0.28) -> void:
	g.rect(x, y, w, h).fill(0x000000, fill_alpha)
	Retro.frame_rect(g, x, y, w, h, ColorUtil.hex(outer))
	Retro.frame_rect(g, x + 1, y + 1, w - 1, h - 1, ColorUtil.hex(inner), 0.9)


## Hunger gradient: cyan → yellow → orange → red.
## The TS's `<<` and `|` go through JsMath (ToInt32, as JS does): for t in [0, 1] the channels are small non-negative
## integers, where plain int maths would give the same; JsMath keeps any t (below 0 the channels leave 0..255) exact.
static func hunger_color(t: float) -> float:
	var stops: Array[Array] = [
		[0.0, 0x3f, 0xf0, 0xff],
		[0.45, 0xff, 0xe2, 0x3a],
		[0.75, 0xff, 0x8a, 0x1f],
		[1.0, 0xff, 0x2a, 0x3a],
	]
	for k: int in range(1, stops.size()):
		var a: Array = stops[k - 1]
		var b: Array = stops[k]
		if t <= float(b[0]):
			var u: float = (t - float(a[0])) / (float(b[0]) - float(a[0]))
			return float(
				JsMath.shl(JsMath.round(float(a[1]) + (float(b[1]) - float(a[1])) * u), 16)
				| JsMath.shl(JsMath.round(float(a[2]) + (float(b[2]) - float(a[2])) * u), 8)
				| JsMath.i32(JsMath.round(float(a[3]) + (float(b[3]) - float(a[3])) * u))
			)
	return 0xff2a3a
