## Port of src/ui/story/storyHudLayout.ts
## The story HUD, its notices and the pause panel over them held sideways (a view wider than tall:
## OPTIONS > LANDSCAPE). Pure rules, tested in godot/tests/unit/test_story_hud_sideways.gd. Upright the HUD
## (story_hud.gd), the notices (ui/hud/notice_stack.gd) and the pause menu (story_pause_scene.gd) keep
## the layout they always had, with no plates.
##
## Sideways the HUD has no dark margin to sit on: the stage runs up to the top edge (7.1's bright
## sand, a city wall, a passing soldier). Each block of it (the title, the objective, the mode
## meter, MENU, the three meters) sits on a dark translucent plate just bigger than the block, and
## so does each notice.
##
## (A module with no class: `class_name StoryHudLayout`, its functions static. The interface Rect is `Depth.Rect`; the
## `as const` objects HUD_COLUMN, SIDEWAYS_HUD, NOTICE_LANDSCAPE and SIDEWAYS_PAUSE are inner classes of constants (as
## config.gd writes the TS config's objects); the interface NoticeBand is the inner class `StoryHudLayout.NoticeBand`
## (`max_width` for maxWidth), sidewaysNoticeBands' `{ beside, under }` the inner class `StoryHudLayout.NoticeBands`
## (`beside` null when it does not fit). Renamed (GDScript names): `sidewaysColumnPlates`, `textPlate`,
## `sidewaysNoticeBands`, `mergeNoticeText`, `sidewaysPauseTop` are the statics `sideways_column_plates`, `text_plate`,
## `sideways_notice_bands`, `merge_notice_text`, `sideways_pause_top`; the module's private `PLATE_PAD` and `COUNTED`
## are `_PLATE_PAD` and `_COUNTED` (a RegEx: `\d` written [0-9], JS's; `.` written [^\n\r\x{2028}\x{2029}], JS's
## without the s flag (PCRE's `.` also takes \r, U+2028 and U+2029); and `$` written \z: JS's `$` without the m flag
## matches only at the end). mergeNoticeText's `Number(...)` of the counts is JsNumber.parse_decimal, exact for the
## counts a notice holds (up to 15 digits; a longer one logs an error).)
class_name StoryHudLayout
extends RefCounted

## The HUD's right-hand column, MENU over the three meters, upright and sideways alike: x in px
## left of the view's right edge, y from its top. StoryHud places the icons, the bars, the
## hamburger and MENU from these, and the sideways plates (SIDEWAYS_HUD) are cut round them.
class HUD_COLUMN:
	## The meters' icons (9 px wide, centred): ICON_X left of the right edge, at ICON_Y + k * ROW.
	const ICON_X: float = 62
	const ICON_Y: float = 26
	## Half an icon's width, rounded down.
	const ICON_HALF: float = 4
	## The meters' bars: from BAR_X left of the right edge, at BAR_Y + k * ROW, BAR_W x BAR_H.
	const BAR_X: float = 51
	const BAR_Y: float = 28
	const BAR_W: float = 46
	const BAR_H: float = 4
	## From one meter to the next.
	const ROW: float = 9
	## The hamburger: three lines MENU_ICON_W wide from MENU_ICON_X left of the right edge, from MENU_ICON_Y, 3 px
	## apart.
	const MENU_ICON_X: float = 17
	const MENU_ICON_Y: float = 4
	const MENU_ICON_W: float = 13
	## MENU's label (four letters of the 8-px font, LABEL_W): its right edge LABEL_RIGHT in from the right edge, its top
	## at LABEL_Y.
	const LABEL_RIGHT: float = 3
	const LABEL_Y: float = 13
	const LABEL_W: float = 32


## Plates: px round each block of the HUD sideways (beyond the text's drop shadow).
const _PLATE_PAD: float = 2

## The HUD sideways (px).
class SIDEWAYS_HUD:
	const PAD: float = _PLATE_PAD
	## The plates' colour and opacity.
	const PLATE: float = 0x000000
	const PLATE_ALPHA: float = 0.65
	## The right-hand column's plates, cut round HUD_COLUMN: their width from the right edge (the
	## meters' icons; MENU's label) and their rows (the hamburger's top; MENU's label with its
	## shadow, where the meters' plate starts; the third bar's lower edge).
	const COLUMN_W: float = HUD_COLUMN.ICON_X + HUD_COLUMN.ICON_HALF + _PLATE_PAD
	const MENU_W: float = HUD_COLUMN.LABEL_RIGHT + HUD_COLUMN.LABEL_W + _PLATE_PAD
	const MENU_TOP: float = HUD_COLUMN.MENU_ICON_Y - _PLATE_PAD
	const METERS_TOP: float = HUD_COLUMN.LABEL_Y + 8 + 1
	## The meters' lower edge (the third bar's).
	const METERS_BOTTOM: float = HUD_COLUMN.BAR_Y + 2 * HUD_COLUMN.ROW + HUD_COLUMN.BAR_H
	## Room kept between the column's plates and a notice beside them.
	const GAP: float = 2


## The column's plates on a view `w` wide: MENU's (while it shows) and the meters'.
static func sideways_column_plates(w: float, menu: bool) -> Array[Depth.Rect]:
	const H := SIDEWAYS_HUD
	var right: float = w - 1.0
	var meters: Depth.Rect = Depth.Rect.new(w - H.COLUMN_W, H.METERS_TOP, right - (w - H.COLUMN_W),
		H.METERS_BOTTOM + H.PAD - H.METERS_TOP)
	if not menu:
		var only: Array[Depth.Rect] = [meters]
		return only
	var out: Array[Depth.Rect] = [
		Depth.Rect.new(w - H.MENU_W, H.MENU_TOP, right - (w - H.MENU_W), H.METERS_TOP - H.MENU_TOP),
		meters,
	]
	return out


## The plate round a text block at (x, y), `tw` x `th` px with its 1-px drop shadow.
static func text_plate(x: float, y: float, tw: float, th: float) -> Depth.Rect:
	var p: float = SIDEWAYS_HUD.PAD
	return Depth.Rect.new(x - p, y - p, tw + 1.0 + p * 2.0, th + 1.0 + p * 2.0)


## The notices sideways (px).
class NOTICE_LANDSCAPE:
	## Plate round a notice's text, at its sides (its 1-px outline inside).
	const PAD: float = 3
	## Above and below its text (its outline inside): two notices' plates touch, and a notice of one
	## line fits beside the meters under an objective of two lines (the tablet's beat games).
	const PAD_Y: float = 2
	## One row of the pixel font.
	const LINE: float = 8
	## Off each side when they go under the whole HUD (upright too: w - 16).
	const EDGE: float = 8
	## Under the whole HUD their plates end at least this far above the view's bottom: about level
	## with his feet, so they never come down over the fight or the walks' gesture hints along the
	## bottom (ui/touch/touch_layout.gd).
	const FLOOR_UP: float = 90


## Where notices go: the first one's text top, their centre, where their text wraps and the line their plates end by.
class NoticeBand extends RefCounted:
	var top: float
	var cx: float
	var max_width: float
	var bottom: float

	func _init(p_top: float = 0.0, p_cx: float = 0.0, p_max_width: float = 0.0, p_bottom: float = 0.0) -> void:
		top = p_top
		cx = p_cx
		max_width = p_max_width
		bottom = p_bottom


## sidewaysNoticeBands' `{ beside, under }`.
class NoticeBands extends RefCounted:
	## A NoticeBand, or null.
	var beside: NoticeBand
	var under: NoticeBand

	func _init(p_beside: NoticeBand = null, p_under: NoticeBand = null) -> void:
		beside = p_beside
		under = p_under


## The notices on a view `w` x `h` whose HUD's text (title, objective, mode meter) ends at
## `text_bottom` (its plates' lower edge). `beside`: when a notice of one line fits on its plate
## between that text and a mini-game's board (SIDEWAYS_TOP, where the meters' column ends too),
## they start right under the text, centred in the room left of MENU and the meters, so they keep
## high, clear of what happens on the stage and of the board (null when it does not fit). `under`:
## under the whole HUD, as wide as upright, down to the gesture hints. NoticeStack (ui/hud) puts
## there what does not fit beside, unless a board is up.
static func sideways_notice_bands(w: float, h: float, text_bottom: float) -> NoticeBands:
	const H := SIDEWAYS_HUD
	const N := NOTICE_LANDSCAPE
	var column_bottom: float = H.METERS_BOTTOM + H.PAD
	var under: NoticeBand = NoticeBand.new(JsMath.round(JsMath.max(column_bottom, text_bottom) + N.PAD_Y),
		JsMath.round(w / 2.0), w - N.EDGE * 2.0, h - N.FLOOR_UP)
	var top: float = JsMath.round(text_bottom + N.PAD_Y)
	if top + N.LINE + N.PAD_Y > Sideways.SIDEWAYS_TOP:
		return NoticeBands.new(null, under)
	var left: float = H.PAD
	var right: float = w - H.COLUMN_W - H.GAP
	return NoticeBands.new(
		NoticeBand.new(top, JsMath.round((left + right) / 2.0), right - left - N.PAD * 2.0, Sideways.SIDEWAYS_TOP), under)


## A notice that counts a change: its sign, its number and what changed (+1 SENTIMENT).
static var _COUNTED: RegEx = RegEx.create_from_string("^([+-])([0-9]+) ([^\\n\\r\\x{2028}\\x{2029}]+)\\z")


## A notice pushed while another of the same colour waits for room (sideways, NoticeStack): the
## text the two make together, or null when they stay apart. The same words wait once, and two
## counted changes of one meter add up (+1 SENTIMENT and +1 SENTIMENT: +2 SENTIMENT), so a beat
## game's hits never pile up behind the HUD.
static func merge_notice_text(waiting: String, pushed: String) -> Variant:
	var a: RegExMatch = _COUNTED.search(waiting)
	var b: RegExMatch = _COUNTED.search(pushed)
	if a != null and b != null and a.get_string(1) == b.get_string(1) and a.get_string(3) == b.get_string(3):
		var sum: float = JsNumber.parse_decimal(a.get_string(2)) + JsNumber.parse_decimal(b.get_string(2))
		return "%s%s %s" % [a.get_string(1), JsNumber.to_str(sum), a.get_string(3)]
	return waiting if waiting == pushed else null


## The story's pause panel sideways: opaque (the notices, just under the short HUD, would show
## through behind PAUSED), and above the dialogue box (its speaker's name) while a line of up to
## CLEAR_ROWS rows shows (8-px rows, 3 px apart: dialogue_box.gd), GAP px over it.
class SIDEWAYS_PAUSE:
	const ALPHA: float = 1
	const CLEAR_ROWS: float = 3
	const GAP: float = 4
	const MARGIN: float = 4


## The pause panel's top on a view `h` high, for a panel `panel_h` high: centred, unless that would cross the dialogue
## box.
static func sideways_pause_top(h: float, panel_h: float) -> float:
	const P := SIDEWAYS_PAUSE
	var rows: float = P.CLEAR_ROWS * 8.0 + (P.CLEAR_ROWS - 1.0) * 3.0
	var box_top: float = h - StoryLayout.SIDEWAYS_DIALOGUE.BOTTOM - StoryLayout.sideways_box_height(rows)
	return JsMath.max(P.MARGIN, JsMath.min(JsMath.round(h / 2.0 - panel_h / 2.0), box_top - P.GAP - panel_h))
