## Port of src/systems/greenZone/tipQueue.ts
## The Green Zone walk's one-time tips (PEE TO CLEAN IT!, POOP IN A BUSH!...) on the attack
## banner's hint line (ui/hud/attack_banner.gd): one at a time, in the order they came, each for
## `show` seconds, with `gap` seconds of empty line between two (so a new tip reads as new).
##
## While `held` (the banner has the line for the attack: its title, its hint, ZONE SAVED!) no tip
## shows and none counts down; a tip the hold cut short shows again, whole, once it is over.
## So a tip is never replaced by the next one, nor spent out of sight.
##
## (`update` returns the tip as a String, or null for none: a pushed "" is a tip, as in the TS, so the empty String
## cannot stand for null (the precedent of JsUrl.search_param). The TS's private members get a leading underscore:
## `_waiting`, `_current` (a String or null), `_left`, `_gap_left`, and the constructor's `show` and `gap` are `_show`
## and `_gap`.)
class_name TipQueue
extends RefCounted

## Seconds below which a countdown is over (sixtieths of a second do not add up to 3 exactly).
const DONE: float = 1e-6

var _waiting: Array[String] = []
## A String, or null.
var _current: Variant = null
var _left: float = 0.0
var _gap_left: float = 0.0
var _show: float
var _gap: float

func _init(p_show: float, p_gap: float) -> void:
	_show = p_show
	_gap = p_gap

## Tips waiting for the line, the one on it included.
var pending: int:
	get:
		return _waiting.size() + (0 if _current == null else 1)

func push(text: String) -> void:
	_waiting.push_back(text)

## Advances the queue by `dt`; returns the tip to show now (null: none).
func update(dt: float, held: bool) -> Variant:
	if held:
		if _current != null:
			_left = _show
		return null
	if _current == null:
		if _gap_left > DONE:
			_gap_left -= dt
			return null
		# const next = this.waiting.shift(); (undefined when the queue is empty)
		if _waiting.is_empty():
			return null
		var next: String = _waiting.pop_front()
		_current = next
		_left = _show
	var text: String = _current
	_left -= dt
	if _left <= DONE:
		_current = null
		_gap_left = _gap
	return text
