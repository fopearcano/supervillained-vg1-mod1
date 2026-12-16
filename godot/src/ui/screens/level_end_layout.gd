## Port of src/ui/screens/levelEndLayout.ts
## The level end's sideways columns (pure, tested in godot/tests/unit/test_level_end_sideways.gd): the title,
## LEVEL N COMPLETE and the stars on the left, the walk's figures on the right.
##
## The TS interface `LevelEndSideways` is the inner class `LevelEndLayout.LevelEndSideways` (its keys in snake_case:
## `star_step`, `split_subtitle`, `left_w`). Renamed (GDScript names): `levelEndSideways` is the static
## `LevelEndLayout.level_end_sideways`; the constants keep their TS names.
class_name LevelEndLayout
extends RefCounted

## The contents keep this far in from the view's edge (px: the panel's inset plus its margin).
const LEVEL_END_SIDEWAYS_INSET: float = 2 + 8
## Where even then the columns would meet (a small tablet), the margin gives up to this (px).
const LEVEL_END_SIDEWAYS_MIN_INSET: float = 2 + 4
## The room between the left column and the figures (px).
const LEVEL_END_COLUMN_GAP: float = 8
## The figures' column: 23 characters of 8 px.
const LEVEL_END_FIGURES_W: float = 23 * 8
## The stars' own spacing (px, centre to centre), as upright.
const LEVEL_END_STAR_STEP: float = 26


## Where the two columns go (the TS interface `LevelEndSideways`).
class LevelEndSideways:
	extends RefCounted
	## The contents' box (at most 420 x 190, in the middle of the view).
	var left: float
	var top: float
	var bw: float
	var bh: float
	## The left column's centre.
	var lx: float
	## The figures' left edge.
	var tx: float
	## The stars' spacing (closer than LEVEL_END_STAR_STEP where the column is narrow).
	var star_step: float
	## LEVEL N COMPLETE on two lines (a narrow left column).
	var split_subtitle: bool
	## The left column's widest line, as laid out.
	var left_w: float
	## The margin the contents keep from the view's edge (LEVEL_END_SIDEWAYS_INSET or _MIN_INSET).
	var inset: float

	func _init(p_left: float, p_top: float, p_bw: float, p_bh: float, p_lx: float, p_tx: float, p_star_step: float,
			p_split_subtitle: bool, p_left_w: float, p_inset: float) -> void:
		left = p_left
		top = p_top
		bw = p_bw
		bh = p_bh
		lx = p_lx
		tx = p_tx
		star_step = p_star_step
		split_subtitle = p_split_subtitle
		left_w = p_left_w
		inset = p_inset


## Where the two columns go on a `w` x `h` view held sideways. `subtitle_w`: LEVEL N COMPLETE on
## one line, `subtitle_split_w` on two; `star_w`: one star's width. The left column sits in the middle
## of the room the figures leave; where its widest line would come too near the edge, both columns
## go against the inset; where even then the two would meet (a small tablet), the margin narrows
## and so does the left column: the subtitle on two lines, the stars closer.
static func level_end_sideways(w: float, h: float, subtitle_w: float, subtitle_split_w: float,
		star_w: float) -> LevelEndSideways:
	var text_w: float = LEVEL_END_FIGURES_W
	var gap: float = LEVEL_END_COLUMN_GAP
	var inset: float = LEVEL_END_SIDEWAYS_INSET
	var bw: float = JsMath.min(w - 8, 420)
	var bh: float = JsMath.min(h - 8, 190)
	var top: float = JsMath.max(4, JsMath.round(h / 2 - bh / 2))
	var left: float = JsMath.round(w / 2 - bw / 2)
	var stars_w: Callable = func(step: float) -> float: return 4 * step + star_w
	var star_step: float = LEVEL_END_STAR_STEP
	var split_subtitle: bool = false
	var left_w: float = JsMath.max(subtitle_w, stars_w.call(star_step))
	var tx: float = left + bw - 8 - text_w
	var lx: float = JsMath.round(left + (tx - gap - left) / 2)
	if lx - left_w / 2 < inset:
		# Too near the edge (a tablet): both columns against the inset.
		tx = JsMath.max(tx, w - inset - text_w)
		var room: float = tx - gap - inset
		if left_w > room:
			# Still too wide for the room left: a narrower margin, the subtitle on two lines, the
			# stars closer.
			inset = LEVEL_END_SIDEWAYS_MIN_INSET
			tx = JsMath.max(tx, w - inset - text_w)
			var narrow: float = tx - gap - inset
			split_subtitle = subtitle_w > narrow
			star_step = JsMath.min(LEVEL_END_STAR_STEP, floorf((narrow - star_w) / 4))
			left_w = JsMath.max(subtitle_split_w if split_subtitle else subtitle_w, stars_w.call(star_step))
			lx = JsMath.round(inset + narrow / 2)
		else:
			lx = JsMath.round(inset + left_w / 2)
	return LevelEndSideways.new(left, top, bw, bh, lx, tx, star_step, split_subtitle, left_w, inset)
