## Port of src/entities/effects/forageFx.ts
## A treat eaten and a poop dropped: the popups and the bursts the Green Zone (core/flow/green_zone/green_zone_fx.gd)
## and the story's walks (story/walk/forage.gd) show for them.
##
## (The module's functions are the statics `ForageFx.treat_fx`, `ForageFx.poop_fx`; its private `at` is `ForageFx.at`,
## its result `{ x, y, gy }` the inner class `ForageFx.At` (an `SvProjection.Vec2` with `gy`); `TREAT_SPARKS` a
## const. A PoopSurface is a String ("low", "medium", "heavy"). A burst's options are Particles' Dictionary.)
class_name ForageFx
extends RefCounted

## The sparks of an eaten treat: the Green Zone's geometric confetti.
const TREAT_SPARKS: Array[float] = [0xff9a1f, 0xb040ff, 0x6ad8ff, 0xff4fa8, 0xffe23a]

## A screen point lifted over its tile (the TS `{ x, y, gy }`): `gy` the tile's own screen y.
class At extends SvProjection.Vec2:
	var gy: float

	func _init(p_x: float, p_y: float, p_gy: float) -> void:
		super(p_x, p_y)
		gy = p_gy

## A grid point lifted `lift` px over its tile, with the tile's own screen y (the curved world's drop).
static func at(x: float, y: float, lift: float = 0) -> At:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
	return At.new(s.x, s.y - lift, s.y)

## A treat eaten at (x, y) (grid): the big bone over the dog, one at a time (a run of treats does
## not stack them over him and his bubble), and the confetti. The Green Zone's (core/flow/green_zone/
## green_zone_fx.gd) and the story's walks' (story/walk/forage.gd).
static func treat_fx(popups: Popups, particles: Particles, x: float, y: float) -> void:
	var p: At = ForageFx.at(x, y, 26)
	popups.icon("treat", p.x, p.y - 8, 3, Config.FX.POPUP_TIME, -10, "treat", p.gy)
	particles.burst(p.x, p.y, {
		"count": 14,
		"textures": ["tri", "cross", "ring", "pixel"],
		"colors": TREAT_SPARKS,
		"speed": [40, 90],
		"life": [0.5, 0.9],
		"drag": 3,
		"spread": 6,
	})

## A poop dropped at (x, y) (grid) on `surface`: the icon, the dirt flying, and HIDDEN! in a bush
## or tall grass, ON THE PATH! on a path. The camera's shake is the caller's (FX.SHAKE_POOP).
static func poop_fx(popups: Popups, particles: Particles, x: float, y: float, surface: String) -> void:
	var p: At = ForageFx.at(x, y, 30)
	popups.icon("poop", p.x, p.y, 3, Config.FX.POPUP_TIME, -8, "", p.gy)
	var g: At = ForageFx.at(x, y)
	particles.burst(g.x, g.y, {
		"count": 10,
		"textures": ["pixel"],
		"colors": [0x6e4a1c, 0x8f6a30, 0x4a2e0e],
		"speed": [20, 50],
		"life": [0.4, 0.7],
		"gravity": 120,
		"angle": [-PI * 0.95, -PI * 0.05],
	})
	var label: String = "HIDDEN!" if surface == "low" else ("ON THE PATH!" if surface == "heavy" else "")
	if label != "":
		popups.text(label, p.x, p.y - 30, {"color": Config.C.green if surface == "low" else Config.C.orange,
			"glow": "self"}, 1.2, -10, false, p.gy)
