## Port of src/ui/widgets/menuButton.ts
## One retro button of a Menu: its box and its label, [box, text]. It stays at 0, 0; its
## rectangle (box_x, box_y, box_w, box_h) is in the menu's coordinates, set by the menu's layout. The
## menu picks it with keys and taps through a PickList (pick_list.gd).
## Scripts read `item` and `text` (scripts/story-smoke.mjs, scripts/screenshot.mjs; here the automation).
##
## class_name SvMenuButton (Godot has a MenuButton). Renamed (GDScript names): `boxX`, `boxY`, `boxW`, `boxH`,
## `refreshLabel` are `box_x`, `box_y`, `box_w`, `box_h`, `refresh_label`; the private `box` is `_box` (an
## SvGraphics); `draw(sel, blink)` is `paint(sel, blink)` (CanvasItem has a `draw` signal); the module's `label` is the
## static `label_of`.
class_name SvMenuButton
extends Node2D

var _box: SvGraphics
var text: PixelText
var box_x: float = 0.0
var box_y: float = 0.0
var item: Menu.MenuItem
var box_w: float
var box_h: float


func _init(p_item: Menu.MenuItem, p_box_w: float, p_box_h: float) -> void:
	item = p_item
	box_w = p_box_w
	box_h = p_box_h
	var box: SvGraphics = SvGraphics.new()
	var label_text: PixelText = PixelText.new(SvMenuButton.label_of(item), {
		"color": item.color if item.color != "" else Retro.C.yellow, "shadow": "#120818"}).set_origin(0.5, 0.5)
	_box = box
	text = label_text
	add_child(box)
	add_child(label_text)


## Puts the box's top-left at (box_x, box_y) and the label's centre at (text_x, text_y).
func place(p_box_x: float, p_box_y: float, text_x: float, text_y: float) -> void:
	box_x = p_box_x
	box_y = p_box_y
	text.position = Vector2(text_x, text_y)


func refresh_label() -> void:
	text.set_text(SvMenuButton.label_of(item))


## Repaints the box: `sel` is the keyboard selection, `blink` its frame's blink.
func paint(sel: bool, blink: bool) -> void:
	Retro.paint_button(_box, box_x, box_y, box_w, box_h, sel, blink, {"alpha": 0.55, "sel_alpha": 0.75})


## The item's label: its text, or what its function returns.
static func label_of(p_item: Menu.MenuItem) -> String:
	return p_item.label.call() if p_item.label is Callable else str(p_item.label)
