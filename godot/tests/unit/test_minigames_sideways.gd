## Port of tests/minigamesSideways.test.ts
extends TestCase
## Phase 07 (ui/minigames/sideways.gd): the describe "mini-games sideways: geometry", whole (its it()s generated per
## view are loops over the TS's SIZES inside one test each, the view in each message), and, Godot-only, every function
## and constant of sideways.gd over grids of views against the TS (fixtures story_layout/views, consts, rhythm, ladders,
## bridge_boat, small, fns; scripts/godot/dump/story_layout.dump.ts): + - * /, floor, ceil, Math.round, min and max
## make these numbers, so every one is exact (check_bits).
## Coming with their phases (the rest of the TS file: the word games, story/minigames/words.ts, the result banner,
## ui/minigames/resultBanner.ts): phase 11's "mini-games sideways: the word games fit the short screen" (the letter and
## the rumour per view and input, the rumour's seeds, "a turned screen lays the buttons out again"), "mini-games
## upright: the word games fit a short screen" and "6.2's end: the banner in the heading's place, above the paper,
## never over the offer".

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
