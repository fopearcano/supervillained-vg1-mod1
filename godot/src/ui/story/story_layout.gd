## Port of src/ui/story/storyLayout.ts
## Where the story's in-scene UI goes on a view held sideways (wider than tall: a phone turned
## with OPTIONS > LANDSCAPE on). Pure rules, tested in godot/tests/unit/test_story_landscape.gd. Upright, the
## dialogue box, its choices and the cards keep the layout they always had (dialogue_box.gd,
## card_layer.gd): these rules apply only when `Display.is_landscape(w, h)`.
##
## Sideways the view is about 200 px high: the dialogue box keeps to the bottom quarter (narrower
## than the view, centred, a smaller least height), its choices go two by two above it instead of
## one under the other, and the cards sit in the middle of the view, under the HUD.
##
## (A module with no class: `class_name StoryLayout`, its functions static. The `as const` objects SIDEWAYS_DIALOGUE
## and SIDEWAYS_CARD are inner classes of constants (as config.gd writes the TS config's objects); sidewaysBox's
## `{ x, w }` is the inner class `StoryLayout.SidewaysBox`, the interface ChoiceCell the inner class
## `StoryLayout.ChoiceCell`. Numbers are floats, counts and indices too (`k % c` is JsMath.rem). Renamed (GDScript
## names): `sidewaysBox`, `sidewaysBoxHeight`, `choiceCells`, `gridStep`, `cardBigScale` are the statics
## `sideways_box`, `sideways_box_height`, `choice_cells`, `grid_step`, `card_big_scale`; `dir` is a String ('up',
## 'down', 'left' or 'right').)
class_name StoryLayout
extends RefCounted

## The dialogue box sideways (px).
class SIDEWAYS_DIALOGUE:
	## Widest box: centred on a wider view (about 42 letters a line beside the portrait).
	const MAX_W: float = 400
	## Off the bottom edge (upright: STORY.DIALOGUE_BOX.BOTTOM).
	const BOTTOM: float = 4
	## Least height: the 40-px portrait and a margin (upright: STORY.DIALOGUE_BOX.MIN_H).
	const MIN_H: float = 48
	## The speaker's name and the portrait below the box's top edge, then the line.
	const NAME_TOP: float = 5
	const PORTRAIT_TOP: float = 4
	const TEXT_TOP: float = 16
	## Box height over the line's: the name above it, room for the '>' below it.
	const PAD: float = 28
	## Gap between the choices and the box, and between two choices.
	const CHOICE_GAP: float = 4
	## Choices side by side (an odd last one spans the row).
	const CHOICE_COLUMNS: float = 2


## sidewaysBox's `{ x, w }`.
class SidewaysBox extends RefCounted:
	var x: float
	var w: float

	func _init(p_x: float = 0.0, p_w: float = 0.0) -> void:
		x = p_x
		w = p_w


## The box's left edge and width, centred on a view `w` px wide: at most MAX_W, 3 px off each side.
static func sideways_box(w: float) -> SidewaysBox:
	var bw: float = JsMath.max(0.0, JsMath.min(w - 6.0, SIDEWAYS_DIALOGUE.MAX_W))
	return SidewaysBox.new(JsMath.round((w - bw) / 2.0), bw)


## The box's height for a line `text_height` px high.
static func sideways_box_height(text_height: float) -> float:
	return JsMath.max(SIDEWAYS_DIALOGUE.MIN_H, text_height + SIDEWAYS_DIALOGUE.PAD)


## One choice's cell: its column's left edge and width, and its row.
class ChoiceCell extends RefCounted:
	var x: float
	var w: float
	var row: float

	func _init(p_x: float = 0.0, p_w: float = 0.0, p_row: float = 0.0) -> void:
		x = p_x
		w = p_w
		row = p_row


## `n` choices in `cols` columns across `w` px from `x`, `gap` px apart, filled row by row (reading
## order); a last choice alone in its row spans the whole row.
static func choice_cells(n: float, cols: float, x: float, w: float, gap: float) -> Array[ChoiceCell]:
	var c: float = JsMath.max(1.0, JsMath.min(cols, n))
	var col_w: float = floorf((w - (c - 1.0) * gap) / c)
	var cells: Array[ChoiceCell] = []
	var k: float = 0.0
	while k < n:
		var row: float = floorf(k / c)
		var col: float = JsMath.rem(k, c)
		var alone: bool = col == 0.0 and k == n - 1.0
		cells.push_back(ChoiceCell.new(x, w, row) if alone
			else ChoiceCell.new(x + col * (col_w + gap), w - col * (col_w + gap) if col == c - 1.0 else col_w, row))
		k += 1.0
	return cells


## The keyboard's next choice in a grid of `n` choices in `cols` columns (choice_cells): left / right
## step through them in reading order, up / down move a row in the same column, both wrapping
## round. A last choice alone in its row counts as its first column.
static func grid_step(k: float, n: float, cols: float, dir: String) -> float:
	if n <= 0.0:
		return 0.0
	if dir == "left":
		return JsMath.rem(k + n - 1.0, n)
	if dir == "right":
		return JsMath.rem(k + 1.0, n)
	var c: float = JsMath.max(1.0, JsMath.min(cols, n))
	var col: float = JsMath.rem(k, c)
	var last_row: float = floorf((n - 1.0) / c)
	var row: float = floorf(k / c)
	if dir == "down":
		if row == last_row:
			return col
		return JsMath.min(n - 1.0, k + c)
	if row == 0.0:
		return JsMath.min(n - 1.0, last_row * c + col)
	return k - c


## The card's big text at double size: upright only when every line has 12 glyphs or fewer (the
## classic rule for a 216-px screen); sideways when every line fits the view's width (less 12 px)
## at 16 px a glyph.
static func card_big_scale(longest: float, w: float, h: float) -> float:
	if Display.is_landscape(w, h):
		return 2.0 if longest * 16.0 <= w - 12.0 else 1.0
	return 2.0 if longest <= 12.0 else 1.0


## The cards sideways: the small text's widest line (px, about 42 letters), the block's centre and
## TAP's place (shares of the view's height). The centre is below the middle: the story HUD, and
## the notices under it, keep the top quarter (upright the centre is 0.42, TAP 0.82).
class SIDEWAYS_CARD:
	const SMALL_MAX_W: float = 340
	const CENTRE: float = 0.55
	const TAP: float = 0.86
