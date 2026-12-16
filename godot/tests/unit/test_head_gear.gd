## Port of tests/headGear.test.ts
extends TestCase
## Every it() of tests/headGear.test.ts. The pose (HeadGearPose.worn_pose, godot/src/systems/story/head_gear_pose.gd)
## as the TS checks it; the art cases read the pixels the TS reads: the delivered gear and dog sheets (PngPixels, the
## copies in res://art/) and, where the TS calls the placeholder drawing (drawSandBucket, drawBigHelm), its baked PNG
## (godot/art-baked/placeholders/, Build.baked: the drawing the TS code makes, baked in phase 03; BakedPixels). The TS
## loops making it()s per gear are loops inside one test each. Godot-only: worn_pose over the TS tests' poses and a
## seeded sample of the rest against the TS (fixture story_layout/worn_pose, scripts/godot/dump/story_layout.dump.ts):
## Math.round and + - * / make its numbers, so they are exact (check_bits).

## The bucket on the plain dog (1.1); the helm on the knight (2.1) and, to be safe, the plain dog.
const GEAR: Array[Array] = [
	["sandBucket", "zampano"],
	["bigHelm", "zampanoKnight"],
	["bigHelm", "zampano"],
]

## The gear's drawn rows (the TS `extents`): the top one, the rim (the lowest row nearly as wide as the sprite) and the
## lowest one (the bucket's handle); pixels with alpha above 0 count.
static func extents(img: Image) -> Dictionary:
	var top: int = -1
	var rim: int = -1
	var bottom: int = -1
	var widest: int = 0
	var widths: Array[int] = []
	for y: int in img.get_height():
		var n: int = 0
		for x: int in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				n += 1
		widths.append(n)
		widest = maxi(widest, n)
		if n > 0 and top < 0:
			top = y
		if n > 0:
			bottom = y
	for y: int in widths.size():
		if widths[y] >= widest * 0.7:
			rim = y
	return {"top": top, "rim": rim, "bottom": bottom}

## The placeholder drawing as the TS's g.draw() makes it: its baked image.
static func drawn(key: String) -> Image:
	var r: Textures.Region = Build.baked(key + "_0")
	return BakedPixels.image(r) if r != null else Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)

## The delivered gear's pixels (the TS `deliveredGear`).
static func delivered_gear(key: String) -> Image:
	return PngPixels.decode(Manifest.SPRITES[key].file)

static func pose(skin: String, dir: String, rest: float, down: float, sniffing: bool = false) -> HeadGearPose.GearPose:
	var i: HeadGearPose.WornInput = HeadGearPose.WornInput.new(Manifest.head_fit(skin), dir, sniffing, rest, down, 1, 1, 0, 0)
	return HeadGearPose.worn_pose(i)

# describe('head gear sprites')

func test_match_their_manifest_size() -> void:
	for g: Array in GEAR:
		var key: String = g[0]
		var pb: Image = drawn(key)
		var def: Manifest.SpriteDef = Manifest.SPRITES[key]
		check_eq([pb.get_width(), pb.get_height()], [def.w, def.h], key)
		var e: Dictionary = extents(pb)
		check(int(e["top"]) <= 1, "%s: top %d" % [key, e["top"]])
		check(int(e["rim"]) > def.anchor_y, "%s: rim %d" % [key, e["rim"]])
		var art: Image = delivered_gear(key)
		check_eq([art.get_width(), art.get_height()], [def.w, def.h], key)

# describe('the gear sits on his head and slides over his eyes')

func test_the_eyes_are_on_the_dog_under_the_top_of_his_head_each_gear() -> void:
	for g: Array in GEAR:
		var key: String = g[0]
		var skin: String = g[1]
		var def: Manifest.SpriteDef = Manifest.SPRITES[key]
		var chr: Manifest.CharacterDef = Manifest.CHARACTERS[skin]
		var sheet: Image = PngPixels.visible(chr.sheet)
		var top: int = int(extents(delivered_gear(key))["top"])
		var rest: float = Manifest.GEAR_FIT[key].rest
		var fit: Manifest.HeadFit = Manifest.head_fit(skin)
		var ax: int = int(chr.anchor_x)
		var ay: int = int(chr.anchor_y)
		for d: int in Manifest.SHEET_DIRS.size():
			var dir: String = Manifest.SHEET_DIRS[d]
			var ex: int = int(fit.eyes[dir][0])
			var ey: int = int(fit.eyes[dir][1])
			var on_dog: int = 0
			for f: int in 8:
				var cell: Image = PngPixels.cell(sheet, d, f)
				if _at(cell, ax + ex, ay + ey):
					on_dog += 1
				# The top of the head (or of his helmet) over the eyes, in the gear's columns.
				var head_top: int = 40
				for x: int in range(ax + ex - 4, ax + ex + 5):
					for y: int in 40:
						if _at(cell, x, y):
							head_top = mini(head_top, y)
				var above: int = ay + ey - head_top
				var at: String = "%s on %s %s frame %d" % [key, skin, dir, f]
				check(above >= 7, "%s: above %d" % [at, above])
				check(above <= 15, "%s: above %d" % [at, above])
				# Slid right down, the gear still covers the top of his head.
				var gear_top: float = ay + pose(skin, dir, rest, 1).y - def.anchor_y + top
				check(gear_top <= head_top + 1, "%s: top of the head pokes out (%s over %d)" % [at, gear_top, head_top])
			check(on_dog >= 6, "%s on %s %s: eyes on the dog %d" % [key, skin, dir, on_dog])

## The TS `at(x, y)`: the cell's pixel (40 x 40, row by row) is visible; outside the cell, the TS reads its buffer at
## (y * 40 + x) * 4 + 3, which these columns never leave.
static func _at(cell: Image, x: int, y: int) -> bool:
	if x < 0 or x >= 40 or y < 0 or y >= 40:
		return false
	return cell.get_pixel(x, y).a8 > 0

func test_pushed_up_his_eyes_show_under_it_slid_down_its_rim_covers_them_each_gear() -> void:
	for g: Array in GEAR:
		var key: String = g[0]
		var skin: String = g[1]
		var def: Manifest.SpriteDef = Manifest.SPRITES[key]
		var e: Dictionary = extents(delivered_gear(key))
		var rest: float = Manifest.GEAR_FIT[key].rest
		var fit: Manifest.HeadFit = Manifest.head_fit(skin)
		for dir: String in Manifest.SHEET_DIRS:
			var eyes: float = fit.eyes[dir][1]
			var up: float = pose(skin, dir, rest, 0).y - def.anchor_y
			var down: float = pose(skin, dir, rest, 1).y - def.anchor_y
			var at: String = "%s on %s %s" % [key, skin, dir]
			check(up + int(e["bottom"]) < eyes - 1, at + ": pushed up")
			check(down + int(e["rim"]) > eyes + 1, at + ": slid down")
			check_bits(down - up, Config.STORY.HEAD_GEAR.DROP, at)

# describe('the worn pose')

static func _sign(v: float) -> float:
	return 1.0 if v > 0 else (-1.0 if v < 0 else 0.0)

func test_leans_back_while_pushed_up_tips_forward_over_his_eyes_the_way_he_faces() -> void:
	for dir: String in Manifest.SHEET_DIRS:
		var up: float = pose("zampano", dir, -10, 0).rotation
		var down: float = pose("zampano", dir, -10, 1).rotation
		check_eq(_sign(down), float(HeadGearPose.TIP[dir]), dir)
		check_eq(_sign(up), _sign(-float(HeadGearPose.TIP[dir])), dir)

func test_follows_his_head_down_when_he_sniffs_and_up_when_he_stretches() -> void:
	var still: HeadGearPose.GearPose = pose("zampano", "E", -10, 0.5)
	check(pose("zampano", "E", -10, 0.5, true).y > still.y, "sniffing")
	var i: HeadGearPose.WornInput = HeadGearPose.WornInput.new(Manifest.head_fit("zampano"), "E", false, -10, 0.5, 0.9, 1.2, 1, 0)
	check(HeadGearPose.worn_pose(i).y < still.y, "stretching")

func test_snaps_its_tilt_to_whole_steps() -> void:
	var step: float = Config.STORY.HEAD_GEAR.TILT_STEP
	var k: float = 0.0
	while k <= 1:
		var r: float = pose("zampanoKnight", "NE", -9, k).rotation / step
		check(absf(r - JsMath.round(r)) < 1e-9, "k %s: %s steps" % [k, r])
		k += 0.1

# --- Godot-only: the pose against the TS -----------------------------------------------------------------------------

func test_worn_pose_over_skins_directions_and_inputs_against_the_ts() -> void:
	var rows: Array = Fixtures.load("story_layout/worn_pose")
	var bad: Array[String] = []
	var out: HeadGearPose.GearPose = HeadGearPose.GearPose.new()
	for r: Array in rows:
		var i: HeadGearPose.WornInput = HeadGearPose.WornInput.new(Manifest.head_fit(r[0]), r[1], r[2], r[3], r[4], r[5],
			r[6], r[7], r[8])
		var p: HeadGearPose.GearPose = HeadGearPose.worn_pose(i, out)
		if JsNumber.raw(p.x) != JsNumber.raw(r[9]) or JsNumber.raw(p.y) != JsNumber.raw(r[10]) or JsNumber.raw(p.rotation) != JsNumber.raw(r[11]):
			bad.append("%s: got %s %s %s" % [r, p.x, p.y, p.rotation])
	check(rows.size() > 2000, "%d poses" % rows.size())
	check(bad.is_empty(), "%d of %d differ: %s" % [bad.size(), rows.size(), "; ".join(bad.slice(0, 5))])

func test_tip_is_the_ts_table() -> void:
	var f: Dictionary = Fixtures.load("story_layout/consts")
	var want: Dictionary = f["TIP"]
	check_eq(HeadGearPose.TIP.keys(), want.keys())
	for k: String in want:
		check_bits(HeadGearPose.TIP[k], want[k], k)
