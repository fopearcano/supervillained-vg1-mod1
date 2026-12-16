## Tests of godot/src/ui/widgets/logo.gd (Logo), the port of src/ui/widgets/logo.ts, which has no TS test (a
## Godot-only test: FILES.md's tests table has no row for it).
extends TestCase
## The fixture `text/logo` (scripts/godot/dump/text.dump.ts, made in the harness's Chromium with the TS logo):
## logoWidth of strings, and the canvases logoTexture draws for the title's style (src/ui/screens/title/titleLogo.ts,
## LOGO_STYLE) at scales 1 to 4 and for other texts and styles, every pixel (getImageData's RGBA, run-length coded),
## byte for byte: the glow's overlapping translucent rectangles test Canvas2D's fillRect compositing.

const TITLE_STYLE: Dictionary = {"colors": ["#f2ffb0", "#d4ff3a", "#9ccc1a"], "outline": "#120818", "shadow": "#2a4a08",
	"glow": "#d4ff3a"}

## The RGBA bytes a run-length coded fixture image holds.
static func _unrle(pixels: Dictionary) -> PackedByteArray:
	var palette: Array[PackedByteArray] = []
	for p: Variant in pixels["palette"]:
		palette.append(str(p).hex_decode())
	var out: PackedByteArray = PackedByteArray()
	var runs: Array = pixels["runs"]
	for k: int in range(0, runs.size(), 2):
		var px: PackedByteArray = palette[int(runs[k])]
		for n: int in int(runs[k + 1]):
			out.append_array(px)
	return out

func test_logo_width() -> void:
	var n: int = 0
	for c: Variant in Fixtures.load("text/logo"):
		if c is Array and c[0] == "width":
			n += 1
			check_bits(Logo.logo_width(c[1]), Fixtures.num(c[2]), str(c[1]))
	check(n >= 5, "the widths")
	# Unknown characters count 6 wide (the TS's `?? 6`) though they are drawn as a 3-wide space.
	check_bits(Logo.logo_width("X"), 6.0)
	check_bits(Logo.logo_width("XI"), 6.0 + 1.0 + 4.0)
	check_bits(Logo.logo_width("SUPERVILLAINED"), 93.0)
	check_bits(Logo.logo_width(""), 0.0)

func test_logo_pixels() -> void:
	var n: int = 0
	for c: Variant in Fixtures.load("text/logo"):
		if not c is Dictionary:
			continue
		n += 1
		var d: Dictionary = c
		var at: String = "%s at %s" % [str(d["text"]), str(d["scale"])]
		var img: Image = Logo.logo_image(d["text"], d["scale"], d["style"])
		check_eq(img.get_width(), int(d["w"]), at + " width")
		check_eq(img.get_height(), int(d["h"]), at + " height")
		var want: PackedByteArray = _unrle(d["pixels"])
		var have: PackedByteArray = img.get_data()
		var differ: int = 0
		var first: String = ""
		for k: int in range(0, mini(want.size(), have.size()), 4):
			if want.slice(k, k + 4) != have.slice(k, k + 4):
				differ += 1
				if first == "":
					first = " first at byte %d: %s, expected %s" % [k, str(have.slice(k, k + 4)), str(want.slice(k, k + 4))]
		check(differ == 0 and want.size() == have.size(), "%s: %d pixels differ%s" % [at, differ, first])
	check(n >= 8, "the textures")

func test_logo_texture_is_cached_per_text_scale_and_style() -> void:
	var a: Texture2D = Logo.logo_texture("SUPERVILLAINED", 2, TITLE_STYLE)
	check_eq(a.get_width(), 93 * 2 + 6)
	check_eq(a.get_height(), 7 * 2 + 6 + 2)
	check(Logo.logo_texture("SUPERVILLAINED", 2, TITLE_STYLE.duplicate(true)) == a, "the same key, the same texture")
	check(Logo.logo_texture("SUPERVILLAINED", 3, TITLE_STYLE) != a, "another scale, another texture")
	var other: Dictionary = TITLE_STYLE.duplicate(true)
	other["glow"] = "#ffffff"
	check(Logo.logo_texture("SUPERVILLAINED", 2, other) != a, "another style, another texture")
