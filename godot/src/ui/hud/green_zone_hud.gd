## Port of src/ui/hud/greenZoneHud.ts
## The retro neon HUD, laid out like the video (portrait):
## top-left stats box + stars, top-right lives / HUNGER / MENU,
## bottom-left radar, bottom SCORE + zone, TIME box + Level box.
## Held sideways everything goes along the top instead (green_zone_hud_layout.gd).
##
## (The TS "extends Container" is a Node2D; its `root` getter returns the HUD itself. The interfaces RadarDot and
## HudState are the inner classes `Hud.RadarDot` (its optional `blink` false when left out, its optional `size` null)
## and `Hud.HudState` (its keys in snake_case: `zone_name`; its `exit` `{ dx, dy }` the inner class `Hud.Offset`); the
## texts are PixelTexts, the boxes and MENU's lines SvGraphics, the stars and the face Sprite2Ds (PIXI's `new
## Sprite(texture)`: `_sprite`, a texture changed keeping the first one's anchor as a fraction, `_retexture`). A
## container's `alpha` is its `modulate.a`. Renamed (GDScript names): `setMenuEnabled` is `set_menu_enabled`; the private
## `input` is `_sv_input` (Node has `_input`), `boxes`, `pees`, `poops`, `treats`, `stars`, `lives`, `face`,
## `hungerLabel`, `hungerBar`, `menu`, `menuLabel`, `radar`, `score`, `zone`, `time`, `level`, `clock`, `lastStars`,
## `starFlash`, `flash`, `last`, `laidOut` (an inner `LaidOut`, or null), `layoutSideways`, `menuEnabled` are `_boxes`,
## `_pees`, `_poops`, `_treats`, `_stars`, `_lives`, `_face`, `_hunger_label`, `_hunger_bar`, `_menu`, `_menu_label`,
## `_radar`, `_score`, `_zone`, `_time`, `_level`, `_clock`, `_last_stars`, `_star_flash`, `_flash`, `_last` (Dictionaries
## with the TS's keys, in its order), `_laid_out`, `_layout_sideways`, `_menu_enabled`; HungerBar's and Radar's `draw`
## are `paint`; the module's `M` is `_M`. update's `s[k]` is `s.get(k)`.)
class_name Hud
extends Node2D

## One dot of the radar.
class RadarDot extends RefCounted:
	## Offset from Zampanò in screen px.
	var dx: float
	var dy: float
	var color: float
	var blink: bool
	## A float, or null (the TS undefined: 2 px).
	var size: Variant

	func _init(p_dx: float = 0.0, p_dy: float = 0.0, p_color: float = 0.0, p_size: Variant = null,
			p_blink: bool = false) -> void:
		dx = p_dx
		dy = p_dy
		color = p_color
		size = p_size
		blink = p_blink

## An offset in screen px (the TS `{ dx, dy }`).
class Offset extends RefCounted:
	var dx: float
	var dy: float

	func _init(p_dx: float = 0.0, p_dy: float = 0.0) -> void:
		dx = p_dx
		dy = p_dy

class HudState extends RefCounted:
	var pees: float
	var poops: float
	var treats: float
	var stars: float
	var lives: float
	## 0..1
	var hunger: float
	var score: float
	var time: float
	var zone_name: String
	var level: float
	var radar: Array[RadarDot] = []
	## Exit offset in screen px.
	var exit: Offset = Offset.new()

## The view and the hand a layout was made for (the TS `{ w, h, leftHanded }`).
class LaidOut extends RefCounted:
	var w: float
	var h: float
	var left_handed: bool

	func _init(p_w: float, p_h: float, p_left_handed: bool) -> void:
		w = p_w
		h = p_h
		left_handed = p_left_handed

const _M: float = 3.0

## It is its own root (callers read `.root`).
var root: Hud:
	get:
		return self
var _boxes: SvGraphics = SvGraphics.new()
var _pees: PixelText = PixelText.new("", {"glow": "self", "glow_alpha": 0.35, "shadow": "#120818"})
var _poops: PixelText = PixelText.new("", {"glow": "self", "glow_alpha": 0.35, "shadow": "#120818"})
var _treats: PixelText = PixelText.new("", {"glow": "self", "glow_alpha": 0.35, "shadow": "#120818"})
var _stars: Array[Sprite2D] = []
var _lives: PixelText = PixelText.new("", {"color": Config.C.paleRose, "glow": Config.C.red, "glow_alpha": 0.5})
var _face: Sprite2D = Hud._sprite(Textures.textures.get_tex(Manifest.sprite_name("dogFace")))
var _hunger_label: PixelText = PixelText.new("HUNGER", {"color": Config.C.yellow, "glow": "self", "glow_alpha": 0.35,
	"shadow": "#120818"}).set_origin(1, 0)
var _hunger_bar: HungerBar = HungerBar.new()
var _menu: SvGraphics = SvGraphics.new()
var _menu_label: PixelText = PixelText.new("MENU", {"color": Config.C.yellow, "glow": "self", "glow_alpha": 0.35,
	"shadow": "#120818"}).set_origin(1, 0)
var _radar: Radar = Radar.new()
var _score: PixelText = PixelText.new("", {"color": Config.C.cyan, "glow": "self", "glow_alpha": 0.35,
	"shadow": "#120818"})
var _zone: PixelText = PixelText.new("", {"color": Config.C.green, "glow": "self", "glow_alpha": 0.35,
	"shadow": "#120818"}).set_origin(1, 0)
var _time: PixelText = PixelText.new("", {"glow": "self", "glow_alpha": 0.35, "shadow": "#120818"})
var _level: PixelText = PixelText.new("", {"color": Config.C.hotPink, "outline": "#ffe6f6", "glow": Config.C.hotPink,
	"glow_alpha": 0.3}).set_origin(0.5, 0)
var _clock: float = 0.0
var _last_stars: float = -1.0
## Seconds left of the star row's blink (the stars changed).
var _star_flash: float = 0.0
## Remaining flash time per stat (value turns white when it changes).
var _flash: Dictionary[String, float] = {"pees": 0.0, "poops": 0.0, "treats": 0.0, "lives": 0.0, "score": 0.0}
var _last: Dictionary[String, float] = {"pees": -1.0, "poops": -1.0, "treats": -1.0, "lives": -1.0, "score": -1.0}
var _sv_input: SvInput

func _init(p_input: SvInput) -> void:
	_sv_input = p_input
	for _k: int in 5:
		var s: Sprite2D = Hud._sprite(Textures.textures.get_tex(Manifest.sprite_name("star", 0)))
		_stars.push_back(s)
	root.add_child(_boxes)
	root.add_child(_radar)
	root.add_child(_pees)
	root.add_child(_poops)
	root.add_child(_treats)
	for s: Sprite2D in _stars:
		root.add_child(s)
	root.add_child(_lives)
	root.add_child(_face)
	root.add_child(_hunger_label)
	root.add_child(_hunger_bar)
	root.add_child(_menu)
	root.add_child(_menu_label)
	root.add_child(_score)
	root.add_child(_zone)
	root.add_child(_time)
	root.add_child(_level)

func layout(w: float, h: float) -> void:
	_laid_out = LaidOut.new(w, h, _sv_input.left_handed)
	# Held sideways (OPTIONS > LANDSCAPE): all along the top (green_zone_hud_layout.gd).
	if Display.is_landscape(w, h):
		_layout_sideways(w, h)
		return
	var g: SvGraphics = _boxes
	g.clear()
	# Stats box
	var stats_w: float = 92.0
	Retro.retro_box(g, _M, _M, stats_w, 33, Config.C.red, Config.C.yellow)
	_pees.position = Vector2(_M + 4.0, _M + 4.0)
	_poops.position = Vector2(_M + 4.0, _M + 14.0)
	_treats.position = Vector2(_M + 4.0, _M + 24.0)
	for k: int in _stars.size():
		_stars[k].position = Vector2(_M + 2.0 + float(k) * 13.0, _M + 37.0)
	# Lives box + face
	var face_x: float = w - _M - 17.0
	_face.position = Vector2(face_x, _M)
	Retro.retro_box(g, face_x - 28.0, _M + 1.0, 26, 13, Config.C.red, "#a01020", 0.45)
	_lives.position = Vector2(face_x - 24.0, _M + 4.0)
	# Hunger
	var hunger_w: float = JsMath.min(88.0, floorf(w * 0.42))
	_hunger_label.position = Vector2(w - _M, _M + 18.0)
	_hunger_bar.layout(w - _M - hunger_w, _M + 28.0, hunger_w)
	# Menu
	_menu.clear()
	var mx: float = w - _M - 14.0
	var my: float = _M + 39.0
	for k: int in 3:
		_menu.rect(mx, my + float(k) * 3.0, 14, 1).fill(ColorUtil.hex(Config.C.yellow))
	_menu_label.position = Vector2(w - _M, my + 10.0)
	# Keeps its state: a resize must not turn it on under the title or a pause menu.
	_sv_input.set_button("menu", "menu", w - _M - 16.0, my + 8.0, 16, _menu_enabled)
	# Bottom
	var time_y: float = h - _M - 15.0
	Retro.retro_box(g, _M, time_y, 98, 15, Config.C.red, Config.C.yellow)
	_time.position = Vector2(_M + 5.0, time_y + 4.0)
	var lvl_w: float = 70.0
	Retro.retro_box(g, w - _M - lvl_w, time_y, lvl_w, 15, Config.C.yellow, Config.C.red)
	_level.position = Vector2(w - _M - lvl_w / 2.0, time_y + 4.0)
	_score.position = Vector2(_M + 2.0, time_y - 12.0)
	_zone.position = Vector2(w - _M - 1.0, time_y - 12.0)
	# Clear of the buttons: bottom left for the right hand, bottom right when they are mirrored
	# to the left (CONTROLS > HAND), where BARK would cover it.
	var radar_x: float = w - _M - Radar.RADAR_R - 2.0 if _sv_input.left_handed else _M + Radar.RADAR_R + 2.0
	_radar.set_center(radar_x, time_y - 16.0 - Radar.RADAR_R)
	_last_stars = -1.0

## The view and the hand the layout was made for: the hand can change mid-walk (CONTROLS, from the
## pause menu) with no resize, and the radar must move off the mirrored buttons.
var _laid_out: LaidOut = null

## The HUD on a view wider than tall: every piece along the top, the thumbs' corners left free.
func _layout_sideways(w: float, h: float) -> void:
	var p: GreenZoneHudLayout.GreenZoneHudLandscape = GreenZoneHudLayout.green_zone_hud_landscape(w, h,
		_sv_input.left_handed, Radar.RADAR_R)
	var g: SvGraphics = _boxes
	g.clear()
	Retro.retro_box(g, p.stats.x, p.stats.y, p.stats.w, p.stats.h, Config.C.red, Config.C.yellow)
	_pees.position = Vector2(p.stats.x + 4.0, p.stats.y + 4.0)
	_poops.position = Vector2(p.stats.x + 4.0, p.stats.y + 14.0)
	_treats.position = Vector2(p.stats.x + 4.0, p.stats.y + 24.0)
	for k: int in _stars.size():
		_stars[k].position = Vector2(p.stars.x + float(k) * GreenZoneHudLayout.STAR_STEP, p.stars.y)
	_face.position = Vector2(p.face.x, p.face.y)
	Retro.retro_box(g, p.lives.x, p.lives.y, p.lives.w, p.lives.h, Config.C.red, "#a01020", 0.45)
	_lives.position = Vector2(p.lives.x + 4.0, p.lives.y + 3.0)
	_hunger_label.position = Vector2(p.hunger_label.x, p.hunger_label.y)
	_hunger_bar.layout(p.hunger.x, p.hunger.y, p.hunger.w)
	_menu.clear()
	for k: int in 3:
		_menu.rect(p.menu_icon.x, p.menu_icon.y + float(k) * 3.0, 14, 1).fill(ColorUtil.hex(Config.C.yellow))
	_menu_label.position = Vector2(p.menu_label.x, p.menu_label.y)
	_sv_input.set_button("menu", "menu", p.menu_button.x, p.menu_button.y, p.menu_button.r, _menu_enabled)
	Retro.retro_box(g, p.time.x, p.time.y, p.time.w, p.time.h, Config.C.red, Config.C.yellow)
	_time.position = Vector2(p.time.x + 5.0, p.time.y + 4.0)
	_score.position = Vector2(p.score.x, p.score.y)
	Retro.retro_box(g, p.level.x, p.level.y, p.level.w, p.level.h, Config.C.yellow, Config.C.red)
	_level.position = Vector2(p.level.x + p.level.w / 2.0, p.level.y + 4.0)
	_zone.position = Vector2(p.zone.x, p.zone.y)
	_radar.set_center(p.radar.x, p.radar.y)
	_last_stars = -1.0

## The MENU button (one per game: SvInput's `menu` button is shared by every HUD).
var _menu_enabled: bool = true

func set_menu_enabled(on: bool) -> void:
	_menu_enabled = on
	var b: InputTypes.VirtualButton = _sv_input.buttons.get("menu")
	if b != null:
		b.enabled = on

func update(s: HudState, dt: float) -> void:
	_clock += dt
	# The radar keeps clear of the buttons when the hand changes (CONTROLS, from the pause menu).
	var laid: LaidOut = _laid_out
	if laid != null and laid.left_handed != _sv_input.left_handed:
		layout(laid.w, laid.h)
	for k: String in ["pees", "poops", "treats", "lives", "score"]:
		var v: float = s.get(k)
		if _last[k] != -1.0 and _last[k] != v:
			_flash[k] = 0.35
		_last[k] = v
		_flash[k] = JsMath.max(0.0, _flash[k] - dt)
	var hot: Callable = func(k: String, color: String) -> String:
		return Config.C.white if _flash[k] > 0 and JsMath.rem(floorf(_flash[k] * 16.0), 2.0) == 0.0 else color
	_pees.set_text([
		{"text": "PEES: ", "color": Config.C.yellow},
		{"text": JsNumber.to_str(s.pees), "color": hot.call("pees", Config.C.cyan)},
	])
	_poops.set_text([
		{"text": "POOPS: ", "color": Config.C.orange},
		{"text": JsNumber.to_str(s.poops), "color": hot.call("poops", Config.C.cyan)},
	])
	_treats.set_text([
		{"text": "TREATS: ", "color": Config.C.pink},
		{"text": JsNumber.to_str(s.treats), "color": hot.call("treats", Config.C.magenta)},
	])
	if s.stars != _last_stars:
		# Not at a layout (_last_stars -1): only a real change blinks.
		if _last_stars != -1.0:
			_star_flash = Config.FX.STAR_FLASH
		_last_stars = s.stars
		for k: int in _stars.size():
			var v: int = 0 if s.stars >= k + 1 else (1 if s.stars >= k + 0.5 else 2)
			Hud._retexture(_stars[k], Textures.textures.get_tex(Manifest.sprite_name("star", v)))
	# The row blinks like the lives counter (below) when the stars change.
	_star_flash = JsMath.max(0.0, _star_flash - dt)
	var stars_on: bool = _star_flash <= 0 or JsMath.rem(floorf(_star_flash * 16.0), 2.0) == 0.0
	for sp: Sprite2D in _stars:
		sp.visible = stars_on
	_lives.set_text("%sx" % JsNumber.to_str(s.lives))
	_lives.visible = _flash["lives"] <= 0 or JsMath.rem(floorf(_flash["lives"] * 16.0), 2.0) == 0.0
	_score.set_text([
		{"text": "SCORE: ", "color": Config.C.cyan},
		{"text": Scoring.format_score(s.score), "color": hot.call("score", Config.C.cyan)},
	])
	_zone.set_text(s.zone_name)
	_time.set_text([
		{"text": "TIME: ", "color": Config.C.green},
		{"text": Scoring.format_time(s.time), "color": Config.C.paleRose},
	])
	_level.set_text("Level %s" % JsNumber.to_str(s.level))
	_hunger_bar.paint(s.hunger, _clock)
	_radar.paint(s, _clock)
	var menu_btn: InputTypes.VirtualButton = _sv_input.buttons.get("menu")
	_menu.modulate.a = 0.5 if menu_btn != null and menu_btn.pressed else 1.0

## PIXI's `new Sprite(texture)`: the texture drawn with its default anchor at the node's origin (godot/CLAUDE.md,
## rule 9).
static func _sprite(tex: Textures.Tex) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	s.texture = tex.texture
	s.offset = Vector2(-tex.anchor_x, -tex.anchor_y)
	s.set_meta("anchor", PackedFloat64Array([tex.anchor_x / tex.width(), tex.anchor_y / tex.height()]))
	return s

## A PIXI sprite's `texture = t`: the sprite keeps its anchor as a fraction of the size (the first texture's).
static func _retexture(s: Sprite2D, tex: Textures.Tex) -> void:
	var anchor: PackedFloat64Array = s.get_meta("anchor")
	s.texture = tex.texture
	s.offset = Vector2(-anchor[0] * tex.width(), -anchor[1] * tex.height())
