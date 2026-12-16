extends TestCase
## Godot-only (no TS twin): FilterStack (godot/src/core/render/filters/filter_stack.gd), PIXI's filter list on a
## container covering the view: the frame (the view grown by the summed paddings), the pooled sizes, the chain's nodes
## (each pass's sprite inside the viewport after the one it draws), the hook that gives the passes their textures once
## the chain is in the tree (the innermost viewport's `tree_entered`: a node's signal comes before its children enter, so
## a chain built off the tree, the title's park, would otherwise draw nothing), off again, and freeing. The tests run
## before the scene tree exists (no node can enter it): the textures and the pixels are the screenshots' (title,
## gz-attack, under Xvfb).


## A parent with a layer under it (and a sibling after it), as a scene's root holds the world's root.
func _parent() -> Node2D:
	var parent: Node2D = Node2D.new()
	parent.add_child(Node2D.new())
	parent.add_child(Node2D.new())
	return parent


func _check_chain(fs: FilterStack, n_passes: int, what: String) -> void:
	check_eq(fs._sprites.size(), n_passes, "%s: a sprite per pass" % what)
	check_eq(fs._viewports.size(), n_passes, "%s: the source and a viewport per pass but the last" % what)
	check(fs._viewports[0] == fs.source and fs.display == fs._sprites[n_passes - 1], "%s: source first, display last" % what)
	for k: int in n_passes - 1:
		check(fs._sprites[k].get_parent() == fs._viewports[k + 1] and fs._viewports[k].get_parent() == fs._viewports[k + 1],
			"%s: pass %d drawn in the viewport after it, with the one it reads" % [what, k])
	check(fs._viewports[n_passes - 1].get_parent() == fs.display, "%s: the last viewport under the display" % what)
	check(fs.source.tree_entered.is_connected(fs._follow), "%s: the textures given when the innermost viewport enters" % what)


func test_the_pooled_size_is_a_power_of_two_or_the_screen() -> void:
	check_eq(FilterStack.pooled_size(212, 200), 256, "past the screen: the next power of two")
	check_eq(FilterStack.pooled_size(200, 200), 200, "the screen itself")
	check_eq(FilterStack.pooled_size(130, 200), 200, "inside a smaller screen than the power of two: the screen")
	check_eq(FilterStack.pooled_size(100, 430), 128, "inside a bigger screen: the power of two")
	check_eq(FilterStack.pooled_size(0, 200), 1, "nothing: 1")


func test_a_chain_of_blur_and_film_as_the_title_s_park() -> void:
	var parent: Node2D = _parent()
	var layer: Node2D = parent.get_child(0)
	var fs: FilterStack = FilterStack.new()
	fs.resize(200, 430)
	var blur: BlurFilter = BlurFilter.new(3.0, 2)
	var film: TitleGlitchFilter = TitleGlitchFilter.new()
	fs.set_filters(layer, [blur, film])
	check(fs.holds(layer, [blur, film]) and not fs.holds(layer, [film]), "holds the list")
	check(layer.get_parent() == fs.source and fs.display.get_parent() == parent and fs.display.get_index() == 0,
		"the layer in the source, the display in its place")
	check_eq(fs.padding(), 6.0, "the blur's padding (strength 3)")
	check_eq(fs.source.size, Vector2i(256, 512), "the pooled size of the frame 212 x 442")
	check(fs.display.region_rect == Rect2(0, 0, 212, 442) and fs.display.position == Vector2(-6, -6), "the frame's place")
	# Four blur passes (two directions, quality 2) and the film: five sprites.
	_check_chain(fs, 5, "blur and film")
	for k: int in 4:
		check(fs._sprites[k].material == blur.materials[k], "pass %d: the blur's" % k)
	check(fs.display.material == film.material, "the last: the film's")
	# Off again: the layer back in its place, the chain freed at once.
	var display: Sprite2D = fs.display
	fs.set_filters(layer, [])
	check(layer.get_parent() == parent and layer.get_index() == 0, "the layer back first")
	check(not is_instance_valid(display) and fs.display == null and fs.filters.is_empty(), "the chain freed")
	parent.free()


func test_the_attack_s_glitch_alone_resized_and_destroyed() -> void:
	var parent: Node2D = _parent()
	var layer: Node2D = parent.get_child(0)
	var fs: FilterStack = FilterStack.new()
	fs.resize(200, 430)
	var glitch: GlitchFilter = GlitchFilter.new()
	fs.set_filters(layer, [glitch])
	check_eq(fs.padding(), 0.0, "no padding")
	check_eq(fs.source.size, Vector2i(200, 430), "the frame is the screen: the screen's size")
	_check_chain(fs, 1, "the glitch alone")
	check(fs.display.material == glitch.material, "drawn with the glitch's material")
	# The view changes size: the frame and the textures follow.
	fs.resize(430, 200)
	check_eq(fs.source.size, Vector2i(430, 200), "resized")
	check(fs.display.region_rect == Rect2(0, 0, 430, 200), "the region too")
	# The owner goes: the chain freed, the layer left to its owner.
	fs.destroy()
	check(fs.display == null and fs.source == null, "destroyed")
	check(layer.get_parent() == null, "the layer out of the freed chain (World.destroy frees the world's root)")
	layer.free()
	parent.free()
