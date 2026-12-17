## Port of src/ui/minigames/resultBanner.ts
## The end of a mini-game held on its board (story/minigames/mini_game.gd, MiniGameStep): its line
## on a plate, bordered green when it was won, yellow when it was won roughly (with what went wrong
## and A SMALLER REWARD under the line, in yellow, unless the game words its rough end itself) and
## orange when it was lost.
##
## Godot (a Node2D, the TS Container): the TS's `{ w, h }` sizes are the inner class `ResultBanner.Block` (bannerBlock's
## `sub` null for none); a rect is `Depth.Rect`. BannerTone is a String ("won", "rough", "lost"). Renamed (GDScript
## names): `bannerHeight`, `bannerRect`, `bannerTextWidth`, `bannerBlock` are `banner_height`, `banner_rect`,
## `banner_text_width`, `banner_block`; the TS's `show(...)` is `show_result(...)` (CanvasItem owns `show`), its optional
## `place` an empty Callable when absent; `subText` is `sub_text`; the privates `shownW`, `place` are `_shown_w`,
## `_place` (unset, an empty Callable: the TS's default `() => null`, the plate across the board's middle). PIXI's
## `position.set(x, y)` sets the node's position (float32; nothing reads it back).
class_name ResultBanner
extends Node2D

const C := Config.C

## The banner's padding around its line, and the room kept free either side of it (px).
const _PAD: float = 6
const _MARGIN: float = 12


## A text block's size (the TS's `{ w, h }`).
class Block:
	extends RefCounted
	var w: float
	var h: float

	func _init(p_w: float = 0.0, p_h: float = 0.0) -> void:
		w = p_w
		h = p_h


## The banner's height for a line `text_h` tall (what a game's banner_top is asked to make room for).
static func banner_height(text_h: float) -> float:
	return text_h + _PAD * 2


## Where the end of a mini-game shows its line (pure: tests/minigameFrame.test.ts): a plate across
## the board's middle, under the HUD's band sideways, or with its top at `at` when the game asks
## (MiniGame.banner_top), kept on the screen. `text_w` / `text_h` are the line's measured size. (`at`: a float, or null.)
static func banner_rect(w: float, h: float, text_w: float, text_h: float, at: Variant = null) -> Depth.Rect:
	var bw: float = JsMath.min(w - _MARGIN * 2, text_w + _PAD * 2)
	var bh: float = ResultBanner.banner_height(text_h)
	var top: float = Sideways.SIDEWAYS_TOP if Display.is_landscape(w, h) else 0.0
	var y: float = JsMath.round(top + (h - top) * 0.45 - bh / 2) if at == null \
		else JsMath.round(JsMath.max(top, JsMath.min(float(at), h - bh)))
	return Depth.Rect.new(JsMath.round((w - bw) / 2), y, bw, bh)


## The widest a banner's line may run (px), so the plate keeps MARGIN either side of it.
static func banner_text_width(w: float) -> float:
	return w - _MARGIN * 2 - _PAD * 2


## The gap between the banner's line and its sub-lines (px).
const _SUB_GAP: float = 3


## The size of the banner's text: its line, and under it SUB_GAP apart its sub-lines if any (pure).
static func banner_block(line_size: Block, sub_size: Block) -> Block:
	return Block.new(JsMath.max(line_size.w, sub_size.w if sub_size != null else 0.0),
		line_size.h + (_SUB_GAP + sub_size.h if sub_size != null else 0.0))


var plate: SvGraphics = SvGraphics.new()
var line: PixelText
var sub: PixelText
## How it ended (the frame's colour).
var tone: String = "won"
## The lines under the main one ("": none).
var sub_text: String = ""
## The plate as last laid out (the retry buttons stand under it; the tests read it).
var rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)
var _shown_w: float = -1
## Where the game wants the plate's top for a banner `bh` tall (a float, or null: the board's middle), asked at every
## layout. Empty: the TS's default `() => null`.
var _place: Callable = Callable()


func _init() -> void:
	line = PixelText.new("", {"color": C.white, "shadow": "#000000", "align": "center"}).set_origin(0.5)
	sub = PixelText.new("", {"color": C.yellow, "shadow": "#000000", "align": "center"}).set_origin(0.5)
	add_child(plate)
	add_child(line)
	add_child(sub)


## The TS's `show(text, tone, w, h, place?, sub = '')`.
func show_result(text: String, p_tone: String, w: float, h: float, place: Callable = Callable(), p_sub: String = "") -> void:
	tone = p_tone
	sub_text = p_sub
	if place.is_valid():
		_place = place
	line.set_text(text)
	sub.set_text(p_sub)
	sub.visible = p_sub != ""
	_shown_w = -1
	layout(w, h)


func layout(w: float, h: float) -> void:
	if w != _shown_w:
		_shown_w = w
		line.set_style({"max_width": ResultBanner.banner_text_width(w)})
		sub.set_style({"max_width": ResultBanner.banner_text_width(w)})
	var line_size: Block = Block.new(line.text_width, line.text_height)
	var block: Block = ResultBanner.banner_block(line_size,
		Block.new(sub.text_width, sub.text_height) if sub_text != "" else null)
	var at: Variant = _place.call(ResultBanner.banner_height(block.h)) if _place.is_valid() else null
	var r: Depth.Rect = ResultBanner.banner_rect(w, h, block.w, block.h, at)
	rect = r
	plate.clear()
	plate.rect(r.x, r.y, r.w, r.h).fill(0x000000, 0.82)
	Retro.frame_rect(plate, r.x, r.y, r.w, r.h,
		ColorUtil.hex(C.green if tone == "won" else (C.yellow if tone == "rough" else C.orange)))
	var cx: float = JsMath.round(r.x + r.w / 2)
	line.position = Vector2(cx, JsMath.round(r.y + _PAD + line_size.h / 2))
	if sub_text != "":
		sub.position = Vector2(cx, JsMath.round(r.y + _PAD + line_size.h + _SUB_GAP + sub.text_height / 2))
