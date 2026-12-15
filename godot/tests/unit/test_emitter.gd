## Tests of godot/src/core/util/emitter.gd (Emitter), the port of src/core/util/emitter.ts, which has no TS test.
extends TestCase
## A few direct cases, then the emitter fixtures (scripts/godot/dump/emitter.dump.ts, recorded on the TS Emitter in the
## harness's Chromium): the same scripts of on / off / emit / clear run here on the GDScript Emitter, through the same
## small interpreter (`Replay`, the dump's `run`), and the logs must be equal line for line. The named sequences hold
## the tricky cases (a handler that unsubscribes itself or another during an emit, one added during an emit, emits
## with no handler, unsubscribing twice, one function added twice, clear, nested emits); `random` holds 200 scripts
## drawn from a seeded stream.

## The dump's interpreter. Handlers are lambdas, one per name (the same Callable each time that name is added), which
## log their call and run their reactions through this object (shared by reference: lambdas capture by value).
class Replay extends RefCounted:
	const MAX_DEPTH: int = 3

	var em: Emitter = Emitter.new()
	var log_lines: Array[String] = []
	var subs: Array[Callable] = []
	var calls: Dictionary[String, int] = {}
	var fns: Dictionary[String, Callable] = {}
	var depth: int = 0

	func _init(handlers: Array) -> void:
		for spec: Dictionary in handlers:
			var hname: String = spec["name"]
			if int(spec["arity"]) == 0:
				fns[hname] = func() -> void: called(spec, null)
			else:
				fns[hname] = func(p: Variant) -> void: called(spec, p)

	func exec(op: Array) -> void:
		match str(op[0]):
			"on":
				subs.append(em.on(op[1], fns[str(op[2])]))
			"off":
				if subs.size() > 0:
					subs[int(op[1]) % subs.size()].call()
			"emit":
				if depth >= MAX_DEPTH:
					log_lines.append("deep")
					return
				depth += 1
				em.emit(op[1], op[2])
				depth -= 1
			"clear":
				em.clear()

	func called(spec: Dictionary, p: Variant) -> void:
		var hname: String = spec["name"]
		log_lines.append("%s:%s" % [hname, str(p)] if int(spec["arity"]) == 1 else hname)
		var k: int = calls.get(hname, 0)
		calls[hname] = k + 1
		if k < int(spec["times"]):
			for op: Array in spec["do"]:
				exec(op)

	## The Emitter's lists, "<type>=<length>" in insertion order, comma-separated (the dump's `state`).
	func state() -> String:
		var parts: PackedStringArray = PackedStringArray()
		for k: String in em._handlers:
			parts.append("%s=%d" % [k, (em._handlers[k] as Array).size()])
		return ",".join(parts)

	func run(ops: Array) -> Array[String]:
		for op: Array in ops:
			exec(op)
			log_lines.append("#" + state())
		return log_lines

	## Breaks the cycles (the handlers and the unsubscribe functions hold this object or the Emitter), which reference
	## counting cannot free.
	func dispose() -> void:
		em.clear()
		subs.clear()
		fns.clear()

# --- Direct cases ---------------------------------------------------------------------------------------------------

func test_emit_passes_the_payload_by_reference() -> void:
	var em: Emitter = Emitter.new()
	var seen: Array = []
	em.on("hit", func(p: Variant) -> void: seen.append(p))
	var payload: Dictionary = {"x": 1.5}
	em.emit("hit", payload)
	em.emit("miss", 3)
	check_eq(seen.size(), 1)
	check(is_same(seen[0], payload), "the same Dictionary")

func test_a_handler_without_a_parameter_ignores_the_payload() -> void:
	var em: Emitter = Emitter.new()
	var count: Array[int] = [0]
	em.on("tick", func() -> void: count[0] += 1)
	em.emit("tick", "ignored")
	em.emit("tick", null)
	check_eq(count[0], 2)

func test_unsubscribe_removes_only_that_function() -> void:
	var em: Emitter = Emitter.new()
	var got: Array[String] = []
	var a: Callable = func(p: Variant) -> void: got.append("a%s" % str(p))
	var b: Callable = func(p: Variant) -> void: got.append("b%s" % str(p))
	var off_a: Callable = em.on("e", a)
	em.on("e", b)
	em.on("e", a)
	em.emit("e", 1)
	off_a.call()
	em.emit("e", 2)
	off_a.call()
	em.emit("e", 3)
	check_eq(got, ["a1", "b1", "a1", "b2", "b3"] as Array[String])

func test_a_handler_added_during_emit_is_called_in_that_emit() -> void:
	var em: Emitter = Emitter.new()
	var got: Array[String] = []
	var late: Callable = func(_p: Variant) -> void: got.append("late")
	var adds: Array[int] = [0]
	em.on("e", func(_p: Variant) -> void:
		got.append("first")
		if adds[0] == 0:
			adds[0] = 1
			em.on("e", late))
	em.emit("e", null)
	check_eq(got, ["first", "late"] as Array[String])
	em.clear()

func test_an_unsubscribed_handler_is_still_called_in_the_running_emit() -> void:
	var em: Emitter = Emitter.new()
	var got: Array[String] = []
	var subs: Array[Callable] = []
	subs.append(em.on("e", func(_p: Variant) -> void:
		got.append("first")
		subs[1].call()))
	subs.append(em.on("e", func(_p: Variant) -> void: got.append("second")))
	em.emit("e", null)
	em.emit("e", null)
	check_eq(got, ["first", "second", "first"] as Array[String])
	em.clear()
	subs.clear()

# --- The fixtures ---------------------------------------------------------------------------------------------------

func _replay(fixture: String, at_least: int) -> void:
	var rows: Variant = Fixtures.load("emitter/" + fixture)
	check(rows is Array and (rows as Array).size() >= at_least, "fixture emitter/%s" % fixture)
	if not rows is Array:
		return
	for c: Dictionary in rows:
		var want: Array[String] = []
		for line: Variant in c["log"]:
			want.append(str(line))
		var replay: Replay = Replay.new(c["handlers"])
		var got: Array[String] = replay.run(c["ops"])
		replay.dispose()
		if got != want:
			check_eq(got, want, "script '%s'" % str(c["name"]))

func test_fixture_sequences() -> void:
	_replay("sequences", 20)

func test_fixture_random() -> void:
	_replay("random", 200)
