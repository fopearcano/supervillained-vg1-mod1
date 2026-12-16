## Port of src/entities/effects/exitMarker.ts
## The Green Zone's exit: a walk-through park gate + glowing ring + label. A plain controller: the
## ring lives in the decal layer, the two gate pieces are entities in the object layer, the label
## in the fx layer. The visual gate never enters GameMap collision.
##
## (The module's classes ExitRing and ExitLabel are the inner classes `ExitMarker.ExitRing`, `ExitMarker.ExitLabel`.
## The TS interface `ExitMarkerHost` is any Object with `world` (its `decal_layer`, `fx_layer` and `curve`, a
## CurvedGround), `map` (a GameMap) and `add_entity(e)` (GameScene has them). The private `ring` (ExitRing), `text`
## (ExitLabel), `map`, `ground` (ExitMarker) are `_ring`, `_text`, `_map`, `_ground`. A sprite's `alpha` is its
## `modulate.a`.)
class_name ExitMarker
extends RefCounted

## The exit's glowing ring on the ground (the world's decal layer, index 0).
class ExitRing extends Node2D:
	var _ring: Sprite2D

	## On the exit tile (i, j).
	func _init(i: float, j: float) -> void:
		_ring = Entity.texture_sprite(Textures.textures.get_tex("exitRing_0"))
		var ep: SvProjection.Vec2 = SvProjection.grid_to_screen(i, j)
		_ring.position = Vector2(ep.x, ep.y)
		add_child(_ring)

	## The glow at `time` (the scene's clock): the ring sprite's alpha, as before.
	func pulse(time: float) -> void:
		_ring.modulate.a = 0.5 + 0.5 * JsMath.sin(time * 5)

## The floating EXIT over the park gate (the world's fx layer, index 0).
class ExitLabel extends Node2D:
	var _text: PixelText

	func _init() -> void:
		_text = PixelText.new("EXIT", {"color": "#fff36a", "outline": "#000000", "glow": "self"}).set_origin(0.5, 1)
		add_child(_text)

	## Bobs over the exit point (x, y) at `time` (the scene's clock).
	func bob(x: float, y: float, time: float, top: float = 38) -> void:
		_text.position = Vector2(JsMath.round(x), JsMath.round(y - JsMath.max(44, top + 6) + JsMath.sin(time * 3) * 2))

var ring: ExitRing
var landmark: Array[PropEntity]
var label: ExitLabel
var _map: GameMap
var _ground: SvCurve.CurvedGround

## `host`: an ExitMarkerHost (see the header).
func _init(host: Object) -> void:
	_map = host.map
	var world: Object = host.world
	_ground = world.curve
	# Exit: non-solid two-piece park gate + glowing ring + label.
	var ex: SvProjection.Vec2 = _map.exit
	ring = ExitRing.new(_map.exit_tile.i, _map.exit_tile.j)
	var decal_layer: Node2D = world.decal_layer
	decal_layer.add_child(ring)
	var back: PropEntity = PropEntity.new("exitLandmark",
		EnvironmentLandmarks.exit_landmark_variant("park", "NW", "back"), ex.x, ex.y, null, false)
	var front: PropEntity = PropEntity.new("exitLandmark",
		EnvironmentLandmarks.exit_landmark_variant("park", "NW", "front"), ex.x, ex.y, null, true)
	back.depth_bias = -EnvironmentLandmarks.EXIT_LANDMARK_DEPTH_BIAS
	front.depth_bias = EnvironmentLandmarks.EXIT_LANDMARK_DEPTH_BIAS
	host.add_entity(back)
	host.add_entity(front)
	landmark = [back, front]
	label = ExitLabel.new()
	var fx_layer: Node2D = world.fx_layer
	fx_layer.add_child(label)

## The ring's pulse and the label's bob, from GameScene.render.
func render(time: float) -> void:
	ring.pulse(time)
	var lp: SvProjection.Vec2 = SvProjection.grid_to_screen(_map.exit.x, _map.exit.y)
	# Close over the arch: using the full frame anchor would push EXIT behind the top HUD when the
	# camera is clamped at the park's northern edge. Story goal captions still use the landmark's
	# tall-object contract through WalkStep.
	label.bob(lp.x, lp.y + _ground.drop_at(lp.x, lp.y), time)
