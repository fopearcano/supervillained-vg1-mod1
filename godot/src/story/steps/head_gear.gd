## Port of src/story/steps/headGear.ts
## Script vocabulary: the bucket (1.1) and the great helm (2.1) on Zampanò's head.
##
## (A module: `class_name HeadGearSteps`, its functions static; they act on a scene at run time (no step factory: the
## scripts call them inside a `call`). The TS WeakMap keyed by the scene is the scene's own metadata (`GEAR`: the
## HeadGear), which goes with the scene: never a static Dictionary holding the scene. The gear is a node: one whose
## world was destroyed (the stage changed) may be freed already, and counts as gone, as the TS's old gear is not in the
## new world's entities. A VisorStyle and the TS's 'knock' | 'lift' are Strings; a Point a SvProjection.Vec2 (null: the
## TS's null). Renamed (GDScript names): `putOnHeadGear`, `takeOffHeadGear` are `put_on_head_gear`,
## `take_off_head_gear`; the module's private `current` is `_current`; `_entry` is the WeakMap's `get` (Godot-only).)
class_name HeadGearSteps
extends RefCounted

## The scene's metadata key holding the gear he wears (the TS's WeakMap `gear`).
const GEAR: StringName = &"story_head_gear"


## The gear he wears now on this stage (null when none, or it came off).
static func _current(ctx: StoryScene) -> HeadGear:
	var g: Variant = HeadGearSteps._entry(ctx)
	if not is_instance_valid(g):
		return null
	var gear: HeadGear = g
	return gear if gear.alive and ctx.world != null and ctx.world.entities.has(gear) else null


## Puts the bucket or the great helm on his head; the visor overlay takes its look.
static func put_on_head_gear(ctx: StoryScene, style: String) -> void:
	if ctx.world == null:
		return
	var old: HeadGear = HeadGearSteps._current(ctx)
	if old != null:
		ctx.world.remove_entity(old)
	var g: HeadGear = HeadGear.new(ctx, style)
	ctx.world.add_entity(g)
	ctx.set_meta(GEAR, g)
	ctx.visor_style = style


## Takes it off: 'knock' sends it tumbling away from `from` (a slap) to lie on the ground until
## the stage changes; 'lift' raises it off his head and fades it.
static func take_off_head_gear(ctx: StoryScene, how: String, from: SvProjection.Vec2 = null) -> void:
	var g: HeadGear = HeadGearSteps._current(ctx)
	ctx.remove_meta(GEAR)
	if g == null or not g.worn:
		return
	if how == "knock":
		g.knock(from)
	else:
		g.lift_off()


## `gear.get(ctx)`: the scene's gear, or null (Object.get_meta logs an error for a missing key with a null default).
static func _entry(ctx: StoryScene) -> Variant:
	return ctx.get_meta(GEAR) if ctx.has_meta(GEAR) else null
