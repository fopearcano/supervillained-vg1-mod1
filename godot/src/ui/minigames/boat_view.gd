## Port of src/ui/minigames/boatView.ts
## The boat's scene (4.2, story/minigames/action.gd ActionGames.BoatGame), drawn in code in place of the stage: a
## dusk sea with the fleet far off, the horse transport's hull with its door on the right, and the
## skiff loaded with hay and a cask of water closing on it as the strokes add up, riding lower as
## water comes in: Zampanò (or the dog played) rowing in the stern, the mate (Watson) minding the
## bucket in the bow, and bailing with it after a swamp. Under it the caption and the two bars, each
## named. godot/art/minigame-art/golden-horn-skiff.png is the skiff when it loads (a drawn one until
## then). Drawn from the game's state at the end of each update and when the screen turns.
##
## Godot (a Node2D, the TS Container): the interface BoatFrame is the inner class `BoatView.BoatFrame` (its keys in
## snake_case: `since_stroke`); the TS's `draw(f)` is `paint(f)` (CanvasItem has a `draw` signal), its private
## `drawSkiff`, `drawBars`, `drawBackdrop`, `drawHull`, `mateAnim` are `_draw_skiff`, `_draw_bars`, `_draw_backdrop`,
## `_draw_hull`, `_mate_anim`, its private members `_backing`, `_hull`, `_skiff`, `_g`, `_hero`, `_mate`, `_front`,
## `_bars`, `_caption`, `_names`, `_scene_w`, `_scene_h`, `_caption_w`, `_skin`, `_mate_key`; the module's `SINK`,
## `OAR_STROKE`, `SEA`, `RIPPLE`, `RIPPLE_DARK` are `_SINK`, `_OAR_STROKE`, `_SEA`, `_RIPPLE`, `_RIPPLE_DARK`. draw's
## local `S` (the BoatScene) is `sc` (a global class is named S). The layouts are Sideways.BoatUpright and
## Sideways.BoatSideways (the TS tells them by `'panel' in L`; here by which one was made). A sprite is a Sprite2D with
## `centered` off and its offset at minus PIXI's anchor (0.5, 0.9) of the texture it shows, kept as a fraction when the
## texture changes (`_show`, as PIXI keeps it); the skiff's art keeps the anchor (0, 0) of PIXI's empty texture. The TS's
## `void ensureCharacters(...)` (async) is the synchronous `Build.ensure_characters`. The skiff's art loads at once
## (Godot loads synchronously: DECISIONS.md, "Loading is synchronous"): the TS's `tryLoadTexture(...).then(...)` is
## `_load_art()`, called where the TS starts the load (the constructor's end), so the drawn skiff shows only where the
## art is missing (in the TS, also on the frames before the load lands). Nearest sampling (the TS sets the art's
## `scaleMode`) is the project's default filter.
class_name BoatView
extends Node2D

## How much lower (px) the skiff rides with a boatful of water in it.
const _SINK: float = 5
## Seconds an oar stroke lasts on the board (drawing only).
const _OAR_STROKE: float = 0.34
## The sea's colours: under the sky, its ripples, and its line in front of the skiff.
const _SEA: float = 0x163a5a
const _RIPPLE: float = 0x24557a
const _RIPPLE_DARK: float = 0x112e49

const C := Config.C


## What the view reads from the game (story/minigames/action.gd ActionGames.BoatGame.redraw).
class BoatFrame extends RefCounted:
	var w: float
	var h: float
	## The way to the transport and the water to draw (0..1; while bailing, what is left to bail).
	var progress: float
	var water: float
	## Bailing out after a swamp: strokes do not count meanwhile.
	var bailing: bool
	## A stroke now would count (the distance bar's frame lights up).
	var ready: bool
	## Seconds since the last stroke (the oar's swing).
	var since_stroke: float
	var time: float
	## The caption speaks to a touch player (else it names the keys).
	var touch: bool

	func _init(p_w: float = 0.0, p_h: float = 0.0, p_progress: float = 0.0, p_water: float = 0.0,
			p_bailing: bool = false, p_ready: bool = false, p_since_stroke: float = 0.0, p_time: float = 0.0,
			p_touch: bool = false) -> void:
		w = p_w
		h = p_h
		progress = p_progress
		water = p_water
		bailing = p_bailing
		ready = p_ready
		since_stroke = p_since_stroke
		time = p_time
		touch = p_touch


var _backing: SvGraphics = SvGraphics.new()
var _hull: SvGraphics = SvGraphics.new()
var _skiff: Sprite2D = Sprite2D.new()
var _g: SvGraphics = SvGraphics.new()
var _hero: Sprite2D
var _mate: Sprite2D = null
## The sea in front of the skiff: as it rides lower, its bottom goes under.
var _front: SvGraphics = SvGraphics.new()
var _bars: SvGraphics = SvGraphics.new()
var _caption: PixelText = PixelText.new("", {"color": C.cyan, "shadow": "#000000", "align": "center"}).set_origin(0.5)
var _names: Array[PixelText] = []
var _scene_w: float = 0.0
var _scene_h: float = 0.0
## The caption's wrap width, set when the width changes (set_style redraws the text).
var _caption_w: float = -1.0
var _skin: String
## Who minds the bucket ("": nobody, the TS's null).
var _mate_key: String


## `skin`: the dog rowing; `mate_key`: who minds the bucket in the bow (null or "": nobody, the TS's null).
func _init(skin: String, mate_key: Variant = null) -> void:
	_skin = skin
	_mate_key = str(mate_key) if mate_key != null else ""
	_skiff.centered = false
	_skiff.visible = false
	Build.ensure_characters([skin, _mate_key] if _mate_key != "" else [skin])
	_hero = BoatView._sprite(Textures.textures.get_tex(Manifest.texture_name(skin, "sit", "E", 0)))
	_mate = BoatView._sprite(Textures.textures.get_tex(Manifest.texture_name(_mate_key, _mate_anim(), "W", 0))) \
		if _mate_key != "" else null
	_names = [BoatView._name_text(ActionHints.BOAT_BAR_NAMES[0]), BoatView._name_text(ActionHints.BOAT_BAR_NAMES[1])]
	for n: Node in [_backing, _hull, _skiff, _g, _hero]:
		add_child(n)
	if _mate != null:
		add_child(_mate)
	for n: Node in [_front, _bars, _caption, _names[0], _names[1]]:
		add_child(n)
	_load_art()


## The TS's `tryLoadTexture('minigame-art/golden-horn-skiff.png').then(...)`: the skiff's art shown once it loads.
func _load_art() -> void:
	var art: Texture2D = Textures.try_load_texture("minigame-art/golden-horn-skiff.png")
	if art == null:
		return
	_skiff.texture = art
	_skiff.visible = true


static func _name_text(text: String) -> PixelText:
	return PixelText.new(text, {"color": C.white, "shadow": "#000000"})


## A sprite of `t` anchored (0.5, 0.9) (the TS's `new Sprite(t)` and `anchor.set(0.5, 0.9)`).
static func _sprite(t: Textures.Tex) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	BoatView._show(s, t)
	return s


## The TS `sprite.texture = t`: the anchor (0.5, 0.9) stays a fraction of the new texture's size.
static func _show(s: Sprite2D, t: Textures.Tex) -> void:
	s.texture = t.texture
	s.offset = Vector2(-0.5 * t.width(), -0.9 * t.height())


## The mate sits in the bow if his sheet can (the cast's full set), else he stands.
func _mate_anim() -> String:
	return "sit" if _mate_key != "" and (Manifest.CHARACTERS[_mate_key] as Manifest.CharacterDef).anims.has("sit") \
		else "idle"


func paint(f: BoatFrame) -> void:
	var w: float = f.w
	var h: float = f.h
	var sideways: bool = Display.is_landscape(w, h)
	var up: Sideways.BoatUpright = null
	var side: Sideways.BoatSideways = null
	if sideways:
		side = Sideways.boat_sideways(w, h)
	else:
		up = Sideways.boat_upright(w, h)
	var sc: Sideways.BoatScene = side.scene if side != null else up.scene
	# Sideways the bars sit in a box, named on one line over both; upright each is named just over it.
	var panel: Depth.Rect = side.panel if side != null else null
	var label_y: Callable = (func(_b: Depth.Rect) -> float: return side.label_y) if side != null \
		else (func(b: Depth.Rect) -> float: return b.y - up.label_up)
	if w != _scene_w or h != _scene_h:
		_scene_w = w
		_scene_h = h
		_draw_backdrop(w, h, sc)
		_draw_hull(w, sc)
		_caption_w = w - 16.0
		_caption.set_style({"max_width": _caption_w})
	_draw_skiff(f, sc)
	_draw_bars(f, side.bars if side != null else up.bars, panel, label_y)
	_caption.set_text(ActionHints.boat_caption(f.touch, sideways, f.bailing, f.progress))
	_caption.position = Vector2(JsMath.round(w / 2.0), side.caption_y if side != null else up.caption_y)


## The skiff where the strokes have brought it, its load, the two aboard, the oar, the bailing.
func _draw_skiff(f: BoatFrame, sc: Sideways.BoatScene) -> void:
	var g: SvGraphics = _g
	g.clear()
	var bow: float = sc.from_x + JsMath.max(0.0, JsMath.min(1.0, f.progress)) * (sc.to_x - sc.from_x)
	var x: float = JsMath.round(bow - Sideways.SKIFF_W)
	# The art's waterline is its row 18: dry, it sits just on the sea; full, SINK px lower.
	var y: float = sc.sea_y - 19.0 + JsMath.round(JsMath.max(0.0, JsMath.min(1.0, f.water)) * _SINK) \
		+ JsMath.round(JsMath.sin(f.time * 2.0))
	if _skiff.visible:
		_skiff.position = Vector2(x, y)
	else:
		g.poly(PackedFloat64Array([x + 3.0, y + 10.0, x + 101.0, y + 8.0, x + 94.0, y + 18.0, x + 16.0, y + 18.0])) \
			.fill(0x6a3d32).stroke(1.0, 0x201321)
		g.rect(x + 6.0, y + 11.0, 92.0, 2.0).fill(0xc49356)
		g.rect(x + 14.0, y + 15.0, 76.0, 1.0).fill(0x9f6844)
	# The load: a bale of hay and a cask of water for the horses.
	g.rect(x + 38.0, y + 4.0, 17.0, 8.0).fill(0xc9a548)
	g.rect(x + 38.0, y + 4.0, 17.0, 1.0).fill(0xf0d37a)
	g.rect(x + 43.0, y + 4.0, 1.0, 8.0).fill(0x8a6a2a)
	g.rect(x + 50.0, y + 4.0, 1.0, 8.0).fill(0x8a6a2a)
	g.rect(x + 58.0, y + 2.0, 10.0, 10.0).fill(0x7a4c2e)
	g.rect(x + 58.0, y + 4.0, 10.0, 1.0).fill(0x3a2a24)
	g.rect(x + 58.0, y + 9.0, 10.0, 1.0).fill(0x3a2a24)
	g.rect(x + 60.0, y + 2.0, 2.0, 10.0).fill(0xa06a40)
	var hero_x: float = x + 22.0
	_hero.position = Vector2(hero_x, y + 12.0)
	var A: Dictionary[String, Manifest.AnimDef] = (Manifest.CHARACTERS[_skin] as Manifest.CharacterDef).anims
	BoatView._show(_hero, Textures.textures.get_tex(Manifest.texture_name(_skin, "sit", "E",
		AnimationTiming.animation_frame(A.get("sit"), f.time))))
	# The oar: swung by a stroke, then held ready.
	var stroke: float = JsMath.sin(PI * JsMath.min(1.0, f.since_stroke / _OAR_STROKE))
	var tip_x: float = JsMath.round(hero_x + 21.0 + stroke * 23.0)
	var tip_y: float = JsMath.round(y + 22.0 - stroke * 3.0)
	g.move_to(hero_x + 11.0, y + 3.0).line_to(tip_x, tip_y).stroke(3.0, 0x442d37)
	g.move_to(hero_x + 11.0, y + 3.0).line_to(tip_x, tip_y).stroke(1.0, 0xd5a96c)
	if stroke > 0.2:
		g.rect(tip_x - 2.0, tip_y + 1.0, 7.0, 1.0).fill(0x578e96)
	if _mate != null and _mate_key != "":
		var mx: float = x + 86.0
		_mate.position = Vector2(mx, y + 12.0)
		var anim: String = _mate_anim()
		var MA: Dictionary[String, Manifest.AnimDef] = (Manifest.CHARACTERS[_mate_key] as Manifest.CharacterDef).anims
		BoatView._show(_mate, Textures.textures.get_tex(Manifest.texture_name(_mate_key, anim, "W",
			AnimationTiming.animation_frame(MA.get(anim), f.time))))
		# The bucket he is minding; bailing, he swings it over the side.
		var lift: float = JsMath.round(absf(JsMath.sin(f.time * 9.0)) * 8.0) if f.bailing else 0.0
		g.rect(mx + 8.0, y + 5.0 - lift, 6.0, 6.0).fill(0x8a8f96)
		g.rect(mx + 8.0, y + 5.0 - lift, 6.0, 1.0).fill(0xc9ced4)
		g.rect(mx + 9.0, y + 3.0 - lift, 4.0, 1.0).fill(0x55585e)
		if f.bailing and lift > 4.0:
			for k: int in 4:
				g.rect(mx + 15.0 + k * 2.0, y + 2.0 - lift + float(k * k), 1.0, 2.0).fill(0x8fd0ff)
	# The sea in front: the skiff's bottom, and the oar's blade, go under it.
	var fr: SvGraphics = _front
	fr.clear()
	fr.rect(0.0, sc.sea_y, _scene_w, 6.0).fill(_SEA)
	fr.rect(x + 2.0, sc.sea_y + 1.0, Sideways.SKIFF_W - 6.0, 1.0).fill(_RIPPLE)
	fr.rect(x + 14.0, sc.sea_y + 3.0, Sideways.SKIFF_W - 34.0, 1.0).fill(_RIPPLE_DARK)


## The distance and the water, each named over it (dimmed while bailing: no stroke counts).
func _draw_bars(f: BoatFrame, bars: Array[Depth.Rect], panel: Depth.Rect, label_y: Callable) -> void:
	var g: SvGraphics = _bars
	g.clear()
	if panel != null:
		Retro.retro_box(g, panel.x, panel.y, panel.w, panel.h, C.red, C.yellow, 0.6)
	var fills: Array[Array] = [
		[f.progress, float(0x5ac8ff), ColorUtil.hex(C.yellow) if f.ready else float(0x806a30)],
		[f.water, float(0x2a6aff), ColorUtil.hex(C.yellow)],
	]
	for k: int in bars.size():
		var b: Depth.Rect = bars[k]
		var frac: float = fills[k][0]
		var color: float = fills[k][1]
		var frame: float = fills[k][2]
		g.rect(b.x, b.y, b.w, b.h).fill(0x000000, 0.6)
		g.rect(b.x + 1.0, b.y + 1.0, JsMath.round((b.w - 2.0) * JsMath.max(0.0, JsMath.min(1.0, frac))), b.h - 2.0) \
			.fill(color, 0.45 if f.bailing and k == 0 else 1.0)
		Retro.frame_rect(g, b.x, b.y, b.w, b.h, frame)
		_names[k].position = Vector2(b.x, float(label_y.call(b)))


## The dusk sky, the fleet far off, the sea: drawn when the screen changes.
func _draw_backdrop(w: float, h: float, sc: Sideways.BoatScene) -> void:
	var g: SvGraphics = _backing
	g.clear()
	var sky: PackedFloat64Array = PackedFloat64Array([0x141d38, 0x1b2a4a, 0x22365c, 0x2b4470])
	var band: float = ceilf(sc.sea_y / float(sky.size()))
	for k: int in sky.size():
		g.rect(0.0, k * band, w, band).fill(sky[k])
	# The rest of the fleet on the horizon, left of the transport.
	for fx: float in [0.12, 0.42]:
		var sx: float = JsMath.round(w * fx)
		if sx + 20.0 > sc.hull_x:
			continue
		g.rect(sx, sc.sea_y - 4.0, 18.0, 3.0).fill(0x0e1428)
		g.rect(sx + 8.0, sc.sea_y - 16.0, 1.0, 12.0).fill(0x0e1428)
		g.poly(PackedFloat64Array([sx + 9.0, sc.sea_y - 15.0, sx + 15.0, sc.sea_y - 10.0, sx + 9.0, sc.sea_y - 6.0])) \
			.fill(0x3a4a6a)
	g.rect(0.0, sc.sea_y, w, h - sc.sea_y).fill(_SEA)
	var row: int = 0
	var y: float = sc.sea_y + 9.0
	while y < h:
		var x: float = float(row & 1) * 23.0 - 20.0
		while x < w:
			var n: int = JsMath.i32(floorf(x / 47.0) * 5.0 + float(row) * 3.0) & 7
			g.rect(x, y, 10.0 + n * 2.0, 1.0).fill(_RIPPLE)
			g.rect(x + 6.0, y + 3.0, 7.0 + n, 1.0).fill(_RIPPLE_DARK)
			x += 47.0
		row += 1
		y += 11.0


## The horse transport: its hull running off the right edge, the curve of its end, the rail, the horses' door, the rope the skiff ties up to.
func _draw_hull(w: float, sc: Sideways.BoatScene) -> void:
	var g: SvGraphics = _hull
	g.clear()
	var hull_x: float = sc.hull_x
	var hull_top: float = sc.hull_top
	var sea_y: float = sc.sea_y
	var depth: float = sea_y + 4.0 - hull_top
	var y: float = hull_top
	while y < sea_y + 4.0:
		var t: float = (y - hull_top) / depth
		var x0: float = hull_x + JsMath.round(8.0 * t * t)
		g.rect(x0, y, w - x0, 1.0).fill(0x7a5236 if y < hull_top + 4.0
			else (0x5f3f30 if JsMath.rem(y - hull_top, 7.0) == 0.0 else 0x4a3026))
		g.rect(x0, y, 1.0, 1.0).fill(0x1d1216)
		y += 1.0
	g.rect(hull_x, hull_top, w - hull_x, 1.0).fill(0xc49356)
	g.rect(hull_x + 2.0, hull_top + 14.0, w - hull_x - 2.0, 3.0).fill(0x2e1d1a)
	var rx: float = hull_x + 6.0
	while rx < w:
		g.rect(rx, hull_top - 6.0, 2.0, 6.0).fill(0x5f3f30)
		rx += 14.0
	g.rect(hull_x + 2.0, hull_top - 7.0, w - hull_x - 2.0, 2.0).fill(0x7a5236)
	# The door in the hull the horses go in and out by.
	var door_x: float = hull_x + Sideways.BOAT_DOOR.X
	var door_y: float = hull_top + 22.0
	var door_h: float = JsMath.max(10.0, sea_y - 10.0 - door_y)
	g.rect(door_x, door_y, Sideways.BOAT_DOOR.W, door_h).fill(0x2a1a16)
	Retro.frame_rect(g, door_x, door_y, Sideways.BOAT_DOOR.W, door_h, 0x8a6040)
	g.rect(door_x + 3.0, door_y + 3.0, 3.0, 2.0).fill(0x2e2e34)
	g.rect(door_x + 3.0, door_y + door_h - 5.0, 3.0, 2.0).fill(0x2e2e34)
	# The rope down to the water, where the skiff comes alongside (upright its bow ties up here).
	var ry: float = hull_top
	while ry < sea_y - 2.0:
		g.rect(hull_x + Sideways.BOAT_ROPE_X, ry, 1.0, 2.0).fill(0xd6ac74)
		ry += 3.0
