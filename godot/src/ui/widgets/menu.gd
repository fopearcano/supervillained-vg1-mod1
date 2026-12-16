## Port of src/ui/widgets/menu.ts
## A vertical list of retro buttons (Menu), the columns it takes on a short screen (rows_per_column) and its arrows
## (menu_step).
##
## The TS interface `MenuItem` is the inner class `Menu.MenuItem` (`label`: a String or a Callable returning one,
## `action`: a Callable, `color`: a CSS string, "" for the TS's undefined: the button's default colour); `Menu.item`
## builds one. Renamed (GDScript names): `rowsPerColumn`, `menuStep`, `rowRect`, `contentHeight`, `heightWithin`,
## `widthWithin`, `refreshLabels` are `rows_per_column`, `menu_step`, `row_rect`, `content_height`, `height_within`,
## `width_within`, `refresh_labels`; the private method `rowsPerColumn(maxHeight)` is `_rows_per_column` (the module's
## function keeps the name), the private `gapWithin`, `redraw`, `list`, `time`, `perColumn`, `nav`, `itemWidth`,
## `itemH`, `gap` are `_gap_within`, `_redraw`, `_list`, `_time`, `_per_column`, `_nav`, `_item_width`, `_item_h`,
## `_gap`. `rows` is public: scripts read `menu.rows[k].text.content` (the TS reads the private field at run time).
## `row_rect` returns a `Depth.Rect`. Numbers are floats, as the TS's (`_per_column` is INF for the TS Infinity);
## `selected` is PickList's float index.
class_name Menu
extends Node2D

## One row of a menu: its label (a String, or a Callable giving it), what it does, its colour ("" = the default).
class MenuItem:
	extends RefCounted
	var label: Variant
	var action: Callable
	var color: String

	func _init(p_label: Variant, p_action: Callable, p_color: String = "") -> void:
		label = p_label
		action = p_action
		color = p_color


## A MenuItem (the TS object literal `{ label, action, color? }`).
static func item(label: Variant, action: Callable, color: String = "") -> MenuItem:
	return MenuItem.new(label, action, color)


## Space between two columns of buttons (a screen held sideways, too short for one column).
const COLUMN_GAP: float = 8
## The narrowest gap between two rows before the menu takes a second column.
const MIN_GAP: float = 2


## How many of `n` buttons `item_h` high a column holds in `max_height`: all of them, unless they
## cannot fit even with their gaps closed up; then the fewest columns that fit, shared out evenly.
## Pure (tested).
static func rows_per_column(n: float, item_h: float, max_height: float) -> float:
	var fits: Callable = func(k: float) -> bool: return k * item_h + (k - 1) * MIN_GAP <= max_height
	if n < 2 or fits.call(n):
		return n
	var cols: float = 2
	while cols < n:
		var per: float = ceilf(n / cols)
		if fits.call(per):
			return per
		cols += 1
	return 1


## Where an arrow takes a menu's selection, `k` of `n` buttons in columns of `per` (filled top to
## bottom): up / down through them all, wrapping round; left / right across the columns on the same
## row (the last column may be shorter: then its last button). Pure (tested).
static func menu_step(k: float, n: float, per: float, dir: String) -> float:
	if dir == "up" or dir == "down":
		return PickList.column_step(k, n, dir)
	var cols: float = ceilf(n / per)
	var col: float = JsMath.rem(floorf(k / per) + (-1.0 if dir == "left" else 1.0) + cols, cols)
	return JsMath.min(n - 1, col * per + JsMath.rem(k, per))


const UP_DOWN: Array[String] = ["up", "down"]
const ARROWS: Array[String] = ["up", "down", "left", "right"]


## It is its own root (callers read `.root`).
var root: Menu:
	get:
		return self
var rows: Array[SvMenuButton] = []
## Selection, keys and taps (it holds `rows` itself).
var _list: PickList = PickList.new(rows)
var _time: float = 0.0
## Rows per column at the last layout (all of them: one column).
var _per_column: float = INF
## The arrows: up / down; left / right too while the buttons are in columns (set by layout).
var _nav: PickList.ListNav = PickList.ListNav.new(UP_DOWN, func(k: float, n: float, dir: String) -> float:
	return Menu.menu_step(k, n, _per_column, dir))
var _item_width: float
var _item_h: float
var _gap: float


func _init(items: Array[MenuItem], p_item_width: float = 120, p_item_h: float = 18, p_gap: float = 6) -> void:
	_item_width = p_item_width
	_item_h = p_item_h
	_gap = p_gap
	for it: MenuItem in items:
		var row: SvMenuButton = SvMenuButton.new(it, _item_width, _item_h)
		root.add_child(row)
		rows.push_back(row)


## The selected button (the keyboard's; a tap selects the button it picks).
var selected: float:
	get:
		return _list.selected
	set(value):
		_list.selected = value


## Number of buttons.
var count: int:
	get:
		return rows.size()


## A button's rectangle (after layout).
func row_rect(i: int) -> Depth.Rect:
	var r: SvMenuButton = rows[i]
	return Depth.Rect.new(r.box_x, r.box_y, r.box_w, r.box_h)


var content_height: float:
	get:
		return height_within(INF)


## The menu's height when it must fit in `max_height` (its gaps shrunk, to 2 px at least; then in columns).
func height_within(max_height: float) -> float:
	var n: float = _rows_per_column(max_height)
	return n * _item_h + JsMath.max(0.0, n - 1) * _gap_within(max_height, n)


## The menu's width when it must fit in `max_height`: one button, or its columns side by side.
func width_within(max_height: float) -> float:
	var cols: float = ceilf(rows.size() / _rows_per_column(max_height))
	return cols * _item_width + (cols - 1) * COLUMN_GAP


## How many rows a column holds in `max_height` (rows_per_column).
func _rows_per_column(max_height: float) -> float:
	return Menu.rows_per_column(rows.size(), _item_h, max_height)


## `n` NAN stands for the omitted argument (the TS default `this.rows.length`).
func _gap_within(max_height: float, n: float = NAN) -> float:
	if is_nan(n):
		n = rows.size()
	if n < 2 or max_height >= n * _item_h + (n - 1) * _gap:
		return _gap
	return JsMath.max(MIN_GAP, JsMath.min(_gap, floorf((max_height - n * _item_h) / (n - 1))))


## Places the menu with its top-center at (cx, top); on a screen too short for it, the gaps
## between the rows shrink so it fits in `max_height`, and if it still does not fit, the rows go
## in columns side by side, centred on `cx`.
func layout(cx: float, top: float, max_height: float = INF) -> void:
	var per: float = _rows_per_column(max_height)
	_per_column = per if per < rows.size() else INF
	_nav.dirs = ARROWS if columns else UP_DOWN
	var step: float = _item_h + _gap_within(max_height, per)
	var left: float = cx - width_within(max_height) / 2 + _item_width / 2
	for k: int in rows.size():
		var r: SvMenuButton = rows[k]
		var col: float = floorf(k / per)
		var rcx: float = left + col * (_item_width + COLUMN_GAP) if per < rows.size() else cx
		var x: float = JsMath.round(rcx - _item_width / 2)
		var y: float = JsMath.round(top + JsMath.rem(k, per) * step)
		r.place(x, y, JsMath.round(rcx), JsMath.round(y + _item_h / 2))
	_redraw()


## The buttons are in columns (left/right step across them).
var columns: bool:
	get:
		return _per_column < rows.size()


func refresh_labels() -> void:
	for r: SvMenuButton in rows:
		r.refresh_label()


func update(dt: float, input: SvInput) -> void:
	_time += dt
	var k: float = _list.pick(input, _nav, _time)
	# this.rows[k]?.item.action(): no row there, nothing.
	if k >= 0 and k < rows.size():
		rows[int(k)].item.action.call()


func _redraw() -> void:
	_list.paint_all(_time)
