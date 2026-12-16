extends TestCase
## SvScene.SceneManager (godot/src/core/scene/scene.gd), Godot only: the TS has no test of its own for the scene stack
## (src/core/scene/scene.ts). Each case follows what the TS SceneManager does, call by call: push (layer, resize, enter,
## onChange), pop (exit, off the layer, destroyed, onChange even on an empty stack), replaceAll (every scene disposed
## from the top, one onChange), remove (nothing for a scene not stacked), update (from the first scene that pauses
## what is below it up to the top, a scene removed meanwhile skipped), render (every scene, over a copy of the stack),
## resize. The TS destroy is queue_free: the roots are freed here by hand (the test runner never flushes the queue).

## A scene that writes what is done to it in a shared journal (numbers as JS writes them); `on_update` / `on_render`
## run inside update / render.
class Rec:
	extends SvScene
	var journal: Array
	var label: String
	var on_update: Callable = Callable()
	var on_render: Callable = Callable()

	func _init(p_journal: Array, p_label: String, pauses: bool = false) -> void:
		journal = p_journal
		label = p_label
		pauses_below = pauses
		kind = "Rec"
		root = Node2D.new()
		root.name = p_label

	func enter() -> void:
		journal.append(label + ":enter")

	func exit() -> void:
		journal.append(label + ":exit")

	func update(dt: float) -> void:
		journal.append("%s:update %s" % [label, JsNumber.to_str(dt)])
		if not on_update.is_null():
			on_update.call()

	func render(alpha: float, frame_dt: float) -> void:
		journal.append("%s:render %s %s" % [label, JsNumber.to_str(alpha), JsNumber.to_str(frame_dt)])
		if not on_render.is_null():
			on_render.call()

	func resize(width: float, height: float) -> void:
		journal.append("%s:resize %s %s" % [label, JsNumber.to_str(width), JsNumber.to_str(height)])

var _roots: Array[Node2D] = []

func _manager(journal: Array, layer: Node2D) -> SvScene.SceneManager:
	var m: SvScene.SceneManager = SvScene.SceneManager.new(layer, 216.0, 400.0)
	m.on_change = func() -> void: journal.append("change")
	return m

func _rec(journal: Array, label: String, pauses: bool = false) -> Rec:
	var r: Rec = Rec.new(journal, label, pauses)
	_roots.append(r.root)
	return r

## Frees what the test made: the roots the manager queued (queue_free) or left on the layer, then the layer.
func _free_all(layer: Node2D) -> void:
	for n: Node2D in _roots:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_roots.clear()
	layer.free()

func test_push_adds_the_root_resizes_enters_then_tells() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	check(m.top == null, "an empty stack has no top")
	check_eq(m.all.size(), 0)
	var a: Rec = _rec(journal, "a")
	m.push(a)
	check_eq(journal, ["a:resize 216 400", "a:enter", "change"])
	check(a.root.get_parent() == layer, "the root is on the layer")
	check(m.top == a, "top")
	var b: Rec = _rec(journal, "b")
	m.push(b)
	check(m.top == b, "the last pushed is on top")
	check_eq(m.all, [a, b] as Array[SvScene], "all, bottom first")
	check_eq(layer.get_children(), [a.root, b.root], "the roots in stack order")
	_free_all(layer)

func test_pop_disposes_the_top_and_tells_even_when_empty() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	var a: Rec = _rec(journal, "a")
	m.push(a)
	journal.clear()
	check(m.pop() == a, "pop returns the scene")
	check_eq(journal, ["a:exit", "change"])
	check(a.root.get_parent() == null, "off the layer")
	check(a.root.is_queued_for_deletion(), "destroyed (queue_free)")
	journal.clear()
	check(m.pop() == null, "an empty stack pops null (the TS undefined)")
	check_eq(journal, ["change"], "onChange runs even so")
	_free_all(layer)

func test_replace_all_disposes_every_scene_from_the_top_then_pushes() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	var a: Rec = _rec(journal, "a")
	var b: Rec = _rec(journal, "b")
	m.push(a)
	m.push(b)
	journal.clear()
	var c: Rec = _rec(journal, "c")
	m.replace_all(c)
	check_eq(journal, ["b:exit", "a:exit", "c:resize 216 400", "c:enter", "change"])
	check_eq(m.all, [c] as Array[SvScene])
	check(a.root.is_queued_for_deletion() and b.root.is_queued_for_deletion(), "both destroyed")
	check_eq(layer.get_children(), [c.root])
	_free_all(layer)

func test_remove_takes_a_scene_out_of_the_middle() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	var a: Rec = _rec(journal, "a")
	var b: Rec = _rec(journal, "b")
	var c: Rec = _rec(journal, "c")
	m.push(a)
	m.push(b)
	m.push(c)
	journal.clear()
	m.remove(b)
	check_eq(journal, ["b:exit", "change"])
	check_eq(m.all, [a, c] as Array[SvScene])
	check(b.root.is_queued_for_deletion(), "destroyed")
	journal.clear()
	m.remove(b)
	var stranger: Rec = _rec(journal, "x")
	m.remove(stranger)
	check_eq(journal, [], "a scene not on the stack: nothing, not even onChange")
	check(not stranger.root.is_queued_for_deletion(), "and it is not destroyed")
	_free_all(layer)

func test_update_runs_from_the_first_scene_that_pauses_below_up_to_the_top() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	m.push(_rec(journal, "game"))
	m.push(_rec(journal, "hud"))
	m.push(_rec(journal, "pause", true))
	m.push(_rec(journal, "tip"))
	journal.clear()
	m.update(0.5)
	check_eq(journal, ["pause:update 0.5", "tip:update 0.5"], "bottom up, from the pausing scene")
	journal.clear()
	m.remove(m.all[2])
	journal.clear()
	m.update(0.25)
	check_eq(journal, ["game:update 0.25", "hud:update 0.25", "tip:update 0.25"], "nothing pauses: every scene")
	_free_all(layer)

func test_update_skips_a_scene_removed_by_one_below_it_and_not_one_pushed() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	var a: Rec = _rec(journal, "a")
	var b: Rec = _rec(journal, "b")
	var c: Rec = _rec(journal, "c")
	m.push(a)
	m.push(b)
	m.push(c)
	var d: Rec = _rec(journal, "d")
	a.on_update = func() -> void:
		m.remove(b)
		m.push(d)
	journal.clear()
	m.update(1.0)
	check_eq(journal, ["a:update 1", "b:exit", "change", "d:resize 216 400", "d:enter", "change", "c:update 1"],
		"b was removed before its turn; d was pushed after the active list was made")
	a.on_update = Callable()
	_free_all(layer)

func test_render_draws_every_scene_over_a_copy_of_the_stack() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	var a: Rec = _rec(journal, "a")
	var b: Rec = _rec(journal, "b", true)
	m.push(a)
	m.push(b)
	var c: Rec = _rec(journal, "c")
	a.on_render = func() -> void:
		m.pop()
		m.push(c)
	journal.clear()
	m.render(0.5, 0.25)
	check_eq(journal, ["a:render 0.5 0.25", "b:exit", "change", "c:resize 216 400", "c:enter", "change", "b:render 0.5 0.25"],
		"every scene, under a pausing one too; b (popped meanwhile) still drawn, c (pushed) not")
	a.on_render = Callable()
	_free_all(layer)

func test_resize_passes_the_size_to_every_scene_and_to_the_next_pushed() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	m.push(_rec(journal, "a"))
	m.push(_rec(journal, "b"))
	journal.clear()
	m.resize(430.0, 200.0)
	check_eq(journal, ["a:resize 430 200", "b:resize 430 200"])
	journal.clear()
	m.push(_rec(journal, "c"))
	check_eq(journal, ["c:resize 430 200", "c:enter", "change"])
	_free_all(layer)

func test_no_on_change_is_fine() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = SvScene.SceneManager.new(layer, 216.0, 400.0)
	m.push(_rec(journal, "a"))
	m.pop()
	m.replace_all(_rec(journal, "b"))
	check_eq(journal, ["a:resize 216 400", "a:enter", "a:exit", "b:resize 216 400", "b:enter"])
	_free_all(layer)

## PIXI's addChild and destroy, as the TS manager relies on them: a root pushed while it has a parent is taken off it
## (moved to the end when the parent is the layer), and a root that left the layer before its scene was disposed is
## taken off its parent at once (destroy's removeFromParent), not only when the queue is flushed.
func test_push_and_dispose_take_a_root_off_any_parent_as_pixi_does() -> void:
	var journal: Array = []
	var layer: Node2D = Node2D.new()
	var elsewhere: Node2D = Node2D.new()
	var m: SvScene.SceneManager = _manager(journal, layer)
	var a: Rec = _rec(journal, "a")
	var b: Rec = _rec(journal, "b")
	elsewhere.add_child(a.root)
	m.push(a)
	check(a.root.get_parent() == layer, "addChild: taken off its parent, onto the layer")
	check_eq(elsewhere.get_child_count(), 0)
	m.push(b)
	layer.add_child(_rec(journal, "x").root)
	layer.move_child(b.root, 0)
	m.push(b)
	check_eq(layer.get_children()[layer.get_child_count() - 1], b.root, "a root already on the layer goes to its end")
	check_eq(m.all, [a, b, b] as Array[SvScene], "and is stacked again, as the TS does")
	m.remove(b)
	m.remove(b)
	layer.remove_child(a.root)
	elsewhere.add_child(a.root)
	m.pop()
	check(a.root.get_parent() == null, "destroy: taken off the parent it had, at once")
	check(a.root.is_queued_for_deletion(), "and freed with the queue")
	_free_all(layer)
	elsewhere.free()

## The base scene: every optional method is a no-op (the TS `s.enter?.()` on a scene without it), so a bare SvScene
## can be stacked, updated, rendered, resized, sent Back and disposed.
func test_the_base_scene_does_nothing() -> void:
	var layer: Node2D = Node2D.new()
	var m: SvScene.SceneManager = SvScene.SceneManager.new(layer, 216.0, 400.0)
	var s: SvScene = SvScene.new()
	s.root = Node2D.new()
	_roots.append(s.root)
	check_eq(s.pauses_below, false)
	m.push(s)
	m.update(1.0 / 60.0)
	m.render(1.0, 1.0 / 60.0)
	m.resize(100.0, 100.0)
	m.top.back()
	m.pop()
	check(s.root.is_queued_for_deletion(), "disposed")
	_free_all(layer)
