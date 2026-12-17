## Port of src/ui/minigames/wordsLayout.ts
## The word games upright (a view taller than wide: 216 x 400 and more on most phones, down to
## about 192 x 310 on a short window, an upright tablet or a desktop browser): pure geometry from
## the screen's size and the measured heights of the texts and buttons, read by the views in
## words_view.gd (godot/tests/unit/test_minigames_sideways.gd). Sideways they are laid out by sideways.gd.
##
## (A module with no class: `class_name WordsLayout`, its functions static. A Rect is `Depth.Rect`. The interface Gaps
## is the inner class `WordsLayout.Gaps` (below, between, lead); LetterUpright and RumourUpright are inner classes of
## the same names, their keys in snake_case (`text_x`, `text_y`, `body_x`, `body_y`). Renamed (GDScript names): every
## function in snake_case (`letterUpright` is `letter_upright`, `rumourUpright` `rumour_upright`); the module's
## private `PAD`, `EDGE`, `LETTER_PAPER_H`, `GAPS`, `stack`, `stackHeight` are `_PAD`, `_EDGE`, `_LETTER_PAPER_H`,
## `_GAPS` (a static var: a const cannot hold objects), `_stack`, `_stack_height`. stack's `map` with its running `y`
## and stackHeight's `reduce` (from 0) are loops in the same order. `Math.max`/`Math.min` are JsMath's: a NaN view
## reaches them.)
class_name WordsLayout
extends RefCounted

## Where the paper starts upright: under the story HUD's title and objective.
const WORDS_PAPER_TOP: float = 76
## The paper's margin around its text.
const _PAD: float = 8
## Kept free under the last button, at the bottom of the screen.
const _EDGE: float = 4
## The letter's paper, while the screen has room for it: as tall as it always was (its buttons at y 200).
const _LETTER_PAPER_H: float = 116


## The gaps of a column of buttons under a paper: from the paper, between buttons, and before the last.
class Gaps extends RefCounted:
	var below: float
	var between: float
	var lead: float

	func _init(p_below: float = 0.0, p_between: float = 0.0, p_lead: float = 0.0) -> void:
		below = p_below
		between = p_between
		lead = p_lead


## The usual gaps, then the closed ones a short screen gets when the usual ones do not fit.
static var _GAPS: Array[Gaps] = [
	Gaps.new(8.0, 4.0, 6.0),
	Gaps.new(4.0, 2.0, 0.0),
]


## A column of buttons `heights` tall from `y`, `g` apart: each one's y.
static func _stack(heights: Array[float], y: float, g: Gaps, lead: bool) -> Array[float]:
	var out: Array[float] = []
	for k: int in heights.size():
		var bh: float = heights[k]
		if lead and k == heights.size() - 1 and k > 0:
			y += g.lead
		var at: float = y
		y += bh + g.between
		out.push_back(at)
	return out


## How tall that column stands.
static func _stack_height(heights: Array[float], g: Gaps, lead: bool) -> float:
	if heights.size() == 0:
		return 0.0
	var sum: float = 0.0
	for b: float in heights:
		sum = sum + b
	return sum + g.between * (heights.size() - 1) + (g.lead if lead and heights.size() > 1 else 0.0)


class LetterUpright extends RefCounted:
	## The paper: the letter on it, or the answer from Rome in its place.
	var paper: Depth.Rect
	## Where its text starts.
	var text_x: float
	var text_y: float
	## Each button's y, top to bottom (x 16, w - 32 wide: ButtonList.add_row).
	var rows: Array[float]


## The barons' letter upright: the paper across the screen under the HUD, its text `text_h` tall
## (the letter, or the answer from Rome in its place), then the buttons (`heights`, top to bottom)
## in a column under it; `lead`: the last one (READ IT ALOUD AND SEND IT) a little further down.
## The paper keeps its 116 px, and the buttons their y of 200, while the screen has room for them;
## it grows with a longer text (the answer); on a short screen the buttons come up under the text,
## closer together if they must, the last one ending 4 px above the bottom.
static func letter_upright(w: float, h: float, text_h: float, heights: Array[float], lead: bool) -> LetterUpright:
	var top: float = WORDS_PAPER_TOP
	var text_bottom: float = top + text_h + _PAD * 2
	var rows: Array[float] = []
	var paper_h: float = 0.0
	for g: Gaps in _GAPS:
		var tall: float = WordsLayout._stack_height(heights, g, lead)
		var y: float = JsMath.max(text_bottom + g.below, JsMath.min(top + _LETTER_PAPER_H + g.below, h - _EDGE - tall))
		rows = WordsLayout._stack(heights, y, g, lead)
		paper_h = y - g.below - top
		if y + tall <= h - _EDGE:
			break
	var out: LetterUpright = LetterUpright.new()
	out.paper = Depth.Rect.new(8.0, top, w - 16.0, paper_h)
	out.text_x = 16.0
	out.text_y = top + _PAD
	out.rows = rows
	return out


class RumourUpright extends RefCounted:
	## The paper: as tall as the notes on it.
	var paper: Depth.Rect
	var body_x: float
	var body_y: float
	## The pieces still to place, in a column under the paper: each one's y (x 10, w - 20 wide: RumourView).
	var pieces: Array[float]


## The rumour upright: the paper across the screen under the HUD, as tall as its notes (`body_h`),
## then the pieces still to place (`heights`, in the order they arrived) in a column right under
## it, 4 px apart, or 2 on a screen too short for that.
static func rumour_upright(w: float, h: float, body_h: float, heights: Array[float]) -> RumourUpright:
	var top: float = WORDS_PAPER_TOP
	var paper: Depth.Rect = Depth.Rect.new(8.0, top, w - 16.0, body_h + _PAD * 2)
	var bottom: float = top + paper.h
	var pieces: Array[float] = []
	for between: float in [4.0, 2.0] as Array[float]:
		var g: Gaps = Gaps.new(between, between, 0.0)
		pieces = WordsLayout._stack(heights, bottom + g.below, g, false)
		if bottom + g.below + WordsLayout._stack_height(heights, g, false) <= h - _EDGE:
			break
	var out: RumourUpright = RumourUpright.new()
	out.paper = paper
	out.body_x = 16.0
	out.body_y = top + _PAD
	out.pieces = pieces
	return out
