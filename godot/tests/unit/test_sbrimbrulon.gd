extends TestCase
## Port of tests/sbrimbrulon.test.ts (Sbrimbrulòn's entries of godot/src/core/assets/manifest.gd, AnimationTiming),
## over the delivered sheets copied into res://art/ (PngPixels.png_size: the TS's `size`, the PNG signature checked
## and the IHDR's width and height). Each it() is a test_* method.

const KEYS: Array[String] = ["sbrimbrulon", "sbrimbrulonKnight"]

## The TS `size`: [width, height] of a PNG, its signature checked.
func _size(path: String) -> Array[int]:
	var s: Vector2i = PngPixels.png_size(path)
	return [s.x, s.y]

# describe('complete Sbrimbrulòn normal and armoured delivery')

func test_has_matching_twelve_action_layouts_native_anchors_and_separate_tired_atlases() -> void:
	for key: String in KEYS:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		var keys: Array[String] = []
		for k: String in def.anims:
			keys.append(k)
		var expected: Array[String] = Manifest.ANIMS.duplicate()
		if key != "sbrimbrulon":
			expected.append_array(Manifest.COMBAT_ANIMS)
		check_eq(keys, expected, key)
		check_eq([def.frame_w, def.frame_h, def.anchor_x, def.anchor_y], [40, 40, 20.0, 36.0], key)
		check_eq(_size(def.sheet), [320, 11 * Manifest.SHEET_DIRS.size() * 40] as Array[int], key)
		check_eq(_size(def.anim_sheets["tired"]), [80, 320] as Array[int], key)
	# toMatchObject: every clip of the plain one in the armoured one, the same.
	var plain: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS["sbrimbrulon"].anims
	var armoured: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS["sbrimbrulonKnight"].anims
	for anim: String in plain:
		check(armoured.has(anim), anim)
		if not armoured.has(anim):
			continue
		var a: Manifest.AnimDef = armoured[anim]
		var p: Manifest.AnimDef = plain[anim]
		check_eq([a.frames, a.loop], [p.frames, p.loop], anim)
		check_bits(a.fps, p.fps, anim)
		if not p.frame_durations_ms.is_empty():
			check_eq(a.frame_durations_ms, p.frame_durations_ms, anim)

func test_loops_both_eight_frame_idles_at_authored_holds() -> void:
	for key: String in KEYS:
		var anims: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS[key].anims
		var idle: Manifest.AnimDef = anims["idle"]
		check_eq(AnimationTiming.animation_frame(idle, 0.099), 0, key)
		check_eq(AnimationTiming.animation_frame(idle, 0.100), 1, key)
		for clip: Manifest.AnimDef in [idle, anims["sit"]]:
			check_eq(clip.frames, 8, key)
			check_eq(AnimationTiming.animation_frame(clip, AnimationTiming.animation_duration(clip) + 0.005), 0, key)

func test_holds_the_last_frame_of_authored_one_shots_until_the_caller_resumes_behavior() -> void:
	for key: String in KEYS:
		for action: String in ["pee", "poop", "bark", "fetch", "hurt"]:
			var clip: Manifest.AnimDef = Manifest.CHARACTERS[key].anims[action]
			check_eq(clip.loop, false, "%s %s" % [key, action])
			check_eq(AnimationTiming.animation_frame(clip, AnimationTiming.animation_duration(clip) + 0.01), clip.frames - 1,
				"%s %s" % [key, action])
