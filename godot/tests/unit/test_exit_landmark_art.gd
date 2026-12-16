## Port of tests/exitLandmarkArt.test.ts: EnvironmentLandmarks (godot/src/core/assets/environment_landmarks.gd).
## The variant contract is ported as it is. The TS's other it()s draw with LEVEL_1.palette (drawExitLandmark,
## drawCityGate, drawGardenWicket): they come in phase 04 with LEVEL_1 (FILES.md, tests table). Until then the same
## rules are checked here on the drawings the port shows, the baked ones (Build.baked: `exitLandmark_<v>`, and the
## story props `gate_0` and `wicket_0`, which are drawCityGate and drawGardenWicket), in the palette the Green Zone
## builds from LEVEL_1.palette in each bank (BakedPixels).
extends TestCase

var FRAME: EnvironmentLandmarks.LandmarkFrame = EnvironmentLandmarks.EXIT_LANDMARK_FRAME

func test_has_a_stable_complete_style_orientation_piece_variant_contract() -> void:
	var variants: Array[int] = []
	for style: String in EnvironmentLandmarks.EXIT_LANDMARK_STYLES:
		for orientation: String in EnvironmentLandmarks.ORIENTATIONS:
			for part: String in EnvironmentLandmarks.PARTS:
				var variant: int = EnvironmentLandmarks.exit_landmark_variant(style, orientation, part)
				variants.append(variant)
				var info: EnvironmentLandmarks.ExitLandmarkInfo = EnvironmentLandmarks.exit_landmark_variant_info(variant)
				check_eq([info.style, info.orientation, info.part], [style, orientation, part])
	var unique: Dictionary[int, bool] = {}
	for v: int in variants:
		unique[v] = true
	check_eq(unique.size(), EnvironmentLandmarks.EXIT_LANDMARK_VARIANTS)
	var sorted: Array = StableSort.sort(variants.duplicate(), func(a: int, b: int) -> int: return a - b)
	check_eq(sorted, range(EnvironmentLandmarks.EXIT_LANDMARK_VARIANTS))

## Godot-only: the TS's RangeError (push_error and null here) for a variant outside the contract.
func test_a_variant_outside_the_contract_is_an_error() -> void:
	for bad: float in [-1.0, 40.0, 1.5, NAN, INF]:
		expect_errors(1, func() -> void:
			check(EnvironmentLandmarks.exit_landmark_variant_info(bad) == null, str(bad))
			check(str(logged_errors.back()).contains("bad exit-landmark variant %s" % JsNumber.to_str(bad)), str(logged_errors.back())))
	expect_errors(1, func() -> void: check_eq(EnvironmentLandmarks.exit_landmark_frame_name(40), ""))

# The TS's LEVEL_1 cases (phase 04): 'draws every variant at the manifest geometry with visible, distinct pieces',
# 'keeps the feet of the central walk-through passage visually open', 'draws nothing of the front piece over the feet
# of someone standing in the passage', 'paints map gates at the same native size and leaves transparent gaps between
# wicket bars'. Their rules over the baked drawings:

func _drawn(pal: Dictionary, style: String, orientation: String, part: String) -> Image:
	var v: int = EnvironmentLandmarks.exit_landmark_variant(style, orientation, part)
	return BakedPixels.image(Build.baked(Manifest.sprite_name("exitLandmark", v), pal))

func test_the_baked_drawings_of_every_variant_have_the_manifest_geometry_with_visible_distinct_pieces() -> void:
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		for style: String in EnvironmentLandmarks.EXIT_LANDMARK_STYLES:
			for orientation: String in EnvironmentLandmarks.ORIENTATIONS:
				var back: Image = _drawn(pal, style, orientation, "back")
				var front: Image = _drawn(pal, style, orientation, "front")
				for pair: Array in [["back", back], ["front", front]]:
					var image: Image = pair[1]
					var what: String = "%s/%s/%s" % [style, orientation, pair[0]]
					check_eq([image.get_width(), image.get_height()], [FRAME.w, FRAME.h], what)
					var opaque: int = 0
					for y: int in image.get_height():
						for x: int in image.get_width():
							if BakedPixels.alpha(image, x, y) > 0:
								opaque += 1
					check(opaque > 20, "%s: %d opaque px" % [what, opaque])
				check(back.get_data() != front.get_data(), "%s/%s: back and front differ" % [style, orientation])

func test_the_baked_drawings_keep_the_feet_of_the_central_walk_through_passage_visually_open() -> void:
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		for style: String in EnvironmentLandmarks.EXIT_LANDMARK_STYLES:
			for orientation: String in EnvironmentLandmarks.ORIENTATIONS:
				var images: Array[Image] = [_drawn(pal, style, orientation, "back"), _drawn(pal, style, orientation, "front")]
				var opaque: int = 0
				var samples: int = 0
				for y: int in range(FRAME.anchor_y - 9, FRAME.anchor_y + 3):
					for x: int in range(FRAME.anchor_x - 4, FRAME.anchor_x + 5):
						samples += 1
						if images.any(func(image: Image) -> bool: return BakedPixels.alpha(image, x, y) > 0):
							opaque += 1
				# Gangplank boards or dream fragments may touch the ground, but never close the passage.
				check(opaque < samples * 0.45, "%s/%s: %d of %d" % [style, orientation, opaque, samples])

func test_the_baked_front_pieces_draw_nothing_over_the_feet_of_someone_standing_in_the_passage() -> void:
	# The front piece sorts in front of whoever stands at the goal: ground art there (planks,
	# rubble) belongs to the back piece, drawn under him.
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		for style: String in EnvironmentLandmarks.EXIT_LANDMARK_STYLES:
			for orientation: String in EnvironmentLandmarks.ORIENTATIONS:
				var front: Image = _drawn(pal, style, orientation, "front")
				var opaque: int = 0
				for y: int in range(FRAME.anchor_y - 4, FRAME.anchor_y + 3):
					for x: int in range(FRAME.anchor_x - 3, FRAME.anchor_x + 4):
						if BakedPixels.alpha(front, x, y) > 0:
							opaque += 1
				check_eq(opaque, 0, "%s/%s" % [style, orientation])

func test_the_baked_map_gates_have_the_native_size_and_transparent_gaps_between_wicket_bars() -> void:
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		var city: Image = BakedPixels.image(Build.baked("gate_0", pal))
		var wicket: Image = BakedPixels.image(Build.baked("wicket_0", pal))
		check_eq([city.get_width(), city.get_height()], [64, 66])
		check_eq([wicket.get_width(), wicket.get_height()], [30, 24])
		for gap: int in [10, 14, 19]:
			check_eq(BakedPixels.alpha(wicket, gap, 13), 0, "space beside bar at %d" % gap)
