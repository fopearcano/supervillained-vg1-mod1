## Port of src/entities/entity.ts
class_name Entity
extends Node2D
## Base for everything that lives in the depth-sorted object layer: a Node2D (the TS's PIXI Container) that owns its
## sprites (shadow, then body) as children. Positions are in grid space; `z` lifts the sprite
## (jumps, bobbing items). The fixed step moves it (`update`, or its owner's `step`); `sync` places
## it at the interpolated position when the frame renders.
##
## Godot: the TS module's `nextId` is the static `_next_id` (`reset_ids_for_tests()` puts it back to 1); the TS
## `setPosition` (Node2D's `set_position` in Godot) is `set_grid_position`; `cullBox` is a `Depth.Rect`; `sync` keeps the
## two doubles it placed the node at in `pos_x`, `pos_y` (a node's position is float32: World reads those back, never
## the node's); PIXI `alpha` is `modulate.a`, `visible` is Node2D's. `destroy()` is PIXI's destroy: the node leaves its
## parent now and is freed at the end of the frame (`queue_free`, with its children). `Depth.compare_depth` and
## `Depth.occludes` read `gx`, `gy`, `depth_bias` and `id` of an Entity as of any Sortable. `texture_sprite` (Godot-only)
## is PIXI's `new Sprite(texture)`: a Sprite2D showing the texture with its default anchor as `offset`.
##
## The TS module's `CharacterAnimator` is the inner class `Entity.CharacterAnimator` (it owns its `sprite`, a Sprite2D);
## its getters `definition` and `finished` are read-only properties.

static var _next_id: int = 1

static func _take_id() -> int:
	var n: int = _next_id
	_next_id += 1
	return n

## Godot-only: the id counter back to 1 (tests and dumps that compare ids).
static func reset_ids_for_tests() -> void:
	_next_id = 1

## Godot-only: PIXI's `new Sprite(texture)` (`roundPixels` is the logical view's own pixel snap): the texture drawn
## with its default anchor at the node's origin (godot/CLAUDE.md, rule 9).
static func texture_sprite(tex: Textures.Tex) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	s.texture = tex.texture
	s.offset = Vector2(-tex.anchor_x, -tex.anchor_y)
	return s


var id: int = Entity._take_id()
var gx: float = 0.0
var gy: float = 0.0
var z: float = 0.0
var prev_x: float = 0.0
var prev_y: float = 0.0
var prev_z: float = 0.0
var depth_bias: float = 0.0
var alive: bool = true
## Tall objects fade out when they hide Zampanò.
var fadeable: bool = false
## Current/target alpha for occlusion fading.
var fade: float = 1.0
var fade_target: float = 1.0
## Approx. sprite box relative to the anchor (for culling and occlusion), in px.
var cull_box: Depth.Rect = Depth.Rect.new(-16, -32, 32, 32)
## Kept off the stage's drawing (a mini-game draws him on its board: MiniGame.hidesPlayer).
## Drawing only: he still moves, collides and is followed by the camera.
var off_stage: bool = false
## Godot-only: the doubles `sync` last placed the node at (the TS reads its own `position` back: a double in PIXI).
var pos_x: float = 0.0
var pos_y: float = 0.0
## Godot-only (speed: World's header): the order the World added it in (`entities`' order), and the stamp of the
## World's last cull test of it.
var world_serial: int = 0
var cull_stamp: int = 0


## The TS `setPosition(gx, gy)`.
func set_grid_position(p_gx: float, p_gy: float) -> void:
	prev_x = p_gx
	gx = p_gx
	prev_y = p_gy
	gy = p_gy

func save_prev() -> void:
	prev_x = gx
	prev_y = gy
	prev_z = z

func update(_dt: float) -> void:
	pass

## The interpolated screen point where the sprite is drawn, before rounding (feet, lifted by z).
func screen_point(alpha: float) -> SvProjection.Vec2:
	var x: float = prev_x + (gx - prev_x) * alpha
	var y: float = prev_y + (gy - prev_y) * alpha
	var lift: float = prev_z + (z - prev_z) * alpha  # `z` in the TS: the member's name here
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
	return SvProjection.Vec2.new(s.x, s.y - lift)

## Places the view at the interpolated position.
func sync(alpha: float) -> void:
	var s: SvProjection.Vec2 = screen_point(alpha)
	pos_x = JsMath.round(s.x)
	pos_y = JsMath.round(s.y)
	position = Vector2(pos_x, pos_y)
	modulate.a = fade

func screen_rect() -> Depth.Rect:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	return Depth.Rect.new(s.x + cull_box.x, s.y - z + cull_box.y, cull_box.w, cull_box.h)

func destroy() -> void:
	alive = false
	# super.destroy({ children: true }): out of its parent now, freed with its children at the end of the frame.
	var parent: Node = get_parent()
	if parent != null:
		parent.remove_child(self)
	queue_free()


## Plays a character's directional animations from the texture registry.
## (PIXI's Sprite takes its anchor from its first texture, a fraction of its size, and keeps that fraction when its
## texture changes: `_anchor_fx`, `_anchor_fy`; each frame is drawn with that fraction of its own size as offset.)
class CharacterAnimator extends RefCounted:
	var sprite: Sprite2D
	## An AnimName.
	var anim: String = "idle"
	## A Dir8.
	var dir: String = "S"
	var time: float = 0.0
	## Playback speed multiplier.
	var speed: float = 1.0
	## A CharacterKey.
	var key: String
	var _anchor_fx: float = 0.0
	var _anchor_fy: float = 0.0

	func _init(p_key: String) -> void:
		key = p_key
		var tex: Textures.Tex = Textures.textures.get_tex(Manifest.texture_name(key, "idle", "S", 0))
		sprite = Sprite2D.new()
		sprite.centered = false
		_anchor_fx = tex.anchor_x / tex.width()
		_anchor_fy = tex.anchor_y / tex.height()
		_show(tex)
		# sprite.roundPixels = true: the logical view snaps.

	## `p_dir` "" is the TS's default (`dir = this.dir`).
	func play(p_anim: String, p_dir: String = "", restart: bool = false) -> void:
		var d: String = dir if p_dir == "" else p_dir
		var a: String = p_anim
		if not Manifest.CHARACTERS[key].anims.has(a):
			a = "idle"
		if a != anim or restart:
			time = 0.0
		anim = a
		dir = d

	var definition: Manifest.AnimDef:
		get:
			var anims: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS[key].anims
			var def: Manifest.AnimDef = anims.get(anim)
			return def if def != null else anims["idle"]

	var finished: bool:
		get:
			var def: Manifest.AnimDef = definition
			return not def.loop and time >= AnimationTiming.animation_duration(def)

	func update(dt: float) -> void:
		time += dt * speed
		var frame: int = AnimationTiming.animation_frame(definition, time)
		_show(Textures.textures.get_tex(Manifest.texture_name(key, anim, dir, frame)))

	## The TS `sprite.texture = tex`, drawn with the kept anchor fraction (see the class comment).
	func _show(tex: Textures.Tex) -> void:
		sprite.texture = tex.texture
		sprite.offset = Vector2(-_anchor_fx * tex.width(), -_anchor_fy * tex.height())
