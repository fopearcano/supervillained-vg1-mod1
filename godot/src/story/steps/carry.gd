## Port of src/story/steps/carry.ts
## Script vocabulary: what Zampanò carries, shown over his head (entities/carried_label.gd).
##
## (A module: `class_name CarrySteps`, its functions static; `carry` and `dropCarried` are step factories (S,
## story/steps/s.gd, gives them to the scripts: `call`s, kind "Object"), `carrying`, `mouthFull` and `setCarried` act on a scene at run time.
## The TS WeakMap keyed by the scene is the scene's own metadata (`CARRIED`: a Dictionary {"label": CarriedLabel,
## "text": String, "mouth": bool}), which goes with the scene: never a static Dictionary holding the scene. The label
## is a node: a label whose world was destroyed (the stage changed) may be freed already, and counts as not in the
## world, as the TS's old label is not in the new world's entities. Renamed (GDScript names): `mouthFull`, `setCarried`,
## `dropCarried` are `mouth_full`, `set_carried`, `drop_carried`; the module's private `drop` is `_drop`; `_entry` is the
## WeakMap's `get` and `_in_world` the `ctx.world?.entities.includes(label)` the TS writes three times (Godot-only). A
## text is a String, or null for the TS's null.)
class_name CarrySteps
extends RefCounted

## The scene's metadata key holding what he carries (the TS's WeakMap `carried`).
const CARRIED: StringName = &"story_carried"


static func _drop(ctx: StoryScene) -> void:
	var c: Variant = CarrySteps._entry(ctx)
	ctx.remove_meta(CARRIED)
	if c != null and CarrySteps._in_world(ctx, (c as Dictionary)["label"]):
		ctx.world.remove_entity((c as Dictionary)["label"])


## What he carries now (the label's text, without the brackets), or null.
static func carrying(ctx: StoryScene) -> Variant:
	var c: Variant = CarrySteps._entry(ctx)
	return (c as Dictionary)["text"] if c != null and CarrySteps._in_world(ctx, (c as Dictionary)["label"]) else null


## He carries it in his mouth (7.9's sacks): he cannot eat a treat on the way (story/walk/forage.gd).
## A thing carried otherwise (a bowl, a word for the camp, the ball) leaves room for a treat.
static func mouth_full(ctx: StoryScene) -> bool:
	var c: Variant = CarrySteps._entry(ctx)
	return c != null and bool((c as Dictionary)["mouth"]) and CarrySteps._in_world(ctx, (c as Dictionary)["label"])


## Shows `text` over his head now (null: nothing), as the steps `carry` and `drop_carried` do.
## `mouth`: it fills his mouth (`mouth_full`).
static func set_carried(ctx: StoryScene, text: Variant, mouth: bool = false) -> void:
	CarrySteps._drop(ctx)
	if text == null or ctx.world == null:
		return
	var label: CarriedLabel = CarriedLabel.new(ctx, "[%s]" % str(text))
	ctx.world.add_entity(label)
	ctx.set_meta(CARRIED, {"label": label, "text": text, "mouth": mouth})


## He picks it up: the label shows above him until `drop_carried()` (or the stage changes).
static func carry(text: String) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: CarrySteps.set_carried(ctx, text))


static func drop_carried() -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: CarrySteps._drop(ctx))


## `carried.get(ctx)`: the scene's entry, or null (Object.get_meta logs an error for a missing key with a null default).
static func _entry(ctx: StoryScene) -> Variant:
	return ctx.get_meta(CARRIED) if ctx.has_meta(CARRIED) else null


## `ctx.world?.entities.includes(label)`: the label (a node, maybe freed with an old world) among the world's entities.
static func _in_world(ctx: StoryScene, label: Variant) -> bool:
	return ctx.world != null and is_instance_valid(label) and ctx.world.entities.has(label)
