## Port of src/entities/effects/popups.ts
## World-space popups: big pixel icons (rainbow, poop, bone) and floating score text.
## Icons "pop" in (overshoot), float up, then blink out.
##
## (The TS interface `Popup` is the inner class `Popups.PopupEntry` (Godot owns `Popup`); its closures `size` and
## `release` are the method `PopupEntry.size()` (a `Popups.Size`, the TS `{ w, h }`) and `Popups._release(p)` (a
## text's release needs the pool). An icon's `tag` left undefined is "". `keepClear` is null or an `Array[Depth.Rect]`
## (a Variant: GDScript arrays are never null). The private `live`, `placed`, `textPool`, `placeKept` are `_live`,
## `_placed`, `_text_pool`, `_place_kept`. A style is PixelText's Dictionary (snake_case keys: `glow_alpha` is the TS
## `glowAlpha`). PIXI's `width`/`height` of the object shown are `PopupEntry.width()`/`height()`: an icon's texture
## size times the scale PIXI keeps (a double, `PopupEntry.obj_scale`: the node's scale is float32), a text's canvas
## size (godot/src/core/render/text/pixel_text.gd: its texture follows its canvas). Omitted `groundY` is NAN (it then
## defaults to `y`, as the TS's default parameter). The parameters `scale` and `str` are `icon_scale` and `words` (a
## Node2D member, a global function). Godot-only: the pooled texts, out of the tree, are freed with the node
## (NOTIFICATION_PREDELETE).)
class_name Popups
extends Node2D

## The TS `{ w, h }` of a popup's box.
class Size extends RefCounted:
	var w: float
	var h: float

	func _init(p_w: float, p_h: float) -> void:
		w = p_w
		h = p_h

## One popup (the TS interface Popup).
class PopupEntry extends RefCounted:
	var obj: Node2D
	var x: float
	var y: float
	var vy: float
	var life: float
	var max_life: float
	var scale: float
	var pop: bool
	## Kept inside `Popups.keep_in` (speech that must stay readable at the edge of the view).
	var keep: bool
	## Where a kept one would be this step before `keep_clear` places it (with its drop).
	var sx: float
	var sy: float
	## An icon with a tag replaces the live one with the same tag (a run of pickups shows one). "" for none.
	var tag: String = ""
	## The ground y it stands over (the feet of who speaks, the tile of what happened): the curved
	## world moves it by the drop there, as it moves the speaker, however high it floats.
	var gy: float
	## Godot-only: the scale PIXI keeps on the object (a double; PIXI's default 1).
	var obj_scale: float = 1.0
	## Godot-only: an icon's texture (null for a text).
	var tex: Textures.Tex = null
	## Godot-only: a text (null for an icon) and its pool key.
	var text: PixelText = null
	var key: String = ""

	## Its box for `keep_clear`: the text's own lines, or the icon as drawn (the TS `size`).
	func size() -> Size:
		if text != null:
			return Size.new(text.text_width, text.text_height)
		return Size.new(width(), height())

	## PIXI's `obj.width`: |scale.x| times the texture's width.
	func width() -> float:
		if text != null:
			return absf(obj_scale) * text.canvas_width
		return absf(obj_scale) * tex.width()

	## PIXI's `obj.height`.
	func height() -> float:
		if text != null:
			return absf(obj_scale) * text.canvas_height
		return absf(obj_scale) * tex.height()

	## PIXI's `obj.scale.set(s)`.
	func set_obj_scale(s: float) -> void:
		obj_scale = s
		obj.scale = Vector2(s, s)

## It is its own root (callers read `.root`).
var root: Popups:
	get:
		return self
## The visible area, in the same coordinates as the popups (set every step by the owner).
## Popups made with `keep` are pushed inside it: a speaker standing at the edge of the view is
## still read in full.
var keep_in: Depth.Rect = null
## Held sideways (set by the owner with `keep_in`, same coordinates): the kept popups also keep
## out of these rects (the thumbs' corners) and off each other (core/math/kept_place.gd). Null
## (upright, and the story): only `keep_in`. (null or an Array[Depth.Rect].)
var keep_clear: Variant = null
## Held sideways (with `keep_clear`): other popups whose kept ones these keep clear of too, where
## that one placed them this step. It must update first (GreenZoneFx: the band's voices, then
## the popups, so POLLUTION SURGE! never prints over HE'S COMING!).
var keep_clear_of: Popups = null
## The curved world (World.curve): each popup is shown lower by its drop (then kept in view).
var ground: SvCurve.CurvedGround = SvCurve.FLAT_GROUND
var _live: Array[PopupEntry] = []
## The kept popups' boxes as placed this step (held sideways; empty otherwise).
var _placed: Array[Depth.Rect] = []
## Each key's pooled texts (Array[PixelText] values).
var _text_pool: Dictionary[String, Array] = {}

## `ground_y`: the ground y it stands over (see `PopupEntry.gy`); `y` when it is drawn on the ground.
func icon(key: String, x: float, y: float, icon_scale: float = 2, life: float = 1.1, vy: float = -14,
		tag: String = "", ground_y: float = NAN, keep: bool = false) -> void:
	var gy: float = y if is_nan(ground_y) else ground_y
	if tag != "":
		var k: int = -1
		for i: int in _live.size():
			if _live[i].tag == tag:
				k = i
				break
		if k >= 0:
			_release(_live[k])
			_live.remove_at(k)
	var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(key))
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	s.texture = tex.texture
	# s.anchor.set(0.5, 1)
	s.offset = Vector2(-0.5 * tex.width(), -1.0 * tex.height())
	root.add_child(s)
	var p: PopupEntry = PopupEntry.new()
	p.obj = s
	p.tex = tex
	p.x = x
	p.y = y
	p.vy = vy
	p.life = life
	p.max_life = life
	p.scale = icon_scale
	p.pop = true
	p.keep = keep
	p.sx = x
	p.sy = y
	p.tag = tag
	p.gy = gy
	_live.push_back(p)

func text(words: String, x: float, y: float, style: Dictionary, life: float = 0.9, vy: float = -22,
		keep: bool = false, ground_y: float = NAN) -> void:
	var gy: float = y if is_nan(ground_y) else ground_y
	var key: String = "%s|%s|%s|%s|%s" % [words, Popups._js_text(style, "color"),
		Popups._js_text(style, "scale", "1"), Popups._js_text(style, "outline"),
		Popups._js_text(style, "glow_alpha", "")]
	var pool: Array = _text_pool.get(key, [])
	var t: PixelText = pool.pop_back() if not pool.is_empty() else null
	if t == null:
		var st: Dictionary = {"outline": "#000000"}
		st.merge(style, true)
		t = PixelText.new(words, st).set_origin(0.5, 1)
	elif style.has("max_width") and t.style.get("max_width") != style["max_width"]:
		# Godot-only: a line said again on a turned phone is wrapped for the view it is said in.
		t.set_style({"max_width": style["max_width"]})
	t.visible = true
	t.modulate.a = 1
	root.add_child(t)
	var p: PopupEntry = PopupEntry.new()
	p.obj = t
	p.text = t
	p.key = key
	p.x = x
	p.y = y
	p.vy = vy
	p.life = life
	p.max_life = life
	p.scale = 1
	p.pop = false
	p.keep = keep
	p.sx = x
	p.sy = y
	p.gy = gy
	_live.push_back(p)

## Godot-only: the popup made last (null: none is up).
var last: PopupEntry:
	get:
		return _live.back() if not _live.is_empty() else null

## Godot-only: the popup made last stays `life` seconds, rising at `vy`: a line about a thing on the ground (7.8).
func hold_last(life: float, vy: float) -> void:
	last.life = life
	last.max_life = life
	last.vy = vy

## The TS popup's `release`: an icon is destroyed; a text goes back to its pool (at most 4 a key), else destroyed.
func _release(p: PopupEntry) -> void:
	if p.text == null:
		# s.destroy()
		var parent: Node = p.obj.get_parent()
		if parent != null:
			parent.remove_child(p.obj)
		p.obj.queue_free()
		return
	var t: PixelText = p.text
	root.remove_child(t)
	var pool: Array = _text_pool.get(p.key, [])
	if pool.size() < 4:
		pool.push_back(t)
		_text_pool[p.key] = pool
	else:
		t.queue_free()

## Frees every popup, the pooled texts too: those are out of the display tree, so destroying
## the scene does not reach them, and each holds a canvas texture on the GPU.
func destroy() -> void:
	for pool: Array in _text_pool.values():
		for t: PixelText in pool:
			t.queue_free()
	_text_pool.clear()
	_live.clear()
	# super.destroy({ children: true }): out of its parent now, freed with its children at the end of the frame.
	var parent: Node = get_parent()
	if parent != null:
		parent.remove_child(self)
	queue_free()

func update(dt: float) -> void:
	var clear_rects: Variant = keep_clear if keep_in != null else null
	_placed.clear()
	for k: int in range(_live.size() - 1, -1, -1):
		var p: PopupEntry = _live[k]
		p.life -= dt
		if p.life <= 0:
			_release(p)
			_live.remove_at(k)
			continue
		var age: float = p.max_life - p.life
		p.y += p.vy * dt
		p.vy *= JsMath.exp(-2.2 * dt)
		var px: float = p.x
		var py: float = p.y + ground.drop_at(p.x, p.gy)
		var r: Depth.Rect = keep_in
		if p.keep and r != null and clear_rects != null:
			# Placed after this loop, oldest first (_place_kept).
			p.sx = px
			p.sy = py
		elif p.keep and r != null:
			var at: SvProjection.Vec2 = Popups._inside(p, r, px, py)
			px = at.x
			py = at.y
		p.obj.position = Vector2(JsMath.round(px), JsMath.round(py))
		if p.pop:
			# Pop-in with overshoot, settling on an integer scale.
			var t: float = JsMath.min(1, age / 0.18)
			var s: float = p.scale * (0.4 + 1.0 * t) if t < 1 else p.scale
			p.set_obj_scale(s if t < 1 else p.scale)
		p.obj.visible = p.life > 0.3 or JsMath.rem(floorf(p.life * 20), 2) == 0
	if keep_in != null and clear_rects != null:
		var clear_list: Array[Depth.Rect] = []
		clear_list.assign(clear_rects)
		# this.keepClearOf?.placed
		var other: Array[Depth.Rect] = []
		if keep_clear_of != null:
			other = keep_clear_of._placed
		if not other.is_empty():
			var both: Array[Depth.Rect] = []
			both.append_array(clear_list)
			both.append_array(other)
			_place_kept(keep_in, both)
		else:
			_place_kept(keep_in, clear_list)

## A kept popup at (px, py), its origin its bottom-centre: the whole box between the sides of `r` and below its top.
static func _inside(p: PopupEntry, r: Depth.Rect, px: float, py: float) -> SvProjection.Vec2:
	var half: float = p.width() / 2
	return SvProjection.Vec2.new(r.x + r.w / 2 if half * 2 >= r.w else JsMath.min(JsMath.max(px, r.x + half), r.x + r.w - half),
		JsMath.max(py, r.y + p.height()))

## Godot-only: the box the letters of a kept popup stand in now, in the popups' coordinates (the story's rule: no `keep_clear`).
func box_of(p: PopupEntry) -> Depth.Rect:
	var at: SvProjection.Vec2 = SvProjection.Vec2.new(p.x, p.y + ground.drop_at(p.x, p.gy))
	if keep_in != null:
		at = Popups._inside(p, keep_in, at.x, at.y)
	var sz: Size = p.size()
	return Depth.Rect.new(at.x - sz.w / 2, at.y - sz.h, sz.w, sz.h)

## Held sideways: each kept popup, oldest first, off the rects to clear and off the ones before it.
func _place_kept(area: Depth.Rect, clear_rects: Array[Depth.Rect]) -> void:
	var placed: Array[Depth.Rect] = _placed
	for p: PopupEntry in _live:
		if not p.keep:
			continue
		var sz: Size = p.size()
		var w: float = sz.w
		var h: float = sz.h
		var at: SvProjection.Vec2 = KeptPlace.kept_place(p.sx, p.sy, w, h, area, clear_rects, placed)
		p.obj.position = Vector2(JsMath.round(at.x), JsMath.round(at.y))
		placed.push_back(Depth.Rect.new(at.x - w / 2, at.y - h, w, h))

func clear() -> void:
	for p: PopupEntry in _live:
		_release(p)
	_live.clear()
	_placed.clear()

## A style value as the TS template literal writes it (`${style.key}`): a string as it is, a number as JS writes it,
## undefined (absent) and null as "undefined" and "null", or `fallback` for an absent or null one (the TS's `?? x`).
static func _js_text(style: Dictionary, key: String, fallback: Variant = null) -> String:
	var v: Variant = style.get(key)
	if v == null:
		if fallback != null:
			return str(fallback)
		return "null" if style.has(key) else "undefined"
	if v is float or v is int:
		return JsNumber.to_str(float(v))
	if v is bool:
		return "true" if v else "false"
	return str(v)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for pool: Array in _text_pool.values():
			for t: PixelText in pool:
				if is_instance_valid(t) and t.get_parent() == null and not t.is_queued_for_deletion():
					t.free()
		_text_pool.clear()
