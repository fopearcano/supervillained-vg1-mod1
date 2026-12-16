## Port of src/core/app/display.ts
## The logical view and its integer scale (compute_viewport: pure, tested against the TS, godot/tests/unit/test_core.gd
## and the viewport fixtures), the touch screen, the sideways test and the safe area.
##
## Renamed: the TS's `Viewport` interface is the inner class `SvViewport` (Godot owns the name Viewport), its members
## in snake_case (`css_left`...); `Insets` keeps its name. In Godot the "CSS px" of the TS are the window's pixels
## (Game passes them with a pixel ratio of 1).
class_name Display
extends RefCounted

## The TS's Viewport.
class SvViewport:
	extends RefCounted
	## Logical (game) resolution.
	var width: float = 0.0
	var height: float = 0.0
	## Integer upscale from logical px to device px.
	var scale: float = 1.0
	## Canvas placement in CSS px.
	var css_left: float = 0.0
	var css_top: float = 0.0
	var css_width: float = 0.0
	var css_height: float = 0.0

	## Every field equal (the TS tests' toEqual).
	func equals(o: SvViewport) -> bool:
		return width == o.width and height == o.height and scale == o.scale and css_left == o.css_left \
			and css_top == o.css_top and css_width == o.css_width and css_height == o.css_height

class Insets:
	extends RefCounted
	var top: float = 0.0
	var right: float = 0.0
	var bottom: float = 0.0
	var left: float = 0.0

	func _init(p_top: float = 0.0, p_right: float = 0.0, p_bottom: float = 0.0, p_left: float = 0.0) -> void:
		top = p_top
		right = p_right
		bottom = p_bottom
		left = p_left

## Automation's stand-in for the touch screen (-1: none, the device decides; 0: not touch; 1: touch): the sideways
## screenshots of a desktop run need LANDSCAPE to apply, as the TS's harness emulates a touch screen.
static var touch_override: int = -1

## Picks a low logical resolution and an INTEGER device-pixel scale so nearest-neighbor
## upscaling is exact (pixel-perfect). Wide windows are pillarboxed to a portrait aspect, unless
## `landscape` (OPTIONS > LANDSCAPE on a touch screen): then a window wider than tall is laid out
## sideways, the portrait rules turned a quarter (its short side sized like a portrait width, the
## aspect within the inverse limits), so a phone turned sideways keeps its pixel size.
##
## Two floors keep the view to the sizes the layouts are made for: upright it is never narrower
## than DISPLAY.MIN_WIDTH where the usable area is at least that wide in device px, and sideways
## never shorter than DISPLAY.SIDEWAYS_MIN_HEIGHT where the screen's short side is. Where no integer
## scale lands the width between the floor and DISPLAY.MAX_WIDTH (upright, a usable width of
## 271-383 or 542-575 device px), the view is one scale smaller and MAX_WIDTH wide, the rest in
## black bars. A smaller window still gets a smaller view: nothing is made to fit there.
static func compute_viewport(css_w: float, css_h: float, dpr: float, landscape: bool = false) -> SvViewport:
	var dev_w: float = JsMath.max(1.0, floorf(css_w * dpr))
	var dev_h: float = JsMath.max(1.0, floorf(css_h * dpr))
	if landscape and dev_w > dev_h:
		# The portrait rules on the turned screen: its width is the sideways view's height.
		var t: SvViewport = _portrait_view(dev_h, dev_w, Config.DISPLAY.SIDEWAYS_MIN_HEIGHT)
		var css_width: float = (t.height * t.scale) / dpr
		var css_height: float = (t.width * t.scale) / dpr
		var turned: SvViewport = SvViewport.new()
		turned.width = t.height
		turned.height = t.width
		turned.scale = t.scale
		turned.css_width = css_width
		turned.css_height = css_height
		turned.css_left = floorf((css_w - css_width) / 2.0)
		turned.css_top = floorf((css_h - css_height) / 2.0)
		return turned
	var v: SvViewport = _portrait_view(dev_w, dev_h, Config.DISPLAY.MIN_WIDTH)
	var css_width: float = (v.width * v.scale) / dpr
	var css_height: float = (v.height * v.scale) / dpr
	v.css_width = css_width
	v.css_height = css_height
	v.css_left = floorf((css_w - css_width) / 2.0)
	v.css_top = floorf((css_h - css_height) / 2.0)
	return v

## The portrait view of a dev_w x dev_h device-px area: its logical size and integer scale, never
## narrower than `min_width` where the area is that wide (a SvViewport with width, height and scale set).
static func _portrait_view(dev_w: float, dev_h: float, min_width: float) -> SvViewport:
	# Usable device area, constrained to the allowed aspect range.
	var area_w: float = dev_w
	var area_h: float = dev_h
	if area_w / area_h > Config.DISPLAY.MAX_ASPECT:
		area_w = floorf(area_h * Config.DISPLAY.MAX_ASPECT)
	if area_w / area_h < Config.DISPLAY.MIN_ASPECT:
		area_h = floorf(area_w / Config.DISPLAY.MIN_ASPECT)

	var scale: float = JsMath.max(1.0, JsMath.round(area_w / Config.DISPLAY.TARGET_WIDTH))
	while scale > 1.0 and floorf(area_w / scale) < min_width:
		scale -= 1.0
	while floorf(area_w / scale) > Config.DISPLAY.MAX_WIDTH:
		scale += 1.0
	# No integer scale lands the width in [min_width, MAX_WIDTH] (upright: a usable width of 271-383
	# or 542-575 device px): one scale less, the view MAX_WIDTH wide, the rest pillarboxed.
	if scale > 1.0 and floorf(area_w / scale) < min_width:
		scale -= 1.0
		area_w = Config.DISPLAY.MAX_WIDTH * scale
		if area_w / area_h < Config.DISPLAY.MIN_ASPECT:
			area_h = floorf(area_w / Config.DISPLAY.MIN_ASPECT)
	var out: SvViewport = SvViewport.new()
	out.width = floorf(area_w / scale)
	out.height = floorf(area_h / scale)
	out.scale = scale
	return out

## A touch screen (a phone or a tablet, which turn), not a desktop's mouse: LANDSCAPE applies only there.
## (The TS asks the browser for `(pointer: coarse)`; Godot asks the display server, or automation's override.)
static func touch_screen() -> bool:
	if touch_override >= 0:
		return touch_override == 1
	return DisplayServer.is_touchscreen_available()

## The view is laid out sideways (wider than tall).
static func is_landscape(w: float, h: float) -> bool:
	return w > h

## The screen's safe-area insets in window px (an iPhone's notch or Dynamic Island, rounded
## corners, the home indicator; a camera cutout on Android); all 0 where the platform has none.
## The game is laid out inside them, the black page fills the rest. The TS reads CSS `env()`; here the
## display's safe area (screen coordinates: under Xvfb the whole screen) is intersected with the window's rectangle,
## and each inset is how far the window reaches past it on that side.
static func safe_area_insets() -> Insets:
	var win: Rect2i = Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	if win.size.x <= 0 or win.size.y <= 0:
		return Insets.new()
	var safe: Rect2i = DisplayServer.get_display_safe_area().intersection(win)
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Insets.new()
	return Insets.new(maxf(0.0, safe.position.y - win.position.y), maxf(0.0, win.end.x - safe.end.x),
		maxf(0.0, win.end.y - safe.end.y), maxf(0.0, safe.position.x - win.position.x))
