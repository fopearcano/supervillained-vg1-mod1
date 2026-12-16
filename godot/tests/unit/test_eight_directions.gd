extends TestCase
## Port of tests/eightDirections.test.ts (the dogs' sheets of godot/src/core/assets/manifest.gd), over the delivered
## sheets copied into res://art/ (PngPixels.decode: the TS's decodePng, which checks a non-interlaced 8-bit RGBA PNG).
## The TS `cell` is a 40 x 40 frame's raw RGBA bytes ('' when no pixel has alpha above 0): here the frame's image,
## compared by its bytes, and `drawn` for not ''. The it.each over the keys loops inside one method.

const SIDE: Dictionary[String, String] = {"NE": "E", "SE": "E", "NW": "W", "SW": "W"}
const KEYS: Array[String] = ["zampano", "zampanoKnight", "sbrimbrulon", "sbrimbrulonKnight",
	"bagnaskiz", "bagnaskizMarshal", "bagnaskizEmperor"]

func _decode(path: String) -> Image:
	check_eq(PngPixels.png_format(path), [8, 6, 0] as Array[int], path)
	return PngPixels.decode(path)

# describe('eight-direction sheets (8-directions update)')

func test_each_action_is_drawn_in_all_eight_headings_each_diagonal_its_own_view() -> void:
	for key: String in KEYS:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		var own: Dictionary[String, String] = def.anim_sheets
		var main: Image = _decode(def.sheet)
		var row: int = 0
		for anim: String in def.anims:
			var ad: Manifest.AnimDef = def.anims[anim]
			var path: String = own.get(anim, "")
			var img: Image = _decode(path) if path != "" else main
			var base: int = 0 if path != "" else row
			for f: int in ad.frames:
				var views: Dictionary[String, Image] = {}
				for k: int in Manifest.SHEET_DIRS.size():
					views[Manifest.SHEET_DIRS[k]] = PngPixels.cell(img, base + k, f)
				for d: String in Manifest.SHEET_DIRS:
					check(PngPixels.drawn(views[d]), "%s %s %s frame %d is empty" % [key, anim, d, f])
				for diag: String in SIDE:
					var side: String = SIDE[diag]
					var same: bool = PngPixels.drawn(views[diag]) == PngPixels.drawn(views[side]) and \
						(not PngPixels.drawn(views[diag]) or views[diag].get_data() == views[side].get_data())
					check(not same, "%s %s %s frame %d repeats %s" % [key, anim, diag, f, side])
			if path == "":
				row += Manifest.SHEET_DIRS.size()
