## Port of src/ui/widgets/paperCard.ts
## The paper cards of the title page (GLOSSARY, COUCH): their inks, text sizes, faux bold text, the card and its small
## framed buttons.
##
## The module is `PaperCard`; its classes `BoldText` and `CardButton` are the inner classes `PaperCard.BoldText` and
## `PaperCard.CardButton` (Node2D: GDScript allows an inner class to extend a node). Renamed (GDScript names): `textW`,
## `textH`, `drawPaperCard`, `captionWidth` are `text_w`, `text_h`, `draw_paper_card`, `caption_width`; BoldText's
## `scale`, `maxWidth`, `lineGap` are `text_scale`, `max_width`, `line_gap`; CardButton's private `box`, `caption` are
## `_box`, `_caption`, and `place` returns a Dictionary `{"w", "h"}` (the TS `{ w, h }`). A container that is neither
## a PixelText nor holds one first has no text size here: the TS reads PIXI's bounds (`o.width`, `o.height`), which no
## caller reaches (COUCH passes PixelTexts and BoldTexts); `text_w` and `text_h` log an error and give 0 there.
class_name PaperCard
extends RefCounted

## Ink colors on the paper cards of the title page (GLOSSARY, COUCH).
const INK: String = "#1c1626"
const FADED: String = "#6a6478"
const PAPER: float = 0xf3ecd8


## Width of the text itself (a PixelText's sprite is padded and rounded up to 16 px; a BoldText
## is its text plus the 1-px offset copy).
static func text_w(o: Node2D) -> float:
	if o is PixelText:
		return (o as PixelText).text_width
	var first: Node = o.get_child(0) if o.get_child_count() > 0 else null
	if first is PixelText:
		return (first as PixelText).text_width + 1
	push_error("PaperCard.text_w: no text to measure (the TS reads the container's bounds)")
	return 0.0


## Height of the text itself (see text_w).
static func text_h(o: Node2D) -> float:
	if o is PixelText:
		return (o as PixelText).text_height
	var first: Node = o.get_child(0) if o.get_child_count() > 0 else null
	if first is PixelText:
		return (first as PixelText).text_height
	push_error("PaperCard.text_h: no text to measure (the TS reads the container's bounds)")
	return 0.0


## Faux bold: the text twice, one pixel apart (two PixelTexts, at x 0 and 1).
class BoldText:
	extends Node2D

	func _init(text: String, color: String, text_scale: float = 1, max_width: float = 0, line_gap: float = 3) -> void:
		for dx: float in [0.0, 1.0]:
			var t: PixelText = PixelText.new(text, {"color": color, "scale": text_scale, "max_width": max_width,
				"line_gap": line_gap})
			t.position.x = dx
			add_child(t)


## A floating paper card: a drop shadow, paper, a double frame in the accent colors.
static func draw_paper_card(g: SvGraphics, x: float, y: float, w: float, h: float, accent: String,
		accent_ink: String) -> void:
	g.clear()
	g.rect(x + 3, y + 3, w, h).fill(0x000000, 0.45)
	g.rect(x, y, w, h).fill(PAPER)
	Retro.frame_rect(g, x, y, w, h, ColorUtil.hex(accent))
	Retro.frame_rect(g, x + 2, y + 2, w - 4, h - 4, ColorUtil.hex(accent_ink), 0.6)


## A small framed text button on a card (CLOSE, <, >): its box, then its caption. It stays at
## (0, 0) in its parent; `place` draws the box and puts the caption in the parent's coordinates.
class CardButton:
	extends Node2D

	var _box: SvGraphics = SvGraphics.new()
	var _caption: PixelText

	func _init(text: String, color: String) -> void:
		_caption = PixelText.new(text, {"color": color})
		add_child(_box)
		add_child(_caption)

	## Width of the caption's text (the button is that, rounded, plus 16).
	var caption_width: float:
		get:
			return _caption.text_width

	## Draws the button with its top-left corner at (x, y). Returns its size.
	func place(x: float, y: float, accent: String, accent_ink: String) -> Dictionary:
		var w: float = JsMath.round(_caption.text_width) + 16
		var h: float = 15
		_caption.position = Vector2(x + 8, y + 4)
		_box.clear()
		_box.rect(x, y, w, h).fill(ColorUtil.hex(accent), 0.18)
		Retro.frame_rect(_box, x, y, w, h, ColorUtil.hex(accent_ink))
		return {"w": w, "h": h}
