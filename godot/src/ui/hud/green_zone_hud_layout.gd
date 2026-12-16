## Port of src/ui/hud/greenZoneHudLayout.ts
## The Green Zone HUD held sideways (OPTIONS > LANDSCAPE: a view wider than tall), pure (tested in
## tests/landscapeWalkHud.test.ts); green_zone_hud.gd lays it out from this. Upright the HUD keeps its
## own layout (the video's: stats top-left, lives / HUNGER / MENU top-right, radar, SCORE, TIME and
## Level along the bottom).
##
## Sideways the screen is short and its bottom corners are the thumbs' (joystick, buttons), so the
## whole HUD goes along the top, side by side: the stats box and its stars top-left as upright,
## the TIME box with SCORE under it beside them, the Level box with the zone's name under it beside
## the top-right block (lives, HUNGER, MENU, as upright). The radar goes under the stars, or under
## MENU when the buttons are on the left (CONTROLS > HAND: LEFT), clear of the RUN button. On a view
## too narrow for the Level box up there (a 4:3 tablet) it goes to the bottom middle, between the
## thumbs. The middle of the top band stays clear: he walks that way.
##
## (A module with no class: `class_name GreenZoneHudLayout`, its functions static. The interface Box is `Depth.Rect`
## (x, y, w, h), a TS `{ x, y }` an `SvProjection.Vec2`; GreenZoneHudLandscape is the inner class
## `GreenZoneHudLayout.GreenZoneHudLandscape` (its keys in snake_case: `hunger_label`, `menu_icon`, `menu_label`,
## `menu_button`), the menu button's `{ x, y, r }` the inner class `Circle`, bannerTitleBoxes' `{ w, h }` the inner class
## `TextSize`. The `as const` object BANNER_LANDSCAPE is the inner class `BANNER_LANDSCAPE` of constants (as config.gd
## writes the TS config's objects). Renamed (GDScript names): `hungerWidth`, `levelOnTop`, `greenZoneHudLandscape`,
## `landscapeKeepOut`, `bannerTitleBoxes` are `hunger_width`, `level_on_top`, `green_zone_hud_landscape`,
## `landscape_keep_out`, `banner_title_boxes`; the module's private `M`, `STATS_W`, `TIME_W`, `LEVEL_W`, `BOX_H`, `GAP`,
## `MENU_LABEL_W` are `_M`, `_STATS_W`, `_TIME_W`, `_LEVEL_W`, `_BOX_H`, `_GAP`, `_MENU_LABEL_W`.)
class_name GreenZoneHudLayout
extends RefCounted

## The TS `{ x, y, r }` of the menu button: its centre and radius.
class Circle extends RefCounted:
	var x: float
	var y: float
	var r: float

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_r: float = 0.0) -> void:
		x = p_x
		y = p_y
		r = p_r

## The TS `{ w, h }` of a text's size (bannerTitleBoxes' lines).
class TextSize extends RefCounted:
	var w: float
	var h: float

	func _init(p_w: float = 0.0, p_h: float = 0.0) -> void:
		w = p_w
		h = p_h

## Where things go: boxes, and the top-left (or the anchor named) of the texts.
class GreenZoneHudLandscape extends RefCounted:
	var stats: Depth.Rect
	## The first star's top-left; the five go STAR_STEP px apart.
	var stars: SvProjection.Vec2
	## The lives box, beside the dog's face (at `face`).
	var lives: Depth.Rect
	var face: SvProjection.Vec2
	## The HUNGER label's top-right, and the bar.
	var hunger_label: SvProjection.Vec2
	var hunger: Depth.Rect
	## MENU's three lines (top-left) and its label's top-right; the button's centre and radius.
	var menu_icon: SvProjection.Vec2
	var menu_label: SvProjection.Vec2
	var menu_button: Circle
	var time: Depth.Rect
	## SCORE's top-left.
	var score: SvProjection.Vec2
	var level: Depth.Rect
	## The zone's name: its top-right (the text is right-aligned, over the Level box's right side).
	var zone: SvProjection.Vec2
	## The radar's centre.
	var radar: SvProjection.Vec2

## The HUD's margin, as upright.
const _M: float = 3.0
const STAR_STEP: float = 13.0
const _STATS_W: float = 92.0
const _TIME_W: float = 98.0
const _LEVEL_W: float = 70.0
const _BOX_H: float = 15.0
## Room kept for the zone's name ("Green Zone": 10 letters of 8 px).
const ZONE_TEXT_W: float = 80.0
## Room between two things side by side along the top.
const _GAP: float = 8.0
## The top band's lowest line in the middle and on the right (MENU's label; only the radar hangs
## lower, at one side): a line over the walk that must not sit on the HUD starts under it.
const BAND_BOTTOM: float = _M + 39.0 + 10.0 + 8.0
## A panel over the walk held sideways that covers the HUD covers all of it: this far in from the
## view's edges (the HUD keeps M px in), so its edge never cuts the HUD's texts in half.
const COVER_INSET: float = 2.0
## MENU's label (right-aligned, 4 letters of 8 px), wider than its icon over it.
const _MENU_LABEL_W: float = 32.0

## The HUNGER bar's width, as upright.
static func hunger_width(w: float) -> float:
	return JsMath.min(88.0, floorf(w * 0.42))

## Whether the Level box and the zone's name fit along the top between the TIME box and the top-right block.
static func level_on_top(w: float) -> bool:
	var time_right: float = _M + _STATS_W + 6.0 + _TIME_W
	var level_x: float = w - _M - GreenZoneHudLayout.hunger_width(w) - _GAP - _LEVEL_W
	return level_x + _LEVEL_W - 1.0 - ZONE_TEXT_W >= time_right + _GAP

## The HUD's places on a `w` x `h` view held sideways; `left_handed`: the buttons are on the left
## (CONTROLS > HAND), so the radar goes to the right, under MENU. `radar_r` is the radar's radius.
static func green_zone_hud_landscape(w: float, h: float, left_handed: bool, radar_r: float) -> GreenZoneHudLandscape:
	var hunger_w: float = GreenZoneHudLayout.hunger_width(w)
	var face_x: float = w - _M - 17.0
	var my: float = _M + 39.0
	var time: Depth.Rect = Depth.Rect.new(_M + _STATS_W + 6.0, _M, _TIME_W, _BOX_H)
	var level: Depth.Rect = (Depth.Rect.new(w - _M - hunger_w - _GAP - _LEVEL_W, _M, _LEVEL_W, _BOX_H)
		if GreenZoneHudLayout.level_on_top(w)
		else Depth.Rect.new(JsMath.round(w / 2.0 - _LEVEL_W / 2.0), h - _M - _BOX_H, _LEVEL_W, _BOX_H))
	# The zone's name under the Level box along the top; over it at the bottom.
	var zone_y: float = _M + _BOX_H + 3.0 if level.y == _M else level.y - 12.0
	var stars_bottom: float = _M + 37.0 + 11.0
	var menu_bottom: float = my + 10.0 + 8.0
	var p: GreenZoneHudLandscape = GreenZoneHudLandscape.new()
	p.stats = Depth.Rect.new(_M, _M, _STATS_W, 33.0)
	p.stars = SvProjection.Vec2.new(_M + 2.0, _M + 37.0)
	p.lives = Depth.Rect.new(face_x - 28.0, _M + 1.0, 26.0, 13.0)
	p.face = SvProjection.Vec2.new(face_x, _M)
	p.hunger_label = SvProjection.Vec2.new(w - _M, _M + 18.0)
	p.hunger = Depth.Rect.new(w - _M - hunger_w, _M + 28.0, hunger_w, 7.0)
	p.menu_icon = SvProjection.Vec2.new(w - _M - 14.0, my)
	p.menu_label = SvProjection.Vec2.new(w - _M, my + 10.0)
	p.menu_button = Circle.new(w - _M - 16.0, my + 8.0, 16.0)
	p.time = time
	p.score = SvProjection.Vec2.new(time.x + 2.0, time.y + _BOX_H + 3.0)
	p.level = level
	p.zone = SvProjection.Vec2.new(level.x + _LEVEL_W - 1.0, zone_y)
	p.radar = (SvProjection.Vec2.new(w - _M - radar_r - 2.0, menu_bottom + 4.0 + radar_r) if left_handed
		else SvProjection.Vec2.new(_M + radar_r + 2.0, stars_bottom + 5.0 + radar_r))
	return p

## What the popups kept in view (the band's voices, POLLUTION SURGE!, the fetch) keep out of on a
## `w` x `h` view held sideways: the bottom corners, `corner_w` x `corner_h`, the thumbs' (the
## buttons and the resting joystick, either hand); the radar (radius `radar_r`), which hangs under
## the band at one side (`left_handed`: under MENU); MENU's icon and label, the band's lowest line at
## the right; and the Level box with the zone's name over it where they go to the bottom middle (a
## view too narrow for them along the top).
static func landscape_keep_out(w: float, h: float, corner_w: float, corner_h: float, left_handed: bool,
		radar_r: float) -> Array[Depth.Rect]:
	var p: GreenZoneHudLandscape = GreenZoneHudLayout.green_zone_hud_landscape(w, h, left_handed, radar_r)
	var out: Array[Depth.Rect] = [
		Depth.Rect.new(0.0, h - corner_h, corner_w, corner_h),
		Depth.Rect.new(w - corner_w, h - corner_h, corner_w, corner_h),
		Depth.Rect.new(p.radar.x - radar_r - 1.0, p.radar.y - radar_r - 1.0, radar_r * 2.0 + 2.0, radar_r * 2.0 + 2.0),
		Depth.Rect.new(p.menu_label.x - _MENU_LABEL_W, p.menu_icon.y, _MENU_LABEL_W, p.menu_label.y + 8.0 - p.menu_icon.y),
	]
	if not GreenZoneHudLayout.level_on_top(w):
		var left: float = JsMath.min(p.level.x, p.zone.x - ZONE_TEXT_W)
		var right: float = JsMath.max(p.level.x + p.level.w, p.zone.x)
		out.push_back(Depth.Rect.new(left, p.zone.y, right - left, p.level.y + p.level.h - p.zone.y))
	return out

## The attack banner's lines held sideways (centred; y of the centre for the big ones, of the top
## for the small ones): under the top band's middle, above Zampanò (his feet are about 18 px below
## the middle of the view, his head 30 px above them).
class BANNER_LANDSCAPE:
	const LINE1: float = 50.0
	const LINE2: float = 70.0
	const SMALL: float = 34.0
	const HINT: float = 46.0
	const SAVED: float = 56.0

## How far the banner's big lines jitter either way (px, AttackBanner.update: a broken signal).
const BANNER_JITTER: float = 3.0

## The boxes of the banner's big lines (GREEN ZONE over UNDER ATTACK, their text `line1` and
## `line2` px in size, centred) on a `w` wide view held sideways, as wide as their jitter takes
## them: while they show, the kept popups (POLLUTION SURGE!, which comes with them) keep out of
## them too, or the two print over each other (GameScene).
static func banner_title_boxes(w: float, line1: TextSize, line2: TextSize) -> Array[Depth.Rect]:
	var cx: float = JsMath.round(w / 2.0)
	# Origin in the middle (PixelText.set_origin(0.5)), moved BANNER_JITTER px either way.
	var box: Callable = func(t: TextSize, cy: float) -> Depth.Rect:
		return Depth.Rect.new(cx - JsMath.round(t.w / 2.0) - BANNER_JITTER, cy - JsMath.round(t.h / 2.0), t.w + BANNER_JITTER * 2.0, t.h)
	var out: Array[Depth.Rect] = [box.call(line1, BANNER_LANDSCAPE.LINE1), box.call(line2, BANNER_LANDSCAPE.LINE2)]
	return out
