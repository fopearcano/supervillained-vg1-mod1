## Port of src/story/engine/runner.ts
## The sub-level's step queue: runs the script's steps one after another over the scene, and
## suspends the running one under the steps that cut in (StoryScene delegates to it).
##
## (The scene is held through a WeakRef (docs/godot-port design note of phase 07, section 4: the scene holds its
## helpers, a helper holding the scene back would be a cycle Godot never frees); the TS's private `scene` and `hooks`
## are `_scene` (a read-only property over the WeakRef) and `_hooks`. The TS's `queue.unshift(...)` changes the queue in
## place, as here (`_unshift`).)
class_name StoryRunner
extends RefCounted

var queue: Array[Step] = []
## The running step, or null.
var current: Step = null
var finished: bool = false
var _scene_ref: WeakRef
var _hooks: StoryHooks
var _updating: bool = false
var _interrupts: Array[Step] = []

var interrupt_pending: bool:
	get:
		return not _interrupts.is_empty()


func _init(p_scene: StoryScene, p_hooks: StoryHooks) -> void:
	_scene_ref = weakref(p_scene)
	_hooks = p_hooks


var _scene: StoryScene:
	get:
		return _scene_ref.get_ref() as StoryScene


func next() -> void:
	var scene: StoryScene = _scene
	if current != null:
		current.stop(scene)
	current = null
	scene.game.input.clear_pending()
	if scene.world != null:
		scene.world.player.set_intent(0, 0)
	var step: Step = queue.pop_front() if not queue.is_empty() else null
	if step == null:
		if not finished:
			finished = true
			_hooks.on_finished(scene)
		return
	current = step
	step.start(scene)


## Resolve one update before changing the running step. A walk can both reach its goal and
## open a card, or collect two speaking pickups together. Play them in collection order,
## then let the resumed walk check its goal (a catch may have moved him back).
func update(dt: float) -> void:
	if current == null:
		return
	_updating = true
	var status: String = current.update(dt, _scene)
	_updating = false
	if interrupt_pending:
		var steps: Array[Step] = _interrupts
		_interrupts = []
		interrupt(steps)
	elif status == "done":
		next()


## Calls outside update still interrupt immediately. Inside one update there is only one
## step to resume, however many callbacks asked to interrupt it.
func interrupt(steps: Array[Step]) -> void:
	if _updating:
		_interrupts.append_array(steps)
		return
	var cur: Step = current
	current = null
	_scene.set_controls(false)
	var front: Array[Step] = []
	front.append_array(steps)
	if cur != null:
		front.push_back(Step.ResumeStep.new(cur))
	_unshift(front)
	next()


## Inserts steps to run right after the current one.
func insert(steps: Array[Step]) -> void:
	_unshift(steps)


## The TS `queue.unshift(...steps)`: in place, in their order.
func _unshift(steps: Array[Step]) -> void:
	for k: int in range(steps.size() - 1, -1, -1):
		queue.push_front(steps[k])


## The scene is torn down: stops the running step (the queued ones are left as they are).
func stop() -> void:
	if current != null:
		current.stop(_scene)
	current = null


## Automation (story smoke test): ends the current step at once and starts the next.
func debug_skip() -> void:
	if current != null and not finished:
		next()
