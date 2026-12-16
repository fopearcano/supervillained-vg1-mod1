## Port of src/core/app/boot.ts
class_name Boot
extends RefCounted
## The boot both entries share (main.gd, the full game; the Green Zone test edition's entry in phase 06): the pixel
## font, the global textures (`boot`: what to build, everything by default) and the environment art bank, the title's
## art, the Game. The loop is not started: the entry starts it with its first scene.
##
## Godot: the PIXI Application's options are the project's settings and Game's SubViewport (nearest sampling, no
## antialiasing, resolution 1, pixels rounded: project.godot's default texture filter and 2D snap; the background
## colour: Game.BACKGROUND), and there is no #game canvas to find nor #boot text to remove. Until phase 03 the art
## builds are stubs (FILES.md, "Stubs").


## Boots the game under `parent` (main.gd's node) and returns it.
static func boot_game(parent: Node, boot: Variant = null) -> Game:
	# Pixel-perfect: every texture is sampled with nearest-neighbor (project.godot).
	PixelFont.load_pixel_font()
	# The environment art bank: OPTIONS > ART, or ?art=new|current
	# (OPTIONS > ART switches it later: WalkFlow.toggleArt).
	Build.build_global_textures(EnvironmentArt.chosen_art_bank(Settings.load_settings().new_art, JsLocation.search()), boot)
	TitleArt.load_title_art()
	var game: Game = Game.new()
	parent.add_child(game)
	# Start decoding the title's animated portrait now (its frames play as they arrive).
	TitleAnim.title_frames(JsMath.round(game.width * Config.TITLE.DOG_WIDTH))
	return game
