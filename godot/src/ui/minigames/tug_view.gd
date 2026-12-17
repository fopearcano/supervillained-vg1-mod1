## Port of src/ui/minigames/tugView.ts
## The tug of war's board (story/minigames/action.gd ActionGames.TugGame): the band, the hole or the walls,
## Zampanò (or the dog played) in his mail holding on behind the friend he pulls, or rowing him, the
## rope or the oar, the bar and the caption. The painted layer is anchored on the right (the hole
## lines up with where the friend goes in) at a uniform half scale, and a seamless run of it fills
## the rest to the left. Drawn from the game's state at the end of each update and when the screen turns.
##
## Godot (a Node2D, the TS Container): the TS's `draw(w, h, pos, time, sincePull, touch)` is `paint(...)` (CanvasItem
## has a `draw` signal), its private `reduce`, `drawBoard`, `drawSurround`, `layFill` are `_reduce`, `_draw_board`,
## `_draw_surround`, `_lay_fill`, its private members `_backing`, `_scenery`, `_fill`, `_piece`, `_art_scale`,
## `_reduced`, `_skiff`, `_seat`, `_g`, `_caption`, `_hero`, `_friend`, `_surround_w`, `_surround_h`, `_caption_w`,
## `_man`, `_scene`, `_skin`, `_labels` (a Dictionary {"touch", "keys"}), `_friend_key`; the module's `MAN_CAPTION`,
## `MAN_BACK`, `DOG_CAPTION`, `ART_SCALE`, `FILL` (a Dictionary keyed by the TugScene String, each {"x", "w"}),
## `OAR_STROKE` are `_MAN_CAPTION`, `_MAN_BACK`, `_DOG_CAPTION`, `_ART_SCALE`, `_FILL`, `_OAR_STROKE`. A texture is a
## `Textures.Tex` (the loaded art wrapped whole; the reduced layer and run made by Downscale.reduced_texture, freed with
## their last reference: the TS's `destroy` override has nothing left to free but the unused seat). A sprite is a
## Sprite2D with `centered` off and its offset at minus PIXI's anchor (0.5, 0.9) of the texture it shows, kept as a
## fraction when the texture changes (`_show`); the scenery, the run's pieces and the skiff keep the anchor (0, 0).
## PIXI's mask (`friend.mask = seat`) is `clip_children` (CLIP_CHILDREN_ONLY: the seat is drawn only as the mask) on the
## seat, which takes the friend's place among the children with the friend inside it (godot/CLAUDE.md, phase 09: a
## PIXI mask is the mask node holding the masked ones), so the friend draws where the TS draws him, before the caption
## (the TS adds the seat last, after the caption, and draws nothing of it); for Confusione the seat is never added, and
## is freed with the view (NOTIFICATION_PREDELETE). The TS's `void ensureCharacters(...)` (async) is the synchronous
## `Build.ensure_characters`. The art loads at once (Godot loads synchronously: DECISIONS.md, "Loading is
## synchronous"): the TS's two `tryLoadTexture(...).then(...)` are `_load_art()`, run where the TS's land (after the
## constructor, the layer's first), so the hole, the drawn skiff and the unreduced layer show only where the art is
## missing or cannot be read (in the TS, also on the frames before the loads land). A removed piece of the run is the
## TS's `destroy()`: out of its parent, `queue_free()`.
class_name TugView
extends Node2D

## Under the board's middle line, the caption's place when the friend is a man of the 120 px cast
## (the prince): his head rises over the band, where the caption goes for a dog.
const _MAN_CAPTION: float = 28
## How much further back Zampanò holds on behind a man (px: the prince's run reaches 44 px behind his feet).
const _MAN_BACK: float = 30
## Upright, the caption's place over the board's middle line for a dog (above the painted layer).
const _DOG_CAPTION: float = -52
## The painted layers are painted at twice the logical resolution and drawn at half size: reduced
## once by area to that size and drawn 1:1 (core/assets/downscale.gd, as the bridge's sky), or,
## where the image cannot be read back, drawn at ART_SCALE with nearest sampling (one pixel of four).
const _ART_SCALE: float = Sideways.TUG_ART_W / 360.0
## The plain run of each layer (x and width in the art's px) repeated to its left, where the view is
## wider than the layer: the breach's battlements, wall and rubble; the golden horn's tower, wall
## and roofs. Cut where the run joins itself without a seam (the hole and the moon stay single).
const _FILL: Dictionary = {"breach": {"x": 58.0, "w": 142.0}, "golden-horn": {"x": 13.0, "w": 122.0}}
## Seconds an oar stroke lasts on the board (drawing only).
const _OAR_STROKE: float = 0.34

const C := Config.C


var _backing: SvGraphics = SvGraphics.new()
## The painted layer, and the run of it repeated to its left (rebuilt when the width changes).
var _scenery: Sprite2D = Sprite2D.new()
var _fill: Node2D = Node2D.new()
## The layer's plain run (FILL), cut from it once it has loaded.
var _piece: Textures.Tex = null
## The scale the layer and its run are drawn at: 1 once reduced, ART_SCALE where they could not be.
var _art_scale: float = _ART_SCALE
## The reduced layer and run (their own images, freed with their last reference); empty where not reduced.
var _reduced: Array[Textures.Tex] = []
var _skiff: Sprite2D = Sprite2D.new()
var _seat: SvGraphics = SvGraphics.new()
var _g: SvGraphics = SvGraphics.new()
var _caption: PixelText
var _hero: Sprite2D
var _friend: Sprite2D
var _surround_w: float = 0.0
var _surround_h: float = 0.0
## The caption's wrap width, set when the width changes (set_style redraws the text).
var _caption_w: float = -1.0
## The friend is one of the 120 px men (the caption goes under the board).
var _man: bool
var _scene: String
var _skin: String
var _labels: Dictionary
var _friend_key: String


## `skin`: the dog holding on (ctx.costume(dream_skin()): Zampanò, or the dog played with `?as=`);
## `labels`: the caption over the board for a touch player and for the keys ({"touch", "keys"}); `friend_key`: who is
## pulled ahead of him ("confusioneKnight" or "prince").
func _init(skin: String, labels: Dictionary, friend_key: String) -> void:
	_skin = skin
	_labels = labels
	_friend_key = friend_key
	_scenery.centered = false
	_skiff.centered = false
	_skiff.visible = false
	_man = (Manifest.CHARACTERS[friend_key] as Manifest.CharacterDef).body != null
	_caption = PixelText.new(str(labels["touch"]), {"color": C.yellow, "shadow": "#000000", "align": "center"}) \
		.set_origin(0.5)
	Build.ensure_characters([skin, friend_key])
	_hero = TugView._sprite(Textures.textures.get_tex(Manifest.texture_name(skin, "run", "E", 0)))
	_friend = TugView._sprite(Textures.textures.get_tex(Manifest.texture_name(friend_key, "run", "E", 0)))
	_scenery.visible = false
	for n: Node in [_backing, _fill, _scenery, _skiff, _g, _hero, _friend, _caption]:
		add_child(n)
	_scene = "golden-horn" if friend_key == "prince" else "breach"
	if friend_key == "prince":
		# PIXI's `friend.mask = seat`: the seat in the friend's place, drawn only as his mask, the friend inside it.
		var at: int = _friend.get_index()
		remove_child(_friend)
		_seat.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		_seat.add_child(_friend)
		add_child(_seat)
		move_child(_seat, at)
		_friend.scale = Vector2(0.55, 0.55)
	_load_art()


## The TS's loads, as they land: the painted layer (`minigame-art/<scene>.png`), then, rowing the prince, the skiff.
func _load_art() -> void:
	var art: Texture2D = Textures.try_load_texture("minigame-art/%s.png" % _scene)
	if art != null:
		var run: Dictionary = _FILL[_scene]
		if not _reduce(Textures.Tex.new(Textures.Region.whole(art), 0.0, 0.0), run):
			_piece = Textures.Tex.new(Textures.Region.new(art, int(run["x"]), 0, int(run["w"]), art.get_height()), 0.0, 0.0)
			_scenery.texture = art
		_scenery.scale = Vector2(_art_scale, _art_scale)
		_scenery.visible = true
		# Laid out again with the art at the next frame (_draw_surround builds the fill once it has it).
		_surround_w = 0.0
	if _friend_key == "prince":
		var skiff: Texture2D = Textures.try_load_texture("minigame-art/golden-horn-skiff.png")
		if skiff != null:
			_skiff.texture = skiff
			_skiff.visible = true


## The layer and its plain run reduced by area to the size they are drawn at (half), drawn 1:1;
## false where the image cannot be read back.
func _reduce(art: Textures.Tex, run: Dictionary) -> bool:
	var px: Downscale.Pixels = Downscale.read_pixels(art)
	if px == null:
		return false
	var dh: float = JsMath.round(px.height * _ART_SCALE)
	var layer: Textures.Tex = Downscale.reduced_texture(px, int(Sideways.TUG_ART_W), int(dh),
		Resample.PixelWindow.new(0, 0, int(Sideways.TUG_ART_W), int(dh)))
	var cut: Downscale.Pixels = Downscale.Pixels.new(Resample.crop_rgba(px.data, px.width,
		Resample.PixelWindow.new(int(run["x"]), 0, int(run["w"]), px.height)), int(run["w"]), px.height)
	var rw: float = JsMath.round(float(run["w"]) * _ART_SCALE)
	var piece: Textures.Tex = Downscale.reduced_texture(cut, int(rw), int(dh), Resample.PixelWindow.new(0, 0, int(rw), int(dh)))
	if layer == null or piece == null:
		# (The TS destroys the one it made: here freed with its last reference.)
		return false
	_reduced = [layer, piece]
	_scenery.texture = layer.texture
	_piece = piece
	_art_scale = 1.0
	return true


func _notification(what: int) -> void:
	# The TS's destroy override: the seat, never added for Confusione, goes with the view.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_seat) and _seat.get_parent() == null:
		_seat.free()


## A sprite of `t` anchored (0.5, 0.9) (the TS's `new Sprite(t)` and `anchor.set(0.5, 0.9)`).
static func _sprite(t: Textures.Tex) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	TugView._show(s, t)
	return s


## The TS `sprite.texture = t`: the anchor (0.5, 0.9) stays a fraction of the new texture's size.
static func _show(s: Sprite2D, t: Textures.Tex) -> void:
	s.texture = t.texture
	s.offset = Vector2(-0.5 * t.width(), -0.9 * t.height())


## `pos`: how far the friend has pulled toward the hole (1: free); `touch`: the caption for a touch player, else for the keys.
func paint(w: float, h: float, pos: float, time: float, since_pull: float, touch: bool) -> void:
	_caption.set_text(str(_labels["touch"]) if touch else str(_labels["keys"]))
	if _caption_w != w - 16.0:
		_caption_w = w - 16.0
		_caption.set_style({"max_width": _caption_w})
	if Display.is_landscape(w, h):
		var s: Sideways.TugSideways = Sideways.tug_sideways(w, h)
		_draw_board(w, h, s.cy, pos, time, since_pull)
		_caption.position = Vector2(JsMath.round(w / 2.0), s.cy + _MAN_CAPTION if _man else s.caption_y)
		return
	var cy: float = JsMath.round(h * 0.5)
	_draw_board(w, h, cy, pos, time, since_pull)
	_caption.position = Vector2(JsMath.round(w / 2.0), cy + (_MAN_CAPTION if _man else _DOG_CAPTION))


func _draw_board(w: float, h: float, cy: float, pos: float, time: float, since_pull: float) -> void:
	var g: SvGraphics = _g
	g.clear()
	var rowing: bool = _friend_key == "prince"
	_draw_surround(w, h, cy, rowing)
	var hole_x: float = w - 20.0
	if not _scenery.visible and not rowing:
		g.rect(hole_x - 6.0, cy - 30.0, 26.0, 50.0).fill(0x0a0606)
	var fx: float = JsMath.round(w * 0.5 + pos * (hole_x - w * 0.5 - 10.0))
	# Behind a man (the prince) Zampanò holds on further back, clear of his cloak and trailing leg.
	var back: float = _MAN_BACK if _man else 0.0
	var bob: float = JsMath.round(JsMath.sin(time * 3.0)) if rowing else 0.0
	_friend.position = Vector2(fx, cy + (26.0 + bob if rowing else 10.0))
	_hero.position = Vector2(fx - 34.0 - back, cy + 12.0 + bob)
	if _skiff.visible:
		_skiff.position = Vector2(fx - 85.0, cy + bob)
	elif rowing:
		var y: float = cy + 11.0
		g.rect(fx - 87.0, y + 9.0, 94.0, 1.0).fill(0x174d61)
		g.rect(fx - 71.0, y + 12.0, 72.0, 1.0).fill(0x226578)
		g.poly(PackedFloat64Array([fx - 83.0, y - 2.0, fx + 16.0, y - 2.0, fx + 8.0, y + 8.0, fx - 74.0, y + 8.0])) \
			.fill(0x6a3d32).stroke(1.0, 0x201321)
		g.rect(fx - 80.0, y - 2.0, 93.0, 2.0).fill(0xc49356)
		g.rect(fx - 71.0, y + 4.0, 77.0, 1.0).fill(0x9f6844)
	else:
		g.rect(fx - 30.0, cy + 2.0, 24.0, 3.0).fill(0x6f4a35)
		g.rect(fx - 30.0, cy + 2.0, 24.0, 1.0).fill(0xd6ac74)
		var x: float = fx - 29.0
		while x < fx - 6.0:
			g.rect(x, cy + 3.0, 1.0, 1.0).fill(0xbe905b)
			x += 4.0
	var bw: float = w - 40.0
	g.rect(20.0, cy + 40.0, bw, 6.0).fill(0x220808)
	g.rect(20.0, cy + 41.0, JsMath.round(bw * JsMath.max(0.0, pos)), 4.0).fill(0xff3030)
	Retro.frame_rect(g, 20.0, cy + 40.0, bw, 6.0, ColorUtil.hex(C.yellow))
	if rowing:
		_seat.clear().rect(0.0, 0.0, w, cy + 13.0 + bob).fill(0xffffff)
		var stroke: float = JsMath.sin(PI * JsMath.min(1.0, since_pull / _OAR_STROKE))
		var tip_x: float = JsMath.round(fx - 43.0 + stroke * 23.0)
		var tip_y: float = JsMath.round(cy + 22.0 + bob - stroke * 3.0)
		g.move_to(fx - 53.0, cy + 3.0 + bob).line_to(tip_x, tip_y).stroke(3.0, 0x442d37)
		g.move_to(fx - 53.0, cy + 3.0 + bob).line_to(tip_x, tip_y).stroke(1.0, 0xd5a96c)
		if stroke > 0.2:
			g.rect(tip_x - 2.0, tip_y + 1.0, 7.0, 1.0).fill(0x578e96)
	var hero_anim: String = "sit" if rowing else "run"
	var friend_anim: String = "idle" if rowing else "run"
	# The played dogs' armoured sheets have Zampanò's twelve actions, 'sit' and 'run' among them.
	var HA: Dictionary[String, Manifest.AnimDef] = (Manifest.CHARACTERS[_skin] as Manifest.CharacterDef).anims
	var FA: Dictionary[String, Manifest.AnimDef] = (Manifest.CHARACTERS[_friend_key] as Manifest.CharacterDef).anims
	TugView._show(_hero, Textures.textures.get_tex(Manifest.texture_name(_skin, hero_anim, "E",
		AnimationTiming.animation_frame(HA.get(hero_anim), time))))
	TugView._show(_friend, Textures.textures.get_tex(Manifest.texture_name(_friend_key, friend_anim, "E",
		AnimationTiming.animation_frame(FA.get(friend_anim), time))))


## The sky and the ground or the sea, the painted layer and its run to the left: laid out when the screen changes.
func _draw_surround(w: float, h: float, cy: float, rowing: bool) -> void:
	if w == _surround_w and h == _surround_h:
		return
	_surround_w = w
	_surround_h = h
	var art_x: float = w - Sideways.TUG_ART_W
	var art_y: float = cy + float(Sideways.TUG_ART_TOP[_scene])
	_scenery.position = Vector2(art_x, art_y)
	_lay_fill(art_x, art_y)
	var g: SvGraphics = _backing
	g.clear()
	# The ground under the breach's rubble; the sea from the golden horn's waterline.
	var bottom: float = cy + (8.0 if rowing else 18.0)
	g.rect(0.0, 0.0, w, h).fill(0x110d2f if rowing else 0x1a122b)
	g.rect(0.0, bottom, w, h - bottom).fill(0x001a2d if rowing else 0x251729)
	var row: int = 0
	var y: float = bottom + 7.0
	while y < h:
		var x: float = float(row & 1) * 29.0 - 24.0
		while x < w:
			var n: int = JsMath.i32(floorf(x / 59.0) * 7.0 + float(row) * 5.0) & 7
			g.rect(x, y, 13.0 + n * 2.0, 1.0).fill(0x0a3044 if rowing else 0x442734)
			g.rect(x + 5.0, y + 3.0, 10.0 + n, 1.0).fill(0x092637 if rowing else 0x342033)
			x += 59.0
		row += 1
		y += 14.0
	if not rowing:
		return
	var sx: float = 26.0
	var k: int = 0
	while sx < w:
		var sy: float = JsMath.round(art_y * (0.33 + float((k * 7) % 9) * 0.05))
		g.rect(sx, sy, 17.0, 1.0).fill(0x19183a)
		g.rect(sx + 8.0, sy - 2.0, 21.0, 1.0).fill(0x19183a)
		sx += 67.0
		k += 1


## The layer's plain run, repeated from its left edge to the screen's (whole pixels at half scale).
func _lay_fill(art_x: float, art_y: float) -> void:
	for c: Node in _fill.get_children():
		_fill.remove_child(c)
		c.queue_free()
	var piece: Textures.Tex = _piece
	if piece == null:
		return
	var step: float = float(_FILL[_scene]["w"]) * _ART_SCALE
	var x: float = art_x - step
	while x > -step:
		var s: Sprite2D = Sprite2D.new()
		s.centered = false
		s.texture = piece.texture
		s.scale = Vector2(_art_scale, _art_scale)
		s.position = Vector2(x, art_y)
		_fill.add_child(s)
		x -= step
