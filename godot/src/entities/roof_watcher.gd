## One of the people of the city on a wall or a roof (7.1): comes out after a while, looks out at the ships, then turns to somebody and goes on
## looking at him wherever he goes. Drawing only: he stands on a building, where nobody walks, and nothing in the scene reads him. As high as
## the catalogue says the building is, drawn over all of it and under whatever stands before it; while the building fades (it hides Zampano)
## he fades with it.
class_name RoofWatcher
extends Entity

const L := Config.STORY.LOOKERS

## A CharacterKey.
var who: String
var animator: Entity.CharacterAnimator
## Whom he looks at.
var _at: Entity
## The building he stands on (on the curved world he takes its drop, as its drawing does: World.render).
var on: BuildingColumn.BuildingGroup
## Seconds until he comes out, and since he did.
var _wait: float
var _since: float = 0.0
## 1, or down to the building's own fade.
var _solid: float = 1.0


## `p_wait`: seconds until he comes out.
func _init(p_who: String, x: float, y: float, p_on: BuildingColumn.BuildingGroup, p_at: Entity, p_wait: float) -> void:
	who = p_who
	on = p_on
	_at = p_at
	_wait = p_wait
	add_child(Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadow"))))
	animator = Entity.CharacterAnimator.new(p_who)
	animator.dir = L.SEA
	# (Not all in step.)
	animator.time = p_wait
	add_child(animator.sprite)
	cull_box = Depth.Rect.new(Actor.CAST_BOX.x, Actor.CAST_BOX.y, Actor.CAST_BOX.w, Actor.CAST_BOX.h)
	set_grid_position(x, y)
	var p: Buildings.BuildingPlacement = on.placement
	var d: Buildings.BuildingDef = Buildings.BUILDINGS[p.kind]
	z = d.height
	prev_z = z
	depth_bias = p.i + d.a + p.j + d.b - x - y + L.OVER
	fade = 0.0
	sync(1)


## He is out, and has turned.
var turned: bool:
	get:
		return _since >= L.TURN_BACK


func update(dt: float) -> void:
	if _wait > 0:
		_wait -= dt
		return
	_since += dt
	_solid += ((Config.OCCLUSION.FADED_ALPHA if on.hides else 1.0) - _solid) * JsMath.min(1.0, dt * Config.OCCLUSION.FADE_RATE)
	fade = JsMath.min(1.0, _since / L.COME) * _solid
	var dir: String = animator.dir
	if turned:
		dir = SvProjection.dir_from_grid_vector(_at.gx - gx, _at.gy - gy, dir)
	animator.play("idle", dir)
	animator.update(dt)
