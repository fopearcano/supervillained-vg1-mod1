## Port of src/content/campaign/chapters/ch7.ts
## Level 7 — Constantinople, June 1203 to May 1204: splendor, entry, conquest. Six phases: the
## approach and reciprocal astonishment; the July 1203 action (the Doge's banner, Pierre's walk);
## the restored city, open to visit; unpaid promises and fire; the coup and the April 1204
## assaults (Aleaume's breach); the sack and the unequal distribution. Clari's wonder and
## complaint meet Niketas Choniates's account of the same streets (docs/STORY.md, chapter 7).
##
## Godot (godot/CLAUDE.md, "Walks and level 1", "Fights, the band, levels 2 and 3", "Mini-games and level 4" and "Word
## games, the bridge, levels 5 and 6"; docs/godot-port/reference/phase13-design-note.md; ch3.gd, ch5.gd and ch6.gd are
## the models): `CH7` is a CampaignTypes.ChapterDef made by `_chapter()`; each sub-level's SubLevelDef is made just
## before its script (`_sub_7_N()`, then `script_7_N()`), so the text stays in the TS's order (the literals check reads
## this file's string literals in order). The places of content/maps/cityPlan.ts's `CITY_SPOTS` are read from the data
## StoryMaps loads (godot/data/plans/city.json, `StoryMaps.CITY_PLAN_DATA`, as `StoryMaps.CITY_PLAN` holds it; JsData
## decodes the `d:` bits; read by its path, as ch3.gd reads the Venice plan, so no static initializer depends on
## another class's): each point a SvProjection.Vec2, each list an Array of them, the data's keys in its order
## (`CITY_SPOTS`, Godot-only: the TS's import). `OATH_STREET`, `LAMP_STREET`, `WOMAN_BESIDE`, `DOGE_BESIDE` (Arrays of
## Vec2), `HOLD_TRIALS`, `PLUNDER_THINGS`, `ASHES_ERRAND` (an ErrandDef Dictionary, errand.gd's header) and
## `ASHES_SACKS` (a SackRaceDef Dictionary, story/walk/sack_race.gd's header) are static vars (objects), in the TS's
## order before CH7; `PALACE_DOOR` a const Dictionary. The TS's `womanAway` is `_woman_away(ctx)`, `dreamHold` the step
## factory `_dream_hold(trial)` (a call step inserting the trial's steps, then itself again, as the TS's), and the
## `PLUNDER_THINGS.map(...)` spread of ASHES_ERRAND `_plunder_north()` (each thing's keys in the spread's order). The
## `let`s the TS's closures share are a Dictionary per script (`sc`, godot/CLAUDE.md, rule 7): 7.2's `banner`, 7.3's
## charge (`started`, `nerve`, `warnT`, `order`, `sinceCall`, `leg`, `legT`, `halted`, `fl`, `envoys`, `spokenT`,
## `tauntT`, `windowT`, `windowLine`, `bothBooks`, `potAt`, `pot`: the TS's names as keys); 7.9's `race`
## is a SackRace made when the script is built and held by the closure that clears it (its walk's hooks are bound
## methods, which hold nothing). 7.3's local helpers (`shout`, `rejoin`, `keepLevel`, ...) and
## 7.6's (`stickHint`, `runCheck`) are lambdas (`keep_level`, ...), `R` (STORY.CHARGE) a local const; `x || 1`
## of a length is `_or1(x)`. A TS arrow that reads the scene it captured inside a step it inserts (`call(() =>
## rejoin(ctx))`) reads the scene the step is run with (the same one): a lambda holding the scene in a step the scene
## holds would be a cycle never freed. The usurper's PIXI tint is the sprite's `self_modulate`. A walk hook takes the
## walk's parameters (`onAction` (ctx, w), `onUpdate` (ctx, w, dt), `pilot` (ctx, w, p), `doneWhen` and `pointer`
## (ctx, w), a fire's `startAfter` (w)), a followLeader's `onReach` (ctx, k) and `onUpdate` (ctx, w, dt), a lullWalk's
## `onGood` (ctx, w, n) and `pilotActs` (p), a band spot's `at`, `thing` and `play` (ctx). The mini-games go through
## `S.mini` with a factory lambda (`new TugGame({...})` is `ActionGames.TugGame.new({...})`, `new BridgeGame()`
## `BridgeGame.new()`).
class_name Ch7
extends RefCounted

const C := Config.C

## cityPlan.ts's CITY_SPOTS (Godot-only, the TS's import: see the header).
static var CITY_SPOTS: Dictionary = Ch7._places(JsData.load(StoryMaps.CITY_PLAN_DATA)["CITY_SPOTS"])


## A table of places from the plan's data: every {x, y} a SvProjection.Vec2, every list an Array of them, every other
## table a Dictionary of them (the data's keys in its order).
static func _places(v: Variant) -> Variant:
	if v is Array:
		var list: Array = []
		for q: Variant in v:
			list.append(Ch7._places(q))
		return list
	var d: Dictionary = v
	if d.size() == 2 and d.has("x") and d.has("y"):
		return SvProjection.Vec2.new(float(d["x"]), float(d["y"]))
	var out: Dictionary = {}
	for k: String in d:
		out[k] = Ch7._places(d[k])
	return out


## `Math.hypot(...) || 1`: a length, or 1 where it is 0 or NaN.
static func _or1(x: float) -> float:
	return x if x != 0.0 and not is_nan(x) else 1.0


## Points from [x, y] pairs (a scene's reserved treats, `treatArcs`).
static func _points(xy: Array) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for q: Array in xy:
		out.append(SvProjection.Vec2.new(float(q[0]), float(q[1])))
	return out


## 7.1: the Treats the scene reserves for the look's walk (`treatArcs`; ADAPTATION): from where he starts, at the quay's west end, one line runs
## along the quay to the great walls, and another picks up well past the roofs and goes in by the last gate to the domes. Nothing lies round the
## roofs: they are the turn in the view, and nothing leads the eye off them.
static var LOOK_ARCS: Array[SvProjection.Vec2] = Ch7._points([
	[86.0, 63.8], [82.5, 63.2], [79.0, 63.6], [75.5, 64.0], [72.0, 63.6], [68.5, 63.0], [65.0, 63.4], [61.5, 63.8], [58.5, 63.6],
	[25.2, 63.2], [22.2, 63.6], [19.2, 63.0], [16.8, 61.6], [16.5, 59.6], [16.0, 57.8], [13.8, 56.8], [12.5, 54.8], [12.5, 52.0], [12.5, 49.6]])

## 7.1: who looks at whom (lookers.gd; ADAPTATION). Our own men, busy along the quay: by the start, by the great walls (heard counting from
## afar), by the gate before the roofs, and past them; and the people of the city, who come out as he sees the roofs: most of them round there,
## Niketas in front (nobody says his name: the card after the walk does), the others along the whole wall, for who goes on or comes back; none
## of them with a face of Pierre's men (6.3), who are ours.
const LOOKERS: Dictionary = {
	"toWork": "SW", "toCity": "NE",
	"men": [
		{"name": "arras", "who": "knight", "at": [87.7, 62.7], "hear": 6.0, "busy": "I HAVE SEEN\nARRAS.", "looks": "I HAVE SEEN\nNOTHING."},
		{"name": "oars", "who": "venetian", "at": [53.4, 62.0], "hear": 12.6, "sight": "THE GREAT WALLS", "busy": "THIRTY-NINE OARS.\nFORTY.",
			"looks": "FORTY TOWERS.\nNO. MORE."},
		{"name": "soup", "who": "cook", "at": [46.6, 62.0], "hear": 6.0, "busy": "SOUP FOR\nNINE HUNDRED.", "looks": "WHO COOKS FOR\nALL OF THAT?"},
		{"name": "far", "who": "pilgrim", "at": [27.8, 62.2], "hear": 6.0, "busy": "IS IT FAR NOW?", "looks": "THAT IS NOT\nJERUSALEM."},
	],
	"turns": "THE CITY OF ROOFS",
	# Where the arrow, which points straight, would lead him into a corner it points along the quay or the street instead: to the great walls,
	# past the mosque; to the domes, past the warehouses to the gate at the end of the quay, and from the city's side round the garden's wall.
	# (The points are only a direction, far enough never to come into view: an arrow with nothing to show goes out.)
	"ways": [
		{"to": "THE GREAT WALLS", "room": [57.6, 59.0, 95.0, 69.0], "at": [36.0, 63.8]},
		{"to": "THE GOLDEN DOMES", "room": [24.6, 59.0, 95.0, 69.0], "at": [6.0, 63.6]},
		{"to": "THE GOLDEN DOMES", "room": [22.0, 44.0, 95.0, 59.0], "at": [13.0, 57.2]},
	],
	"people": [
		["niketas", 38.1, 60.5], ["lady", 39.2, 60.5], ["emir", 36.5, 60.2], ["clerkB", 37.5, 59.9], ["king", 32.0, 60.0],
		["clerkB", 29.6, 62.1], ["lady", 30.4, 61.5], ["emir", 30.8, 62.4], ["cat", 31.5, 61.7],
		["clerkB", 42.7, 62.0], ["lady", 43.7, 61.7], ["king", 44.3, 62.4], ["emir", 42.0, 60.0],
		["lady", 30.0, 54.0], ["emir", 28.5, 55.5], ["king", 36.0, 55.5], ["clerkB", 40.5, 55.5], ["lady", 43.0, 55.0],
		["clerkB", 20.7, 60.5], ["lady", 21.5, 60.5], ["king", 19.0, 60.0], ["emir", 24.0, 60.0],
		["emir", 51.6, 60.5], ["clerkB", 52.4, 60.5], ["lady", 50.0, 60.0], ["king", 62.0, 60.5],
		["lady", 72.0, 60.5], ["clerkB", 77.0, 60.5], ["king", 87.4, 60.5], ["lady", 88.4, 60.5], ["emir", 91.0, 60.5],
	],
}

## 7.2: the treats the scene reserves for the walk that lays the stage (`treatArcs`), all clear of the fight round the banner: down both
## sides of the banner's road, a few steps out of its cover (the bolts fall there), and the way back to the land camp through the tents.
static var RETURN_ARCS: Array[SvProjection.Vec2] = Ch7._points([
	[4.0, 12.6], [4.0, 15.6], [4.0, 18.6], [12.8, 14.2], [12.8, 17.2], [12.8, 20.2],
	[17.0, 11.6], [19.0, 13.4], [19.6, 16.2], [19.4, 19.2], [19.6, 22.0], [18.6, 24.8], [14.6, 25.4], [10.8, 25.6], [7.2, 25.6]])

## 7.2: the bolts from the towers (volleys.gd). `LANDING_BOLTS`: all the way up behind the banner, which stands while they are in the air.
## `ROAD_BOLTS`: on the way back, the banner's cover left behind, over the open ground and the top of the camp, down to its tents.
const LANDING_BOLTS: Dictionary = {"cover": "doge", "halts": true, "every": 2.4, "reach": [[1, 9, 15, 29]],
	"notice": "BOLTS! STAY UNDER THE BANNER OR SHIELD UP!", "knocked": "UP AGAIN. STAY UNDER THE BANNER."}
const ROAD_BOLTS: Dictionary = {"cover": "doge", "halts": false, "every": 1.0, "reach": [[1, 8, 15, 21], [15, 8, 25, 16]],
	"notice": "THE ROAD BURNS. RUN FOR THE TENTS!", "knocked": "UP AGAIN. RUN FOR THE TENTS."}
## 7.2: the fire across the straight road back, from the west wall to the camp's (columns 1 to 14, rows 21 and 22): the way is by the tents.
const ROAD_FIRE: Array[int] = [1, 21, 14, 22]
## The way back: past the camp's wall, down among the tents, out of them below it (the first room he is in says where).
const CAMP_WAYS: Array[Dictionary] = [
	{"room": [1, 0, 15, 21], "at": [16.6, 12.0], "label": "THE TENTS"},
	{"room": [15, 0, 25, 16], "at": [19.4, 17.6], "label": "THE TENTS"},
	{"room": [15, 0, 25, 24], "at": [18.6, 24.8], "label": "THE LOWER ROAD"},
]

## 7.4 and 7.5: the way to Niketas's courtyard (`treatArcs`; ADAPTATION, SV-Bowl prompt 09). The corner is one: the Mese west from the
## Embolos to where the street turns south at the last column of its colonnade (the column at (43, 43)), then down the Sphorakion street
## to the courtyard's door. 7.4 lays it (and the ways to it) in Treats; 7.5 leads the woman toward it in smoke, a Treat line still there
## to read, until the fire closes it (`_street_fires`). The two scenes lay it the same.
static var CORNER_ARCS: Array[SvProjection.Vec2] = Ch7._points([
	[64.5, 42.6], [61.0, 42.0], [57.5, 42.0], [54.0, 42.0], [50.5, 42.4], [47.0, 43.4], [46.5, 45.8], [46.5, 48.0], [45.8, 49.8]])

## 7.4: the ways to that corner from the landing: up the Embolos (the colonnaded street the fire will climb), or along the south street and up
## the Sphorakion; and the three ways the sights lie off it: east along the Mese to the column, north to the Hippodrome's end (Hercules), and
## west along the Mese, then up the palace garden's walk between its columns to the Palace of the Lion's Mouth.
static var VISIT_ARCS: Array[SvProjection.Vec2] = Ch7._points([
	[67.5, 59.4], [67.5, 56.8], [67.5, 54.2], [67.5, 51.6], [67.5, 49.0], [67.5, 46.6], [67.5, 44.4],
	[64.0, 57.2], [60.5, 57.2], [57.0, 57.2], [53.5, 57.2], [50.0, 57.2], [47.6, 56.2], [46.5, 53.8], [46.5, 51.4],
	[43.5, 42.0], [40.2, 40.4], [38.0, 37.9], [36.6, 35.4], [35.2, 33.2], [34.4, 31.2],
	[71.0, 42.0], [74.5, 41.6], [78.0, 41.4], [81.2, 41.2],
	[36.0, 41.4], [32.0, 41.4], [28.5, 42.0], [25.2, 39.6], [22.4, 37.0], [19.6, 34.4], [17.0, 31.8], [15.4, 29.2], [15.0, 26.6],
	[15.0, 23.8], [15.0, 20.8], [15.0, 17.8], [15.0, 14.8], [15.0, 11.8]])

## 7.4: the bread seller (bread_seller.gd; ADAPTATION): on the quiet street north of the Mese, in front of the little church there, up the lane
## that goes on from the Embolos. She is the Greek neighbour who stands in the pilgrims' way in 7.5 (`MOB_AT`): the same face, met here first.
const BREAD: Dictionary = {
	"who": "baker", "at": [71.6, 18.9], "sit": [71.0, 20.5], "lane": [67.5, 41.0], "friend": "watson", "colors": ["#c890e0", "#d8d4c8"],
	"smells": "SMELL THAT, MAN? BREAD. UP THAT LANE.",
	"asks": "SIT, LITTLE ONE. IT IS STILL HOT.",
	"after": "JUST LIKE THAT, MAN? FOR NOTHING?",
	"loaf": {"kind": "marvel", "sprite": "loaf", "label": "BREAD NOBODY PAID FOR", "text": "STILL HOT. SHE DOES NOT ASK WHOSE MAN YOU ARE.",
		"effects": {"marvel": "BREAD NOBODY PAID FOR", "sentiment": 3.0}},
}
## Her stall, beside her (the tile the scene lays over the stage), and the Treats up her lane.
const BREAD_STALL: Array = [72, 18, "M"]
static var LANE_ARCS: Array[SvProjection.Vec2] = Ch7._points([
	[67.5, 38.4], [67.5, 35.8], [67.5, 33.2], [67.5, 30.6], [67.5, 28.0], [67.5, 25.4], [67.9, 22.8]])

## 7.8: what lies in the streets on the way to the two sights (lost_things.gd; ADAPTATION): things that are whole and in the wrong place. They
## were dropped on the way to the ships, so from the landing they lead up the Embolos, across the Mese and on up the bread seller's lane (in the
## gaps of 7.4's line of Treats, `LOST_ARCS`) to her stall (`BREAD_STALL`, laid again), where a loaf lies on the ground and nobody stands. Four places to stop at:
## a full sack where Watson stood in 7.4 (VISITORS NOW, MAN. DO NOT TOUCH.), a table before the house at the foot of the lane, the stall (`known`:
## he had her bread in 7.4, SIT, LITTLE ONE. IT IS STILL HOT.) and, before the Hippodrome's gate, a crusader's cloth cross off somebody's
## shoulder. The table and a bookshelf are tiles the scene lays over the stage: he goes round them. Past the stall nothing more was dropped.
const LOST: Dictionary = {
	"places": [
		{"at": [66.5, 61.9], "things": [["sack", 66.5, 61.9]], "line": "FULL. WATSON SAID:\nDO NOT TOUCH."},
		{"at": [64.5, 37.5], "things": [], "line": "NOT BROKEN. JUST OUTSIDE."},
		{"at": [71.3, 19.8], "things": [["loaf", 71.4, 19.6]], "line": "DROPPED BREAD IS MINE. USUALLY.",
			"known": ["BREAD NOBODY PAID FOR", "COLD. SHE WOULD NOT LIKE THAT."]},
		{"at": [45.6, 36.4], "things": [["clothCross", 45.6, 36.4]], "line": "ONE OF OURS.\nBADLY SEWN."},
	],
	"dropped": [["sack", 66.0, 64.6], ["rope", 66.4, 59.6], ["biscuitSack", 66.4, 53.4], ["sack", 66.4, 46.6], ["waterskin", 66.1, 26.5]],
	"tiles": [[64, 37, "L"], [66, 33, "K"]],
}
## 7.8: 7.4's Treats up the Embolos and up her lane, and one more across the Mese between them.
static var LOST_ARCS: Array[SvProjection.Vec2] = Ch7.VISIT_ARCS.slice(0, 7) + Ch7._points([[67.5, 41.4]]) + Ch7.LANE_ARCS

## 7.5: where the pilgrims and the neighbour who stands in their way are, in the Embolos, up from where the fire starts (marker 6), and how
## near he must come for the pilgrims' cry (tiles).
static var MOB_AT: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(66.9, 46.4), SvProjection.Vec2.new(68.1, 47.4), SvProjection.Vec2.new(67.4, 49.0)]
const MOB_HEARS: float = 5.6
## 7.5: the woman's colour (the speakers' own).
const WOMAN_COLOR: String = "#d8a8f0"

## 7.4, 7.5: Niketas's door, the courtyard's threshold: drawn on both visits, at the same marker.
const COURTYARD_DOOR: Dictionary = {"style": "courtyard", "orientation": "NW"}

## 7.3 (level data, seconds): the line across the canal yields (the emperor and his riders turn back) once Zampano has held the halt
## this long beside Pierre; the walk ends with it, `STORY.CHARGE.HALT`, and the scene holds `YIELD_HOLD` more on what the player has seen.
const YIELD_AT: float = 1.0
const YIELD_HOLD: float = 1.0

## 7.3: the line Pierre rides ([row, column] knots, `Charge.line_x`; ADAPTATION): straight up to where he holds (marker 4), then to the left
## of one water and to the right of the next, to the hillock by the canal.
const RIDE_LINE: Array = [[50.5, 10.5], [40.0, 6.5], [25.5, 15.5], [15.5, 10.5]]
## What he calls on the way there, and at which row: each on a bend.
const RIDE_CALLS: Array = [[41.0, "gallop", "AT FULL SPEED!"], [31.0, "walk", "AT A WALK!"], [22.5, "gallop", "AT FULL SPEED!"]]
## Who rides where in the line: [tiles across from Pierre, on his right; tiles behind]. Zampano has the right end to himself (`CHARGE.PLACE`),
## nearest the eye, so that nobody hides him or his place: Flanders on Saint-Pol's far side, his two knights behind the two of them.
const RIDE_PLACES: Dictionary = {"stpol": [-1.4, 0.0], "flanders": [-2.8, 0.0], "f1": [-2.4, 1.7], "f2": [-3.8, 1.7]}
## The two waters, [row, first column, last column], and what stood where the line rides now (two bushes, a rock), gone: the tiles the scene
## lays over the stage.
const RIDE_WATER: Array = [
	[36, 13, 17], [37, 12, 18], [38, 11, 19], [39, 11, 19], [40, 11, 19], [41, 11, 19], [42, 12, 19], [43, 12, 18], [44, 13, 17], [45, 14, 16],
	[21, 3, 6], [22, 2, 7], [23, 2, 7], [24, 2, 8], [25, 2, 9], [26, 2, 8], [27, 2, 8], [28, 3, 7], [29, 3, 6], [30, 4, 5],
]
const RIDE_CLEARED: Array = [[4, 33], [2, 38], [5, 44]]


## StageOptions' `tiles` for 7.3.
static func _ride_tiles() -> Array:
	var out: Array = []
	for r: Array in Ch7.RIDE_WATER:
		for i: int in range(r[1], r[2] + 1):
			out.append([i, r[0], "~"])
	for t: Array in Ch7.RIDE_CLEARED:
		out.append([t[0], t[1], "-"])
	return out


## The city's places that come back changed (7.4 → 7.9).
const COLUMN: String = "5"
const HERCULES: String = "1"
## Niketas's gate: in the courtyard's low wall, onto the Sphorakion street (the street at +i).
const DOORWAY: String = "9"
## 7.8: how far round the oath's stand the street is bare ground (tiles; the Treats of the look are cleared at the page turn).
const OATH_BARE: float = 16.0
## 7.8: the oath in the Sphorakion street outside Niketas's gate; 7.9: the lamp there the morning
## after (scripts/city/plan.py: everyone within 5 of the player's gx - gy, so the narrowest view
## shows them all; test_city_plan.gd checks where they stand and the straight lines they walk,
## test_oath.gd that Jack, the girl, Zampano and Niketas are seen).
static var OATH_STREET: Dictionary = Ch7.CITY_SPOTS["oath"]
static var LAMP_STREET: Dictionary = Ch7.CITY_SPOTS["lamp"]

const CALL_WINDOW: float = 16.0


## 7.5: how far the woman he leads is from him (tiles).
static func _woman_away(ctx: StoryScene) -> float:
	var w: Actor = ctx.actor("woman")
	return JsMath.hypot(w.gx - ctx.player.gx, w.gy - ctx.player.gy)


## 7.5: the streets the fire closes on the way home (ADAPTATION; level data, tiles). From the Mese two short ways lead to the
## courtyard's door: the Sphorakion street he learned in 7.4 ("corner": its mouth at x 45-48) and the middle street ("middle":
## x 54-57, with the cross street off it, y 49-51). Each burns as he comes to it, before he is in it, and the Embolos, by the mosque, from
## the start: home is the long way round, by the next street west (x 31-34), the south street under the walls (y 56-58) and up
## the Sphorakion, which the fire never closes. The learned street burns out into the Mese (its north half, y 33-40, stays open),
## where no house hides the flames.
const FIRE_START: Array = [[65, 52], [66, 52], [68, 52], [69, 52], [64, 49], [64, 50], [64, 51]]
## Where the fire may spread by itself: the Embolos and east of it, never the Mese or the way home.
const FIRE_WITHIN: Array = [64, 44, 78, 55]
const STREET_FIRE: Dictionary = {
	"corner": [[45, 41], [46, 41], [47, 41], [48, 41], [45, 42], [46, 42], [47, 42], [48, 42], [45, 43], [46, 43], [47, 43], [48, 43],
		[45, 44], [46, 44], [47, 44], [48, 44]],
	"middle": [[54, 49], [55, 49], [56, 49], [57, 49], [54, 50], [55, 50], [56, 50], [57, 50], [53, 49], [53, 50], [53, 51]],
}
## He comes to the learned street this near its mouth (tiles), to the middle one this far down it.
const CORNER_AT: Array = [47.0, 42.0]
const CORNER_NEAR: float = 7.0
const MIDDLE_DOWN: float = 45.6
## On the way round, fire to steer past, on one side of the street and then on the other: the street west, the south street
## twice, the Sphorakion.
const ROUND_FIRE: Array = [[31, 52], [32, 52], [37, 57], [37, 58], [42, 56], [42, 57], [47, 54], [48, 54]]
## Seconds of her words before the pointer.
const POINT_AFTER: float = 3.0
## The pointer shows the way round, a turn at a time, once both have burned or he has gone west past the first: [x, y, its name, he has passed it].
static var ROUND_WAY: Array = [
	[32.8, 45.5, "THE NEXT STREET", func(x: float, y: float) -> bool: return x < 49.0 and y >= 45.0],
	[33.4, 57.0, "UNDER THE WALLS", func(x: float, y: float) -> bool: return y >= 55.5],
	[46.0, 56.6, "HER STREET, FROM BELOW", func(x: float, y: float) -> bool: return x >= 45.0 and x < 49.0 and y < 56.5],
]


## 7.5: the next turn of the way round for the pointer, or null: only once there is no other way to try.
static func _way_round(ctx: StoryScene, w: WalkStep.WalkState) -> Variant:
	if w.data.has("corner") and (w.data.has("middle") or ctx.player.gx < 44.0):
		w.data["round"] = true
	# Not while her words are up: the two would cross.
	if not w.data.has("round") or w.time - float(w.data.get("burnedAt", -POINT_AFTER)) < POINT_AFTER:
		return null
	var k: int = int(w.data.get("turn", 0))
	while k < ROUND_WAY.size() and bool((ROUND_WAY[k][3] as Callable).call(ctx.player.gx, ctx.player.gy)):
		k += 1
	w.data["turn"] = k
	return {"at": SvProjection.Vec2.new(float(ROUND_WAY[k][0]), float(ROUND_WAY[k][1])), "label": str(ROUND_WAY[k][2])} if k < ROUND_WAY.size() else null


## 7.5: the tiles that catch fire this step (the walk's `fire.lights`): at the start the Embolos, then each short street as he
## comes to it from the Mese.
static func _street_fires(ctx: StoryScene, w: WalkStep.WalkState) -> Array:
	var p: Zampano = ctx.player
	var woman: Actor = ctx.actor("woman")
	var out: Array = []
	if not w.data.has("embolos"):
		w.data["embolos"] = true
		# She goes round flames, along his way.
		woman.behavior["avoid"] = w.burning
		out.append_array(Ch7.FIRE_START)
	var street: String = ""
	if p.gx >= 54.0 and p.gx < 58.0 and p.gy >= Ch7.MIDDLE_DOWN and p.gy < 48.0:
		street = "middle"
	elif p.gy < 45.0 and JsMath.hypot(p.gx - float(CORNER_AT[0]), p.gy - float(CORNER_AT[1])) < Ch7.CORNER_NEAR:
		street = "corner"
	if street == "" or w.data.has(street):
		return out
	var first: bool = not (w.data.has("corner") or w.data.has("middle"))
	w.data[street] = true
	w.data["burnedAt"] = w.time
	out.append_array(Ch7.STREET_FIRE[street])
	if first:
		out.append_array(Ch7.ROUND_FIRE)
		w.objective = "THE STREET IS BURNING. FIND ANOTHER WAY."
		ctx.hud.set_objective(w.objective)
	# A notice, over the smoke: a word over her head is under it.
	ctx.notice("NOT THAT WAY! IT IS BURNING!" if first else "THIS ONE TOO! ROUND BY THE WALLS!", Ch7.WOMAN_COLOR)
	ctx.shake(1.0)
	ctx.game.audio.play("boom")
	return out


## 7.5: where she comes out of the smoke beside him at the gate (the street side, '9' looks west).
static var WOMAN_BESIDE: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(1.1, 0), SvProjection.Vec2.new(1, -0.8),
	SvProjection.Vec2.new(1, 0.8), SvProjection.Vec2.new(0.2, -1.1), SvProjection.Vec2.new(0.2, 1.1)]
## 7.5: where the Doge stands to speak, from wherever the last chest left Zampanò: up the screen a
## little to his left (where he has always stood), else up a little to his right, to his left, to
## his right, below him, further up (inSightNear: where he fits and the city gate or a house does
## not hide him).
static var DOGE_BESIDE: Array[SvProjection.Vec2] = [
	SvProjection.Vec2.new(-1.2, -0.8),
	SvProjection.Vec2.new(-0.8, -1.2),
	SvProjection.Vec2.new(-1, 1),
	SvProjection.Vec2.new(1, -1),
	SvProjection.Vec2.new(0.9, 0.9),
	SvProjection.Vec2.new(-1.6, -1.6),
]
## 7.6: the throne room's door at the foot of the carpet ('S'), crossed in and out with the envoys.
const PALACE_DOOR: Dictionary = {"style": "palace", "orientation": "NE"}

## The shadows the dream sends at him while it holds him (the end of 7.9), one set per trial.
static var HOLD_TRIALS: Array = [
	{"foes": [{"name": "h1", "who": "jack"}, {"name": "h2", "who": "knight"}, {"name": "h3", "who": "knight"}], "lines": ["GO ON, WAKE UP THEN!", "HE STAYED!", "NOT WORTH IT!"]},
	{"foes": [{"name": "h1", "who": "bagnaskizEmperor"}, {"name": "h2", "who": "varangian"}, {"name": "h3", "who": "varangian"}], "lines": ["THE LITTLE ONE STANDS!", "ENOUGH!", "LET HIM GO HOME!"]},
	{"foes": [{"name": "h1", "who": "watson"}, {"name": "h2", "who": "jack"}, {"name": "h3", "who": "knight"}], "lines": ["OOPS, MAN!", "ALL RIGHT! ALL RIGHT!", "MAD DOG!"]},
]


## The end of the dream (7.9): he cannot wake below STORY.SUPERVILLAINED.EXIT. Short of it, the
## dream holds him: shadows of the band and the emperor come at him (a fight, non-lethal), and each
## one he stands up to gives TRIAL_GAIN Supervillained, until he has enough to leave (ADAPTATION).
static func _dream_hold(trial: int = 0) -> Step:
	return S.call_fn(func(ctx: StoryScene) -> void:
		if CampaignRules.can_leave_dream(ctx.state):
			return
		var t: Dictionary = Ch7.HOLD_TRIALS[trial % Ch7.HOLD_TRIALS.size()]
		var p: Zampano = ctx.player
		var ring: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(2.6, -0.8), SvProjection.Vec2.new(-2.4, 1.4), SvProjection.Vec2.new(0.6, 2.8)]
		var foes: Array = t["foes"]
		var foe_names: Array = []
		for foe: Dictionary in foes:
			foe_names.append(foe["name"])
		ctx.insert([
			S.sound("glitch"),
			S.card(
				"THE DREAM HOLDS HIM" if trial == 0 else "NOT YET",
				"SUPERVILLAINED %s. %s SHORT OF %s. STAND." % [
					JsJson.number_text(float((ctx.state["meters"] as Dictionary)["supervillained"])),
					JsJson.number_text(CampaignRules.dream_shortfall(ctx.state)), JsJson.number_text(Config.STORY.SUPERVILLAINED.EXIT)],
				{"color": "#b070ff", "seconds": 3, "dim": 0.85, "flash": trial == 0},
			),
			S.call_fn(func(c: StoryScene) -> void:
				for k: int in foes.size():
					var f: Dictionary = foes[k]
					c.add_actor(f["name"], f["who"], Helpers.walkable_near(c, SvProjection.Vec2.new(p.gx + ring[k].x, p.gy + ring[k].y)), {"kind": "idle", "face": "player"})),
			S.walk({
				"objective": "FACE THEM. DO NOT RUN",
				"fight": {"foes": foe_names, "hp": 2, "speed": 1.2, "routLines": t["lines"]},
			}),
			S.call_fn(func(c: StoryScene) -> void:
				for f: Dictionary in foes:
					c.remove_actor(f["name"])
				c.apply({"supervillained": Config.STORY.SUPERVILLAINED.TRIAL_GAIN})),
			Ch7._dream_hold(trial + 1),
		] as Array[Step]))


## 7.9: the crowned Bagnaskiz's presence (TAUNT), said once over him the first time his feet come well inside the view while
## no toll of his is under way, and then his toll's ready clock held to TAUNT_GAP at least: the full demand comes only with a real
## toll, never on top of the taunt. A toll that starts first (or a routed Bagnaskiz) means no taunt at all (`taunted`).
static func _crowned_taunt(ctx: StoryScene, w: WalkStep.WalkState) -> void:
	if w.data.get("taunted", false):
		return
	for a: Actor in ctx.actors.values():
		if a.foe == null or a.foe.toll == null:
			continue
		var k: Toll.TollState = a.foe.toll
		if a.foe.routed or k.phase != "ready":
			w.data["taunted"] = true
			return
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
		var v: Depth.Rect = ctx.world.camera.view_rect()
		if s.x < v.x + Ch7.TAUNT_SIDE or s.x > v.x + v.w - Ch7.TAUNT_SIDE or s.y < v.y + Ch7.TAUNT_TOP or s.y > v.y + v.h - Ch7.TAUNT_SIDE:
			return
		w.data["taunted"] = true
		ctx.say_over(a, Ch7.TAUNT, C.violet)
		k.t = JsMath.max(k.t, Ch7.TAUNT_GAP)
		return


## 7.9: where the declared lamp lies on the pile (from the pile's marker, clear of the four things already on it).
static var DECLARED_LAMP: SvProjection.Vec2 = SvProjection.Vec2.new(0.8, -0.1)


## The four small treasures in 7.9's ashes (ADAPTATION; where they are today: docs/STORY.md 7.9):
## the enamel of the Archangel Michael, a silver paten (the Halberstadt diskos), a reliquary of
## the True Cross (the Limburg staurotheke) and a bolt of samite.
static var PLUNDER_THINGS: Array = [
	{"sprite": "enamel", "detail": "enamelDetail", "label": "AN ENAMEL OF THE ARCHANGEL"},
	{"sprite": "diskos", "detail": "diskosDetail", "label": "A SILVER PATEN"},
	{"sprite": "staurotheke", "detail": "staurothekeDetail", "label": "A RELIQUARY OF THE CROSS"},
	{"sprite": "samite", "detail": "samiteDetail", "label": "A BOLT OF SAMITE"},
]


## `PLUNDER_THINGS.map((t, k) => ({ ...t, count: [2, 2, 2, 1][k]!, area: { x: 1, y: 1, w: 50, h: 23 } }))`: the
## treasures north of the avenue.
static func _plunder_north() -> Array:
	var out: Array = []
	for k: int in Ch7.PLUNDER_THINGS.size():
		out.append((Ch7.PLUNDER_THINGS[k] as Dictionary).merged({"count": [2, 2, 2, 1][k], "area": {"x": 1, "y": 1, "w": 50, "h": 23}}, true))
	return out


## 7.9: Treats on the ways he goes out empty-mouthed (from the two posts and the pile east along the avenues to the
## runners' crossings; a sack in his mouth, he cannot eat one): a share of the burned quarter's own (the walk's `treatArcs`).
static var ASH_ARCS: Array[SvProjection.Vec2] = Ch7._points([
	[25.0, 9.5], [27.0, 9.5], [29.0, 9.5], [31.0, 9.5], [33.0, 9.5],
	[24.5, 27.5], [26.0, 26.0], [28.0, 26.0], [30.0, 26.0], [32.0, 26.0],
	[19.5, 41.0], [21.5, 41.0], [23.5, 41.0], [25.5, 41.0], [27.5, 41.0],
])
## 7.9: the crowned Bagnaskiz's presence, once, over him as he first comes on the view, before any toll of his has started
## (a toll already under way speaks for itself: the full demand, Errand.TOLL_LINES "go", is a live toll's alone).
const TAUNT: String = "EVEN NOW, SIGNOR VILLANO."
## ... and his first toll waits at least this long after it (s), so that the demand never lands on top of it (level data;
## the toll's own ready clock, COMBAT.TOLL).
const TAUNT_GAP: float = 2.5
## How far inside the view his feet must be (px) for the line over his head to be read: the sides, the top (his head and the
## popup above it).
const TAUNT_SIDE: float = 18.0
const TAUNT_TOP: float = 64.0
## 7.9: the woman of Niketas's household in her burned courtyard (where 7.4 met her), watching the lamp in the street.
static var WOMAN_IN_COURTYARD: SvProjection.Vec2 = SvProjection.Vec2.new(41.1, 49.4)


## 7.9's errand: what the looters left in the burned quarter, Jack among them, and Bagnaskiz
## under a different crown taking his toll (ADAPTATION). Exported for tests/errand.test.ts.
static var ASHES_ERRAND: Dictionary = {
	"objective": "GATHER TREASURE IN THE ASHES.",
	"counter": "FOR THE PILE",
	"seed": 79,
	"kit": "horseshoe",
	# The city's treasures north of the avenue (the plunder of 1204: Constantinople_1204_Objects.zip,
	# each seen close up when picked up), lamps between the avenue and the abbey's street, a few of
	# both round the south square. Fewer than before the sacks (7.9's race, ASHES_SACKS): the runners
	# are the other half of it. Split by kind, in the same areas and numbers, they lie where the
	# relics lay (errandPickups draws the places one by one from the seed).
	"things": Ch7._plunder_north() + [
		# Three of them by the crowned Bagnaskiz's spot (21.5, 34.5): his toll has stores to take.
		{"sprite": "lamp", "label": "A CHURCH LAMP", "count": 3, "area": {"x": 1, "y": 24, "w": 50, "h": 18}, "at": [SvProjection.Vec2.new(24.5, 31.5), SvProjection.Vec2.new(18.5, 35.5), SvProjection.Vec2.new(25.5, 37.5)]},
		(Ch7.PLUNDER_THINGS[3] as Dictionary).merged({"count": 1, "area": {"x": 22, "y": 42, "w": 28, "h": 9}}, true),
		(Ch7.PLUNDER_THINGS[1] as Dictionary).merged({"count": 1, "area": {"x": 22, "y": 42, "w": 28, "h": 9}}, true),
		{"sprite": "lamp", "label": "A CHURCH LAMP", "count": 1, "area": {"x": 22, "y": 42, "w": 28, "h": 9}},
	],
	"need": 12,
	"foes": [
		{"who": "jack", "at": SvProjection.Vec2.new(29.5, 31.5), "cutOff": true},
		{"who": "pilgrim", "at": SvProjection.Vec2.new(30.5, 13.5)},
		{"who": "pilgrim", "at": SvProjection.Vec2.new(14.5, 15.5)},
		{"who": "venetian", "at": SvProjection.Vec2.new(45.5, 20.5)},
		{"who": "crowdA", "at": SvProjection.Vec2.new(4.5, 30.5)},
		{"who": "bagnaskizEmperor", "at": SvProjection.Vec2.new(21.5, 34.5), "toll": true},
		{"who": "knight", "at": SvProjection.Vec2.new(40.5, 45.5)},
	],
	# Looters, not soldiers: one sword blow or two good barks, and they give up away from their spot.
	"fight": {
		"hp": 1,
		"speed": 1.3,
		"radius": 4.5,
		"leash": 7,
		"health": 7,
		"routLines": ["I WAS BRINGING IT IN!", "IT WAS LYING THERE!", "ALL RIGHT! ALL RIGHT!", "NOBODY SAW ME!", "KEEP YOUR OATH, THEN!"],
		# Crowned, the toll's lines change where the crown shows.
		"tollLines": Errand.TOLL_LINES.merged({"stopped": "A DIFFERENT CROWN, THEN.", "foiled": "EVERYONE WILL PAY, LATER."}, true),
	},
}

## 7.9, the sacks in the burned quarter (story/walk/sack_race.gd): looters run for the ships along
## the streets, door to quay (the vertical streets at x 8 and 22, the avenues at y 8-9, 24-27 and
## 40-41, the quay from x 44); the posts where a sack is declared are the pile, before the
## abbey, and two of the marshal's men on the middle street. ADAPTATION.
static var ASHES_SACKS: Dictionary = {
	"paths": [
		[SvProjection.Vec2.new(8.5, 2.5), SvProjection.Vec2.new(8.5, 8.5), SvProjection.Vec2.new(44.5, 8.5)],
		[SvProjection.Vec2.new(22.5, 1.5), SvProjection.Vec2.new(22.5, 9.5), SvProjection.Vec2.new(44.5, 9.5)],
		[SvProjection.Vec2.new(22.5, 16.5), SvProjection.Vec2.new(22.5, 25.5), SvProjection.Vec2.new(44.5, 25.5)],
		[SvProjection.Vec2.new(8.5, 33.5), SvProjection.Vec2.new(8.5, 40.5), SvProjection.Vec2.new(44.5, 40.5)],
		[SvProjection.Vec2.new(8.5, 16.5), SvProjection.Vec2.new(8.5, 26.5), SvProjection.Vec2.new(44.5, 26.5)],
		[SvProjection.Vec2.new(22.5, 48.5), SvProjection.Vec2.new(22.5, 41.5), SvProjection.Vec2.new(44.5, 41.5)],
		[SvProjection.Vec2.new(1.5, 24.5), SvProjection.Vec2.new(44.5, 24.5)],
		[SvProjection.Vec2.new(1.5, 41.5), SvProjection.Vec2.new(44.5, 41.5)],
	],
	"runners": ["pilgrim", "crowdA", "knight", "venetian"],
	"lines": ["IT WAS LYING IN THE STREET!", "I WAS TAKING IT TO THE PILE! THE OTHER PILE!", "NOBODY MADE ME SWEAR!", "TAKE IT, THEN! THERE IS MORE!"],
	# Watson runs one, as he dragged the bowl (1.3) and the bucket (4.2).
	"special": {"run": 3.0, "who": "watson", "line": "OOPS, MAN."},
	"posts": [
		{"at": "0", "label": "THE PILE"},
		{"at": SvProjection.Vec2.new(22.5, 11.5), "label": "A POST", "who": "knight"},
		{"at": SvProjection.Vec2.new(22.5, 29.5), "label": "A POST", "who": "knight"},
	],
}


static var CH7: CampaignTypes.ChapterDef = Ch7._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 7
	ch.title = Titles.CHAPTER_TITLES[6]
	ch.intro = "CONSTANTINOPLE, JUNE 1203."
	ch.cast = "SBRIMBRULON AS PIERRE D'AMIENS; CONFUSIONE AS ALEAUME; BAGNASKIZ AS THE MARSHAL, AND HIS FACE ON ALEXIOS III AND ALEXIOS V; THE YOUNG ALEXIOS IV; NIKETAS CHONIATES AS HIMSELF; WATSON; JACK; SANTINA AT A WINDOW"
	ch.theme = "constantinople"
	ch.music = "level7"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.EMPEROR_AT_THE_TREATS, Raiders.JACK_AT_THE_TREATS, Raiders.WATSON_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "NO HARM, SAYS CLARI. ASK NIKETAS IN HIS OWN DOORWAY.",
	}
	ch.sub_levels = [Ch7._sub_7_1(), Ch7._sub_7_2(), Ch7._sub_7_3(), Ch7._sub_7_4(), Ch7._sub_7_5(), Ch7._sub_7_6(),
		Ch7._sub_7_7(), Ch7._sub_7_8(), Ch7._sub_7_9()]
	return ch


static func _sub_7_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.1",
		"Looking both ways",
		"LOOK AT THE WALLS, ROOFS AND DOMES.",
		"CLARI 40-41 (DEREMILITARI): THE PEOPLE WATCH FROM THE WALLS AND THE ROOFTOPS, AND THE CREWS LOOK ON THE CITY WITH WONDER; TEN GALLEYS SHOW THE YOUNG MAN AND THE CITY WILL NOT KNOW HIM. VILLEHARDOUIN PP. 35-36: THE SAME SHOWING. NIKETAS CHONIATES APPEARS AS HIMSELF; HIS LINES ARE ORIGINAL. THE WALK ALONG THE QUAY, THE FOUR MEN ON IT AND THEIR WORDS ARE ADAPTATION.",
		Ch7.script_7_1)


static func script_7_1() -> Array[Step]:
	var lookers: Lookers = Lookers.new(Ch7.LOOKERS)
	# Whichever sight he visits first, the city looks back when he reaches the roofs.
	var sights: Array = [
		{"at": Ch7.CITY_SPOTS["walls71"], "kind": "marvel", "label": "THE GREAT WALLS", "text": "TOWER AFTER TOWER, AS FAR AS THE SEA", "effects": {"marvel": "THE GREAT WALLS", "sentiment": 3.0}},
		{"at": Ch7.CITY_SPOTS["roofs71"], "kind": "marvel", "label": "THE CITY OF ROOFS", "text": "EVERY ROOF IS FULL OF PEOPLE STARING BACK", "effects": {"marvel": "THE CITY OF ROOFS", "sentiment": 3.0}},
		{"at": "4", "kind": "marvel", "label": "THE GOLDEN DOMES", "text": "THEY SHINE EVEN WHEN THE SUN DOES NOT", "effects": {"marvel": "THE GOLDEN DOMES", "sentiment": 3.0}},
	]
	var look: Dictionary = {
		"objective": "LOOK AT WALLS, ROOFS AND DOMES.",
		"action": "LOOK",
		"treatArcs": Ch7.LOOK_ARCS,
		"treatClear": {"at": lookers.spots(), "radius": Config.STORY.LOOKERS.CLEAR},
		"pickups": sights,
		# His wonder is catching: the man beside him looks up too.
		"onAction": func(ctx: StoryScene, _w: WalkStep.WalkState) -> void:
			ctx.say("OOOH.", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), C.yellow)
			lookers.look(ctx),
		"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void: lookers.update(ctx, w, dt),
		"pointer": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return lookers.pointer(ctx, sights),
		"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, p: Autopilot) -> Variant: return lookers.pilot(ctx, p, sights),
		"onPickup": func(ctx: StoryScene, d: Dictionary, _w: WalkStep.WalkState) -> void: lookers.sight(ctx, d["label"]),
		# Let the man beside him finish his answer even when he sees the walls last.
		"doneWhen": func(ctx: StoryScene, _w: WalkStep.WalkState) -> bool: return not lookers.answering(ctx),
	}
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			# On the Golden Horn's quay, outside the sea wall (the camp's side of the water), at its west end.
			ctx.set_stage("city", {"at": Ch7.CITY_SPOTS["start71"]})
			ctx.bleach = -0.6
			lookers.stand(ctx)),
		S.walk(look),
		S.card("NIKETAS CHONIATES", "THE CITY'S HISTORIAN", {"color": "#c8a0ff", "seconds": 2.4}),
		S.say("niketas", "FROM OUR ROOFS THEY LOOK LIKE A FAIR THAT HAS LOST ITS WAY."),
		S.say("niketas", "WHO ARE THEY BRINGING US?"),
		S.mini(func() -> MiniGame: return ActionGames.TugGame.new({"objective": "ROW THE YOUNG ALEXIOS ALONG THE WALLS", "label": {"touch": "ROW! (TAP)", "keys": "ROW! (SPACE)"}, "lost": "THE SHOUTS SEND THE BOAT BACK", "friend": "prince"}), {"lost": {"sentiment": 3.0}}),
		S.say("niketas", "WHO IS THAT BOY? WE ROMANS HAVE AN EMPEROR."),
		S.say("zampano", "THERE WAS A PRINCE, AND NOBODY HAD EVER SEEN HIM.", {"remembered": true}),
	]


## 7.2: what the pointer shows on the way back (null: the camp, the walk's goal).
static func _camp_way(p: Entity) -> Variant:
	for q: Dictionary in Ch7.CAMP_WAYS:
		if Volleys.within([q["room"]], p.gx, p.gy):
			return {"at": SvProjection.Vec2.new(float(q["at"][0]), float(q["at"][1])), "label": q["label"]}
	return null


## 7.2: the road's tiles that burn (the walk's `fire.lights`), once.
static func _road_fire(w: WalkStep.WalkState) -> Array:
	var out: Array = []
	if w.data.has("road"):
		return out
	w.data["road"] = true
	for j: int in range(Ch7.ROAD_FIRE[1], Ch7.ROAD_FIRE[3] + 1):
		for i: int in range(Ch7.ROAD_FIRE[0], Ch7.ROAD_FIRE[2] + 1):
			out.append([i, j])
	return out


static func _sub_7_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.2",
		"The Doge's banner",
		"FOLLOW THE DOGE'S BANNER ASHORE.",
		"VILLEHARDOUIN PP. 41-45: THE ASSAULT OF 17 JULY; THE DOGE LANDS WITH THE STANDARD OF SAINT MARK ('MORE THAN FORTY PEOPLE TOLD HIM': HE DID NOT SEE IT HIMSELF); THE VENETIANS TAKE TOWERS; ALEXIOS III COMES OUT. CLARI 44 AND 46: HIS ESTIMATE OF THE EMPEROR'S HORSEMEN (A CLAIM); THE VENETIANS FIRE PART OF THE CITY 'AS LARGE AS THE CITY OF ARRAS'. THE BOLTS FROM THE TOWERS, THE STAND BY THE BANNER AGAINST THE AXE-MEN, THE FIRE ACROSS THE ROAD AND THE WAY BACK BY THE TENTS ARE ADAPTATION.",
		Ch7.script_7_2)


static func script_7_2() -> Array[Step]:
	var sc: Dictionary = {"banner": null}
	var landing: Volleys = Volleys.new(Ch7.LANDING_BOLTS)
	var road: Volleys = Volleys.new(Ch7.ROAD_BOLTS)
	# The landing ends at the parapet. Give him room to dodge the axes, but he cannot defend it from the camp.
	const HOLD: String = "HOLD BY THE BANNER. SHIELD UP."
	const DEFENCE_RADIUS: float = 6.0
	var away: Callable = func(ctx: StoryScene) -> bool: return Helpers.dist_to(ctx, ctx.marker("1")) > DEFENCE_RADIUS
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("field", {"at": "S"})
			ctx.add_actor("doge", "doge", SvProjection.Vec2.new(ctx.marker("S").x - 0.6, ctx.marker("S").y - 1), {"kind": "idle", "face": "N"})
			sc["banner"] = Helpers.place_object(ctx, "banner", SvProjection.Vec2.new(ctx.marker("S").x - 0.3, ctx.marker("S").y - 1.1))),
		S.card("17 JULY 1203", "THE SEA WALLS", {"color": C.orange, "seconds": 1.8}),
		S.say("doge", "I AM OLD AND BLIND. GIVE ME THE BANNER OF SAINT MARK. PUT ME ASHORE."),
		Helpers.follow_leader({
			"objective": "FOLLOW THE DOGE'S BANNER ASHORE.",
			"leader": "doge",
			"waits": "THE DOGE WAITS",
			"path": ["3", SvProjection.Vec2.new(8.5, 12.5), "1"],
			"speed": 1.9,
			"treatArcs": Ch7.RETURN_ARCS,
			"onReach": func(ctx: StoryScene, k: int) -> void:
				if k != 1:
					return
				var marks: Array[String] = ["8", "9", "7"]
				for n: int in marks.size():
					ctx.add_actor("v%d" % n, "varangian", marks[n], {"kind": "idle", "face": "S"})
				ctx.notice("AXE-MEN ON THE PARAPET", C.red),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				landing.update(ctx, w, dt)
				var d: Actor = ctx.actor("doge")
				if sc["banner"] != null:
					(sc["banner"] as PropEntity).set_grid_position(d.gx + 0.3, d.gy - 0.1),
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			landing.end(ctx)
			# (They appeared at the parapet during the landing; a skipped landing still has them.)
			var marks: Array[String] = ["8", "9", "7"]
			for n: int in marks.size():
				var a: Actor = ctx.actors.get("v%d" % n)
				if a == null:
					a = ctx.add_actor("v%d" % n, "varangian", marks[n], {"kind": "idle", "face": "S"})
				a.set_behavior({"kind": "idle", "face": "player"})),
		S.card("HOLD THE BANNER", "STAND BY IT. SHIELD UP UNTIL THE TOWERS ARE OURS.", {"color": C.red, "seconds": 2.6}),
		S.walk({
			"objective": HOLD,
			"survive": 18,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				if away.call(ctx):
					w.time = maxf(0.0, w.time - dt)
					if w.objective == "":
						w.objective = "BACK TO THE BANNER. HOLD PAUSED."
						ctx.hud.set_objective(w.objective)
				elif w.objective != "":
					w.objective = ""
					ctx.hud.set_objective(HOLD),
			"pointer": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant:
				return {"at": ctx.marker("1"), "ring": true, "label": "THE BANNER"} if away.call(ctx) else null,
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				return {"target": ctx.marker("1")} if away.call(ctx) else null,
			"fight": {
				"foes": ["v0", "v1", "v2"],
				"rout": 0,
				"hp": 3,
				"speed": 1.2,
				"radius": 6,
				"leash": 9,
				"parry": true,
				"routLines": ["BACK TO THE WALL!", "TO THE EMPEROR!", "THE TOWERS ARE LOST!"],
				"knockedText": "UP AGAIN. THE RING UNDER AN AXE-MAN FILLS: SHIELD UP.",
			},
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			for n: String in ["v0", "v1", "v2"]:
				ctx.actor(n).set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(ctx.actor(n).gx, 3.5), "speed": 1.6})),
		S.say("marshal", "I DID NOT SEE THE BANNER ON THE TOWER MYSELF. MORE THAN FORTY PEOPLE TOLD ME."),
		# The Doge's order is a notice on the way, not a line to wait for: the word is carried, the objective says where.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.notice("TELL THE LAND CAMP. WATCH THE GATE.", C.yellow)),
		S.carry("WORD FOR THE CAMP"),
		# The straight road burns and the towers still shoot over it: a run across to the tents, and down through them.
		S.walk({
			"objective": "CARRY WORD TO THE LANDWARD CAMP.",
			"goal": {"reach": "2", "label": "LANDWARD CAMP", "landmark": {"style": "camp", "orientation": "NE"}},
			"fire": {"still": true, "from": SvProjection.Vec2.new(Ch7.ROAD_FIRE[0] + 0.5, Ch7.ROAD_FIRE[1] + 0.5),
				"startAfter": func(_w: WalkStep.WalkState) -> bool: return true,
				"lights": func(_ctx: StoryScene, w: WalkStep.WalkState) -> Array: return Ch7._road_fire(w)},
			"pointer": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return Ch7._camp_way(ctx.player),
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, pl: Autopilot) -> Variant: return road.pilot(ctx, pl),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void: road.update(ctx, w, dt),
		}),
		S.call_fn(func(ctx: StoryScene) -> void: road.end(ctx)),
		S.drop_carried(),
		S.card("THE LAND CAMP", "ALEXIOS III HAS RIDDEN OUT.", {"color": C.red, "seconds": 2.4}),
		S.say("zampano", "THERE WAS A BANNER, AND A BLIND MAN WAS CARRYING IT.", {"remembered": true}),
	]


static func _sub_7_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.3",
		"Stay beside Pierre",
		"STAY LEVEL WITH PIERRE. RIDE AT HIS CALL.",
		"CLARI 47-48 (DEREMILITARI): TWO COMMANDERS TO EACH BATTALION, AND WHAT THEY COMMANDED WAS DONE; 'NOR WAS THERE A HORSE THAT WAS NOT COVERED WITH EMBLAZONED TRAPPINGS'; SERJEANTS OF FOOT 'AT THE TAILS OF THE HORSES'; THE BATTALIONS 'SO WELL RANGED AND CLOSE PRESSED THAT THERE WAS NONE SO RASH AS TO DARE RIDE BEFORE ANOTHER'; FLANDERS, WHO HAD THE VANGUARD, RIDES FIRST, THEN TURNS BACK TO THE PALISADES OF THE CAMP AND SENDS MESSENGERS; SAINT-POL AND PETER WILL NOT 'TURN BACK ONE STEP'; 'RIDE YE FORWARD IN GOD'S NAME, AT FULL SPEED!' (BARBERO READS THE SAME ORDER 'AT A WALK': A KEPT DISAGREEMENT, AND THE DREAM RIDES BOTH); THE LADIES AT THE WINDOWS (47); FLANDERS, SHAMED BY HIS OWN KNIGHTS, PRICKS HIS HORSE AND OVERTAKES THEM; THE GREAT CANAL BETWEEN THEM AND THE EMPEROR, WHO GOES BACK INTO CONSTANTINOPLE (48). CLARI 45: GROOMS AND COOKS WITH 'COPPER POTS AND WITH PESTLES'. VILLEHARDOUIN PP. 43-44: ALEXIOS III COMES OUT, THEN RETURNS TO THE CITY. ZAMPANO IN THE SADDLE, THE PULL OF THE HERD, PIERRE'S CALLS AS A RIDE, THE TWO WATERS THE LINE BENDS ROUND, JACK AS AN ENVOY, THE EMPEROR'S WORDS, THE WINDOW AND SANTINA'S FACE ARE ADAPTATION. THE COOK'S POT SET DOWN AFTER THE RIDE (THE ONE-DOG BAND) IS ADAPTATION.",
		Ch7.script_7_3)


static func script_7_3() -> Array[Step]:
	const R := Config.STORY.CHARGE
	# The charge's state: rebuilt with the script, so RESTART SCENE starts it again.
	var sc: Dictionary = {
		"started": false,
		"nerve": 1.0,
		"level": true,
		"warnT": 0.0,
		# A ChargeCall.
		"order": "walk",
		"sinceCall": 0.0,
		# 'out' | 'hold' | 'walk' | 'gallop' | 'halt'.
		"leg": "out",
		"legT": 0.0,
		# How many of RIDE_CALLS he has called.
		"calls": 0,
		"halted": 0.0,
		# 'out' | 'back' | 'home' | 'spur' | 'level'.
		"fl": "out",
		# 'waiting' | 'coming' | 'spoken' | 'gone'.
		"envoys": "waiting",
		"spokenT": 0.0,
		"tauntT": 0.0,
		"windowT": 1.5,
		"windowLine": -1,
		"bothBooks": false,
		# The line across the canal has turned back (`yield_line`): once, whether he held the halt or the scene was skipped.
		"yielded": false,
	}
	const WINDOW_LINES: Array[String] = ["(...THE WIND TAKES HER WORDS...)", "(...SOMETHING ABOUT A RED BALL...)", "(...THE WIND TAKES HER WORDS...)", "(...NOTHING MEANS ANYTHING...)"]
	const CALL_LABEL: Dictionary = {"walk": "AT A WALK", "hold": "HOLD", "gallop": "AT FULL SPEED", "halt": "HALT"}
	# The One-Dog Band after the ride: the cook's campaign pot (set down by `cook1`) and the
	# walk on to the canal bank, clear of wherever the ride halted.
	var POT_GOAL: SvProjection.Vec2 = SvProjection.Vec2.new(11.5, 12.5)
	sc["potAt"] = SvProjection.Vec2.new(0, 0)
	sc["pot"] = null
	var klang: Dictionary = BandSteps.band_spot({
		"id": "campaign-pot",
		"at": func(_ctx: StoryScene) -> SvProjection.Vec2: return sc["potAt"],
		"hint": "A POT WITH A DENT IN IT",
		"thing": func(_ctx: StoryScene) -> BandThing: return sc["pot"],
		"play": func(ctx: StoryScene) -> void:
			ctx.player.start_action("sniff", 0.6)
			if sc["pot"] != null:
				(sc["pot"] as BandThing).strike()
			BandSteps.play_instrument(ctx, "campaign-pot")
			ctx.say("KLANG.", sc["potAt"], "#b8b8c8"),
	})
	var BATTALION: Array[String] = ["flanders", "f1", "f2"]
	var ENVOYS: Array[String] = ["e1", "e2"]
	# The place `dx` across from Pierre, on his right, and `back` behind him, the way the line runs where he is.
	var beside: Callable = func(ctx: StoryScene, dx: float, back: float) -> SvProjection.Vec2:
		var sb: Actor = ctx.actor("sbrim")
		return Charge.beside(SvProjection.Vec2.new(sb.gx, sb.gy), Charge.line_way(Ch7.RIDE_LINE, sb.gy), dx, back)
	# Zampano's own.
	var my_place: Callable = func(ctx: StoryScene) -> SvProjection.Vec2: return beside.call(ctx, R.PLACE, 0.0)
	# Pierre rides on along his line, as far as row `to_y`.
	var ride_on: Callable = func(ctx: StoryScene, to_y: float, speed: float) -> void:
		var sb: Actor = ctx.actor("sbrim")
		var y: float = JsMath.max(to_y, sb.gy - R.LEAD)
		sb.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(Charge.line_x(Ch7.RIDE_LINE, y), y), "speed": speed, "run": speed > R.WALK})
	var shout: Callable = func(ctx: StoryScene, next: String, line: String) -> void:
		sc["order"] = next
		sc["sinceCall"] = 0.0
		var sb: Actor = ctx.actor("sbrim")
		ctx.say(line, SvProjection.Vec2.new(sb.gx, sb.gy), C.yellow)
		ctx.game.audio.play("bark", {"volume": 0.5, "rate": 0.8})
	# Beside Pierre, his horse level with Pierre's (the broken line's way back).
	var rejoin: Callable = func(ctx: StoryScene) -> void:
		var place: SvProjection.Vec2 = my_place.call(ctx)
		ctx.player.set_grid_position(place.x, place.y)
		ctx.world.snap_camera()
		sc["nerve"] = 1.0
		sc["sinceCall"] = 0.0
		sc["halted"] = 0.0
		ctx.metrics["restarts"] = float(ctx.metrics["restarts"]) + 1
	# The line across the canal yields without a blow (the rehearsal of 8.3, SV-Bowl prompt 08): the emperor, his axe-men and his
	# riders turn their backs and ride off, the first thing that moves once Zampano holds the halt (`YIELD_AT`).
	var yield_line: Callable = func(ctx: StoryScene) -> void:
		if sc["yielded"]:
			return
		sc["yielded"] = true
		ctx.actor("emperor").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(ctx.marker("9").x, ctx.marker("9").y - 2), "speed": 2.2})
		ctx.actor("v1").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(ctx.marker("8").x, ctx.marker("8").y - 2), "speed": 2})
		ctx.actor("v2").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(ctx.marker("7").x, ctx.marker("7").y - 2), "speed": 2})
		for n: String in ["g1", "g2", "g3"]:
			var a: Actor = ctx.actor(n)
			a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(a.gx, a.gy - 3), "speed": 2.4})
	# Keeps a rider in his place in the line: the further from it, the faster (the outside of a bend is longer).
	var keep_level: Callable = func(ctx: StoryScene, actor_name: String, speed: float) -> void:
		var a: Actor = ctx.actor(actor_name)
		var to: SvProjection.Vec2 = beside.call(ctx, Ch7.RIDE_PLACES[actor_name][0], Ch7.RIDE_PLACES[actor_name][1])
		var d: float = JsMath.hypot(to.x - a.gx, to.y - a.gy)
		if d < 0.15:
			a.set_behavior({"kind": "idle", "face": "NE"})
		else:
			a.set_behavior({"kind": "goto", "to": to, "speed": JsMath.min(R.SPUR, speed + d * 3), "run": speed > R.WALK})
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("plain", {"tiles": Ch7._ride_tiles()})
			var s0: SvProjection.Vec2 = ctx.marker("S")
			var x: float = Charge.line_x(Ch7.RIDE_LINE, s0.y)
			ctx.player.mount("zampano")
			# The emperor's side, beyond the great canal: Bagnaskiz in the saddle, his riders, the axe-men.
			ctx.add_actor("emperor", "bagnaskizEmperor", "9", {"kind": "idle", "face": "SW"})
			ctx.actor("emperor").mount("greek")
			var riders: Array = [
				["g1", SvProjection.Vec2.new(7.5, 7.5)],
				["g2", SvProjection.Vec2.new(15.5, 7.5)],
				["g3", SvProjection.Vec2.new(11.5, 8.5)],
			]
			for g: Array in riders:
				# His riders: the Varangian guard in the saddle (the city's own face, the bread
				# seller of the cast's `greek`, stays in the streets: 7.9).
				ctx.add_actor(g[0], "varangian", g[1], {"kind": "idle", "face": "SW"})
				ctx.actor(g[0]).mount("greek")
			ctx.add_actor("v1", "varangian", "8", {"kind": "idle", "face": "S"})
			ctx.add_actor("v2", "varangian", "7", {"kind": "idle", "face": "S"})
			ctx.add_actor("window", "santina", "0", {"kind": "idle", "face": "SW"})
			# Our line: Pierre, Saint-Pol at his other side; Flanders's battalion ahead of them, with
			# the vanguard; his envoys at the camp; the cooks on foot behind.
			ctx.add_actor("sbrim", "sbrimbrulonKnight", SvProjection.Vec2.new(x, s0.y), {"kind": "idle", "face": "NE"})
			ctx.actor("sbrim").mount("pierre")
			ctx.add_actor("stpol", "knight", SvProjection.Vec2.new(x - 1.4, s0.y), {"kind": "idle", "face": "NE"})
			ctx.actor("stpol").mount("stpol")
			ctx.add_actor("flanders", "knight", SvProjection.Vec2.new(x + 1, s0.y - 4), {"kind": "idle", "face": "NE"})
			ctx.add_actor("f1", "knight", SvProjection.Vec2.new(x, s0.y - 5), {"kind": "idle", "face": "NE"})
			ctx.add_actor("f2", "knight", SvProjection.Vec2.new(x + 2, s0.y - 5), {"kind": "idle", "face": "NE"})
			var camp: SvProjection.Vec2 = ctx.marker("2")
			ctx.add_actor("e1", "knight", SvProjection.Vec2.new(camp.x - 1, camp.y), {"kind": "idle", "face": "NE"})
			# The second envoy has Jack's face: the bully as the herd (ADAPTATION).
			ctx.add_actor("e2", "jackKnight", SvProjection.Vec2.new(camp.x + 1, camp.y), {"kind": "idle", "face": "NE"})
			for n: String in BATTALION + ENVOYS:
				ctx.actor(n).mount("flanders")
			ctx.add_actor("cook1", "cook", SvProjection.Vec2.new(x - 0.6, s0.y + 2.2), {"kind": "idle", "face": "NE"})
			ctx.add_actor("cook2", "cook", SvProjection.Vec2.new(x - 2.6, s0.y + 0.9), {"kind": "idle", "face": "NE"})),
		S.card("BAGNASKIZ", "ALEXIOS III, THE PRINCE'S UNCLE", {"color": "#c070f0", "seconds": 2.2}),
		S.say("emperor", "I RIDE OUT. ALL OF YOU. AT THEM."),
		S.say("sbrimbrulon", "STAY AT MY SHOULDER. RIDE WHEN I RIDE. STOP WHEN I STOP."),
		S.walk({
			"objective": "RIDE LEVEL WITH PIERRE, AT HIS CALL.",
			"speed": R.MOUNT,
			# On horseback: no treats on the plain, none he could eat (story/walk/forage.gd).
			"forage": false,
			# His place in the line, a ring as wide as he may be ahead or behind, blue while he is level.
			"pointer": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant:
				return {"at": my_place.call(ctx), "label": "YOUR PLACE", "reach": R.BAND, "open": sc["level"]},
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				var place: SvProjection.Vec2 = my_place.call(ctx)
				var far: bool = JsMath.hypot(place.x - ctx.player.gx, place.y - ctx.player.gy) > R.BAND / 2
				return {"target": place, "hold": true, "run": sc["order"] == "gallop" or far},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var p: Zampano = ctx.player
				var sb: Actor = ctx.actor("sbrim")
				var x: float = Charge.line_x(Ch7.RIDE_LINE, sb.gy)
				var camp: SvProjection.Vec2 = ctx.marker("2")
				if not sc["started"]:
					sc["started"] = true
					# The vanguard, called in the crowd's chatter over Flanders (PLAY: the knight's line was a modal one).
					var fv: Actor = ctx.actor("flanders")
					ctx.say("FLANDERS FIRST!", SvProjection.Vec2.new(fv.gx, fv.gy), "#e8c040")
					var out_y: float = ctx.marker("3").y
					for k: int in BATTALION.size():
						ctx.actor(BATTALION[k]).set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(Charge.line_x(Ch7.RIDE_LINE, out_y) + k - 0.5, out_y), "speed": R.FLANDERS, "run": true})
					ctx.actor("cook1").set_behavior({"kind": "follow", "target": sb, "distance": 4.2, "speed": 2.4, "side": -1.0})
					ctx.actor("cook2").set_behavior({"kind": "follow", "target": sb, "distance": 4.8, "speed": 2.4, "side": -2.6})
				sc["sinceCall"] += dt
				sc["legT"] += dt

				# The Count of Flanders: out with the vanguard, back to the camp, then round again.
				var fa: Actor = ctx.actor("flanders")
				if sc["fl"] == "out" and fa.arrived:
					sc["fl"] = "back"
					ctx.say("LORD, NOT SO FAR FROM THE HOST! BACK TO THE CAMP!", SvProjection.Vec2.new(fa.gx, fa.gy), "#e8c040")
					for k: int in BATTALION.size():
						ctx.actor(BATTALION[k]).set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(x - 3.4 - k * 0.8, sb.gy - 0.5), "speed": R.FLANDERS, "run": true})
					ctx.notice("FLANDERS TURNS BACK. HIS HORSES STREAM PAST.", C.orange)
					sc["leg"] = "hold"
					sc["legT"] = 0.0
					ctx.actor("sbrim").set_behavior({"kind": "idle", "face": "NE"})
					shout.call(ctx, "hold", "HOLD! WE DO NOT TURN BACK!")
				elif sc["fl"] == "back":
					for k: int in BATTALION.size():
						var a: Actor = ctx.actor(BATTALION[k])
						if a.arrived and a.behavior["kind"] == "goto" and (a.behavior["to"] as SvProjection.Vec2).y < camp.y - 1:
							a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(camp.x + k - 1, camp.y), "speed": R.FLANDERS, "run": true})
					var home: bool = true
					for n: String in BATTALION:
						if not (ctx.actor(n).arrived and absf(ctx.actor(n).gy - camp.y) < 0.6):
							home = false
							break
					if home:
						sc["fl"] = "home"

				# His envoys ride up while they hold (on Zampano's side, clear of him), ask them to turn back, and are answered.
				if sc["fl"] == "home" and sc["envoys"] == "waiting":
					sc["envoys"] = "coming"
					for k: int in ENVOYS.size():
						ctx.actor(ENVOYS[k]).set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(sb.gx + 6.4 - k * 2, sb.gy + 0.2 + k * 0.8), "speed": R.FLANDERS, "run": true})
				elif sc["envoys"] == "coming" and ctx.actor("e1").arrived:
					sc["envoys"] = "spoken"
					sc["spokenT"] = 0.0
					var e: Actor = ctx.actor("e1")
					ctx.say("TURN BACK, FOR GOD'S SAKE! DO NOT SHAME HIM!", SvProjection.Vec2.new(e.gx, e.gy), "#e8c040")
					ctx.say("WE WILL NOT TURN BACK ONE STEP.", SvProjection.Vec2.new(sb.gx, sb.gy), C.yellow)
				elif sc["envoys"] == "spoken":
					# Jack has his say once the envoy's line is gone (they stand side by side).
					var was: float = sc["spokenT"]
					sc["spokenT"] += dt
					if was < 1.2 and sc["spokenT"] >= 1.2:
						var j: Actor = ctx.actor("e2")
						ctx.say("EVERYONE'S GOING BACK, LITTLE KNIGHT. LAST ONE HOME IS PIERRE'S LAPDOG!", SvProjection.Vec2.new(j.gx, j.gy), "#ff8a3a")
						sc["tauntT"] = R.TAUNT_TIME
					if sc["spokenT"] > 2.6:
						sc["envoys"] = "gone"
						for k: int in ENVOYS.size():
							ctx.actor(ENVOYS[k]).set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(camp.x + k * 2 - 1, camp.y), "speed": R.FLANDERS, "run": true})

				# Pierre's legs: out to where he holds; then on at a walk, round the waters at the pace he calls on each bend, and the halt on the
				# hillock.
				if sc["leg"] == "hold" and sc["envoys"] == "gone" and sc["legT"] >= R.HOLD:
					sc["leg"] = "walk"
					sc["legT"] = 0.0
					shout.call(ctx, "walk", "RIDE ON, IN GOD'S NAME! AT A WALK!")
					ctx.notice("THE LINE BENDS ROUND THE WATER. KEEP YOUR PLACE.", C.cyan)
					# (The window says nothing over the notices, nor over the halt.)
					sc["windowT"] = 5.4
					ctx.notice("THE COOKS COME TOO, WITH POTS AND PESTLES.", C.yellow, 1.2)
				elif (sc["leg"] == "walk" or sc["leg"] == "gallop") and sc["calls"] < Ch7.RIDE_CALLS.size() and sb.gy <= Ch7.RIDE_CALLS[sc["calls"]][0]:
					var next: Array = Ch7.RIDE_CALLS[sc["calls"]]
					sc["calls"] += 1
					sc["leg"] = next[1]
					sc["legT"] = 0.0
					shout.call(ctx, next[1], next[2])
					if not sc["bothBooks"]:
						sc["bothBooks"] = true
						sc["windowT"] = 4.0
						ctx.say("LORD GOD, KEEP THEM TODAY, AND ALL THEIR COMPANY!", camp, "#f0d8a0")
						ctx.notice("ONE BOOK SAYS AT A WALK. ANOTHER, AT FULL SPEED. THE DREAM RIDES BOTH.", "#c8a0ff", 0.6)
				var last: Array = Ch7.RIDE_LINE.back()
				if sc["leg"] == "out":
					ride_on.call(ctx, ctx.marker("4").y, R.WALK)
				elif sc["leg"] == "walk":
					ride_on.call(ctx, last[0], R.WALK)
				elif sc["leg"] == "gallop":
					var left: float = JsMath.hypot(last[1] - sb.gx, last[0] - sb.gy)
					if left < 0.15:
						sc["leg"] = "halt"
						sc["legT"] = 0.0
						sb.set_behavior({"kind": "idle", "face": "NE"})
						shout.call(ctx, "halt", "HALT! HERE, ON THE HILLOCK.")
						sc["windowT"] = R.HALT + 1
						ctx.notice("THE GREAT CANAL LIES BETWEEN THEM.", C.cyan, 0.8)
						ctx.say("TURN BACK, SIGNOR VILLANO. YOUR COUNT DID.", ctx.marker("9"), "#c070f0")
					else:
						ride_on.call(ctx, last[0], R.GALLOP * Charge.draw_rein(left, R.DRAW, R.FLOOR))

				# Saint-Pol keeps his place; Flanders, shamed by his own knights, comes round.
				var sb_speed: float = Charge.call_speed(sc["order"], R.WALK, R.GALLOP)
				keep_level.call(ctx, "stpol", sb_speed)
				if sc["leg"] == "walk" and sc["fl"] == "home" and sc["legT"] > 3:
					sc["fl"] = "spur"
					ctx.notice("FLANDERS SPURS AFTER THEM.", C.cyan)
				if sc["fl"] == "spur" or sc["fl"] == "level":
					for n: String in BATTALION:
						keep_level.call(ctx, n, R.SPUR if sc["fl"] == "spur" else sb_speed)
					var his: SvProjection.Vec2 = beside.call(ctx, Ch7.RIDE_PLACES["flanders"][0], 0.0)
					if sc["fl"] == "spur" and JsMath.hypot(fa.gx - his.x, fa.gy - his.y) < 1:
						sc["fl"] = "level"
						ctx.notice("FLANDERS RIDES BESIDE THEM.", C.cyan)

				# His horse wants to go with the herd while Flanders's battalion streams back, and
				# still a little while they hold.
				sc["tauntT"] = JsMath.max(0, sc["tauntT"] - dt)
				var pull: float = (R.HERD * R.TAUNT_PULL if sc["tauntT"] > 0
					else (R.HERD if sc["fl"] == "back" else (R.HERD * 0.5 if sc["leg"] == "hold" else 0.0)))
				if pull > 0:
					var v: SvProjection.Vec2 = Charge.herd_pull(SvProjection.Vec2.new(p.gx, p.gy), camp, pull, w.time)
					p.push_x += v.x
					p.push_y += v.y

				# The line: level with Pierre, at his shoulder, the way it runs there; his nerve.
				var c: Charge.LineCheck = Charge.line_check(SvProjection.Vec2.new(p.gx, p.gy), my_place.call(ctx), Charge.line_way(Ch7.RIDE_LINE, sb.gy), R.BAND, R.PLACE_SIDE)
				sc["level"] = c.level
				sc["nerve"] = Charge.nerve_step(sc["nerve"], c.level, sc["sinceCall"], R.REACT, R.GAIN, R.LOSE, dt)
				sc["warnT"] -= dt
				var off: Variant = null if sc["sinceCall"] < R.REACT else Charge.out_of_step(c, R.BAND)
				if off != null and sc["warnT"] <= 0:
					sc["warnT"] = 2.4
					ctx.notice(
						"NONE RIDES BEFORE ANOTHER: REIN IN" if off == "ahead" else ("BACK INTO THE LINE, AT HIS SHOULDER" if off == "aside" else ("HE WANTS TO GO WITH THE HERD: HOLD HIM" if sc["leg"] == "hold" else "YOU DROP BACK: SPUR ON")),
						C.orange)
				ctx.hud.set_mode(StoryHud.Mode.new("NERVE - %s" % CALL_LABEL[sc["order"]], sc["nerve"], 0xff7a1f))

				# The window, high on the walls, while they ride up the plain.
				sc["windowT"] -= dt
				if sc["windowT"] <= 0 and (sc["leg"] == "walk" or sc["leg"] == "gallop" or sc["leg"] == "halt"):
					sc["windowT"] = R.WINDOW
					# Every other gust leaves a scrap: what he did with her ball (1.4) is still with him.
					sc["windowLine"] = (int(sc["windowLine"]) + 1) % WINDOW_LINES.size()
					ctx.say(WINDOW_LINES[sc["windowLine"]], ctx.marker("0"), "#c8a0ff")

				if sc["nerve"] <= 0:
					ctx.metrics["nerveBroken"] = float(ctx.metrics["nerveBroken"]) + 1
					ctx.interrupt([S.card("OUT OF THE LINE", "BACK BESIDE PIERRE: RIDE AT HIS CALL", {"color": C.red, "seconds": 2}), S.call_fn(func(scene: StoryScene) -> void: rejoin.call(scene))] as Array[Step])
					return
				if sc["leg"] == "halt":
					sc["halted"] = sc["halted"] + dt if c.level else 0.0
					if sc["halted"] >= Ch7.YIELD_AT:
						yield_line.call(ctx)
					if sc["halted"] >= R.HALT:
						w.complete = true,
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			yield_line.call(ctx)
			ctx.apply({"supervillained": 15.0, "value": "Physical courage", "flags": {"vanguard": true}})),
		# The line moved first; he is given the time to see it go before anyone speaks of it.
		S.wait(Ch7.YIELD_HOLD),
		S.card("THE EMPEROR TURNS BACK", "NOBODY STRIKES A BLOW.", {"color": C.cyan, "seconds": 2.4}),
		S.say("sbrimbrulon", "WE WENT ON. AT A WALK, AND THEN NOT AT A WALK."),
		S.say("zampano", "THE LADIES ON THE WALLS THOUGHT WE LOOKED LIKE ANGELS. ESPECIALLY ONE OF US."),
		S.say("sbrimbrulon", "WHO TOLD YOU THAT?"),
		S.say("zampano", "I COULD TELL."),
		# The One-Dog Band: the cooks stop behind the line, and one sets down his pot, dented
		# where the pestle goes (ADAPTATION; never needed: the canal bank ends the walk).
		S.call_fn(func(ctx: StoryScene) -> void:
			var cook: Actor = ctx.actor("cook1")
			for n: String in ["cook1", "cook2"]:
				ctx.actor(n).set_behavior({"kind": "idle", "face": "player"})
			# Set down in front of the cook, on Zampano's side, where it can be seen.
			var dx: float = ctx.player.gx - cook.gx
			var dy: float = ctx.player.gy - cook.gy
			var l: float = Ch7._or1(JsMath.hypot(dx, dy))
			var step: float = JsMath.min(1.1, l / 2)
			sc["potAt"] = Helpers.walkable_near(ctx, SvProjection.Vec2.new(cook.gx + (dx / l) * step, cook.gy + (dy / l) * step))
			sc["pot"] = BandSteps.place_thing(ctx, "pot", sc["potAt"])),
		BandSteps.band_walk(klang, {
			"objective": "LOOK AT THE POT OR RIDE TO THE CANAL.",
			"goal": {"reach": POT_GOAL, "label": "THE GREAT CANAL"},
			"speed": R.MOUNT,
			"forage": false,
		}),
		S.say("zampano", "THERE WAS A WINDOW, AND THE WIND TOOK WHAT SHE SAID.", {"remembered": true}),
	]


static func _sub_7_4() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.4",
		"A city to visit",
		"EXPLORE THE CITY WITH WATSON. LOOK AROUND.",
		"VILLEHARDOUIN PP. 45-48: ALEXIOS III FLEES; ISAAC IS ENTHRONED; THE YOUNG ALEXIUS IS CROWNED (1 AUGUST 1203). CLARI 80 NAMES THE PALACE OF THE LION'S MOUTH; CLARI 92: PILLARS ON WHICH THINGS TO COME WERE 'PORTRAYED AND WRITTEN', READABLE ONLY AFTERWARDS (THE STARTING POINT OF THE COLUMN). CHONIATES (DESTROYED MONUMENTS, PARA. 3): THE GREAT HERCULES. NIKETAS'S COURTYARD, THE LAMP, THE BREAD SELLER AND THE VISIT ARE ADAPTATION.",
		Ch7.script_7_4)


static func script_7_4() -> Array[Step]:
	var bread: BreadSeller = BreadSeller.new(Ch7.BREAD)
	return [
		S.stage("city", [
			# Beside him at the Perama landing, outside the gate to the Embolos.
			{"name": "watson", "who": "watson", "at": Ch7.CITY_SPOTS["watson"], "face": "S"},
			# In his gateway, looking out at the street.
			{"name": "niketas", "who": "niketas", "at": Ch7.DOORWAY, "face": "SE"},
			# His household, in the courtyard behind him: the woman 7.5 will lead home through the smoke (ADAPTATION, SV-Bowl prompt 09).
			{"name": "woman", "who": "householdWoman", "at": Ch7.WOMAN_IN_COURTYARD, "face": "E"},
			{"name": "baker", "who": "greek", "at": BreadSeller._vec(Ch7.BREAD["at"]), "face": "S"},
		], {"at": "S", "tiles": [Ch7.BREAD_STALL]}),
		# The door is the same threshold as 7.5's goal, drawn on this first visit too.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.ensure_exit_landmark(Ch7.COURTYARD_DOOR, ctx.marker(Ch7.DOORWAY))),
		S.card("ALEXIOS III FLEES", "ISAAC II IS RESTORED. HIS SON IS CROWNED ALEXIOS IV.", {"color": C.yellow, "seconds": 2.4}),
		# Round the city's corners by his trail (a big city: STORY.TRAIL).
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("watson").set_behavior({"kind": "follow", "target": ctx.player, "distance": 1.4, "speed": 3, "side": -0.8, "trail": true})),
		# Treats lead to the courtyard corner that the woman will have to turn in the smoke in 7.5.
		S.walk({
			"objective": "EXPLORE THE CITY. LOOK AROUND.",
			"action": "LOOK",
			"treatArcs": Ch7.CORNER_ARCS + Ch7.VISIT_ARCS + Ch7.LANE_ARCS,
			"pickups": [
				{"at": "8", "kind": "marvel", "label": "THE PALACE OF THE LION'S MOUTH", "text": "MORE ROOMS THAN THE CAMP HAS TENTS", "effects": {"marvel": "THE PALACE OF THE LION'S MOUTH", "sentiment": 3.0}},
				{"at": Ch7.HERCULES, "kind": "marvel", "label": "THE BRONZE HERCULES", "text": "A BRONZE GIANT IN A LION SKIN, TIRED, LEANING ON NOTHING", "effects": {"marvel": "THE BRONZE HERCULES", "sentiment": 3.0}},
				{"at": Ch7.COLUMN, "kind": "marvel", "label": "THE CARVED COLUMN", "text": "SHIPS, LADDERS, LITTLE MEN CLIMBING. NOBODY CAN SAY WHAT IT MEANS", "effects": {"marvel": "THE CARVED COLUMN", "sentiment": 3.0}},
				{"at": Ch7.CITY_SPOTS["courtyard"], "kind": "marvel", "label": "NIKETAS'S COURTYARD", "text": "A LAMP, A FIG TREE, AND A PURPLE CUSHION EXACTLY LIKE THE ONE AT HOME", "effects": {"marvel": "A LAMP IN A COURTYARD", "sentiment": 4.0}},
			],
			"onAction": func(ctx: StoryScene, _w: WalkStep.WalkState) -> void: ctx.say("OOOH.", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), C.yellow),
			# Watson's warning on the first safe steps, called after him (PLAY: it was a modal line before the walk).
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				bread.update(ctx, w, dt)
				if WalkStep._truthy(w.data.get("warned")) or w.time < 0.8:
					return
				w.data["warned"] = true
				var wa: Actor = ctx.actor("watson")
				ctx.say("VISITORS NOW, MAN. DO NOT TOUCH.", SvProjection.Vec2.new(wa.gx, wa.gy), "#d8d4c8"),
			"pointer": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return bread.pointer(ctx),
			"pilot": func(_ctx: StoryScene, _w: WalkStep.WalkState, p: Autopilot) -> Variant: return bread.pilot(p),
		}),
		S.say("niketas", "YOU MAY LOOK. YOUR PRINCE PROMISED THEM OUR MONEY. LOOK WHILE IT IS HERE."),
		S.say("zampano", "I HAVE A CUSHION LIKE THAT."),
		S.say("niketas", "THEN YOU KNOW WHAT IT IS TO COME HOME TO ONE."),
		S.fx({"flags": {"visitedCity": true}}),
		S.say("zampano", "THERE WAS A CITY, AND IT LET ME IN TO LOOK.", {"remembered": true}),
	]


static func _sub_7_5() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.5",
		"Unpaid promises",
		"CARRY THE CHESTS OUT OF THE PALACE.",
		"CLARI LVI AND LIX (MUNRO): A FIRST PAYMENT, THEN NO MORE; THE DOGE REBUKES THE YOUNG EMPEROR FROM HIS GALLEYS. VILLEHARDOUIN PP. 48-53: ALEXIUS CANNOT PAY; A RIOT BETWEEN GREEKS AND LATINS, A FIRE THAT BURNS TWO DAYS, THE LATINS OF THE CITY FLEE TO THE CAMP, 'THUS WAS THERE DIVISION BETWEEN THE GREEKS AND THE FRANKS'. BARBERO'S LECTURE ON THE FOURTH CRUSADE: CRUSADERS SET OUT TO BURN THE MOSQUE, THE GREEKS DEFEND THEIR MUSLIM NEIGHBOURS, THE FIRE BURNS THE FORUM OF CONSTANTINE AND PART OF THE HIPPODROME; NIKETAS LOSES HIS PALACE IN IT. REPLACES THE OLD CLIGES EPISODE. THE CHESTS, THE WOMAN AND WHERE THE FIRE STARTS ON THE STAGE (THE EMBOLOS, UP FROM PERAMA BY THE MOSQUE) ARE ADAPTATION; SO ARE THE STREETS IT CLOSES ON THEIR WAY.",
		Ch7.script_7_5)


static func script_7_5() -> Array[Step]:
	return [
		S.stage("city", [], {"at": "8"}),
		S.carry("A CHEST"),
		S.walk({
			"objective": "CARRY ALEXIOS IV'S FIRST PAYMENT OUT OF THE PALACE.",
			# The Treat line round 7.4's corner, laid by the walk that lays the stage (the escort lies on it).
			"treatArcs": Ch7.CORNER_ARCS,
			# Across the palace: the west garden and out in front of its gate, in either order; then the last, by the harbour (the
			# Doge's galley), set down only when the two are in, so that the empty one always comes last and the Doge by his ship.
			"pickups": [
				{"at": Ch7.CITY_SPOTS["chests"][0], "kind": "coin", "label": "A CHEST", "text": "FULL. HALF OF IT IS ALREADY THE VENETIANS'."},
				{"at": Ch7.CITY_SPOTS["chests"][1], "kind": "coin", "label": "ANOTHER CHEST", "text": "HALF FULL. \"THE REST AFTER THE HARVEST.\""},
			],
			"need": 3.0,
			"onPickup": func(_ctx: StoryScene, _p: Dictionary, w: WalkStep.WalkState) -> void:
				if w.collected == 2.0:
					w.spawn.call({"at": Ch7.CITY_SPOTS["chests"][2], "kind": "coin", "label": "THE LAST CHEST", "text": "EMPTY, WITH AN APOLOGY IN IT."}),
		}),
		S.drop_carried(),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("doge", "doge", Helpers.in_sight_near(ctx, SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), Ch7.DOGE_BESIDE), {"kind": "idle", "face": "player"})),
		S.say("doge", "WE PULLED YOU OUT OF THE MUD, BOY. WE CAN PUT YOU BACK IN IT."),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.remove_actor("doge")),
		S.card("THE MOSQUE", "PILGRIMS TRY TO BURN IT. GREEK NEIGHBOURS DEFEND IT. THE FIRE LASTS TWO DAYS.", {"color": C.red, "seconds": 3}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.player.set_grid_position(ctx.marker("3").x, ctx.marker("3").y)
			ctx.world.snap_camera()
			ctx.fog = Config.STORY.SMOKE
			# Where the fire starts, up the Embolos from the mosque, our pilgrims and the neighbours who stand in their way (ADAPTATION,
			# SV-Bowl prompt 09): who made this street unsafe is on the screen as he crosses it.
			ctx.add_actor("mob1", "pilgrim", Ch7.MOB_AT[0], {"kind": "idle", "face": "S"})
			ctx.add_actor("mob2", "pilgrim", Ch7.MOB_AT[1], {"kind": "idle", "face": "S"})
			ctx.add_actor("defender", "greek", Ch7.MOB_AT[2], {"kind": "idle", "face": "N"})
			# In front of him on his left, in the Mese's roadway between the bread stalls; round the
			# corners by his trail (STORY.TRAIL).
			ctx.add_actor("woman", "householdWoman", SvProjection.Vec2.new(ctx.player.gx - 0.4, ctx.player.gy + 0.8), {"kind": "follow", "target": ctx.player, "distance": 1, "speed": 3, "side": 0.5, "trail": true})),
		S.say("householdWoman", "I CANNOT SEE MY STREET. YOU WALKED IT. TAKE ME BACK TO THE COURTYARD."),
		S.walk({
			"objective": "LEAD HER BACK TO THE COURTYARD.",
			"goal": {"reach": Ch7.DOORWAY, "label": "THE COURTYARD", "landmark": Ch7.COURTYARD_DOOR},
			"checkpoints": ["2"],
			# From the Embolos, down from Perama where the mosque was (the Horn side): it comes up
			# towards the Mese as he goes along it.
			# The streets it closes on their way: `_street_fires`; it spreads by itself only where no way home is lost.
			"fire": {"from": "6", "spread": 0.35, "startAfter": func(w: WalkStep.WalkState) -> bool: return w.time > 0.6,
				"within": Ch7.FIRE_WITHIN,
				"lights": func(ctx: StoryScene, w: WalkStep.WalkState) -> Array: return Ch7._street_fires(ctx, w)},
			# He leads her: done only with her beside him at the gate. He runs faster than she can
			# follow; far behind, the pointer shows her, and he is told once (STORY.LEAD_HOME).
			"doneWhen": func(ctx: StoryScene, _w: WalkStep.WalkState) -> bool: return Ch7._woman_away(ctx) < Config.STORY.LEAD_HOME.WITH,
			"pointer": func(ctx: StoryScene, w: WalkStep.WalkState) -> Variant: return ({"at": SvProjection.Vec2.new(ctx.actor("woman").gx, ctx.actor("woman").gy), "label": "SHE IS BEHIND"} if Ch7._woman_away(ctx) > Config.STORY.LEAD_HOME.BEHIND else Ch7._way_round(ctx, w)),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				# The pilgrims' cry, once, as he comes by the street they stand in.
				if not WalkStep._truthy(w.data.get("mobCry")) and JsMath.hypot(Ch7.MOB_AT[0].x - ctx.player.gx, Ch7.MOB_AT[0].y - ctx.player.gy) < Ch7.MOB_HEARS:
					w.data["mobCry"] = true
					ctx.say("BURN IT!", Ch7.MOB_AT[0], C.red)
				# Never a walk that cannot end: waiting at the gate, should she not come (held in the
				# smoke by a corner), she comes out of it beside him.
				var gate: SvProjection.Vec2 = ctx.marker(Ch7.DOORWAY)
				var waiting: bool = JsMath.hypot(gate.x - ctx.player.gx, gate.y - ctx.player.gy) < Config.STORY.GOAL_RADIUS and Ch7._woman_away(ctx) >= Config.STORY.LEAD_HOME.WITH
				w.data["waited"] = ((float(w.data["waited"]) if w.data.get("waited") != null else 0.0) + dt) if waiting else 0.0
				if float(w.data["waited"]) >= Config.STORY.LEAD_HOME.WAIT:
					var at: SvProjection.Vec2 = Helpers.in_sight_near(ctx, SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), Ch7.WOMAN_BESIDE)
					ctx.actor("woman").set_grid_position(at.x, at.y)
					w.data["waited"] = 0.0
				if WalkStep._truthy(w.data.get("leadHint")) or Ch7._woman_away(ctx) <= Config.STORY.LEAD_HOME.BEHIND:
					return
				w.data["leadHint"] = true
				ctx.notice("SHE CANNOT KEEP UP IN THE SMOKE. SLOW DOWN", C.orange),
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.fog = 0
			for n: String in ["mob1", "mob2", "defender"]:
				ctx.remove_actor(n)),
		S.say("householdWoman", "THE HOUSE AND FIG TREE ARE GONE. THE LAMP IS HERE."),
		S.say("householdWoman", "GO WITH YOUR PEOPLE. DO NOT COME BACK."),
		S.say("zampano", "THERE WAS A CITY, AND IT WAS ON FIRE, AND I KNEW ONE STREET.", {"remembered": true}),
	]


static func _sub_7_6() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.6",
		"A third Alexios",
		"WALK WITH THE ENVOYS. DO NOT RUN.",
		"VILLEHARDOUIN PP. 53-56: THE DEFIANCE DELIVERED IN BLACHERNAE BY CONON OF BETHUNE, GEOFFROI DE VILLEHARDOUIN AND MILES OF BRABANT WITH THREE VENETIANS; THE FIRE-SHIPS; MOURZUPHLES SEIZES POWER (JANUARY 1204), ALEXIOS IV IS STRANGLED, ISAAC DIES. CLARI 61-62: MOURZUPHLES HAS BOTH STRANGLED (HIS VERSION). THE WALKING RULE IS ADAPTATION.",
		Ch7.script_7_6)


## 7.6's way out (ADAPTATION; axe_men.gd): two of the four on the carpet shut it before him, one more stands in each opening of the hall's side
## wall, and the way is the side door, the library, the garden and the far hall, to the door from its side. The others stand on one side and
## the other of those rooms; the two by the throne come after him when he has left it.
const WAY_OUT: Dictionary = {
	"who": "varangian",
	"beside": ["envoy", "envoy2"],
	"bars": [
		{"name": "g2", "x": [1.8, 13.2], "y": [10.5, 10.5], "dx": -0.4},
		{"name": "g3", "x": [1.8, 13.2], "y": [10.5, 10.5], "dx": 0.4},
		{"name": "b0", "x": [14.3, 14.3], "y": [10.5, 11.5]},
		{"name": "b1", "x": [14.3, 14.3], "y": [17.5, 18.5]},
		{"name": "b2", "x": [14.3, 14.3], "y": [24.5, 25.5]},
	],
	"posts": [
		{"name": "g0", "at": [5.5, 6.5], "late": true},
		{"name": "g1", "at": [9.5, 6.5], "late": true},
		{"name": "a0", "at": [19.5, 7.5]},
		{"name": "a1", "at": [16.2, 14.6]},
		{"name": "a2", "at": [20.9, 16.5]},
		{"name": "a3", "at": [16.2, 23.4]},
		{"name": "a4", "at": [20.9, 24.5]},
	],
	"ways": [
		{"at": [15.5, 4.5], "label": "THE SIDE DOOR", "back": [7.5, 8.5], "past_x": 14.8},
		{"at": [18.5, 13.0], "label": "THE GARDEN", "back": [15.5, 4.5], "past_y": 12.5, "left_y": 10.5},
		{"at": [18.5, 21.0], "label": "THE FAR HALL", "back": [18.5, 11.0], "past_y": 20.5, "left_y": 19.0},
		{"at": [16.0, 27.5], "label": "THE DOOR", "back": [18.5, 20.0], "past_y": 26.8, "left_y": 26.0},
		{"at": [7.5, 28.5], "label": "THE DOOR", "back": [18.5, 20.0]},
	],
	"hall": [14.0, 12.0],
}


static func script_7_6() -> Array[Step]:
	# With CONTROLS > RUN: PUSH STICK a full push runs: tell a touch player once per walk.
	var stick_hint: Callable = func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
		if WalkStep._truthy(w.data.get("stickHint")) or w.time < 0.4:
			return
		w.data["stickHint"] = true
		if ctx.game.input.using_touch and ctx.game.settings.controls.run == "stick":
			ctx.notice("PUSH LIGHTLY: A FULL PUSH RUNS", C.cyan)
	# He ran: the card, then back (on the way in, at the door; on the way out the door is where he is going: the last doorway).
	var run_check: Callable = func(ctx: StoryScene, back: Callable) -> void:
		if not ctx.player.running:
			return
		ctx.metrics["ran"] = float(ctx.metrics["ran"]) + 1
		ctx.interrupt([S.card("YOU RAN", "ENVOYS DO NOT RUN. AGAIN.", {"color": C.red, "seconds": 1.6}), S.call_fn(back)] as Array[Step])
	var to_the_door: Callable = func(scene: StoryScene) -> void: scene.player.set_grid_position(scene.marker("S").x, scene.marker("S").y)
	var guards: AxeMen = AxeMen.new(Ch7.WAY_OUT)
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("palace")
			# The throne room's door, at the foot of the carpet: he walks in through it and out.
			ctx.ensure_exit_landmark(Ch7.PALACE_DOOR, ctx.marker("S"))
			ctx.add_actor("alexios", "prince", "1", {"kind": "idle", "face": "S"})
			var marks: Array[String] = ["2", "3", "5", "6"]
			for k: int in marks.size():
				ctx.add_actor("g%d" % k, "varangian", marks[k], {"kind": "idle", "face": "player"})
			ctx.add_actor("envoy", "bagnaskizMarshal", SvProjection.Vec2.new(ctx.marker("S").x - 0.8, ctx.marker("S").y), {"kind": "follow", "target": ctx.player, "distance": 1, "speed": 2.2, "side": -0.8})
			ctx.add_actor("envoy2", "knight", SvProjection.Vec2.new(ctx.marker("S").x + 0.8, ctx.marker("S").y), {"kind": "follow", "target": ctx.player, "distance": 1, "speed": 2.2, "side": 0.8})
			guards.stand(ctx)),
		S.walk({
			"objective": "WALK IN WITH THE ENVOYS. DO NOT RUN.",
			"goal": {"reach": "4", "radius": 1},
			# A quiet walk: nothing in the throne room to turn aside for (no Treats).
			"forage": false,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				stick_hint.call(ctx, w)
				run_check.call(ctx, to_the_door),
		}),
		S.say("marshal", "YOU SWORE TO PAY. YOU HAVE NOT PAID. WE ARE NO LONGER YOUR FRIENDS."),
		S.say("prince", "..."),
		S.walk({
			"objective": "WALK OUT AT THE SAME PACE. DO NOT RUN.",
			"goal": {"reach": "S", "radius": 1, "landmark": Ch7.PALACE_DOOR},
			"forage": false,
			# The axe-men close the carpet and step in along the other way (`WAY_OUT`): stopped by a hand, back at the last doorway.
			"caught": "restart",
			"caughtText": "THE AXES CROSS",
			"caughtBack": func(_ctx: StoryScene, _w: WalkStep.WalkState) -> String: return "BACK TO THE LAST DOORWAY. KEEP WALKING.",
			"onReset": func(ctx: StoryScene, _w: WalkStep.WalkState) -> void: guards.back(ctx),
			"pointer": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return guards.pointer(ctx.player),
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _pl: Autopilot) -> Variant: return {"target": guards.pointer(ctx.player)["at"], "walk": true},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				if not WalkStep._truthy(w.data.get("shut")):
					w.data["shut"] = true
					# In file, round the corners by his trail (STORY.TRAIL; beside him they would be held by the side door's corner): the tall one last,
					# he would hide the axe-men.
					for k: int in 2:
						ctx.actor(["envoy", "envoy2"][k]).set_behavior({"kind": "follow", "target": ctx.player, "distance": [1.1, 2.0][k], "speed": 3, "trail": true})
					ctx.notice("THE CARPET IS SHUT. BY THE SIDE DOOR!", C.orange)
				guards.update(ctx, dt)
				stick_hint.call(ctx, w)
				run_check.call(ctx, guards.back)
				if JsMath.hypot(ctx.player.gx - ctx.marker("S").x, ctx.player.gy - ctx.marker("S").y) < 1.0:
					guards.stand_down(ctx),
		}),
		S.card("NIGHT", "THE VENETIANS TOW THE FIRE SHIPS CLEAR.", {"color": C.red, "seconds": 2.4}),
		S.card("JANUARY 1204", "ALEXIOS IV IS STRANGLED. ISAAC II DIES. MOURTZOUPHLOS IS ALEXIOS V.", {"color": "#c070f0", "seconds": 2.8}),
		S.call_fn(func(ctx: StoryScene) -> void:
			var u: Actor = ctx.add_actor("usurper", "bagnaskizEmperor", SvProjection.Vec2.new(ctx.player.gx - 1.4, ctx.player.gy - 1), {"kind": "idle", "face": "player"})
			u.sprite.self_modulate = Color.hex(0xffd890ff)),
		S.say("emperor", "A DIFFERENT CROWN, LITTLE KNIGHT. LEAVE MY LAND IN EIGHT DAYS."),
		S.card("THE GATES CLOSE", "", {"color": C.red, "seconds": 2}),
		S.say("zampano", "THERE WAS A THRONE, AND I WALKED OUT OF IT AT A WALK.", {"remembered": true}),
	]


static func _sub_7_7() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.7",
		"The hole in the wall",
		"SWEAR THE OATH. DROP AND HOLD THE BRIDGE.",
		"CLARI 68 (THE AGREEMENT: BOOTY DECLARED UNDER OATH, WOMEN AND CLERGY PROTECTED), 70-71 (MOURTZOUPHLOS'S SCARLET TENTS ON A HILLOCK; THE FRIDAY ASSAULT FAILS, THE GREEKS MOCK), 72-73 (ABSOLUTION; THE WOMEN SENT AWAY), 74 (ONLY A FEW SHIPS CAN REACH THE TOWERS; THE BISHOP OF SOISSONS' SHIP FALLS FOUL OF ONE 'EVEN AS THE SEA, WHICH IS NEVER QUIET, BARE IT ON'; ANDREW OF DUREBOISE LAYS HOLD 'WITH FEET AND HANDS'; 'THE OTHER KNIGHT CAME IN AFTER THE FIRST, AND AFTER HIM CAME IN FOLK A PLENTY'; MOURTZOUPHLOS ON HIS HILLOCK, HIS TRUMPETS SOUNDING, SENDING HIS MEN 'GO THITHER! COME HITHER!'), 75-76 (PETER OF AMIENS AT THE FALSE POSTERN; ALEAUME OF CLARI, A CLERK, GOES IN ON HANDS AND FEET WHILE HIS BROTHER ROBERT HOLDS HIM BY THE FOOT), 77-79. VILLEHARDOUIN PP. 59-63: THE COVENANT; THE ASSAULTS; 12 APRIL 1204. CONFUSIONE PLAYS ALEAUME; THE DEED IS ALEAUME'S, NOT ZAMPANO'S. ZAMPANO AT THE BRIDGE'S ROPES, THE SEA'S SWING AND THE HOLD AS A GAME, AND BAGNASKIZ'S WORDS AS THE EMPEROR ARE ADAPTATION. ALEAUME SHAKING THE WALL'S GRIT OUT OF HIS SLEEVE (THE ONE-DOG BAND) IS ADAPTATION.",
		Ch7.script_7_7)


static func script_7_7() -> Array[Step]:
	var rattle: Callable = Helpers.sounder("...RATTLE...", "#b8b8c8")
	# The One-Dog Band: inside the wall, by either route, Aleaume shakes the grit of the wall
	# out of his sleeve and his mail rings on (ADAPTATION; never needed: the gate ends the walk).
	var rings: Dictionary = BandSteps.band_spot({
		"id": "mail-rings",
		"at": func(ctx: StoryScene) -> SvProjection.Vec2:
			var c: Actor = ctx.actor("conf")
			return SvProjection.Vec2.new(c.gx, c.gy),
		"radius": Config.STORY.BAND.PERSON_RADIUS,
		"hint": "HIS MAIL IS FULL OF WALL",
		"play": func(ctx: StoryScene) -> void:
			var c: Actor = ctx.actor("conf")
			ctx.player.start_action("sniff", 0.6)
			c.emote("hurt", 0.5)
			BandSteps.play_instrument(ctx, "mail-rings")
			ctx.say("CHIK-A-CHIK.", SvProjection.Vec2.new(c.gx, c.gy), "#d8dce4")
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(c.gx, c.gy)
			ctx.particles.burst(s.x + 4, s.y - 14, {"count": 9, "textures": ["pixel"], "colors": [0xa89878, 0x8a7a60, 0xc8b898], "speed": [8, 26], "life": [0.5, 0.9], "gravity": 90}),
	})
	return [
		# From the assault on the host is in arms: Aleaume in his mail (it rattles), Jack too.
		S.stage("breach", [
			{"name": "legate", "who": "bishop", "at": "3", "face": "SE"},
			{"name": "conf", "who": "confusioneKnight", "at": "4", "face": "SW"},
			{"name": "jack", "who": "jackKnight", "at": SvProjection.Vec2.new(9.5, 10.5), "face": "N"},
		]),
		S.say("bishop", "BRING IN EVERYTHING YOU TAKE, AND DECLARE IT. NO HAND ON A WOMAN, A PRIEST OR A NUN. SWEAR ON THE SAINTS."),
		S.ask("bishop", "SWEAR.", [{"label": "SO HELP ME GOD.", "effects": {"grace": 5.0, "flags": {"sworn": true}}}]),
		S.say("jack", "SO HELP ME GOD. (FINGERS CROSSED.)"),
		S.call_fn(func(ctx: StoryScene) -> void:
			if WalkStep._truthy((ctx.state["flags"] as Dictionary).get("clothRoute")):
				ctx.notice("EVERYTHING BROUGHT IN: LIKE THE BOLT OF CLOTH AT ZARA", C.yellow)),
		S.card("FRIDAY FAILS", "\"WOOF! WOOF!\" FROM THE WALLS. HE HAS HEARD THAT BEFORE. SUNDAY: THE BISHOPS ABSOLVE THEM.", {"color": C.orange, "seconds": 2.6}),
		S.card("MONDAY, 12 APRIL 1204", "THE SHIPS GO IN SIDE BY SIDE.", {"color": C.yellow, "seconds": 2.2}),
		S.say("emperor", "GO THITHER! COME HITHER! YOU, LITTLE DOG, AT THE ROPES: SIT."),
		S.mini(func() -> MiniGame: return BridgeGame.new(), {"won": {"supervillained": 3.0}, "rough": {"supervillained": 2.0}}),
		S.card("THE TOWER IS TAKEN", "THEY CUT THE SHIP ADRIFT.", {"color": C.cyan, "seconds": 2.2}),
		S.card("BELOW THE WALL", "PIERRE'S MEN CUT A HOLE IN THE GATE. NOBODY GOES IN.", {"color": C.yellow, "seconds": 2.4}),
		S.say("confusione", "I DARE. ON HANDS AND FEET."),
		S.mini(func() -> MiniGame: return ActionGames.TugGame.new({"objective": "HOLD ALEAUME BACK BY THE FOOT", "label": {"touch": "MASH TO HOLD HIM BACK!", "keys": "SPACE! HOLD HIM BACK!"}, "lost": "HE WRIGGLES FREE", "friend": "confusioneKnight"}), {"lost": {"sentiment": 6.0}}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "goto", "to": ctx.marker("2"), "speed": 2.6})),
		S.say("zampano", "I HAD HIS FOOT. I HAD IT."),
		S.branch(
			func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("comradeship") == true,
			[
				S.say("confusione", "BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE."),
				S.walk({"objective": "FOLLOW HIS VOICE IN.", "forage": false, "goal": {"reach": "2", "radius": 0.9, "landmark": {"style": "breach", "orientation": "NE"}}, "noRun": true}),
			],
			[
				S.say("voice", "ONLY THE RATTLE OF MAIL."),
				S.walk({
					"objective": "FOLLOW THE RATTLE OF HIS MAIL.",
					"forage": false,
					"goal": {"reach": "2", "radius": 0.9, "hidden": true, "landmark": {"style": "breach", "orientation": "NE"}},
					"noRun": true,
					"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, dt: float) -> void:
						var c: Actor = ctx.actor("conf")
						rattle.call(ctx, SvProjection.Vec2.new(c.gx, c.gy), dt),
				}),
			],
		),
		S.fx({"supervillained": 10.0, "value": "Comradeship", "flags": {"followed": true}}),
		S.card("INSIDE", "ALEAUME WAITS. THE GATE BREAKS OPEN.", {"color": C.cyan, "seconds": 2.0}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(7.5, 1.6), "speed": 1.6})),
		S.say("confusione", "HALF THE WALL IS IN MY SLEEVE."),
		BandSteps.band_walk(rings, {
			"objective": "LOOK AT ALEAUME'S SLEEVE OR GO TO THE GATE.",
			"forage": false,
			"goal": {"reach": "1", "label": "THE GATE", "landmark": {"style": "brokenGate", "orientation": "NE"}},
			"noRun": true,
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
				var c: Actor = ctx.actor("conf")
				if c.arrived:
					c.face_toward(ctx.player.gx, ctx.player.gy),
		}),
		S.card("THAT NIGHT", "MOURTZOUPHLOS FLEES THE CITY", {"color": "#c070f0", "seconds": 2}),
		S.say("zampano", "THERE WAS A HOLE, AND MY BROTHER WAS IN IT. HE IS NOT MY BROTHER.", {"remembered": true}),
	]


static func _sub_7_8() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.8",
		"Whose street was it?",
		"LOOK AT THE GREAT CHURCH AND THE HIPPODROME.",
		"CLARI 80 (THE TAKING; 'NO MISCHIEF WAS DONE TO POOR OR TO RICH'; THE HIGH MEN SEIZE THE BEST HOUSES). CHONIATES, THE SACK (MUNRO PP. 15-16): IMAGES TRODDEN, THE ALTAR OF THE GREAT CHURCH BROKEN AND SHARED OUT, MULES IN THE SANCTUARY, 'NO ONE WAS WITHOUT A SHARE IN THE GRIEF'. THE TWO ACCOUNTS ARE KEPT APART. NIKETAS'S FLIGHT AS BARBERO TELLS IT FROM NIKETAS (LECTURE ON THE FOURTH CRUSADE): THE HOUSE WITH A DARK ENTRANCE, THE VENETIAN FRIEND WHO KEEPS THE LOOTERS AWAY, THE GIRLS WITH MUD ON THEIR FACES, A GIRL DRAGGED INTO A HOUSE AND LET GO WHEN NIKETAS REMINDS HER CAPTOR OF THE OATH, 'THESE ABOMINATIONS'. WHAT LIES IN THE STREETS, THE STALL WITH NOBODY AT IT, ZAMPANO'S CALL AND JACK'S ROLE ARE INVENTED.",
		Ch7.script_7_8)


static func script_7_8() -> Array[Step]:
	var lost: LostThings = LostThings.new(Ch7.LOST)
	return [
		S.fx({"flags": {"oath": "undecided"}}),
		S.stage("city", [], {"at": "S", "tiles": [Ch7.BREAD_STALL] + (Ch7.LOST["tiles"] as Array)}),
		S.call_fn(func(ctx: StoryScene) -> void: lost.lay(ctx)),
		S.card("THE CITY FALLS", "CLARI WRITES \"NO HARM WAS DONE TO POOR OR RICH.\"", {"color": C.orange, "seconds": 2.4}),
		S.walk({
			"objective": "LOOK AT THE CHURCH AND THE HIPPODROME.",
			"action": "LOOK",
			"pickups": [
				{"at": "0", "kind": "marvel", "label": "THE GREAT CHURCH", "text": "A DOME LIKE THE SKY, HUNG ON NOTHING", "effects": {"marvel": "THE GREAT CHURCH", "sentiment": 5.0}},
				{"at": "7", "kind": "marvel", "label": "THE HIPPODROME", "text": "TIERS OF SEATS, AND BRONZE FIGURES EVERYWHERE", "effects": {"marvel": "THE HIPPODROME", "sentiment": 5.0}},
			],
			# Clari's word, anywhere but where something lies in the street.
			"onAction": func(ctx: StoryScene, _w: WalkStep.WalkState) -> void:
				if not lost.look(ctx):
					lost.says(ctx, "MERVEILLE!", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), C.yellow),
			"rings": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Array[Dictionary]: return lost.rings(ctx),
			"treatArcs": Ch7.LOST_ARCS,
			"treatClear": {"at": lost.spots(), "radius": Config.STORY.LOST.CLEAR},
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, p: Autopilot) -> Variant: return lost.pilot(ctx, p),
		}),
		S.sound("glitch"),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.game.transition.play(Callable(), 0.6, 1)),
		S.card("TURN THE PAGE", "NIKETAS WRITES: THE GREAT ALTAR BROKEN UP. NO ONE WITHOUT A SHARE IN THE GRIEF.", {"color": "#c8a0ff", "seconds": 3.0}),
		S.call_fn(func(ctx: StoryScene) -> void:
			var o: Dictionary = Ch7.OATH_STREET
			ctx.add_actor("niketas", "niketas", Ch7.DOORWAY, {"kind": "idle", "face": "SE"})
			ctx.add_actor("venetian", "venetian", o["venetian"], {"kind": "idle", "face": "SE"})
			# The woman of the courtyard (7.4) and the escort (7.5), with her people: no new line, the player sees her.
			ctx.add_actor("family", "householdWoman", o["family"], {"kind": "idle", "face": "SE"})
			# In arms, as at the breach (7.7).
			var jack: Actor = ctx.add_actor("jack", "jackKnight", o["jack"], {"kind": "goto", "to": o["jackTo"], "speed": 0.45})
			ctx.add_actor("girl", "householdWoman", o["girl"], {"kind": "follow", "target": jack, "distance": 0.7, "speed": 0.6})
			# In the street and the lane, by the houses, not in them.
			ctx.add_actor("p1", "pilgrim", o["p1"], {"kind": "wander", "center": o["p1"], "radius": 1, "speed": 0.8})
			ctx.add_actor("p2", "knight", o["p2"], {"kind": "wander", "center": o["p2"], "radius": 1, "speed": 0.8})
			ctx.player.set_grid_position((o["player"] as SvProjection.Vec2).x, (o["player"] as SvProjection.Vec2).y)
			ctx.world.snap_camera()
			# The street the oath is called in is bare ground: neither what lay in the streets nor the Treats of the look (and the page before
			# it) follow.
			lost.clear(ctx)
			Forage.clear_near(ctx, o["stand"], Ch7.OATH_BARE)),
		S.say("voice", "NIKETAS'S HOUSEHOLD FLEES WITH THE LAMP. JACK, ONE OF OUR KNIGHTS, DRAGS A GIRL FROM THE GROUP."),
		Helpers.lull_walk({
			"objective": "CALL THEM TO THEIR OATH IN A LULL OR STAND SILENT.",
			"action": "CALL",
			"forage": false,
			"source": "p1",
			"stand": Ch7.OATH_STREET["stand"],
			"range": 3.6,
			"noise": ["LOOT!", "THIS WAY!", "GOLD!", "WHO HAS A SACK?"],
			"noiseLabel": "THE STREET IS LOUD",
			"drowned": "NOBODY HEARS HIM OVER THE LOOTING. WAIT FOR A LULL",
			"actText": Endings.KNIGHT_CALL,
			"need": 1,
			"pilotActs": func(p: Autopilot) -> bool: return p.policy.ending == "knight",
			"onGood": func(ctx: StoryScene, _w: WalkStep.WalkState, _n: float) -> void:
				if not CampaignRules.spend(ctx.state, "sentiment", Config.STORY.COST.OATH_BARK):
					ctx.notice("HE FINDS HIS VOICE ANYWAY", C.orange)
				else:
					ctx.notice("-%s SENTIMENT" % JsJson.number_text(Config.STORY.COST.OATH_BARK), C.red)
				ctx.apply({"flags": {"oath": "enforced"}, "supervillained": 15.0, "grace": 5.0, "standing": -6.0, "value": "Kept oaths", "remembered": Endings.KNIGHT_CALL + " (IN HIS OWN WORDS)"}),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				# The lull walk counts a heard call before this hook, even on the last tick.
				if not w.complete and w.time > Ch7.CALL_WINDOW:
					ctx.say(Endings.NIKETAS_CALL, ctx.marker(Ch7.DOORWAY), "#f0f0f0")
					ctx.apply({"flags": {"oath": "silent"}, "remembered": "\"%s\" (NIKETAS, OVERHEARD)" % Endings.NIKETAS_CALL})
					w.complete = true,
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.actor("jack").set_behavior({"kind": "flee", "speed": 3, "radius": 6})
			ctx.actor("girl").set_behavior({"kind": "goto", "to": Ch7.OATH_STREET["girlBack"], "speed": 1.6})),
		S.branch(
			func(s: Dictionary) -> bool: return CampaignRules.ending(s) == "knight",
			[S.say("pilgrim", "HE IS RIGHT. WE SWORE. LET HER GO, JACK."), S.say("jack", "ALL RIGHT! ALL RIGHT! I WAS ONLY... CARRYING HER. FOR SAFETY.")],
			[S.say("pilgrim", "THE GREEK IS RIGHT. WE SWORE. LET HER GO, JACK."), S.say("voice", "ZAMPANO HEARD EVERY WORD NIKETAS SAID.")],
		),
		S.say("niketas", "SHE IS BACK. OUR HOUSE IS GONE. THE WEST DID THIS TO FELLOW CHRISTIANS. I WILL WRITE DOWN WHO MADE THEM LISTEN."),
		S.say("zampano", "THERE WAS A DOORWAY, AND IT WAS SOMEBODY ELSE'S.", {"remembered": true}),
	]


static func _sub_7_9() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"7.9",
		"The common pile",
		"THE LAMP FROM NIKETAS'S COURTYARD. DECLARE IT OR HIDE IT.",
		"CLARI 81 (THE TREASURE GUARDED IN AN ABBEY; THE BEST TAKEN BY THE GUARDS AND THE RICH; THE POOR KNIGHTS GET ONLY THE COARSE SILVER), 92 (THE PILLARS, READ AFTER THE EVENT), 98 (ALEAUME CLAIMS A KNIGHT'S SHARE AND SAINT-POL ALLOWS IT), 105 (THE POOR KNIGHTS' COMPLAINT). VILLEHARDOUIN PP. 65-66 (COVETOUSNESS; THINGS KEPT BACK; THE COUNT OF SAINT-POL HANGS A KNIGHT WITH HIS SHIELD AT HIS NECK). CHONIATES, DESTROYED MONUMENTS (PARAS. 2-3): BRONZE STATUES THROWN INTO THE FIRE AND TURNED INTO COINAGE; THE HERCULES THROWN DOWN. THE LAMP, THE CHOICE AND THE DREAM'S HOLD ARE ADAPTATION; SO ARE THE BURNED QUARTER ON THE WAY TO THE PILE, THE TREASURES AND LAMPS IN ITS ASHES (AN ENAMEL OF THE ARCHANGEL MICHAEL, A SILVER PATEN, A RELIQUARY OF THE CROSS, A BOLT OF SAMITE), THE BRONZE HORSES OF THE HIPPODROME AND THE PORPHYRY TETRARCHS AT THE PILE, GOING TO VENICE, AND THE LOOTERS (THE OATH TO BRING EVERYTHING IN: CLARI 68), THE LOOTERS RUNNING FOR THE SHIPS WITH SACKS, THE POSTS WHERE A SACK IS DECLARED AND WATSON AMONG THE RUNNERS. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION.",
		Ch7.script_7_9)


static func script_7_9() -> Array[Step]:
	# The sacks of this play (a fresh race each time the scene starts).
	var race: SackRace = SackRace.new(Ch7.ASHES_SACKS)
	# The errand's walk: the race's hooks, the crowned Bagnaskiz's presence after the race's own update, the Treats of the ways out.
	var hooks: Dictionary = race.walk()
	var race_update: Callable = hooks["onUpdate"]
	hooks["onUpdate"] = func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
		race_update.call(ctx, w, dt)
		Ch7._crowned_taunt(ctx, w)
	hooks["treatArcs"] = Ch7.ASH_ARCS
	return [
		# Aleaume still in the mail of the breach (7.7): he claims a knight's share at the pile. The woman of the household (7.4, 7.5,
		# 7.8) in her burned courtyard behind Niketas's gate, watching the lamp in the street (SV-Bowl prompt 11: the lamp's owner
		# seen before the choice; no line).
		S.stage("city", [
			{"name": "conf", "who": "confusioneKnight", "at": Ch7.LAMP_STREET["conf"], "face": "SW"},
			{"name": "woman", "who": "householdWoman", "at": Ch7.WOMAN_IN_COURTYARD, "behavior": {"kind": "idle", "face": "player"}},
		], {"at": Ch7.LAMP_STREET["start"]}),
		# The bronze Hercules has been thrown down in the night: an empty pedestal in the Hippodrome.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.world.replace_building("hercules", "pedestal")
			# Her gate, drawn as 7.4, 7.5 and 7.8 drew it.
			ctx.ensure_exit_landmark(Ch7.COURTYARD_DOOR, ctx.marker(Ch7.DOORWAY))),
		S.walk({
			"objective": "PICK UP THE LAMP.",
			"pickups": [{"at": Ch7.LAMP_STREET["lamp"], "kind": "spot", "label": "THE LAMP FROM NIKETAS'S COURTYARD", "text": "DROPPED AS THEY FLED. STILL WARM.", "sprite": "lamp"}],
		}),
		S.carry("A LAMP"),
		S.ask("confusione", "WE SWORE TO BRING EVERYTHING IN, BROTHER. EVERYTHING. EVEN LAMPS.", [
			{
				"label": "(CARRY IT TO THE COMMON PILE, AS SWORN.)",
				"effects": {"grace": 6.0, "flags": {"lamp": "declared"}, "value": "An honest share"},
				"then": [S.say("confusione", "THE PILE GETS HER LAMP. WHAT DOES SHE GET?")],
			},
			{
				"label": "(HIDE IT UNDER YOUR CLOAK.)",
				"effects": {"grace": -8.0, "coins": 3.0, "flags": {"lamp": "kept"}},
				"then": [
					# Out of sight: the label goes, the lamp stays under the cloak.
					S.drop_carried(),
					S.card("", "SAINT-POL HANGS A KNIGHT WHO KEPT SOMETHING BACK.", {"color": C.red, "seconds": 2.8}),
					S.say("zampano", "(THE LAMP IS VERY HEAVY.)"),
				],
			},
		]),
		# Declared or kept, it is not hers any more: she turns back into the courtyard.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("woman").set_behavior({"kind": "idle", "face": "NW"})),
		S.walk({
			"objective": "REVISIT THE PEDESTAL AND COLUMN.",
			"action": "LOOK",
			"pickups": [
				{"at": Ch7.HERCULES, "kind": "marvel", "label": "AN EMPTY PEDESTAL", "text": "THE BRONZE HERCULES IS GONE. THROWN DOWN, AND MELTED FOR COIN, THEY SAY", "effects": {"marvel": "AN EMPTY PEDESTAL", "sentiment": 4.0}},
				{"at": Ch7.COLUMN, "kind": "spot", "label": "THE CARVED COLUMN", "text": "SHIPS, LADDERS, LITTLE MEN CLIMBING. NOW EVERYONE SAYS THEY KNEW WHAT IT MEANT", "effects": {"flags": {"columnAgain": true}}},
			],
			"onAction": func(ctx: StoryScene, _w: WalkStep.WalkState) -> void: ctx.say("...", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy)),
		}),
		# The burned quarter on the way to the pile (an errand, the Green Zone's treats and bully): ADAPTATION. (Its card is cut, SV-Bowl
		# prompt 11: the objective says where he is.)
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("burnedQuarter", {"at": "S", "face": "N"})
			var s: SvProjection.Vec2 = ctx.marker("S")
			ctx.add_actor("conf", "confusioneKnight", SvProjection.Vec2.new(s.x + 1, s.y + 0.4), {"kind": "idle", "face": "player"})
			ctx.add_actor("guard1", "knight", "2", {"kind": "idle", "face": "N"})
			ctx.add_actor("guard2", "knight", "3", {"kind": "idle", "face": "N"})
			# The pile itself, before the abbey (Clari 81: the treasure gathered in an abbey, under guard):
			# the gold and the silk; beside it the two things too big for a sack, and a Venetian by them.
			var p: SvProjection.Vec2 = ctx.marker("0")
			Helpers.place_object(ctx, "diskos", SvProjection.Vec2.new(p.x - 0.35, p.y + 0.3))
			Helpers.place_object(ctx, "lamp", SvProjection.Vec2.new(p.x + 0.3, p.y - 0.35))
			Helpers.place_object(ctx, "coin", SvProjection.Vec2.new(p.x + 0.35, p.y + 0.35))
			Helpers.place_object(ctx, "samite", SvProjection.Vec2.new(p.x - 0.3, p.y - 0.4))
			# The horses clear of the guard at '2'; the Venetian behind them (a smaller gx + gy), so they
			# hide his legs and he does not hide them.
			Helpers.place_object(ctx, "bronzeHorses", SvProjection.Vec2.new(p.x - 4.5, p.y + 1.2))
			Helpers.place_object(ctx, "tetrarchs", SvProjection.Vec2.new(p.x + 3.5, p.y + 0.5))
			ctx.add_actor("merchant", "venetian", SvProjection.Vec2.new(p.x - 5.2, p.y - 0.2), {"kind": "idle", "face": "SE"})),
		# Declared, he still carries the lamp to the pile (the new stage took the label away).
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "declared", [S.carry("A LAMP")], []),
		# Aleaume goes ahead to wait at the pile (his speeches are cut: the objective gives the order, the crowned Bagnaskiz's
		# presence is said over him in the walk, the card gives the sacks' controls before one can get away).
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "goto", "to": ctx.marker("1"), "speed": 2})),
		S.card("SACKS FOR THE SHIPS", "BARK AT OR CATCH A RUNNER. TAKE THE SACK TO THE PILE OR A POST. SLOWLY, MOUTH FULL.", {"color": C.orange, "seconds": 2.6}),
		# `{ ...ASHES_ERRAND, walk: { ...ASHES_ERRAND.walk, ...race.walk() } }`: ASHES_ERRAND has no walk.
		Errand.errand(Ch7.ASHES_ERRAND.merged({"walk": hooks}, true)),
		S.call_fn(func(ctx: StoryScene) -> void:
			race.clear(ctx)
			var lost: float = race.lost
			var steps: Array[Step] = []
			if lost != 0.0 and not is_nan(lost):
				steps.append(S.say("emperor", "(FROM THE DECK OF A SHIP, WAVING) EVERYONE PAYS, SIGNOR VILLANO. SOME PAY ME."))
			if race.kept:
				# Recovering the sacks earns Grace either way. A lamp hidden under his cloak still breaks the oath.
				var hidden: bool = (ctx.state["flags"] as Dictionary).get("lamp") == "kept"
				var words: String = "MOST OF THE SACKS, BROTHER. I'M ONLY COUNTING SACKS." if hidden else "MOST REACHED THE PILE. WE KEPT OUR OATH."
				steps.append_array([S.say("confusione", words), S.fx({"grace": 2.0})])
			else:
				steps.append(S.say("confusione", "%s SACKS WENT TO THE SHIPS. WE SWORE. THEY DID NOT." % JsJson.number_text(lost)))
			ctx.insert(steps)),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "kept", [S.say("zampano", "(ONE LAMP STAYS UNDER THE CLOAK.)")], []),
		S.walk({"objective": "GO TO THE COMMON PILE.", "goal": {"reach": "0", "label": "THE PILE"}}),
		# Declared: he puts the lamp on the pile, where it lies with the rest (kept: there is nothing over his head to drop).
		S.drop_carried(),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "declared", [
			S.call_fn(func(ctx: StoryScene) -> void:
				var p: SvProjection.Vec2 = ctx.marker("0")
				Helpers.place_object(ctx, "lamp", SvProjection.Vec2.new(p.x + Ch7.DECLARED_LAMP.x, p.y + Ch7.DECLARED_LAMP.y))),
		], []),
		S.call_fn(func(ctx: StoryScene) -> void:
			if WalkStep._truthy((ctx.state["flags"] as Dictionary).get("clothRoute")):
				ctx.notice("LIKE THE BOLT OF CLOTH AT ZARA: FROM A HOUSE TO THE PILE", C.yellow)),
		S.card("THE PILE", "GOLD FOR THE RICH. COARSE SILVER FOR POOR KNIGHTS.", {"color": "#d8d8e8", "seconds": 2.6}),
		# What is too big for a sack goes to Venice (ADAPTATION: the bronze horses of the Hippodrome
		# and the porphyry Tetrarchs, today at San Marco), each seen close up.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.showcase.show_sprite("bronzeHorsesDetail", "THE HORSES OF THE HIPPODROME", {"hold": true})),
		S.say("venetian", "THE FOUR BRONZE HORSES GO TO VENICE, ON OUR SHIPS."),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.showcase.show_sprite("tetrarchsDetail", "FOUR EMPERORS OF RED STONE", {"hold": true})),
		S.say("venetian", "THE FOUR RED KINGS TOO. SAN MARCO HAS A CORNER FOR THEM."),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.showcase.hide_showcase()),
		S.say("zampano", "(TOO BIG FOR A SACK.)"),
		S.prof("HORSES AND EMPERORS, STILL AT SAN MARCO. NOTHING WENT BACK."),
		S.say("confusione", "A CLERK GOT A KNIGHT'S SHARE. SAINT-POL SAID SO. I DID NOT ARGUE."),
		S.say("zampano", "THEY DIVIDED THE HOUSES WHILE WE WERE AT THE WALLS."),
		S.fx({"coins": 2.0}),
		S.say("zampano", "THERE WAS GOLD, AND THEN THERE WAS SILVER, AND THEN THERE WAS ME.", {"remembered": true}),
		# He leaves the dream only with Supervillained at 90 or more.
		Ch7._dream_hold(),
		S.sound("glitch"),
		S.card("JERUSALEM", "LOADING...", {"color": "#f6c0e0", "seconds": 2.4, "dim": 0.9}),
		# The pastel city never loads: the caption that said so is cut (SV-Bowl prompt 11), its flash ends the loading.
		S.flash(),
	]
