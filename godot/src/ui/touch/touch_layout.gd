## Port of src/ui/touch/touchLayout.ts
## Where the walks' touch controls go (pure; tests/landscapeWalkHud.test.ts): the round buttons
## for the right hand (TouchControls mirrors them for the left), the top of the thumb zones, the
## joystick and gesture zones and the resting joystick. Held upright (portrait) every value is the
## one the scenes always used; held sideways (a view wider than tall, OPTIONS > LANDSCAPE) the
## buttons sit in an arc round the right thumb's resting place, in from the screen's edges, and the
## thumb zones are the outer parts of the screen, the middle (where Zampanò is) left to taps.
##
## Renamed (GDScript names): `greenZoneTouchLayout`, `storyTouchLayout`, `thumbZones`, `ghostJoystickAt`,
## `gestureHintsAt` are `green_zone_touch_layout`, `story_touch_layout`, `thumb_zones`, `ghost_joystick_at`,
## `gesture_hints_at`; the private constants `HINT_HALF`, `HINT_CLEAR` are `_HINT_HALF`, `_HINT_CLEAR`. The TS
## interface TouchView is the inner class `TouchLayout.TouchView`; the layouts' `{ buttons, view }` is
## `TouchLayout.Layout`, thumbZones' `{ joystick, gesture }` is `TouchLayout.Zones` (zones are `InputTypes.Zone`), a
## point `{ x, y }` is an `SvProjection.Vec2`. A ButtonLayout's switcher fields left out (the TS undefined) are NAN
## (`TouchControls.ButtonLayout`).
class_name TouchLayout
extends RefCounted

## The view the controls are laid out on: `top` is where the thumb zones start (below the HUD).
class TouchView extends RefCounted:
	var w: float
	var h: float
	var top: float

	func _init(p_w: float = 0.0, p_h: float = 0.0, p_top: float = 0.0) -> void:
		w = p_w
		h = p_h
		top = p_top

## A walk's buttons for the right hand and its view (the TS `{ buttons: ButtonLayout; view: TouchView }`).
class Layout extends RefCounted:
	var buttons: TouchControls.ButtonLayout
	var view: TouchView

	func _init(p_buttons: TouchControls.ButtonLayout, p_view: TouchView) -> void:
		buttons = p_buttons
		view = p_view

## The joystick zone and the gesture zone (the TS `{ joystick: Zone; gesture: Zone }`).
class Zones extends RefCounted:
	var joystick: InputTypes.Zone
	var gesture: InputTypes.Zone

	func _init(p_joystick: InputTypes.Zone, p_gesture: InputTypes.Zone) -> void:
		joystick = p_joystick
		gesture = p_gesture

## The Green Zone walk's buttons (PEE, BARK, RUN) for the right hand, and the top of the thumb zones.
static func green_zone_touch_layout(w: float, h: float) -> Layout:
	if not Display.is_landscape(w, h):
		return Layout.new(TouchControls.ButtonLayout.new(w - 60.0, h - 50.0, 15.0, w - 23.0, h - 60.0, 17.0, w - 42.0,
			h - 98.0, 15.0), TouchView.new(w, h, 60.0))
	# BARK where the thumb rests, PEE below it toward the middle (its droplets above-left of it), RUN above.
	return Layout.new(TouchControls.ButtonLayout.new(w - 88.0, h - 34.0, 15.0, w - 44.0, h - 56.0, 17.0, w - 56.0,
		h - 104.0, 15.0), TouchView.new(w, h, 60.0))

## A story walk's buttons (the action button, RUN, the switcher; PEE is hidden there) for the right hand.
static func story_touch_layout(w: float, h: float) -> Layout:
	if not Display.is_landscape(w, h):
		return Layout.new(
			TouchControls.ButtonLayout.new(w - 60.0, h - 50.0, 15.0, w - 26.0, h - 40.0, 19.0, w - 45.0, h - 80.0, 15.0,
				w - 66.0, h - 30.0, 10.0),
			TouchView.new(w, h, 70.0),
		)
	return Layout.new(
		TouchControls.ButtonLayout.new(w - 88.0, h - 34.0, 15.0, w - 44.0, h - 56.0, 19.0, w - 56.0, h - 106.0, 15.0,
			w - 90.0, h - 34.0, 10.0),
		TouchView.new(w, h, 70.0),
	)

## The joystick zone (the thumb's side) and the gesture zone (the buttons' side), below `top`;
## `mirrored` for the left hand. Upright: the joystick takes INPUT.JOYSTICK_ZONE of the width from
## its side and the gestures the rest, as always.
static func thumb_zones(view: TouchView, mirrored: bool) -> Zones:
	var w: float = view.w
	var h: float = view.h
	var top: float = view.top
	if not Display.is_landscape(w, h):
		var thumb_w: float = JsMath.round(w * Config.INPUT.JOYSTICK_ZONE)
		return (
			Zones.new(InputTypes.Zone.new(w - thumb_w, top, thumb_w, h - top), InputTypes.Zone.new(0.0, top, w - thumb_w, h - top))
			if mirrored
			else Zones.new(InputTypes.Zone.new(0.0, top, thumb_w, h - top), InputTypes.Zone.new(thumb_w, top, w - thumb_w, h - top))
		)
	var joy_w: float = JsMath.round(w * Config.INPUT.LANDSCAPE_ZONES.JOY)
	var gesture_w: float = JsMath.round(w * Config.INPUT.LANDSCAPE_ZONES.GESTURE)
	return (
		Zones.new(InputTypes.Zone.new(w - joy_w, top, joy_w, h - top), InputTypes.Zone.new(0.0, top, gesture_w, h - top))
		if mirrored
		else Zones.new(InputTypes.Zone.new(0.0, top, joy_w, h - top), InputTypes.Zone.new(w - gesture_w, top, gesture_w, h - top))
	)

## Where the resting joystick shows (its centre), on the joystick's side.
static func ghost_joystick_at(w: float, h: float, mirrored: bool) -> SvProjection.Vec2:
	# The TS `g`, LANDSCAPE_GHOST or GHOST_JOYSTICK: config.gd's tables are classes, read field by field here.
	var inset_x: float = Config.INPUT.LANDSCAPE_GHOST.INSET_X if Display.is_landscape(w, h) else Config.INPUT.GHOST_JOYSTICK.INSET_X
	var inset_y: float = Config.INPUT.LANDSCAPE_GHOST.INSET_Y if Display.is_landscape(w, h) else Config.INPUT.GHOST_JOYSTICK.INSET_Y
	return SvProjection.Vec2.new(w - inset_x if mirrored else inset_x, h - inset_y)

## The left of the gesture hints' rows and the middle of the first (rows go down 11 px apart, each
## [mark, word] about HINT_W px wide, HINTS_H for three). Upright: 40 px above the higher of RUN and
## the action button, at the gesture zone's left, as always. Sideways there is no room above the
## buttons (the story's notices come down under the short HUD there), and his height is the
## fight's: the rows go along the bottom, ending HINTS_SIDEWAYS_BOTTOM above it, at the gesture
## zone's inner side (toward the middle of the screen), moved further in where a button would be
## nearer than HINT_CLEAR (PEE or the switcher on a tablet held sideways: the rows then start in
## the strip between the thumbs' zones, under his feet). The notices keep above the bottom band
## (NOTICE_LANDSCAPE.FLOOR_UP, ui/story/storyHudLayout.ts). `l`: the buttons as placed on the
## screen (TouchControls' layout: mirrored for the left hand); `zone`: the gesture zone, the same.
static func gesture_hints_at(l: TouchControls.ButtonLayout, zone: InputTypes.Zone, view: TouchView,
		mirrored: bool) -> SvProjection.Vec2:
	if not Display.is_landscape(view.w, view.h):
		return SvProjection.Vec2.new(JsMath.round(zone.x + 6.0),
			JsMath.round(JsMath.min(l.run_y - l.run_r, l.bark_y - l.bark_r) - 40.0))
	var top: float = view.h - HINTS_SIDEWAYS_BOTTOM - HINTS_H
	# In the right hand's terms (the left hand mirrors it): the rows' left edge, in from the zone's.
	var rh: Callable = func(x: float) -> float: return view.w - x if mirrored else x
	var x: float = (view.w - (zone.x + zone.w) if mirrored else zone.x) + 6.0
	var buttons: Array[PackedFloat64Array] = [
		PackedFloat64Array([rh.call(l.pee_x), l.pee_y, l.pee_r]),
		PackedFloat64Array([rh.call(l.bark_x), l.bark_y, l.bark_r]),
		PackedFloat64Array([rh.call(l.run_x), l.run_y, l.run_r]),
	]
	if not is_nan(l.switch_x) and not is_nan(l.switch_y) and not is_nan(l.switch_r):
		buttons.push_back(PackedFloat64Array([rh.call(l.switch_x), l.switch_y, l.switch_r]))
	for b: PackedFloat64Array in buttons:
		var bx: float = b[0]
		var by: float = b[1]
		var r: float = b[2]
		# The rows' nearest point to the button.
		var nx: float = JsMath.max(x, JsMath.min(bx, x + HINT_W))
		var ny: float = JsMath.max(top, JsMath.min(by, top + HINTS_H))
		if JsMath.hypot(bx - nx, by - ny) < r + _HINT_CLEAR:
			x = JsMath.min(x, bx - r - _HINT_CLEAR - HINT_W)
	return SvProjection.Vec2.new(JsMath.round(view.w - x - HINT_W if mirrored else x), JsMath.round(top + _HINT_HALF))

## A gesture hint row's width (the mark, its gap and the longest word, SHIELD / SWITCH / ACTION).
const HINT_W: float = 58.0
## Half a hint row's height (rows are placed by their middle).
const _HINT_HALF: float = 5.0
## The three hint rows' height: from the first row's top to the third's bottom (rows 11 px apart).
const HINTS_H: float = 2.0 * 11.0 + _HINT_HALF * 2.0
## Sideways: the hint rows end this far above the view's bottom (along it, beside the buttons' arc).
const HINTS_SIDEWAYS_BOTTOM: float = 8.0
## Sideways: the hint rows keep at least this far from a button's edge (px).
const _HINT_CLEAR: float = 7.0
