class_name StableSort
extends RefCounted
## JavaScript's `Array.prototype.sort(cmp)`, which is stable, for every TS `.sort` (godot/CLAUDE.md, rule 5;
## docs/godot-port/README.md, D8; phases/01-foundations.md, "Outputs"). Godot's `sort_custom` is not stable, so it is
## never used for a ported sort.
##
## A stable merge sort: runs of `RUN` elements sorted by binary insertion, then merged pairwise, each run doubling. It
## sorts in place and returns the same array, as JS does. The comparator keeps JS's meaning: `cmp(a, b)` returns a
## number, negative when a goes first, positive when b does; anything else (0, -0, NaN) counts as equal, so only
## "< 0" decides, and equal elements keep their order. For a consistent comparator (a total preorder) every stable
## sort gives one and the same order, so this order is V8's (its TimSort). For an inconsistent one, such as
## `Depth.compare_depth` with its 1e-6 tolerance on near ties, the order may differ from V8's in rare cases (accepted,
## README D8: it only changes what is drawn in front). Checked against orders sorted in Chromium
## (scripts/godot/dump/sort.dump.ts, godot/tests/unit/test_stable_sort.gd).
##
## A TS `.sort()` without a comparator (JS then compares the elements as strings, by UTF-16 code units) gets one written
## out at the call: `StableSort.sort(a, func(x: String, y: String) -> float: ...)`. JS also moves `undefined` elements
## (and holes) to the end without calling the comparator; here a `null` element is passed to it like any other, so a
## ported array that can hold one filters or handles it at the call.

## Runs shorter than this are sorted by binary insertion before the merges.
const RUN: int = 32

## Sorts `arr` in place by `cmp` (JS semantics, stable) and returns it.
static func sort(arr: Array, cmp: Callable) -> Array:
	var n: int = arr.size()
	if n < 2:
		return arr
	var lo: int = 0
	while lo < n:
		var hi: int = mini(lo + RUN, n)
		_insertion(arr, lo, hi, cmp)
		lo = hi
	var width: int = RUN
	while width < n:
		lo = 0
		while lo + width < n:
			var mid: int = lo + width
			var hi: int = mini(mid + width, n)
			# Already in order across the seam: nothing to merge.
			if _before(cmp, arr[mid], arr[mid - 1]):
				_merge(arr, lo, mid, hi, cmp)
			lo = hi
		width *= 2
	return arr

## JS's reading of a comparator's result: b goes before a only when cmp(b, a) < 0 (NaN and zeros are ties).
static func _before(cmp: Callable, b: Variant, a: Variant) -> bool:
	return float(cmp.call(b, a)) < 0.0

## Binary insertion of arr[lo + 1 .. hi) into the sorted arr[lo .. i): each element goes after every element it does
## not come before (V8's BinaryInsertionSort: the same search, so ties keep their order).
static func _insertion(arr: Array, lo: int, hi: int, cmp: Callable) -> void:
	for i: int in range(lo + 1, hi):
		var pivot: Variant = arr[i]
		var left: int = lo
		var right: int = i
		while left < right:
			var mid: int = (left + right) >> 1
			if _before(cmp, pivot, arr[mid]):
				right = mid
			else:
				left = mid + 1
		var k: int = i
		while k > left:
			arr[k] = arr[k - 1]
			k -= 1
		arr[left] = pivot

## Merges the sorted arr[lo .. mid) and arr[mid .. hi): an element of the right run goes first only when it comes
## strictly before the left one, so ties keep their order.
static func _merge(arr: Array, lo: int, mid: int, hi: int, cmp: Callable) -> void:
	var left: Array = arr.slice(lo, mid)
	var i: int = 0
	var n_left: int = left.size()
	var j: int = mid
	var k: int = lo
	while i < n_left and j < hi:
		if _before(cmp, arr[j], left[i]):
			arr[k] = arr[j]
			j += 1
		else:
			arr[k] = left[i]
			i += 1
		k += 1
	while i < n_left:
		arr[k] = left[i]
		i += 1
		k += 1
