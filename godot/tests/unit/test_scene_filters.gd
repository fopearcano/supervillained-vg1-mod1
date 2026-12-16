extends TestCase
## Port of tests/sceneFilters.test.ts, rewritten (FILES.md: "materials freed with their owner; title and snap cases in
## 06"). PIXI destroys a container without its filters (DECISIONS.md, the open bugs fixed), so the TS checks that the
## objects owning a filter destroy it when they go. In Godot a filter is a RefCounted owning a ShaderMaterial and a
## node's `material` holds a reference: a material lives as long as its filter and the nodes drawing with it. What is
## checked here: a scene whose root (and a child) draw with filters' materials, pushed then taken off a SceneManager
## (remove, pop, replaceAll), leaves no live material once the scene and its root are gone; a BlurFilter's passes go
## with the chain that draws them; the transition takes its material off the stage when it ends.
## The TS cases, ported with their scenes in phase 06:
## - "'You've been supervillained': its halo's blur goes when the scene leaves the stack" (SupervillainedScene: the
##   blur and its passes, gone once the scene is removed as WalkFlow does for Level End);
## - "the title's lettering: its glitch goes with it" (TitleLogo: its TextGlitchFilter, gone once the logo is
##   destroyed).
## The TS destroy is queue_free; the test runner never flushes the queue, so the roots are freed here by hand.

## A scene drawing with filters, as the snap and the title do: a glitch on its root, a text glitch on a child, a blur
## chain under the root.
class FilteredScene:
	extends SvScene
	var glitch: GlitchFilter = GlitchFilter.new()
	var text_glitch: TextGlitchFilter = TextGlitchFilter.new()
	var blur: BlurFilter = BlurFilter.new(3.0, 2)
	var exited: bool = false

	func _init() -> void:
		kind = "FilteredScene"
		pauses_below = true
		root = Node2D.new()
		root.material = glitch.material
		var lettering: Node2D = Node2D.new()
		lettering.material = text_glitch.material
		root.add_child(lettering)
		root.add_child(BlurFilter.Chain.new(blur, 32, 16))

	func exit() -> void:
		exited = true

## WeakRefs to every material a FilteredScene draws with (the filters' and the blur's passes). Made in a function of
## its own: a GDScript `for` keeps the array it walks in a hidden slot of the function until the function ends (or
## another loop reuses the slot), which would keep the materials alive in the test.
func _weak_materials(s: FilteredScene) -> Array[WeakRef]:
	var out: Array[WeakRef] = [weakref(s.glitch.material), weakref(s.text_glitch.material)]
	out.append_array(_weak_all(s.blur.materials))
	return out

func _weak_all(materials: Array[ShaderMaterial]) -> Array[WeakRef]:
	var out: Array[WeakRef] = []
	for m: ShaderMaterial in materials:
		out.append(weakref(m))
	return out

func _alive(refs: Array[WeakRef]) -> int:
	var n: int = 0
	for r: WeakRef in refs:
		if r.get_ref() != null:
			n += 1
	return n

## Frees a root the manager queued (its queue_free is never flushed here).
func _free_root(root: Node2D) -> void:
	check(root.is_queued_for_deletion(), "the manager destroyed the root (queue_free)")
	check(root.get_parent() == null, "and took it off the layer")
	root.free()

func test_a_scene_s_materials_go_when_it_is_removed_from_the_stack() -> void:
	var layer: Node2D = Node2D.new()
	var scenes: SvScene.SceneManager = SvScene.SceneManager.new(layer, 216.0, 400.0)
	var s: FilteredScene = FilteredScene.new()
	var refs: Array[WeakRef] = _weak_materials(s)
	check_eq(refs.size(), 6, "the glitch, the text glitch and the blur's four passes (strength 3, quality 2)")
	scenes.push(s)
	check_eq(_alive(refs), 6, "alive while stacked")
	# As WalkFlow takes the snap off for Level End.
	scenes.remove(s)
	check(s.exited, "exit ran")
	var root: Node2D = s.root
	s = null
	check_eq(_alive(refs), 6, "the root still draws with them until it is freed")
	_free_root(root)
	check_eq(_alive(refs), 0, "every material freed with the scene and its root")
	layer.free()

func test_pop_and_replace_all_dispose_the_same_way() -> void:
	var layer: Node2D = Node2D.new()
	var scenes: SvScene.SceneManager = SvScene.SceneManager.new(layer, 216.0, 400.0)
	var a: FilteredScene = FilteredScene.new()
	var b: FilteredScene = FilteredScene.new()
	var refs_a: Array[WeakRef] = _weak_materials(a)
	var refs_b: Array[WeakRef] = _weak_materials(b)
	scenes.push(a)
	scenes.push(b)
	var root_b: Node2D = b.root
	b = null
	scenes.pop()
	_free_root(root_b)
	check_eq(_alive(refs_b), 0, "pop: the top scene's materials are gone")
	check_eq(_alive(refs_a), 6, "the scene below keeps its own")
	# The story's replaceAll disposes the same way.
	var root_a: Node2D = a.root
	a = null
	var c: SvScene = SvScene.new()
	c.root = Node2D.new()
	scenes.replace_all(c)
	_free_root(root_a)
	check_eq(_alive(refs_a), 0, "replaceAll: the materials of the scenes it replaced are gone")
	scenes.pop()
	_free_root(c.root)
	layer.free()

func test_the_transition_takes_its_material_off_the_stage_when_it_ends() -> void:
	var stage: TextureRect = TextureRect.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	var material: WeakRef = weakref(t.filter.material)
	t.play(Callable(), 0.2)
	check(stage.material != null, "on the stage while running")
	for k: int in 5:
		t.update(0.05)
	check(not t.busy, "over")
	check(stage.material == null, "off the stage once over")
	t = null
	check(material.get_ref() == null, "and freed with the transition")
	stage.free()

func test_a_blur_s_passes_go_with_the_chain_and_the_filter() -> void:
	var blur: BlurFilter = BlurFilter.new(6.0, 3)
	var chain: BlurFilter.Chain = BlurFilter.Chain.new(blur, 40, 20)
	var refs: Array[WeakRef] = _weak_all(blur.materials)
	check_eq(refs.size(), 6, "three horizontal and three vertical passes")
	# The TS destroyBlur frees the filter and its two passes; here the filter lets go of its materials...
	BlurFilter.destroy_blur(blur)
	blur = null
	check_eq(_alive(refs), 6, "...which live on while the chain draws with them")
	chain.free()
	check_eq(_alive(refs), 0, "and go with it")


# --- describe('per-scene filters are destroyed with what owns them') (phase 06) -------------------------------------

func test_the_snap_s_halo_blur_goes_when_the_scene_leaves_the_stack() -> void:
	Storage.dir = "user://test-storage/scene-filters/"
	Game.window_override = Vector2i(400, 860)
	var game: Game = Game.new()
	var sv: SupervillainedScene = SupervillainedScene.new(game, func() -> void: pass)
	var refs: Array[WeakRef] = _weak_all(sv.glow_blur.materials)
	# The blur and its passes (Godot: a material each, horizontal then vertical, `quality` of each).
	check(refs.size() > 0 and _alive(refs) == refs.size(), "the halo's passes alive (%d)" % refs.size())
	game.scenes.push(sv)
	check_eq(_alive(refs), refs.size(), "alive while on the stack")
	var root: Node2D = sv.root
	# As WalkFlow takes it off for Level End (the story's replaceAll disposes it the same way).
	game.scenes.remove(sv)
	check(sv.glow_blur.materials.is_empty(), "destroyBlur: the filter lets its passes go")
	_free_root(root)
	sv = null
	check_eq(_alive(refs), 0, "every pass gone with the scene")
	game.free()
	Game.window_override = Vector2i.ZERO
	Storage.dir = "user://storage/"


func test_the_title_s_lettering_its_glitch_goes_with_it() -> void:
	var logo: TitleLogo = TitleLogo.new()
	var refs: Array[WeakRef] = [weakref(logo.title_glitch), weakref(logo.title_glitch.material)]
	check_eq(_alive(refs), 2, "alive with the logo")
	logo.free()
	check_eq(_alive(refs), 0, "gone with it")
