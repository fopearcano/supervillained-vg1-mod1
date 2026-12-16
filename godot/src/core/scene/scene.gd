## Port of src/core/scene/scene.ts
class_name SvScene
extends RefCounted
## A screen of the game (title, briefing, gameplay, pause, ...).
##
## The TS `Scene` interface as a base class (Godot has no interfaces): its optional methods (`enter?`, `exit?`,
## `render?`, `resize?`, `back?`) are no-ops here, which is what calling an absent optional method (`s.enter?.()`)
## does in the TS; a scene overrides the ones it has. `kind` is the TS class name (godot/CLAUDE.md, rule 13: automation
## and reports read it where the TS read `constructor.name`). Scenes are RefCounted: the scene manager, the flows and
## the scripts that hold one keep it alive; its `root` is a Node, freed by the manager when the scene leaves the stack.

## The scene's display tree (the TS `readonly root: Container`), added to the scene layer while the scene is stacked.
var root: Node2D
## When true, scenes below this one are not updated (but still rendered).
var pauses_below: bool = false
## The TS class name of the scene (`OptionsScene`, `GameScene`...), set by each subclass.
var kind: String = ""


func enter() -> void:
	pass


func exit() -> void:
	pass


func update(_dt: float) -> void:
	pass


func render(_alpha: float, _frame_dt: float) -> void:
	pass


func resize(_width: float, _height: float) -> void:
	pass


## The Android Back button while this scene is on top (Flow.back; Game's `back_requested`, the TS MainActivity's
## `svback`). Usually what Escape does here. Scenes without it ignore Back.
func back() -> void:
	pass


## Godot-only (phase 06): a scene dropped without its root ever having a parent (made, never pushed: WalkFlow's Level
## End when its snap leaves the stack some other way than by finishing) frees its root with it; a node is not
## reference-counted, the TS's collector takes both. A root on a layer, or queued by the manager, is left alone.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and root != null and is_instance_valid(root) and root.get_parent() == null \
			and not root.is_queued_for_deletion() and not root.is_inside_tree():
		root.free()


## Stack of scenes: overlays (pause, level end) are pushed on top of the game.
class SceneManager:
	extends RefCounted

	var _stack: Array[SvScene] = []
	## Called after any change of the stack (used to clear queued input); an empty Callable is the TS null.
	var on_change: Callable = Callable()
	var _layer: Node2D
	## The TS `size: { width, height }`.
	var _size_width: float
	var _size_height: float

	func _init(layer: Node2D, width: float, height: float) -> void:
		_layer = layer
		_size_width = width
		_size_height = height

	## The scene on top, or null (the TS undefined) when the stack is empty.
	var top: SvScene:
		get:
			return _stack[_stack.size() - 1] if _stack.size() > 0 else null

	## The stack itself, bottom first (the TS returns the array, read-only by its type: do not change it).
	var all: Array[SvScene]:
		get:
			return _stack

	func push(scene: SvScene) -> void:
		_stack.push_back(scene)
		_add_to_layer(scene.root)
		scene.resize(_size_width, _size_height)
		scene.enter()
		if not on_change.is_null():
			on_change.call()

	func pop() -> SvScene:
		var s: SvScene = _stack.pop_back() if _stack.size() > 0 else null
		if s != null:
			_dispose(s)
		if not on_change.is_null():
			on_change.call()
		return s

	## Removes every scene and starts fresh with `scene`.
	func replace_all(scene: SvScene) -> void:
		while _stack.size() > 0:
			_dispose(_stack.pop_back())
		push(scene)

	func remove(scene: SvScene) -> void:
		var i: int = _stack.find(scene)
		if i < 0:
			return
		_stack.remove_at(i)
		_dispose(scene)
		if not on_change.is_null():
			on_change.call()

	func update(dt: float) -> void:
		# Update from the top down to the first scene that pauses what's below it.
		var active: Array[SvScene] = []
		for i: int in range(_stack.size() - 1, -1, -1):
			var s: SvScene = _stack[i]
			active.push_back(s)
			if s.pauses_below:
				break
		for i: int in range(active.size() - 1, -1, -1):
			var s: SvScene = active[i]
			if _stack.has(s):
				s.update(dt)

	func render(alpha: float, frame_dt: float) -> void:
		for s: SvScene in _stack.duplicate():
			s.render(alpha, frame_dt)

	func resize(width: float, height: float) -> void:
		_size_width = width
		_size_height = height
		for s: SvScene in _stack:
			s.resize(width, height)

	## The TS `s.root.destroy({ children: true })` is Godot's queue_free (godot/CLAUDE.md, rule 9: taken off its parent
	## now, freed with its children at the end of the frame). PIXI's removeChild of a container that is not a child
	## does nothing; Godot's logs an error, hence the parent check. PIXI's destroy() then takes the container off
	## whatever parent it still has (removeFromParent), at once.
	func _dispose(s: SvScene) -> void:
		s.exit()
		if s.root.get_parent() == _layer:
			_layer.remove_child(s.root)
		var parent: Node = s.root.get_parent()
		if parent != null:
			parent.remove_child(s.root)
		s.root.queue_free()

	## The TS `this.layer.addChild(scene.root)`: PIXI's addChild takes a container off the parent it has first (and
	## moves it to the end when that parent is the layer); Godot's add_child refuses a node that has a parent.
	func _add_to_layer(root: Node2D) -> void:
		var parent: Node = root.get_parent()
		if parent == _layer:
			_layer.move_child(root, -1)
			return
		if parent != null:
			parent.remove_child(root)
		_layer.add_child(root)
