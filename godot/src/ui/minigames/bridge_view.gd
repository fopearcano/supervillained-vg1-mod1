## Port of src/ui/minigames/bridgeView.ts
## 7.7's flying bridge: the tower (a wooden storey hung with hides over the masonry, its openings),
## the sea, the Bishop of Soissons' ship covered with timber and vine-cuttings, its bridge from the
## masthead to the tower, Zampanò at the ropes, the axe-man, the man going over, Mourtzouphlos's
## scarlet tents on his hillock behind, and the bar of three tap zones. Redrawn in full from a
## BridgeFrame (story/minigames/bridge.gd BridgeGame.redraw: at the end of its update, and after a turn under the
## pause).
##
## Godot (a Node2D, the TS Container): the interface BridgeFrame is the inner class `BridgeView.BridgeFrame` (its keys
## in snake_case, in the TS's order: `tip_x`, `at_tower`, `lock_max`, `needle_max`, `shout_t`, `clear_top`); the TS's
## `draw(s)` is `paint(s)` (CanvasItem has a `draw` signal), its private `fitSky`, `drawBar` are `_fit_sky`,
## `_draw_bar`, its private members `_sky`, `_sky_art`, `_sky_for`, `_sky_tex`, `_g`, `_front`, `_hero`, `_axeman`,
## `_crosser`, `_emperor`, `_shout`, `_labels`; the module's `UPRIGHT_NOTICE_ROOM`, `SHOUT_OVER`, `HILL_LEFT`, `GLYPH`,
## `SKY_ART` and the colours (`WOOD`, `HIDE`, ...) are `_UPRIGHT_NOTICE_ROOM`, `_SHOUT_OVER`, `_HILL_LEFT`, `_GLYPH`,
## `_SKY_ART`, `_WOOD`, `_HIDE`, ...; every exported function in snake_case (`bridgeUpright` is `bridge_upright`, ...).
## bridgeSky's `{ dw, dh, win }` is the inner class `BridgeView.SkyFit` (Godot owns `Sky`), its window a
## `Resample.PixelWindow` (ints: the TS's are whole numbers for whole views and art sizes); fitSky's local `S` is `fit`
## (a global class is named S), bridgeSky's `scale` is `fit_scale` (a Node2D member), drawBar's `len` is `length` (a
## global function). bridgeEmperor's and BridgeFrame's CharacterKey is a String, the BridgeCause a String ("" none).
## A `${n}` of a number (the bar's count, the sky's key) is `_template` (JsJson.number_text; NaN and the infinities by
## name, as JS writes them). `s.openings[k] ?? 0` is `_at` (an index outside the list or not whole: 0, as JS's
## undefined). The hillock's ellipse is `RingLayer.EllipseGraphics` (PIXI's `ellipse`; SvGraphics has none). A sprite
## is a Sprite2D with `centered` off and its offset at minus PIXI's anchor (0.5, 0.9) of the texture it shows, kept as
## a fraction when the texture changes (`_show`, as BoatView's); the sky keeps the anchor (0, 0) of PIXI's empty
## texture; PIXI's `Texture.EMPTY` is no texture (null). The TS's `void ensureCharacters(...)` (async) is the
## synchronous `Build.ensure_characters`. The sky's art loads at once (Godot loads synchronously: DECISIONS.md,
## "Loading is synchronous"): the TS's `tryLoadTexture(SKY_ART).then(...)` is `_load_art()`, run where the TS starts
## the load (the constructor's end), so the code-drawn sky shows only where the art is missing or cannot be read (in
## the TS, also on the frames before the load lands). The reduced sky is an ImageTexture of its own
## (Downscale.reduced_texture), freed with its last reference: the TS's `destroy(true)` of the old one is dropping it;
## the TS's destroy override is `NOTIFICATION_PREDELETE`.
class_name BridgeView
extends Node2D

## Upright, the room the story's first notice takes under UPRIGHT_NOTICE_TOP: two 8-px lines 2 px
## apart and the 4 px the next keeps under it (NoticeStack). Mourtzouphlos's hillock stands under it.
const _UPRIGHT_NOTICE_ROOM: float = 22

const C := Config.C


## The upright layout: the tower in the upper middle (never so high that the first notice under
## the HUD covers Mourtzouphlos and his tents), the sea under it, the ship at the bottom.
static func bridge_upright(w: float, h: float) -> Sideways.BridgeLayout:
	var lowest: float = NoticeStack.UPRIGHT_NOTICE_TOP + _UPRIGHT_NOTICE_ROOM + Sideways.BRIDGE_HILL_TOP.EMPEROR \
		+ Sideways.BRIDGE_STOREY
	var open_y: float = JsMath.max(JsMath.round(h * 0.33), lowest)
	var face_x0: float = JsMath.round(w * 0.1)
	var deck_y: float = h - 62.0
	var mast_top_y: float = deck_y - 46.0
	var L: Sideways.BridgeLayout = Sideways.BridgeLayout.new()
	L.open_y = open_y
	L.storey_top = open_y - Sideways.BRIDGE_STOREY
	L.face_x0 = face_x0
	L.face_x1 = w - face_x0
	L.sea_y = JsMath.round(h * 0.58)
	L.cx = JsMath.round(w / 2.0)
	L.deck_y = deck_y
	L.mast_top_y = mast_top_y
	L.low_y = mast_top_y - 12.0
	var bz: Sideways.BarZones = Sideways.bridge_bar(w, h)
	L.bar = bz.bar
	L.zones = bz.zones
	return L


static func bridge_layout(w: float, h: float) -> Sideways.BridgeLayout:
	return Sideways.bridge_sideways(w, h) if Display.is_landscape(w, h) else BridgeView.bridge_upright(w, h)


## The shout's lower edge over his hillock: this many px over the storey's top (3 px into his head).
const _SHOUT_OVER: float = 18
## Mourtzouphlos's hillock from its middle (bridge_hill_x): the left tent's skirt 21 px left of it
## (the tent 14 px left, 7 px wide either way); he stands 2 px left of it, 10 px wide either way.
const _HILL_LEFT: float = 21


## The middle of Mourtzouphlos's hillock across (his tents 14 px left and 8 px right of it).
static func bridge_hill_x(L: Sideways.BridgeLayout) -> float:
	return JsMath.round(L.face_x1 - (L.face_x1 - L.face_x0) * 0.12)


## Where Mourtzouphlos's shout stands (its lower edge: the text hangs over it, `text_h` high): over
## his hillock; upright, under the story's notices showing (`clear_top`: below them, 0 with none);
## held sideways, under the HUD's band (SIDEWAYS_TOP), where the notices and the meters would cover it.
static func bridge_shout_y(L: Sideways.BridgeLayout, w: float, h: float, clear_top: float, text_h: float) -> float:
	var over: float = L.storey_top - _SHOUT_OVER
	return JsMath.max(over, Sideways.SIDEWAYS_TOP + 2.0 + text_h) if Display.is_landscape(w, h) \
		else JsMath.max(over, clear_top + text_h)


## The shout's middle across, its lower edge at `y` (bridge_shout_y), `text_w` wide, inside the view:
## over his hillock while it stands over it; pushed down onto him (under the notices, or under the
## HUD's band held sideways), beside it on the left instead, clear of his tents and his face.
static func bridge_shout_x(L: Sideways.BridgeLayout, w: float, y: float, text_w: float) -> float:
	var half: float = ceilf(text_w / 2.0) + 2.0
	var hill_x: float = BridgeView.bridge_hill_x(L)
	var x: float = hill_x if y <= L.storey_top - _SHOUT_OVER else hill_x - _HILL_LEFT - 2.0 - half
	return JsMath.max(half, JsMath.min(w - half, x))


## The pixel font's advance (px a letter).
const _GLYPH: float = 8


## The most a label of the bar may run in its zone: a pixel of frame and one of air either side.
static func bar_room(z: Depth.Rect) -> float:
	return z.w - 4.0


## What the bar's middle says while a missed drop waits (BridgeFrame.cause): short of the tower, on
## the stone, on the axe-man, torn loose; a miss in a row (the drop mashed) says STEADY! instead.
## Each at most 8 letters: the middle zone has 64 px at its narrowest (180 x 291; a test checks).
const BRIDGE_WAIT: Dictionary = {
	"air": "TOO LOW", "stone": "ON STONE", "axe": "AXES!", "tore": "TORN!", "mash": "STEADY!",
}


## The wait's word and colour (orange: the sea's timing; red: the axe-man, a tear or a mashed drop); null with none
## (else a Dictionary {"text", "color"}).
static func bridge_wait_label(cause: String, streak: float) -> Variant:
	if cause == "":
		return null
	if cause != "tore" and streak >= 2.0:
		return {"text": BRIDGE_WAIT["mash"], "color": C.red}
	return {"text": BRIDGE_WAIT.get(cause), "color": C.orange if cause == "air" or cause == "stone" else C.red}


## The bar's three labels (haul left, the middle, haul right) for the phase and the input in use.
## Held, the sides haul (their arrows name the keys too) and the middle counts the men over. Before
## the drop, a touch player taps anywhere (DROP on all three); a keyboard player reads the key in
## the middle (with the count where it fits) and nothing on the sides, whose keys do not drop.
## While a missed drop waits (`wait`: bridge_wait_label's word), the middle says why and the sides
## nothing: a press drops nothing then.
static func bridge_bar_labels(L: Sideways.BridgeLayout, hold: bool, touch: bool, crossed: float, crossers: float,
		wait: String = "") -> Array[String]:
	var count: String = "%s/%s" % [BridgeView._template(crossed), BridgeView._template(crossers)]
	if hold:
		return ["< HAUL", "OVER " + count, "HAUL >"]
	if wait != "":
		return ["", wait, ""]
	if touch:
		return ["DROP", "DROP " + count, "DROP"]
	var key: String = "SPACE " + count
	return ["", key if float(key.length()) * _GLYPH <= BridgeView.bar_room(L.zones[1]) else "SPACE", ""]


## A JS `${x}` of a number: JsJson.number_text, NaN and the infinities by name.
static func _template(x: float) -> String:
	return JsNumber.to_str(x) if is_nan(x) or is_inf(x) else JsJson.number_text(x)


## Mourtzouphlos's face: Bagnaskiz in the Byzantine armour (he is the emperors' face).
const BRIDGE_EMPEROR: String = "bagnaskizEmperor"


## Mourtzouphlos's face for the dog at the ropes (`skin`): Bagnaskiz's crowned one; when the dog at
## the ropes already wears it (?as=bagnaskiz), the crowned king's, so he is never a second copy of
## the player (the same 40-px cell and anchor: his head as high over the hillock).
static func bridge_emperor(skin: String) -> String:
	return "king" if skin == BRIDGE_EMPEROR else BRIDGE_EMPEROR


## The delivered dawn sky (its size and proportion are read from the file).
const _SKY_ART: String = "minigame-art/flying-bridge-dawn.png"


## bridge_sky's result: the size the painting is reduced to and the window of it the view shows.
class SkyFit extends RefCounted:
	var dw: float
	var dh: float
	var win: Resample.PixelWindow

	func _init(p_dw: float, p_dh: float, p_win: Resample.PixelWindow) -> void:
		dw = p_dw
		dh = p_dh
		win = p_win


## The sky painting (art_w x art_h) as drawn on a board `w` wide with the sea at `sea_y`: reduced to
## dw x dh (at least as wide as the view and down to the sea, the art's proportions kept), and the
## window of it the view shows, from the left edge (its middle behind the board's) down to the sea.
static func bridge_sky(w: float, sea_y: float, art_w: float, art_h: float) -> SkyFit:
	var fit_scale: float = JsMath.max(w / art_w, sea_y / art_h)
	var dw: float = JsMath.max(w, JsMath.round(art_w * fit_scale))
	var dh: float = JsMath.max(sea_y, JsMath.round(art_h * fit_scale))
	# Where the scaled sprite stood before (its left at round(spare / 2)); `|| 0`: never -0.
	var x: float = -JsMath.round((w - dw) / 2.0)
	if x == 0.0 or is_nan(x):
		x = 0.0
	return SkyFit.new(dw, dh, Resample.PixelWindow.new(int(x), int(dh - sea_y), int(w), int(sea_y)))


## What the view reads (story/minigames/bridge.gd BridgeGame, at the end of its update and in redraw).
class BridgeFrame extends RefCounted:
	var w: float
	var h: float
	## The masonry palette: base, ink, light.
	var wall: Array
	## Who is at the ropes (Zampano's dream costume, for whoever is played).
	var skin: String
	## The player plays by touch: the bar says where to tap; otherwise it names the keys.
	var touch: bool
	var phase: String
	## The sea's clock (the waves, his idle).
	var t: float
	## The bridge's end: across the face (-1..1) and up with the swell (0..1).
	var tip_x: float
	var lift: float
	var at_tower: bool
	var openings: Array
	## The opening the axe-man holds (drop), the one the bridge bit (hold).
	var axe: float
	var bit: float
	## Seconds before the next drop (a miss shakes the bridge).
	var lock: float
	## What the wait is for (the bar's middle says it while `lock` runs), the misses in a row, and the longest wait
	## (its strip's full length).
	var cause: String
	var streak: float
	var lock_max: float
	## The ropes' needle (-needle_max..needle_max), the band the men go over in, the tear marks.
	var needle: float
	var needle_max: float
	var band: float
	var tear: float
	var crossed: float
	var crossers: float
	## The man going over now, 0..1 of the way.
	var crossing: float
	## He turns toward the rope he hauled a moment ago: -1 the left, 1 the right, 0 none.
	var lean: float
	## Mourtzouphlos's shout by his tents, and how long it still shows.
	var shout: String
	var shout_t: float
	## Upright, the story's notices end above this line (0: none showing): the shout keeps under it.
	var clear_top: float

	func _init(p_w: float = 0.0, p_h: float = 0.0, p_wall: Array = [], p_skin: String = "", p_touch: bool = false,
			p_phase: String = "drop", p_t: float = 0.0, p_tip_x: float = 0.0, p_lift: float = 0.0,
			p_at_tower: bool = false, p_openings: Array = [], p_axe: float = 0.0, p_bit: float = -1.0,
			p_lock: float = 0.0, p_cause: String = "", p_streak: float = 0.0, p_lock_max: float = 0.0,
			p_needle: float = 0.0, p_needle_max: float = 0.0, p_band: float = 0.0, p_tear: float = 0.0,
			p_crossed: float = 0.0, p_crossers: float = 0.0, p_crossing: float = 0.0, p_lean: float = 0.0,
			p_shout: String = "", p_shout_t: float = 0.0, p_clear_top: float = 0.0) -> void:
		w = p_w
		h = p_h
		wall = p_wall
		skin = p_skin
		touch = p_touch
		phase = p_phase
		t = p_t
		tip_x = p_tip_x
		lift = p_lift
		at_tower = p_at_tower
		openings = p_openings
		axe = p_axe
		bit = p_bit
		lock = p_lock
		cause = p_cause
		streak = p_streak
		lock_max = p_lock_max
		needle = p_needle
		needle_max = p_needle_max
		band = p_band
		tear = p_tear
		crossed = p_crossed
		crossers = p_crossers
		crossing = p_crossing
		lean = p_lean
		shout = p_shout
		shout_t = p_shout_t
		clear_top = p_clear_top


const _WOOD: float = 0x724934
const _HIDE: float = 0xb9895d
const _HIDE_INK: float = 0x422832
const _SEA: float = 0x194462
const _SEA_LIGHT: float = 0x3b8890
const _SKY: float = 0x4d557e
const _SKY_LOW: float = 0x827993
const _PLANK: float = 0xaf7541
const _PLANK_INK: float = 0x482c34
const _ROPE: float = 0xd8bc80
const _SCARLET: float = 0xb63846


## The dawn sky, reduced to the size it is drawn at (bridge_sky) for the view's width and sea: `_sky_for`.
var _sky: Sprite2D = Sprite2D.new()
var _sky_art: Downscale.Pixels = null
var _sky_for: String = ""
var _sky_tex: Textures.Tex = null
var _g: RingLayer.EllipseGraphics = RingLayer.EllipseGraphics.new()
var _front: SvGraphics = SvGraphics.new()
var _hero: Sprite2D
var _axeman: Sprite2D
var _crosser: Sprite2D
var _emperor: Sprite2D
var _shout: PixelText = PixelText.new("", {"color": "#c070f0", "shadow": "#000000", "align": "center"}) \
	.set_origin(0.5, 1.0)
var _labels: Array[PixelText] = []


func _init() -> void:
	Build.ensure_characters(["varangian", "knight", BRIDGE_EMPEROR])
	_sky.centered = false
	_sky.visible = false
	var sprite: Callable = func(key: String, dir: String) -> Sprite2D:
		return BridgeView._sprite(Textures.textures.get_tex(Manifest.texture_name(key, "idle", dir, 0)))
	# Dressed when the game starts (wear): his texture is set at every draw.
	_hero = Sprite2D.new()
	_hero.centered = false
	_axeman = sprite.call("varangian", "S")
	_crosser = sprite.call("knight", "N")
	# His face is set at every draw (bridge_emperor: never the one at the ropes).
	_emperor = Sprite2D.new()
	_emperor.centered = false
	_emperor.scale = Vector2(0.5, 0.5)
	var label: Callable = func() -> PixelText:
		return PixelText.new("", {"color": C.white, "shadow": "#000000"}).set_origin(0.5)
	_labels = [label.call(), label.call(), label.call()]
	for n: Node in [_sky, _g, _emperor, _axeman, _front, _crosser, _hero, _shout, _labels[0], _labels[1], _labels[2]]:
		add_child(n)
	# Read back once: paint reduces it to the size it is shown at (the code-drawn sky until then,
	# and where it cannot be read).
	_load_art()


## The TS's `tryLoadTexture(SKY_ART).then(...)`: the painting read back once it loads.
func _load_art() -> void:
	var art: Texture2D = Textures.try_load_texture(_SKY_ART)
	if art == null:
		return
	_sky_art = Downscale.read_pixels(Textures.Tex.new(Textures.Region.whole(art), 0.0, 0.0))


## A sprite of `t` anchored (0.5, 0.9) (the TS's `new Sprite(t)` and `anchor.set(0.5, 0.9)`).
static func _sprite(t: Textures.Tex) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	BridgeView._show(s, t)
	return s


## The TS `sprite.texture = t`: the anchor (0.5, 0.9) stays a fraction of the new texture's size.
static func _show(s: Sprite2D, t: Textures.Tex) -> void:
	s.texture = t.texture
	s.offset = Vector2(-0.5 * t.width(), -0.9 * t.height())


## `s.openings[k] ?? 0`: the opening's place, 0 where `k` names none (JS's undefined).
static func _at(openings: Array, k: float) -> float:
	if k < 0.0 or k >= float(openings.size()) or floorf(k) != k or openings[int(k)] == null:
		return 0.0
	return float(openings[int(k)])


## Who is at the ropes, and Mourtzouphlos's face for him (their sheets loaded if they are not yet).
func wear(skin: String) -> void:
	Build.ensure_characters([skin, BridgeView.bridge_emperor(skin)])


## The sky for a board `w` wide with the sea at `sea_y`: reduced again only when either changed (a turn).
func _fit_sky(w: float, sea_y: float) -> void:
	var art: Downscale.Pixels = _sky_art
	if art == null:
		return
	var key: String = "%sx%s" % [BridgeView._template(w), BridgeView._template(sea_y)]
	if key == _sky_for:
		return
	var fit: SkyFit = BridgeView.bridge_sky(w, sea_y, float(art.width), float(art.height))
	var tex: Textures.Tex = Downscale.reduced_texture(art, int(fit.dw), int(fit.dh), fit.win)
	_sky.texture = tex.texture if tex != null else null
	_sky.position = Vector2(0, 0)
	_sky.visible = tex != null
	# (The TS destroys the old texture: here freed with its last reference.)
	_sky_tex = tex
	_sky_for = key


func _notification(what: int) -> void:
	# The TS's destroy override: the sky's texture dropped, the painting read back let go.
	if what == NOTIFICATION_PREDELETE:
		if is_instance_valid(_sky):
			_sky.texture = null
		_sky_tex = null
		_sky_art = null


func paint(s: BridgeFrame) -> void:
	var L: Sideways.BridgeLayout = BridgeView.bridge_layout(s.w, s.h)
	var g: RingLayer.EllipseGraphics = _g
	var f: SvGraphics = _front
	g.clear()
	f.clear()
	var w: float = s.w
	var h: float = s.h
	# The sky (at least as wide as the view and down to the sea, its middle behind the tower's,
	# both edges covered: bridge_sky, drawn 1:1), and Mourtzouphlos's hillock behind the tower with
	# his scarlet tents.
	_fit_sky(w, L.sea_y)
	if not _sky.visible:
		g.rect(0.0, 0.0, w, L.sea_y).fill(_SKY)
		var horizon: float = JsMath.round(L.storey_top * 0.6)
		g.rect(0.0, horizon, w, L.sea_y - horizon).fill(_SKY_LOW)
	# Over the storey's top: the tents' finials 16 px, his head 21 (BRIDGE_HILL_TOP: keep in step).
	var hill_x: float = BridgeView.bridge_hill_x(L)
	g.ellipse(hill_x, L.storey_top + 4.0, JsMath.round(w * 0.2), 12.0).fill(0x4a5a30)
	for dx: float in [-14.0, 8.0]:
		var x: float = hill_x + dx
		var y: float = L.storey_top - 4.0
		g.poly(PackedFloat64Array([x - 7.0, y, x, y - 10.0, x + 7.0, y])).fill(_SCARLET)
		g.poly(PackedFloat64Array([x, y - 10.0, x + 7.0, y, x + 2.0, y])).fill(0x682d49)
		g.rect(x - 1.0, y - 12.0, 1.0, 3.0).fill(0xe8c040)
	# Never a second copy of the one at the ropes; shown once his sheet is in (no 'missing texture').
	var face: String = Manifest.texture_name(BridgeView.bridge_emperor(s.skin), "idle", "S", 0)
	_emperor.visible = Textures.textures.has(face)
	if _emperor.visible:
		BridgeView._show(_emperor, Textures.textures.get_tex(face))
	_emperor.position = Vector2(hill_x - 2.0, L.storey_top - 3.0)
	_shout.visible = s.shout_t > 0.0
	if _shout.visible:
		_shout.set_text(s.shout)
		# Over his hillock (or beside it), inside the view, clear of the notices and the HUD.
		var shout_y: float = BridgeView.bridge_shout_y(L, w, h, s.clear_top, _shout.text_height)
		_shout.position = Vector2(BridgeView.bridge_shout_x(L, w, shout_y, _shout.text_width), shout_y)
	# The tower: the wooden storey hung with hides, its openings, the masonry down to the sea.
	var wall_base: float = ColorUtil.hex(str(s.wall[0]))
	var wall_ink: float = ColorUtil.hex(str(s.wall[1]))
	var wall_light: float = ColorUtil.hex(str(s.wall[2]))
	var fw: float = L.face_x1 - L.face_x0
	g.rect(L.face_x0, L.storey_top, fw, L.open_y + 12.0 - L.storey_top).fill(_WOOD)
	var hx: float = L.face_x0 + 2.0
	while hx < L.face_x1 - 8.0:
		g.rect(hx, L.storey_top + 3.0, 11.0, 6.0).fill(_HIDE)
		g.rect(hx, L.storey_top + 9.0, 11.0, 1.0).fill(_HIDE_INK)
		g.rect(hx + 1.0, L.storey_top + 4.0, 9.0, 1.0).fill(0xd8ac75)
		g.rect(hx + 2.0, L.storey_top + 7.0, 1.0, 1.0).fill(0xeee0a1)
		g.rect(hx + 8.0, L.storey_top + 7.0, 1.0, 1.0).fill(0xeee0a1)
		hx += 14.0
	g.rect(L.face_x0, L.storey_top, fw, 2.0).fill(_HIDE_INK)
	var mx: float = L.face_x0
	while mx < L.face_x1:
		g.rect(mx, L.storey_top - 5.0, 6.0, 5.0).fill(_WOOD)
		mx += 10.0
	g.rect(L.face_x0, L.open_y + 12.0, fw, L.sea_y - L.open_y - 12.0).fill(wall_base)
	var wy: float = L.open_y + 12.0
	var row: int = 0
	while wy < L.sea_y:
		g.rect(L.face_x0, wy, fw, 1.0).fill(wall_ink)
		var wx: float = L.face_x0 + float(row & 1) * 8.0
		while wx < L.face_x1:
			g.rect(wx, wy + 1.0, 1.0, 7.0).fill(wall_ink)
			if wx + 13.0 < L.face_x1:
				g.rect(wx + 4.0, wy + 5.0, 6.0 + float(row % 4), 1.0).fill(wall_ink, 0.25)
			wx += 16.0
		g.rect(L.face_x0, wy + 1.0, fw, 1.0).fill(wall_light, 0.35)
		wy += 8.0
		row += 1
	var ox: Callable = func(o: float) -> float: return JsMath.round(L.cx + o * (fw / 2.0))
	for k: int in s.openings.size():
		var x: float = ox.call(float(s.openings[k]))
		var y: float = L.open_y
		g.poly(PackedFloat64Array([x - 10.0, y + 10.0, x - 10.0, y - 6.0, x - 5.0, y - 11.0, x + 5.0, y - 11.0, x + 10.0,
				y - 6.0, x + 10.0, y + 10.0])) \
			.fill(0xe9c361 if float(k) == s.bit else 0x9a6d4e).stroke(1.0, _HIDE_INK)
		g.poly(PackedFloat64Array([x - 8.0, y + 8.0, x - 8.0, y - 5.0, x - 4.0, y - 9.0, x + 4.0, y - 9.0, x + 8.0, y - 5.0,
				x + 8.0, y + 8.0])) \
			.fill(0x1a1424)
		g.rect(x - 9.0, y + 8.0, 18.0, 2.0).fill(0xfcdd79 if float(k) == s.bit else 0xc49863)
	_axeman.visible = s.phase == "drop"
	_axeman.position = Vector2(float(ox.call(BridgeView._at(s.openings, s.axe))), L.open_y + 9.0)
	# The sea, never quiet.
	g.rect(0.0, L.sea_y, w, h - L.sea_y).fill(_SEA)
	g.rect(0.0, L.sea_y, w, 2.0).fill(0x376b81)
	var sy: float = L.sea_y + 6.0
	var sk: int = 0
	while sy < h:
		var shift: float = JsMath.round(JsMath.sin(s.t * 1.3 + float(sk)) * 6.0)
		var sx: float = float(sk % 2) * 12.0 - 24.0 + shift
		while sx < w:
			g.rect(sx, sy, 10.0, 1.0).fill(_SEA_LIGHT)
			g.rect(sx + 3.0, sy + 1.0, 12.0, 1.0).fill(0x235975)
			if (JsMath.i32(floorf(sx / 24.0) + float(sk)) & 3) == 0:
				g.rect(sx + 1.0, sy - 1.0, 4.0, 1.0).fill(0x6ea5a2)
			sx += 24.0
		sy += 9.0
		sk += 1
	# The bridge's end: across the face, from the trough up to the openings.
	var tx: float
	var ty: float
	if s.phase == "hold":
		tx = float(ox.call(BridgeView._at(s.openings, s.bit))) + JsMath.round(s.needle * 12.0)
		ty = L.open_y + 6.0
	else:
		var shake: float = JsMath.round(JsMath.sin(s.t * 60.0) * 2.0 * JsMath.min(1.0, s.lock)) if s.lock > 0.0 else 0.0
		tx = JsMath.round(L.cx + s.tip_x * (fw / 2.0)) + shake
		ty = JsMath.round(L.low_y + (L.open_y + 6.0 - L.low_y) * s.lift)
	# The ship: the hull covered with timber and vine-cuttings, the mast, the bridge, its ropes.
	var hull_w: float = JsMath.round(w * 0.5)
	f.poly(PackedFloat64Array([L.cx - hull_w / 2.0, L.deck_y, L.cx + hull_w / 2.0, L.deck_y, L.cx + hull_w / 2.0 - 10.0,
			L.deck_y + 16.0, L.cx - hull_w / 2.0 + 10.0, L.deck_y + 16.0])).fill(0x4a2e18)
	f.rect(L.cx - hull_w / 2.0 + 4.0, L.deck_y + 3.0, hull_w - 8.0, 2.0).fill(0xc0864e)
	f.rect(L.cx - hull_w / 2.0 + 7.0, L.deck_y + 8.0, hull_w - 14.0, 2.0).fill(0x855239)
	f.rect(L.cx - hull_w / 2.0, L.deck_y - 3.0, hull_w, 4.0).fill(0x48664a)
	var vx: float = L.cx - hull_w / 2.0 + 2.0
	while vx < L.cx + hull_w / 2.0 - 2.0:
		f.rect(vx, L.deck_y - 4.0 + float(JsMath.shr(vx, 2.0) & 1), 3.0, 1.0).fill(0x83935b)
		vx += 5.0
	f.rect(L.cx - 2.0, L.mast_top_y - 14.0, 4.0, L.deck_y - L.mast_top_y + 14.0).fill(0x70412d)
	f.rect(L.cx - 1.0, L.mast_top_y - 14.0, 1.0, L.deck_y - L.mast_top_y + 14.0).fill(0xbe845a)
	var bx: float = L.cx
	var by: float = L.mast_top_y
	f.poly(PackedFloat64Array([bx - 6.0, by, bx + 6.0, by, tx + 4.0, ty, tx - 4.0, ty])).fill(_PLANK) \
		.stroke(1.0, _PLANK_INK)
	for k: int in range(1, 6):
		var t: float = float(k) / 6.0
		var x: float = bx + (tx - bx) * t
		var y: float = by + (ty - by) * t
		var half: float = 6.0 - 2.0 * t
		f.rect(JsMath.round(x - half), JsMath.round(y), JsMath.round(half * 2.0), 1.0).fill(_PLANK_INK)
	f.move_to(L.cx, L.mast_top_y - 14.0).line_to(tx - 4.0, ty - 6.0).stroke(1.0, _ROPE)
	f.move_to(L.cx, L.mast_top_y - 14.0).line_to(tx + 4.0, ty - 6.0).stroke(1.0, _ROPE)
	f.move_to(tx, ty).line_to(L.cx - 10.0, L.deck_y - 10.0).stroke(1.0, _ROPE, 0.8)
	if s.phase == "drop" and s.at_tower:
		Retro.frame_rect(f, tx - 6.0, ty - 3.0, 12.0, 6.0, ColorUtil.hex(C.red if s.lock > 0.0 else C.yellow))
	# Zampanò at the ropes (idle, turned a moment toward the rope he hauled); the man going over.
	_hero.position = Vector2(L.cx - 12.0, L.deck_y + 2.0)
	var idle: Manifest.AnimDef = (Manifest.CHARACTERS[s.skin] as Manifest.CharacterDef).anims.get("idle")
	var dir: String = "NW" if s.lean < 0.0 else ("NE" if s.lean > 0.0 else "N")
	BridgeView._show(_hero, Textures.textures.get_tex(Manifest.texture_name(s.skin, "idle", dir,
		AnimationTiming.animation_frame(idle, s.t) if idle != null else 0)))
	_crosser.visible = s.phase == "hold"
	if _crosser.visible:
		var along: float = JsMath.min(1.0, s.crossing)
		_crosser.position = Vector2(JsMath.round(bx + (tx - bx) * along), JsMath.round(by + (ty - by) * along))
		var knight: Manifest.CharacterDef = Manifest.CHARACTERS["knight"]
		var walk: Manifest.AnimDef = knight.anims.get("walk")
		var frames: float = float(walk.frames) if walk != null else 1.0
		BridgeView._show(_crosser, Textures.textures.get_tex(Manifest.texture_name("knight", "walk", "N",
			int(JsMath.rem(floorf(s.t * 8.0), frames)))))
		# A man of the 120 px cast goes over at the 40 px men's size: the bridge, the tower's opening
		# and the axe-man are drawn for them.
		var shrink: float = (1.0 - 0.35 * along) * JsMath.min(1.0, 40.0 / float(knight.frame_w))
		_crosser.scale = Vector2(shrink, shrink)
	_draw_bar(s, L)


## The bar: three zones (haul left, drop / the count and the ropes' needle, haul right).
func _draw_bar(s: BridgeFrame, L: Sideways.BridgeLayout) -> void:
	var f: SvGraphics = _front
	for z: Depth.Rect in L.zones:
		f.rect(z.x, z.y, z.w, z.h).fill(0x000000, 0.55)
		Retro.frame_rect(f, z.x, z.y, z.w, z.h, ColorUtil.hex(C.yellow))
	var mid: Callable = func(z: Depth.Rect) -> PackedFloat64Array:
		return PackedFloat64Array([JsMath.round(z.x + z.w / 2.0), JsMath.round(z.y + z.h / 2.0)])
	var left: Depth.Rect = L.zones[0]
	var middle: Depth.Rect = L.zones[1]
	var right: Depth.Rect = L.zones[2]
	var hold: bool = s.phase == "hold"
	# A missed drop's wait: why, in the middle, over a strip that empties as it runs out.
	var wait: Variant = BridgeView.bridge_wait_label(s.cause, s.streak) if not hold and s.lock > 0.0 else null
	var wait_text: Variant = (wait as Dictionary).get("text") if wait != null else null
	var texts: Array[String] = BridgeView.bridge_bar_labels(L, hold, s.touch, s.crossed, s.crossers,
		str(wait_text) if wait_text != null else "")
	for k: int in _labels.size():
		if k == 1 and wait != null:
			_labels[k].set_text([{"text": wait_text, "color": (wait as Dictionary)["color"]}])
		else:
			_labels[k].set_text(texts[k])
	var at_left: PackedFloat64Array = mid.call(left)
	_labels[0].position = Vector2(at_left[0], at_left[1])
	var at_right: PackedFloat64Array = mid.call(right)
	_labels[2].position = Vector2(at_right[0], at_right[1])
	var at_middle: PackedFloat64Array = mid.call(middle)
	var mx: float = at_middle[0]
	var my: float = at_middle[1]
	if not hold and wait == null:
		_labels[1].position = Vector2(mx, my)
		return
	_labels[1].position = Vector2(mx, my - 4.0)
	var gx: float = middle.x + 6.0
	var gw: float = middle.w - 12.0
	var gy: float = middle.y + middle.h - 7.0
	if wait != null:
		# The longer the wait (a mashed drop), the longer the strip; it shrinks to the middle.
		var length: float = JsMath.max(1.0, JsMath.round(gw * JsMath.min(1.0, s.lock / s.lock_max)))
		f.rect(gx + floorf((gw - length) / 2.0), gy, length, 4.0).fill(ColorUtil.hex(str((wait as Dictionary)["color"])))
		return
	# The ropes' needle: the band the men go over in, the tear marks, the needle.
	var at: Callable = func(v: float) -> float: return JsMath.round(gx + gw / 2.0 + (v / s.needle_max) * (gw / 2.0))
	f.rect(gx, gy, gw, 4.0).fill(0x3a1a1a)
	f.rect(at.call(-s.band), gy, float(at.call(s.band)) - float(at.call(-s.band)), 4.0).fill(0x2a7a3a)
	f.rect(at.call(-s.tear), gy - 1.0, 1.0, 6.0).fill(ColorUtil.hex(C.red))
	f.rect(at.call(s.tear), gy - 1.0, 1.0, 6.0).fill(ColorUtil.hex(C.red))
	f.rect(float(at.call(s.needle)) - 1.0, gy - 2.0, 3.0, 8.0).fill(ColorUtil.hex(C.yellow))
