## Port of src/ui/story/band/bandWorldArt.ts
## The One-Dog Band's instruments as they stand on the stage, at the dogs' scale (the Book's close-ups are
## band_art.gd): the pulley's hoist on the pier, the trumpet in a trumpeter's hands (raised, then its bell lowered),
## the chalk stub and Zara's account board, the cook's pot and pestle, the Professor's radiator, and the pink note that
## hangs over one not yet played. Drawn in code on first use, like the Book's: only story scenes place them, so the
## Green Zone test edition never builds them. Each drawing's feet are at the bottom middle (`WORLD_ANCHOR`). The art
## brief asks for the pulley and the note (docs/art-brief/level3/): once delivered, their strips (SPRITES `bandPulley`,
## `bandNote`, the same frame sizes) are drawn instead.
##
## Godot (BAKE+PORT, docs/godot-port/FILES.md): the drawings (`drawWorldPulley`, ... `drawNote`) were baked in phase 03
## (`bandWorld:<thing>_<frame>` in the bake's common table); this file ports the choice between a delivered strip and
## the drawing, the cache and the tables. A `WorldThing` is a String; a texture a `Textures.Tex` anchored at its top-left
## (PIXI's `Texture.from(canvas)`); the sprite that shows it sets its anchor from WORLD_ANCHOR (story/band_thing.gd).
class_name BandWorldArt
extends RefCounted

## How many frames each drawing has.
const WORLD_FRAMES: Dictionary = {"pulley": 4, "trumpet": 2, "stub": 2, "pot": 2, "radiator": 1, "board": 1, "note": 2}

## The drawings made so far, by the TS's cache key (`pulley0`, ... `note1`).
static var _cache: Dictionary = {}

## The drawings the art brief asks for, and their delivered strips (SPRITES).
const DELIVERED: Dictionary = {"pulley": "bandPulley", "note": "bandNote"}


## The delivered frame of a drawing (its strip loaded at boot: core/assets/build.gd), or null: drawn in code.
static func delivered_world_art(kind: String, frame: int) -> Textures.Tex:
	var key: String = str(DELIVERED.get(kind, ""))
	var texture_name: String = Manifest.sprite_name(key, frame) if key != "" else ""
	return Textures.textures.get_tex(texture_name) if key != "" and Textures.textures.has(texture_name) else null


## A drawing's frame as a texture (made once), or its delivered frame.
static func world_art(kind: String, frame: int = 0) -> Textures.Tex:
	var n: float = float(WORLD_FRAMES[kind])
	var f: int = int(JsMath.rem(JsMath.rem(frame, n) + n, n))
	var delivered: Textures.Tex = delivered_world_art(kind, f)
	if delivered != null:
		return delivered
	var key: String = "%s%d" % [kind, f]
	var t: Variant = _cache.get(key)
	if t == null:
		var region: Textures.Region = Build.baked("bandWorld:%s_%d" % [kind, f])
		t = Textures.Tex.new(region, 0, 0) if region != null else Textures.white()
		_cache[key] = t
	return t


## Where each drawing stands: its feet at the bottom middle, or the trumpet held by the mouthpiece (fractions of the
## drawing).
const WORLD_ANCHOR: Dictionary = {
	"pulley": {"x": 0.7, "y": 0.97},
	"trumpet": {"x": 0.04, "y": 0.6},
	"stub": {"x": 0.5, "y": 0.8},
	"pot": {"x": 0.45, "y": 0.95},
	"radiator": {"x": 0.5, "y": 0.96},
	"board": {"x": 0.5, "y": 0.97},
}


## Test-only: the drawings made so far forgotten (a fresh start).
static func reset_for_tests() -> void:
	_cache = {}
