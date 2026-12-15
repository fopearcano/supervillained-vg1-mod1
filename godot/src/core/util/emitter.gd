## Port of src/core/util/emitter.ts
## Minimal typed event emitter used to decouple gameplay from FX, HUD and audio.
##
## The TS's type parameter (the events and their payloads) is dropped: an event type is a String, a payload a
## Variant. `handlers` (the TS's Map) is `_handlers`, a Dictionary in insertion order, each type's handlers an
## Array[Callable]. The TS semantics are kept exactly, the tricky cases included (godot/tests/unit/test_emitter.gd
## replays scripted sequences recorded on the TS Emitter):
## - `on` pushes into the type's own array, the one a running `emit` walks, so a handler added during an emit of its
##   type is called in that same emit (a JS for...of visits what is appended while it runs);
## - the unsubscribe function replaces the list with a filtered copy, so a running emit still calls every handler of
##   the list it started with, the ones just unsubscribed included, and a handler added after that copy is not called
##   in that emit; it removes every entry of that function (one added twice goes with both), and it works on the list
##   held at the time of the call (after `clear` and a new `on` of the same function, it removes that one);
## - `clear` empties the Dictionary; a running emit goes on with its old list.
## A JS function ignores extra arguments: a handler that takes no parameter (a Callable whose argument count is 0) is
## called without the payload, any other with it. Callables compare as the TS's functions do: a lambda equals only
## itself (the same Callable passed twice), a method Callable equals another of the same object and method.
class_name Emitter
extends RefCounted

var _handlers: Dictionary[String, Array] = {}

## Returns the unsubscribe function.
func on(type: String, fn: Callable) -> Callable:
	# const list = this.handlers.get(type) ?? [];
	var list: Array[Callable] = []
	if _handlers.has(type):
		list = _handlers[type]
	list.push_back(fn)
	_handlers[type] = list
	return func() -> void:
		if _handlers.has(type):
			var l: Array[Callable] = _handlers[type]
			# l.filter((h) => h !== fn): a new array.
			var kept: Array[Callable] = []
			for h: Callable in l:
				if h != fn:
					kept.push_back(h)
			_handlers[type] = kept

func emit(type: String, payload: Variant) -> void:
	if not _handlers.has(type):
		return
	var list: Array[Callable] = _handlers[type]
	# for (const h of list): JS's array iterator reads the length at each step, so what a handler pushes into this
	# array is visited too.
	var k: int = 0
	while k < list.size():
		var h: Callable = list[k]
		if h.get_argument_count() == 0:
			h.call()
		else:
			h.call(payload)
		k += 1

func clear() -> void:
	_handlers.clear()
