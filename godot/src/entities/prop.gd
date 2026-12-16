## Port of src/entities/prop.ts
class_name PropEntity
extends Entity
## Static scenery: trees, bushes, poles, fountains, forest trees, the exit landmarks.
## (`kind` is a SpriteKey, a String; `map_prop` may be null.)

var sprite: Sprite2D
var kind: String
var map_prop: GameMap.MapProp


func _init(p_kind: String, variant: int, p_gx: float, p_gy: float, p_map_prop: GameMap.MapProp, p_fadeable: bool) -> void:
	kind = p_kind
	map_prop = p_map_prop
	sprite = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name(kind, variant)))
	# sprite.roundPixels = true: the logical view snaps.
	add_child(sprite)
	set_grid_position(p_gx, p_gy)
	fadeable = p_fadeable
	var def: Manifest.SpriteDef = Manifest.SPRITES[kind]
	cull_box = Depth.Rect.new(-def.anchor_x, -def.anchor_y, def.w, def.h)
	sync(1)
