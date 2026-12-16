## Port of tests/showcase.test.ts
extends TestCase
## The close-up over a walk (Showcase, godot/src/ui/story/showcase.gd) and the story notices upright (NoticeStack,
## godot/src/ui/hud/notice_stack.gd): every it() of the TS test as a test_* method. The TS mocks PIXI (a Sprite whose
## texture is any `{ width, height }`) and PixelText (a caption 8 px a glyph, wrapped at its width, 8 px a line and 2
## between lines); here the real nodes and PixelText: the baked font is 8 px a glyph and 8 a line, 2 between lines (its
## defaults, the caption's and the notices'), and wraps at word boundaries where the mock cut anywhere: the captions and
## the notice here wrap on the same number of lines, so every number is the TS test's. The checks read the caption's
## height as the TS's do. A texture is a Textures.Tex of the size (`_tex`), made over an empty image. The fixtures of
## the placement over many hosts and views are test_story_ui.gd's.

const SHOW := Config.STORY.SHOWCASE


## The TS `tex(side)`: a texture `side` px square.
static func _tex(side: int) -> Textures.Tex:
	var img: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	return Textures.Tex.new(Textures.Region.whole(ImageTexture.create_from_image(img)), 0.0, 0.0)


## The TS `showcase(h, view)`: the close-up and what it reads, upright at 216 x h (Zampanò at 108, no line, right-handed,
## the HUD's lowest line at `hud_bottom`, the notices' at `notices_bottom`).
static func _showcase(h: float, hud_bottom: float = 0.0, notices_bottom: float = 0.0) -> Showcase:
	var view: Showcase.ShowcaseView = Showcase.ShowcaseView.new(
		func() -> bool: return false,
		func() -> Variant: return 108.0,
		func() -> Variant: return null,
		func() -> float: return hud_bottom,
		func() -> float: return notices_bottom)
	var s: Showcase = Showcase.new(view)
	s.layout(216, h)
	return s


## The TS `top()`: the frame's top (the picture's place less PAD).
static func _top(s: Showcase) -> float:
	return s._picture.position.y - SHOW.PAD


# --- describe('the close-up over a walk') -------------------------------------------------------------------------------

func test_upright_hangs_under_the_hud_and_the_notices_showing_when_it_comes_never_over_his_head() -> void:
	# A kit piece (14 px, drawn 3 times as big) under an errand's tall HUD.
	var kit: Showcase = _showcase(468, 95)
	kit.show_texture(_tex(14), "THE KNIGHT'S KIT: A SURCOAT (1/12)")
	check_bits(kit._picture.scale.x, 3)
	check_bits(_top(kit), 95 + SHOW.PAD)
	# A notice was showing (it ends at 120): it hangs below it.
	var under: Showcase = _showcase(468, 95, 120)
	under.show_texture(_tex(14), "THE KNIGHT'S KIT: A SURCOAT (1/12)")
	check_bits(_top(under), 120 + SHOW.PAD)
	# A shorter phone: no lower than HEAD px above the middle (its frame's foot).
	var short: Showcase = _showcase(384, 95, 120)
	short.show_texture(_tex(14), "THE KNIGHT'S KIT: A SURCOAT (1/12)")
	var box_h: float = 14 * 3 + SHOW.PAD * 3 + short._caption.text_height
	check_bits(short._caption.text_height, 18)
	check_bits(_top(short), 192 - SHOW.HEAD - box_h)
	# The plunder's 96 px drawings: as low as his head allows on a tall phone; on a shorter one
	# they stay at TOP, as before, the HUD reading over them.
	var plunder: Showcase = _showcase(468, 95)
	plunder.show_texture(_tex(96), "A SILVER PATEN")
	check_bits(plunder._picture.scale.x, 1)
	var plunder_h: float = 96 + SHOW.PAD * 3 + plunder._caption.text_height
	check_bits(_top(plunder), 234 - SHOW.HEAD - plunder_h)
	check(_top(plunder) > SHOW.TOP, "below TOP")
	var plunder_short: Showcase = _showcase(384, 95)
	plunder_short.show_texture(_tex(96), "A SILVER PATEN")
	check_bits(_top(plunder_short), SHOW.TOP)
	# Without an errand's objective it hangs at TOP.
	var plain: Showcase = _showcase(468, 40)
	plain.show_texture(_tex(14), "A SURCOAT")
	check_bits(_top(plain), SHOW.TOP)
	for s: Showcase in [kit, under, short, plunder, plunder_short, plain]:
		s.free()


func test_is_not_cut_short_by_the_next_pickups_that_one_waits_a_held_one_shows_at_once() -> void:
	var s: Showcase = _showcase(468)
	var kit: Textures.Tex = _tex(14)
	var paten: Textures.Tex = _tex(96)
	var enamel: Textures.Tex = _tex(96)
	s.show_texture(kit, "THE KIT")
	s.update(1)
	s.show_texture(paten, "A PATEN")
	s.show_texture(enamel, "AN ENAMEL")
	check(s._picture_tex == kit, "the kit still shows")
	s.update(SHOW.SECONDS - 1 + 0.01)
	# The latest one waiting comes next, at once.
	check(s.visible, "visible")
	check(s._picture_tex == enamel, "the enamel shows")
	s.update(SHOW.SECONDS + 0.01)
	check(not s.visible, "gone")
	# A held one (the script's, over a line) replaces it, and drops what waited.
	s.show_texture(kit, "THE KIT")
	s.show_texture(paten, "A PATEN")
	var horses: Textures.Tex = _tex(96)
	s.show_texture(horses, "THE HORSES", {"hold": true})
	check(s._picture_tex == horses, "the horses show")
	s.hide_showcase()
	s.update(SHOW.SECONDS + 0.01)
	check(not s.visible, "gone")
	s.free()


# --- describe('the story notices upright') -------------------------------------------------------------------------------

func test_say_where_the_ones_showing_end_0_with_none_or_sideways() -> void:
	var layer: Node2D = Node2D.new()
	var stack: NoticeStack = NoticeStack.new(layer, NoticeStack.NoticeHud.new(95, 95))
	stack.layout(216, 468)
	stack.update(0.01)
	check_bits(stack.upright_bottom, 0)
	stack.push("A SCENT... SOMETHING OF A KNIGHT", "#ff0", 216, 0)
	stack.push("LATER", "#fff", 216, 1)
	stack.update(0.01)
	# One showing (two lines at 200 px), the delayed one not yet: under the first, with its gap.
	check_bits(stack.upright_bottom, 95 + 6 + 18 + 4)
	stack.layout(468, 216)
	stack.update(0.01)
	check_bits(stack.upright_bottom, 0)
	layer.free()
