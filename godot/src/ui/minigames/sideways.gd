## Port of src/ui/minigames/sideways.ts
## The mini-games laid out sideways (OPTIONS > LANDSCAPE: a view wider than tall, about 430 x 200,
## 341 x 211 on a 4:3 tablet, up to about 523 x 235): pure geometry, read by the views in
## ui/minigames and the games in story/minigames (godot/tests/unit/test_minigames_sideways.gd). Most upright
## layouts stay in their views; the beat games' (rhythm_upright), the ladders' and the boat's are
## here beside their sideways ones, whose parts they share, as is a lost beat game's TRY AGAIN /
## GO ON (retry_layout, tests/minigameFrame.test.ts); the word games' are in words_layout.gd.
##
## (A module with no class: `class_name Sideways`, its functions static. The interface Rect is `Depth.Rect`; a TS
## `{ x, w }` (the banners' zones, columns()) is the inner class `Sideways.Column`, gridRows' `{ y, h }` the inner class
## `Sideways.Row`, bridgeBar's `{ bar, zones }` the inner class `Sideways.BarZones`; the interfaces RhythmLayout,
## LaddersLayout, LaddersSideways (extends LaddersLayout), BridgeLayout, BoatScene, BoatUpright, BoatSideways,
## TugSideways, LetterSideways, RumourSideways are inner classes of the same names (their keys in snake_case:
## `title_y`, `hit_x`, `tear_zones`, `warn_y`, `open_y`, `hull_x`, `caption_y`, `text_x`, `head_y`, `paper_top`...; a
## TS tuple `[Rect, Rect, Rect]` an Array[Depth.Rect]). The `as const` objects RHYTHM_BANNER, RHYTHM_FIGURE,
## BRIDGE_HILL_TOP, BOAT_DOOR, RETRY are inner classes of constants (as config.gd writes the TS config's objects);
## TUG_ART_TOP, whose key 'golden-horn' is no identifier, is a Dictionary. RHYTHM_PAST (computed from the config at
## load) is a static var. Numbers are floats, counts too (`columns`' n: its whole part makes the list, as
## `Array.from({ length: n })` does). Renamed (GDScript names): every function in snake_case (`rhythmTitleClear` is
## `rhythm_title_clear`, ...); the module's private `RHYTHM_TEXT_HALF`, `LADDER_WARN_STRIP`, `BOAT_HULL_MAX`,
## `BOAT_RUN_MIN`, `LETTER_WORD_MAX`, `LETTER_SPLIT_MIN`, `boatScene` are `_RHYTHM_TEXT_HALF`, `_LADDER_WARN_STRIP`,
## `_BOAT_HULL_MAX`, `_BOAT_RUN_MIN`, `_LETTER_WORD_MAX`, `_LETTER_SPLIT_MIN`, `_boat_scene`; rhythmSideways' local
## `floor` is `floor_y` (a global function), retryLayout's upright `bw` and `y` are `bw_up` and `y_up` (the sideways
## branch has its own).)
class_name Sideways
extends RefCounted

## Sideways, the story HUD keeps the top of the screen: the scene's title, an objective of up to
## two lines, the meters and MENU end above this line, so a game starts under it.
const SIDEWAYS_TOP: float = 52


## A TS `{ x, w }`: a horizontal stretch (the banners' zones, a column).
class Column extends RefCounted:
	var x: float
	var w: float

	func _init(p_x: float = 0.0, p_w: float = 0.0) -> void:
		x = p_x
		w = p_w


## gridRows' `{ y, h }`: a button's row.
class Row extends RefCounted:
	var y: float
	var h: float

	func _init(p_y: float = 0.0, p_h: float = 0.0) -> void:
		y = p_y
		h = p_h


## The beat games (4.1, 4.3: ui/minigames/rhythm_view.gd), upright and sideways alike: a box holding
## the hit frame, the status, the score and the hint; the cues come down a track to the hit frame
## (upright from above, down the middle of the screen; sideways from the right, along the box); the
## banners of the beats struck show beside the track, never on it.
class RhythmLayout extends RefCounted:
	var box: Depth.Rect
	## The game's title (its top; centred, as every text of the board).
	var title_y: float
	## The hit frame's centre.
	var hit_x: float
	var hit_y: float
	## The way the track runs from the hit frame to where the cues come from (a unit step), and its length (px).
	var dx: float
	var dy: float
	var track: float
	## The status (its middle) and the widest it runs on one line; the score (its top); the hint (its middle).
	var status_y: float
	var status_w: float
	var score_y: float
	var hint_y: float
	## Where a banner may start: its left x in one of the zones (x to x + w), its top from tear_top to
	## tear_top + tear_band.
	var tear_zones: Array[Column]
	var tear_top: float
	var tear_band: float
	## The line a banner's foot never goes below, above the box upright and above the track sideways.
	var tear_floor: float
	## Zampanò on the board (ui/minigames/beat_figure.gd): his foot, at the box's left (RHYTHM_FIGURE his extent around
	## it).
	var figure_x: float
	var figure_y: float
	## Upright, where the hit line starts: right of the figure, so he never stands on it.
	var line_x0: float


## Half the widest cue word (RAISE: 5 letters of the 8-px font), and half the hit frame with its pulse.
const RHYTHM_CUE_HALF: float = 20
const RHYTHM_FRAME_HALF: float = 15
## Upright, the rails either side of the track, this far from its middle (the banners keep outside them).
const RHYTHM_RAIL: float = 24
## The banner a beat struck raises (the `banner` sprite: core/assets/manifest.gd).
class RHYTHM_BANNER:
	const W: float = 12
	const H: float = 26
## Sideways, the banners keep this far either side of the middle, clear of the title and the score (16 letters).
const _RHYTHM_TEXT_HALF: float = 68
## Zampanò on a beat game's board (ui/minigames/beat_figure.gd), around his foot: px to his left,
## above it, to his right (the rowing's oar, its tip and its splash) and below it (the plank and the
## sea under the oar, rows y to y + DIP - 1). Measured on the 40-px sheets of the three dogs who can
## be played in armour (zampanoKnight, sbrimbrulonKnight, bagnaskizEmperor: -15 to +16, top -31).
class RHYTHM_FIGURE:
	const LEFT: float = 16
	const UP: float = 31
	const REACH: float = 33
	const DIP: float = 5
## The farthest a cue goes past the hit frame unjudged (px): the widest window (SQUIRE's) at CUE_SPEED.
static var RHYTHM_PAST: float = Sideways._rhythm_past()


## `Math.ceil(STORY.RHYTHM.WINDOW * Math.max(...RHYTHM_WINDOW of each difficulty) * STORY.RHYTHM.CUE_SPEED)`.
static func _rhythm_past() -> float:
	var widest: float = -INF
	for level: Variant in (Config.DIFFICULTY.LEVELS as Dictionary).values():
		widest = JsMath.max(widest, float((level as Dictionary)["RHYTHM_WINDOW"]))
	return ceilf(Config.STORY.RHYTHM.WINDOW * widest * Config.STORY.RHYTHM.CUE_SPEED)


## The board's title shows: upright, while no notice (StoryScene.notices_bottom, the bottom of those
## showing; 0 with none, and always sideways, where the notices keep beside the meters) reaches past
## its top. The notices start at UPRIGHT_NOTICE_TOP (84) or lower, so any that reaches past the
## title's top lies over it (a short screen puts the title at 74): the title steps aside until it
## goes, and nothing moves.
static func rhythm_title_clear(L: RhythmLayout, notices_bottom: float) -> bool:
	return notices_bottom <= 0.0 or notices_bottom <= L.title_y + 2.0


## Upright (the upright twin of rhythm_sideways, below; the other games' upright layouts stay in
## their views): at the bottom the box, with the hit frame, then the status, the score and the hint
## under it, so nothing written sits on the track; the track down the middle of the screen to the
## frame, the title over its far end (never higher than under the HUD: there a short screen
## shortens the track) and the banners beside it.
static func rhythm_upright(w: float, h: float) -> RhythmLayout:
	var hit_y: float = h - 80.0
	var box: Depth.Rect = Depth.Rect.new(6.0, hit_y - 19.0, w - 12.0, 79.0)
	var hit_x: float = JsMath.round(w / 2.0)
	# A cue at the track's far end (8 px high) keeps 4 px under the title.
	var title_y: float = JsMath.max(74.0, hit_y - Config.STORY.RHYTHM.TRACK - 16.0)
	var top: float = title_y + 8.0 + 4.0 + 4.0
	const B := RHYTHM_BANNER
	# Zampanò at the box's left, his foot just under the hit line (his head under the box's top).
	var figure_x: float = box.x + 4.0 + RHYTHM_FIGURE.LEFT
	var r: RhythmLayout = RhythmLayout.new()
	r.box = box
	r.title_y = title_y
	r.hit_x = hit_x
	r.hit_y = hit_y
	r.dx = 0.0
	r.dy = -1.0
	r.track = JsMath.max(0.0, JsMath.min(Config.STORY.RHYTHM.TRACK, hit_y - top))
	r.status_y = hit_y + 26.0
	r.status_w = box.w - 8.0
	r.score_y = hit_y + 34.0
	r.hint_y = hit_y + 50.0
	r.tear_zones = [
		Column.new(box.x + 4.0, hit_x - RHYTHM_RAIL - 4.0 - B.W - (box.x + 4.0)),
		Column.new(hit_x + RHYTHM_RAIL + 4.0, box.x + box.w - 4.0 - B.W - (hit_x + RHYTHM_RAIL + 4.0)),
	]
	r.tear_top = top
	r.tear_band = JsMath.max(0.0, box.y - 2.0 - B.H - top)
	r.tear_floor = box.y - 2.0
	r.figure_x = figure_x
	r.figure_y = hit_y + 15.0
	r.line_x0 = figure_x + RHYTHM_FIGURE.REACH + 2.0
	return r


## Sideways: one box under the HUD, the title and the score at its top, the track across it with
## the hit frame on its left (track and frame centred in the box, but never so far left that a cue
## gone past the frame unjudged reaches Zampanò, at the box's left), the status under the track and
## the hint at the bottom.
static func rhythm_sideways(w: float, h: float) -> RhythmLayout:
	var top: float = SIDEWAYS_TOP
	var box: Depth.Rect = Depth.Rect.new(6.0, top, w - 12.0, h - top - 6.0)
	var hit_y: float = JsMath.round(top + (h - top) * 0.45)
	var inner: float = box.w - 16.0
	var fit: float = JsMath.max(0.0, JsMath.min(Config.STORY.RHYTHM.TRACK, inner - RHYTHM_FRAME_HALF - RHYTHM_CUE_HALF))
	var centred: float = JsMath.round(box.x + 8.0 + RHYTHM_FRAME_HALF
		+ (inner - (RHYTHM_FRAME_HALF + fit + RHYTHM_CUE_HALF)) / 2.0)
	var figure_x: float = box.x + 8.0 + RHYTHM_FIGURE.LEFT
	var clear: float = figure_x + RHYTHM_FIGURE.REACH + 2.0 + RHYTHM_PAST + RHYTHM_CUE_HALF
	var hit_x: float = JsMath.max(centred, clear)
	var track: float = JsMath.max(0.0, JsMath.min(fit, box.x + box.w - 8.0 - RHYTHM_CUE_HALF - hit_x))
	var cx: float = JsMath.round(w / 2.0)
	const B := RHYTHM_BANNER
	# Above the hit frame's bar (18 px over the track).
	var floor_y: float = hit_y - 20.0
	var r: RhythmLayout = RhythmLayout.new()
	r.box = box
	r.title_y = top + 6.0
	r.hit_x = hit_x
	r.hit_y = hit_y
	r.dx = 1.0
	r.dy = 0.0
	r.track = track
	r.status_y = hit_y + 26.0
	r.status_w = w - 24.0
	r.score_y = top + 18.0
	r.hint_y = h - 18.0
	r.tear_zones = [
		Column.new(box.x + 8.0, cx - _RHYTHM_TEXT_HALF - B.W - (box.x + 8.0)),
		Column.new(cx + _RHYTHM_TEXT_HALF, box.x + box.w - 8.0 - B.W - (cx + _RHYTHM_TEXT_HALF)),
	]
	r.tear_top = top + 4.0
	r.tear_band = JsMath.max(0.0, floor_y - B.H - (top + 4.0))
	r.tear_floor = floor_y
	r.figure_x = figure_x
	r.figure_y = hit_y + 14.0
	r.line_x0 = figure_x + RHYTHM_FIGURE.REACH + 2.0
	return r


## Fraction of the width that changes ladder on either side (LaddersGame reads taps this way).
const LADDER_SIDE: float = 0.3

## The ladders' rungs this many px apart, upright and sideways (the rules count in rungs: systems/story/ladders.gd).
const LADDER_STEP: float = 22

## The ladders' warning of what is about to fall: a bar this high (ladders_view.gd).
const LADDER_WARN_H: float = 3
## The ladders' band reaches this far below the HUD (SIDEWAYS_TOP sideways, the HUD's lowest line
## upright): a strip for the warnings (2 px under it, LADDER_WARN_H high), then the band's 2-px light
## edge, then the wall.
const _LADDER_WARN_STRIP: float = 8
## The most rungs of wall the ladders' board shows over him (FALL_FROM - CLEAR = 9): a stone, which
## starts FALL_FROM over him (systems/story/ladders.gd), is always at least CLEAR over the band's
## foot, so its warning takes as long on every screen and rung.
const LADDER_ROOM: float = Config.STORY.LADDERS.FALL_FROM - Config.STORY.LADDERS.CLEAR


## Screen x of ladder `lane` (0..2, left to right).
static func ladder_x(w: float, lane: float) -> float:
	return JsMath.round(w * (0.25 + lane * 0.25))


## The siege ladders (5.2), upright or sideways: where he stands (the wall scrolls from the first
## rung, so he stays there), the rungs' spacing, the band the wall comes down from under (the
## parapet and the stones show under the HUD only, never behind the title, the objective or the
## meters; at most LADDER_ROOM rungs over him), the strip in its foot where the warnings of what is
## about to fall blink, and the bar at the bottom.
class LaddersLayout extends RefCounted:
	## Screen y of his rung, the whole climb (rung 0 at the start).
	var base: float
	var step: float
	## The band's foot: above it the HUD and the warnings' strip over a plain band, no wall.
	var cover: float
	## Where the warning of something about to fall shows (LADDER_WARN_H high): in the band's foot, under the HUD and
	## the notices, above the wall.
	var warn_y: float
	## The bar at the bottom (upright: the count and the hint; sideways: the three tap zones).
	var bar: Depth.Rect


## Upright: the band comes down to just under the HUD's lowest line (`hud_bottom`: StoryHud.bottom,
## which the game passes) and Zampanò stands near the bottom, at most LADDER_ROOM rungs (198 px)
## under the band's foot: on a tall phone in its upper middle, with the climbed ladder below him and,
## at the start, the ground at the wall's foot. The wall scrolls from the first rung.
static func ladders_upright(w: float, h: float, hud_bottom: float) -> LaddersLayout:
	var cover: float = JsMath.round(hud_bottom) + _LADDER_WARN_STRIP
	var L: LaddersLayout = LaddersLayout.new()
	L.base = JsMath.min(h - 70.0, cover + LADDER_ROOM * LADDER_STEP)
	L.step = LADDER_STEP
	L.cover = cover
	L.warn_y = JsMath.round(hud_bottom) + 2.0
	L.bar = Depth.Rect.new(4.0, h - 32.0, w - 8.0, 22.0)
	return L


## The siege ladders sideways: the rungs keep their spacing, but Zampano climbs low on the screen
## (the wall scrolls from the first rung) so what falls on him shows as early as it can; the bar at
## the bottom is cut into the three tap zones it names (ladder left, climb, ladder right). The band's
## foot, under SIDEWAYS_TOP, is the warnings' strip (the story's notices keep above SIDEWAYS_TOP over
## a game: ui/story/story_hud_layout.gd).
class LaddersSideways extends LaddersLayout:
	## The three zones of the bar: left (ladder left), middle (climb), right (ladder right).
	var zones: Array[Depth.Rect]


static func ladders_sideways(w: float, h: float) -> LaddersSideways:
	var bar: Depth.Rect = Depth.Rect.new(4.0, h - 30.0, w - 8.0, 22.0)
	var a: float = JsMath.round(w * LADDER_SIDE)
	var b: float = JsMath.round(w * (1.0 - LADDER_SIDE))
	var cover: float = SIDEWAYS_TOP + _LADDER_WARN_STRIP
	var L: LaddersSideways = LaddersSideways.new()
	# (LADDER_ROOM binds only on a view over 304 px tall.)
	L.base = JsMath.min(h - 46.0, cover + LADDER_ROOM * LADDER_STEP)
	L.step = LADDER_STEP
	L.cover = cover
	L.warn_y = SIDEWAYS_TOP + 2.0
	L.bar = bar
	L.zones = [
		Depth.Rect.new(bar.x, bar.y, a - 2.0 - bar.x, bar.h),
		Depth.Rect.new(a + 2.0, bar.y, b - a - 4.0, bar.h),
		Depth.Rect.new(b + 2.0, bar.y, bar.x + bar.w - b - 2.0, bar.h),
	]
	return L


## How far the wall has scrolled (px) while he is at height `height` (rungs): from the first rung.
static func ladders_scroll(L: LaddersLayout, height: float) -> float:
	return height * L.step


## Screen y of height `r` (rungs: a rung, a stone), while he is at height `height`.
static func ladders_rung_y(L: LaddersLayout, height: float, r: float) -> float:
	return L.base - r * L.step + Sideways.ladders_scroll(L, height)


## The highest height (rungs) the board shows while he is at `height`: the band's foot, at most `height + LADDER_ROOM`.
static func ladders_view_top(L: LaddersLayout, height: float) -> float:
	return (L.base + Sideways.ladders_scroll(L, height) - L.cover) / L.step


## The flying bridge (7.7): the tower's wooden storey and its openings, the masonry down to the sea,
## the ship's deck and mast, and a bar cut into three tap zones (haul left, drop / the count, haul
## right). The same parts upright (ui/minigames/bridge_view.gd, bridgeUpright) and sideways
## (bridge_sideways): sideways the tower is narrower and everything sits under the HUD.
class BridgeLayout extends RefCounted:
	## The openings' row (their middle).
	var open_y: float
	## The wooden storey's top: Mourtzouphlos's hillock shows over it (BRIDGE_HILL_TOP).
	var storey_top: float
	## The tower's face, left and right.
	var face_x0: float
	var face_x1: float
	var sea_y: float
	## The ship: its middle, its deck and the top of its mast (where the bridge is hinged).
	var cx: float
	var deck_y: float
	var mast_top_y: float
	## Where the bridge's end is in the trough (lift 0); on the crest it is at the openings.
	var low_y: float
	var bar: Depth.Rect
	var zones: Array[Depth.Rect]


## bridgeBar's `{ bar, zones }`.
class BarZones extends RefCounted:
	var bar: Depth.Rect
	var zones: Array[Depth.Rect]


## The bar and its three tap zones, as the ladders' (LADDER_SIDE of the width either side).
static func bridge_bar(w: float, h: float) -> BarZones:
	var bar: Depth.Rect = Depth.Rect.new(4.0, h - 30.0, w - 8.0, 22.0)
	var a: float = JsMath.round(w * LADDER_SIDE)
	var b: float = JsMath.round(w * (1.0 - LADDER_SIDE))
	var out: BarZones = BarZones.new()
	out.bar = bar
	out.zones = [
		Depth.Rect.new(bar.x, bar.y, a - 2.0 - bar.x, bar.h),
		Depth.Rect.new(a + 2.0, bar.y, b - a - 4.0, bar.h),
		Depth.Rect.new(b + 2.0, bar.y, bar.x + bar.w - b - 2.0, bar.h),
	]
	return out


## How far over the storey's top (BridgeLayout.storey_top) Mourtzouphlos's hillock reaches
## (bridge_view.gd draws it): his tents' finials, and his head (he stands 3 px over it at half the
## men's 40-px size, anchored 36 px under the frame's top: 18 px tall). The storey's battlements
## stand 5 px over it, the axe-man in an opening as high. Nothing else of the board goes higher
## (his shout aside, which keeps under the HUD and the notices: bridge_view.gd bridgeShoutY).
class BRIDGE_HILL_TOP:
	const TENTS: float = 16
	const EMPEROR: float = 21
## The wooden storey: from its top down to the openings' row (their arches 11 px over it).
const BRIDGE_STOREY: float = 22


static func bridge_sideways(w: float, h: float) -> BridgeLayout:
	# Mourtzouphlos and his tents stand under the HUD's band, where the notices and the meters are.
	var storey_top: float = SIDEWAYS_TOP + BRIDGE_HILL_TOP.EMPEROR
	var open_y: float = storey_top + BRIDGE_STOREY
	var face_x0: float = JsMath.round(w * 0.22)
	# The hull (16 px under the deck) ends over the bar.
	var deck_y: float = h - 44.0
	var mast_top_y: float = deck_y - 30.0
	var L: BridgeLayout = BridgeLayout.new()
	L.open_y = open_y
	L.storey_top = storey_top
	L.face_x0 = face_x0
	L.face_x1 = w - face_x0
	L.sea_y = open_y + 34.0
	L.cx = JsMath.round(w / 2.0)
	L.deck_y = deck_y
	L.mast_top_y = mast_top_y
	# The swell lifts the end at least 16 px from the trough to the openings, on the shortest
	# screen too (a 16:10 tablet, 198 px: there the end starts a pixel lower than the mast top less 8).
	L.low_y = JsMath.max(mast_top_y - 8.0, open_y + 6.0 + 16.0)
	var bz: BarZones = Sideways.bridge_bar(w, h)
	L.bar = bz.bar
	L.zones = bz.zones
	return L


## The skiff's length (px): godot/art/minigame-art/golden-horn-skiff.png, or the one drawn in its place.
const SKIFF_W: float = 104
## The horses' door in the transport's hull: its left edge this far in from the hull's end, and its width (px).
class BOAT_DOOR:
	const X: float = 20
	const W: float = 22
## The rope the skiff ties up to, this far in from the hull's end (px).
const BOAT_ROPE_X: float = 12
## The transport at most this wide on screen (px), upright as sideways.
const _BOAT_HULL_MAX: float = 64
## Upright: the skiff's run from its start to the rope, at least (px).
const _BOAT_RUN_MIN: float = 56


## The boat's scene (4.2), upright or sideways: the sea's top line; the horse transport's hull from
## `hull_x` to the right edge, its rail at `hull_top`; the skiff's bow at `from_x` when it starts and at
## `to_x` alongside (ui/minigames/boat_view.gd).
class BoatScene extends RefCounted:
	var sea_y: float
	var hull_x: float
	var hull_top: float
	var from_x: float
	var to_x: float

	func _init(p_sea_y: float = 0.0, p_hull_x: float = 0.0, p_hull_top: float = 0.0, p_from_x: float = 0.0,
			p_to_x: float = 0.0) -> void:
		sea_y = p_sea_y
		hull_x = p_hull_x
		hull_top = p_hull_top
		from_x = p_from_x
		to_x = p_to_x


## `moor`: where the skiff's bow stops alongside, from the hull's end (negative: short of it).
static func _boat_scene(w: float, sea_y: float, hull_top: float, hull_gap: float, moor: float = -2.0) -> BoatScene:
	var hull_x: float = w - hull_gap
	# He rows in the stern, 22 px from its end: at the start the stern is just off the left edge.
	return BoatScene.new(sea_y, hull_x, hull_top, SKIFF_W - 8.0, hull_x + moor)


## The boat upright: the scene across the middle (the HUD over its sky), then under the sea's top
## line the caption and the two bars, each named over it (the distance, the water in the boat). The
## transport's end on the right, its door whole with hull past it; the skiff's bow ties up at its
## rope (over the hull's end, which is drawn behind it).
class BoatUpright extends RefCounted:
	var scene: BoatScene
	var caption_y: float
	## Each bar's name sits this far over it.
	var label_up: float
	var bars: Array[Depth.Rect]


static func boat_upright(w: float, h: float) -> BoatUpright:
	var sea_y: float = JsMath.round(h * 0.5)
	# 52 px of transport at 192 wide, 64 from 204 up: the skiff still runs BOAT_RUN_MIN to the rope.
	var hull_gap: float = JsMath.min(_BOAT_HULL_MAX, w - (SKIFF_W - 8.0) - _BOAT_RUN_MIN + BOAT_ROPE_X)
	var out: BoatUpright = BoatUpright.new()
	out.scene = Sideways._boat_scene(w, sea_y, sea_y - 64.0, hull_gap, BOAT_ROPE_X)
	out.caption_y = sea_y + 30.0
	out.label_up = 11.0
	out.bars = [
		Depth.Rect.new(30.0, sea_y + 56.0, w - 60.0, 8.0),
		Depth.Rect.new(30.0, sea_y + 82.0, w - 60.0, 8.0),
	]
	return out


## The boat sideways: the scene between the HUD and a box at the bottom, which holds the caption and
## the two bars side by side (distance on the left, water on the right, each named over it).
class BoatSideways extends RefCounted:
	var scene: BoatScene
	var panel: Depth.Rect
	var caption_y: float
	var label_y: float
	var bars: Array[Depth.Rect]


static func boat_sideways(w: float, h: float) -> BoatSideways:
	var panel: Depth.Rect = Depth.Rect.new(6.0, h - 52.0, w - 12.0, 46.0)
	var bw: float = floorf((w - 28.0 - 12.0) / 2.0)
	var by: float = panel.y + 32.0
	var sea_y: float = JsMath.round(SIDEWAYS_TOP + (panel.y - SIDEWAYS_TOP) * 0.62)
	var out: BoatSideways = BoatSideways.new()
	# The transport's hull 64 px in from the right, 60 on a 16:10 tablet (320 px): the skiff still
	# crosses more than half the screen to it.
	out.scene = Sideways._boat_scene(w, sea_y, JsMath.max(SIDEWAYS_TOP + 8.0, sea_y - 64.0),
		JsMath.min(_BOAT_HULL_MAX, w - 260.0))
	out.panel = panel
	out.caption_y = panel.y + 9.0
	out.label_y = panel.y + 18.0
	out.bars = [
		Depth.Rect.new(14.0, by, bw, 8.0),
		Depth.Rect.new(w - 14.0 - bw, by, bw, 8.0),
	]
	return out


## The tug's painted layers (godot/art/minigame-art/breach.png, golden-horn.png: 360 x 120, painted at
## twice the logical resolution) drawn at half size, TUG_ART_W x TUG_ART_H, from TUG_ART_TOP over
## the board's middle line: the breach's battlements at cy - 40, the golden horn's waterline (36 px
## down it) at cy + 8, where the skiff and the rowing seat are laid out (ui/minigames/tug_view.gd).
const TUG_ART_W: float = 180
const TUG_ART_H: float = 60
const TUG_ART_TOP: Dictionary = {"breach": -40.0, "golden-horn": -28.0}


## The tug of war sideways: its board in the middle of the room under the HUD, the caption over its painted layer.
class TugSideways extends RefCounted:
	## The board's middle line (the portrait board's h / 2).
	var cy: float
	var caption_y: float


static func tug_sideways(_w: float, h: float) -> TugSideways:
	var cy: float = JsMath.round((SIDEWAYS_TOP + h) / 2.0)
	var out: TugSideways = TugSideways.new()
	out.cy = cy
	out.caption_y = cy - 48.0
	return out


## The barons' letter sideways: the paper on the left; on the right, the word buttons and the
## send button (writing), or the answer from Rome, on a paper of its own, over its two buttons.
class LetterSideways extends RefCounted:
	var paper: Depth.Rect
	## The letter's text inside the paper.
	var text_x: float
	var text_y: float
	var text_w: float
	## The right-hand column.
	var col: Depth.Rect


## The letter's longest word in glyphs, with its stop ('MISUNDERSTANDING.'), and the least split that holds it.
const _LETTER_WORD_MAX: float = 17
const _LETTER_SPLIT_MIN: float = 152


static func letter_sideways(w: float, h: float) -> LetterSideways:
	var top: float = SIDEWAYS_TOP
	# The paper holds the longest word of the letter (17 glyphs, 136 px: 'MISUNDERSTANDING.')
	# on a line of its own: the split 152 px at least (the paper 140), its margins narrowed under
	# 8 px when it is that narrow (a 4:3 tablet, 341 px; a 16:10 one, 320).
	var split: float = JsMath.max(JsMath.round(w * 0.42), _LETTER_SPLIT_MIN)
	var paper: Depth.Rect = Depth.Rect.new(8.0, top, split - 12.0, h - top - 8.0)
	var m: float = JsMath.min(8.0, floorf((paper.w - _LETTER_WORD_MAX * 8.0) / 2.0))
	var out: LetterSideways = LetterSideways.new()
	out.paper = paper
	out.text_x = paper.x + m
	out.text_y = paper.y + 8.0
	out.text_w = paper.w - 2.0 * m
	out.col = Depth.Rect.new(split + 4.0, top, w - 8.0 - (split + 4.0), h - top - 8.0)
	return out


## The rumour sideways: the heading, the paper across the screen (as tall as the pieces placed on
## it) and, under it, the pieces still to place in two columns. The paper starts 14 px under the
## HUD's band: the end's banner, in the heading's place (52 to 72), keeps 2 px off the notes (74).
class RumourSideways extends RefCounted:
	var head_y: float
	var paper_top: float
	## The paper's margin around its text.
	var pad: float
	## The gap between the paper and the pieces, and between the pieces.
	var gap: float
	var cols: Array[Column]


static func rumour_sideways(w: float, _h: float) -> RumourSideways:
	var out: RumourSideways = RumourSideways.new()
	out.head_y = SIDEWAYS_TOP
	out.paper_top = SIDEWAYS_TOP + 14.0
	out.pad = 8.0
	out.gap = 4.0
	out.cols = Sideways.columns(8.0, w - 16.0, 2.0, 6.0)
	return out


## A lost beat game's TRY AGAIN and GO ON (story/minigames/retry_choice.gd, ui/minigames/retry_view.gd):
## GAP under the end's banner (or above it, where the screen has no room under it), W wide at most
## and SIDE clear of the screen's sides, H tall (a one-line label: ButtonList.add's least), EDGE
## clear of the screen's foot.
class RETRY:
	const GAP: float = 6
	const W: float = 112
	const H: float = 16
	const EDGE: float = 4
	const SIDE: float = 12


## Where the two buttons stand, TRY AGAIN first, for a `banner` (the end's plate, as laid out):
## upright one over the other, sideways side by side (never under the HUD's band).
static func retry_layout(w: float, h: float, banner: Depth.Rect) -> Array[Depth.Rect]:
	const R := RETRY
	if Display.is_landscape(w, h):
		var bw: float = JsMath.min(R.W, floorf((w - 2.0 * R.SIDE - R.GAP) / 2.0))
		var x0: float = JsMath.round((w - (2.0 * bw + R.GAP)) / 2.0)
		var y: float = banner.y + banner.h + R.GAP
		if y + R.H > h - R.EDGE:
			y = JsMath.max(SIDEWAYS_TOP, banner.y - R.GAP - R.H)
		var side: Array[Depth.Rect] = [
			Depth.Rect.new(x0, y, bw, R.H),
			Depth.Rect.new(x0 + bw + R.GAP, y, bw, R.H),
		]
		return side
	var bw_up: float = JsMath.min(R.W, w - 2.0 * R.SIDE)
	var x: float = JsMath.round((w - bw_up) / 2.0)
	var y_up: float = banner.y + banner.h + R.GAP
	if y_up + 2.0 * R.H + R.GAP > h - R.EDGE:
		y_up = JsMath.max(0.0, banner.y - R.GAP - 2.0 * R.H - R.GAP)
	var up: Array[Depth.Rect] = [
		Depth.Rect.new(x, y_up, bw_up, R.H),
		Depth.Rect.new(x, y_up + R.H + R.GAP, bw_up, R.H),
	]
	return up


## `n` columns side by side across `width` from `x`, `gap` apart (whole pixels; the last takes the rest).
static func columns(x: float, width: float, n: float, gap: float) -> Array[Column]:
	var cw: float = floorf((width - gap * (n - 1.0)) / n)
	var out: Array[Column] = []
	# `Array.from({ length: n }, ...)`: n's whole part (none for NaN or n <= 0).
	var count: int = 0 if is_nan(n) or n <= 0.0 else int(floorf(n))
	for k: int in count:
		var cx: float = x + k * (cw + gap)
		out.push_back(Column.new(cx, x + width - cx if k == n - 1.0 else cw))
	return out


## Buttons of the given heights in rows of `cols`, in reading order, from `y` down, `gap` apart:
## each button's y and height (a row is as tall as its tallest button).
static func grid_rows(heights: Array[float], cols: float, y: float, gap: float) -> Array[Row]:
	var out: Array[Row] = []
	var k: float = 0.0
	while k < heights.size():
		var row: Array[float] = heights.slice(int(k), int(k + cols))
		var rh: float = -INF
		for v: float in row:
			rh = JsMath.max(rh, v)
		for _c: int in row.size():
			out.push_back(Row.new(y, rh))
		y += rh + gap
		k += cols
	return out
