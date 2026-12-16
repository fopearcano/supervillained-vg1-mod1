## Port of src/ui/screens/optionsLayout.ts
## Where OPTIONS puts its heading and its rows (ui/screens/options_scene.gd).
##
## The TS interface `OptionsPlace` is the inner class `OptionsLayout.OptionsPlace` (`top`, `room`, `heading_y`: a
## float, or null). Renamed: `optionsPlace` is `OptionsLayout.options_place`, its `widthWithin` and `heightWithin`
## Callables (room: float) -> float.
class_name OptionsLayout
extends RefCounted

## Where OPTIONS goes.
class OptionsPlace:
	extends RefCounted
	## The rows' top.
	var top: float
	## The height the rows must fit in (Menu.layout's `max_height`).
	var room: float
	## The heading's centre line (a float), or null: hidden to make way for the rows.
	var heading_y: Variant

	func _init(p_top: float, p_room: float, p_heading_y: Variant) -> void:
		top = p_top
		room = p_room
		heading_y = p_heading_y


## Where OPTIONS goes in a view `w` x `h` (logical px), given its menu's width and height when it
## must fit a height (Menu.width_within, Menu.height_within). Pure (tested).
## - As always: the heading at 22 % of the height, the rows a third of the way down, raised on a
##   short screen so BACK stays on it; on the shortest, the rows close up, then go in columns (a
##   screen held sideways).
## - An upright view too narrow for those columns (the full game's 12 rows, since DIFFICULTY, in a
##   view 258 to 277 px tall: a short browser window): the heading makes way and the rows keep one
##   column from the top margin down.
static func options_place(w: float, h: float, width_within: Callable, height_within: Callable) -> OptionsPlace:
	var room: float = h - 32 - 8
	var tight: float = h - 16
	if float(width_within.call(room)) > w and float(width_within.call(tight)) <= w:
		return OptionsPlace.new(8, tight, null)
	var top: float = JsMath.max(32, JsMath.min(JsMath.round(h * 0.32), h - float(height_within.call(room)) - 8))
	return OptionsPlace.new(top, room, JsMath.min(JsMath.round(h * 0.22), top - 24))
