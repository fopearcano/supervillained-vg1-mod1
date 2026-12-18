## Port of tests/minigamesSideways.test.ts
extends TestCase
## Phase 07 (ui/minigames/sideways.gd): the describe "mini-games sideways: geometry", whole (its it()s generated per
## view are loops over the TS's SIZES inside one test each, the view in each message), and, Godot-only, every function
## and constant of sideways.gd over grids of views against the TS (fixtures story_layout/views, consts, rhythm, ladders,
## bridge_boat, small, fns; scripts/godot/dump/story_layout.dump.ts): + - * /, floor, ceil, Math.round, min and max
## make these numbers, so every one is exact (check_bits).
## Phase 12 (the rest of the TS file: the word games, story/minigames/words.gd, and the result banner): "mini-games
## sideways: the word games fit the short screen" (the letter and the rumour per view and input, the rumour's seeds, "a
## turned screen lays the buttons out again"), "mini-games upright: the word games fit a short screen" and "6.2's end:
## the banner in the heading's place, above the paper, never over the offer", each played through a real StoryScene
## (below, from WgScene on). The file now covers every it() of the TS's.

## The sideways views: the default capture, a Pixel 7, the widest phone, a 4:3 tablet, a 16:10 one
## (the smallest tablet), then the tallest (270: an old 384-px Android at 1.5, 480 x 270, and the
## widest a turned screen gives at that height, 642 x 270; core/app/display.gd).
const SIZES: Array[Array] = [[430.0, 200.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0], [320.0, 198.0],
	[480.0, 270.0], [642.0, 270.0]]

## The farthest a beat game's cue goes past the hit frame unjudged: its widest window (SQUIRE) at CUE_SPEED.
static func max_past() -> float:
	var widest: float = -INF
	for level: Variant in (Config.DIFFICULTY.LEVELS as Dictionary).values():
		widest = JsMath.max(widest, float((level as Dictionary)["RHYTHM_WINDOW"]))
	return Config.STORY.RHYTHM.WINDOW * widest * Config.STORY.RHYTHM.CUE_SPEED

static func inside(r: Depth.Rect, w: float, h: float, top: float = Sideways.SIDEWAYS_TOP) -> bool:
	return r.x >= 0 and r.y >= top and r.x + r.w <= w and r.y + r.h <= h

static func overlap(a: Depth.Rect, b: Depth.Rect) -> bool:
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h

static func _cols(cols: Array[Sideways.Column]) -> Array:
	var out: Array = []
	for c: Sideways.Column in cols:
		out.append([c.x, c.w])
	return out

# describe('mini-games sideways: geometry')

func test_lays_columns_side_by_side_across_the_width_and_grid_rows_as_tall_as_their_tallest_button() -> void:
	check_eq(_cols(Sideways.columns(8, 414, 2, 6)), [[8.0, 204.0], [218.0, 204.0]])
	var odd: Array[Sideways.Column] = Sideways.columns(8, 325, 2, 6)
	check_bits(odd[1].x + odd[1].w, 333)
	var rows: Array = []
	for r: Sideways.Row in Sideways.grid_rows([16.0, 26.0, 16.0, 16.0, 26.0], 2, 100, 4):
		rows.append([r.y, r.h])
	check_eq(rows, [[100.0, 26.0], [100.0, 26.0], [130.0, 16.0], [130.0, 16.0], [150.0, 26.0]])

func test_fits_every_board_under_the_hud_each_size() -> void:
	const F := Sideways.RHYTHM_FIGURE
	var past: float = max_past()
	for v: Array in SIZES:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%d x %d" % [int(w), int(h)]
		var r: Sideways.RhythmLayout = Sideways.rhythm_sideways(w, h)
		var box: Depth.Rect = r.box
		check(inside(box, w, h), at + ": box")
		check_eq([r.dx, r.dy], [1.0, 0.0], at)
		# The track as long as the longest one (the first cue enters at its far end whichever way
		# the phone is held: STORY.RHYTHM.START_DELAY), hit frame (24 px, 3 more when it pulses)
		# and cues inside the box; a cue missed goes past the frame no farther than its widest window.
		check_bits(r.track, Config.STORY.RHYTHM.TRACK, at)
		check(r.hit_x - Sideways.RHYTHM_FRAME_HALF >= box.x + 8, at)
		check(r.hit_x + r.track + Sideways.RHYTHM_CUE_HALF <= box.x + box.w - 8, at)
		check(r.hit_x - past - Sideways.RHYTHM_CUE_HALF >= box.x + 2, at)
		# Title, score, the frame's bar (18 px over the track), the status and the hint, top to bottom inside the box.
		check(r.title_y >= box.y + 2, at)
		check(r.score_y >= r.title_y + 10, at)
		check(r.hit_y - 18 > r.score_y + 8, at)
		check(r.status_y - 4 > r.hit_y + 18, at)
		check(r.hint_y - 4 > r.status_y + 4, at)
		check(r.hint_y + 4 < box.y + box.h - 2, at)
		check(r.status_w <= box.w - 8, at)
		# The banners: beside the title and the score, above the frame's bar, inside the box.
		check(r.tear_band >= 0, at)
		check(r.tear_top >= box.y + 2, at)
		check(r.tear_top + Sideways.RHYTHM_BANNER.H <= r.tear_floor, at)
		check(r.tear_floor < r.hit_y - 18, at)
		var left: Sideways.Column = r.tear_zones[0]
		var right: Sideways.Column = r.tear_zones[1]
		check(left.w >= 0, at)
		check(right.w >= 0, at)
		check(left.x >= box.x + 2, at)
		check(left.x + left.w + Sideways.RHYTHM_BANNER.W <= w / 2 - 64, at)
		check(right.x >= w / 2 + 64, at)
		check(right.x + right.w + Sideways.RHYTHM_BANNER.W <= box.x + box.w - 2, at)
		# Zampanò at the box's left: inside it, under the banners, over the status, and never
		# reached by a cue gone past the frame unjudged; the track as long as ever after it.
		check(r.figure_x - F.LEFT >= box.x + 2, at)
		check(r.figure_y - F.UP >= box.y + 2, at)
		check(r.figure_y - F.UP >= r.tear_floor, at)
		check(r.figure_y + F.DIP <= r.status_y - 4, at)
		check(r.figure_x + F.REACH + 2 + past + Sideways.RHYTHM_CUE_HALF <= r.hit_x, at)
		check(r.hit_x + r.track + Sideways.RHYTHM_CUE_HALF <= box.x + box.w - 8, at)
		check_bits(r.track, Config.STORY.RHYTHM.TRACK, at)
		# Sideways the notices keep beside the meters: the title always shows.
		check(Sideways.rhythm_title_clear(r, 0), at)
		# The tug: the caption (one line) between the HUD and the painted layer, the layer and the bar under the HUD.
		var t: Sideways.TugSideways = Sideways.tug_sideways(w, h)
		var art_top: float = JsMath.min(Sideways.TUG_ART_TOP["breach"], Sideways.TUG_ART_TOP["golden-horn"])
		check(t.caption_y - 4 >= Sideways.SIDEWAYS_TOP, at + ": tug")
		check(t.caption_y + 4 <= t.cy + art_top, at + ": tug")
		check(t.cy + art_top >= Sideways.SIDEWAYS_TOP, at + ": tug")
		check(t.cy + 46 <= h, at + ": tug")

		var b: Sideways.BoatSideways = Sideways.boat_sideways(w, h)
		check(inside(b.panel, w, h), at + ": boat")
		for bar: Depth.Rect in b.bars:
			check(inside(bar, b.panel.x + b.panel.w, b.panel.y + b.panel.h, b.panel.y), at + ": boat bar")
		check(not overlap(b.bars[0], b.bars[1]), at + ": boat bars")
		check(b.caption_y + 4 < b.label_y, at + ": boat")
		check(b.label_y + 8 <= b.bars[0].y, at + ": boat")
		# The scene between the HUD and the box: the transport's rail (and its posts, 7 px over it)
		# under the HUD, the two aboard the skiff (sitting 12 px down its 24-px art, about 32 px tall
		# with their heads) under it too, the sea's line in front (6 px) above the box; the skiff
		# closes from the left edge to the hull.
		var sc: Sideways.BoatScene = b.scene
		check(sc.hull_top - 7 >= Sideways.SIDEWAYS_TOP, at + ": boat scene")
		check(sc.sea_y - 19 + 12 - 32 >= Sideways.SIDEWAYS_TOP, at + ": boat scene")
		check(sc.sea_y + 6 <= b.panel.y, at + ": boat scene")
		check(sc.from_x - Sideways.SKIFF_W <= 0, at + ": boat scene")
		check(sc.to_x <= sc.hull_x, at + ": boat scene")
		check(sc.to_x - sc.from_x > w / 2, at + ": boat scene")

		var l: Sideways.LetterSideways = Sideways.letter_sideways(w, h)
		check(inside(l.paper, w, h), at + ": letter paper")
		check(inside(l.col, w, h), at + ": letter column")
		check(not overlap(l.paper, l.col), at + ": letter")

		var m: Sideways.RumourSideways = Sideways.rumour_sideways(w, h)
		check(m.cols[0].x >= 8, at + ": rumour")
		check(m.cols[0].x + m.cols[0].w < m.cols[1].x, at + ": rumour")
		check(m.cols[1].x + m.cols[1].w <= w - 8, at + ": rumour")

func test_keeps_the_ladders_tap_zones_on_what_they_name_each_size() -> void:
	for v: Array in SIZES:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%d x %d" % [int(w), int(h)]
		var L: Sideways.LaddersSideways = Sideways.ladders_sideways(w, h)
		var left: Depth.Rect = L.zones[0]
		var mid: Depth.Rect = L.zones[1]
		var right: Depth.Rect = L.zones[2]
		# LaddersGame: a tap left of LADDER_SIDE x w changes ladder left, right of (1 - LADDER_SIDE) x w right, else climbs.
		check(left.x + left.w < w * Sideways.LADDER_SIDE, at)
		check(mid.x >= w * Sideways.LADDER_SIDE, at)
		check(mid.x + mid.w <= w * (1 - Sideways.LADDER_SIDE), at)
		check(right.x > w * (1 - Sideways.LADDER_SIDE), at)
		for z: Depth.Rect in L.zones:
			check(inside(z, w, h, 0), at)
		# He climbs above the bar and stays there while the wall scrolls; the parapet comes down to him.
		for rung: int in 17:
			var y: float = Sideways.ladders_rung_y(L, rung, rung)
			check_bits(y, L.base, "%s rung %d" % [at, rung])
			check(y + 4 < L.bar.y, at)
		check_bits(Sideways.ladders_rung_y(L, 16, 16), L.base, at)
		check(Sideways.ladders_rung_y(L, 0, 16) < 0, at)
		# The wall shows under the HUD only: the band hides the parapet until it comes down. Two
		# rungs from the top (14 of 16) its battlements, 40 px over the top rung, stand whole under it.
		check(L.cover >= Sideways.SIDEWAYS_TOP, at)
		check(Sideways.ladders_rung_y(L, 14, 16) - 40 >= L.cover, at)
		# The highest height the board shows is at the band's foot, never more than LADDER_ROOM over
		# him (a stone starts FALL_FROM over him, at least CLEAR over the band's foot).
		check_abs(Sideways.ladders_rung_y(L, 5, Sideways.ladders_view_top(L, 5)), L.cover, 5e-7, at)
		check(Sideways.ladders_view_top(L, 50) - 50 <= Sideways.LADDER_ROOM + 1e-9, at)
		# The warning of a stone shows in the band's foot: under SIDEWAYS_TOP, where no notice goes
		# over a game (the notices beside the meters end above it: test_story_hud_sideways.gd),
		# above the band's light edge and the wall, and well above him.
		check(L.warn_y > Sideways.SIDEWAYS_TOP, at)
		check(L.warn_y + Sideways.LADDER_WARN_H < L.cover - 2, at)
		check(L.warn_y + Sideways.LADDER_WARN_H < L.base - 30, at)
		# What falls (in rungs: the same whatever the layout) meets him no sooner than a second after its warning starts.
		const Lc := Config.STORY.LADDERS
		check(Lc.WARN + (Lc.FALL_FROM - Lc.HIT_ABOVE - Lc.HIT_REACH) / Lc.STONE_SPEED > 1.2, at)

func test_keeps_the_flying_bridge_under_the_hud_the_sea_under_the_tower_and_its_tap_zones_on_what_they_name_each_size() -> void:
	for v: Array in SIZES:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%d x %d" % [int(w), int(h)]
		var L: Sideways.BridgeLayout = Sideways.bridge_sideways(w, h)
		var left: Depth.Rect = L.zones[0]
		var mid: Depth.Rect = L.zones[1]
		var right: Depth.Rect = L.zones[2]
		# BridgeGame: held, a tap left of LADDER_SIDE x w hauls left, right of (1 - LADDER_SIDE) x w right.
		check(left.x + left.w < w * Sideways.LADDER_SIDE, at)
		check(mid.x >= w * Sideways.LADDER_SIDE, at)
		check(mid.x + mid.w <= w * (1 - Sideways.LADDER_SIDE), at)
		check(right.x > w * (1 - Sideways.LADDER_SIDE), at)
		for z: Depth.Rect in L.zones:
			check(inside(z, w, h, 0), at)
		# Mourtzouphlos's hillock over the storey shows under the HUD, where the notices and the
		# meters are: his tents' finials, his head; the battlements and the axe-man (5 px over it) too.
		check(L.storey_top - Sideways.BRIDGE_HILL_TOP.TENTS >= Sideways.SIDEWAYS_TOP, at)
		check(L.storey_top - Sideways.BRIDGE_HILL_TOP.EMPEROR >= Sideways.SIDEWAYS_TOP, at)
		check(L.storey_top - 5 >= Sideways.SIDEWAYS_TOP, at)
		# Openings (18 px high) in the storey, the masonry to the sea, the deck over the bar.
		check(L.open_y - 10 > L.storey_top, at)
		check(L.sea_y > L.open_y + 12, at)
		check(L.deck_y + 16 <= L.bar.y + 4, at)
		# The bridge rises from the mast top: its end in the trough is under the openings (the swell
		# lifts it 16 px at least), above Zampano's head at the ropes (36 px of his 40-px frame over
		# his feet, 2 px under the deck).
		check(L.low_y > L.open_y + 6, at)
		check(L.low_y - (L.open_y + 6) >= 16, at)
		check(L.low_y < L.deck_y + 2 - 36, at)
		check(L.face_x0 > 0, at)
		check(L.face_x1 < w, at)

# --- Godot-only: every function and constant over grids, against the TS ---------------------------------------------

func test_the_constants_are_the_ts_ones() -> void:
	var f: Dictionary = Fixtures.load("story_layout/consts")
	check_bits(Sideways.SIDEWAYS_TOP, f["SIDEWAYS_TOP"])
	check_bits(Sideways.RHYTHM_CUE_HALF, f["RHYTHM_CUE_HALF"])
	check_bits(Sideways.RHYTHM_FRAME_HALF, f["RHYTHM_FRAME_HALF"])
	check_bits(Sideways.RHYTHM_RAIL, f["RHYTHM_RAIL"])
	_check_table({"W": Sideways.RHYTHM_BANNER.W, "H": Sideways.RHYTHM_BANNER.H}, f["RHYTHM_BANNER"], "RHYTHM_BANNER")
	const F := Sideways.RHYTHM_FIGURE
	_check_table({"LEFT": F.LEFT, "UP": F.UP, "REACH": F.REACH, "DIP": F.DIP}, f["RHYTHM_FIGURE"], "RHYTHM_FIGURE")
	check_bits(Sideways.RHYTHM_PAST, f["RHYTHM_PAST"], "RHYTHM_PAST")
	check_bits(Sideways.LADDER_SIDE, f["LADDER_SIDE"])
	check_bits(Sideways.LADDER_STEP, f["LADDER_STEP"])
	check_bits(Sideways.LADDER_WARN_H, f["LADDER_WARN_H"])
	check_bits(Sideways.LADDER_ROOM, f["LADDER_ROOM"])
	_check_table({"TENTS": Sideways.BRIDGE_HILL_TOP.TENTS, "EMPEROR": Sideways.BRIDGE_HILL_TOP.EMPEROR},
		f["BRIDGE_HILL_TOP"], "BRIDGE_HILL_TOP")
	check_bits(Sideways.BRIDGE_STOREY, f["BRIDGE_STOREY"])
	check_bits(Sideways.SKIFF_W, f["SKIFF_W"])
	_check_table({"X": Sideways.BOAT_DOOR.X, "W": Sideways.BOAT_DOOR.W}, f["BOAT_DOOR"], "BOAT_DOOR")
	check_bits(Sideways.BOAT_ROPE_X, f["BOAT_ROPE_X"])
	check_bits(Sideways.TUG_ART_W, f["TUG_ART_W"])
	check_bits(Sideways.TUG_ART_H, f["TUG_ART_H"])
	_check_table(Sideways.TUG_ART_TOP, f["TUG_ART_TOP"], "TUG_ART_TOP")
	const R := Sideways.RETRY
	_check_table({"GAP": R.GAP, "W": R.W, "H": R.H, "EDGE": R.EDGE, "SIDE": R.SIDE}, f["RETRY"], "RETRY")

func _check_table(mine: Dictionary, want: Dictionary, what: String) -> void:
	check_eq(mine.keys(), want.keys(), what)
	for k: String in want:
		check_bits(float(mine.get(k, NAN)), float(want[k]), "%s.%s" % [what, k])

## The inputs the dump used (story_layout.dump.ts: NOTICES_BOTTOM, HUD_BOTTOMS, HEIGHTS, LANES, banners).
const NOTICES_BOTTOM: Array[float] = [-1.0, 0.0, 1.5, 2.0, 2.5, 10.0]
const HUD_BOTTOMS: Array[float] = [0.0, 66.5, 90.0, -2.5]
const HEIGHTS: Array[float] = [0.0, 5.0, 16.0]
const LANES: Array[float] = [0.0, 1.0, 2.0, 0.5, -3.0]

static func _banners(w: float, h: float) -> Array[Depth.Rect]:
	var out: Array[Depth.Rect] = [
		Depth.Rect.new((w - 160) / 2, 60, 160, 20),
		Depth.Rect.new(20, h - 40, 160, 20),
		Depth.Rect.new(20, h - 10, 160, 20),
		Depth.Rect.new(10.5, 100.25, 80, 21),
		Depth.Rect.new(0, 20, 50, 12),
	]
	return out

static func _rect(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]

static func _rects(rs: Array[Depth.Rect]) -> Array:
	var out: Array = []
	for r: Depth.Rect in rs:
		out.append_array(_rect(r))
	return out

static func _rhythm(L: Sideways.RhythmLayout) -> Array:
	return _rect(L.box) + [L.title_y, L.hit_x, L.hit_y, L.dx, L.dy, L.track, L.status_y, L.status_w, L.score_y, L.hint_y,
		L.tear_zones[0].x, L.tear_zones[0].w, L.tear_zones[1].x, L.tear_zones[1].w, L.tear_top, L.tear_band, L.tear_floor,
		L.figure_x, L.figure_y, L.line_x0]

static func _ladders(L: Sideways.LaddersLayout) -> Array:
	return [L.base, L.step, L.cover, L.warn_y] + _rect(L.bar)

static func _ladders_runs(L: Sideways.LaddersLayout) -> Array:
	var out: Array = []
	for height: float in HEIGHTS:
		out.append_array([Sideways.ladders_scroll(L, height), Sideways.ladders_view_top(L, height)])
		for r: float in HEIGHTS:
			out.append(Sideways.ladders_rung_y(L, height, r))
	return out

static func _scene(s: Sideways.BoatScene) -> Array:
	return [s.sea_y, s.hull_x, s.hull_top, s.from_x, s.to_x]

## Every view's row made by `row` (a Callable (w, h) -> Array) against the fixture's.
func _rows_against(fixture: String, row: Callable) -> void:
	var views: Array = Fixtures.load("story_layout/views")
	var rows: Array = Fixtures.load("story_layout/" + fixture)
	check_eq(rows.size(), views.size(), fixture)
	var bad: Array[String] = []
	for v: int in mini(views.size(), rows.size()):
		var w: float = views[v][0]
		var h: float = views[v][1]
		var got: Array = row.call(w, h)
		if not _same_list(got, rows[v]):
			bad.append("%s x %s: got %s, want %s" % [w, h, got, rows[v]])
	check(views.size() > 1900, "%d views" % views.size())
	check(bad.is_empty(), "%s: %d differ: %s" % [fixture, bad.size(), "; ".join(bad.slice(0, 3))])

func test_the_beat_games_layouts_over_the_views_against_the_ts() -> void:
	var make: Callable = func(w: float, h: float) -> Array:
		var up: Sideways.RhythmLayout = Sideways.rhythm_upright(w, h)
		var clear: String = ""
		for k: float in NOTICES_BOTTOM:
			clear += "1" if Sideways.rhythm_title_clear(up, k if k <= 0 else up.title_y + k) else "0"
		return _rhythm(up) + _rhythm(Sideways.rhythm_sideways(w, h)) + [clear]
	_rows_against("rhythm", make)

func test_the_ladders_layouts_over_the_views_against_the_ts() -> void:
	var make: Callable = func(w: float, h: float) -> Array:
		var row: Array = []
		for hb: float in HUD_BOTTOMS:
			row.append_array(_ladders(Sideways.ladders_upright(w, h, hb)))
		var side: Sideways.LaddersSideways = Sideways.ladders_sideways(w, h)
		row.append_array(_ladders(side))
		row.append_array(_rects(side.zones))
		row.append_array(_ladders_runs(Sideways.ladders_upright(w, h, HUD_BOTTOMS[1])))
		row.append_array(_ladders_runs(side))
		for lane: float in LANES:
			row.append(Sideways.ladder_x(w, lane))
		return row
	_rows_against("ladders", make)

func test_the_bridge_and_boat_layouts_over_the_views_against_the_ts() -> void:
	var make: Callable = func(w: float, h: float) -> Array:
		var b: Sideways.BridgeLayout = Sideways.bridge_sideways(w, h)
		var bu: Sideways.BoatUpright = Sideways.boat_upright(w, h)
		var bs: Sideways.BoatSideways = Sideways.boat_sideways(w, h)
		var bar: Sideways.BarZones = Sideways.bridge_bar(w, h)
		var row: Array = [b.open_y, b.storey_top, b.face_x0, b.face_x1, b.sea_y, b.cx, b.deck_y, b.mast_top_y, b.low_y]
		# bridgeSideways' bar and zones are bridgeBar's.
		row.append_array(_rect(bar.bar) if _rect(bar.bar) == _rect(b.bar) else _rect(b.bar) + ["bridgeBar differs"])
		row.append_array(_rects(bar.zones) if _rects(bar.zones) == _rects(b.zones) else _rects(b.zones) + ["bridgeBar differs"])
		row.append_array(_scene(bu.scene) + [bu.caption_y, bu.label_up] + _rects(bu.bars))
		row.append_array(_scene(bs.scene) + _rect(bs.panel) + [bs.caption_y, bs.label_y] + _rects(bs.bars))
		return row
	_rows_against("bridge_boat", make)

func test_the_tug_letter_rumour_and_retry_layouts_over_the_views_against_the_ts() -> void:
	var make: Callable = func(w: float, h: float) -> Array:
		var t: Sideways.TugSideways = Sideways.tug_sideways(w, h)
		var l: Sideways.LetterSideways = Sideways.letter_sideways(w, h)
		var r: Sideways.RumourSideways = Sideways.rumour_sideways(w, h)
		var row: Array = [t.cy, t.caption_y] + _rect(l.paper) + [l.text_x, l.text_y, l.text_w] + _rect(l.col)
		row.append_array([r.head_y, r.paper_top, r.pad, r.gap])
		for c: Sideways.Column in r.cols:
			row.append_array([c.x, c.w])
		for banner: Depth.Rect in _banners(w, h):
			row.append_array(_rects(Sideways.retry_layout(w, h, banner)))
		return row
	_rows_against("small", make)

func test_columns_and_grid_rows_against_the_ts() -> void:
	var f: Dictionary = Fixtures.load("story_layout/fns")
	for r: Array in f["columns"]:
		var got: Array = []
		for c: Sideways.Column in Sideways.columns(r[0], r[1], r[2], r[3]):
			got.append_array([c.x, c.w])
		check(_same_list(got, r[4]), "columns %s: got %s" % [r, got])
	for r: Array in f["grid_rows"]:
		var heights: Array[float] = []
		for v: float in r[0]:
			heights.append(v)
		var got: Array = []
		for row: Sideways.Row in Sideways.grid_rows(heights, r[1], r[2], r[3]):
			got.append_array([row.y, row.h])
		check(_same_list(got, r[4]), "gridRows %s: got %s" % [r, got])

## The same double (any NaN for any NaN; -0 is not 0), as check_bits compares; anything else (text) equal.
static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) != TYPE_FLOAT or typeof(b) != TYPE_FLOAT:
		return typeof(a) == typeof(b) and a == b
	var x: float = a
	var y: float = b
	return (is_nan(x) and is_nan(y)) or JsNumber.raw(x) == JsNumber.raw(y)

static func _same_list(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		if not _same(a[k], b[k]):
			return false
	return true


# --- Phase 12: the word games (godot/src/story/minigames/words.gd) and the end's banner (result_banner.gd) ----------------
# The TS's describes "mini-games sideways: the word games fit the short screen", "mini-games upright: the word games fit
# a short screen" and "6.2's end: the banner in the heading's place, above the paper, never over the offer", each it()
# generated per view a loop over the TS's views inside one test (the view in each message). The TS mocks PixelText with
# 8-px glyphs wrapping as the pixel font does; here the texts are the real PixelTexts (the same 8-px font). The TS's
# fake scenes are real StoryScenes over a Game built headless (`WgScene`: its `apply` and `notice` only record, as the
# fakes do), made, laid out, never entered.

const WG_DT: float = 1.0 / 60.0
const WG_SCRATCH: String = "user://test-storage/minigames_sideways_words/"
## Upright the paper starts under the HUD at y 76; the buttons under it.
const PAPER_TOP: float = 76

## The upright views a short screen gives (core/app/display.gd compute_viewport): 183 x 300 (a 550 x 900 window gave it
## before the floor; it now gives 270 x 450, and no screen gives 183 any more: kept as the narrowest the boards are
## known to fit), the narrowest at DISPLAY.MIN_WIDTH, a 1080 x 1752 phone, a 1200 x 1920 tablet, a desktop browser's
## window (about 200 x 323), an upright iPad, two more phones, and the widest (270: a window under the 2x gap).
const UPRIGHT: Array[Array] = [[183.0, 300.0], [192.0, 310.0], [194.0, 313.0], [198.0, 320.0], [200.0, 323.0],
	[211.0, 341.0], [216.0, 348.0], [223.0, 360.0], [270.0, 437.0]]

var _wg_game: Game = null
var _wg_scenes: Array[StoryScene] = []
var _wg_queued: Array = []


## The little of a StoryScene the word games and the frame use (the TS's `scene()` and `frameScene(w, h)`): a real one
## whose `apply` and `notice` only record (`applied`).
class WgScene extends StoryScene:
	var applied: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func apply(fx: Dictionary) -> void:
		applied.append(fx)

	func notice(_text: String, _color: String = Config.C.yellow, _delay: float = 0.0) -> void:
		pass


class WgHooks extends StoryHooks:
	func on_finished(_scene: StoryScene) -> void:
		pass

	func on_menu(_scene: StoryScene) -> void:
		pass


func _wg_begin() -> void:
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(EnvironmentArt.active)
	_wg_wipe(WG_SCRATCH)
	DirAccess.make_dir_recursive_absolute(WG_SCRATCH)
	Storage.dir = WG_SCRATCH
	Game.window_override = Vector2i(400, 860)
	_wg_game = Game.new()
	_wg_scenes = []
	_wg_queued = []


func _wg_end() -> void:
	for n: Variant in _wg_queued:
		_wg_free_queued(n)
	_wg_queued = []
	for s: StoryScene in _wg_scenes:
		_wg_free_queued(s.world_fx)
		_wg_free_queued(s.particles)
		_wg_free_queued(s.popups)
		_wg_free_queued(s.root)
		if is_instance_valid(s.root):
			s.root.free()
	_wg_scenes = []
	_wg_game.input.override = null
	_wg_game.input.clear_pending()
	_wg_game.free()
	_wg_game = null
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	_wg_wipe(WG_SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wg_wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wg_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _wg_free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## A WgScene of 6.2's level, laid out w x h, its input emptied (the TS makes a fresh Input for each).
func _wg_scene(w: float = 216, h: float = 400) -> WgScene:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("6.2", "A prince on credit", "A TEST.", "ADAPTATION",
		func() -> Array: return [])
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = 6
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	chapter.raiders = []
	var sc: WgScene = WgScene.new(_wg_game, CampaignRules.new_campaign(), chapter, sub, WgHooks.new())
	sc.resize(w, h)
	_wg_game.input.clear_pending()
	_wg_game.input.override = null
	_wg_game.input.using_touch = false
	_wg_scenes.append(sc)
	return sc


static func _wg_step(game: MiniGame, ctx: StoryScene) -> void:
	game.time += WG_DT
	game.update(WG_DT, ctx)


## Steps until taps count again (the guard after a start or a change of phase).
static func _wg_settle(game: WordGames.WordGame, ctx: StoryScene) -> void:
	var k: int = 0
	while k < 60 and game.guard_t > 0:
		_wg_step(game, ctx)
		k += 1


## Lays the game out at w x h, starts it and waits out the guard after its start (STORY.CHOICE_GUARD).
static func _wg_start(game: WordGames.WordGame, ctx: StoryScene, w: float, h: float) -> WordGames.WordGame:
	game.layout(w, h)
	game.start(ctx)
	_wg_settle(game, ctx)
	return game


static func _wg_button(game: WordGames.WordGame, id: String) -> ButtonList.ListButton:
	for b: ButtonList.ListButton in game.buttons:
		if b.id == id:
			return b
	return null


static func _wg_tap(game: WordGames.WordGame, ctx: StoryScene, id: String) -> void:
	var b: ButtonList.ListButton = _wg_button(game, id)
	ctx.game.input.push_tap(b.x + b.w / 2, b.y + b.h / 2)
	_wg_step(game, ctx)
	_wg_settle(game, ctx)


static func _wg_ids(game: WordGames.WordGame) -> Array[String]:
	var out: Array[String] = []
	for b: ButtonList.ListButton in game.buttons:
		out.append(b.id)
	return out


static func _wg_rect(r: Depth.Rect) -> Array[float]:
	return [r.x, r.y, r.w, r.h]


## Every button on the screen under `top` (the HUD sideways, the paper upright) and 4 px above the bottom, none on another.
func _expect_fit(game: WordGames.WordGame, w: float, h: float, what: String, top: float = Sideways.SIDEWAYS_TOP) -> void:
	var bs: Array[ButtonList.ListButton] = game.buttons
	for b: ButtonList.ListButton in bs:
		check(inside(Depth.Rect.new(b.x, b.y, b.w, b.h), w, h - 4, top), "%s: %s at %s+%s" % [what, b.id, b.y, b.h])
	for i: int in bs.size():
		for j: int in range(i + 1, bs.size()):
			var a: ButtonList.ListButton = bs[i]
			var c: ButtonList.ListButton = bs[j]
			check(not overlap(Depth.Rect.new(a.x, a.y, a.w, a.h), Depth.Rect.new(c.x, c.y, c.w, c.h)), "%s: %s / %s" % [what, a.id, c.id])


## Every word in every slot together (4 x 4 x 4 letters), by taps: `each` sees each one.
func _every_letter(game: WordGames.LetterGame, ctx: StoryScene, each: Callable) -> void:
	for a: int in 4:
		for b: int in 4:
			for c: int in 4:
				each.call("words %d%d%d" % [a, b, c])
				_wg_tap(game, ctx, "slot2")
			_wg_tap(game, ctx, "slot1")
		_wg_tap(game, ctx, "slot0")


# describe('mini-games sideways: the word games fit the short screen')

func test_the_letter_every_wording_then_the_answer_from_rome_on_its_paper_each_sideways_size() -> void:
	_wg_begin()
	for v: Array in SIZES:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%d x %d" % [int(w), int(h)]
		var ctx: WgScene = _wg_scene(w, h)
		var game: WordGames.LetterGame = _wg_start(WordGames.LetterGame.new(), ctx, w, h) as WordGames.LetterGame
		var view: WordsView.LetterView = game.view as WordsView.LetterView
		var L: Sideways.LetterSideways = Sideways.letter_sideways(w, h)
		var col: Depth.Rect = L.col
		var each: Callable = func(what: String) -> void:
			for b: ButtonList.ListButton in game.buttons:
				check(b.x >= col.x, "%s %s: %s left of the column" % [at, what, b.id])
			_expect_fit(game, w, h, "%s %s" % [at, what])
			# No word runs out of the paper (a word longer than the line is not broken).
			check(view.text.text_width <= L.text_w, "%s %s: the letter %s wide" % [at, what, view.text.text_width])
		_every_letter(game, ctx, each)
		_wg_tap(game, ctx, "send")
		check_eq(_wg_ids(game), ["again", "accept"] as Array[String], at)
		_expect_fit(game, w, h, at + " answer")
		# The answer on a paper of its own in the column, over its buttons, the letter staying on the
		# left; on the smallest tablet, where they would run off the screen, across the table in the
		# letter's place (its text hidden), as upright. The game decides which.
		var papers: Array[Depth.Rect] = view._papers
		var across: bool = papers.size() == 1
		if w == 320:
			check(across, at + ": across")
		check_eq(papers.size(), 1 if across else 2, at)
		var answer: Depth.Rect = papers[papers.size() - 1]
		check(inside(answer, w, h), at + ": the answer's paper on the screen")
		check_eq(answer.h, view.answer.text_height + 8, at)
		for b: ButtonList.ListButton in game.buttons:
			check(b.y > answer.y + answer.h, "%s: %s under the answer" % [at, b.id])
		if across:
			check_eq([answer.x, answer.w], [8.0, w - 16], at)
			check_eq(view.text.visible, false, at)
		else:
			check_eq(_wg_rect(papers[0]), _wg_rect(L.paper), at)
			check_eq(answer.x, col.x, at)
			check_eq(view.text.visible, true, at)
		# WRITE IT AGAIN: the letter back on its paper, the buttons in the column.
		_wg_tap(game, ctx, "again")
		check_eq(view._papers.size(), 1, at)
		if view._papers.size() == 1:
			check_eq(_wg_rect(view._papers[0]), _wg_rect(L.paper), at)
		check_eq(view.text.visible, true, at)
		for b: ButtonList.ListButton in game.buttons:
			check(b.x >= col.x, "%s again: %s left of the column" % [at, b.id])
	_wg_end()


func _rumour_all_then_placed(w: float, h: float, touch: bool) -> void:
	var at: String = "%d x %d (%s)" % [int(w), int(h), "touch" if touch else "keys"]
	var ctx: WgScene = _wg_scene(w, h)
	var game: WordGames.RumourGame = WordGames.RumourGame.new()
	game.touch = touch
	_wg_start(game, ctx, w, h)
	for k: int in int(ceilf((6 * Config.STORY.RUMOUR.ARRIVE_EVERY) / WG_DT)) + 5:
		_wg_step(game, ctx)
	check_eq(game.buttons.size(), 6, at)
	_expect_fit(game, w, h, at + " all arrived")
	var view: WordsView.RumourView = game.view as WordsView.RumourView
	for k: int in 6:
		_wg_tap(game, ctx, str(k))
		var bs: Array[ButtonList.ListButton] = game.buttons
		check_eq(bs.size(), 5 - k, at)
		_expect_fit(game, w, h, "%s %d placed" % [at, k + 1])
		# The paper (as tall as the notes) ends above the pieces still to place, and on the screen.
		var paper: Depth.Rect = view.paper
		check(paper.y + paper.h <= h - 4, "%s %d placed: the paper on the screen" % [at, k + 1])
		for b: ButtonList.ListButton in bs:
			check(b.y > paper.y + paper.h, "%s %d placed: %s under the paper" % [at, k + 1, b.id])


func test_the_rumour_all_the_pieces_then_placed_one_by_one_each_sideways_size_keys_and_touch() -> void:
	_wg_begin()
	for v: Array in SIZES:
		for touch: bool in [false, true]:
			_rumour_all_then_placed(v[0], v[1], touch)
	_wg_end()


## A rumour's buttons as [x, y, w, h] by id.
static func _wg_rects(game: WordGames.WordGame) -> Dictionary:
	var out: Dictionary = {}
	for b: ButtonList.ListButton in game.buttons:
		out[b.id] = [b.x, b.y, b.w, b.h]
	return out


# Seeded: the pieces' order of arrival is the game's own (its rng), the same at every run. 55433
# is an order that once broke the test's own bookkeeping (a piece tapped before it was counted).
func test_the_rumour_a_piece_waiting_alone_keeps_its_place_when_the_next_arrives_each_sideways_size_and_seed() -> void:
	_wg_begin()
	for v: Array in SIZES:
		var w: float = v[0]
		var h: float = v[1]
		for seed_value: float in [1.0, 2.0, 3.0, 55433.0]:
			var at: String = "%d x %d, seed %d" % [int(w), int(h), int(seed_value)]
			var ctx: WgScene = _wg_scene(w, h)
			var game: WordGames.RumourGame = WordGames.RumourGame.new()
			game.touch = true
			game.layout(w, h)
			game.seed(seed_value)
			game.start(ctx)
			_wg_settle(game, ctx)
			var col: Sideways.Column = Sideways.rumour_sideways(w, h).cols[0]
			# Every piece seen: those already waiting too (one may be tapped before the loop records it).
			var arrived: Dictionary = {}
			for id: String in _wg_ids(game):
				arrived[id] = true
			var placed: int = 0
			var lone: int = 0
			var k: int = 0
			while k < int(ceilf((12 * Config.STORY.RUMOUR.ARRIVE_EVERY) / WG_DT)) and placed < 6:
				var next: ButtonList.ListButton = _wg_button(game, str(placed))
				if next != null:
					_wg_tap(game, ctx, next.id)
					placed += 1
				else:
					var before: Dictionary = _wg_rects(game)
					_wg_step(game, ctx)
					var after: Dictionary = _wg_rects(game)
					# An arrival moves none of the pieces already waiting: each keeps its place and width (its
					# row may grow to a taller newcomer), so a tap on it as it was drawn still finds it.
					if after.size() > before.size():
						for id: String in before:
							var r: Array = before[id]
							var now: Array = after[id]
							check_eq([now[0], now[1], now[2]], [r[0], r[1], r[2]], "%s: %s as %d wait" % [at, id, after.size()])
							check(float(now[3]) >= float(r[3]), "%s: %s as tall" % [at, id])
				var bs: Array[ButtonList.ListButton] = game.buttons
				for b: ButtonList.ListButton in bs:
					arrived[b.id] = true
				_expect_fit(game, w, h, "%s: %d placed, %d waiting" % [at, placed, bs.size()])
				# Alone with more to come: in its column, where the next will find it.
				if bs.size() == 1 and arrived.size() < 6:
					lone += 1
					check_eq([bs[0].x, bs[0].w], [col.x, col.w], at)
				k += 1
			check_eq(placed, 6, at)
			check(lone > 0, at + ": a piece waited alone")
	_wg_end()


func test_a_turned_screen_lays_the_buttons_out_again_and_back_as_they_were_upright() -> void:
	_wg_begin()
	var ctx: WgScene = _wg_scene()
	var game: WordGames.LetterGame = _wg_start(WordGames.LetterGame.new(), ctx, 216, 400) as WordGames.LetterGame
	var upright: Array = []
	for b: ButtonList.ListButton in game.buttons:
		upright.append([b.id, b.x, b.y, b.w, b.h])
	game.fit(430, 200)
	_expect_fit(game, 430, 200, "turned")
	_wg_tap(game, ctx, "slot0")
	game.fit(216, 400)
	_wg_tap(game, ctx, "slot0")
	_wg_tap(game, ctx, "slot0")
	_wg_tap(game, ctx, "slot0")
	var now: Array = []
	for b: ButtonList.ListButton in game.buttons:
		now.append([b.id, b.x, b.y, b.w, b.h])
	check_eq(now, upright)
	_wg_end()


# describe('mini-games upright: the word games fit a short screen')

func test_the_letter_every_wording_on_the_paper_over_its_buttons_then_the_answer_in_its_place_each_upright_size() -> void:
	_wg_begin()
	for v: Array in UPRIGHT:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%d x %d" % [int(w), int(h)]
		var ctx: WgScene = _wg_scene(w, h)
		var game: WordGames.LetterGame = _wg_start(WordGames.LetterGame.new(), ctx, w, h) as WordGames.LetterGame
		var view: WordsView.LetterView = game.view as WordsView.LetterView
		var each: Callable = func(what: String) -> void:
			_expect_fit(game, w, h, "%s %s" % [at, what], PAPER_TOP)
			var paper: Depth.Rect = view._papers[0]
			# The letter inside its paper (8 px of margin), the paper above the buttons.
			check_eq(paper.y, PAPER_TOP, "%s %s" % [at, what])
			check(PAPER_TOP + 8 + view.text.text_height <= paper.y + paper.h - 8, "%s %s: the letter inside" % [at, what])
			check(paper.y + paper.h < game.buttons[0].y, "%s %s: the paper above" % [at, what])
		_every_letter(game, ctx, each)
		_wg_tap(game, ctx, "send")
		check_eq(_wg_ids(game), ["again", "accept"] as Array[String], at)
		_expect_fit(game, w, h, at + " answer", PAPER_TOP)
		# The answer from Rome on the paper, in place of the letter; its buttons right under it.
		check_eq(view.answer.visible, true, at)
		check_eq(view.text.visible, false, at)
		var paper: Depth.Rect = view._papers[0]
		check(paper.h >= view.answer.text_height + 16, at + ": the answer inside")
		check_eq(game.buttons[0].y, paper.y + paper.h + 8, at)
		_wg_tap(game, ctx, "again")
		check_eq(view.text.visible, true, at)
		check_eq(view.answer.visible, false, at)
	_wg_end()


func test_the_rumour_all_six_pieces_under_the_paper_then_placed_one_by_one_then_the_whole_offer_each_upright_size() -> void:
	_wg_begin()
	for v: Array in UPRIGHT:
		var w: float = v[0]
		var h: float = v[1]
		for touch: bool in [false, true]:
			var at: String = "%d x %d (%s)" % [int(w), int(h), "touch" if touch else "keys"]
			var ctx: WgScene = _wg_scene(w, h)
			var game: WordGames.RumourGame = WordGames.RumourGame.new()
			game.touch = touch
			_wg_start(game, ctx, w, h)
			for k: int in int(ceilf((6 * Config.STORY.RUMOUR.ARRIVE_EVERY) / WG_DT)) + 5:
				_wg_step(game, ctx)
			check_eq(game.buttons.size(), 6, at)
			var view: WordsView.RumourView = game.view as WordsView.RumourView
			for k: int in 7:
				if k > 0:
					_wg_tap(game, ctx, str(k - 1))
				var bs: Array[ButtonList.ListButton] = game.buttons
				check_eq(bs.size(), 6 - k, at)
				_expect_fit(game, w, h, "%s %d placed" % [at, k], PAPER_TOP)
				var paper: Depth.Rect = view.paper
				check_eq(paper.y, PAPER_TOP, at)
				check(paper.y + paper.h <= h - 4, "%s %d placed: the paper on the screen" % [at, k])
				for b: ButtonList.ListButton in bs:
					check(b.y > paper.y + paper.h, "%s %d placed: %s" % [at, k, b.id])
	_wg_end()


func test_keeps_the_letter_where_it_always_was_on_a_tall_screen_the_pixel_lock_story_5_4_the_harness_s_200_x_430() -> void:
	_wg_begin()
	var ctx: WgScene = _wg_scene(200, 430)
	var game: WordGames.LetterGame = _wg_start(WordGames.LetterGame.new(), ctx, 200, 430) as WordGames.LetterGame
	var view: WordsView.LetterView = game.view as WordsView.LetterView
	var papers: Array = []
	for p: Depth.Rect in view._papers:
		papers.append(_wg_rect(p))
	check_eq(papers, [[8.0, 76.0, 184.0, 116.0]])
	var bs: Array = []
	for b: ButtonList.ListButton in game.buttons:
		bs.append([b.id, b.x, b.y, b.w, b.h])
	check_eq(bs, [["slot0", 16.0, 200.0, 168.0, 16.0], ["slot1", 16.0, 220.0, 168.0, 16.0], ["slot2", 16.0, 240.0, 168.0, 16.0],
		["send", 16.0, 266.0, 168.0, 26.0]])
	_wg_end()


# describe("6.2's end: the banner in the heading's place, above the paper, never over the offer")

## What 6.2 pays (ch6.ts): +3 clean, +2 rough.
const _OPTS: Dictionary = {"won": {"supervillained": 3.0}, "rough": {"supervillained": 2.0}}


## How many lines `text` takes wrapped at `max_w` px, 8 px a letter (the pixel font's word wrap).
static func _lines_at(text: String, max_w: float) -> int:
	var max_chars: int = floori(max_w / 8)
	var n: int = 1
	var line: String = ""
	for word: String in text.split(" "):
		var next: String = (line + " " + word) if line != "" else word
		if next.length() > max_chars and line != "":
			n += 1
			line = word
		else:
			line = next
	return n


## Upright, the foot of 6.2's HUD as StoryHud lays it out: its title at y 4, wrapped at w - 70; the
## objective 4 px under it (from y 6 + the title), wrapped at w - 78; 8-px lines 2 px apart.
static func _rumour_hud_foot(w: float) -> float:
	var block: Callable = func(n: int) -> float: return n * 8.0 + (n - 1) * 2.0
	return 6 + float(block.call(_lines_at("6.2 A PRINCE ON CREDIT", w - 70))) + 4 \
		+ float(block.call(_lines_at(WordGames.RumourGame.new().objective, w - 78)))


## The rumour played in the frame at w x h: every piece waited for, `slips` pieces tapped out of turn, then all six in
## order. [the step, the scene, its status] at the start of its end's hold.
func _play_to_the_end(w: float, h: float, slips: int) -> Array:
	var ctx: WgScene = _wg_scene(w, h)
	var st: MiniGame.MiniGameStep = MiniGame.mini(func() -> MiniGame: return WordGames.RumourGame.new(), _OPTS)
	st.start(ctx)
	_wg_queued.append(st.game.root)
	var status: Array = ["running"]
	var k: int = 0
	while k < 60 * 12 and st.game.buttons.size() < 6:
		status[0] = st.update(WG_DT, ctx)
		k += 1
	check_eq(st.game.buttons.size(), 6, "%d x %d: every piece" % [w, h])
	var tap_on: Callable = func(id: String) -> void:
		# A placement holds taps for CHOICE_GUARD while the list reflows: wait it out.
		var n: int = 0
		while n < 60 and (st.game as WordGames.WordGame).guard_t > 0:
			status[0] = st.update(WG_DT, ctx)
			n += 1
		var b: ButtonList.ListButton = _wg_button(st.game, id)
		ctx.game.input.push_tap(b.x + b.w / 2, b.y + b.h / 2)
		status[0] = st.update(WG_DT, ctx)
	# 0 is next: any other piece is out of turn.
	for n: int in range(1, slips + 1):
		tap_on.call(str(n))
	for n: int in 6:
		tap_on.call(str(n))
	check_eq(status[0], "running", "%d x %d: held" % [w, h])
	check(st.banner != null, "%d x %d: a banner" % [w, h])
	if st.banner != null:
		_wg_queued.append(st.banner)
	return [st, ctx, status[0]]


func _end_banner_at(w: float, h: float, slips: int) -> void:
	var at: String = "%d x %d, %d slips" % [w, h, slips]
	var played: Array = _play_to_the_end(w, h, slips)
	var st: MiniGame.MiniGameStep = played[0]
	var ctx: WgScene = played[1]
	var game: WordGames.RumourGame = st.game as WordGames.RumourGame
	var b: ResultBanner = st.banner
	if game == null or b == null:
		check(false, at + ": no game or no banner")
		return
	# Its own line alone, on one line: no sub-lines, a 20-px plate (banner_height of one 8-px line).
	var line: String = game.ending["rough"] if slips > 0 else game.ending["won"]
	check_eq(line, "IN ORDER, AT LAST" if slips > 0 else "THE WHOLE OFFER", at)
	check(line.length() * 8 <= ResultBanner.banner_text_width(w), at + ": one line")
	check_eq(b.tone, "rough" if slips > 0 else "won", at)
	check_eq(b.sub_text, "", at)
	var r: Depth.Rect = b.rect
	check_eq(r.h, ResultBanner.banner_height(8), at)
	check(r.x >= 0, at + ": left")
	check(r.x + r.w <= w, at + ": right")
	# Above the notes, never over them.
	var v: WordsView.RumourView = game.view as WordsView.RumourView
	check_eq(v.notes_top, v.paper.y + 8, at)
	check(r.y + r.h <= v.notes_top - 2, at + ": above the notes")
	if h > w:
		# Clear of a story notice rising from the notes' first line, and under the HUD's title,
		# objective (its shadow) and meters.
		check(r.y + r.h <= NoticeStack.UPRIGHT_NOTICE_TOP - 6, at + ": clear of a notice")
		check(r.y > _rumour_hud_foot(w), at + ": under the HUD")
		check(r.y > StoryHudLayout.SIDEWAYS_HUD.METERS_BOTTOM, at + ": under the meters")
	else:
		check_eq(r.y, Sideways.SIDEWAYS_TOP, at)
	# The heading (and the red line) gone: nothing shows through the plate.
	check_eq(v.head.visible, false, at)
	check_eq(v.wrong_line.visible, false, at)
	# Nothing applied during the hold (no meter notice over the paper), then the reward once.
	check_eq(ctx.applied, [], at)
	var status: String = "running"
	var k: int = 0
	while k < int(ceilf(Config.STORY.MINI.OUTRO / WG_DT)) + 2 and status == "running":
		status = st.update(WG_DT, ctx)
		k += 1
	check_eq(status, "done", at)
	check_eq(ctx.applied, [_OPTS["rough"] if slips > 0 else _OPTS["won"]], at)
	st.stop(ctx)
	check_eq(ctx.applied.size(), 1, at)


func test_6_2s_end_on_one_line_over_the_headings_place_paid_when_the_hold_is_over_at_every_size_with_0_and_2_slips() -> void:
	_wg_begin()
	var sizes: Array = SIZES + UPRIGHT + [[180.0, 291.0], [187.0, 302.0], [200.0, 430.0], [216.0, 400.0], [270.0, 643.0]]
	for v: Array in sizes:
		for slips: int in [0, 2]:
			_end_banner_at(v[0], v[1], slips)
	_wg_end()


func test_turned_during_the_hold_the_banner_follows_the_paper_upright_58_to_78_sideways_52_to_72() -> void:
	_wg_begin()
	var played: Array = _play_to_the_end(216, 400, 0)
	var st: MiniGame.MiniGameStep = played[0]
	var ctx: WgScene = played[1]
	check_eq([st.banner.rect.y, st.banner.rect.h], [58.0, 20.0])
	st.resize(430, 200, ctx)
	check_eq([st.banner.rect.y, st.banner.rect.h], [Sideways.SIDEWAYS_TOP, 20.0])
	var v: WordsView.RumourView = st.game.view as WordsView.RumourView
	check_eq(v.notes_top, Sideways.SIDEWAYS_TOP + 22)
	check_eq(v.head.visible, false)
	st.resize(216, 400, ctx)
	check_eq(st.banner.rect.y, 58.0)
	st.stop(ctx)
	_wg_end()
