## Port of tests/levelEndSideways.test.ts
extends TestCase
## Every it() of tests/levelEndSideways.test.ts (LevelEndLayout.level_end_sideways, godot/src/ui/screens/
## level_end_layout.gd), and the same function over a grid of views and widths against the TS (fixture
## walk_overlays/level_end_sideways, scripts/godot/dump/walk_overlays.dump.ts, made in the harness's Chromium): only
## + - * /, floor, Math.round and Math.max/min make these numbers, so every one is exact (check_bits). The Level End
## screen laid out with it (and its runs) is checked against the TS in test_walk_overlays.gd.

## Phones and tablets held sideways (logical px, compute_viewport with LANDSCAPE).
const SIDEWAYS_VIEWS: Array[Array] = [
	[430.0, 200.0],
	[457.0, 206.0],
	[480.0, 216.0],
	[523.0, 235.0],
	[341.0, 211.0],
	[337.0, 209.0],
	[320.0, 198.0],
]

## LEVEL 1 COMPLETE (16 characters of 8 px), on two lines COMPLETE (8); a star at scale 2.
const SUB_W: float = 16 * 8
const SUB_SPLIT_W: float = 8 * 8
const STAR_W: float = 22

# --- describe('level end held sideways') -------------------------------------------------------------------------------

func test_the_left_column_and_the_figures_never_meet_and_both_keep_in_from_the_edge() -> void:
	for v: Array in SIDEWAYS_VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var lay: LevelEndLayout.LevelEndSideways = LevelEndLayout.level_end_sideways(w, h, SUB_W, SUB_SPLIT_W, STAR_W)
		var at: String = "%dx%d" % [int(w), int(h)]
		# The left column's widest line: the subtitle as laid out, or the row of stars.
		var sub_w: float = SUB_SPLIT_W if lay.split_subtitle else SUB_W
		var left_w: float = JsMath.max(sub_w, 4 * lay.star_step + STAR_W)
		check_bits(lay.left_w, left_w, at)
		# The full margin where the columns fit in it; a narrower one on a small tablet.
		var inset: float = lay.inset
		check([LevelEndLayout.LEVEL_END_SIDEWAYS_INSET, LevelEndLayout.LEVEL_END_SIDEWAYS_MIN_INSET].has(inset),
			"%s: the inset %s is one of the two" % [at, inset])
		check(lay.lx - left_w / 2 >= inset, "%s: the left column keeps in from the edge" % at)
		check(lay.lx + left_w / 2 <= lay.tx - LevelEndLayout.LEVEL_END_COLUMN_GAP, "%s: the columns never meet" % at)
		check(lay.tx + LevelEndLayout.LEVEL_END_FIGURES_W <= w - inset, "%s: the figures keep in from the edge" % at)
		# Stars never touch.
		check(lay.star_step > STAR_W, "%s: the stars never touch" % at)


func test_phones_keep_the_full_column_and_margin_the_subtitle_on_one_line_the_stars_at_their_own_spacing() -> void:
	for v: Array in SIDEWAYS_VIEWS.slice(0, 5):
		var w: float = v[0]
		var h: float = v[1]
		var lay: LevelEndLayout.LevelEndSideways = LevelEndLayout.level_end_sideways(w, h, SUB_W, SUB_SPLIT_W, STAR_W)
		var at: String = "%dx%d" % [int(w), int(h)]
		check_bits(lay.inset, LevelEndLayout.LEVEL_END_SIDEWAYS_INSET, at)
		check_eq(lay.split_subtitle, false, at)
		check_bits(lay.star_step, LevelEndLayout.LEVEL_END_STAR_STEP, at)


func test_a_small_tablet_320_x_198_narrows_the_column_instead_of_covering_the_figures() -> void:
	var lay: LevelEndLayout.LevelEndSideways = LevelEndLayout.level_end_sideways(320, 198, SUB_W, SUB_SPLIT_W, STAR_W)
	check_eq(lay.split_subtitle, true, "the subtitle on two lines")
	check(lay.star_step < LevelEndLayout.LEVEL_END_STAR_STEP, "the stars closer")

# --- Godot-only: the same function over a grid, against the TS -----------------------------------------------------

func test_level_end_sideways_over_a_grid_of_views_against_the_ts() -> void:
	var f: Dictionary = Fixtures.load("walk_overlays/level_end_sideways")
	var ws: Array = f["ws"]
	var hs: Array = f["hs"]
	var count: int = 0
	var bad: int = 0
	var splits: int = 0
	var narrow: int = 0
	for c: Dictionary in f["cases"]:
		var sub: Array = c["sub"]
		var out: Array = c["out"]
		var k: int = 0
		for w: float in ws:
			for h: float in hs:
				var want: Array = out[k]
				k += 1
				count += 1
				var lay: LevelEndLayout.LevelEndSideways = LevelEndLayout.level_end_sideways(w, h, sub[0], sub[1], sub[2])
				var got: Array = [lay.left, lay.top, lay.bw, lay.bh, lay.lx, lay.tx, lay.star_step, lay.split_subtitle,
					lay.left_w, lay.inset]
				var same: bool = true
				for i: int in got.size():
					if i == 7:
						same = same and got[i] == want[i]
					else:
						same = same and JsNumber.raw(float(got[i])) == JsNumber.raw(float(want[i]))
				if bool(want[7]):
					splits += 1
				if float(want[9]) == LevelEndLayout.LEVEL_END_SIDEWAYS_MIN_INSET:
					narrow += 1
				if not same:
					bad += 1
					if bad <= 5:
						check_eq(str(got), str(want), "at %s x %s, sub %s" % [w, h, str(sub)])
		check_eq(k, out.size(), "every case of sub %s" % str(sub))
	check_eq(bad, 0, "of %d" % count)
	check(count > 10000, "only %d cases" % count)
	check(splits > 0 and narrow >= splits, "the grid reaches the narrow margin (%d) and the split subtitle (%d)" % [narrow,
		splits])
