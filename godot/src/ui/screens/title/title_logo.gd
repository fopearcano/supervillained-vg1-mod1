## Port of src/ui/screens/title/titleLogo.ts
## The title's lettering (SUPERVILLAINED + CRUSADER), glitching now and then: it carries the
## TextGlitchFilter. It stays at (0, 0); TitleScene places the logo and the edition title.
##
## Godot: PIXI draws a container with filters into a texture of its frame and the filter over it onto the screen. The
## frame (FilterSystem: the container's bounds, the union of its visible children's, clipped to the screen, grown to
## whole pixels, then by the filter's padding, 14 px) is `frame_x`, `frame_y`, `frame_w`, `frame_h` here; `_viewport`
## (a transparent SubViewport of the frame's size: its texture holds premultiplied colours, as PIXI's filter textures
## do) holds `_holder`, placed at minus the frame's corner, which holds the lettering at its TS places, and `_display`
## (a Sprite2D at the frame's corner, the viewport its child) shows the viewport's texture through the filter's
## material. The frame is worked out again whenever what it depends on changes (`fit_width`, `place`, `enter`: the
## TS computes it at every render); the screen it is clipped to is the view TitleScene lays out (`set_view`,
## Godot-only: PIXI clips to the renderer's screen, the logical view). The filter (a RefCounted owning its material) goes
## with the node: the TS `destroy` that frees it by hand is the node's freeing (`_display` holds the material, the
## logo the filter; both go with the logo).
##
## The TS Sprite `title` (readable: the debug gate reads its rect) is a Sprite2D whose offset is minus half its
## texture's size (PIXI's anchor 0.5, set with each new texture); `position` holds the TS position (in the logo's
## coordinates, the holder moving the viewport's drawing). Renamed (GDScript names): `scaleFor`, `fitWidth`,
## `logoHeight`, `animateGlitch` are `scale_for`, `fit_width`, `logo_height`, `animate_glitch`; the parameter `max`
## (a global function) is `max_scale`; the private `titleScale`, `edition`, `titleGlitch`, `textBurstLeft`,
## `nextTextBurst` are `_title_scale`, `edition` (readable), `title_glitch` (readable), `_text_burst_left`,
## `_next_text_burst`; the closure `rnd` is the static `_rnd`.
class_name TitleLogo
extends Node2D

const LOGO_TEXT: String = "SUPERVILLAINED"
const LOGO_STYLE: Dictionary = {"colors": ["#f2ffb0", "#d4ff3a", "#9ccc1a"], "outline": "#120818", "shadow": "#2a4a08",
	"glow": "#d4ff3a"}

## The logo: always one line (see ui/widgets/logo.gd).
var title: Sprite2D = Sprite2D.new()
var _title_scale: float = 0
## Edition title under the logo.
var edition: PixelText
var title_glitch: TextGlitchFilter = TextGlitchFilter.new()
var _text_burst_left: float = 0.0
var _next_text_burst: float = 1.2

## The TS positions (doubles) of the logo and the edition title.
var _title_x: float = 0.0
var _title_y: float = 0.0
var _edition_x: float = 0.0
var _edition_y: float = 0.0
## The screen PIXI clips the filter's frame to (set_view).
var _view_w: float = 216
var _view_h: float = 400
## The filter's frame (whole pixels): where the glitched lettering is drawn and the size of its texture.
var frame_x: float = 0.0
var frame_y: float = 0.0
var frame_w: float = 1.0
var frame_h: float = 1.0
## The lettering's render target (the filter's input texture), its contents' holder and what shows it.
var _viewport: SubViewport = SubViewport.new()
var _holder: Node2D = Node2D.new()
var _display: Sprite2D = Sprite2D.new()


func _init() -> void:
	# The title overlays' big('CRUSADER', C.hotPink, 1, { letterSpacing: 6, glow: C.hotPink, glowAlpha: 0.5 }).
	edition = PixelText.new("CRUSADER", {
		"color": Retro.C.hotPink,
		"scale": 1,
		"outline": "#120818",
		"glow": Retro.C.hotPink,
		"glow_alpha": 0.5,
		"letter_spacing": 6,
	}).set_origin(0.5, 0.5)
	title.centered = false
	_holder.add_child(title)
	_holder.add_child(edition)
	# this.filters = [this.titleGlitch]: the children drawn into the viewport, shown through the filter.
	_viewport.disable_3d = true
	_viewport.transparent_bg = true
	_viewport.snap_2d_transforms_to_pixel = true
	_viewport.snap_2d_vertices_to_pixel = true
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.gui_disable_input = true
	_viewport.size = Vector2i(1, 1)
	_viewport.add_child(_holder)
	_display.centered = false
	# PIXI's filter textures are sampled linearly (1:1 here: the same texels).
	_display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_display.material = title_glitch.material
	_display.add_child(_viewport)
	add_child(_display)
	# A viewport's texture exists once it is in the tree.
	_viewport.tree_entered.connect(_follow)
	_refresh_frame()


## The logo's scale in `w` px: one line, as big as fits (at most `max_scale`), with 4 px to spare on each side.
static func scale_for(w: float, max_scale: float = 4) -> float:
	for sc: float in [4.0, 3.0, 2.0, 1.0]:
		if sc <= max_scale and Logo.logo_width(LOGO_TEXT) * sc + 8 <= w:
			return sc
	return 1


## One line, as big as fits: triple size on wide screens, double on phones (186 px); at most `max_scale`.
func fit_width(w: float, max_scale: float = 4) -> void:
	var sc: float = TitleLogo.scale_for(w, max_scale)
	if sc != _title_scale:
		_title_scale = sc
		title.texture = Logo.logo_texture(LOGO_TEXT, sc, LOGO_STYLE)
		# this.title.anchor.set(0.5)
		title.offset = Vector2(-0.5 * title.texture.get_width(), -0.5 * title.texture.get_height())
		_refresh_frame()


## The logo's height on screen (PIXI's Texture.EMPTY is 1 px high before the first fit_width).
var logo_height: float:
	get:
		return float(title.texture.get_height()) if title.texture != null else 1.0


## The logo centred at (cx, title_y), the edition title at (cx, edition_y).
func place(cx: float, title_y: float, edition_y: float) -> void:
	_title_x = cx
	_title_y = title_y
	title.position = Vector2(cx, title_y)
	_edition_x = cx
	_edition_y = edition_y
	edition.position = Vector2(cx, edition_y)
	_refresh_frame()


## Glitchy entrance: jitter for the first moments (`time`: the title's clock, `cx`: the lettering's centre).
func enter(time: float, cx: float) -> void:
	var jitter: float = JsMath.round((SvRandom.random() * 2 - 1) * 4 * (1 - time / 0.9)) if time < 0.9 else 0.0
	_title_x = cx + jitter
	title.position.x = _title_x
	_edition_x = cx - jitter
	edition.position.x = _edition_x
	edition.visible = time > 0.25
	_refresh_frame()


## The TS closure `rnd`: a draw in [r[0], r[1]).
static func _rnd(r: Array[float]) -> float:
	return r[0] + SvRandom.random() * (r[1] - r[0])


## The title's lettering glitches in short bursts, with a faint shiver in between.
func animate_glitch(dt: float, time: float) -> void:
	var f: TextGlitchFilter = title_glitch
	f.time = time
	_next_text_burst -= dt
	if _next_text_burst <= 0:
		_next_text_burst = TitleLogo._rnd(Config.TITLE.TEXT_GLITCH_EVERY)
		_text_burst_left = TitleLogo._rnd(Config.TITLE.TEXT_GLITCH_TIME)
	_text_burst_left -= dt
	f.burst = TitleLogo._rnd(Config.TITLE.TEXT_GLITCH_BURST) if _text_burst_left > 0 else 0.0
	f.idle = Config.TITLE.TEXT_GLITCH_IDLE


## Godot-only: the screen the filter's frame is clipped to (the logical view: TitleScene's w x h).
func set_view(w: float, h: float) -> void:
	_view_w = w
	_view_h = h
	_refresh_frame()


## The filter's frame as PIXI's FilterSystem works it out (getFastGlobalBounds of the logo, at (0, 0) of a root at
## (0, 0) of the logical view: its visible children's bounds; fitBounds to the screen; ceil; pad by the filter's
## padding), then the viewport, its holder and the display put on it.
func _refresh_frame() -> void:
	var min_x: float = INF
	var min_y: float = INF
	var max_x: float = -INF
	var max_y: float = -INF
	if title.visible:
		# A Sprite's bounds: its texture's size from minus the anchor (Texture.EMPTY: 1 x 1, anchor 0).
		var tw: float = float(title.texture.get_width()) if title.texture != null else 1.0
		var th: float = float(title.texture.get_height()) if title.texture != null else 1.0
		var ax: float = 0.5 * tw if title.texture != null else 0.0
		var ay: float = 0.5 * th if title.texture != null else 0.0
		min_x = minf(min_x, _title_x - ax)
		min_y = minf(min_y, _title_y - ay)
		max_x = maxf(max_x, _title_x - ax + tw)
		max_y = maxf(max_y, _title_y - ay + th)
	if edition.visible:
		# A PixelText is a Sprite of its canvas, drawn from minus its pivot.
		var ex: float = _edition_x - edition.pivot_x
		var ey: float = _edition_y - edition.pivot_y
		min_x = minf(min_x, ex)
		min_y = minf(min_y, ey)
		max_x = maxf(max_x, ex + edition.canvas_width)
		max_y = maxf(max_y, ey + edition.canvas_height)
	if min_x > max_x or min_y > max_y:
		# Bounds.isValid false: set(0, 0, 0, 0).
		min_x = 0
		min_y = 0
		max_x = 0
		max_y = 0
	# bounds.fitBounds(0, screen width, 0, screen height)
	if min_x < 0:
		min_x = 0
	if max_x > _view_w:
		max_x = _view_w
	if min_y < 0:
		min_y = 0
	if max_y > _view_h:
		max_y = _view_h
	# .ceil().pad(padding)
	var pad: float = TextGlitchFilter.PADDING
	frame_x = floorf(min_x) - pad
	frame_y = floorf(min_y) - pad
	frame_w = ceilf(max_x) + pad - frame_x
	frame_h = ceilf(max_y) + pad - frame_y
	# (PIXI skips a filter whose frame is empty: a logo wholly off the screen, which no layout makes; the viewport keeps
	# a pixel at least.)
	var size: Vector2i = Vector2i(maxi(1, int(frame_w)), maxi(1, int(frame_h)))
	if _viewport.size != size:
		_viewport.size = size
	_holder.position = Vector2(-frame_x, -frame_y)
	_display.position = Vector2(frame_x, frame_y)
	title_glitch.set_input_size(frame_w, frame_h)


## The display shows the viewport's texture once the viewport is in the tree.
func _follow() -> void:
	if _viewport.is_inside_tree() and _display.texture == null:
		_display.texture = _viewport.get_texture()
