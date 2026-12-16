## Port of src/systems/story/headGearPose.ts
## Where the bucket (1.1) or the great helm (2.1) sits on Zampanò's head, relative to his feet, and
## how far it has tipped. Pure (godot/tests/unit/test_head_gear.gd); entities/head_gear.gd applies it to the sprite.
##
## (A module with no class: `class_name HeadGearPose`, its function static. The interfaces GearPose and WornInput are
## the inner classes `HeadGearPose.GearPose` and `HeadGearPose.WornInput` (WornInput's keys in snake_case: `scale_x`,
## `scale_y`, `offset_x`); `fit` is a `Manifest.HeadFit`, `dir` a Dir8 (String). TIP is a Dictionary of the eight
## directions. Renamed (GDScript names): `wornPose` is the static `HeadGearPose.worn_pose`; its default `out` (a fresh
## `{ x: 0, y: 0, rotation: 0 }`) is a null argument.)
class_name HeadGearPose
extends RefCounted


## The TS interface GearPose.
class GearPose extends RefCounted:
	var x: float
	var y: float
	var rotation: float

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_rotation: float = 0.0) -> void:
		x = p_x
		y = p_y
		rotation = p_rotation


## Which way it tips over his eyes: clockwise when he faces right, the other way when left.
const TIP: Dictionary = {"N": 0.0, "NE": 1.0, "E": 1.0, "SE": 1.0, "S": 0.0, "SW": -1.0, "W": -1.0, "NW": -1.0}


## The TS interface WornInput.
class WornInput extends RefCounted:
	var fit: Manifest.HeadFit
	var dir: String
	var sniffing: bool
	## Px from his eyes to the sprite's anchor while it is pushed up (GEAR_FIT).
	var rest: float
	## How far down it has slid: ctx.visor / STORY.VISOR.MAX, 0..1.
	var down: float
	## His sprite's squash & stretch and tremble (the head moves with them).
	var scale_x: float
	var scale_y: float
	var offset_x: float
	## Extra radians while he walks (the rattle).
	var rattle: float

	func _init(p_fit: Manifest.HeadFit = null, p_dir: String = "S", p_sniffing: bool = false, p_rest: float = 0.0,
			p_down: float = 0.0, p_scale_x: float = 1.0, p_scale_y: float = 1.0, p_offset_x: float = 0.0,
			p_rattle: float = 0.0) -> void:
		fit = p_fit
		dir = p_dir
		sniffing = p_sniffing
		rest = p_rest
		down = p_down
		scale_x = p_scale_x
		scale_y = p_scale_y
		offset_x = p_offset_x
		rattle = p_rattle


static func worn_pose(i: WornInput, out: GearPose = null) -> GearPose:
	if out == null:
		out = GearPose.new(0.0, 0.0, 0.0)
	const G := Config.STORY.HEAD_GEAR
	var k: float = JsMath.max(0.0, JsMath.min(1.0, i.down))
	var eye: PackedFloat64Array = i.fit.eyes[i.dir]
	var ex: float = eye[0]
	var ey: float = eye[1]
	var low: float = i.fit.sniff.get(i.dir, 0.0) if i.sniffing else 0.0
	out.x = JsMath.round(ex * i.scale_x + i.offset_x)
	out.y = JsMath.round((ey + low) * i.scale_y + i.rest + G.DROP * k)
	# Leans back while pushed up, tips forward over his eyes as it slides down.
	var tilt: float = float(TIP[i.dir]) * (G.TILT_DOWN * k - G.TILT_UP * (1.0 - k)) + i.rattle
	out.rotation = JsMath.round(tilt / G.TILT_STEP) * G.TILT_STEP
	return out
