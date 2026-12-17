## Port of src/systems/story/rumour.ts
## 6.2, the rumour of young Alexios's offer, pure (the game: story/minigames/words.gd WordGames.RumourGame;
## tested in godot/tests/unit/test_word_rules.gd). The offer reaches Zampano from the council tent in pieces,
## garbled, in a shuffled order: the first at once, then one every `every` seconds. He places them
## in the order they happened (piece k is the k-th of the offer); a piece picked out of turn came
## later and is refused, and counted as a slip (`mistakes`), once for as long as the same piece is
## the next to place: a double tap, or a second tap on the blinking piece, costs nothing more. A
## piece that has not arrived, or is placed already, is no slip. The offer is whole once every
## piece is placed. It cannot be lost; its slips say how cleanly it was won (the game's tally).
##
## Godot: the TS interface RumourState is the inner class `RumourState` (`arriveT` is `arrive_t`; every number a float,
## the pieces too); `rnd: () => number` is a Callable taking nothing and giving a float in [0, 1) (a Rng's `next`, the
## MiniGame's bound `rng`), drawn once a swap, from the last index. `includes` is JS's (SameValueZero: `_includes`),
## `slice(0, end)`'s end JS's (`_slice_end`); `s.tried.length = 0` is `clear()`.
class_name Rumour
extends RefCounted


class RumourState:
	extends RefCounted
	## The pieces in the order they arrive: 0..n-1 shuffled.
	var order: Array[float] = []
	## The pieces placed, in the offer's order (0, 1, 2...).
	var placed: Array[float] = []
	## How many pieces have arrived (the first `arrived` of `order`).
	var arrived: float = 0.0
	## Seconds to the next piece.
	var arrive_t: float = 0.0
	## Pieces picked out of turn (slips): each counted once while the same piece is the next to place.
	var mistakes: float = 0.0
	## The pieces already counted as slips while the same piece is the next to place.
	var tried: Array[float] = []


## 0..n-1 shuffled by `rnd` (Fisher-Yates from the last index: one draw a swap, n - 1 in all).
static func shuffled(n: float, rnd: Callable) -> Array[float]:
	# Array.from({ length: n }, (_, k) => k)
	var idx: Array[float] = []
	for k: int in _length(n):
		idx.append(float(k))
	for k: int in range(idx.size() - 1, 0, -1):
		var j: int = floori(float(rnd.call()) * (k + 1))
		# [idx[k], idx[j]] = [idx[j]!, idx[k]!]
		var at_j: float = idx[j]
		var at_k: float = idx[k]
		idx[k] = at_j
		idx[j] = at_k
	return idx


## An offer of `n` pieces, none arrived yet; the first comes at the first step.
static func new_rumour(n: float, rnd: Callable) -> RumourState:
	var s: RumourState = RumourState.new()
	s.order = shuffled(n, rnd)
	s.placed = []
	s.arrived = 0.0
	s.arrive_t = 0.0
	s.mistakes = 0.0
	s.tried = []
	return s


## `dt` seconds pass: true if a piece arrives in this step (the first at once, then one every `every` s).
static func rumour_tick(s: RumourState, dt: float, every: float) -> bool:
	s.arrive_t -= dt
	if s.arrived >= s.order.size() or s.arrive_t > 0.0:
		return false
	s.arrive_t = every
	s.arrived += 1.0
	return true


## The pieces that have arrived and wait to be placed, in the order they arrived.
static func rumour_waiting(s: RumourState) -> Array[float]:
	var out: Array[float] = []
	# s.order.slice(0, s.arrived).filter((k) => !s.placed.includes(k))
	for k: float in s.order.slice(0, _slice_end(s.arrived, s.order.size())):
		if not _includes(s.placed, k):
			out.append(k)
	return out


## The piece that comes next in the offer.
static func rumour_next(s: RumourState) -> float:
	return float(s.placed.size())


## Piece `k` picked: placed if it is the next one (true); refused if it came later, or has not
## arrived (false). A waiting piece refused is a slip, counted once while the same piece is next.
static func rumour_place(s: RumourState, k: float) -> bool:
	var waiting: bool = _includes(rumour_waiting(s), k)
	if k != rumour_next(s) or not waiting:
		if waiting and not _includes(s.tried, k):
			s.tried.append(k)
			s.mistakes += 1.0
		return false
	s.placed.append(k)
	s.tried.clear()
	return true


## Every piece placed: the whole offer, in order.
static func rumour_done(s: RumourState) -> bool:
	return s.order.size() > 0 and s.placed.size() == s.order.size()


# --- Godot-only helpers (JS semantics) ---------------------------------------------------------------------------------

## `Array.from({ length })`'s ToLength of a count: whole, at least 0.
static func _length(x: float) -> int:
	if not (x > 0.0):
		return 0
	return int(floorf(x))


## `slice(0, end)`'s end over `n` items: ToIntegerOrInfinity (NaN is 0, a fraction cut toward 0), counted from the end
## below 0, clamped to 0..n.
static func _slice_end(x: float, n: int) -> int:
	if is_nan(x):
		return 0
	var e: float = x if is_inf(x) else (floorf(x) if x >= 0.0 else ceilf(x))
	if e < 0.0:
		return int(maxf(n + e, 0.0))
	return int(minf(e, n))


## Array.prototype.includes of a number (SameValueZero: NaN finds NaN, 0 finds -0).
static func _includes(list: Array[float], x: float) -> bool:
	for v: float in list:
		if v == x or (is_nan(v) and is_nan(x)):
			return true
	return false
