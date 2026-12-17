## Port of src/ui/minigames/laddersView.ts
## The siege ladders' screen (5.2): the wall (in the chapter's masonry) on the ground at its foot,
## three ladders, the stones coming down them, Zampanò climbing (in the costume of the dog played),
## the band under the HUD the parapet and the stones come down from under (a stone still under it,
## or still on the parapet, blinks over its ladder in the band's foot) and the count with its hint.
## Drawn from the game's state at the end of each update, and again when the screen turns.
##
## Godot (a Node2D, the TS Container): the interface LaddersFrame is the inner class `LaddersView.LaddersFrame` (its
## keys in snake_case: `hit_t`; `layout` a Sideways.LaddersLayout, a Sideways.LaddersSideways sideways; `wall` an Array
## of three colour Strings; `stones` an Array[Ladders.Stone]); the TS's `draw(s)` is `paint(s)` (CanvasItem has a
## `draw` signal), its private `drawZones` is `_draw_zones`, its private members `_masonry`, `_g`, `_hero`, `_info`,
## `_cover`, `_sides`, `_info_w`, `_skin`; the module's `GROUND` and `cycleFrame` are `_GROUND` and `_cycle_frame`.
## draw's local `y` (a rung's screen y) is the static `_rung_y` (the frame passed), drawZones' `mid` the static `_mid`. PIXI's TilingSprite
## is the inner class `LaddersView.Masonry` (World.Backdrop's tiling with an optional texture: PIXI's empty texture, 1 x
## 1, until the art loads). A sprite is a Sprite2D with `centered` off and its offset at minus PIXI's anchor (0.5, 0.9) of
## the texture it shows, kept as a fraction when the texture changes (`_show`). The TS's `void ensureCharacters(...)`
## (async) is the synchronous `Build.ensure_characters`. The masonry's art loads at once (Godot loads synchronously:
## DECISIONS.md, "Loading is synchronous"): the TS's `tryLoadTexture(...).then(...)` is `_load_art()`, called where the
## TS starts the load (the constructor's end), so the drawn wall shows only where the art is missing (in the TS, also on
## the frames before the load lands). Nearest sampling (the TS sets the art's `scaleMode`) is the project's default.
class_name LaddersView
extends Node2D

## The ground at the wall's foot, under rung 0: earth, and its lit edge.
const _GROUND: Array[int] = [0x5a4632, 0x7a6244]

const C := Config.C


## Frame `k` of a looping cycle, wrapped to the frames this character's sheet has for `anim`.
static func _cycle_frame(key: String, anim: String, k: float) -> int:
	var def: Manifest.AnimDef = (Manifest.CHARACTERS[key] as Manifest.CharacterDef).anims.get(anim)
	var n: float = float(def.frames) if def != null else 1.0
	return int(JsMath.rem(JsMath.rem(floorf(k), n) + n, n))


## What the view reads from the game (story/minigames/action.gd ActionGames.LaddersGame.redraw).
class LaddersFrame extends RefCounted:
	var w: float
	var h: float
	## Upright or sideways (ui/minigames/sideways.gd: ladders_upright, ladders_sideways).
	var layout: Sideways.LaddersLayout
	## The masonry palette: base, ink, light.
	var wall: Array
	## The rungs climbed (whole), and to the top.
	var rung: float
	var rungs: float
	## Where he is drawn (rungs: between two while he slides after a hit).
	var height: float
	var lane: float
	var hit_t: float
	var stones: Array[Ladders.Stone]
	## The hints speak to a touch player (else they name the keys).
	var touch: bool
	## The game's clock (s): the warnings blink by it.
	var time: float

	func _init(p_w: float = 0.0, p_h: float = 0.0, p_layout: Sideways.LaddersLayout = null, p_wall: Array = [],
			p_rung: float = 0.0, p_rungs: float = 0.0, p_height: float = 0.0, p_lane: float = 0.0, p_hit_t: float = 0.0,
			p_stones: Array[Ladders.Stone] = [], p_touch: bool = false, p_time: float = 0.0) -> void:
		w = p_w
		h = p_h
		layout = p_layout
		wall = p_wall
		rung = p_rung
		rungs = p_rungs
		height = p_height
		lane = p_lane
		hit_t = p_hit_t
		stones = p_stones
		touch = p_touch
		time = p_time


## PIXI's TilingSprite as the masonry uses it: `tex` (null: PIXI's empty texture, 1 x 1) repeated over `area_w` x
## `area_h` px from its top-left, the texture's origin at (`tile_x`, `tile_y`) of it (PIXI's tilePosition), drawn in
## `_draw()` (World.Backdrop's tiling).
class Masonry extends Node2D:
	var tex: Textures.Tex = null
	var area_w: float = 1.0
	var area_h: float = 1.0
	var tile_x: float = 0.0
	var tile_y: float = 0.0

	## The TS `setSize(w, h)`.
	func set_area(w: float, h: float) -> void:
		if w == area_w and h == area_h:
			return
		area_w = w
		area_h = h
		queue_redraw()

	## The TS `tilePosition.y = y`.
	func set_tile_y(y: float) -> void:
		if y == tile_y:
			return
		tile_y = y
		queue_redraw()

	## The TS `texture = t`.
	func set_texture(t: Textures.Tex) -> void:
		tex = t
		queue_redraw()

	func _draw() -> void:
		if tex == null:
			return
		var r: Textures.Region = tex.region
		var tw: float = r.w
		var th: float = r.h
		if tw <= 0.0 or th <= 0.0:
			return
		var y: float = tile_y - th * ceilf(tile_y / th)
		while y < area_h:
			var y0: float = maxf(y, 0.0)
			var y1: float = minf(y + th, area_h)
			var x: float = tile_x - tw * ceilf(tile_x / tw)
			while x < area_w:
				var x0: float = maxf(x, 0.0)
				var x1: float = minf(x + tw, area_w)
				if x1 > x0 and y1 > y0:
					draw_texture_rect_region(r.texture, Rect2(x0, y0, x1 - x0, y1 - y0),
						Rect2(r.x + (x0 - x), r.y + (y0 - y), x1 - x0, y1 - y0))
				x += tw
			y += th


var _masonry: Masonry = Masonry.new()
var _g: SvGraphics = SvGraphics.new()
var _hero: Sprite2D
var _info: PixelText = PixelText.new("", {"color": C.white, "shadow": "#000000", "align": "center"}).set_origin(0.5, 0.0)
## The band under the HUD the wall comes down from under, with the warnings in its foot.
var _cover: SvGraphics = SvGraphics.new()
## Sideways, the bar's side zones' names (made on the first sideways frame); `_info` names the middle. Empty: the TS's
## null.
var _sides: Array[PixelText] = []
## The upright info line's width, set when the screen changes, not every frame (set_style redraws the text).
var _info_w: float = -1.0
var _skin: String


## `skin`: the dog climbing (ctx.costume(dream_skin()): Zampanò, or the dog played with `?as=`).
func _init(skin: String) -> void:
	_skin = skin
	_masonry.visible = false
	Build.ensure_characters([skin])
	_hero = Sprite2D.new()
	_hero.centered = false
	LaddersView._show(_hero, Textures.textures.get_tex(Manifest.texture_name(skin, "walk", "N", 0)))
	for n: Node in [_masonry, _g, _hero, _cover, _info]:
		add_child(n)
	_load_art()


## The TS's `tryLoadTexture('minigame-art/zara-masonry.png').then(...)`: the masonry's art shown once it loads.
func _load_art() -> void:
	var art: Texture2D = Textures.try_load_texture("minigame-art/zara-masonry.png")
	if art == null:
		return
	_masonry.set_texture(Textures.Tex.new(Textures.Region.whole(art), 0.0, 0.0))
	_masonry.visible = true


## The TS `sprite.texture = t`: the anchor (0.5, 0.9) stays a fraction of the new texture's size.
static func _show(s: Sprite2D, t: Textures.Tex) -> void:
	s.texture = t.texture
	s.offset = Vector2(-0.5 * t.width(), -0.9 * t.height())


## draw's `y`: whole pixels, so the rungs stay crisp while he slides between two of them.
static func _rung_y(s: LaddersFrame, r: float) -> float:
	return JsMath.round(Sideways.ladders_rung_y(s.layout, s.height, r))


func paint(s: LaddersFrame) -> void:
	var w: float = s.w
	var h: float = s.h
	var L: Sideways.LaddersLayout = s.layout
	var top: float = LaddersView._rung_y(s, s.rungs)
	var g: SvGraphics = _g
	g.clear()
	var wall_base: float = ColorUtil.hex(str(s.wall[0]))
	var wall_ink: float = ColorUtil.hex(str(s.wall[1]))
	var wall_light: float = ColorUtil.hex(str(s.wall[2]))
	var scroll: float = JsMath.round(LaddersView._rung_y(s, 0.0) - L.base)
	if _masonry.visible:
		_masonry.set_area(w, h)
		_masonry.set_tile_y(scroll)
	else:
		g.rect(0.0, 0.0, w, h).fill(wall_ink)
		var off: float = JsMath.rem(scroll, 10.0)
		var yy: float = off - 10.0
		var row: float = floorf(scroll / 10.0)
		while yy < h:
			var x: float = -float(JsMath.i32(row) & 1) * 10.0
			while x < w:
				g.rect(x, yy, 19.0, 9.0).fill(wall_base)
				g.rect(x + 1.0, yy, 17.0, 1.0).fill(wall_light)
				x += 20.0
			yy += 10.0
			row += 1.0
	if top > -10.0:
		g.rect(0.0, top - 30.0, w, 26.0).fill(wall_base)
		g.rect(0.0, top - 30.0, w, 2.0).fill(wall_light)
		g.rect(0.0, top - 16.0, w, 3.0).fill(wall_ink)
		g.rect(0.0, top - 13.0, w, 1.0).fill(wall_light)
		var x: float = 0.0
		while x < w:
			g.rect(x, top - 40.0, 14.0, 12.0).fill(wall_base)
			g.rect(x + 1.0, top - 40.0, 12.0, 1.0).fill(wall_light)
			g.rect(x + 4.0, top - 37.0, 5.0, 8.0).fill(wall_ink)
			g.rect(x + 5.0, top - 29.0, 4.0, 1.0).fill(wall_light)
			x += 24.0
	# The ground at the wall's foot, under rung 0: just under him at the start, then scrolled down
	# and off as he climbs. The ladders stand on it.
	var foot: float = LaddersView._rung_y(s, 0.0) + 6.0
	if foot < h:
		g.rect(0.0, foot, w, h - foot).fill(_GROUND[0])
		g.rect(0.0, foot, w, 2.0).fill(_GROUND[1])
	var l: float = 0.0
	while l < Ladders.LADDER_LANES:
		var x: float = Sideways.ladder_x(w, l)
		var start: float = JsMath.max(top - 6.0, 0.0)
		var end: float = JsMath.min(h, foot)
		if end > start:
			for rail: float in [x - 11.0, x + 7.0]:
				g.rect(rail, start, 4.0, end - start).fill(0x3d292b)
				g.rect(rail + 1.0, start, 2.0, end - start).fill(0xa67247)
				g.rect(rail + 1.0, start, 1.0, end - start).fill(0xd0975c)
		var r: float = 0.0
		while r <= s.rungs:
			var ry: float = LaddersView._rung_y(s, r)
			if not (ry < -5.0 or ry > h + 5.0):
				g.rect(x - 10.0, ry, 20.0, 4.0).fill(0x38252b)
				g.rect(x - 9.0, ry, 18.0, 2.0).fill(0xc08a53)
				g.rect(x - 9.0, ry, 2.0, 2.0).fill(0xead095)
				g.rect(x + 7.0, ry, 2.0, 2.0).fill(0xead095)
			r += 1.0
		l += 1.0
	# The band under the HUD: the parapet and the stones come down from under it.
	var cover: SvGraphics = _cover
	cover.clear()
	cover.rect(0.0, 0.0, w, L.cover).fill(wall_ink)
	cover.rect(0.0, L.cover - 2.0, w, 2.0).fill(wall_light)
	for f: Ladders.Stone in s.stones:
		var x: float = Sideways.ladder_x(w, f.lane)
		var fy: float = LaddersView._rung_y(s, f.r)
		# On the parapet, or still falling under the band: its warning blinks over its ladder.
		if f.warn > 0.0 or fy + 6.0 <= L.cover:
			# (`Math.floor(time * 10) % 2` as JS reads a number: 0 and NaN are false.)
			var blink: float = JsMath.rem(floorf(s.time * 10.0), 2.0)
			if blink != 0.0 and not is_nan(blink):
				cover.rect(x - 6.0, L.warn_y, 12.0, Sideways.LADDER_WARN_H).fill(0xff3030)
			if f.warn > 0.0:
				continue
		g.poly(PackedFloat64Array([x - 5.0, fy - 2.0, x - 2.0, fy - 6.0, x + 4.0, fy - 5.0, x + 6.0, fy, x + 3.0, fy + 5.0,
			x - 3.0, fy + 5.0])).fill(0xa39683).stroke(1.0, 0x3a2932)
		g.rect(x - 2.0, fy - 4.0, 4.0, 2.0).fill(0xdfcca8)
		g.rect(x, fy + 2.0, 4.0, 2.0).fill(0x6a5560)
	_hero.position = Vector2(Sideways.ladder_x(w, s.lane), LaddersView._rung_y(s, s.height))
	# One walk cycle every four rungs, whatever the sheet's frame count.
	var skin: String = _skin
	var walk: Manifest.AnimDef = (Manifest.CHARACTERS[skin] as Manifest.CharacterDef).anims.get("walk")
	var walk_frames: float = float(walk.frames) if walk != null else 4.0
	LaddersView._show(_hero, Textures.textures.get_tex(Manifest.texture_name(skin, "walk", "N",
		LaddersView._cycle_frame(skin, "walk", (s.height * walk_frames) / 4.0))))
	var hit_blink: float = JsMath.rem(floorf(s.hit_t * 12.0), 2.0)
	_hero.modulate.a = 0.4 if s.hit_t > 0.0 and hit_blink != 0.0 and not is_nan(hit_blink) else 1.0
	if Display.is_landscape(w, h):
		_draw_zones(s, L as Sideways.LaddersSideways)
		return
	for t: PixelText in _sides:
		t.visible = false
	_info.set_text(ActionHints.ladders_info(s.touch, s.rung, s.rungs, floorf((w - 16.0) / 8.0)))
	if _info_w != w - 16.0:
		_info_w = w - 16.0
		_info.set_style({"max_width": _info_w})
	_info.position = Vector2(JsMath.round(w / 2.0), L.bar.y + 4.0)
	Retro.frame_rect(g, L.bar.x, L.bar.y, L.bar.w, L.bar.h, ColorUtil.hex(C.yellow))


## Sideways: the bar at the bottom cut into the three tap zones it names (ladder left, climb with
## the rung count, ladder right), so a thumb on either side knows what it does.
func _draw_zones(s: LaddersFrame, L: Sideways.LaddersSideways) -> void:
	if _sides.is_empty():
		_sides = [LaddersView._side(ActionHints.LADDER_ZONE_NAMES[0]), LaddersView._side(ActionHints.LADDER_ZONE_NAMES[1])]
		add_child(_sides[0])
		add_child(_sides[1])
	for z: Depth.Rect in L.zones:
		_g.rect(z.x, z.y, z.w, z.h).fill(0x000000, 0.45)
		Retro.frame_rect(_g, z.x, z.y, z.w, z.h, ColorUtil.hex(C.yellow))
	var left: Depth.Rect = L.zones[0]
	var middle: Depth.Rect = L.zones[1]
	var right: Depth.Rect = L.zones[2]
	_sides[1].visible = true
	_sides[0].visible = true
	var ml: PackedFloat64Array = LaddersView._mid(left)
	var mr: PackedFloat64Array = LaddersView._mid(right)
	_sides[0].position = Vector2(ml[0], ml[1])
	_sides[1].position = Vector2(mr[0], mr[1])
	_info.set_text(ActionHints.ladders_climb_zone(s.touch, s.rung, s.rungs))
	var mm: PackedFloat64Array = LaddersView._mid(middle)
	var mx: float = mm[0]
	var my: float = mm[1]
	# The info line's origin is its top middle.
	_info.position = Vector2(mx, my - JsMath.round(_info.text_height / 2.0))


## drawZones' `mid`: a zone's middle, in whole pixels.
static func _mid(z: Depth.Rect) -> PackedFloat64Array:
	return PackedFloat64Array([JsMath.round(z.x + z.w / 2.0), JsMath.round(z.y + z.h / 2.0)])


static func _side(text: String) -> PixelText:
	return PixelText.new(text, {"color": C.white, "shadow": "#000000"}).set_origin(0.5)
