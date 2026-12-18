## Port of src/ui/story/band/bandArt.ts
## The One-Dog Band's close-ups for the Wonders Book (drawn in code like the placeholders, with the same tiny
## rasterizer, in the game's palette): the six instruments and the Professor's radiator, each a still drawing plus the
## moving parts its pad animates (the pulley's wheel turning, the pestle, the chalk stub, the rings' two shakes). Made
## on first use and kept: only the story's Book draws them, so the Green Zone test edition never builds them. The art
## brief asks for the pulley's close-up (docs/art-brief/level3/): once delivered, its strip (SPRITES `bookPulley`,
## 34 x 36 a frame) is drawn instead (`delivered_pulley`).
##
## Godot (BAKE+PORT, docs/godot-port/FILES.md): the drawings themselves (`drawBucket`, `drawPulley`, ... `withPart` of
## the stub on the board and the pestle by the pot) were baked in phase 03 (scripts/godot/bake_art.mjs of the port, now frozen:
## `bandArt:<BAND_ART key>_<frame>` in the bake's common table, godot/art-baked/placeholders/); this file ports the
## choice between a delivered strip and the drawing, the cache and the tables. A texture is a `Textures.Tex` anchored
## at its top-left (PIXI's `Texture.from(canvas)` has no default anchor). The TS's `BAND_ART` object of functions is
## `band_art(key, frame)`; its entries keep their keys (`bucket`, `pulley`, ... `boardWithStub`, `potWithPestle`).
class_name BandArt
extends RefCounted

## Where the pad's moving part rests on its drawing (centre to centre, px; ui/story/band/bandPad.ts starts its
## animations there): the chalk stub on the board, the pestle over the pot. (Read by the Book's pads, phase 10.)
const PART_REST: Dictionary = {
	"last-chalk": {"x": 4.0, "y": 5.0},
	"campaign-pot": {"x": 10.0, "y": -14.0},
}

## The drawings made so far, by the TS's cache key (`bucket`, `pulley0`, ... `mail1`, `boardWithStub`).
static var _cache: Dictionary = {}


## `texture(key, draw)`: the drawing under `key`, made once. `baked` names it in the bake (`bandArt:<key>_<frame>`).
static func _texture(key: String, baked: String) -> Textures.Tex:
	var t: Variant = _cache.get(key)
	if t == null:
		var region: Textures.Region = Build.baked(baked)
		t = Textures.Tex.new(region, 0, 0) if region != null else Textures.white()
		_cache[key] = t
	return t


## The pulley close-up's delivered frame `frame` (0-3; its strip loaded at boot), or null: drawn in code.
static func delivered_pulley(frame: int) -> Textures.Tex:
	var texture_name: String = Manifest.sprite_name("bookPulley", int(JsMath.rem(JsMath.rem(frame, 4) + 4, 4)))
	return Textures.textures.get_tex(texture_name) if Textures.textures.has(texture_name) else null


## The band's textures, made once (the pulley's delivered frames when there are): the TS's `BAND_ART[key](frame)`.
## A key that takes no frame ignores it, as the TS's functions of no parameter do.
static func band_art(key: String, frame: int = 0) -> Textures.Tex:
	match key:
		"bucket":
			return _texture("bucket", "bandArt:bucket_0")
		"pulley":
			var delivered: Textures.Tex = delivered_pulley(frame)
			if delivered != null:
				return delivered
			var f: int = int(JsMath.rem(frame, 4))
			return _texture("pulley%d" % f, "bandArt:pulley_%d" % f)
		"trumpet":
			return _texture("trumpet", "bandArt:trumpet_0")
		"board":
			return _texture("board", "bandArt:board_0")
		"stub":
			return _texture("stub", "bandArt:stub_0")
		"pot":
			return _texture("pot", "bandArt:pot_0")
		"pestle":
			return _texture("pestle", "bandArt:pestle_0")
		"mail":
			var m: int = int(JsMath.rem(frame, 2))
			return _texture("mail%d" % m, "bandArt:mail_%d" % m)
		"radiator":
			return _texture("radiator", "bandArt:radiator_0")
		# The close-ups of the two drawings with a part apart: the stub on the board, the pestle by the pot.
		"boardWithStub":
			return _texture("boardWithStub", "bandArt:boardWithStub_0")
		"potWithPestle":
			return _texture("potWithPestle", "bandArt:potWithPestle_0")
	push_error("BAND_ART: no drawing '%s'" % key)
	return Textures.white()


## What each pad's drawing is called in the art (for the tests).
const PAD_ART: Dictionary = {
	"echo-bucket": "bucket",
	"squeak-pulley": "pulley",
	"silver-trumpet": "trumpet",
	"last-chalk": "board",
	"campaign-pot": "pot",
	"mail-rings": "mail",
	"radiator": "radiator",
}


## The close-up shown over the walk when it is played (story/band.gd): the pad's drawing at rest, its moving part
## included (the chalk stub, the pestle).
static func close_up_art(id: String) -> Textures.Tex:
	if id == "last-chalk":
		return band_art("boardWithStub")
	if id == "campaign-pot":
		return band_art("potWithPestle")
	return band_art(str(PAD_ART[id]), 0)


## Test-only: the drawings made so far forgotten (a fresh start).
static func reset_for_tests() -> void:
	_cache = {}
