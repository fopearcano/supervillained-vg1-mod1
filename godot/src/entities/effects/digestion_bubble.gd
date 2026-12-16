## Port of src/entities/effects/digestionBubble.ts
## The digestion warning: a thought bubble above Zampanò's head, blinking while the warning is
## low, steady above 1, hidden when there is none. In GameFx.above.
##
## (The private `bubble` is `_bubble`, a Sprite2D at its texture's anchor (`Entity.texture_sprite`).)
class_name DigestionBubble
extends Node2D

var _bubble: Sprite2D
## The curved world (World.curve): the bubble follows his feet's drop.
var ground: SvCurve.CurvedGround = SvCurve.FLAT_GROUND

func _init() -> void:
	_bubble = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("thought")))
	_bubble.visible = false
	_bubble.scale = Vector2(2, 2)
	add_child(_bubble)

## `w` is the digestion warning (below 0: none); `time` the effects' clock.
func update(w: float, player: Zampano, time: float) -> void:
	# Digestion warning bubble above Zampanò's head.
	if w >= 0:
		var f: SvProjection.Vec2 = SvProjection.grid_to_screen(player.gx, player.gy)
		var s: SvProjection.Vec2 = SvProjection.Vec2.new(f.x, f.y + ground.drop_at(f.x, f.y))
		_bubble.visible = w > 1 or JsMath.rem(floorf(time * 8), 2) == 0
		_bubble.position = Vector2(JsMath.round(s.x + 6), JsMath.round(s.y - 34 - absf(JsMath.sin(time * 6)) * 2))
	else:
		_bubble.visible = false
