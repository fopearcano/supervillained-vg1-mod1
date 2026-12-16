## Port of src/ui/story/showcase.ts
## A thing seen close up (the plunder of 7.9: its detail drawing at its own size, in a gilt frame,
## its name under it; a small drawing, a piece of the knight's kit, at a whole multiple of its size,
## STORY.SHOWCASE.MIN_SIDE px on its long side at least), over the walk, which goes on: for STORY.SHOWCASE.SECONDS after a pickup, or
## held through a line until `hide_showcase()` (the pile's horses and kings). It is drawn under the HUD and
## the touch controls (the story scene's layers), which stay readable over it. Upright it hangs
## under the HUD in the middle, and under the notices showing when it comes, as far as it stays
## above Zampanò's head; sideways it stands at one side: the side away from Zampanò, or, with him
## in the middle, away from the action button. Either way it keeps above the dialogue box. A
## pickup's close-up asked for while another pickup's shows waits for it to end (the latest one
## waiting); a held one, the script's, shows at once.
##
## (The TS "extends Container" is a Node2D: `visible` is the node's, PIXI's `alpha` the property `alpha` (the double
## set, shown as `modulate.a`). The interface ShowcaseView is the inner class `Showcase.ShowcaseView`: five Callables
## the story scene gives (lambdas that read the scene hold it through a weakref: godot/CLAUDE.md, phase 06), whose
## defaults are the TS's NO_VIEW (a ShowcaseView made with no arguments is NO_VIEW; the constructor's default `view`
## is one). A texture is a `Textures.Tex` (PIXI's `texture.width`/`height` are its `width()`/`height()`); the picture is
## a Sprite2D (`centered = false`) whose anchor (0.5, 0) is kept as a fraction of its texture's size, as PIXI keeps it
## (`_set_picture`), and the texture it shows is kept as `_picture_tex` (PIXI's `picture.texture`); PIXI's
## `roundPixels` is the logical view's snapping (godot/project.godot). The frame is a `Showcase.FrameGraphics` (an
## SvGraphics that strokes inside a shape: PIXI's `alignment: 1`). `placed` is a Dictionary {cx, top}; the waiting
## close-up `next` a Dictionary {texture, caption} or null; show's `opts` a Dictionary {hold?} (absent: the TS's
## undefined). Renamed (GDScript names): `show` and `hide` are `show_sprite` and `hide_showcase` (CanvasItem has
## `show()` and `hide()`), `showTexture` is `show_texture`; the private `frame`, `picture`, `caption`, `t`, `hold`,
## `atLeft`, `placed`, `noticeFloor`, `next`, `w`, `h`, `view`, `place` are `_frame`, `_picture`, `_caption`, `_t`,
## `_hold`, `_at_left`, `_placed`, `_notice_floor`, `_next`, `_w`, `_h`, `_view`, `_place`; place's `S` and update's
## `S` are `Config.STORY.SHOWCASE`.)
class_name Showcase
extends Node2D

const C := Config.C


## What the showcase must keep clear of, read from the story scene while it shows. Each member is a Callable taking
## nothing; the defaults are the TS's NO_VIEW (no one on stage, no dialogue, no HUD, no notices, right-handed).
class ShowcaseView:
	extends RefCounted
	## Whether the touch buttons are on the left (CONTROLS): () -> bool.
	var left_handed: Callable = func() -> bool: return false
	## Zampanò's x on screen (view px), or null with no one on stage: () -> Variant (a float or null).
	var player_x: Callable = func() -> Variant: return null
	## The dialogue box's top edge while a line shows, or null: () -> Variant (a float or null).
	var dialogue_top: Callable = func() -> Variant: return null
	## Upright: the HUD's lowest line (the objective, or the mode bar under it); it hangs below: () -> float.
	var hud_bottom: Callable = func() -> float: return 0.0
	## Upright: below the notices showing (where the next would go), or 0 with none: () -> float.
	var notices_bottom: Callable = func() -> float: return 0.0

	## Callables left empty keep NO_VIEW's.
	func _init(p_left_handed: Callable = Callable(), p_player_x: Callable = Callable(),
			p_dialogue_top: Callable = Callable(), p_hud_bottom: Callable = Callable(),
			p_notices_bottom: Callable = Callable()) -> void:
		if p_left_handed.is_valid():
			left_handed = p_left_handed
		if p_player_x.is_valid():
			player_x = p_player_x
		if p_dialogue_top.is_valid():
			dialogue_top = p_dialogue_top
		if p_hud_bottom.is_valid():
			hud_bottom = p_hud_bottom
		if p_notices_bottom.is_valid():
			notices_bottom = p_notices_bottom


## PIXI's stroke `alignment: 1` (inside the shape), which SvGraphics lacks (it strokes on the outline's middle,
## PIXI's 0.5). The frame records its stroke as SvGraphics records any (`stroke_inside` calls `stroke`: the fixtures
## compare the instructions with the TS's) and notes it; it paints a rect stroked inside as the band within the rect's
## edges, `width` px deep (the TS's pixels: a 1-px frame just inside the box), every other instruction as SvGraphics
## paints it, in order.
class FrameGraphics:
	extends SvGraphics
	## The strokes that lie inside their shapes.
	var _inside: Array[SvGraphics.Instruction] = []

	## The TS `stroke({ width, color, alpha, alignment: 1 })`.
	func stroke_inside(width: float, color: float, alpha: float = 1.0) -> FrameGraphics:
		var n: int = instructions.size()
		stroke(width, color, alpha)
		if instructions.size() > n:
			_inside.append(instructions[n])
		return self

	func clear() -> SvGraphics:
		_inside.clear()
		return super()

	func _draw() -> void:
		var all: Array[SvGraphics.Instruction] = instructions
		for ins: SvGraphics.Instruction in all:
			if not _inside.has(ins):
				var one: Array[SvGraphics.Instruction] = [ins]
				instructions = one
				super()
				continue
			var c: Color = SvGraphics.to_color(ins.color, ins.alpha)
			var d: float = (ins as SvGraphics.Stroke).width
			for s: SvGraphics.Shape in ins.shapes:
				if not s is SvGraphics.RectShape:
					continue
				var rs: SvGraphics.RectShape = s
				var r: Rect2 = Rect2(rs.x, rs.y, rs.w, rs.h).abs()
				draw_rect(Rect2(r.position.x, r.position.y, r.size.x, d), c, true)
				draw_rect(Rect2(r.position.x, r.end.y - d, r.size.x, d), c, true)
				draw_rect(Rect2(r.position.x, r.position.y + d, d, r.size.y - 2 * d), c, true)
				draw_rect(Rect2(r.end.x - d, r.position.y + d, d, r.size.y - 2 * d), c, true)
		instructions = all


var _frame: FrameGraphics = FrameGraphics.new()
var _picture: Sprite2D = Sprite2D.new()
## The texture the picture shows (PIXI's `picture.texture`).
var _picture_tex: Textures.Tex = null
var _caption: PixelText = PixelText.new("", {"color": C.yellow, "shadow": "#000000", "align": "center"}).set_origin(0.5, 0.0)
var _t: float = 0.0
var _hold: bool = false
## Sideways: whether it stands at the left (chosen when it is shown).
var _at_left: bool = true
var _placed: Dictionary[String, float] = {"cx": NAN, "top": NAN}
## Upright: the notices' lower edge when it was shown (it hangs below them).
var _notice_floor: float = 0.0
## A pickup's close-up asked for while another showed: shown when that one ends ({texture, caption}, or null).
var _next: Variant = null
var _w: float = 216.0
var _h: float = 400.0
var _view: ShowcaseView
## PIXI's container alpha (the double set; the node shows it as `modulate.a`).
var alpha: float = 1.0:
	set(value):
		alpha = value
		modulate.a = value


func _init(p_view: ShowcaseView = null) -> void:
	# NO_VIEW: a ShowcaseView with its defaults.
	_view = p_view if p_view != null else ShowcaseView.new()
	# picture.anchor.set(0.5, 0): the offset follows the texture (_set_picture); roundPixels: the view snaps.
	_picture.centered = false
	add_child(_frame)
	add_child(_picture)
	add_child(_caption)
	visible = false


## Shows `key` (a sprite) with its name; one at a time, the last one asked for. `hold`: it stays
## until `hide_showcase()` (over a line about it), instead of the pickup's few seconds.
func show_sprite(key: String, caption: String, opts: Dictionary = {}) -> void:
	show_texture(Textures.textures.get_tex(Manifest.sprite_name(key)), caption, opts)


## The same for a drawing made outside the sprite manifest (the One-Dog Band's close-ups).
func show_texture(texture: Textures.Tex, caption: String, opts: Dictionary = {}) -> void:
	if opts.get("hold", false) == true:
		_next = null
	elif visible and not _hold:
		# A pickup's close-up is not cut short by the next one: that one waits (the latest only).
		_next = {"texture": texture, "caption": caption}
		return
	_set_picture(texture)
	_caption.set_text(caption)
	_t = 0.0
	# opts.hold ?? false
	_hold = opts.get("hold", false) == true
	alpha = 0.0
	visible = true
	var x: Variant = _view.player_x.call()
	var middle: bool = x == null or absf(float(x) - _w / 2) < Config.STORY.SHOWCASE.MIDDLE
	_at_left = not bool(_view.left_handed.call()) if middle else float(x) > _w / 2
	_notice_floor = _view.notices_bottom.call()
	_placed = {"cx": NAN, "top": NAN}
	_place()


## PIXI's `picture.texture = texture`, its anchor (0.5, 0) kept as a fraction of the texture's size.
func _set_picture(texture: Textures.Tex) -> void:
	_picture_tex = texture
	_picture.texture = texture.texture
	_picture.offset = Vector2(-0.5 * texture.width(), 0)


## Lets it go: a held one fades out now, a timed one as soon as it may.
func hide_showcase() -> void:
	if not visible:
		return
	_hold = false
	_t = JsMath.max(_t, Config.STORY.SHOWCASE.SECONDS - Config.STORY.SHOWCASE.FADE)


func layout(w: float, h: float) -> void:
	_w = w
	_h = h
	_caption.set_style({"max_width": JsMath.min(w - 16, 150.0)})
	_placed = {"cx": NAN, "top": NAN}
	if visible:
		_place()


func _place() -> void:
	# S is Config.STORY.SHOWCASE.
	var tex: Textures.Tex = _picture_tex
	var k: float = JsMath.max(1.0, floorf(Config.STORY.SHOWCASE.MIN_SIDE / JsMath.max(JsMath.max(tex.width(), tex.height()),
		1.0)))
	_picture.scale = Vector2(k, k)
	var pw: float = tex.width() * k
	var ph: float = tex.height() * k
	var box_w: float = JsMath.max(pw, _caption.text_width) + Config.STORY.SHOWCASE.PAD * 2
	var box_h: float = ph + Config.STORY.SHOWCASE.PAD * 3 + _caption.text_height
	var half: float = ceilf(box_w / 2)
	var sideways: bool = Display.is_landscape(_w, _h)
	var cx: float = JsMath.round(_w / 2) if not sideways \
		else (Config.STORY.SHOWCASE.MARGIN + half if _at_left else _w - Config.STORY.SHOWCASE.MARGIN - half)
	# Upright under the HUD's lowest line (an errand's objective and its bar reach further down
	# than TOP) and the notices it came under, as far as it stays above Zampanò's head; a tall
	# one there stays at TOP, the HUD reading over it.
	var headroom: float = JsMath.round(_h / 2) - Config.STORY.SHOWCASE.HEAD - box_h
	var below: float = JsMath.max(JsMath.round(_view.hud_bottom.call()), _notice_floor) + Config.STORY.SHOWCASE.PAD
	var top: float = Sideways.SIDEWAYS_TOP if sideways \
		else JsMath.max(Config.STORY.SHOWCASE.TOP, JsMath.min(below, headroom))
	# Clear of the dialogue box while a line shows (it is drawn over the showcase).
	var under: Variant = _view.dialogue_top.call()
	if under != null:
		top = JsMath.max(Config.STORY.SHOWCASE.PAD, JsMath.min(top, float(under) - Config.STORY.SHOWCASE.PAD - box_h))
	if cx == _placed["cx"] and top == _placed["top"]:
		return
	_placed = {"cx": cx, "top": top}
	var left: float = cx - half
	_frame.clear()
	_frame.rect(left, top, box_w, box_h).fill(0x120818, 0.85)
	_frame.rect(left, top, box_w, box_h)
	_frame.stroke_inside(1, 0xe8c040)
	_picture.position = Vector2(cx, top + Config.STORY.SHOWCASE.PAD)
	_caption.position = Vector2(cx, top + Config.STORY.SHOWCASE.PAD * 2 + ph)


func update(dt: float) -> void:
	if not visible:
		return
	# S is Config.STORY.SHOWCASE.
	_t += dt
	if _hold:
		_t = JsMath.min(_t, Config.STORY.SHOWCASE.FADE)
	if _t >= Config.STORY.SHOWCASE.SECONDS:
		visible = false
		var next: Variant = _next
		_next = null
		if next != null:
			show_texture((next as Dictionary)["texture"], (next as Dictionary)["caption"])
		return
	alpha = JsMath.min(JsMath.min(1.0, _t / Config.STORY.SHOWCASE.FADE),
		(Config.STORY.SHOWCASE.SECONDS - _t) / Config.STORY.SHOWCASE.FADE)
	_place()
