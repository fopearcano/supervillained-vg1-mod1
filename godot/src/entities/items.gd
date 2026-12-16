## Port of src/entities/items.ts
class_name Items
extends RefCounted
## Things lying on a stage: the treats, the poop piles and the story's hidden kit pieces.
##
## (The TS module's classes are the inner classes `Items.Treat`, `Items.PoopPile`, `Items.HiddenItem`, each an Entity;
## its function `dropPile` is `Items.drop_pile`. A PoopSurface is a String ("low", "medium", "heavy"), a SpriteKey a
## String; a pile's footprint is the Dictionary `{ "radius", "strength" }` GameMap.poop_footprint gives. The private
## members are `_t` (Treat, HiddenItem), `_tick`, `_fade_out` (PoopPile), `_shadow`, `_shown` (HiddenItem). PIXI
## `alpha` of a sprite is its `modulate.a`, `tint` its `self_modulate`, `sprite.y` its `position.y`, `scale.set(s)`
## its `scale`.)


## A bone floating above the ground. `phase`: where its bob starts (s); the story's treats give
## their own, drawn with their stage's seed (story/walk/forage.ts), the Green Zone's a random one.
class Treat extends Entity:
	var _t: float
	var sprite: Sprite2D
	## Where its bob started (a stage visited again lays it as it was).
	var phase: float

	func _init(p_gx: float, p_gy: float, p_phase: float = SvRandom.random() * 6) -> void:
		phase = p_phase
		_t = p_phase
		var shadow: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowSmall")))
		sprite = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("treat")))
		add_child(shadow)
		add_child(sprite)
		set_grid_position(p_gx, p_gy)
		cull_box = Depth.Rect.new(-7, -14, 14, 16)

	func update(dt: float) -> void:
		_t += dt
		sprite.position.y = -4 - JsMath.round((JsMath.sin(_t * 3.2) + 1) * (Config.TREAT.BOB / 2))


## A poop pile. Its pollution stain slowly spreads until a pee neutralizes it.
class PoopPile extends Entity:
	var sprite: Sprite2D
	var base_radius: float
	var strength: float
	var age: float = 0.0
	var radius: float
	var cleaned: bool = false
	var _tick: float = 0.0
	var _fade_out: float = 0.0
	## A PoopSurface: "low" | "medium" | "heavy".
	var surface: String

	## `footprint`: `{ "radius", "strength" }`.
	func _init(p_gx: float, p_gy: float, p_surface: String, footprint: Dictionary) -> void:
		surface = p_surface
		sprite = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("poop")))
		add_child(sprite)
		set_grid_position(p_gx, p_gy)
		depth_bias = -0.3
		base_radius = footprint["radius"]
		strength = footprint["strength"]
		radius = footprint["radius"]
		cull_box = Depth.Rect.new(-5, -9, 10, 10)
		# Hidden in bushes / tall grass.
		if surface == "low":
			sprite.modulate.a = 0.75

	## Spreads pollution over time. Returns true while the entity should stay alive.
	func step(dt: float, map: GameMap) -> bool:
		if cleaned:
			_fade_out += dt
			sprite.modulate.a = JsMath.max(0, 1 - _fade_out * 2.5)
			var s: float = 1 + _fade_out * 0.6
			sprite.scale = Vector2(s, s)
			return _fade_out < 0.4
		age += dt
		_tick += dt
		if _tick >= Config.POOP.GROW_TICK:
			_tick = 0.0
			var g: float = JsMath.min(1, age / Config.POOP.GROW_TIME)
			radius = base_radius * (1 + (Config.POOP.GROW_FACTOR - 1) * g)
			map.stamp_dirt(gx, gy, radius, strength)
		return true


## A pile dropped on a stage: its surface where it lands, its footprint, the stain stamped at once.
## The Green Zone's (systems/green_zone/rules.gd drop_poop) and the story's (story/walk/forage.gd).
## `stage`: any object with `map` (a GameMap) and `add_entity(e)`.
static func drop_pile(stage: Object, x: float, y: float) -> PoopPile:
	var map: GameMap = stage.map
	var surface: String = map.poop_surface_at(x, y)
	var footprint: Dictionary = map.poop_footprint(surface)
	var pile: PoopPile = PoopPile.new(x, y, surface, footprint)
	stage.add_entity(pile)
	map.stamp_dirt(pile.gx, pile.gy, footprint["radius"], footprint["strength"])
	return pile


## A thing lying hidden on the ground (a piece of the knight's kit: story/walk/forage.ts): unseen
## until he is near (`reveal`), then fading in over STORY.KIT.FADE s, with a glint now and then.
## Not solid; it lies still.
class HiddenItem extends Entity:
	var sprite: Sprite2D
	var _shadow: Sprite2D
	var _t: float = 0.0
	## How much of it shows (0 to 1).
	var _shown: float = 0.0
	## He is near enough to see it.
	var reveal: bool = false

	## `key`: a SpriteKey.
	func _init(key: String, p_gx: float, p_gy: float) -> void:
		_shadow = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowSmall")))
		sprite = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name(key)))
		add_child(_shadow)
		add_child(sprite)
		set_grid_position(p_gx, p_gy)
		depth_bias = -0.2
		cull_box = Depth.Rect.new(-12, -14, 24, 16)
		# Hidden by its sprites: the world's culling owns `visible`.
		_shadow.visible = false
		sprite.visible = false

	func update(dt: float) -> void:
		_t += dt
		var step: float = dt / Config.STORY.KIT.FADE
		_shown = JsMath.max(0, JsMath.min(1, _shown + (step if reveal else -step)))
		_shadow.visible = _shown > 0
		sprite.visible = _shadow.visible
		sprite.modulate.a = _shown
		_shadow.modulate.a = _shown * 0.8
		# A glint: a moment brighter every GLINT s.
		sprite.self_modulate = Color.hex(0xffffe0ff) if JsMath.rem(_t, Config.STORY.KIT.GLINT) < 0.12 else Color.hex(0xffffffff)
