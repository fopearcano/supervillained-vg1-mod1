## Port of src/entities/markers/flames.ts
## The fire of a walk (story/walk/walk_step.gd `fire`): one flame per burning tile, in the walk's ground
## decorations after the cones and the rings. It owns the burning tiles (map index to flame);
## the walk's fire spread and its autopilot ask `has(tile)` and `keys()`. The flames are upright:
## on the curved world they stand (`Standing`) instead of bending with the ground.
##
## (`implements Standing`: duck-typed, the method `stand(ground)` (godot/src/core/math/curve.gd's header); World calls
## it. A flame is a Sprite2D drawn as PIXI's `new Sprite(texture)` (`Entity.texture_sprite`); PIXI keeps a sprite's
## anchor as a fraction of its first texture across texture changes, so `animate` draws each frame with flame_0's
## fraction of its own size (`_show`; the three frames are one size). The private `fire`, `feet`, `ground` are
## `_fire`, `_feet`, `_ground`; Godot-only, `_x` keeps each flame's x as PIXI keeps it (a double: a node's position is
## float32, never read back), which `stand` and `animate` read for the TS's `s.x`. `keys()` gives an `Array[int]`
## (the TS's iterator, in the same order).)
class_name Flames
extends Node2D

var _fire: Dictionary[int, Sprite2D] = {}
## Each flame's feet on the flat stage (its y there).
var _feet: Dictionary[Sprite2D, float] = {}
var _ground: SvCurve.CurvedGround = null
## Godot-only: each flame's x (PIXI's `s.x`, a double).
var _x: Dictionary[Sprite2D, float] = {}
## Godot-only: the anchor's fraction of the flames' first texture (PIXI's `sprite.anchor`).
var _anchor_fx: float = 0.0
var _anchor_fy: float = 0.0


## Is this tile (map index) burning?
func has(tile: int) -> bool:
	return _fire.has(tile)


## The burning tiles (map indices), in the order they caught fire.
func keys() -> Array[int]:
	var out: Array[int] = []
	out.assign(_fire.keys())
	return out


## The burning tiles by map index, live (WalkState.burning reads it).
func tiles() -> Dictionary[int, Sprite2D]:
	return _fire


## A flame on tile (i, j), map index `k` (the walk checks first that it can burn).
func light(k: int, i: float, j: float) -> void:
	var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("flame", 0))
	var s: Sprite2D = Entity.texture_sprite(tex)
	_anchor_fx = tex.anchor_x / tex.width()
	_anchor_fy = tex.anchor_y / tex.height()
	var p: SvProjection.Vec2 = SvProjection.grid_to_screen(i + 0.5, j + 0.5)
	s.position = Vector2(p.x, p.y + 4)
	_x[s] = p.x
	add_child(s)
	_fire[k] = s
	_feet[s] = p.y + 4
	if _ground != null:
		stand(_ground)


## Each flame moved down by the drop at its feet (null: back on the flat stage).
func stand(ground: SvCurve.CurvedGround) -> void:
	_ground = ground
	for s: Sprite2D in _feet:
		var y: float = _feet[s]
		s.position.y = y + JsMath.round(ground.drop_at(_x[s], y)) if ground != null else y


## The frame (0-2) from the time and the flame's screen x, which is negative left of the map's
## centre line: the remainder is taken positive (a negative one asked for 'flame_-1').
func animate(time: float) -> void:
	for s: Sprite2D in _fire.values():
		_show(s, Textures.textures.get_tex(Manifest.sprite_name("flame",
			floori(JsMath.rem(JsMath.rem(time * 8 + _x[s], 3) + 3, 3)))))


## Godot-only: PIXI's `s.texture = tex`, drawn with the kept anchor fraction (see the header).
func _show(s: Sprite2D, tex: Textures.Tex) -> void:
	s.texture = tex.texture
	s.offset = Vector2(-_anchor_fx * tex.width(), -_anchor_fy * tex.height())
