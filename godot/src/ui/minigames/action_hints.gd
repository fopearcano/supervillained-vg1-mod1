## Port of src/ui/minigames/actionHints.ts
## What the action games' boards say, worded for the input in use (MiniGame.touch): where to tap
## for a touch player, the keys otherwise (SPACE for the main press, the arrows as < > or UP). Pure,
## so tests/actionGames.test.ts checks that each line fits the narrowest view it is drawn on.
## The views: ui/minigames/ladders_view.gd, boat_view.gd (the tug's captions are level data, TugOptions).
##
## (A module with no class: `class_name ActionHints`, its functions static. Renamed (GDScript names): `laddersInfo`,
## `laddersClimbZone`, `boatCaption` are `ladders_info`, `ladders_climb_zone`, `boat_caption`. A `${n}` of a number is
## `_num` (JsJson.number_text, with NaN and the infinities by name as JS writes them); a string's `.length` is its
## UTF-16 length, the texts here being ASCII.)
class_name ActionHints
extends RefCounted


## The ladders upright: the count and the hint in two lines of the bar at the bottom, broken
## between the two instructions, never inside one. The count leads the first line where its
## widest (16/16) fits there in `max_chars` (the bar's width in glyphs), else it ends the second:
## one arrangement for the whole climb.
static func ladders_info(touch: bool, rung: float, rungs: float, max_chars: float) -> String:
	var n: String = "%s/%s" % [ActionHints._num(JsMath.min(rungs, rung)), ActionHints._num(rungs)]
	var climb: String = "TAP MIDDLE: CLIMB" if touch else "UP / SPACE: CLIMB"
	var side: String = "SIDES: LADDER" if touch else "< >: LADDER"
	var widest: String = "%s/%s %s" % [ActionHints._num(rungs), ActionHints._num(rungs), climb]
	return "%s %s\n%s" % [n, climb, side] if widest.length() <= max_chars else "%s\n%s %s" % [climb, side, n]


## The ladders sideways: the middle tap zone's name and the count (its sides read '< LADDER' and 'LADDER >' for both).
static func ladders_climb_zone(touch: bool, rung: float, rungs: float) -> String:
	var n: String = "%s/%s" % [ActionHints._num(JsMath.min(rungs, rung)), ActionHints._num(rungs)]
	return "CLIMB %s" % n if touch else "UP: CLIMB %s" % n


## The ladders sideways: the side zones' names (the arrows, for a thumb or the keys).
const LADDER_ZONE_NAMES: Array[String] = ["< LADDER", "LADDER >"]


## The boat's caption: bailing out after a swamp, almost there, or how to row (one short line
## upright, over the sea; sideways the box at the bottom has room for the longer one).
static func boat_caption(touch: bool, sideways: bool, bailing: bool, progress: float) -> String:
	if bailing:
		return "BAILING OUT..."
	if progress > 0.75:
		return "ALMOST ALONGSIDE..."
	if sideways:
		return "TAP SLOWLY: ONE STROKE AT A TIME" if touch else "SPACE, SLOWLY: ONE STROKE AT A TIME"
	return "TAP SLOWLY TO ROW" if touch else "SPACE, SLOWLY, TO ROW"


## The boat's bars, each named over it.
const BOAT_BAR_NAMES: Array[String] = ["DISTANCE", "WATER IN THE BOAT"]


## A JS template's text of a number (`${x}`).
static func _num(x: float) -> String:
	return JsNumber.to_str(x) if is_nan(x) or is_inf(x) else JsJson.number_text(x)
