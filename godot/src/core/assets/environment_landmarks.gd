## Port of src/core/assets/environmentLandmarks.ts
## Semantic walk-through thresholds. They are scenery only: never map props or collision.
##
## Godot: the rules are ported (the styles, the frame contract, the variant numbering, the frame names a bank's
## `landmarks` supplement may list, and `exitLandmarkArt`'s choice between a delivered drawing and the drawing in code);
## the drawings are not (DECISIONS.md, "Art from ChatGPT, maps by Claude"): `drawExitLandmark`, `drawCityGate`,
## `drawGardenWicket` and their helpers (`DEFAULTS`, `landmarkSwatch`, `outline`, `Point`, `INK`, `BRASS`, `IRON`,
## `VERDIGRIS`, `pier`, `timber`, `beam`, `sprig`, `lantern`, `plaque`, `ropeLashing`, `pennant`, `colors`, `Points`,
## `posts`, `archY`, `arch`) are the PNGs baked from the TS (godot/art-baked/placeholders/, `Build.baked`): the
## drawing of variant v in a palette is the baked `exitLandmark_<v>` of that palette (the gate and the wicket are the
## story props `gate_0` and `wicket_0`, baked with the level textures).
## The TS types are Strings (`ExitLandmarkStyle`, `ExitLandmarkOrientation`, `ExitLandmarkPart`); the frame contract
## `EXIT_LANDMARK_FRAME` is a `LandmarkFrame` (`anchorX`, `anchorY` as `anchor_x`, `anchor_y`); the object
## `exitLandmarkVariantInfo` returns is an `ExitLandmarkInfo`; a `DeliveredLandmark` holds its picture as the place it
## is drawn from (`Textures.Region`, the TS `PixelBuffer`). A TS RangeError is push_error with the TS message plus a
## null (or "") return (godot/CLAUDE.md, rule 6).
## Renamed (GDScript names): `exitLandmarkVariant`, `exitLandmarkVariantInfo`, `exitLandmarkFrameName`,
## `exitLandmarkArt` are `exit_landmark_variant`, `exit_landmark_variant_info`, `exit_landmark_frame_name`,
## `exit_landmark_art`.
class_name EnvironmentLandmarks
extends RefCounted

## The threshold frame's contract (the TS `{ w, h, anchorX, anchorY }`).
class LandmarkFrame extends RefCounted:
	var w: int
	var h: int
	var anchor_x: int
	var anchor_y: int

	func _init(p_w: int, p_h: int, p_anchor_x: int, p_anchor_y: int) -> void:
		w = p_w
		h = p_h
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y


## What exitLandmarkVariantInfo gives: `{ style, orientation, part }`.
class ExitLandmarkInfo extends RefCounted:
	var style: String
	var orientation: String
	var part: String

	func _init(p_style: String, p_orientation: String, p_part: String) -> void:
		style = p_style
		orientation = p_orientation
		part = p_part


## A delivered piece: its drawing and the frame it was cut from.
class DeliveredLandmark extends RefCounted:
	var w: int
	var h: int
	var anchor_x: int
	var anchor_y: int
	var image: Textures.Region

	func _init(p_w: int, p_h: int, p_anchor_x: int, p_anchor_y: int, p_image: Textures.Region) -> void:
		w = p_w
		h = p_h
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y
		image = p_image


## Semantic walk-through thresholds. They are scenery only: never map props or collision.
const EXIT_LANDMARK_STYLES: Array[String] = ["park", "ivy", "gangplank", "camp", "courtyard", "palace", "breach",
	"shattered", "storehouse", "brokenGate"]

## One common frame contract lets every style/orientation share a single SpriteDef.
static var EXIT_LANDMARK_FRAME: LandmarkFrame = LandmarkFrame.new(72, 68, 36, 60)
static var EXIT_LANDMARK_TOP: int = EXIT_LANDMARK_FRAME.anchor_y
## Equal and opposite biases put the player between the separately sorted threshold pieces.
const EXIT_LANDMARK_DEPTH_BIAS: float = 0.6
static var EXIT_LANDMARK_VARIANTS: int = EXIT_LANDMARK_STYLES.size() * 2 * 2

const ORIENTATIONS: Array[String] = ["NE", "NW"]
const PARTS: Array[String] = ["back", "front"]


## Stable atlas variant: style-major, then orientation, then back/front.
static func exit_landmark_variant(style: String, orientation: String, part: String) -> int:
	return ((EXIT_LANDMARK_STYLES.find(style) * ORIENTATIONS.size() + ORIENTATIONS.find(orientation)) * PARTS.size()) \
		+ PARTS.find(part)


## The style, orientation and part of a variant; null (with the TS's RangeError logged) for a bad one.
static func exit_landmark_variant_info(variant: float) -> ExitLandmarkInfo:
	if variant != floorf(variant) or is_inf(variant) or variant < 0 or variant >= EXIT_LANDMARK_VARIANTS:
		push_error("bad exit-landmark variant %s" % JsNumber.to_str(variant))
		return null
	var v: int = int(variant)
	var part: String = PARTS[v % 2]
	var pair: int = floori(float(v) / 2.0)
	var orientation: String = ORIENTATIONS[pair % 2]
	var style: String = EXIT_LANDMARK_STYLES[floori(float(pair) / 2.0)]
	return ExitLandmarkInfo.new(style, orientation, part)


## The frame a delivered drawing of a threshold piece has in a bank's `landmarks` supplement
## (core/assets/environment.gd; the art brief's key: docs/art-brief/): `exit_<style>_<NE|NW>_<back|front>`.
## "" (with the error logged) for a bad variant.
static func exit_landmark_frame_name(variant: float) -> String:
	var info: ExitLandmarkInfo = exit_landmark_variant_info(variant)
	if info == null:
		return ""
	return "exit_%s_%s_%s" % [info.style, info.orientation, info.part]


## Every frame name a landmarks supplement may list, in variant order.
static var EXIT_LANDMARK_FRAME_NAMES: Array[String] = _frame_names()

static func _frame_names() -> Array[String]:
	var out: Array[String] = []
	for v: int in EXIT_LANDMARK_VARIANTS:
		out.append(exit_landmark_frame_name(v))
	return out


## A threshold piece's picture: the bank's delivered drawing when its `landmarks` supplement lists
## the piece at the threshold's exact frame (EXIT_LANDMARK_FRAME), else the drawing in code (here: the baked drawing of
## the palette, `Build.baked`; null, with its warning, if the bake lacks it). Only the picture changes: the piece stays
## scenery, never a map prop, so it blocks nothing.
static func exit_landmark_art(pal: Dictionary, variant: int, delivered: Dictionary[String, DeliveredLandmark]) -> Textures.Region:
	var frame: DeliveredLandmark = delivered.get(exit_landmark_frame_name(variant))
	var w: int = EXIT_LANDMARK_FRAME.w
	var h: int = EXIT_LANDMARK_FRAME.h
	var anchor_x: int = EXIT_LANDMARK_FRAME.anchor_x
	var anchor_y: int = EXIT_LANDMARK_FRAME.anchor_y
	if frame != null and frame.w == w and frame.h == h and frame.anchor_x == anchor_x and frame.anchor_y == anchor_y \
			and frame.image.w == w and frame.image.h == h:
		return frame.image
	return Build.baked(Manifest.sprite_name("exitLandmark", variant), pal)
